"""Build a playable Hades II map (.map_text, SGB1 v12 .thing_bin, terrain/prop .pkg via deppth2)
from an extracted SWORN arena, keeping recipes/SJSON/Lua in the clean mod repo and depositing
built SWORN binaries into the Active runtime folder.
"""
import argparse
import json
import math
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

import extract_sworn_map as extractor
import resolve_map_objects as resolver
import sgb1_codec as sgb1

DEFAULT_SWORN_DIR = Path(r"C:\Program Files (x86)\Steam\steamapps\common\SWORN")
DEFAULT_HADES_CONTENT = Path(r"C:\Program Files (x86)\Steam\steamapps\common\Hades II\Content")

# Base Hades II organizes all maps & Tilesets per biome (BiomeF.pkg -> F_*, Tilesets\Erebus\...).
# Mirror that exact convention here: Biome R (Wirral) -> JarlUlsfark-SWORNConstructs_BiomeWirralForest, Tilesets\Wirral\.
BIOME_PKG_MAP: dict[str, tuple[str, str]] = {
    "R": ("JarlUlsfark-SWORNConstructs_BiomeWirralForest", "Wirral"),
}


def get_biome_pkg_info(biome: str) -> tuple[str, str]:
    b = (biome or "R").upper()
    return BIOME_PKG_MAP.get(b, (f"JarlUlsfark-SWORNConstructs_Biome{b}", b))


def make_projector(cx: float, cz: float, scale: float = 110.0, yaw_deg: float = 45.0, x0: float = 6500.0, y0: float = 8800.0):
    """Exact orientation-preserving (UN-MIRRORED) Unity (wx, wz) -> Hades II 2:1 Iso (hx, hy) projection.

    Matches SWORN's Unity Left-Handed camera (cameraAngle = 135 deg):
      - Forward (-Z, spawn -> exits) maps to NE (+hx, -hy)
      - Left    (+X, Bell Area / tall NW wall / Root Banner) maps to NW (-hx, -hy)
      - Right   (-X, open SE river / SE waterfall / SE parapet) maps to SE (+hx, +hy)
    """
    th = math.radians(yaw_deg)
    ct, st = math.cos(th), math.sin(th)

    def proj(x: float, z: float) -> tuple[float, float]:
        xr, zr = x - cx, z - cz
        u = -xr * st - zr * ct
        v = -xr * ct + zr * st
        return (x0 + scale * u, y0 + 0.5 * scale * v)

    return proj


def _point_in_poly_2d(px: float, py: float, poly: list[tuple[float, float]]) -> bool:
    inside = False
    n = len(poly)
    j = n - 1
    for i in range(n):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if ((yi > py) != (yj > py)) and (px < (xj - xi) * (py - yi) / ((yj - yi) + 1e-12) + xi):
            inside = not inside
        j = i
    return inside


def _point_in_any_poly(px: float, py: float, polys: list[list[tuple[float, float]]]) -> bool:
    return any(_point_in_poly_2d(px, py, poly) for poly in polys)


def _dist_to_segment(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
    dx, dy = bx - ax, by - ay
    l2 = dx * dx + dy * dy
    if l2 < 1e-9:
        return math.hypot(px - ax, py - ay)
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / l2))
    return math.hypot(px - (ax + t * dx), py - (ay + t * dy))


def _closest_point_on_segment(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> tuple[float, float]:
    dx, dy = bx - ax, by - ay
    l2 = dx * dx + dy * dy
    if l2 < 1e-9:
        return (ax, ay)
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / l2))
    return (ax + t * dx, ay + t * dy)


def _clamp_point_inside_navmesh(
    pt: tuple[float, float],
    polys: list[list[tuple[float, float]]],
    edges: list[tuple[tuple[float, float], tuple[float, float]]],
    min_clearance: float = 95.0,
) -> tuple[float, float]:
    """Ensure a point lies inside the walkable NavMesh with comfortable clearance from boundary edges.

    Picks the NEAREST valid interior point (preserving alcove/exit-ledge fidelity instead of pulling
    blindly toward the global centroid across concave boundaries).
    """
    px, py = pt
    all_v = [v for poly in polys for v in poly]
    if not all_v:
        return pt
    cx = sum(v[0] for v in all_v) / len(all_v)
    cy = sum(v[1] for v in all_v) / len(all_v)

    def edge_dist(x, y):
        return min((_dist_to_segment(x, y, a[0], a[1], b[0], b[1]) for a, b in edges), default=999.0)

    if _point_in_any_poly(px, py, polys) and edge_dist(px, py) >= min_clearance:
        return (px, py)

    candidates: list[tuple[float, float]] = []

    # 1. Nearest points on boundary edges nudged inward along the interior normal
    for a, b in edges:
        dx, dy = b[0] - a[0], b[1] - a[1]
        elen = math.hypot(dx, dy)
        if elen < 1e-6:
            continue
        qx, qy = _closest_point_on_segment(px, py, a[0], a[1], b[0], b[1])
        n1 = (-dy / elen, dx / elen)
        n2 = (dy / elen, -dx / elen)
        for nx, ny in (n1, n2):
            for offset in (min_clearance + 4.0, min_clearance + 22.0, min_clearance + 45.0):
                candidates.append((qx + nx * offset, qy + ny * offset))

    # 2. Interior samples inside every NavMesh polygon (centroids + inward-nudged vertices/midpoints)
    for poly in polys:
        n = len(poly)
        if n == 0:
            continue
        pcx = sum(v[0] for v in poly) / n
        pcy = sum(v[1] for v in poly) / n
        candidates.append((pcx, pcy))
        for i in range(n):
            vx, vy = poly[i]
            mx = 0.5 * (vx + poly[(i + 1) % n][0])
            my = 0.5 * (vy + poly[(i + 1) % n][1])
            for t in (0.20, 0.40, 0.65):
                candidates.append((vx + (pcx - vx) * t, vy + (pcy - vy) * t))
                candidates.append((mx + (pcx - mx) * t, my + (pcy - my) * t))

    best_valid = None
    best_dist = 1e18
    for tx, ty in candidates:
        d_orig = math.hypot(tx - px, ty - py)
        if d_orig >= best_dist:
            continue
        if _point_in_any_poly(tx, ty, polys) and edge_dist(tx, ty) >= min_clearance:
            best_dist = d_orig
            best_valid = (tx, ty)

    if best_valid is not None:
        return best_valid

    # Fallback: pick deepest polygon centroid closest to original point
    best = (cx, cy)
    best_score = -1e9
    for poly in polys:
        pcx = sum(v[0] for v in poly) / len(poly)
        pcy = sum(v[1] for v in poly) / len(poly)
        d_edge = edge_dist(pcx, pcy)
        d_orig = math.hypot(pcx - px, pcy - py)
        score = min(d_edge, min_clearance) * 5.0 - d_orig
        if score > best_score:
            best_score = score
            best = (pcx, pcy)
    return best


def _world_to_uv(wx: float, wz: float, gs_x: float, gs_z: float, go_x: float, go_z: float) -> tuple[float, float]:
    """Exact SWORN Unity Level Manager world (wx, wz) -> PIL image normalized (u, v_top) mapping.

    Handles both positive m_groundScale (e.g. Kingswood - Intro: +0.015625) and negative m_groundScale
    (e.g. Kingswood - Gawain Arena Final: -0.015625) using Unity repeat-wrapped shader UV semantics.
    """
    u = (wx + go_x) * gs_x
    if gs_x < 0.0:
        u += 1.0
    v_unity = (wz + go_z) * gs_z
    if gs_z < 0.0:
        v_unity += 1.0
    return u, 1.0 - v_unity


def _detect_sworn_water_mask(ga_rgba: np.ndarray, is_red_clean: np.ndarray, is_grey: np.ndarray) -> np.ndarray:
    """Detect BOTH Kingswood blue rivers (R<22, B>G+14, B>44) and Gawain teal waterfalls (R<35, B>R+28, G>R+22, B>50)
    while leaving dark charcoal cliff rock (B-R < 10) 100% untouched.
    """
    r, g, b = ga_rgba[:, :, 0], ga_rgba[:, :, 1], ga_rgba[:, :, 2]
    blue_river = (r < 22) & (b > 44) & (b > g + 14)
    teal_fall = (r < 35) & (b > 50) & (b > r + 28) & (g > r + 22)
    return (~is_red_clean) & (~is_grey) & (blue_river | teal_fall)


def build_isometric_terrain_tiles(
    extracted: dict,
    proj,
    staging_dir: Path,
    room_name: str,
    pkg_name: str,
    cx: float,
    cz: float,
    scale: float = 110.0,
    yaw_deg: float = 45.0,
    x0: float = 6500.0,
    y0: float = 8800.0,
    tile_size: int = 512,
    tile_overlap: int = 6,
    world_px_per_unit: float = 0.45,
    sworn_dir: Path | None = None,
    tileset_name: str = "Wirral",
) -> tuple[list[dict], list[str], list[str], Path | None]:
    """Composite SWORN GroundTexture (walkable cobblestones/moss) into GroundTexture_Add's pure-red
    chroma-key cutout (cliffs/water/waterfalls/stone walls/bridges), warp with exact Level Manager
    affine matrix to align 0.0px with DNAV NavMesh, and slice into overlap-sealed 2:1 iso tiles.

    Returns (terrain_things, obs_sjson_blocks, anim_sjson_blocks, preview_iso_path).
    """
    tex_info = extracted.get("textures", {})
    gt_rec = tex_info.get("ground_texture")
    if not gt_rec or not Path(gt_rec["path"]).exists():
        return [], [], [], None

    # Work at 2048x2048 for crisp detail + fast pure-PIL affine transform
    S_SRC = 2048
    gt_raw = np.array(Image.open(gt_rec["path"]).convert("RGBA").resize((S_SRC, S_SRC), Image.LANCZOS), dtype=np.float32)

    # Match SWORN_map_in_SWORN.mp4 rich cool dark teal-slate cobblestones & deep emerald moss
    is_white_bg_shop = ("shop" in extracted.get("map_name", "").lower()) or (room_name in ("R_Shop_01", "R_PreBoss_01"))
    is_postboss_rest = (room_name == "R_PostBoss_01") or ("rest" in extracted.get("map_name", "").lower())
    if is_white_bg_shop:
        # Deep moody gothic blue-slate cobblestones matching SWORN's Shop & Pre-Boss Shop!
        gt_lit = np.clip(((gt_raw[:, :, :3] / 255.0) ** 0.74) * 255.0 * np.array([0.68, 0.78, 0.92], dtype=np.float32), 0, 255)
    elif is_postboss_rest:
        # Wirral Rest moody moonlit twilight palette (cool forest teal-slate instead of bright daytime olive!)
        gt_lit = np.clip(((gt_raw[:, :, :3] / 255.0) ** 0.78) * 255.0 * np.array([0.62, 0.74, 0.88], dtype=np.float32), 0, 255)
    else:
        gt_lit = np.clip(((gt_raw[:, :, :3] / 255.0) ** 0.64) * 255.0 * np.array([0.96, 1.08, 1.16], dtype=np.float32), 0, 255)

    add_rec = tex_info.get("ground_texture_add")
    if is_white_bg_shop:
        # Kingswood - Shop has a dark gothic cobblestone balcony with an exact red stone-floor mask in GroundTexture_Add
        # and a SWORN Shop - Water Plane river bay wrapping directly behind the NW/N pedestal edge!
        lm_s = extracted.get("level_manager") or {}
        gs_s = lm_s.get("ground_scale") or [-0.015625, -0.015625, -0.015625]
        go_s = lm_s.get("ground_offset") or [27.5, 0.0, 44.5]
        gsx_s, gsz_s = float(gs_s[0]), float(gs_s[2])
        gox_s, goz_s = float(go_s[0]), float(go_s[2])
        uu_g = (np.arange(S_SRC, dtype=np.float32)[None, :] + 0.5) / S_SRC
        vv_g = (np.arange(S_SRC, dtype=np.float32)[:, None] + 0.5) / S_SRC
        u_raw = uu_g - (1.0 if gsx_s < 0.0 else 0.0)
        v_raw = (1.0 - vv_g) - (1.0 if gsz_s < 0.0 else 0.0)
        wx_grid = u_raw / gsx_s - gox_s
        wz_grid = v_raw / gsz_s - goz_s

        # 1. Build crisp stone balcony mask from GroundTexture_Add's pure-red floor + fill the SW lift platform square!
        lift_box = (wx_grid >= 3.2) & (wx_grid <= 12.8) & (wz_grid >= -4.2) & (wz_grid <= 3.6)
        if add_rec and Path(add_rec["path"]).exists():
            ga_sh = np.array(Image.open(add_rec["path"]).convert("RGBA").resize((S_SRC, S_SRC), Image.LANCZOS), dtype=np.float32)
            is_red_sh = (ga_sh[:, :, 0] > 160) & (ga_sh[:, :, 1] < 80) & (ga_sh[:, :, 2] < 80)
            floor_mask = is_red_sh | lift_box
        else:
            floor_mask = ((gt_raw[:, :, 3] > 32) & (gt_raw[:, :, :3].mean(axis=2) < 160.0)) | lift_box

        # Lift dark flagstones cleanly so north exit area & SW lift platform stay crisp & moody like R_Shop_SWORN
        gt_shop_lit = gt_lit.copy()
        # Give any transparent/black pixels inside the SW lift platform rich dark gothic slate flagstones
        lift_empty = lift_box & ((gt_raw[:, :, 3] < 128) | (gt_raw[:, :, :3].mean(axis=2) < 8.0))
        if np.any(lift_empty):
            plank_pat = (np.sin(wx_grid * 5.0) * 0.5 + 0.5) * 8.0 + (np.sin(wz_grid * 5.0) * 0.5 + 0.5) * 5.0
            gt_shop_lit[lift_empty, 0] = 28.0 + plank_pat[lift_empty]
            gt_shop_lit[lift_empty, 1] = 36.0 + plank_pat[lift_empty]
            gt_shop_lit[lift_empty, 2] = 48.0 + plank_pat[lift_empty]
        # Bake soft warm orange brazier & wall-torch firelight pools onto the dark gothic stone balcony!
        warm_sh = np.zeros((S_SRC, S_SRC), dtype=np.float32)
        for lx_s, lz_s, rad_s, amp_s in [
            ( 2.22,  -4.00, 4.4, 0.85),
            (-5.48,  -9.39, 4.0, 0.75),
            (13.49,  -2.62, 4.2, 0.80),
            ( 5.18, -21.29, 3.6, 0.60),
            (-5.48, -21.30, 3.6, 0.60),
        ]:
            d_l = np.hypot(wx_grid - lx_s, wz_grid - lz_s)
            warm_sh = np.maximum(warm_sh, (np.clip(1.0 - d_l / rad_s, 0.0, 1.0) ** 1.8) * amp_s)
        gt_shop_lit[:, :, 0] = np.clip(gt_shop_lit[:, :, 0] + warm_sh * 58.0, 0, 255)
        gt_shop_lit[:, :, 1] = np.clip(gt_shop_lit[:, :, 1] + warm_sh * 28.0, 0, 255)
        gt_shop_lit[:, :, 2] = np.clip(gt_shop_lit[:, :, 2] + warm_sh * 6.0, 0, 255)
        comp = np.zeros((S_SRC, S_SRC, 4), dtype=np.uint8)
        comp[:, :, :3] = gt_shop_lit.astype(np.uint8)
        land_alpha = np.array(
            Image.fromarray((floor_mask * 255).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(radius=2.5)),
            dtype=np.float32,
        )

        # 2. Paint SWORN's exact Shop - Water Plane glowing cerulean-cobalt river canal STRICTLY between
        #    the stone balcony edge and the far canyon cliff wall (so zero walls float in open water!),
        #    framed outside the far bank by dark slate basalt rock fading into chasm void!
        bay_w = ((wx_grid >= 12.2) & (wx_grid <= 16.65) & (wz_grid >= -22.35) & (wz_grid <= -5.5)) | (
            (wx_grid >= 5.65) & (wx_grid <= 16.65) & (wz_grid >= -22.35) & (wz_grid <= -19.2)
        )
        far_bank = (
            ((wx_grid >= 16.45) & (wx_grid <= 18.6) & (wz_grid >= -24.2) & (wz_grid <= -5.5))
            | ((wx_grid >= 5.2) & (wx_grid <= 18.6) & (wz_grid >= -24.2) & (wz_grid <= -22.15))
        ) & (~floor_mask) & (~bay_w)
        water_only = bay_w & (~floor_mask)
        if np.any(water_only):
            c_tex = None
            sworn_root = sworn_dir if sworn_dir is not None else DEFAULT_SWORN_DIR
            sworn_vfx_b = sworn_root / "SWORN_Data" / "StreamingAssets" / "aa" / "StandaloneWindows64" / "base_misc_vfx_texture_assets_all.bundle"
            if sworn_vfx_b.exists():
                try:
                    import UnityPy as _up
                    _ev = _up.load(str(sworn_vfx_b))
                    _, _o2 = resolver._find_exact_asset(_ev, "Texture2D", "NoiseCaustic02")
                    if _o2 is not None:
                        c_tex = np.array(_o2.read().image.convert("L").resize((256, 256), Image.LANCZOS), dtype=np.float32) / 255.0
                except Exception:
                    c_tex = None
            if c_tex is None:
                yy_c, xx_c = np.mgrid[0:256, 0:256] / 256.0
                c_tex = 0.5 + 0.5 * np.sin(xx_c * 8.0 * math.pi) * np.cos(yy_c * 8.0 * math.pi)
            tx_i = (np.floor((wx_grid * 0.14) % 1.0 * 255.0)).astype(np.int32)
            tz_i = (np.floor((wz_grid * 0.14) % 1.0 * 255.0)).astype(np.int32)
            tx_i2 = (np.floor(((wx_grid + wz_grid * 0.45) * 0.24) % 1.0 * 255.0)).astype(np.int32)
            tz_i2 = (np.floor(((wz_grid - wx_grid * 0.45) * 0.24) % 1.0 * 255.0)).astype(np.int32)
            caust = np.clip((c_tex[tz_i, tx_i] * 0.62 + c_tex[tz_i2, tx_i2] * 0.58 - 0.42) * 2.35, 0.0, 1.0)
            # Crisp foamy white-cyan shoreline hugging BOTH the stone balcony edge AND far bank rim!
            land_dil = np.array(Image.fromarray((floor_mask * 255).astype(np.uint8), mode="L").filter(ImageFilter.MaxFilter(25))) > 127
            bank_dil = np.array(Image.fromarray((far_bank * 255).astype(np.uint8), mode="L").filter(ImageFilter.MaxFilter(19))) > 127
            shore_foam = water_only & (land_dil | bank_dil)
            # Soft turquoise waterfall plunge glow on the far NW edge (15.5, -7.2)
            wf_dist = np.hypot(wx_grid - 15.5, wz_grid + 7.2)
            wf_glow = np.clip(1.0 - wf_dist / 3.8, 0.0, 1.0) ** 1.6
            w_alpha = np.array(
                Image.fromarray((bay_w * 255).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(radius=10.0)),
                dtype=np.float32,
            )
            b_alpha = np.array(
                Image.fromarray((far_bank * 255).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(radius=14.0)),
                dtype=np.float32,
            )
            w_r = np.clip(18.0 + 58.0 * caust + np.where(shore_foam, 90.0, 0.0) + 35.0 * wf_glow, 0, 255)
            w_g = np.clip(78.0 + 96.0 * caust + np.where(shore_foam, 95.0, 0.0) + 105.0 * wf_glow, 0, 255)
            w_b = np.clip(178.0 + 62.0 * caust + np.where(shore_foam, 62.0, 0.0) + 52.0 * wf_glow, 0, 255)
            # Dark gothic slate cliff rock along the far bank edge (holds far railings/archwork solidly on stone!)
            rock_pat = (c_tex[tz_i, tx_i] * 14.0)
            bk_r = np.clip(20.0 + rock_pat, 0, 255)
            bk_g = np.clip(27.0 + rock_pat * 1.1, 0, 255)
            bk_b = np.clip(36.0 + rock_pat * 1.25, 0, 255)
            land_w = np.clip(land_alpha / 255.0, 0.0, 1.0)
            bank_w = np.clip(b_alpha / 255.0, 0.0, 1.0) * (1.0 - land_w)
            wat_w = np.clip(1.0 - land_w - bank_w, 0.0, 1.0)
            comp[:, :, 0] = np.clip(gt_shop_lit[:, :, 0] * land_w + bk_r * bank_w + w_r * wat_w, 0, 255).astype(np.uint8)
            comp[:, :, 1] = np.clip(gt_shop_lit[:, :, 1] * land_w + bk_g * bank_w + w_g * wat_w, 0, 255).astype(np.uint8)
            comp[:, :, 2] = np.clip(gt_shop_lit[:, :, 2] * land_w + bk_b * bank_w + w_b * wat_w, 0, 255).astype(np.uint8)
            comp[:, :, 3] = np.clip(np.maximum(np.maximum(land_alpha, w_alpha * 0.96), b_alpha * 0.94), 0, 255).astype(np.uint8)
        else:
            comp[:, :, 3] = land_alpha.astype(np.uint8)
        src_im = Image.fromarray(comp, mode="RGBA")
    elif add_rec and Path(add_rec["path"]).exists():
        ga_raw = np.array(Image.open(add_rec["path"]).convert("RGBA").resize((S_SRC, S_SRC), Image.LANCZOS), dtype=np.float32)
        # SWORN's GroundTexture_Add uses pure red (255,0,0) as walkable-floor chroma-key cutout
        # and neutral grey (128,128,128) as exterior void!
        is_red = (ga_raw[:, :, 0] > 160) & (ga_raw[:, :, 1] < 80) & (ga_raw[:, :, 2] < 80) & ((ga_raw[:, :, 0] - ga_raw[:, :, 1]) > 100)
        is_grey = (np.abs(ga_raw[:, :, 0] - 128) < 12) & (np.abs(ga_raw[:, :, 1] - 128) < 12) & (np.abs(ga_raw[:, :, 2] - 128) < 12)
        # Dilate red cutout slightly (3px) to eliminate any BC7 compression red-edge fringe!
        red_mask = Image.fromarray((is_red * 255).astype(np.uint8), mode="L").filter(ImageFilter.MaxFilter(7))
        is_red_clean = np.array(red_mask) > 127

        if is_postboss_rest:
            ga_lit = np.clip(((ga_raw[:, :, :3] / 255.0) ** 0.80) * 255.0 * np.array([0.64, 0.74, 0.88], dtype=np.float32), 0, 255)
        else:
            ga_lit = np.clip(((ga_raw[:, :, :3] / 255.0) ** 0.72) * 255.0 * np.array([0.92, 1.02, 1.08], dtype=np.float32), 0, 255)

        # Boost blue river water cleanly (R_Intro_01) while keeping Gawain's teal waterfalls lush, deep, painterly emerald-teal!
        r_g, g_g, b_g = ga_raw[:, :, 0], ga_raw[:, :, 1], ga_raw[:, :, 2]
        is_blue_river = (~is_red_clean) & (~is_grey) & (r_g < 22) & (b_g > 44) & (b_g > g_g + 14)
        is_teal_fall = (~is_red_clean) & (~is_grey) & (~is_blue_river) & (r_g < 35) & (b_g > 50) & (b_g > r_g + 28) & (g_g > r_g + 22)
        if np.any(is_blue_river):
            w_rgb = ga_lit[is_blue_river]
            if is_postboss_rest:
                w_rgb[:, 0] = np.clip(w_rgb[:, 0] * 0.70 + 10.0, 0, 255)
                w_rgb[:, 1] = np.clip(w_rgb[:, 1] * 1.18 + 30.0, 0, 255)
                w_rgb[:, 2] = np.clip(w_rgb[:, 2] * 1.52 + 78.0, 0, 255)
            else:
                w_rgb[:, 0] = np.clip(w_rgb[:, 0] * 0.75 + 14.0, 0, 255)
                w_rgb[:, 1] = np.clip(w_rgb[:, 1] * 1.28 + 38.0, 0, 255)
                w_rgb[:, 2] = np.clip(w_rgb[:, 2] * 1.50 + 76.0, 0, 255)
            ga_lit[is_blue_river] = w_rgb
            w_u8 = Image.fromarray((is_blue_river * 255).astype(np.uint8), mode="L")
            w_eroded = np.array(w_u8.filter(ImageFilter.MinFilter(5))) > 127
            foam_ring = is_blue_river & (~w_eroded)
            ga_lit[foam_ring, 0] = np.clip(ga_lit[foam_ring, 0] * 0.45 + (85.0 if is_postboss_rest else 115.0), 0, 255)
            ga_lit[foam_ring, 1] = np.clip(ga_lit[foam_ring, 1] * 0.45 + (150.0 if is_postboss_rest else 190.0), 0, 255)
            ga_lit[foam_ring, 2] = np.clip(ga_lit[foam_ring, 2] * 0.45 + (205.0 if is_postboss_rest else 235.0), 0, 255)
        if np.any(is_teal_fall):
            t_rgb = ga_lit[is_teal_fall]
            t_rgb[:, 0] = np.clip(t_rgb[:, 0] * 0.78, 0, 255)
            t_rgb[:, 1] = np.clip(t_rgb[:, 1] * 1.06 + 8.0, 0, 255)
            t_rgb[:, 2] = np.clip(t_rgb[:, 2] * 1.14 + 14.0, 0, 255)
            ga_lit[is_teal_fall] = t_rgb

        comp_f = np.where(is_red_clean[:, :, None], gt_lit, ga_lit).astype(np.float32)
        if is_postboss_rest:
            # Bake SWORN Wirral Rest warm campfire/torch light pools & cool fountain moonlight glow into terrain!
            lm_r = extracted.get("level_manager") or {}
            gs_r = lm_r.get("ground_scale")
            go_r = lm_r.get("ground_offset")
            if gs_r and go_r and abs(float(gs_r[0])) > 1e-6 and abs(float(gs_r[2])) > 1e-6:
                gsx_r, gsz_r = float(gs_r[0]), float(gs_r[2])
                gox_r, goz_r = float(go_r[0]), float(go_r[2])
                uu_r = (np.arange(S_SRC, dtype=np.float32)[None, :] + 0.5) / S_SRC
                vv_r = (np.arange(S_SRC, dtype=np.float32)[:, None] + 0.5) / S_SRC
                ur_r = uu_r - (1.0 if gsx_r < 0.0 else 0.0)
                vr_r = (1.0 - vv_r) - (1.0 if gsz_r < 0.0 else 0.0)
                wx_r = ur_r / gsx_r - gox_r
                wz_r = vr_r / gsz_r - goz_r
                # Warm golden-amber campfire pool around (13.55, -10.10)
                d_cf = np.hypot(wx_r - 13.55, wz_r + 10.10)
                g_cf = np.clip(1.0 - d_cf / 5.4, 0.0, 1.0) ** 1.75
                # Warm torch pool around wall torch (3.35, -14.25)
                d_wt = np.hypot(wx_r - 3.35, wz_r + 14.25)
                g_wt = np.clip(1.0 - d_wt / 3.8, 0.0, 1.0) ** 1.85
                # Cool sapphire-cyan moonlight glow around Fountain (10.35, -20.25)
                d_fn = np.hypot(wx_r - 10.35, wz_r + 20.25)
                g_fn = np.clip(1.0 - d_fn / 4.6, 0.0, 1.0) ** 1.75
                warm = np.clip(g_cf * 0.92 + g_wt * 0.55, 0.0, 1.0)
                comp_f[:, :, 0] = np.clip(comp_f[:, :, 0] + warm * 64.0 + g_fn * 10.0, 0, 255)
                comp_f[:, :, 1] = np.clip(comp_f[:, :, 1] + warm * 38.0 + g_fn * 32.0, 0, 255)
                comp_f[:, :, 2] = np.clip(comp_f[:, :, 2] + warm * 8.0 + g_fn * 50.0, 0, 255)

        comp = np.zeros((S_SRC, S_SRC, 4), dtype=np.uint8)
        comp[:, :, :3] = comp_f.astype(np.uint8)
        # Soft-feather outer cliff edge into Hades II backdrop
        land_alpha = Image.fromarray(((~is_grey) * 255).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(radius=3.5))
        comp[:, :, 3] = np.array(land_alpha)
        src_im = Image.fromarray(comp, mode="RGBA")
    else:
        comp = np.zeros((S_SRC, S_SRC, 4), dtype=np.uint8)
        comp[:, :, :3] = gt_lit.astype(np.uint8)
        comp[:, :, 3] = 255
        src_im = Image.fromarray(comp, mode="RGBA")

    # Exact Level Manager world-to-UV mapping (supports both positive and negative m_groundScale!)
    lm = extracted.get("level_manager") or {}
    gs = lm.get("ground_scale")
    go = lm.get("ground_offset")
    if gs and go and abs(gs[0]) > 1e-6 and abs(gs[2]) > 1e-6:
        gs_x, gs_z = float(gs[0]), float(gs[2])
        go_x, go_z = float(go[0]), float(go[2])
        wx_min, wx_max = -go_x, -go_x + 1.0 / abs(gs_x)
        wz_min, wz_max = -go_z, -go_z + 1.0 / abs(gs_z)
    else:
        wmin = extracted["walkable_xz_bounds"]["min"]
        wmax = extracted["walkable_xz_bounds"]["max"]
        span_m = max(wmax[0] - wmin[0], wmax[1] - wmin[1]) * 1.65
        wx_min, wx_max = cx - span_m * 0.5, cx + span_m * 0.5
        wz_min, wz_max = cz - span_m * 0.5, cz + span_m * 0.5
        gs_x = 1.0 / (wx_max - wx_min)
        gs_z = 1.0 / (wz_max - wz_min)
        go_x = -wx_min
        go_z = -wz_min

    # Project the 4 world corners of the ground texture to find exact Hades II bounding box
    corners = [proj(wx_min, wz_min), proj(wx_max, wz_min), proj(wx_max, wz_max), proj(wx_min, wz_max)]
    hx_min = min(p[0] for p in corners)
    hx_max = max(p[0] for p in corners)
    hy_min = min(p[1] for p in corners)
    hy_max = max(p[1] for p in corners)
    world_w = hx_max - hx_min
    world_h = hy_max - hy_min

    world_scale = 1.0 / world_px_per_unit  # Hades II units per output pixel
    iso_w = max(512, int(math.ceil(world_w * world_px_per_unit)))
    iso_h = max(256, int(math.ceil(world_h * world_px_per_unit)))

    # Build EXACT inverse affine matrix: output pixel (ox, oy) -> Hades (hx, hy) -> World (wx, wz) -> Source (px, py)
    th = math.radians(yaw_deg)
    ct, st = math.cos(th), math.sin(th)

    def out_px_to_src_px(ox: float, oy: float) -> tuple[float, float]:
        hx = hx_min + ox * world_scale
        hy = hy_min + oy * world_scale
        u_iso = (hx - x0) / scale
        v_iso = (hy - y0) / (0.5 * scale)
        wx = cx - u_iso * st - v_iso * ct
        wz = cz - u_iso * ct + v_iso * st
        u, v_pil = _world_to_uv(wx, wz, gs_x, gs_z, go_x, go_z)
        return u * S_SRC, v_pil * S_SRC

    p00 = out_px_to_src_px(0.0, 0.0)
    p10 = out_px_to_src_px(1.0, 0.0)
    p01 = out_px_to_src_px(0.0, 1.0)
    affine_coeffs = (
        p10[0] - p00[0], p01[0] - p00[0], p00[0],
        p10[1] - p00[1], p01[1] - p00[1], p00[1],
    )
    gt_iso = src_im.transform((iso_w, iso_h), Image.AFFINE, affine_coeffs, resample=Image.BICUBIC)
    preview_iso_path = staging_dir.parent / f"preview_iso_{room_name}.png"
    gt_iso.save(preview_iso_path)

    terrain_dir = staging_dir / "Tilesets" / tileset_name / "Terrain" / room_name
    terrain_dir.mkdir(parents=True, exist_ok=True)

    # Overlap adjacent tiles by tile_overlap px so BC7 bilinear filtering NEVER produces black grid seams!
    step = tile_size - tile_overlap
    cols = max(1, math.ceil((iso_w - tile_overlap) / step))
    rows = max(1, math.ceil((iso_h - tile_overlap) / step))

    terrain_things = []
    obs_blocks = []
    anim_blocks = []
    next_id = 910000

    for r in range(rows):
        for c in range(cols):
            x0_px = c * step
            y0_px = r * step
            x1_px = min(iso_w, x0_px + tile_size)
            y1_px = min(iso_h, y0_px + tile_size)
            if x1_px - x0_px < 16 or y1_px - y0_px < 16:
                continue
            crop = gt_iso.crop((x0_px, y0_px, x1_px, y1_px))
            arr = np.array(crop)
            if arr[:, :, 3].max() < 16:
                continue  # Skip fully transparent empty tiles
            # Feather ONLY the leading (top/left) overlap edges of later-drawn tiles (SortMode="Id")
            # so GPU bilinear filtering never draws a 1px dark seam on top of the solid tile underneath!
            feather = min(10, max(0, tile_overlap - 2))
            if feather > 0:
                arr = arr.copy()
                ramp = np.linspace(0.0, 1.0, feather, dtype=np.float32)
                if c > 0 and arr.shape[1] > feather:
                    arr[:, :feather, 3] = (arr[:, :feather, 3].astype(np.float32) * ramp[None, :]).astype(np.uint8)
                if r > 0 and arr.shape[0] > feather:
                    arr[:feather, :, 3] = (arr[:feather, :, 3].astype(np.float32) * ramp[:, None]).astype(np.uint8)
                crop = Image.fromarray(arr, mode="RGBA")
            t_obs = f"SwornMap_{room_name}_Tile_{r}_{c}"
            t_anim = f"{t_obs}_Anim"
            crop.save(terrain_dir / f"Tile_{r}_{c}.png")

            mid_x_px = 0.5 * (x0_px + x1_px)
            mid_y_px = 0.5 * (y0_px + y1_px)
            wx = hx_min + mid_x_px * world_scale
            wy = hy_min + mid_y_px * world_scale

            terrain_things.append(sgb1.make_thing(
                tid=next_id,
                name=t_obs,
                x=wx,
                y=wy,
                group="Terrain_01",
                scale=world_scale,
                layer_flag=1,
            ))
            next_id += 1

            obs_blocks.append(f"""\t\t{{
\t\t\tName = "{t_obs}"
\t\t\tInheritFrom = "1_BaseTerrainTile"
\t\t\tDisplayInEditor = false
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "{t_anim}"
\t\t\t\tStopsUnits = false
\t\t\t\tStopsProjectiles = false
\t\t\t\tStopsLight = false
\t\t\t\tSortMode = "Id"
\t\t\t}}
\t\t}}""")
            anim_blocks.append(f"""\t\t{{
\t\t\tName = "{t_anim}"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Terrain\\\\{room_name}\\\\Tile_{r}_{c}"
\t\t\tType = "Constant"
\t\t\tScale = 1.0
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Id"
\t\t}}""")

    return terrain_things, obs_blocks, anim_blocks, preview_iso_path


def pack_map_pkg(staging_dir: Path, out_pkg_dir: Path, pkg_name: str, deppth2_exe: Path | None = None):
    """Pack staging_dir/SwornMaps/{Terrain,Props,Water} into <pkg_name>.pkg + .pkg_manifest via in-process deppth2
    using clean room-independent `SwornMaps\\...` subAtlas paths (no_dir_prefix=True) so shared props/water
    work seamlessly across every room without cross-loading other rooms' terrain atlases.
    """
    import os
    from deppth2 import deppth2 as d2_core
    from deppth2 import texpacking as d2_texpacking

    out_pkg_dir.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="sworn_map_deppth2_") as td:
        pack_work = Path(td)
        src_copy = pack_work / "src_in"
        shutil.copytree(staging_dir, src_copy)
        target_dir = pack_work / pkg_name
        prev_cwd = os.getcwd()
        try:
            os.chdir(pack_work)
            d2_texpacking.build_atlases_hades(str(src_copy), pkg_name, False, False, codec="BC7")
            manifest_dir = target_dir / "manifest"
            prefix_bs = f"{pkg_name}\\"
            prefix_fs = f"{pkg_name}/"
            if manifest_dir.is_dir():
                for mf in manifest_dir.glob("*.atlas.json"):
                    data = json.loads(mf.read_text(encoding="utf-8"))
                    for sub in data.get("subAtlases", []):
                        name = sub.get("name", "")
                        if name.startswith(prefix_bs):
                            sub["name"] = name[len(prefix_bs):]
                        elif name.startswith(prefix_fs):
                            sub["name"] = name[len(prefix_fs):]
                    mf.write_text(json.dumps(data, indent=4), encoding="utf-8")
            d2_core.pack(str(target_dir), f"{pkg_name}.pkg", logger=lambda s: None, codec="BC7")
        finally:
            os.chdir(prev_cwd)

        built_pkg = pack_work / f"{pkg_name}.pkg"
        built_man = pack_work / f"{pkg_name}.pkg_manifest"
        if not built_pkg.is_file() or not built_man.is_file():
            raise RuntimeError(f"deppth2 did not produce {pkg_name}.pkg and .pkg_manifest")

        pkg_out = out_pkg_dir / f"{pkg_name}.pkg"
        man_out = out_pkg_dir / f"{pkg_name}.pkg_manifest"
        shutil.copy2(built_pkg, pkg_out)
        shutil.copy2(built_man, man_out)
        print(f"[build_hades2_map] Packed {pkg_out.name} ({pkg_out.stat().st_size/1048576:.2f} MB) + {man_out.name} ({man_out.stat().st_size:,} B)")


def _append_sjson_blocks(sjson_path: Path, top_key: str, new_blocks: list[str], prefix_to_replace: str):
    """Idempotently replace all blocks matching prefix_to_replace and append new_blocks."""
    if sjson_path.exists():
        txt = sjson_path.read_text(encoding="utf-8")
        # Parse existing top-level blocks inside `[` ... `]`
        arr_open = txt.find("[")
        arr_close = txt.rfind("]")
        body = txt[arr_open + 1 : arr_close]
        kept = []
        i, n = 0, len(body)
        while i < n:
            while i < n and body[i] != "{":
                i += 1
            if i >= n:
                break
            st, depth, in_s, esc = i, 0, False, False
            while i < n:
                ch = body[i]
                if in_s:
                    if esc: esc = False
                    elif ch == "\\": esc = True
                    elif ch == '"': in_s = False
                else:
                    if ch == '"': in_s = True
                    elif ch == "{": depth += 1
                    elif ch == "}":
                        depth -= 1
                        if depth == 0:
                            blk = body[st : i + 1]
                            if prefix_to_replace not in blk:
                                kept.append("\t\t" + blk.strip())
                            i += 1
                            break
                i += 1
    else:
        kept = []
    all_blocks = kept + new_blocks
    sjson_path.parent.mkdir(parents=True, exist_ok=True)
    sjson_path.write_text(f"{{\n\t{top_key} = [\n" + "\n".join(all_blocks) + "\n\t]\n}\n", encoding="utf-8")


def build_hades2_map(
    map_name: str,
    room_name: str,
    biome: str,
    sworn_dir: Path,
    hades_content: Path,
    clean_mod_dir: Path,
    active_mod_dir: Path,
    scale: float = 110.0,
    yaw_deg: float = 45.0,
    work_dir: Path | None = None,
    runtime_only: bool = False,
    registry_path: Path | None = None,
    data_dir_override: Path | None = None,
    shared_staging_dir: Path | None = None,
    skip_props: bool = False,
    skip_pack: bool = False,
    skip_map_files: bool = False,
) -> dict:
    """Full end-to-end deterministic SWORN -> Hades II map pipeline.

    When runtime_only=True (used by SwornAssetBuilder.exe on end-user machines), skips modifying
    clean_mod_dir (registry/SJSON/Lua/conversion_manifest.json) and writes only runtime map binaries
    (.map_text, .thing_bin, and staged terrain PNGs) directly into data_dir_override (or active_mod_dir/plugins_data).
    When shared_staging_dir / skip_props / skip_pack are provided, accumulates terrain tiles into
    a unified per-biome staging tree (Tilesets\\<Biome>\\) so the biome .pkg is packed ONCE.
    """
    pkg_name, tileset_name = get_biome_pkg_info(biome)
    if registry_path is None:
        registry_path = clean_mod_dir / "builder" / "map_object_registry.json"
    sjson_tpl_dir = clean_mod_dir / "data" / "sjson_templates"
    lua_obj_path = clean_mod_dir / "src" / "Enemies" / "SwornMapObjects.lua"
    active_data_dir = data_dir_override if data_dir_override is not None else (active_mod_dir / "plugins_data")

    own_tmp = None
    if work_dir is None:
        own_tmp = tempfile.TemporaryDirectory(prefix=f"sworn_map_{room_name}_")
        work_dir = Path(own_tmp.name)
    work_dir.mkdir(parents=True, exist_ok=True)

    try:
        # Step 1: Extract SWORN map layout, NavMesh, textures, spawns, colliders, props
        ext_json = extractor.extract_sworn_map(sworn_dir, map_name, work_dir / "extracted")
        ext = json.loads(ext_json.read_text(encoding="utf-8"))

        # Step 2: Resolve objects against map_object_registry.json (reuse first, create if missing)
        if shared_staging_dir is not None:
            staging_dir = shared_staging_dir
            staging_dir.mkdir(parents=True, exist_ok=True)
        else:
            staging_dir = work_dir / "pkg_staging"
            if staging_dir.exists():
                shutil.rmtree(staging_dir, ignore_errors=True)
        if skip_props and registry_path.exists():
            reg = json.loads(registry_path.read_text(encoding="utf-8"))
        else:
            reg = resolver.resolve_and_render_objects(
                extracted_json=ext_json,
                sworn_dir=sworn_dir,
                registry_path=registry_path,
                sprite_out_dir=staging_dir / "Tilesets" / tileset_name / "Props",
                pkg_name=pkg_name,
                sjson_out_dir=None if runtime_only else sjson_tpl_dir,
                lua_out_path=None if runtime_only else lua_obj_path,
                write_registry=not runtime_only,
                tileset_name=tileset_name,
            )

        # Step 3: Build projection centered on NavMesh XZ midpoint
        wmin = ext["walkable_xz_bounds"]["min"]
        wmax = ext["walkable_xz_bounds"]["max"]
        cx, cz = 0.5 * (wmin[0] + wmax[0]), 0.5 * (wmin[1] + wmax[1])
        proj = make_projector(cx, cz, scale=scale, yaw_deg=yaw_deg, x0=6500.0, y0=8800.0)

        # Project NavMesh polygons & exterior boundary edges into Hades II 2D coordinates
        h_polys = [[proj(p[0], p[1]) for p in poly] for poly in ext["navmesh"]["polygons"]]
        h_edges = [(proj(e[0][0], e[0][1]), proj(e[1][0], e[1][1])) for e in ext["navmesh"]["boundary_edges"]]

        # Step 4: Build exact affine-aligned isometric terrain tiles (1024px + 16px alpha-feathered overlap = ZERO seams!)
        terrain_things, t_obs_blocks, t_anim_blocks, _preview_iso = build_isometric_terrain_tiles(
            ext, proj, staging_dir, room_name, pkg_name,
            cx=cx, cz=cz, scale=scale, yaw_deg=yaw_deg, x0=6500.0, y0=8800.0,
            tile_size=1024, tile_overlap=16, world_px_per_unit=0.45, sworn_dir=sworn_dir,
            tileset_name=tileset_name,
        )
        if not runtime_only:
            # Emit per-room terrain SJSON so multiple SWORN maps NEVER clobber each other's terrain tiles!
            t_obs_path = sjson_tpl_dir / "Obstacles" / f"Z_SwornConstructs_MapTerrain_{room_name}.sjson"
            t_anim_path = sjson_tpl_dir / "Animations" / f"Z_SwornConstructs_MapTerrain_{room_name}.sjson"
            t_obs_path.parent.mkdir(parents=True, exist_ok=True)
            t_anim_path.parent.mkdir(parents=True, exist_ok=True)
            t_obs_path.write_text("{\n\tObstacles = [\n" + "\n".join(t_obs_blocks) + "\n\t]\n}\n", encoding="utf-8")
            t_anim_path.write_text("{\n\tAnimations = [\n" + "\n".join(t_anim_blocks) + "\n\t]\n}\n", encoding="utf-8")

        # Step 5: Pack Terrain + Props into <pkg_name>.pkg + .pkg_manifest inside Active/plugins_data/ (unless caller packs biome once)
        if not skip_pack:
            pack_map_pkg(staging_dir, active_data_dir, pkg_name)

        # Fast path: when .map_text and .thing_bin are pre-shipped with the mod (zero SWORN assets),
        # skip regenerating map geometry/SGB1 once SWORN terrain tiles are rendered!
        if skip_map_files:
            maps_dir = active_data_dir / "Content" / "Maps"
            map_text_path = maps_dir / f"{room_name}.map_text"
            thing_bin_path = maps_dir / "bin" / f"{room_name}.thing_bin"
            if map_text_path.is_file() and thing_bin_path.is_file():
                return {
                    "room_name": room_name,
                    "map_name": map_name,
                    "pkg_name": pkg_name,
                    "map_text": str(map_text_path),
                    "thing_bin": str(thing_bin_path),
                    "total_things": 0,
                    "terrain_tiles": len(terrain_things),
                    "enemy_spawns": 0,
                }

        # Step 6: Assemble Hades II SGB1 v12 Things list!
        things = []

        # 6a. Core Gameplay Markers (clamped safely inside walkable NavMesh)
        if ext["player_spawns"]:
            ps_x = sum(p["pos"][0] for p in ext["player_spawns"]) / len(ext["player_spawns"])
            ps_z = sum(p["pos"][2] for p in ext["player_spawns"]) / len(ext["player_spawns"])
        else:
            ps_x, ps_z = cx, wmax[1] - 2.0
        hero_start = _clamp_point_inside_navmesh(proj(ps_x, ps_z), h_polys, h_edges, min_clearance=110.0)

        # HeroEnd is stepped slightly inward (NE) from HeroStart
        all_v = [v for poly in h_polys for v in poly]
        nav_cx = sum(v[0] for v in all_v) / max(len(all_v), 1)
        nav_cy = sum(v[1] for v in all_v) / max(len(all_v), 1)
        vx, vy = nav_cx - hero_start[0], nav_cy - hero_start[1]
        vlen = math.hypot(vx, vy) or 1.0
        hero_end = _clamp_point_inside_navmesh((hero_start[0] + 200.0 * vx / vlen, hero_start[1] + 200.0 * vy / vlen), h_polys, h_edges, min_clearance=110.0)

        # LootPoint (Reward drop — centered dead-on Sunstone medallion for boss arenas!)
        is_boss_arena = bool(ext.get("boss_spawns"))
        is_miniboss_arena = ("miniboss" in room_name.lower()) or any(k in map_name.lower() for k in ("questing beast", "bane of crows"))
        is_shop_room = room_name in ("R_Shop_01", "R_PreBoss_01") or "shop" in map_name.lower()
        is_preboss_shop = (room_name == "R_PreBoss_01") or ("boss shop" in map_name.lower() and "mini" not in map_name.lower())
        is_postboss_room = (room_name == "R_PostBoss_01") or ("rest" in map_name.lower())
        sunstone_prop = next((p for p in ext.get("static_props", []) if "sunstone" in p.get("sworn_key", "").lower()), None)
        if sunstone_prop is not None:
            sp_pos = sunstone_prop["pos"]
            loot_pt = _clamp_point_inside_navmesh(proj(sp_pos[0], sp_pos[2]), h_polys, h_edges, min_clearance=125.0)
        elif is_boss_arena:
            loot_pt = _clamp_point_inside_navmesh((nav_cx, nav_cy), h_polys, h_edges, min_clearance=125.0)
        elif ext["reward_points"]:
            rp = ext["reward_points"][0]["pos"]
            loot_pt = _clamp_point_inside_navmesh(proj(rp[0], rp[2]), h_polys, h_edges, min_clearance=125.0)
        else:
            loot_pt = _clamp_point_inside_navmesh((nav_cx, nav_cy), h_polys, h_edges, min_clearance=125.0)

        # Exit Doors (support 1, 2, or more SWORN Exit portals nestled cleanly inside NE wall alcoves!)
        exit_pts: list[tuple[float, float]] = []
        exit_keys: list[str] = []
        raw_exits = sorted(ext.get("exit_portals") or [], key=lambda e: -e["pos"][0])
        if raw_exits:
            for ep_rec in raw_exits:
                ep = ep_rec["pos"]
                ekey_r = ep_rec.get("sworn_key", f"{ext['biome'].capitalize()}/ExitDoor")
                if is_boss_arena:
                    ekey_r = "Kingswood/Gawain_ExitDoor"
                elif is_postboss_room or is_shop_room:
                    ekey_r = "Kingswood/ExitDoor"
                # For Gawain Chapel Exit, pull threshold cleanly forward between the two flanking pillars!
                ez = ep[2] + (1.2 if (ekey_r == "Kingswood/Gawain_ExitDoor" and "gawain" in map_name.lower()) else 0.0)
                pt = _clamp_point_inside_navmesh(proj(ep[0], ez), h_polys, h_edges, min_clearance=35.0)
                if all(math.hypot(pt[0] - ox, pt[1] - oy) > 120.0 for ox, oy in exit_pts):
                    exit_pts.append(pt)
                    exit_keys.append(ekey_r)
        if not exit_pts:
            exit_pts.append(_clamp_point_inside_navmesh(proj(cx, wmin[1] + 2.0), h_polys, h_edges, min_clearance=35.0))
            exit_keys.append("Kingswood/Gawain_ExitDoor" if is_boss_arena else f"{ext['biome'].capitalize()}/ExitDoor")
        # Single-exit special chambers (PreBoss -> Boss, PostBoss -> NextBiome/Victory, Boss -> PostBoss)
        if (is_preboss_shop or is_postboss_room or is_boss_arena) and len(exit_pts) > 1:
            exit_pts = [exit_pts[0]]
            exit_keys = [exit_keys[0]]
        exit_pt = exit_pts[0]

        # _PlayerUnit MUST be Id=40000 (standard Hades II convention)
        things.append(sgb1.make_thing(40000, "_PlayerUnit", hero_end[0], hero_end[1], group="Standing", angle=45.0, layer_flag=2))
        things.append(sgb1.make_thing(900100, "HeroStart", hero_start[0], hero_start[1], group="Scripting"))
        things.append(sgb1.make_thing(900102, "HeroEnd", hero_end[0], hero_end[1], group="Scripting"))

        # Shop Pedestals + Hades II WorldShop LootPoints (R_Shop_01 & R_PreBoss_01 — NO Charon!)
        shop_pedestal_pts: list[tuple[float, float]] = []
        if is_shop_room and ext.get("shop_pedestals"):
            ped_obs = reg["objects"].get("Kingswood/Shop_Pedestal", {}).get("hades2_obstacle_name", "SwornProp_Kingswood_ShopPedestal")
            ped_tall = reg["objects"].get("Kingswood/Shop_Pedestal", {}).get("tallness", 20.0)
            # Sort the 4 pedestals left-to-right along the curving NW/N river rim (matching R_Shop_SWORN!)
            raw_peds = sorted(ext["shop_pedestals"], key=lambda p: proj(p["pos"][0], p["pos"][2])[0])
            for pi, ped in enumerate(raw_peds):
                # Lock each Pedestal + LootPoint together with EXACT dX=0.0, dY=+22.0 along the NW/N stone rim:
                #   - LootPoint sits cleanly inside walkable NavMesh (48px from rim) right in front of the pedestal
                #   - Pedestal sits directly behind at (lp_x, lp_y - 22.0) -> item ALWAYS sorts IN FRONT & dead-center
                #     over the golden pedestal dish (0.0px horizontal drift)!
                lp_x, lp_y = _clamp_point_inside_navmesh(proj(ped["pos"][0], ped["pos"][2]), h_polys, h_edges, min_clearance=48.0)
                if any(math.hypot(lp_x - ox, lp_y - oy) < 120.0 for ox, oy in shop_pedestal_pts):
                    continue
                shop_pedestal_pts.append((lp_x, lp_y))
                things.append(sgb1.make_thing(900170 + pi, ped_obs, lp_x, lp_y - 12.0, group="Standing", scale=1.0, tallness=ped_tall))
                things.append(sgb1.make_thing(900101 + pi * 2, "LootPoint", lp_x, lp_y + 2.0, group="Scripting"))
            if not shop_pedestal_pts:
                things.append(sgb1.make_thing(900101, "LootPoint", loot_pt[0], loot_pt[1], group="Scripting"))
            else:
                loot_pt = shop_pedestal_pts[0]
            # Circular Sandy Training Dummy Ring + Hittable Practice Dummy in BOTH R_Shop_01 & R_PreBoss_01!
            if "Kingswood/Dummy_Ring" in reg["objects"]:
                dr_obs = reg["objects"]["Kingswood/Dummy_Ring"]["hades2_obstacle_name"]
                dr_x, dr_y = proj(-2.38, -12.72)
                things.append(sgb1.make_thing(900163, dr_obs, dr_x, dr_y, group="Terrain_Decor_01", scale=1.0))
            if "Kingswood/Practice_Dummy" in reg["objects"]:
                pd_obs = reg["objects"]["Kingswood/Practice_Dummy"]["hades2_obstacle_name"]
                pd_tall = reg["objects"]["Kingswood/Practice_Dummy"].get("tallness", 165.0)
                pd_x, pd_y = _clamp_point_inside_navmesh(proj(-2.38, -12.72), h_polys, h_edges, min_clearance=55.0)
                things.append(sgb1.make_thing(
                    900164, pd_obs, pd_x, pd_y,
                    groups=["Standing", "TrainingEnemies"], scale=1.0, layer_flag=2, tallness=pd_tall,
                ))
        else:
            things.append(sgb1.make_thing(900101, "LootPoint", loot_pt[0], loot_pt[1], group="Scripting"))

        # Post-Boss Rest Room (Wirral Rest):
        #   - 900160: Glowing aqua SWORN Fountain Shrine seated directly on the circular pond rim
        #   - 900161: Hades II Keepsake Display Case (GiftRack) at SWORN's Potion Station alcove
        #   - 900162: SWORN Altar of Exchange (Purge Station / SellTraitShop) at SWORN's Blessing Altar
        #   - Campfire, Blue Tent + Firewood, Treasure Chest, Hay Wagon, and Potion Wall + Torch!
        fountain_pt = None
        if is_postboss_room:
            hf_obs = reg["objects"].get("Kingswood/Health_Fountain", {}).get("hades2_obstacle_name", "Sworn_Kingswood_HealthFountain")
            hf_tall = reg["objects"].get("Kingswood/Health_Fountain", {}).get("tallness", 420.0)
            # Seat directly on the pond-edge fountain basin (exact Wirral Rest shrine archway coords!)
            fx, fy = proj(10.75, -20.65)
            fountain_pt = (fx, fy)
            things.append(sgb1.make_thing(900160, hf_obs, fx, fy, group="Standing", scale=1.0, tallness=hf_tall))

            # Keepsake Display Case (GiftRack, vanilla Scale=0.20) at SWORN's exact Potion Station [3.99, -12.35]!
            if ext.get("potion_stations"):
                ps_pos = ext["potion_stations"][0]["pos"]
                gx, gy = _clamp_point_inside_navmesh(proj(ps_pos[0], ps_pos[2]), h_polys, h_edges, min_clearance=60.0)
            else:
                gx, gy = _clamp_point_inside_navmesh(proj(3.99, -12.35), h_polys, h_edges, min_clearance=60.0)
            things.append(sgb1.make_thing(900161, "GiftRack", gx, gy, group="Standing", scale=0.20, tallness=390.0))

            # SWORN Altar of Exchange (Purge Station) at SWORN's exact Blessing Altar [5.25, -26.81]!
            aoe_obs = reg["objects"].get("Kingswood/Altar_Of_Exchange", {}).get("hades2_obstacle_name", "Sworn_Kingswood_AltarOfExchange")
            aoe_tall = reg["objects"].get("Kingswood/Altar_Of_Exchange", {}).get("tallness", 400.0)
            if ext.get("blessing_altars"):
                ba_pos = ext["blessing_altars"][0]["pos"]
                ax, ay = _clamp_point_inside_navmesh(proj(ba_pos[0], ba_pos[2]), h_polys, h_edges, min_clearance=55.0)
            else:
                ax, ay = _clamp_point_inside_navmesh(proj(5.25, -26.81), h_polys, h_edges, min_clearance=55.0)
            things.append(sgb1.make_thing(900162, aoe_obs, ax, ay, group="Standing", scale=1.0, tallness=aoe_tall))

            # Authentic Wirral Rest Camp Props (Blue Tent + Firewood, Animated Campfire, Chest, Hay Wagon, Brick Wall + Animated Torch)
            rest_camp_placements = [
                ("Kingswood/Rest_Tent",       12.97, -14.60, 1.08),
                ("Kingswood/Rest_Campfire",   13.55, -10.10, 1.08),
                ("Kingswood/Rest_Chest",      16.13, -12.84, 1.00),
                ("Kingswood/Rest_HayWagon",   16.95, -10.22, 1.02),
                ("Kingswood/Rest_Wall_Torch",  3.35, -14.25, 1.08),
            ]
            rc_id = 900180
            for rc_key, rx_w, rz_w, rc_sc in rest_camp_placements:
                if rc_key in reg["objects"]:
                    rc_obs = reg["objects"][rc_key]["hades2_obstacle_name"]
                    rc_tall = reg["objects"][rc_key].get("tallness", 240.0)
                    rx_h, ry_h = proj(rx_w, rz_w)
                    things.append(sgb1.make_thing(rc_id, rc_obs, rx_h, ry_h, group="Standing", scale=rc_sc, tallness=rc_tall))
                    rc_id += 1

            # Circular Stone Training Dummy Ring + Hittable SWORN Practice Dummy Unit (exact SWORN coordinates!)
            if "Kingswood/Dummy_Ring" in reg["objects"]:
                dr_obs = reg["objects"]["Kingswood/Dummy_Ring"]["hades2_obstacle_name"]
                dr_x, dr_y = proj(-1.18, -13.47)
                things.append(sgb1.make_thing(900163, dr_obs, dr_x, dr_y, group="Terrain_Decor_01", scale=1.0))
            if "Kingswood/Practice_Dummy" in reg["objects"]:
                pd_obs = reg["objects"]["Kingswood/Practice_Dummy"]["hades2_obstacle_name"]
                pd_tall = reg["objects"]["Kingswood/Practice_Dummy"].get("tallness", 165.0)
                if ext.get("training_dummies"):
                    td_pos = ext["training_dummies"][0]["pos"]
                    pd_x, pd_y = _clamp_point_inside_navmesh(proj(td_pos[0], td_pos[2]), h_polys, h_edges, min_clearance=55.0)
                else:
                    pd_x, pd_y = _clamp_point_inside_navmesh(proj(-1.34, -13.38), h_polys, h_edges, min_clearance=55.0)
                things.append(sgb1.make_thing(
                    900164, pd_obs, pd_x, pd_y,
                    groups=["Standing", "TrainingEnemies"], scale=1.0, layer_flag=2, tallness=pd_tall,
                ))

            # Bottom Broken Brick Walls (exact SWORN Stpne Wall coords extending down-left from Keepsake Rack!)
            rest_wall_placements = [
                ("Kingswood/Rest_StoneWall_NW", 1.88, -14.03, 1.00),
                ("Kingswood/Rest_StoneWall_NW", 1.88, -11.71, 1.06),
                ("Kingswood/Rest_StoneWall_NW", 1.88,  -9.15, 1.08),
                ("Kingswood/Rest_StoneWall_NW", 1.88,  -6.62, 1.12),
                ("Kingswood/Rest_StoneWall_NE", 3.91, -14.45, 1.02),
            ]
            for rw_key, wx_w, wz_w, rw_sc in rest_wall_placements:
                if rw_key in reg["objects"]:
                    rw_obs = reg["objects"][rw_key]["hades2_obstacle_name"]
                    rw_tall = reg["objects"][rw_key].get("tallness", 290.0)
                    rx_h, ry_h = proj(wx_w, wz_w)
                    things.append(sgb1.make_thing(rc_id, rw_obs, rx_h, ry_h, group="Standing", scale=rw_sc, tallness=rw_tall))
                    rc_id += 1

            # Curling Briar Roots nestled directly behind the bottom broken stone wall (exact SWORN Briars!)
            if "Kingswood/Briar_Root_Coil" in reg["objects"]:
                br_obs = reg["objects"]["Kingswood/Briar_Root_Coil"]["hades2_obstacle_name"]
                br_tall = reg["objects"]["Kingswood/Briar_Root_Coil"].get("tallness", 145.0)
                for bx_w, bz_w, br_sc, br_fl in [
                    ( 0.65, -8.20, 1.48, True),
                    (-0.65, -9.90, 1.38, False),
                    ( 1.25, -5.60, 1.52, True),
                ]:
                    bx_h, by_h = proj(bx_w, bz_w)
                    things.append(sgb1.make_thing(rc_id, br_obs, bx_h, by_h, group="Standing", scale=br_sc, flip_h=br_fl, tallness=br_tall))
                    rc_id += 1

            # Exit Wall Masonry + Flanking Stone Piers + Dense Spiked Cornwall Exit Mantlets + Right Framing Trees!
            ew_panel_obs = reg["objects"].get("Kingswood/Exit_Wall_Panel", {}).get("hades2_obstacle_name")
            ew_panel_tall = reg["objects"].get("Kingswood/Exit_Wall_Panel", {}).get("tallness", 540.0)
            ew_pier_obs = reg["objects"].get("Kingswood/Exit_Wall_Pier", {}).get("hades2_obstacle_name")
            ew_pier_tall = reg["objects"].get("Kingswood/Exit_Wall_Pier", {}).get("tallness", 520.0)
            mt_obs = reg["objects"].get("Kingswood/Rest_Mantlet", {}).get("hades2_obstacle_name")
            mt_tall = reg["objects"].get("Kingswood/Rest_Mantlet", {}).get("tallness", 320.0)
            pt_obs = reg["objects"].get("Kingswood/Pine_Tree", {}).get("hades2_obstacle_name")
            pt_tall = reg["objects"].get("Kingswood/Pine_Tree", {}).get("tallness", 420.0)
            fg_obs = reg["objects"].get("Kingswood/Tree_Canopy_FG", {}).get("hades2_obstacle_name")
            for ew_o, ew_t, wx_e, wz_e, sc_e, grp_e in [
                (ew_panel_obs, ew_panel_tall,  1.50, -28.55, 1.06, "Standing"),
                (ew_pier_obs,  ew_pier_tall,   3.55, -28.25, 1.04, "Standing"),
                (ew_pier_obs,  ew_pier_tall,  -0.55, -28.25, 1.04, "Standing"),
                (ew_panel_obs, ew_panel_tall, -3.15, -28.60, 1.04, "Standing"),
                (ew_pier_obs,  ew_pier_tall,  -4.60, -28.25, 1.04, "Standing"),
                (ew_panel_obs, ew_panel_tall, -6.20, -28.60, 1.02, "Standing"),
                (mt_obs,       mt_tall,       -1.50, -28.35, 1.06, "Standing"),
                (mt_obs,       mt_tall,       -2.55, -28.35, 1.10, "Standing"),
                (mt_obs,       mt_tall,       -3.60, -28.35, 1.04, "Standing"),
                (mt_obs,       mt_tall,       -5.55, -28.30, 1.08, "Standing"),
                (mt_obs,       mt_tall,       -6.75, -27.95, 1.02, "Standing"),
                (pt_obs,       pt_tall,       -7.55, -25.80, 1.18, "Standing"),
                (pt_obs,       pt_tall,       -7.75, -20.80, 1.14, "Standing"),
                (pt_obs,       pt_tall,       -7.35, -14.80, 1.16, "Standing"),
                (pt_obs,       pt_tall,       18.35, -13.60, 1.22, "Standing"),
                (fg_obs,       420.0,         -8.80, -24.20, 1.25, "Foreground_01"),
                (fg_obs,       420.0,         -8.40, -13.60, 1.20, "Foreground_01"),
                (fg_obs,       420.0,         18.20,  -9.07, 1.22, "Foreground_01"),
            ]:
                if ew_o:
                    ex_h, ey_h = proj(wx_e, wz_e)
                    things.append(sgb1.make_thing(rc_id, ew_o, ex_h, ey_h, group=grp_e, scale=sc_e, tallness=ew_t))
                    rc_id += 1

            # Dense Twilight Basalt Rocks & Lush Tall Emerald Grass framing the bottom bank & lower-right shoreline!
            rb_obs = reg["objects"].get("Kingswood/Rest_Basalt", {}).get("hades2_obstacle_name")
            rb_tall = reg["objects"].get("Kingswood/Rest_Basalt", {}).get("tallness", 210.0)
            rlg_obs = reg["objects"].get("Kingswood/Rest_LongGrass", {}).get("hades2_obstacle_name")
            rlg_tall = reg["objects"].get("Kingswood/Rest_LongGrass", {}).get("tallness", 85.0)
            if rb_obs:
                rest_basalt_pts = [
                    ( 1.15, -11.40, 0.88), ( 0.35, -12.60, 0.82), (-2.35, -10.50, 0.94),
                    (-3.95, -11.40, 0.98), (-5.50, -12.60, 1.02), (-6.80, -15.40, 0.96),
                    (-7.10, -19.20, 0.94), (-7.35, -23.40, 1.00), (-4.80,  -9.40, 0.92),
                    (-2.50,  -7.60, 0.96), ( 0.25,  -4.80, 0.90), (-5.80, -17.60, 0.86),
                    (-6.50, -21.60, 0.90),
                ]
                for bi, (bx_w, bz_w, b_sc) in enumerate(rest_basalt_pts):
                    bx_h, by_h = proj(bx_w, bz_w)
                    if _point_in_any_poly(bx_h, by_h, h_polys):
                        continue
                    things.append(sgb1.make_thing(rc_id, rb_obs, bx_h, by_h, group="Standing", scale=b_sc, flip_h=(bi % 2 == 1), tallness=rb_tall))
                    rc_id += 1
            if rlg_obs:
                rest_grass_pts = [
                    # Dense grass belt along bottom broken wall, briars, and under Dummy Ring!
                    ( 2.80,  -4.50), ( 1.70,  -4.60), ( 0.60,  -5.60), (-0.40,  -6.40),
                    (-1.40,  -7.30), (-2.30,  -8.20), (-3.20,  -9.00), (-4.10,  -9.90),
                    (-5.00, -10.80), ( 1.40,  -6.80), ( 0.60,  -8.20), (-0.30,  -9.30),
                    (-1.20, -10.20), (-2.20, -11.00), (-3.10, -11.80), (-3.90, -12.70),
                    (-4.70, -13.50), ( 0.95, -10.60), ( 0.15, -11.80), (-2.55, -13.60),
                    (-3.45, -14.50), (-4.25, -15.20),
                    # Lush tall grass lining the entire lower-right & right edge toward Exit Door!
                    (-5.20, -15.80), (-5.80, -17.00), (-6.15, -18.20), (-6.45, -19.50),
                    (-6.60, -20.80), (-6.70, -22.10), (-6.80, -23.40), (-6.85, -24.70),
                    (-6.90, -26.00), (-6.85, -27.20), (-5.60, -27.60), (-4.30, -27.80),
                    (-3.00, -27.80), (-1.80, -27.80), (-4.60, -18.80), (-5.30, -20.40),
                    (-5.70, -22.20), (-5.85, -24.00), (-5.95, -25.80),
                    # Subtle grass clumps around left camp border too
                    (17.20, -14.80), (16.40, -16.80), (14.60,  -8.20), (12.80,  -7.20),
                ]
                for gi, (gx_w, gz_w) in enumerate(rest_grass_pts):
                    gx_h, gy_h = proj(gx_w, gz_w)
                    if _point_in_any_poly(gx_h, gy_h, h_polys):
                        continue
                    g_sc = round(0.92 + (gi % 4) * 0.10, 2)
                    things.append(sgb1.make_thing(rc_id, rlg_obs, gx_h, gy_h, group="Standing", scale=g_sc, flip_h=(gi % 2 == 1), tallness=rlg_tall))
                    rc_id += 1

        # SWORN Exit Doors + paired HeroExit markers (290 px NE behind each door so LeaveRoomPresentation walks the hero through!)
        exit_door_records = []
        for ei, (ept, ekey) in enumerate(zip(exit_pts, exit_keys)):
            exit_obs_name = reg["objects"].get(ekey, {}).get("hades2_obstacle_name", "Sworn_Kingswood_ExitDoor")
            ed_id = 900110 + ei
            exit_door_records.append({"id": ed_id, "name": exit_obs_name, "pos": ept})
            things.append(sgb1.make_thing(ed_id, exit_obs_name, ept[0], ept[1], group="Standing", scale=1.0, angle=0.0))
            he_x, he_y = ept[0] + 260.0, ept[1] - 130.0
            things.append(sgb1.make_thing(900120 + ei, "HeroExit", he_x, he_y, group="Scripting"))

        # 6b. Enemy Spawn Points (Boss/Miniboss Spawn Point first, then Combat Spawn Points clamped strictly inside NavMesh)
        enemy_pts = []
        raw_spawns = []
        if ext.get("boss_spawns"):
            # Put Boss Spawn Point slightly forward from NE chapel threshold on Gawain, or exact arena center on Lady Kay!
            bsp = ext["boss_spawns"][0]["pos"]
            if "kay" in map_name.lower():
                raw_spawns.append({"pos": [bsp[0], 0.0, bsp[2]]})
            else:
                raw_spawns.append({"pos": [bsp[0], 0.0, min(bsp[2] + 5.5, cz - 2.0)]})
            raw_spawns.append({"pos": [cx, 0.0, cz]})
        elif ext.get("mob_spawns"):
            for ms in ext["mob_spawns"]:
                raw_spawns.append({"pos": [ms["pos"][0], 0.0, ms["pos"][2]]})
        raw_spawns.extend(ext.get("combat_spawns") or [])
        if not raw_spawns:
            raw_spawns = [{"pos": [cx, 0.0, cz]}]
        for si, sp in enumerate(raw_spawns):
            hp = _clamp_point_inside_navmesh(proj(sp["pos"][0], sp["pos"][2]), h_polys, h_edges, min_clearance=135.0)
            # Avoid stacking on HeroStart or any ExitDoor
            if math.hypot(hp[0] - hero_start[0], hp[1] - hero_start[1]) < 180.0:
                continue
            if any(math.hypot(hp[0] - ept[0], hp[1] - ept[1]) < 180.0 for ept in exit_pts):
                continue
            if any(math.hypot(hp[0] - ox, hp[1] - oy) < 90.0 for ox, oy in enemy_pts):
                continue
            enemy_pts.append(hp)
            things.append(sgb1.make_thing(900200 + len(enemy_pts) - 1, "EnemyPoint", hp[0], hp[1], group="SpawnPoints"))
            if si == 0 and (is_boss_arena or is_miniboss_arena):
                # Also emit EnemyPointMelee right on the boss/miniboss primary spawn!
                things.append(sgb1.make_thing(900250, "EnemyPointMelee", hp[0], hp[1], group="SpawnPoints"))

        # 6c. Camera Clamps (bounding the playable arena + comfortable margin)
        xs_all = [v[0] for v in all_v]
        ys_all = [v[1] for v in all_v]
        cam_margin_x, cam_margin_y = 320.0, 220.0
        cam_pts = [
            (min(xs_all) - cam_margin_x, min(ys_all) - cam_margin_y),
            (max(xs_all) + cam_margin_x, min(ys_all) - cam_margin_y),
            (max(xs_all) + cam_margin_x, max(ys_all) + cam_margin_y),
            (min(xs_all) - cam_margin_x, max(ys_all) + cam_margin_y),
        ]
        for ci, (cx_p, cy_p) in enumerate(cam_pts):
            things.append(sgb1.make_thing(900300 + ci, "CameraClamp", cx_p, cy_p, group="Scripting"))

        # 6d. Exact DNAV Quadtree Collision Field (_Impassable_Tile64Iso for walls/cliffs/pillars,
        # _Impassable_Tile64IsoUnitsOnly for water pools/rivers so projectiles still fly over water!).
        # Math identity: a world-space square of side d meters under 45-deg 2:1 iso projection maps
        # EXACTLY to _Impassable_Tile64Iso (Points: (0,+-32), (+-64,0)) at scale = (S * d) / (64 * sqrt(2)).
        impassable_pts = []
        impassable_quads = []
        imp_id = 920000
        raw_polys = ext["navmesh"]["polygons"]

        # Optional WaterSdf land mask to classify non-walkable cells as water (UnitsOnly) vs solid rock/wall
        water_mask_arr = None
        lm = ext.get("level_manager") or {}
        gs_lm = lm.get("ground_scale")
        go_lm = lm.get("ground_offset")
        ws_rec = ext.get("textures", {}).get("water_land_mask")
        if ws_rec and Path(ws_rec["path"]).exists() and gs_lm and go_lm and abs(gs_lm[0]) > 1e-6:
            water_mask_arr = np.array(Image.open(ws_rec["path"]).convert("L").resize((512, 512), Image.NEAREST))

        def _is_water_world(wx: float, wz: float) -> bool:
            if water_mask_arr is None:
                return False
            # Also check Level Manager m_waterParams if available, else sample WaterSdf mask (0 = water, 255 = land)
            wp = lm.get("water_params")
            if wp and len(wp) == 4 and wp[2] > 1.0 and wp[3] > 1.0:
                u = (wx - (wp[0] - wp[2] * 0.5)) / wp[2]
                v = 1.0 - (wz - (wp[1] - wp[3] * 0.5)) / wp[3]
            else:
                u, v = _world_to_uv(wx, wz, gs_lm[0], gs_lm[2], go_lm[0], go_lm[2])
            if 0.0 <= u < 1.0 and 0.0 <= v < 1.0:
                return int(water_mask_arr[int(v * 511), int(u * 511)]) < 128
            return False

        def _seg_intersect(a1, a2, b1, b2) -> bool:
            def ccw(p, q, r):
                return (r[1] - p[1]) * (q[0] - p[0]) > (q[1] - p[1]) * (r[0] - p[0])
            return (ccw(a1, b1, b2) != ccw(a2, b1, b2)) and (ccw(a1, a2, b1) != ccw(a1, a2, b2))

        raw_edges = ext["navmesh"]["boundary_edges"]

        def _cell_relation_to_navmesh(x0: float, z0: float, d: float) -> str:
            """Return 'inside', 'outside', or 'mixed' for world square [x0, x0+d] x [z0, z0+d]."""
            x1, z1 = x0 + d, z0 + d
            corners = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
            in_flags = [_point_in_any_poly(px, pz, raw_polys) for px, pz in corners]
            c_in = _point_in_any_poly(x0 + 0.5 * d, z0 + 0.5 * d, raw_polys)
            all_in = all(in_flags) and c_in
            all_out = (not any(in_flags)) and (not c_in)
            if not all_in and not all_out:
                return "mixed"
            # Check if any NavMesh boundary vertex lies inside this square
            for ea, eb in raw_edges:
                if (x0 <= ea[0] <= x1 and z0 <= ea[1] <= z1) or (x0 <= eb[0] <= x1 and z0 <= eb[1] <= z1):
                    return "mixed"
                # Check if boundary edge crosses any of the 4 square sides
                for si in range(4):
                    if _seg_intersect(ea, eb, corners[si], corners[(si + 1) % 4]):
                        return "mixed"
            return "inside" if all_in else "outside"

        # Cover the full playable NavMesh bounding box + 12m outer cliff/river ring with exact power-of-2 grid
        margin_m = 12.0
        gx_min = math.floor(wmin[0] - margin_m)
        gz_min = math.floor(wmin[1] - margin_m)
        span_total = max(wmax[0] - wmin[0], wmax[1] - wmin[1]) + 2.0 * margin_m
        root_size = 1.0
        while root_size < span_total:
            root_size *= 2.0
        min_cell = 0.5  # 0.5m world precision (~27 Hades II units!)

        # Precompute Arrow Shooter positions & firing corridors so arrows launched from edge/moat
        # shooter blocks never detonate prematurely on their own NavMesh wall tile!
        arrow_shooter_pts: list[tuple[float, float]] = []
        arrow_corridor_segs: list[tuple[tuple[float, float], tuple[float, float]]] = []
        for tr in ext.get("traps", []):
            t_low = (tr.get("name", "") + " " + tr.get("sworn_key", "")).lower()
            if "arrow" not in t_low or "ballista" in t_low:
                continue
            tgs = tr.get("triggers") or [{"pos": tr["pos"]}]
            for sh in tr.get("shooters", []):
                sx, sz = sh["pos"][0], sh["pos"][2]
                arrow_shooter_pts.append((sx, sz))
                best_tg = min(tgs, key=lambda g: math.hypot(g["pos"][0] - sx, g["pos"][2] - sz))
                tx, tz = best_tg["pos"][0], best_tg["pos"][2]
                d_st = math.hypot(tx - sx, tz - sz) or 1.0
                ex = tx + 2.0 * (tx - sx) / d_st
                ez = tz + 2.0 * (tz - sz) / d_st
                arrow_corridor_segs.append(((sx, sz), (ex, ez)))

        def _is_arrow_corridor(mx: float, mz: float, pad_r: float = 1.05) -> bool:
            for sx, sz in arrow_shooter_pts:
                if math.hypot(mx - sx, mz - sz) <= pad_r + 0.35:
                    return True
            for a_pt, b_pt in arrow_corridor_segs:
                if _dist_to_segment(mx, mz, a_pt[0], a_pt[1], b_pt[0], b_pt[1]) <= pad_r:
                    return True
            return False

        def _quadtree(x0: float, z0: float, d: float):
            nonlocal imp_id
            rel = _cell_relation_to_navmesh(x0, z0, d)
            if rel == "inside":
                return
            if rel == "outside":
                mx, mz = x0 + 0.5 * d, z0 + 0.5 * d
                # Subdivide large cells touching an Arrow Shooter / firing corridor so only local <=1m tiles become UnitsOnly
                if d > 1.0 + 1e-6 and arrow_shooter_pts and _is_arrow_corridor(mx, mz, pad_r=d * 0.75 + 1.1):
                    half = d * 0.5
                    _quadtree(x0, z0, half)
                    _quadtree(x0 + half, z0, half)
                    _quadtree(x0, z0 + half, half)
                    _quadtree(x0 + half, z0 + half, half)
                    return
                # Emit ONE exact _Impassable_Tile64Iso diamond covering this entire d x d cell!
                hx, hy = proj(mx, mz)
                tile_sc = (scale * d) / (64.0 * math.sqrt(2.0))
                # Use UnitsOnly over small interior water pools AND arrow shooter launch corridors
                is_interior = (wmin[0] - 1.5 <= mx <= wmax[0] + 1.5) and (wmin[1] - 1.5 <= mz <= wmax[1] + 1.5)
                use_units_only = (is_interior and d <= 2.0 and _is_water_world(mx, mz)) or (d <= 1.0 + 1e-6 and _is_arrow_corridor(mx, mz))
                obs_nm = "_Impassable_Tile64IsoUnitsOnly" if use_units_only else "_Impassable_Tile64Iso"
                impassable_pts.append((hx, hy))
                impassable_quads.append((hx, hy, tile_sc, obs_nm))
                things.append(sgb1.make_thing(
                    tid=imp_id,
                    name=obs_nm,
                    x=hx,
                    y=hy,
                    group="Impassable",
                    scale=round(tile_sc, 4),
                ))
                imp_id += 1
                return
            # Mixed boundary cell: subdivide down to min_cell
            if d > min_cell + 1e-6:
                half = d * 0.5
                _quadtree(x0, z0, half)
                _quadtree(x0 + half, z0, half)
                _quadtree(x0, z0 + half, half)
                _quadtree(x0 + half, z0 + half, half)
            else:
                # At 0.5m leaf: emit ONLY if cell center is strictly outside the NavMesh
                # (keeps 100% of walkable grass completely unobstructed while sealing edge to <=0.25m!)
                mx, mz = x0 + 0.5 * d, z0 + 0.5 * d
                if not _point_in_any_poly(mx, mz, raw_polys):
                    hx, hy = proj(mx, mz)
                    tile_sc = (scale * d) / (64.0 * math.sqrt(2.0))
                    is_interior = (wmin[0] - 1.5 <= mx <= wmax[0] + 1.5) and (wmin[1] - 1.5 <= mz <= wmax[1] + 1.5)
                    use_units_only = (is_interior and _is_water_world(mx, mz)) or _is_arrow_corridor(mx, mz)
                    obs_nm = "_Impassable_Tile64IsoUnitsOnly" if use_units_only else "_Impassable_Tile64Iso"
                    impassable_pts.append((hx, hy))
                    impassable_quads.append((hx, hy, tile_sc, obs_nm))
                    things.append(sgb1.make_thing(
                        tid=imp_id,
                        name=obs_nm,
                        x=hx,
                        y=hy,
                        group="Impassable",
                        scale=round(tile_sc, 4),
                    ))
                    imp_id += 1

        _quadtree(gx_min, gz_min, root_size)

        # 6e. Terrain Tiles (Terrain_01)
        things.extend(terrain_things)

        # 6e-2. Animated SWORN Water Caustics (Terrain_Decor_01) & Waterfalls (Standing)
        # Build exact pixel-accurate visible-water mask from ground_texture_add (eroded so caustics NEVER overlap dry cliff rocks!)
        vis_water_mask = None
        add_rec = ext.get("textures", {}).get("ground_texture_add")
        if add_rec and Path(add_rec["path"]).exists() and gs_lm and go_lm and abs(gs_lm[0]) > 1e-6:
            ga_sm = np.array(Image.open(add_rec["path"]).convert("RGBA").resize((512, 512), Image.LANCZOS), dtype=np.float32)
            is_r = (ga_sm[:, :, 0] > 160) & (ga_sm[:, :, 1] < 80) & (ga_sm[:, :, 2] < 80)
            is_g = (np.abs(ga_sm[:, :, 0] - 128) < 14) & (np.abs(ga_sm[:, :, 1] - 128) < 14) & (np.abs(ga_sm[:, :, 2] - 128) < 14)
            wm = _detect_sworn_water_mask(ga_sm, is_r, is_g)
            # Erode by 9px (~1.0m) so caustics stay strictly inside open water bodies, 0% on rocks/shores!
            vis_water_mask = np.array(Image.fromarray((wm * 255).astype(np.uint8), mode="L").filter(ImageFilter.MinFilter(9))) > 127

        def _is_open_visible_water(wx: float, wz: float) -> bool:
            if vis_water_mask is None:
                return _is_water_world(wx, wz)
            u, v = _world_to_uv(wx, wz, gs_lm[0], gs_lm[2], go_lm[0], go_lm[2])
            if 0.0 <= u < 1.0 and 0.0 <= v < 1.0:
                return bool(vis_water_mask[int(v * 511), int(u * 511)])
            return False

        water_id = 915000
        placed_caustics: list[tuple[float, float]] = []
        # Interior puddles & streams (from Level Designer Water Inside tiles, strictly on visible open water!)
        for wp in ext.get("water_inside", []):
            if not _is_open_visible_water(wp[0], wp[2]):
                continue
            hx, hy = proj(wp[0], wp[2])
            if any(math.hypot(hx - ox, hy - oy) < 130.0 for ox, oy in placed_caustics):
                continue
            placed_caustics.append((hx, hy))
            things.append(sgb1.make_thing(
                tid=water_id, name="SwornWater_Caustics", x=hx, y=hy,
                group="Terrain_Decor_01", scale=0.90,
            ))
            water_id += 1
        # Visible exterior rivers (from Level Designer Water Outside tiles, strictly inside open blue water!)
        for wp in ext.get("water_outside", []):
            if not _is_open_visible_water(wp[0], wp[2]):
                continue
            hx, hy = proj(wp[0], wp[2])
            if hx < min(xs_all) - 900 or hx > max(xs_all) + 900 or hy < min(ys_all) - 550 or hy > max(ys_all) + 550:
                continue
            if any(math.hypot(hx - ox, hy - oy) < 220.0 for ox, oy in placed_caustics):
                continue
            placed_caustics.append((hx, hy))
            things.append(sgb1.make_thing(
                tid=water_id, name="SwornWater_Caustics", x=hx, y=hy,
                group="Terrain_Decor_01", scale=1.45,
            ))
            water_id += 1
        # For arenas without designer Water Outside tiles (e.g. Gawain Arena's teal cliff waterfalls),
        # sample visible open water directly from ground_texture_add!
        if not placed_caustics and vis_water_mask is not None and gs_lm and go_lm and abs(gs_lm[0]) > 1e-6:
            wx0_w, wx1_w = -go_lm[0], -go_lm[0] + 1.0 / abs(gs_lm[0])
            wz0_w, wz1_w = -go_lm[2], -go_lm[2] + 1.0 / abs(gs_lm[2])
            for wx_s in np.arange(max(wx0_w + 2.0, wmin[0] - 12.0), min(wx1_w - 2.0, wmax[0] + 12.0), 2.5):
                for wz_s in np.arange(max(wz0_w + 2.0, wmin[1] - 12.0), min(wz1_w - 2.0, wmax[1] + 12.0), 2.5):
                    if not _is_open_visible_water(float(wx_s), float(wz_s)):
                        continue
                    hx, hy = proj(float(wx_s), float(wz_s))
                    if hx < min(xs_all) - 950 or hx > max(xs_all) + 950 or hy < min(ys_all) - 650 or hy > max(ys_all) + 650:
                        continue
                    if any(math.hypot(hx - ox, hy - oy) < 210.0 for ox, oy in placed_caustics):
                        continue
                    placed_caustics.append((hx, hy))
                    things.append(sgb1.make_thing(
                        tid=water_id, name="SwornWater_Caustics", x=hx, y=hy,
                        group="Terrain_Decor_01", scale=1.35,
                    ))
                    water_id += 1
        # For Shop rooms (which have SWORN Water Planes painted directly into the NW river bay),
        # animate swirling caustics & plunging waterfalls right behind the 4 pedestals!
        placed_falls: list[tuple[float, float]] = []
        if is_shop_room:
            for wx_c, wz_c in [
                (15.2, -9.2), (15.3, -12.6), (15.3, -16.2), (15.1, -19.8),
                (12.8, -21.3), (9.8, -21.3), (7.2, -21.3),
            ]:
                hx, hy = proj(wx_c, wz_c)
                placed_caustics.append((hx, hy))
                things.append(sgb1.make_thing(
                    tid=water_id, name="SwornWater_Caustics", x=hx, y=hy,
                    group="Terrain_Decor_01", scale=1.22,
                ))
                water_id += 1
            for wx_f, wz_f in [(15.5, -7.2)]:
                hx, hy = proj(wx_f, wz_f)
                placed_falls.append((hx, hy))
                things.append(sgb1.make_thing(
                    tid=water_id, name="SwornWater_Waterfall", x=hx, y=hy,
                    group="Terrain_Decor_01", scale=1.25,
                ))
                water_id += 1
        # Exact animated Waterfalls (from designer waterfall tiles OR scene Waterfall props near visible water)
        for wf in ext.get("waterfalls", []):
            hx, hy = proj(wf["pos"][0], wf["pos"][2])
            placed_falls.append((hx, hy))
            things.append(sgb1.make_thing(
                tid=water_id, name="SwornWater_Waterfall", x=hx, y=hy,
                group="Standing", scale=1.15, offset_z=40.0, tallness=220.0,
            ))
            water_id += 1
        if not placed_falls and ext.get("scene_waterfalls"):
            for swf in ext["scene_waterfalls"]:
                wx_w, wz_w = swf["pos"][0], swf["pos"][2]
                if not _is_open_visible_water(wx_w, wz_w):
                    continue
                hx, hy = proj(wx_w, wz_w)
                if hx < min(xs_all) - 950 or hx > max(xs_all) + 950 or hy < min(ys_all) - 650 or hy > max(ys_all) + 650:
                    continue
                if any(math.hypot(hx - ox, hy - oy) < 260.0 for ox, oy in placed_falls):
                    continue
                placed_falls.append((hx, hy))
                things.append(sgb1.make_thing(
                    tid=water_id, name="SwornWater_Waterfall", x=hx, y=hy,
                    group="Terrain_Decor_01", scale=1.30,
                ))
                water_id += 1

        # 6f. Authentic SWORN_map_in_SWORN_Another 3D Props, Walls, Chalices, Grass & Breakable Jars!
        prop_id = 930000
        placed_props: list[tuple[str, float, float]] = []

        # (A) Interior Cover Pillars + Blue Chalices (from designer m_tiles AND DNAV cutout safety-net)
        is_intro_room = (room_name == "R_Intro_01")
        if is_intro_room:
            if "Kingswood/Cover_Pillar" in reg["objects"]:
                cov_obs = reg["objects"]["Kingswood/Cover_Pillar"]["hades2_obstacle_name"]
                cov_tall = reg["objects"]["Kingswood/Cover_Pillar"].get("tallness", 260.0)
                cover_tiles = [
                    dp for dp in ext.get("designer_props", [])
                    if ("cover full dither" in dp["name"].lower() or "cover tall dither" in dp["name"].lower())
                ]
                if cover_tiles:
                    for ct_rec in cover_tiles:
                        hx, hy = proj(ct_rec["pos"][0], ct_rec["pos"][2])
                        placed_props.append((cov_obs, hx, hy))
                        things.append(sgb1.make_thing(
                            tid=prop_id, name=cov_obs, x=hx, y=hy,
                            group="Standing", scale=1.0, flip_h=False, tallness=cov_tall,
                        ))
                        prop_id += 1
                else:
                    from collections import defaultdict
                    adj = defaultdict(list)
                    raw_edges = ext["navmesh"]["boundary_edges"]
                    def _qpt(pt): return (round(pt[0], 2), round(pt[1], 2))
                    for a, b in raw_edges:
                        ka, kb = _qpt(a), _qpt(b)
                        adj[ka].append(kb)
                        adj[kb].append(ka)
                    visited_v = set()
                    for v0 in list(adj.keys()):
                        if v0 in visited_v:
                            continue
                        comp_v = []
                        stack = [v0]
                        while stack:
                            cur = stack.pop()
                            if cur in visited_v:
                                continue
                            visited_v.add(cur)
                            comp_v.append(cur)
                            for nb in adj[cur]:
                                if nb not in visited_v:
                                    stack.append(nb)
                        if len(comp_v) >= 4:
                            xs_c = [p[0] for p in comp_v]
                            zs_c = [p[1] for p in comp_v]
                            w_m = max(xs_c) - min(xs_c)
                            h_m = max(zs_c) - min(zs_c)
                            if 0.6 <= w_m <= 3.5 and 0.6 <= h_m <= 3.5:
                                px_m, pz_m = 0.5 * (min(xs_c) + max(xs_c)), 0.5 * (min(zs_c) + max(zs_c))
                                hx, hy = proj(px_m, pz_m)
                                placed_props.append((cov_obs, hx, hy))
                                things.append(sgb1.make_thing(
                                    tid=prop_id, name=cov_obs, x=hx, y=hy,
                                    group="Standing", scale=1.0, flip_h=False, tallness=cov_tall,
                                ))
                                prop_id += 1
        else:
            # Place EVERY interior SWORN Dither cover/brazier/skull/arch/pillar/planter/trap-cover tile faithfully!
            placed_interior_pillars: list[tuple[float, float]] = []
            planter_centers: list[tuple[float, float]] = []
            chalice_xz_all = [
                (d_c["pos"][0], d_c["pos"][2])
                for d_c in ext.get("designer_props", [])
                if "chalice" in d_c["name"].lower()
            ]
            # (A0a) Detect unified 3x3 raised grass-and-chalice planter clusters (e.g., Kingswood - Plus center!)
            if "Kingswood/Plus_Center_Planter" in reg["objects"]:
                dither_full_pts = [
                    (d_p["pos"][0], d_p["pos"][2]) for d_p in ext.get("designer_props", [])
                    if "cover full dither" in d_p["name"].lower() and -0.5 <= d_p["pos"][1] <= 1.0
                ]
                dither_rail_pts = [
                    (d_p["pos"][0], d_p["pos"][2]) for d_p in ext.get("designer_props", [])
                    if "railing straight dither" in d_p["name"].lower()
                ]
                pl_obs = reg["objects"]["Kingswood/Plus_Center_Planter"]["hades2_obstacle_name"]
                pl_tall = reg["objects"]["Kingswood/Plus_Center_Planter"].get("tallness", 340.0)
                for dp in ext.get("designer_props", []):
                    if "cover tall dither" not in dp["name"].lower() or dp["pos"][1] < -0.5:
                        continue
                    px_pl, _, pz_pl = dp["pos"]
                    n_full = sum(1 for fx, fz in dither_full_pts if 0.5 <= math.hypot(fx - px_pl, fz - pz_pl) <= 1.65)
                    n_rail = sum(1 for rx, rz in dither_rail_pts if math.hypot(rx - px_pl, rz - pz_pl) <= 1.65)
                    if n_full >= 4 and n_rail >= 2:
                        planter_centers.append((px_pl, pz_pl))
                        hx_pl, hy_pl = proj(px_pl, pz_pl)
                        placed_interior_pillars.append((hx_pl, hy_pl))
                        placed_props.append((pl_obs, hx_pl, hy_pl))
                        things.append(sgb1.make_thing(
                            tid=prop_id, name=pl_obs, x=hx_pl, y=hy_pl,
                            group="Standing", scale=1.0, flip_h=False, tallness=pl_tall,
                        ))
                        prop_id += 1

            # (A0b) Place 3-wide Stone Backing Walls + Glowing Blue Grails behind Arrow Trap shooter banks!
            for dp in ext.get("designer_props", []):
                dlow = dp["name"].lower()
                if "trap cover" not in dlow:
                    continue
                px_tc, py_tc, pz_tc = dp["pos"]
                if py_tc < -1.0:
                    continue
                tc_key = "Kingswood/Trap_Cover_1x3" if ("1x3" in dlow or "dither c" in dlow) else "Kingswood/Trap_Cover_3x1"
                if tc_key not in reg["objects"]:
                    continue
                hx_tc, hy_tc = proj(px_tc, pz_tc)
                tc_obs = reg["objects"][tc_key]["hades2_obstacle_name"]
                tc_tall = reg["objects"][tc_key].get("tallness", 295.0)
                placed_interior_pillars.append((hx_tc, hy_tc))
                placed_props.append((tc_obs, hx_tc, hy_tc))
                things.append(sgb1.make_thing(
                    tid=prop_id, name=tc_obs, x=hx_tc, y=hy_tc,
                    group="Standing", scale=1.0, flip_h=False, tallness=tc_tall,
                ))
                prop_id += 1

            for dp in ext.get("designer_props", []):
                dlow = dp["name"].lower()
                if "dither" not in dlow:
                    continue
                if "railing" in dlow or "pillar connector" in dlow or "trap cover" in dlow or dlow.startswith("kingswood - arch "):
                    continue
                px_d, py_d, pz_d = dp["pos"]
                if py_d < -1.2:
                    continue
                if any(math.hypot(px_d - cx_pl, pz_d - cz_pl) <= 1.75 for cx_pl, cz_pl in planter_centers):
                    continue
                hx, hy = proj(px_d, pz_d)
                canon_cov = None
                extra_top_canon = None
                scale_cov = 1.0
                flip_cov = (float(dp.get("yaw", 0.0)) < 0.0)
                has_chalice_top = any(math.hypot(px_d - cx_c, pz_d - cz_c) < 0.75 for cx_c, cz_c in chalice_xz_all)
                if "cover" in dlow and ("chalice" in dlow or has_chalice_top):
                    canon_cov = "Kingswood/Cover_Pillar"
                    flip_cov = False
                elif "cover" in dlow and "skull" in dlow:
                    canon_cov = "Kingswood/Cover_Skull" if "Kingswood/Cover_Skull" in reg["objects"] else "Kingswood/Cover_Tall_Stone"
                    flip_cov = False
                elif "cover" in dlow and "arch" in dlow:
                    canon_cov = "Kingswood/Cover_Tall_Arch" if "Kingswood/Cover_Tall_Arch" in reg["objects"] else "Kingswood/Cover_Tall_Stone"
                elif "cover" in dlow:
                    canon_cov = "Kingswood/Cover_Tall_Stone" if "Kingswood/Cover_Tall_Stone" in reg["objects"] else "Kingswood/Cover_Pillar"
                elif "stone pillar lg" in dlow and "arch" in dlow:
                    canon_cov = "Kingswood/Stone_Pillar_Lg"
                    extra_top_canon = "Kingswood/Arch_Broken_C"
                    scale_cov = 1.22
                elif "stone pillar lg" in dlow:
                    canon_cov = "Kingswood/Stone_Pillar_Lg"
                    scale_cov = 1.18
                if not canon_cov or canon_cov not in reg["objects"]:
                    continue
                if any(math.hypot(hx - ix, hy - iy) < 65.0 for ix, iy in placed_interior_pillars):
                    continue
                c_obs = reg["objects"][canon_cov]["hades2_obstacle_name"]
                c_tall = reg["objects"][canon_cov].get("tallness", 260.0)
                placed_interior_pillars.append((hx, hy))
                placed_props.append((c_obs, hx, hy))
                things.append(sgb1.make_thing(
                    tid=prop_id, name=c_obs, x=hx, y=hy,
                    group="Standing", scale=round(scale_cov, 2), flip_h=flip_cov, tallness=c_tall,
                ))
                prop_id += 1
                if extra_top_canon and extra_top_canon in reg["objects"]:
                    t_obs = reg["objects"][extra_top_canon]["hades2_obstacle_name"]
                    t_tall = reg["objects"][extra_top_canon].get("tallness", 480.0)
                    placed_props.append((t_obs, hx, hy))
                    things.append(sgb1.make_thing(
                        tid=prop_id, name=t_obs, x=hx, y=hy,
                        group="Standing", scale=1.05, flip_h=flip_cov, offset_z=125.0, tallness=t_tall,
                    ))
                    prop_id += 1

            # (A2) Waist-High Mossy Small Cover Walls (Kingswood - Cover Half 1x1x1 tiles -> crisp L-shaped low walls!)
            if "Kingswood/Cover_Half" in reg["objects"]:
                ch_obs = reg["objects"]["Kingswood/Cover_Half"]["hades2_obstacle_name"]
                ch_tall = reg["objects"]["Kingswood/Cover_Half"].get("tallness", 115.0)
                placed_half: list[tuple[float, float]] = []
                chalice_xz = [
                    (d_c["pos"][0], d_c["pos"][2])
                    for d_c in ext.get("designer_props", [])
                    if "chalice" in d_c["name"].lower()
                ]
                for dp in ext.get("designer_props", []):
                    if "cover half" not in dp["name"].lower():
                        continue
                    px_h, py_h, pz_h = dp["pos"]
                    if py_h < -0.5 or py_h > 1.2:
                        continue
                    if any(math.hypot(px_h - cx_c, pz_h - cz_c) < 0.75 for cx_c, cz_c in chalice_xz):
                        continue
                    hx, hy = proj(px_h, pz_h)
                    if any(math.hypot(hx - ox, hy - oy) < 40.0 for ox, oy in placed_half):
                        continue
                    if any(math.hypot(hx - ix, hy - iy) < 55.0 for ix, iy in placed_interior_pillars):
                        continue
                    placed_half.append((hx, hy))
                    placed_interior_pillars.append((hx, hy))
                    placed_props.append((ch_obs, hx, hy))
                    things.append(sgb1.make_thing(
                        tid=prop_id, name=ch_obs, x=hx, y=hy,
                        group="Standing", scale=1.0, flip_h=(float(dp.get("yaw", 0.0)) < 0.0), tallness=ch_tall,
                    ))
                    prop_id += 1

            # (A3) Interior Non-Dither 1x1x2 Cover Full blocks (e.g., Nook central U-ruin corners, Plus exit dividers)
            if "Kingswood/Cover_Tall_Stone" in reg["objects"]:
                cf_obs = reg["objects"]["Kingswood/Cover_Tall_Stone"]["hades2_obstacle_name"]
                cf_tall = reg["objects"]["Kingswood/Cover_Tall_Stone"].get("tallness", 260.0)
                for dp in ext.get("designer_props", []):
                    dlow = dp["name"].lower()
                    if "cover full" not in dlow or "dither" in dlow:
                        continue
                    px_f, py_f, pz_f = dp["pos"]
                    if py_f < -0.2 or py_f > 1.2:
                        continue
                    if not (wmin[0] - 0.5 <= px_f <= wmax[0] + 0.5 and wmin[1] - 0.5 <= pz_f <= wmax[1] + 0.5):
                        continue
                    if any(math.hypot(px_f - cx_c, pz_f - cz_c) < 0.75 for cx_c, cz_c in chalice_xz_all):
                        continue
                    # Skip stub Cover Full blocks directly inside R_Combat's new solid Exit Wall Surround
                    if (not is_boss_arena) and (not is_intro_room) and (not is_shop_room) and (not is_postboss_room) and (not is_miniboss_arena):
                        if any(abs(px_f - ep["pos"][0]) <= 3.1 and ep["pos"][2] - 2.5 <= pz_f <= ep["pos"][2] + 1.2 for ep in ext.get("exit_portals", [])):
                            continue
                    hx, hy = proj(px_f, pz_f)
                    # Only place blocks that sit adjacent to walkable floor (not buried exterior cliff foundations)
                    if not _point_in_any_poly(hx, hy, h_polys):
                        near_e = min((_dist_to_segment(hx, hy, a[0], a[1], b[0], b[1]) for a, b in h_edges), default=999.0)
                        if near_e > 165.0:
                            continue
                    if any(math.hypot(hx - ix, hy - iy) < 55.0 for ix, iy in placed_interior_pillars):
                        continue
                    placed_interior_pillars.append((hx, hy))
                    placed_props.append((cf_obs, hx, hy))
                    things.append(sgb1.make_thing(
                        tid=prop_id, name=cf_obs, x=hx, y=hy,
                        group="Standing", scale=0.88, flip_h=(float(dp.get("yaw", 0.0)) < 0.0), tallness=cf_tall,
                    ))
                    prop_id += 1

            # DNAV interior-hole safety-net: guarantees ZERO unpopulated blocked pillar/statue cutouts!
            fallback_key = (
                "Kingswood/Gawain_Statue"
                if ("kay" in map_name.lower() and "Kingswood/Gawain_Statue" in reg["objects"])
                else ("Kingswood/Cover_Tall_Stone" if "Kingswood/Cover_Tall_Stone" in reg["objects"] else "Kingswood/Cover_Pillar")
            )
            if fallback_key in reg["objects"]:
                fb_obs = reg["objects"][fallback_key]["hades2_obstacle_name"]
                fb_tall = reg["objects"][fallback_key].get("tallness", 260.0)
                water_in_pts = [(w[0], w[2]) for w in ext.get("water_inside", [])]
                from collections import defaultdict
                adj = defaultdict(list)
                raw_edges = ext["navmesh"]["boundary_edges"]
                def _qpt(pt): return (round(pt[0], 2), round(pt[1], 2))
                for a, b in raw_edges:
                    ka, kb = _qpt(a), _qpt(b)
                    adj[ka].append(kb)
                    adj[kb].append(ka)
                visited_v = set()
                for v0 in list(adj.keys()):
                    if v0 in visited_v:
                        continue
                    comp_v = []
                    stack = [v0]
                    while stack:
                        cur = stack.pop()
                        if cur in visited_v:
                            continue
                        visited_v.add(cur)
                        comp_v.append(cur)
                        for nb in adj[cur]:
                            if nb not in visited_v:
                                stack.append(nb)
                    if len(comp_v) >= 4:
                        xs_c = [p[0] for p in comp_v]
                        zs_c = [p[1] for p in comp_v]
                        w_m = max(xs_c) - min(xs_c)
                        h_m = max(zs_c) - min(zs_c)
                        if 0.6 <= w_m <= 3.5 and 0.6 <= h_m <= 3.5:
                            px_m, pz_m = 0.5 * (min(xs_c) + max(xs_c)), 0.5 * (min(zs_c) + max(zs_c))
                            if any(math.hypot(px_m - wx, pz_m - wz) < 1.5 for wx, wz in water_in_pts):
                                continue
                            hx, hy = proj(px_m, pz_m)
                            if any(math.hypot(hx - ix, hy - iy) < 145.0 for ix, iy in placed_interior_pillars):
                                continue
                            placed_interior_pillars.append((hx, hy))
                            placed_props.append((fb_obs, hx, hy))
                            things.append(sgb1.make_thing(
                                tid=prop_id, name=fb_obs, x=hx, y=hy,
                                group="Standing", scale=1.0, flip_h=False, tallness=fb_tall,
                            ))
                            prop_id += 1

        # (B) Breakable SWORN Clay Jars (Vase - A from Level Designer m_tiles -> Groups=['Standing','Breakables'])
        vase_id = 940000
        placed_vases: list[tuple[float, float]] = []
        if "Kingswood/Vase" in reg["objects"]:
            vase_obs = reg["objects"]["Kingswood/Vase"]["hades2_obstacle_name"]
            vase_tall = reg["objects"]["Kingswood/Vase"].get("tallness", 95.0)
            for vi, vd in enumerate(ext.get("destructibles", [])):
                if "vase" not in vd.get("name", "").lower():
                    continue
                hx, hy = proj(vd["pos"][0], vd["pos"][2])
                # Guarantee every urn (including gold-urn swaps) stands cleanly inside walkable floor, never inside rocks/walls!
                edge_d = min((_dist_to_segment(hx, hy, a[0], a[1], b[0], b[1]) for a, b in h_edges), default=999.0)
                if (not _point_in_any_poly(hx, hy, h_polys)) or edge_d < 28.0:
                    cx_v, cy_v = _clamp_point_inside_navmesh((hx, hy), h_polys, h_edges, min_clearance=36.0)
                    if math.hypot(cx_v - hx, cy_v - hy) > 165.0:
                        continue
                    hx, hy = cx_v, cy_v
                if math.hypot(hx - hero_start[0], hy - hero_start[1]) < 95.0:
                    continue
                if any(math.hypot(hx - ept[0], hy - ept[1]) < 85.0 for ept in exit_pts):
                    continue
                if any(math.hypot(hx - vx, hy - vy) < 48.0 for vx, vy in placed_vases):
                    continue
                placed_vases.append((hx, hy))
                placed_props.append((vase_obs, hx, hy))
                things.append(sgb1.make_thing(
                    tid=vase_id, name=vase_obs, x=hx, y=hy,
                    groups=["Standing", "Breakables"],
                    scale=round(0.92 + (vi % 3) * 0.08, 2),
                    flip_h=(vi % 2 == 1),
                    tallness=vase_tall,
                ))
                vase_id += 1

        # (B2) Functional SWORN Floor Traps (Spike Traps -> LayerFlag=2 Unit in ['Terrain_Decor_01', 'Traps'])
        trap_id = 945000
        placed_traps: list[tuple[float, float]] = []
        if "Kingswood/Spike_Trap" in reg["objects"] and ext.get("traps"):
            trap_obs = reg["objects"]["Kingswood/Spike_Trap"]["hades2_obstacle_name"]
            for tr in ext["traps"]:
                if "spike" not in tr.get("name", "").lower() and "spike" not in tr.get("sworn_key", "").lower():
                    continue
                hx, hy = proj(tr["pos"][0], tr["pos"][2])
                if not _point_in_any_poly(hx, hy, h_polys):
                    hx, hy = _clamp_point_inside_navmesh((hx, hy), h_polys, h_edges, min_clearance=55.0)
                if any(math.hypot(hx - ox, hy - oy) < 120.0 for ox, oy in placed_traps):
                    continue
                placed_traps.append((hx, hy))
                placed_props.append((trap_obs, hx, hy))
                things.append(sgb1.make_thing(
                    tid=trap_id, name=trap_obs, x=hx, y=hy,
                    groups=["Terrain_Decor_01", "Traps"],
                    scale=1.0, layer_flag=2,
                ))
                trap_id += 1

        # (B3) Functional SWORN Explosive Barrels (FireBarrel Unit -> LayerFlag=2 in ['Standing'])
        placed_barrels: list[tuple[float, float]] = []
        if "Kingswood/Explosive_Barrel" in reg["objects"] and ext.get("traps"):
            barrel_obs = reg["objects"]["Kingswood/Explosive_Barrel"]["hades2_obstacle_name"]
            for tr in ext["traps"]:
                t_low = (tr.get("name", "") + " " + tr.get("sworn_key", "")).lower()
                if "barrel" not in t_low and "explos" not in t_low:
                    continue
                hx, hy = proj(tr["pos"][0], tr["pos"][2])
                edge_d = min((_dist_to_segment(hx, hy, a[0], a[1], b[0], b[1]) for a, b in h_edges), default=999.0)
                if (not _point_in_any_poly(hx, hy, h_polys)) or edge_d < 36.0:
                    cx_b, cy_b = _clamp_point_inside_navmesh((hx, hy), h_polys, h_edges, min_clearance=48.0)
                    if math.hypot(cx_b - hx, cy_b - hy) > 190.0:
                        continue
                    hx, hy = cx_b, cy_b
                if math.hypot(hx - hero_start[0], hy - hero_start[1]) < 110.0:
                    continue
                if any(math.hypot(hx - ept[0], hy - ept[1]) < 110.0 for ept in exit_pts):
                    continue
                if any(math.hypot(hx - ox, hy - oy) < 85.0 for ox, oy in placed_barrels):
                    continue
                placed_barrels.append((hx, hy))
                placed_props.append((barrel_obs, hx, hy))
                things.append(sgb1.make_thing(
                    tid=trap_id, name=barrel_obs, x=hx, y=hy,
                    groups=["Standing"],
                    scale=1.0, layer_flag=2,
                ))
                trap_id += 1

        # (B4) Functional SWORN Two-Part Arrow Traps (Floor Pressure Pads + Linked Stone Skull Shooter Blocks!)
        placed_arrow_traps: list[tuple[float, float]] = []
        placed_arrow_shooters: list[tuple[float, float]] = []
        if "Kingswood/Arrow_Trap" in reg["objects"] and ext.get("traps"):
            arrow_obs = reg["objects"]["Kingswood/Arrow_Trap"]["hades2_obstacle_name"]
            shooter_base = reg["objects"].get("Kingswood/Arrow_Shooter", {}).get("hades2_obstacle_name", "SwornProp_Kingswood_ArrowShooter")
            shooter_tall = reg["objects"].get("Kingswood/Arrow_Shooter", {}).get("tallness", 210.0)
            arrow_group_idx = 0
            for tr in ext["traps"]:
                t_low = (tr.get("name", "") + " " + tr.get("sworn_key", "")).lower()
                if "arrow" not in t_low or "ballista" in t_low:
                    continue
                # Encode exact Unity Arrow Trap parent-child group into deterministic ThingId ranges:
                #   Trigger pads: 946000 + group*100 + 0..49
                #   Shooters:     946050 + group*100 + 0..49
                # Eliminates cross-talk on tight arenas (e.g., Kingswood - Plus) with zero extra files!
                base_gid = 946000 + arrow_group_idx * 100
                tg_placed_in_grp = 0
                sh_placed_in_grp = 0
                # 1. Place every Trigger pressure plate on the walkable floor
                trig_list = tr.get("triggers") or [{"pos": tr["pos"]}]
                for tg in trig_list:
                    hx, hy = proj(tg["pos"][0], tg["pos"][2])
                    if not _point_in_any_poly(hx, hy, h_polys):
                        hx, hy = _clamp_point_inside_navmesh((hx, hy), h_polys, h_edges, min_clearance=55.0)
                    if any(math.hypot(hx - ox, hy - oy) < 110.0 for ox, oy in placed_arrow_traps):
                        continue
                    placed_arrow_traps.append((hx, hy))
                    placed_props.append((arrow_obs, hx, hy))
                    things.append(sgb1.make_thing(
                        tid=base_gid + tg_placed_in_grp, name=arrow_obs, x=hx, y=hy,
                        groups=["Terrain_Decor_01", "Traps"],
                        scale=1.0, layer_flag=2,
                    ))
                    tg_placed_in_grp += 1
                # 2. Place every linked Stone Skull Arrow Shooter block at its exact SWORN wall/edge coordinate & facing!
                for sh in tr.get("shooters", []):
                    sx, sz = sh["pos"][0], sh["pos"][2]
                    syaw_rad = math.radians(float(sh.get("yaw", 0.0)))
                    hx, hy = proj(sx, sz)
                    hx2, hy2 = proj(sx + math.sin(syaw_rad), sz + math.cos(syaw_rad))
                    ddx, ddy = hx2 - hx, hy2 - hy
                    if ddx >= 0 and ddy >= 0:
                        d_tag = "SE"
                    elif ddx < 0 and ddy < 0:
                        d_tag = "NW"
                    elif ddx < 0 and ddy >= 0:
                        d_tag = "SW"
                    else:
                        d_tag = "NE"
                    if any(math.hypot(hx - ox, hy - oy) < 42.0 for ox, oy in placed_arrow_shooters):
                        continue
                    placed_arrow_shooters.append((hx, hy))
                    sh_name = f"{shooter_base}_{d_tag}"
                    placed_props.append((sh_name, hx, hy))
                    things.append(sgb1.make_thing(
                        tid=base_gid + 50 + sh_placed_in_grp, name=sh_name, x=hx, y=hy,
                        group="Standing", scale=1.0, flip_h=False, tallness=shooter_tall,
                    ))
                    sh_placed_in_grp += 1
                arrow_group_idx += 1

        # (C) Crisp SWORN Floor Grass Blades (exact designer Grass tiles, or static_props Grass when tiles absent!)
        grass_pts: list[tuple[float, float]] = []
        if "Kingswood/Grass" in reg["objects"]:
            gr_obs = reg["objects"]["Kingswood/Grass"]["hades2_obstacle_name"]
            grass_src = ext.get("grass_tufts") or [
                sp for sp in ext.get("static_props", [])
                if sp.get("sworn_key", "").lower() == "kingswood/grass" and -0.4 <= sp["pos"][1] <= 1.2
            ]
            for gi, gt in enumerate(grass_src):
                hx, hy = proj(gt["pos"][0], gt["pos"][2])
                if hx < min(xs_all) - 450 or hx > max(xs_all) + 450 or hy < min(ys_all) - 350 or hy > max(ys_all) + 350:
                    continue
                if any(math.hypot(hx - gx, hy - gy) < 42.0 for gx, gy in grass_pts):
                    continue
                grass_pts.append((hx, hy))
                placed_props.append((gr_obs, hx, hy))
                g_sc = round(0.84 + (gi % 4) * 0.11, 2)
                things.append(sgb1.make_thing(
                    tid=prop_id, name=gr_obs, x=hx, y=hy,
                    group="Standing", scale=g_sc, flip_h=(gi % 2 == 1), tallness=30.0,
                ))
                prop_id += 1

        # (D) Level Designer Perimeter Architecture:
        #     - Continuous 2-tier Stone Slope carved retaining walls along NW/NE/entrance edges (sealing the wall between arches!)
        #     - Solid mossy masonry infill wall panels behind consecutive NW wall arches
        #     - Pillar Connector capstone blocks between arches
        #     - Arched mossy SE balustrade railing along the SE parapet
        #     - Elevated Chalices, Exit-Framing Stone Pillars, Tall NW Arches, SE Broken Pillar, Bushes
        wb_min = ext.get("walkable_xz_bounds", {}).get("min", [-5.0, -25.0])
        wb_max = ext.get("walkable_xz_bounds", {}).get("max", [10.0, 5.0])

        # Pre-pair Chalice tiles with any underlying Stone Pillar Lg (even when pos.y == -1.0!)
        # into unified 3D Stone_Pillar_Chalice sprites so chalices NEVER hover and NEVER clip into pillars!
        consumed_pillar_lg_idxs: set[int] = set()
        consumed_chalice_idxs: set[int] = set()
        all_dps = ext.get("designer_props", [])
        if is_intro_room:
            planter_centers = []

        # Pre-pair Manor Armor Display corner shrine (e.g. Plus top corner) with its underlying Stone Pillar Lg!
        shrine_positions: list[tuple[float, float]] = []
        if "Kingswood/Corner_Knight_Shrine" in reg["objects"]:
            shrine_obs = reg["objects"]["Kingswood/Corner_Knight_Shrine"]["hades2_obstacle_name"]
            shrine_tall = reg["objects"]["Kingswood/Corner_Knight_Shrine"].get("tallness", 620.0)
            for sp in ext.get("static_props", []):
                if "corner_knight_shrine" not in sp.get("sworn_key", "").lower():
                    continue
                sx_k, _, sz_k = sp["pos"]
                best_p = None
                best_d = 1.95
                for idx_p, d_p in enumerate(all_dps):
                    if idx_p in consumed_pillar_lg_idxs:
                        continue
                    if "stone pillar lg" in d_p["name"].lower() and "dither" not in d_p["name"].lower():
                        d_xz = math.hypot(d_p["pos"][0] - sx_k, d_p["pos"][2] - sz_k)
                        if d_xz < best_d:
                            best_d = d_xz
                            best_p = (idx_p, d_p)
                if best_p is not None:
                    consumed_pillar_lg_idxs.add(best_p[0])
                    ax_k, az_k = best_p[1]["pos"][0], best_p[1]["pos"][2]
                else:
                    ax_k, az_k = sx_k, sz_k
                shrine_positions.append((ax_k, az_k))
                hx_k, hy_k = proj(ax_k, az_k)
                placed_props.append((shrine_obs, hx_k, hy_k))
                things.append(sgb1.make_thing(
                    tid=prop_id, name=shrine_obs, x=hx_k, y=hy_k,
                    group="Standing", scale=1.0, flip_h=False, tallness=shrine_tall,
                ))
                prop_id += 1
        if not is_intro_room and "Kingswood/Stone_Pillar_Chalice" in reg["objects"]:
            spc_obs = reg["objects"]["Kingswood/Stone_Pillar_Chalice"]["hades2_obstacle_name"]
            spc_tall = reg["objects"]["Kingswood/Stone_Pillar_Chalice"].get("tallness", 420.0)
            cp_obs_u = reg["objects"].get("Kingswood/Cover_Pillar", {}).get("hades2_obstacle_name", "SwornProp_Kingswood_CoverPillar")
            cp_tall_u = reg["objects"].get("Kingswood/Cover_Pillar", {}).get("tallness", 260.0)
            stone_lg_list = [
                (idx_p, d_p) for idx_p, d_p in enumerate(all_dps)
                if "stone pillar lg" in d_p["name"].lower() and "dither" not in d_p["name"].lower()
            ]
            for idx_c, d_c in enumerate(all_dps):
                clow = d_c["name"].lower()
                if not ("pillar connector" in clow and "chalice" in clow):
                    continue
                cx_w, cy_w, cz_w = d_c["pos"]
                hx_c, hy_c = proj(cx_w, cz_w)
                if hx_c < min(xs_all) - 950 or hx_c > max(xs_all) + 950 or hy_c < min(ys_all) - 650 or hy_c > max(ys_all) + 650:
                    continue
                # Find any Stone Pillar Lg directly underneath this chalice (regardless of y=-1..0!)
                match_p = None
                best_d = 1.05
                for idx_p, d_p in stone_lg_list:
                    if idx_p in consumed_pillar_lg_idxs:
                        continue
                    dist_xz = math.hypot(d_p["pos"][0] - cx_w, d_p["pos"][2] - cz_w)
                    if dist_xz < best_d:
                        best_d = dist_xz
                        match_p = (idx_p, d_p)
                if match_p is not None:
                    idx_p, d_p = match_p
                    consumed_pillar_lg_idxs.add(idx_p)
                    consumed_chalice_idxs.add(idx_c)
                    hx_p, hy_p = proj(d_p["pos"][0], d_p["pos"][2])
                    if not any(op == spc_obs and math.hypot(hx_p - ox, hy_p - oy) < 90.0 for op, ox, oy in placed_props):
                        placed_props.append((spc_obs, hx_p, hy_p))
                        things.append(sgb1.make_thing(
                            tid=prop_id, name=spc_obs, x=hx_p, y=hy_p,
                            group="Standing", scale=1.08, flip_h=False, tallness=spc_tall,
                        ))
                        prop_id += 1
                elif "sm chalice" in clow and cy_w >= 1.5 and "Kingswood/Cover_Pillar" in reg["objects"]:
                    # Small brazier standing on a 1x1 cover block (e.g., Barracks interior Cover+Chalice):
                    # use unified 3D Cover_Pillar so it never floats!
                    consumed_chalice_idxs.add(idx_c)
                    if not any(math.hypot(hx_c - ox, hy_c - oy) < 70.0 for _, ox, oy in placed_props if _ == cp_obs_u):
                        placed_props.append((cp_obs_u, hx_c, hy_c))
                        things.append(sgb1.make_thing(
                            tid=prop_id, name=cp_obs_u, x=hx_c, y=hy_c,
                            group="Standing", scale=1.0, flip_h=False, tallness=cp_tall_u,
                        ))
                        prop_id += 1

        nw_arches = []
        for idx_dp, dp in enumerate(all_dps):
            if idx_dp in consumed_pillar_lg_idxs or idx_dp in consumed_chalice_idxs:
                continue
            dlow = dp["name"].lower()
            canon = None
            elev_z = 0.0
            scale_ov = 1.0
            flip_ov = False
            min_sep_ov = None
            if ("pillar connector lg chalice" in dlow) or (not is_intro_room and "pillar connector" in dlow and "chalice" in dlow):
                canon = "Kingswood/Chalice_Lg"
                # Only lift in R_Intro_01 (where StonePillarLg + ChaliceLg are separate); in all other rooms
                # StonePillarLg+Chalice are unified above, so remaining Chalices sit flush on baked pedestals!
                elev_z = (110.0 if dp["pos"][1] >= 2.2 else 0.0) if is_intro_room else 0.0
                scale_ov = 1.04
            elif "pillar connector sm shadow" in dlow:
                canon = "Kingswood/Pillar_Connector"
                elev_z = 118.0  # Carved capstone block seated atop the NW retaining wall between arches!
                scale_ov = 1.08
                min_sep_ov = 80.0
            elif "stone slope" in dlow:
                # Place continuous carved Celtic-swirl retaining wall blocks along NW wall & NE/entrance edges!
                px_w, py_w, pz_w = dp["pos"]
                if is_intro_room:
                    if px_w > 10.2 or px_w < -5.0 or pz_w > 6.5:
                        continue
                    is_ne_wall = abs(float(dp.get("yaw", 0.0))) < 45.0
                    canon = "Kingswood/Stone_Slope_NE" if is_ne_wall else "Kingswood/Stone_Slope_NW"
                    elev_z = 78.0 if (not is_ne_wall and px_w >= 9.0 and py_w >= -0.2) else 0.0
                else:
                    if px_w > wb_max[0] + 2.8 or px_w < wb_min[0] - 2.2 or pz_w > wb_max[1] + 5.0 or pz_w < wb_min[1] - 3.5:
                        continue
                    dyaw = abs(float(dp.get("yaw", 0.0)))
                    is_ne_wall = (dyaw < 45.0 or dyaw > 135.0)
                    canon = "Kingswood/Stone_Slope_NE" if is_ne_wall else "Kingswood/Stone_Slope_NW"
                    elev_z = 78.0 if (not is_ne_wall and px_w >= wb_max[0] + 0.8 and py_w >= -0.2) else 0.0
                scale_ov = 1.08 if is_intro_room else 1.34
                min_sep_ov = 58.0 if is_intro_room else 45.0  # Pack continuously every 1.0m with zero water slits!
            elif "railing straight" in dlow:
                if "dither" in dlow and any(math.hypot(dp["pos"][0] - cx_pl, dp["pos"][2] - cz_pl) <= 1.75 for cx_pl, cz_pl in planter_centers):
                    continue
                canon = "Kingswood/Railing_SE"
                dyaw = abs(float(dp.get("yaw", 0.0)))
                if not is_intro_room:
                    flip_ov = (dyaw < 45.0 or dyaw > 135.0)
                    if dp["pos"][1] >= 0.8:
                        elev_z = min(85.0, dp["pos"][1] * 38.0)
                scale_ov = 1.02 if is_intro_room else 1.24
                min_sep_ov = 95.0 if is_intro_room else 42.0  # Every 1.0m railing segment (77.8px) stays continuous!
            elif "stone pillar lg" in dlow and dp["pos"][1] >= -0.5:
                canon = "Kingswood/Stone_Pillar_Lg"
                scale_ov = 1.15
            elif "arch lg full" in dlow:
                canon = "Kingswood/Arch_Lg_Full"
                scale_ov = 1.05
                dyaw = abs(float(dp.get("yaw", 0.0)))
                if is_intro_room or (45.0 <= dyaw <= 135.0):
                    nw_arches.append(dp["pos"])
                else:
                    flip_ov = True
            elif "arch lg broken b" in dlow:
                canon = "Kingswood/Arch_Broken_B"
                scale_ov = 1.05
                flip_ov = (dp["pos"][0] < 0) if is_intro_room else (abs(float(dp.get("yaw", 0.0))) < 45.0 or abs(float(dp.get("yaw", 0.0))) > 135.0)
                if is_intro_room:
                    if dp["pos"][0] > 5.0:
                        nw_arches.append(dp["pos"])
                elif 45.0 <= abs(float(dp.get("yaw", 0.0))) <= 135.0:
                    nw_arches.append(dp["pos"])
            elif "arch lg broken c" in dlow:
                canon = "Kingswood/Arch_Broken_C"
                scale_ov = 1.12
            elif "bush" in dlow and dp["pos"][1] >= -0.5:
                canon = "Kingswood/Bush"
                scale_ov = max(0.75, min(1.30, sum(dp["scale"]) / 3.0))
                flip_ov = (dp["yaw"] < 0)
            if not canon or canon not in reg["objects"]:
                continue

            hx, hy = proj(dp["pos"][0], dp["pos"][2])
            if hx < min(xs_all) - 950 or hx > max(xs_all) + 950 or hy < min(ys_all) - 650 or hy > max(ys_all) + 650:
                continue
            obs_name = reg["objects"][canon]["hades2_obstacle_name"]
            min_sep = min_sep_ov if min_sep_ov is not None else (75.0 if canon == "Kingswood/Bush" else 95.0)
            if any(op == obs_name and math.hypot(hx - ox, hy - oy) < min_sep for op, ox, oy in placed_props):
                continue
            placed_props.append((obs_name, hx, hy))
            things.append(sgb1.make_thing(
                tid=prop_id, name=obs_name, x=hx, y=hy,
                group="Standing", scale=round(scale_ov, 2),
                flip_h=flip_ov, offset_z=round(elev_z, 1),
                tallness=reg["objects"][canon].get("tallness", 280.0),
            ))
            prop_id += 1

        # Solid mossy stone masonry wall panels sealing every span between consecutive NW wall arches!
        if nw_arches and "Kingswood/Arch_Wall_Infill" in reg["objects"]:
            infill_obs = reg["objects"]["Kingswood/Arch_Wall_Infill"]["hades2_obstacle_name"]
            infill_tall = reg["objects"]["Kingswood/Arch_Wall_Infill"].get("tallness", 520.0)
            nw_arches_sorted = sorted(nw_arches, key=lambda a: a[2])
            infill_world_pts = []
            # Span midpoint between every consecutive arch + end span toward corner pier
            for ai in range(len(nw_arches_sorted) - 1):
                a0, a1 = nw_arches_sorted[ai], nw_arches_sorted[ai + 1]
                if abs(a1[2] - a0[2]) <= 6.5:
                    infill_world_pts.append((0.5 * (a0[0] + a1[0]) + 0.55, 0.5 * (a0[2] + a1[2])))
            # Also seal behind each arch & the short wall segment from the last arch to the NW corner pier
            for a0 in nw_arches_sorted:
                infill_world_pts.append((a0[0] + 0.65, a0[2]))
            for wx_i, wz_i in infill_world_pts:
                hx, hy = proj(wx_i, wz_i)
                # Never let an NW Arch_Wall_Infill overlap or obscure an NE ExitDoor opening!
                if any(math.hypot(hx - ept[0], hy - ept[1]) < 255.0 for ept in exit_pts):
                    continue
                if any(op == infill_obs and math.hypot(hx - ox, hy - oy) < 130.0 for op, ox, oy in placed_props):
                    continue
                placed_props.append((infill_obs, hx, hy))
                things.append(sgb1.make_thing(
                    tid=prop_id, name=infill_obs, x=hx, y=hy,
                    group="Standing", scale=1.02, flip_h=False,
                    offset_z=45.0, tallness=infill_tall,
                ))
                prop_id += 1

        # Solid stone doorway jamb pillars & backing masonry walls framing BOTH sides of every non-Boss Exit Door
        # (matching SWORN's recessed exit wall facade so doors never look freestanding with open side gaps!)
        if is_shop_room and ext.get("exit_portals"):
            # Grand Gothic Exit Arches (MESH_ShopTower_EXIT), connecting stone walls, heavy piers,
            # animated wall torches, AND bottom railing-intersection corner pillars crowned by animated roaring braziers!
            swall_obs = reg["objects"].get("Kingswood/Shop_Exit_Wall", {}).get("hades2_obstacle_name")
            swall_tall = reg["objects"].get("Kingswood/Shop_Exit_Wall", {}).get("tallness", 540.0)
            stower_obs = reg["objects"].get("Kingswood/Shop_Tower_Arch", {}).get("hades2_obstacle_name")
            stower_tall = reg["objects"].get("Kingswood/Shop_Tower_Arch", {}).get("tallness", 580.0)
            spil_obs = reg["objects"].get("Kingswood/Shop_Pillar", {}).get("hades2_obstacle_name")
            spil_tall = reg["objects"].get("Kingswood/Shop_Pillar", {}).get("tallness", 390.0)
            scpil_obs = reg["objects"].get("Kingswood/Shop_Corner_Pillar", {}).get("hades2_obstacle_name")
            scpil_tall = reg["objects"].get("Kingswood/Shop_Corner_Pillar", {}).get("tallness", 260.0)
            sbrz_obs = reg["objects"].get("Kingswood/Shop_Brazier", {}).get("hades2_obstacle_name")
            sbrz_tall = reg["objects"].get("Kingswood/Shop_Brazier", {}).get("tallness", 220.0)
            storch_obs = reg["objects"].get("Kingswood/Shop_Wall_Torch", {}).get("hades2_obstacle_name")
            storch_tall = reg["objects"].get("Kingswood/Shop_Wall_Torch", {}).get("tallness", 360.0)

            # 1. Grand Gothic Crenellated Exit Arch Towers wrapping BOTH exit bays (2.5 & -2.5, Z = -22.25)
            if stower_obs:
                for tx_tw in (2.50, -2.50):
                    hx_tw, hy_tw = proj(tx_tw, -22.25)
                    placed_props.append((stower_obs, hx_tw, hy_tw))
                    things.append(sgb1.make_thing(
                        tid=prop_id, name=stower_obs, x=hx_tw, y=hy_tw,
                        group="Standing", scale=1.06, flip_h=False, tallness=stower_tall,
                    ))
                    prop_id += 1

            # 2. Continuous connecting dark gothic masonry walls across the entire NE facade (behind & between arches!)
            if swall_obs:
                wall_xs = [5.35, 4.25, 0.00, -4.65, -5.60] + ([-2.50] if len(exit_pts) == 1 else [])
                for wx_fw in wall_xs:
                    hx_w, hy_w = proj(wx_fw, -21.95)
                    if not any(op == swall_obs and math.hypot(hx_w - ox, hy_w - oy) < 88.0 for op, ox, oy in placed_props):
                        placed_props.append((swall_obs, hx_w, hy_w))
                        things.append(sgb1.make_thing(
                            tid=prop_id, name=swall_obs, x=hx_w, y=hy_w,
                            group="Standing", scale=1.06, flip_h=False, tallness=swall_tall,
                        ))
                        prop_id += 1

            # 3. Heavy stone doorway jamb piers cleanly separating & flanking the gothic arches
            if spil_obs:
                for px_jb in (4.70, 0.00, -4.80):
                    px_j, py_j = proj(px_jb, -21.45)
                    if not any(op == spil_obs and math.hypot(px_j - ox, py_j - oy) < 95.0 for op, ox, oy in placed_props):
                        placed_props.append((spil_obs, px_j, py_j))
                        things.append(sgb1.make_thing(
                            tid=prop_id, name=spil_obs, x=px_j, y=py_j,
                            group="Standing", scale=1.18, flip_h=False, tallness=spil_tall,
                        ))
                        prop_id += 1

            # 4. Animated flanking gothic wall sconces at SWORN's exact Shop Wall Torch coords ([5.18, -21.29] & [-5.48, -21.30])
            if storch_obs:
                for tx_s, tz_s in [(5.18, -21.29), (-5.48, -21.30)]:
                    hx_t, hy_t = proj(tx_s, tz_s)
                    placed_props.append((storch_obs, hx_t, hy_t))
                    things.append(sgb1.make_thing(
                        tid=prop_id, name=storch_obs, x=hx_t, y=hy_t,
                        group="Standing", scale=1.08, offset_z=125.0, tallness=storch_tall,
                    ))
                    prop_id += 1

            # 5. Bottom Railing-Intersection Octagonal Stone Pillars (exact SWORN Shop - Pillars coords!)
            #    PLUS roaring 10-frame animated Shop Braziers perched squarely atop the 5 brazier pillars!
            bottom_pillar_specs = [
                # (wx, wz, has_brazier, pillar_scale)
                ( 1.66, -8.96, False, 1.15),  # Iconic tall octagonal inner corner pillar in R_Shop_SWORN!
                ( 2.22, -4.00, True,  1.05),
                (-5.48, -9.39, True,  1.05),
                (13.49, -2.62, True,  1.05),
                ( 2.22,  4.54, True,  1.05),
                (13.87,  4.54, True,  1.05),
            ]
            for bx_p, bz_p, has_brz, p_sc in bottom_pillar_specs:
                hx_p, hy_p = proj(bx_p, bz_p)
                if scpil_obs:
                    placed_props.append((scpil_obs, hx_p, hy_p))
                    things.append(sgb1.make_thing(
                        tid=prop_id, name=scpil_obs, x=hx_p, y=hy_p,
                        group="Standing", scale=p_sc, flip_h=False, tallness=scpil_tall,
                    ))
                    prop_id += 1
                if has_brz and sbrz_obs:
                    placed_props.append((sbrz_obs, hx_p, hy_p))
                    things.append(sgb1.make_thing(
                        tid=prop_id, name=sbrz_obs, x=hx_p, y=hy_p + 2.0,
                        group="Standing", scale=1.08, offset_z=92.0, tallness=sbrz_tall,
                    ))
                    prop_id += 1
        elif (not is_boss_arena) and (not is_intro_room) and (not is_postboss_room) and (not is_miniboss_arena) and ext.get("exit_portals"):
            # Continuous NE-aligned mossy Kingswood stone fortress walls & piers surrounding EVERY R_Combat Exit Door!
            ew_panel_obs = reg["objects"].get("Kingswood/Exit_Wall_Panel", {}).get("hades2_obstacle_name")
            ew_panel_tall = reg["objects"].get("Kingswood/Exit_Wall_Panel", {}).get("tallness", 540.0)
            ew_pier_obs = reg["objects"].get("Kingswood/Exit_Wall_Pier", {}).get("hades2_obstacle_name")
            ew_pier_tall = reg["objects"].get("Kingswood/Exit_Wall_Pier", {}).get("tallness", 520.0)
            ex_list = list(ext["exit_portals"])

            def _place_exit_wall(obs_n, wx_e, wz_e, tall_e, sc_e=1.0, sep_e=85.0):
                nonlocal prop_id
                if not obs_n:
                    return
                hx_e, hy_e = proj(wx_e, wz_e)
                if any(op == obs_n and math.hypot(hx_e - ox, hy_e - oy) < sep_e for op, ox, oy in placed_props):
                    return
                placed_props.append((obs_n, hx_e, hy_e))
                things.append(sgb1.make_thing(
                    tid=prop_id, name=obs_n, x=hx_e, y=hy_e,
                    group="Standing", scale=round(sc_e, 2), flip_h=False, tallness=tall_e,
                ))
                prop_id += 1

            # 1. Behind every exit door + outer flanking jamb piers & continuous shoulder masonry walls
            for ep in ex_list:
                epx, epz = ep["pos"][0], ep["pos"][2]
                # Solid mossy stone wall directly behind door (epz - 0.45 sits flush on floor & sorts strictly behind door!)
                _place_exit_wall(ew_panel_obs, epx, epz - 0.45, ew_panel_tall, sc_e=1.06, sep_e=80.0)
                has_plus_x_sib = any(
                    ep2 is not ep and abs(ep2["pos"][2] - epz) < 1.5 and 0.5 < (ep2["pos"][0] - epx) <= 9.5
                    for ep2 in ex_list
                )
                has_minus_x_sib = any(
                    ep2 is not ep and abs(ep2["pos"][2] - epz) < 1.5 and 0.5 < (epx - ep2["pos"][0]) <= 9.5
                    for ep2 in ex_list
                )
                if not has_plus_x_sib:
                    _place_exit_wall(ew_pier_obs, epx + 2.05, epz - 0.25, ew_pier_tall, sc_e=1.02, sep_e=80.0)
                    _place_exit_wall(ew_panel_obs, epx + 3.55, epz - 0.48, ew_panel_tall, sc_e=1.04, sep_e=80.0)
                if not has_minus_x_sib:
                    _place_exit_wall(ew_pier_obs, epx - 2.05, epz - 0.25, ew_pier_tall, sc_e=1.02, sep_e=80.0)
                    _place_exit_wall(ew_panel_obs, epx - 3.55, epz - 0.48, ew_panel_tall, sc_e=1.04, sep_e=80.0)

            # 2. Seamless mossy stone divider wall & central pier between twin doors sharing an NE wall
            for i_e in range(len(ex_list)):
                for j_e in range(i_e + 1, len(ex_list)):
                    x1, z1 = ex_list[i_e]["pos"][0], ex_list[i_e]["pos"][2]
                    x2, z2 = ex_list[j_e]["pos"][0], ex_list[j_e]["pos"][2]
                    if abs(z1 - z2) >= 1.5:
                        continue
                    gap = abs(x1 - x2)
                    if not (3.5 <= gap <= 9.5):
                        continue
                    x_hi, x_lo = max(x1, x2), min(x1, x2)
                    x_mid = 0.5 * (x_hi + x_lo)
                    z_avg = 0.5 * (z1 + z2)
                    _place_exit_wall(ew_panel_obs, x_mid, z_avg - 0.48, ew_panel_tall, sc_e=1.06, sep_e=75.0)
                    if gap <= 6.4:
                        _place_exit_wall(ew_pier_obs, x_mid, z_avg - 0.20, ew_pier_tall, sc_e=1.06, sep_e=75.0)
                    else:
                        _place_exit_wall(ew_pier_obs, x_hi - 2.05, z_avg - 0.25, ew_pier_tall, sc_e=1.02, sep_e=75.0)
                        _place_exit_wall(ew_pier_obs, x_lo + 2.05, z_avg - 0.25, ew_pier_tall, sc_e=1.02, sep_e=75.0)
                        _place_exit_wall(ew_panel_obs, x_mid, z_avg - 0.46, ew_panel_tall, sc_e=1.06, sep_e=75.0)
                        if gap >= 7.5:
                            _place_exit_wall(ew_panel_obs, x_mid + 1.35, z_avg - 0.48, ew_panel_tall, sc_e=1.02, sep_e=70.0)
                            _place_exit_wall(ew_panel_obs, x_mid - 1.35, z_avg - 0.48, ew_panel_tall, sc_e=1.02, sep_e=70.0)

        # (E) Scene Static Geometry: Towering NW Bell Area, Gawain Chapel Architecture (Sunstone, Pillars,
        #     Gothic Railings, Stained-Glass Windows, Cathedral Arches), Banners, Pine Trees, Foreground Canopy!
        for p in ext.get("static_props", []):
            sk = p["sworn_key"].lower()
            pl_low = p.get("path", "").lower()
            canon = None
            elev_z = 0.0
            scale_ov = None
            group_ov = "Standing"
            allow_below_zero = False
            allow_inside_navmesh = False
            min_sep_ov = None

            if "shop_sunstone" in sk or "shop - sun stone" in pl_low:
                canon = "Kingswood/Shop_SunStone"
                group_ov = "Terrain_Decor_01"
                allow_below_zero = True
                allow_inside_navmesh = True
                scale_ov = 1.0
                min_sep_ov = 200.0
            elif "sunstone" in sk or "sunstone" in pl_low:
                canon = "Kingswood/Gawain_Sunstone"
                group_ov = "Terrain_Decor_01"
                allow_below_zero = True
                allow_inside_navmesh = True
                scale_ov = 1.0
                min_sep_ov = 200.0
            elif "rose_wall" in sk or "rose wall" in pl_low:
                py_rw = p["pos"][1]
                if -1.5 <= py_rw <= 2.5:
                    is_nw_axis = abs(float(p.get("yaw", 0.0))) > 45.0 and abs(float(p.get("yaw", 0.0))) < 135.0
                    canon = "Kingswood/Rose_Wall_NW" if is_nw_axis else "Kingswood/Rose_Wall_NE"
                    allow_below_zero = True
                    scale_ov = 1.04
                    min_sep_ov = 110.0
            elif "rose_ivy" in sk or "rose ivy" in pl_low:
                if -1.0 <= p["pos"][1] <= 3.0:
                    canon = "Kingswood/Rose_Ivy"
                    allow_below_zero = True
                    scale_ov = 0.95
                    min_sep_ov = 115.0
            elif is_miniboss_arena and ("questing_beast_egg" in sk or "questing beast egg" in pl_low):
                if -0.5 <= p["pos"][1] <= 1.5:
                    canon = "Kingswood/QB_Egg"
                    allow_below_zero = True
                    allow_inside_navmesh = True
                    scale_ov = 0.92
                    min_sep_ov = 68.0
            elif is_miniboss_arena and ("round_cage" in sk or "round cage" in pl_low):
                if -2.5 <= p["pos"][1] <= 7.0:
                    canon = "Kingswood/Round_Cage"
                    allow_below_zero = True
                    elev_z = max(0.0, p["pos"][1] * 24.0) if p["pos"][1] > 0.5 else 0.0
                    scale_ov = 1.05
                    min_sep_ov = 110.0
            elif is_miniboss_arena and ("square_cage_wide" in sk or "square cage - wide" in pl_low):
                if -1.5 <= p["pos"][1] <= 3.0:
                    canon = "Kingswood/Square_Cage_Wide"
                    allow_below_zero = True
                    scale_ov = 1.04
                    min_sep_ov = 115.0
            elif is_miniboss_arena and ("square_cage" in sk or "square cage" in pl_low):
                if -1.5 <= p["pos"][1] <= 3.0:
                    canon = "Kingswood/Square_Cage"
                    allow_below_zero = True
                    scale_ov = 1.00
                    min_sep_ov = 95.0
            elif is_miniboss_arena and ("stalagmite" in sk or "stalagmite" in pl_low):
                if -2.5 <= p["pos"][1] <= 2.5:
                    canon = "Kingswood/Stalagmite"
                    allow_below_zero = True
                    scale_ov = 1.02
                    min_sep_ov = 118.0
            elif is_miniboss_arena and ("bear_skull" in sk or "bear skull" in pl_low):
                if -1.0 <= p["pos"][1] <= 2.0:
                    canon = "Kingswood/Bear_Skull"
                    allow_below_zero = True
                    scale_ov = 1.00
                    min_sep_ov = 90.0
            elif is_miniboss_arena and ("moose_skull" in sk or "moose skull" in pl_low):
                if -1.0 <= p["pos"][1] <= 2.0:
                    canon = "Kingswood/Moose_Skull"
                    allow_below_zero = True
                    scale_ov = 1.02
                    min_sep_ov = 90.0
            elif is_miniboss_arena and ("rib_cage" in sk or "rib cage" in pl_low):
                if -1.0 <= p["pos"][1] <= 2.0:
                    canon = "Kingswood/Rib_Cage"
                    allow_below_zero = True
                    scale_ov = 1.06
                    min_sep_ov = 110.0
            elif is_miniboss_arena and ("big_rib" in sk or "big rib" in pl_low):
                if -1.0 <= p["pos"][1] <= 2.0:
                    canon = "Kingswood/Big_Rib"
                    allow_below_zero = True
                    scale_ov = 0.96
                    min_sep_ov = 85.0
            elif (is_miniboss_arena or is_postboss_room) and ("briar_root" in sk or "briar root" in pl_low):
                # On Wirral Rest, suppress submerged pond briars (X > 3.5) so only bottom-wall twilight briars appear!
                if -3.5 <= p["pos"][1] <= 2.5 and (not is_postboss_room or p["pos"][0] <= 3.5):
                    canon = "Kingswood/Briar_Root_Coil"
                    allow_below_zero = True
                    scale_ov = 1.24 if is_postboss_room else 1.08
                    min_sep_ov = 125.0
            elif is_postboss_room and ("rest_longgrass" in sk):
                canon = "Kingswood/Rest_LongGrass"
                allow_below_zero = True
                scale_ov = 1.02
                min_sep_ov = 82.0
            elif is_postboss_room and ("/basalt" in sk or p.get("folder", "").lower() == "basalt"):
                px_rb, py_rb, pz_rb = p["pos"]
                if -2.0 <= py_rb <= 2.0 and -7.8 <= px_rb <= 18.5 and -28.5 <= pz_rb <= -3.5 and not _is_water_world(px_rb, pz_rb):
                    canon = "Kingswood/Rest_Basalt"
                    allow_below_zero = True
                    scale_ov = max(0.70, min(1.06, p["scale"][1] * 0.92))
                    min_sep_ov = 145.0
            elif "shop_archwork" in sk or "shop - archwork" in pl_low:
                # Keep ONLY the towering gothic cathedral arches solidly on the far dark-rock cliff wall (never mid-water!)
                px_aw, py_aw, pz_aw = p["pos"]
                if (px_aw >= 16.5 or pz_aw <= -22.2) and 2.0 <= py_aw <= 5.5:
                    yaw_a = abs(float(p.get("yaw", 0.0)))
                    canon = "Kingswood/Shop_Archwork_NW" if (45.0 < yaw_a < 135.0) else "Kingswood/Shop_Archwork_NE"
                    allow_below_zero = True
                    elev_z = max(0.0, (py_aw - 2.0) * 28.0)
                    scale_ov = 1.25
                    min_sep_ov = 155.0
            elif "shop_railing" in sk or "shop - railing" in pl_low:
                # Strictly along the stone balcony boundary OR the far dark-rock cliff bank (ZERO railings over water!)
                px_sr, py_sr, pz_sr = p["pos"]
                on_balcony = (px_sr <= 14.0 and pz_sr >= -21.3)
                on_far_bank = (px_sr >= 16.55 and pz_sr >= -22.7) or (pz_sr <= -22.25 and 5.5 <= px_sr <= 16.9)
                if -0.3 <= py_sr <= 1.2 and (on_balcony or on_far_bank):
                    yaw_s = abs(float(p.get("yaw", 0.0)))
                    canon = "Kingswood/Shop_Railing_NW" if (45.0 < yaw_s < 135.0) else "Kingswood/Shop_Railing_NE"
                    allow_below_zero = True
                    scale_ov = 0.88
                    min_sep_ov = 115.0
            elif "shop_basalt" in sk or "shop - basalt" in pl_low:
                # Low flat-topped hexagonal basalt stepping stones hugging the balcony shoreline OR far cliff bank
                px_b, py_b, pz_b = p["pos"]
                on_shore_nw = (12.6 <= px_b <= 14.2 and -20.8 <= pz_b <= -8.5)
                on_shore_n = (6.0 <= px_b <= 13.8 and -21.1 <= pz_b <= -19.3)
                on_far_nw = (16.4 <= px_b <= 17.6 and -23.2 <= pz_b <= -8.5)
                on_far_n = (6.0 <= px_b <= 17.2 and -23.8 <= pz_b <= -22.1)
                if -1.6 <= py_b <= 0.6 and (on_shore_nw or on_shore_n or on_far_nw or on_far_n):
                    canon = "Kingswood/Shop_Basalt"
                    allow_below_zero = True
                    scale_ov = max(0.72, min(1.04, p["scale"][1] * 0.92))
                    min_sep_ov = 115.0
            elif "shop_brazier" in sk or "shop brazier" in pl_low:
                # Bottom railing corner braziers are already placed atop their corner pillars above on is_shop_room!
                if not is_shop_room and -0.5 <= p["pos"][1] <= 5.5:
                    canon = "Kingswood/Shop_Brazier"
                    allow_below_zero = True
                    elev_z = max(0.0, (p["pos"][1] - 0.5) * 28.0) if p["pos"][1] > 1.0 else 0.0
                    scale_ov = 1.00
                    min_sep_ov = 120.0
            elif "shop_tower_arch" in sk or "shop - tower arch" in pl_low:
                # Exit Arch Towers are placed explicitly above on is_shop_room!
                if not is_shop_room:
                    px_ta, py_ta, pz_ta = p["pos"]
                    if -6.0 <= px_ta <= 6.0 and -27.5 <= pz_ta <= -21.0 and -1.5 <= py_ta <= 4.0:
                        canon = "Kingswood/Shop_Tower_Arch"
                        allow_below_zero = True
                        scale_ov = 1.00
                        min_sep_ov = 140.0
            elif "shop_pillar" in sk or "shop - pillar" in pl_low:
                if not is_shop_room and -1.5 <= p["pos"][1] <= 3.5:
                    canon = "Kingswood/Shop_Pillar"
                    allow_below_zero = True
                    scale_ov = 1.04
                    min_sep_ov = 115.0
            elif "shop_barrel" in sk or "shop - barrel" in pl_low:
                canon = "Kingswood/Shop_Barrel"
                allow_below_zero = True
                allow_inside_navmesh = True
                scale_ov = 0.98
                min_sep_ov = 58.0
            elif "gargoyle" in sk or "gargoyle" in pl_low:
                # Skip mid-exit-wall gargoyle (-0.06, -21.45) so it doesn't clutter the divider pier between exit arches!
                if -0.5 <= p["pos"][1] <= 4.5 and p["pos"][2] > -18.0:
                    canon = "Kingswood/Shop_Gargoyle"
                    allow_below_zero = True
                    elev_z = max(0.0, p["pos"][1] * 25.0)
                    scale_ov = 1.00
                    min_sep_ov = 135.0
            elif "gawain_pillar" in sk or "gawain - pillar" in pl_low:
                if p["pos"][1] >= -1.6:
                    canon = "Kingswood/Gawain_Pillar"
                    allow_below_zero = True
                    scale_ov = 1.15
                    min_sep_ov = 120.0
            elif "gawain_railing" in sk or "gawain - railing" in pl_low:
                py_r = p["pos"][1]
                if py_r <= 2.6:
                    is_nw_axis = abs(float(p.get("yaw", 0.0))) > 45.0
                    canon = "Kingswood/Gawain_Railing_NW" if is_nw_axis else "Kingswood/Gawain_Railing_NE"
                    elev_z = max(0.0, (py_r - 1.0) * 44.0) if py_r > 1.5 else 0.0
                    scale_ov = 1.00
                    min_sep_ov = 55.0
            elif "gawain_window" in sk or "gawain - window" in pl_low:
                # Front chapel stained-glass facade ONLY (avoids cluttered freestanding rear rib forest!)
                py_w, pz_w = p["pos"][1], p["pos"][2]
                if -0.2 <= py_w <= 3.2 and -24.5 <= pz_w <= -21.5:
                    is_ne_face = abs(float(p.get("yaw", 0.0))) > 45.0
                    canon = "Kingswood/Gawain_Window_NE" if is_ne_face else "Kingswood/Gawain_Window_NW"
                    allow_below_zero = True
                    elev_z = max(0.0, py_w * 32.0)
                    scale_ov = 1.05
                    min_sep_ov = 115.0
            elif "castle_builder_arch" in sk or "castle builder - arch" in pl_low:
                # Grand front chapel arches flanking the Gawain Exit + 1 nave vault bay behind it!
                px_a, py_a, pz_a = p["pos"]
                is_front_facade = (-22.6 <= pz_a <= -21.0 and py_a >= -2.8)
                is_central_nave = (3.5 <= px_a <= 9.5 and -26.0 <= pz_a <= -22.5 and py_a <= 3.6)
                if is_front_facade or is_central_nave:
                    canon = "Kingswood/Gawain_CastleArch"
                    allow_below_zero = True
                    elev_z = max(0.0, py_a * 28.0) if is_central_nave else 0.0
                    scale_ov = 0.96 if is_front_facade else 1.05
                    min_sep_ov = 135.0
            elif "pillar" in sk and "connector" not in sk:
                # Keep exit-door flanking columns (ground-anchored so BOTH exit doors sit between walls!)
                near_intro_exits = is_intro_room and (-22.5 <= p["pos"][2] <= -20.0 and -8.5 <= p["pos"][0] <= 6.0)
                near_any_exit = (not is_intro_room) and any(
                    abs(p["pos"][2] - ep["pos"][2]) <= 3.0 and abs(p["pos"][0] - ep["pos"][0]) <= 5.5
                    for ep in ext.get("exit_portals", [])
                )
                if near_intro_exits or near_any_exit:
                    canon = "Kingswood/Pillar_Variant_A"
                    allow_below_zero = True
                    scale_ov = 1.15
            elif "ruins_arch" in sk:
                # In Wirral Rest, our glowing aqua Health_Fountain IS the pond-edge archway shrine — suppress giant raw Ruins_Arch duplicates!
                if not is_postboss_room:
                    canon = "Kingswood/Ruins_Arch_Gawain"
                    scale_ov = 1.10
            elif sk == "kingswood/arch" and "dark" not in pl_low and "connector" not in pl_low:
                px_a, py_a, pz_a = p["pos"]
                # Elevated mossy gothic wall arches running along upper retaining walls (skip 2 corner arches baked into Corner_Knight_Shrine!)
                if py_a >= 2.5 and (wmin[0] - 2.0 <= px_a <= wmax[0] + 2.6) and (wmin[1] - 0.5 <= pz_a <= wmax[1] + 2.0):
                    if not any(math.hypot(px_a - sx_k, pz_a - sz_k) < 1.85 for sx_k, sz_k in shrine_positions):
                        dyaw_a = abs(float(p.get("yaw", 0.0)))
                        canon = "Kingswood/Wall_Arch_NE" if (45.0 <= dyaw_a <= 135.0) else "Kingswood/Wall_Arch_NW"
                        elev_z = 55.0
                        scale_ov = 1.00
                        min_sep_ov = 125.0
            elif sk == "kingswood/chalice" and p.get("name", "") == "MESH_Chalice":
                px_ch, py_ch, pz_ch = p["pos"]
                if not any(math.hypot(px_ch - cx_pl, pz_ch - cz_pl) <= 1.75 for cx_pl, cz_pl in planter_centers):
                    if py_ch >= 1.0 and (wmin[0] - 3.0 <= px_ch <= wmax[0] + 4.0) and (wmin[1] - 3.0 <= pz_ch <= wmax[1] + 3.0):
                        canon = "Kingswood/Stone_Pillar_Chalice"
                        allow_below_zero = True
                        scale_ov = 1.00
                        min_sep_ov = 120.0
            elif sk.endswith("/bell") or "/bell_" in sk:
                canon = "Kingswood/Bell"
                elev_z = max(0.0, p["pos"][1]) * 52.0
                scale_ov = max(0.55, min(1.15, p["scale"][0]))
            elif sk.endswith("/wall") or "/wall_" in sk:
                canon = "Kingswood/Wall_Full"
                scale_ov = 1.08
                elev_z = 25.0
            elif "banner" in sk:
                canon = "Kingswood/Banner"
                allow_below_zero = True
                elev_z = 75.0  # Mounted prominently on the NW ruined wall, facing SE into arena!
                scale_ov = 1.25
            elif "tree_top_alpha" in sk:
                # Subtle dark foreground foliage ONLY outside far SW / SE outer corners (never blocks combat!)
                if p["pos"][2] > 7.5 or (p["pos"][0] < min(wmin[0] - 2.0, -4.5) and p["pos"][2] > wmin[1] + 4.0):
                    canon = "Kingswood/Tree_Canopy_FG"
                    group_ov = "Foreground_01"
                    scale_ov = 1.15
            elif "pine" in sk or "willow" in sk or sk.endswith("/tree"):
                canon = "Kingswood/Pine_Tree"
                scale_ov = 1.05
                if is_miniboss_arena and -16.0 <= p["pos"][1] <= 1.0:
                    allow_below_zero = True
                    min_sep_ov = 190.0
            elif "bush" in sk or "ivy" in sk:
                canon = "Kingswood/Bush"

            if not canon or canon not in reg["objects"]:
                continue
            if not allow_below_zero and p["pos"][1] < -0.20:
                continue

            wx_p, wz_p = p["pos"][0], p["pos"][2]
            if canon == "Kingswood/Banner":
                wx_p -= 0.75  # Mount cleanly on the arena-facing front side of the NW ruined wall!
            hx, hy = proj(wx_p, wz_p)
            if not allow_inside_navmesh and canon != "Kingswood/Tree_Canopy_FG" and _point_in_any_poly(hx, hy, h_polys):
                continue
            if not allow_inside_navmesh and canon not in (
                "Kingswood/Pillar_Variant_A", "Kingswood/Banner", "Kingswood/Bell", "Kingswood/Tree_Canopy_FG",
                "Kingswood/Gawain_Pillar", "Kingswood/Gawain_Railing_NW", "Kingswood/Gawain_Railing_NE",
                "Kingswood/Gawain_Window_NW", "Kingswood/Gawain_Window_NE", "Kingswood/Gawain_CastleArch",
                "Kingswood/Rose_Wall_NW", "Kingswood/Rose_Wall_NE", "Kingswood/Rose_Ivy",
                "Kingswood/QB_Egg", "Kingswood/Round_Cage", "Kingswood/Square_Cage", "Kingswood/Square_Cage_Wide",
                "Kingswood/Stalagmite", "Kingswood/Bear_Skull", "Kingswood/Moose_Skull",
                "Kingswood/Rib_Cage", "Kingswood/Big_Rib", "Kingswood/Briar_Root_Coil",
                "Kingswood/Rest_Basalt", "Kingswood/Rest_LongGrass",
                "Kingswood/Shop_Archwork_NW", "Kingswood/Shop_Archwork_NE",
                "Kingswood/Shop_Railing_NW", "Kingswood/Shop_Railing_NE",
                "Kingswood/Shop_Brazier", "Kingswood/Shop_Tower_Arch", "Kingswood/Shop_Pillar", "Kingswood/Shop_Gargoyle",
                "Kingswood/Shop_Basalt", "Kingswood/Wall_Arch_NE", "Kingswood/Wall_Arch_NW",
                "Kingswood/Stone_Pillar_Chalice",
            ):
                if any(math.hypot(hx - g[0], hy - g[1]) < 95.0 for g in [hero_start, hero_end, loot_pt] + exit_pts + enemy_pts):
                    continue
            if hx < min(xs_all) - 1100 or hx > max(xs_all) + 1100 or hy < min(ys_all) - 700 or hy > max(ys_all) + 700:
                continue
            if canon == "Kingswood/Pine_Tree" and _is_water_world(p["pos"][0], p["pos"][2]):
                continue
            obs_name = reg["objects"][canon]["hades2_obstacle_name"]
            min_sep = min_sep_ov if min_sep_ov is not None else (35.0 if canon == "Kingswood/Bell" else (85.0 if canon == "Kingswood/Bush" else (240.0 if canon == "Kingswood/Tree_Canopy_FG" else 135.0)))
            if any(op == obs_name and math.hypot(hx - ox, hy - oy) < min_sep for op, ox, oy in placed_props):
                continue
            placed_props.append((obs_name, hx, hy))
            avg_sc = scale_ov if scale_ov is not None else max(0.80, min(1.25, sum(p["scale"]) / 3.0))
            no_flip_canons = (
                "Kingswood/Banner", "Kingswood/Wall_Full", "Kingswood/Ruins_Arch_Gawain", "Kingswood/Pillar_Variant_A",
                "Kingswood/Gawain_Sunstone", "Kingswood/Gawain_Pillar",
                "Kingswood/Gawain_Railing_NW", "Kingswood/Gawain_Railing_NE",
                "Kingswood/Gawain_Window_NW", "Kingswood/Gawain_Window_NE", "Kingswood/Gawain_CastleArch",
                "Kingswood/Shop_SunStone", "Kingswood/Shop_Archwork_NW", "Kingswood/Shop_Archwork_NE",
                "Kingswood/Shop_Railing_NW", "Kingswood/Shop_Railing_NE", "Kingswood/Shop_Tower_Arch",
                "Kingswood/Shop_Pillar", "Kingswood/Shop_Brazier", "Kingswood/Shop_Gargoyle",
                "Kingswood/Rose_Wall_NW", "Kingswood/Rose_Wall_NE",
                "Kingswood/Wall_Arch_NE", "Kingswood/Wall_Arch_NW", "Kingswood/Stone_Pillar_Chalice",
            )
            flip_h = False if canon in no_flip_canons else (p["yaw"] < 0)
            things.append(sgb1.make_thing(
                tid=prop_id,
                name=obs_name,
                x=hx,
                y=hy,
                group=group_ov,
                scale=round(avg_sc, 2),
                flip_h=flip_h,
                offset_z=round(elev_z, 1),
                tallness=reg["objects"][canon].get("tallness", 250.0),
            ))
            prop_id += 1

        # Step 7: Write .map_text and SGB1 v12 .thing_bin into Active/plugins_data/Content/Maps/
        maps_dir = active_data_dir / "Content" / "Maps"
        map_text_path = maps_dir / f"{room_name}.map_text"
        thing_bin_path = maps_dir / "bin" / f"{room_name}.thing_bin"
        ref_map = hades_content / "Maps" / "F_Opening01.map_text"
        # SWORN GroundTexture already has baked sunlight/shadows; use moody twilight ambient on Wirral Rest & Gothic Shops!
        if is_postboss_room:
            amb = (0.78, 0.86, 0.96)
            sgb1.generate_map_text(map_text_path, ref_map_text=ref_map, ambient_rgb=amb, brightness=0.82)
        elif is_shop_room:
            amb = (0.76, 0.84, 0.96)
            sgb1.generate_map_text(map_text_path, ref_map_text=ref_map, ambient_rgb=amb, brightness=0.80)
        else:
            amb = (0.90, 0.96, 0.92)
            sgb1.generate_map_text(map_text_path, ref_map_text=ref_map, ambient_rgb=amb, brightness=0.92)
        sgb1.write_thing_bin(things, thing_bin_path)

        # Step 8: Deploy updated Map SJSON (Obstacles, Animations, per-room Terrain, Trap Units & Projectiles) into Active/plugins_data/Hell2Modding-SJSON/
        if not runtime_only:
            sync_rels = [
                "Obstacles/Z_SwornConstructs_MapObstacles.sjson",
                "Animations/Z_SwornConstructs_MapAnimations.sjson",
                f"Obstacles/Z_SwornConstructs_MapTerrain_{room_name}.sjson",
                f"Animations/Z_SwornConstructs_MapTerrain_{room_name}.sjson",
                "Units/Z_SwornConstructs_MapUnits.sjson",
                "Projectiles/Z_SwornConstructs_MapProjectiles.sjson",
            ]
            for rel in sync_rels:
                src_s = sjson_tpl_dir / rel
                if src_s.exists():
                    dst_s = active_data_dir / "Hell2Modding-SJSON" / rel
                    dst_s.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(src_s, dst_s)
            # Sync SwornMapObjects.lua into Active/plugins/Enemies/
            dst_lua = active_mod_dir / "plugins" / "Enemies" / "SwornMapObjects.lua"
            dst_lua.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(lua_obj_path, dst_lua)

        # Step 9: Upsert deterministic map_room recipe into clean_mod_dir/builder/conversion_manifest.json
        mf_path = clean_mod_dir / "builder" / "conversion_manifest.json"
        if not runtime_only and mf_path.exists():
            mf = json.loads(mf_path.read_text(encoding="utf-8"))
            asset_id = f"map_{room_name.lower()}"
            nav_bundle = ext["source_bundles"].get("navmesh_bundle") or ext["source_bundles"]["assets"]
            recipe_entry = {
                "asset_id": asset_id,
                "category": "map_room",
                "layer_role": "hades2_native_map",
                "sources": [
                    {"bundle": ext["source_bundles"]["scene"], "asset_name": map_name, "asset_type": "UnityScene"},
                    {"bundle": nav_bundle, "asset_name": "NavMesh-NavMesh-Player", "asset_type": "NavMeshData"},
                    {"bundle": ext["source_bundles"]["texture"], "asset_name": ext["textures"].get("ground_texture", {}).get("asset_name", ""), "asset_type": "Texture2D"},
                ],
                "transform": {
                    "script": "build_hades2_map.py",
                    "map_name": map_name,
                    "room_name": room_name,
                    "biome": biome,
                    "scale": scale,
                    "yaw_deg": yaw_deg,
                    "registry": "map_object_registry.json",
                },
                "original_overlay": None,
                "outputs": {
                    "pkg_name": pkg_name,
                    "map_text_rel_path": f"Content/Maps/{room_name}.map_text",
                    "thing_bin_rel_path": f"Content/Maps/bin/{room_name}.thing_bin",
                    "deployed_rel_paths": [
                        f"Content/Maps/{room_name}.map_text",
                        f"Content/Maps/bin/{room_name}.thing_bin",
                    ],
                },
            }
            mf["assets"] = [a for a in mf.get("assets", []) if a.get("asset_id") != asset_id]
            mf["assets"].append(recipe_entry)
            mf.setdefault("packages", {}).setdefault(pkg_name, {
                "target_pkg": f"data/{pkg_name}.pkg",
                "codec": "BC7",
                "no_dir_prefix": True,
            })
            req_files = mf.setdefault("required_runtime_files", [])
            for rf in [
                f"Content\\Maps\\{room_name}.map_text",
                f"Content\\Maps\\bin\\{room_name}.thing_bin",
                f"{pkg_name}.pkg",
                f"{pkg_name}.pkg_manifest",
                f"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_{room_name}.sjson",
            ]:
                if rf not in req_files:
                    req_files.append(rf)
            mf_path.write_text(json.dumps(mf, indent=2) + "\n", encoding="utf-8")

        summary = {
            "map_name": map_name,
            "room_name": room_name,
            "biome": biome,
            "pkg_name": pkg_name,
            "map_text": str(map_text_path),
            "thing_bin": str(thing_bin_path),
            "total_things": len(things),
            "terrain_tiles": len(terrain_things),
            "perimeter_impassables": len(impassable_pts),
            "static_props": len(placed_props),
            "enemy_spawns": len(enemy_pts),
            "hero_start": hero_start,
            "hero_end": hero_end,
            "loot_point": loot_pt,
            "exit_door": exit_door_records[0],
            "exit_doors": exit_door_records,
            "camera_clamps": cam_pts,
            "extracted_json": str(ext_json),
        }
        (work_dir / "build_summary.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
        print(f"[build_hades2_map] Built {room_name} ({len(things)} things: {len(terrain_things)} tiles, {len(impassable_pts)} perimeter hulls, {len(placed_props)} props, {len(enemy_pts)} enemy spawns, {len(exit_door_records)} SWORN ExitDoors)")
        return summary
    finally:
        if own_tmp is not None:
            own_tmp.cleanup()


def build_biome_package(
    biome: str,
    sworn_dir: Path,
    hades_content: Path,
    clean_mod_dir: Path,
    active_mod_dir: Path,
    work_dir: Path | None = None,
) -> dict:
    """Rebuild ONE unified per-biome .pkg + .pkg_manifest (matching base Hades II BiomeF.pkg):
      1. Extracts & transforms all 2D Enemy VFX recipes targeting this biome package (SwornEnemyVFX\\...)
      2. Renders all shared biome map props & animated water ONCE under Tilesets\\<Biome>\\{Props,Water}
      3. Builds all registered maps in this biome (.map_text, .thing_bin, terrain SJSON, Tilesets\\<Biome>\\Terrain\\<Room>)
      4. Packs ONE unified <Biome>.pkg + .pkg_manifest via deppth2 (BC7, no_dir_prefix=True)
      5. Re-merges all 3D GR2\\ enemy textures from the existing biome .pkg directly into .pkg (NEVER into .pkg_manifest)
      6. Cleans up any obsolete per-map Map_<Biome>_*.pkg / .pkg_manifest files in Active/plugins_data/
    """
    import os
    import extract_sworn_vfx
    import png_to_hades2_pkg
    import transform_vfx

    pkg_name, tileset_name = get_biome_pkg_info(biome)
    active_data_dir = active_mod_dir / "plugins_data"
    mf_path = clean_mod_dir / "builder" / "conversion_manifest.json"
    registry_path = clean_mod_dir / "builder" / "map_object_registry.json"
    sjson_tpl_dir = clean_mod_dir / "data" / "sjson_templates"
    lua_obj_path = clean_mod_dir / "src" / "Enemies" / "SwornMapObjects.lua"
    mf = json.loads(mf_path.read_text(encoding="utf-8"))

    # Preserve existing 3D GR2\ textures from the biome .pkg BEFORE repacking 2D atlases
    existing_pkg = active_data_dir / f"{pkg_name}.pkg"
    preserved_gr2: list[tuple[str, bytes]] = []
    if existing_pkg.is_file():
        for ap, payload in png_to_hades2_pkg.read_pkg_entries(existing_pkg):
            if ap.startswith("GR2\\"):
                preserved_gr2.append((ap, payload))
    print(f"[build_biome_package] Preserved {len(preserved_gr2)} 3D GR2\\ textures from {existing_pkg.name}")

    own_tmp = None
    if work_dir is None:
        own_tmp = tempfile.TemporaryDirectory(prefix=f"swb_{biome}_")
        work_dir = Path(own_tmp.name)
    work_dir.mkdir(parents=True, exist_ok=True)

    try:
        # Keep staging path short to stay well under Windows MAX_PATH (260 chars) for nested animated folders
        staging_dir = work_dir / "s"
        if staging_dir.exists():
            shutil.rmtree(staging_dir, ignore_errors=True)
        staging_dir.mkdir(parents=True, exist_ok=True)

        # 1. Stage all 2D Enemy VFX recipes belonging to this biome package (fresh lossless PNGs!)
        vfx_entries = [
            a for a in mf.get("assets", [])
            if a.get("layer_role") not in {"3d_model", "attached_prop", "model_texture", "fmod_audio_bank", "hades2_native_map"}
            and a.get("outputs", {}).get("pkg_name") == pkg_name
        ]
        if vfx_entries:
            raw_cache: dict[tuple[str, str, str], str] = {}
            batch_spec = []
            for entry in vfx_entries:
                for src in entry["sources"]:
                    key = (src["bundle"], src["asset_name"], src["asset_type"])
                    if key not in raw_cache:
                        ext_s = ".png" if src["asset_type"] == "Texture2D" else ".obj" if src["asset_type"] == "Mesh" else ".json"
                        raw_p = work_dir / "r" / Path(src["bundle"]).stem / f"{src['asset_name']}{ext_s}"
                        raw_cache[key] = str(raw_p)
                        batch_spec.append({
                            "bundle": src["bundle"],
                            "asset_name": src["asset_name"],
                            "asset_type": src["asset_type"],
                            "out": str(raw_p),
                        })
            spec_json = work_dir / "_biome_vfx_extract.json"
            spec_json.write_text(json.dumps(batch_spec, indent=2), encoding="utf-8")
            extract_sworn_vfx.cmd_extract_batch(argparse.Namespace(sworn_dir=str(sworn_dir), spec_json=str(spec_json)))
            vfx_prefix = f"assets_generated/processed/{pkg_name}/"
            for entry in vfx_entries:
                raw_inputs = []
                mesh_input = None
                for src in entry["sources"]:
                    key = (src["bundle"], src["asset_name"], src["asset_type"])
                    if src["asset_type"] == "Texture2D":
                        raw_inputs.append(raw_cache[key])
                    elif src["asset_type"] == "Mesh" and entry.get("transform", {}).get("mode") == "spin_mesh_sequence":
                        mesh_input = raw_cache[key]
                rel_paths = entry["outputs"]["processed_rel_paths"]
                first_rel = rel_paths[0].replace("\\", "/")
                sub_rel = first_rel[len(vfx_prefix):] if first_rel.startswith(vfx_prefix) else first_rel
                if len(rel_paths) > 1:
                    base_no_ext = os.path.splitext(sub_rel)[0]
                    out_arg = str(staging_dir / (base_no_ext[:-4] if base_no_ext.endswith("0001") else base_no_ext))
                else:
                    out_arg = str(staging_dir / sub_rel)
                tr = entry["transform"]
                cli = list(tr["cli_args"]) + ["--inputs"] + raw_inputs + ["--out", out_arg]
                if mesh_input:
                    cli += ["--mesh-input", mesh_input]
                if entry.get("original_overlay"):
                    ov_p = clean_mod_dir / "builder" / entry["original_overlay"]
                    if ov_p.exists():
                        cli += ["--overlay", str(ov_p)]
                transform_vfx.run_from_argv(cli)
            print(f"[build_biome_package] Staged {len(vfx_entries)} Enemy VFX recipes into {staging_dir}")

        # 2. Render all shared biome map props & animated water ONCE under Tilesets\<Biome>\{Props,Water}
        resolver.resolve_and_render_objects(
            extracted_json=None,
            sworn_dir=sworn_dir,
            registry_path=registry_path,
            sprite_out_dir=staging_dir / "Tilesets" / tileset_name / "Props",
            pkg_name=pkg_name,
            sjson_out_dir=sjson_tpl_dir,
            lua_out_path=lua_obj_path,
            write_registry=True,
            render_all_recipes=True,
            tileset_name=tileset_name,
        )

        # 3. Build every registered map in this biome into the shared staging folder!
        map_entries = [
            a for a in mf.get("assets", [])
            if a.get("layer_role") == "hades2_native_map"
            and a.get("transform", {}).get("biome", "R").upper() == biome.upper()
        ]
        built_rooms = []
        for entry in map_entries:
            tr = entry["transform"]
            rm = tr["room_name"]
            res = build_hades2_map(
                map_name=tr["map_name"],
                room_name=rm,
                biome=biome,
                sworn_dir=sworn_dir,
                hades_content=hades_content,
                clean_mod_dir=clean_mod_dir,
                active_mod_dir=active_mod_dir,
                scale=float(tr.get("scale", 110.0)),
                yaw_deg=float(tr.get("yaw_deg", 45.0)),
                work_dir=work_dir / "maps" / rm,
                runtime_only=False,
                registry_path=registry_path,
                shared_staging_dir=staging_dir,
                skip_props=True,
                skip_pack=True,
            )
            built_rooms.append(res)

        # 4. Pack ONE unified biome .pkg + .pkg_manifest via deppth2 (BC7, no_dir_prefix=True)
        pack_map_pkg(staging_dir, active_data_dir, pkg_name)

        # 5. Re-merge preserved 3D GR2\ textures directly into the unified biome .pkg (NEVER .pkg_manifest!)
        if preserved_gr2:
            merged = dict(png_to_hades2_pkg.read_pkg_entries(existing_pkg))
            for ap, payload in preserved_gr2:
                merged[ap] = payload
            png_to_hades2_pkg.write_pkg(existing_pkg, list(merged.items()))
            print(f"[build_biome_package] Re-merged {len(preserved_gr2)} 3D GR2\\ textures into {existing_pkg.name} ({len(merged)} total entries, {existing_pkg.stat().st_size/1048576:.2f} MB)")

        # 6. Remove obsolete per-map Map_<Biome>_*.pkg / .pkg_manifest files in Active/plugins_data/
        removed_old = 0
        for old_p in list(active_data_dir.glob(f"JarlUlsfark-SWORNConstructs_Map_{biome.upper()}_*.pkg*")):
            old_p.unlink(missing_ok=True)
            removed_old += 1
        if removed_old:
            print(f"[build_biome_package] Removed {removed_old} obsolete per-map .pkg/.pkg_manifest files")

        return {
            "biome": biome,
            "pkg_name": pkg_name,
            "tileset_name": tileset_name,
            "rooms_built": len(built_rooms),
            "vfx_staged": len(vfx_entries),
            "gr2_textures": len(preserved_gr2),
            "pkg_mb": round(existing_pkg.stat().st_size / (1024 * 1024), 2),
        }
    finally:
        if own_tmp is not None:
            own_tmp.cleanup()


def main(argv=None):
    ap = argparse.ArgumentParser(description="Convert SWORN arena(s) into playable Hades II rooms packed per biome under Tilesets\\<Biome>\\.")
    ap.add_argument("--map-name", default=None, help="SWORN arena name, e.g. 'Kingswood - Intro' (omit with --rebuild-biome).")
    ap.add_argument("--room-name", default=None, help="Target Hades II room ID, e.g. 'R_Intro_01' (omit with --rebuild-biome).")
    ap.add_argument("--rebuild-biome", action="store_true", help="Rebuild all maps, shared Tilesets\\<Biome>\\ props/water, and Enemy VFX into the single unified per-biome .pkg.")
    ap.add_argument("--biome", default="R", help="Target Hades II biome letter (default: R for Wirral Forest).")
    ap.add_argument("--sworn-dir", type=Path, default=DEFAULT_SWORN_DIR)
    ap.add_argument("--hades-content", type=Path, default=DEFAULT_HADES_CONTENT)
    ap.add_argument("--clean-mod-dir", type=Path, required=True, help="Clean git/builder source folder (Mods\\JarlUlsfark-SWORNConstructs).")
    ap.add_argument("--active-mod-dir", type=Path, required=True, help="Active built mod folder (Mods\\JarlUlsfark-SWORNConstructs_Active).")
    ap.add_argument("--scale", type=float, default=110.0, help="Hades II units per SWORN Unity meter (default: 110.0).")
    ap.add_argument("--yaw-deg", type=float, default=45.0, help="Ground-plane rotation in degrees (default: 45.0 for SW->NE).")
    ap.add_argument("--work-dir", type=Path, default=None, help="Optional persistent directory for intermediate extracted JSON/textures.")
    args = ap.parse_args(argv)
    if args.rebuild_biome:
        build_biome_package(
            biome=args.biome,
            sworn_dir=args.sworn_dir,
            hades_content=args.hades_content,
            clean_mod_dir=args.clean_mod_dir,
            active_mod_dir=args.active_mod_dir,
            work_dir=args.work_dir,
        )
    else:
        if not args.map_name or not args.room_name:
            ap.error("--map-name and --room-name are required unless --rebuild-biome is specified.")
        build_hades2_map(
            map_name=args.map_name,
            room_name=args.room_name,
            biome=args.biome,
            sworn_dir=args.sworn_dir,
            hades_content=args.hades_content,
            clean_mod_dir=args.clean_mod_dir,
            active_mod_dir=args.active_mod_dir,
            scale=args.scale,
            yaw_deg=args.yaw_deg,
            work_dir=args.work_dir,
        )


if __name__ == "__main__":
    main()
