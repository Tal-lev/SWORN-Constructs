"""Automated playability, cross-reference, SGB1 round-trip, and side-by-side 2D visual layout audit
for converted SWORN -> Hades II maps.
"""
import argparse
import json
import math
import re
import sys
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon as MplPoly, Circle as MplCircle
import numpy as np

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

import sgb1_codec as sgb1
import build_hades2_map as builder


def _collect_sjson_names(root: Path, sub: str) -> set[str]:
    names = set()
    d = root / sub
    if not d.exists():
        return names
    for f in d.rglob("*.sjson"):
        txt = f.read_text(encoding="utf-8", errors="ignore")
        for m in re.finditer(r'\bName\s*=\s*"([^"]+)"', txt):
            names.add(m.group(1))
    return names


def _check_balanced_sjson(path: Path) -> str | None:
    txt = path.read_text(encoding="utf-8")
    in_s = esc = False
    br = bk = 0
    for ch in txt:
        if in_s:
            if esc: esc = False
            elif ch == "\\": esc = True
            elif ch == '"': in_s = False
        else:
            if ch == '"': in_s = True
            elif ch == "{": br += 1
            elif ch == "}": br -= 1
            elif ch == "[": bk += 1
            elif ch == "]": bk -= 1
    if in_s or br != 0 or bk != 0:
        return f"Unbalanced SJSON {path.name}: in_s={in_s}, brace={br}, bracket={bk}"
    return None


def validate_map(
    room_name: str,
    biome: str,
    extracted_json: Path,
    clean_mod_dir: Path,
    active_mod_dir: Path,
    hades_content: Path,
    preview_out: Path,
    scale: float = 110.0,
    yaw_deg: float = 45.0,
) -> bool:
    errors = []
    warnings = []

    active_data = active_mod_dir / "plugins_data"
    pkg_name, tileset_name = builder.get_biome_pkg_info(biome)
    map_text = active_data / "Content" / "Maps" / f"{room_name}.map_text"
    thing_bin = active_data / "Content" / "Maps" / "bin" / f"{room_name}.thing_bin"
    pkg_path = active_data / f"{pkg_name}.pkg"
    pkg_man = active_data / f"{pkg_name}.pkg_manifest"

    # 1. File existence & deppth2 .pkg/.pkg_manifest check
    for req in (map_text, thing_bin, pkg_path, pkg_man):
        if not req.exists() or req.stat().st_size == 0:
            errors.append(f"Missing or empty built map artifact: {req}")

    if pkg_path.exists():
        # Verify valid deppth2 pkg header
        hdr = pkg_path.read_bytes()[:4]
        if hdr != b"XNBw" and pkg_path.stat().st_size < 1024:
            errors.append(f"Unexpected .pkg binary structure in {pkg_path.name}")

    # 2. .map_text JSON + .thing_bin SGB1 v12 round-trip integrity
    if map_text.exists():
        try:
            mt = json.loads(map_text.read_text(encoding="utf-8"))
            grp_ids = {g["Id"] for g in mt.get("ThingGroups", [])}
            for req_g in ("Terrain_01", "Standing", "Impassable", "SpawnPoints", "Scripting"):
                if req_g not in grp_ids:
                    errors.append(f"Missing ThingGroup '{req_g}' in {map_text.name}")
        except Exception as e:
            errors.append(f"Invalid JSON in {map_text.name}: {e}")

    things = []
    if thing_bin.exists():
        try:
            orig = thing_bin.read_bytes()
            things = sgb1.read_thing_bin(thing_bin)
            import tempfile
            with tempfile.TemporaryDirectory() as td:
                rt = Path(td) / thing_bin.name
                sgb1.write_thing_bin(things, rt)
                if rt.read_bytes() != orig:
                    errors.append(f"SGB1 v12 round-trip mismatch on {thing_bin.name}")
        except Exception as e:
            errors.append(f"Failed decoding {thing_bin.name}: {e}")

    # 3. SJSON syntax & Obstacle/Unit/Animation cross-reference check
    sjson_tpl = clean_mod_dir / "data" / "sjson_templates"
    sjs_to_check = [
        sjson_tpl / "Obstacles" / "Z_SwornConstructs_MapObstacles.sjson",
        sjson_tpl / "Animations" / "Z_SwornConstructs_MapAnimations.sjson",
        sjson_tpl / "Obstacles" / f"Z_SwornConstructs_MapTerrain_{room_name}.sjson",
        sjson_tpl / "Animations" / f"Z_SwornConstructs_MapTerrain_{room_name}.sjson",
    ]
    for opt_sj in (
        sjson_tpl / "Units" / "Z_SwornConstructs_MapUnits.sjson",
        sjson_tpl / "Projectiles" / "Z_SwornConstructs_MapProjectiles.sjson",
    ):
        if opt_sj.exists():
            sjs_to_check.append(opt_sj)
    for sj in sjs_to_check:
        if not sj.exists():
            errors.append(f"Missing SJSON template: {sj}")
        else:
            err = _check_balanced_sjson(sj)
            if err:
                errors.append(err)

    known_obs = _collect_sjson_names(hades_content / "Game", "Obstacles") | _collect_sjson_names(hades_content / "Game", "Units")
    mod_other_obs = set()
    map_obs_files = {"Z_SwornConstructs_MapObstacles.sjson"} | {
        p.name for p in (sjson_tpl / "Obstacles").glob("Z_SwornConstructs_MapTerrain_*.sjson")
    } if (sjson_tpl / "Obstacles").is_dir() else set()
    for p in (sjson_tpl / "Obstacles").glob("*.sjson") if (sjson_tpl / "Obstacles").is_dir() else []:
        if p.name not in map_obs_files:
            mod_other_obs |= set(re.findall(r'\bName\s*=\s*"([^"]+)"', p.read_text(encoding="utf-8", errors="ignore")))
    map_obs_names = set()
    for fname in map_obs_files:
        f = sjson_tpl / "Obstacles" / fname
        if f.exists():
            txt = f.read_text(encoding="utf-8", errors="ignore")
            map_obs_names |= set(re.findall(r'\bName\s*=\s*"([^"]+)"', txt))
            for inh in sorted(set(re.findall(r'\bInheritFrom\s*=\s*"([^"]+)"', txt))):
                if inh not in known_obs and inh not in mod_other_obs and inh not in map_obs_names:
                    errors.append(f"Invalid InheritFrom '{inh}' in {fname} (does not exist in base Hades II or mod)")
    # Verify MapObstacles never clobbers pre-existing mod obstacles (e.g. SwornHubDescendingGate)
    clobbered_obs = sorted(map_obs_names & mod_other_obs)
    if clobbered_obs:
        errors.append(f"MapObstacles SJSON overwrites pre-existing mod obstacle(s): {clobbered_obs}")
    # Also collect Mod Units (e.g. SwornTrap_Kingswood_SpikeTrap in Z_SwornConstructs_MapUnits.sjson)
    mod_units = _collect_sjson_names(sjson_tpl, "Units")
    # Verify MapAnimations never clobbers pre-existing mod animations
    map_anim_files = {"Z_SwornConstructs_MapAnimations.sjson"} | {
        p.name for p in (sjson_tpl / "Animations").glob("Z_SwornConstructs_MapTerrain_*.sjson")
    } if (sjson_tpl / "Animations").is_dir() else set()
    mod_other_anims = set()
    for p in (sjson_tpl / "Animations").glob("*.sjson") if (sjson_tpl / "Animations").is_dir() else []:
        if p.name not in map_anim_files:
            mod_other_anims |= set(re.findall(r'\bName\s*=\s*"([^"]+)"', p.read_text(encoding="utf-8", errors="ignore")))
    map_anim_names = set()
    for fname in map_anim_files:
        f = sjson_tpl / "Animations" / fname
        if f.exists():
            map_anim_names |= set(re.findall(r'\bName\s*=\s*"([^"]+)"', f.read_text(encoding="utf-8", errors="ignore")))
    clobbered_anims = sorted(map_anim_names & mod_other_anims)
    if clobbered_anims:
        errors.append(f"MapAnimations SJSON overwrites pre-existing mod animation(s): {clobbered_anims}")

    known_obs |= mod_other_obs | map_obs_names | mod_units
    known_obs |= {"_PlayerUnit", "HeroStart", "HeroEnd", "HeroExit", "LootPoint", "EnemyPoint", "EnemyPointMelee", "CameraClamp",
                  "NPC_Charon_01", "GiftRack",
                  "_Impassable_Oval_TallnessInfinite", "_Impassable_Oval", "_Impassable_Tile64Iso", "_Impassable_Tile64IsoUnitsOnly"}

    missing_obs = sorted({t["Name"] for t in things if t["Name"] and t["Name"] not in known_obs})
    if missing_obs:
        errors.append(f"Unresolved Obstacle names in {thing_bin.name}: {missing_obs[:10]}")

    # Verify MapGroups.sjson hook in main.lua registers this room's map .pkg
    main_lua = clean_mod_dir / "src" / "main.lua"
    if not main_lua.exists() or pkg_name not in main_lua.read_text(encoding="utf-8"):
        errors.append(f"Map package '{pkg_name}' not registered in {main_lua} Game/MapGroups.sjson hook")

    # Verify Biome Lua registration & clean-folder zero-binary rule
    sb_lua = clean_mod_dir / "src" / "Enemies" / "SwornBiomes.lua"
    if not sb_lua.exists() or f'"{room_name}"' not in sb_lua.read_text(encoding="utf-8"):
        errors.append(f"Room '{room_name}' not registered in {sb_lua}")
    # Ensure ZERO generated SWORN map binaries leaked into clean_mod_dir!
    leaked = [p for p in clean_mod_dir.rglob("*") if p.is_file() and p.suffix.lower() in (".thing_bin", ".map_text")]
    if leaked:
        errors.append(f"Generated map binaries leaked into clean git repo: {[str(p.relative_to(clean_mod_dir)) for p in leaked]}")

    # 4. Playability Sanity Audit (reachability, inside walkable NavMesh, zero impassable overlap, sealed perimeter, camera bounds)
    ext = json.loads(extracted_json.read_text(encoding="utf-8"))
    wmin, wmax = ext["walkable_xz_bounds"]["min"], ext["walkable_xz_bounds"]["max"]
    cx, cz = 0.5 * (wmin[0] + wmax[0]), 0.5 * (wmin[1] + wmax[1])
    proj = builder.make_projector(cx, cz, scale=scale, yaw_deg=yaw_deg, x0=6500.0, y0=8800.0)
    h_polys = [[proj(p[0], p[1]) for p in poly] for poly in ext["navmesh"]["polygons"]]
    h_edges = [(proj(e[0][0], e[0][1]), proj(e[1][0], e[1][1])) for e in ext["navmesh"]["boundary_edges"]]

    by_name = {}
    for t in things:
        by_name.setdefault(t["Name"], []).append((t["Location"]["X"], t["Location"]["Y"], t["Id"]))

    for req_marker in ("_PlayerUnit", "HeroStart", "HeroEnd", "LootPoint", "EnemyPoint", "CameraClamp"):
        if req_marker not in by_name:
            errors.append(f"Missing required gameplay marker '{req_marker}' in {thing_bin.name}")

    exit_doors = [t for t in things if t["Name"] and "ExitDoor" in t["Name"]]
    if not exit_doors:
        errors.append(f"No ExitDoor obstacle found in {thing_bin.name}")

    imp_things = [t for t in things if t["Name"] and "Impassable" in t["Name"]]
    imp_pts = [(t["Location"]["X"], t["Location"]["Y"]) for t in imp_things]
    if len(imp_pts) < 12:
        errors.append(f"Insufficient perimeter Impassable hulls ({len(imp_pts)}); perimeter may not be sealed")

    def _point_in_imp_thing(px: float, py: float, t: dict, pad: float = 0.0) -> bool:
        dx = abs(px - t["Location"]["X"])
        dy = abs(py - t["Location"]["Y"])
        sc = float(t.get("Scale", 1.0))
        nm = t["Name"]
        if "Tile64Iso" in nm:
            rx = 64.0 * sc + pad
            ry = 32.0 * sc + pad * 0.5
            return (dx / max(rx, 1e-4) + dy / max(ry, 1e-4)) <= 1.0
        # Fallback oval (_Impassable_Oval: 339 x 160)
        rx = 339.0 * sc + pad
        ry = 160.0 * sc + pad * 0.5
        return ((dx / max(rx, 1e-4)) ** 2 + (dy / max(ry, 1e-4)) ** 2) <= 1.0

    # Check every gameplay marker is inside walkable NavMesh & not overlapping any Impassable hull
    check_markers = []
    for k in ("HeroStart", "HeroEnd", "LootPoint", "EnemyPoint"):
        for x, y, tid in by_name.get(k, []):
            check_markers.append((k, x, y, tid))
    for ed in exit_doors:
        check_markers.append((ed["Name"], ed["Location"]["X"], ed["Location"]["Y"], ed["Id"]))

    for label, mx, my, tid in check_markers:
        if not builder._point_in_any_poly(mx, my, h_polys):
            errors.append(f"Marker {label} (Id={tid}) at ({mx:.0f},{my:.0f}) lies OUTSIDE walkable NavMesh!")
        if any(_point_in_imp_thing(mx, my, it, pad=8.0) for it in imp_things):
            errors.append(f"Marker {label} (Id={tid}) at ({mx:.0f},{my:.0f}) overlaps an Impassable collision hull!")

    # Check CameraClamps enclose all walkable NavMesh vertices
    cam_pts = by_name.get("CameraClamp", [])
    if len(cam_pts) >= 4:
        cxs = [p[0] for p in cam_pts]
        cys = [p[1] for p in cam_pts]
        all_v = [v for poly in h_polys for v in poly]
        if all_v:
            if min(v[0] for v in all_v) < min(cxs) or max(v[0] for v in all_v) > max(cxs) or min(v[1] for v in all_v) < min(cys) or max(v[1] for v in all_v) > max(cys):
                errors.append("CameraClamp rectangle does not fully enclose walkable NavMesh bounds!")

    # Check perimeter seal: nudge midpoint of every exterior boundary edge slightly outward (35u) -> must sit inside an Impassable hull!
    unsealed = 0
    for a, b in h_edges:
        dx, dy = b[0] - a[0], b[1] - a[1]
        elen = math.hypot(dx, dy)
        if elen < 5.0:
            continue
        mx, my = 0.5 * (a[0] + b[0]), 0.5 * (a[1] + b[1])
        n1, n2 = (-dy / elen, dx / elen), (dy / elen, -dx / elen)
        # Pick the outward normal (pointing outside NavMesh)
        out_pt = None
        for nx, ny in (n1, n2):
            tx, ty = mx + nx * 35.0, my + ny * 35.0
            if not builder._point_in_any_poly(tx, ty, h_polys):
                out_pt = (tx, ty)
                break
        if out_pt is not None:
            if not any(_point_in_imp_thing(out_pt[0], out_pt[1], it, pad=10.0) for it in imp_things):
                unsealed += 1
    if unsealed > 0:
        errors.append(f"Perimeter seal check failed: {unsealed}/{len(h_edges)} exterior boundary edges have an unsealed gap!")

    # 5. Generate Side-by-Side 2D Visual Layout Diagnostic PNG
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(15, 7), facecolor="#111618")
    for ax in (ax1, ax2):
        ax.set_facecolor("#161d20")
        ax.tick_params(colors="#a8b8b2", labelsize=8)
        for sp in ax.spines.values():
            sp.set_color("#334448")

    # Left panel: Extracted SWORN Unity XZ layout (meters)
    ax1.set_title(f"SWORN Source: {ext['map_name']} (Unity X-Z meters)", color="#e5efe8", fontsize=12, pad=10)
    for poly in ext["navmesh"]["polygons"]:
        ax1.add_patch(MplPoly(poly, closed=True, facecolor="#2c5e4a", edgecolor="#489274", alpha=0.65, lw=0.7))
    for a, b in ext["navmesh"]["boundary_edges"]:
        ax1.plot([a[0], b[0]], [a[1], b[1]], color="#ff7766", lw=1.6)
    if ext["player_spawns"]:
        ax1.scatter([p["pos"][0] for p in ext["player_spawns"]], [p["pos"][2] for p in ext["player_spawns"]], c="#33ddff", s=65, marker="^", zorder=6, label="Player Spawn")
    if ext["combat_spawns"]:
        ax1.scatter([p["pos"][0] for p in ext["combat_spawns"]], [p["pos"][2] for p in ext["combat_spawns"]], c="#ff5555", s=45, marker="x", zorder=6, label="Combat Spawns")
    if ext["reward_points"]:
        ax1.scatter([p["pos"][0] for p in ext["reward_points"]], [p["pos"][2] for p in ext["reward_points"]], c="#ffd955", s=85, marker="*", zorder=7, label="Blessing Reward")
    if ext["exit_portals"]:
        ax1.scatter([p["pos"][0] for p in ext["exit_portals"]], [p["pos"][2] for p in ext["exit_portals"]], c="#44ff99", s=95, marker="D", zorder=7, label="Exit Portal")
    ax1.set_aspect("equal", adjustable="box")
    ax1.invert_yaxis()  # So -Z (forward/exit) is toward top!
    ax1.legend(loc="lower right", facecolor="#1d262a", edgecolor="#44555a", labelcolor="#e0ece6", fontsize=8)

    # Right panel: Generated Hades II .thing_bin Isometric Overlay (exact diamond collision footprints!)
    ax2.set_title(f"Hades II Generated: {room_name}.thing_bin ({len(things)} Things)", color="#e5efe8", fontsize=12, pad=10)
    for it in imp_things:
        ix, iy = it["Location"]["X"], it["Location"]["Y"]
        sc = float(it.get("Scale", 1.0))
        if "Tile64Iso" in it["Name"]:
            rx, ry = 64.0 * sc, 32.0 * sc
            fc = "#3399ff" if "UnitsOnly" in it["Name"] else "#dd4433"
            ec = "#55bbff" if "UnitsOnly" in it["Name"] else "#ff7766"
            ax2.add_patch(MplPoly([(ix, iy - ry), (ix + rx, iy), (ix, iy + ry), (ix - rx, iy)], closed=True, facecolor=fc, edgecolor=ec, alpha=0.35, lw=0.4, zorder=2))
        else:
            ax2.add_patch(MplCircle((ix, iy), radius=65.0, facecolor="#ff5544", edgecolor="none", alpha=0.35, zorder=2))
    for poly in h_polys:
        ax2.add_patch(MplPoly(poly, closed=True, facecolor="#2c8860", edgecolor="#55dd99", alpha=0.65, lw=0.8, zorder=3))
    prop_pts = [(t["Location"]["X"], t["Location"]["Y"]) for t in things if t["Name"] and t["Name"].startswith("SwornProp_")]
    if prop_pts:
        ax2.scatter([p[0] for p in prop_pts], [p[1] for p in prop_pts], c="#88b878", s=28, marker="s", alpha=0.75, zorder=4, label=f"Static Props ({len(prop_pts)})")
    if cam_pts:
        cxs = [p[0] for p in cam_pts]
        cys = [p[1] for p in cam_pts]
        rect_x = [min(cxs), max(cxs), max(cxs), min(cxs), min(cxs)]
        rect_y = [min(cys), min(cys), max(cys), max(cys), min(cys)]
        ax2.plot(rect_x, rect_y, "--", color="#aaaaff", lw=1.2, label="CameraClamp")
    if "HeroStart" in by_name:
        ax2.scatter([p[0] for p in by_name["HeroStart"]], [p[1] for p in by_name["HeroStart"]], c="#33ddff", s=75, marker="^", zorder=6, label="HeroStart")
    if "EnemyPoint" in by_name:
        ax2.scatter([p[0] for p in by_name["EnemyPoint"]], [p[1] for p in by_name["EnemyPoint"]], c="#ff5555", s=50, marker="x", zorder=6, label=f"EnemyPoints ({len(by_name['EnemyPoint'])})")
    if "LootPoint" in by_name:
        ax2.scatter([p[0] for p in by_name["LootPoint"]], [p[1] for p in by_name["LootPoint"]], c="#ffd955", s=95, marker="*", zorder=7, label="LootPoint")
    if exit_doors:
        ax2.scatter([e["Location"]["X"] for e in exit_doors], [e["Location"]["Y"] for e in exit_doors], c="#44ff99", s=105, marker="D", zorder=7, label="SWORN ExitDoor")
    ax2.set_aspect("equal", adjustable="box")
    ax2.invert_yaxis()  # Hades II screen Y increases downward
    ax2.legend(loc="lower right", facecolor="#1d262a", edgecolor="#44555a", labelcolor="#e0ece6", fontsize=8)

    plt.tight_layout()
    preview_out.parent.mkdir(parents=True, exist_ok=True)
    plt.savefig(preview_out, dpi=140, facecolor=fig.get_facecolor())
    plt.close(fig)

    print(f"[validate_map_playability] Saved 2D diagnostic preview: {preview_out}")
    print(f"  Things={len(things)} | Impassables={len(imp_pts)} | EnemyPoints={len(by_name.get('EnemyPoint', []))} | ExitDoors={len(exit_doors)} | UnsealedEdges={unsealed}")
    if warnings:
        for w in warnings:
            print("  [WARN]", w)
    if errors:
        print(f"[validate_map_playability] FAILED ({len(errors)} error(s)):")
        for e in errors:
            print("  -", e)
        return False
    print(f"[validate_map_playability] PASSED: {room_name} is playable, sealed, and cross-referenced!")
    return True


def main(argv=None):
    ap = argparse.ArgumentParser(description="Validate playability, SGB1 integrity, cross-references, and generate 2D diagnostic layout PNG.")
    ap.add_argument("--room-name", required=True)
    ap.add_argument("--biome", default="R")
    ap.add_argument("--extracted-json", type=Path, required=True)
    ap.add_argument("--clean-mod-dir", type=Path, required=True)
    ap.add_argument("--active-mod-dir", type=Path, required=True)
    ap.add_argument("--hades-content", type=Path, default=builder.DEFAULT_HADES_CONTENT)
    ap.add_argument("--preview-out", type=Path, required=True)
    ap.add_argument("--scale", type=float, default=110.0)
    ap.add_argument("--yaw-deg", type=float, default=45.0)
    args = ap.parse_args(argv)
    ok = validate_map(
        args.room_name, args.biome, args.extracted_json,
        args.clean_mod_dir, args.active_mod_dir, args.hades_content,
        args.preview_out, args.scale, args.yaw_deg,
    )
    raise SystemExit(0 if ok else 1)


if __name__ == "__main__":
    main()
