#!/usr/bin/env python3
"""Deterministic headless VFX image transform engine for SWORN -> Hades 2.

All visual adjustments (luminance-to-alpha, gamma/HDR glow boosts, sheet slicing,
polar arc slash generation from SWORN ribbon textures, polar radial cone projection,
dark-backing silhouettes, premultiplication, and assets_original/ overlay compositing)
are strictly deterministic functions of CLI parameters and input textures.
"""
import argparse
import hashlib
import json
import math
import os
import sys
from typing import List, Optional, Tuple

import numpy as np
from PIL import Image, ImageFilter


def parse_hex_color(hex_str: str) -> Tuple[float, float, float]:
    s = hex_str.lstrip("#")
    if len(s) != 6:
        raise ValueError(f"Expected 6-char hex color, got: {hex_str}")
    return (int(s[0:2], 16) / 255.0, int(s[2:4], 16) / 255.0, int(s[4:6], 16) / 255.0)


def load_luma(path: str) -> np.ndarray:
    im = Image.open(path).convert("RGBA")
    arr = np.asarray(im, dtype=np.float32) / 255.0
    # Use max channel / perceptual luminance so colored or grayscale BC1 masks preserve peak energy
    luma = np.maximum(0.299 * arr[..., 0] + 0.587 * arr[..., 1] + 0.114 * arr[..., 2], arr[..., :3].max(axis=2) * 0.85)
    # If input actually has meaningful alpha (< 0.99 somewhere), respect it
    if arr[..., 3].min() < 0.98:
        luma = luma * arr[..., 3]
    return np.clip(luma, 0.0, 1.0)


def add_soft_halo(luma: np.ndarray, radius: float, strength: float) -> np.ndarray:
    if radius <= 0.0 or strength <= 0.0:
        return luma
    im = Image.fromarray(np.clip(luma * 255.0, 0, 255).astype(np.uint8), mode="L")
    blurred = np.asarray(im.filter(ImageFilter.GaussianBlur(radius=radius)), dtype=np.float32) / 255.0
    return np.clip(np.maximum(luma, blurred * strength + luma * 0.5), 0.0, 1.0)


def apply_curve_and_color(
    luma: np.ndarray,
    gamma: float = 1.0,
    alpha_power: float = 1.0,
    glow_boost: float = 1.0,
    threshold: float = 0.02,
    halo_radius: float = 0.0,
    halo_strength: float = 0.0,
    grayscale_neutral: bool = True,
    tint_hex: Optional[str] = None,
    core_hex: Optional[str] = None,
    dark_backing: bool = False,
    dark_dilate_radius: float = 0.0,
    premultiply_alpha: bool = True,
) -> Image.Image:
    x = np.clip((luma - threshold) / max(1e-5, 1.0 - threshold), 0.0, 1.0)
    if dark_backing:
        if dark_dilate_radius > 0.0:
            im_u8 = Image.fromarray((x * 255.0).astype(np.uint8), mode="L")
            k = max(3, int(round(dark_dilate_radius)) * 2 + 1)
            im_u8 = im_u8.filter(ImageFilter.MaxFilter(size=k)).filter(ImageFilter.GaussianBlur(radius=dark_dilate_radius * 0.8))
            x = np.asarray(im_u8, dtype=np.float32) / 255.0
        alpha = np.clip(np.power(x, alpha_power) * glow_boost, 0.0, 1.0)
        rgba = np.zeros((x.shape[0], x.shape[1], 4), dtype=np.uint8)
        rgba[..., 3] = np.clip(np.round(alpha * 255.0), 0, 255).astype(np.uint8)
        return Image.fromarray(rgba, mode="RGBA")

    x = np.power(x, gamma)
    if halo_radius > 0.0 and halo_strength > 0.0:
        x_glow = add_soft_halo(x, halo_radius, halo_strength)
    else:
        x_glow = x

    val = np.clip(x_glow * glow_boost, 0.0, 1.0)
    alpha = np.clip(np.power(x_glow, alpha_power) * min(glow_boost, 1.4), 0.0, 1.0)

    if tint_hex and not grayscale_neutral:
        tr, tg, tb = parse_hex_color(tint_hex)
    else:
        tr, tg, tb = 1.0, 1.0, 1.0

    # Optional two-tone core gradient (only active when core_hex is provided without grayscale_neutral)
    if core_hex and not grayscale_neutral:
        cr, cg, cb = parse_hex_color(core_hex)
        w_core = np.clip(np.power(np.clip(x, 0.0, 1.0), 1.6), 0.0, 1.0)
        r = np.clip(val * (tr * (1.0 - w_core) + cr * w_core), 0.0, 1.0)
        g = np.clip(val * (tg * (1.0 - w_core) + cg * w_core), 0.0, 1.0)
        b = np.clip(val * (tb * (1.0 - w_core) + cb * w_core), 0.0, 1.0)
    else:
        # Keep RGB bright white/tinted and premultiply cleanly if requested
        r = np.clip(val * tr, 0.0, 1.0)
        g = np.clip(val * tg, 0.0, 1.0)
        b = np.clip(val * tb, 0.0, 1.0)
    if premultiply_alpha:
        r = np.minimum(r, alpha)
        g = np.minimum(g, alpha)
        b = np.minimum(b, alpha)

    rgba = np.zeros((x.shape[0], x.shape[1], 4), dtype=np.uint8)
    rgba[..., 0] = np.round(r * 255.0).astype(np.uint8)
    rgba[..., 1] = np.round(g * 255.0).astype(np.uint8)
    rgba[..., 2] = np.round(b * 255.0).astype(np.uint8)
    rgba[..., 3] = np.round(alpha * 255.0).astype(np.uint8)
    return Image.fromarray(rgba, mode="RGBA")


def composite_overlay(base: Image.Image, overlay_path: Optional[str]) -> Image.Image:
    if not overlay_path:
        return base
    ov = Image.open(overlay_path).convert("RGBA")
    if ov.size != base.size:
        ov = ov.resize(base.size, Image.Resampling.LANCZOS)
    return Image.alpha_composite(base, ov)


def resize_to_canvas(im: Image.Image, canvas_w: int, canvas_h: int, fit_fraction: float = 1.0) -> Image.Image:
    if im.size == (canvas_w, canvas_h) and abs(fit_fraction - 1.0) < 1e-4:
        return im
    tw = max(1, int(round(canvas_w * fit_fraction)))
    th = max(1, int(round(canvas_h * fit_fraction)))
    scale = min(tw / im.width, th / im.height)
    nw = max(1, int(round(im.width * scale)))
    nh = max(1, int(round(im.height * scale)))
    resized = im.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (canvas_w, canvas_h), (0, 0, 0, 0))
    canvas.paste(resized, ((canvas_w - nw) // 2, (canvas_h - nh) // 2))
    return canvas


def compute_tree_sha256(paths: List[str]) -> str:
    h = hashlib.sha256()
    for p in sorted(paths):
        im = Image.open(p).convert("RGBA")
        h.update(os.path.basename(p).encode("utf-8"))
        h.update(f"{im.width}x{im.height}".encode("utf-8"))
        h.update(im.tobytes())
    return h.hexdigest()


def mode_luminance_mask(args) -> List[str]:
    luma = load_luma(args.inputs[0])
    if len(args.inputs) > 1 and args.multiply_erosion:
        ero = load_luma(args.inputs[1])
        if ero.shape != luma.shape:
            ero_im = Image.fromarray((ero * 255).astype(np.uint8), mode="L").resize((luma.shape[1], luma.shape[0]), Image.Resampling.LANCZOS)
            ero = np.asarray(ero_im, dtype=np.float32) / 255.0
        luma = np.clip(luma * (0.35 + 0.65 * ero), 0.0, 1.0)

    if args.combine_max and len(args.inputs) > 1:
        for extra in args.inputs[1:]:
            e = load_luma(extra)
            if e.shape != luma.shape or abs(args.secondary_scale - 1.0) > 1e-4:
                H, W = luma.shape
                tw = max(1, int(round(W * args.secondary_scale)))
                th = max(1, int(round(H * args.secondary_scale)))
                e_im = Image.fromarray((e * 255).astype(np.uint8), mode="L").resize((tw, th), Image.Resampling.LANCZOS)
                if (tw, th) == (W, H):
                    e = np.asarray(e_im, dtype=np.float32) / 255.0
                else:
                    can = Image.new("L", (W, H), 0)
                    can.paste(e_im, ((W - tw) // 2, (H - th) // 2))
                    e = np.asarray(can, dtype=np.float32) / 255.0
            luma = np.maximum(luma, e * args.secondary_weight)

    # Optional circular vignette / edge fades (prevent hard square borders on noise/gradient textures)
    if args.radial_fade > 0.0:
        H, W = luma.shape
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        dx = (xx - (W - 1) * 0.5) / max(1.0, W * 0.5)
        dy = (yy - (H - 1) * 0.5) / max(1.0, H * 0.5)
        r = np.sqrt(dx * dx + dy * dy)
        r_in = args.radial_fade * 0.45
        r_out = args.radial_fade
        mask = np.clip((r_out - r) / max(1e-4, r_out - r_in), 0.0, 1.0)
        mask = mask * mask * (3.0 - 2.0 * mask)
        luma = luma * mask
    if args.edge_fade_x > 0.0:
        W = luma.shape[1]
        u = np.linspace(0.0, 1.0, W, dtype=np.float32)[None, :]
        fx = np.minimum(np.clip(u / args.edge_fade_x, 0.0, 1.0), np.clip((1.0 - u) / args.edge_fade_x, 0.0, 1.0))
        luma = luma * (fx * fx * (3.0 - 2.0 * fx))
    if args.edge_fade_y > 0.0:
        H = luma.shape[0]
        v = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
        fy = np.minimum(np.clip(v / args.edge_fade_y, 0.0, 1.0), np.clip((1.0 - v) / args.edge_fade_y, 0.0, 1.0))
        luma = luma * (fy * fy * (3.0 - 2.0 * fy))

    im = apply_curve_and_color(
        luma,
        gamma=args.gamma,
        alpha_power=args.alpha_power,
        glow_boost=args.glow_boost,
        threshold=args.threshold,
        halo_radius=args.halo_radius,
        halo_strength=args.halo_strength,
        grayscale_neutral=args.grayscale_neutral,
        tint_hex=args.tint_hex,
        core_hex=args.core_hex,
        dark_backing=args.dark_backing,
        dark_dilate_radius=args.dark_dilate_radius,
        premultiply_alpha=args.premultiply_alpha,
    )
    cw = args.canvas_width or args.canvas_size
    ch = args.canvas_height or args.canvas_size
    im = resize_to_canvas(im, cw, ch, args.fit_fraction)
    if args.flip_x:
        im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    if abs(args.rotate_deg) > 1e-3:
        im = im.rotate(args.rotate_deg, resample=Image.Resampling.BICUBIC, expand=False)
    im = composite_overlay(im, args.overlay)

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    im.save(args.out, format="PNG", optimize=False)
    return [args.out]


def mode_slice_sheet(args) -> List[str]:
    luma_full = load_luma(args.inputs[0])
    if len(args.inputs) > 1 and args.combine_max:
        luma2 = load_luma(args.inputs[1])
        if luma2.shape == luma_full.shape:
            luma_full = np.maximum(luma_full, luma2 * args.secondary_weight)

    H, W = luma_full.shape
    cw_cell = W // args.cols
    ch_cell = H // args.rows
    cw = args.canvas_width or args.canvas_size
    ch = args.canvas_height or args.canvas_size

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    # args.out is prefix like .../MonkMaceLightning -> writes MonkMaceLightning0001.png ..
    prefix = args.out[:-4] if args.out.lower().endswith(".png") else args.out
    outputs = []
    idx = 0
    for r in range(args.rows):
        for c in range(args.cols):
            idx += 1
            cell = luma_full[r * ch_cell : (r + 1) * ch_cell, c * cw_cell : (c + 1) * cw_cell]
            if args.auto_crop_cell:
                ys, xs = np.where(cell > max(args.threshold, 0.03))
                if len(xs) > 0:
                    pad = 8
                    y0 = max(0, ys.min() - pad)
                    y1 = min(cell.shape[0], ys.max() + pad + 1)
                    x0 = max(0, xs.min() - pad)
                    x1 = min(cell.shape[1], xs.max() + pad + 1)
                    cell = cell[y0:y1, x0:x1]

            im = apply_curve_and_color(
                cell,
                gamma=args.gamma,
                alpha_power=args.alpha_power,
                glow_boost=args.glow_boost,
                threshold=args.threshold,
                halo_radius=args.halo_radius,
                halo_strength=args.halo_strength,
                grayscale_neutral=args.grayscale_neutral,
                tint_hex=args.tint_hex,
                dark_backing=args.dark_backing,
                dark_dilate_radius=args.dark_dilate_radius,
                premultiply_alpha=args.premultiply_alpha,
            )
            if args.stretch_x and abs(args.stretch_x - 1.0) > 1e-3:
                nw_s = max(1, int(round(im.width * args.stretch_x)))
                stretched = im.resize((nw_s, im.height), Image.Resampling.LANCZOS)
                if nw_s >= im.width:
                    x0_c = (nw_s - im.width) // 2
                    im = stretched.crop((x0_c, 0, x0_c + im.width, im.height))
                else:
                    tmp_c = Image.new("RGBA", im.size, (0, 0, 0, 0))
                    tmp_c.paste(stretched, ((im.width - nw_s) // 2, 0))
                    im = tmp_c
            im = resize_to_canvas(im, cw, ch, args.fit_fraction)
            im = composite_overlay(im, args.overlay)
            out_path = f"{prefix}{idx:04d}.png"
            im.save(out_path, format="PNG", optimize=False)
            outputs.append(out_path)
    return outputs


def sample_bilinear(img: np.ndarray, u: np.ndarray, v: np.ndarray) -> np.ndarray:
    H, W = img.shape
    x = np.clip(u, 0.0, 1.0) * (W - 1)
    y = np.clip(v, 0.0, 1.0) * (H - 1)
    x0 = np.floor(x).astype(np.int32)
    y0 = np.floor(y).astype(np.int32)
    x1 = np.minimum(x0 + 1, W - 1)
    y1 = np.minimum(y0 + 1, H - 1)
    fx = x - x0
    fy = y - y0
    v00 = img[y0, x0]
    v10 = img[y0, x1]
    v01 = img[y1, x0]
    v11 = img[y1, x1]
    return (v00 * (1 - fx) * (1 - fy) + v10 * fx * (1 - fy) + v01 * (1 - fx) * fy + v11 * fx * fy)


def mode_slash_arc_sequence(args) -> List[str]:
    """Deterministically polar-sweeps SWORN's linear trail ribbon textures (T_Trail_43 / T_Trail_38 / T_Trail_33)
    into a razor-crisp N-frame 512x512 crescent melee slash matching SWORN's SM_Slash UV projection.

    Orientation convention for Hades 2 (`AngleFromOwner = "Take"`):
    +X (angle = 0 deg) points straight ahead along the Monk's attack direction.
    The arc sweeps across [-arc_span/2, +arc_span/2] centered at +X.
    """
    main_tex = load_luma(args.inputs[0])
    # Extract the active bottom ribbon band from SWORN T_Trail_* textures so full radial width is crisp
    ys_m, xs_m = np.where(main_tex > 0.05)
    if len(ys_m) > 0:
        main_band = main_tex[ys_m.min() : ys_m.max() + 1, xs_m.min() : xs_m.max() + 1]
    else:
        main_band = main_tex

    if len(args.inputs) > 1:
        ero_tex = load_luma(args.inputs[1])
        ys_e, xs_e = np.where(ero_tex > 0.05)
        ero_band = ero_tex[ys_e.min() : ys_e.max() + 1, xs_e.min() : xs_e.max() + 1] if len(ys_e) > 0 else ero_tex
    else:
        ero_band = main_band

    S = args.canvas_size
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    # Center shifted slightly back along -X so forward swing arc reaches cleanly ahead of the hero
    cx = S * 0.36
    cy = S * 0.50
    dx = (xx - cx) / (S * 0.5)
    dy = (yy - cy) / (S * 0.5)
    r = np.sqrt(dx * dx + dy * dy)
    theta = np.degrees(np.arctan2(dy, dx))  # 0 deg = right (+X), -90 = up, +90 = down

    half_span = args.arc_span_deg * 0.5
    r_outer = args.outer_radius
    r_inner_min = args.inner_radius

    prefix = args.out[:-4] if args.out.lower().endswith(".png") else args.out
    os.makedirs(os.path.dirname(os.path.abspath(prefix)), exist_ok=True)
    outputs = []

    N = args.frames
    for fi in range(N):
        t = fi / max(1, N - 1)  # 0.0 -> 1.0 across swing duration
        # Leading edge whips rapidly across the full arc (ease-out), tail lags for a dramatic sweeping crescent
        head_p = min(1.0, math.pow(min(1.0, t * 1.38), 0.54))
        tail_p = max(0.0, math.pow(max(0.0, (t - 0.30) / 0.70), 1.65))

        head_ang = -half_span + head_p * args.arc_span_deg
        tail_ang = -half_span + tail_p * args.arc_span_deg
        arc_len = max(18.0, head_ang - tail_ang)

        # Normalized angular coordinate s in [0, 1]: 1.0 at razor leading tip, 0.0 at trailing needle tail
        s = (theta - tail_ang) / arc_len
        in_arc = (s >= 0.0) & (s <= 1.0)
        s_clamped = np.clip(s, 0.0, 1.0)

        # True pointed scimitar crescent profile (NO blunt radial chop at s=1.0!):
        # Smooth sine-asymmetric curve peaking near s ~ 0.64 and tapering gracefully to razor tips at BOTH s=0 and s=1
        sin_s = np.maximum(0.0, np.sin(s_clamped * math.pi))
        leading_curve = np.power(sin_s, 0.85)
        tail_weight = np.power(s_clamped, args.taper_power)
        width_profile = leading_curve * (0.28 + 0.72 * tail_weight)
        # Normalize peak to 1.0 so inner_radius controls peak crescent width accurately
        width_profile = np.clip(width_profile * 1.18, 0.0, 1.0)

        # Outer blade sweeps smoothly; inner curve closes into razor tips at both ends
        local_r_outer = r_outer * (0.94 + 0.06 * sin_s)
        local_r_inner = local_r_outer - (local_r_outer - r_inner_min) * width_profile

        # Radial coordinate v in [0, 1]: 1.0 at outer razor blade edge, 0.0 at inner trailing edge
        denom = np.maximum(1e-4, local_r_outer - local_r_inner)
        v = (r - local_r_inner) / denom
        in_rad = (v >= 0.0) & (v <= 1.0) & (width_profile > 0.015)

        mask = in_arc & in_rad

        # Sample SWORN's T_Trail_43 & T_Trail_38 ribbon textures along the swept arc
        u_tex = np.clip(s_clamped * 0.94 + 0.03, 0.0, 1.0)
        v_tex = np.clip(1.0 - np.clip(v, 0.0, 1.0) * 0.92, 0.0, 1.0)
        tex_main = sample_bilinear(main_band, u_tex, v_tex)
        tex_ero = sample_bilinear(ero_band, (u_tex * 1.8 + t * 0.40) % 1.0, v_tex)

        # Multi-band radial profile matching SWORN Mace Swing 1/2 (t=3.66s / 4.22s):
        # 1) Razor-bright outer blade rim (v ~ 0.84..1.0)
        # 2) Smooth translucent cyan-tinted energy sweep fading inward with fibrous T_Trail streaks
        # 3) Crisp delicate secondary speed-line rib (v ~ 0.28)
        v_clamped = np.clip(v, 0.0, 1.0)
        outer_aa = np.clip((1.0 - v_clamped) / 0.06, 0.0, 1.0)
        inner_aa = np.clip(v_clamped / 0.22, 0.0, 1.0)
        tip_aa = np.clip(sin_s / 0.22, 0.0, 1.0)
        s_fade = np.power(s_clamped, 0.45) * (0.35 + 0.65 * tip_aa)
        blade_rim = np.power(v_clamped, 3.0) * outer_aa * 1.05
        fibrous = 0.45 + 0.55 * np.maximum(tex_main, tex_ero * 0.85)
        energy_body = inner_aa * outer_aa * np.power(v_clamped, 0.78) * fibrous * 0.72
        inner_rib = np.exp(-np.power((v_clamped - 0.28) / 0.05, 2.0)) * 0.55 * tip_aa * np.power(s_clamped, 0.65)

        if args.core_only:
            raw = (np.power(v_clamped, 5.0) * outer_aa * 1.08 + inner_rib * 0.35) * s_fade
        else:
            raw = np.clip(np.maximum(energy_body, blade_rim * 0.90) + inner_rib * 0.42, 0.0, 1.0) * s_fade

        # Temporal envelope: fast punch-in, lush sustained sweep frames 3-8, crisp vanish frames 9-12
        env_in = min(1.0, (fi + 1) / 1.8)
        env_out = 1.0 - math.pow(max(0.0, (t - 0.65) / 0.35), 1.40)
        luma = np.where(mask, np.clip(raw * env_in * env_out, 0.0, 1.0), 0.0)

        im = apply_curve_and_color(
            luma,
            gamma=args.gamma,
            alpha_power=args.alpha_power,
            glow_boost=args.glow_boost,
            threshold=args.threshold,
            halo_radius=args.halo_radius,
            halo_strength=args.halo_strength,
            grayscale_neutral=args.grayscale_neutral,
            tint_hex=args.tint_hex,
            dark_backing=args.dark_backing,
            dark_dilate_radius=args.dark_dilate_radius,
            premultiply_alpha=args.premultiply_alpha,
        )
        im = composite_overlay(im, args.overlay)
        out_path = f"{prefix}{fi + 1:04d}.png"
        im.save(out_path, format="PNG", optimize=False)
        outputs.append(out_path)

    return outputs


def mode_polar_radial_burst(args) -> List[str]:
    """Converts a SWORN cone/cylinder strip mask (e.g., T_Mask_45/46/50 wrapped on SM_TaperedCone1)
    into a proper 360-degree radial burst sprite instead of slapping a rectangular strip on a 2D quad.
    """
    strip = load_luma(args.inputs[0])
    S = args.canvas_size
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    dx = (xx - S * 0.5) / (S * 0.5)
    dy = (yy - S * 0.5) / (S * 0.5)
    r = np.sqrt(dx * dx + dy * dy)
    ang = (np.arctan2(dy, dx) / (2.0 * math.pi)) % 1.0

    u = (ang * args.tile_u) % 1.0
    # Radial map: inner_radius -> bottom of strip (v=1.0), outer_radius -> top tips (v=0.0)
    r_in = args.inner_radius
    r_out = args.outer_radius
    v = 1.0 - np.clip((r - r_in) / max(1e-4, r_out - r_in), 0.0, 1.0)
    sampled = sample_bilinear(strip, u, v)

    radial_fade = np.clip((r_out - r) / 0.14, 0.0, 1.0) * np.clip(r / max(0.05, r_in + 0.12), 0.0, 1.0)
    luma = np.where((r >= r_in * 0.5) & (r <= r_out), sampled * radial_fade, 0.0)

    im = apply_curve_and_color(
        luma,
        gamma=args.gamma,
        alpha_power=args.alpha_power,
        glow_boost=args.glow_boost,
        threshold=args.threshold,
        halo_radius=args.halo_radius,
        halo_strength=args.halo_strength,
        grayscale_neutral=args.grayscale_neutral,
        tint_hex=args.tint_hex,
        core_hex=args.core_hex,
        dark_backing=args.dark_backing,
        dark_dilate_radius=args.dark_dilate_radius,
        premultiply_alpha=args.premultiply_alpha,
    )
    im = composite_overlay(im, args.overlay)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    im.save(args.out, format="PNG", optimize=False)
    return [args.out]



def _rasterize_textured_quad(
    canvas_luma: np.ndarray,
    pts_2d: np.ndarray,
    pts_inv_z: np.ndarray,
    uvs: np.ndarray,
    sample_fn,
    weight: float,
    blend_mode: str = "max",
) -> None:
    """Perspective-correct rasterization of a convex quad (2 triangles) into canvas_luma."""
    H, W = canvas_luma.shape
    tris = [(0, 1, 2), (0, 2, 3)]
    for i0, i1, i2 in tris:
        p0, p1, p2 = pts_2d[i0], pts_2d[i1], pts_2d[i2]
        x_min = max(0, int(math.floor(min(p0[0], p1[0], p2[0]))))
        x_max = min(W - 1, int(math.ceil(max(p0[0], p1[0], p2[0]))))
        y_min = max(0, int(math.floor(min(p0[1], p1[1], p2[1]))))
        y_max = min(H - 1, int(math.ceil(max(p0[1], p1[1], p2[1]))))
        if x_min > x_max or y_min > y_max:
            continue

        denom = (p1[1] - p2[1]) * (p0[0] - p2[0]) + (p2[0] - p1[0]) * (p0[1] - p2[1])
        if abs(denom) < 1e-6:
            continue

        yy, xx = np.mgrid[y_min : y_max + 1, x_min : x_max + 1].astype(np.float32)
        px = xx + 0.5
        py = yy + 0.5
        w0 = ((p1[1] - p2[1]) * (px - p2[0]) + (p2[0] - p1[0]) * (py - p2[1])) / denom
        w1 = ((p2[1] - p0[1]) * (px - p2[0]) + (p0[0] - p2[0]) * (py - p2[1])) / denom
        w2 = 1.0 - w0 - w1
        inside = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4)
        if not np.any(inside):
            continue

        w0_i = np.clip(w0[inside], 0.0, 1.0)
        w1_i = np.clip(w1[inside], 0.0, 1.0)
        w2_i = np.clip(w2[inside], 0.0, 1.0)

        iz0, iz1, iz2 = pts_inv_z[i0], pts_inv_z[i1], pts_inv_z[i2]
        inv_z = w0_i * iz0 + w1_i * iz1 + w2_i * iz2
        u = (w0_i * uvs[i0, 0] * iz0 + w1_i * uvs[i1, 0] * iz1 + w2_i * uvs[i2, 0] * iz2) / np.maximum(1e-6, inv_z)
        v = (w0_i * uvs[i0, 1] * iz0 + w1_i * uvs[i1, 1] * iz1 + w2_i * uvs[i2, 1] * iz2) / np.maximum(1e-6, inv_z)

        val = np.clip(sample_fn(u, v) * weight, 0.0, 1.0)
        sub = canvas_luma[y_min : y_max + 1, x_min : x_max + 1]
        cur = sub[inside]
        if blend_mode == "screen":
            sub[inside] = 1.0 - (1.0 - cur) * (1.0 - val)
        elif blend_mode == "add":
            sub[inside] = np.clip(cur + val, 0.0, 1.0)
        else:
            sub[inside] = np.maximum(cur, val)


def mode_cube_3d_sequence(args) -> List[str]:
    """Deterministically renders a seamless N-frame tumbling 3D translucent energy cube
    using SWORN's T_Mask_88 (edge wireframe) and T_Mask_89 (translucent glass face + border),
    reproducing SWORN's SG FX Orb Particle Fresnel energy cube without opaque black interiors.
    """
    edge_tex = load_luma(args.inputs[0])
    glass_tex = load_luma(args.inputs[1]) if len(args.inputs) > 1 else edge_tex

    S = args.canvas_size
    N = args.frames
    # Unit cube vertices (-1..+1)
    verts = np.array(
        [
            [-1, -1, -1],
            [1, -1, -1],
            [1, 1, -1],
            [-1, 1, -1],
            [-1, -1, 1],
            [1, -1, 1],
            [1, 1, 1],
            [-1, 1, 1],
        ],
        dtype=np.float32,
    )
    # 6 faces with outward CCW vertex ordering
    faces = [
        (4, 5, 6, 7),  # +Z
        (1, 0, 3, 2),  # -Z
        (5, 1, 2, 6),  # +X
        (0, 4, 7, 3),  # -X
        (7, 6, 2, 3),  # +Y
        (0, 1, 5, 4),  # -Y
    ]
    uvs = np.array([[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0]], dtype=np.float32)

    prefix = args.out[:-4] if args.out.lower().endswith(".png") else args.out
    os.makedirs(os.path.dirname(os.path.abspath(prefix)), exist_ok=True)
    outputs = []

    cam_dist = 5.4
    # Scale factor so the rotating cube occupies fit_fraction of canvas cleanly
    proj_scale = S * 0.5 * args.fit_fraction * (cam_dist - 1.732) / 1.78

    for fi in range(N):
        phase = 2.0 * math.pi * (fi / max(1, N))
        # Cube has 90-deg symmetry around Y -> 0..pi/2 + periodic pitch/roll produces a 100% seamless loop
        ay = (math.pi * 0.5) * (fi / max(1, N))
        ax = math.radians(28.0 + 7.0 * math.sin(phase))
        az = math.radians(16.0 + 7.0 * math.cos(phase))

        cy_a, sy_a = math.cos(ay), math.sin(ay)
        cx_a, sx_a = math.cos(ax), math.sin(ax)
        cz_a, sz_a = math.cos(az), math.sin(az)

        Ry = np.array([[cy_a, 0, sy_a], [0, 1, 0], [-sy_a, 0, cy_a]], dtype=np.float32)
        Rx = np.array([[1, 0, 0], [0, cx_a, -sx_a], [0, sx_a, cx_a]], dtype=np.float32)
        Rz = np.array([[cz_a, -sz_a, 0], [sz_a, cz_a, 0], [0, 0, 1]], dtype=np.float32)
        R = Rz @ Rx @ Ry

        rv = verts @ R.T
        # Camera looks from +Z toward origin; depth = cam_dist - z
        depth = cam_dist - rv[:, 2]
        inv_z = 1.0 / np.maximum(0.5, depth)
        sx = S * 0.5 + rv[:, 0] * proj_scale * inv_z
        sy = S * 0.5 - rv[:, 1] * proj_scale * inv_z
        pts_all = np.stack([sx, sy], axis=1)

        # Sort faces back-to-front by average rotated Z
        face_order = []
        for idx_f in faces:
            v0, v1, v2, v3 = rv[idx_f[0]], rv[idx_f[1]], rv[idx_f[2]], rv[idx_f[3]]
            normal = np.cross(v1 - v0, v2 - v0)
            norm_len = float(np.linalg.norm(normal))
            nz = float(normal[2] / max(1e-6, norm_len))
            avg_z = float((v0[2] + v1[2] + v2[2] + v3[2]) * 0.25)
            face_order.append((avg_z, nz, idx_f))
        face_order.sort(key=lambda t: t[0])

        luma = np.zeros((S, S), dtype=np.float32)
        for _, nz, idx_f in face_order:
            pts_f = pts_all[list(idx_f)]
            iz_f = inv_z[list(idx_f)]
            is_front = nz >= 0.0
            ndotv = abs(nz)

            if args.dark_backing:
                # Translucent obsidian glass body silhouette (matches cube volume cleanly)
                def sample_dark(u, v):
                    e = sample_bilinear(edge_tex, u, v)
                    g = sample_bilinear(glass_tex, u, v)
                    return np.clip(0.58 + 0.22 * g + 0.20 * e, 0.0, 1.0)

                w_face = 1.0 if is_front else 0.72
                _rasterize_textured_quad(luma, pts_f, iz_f, uvs, sample_dark, w_face, blend_mode="max")
            else:
                # Translucent energy cube: crisp glowing wireframe border + subtle Fresnel glass fill
                fresnel = 1.28 - 0.58 * ndotv
                face_fill = args.face_fill * fresnel
                edge_boost = args.edge_boost

                def sample_cube(u, v, ff=face_fill, eb=edge_boost):
                    e = sample_bilinear(edge_tex, u, v)
                    g = sample_bilinear(glass_tex, u, v)
                    # Add crisp geometric inner-edge highlight near UV boundary so edges stay razor sharp at 256px
                    d_edge = np.minimum(np.minimum(u, 1.0 - u), np.minimum(v, 1.0 - v))
                    crisp_wire = np.exp(-np.power(d_edge / 0.038, 2.0)) * 0.95
                    edge_sig = np.maximum(e, crisp_wire) * eb
                    # Soft translucent cyan glass fill (avoid opaque flat look)
                    glass_sig = np.clip(g * ff, 0.0, 0.55)
                    return np.clip(np.maximum(edge_sig, glass_sig) + glass_sig * 0.28, 0.0, 1.0)

                w_face = 1.0 if is_front else args.back_face_weight
                _rasterize_textured_quad(luma, pts_f, iz_f, uvs, sample_cube, w_face, blend_mode="screen" if not is_front else "max")

        im = apply_curve_and_color(
            luma,
            gamma=args.gamma,
            alpha_power=args.alpha_power,
            glow_boost=args.glow_boost,
            threshold=args.threshold,
            halo_radius=args.halo_radius,
            halo_strength=args.halo_strength,
            grayscale_neutral=args.grayscale_neutral,
            tint_hex=args.tint_hex,
            dark_backing=args.dark_backing,
            dark_dilate_radius=args.dark_dilate_radius,
            premultiply_alpha=args.premultiply_alpha,
        )
        im = composite_overlay(im, args.overlay)
        out_path = f"{prefix}{fi + 1:04d}.png"
        im.save(out_path, format="PNG", optimize=False)
        outputs.append(out_path)
    return outputs


def mode_barrier_wall_sequence(args) -> List[str]:
    """Deterministically projects SWORN's vertical wisp curtain (T_Mask_91 + upward-scrolling T_Noise_28)
    onto rising isometric square (and optionally 45-deg diamond octagram) barrier walls, matching
    SWORN's Magic Staff - Heavy - Slam Barrier - Square/Diamond - Wisp layers.
    """
    wisp_tex = load_luma(args.inputs[0])
    noise_tex = load_luma(args.inputs[1]) if len(args.inputs) > 1 else wisp_tex

    S = args.canvas_size
    N = args.frames
    iso_y = args.iso_scale_y
    R = args.wall_radius * (S * 0.5)
    H_max = args.wall_height * (S * 0.5)
    cx = S * 0.5
    # Keep ground polygon centered at exact canvas center (cy = S * 0.5) so SJSON aligns at any Scale with OffsetY = 0
    cy = S * 0.5

    # Build ground polygon edges (circumradius R matches T_Ring_62 / T_Ring_65 octagram vertices)
    angles_sets = [math.radians(args.wall_angle_deg)]
    if args.dual_octagram:
        angles_sets = [0.0, math.radians(45.0)]

    edges = []
    for base_ang in angles_sets:
        corners = []
        for k in range(4):
            a = base_ang + k * (math.pi * 0.5)
            wx = R * math.cos(a)
            wy = R * math.sin(a)
            corners.append((cx + wx, cy + wy * iso_y, wy))
        for k in range(4):
            c0 = corners[k]
            c1 = corners[(k + 1) % 4]
            avg_wy = (c0[2] + c1[2]) * 0.5
            edges.append((avg_wy, len(edges), c0, c1))
    # Sort back-to-front by world Y (negative Y = farther back on screen)
    edges.sort(key=lambda e: e[0])

    prefix = args.out[:-4] if args.out.lower().endswith(".png") else args.out
    os.makedirs(os.path.dirname(os.path.abspath(prefix)), exist_ok=True)
    outputs = []
    uvs = np.array([[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0]], dtype=np.float32)
    ones_iz = np.ones(4, dtype=np.float32)

    for fi in range(N):
        t = fi / max(1, N - 1)
        # Rapid surge upward frames 0..3, lush hold 3..7, upward dissolve frames 7..11
        rise_h = H_max * (0.42 + 0.58 * math.pow(min(1.0, t * 2.2), 0.55))
        env_in = min(1.0, (fi + 1) / 1.5)
        env_out = 1.0 - math.pow(max(0.0, (t - 0.52) / 0.48), 1.35)
        scroll_v = t * 0.95
        erode_cut = max(0.0, (t - 0.45) / 0.55) * 0.68

        luma = np.zeros((S, S), dtype=np.float32)
        for avg_wy, e_idx, c0, c1 in edges:
            # Quad corners: bottom-left (u=0,v=0), bottom-right (u=1,v=0), top-right (u=1,v=1), top-left (u=0,v=1)
            pts_q = np.array(
                [
                    [c0[0], c0[1]],
                    [c1[0], c1[1]],
                    [c1[0], c1[1] - rise_h],
                    [c0[0], c0[1] - rise_h],
                ],
                dtype=np.float32,
            )
            depth_w = 1.0 if avg_wy >= 0.0 else 0.78
            u_off = e_idx * 0.19

            def sample_wall(u, v, uo=u_off):
                # v=0 at floor line, v=1 at top tips -> T_Mask_91 has bright base at row 1.0 and tips toward 0.0
                uu = (u * args.tile_u + uo) % 1.0
                vv_mask = np.clip(1.0 - v, 0.0, 1.0)
                wisp = sample_bilinear(wisp_tex, uu, vv_mask)
                vv_noise = (1.0 - v * 0.72 + scroll_v) % 1.0
                noise = sample_bilinear(noise_tex, (uu * 0.85 + 0.13) % 1.0, vv_noise)
                # Crisp luminous floor anchor fading up into dancing flame wisps
                base_line = np.exp(-np.power(v / 0.09, 2.0)) * 0.75 * (1.0 - erode_cut * 0.9)
                top_fade = np.clip((1.0 - v) / 0.16, 0.0, 1.0)
                corner_aa = np.clip(np.minimum(u, 1.0 - u) / 0.04, 0.0, 1.0)
                body = wisp * (0.42 + 0.88 * noise) * top_fade
                # Erosion dissolve late in lifetime
                eroded = np.clip((body - erode_cut * (0.55 + 0.45 * (1.0 - noise))) / max(0.15, 1.0 - erode_cut * 0.6), 0.0, 1.0)
                return np.clip(np.maximum(eroded, base_line) * corner_aa * env_in * env_out, 0.0, 1.0)

            _rasterize_textured_quad(luma, pts_q, ones_iz, uvs, sample_wall, depth_w, blend_mode="screen")

        im = apply_curve_and_color(
            luma,
            gamma=args.gamma,
            alpha_power=args.alpha_power,
            glow_boost=args.glow_boost,
            threshold=args.threshold,
            halo_radius=args.halo_radius,
            halo_strength=args.halo_strength,
            grayscale_neutral=args.grayscale_neutral,
            tint_hex=args.tint_hex,
            dark_backing=args.dark_backing,
            dark_dilate_radius=args.dark_dilate_radius,
            premultiply_alpha=args.premultiply_alpha,
        )
        im = composite_overlay(im, args.overlay)
        out_path = f"{prefix}{fi + 1:04d}.png"
        im.save(out_path, format="PNG", optimize=False)
        outputs.append(out_path)
    return outputs


def mode_spin_mesh_sequence(args) -> List[str]:
    """Deterministically render a 3D OBJ mesh + albedo/emissive textures spinning 360 deg (e.g., Thrown Axe)."""
    if not args.mesh_input or not os.path.exists(args.mesh_input):
        raise ValueError("spin_mesh_sequence requires --mesh-input <path.obj>")
    # Parse OBJ vertices (v), UVs (vt), and faces (f)
    verts, uvs, faces = [], [], []
    with open(args.mesh_input, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            if line.startswith("v "):
                parts = line.split()
                verts.append([float(parts[1]), float(parts[2]), float(parts[3])])
            elif line.startswith("vt "):
                parts = line.split()
                uvs.append([float(parts[1]), float(parts[2])])
            elif line.startswith("f "):
                parts = line.split()[1:]
                fv, fvt = [], []
                for p in parts:
                    toks = p.split("/")
                    fv.append(int(toks[0]) - 1)
                    fvt.append(int(toks[1]) - 1 if len(toks) > 1 and toks[1] else int(toks[0]) - 1)
                for k in range(1, len(fv) - 1):
                    faces.append((fv[0], fv[k], fv[k + 1], fvt[0], fvt[k], fvt[k + 1]))

    V = np.asarray(verts, dtype=np.float32)
    UV = np.asarray(uvs, dtype=np.float32) if uvs else np.zeros((len(V), 2), dtype=np.float32)
    # Center and normalize mesh to unit radius
    center = (V.min(axis=0) + V.max(axis=0)) * 0.5
    V = V - center
    radius = float(np.max(np.linalg.norm(V, axis=1)))
    if radius > 1e-6:
        V = V / radius

    albedo = np.asarray(Image.open(args.inputs[0]).convert("RGBA"), dtype=np.float32) / 255.0
    if len(args.inputs) > 1:
        em_im = Image.open(args.inputs[1]).convert("RGBA").resize((albedo.shape[1], albedo.shape[0]), Image.Resampling.LANCZOS)
        em = np.asarray(em_im, dtype=np.float32) / 255.0
        albedo[..., :3] = np.clip(albedo[..., :3] + em[..., :3] * 0.65, 0.0, 1.0)
    th, tw = albedo.shape[:2]

    S = args.canvas_size
    nframes = args.frames
    scale_px = S * 0.44 * args.fit_fraction
    cx = cy = S * 0.5

    # Isometric tilt (~32 deg pitch so spinning axe blade reads clearly from Hades 2 camera)
    tilt = math.radians(28.0)
    ct, st = math.cos(tilt), math.sin(tilt)
    Rx_tilt = np.array([[1.0, 0.0, 0.0], [0.0, ct, -st], [0.0, st, ct]], dtype=np.float32)
    # Orient axe broadside to camera (90 deg Y so blade face is visible)
    Ry90 = np.array([[0.0, 0.0, 1.0], [0.0, 1.0, 0.0], [-1.0, 0.0, 0.0]], dtype=np.float32)
    V_base = (V @ Ry90.T)

    light_dir = np.array([0.35, 0.55, 0.76], dtype=np.float32)
    light_dir /= np.linalg.norm(light_dir)

    prefix = args.out
    os.makedirs(os.path.dirname(os.path.abspath(prefix)), exist_ok=True)
    outputs = []
    F_arr = np.asarray(faces, dtype=np.int32)

    for fi in range(nframes):
        ang = (2.0 * math.pi * fi) / max(1, nframes)
        ca, sa = math.cos(ang), math.sin(ang)
        Rz = np.array([[ca, -sa, 0.0], [sa, ca, 0.0], [0.0, 0.0, 1.0]], dtype=np.float32)
        Vr = (V_base @ Rz.T) @ Rx_tilt.T

        buf = np.zeros((S, S, 4), dtype=np.float32)
        zbuf = np.full((S, S), -1e9, dtype=np.float32)

        for v0i, v1i, v2i, t0i, t1i, t2i in F_arr:
            p0, p1, p2 = Vr[v0i], Vr[v1i], Vr[v2i]
            nrm = np.cross(p1 - p0, p2 - p0)
            nl = float(np.linalg.norm(nrm))
            if nl < 1e-7:
                continue
            nrm /= nl
            shade = 0.52 + 0.58 * abs(float(np.dot(nrm, light_dir)))

            x0, y0, z0 = cx + p0[0] * scale_px, cy - p0[1] * scale_px, p0[2]
            x1, y1, z1 = cx + p1[0] * scale_px, cy - p1[1] * scale_px, p1[2]
            x2, y2, z2 = cx + p2[0] * scale_px, cy - p2[1] * scale_px, p2[2]

            minx = max(0, int(math.floor(min(x0, x1, x2))))
            maxx = min(S - 1, int(math.ceil(max(x0, x1, x2))))
            miny = max(0, int(math.floor(min(y0, y1, y2))))
            maxy = min(S - 1, int(math.ceil(max(y0, y1, y2))))
            if minx > maxx or miny > maxy:
                continue

            denom = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
            if abs(denom) < 1e-6:
                continue
            inv_d = 1.0 / denom

            xs = np.arange(minx, maxx + 1, dtype=np.float32) + 0.5
            ys = np.arange(miny, maxy + 1, dtype=np.float32) + 0.5
            gx, gy = np.meshgrid(xs, ys)
            w0 = ((y1 - y2) * (gx - x2) + (x2 - x1) * (gy - y2)) * inv_d
            w1 = ((y2 - y0) * (gx - x2) + (x0 - x2) * (gy - y2)) * inv_d
            w2 = 1.0 - w0 - w1
            inside = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4)
            if not np.any(inside):
                continue

            z = w0 * z0 + w1 * z1 + w2 * z2
            sub_z = zbuf[miny:maxy + 1, minx:maxx + 1]
            mask = inside & (z > sub_z)
            if not np.any(mask):
                continue

            uv0, uv1, uv2 = UV[t0i], UV[t1i], UV[t2i]
            uu = np.mod(w0 * uv0[0] + w1 * uv1[0] + w2 * uv2[0], 1.0)
            vv = np.mod(w0 * uv0[1] + w1 * uv1[1] + w2 * uv2[1], 1.0)
            tx = np.clip((uu * (tw - 1)).astype(np.int32), 0, tw - 1)
            ty = np.clip(((1.0 - vv) * (th - 1)).astype(np.int32), 0, th - 1)
            col = albedo[ty, tx]

            sub_z[mask] = z[mask]
            sub_b = buf[miny:maxy + 1, minx:maxx + 1]
            rgb = np.clip(col[mask, :3] * shade * args.glow_boost, 0.0, 1.0)
            sub_b[mask, 0] = rgb[:, 0]
            sub_b[mask, 1] = rgb[:, 1]
            sub_b[mask, 2] = rgb[:, 2]
            sub_b[mask, 3] = 1.0

        # Optional SWORN twin opposing crimson spinning-blade disc (matches SWORN AxeThrower Projectile VFX)
        if args.twin_blade_disc:
            yy_a, xx_a = np.mgrid[0:S, 0:S].astype(np.float32)
            # Ground-parallel isometric disc (foreshortened ~0.64 vertically)
            iso_y = 0.64
            dx_a = (xx_a - cx) / (scale_px * 1.05)
            dy_a = -(yy_a - cy) / (scale_px * 1.05 * iso_y)
            r_a = np.sqrt(dx_a * dx_a + dy_a * dy_a)
            th_a = np.arctan2(dy_a, dx_a)

            # Two 180-deg opposed sweeping crimson crescent blades rotating with ang
            arc_rad = math.radians(150.0)
            twin_i = np.zeros((S, S), dtype=np.float32)
            twin_rim = np.zeros((S, S), dtype=np.float32)
            for off_th in (0.0, math.pi):
                lead_th = ang + off_th
                dth = (lead_th - th_a) % (2.0 * math.pi)
                in_arc = (dth >= 0.0) & (dth <= arc_rad)
                s_arc = np.clip(1.0 - dth / arc_rad, 0.0, 1.0)  # 1 at leading razor edge, 0 at tail
                # Blade widens near leading head and tapers to a sharp tip at tail
                sin_tip = np.sin(np.clip(s_arc, 0.0, 1.0) * math.pi)
                r_out = 0.94
                r_in = 0.30 + 0.56 * np.power(1.0 - s_arc, 1.3)
                v_rad = (r_a - r_in) / np.maximum(1e-4, r_out - r_in)
                in_r = (v_rad >= 0.0) & (v_rad <= 1.0)
                outer_aa = np.clip((1.0 - np.clip(v_rad, 0.0, 1.0)) / 0.08, 0.0, 1.0)
                inner_aa = np.clip(np.clip(v_rad, 0.0, 1.0) / 0.25, 0.0, 1.0)
                tip_aa = np.clip(sin_tip / 0.18, 0.0, 1.0)
                body = np.where(in_arc & in_r, outer_aa * inner_aa * np.power(s_arc, 0.55) * (0.45 + 0.55 * tip_aa), 0.0)
                rim = np.where(in_arc & in_r, np.power(np.clip(v_rad, 0.0, 1.0), 3.2) * outer_aa * np.power(s_arc, 0.45) * tip_aa, 0.0)
                twin_i = np.maximum(twin_i, body)
                twin_rim = np.maximum(twin_rim, rim)

            # Dark crimson-black center shadow backing so twin bright red blades pop with SWORN contrast
            core_dark = np.exp(-np.power(r_a / 0.48, 2.5)) * 0.72
            outer_glow = np.exp(-np.power((r_a - 0.88) / 0.18, 2.0)) * 0.28

            # Rebuild frame compositing dark core -> dimmed spinning axe mesh -> bright crimson twin blades
            out_buf = np.zeros((S, S, 4), dtype=np.float32)
            # Dark crimson base backing
            out_buf[..., 0] = 0.16 * core_dark
            out_buf[..., 1] = 0.02 * core_dark
            out_buf[..., 2] = 0.03 * core_dark
            out_buf[..., 3] = core_dark

            # Composite dimmed 3D axe inside disc so weapon silhouette stays readable
            axe_a = buf[..., 3] * 0.65
            for c_i in range(3):
                out_buf[..., c_i] = out_buf[..., c_i] * (1.0 - axe_a) + buf[..., c_i] * 0.75 * axe_a
            out_buf[..., 3] = np.clip(np.maximum(out_buf[..., 3], axe_a), 0.0, 1.0)

            # Layer vivid crimson blades + hot coral-pink leading rim (matches SWORN_AxeThrower_in_SWORN!)
            ar, ag, ab = parse_hex_color(args.spin_arc_hex)
            cr, cg, cb = (1.0, 0.72, 0.76)  # bright pink-white hot leading edge
            blade_r = twin_i * ar * 1.15 + twin_rim * cr * 0.95 + outer_glow * ar
            blade_g = twin_i * ag * 1.05 + twin_rim * cg * 0.85 + outer_glow * ag
            blade_b = twin_i * ab * 1.05 + twin_rim * cb * 0.85 + outer_glow * ab
            blade_a = np.clip(np.maximum(twin_i * 0.96, twin_rim) + outer_glow * 0.6, 0.0, 1.0)
            out_buf[..., 0] = np.clip(out_buf[..., 0] * (1.0 - blade_a * 0.6) + blade_r, 0.0, 1.0)
            out_buf[..., 1] = np.clip(out_buf[..., 1] * (1.0 - blade_a * 0.6) + blade_g, 0.0, 1.0)
            out_buf[..., 2] = np.clip(out_buf[..., 2] * (1.0 - blade_a * 0.6) + blade_b, 0.0, 1.0)
            out_buf[..., 3] = np.clip(np.maximum(out_buf[..., 3], blade_a), 0.0, 1.0)
            buf = out_buf
        # Optional glowing spinning crescent motion-blur arc trailing the spinning blade (SWORN AxeThrower VFX)
        elif args.spin_arc_strength > 0.0:
            yy_a, xx_a = np.mgrid[0:S, 0:S].astype(np.float32)
            dx_a = (xx_a - cx) / (scale_px * 1.06)
            dy_a = -(yy_a - cy) / (scale_px * 1.06 * ct)
            r_a = np.sqrt(dx_a * dx_a + dy_a * dy_a)
            th_a = np.arctan2(dy_a, dx_a)
            # Trailing arc spans ~115 deg behind the spinning blade tip (ang + pi/2)
            lead_th = ang + math.pi * 0.5
            dth = (lead_th - th_a) % (2.0 * math.pi)
            arc_rad = math.radians(125.0)
            in_arc = (dth >= 0.0) & (dth <= arc_rad)
            s_arc = np.clip(1.0 - dth / arc_rad, 0.0, 1.0)  # 1 at leading edge, 0 at tail
            r_band = np.exp(-np.power((r_a - 0.86) / 0.14, 2.0))
            arc_i = np.where(in_arc, r_band * np.power(s_arc, 0.75) * args.spin_arc_strength, 0.0)
            ar, ag, ab = parse_hex_color(args.spin_arc_hex)
            # Composite arc behind solid axe pixels, additive glow over edges
            bg_mask = 1.0 - buf[..., 3]
            buf[..., 0] = np.clip(buf[..., 0] + arc_i * ar * (0.28 + 0.72 * bg_mask), 0.0, 1.0)
            buf[..., 1] = np.clip(buf[..., 1] + arc_i * ag * (0.28 + 0.72 * bg_mask), 0.0, 1.0)
            buf[..., 2] = np.clip(buf[..., 2] + arc_i * ab * (0.28 + 0.72 * bg_mask), 0.0, 1.0)
            buf[..., 3] = np.clip(np.maximum(buf[..., 3], arc_i * 0.92), 0.0, 1.0)

        # Subtle crimson spin-blur halo around the spinning axe silhouette
        if args.halo_radius > 0.0 and args.halo_strength > 0.0:
            a_im = Image.fromarray(np.clip(buf[..., 3] * 255.0, 0, 255).astype(np.uint8), mode="L")
            blur_a = np.asarray(a_im.filter(ImageFilter.GaussianBlur(radius=args.halo_radius)), dtype=np.float32) / 255.0
            rim = np.clip(blur_a * (1.0 - buf[..., 3]) * args.halo_strength, 0.0, 1.0)
            tr, tg, tb = parse_hex_color(args.tint_hex) if args.tint_hex else (1.0, 0.28, 0.20)
            buf[..., 0] = np.clip(buf[..., 0] + rim * tr, 0.0, 1.0)
            buf[..., 1] = np.clip(buf[..., 1] + rim * tg, 0.0, 1.0)
            buf[..., 2] = np.clip(buf[..., 2] + rim * tb, 0.0, 1.0)
            buf[..., 3] = np.clip(np.maximum(buf[..., 3], rim), 0.0, 1.0)

        if args.premultiply_alpha:
            for c in range(3):
                buf[..., c] = np.minimum(buf[..., c], buf[..., 3])

        im = Image.fromarray(np.clip(np.round(buf * 255.0), 0, 255).astype(np.uint8), mode="RGBA")
        im = composite_overlay(im, args.overlay)
        out_path = f"{prefix}{fi + 1:04d}.png"
        im.save(out_path, format="PNG", optimize=False)
        outputs.append(out_path)
    return outputs


def mode_charge_bow_arc(args) -> List[str]:
    """Deterministically warp a SWORN trail/mask texture into a curved parabolic bow-wave
    crescent pointing +X (e.g., SWORN Boar Charge & Snake Lunge nose-shield arc), with zero square edges.
    """
    src = load_luma(args.inputs[0])
    cw = args.canvas_width or args.canvas_size
    ch = args.canvas_height or args.canvas_size
    yy, xx = np.mgrid[0:ch, 0:cw].astype(np.float32)
    # Normalized coords in [-1, 1]; bow curves around +X nose at x ~ +0.86
    nx = (xx - (cw - 1) * 0.5) / max(1.0, cw * 0.5)
    ny = (yy - (ch - 1) * 0.5) / max(1.0, ch * 0.5)

    # Parabolic bow front: x_front(y) = x_nose - curvature * y^2
    x_nose = 0.84
    curvature = 1.05
    x_front = x_nose - curvature * (ny * ny)
    # Distance behind bow front along -X
    depth = x_front - nx
    # Thickness tapers smoothly to 0 at top & bottom tips (|y| -> 0.92)
    y_env = np.clip(1.0 - np.power(np.abs(ny) / 0.92, 2.2), 0.0, 1.0)
    max_thick = 0.24 + 0.26 * y_env
    v = depth / np.maximum(1e-4, max_thick)  # 0 at leading bow edge, 1 at trailing inner edge
    in_bow = (depth >= 0.0) & (v <= 1.0) & (y_env > 0.01)

    u_tex = np.clip((ny + 0.92) / 1.84, 0.0, 1.0)
    v_tex = np.clip(v, 0.0, 1.0)
    tex_s = sample_bilinear(src, u_tex, v_tex)

    front_aa = np.clip(v / 0.14, 0.0, 1.0)
    back_fade = np.power(np.clip(1.0 - v, 0.0, 1.0), 1.65)
    rim = np.exp(-np.power((v - 0.14) / 0.10, 2.0)) * 1.15
    body = front_aa * back_fade * (0.45 + 0.55 * tex_s) * 0.90
    luma = np.where(in_bow, np.clip((rim + body) * np.power(y_env, 0.65), 0.0, 1.0), 0.0)

    im = apply_curve_and_color(
        luma,
        gamma=args.gamma,
        alpha_power=args.alpha_power,
        glow_boost=args.glow_boost,
        threshold=args.threshold,
        halo_radius=args.halo_radius,
        halo_strength=args.halo_strength,
        grayscale_neutral=args.grayscale_neutral,
        tint_hex=args.tint_hex,
        core_hex=args.core_hex,
        dark_backing=args.dark_backing,
        dark_dilate_radius=args.dark_dilate_radius,
        premultiply_alpha=args.premultiply_alpha,
    )
    im = composite_overlay(im, args.overlay)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    im.save(args.out, format="PNG", optimize=False)
    return [args.out]



def mode_tapered_bolt(args) -> List[str]:
    """Deterministically shape a SWORN trail/mask texture into a sleek directional tapered
    spear/streak/horn pointing +X with smooth tip & tail fade and zero square edges.
    """
    src = load_luma(args.inputs[0])
    cw = args.canvas_width or args.canvas_size
    ch = args.canvas_height or args.canvas_size
    yy, xx = np.mgrid[0:ch, 0:cw].astype(np.float32)
    u = xx / max(1.0, cw - 1)  # 0 (tail left) -> 1 (tip right +X)
    ny = (yy - (ch - 1) * 0.5) / max(1.0, ch * 0.5)  # -1..+1

    # Teardrop/spear envelope: tapers to sharp point at u=0.95 (+X) and fades smoothly at tail u=0.05 (-X)
    head_env = np.clip((0.95 - u) / 0.25, 0.0, 1.0)
    tail_env = np.clip((u - 0.04) / 0.55, 0.0, 1.0)
    half_w = np.maximum(0.02, 0.52 * np.power(head_env, 0.65) * np.power(tail_env, 0.55))
    wy = np.abs(ny) / half_w
    y_mask = np.clip(1.0 - wy, 0.0, 1.0)
    y_mask = np.power(y_mask, 1.25)

    v_tex = np.clip(0.5 + 0.5 * ny / np.maximum(0.15, half_w), 0.0, 1.0)
    tex_s = sample_bilinear(src, np.clip(u, 0.0, 1.0), v_tex)
    core = np.exp(-np.power(wy / 0.45, 2.0)) * 0.65
    luma = np.clip((core + 0.55 * tex_s) * y_mask * np.power(head_env, 0.45) * np.power(tail_env, 0.75), 0.0, 1.0)

    im = apply_curve_and_color(
        luma,
        gamma=args.gamma,
        alpha_power=args.alpha_power,
        glow_boost=args.glow_boost,
        threshold=args.threshold,
        halo_radius=args.halo_radius,
        halo_strength=args.halo_strength,
        grayscale_neutral=args.grayscale_neutral,
        tint_hex=args.tint_hex,
        core_hex=args.core_hex,
        dark_backing=args.dark_backing,
        dark_dilate_radius=args.dark_dilate_radius,
        premultiply_alpha=args.premultiply_alpha,
    )
    im = composite_overlay(im, args.overlay)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    im.save(args.out, format="PNG", optimize=False)
    return [args.out]



def mode_icon_rgba(args) -> List[str]:
    """Deterministically resize/center a full-color RGBA SWORN UI/weapon/hammer icon
    into a square transparent canvas while preserving original hue, shading, and alpha.
    """
    src = Image.open(args.inputs[0]).convert("RGBA")
    cw = args.canvas_width or args.canvas_size
    ch = args.canvas_height or args.canvas_size
    inner_w = args.inner_size or cw
    inner_h = args.inner_size or ch
    if src.size != (inner_w, inner_h):
        w, h = src.size
        scale = min(inner_w / max(1, w), inner_h / max(1, h))
        nw = max(1, int(round(w * scale)))
        nh = max(1, int(round(h * scale)))
        resized = src.resize((nw, nh), Image.Resampling.LANCZOS)
    else:
        resized = src

    out = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ox = (cw - resized.width) // 2
    oy = (ch - resized.height) // 2
    out.paste(resized, (ox, oy))

    if args.radial_fade > 0.0:
        arr_rf = np.asarray(out, dtype=np.float32) / 255.0
        yy, xx = np.mgrid[0:ch, 0:cw].astype(np.float32)
        dx = (xx - (cw - 1) * 0.5) / max(1.0, cw * 0.5)
        dy = (yy - (ch - 1) * 0.5) / max(1.0, ch * 0.5)
        r = np.sqrt(dx * dx + dy * dy)
        r_in = args.radial_fade * 0.90
        r_out = args.radial_fade
        mask = np.clip((r_out - r) / max(1e-4, r_out - r_in), 0.0, 1.0)
        mask = mask * mask * (3.0 - 2.0 * mask)
        arr_rf[..., 3] *= mask
        out = Image.fromarray(np.round(np.clip(arr_rf, 0.0, 1.0) * 255.0).astype(np.uint8), mode="RGBA")

    if args.premultiply_alpha:
        arr = np.asarray(out, dtype=np.float32) / 255.0
        for c in range(3):
            arr[..., c] *= arr[..., 3]
        out = Image.fromarray(np.round(arr * 255.0).astype(np.uint8), mode="RGBA")

    out = composite_overlay(out, args.overlay)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    out.save(args.out, format="PNG", optimize=False)
    return [args.out]


def mode_shockwave_ring(args) -> List[str]:
    """Deterministically synthesize a crisp circular shockwave/whirlwind/telegraph ring from SWORN
    trail/ring/rune textures with a razor outer crest, optional translucent interior danger fill,
    optional dark-ink inner shadow wake (for SWORN alpha-blended green-on-grass contrast),
    and optional radial-faded inner emblem — guaranteed zero square canvas clipping.
    """
    src = load_luma(args.inputs[0])
    S = args.canvas_size
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    dx = (xx - (S - 1) * 0.5) / max(1.0, S * 0.5)
    dy = (yy - (S - 1) * 0.5) / max(1.0, S * 0.5)
    r = np.sqrt(dx * dx + dy * dy)
    ang = (np.arctan2(dy, dx) / (2.0 * math.pi)) % 1.0

    r_in = args.inner_radius
    r_out = min(0.96, args.outer_radius)
    band_w = max(0.05, r_out - r_in)
    # Normalized position across the ring band: 0 at inner edge, 1 at outer edge
    t_band = (r - r_in) / band_w
    in_band = (t_band >= 0.0) & (t_band <= 1.0)
    t_c = np.clip(t_band, 0.0, 1.0)

    # Sample primary SWORN texture along circumference & radial band for organic fibrous texture
    u_tex = (ang * args.tile_u) % 1.0
    v_tex = np.clip(1.0 - t_c, 0.0, 1.0)
    tex_s = sample_bilinear(src, u_tex, v_tex)

    outer_aa = np.clip((1.0 - t_c) / 0.14, 0.0, 1.0)
    inner_aa = np.clip(t_c / 0.32, 0.0, 1.0)
    # Razor-bright outer shockwave crest + fibrous inward trail
    crest = np.exp(-np.power((t_c - 0.84) / 0.14, 2.0)) * outer_aa * 1.12
    body = inner_aa * outer_aa * np.power(t_c, 0.85) * (0.48 + 0.52 * tex_s) * 0.82
    ring_luma = np.where(in_band, np.clip(np.maximum(crest, body) + crest * 0.22, 0.0, 1.0), 0.0)

    # Optional two-color alpha-blended composition (e.g. SWORN dark-crimson fill + bright red rim,
    # or SWORN dark-ink inner wake + vivid neon-emerald crest so sprites never clip to white on grass!)
    if args.ring_fill_hex or args.ring_inner_dark > 0.0:
        outer_vign = np.clip((0.98 - r) / 0.04, 0.0, 1.0)
        rgba_f = np.zeros((S, S, 4), dtype=np.float32)

        # 1. Optional translucent interior fill with its own darker color (--ring-fill-hex)
        if args.ring_fill > 0.0:
            fill_mask = np.clip((r_out - r) / max(0.03, band_w * 0.4), 0.0, 1.0)
            fill_a = np.clip(fill_mask * (0.65 + 0.35 * np.power(np.clip(r / max(0.1, r_out), 0.0, 1.0), 1.4)) * args.ring_fill, 0.0, 1.0)
            fr, fg, fb = parse_hex_color(args.ring_fill_hex) if args.ring_fill_hex else parse_hex_color(args.tint_hex or "#FFFFFF")
            rgba_f[..., 0] = fr * fill_a
            rgba_f[..., 1] = fg * fill_a
            rgba_f[..., 2] = fb * fill_a
            rgba_f[..., 3] = fill_a

        # 2. Optional dark forest-black comic ink shadow wake trailing behind the bright outer crest
        if args.ring_inner_dark > 0.0:
            # Dark wake extends smoothly behind the bright outer rim (from r_in - 0.14 up to r_out)
            r_dk_in = max(0.05, r_in - 0.18)
            t_dk = np.clip((r - r_dk_in) / max(0.06, r_out - r_dk_in), 0.0, 1.0)
            in_dk = (r >= r_dk_in) & (r <= r_out)
            dk_env = np.where(in_dk, np.clip(t_dk / 0.45, 0.0, 1.0) * np.clip((1.0 - t_dk) / 0.08, 0.0, 1.0), 0.0)
            dk_a = np.clip(dk_env * (0.55 + 0.45 * tex_s) * args.ring_inner_dark, 0.0, 0.90)
            # Deep dark ink tint (very dark pine-black so neon emerald crest pops like SWORN!)
            dr_c, dg_c, db_c = (0.02, 0.07, 0.03)
            # Porter-Duff over onto rgba_f
            inv = 1.0 - dk_a
            rgba_f[..., 0] = dr_c * dk_a + rgba_f[..., 0] * inv
            rgba_f[..., 1] = dg_c * dk_a + rgba_f[..., 1] * inv
            rgba_f[..., 2] = db_c * dk_a + rgba_f[..., 2] * inv
            rgba_f[..., 3] = dk_a + rgba_f[..., 3] * inv

        # 3. Vivid colored outer crest + optional inner emblem
        rim_luma = ring_luma.copy()
        if args.combine_max and len(args.inputs) > 1:
            emb = load_luma(args.inputs[1])
            emb_sz = max(16, int(round(S * args.secondary_scale)))
            emb_im = Image.fromarray((emb * 255.0).astype(np.uint8), mode="L").resize((emb_sz, emb_sz), Image.Resampling.LANCZOS)
            can = Image.new("L", (S, S), 0)
            can.paste(emb_im, ((S - emb_sz) // 2, (S - emb_sz) // 2))
            emb_arr = np.asarray(can, dtype=np.float32) / 255.0
            emb_fade = np.clip((r_out * 0.90 - r) / max(0.08, r_out * 0.22), 0.0, 1.0)
            emb_fade = emb_fade * emb_fade * (3.0 - 2.0 * emb_fade)
            rim_luma = np.maximum(rim_luma, emb_arr * emb_fade * args.secondary_weight)

        rim_im = apply_curve_and_color(
            np.clip(rim_luma * outer_vign, 0.0, 1.0),
            gamma=args.gamma,
            alpha_power=args.alpha_power,
            glow_boost=args.glow_boost,
            threshold=args.threshold,
            halo_radius=args.halo_radius,
            halo_strength=args.halo_strength,
            grayscale_neutral=args.grayscale_neutral,
            tint_hex=args.tint_hex,
            core_hex=args.core_hex,
            dark_backing=args.dark_backing,
            dark_dilate_radius=args.dark_dilate_radius,
            premultiply_alpha=True,
        )
        rim_f = np.asarray(rim_im, dtype=np.float32) / 255.0
        # Composite premultiplied bright rim OVER dark wake / crimson fill
        inv_r = 1.0 - rim_f[..., 3]
        out_f = np.zeros((S, S, 4), dtype=np.float32)
        for c_i in range(3):
            out_f[..., c_i] = np.clip(rim_f[..., c_i] + rgba_f[..., c_i] * inv_r, 0.0, 1.0)
        out_f[..., 3] = np.clip((rim_f[..., 3] + rgba_f[..., 3] * inv_r) * outer_vign, 0.0, 1.0)
        if args.premultiply_alpha:
            for c_i in range(3):
                out_f[..., c_i] = np.minimum(out_f[..., c_i], out_f[..., 3])
        im = Image.fromarray(np.round(out_f * 255.0).astype(np.uint8), mode="RGBA")
        im = composite_overlay(im, args.overlay)
        os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
        im.save(args.out, format="PNG", optimize=False)
        return [args.out]

    # Legacy single-pass path (100% unchanged for backwards compatibility!)
    # Optional translucent interior fill (e.g. crimson danger telegraph disc inside ring)
    if args.ring_fill > 0.0:
        fill_mask = np.clip((r_out - r) / max(0.04, band_w * 0.5), 0.0, 1.0)
        fill_grad = (0.35 + 0.65 * np.power(np.clip(r / max(0.1, r_out), 0.0, 1.0), 1.4)) * args.ring_fill
        ring_luma = np.maximum(ring_luma, fill_mask * fill_grad)

    # Optional inner emblem/rune/petal texture cleanly masked inside the ring
    if args.combine_max and len(args.inputs) > 1:
        emb = load_luma(args.inputs[1])
        emb_sz = max(16, int(round(S * args.secondary_scale)))
        emb_im = Image.fromarray((emb * 255.0).astype(np.uint8), mode="L").resize((emb_sz, emb_sz), Image.Resampling.LANCZOS)
        can = Image.new("L", (S, S), 0)
        can.paste(emb_im, ((S - emb_sz) // 2, (S - emb_sz) // 2))
        emb_arr = np.asarray(can, dtype=np.float32) / 255.0
        emb_fade = np.clip((r_out * 0.90 - r) / max(0.08, r_out * 0.22), 0.0, 1.0)
        emb_fade = emb_fade * emb_fade * (3.0 - 2.0 * emb_fade)
        ring_luma = np.maximum(ring_luma, emb_arr * emb_fade * args.secondary_weight)

    # Hard circular canvas vignette to guarantee zero square border ever touches edges
    outer_vign = np.clip((0.98 - r) / 0.05, 0.0, 1.0)
    luma = np.clip(ring_luma * outer_vign, 0.0, 1.0)

    im = apply_curve_and_color(
        luma,
        gamma=args.gamma,
        alpha_power=args.alpha_power,
        glow_boost=args.glow_boost,
        threshold=args.threshold,
        halo_radius=args.halo_radius,
        halo_strength=args.halo_strength,
        grayscale_neutral=args.grayscale_neutral,
        tint_hex=args.tint_hex,
        core_hex=args.core_hex,
        dark_backing=args.dark_backing,
        dark_dilate_radius=args.dark_dilate_radius,
        premultiply_alpha=args.premultiply_alpha,
    )
    im = composite_overlay(im, args.overlay)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    im.save(args.out, format="PNG", optimize=False)
    return [args.out]



def mode_vertical_pillar_beam(args) -> List[str]:
    """Deterministically shape SWORN streak/mask textures into a dramatic tall tapered vertical
    energy eruption pillar/lance (rising from ground base at bottom to blazing spire at top)
    with zero square borders.
    """
    src = load_luma(args.inputs[0])
    sec = load_luma(args.inputs[1]) if len(args.inputs) > 1 else None
    cw = args.canvas_width or args.canvas_size
    ch = args.canvas_height or args.canvas_size
    yy, xx = np.mgrid[0:ch, 0:cw].astype(np.float32)
    nx = (xx - (cw - 1) * 0.5) / max(1.0, cw * 0.5)  # -1..+1 horizontally
    v = 1.0 - (yy / max(1.0, ch - 1))  # 0 at bottom ground base -> 1 at top tip

    # Flared energy impact base at bottom tapering gracefully into a fierce upward lance
    base_flare = 0.24 * np.exp(-np.power((v - 0.11) / 0.095, 2.0))
    half_w = np.maximum(0.03, 0.50 * np.power(np.clip(1.0 - v * 0.88, 0.02, 1.0), 0.72) + base_flare)
    wx = np.abs(nx) / half_w
    x_mask = np.power(np.clip(1.0 - wx, 0.0, 1.0), 1.35)

    # Smooth ground anchor fade (v=0..0.06) and tall wispy top tip fade (v=0.72..0.98)
    bot_fade = np.clip((v - 0.02) / 0.08, 0.0, 1.0)
    top_fade = np.clip((0.97 - v) / 0.24, 0.0, 1.0)
    v_env = (bot_fade * bot_fade * (3.0 - 2.0 * bot_fade)) * np.power(top_fade, 0.85)

    # Sample SWORN mask texture vertically (swap u/v so horizontal streaks flow upward!)
    u_tex = np.clip(0.5 + 0.5 * nx / np.maximum(0.18, half_w), 0.0, 1.0)
    v_tex = np.clip(v, 0.0, 1.0)
    tex_s = sample_bilinear(src, v_tex, u_tex)
    if sec is not None and args.combine_max:
        sec_s = sample_bilinear(sec, u_tex, v_tex)
        tex_s = np.maximum(tex_s, sec_s * args.secondary_weight)

    # White-hot central energy lance + fiery outer plasma wisps + bright ground impact bloom
    core_lance = np.exp(-np.power(wx / 0.34, 2.0)) * np.clip(1.12 - v * 0.55, 0.0, 1.0) * 0.92
    ground_bloom = np.exp(-np.power(nx / 0.55, 2.0)) * np.exp(-np.power((v - 0.11) / 0.08, 2.0)) * 0.75
    plasma_body = (0.38 + 0.68 * tex_s) * x_mask * 0.88
    luma = np.clip((np.maximum(core_lance, plasma_body) + ground_bloom * 0.55) * v_env, 0.0, 1.0)

    im = apply_curve_and_color(
        luma,
        gamma=args.gamma,
        alpha_power=args.alpha_power,
        glow_boost=args.glow_boost,
        threshold=args.threshold,
        halo_radius=args.halo_radius,
        halo_strength=args.halo_strength,
        grayscale_neutral=args.grayscale_neutral,
        tint_hex=args.tint_hex,
        core_hex=args.core_hex,
        dark_backing=args.dark_backing,
        dark_dilate_radius=args.dark_dilate_radius,
        premultiply_alpha=args.premultiply_alpha,
    )
    im = composite_overlay(im, args.overlay)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    im.save(args.out, format="PNG", optimize=False)
    return [args.out]


def mode_spell_orb_medallion(args) -> List[str]:
    """Circular golden medallion orb from a square SWORN Spell Icon (matches Hub Spell Select pedestal orb)."""
    S = args.canvas_size
    src = Image.open(args.inputs[0]).convert("RGBA")
    inner_d = max(16, int(round(S * 0.78)))
    src_r = src.resize((inner_d, inner_d), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    off = (S - inner_d) // 2
    canvas.paste(src_r, (off, off))
    arr = np.asarray(canvas, dtype=np.float32) / 255.0

    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    nx = (xx + 0.5 - S * 0.5) / (S * 0.5)
    ny = (yy + 0.5 - S * 0.5) / (S * 0.5)
    r = np.sqrt(nx * nx + ny * ny)

    r_orb = 0.76
    orb_mask = np.clip((r_orb - r) / 0.035, 0.0, 1.0)
    # 3D spherical lighting: bright warm highlight at upper-left, deeper amber at lower-right
    nz = np.sqrt(np.clip(1.0 - np.minimum(r / r_orb, 1.0) ** 2, 0.0, 1.0))
    light = np.clip(0.72 + 0.42 * (-0.35 * nx - 0.55 * ny + 0.75 * nz), 0.52, 1.25)
    spec = np.exp(-((nx + 0.25) ** 2 + (ny + 0.28) ** 2) / 0.14) * 0.22 * orb_mask

    # Crisp dark ink border + bright golden bevel rim + soft warm outer aura
    rim_gold = np.exp(-((r - (r_orb - 0.035)) / 0.035) ** 2) * 0.55
    rim_ink = np.exp(-((r - (r_orb + 0.005)) / 0.022) ** 2)
    outer_glow = np.exp(-((np.maximum(0.0, r - r_orb)) / 0.12) ** 2) * 0.42 * (r >= r_orb - 0.02)

    out_r = arr[..., 0] * light + spec + rim_gold * 1.00
    out_g = arr[..., 1] * light + spec * 0.92 + rim_gold * 0.82
    out_b = arr[..., 2] * light + spec * 0.55 + rim_gold * 0.28

    # Blend ink outline cleanly on orb boundary
    ink_f = np.clip(rim_ink * 0.88, 0.0, 0.92)
    out_r = out_r * (1.0 - ink_f) + 0.06 * ink_f
    out_g = out_g * (1.0 - ink_f) + 0.04 * ink_f
    out_b = out_b * (1.0 - ink_f) + 0.02 * ink_f

    alpha = np.clip(np.maximum(orb_mask, np.maximum(rim_ink * 0.95, outer_glow)), 0.0, 1.0)
    # Outside orb, tint outer glow warm golden
    out_r = np.where(orb_mask > 0.05, out_r, 1.00 * outer_glow)
    out_g = np.where(orb_mask > 0.05, out_g, 0.78 * outer_glow)
    out_b = np.where(orb_mask > 0.05, out_b, 0.24 * outer_glow)

    if args.premultiply_alpha:
        out_r = np.minimum(np.clip(out_r, 0.0, 1.0), alpha)
        out_g = np.minimum(np.clip(out_g, 0.0, 1.0), alpha)
        out_b = np.minimum(np.clip(out_b, 0.0, 1.0), alpha)
    else:
        out_r = np.clip(out_r, 0.0, 1.0)
        out_g = np.clip(out_g, 0.0, 1.0)
        out_b = np.clip(out_b, 0.0, 1.0)

    rgba = np.zeros((S, S, 4), dtype=np.uint8)
    rgba[..., 0] = np.round(out_r * 255.0).astype(np.uint8)
    rgba[..., 1] = np.round(out_g * 255.0).astype(np.uint8)
    rgba[..., 2] = np.round(out_b * 255.0).astype(np.uint8)
    rgba[..., 3] = np.round(alpha * 255.0).astype(np.uint8)
    im = Image.fromarray(rgba, mode="RGBA")
    im = composite_overlay(im, args.overlay)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    im.save(args.out, format="PNG", optimize=False)
    return [args.out]


def mode_fresnel_bubble_sequence(args) -> List[str]:
    """Seamless animated translucent 3D Fresnel glass/energy bubble sphere (e.g. Arcane Shield)."""
    S = args.canvas_size
    n_frames = max(1, args.frames)
    n1 = load_luma(args.inputs[0])
    n2 = load_luma(args.inputs[1]) if len(args.inputs) > 1 else n1

    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    nx = (xx + 0.5 - S * 0.5) / (S * 0.5)
    ny = (yy + 0.5 - S * 0.5) / (S * 0.5)
    r = np.sqrt(nx * nx + ny * ny)
    r_sph = 0.86
    rn = r / r_sph
    inside = np.clip((1.0 - rn) / 0.035, 0.0, 1.0)
    nz = np.sqrt(np.clip(1.0 - np.minimum(rn, 1.0) ** 2, 0.0, 1.0))

    # Spherical UV coordinates for scrolling noise caustics
    theta = np.arctan2(ny, nx) / (2.0 * math.pi) + 0.5
    phi = np.arccos(np.clip(nz, 0.0, 1.0)) / (0.5 * math.pi)
    fresnel = np.power(1.0 - nz, 2.15) * inside
    rim_ring = np.exp(-((rn - 0.96) / 0.045) ** 2)
    spec_hi = np.exp(-((nx + 0.32) ** 2 + (ny + 0.34) ** 2) / 0.10) * 0.45 * inside

    def sample_wrap(tex, u, v):
        th, tw = tex.shape
        ux = np.mod(u, 1.0) * (tw - 1)
        vy = np.mod(v, 1.0) * (th - 1)
        x0 = np.floor(ux).astype(np.int32)
        y0 = np.floor(vy).astype(np.int32)
        x1 = (x0 + 1) % tw
        y1 = (y0 + 1) % th
        fx = ux - x0
        fy = vy - y0
        return (
            tex[y0, x0] * (1 - fx) * (1 - fy)
            + tex[y0, x1] * fx * (1 - fy)
            + tex[y1, x0] * (1 - fx) * fy
            + tex[y1, x1] * fx * fy
        )

    out_paths = []
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    for fi in range(n_frames):
        phase = fi / float(n_frames)
        s1 = sample_wrap(n1, theta * 2.0 + phase, phi * 1.4 - phase * 0.5)
        s2 = sample_wrap(n2, theta * 1.5 - phase, phi * 1.8 + phase)
        caustic = np.clip(s1 * 0.65 + s2 * 0.55, 0.0, 1.0)
        # Translucent glassy interior + crisp shimmering Fresnel rim
        luma = np.clip(
            inside * (0.08 + 0.24 * caustic + 0.72 * fresnel * (0.65 + 0.55 * caustic) + spec_hi)
            + rim_ring * (0.65 + 0.35 * caustic),
            0.0,
            1.0,
        )
        im = apply_curve_and_color(
            luma,
            gamma=args.gamma,
            alpha_power=args.alpha_power,
            glow_boost=args.glow_boost,
            threshold=args.threshold,
            halo_radius=args.halo_radius,
            halo_strength=args.halo_strength,
            grayscale_neutral=args.grayscale_neutral,
            tint_hex=args.tint_hex,
            core_hex=args.core_hex,
            dark_backing=args.dark_backing,
            dark_dilate_radius=args.dark_dilate_radius,
            premultiply_alpha=args.premultiply_alpha,
        )
        im = composite_overlay(im, args.overlay)
        out_p = f"{args.out}{fi + 1:04d}.png"
        im.save(out_p, format="PNG", optimize=False)
        out_paths.append(out_p)
    return out_paths


def run_from_argv(argv: List[str]) -> dict:
    p = argparse.ArgumentParser(description="Deterministic SWORN -> Hades 2 VFX sprite transform engine.")
    p.add_argument("--mode", required=True, choices=["luminance_mask", "slice_sheet", "slash_arc_sequence", "polar_radial_burst", "cube_3d_sequence", "barrier_wall_sequence", "spin_mesh_sequence", "charge_bow_arc", "tapered_bolt", "icon_rgba", "shockwave_ring", "vertical_pillar_beam", "spell_orb_medallion", "fresnel_bubble_sequence"])
    p.add_argument("--inputs", nargs="+", required=True, help="One or more raw input PNG paths extracted from SWORN.")
    p.add_argument("--mesh-input", default=None, help="Optional extracted OBJ mesh path (spin_mesh_sequence).")
    p.add_argument("--out", required=True, help="Output PNG path (single) or filename prefix (sequence modes).")
    p.add_argument("--canvas-size", type=int, default=512, help="Square target canvas size (default 512).")
    p.add_argument("--canvas-width", type=int, default=None, help="Override canvas width (e.g., 256 for vertical bolts).")
    p.add_argument("--canvas-height", type=int, default=None, help="Override canvas height (e.g., 512 for vertical bolts).")
    p.add_argument("--inner-size", type=int, default=None, help="Target inner fit size in pixels for icon_rgba (e.g., 116 inside 128 canvas for BoonIcon frame padding).")
    p.add_argument("--fit-fraction", type=float, default=0.94, help="Fraction of canvas occupied when fitting sprites.")
    p.add_argument("--gamma", type=float, default=0.80, help="Luminance gamma curve (<1 boosts midtones/crispness).")
    p.add_argument("--alpha-power", type=float, default=0.85, help="Alpha curve power (<1 increases core opacity).")
    p.add_argument("--glow-boost", type=float, default=1.20, help="HDR-to-LDR brightness multiplier.")
    p.add_argument("--threshold", type=float, default=0.02, help="Black-floor noise cutoff before alpha mapping.")
    p.add_argument("--halo-radius", type=float, default=0.0, help="Optional Gaussian bloom halo radius in pixels.")
    p.add_argument("--halo-strength", type=float, default=0.0, help="Optional bloom halo strength (0..1).")
    p.add_argument("--grayscale-neutral", action="store_true", help="Export neutral R=G=B grayscale (required for God Boon tinting).")
    p.add_argument("--tint-hex", default=None, help="Optional baked hex tint (ignored if --grayscale-neutral is set).")
    p.add_argument("--core-hex", default=None, help="Optional bright-core hex tint for two-tone gradients (ignored if --grayscale-neutral is set).")
    p.add_argument("--spin-arc-strength", type=float, default=0.0, help="Optional glowing crescent spin-blur arc strength in spin_mesh_sequence (default 0.0).")
    p.add_argument("--spin-arc-hex", default="#FF2A1A", help="Hex color for spin_mesh_sequence motion-blur arc (default #FF2A1A).")
    p.add_argument("--twin-blade-disc", action="store_true", help="Render SWORN twin opposing crimson spinning-blade disc in spin_mesh_sequence.")
    p.add_argument("--rotate-deg", type=float, default=0.0, help="Optional rotation in degrees CCW for luminance_mask (e.g. -90 for 90 deg CW).")
    p.add_argument("--radial-fade", type=float, default=0.0, help="Optional circular vignette radius (0..1) to eliminate square edges in luminance_mask.")
    p.add_argument("--edge-fade-x", type=float, default=0.0, help="Optional horizontal left/right edge fade fraction (0..0.5) in luminance_mask.")
    p.add_argument("--edge-fade-y", type=float, default=0.0, help="Optional vertical top/bottom edge fade fraction (0..0.5) in luminance_mask.")
    p.add_argument("--dark-backing", action="store_true", help="Export pure black silhouette for FX_Dark / FX_Terrain_Dark.")
    p.add_argument("--dark-dilate-radius", type=float, default=0.0, help="Optional dilation/blur radius for dark backing.")
    p.add_argument("--premultiply-alpha", action="store_true", help="Enforce RGB <= A premultiplied alpha.")
    p.add_argument("--multiply-erosion", action="store_true", help="Modulate input[0] by input[1] erosion mask.")
    p.add_argument("--combine-max", action="store_true", help="Combine additional inputs using weighted max.")
    p.add_argument("--secondary-weight", type=float, default=0.85, help="Weight for secondary inputs in --combine-max.")
    p.add_argument("--secondary-scale", type=float, default=1.0, help="Optional scale factor (0..1) for secondary inputs in --combine-max (default 1.0).")
    p.add_argument("--overlay", default=None, help="Optional transparent overlay PNG from assets_original/ composited on top.")
    p.add_argument("--flip-x", action="store_true", help="Horizontally mirror output (luminance_mask, e.g. comet trails pointing +X).")
    # slice_sheet options
    p.add_argument("--cols", type=int, default=2, help="Sprite sheet columns (slice_sheet).")
    p.add_argument("--rows", type=int, default=2, help="Sprite sheet rows (slice_sheet).")
    p.add_argument("--auto-crop-cell", action="store_true", help="Trim empty padding per sliced cell before fitting to canvas.")
    p.add_argument("--stretch-x", type=float, default=1.0, help="Horizontal aspect multiplier per cell (e.g., 1.85 for bold lightning bolts).")
    # slash_arc_sequence / polar_radial_burst options
    p.add_argument("--frames", type=int, default=12, help="Frame count (slash_arc_sequence).")
    p.add_argument("--arc-span-deg", type=float, default=165.0, help="Total angular sweep in degrees (slash_arc_sequence).")
    p.add_argument("--inner-radius", type=float, default=0.52, help="Normalized inner radius (0..1).")
    p.add_argument("--outer-radius", type=float, default=0.92, help="Normalized outer radius (0..1).")
    p.add_argument("--taper-power", type=float, default=0.72, help="Tail taper exponent (slash_arc_sequence).")
    p.add_argument("--core-only", action="store_true", help="Render tight white-hot leading-edge core (slash_arc_sequence).")
    p.add_argument("--tile-u", type=float, default=4.0, help="Angular repeat count (polar_radial_burst/shockwave_ring) or per-edge U repeats (barrier_wall_sequence).")
    p.add_argument("--ring-fill", type=float, default=0.0, help="Optional translucent interior fill strength (0..1) inside shockwave_ring (e.g. crimson danger telegraphs).")
    p.add_argument("--ring-fill-hex", default=None, help="Optional separate hex color for translucent interior fill in shockwave_ring (enables alpha-blended crimson danger discs).")
    p.add_argument("--ring-inner-dark", type=float, default=0.0, help="Optional dark comic-ink shadow wake behind bright crest in shockwave_ring (0..1, prevents white blowout on grass).")
    # cube_3d_sequence options
    p.add_argument("--face-fill", type=float, default=0.38, help="Translucent glass face fill weight (cube_3d_sequence).")
    p.add_argument("--back-face-weight", type=float, default=0.42, help="Back-face visibility through translucent cube (cube_3d_sequence).")
    p.add_argument("--edge-boost", type=float, default=1.15, help="Cube edge wireframe intensity boost (cube_3d_sequence).")
    # barrier_wall_sequence options
    p.add_argument("--iso-scale-y", type=float, default=0.58, help="Isometric Y foreshortening of ground polygon (barrier_wall_sequence).")
    p.add_argument("--wall-radius", type=float, default=0.86, help="Normalized circumradius of ground polygon (barrier_wall_sequence).")
    p.add_argument("--wall-height", type=float, default=0.36, help="Normalized vertical wall height rising along -Y (barrier_wall_sequence).")
    p.add_argument("--wall-angle-deg", type=float, default=0.0, help="Ground square rotation angle in degrees (barrier_wall_sequence).")
    p.add_argument("--dual-octagram", action="store_true", help="Render both 0-deg square and 45-deg diamond barrier walls (barrier_wall_sequence).")

    args = p.parse_args(argv)
    dispatch = {
        "luminance_mask": mode_luminance_mask,
        "slice_sheet": mode_slice_sheet,
        "slash_arc_sequence": mode_slash_arc_sequence,
        "polar_radial_burst": mode_polar_radial_burst,
        "cube_3d_sequence": mode_cube_3d_sequence,
        "barrier_wall_sequence": mode_barrier_wall_sequence,
        "spin_mesh_sequence": mode_spin_mesh_sequence,
        "charge_bow_arc": mode_charge_bow_arc,
        "tapered_bolt": mode_tapered_bolt,
        "icon_rgba": mode_icon_rgba,
        "shockwave_ring": mode_shockwave_ring,
        "vertical_pillar_beam": mode_vertical_pillar_beam,
        "spell_orb_medallion": mode_spell_orb_medallion,
        "fresnel_bubble_sequence": mode_fresnel_bubble_sequence,
    }
    outputs = dispatch[args.mode](args)
    with Image.open(outputs[0]) as sample:
        dims = [sample.width, sample.height]
    return {
        "mode": args.mode,
        "outputs": outputs,
        "frame_count": len(outputs),
        "dimensions": dims,
        "sha256_tree": compute_tree_sha256(outputs),
    }


def main():
    result = run_from_argv(sys.argv[1:])
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
