#!/usr/bin/env python3
r"""
Audit and/or decimate `ShadowMesh_MeshShape` across Hades II mod .gpk files.

Why this exists:
  Hades II allocates a fixed 10.00 MB static vertex buffer pool for loaded 3D
  shadow meshes (~20 bytes per vertex across all mods loaded on a map).
  If full-poly character/weapon meshes are reused un-decimated as shadow shapes,
  total shadow vertex memory exceeds 10 MB, triggering:
      ForgeRenderer.cpp:5367 ERR| Ran out of static vertex buffer memory for 3D models!
  which renders missing models across the entire game as fallback pink cylinders.

  This script preserves Mesh[0] (visual model), bones, materials, textures, and
  all animation clips 1..N-1 verbatim while adding or decimating Mesh[1]
  (<ModelName>ShadowMesh_MeshShape) to <=250 verts (bodies) or <=80 verts (weapons).

Usage examples:
    python optimize_gpk_shadows.py --audit-only path/to/mod/data
    python optimize_gpk_shadows.py path/to/mod/data
    python optimize_gpk_shadows.py path/to/MyCharacter.gpk --body-target 220
"""

from __future__ import annotations

import argparse
import ctypes
import os
import pathlib
import struct
import sys
import tempfile

import lz4.block

SCRIPT_DIR = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))
from unity_to_hades2 import (
    BODY_SHADOW_TARGET,
    GrannyLib,
    WEAPON_SHADOW_TARGET,
    decimate_granny_verts,
    find_granny_dll,
    find_ref_sdb,
    read_gpk_entries,
    write_gpk_entries,
)


def load_sibling_sdb(gl: GrannyLib, gpk_path: pathlib.Path):
    """If <Stem>.sdb exists next to <Stem>.gpk, load it and return (sdb_file, sdb_ptr, keep_buf)."""
    sdb_path = gpk_path.with_suffix(".sdb")
    if not sdb_path.exists():
        return None, None, None
    gl.g.GrannyGetStringDatabase.argtypes = [ctypes.c_void_p]
    gl.g.GrannyGetStringDatabase.restype = ctypes.c_void_p
    gl.g.GrannyRemapFileStrings.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
    gl.g.GrannyRemapFileStrings.restype = None
    sdb_bytes = sdb_path.read_bytes()
    sdb_buf = ctypes.create_string_buffer(sdb_bytes, len(sdb_bytes))
    sdb_file = gl.g.GrannyReadEntireFileFromMemory(len(sdb_bytes), sdb_buf)
    if not sdb_file:
        raise RuntimeError(f"Failed reading sibling SDB: {sdb_path}")
    sdb_ptr = gl.g.GrannyGetStringDatabase(sdb_file)
    return sdb_file, sdb_ptr, sdb_buf


def extract_gr2_model_data(gl: GrannyLib, gr2_bytes: bytes, sdb_ptr=None) -> dict:
    """Parse a model GrannyFileInfo verbatim using granny2_x64.dll (remapping strings if sdb_ptr is given)."""
    in_buf = ctypes.create_string_buffer(gr2_bytes, len(gr2_bytes))
    gf = gl.g.GrannyReadEntireFileFromMemory(len(gr2_bytes), in_buf)
    if not gf:
        raise RuntimeError("Failed GrannyReadEntireFileFromMemory")
    try:
        if sdb_ptr:
            gl.g.GrannyRemapFileStrings(gf, sdb_ptr)
        fi = gl.g.GrannyGetFileInfo(gf)
        raw_fi = ctypes.string_at(fi, 148)
        vals = struct.unpack_from("<3Q" + "iQ" * 9 + "2Q", raw_fi, 0)
        from_file_name = ctypes.c_char_p(vals[2]).value.decode("utf-8")
        tex_cnt, tex_arr_p = vals[3], vals[4]
        mat_cnt, mat_arr_p = vals[5], vals[6]
        skel_cnt, skel_arr_p = vals[7], vals[8]
        vd_cnt, vd_arr_p = vals[9], vals[10]
        tt_cnt, tt_arr_p = vals[11], vals[12]
        mesh_cnt, mesh_arr_p = vals[13], vals[14]
        mod_cnt, mod_arr_p = vals[15], vals[16]
        if not (tex_cnt == 1 and skel_cnt == 1 and mod_cnt == 1 and mesh_cnt >= 1):
            raise RuntimeError(f"Unsupported Granny layout (tex={tex_cnt}, skel={skel_cnt}, mod={mod_cnt}, mesh={mesh_cnt})")

        t0_p = ctypes.c_uint64.from_address(tex_arr_p).value
        t_name_p, t_type, t_w, t_h, t_enc, t_sub = struct.unpack_from("<Q5i", ctypes.string_at(t0_p, 28), 0)
        tex_name = ctypes.c_char_p(t_name_p).value.decode("utf-8")

        mat0_p = ctypes.c_uint64.from_address(mat_arr_p).value
        mat1_p = ctypes.c_uint64.from_address(mat_arr_p + 8).value if mat_cnt >= 2 else 0
        mfile_name = ctypes.c_char_p(ctypes.c_uint64.from_address(mat0_p).value).value.decode("utf-8")
        msurf_name = ctypes.c_char_p(ctypes.c_uint64.from_address(mat1_p).value).value.decode("utf-8") if mat1_p else "Mat_Mesh"

        sk0_p = ctypes.c_uint64.from_address(skel_arr_p).value
        sk_name_p, nbones, bones_ptr, lod_type = struct.unpack_from("<QiQi", ctypes.string_at(sk0_p, 24), 0)
        sk_name = ctypes.c_char_p(sk_name_p).value.decode("utf-8")
        bone_recs = []
        raw_bones = ctypes.string_at(bones_ptr, nbones * 164)
        for i in range(nbones):
            bname_p, parent_idx, xf68, *inv_rest = struct.unpack_from("<Qi68s16ffQQ", raw_bones, i * 164)
            bone_recs.append((ctypes.c_char_p(bname_p).value.decode("utf-8"), parent_idx, xf68, inv_rest[:16], inv_rest[16]))

        vd0_p = ctypes.c_uint64.from_address(vd_arr_p).value
        _, vcount0, vptr0 = struct.unpack_from("<QiQ", ctypes.string_at(vd0_p, 20), 0)
        verts0 = bytes(ctypes.string_at(vptr0, vcount0 * 40))

        tt0_p = ctypes.c_uint64.from_address(tt_arr_p).value
        gc0, gptr0, ic32_0, ip32_0, ic16_0, ip16_0 = struct.unpack_from("<iQiQiQ", ctypes.string_at(tt0_p, 36), 0)
        groups0 = bytes(ctypes.string_at(gptr0, gc0 * 12))
        if ic16_0 > 0:
            use16_0 = True
            idx0 = bytes(ctypes.string_at(ip16_0, ic16_0 * 2))
        else:
            use16_0 = False
            idx0 = bytes(ctypes.string_at(ip32_0, ic32_0 * 4))

        orig_shadow_vc = 0
        if vd_cnt >= 2:
            vd1_p = ctypes.c_uint64.from_address(vd_arr_p + 8).value
            orig_shadow_vc = ctypes.c_int32.from_address(vd1_p + 8).value

        m0_p = ctypes.c_uint64.from_address(mesh_arr_p).value
        m0_name_p, _, _, _, _, _, _, bb_cnt, bb_ptr, _, _ = struct.unpack_from("<QQiQQiQiQQQ", ctypes.string_at(m0_p, 76), 0)
        m0_name = ctypes.c_char_p(m0_name_p).value.decode("utf-8")
        bb_recs = []
        raw_bb = ctypes.string_at(bb_ptr, bb_cnt * 44)
        for i in range(bb_cnt):
            bb_name_p, *bounds = struct.unpack_from("<Q6fiQ", raw_bb, i * 44)
            bb_recs.append((ctypes.c_char_p(bb_name_p).value.decode("utf-8"), bounds[:6]))

        m1_name = None
        if mesh_cnt >= 2:
            m1_p = ctypes.c_uint64.from_address(mesh_arr_p + 8).value
            m1_name_p = ctypes.c_uint64.from_address(m1_p).value
            m1_name = ctypes.c_char_p(m1_name_p).value.decode("utf-8")

        mod0_p = ctypes.c_uint64.from_address(mod_arr_p).value
        mod_name_p, _, mod_xf68, _, _, _, _ = struct.unpack_from("<QQ68siQQQ", ctypes.string_at(mod0_p, 112), 0)
        mod_name = ctypes.c_char_p(mod_name_p).value.decode("utf-8")

        return {
            "from_file": from_file_name,
            "tex": (tex_name, t_type, t_w, t_h, t_enc, t_sub),
            "mfile": mfile_name,
            "msurf": msurf_name,
            "sk_name": sk_name,
            "lod_type": lod_type,
            "bones": bone_recs,
            "verts0": verts0,
            "idx0": idx0,
            "use16_0": use16_0,
            "groups0": groups0,
            "gc0": gc0,
            "m0_name": m0_name,
            "m1_name": m1_name,
            "bb": bb_recs,
            "mod_name": mod_name,
            "mod_xf68": mod_xf68,
            "orig_shadow_vc": orig_shadow_vc,
        }
    finally:
        gl.g.GrannyFreeFile(gf)


def build_two_mesh_gr2_bytes(gl: GrannyLib, info: dict, shadow_verts: bytes, shadow_idx: bytes, shadow_use16: bool, shadow_tris: int) -> bytes:
    """Serialize a 2-mesh GrannyFileInfo (full Mesh[0] + decimated ShadowMesh[1])."""
    verts0 = bytearray(info["verts0"])
    vcount0 = len(verts0) // 40
    idx0 = bytearray(info["idx0"])
    icount0 = len(idx0) // (2 if info["use16_0"] else 4)
    groups0 = bytearray(info["groups0"])

    verts1 = bytearray(shadow_verts)
    vcount1 = len(verts1) // 40
    idx1 = bytearray(shadow_idx)
    icount1 = len(idx1) // (2 if shadow_use16 else 4)
    groups1 = bytearray(struct.pack("<3i", 0, 0, shadow_tris))

    tex_name, t_type, t_w, t_h, t_enc, t_sub = info["tex"]
    nbones = len(info["bones"])
    bb_cnt = len(info["bb"])

    def make_fi():
        keep = []
        art_buf = (ctypes.c_uint8 * 88)()
        struct.pack_into("<Q3if12fQQ", art_buf, 0, gl.cstr("Maya"), 202200, 0, 64, 100.0, 0,0,0, 1,0,0, 0,1,0, 0,0,1, 0, 0)
        keep.append(art_buf)

        tex_buf = (ctypes.c_uint8 * 92)()
        struct.pack_into("<Q5i", tex_buf, 0, gl.cstr(tex_name), t_type, t_w, t_h, t_enc, t_sub)
        keep.append(tex_buf)
        tex_arr = (ctypes.c_uint64 * 1)(ctypes.addressof(tex_buf)); keep.append(tex_arr)

        mat_file = (ctypes.c_uint8 * 44)()
        struct.pack_into("<QiQQQQ", mat_file, 0, gl.cstr(info["mfile"]), 0, 0, ctypes.addressof(tex_buf), 0, 0)
        keep.append(mat_file)
        map_buf = (ctypes.c_uint8 * 16)()
        struct.pack_into("<QQ", map_buf, 0, gl.cstr("color"), ctypes.addressof(mat_file))
        keep.append(map_buf)
        mat_surf = (ctypes.c_uint8 * 44)()
        struct.pack_into("<QiQQQQ", mat_surf, 0, gl.cstr(info["msurf"]), 1, ctypes.addressof(map_buf), 0, 0, 0)
        keep.append(mat_surf)
        mat_arr = (ctypes.c_uint64 * 2)(ctypes.addressof(mat_file), ctypes.addressof(mat_surf)); keep.append(mat_arr)

        bones_buf = (ctypes.c_uint8 * (nbones * 164))()
        for i, (bn, p_idx, xf68, inv16, lod_err) in enumerate(info["bones"]):
            struct.pack_into("<Qi68s16ffQQ", bones_buf, i * 164, gl.cstr(bn), p_idx, xf68, *inv16, lod_err, 0, 0)
        keep.append(bones_buf)

        skel_buf = (ctypes.c_uint8 * 40)()
        struct.pack_into("<QiQiQQ", skel_buf, 0, gl.cstr(info["sk_name"]), nbones, ctypes.addressof(bones_buf), info["lod_type"], 0, 0)
        keep.append(skel_buf)
        skel_arr = (ctypes.c_uint64 * 1)(ctypes.addressof(skel_buf)); keep.append(skel_arr)

        vbuf0 = (ctypes.c_uint8 * len(verts0)).from_buffer(verts0); keep.append(vbuf0)
        vd_buf0 = (ctypes.c_uint8 * 44)()
        struct.pack_into("<QiQiQiQ", vd_buf0, 0, gl.vtx_type_ptr, vcount0, ctypes.addressof(vbuf0), 0, 0, 0, 0)
        keep.append(vd_buf0)

        vbuf1 = (ctypes.c_uint8 * len(verts1)).from_buffer(verts1); keep.append(vbuf1)
        vd_buf1 = (ctypes.c_uint8 * 44)()
        struct.pack_into("<QiQiQiQ", vd_buf1, 0, gl.vtx_type_ptr, vcount1, ctypes.addressof(vbuf1), 0, 0, 0, 0)
        keep.append(vd_buf1)
        vd_arr = (ctypes.c_uint64 * 2)(ctypes.addressof(vd_buf0), ctypes.addressof(vd_buf1)); keep.append(vd_arr)

        grp0 = (ctypes.c_uint8 * len(groups0)).from_buffer(groups0); keep.append(grp0)
        ibuf0 = (ctypes.c_uint8 * len(idx0)).from_buffer(idx0); keep.append(ibuf0)
        tt0 = (ctypes.c_uint8 * 132)()
        if info["use16_0"]:
            struct.pack_into("<iQiQiQ", tt0, 0, info["gc0"], ctypes.addressof(grp0), 0, 0, icount0, ctypes.addressof(ibuf0))
        else:
            struct.pack_into("<iQiQiQ", tt0, 0, info["gc0"], ctypes.addressof(grp0), icount0, ctypes.addressof(ibuf0), 0, 0)
        keep.append(tt0)

        grp1 = (ctypes.c_uint8 * len(groups1)).from_buffer(groups1); keep.append(grp1)
        ibuf1 = (ctypes.c_uint8 * len(idx1)).from_buffer(idx1); keep.append(ibuf1)
        tt1 = (ctypes.c_uint8 * 132)()
        if shadow_use16:
            struct.pack_into("<iQiQiQ", tt1, 0, 1, ctypes.addressof(grp1), 0, 0, icount1, ctypes.addressof(ibuf1))
        else:
            struct.pack_into("<iQiQiQ", tt1, 0, 1, ctypes.addressof(grp1), icount1, ctypes.addressof(ibuf1), 0, 0)
        keep.append(tt1)
        tt_arr = (ctypes.c_uint64 * 2)(ctypes.addressof(tt0), ctypes.addressof(tt1)); keep.append(tt_arr)

        mb0 = (ctypes.c_uint64 * 1)(ctypes.addressof(mat_surf)); keep.append(mb0)
        mb1 = (ctypes.c_uint64 * 1)(ctypes.addressof(mat_surf)); keep.append(mb1)

        bb0 = (ctypes.c_uint8 * (bb_cnt * 44))()
        bb1 = (ctypes.c_uint8 * (bb_cnt * 44))()
        for i, (bbn, bnds) in enumerate(info["bb"]):
            struct.pack_into("<Q6fiQ", bb0, i * 44, gl.cstr(bbn), *bnds, 0, 0)
            struct.pack_into("<Q6fiQ", bb1, i * 44, gl.cstr(bbn), *bnds, 0, 0)
        keep.append(bb0); keep.append(bb1)

        mesh_buf = (ctypes.c_uint8 * 76)()
        struct.pack_into(
            "<QQiQQiQiQQQ", mesh_buf, 0,
            gl.cstr(info["m0_name"]), ctypes.addressof(vd_buf0), 0, 0, ctypes.addressof(tt0),
            1, ctypes.addressof(mb0), bb_cnt, ctypes.addressof(bb0), 0, 0,
        )
        keep.append(mesh_buf)

        shadow_buf = (ctypes.c_uint8 * 76)()
        struct.pack_into(
            "<QQiQQiQiQQQ", shadow_buf, 0,
            gl.cstr(info["m1_name"]), ctypes.addressof(vd_buf1), 0, 0, ctypes.addressof(tt1),
            1, ctypes.addressof(mb1), bb_cnt, ctypes.addressof(bb1), 0, 0,
        )
        keep.append(shadow_buf)

        mesh_arr = (ctypes.c_uint64 * 2)(ctypes.addressof(mesh_buf), ctypes.addressof(shadow_buf)); keep.append(mesh_arr)
        meshb_buf = (ctypes.c_uint64 * 2)(ctypes.addressof(mesh_buf), ctypes.addressof(shadow_buf)); keep.append(meshb_buf)

        mod_buf = (ctypes.c_uint8 * 112)()
        struct.pack_into("<QQ68siQQQ", mod_buf, 0, gl.cstr(info["mod_name"]), ctypes.addressof(skel_buf), info["mod_xf68"], 2, ctypes.addressof(meshb_buf), 0, 0)
        keep.append(mod_buf)
        mod_arr = (ctypes.c_uint64 * 1)(ctypes.addressof(mod_buf)); keep.append(mod_arr)

        fi_buf = (ctypes.c_uint8 * 148)()
        struct.pack_into(
            "<3Q" + "iQ" * 9 + "2Q", fi_buf, 0,
            ctypes.addressof(art_buf), 0, gl.cstr(info["from_file"]),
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

    with tempfile.TemporaryDirectory() as td:
        tmp_gpk = os.path.join(td, "tmp.gpk")
        gl.build_sdb_and_gpk([(info["m0_name"], make_fi)], os.path.join(td, "tmp.sdb"), tmp_gpk, write_sdb=False)
        return read_gpk_entries(pathlib.Path(tmp_gpk))[0][1]


def main() -> None:
    p = argparse.ArgumentParser(description="Audit and optimize ShadowMesh_MeshShape in Hades II .gpk files.")
    p.add_argument("target", help="A single .gpk file or a directory containing .gpk files")
    p.add_argument("--audit-only", action="store_true", help="Report main + shadow vertex counts without modifying files")
    p.add_argument("--body-target", type=int, default=BODY_SHADOW_TARGET, help="Max shadow verts for multi-bone bodies (default: 250)")
    p.add_argument("--weapon-target", type=int, default=WEAPON_SHADOW_TARGET, help="Max shadow verts for attached props/weapons (default: 80)")
    p.add_argument("--granny-dll")
    p.add_argument("--ref-sdb")
    args = p.parse_args()

    tp = pathlib.Path(args.target)
    gpks = [tp] if tp.is_file() else sorted(tp.glob("*.gpk"))
    if not gpks:
        raise FileNotFoundError(f"No .gpk files found under {tp}")

    gl = GrannyLib(find_granny_dll(args.granny_dll), find_ref_sdb(args.ref_sdb))
    total_main = 0
    total_shadow = 0

    for gp in gpks:
        ents = read_gpk_entries(gp)
        sdb_file, sdb_ptr, _sdb_keep = load_sibling_sdb(gl, gp)
        try:
            # Find all model entries in this GPK (supports multi-model GPK+SDB like Monk.gpk + Monk.sdb)
            mesh_indices = []
            for ei, (ename, comp) in enumerate(ents):
                gr2 = lz4.block.decompress(comp, uncompressed_size=32 * 1024 * 1024)
                in_buf = ctypes.create_string_buffer(gr2, len(gr2))
                gf = gl.g.GrannyReadEntireFileFromMemory(len(gr2), in_buf)
                if not gf:
                    continue
                try:
                    if sdb_ptr:
                        gl.g.GrannyRemapFileStrings(gf, sdb_ptr)
                    fi = gl.g.GrannyGetFileInfo(gf)
                    vals = struct.unpack_from("<3Q" + "iQ" * 9 + "2Q", ctypes.string_at(fi, 148), 0)
                    if vals[13] >= 1 and vals[15] >= 1:  # mesh_cnt >= 1 and mod_cnt >= 1
                        mesh_indices.append((ei, ename, gr2))
                finally:
                    gl.g.GrannyFreeFile(gf)

            if not mesh_indices:
                continue

            new_ents = list(ents)
            modified = False
            for ei, ename, gr2 in mesh_indices:
                info = extract_gr2_model_data(gl, gr2, sdb_ptr=sdb_ptr)
                vc0 = len(info["verts0"]) // 40
                has_shadow = info["m1_name"] is not None
                svc = info["orig_shadow_vc"] if has_shadow else 0
                target = args.weapon_target if len(info["bones"]) <= 1 else args.body_target
                total_main += vc0
                label = gp.name if len(mesh_indices) == 1 else f"{gp.name}::{ename}"

                if args.audit_only:
                    total_shadow += svc
                    status = f"shadow={svc:4d} verts ({svc * 20 / 1024:.1f} KB)" if has_shadow else "NO ShadowMesh"
                    sdb_tag = " [SDB]" if sdb_ptr else ""
                    print(f"  {label:46s} | bones={len(info['bones']):2d} | main={vc0:5d} | {status}{sdb_tag}")
                    continue

                if has_shadow and svc <= target:
                    total_shadow += svc
                    print(f"  {label:46s} | OK (shadow={svc}/{target} verts)")
                    continue

                if sdb_ptr:
                    raise RuntimeError(f"{label} uses an external .sdb and exceeds shadow target ({svc}/{target}); rebuild via pack_combined_gpk.py.")

                info["m1_name"] = info["m1_name"] or f"{gp.stem}ShadowMesh_MeshShape"
                sv, si, s16, new_svc, new_stc = decimate_granny_verts(info["verts0"], info["idx0"], info["use16_0"], target)
                new_ents[ei] = (ename, build_two_mesh_gr2_bytes(gl, info, sv, si, s16, new_stc))
                modified = True
                total_shadow += new_svc
                print(f"  {label:46s} | OPTIMIZED shadow: {svc} -> {new_svc} verts ({new_stc} tris)")

            if modified:
                write_gpk_entries(gp, new_ents)
        finally:
            if sdb_file:
                gl.g.GrannyFreeFile(sdb_file)

    print(
        f"\nSummary ({len(gpks)} GPKs): main={total_main:,d} verts, "
        f"shadow={total_shadow:,d} verts ({total_shadow * 20 / 1024 / 1024:.3f} MB @ 20 B/vert; 10.00 MB limit)"
    )


if __name__ == "__main__":
    main()
