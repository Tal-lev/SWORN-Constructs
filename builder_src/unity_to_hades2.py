#!/usr/bin/env python3
r"""
Convert a rigged character, enemy, or weapon from SWORN or ANY Unity game
(.bundle / .assets) into Hades II-compatible files:
  1. <OutName>.gpk : LZ4-compressed packfile containing:
       - <OutName>_Mesh               (main rigged mesh + decimated ShadowMesh_MeshShape)
       - <OutName>_<Clip>_C_00        (all matching Unity AnimationClips in 30 FPS Granny curves)
  2. <PkgName>.pkg : Hades II v7 512x512 BC7 (6-mip) texture package under GR2\\<TexName>
  3. (Optional) <TexName>.png         (when --save-png is supplied)

Usage examples:
  # Any Unity game bundle (.bundle / .assets):
  python unity_to_hades2.py --bundle "C:\...\enemy_assets.bundle" --out-name MyEnemy --save-png

  # Unity game with a separate texture bundle and explicit SkinnedMeshRenderer / texture filter:
  python unity_to_hades2.py --bundle "C:\...\mob.bundle" --tex-bundle "C:\...\mob_tex.bundle" ^
      --smr-filter "Body" --tex-asset "MyEnemy_Albedo" --out-name MyEnemy

  # SWORN shorthand examples:
  python unity_to_hades2.py monk
  python unity_to_hades2.py bowknight --variant base --out-name BowKnight --smr-filter Knight
"""

from __future__ import annotations

import argparse
import ctypes
import json
import math
import os
import pathlib
import re
import struct
import sys
import tempfile
import zlib

import lz4.block
import numpy as np
from PIL import Image
import UnityPy

UnityPy.config.FALLBACK_UNITY_VERSION = "2022.3.28f1"

SCRIPT_DIR = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))
from png_to_hades2_pkg import apply_overlay_image, merge_single_texture_into_pkg, write_single_texture_pkg


# SWORN-specific shorthand aliases for playable classes
CHARACTER_ALIASES = {
    "monk": "heavymagical",
    "heavymagical": "heavymagical",
    "rook": "heavyphysical",
    "heavyphysical": "heavyphysical",
    "specter": "lightmagical",
    "spectre": "lightmagical",
    "lightmagical": "lightmagical",
    "vigilante": "lightphysical",
    "duelist": "lightphysical",
    "lightphysical": "lightphysical",
}

CANONICAL_CHAR_NAMES = {
    "heavymagical": "Monk",
    "heavyphysical": "Rook",
    "lightmagical": "Specter",
    "lightphysical": "Vigilante",
}

BODY_SHADOW_TARGET = 250
WEAPON_SHADOW_TARGET = 80


# ==============================================================================
# Shared Discovery Helpers (granny2_x64.dll, reference .sdb, GPK I/O)
# ==============================================================================
def find_granny_dll(explicit_path: str | None = None) -> str:
    """Locate Hades II's 64-bit Granny runtime DLL under Ship or Release."""
    if explicit_path and os.path.exists(explicit_path):
        return os.path.abspath(explicit_path)
    cur = SCRIPT_DIR
    for _ in range(8):
        for sub in ("Ship", "Release"):
            cand = cur / sub / "granny2_x64.dll"
            if cand.exists():
                return str(cand)
        cur = cur.parent
    for fallback in (
        r"C:\Program Files (x86)\Steam\steamapps\common\Hades II\Ship\granny2_x64.dll",
        r"C:\Program Files (x86)\Steam\steamapps\common\Hades II\Release\granny2_x64.dll",
    ):
        if os.path.exists(fallback):
            return fallback
    raise FileNotFoundError("Could not find granny2_x64.dll; pass --granny-dll explicitly.")


def find_ref_sdb(explicit_path: str | None = None) -> str:
    """Locate any valid Hades II .sdb file to borrow its 32-byte Granny platform magic header."""
    if explicit_path and os.path.exists(explicit_path):
        return os.path.abspath(explicit_path)
    cur = SCRIPT_DIR
    for _ in range(8):
        for rel in ("GR2/_Optimized/Blank.sdb", "GR2/_Optimized/Test.sdb", "Content/GR2/_Optimized/Blank.sdb"):
            cand = cur / rel
            if cand.exists():
                return str(cand)
        for sd in sorted(cur.glob("GR2/_Optimized/*.sdb")):
            return str(sd)
        cur = cur.parent
    fallback = r"C:\Program Files (x86)\Steam\steamapps\common\Hades II\Content\GR2\_Optimized\Blank.sdb"
    if os.path.exists(fallback):
        return fallback
    raise FileNotFoundError("Could not find a reference .sdb; pass --ref-sdb explicitly.")


def read_gpk_entries(gpk_path: pathlib.Path) -> list[tuple[str, bytes]]:
    """Parse a Hades II v1 .gpk into [(entry_name, lz4_compressed_gr2_bytes), ...]."""
    raw = gpk_path.read_bytes()
    ver, cnt = struct.unpack_from("<II", raw, 0)
    if ver != 1:
        raise ValueError(f"{gpk_path.name}: unexpected GPK version {ver} (expected 1)")
    off = 8
    entries: list[tuple[str, bytes]] = []
    for _ in range(cnt):
        nl = raw[off]
        off += 1
        ename = raw[off : off + nl].decode("utf-8")
        off += nl
        clen = struct.unpack_from("<I", raw, off)[0]
        off += 4
        comp = raw[off : off + clen]
        off += clen
        entries.append((ename, comp))
    return entries


def write_gpk_entries(out_path: pathlib.Path, entries: list[tuple[str, bytes]]) -> None:
    """Atomically write [(entry_name, lz4_compressed_gr2_bytes), ...] to a v1 .gpk."""
    tmp_path = out_path.with_suffix(".gpk.tmp")
    with open(tmp_path, "wb") as f:
        f.write(struct.pack("<II", 1, len(entries)))
        for ename, comp in entries:
            eb = ename.encode("utf-8")
            f.write(struct.pack("<B", len(eb)))
            f.write(eb)
            f.write(struct.pack("<I", len(comp)))
            f.write(comp)
    os.replace(tmp_path, out_path)


# ==============================================================================
# Coordinate Conversion, Quaternions & Spatial Shadow Mesh Decimation
# ==============================================================================
# Hades II (Granny2 / Maya convention): right-handed, Y-up, scale = centimeters.
# Unity: left-handed, Y-up, scale = meters.
# Reflection across X converts handedness and scales meters -> centimeters:
#   Position  : (-100 * x, +100 * y, +100 * z)
#   Normal    : (-nx, +ny, +nz)
#   Quaternion: (qx, -qy, -qz, qw)
#   Triangles : reverse winding (i0, i1, i2) -> (i0, i2, i1) so faces are not inside-out
#   UVs       : flip V vertically (u, 1.0 - v) to match DirectX / Granny top-down origin

def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return np.array([
        aw * bx + ax * bw + ay * bz - az * by,
        aw * by - ax * bz + ay * bw + az * bx,
        aw * bz + ax * by - ay * bx + az * bw,
        aw * bw - ax * bx - ay * by - az * bz,
    ], dtype=np.float64)


def qinv(q):
    return np.array([-q[0], -q[1], -q[2], q[3]], dtype=np.float64)


def qaxis(axis, ang: float):
    s = math.sin(ang * 0.5)
    c = math.cos(ang * 0.5)
    return np.array([axis[0] * s, axis[1] * s, axis[2] * s, c], dtype=np.float64)


def q_to_mat4(q, t=(0.0, 0.0, 0.0), s=(1.0, 1.0, 1.0)):
    """Build a row-major 4x4 transform matrix matching Granny's row-vector convention."""
    x, y, z, w = q
    xx, yy, zz = x * x, y * y, z * z
    xy, xz, yz = x * y, x * z, y * z
    wx, wy, wz = w * x, w * y, w * z
    m = np.eye(4, dtype=np.float64)
    m[0, 0] = (1 - 2 * (yy + zz)) * s[0]; m[0, 1] = 2 * (xy + wz) * s[0]; m[0, 2] = 2 * (xz - wy) * s[0]
    m[1, 0] = 2 * (xy - wz) * s[1]; m[1, 1] = (1 - 2 * (xx + zz)) * s[1]; m[1, 2] = 2 * (yz + wx) * s[1]
    m[2, 0] = 2 * (xz + wy) * s[2]; m[2, 1] = 2 * (yz - wx) * s[2]; m[2, 2] = (1 - 2 * (xx + yy)) * s[2]
    m[3, 0] = t[0]; m[3, 1] = t[1]; m[3, 2] = t[2]
    return m


def unity_to_granny_pos(p) -> tuple[float, float, float]:
    return (-100.0 * p[0], 100.0 * p[1], 100.0 * p[2])


def unity_to_granny_ori(q) -> tuple[float, float, float, float]:
    return (float(q[0]), -float(q[1]), -float(q[2]), float(q[3]))


def pack_transform(pos, ori, scale=(1.0, 1.0, 1.0)) -> bytes:
    """Pack a 68-byte GrannyTransform struct (Flags + Translation + Rotation + 3x3 ScaleShear)."""
    flags = 0
    if any(abs(v) > 1e-6 for v in pos):
        flags |= 1
    if any(abs(ori[i] - (0.0, 0.0, 0.0, 1.0)[i]) > 1e-6 for i in range(4)):
        flags |= 2
    if any(abs(scale[i] - 1.0) > 1e-6 for i in range(3)):
        flags |= 4
    ss = (scale[0], 0.0, 0.0, 0.0, scale[1], 0.0, 0.0, 0.0, scale[2])
    return struct.pack("<I3f4f9f", flags, *pos, *ori, *ss)


def decimate_granny_verts(
    verts_bytes: bytes, idx_bytes: bytes, use_16: bool, target_verts: int
) -> tuple[bytes, bytes, bool, int, int]:
    """
    Spatial voxel clustering decimation on PWN32 Granny vertices (40 bytes/vertex).

    Why we decimate shadow meshes:
      Hades II's ForgeRenderer allocates a hard-capped 10.00 MB static vertex buffer
      pool for all loaded ShadowMesh_MeshShape geometry (~20 B/vert). Keeping body
      shadows <= 250 verts and attached weapon shadows <= 80 verts allows dozens of
      mod characters and enemies in the same biome without overflowing the 10 MB cap.
    """
    vcount = len(verts_bytes) // 40
    if vcount <= target_verts:
        ic = len(idx_bytes) // (2 if use_16 else 4)
        return bytes(verts_bytes), bytes(idx_bytes), use_16, vcount, ic // 3

    v_dt = np.dtype([
        ("pos", "<3f4"),
        ("w", "4u1"),
        ("bi", "4u1"),
        ("norm", "<3f4"),
        ("uv", "<2f4"),
    ])
    arr = np.frombuffer(verts_bytes, dtype=v_dt)
    pos = arr["pos"].astype(np.float64)
    norms = arr["norm"].astype(np.float64)
    tris = np.frombuffer(idx_bytes, dtype="<u2" if use_16 else "<u4").reshape(-1, 3)

    pmin = pos.min(axis=0)
    span = np.maximum(pos.max(axis=0) - pmin, 1e-4)

    def cluster_at_grid(g_res: int):
        coords = np.clip(np.floor(((pos - pmin) / span) * (g_res - 1e-6)).astype(np.int64), 0, g_res - 1)
        keys = coords[:, 0] * (g_res * g_res) + coords[:, 1] * g_res + coords[:, 2]
        _, inv = np.unique(keys, return_inverse=True)

        remapped = inv[tris]
        valid = remapped[
            (remapped[:, 0] != remapped[:, 1])
            & (remapped[:, 1] != remapped[:, 2])
            & (remapped[:, 2] != remapped[:, 0])
        ]
        if len(valid) == 0:
            return None

        # Deduplicate triangles sharing the same 3 clustered vertices
        _, first_idx = np.unique(np.sort(valid, axis=1), axis=0, return_index=True)
        valid = valid[np.sort(first_idx)]
        used_c, compact_inv = np.unique(valid.ravel(), return_inverse=True)
        return len(used_c), inv, used_c, compact_inv.reshape(-1, 3)

    # Binary search highest voxel grid resolution whose output stays <= target_verts
    best = None
    lo, hi = 3, 64
    while lo <= hi:
        mid = (lo + hi) // 2
        res = cluster_at_grid(mid)
        if res is None:
            lo = mid + 1
        elif res[0] <= target_verts:
            best = res
            lo = mid + 1
        else:
            hi = mid - 1

    if best is None:
        for g_res in (4, 5, 6, 8, 10, 12, 16, 20, 24, 32):
            res = cluster_at_grid(g_res)
            if res is not None:
                best = res
                if res[0] > target_verts:
                    break

    if best is None:
        ic = len(idx_bytes) // (2 if use_16 else 4)
        return bytes(verts_bytes), bytes(idx_bytes), use_16, vcount, ic // 3

    nc, inv, used_c, out_tris = best
    out_arr = np.zeros(nc, dtype=v_dt)
    for new_i, old_c in enumerate(used_c):
        mem = np.where(inv == old_c)[0]
        cp = pos[members := mem].mean(axis=0)
        # Preserve exact skinning weights/bone indices from the member nearest cluster centroid
        rep = members[int(np.argmin(np.sum((pos[members] - cp) ** 2, axis=1)))]
        ns = norms[members].sum(axis=0)
        nl = float(np.linalg.norm(ns))
        out_arr[new_i]["pos"] = cp.astype(np.float32)
        out_arr[new_i]["w"] = arr[rep]["w"]
        out_arr[new_i]["bi"] = arr[rep]["bi"]
        out_arr[new_i]["norm"] = (ns / nl).astype(np.float32) if nl > 1e-8 else norms[rep]
        out_arr[new_i]["uv"] = arr[rep]["uv"]

    out_use_16 = nc < 65536
    out_idx = (out_tris.astype("<u2") if out_use_16 else out_tris.astype("<u4")).tobytes()
    return out_arr.tobytes(), out_idx, out_use_16, nc, len(out_tris)


# ==============================================================================
# Granny2 64-bit DLL ctypes Wrapper
# ==============================================================================
class GrannyLib:
    """Thin ctypes wrapper around Hades II's Ship/granny2_x64.dll for .gr2/.gpk serialization."""

    def __init__(self, dll_path: str, ref_sdb_path: str):
        self.g = ctypes.WinDLL(os.path.abspath(dll_path))
        g = self.g
        self.fi_type = ctypes.c_void_p.in_dll(g, "GrannyFileInfoType").value
        self.sd_type = ctypes.c_void_p.in_dll(g, "GrannyStringDatabaseType").value
        self.curve_dak32fc32f = ctypes.c_void_p.in_dll(g, "GrannyCurveDataDaK32fC32fType").value
        self.curve_daid = ctypes.c_void_p.in_dll(g, "GrannyCurveDataDaIdentityType").value

        g.GrannyBeginFileDataTreeWriting.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_int32, ctypes.c_int32]
        g.GrannyBeginFileDataTreeWriting.restype = ctypes.c_void_p
        g.GrannyEndFileDataTreeWriting.argtypes = [ctypes.c_void_p]

        self.STR_CB = ctypes.CFUNCTYPE(ctypes.c_uint64, ctypes.c_void_p, ctypes.c_char_p)
        g.GrannySetFileWriterStringCallback.argtypes = [ctypes.c_void_p, self.STR_CB, ctypes.c_void_p]

        g.GrannyBeginFile.argtypes = [ctypes.c_int32, ctypes.c_uint32, ctypes.c_void_p, ctypes.c_char_p, ctypes.c_char_p]
        g.GrannyBeginFile.restype = ctypes.c_void_p
        g.GrannySetFileStringDatabaseCRC.argtypes = [ctypes.c_void_p, ctypes.c_uint32]
        g.GrannyWriteDataTreeToFileBuilder.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
        g.GrannyWriteDataTreeToFileBuilder.restype = ctypes.c_bool
        g.GrannyEndFile.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
        g.GrannyEndFile.restype = ctypes.c_bool

        g.GrannyCreateStringDatabaseCRC.argtypes = [ctypes.c_void_p]
        g.GrannyCreateStringDatabaseCRC.restype = ctypes.c_uint32
        g.GrannyReadEntireFileFromMemory.argtypes = [ctypes.c_int32, ctypes.c_void_p]
        g.GrannyReadEntireFileFromMemory.restype = ctypes.c_void_p
        g.GrannyGetFileInfo.argtypes = [ctypes.c_void_p]
        g.GrannyGetFileInfo.restype = ctypes.c_void_p
        g.GrannyFreeFile.argtypes = [ctypes.c_void_p]

        # Borrow the 32-byte platform magic header from a known Hades II .sdb file
        with open(ref_sdb_path, "rb") as f:
            sdb_ref = f.read(32)
        self.magic_buf = ctypes.create_string_buffer(sdb_ref, 32)

        # Reuse a single process-wide 8 MB string arena in the low 4 GB address space so
        # multi-model in-process builders (e.g. SwornAssetBuilder.exe) never exhaust low-4GB
        # VirtualAlloc probe slots across dozens of sequential GrannyLib instantiations.
        k32 = ctypes.windll.kernel32
        k32.VirtualAlloc.argtypes = [ctypes.c_void_p, ctypes.c_size_t, ctypes.c_uint32, ctypes.c_uint32]
        k32.VirtualAlloc.restype = ctypes.c_void_p
        arena = getattr(GrannyLib, "_shared_low4g_arena", 0)
        if not arena:
            for base in range(0x10000000, 0x70000000, 0x02000000):
                arena = k32.VirtualAlloc(base, 8 * 1024 * 1024, 0x3000, 0x04)
                if arena and arena < 0x100000000:
                    GrannyLib._shared_low4g_arena = arena
                    break
        self.arena = arena
        if not self.arena or self.arena >= 0x100000000:
            raise RuntimeError("Failed to allocate low-4GB string arena")
        self.arena_off = 0
        self.str_cache: dict[str, int] = {}

        # PWN32 vertex definition (40 bytes per vertex):
        # Position(3f=12B) + BoneWeights(4u8 norm=4B) + BoneIndices(4u8=4B) + Normal(3f=12B) + UV0(2f=8B)
        self.vtx_type_ptr, self._vtx_keep = self.make_type_def([
            (10, b"Position", 0, 3),
            (14, b"BoneWeights", 0, 4),
            (12, b"BoneIndices", 0, 4),
            (10, b"Normal", 0, 3),
            (10, b"TextureCoordinates0", 0, 2),
        ])

    def cstr(self, s: str) -> int:
        if s in self.str_cache:
            return self.str_cache[s]
        raw = s.encode("utf-8") + b"\x00"
        addr = self.arena + self.arena_off
        ctypes.memmove(addr, raw, len(raw))
        self.arena_off += (len(raw) + 7) & ~7
        self.str_cache[s] = addr
        return addr

    def make_type_def(self, fields):
        buf = bytearray((len(fields) + 1) * 44)
        keep = []
        for i, (tid, nm, rp, arr) in enumerate(fields):
            nb = ctypes.create_string_buffer(nm)
            keep.append(nb)
            struct.pack_into("<IQQI", buf, i * 44, tid, ctypes.addressof(nb), rp, arr)
        arr_buf = (ctypes.c_uint8 * len(buf)).from_buffer(buf)
        keep.append(arr_buf)
        return ctypes.addressof(arr_buf), keep

    def build_sdb_and_gpk(self, builders, out_sdb_path: str, out_gpk_path: str, write_sdb: bool = False):
        """
        Compile a list of (entry_name, fi_builder_fn) pairs into .gr2 files and pack into a .gpk.
        Note: write_sdb defaults to False so every .gr2 stores its strings inline;
        this avoids colliding with or overwriting Base Hades II string database files.
        """
        with tempfile.TemporaryDirectory() as tmpdir:
            tmp_gr2 = os.path.join(tmpdir, "_tmp.gr2").encode("utf-8")
            tmpdir_b = tmpdir.encode("utf-8")

            crc = 0
            str_count = 0
            lookup_cb = None
            sdb_keep = []

            if write_sdb:
                collected = set()

                @self.STR_CB
                def collect_cb(data, s):
                    if s is not None:
                        collected.add(s)
                    return 1

                for ename, fn in builders:
                    fi_buf, keep = fn()
                    tw = self.g.GrannyBeginFileDataTreeWriting(self.fi_type, ctypes.addressof(fi_buf), 6, 0)
                    self.g.GrannySetFileWriterStringCallback(tw, collect_cb, 0)
                    fb = self.g.GrannyBeginFile(8, 0x80000039, self.magic_buf, tmpdir_b, b"gtmp")
                    ok1 = self.g.GrannyWriteDataTreeToFileBuilder(tw, fb)
                    ok2 = self.g.GrannyEndFile(fb, tmp_gr2)
                    self.g.GrannyEndFileDataTreeWriting(tw)
                    if not (ok1 and ok2):
                        raise RuntimeError(f"SDB pass 1 failed on {ename}")

                sorted_strs = [b""] + sorted(s for s in collected if s != b"")
                ptrs = [0]
                str_map = {None: 0}
                for idx, s in enumerate(sorted_strs, start=1):
                    sb = ctypes.create_string_buffer(s)
                    sdb_keep.append(sb)
                    ptrs.append(ctypes.addressof(sb))
                    str_map[s] = idx

                s_arr = (ctypes.c_uint64 * len(ptrs))(*ptrs)
                sdb_keep.append(s_arr)
                str_count = len(ptrs)
                sd_buf = (ctypes.c_uint8 * 32)()
                struct.pack_into("<iQIQQ", sd_buf, 0, len(ptrs), ctypes.addressof(s_arr), 0, 0, 0)
                crc = self.g.GrannyCreateStringDatabaseCRC(ctypes.addressof(sd_buf))
                struct.pack_into("<I", sd_buf, 12, crc)

                tw_sd = self.g.GrannyBeginFileDataTreeWriting(self.sd_type, ctypes.addressof(sd_buf), 6, 0)
                fb_sd = self.g.GrannyBeginFile(8, 0x80000039, self.magic_buf, tmpdir_b, b"gtmp")
                ok_sd1 = self.g.GrannyWriteDataTreeToFileBuilder(tw_sd, fb_sd)
                ok_sd2 = self.g.GrannyEndFile(fb_sd, out_sdb_path.encode("utf-8"))
                self.g.GrannyEndFileDataTreeWriting(tw_sd)
                if not (ok_sd1 and ok_sd2):
                    raise RuntimeError(f"Failed writing {out_sdb_path}")

                @self.STR_CB
                def _lookup_cb(data, s):
                    return str_map.get(s, 0)

                lookup_cb = _lookup_cb

            packed = []
            for ename, fn in builders:
                fi_buf, keep = fn()
                tw = self.g.GrannyBeginFileDataTreeWriting(self.fi_type, ctypes.addressof(fi_buf), 6, 0)
                if lookup_cb is not None:
                    self.g.GrannySetFileWriterStringCallback(tw, lookup_cb, 0)
                fb = self.g.GrannyBeginFile(8, 0x80000039, self.magic_buf, tmpdir_b, b"gtmp")
                if crc:
                    self.g.GrannySetFileStringDatabaseCRC(fb, crc)
                ok1 = self.g.GrannyWriteDataTreeToFileBuilder(tw, fb)
                ok2 = self.g.GrannyEndFile(fb, tmp_gr2)
                self.g.GrannyEndFileDataTreeWriting(tw)
                if not (ok1 and ok2):
                    raise RuntimeError(f"GPK write failed on {ename}")
                with open(tmp_gr2, "rb") as f:
                    gr2 = f.read()
                packed.append((ename, lz4.block.compress(gr2, store_size=False)))

        write_gpk_entries(pathlib.Path(out_gpk_path), packed)
        return crc, str_count, len(packed)


# ==============================================================================
# Unity Mesh & Skeleton Extractors -> GrannyMesh + ShadowMesh_MeshShape
# ==============================================================================
def read_unity_mesh_buffers(mesh):
    """Read raw vertex buffers (inline or .resS streamed) and return (vertex_count, read_attr_fn)."""
    vcount = mesh.m_VertexData.m_VertexCount
    vdata = mesh.m_VertexData.m_DataSize
    if not vdata and hasattr(mesh, "m_StreamData") and mesh.m_StreamData.size > 0:
        sd = mesh.m_StreamData
        rf = mesh.assets_file.parent.files[os.path.basename(sd.path)]
        rf.Position = sd.offset
        vdata = rf.read_bytes(sd.size)

    channels = mesh.m_VertexData.m_Channels
    fmt_sizes = {0: 4, 1: 2, 2: 1, 3: 1, 4: 2, 5: 2, 6: 1, 7: 1, 8: 2, 9: 2, 10: 4, 11: 4}
    stream_strides = {}
    for c in channels:
        if c.dimension > 0:
            end = c.offset + c.dimension * fmt_sizes.get(c.format, 4)
            stream_strides[c.stream] = max(stream_strides.get(c.stream, 0), end)
    stream_offsets = {}
    cur = 0
    for s in sorted(stream_strides):
        stream_offsets[s] = cur
        cur = (cur + vcount * stream_strides[s] + 15) & ~15

    def read_attr(ch_idx: int, v_idx: int, default):
        c = channels[ch_idx]
        if c.dimension == 0:
            return default
        off = stream_offsets[c.stream] + v_idx * stream_strides[c.stream] + c.offset
        if c.format == 0:    # Float32
            return struct.unpack_from(f"<{c.dimension}f", vdata, off)
        elif c.format == 1:  # Float16
            return tuple(float(x) for x in np.frombuffer(vdata, dtype=np.float16, count=c.dimension, offset=off))
        elif c.format == 2:  # UNorm8
            return tuple(x / 255.0 for x in struct.unpack_from(f"<{c.dimension}B", vdata, off))
        elif c.format == 4:  # UNorm16
            return tuple(x / 65535.0 for x in struct.unpack_from(f"<{c.dimension}H", vdata, off))
        elif c.format == 6:  # UInt8
            return struct.unpack_from(f"<{c.dimension}B", vdata, off)
        elif c.format == 8:  # UInt16
            return struct.unpack_from(f"<{c.dimension}H", vdata, off)
        elif c.format == 10: # UInt32
            return struct.unpack_from(f"<{c.dimension}I", vdata, off)
        return default

    return vcount, read_attr


def extract_skeleton_from_smr(smr):
    """
    Extract Granny-space bone hierarchy, local rest transforms, and inverse bind-pose matrices
    from a Unity SkinnedMeshRenderer. Any rotation/translation on the parent rig GameObject
    is baked into root bones (parent == -1) so root coordinates match Hades II world space.
    """
    bone_trs = [b.read() for b in smr.m_Bones]
    bone_names = [tr.m_GameObject.read().m_Name for tr in bone_trs]
    tr_to_idx = {b.path_id: i for i, b in enumerate(smr.m_Bones)}
    bone_parents = [tr_to_idx.get(tr.m_Father.path_id, -1) if tr.m_Father else -1 for tr in bone_trs]

    rig_tr = next(
        (
            bone_trs[i].m_Father.read()
            for i, p in enumerate(bone_parents)
            if p == -1 and bone_trs[i].m_Father and bone_trs[i].m_Father.path_id
        ),
        None,
    )
    if rig_tr is not None:
        rig_pos = (rig_tr.m_LocalPosition.x, rig_tr.m_LocalPosition.y, rig_tr.m_LocalPosition.z)
        rig_ori = np.array(
            [rig_tr.m_LocalRotation.x, rig_tr.m_LocalRotation.y, rig_tr.m_LocalRotation.z, rig_tr.m_LocalRotation.w],
            dtype=np.float64,
        )
    else:
        rig_pos = (0.0, 0.0, 0.0)
        rig_ori = np.array([0.0, 0.0, 0.0, 1.0], dtype=np.float64)

    bone_rest_pos, bone_rest_ori, bone_local_mat = [], [], []
    for i, tr in enumerate(bone_trs):
        lp = np.array([tr.m_LocalPosition.x, tr.m_LocalPosition.y, tr.m_LocalPosition.z], dtype=np.float64)
        lq = np.array([tr.m_LocalRotation.x, tr.m_LocalRotation.y, tr.m_LocalRotation.z, tr.m_LocalRotation.w], dtype=np.float64)
        if bone_parents[i] == -1 and rig_tr is not None:
            vq = qmul(rig_ori, qmul(np.array([lp[0], lp[1], lp[2], 0.0]), qinv(rig_ori)))
            lp = vq[:3] + np.array(rig_pos)
            lq = qmul(rig_ori, lq)
        gp = unity_to_granny_pos(lp)
        gq = unity_to_granny_ori(lq)
        bone_rest_pos.append(gp)
        bone_rest_ori.append(gq)
        bone_local_mat.append(q_to_mat4(gq, gp))

    bone_world_mat = [None] * len(bone_trs)

    def get_world(bi: int):
        if bone_world_mat[bi] is None:
            pidx = bone_parents[bi]
            bone_world_mat[bi] = bone_local_mat[bi] @ get_world(pidx) if pidx >= 0 else bone_local_mat[bi]
        return bone_world_mat[bi]

    bone_inv_world = [np.linalg.inv(get_world(i)).astype(np.float32).flatten().tolist() for i in range(len(bone_trs))]
    return bone_names, bone_parents, bone_rest_pos, bone_rest_ori, bone_inv_world, rig_pos, rig_ori


def build_granny_mesh_fi(
    gl: GrannyLib,
    out_name: str,
    tex_base_name: str,
    mesh,
    rot_mat3,
    bone_names,
    bone_parents,
    bone_rest_pos,
    bone_rest_ori,
    bone_inv_world,
    submesh_u_split: bool = False,
    shadow_target_override: int | None = None,
    model_name_override: str | None = None,
    skel_name_override: str | None = None,
):
    """
    Build GrannyFileInfo for <out_name>_Mesh + decimated <out_name>ShadowMesh_MeshShape.
    Set submesh_u_split=True when two Unity submeshes were combined into a 256+256 horizontal
    512x512 atlas so submesh 0 UVs map to [0, 0.5] and submesh 1+ UVs map to [0.5, 1.0].
    """
    vcount, read_attr = read_unity_mesh_buffers(mesh)
    granny_verts = bytearray(vcount * 40)
    v_granny_pos = np.zeros((vcount, 3), dtype=np.float64)
    v_skin_bi = []

    submesh_vert_group = None
    if submesh_u_split and len(mesh.m_SubMeshes) >= 2:
        ib_raw = bytes(mesh.m_IndexBuffer)
        idx_arr = np.frombuffer(ib_raw, dtype=np.uint16 if mesh.m_IndexFormat == 0 else np.uint32)
        elem_sz = 2 if mesh.m_IndexFormat == 0 else 4
        submesh_vert_group = np.zeros(vcount, dtype=np.int32)
        for si, sm in enumerate(mesh.m_SubMeshes):
            if si == 0:
                continue
            start_i = sm.firstByte // elem_sz
            sub_idx = idx_arr[start_i : start_i + sm.indexCount]
            submesh_vert_group[sub_idx] = 1

    has_skin = mesh.m_VertexData.m_Channels[12].dimension > 0
    for i in range(vcount):
        px, py, pz = read_attr(0, i, (0.0, 0.0, 0.0))[:3]
        nx, ny, nz = read_attr(1, i, (0.0, 1.0, 0.0))[:3]
        u, v = read_attr(4, i, (0.0, 0.0))[:2]
        if submesh_vert_group is not None:
            u = (0.5 + u * 0.5) if submesh_vert_group[i] > 0 else (u * 0.5)

        if has_skin:
            w_list = list(read_attr(12, i, (1.0, 0.0, 0.0, 0.0)))[:4]
            w_list += [0.0] * (4 - len(w_list))
            w_raw = np.array(w_list, dtype=np.float64)
            idx_list = list(read_attr(13, i, (0, 0, 0, 0)))[:4]
            idx_list += [0] * (4 - len(idx_list))
            nb = len(bone_names)
            idx0, idx1, idx2, idx3 = (x if 0 <= x < nb else 0 for x in idx_list)
            ws = float(np.sum(w_raw))
            w_norm = (w_raw / ws * 255.0) if ws > 1e-6 else np.array([255.0, 0, 0, 0])
            wi = [int(round(x)) for x in w_norm]
            # Granny skinning requires uint8 weights per vertex to sum to exactly 255
            diff = 255 - sum(wi)
            if diff != 0:
                mj = int(np.argmax(wi))
                wi[mj] = max(0, min(255, wi[mj] + diff))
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
        v_granny_pos[i] = (gx, gy, gz)
        v_skin_bi.append(((idx0 & 0xFF, wi[0]), (idx1 & 0xFF, wi[1]), (idx2 & 0xFF, wi[2]), (idx3 & 0xFF, wi[3])))

        struct.pack_into(
            "<3f4B4B3f2f", granny_verts, i * 40,
            gx, gy, gz, wi[0], wi[1], wi[2], wi[3],
            idx0 & 0xFF, idx1 & 0xFF, idx2 & 0xFF, idx3 & 0xFF,
            gnx, gny, gnz, u, 1.0 - v,
        )

    ib = bytes(mesh.m_IndexBuffer)
    if mesh.m_IndexFormat == 0:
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

    # Decimate the shadow mesh to stay well below Hades II's 10 MB static VB cap
    shadow_target = (
        int(shadow_target_override)
        if shadow_target_override is not None
        else (WEAPON_SHADOW_TARGET if len(bone_names) <= 1 else BODY_SHADOW_TARGET)
    )
    s_verts, s_indices, s_use_16, s_vcount, s_tri_count = decimate_granny_verts(
        bytes(granny_verts), bytes(granny_indices), use_16, shadow_target
    )

    def make_fi():
        keep = []
        art_buf = (ctypes.c_uint8 * 88)()
        struct.pack_into("<Q3if12fQQ", art_buf, 0, gl.cstr("Maya"), 202200, 0, 64, 100.0, 0,0,0, 1,0,0, 0,1,0, 0,0,1, 0, 0)
        keep.append(art_buf)

        # Link texture: GR2/<tex_base_name>.png maps to GR2\<tex_base_name> in the loaded .pkg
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

        nbones = len(bone_names)
        bones_buf = (ctypes.c_uint8 * (nbones * 164))()
        for i in range(nbones):
            xf = pack_transform(bone_rest_pos[i], bone_rest_ori[i])
            struct.pack_into("<Qi68s16ffQQ", bones_buf, i * 164, gl.cstr(bone_names[i]), bone_parents[i], xf, *bone_inv_world[i], 0.0, 0, 0)
        keep.append(bones_buf)

        skel_buf = (ctypes.c_uint8 * 40)()
        skel_name = skel_name_override or f"RIG-{out_name}"
        struct.pack_into("<QiQiQQ", skel_buf, 0, gl.cstr(skel_name), nbones, ctypes.addressof(bones_buf), 1, 0, 0)
        keep.append(skel_buf)
        skel_arr = (ctypes.c_uint64 * 1)(ctypes.addressof(skel_buf)); keep.append(skel_arr)

        vbuf = (ctypes.c_uint8 * len(granny_verts)).from_buffer(granny_verts); keep.append(vbuf)
        vd_buf = (ctypes.c_uint8 * 44)()
        struct.pack_into("<QiQiQiQ", vd_buf, 0, gl.vtx_type_ptr, vcount, ctypes.addressof(vbuf), 0, 0, 0, 0)
        keep.append(vd_buf)

        s_v_mut = bytearray(s_verts)
        vbuf2 = (ctypes.c_uint8 * len(s_v_mut)).from_buffer(s_v_mut); keep.append(vbuf2)
        vd_buf2 = (ctypes.c_uint8 * 44)()
        struct.pack_into("<QiQiQiQ", vd_buf2, 0, gl.vtx_type_ptr, s_vcount, ctypes.addressof(vbuf2), 0, 0, 0, 0)
        keep.append(vd_buf2)
        vd_arr = (ctypes.c_uint64 * 2)(ctypes.addressof(vd_buf), ctypes.addressof(vd_buf2)); keep.append(vd_arr)

        grp_buf = (ctypes.c_uint8 * 12)()
        struct.pack_into("<3i", grp_buf, 0, 0, 0, tri_count); keep.append(grp_buf)
        ibuf = (ctypes.c_uint8 * len(granny_indices)).from_buffer(granny_indices); keep.append(ibuf)
        tt_buf = (ctypes.c_uint8 * 132)()
        if use_16:
            struct.pack_into("<iQiQiQ", tt_buf, 0, 1, ctypes.addressof(grp_buf), 0, 0, icount, ctypes.addressof(ibuf))
        else:
            struct.pack_into("<iQiQiQ", tt_buf, 0, 1, ctypes.addressof(grp_buf), icount, ctypes.addressof(ibuf), 0, 0)
        keep.append(tt_buf)

        s_icount = s_tri_count * 3
        s_i_mut = bytearray(s_indices)
        grp_buf2 = (ctypes.c_uint8 * 12)()
        struct.pack_into("<3i", grp_buf2, 0, 0, 0, s_tri_count); keep.append(grp_buf2)
        ibuf2 = (ctypes.c_uint8 * len(s_i_mut)).from_buffer(s_i_mut); keep.append(ibuf2)
        tt_buf2 = (ctypes.c_uint8 * 132)()
        if s_use_16:
            struct.pack_into("<iQiQiQ", tt_buf2, 0, 1, ctypes.addressof(grp_buf2), 0, 0, s_icount, ctypes.addressof(ibuf2))
        else:
            struct.pack_into("<iQiQiQ", tt_buf2, 0, 1, ctypes.addressof(grp_buf2), s_icount, ctypes.addressof(ibuf2), 0, 0)
        keep.append(tt_buf2)
        tt_arr = (ctypes.c_uint64 * 2)(ctypes.addressof(tt_buf), ctypes.addressof(tt_buf2)); keep.append(tt_arr)

        mb_buf = (ctypes.c_uint64 * 1)(ctypes.addressof(mat_surf)); keep.append(mb_buf)
        mb_buf2 = (ctypes.c_uint64 * 1)(ctypes.addressof(mat_surf)); keep.append(mb_buf2)

        bone_pts = [[] for _ in range(nbones)]
        for vi in range(vcount):
            for bi, bw in v_skin_bi[vi]:
                if bw > 0 and bi < nbones:
                    bone_pts[bi].append(v_granny_pos[vi])
        bb_buf = (ctypes.c_uint8 * (nbones * 44))()
        bb_buf2 = (ctypes.c_uint8 * (nbones * 44))()
        for i in range(nbones):
            if bone_pts[i]:
                pts = np.array(bone_pts[i], dtype=np.float64)
                pts_h = np.hstack([pts, np.ones((len(pts), 1))])
                iwt = np.array(bone_inv_world[i], dtype=np.float64).reshape(4, 4)
                lpts = (pts_h @ iwt)[:, :3]
                bmin, bmax = lpts.min(axis=0).tolist(), lpts.max(axis=0).tolist()
            else:
                bmin, bmax = [-1.0, -1.0, -1.0], [1.0, 1.0, 1.0]
            struct.pack_into("<Q6fiQ", bb_buf, i * 44, gl.cstr(bone_names[i]), *bmin, *bmax, 0, 0)
            struct.pack_into("<Q6fiQ", bb_buf2, i * 44, gl.cstr(bone_names[i]), *bmin, *bmax, 0, 0)
        keep.append(bb_buf)
        keep.append(bb_buf2)

        mesh_buf = (ctypes.c_uint8 * 76)()
        struct.pack_into(
            "<QQiQQiQiQQQ", mesh_buf, 0,
            gl.cstr(f"{out_name}_Mesh"), ctypes.addressof(vd_buf), 0, 0, ctypes.addressof(tt_buf),
            1, ctypes.addressof(mb_buf), nbones, ctypes.addressof(bb_buf), 0, 0,
        )
        keep.append(mesh_buf)

        # Second mesh entry gives the character/prop its 3D cast shadow
        shadow_buf = (ctypes.c_uint8 * 76)()
        struct.pack_into(
            "<QQiQQiQiQQQ", shadow_buf, 0,
            gl.cstr(f"{out_name}ShadowMesh_MeshShape"), ctypes.addressof(vd_buf2), 0, 0, ctypes.addressof(tt_buf2),
            1, ctypes.addressof(mb_buf2), nbones, ctypes.addressof(bb_buf2), 0, 0,
        )
        keep.append(shadow_buf)

        mesh_arr = (ctypes.c_uint64 * 2)(ctypes.addressof(mesh_buf), ctypes.addressof(shadow_buf)); keep.append(mesh_arr)
        meshb_buf = (ctypes.c_uint64 * 2)(ctypes.addressof(mesh_buf), ctypes.addressof(shadow_buf)); keep.append(meshb_buf)

        mod_buf = (ctypes.c_uint8 * 112)()
        model_name = model_name_override or out_name
        struct.pack_into(
            "<QQ68siQQQ", mod_buf, 0,
            gl.cstr(model_name), ctypes.addressof(skel_buf), pack_transform((0.0, 0.0, 0.0), (0.0, 0.0, 0.0, 1.0)),
            2, ctypes.addressof(meshb_buf), 0, 0,
        )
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


# ==============================================================================
# Unity AnimationClip Decoder (Streamed + Dense + Constant Curves; Generic & Humanoid)
# ==============================================================================
def _parse_streamed_clip(sc) -> dict[int, list]:
    raw = struct.pack(f"<{len(sc.data)}I", *sc.data)
    pos = 0
    curves: dict[int, list] = {}
    while pos < len(raw):
        t = struct.unpack_from("<f", raw, pos)[0]
        nc = struct.unpack_from("<I", raw, pos + 4)[0]
        pos += 8
        for _ in range(nc):
            cidx = struct.unpack_from("<I", raw, pos)[0]
            c0, c1, c2, c3 = struct.unpack_from("<4f", raw, pos + 4)
            curves.setdefault(cidx, []).append((t, c0, c1, c2, c3))
            pos += 20
    return curves


def _eval_streamed(kfs, t: float) -> float:
    best = kfs[0]
    for kf in kfs:
        if kf[0] <= t + 1e-6:
            best = kf
        else:
            break
    kt, c0, c1, c2, c3 = best
    if kt < -1e10:
        return c3
    dt = t - kt
    return ((c0 * dt + c1) * dt + c2) * dt + c3


def _make_clip_evaluator(ac):
    """Build a 30 FPS curve sampler spanning Unity's Streamed, Dense, and Constant clip tracks."""
    mc = ac.m_MuscleClip
    clip = mc.m_Clip.data
    dur = max(0.033333, float(mc.m_StopTime - mc.m_StartTime))
    fps = 30.0
    nframes = max(2, int(round(dur * fps)) + 1)
    times = [min(dur, k / fps) for k in range(nframes)]

    sc = clip.m_StreamedClip
    dc = clip.m_DenseClip
    cc = clip.m_ConstantClip.data
    sc_curves = _parse_streamed_clip(sc) if sc.curveCount > 0 and len(sc.data) > 0 else {}
    n_sc = sc.curveCount
    n_dc = dc.m_CurveCount

    def eval_curve(cidx: int, t: float) -> float:
        if cidx < n_sc:
            kfs = sc_curves.get(cidx)
            return _eval_streamed(kfs, t) if kfs else 0.0
        elif cidx < n_sc + n_dc:
            di = cidx - n_sc
            f = t * dc.m_SampleRate
            f0 = max(0, min(dc.m_FrameCount - 1, int(math.floor(f))))
            f1 = min(dc.m_FrameCount - 1, f0 + 1)
            alpha = f - f0
            return dc.m_SampleArray[f0 * n_dc + di] + (dc.m_SampleArray[f1 * n_dc + di] - dc.m_SampleArray[f0 * n_dc + di]) * alpha
        else:
            ci = cidx - n_sc - n_dc
            return cc[ci] if ci < len(cc) else 0.0

    return dur, nframes, times, eval_curve


def _fix_quat_continuity(bone_ori) -> None:
    """Keep neighboring keyframe quaternions in the same hemisphere to avoid slerp flipping."""
    nframes = len(bone_ori[0]) if bone_ori else 0
    for bi in range(len(bone_ori)):
        for fi_t in range(1, nframes):
            p = bone_ori[bi][fi_t - 1]
            c = bone_ori[bi][fi_t]
            if p[0] * c[0] + p[1] * c[1] + p[2] * c[2] + p[3] * c[3] < 0.0:
                bone_ori[bi][fi_t] = (-c[0], -c[1], -c[2], -c[3])


def build_smr_ancestor_hash_map(smr) -> dict[int, int]:
    """Build Unity CRC32 transform path hashes for every bone in smr.m_Bones including ancestor rig prefixes."""
    extra: dict[int, int] = {}
    if smr is None or not getattr(smr, "m_Bones", None):
        return extra
    for bi, bp in enumerate(smr.m_Bones):
        try:
            cur = bp.read()
        except Exception:
            continue
        chain = []
        seen = set()
        while cur is not None:
            pid = getattr(cur, "path_id", None)
            if pid is not None and pid in seen:
                break
            if pid is not None:
                seen.add(pid)
            try:
                chain.append(cur.m_GameObject.read().m_Name)
            except Exception:
                break
            father = getattr(cur, "m_Father", None)
            if father and getattr(father, "path_id", 0):
                try:
                    cur = father.read()
                except Exception:
                    break
            else:
                break
        chain.reverse()
        for s in range(len(chain)):
            sub = "/".join(chain[s:])
            extra.setdefault(zlib.crc32(sub.encode("utf-8")) & 0xFFFFFFFF, bi)
    return extra


def _build_bone_hash_map(bone_names, bone_parents=None, av=None, extra_bone_hashes=None) -> dict[int, int]:
    """Map Unity CRC32 transform path hashes in AnimationClip bindings to skeleton bone indices."""
    name_to_bi = {n: i for i, n in enumerate(bone_names)}
    hash_to_bi: dict[int, int] = {}
    if av is not None and hasattr(av, "m_TOS"):
        for h, path in av.m_TOS:
            leaf = path.split("/")[-1]
            if leaf in name_to_bi:
                hash_to_bi[h & 0xFFFFFFFF] = name_to_bi[leaf]

    if extra_bone_hashes:
        for h, bi in extra_bone_hashes.items():
            if 0 <= bi < len(bone_names):
                hash_to_bi.setdefault(h & 0xFFFFFFFF, bi)

    if bone_parents is not None and len(bone_parents) == len(bone_names):
        full_paths = []
        for bi in range(len(bone_names)):
            parts = []
            cur = bi
            seen = set()
            while 0 <= cur < len(bone_names) and cur not in seen:
                seen.add(cur)
                parts.append(bone_names[cur])
                cur = bone_parents[cur]
            parts.reverse()
            full_paths.append(parts)
        for bi, parts in enumerate(full_paths):
            for s in range(len(parts)):
                sub = "/".join(parts[s:])
                hash_to_bi.setdefault(zlib.crc32(sub.encode("utf-8")) & 0xFFFFFFFF, bi)

    for bi, bname in enumerate(bone_names):
        h = zlib.crc32(bname.encode("utf-8")) & 0xFFFFFFFF
        hash_to_bi.setdefault(h, bi)
    return hash_to_bi


def _count_clip_bone_matches(ac, hash_to_bi) -> tuple[int, int]:
    matched = 0
    total = 0
    for gb in ac.m_ClipBindingConstant.genericBindings:
        if gb.typeID == 4 and gb.attribute in (1, 2):
            total += 1
            if (gb.path & 0xFFFFFFFF) in hash_to_bi:
                matched += 1
    return matched, total


def _build_human_muscle_map(av, bone_names):
    """Map Unity Humanoid muscle curve attributes (42..136) onto skeleton bones."""
    hum = av.m_Avatar.m_Human.data
    hskel = hum.m_Skeleton.data
    hb = list(hum.m_HumanBoneIndex)
    lh = list(hum.m_LeftHand.data.m_HandBoneIndex)
    rh = list(hum.m_RightHand.data.m_HandBoneIndex)
    hnode_to_bi = {}

    def find_bone(patterns):
        for pat in patterns:
            for i, n in enumerate(bone_names):
                if re.fullmatch(pat, n, re.I):
                    return i
        return None

    slot_candidates = {
        0: [r"root\.x", r"hips?", r"pelvis", r"mixamorig:hips"],
        1: [r"thigh_stretch\.l", r"l_?thigh", r"left_?upleg", r"mixamorig:leftupleg"],
        2: [r"thigh_stretch\.r", r"r_?thigh", r"right_?upleg", r"mixamorig:rightupleg"],
        3: [r"leg_stretch\.l", r"l_?calf", r"l_?shin", r"left_?leg", r"mixamorig:leftleg"],
        4: [r"leg_stretch\.r", r"r_?calf", r"r_?shin", r"right_?leg", r"mixamorig:rightleg"],
        5: [r"foot\.l", r"l_?foot", r"left_?foot", r"mixamorig:leftfoot"],
        6: [r"foot\.r", r"r_?foot", r"right_?foot", r"mixamorig:rightfoot"],
        7: [r"spine_01\.x", r"spine1?", r"spine_01", r"mixamorig:spine"],
        8: [r"spine_02\.x", r"spine2", r"chest", r"mixamorig:spine1"],
        9: [r"spine_03\.x", r"spine3", r"upperchest", r"mixamorig:spine2"],
        10: [r"neck\.x", r"neck", r"mixamorig:neck"],
        11: [r"head\.x", r"head", r"mixamorig:head"],
        12: [r"shoulder\.l", r"clavicle\.l", r"l_?clavicle", r"mixamorig:leftshoulder"],
        13: [r"shoulder\.r", r"clavicle\.r", r"r_?clavicle", r"mixamorig:rightshoulder"],
        14: [r"arm_stretch\.l", r"l_?upperarm", r"left_?arm", r"mixamorig:leftarm"],
        15: [r"arm_stretch\.r", r"r_?upperarm", r"right_?arm", r"mixamorig:rightarm"],
        16: [r"forearm_stretch\.l", r"l_?forearm", r"left_?forearm", r"mixamorig:leftforearm"],
        17: [r"forearm_stretch\.r", r"r_?forearm", r"right_?forearm", r"mixamorig:rightforearm"],
        18: [r"hand\.l", r"l_?hand", r"left_?hand", r"mixamorig:lefthand"],
        19: [r"hand\.r", r"r_?hand", r"right_?hand", r"mixamorig:righthand"],
        20: [r"toes_01\.l", r"l_?toe.*", r"left_?toe.*", r"mixamorig:lefttoebase"],
        21: [r"toes_01\.r", r"r_?toe.*", r"right_?toe.*", r"mixamorig:righttoebase"],
    }
    for slot, pats in slot_candidates.items():
        if slot < len(hb) and hb[slot] >= 0:
            bi = find_bone(pats)
            if bi is not None:
                hnode_to_bi[hb[slot]] = bi

    finger_names = ["thumb", "index", "middle", "ring", "pinky"]
    for side, hand_arr in [("l", lh), ("r", rh)]:
        for fidx, fn in enumerate(finger_names):
            for seg in range(3):
                hidx = hand_arr[fidx * 3 + seg]
                if hidx >= 0:
                    bi = find_bone([rf"c_{fn}{seg+1}\.{side}", rf"{fn}_{seg+1}\.{side}", rf"{side}_{fn}{seg+1}"])
                    if bi is not None:
                        hnode_to_bi[hidx] = bi

    attr_to_hc = {}

    def map_3(a0: int, hidx: int) -> None:
        if hidx >= 0 and hidx in hnode_to_bi:
            attr_to_hc[a0 + 0] = (hidx, 2)
            attr_to_hc[a0 + 1] = (hidx, 1)
            attr_to_hc[a0 + 2] = (hidx, 0)

    map_3(42, hb[7])
    map_3(45, hb[8])
    if hb[9] >= 0 and hskel.m_Node[hb[9]].m_AxesId >= 0:
        if hb[11] >= 0 and hskel.m_Node[hb[11]].m_ParentId == hb[10]:
            map_3(51, hb[10])
            map_3(54, hb[11])
        else:
            map_3(51, hb[9])
            map_3(54, hb[10])

    for a0, up, low, ft, toe in [(63, hb[1], hb[3], hb[5], hb[20]), (71, hb[2], hb[4], hb[6], hb[21])]:
        map_3(a0, up)
        if low >= 0 and low in hnode_to_bi:
            attr_to_hc[a0 + 3] = (low, 2); attr_to_hc[a0 + 4] = (low, 0)
        if ft >= 0 and ft in hnode_to_bi:
            attr_to_hc[a0 + 5] = (ft, 2); attr_to_hc[a0 + 6] = (ft, 1)
        if toe >= 0 and toe in hnode_to_bi:
            attr_to_hc[a0 + 7] = (toe, 2)

    for a0, sh, up, low, hd in [(79, hb[12], hb[14], hb[16], hb[18]), (88, hb[13], hb[15], hb[17], hb[19])]:
        if sh >= 0 and sh in hnode_to_bi:
            attr_to_hc[a0 + 0] = (sh, 2); attr_to_hc[a0 + 1] = (sh, 1)
        map_3(a0 + 2, up)
        if low >= 0 and low in hnode_to_bi:
            attr_to_hc[a0 + 5] = (low, 2); attr_to_hc[a0 + 6] = (low, 0)
        if hd >= 0 and hd in hnode_to_bi:
            attr_to_hc[a0 + 7] = (hd, 2); attr_to_hc[a0 + 8] = (hd, 1)

    for base_attr, hand_arr in [(97, lh), (117, rh)]:
        for fidx in range(5):
            b1, b2, b3 = hand_arr[fidx * 3], hand_arr[fidx * 3 + 1], hand_arr[fidx * 3 + 2]
            a0 = base_attr + fidx * 4
            if b1 in hnode_to_bi:
                attr_to_hc[a0 + 0] = (b1, 2); attr_to_hc[a0 + 1] = (b1, 1)
            if b2 in hnode_to_bi:
                attr_to_hc[a0 + 2] = (b2, 2)
            if b3 in hnode_to_bi:
                attr_to_hc[a0 + 3] = (b3, 2)

    return hum, hskel, hnode_to_bi, attr_to_hc


def sample_humanoid_clip(ac, av, bone_names, bone_rest_pos, bone_rest_ori):
    """Evaluate a Unity Humanoid retargeted AnimationClip onto exact skeleton bone transforms."""
    hum, hskel, hnode_to_bi, attr_to_hc = _build_human_muscle_map(av, bone_names)
    axes = hskel.m_AxesArray
    dur, nframes, times, eval_curve = _make_clip_evaluator(ac)
    attr_to_curve = {b.attribute: i for i, b in enumerate(ac.m_ClipBindingConstant.genericBindings)}

    nbones = len(bone_names)
    bone_pos = [[bone_rest_pos[bi] for _ in range(nframes)] for bi in range(nbones)]
    bone_ori = [[bone_rest_ori[bi] for _ in range(nframes)] for bi in range(nbones)]

    for fi_t, t in enumerate(times):
        rx = eval_curve(attr_to_curve[7], t) if 7 in attr_to_curve else 0.0
        ry = eval_curve(attr_to_curve[8], t) if 8 in attr_to_curve else 0.0
        rz = eval_curve(attr_to_curve[9], t) if 9 in attr_to_curve else 0.0
        qx = eval_curve(attr_to_curve[10], t) if 10 in attr_to_curve else 0.0
        qy = eval_curve(attr_to_curve[11], t) if 11 in attr_to_curve else 0.0
        qz = eval_curve(attr_to_curve[12], t) if 12 in attr_to_curve else 0.0
        qw = eval_curve(attr_to_curve[13], t) if 13 in attr_to_curve else 1.0
        qroot = np.array([qx, qy, qz, qw], dtype=np.float64)
        qn = np.linalg.norm(qroot)
        qroot = qroot / qn if qn > 1e-6 else np.array([0.0, 0.0, 0.0, 1.0])
        bone_pos[0][fi_t] = unity_to_granny_pos((rx * hum.m_Scale, ry * hum.m_Scale, rz * hum.m_Scale))
        bone_ori[0][fi_t] = unity_to_granny_ori(qroot)

        ang = {hi: [0.0, 0.0, 0.0] for hi in hnode_to_bi}
        for attr, (hidx, cidx) in attr_to_hc.items():
            if attr in attr_to_curve and hskel.m_Node[hidx].m_AxesId >= 0:
                m = eval_curve(attr_to_curve[attr], t)
                ax = axes[hskel.m_Node[hidx].m_AxesId]
                mn = [ax.m_Limit.m_Min.x, ax.m_Limit.m_Min.y, ax.m_Limit.m_Min.z][cidx]
                mx = [ax.m_Limit.m_Max.x, ax.m_Limit.m_Max.y, ax.m_Limit.m_Max.z][cidx]
                sg = [ax.m_Sgn.x, ax.m_Sgn.y, ax.m_Sgn.z][cidx]
                ang[hidx][cidx] = sg * m * (mx if m >= 0 else -mn)

        for hidx, bi in hnode_to_bi.items():
            if hidx == hum.m_HumanBoneIndex[0]:
                continue
            ax_id = hskel.m_Node[hidx].m_AxesId
            if ax_id < 0:
                continue
            ax = axes[ax_id]
            preQ = np.array([ax.m_PreQ.x, ax.m_PreQ.y, ax.m_PreQ.z, ax.m_PreQ.w])
            postQ = np.array([ax.m_PostQ.x, ax.m_PostQ.y, ax.m_PostQ.z, ax.m_PostQ.w])
            arx, ary, arz = ang[hidx]
            qm = qmul(qaxis((0, 0, 1), arz), qmul(qaxis((0, 1, 0), ary), qaxis((1, 0, 0), arx)))
            ql = qmul(preQ, qmul(qm, qinv(postQ)))
            bone_ori[bi][fi_t] = unity_to_granny_ori(ql / np.linalg.norm(ql))

    _fix_quat_continuity(bone_ori)
    return dur, times, bone_pos, bone_ori


def sample_generic_clip(
    ac,
    av,
    bone_names,
    bone_rest_pos,
    bone_rest_ori,
    rig_pos=(0.0, 0.0, 0.0),
    rig_ori=(0.0, 0.0, 0.0, 1.0),
    bone_parents=None,
    extra_bone_hashes=None,
):
    """Evaluate a Unity Generic transform AnimationClip onto the target skeleton bones."""
    dur, nframes, times, eval_curve = _make_clip_evaluator(ac)
    nbones = len(bone_names)
    bone_pos = [[bone_rest_pos[bi] for _ in range(nframes)] for bi in range(nbones)]
    bone_ori = [[bone_rest_ori[bi] for _ in range(nframes)] for bi in range(nbones)]
    hash_to_bi = _build_bone_hash_map(bone_names, bone_parents, av, extra_bone_hashes=extra_bone_hashes)

    pos_curves, rot_curves = {}, {}
    cidx = 0
    for gb in ac.m_ClipBindingConstant.genericBindings:
        if gb.typeID == 4 and gb.attribute == 1:    # localPosition (vec3)
            bi = hash_to_bi.get(gb.path & 0xFFFFFFFF)
            if bi is not None:
                pos_curves[bi] = (cidx, cidx + 1, cidx + 2)
            cidx += 3
        elif gb.typeID == 4 and gb.attribute == 2:  # localRotation (quat)
            bi = hash_to_bi.get(gb.path & 0xFFFFFFFF)
            if bi is not None:
                rot_curves[bi] = (cidx, cidx + 1, cidx + 2, cidx + 3)
            cidx += 4
        elif gb.typeID == 4 and gb.attribute == 3:  # localScale (vec3)
            cidx += 3
        else:
            cidx += 1

    rig_q = np.array(rig_ori, dtype=np.float64)
    rig_p = np.array(rig_pos, dtype=np.float64)
    has_rig_xf = np.linalg.norm(rig_p) > 1e-6 or abs(rig_q[3] - 1.0) > 1e-6

    def is_root_bone(bi: int) -> bool:
        return (bone_parents[bi] == -1) if bone_parents is not None else (bi == 0)

    for fi_t, t in enumerate(times):
        for bi, (cx, cy, cz) in pos_curves.items():
            lp = np.array([eval_curve(cx, t), eval_curve(cy, t), eval_curve(cz, t)], dtype=np.float64)
            if has_rig_xf and is_root_bone(bi):
                vq = qmul(rig_q, qmul(np.array([lp[0], lp[1], lp[2], 0.0]), qinv(rig_q)))
                lp = vq[:3] + rig_p
            bone_pos[bi][fi_t] = unity_to_granny_pos(lp)
        for bi, (qx_i, qy_i, qz_i, qw_i) in rot_curves.items():
            lq = np.array([eval_curve(qx_i, t), eval_curve(qy_i, t), eval_curve(qz_i, t), eval_curve(qw_i, t)], dtype=np.float64)
            qn = np.linalg.norm(lq)
            lq = lq / qn if qn > 1e-6 else np.array([0.0, 0.0, 0.0, 1.0])
            if has_rig_xf and is_root_bone(bi):
                lq = qmul(rig_q, lq)
            bone_ori[bi][fi_t] = unity_to_granny_ori(lq)

    _fix_quat_continuity(bone_ori)
    return dur, times, bone_pos, bone_ori


def sample_clip(
    ac,
    av,
    bone_names,
    bone_rest_pos,
    bone_rest_ori,
    rig_pos=(0.0, 0.0, 0.0),
    rig_ori=(0.0, 0.0, 0.0, 1.0),
    bone_parents=None,
    extra_bone_hashes=None,
):
    is_human = av is not None and any(x >= 0 for x in getattr(getattr(getattr(av.m_Avatar, "m_Human", None), "data", None), "m_HumanBoneIndex", []))
    if is_human and any(gb.path == 0 and gb.typeID in (1, 95) and gb.attribute >= 7 for gb in ac.m_ClipBindingConstant.genericBindings):
        return sample_humanoid_clip(ac, av, bone_names, bone_rest_pos, bone_rest_ori)
    return sample_generic_clip(
        ac,
        av,
        bone_names,
        bone_rest_pos,
        bone_rest_ori,
        rig_pos,
        rig_ori,
        bone_parents=bone_parents,
        extra_bone_hashes=extra_bone_hashes,
    )


def slice_sampled_clip(
    times,
    bone_pos,
    bone_ori,
    t_start: float,
    t_end: float,
    out_duration: float,
    fps: float = 30.0,
):
    """Deterministically slice/time-scale a sampled clip from [t_start, t_end] into out_duration at 30 FPS."""
    src_t = np.asarray(times, dtype=np.float64)
    n_out = max(2, int(round(out_duration * fps)) + 1)
    out_times = [min(out_duration, k / fps) for k in range(n_out)]
    nbones = len(bone_pos)
    out_pos = [[] for _ in range(nbones)]
    out_ori = [[] for _ in range(nbones)]

    for ot in out_times:
        u = (ot / out_duration) if out_duration > 1e-8 else 0.0
        st = t_start + (t_end - t_start) * u
        st = max(float(src_t[0]), min(float(src_t[-1]), st))
        idx = int(np.searchsorted(src_t, st, side="right")) - 1
        idx = max(0, min(len(src_t) - 2, idx))
        dt = float(src_t[idx + 1] - src_t[idx])
        alpha = ((st - float(src_t[idx])) / dt) if dt > 1e-8 else 0.0
        alpha = max(0.0, min(1.0, alpha))

        for bi in range(nbones):
            p0 = bone_pos[bi][idx]
            p1 = bone_pos[bi][idx + 1]
            out_pos[bi].append((
                p0[0] + (p1[0] - p0[0]) * alpha,
                p0[1] + (p1[1] - p0[1]) * alpha,
                p0[2] + (p1[2] - p0[2]) * alpha,
            ))
            q0 = np.asarray(bone_ori[bi][idx], dtype=np.float64)
            q1 = np.asarray(bone_ori[bi][idx + 1], dtype=np.float64)
            if float(np.dot(q0, q1)) < 0.0:
                q1 = -q1
            q = q0 * (1.0 - alpha) + q1 * alpha
            qn = float(np.linalg.norm(q))
            q = (q / qn) if qn > 1e-8 else q0
            out_ori[bi].append((float(q[0]), float(q[1]), float(q[2]), float(q[3])))

    _fix_quat_continuity(out_ori)
    return float(out_duration), out_times, out_pos, out_ori


def make_anim_fi_builder(gl: GrannyLib, out_name: str, anim_name: str, dur: float, times, bone_names, bpos, bori):
    """Build a GrannyFileInfo representing a single animation entry (<OutName>_<Clip>_C_00)."""
    def make_fi():
        keep = []
        art_buf = (ctypes.c_uint8 * 88)()
        struct.pack_into("<Q3if12fQQ", art_buf, 0, gl.cstr("Maya"), 202200, 0, 64, 100.0, 0,0,0, 1,0,0, 0,1,0, 0,0,1, 0, 0)
        keep.append(art_buf)

        id_buf = (ctypes.c_uint8 * 4)()
        struct.pack_into("<BBH", id_buf, 0, 2, 0, 9)
        keep.append(id_buf)
        id_ptr = ctypes.addressof(id_buf)

        def make_curve(controls):
            kbuf = (ctypes.c_float * len(times))(*times); keep.append(kbuf)
            cbuf = (ctypes.c_float * len(controls))(*controls); keep.append(cbuf)
            buf = (ctypes.c_uint8 * 28)()
            struct.pack_into("<BBHiQiQ", buf, 0, 1, 1, 0, len(times), ctypes.addressof(kbuf), len(controls), ctypes.addressof(cbuf))
            keep.append(buf)
            return ctypes.addressof(buf)

        nbones = len(bone_names)
        tt_buf = (ctypes.c_uint8 * (nbones * 60))()
        for bi in range(nbones):
            oc_ptr = make_curve([c for q in bori[bi] for c in q])
            pc_ptr = make_curve([c for p in bpos[bi] for c in p])
            struct.pack_into(
                "<QiQQQQQQ", tt_buf, bi * 60,
                gl.cstr(bone_names[bi]), 0, gl.curve_dak32fc32f, oc_ptr, gl.curve_dak32fc32f, pc_ptr, gl.curve_daid, id_ptr,
            )
        keep.append(tt_buf)

        tg_buf = (ctypes.c_uint8 * 164)()
        struct.pack_into(
            "<QiQiQiQiQ68si3fQQQ", tg_buf, 0,
            gl.cstr(out_name), 0, 0, nbones, ctypes.addressof(tt_buf), 0, 0, 0, 0,
            pack_transform((0, 0, 0), (0, 0, 0, 1)), 0, 0.0, 0.0, 0.0, 0, 0, 0,
        )
        keep.append(tg_buf)
        tg_arr = (ctypes.c_uint64 * 1)(ctypes.addressof(tg_buf)); keep.append(tg_arr)

        anim_buf = (ctypes.c_uint8 * 56)()
        struct.pack_into(
            "<Q3fiQ2iQQ", anim_buf, 0,
            gl.cstr(anim_name), dur, 1.0 / 30.0, 1.0, 1, ctypes.addressof(tg_arr), 1, 0, 0, 0,
        )
        keep.append(anim_buf)
        anim_arr = (ctypes.c_uint64 * 1)(ctypes.addressof(anim_buf)); keep.append(anim_arr)

        fi_buf = (ctypes.c_uint8 * 148)()
        struct.pack_into(
            "<3Q" + "iQ" * 9 + "2Q", fi_buf, 0,
            ctypes.addressof(art_buf), 0, gl.cstr(f"{anim_name}.fbx"),
            0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
            1, ctypes.addressof(tg_arr), 1, ctypes.addressof(anim_arr), 0, 0,
        )
        keep.append(fi_buf)
        return fi_buf, keep

    return make_fi


# ==============================================================================
# High-Level Unity Bundle -> Hades II Converter
# ==============================================================================
def convert_unity_bundles(
    gl: GrannyLib,
    model_paths: list[str],
    tex_paths: list[str],
    out_name: str,
    out_dir: str,
    tex_name_override: str | None = None,
    pkg_name_override: str | None = None,
    smr_filter: str | None = None,
    tex_asset_override: str | None = None,
    save_png: bool = False,
    tint: tuple[float, float, float] | None = None,
    bake_emissive: float = 0.0,
    emissive_asset_override: str | None = None,
    emissive_color: tuple[float, float, float] | None = None,
    submesh_tex_asset: str | None = None,
    overlay_path: str | None = None,
    shadow_target: int | None = None,
    merge_pkg: str | None = None,
    no_clips: bool = False,
    write_sdb: bool = False,
):
    """Generic Unity AssetBundle/.assets converter usable on any Unity game."""
    env_m = UnityPy.load(*model_paths)
    env_t = UnityPy.load(*tex_paths) if tex_paths else env_m

    smrs, avatars, clips = [], {}, {}
    for obj in env_m.objects:
        t = obj.type.name
        if t == "SkinnedMeshRenderer":
            s = obj.read()
            if not s.m_Mesh or not s.m_Mesh.path_id or not getattr(s, "m_Bones", None):
                continue
            try:
                m = s.m_Mesh.read()
                go = s.m_GameObject.read()
                tr = go.m_Transform.read()
            except Exception:
                continue
            parent = tr.m_Father.read().m_GameObject.read().m_Name if (tr.m_Father and tr.m_Father.path_id) else ""
            rot_w = abs(float(tr.m_LocalRotation.w))
            has_rot = abs(rot_w - 1.0) > 1e-3
            smrs.append((parent, go.m_Name, m.m_VertexData.m_VertexCount, has_rot, s, m))
        elif t == "Avatar":
            a = obj.read()
            avatars[a.m_Name] = a
        elif t == "AnimationClip":
            c = obj.read()
            if c.m_MuscleClip.m_StopTime - c.m_MuscleClip.m_StartTime > 0 and c.m_Name not in ("Clip Parameters", "Track Parameters"):
                clips[c.m_Name] = c

    if not smrs:
        raise RuntimeError(f"No rigged SkinnedMeshRenderer found in {model_paths}")

    if smr_filter:
        sf = smr_filter.lower()
        smrs = [x for x in smrs if sf in (x[0].lower() + " " + x[1].lower() + " " + x[5].m_Name.lower())]
        if not smrs:
            raise RuntimeError(f"No SkinnedMeshRenderer matching --smr-filter '{smr_filter}'")

    smrs.sort(key=lambda x: (any(k in (x[0] + " " + x[1]).lower() for k in ("cosmetic", "old", "corrupt", "weapon")), -x[2], len(x[1])))
    parent_name, go_name, _, _, smr, mesh = smrs[0]

    bone_names, bone_parents, bone_rest_pos, bone_rest_ori, bone_inv_world, rig_pos, rig_ori = extract_skeleton_from_smr(smr)

    # Match best Avatar by leaf bone-name overlap with m_TOS
    bset = set(bone_names)
    av = None
    best_overlap = -1
    for aname, cand in avatars.items():
        leaves = {p.split("/")[-1] for _, p in getattr(cand, "m_TOS", [])}
        ov = len(bset & leaves)
        if ov > best_overlap:
            best_overlap = ov
            av = cand

    is_humanoid_av = (
        av is not None
        and hasattr(av, "m_Avatar")
        and hasattr(av.m_Avatar, "m_Human")
        and av.m_Avatar.m_Human.data is not None
        and len(av.m_Avatar.m_Human.data.m_HumanBoneIndex) > 0
    )

    # Pick Texture2D albedo (or explicit override)
    all_tex_by_name = {}
    for obj in env_t.objects:
        if obj.type.name == "Texture2D":
            tx = obj.read()
            all_tex_by_name[tx.m_Name] = tx

    if tex_asset_override:
        if tex_asset_override not in all_tex_by_name:
            raise RuntimeError(f"Texture asset '{tex_asset_override}' not found (available: {list(all_tex_by_name)})")
        final_tex_img = all_tex_by_name[tex_asset_override].image
    else:
        tex_exclude = ("emissive", "emission", "normal", "mask", "gradient", "icon", "vfx", "fx", "trail", "weapon")
        cands = []
        for tx in all_tex_by_name.values():
            tl = tx.m_Name.lower()
            if tx.m_Width < 128 or any(k in tl for k in tex_exclude):
                continue
            cands.append((not ("albedo" in tl or "diffuse" in tl or "base" in tl or "tex" in tl), -tx.m_Width, len(tx.m_Name), tx))
        if not cands:
            raise RuntimeError(f"No suitable Texture2D found in {tex_paths or model_paths}; pass --tex-asset explicitly.")
        cands.sort(key=lambda x: x[:3])
        final_tex_img = cands[0][3].image

    submesh_u_split = False
    if submesh_tex_asset:
        if submesh_tex_asset not in all_tex_by_name:
            raise RuntimeError(f"Submesh texture '{submesh_tex_asset}' not found (available: {list(all_tex_by_name)})")
        left_img = final_tex_img.convert("RGBA").resize((256, 512), Image.Resampling.LANCZOS)
        right_img = all_tex_by_name[submesh_tex_asset].image.convert("RGBA").resize((256, 512), Image.Resampling.LANCZOS)
        atlas = Image.new("RGBA", (512, 512), (0, 0, 0, 255))
        atlas.paste(left_img, (0, 0))
        atlas.paste(right_img, (256, 0))
        final_tex_img = atlas
        submesh_u_split = True

    if tint is not None or bake_emissive > 0.0:
        arr = np.array(final_tex_img.convert("RGBA"), dtype=np.float32)
        if tint is not None:
            arr[:, :, 0] *= tint[0]
            arr[:, :, 1] *= tint[1]
            arr[:, :, 2] *= tint[2]
        if bake_emissive > 0.0 and emissive_asset_override and emissive_asset_override in all_tex_by_name:
            em_img = all_tex_by_name[emissive_asset_override].image.convert("RGBA").resize(final_tex_img.size, Image.Resampling.LANCZOS)
            em_arr = np.array(em_img, dtype=np.float32)
            ec = emissive_color if emissive_color is not None else (1.0, 1.0, 1.0)
            arr[:, :, 0] += em_arr[:, :, 0] * float(bake_emissive) * float(ec[0])
            arr[:, :, 1] += em_arr[:, :, 1] * float(bake_emissive) * float(ec[1])
            arr[:, :, 2] += em_arr[:, :, 2] * float(bake_emissive) * float(ec[2])
        final_tex_img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")

    if overlay_path:
        final_tex_img = apply_overlay_image(final_tex_img, overlay_path)

    tex_base_name = tex_name_override or f"{out_name}_Albedo"
    pkg_base_name = pkg_name_override or tex_base_name
    out_pkg = pathlib.Path(merge_pkg) if merge_pkg else (pathlib.Path(out_dir) / f"{pkg_base_name}.pkg")
    if save_png:
        png_path = pathlib.Path(out_dir) / f"{tex_base_name}.png"
        final_tex_img.convert("RGBA").resize((512, 512), Image.Resampling.LANCZOS).save(png_path)
    if merge_pkg:
        merge_single_texture_into_pkg(final_tex_img, tex_base_name, out_pkg)
    else:
        write_single_texture_pkg(final_tex_img, tex_base_name, out_pkg)

    val_tr = smr.m_GameObject.read().m_Transform.read()
    vq_rot = np.array([val_tr.m_LocalRotation.x, val_tr.m_LocalRotation.y, val_tr.m_LocalRotation.z, val_tr.m_LocalRotation.w], dtype=np.float64)
    rot_mat3 = q_to_mat4(vq_rot)[:3, :3].T

    mesh_builder, vcount, tri_count = build_granny_mesh_fi(
        gl, out_name, tex_base_name, mesh, rot_mat3, bone_names, bone_parents, bone_rest_pos, bone_rest_ori, bone_inv_world,
        submesh_u_split=submesh_u_split, shadow_target_override=shadow_target,
    )

    builders = [(f"{out_name}_Mesh", mesh_builder)]
    if not no_clips:
        hash_to_bi = _build_bone_hash_map(bone_names, bone_parents, av)
        best_clips = {}
        for cname, ac in sorted(clips.items()):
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
            anim_entry = f"{out_name}_{short_clean}_C_00"
            prev = best_clips.get(anim_entry)
            if prev is None or score > prev[0]:
                best_clips[anim_entry] = (score, cname, ac)

        for anim_entry, (_, cname, ac) in sorted(best_clips.items()):
            dur, times, bpos, bori = sample_clip(ac, av, bone_names, bone_rest_pos, bone_rest_ori, rig_pos, rig_ori, bone_parents=bone_parents)
            builders.append((anim_entry, make_anim_fi_builder(gl, out_name, anim_entry, dur, times, bone_names, bpos, bori)))

    out_sdb = os.path.join(out_dir, f"{out_name}.sdb")
    out_gpk = os.path.join(out_dir, f"{out_name}.gpk")
    crc, _, ecnt = gl.build_sdb_and_gpk(builders, out_sdb, out_gpk, write_sdb=write_sdb)
    return out_gpk, str(out_pkg), vcount, tri_count, len(bone_names), ecnt, crc


def main() -> None:
    default_out = str(SCRIPT_DIR)
    p = argparse.ArgumentParser(description="Convert Unity AssetBundles / SWORN assets to Hades II .gpk + 512x512 BC7 .pkg")
    p.add_argument("name", nargs="?", help="Optional SWORN shorthand key (e.g. monk, bowknight)")
    p.add_argument("--bundle", nargs="+", help="Generic mode: path(s) to Unity .bundle / .assets containing mesh & clips")
    p.add_argument("--tex-bundle", nargs="+", help="Generic mode: optional separate Unity texture bundle(s)")
    p.add_argument("--out-name", help="Output model prefix (e.g. BowKnight -> BowKnight.gpk + BowKnight_Mesh)")
    p.add_argument("--tex-name", help="Internal GR2/<Name>.png and pkg asset name (defaults to <OutName>_Albedo)")
    p.add_argument("--pkg-name", help="Output .pkg filename without extension")
    p.add_argument("--smr-filter", help="Substring required in SkinnedMeshRenderer GameObject or Mesh name")
    p.add_argument("--tex-asset", help="Exact Texture2D asset name to extract as albedo")
    p.add_argument("--submesh-tex-asset", help="Optional 2nd Texture2D asset name for m_SubMeshes>=2 side-by-side 256+256 UV atlas")
    p.add_argument("--overlay", help="Optional transparent RGBA PNG overlay (assets_original/...) composited before BC7 encoding")
    p.add_argument("--emissive-asset", help="Optional Texture2D asset name to bake additively")
    p.add_argument("--bake-emissive", type=float, default=0.0, help="Additive emissive strength (0.0 disables)")
    p.add_argument("--emissive-color", help="Optional emissive RGB multiplier R,G,B")
    p.add_argument("--tint", help="Optional albedo RGB tint multiplier R,G,B")
    p.add_argument("--shadow-target", type=int, help="Override shadow mesh vertex target (default: 250 body / 80 prop)")
    p.add_argument("--merge-pkg", help="Merge GR2\\<TexName> into an existing biome .pkg instead of writing a standalone .pkg")
    p.add_argument("--no-clips", action="store_true", help="Export only the rigged mesh (skip AnimationClips)")
    p.add_argument("--write-sdb", action="store_true", help="Write external <OutName>.sdb string database alongside <OutName>.gpk")
    p.add_argument("--json-summary", action="store_true", help="Emit machine-readable JSON summary to stdout")
    p.add_argument("--save-png", action="store_true", help="Also save the 512x512 RGBA PNG next to the .pkg")
    p.add_argument("--out-dir", default=default_out, help="Output folder")
    p.add_argument("--sworn-dir", default=r"C:\Program Files (x86)\Steam\steamapps\common\Sworn\SWORN_Data\StreamingAssets\aa\StandaloneWindows64")
    p.add_argument("--granny-dll", help="Path to Hades II granny2_x64.dll")
    p.add_argument("--ref-sdb", help="Path to any Hades II .sdb for platform header magic")
    args = p.parse_args()

    os.makedirs(args.out_dir, exist_ok=True)
    gl = GrannyLib(find_granny_dll(args.granny_dll), find_ref_sdb(args.ref_sdb))

    tint = tuple(float(x) for x in args.tint.split(",")) if args.tint else None
    em_col = tuple(float(x) for x in args.emissive_color.split(",")) if args.emissive_color else None

    if args.bundle:
        out_name = args.out_name or pathlib.Path(args.bundle[0]).stem
        gpk, pkg, vc, tc, bc, ecnt, crc = convert_unity_bundles(
            gl,
            args.bundle,
            args.tex_bundle or [],
            out_name,
            args.out_dir,
            tex_name_override=args.tex_name,
            pkg_name_override=args.pkg_name,
            smr_filter=args.smr_filter,
            tex_asset_override=args.tex_asset,
            save_png=args.save_png,
            tint=tint,
            bake_emissive=args.bake_emissive,
            emissive_asset_override=args.emissive_asset,
            emissive_color=em_col,
            submesh_tex_asset=args.submesh_tex_asset,
            overlay_path=args.overlay,
            shadow_target=args.shadow_target,
            merge_pkg=args.merge_pkg,
            no_clips=args.no_clips,
            write_sdb=args.write_sdb,
        )
    elif args.name:
        key = args.name.lower().replace("_", "").replace("-", "").replace(" ", "")
        if key in CHARACTER_ALIASES:
            ck = CHARACTER_ALIASES[key]
            m_b = [os.path.join(args.sworn_dir, f"base_player_character_{ck}_model_assets_all.bundle")]
            t_b = [os.path.join(args.sworn_dir, f"base_player_character_{ck}_texture_assets_all.bundle")]
            out_name = args.out_name or CANONICAL_CHAR_NAMES[ck]
        else:
            m_b = [os.path.join(args.sworn_dir, f"base_mob_{key}_assets_all.bundle")]
            tb = os.path.join(args.sworn_dir, f"base_mob_{key}_texture_assets_all.bundle")
            t_b = [tb] if os.path.exists(tb) else []
            out_name = args.out_name or args.name
        gpk, pkg, vc, tc, bc, ecnt, crc = convert_unity_bundles(
            gl, m_b, t_b, out_name, args.out_dir,
            tex_name_override=args.tex_name, pkg_name_override=args.pkg_name,
            smr_filter=args.smr_filter, tex_asset_override=args.tex_asset,
            save_png=args.save_png, tint=tint, bake_emissive=args.bake_emissive,
            emissive_asset_override=args.emissive_asset, emissive_color=em_col,
            submesh_tex_asset=args.submesh_tex_asset, overlay_path=args.overlay,
            shadow_target=args.shadow_target, merge_pkg=args.merge_pkg,
            no_clips=args.no_clips, write_sdb=args.write_sdb,
        )
    else:
        p.error("Provide --bundle <path...> (generic Unity) or a SWORN shorthand name.")
        return

    if args.json_summary:
        print(json.dumps({
            "out_name": out_name,
            "gpk": gpk,
            "sdb": os.path.splitext(gpk)[0] + ".sdb" if args.write_sdb else None,
            "pkg": pkg,
            "verts": vc,
            "tris": tc,
            "bones": bc,
            "entry_count": ecnt,
            "clip_count": ecnt - 1,
            "sdb_crc": crc,
        }, indent=2))
    else:
        print(f"Converted -> {out_name}:")
        print(f"  GPK: {gpk} ({ecnt} entries: 1 model + {ecnt - 1} anims, verts={vc}, tris={tc}, bones={bc})")
        if args.write_sdb:
            print(f"  SDB: {os.path.splitext(gpk)[0]}.sdb (crc={crc:#010x})")
        print(f"  PKG: {pkg} (512x512 BC7 6-mip XNBw)")


if __name__ == "__main__":
    main()
