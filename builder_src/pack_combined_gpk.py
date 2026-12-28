#!/usr/bin/env python3
r"""
Build a combined multi-model Hades II .gpk + shared .sdb (and 512x512 BC7 .pkg textures)
deterministically from SWORN Unity Addressables bundles using a declarative JSON recipe.

Use this whenever a hero + multiple weapons (e.g. Monk + MagicStaff + Tome + Chimes + Mace)
or a multi-part character should live in ONE unified <OutName>.gpk + <OutName>.sdb
(matching vanilla Hades II's Melinoe.gpk + Melinoe.sdb architecture).

Usage:
    python pack_combined_gpk.py --recipe assets_original/recipes/monk_combined_recipe.json \
        --sworn-dir "C:\...\SWORN_Data\StreamingAssets\aa\StandaloneWindows64" \
        --mod-dir "C:\...\Mods\JarlUlsfark-SWORNConstructs" \
        --out-dir "C:\...\Mods\JarlUlsfark-SWORNConstructs\assets_generated\models\Monk" \
        --json-summary
"""

from __future__ import annotations

import argparse
import json
import math
import os
import pathlib
import re
import sys

import numpy as np
from PIL import Image
import UnityPy

UnityPy.config.FALLBACK_UNITY_VERSION = "2022.3.28f1"

SCRIPT_DIR = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))

from build_attached_prop import (
    find_transform_chain_to_bone,
    make_rigid_prop_fi_builder,
    unity_euler_to_mat3,
)
from png_to_hades2_pkg import (
    apply_overlay_image,
    merge_single_texture_into_pkg,
    write_single_texture_pkg,
)
from unity_to_hades2 import (
    BODY_SHADOW_TARGET,
    GrannyLib,
    WEAPON_SHADOW_TARGET,
    _build_bone_hash_map,
    _count_clip_bone_matches,
    build_granny_mesh_fi,
    build_smr_ancestor_hash_map,
    extract_skeleton_from_smr,
    find_granny_dll,
    find_ref_sdb,
    make_anim_fi_builder,
    q_to_mat4,
    qmul,
    sample_clip,
    slice_sampled_clip,
)


def _apply_clip_root_transform(bpos, bori, bone_parents, root_euler_deg=None, root_offset=None):
    """
    Apply a rigid Granny world-space rotation (XYZ intrinsic degrees) and translation
    offset (cm) to every root bone (parent == -1) across all sampled frames.
    In Granny row-vector convention: L_new = L_old @ R_row(q_rot), where
    R_row(q_a) @ R_row(q_b) = R_row(qmul(q_b, q_a)), so q_new = qmul(q_rot, q_old)
    and p_new = (p_old @ R_row) + offset.
    """
    ex, ey, ez = [float(v) for v in (root_euler_deg or (0.0, 0.0, 0.0))]
    ox, oy, oz = [float(v) for v in (root_offset or (0.0, 0.0, 0.0))]
    if ex == 0.0 and ey == 0.0 and ez == 0.0 and ox == 0.0 and oy == 0.0 and oz == 0.0:
        return bpos, bori

    rx, ry, rz = math.radians(ex), math.radians(ey), math.radians(ez)
    qx = np.array([math.sin(0.5 * rx), 0.0, 0.0, math.cos(0.5 * rx)], dtype=np.float64)
    qy = np.array([0.0, math.sin(0.5 * ry), 0.0, math.cos(0.5 * ry)], dtype=np.float64)
    qz = np.array([0.0, 0.0, math.sin(0.5 * rz), math.cos(0.5 * rz)], dtype=np.float64)
    q_rot = qmul(qz, qmul(qy, qx))
    qn = float(np.linalg.norm(q_rot))
    if qn > 1e-12:
        q_rot /= qn
    R_row = q_to_mat4(q_rot)[:3, :3]
    off = np.array([ox, oy, oz], dtype=np.float64)

    out_pos = [list(tr) for tr in bpos]
    out_ori = [list(tr) for tr in bori]
    root_indices = [bi for bi, pidx in enumerate(bone_parents) if pidx < 0]
    for rbi in root_indices:
        for f in range(len(out_pos[rbi])):
            p = np.array(out_pos[rbi][f], dtype=np.float64)
            pn = (p @ R_row) + off
            q = np.array(out_ori[rbi][f], dtype=np.float64)
            q_new = qmul(q_rot, q)
            qnn = float(np.linalg.norm(q_new))
            if qnn > 1e-12:
                q_new /= qnn
            out_pos[rbi][f] = (float(pn[0]), float(pn[1]), float(pn[2]))
            out_ori[rbi][f] = (float(q_new[0]), float(q_new[1]), float(q_new[2]), float(q_new[3]))
    return out_pos, out_ori


def _resolve_sworn_bundle(sworn_dir: pathlib.Path, rel_or_abs: str) -> str:
    p = pathlib.Path(rel_or_abs)
    if p.is_absolute():
        return str(p)
    return str(sworn_dir / rel_or_abs)


def _resolve_mod_path(mod_dir: pathlib.Path | None, rel_or_abs: str | None) -> str | None:
    if not rel_or_abs:
        return None
    p = pathlib.Path(rel_or_abs)
    if p.is_absolute() or mod_dir is None:
        return str(p)
    return str(mod_dir / rel_or_abs)


def _select_smr(
    env,
    smr_filter: str | None,
    parent_filter: str | None = None,
    min_verts: int | None = None,
    max_verts: int | None = None,
    prefer_rotated_smr: bool = False,
):
    smrs = []
    for obj in env.objects:
        if obj.type.name != "SkinnedMeshRenderer":
            continue
        s = obj.read()
        if not s.m_Mesh or not s.m_Mesh.path_id or not getattr(s, "m_Bones", None):
            continue
        try:
            m = s.m_Mesh.read()
            go = s.m_GameObject.read()
            tr = go.m_Transform.read()
        except Exception:
            continue
        vc = m.m_VertexData.m_VertexCount
        if min_verts is not None and vc < min_verts:
            continue
        if max_verts is not None and vc > max_verts:
            continue
        parent = tr.m_Father.read().m_GameObject.read().m_Name if (tr.m_Father and tr.m_Father.path_id) else ""
        has_rot = abs(abs(float(tr.m_LocalRotation.w)) - 1.0) > 1e-3
        smrs.append((parent, go.m_Name, vc, s, m, has_rot))
    if not smrs:
        raise RuntimeError("No rigged SkinnedMeshRenderer found in bundle")
    if parent_filter:
        pf = parent_filter.lower()
        exact = [x for x in smrs if x[0].lower() == pf]
        smrs = exact if exact else [x for x in smrs if pf in x[0].lower()]
        if not smrs:
            raise RuntimeError(f"No SkinnedMeshRenderer matching parent_filter '{parent_filter}'")
    if smr_filter:
        sf = smr_filter.lower()
        exact = [x for x in smrs if x[1].lower() == sf or x[4].m_Name.lower() == sf]
        smrs = exact if exact else [x for x in smrs if sf in (x[0].lower() + " " + x[1].lower() + " " + x[4].m_Name.lower())]
        if not smrs:
            raise RuntimeError(f"No SkinnedMeshRenderer matching '{smr_filter}'")
    smrs.sort(key=lambda x: (
        any(k in (x[0] + " " + x[1]).lower() for k in ("cosmetic", "old", "corrupt", "weapon")),
        (not x[5]) if prefer_rotated_smr else False,
        -x[2],
        len(x[1]),
    ))
    return smrs[0][3], smrs[0][4]


def _mat3_row_to_quat(R_row: np.ndarray) -> tuple[float, float, float, float]:
    """Convert a 3x3 Granny row-vector rotation matrix into unit quaternion (x, y, z, w)."""
    Rc = R_row.T
    tr = float(Rc[0, 0] + Rc[1, 1] + Rc[2, 2])
    if tr > 0.0:
        s = 2.0 * np.sqrt(tr + 1.0)
        w = 0.25 * s
        x = (Rc[2, 1] - Rc[1, 2]) / s
        y = (Rc[0, 2] - Rc[2, 0]) / s
        z = (Rc[1, 0] - Rc[0, 1]) / s
    elif Rc[0, 0] > Rc[1, 1] and Rc[0, 0] > Rc[2, 2]:
        s = 2.0 * np.sqrt(1.0 + Rc[0, 0] - Rc[1, 1] - Rc[2, 2])
        w = (Rc[2, 1] - Rc[1, 2]) / s
        x = 0.25 * s
        y = (Rc[0, 1] + Rc[1, 0]) / s
        z = (Rc[0, 2] + Rc[2, 0]) / s
    elif Rc[1, 1] > Rc[2, 2]:
        s = 2.0 * np.sqrt(1.0 + Rc[1, 1] - Rc[0, 0] - Rc[2, 2])
        w = (Rc[0, 2] - Rc[2, 0]) / s
        x = (Rc[0, 1] + Rc[1, 0]) / s
        y = 0.25 * s
        z = (Rc[1, 2] + Rc[2, 1]) / s
    else:
        s = 2.0 * np.sqrt(1.0 + Rc[2, 2] - Rc[0, 0] - Rc[1, 1])
        w = (Rc[1, 0] - Rc[0, 1]) / s
        x = (Rc[0, 2] + Rc[2, 0]) / s
        y = (Rc[1, 2] + Rc[2, 1]) / s
        z = 0.25 * s
    q = np.array([x, y, z, w], dtype=np.float64)
    n = float(np.linalg.norm(q))
    if n > 1e-12:
        q /= n
    return (float(q[0]), float(q[1]), float(q[2]), float(q[3]))


def _apply_bindpose_skeleton(mesh, rot_mat3, bone_parents, bone_rest_pos, bone_rest_ori, bone_inv_world, mode):
    """
    Derive Granny InverseWorld4x4 (and optionally rest LocalTransforms when mode=='full'/True)
    directly from Unity mesh.m_BindPose. Needed when Unity prefab bones are stored in a posed
    stance rather than the mesh's T-pose bindpose (e.g. HammerMob, TreantScourge, SirGawain, LadyKay).
    """
    if not mode or not getattr(mesh, "m_BindPose", None):
        return bone_rest_pos, bone_rest_ori, bone_inv_world
    nb = len(bone_parents)
    if len(mesh.m_BindPose) < nb:
        return bone_rest_pos, bone_rest_ori, bone_inv_world
    M_smr_inv = np.eye(4, dtype=np.float64)
    M_smr_inv[:3, :3] = np.linalg.inv(rot_mat3)
    S = np.diag([-100.0, 100.0, 100.0, 1.0])
    S_inv = np.diag([-0.01, 0.01, 0.01, 1.0])
    bp_iws = []
    for i in range(nb):
        bp = mesh.m_BindPose[i]
        M = np.array([
            [bp.e00, bp.e01, bp.e02, bp.e03],
            [bp.e10, bp.e11, bp.e12, bp.e13],
            [bp.e20, bp.e21, bp.e22, bp.e23],
            [bp.e30, bp.e31, bp.e32, bp.e33],
        ], dtype=np.float64)
        bp_iws.append((S @ M @ M_smr_inv @ S_inv).T)
    new_iw = [iw.astype(np.float32).flatten().tolist() for iw in bp_iws]
    if mode == "iw_only":
        return bone_rest_pos, bone_rest_ori, new_iw
    bp_ws = [np.linalg.inv(iw) for iw in bp_iws]
    new_pos, new_ori = [], []
    for i in range(nb):
        pidx = bone_parents[i]
        loc = (bp_ws[i] @ bp_iws[pidx]) if pidx >= 0 else bp_ws[i]
        lp = loc[3, :3]
        new_pos.append((float(lp[0]), float(lp[1]), float(lp[2])))
        new_ori.append(_mat3_row_to_quat(loc[:3, :3]))
    return new_pos, new_ori, new_iw


def _build_multi_smr_quad_mesh_fi(
    gl: GrannyLib,
    out_name: str,
    tex_base_name: str,
    parts: list[tuple],
    bone_names,
    bone_parents,
    bone_rest_pos,
    bone_rest_ori,
    bone_inv_world,
    shadow_target: int = BODY_SHADOW_TARGET,
):
    """
    Combine multiple SkinnedMeshRenderers sharing the same skeleton into one GrannyFileInfo,
    mapping each part's UVs into its assigned atlas rect (u0, v0, du, dv) — defaulting to
    2x2 quadrant (qx*0.5, qy*0.5, 0.5, 0.5).
    parts: [(smr, mesh, u0, v0, du, dv), ...]
    """
    import ctypes, struct
    from unity_to_hades2 import decimate_granny_verts, pack_transform, read_unity_mesh_buffers

    all_verts = bytearray()
    all_pos = []
    all_skin_bi = []
    all_tris = []
    v_offset = 0
    bname_to_idx = {bn: i for i, bn in enumerate(bone_names)}

    for part in parts:
        if len(part) == 4:
            smr, mesh, qx, qy = part
            u0, v0, du, dv = qx * 0.5, qy * 0.5, 0.5, 0.5
        else:
            smr, mesh, u0, v0, du, dv = part
        # Map this SMR's m_Bones indices into primary skeleton's bone_names indices
        local_to_global = []
        for bp in smr.m_Bones:
            try:
                bn = bp.read().m_GameObject.read().m_Name
                local_to_global.append(bname_to_idx.get(bn, 0))
            except Exception:
                local_to_global.append(0)

        tr = smr.m_GameObject.read().m_Transform.read()
        vq = np.array([tr.m_LocalRotation.x, tr.m_LocalRotation.y, tr.m_LocalRotation.z, tr.m_LocalRotation.w], dtype=np.float64)
        rot_mat3 = q_to_mat4(vq)[:3, :3].T

        vc, read_attr = read_unity_mesh_buffers(mesh)
        has_skin = mesh.m_VertexData.m_Channels[12].dimension > 0
        for i in range(vc):
            px, py, pz = read_attr(0, i, (0.0, 0.0, 0.0))[:3]
            nx, ny, nz = read_attr(1, i, (0.0, 1.0, 0.0))[:3]
            u, v = read_attr(4, i, (0.0, 0.0))[:2]
            # Flip V to DirectX top-down then place in rect (u0, v0, du, dv) of atlas
            u_q = u0 + (u * du)
            v_q = v0 + ((1.0 - v) * dv)

            if has_skin:
                w_list = list(read_attr(12, i, (1.0, 0.0, 0.0, 0.0)))[:4]
                w_list += [0.0] * (4 - len(w_list))
                w_raw = np.array(w_list, dtype=np.float64)
                idx_list = list(read_attr(13, i, (0, 0, 0, 0)))[:4]
                idx_list += [0] * (4 - len(idx_list))
                g_idx = [local_to_global[x] if 0 <= x < len(local_to_global) else 0 for x in idx_list]
                ws = float(np.sum(w_raw))
                w_norm = (w_raw / ws * 255.0) if ws > 1e-6 else np.array([255.0, 0, 0, 0])
                wi = [int(round(x)) for x in w_norm]
                diff = 255 - sum(wi)
                if diff != 0:
                    mj = int(np.argmax(wi))
                    wi[mj] = max(0, min(255, wi[mj] + diff))
                idx0, idx1, idx2, idx3 = g_idx
            else:
                wi = [255, 0, 0, 0]
                idx0 = idx1 = idx2 = idx3 = 0

            pu = rot_mat3 @ np.array([px, py, pz], dtype=np.float64)
            nu = rot_mat3 @ np.array([nx, ny, nz], dtype=np.float64)
            nlen = float(np.linalg.norm(nu))
            if nlen > 1e-8:
                nu = nu / nlen
            gx, gy, gz = -100.0 * pu[0], 100.0 * pu[1], 100.0 * pu[2]
            gnx, gny, gnz = -nu[0], nu[1], nu[2]
            all_pos.append((gx, gy, gz))
            all_skin_bi.append(((idx0 & 0xFF, wi[0]), (idx1 & 0xFF, wi[1]), (idx2 & 0xFF, wi[2]), (idx3 & 0xFF, wi[3])))
            all_verts.extend(struct.pack(
                "<3f4B4B3f2f",
                gx, gy, gz, wi[0], wi[1], wi[2], wi[3],
                idx0 & 0xFF, idx1 & 0xFF, idx2 & 0xFF, idx3 & 0xFF,
                gnx, gny, gnz, u_q, v_q,
            ))

        ib = bytes(mesh.m_IndexBuffer)
        if mesh.m_IndexFormat == 0:
            tc = (len(ib) // 2) // 3
            for t in range(tc):
                i0, i1, i2 = struct.unpack_from("<3H", ib, t * 6)
                all_tris.append((i0 + v_offset, i2 + v_offset, i1 + v_offset))
        else:
            tc = (len(ib) // 4) // 3
            for t in range(tc):
                i0, i1, i2 = struct.unpack_from("<3I", ib, t * 12)
                all_tris.append((i0 + v_offset, i2 + v_offset, i1 + v_offset))
        v_offset += vc

    vcount = v_offset
    tri_count = len(all_tris)
    icount = tri_count * 3
    use_16 = vcount < 65536
    granny_indices = bytearray(icount * (2 if use_16 else 4))
    fmt = "<3H" if use_16 else "<3I"
    stride = 6 if use_16 else 12
    for t, (a, b, c) in enumerate(all_tris):
        struct.pack_into(fmt, granny_indices, t * stride, a, b, c)

    s_verts, s_indices, s_use_16, s_vcount, s_tri_count = decimate_granny_verts(
        bytes(all_verts), bytes(granny_indices), use_16, shadow_target
    )

    v_granny_pos = np.array(all_pos, dtype=np.float64)
    nbones = len(bone_names)
    bone_bmin = [[1e9, 1e9, 1e9] for _ in range(nbones)]
    bone_bmax = [[-1e9, -1e9, -1e9] for _ in range(nbones)]
    bone_has_v = [False] * nbones
    for vi in range(vcount):
        p = v_granny_pos[vi]
        for bi, w in all_skin_bi[vi]:
            if w > 0 and 0 <= bi < nbones:
                bone_has_v[bi] = True
                for k in range(3):
                    if p[k] < bone_bmin[bi][k]: bone_bmin[bi][k] = float(p[k])
                    if p[k] > bone_bmax[bi][k]: bone_bmax[bi][k] = float(p[k])
    gmin = v_granny_pos.min(axis=0).tolist()
    gmax = v_granny_pos.max(axis=0).tolist()
    for bi in range(nbones):
        if not bone_has_v[bi]:
            bone_bmin[bi] = gmin
            bone_bmax[bi] = gmax

    def make_fi():
        keep = []
        art_buf = (ctypes.c_uint8 * 88)()
        struct.pack_into("<Q3if12fQQ", art_buf, 0, gl.cstr("Maya"), 202200, 0, 64, 100.0, 0,0,0, 1,0,0, 0,1,0, 0,0,1, 0, 0)
        keep.append(art_buf)

        tex_buf = (ctypes.c_uint8 * 92)()
        struct.pack_into("<Q5i", tex_buf, 0, gl.cstr(f"GR2/{tex_base_name}.png"), 0, 512, 512, 0, 0)
        keep.append(tex_buf)
        tex_arr = (ctypes.c_uint64 * 1)(ctypes.addressof(tex_buf)); keep.append(tex_arr)

        mat_file = (ctypes.c_uint8 * 44)()
        struct.pack_into("<QiQQQQ", mat_file, 0, gl.cstr(f"file_{tex_base_name}"), 0, 0, ctypes.addressof(tex_buf), 0, 0)
        keep.append(mat_file)
        map_buf = (ctypes.c_uint8 * 16)()
        struct.pack_into("<QQ", map_buf, 0, gl.cstr("color"), ctypes.addressof(mat_file))
        keep.append(map_buf)
        mat_surf = (ctypes.c_uint8 * 44)()
        struct.pack_into("<QiQQQQ", mat_surf, 0, gl.cstr(f"Mat_{out_name}"), 1, ctypes.addressof(map_buf), 0, 0, 0)
        keep.append(mat_surf)
        mat_arr = (ctypes.c_uint64 * 2)(ctypes.addressof(mat_file), ctypes.addressof(mat_surf)); keep.append(mat_arr)

        bones_buf = (ctypes.c_uint8 * (nbones * 164))()
        for bi in range(nbones):
            xf = pack_transform(bone_rest_pos[bi], bone_rest_ori[bi])
            inv_raw = bone_inv_world[bi]
            inv16 = inv_raw.flatten().tolist() if hasattr(inv_raw, "flatten") else list(inv_raw)
            struct.pack_into("<Qi68s16ffQQ", bones_buf, bi * 164, gl.cstr(bone_names[bi]), bone_parents[bi], xf, *inv16, 0.0, 0, 0)
        keep.append(bones_buf)

        skel_buf = (ctypes.c_uint8 * 40)()
        struct.pack_into("<QiQiQQ", skel_buf, 0, gl.cstr(f"RIG-{out_name}"), nbones, ctypes.addressof(bones_buf), 1, 0, 0)
        keep.append(skel_buf)
        skel_arr = (ctypes.c_uint64 * 1)(ctypes.addressof(skel_buf)); keep.append(skel_arr)

        vbuf1 = (ctypes.c_uint8 * len(all_verts)).from_buffer(all_verts); keep.append(vbuf1)
        vd_buf1 = (ctypes.c_uint8 * 44)()
        struct.pack_into("<QiQiQiQ", vd_buf1, 0, gl.vtx_type_ptr, vcount, ctypes.addressof(vbuf1), 0, 0, 0, 0)
        keep.append(vd_buf1)

        sv_mut = bytearray(s_verts)
        vbuf2 = (ctypes.c_uint8 * len(sv_mut)).from_buffer(sv_mut); keep.append(vbuf2)
        vd_buf2 = (ctypes.c_uint8 * 44)()
        struct.pack_into("<QiQiQiQ", vd_buf2, 0, gl.vtx_type_ptr, s_vcount, ctypes.addressof(vbuf2), 0, 0, 0, 0)
        keep.append(vd_buf2)
        vd_arr = (ctypes.c_uint64 * 2)(ctypes.addressof(vd_buf1), ctypes.addressof(vd_buf2)); keep.append(vd_arr)

        grp1 = (ctypes.c_uint8 * 12)()
        struct.pack_into("<3i", grp1, 0, 0, 0, tri_count); keep.append(grp1)
        ibuf1 = (ctypes.c_uint8 * len(granny_indices)).from_buffer(granny_indices); keep.append(ibuf1)
        tt1 = (ctypes.c_uint8 * 132)()
        if use_16:
            struct.pack_into("<iQiQiQ", tt1, 0, 1, ctypes.addressof(grp1), 0, 0, icount, ctypes.addressof(ibuf1))
        else:
            struct.pack_into("<iQiQiQ", tt1, 0, 1, ctypes.addressof(grp1), icount, ctypes.addressof(ibuf1), 0, 0)
        keep.append(tt1)

        si_mut = bytearray(s_indices)
        grp2 = (ctypes.c_uint8 * 12)()
        struct.pack_into("<3i", grp2, 0, 0, 0, s_tri_count); keep.append(grp2)
        ibuf2 = (ctypes.c_uint8 * len(si_mut)).from_buffer(si_mut); keep.append(ibuf2)
        tt2 = (ctypes.c_uint8 * 132)()
        if s_use_16:
            struct.pack_into("<iQiQiQ", tt2, 0, 1, ctypes.addressof(grp2), 0, 0, s_tri_count * 3, ctypes.addressof(ibuf2))
        else:
            struct.pack_into("<iQiQiQ", tt2, 0, 1, ctypes.addressof(grp2), s_tri_count * 3, ctypes.addressof(ibuf2), 0, 0)
        keep.append(tt2)
        tt_arr = (ctypes.c_uint64 * 2)(ctypes.addressof(tt1), ctypes.addressof(tt2)); keep.append(tt_arr)

        mb1 = (ctypes.c_uint64 * 1)(ctypes.addressof(mat_surf)); keep.append(mb1)
        mb2 = (ctypes.c_uint64 * 1)(ctypes.addressof(mat_surf)); keep.append(mb2)

        bb1 = (ctypes.c_uint8 * (nbones * 44))()
        bb2 = (ctypes.c_uint8 * (nbones * 44))()
        for bi in range(nbones):
            struct.pack_into("<Q6fiQ", bb1, bi * 44, gl.cstr(bone_names[bi]), *bone_bmin[bi], *bone_bmax[bi], 0, 0)
            struct.pack_into("<Q6fiQ", bb2, bi * 44, gl.cstr(bone_names[bi]), *bone_bmin[bi], *bone_bmax[bi], 0, 0)
        keep.append(bb1); keep.append(bb2)

        mesh_buf = (ctypes.c_uint8 * 76)()
        struct.pack_into(
            "<QQiQQiQiQQQ", mesh_buf, 0,
            gl.cstr(f"{out_name}_Mesh"), ctypes.addressof(vd_buf1), 0, 0, ctypes.addressof(tt1),
            1, ctypes.addressof(mb1), nbones, ctypes.addressof(bb1), 0, 0,
        )
        keep.append(mesh_buf)

        shadow_buf = (ctypes.c_uint8 * 76)()
        struct.pack_into(
            "<QQiQQiQiQQQ", shadow_buf, 0,
            gl.cstr(f"{out_name}ShadowMesh_MeshShape"), ctypes.addressof(vd_buf2), 0, 0, ctypes.addressof(tt2),
            1, ctypes.addressof(mb2), nbones, ctypes.addressof(bb2), 0, 0,
        )
        keep.append(shadow_buf)

        mesh_arr = (ctypes.c_uint64 * 2)(ctypes.addressof(mesh_buf), ctypes.addressof(shadow_buf)); keep.append(mesh_arr)
        meshb_buf = (ctypes.c_uint64 * 2)(ctypes.addressof(mesh_buf), ctypes.addressof(shadow_buf)); keep.append(meshb_buf)

        xf_ident = pack_transform((0.0, 0.0, 0.0), (0.0, 0.0, 0.0, 1.0))
        mod_buf = (ctypes.c_uint8 * 112)()
        struct.pack_into("<QQ68siQQQ", mod_buf, 0, gl.cstr(out_name), ctypes.addressof(skel_buf), xf_ident, 2, ctypes.addressof(meshb_buf), 0, 0)
        keep.append(mod_buf)
        mod_arr = (ctypes.c_uint64 * 1)(ctypes.addressof(mod_buf)); keep.append(mod_arr)

        fi_buf = (ctypes.c_uint8 * 148)()
        struct.pack_into(
            "<3Q" + "iQ" * 9 + "2Q", fi_buf, 0,
            ctypes.addressof(art_buf), 0, gl.cstr(f"GR2/{out_name}.fbx"),
            1, ctypes.addressof(tex_arr),
            2, ctypes.addressof(mat_arr),
            1, ctypes.addressof(skel_arr),
            2, ctypes.addressof(vd_arr),
            2, ctypes.addressof(tt_arr),
            2, ctypes.addressof(mesh_arr),
            1, ctypes.addressof(mod_arr),
            0, 0, 0, 0, 0, 0,
        )
        keep.append(fi_buf)
        return fi_buf, keep

    return make_fi, vcount, tri_count


def _extract_and_write_texture(
    tex_bundle_path: str,
    tex_asset: str,
    tex_base_name: str,
    out_dir: pathlib.Path,
    *,
    submesh_tex_asset: str | None = None,
    tint: list[float] | None = None,
    emissive_asset: str | None = None,
    bake_emissive: float = 0.0,
    emissive_color: list[float] | None = None,
    region_tints: list[dict] | None = None,
    overlay_path: str | None = None,
    pkg_name: str | None = None,
    merge_pkg: str | None = None,
    save_png: bool = False,
) -> tuple[pathlib.Path, bool]:
    env_t = UnityPy.load(tex_bundle_path)
    all_tex = {}
    for obj in env_t.objects:
        if obj.type.name == "Texture2D":
            tx = obj.read()
            all_tex[tx.m_Name] = tx
    if tex_asset not in all_tex:
        raise RuntimeError(f"Texture2D '{tex_asset}' not found in {tex_bundle_path} (available: {list(all_tex)})")
    img = all_tex[tex_asset].image.convert("RGBA")

    submesh_u_split = False
    if submesh_tex_asset:
        if submesh_tex_asset not in all_tex:
            raise RuntimeError(f"Submesh Texture2D '{submesh_tex_asset}' not found in {tex_bundle_path}")
        left = img.resize((256, 512), Image.Resampling.LANCZOS)
        right = all_tex[submesh_tex_asset].image.convert("RGBA").resize((256, 512), Image.Resampling.LANCZOS)
        atlas = Image.new("RGBA", (512, 512), (0, 0, 0, 255))
        atlas.paste(left, (0, 0))
        atlas.paste(right, (256, 0))
        img = atlas
        submesh_u_split = True

    if tint is not None or (bake_emissive and bake_emissive > 0.0) or region_tints:
        arr = np.array(img, dtype=np.float32)
        if tint is not None:
            arr[:, :, 0] *= float(tint[0])
            arr[:, :, 1] *= float(tint[1])
            arr[:, :, 2] *= float(tint[2])
        if region_tints:
            H, W = arr.shape[:2]
            for rt in region_tints:
                u0, v0, u1, v1 = [float(x) for x in rt.get("rect", [0.0, 0.0, 1.0, 1.0])]
                x0, x1 = max(0, int(round(u0 * W))), min(W, int(round(u1 * W)))
                y0, y1 = max(0, int(round(v0 * H))), min(H, int(round(v1 * H)))
                mul = rt.get("mul")
                add = rt.get("add")
                if mul is not None:
                    arr[y0:y1, x0:x1, 0] *= float(mul[0])
                    arr[y0:y1, x0:x1, 1] *= float(mul[1])
                    arr[y0:y1, x0:x1, 2] *= float(mul[2])
                if add is not None:
                    arr[y0:y1, x0:x1, 0] += float(add[0])
                    arr[y0:y1, x0:x1, 1] += float(add[1])
                    arr[y0:y1, x0:x1, 2] += float(add[2])
        if bake_emissive > 0.0 and emissive_asset and emissive_asset in all_tex:
            em = all_tex[emissive_asset].image.convert("RGBA").resize(img.size, Image.Resampling.LANCZOS)
            em_arr = np.array(em, dtype=np.float32)
            ec = emissive_color if emissive_color is not None else [1.0, 1.0, 1.0]
            arr[:, :, 0] += em_arr[:, :, 0] * float(bake_emissive) * float(ec[0])
            arr[:, :, 1] += em_arr[:, :, 1] * float(bake_emissive) * float(ec[1])
            arr[:, :, 2] += em_arr[:, :, 2] * float(bake_emissive) * float(ec[2])
        img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")

    if overlay_path:
        img = apply_overlay_image(img, overlay_path)

    if save_png:
        img.resize((512, 512), Image.Resampling.LANCZOS).save(out_dir / f"{tex_base_name}.png")

    out_pkg = pathlib.Path(merge_pkg) if merge_pkg else (out_dir / f"{pkg_name or tex_base_name}.pkg")
    if merge_pkg:
        merge_single_texture_into_pkg(img, tex_base_name, out_pkg)
    else:
        write_single_texture_pkg(img, tex_base_name, out_pkg)
    return out_pkg, submesh_u_split


def _pick_best_avatar(env, bone_names: list[str]):
    bset = set(bone_names)
    best_av, best_ov = None, -1
    for obj in env.objects:
        if obj.type.name == "Avatar":
            av = obj.read()
            leaves = {p.split("/")[-1] for _, p in getattr(av, "m_TOS", [])}
            ov = len(bset & leaves)
            if ov > best_ov:
                best_ov = ov
                best_av = av
    return best_av


def build_combined_from_recipe(
    recipe: dict,
    sworn_dir: pathlib.Path,
    mod_dir: pathlib.Path | None,
    out_dir: pathlib.Path,
    granny_dll: str | None = None,
    ref_sdb: str | None = None,
    save_png: bool = False,
) -> dict:
    out_dir.mkdir(parents=True, exist_ok=True)
    gl = GrannyLib(find_granny_dll(granny_dll), find_ref_sdb(ref_sdb))

    pack_name = recipe["out_name"]
    write_sdb = bool(recipe.get("write_sdb", True))
    prim = recipe["primary"]

    # 1. Build primary rigged character mesh
    prim_model_path = _resolve_sworn_bundle(sworn_dir, prim["bundle"])
    prim_tex_path = _resolve_sworn_bundle(sworn_dir, prim.get("tex_bundle", prim["bundle"]))
    prim_out_name = prim.get("out_name", pack_name)
    prim_tex_name = prim.get("tex_name", f"{prim_out_name}_Albedo")

    env_p = UnityPy.load(prim_model_path)
    prim_shadow_target = int(prim.get("shadow_target", BODY_SHADOW_TARGET))

    if prim.get("kind", "skinned") == "rigid":
        # Standalone 1-bone rigid MeshFilter prop (e.g. SwornCrystalSpawner, SwornCrystalBeacon, Sworn_Pedestal)
        prim_pkg, _ = _extract_and_write_texture(
            prim_tex_path,
            prim["tex_asset"],
            prim_tex_name,
            out_dir,
            submesh_tex_asset=prim.get("submesh_tex_asset"),
            tint=prim.get("tint"),
            emissive_asset=prim.get("emissive_asset"),
            bake_emissive=float(prim.get("bake_emissive", 0.0)),
            emissive_color=prim.get("emissive_color"),
            region_tints=prim.get("region_tints"),
            overlay_path=_resolve_mod_path(mod_dir, prim.get("overlay")),
            pkg_name=prim.get("pkg_name"),
            merge_pkg=_resolve_mod_path(mod_dir, prim.get("merge_pkg")),
            save_png=save_png,
        )
        mname = prim["mesh"]
        min_v = prim.get("min_verts")
        max_v = prim.get("max_verts")
        cand_meshes = []
        for obj in env_p.objects:
            if obj.type.name == "Mesh":
                um = obj.read()
                if um.m_Name != mname:
                    continue
                vc_u = um.m_VertexData.m_VertexCount
                if min_v is not None and vc_u < min_v:
                    continue
                if max_v is not None and vc_u > max_v:
                    continue
                cand_meshes.append((vc_u, um))
        if not cand_meshes:
            raise RuntimeError(f"Rigid primary Mesh '{mname}' not found in {prim['bundle']}")
        cand_meshes.sort(key=lambda x: -x[0])
        unity_mesh = cand_meshes[0][1]

        R_pre = unity_euler_to_mat3(*(prim.get("pre_euler", [0.0, 0.0, 0.0])))
        s_pre = np.array(prim.get("pre_scale", [1.0, 1.0, 1.0]), dtype=np.float64)
        p_pre = np.array(prim.get("pre_pos", [0.0, 0.0, 0.0]), dtype=np.float64)
        R_sock = unity_euler_to_mat3(*(prim.get("euler", [0.0, 0.0, 0.0])))
        s_sock = np.array(prim.get("scale", [1.0, 1.0, 1.0]), dtype=np.float64)
        p_sock = np.array(prim.get("pos", [0.0, 0.0, 0.0]), dtype=np.float64)

        def _make_prim_xform(Rp, sp, pp, Rs, ss, ps):
            return lambda pos, norm: (
                Rs @ ((Rp @ (pos * sp) + pp) * ss) + ps,
                Rs @ ((Rp @ (norm / sp)) / ss),
            )

        prim_xform = _make_prim_xform(R_pre, s_pre, p_pre, R_sock, s_sock, p_sock)
        root_bname = prim.get("root_bone_name") or f"{prim_out_name}_Root"
        root_rpos = tuple(float(v) for v in prim.get("root_rest_pos", [0.0, 0.0, 0.0]))
        prim_shadow_rigid = int(prim.get("shadow_target", WEAPON_SHADOW_TARGET))
        mesh_builder, pvc, ptc, _ = make_rigid_prop_fi_builder(
            gl, prim_out_name, prim_tex_name, unity_mesh, prim_xform,
            shadow_target=prim_shadow_rigid, bone_name=root_bname, root_rest_pos=root_rpos,
        )
        bone_names = [root_bname]
        bone_parents = [-1]
        bone_rest_pos = [root_rpos]
        bone_rest_ori = [(0.0, 0.0, 0.0, 1.0)]
        rig_pos = (0.0, 0.0, 0.0)
        rig_ori = (0.0, 0.0, 0.0, 1.0)
        av = None
        smr = None
    elif prim.get("quad_atlas_parts"):
        # Multi-SMR combined-skeleton UV atlas (2x2 quadrants by default, or explicit px_rect/uv_rect)
        env_t = UnityPy.load(prim_tex_path)
        all_tex = {o.read().m_Name: o.read() for o in env_t.objects if o.type.name == "Texture2D"}
        atlas = Image.new("RGBA", (512, 512), (0, 0, 0, 255))
        for qspec in prim["quad_atlas_textures"]:
            tname = qspec["tex_asset"]
            if tname not in all_tex:
                raise RuntimeError(f"Quad atlas Texture2D '{tname}' not found in {prim_tex_path}")
            if "px_rect" in qspec:
                px0, py0, pw, ph = [int(v) for v in qspec["px_rect"]]
            else:
                qx, qy = int(qspec["qx"]), int(qspec["qy"])
                px0, py0, pw, ph = qx * 256, qy * 256, 256, 256
            qimg = all_tex[tname].image.convert("RGBA").resize((pw, ph), Image.Resampling.LANCZOS)
            atlas.paste(qimg, (px0, py0))
        if prim.get("tint") is not None:
            tarr = np.array(atlas, dtype=np.float32)
            tarr[:, :, 0] *= float(prim["tint"][0])
            tarr[:, :, 1] *= float(prim["tint"][1])
            tarr[:, :, 2] *= float(prim["tint"][2])
            atlas = Image.fromarray(np.clip(tarr, 0, 255).astype(np.uint8), "RGBA")
        if prim.get("overlay"):
            atlas = apply_overlay_image(atlas, _resolve_mod_path(mod_dir, prim["overlay"]))
        if save_png:
            atlas.save(out_dir / f"{prim_tex_name}.png")
        prim_pkg = out_dir / f"{prim.get('pkg_name') or prim_tex_name}.pkg"
        write_single_texture_pkg(atlas, prim_tex_name, prim_pkg)

        smr, mesh = _select_smr(
            env_p, prim.get("smr_filter"),
            parent_filter=prim.get("parent_filter"),
            min_verts=prim.get("min_verts"), max_verts=prim.get("max_verts"),
            prefer_rotated_smr=bool(prim.get("prefer_rotated_smr", False)),
        )
        bone_names, bone_parents, bone_rest_pos, bone_rest_ori, bone_inv_world, rig_pos, rig_ori = extract_skeleton_from_smr(smr)
        val_tr = smr.m_GameObject.read().m_Transform.read()
        vq_rot = np.array([val_tr.m_LocalRotation.x, val_tr.m_LocalRotation.y, val_tr.m_LocalRotation.z, val_tr.m_LocalRotation.w], dtype=np.float64)
        rot_mat3 = q_to_mat4(vq_rot)[:3, :3].T
        bone_rest_pos, bone_rest_ori, bone_inv_world = _apply_bindpose_skeleton(
            mesh, rot_mat3, bone_parents, bone_rest_pos, bone_rest_ori, bone_inv_world, prim.get("use_bindpose")
        )
        av = _pick_best_avatar(env_p, bone_names)
        parts = []
        for pspec in prim["quad_atlas_parts"]:
            psmr, pmesh = _select_smr(
                env_p, pspec.get("smr_filter"),
                parent_filter=pspec.get("parent_filter", prim.get("parent_filter")),
                min_verts=pspec.get("min_verts"), max_verts=pspec.get("max_verts"),
                prefer_rotated_smr=bool(pspec.get("prefer_rotated_smr", prim.get("prefer_rotated_smr", False))),
            )
            if "uv_rect" in pspec:
                u0, v0, du, dv = [float(v) for v in pspec["uv_rect"]]
                parts.append((psmr, pmesh, u0, v0, du, dv))
            else:
                parts.append((psmr, pmesh, int(pspec["qx"]), int(pspec["qy"])))
        mesh_builder, pvc, ptc = _build_multi_smr_quad_mesh_fi(
            gl, prim_out_name, prim_tex_name, parts,
            bone_names, bone_parents, bone_rest_pos, bone_rest_ori, bone_inv_world,
            shadow_target=prim_shadow_target,
        )
    else:
        prim_pkg, prim_u_split = _extract_and_write_texture(
            prim_tex_path,
            prim["tex_asset"],
            prim_tex_name,
            out_dir,
            submesh_tex_asset=prim.get("submesh_tex_asset"),
            tint=prim.get("tint"),
            emissive_asset=prim.get("emissive_asset"),
            bake_emissive=float(prim.get("bake_emissive", 0.0)),
            emissive_color=prim.get("emissive_color"),
            region_tints=prim.get("region_tints"),
            overlay_path=_resolve_mod_path(mod_dir, prim.get("overlay")),
            pkg_name=prim.get("pkg_name"),
            merge_pkg=_resolve_mod_path(mod_dir, prim.get("merge_pkg")),
            save_png=save_png,
        )

        smr, mesh = _select_smr(
            env_p, prim.get("smr_filter"),
            parent_filter=prim.get("parent_filter"),
            min_verts=prim.get("min_verts"), max_verts=prim.get("max_verts"),
            prefer_rotated_smr=bool(prim.get("prefer_rotated_smr", False)),
        )
        bone_names, bone_parents, bone_rest_pos, bone_rest_ori, bone_inv_world, rig_pos, rig_ori = extract_skeleton_from_smr(smr)
        av = _pick_best_avatar(env_p, bone_names)

        val_tr = smr.m_GameObject.read().m_Transform.read()
        vq_rot = np.array([val_tr.m_LocalRotation.x, val_tr.m_LocalRotation.y, val_tr.m_LocalRotation.z, val_tr.m_LocalRotation.w], dtype=np.float64)
        rot_mat3 = q_to_mat4(vq_rot)[:3, :3].T
        bone_rest_pos, bone_rest_ori, bone_inv_world = _apply_bindpose_skeleton(
            mesh, rot_mat3, bone_parents, bone_rest_pos, bone_rest_ori, bone_inv_world, prim.get("use_bindpose")
        )

        mesh_builder, pvc, ptc = build_granny_mesh_fi(
            gl, prim_out_name, prim_tex_name, mesh, rot_mat3,
            bone_names, bone_parents, bone_rest_pos, bone_rest_ori, bone_inv_world,
            submesh_u_split=prim_u_split, shadow_target_override=prim_shadow_target,
        )

    is_humanoid_av = (
        av is not None
        and hasattr(av, "m_Avatar")
        and hasattr(av.m_Avatar, "m_Human")
        and av.m_Avatar.m_Human.data is not None
        and len(av.m_Avatar.m_Human.data.m_HumanBoneIndex) > 0
    )

    builders: list[tuple[str, object]] = [(f"{prim_out_name}_Mesh", mesh_builder)]
    mesh_summaries = [{
        "entry": f"{prim_out_name}_Mesh",
        "tex": f"GR2/{prim_tex_name}.png",
        "pkg": prim_pkg.name,
        "verts": pvc,
        "tris": ptc,
        "bones": len(bone_names),
    }]
    pkg_paths = [str(prim_pkg)]

    # 2. Sample primary + multi-bundle clips
    extra_bone_hashes = build_smr_ancestor_hash_map(smr)
    hash_to_bi = _build_bone_hash_map(bone_names, bone_parents, av, extra_bone_hashes=extra_bone_hashes)
    sampled_clips: dict[str, tuple[float, list[float], list, list]] = {}
    clip_order: list[str] = []

    for cset in recipe.get("clip_sets", []):
        cbundle = _resolve_sworn_bundle(sworn_dir, cset["bundle"])
        env_c = env_p if os.path.abspath(cbundle) == os.path.abspath(prim_model_path) else UnityPy.load(cbundle)
        clip_map: dict[str, str] = cset.get("clip_map", {})
        prefix = cset.get("prefix", f"{prim_out_name}_")
        rig_filter = cset.get("name_prefix")  # e.g. "RIG-Monk|"
        cset_root_euler = cset.get("root_euler_deg")
        if cset_root_euler is None and cset.get("root_pitch_x_deg") is not None:
            cset_root_euler = [float(cset["root_pitch_x_deg"]), 0.0, 0.0]
        cset_root_offset = cset.get("root_offset")

        clips_found = {}
        for obj in env_c.objects:
            if obj.type.name != "AnimationClip":
                continue
            ac = obj.read()
            if ac.m_MuscleClip.m_StopTime - ac.m_MuscleClip.m_StartTime <= 0:
                continue
            if ac.m_Name in ("Clip Parameters", "Track Parameters"):
                continue
            if rig_filter and not ac.m_Name.startswith(rig_filter):
                continue
            clips_found[ac.m_Name] = ac

        if clip_map:
            # Explicit deterministic order from clip_map
            for unity_name, entry_name in clip_map.items():
                if unity_name not in clips_found:
                    raise RuntimeError(f"AnimationClip '{unity_name}' not found in {cset['bundle']} (available: {sorted(clips_found)})")
                ac = clips_found[unity_name]
                dur, times, bpos, bori = sample_clip(
                    ac, av, bone_names, bone_rest_pos, bone_rest_ori, rig_pos, rig_ori,
                    bone_parents=bone_parents, extra_bone_hashes=extra_bone_hashes,
                )
                bpos, bori = _apply_clip_root_transform(bpos, bori, bone_parents, cset_root_euler, cset_root_offset)
                sampled_clips[entry_name] = (dur, times, bpos, bori)
                clip_order.append(entry_name)
        else:
            # Auto-match clips compatible with skeleton
            best_clips = {}
            for cname, ac in sorted(clips_found.items()):
                matched, _ = _count_clip_bone_matches(ac, hash_to_bi)
                human_binds = sum(1 for b in ac.m_ClipBindingConstant.genericBindings if b.path == 0 and b.attribute >= 7) if is_humanoid_av else 0
                if matched > 0:
                    score = (matched, -abs(matched - len(bone_names)), cname)
                elif human_binds >= 10:
                    score = (human_binds, 0, cname)
                else:
                    continue
                short = cname.split("|")[-1].strip()
                short_clean = re.sub(r"[^A-Za-z0-9]+", "", short) or "Clip"
                entry_name = f"{prefix}{short_clean}_C_00"
                prev = best_clips.get(entry_name)
                if prev is None or score > prev[0]:
                    best_clips[entry_name] = (score, cname, ac)
            for entry_name, (_, cname, ac) in sorted(best_clips.items()):
                dur, times, bpos, bori = sample_clip(
                    ac, av, bone_names, bone_rest_pos, bone_rest_ori, rig_pos, rig_ori,
                    bone_parents=bone_parents, extra_bone_hashes=extra_bone_hashes,
                )
                bpos, bori = _apply_clip_root_transform(bpos, bori, bone_parents, cset_root_euler, cset_root_offset)
                sampled_clips[entry_name] = (dur, times, bpos, bori)
                clip_order.append(entry_name)

    for entry_name in clip_order:
        dur, times, bpos, bori = sampled_clips[entry_name]
        builders.append((entry_name, make_anim_fi_builder(gl, prim_out_name, entry_name, dur, times, bone_names, bpos, bori)))

    # 3. Build deterministic time-sliced sub-clips
    slice_count = 0
    for sl in recipe.get("clip_slices", []):
        out_clip = sl["output_clip"]
        src_clip = sl["source_clip"]
        if src_clip not in sampled_clips:
            raise RuntimeError(f"clip_slices references unknown source_clip '{src_clip}'")
        _, s_times, s_pos, s_ori = sampled_clips[src_clip]
        sdur, otimes, opos, oori = slice_sampled_clip(
            s_times, s_pos, s_ori,
            float(sl["t_start"]), float(sl["t_end"]), float(sl["out_duration"]),
            fps=float(sl.get("fps", 30.0)),
        )
        builders.append((out_clip, make_anim_fi_builder(gl, prim_out_name, out_clip, sdur, otimes, bone_names, opos, oori)))
        slice_count += 1

    # 3b. Optional deterministic single-bone procedural rigid-prop clips (hover/spin/charge/pulse/death)
    proc_count = 0
    for pc in recipe.get("procedural_clips", []):
        ename = pc["entry_name"]
        dur = float(pc["duration"])
        dt = float(pc.get("dt", 0.05))
        nkeys = max(2, int(round(dur / dt)) + 1)
        times = [round(min(dur, i * dt), 6) for i in range(nkeys)]
        times[-1] = dur
        base_x = float(pc.get("base_x", 0.0))
        base_y = float(pc.get("base_y", bone_rest_pos[0][1]))
        base_z = float(pc.get("base_z", 0.0))
        bob_amp = float(pc.get("bob_amp", 0.0))
        bob_cycles = float(pc.get("bob_cycles", 1.0))
        rise_amp = float(pc.get("rise_amp", 0.0))
        drop_amp = float(pc.get("drop_amp", 0.0))
        shake_x_amp = float(pc.get("shake_x_amp", 0.0))
        shake_x_cycles = float(pc.get("shake_x_cycles", 3.0))
        yaw_mode = pc.get("yaw_mode", "linear")
        yaw_deg = float(pc.get("yaw_deg", 0.0))
        wobble_deg = float(pc.get("wobble_deg", 0.0))
        wobble_cycles = float(pc.get("wobble_cycles", 2.0))

        pos_track = []
        ori_track = []
        for t in times:
            u = (t / dur) if dur > 0 else 0.0
            px = base_x + shake_x_amp * math.sin(2.0 * math.pi * shake_x_cycles * u)
            py = base_y + bob_amp * math.sin(2.0 * math.pi * bob_cycles * u) + rise_amp * math.sin(math.pi * u) - drop_amp * (u * u)
            pz = base_z
            pos_track.append((px, py, pz))

            if yaw_mode == "sine":
                yaw = math.radians(yaw_deg) * math.sin(2.0 * math.pi * u)
            else:
                yaw = math.radians(yaw_deg) * u
            hy = 0.5 * yaw
            qy = (0.0, math.sin(hy), 0.0, math.cos(hy))

            if wobble_deg != 0.0:
                wx = math.radians(wobble_deg) * math.sin(2.0 * math.pi * wobble_cycles * u)
                wz = math.radians(wobble_deg) * math.cos(2.0 * math.pi * wobble_cycles * u) * 0.7
                hx, hz = 0.5 * wx, 0.5 * wz
                # q_yaw * q_x * q_z
                qx = (math.sin(hx), 0.0, 0.0, math.cos(hx))
                qz = (0.0, 0.0, math.sin(hz), math.cos(hz))
                def _qmul(a, b):
                    ax, ay, az, aw = a
                    bx, by, bz, bw = b
                    return (
                        aw*bx + ax*bw + ay*bz - az*by,
                        aw*by - ax*bz + ay*bw + az*bx,
                        aw*bz + ax*by - ay*bx + az*bw,
                        aw*bw - ax*bx - ay*by - az*bz,
                    )
                q = _qmul(_qmul(qy, qx), qz)
                n = math.sqrt(sum(c * c for c in q)) or 1.0
                q = tuple(c / n for c in q)
            else:
                q = qy
            ori_track.append(q)

        bpos = [pos_track] + [[bone_rest_pos[bi]] * nkeys for bi in range(1, len(bone_names))]
        bori = [ori_track] + [[bone_rest_ori[bi]] * nkeys for bi in range(1, len(bone_names))]
        builders.append((ename, make_anim_fi_builder(gl, prim_out_name, ename, dur, times, bone_names, bpos, bori)))
        proc_count += 1

    # 4. Build all attached weapon/prop meshes into the SAME .gpk + .sdb!
    for att in recipe.get("attachments", []):
        att_name = att["out_name"]
        att_tex_name = att.get("tex_name", f"{att_name}_Albedo")
        att_kind = att.get("kind", "rigid")  # "rigid" (MeshFilter) or "skinned" (SkinnedMeshRenderer)
        att_shadow = int(att.get("shadow_target", WEAPON_SHADOW_TARGET))
        att_model_path = _resolve_sworn_bundle(sworn_dir, att["bundle"])
        att_tex_path = _resolve_sworn_bundle(sworn_dir, att.get("tex_bundle", att["bundle"]))

        att_pkg, att_u_split = _extract_and_write_texture(
            att_tex_path,
            att["tex_asset"],
            att_tex_name,
            out_dir,
            submesh_tex_asset=att.get("submesh_tex_asset"),
            tint=att.get("tint"),
            emissive_asset=att.get("emissive_asset"),
            bake_emissive=float(att.get("bake_emissive", 0.0)),
            emissive_color=att.get("emissive_color"),
            overlay_path=_resolve_mod_path(mod_dir, att.get("overlay")),
            pkg_name=att.get("pkg_name"),
            merge_pkg=_resolve_mod_path(mod_dir, att.get("merge_pkg")),
            save_png=save_png,
        )
        pkg_paths.append(str(att_pkg))

        env_a = UnityPy.load(att_model_path)
        if att_kind == "rigid":
            mname = att["mesh"]
            unity_mesh = next(
                (obj.read() for obj in env_a.objects if obj.type.name == "Mesh" and obj.read().m_Name == mname),
                None,
            )
            if unity_mesh is None:
                raise RuntimeError(f"Rigid attachment Mesh '{mname}' not found in {att['bundle']}")
            if att.get("auto_from_bone"):
                xform_fn, _ = find_transform_chain_to_bone(env_a, mname, att["auto_from_bone"])
            else:
                R_pre = unity_euler_to_mat3(*(att.get("pre_euler", [0.0, 0.0, 0.0])))
                s_pre = np.array(att.get("pre_scale", [1.0, 1.0, 1.0]), dtype=np.float64)
                p_pre = np.array(att.get("pre_pos", [0.0, 0.0, 0.0]), dtype=np.float64)
                R_sock = unity_euler_to_mat3(*(att.get("euler", [0.0, 0.0, 0.0])))
                s_sock = np.array(att.get("scale", [1.0, 1.0, 1.0]), dtype=np.float64)
                p_sock = np.array(att.get("pos", [0.0, 0.0, 0.0]), dtype=np.float64)

                def _make_xform(Rp, sp, pp, Rs, ss, ps):
                    return lambda pos, norm: (
                        Rs @ ((Rp @ (pos * sp) + pp) * ss) + ps,
                        Rs @ ((Rp @ (norm / sp)) / ss),
                    )
                xform_fn = _make_xform(R_pre, s_pre, p_pre, R_sock, s_sock, p_sock)

            att_builder, avc, atc, asvc = make_rigid_prop_fi_builder(
                gl, att_name, att_tex_name, unity_mesh, xform_fn, shadow_target=att_shadow
            )
            builders.append((f"{att_name}_Mesh", att_builder))
            mesh_summaries.append({
                "entry": f"{att_name}_Mesh",
                "tex": f"GR2/{att_tex_name}.png",
                "pkg": att_pkg.name,
                "verts": avc,
                "tris": atc,
                "shadow_verts": asvc,
                "bones": 1,
            })
        elif att_kind == "skinned":
            a_smr, a_mesh = _select_smr(env_a, att.get("smr_filter"))
            ab_names, ab_parents, ab_rpos, ab_rori, ab_invw, _, _ = extract_skeleton_from_smr(a_smr)
            atr = a_smr.m_GameObject.read().m_Transform.read()
            aq = np.array([atr.m_LocalRotation.x, atr.m_LocalRotation.y, atr.m_LocalRotation.z, atr.m_LocalRotation.w], dtype=np.float64)
            arot = q_to_mat4(aq)[:3, :3].T
            share_rig = bool(att.get("share_primary_rig", False))
            att_model_name = att.get("model_name") or (prim_out_name if share_rig else None)
            att_skel_name = att.get("skel_name") or (f"RIG-{prim_out_name}" if share_rig else None)
            att_builder, avc, atc = build_granny_mesh_fi(
                gl, att_name, att_tex_name, a_mesh, arot,
                ab_names, ab_parents, ab_rpos, ab_rori, ab_invw,
                submesh_u_split=att_u_split, shadow_target_override=att_shadow,
                model_name_override=att_model_name, skel_name_override=att_skel_name,
            )
            builders.append((f"{att_name}_Mesh", att_builder))
            mesh_summaries.append({
                "entry": f"{att_name}_Mesh",
                "tex": f"GR2/{att_tex_name}.png",
                "pkg": att_pkg.name,
                "verts": avc,
                "tris": atc,
                "bones": len(ab_names),
            })
        else:
            raise ValueError(f"Unsupported attachment kind '{att_kind}' (expected 'rigid' or 'skinned')")

    # 5. Write ONE unified <pack_name>.gpk + <pack_name>.sdb via GrannyLib's 2-pass SDB builder!
    out_gpk = out_dir / f"{pack_name}.gpk"
    out_sdb = out_dir / f"{pack_name}.sdb"
    crc, str_count, ecnt = gl.build_sdb_and_gpk(builders, str(out_sdb), str(out_gpk), write_sdb=write_sdb)

    return {
        "out_name": pack_name,
        "gpk": str(out_gpk),
        "sdb": str(out_sdb) if write_sdb else None,
        "sdb_crc": crc,
        "sdb_string_count": str_count,
        "entry_count": ecnt,
        "clip_count": len(clip_order) + slice_count + proc_count,
        "base_clip_count": len(clip_order),
        "sliced_clip_count": slice_count,
        "procedural_clip_count": proc_count,
        "meshes": mesh_summaries,
        "pkgs": pkg_paths,
        "entries": [b[0] for b in builders],
    }


def main() -> None:
    p = argparse.ArgumentParser(description="Build a combined multi-model Hades II .gpk + .sdb and BC7 .pkg textures from a JSON recipe.")
    p.add_argument("--recipe", required=True, help="Path to combined build recipe JSON (mod-relative or absolute)")
    p.add_argument("--sworn-dir", default=r"C:\Program Files (x86)\Steam\steamapps\common\SWORN\SWORN_Data\StreamingAssets\aa\StandaloneWindows64", help="Path to SWORN StandaloneWindows64 bundle folder (READ-ONLY)")
    p.add_argument("--mod-dir", help="Optional mod root directory for resolving relative overlay/recipe paths")
    p.add_argument("--out-dir", required=True, help="Output directory for .gpk, .sdb, and .pkg files")
    p.add_argument("--save-png", action="store_true", help="Also save 512x512 RGBA PNG previews")
    p.add_argument("--json-summary", action="store_true", help="Emit machine-readable JSON summary to stdout")
    p.add_argument("--granny-dll", help="Optional explicit path to granny2_x64.dll")
    p.add_argument("--ref-sdb", help="Optional explicit path to reference Blank.sdb")
    args = p.parse_args()

    mod_dir = pathlib.Path(args.mod_dir) if args.mod_dir else None
    recipe_path = pathlib.Path(args.recipe)
    if not recipe_path.is_absolute() and mod_dir is not None:
        recipe_path = mod_dir / recipe_path
    with open(recipe_path, "r", encoding="utf-8") as f:
        recipe = json.load(f)

    summary = build_combined_from_recipe(
        recipe,
        sworn_dir=pathlib.Path(args.sworn_dir),
        mod_dir=mod_dir,
        out_dir=pathlib.Path(args.out_dir),
        granny_dll=args.granny_dll,
        ref_sdb=args.ref_sdb,
        save_png=args.save_png,
    )

    if args.json_summary:
        print(json.dumps(summary, indent=2))
    else:
        print(f"Built combined pack '{summary['out_name']}':")
        print(f"  GPK: {summary['gpk']} ({summary['entry_count']} entries: {len(summary['meshes'])} meshes + {summary['clip_count']} clips)")
        if summary["sdb"]:
            print(f"  SDB: {summary['sdb']} (crc={summary['sdb_crc']:#010x}, strings={summary['sdb_string_count']})")
        for m in summary["meshes"]:
            print(f"  Mesh: {m['entry']:26s} verts={m['verts']:5d} bones={m['bones']:2d} tex={m['tex']}")


if __name__ == "__main__":
    main()
