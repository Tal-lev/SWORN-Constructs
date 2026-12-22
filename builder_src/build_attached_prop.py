#!/usr/bin/env python3
r"""
Export a rigid Unity MeshFilter prop/weapon (for multi-object characters like
Camelot's Bow Knight + BowKnight_Bow) into a 1-bone Hades II .gpk (main mesh +
decimated <=80-vert ShadowMesh_MeshShape) and a 512x512 BC7 .pkg.

In Unity, characters often keep armor/body as a SkinnedMeshRenderer and hold a
weapon as a separate child GameObject (MeshFilter + MeshRenderer) under a hand
bone (e.g. 'hand.r' or 'hand.l') or intermediate socket Transform.
Because Hades II's `Attachments = { { Name = "...", ToBone = "hand.r" } }` spawns
the attachment at the bone origin in Hades II Granny space, baking the Unity
child socket's localPosition / localRotation / localScale into the weapon's
vertices ensures the weapon aligns identically in Hades II.

Usage examples:
  # 1. Camelot Bow Knight preset (matches BowKnight + BowKnight_Bow in the mod)
  python build_attached_prop.py --preset bowknight_bow --out-dir ./out --save-png

  # 2. Auto-read socket Transform chain from bone 'hand.r' down to the MeshFilter
  python build_attached_prop.py ^
      --bundle "C:\...\base_mob_bowknight_assets_all.bundle" ^
      --tex-bundle "C:\...\base_mob_bowknight_texture_assets_all.bundle" ^
      --mesh bowman_weapon1 --tex-asset Bowman_Weapon_Textures ^
      --auto-from-bone hand.r --out-name BowKnight_Bow --out-dir ./out

  # 3. Manual socket TRS in Unity space (pre-scale/rot + socket pos/euler/scale)
  python build_attached_prop.py --bundle my_mob.bundle --mesh MyBow ^
      --tex-asset MyBow_Albedo --out-name MyMob_Bow ^
      --pre-euler 90,0,0 --pos 0.041,0.106,-0.036 --euler 273.35,0.0,330.78
"""

from __future__ import annotations

import argparse
import ctypes
import json
import math
import os
import pathlib
import struct
import sys

import numpy as np
from PIL import Image
import UnityPy

UnityPy.config.FALLBACK_UNITY_VERSION = "2022.3.28f1"

SCRIPT_DIR = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))
from png_to_hades2_pkg import apply_overlay_image, merge_single_texture_into_pkg, write_single_texture_pkg
from unity_to_hades2 import (
    GrannyLib,
    WEAPON_SHADOW_TARGET,
    decimate_granny_verts,
    find_granny_dll,
    find_ref_sdb,
    pack_transform,
    q_to_mat4,
    read_unity_mesh_buffers,
)


def unity_euler_to_mat3(rx_deg: float, ry_deg: float, rz_deg: float) -> np.ndarray:
    """
    Convert Unity Inspector Euler angles (rx, ry, rz degrees) to a 3x3 rotation matrix.
    Unity Quaternion.Euler applies intrinsic Z-X-Y, which equals extrinsic Ry @ Rx @ Rz.
    """
    rx, ry, rz = np.deg2rad([rx_deg, ry_deg, rz_deg])
    cx, sx = math.cos(rx), math.sin(rx)
    cy, sy = math.cos(ry), math.sin(ry)
    cz, sz = math.cos(rz), math.sin(rz)
    Rx = np.array([[1.0, 0.0, 0.0], [0.0, cx, -sx], [0.0, sx, cx]], dtype=np.float64)
    Ry = np.array([[cy, 0.0, sy], [0.0, 1.0, 0.0], [-sy, 0.0, cy]], dtype=np.float64)
    Rz = np.array([[cz, -sz, 0.0], [sz, cz, 0.0], [0.0, 0.0, 1.0]], dtype=np.float64)
    return Ry @ Rx @ Rz


def find_transform_chain_to_bone(env, mesh_name: str, stop_bone_name: str):
    """
    Walk upward in the Unity Transform hierarchy from the GameObject holding
    MeshFilter(mesh_name) until reaching stop_bone_name (not including stop_bone_name).
    Returns a transform closure f(p, n) -> (p_in_bone_space, n_in_bone_space).
    """
    target_tr = None
    for obj in env.objects:
        if obj.type.name in ("MeshFilter", "SkinnedMeshRenderer"):
            comp = obj.read()
            if comp.m_Mesh and comp.m_Mesh.path_id and comp.m_Mesh.read().m_Name == mesh_name:
                target_tr = comp.m_GameObject.read().m_Transform.read()
                break
    if target_tr is None:
        raise RuntimeError(f"MeshFilter or SkinnedMeshRenderer referencing '{mesh_name}' not found")

    chain = []
    cur = target_tr
    while cur is not None:
        gname = cur.m_GameObject.read().m_Name
        if gname == stop_bone_name:
            break
        p = np.array([cur.m_LocalPosition.x, cur.m_LocalPosition.y, cur.m_LocalPosition.z], dtype=np.float64)
        q = np.array([cur.m_LocalRotation.x, cur.m_LocalRotation.y, cur.m_LocalRotation.z, cur.m_LocalRotation.w], dtype=np.float64)
        s = np.array([cur.m_LocalScale.x, cur.m_LocalScale.y, cur.m_LocalScale.z], dtype=np.float64)
        R = q_to_mat4(q)[:3, :3].T
        chain.append((gname, p, R, s))
        cur = cur.m_Father.read() if (cur.m_Father and cur.m_Father.path_id) else None

    if cur is None:
        raise RuntimeError(f"Ancestor bone '{stop_bone_name}' not found above '{mesh_name}' (walked {[c[0] for c in chain]})")

    def xform(p_raw: np.ndarray, n_raw: np.ndarray):
        p = p_raw.copy()
        n = n_raw.copy()
        for _, lp, lR, ls in chain:
            p = lR @ (p * ls) + lp
            # Inverse-transpose normal transform for non-uniform localScale
            inv_s = np.where(np.abs(ls) > 1e-8, 1.0 / ls, 1.0)
            n = lR @ (n * inv_s)
        return p, n

    return xform, [c[0] for c in chain]


def make_rigid_prop_fi_builder(
    gl: GrannyLib,
    out_name: str,
    tex_base_name: str,
    unity_mesh,
    vert_xform_fn,
    shadow_target: int = WEAPON_SHADOW_TARGET,
    bone_name: str | None = None,
    root_rest_pos: tuple[float, float, float] = (0.0, 0.0, 0.0),
):
    """
    Build a GrannyFileInfo builder closure for a 1-bone rigid prop/weapon:
      - Mesh[0]: <out_name>_Mesh                     (full detail)
      - Mesh[1]: <out_name>ShadowMesh_MeshShape      (decimated for ForgeRenderer)
    Returns (make_fi, vcount, tri_count, shadow_vcount).
    """
    vcount, read_attr = read_unity_mesh_buffers(unity_mesh)
    granny_verts = bytearray(vcount * 40)
    v_granny_pos = np.zeros((vcount, 3), dtype=np.float64)

    for i in range(vcount):
        p_raw = np.array(read_attr(0, i, (0.0, 0.0, 0.0))[:3], dtype=np.float64)
        n_raw = np.array(read_attr(1, i, (0.0, 1.0, 0.0))[:3], dtype=np.float64)
        u, v = read_attr(4, i, (0.0, 0.0))[:2]

        # Apply socket transform in Unity bone-local space, then map Unity -> Granny
        p_u, n_u = vert_xform_fn(p_raw, n_raw)
        nlen = float(np.linalg.norm(n_u))
        n_u = (n_u / nlen) if nlen > 1e-8 else np.array([0.0, 1.0, 0.0], dtype=np.float64)

        gx, gy, gz = -100.0 * p_u[0], 100.0 * p_u[1], 100.0 * p_u[2]
        gnx, gny, gnz = -n_u[0], n_u[1], n_u[2]
        v_granny_pos[i] = (gx, gy, gz)

        struct.pack_into(
            "<3f4B4B3f2f", granny_verts, i * 40,
            gx, gy, gz, 255, 0, 0, 0, 0, 0, 0, 0, gnx, gny, gnz, u, 1.0 - v,
        )

    ib = bytes(unity_mesh.m_IndexBuffer)
    if unity_mesh.m_IndexFormat == 0:
        icount = len(ib) // 2
        tri_count = icount // 3
        granny_indices = bytearray(icount * 2)
        for t in range(tri_count):
            i0, i1, i2 = struct.unpack_from("<3H", ib, t * 6)
            struct.pack_into("<3H", granny_indices, t * 6, i0, i2, i1)
        use_16 = True
    else:
        icount = len(ib) // 4
        tri_count = icount // 3
        granny_indices = bytearray(icount * 4)
        for t in range(tri_count):
            i0, i1, i2 = struct.unpack_from("<3I", ib, t * 12)
            struct.pack_into("<3I", granny_indices, t * 12, i0, i2, i1)
        use_16 = False

    sv, si, s16, svc, stc = decimate_granny_verts(bytes(granny_verts), bytes(granny_indices), use_16, shadow_target)

    bmin = v_granny_pos.min(axis=0).tolist()
    bmax = v_granny_pos.max(axis=0).tolist()
    bone_name = bone_name or f"{out_name}_Root"
    xf_ident = pack_transform((0.0, 0.0, 0.0), (0.0, 0.0, 0.0, 1.0))
    xf_root = pack_transform(tuple(float(v) for v in root_rest_pos), (0.0, 0.0, 0.0, 1.0))
    inv_ident = (1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0)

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

        bones_buf = (ctypes.c_uint8 * 164)()
        struct.pack_into("<Qi68s16ffQQ", bones_buf, 0, gl.cstr(bone_name), -1, xf_root, *inv_ident, 0.0, 0, 0)
        keep.append(bones_buf)

        skel_buf = (ctypes.c_uint8 * 40)()
        struct.pack_into("<QiQiQQ", skel_buf, 0, gl.cstr(f"RIG-{out_name}"), 1, ctypes.addressof(bones_buf), 1, 0, 0)
        keep.append(skel_buf)
        skel_arr = (ctypes.c_uint64 * 1)(ctypes.addressof(skel_buf)); keep.append(skel_arr)

        vbuf1 = (ctypes.c_uint8 * len(granny_verts)).from_buffer(granny_verts); keep.append(vbuf1)
        vd_buf1 = (ctypes.c_uint8 * 44)()
        struct.pack_into("<QiQiQiQ", vd_buf1, 0, gl.vtx_type_ptr, vcount, ctypes.addressof(vbuf1), 0, 0, 0, 0)
        keep.append(vd_buf1)

        sv_mut = bytearray(sv)
        vbuf2 = (ctypes.c_uint8 * len(sv_mut)).from_buffer(sv_mut); keep.append(vbuf2)
        vd_buf2 = (ctypes.c_uint8 * 44)()
        struct.pack_into("<QiQiQiQ", vd_buf2, 0, gl.vtx_type_ptr, svc, ctypes.addressof(vbuf2), 0, 0, 0, 0)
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

        si_mut = bytearray(si)
        grp2 = (ctypes.c_uint8 * 12)()
        struct.pack_into("<3i", grp2, 0, 0, 0, stc); keep.append(grp2)
        ibuf2 = (ctypes.c_uint8 * len(si_mut)).from_buffer(si_mut); keep.append(ibuf2)
        tt2 = (ctypes.c_uint8 * 132)()
        if s16:
            struct.pack_into("<iQiQiQ", tt2, 0, 1, ctypes.addressof(grp2), 0, 0, stc * 3, ctypes.addressof(ibuf2))
        else:
            struct.pack_into("<iQiQiQ", tt2, 0, 1, ctypes.addressof(grp2), stc * 3, ctypes.addressof(ibuf2), 0, 0)
        keep.append(tt2)
        tt_arr = (ctypes.c_uint64 * 2)(ctypes.addressof(tt1), ctypes.addressof(tt2)); keep.append(tt_arr)

        mb1 = (ctypes.c_uint64 * 1)(ctypes.addressof(mat_surf)); keep.append(mb1)
        mb2 = (ctypes.c_uint64 * 1)(ctypes.addressof(mat_surf)); keep.append(mb2)

        bb1 = (ctypes.c_uint8 * 44)()
        bb2 = (ctypes.c_uint8 * 44)()
        struct.pack_into("<Q6fiQ", bb1, 0, gl.cstr(bone_name), *bmin, *bmax, 0, 0)
        struct.pack_into("<Q6fiQ", bb2, 0, gl.cstr(bone_name), *bmin, *bmax, 0, 0)
        keep.append(bb1); keep.append(bb2)

        mesh_buf = (ctypes.c_uint8 * 76)()
        struct.pack_into(
            "<QQiQQiQiQQQ", mesh_buf, 0,
            gl.cstr(f"{out_name}_Mesh"), ctypes.addressof(vd_buf1), 0, 0, ctypes.addressof(tt1),
            1, ctypes.addressof(mb1), 1, ctypes.addressof(bb1), 0, 0,
        )
        keep.append(mesh_buf)

        shadow_buf = (ctypes.c_uint8 * 76)()
        struct.pack_into(
            "<QQiQQiQiQQQ", shadow_buf, 0,
            gl.cstr(f"{out_name}ShadowMesh_MeshShape"), ctypes.addressof(vd_buf2), 0, 0, ctypes.addressof(tt2),
            1, ctypes.addressof(mb2), 1, ctypes.addressof(bb2), 0, 0,
        )
        keep.append(shadow_buf)

        mesh_arr = (ctypes.c_uint64 * 2)(ctypes.addressof(mesh_buf), ctypes.addressof(shadow_buf)); keep.append(mesh_arr)
        meshb_buf = (ctypes.c_uint64 * 2)(ctypes.addressof(mesh_buf), ctypes.addressof(shadow_buf)); keep.append(meshb_buf)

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

    return make_fi, vcount, tri_count, svc


def build_rigid_prop_gpk(
    gl: GrannyLib,
    out_name: str,
    tex_base_name: str,
    unity_mesh,
    vert_xform_fn,
    out_gpk_path: pathlib.Path,
    shadow_target: int = WEAPON_SHADOW_TARGET,
    write_sdb: bool = False,
) -> tuple[int, int, int]:
    """Build a standalone 1-bone rigid prop/weapon .gpk (+ optional .sdb)."""
    make_fi, vcount, tri_count, svc = make_rigid_prop_fi_builder(
        gl, out_name, tex_base_name, unity_mesh, vert_xform_fn, shadow_target=shadow_target
    )
    gl.build_sdb_and_gpk([(f"{out_name}_Mesh", make_fi)], str(out_gpk_path.with_suffix(".sdb")), str(out_gpk_path), write_sdb=write_sdb)
    return vcount, tri_count, svc


def _parse_vec3(s: str | None, default: tuple[float, float, float]) -> np.ndarray:
    if not s:
        return np.array(default, dtype=np.float64)
    return np.array([float(x) for x in s.split(",")], dtype=np.float64)


def main() -> None:
    p = argparse.ArgumentParser(description="Build an attached weapon/prop .gpk + 512x512 BC7 .pkg from Unity.")
    p.add_argument("--preset", choices=["bowknight_bow", "hammerknight_hammer", "swordknight_sword"], help="SWORN Camelot knight weapon preset")
    p.add_argument("--bundle", help="Path to Unity bundle/.assets containing the Mesh")
    p.add_argument("--tex-bundle", help="Optional separate Unity texture bundle (defaults to --bundle)")
    p.add_argument("--mesh", help="Exact Unity Mesh asset name")
    p.add_argument("--tex-asset", help="Exact Unity Texture2D asset name")
    p.add_argument("--out-name", help="Output base name (e.g. BowKnight_Bow)")
    p.add_argument("--tex-name", help="Internal GR2/<Name>.png & pkg texture name (defaults to <OutName>_Albedo)")
    p.add_argument("--auto-from-bone", help="Walk Unity Transform hierarchy from --mesh up to this bone (e.g. hand.r)")
    p.add_argument("--pre-euler", help="Optional pre-rotation Euler degrees x,y,z applied before socket TRS")
    p.add_argument("--pre-scale", help="Optional pre-scale sx,sy,sz applied before socket TRS")
    p.add_argument("--pre-pos", help="Optional pre-offset x,y,z applied before socket TRS")
    p.add_argument("--euler", help="Socket rotation Euler degrees rx,ry,rz (Unity order)")
    p.add_argument("--scale", help="Socket scale sx,sy,sz")
    p.add_argument("--pos", help="Socket localPosition x,y,z (meters)")
    p.add_argument("--overlay", help="Optional transparent RGBA PNG overlay (assets_original/...) composited before BC7 encoding")
    p.add_argument("--tint", help="Optional albedo RGB tint multiplier R,G,B")
    p.add_argument("--shadow-target", type=int, default=WEAPON_SHADOW_TARGET, help="Max shadow verts (default: 80)")
    p.add_argument("--pkg-name", help="Optional .pkg base name override (defaults to tex-name)")
    p.add_argument("--merge-pkg", help="Merge GR2\\<TexName> into an existing biome .pkg instead of writing a standalone .pkg")
    p.add_argument("--write-sdb", action="store_true", help="Write external <OutName>.sdb alongside <OutName>.gpk")
    p.add_argument("--json-summary", action="store_true", help="Emit machine-readable JSON summary to stdout")
    p.add_argument("--save-png", action="store_true", help="Also save the 512x512 RGBA PNG next to the .pkg")
    p.add_argument("--out-dir", default=".", help="Output directory")
    p.add_argument("--sworn-dir", default=r"C:\Program Files (x86)\Steam\steamapps\common\Sworn\SWORN_Data\StreamingAssets\aa\StandaloneWindows64")
    p.add_argument("--granny-dll")
    p.add_argument("--ref-sdb")
    args = p.parse_args()

    out_dir = pathlib.Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    gl = GrannyLib(find_granny_dll(args.granny_dll), find_ref_sdb(args.ref_sdb))

    if args.preset == "bowknight_bow":
        sw = pathlib.Path(args.sworn_dir)
        m_path = str(sw / "base_mob_bowknight_assets_all.bundle")
        t_path = str(sw / "base_mob_bowknight_texture_assets_all.bundle")
        mesh_name, tex_asset = "bowman_weapon1", "Bowman_Weapon_Textures"
        out_name = args.out_name or "BowKnight_Bow"
        # bowman_weapon1 is authored Y-forward in Blender and rotated -90 on X in Unity before hand-socket alignment
        R_x90 = np.array([[1.0, 0.0, 0.0], [0.0, 0.0, 1.0], [0.0, -1.0, 0.0]], dtype=np.float64)
        R_bk = unity_euler_to_mat3(273.3515930175781, 7.301630830625072e-05, 330.780517578125)
        p_bk = np.array([0.04094380512833595, 0.10577163845300674, -0.03587007895112038], dtype=np.float64)
        xform_fn = lambda pos, norm: (R_bk @ (R_x90 @ pos) + p_bk, R_bk @ (R_x90 @ norm))
    elif args.preset == "hammerknight_hammer":
        sw = pathlib.Path(args.sworn_dir)
        m_path = str(sw / "base_mob_hammermob_assets_all.bundle")
        t_path = str(sw / "base_mob_hammermob_texture_assets_all.bundle")
        mesh_name, tex_asset = "hammerMob_weapon", "HammerMob_Weapon_Textures"
        out_name = args.out_name or "HammerKnight_Hammer"
        R_hk = unity_euler_to_mat3(12.969058990478516, 355.5877685546875, 286.2674560546875)
        p_hk = np.array([1.1201581954956055, 0.8936238288879395, 0.006225429475307465], dtype=np.float64) * 0.8
        xform_fn = lambda pos, norm: (R_hk @ (pos * 0.01 + np.array([0.107, -0.013, 0.0])) + p_hk, R_hk @ norm)
    elif args.preset == "swordknight_sword":
        sw = pathlib.Path(args.sworn_dir)
        m_path = str(sw / "base_mob_swordknight_assets_all.bundle")
        t_path = str(sw / "base_mob_swordknight_texture_assets_all.bundle")
        mesh_name, tex_asset = "swordsman_weapon", "swordsman_weapon_textures"
        out_name = args.out_name or "SwordKnight_Sword"
        R_sk = unity_euler_to_mat3(0.0, 0.0, -79.7300033569336)
        p_sk = np.array([0.8999999761581421, 0.4099999964237213, -0.10999999940395355], dtype=np.float64)
        s_sk = np.array([0.012, 0.013, 0.012], dtype=np.float64)
        xform_fn = lambda pos, norm: (R_sk @ (pos * s_sk) + p_sk, R_sk @ (norm / s_sk))
    else:
        if not (args.bundle and args.mesh and args.tex_asset and args.out_name):
            p.error("Generic mode requires --bundle, --mesh, --tex-asset, and --out-name (or use --preset).")
        m_path = args.bundle
        t_path = args.tex_bundle or args.bundle
        mesh_name, tex_asset, out_name = args.mesh, args.tex_asset, args.out_name
        xform_fn = None

    env_m = UnityPy.load(m_path)
    env_t = UnityPy.load(t_path) if t_path != m_path else env_m
    unity_mesh = next(obj.read() for obj in env_m.objects if obj.type.name == "Mesh" and obj.read().m_Name == mesh_name)
    tex_obj = next(obj.read() for obj in env_t.objects if obj.type.name == "Texture2D" and obj.read().m_Name == tex_asset)

    if xform_fn is None:
        if args.auto_from_bone:
            xform_fn, walked = find_transform_chain_to_bone(env_m, mesh_name, args.auto_from_bone)
            print(f"Auto-walked Transform chain up to '{args.auto_from_bone}': {walked}")
        else:
            R_pre = unity_euler_to_mat3(*_parse_vec3(args.pre_euler, (0, 0, 0)))
            s_pre = _parse_vec3(args.pre_scale, (1, 1, 1))
            p_pre = _parse_vec3(args.pre_pos, (0, 0, 0))
            R_sock = unity_euler_to_mat3(*_parse_vec3(args.euler, (0, 0, 0)))
            s_sock = _parse_vec3(args.scale, (1, 1, 1))
            p_sock = _parse_vec3(args.pos, (0, 0, 0))
            xform_fn = lambda pos, norm: (
                R_sock @ ((R_pre @ (pos * s_pre) + p_pre) * s_sock) + p_sock,
                R_sock @ ((R_pre @ (norm / s_pre)) / s_sock),
            )

    tex_base_name = args.tex_name or f"{out_name}_Albedo"
    final_img = tex_obj.image.convert("RGBA")
    if args.tint:
        tr, tg, tb = (float(x) for x in args.tint.split(","))
        arr = np.array(final_img, dtype=np.float32)
        arr[:, :, 0] *= tr
        arr[:, :, 1] *= tg
        arr[:, :, 2] *= tb
        final_img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    if args.overlay:
        final_img = apply_overlay_image(final_img, args.overlay)
    if args.save_png:
        final_img.resize((512, 512), Image.Resampling.LANCZOS).save(out_dir / f"{tex_base_name}.png")
    pkg_base_name = args.pkg_name or tex_base_name
    out_pkg = pathlib.Path(args.merge_pkg) if args.merge_pkg else (out_dir / f"{pkg_base_name}.pkg")
    if args.merge_pkg:
        merge_single_texture_into_pkg(final_img, tex_base_name, out_pkg)
    else:
        write_single_texture_pkg(final_img, tex_base_name, out_pkg)

    out_gpk = out_dir / f"{out_name}.gpk"
    vc, tc, svc = build_rigid_prop_gpk(
        gl, out_name, tex_base_name, unity_mesh, xform_fn, out_gpk,
        shadow_target=args.shadow_target, write_sdb=args.write_sdb,
    )
    if args.json_summary:
        print(json.dumps({
            "out_name": out_name,
            "gpk": str(out_gpk),
            "sdb": str(out_gpk.with_suffix(".sdb")) if args.write_sdb else None,
            "pkg": str(out_pkg),
            "verts": vc,
            "tris": tc,
            "shadow_verts": svc,
            "bones": 1,
            "entry_count": 1,
        }, indent=2))
    else:
        print(f"Built attached prop '{out_name}':")
        print(f"  GPK: {out_gpk} (main={vc} verts / {tc} tris, shadow={svc} verts)")
        print(f"  PKG: {out_pkg} (GR2\\{tex_base_name}, 512x512 BC7 6-mip)")


if __name__ == "__main__":
    main()
