#!/usr/bin/env python3
r"""
Convert a 512x512 (or any size, auto-resized to 512x512) PNG texture into a
Hades II v7 .pkg file (XNBw v6, BC7 format 28, 6 mipmaps), or inspect/merge
GR2\\* textures across .pkg files.

Usage examples:
    # 1. Convert a 512x512 PNG into MyEnemy_Albedo.pkg storing asset GR2\MyEnemy_Albedo
    python png_to_hades2_pkg.py MyEnemy_Albedo.png --asset-name MyEnemy_Albedo --out MyEnemy_Albedo.pkg

    # 2. List all entries inside an existing Hades II .pkg
    python png_to_hades2_pkg.py --list path/to/MyBiome.pkg

    # 3. Merge/inject one or more GR2\* .pkg textures into a target .pkg (e.g. a per-biome package)
    python png_to_hades2_pkg.py --merge TargetBiome.pkg BowKnight_Bow_Albedo.pkg SwordKnight_Sword_Albedo.pkg
"""

from __future__ import annotations

import argparse
import os
import pathlib
import struct
import lz4.block
import numpy as np
from PIL import Image


# ==============================================================================
# Pure-NumPy BC7 Mode 6 Fallback Encoder (used only if 'etcpak' is not installed)
# ==============================================================================
_BC7_WEIGHTS4 = np.array(
    [0, 4, 9, 13, 17, 21, 26, 30, 34, 38, 43, 47, 51, 55, 60, 64],
    dtype=np.float32,
)


def encode_bc7_mode6_mip(rgba: np.ndarray) -> bytes:
    """Encode an (H, W, 4) uint8 RGBA image into BC7 Mode 6 blocks (16 bytes per 4x4 block)."""
    h, w, _ = rgba.shape
    bh, bw = h // 4, w // 4
    # Reshape into (num_blocks, 16_pixels, 4_channels)
    blocks = (
        rgba.reshape(bh, 4, bw, 4, 4)
        .transpose(0, 2, 1, 3, 4)
        .reshape(-1, 16, 4)
        .astype(np.float32)
    )
    n = blocks.shape[0]

    # Pick luminance-weighted min/max pixels in each 4x4 block as endpoints
    score = (
        blocks[:, :, 0] * 0.299
        + blocks[:, :, 1] * 0.587
        + blocks[:, :, 2] * 0.114
        + blocks[:, :, 3] * 0.25
    )
    ep0 = blocks[np.arange(n), score.argmin(axis=1)]
    ep1 = blocks[np.arange(n), score.argmax(axis=1)]

    # Mode 6 uses 7-bit RGB + 7-bit A endpoints + 1 shared p-bit per endpoint
    q0 = np.clip(np.round(ep0 / 2.0), 0, 127).astype(np.uint64)
    q1 = np.clip(np.round(ep1 / 2.0), 0, 127).astype(np.uint64)
    p0 = ((ep0.mean(axis=1) % 2.0) >= 1.0).astype(np.uint64)
    p1 = ((ep1.mean(axis=1) % 2.0) >= 1.0).astype(np.uint64)

    r_ep0 = ((q0 << np.uint64(1)) | p0[:, None]).astype(np.float32)
    r_ep1 = ((q1 << np.uint64(1)) | p1[:, None]).astype(np.float32)

    # Compute 16 interpolated palette colors per block and pick closest index (0..15)
    w4 = _BC7_WEIGHTS4[None, :, None]
    pal = ((64.0 - w4) * r_ep0[:, None, :] + w4 * r_ep1[:, None, :] + 32.0) / 64.0
    dists = np.sum((blocks[:, :, None, :] - pal[:, None, :, :]) ** 2, axis=3)
    idx = dists.argmin(axis=2).astype(np.uint64)

    # Anchor index[0] must have MSB=0 (< 8); swap endpoints & invert indices if >= 8
    swap = idx[:, 0] >= 8
    if np.any(swap):
        q0_s, q1_s = q0[swap].copy(), q1[swap].copy()
        q0[swap], q1[swap] = q1_s, q0_s
        p0_s, p1_s = p0[swap].copy(), p1[swap].copy()
        p0[swap], p1[swap] = p1_s, p0_s
        idx[swap] = 15 - idx[swap]

    # Pack 128-bit BC7 Mode 6 bitstream (mode bit 6 -> 0x40)
    lo = np.full(n, 0x40, dtype=np.uint64)
    lo |= (q0[:, 0] << np.uint64(7))  | (q1[:, 0] << np.uint64(14))
    lo |= (q0[:, 1] << np.uint64(21)) | (q1[:, 1] << np.uint64(28))
    lo |= (q0[:, 2] << np.uint64(35)) | (q1[:, 2] << np.uint64(42))
    lo |= (q0[:, 3] << np.uint64(49)) | (q1[:, 3] << np.uint64(56))
    lo |= (p0 << np.uint64(63))

    hi = p1.copy()
    hi |= (idx[:, 0] << np.uint64(1))
    for k in range(1, 16):
        hi |= (idx[:, k] << np.uint64(4 * k))

    out = np.empty((n, 2), dtype="<u8")
    out[:, 0] = lo
    out[:, 1] = hi
    return out.tobytes()


# ==============================================================================
# Hades II XNBw v6 & Package (.pkg v7) Serialization
# ==============================================================================
def build_xnbw_bc7(pil_img: Image.Image, size: int = 512, mip_count: int = 6) -> bytes:
    """
    Build an uncompressed XNBw v6 2D texture payload from a PIL image.

    Standard Hades II 3D model textures are:
      - 512x512 RGBA resized cleanly via LANCZOS
      - 6 mip levels: 512x512, 256x256, 128x128, 64x64, 32x32, 16x16
      - SurfaceFormat 28 (BC7_UNORM)
    """
    try:
        import etcpak
    except ImportError:
        etcpak = None

    img = pil_img.convert("RGBA").resize((size, size), Image.Resampling.LANCZOS)
    mip_data = bytearray()
    w, h = size, size
    for m in range(mip_count):
        cur = img if m == 0 else img.resize((w, h), Image.Resampling.LANCZOS)
        if etcpak is not None:
            mip_data.extend(etcpak.compress_bc7(cur.tobytes(), w, h))
        else:
            mip_data.extend(encode_bc7_mode6_mip(np.array(cur, dtype=np.uint8)))
        w //= 2
        h //= 2

    # XNBw v6 header (30 bytes total):
    #   4s  magic       = b"XNBw"
    #   B   version     = 6
    #   B   flags       = 0 (uncompressed XNBw; outer .pkg chunk handles LZ4)
    #   I   total_size  = 30 + len(mip_data)
    #   I   fmt         = 28 (DXGI_FORMAT_BC7_UNORM / MonoGame BC7)
    #   I   width       = 512
    #   I   height      = 512
    #   I   mip_count   = 6
    #   I   data_bytes  = len(mip_data)
    xnb_total = 30 + len(mip_data)
    xnb_hdr = struct.pack(
        "<4s2B6I",
        b"XNBw", 6, 0, xnb_total, 28, size, size, mip_count, len(mip_data),
    )
    return xnb_hdr + bytes(mip_data)


def read_pkg_entries(pkg_path: pathlib.Path) -> list[tuple[str, bytes]]:
    """Parse a Hades II v7 .pkg file and return all (asset_path, payload_bytes) entries."""
    raw = pkg_path.read_bytes()
    if raw[:4] != b"\x20\x00\x00\x07":
        raise ValueError(f"{pkg_path}: unexpected .pkg header {raw[:4].hex()} (expected 20000007)")

    entries: list[tuple[str, bytes]] = []
    off = 4
    while off < len(raw):
        cflag = raw[off]
        off += 1
        if cflag == 1:
            clen = struct.unpack_from(">I", raw, off)[0]
            off += 4
            uncomp = lz4.block.decompress(raw[off : off + clen], uncompressed_size=64 * 1024 * 1024)
            off += clen
        elif cflag == 0:
            uncomp = raw[off:]
            off = len(raw)
        else:
            raise ValueError(f"{pkg_path}: invalid chunk flag {cflag:#x} at offset {off - 1}")

        uo = 0
        while uo < len(uncomp):
            tag = uncomp[uo]
            uo += 1
            if tag in (0xBE, 0xFF):
                # 0xBE = end of this chunk, 0xFF = end of entire package
                break
            if tag != 0xAD:
                raise ValueError(f"{pkg_path}: unexpected entry tag {tag:#x}")
            plen = uncomp[uo]
            uo += 1
            asset_path = uncomp[uo : uo + plen].decode("utf-8")
            uo += plen
            xlen = struct.unpack_from(">I", uncomp, uo)[0]
            uo += 4
            payload = uncomp[uo : uo + xlen]
            uo += xlen
            entries.append((asset_path, payload))
    return entries


def write_pkg(out_pkg_path: pathlib.Path, entries: list[tuple[str, bytes]]) -> None:
    """Write (asset_path, payload_bytes) entries into a Hades II v7 LZ4-compressed .pkg."""
    MAX_CHUNK_UNCOMP = 32 * 1024 * 1024
    chunks: list[bytes] = []
    cur = bytearray()

    for asset_path, payload in entries:
        path_b = asset_path.encode("utf-8")
        if len(path_b) > 255:
            raise ValueError(f"Asset path exceeds 255 bytes: {asset_path}")
        rec = bytearray()
        rec.append(0xAD)
        rec.append(len(path_b))
        rec.extend(path_b)
        rec.extend(struct.pack(">I", len(payload)))
        rec.extend(payload)

        if cur and len(cur) + len(rec) + 1 > MAX_CHUNK_UNCOMP:
            cur.append(0xBE)  # end-of-chunk sentinel
            chunks.append(bytes(cur))
            cur = bytearray()
        cur.extend(rec)

    cur.append(0xFF)  # end-of-package sentinel
    chunks.append(bytes(cur))

    tmp_path = out_pkg_path.with_suffix(".pkg.tmp")
    with open(tmp_path, "wb") as f:
        f.write(b"\x20\x00\x00\x07")
        for chunk in chunks:
            comp = lz4.block.compress(chunk, store_size=False)
            f.write(b"\x01")
            f.write(struct.pack(">I", len(comp)))
            f.write(comp)
    os.replace(tmp_path, out_pkg_path)


def apply_overlay_image(base_img: Image.Image, overlay_path: str | pathlib.Path | None) -> Image.Image:
    """Alpha-composite a transparent RGBA overlay PNG onto base_img (resized to match base_img)."""
    if not overlay_path:
        return base_img
    base = base_img.convert("RGBA")
    ov = Image.open(overlay_path).convert("RGBA")
    if ov.size != base.size:
        ov = ov.resize(base.size, Image.Resampling.LANCZOS)
    return Image.alpha_composite(base, ov)


def apply_white_cloth_recolor(
    base_img: Image.Image,
    target_rgb: tuple[int, int, int],
    *,
    lum_min: float = 0.46,
    lum_ramp: float = 0.10,
    sat_max: float = 0.25,
    sat_ramp: float = 0.07,
    brightness_boost: float = 1.05,
    exclude_rects: list[list[float]] | None = None,
) -> Image.Image:
    """Deterministically recolor neutral white/off-white cloth regions while preserving shading, trim, skin, and excluded rects."""
    img = base_img.convert("RGBA")
    arr = np.array(img, dtype=np.float32) / 255.0
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    cmax = np.maximum(np.maximum(r, g), b)
    cmin = np.minimum(np.minimum(r, g), b)
    sat = np.where(cmax > 1e-6, (cmax - cmin) / np.maximum(cmax, 1e-6), 0.0)
    lum = 0.299 * r + 0.587 * g + 0.114 * b

    lum_w = np.clip((lum - float(lum_min)) / max(float(lum_ramp), 1e-6), 0.0, 1.0)
    sat_w = np.clip((float(sat_max) - sat) / max(float(sat_ramp), 1e-6), 0.0, 1.0)
    mask = lum_w * sat_w

    if exclude_rects:
        h, w = arr.shape[:2]
        yy, xx = np.mgrid[0:h, 0:w]
        u = xx / float(w)
        v = yy / float(h)
        for rect in exclude_rects:
            u0, v0, u1, v1 = [float(x) for x in rect]
            mask[(u >= u0) & (u <= u1) & (v >= v0) & (v <= v1)] = 0.0

    tr = np.array(target_rgb, dtype=np.float32) / 255.0
    norm_l = np.clip(lum / 0.82, 0.0, 1.15) * float(brightness_boost)
    recol = np.clip(norm_l[:, :, None] * tr[None, None, :], 0.0, 1.0)
    m3 = mask[:, :, None]
    out = arr.copy()
    out[:, :, :3] = arr[:, :, :3] * (1.0 - m3) + recol * m3
    return Image.fromarray((np.clip(out, 0.0, 1.0) * 255.0).astype(np.uint8), "RGBA")


def write_single_texture_pkg(pil_img: Image.Image, tex_base_name: str, out_pkg_path: pathlib.Path) -> None:
    """Convenience helper: convert a PIL image (resized to 512x512 BC7) into a single-entry .pkg."""
    xnb = build_xnbw_bc7(pil_img, size=512, mip_count=6)
    # Note: 3D model textures in Hades II always use backslash inside the .pkg path: GR2\<TexName>
    # even though the .gr2 GrannyTexture.FromFileName stores forward slash: GR2/<TexName>.png
    pkg_asset_path = f"GR2\\{tex_base_name}"
    write_pkg(out_pkg_path, [(pkg_asset_path, xnb)])


def merge_single_texture_into_pkg(pil_img: Image.Image, tex_base_name: str, target_pkg_path: pathlib.Path) -> None:
    """Encode pil_img as 512x512 BC7 6-mip XNBw and upsert GR2\\<tex_base_name> into target_pkg_path."""
    xnb = build_xnbw_bc7(pil_img, size=512, mip_count=6)
    pkg_asset_path = f"GR2\\{tex_base_name}"
    merged = dict(read_pkg_entries(target_pkg_path)) if target_pkg_path.exists() else {}
    merged[pkg_asset_path] = xnb
    write_pkg(target_pkg_path, list(merged.items()))


def main() -> None:
    p = argparse.ArgumentParser(description="Convert 512x512 PNG textures to Hades II .pkg or inspect/merge .pkgs.")
    p.add_argument("png", nargs="?", help="Input PNG image (resized to 512x512 if needed)")
    p.add_argument("--asset-name", help="Texture asset base name inside GR2\\<Name> (defaults to PNG stem)")
    p.add_argument("--out", help="Output .pkg path (defaults to <asset-name>.pkg)")
    p.add_argument("--list", metavar="PKG", help="List all entries inside an existing .pkg file")
    p.add_argument(
        "--merge",
        nargs="+",
        metavar=("TARGET_PKG", "SRC_PKG"),
        help="Inject/overwrite entries from SRC_PKG... into TARGET_PKG",
    )
    args = p.parse_args()

    if args.list:
        pkg_p = pathlib.Path(args.list)
        entries = read_pkg_entries(pkg_p)
        print(f"{pkg_p.name}: {len(entries)} entries")
        for ap, payload in entries:
            magic = payload[:4].decode("ascii", "replace")
            if magic == "XNBw" and len(payload) >= 30:
                fmt, w, h, mips, nbytes = struct.unpack_from("<5I", payload, 10)
                print(f"  {ap} -> XNBw {w}x{h}, mips={mips}, fmt={fmt}, payload={nbytes} B")
            else:
                print(f"  {ap} -> {len(payload)} B (magic={magic!r})")
        return

    if args.merge:
        target = pathlib.Path(args.merge[0])
        sources = [pathlib.Path(s) for s in args.merge[1:]]
        if not sources:
            p.error("--merge requires at least one source .pkg after TARGET_PKG")
        merged = dict(read_pkg_entries(target)) if target.exists() else {}
        for sp in sources:
            for ap, payload in read_pkg_entries(sp):
                merged[ap] = payload
        write_pkg(target, list(merged.items()))
        print(f"Merged {len(sources)} packages into {target} ({len(merged)} total entries).")
        return

    if not args.png:
        p.error("Provide a PNG path, or use --list / --merge.")

    png_path = pathlib.Path(args.png)
    asset_name = args.asset_name or png_path.stem
    out_path = pathlib.Path(args.out) if args.out else png_path.with_name(f"{asset_name}.pkg")

    img = Image.open(png_path)
    write_single_texture_pkg(img, asset_name, out_path)
    print(f"Created {out_path} ({out_path.stat().st_size} bytes) with GR2\\{asset_name} (512x512 BC7, 6 mips)")


if __name__ == "__main__":
    main()
