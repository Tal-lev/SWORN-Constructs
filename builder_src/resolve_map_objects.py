"""Resolve SWORN map object dependencies against map_object_registry.json (Reuse First, Create If Missing).

- Reuses any SWORN object already present in builder/map_object_registry.json or existing mod SJSON.
- For missing objects (static props, walls, destructibles, traps, SWORN exit doors), extracts their
  Unity Mesh + Texture2D from SWORN's shared biome bundles and headlessly renders crisp 2:1 isometric
  sprites via a pure-numpy software z-buffer rasterizer (zero Blender/Unity Editor required).
- Emits deterministic SJSON (Z_SwornConstructs_MapObstacles.sjson, Z_SwornConstructs_MapAnimations.sjson)
  and Lua (src/Enemies/SwornMapObjects.lua) definitions and updates builder/map_object_registry.json.
"""
import argparse
import json
import math
import re
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import UnityPy

UnityPy.config.FALLBACK_UNITY_VERSION = "2022.3.50f1"

DEFAULT_SWORN_DIR = Path(r"C:\Program Files (x86)\Steam\steamapps\common\SWORN")


# =============================================================================
# Headless Pure-NumPy Software Z-Buffer Isometric Mesh Rasterizer (pitch=30, yaw=45)
# =============================================================================
def _read_mesh_tris_uvs(mesh_obj) -> tuple[np.ndarray, np.ndarray, np.ndarray] | None:
    """Extract (verts Nx3, uvs Nx2, tris Mx3) from a UnityPy Mesh object cleanly."""
    try:
        m = mesh_obj.read()
        obj_txt = m.export()  # UnityPy's built-in OBJ exporter handles all Unity vertex streams & compression cleanly!
    except Exception:
        return None
    if not obj_txt:
        return None
    vs, vts, tris_v, tris_vt = [], [], [], []
    for ln in obj_txt.splitlines():
        if ln.startswith("v "):
            p = ln.split()
            vs.append((float(p[1]), float(p[2]), float(p[3])))
        elif ln.startswith("vt "):
            p = ln.split()
            vts.append((float(p[1]), float(p[2])))
        elif ln.startswith("f "):
            toks = ln.split()[1:]
            iv, ivt = [], []
            for tk in toks:
                sp = tk.split("/")
                vi = int(sp[0]) - 1
                vti = int(sp[1]) - 1 if len(sp) > 1 and sp[1] else -1
                iv.append(vi)
                ivt.append(vti)
            for k in range(1, len(iv) - 1):
                tris_v.append((iv[0], iv[k], iv[k + 1]))
                tris_vt.append((ivt[0], ivt[k], ivt[k + 1]))
    if not vs or not tris_v:
        return None
    V = np.array(vs, dtype=np.float32)
    TV = np.array(tris_v, dtype=np.int32)
    VT = np.array(vts, dtype=np.float32) if vts else np.zeros((1, 2), dtype=np.float32)
    TVT = np.array(tris_vt, dtype=np.int32)
    return V, TV, VT, TVT


def render_isometric_sprite(
    mesh_obj,
    tex_img: Image.Image | None,
    out_size: int = 256,
    yaw_deg: float = 45.0,
    pitch_deg: float = 30.0,
    tint_rgb: tuple[float, float, float] = (0.95, 1.02, 1.04),
    emissive_glow: tuple[int, int, int, int] | None = None,
    gamma: float = 0.52,
    brightness: float = 1.18,
    outline_px: int = 2,
    brazier_glow: bool = False,
    ground_shadow: bool = True,
    min_shade: float = 0.55,
    x_rot_deg: float = 0.0,
) -> Image.Image:
    """Render a Unity Mesh + Texture2D into a crisp 2:1 isometric RGBA sprite with SWORN toon shading & ink outline."""
    parsed = _read_mesh_tris_uvs(mesh_obj)
    if parsed is None:
        return Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    V, TV, VT, TVT = parsed

    V = V.copy()
    if abs(x_rot_deg) > 1e-4:
        xr = math.radians(x_rot_deg)
        Rx0 = np.array([[1, 0, 0], [0, math.cos(xr), -math.sin(xr)], [0, math.sin(xr), math.cos(xr)]], dtype=np.float32)
        V = V @ Rx0.T

    # Center horizontally and put base at Y=0
    vmin, vmax = V.min(axis=0), V.max(axis=0)
    V[:, 0] -= 0.5 * (vmin[0] + vmax[0])
    V[:, 2] -= 0.5 * (vmin[2] + vmax[2])
    V[:, 1] -= vmin[1]

    # Isometric rotation: yaw around Y, pitch around X
    yr = math.radians(yaw_deg)
    pr = math.radians(pitch_deg)
    Ry = np.array([[math.cos(yr), 0, math.sin(yr)], [0, 1, 0], [-math.sin(yr), 0, math.cos(yr)]], dtype=np.float32)
    Rx = np.array([[1, 0, 0], [0, math.cos(pr), -math.sin(pr)], [0, math.sin(pr), math.cos(pr)]], dtype=np.float32)
    Vp = (V @ Ry.T) @ Rx.T

    # Supersample 2x for crisp anti-aliased edges
    W = H = out_size * 2
    pad = int(W * 0.08)
    px_min, px_max = Vp[:, 0].min(), Vp[:, 0].max()
    py_min, py_max = Vp[:, 1].min(), Vp[:, 1].max()
    span = max(float(px_max - px_min), float(py_max - py_min), 1e-4)
    sc = (W - 2 * pad) / span

    sx = (Vp[:, 0] - 0.5 * (px_min + px_max)) * sc + W * 0.5
    sy = H - pad - (Vp[:, 1] - py_min) * sc  # Base anchored cleanly near bottom pad
    sz = Vp[:, 2]

    # Compute triangle normals in view space for bright SWORN cel/toon forest shading
    v0 = Vp[TV[:, 0]]
    v1 = Vp[TV[:, 1]]
    v2 = Vp[TV[:, 2]]
    fn = np.cross(v1 - v0, v2 - v0)
    fn_len = np.linalg.norm(fn, axis=1, keepdims=True) + 1e-7
    fn /= fn_len
    light_dir = np.array([0.45, 0.80, 0.38], dtype=np.float32)
    light_dir /= np.linalg.norm(light_dir)
    ndotl = np.abs(np.dot(fn, light_dir))  # Double-sided safe
    shade = np.clip(min_shade + (1.15 - min_shade) * ndotl, min_shade, 1.15)

    if tex_img is not None:
        raw_rgba = np.array(tex_img.convert("RGBA"), dtype=np.float32)
        tex_rgba = raw_rgba.copy()
        # Lift linear/dark SWORN albedo textures into vivid sRGB matching in-game URP toon shader
        tex_rgba[:, :, :3] = np.clip(((raw_rgba[:, :, :3] / 255.0) ** gamma) * 255.0 * brightness, 0, 255)
        th, tw = tex_rgba.shape[:2]
    else:
        tex_rgba = None
        th = tw = 1

    color_buf = np.zeros((H, W, 4), dtype=np.float32)
    z_buf = np.full((H, W), -1e9, dtype=np.float32)

    for ti in range(len(TV)):
        i0, i1, i2 = TV[ti]
        x0, y0, z0 = sx[i0], sy[i0], sz[i0]
        x1, y1, z1 = sx[i1], sy[i1], sz[i1]
        x2, y2, z2 = sx[i2], sy[i2], sz[i2]
        minx = max(0, int(math.floor(min(x0, x1, x2))))
        maxx = min(W - 1, int(math.ceil(max(x0, x1, x2))))
        miny = max(0, int(math.floor(min(y0, y1, y2))))
        maxy = min(H - 1, int(math.ceil(max(y0, y1, y2))))
        if minx > maxx or miny > maxy:
            continue
        denom = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(denom) < 1e-4:
            continue
        inv_d = 1.0 / denom
        xs = np.arange(minx, maxx + 1, dtype=np.float32)[None, :] + 0.5
        ys = np.arange(miny, maxy + 1, dtype=np.float32)[:, None] + 0.5
        w0 = ((y1 - y2) * (xs - x2) + (x2 - x1) * (ys - y2)) * inv_d
        w1 = ((y2 - y0) * (xs - x2) + (x0 - x2) * (ys - y2)) * inv_d
        w2 = 1.0 - w0 - w1
        inside = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4)
        if not np.any(inside):
            continue
        z_interp = w0 * z0 + w1 * z1 + w2 * z2
        sub_z = z_buf[miny : maxy + 1, minx : maxx + 1]
        vis = inside & (z_interp > sub_z)
        if not np.any(vis):
            continue

        sh = float(shade[ti])
        if tex_rgba is not None and TVT[ti, 0] >= 0 and TVT[ti, 1] >= 0 and TVT[ti, 2] >= 0:
            u0, v0t = VT[TVT[ti, 0]]
            u1, v1t = VT[TVT[ti, 1]]
            u2, v2t = VT[TVT[ti, 2]]
            u = (w0[vis] * u0 + w1[vis] * u1 + w2[vis] * u2) % 1.0
            v = (1.0 - ((w0[vis] * v0t + w1[vis] * v1t + w2[vis] * v2t) % 1.0)) % 1.0
            tx = np.clip((u * (tw - 1)).astype(np.int32), 0, tw - 1)
            ty = np.clip((v * (th - 1)).astype(np.int32), 0, th - 1)
            pix = tex_rgba[ty, tx]
            opaque = pix[:, 3] > 45.0
            if not np.any(opaque):
                continue
            ys_i, xs_i = np.where(vis)
            ys_i, xs_i = ys_i[opaque], xs_i[opaque]
            sub_z[ys_i, xs_i] = z_interp[vis][opaque]
            c = pix[opaque].copy()
            c[:, 0] = np.clip(c[:, 0] * sh * tint_rgb[0], 0, 255)
            c[:, 1] = np.clip(c[:, 1] * sh * tint_rgb[1], 0, 255)
            c[:, 2] = np.clip(c[:, 2] * sh * tint_rgb[2], 0, 255)
            c[:, 3] = 255.0
            color_buf[miny + ys_i, minx + xs_i] = c
        else:
            sub_z[vis] = z_interp[vis]
            ys_i, xs_i = np.where(vis)
            base_c = np.array([115.0 * sh * tint_rgb[0], 130.0 * sh * tint_rgb[1], 125.0 * sh * tint_rgb[2], 255.0], dtype=np.float32)
            color_buf[miny + ys_i, minx + xs_i] = np.clip(base_c, 0, 255)

    img = Image.fromarray(color_buf.astype(np.uint8), mode="RGBA").resize((out_size, out_size), Image.LANCZOS)

    # Signature SWORN comic-book ink silhouette outline
    if outline_px > 0:
        alpha = img.split()[3]
        dil = alpha.filter(ImageFilter.MaxFilter(size=outline_px * 2 + 1))
        out_img = Image.new("RGBA", img.size, (12, 16, 18, 255))
        out_img.putalpha(dil)
        out_img.alpha_composite(img)
        img = out_img

    # Soft grounded contact shadow ellipse directly beneath the prop's base (eliminates any floating look!)
    if ground_shadow:
        arr_sh = np.array(img)
        ys_nz, xs_nz = np.where(arr_sh[:, :, 3] > 128)
        if len(ys_nz):
            y_bot = int(ys_nz.max())
            # Measure width near bottom 15% of silhouette for accurate base shadow width
            near_bot = xs_nz[ys_nz >= y_bot - max(6, int((y_bot - ys_nz.min()) * 0.15))]
            if len(near_bot):
                cx_s = int(0.5 * (near_bot.min() + near_bot.max()))
                rx_s = max(12, int((near_bot.max() - near_bot.min()) * 0.62))
                ry_s = max(6, int(rx_s * 0.44))
                sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
                sd = ImageDraw.Draw(sh)
                sd.ellipse([cx_s - rx_s, y_bot - ry_s, cx_s + rx_s, min(out_size - 1, y_bot + ry_s)], fill=(6, 10, 12, 145))
                sh = sh.filter(ImageFilter.GaussianBlur(radius=max(2.5, out_size * 0.018)))
                img = Image.alpha_composite(sh, img)

    # Optional glowing cyan brazier orb atop Kingswood stone pillars
    if brazier_glow:
        glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        arr = np.array(img)
        ys_nz, xs_nz = np.where(arr[:, :, 3] > 128)
        if len(ys_nz):
            cx_g = int(0.5 * (xs_nz.min() + xs_nz.max()))
            cy_g = int(ys_nz.min() + (ys_nz.max() - ys_nz.min()) * 0.14)
            r_scale = out_size / 240.0
            for rad, col_g in [(int(22 * r_scale), (35, 165, 255, 70)), (int(13 * r_scale), (85, 215, 255, 145)), (int(6 * r_scale), (200, 250, 255, 235))]:
                gd.ellipse([cx_g - rad, cy_g - rad, cx_g + rad, cy_g + rad], fill=col_g)
            glow = glow.filter(ImageFilter.GaussianBlur(radius=3.5 * r_scale))
            img = Image.alpha_composite(img, glow)

    # Optional luminous portal glow overlay for Unlocked / Open exit door states
    if emissive_glow is not None:
        glow = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        cx, cy = out_size // 2, int(out_size * 0.56)
        rx, ry = int(out_size * 0.22), int(out_size * 0.28)
        gd.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=emissive_glow)
        glow = glow.filter(ImageFilter.GaussianBlur(radius=out_size * 0.055))
        img = Image.alpha_composite(glow, img)
        core = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
        cd = ImageDraw.Draw(core)
        cd.ellipse([cx - rx // 2, cy - ry // 2, cx + rx // 2, cy + ry // 2], fill=(emissive_glow[0], emissive_glow[1], emissive_glow[2], min(225, emissive_glow[3])))
        core = core.filter(ImageFilter.GaussianBlur(radius=out_size * 0.025))
        img = Image.alpha_composite(img, core)

    return img


def render_multi_mesh_isometric_sprite(
    parts: list[tuple[object, Image.Image | None, tuple[float, float, float], tuple[float, float, float]]],
    out_size: int = 256,
    yaw_deg: float = 45.0,
    pitch_deg: float = 30.0,
    tint_rgb: tuple[float, float, float] = (0.95, 1.02, 1.04),
    emissive_glow: tuple[int, int, int, int] | None = None,
    gamma: float = 0.52,
    brightness: float = 1.18,
    outline_px: int = 2,
    ground_shadow: bool = True,
    min_shade: float = 0.55,
    x_rot_deg: float = 0.0,
    ref_parts: list[tuple[object, Image.Image | None, tuple[float, float, float], tuple[float, float, float]]] | None = None,
    center_on_plate_y: bool = False,
    plate_ref_parts: list[tuple[object, Image.Image | None, tuple[float, float, float], tuple[float, float, float]]] | None = None,
) -> Image.Image:
    """Render multiple Unity meshes into ONE shared software z-buffer so wrapped props/traps depth-sort accurately.

    Each entry in `parts` is `(mesh_obj, tex_img, offset_xyz, scale_xyz)` applied after optional `x_rot_deg`.
    When `ref_parts` is provided, all framing/centering bounds are locked to `ref_parts` so multi-state sprites
    (e.g. SpikeTrap Idle/PreFire/Fired/Pressed) stay 100% pixel-aligned without shrinking!
    """
    def _load_part_list(plist):
        out_loaded, out_V = [], []
        for mesh_obj, tex_img, off_xyz, sc_xyz in plist:
            if mesh_obj is None:
                continue
            parsed = _read_mesh_tris_uvs(mesh_obj)
            if parsed is None:
                continue
            V, TV, VT, TVT = parsed
            V = V.copy()
            if abs(x_rot_deg) > 1e-4:
                xr = math.radians(x_rot_deg)
                Rx0 = np.array([[1, 0, 0], [0, math.cos(xr), -math.sin(xr)], [0, math.sin(xr), math.cos(xr)]], dtype=np.float32)
                V = V @ Rx0.T
            V[:, 0] = V[:, 0] * sc_xyz[0] + off_xyz[0]
            V[:, 1] = V[:, 1] * sc_xyz[1] + off_xyz[1]
            V[:, 2] = V[:, 2] * sc_xyz[2] + off_xyz[2]
            out_V.append(V)
            out_loaded.append((V, TV, VT, TVT, tex_img))
        return out_loaded, out_V

    loaded, all_V = _load_part_list(parts)
    if not loaded:
        return Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))

    if ref_parts is not None:
        _, ref_V = _load_part_list(ref_parts)
        cat_V = np.vstack(ref_V) if ref_V else np.vstack(all_V)
    else:
        cat_V = np.vstack(all_V)
    vmin, vmax = cat_V.min(axis=0), cat_V.max(axis=0)
    cx_m = 0.5 * (vmin[0] + vmax[0])
    cz_m = 0.5 * (vmin[2] + vmax[2])
    y0_m = vmin[1]

    yr = math.radians(yaw_deg)
    pr = math.radians(pitch_deg)
    Ry = np.array([[math.cos(yr), 0, math.sin(yr)], [0, 1, 0], [-math.sin(yr), 0, math.cos(yr)]], dtype=np.float32)
    Rx = np.array([[1, 0, 0], [0, math.cos(pr), -math.sin(pr)], [0, math.sin(pr), math.cos(pr)]], dtype=np.float32)

    proj_parts = []
    all_Vp = []
    for V, TV, VT, TVT, tex_img in loaded:
        Vc = V.copy()
        Vc[:, 0] -= cx_m
        Vc[:, 2] -= cz_m
        Vc[:, 1] -= y0_m
        Vp = (Vc @ Ry.T) @ Rx.T
        all_Vp.append(Vp)
        proj_parts.append((Vp, TV, VT, TVT, tex_img))

    if ref_parts is not None:
        ref_Vc = cat_V.copy()
        ref_Vc[:, 0] -= cx_m
        ref_Vc[:, 2] -= cz_m
        ref_Vc[:, 1] -= y0_m
        cat_Vp = (ref_Vc @ Ry.T) @ Rx.T
    else:
        cat_Vp = np.vstack(all_Vp)
    W = H = out_size * 2
    pad = int(W * 0.08)
    px_min, px_max = cat_Vp[:, 0].min(), cat_Vp[:, 0].max()
    py_min, py_max = cat_Vp[:, 1].min(), cat_Vp[:, 1].max()
    if center_on_plate_y and plate_ref_parts is not None:
        _, plate_V = _load_part_list(plate_ref_parts)
        if plate_V:
            pcat_V = np.vstack(plate_V).copy()
            pcat_V[:, 0] -= cx_m
            pcat_V[:, 2] -= cz_m
            pcat_V[:, 1] -= y0_m
            pcat_Vp = (pcat_V @ Ry.T) @ Rx.T
            anchor_cx = 0.5 * float(pcat_Vp[:, 0].min() + pcat_Vp[:, 0].max())
            anchor_cy = 0.5 * float(pcat_Vp[:, 1].min() + pcat_Vp[:, 1].max())
        else:
            anchor_cx = 0.5 * float(px_min + px_max)
            anchor_cy = 0.5 * float(py_min + py_max)
        max_half_x = max(abs(float(px_min) - anchor_cx), abs(float(px_max) - anchor_cx), 1e-4)
        max_half_y = max(abs(float(py_min) - anchor_cy), abs(float(py_max) - anchor_cy), 1e-4)
        sc = (W * 0.5 - pad) / max(max_half_x, max_half_y)
    else:
        anchor_cx = 0.5 * float(px_min + px_max)
        anchor_cy = None
        span = max(float(px_max - px_min), float(py_max - py_min), 1e-4)
        sc = (W - 2 * pad) / span

    light_dir = np.array([0.45, 0.80, 0.38], dtype=np.float32)
    light_dir /= np.linalg.norm(light_dir)

    color_buf = np.zeros((H, W, 4), dtype=np.float32)
    z_buf = np.full((H, W), -1e9, dtype=np.float32)

    for Vp, TV, VT, TVT, tex_img in proj_parts:
        sx = (Vp[:, 0] - anchor_cx) * sc + W * 0.5
        if anchor_cy is not None:
            sy = H * 0.5 - (Vp[:, 1] - anchor_cy) * sc
        else:
            sy = H - pad - (Vp[:, 1] - py_min) * sc
        sz = Vp[:, 2]
        v0, v1, v2 = Vp[TV[:, 0]], Vp[TV[:, 1]], Vp[TV[:, 2]]
        fn = np.cross(v1 - v0, v2 - v0)
        fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-7
        shade = np.clip(min_shade + (1.15 - min_shade) * np.abs(np.dot(fn, light_dir)), min_shade, 1.15)
        if tex_img is not None:
            raw_rgba = np.array(tex_img.convert("RGBA"), dtype=np.float32)
            tex_rgba = raw_rgba.copy()
            tex_rgba[:, :, :3] = np.clip(((raw_rgba[:, :, :3] / 255.0) ** gamma) * 255.0 * brightness, 0, 255)
            th, tw = tex_rgba.shape[:2]
        else:
            tex_rgba = None
            th = tw = 1

        for ti in range(len(TV)):
            i0, i1, i2 = TV[ti]
            x0, y0, z0 = sx[i0], sy[i0], sz[i0]
            x1, y1, z1 = sx[i1], sy[i1], sz[i1]
            x2, y2, z2 = sx[i2], sy[i2], sz[i2]
            minx = max(0, int(math.floor(min(x0, x1, x2))))
            maxx = min(W - 1, int(math.ceil(max(x0, x1, x2))))
            miny = max(0, int(math.floor(min(y0, y1, y2))))
            maxy = min(H - 1, int(math.ceil(max(y0, y1, y2))))
            if minx > maxx or miny > maxy:
                continue
            denom = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
            if abs(denom) < 1e-4:
                continue
            inv_d = 1.0 / denom
            xs = np.arange(minx, maxx + 1, dtype=np.float32)[None, :] + 0.5
            ys = np.arange(miny, maxy + 1, dtype=np.float32)[:, None] + 0.5
            w0 = ((y1 - y2) * (xs - x2) + (x2 - x1) * (ys - y2)) * inv_d
            w1 = ((y2 - y0) * (xs - x2) + (x0 - x2) * (ys - y2)) * inv_d
            w2 = 1.0 - w0 - w1
            inside = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4)
            if not np.any(inside):
                continue
            z_interp = w0 * z0 + w1 * z1 + w2 * z2
            sub_z = z_buf[miny : maxy + 1, minx : maxx + 1]
            vis = inside & (z_interp > sub_z)
            if not np.any(vis):
                continue
            sh = float(shade[ti])
            if tex_rgba is not None and TVT[ti, 0] >= 0 and TVT[ti, 1] >= 0 and TVT[ti, 2] >= 0:
                u0, v0t = VT[TVT[ti, 0]]
                u1, v1t = VT[TVT[ti, 1]]
                u2, v2t = VT[TVT[ti, 2]]
                u = (w0[vis] * u0 + w1[vis] * u1 + w2[vis] * u2) % 1.0
                v = (1.0 - ((w0[vis] * v0t + w1[vis] * v1t + w2[vis] * v2t) % 1.0)) % 1.0
                tx = np.clip((u * (tw - 1)).astype(np.int32), 0, tw - 1)
                ty = np.clip((v * (th - 1)).astype(np.int32), 0, th - 1)
                pix = tex_rgba[ty, tx]
                opaque = pix[:, 3] > 45.0
                if not np.any(opaque):
                    continue
                ys_i, xs_i = np.where(vis)
                ys_i, xs_i = ys_i[opaque], xs_i[opaque]
                sub_z[ys_i, xs_i] = z_interp[vis][opaque]
                c = pix[opaque].copy()
                c[:, 0] = np.clip(c[:, 0] * sh * tint_rgb[0], 0, 255)
                c[:, 1] = np.clip(c[:, 1] * sh * tint_rgb[1], 0, 255)
                c[:, 2] = np.clip(c[:, 2] * sh * tint_rgb[2], 0, 255)
                c[:, 3] = 255.0
                color_buf[miny + ys_i, minx + xs_i] = c
            else:
                sub_z[vis] = z_interp[vis]
                ys_i, xs_i = np.where(vis)
                base_c = np.array([115.0 * sh * tint_rgb[0], 130.0 * sh * tint_rgb[1], 125.0 * sh * tint_rgb[2], 255.0], dtype=np.float32)
                color_buf[miny + ys_i, minx + xs_i] = np.clip(base_c, 0, 255)

    img = Image.fromarray(color_buf.astype(np.uint8), mode="RGBA").resize((out_size, out_size), Image.LANCZOS)
    if outline_px > 0:
        alpha = img.split()[3]
        dil = alpha.filter(ImageFilter.MaxFilter(size=outline_px * 2 + 1))
        out_img = Image.new("RGBA", img.size, (12, 16, 18, 255))
        out_img.putalpha(dil)
        out_img.alpha_composite(img)
        img = out_img
    if ground_shadow:
        arr_sh = np.array(img)
        ys_nz, xs_nz = np.where(arr_sh[:, :, 3] > 128)
        if len(ys_nz):
            y_bot = int(ys_nz.max())
            near_bot = xs_nz[ys_nz >= y_bot - max(6, int((y_bot - ys_nz.min()) * 0.15))]
            if len(near_bot):
                cx_s = int(0.5 * (near_bot.min() + near_bot.max()))
                rx_s = max(12, int((near_bot.max() - near_bot.min()) * 0.62))
                ry_s = max(6, int(rx_s * 0.44))
                sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
                sd = ImageDraw.Draw(sh)
                sd.ellipse([cx_s - rx_s, y_bot - ry_s, cx_s + rx_s, min(out_size - 1, y_bot + ry_s)], fill=(6, 10, 12, 145))
                sh = sh.filter(ImageFilter.GaussianBlur(radius=max(2.5, out_size * 0.018)))
                img = Image.alpha_composite(sh, img)
    if emissive_glow is not None:
        glow = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        cx, cy = out_size // 2, int(out_size * 0.56)
        rx, ry = int(out_size * 0.22), int(out_size * 0.28)
        gd.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=emissive_glow)
        glow = glow.filter(ImageFilter.GaussianBlur(radius=out_size * 0.055))
        img = Image.alpha_composite(glow, img)
        core = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
        cd = ImageDraw.Draw(core)
        cd.ellipse([cx - rx // 2, cy - ry // 2, cx + rx // 2, cy + ry // 2], fill=(emissive_glow[0], emissive_glow[1], emissive_glow[2], min(225, emissive_glow[3])))
        core = core.filter(ImageFilter.GaussianBlur(radius=out_size * 0.025))
        img = Image.alpha_composite(img, core)
    return img


# Canonical Kingswood SWORN prop -> EXACT verified Unity Mesh + Texture asset mapping
# Grounded directly in SWORN_map_in_SWORN_Another.mp4 + Level Designer m_tiles + SWORN bundles
KINGSWOOD_OBJECT_RECIPES = {
    "Kingswood/ExitDoor": {
        "category": "exit_door",
        "hades2_obstacle_name": "Sworn_Kingswood_ExitDoor",
        "hades2_animation_name": "Sworn_Kingswood_ExitDoor_Locked",
        "extra_animations": ["Sworn_Kingswood_ExitDoor_Unlocked", "Sworn_Kingswood_ExitDoor_Open"],
        "lua_obstacle_data": "Sworn_Kingswood_ExitDoor",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Door.001",
        "mesh_verts": 245,
        "tex_exact": "LevelExit_Kingswood_Albedo",
        "emissive_tex_exact": "LevelExit_Kingswood_Emissive",
        "border_mesh_exact": "Border",
        "border_mesh_verts": 236,
        "yaw_deg": -45.0,  # Exact 2:1 iso (pitch=30, yaw=-45 -> slope +0.500) parallel to NE exit wall, facing SW!
        "pitch_deg": 30.0,
        "sprite_size": 320,
        "anim_scale": 1.50,
        "anim_offset_y": -132,
        "tallness": 480.0,
        "footprint_radius": 95.0,
        "stops_units": True,
        "stops_projectiles": True,
        "tint": [0.90, 0.98, 0.98],
    },
    "Kingswood/Cover_Pillar": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_CoverPillar",
        "hades2_animation_name": "SwornProp_Kingswood_CoverPillar_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.014",
        "mesh_verts": 437,
        "tex_exact": "KingswoodCoverTall_Detail",
        "composite_parts": [
            ("base_environment_kingswood_assets_all.bundle", "Cube.014", 437, "base_environment_kingswood_texture_assets_all.bundle", "KingswoodCoverTall_Detail", (0.0, 0.0, 0.0), (100.0, 100.0, 100.0)),
            ("base_environment_kingswood_assets_all.bundle", "MESH_Chalice", 350, "base_environment_kingswood_texture_assets_all.bundle", "KingswoodChalice_Albedo", (0.0, 1.98, 0.0), (0.0175, 0.0175, 0.0175)),
            ("base_environment_kingswood_assets_all.bundle", "MESH_gems", 126, "base_environment_kingswood_texture_assets_all.bundle", "KingswoodChalice_Albedo", (0.0, 1.98, 0.0), (0.0175, 0.0175, 0.0175)),
        ],
        "blue_bowl_glow": [0.50, 0.14],
        "yaw_deg": 45.0,
        "sprite_size": 256,
        "anim_scale": 1.12,
        "anim_offset_y": -86,
        "tallness": 260.0,
        "footprint_radius": 58.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.86, 0.96, 0.94],
    },
    "Kingswood/Stone_Pillar_Chalice": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_StonePillarChalice",
        "hades2_animation_name": "SwornProp_Kingswood_StonePillarChalice_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.006",
        "mesh_verts": 385,
        "tex_exact": "KingswoodPillarLarge_Albedo",
        "composite_parts": [
            ("base_environment_kingswood_assets_all.bundle", "Cube.006", 385, "base_environment_kingswood_texture_assets_all.bundle", "KingswoodPillarLarge_Albedo", (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)),
            ("base_environment_kingswood_assets_all.bundle", "MESH-PillarConnector", 107, "base_prop_kingswood_texture_assets_all.bundle", "KingswoodArch_Primary", (0.0, 3.05, 0.0), (1.05, 0.65, 1.05)),
            ("base_environment_kingswood_assets_all.bundle", "MESH_Chalice", 350, "base_environment_kingswood_texture_assets_all.bundle", "KingswoodChalice_Albedo", (0.0, 3.12, 0.0), (0.022, 0.022, 0.022)),
            ("base_environment_kingswood_assets_all.bundle", "MESH_gems", 126, "base_environment_kingswood_texture_assets_all.bundle", "KingswoodChalice_Albedo", (0.0, 3.12, 0.0), (0.022, 0.022, 0.022)),
        ],
        "blue_bowl_glow": [0.50, 0.14],
        "yaw_deg": 45.0,
        "sprite_size": 288,
        "anim_scale": 1.38,
        "anim_offset_y": -132,
        "tallness": 420.0,
        "footprint_radius": 62.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.86, 0.95, 0.94],
    },
    "Kingswood/Cover_Half": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_CoverHalf",
        "hades2_animation_name": "SwornProp_Kingswood_CoverHalf_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.015",
        "mesh_verts": 241,
        "tex_exact": "KingswoodCoverTall_Detail",
        "composite_parts": [
            ("base_environment_kingswood_assets_all.bundle", "Cube.015", 241, "base_environment_kingswood_texture_assets_all.bundle", "KingswoodCoverTall_Detail", (0.0, 0.0, 0.0), (100.0, 100.0, 100.0)),
            ("base_environment_kingswood_assets_all.bundle", "Cube.001", 77, "base_environment_kingswood_texture_assets_all.bundle", "Kingswood_CoverTop_Triplanar_Mossy_Primary", (0.0, 0.0, 0.0), (100.0, 100.0, 100.0)),
        ],
        "yaw_deg": 45.0,
        "sprite_size": 192,
        "anim_scale": 0.78,
        "anim_offset_y": -32,
        "tallness": 115.0,
        "footprint_radius": 52.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.86, 0.96, 0.90],
    },
    "Kingswood/Cover_Tall_Stone": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_CoverTallStone",
        "hades2_animation_name": "SwornProp_Kingswood_CoverTallStone_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.016",
        "mesh_verts": 476,
        "tex_exact": "KingswoodCoverTall_Detail",
        "composite_parts": [
            ("base_environment_kingswood_assets_all.bundle", "Cube.016", 476, "base_environment_kingswood_texture_assets_all.bundle", "KingswoodCoverTall_Detail", (0.0, 0.0, 0.0), (100.0, 100.0, 100.0)),
            ("base_environment_kingswood_assets_all.bundle", "Cube.017", 42, "base_environment_kingswood_texture_assets_all.bundle", "KingswoodCoverTall_Detail", (0.0, 0.0, 0.0), (100.0, 100.0, 100.0)),
        ],
        "yaw_deg": 45.0,
        "sprite_size": 256,
        "anim_scale": 1.16,
        "anim_offset_y": -92,
        "tallness": 280.0,
        "footprint_radius": 58.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.84, 0.94, 0.92],
    },
    "Kingswood/Cover_Skull": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_CoverSkull",
        "hades2_animation_name": "SwornProp_Kingswood_CoverSkull_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.014",
        "mesh_verts": 437,
        "tex_exact": "KingswoodCoverTall_Detail",
        "composite_parts": [
            ("base_environment_kingswood_assets_all.bundle", "Cube.014", 437, "base_environment_kingswood_texture_assets_all.bundle", "KingswoodCoverTall_Detail", (0.0, 0.0, 0.0), (100.0, 100.0, 100.0)),
            ("base_environment_kingswood_assets_all.bundle", "SM_BearSkull", 170, "base_environment_kingswood_texture_assets_all.bundle", "KingswoodBones_Albedo", (0.0, 2.05, 0.0), (1.22, 1.22, 1.22)),
        ],
        "yaw_deg": 45.0,
        "sprite_size": 256,
        "anim_scale": 1.14,
        "anim_offset_y": -88,
        "tallness": 260.0,
        "footprint_radius": 58.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.90, 0.96, 0.92],
    },
    "Kingswood/Cover_Tall_Arch": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_CoverTallArch",
        "hades2_animation_name": "SwornProp_Kingswood_CoverTallArch_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.016",
        "mesh_verts": 476,
        "tex_exact": "KingswoodCoverTall_Detail",
        "composite_parts": [
            ("base_environment_kingswood_assets_all.bundle", "Cube.016", 476, "base_environment_kingswood_texture_assets_all.bundle", "KingswoodCoverTall_Detail", (0.0, 0.0, 0.0), (100.0, 100.0, 100.0)),
            ("base_environment_kingswood_assets_all.bundle", "Cube.017", 42, "base_environment_kingswood_texture_assets_all.bundle", "KingswoodCoverTall_Detail", (0.0, 0.0, 0.0), (100.0, 100.0, 100.0)),
            ("base_environment_kingswood_assets_all.bundle", "MESH-PillarConnector", 107, "base_prop_kingswood_texture_assets_all.bundle", "KingswoodArch_Primary", (0.0, 3.08, 0.0), (1.0, 1.0, 1.0)),
            ("base_prop_kingswood_assets_all.bundle", "MESH_Kingswood_Tile_Arch_Br3", 296, "base_prop_kingswood_texture_assets_all.bundle", "KingswoodArch_Primary", (0.18, 2.55, 0.0), (0.68, 0.54, 0.68)),
        ],
        "yaw_deg": 45.0,
        "sprite_size": 288,
        "anim_scale": 1.48,
        "anim_offset_y": -142,
        "tallness": 460.0,
        "footprint_radius": 58.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.84, 0.94, 0.92],
    },
    "Kingswood/Stone_Pillar_Lg": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_StonePillarLg",
        "hades2_animation_name": "SwornProp_Kingswood_StonePillarLg_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.006",
        "mesh_verts": 385,
        "tex_exact": "KingswoodPillarLarge_Albedo",
        "yaw_deg": 45.0,
        "sprite_size": 256,
        "anim_scale": 1.18,
        "anim_offset_y": -95,
        "tallness": 360.0,
        "footprint_radius": 62.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.84, 0.92, 0.92],
    },
    "Kingswood/Chalice_Lg": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_ChaliceLg",
        "hades2_animation_name": "SwornProp_Kingswood_ChaliceLg_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_Chalice",
        "mesh_verts": 350,
        "tex_exact": "KingswoodChalice_Albedo",
        "chalice_only": True,
        "yaw_deg": 45.0,
        "sprite_size": 192,
        "anim_scale": 0.94,
        "anim_offset_y": -44,
        "tallness": 260.0,
        "footprint_radius": 45.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.84, 0.96, 1.06],
    },
    "Kingswood/Wall_Full": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_WallFull",
        "hades2_animation_name": "SwornProp_Kingswood_WallFull_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_RockWall_Med",
        "mesh_verts": 456,
        "tex_exact": "KingswoodRockWall_Primary",
        "yaw_deg": 45.0,
        "sprite_size": 320,
        "anim_scale": 1.85,
        "anim_offset_y": -165,
        "tallness": 580.0,
        "footprint_radius": 90.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.74, 0.86, 0.86],
    },
    "Kingswood/Stone_Slope_NW": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_StoneSlopeNW",
        "hades2_animation_name": "SwornProp_Kingswood_StoneSlopeNW_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH-StoneSlope.001",
        "mesh_verts": 469,
        "tex_exact": "KingswoodStoneSlope_Albedo",
        "yaw_deg": 45.0,  # Carved Celtic-swirl front face facing SE into the arena along NW wall!
        "min_shade": 0.68,
        "ground_shadow": False,
        "sprite_size": 192,
        "anim_scale": 0.92,
        "anim_offset_y": -64,
        "tallness": 280.0,
        "footprint_radius": 52.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.84, 0.96, 0.92],
    },
    "Kingswood/Stone_Slope_NE": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_StoneSlopeNE",
        "hades2_animation_name": "SwornProp_Kingswood_StoneSlopeNE_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH-StoneSlope.001",
        "mesh_verts": 469,
        "tex_exact": "KingswoodStoneSlope_Albedo",
        "yaw_deg": -45.0,  # Carved Celtic-swirl front face facing SW along NE exit wall!
        "min_shade": 0.68,
        "ground_shadow": False,
        "sprite_size": 192,
        "anim_scale": 0.92,
        "anim_offset_y": -64,
        "tallness": 280.0,
        "footprint_radius": 52.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.84, 0.96, 0.92],
    },
    "Kingswood/Pillar_Connector": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_PillarConnector",
        "hades2_animation_name": "SwornProp_Kingswood_PillarConnector_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH-PillarConnector",
        "mesh_verts": 107,
        "tex_exact": "KingswoodArch_Primary",
        "yaw_deg": 45.0,
        "min_shade": 0.68,
        "ground_shadow": False,
        "sprite_size": 192,
        "anim_scale": 0.86,
        "anim_offset_y": -56,
        "tallness": 340.0,
        "footprint_radius": 48.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.82, 0.94, 0.90],
    },
    "Kingswood/Arch_Wall_Infill": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_ArchWallInfill",
        "hades2_animation_name": "SwornProp_Kingswood_ArchWallInfill_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Wall_Full1",
        "mesh_verts": 792,
        "tex_exact": "T_Kingswood_RockWall_Ruin_Albedo",
        "yaw_deg": 45.0,  # Solid mossy stone masonry wall sealing the spans between NW arches!
        "min_shade": 0.66,
        "ground_shadow": False,
        "sprite_size": 256,
        "anim_scale": 1.62,
        "anim_offset_y": -175,
        "tallness": 520.0,
        "footprint_radius": 80.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.70, 0.84, 0.80],
    },
    "Kingswood/Railing_SE": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_RailingSE",
        "hades2_animation_name": "SwornProp_Kingswood_RailingSE_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH-RailingStraight",
        "mesh_verts": 174,
        "tex_exact": "KingswoodRailing_Primary",
        "yaw_deg": 45.0,
        "min_shade": 0.68,
        "ground_shadow": False,
        "sprite_size": 192,
        "anim_scale": 0.82,
        "anim_offset_y": -46,
        "tallness": 165.0,
        "footprint_radius": 45.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.80, 0.92, 0.88],
    },
    "Kingswood/Pillar_Variant_A": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_Pillar",
        "hades2_animation_name": "SwornProp_Kingswood_Pillar_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_KingswoodPillar_VariantA",
        "tex_exact": "KingswoodPillarLarge_Albedo",
        "brazier_glow": False,
        "sprite_size": 288,
        "anim_scale": 1.24,
        "anim_offset_y": -118,
        "tallness": 420.0,
        "footprint_radius": 58.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.82, 0.92, 0.92],
    },
    "Kingswood/Arch_Lg_Full": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_ArchFull",
        "hades2_animation_name": "SwornProp_Kingswood_ArchFull_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_Kingswood_Tile_Arch",
        "mesh_verts": 1128,
        "tex_exact": "KingswoodArch_Primary",
        "yaw_deg": 45.0,  # Parallel to NW wall, facing SE into the arena!
        "sprite_size": 320,
        "anim_scale": 1.65,
        "anim_offset_y": -190,
        "tallness": 540.0,
        "footprint_radius": 90.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.84, 0.94, 0.92],
    },
    "Kingswood/Ruins_Arch_Gawain": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_BellArch",
        "hades2_animation_name": "SwornProp_Kingswood_BellArch_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_Kingswood_Arch",
        "mesh_verts": 1057,
        "tex_exact": "KingswoodArch_Primary",
        "yaw_deg": 45.0,
        "sprite_size": 320,
        "anim_scale": 2.15,
        "anim_offset_y": -255,
        "tallness": 680.0,
        "footprint_radius": 95.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.82, 0.92, 0.90],
    },
    "Kingswood/Arch_Broken_B": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_ArchBrokenB",
        "hades2_animation_name": "SwornProp_Kingswood_ArchBrokenB_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_Kingswood_Tile_Arch_Br1",
        "mesh_verts": 622,
        "tex_exact": "KingswoodArch_Primary",
        "yaw_deg": 45.0,
        "sprite_size": 288,
        "anim_scale": 1.55,
        "anim_offset_y": -165,
        "tallness": 480.0,
        "footprint_radius": 65.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.84, 0.94, 0.92],
    },
    "Kingswood/Arch_Broken_C": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_ArchBrokenC",
        "hades2_animation_name": "SwornProp_Kingswood_ArchBrokenC_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_Kingswood_Tile_Arch_Br3",
        "mesh_verts": 296,
        "tex_exact": "KingswoodArch_Primary",
        "yaw_deg": -45.0,
        "sprite_size": 288,
        "anim_scale": 1.48,
        "anim_offset_y": -155,
        "tallness": 480.0,
        "footprint_radius": 58.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.82, 0.92, 0.92],
    },
    "Kingswood/Bell": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_Bell",
        "hades2_animation_name": "SwornProp_Kingswood_Bell_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "bell",
        "mesh_verts": 522,
        "tex_exact": "KingswoodBell_Albedo",
        "yaw_deg": 45.0,
        "ground_shadow": False,
        "sprite_size": 256,
        "anim_scale": 1.25,
        "anim_offset_y": -95,
        "tallness": 520.0,
        "footprint_radius": 55.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [1.14, 0.96, 0.78],
    },
    "Kingswood/Vase": {
        "category": "destructible",
        "hades2_obstacle_name": "SwornDestructible_Kingswood_Vase",
        "hades2_animation_name": "SwornDestructible_Kingswood_Vase_Anim",
        "extra_animations": ["SwornDestructible_Kingswood_Vase_Gold"],
        "lua_obstacle_data": "SwornDestructible_Kingswood_Vase",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "Cylinder",
        "mesh_verts": 282,
        "mesh_pid": -2904581916826050806,
        "tex_exact": "Vase_Albedo",
        "yaw_deg": 45.0,
        "sprite_size": 160,
        "anim_scale": 0.62,
        "anim_offset_y": -34,
        "tallness": 95.0,
        "footprint_radius": 28.0,
        "stops_units": True,
        "stops_projectiles": True,
        "tint": [1.06, 0.96, 0.86],
    },
    "Kingswood/Grass": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_Grass",
        "hades2_animation_name": "SwornProp_Kingswood_Grass_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "SM_Grass",
        "mesh_verts": 496,
        "tex_exact": "KingswoodGrass_Albedo",
        "yaw_deg": 45.0,
        "ground_shadow": False,
        "min_shade": 0.78,
        "outline_px": 1,
        "sprite_size": 128,
        "anim_scale": 0.56,
        "anim_offset_y": -22,
        "tallness": 30.0,
        "footprint_radius": 22.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.76, 1.02, 0.78],
    },
    "Kingswood/Pine_Tree": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_PineTree",
        "hades2_animation_name": "SwornProp_Kingswood_PineTree_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.001",
        "mesh_verts": 409,
        "tex_exact": "PineTree_Albedo",
        "sprite_size": 320,
        "anim_scale": 1.48,
        "anim_offset_y": -140,
        "tallness": 460.0,
        "footprint_radius": 62.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.76, 0.94, 0.86],
    },
    "Kingswood/Bush": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_Bush",
        "hades2_animation_name": "SwornProp_Kingswood_Bush_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_bush_big",
        "tex_exact": "Kingswood_Bush_Primary",
        "sprite_size": 192,
        "anim_scale": 0.76,
        "anim_offset_y": -38,
        "tallness": 95.0,
        "footprint_radius": 45.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.68, 0.94, 0.74],
    },
    "Kingswood/Banner": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_Banner",
        "hades2_animation_name": "SwornProp_Kingswood_Banner_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "SM_Banner",
        "mesh_verts": 892,
        "tex_exact": "RootBanner_Albedo",
        "yaw_deg": 45.0,  # Mounted along NW wall, glowing green pentagram facing SE into arena!
        "ground_shadow": False,
        "sprite_size": 256,
        "anim_scale": 1.45,
        "anim_offset_y": -145,
        "tallness": 440.0,
        "footprint_radius": 45.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.85, 1.18, 1.02],
    },
    "Kingswood/Tree_Canopy_FG": {
        "category": "foliage_fg",
        "hades2_obstacle_name": "SwornProp_Kingswood_CanopyFG",
        "hades2_animation_name": "SwornProp_Kingswood_CanopyFG_Anim",
        "mesh_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "tex_exact": "KingswoodTreeTop_Alpha",
        "texture_card": True,
        "sprite_size": 320,
        "anim_scale": 2.35,
        "anim_offset_y": 0,
        "tallness": 900.0,
        "footprint_radius": 40.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.22, 0.36, 0.36],
    },
    # -------------------------------------------------------------------------
    # Sir Gawain Boss Chapel Architecture & Hazards (Kingswood - Gawain Arena Final)
    # -------------------------------------------------------------------------
    "Kingswood/Gawain_ExitDoor": {
        "category": "exit_door",
        "hades2_obstacle_name": "Sworn_Kingswood_GawainExitDoor",
        "hades2_animation_name": "Sworn_Kingswood_GawainExitDoor_Locked",
        "extra_animations": ["Sworn_Kingswood_GawainExitDoor_Unlocked", "Sworn_Kingswood_GawainExitDoor_Open"],
        "lua_obstacle_data": "Sworn_Kingswood_GawainExitDoor",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_Camelot_Door1",
        "mesh_verts": 1465,
        "border_mesh_exact": "MESH_Camelot_DoorFrame1",
        "border_mesh_verts": 813,
        "tex_exact": "T_GawainExit_Albedo",
        "yaw_deg": 135.0,  # Front gothic oak doors facing SW into courtyard, parallel to NE chapel wall!
        "pitch_deg": 30.0,
        "sprite_size": 320,
        "anim_scale": 1.55,
        "anim_offset_y": -120,
        "tallness": 520.0,
        "footprint_radius": 95.0,
        "stops_units": True,
        "stops_projectiles": True,
        "tint": [0.94, 1.00, 0.98],
    },
    "Kingswood/Gawain_Sunstone": {
        "category": "floor_decor",
        "hades2_obstacle_name": "SwornProp_Kingswood_GawainSunstone",
        "hades2_animation_name": "SwornProp_Kingswood_GawainSunstone_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH-SunStone",
        "mesh_verts": 2342,
        "extra_mesh_exact": "MESH-Center",
        "extra_mesh_verts": 76,
        "tex_exact": "T_Gawain_Sunstone",
        "yaw_deg": 45.0,
        "pitch_deg": 30.0,
        "ground_shadow": False,
        "outline_px": 1,
        "min_shade": 0.72,
        "sprite_size": 384,
        "anim_scale": 1.95,
        "anim_offset_y": -149,
        "tallness": 10.0,
        "footprint_radius": 60.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.92, 1.08, 1.00],
    },
    "Kingswood/Gawain_Pillar": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_GawainPillar",
        "hades2_animation_name": "SwornProp_Kingswood_GawainPillar_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_CannisPillar",
        "mesh_verts": 303,
        "extra_mesh_exact": "MESH_CannisPillarGrowth",
        "extra_mesh_verts": 945,
        "tex_exact": "T_GawainPillar_Albedo",
        "yaw_deg": 45.0,
        "sprite_size": 256,
        "anim_scale": 1.12,
        "anim_offset_y": -88,
        "tallness": 340.0,
        "footprint_radius": 58.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.88, 0.96, 0.94],
    },
    "Kingswood/Gawain_Railing_NW": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_GawainRailingNW",
        "hades2_animation_name": "SwornProp_Kingswood_GawainRailingNW_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.010",
        "mesh_verts": 1251,
        "tex_exact": "T_GawainRailing_Albedo",
        "yaw_deg": 45.0,  # Parallel to NW/SE edges (slope -0.500), continuous gothic balustrade!
        "ground_shadow": False,
        "min_shade": 0.68,
        "sprite_size": 224,
        "anim_scale": 1.54,
        "anim_offset_y": -88,
        "tallness": 185.0,
        "footprint_radius": 42.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.86, 0.96, 0.92],
    },
    "Kingswood/Gawain_Railing_NE": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_GawainRailingNE",
        "hades2_animation_name": "SwornProp_Kingswood_GawainRailingNE_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.010",
        "mesh_verts": 1251,
        "tex_exact": "T_GawainRailing_Albedo",
        "yaw_deg": -45.0,  # Parallel to NE/SW edges (slope +0.500), continuous gothic balustrade!
        "ground_shadow": False,
        "min_shade": 0.68,
        "sprite_size": 224,
        "anim_scale": 1.54,
        "anim_offset_y": -88,
        "tallness": 185.0,
        "footprint_radius": 42.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.86, 0.96, 0.92],
    },
    "Kingswood/Gawain_Window_NW": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_GawainWindowNW",
        "hades2_animation_name": "SwornProp_Kingswood_GawainWindowNW_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "manorWindow1",
        "mesh_verts": 371,
        "tex_exact": "T_GawainWindow_Albedo",
        "yaw_deg": 45.0,
        "ground_shadow": False,
        "min_shade": 0.72,
        "sprite_size": 256,
        "anim_scale": 1.38,
        "anim_offset_y": -145,
        "tallness": 480.0,
        "footprint_radius": 52.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.90, 1.10, 0.98],
    },
    "Kingswood/Gawain_Window_NE": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_GawainWindowNE",
        "hades2_animation_name": "SwornProp_Kingswood_GawainWindowNE_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "manorWindow1",
        "mesh_verts": 371,
        "tex_exact": "T_GawainWindow_Albedo",
        "yaw_deg": -45.0,
        "ground_shadow": False,
        "min_shade": 0.72,
        "sprite_size": 256,
        "anim_scale": 1.38,
        "anim_offset_y": -145,
        "tallness": 480.0,
        "footprint_radius": 52.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.90, 1.10, 0.98],
    },
    "Kingswood/Gawain_CastleArch": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_GawainCastleArch",
        "hades2_animation_name": "SwornProp_Kingswood_GawainCastleArch_Anim",
        "mesh_bundle": "base_prop_hub_assets_all.bundle",
        "tex_bundle": "base_prop_hub_texture_assets_all.bundle",
        "mesh_exact": "MESH_Kingswood_Arch",
        "mesh_verts": 1809,
        "tex_exact": "T_Hub_CastleBuilder_Arch_Primary",
        "yaw_deg": -45.0,  # Cathedral nave vault framing the NE chapel apse!
        "ground_shadow": False,
        "min_shade": 0.68,
        "sprite_size": 320,
        "anim_scale": 1.85,
        "anim_offset_y": -230,
        "tallness": 640.0,
        "footprint_radius": 85.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.84, 0.94, 0.92],
    },
    "Kingswood/Spike_Trap": {
        "category": "trap",
        "hades2_obstacle_name": "SwornTrap_Kingswood_SpikeTrap",
        "hades2_animation_name": "SwornTrap_Kingswood_SpikeTrap_Idle",
        "extra_animations": [
            "SwornTrap_Kingswood_SpikeTrap_PreFire",
            "SwornTrap_Kingswood_SpikeTrap_Fired",
            "SwornTrap_Kingswood_SpikeTrap_Pressed",
        ],
        "lua_obstacle_data": "SwornTrap_Kingswood_SpikeTrap",
        "mesh_bundle": "base_environment_kingswood_hazard_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_hazard_texture_assets_all.bundle",
        "mesh_exact": "MESH-SpikeTrapFrame",
        "mesh_verts": 430,
        "trigger_mesh_exact": "MESH-SpikeTrapTrigger",
        "trigger_mesh_verts": 384,
        "spike_mesh_exact": "MESH-SpikeTrapSpike",
        "spike_mesh_verts": 796,
        "tex_exact": "Spike Trap (texture)",
        "emissive_tex_exact": "Spike Trap_Emissive",
        "yaw_deg": 45.0,
        "pitch_deg": 30.0,
        "x_rot_deg": -90.0,  # Lay Z-up Unity trap plate flat onto XZ ground plane!
        "ground_shadow": False,
        "outline_px": 1,
        "min_shade": 0.72,
        "sprite_size": 384,
        "anim_scale": 1.78,
        "anim_offset_y": 0,
        "tallness": 24.0,
        "footprint_radius": 215.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.92, 0.98, 0.94],
    },
    "Kingswood/Explosive_Barrel": {
        "category": "explosive_barrel",
        "hades2_obstacle_name": "SwornTrap_Kingswood_ExplosiveBarrel",
        "hades2_animation_name": "SwornTrap_Kingswood_ExplosiveBarrel_Idle",
        "extra_animations": [
            "SwornTrap_Kingswood_ExplosiveBarrel_Lit",
        ],
        "lua_obstacle_data": "SwornTrap_Kingswood_ExplosiveBarrel",
        "mesh_bundle": "base_environment_kingswood_hazard_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_hazard_texture_assets_all.bundle",
        "mesh_exact": "SM_Kingswood_ExBarrel_Barrel",
        "mesh_verts": 207,
        "extra_parts": [
            ("SM_Kingswood_ExBarrel_MidBand", 152),
            ("SM_Kingswood_ExBarrel_MidSPikes", 224),
            ("SM_Kingswood_ExBarrel_Cap", 66),
            ("SM_Kingswood_ExBarrel_TopSpikes", 72),
            ("SM_Kingswood_ExBarrel_Gem", 94),
        ],
        "tex_exact": "Exploding Barrel (texture)",
        "emissive_tex_exact": "ExplodingBarrel_Emissive",
        "yaw_deg": 45.0,
        "pitch_deg": 30.0,
        "ground_shadow": True,
        "outline_px": 2,
        "min_shade": 0.66,
        "sprite_size": 224,
        "anim_scale": 0.72,
        "anim_offset_y": -44,
        "tallness": 110.0,
        "footprint_radius": 62.0,
        "stops_units": True,
        "stops_projectiles": True,
        "tint": [1.05, 0.95, 0.90],
    },
    "Kingswood/Arrow_Trap": {
        "category": "arrow_trap",
        "hades2_obstacle_name": "SwornTrap_Kingswood_ArrowTrap",
        "hades2_animation_name": "SwornTrap_Kingswood_ArrowTrap_Idle",
        "extra_animations": [
            "SwornTrap_Kingswood_ArrowTrap_PreFire",
            "SwornTrap_Kingswood_ArrowTrap_Pressed",
            "SwornTrap_Kingswood_ArrowTrap_Arrow",
        ],
        "lua_obstacle_data": "SwornTrap_Kingswood_ArrowTrap",
        "mesh_bundle": "base_environment_kingswood_hazard_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_hazard_texture_assets_all.bundle",
        "mesh_exact": "MESH-SpikeTrapFrame",
        "mesh_verts": 430,
        "trigger_mesh_exact": "MESH_ArrowTrap_Trigger",
        "trigger_mesh_verts": 125,
        "arrow_mesh_exact": "MESH-Arrow",
        "arrow_mesh_verts": 96,
        "arrow_head_mesh_exact": "MESH-ArrowHead",
        "arrow_head_mesh_verts": 88,
        "tex_exact": "ArrowTrapPad_Albedo",
        "emissive_tex_exact": "ArrowTrap_Emissive",
        "arrow_tex_exact": "ArrowTrapArrow_Primary",
        "yaw_deg": 45.0,
        "pitch_deg": 30.0,
        "x_rot_deg": -90.0,
        "ground_shadow": False,
        "outline_px": 1,
        "min_shade": 0.72,
        "sprite_size": 384,
        "anim_scale": 1.65,
        "anim_offset_y": 0,
        "tallness": 24.0,
        "footprint_radius": 200.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.94, 0.98, 0.96],
    },
    "Kingswood/Arrow_Shooter": {
        "category": "arrow_shooter",
        "hades2_obstacle_name": "SwornProp_Kingswood_ArrowShooter",
        "hades2_animation_name": "SwornProp_Kingswood_ArrowShooter_SE_Idle",
        "extra_animations": [
            "SwornProp_Kingswood_ArrowShooter_SE_PreFire",
            "SwornProp_Kingswood_ArrowShooter_NW_Idle",
            "SwornProp_Kingswood_ArrowShooter_NW_PreFire",
            "SwornProp_Kingswood_ArrowShooter_SW_Idle",
            "SwornProp_Kingswood_ArrowShooter_SW_PreFire",
            "SwornProp_Kingswood_ArrowShooter_NE_Idle",
            "SwornProp_Kingswood_ArrowShooter_NE_PreFire",
        ],
        "mesh_bundle": "base_environment_kingswood_hazard_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_hazard_texture_assets_all.bundle",
        "mesh_exact": "Cube.019",
        "mesh_verts": 316,
        "tex_exact": "ArrowTrap_Primary",
        "emissive_tex_exact": "ArrowTrap_Emissive",
        "x_rot_deg": 90.0,
        "pitch_deg": 30.0,
        "sprite_size": 224,
        "anim_scale": 0.90,
        "anim_offset_y": -64,
        "tallness": 210.0,
        "footprint_radius": 54.0,
        "stops_units": True,
        "stops_projectiles": False,
        "tint": [0.90, 0.95, 0.92],
    },
    # -------------------------------------------------------------------------
    # SWORN Shop Pedestals, Healing Fountain, Shop Props & Lady Kay Rose Arena
    # -------------------------------------------------------------------------
    "Kingswood/Shop_Pedestal": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopPedestal",
        "hades2_animation_name": "SwornProp_Kingswood_ShopPedestal_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "MESH_CannisPillar",
        "mesh_verts": 303,
        "tex_exact": "T_ShopPedestal_Albedo",
        "composite_parts": [
            ("base_prop_general_assets_all.bundle", "MESH_CannisPillar", 303, "base_prop_general_texture_assets_all.bundle", "T_ShopPedestal_Albedo", (0.0, 0.0, 0.0), (1.0, 0.85, 1.0)),
            ("base_prop_general_assets_all.bundle", "MESH_CannisPillarGrowth", 945, "base_prop_general_texture_assets_all.bundle", "T_ShopPedestal_Albedo", (0.0, 0.0, 0.0), (1.0, 0.85, 1.0)),
        ],
        "gold_pedestal_glow": [0.50, 0.26],
        "yaw_deg": 45.0,
        "pitch_deg": 30.0,
        "sprite_size": 240,
        "anim_scale": 0.96,
        "anim_offset_y": -52,
        "tallness": 20.0,
        "footprint_radius": 52.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.98, 1.02, 0.98],
    },
    "Kingswood/Shop_Basalt": {
        "category": "static_prop",
        "trs_kind": "shop_basalt",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopBasalt",
        "hades2_animation_name": "SwornProp_Kingswood_ShopBasalt_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "Cylinder",
        "mesh_verts": 936,
        "tex_exact": "T_ShopBasalt_Albedo",
        "yaw_deg": 45.0,
        "sprite_size": 240,
        "anim_scale": 0.86,
        "anim_offset_y": -32,
        "tallness": 95.0,
        "footprint_radius": 52.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.74, 0.84, 0.94],
    },
    "Kingswood/Health_Fountain": {
        "category": "health_fountain",
        "hades2_obstacle_name": "Sworn_Kingswood_HealthFountain",
        "hades2_animation_name": "Sworn_Kingswood_HealthFountain_Full",
        "extra_animations": ["Sworn_Kingswood_HealthFountain_Empty"],
        "lua_obstacle_data": "Sworn_Kingswood_HealthFountain",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_Kingswood_Arch",
        "mesh_verts": 1057,
        "tex_exact": "KingswoodArch_Primary",
        "yaw_deg": 0.0,
        "pitch_deg": 30.0,
        "sprite_size": 320,
        "anim_scale": 1.98,
        "anim_offset_y": -135,
        "tallness": 460.0,
        "footprint_radius": 135.0,
        "stops_units": True,
        "stops_projectiles": True,
        "tint": [0.94, 1.06, 1.06],
    },
    "Kingswood/Altar_Of_Exchange": {
        "category": "purge_altar",
        "hades2_obstacle_name": "Sworn_Kingswood_AltarOfExchange",
        "hades2_animation_name": "Sworn_Kingswood_AltarOfExchange_Anim",
        "lua_obstacle_data": "Sworn_Kingswood_AltarOfExchange",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "MESH_Shrine_Blessing_Swap",
        "tex_exact": "T_Blessing_Swap_Albedo",
        "yaw_deg": 0.0,
        "pitch_deg": 30.0,
        "sprite_size": 320,
        "anim_scale": 1.48,
        "anim_offset_y": -118,
        "tallness": 400.0,
        "footprint_radius": 115.0,
        "stops_units": True,
        "stops_projectiles": True,
        "tint": [1.00, 1.00, 1.00],
    },
    "Kingswood/Shop_Exit_Wall": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopExitWall",
        "hades2_animation_name": "SwornProp_Kingswood_ShopExitWall_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "Wall_Full1",
        "mesh_verts": 792,
        "tex_exact": "T_Shop_Walls_Albedo",
        "yaw_deg": -45.0,
        "min_shade": 0.60,
        "ground_shadow": False,
        "sprite_size": 256,
        "anim_scale": 1.68,
        "anim_offset_y": -156,
        "tallness": 540.0,
        "footprint_radius": 80.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.74, 0.80, 0.90],
    },
    "Kingswood/Shop_Wall_Torch": {
        "category": "rest_prop_custom",
        "custom_kind": "shop_wall_torch",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopWallTorch",
        "hades2_animation_name": "SwornProp_Kingswood_ShopWallTorch_Anim",
        "mesh_bundle": "base_prop_hub_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "MESH-HubWallTorch",
        "tex_exact": "T_ShopWallTorch_Albedo",
        "animated_frames": 8,
        "play_speed": 14,
        "sprite_size": 192,
        "anim_scale": 0.96,
        "anim_offset_y": -92,
        "tallness": 360.0,
        "footprint_radius": 32.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [1.05, 0.96, 0.88],
    },
    "Kingswood/Shop_Corner_Pillar": {
        "category": "rest_prop_custom",
        "custom_kind": "shop_corner_pillar",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopCornerPillar",
        "hades2_animation_name": "SwornProp_Kingswood_ShopCornerPillar_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "MESH_Shop_TowerWall_Pillar",
        "mesh_pid": 3600856898986848610,
        "tex_exact": "T_ShopPillar_Albedo",
        "sprite_size": 240,
        "anim_scale": 1.24,
        "anim_offset_y": -98,
        "tallness": 260.0,
        "footprint_radius": 56.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.78, 0.84, 0.92],
    },
    "Kingswood/Rest_Tent": {
        "category": "rest_prop_custom",
        "custom_kind": "rest_tent",
        "hades2_obstacle_name": "SwornProp_Kingswood_RestTent",
        "hades2_animation_name": "SwornProp_Kingswood_RestTent_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "MESH_CRN_Full_B",
        "tex_exact": "T_Rest_Full_Cover_Tent_Albedo",
        "sprite_size": 320,
        "anim_scale": 1.68,
        "anim_offset_y": -115,
        "tallness": 340.0,
        "footprint_radius": 115.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.96, 1.06, 1.24],
    },
    "Kingswood/Rest_Campfire": {
        "category": "rest_prop_custom",
        "custom_kind": "rest_campfire",
        "hades2_obstacle_name": "SwornProp_Kingswood_RestCampfire",
        "hades2_animation_name": "SwornProp_Kingswood_RestCampfire_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_trunk_INNER",
        "tex_exact": "T_Kingswood_DeadTree_Primary",
        "animated_frames": 12,
        "play_speed": 14,
        "sprite_size": 256,
        "anim_scale": 1.18,
        "anim_offset_y": -64,
        "tallness": 145.0,
        "footprint_radius": 65.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [1.00, 1.00, 1.00],
    },
    "Kingswood/Rest_Chest": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_RestChest",
        "hades2_animation_name": "SwornProp_Kingswood_RestChest_Anim",
        "mesh_bundle": "base_prop_hub_assets_all.bundle",
        "tex_bundle": "base_prop_hub_texture_assets_all.bundle",
        "mesh_exact": "SM_ManorChest",
        "tex_exact": "T_HubChest_Albedo",
        "yaw_deg": -45.0,
        "sprite_size": 224,
        "anim_scale": 0.86,
        "anim_offset_y": -46,
        "tallness": 140.0,
        "footprint_radius": 58.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [1.04, 0.98, 0.92],
    },
    "Kingswood/Rest_HayWagon": {
        "category": "rest_prop_custom",
        "custom_kind": "rest_haywagon",
        "hades2_obstacle_name": "SwornProp_Kingswood_RestHayWagon",
        "hades2_animation_name": "SwornProp_Kingswood_RestHayWagon_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "Cube.010",
        "mesh_pid": 99454281077007786,
        "tex_exact": "_OLD_HayWagon_Diffuse",
        "sprite_size": 256,
        "anim_scale": 1.32,
        "anim_offset_y": -70,
        "tallness": 190.0,
        "footprint_radius": 78.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.96, 0.96, 0.92],
    },
    "Kingswood/Rest_Wall_Torch": {
        "category": "rest_prop_custom",
        "custom_kind": "rest_wall_torch",
        "hades2_obstacle_name": "SwornProp_Kingswood_RestWallTorch",
        "hades2_animation_name": "SwornProp_Kingswood_RestWallTorch_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "testwall",
        "mesh_pid": -8398695501675969847,
        "tex_exact": "T_HubWallStone_Albedo",
        "animated_frames": 8,
        "play_speed": 14,
        "sprite_size": 256,
        "anim_scale": 1.54,
        "anim_offset_y": -118,
        "tallness": 360.0,
        "footprint_radius": 68.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.92, 0.94, 1.02],
    },
    "Kingswood/Practice_Dummy": {
        "category": "training_dummy",
        "trs_kind": "practice_dummy",
        "hades2_obstacle_name": "Sworn_Kingswood_PracticeDummy",
        "hades2_animation_name": "Sworn_Kingswood_PracticeDummy_Idle",
        "lua_obstacle_data": "Sworn_Kingswood_PracticeDummy",
        "mesh_bundle": "base_leftovers_model_assets_all.bundle",
        "tex_bundle": "base_leftovers_texture_assets_all.bundle",
        "mesh_exact": "PracticeDummy_Body",
        "mesh_pid": -2205898665333615752,
        "tex_exact": "Dummy_Primary",
        "yaw_deg": 45.0,
        "sprite_size": 240,
        "anim_scale": 0.94,
        "anim_offset_y": -62,
        "tallness": 165.0,
        "footprint_radius": 48.0,
        "stops_units": True,
        "stops_projectiles": True,
        "tint": [0.94, 0.90, 1.04],
    },
    "Kingswood/Dummy_Ring": {
        "category": "floor_decor",
        "trs_kind": "dummy_ring",
        "hades2_obstacle_name": "SwornProp_Kingswood_DummyRing",
        "hades2_animation_name": "SwornProp_Kingswood_DummyRing_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "Cylinder.005",
        "mesh_pid": 3059256251019528657,
        "tex_exact": "T_ShopDummyRing",
        "yaw_deg": 45.0,
        "ground_shadow": False,
        "sprite_size": 320,
        "anim_scale": 1.48,
        "anim_offset_y": 0,
        "tallness": 12.0,
        "footprint_radius": 110.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.96, 0.94, 1.04],
    },
    "Kingswood/Rest_StoneWall_NW": {
        "category": "wall",
        "trs_kind": "rest_stonewall_nw",
        "hades2_obstacle_name": "SwornProp_Kingswood_RestStoneWallNW",
        "hades2_animation_name": "SwornProp_Kingswood_RestStoneWallNW_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "testwall",
        "mesh_pid": -8398695501675969847,
        "tex_exact": "T_HubWallStone_Albedo",
        "yaw_deg": 45.0,
        "ground_shadow": False,
        "sprite_size": 256,
        "anim_scale": 1.48,
        "anim_offset_y": -96,
        "tallness": 290.0,
        "footprint_radius": 62.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.74, 0.78, 0.92],
    },
    "Kingswood/Rest_StoneWall_NE": {
        "category": "wall",
        "trs_kind": "rest_stonewall_ne",
        "hades2_obstacle_name": "SwornProp_Kingswood_RestStoneWallNE",
        "hades2_animation_name": "SwornProp_Kingswood_RestStoneWallNE_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "testwall",
        "mesh_pid": -8398695501675969847,
        "tex_exact": "T_HubWallStone_Albedo",
        "yaw_deg": -45.0,
        "ground_shadow": False,
        "sprite_size": 256,
        "anim_scale": 1.48,
        "anim_offset_y": -96,
        "tallness": 290.0,
        "footprint_radius": 62.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.74, 0.78, 0.92],
    },
    "Kingswood/Rest_LongGrass": {
        "category": "static_prop",
        "trs_kind": "rest_long_grass",
        "hades2_obstacle_name": "SwornProp_Kingswood_RestLongGrass",
        "hades2_animation_name": "SwornProp_Kingswood_RestLongGrass_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "SM_Grass",
        "mesh_verts": 496,
        "tex_exact": "KingswoodGrass_Albedo",
        "yaw_deg": 45.0,
        "ground_shadow": False,
        "sprite_size": 224,
        "anim_scale": 1.12,
        "anim_offset_y": -38,
        "tallness": 85.0,
        "footprint_radius": 45.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.84, 0.98, 0.92],
    },
    "Kingswood/Rest_Basalt": {
        "category": "static_prop",
        "trs_kind": "rest_basalt",
        "hades2_obstacle_name": "SwornProp_Kingswood_RestBasalt",
        "hades2_animation_name": "SwornProp_Kingswood_RestBasalt_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cylinder",
        "mesh_verts": 936,
        "tex_exact": "T_Kingswood_Basalt_Albedo",
        "yaw_deg": 45.0,
        "sprite_size": 240,
        "anim_scale": 1.08,
        "anim_offset_y": -78,
        "tallness": 210.0,
        "footprint_radius": 56.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.66, 0.72, 0.88],
    },
    "Kingswood/Rest_Mantlet": {
        "category": "wall",
        "trs_kind": "rest_mantlet",
        "hades2_obstacle_name": "SwornProp_Kingswood_RestMantlet",
        "hades2_animation_name": "SwornProp_Kingswood_RestMantlet_Anim",
        "mesh_bundle": "base_environment_cornucopia_assets_all.bundle",
        "tex_bundle": "base_prop_cornucopia_texture_assets_all.bundle",
        "mesh_exact": "MESH_Manlet_1pike_Large",
        "mesh_pid": -4345220600174849726,
        "tex_exact": "T_Cornwall_ExitMantlet",
        "yaw_deg": -45.0,
        "sprite_size": 256,
        "anim_scale": 1.48,
        "anim_offset_y": -115,
        "tallness": 320.0,
        "footprint_radius": 58.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.76, 0.84, 0.92],
    },
    "Kingswood/Shop_Brazier": {
        "category": "rest_prop_custom",
        "custom_kind": "shop_brazier",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopBrazier",
        "hades2_animation_name": "SwornProp_Kingswood_ShopBrazier_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "Cube",
        "mesh_verts": 1789,
        "tex_exact": "T_Shop_Brazier_Albedo",
        "animated_frames": 10,
        "play_speed": 14,
        "sprite_size": 256,
        "anim_scale": 1.08,
        "anim_offset_y": -84,
        "tallness": 220.0,
        "footprint_radius": 52.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.94, 0.90, 0.86],
    },
    "Kingswood/Shop_Archwork_NW": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopArchworkNW",
        "hades2_animation_name": "SwornProp_Kingswood_ShopArchworkNW_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "MESH_Camelot_CastleRail",
        "mesh_verts": 940,
        "tex_exact": "T_Shop_Archwork_Primary",
        "yaw_deg": 45.0,
        "ground_shadow": False,
        "min_shade": 0.64,
        "sprite_size": 240,
        "anim_scale": 1.42,
        "anim_offset_y": -118,
        "tallness": 340.0,
        "footprint_radius": 44.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.94, 1.00, 0.98],
    },
    "Kingswood/Shop_Archwork_NE": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopArchworkNE",
        "hades2_animation_name": "SwornProp_Kingswood_ShopArchworkNE_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "MESH_Camelot_CastleRail",
        "mesh_verts": 940,
        "tex_exact": "T_Shop_Archwork_Primary",
        "yaw_deg": -45.0,
        "ground_shadow": False,
        "min_shade": 0.64,
        "sprite_size": 240,
        "anim_scale": 1.42,
        "anim_offset_y": -118,
        "tallness": 340.0,
        "footprint_radius": 44.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.94, 1.00, 0.98],
    },
    "Kingswood/Shop_Railing_NW": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopRailingNW",
        "hades2_animation_name": "SwornProp_Kingswood_ShopRailingNW_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "Cube.010",
        "mesh_verts": 1251,
        "tex_exact": "T_ShopRailing_Albedo",
        "yaw_deg": 45.0,
        "ground_shadow": False,
        "min_shade": 0.66,
        "sprite_size": 224,
        "anim_scale": 1.38,
        "anim_offset_y": -78,
        "tallness": 170.0,
        "footprint_radius": 42.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.92, 0.98, 0.96],
    },
    "Kingswood/Shop_Railing_NE": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopRailingNE",
        "hades2_animation_name": "SwornProp_Kingswood_ShopRailingNE_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "Cube.010",
        "mesh_verts": 1251,
        "tex_exact": "T_ShopRailing_Albedo",
        "yaw_deg": -45.0,
        "ground_shadow": False,
        "min_shade": 0.66,
        "sprite_size": 224,
        "anim_scale": 1.38,
        "anim_offset_y": -78,
        "tallness": 170.0,
        "footprint_radius": 42.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.92, 0.98, 0.96],
    },
    "Kingswood/Shop_Tower_Arch": {
        "category": "rest_prop_custom",
        "custom_kind": "shop_tower_exit",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopTowerArch",
        "hades2_animation_name": "SwornProp_Kingswood_ShopTowerArch_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "MESH_ShopTower_EXIT",
        "mesh_pid": 1739143918585605322,
        "tex_exact": "T_Shop_TowerExit_Main_Primary",
        "sprite_size": 320,
        "anim_scale": 2.08,
        "anim_offset_y": -172,
        "tallness": 580.0,
        "footprint_radius": 82.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.76, 0.84, 0.94],
    },
    "Kingswood/Shop_Pillar": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopPillar",
        "hades2_animation_name": "SwornProp_Kingswood_ShopPillar_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "SM_FisherKingPillar1",
        "mesh_verts": 360,
        "tex_exact": "T_ShopPillar_Albedo",
        "yaw_deg": 45.0,
        "sprite_size": 240,
        "anim_scale": 1.24,
        "anim_offset_y": -115,
        "tallness": 390.0,
        "footprint_radius": 52.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.94, 1.00, 0.98],
    },
    "Kingswood/Shop_SunStone": {
        "category": "floor_decor",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopSunStone",
        "hades2_animation_name": "SwornProp_Kingswood_ShopSunStone_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "MESH-SunStone",
        "mesh_verts": 2342,
        "extra_mesh_exact": "MESH-Center",
        "extra_mesh_verts": 76,
        "tex_exact": "T_ShopSunStone_Albedo",
        "yaw_deg": 45.0,
        "pitch_deg": 30.0,
        "ground_shadow": False,
        "outline_px": 1,
        "min_shade": 0.74,
        "sprite_size": 320,
        "anim_scale": 1.85,
        "anim_offset_y": -124,
        "tallness": 10.0,
        "footprint_radius": 60.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.96, 1.04, 1.02],
    },
    "Kingswood/Shop_Barrel": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopBarrel",
        "hades2_animation_name": "SwornProp_Kingswood_ShopBarrel_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_hub_texture_assets_all.bundle",
        "mesh_exact": "MESH_Hub_Barrel",
        "mesh_verts": 394,
        "tex_exact": "T_Hub_Barrel_Albedo",
        "yaw_deg": 45.0,
        "sprite_size": 192,
        "anim_scale": 0.72,
        "anim_offset_y": -38,
        "tallness": 105.0,
        "footprint_radius": 44.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.98, 0.96, 0.90],
    },
    "Kingswood/Shop_Gargoyle": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_ShopGargoyle",
        "hades2_animation_name": "SwornProp_Kingswood_ShopGargoyle_Anim",
        "mesh_bundle": "base_prop_camelot_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "SM_Gargoyle",
        "mesh_verts": 1114,
        "tex_exact": "T_Shop_Gargoyle_Primary",
        "yaw_deg": 45.0,
        "min_shade": 0.72,
        "sprite_size": 224,
        "anim_scale": 1.05,
        "anim_offset_y": -64,
        "tallness": 200.0,
        "footprint_radius": 48.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [1.18, 1.24, 1.20],
    },
    "Kingswood/Rose_Wall_NW": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_RoseWallNW",
        "hades2_animation_name": "SwornProp_Kingswood_RoseWallNW_Anim",
        "mesh_bundle": "patch_prop_kingswood_assets_all.bundle",
        "tex_bundle": "patch_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "testwall",
        "mesh_verts": 363,
        "tex_exact": "T_rosewall_primary",
        "yaw_deg": 45.0,
        "ground_shadow": False,
        "min_shade": 0.64,
        "sprite_size": 240,
        "anim_scale": 1.32,
        "anim_offset_y": -98,
        "tallness": 270.0,
        "footprint_radius": 52.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [1.00, 0.98, 0.98],
    },
    "Kingswood/Rose_Wall_NE": {
        "category": "wall",
        "hades2_obstacle_name": "SwornProp_Kingswood_RoseWallNE",
        "hades2_animation_name": "SwornProp_Kingswood_RoseWallNE_Anim",
        "mesh_bundle": "patch_prop_kingswood_assets_all.bundle",
        "tex_bundle": "patch_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "testwall",
        "mesh_verts": 363,
        "tex_exact": "T_rosewall_primary",
        "yaw_deg": -45.0,
        "ground_shadow": False,
        "min_shade": 0.64,
        "sprite_size": 240,
        "anim_scale": 1.32,
        "anim_offset_y": -98,
        "tallness": 270.0,
        "footprint_radius": 52.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [1.00, 0.98, 0.98],
    },
    "Kingswood/Rose_Ivy": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_RoseIvy",
        "hades2_animation_name": "SwornProp_Kingswood_RoseIvy_Anim",
        "mesh_bundle": "patch_prop_kingswood_assets_all.bundle",
        "tex_bundle": "patch_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_ivy_big",
        "mesh_verts": 36,
        "tex_exact": "Kingswood_Rose_ivy_Primary",
        "yaw_deg": 45.0,
        "ground_shadow": False,
        "outline_px": 1,
        "min_shade": 0.68,
        "sprite_size": 224,
        "anim_scale": 1.05,
        "anim_offset_y": -45,
        "tallness": 120.0,
        "footprint_radius": 40.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [1.02, 0.98, 0.98],
    },
    # -------------------------------------------------------------------------
    # Kingswood - Plus & R_Combat Exit-Wall Architectural Composites
    # -------------------------------------------------------------------------
    "Kingswood/Trap_Cover_1x3": {
        "category": "wall",
        "trs_kind": "trap_cover_1x3",
        "hades2_obstacle_name": "SwornProp_Kingswood_TrapCover1x3",
        "hades2_animation_name": "SwornProp_Kingswood_TrapCover1x3_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.014",
        "mesh_verts": 437,
        "tex_exact": "KingswoodCoverTall_Detail",
        "yaw_deg": 45.0,
        "sprite_size": 320,
        "anim_scale": 1.52,
        "anim_offset_y": -132,
        "tallness": 295.0,
        "footprint_radius": 75.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.88, 0.96, 0.94],
    },
    "Kingswood/Trap_Cover_3x1": {
        "category": "wall",
        "trs_kind": "trap_cover_3x1",
        "hades2_obstacle_name": "SwornProp_Kingswood_TrapCover3x1",
        "hades2_animation_name": "SwornProp_Kingswood_TrapCover3x1_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.014",
        "mesh_verts": 437,
        "tex_exact": "KingswoodCoverTall_Detail",
        "yaw_deg": 45.0,
        "sprite_size": 320,
        "anim_scale": 1.52,
        "anim_offset_y": -132,
        "tallness": 295.0,
        "footprint_radius": 75.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.88, 0.96, 0.94],
    },
    "Kingswood/Plus_Center_Planter": {
        "category": "wall",
        "trs_kind": "plus_center_planter",
        "hades2_obstacle_name": "SwornProp_Kingswood_PlusPlanter",
        "hades2_animation_name": "SwornProp_Kingswood_PlusPlanter_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.014",
        "mesh_verts": 437,
        "tex_exact": "KingswoodCoverTall_Detail",
        "yaw_deg": 45.0,
        "sprite_size": 360,
        "anim_scale": 1.70,
        "anim_offset_y": -145,
        "tallness": 340.0,
        "footprint_radius": 115.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.88, 0.96, 0.94],
    },
    "Kingswood/Corner_Knight_Shrine": {
        "category": "wall",
        "trs_kind": "corner_knight_shrine",
        "hades2_obstacle_name": "SwornProp_Kingswood_CornerKnightShrine",
        "hades2_animation_name": "SwornProp_Kingswood_CornerKnightShrine_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Cube.006",
        "mesh_verts": 385,
        "tex_exact": "KingswoodPillarLarge_Albedo",
        "yaw_deg": 45.0,
        "sprite_size": 360,
        "anim_scale": 1.98,
        "anim_offset_y": -245,
        "tallness": 620.0,
        "footprint_radius": 92.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.88, 0.96, 0.94],
    },
    "Kingswood/Exit_Wall_Panel": {
        "category": "wall",
        "trs_kind": "exit_wall_panel",
        "hades2_obstacle_name": "SwornProp_Kingswood_ExitWallPanel",
        "hades2_animation_name": "SwornProp_Kingswood_ExitWallPanel_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Wall_Full1",
        "mesh_verts": 792,
        "tex_exact": "T_Kingswood_RockWall_Ruin_Albedo",
        "yaw_deg": -45.0,
        "ground_shadow": False,
        "sprite_size": 320,
        "anim_scale": 1.68,
        "anim_offset_y": -146,
        "tallness": 540.0,
        "footprint_radius": 80.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.88, 0.96, 0.94],
    },
    "Kingswood/Exit_Wall_Pier": {
        "category": "wall",
        "trs_kind": "exit_wall_pier",
        "hades2_obstacle_name": "SwornProp_Kingswood_ExitWallPier",
        "hades2_animation_name": "SwornProp_Kingswood_ExitWallPier_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "Wall_Full1",
        "mesh_verts": 792,
        "tex_exact": "T_Kingswood_RockWall_Ruin_Albedo",
        "yaw_deg": -45.0,
        "ground_shadow": False,
        "sprite_size": 320,
        "anim_scale": 1.56,
        "anim_offset_y": -142,
        "tallness": 520.0,
        "footprint_radius": 62.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.88, 0.96, 0.94],
    },
    "Kingswood/Wall_Arch_NE": {
        "category": "wall",
        "trs_kind": "wall_arch_ne",
        "hades2_obstacle_name": "SwornProp_Kingswood_WallArchNE",
        "hades2_animation_name": "SwornProp_Kingswood_WallArchNE_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_Kingswood_Tile_Arch",
        "mesh_verts": 1128,
        "tex_exact": "KingswoodArch_Primary",
        "yaw_deg": 45.0,
        "ground_shadow": False,
        "sprite_size": 288,
        "anim_scale": 1.32,
        "anim_offset_y": -145,
        "tallness": 500.0,
        "footprint_radius": 72.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.88, 0.96, 0.94],
    },
    "Kingswood/Wall_Arch_NW": {
        "category": "wall",
        "trs_kind": "wall_arch_nw",
        "hades2_obstacle_name": "SwornProp_Kingswood_WallArchNW",
        "hades2_animation_name": "SwornProp_Kingswood_WallArchNW_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH_Kingswood_Tile_Arch",
        "mesh_verts": 1128,
        "tex_exact": "KingswoodArch_Primary",
        "yaw_deg": 45.0,
        "ground_shadow": False,
        "sprite_size": 288,
        "anim_scale": 1.32,
        "anim_offset_y": -145,
        "tallness": 500.0,
        "footprint_radius": 72.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.88, 0.96, 0.94],
    },
    "Kingswood/Gawain_Statue": {
        "category": "gawain_statue",
        "hades2_obstacle_name": "SwornProp_Kingswood_GawainStatue",
        "hades2_animation_name": "SwornProp_Kingswood_GawainStatue_Anim",
        "mesh_bundle": "patch_prop_kingswood_assets_all.bundle",
        "tex_bundle": "patch_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "SirGawain_TrueForm.002",
        "mesh_verts": 6956,
        "tex_exact": "SirGawainStatue_Body_Albedo",
        "yaw_deg": 45.0,
        "pitch_deg": 30.0,
        "sprite_size": 320,
        "anim_scale": 1.65,
        "anim_offset_y": -145,
        "tallness": 520.0,
        "footprint_radius": 130.0,
        "stops_units": True,
        "stops_projectiles": True,
        "tint": [0.92, 1.00, 0.96],
    },
    # -------------------------------------------------------------------------
    # Kingswood Miniboss Chasm Arena Props (Questing Beast & Bane Of Crows)
    # -------------------------------------------------------------------------
    "Kingswood/QB_Egg": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_QBEgg",
        "hades2_animation_name": "SwornProp_Kingswood_QBEgg_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH-QB_Egg",
        "mesh_verts": 559,
        "tex_exact": "QuestingBeastEgg_Albedo",
        "qb_egg_glow": True,
        "yaw_deg": 45.0,
        "sprite_size": 160,
        "anim_scale": 0.68,
        "anim_offset_y": -28,
        "tallness": 85.0,
        "footprint_radius": 34.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.76, 1.06, 0.80],
    },
    "Kingswood/Round_Cage": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_RoundCage",
        "hades2_animation_name": "SwornProp_Kingswood_RoundCage_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "Cylinder.001",
        "mesh_verts": 1320,
        "tex_exact": "RoundCage_Detail",
        "yaw_deg": 45.0,
        "sprite_size": 240,
        "anim_scale": 1.18,
        "anim_offset_y": -105,
        "tallness": 340.0,
        "footprint_radius": 48.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.84, 0.88, 0.88],
    },
    "Kingswood/Square_Cage": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_SquareCage",
        "hades2_animation_name": "SwornProp_Kingswood_SquareCage_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "Cylinder.004",
        "mesh_verts": 275,
        "tex_exact": "SquareCage_Detail",
        "yaw_deg": 45.0,
        "sprite_size": 224,
        "anim_scale": 0.96,
        "anim_offset_y": -62,
        "tallness": 185.0,
        "footprint_radius": 52.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.74, 0.64, 0.60],
    },
    "Kingswood/Square_Cage_Wide": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_SquareCageWide",
        "hades2_animation_name": "SwornProp_Kingswood_SquareCageWide_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "Cylinder.004",
        "mesh_verts": 692,
        "tex_exact": "SquareCage_Detail",
        "yaw_deg": 45.0,
        "sprite_size": 240,
        "anim_scale": 1.12,
        "anim_offset_y": -66,
        "tallness": 195.0,
        "footprint_radius": 62.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.74, 0.64, 0.60],
    },
    "Kingswood/Stalagmite": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_Stalagmite",
        "hades2_animation_name": "SwornProp_Kingswood_Stalagmite_Anim",
        "mesh_bundle": "base_prop_general_assets_all.bundle",
        "tex_bundle": "base_prop_general_texture_assets_all.bundle",
        "mesh_exact": "SM_StalagmiteLarge",
        "mesh_verts": 493,
        "tex_exact": "StalagmiteLarge_Primary",
        "yaw_deg": 45.0,
        "sprite_size": 224,
        "anim_scale": 1.22,
        "anim_offset_y": -110,
        "tallness": 320.0,
        "footprint_radius": 54.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.58, 0.76, 0.70],
    },
    "Kingswood/Bear_Skull": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_BearSkull",
        "hades2_animation_name": "SwornProp_Kingswood_BearSkull_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "SM_BearSkull",
        "mesh_verts": 170,
        "tex_exact": "KingswoodBones_Albedo",
        "yaw_deg": 45.0,
        "sprite_size": 192,
        "anim_scale": 0.88,
        "anim_offset_y": -34,
        "tallness": 95.0,
        "footprint_radius": 40.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.96, 0.98, 0.92],
    },
    "Kingswood/Moose_Skull": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_MooseSkull",
        "hades2_animation_name": "SwornProp_Kingswood_MooseSkull_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "SM_MooseSkull",
        "mesh_verts": 202,
        "tex_exact": "KingswoodBones_Albedo",
        "yaw_deg": 45.0,
        "sprite_size": 208,
        "anim_scale": 0.96,
        "anim_offset_y": -34,
        "tallness": 95.0,
        "footprint_radius": 44.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.96, 0.98, 0.92],
    },
    "Kingswood/Rib_Cage": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_RibCage",
        "hades2_animation_name": "SwornProp_Kingswood_RibCage_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "MESH-RibCage",
        "mesh_verts": 1156,
        "tex_exact": "KingswoodBones_Albedo",
        "yaw_deg": 45.0,
        "sprite_size": 224,
        "anim_scale": 1.08,
        "anim_offset_y": -46,
        "tallness": 135.0,
        "footprint_radius": 52.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.96, 0.98, 0.92],
    },
    "Kingswood/Big_Rib": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_BigRib",
        "hades2_animation_name": "SwornProp_Kingswood_BigRib_Anim",
        "mesh_bundle": "base_environment_kingswood_assets_all.bundle",
        "tex_bundle": "base_environment_kingswood_texture_assets_all.bundle",
        "mesh_exact": "SM_BigRib",
        "mesh_verts": 87,
        "tex_exact": "KingswoodBones_Albedo",
        "yaw_deg": 45.0,
        "sprite_size": 176,
        "anim_scale": 0.82,
        "anim_offset_y": -36,
        "tallness": 110.0,
        "footprint_radius": 36.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.96, 0.98, 0.92],
    },
    "Kingswood/Briar_Root_Coil": {
        "category": "static_prop",
        "hades2_obstacle_name": "SwornProp_Kingswood_BriarRoot",
        "hades2_animation_name": "SwornProp_Kingswood_BriarRoot_Anim",
        "mesh_bundle": "base_prop_kingswood_assets_all.bundle",
        "tex_bundle": "base_prop_kingswood_texture_assets_all.bundle",
        "mesh_exact": "default",
        "mesh_verts": 2025,
        "tex_exact": "Briarroot2_Detail",
        "yaw_deg": 45.0,
        "sprite_size": 224,
        "anim_scale": 1.18,
        "anim_offset_y": -48,
        "tallness": 145.0,
        "footprint_radius": 54.0,
        "stops_units": False,
        "stops_projectiles": False,
        "tint": [0.74, 0.92, 0.76],
    },
}


def generate_animated_water_assets(
    sworn_dir: Path,
    staging_root: Path,
    pkg_name: str = "JarlUlsfark-SWORNConstructs_BiomeWirralForest",
    tileset_name: str = "Wirral",
) -> tuple[list[str], list[str]]:
    """Generate seamlessly looping animated SWORN water caustics & waterfall cascades from SWORN's
    native NoiseCaustic02 / NoiseCaustic03 and T_Hubwaterfall_Noise_B textures.
    Returns (extra_obs_sjson_blocks, extra_anim_sjson_blocks).
    """
    aa = sworn_dir / "SWORN_Data" / "StreamingAssets" / "aa" / "StandaloneWindows64"
    water_root = staging_root / "Tilesets" / tileset_name / "Water"
    caustic_dir = water_root / "SwornWater_Caustics"
    fall_dir = water_root / "SwornWater_Waterfall"
    caustic_dir.mkdir(parents=True, exist_ok=True)
    fall_dir.mkdir(parents=True, exist_ok=True)

    # Load SWORN's native caustic noise textures
    c2_arr = c3_arr = None
    vfx_b = aa / "base_misc_vfx_texture_assets_all.bundle"
    if vfx_b.exists():
        ev = UnityPy.load(str(vfx_b))
        _, o2 = _find_exact_asset(ev, "Texture2D", "NoiseCaustic02")
        _, o3 = _find_exact_asset(ev, "Texture2D", "NoiseCaustic03")
        if o2 is not None:
            c2_arr = np.array(o2.read().image.convert("L").resize((256, 256), Image.LANCZOS), dtype=np.float32) / 255.0
        if o3 is not None:
            c3_arr = np.array(o3.read().image.convert("L").resize((256, 256), Image.LANCZOS), dtype=np.float32) / 255.0
    if c2_arr is None:
        yy, xx = np.mgrid[0:256, 0:256] / 256.0
        c2_arr = 0.5 + 0.5 * np.sin(xx * 6 * math.pi) * np.cos(yy * 6 * math.pi)
    if c3_arr is None:
        c3_arr = np.rot90(c2_arr)

    # 1. 16-frame seamlessly looping 2:1 isometric water caustic shimmer (192x96)
    CW, CH = 192, 96
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float32)
    nx = (xx / (CW - 1)) * 2.0 - 1.0
    ny = (yy / (CH - 1)) * 2.0 - 1.0
    # Soft 2:1 elliptical radial vignette so adjacent caustic tiles overlap seamlessly
    rad = np.sqrt(nx * nx + ny * ny)
    vign = np.clip(1.0 - np.clip((rad - 0.30) / 0.70, 0.0, 1.0), 0.0, 1.0) ** 1.6

    n_caustic_frames = 16
    for fi in range(n_caustic_frames):
        sh1 = int(round(fi * 256 / n_caustic_frames))
        sh2 = int(round((fi * 2) * 256 / n_caustic_frames))
        l1 = np.roll(np.roll(c2_arr, sh1, axis=0), sh1, axis=1)
        l2 = np.roll(np.roll(c3_arr, -sh1, axis=0), sh2, axis=1)
        # Crisp bright SWORN cellular caustic web (thin interlaced bright ripples, zero hot center dot!)
        ridge1 = np.clip((l1 - 0.52) / 0.48, 0.0, 1.0) ** 1.4
        ridge2 = np.clip((l2 - 0.52) / 0.48, 0.0, 1.0) ** 1.4
        web = np.clip(np.maximum(ridge1, ridge2) * 0.78 + (ridge1 * ridge2) * 0.90, 0.0, 1.0)
        # Project to 2:1 isometric (192x96)
        web_im = Image.fromarray((web * 255).astype(np.uint8), mode="L").resize((CW, CH), Image.BILINEAR)
        w_f = (np.array(web_im, dtype=np.float32) / 255.0) * vign
        rgba = np.zeros((CH, CW, 4), dtype=np.uint8)
        rgba[:, :, 0] = np.clip(75.0 + 145.0 * w_f, 0, 255).astype(np.uint8)
        rgba[:, :, 1] = np.clip(200.0 + 55.0 * w_f, 0, 255).astype(np.uint8)
        rgba[:, :, 2] = 255
        rgba[:, :, 3] = np.clip(w_f * 130.0, 0, 255).astype(np.uint8)
        Image.fromarray(rgba, mode="RGBA").save(caustic_dir / f"SwornWater_Caustics{fi + 1:04d}.png")

    # 2. 12-frame seamlessly looping waterfall cascade + white impact spray (160x192)
    wf_arr = None
    hub_b = aa / "base_prop_hub_texture_assets_all.bundle"
    if hub_b.exists():
        eh = UnityPy.load(str(hub_b))
        _, ow = _find_exact_asset(eh, "Texture2D", "T_Hubwaterfall_Noise_B")
        if ow is not None:
            wf_arr = np.array(ow.read().image.convert("L").resize((160, 192), Image.LANCZOS), dtype=np.float32) / 255.0
    if wf_arr is None:
        wf_arr = np.array(Image.fromarray((c2_arr * 255).astype(np.uint8)).resize((160, 192)), dtype=np.float32) / 255.0

    FW, FH = 160, 192
    fy, fx = np.mgrid[0:FH, 0:FW].astype(np.float32)
    fnx = (fx / (FW - 1)) * 2.0 - 1.0
    fny = fy / (FH - 1)  # 0=top lip, 1=bottom splash
    # Waterfall column mask: narrower crisp stream falling down + billowy splash at bottom
    col_w = 0.52 + 0.28 * (fny ** 2.2)
    h_mask = np.clip(1.0 - np.abs(fnx) / col_w, 0.0, 1.0) ** 0.85
    v_fade = np.clip(fny / 0.14, 0.0, 1.0) * np.clip((1.0 - fny) / 0.12, 0.0, 1.0)
    splash_zone = np.exp(-((fny - 0.84) / 0.12) ** 2) * np.clip(1.0 - np.abs(fnx) / 0.88, 0.0, 1.0)
    top_lip = np.exp(-((fny - 0.10) / 0.06) ** 2) * np.clip(1.0 - np.abs(fnx) / 0.55, 0.0, 1.0)

    n_fall_frames = 12
    for fi in range(n_fall_frames):
        dy1 = int(round(fi * FH / n_fall_frames))
        dy2 = int(round((fi * 2) * FH / n_fall_frames))
        s1 = np.roll(wf_arr, dy1, axis=0)
        s2 = np.roll(wf_arr, dy2, axis=0)
        streaks = np.clip((s1 * 0.65 + s2 * 0.55) ** 1.15, 0.0, 1.0)
        body = (0.35 + 0.65 * streaks) * h_mask * v_fade
        foam = np.clip((splash_zone * (0.55 + 0.65 * s2)) + (top_lip * (0.55 + 0.55 * s1)), 0.0, 1.0)
        val = np.clip(body + foam * 0.85, 0.0, 1.0)
        rgba = np.zeros((FH, FW, 4), dtype=np.uint8)
        rgba[:, :, 0] = np.clip(40.0 + 215.0 * foam + 75.0 * streaks * body, 0, 255).astype(np.uint8)
        rgba[:, :, 1] = np.clip(165.0 + 90.0 * foam + 65.0 * streaks * body, 0, 255).astype(np.uint8)
        rgba[:, :, 2] = 255
        rgba[:, :, 3] = np.clip(val * 215.0, 0, 255).astype(np.uint8)
        Image.fromarray(rgba, mode="RGBA").save(fall_dir / f"SwornWater_Waterfall{fi + 1:04d}.png")

    obs_blocks = [
        f"""\t\t{{
\t\t\tName = "SwornWater_Caustics"
\t\t\tInheritFrom = "1_BaseTerrainTile"
\t\t\tDisplayInEditor = false
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "SwornWater_Caustics_Anim"
\t\t\t\tStopsUnits = false
\t\t\t\tStopsProjectiles = false
\t\t\t\tStopsLight = false
\t\t\t\tOffset = {{ X = 0 Y = 0 }}
\t\t\t}}
\t\t}}""",
        f"""\t\t{{
\t\t\tName = "SwornWater_Waterfall"
\t\t\tInheritFrom = "1_BaseTerrainTile"
\t\t\tDisplayInEditor = false
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "SwornWater_Waterfall_Anim"
\t\t\t\tStopsUnits = false
\t\t\t\tStopsProjectiles = false
\t\t\t\tStopsLight = false
\t\t\t\tTallness = 220.0
\t\t\t\tOffset = {{ X = 0 Y = 0 }}
\t\t\t}}
\t\t}}""",
    ]
    anim_blocks = [
        f"""\t\t{{
\t\t\tName = "SwornWater_Caustics_Anim"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Water\\\\SwornWater_Caustics\\\\SwornWater_Caustics"
\t\t\tType = "Book"
\t\t\tNumFrames = {n_caustic_frames}
\t\t\tStartFrame = 1
\t\t\tEndFrame = {n_caustic_frames}
\t\t\tPlaySpeed = 12.0
\t\t\tLoop = true
\t\t\tRandomStartFrame = true
\t\t\tBlendMode = "Additive"
\t\t\tScale = 1.0
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Id"
\t\t}}""",
        f"""\t\t{{
\t\t\tName = "SwornWater_Waterfall_Anim"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Water\\\\SwornWater_Waterfall\\\\SwornWater_Waterfall"
\t\t\tType = "Book"
\t\t\tNumFrames = {n_fall_frames}
\t\t\tStartFrame = 1
\t\t\tEndFrame = {n_fall_frames}
\t\t\tPlaySpeed = 15.0
\t\t\tLoop = true
\t\t\tRandomStartFrame = true
\t\t\tBlendMode = "Normal"
\t\t\tScale = 1.25
\t\t\tOffsetY = -45
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Isometric"
\t\t}}""",
    ]
    return obs_blocks, anim_blocks


def _find_exact_asset(env, type_name: str, exact_name: str, exact_verts: int | None = None):
    """Find an exact Unity asset by m_Name (optionally disambiguated by exact vertex count)."""
    best = None
    best_v = -1
    for o in env.objects:
        if o.type.name != type_name:
            continue
        try:
            d = o.read()
            if d.m_Name == exact_name:
                if type_name == "Mesh":
                    vc = d.m_VertexData.m_VertexCount
                    if exact_verts is not None:
                        if vc == exact_verts:
                            return d.m_Name, o
                    elif vc > best_v:
                        best = (d.m_Name, o)
                        best_v = vc
                else:
                    return d.m_Name, o
        except Exception:
            continue
    return best if best is not None else (None, None)


def _find_best_asset(env, type_name: str, patterns: list[str], prefer_albedo: bool = False):
    cands = []
    for o in env.objects:
        if o.type.name != type_name:
            continue
        try:
            d = o.read()
            nm = d.m_Name
        except Exception:
            continue
        if prefer_albedo and any(skip in nm.lower() for skip in ("normal", "_n", "rough", "metal", "ao", "mask", "orm", "sdf")):
            continue
        cands.append((nm, o))
    for pat in patterns:
        pl = pat.lower()
        for nm, o in cands:
            if pl in nm.lower():
                return nm, o
    return (cands[0][0], cands[0][1]) if cands else (None, None)


def resolve_and_render_objects(
    extracted_json: Path | None,
    sworn_dir: Path,
    registry_path: Path,
    sprite_out_dir: Path,
    pkg_name: str,
    sjson_out_dir: Path | None = None,
    lua_out_path: Path | None = None,
    write_registry: bool = True,
    render_all_recipes: bool = False,
    tileset_name: str = "Wirral",
    only_keys: list[str] | None = None,
    generate_water: bool = True,
) -> dict:
    """Resolve every SWORN object needed by extracted_map.json (reuse first, create & register if missing).

    When render_all_recipes=True (or extracted_json is None), renders ALL registered biome prop recipes
    and animated water ONCE into Tilesets\\<tileset_name>\\{Props,Water} for unified per-biome .pkg packing.
    """
    ext = json.loads(extracted_json.read_text(encoding="utf-8")) if (extracted_json is not None and extracted_json.exists()) else {}
    aa = sworn_dir / "SWORN_Data" / "StreamingAssets" / "aa" / "StandaloneWindows64"

    if registry_path.exists():
        reg = json.loads(registry_path.read_text(encoding="utf-8"))
    else:
        reg = {"schema_version": 1, "objects": {}}
    objs_reg = reg.setdefault("objects", {})

    # Determine canonical object keys needed for this map (or ALL biome recipes in unified per-biome mode!)
    if only_keys is not None:
        needed_keys: set[str] = set(only_keys)
    else:
        needed_keys = set(KINGSWOOD_OBJECT_RECIPES.keys()) if (render_all_recipes or not ext) else set()
    if ext.get("exit_portals"):
        for ep in ext["exit_portals"]:
            needed_keys.add(ep["sworn_key"])
        needed_keys.add("Kingswood/Pillar_Variant_A")
        needed_keys.add("Kingswood/Arch_Wall_Infill")
        needed_keys.add("Kingswood/Exit_Wall_Panel")
        needed_keys.add("Kingswood/Exit_Wall_Pier")
    if ext.get("shop_pedestals") or "shop" in ext.get("map_name", "").lower():
        needed_keys.add("Kingswood/Shop_Pedestal")
        needed_keys.add("Kingswood/Shop_Exit_Wall")
        needed_keys.add("Kingswood/Shop_Tower_Arch")
        needed_keys.add("Kingswood/Shop_Wall_Torch")
        needed_keys.add("Kingswood/Shop_Pillar")
        needed_keys.add("Kingswood/Shop_Corner_Pillar")
        needed_keys.add("Kingswood/Shop_Brazier")
        needed_keys.add("Kingswood/Dummy_Ring")
        needed_keys.add("Kingswood/Practice_Dummy")
        needed_keys.add("Kingswood/ExitDoor")
    if ext.get("healing_fountains") or "rest" in ext.get("map_name", "").lower():
        needed_keys.add("Kingswood/Health_Fountain")
        needed_keys.add("Kingswood/Altar_Of_Exchange")
        needed_keys.add("Kingswood/Rest_Tent")
        needed_keys.add("Kingswood/Rest_Campfire")
        needed_keys.add("Kingswood/Rest_Chest")
        needed_keys.add("Kingswood/Rest_HayWagon")
        needed_keys.add("Kingswood/Rest_Wall_Torch")
        needed_keys.add("Kingswood/Practice_Dummy")
        needed_keys.add("Kingswood/Dummy_Ring")
        needed_keys.add("Kingswood/Rest_StoneWall_NW")
        needed_keys.add("Kingswood/Rest_StoneWall_NE")
        needed_keys.add("Kingswood/Rest_LongGrass")
        needed_keys.add("Kingswood/Rest_Basalt")
        needed_keys.add("Kingswood/Rest_Mantlet")
        needed_keys.add("Kingswood/Briar_Root_Coil")
        needed_keys.add("Kingswood/ExitDoor")
        needed_keys.add("Kingswood/Exit_Wall_Panel")
        needed_keys.add("Kingswood/Exit_Wall_Pier")
        needed_keys.add("Kingswood/Tree_Canopy_FG")
        needed_keys.add("Kingswood/Pine_Tree")
        needed_keys.add("Kingswood/Gawain_ExitDoor")
    if ext.get("boss_spawns") or "shop" in ext.get("map_name", "").lower():
        needed_keys.add("Kingswood/Gawain_ExitDoor")
    if "kay" in ext.get("map_name", "").lower():
        needed_keys.add("Kingswood/Gawain_Statue")
    if ext.get("destructibles"):
        needed_keys.add("Kingswood/Vase")
    if ext.get("grass_tufts"):
        needed_keys.add("Kingswood/Grass")
    for tr in ext.get("traps", []):
        t_low = (tr.get("name", "") + " " + tr.get("sworn_key", "")).lower()
        if "spike" in t_low:
            needed_keys.add("Kingswood/Spike_Trap")
        elif "barrel" in t_low or "explos" in t_low:
            needed_keys.add("Kingswood/Explosive_Barrel")
        elif "arrow" in t_low and "ballista" not in t_low:
            needed_keys.add("Kingswood/Arrow_Trap")
            needed_keys.add("Kingswood/Arrow_Shooter")
    for dp in ext.get("designer_props", []):
        low = dp.get("name", "").lower()
        if "cover half" in low:
            needed_keys.add("Kingswood/Cover_Half")
        elif "trap cover" in low:
            needed_keys.add("Kingswood/Trap_Cover_1x3")
            needed_keys.add("Kingswood/Trap_Cover_3x1")
        elif "cover" in low and "chalice" in low:
            needed_keys.add("Kingswood/Cover_Pillar")
        elif "cover" in low and "skull" in low:
            needed_keys.add("Kingswood/Cover_Skull")
        elif "cover" in low and "arch" in low:
            needed_keys.add("Kingswood/Cover_Tall_Arch")
        elif "cover full" in low or "cover tall" in low:
            needed_keys.add("Kingswood/Cover_Pillar")
            needed_keys.add("Kingswood/Cover_Tall_Stone")
            if "dither" in low:
                needed_keys.add("Kingswood/Plus_Center_Planter")
        elif "pillar connector" in low and "chalice" in low:
            needed_keys.add("Kingswood/Chalice_Lg")
            needed_keys.add("Kingswood/Stone_Pillar_Chalice")
            needed_keys.add("Kingswood/Cover_Pillar")
        elif "pillar connector sm shadow" in low:
            needed_keys.add("Kingswood/Pillar_Connector")
        elif "stone slope" in low:
            needed_keys.add("Kingswood/Stone_Slope_NW")
            needed_keys.add("Kingswood/Stone_Slope_NE")
        elif "railing straight" in low:
            needed_keys.add("Kingswood/Railing_SE")
        elif "stone pillar lg" in low:
            needed_keys.add("Kingswood/Stone_Pillar_Lg")
            if "arch" in low:
                needed_keys.add("Kingswood/Arch_Broken_C")
        elif "arch lg full" in low:
            needed_keys.add("Kingswood/Arch_Lg_Full")
            needed_keys.add("Kingswood/Arch_Wall_Infill")
        elif "arch lg broken b" in low:
            needed_keys.add("Kingswood/Arch_Broken_B")
        elif "arch lg broken c" in low:
            needed_keys.add("Kingswood/Arch_Broken_C")
        elif "bush" in low:
            needed_keys.add("Kingswood/Bush")
    if ext.get("static_props"):
        has_gawain_chapel = any("gawain_window" in sp["sworn_key"].lower() or "gawain - window" in sp.get("path", "").lower() for sp in ext["static_props"])
        if has_gawain_chapel:
            needed_keys.add("Kingswood/Arch_Wall_Infill")
    for p in ext.get("static_props", []):
        low = p["sworn_key"].lower()
        pl_low = p.get("path", "").lower()
        if "shop_sunstone" in low or "shop - sun stone" in pl_low:
            needed_keys.add("Kingswood/Shop_SunStone")
        elif "corner_knight_shrine" in low or "manor - armor display" in pl_low:
            needed_keys.add("Kingswood/Corner_Knight_Shrine")
        elif low == "kingswood/arch" or "kingswood - arch (prop)" in pl_low:
            needed_keys.add("Kingswood/Wall_Arch_NE")
            needed_keys.add("Kingswood/Wall_Arch_NW")
        elif low == "kingswood/grass":
            needed_keys.add("Kingswood/Grass")
        elif low == "kingswood/chalice":
            needed_keys.add("Kingswood/Stone_Pillar_Chalice")
            needed_keys.add("Kingswood/Chalice_Lg")
        elif "sunstone" in low or "sunstone" in pl_low:
            needed_keys.add("Kingswood/Gawain_Sunstone")
        elif "rose_wall" in low or "rose wall" in pl_low:
            needed_keys.add("Kingswood/Rose_Wall_NW")
            needed_keys.add("Kingswood/Rose_Wall_NE")
        elif "rose_ivy" in low or "rose ivy" in pl_low:
            needed_keys.add("Kingswood/Rose_Ivy")
        elif "questing_beast_egg" in low or "questing beast egg" in pl_low:
            needed_keys.add("Kingswood/QB_Egg")
        elif "round_cage" in low or "round cage" in pl_low:
            needed_keys.add("Kingswood/Round_Cage")
        elif "square_cage_wide" in low or "square cage - wide" in pl_low:
            needed_keys.add("Kingswood/Square_Cage_Wide")
        elif "square_cage" in low or "square cage" in pl_low:
            needed_keys.add("Kingswood/Square_Cage")
        elif "stalagmite" in low or "stalagmite" in pl_low:
            needed_keys.add("Kingswood/Stalagmite")
        elif "bear_skull" in low or "bear skull" in pl_low:
            needed_keys.add("Kingswood/Bear_Skull")
        elif "moose_skull" in low or "moose skull" in pl_low:
            needed_keys.add("Kingswood/Moose_Skull")
        elif "rib_cage" in low or "rib cage" in pl_low:
            needed_keys.add("Kingswood/Rib_Cage")
        elif "big_rib" in low or "big rib" in pl_low:
            needed_keys.add("Kingswood/Big_Rib")
        elif "briar_root" in low or "briar root" in pl_low:
            needed_keys.add("Kingswood/Briar_Root_Coil")
        elif "shop_archwork" in low or "shop - archwork" in pl_low:
            needed_keys.add("Kingswood/Shop_Archwork_NW")
            needed_keys.add("Kingswood/Shop_Archwork_NE")
        elif "shop_brazier" in low or "shop brazier" in pl_low:
            needed_keys.add("Kingswood/Shop_Brazier")
        elif "shop_railing" in low or "shop - railing" in pl_low:
            needed_keys.add("Kingswood/Shop_Railing_NW")
            needed_keys.add("Kingswood/Shop_Railing_NE")
        elif "shop_tower_arch" in low or "shop - tower arch" in pl_low:
            needed_keys.add("Kingswood/Shop_Tower_Arch")
        elif "shop_pillar" in low or "shop - pillar" in pl_low:
            needed_keys.add("Kingswood/Shop_Pillar")
        elif "shop_barrel" in low or "shop - barrel" in pl_low:
            needed_keys.add("Kingswood/Shop_Barrel")
        elif "shop_basalt" in low or "shop - basalt" in pl_low:
            needed_keys.add("Kingswood/Shop_Basalt")
        elif "gargoyle" in low or "gargoyle" in pl_low:
            needed_keys.add("Kingswood/Shop_Gargoyle")
        elif "gawain_pillar" in low or "gawain - pillar" in pl_low:
            needed_keys.add("Kingswood/Gawain_Pillar")
        elif "gawain_railing" in low or "gawain - railing" in pl_low:
            needed_keys.add("Kingswood/Gawain_Railing_NW")
            needed_keys.add("Kingswood/Gawain_Railing_NE")
        elif "gawain_window" in low or "gawain - window" in pl_low:
            needed_keys.add("Kingswood/Gawain_Window_NW")
            needed_keys.add("Kingswood/Gawain_Window_NE")
        elif "castle_builder_arch" in low or "castle builder - arch" in pl_low:
            needed_keys.add("Kingswood/Gawain_CastleArch")
        elif "pillar" in low and "connector" not in low:
            needed_keys.add("Kingswood/Pillar_Variant_A")
        elif "ruins_arch" in low:
            needed_keys.add("Kingswood/Ruins_Arch_Gawain")
        elif "arch_lg_full" in low:
            needed_keys.add("Kingswood/Arch_Lg_Full")
        elif low.endswith("/bell") or "/bell_" in low:
            needed_keys.add("Kingswood/Bell")
        elif low.endswith("/wall") or "/wall_" in low:
            needed_keys.add("Kingswood/Wall_Full")
        elif "tree_top_alpha" in low:
            needed_keys.add("Kingswood/Tree_Canopy_FG")
        elif "pine" in low or "willow" in low or low.endswith("/tree"):
            needed_keys.add("Kingswood/Pine_Tree")
        elif "bush" in low or "ivy" in low:
            needed_keys.add("Kingswood/Bush")
        elif "banner" in low:
            needed_keys.add("Kingswood/Banner")

    # Purge obsolete/clutter Kingswood keys so only authentic SWORN props remain in registry & SJSON
    for obsolete in (
        "Kingswood/Boulder", "Kingswood/Basalt", "Kingswood/Briar_Root",
        "Kingswood/Wall", "Kingswood/Statue_Head", "Kingswood/Dead_Tree",
        "Kingswood/Portcullis", "Kingswood/Willow",
        "Kingswood/Tree", "Kingswood/Arch_Lg_Broken_D",
    ):
        if obsolete in objs_reg and objs_reg[obsolete].get("managed_by_map_skill"):
            objs_reg.pop(obsolete, None)

    sprite_out_dir.mkdir(parents=True, exist_ok=True)
    bundle_cache: dict[str, Any] = {}

    def load_b(bname: str):
        if bname not in bundle_cache:
            bp = aa / bname
            bundle_cache[bname] = UnityPy.load(str(bp)) if bp.exists() else None
        return bundle_cache[bname]

    reused = []
    created = []
    for key in sorted(needed_keys):
        spec = KINGSWOOD_OBJECT_RECIPES.get(key)
        if not spec:
            continue
        was_registered = key in objs_reg
        obs_name = spec["hades2_obstacle_name"]
        anim_name = spec["hades2_animation_name"]
        spr_size = spec["sprite_size"]

        # Always ensure sprite files exist in staging dir for packing into this map's .pkg
        m_env = load_b(spec["mesh_bundle"])
        t_env = load_b(spec["tex_bundle"])
        mesh_name, mesh_obj = (None, None)
        if spec.get("texture_card"):
            mesh_name = "TextureCard"
        elif spec.get("mesh_pid") and m_env is not None:
            for o in m_env.objects:
                if o.path_id == spec["mesh_pid"]:
                    mesh_obj = o
                    mesh_name = o.read().m_Name
                    break
        if mesh_obj is None and not spec.get("texture_card"):
            if spec.get("mesh_exact"):
                mesh_name, mesh_obj = _find_exact_asset(m_env, "Mesh", spec["mesh_exact"], spec.get("mesh_verts")) if m_env else (None, None)
            else:
                mesh_name, mesh_obj = _find_best_asset(m_env, "Mesh", spec.get("mesh_patterns", [])) if m_env else (None, None)
        if spec.get("tex_exact"):
            tex_name, tex_obj = _find_exact_asset(t_env, "Texture2D", spec["tex_exact"]) if t_env else (None, None)
        else:
            tex_name, tex_obj = _find_best_asset(t_env, "Texture2D", spec.get("tex_patterns", []), prefer_albedo=True) if t_env else (None, None)
        tex_img = tex_obj.read().image if tex_obj is not None else None
        tint = tuple(spec.get("tint", [0.95, 1.02, 1.04]))

        if spec["category"] == "exit_door":
            # Authentic SWORN carved exit doorway (Door + Border/Frame + optional Emissive)
            door_yaw = float(spec.get("yaw_deg", -45.0))
            door_pitch = float(spec.get("pitch_deg", 30.0))
            em_img = None
            if spec.get("emissive_tex_exact") and t_env is not None:
                _, em_obj = _find_exact_asset(t_env, "Texture2D", spec["emissive_tex_exact"])
                if em_obj is not None:
                    em_img = em_obj.read().image
            bm_obj = None
            if spec.get("border_mesh_exact") and m_env is not None:
                _, bm_obj = _find_exact_asset(m_env, "Mesh", spec["border_mesh_exact"], spec.get("border_mesh_verts"))

            def _bake_em(albedo, em, strength):
                if albedo is None or em is None or strength <= 0:
                    return albedo
                a = np.array(albedo.convert("RGBA"), dtype=np.float32)
                e = np.array(em.convert("RGBA").resize(albedo.size, Image.BILINEAR), dtype=np.float32)
                a[:, :, :3] = np.clip(a[:, :, :3] + e[:, :, :3] * strength, 0, 255)
                return Image.fromarray(a.astype(np.uint8), mode="RGBA")

            def _compose_exit(em_strength, d_tint, glow_col):
                if bm_obj is not None and spec.get("mesh_exact") == "MESH_Camelot_Door1":
                    return render_multi_mesh_isometric_sprite(
                        [
                            (mesh_obj, _bake_em(tex_img, em_img, em_strength), (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)),
                            (bm_obj, tex_img, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)),
                        ],
                        out_size=spr_size,
                        yaw_deg=door_yaw,
                        pitch_deg=door_pitch,
                        tint_rgb=d_tint,
                        gamma=0.50,
                        emissive_glow=glow_col,
                    )
                d_im = render_isometric_sprite(
                    mesh_obj,
                    _bake_em(tex_img, em_img, em_strength),
                    out_size=spr_size,
                    yaw_deg=door_yaw,
                    pitch_deg=door_pitch,
                    tint_rgb=d_tint,
                    gamma=0.50,
                    emissive_glow=glow_col,
                )
                if bm_obj is not None:
                    border_im = render_isometric_sprite(bm_obj, tex_img, out_size=spr_size, yaw_deg=door_yaw, pitch_deg=door_pitch, tint_rgb=(0.88, 0.96, 0.96), gamma=0.50)
                    canvas = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                    canvas.alpha_composite(d_im)
                    canvas.alpha_composite(border_im)
                    return canvas
                return d_im

            im_locked = _compose_exit(0.0, (0.82, 0.90, 0.92), None)
            im_unlocked = _compose_exit(1.35, (0.94, 1.06, 1.02), (55, 235, 185, 195))
            im_locked.save(sprite_out_dir / f"{obs_name}_Locked.png")
            im_unlocked.save(sprite_out_dir / f"{obs_name}_Unlocked.png")

            # Authentic 8-frame SWORN Door Open animation (inner stone door slab drops into threshold
            # revealing starry glowing blue-teal open archway inside stationary outer stone frame!)
            open_dir = sprite_out_dir / f"{obs_name}_Open"
            open_dir.mkdir(parents=True, exist_ok=True)
            both_ref = [
                (mesh_obj, tex_img, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)),
            ]
            if bm_obj is not None:
                both_ref.append((bm_obj, tex_img, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)))
            slab_em_tex = _bake_em(tex_img, em_img, 1.85)
            slab_im = render_multi_mesh_isometric_sprite(
                [(mesh_obj, slab_em_tex, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0))],
                out_size=spr_size, yaw_deg=door_yaw, pitch_deg=door_pitch,
                tint_rgb=(1.02, 1.15, 1.12), ground_shadow=False, outline_px=2, min_shade=0.62,
                ref_parts=both_ref,
            )
            if bm_obj is not None:
                frame_im = render_multi_mesh_isometric_sprite(
                    [(bm_obj, tex_img, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0))],
                    out_size=spr_size, yaw_deg=door_yaw, pitch_deg=door_pitch,
                    tint_rgb=(0.88, 0.96, 0.96), ground_shadow=True, outline_px=2, min_shade=0.58,
                    ref_parts=both_ref,
                )
            else:
                frame_im = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))

            # Build dark starry glowing blue-teal portal opening strictly masked to inner door silhouette
            slab_arr = np.array(slab_im, dtype=np.uint8)
            void_mask = (slab_arr[:, :, 3] > 28)
            yy_v, xx_v = np.mgrid[0:spr_size, 0:spr_size].astype(np.float32)
            # Subtle mystical starry deep-teal void gradient
            void_arr = np.zeros((spr_size, spr_size, 4), dtype=np.uint8)
            if void_mask.any():
                ys_m, xs_m = np.where(void_mask)
                cy_m, cx_m = float(ys_m.mean()), float(xs_m.mean())
                ry_m = max(12.0, float(ys_m.max() - ys_m.min()) * 0.5)
                rx_m = max(12.0, float(xs_m.max() - xs_m.min()) * 0.5)
                dist_c = np.sqrt(((xx_v - cx_m) / rx_m) ** 2 + ((yy_v - cy_m) / ry_m) ** 2)
                glow_v = np.clip(1.0 - dist_c * 0.72, 0.0, 1.0)
                # Subtle deterministic star sparkles inside open doorway
                star_h = np.sin(xx_v * 12.9898 + yy_v * 78.233) * 43758.5453
                stars = ((star_h - np.floor(star_h)) > 0.992).astype(np.float32) * glow_v * 195.0
                void_arr[:, :, 0] = np.clip(8.0 + glow_v * 32.0 + stars * 0.75, 0, 255).astype(np.uint8)
                void_arr[:, :, 1] = np.clip(24.0 + glow_v * 95.0 + stars, 0, 255).astype(np.uint8)
                void_arr[:, :, 2] = np.clip(48.0 + glow_v * 135.0 + stars, 0, 255).astype(np.uint8)
                void_arr[:, :, 3] = np.where(void_mask, 232, 0).astype(np.uint8)
            void_im = Image.fromarray(void_arr, mode="RGBA")

            for fi in range(1, 9):
                t = (fi - 1) / 7.0  # 0.0 -> 1.0
                frame_canvas = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                frame_canvas.alpha_composite(void_im)
                # Drop & dissolve inner stone slab smoothly over frames 1..6 (frames 7-8 are completely open!)
                if fi <= 6:
                    drop_t = (fi - 1) / 5.0
                    dy_px = int(round((drop_t ** 1.35) * (spr_size * 0.36)))
                    fade_a = max(0.0, 1.0 - max(0.0, (drop_t - 0.35) / 0.65))
                    shifted = np.zeros_like(slab_arr)
                    if dy_px == 0:
                        shifted[:, :, :] = slab_arr
                    elif dy_px < spr_size:
                        shifted[dy_px:, :, :] = slab_arr[:spr_size - dy_px, :, :]
                    # Clip dropped slab to doorway arch opening so it sinks cleanly into the floor threshold!
                    shifted[:, :, 3] = np.where(void_mask, np.clip(shifted[:, :, 3].astype(np.float32) * fade_a, 0, 255), 0).astype(np.uint8)
                    frame_canvas.alpha_composite(Image.fromarray(shifted, mode="RGBA"))
                # Stationary stone doorway arch frame always sits crisply in front
                frame_canvas.alpha_composite(frame_im)
                # Brief SWORN cyan-violet energy burst on frames 1..3 as lock shatters
                if fi <= 3 and void_mask.any():
                    burst_a = int(175 * (1.0 - (fi - 1) / 3.0))
                    burst = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                    bd = ImageDraw.Draw(burst)
                    r_b = int(spr_size * (0.14 + 0.06 * fi))
                    bd.ellipse([int(cx_m) - r_b, int(cy_m) - r_b, int(cx_m) + r_b, int(cy_m) + r_b], fill=(125, 110, 255, burst_a))
                    burst = burst.filter(ImageFilter.GaussianBlur(radius=spr_size * 0.04))
                    frame_canvas = Image.alpha_composite(frame_canvas, burst)
                frame_canvas.save(open_dir / f"{obs_name}_Open{fi:04d}.png")
        elif spec["category"] == "trap":
            # Authentic SWORN 3x3 Floor Spike Trap (Frame + Pressure Plate + 9 Retractable Steel Spikes laid flat on XZ!)
            x_rot = float(spec.get("x_rot_deg", -90.0))
            t_yaw = float(spec.get("yaw_deg", 45.0))
            t_pitch = float(spec.get("pitch_deg", 30.0))
            _, trig_m = _find_exact_asset(m_env, "Mesh", spec["trigger_mesh_exact"], spec.get("trigger_mesh_verts")) if m_env else (None, None)
            _, spk_m = _find_exact_asset(m_env, "Mesh", spec["spike_mesh_exact"], spec.get("spike_mesh_verts")) if m_env else (None, None)
            em_img = None
            if spec.get("emissive_tex_exact") and t_env is not None:
                _, em_o = _find_exact_asset(t_env, "Texture2D", spec["emissive_tex_exact"])
                if em_o is not None:
                    em_img = em_o.read().image

            # Lock ALL 4 SpikeTrap states to the stone plate centroid at EXACT canvas center (OffsetY = 0!)
            # so Idle/PreFire/Pressed and Fired (spikes-only DetonateFx on Standing) align with 0.00px drift!
            plate_parts = [
                (mesh_obj, tex_img, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)),
                (trig_m, tex_img, (0.0, 0.04, 0.0), (0.96, 1.0, 0.96)),
            ]
            fired_parts = [
                (mesh_obj, tex_img, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)),
                (trig_m, tex_img, (0.0, -0.04, 0.0), (0.96, 1.0, 0.96)),
                (spk_m, tex_img, (0.0, 0.44, 0.0), (0.88, 0.78, 0.88)),
            ]
            spikes_only_parts = [
                (spk_m, tex_img, (0.0, 0.44, 0.0), (0.88, 0.78, 0.88)),
            ]

            # 1. Idle (recessed mossy stone pressure plate centered at exact canvas midpoint)
            im_idle = render_multi_mesh_isometric_sprite(
                plate_parts,
                out_size=spr_size, yaw_deg=t_yaw, pitch_deg=t_pitch, x_rot_deg=x_rot,
                tint_rgb=tint, ground_shadow=False, outline_px=1, min_shade=0.72,
                ref_parts=fired_parts, center_on_plate_y=True, plate_ref_parts=plate_parts,
            )
            # 2. PreFire (glowing orange-red pressure plate warning telegraph!)
            pre_tex = tex_img
            if tex_img is not None and em_img is not None:
                a = np.array(tex_img.convert("RGBA"), dtype=np.float32)
                e = np.array(em_img.convert("RGBA").resize(tex_img.size, Image.BILINEAR), dtype=np.float32)
                a[:, :, 0] = np.clip(a[:, :, 0] + e[:, :, 0] * 1.4 + 42.0, 0, 255)
                a[:, :, 1] = np.clip(a[:, :, 1] + e[:, :, 1] * 0.6, 0, 255)
                a[:, :, 2] = np.clip(a[:, :, 2] * 0.72, 0, 255)
                pre_tex = Image.fromarray(a.astype(np.uint8), mode="RGBA")
            im_prefire = render_multi_mesh_isometric_sprite(
                [
                    (mesh_obj, pre_tex, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)),
                    (trig_m, pre_tex, (0.0, 0.02, 0.0), (0.96, 1.0, 0.96)),
                ],
                out_size=spr_size, yaw_deg=t_yaw, pitch_deg=t_pitch, x_rot_deg=x_rot,
                tint_rgb=(1.28, 0.85, 0.65), ground_shadow=False, outline_px=1, min_shade=0.78,
                emissive_glow=(255, 115, 45, 145),
                ref_parts=fired_parts, center_on_plate_y=True, plate_ref_parts=plate_parts,
            )
            # 3. Fired (ONLY the 9 razor steel spikes bursting straight UP from the exact 9 holes!)
            im_fired = render_multi_mesh_isometric_sprite(
                spikes_only_parts,
                out_size=spr_size, yaw_deg=t_yaw, pitch_deg=t_pitch, x_rot_deg=x_rot,
                tint_rgb=(1.12, 1.10, 1.08), ground_shadow=False, outline_px=1, min_shade=0.76,
                ref_parts=fired_parts, center_on_plate_y=True, plate_ref_parts=plate_parts,
            )
            # 4. Pressed (retracted darkened stone plate during cooldown)
            im_pressed = render_multi_mesh_isometric_sprite(
                [
                    (mesh_obj, tex_img, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)),
                    (trig_m, tex_img, (0.0, -0.05, 0.0), (0.96, 1.0, 0.96)),
                ],
                out_size=spr_size, yaw_deg=t_yaw, pitch_deg=t_pitch, x_rot_deg=x_rot,
                tint_rgb=(0.68, 0.74, 0.72), ground_shadow=False, outline_px=1, min_shade=0.62,
                ref_parts=fired_parts, center_on_plate_y=True, plate_ref_parts=plate_parts,
            )
            im_idle.save(sprite_out_dir / f"{obs_name}_Idle.png")
            im_prefire.save(sprite_out_dir / f"{obs_name}_PreFire.png")
            im_fired.save(sprite_out_dir / f"{obs_name}_Fired.png")
            im_pressed.save(sprite_out_dir / f"{obs_name}_Pressed.png")
        elif spec["category"] == "explosive_barrel":
            # Authentic SWORN Kingswood Explosive Barrel (6 combined sub-meshes: Barrel + MidBand + MidSpikes + Cap + TopSpikes + Gem)
            t_yaw = float(spec.get("yaw_deg", 45.0))
            t_pitch = float(spec.get("pitch_deg", 30.0))
            em_img = None
            if spec.get("emissive_tex_exact") and t_env is not None:
                _, em_o = _find_exact_asset(t_env, "Texture2D", spec["emissive_tex_exact"])
                if em_o is not None:
                    em_img = em_o.read().image

            idle_tex = tex_img
            lit_tex = tex_img
            if tex_img is not None and em_img is not None:
                a0 = np.array(tex_img.convert("RGBA"), dtype=np.float32)
                e0 = np.array(em_img.convert("RGBA").resize(tex_img.size, Image.BILINEAR), dtype=np.float32)
                # Idle: warm ember glow on barrel crystal/runes
                ai = a0.copy()
                ai[:, :, 0] = np.clip(ai[:, :, 0] + e0[:, :, 0] * 0.95, 0, 255)
                ai[:, :, 1] = np.clip(ai[:, :, 1] + e0[:, :, 1] * 0.45, 0, 255)
                ai[:, :, 2] = np.clip(ai[:, :, 2] + e0[:, :, 2] * 0.25, 0, 255)
                idle_tex = Image.fromarray(ai.astype(np.uint8), mode="RGBA")
                # Lit: intense blazing crimson-orange primed barrel telegraph!
                al = a0.copy()
                al[:, :, 0] = np.clip(al[:, :, 0] * 1.25 + e0[:, :, 0] * 1.85 + 55.0, 0, 255)
                al[:, :, 1] = np.clip(al[:, :, 1] * 0.95 + e0[:, :, 1] * 0.90 + 18.0, 0, 255)
                al[:, :, 2] = np.clip(al[:, :, 2] * 0.65, 0, 255)
                lit_tex = Image.fromarray(al.astype(np.uint8), mode="RGBA")

            barrel_meshes = [mesh_obj]
            for pm_name, pm_vc in spec.get("extra_parts", []):
                if m_env is not None:
                    _, pm_obj = _find_exact_asset(m_env, "Mesh", pm_name, pm_vc)
                    if pm_obj is not None:
                        barrel_meshes.append(pm_obj)

            idle_parts = [(m, idle_tex, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)) for m in barrel_meshes if m is not None]
            lit_parts = [(m, lit_tex, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)) for m in barrel_meshes if m is not None]

            im_idle = render_multi_mesh_isometric_sprite(
                idle_parts,
                out_size=spr_size, yaw_deg=t_yaw, pitch_deg=t_pitch,
                tint_rgb=tint, ground_shadow=True, outline_px=2, min_shade=0.66,
                ref_parts=idle_parts,
            )
            im_lit = render_multi_mesh_isometric_sprite(
                lit_parts,
                out_size=spr_size, yaw_deg=t_yaw, pitch_deg=t_pitch,
                tint_rgb=(1.32, 0.92, 0.68), ground_shadow=True, outline_px=2, min_shade=0.78,
                emissive_glow=(255, 110, 35, 165),
                ref_parts=idle_parts,
            )
            im_idle.save(sprite_out_dir / f"{obs_name}_Idle.png")
            im_lit.save(sprite_out_dir / f"{obs_name}_Lit.png")
        elif spec["category"] == "arrow_trap":
            # Authentic SWORN 3x3 Arrow Floor Pad (Frame + Arrow Trigger Plate) + Projectile Arrow Sprite
            x_rot = float(spec.get("x_rot_deg", -90.0))
            t_yaw = float(spec.get("yaw_deg", 45.0))
            t_pitch = float(spec.get("pitch_deg", 30.0))
            _, trig_m = _find_exact_asset(m_env, "Mesh", spec["trigger_mesh_exact"], spec.get("trigger_mesh_verts")) if m_env else (None, None)
            em_img = None
            if spec.get("emissive_tex_exact") and t_env is not None:
                _, em_o = _find_exact_asset(t_env, "Texture2D", spec["emissive_tex_exact"])
                if em_o is not None:
                    em_img = em_o.read().image

            plate_parts = [
                (mesh_obj, tex_img, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)),
                (trig_m, tex_img, (0.0, 0.04, 0.0), (0.96, 1.0, 0.96)),
            ]
            im_idle = render_multi_mesh_isometric_sprite(
                plate_parts,
                out_size=spr_size, yaw_deg=t_yaw, pitch_deg=t_pitch, x_rot_deg=x_rot,
                tint_rgb=tint, ground_shadow=False, outline_px=1, min_shade=0.72,
                ref_parts=plate_parts, center_on_plate_y=True, plate_ref_parts=plate_parts,
            )
            pre_tex = tex_img
            if tex_img is not None and em_img is not None:
                a = np.array(tex_img.convert("RGBA"), dtype=np.float32)
                e = np.array(em_img.convert("RGBA").resize(tex_img.size, Image.BILINEAR), dtype=np.float32)
                a[:, :, 0] = np.clip(a[:, :, 0] + e[:, :, 0] * 1.45 + 48.0, 0, 255)
                a[:, :, 1] = np.clip(a[:, :, 1] + e[:, :, 1] * 0.75 + 14.0, 0, 255)
                a[:, :, 2] = np.clip(a[:, :, 2] * 0.72, 0, 255)
                pre_tex = Image.fromarray(a.astype(np.uint8), mode="RGBA")
            im_prefire = render_multi_mesh_isometric_sprite(
                [
                    (mesh_obj, pre_tex, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)),
                    (trig_m, pre_tex, (0.0, 0.02, 0.0), (0.96, 1.0, 0.96)),
                ],
                out_size=spr_size, yaw_deg=t_yaw, pitch_deg=t_pitch, x_rot_deg=x_rot,
                tint_rgb=(1.28, 0.90, 0.62), ground_shadow=False, outline_px=1, min_shade=0.78,
                emissive_glow=(255, 130, 45, 150),
                ref_parts=plate_parts, center_on_plate_y=True, plate_ref_parts=plate_parts,
            )
            im_pressed = render_multi_mesh_isometric_sprite(
                [
                    (mesh_obj, tex_img, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)),
                    (trig_m, tex_img, (0.0, -0.05, 0.0), (0.96, 1.0, 0.96)),
                ],
                out_size=spr_size, yaw_deg=t_yaw, pitch_deg=t_pitch, x_rot_deg=x_rot,
                tint_rgb=(0.68, 0.74, 0.72), ground_shadow=False, outline_px=1, min_shade=0.62,
                ref_parts=plate_parts, center_on_plate_y=True, plate_ref_parts=plate_parts,
            )
            # Flying Arrow Projectile Sprite (pointing +X right for Hades II AngleFromOwner="Take")
            _, arr_m = _find_exact_asset(m_env, "Mesh", spec["arrow_mesh_exact"], spec.get("arrow_mesh_verts")) if m_env else (None, None)
            _, head_m = _find_exact_asset(m_env, "Mesh", spec["arrow_head_mesh_exact"], spec.get("arrow_head_mesh_verts")) if m_env else (None, None)
            arr_tex = tex_img
            if spec.get("arrow_tex_exact") and t_env is not None:
                _, at_o = _find_exact_asset(t_env, "Texture2D", spec["arrow_tex_exact"])
                if at_o is not None:
                    arr_tex = at_o.read().image
            arr_parts = [p for p in [
                (arr_m, arr_tex, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)) if arr_m is not None else None,
                (head_m, arr_tex, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)) if head_m is not None else None,
            ] if p is not None]
            if arr_parts:
                im_arrow_raw = render_multi_mesh_isometric_sprite(
                    arr_parts,
                    out_size=128, yaw_deg=90.0, pitch_deg=10.0,
                    tint_rgb=(1.55, 0.32, 0.45), ground_shadow=False, outline_px=1, min_shade=0.88,
                    emissive_glow=None,
                    ref_parts=arr_parts, center_on_plate_y=True, plate_ref_parts=arr_parts,
                )
                # Vivid glowing crimson SWORN energy bolt matching SWORN_Arrow_trap.mp4
                arr_canvas = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
                gd = ImageDraw.Draw(arr_canvas)
                gd.ellipse([10, 50, 120, 78], fill=(235, 18, 52, 145))
                gd.ellipse([24, 56, 118, 72], fill=(255, 70, 105, 215))
                arr_canvas = arr_canvas.filter(ImageFilter.GaussianBlur(radius=5.0))
                arr_canvas.alpha_composite(im_arrow_raw)
                # Hot bright pink-white leading spear tip
                tip_gl = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
                td = ImageDraw.Draw(tip_gl)
                td.polygon([(78, 58), (118, 64), (78, 70)], fill=(255, 215, 225, 230))
                tip_gl = tip_gl.filter(ImageFilter.GaussianBlur(radius=1.8))
                im_arrow = Image.alpha_composite(arr_canvas, tip_gl)
            else:
                im_arrow = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
            im_idle.save(sprite_out_dir / f"{obs_name}_Idle.png")
            im_prefire.save(sprite_out_dir / f"{obs_name}_PreFire.png")
            im_pressed.save(sprite_out_dir / f"{obs_name}_Pressed.png")
            im_arrow.save(sprite_out_dir / f"{obs_name}_Arrow.png")
        elif spec["category"] == "arrow_shooter":
            # Authentic SWORN Skull-Face Stone Arrow Shooter Block (Cube.019) in all 4 isometric facings
            # with Idle (mossy carved stone skull) and PreFire (glowing crimson skull eyes & muzzle!)
            x_rot = float(spec.get("x_rot_deg", 90.0))
            s_pitch = float(spec.get("pitch_deg", 30.0))
            em_img = None
            if spec.get("emissive_tex_exact") and t_env is not None:
                _, em_o = _find_exact_asset(t_env, "Texture2D", spec["emissive_tex_exact"])
                if em_o is not None:
                    em_img = em_o.read().image
            pre_tex = tex_img
            if tex_img is not None and em_img is not None:
                a = np.array(tex_img.convert("RGBA"), dtype=np.float32)
                e = np.array(em_img.convert("RGBA").resize(tex_img.size, Image.BILINEAR), dtype=np.float32)
                e_lum = np.max(e[:, :, :3], axis=2)
                m = np.clip((e_lum - 16.0) / 140.0, 0.0, 1.0)
                a[:, :, 0] = np.clip(a[:, :, 0] * (1.0 - 0.65 * m) + 255.0 * m, 0, 255)
                a[:, :, 1] = np.clip(a[:, :, 1] * (1.0 - 0.85 * m) + 28.0 * m, 0, 255)
                a[:, :, 2] = np.clip(a[:, :, 2] * (1.0 - 0.72 * m) + 62.0 * m, 0, 255)
                pre_tex = Image.fromarray(a.astype(np.uint8), mode="RGBA")

            for d_tag, d_yaw in [("SE", 45.0), ("NW", -135.0), ("SW", -45.0), ("NE", 135.0)]:
                im_s_idle = render_multi_mesh_isometric_sprite(
                    [(mesh_obj, tex_img, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0))],
                    out_size=spr_size, yaw_deg=d_yaw, pitch_deg=s_pitch, x_rot_deg=x_rot,
                    tint_rgb=tint, ground_shadow=True, outline_px=2, min_shade=0.60,
                )
                im_s_pre = render_multi_mesh_isometric_sprite(
                    [(mesh_obj, pre_tex, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0))],
                    out_size=spr_size, yaw_deg=d_yaw, pitch_deg=s_pitch, x_rot_deg=x_rot,
                    tint_rgb=tint, ground_shadow=True, outline_px=2, min_shade=0.62,
                )
                # Targeted neon crimson eye/alcove glow (SE/SW) + carved top-arrow crimson telegraph on all facings
                gl = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                gd = ImageDraw.Draw(gl)
                # Top arrow glyph crimson glow
                tx_g, ty_g = int(spr_size * 0.50), int(spr_size * 0.22)
                rt_x, rt_y = int(spr_size * 0.10), int(spr_size * 0.055)
                gd.ellipse([tx_g - rt_x, ty_g - rt_y, tx_g + rt_x, ty_g + rt_y], fill=(255, 22, 58, 135))
                if d_tag in ("SE", "SW"):
                    gx = int(spr_size * (0.56 if d_tag == "SE" else 0.44))
                    gy = int(spr_size * 0.44)
                    r_g = int(spr_size * 0.105)
                    gd.ellipse([gx - r_g, gy - r_g, gx + r_g, gy + r_g], fill=(255, 18, 55, 185))
                    r_c = int(spr_size * 0.045)
                    gd.ellipse([gx - r_c, gy - r_c, gx + r_c, gy + r_c], fill=(255, 175, 190, 215))
                gl = gl.filter(ImageFilter.GaussianBlur(radius=spr_size * 0.024))
                im_s_pre = Image.alpha_composite(im_s_pre, gl)
                im_s_idle.save(sprite_out_dir / f"{obs_name}_{d_tag}_Idle.png")
                im_s_pre.save(sprite_out_dir / f"{obs_name}_{d_tag}_PreFire.png")
        elif spec["category"] in ("health_fountain", "purge_altar", "rest_prop_custom"):
            def _find_by_pid(env_o, pid_val):
                if env_o is None:
                    return None
                for oo in env_o.objects:
                    if oo.path_id == pid_val:
                        return oo
                return None

            def _render_rot_parts(
                parts_rot,
                out_sz=256,
                yaw_d=45.0,
                pitch_d=30.0,
                tint_c=(1.0, 1.0, 1.0),
                gamma_v=0.56,
                min_sh=0.60,
                g_shadow=True,
                out_px=2,
                clip_y_min=None,
                alpha_cut=False,
                unity_lh_quat=None,
                unity_lh_scale=None,
            ):
                W_r = H_r = out_sz * 2
                pad_r = int(W_r * 0.08)
                loaded_r, all_Vs_r = [], []
                for item in parts_rot:
                    m_o, tx_im, lp, ls = item[0], item[1], item[2], item[3]
                    ry_d = item[4] if len(item) > 4 else 0.0
                    rx_d = item[5] if len(item) > 5 else 0.0
                    rz_d = item[6] if len(item) > 6 else 0.0
                    ptint = item[7] if len(item) > 7 else (1.0, 1.0, 1.0)
                    if m_o is None:
                        continue
                    parsed_r = _read_mesh_tris_uvs(m_o)
                    if parsed_r is None:
                        continue
                    V_r, TV_r, VT_r, TVT_r = parsed_r
                    V_r = V_r.copy()
                    if clip_y_min is not None:
                        tri_y = V_r[TV_r, 1].mean(axis=1)
                        keep_t = tri_y >= clip_y_min
                        TV_r = TV_r[keep_t]
                        TVT_r = TVT_r[keep_t]
                        V_r[:, 1] = np.maximum(V_r[:, 1], clip_y_min)
                    if unity_lh_quat is not None:
                        qx, qy, qz, qw = unity_lh_quat
                        qm = np.array([
                            [1 - 2*(qy*qy + qz*qz), 2*(qx*qy - qz*qw), 2*(qx*qz + qy*qw)],
                            [2*(qx*qy + qz*qw), 1 - 2*(qx*qx + qz*qz), 2*(qy*qz - qx*qw)],
                            [2*(qx*qz - qy*qw), 2*(qy*qz + qx*qw), 1 - 2*(qx*qx + qy*qy)],
                        ], dtype=np.float32)
                        V_r[:, 0] = -V_r[:, 0]
                        if unity_lh_scale is not None:
                            V_r[:, 0] *= unity_lh_scale[0]
                            V_r[:, 1] *= unity_lh_scale[1]
                            V_r[:, 2] *= unity_lh_scale[2]
                        V_r = V_r @ qm.T
                        V_r[:, 0] = -V_r[:, 0]
                    V_r[:, 0] *= ls[0]
                    V_r[:, 1] *= ls[1]
                    V_r[:, 2] *= ls[2]
                    if rx_d:
                        a_r = math.radians(rx_d)
                        ca_r, sa_r = math.cos(a_r), math.sin(a_r)
                        V_r = V_r @ np.array([[1, 0, 0], [0, ca_r, -sa_r], [0, sa_r, ca_r]], dtype=np.float32).T
                    if rz_d:
                        a_r = math.radians(rz_d)
                        ca_r, sa_r = math.cos(a_r), math.sin(a_r)
                        V_r = V_r @ np.array([[ca_r, -sa_r, 0], [sa_r, ca_r, 0], [0, 0, 1]], dtype=np.float32).T
                    if ry_d:
                        a_r = math.radians(ry_d)
                        ca_r, sa_r = math.cos(a_r), math.sin(a_r)
                        V_r = V_r @ np.array([[ca_r, 0, sa_r], [0, 1, 0], [-sa_r, 0, ca_r]], dtype=np.float32).T
                    V_r[:, 0] += lp[0]
                    V_r[:, 1] += lp[1]
                    V_r[:, 2] += lp[2]
                    if len(TV_r) == 0:
                        continue
                    all_Vs_r.append(V_r[np.unique(TV_r)])
                    loaded_r.append((V_r, TV_r, VT_r, TVT_r, tx_im, ptint))
                if not loaded_r:
                    return Image.new("RGBA", (out_sz, out_sz), (0, 0, 0, 0))
                cat_V = np.vstack(all_Vs_r)
                vmin, vmax = cat_V.min(axis=0), cat_V.max(axis=0)
                cx_m, cz_m, y0_m = 0.5*(vmin[0]+vmax[0]), 0.5*(vmin[2]+vmax[2]), vmin[1]
                yr_r, pr_r = math.radians(yaw_d), math.radians(pitch_d)
                Ry_r = np.array([[math.cos(yr_r), 0, math.sin(yr_r)], [0, 1, 0], [-math.sin(yr_r), 0, math.cos(yr_r)]], dtype=np.float32)
                Rx_r = np.array([[1, 0, 0], [0, math.cos(pr_r), -math.sin(pr_r)], [0, math.sin(pr_r), math.cos(pr_r)]], dtype=np.float32)
                proj_p, all_Vp = [], []
                for V_r, TV_r, VT_r, TVT_r, tx_im, ptint in loaded_r:
                    Vc = V_r.copy()
                    Vc[:, 0] -= cx_m
                    Vc[:, 2] -= cz_m
                    Vc[:, 1] -= y0_m
                    Vp = (Vc @ Ry_r.T) @ Rx_r.T
                    all_Vp.append(Vp[np.unique(TV_r)])
                    proj_p.append((Vp, TV_r, VT_r, TVT_r, tx_im, ptint))
                cat_Vp = np.vstack(all_Vp)
                px_min, px_max = cat_Vp[:, 0].min(), cat_Vp[:, 0].max()
                py_min, py_max = cat_Vp[:, 1].min(), cat_Vp[:, 1].max()
                sc_p = (W_r - 2*pad_r) / max(float(px_max - px_min), float(py_max - py_min), 1e-4)
                cx_p = 0.5*(px_min + px_max)
                ld_r = np.array([0.45, 0.80, 0.38], dtype=np.float32)
                ld_r /= np.linalg.norm(ld_r)
                cbuf = np.zeros((H_r, W_r, 4), dtype=np.float32)
                zbuf = np.full((H_r, W_r), -1e9, dtype=np.float32)
                for Vp, TV_r, VT_r, TVT_r, tx_im, ptint in proj_p:
                    sx = (Vp[:, 0] - cx_p)*sc_p + W_r*0.5
                    sy = H_r - pad_r - (Vp[:, 1] - py_min)*sc_p
                    sz = Vp[:, 2]
                    v0, v1, v2 = Vp[TV_r[:, 0]], Vp[TV_r[:, 1]], Vp[TV_r[:, 2]]
                    fn = np.cross(v1 - v0, v2 - v0)
                    fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-7
                    sh = np.clip(min_sh + (1.15 - min_sh)*np.abs(np.dot(fn, ld_r)), min_sh, 1.15)
                    raw_t = np.array(tx_im.convert("RGBA"), dtype=np.float32) if tx_im is not None else np.full((4, 4, 4), 140.0, dtype=np.float32)
                    tr_t = raw_t.copy()
                    tr_t[:, :, :3] = np.clip(((raw_t[:, :, :3]/255.0)**gamma_v)*255.0*1.12, 0, 255)
                    th_t, tw_t = tr_t.shape[:2]
                    for ti in range(len(TV_r)):
                        i0, i1, i2 = TV_r[ti]
                        x0, y0, z0 = sx[i0], sy[i0], sz[i0]
                        x1, y1, z1 = sx[i1], sy[i1], sz[i1]
                        x2, y2, z2 = sx[i2], sy[i2], sz[i2]
                        mnx, mxx = max(0, int(math.floor(min(x0, x1, x2)))), min(W_r - 1, int(math.ceil(max(x0, x1, x2))))
                        mny, mxy = max(0, int(math.floor(min(y0, y1, y2)))), min(H_r - 1, int(math.ceil(max(y0, y1, y2))))
                        if mnx > mxx or mny > mxy:
                            continue
                        dn = (y1 - y2)*(x0 - x2) + (x2 - x1)*(y0 - y2)
                        if abs(dn) < 1e-4:
                            continue
                        idn = 1.0/dn
                        xs_g = np.arange(mnx, mxx + 1, dtype=np.float32)[None, :] + 0.5
                        ys_g = np.arange(mny, mxy + 1, dtype=np.float32)[:, None] + 0.5
                        w0 = ((y1 - y2)*(xs_g - x2) + (x2 - x1)*(ys_g - y2))*idn
                        w1 = ((y2 - y0)*(xs_g - x2) + (x0 - x2)*(ys_g - y2))*idn
                        w2 = 1.0 - w0 - w1
                        ins = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4)
                        if not np.any(ins):
                            continue
                        zi = w0*z0 + w1*z1 + w2*z2
                        sz_sub = zbuf[mny:mxy+1, mnx:mxx+1]
                        mk = ins & (zi > sz_sub)
                        if not np.any(mk):
                            continue
                        j0, j1, j2 = TVT_r[ti]
                        u = w0*VT_r[j0, 0] + w1*VT_r[j1, 0] + w2*VT_r[j2, 0]
                        v = w0*VT_r[j0, 1] + w1*VT_r[j1, 1] + w2*VT_r[j2, 1]
                        tx_i = (np.floor((u % 1.0)*(tw_t - 1))).astype(np.int32)
                        ty_i = (np.floor(((1.0 - (v % 1.0)))*(th_t - 1))).astype(np.int32)
                        px_c = tr_t[ty_i[mk], tx_i[mk]].copy()
                        if alpha_cut:
                            a_ok = px_c[:, 3] >= 128.0
                            if not np.any(a_ok):
                                continue
                            mk_idx = np.where(mk)
                            mk_f = np.zeros_like(mk)
                            mk_f[mk_idx[0][a_ok], mk_idx[1][a_ok]] = True
                            mk = mk_f
                            px_c = px_c[a_ok]
                        sz_sub[mk] = zi[mk]
                        px_c[:, 0] = np.clip(px_c[:, 0]*sh[ti]*tint_c[0]*ptint[0], 0, 255)
                        px_c[:, 1] = np.clip(px_c[:, 1]*sh[ti]*tint_c[1]*ptint[1], 0, 255)
                        px_c[:, 2] = np.clip(px_c[:, 2]*sh[ti]*tint_c[2]*ptint[2], 0, 255)
                        px_c[:, 3] = 255.0
                        cbuf[mny:mxy+1, mnx:mxx+1][mk] = px_c
                im_r = Image.fromarray(cbuf.astype(np.uint8), mode="RGBA").resize((out_sz, out_sz), Image.LANCZOS)
                if out_px > 0:
                    a_ch = im_r.split()[3]
                    dil = a_ch.filter(ImageFilter.MaxFilter(out_px*2 + 1))
                    out_im = Image.new("RGBA", (out_sz, out_sz), (8, 12, 10, 255))
                    out_im.putalpha(dil)
                    im_r = Image.alpha_composite(out_im, im_r)
                if g_shadow:
                    arr_s = np.array(im_r)
                    ys_nz, xs_nz = np.where(arr_s[:, :, 3] > 128)
                    if len(ys_nz):
                        yb = int(ys_nz.max())
                        nb = xs_nz[ys_nz >= yb - max(6, int((yb - ys_nz.min())*0.14))]
                        if len(nb):
                            cxs = int(0.5*(nb.min() + nb.max()))
                            rxs = max(14, int((nb.max() - nb.min())*0.56))
                            rys = max(7, int(rxs*0.42))
                            sh_im = Image.new("RGBA", (out_sz, out_sz), (0, 0, 0, 0))
                            ImageDraw.Draw(sh_im).ellipse([cxs - rxs, yb - rys, cxs + rxs, min(out_sz - 1, yb + rys)], fill=(6, 10, 12, 140))
                            sh_im = sh_im.filter(ImageFilter.GaussianBlur(radius=4.5))
                            im_r = Image.alpha_composite(sh_im, im_r)
                return im_r

            if spec["category"] == "health_fountain":
                # Authentic SWORN Wirral Rest Glowing Aqua Gothic Shrine Archway + flanking mossy wings + white trillium blossoms + moonlight shaft!
                kw_env = load_b("base_environment_kingswood_assets_all.bundle")
                kp_env = load_b("base_prop_kingswood_assets_all.bundle")
                kwt_env = load_b("base_prop_kingswood_texture_assets_all.bundle")
                m_arch = _find_by_pid(kw_env, 7485277724172306512)
                if m_arch is None and kw_env is not None:
                    _, m_arch = _find_exact_asset(kw_env, "Mesh", "MESH_Kingswood_Arch", 1057)
                _, t_arch_o = _find_exact_asset(kwt_env, "Texture2D", "KingswoodArch_Primary") if kwt_env else (None, None)
                t_arch = t_arch_o.read().image.convert("RGBA") if t_arch_o is not None else tex_img
                m_tril = _find_by_pid(kp_env, -2436889517324432351) if kp_env else None
                _, t_tril_o = _find_exact_asset(kwt_env, "Texture2D", "T_Kingswood_TrilliumFlower_Primary") if kwt_env else (None, None)
                t_tril = t_tril_o.read().image.convert("RGBA") if t_tril_o is not None else None
                fnt_full_parts = [
                    (m_arch, t_arch, (0.0, 0.22, 0.00), (0.47, 0.49, 0.47), 90.0, 0.0, 0.0, (0.72, 1.48, 1.62)),
                    (m_arch, t_arch, (0.0, 0.14, 0.22), (0.36, 0.38, 0.36), 90.0, 0.0, 0.0, (0.88, 1.62, 1.76)),
                    (m_arch, t_arch, (0.0, 0.08, 0.40), (0.26, 0.28, 0.26), 90.0, 0.0, 0.0, (1.05, 1.75, 1.85)),
                    (m_arch, t_arch, (-1.28, -0.50, 0.35), (0.36, 0.34, 0.34), 62.0, 0.0, 0.0, (0.72, 1.04, 0.96)),
                    (m_arch, t_arch, (1.28, -0.50, 0.35), (0.36, 0.34, 0.34), 118.0, 0.0, 0.0, (0.72, 1.04, 0.96)),
                    (m_arch, t_arch, (-1.62, -0.82, 0.58), (0.29, 0.26, 0.26), 54.0, 0.0, 0.0, (0.64, 0.92, 0.86)),
                    (m_arch, t_arch, (1.62, -0.82, 0.58), (0.29, 0.26, 0.26), 126.0, 0.0, 0.0, (0.64, 0.92, 0.86)),
                ]
                if m_tril is not None and t_tril is not None:
                    for tx_f, tz_f, yaw_f in [(-1.26, 1.05, 20.0), (-0.94, 1.38, 130.0), (1.22, 1.05, -35.0), (0.90, 1.38, 80.0)]:
                        fnt_full_parts.append((m_tril, t_tril, (tx_f, 0.06, tz_f), (0.85, 0.85, 0.85), yaw_f, 0.0, 0.0, (1.35, 1.30, 1.22)))
                im_f_full = _render_rot_parts(fnt_full_parts, out_sz=spr_size, yaw_d=0.0, g_shadow=False, min_sh=0.72, clip_y_min=0.0, tint_c=tint)
                wf_gl = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                wd = ImageDraw.Draw(wf_gl)
                rs_f = spr_size / 256.0
                wd.polygon([(int(108*rs_f), 0), (int(208*rs_f), 0), (int(196*rs_f), int(236*rs_f)), (int(62*rs_f), int(236*rs_f))], fill=(155, 205, 255, 42))
                wd.ellipse([int(86*rs_f), int(70*rs_f), int(170*rs_f), int(214*rs_f)], fill=(72, 232, 255, 96))
                wd.rounded_rectangle([int(108*rs_f), int(122*rs_f), int(148*rs_f), int(218*rs_f)], radius=int(16*rs_f), fill=(38, 152, 255, 220))
                wd.rounded_rectangle([int(116*rs_f), int(130*rs_f), int(140*rs_f), int(214*rs_f)], radius=int(10*rs_f), fill=(138, 234, 255, 235))
                wd.ellipse([int(90*rs_f), int(196*rs_f), int(166*rs_f), int(238*rs_f)], fill=(22, 138, 255, 220))
                wd.ellipse([int(102*rs_f), int(204*rs_f), int(154*rs_f), int(230*rs_f)], fill=(145, 242, 255, 245))
                wf_gl = wf_gl.filter(ImageFilter.GaussianBlur(radius=3.8 * rs_f))
                im_f_full = Image.alpha_composite(im_f_full, wf_gl)
                fnt_empty_parts = [
                    (m_arch, t_arch, (0.0, 0.22, 0.00), (0.47, 0.49, 0.47), 90.0, 0.0, 0.0, (0.54, 0.62, 0.60)),
                    (m_arch, t_arch, (0.0, 0.14, 0.22), (0.36, 0.38, 0.36), 90.0, 0.0, 0.0, (0.52, 0.60, 0.58)),
                    (m_arch, t_arch, (-1.28, -0.50, 0.35), (0.36, 0.34, 0.34), 62.0, 0.0, 0.0, (0.50, 0.58, 0.56)),
                    (m_arch, t_arch, (1.28, -0.50, 0.35), (0.36, 0.34, 0.34), 118.0, 0.0, 0.0, (0.50, 0.58, 0.56)),
                ]
                im_f_empty = _render_rot_parts(fnt_empty_parts, out_sz=spr_size, yaw_d=0.0, g_shadow=False, min_sh=0.50, clip_y_min=0.0)
                im_f_full.save(sprite_out_dir / f"{obs_name}_Full.png")
                im_f_empty.save(sprite_out_dir / f"{obs_name}_Empty.png")
            elif spec["category"] == "purge_altar":
                # Authentic SWORN Altar of Exchange (MESH_Shrine_Blessing_Swap + 4x MESH_Shrine_BlessingBowl + candles!)
                gen_env = load_b("base_prop_general_assets_all.bundle")
                gen_tex = load_b("base_prop_general_texture_assets_all.bundle")
                m_alt = _find_by_pid(gen_env, 4710006812345330244)
                m_bwl = _find_by_pid(gen_env, 6956733722593613754)
                _, t_alt_o = _find_exact_asset(gen_tex, "Texture2D", "T_Blessing_Swap_Albedo") if gen_tex else (None, None)
                _, t_bwl_o = _find_exact_asset(gen_tex, "Texture2D", "T_Blessing_Swap_Bowl_Albedo") if gen_tex else (None, None)
                t_alt = t_alt_o.read().image.convert("RGBA") if t_alt_o is not None else tex_img
                t_bwl = t_bwl_o.read().image.convert("RGBA") if t_bwl_o is not None else t_alt
                alt_parts = [
                    (m_alt, t_alt, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0), 0.0, 0.0, 0.0, (1.0, 1.0, 1.0)),
                    (m_bwl, t_bwl, (-1.34, 1.11, 0.21), (0.88, 1.19, 0.88), 0.0, 0.0, 0.0, (1.28, 1.12, 0.72)),
                    (m_bwl, t_bwl, (-0.44, 1.11, 0.21), (0.88, 1.19, 0.88), 0.0, 0.0, 0.0, (1.28, 1.12, 0.72)),
                    (m_bwl, t_bwl, (0.44, 1.11, 0.21), (0.88, 1.19, 0.88), 0.0, 0.0, 0.0, (1.28, 1.12, 0.72)),
                    (m_bwl, t_bwl, (1.34, 1.11, 0.21), (0.88, 1.19, 0.88), 0.0, 0.0, 0.0, (1.28, 1.12, 0.72)),
                ]
                im_alt = _render_rot_parts(alt_parts, out_sz=spr_size, yaw_d=0.0, g_shadow=True, min_sh=0.64)
                cd = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                cdd = ImageDraw.Draw(cd)
                rs_a = spr_size / 256.0
                for cx_c, cy_c in [(68, 168), (188, 168)]:
                    cdd.ellipse([int((cx_c-8)*rs_a), int((cy_c-10)*rs_a), int((cx_c+8)*rs_a), int((cy_c+6)*rs_a)], fill=(255, 130, 24, 150))
                    cdd.ellipse([int((cx_c-3)*rs_a), int((cy_c-6)*rs_a), int((cx_c+3)*rs_a), int((cy_c+2)*rs_a)], fill=(255, 240, 150, 245))
                cdd.ellipse([int(104*rs_a), int(62*rs_a), int(152*rs_a), int(136*rs_a)], fill=(255, 205, 65, 38))
                im_alt = Image.alpha_composite(im_alt, cd.filter(ImageFilter.GaussianBlur(radius=2.5 * rs_a)))
                im_alt.save(sprite_out_dir / f"{obs_name}.png")
            else:
                ck = spec.get("custom_kind", "")
                if ck == "rest_tent":
                    gen_env = load_b("base_prop_general_assets_all.bundle")
                    gen_tex = load_b("base_prop_general_texture_assets_all.bundle")
                    m_tent = _find_by_pid(gen_env, -7633317425686577751) or mesh_obj
                    _, t_to = _find_exact_asset(gen_tex, "Texture2D", "T_Rest_Full_Cover_Tent_Albedo") if gen_tex else (None, None)
                    t_t = t_to.read().image.convert("RGBA") if t_to is not None else tex_img.convert("RGBA")
                    ta = np.array(t_t)
                    # Cut ONLY the pure white triangular skirt cutout in SWORN's tent texture so 100% of the blue roof stays solid!
                    is_w = (ta[:, :, 0] > 205) & (ta[:, :, 1] > 208) & (ta[:, :, 2] > 215)
                    ta[:, :, 3] = np.where(is_w, 0, 255)
                    t_t_clean = Image.fromarray(ta, mode="RGBA")
                    im_c = _render_rot_parts([(m_tent, t_t_clean, (0, 0, 0), (1, 1, 1), 0.0, 0.0, 0.0, tint)], out_sz=spr_size, yaw_d=-42.0, min_sh=0.64, clip_y_min=1.22, alpha_cut=True)
                    # Crisp stacked firewood pile tucked cleanly at front-right corner (matching R_PostBoss_01_SWORN!)
                    fw_im = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                    fwd = ImageDraw.Draw(fw_im)
                    rs_t = spr_size / 256.0
                    bx_t, by_t = 148 * rs_t, 214 * rs_t
                    for row_i, n_logs in enumerate([5, 4, 3]):
                        for li in range(n_logs):
                            lx = bx_t + li * 11 * rs_t - row_i * 4 * rs_t
                            ly = by_t - li * 5 * rs_t - row_i * 9 * rs_t
                            fwd.polygon([(lx-14*rs_t, ly-7*rs_t), (lx+2*rs_t, ly+1*rs_t), (lx+2*rs_t, ly+10*rs_t), (lx-14*rs_t, ly+2*rs_t)], fill=(96, 60, 36, 255), outline=(14, 12, 10, 255))
                            fwd.ellipse([lx-3*rs_t, ly-1*rs_t, lx+9*rs_t, ly+11*rs_t], fill=(176, 122, 68, 255), outline=(14, 12, 10, 255))
                            fwd.ellipse([lx+1*rs_t, ly+3*rs_t, lx+5*rs_t, ly+7*rs_t], fill=(130, 82, 42, 255))
                    im_c = Image.alpha_composite(im_c, fw_im)
                    im_c.save(sprite_out_dir / f"{obs_name}.png")
                elif ck == "rest_campfire":
                    kp_env = load_b("base_prop_kingswood_assets_all.bundle")
                    kpt_env = load_b("base_prop_kingswood_texture_assets_all.bundle")
                    m_log = _find_by_pid(kp_env, -2712206289198372423) or mesh_obj
                    _, t_do = _find_exact_asset(kpt_env, "Texture2D", "T_Kingswood_DeadTree_Primary") if kpt_env else (None, None)
                    t_d = t_do.read().image.convert("RGBA") if t_do is not None else tex_img
                    cf_parts = [
                        (m_log, t_d, (0.0, 0.00, 0.0), (0.30, 0.56, 0.34), 18.0, 79.0, 0.0, (0.58, 0.40, 0.28)),
                        (m_log, t_d, (0.0, 0.04, 0.0), (0.30, 0.54, 0.34), 78.0, 77.0, 0.0, (0.52, 0.36, 0.26)),
                        (m_log, t_d, (0.0, 0.06, 0.0), (0.30, 0.56, 0.34), 145.0, 80.0, 0.0, (0.56, 0.38, 0.26)),
                        (m_log, t_d, (0.0, 0.05, 0.0), (0.28, 0.52, 0.32), 215.0, 78.0, 0.0, (0.50, 0.35, 0.25)),
                        (m_log, t_d, (0.0, 0.03, 0.0), (0.28, 0.50, 0.32), 290.0, 79.0, 0.0, (0.54, 0.38, 0.26)),
                    ]
                    cf_logs_raw = _render_rot_parts(cf_parts, out_sz=spr_size, yaw_d=45.0, g_shadow=True, min_sh=0.45)
                    cf_base = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                    rs_c = spr_size / 256.0
                    log_sz = int(round(226 * rs_c))
                    cf_base.alpha_composite(cf_logs_raw.resize((log_sz, log_sz), Image.LANCZOS), (int(round(15 * rs_c)), int(round(22 * rs_c))))

                    n_cf = int(spec.get("animated_frames", 12))
                    cf_dir = sprite_out_dir / obs_name
                    cf_dir.mkdir(parents=True, exist_ok=True)
                    yy_c, xx_c = np.mgrid[0:spr_size, 0:spr_size].astype(np.float32)
                    cx_f, cy_f = spr_size * 0.50, spr_size * 0.65
                    for fi in range(n_cf):
                        phase = 2.0 * math.pi * (fi / float(n_cf))
                        nx_c = (xx_c - cx_f) / (spr_size * 0.22)
                        ny_c = (cy_f - yy_c) / (spr_size * 0.44)
                        sway = 0.14 * np.sin(ny_c * 4.5 - phase) + 0.08 * np.cos(ny_c * 8.2 - 2.0 * phase + nx_c * 2.1)
                        nx_w = nx_c - sway * np.clip(ny_c, 0.0, 1.3)
                        tongue = (
                            0.16 * np.sin(nx_w * 5.2 + phase) * np.clip(ny_c, 0.0, 1.0)
                            + 0.11 * np.cos(nx_w * 9.0 - 2.0 * phase + ny_c * 3.0)
                            + 0.08 * np.sin(ny_c * 10.0 - 2.0 * phase)
                        )
                        half_w = np.clip(0.95 * np.power(np.clip(1.0 - ny_c * 0.86 + tongue, 0.0, 1.5), 0.68), 0.0, 1.35)
                        r_horiz = np.abs(nx_w) / (half_w + 1e-4)
                        base_fade = np.clip((ny_c + 0.22) / 0.28, 0.0, 1.0)
                        top_fade = np.clip((1.08 + tongue * 0.9 - ny_c) / 0.28, 0.0, 1.0)
                        heat = np.clip((1.0 - r_horiz ** 1.65) * base_fade * top_fade, 0.0, 1.0)
                        turb = 0.5 + 0.5 * np.sin(nx_w * 6.5 + ny_c * 7.0 - 2.0 * phase) * np.cos(nx_w * 4.0 - ny_c * 9.0 + phase)
                        heat = np.clip(heat * (0.80 + 0.36 * turb), 0.0, 1.0)
                        fl_a = np.zeros((spr_size, spr_size, 4), dtype=np.float32)
                        m_h = heat > 0.06
                        h_v = np.clip((heat - 0.06) / 0.94, 0.0, 1.0)
                        fl_a[:, :, 0] = np.clip(215 + 40 * h_v, 0, 255)
                        fl_a[:, :, 1] = np.clip(22 + 195 * np.power(h_v, 1.35) + 45 * np.power(h_v, 3.2), 0, 255)
                        fl_a[:, :, 2] = np.clip(8 + 90 * np.power(h_v, 2.8) + 125 * np.power(h_v, 4.5), 0, 255)
                        fl_a[:, :, 3] = np.where(m_h, np.clip(np.power(h_v, 0.42) * 255.0, 0, 250), 0.0)
                        flame_im = Image.fromarray(fl_a.astype(np.uint8), mode="RGBA").filter(ImageFilter.GaussianBlur(radius=0.8 * rs_c))

                        pulse = 0.90 + 0.10 * math.sin(phase)
                        halo = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                        hd = ImageDraw.Draw(halo)
                        r_out = int(spr_size * 0.44 * pulse)
                        hd.ellipse([int(cx_f - r_out), int(cy_f - r_out * 0.58), int(cx_f + r_out), int(cy_f + r_out * 0.58)], fill=(255, 95, 18, int(68 * pulse)))
                        r_mid = int(spr_size * 0.28 * pulse)
                        hd.ellipse([int(cx_f - r_mid), int(cy_f - r_mid * 0.62), int(cx_f + r_mid), int(cy_f + r_mid * 0.62)], fill=(255, 155, 35, int(92 * pulse)))
                        halo = halo.filter(ImageFilter.GaussianBlur(radius=spr_size * 0.055))

                        sparks = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                        sd = ImageDraw.Draw(sparks)
                        for si in range(7):
                            t_sp = ((fi / float(n_cf)) + si * 0.143) % 1.0
                            sx_sp = cx_f + math.sin(si * 2.3 + t_sp * 4.5) * spr_size * (0.08 + 0.07 * t_sp)
                            sy_sp = cy_f - spr_size * (0.14 + 0.44 * t_sp)
                            sr_sp = max(1.5, spr_size * 0.011 * (1.0 - t_sp * 0.65))
                            sa_sp = int(240 * math.sin(t_sp * math.pi))
                            sd.ellipse([sx_sp - sr_sp, sy_sp - sr_sp, sx_sp + sr_sp, sy_sp + sr_sp], fill=(255, 215, 75, sa_sp))

                        fr_out = Image.alpha_composite(halo, cf_base)
                        fr_out = Image.alpha_composite(fr_out, flame_im)
                        fr_out = Image.alpha_composite(fr_out, sparks)
                        fr_out.save(cf_dir / f"{obs_name}{fi + 1:04d}.png")
                        if fi == 0:
                            fr_out.save(sprite_out_dir / f"{obs_name}.png")
                elif ck == "rest_haywagon":
                    gen_env = load_b("base_prop_general_assets_all.bundle")
                    m_wag = _find_by_pid(gen_env, 99454281077007786) or mesh_obj
                    # Exact SWORN Wirral Rest LH quaternion & negative scale (-0.38) puts all 4 wheels cleanly upright!
                    im_w = _render_rot_parts(
                        [(m_wag, tex_img, (0, 0, 0), (1, 1, 1), 0.0, 0.0, 0.0, tint)],
                        out_sz=spr_size, yaw_d=45.0, g_shadow=True, min_sh=0.58,
                        unity_lh_quat=(0.758492, -0.311840, 0.530000, -0.215743),
                        unity_lh_scale=(-1.0, -1.0, -1.0),
                    )
                    im_w.save(sprite_out_dir / f"{obs_name}.png")
                elif ck == "rest_wall_torch":
                    hub_env = load_b("base_prop_hub_assets_all.bundle")
                    hub_tex = load_b("base_prop_hub_texture_assets_all.bundle")
                    m_tr = _find_by_pid(hub_env, 4226516873045470921)
                    _, t_to = _find_exact_asset(hub_tex, "Texture2D", "T_HubWallTorch_Albedo") if hub_tex else (None, None)
                    t_tr = t_to.read().image.convert("RGBA") if t_to is not None else tex_img
                    im_wt_raw = _render_rot_parts([
                        (mesh_obj, tex_img, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0), 0.0, 0.0, 0.0, (0.76, 0.80, 0.94)),
                        (m_tr, t_tr, (0.05, 1.55, 0.35), (1.35, 1.35, 1.35), 0.0, 0.0, 0.0, (1.08, 0.96, 0.86)),
                    ], out_sz=spr_size, yaw_d=-45.0, g_shadow=True, min_sh=0.60, tint_c=tint)
                    rs_w = spr_size / 256.0
                    wt_base = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                    wt_sz = int(round(226 * rs_w))
                    wt_base.alpha_composite(im_wt_raw.resize((wt_sz, wt_sz), Image.LANCZOS), (int(round(15 * rs_w)), int(round(28 * rs_w))))

                    n_wt = int(spec.get("animated_frames", 8))
                    wt_dir = sprite_out_dir / obs_name
                    wt_dir.mkdir(parents=True, exist_ok=True)
                    yy_w, xx_w = np.mgrid[0:spr_size, 0:spr_size].astype(np.float32)
                    # Centered dead-on the iron torch basket!
                    cx_t, cy_t = 102.0 * rs_w, 90.0 * rs_w
                    for fi in range(n_wt):
                        phase = 2.0 * math.pi * (fi / float(n_wt))
                        nx_t = (xx_w - cx_t) / (23.0 * rs_w)
                        ny_t = (cy_t - yy_w) / (52.0 * rs_w)
                        sway = 0.16 * np.sin(ny_t * 4.5 - phase) + 0.08 * np.cos(ny_t * 8.0 - 2.0 * phase)
                        nx_tw = nx_t - sway * np.clip(ny_t, 0.0, 1.2)
                        tongue = 0.14 * np.sin(nx_tw * 5.0 + phase) + 0.09 * np.sin(ny_t * 9.0 - 2.0 * phase)
                        half_w = np.clip(0.95 * np.power(np.clip(1.0 - ny_t * 0.88 + tongue, 0.0, 1.4), 0.72), 0.0, 1.3)
                        heat = np.clip((1.0 - (np.abs(nx_tw) / (half_w + 1e-4)) ** 1.6) * np.clip((ny_t + 0.25) / 0.30, 0.0, 1.0) * np.clip((1.08 + tongue * 0.7 - ny_t) / 0.28, 0.0, 1.0), 0.0, 1.0)
                        fl_t = np.zeros((spr_size, spr_size, 4), dtype=np.float32)
                        m_t = heat > 0.08
                        h_t = np.clip((heat - 0.08) / 0.92, 0.0, 1.0)
                        fl_t[:, :, 0] = np.clip(220 + 35 * h_t, 0, 255)
                        fl_t[:, :, 1] = np.clip(24 + 195 * np.power(h_t, 1.35) + 40 * np.power(h_t, 3.0), 0, 255)
                        fl_t[:, :, 2] = np.clip(10 + 95 * np.power(h_t, 2.8) + 120 * np.power(h_t, 4.2), 0, 255)
                        fl_t[:, :, 3] = np.where(m_t, np.clip(np.power(h_t, 0.45) * 255.0, 0, 250), 0.0)
                        pulse = 0.90 + 0.10 * math.sin(phase)
                        halo = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                        ImageDraw.Draw(halo).ellipse([int((cx_t - 42 * rs_w)), int((cy_t - 54 * rs_w)), int((cx_t + 42 * rs_w)), int((cy_t + 22 * rs_w))], fill=(255, 92, 18, int(92 * pulse)))
                        halo = halo.filter(ImageFilter.GaussianBlur(radius=12.0 * rs_w))
                        fr_wt = Image.alpha_composite(wt_base, halo)
                        fr_wt = Image.alpha_composite(fr_wt, Image.fromarray(fl_t.astype(np.uint8), mode="RGBA").filter(ImageFilter.GaussianBlur(radius=0.7 * rs_w)))
                        fr_wt.save(wt_dir / f"{obs_name}{fi + 1:04d}.png")
                        if fi == 0:
                            fr_wt.save(sprite_out_dir / f"{obs_name}.png")
                elif ck == "shop_wall_torch":
                    im_st_raw = _render_rot_parts([(mesh_obj, tex_img, (0, 0, 0), (1, 1, 1), 0.0, 0.0, 0.0, tint)], out_sz=spr_size, yaw_d=-45.0, g_shadow=False, min_sh=0.68)
                    rs_s = spr_size / 192.0
                    n_st = int(spec.get("animated_frames", 8))
                    st_dir = sprite_out_dir / obs_name
                    st_dir.mkdir(parents=True, exist_ok=True)
                    yy_s, xx_s = np.mgrid[0:spr_size, 0:spr_size].astype(np.float32)
                    cx_st, cy_st = 96.0 * rs_s, 68.0 * rs_s
                    for fi in range(n_st):
                        phase = 2.0 * math.pi * (fi / float(n_st))
                        nx_s = (xx_s - cx_st) / (20.0 * rs_s)
                        ny_s = (cy_st - yy_s) / (46.0 * rs_s)
                        sway = 0.16 * np.sin(ny_s * 4.5 - phase) + 0.08 * np.cos(ny_s * 8.0 - 2.0 * phase)
                        nx_sw = nx_s - sway * np.clip(ny_s, 0.0, 1.2)
                        tongue = 0.14 * np.sin(nx_sw * 5.0 + phase) + 0.09 * np.sin(ny_s * 9.0 - 2.0 * phase)
                        half_w = np.clip(0.95 * np.power(np.clip(1.0 - ny_s * 0.88 + tongue, 0.0, 1.4), 0.72), 0.0, 1.3)
                        heat = np.clip((1.0 - (np.abs(nx_sw) / (half_w + 1e-4)) ** 1.6) * np.clip((ny_s + 0.25) / 0.30, 0.0, 1.0) * np.clip((1.08 + tongue * 0.7 - ny_s) / 0.28, 0.0, 1.0), 0.0, 1.0)
                        fl_s = np.zeros((spr_size, spr_size, 4), dtype=np.float32)
                        m_s = heat > 0.08
                        h_s = np.clip((heat - 0.08) / 0.92, 0.0, 1.0)
                        fl_s[:, :, 0] = np.clip(220 + 35 * h_s, 0, 255)
                        fl_s[:, :, 1] = np.clip(24 + 195 * np.power(h_s, 1.35) + 40 * np.power(h_s, 3.0), 0, 255)
                        fl_s[:, :, 2] = np.clip(10 + 95 * np.power(h_s, 2.8) + 120 * np.power(h_s, 4.2), 0, 255)
                        fl_s[:, :, 3] = np.where(m_s, np.clip(np.power(h_s, 0.45) * 255.0, 0, 250), 0.0)
                        pulse = 0.90 + 0.10 * math.sin(phase)
                        halo = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                        ImageDraw.Draw(halo).ellipse([int(cx_st - 38 * rs_s), int(cy_st - 48 * rs_s), int(cx_st + 38 * rs_s), int(cy_st + 18 * rs_s)], fill=(255, 92, 18, int(92 * pulse)))
                        halo = halo.filter(ImageFilter.GaussianBlur(radius=10.0 * rs_s))
                        fr_st = Image.alpha_composite(im_st_raw, halo)
                        fr_st = Image.alpha_composite(fr_st, Image.fromarray(fl_s.astype(np.uint8), mode="RGBA").filter(ImageFilter.GaussianBlur(radius=0.7 * rs_s)))
                        fr_st.save(st_dir / f"{obs_name}{fi + 1:04d}.png")
                        if fi == 0:
                            fr_st.save(sprite_out_dir / f"{obs_name}.png")
                elif ck == "shop_brazier":
                    # Roaring 10-frame seamlessly animated fire brazier for Shop bottom railing corner pillars!
                    im_bz_raw = _render_rot_parts([(mesh_obj, tex_img, (0, 0, 0), (1, 1, 1), 0.0, 0.0, 0.0, tint)], out_sz=spr_size, yaw_d=45.0, g_shadow=True, min_sh=0.56)
                    rs_b = spr_size / 256.0
                    bz_base = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                    bz_sz = int(round(190 * rs_b))
                    bz_base.alpha_composite(im_bz_raw.resize((bz_sz, bz_sz), Image.LANCZOS), (int(round(33 * rs_b)), int(round(66 * rs_b))))
                    n_bz = int(spec.get("animated_frames", 10))
                    bz_dir = sprite_out_dir / obs_name
                    bz_dir.mkdir(parents=True, exist_ok=True)
                    yy_b, xx_b = np.mgrid[0:spr_size, 0:spr_size].astype(np.float32)
                    cx_b, cy_b = 128.0 * rs_b, 134.0 * rs_b
                    for fi in range(n_bz):
                        phase = 2.0 * math.pi * (fi / float(n_bz))
                        nx_b = (xx_b - cx_b) / (48.0 * rs_b)
                        ny_b = (cy_b - yy_b) / (108.0 * rs_b)
                        sway = 0.15 * np.sin(ny_b * 4.5 - phase) + 0.08 * np.cos(ny_b * 8.2 - 2.0 * phase + nx_b * 2.1)
                        nx_bw = nx_b - sway * np.clip(ny_b, 0.0, 1.3)
                        tongue = (
                            0.16 * np.sin(nx_bw * 5.2 + phase) * np.clip(ny_b, 0.0, 1.0)
                            + 0.11 * np.cos(nx_bw * 9.0 - 2.0 * phase + ny_b * 3.0)
                            + 0.08 * np.sin(ny_b * 10.0 - 2.0 * phase)
                        )
                        half_w = np.clip(0.95 * np.power(np.clip(1.0 - ny_b * 0.86 + tongue, 0.0, 1.5), 0.68), 0.0, 1.35)
                        heat = np.clip((1.0 - (np.abs(nx_bw) / (half_w + 1e-4)) ** 1.65) * np.clip((ny_b + 0.18) / 0.25, 0.0, 1.0) * np.clip((1.06 + tongue * 0.9 - ny_b) / 0.28, 0.0, 1.0), 0.0, 1.0)
                        turb = 0.5 + 0.5 * np.sin(nx_bw * 6.5 + ny_b * 7.0 - 2.0 * phase) * np.cos(nx_bw * 4.0 - ny_b * 9.0 + phase)
                        heat = np.clip(heat * (0.80 + 0.36 * turb), 0.0, 1.0)
                        fl_b = np.zeros((spr_size, spr_size, 4), dtype=np.float32)
                        m_b = heat > 0.06
                        h_b = np.clip((heat - 0.06) / 0.94, 0.0, 1.0)
                        fl_b[:, :, 0] = np.clip(218 + 37 * h_b, 0, 255)
                        fl_b[:, :, 1] = np.clip(22 + 195 * np.power(h_b, 1.35) + 45 * np.power(h_b, 3.2), 0, 255)
                        fl_b[:, :, 2] = np.clip(8 + 90 * np.power(h_b, 2.8) + 125 * np.power(h_b, 4.5), 0, 255)
                        fl_b[:, :, 3] = np.where(m_b, np.clip(np.power(h_b, 0.42) * 255.0, 0, 250), 0.0)
                        pulse = 0.90 + 0.10 * math.sin(phase)
                        halo = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                        ImageDraw.Draw(halo).ellipse([int(52 * rs_b), int(38 * rs_b), int(204 * rs_b), int(170 * rs_b)], fill=(255, 88, 16, int(98 * pulse)))
                        halo = halo.filter(ImageFilter.GaussianBlur(radius=14.0 * rs_b))
                        sparks = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                        sd_b = ImageDraw.Draw(sparks)
                        for si in range(6):
                            t_sp = ((fi / float(n_bz)) + si * 0.167) % 1.0
                            sx_sp = cx_b + math.sin(si * 2.5 + t_sp * 4.2) * spr_size * (0.07 + 0.06 * t_sp)
                            sy_sp = cy_b - spr_size * (0.12 + 0.38 * t_sp)
                            sr_sp = max(1.5, spr_size * 0.011 * (1.0 - t_sp * 0.65))
                            sa_sp = int(240 * math.sin(t_sp * math.pi))
                            sd_b.ellipse([sx_sp - sr_sp, sy_sp - sr_sp, sx_sp + sr_sp, sy_sp + sr_sp], fill=(255, 215, 75, sa_sp))
                        fr_bz = Image.alpha_composite(halo, bz_base)
                        fr_bz = Image.alpha_composite(fr_bz, Image.fromarray(fl_b.astype(np.uint8), mode="RGBA").filter(ImageFilter.GaussianBlur(radius=0.8 * rs_b)))
                        fr_bz = Image.alpha_composite(fr_bz, sparks)
                        fr_bz.save(bz_dir / f"{obs_name}{fi + 1:04d}.png")
                        if fi == 0:
                            fr_bz.save(sprite_out_dir / f"{obs_name}.png")
                elif ck == "shop_tower_exit":
                    # Authentic SWORN gothic crenellated Shop Exit Arch Tower framing the NE exit doors!
                    im_te = _render_rot_parts(
                        [(mesh_obj, tex_img, (0, 0, 0), (1, 1, 1), 0.0, 0.0, 0.0, tint)],
                        out_sz=spr_size, yaw_d=-45.0, g_shadow=False, min_sh=0.58, clip_y_min=-4.0,
                    )
                    im_te.save(sprite_out_dir / f"{obs_name}.png")
                elif ck == "shop_corner_pillar":
                    # Authentic SWORN octagonal Shop Wall/Railing Corner Intersection Pillar (top 3.6m section!)
                    im_cp = _render_rot_parts(
                        [(mesh_obj, tex_img, (0, 0, 0), (1, 1, 1), 0.0, 0.0, 0.0, tint)],
                        out_sz=spr_size, yaw_d=45.0, g_shadow=True, min_sh=0.58, clip_y_min=12.1,
                    )
                    im_cp.save(sprite_out_dir / f"{obs_name}.png")
                else:
                    Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0)).save(sprite_out_dir / f"{obs_name}.png")
        elif spec["category"] == "gawain_statue":
            # Monumental rose-entwined Sir Gawain Memorial Statue + Pedestal + Axe + Owl (Lady Kay Arena center!)
            p_env = load_b("patch_prop_kingswood_assets_all.bundle")
            pt_env = load_b("patch_prop_kingswood_texture_assets_all.bundle")
            def _qmat(x, y, z, w):
                return np.array([
                    [1 - 2*(y*y + z*z), 2*(x*y - z*w), 2*(x*z + y*w)],
                    [2*(x*y + z*w), 1 - 2*(x*x + z*z), 2*(y*z - x*w)],
                    [2*(x*z - y*w), 2*(y*z + x*w), 1 - 2*(x*x + y*y)],
                ], dtype=np.float32)
            _, m_ped = _find_exact_asset(p_env, "Mesh", "Cube", 122) if p_env else (None, None)
            _, m_gaw = _find_exact_asset(p_env, "Mesh", "SirGawain_TrueForm.002", 6956) if p_env else (None, None)
            _, m_axe = _find_exact_asset(p_env, "Mesh", "Axe_Shaft", 2600) if p_env else (None, None)
            _, m_owl = _find_exact_asset(p_env, "Mesh", "Oberon_Companion_Falcon.001", 2401) if p_env else (None, None)
            _, t_ped = _find_exact_asset(pt_env, "Texture2D", "T_GawainStatue_Pedestal_Albedo") if pt_env else (None, None)
            _, t_gaw = _find_exact_asset(pt_env, "Texture2D", "SirGawainStatue_Body_Albedo") if pt_env else (None, None)
            _, t_axe = _find_exact_asset(pt_env, "Texture2D", "Sir_GawainStatue_Axe_Texture") if pt_env else (None, None)
            _, t_owl = _find_exact_asset(pt_env, "Texture2D", "T_GawainStatue_Owl_Albedo") if pt_env else (None, None)
            # Exact Unity prefab Gawain Statue(prop) children in TRUE Unity LH space
            # (undoing UnityPy .obj export -X flip before Unity TRS/quat, then restoring RH for iso render!)
            st_children = [
                (m_ped, t_ped.read().image.convert("RGBA") if t_ped else None, (1.150, -1.660, -1.680), (1.801, 1.490, 1.750), (0.0, 0.0, 0.0, 1.0)),
                (m_gaw, t_gaw.read().image.convert("RGBA") if t_gaw else None, (1.259, 0.0, 0.380), (1.0, 1.0, 1.0), (0.671, 0.223, -0.223, 0.671)),
                (m_axe, t_axe.read().image.convert("RGBA") if t_axe else None, (-0.113, 1.837, -1.031), (0.645, 0.645, 0.645), (0.658, 0.175, -0.642, -0.354)),
                (m_owl, t_owl.read().image.convert("RGBA") if t_owl else None, (1.840, 3.302, -2.040), (0.015, 0.015, 0.015), (0.689, -0.012, 0.083, 0.720)),
            ]
            W = H = spr_size * 2
            pad = int(W * 0.08)
            loaded_st, all_Vs = [], []
            for m_o, tx_im, lp, ls, lr in st_children:
                if m_o is None: continue
                parsed = _read_mesh_tris_uvs(m_o)
                if parsed is None: continue
                V, TV, VT, TVT = parsed
                V = V.copy()
                V[:, 0] = -V[:, 0]  # Restore Unity LH space before applying prefab TRS + quat
                V[:, 0] *= ls[0]; V[:, 1] *= ls[1]; V[:, 2] *= ls[2]
                V = V @ _qmat(*lr).T
                V[:, 0] += lp[0]; V[:, 1] += lp[1]; V[:, 2] += lp[2]
                V[:, 0] = -V[:, 0]  # Back to RH for isometric camera renderer
                all_Vs.append(V)
                loaded_st.append((V, TV, VT, TVT, tx_im))
            if loaded_st:
                cat_V = np.vstack(all_Vs)
                vmin, vmax = cat_V.min(axis=0), cat_V.max(axis=0)
                cx_m, cz_m, y0_m = 0.5*(vmin[0]+vmax[0]), 0.5*(vmin[2]+vmax[2]), vmin[1]
                yr, pr = math.radians(45.0), math.radians(30.0)
                Ry = np.array([[math.cos(yr), 0, math.sin(yr)], [0, 1, 0], [-math.sin(yr), 0, math.cos(yr)]], dtype=np.float32)
                Rx = np.array([[1, 0, 0], [0, math.cos(pr), -math.sin(pr)], [0, math.sin(pr), math.cos(pr)]], dtype=np.float32)
                proj_st, all_Vp = [], []
                for V, TV, VT, TVT, tx_im in loaded_st:
                    Vc = V.copy(); Vc[:,0] -= cx_m; Vc[:,2] -= cz_m; Vc[:,1] -= y0_m
                    Vp = (Vc @ Ry.T) @ Rx.T
                    all_Vp.append(Vp); proj_st.append((Vp, TV, VT, TVT, tx_im))
                cat_Vp = np.vstack(all_Vp)
                px_min, px_max = cat_Vp[:,0].min(), cat_Vp[:,0].max()
                py_min, py_max = cat_Vp[:,1].min(), cat_Vp[:,1].max()
                sc_p = (W - 2*pad) / max(float(px_max - px_min), float(py_max - py_min), 1e-4)
                cx_p = 0.5*(px_min + px_max)
                ld = np.array([0.45, 0.80, 0.38], dtype=np.float32); ld /= np.linalg.norm(ld)
                cbuf = np.zeros((H, W, 4), dtype=np.float32)
                zbuf = np.full((H, W), -1e9, dtype=np.float32)
                for Vp, TV, VT, TVT, tx_im in proj_st:
                    sx = (Vp[:,0] - cx_p)*sc_p + W*0.5
                    sy = H - pad - (Vp[:,1] - py_min)*sc_p
                    sz = Vp[:,2]
                    v0, v1, v2 = Vp[TV[:,0]], Vp[TV[:,1]], Vp[TV[:,2]]
                    fn = np.cross(v1-v0, v2-v0); fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-7
                    sh = np.clip(0.58 + 0.57*np.abs(np.dot(fn, ld)), 0.58, 1.15)
                    raw = np.array(tx_im, dtype=np.float32) if tx_im is not None else np.full((4,4,4), 140.0, dtype=np.float32)
                    tr = raw.copy(); tr[:,:,:3] = np.clip(((raw[:,:,:3]/255.0)**0.54)*255.0*1.16, 0, 255)
                    th, tw = tr.shape[:2]
                    for ti in range(len(TV)):
                        i0, i1, i2 = TV[ti]
                        x0, y0, z0 = sx[i0], sy[i0], sz[i0]
                        x1, y1, z1 = sx[i1], sy[i1], sz[i1]
                        x2, y2, z2 = sx[i2], sy[i2], sz[i2]
                        mnx, mxx = max(0, int(math.floor(min(x0,x1,x2)))), min(W-1, int(math.ceil(max(x0,x1,x2))))
                        mny, mxy = max(0, int(math.floor(min(y0,y1,y2)))), min(H-1, int(math.ceil(max(y0,y1,y2))))
                        if mnx > mxx or mny > mxy: continue
                        dn = (y1-y2)*(x0-x2) + (x2-x1)*(y0-y2)
                        if abs(dn) < 1e-4: continue
                        idn = 1.0/dn
                        xs = np.arange(mnx, mxx+1, dtype=np.float32)[None,:] + 0.5
                        ys = np.arange(mny, mxy+1, dtype=np.float32)[:,None] + 0.5
                        w0 = ((y1-y2)*(xs-x2) + (x2-x1)*(ys-y2))*idn
                        w1 = ((y2-y0)*(xs-x2) + (x0-x2)*(ys-y2))*idn
                        w2 = 1.0 - w0 - w1
                        ins = (w0>=-1e-4) & (w1>=-1e-4) & (w2>=-1e-4)
                        if not np.any(ins): continue
                        zi = w0*z0 + w1*z1 + w2*z2
                        sz_sub = zbuf[mny:mxy+1, mnx:mxx+1]
                        mk = ins & (zi > sz_sub)
                        if not np.any(mk): continue
                        sz_sub[mk] = zi[mk]
                        j0, j1, j2 = TVT[ti]
                        u = w0*VT[j0,0] + w1*VT[j1,0] + w2*VT[j2,0]
                        v = w0*VT[j0,1] + w1*VT[j1,1] + w2*VT[j2,1]
                        tx = (np.floor((u % 1.0)*(tw-1))).astype(np.int32)
                        ty = (np.floor(((1.0 - (v % 1.0)))*(th-1))).astype(np.int32)
                        px = tr[ty[mk], tx[mk]].copy()
                        px[:,0] = np.clip(px[:,0]*sh[ti]*tint[0], 0, 255)
                        px[:,1] = np.clip(px[:,1]*sh[ti]*tint[1], 0, 255)
                        px[:,2] = np.clip(px[:,2]*sh[ti]*tint[2], 0, 255)
                        px[:,3] = 255.0
                        cbuf[mny:mxy+1, mnx:mxx+1][mk] = px
                im_st = Image.fromarray(cbuf.astype(np.uint8), mode="RGBA").resize((spr_size, spr_size), Image.LANCZOS)
                # Crisp hand-inked outline + soft contact shadow
                a_st = im_st.split()[3]
                dil = a_st.filter(ImageFilter.MaxFilter(5))
                out_im = Image.new("RGBA", (spr_size, spr_size), (8, 12, 10, 255))
                out_im.putalpha(dil)
                im_st = Image.alpha_composite(out_im, im_st)
                arr_s = np.array(im_st)
                ys_nz, xs_nz = np.where(arr_s[:, :, 3] > 128)
                if len(ys_nz):
                    yb = int(ys_nz.max())
                    nb = xs_nz[ys_nz >= yb - max(6, int((yb - ys_nz.min()) * 0.14))]
                    if len(nb):
                        cxs = int(0.5*(nb.min()+nb.max()))
                        rxs = max(16, int((nb.max()-nb.min())*0.60))
                        rys = max(8, int(rxs*0.44))
                        sh_im = Image.new("RGBA", (spr_size, spr_size), (0,0,0,0))
                        ImageDraw.Draw(sh_im).ellipse([cxs-rxs, yb-rys, cxs+rxs, min(spr_size-1, yb+rys)], fill=(6,10,12,145))
                        sh_im = sh_im.filter(ImageFilter.GaussianBlur(radius=5.0))
                        im_st = Image.alpha_composite(sh_im, im_st)
                im_st.save(sprite_out_dir / f"{obs_name}.png")
            else:
                Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0)).save(sprite_out_dir / f"{obs_name}.png")
        elif spec.get("trs_kind"):
            # Deterministic Unity-LH TRS + quaternion multi-mesh composite renderer (Plus & Exit-Wall architecture!)
            def _qmat_t(qx, qy, qz, qw):
                return np.array([
                    [1 - 2*(qy*qy + qz*qz), 2*(qx*qy - qz*qw), 2*(qx*qz + qy*qw)],
                    [2*(qx*qy + qz*qw), 1 - 2*(qx*qx + qz*qz), 2*(qy*qz - qx*qw)],
                    [2*(qx*qz - qy*qw), 2*(qy*qz + qx*qw), 1 - 2*(qx*qx + qy*qy)],
                ], dtype=np.float32)

            def _q_axis_t(ax, ay, az, deg):
                r_a = math.radians(deg) * 0.5
                s_a = math.sin(r_a)
                n_a = math.sqrt(ax*ax + ay*ay + az*az) or 1.0
                return (ax/n_a*s_a, ay/n_a*s_a, az/n_a*s_a, math.cos(r_a))

            def _q_yaw_t(deg):
                return _q_axis_t(0, 1, 0, deg)

            def _q_mul_t(q1, q2):
                x1, y1, z1, w1 = q1
                x2, y2, z2, w2 = q2
                return (
                    w1*x2 + x1*w2 + y1*z2 - z1*y2,
                    w1*y2 - x1*z2 + y1*w2 + z1*x2,
                    w1*z2 + x1*y2 - y1*x2 + z1*w2,
                    w1*w2 - x1*x2 - y1*y2 - z1*z2,
                )

            def _arm_part_t(mesh_o, tex_im, lp, ls, lr, k_pos, k_sc, k_q, pt=(1.0, 1.0, 1.0)):
                rot_lp = (np.array(lp, dtype=np.float32) * k_sc) @ _qmat_t(*k_q).T
                wp = (k_pos[0] + float(rot_lp[0]), k_pos[1] + float(rot_lp[1]), k_pos[2] + float(rot_lp[2]))
                return (mesh_o, tex_im, wp, (ls[0]*k_sc, ls[1]*k_sc, ls[2]*k_sc), _q_mul_t(k_q, lr), pt)

            def _get_m_t(bn, mn, mv=None, pid=None):
                eb = load_b(bn)
                if eb is None:
                    return None
                if pid is not None:
                    for oo in eb.objects:
                        if oo.path_id == pid:
                            return oo
                _, oo = _find_exact_asset(eb, "Mesh", mn, mv)
                return oo

            def _get_t_t(bn, tn):
                eb = load_b(bn)
                if eb is None:
                    return None
                _, oo = _find_exact_asset(eb, "Texture2D", tn)
                return oo.read().image.convert("RGBA") if oo is not None else None

            def _render_trs_t(parts_t, out_sz=320, yaw_d=45.0, pitch_d=30.0, tint_t=(0.88, 0.96, 0.94), g_shadow=True, out_px=2, min_sh=0.58):
                loaded_t, all_Vt = [], []
                for item in parts_t:
                    m_o, tx_im, lp, ls, lr = item[:5]
                    ptint = item[5] if len(item) > 5 else (1.0, 1.0, 1.0)
                    if m_o is None:
                        continue
                    parsed_t = _read_mesh_tris_uvs(m_o)
                    if parsed_t is None:
                        continue
                    Vt, TVt, VTt, TVTt = parsed_t
                    Vt = Vt.copy()
                    Vt[:, 0] = -Vt[:, 0]
                    Vt[:, 0] *= ls[0]; Vt[:, 1] *= ls[1]; Vt[:, 2] *= ls[2]
                    Vt = Vt @ _qmat_t(*lr).T
                    Vt[:, 0] += lp[0]; Vt[:, 1] += lp[1]; Vt[:, 2] += lp[2]
                    Vt[:, 0] = -Vt[:, 0]
                    all_Vt.append(Vt)
                    loaded_t.append((Vt, TVt, VTt, TVTt, tx_im, ptint))
                if not loaded_t:
                    return Image.new("RGBA", (out_sz, out_sz), (0, 0, 0, 0))
                cat_Vt = np.vstack(all_Vt)
                vmin, vmax = cat_Vt.min(axis=0), cat_Vt.max(axis=0)
                cx_m, cz_m, y0_m = 0.5*(vmin[0]+vmax[0]), 0.5*(vmin[2]+vmax[2]), vmin[1]
                yr_t, pr_t = math.radians(yaw_d), math.radians(pitch_d)
                Ry_t = np.array([[math.cos(yr_t), 0, math.sin(yr_t)], [0, 1, 0], [-math.sin(yr_t), 0, math.cos(yr_t)]], dtype=np.float32)
                Rx_t = np.array([[1, 0, 0], [0, math.cos(pr_t), -math.sin(pr_t)], [0, math.sin(pr_t), math.cos(pr_t)]], dtype=np.float32)
                proj_pt, all_Vpt = [], []
                for Vt, TVt, VTt, TVTt, tx_im, ptint in loaded_t:
                    Vc = Vt.copy(); Vc[:, 0] -= cx_m; Vc[:, 2] -= cz_m; Vc[:, 1] -= y0_m
                    Vp = (Vc @ Ry_t.T) @ Rx_t.T
                    all_Vpt.append(Vp)
                    proj_pt.append((Vp, TVt, VTt, TVTt, tx_im, ptint))
                cat_Vpt = np.vstack(all_Vpt)
                Wt = Ht = out_sz * 2
                pad_t = int(Wt * 0.08)
                px_min, px_max = cat_Vpt[:, 0].min(), cat_Vpt[:, 0].max()
                py_min, py_max = cat_Vpt[:, 1].min(), cat_Vpt[:, 1].max()
                sc_pt = (Wt - 2*pad_t) / max(float(px_max - px_min), float(py_max - py_min), 1e-4)
                cx_pt = 0.5*(px_min + px_max)
                ld_t = np.array([0.45, 0.80, 0.38], dtype=np.float32); ld_t /= np.linalg.norm(ld_t)
                cbuf_t = np.zeros((Ht, Wt, 4), dtype=np.float32)
                zbuf_t = np.full((Ht, Wt), -1e9, dtype=np.float32)
                for Vp, TVt, VTt, TVTt, tx_im, ptint in proj_pt:
                    sx = (Vp[:, 0] - cx_pt)*sc_pt + Wt*0.5
                    sy = Ht - pad_t - (Vp[:, 1] - py_min)*sc_pt
                    sz = Vp[:, 2]
                    v0, v1, v2 = Vp[TVt[:, 0]], Vp[TVt[:, 1]], Vp[TVt[:, 2]]
                    fn = np.cross(v1 - v0, v2 - v0); fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-7
                    sh = np.clip(min_sh + (1.15 - min_sh)*np.abs(np.dot(fn, ld_t)), min_sh, 1.15)
                    raw_t = np.array(tx_im, dtype=np.float32) if tx_im is not None else np.full((4, 4, 4), 140.0, dtype=np.float32)
                    tr_t = raw_t.copy(); tr_t[:, :, :3] = np.clip(((raw_t[:, :, :3]/255.0)**0.54)*255.0*1.16, 0, 255)
                    th_t, tw_t = tr_t.shape[:2]
                    for ti in range(len(TVt)):
                        i0, i1, i2 = TVt[ti]
                        x0, y0, z0 = sx[i0], sy[i0], sz[i0]
                        x1, y1, z1 = sx[i1], sy[i1], sz[i1]
                        x2, y2, z2 = sx[i2], sy[i2], sz[i2]
                        mnx, mxx = max(0, int(math.floor(min(x0, x1, x2)))), min(Wt - 1, int(math.ceil(max(x0, x1, x2))))
                        mny, mxy = max(0, int(math.floor(min(y0, y1, y2)))), min(Ht - 1, int(math.ceil(max(y0, y1, y2))))
                        if mnx > mxx or mny > mxy:
                            continue
                        dn = (y1 - y2)*(x0 - x2) + (x2 - x1)*(y0 - y2)
                        if abs(dn) < 1e-4:
                            continue
                        idn = 1.0/dn
                        xs_g = np.arange(mnx, mxx + 1, dtype=np.float32)[None, :] + 0.5
                        ys_g = np.arange(mny, mxy + 1, dtype=np.float32)[:, None] + 0.5
                        w0 = ((y1 - y2)*(xs_g - x2) + (x2 - x1)*(ys_g - y2))*idn
                        w1 = ((y2 - y0)*(xs_g - x2) + (x0 - x2)*(ys_g - y2))*idn
                        w2 = 1.0 - w0 - w1
                        ins = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4)
                        if not np.any(ins):
                            continue
                        zi = w0*z0 + w1*z1 + w2*z2
                        sz_sub = zbuf_t[mny:mxy+1, mnx:mxx+1]
                        mk = ins & (zi > sz_sub)
                        if not np.any(mk):
                            continue
                        j0, j1, j2 = TVTt[ti]
                        u = w0[mk]*VTt[j0, 0] + w1[mk]*VTt[j1, 0] + w2[mk]*VTt[j2, 0]
                        v = w0[mk]*VTt[j0, 1] + w1[mk]*VTt[j1, 1] + w2[mk]*VTt[j2, 1]
                        tx_i = np.clip((u % 1.0)*(tw_t - 1), 0, tw_t - 1).astype(np.int32)
                        ty_i = np.clip((1.0 - (v % 1.0))*(th_t - 1), 0, th_t - 1).astype(np.int32)
                        px_c = tr_t[ty_i, tx_i].copy()
                        opa = px_c[:, 3] > 45.0
                        if not np.any(opa):
                            continue
                        ys_i, xs_i = np.where(mk)
                        ys_i, xs_i = ys_i[opa], xs_i[opa]
                        sz_sub[ys_i, xs_i] = zi[mk][opa]
                        px_c = px_c[opa]
                        px_c[:, 0] = np.clip(px_c[:, 0]*sh[ti]*tint_t[0]*ptint[0], 0, 255)
                        px_c[:, 1] = np.clip(px_c[:, 1]*sh[ti]*tint_t[1]*ptint[1], 0, 255)
                        px_c[:, 2] = np.clip(px_c[:, 2]*sh[ti]*tint_t[2]*ptint[2], 0, 255)
                        px_c[:, 3] = 255.0
                        cbuf_t[mny + ys_i, mnx + xs_i] = px_c
                im_t = Image.fromarray(cbuf_t.astype(np.uint8), mode="RGBA").resize((out_sz, out_sz), Image.LANCZOS)
                if out_px > 0:
                    a_c = im_t.split()[3]
                    dil = a_c.filter(ImageFilter.MaxFilter(out_px*2 + 1))
                    oim = Image.new("RGBA", im_t.size, (10, 14, 14, 255))
                    oim.putalpha(dil)
                    im_t = Image.alpha_composite(oim, im_t)
                if g_shadow:
                    arr_t = np.array(im_t)
                    ys_nz, xs_nz = np.where(arr_t[:, :, 3] > 128)
                    if len(ys_nz):
                        yb = int(ys_nz.max())
                        nb = xs_nz[ys_nz >= yb - max(6, int((yb - ys_nz.min())*0.14))]
                        if len(nb):
                            cxs = int(0.5*(nb.min() + nb.max()))
                            rxs = max(14, int((nb.max() - nb.min())*0.58))
                            rys = max(7, int(rxs*0.44))
                            sh_im = Image.new("RGBA", im_t.size, (0, 0, 0, 0))
                            ImageDraw.Draw(sh_im).ellipse([cxs - rxs, yb - rys, cxs + rxs, min(out_sz - 1, yb + rys)], fill=(6, 10, 12, 145))
                            sh_im = sh_im.filter(ImageFilter.GaussianBlur(radius=4.5))
                            im_t = Image.alpha_composite(sh_im, im_t)
                return im_t

            def _add_blue_bowl_t(im_in, bx, by, rx_frac=0.056):
                sz_b = im_in.size[0]
                gl_b = Image.new("RGBA", im_in.size, (0, 0, 0, 0))
                gd_b = ImageDraw.Draw(gl_b)
                cx_b, cy_b = int(sz_b * bx), int(sz_b * by)
                rx_b = int(sz_b * rx_frac)
                ry_b = int(rx_b * 0.56)
                gd_b.ellipse([cx_b - int(rx_b*1.45), cy_b - int(ry_b*1.45), cx_b + int(rx_b*1.45), cy_b + int(ry_b*1.45)], fill=(25, 130, 255, 85))
                gd_b.ellipse([cx_b - rx_b, cy_b - ry_b, cx_b + rx_b, cy_b + ry_b], fill=(35, 165, 255, 225))
                gd_b.ellipse([cx_b - int(rx_b*0.58), cy_b - int(ry_b*0.58), cx_b + int(rx_b*0.58), cy_b + int(ry_b*0.58)], fill=(125, 232, 255, 245))
                gl_b = gl_b.filter(ImageFilter.GaussianBlur(radius=max(1.8, sz_b * 0.009)))
                return Image.alpha_composite(im_in, gl_b)

            tk = spec["trs_kind"]
            if tk in ("trap_cover_1x3", "trap_cover_3x1"):
                m_cov_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "Cube.014", 437)
                t_cov_t = _get_t_t("base_environment_kingswood_texture_assets_all.bundle", "KingswoodCoverTall_Detail")
                m_ch_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "MESH_Chalice", 350)
                m_gm_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "MESH_gems", 126)
                t_ch_t = _get_t_t("base_environment_kingswood_texture_assets_all.bundle", "KingswoodChalice_Albedo")
                # trap_cover_1x3 runs along Z in Hades II (screen `/`) -> local X=(-1,0,+1) in _render_trs_t!
                # trap_cover_3x1 runs along X in Hades II (screen `\`) -> local Z=(-1,0,+1) in _render_trs_t!
                offs_tc = [(-1.0, 0.0, 0.0), (0.0, 0.0, 0.0), (1.0, 0.0, 0.0)] if tk == "trap_cover_1x3" else [(0.0, 0.0, -1.0), (0.0, 0.0, 0.0), (0.0, 0.0, 1.0)]
                tc_parts = [(m_cov_t, t_cov_t, o_p, (100, 100, 100), (0, 0, 0, 1)) for o_p in offs_tc] + [
                    (m_ch_t, t_ch_t, (0.0, 2.02, 0.0), (0.022, 0.022, 0.022), (0, 0, 0, 1), (0.92, 1.04, 1.12)),
                    (m_gm_t, t_ch_t, (0.0, 2.02, 0.0), (0.022, 0.022, 0.022), (0, 0, 0, 1), (0.92, 1.04, 1.12)),
                ]
                im_trs = _add_blue_bowl_t(_render_trs_t(tc_parts, out_sz=spr_size, yaw_d=45.0, tint_t=tint), 0.50, 0.145, 0.055)
            elif tk == "plus_center_planter":
                m_cov_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "Cube.014", 437)
                t_cov_t = _get_t_t("base_environment_kingswood_texture_assets_all.bundle", "KingswoodCoverTall_Detail")
                m_ch_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "MESH_Chalice", 350)
                m_gm_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "MESH_gems", 126)
                t_ch_t = _get_t_t("base_environment_kingswood_texture_assets_all.bundle", "KingswoodChalice_Albedo")
                m_rs_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "MESH-RailingStraight", 174)
                t_rs_t = _get_t_t("base_environment_kingswood_texture_assets_all.bundle", "KingswoodRailing_Primary")
                m_gr_t = _get_m_t("base_prop_general_assets_all.bundle", "SM_Grass", 496)
                t_gr_t = _get_t_t("base_prop_kingswood_texture_assets_all.bundle", "KingswoodGrass_Albedo")
                m_bs_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "MESH_bush_big")
                t_bs_t = _get_t_t("base_prop_kingswood_texture_assets_all.bundle", "Kingswood_Bush_Primary")
                pl_parts = []
                for gx in (-1.0, 0.0, 1.0):
                    for gz in (-1.0, 0.0, 1.0):
                        pl_parts.append((m_cov_t, t_cov_t, (gx, 0.0, gz), (100, 100, 100), (0, 0, 0, 1)))
                pl_parts += [
                    (m_rs_t, t_rs_t, (0.0, 1.85, 1.42), (185, 85, 140), _q_yaw_t(0)),
                    (m_rs_t, t_rs_t, (0.0, 1.85, -1.42), (185, 85, 140), _q_yaw_t(180)),
                    (m_rs_t, t_rs_t, (1.42, 1.85, 0.0), (185, 85, 140), _q_yaw_t(90)),
                    (m_rs_t, t_rs_t, (-1.42, 1.85, 0.0), (185, 85, 140), _q_yaw_t(-90)),
                    (m_cov_t, t_cov_t, (1.38, 1.85, 1.38), (38, 42, 38), (0, 0, 0, 1)),
                    (m_cov_t, t_cov_t, (-1.38, 1.85, 1.38), (38, 42, 38), (0, 0, 0, 1)),
                    (m_cov_t, t_cov_t, (1.38, 1.85, -1.38), (38, 42, 38), (0, 0, 0, 1)),
                    (m_cov_t, t_cov_t, (-1.38, 1.85, -1.38), (38, 42, 38), (0, 0, 0, 1)),
                ]
                for gx in (-0.95, -0.48, 0.0, 0.48, 0.95):
                    for gz in (-0.95, -0.48, 0.0, 0.48, 0.95):
                        if abs(gx) < 0.35 and abs(gz) < 0.35:
                            continue
                        ang = ((gx * 73 + gz * 137) % 360)
                        pl_parts.append((m_bs_t, t_bs_t, (gx, 1.96, gz), (0.012, 0.011, 0.012), _q_yaw_t(ang), (0.48, 0.92, 0.52)))
                        pl_parts.append((m_gr_t, t_gr_t, (gx, 2.08, gz), (1.45, 2.25, 1.45), _q_yaw_t(ang + 35), (0.58, 1.12, 0.62)))
                pl_parts += [
                    (m_cov_t, t_cov_t, (0.0, 0.65, 0.0), (92, 100, 92), (0, 0, 0, 1)),
                    (m_ch_t, t_ch_t, (0.0, 2.66, 0.0), (0.025, 0.025, 0.025), (0, 0, 0, 1), (0.92, 1.04, 1.12)),
                    (m_gm_t, t_ch_t, (0.0, 2.66, 0.0), (0.025, 0.025, 0.025), (0, 0, 0, 1), (0.92, 1.04, 1.12)),
                ]
                im_trs = _add_blue_bowl_t(_render_trs_t(pl_parts, out_sz=spr_size, yaw_d=45.0, tint_t=tint), 0.50, 0.138, 0.056)
            elif tk == "corner_knight_shrine":
                m_pil_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "Cube.006", 385)
                t_pil_t = _get_t_t("base_environment_kingswood_texture_assets_all.bundle", "KingswoodPillarLarge_Albedo")
                m_ta_t = _get_m_t("base_prop_kingswood_assets_all.bundle", "MESH_Kingswood_Tile_Arch", 1128)
                t_ta_t = _get_t_t("base_prop_kingswood_texture_assets_all.bundle", "KingswoodArch_Primary")
                m_a1_t = _get_m_t("base_prop_general_assets_all.bundle", "Cone", pid=8378038643372181313)
                m_a2_t = _get_m_t("base_prop_general_assets_all.bundle", "Cone.001", pid=7776292817248634689)
                m_sp_t = _get_m_t("base_prop_general_assets_all.bundle", "Cylinder", pid=1236348081738204993)
                t_am_t = _get_t_t("base_prop_general_texture_assets_all.bundle", "_OLD_ManorArmorDisplay_Albedo")
                t_sp_t = _get_t_t("base_prop_general_texture_assets_all.bundle", "ManorArmorDisplaySpear_Primary")
                m_bs_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "MESH_bush_big")
                t_bs_t = _get_t_t("base_prop_kingswood_texture_assets_all.bundle", "Kingswood_Bush_Primary")
                q_kn = _q_yaw_t(-135.0)
                q_sp_h = _q_mul_t(_q_yaw_t(45.0), _q_axis_t(0, 0, 1, 90.0))
                sh_parts = [
                    (m_pil_t, t_pil_t, (0.0, 0.0, 0.0), (1.42, 1.00, 1.42), (0, 0, 0, 1)),
                    (m_ta_t, t_ta_t, (0.35, 2.55, -0.35), (1.18, 0.92, 1.18), _q_yaw_t(0), (0.86, 1.04, 0.84)),
                    (m_ta_t, t_ta_t, (-0.35, 2.55, 0.35), (1.18, 0.92, 1.18), _q_yaw_t(90), (0.86, 1.04, 0.84)),
                    _arm_part_t(m_a1_t, t_am_t, (-0.22, -1.04, 1.31), (1.22, 1.22, 1.22), (0.70, 0.0, 0.11, 0.70), (0.28, 4.72, 0.28), 0.32, q_kn, (0.98, 1.04, 1.00)),
                    _arm_part_t(m_a2_t, t_am_t, (-0.22, -1.04, -1.29), (-1.22, -1.22, -1.22), (0.0, 0.70, 0.70, -0.11), (0.28, 4.72, 0.28), 0.32, q_kn, (0.98, 1.04, 1.00)),
                    (m_sp_t, t_sp_t, (0.55, 4.18, 0.85), (0.44, 0.34, 0.44), q_sp_h, (1.02, 1.08, 1.04)),
                    (m_bs_t, t_bs_t, (-1.30, 0.15, 1.30), (0.017, 0.016, 0.017), _q_yaw_t(25), (0.62, 0.94, 0.66)),
                    (m_bs_t, t_bs_t, (1.30, 0.15, 1.30), (0.017, 0.016, 0.017), _q_yaw_t(-45), (0.62, 0.94, 0.66)),
                    (m_bs_t, t_bs_t, (0.00, 2.75, 1.40), (0.014, 0.013, 0.014), _q_yaw_t(15), (0.58, 0.96, 0.62)),
                ]
                im_trs = _render_trs_t(sh_parts, out_sz=spr_size, yaw_d=45.0, tint_t=tint)
            elif tk == "exit_wall_panel":
                m_wl_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "Wall_Full1", 792)
                t_wl_t = _get_t_t("base_environment_kingswood_texture_assets_all.bundle", "T_Kingswood_RockWall_Ruin_Albedo")
                m_bs_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "MESH_bush_big")
                t_bs_t = _get_t_t("base_prop_kingswood_texture_assets_all.bundle", "Kingswood_Bush_Primary")
                ew_parts = [
                    (m_wl_t, t_wl_t, (0.0, 0.0, 0.0), (1.0, 0.92, 1.0), (0, 0, 0, 1), (0.76, 0.88, 0.82)),
                    (m_bs_t, t_bs_t, (-2.6, 6.2, 0.65), (0.024, 0.022, 0.024), _q_yaw_t(15), (0.56, 0.92, 0.62)),
                    (m_bs_t, t_bs_t, (0.0, 6.4, 0.55), (0.028, 0.022, 0.024), _q_yaw_t(65), (0.56, 0.92, 0.62)),
                    (m_bs_t, t_bs_t, (2.6, 6.2, 0.65), (0.024, 0.022, 0.024), _q_yaw_t(-30), (0.56, 0.92, 0.62)),
                ]
                im_trs = _render_trs_t(ew_parts, out_sz=spr_size, yaw_d=-45.0, tint_t=tint, g_shadow=False)
            elif tk == "exit_wall_pier":
                m_wl_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "Wall_Full1", 792)
                t_wl_t = _get_t_t("base_environment_kingswood_texture_assets_all.bundle", "T_Kingswood_RockWall_Ruin_Albedo")
                m_pl_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "Cube.006", 385)
                t_pil_t = _get_t_t("base_environment_kingswood_texture_assets_all.bundle", "KingswoodPillarLarge_Albedo")
                m_bs_t = _get_m_t("base_environment_kingswood_assets_all.bundle", "MESH_bush_big")
                t_bs_t = _get_t_t("base_prop_kingswood_texture_assets_all.bundle", "Kingswood_Bush_Primary")
                # Authentic mossy Kingswood fortress pier: solid Wall_Full1 + carved Celtic Cube.006 buttress + overhanging ivy!
                ep_parts = [
                    (m_wl_t, t_wl_t, (0.0, 0.0, 0.0), (0.64, 0.90, 1.15), (0, 0, 0, 1), (0.76, 0.88, 0.82)),
                    (m_pl_t, t_pil_t, (0.0, -6.15, 0.88), (1.35, 1.95, 1.35), (0, 0, 0, 1), (0.82, 0.94, 0.86)),
                    (m_pl_t, t_pil_t, (0.0, -0.35, 0.88), (1.28, 1.95, 1.28), (0, 0, 0, 1), (0.80, 0.92, 0.84)),
                    (m_bs_t, t_bs_t, (-1.2, 6.1, 0.95), (0.026, 0.022, 0.026), _q_yaw_t(25), (0.56, 0.92, 0.62)),
                    (m_bs_t, t_bs_t, (1.2, 6.2, 0.95), (0.026, 0.022, 0.026), _q_yaw_t(-45), (0.56, 0.92, 0.62)),
                    (m_bs_t, t_bs_t, (0.0, 5.8, 1.75), (0.022, 0.018, 0.022), _q_yaw_t(75), (0.54, 0.90, 0.60)),
                ]
                im_trs = _render_trs_t(ep_parts, out_sz=spr_size, yaw_d=-45.0, tint_t=tint, g_shadow=False)
            elif tk in ("wall_arch_ne", "wall_arch_nw"):
                m_ta_t = _get_m_t("base_prop_kingswood_assets_all.bundle", "MESH_Kingswood_Tile_Arch", 1128)
                t_ta_t = _get_t_t("base_prop_kingswood_texture_assets_all.bundle", "KingswoodArch_Primary")
                q_wa = _q_yaw_t(90) if tk == "wall_arch_ne" else _q_yaw_t(0)
                im_trs = _render_trs_t([(m_ta_t, t_ta_t, (0, 0, 0), (1.0, 0.95, 1.0), q_wa, (0.86, 1.04, 0.86))], out_sz=spr_size, yaw_d=45.0, tint_t=tint, g_shadow=False)
            elif tk == "practice_dummy":
                m_dbod = _get_m_t("base_leftovers_model_assets_all.bundle", "PracticeDummy_Body", pid=-2205898665333615752)
                m_dbas = _get_m_t("base_leftovers_model_assets_all.bundle", "PracticeDummy_Base", pid=4169195530056700792)
                t_dum = _get_t_t("base_leftovers_texture_assets_all.bundle", "Dummy_Primary")
                im_trs = _render_trs_t([
                    (m_dbas, t_dum, (0, 0, 0), (1, 1, 1), (0, 0, 0, 1)),
                    (m_dbod, t_dum, (0, 0, 0), (1, 1, 1), (0, 0, 0, 1)),
                ], out_sz=spr_size, yaw_d=45.0, tint_t=tint, g_shadow=True, out_px=2, min_sh=0.58)
                # Subtle mystical violet-blue chest glow matching SWORN's Practice Dummy!
                d_gl = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                dgd = ImageDraw.Draw(d_gl)
                rs_d = spr_size / 240.0
                dgd.ellipse([int(92*rs_d), int(76*rs_d), int(148*rs_d), int(134*rs_d)], fill=(125, 115, 255, 78))
                dgd.ellipse([int(108*rs_d), int(92*rs_d), int(132*rs_d), int(116*rs_d)], fill=(230, 238, 255, 195))
                im_trs = Image.alpha_composite(im_trs, d_gl.filter(ImageFilter.GaussianBlur(radius=3.5 * rs_d)))
            elif tk == "dummy_ring":
                m_dr4 = _get_m_t("base_prop_general_assets_all.bundle", "Cylinder.004", pid=-2379269589654533679)
                m_dr5 = _get_m_t("base_prop_general_assets_all.bundle", "Cylinder.005", pid=3059256251019528657)
                t_dr = _get_t_t("base_prop_general_texture_assets_all.bundle", "T_ShopDummyRing")
                t_sw = _get_t_t("base_prop_kingswood_texture_assets_all.bundle", "T_HubWallStone_Albedo")
                dr_arr = np.array(t_dr, dtype=np.float32) if t_dr is not None else np.full((64, 64, 4), 24.0, dtype=np.float32)
                lum_dr = dr_arr[:, :, :3].mean(axis=2)
                noise_dr = np.clip((lum_dr - float(lum_dr.mean())) * 1.4, -22.0, 22.0)
                sand_arr = np.zeros_like(dr_arr)
                sand_arr[:, :, 0] = np.clip(62.0 + noise_dr * 0.9, 18.0, 125.0)
                sand_arr[:, :, 1] = np.clip(42.0 + noise_dr * 0.7, 14.0, 95.0)
                sand_arr[:, :, 2] = np.clip(28.0 + noise_dr * 0.5, 10.0, 72.0)
                sand_arr[:, :, 3] = 255.0
                t_sand = Image.fromarray(sand_arr.astype(np.uint8), mode="RGBA")
                im_trs = _render_trs_t([
                    (m_dr5, t_sw, (0, 0, 0), (5000, 5000, 5000), _q_yaw_t(180), (0.74, 0.78, 0.88)),
                    (m_dr4, t_sand, (0, 0.465, 0), (4320, 5154, 4320), _q_yaw_t(180), (0.98, 0.92, 0.84)),
                ], out_sz=spr_size, yaw_d=45.0, tint_t=(0.94, 0.92, 0.92), g_shadow=False, out_px=2, min_sh=0.72)
                # Subtle mystical blue-violet center glow under Practice Dummy feet
                rs_r = spr_size / 320.0
                r_gl = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                rgd = ImageDraw.Draw(r_gl)
                rgd.ellipse([int(106*rs_r), int(126*rs_r), int(214*rs_r), int(182*rs_r)], fill=(95, 120, 255, 76))
                rgd.ellipse([int(134*rs_r), int(140*rs_r), int(186*rs_r), int(168*rs_r)], fill=(155, 185, 255, 95))
                im_trs = Image.alpha_composite(im_trs, r_gl.filter(ImageFilter.GaussianBlur(radius=9.0 * rs_r)))
            elif tk == "shop_basalt":
                m_bas = _get_m_t("base_prop_general_assets_all.bundle", "Cylinder", 936)
                t_bas = _get_t_t("base_prop_general_texture_assets_all.bundle", "T_ShopBasalt_Albedo")
                im_trs = _render_trs_t([(m_bas, t_bas, (0, 0, 0), (1.18, 0.36, 1.18), (0, 0, 0, 1))], out_sz=spr_size, yaw_d=45.0, tint_t=tint, g_shadow=True, out_px=2, min_sh=0.52)
            elif tk in ("rest_stonewall_nw", "rest_stonewall_ne"):
                m_sw = _get_m_t("base_prop_kingswood_assets_all.bundle", "testwall", pid=-8398695501675969847)
                t_sw = _get_t_t("base_prop_kingswood_texture_assets_all.bundle", "T_HubWallStone_Albedo")
                yd_sw = 45.0 if tk == "rest_stonewall_nw" else -45.0
                im_trs = _render_trs_t([(m_sw, t_sw, (0, 0, 0), (1, 1, 1), (0, 0, 0, 1))], out_sz=spr_size, yaw_d=yd_sw, tint_t=tint, g_shadow=False, out_px=2, min_sh=0.58)
            elif tk == "rest_long_grass":
                m_gr = _get_m_t("base_prop_general_assets_all.bundle", "SM_Grass", 496)
                t_gr = _get_t_t("base_prop_kingswood_texture_assets_all.bundle", "KingswoodGrass_Albedo")
                lg_parts = []
                for gx, gz, scy, ang in [
                    (-0.42, -0.25, 2.3, 15), (0.0, -0.35, 2.6, 55), (0.45, -0.20, 2.2, 95),
                    (-0.55, 0.15, 2.5, 140), (-0.12, 0.10, 2.8, 25), (0.28, 0.15, 2.4, 70),
                    (0.58, 0.22, 2.1, 115), (-0.25, 0.42, 2.2, 175), (0.18, 0.40, 2.3, 210),
                ]:
                    lg_parts.append((m_gr, t_gr, (gx, 0.0, gz), (1.35, scy, 1.35), _q_yaw_t(ang), (0.50, 0.92, 0.78)))
                im_trs = _render_trs_t(lg_parts, out_sz=spr_size, yaw_d=45.0, tint_t=tint, g_shadow=False, out_px=1, min_sh=0.72)
            elif tk == "rest_basalt":
                m_bas = _get_m_t("base_prop_general_assets_all.bundle", "Cylinder", 936)
                t_bas = _get_t_t("base_prop_kingswood_texture_assets_all.bundle", "T_Kingswood_Basalt_Albedo")
                im_trs = _render_trs_t([(m_bas, t_bas, (0, 0, 0), (1.15, 0.50, 1.15), (0, 0, 0, 1))], out_sz=spr_size, yaw_d=45.0, tint_t=tint, g_shadow=True, out_px=2, min_sh=0.52)
            elif tk == "rest_mantlet":
                m_ml = _get_m_t("base_environment_cornucopia_assets_all.bundle", "MESH_Manlet_1pike_Large", pid=-4345220600174849726)
                m_mm = _get_m_t("base_environment_cornucopia_assets_all.bundle", "MESH_Manlet_1pike_Med", pid=-5827252558448064436)
                m_ms = _get_m_t("base_environment_cornucopia_assets_all.bundle", "MESH_Manlet_1pike_small", pid=2562672582224630183)
                t_man = _get_t_t("base_prop_cornucopia_texture_assets_all.bundle", "T_Cornwall_ExitMantlet")
                mt_parts = [
                    (m_ms, t_man, (-0.95, 0.0,  0.12), (1.0, 0.92, 1.0), _q_yaw_t(12)),
                    (m_ml, t_man, (-0.60, 0.0, -0.05), (1.0, 1.08, 1.0), _q_yaw_t(-4)),
                    (m_mm, t_man, (-0.28, 0.0,  0.18), (1.0, 1.00, 1.0), _q_yaw_t(15)),
                    (m_ml, t_man, ( 0.02, 0.0, -0.08), (1.0, 1.14, 1.0), _q_yaw_t(5)),
                    (m_ms, t_man, ( 0.34, 0.0,  0.16), (1.0, 0.96, 1.0), _q_yaw_t(-14)),
                    (m_ml, t_man, ( 0.62, 0.0, -0.04), (1.0, 1.05, 1.0), _q_yaw_t(8)),
                    (m_mm, t_man, ( 0.96, 0.0,  0.12), (1.0, 0.95, 1.0), _q_yaw_t(-18)),
                ]
                im_trs = _render_trs_t(mt_parts, out_sz=spr_size, yaw_d=-45.0, tint_t=tint, g_shadow=True, out_px=2, min_sh=0.58)
            else:
                im_trs = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
            im_trs.save(sprite_out_dir / f"{obs_name}.png")
        elif spec.get("composite_parts"):
            # Multi-bundle composite prop rendered in a single shared depth buffer (e.g., CoverTallStone, CoverSkull, CoverTallArch)
            c_parts = []
            for p_mb, p_mn, p_mv, p_tb, p_tn, p_off, p_sc in spec["composite_parts"]:
                pm_env = load_b(p_mb)
                pt_env = load_b(p_tb)
                _, pm_o = _find_exact_asset(pm_env, "Mesh", p_mn, p_mv) if pm_env else (None, None)
                _, pt_o = _find_exact_asset(pt_env, "Texture2D", p_tn) if pt_env else (None, None)
                pt_im = pt_o.read().image if pt_o is not None else tex_img
                if pm_o is not None:
                    c_parts.append((pm_o, pt_im, p_off, p_sc))
            im = render_multi_mesh_isometric_sprite(
                c_parts,
                out_size=spr_size,
                yaw_deg=float(spec.get("yaw_deg", 45.0)),
                pitch_deg=float(spec.get("pitch_deg", 30.0)),
                tint_rgb=tint,
                outline_px=int(spec.get("outline_px", 2)),
                ground_shadow=bool(spec.get("ground_shadow", True)),
                min_shade=float(spec.get("min_shade", 0.58)),
                x_rot_deg=float(spec.get("x_rot_deg", 0.0)),
            )
            if spec.get("blue_bowl_glow"):
                bx, by = spec["blue_bowl_glow"]
                glow = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                gd = ImageDraw.Draw(glow)
                cx_g, cy_g = int(spr_size * float(bx)), int(spr_size * float(by))
                rs = spr_size / 256.0
                for rad, cg in [(int(20 * rs), (20, 145, 255, 92)), (int(11 * rs), (55, 210, 255, 190)), (int(6 * rs), (185, 248, 255, 242))]:
                    gd.ellipse([cx_g - rad, cy_g - int(rad * 0.65), cx_g + rad, cy_g + int(rad * 0.65)], fill=cg)
                glow = glow.filter(ImageFilter.GaussianBlur(radius=3.0 * rs))
                im = Image.alpha_composite(im, glow)
            if spec.get("gold_pedestal_glow"):
                gx, gy = spec["gold_pedestal_glow"]
                glow = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                gd = ImageDraw.Draw(glow)
                cx_g, cy_g = int(spr_size * float(gx)), int(spr_size * float(gy))
                rs = spr_size / 240.0
                gd.ellipse([cx_g - int(30 * rs), cy_g - int(15 * rs), cx_g + int(30 * rs), cy_g + int(15 * rs)], fill=(255, 215, 95, 95))
                gd.ellipse([cx_g - int(16 * rs), cy_g - int(8 * rs), cx_g + int(16 * rs), cy_g + int(8 * rs)], fill=(255, 242, 175, 155))
                glow = glow.filter(ImageFilter.GaussianBlur(radius=4.0 * rs))
                im = Image.alpha_composite(im, glow)
            im.save(sprite_out_dir / f"{obs_name}.png")
        elif spec.get("extra_mesh_exact"):
            # Combined multi-mesh prop rendered in a single shared depth buffer (e.g., CannisPillar+Growth, Sunstone+Center)
            _, em_obj = _find_exact_asset(m_env, "Mesh", spec["extra_mesh_exact"], spec.get("extra_mesh_verts")) if m_env else (None, None)
            im = render_multi_mesh_isometric_sprite(
                [
                    (mesh_obj, tex_img, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)),
                    (em_obj, tex_img, (0.0, 0.0, 0.0), (1.0, 1.0, 1.0)),
                ],
                out_size=spr_size,
                yaw_deg=float(spec.get("yaw_deg", 45.0)),
                pitch_deg=float(spec.get("pitch_deg", 30.0)),
                tint_rgb=tint,
                outline_px=int(spec.get("outline_px", 2)),
                ground_shadow=bool(spec.get("ground_shadow", True)),
                min_shade=float(spec.get("min_shade", 0.55)),
                x_rot_deg=float(spec.get("x_rot_deg", 0.0)),
            )
            im.save(sprite_out_dir / f"{obs_name}.png")
        elif spec.get("chalice_mesh_exact"):
            # Authentic SWORN Cover Pillar (Cube.016) + glowing blue MESH_Chalice seated cleanly on top!
            cov_im = render_isometric_sprite(
                mesh_obj,
                tex_img,
                out_size=spr_size,
                yaw_deg=float(spec.get("yaw_deg", 45.0)),
                tint_rgb=tint,
                gamma=0.58,
            )
            cm_env = load_b(spec["chalice_mesh_bundle"])
            ct_env = load_b(spec["chalice_tex_bundle"])
            _, ch_m = _find_exact_asset(cm_env, "Mesh", spec["chalice_mesh_exact"], spec.get("chalice_mesh_verts")) if cm_env else (None, None)
            _, ch_t = _find_exact_asset(ct_env, "Texture2D", spec["chalice_tex_exact"]) if ct_env else (None, None)
            ch_img = ch_t.read().image if ch_t is not None else None
            canvas = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
            canvas.alpha_composite(cov_im.resize((int(spr_size * 0.92), int(spr_size * 0.92)), Image.LANCZOS), (int(spr_size * 0.04), int(spr_size * 0.08)))
            if ch_m is not None:
                ch_sz = int(spr_size * 0.46)
                ch_im = render_isometric_sprite(ch_m, ch_img, out_size=ch_sz, yaw_deg=45.0, tint_rgb=(0.82, 0.96, 1.06), gamma=0.55, ground_shadow=False)
                canvas.alpha_composite(ch_im, ((spr_size - ch_sz) // 2, int(spr_size * 0.01)))
                glow = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                gd = ImageDraw.Draw(glow)
                cx_g, cy_g = spr_size // 2, int(spr_size * 0.16)
                rs = spr_size / 256.0
                for rad, cg in [(int(22 * rs), (20, 145, 255, 85)), (int(13 * rs), (55, 205, 255, 175)), (int(7 * rs), (175, 245, 255, 240))]:
                    gd.ellipse([cx_g - rad, cy_g - int(rad * 0.75), cx_g + rad, cy_g + int(rad * 0.75)], fill=cg)
                glow = glow.filter(ImageFilter.GaussianBlur(radius=3.5 * rs))
                canvas = Image.alpha_composite(canvas, glow)
            canvas.save(sprite_out_dir / f"{obs_name}.png")
        elif spec.get("chalice_only"):
            # Standalone elevated blue brazier chalice perched on perimeter & between-exit stone piers!
            im = render_isometric_sprite(
                mesh_obj, tex_img, out_size=spr_size, yaw_deg=float(spec.get("yaw_deg", 45.0)),
                tint_rgb=tint, gamma=0.55, ground_shadow=True,
            )
            glow = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
            gd = ImageDraw.Draw(glow)
            cx_g, cy_g = spr_size // 2, int(spr_size * 0.28)
            rs = spr_size / 192.0
            for rad, cg in [(int(28 * rs), (20, 145, 255, 95)), (int(16 * rs), (55, 210, 255, 195)), (int(8 * rs), (185, 248, 255, 245))]:
                gd.ellipse([cx_g - rad, cy_g - int(rad * 0.68), cx_g + rad, cy_g + int(rad * 0.68)], fill=cg)
            glow = glow.filter(ImageFilter.GaussianBlur(radius=3.5 * rs))
            im = Image.alpha_composite(im, glow)
            im.save(sprite_out_dir / f"{obs_name}.png")
        elif spec.get("texture_card") and tex_img is not None:
            # Soft dark silhouetted overhanging foreground leaf canopy (KingswoodTreeTop_Alpha)
            card = tex_img.convert("RGBA").resize((spr_size, spr_size), Image.LANCZOS)
            arr = np.array(card, dtype=np.float32)
            # Use luminance or alpha as leaf mask; darken into rich shadowy teal-black silhouette
            a_ch = arr[:, :, 3]
            if a_ch.min() > 240:
                lum = arr[:, :, :3].mean(axis=2)
                a_ch = np.clip((lum - 18.0) * 1.4, 0, 255)
            arr[:, :, 0] = np.clip(arr[:, :, 0] * tint[0], 0, 255)
            arr[:, :, 1] = np.clip(arr[:, :, 1] * tint[1], 0, 255)
            arr[:, :, 2] = np.clip(arr[:, :, 2] * tint[2], 0, 255)
            arr[:, :, 3] = np.clip(a_ch * 0.88, 0, 255)
            out_card = Image.fromarray(arr.astype(np.uint8), mode="RGBA").filter(ImageFilter.GaussianBlur(radius=1.8))
            out_card.save(sprite_out_dir / f"{obs_name}.png")
        else:
            im = render_isometric_sprite(
                mesh_obj,
                tex_img,
                out_size=spr_size,
                yaw_deg=float(spec.get("yaw_deg", 45.0)),
                tint_rgb=tint,
                outline_px=int(spec.get("outline_px", 2)),
                brazier_glow=bool(spec.get("brazier_glow", False)),
                ground_shadow=bool(spec.get("ground_shadow", True)),
                min_shade=float(spec.get("min_shade", 0.55)),
            )
            if spec.get("warm_brazier_glow"):
                fl = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                fd = ImageDraw.Draw(fl)
                cx_f, cy_f = spr_size // 2, int(spr_size * 0.30)
                rf = int(spr_size * 0.12)
                fd.ellipse([cx_f - rf, cy_f - rf, cx_f + rf, cy_f + rf], fill=(255, 115, 25, 140))
                rc = int(spr_size * 0.065)
                fd.ellipse([cx_f - rc, cy_f - rc, cx_f + rc, cy_f + rc], fill=(255, 228, 115, 225))
                fl = fl.filter(ImageFilter.GaussianBlur(radius=spr_size * 0.02))
                im = Image.alpha_composite(im, fl)
            if spec.get("qb_egg_glow"):
                eg = Image.new("RGBA", (spr_size, spr_size), (0, 0, 0, 0))
                ed = ImageDraw.Draw(eg)
                cx_e, cy_e = spr_size // 2, int(spr_size * 0.44)
                re = int(spr_size * 0.24)
                ed.ellipse([cx_e - re, cy_e - re, cx_e + re, cy_e + re], fill=(70, 235, 115, 68))
                rc = int(spr_size * 0.11)
                ed.ellipse([cx_e - rc, cy_e - rc, cx_e + rc, cy_e + rc], fill=(165, 255, 155, 95))
                eg = eg.filter(ImageFilter.GaussianBlur(radius=spr_size * 0.035))
                im = Image.alpha_composite(im, eg)
            im.save(sprite_out_dir / f"{obs_name}.png")
            if spec["category"] == "destructible":
                # Also render gleaming gold-urn variant at EXACT same mesh anchor/OffsetY so BaseBreakable gold swaps NEVER shift position!
                im_gold = render_isometric_sprite(
                    mesh_obj,
                    tex_img,
                    out_size=spr_size,
                    yaw_deg=float(spec.get("yaw_deg", 45.0)),
                    tint_rgb=(1.48, 1.18, 0.42),
                    gamma=0.46,
                    brightness=1.32,
                    outline_px=int(spec.get("outline_px", 2)),
                    emissive_glow=(255, 215, 70, 95),
                    ground_shadow=bool(spec.get("ground_shadow", True)),
                    min_shade=0.66,
                )
                im_gold.save(sprite_out_dir / f"{obs_name}_Gold.png")

        entry = {
            "sworn_key": key,
            "sworn_source_bundle": spec["mesh_bundle"],
            "sworn_mesh_name": mesh_name or "",
            "sworn_tex_name": tex_name or "",
            "category": spec["category"],
            "hades2_obstacle_name": obs_name,
            "hades2_animation_name": anim_name,
            "extra_animations": spec.get("extra_animations", []),
            "lua_obstacle_data": spec.get("lua_obstacle_data"),
            "pkg_name": pkg_name,
            "tileset_name": tileset_name,
            "stops_units": spec["stops_units"],
            "stops_projectiles": spec["stops_projectiles"],
            "tallness": spec["tallness"],
            "footprint_radius": spec["footprint_radius"],
            "anim_scale": spec.get("anim_scale", 1.15),
            "anim_offset_y": spec.get("anim_offset_y", -90),
            "animated_frames": int(spec.get("animated_frames", 1)),
            "play_speed": int(spec.get("play_speed", 14)),
            "reused_from_existing": was_registered,
            "managed_by_map_skill": True,
        }
        objs_reg[key] = entry
        if was_registered:
            reused.append(key)
        else:
            created.append(key)

    # Generate seamlessly looping SWORN animated water caustics & waterfall cascades under Tilesets\<Biome>\Water
    water_obs_blocks, water_anim_blocks = ([], [])
    if generate_water:
        if sprite_out_dir.parent.parent.name == "Tilesets":
            staging_root = sprite_out_dir.parent.parent.parent
        elif sprite_out_dir.parent.name == "SwornMaps":
            staging_root = sprite_out_dir.parent.parent
        else:
            staging_root = sprite_out_dir.parent
        water_obs_blocks, water_anim_blocks = generate_animated_water_assets(sworn_dir, staging_root, pkg_name, tileset_name=tileset_name)

    if write_registry:
        registry_path.parent.mkdir(parents=True, exist_ok=True)
        registry_path.write_text(json.dumps(reg, indent=2) + "\n", encoding="utf-8")

    # Emit deterministic SJSON templates & Lua ObstacleData for all registered map objects
    if sjson_out_dir is not None and lua_out_path is not None:
        _write_map_objects_sjson_and_lua(
            objs_reg, sjson_out_dir, lua_out_path,
            extra_obs_blocks=water_obs_blocks, extra_anim_blocks=water_anim_blocks,
            tileset_name=tileset_name,
        )
    print(f"[resolve_map_objects] Resolved {len(needed_keys)} object types: reused={len(reused)}, created={len(created)}")
    if created:
        print("  Created & registered:", created)
    return reg


def _write_map_objects_sjson_and_lua(
    objs_reg: dict,
    sjson_out_dir: Path,
    lua_out_path: Path,
    extra_obs_blocks: list[str] | None = None,
    extra_anim_blocks: list[str] | None = None,
    tileset_name: str = "Wirral",
):
    obs_blocks = list(extra_obs_blocks or [])
    unit_blocks = []
    proj_blocks = []
    anim_blocks = list(extra_anim_blocks or [])

    for key in sorted(objs_reg.keys()):
        e = objs_reg[key]
        cat = e["category"]
        if cat == "terrain":
            continue
        # Never re-emit pre-existing mod objects already defined in other SJSON files
        if not e.get("managed_by_map_skill", False):
            continue
        obs_name = e["hades2_obstacle_name"]
        anim_name = e["hades2_animation_name"]
        r = float(e.get("footprint_radius", 70.0))
        ry = round(r * 0.5, 1)
        tall = float(e.get("tallness", 200.0))

        if cat == "exit_door":
            obs_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}"
\t\t\tInheritFrom = "1_BaseInvulnerableImpassableObstacle"
\t\t\tDisplayInEditor = true
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "{obs_name}_Locked"
\t\t\t\tStopsLight = false
\t\t\t\tTallness = {tall:.1f}
\t\t\t\tExtentScale = 1.65
\t\t\t\tInteract = {{
\t\t\t\t\tDistance = 185.0
\t\t\t\t}}
\t\t\t\tOffset = {{ X = 0 Y = 0 }}
\t\t\t\tPoints = [
\t\t\t\t\t{{ X = -96 Y = -25 }}
\t\t\t\t\t{{ X = 68 Y = 57 }}
\t\t\t\t\t{{ X = 97 Y = 38 }}
\t\t\t\t\t{{ X = -63 Y = -42 }}
\t\t\t\t]
\t\t\t}}
\t\t}}""")
            for state in ("Locked", "Unlocked"):
                anim_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}_{state}"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}_{state}"
\t\t\tType = "Constant"
\t\t\tScale = {float(e.get("anim_scale", 1.35)):.2f}
\t\t\tOffsetY = {int(e.get("anim_offset_y", -115))}
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Isometric"
\t\t}}""")
            anim_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}_Open"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}_Open\\\\{obs_name}_Open"
\t\t\tNumFrames = 8
\t\t\tStartFrame = 1
\t\t\tEndFrame = 8
\t\t\tHoldLastFrame = true
\t\t\tPlaySpeed = 16
\t\t\tScale = {float(e.get("anim_scale", 1.35)):.2f}
\t\t\tOffsetY = {int(e.get("anim_offset_y", -115))}
\t\t\tSound = "/SFX/StyxWingDoorOpenSFX"
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Isometric"
\t\t}}""")
        elif cat == "purge_altar":
            obs_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}"
\t\t\tInheritFrom = "1_BaseGameplayStanding"
\t\t\tDisplayInEditor = true
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "{anim_name}"
\t\t\t\tStopsUnits = true
\t\t\t\tStopsProjectiles = true
\t\t\t\tStopsDrags = true
\t\t\t\tStopsLight = false
\t\t\t\tTallness = {tall:.1f}
\t\t\t\tInteract = {{
\t\t\t\t\tDistance = 240.0
\t\t\t\t\tDistanceZ = 120.0
\t\t\t\t\tMaxZ = 9999.0
\t\t\t\t\tOffsetX = 0.0
\t\t\t\t\tOffsetY = 20.0
\t\t\t\t}}
\t\t\t\tOffset = {{ X = 0 Y = 0 }}
\t\t\t\tPoints = [
\t\t\t\t\t{{ X = 0 Y = {ry} }}
\t\t\t\t\t{{ X = {r:.1f} Y = 0 }}
\t\t\t\t\t{{ X = 0 Y = -{ry} }}
\t\t\t\t\t{{ X = -{r:.1f} Y = 0 }}
\t\t\t\t]
\t\t\t}}
\t\t}}""")
            anim_blocks.append(f"""\t\t{{
\t\t\tName = "{anim_name}"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}"
\t\t\tType = "Constant"
\t\t\tScale = {float(e.get("anim_scale", 1.48)):.2f}
\t\t\tOffsetY = {int(e.get("anim_offset_y", -118))}
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Isometric"
\t\t}}""")
        elif cat == "health_fountain":
            obs_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}"
\t\t\tInheritFrom = "HealthFountain"
\t\t\tDisplayInEditor = true
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "{obs_name}_Full"
\t\t\t\tUsing = [
\t\t\t\t\t{{ Name = "{obs_name}_Empty" }}
\t\t\t\t]
\t\t\t\tTallness = {tall:.1f}
\t\t\t\tOffset = {{ X = 0 Y = 0 }}
\t\t\t\tPoints = [
\t\t\t\t\t{{ X = 0 Y = {ry} }}
\t\t\t\t\t{{ X = {r:.1f} Y = 0 }}
\t\t\t\t\t{{ X = 0 Y = -{ry} }}
\t\t\t\t\t{{ X = -{r:.1f} Y = 0 }}
\t\t\t\t]
\t\t\t}}
\t\t}}""")
            sc_hf = float(e.get("anim_scale", 1.36))
            off_hf = int(e.get("anim_offset_y", -58))
            for st in ("Full", "Empty"):
                anim_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}_{st}"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}_{st}"
\t\t\tType = "Constant"
\t\t\tScale = {sc_hf:.2f}
\t\t\tOffsetY = {off_hf}
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Isometric"
\t\t}}""")
        elif cat == "trap":
            unit_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}"
\t\t\tInheritFrom = "SpikeTrap"
\t\t\tDisplayInEditor = true
\t\t\tPathfindersPreferAvoid = true
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "{obs_name}_Idle"
\t\t\t\tScale = 1.0
\t\t\t\tTallness = {tall:.1f}
\t\t\t\tPoints = [
\t\t\t\t\t{{ X = {r:.1f} Y = 0 }}
\t\t\t\t\t{{ X = 0 Y = -{ry} }}
\t\t\t\t\t{{ X = -{r:.1f} Y = 0 }}
\t\t\t\t\t{{ X = 0 Y = {ry} }}
\t\t\t\t\t{{ X = {r:.1f} Y = 0 }}
\t\t\t\t]
\t\t\t}}
\t\t}}""")
            proj_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}_Proj"
\t\t\tInheritFrom = "SpikeTrapWeapon"
\t\t\tDetonateFx = "{obs_name}_Fired"
\t\t\tDamage = 15
\t\t\tDamageRadius = 185.0
\t\t\tDamageRadiusScaleY = 0.50
\t\t\tAffectsSelf = false
\t\t\tAffectsFriends = true
\t\t}}""")
            sc_tr = float(e.get("anim_scale", 2.38))
            for state, extra_lines in [
                ("Idle", '\t\t\tSortMode = "Id"\n'),
                ("PreFire", '\t\t\tSortMode = "Id"\n'),
                ("Fired", '\t\t\tGroupName = "Standing"\n\t\t\tDuration = 0.40\n\t\t\tSortMode = "FromParent"\n'),
                ("Pressed", '\t\t\tSortMode = "Id"\n'),
            ]:
                anim_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}_{state}"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}_{state}"
\t\t\tType = "Constant"
\t\t\tScale = {sc_tr:.2f}
\t\t\tOffsetY = {int(e.get("anim_offset_y", 0))}
\t\t\tAngleFromOwner = "Ignore"
\t\t\tScaleFromOwner = "Ignore"
\t\t\tUseOwnAngle = false
{extra_lines}\t\t\tAmbient = 0.0
\t\t}}""")
        elif cat == "explosive_barrel":
            unit_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}"
\t\t\tInheritFrom = "FireBarrel"
\t\t\tDisplayInEditor = true
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "{obs_name}_Idle"
\t\t\t\tTallness = {tall:.1f}
\t\t\t}}
\t\t}}""")
            sc_eb = float(e.get("anim_scale", 0.72))
            off_eb = int(e.get("anim_offset_y", -44))
            anim_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}_Idle"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}_Idle"
\t\t\tType = "Constant"
\t\t\tScale = {sc_eb:.2f}
\t\t\tOffsetY = {off_eb}
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Isometric"
\t\t}}""")
            anim_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}_Lit"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}_Lit"
\t\t\tType = "Constant"
\t\t\tScale = {sc_eb * 1.06:.2f}
\t\t\tOffsetY = {off_eb}
\t\t\tSound = "/SFX/BombFusePreExplode"
\t\t\tStopSoundOnFinishFade = 0.2
\t\t\tDuration = 3.0
\t\t\tShakeDistance = 1.0
\t\t\tShakeSpeed = 150.0
\t\t\tChildAnimation = "FireBarrelLitFx"
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Isometric"
\t\t}}""")
        elif cat == "arrow_trap":
            unit_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}"
\t\t\tInheritFrom = "SpikeTrap"
\t\t\tDisplayInEditor = true
\t\t\tPathfindersPreferAvoid = true
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "{obs_name}_Idle"
\t\t\t\tScale = 1.0
\t\t\t\tTallness = {tall:.1f}
\t\t\t\tPoints = [
\t\t\t\t\t{{ X = {r:.1f} Y = 0 }}
\t\t\t\t\t{{ X = 0 Y = -{ry} }}
\t\t\t\t\t{{ X = -{r:.1f} Y = 0 }}
\t\t\t\t\t{{ X = 0 Y = {ry} }}
\t\t\t\t\t{{ X = {r:.1f} Y = 0 }}
\t\t\t\t]
\t\t\t}}
\t\t}}""")
            proj_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}_Proj"
\t\t\tInheritFrom = "1_BaseTrapProjectile"
\t\t\tType = "STRAIGHT"
\t\t\tSpeed = 1050.0
\t\t\tRange = 1350.0
\t\t\tFuse = 2.5
\t\t\tDamage = 14
\t\t\tDamageRadius = 0
\t\t\tUseRadialImpact = false
\t\t\tAffectsSelf = false
\t\t\tAffectsFriends = true
\t\t\tAffectsEnemies = true
\t\t\tDetonateAtTarget = false
\t\t\tDetonateOnImpact = true
\t\t\tCheckObstacleImpact = true
\t\t\tCheckUnitImpact = true
\t\t\tObstacleCollisionCheck = "PolygonContainsPoint"
\t\t\tUnlimitedUnitPenetration = false
\t\t\tUnlimitedObstaclePenetration = false
\t\t\tNumPenetrations = 0
\t\t\tCanBeReflected = false
\t\t\tUseArmor = false
\t\t\tUseVulnerability = false
\t\t\tImpactFx = "EnemyLightSlash"
\t\t\tDetonateFx = "RadialNova"
\t\t\tDissipateFx = "RadialNova"
\t\t\tDetonateSound = "/SFX/ArrowImpact"
\t\t\tThing = {{
\t\t\t\tGraphic = "{obs_name}_Arrow"
\t\t\t\tOffsetZ = 55.0
\t\t\t\tTallness = 60.0
\t\t\t\tGrip = 999999
\t\t\t\tRotateGeometry = true
\t\t\t\tScale = 1.0
\t\t\t\tPoints = [
\t\t\t\t\t{{ X = -32, Y = 16 }}
\t\t\t\t\t{{ X = 32, Y = 16 }}
\t\t\t\t\t{{ X = 32, Y = -16 }}
\t\t\t\t\t{{ X = -32, Y = -16 }}
\t\t\t\t]
\t\t\t}}
\t\t}}""")
            sc_at = float(e.get("anim_scale", 1.65))
            for state in ("Idle", "PreFire", "Pressed"):
                anim_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}_{state}"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}_{state}"
\t\t\tType = "Constant"
\t\t\tScale = {sc_at:.2f}
\t\t\tOffsetY = {int(e.get("anim_offset_y", 0))}
\t\t\tAngleFromOwner = "Ignore"
\t\t\tScaleFromOwner = "Ignore"
\t\t\tUseOwnAngle = false
\t\t\tSortMode = "Id"
\t\t\tAmbient = 0.0
\t\t}}""")
            anim_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}_Arrow"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}_Arrow"
\t\t\tType = "Constant"
\t\t\tScale = 1.15
\t\t\tAngleFromOwner = "Take"
\t\t\tSortMode = "Isometric"
\t\t\tAmbient = 0.0
\t\t}}""")
        elif cat == "arrow_shooter":
            sc_sh = float(e.get("anim_scale", 0.90))
            off_sh = int(e.get("anim_offset_y", -64))
            for d_tag in ("SE", "NW", "SW", "NE"):
                obs_dir_name = f"{obs_name}_{d_tag}"
                obs_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_dir_name}"
\t\t\tInheritFrom = "1_BaseInvulnerableImpassableObstacle"
\t\t\tDisplayInEditor = false
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "{obs_dir_name}_Idle"
\t\t\t\tStopsUnits = true
\t\t\t\tStopsProjectiles = false
\t\t\t\tStopsDrags = true
\t\t\t\tStopsLight = false
\t\t\t\tTallness = {tall:.1f}
\t\t\t\tOffset = {{ X = 0 Y = 0 }}
\t\t\t\tPoints = [
\t\t\t\t\t{{ X = 0 Y = {ry} }}
\t\t\t\t\t{{ X = {r:.1f} Y = 0 }}
\t\t\t\t\t{{ X = 0 Y = -{ry} }}
\t\t\t\t\t{{ X = -{r:.1f} Y = 0 }}
\t\t\t\t]
\t\t\t}}
\t\t}}""")
                for st in ("Idle", "PreFire"):
                    anim_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_dir_name}_{st}"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_dir_name}_{st}"
\t\t\tType = "Constant"
\t\t\tScale = {sc_sh:.2f}
\t\t\tOffsetY = {off_sh}
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Isometric"
\t\t}}""")
        elif cat == "floor_decor":
            obs_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}"
\t\t\tInheritFrom = "1_BaseTerrainTile"
\t\t\tDisplayInEditor = false
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "{anim_name}"
\t\t\t\tStopsUnits = false
\t\t\t\tStopsProjectiles = false
\t\t\t\tStopsLight = false
\t\t\t\tSortMode = "Id"
\t\t\t\tOffset = {{ X = 0 Y = 0 }}
\t\t\t}}
\t\t}}""")
            anim_blocks.append(f"""\t\t{{
\t\t\tName = "{anim_name}"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}"
\t\t\tType = "Constant"
\t\t\tScale = {float(e.get("anim_scale", 2.0)):.2f}
\t\t\tOffsetY = {int(e.get("anim_offset_y", 0))}
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Id"
\t\t}}""")
        elif cat == "destructible":
            obs_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}"
\t\t\tInheritFrom = "1_BaseVulnerableObstacle"
\t\t\tDisplayInEditor = true
\t\t\tLife = {{
\t\t\t\tHitSound = "/EmptyCue"
\t\t\t\tHomingEligible = false
\t\t\t\tJumpTargetEligible = false
\t\t\t\tProjectilesAlwaysPenetrate = true
\t\t\t\tRequiresDamageToAffect = true
\t\t\t\tTriggerOnHit = true
\t\t\t}}
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "{anim_name}"
\t\t\t\tStopsUnits = true
\t\t\t\tStopsProjectiles = true
\t\t\t\tStopsLight = false
\t\t\t\tTallness = {tall:.1f}
\t\t\t\tOffset = {{ X = 0 Y = 0 }}
\t\t\t\tPoints = [
\t\t\t\t\t{{ X = 0 Y = {ry} }}
\t\t\t\t\t{{ X = {r:.1f} Y = 0 }}
\t\t\t\t\t{{ X = 0 Y = -{ry} }}
\t\t\t\t\t{{ X = -{r:.1f} Y = 0 }}
\t\t\t\t]
\t\t\t}}
\t\t}}""")
            anim_blocks.append(f"""\t\t{{
\t\t\tName = "{anim_name}"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}"
\t\t\tType = "Constant"
\t\t\tScale = {float(e.get("anim_scale", 0.62)):.2f}
\t\t\tOffsetY = {int(e.get("anim_offset_y", -34))}
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Isometric"
\t\t}}""")
            anim_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}_Gold"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}_Gold"
\t\t\tType = "Constant"
\t\t\tScale = {float(e.get("anim_scale", 0.62)):.2f}
\t\t\tOffsetY = {int(e.get("anim_offset_y", -34))}
\t\t\tVisualFx = "BreakableHighValueChronosPotSparkles"
\t\t\tVisualFxIntervalMin = 0.2
\t\t\tVisualFxIntervalMax = 0.3
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Isometric"
\t\t}}""")
        elif cat == "training_dummy":
            unit_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}"
\t\t\tInheritFrom = "1_BaseVulnerableEnemy"
\t\t\tDisplayInEditor = true
\t\t\tNoAllegiance = true
\t\t\tLife = {{
\t\t\t\tHomingEligible = true
\t\t\t\tTriggerOnHit = true
\t\t\t\tRequiresDamageToAffect = false
\t\t\t\tHitSound = "/SFX/SkellyEmoteOnHit"
\t\t\t}}
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "{anim_name}"
\t\t\t\tExternalForceMultiplier = 0.0
\t\t\t\tGrip = 20000.0
\t\t\t\tStopsUnits = true
\t\t\t\tStopsProjectiles = true
\t\t\t\tStopsDrags = true
\t\t\t\tStopsLight = false
\t\t\t\tTallness = {tall:.1f}
\t\t\t\tOffset = {{ X = 0 Y = 0 }}
\t\t\t\tPoints = [
\t\t\t\t\t{{ X = 0 Y = {ry} }}
\t\t\t\t\t{{ X = {r:.1f} Y = 0 }}
\t\t\t\t\t{{ X = 0 Y = -{ry} }}
\t\t\t\t\t{{ X = -{r:.1f} Y = 0 }}
\t\t\t\t]
\t\t\t}}
\t\t}}""")
            anim_blocks.append(f"""\t\t{{
\t\t\tName = "{anim_name}"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}"
\t\t\tType = "Constant"
\t\t\tScale = {float(e.get("anim_scale", 0.72)):.2f}
\t\t\tOffsetY = {int(e.get("anim_offset_y", -48))}
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Isometric"
\t\t}}""")
        else:
            stops_u = "true" if e.get("stops_units", True) else "false"
            stops_p = "true" if e.get("stops_projectiles", True) else "false"
            obs_blocks.append(f"""\t\t{{
\t\t\tName = "{obs_name}"
\t\t\tInheritFrom = "1_BaseInvulnerableImpassableObstacle"
\t\t\tDisplayInEditor = false
\t\t\tThing = {{
\t\t\t\tEditorOutlineDrawBounds = false
\t\t\t\tGraphic = "{anim_name}"
\t\t\t\tStopsUnits = {stops_u}
\t\t\t\tStopsProjectiles = {stops_p}
\t\t\t\tStopsDrags = {stops_u}
\t\t\t\tStopsLight = false
\t\t\t\tTallness = {tall:.1f}
\t\t\t\tOffset = {{ X = 0 Y = 0 }}
\t\t\t\tPoints = [
\t\t\t\t\t{{ X = 0 Y = {ry} }}
\t\t\t\t\t{{ X = {r:.1f} Y = 0 }}
\t\t\t\t\t{{ X = 0 Y = -{ry} }}
\t\t\t\t\t{{ X = -{r:.1f} Y = 0 }}
\t\t\t\t]
\t\t\t}}
\t\t}}""")
            n_anim_frames = int(e.get("animated_frames", 1))
            if n_anim_frames > 1:
                ps_val = int(e.get("play_speed", 14))
                anim_blocks.append(f"""\t\t{{
\t\t\tName = "{anim_name}"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}\\\\{obs_name}"
\t\t\tNumFrames = {n_anim_frames}
\t\t\tStartFrame = 1
\t\t\tEndFrame = {n_anim_frames}
\t\t\tLoop = true
\t\t\tPlaySpeed = {ps_val}
\t\t\tScale = {float(e.get("anim_scale", 1.15)):.2f}
\t\t\tOffsetY = {int(e.get("anim_offset_y", -95))}
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Isometric"
\t\t}}""")
            else:
                anim_blocks.append(f"""\t\t{{
\t\t\tName = "{anim_name}"
\t\t\tFilePath = "Tilesets\\\\{tileset_name}\\\\Props\\\\{obs_name}"
\t\t\tType = "Constant"
\t\t\tScale = {float(e.get("anim_scale", 1.15)):.2f}
\t\t\tOffsetY = {int(e.get("anim_offset_y", -95))}
\t\t\tAmbient = 0.0
\t\t\tSortMode = "Isometric"
\t\t}}""")

    obs_path = sjson_out_dir / "Obstacles" / "Z_SwornConstructs_MapObstacles.sjson"
    anim_path = sjson_out_dir / "Animations" / "Z_SwornConstructs_MapAnimations.sjson"
    obs_path.parent.mkdir(parents=True, exist_ok=True)
    anim_path.parent.mkdir(parents=True, exist_ok=True)
    obs_path.write_text("{\n\tObstacles = [\n" + "\n".join(obs_blocks) + "\n\t]\n}\n", encoding="utf-8")
    anim_path.write_text("{\n\tAnimations = [\n" + "\n".join(anim_blocks) + "\n\t]\n}\n", encoding="utf-8")

    if unit_blocks:
        unit_path = sjson_out_dir / "Units" / "Z_SwornConstructs_MapUnits.sjson"
        unit_path.parent.mkdir(parents=True, exist_ok=True)
        unit_path.write_text("{\n\tUnits = [\n" + "\n".join(unit_blocks) + "\n\t]\n}\n", encoding="utf-8")
    if proj_blocks:
        proj_path = sjson_out_dir / "Projectiles" / "Z_SwornConstructs_MapProjectiles.sjson"
        proj_path.parent.mkdir(parents=True, exist_ok=True)
        proj_path.write_text("{\n\tProjectiles = [\n" + "\n".join(proj_blocks) + "\n\t]\n}\n", encoding="utf-8")

    # Lua ObstacleData + Trap Unit/Weapon/Projectile wiring
    lua_txt = """---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- SWORN Map Interactive Objects (Exit Doors, Destructibles, Traps)
-- Managed by sworn-to-hades2-map (builder/map_object_registry.json)
-- =============================================================================

local SWORN_MAP_OBSTACLE_DATA = {
	Sworn_Kingswood_ExitDoor = {
		InheritFrom = { "ExitDoor" },
		RewardPreviewOffsetZ = 140,
		RewardPreviewOffsetY = 0,
		RewardPreviewOffsetX = 0,
		ExitThroughCenter = true,
		UnlockedUseTextCannotReroll = "UseLeaveRoom_CannotReroll",
		UnlockedAnimation = "Sworn_Kingswood_ExitDoor_Unlocked",
		ExitDoorOpenAnimation = "Sworn_Kingswood_ExitDoor_Open",
	},
	Sworn_Kingswood_GawainExitDoor = {
		InheritFrom = { "ExitDoor" },
		RewardPreviewOffsetZ = 155,
		RewardPreviewOffsetY = 0,
		RewardPreviewOffsetX = 0,
		ExitThroughCenter = true,
		UnlockedUseTextCannotReroll = "UseLeaveRoom_CannotReroll",
		UnlockedAnimation = "Sworn_Kingswood_GawainExitDoor_Unlocked",
		ExitDoorOpenAnimation = "Sworn_Kingswood_GawainExitDoor_Open",
	},
	Sworn_Kingswood_HealthFountain = {
		InheritFrom = { "HealthFountain" },
		HealingSpentAnimation = "Sworn_Kingswood_HealthFountain_Empty",
	},
	Sworn_Kingswood_AltarOfExchange = {
		UseText = "UseTraitShop_Unlocked",
		AvailableUseText = "UseTraitShop_Unlocked",
		OnUsedFunctionName = "SwornUseAltarOfExchange",
		InteractDistance = 240,
		UsePromptOffsetX = 0,
		UsePromptOffsetY = -40,
	},
	SwornDestructible_Kingswood_Vase = {
		InheritFrom = { "BaseBreakable" },
		DeathSound = "/SFX/CeramicPotSmash",
		DeathFx = "BreakableDeathAnim",
		BreakableValueOptions = {
			{
				Chance = 0.01,
				MoneyDropOnDeath = { Chance = 1.0, MinParcels = 1, MaxParcels = 1, MinValue = 15, MaxValue = 15, IgnoreRoomMoneyStore = true },
				Animation = "SwornDestructible_Kingswood_Vase_Gold",
				DataOverrides = {
					OnKillGlobalVoiceLines = "BreakableHighValueDestroyedVoiceLines",
					DeathFx = "BreakableHighValueChronosPotShatter",
					DeathSound = "/SFX/GoldObjectSmash",
				},
				GameStateRequirements = {},
			},
			{
				Chance = 0.02,
				MoneyDropOnDeath = { Chance = 1.0, MinParcels = 1, MaxParcels = 1, MinValue = 10, MaxValue = 10, IgnoreRoomMoneyStore = true },
				Animation = "SwornDestructible_Kingswood_Vase_Gold",
				DataOverrides = {
					OnKillGlobalVoiceLines = "BreakableHighValueDestroyedVoiceLines",
					DeathFx = "BreakableHighValueChronosPotShatter",
					DeathSound = "/SFX/GoldObjectSmash",
				},
				GameStateRequirements = {},
			},
			{
				Chance = 0.02,
				MoneyDropOnDeath = { Chance = 1.0, MinParcels = 1, MaxParcels = 1, MinValue = 5, MaxValue = 5, IgnoreRoomMoneyStore = true },
				Animation = "SwornDestructible_Kingswood_Vase_Gold",
				DataOverrides = {
					OnKillGlobalVoiceLines = "BreakableHighValueDestroyedVoiceLines",
					DeathFx = "BreakableHighValueChronosPotShatter",
					DeathSound = "/SFX/GoldObjectSmash",
				},
				GameStateRequirements = {},
			},
		},
	},
}

if game.ObstacleData then
	game.OverwriteTableKeys(game.ObstacleData, SWORN_MAP_OBSTACLE_DATA)
	for obsName, _ in pairs(SWORN_MAP_OBSTACLE_DATA) do
		if game.ObstacleData[obsName] and game.ProcessDataInheritance then
			game.ProcessDataInheritance(game.ObstacleData[obsName], game.ObstacleData)
		end
	end
end

function game.SwornUseAltarOfExchange(usee, args)
	if not game.CurrentRun or not game.CurrentRun.CurrentRoom then
		return
	end
	if game.CheckRoomExitsReady and not game.CheckRoomExitsReady(game.CurrentRun.CurrentRoom) then
		return
	end
	if game.PlaySound then
		game.PlaySound({ Name = "/SFX/WellShopUnlocked", Id = usee and usee.ObjectId })
	end
	if game.CurrentRun.CurrentRoom.SellOptions == nil and game.GenerateSellTraitShop then
		game.GenerateSellTraitShop(game.CurrentRun.CurrentRoom)
	end
	if game.OpenSellTraitMenu then
		game.OpenSellTraitMenu()
	end
end

-- SWORN Functional Floor Traps (Pressure-Plate Spike Traps matching SWORN timing & damage)
local SWORN_MAP_TRAP_WEAPONS = {
	SwornTrap_Kingswood_SpikeTrap_Weapon = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "SwornTrap_Kingswood_SpikeTrap_Proj",
			TargetSelf = true,
			MoveWithinRange = false,
			PreAttackDuration = 0.35,
			FireDuration = 0.30,
			PostAttackDuration = 0.50,
			PreAttackEndShake = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/SpikeTrapFire" },
			},
		},
	},
	SwornTrap_Kingswood_ArrowTrap_Weapon = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "SwornTrap_Kingswood_ArrowTrap_Proj",
			TargetSelf = true,
			MoveWithinRange = false,
			SkipFireWeapon = true,
			FireThreadedFunctionName = "SwornArrowPadTriggerShooters",
			PreAttackDuration = 0.14,
			FireDuration = 0.45,
			PostAttackDuration = 0.40,
			PreAttackEndShake = true,
		},
	},
}

local SWORN_ARROW_SHOOTER_SPECS = {
	{ Name = "SwornProp_Kingswood_ArrowShooter_SE", Angle = 333.43, Dx = 0.8944, Dy = 0.4472 },
	{ Name = "SwornProp_Kingswood_ArrowShooter_NW", Angle = 153.43, Dx = -0.8944, Dy = -0.4472 },
	{ Name = "SwornProp_Kingswood_ArrowShooter_SW", Angle = 206.57, Dx = -0.8944, Dy = 0.4472 },
	{ Name = "SwornProp_Kingswood_ArrowShooter_NE", Angle = 26.57, Dx = 0.8944, Dy = -0.4472 },
}

function game.SwornArrowPadTriggerShooters(enemy, aiData, currentRun)
	if not enemy or not enemy.ObjectId or not game.IdExists({ Id = enemy.ObjectId }) then
		return
	end
	local padLoc = game.GetLocation({ Id = enemy.ObjectId })
	if not padLoc then
		return
	end
	local padId = enemy.ObjectId
	local padGroup = (padId >= 946000 and padId < 949000) and math.floor((padId - 946000) / 100) or nil
	local linked = {}
	for _, spec in ipairs(SWORN_ARROW_SHOOTER_SPECS) do
		local ids = game.GetIdsByType({ Name = spec.Name }) or {}
		for _, sid in ipairs(ids) do
			if game.IdExists({ Id = sid }) then
				if padGroup ~= nil and sid >= 946000 and sid < 949000 then
					if math.floor((sid - 946000) / 100) == padGroup then
						table.insert(linked, { Id = sid, Name = spec.Name, Angle = spec.Angle })
					end
				elseif padGroup == nil then
					local sloc = game.GetLocation({ Id = sid })
					if sloc then
						local vx = padLoc.X - sloc.X
						local vy = padLoc.Y - sloc.Y
						local dist = math.sqrt(vx * vx + vy * vy)
						if dist > 40 and dist <= 930 then
							local dot = (vx * spec.Dx + vy * spec.Dy) / dist
							if dot >= 0.78 then
								table.insert(linked, { Id = sid, Name = spec.Name, Angle = spec.Angle })
							end
						end
					end
				end
			end
		end
	end

	if #linked == 0 then
		-- Fallback if no wall shooter blocks exist near this pad
		game.PlaySound({ Name = "/SFX/ArtemisBoonArrow", Id = enemy.ObjectId })
		for _, ang in ipairs({ 26.57, 153.43, 206.57, 333.43 }) do
			game.CreateProjectileFromUnit({
				Name = "SwornTrap_Kingswood_ArrowTrap_Proj",
				Id = enemy.ObjectId,
				DestinationId = enemy.ObjectId,
				FireFromTarget = true,
				Angle = ang,
			})
		end
		return
	end

	-- 1. Telegraph: flash crimson eyes & skull mouth on all linked SWORN shooter blocks
	for _, s in ipairs(linked) do
		if game.IdExists({ Id = s.Id }) then
			game.SetAnimation({ DestinationId = s.Id, Name = s.Name .. "_PreFire" })
		end
	end
	game.PlaySound({ Name = "/SFX/SpikeTrapSetWithShake", Id = enemy.ObjectId })
	if game.wait then game.wait(0.32) end

	-- 2. Volley: fire parallel glowing crimson SWORN arrows across the trigger pad
	for i, s in ipairs(linked) do
		if game.IdExists({ Id = s.Id }) then
			if i == 1 then
				game.PlaySound({ Name = "/SFX/ArtemisBoonArrow", Id = s.Id })
			end
			game.CreateProjectileFromUnit({
				Name = "SwornTrap_Kingswood_ArrowTrap_Proj",
				Id = enemy.ObjectId,
				DestinationId = s.Id,
				FireFromTarget = true,
				Angle = s.Angle,
			})
		end
	end
	if game.wait then game.wait(0.35) end

	-- 3. Reset skull blocks back to mossy Idle state
	for _, s in ipairs(linked) do
		if game.IdExists({ Id = s.Id }) then
			game.SetAnimation({ DestinationId = s.Id, Name = s.Name .. "_Idle" })
		end
	end
end

if game.WeaponData then
	game.OverwriteTableKeys(game.WeaponData, SWORN_MAP_TRAP_WEAPONS)
end

local SWORN_MAP_TRAP_PROJECTILES = {
	SwornTrap_Kingswood_SpikeTrap_Proj = {
		InheritFrom = { "SpikeTrapWeapon" },
		HitScreenshake = { Distance = 3, Speed = 1000, Duration = 0.12, FalloffSpeed = 3000 },
	},
	SwornTrap_Kingswood_ArrowTrap_Proj = {
		InheritFrom = { "SpikeTrapWeapon" },
		HitScreenshake = { Distance = 2, Speed = 800, Duration = 0.10, FalloffSpeed = 2500 },
	},
}

if game.ProjectileData then
	game.OverwriteTableKeys(game.ProjectileData, SWORN_MAP_TRAP_PROJECTILES)
	for pName, _ in pairs(SWORN_MAP_TRAP_PROJECTILES) do
		if game.ProjectileData[pName] and game.ProcessDataInheritance then
			game.ProcessDataInheritance(game.ProjectileData[pName], game.ProjectileData)
		end
	end
end

local SWORN_MAP_TRAP_UNITS = {
	SwornTrap_Kingswood_SpikeTrap = {
		InheritFrom = { "BaseTrap" },
		DefaultAIData = {
			DeepInheritance = true,
			PreAttackDuration = 0.35,
			PostAttackCooldown = 2.4,
			AttackDistance = 165,
			AIResetDistance = 185,
			TargetGroups = { "GroundEnemies", "HeroTeam", "DestructibleGeo" },
			IdleAnimation = "SwornTrap_Kingswood_SpikeTrap_Idle",
			PreAttackAnimation = "SwornTrap_Kingswood_SpikeTrap_PreFire",
			PreAttackSound = "/SFX/SpikeTrapSetWithShake",
			PostAttackAnimation = "SwornTrap_Kingswood_SpikeTrap_Pressed",
			ReloadingLoopSound = "/SFX/TrapSettingLoop",
			ReloadedSound = "/SFX/TrapSet",
			DisabledAnimation = "SwornTrap_Kingswood_SpikeTrap_Idle",
		},
		Material = "MetalObstacle",
		WeaponOptions = { "SwornTrap_Kingswood_SpikeTrap_Weapon" },
		AIOptions = { "GuardAI" },
		ToggleTrap = true,
		IdleAnimation = "SwornTrap_Kingswood_SpikeTrap_Idle",
		DisableImmediately = true,
	},
	SwornTrap_Kingswood_ExplosiveBarrel = {
		InheritFrom = { "FireBarrel" },
		FuseAnimation = "SwornTrap_Kingswood_ExplosiveBarrel_Lit",
		IdleAnimation = "SwornTrap_Kingswood_ExplosiveBarrel_Idle",
		FuseWarningProjectileName = "FireBarrelExplosionShips",
		OnDeathFireWeapons = { "FireBarrelExplosionShips" },
	},
	SwornTrap_Kingswood_ArrowTrap = {
		InheritFrom = { "BaseTrap" },
		DefaultAIData = {
			DeepInheritance = true,
			PreAttackDuration = 0.45,
			PostAttackCooldown = 2.6,
			AttackDistance = 165,
			AIResetDistance = 185,
			TargetGroups = { "GroundEnemies", "HeroTeam", "DestructibleGeo" },
			IdleAnimation = "SwornTrap_Kingswood_ArrowTrap_Idle",
			PreAttackAnimation = "SwornTrap_Kingswood_ArrowTrap_PreFire",
			PreAttackSound = "/SFX/SpikeTrapSetWithShake",
			PostAttackAnimation = "SwornTrap_Kingswood_ArrowTrap_Pressed",
			ReloadingLoopSound = "/SFX/TrapSettingLoop",
			ReloadedSound = "/SFX/TrapSet",
			DisabledAnimation = "SwornTrap_Kingswood_ArrowTrap_Idle",
		},
		Material = "MetalObstacle",
		WeaponOptions = { "SwornTrap_Kingswood_ArrowTrap_Weapon" },
		AIOptions = { "GuardAI" },
		ToggleTrap = true,
		IdleAnimation = "SwornTrap_Kingswood_ArrowTrap_Idle",
		DisableImmediately = true,
	},
	Sworn_Kingswood_PracticeDummy = {
		InheritFrom = { "BaseVulnerableEnemy" },
		RequiredKill = false,
		TrainingTarget = true,
		FamiliarTarget = true,
		IgnoreAutoLock = false,
		MaxHealth = 999999,
		HideHealthBar = true,
		UseShrineUpgrades = false,
		BlockRaiseDead = true,
		BlockCharm = true,
		ImmuneToPolymorph = true,
		SkipDamagePresentation = false,
		SkipDamageText = false,
		MeterMultiplier = 0,
		IgnoreSprintPhasingStun = true,
		Groups = { "NPCs", "GroundEnemies", "TrainingEnemies" },
		Material = "Wood",
		OnDamagedFunctionName = "SwornPracticeDummyOnHit",
	},
}

function game.SwornActivatePracticeDummy(eventSource, args)
	local dummyId = args and args.Id or 900164
	if not game.IdExists({ Id = dummyId }) then
		return
	end
	if game.ActiveEnemies and game.ActiveEnemies[dummyId] then
		return
	end
	local enemyData = game.EnemyData and game.EnemyData.Sworn_Kingswood_PracticeDummy
	if not enemyData then
		return
	end
	local dummy = game.DeepCopyTable(enemyData)
	dummy.ObjectId = dummyId
	if game.SetupUnit then
		game.SetupUnit(dummy, game.CurrentRun, { IgnoreAI = true, SkipPresentation = true })
	end
end

function game.SwornPracticeDummyOnHit(victim, triggerArgs)
	if not victim or not victim.ObjectId then
		return
	end
	victim.Health = victim.MaxHealth or 999999
	if game.IdExists({ Id = victim.ObjectId }) then
		if game.Shake then
			game.Shake({ Id = victim.ObjectId, Distance = 4, Speed = 380, Duration = 0.14 })
		end
		if game.Flash then
			game.Flash({ Id = victim.ObjectId, Speed = 2.0, MinFraction = 0.0, MaxFraction = 0.65, Color = game.Color.White, Duration = 0.12 })
		end
	end
end

if game.EnemyData then
	game.OverwriteTableKeys(game.EnemyData, SWORN_MAP_TRAP_UNITS)
	for uName, _ in pairs(SWORN_MAP_TRAP_UNITS) do
		if game.EnemyData[uName] and game.ProcessDataInheritance then
			game.ProcessDataInheritance(game.EnemyData[uName], game.EnemyData)
		end
	end
end
"""
    lua_out_path.parent.mkdir(parents=True, exist_ok=True)
    lua_out_path.write_text(lua_txt, encoding="utf-8")


def main(argv=None):
    ap = argparse.ArgumentParser(description="Resolve SWORN map objects against map_object_registry.json and render missing isometric sprites.")
    ap.add_argument("--extracted-json", type=Path, required=True)
    ap.add_argument("--sworn-dir", type=Path, default=DEFAULT_SWORN_DIR)
    ap.add_argument("--registry", type=Path, required=True)
    ap.add_argument("--sprite-out-dir", type=Path, required=True)
    ap.add_argument("--pkg-name", required=True)
    ap.add_argument("--sjson-out-dir", type=Path, required=True)
    ap.add_argument("--lua-out", type=Path, required=True)
    args = ap.parse_args(argv)
    resolve_and_render_objects(
        args.extracted_json, args.sworn_dir, args.registry,
        args.sprite_out_dir, args.pkg_name, args.sjson_out_dir, args.lua_out,
    )


if __name__ == "__main__":
    main()
