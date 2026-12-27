"""Extract any SWORN Unity Addressables arena into a deterministic intermediate layout JSON + ground textures.

Extracts:
- Exact walkable floor polygons & exterior boundary edges from Unity DNAV v16 NavMesh-NavMesh-Player tiles
- 4096x4096 GroundTexture (+ GroundTexture_Add), 2048x2048 WaterSdf, 1024x1024 MapEdge SDF
- World-space Player Spawns, Combat Spawns, Blessing/Reward Points, Exit Portals, Solid Colliders,
  Static Props (Arches, Bell Area, Boulders, Dead Trees, Foliage, Misc Props), Destructibles, and Traps.
"""
import argparse
import json
import math
import re
import struct
from collections import Counter
from pathlib import Path
import numpy as np
from PIL import Image
import UnityPy

UnityPy.config.FALLBACK_UNITY_VERSION = "2022.3.50f1"

DEFAULT_SWORN_DIR = Path(r"C:\Program Files (x86)\Steam\steamapps\common\SWORN")


def normalize_map_slug(map_name: str) -> tuple[str, str]:
    """Convert 'Kingswood - Intro' -> ('kingswood', 'intro')."""
    parts = [p.strip().lower() for p in re.split(r"[-_/]+", map_name) if p.strip()]
    if len(parts) < 2:
        raise ValueError(f"Expected '<Biome> - <Arena>' format, got {map_name!r}")
    biome = re.sub(r"[^a-z0-9]", "", parts[0])
    arena = re.sub(r"[^a-z0-9]", "", "".join(parts[1:]))
    return biome, arena


# Verified SWORN LevelData scene aliases (from base_leveldata_assets_all.bundle)
LEVEL_SCENE_ALIASES: dict[tuple[str, str], str] = {
    ("kingswood", "minibossshop"): "base_level_cornucopia_bossshop",
    ("kingswood", "bossshop"): "base_level_cornucopia_bossshop",
    ("kingswood", "questingbeastarena"): "base_level_kingswood_baneofcrowsarena",
    ("kingswood", "baneofcrowsarena"): "base_level_kingswood_baneofcrowsarena",
}


def find_level_bundles(sworn_dir: Path, map_name: str) -> dict[str, Path]:
    aa = sworn_dir / "SWORN_Data" / "StreamingAssets" / "aa" / "StandaloneWindows64"
    if not aa.is_dir():
        raise FileNotFoundError(f"SWORN Addressables folder not found: {aa}")
    biome, arena = normalize_map_slug(map_name)
    alias_stem = LEVEL_SCENE_ALIASES.get((biome, arena))
    if alias_stem:
        prefix = alias_stem
        scene_b = aa / f"{prefix}_scene_scenes_all.bundle"
        assets_b = aa / f"{prefix}_assets_all.bundle"
        patch_assets_b = aa / (prefix.replace("base_level_", "patch_level_", 1) + "_assets_all.bundle")
        tex_b = aa / f"{prefix}_texture_assets_all.bundle"
    else:
        prefix = f"base_level_{biome}_{arena}"
        scene_b = aa / f"{prefix}_scene_scenes_all.bundle"
        assets_b = aa / f"{prefix}_assets_all.bundle"
        patch_assets_b = aa / f"patch_level_{biome}_{arena}_assets_all.bundle"
        tex_b = aa / f"{prefix}_texture_assets_all.bundle"
        if not scene_b.exists():
            # Check patch_level_* first (e.g., Kingswood - Lady Kay Arena Final lives in patch_level_*)
            p_prefix = f"patch_level_{biome}_{arena}"
            p_scene = aa / f"{p_prefix}_scene_scenes_all.bundle"
            if p_scene.exists():
                scene_b = p_scene
                assets_b = aa / f"{p_prefix}_assets_all.bundle"
                patch_assets_b = aa / f"{p_prefix}_assets_all.bundle"
                tex_b = aa / f"{p_prefix}_texture_assets_all.bundle"
            else:
                # Fallback: fuzzy match by biome + arena substring across base_level_* and patch_level_*
                cands = sorted(aa.glob(f"base_level_{biome}_*{arena}*_scene_scenes_all.bundle")) + sorted(
                    aa.glob(f"patch_level_{biome}_*{arena}*_scene_scenes_all.bundle")
                )
                if not cands:
                    raise FileNotFoundError(f"Could not find scene bundle for '{map_name}' (tried {scene_b.name})")
                scene_b = cands[0]
                stem = scene_b.name.replace("_scene_scenes_all.bundle", "")
                assets_b = aa / f"{stem}_assets_all.bundle"
                patch_assets_b = aa / (stem.replace("base_level_", "patch_level_", 1) + "_assets_all.bundle")
                tex_b = aa / f"{stem}_texture_assets_all.bundle"
    return {
        "aa_dir": aa,
        "biome": biome,
        "arena": arena,
        "scene": scene_b,
        "assets": assets_b if assets_b.exists() else None,
        "patch_assets": patch_assets_b if (patch_assets_b.exists() and patch_assets_b != assets_b) else None,
        "texture": tex_b if tex_b.exists() else None,
    }


def _quat_to_mat(q) -> np.ndarray:
    x, y, z, w = q.x, q.y, q.z, q.w
    return np.array([
        [1 - 2*(y*y + z*z), 2*(x*y - z*w),     2*(x*z + y*w)],
        [2*(x*y + z*w),     1 - 2*(x*x + z*z), 2*(y*z - x*w)],
        [2*(x*z - y*w),     2*(y*z + x*w),     1 - 2*(x*x + y*y)],
    ], dtype=np.float64)


def _local_mat(tr) -> np.ndarray:
    M = np.eye(4, dtype=np.float64)
    s = tr.m_LocalScale
    M[:3, :3] = _quat_to_mat(tr.m_LocalRotation) @ np.diag([s.x, s.y, s.z])
    p = tr.m_LocalPosition
    M[:3, 3] = [p.x, p.y, p.z]
    return M


def parse_dnav_v16_tiles(assets_bundle: Path) -> dict:
    """Parse Unity Detour DNAV v16 NavMesh-NavMesh-Player tiles -> exact polygons & boundary edges."""
    env = UnityPy.load(str(assets_bundle))
    target_nd = None
    for o in env.objects:
        if o.type.name == "NavMeshData":
            nd = o.read()
            if "Player" in nd.m_Name:
                target_nd = nd
                break
            if target_nd is None:
                target_nd = nd
    if target_nd is None:
        return {"bounds": None, "polygons": [], "boundary_edges": []}

    bb = target_nd.m_SourceBounds
    bounds = {
        "center": [float(bb.m_Center.x), float(bb.m_Center.y), float(bb.m_Center.z)],
        "extent": [float(bb.m_Extent.x), float(bb.m_Extent.y), float(bb.m_Extent.z)],
    }
    polygons: list[list[list[float]]] = []
    boundary_edges: list[list[list[float]]] = []

    for tile in target_nd.m_NavMeshTiles:
        md = bytes(tile.m_MeshData)
        if len(md) < 72:
            continue
        magic, ver = struct.unpack_from("<ii", md, 0)
        if magic != 0x444E4156:  # 'DNAV'
            continue
        # In Unity DNAV v16 header (72 bytes):
        # [0]=magic, [1]=ver, [2]=tx, [3]=ty, [4]=userId, [5]=polyCount, [6]=vertCount (or [6]=polyCount, [7]=vertCount!)
        ints = struct.unpack_from("<18i", md, 0)
        # Verified on Unity 2022.3.50f1 DNAV v16 (72-byte header):
        # ints[5]=polyCount, ints[6]=vertCount; verts start at offset 72 (vertCount * 12B);
        # polys start immediately after verts, each 32 bytes:
        #   verts[6] (6*u16), neis[6] (6*u16), flags(u16), pad(u16), vertCount(u8), area(u8), pad2(u16)
        poly_count = ints[5]
        vert_count = ints[6]
        if vert_count <= 0 or poly_count <= 0:
            continue
        v_off = 72
        if v_off + vert_count * 12 > len(md):
            continue
        verts = []
        for i in range(vert_count):
            vx, vy, vz = struct.unpack_from("<3f", md, v_off + i * 12)
            verts.append((vx, vy, vz))

        p_off = v_off + vert_count * 12
        for pi in range(poly_count):
            po = p_off + pi * 32
            if po + 32 > len(md):
                break
            pverts = struct.unpack_from("<6H", md, po)
            pneis = struct.unpack_from("<6H", md, po + 12)
            _flags, _pad, nv, _area = struct.unpack_from("<HHBB", md, po + 24)
            if nv < 3 or nv > 6:
                continue
            if any(pverts[k] >= vert_count for k in range(nv)):
                continue
            poly_xz = [[round(verts[pverts[k]][0], 3), round(verts[pverts[k]][2], 3)] for k in range(nv)]
            polygons.append(poly_xz)
            for e in range(nv):
                nei = pneis[e]
                # nei == 0 => true solid exterior boundary edge (0x8000 bit = cross-tile portal link)
                if nei == 0:
                    va = verts[pverts[e]]
                    vb = verts[pverts[(e + 1) % nv]]
                    boundary_edges.append([[round(va[0], 3), round(va[2], 3)], [round(vb[0], 3), round(vb[2], 3)]])

    return {
        "name": target_nd.m_Name,
        "bounds": bounds,
        "polygons": polygons,
        "boundary_edges": boundary_edges,
    }


def extract_level_textures(tex_bundle: Path | None, out_dir: Path) -> dict:
    """Extract GroundTexture, GroundTexture_Add, WaterSdf, and MapEdge into out_dir."""
    info = {}
    if not tex_bundle or not tex_bundle.exists():
        return info
    env = UnityPy.load(str(tex_bundle))
    out_dir.mkdir(parents=True, exist_ok=True)
    for o in env.objects:
        if o.type.name != "Texture2D":
            continue
        td = o.read()
        nm = td.m_Name
        if td.m_TextureFormat == 17:  # RGBAHalf float16 SDF
            raw = td.get_image_data() if hasattr(td, "get_image_data") else td.image_data
            n_px = td.m_Width * td.m_Height
            ch = (len(raw) // 2) // n_px
            arr = np.frombuffer(raw[: n_px * ch * 2], dtype=np.float16).reshape(td.m_Height, td.m_Width, ch)
            arr_f = np.nan_to_num(arr.astype(np.float32), nan=0.0, posinf=1.0, neginf=-1.0)
            if "WaterSdf" in nm:
                # Flip vertically so row 0 = top (matching PIL image orientation from UnityPy)
                mask = (arr_f[::-1, :, 0] < 0.05).astype(np.uint8) * 255
                p = out_dir / "water_land_mask.png"
                Image.fromarray(mask, mode="L").save(p)
                info["water_land_mask"] = {"path": str(p), "width": td.m_Width, "height": td.m_Height, "asset_name": nm}
            elif "MapEdge" in nm:
                mag = np.sqrt(arr_f[::-1, :, 0]**2 + arr_f[::-1, :, 1]**2)
                # MapEdge is nonzero inside/near map margin; save normalized preview + mask
                mask = (mag > 0.005).astype(np.uint8) * 255
                p = out_dir / "map_edge_mask.png"
                Image.fromarray(mask, mode="L").save(p)
                info["map_edge_mask"] = {"path": str(p), "width": td.m_Width, "height": td.m_Height, "asset_name": nm}
        else:
            im = td.image
            if nm.endswith("_GroundTexture"):
                p = out_dir / "ground_texture.png"
                im.save(p)
                info["ground_texture"] = {"path": str(p), "width": im.width, "height": im.height, "asset_name": nm}
            elif nm.endswith("_GroundTexture_Add"):
                p = out_dir / "ground_texture_add.png"
                im.save(p)
                info["ground_texture_add"] = {"path": str(p), "width": im.width, "height": im.height, "asset_name": nm}
    return info


def canonical_prop_key(biome: str, raw_name: str) -> str:
    """Normalize Unity instance names like 'Kingswood - Boulder (prop) (12)' -> 'Kingswood/Boulder'."""
    nm = re.sub(r"\s*\(\d+\)\s*$", "", raw_name).strip()
    nm = re.sub(r"\s*\((?:prop|tile|prefab|vfx|spawn point|entity prefab)\)\s*", "", nm, flags=re.I).strip()
    nm = re.sub(rf"^{biome}\s*-\s*", "", nm, flags=re.I).strip()
    nm = re.sub(r"[^A-Za-z0-9]+", "_", nm).strip("_")
    return f"{biome.capitalize()}/{nm or 'Prop'}"


def parse_level_designer_tiles(assets_bundle: Path | None, aa_dir: Path, biome: str) -> dict:
    """Parse SWORN's LevelDataManager '(level designer data)' m_tiles array from the level's assets bundle.

    Extracts exact designer-placed exits (multi-door alcoves), destructibles (Vase - A clay jars),
    floor grass tufts, clover patches, interior/exterior water tiles, waterfalls, cover pillars,
    elevated chalices, and perimeter wall/arch structures.
    """
    result = {
        "tile_exits": [],
        "tile_destructibles": [],
        "grass_tufts": [],
        "clover_patches": [],
        "water_inside": [],
        "water_outside": [],
        "waterfalls": [],
        "designer_props": [],
    }
    if not assets_bundle or not assets_bundle.exists():
        return result

    env = UnityPy.load(str(assets_bundle))
    ld_tt = None
    for o in env.objects:
        if o.type.name == "MonoBehaviour":
            try:
                tt = o.read_typetree()
                if "m_tiles" in tt and isinstance(tt["m_tiles"], list) and len(tt["m_tiles"]) > 0:
                    ld_tt = tt
                    break
            except Exception:
                continue
    if ld_tt is None:
        return result

    tiles = ld_tt["m_tiles"]
    needed_pids = {int(t["resolvedTile"]["m_PathID"]) for t in tiles if t.get("resolvedTile")}
    pid_to_name: dict[int, str] = {}

    candidate_bundles = [
        f"base_environment_{biome}_assets_all.bundle",
        f"base_prop_{biome}_assets_all.bundle",
        f"base_misc_{biome}_assets_all.bundle",
        f"base_environment_{biome}_hazard_assets_all.bundle",
        f"patch_environment_{biome}_assets_all.bundle",
        f"patch_prop_{biome}_assets_all.bundle",
        "base_environment_general_assets_all.bundle",
        "base_prop_general_assets_all.bundle",
        "base_leftovers_prefab_assets_all.bundle",
        assets_bundle.name,
    ]
    for bn in candidate_bundles:
        bp = aa_dir / bn
        if not bp.exists() or len(pid_to_name) >= len(needed_pids):
            continue
        try:
            be = UnityPy.load(str(bp))
        except Exception:
            continue
        for o in be.objects:
            if o.path_id in needed_pids and o.path_id not in pid_to_name:
                try:
                    d = o.read()
                    nm = getattr(d, "m_Name", "") or ""
                    if nm:
                        pid_to_name[o.path_id] = nm
                except Exception:
                    continue

    def _quat_yaw(q: dict) -> float:
        x, y, z, w = float(q.get("x", 0)), float(q.get("y", 0)), float(q.get("z", 0)), float(q.get("w", 1))
        fwd_x = 2.0 * (x * z + y * w)
        fwd_z = 1.0 - 2.0 * (x * x + y * y)
        return round(math.degrees(math.atan2(fwd_x, fwd_z)), 2)

    for t in tiles:
        rt = t.get("resolvedTile") or {}
        pid = int(rt.get("m_PathID", 0))
        nm = pid_to_name.get(pid, "")
        if not nm:
            continue
        low = nm.lower()
        gp = t.get("gridPosition") or {}
        sc = t.get("scale") or {}
        pos = [round(float(gp.get("x", 0)), 3), round(float(gp.get("y", 0)), 3), round(float(gp.get("z", 0)), 3)]
        scale = [round(float(sc.get("x", 1)), 3), round(float(sc.get("y", 1)), 3), round(float(sc.get("z", 1)), 3)]
        yaw = _quat_yaw(t.get("rotation") or {})
        layer = int(t.get("layer", 0))
        rec = {
            "name": nm,
            "sworn_key": canonical_prop_key(biome, nm),
            "pos": pos,
            "scale": scale,
            "yaw": yaw,
            "layer": layer,
        }
        if "gawain exit" in low:
            rec["sworn_key"] = f"{biome.capitalize()}/Gawain_ExitDoor"
            result["tile_exits"].append(rec)
        elif "exit " in low or low.endswith("exit") or "exit 4x1" in low:
            rec["sworn_key"] = f"{biome.capitalize()}/ExitDoor"
            result["tile_exits"].append(rec)
        elif any(k in low for k in ("vase", "pot ", "urn", "destructible")):
            rec["sworn_key"] = f"{biome.capitalize()}/Vase"
            result["tile_destructibles"].append(rec)
        elif "grass" in low:
            rec["sworn_key"] = f"{biome.capitalize()}/Grass"
            result["grass_tufts"].append(rec)
        elif "clover" in low:
            rec["sworn_key"] = f"{biome.capitalize()}/Clover"
            result["clover_patches"].append(rec)
        elif "water inside" in low:
            result["water_inside"].append(pos)
        elif "water outside" in low:
            result["water_outside"].append(pos)
        elif "waterfall" in low:
            result["waterfalls"].append(rec)
        elif any(k in low for k in (
            "cover half", "cover full", "cover tall", "trap cover", "pillar connector", "stone pillar",
            "stone slope", "railing straight", "railing corner", "arch lg", "bush bug", "bush round",
        )):
            result["designer_props"].append(rec)
    return result


def extract_sworn_map(sworn_dir: Path, map_name: str, out_dir: Path) -> Path:
    bundles = find_level_bundles(sworn_dir, map_name)
    out_dir.mkdir(parents=True, exist_ok=True)

    # 1. NavMesh exact walkable polygons & perimeter edges (prefer patch_level_*_assets_all when present!)
    navmesh = {"bounds": None, "polygons": [], "boundary_edges": []}
    navmesh_bundle_used = None
    for cand_b in (bundles.get("patch_assets"), bundles.get("assets")):
        if cand_b is not None:
            parsed_nav = parse_dnav_v16_tiles(cand_b)
            if parsed_nav["polygons"]:
                navmesh = parsed_nav
                navmesh_bundle_used = cand_b.name
                break
            if navmesh["bounds"] is None and parsed_nav["bounds"] is not None:
                navmesh = parsed_nav
                navmesh_bundle_used = cand_b.name

    # 1b. SWORN Level Designer m_tiles (exact multi-exit doors, Vase jars, grass tufts, chalices, arches, water!)
    designer_tiles = parse_level_designer_tiles(bundles["assets"], bundles["aa_dir"], bundles["biome"])

    # 2. Ground & SDF textures
    tex_info = extract_level_textures(bundles["texture"], out_dir)

    # 3. Parse Scene hierarchy (supports multi-scene bundles containing multiple CAB SerializedFiles,
    #    e.g., base_level_kingswood_baneofcrowsarena_scene_scenes_all.bundle holding both Questing Beast & Bane Of Crows!)
    env = UnityPy.load(str(bundles["scene"]))
    scene_objects = list(env.objects)
    bf_vals = list(env.files.values())
    if bf_vals and hasattr(bf_vals[0], "files"):
        scene_cabs = [
            (cn, sf) for cn, sf in bf_vals[0].files.items()
            if not cn.endswith(".sharedAssets") and hasattr(sf, "objects") and len(sf.objects) > 20
        ]
        if len(scene_cabs) > 1:
            target_tok = f"{map_name.lower()} (level entities)"
            audio_tok = f"{map_name.lower()} (audio level prefab)"
            picked_sf = None
            for _cn, sf in scene_cabs:
                for o in sf.objects.values():
                    if o.type.name == "GameObject":
                        gn = o.read().m_Name.lower()
                        if gn == target_tok or gn == audio_tok:
                            picked_sf = sf
                            break
                if picked_sf is not None:
                    break
            if picked_sf is not None:
                scene_objects = list(picked_sf.objects.values())

    gos, trs, comp_to_go, go_comps = {}, {}, {}, {}
    objs = {o.path_id: o for o in scene_objects}
    for o in scene_objects:
        if o.type.name == "GameObject":
            d = o.read()
            gos[o.path_id] = d
            cl = []
            for c in getattr(d, "m_Components", []) or getattr(d, "m_Component", []):
                pid = getattr(getattr(c, "component", c), "path_id", 0)
                if pid:
                    cl.append(pid)
                    comp_to_go[pid] = o.path_id
            go_comps[o.path_id] = cl
        elif o.type.name in ("Transform", "RectTransform"):
            trs[o.path_id] = o.read()

    tr_of_go = {comp_to_go[t]: t for t in trs if t in comp_to_go}
    parent_of = {}
    for t, tr in trs.items():
        f = getattr(tr, "m_Father", None)
        if f and getattr(f, "path_id", 0):
            parent_of[t] = f.path_id

    wcache = {}
    def get_wm(tpid):
        if tpid in wcache:
            return wcache[tpid]
        M = _local_mat(trs[tpid])
        p = parent_of.get(tpid)
        if p and p in trs:
            M = get_wm(p) @ M
        wcache[tpid] = M
        return M

    def get_path(tpid):
        parts = []
        cur = tpid
        while cur and cur in trs:
            gp = comp_to_go.get(cur)
            parts.append(gos[gp].m_Name if gp in gos else "?")
            cur = parent_of.get(cur)
        return "/".join(reversed(parts))

    # Extract Camera, Directional Light mood, and Level Manager exact ground UV mapping
    camera_info = {}
    light_info = {}
    level_manager = {}
    for o in scene_objects:
        if o.type.name == "MonoBehaviour":
            try:
                tt = o.read_typetree()
                if "m_groundScale" in tt and "m_groundOffset" in tt:
                    gs = tt["m_groundScale"]
                    go = tt["m_groundOffset"]
                    wp = tt.get("m_waterParams", {})
                    cp = tt.get("m_cameraParams", {})
                    level_manager = {
                        "ground_scale": [float(gs.get("x", 0.0)), float(gs.get("y", 0.0)), float(gs.get("z", 0.0))],
                        "ground_offset": [float(go.get("x", 0.0)), float(go.get("y", 0.0)), float(go.get("z", 0.0))],
                        "water_params": [float(wp.get(k, 0.0)) for k in ("x", "y", "z", "w")] if isinstance(wp, dict) else [],
                        "camera_params": [float(cp.get(k, 0.0)) for k in ("x", "y", "z", "w")] if isinstance(cp, dict) else [],
                    }
            except Exception:
                pass
        elif o.type.name == "Camera":
            d = o.read()
            tpid = tr_of_go.get(comp_to_go.get(o.path_id))
            M = get_wm(tpid)
            fwd = M[:3, 2] / (np.linalg.norm(M[:3, 2]) + 1e-9)
            camera_info = {
                "world_pos": [round(float(x), 3) for x in M[:3, 3]],
                "pitch_deg": round(math.degrees(math.asin(max(-1.0, min(1.0, -fwd[1])))), 2),
                "yaw_deg": round(math.degrees(math.atan2(fwd[0], fwd[2])), 2),
                "fov_deg": round(float(d.field_of_view), 2),
                "orthographic": bool(d.orthographic),
            }
        elif o.type.name == "Light":
            d = o.read()
            gp = comp_to_go.get(o.path_id)
            if gp in gos and "Main Directional" in gos[gp].m_Name:
                c = d.m_Color
                light_info = {
                    "name": gos[gp].m_Name,
                    "color": [round(float(c.r), 3), round(float(c.g), 3), round(float(c.b), 3)],
                    "intensity": round(float(d.m_Intensity), 3),
                }

    player_spawns = []
    boss_spawns = []
    mob_spawns = []
    combat_spawns = []
    reward_points = []
    exit_portals = []
    shop_pedestals = []
    shop_spawns = []
    healing_fountains = []
    blessing_altars = []
    potion_stations = []
    training_dummies = []
    tower_exits = []
    traps = []
    destructibles = []
    static_props = []
    scene_waterfalls = []
    solid_colliders = []
    footstep_stones = []

    def is_active_hier(gpid_check) -> bool:
        cur = tr_of_go.get(gpid_check)
        while cur and cur in trs:
            gp_c = comp_to_go.get(cur)
            if gp_c in gos and not getattr(gos[gp_c], "m_IsActive", True):
                return False
            cur = parent_of.get(cur)
        return True

    biome = bundles["biome"]
    SKIP_PROP_TOKENS = (
        "collider", "navmesh", "spawn", "camera", "light", "audio", "ambience",
        "skybox", "wake", "ripple", "waterfall", "ground", "outside",
        "plane", "debug", "probe", "trigger", "fog", "dirt blob", "static chain",
        "willow - top", "dynamic long grass", "stone brick",
    )

    for gpid, g in gos.items():
        tpid = tr_of_go.get(gpid)
        if not tpid:
            continue
        path = get_path(tpid)
        low = g.m_Name.lower()
        M = get_wm(tpid)
        pos = [round(float(M[0, 3]), 3), round(float(M[1, 3]), 3), round(float(M[2, 3]), 3)]
        scale = [round(float(np.linalg.norm(M[:3, i])), 3) for i in range(3)]
        yaw = round(math.degrees(math.atan2(M[0, 2], M[2, 2])), 2)
        active_h = is_active_hier(gpid)

        if "player spawn point" in low and "group" not in low:
            player_spawns.append({"name": g.m_Name, "path": path, "pos": pos, "yaw": yaw})
        elif "boss spawn point" in low:
            boss_spawns.append({"name": g.m_Name, "path": path, "pos": pos, "yaw": yaw})
        elif active_h and low.startswith("mob (spawn point)"):
            mob_spawns.append({"name": g.m_Name, "path": path, "pos": pos, "yaw": yaw})
        elif "/Combat Spawn Points/" in path:
            combat_spawns.append({"name": g.m_Name, "path": path, "pos": pos, "yaw": yaw})
        elif "blessing banner spawn points" in low:
            reward_points.append({"name": g.m_Name, "path": path, "pos": pos, "yaw": yaw})
        elif "camelot shop pedestal" in low:
            shop_pedestals.append({"name": g.m_Name, "path": path, "pos": pos, "yaw": yaw})
        elif low == "shop spawn":
            shop_spawns.append({"name": g.m_Name, "path": path, "pos": pos, "yaw": yaw})
        elif low == "healing" or ("/fountain/" in path.lower() and "chalice (prop)" in low and "(1)" not in low):
            healing_fountains.append({"name": g.m_Name, "path": path, "pos": pos, "yaw": yaw})
        elif low == "blessing altar":
            blessing_altars.append({"name": g.m_Name, "path": path, "pos": pos, "yaw": yaw})
        elif low == "potion station":
            potion_stations.append({"name": g.m_Name, "path": path, "pos": pos, "yaw": yaw})
        elif active_h and low == "dummy" and "level entities" in path.lower():
            training_dummies.append({"name": g.m_Name, "path": path, "pos": pos, "yaw": yaw})
        elif "sm_shop_towerexit" in low and pos[1] > -5.0:
            tower_exits.append({
                "name": g.m_Name, "path": path, "pos": pos, "yaw": yaw,
                "sworn_key": f"{biome.capitalize()}/ExitDoor",
            })
        elif "postlevelportalspawnpoint" in low or "shared - exit" in low:
            exit_portals.append({
                "name": g.m_Name, "path": path, "pos": pos, "yaw": yaw,
                "sworn_key": f"{biome.capitalize()}/ExitDoor",
            })
        elif active_h and any(k in low for k in ("spike trap", "arrow trap", "ballista", "explosive barrel", "exploding barrel")):
            if "trigger" not in low and "vfx" not in low and "mesh-" not in low and "rig-" not in low:
                t_rec = {
                    "name": g.m_Name, "path": path, "pos": pos, "yaw": yaw, "scale": scale,
                    "sworn_key": canonical_prop_key(biome, g.m_Name),
                }
                if "arrow trap" in low and tpid in trs:
                    a_trigs = []
                    a_shoots = []
                    for ch in getattr(trs[tpid], "m_Children", []) or []:
                        ch_tpid = getattr(ch, "path_id", 0)
                        ch_gpid = comp_to_go.get(ch_tpid, 0)
                        ch_go = gos.get(ch_gpid)
                        if not ch_go or ch_tpid not in trs:
                            continue
                        cnm = ch_go.m_Name
                        clow = cnm.lower()
                        cM = get_wm(ch_tpid)
                        cpos = [round(float(cM[0, 3]), 3), round(float(cM[1, 3]), 3), round(float(cM[2, 3]), 3)]
                        cyaw = round(math.degrees(math.atan2(cM[0, 2], cM[2, 2])), 2)
                        if clow.startswith("trigger"):
                            a_trigs.append({"name": cnm, "pos": cpos, "yaw": cyaw})
                        elif clow.startswith("trap"):
                            a_shoots.append({"name": cnm, "pos": cpos, "yaw": cyaw})
                    t_rec["triggers"] = a_trigs
                    t_rec["shooters"] = a_shoots
                traps.append(t_rec)
        elif "/Destructible/" in path or any(k in low for k in ("destructible", "breakable")):
            if g.m_Name != "Destructible":
                destructibles.append({
                    "name": g.m_Name, "path": path, "pos": pos, "yaw": yaw, "scale": scale,
                    "sworn_key": canonical_prop_key(biome, g.m_Name),
                })

        if active_h and ("waterfall (prop)" in low or "waterfall_large" in low):
            scene_waterfalls.append({"name": g.m_Name, "path": path, "pos": pos, "yaw": yaw, "scale": scale})

        # Special marker-style scene props whose prefab meshes are instantiated at runtime (e.g. Gawain- Sunstone, Shop - Sun Stone)
        if active_h and ("sunstone" in low or "sun stone" in low):
            skey_ss = f"{biome.capitalize()}/Shop_SunStone" if "shop" in low else f"{biome.capitalize()}/Gawain_Sunstone"
            static_props.append({
                "name": g.m_Name,
                "folder": parts[1] if len(parts := path.split("/")) >= 2 else "",
                "path": path,
                "sworn_key": skey_ss,
                "pos": pos,
                "scale": scale,
                "yaw": yaw,
            })
            continue

        # Multi-part Manor Armor Display statue (e.g. Kingswood - Plus top corner knight shrine)
        if active_h and "manor - armor display" in low:
            static_props.append({
                "name": g.m_Name,
                "folder": parts[1] if len(parts := path.split("/")) >= 2 else "",
                "path": path,
                "sworn_key": f"{biome.capitalize()}/Corner_Knight_Shrine",
                "pos": pos,
                "scale": scale,
                "yaw": yaw,
            })
            continue

        # Static geometry props: collect ONLY active MeshFilter + MeshRenderer objects in the scene
        if not active_h:
            continue
        # (regardless of folder name, skipping terrain planes, water/vfx planes, colliders, and markers).
        parts = path.split("/")
        comps = go_comps.get(gpid, [])
        has_mesh = any(cp in objs and objs[cp].type.name == "MeshFilter" for cp in comps)
        has_mr = any(cp in objs and objs[cp].type.name == "MeshRenderer" for cp in comps)
        if has_mesh and has_mr:
            path_low = path.lower()
            if "manor - armor display" in path_low:
                continue
            if "rest" in map_name.lower() and "dynamic long grass" in low:
                static_props.append({
                    "name": g.m_Name,
                    "folder": parts[1] if len(parts) >= 2 else "",
                    "path": path,
                    "sworn_key": f"{biome.capitalize()}/Rest_LongGrass",
                    "pos": pos,
                    "scale": scale,
                    "yaw": yaw,
                })
                continue
            if not any(tok in low for tok in SKIP_PROP_TOKENS) and "spawn" not in path_low and "collider" not in path_low:
                # Choose semantic prop name (parent if child is generic 'SM_*', 'MESH_*', 'MESH-*', or 'default')
                raw_prop = g.m_Name
                if raw_prop.startswith(("SM_", "MESH_", "MESH-", "default")) and len(parts) >= 2:
                    raw_prop = parts[-2]
                static_props.append({
                    "name": g.m_Name,
                    "folder": parts[1] if len(parts) >= 2 else "",
                    "path": path,
                    "sworn_key": canonical_prop_key(biome, raw_prop),
                    "pos": pos,
                    "scale": scale,
                    "yaw": yaw,
                })

    # Extract BoxColliders (world-space AABB + 2D XZ footprint)
    for o in scene_objects:
        if o.type.name != "BoxCollider":
            continue
        bc = o.read()
        gpid = comp_to_go.get(o.path_id)
        tpid = tr_of_go.get(gpid)
        if not tpid:
            continue
        path = get_path(tpid)
        M = get_wm(tpid)
        c, s = bc.m_Center, bc.m_Size
        corners = []
        for dx in (-0.5, 0.5):
            for dy in (-0.5, 0.5):
                for dz in (-0.5, 0.5):
                    pt = np.array([c.x + dx*s.x, c.y + dy*s.y, c.z + dz*s.z, 1.0])
                    corners.append((M @ pt)[:3])
        corners = np.array(corners)
        mn, mx = corners.min(axis=0), corners.max(axis=0)
        rec = {
            "path": path,
            "is_trigger": bool(getattr(bc, "m_IsTrigger", False)),
            "min": [round(float(x), 3) for x in mn],
            "max": [round(float(x), 3) for x in mx],
            "center": [round(float(x), 3) for x in (mn + mx) * 0.5],
            "size": [round(float(x), 3) for x in (mx - mn)],
        }
        if "footstep" in path.lower():
            footstep_stones.append(rec)
        elif not rec["is_trigger"]:
            solid_colliders.append(rec)

    # Estimate GroundTexture world bounds from NavMesh bounds + scene geometry extent
    # Verified empirically on Kingswood - Intro: GroundTexture 4096x4096 covers a square world box centered on the arena
    all_pts = []
    for poly in navmesh["polygons"]:
        all_pts.extend(poly)
    if all_pts:
        arr = np.array(all_pts)
        nav_min = arr.min(axis=0).tolist()
        nav_max = arr.max(axis=0).tolist()
    elif navmesh["bounds"]:
        c, e = navmesh["bounds"]["center"], navmesh["bounds"]["extent"]
        nav_min = [c[0] - e[0], c[2] - e[2]]
        nav_max = [c[0] + e[0], c[2] + e[2]]
    else:
        nav_min, nav_max = [-15.0, -25.0], [15.0, 15.0]

    # Prefer exact designer-placed tile exits (e.g., dual Exit 4x1x3 doors) & tile Vase destructibles!
    if designer_tiles["tile_exits"]:
        exit_portals = designer_tiles["tile_exits"]
    elif not exit_portals and tower_exits:
        exit_portals = tower_exits
    if designer_tiles["tile_destructibles"]:
        destructibles.extend(designer_tiles["tile_destructibles"])

    extracted = {
        "schema_version": 2,
        "map_name": map_name,
        "biome": biome,
        "arena": bundles["arena"],
        "source_bundles": {
            "scene": bundles["scene"].name,
            "assets": bundles["assets"].name if bundles["assets"] else None,
            "patch_assets": bundles["patch_assets"].name if bundles.get("patch_assets") else None,
            "navmesh_bundle": navmesh_bundle_used,
            "texture": bundles["texture"].name if bundles["texture"] else None,
        },
        "camera": camera_info,
        "main_light": light_info,
        "level_manager": level_manager,
        "navmesh": navmesh,
        "walkable_xz_bounds": {"min": [round(nav_min[0], 3), round(nav_min[1], 3)], "max": [round(nav_max[0], 3), round(nav_max[1], 3)]},
        "textures": tex_info,
        "player_spawns": player_spawns,
        "boss_spawns": boss_spawns,
        "mob_spawns": mob_spawns,
        "combat_spawns": combat_spawns,
        "reward_points": reward_points,
        "exit_portals": exit_portals,
        "shop_pedestals": shop_pedestals,
        "shop_spawns": shop_spawns,
        "healing_fountains": healing_fountains,
        "blessing_altars": blessing_altars,
        "potion_stations": potion_stations,
        "training_dummies": training_dummies,
        "traps": traps,
        "destructibles": destructibles,
        "grass_tufts": designer_tiles["grass_tufts"],
        "clover_patches": designer_tiles["clover_patches"],
        "water_inside": designer_tiles["water_inside"],
        "water_outside": designer_tiles["water_outside"],
        "waterfalls": designer_tiles["waterfalls"],
        "scene_waterfalls": scene_waterfalls,
        "designer_props": designer_tiles["designer_props"],
        "solid_colliders": solid_colliders,
        "footstep_stones": footstep_stones,
        "static_props": static_props,
        "prop_key_counts": dict(Counter(p["sworn_key"] for p in static_props).most_common()),
    }

    out_json = out_dir / "extracted_map.json"
    out_json.write_text(json.dumps(extracted, indent=2) + "\n", encoding="utf-8")
    print(f"[extract_sworn_map] Extracted '{map_name}' -> {out_json}")
    print(f"  NavMesh: {len(navmesh['polygons'])} polys, {len(navmesh['boundary_edges'])} exterior boundary edges, XZ={extracted['walkable_xz_bounds']}")
    print(f"  Markers: {len(player_spawns)} player spawns, {len(combat_spawns)} combat spawns, {len(reward_points)} rewards, {len(exit_portals)} exits")
    print(f"  Objects: {len(static_props)} static props, {len(designer_tiles['designer_props'])} designer props, {len(destructibles)} destructibles, {len(designer_tiles['grass_tufts'])} grass, {len(designer_tiles['waterfalls'])} waterfalls")
    return out_json


def main(argv=None):
    ap = argparse.ArgumentParser(description="Extract a SWORN arena's NavMesh, ground textures, colliders, spawns, props, traps, and exits.")
    ap.add_argument("--map-name", required=True, help="SWORN map name, e.g. 'Kingswood - Intro'.")
    ap.add_argument("--sworn-dir", type=Path, default=DEFAULT_SWORN_DIR, help="Path to SWORN base game directory.")
    ap.add_argument("--out-dir", type=Path, required=True, help="Directory to write extracted_map.json and intermediate textures.")
    args = ap.parse_args(argv)
    extract_sworn_map(args.sworn_dir, args.map_name, args.out_dir)


if __name__ == "__main__":
    main()
