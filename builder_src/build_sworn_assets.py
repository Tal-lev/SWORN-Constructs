"""Standalone, zero-dependency SWORN -> Hades II asset builder (SwornAssetBuilder.exe).

Auto-detects whether it is running inside an r2modman / ReturnOfModding profile
or a local Hades II\\Content\\Mods\\<ModGUID> folder, dynamically locates local
SWORN and Hades II installations (never redistributing SWORN or Hades II binaries),
executes all recipes in conversion_manifest.json in-process (models, shadows,
2D VFX atlases via bundled deppth2, and FMOD audio bank), verifies collisions,
texture parity, and shadow budget, deploys sjson_templates -> Hell2Modding-SJSON,
and writes build_state.json + sworn_builder.log.
"""
import argparse
import ctypes
import datetime
import json
import os
import re
import shutil
import struct
import sys
import tempfile
import traceback
import types as _types
import winreg
from pathlib import Path

# UnityPy.export.AudioClipConverter unconditionally imports fmod_toolkit, which we never use
# (SWORN uses Wwise .bnk decoded in pure Python + live-verified against the player's Hades II fmodstudio.dll).
# Stubbing fmod_toolkit avoids bundling any third-party FMOD DLL inside SwornAssetBuilder.exe.
sys.modules.setdefault("fmod_toolkit", _types.ModuleType("fmod_toolkit"))

# Ensure sibling modules work both unfrozen (builder_src/) and frozen (PyInstaller --onedir)
if getattr(sys, "frozen", False):
    APP_DIR = Path(sys.executable).resolve().parent
    INTERNAL_DIR = Path(getattr(sys, "_MEIPASS", APP_DIR / "_internal"))
else:
    APP_DIR = Path(__file__).resolve().parent
    INTERNAL_DIR = APP_DIR
if str(APP_DIR) not in sys.path:
    sys.path.insert(0, str(APP_DIR))
if not getattr(sys, "frozen", False):
    # When invoked directly from .agents/skills/sworn-mod-packager/scripts/, also locate sibling skill scripts
    _skills_root = APP_DIR.parent.parent
    for _sib in ("sworn-to-hades2-model", "sworn-to-hades2-vfx", "sworn-to-hades2-map"):
        _sib_scripts = _skills_root / _sib / "scripts"
        if _sib_scripts.is_dir() and str(_sib_scripts) not in sys.path:
            sys.path.insert(0, str(_sib_scripts))

import lz4.block
import UnityPy
from deppth2 import deppth2 as d2_core
from deppth2 import texpacking as d2_texpacking

import build_hades2_map
import build_sworn_audio_bank
import extract_sworn_vfx
import optimize_gpk_shadows
import pack_combined_gpk
import png_to_hades2_pkg
import resolve_map_objects
import transform_vfx
import unity_to_hades2

BUILD_SCHEMA_VERSION = 1
DEFAULT_SWORN_STEAM = r"C:\Program Files (x86)\Steam\steamapps\common\SWORN"
DEFAULT_HADES2_STEAM = r"C:\Program Files (x86)\Steam\steamapps\common\Hades II\Content"
SHADOW_VB_CAP_MB = 10.00


class TeeLogger:
    def __init__(self, log_path: Path):
        self.log_path = log_path
        log_path.parent.mkdir(parents=True, exist_ok=True)
        self._fh = log_path.open("w", encoding="utf-8")

    def log(self, msg: str):
        ts = datetime.datetime.now().strftime("%H:%M:%S")
        line = f"[{ts}] {msg}"
        print(line, flush=True)
        self._fh.write(line + "\n")
        self._fh.flush()

    def close(self):
        try:
            self._fh.close()
        except Exception:
            pass


def detect_layout(builder_dir: Path, data_dir_arg: str | None, config_arg: str | None):
    """Detect r2modman ReturnOfModding layout vs local Mods/<GUID>/ layout."""
    # Case 1: ...\ReturnOfModding\plugins\<ModGUID>\builder
    if (
        builder_dir.name.lower() == "builder"
        and builder_dir.parent.parent.name.lower() == "plugins"
        and builder_dir.parent.parent.parent.name.lower() == "returnofmodding"
    ):
        mod_guid = builder_dir.parent.name
        rom_root = builder_dir.parent.parent.parent
        mode = "r2modman"
        default_data = rom_root / "plugins_data" / mod_guid
        default_cfg = rom_root / "config" / f"{mod_guid}.cfg"
    # Case 2: ...\Hades II\Content\Mods\<ModGUID>\builder
    elif builder_dir.name.lower() == "builder" and (builder_dir.parent / "src").exists():
        mod_guid = builder_dir.parent.name
        mode = "local_mods"
        default_data = builder_dir.parent / "data"
        default_cfg = builder_dir.parent / "src" / "config.lua"
    else:
        mod_guid = builder_dir.parent.name
        mode = "custom"
        default_data = builder_dir.parent / "data"
        default_cfg = builder_dir.parent / "src" / "config.lua"

    data_dir = Path(data_dir_arg).resolve() if data_dir_arg else default_data.resolve()
    cfg_path = Path(config_arg).resolve() if config_arg else default_cfg.resolve()
    return mode, mod_guid, data_dir, cfg_path


def read_sworn_path_from_config(cfg_path: Path) -> str | None:
    if not cfg_path or not cfg_path.exists():
        return None
    txt = cfg_path.read_text(encoding="utf-8", errors="ignore")
    # Matches both Chalk TOML-like `.cfg` (SwornInstallPath = "...") and Lua `config.lua`
    m = re.search(r'SwornInstallPath\s*=\s*["\']([^"\']+)["\']', txt)
    if m:
        return m.group(1).replace("\\\\", "\\")
    return None


def discover_steam_libraries() -> list[Path]:
    steam_roots = []
    reg_locs = [
        (winreg.HKEY_CURRENT_USER, r"Software\Valve\Steam", "SteamPath"),
        (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\WOW6432Node\Valve\Steam", "InstallPath"),
        (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Valve\Steam", "InstallPath"),
    ]
    for hive, subkey, valname in reg_locs:
        try:
            with winreg.OpenKey(hive, subkey) as k:
                val, _ = winreg.QueryValueEx(k, valname)
                if val:
                    p = Path(val)
                    if p.exists() and p not in steam_roots:
                        steam_roots.append(p)
        except OSError:
            pass
    for fallback in (Path(r"C:\Program Files (x86)\Steam"), Path(r"C:\Program Files\Steam")):
        if fallback.exists() and fallback not in steam_roots:
            steam_roots.append(fallback)

    libs = []
    for sr in steam_roots:
        if sr not in libs:
            libs.append(sr)
        vdf = sr / "steamapps" / "libraryfolders.vdf"
        if vdf.exists():
            txt = vdf.read_text(encoding="utf-8", errors="ignore")
            for m in re.finditer(r'"path"\s+"([^"]+)"', txt):
                lp = Path(m.group(1).replace("\\\\", "\\"))
                if lp.exists() and lp not in libs:
                    libs.append(lp)
    return libs


def is_valid_sworn_dir(p: Path) -> bool:
    return (p / "SWORN_Data" / "StreamingAssets" / "aa" / "StandaloneWindows64").is_dir()


def is_valid_hades2_content(p: Path) -> bool:
    return (p / "GR2" / "_Optimized" / "Blank.sdb").is_file()


def resolve_sworn_dir(cli_arg: str | None, cfg_path: Path, non_interactive: bool, logger: TeeLogger) -> Path:
    if cli_arg:
        p = Path(cli_arg)
        if is_valid_sworn_dir(p):
            logger.log(f"Resolved SWORN directory via CLI --sworn-dir: {p}")
            return p.resolve()
        raise FileNotFoundError(
            f"Explicit --sworn-dir is not a valid SWORN installation (missing SWORN_Data\\StreamingAssets\\aa\\StandaloneWindows64): {cli_arg}"
        )
    candidates = []
    cfg_val = read_sworn_path_from_config(cfg_path)
    if cfg_val:
        candidates.append((f"config ({cfg_path.name})", Path(cfg_val)))
    candidates.append(("Default Steam path", Path(DEFAULT_SWORN_STEAM)))
    for lib in discover_steam_libraries():
        candidates.append((f"Steam library ({lib})", lib / "steamapps" / "common" / "SWORN"))

    seen = set()
    for label, cand in candidates:
        key = str(cand).lower()
        if key in seen:
            continue
        seen.add(key)
        if is_valid_sworn_dir(cand):
            logger.log(f"Resolved SWORN directory via {label}: {cand}")
            return cand.resolve()

    if non_interactive:
        raise FileNotFoundError(
            "Could not locate SWORN installation automatically. Pass --sworn-dir or set SwornInstallPath in your mod config."
        )

    print("\nCould not auto-detect SWORN. Enter the full path to your SWORN folder (containing SWORN_Data):")
    while True:
        entered = input("SWORN install path> ").strip().strip('"')
        if entered and is_valid_sworn_dir(Path(entered)):
            logger.log(f"Resolved SWORN directory via user prompt: {entered}")
            return Path(entered).resolve()
        print("  Invalid path (SWORN_Data\\StreamingAssets\\aa\\StandaloneWindows64 not found). Try again:")


def resolve_hades2_content(cli_arg: str | None, builder_dir: Path, non_interactive: bool, logger: TeeLogger) -> Path:
    candidates = []
    if cli_arg:
        p = Path(cli_arg)
        candidates.append(("CLI --hades2-dir", p / "Content" if (p / "Content").is_dir() else p))
    # Walk parents in case we're inside Hades II\Content\Mods\<Mod>\builder
    for anc in builder_dir.parents:
        if anc.name.lower() == "content" and is_valid_hades2_content(anc):
            candidates.append(("Parent Hades II\\Content", anc))
            break
    candidates.append(("Default Steam path", Path(DEFAULT_HADES2_STEAM)))
    for lib in discover_steam_libraries():
        candidates.append((f"Steam library ({lib})", lib / "steamapps" / "common" / "Hades II" / "Content"))

    seen = set()
    for label, cand in candidates:
        key = str(cand).lower()
        if key in seen:
            continue
        seen.add(key)
        if is_valid_hades2_content(cand):
            logger.log(f"Resolved Hades II\\Content via {label}: {cand}")
            return cand.resolve()

    if non_interactive:
        raise FileNotFoundError("Could not locate Hades II\\Content automatically. Pass --hades2-dir.")

    print("\nCould not auto-detect Hades II. Enter the full path to your Hades II folder (or Hades II\\Content):")
    while True:
        entered = input("Hades II path> ").strip().strip('"')
        p = Path(entered)
        if (p / "Content").is_dir():
            p = p / "Content"
        if entered and is_valid_hades2_content(p):
            logger.log(f"Resolved Hades II\\Content via user prompt: {p}")
            return p.resolve()
        print("  Invalid path (GR2\\_Optimized\\Blank.sdb not found). Try again:")


def find_granny_dll_in_hades2(hades2_content: Path) -> Path:
    for cand in [
        hades2_content / "Ship" / "granny2_x64.dll",
        hades2_content.parent / "Ship" / "granny2_x64.dll",
        hades2_content / "Release" / "granny2_x64.dll",
        hades2_content.parent / "Release" / "granny2_x64.dll",
    ]:
        if cand.is_file():
            return cand
    raise FileNotFoundError(f"granny2_x64.dll not found under {hades2_content} or {hades2_content.parent}")


def pack_vfx_pkg_inprocess(
    src_dir: Path,
    pkg_name: str,
    out_pkg: Path,
    codec: str = "BC7",
    no_dir_prefix: bool = False,
    logger: TeeLogger | None = None,
):
    """Pack a staging directory of 2D VFX PNGs into .pkg + .pkg_manifest using bundled deppth2 in-process."""
    out_pkg.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=f"sworn_d2_{pkg_name}_") as td_str:
        td = Path(td_str)
        pack_work = td / "work"
        pack_work.mkdir()
        target_dir = pack_work / pkg_name

        # Copy source PNG tree into isolated work dir
        src_copy = td / "src"
        shutil.copytree(src_dir, src_copy)

        prev_cwd = os.getcwd()
        try:
            os.chdir(pack_work)
            if no_dir_prefix:
                d2_texpacking.build_atlases_hades(str(src_copy), pkg_name, False, False, codec=codec)
                # Strip leading "<pkg_name>\\" prefix from sprite paths in manifest JSONs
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
                d2_core.pack(str(target_dir), f"{pkg_name}.pkg", logger=lambda s: None, codec=codec)
            else:
                d2_texpacking.build_atlases_hades(str(src_copy), pkg_name, True, False, codec=codec)
        finally:
            os.chdir(prev_cwd)

        built_pkg = pack_work / f"{pkg_name}.pkg"
        built_man = pack_work / f"{pkg_name}.pkg_manifest"
        if not built_pkg.is_file() or not built_man.is_file():
            raise RuntimeError(f"deppth2 did not produce {pkg_name}.pkg and .pkg_manifest")

        shutil.copy2(built_pkg, out_pkg)
        shutil.copy2(built_man, out_pkg.with_suffix(".pkg_manifest"))
        if logger:
            logger.log(
                f"  Packed 2D VFX package {pkg_name}.pkg ({out_pkg.stat().st_size / (1024*1024):.2f} MB, codec={codec}, no_dir_prefix={no_dir_prefix})"
            )


def verify_built_outputs(data_dir: Path, hades2_content: Path, granny_dll: Path, ref_sdb: Path, built_gpks: list[Path], logger: TeeLogger):
    """Run all Hades II engine guardrails: vanilla collision, texture key parity, manifest cleanliness, shadow VB cap."""
    # 1. Vanilla .gpk collision guard
    vanilla_dir = hades2_content / "GR2" / "_Optimized"
    vanilla_names = {p.name.lower() for p in vanilla_dir.glob("*.gpk")}
    collisions = [g.name for g in built_gpks if g.name.lower() in vanilla_names]
    if collisions:
        raise RuntimeError(f"Vanilla .gpk filename collision detected: {collisions}")
    logger.log(f"  [PASS] Vanilla .gpk collision check: 0 collisions across {len(built_gpks)} models")

    # 2. Index all GR2\<Tex> entries across generated .pkg files & check .pkg_manifest cleanliness
    pkg_textures = {}
    for pkg_p in sorted(data_dir.glob("*.pkg")):
        for ap, payload in png_to_hades2_pkg.read_pkg_entries(pkg_p):
            if ap.startswith("GR2\\"):
                magic = payload[:4].decode("ascii", "replace")
                if magic == "XNBw" and len(payload) >= 30:
                    fmt, w, h, mips, _ = struct.unpack_from("<5I", payload, 10)
                    pkg_textures[ap] = (pkg_p.name, w, h, mips, fmt)

    for man_p in sorted(data_dir.glob("*.pkg_manifest")):
        raw_man = man_p.read_bytes()
        if b"GR2\\" in raw_man or b"GR2/" in raw_man:
            raise RuntimeError(f"3D texture key leaked into 2D .pkg_manifest: {man_p.name}")
    logger.log(f"  [PASS] .pkg_manifest cleanliness check: 0 GR2\\ entries across {len(list(data_dir.glob('*.pkg_manifest')))} manifests")

    # 3. Inspect every built .gpk for texture parity + shadow vertex budget
    gl = unity_to_hades2.GrannyLib(str(granny_dll), str(ref_sdb))
    total_shadow_verts = 0
    missing_tex = []
    bad_tex_fmt = []

    for gpk_p in sorted(built_gpks):
        ents = unity_to_hades2.read_gpk_entries(gpk_p)
        sdb_file, sdb_ptr, _keep = optimize_gpk_shadows.load_sibling_sdb(gl, gpk_p)
        try:
            for ename, comp in ents:
                gr2 = lz4.block.decompress(comp, uncompressed_size=32 * 1024 * 1024)
                buf = ctypes.create_string_buffer(gr2, len(gr2))
                gf = gl.g.GrannyReadEntireFileFromMemory(len(gr2), buf)
                if not gf:
                    raise RuntimeError(f"Granny failed reading {gpk_p.name}::{ename}")
                try:
                    if sdb_ptr:
                        gl.g.GrannyRemapFileStrings(gf, sdb_ptr)
                    fi = gl.g.GrannyGetFileInfo(gf)
                    vals = struct.unpack_from("<3Q" + "iQ" * 9 + "2Q", ctypes.string_at(fi, 148), 0)
                    mesh_cnt, mod_cnt = vals[13], vals[15]
                finally:
                    gl.g.GrannyFreeFile(gf)

                if mesh_cnt >= 1 and mod_cnt >= 1:
                    info = optimize_gpk_shadows.extract_gr2_model_data(gl, gr2, sdb_ptr=sdb_ptr)
                    sv = info["orig_shadow_vc"] if info["m1_name"] else 0
                    total_shadow_verts += sv
                    tex_gr2 = info["tex"][0]  # e.g. GR2/Monk_Base_Albedo.png
                    if tex_gr2.startswith("GR2/") and tex_gr2.endswith(".png"):
                        expected_key = "GR2\\" + tex_gr2[4:-4]
                        if expected_key not in pkg_textures:
                            missing_tex.append(f"{gpk_p.name}::{ename} -> {expected_key}")
                        else:
                            pname, w, h, mips, fmt = pkg_textures[expected_key]
                            if (w, h, mips, fmt) != (512, 512, 6, 28):
                                bad_tex_fmt.append(f"{expected_key} in {pname}: {w}x{h} mips={mips} fmt={fmt}")
        finally:
            if sdb_file:
                gl.g.GrannyFreeFile(sdb_file)

    if missing_tex:
        raise RuntimeError(f"Missing .pkg textures for .gpk meshes: {missing_tex[:10]}")
    if bad_tex_fmt:
        raise RuntimeError(f"Invalid 3D texture format (expected 512x512 BC7 6-mip fmt=28): {bad_tex_fmt[:10]}")

    shadow_mb = (total_shadow_verts * 20) / (1024 * 1024)
    if shadow_mb >= SHADOW_VB_CAP_MB:
        raise RuntimeError(f"Shadow vertex budget exceeded cap: {shadow_mb:.2f} MB >= {SHADOW_VB_CAP_MB:.2f} MB")

    logger.log(f"  [PASS] .gr2 <-> .pkg texture key parity: all {len(pkg_textures)} 3D textures verified (512x512 BC7 6-mip)")
    logger.log(f"  [PASS] Shadow vertex budget: {total_shadow_verts:,} verts (~{shadow_mb:.3f} MB / {SHADOW_VB_CAP_MB:.2f} MB cap)")
    return round(shadow_mb, 4), total_shadow_verts


def run_build(args) -> int:
    builder_dir = APP_DIR
    mode, mod_guid, data_dir, cfg_path = detect_layout(builder_dir, args.data_dir, args.config_file)
    data_dir.mkdir(parents=True, exist_ok=True)
    logger = TeeLogger(data_dir / "sworn_builder.log")

    try:
        logger.log("=" * 68)
        logger.log(f"SWORN Asset Builder ({mod_guid}) | layout={mode}")
        logger.log(f"Builder dir : {builder_dir}")
        logger.log(f"Data output : {data_dir}")
        logger.log(f"Config path : {cfg_path} (exists={cfg_path.exists()})")
        logger.log("=" * 68)

        manifest_path = Path(args.manifest).resolve() if args.manifest else (builder_dir / "conversion_manifest.json")
        recipes_root = Path(args.recipes_dir).resolve() if args.recipes_dir else (builder_dir / "recipes")
        if not manifest_path.is_file():
            raise FileNotFoundError(f"conversion_manifest.json not found at {manifest_path}")

        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        slice_id = manifest.get("slice_id", "monk_wirral_v1")
        mod_version = manifest.get("mod_version", "0.1.0")
        assets = manifest.get("assets", [])
        packages_cfg = manifest.get("packages", {})

        sworn_dir = resolve_sworn_dir(args.sworn_dir, cfg_path, args.non_interactive, logger)
        hades2_content = resolve_hades2_content(args.hades2_dir, builder_dir, args.non_interactive, logger)
        granny_dll = find_granny_dll_in_hades2(hades2_content)
        ref_sdb = hades2_content / "GR2" / "_Optimized" / "Blank.sdb"
        sworn_aa_dir = sworn_dir / "SWORN_Data" / "StreamingAssets" / "aa" / "StandaloneWindows64"

        logger.log(f"Granny DLL  : {granny_dll}")
        logger.log(f"Ref SDB     : {ref_sdb}")
        logger.log(f"Slice       : {slice_id} (v{mod_version}, {len(assets)} manifest recipes)")

        vfx_assets = [a for a in assets if a.get("layer_role") not in {"3d_model", "attached_prop", "model_texture", "fmod_audio_bank", "hades2_native_map"}]
        model_assets = [a for a in assets if a.get("layer_role") in {"3d_model", "attached_prop"}]
        model_texture_assets = [a for a in assets if a.get("layer_role") == "model_texture"]
        audio_assets = [a for a in assets if a.get("layer_role") == "fmod_audio_bank"]
        map_assets = [a for a in assets if a.get("layer_role") == "hades2_native_map"]
        # Biome packages that also host map Tilesets\<Biome>\ are packed ONCE after Phase C2 stages map props & terrain!
        map_target_pkgs: set[str] = {
            a.get("outputs", {}).get("pkg_name") or build_hades2_map.get_biome_pkg_info(a.get("transform", {}).get("biome", "R"))[0]
            for a in map_assets
        }
        pkgs_to_pack: dict[str, Path] = {}
        deferred_merge_queues: dict[str, list[Path]] = {}

        built_gpks: list[Path] = []
        built_files_rel: set[str] = set()

        with tempfile.TemporaryDirectory(prefix="swb_") as tmp_str:
            tmp = Path(tmp_str)

            # -----------------------------------------------------------------
            # PHASE A: Extract & Transform 2D VFX + Icons, Pack .pkg/.pkg_manifest
            # -----------------------------------------------------------------
            if vfx_assets:
                logger.log(f"\n[1/5] Extracting & transforming {len(vfx_assets)} 2D VFX & icon recipes...")
                raw_cache = {}
                batch_spec = []
                for entry in vfx_assets:
                    for src in entry["sources"]:
                        key = (src["bundle"], src["asset_name"], src["asset_type"])
                        if key not in raw_cache:
                            ext = ".png" if src["asset_type"] == "Texture2D" else ".obj" if src["asset_type"] == "Mesh" else ".json"
                            raw_path = tmp / "raw" / Path(src["bundle"]).stem / f"{src['asset_name']}{ext}"
                            raw_cache[key] = str(raw_path)
                            batch_spec.append({
                                "bundle": src["bundle"],
                                "asset_name": src["asset_name"],
                                "asset_type": src["asset_type"],
                                "out": str(raw_path),
                            })

                spec_json = tmp / "_extract_batch_spec.json"
                spec_json.write_text(json.dumps(batch_spec, indent=2), encoding="utf-8")
                extract_sworn_vfx.cmd_extract_batch(
                    argparse.Namespace(sworn_dir=str(sworn_dir), spec_json=str(spec_json))
                )
                logger.log(f"  Extracted {len(batch_spec)} unique SWORN source textures/meshes.")

                for idx, entry in enumerate(vfx_assets, 1):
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
                    pkg_name = entry["outputs"].get("pkg_name")
                    # Strip assets_generated/processed/ prefix to keep staging paths well under Windows MAX_PATH (260 chars)
                    short_rel = first_rel[len("assets_generated/processed/"):] if first_rel.startswith("assets_generated/processed/") else first_rel
                    if len(rel_paths) > 1:
                        base_no_ext = os.path.splitext(short_rel)[0]
                        out_arg = str(tmp / "p" / (base_no_ext[:-4] if base_no_ext.endswith("0001") else base_no_ext))
                    else:
                        out_arg = str(tmp / "p" / short_rel)

                    tr = entry["transform"]
                    cli = list(tr["cli_args"]) + ["--inputs"] + raw_inputs + ["--out", out_arg]
                    if mesh_input:
                        cli += ["--mesh-input", mesh_input]
                    if entry.get("original_overlay"):
                        ov_p = builder_dir / entry["original_overlay"]
                        if ov_p.exists():
                            cli += ["--overlay", str(ov_p)]

                    transform_vfx.run_from_argv(cli)
                    if pkg_name:
                        pkgs_to_pack[pkg_name] = tmp / "p" / pkg_name

                immediate_pkgs = {k: v for k, v in pkgs_to_pack.items() if k not in map_target_pkgs}
                logger.log(
                    f"  Transformed all {len(vfx_assets)} 2D VFX/icon recipes. Packing {len(immediate_pkgs)} standalone .pkg atlases "
                    f"(deferring {len(pkgs_to_pack) - len(immediate_pkgs)} biome package(s) until map Tilesets are staged)..."
                )
                for pkg_name, stg_dir in sorted(immediate_pkgs.items()):
                    pcfg = packages_cfg.get(pkg_name, {})
                    codec = pcfg.get("codec", "BC7")
                    no_dir_prefix = bool(pcfg.get("no_dir_prefix", False))
                    out_pkg = data_dir / f"{pkg_name}.pkg"
                    pack_vfx_pkg_inprocess(stg_dir, pkg_name, out_pkg, codec=codec, no_dir_prefix=no_dir_prefix, logger=logger)
                    built_files_rel.add(f"{pkg_name}.pkg")
                    built_files_rel.add(f"{pkg_name}.pkg_manifest")

            # -----------------------------------------------------------------
            # PHASE B: Build 3D Models (.gpk/.sdb) & 3D BC7 Textures (.pkg)
            # -----------------------------------------------------------------
            if model_assets:
                logger.log(f"\n[2/5] Converting {len(model_assets)} 3D models & attached weapons...")
                merge_queues: dict[str, list[Path]] = {}

                for entry in model_assets:
                    aid = entry["asset_id"]
                    tr = entry["transform"]
                    cli = tr.get("cli_args", [])
                    recipe_rel = None
                    for i, tok in enumerate(cli):
                        if tok == "--recipe" and i + 1 < len(cli):
                            recipe_rel = cli[i + 1].replace("\\", "/")
                            break
                    if not recipe_rel:
                        raise RuntimeError(f"Model recipe {aid} missing --recipe in cli_args")

                    rpath = builder_dir / recipe_rel
                    if not rpath.is_file() and recipe_rel.startswith("assets_original/recipes/"):
                        rpath = recipes_root / recipe_rel[len("assets_original/recipes/"):]
                    if not rpath.is_file():
                        raise FileNotFoundError(f"Recipe JSON not found for {aid}: {rpath}")

                    recipe = json.loads(rpath.read_text(encoding="utf-8"))
                    sub_out = tmp / "models" / aid
                    sub_out.mkdir(parents=True, exist_ok=True)
                    summary = pack_combined_gpk.build_combined_from_recipe(
                        recipe,
                        sworn_dir=sworn_aa_dir,
                        mod_dir=builder_dir,
                        out_dir=sub_out,
                        granny_dll=str(granny_dll),
                        ref_sdb=str(ref_sdb),
                        save_png=False,
                    )

                    # Deploy .gpk and optional .sdb into data_dir
                    gpk_src = Path(summary["gpk"])
                    gpk_dst = data_dir / gpk_src.name
                    shutil.copy2(gpk_src, gpk_dst)
                    built_gpks.append(gpk_dst)
                    built_files_rel.add(gpk_src.name)

                    if summary.get("sdb"):
                        sdb_src = Path(summary["sdb"])
                        shutil.copy2(sdb_src, data_dir / sdb_src.name)
                        built_files_rel.add(sdb_src.name)

                    outs = entry.get("outputs", {})
                    merged_into = outs.get("merged_into_pkg")
                    if merged_into:
                        target_pkg_name = Path(merged_into).name
                        for pstr in summary.get("pkgs", []):
                            merge_queues.setdefault(target_pkg_name, []).append(Path(pstr))
                    else:
                        for pstr in summary.get("pkgs", []):
                            psrc = Path(pstr)
                            shutil.copy2(psrc, data_dir / psrc.name)
                            built_files_rel.add(psrc.name)

                    logger.log(
                        f"  Built {gpk_src.name} ({summary['entry_count']} entries: {len(summary['meshes'])} meshes + {summary['clip_count']} clips)"
                    )

                # Merge 3D textures into standalone .pkg files now; defer biome .pkg merges until after Phase C2!
                for target_pkg_name, src_pkgs in sorted(merge_queues.items()):
                    if Path(target_pkg_name).stem in map_target_pkgs:
                        deferred_merge_queues.setdefault(target_pkg_name, []).extend(src_pkgs)
                        continue
                    target_pkg = data_dir / target_pkg_name
                    merged = dict(png_to_hades2_pkg.read_pkg_entries(target_pkg)) if target_pkg.exists() else {}
                    added_3d = 0
                    for sp in src_pkgs:
                        for ap, payload in png_to_hades2_pkg.read_pkg_entries(sp):
                            merged[ap] = payload
                            added_3d += 1
                    png_to_hades2_pkg.write_pkg(target_pkg, list(merged.items()))
                    built_files_rel.add(target_pkg_name)
                    logger.log(f"  Merged {added_3d} 3D GR2\\ textures into {target_pkg_name} ({len(merged)} total entries)")

            # -----------------------------------------------------------------
            # PHASE B2: Build Standalone 3D Recolor Texture Packages (.pkg)
            # -----------------------------------------------------------------
            if model_texture_assets:
                import UnityPy
                UnityPy.config.FALLBACK_UNITY_VERSION = "2022.3.28f1"
                logger.log(f"\n[2b/5] Building {len(model_texture_assets)} standalone 3D texture package(s)...")
                for entry in model_texture_assets:
                    tr = entry.get("transform", {})
                    mode = tr.get("mode", "")
                    if mode != "cloth_recolor_pkg":
                        raise RuntimeError(f"Unsupported model_texture mode {mode!r} in {entry.get('asset_id')}")
                    src = entry["sources"][0]
                    bundle_path = sworn_aa_dir / src["bundle"]
                    env_t = UnityPy.load(str(bundle_path))
                    base_tex = None
                    for obj in env_t.objects:
                        if obj.type.name == "Texture2D":
                            tx = obj.read()
                            if tx.m_Name == src["asset_name"]:
                                base_tex = tx.image.convert("RGBA")
                                break
                    if base_tex is None:
                        raise RuntimeError(f"Texture2D '{src['asset_name']}' not found in {bundle_path}")

                    mask_cfg = tr.get("mask", {})
                    pkg_entries_out: list[tuple[str, bytes]] = []
                    for var in tr.get("variants", []):
                        tex_name = var["tex_name"]
                        rgb = tuple(int(c) for c in var["rgb"])
                        boost = float(var.get("brightness_boost", 1.05))
                        recol_img = png_to_hades2_pkg.apply_white_cloth_recolor(
                            base_tex,
                            rgb,
                            lum_min=float(mask_cfg.get("lum_min", 0.46)),
                            lum_ramp=float(mask_cfg.get("lum_ramp", 0.10)),
                            sat_max=float(mask_cfg.get("sat_max", 0.25)),
                            sat_ramp=float(mask_cfg.get("sat_ramp", 0.07)),
                            brightness_boost=boost,
                            exclude_rects=mask_cfg.get("exclude_rects"),
                        )
                        xnb_bytes = png_to_hades2_pkg.build_xnbw_bc7(recol_img)
                        pkg_entries_out.append((f"GR2\\{tex_name}", xnb_bytes))

                    out_pkg_rel = entry["outputs"].get("pkg_rel_path") or f"{entry['asset_id']}.pkg"
                    out_pkg_name = Path(out_pkg_rel).name
                    out_pkg_path = data_dir / out_pkg_name
                    png_to_hades2_pkg.write_pkg(out_pkg_path, pkg_entries_out)
                    built_files_rel.add(out_pkg_name)
                    logger.log(f"  Built {out_pkg_name} ({len(pkg_entries_out)} 512x512 BC7 3D textures)")

            # -----------------------------------------------------------------
            # PHASE C: Build SWORN FMOD Studio Audio Bank
            # -----------------------------------------------------------------
            if audio_assets:
                logger.log(f"\n[3/5] Building SWORN FMOD audio bank...")
                for entry in audio_assets:
                    groups = entry.get("transform", {}).get("groups")
                    out_bank = data_dir / entry["outputs"]["bank_rel_path"]
                    out_guids = data_dir / entry["outputs"]["guids_rel_path"]
                    res = build_sworn_audio_bank.build_audio_bank(
                        sworn_dir=sworn_dir,
                        hades2_content_dir=hades2_content,
                        out_bank=out_bank,
                        out_guids=out_guids,
                        out_lua=None,
                        allowed_groups=groups,
                        verify_fmod=True,
                    )
                    built_files_rel.add(entry["outputs"]["bank_rel_path"].replace("/", "\\"))
                    built_files_rel.add(entry["outputs"]["guids_rel_path"].replace("/", "\\"))
                    logger.log(
                        f"  Built {out_bank.name} ({res['bank_bytes'] / (1024*1024):.2f} MB, "
                        f"{res['event_count']} events across {res['group_count']} groups, "
                        f"live fmodstudio.dll verified={res['fmod_verified']})"
                    )

            # -----------------------------------------------------------------
            # PHASE C2: Build SWORN Native Hades II Maps & Pack Unified Per-Biome .pkg
            # -----------------------------------------------------------------
            if map_assets:
                logger.log(f"\n[3b/5] Building {len(map_assets)} native Hades II SWORN arena map(s) into per-biome package(s)...")
                maps_by_biome: dict[str, list[dict]] = {}
                for entry in map_assets:
                    b_key = entry.get("transform", {}).get("biome", "R")
                    maps_by_biome.setdefault(b_key, []).append(entry)

                for b_key, b_entries in sorted(maps_by_biome.items()):
                    biome_pkg, tileset_name = build_hades2_map.get_biome_pkg_info(b_key)
                    biome_stg = pkgs_to_pack.setdefault(biome_pkg, tmp / "p" / biome_pkg)
                    biome_stg.mkdir(parents=True, exist_ok=True)

                    # Render all shared biome map props & animated water ONCE under Tilesets\<Biome>\!
                    first_reg_name = b_entries[0].get("transform", {}).get("registry", "map_object_registry.json")
                    first_reg_path = builder_dir / first_reg_name
                    logger.log(f"  Rendering shared {tileset_name} map props & water once into {biome_pkg} (Tilesets\\{tileset_name}\\...)...")
                    resolve_map_objects.resolve_and_render_objects(
                        extracted_json=None,
                        sworn_dir=sworn_dir,
                        registry_path=first_reg_path,
                        sprite_out_dir=biome_stg / "Tilesets" / tileset_name / "Props",
                        pkg_name=biome_pkg,
                        sjson_out_dir=None,
                        lua_out_path=None,
                        write_registry=False,
                        render_all_recipes=True,
                        tileset_name=tileset_name,
                    )

                    for entry in b_entries:
                        tr = entry.get("transform", {})
                        reg_name = tr.get("registry", "map_object_registry.json")
                        reg_path = builder_dir / reg_name
                        map_work = tmp / "maps" / entry["asset_id"]
                        res = build_hades2_map.build_hades2_map(
                            map_name=tr["map_name"],
                            room_name=tr["room_name"],
                            biome=b_key,
                            sworn_dir=sworn_dir,
                            hades_content=hades2_content,
                            clean_mod_dir=builder_dir.parent,
                            active_mod_dir=data_dir.parent,
                            scale=float(tr.get("scale", 110.0)),
                            yaw_deg=float(tr.get("yaw_deg", 45.0)),
                            work_dir=map_work,
                            runtime_only=True,
                            registry_path=reg_path,
                            data_dir_override=data_dir,
                            shared_staging_dir=biome_stg,
                            skip_props=True,
                            skip_pack=True,
                        )
                        for rel_out in entry.get("outputs", {}).get("deployed_rel_paths", []):
                            built_files_rel.add(rel_out.replace("/", "\\"))
                        logger.log(
                            f"  Built map {tr['room_name']} from '{tr['map_name']}' "
                            f"({res['total_things']} things, {res['terrain_tiles']} tiles, {res['enemy_spawns']} enemy spawns)"
                        )

                    # Pack ONE unified biome .pkg + .pkg_manifest (Enemy VFX + Tilesets\<Biome>\{Props,Water,Terrain})
                    pcfg = packages_cfg.get(biome_pkg, {})
                    codec = pcfg.get("codec", "BC7")
                    no_dir_prefix = bool(pcfg.get("no_dir_prefix", True))
                    out_pkg = data_dir / f"{biome_pkg}.pkg"
                    pack_vfx_pkg_inprocess(biome_stg, biome_pkg, out_pkg, codec=codec, no_dir_prefix=no_dir_prefix, logger=logger)
                    built_files_rel.add(f"{biome_pkg}.pkg")
                    built_files_rel.add(f"{biome_pkg}.pkg_manifest")

                    # Merge deferred 3D GR2\ enemy textures into the unified biome .pkg (NEVER into .pkg_manifest!)
                    src_3d_pkgs = deferred_merge_queues.pop(f"{biome_pkg}.pkg", [])
                    if src_3d_pkgs:
                        merged = dict(png_to_hades2_pkg.read_pkg_entries(out_pkg)) if out_pkg.exists() else {}
                        added_3d = 0
                        for sp in src_3d_pkgs:
                            for ap, payload in png_to_hades2_pkg.read_pkg_entries(sp):
                                merged[ap] = payload
                                added_3d += 1
                        png_to_hades2_pkg.write_pkg(out_pkg, list(merged.items()))
                        logger.log(f"  Merged {added_3d} 3D GR2\\ textures into unified {biome_pkg}.pkg ({len(merged)} total entries)")

        # Remove any obsolete per-map packages from earlier versions (0.1.1 / early 0.1.2)
        # BEFORE Phase D scans data_dir/*.pkg for texture parity.
        for stale_pkg in sorted(data_dir.glob("JarlUlsfark-SWORNConstructs_Map_R_*.pkg*")):
            try:
                stale_pkg.unlink()
                logger.log(f"  Removed legacy per-map package: {stale_pkg.name}")
            except OSError:
                pass

        # ---------------------------------------------------------------------
        # PHASE D: Post-Build Guardrails & Verification
        # ---------------------------------------------------------------------
        logger.log("\n[4/5] Running Hades II engine guardrails (collisions, parity, shadow budget)...")
        shadow_mb, shadow_verts = verify_built_outputs(data_dir, hades2_content, granny_dll, ref_sdb, built_gpks, logger)

        # ---------------------------------------------------------------------
        # PHASE E: Deploy sjson_templates -> Hell2Modding-SJSON & Write build_state.json
        # ---------------------------------------------------------------------
        logger.log("\n[5/5] Deploying Hell2Modding-SJSON templates & writing build_state.json...")
        tpl_sjson = data_dir / "sjson_templates"
        live_sjson = data_dir / "Hell2Modding-SJSON"
        if tpl_sjson.is_dir():
            if live_sjson.exists():
                shutil.rmtree(live_sjson)
            shutil.copytree(tpl_sjson, live_sjson)
            sjson_count = sum(1 for p in live_sjson.rglob("*.sjson"))
            logger.log(f"  Deployed {sjson_count} SJSON files into {live_sjson}")
        else:
            logger.log(f"  WARNING: sjson_templates directory not found at {tpl_sjson}")

        # Verify all manifest required_runtime_files now exist
        req_files = manifest.get("required_runtime_files", [])
        missing_req = [r for r in req_files if r != "build_state.json" and not (data_dir / r).is_file()]
        if missing_req:
            raise RuntimeError(f"Post-build check failed; missing required runtime files: {missing_req}")

        state = {
            "schema_version": BUILD_SCHEMA_VERSION,
            "slice_id": slice_id,
            "mod_version": mod_version,
            "status": "ok",
            "built_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
            "layout": mode,
            "sworn_dir": str(sworn_dir),
            "hades2_content": str(hades2_content),
            "shadow_verts_total": shadow_verts,
            "shadow_budget_mb": shadow_mb,
            "built_files": sorted(built_files_rel),
        }
        state_path = data_dir / "build_state.json"
        state_path.write_text(json.dumps(state, indent=2) + "\n", encoding="utf-8")
        logger.log(f"  Wrote {state_path}")
        logger.log("\nBUILD COMPLETE! You can now launch Hades II through r2modman.")
        return 0

    except Exception as exc:
        logger.log(f"\nBUILD FAILED: {exc}")
        logger.log(traceback.format_exc())
        return 1
    finally:
        logger.close()


def main(argv=None):
    ap = argparse.ArgumentParser(
        description="Build all SWORN-derived Hades II assets locally from your own copies of SWORN and Hades II."
    )
    ap.add_argument("--sworn-dir", default=None, help="Explicit path to SWORN install directory.")
    ap.add_argument("--hades2-dir", default=None, help="Explicit path to Hades II or Hades II\\Content directory.")
    ap.add_argument("--data-dir", default=None, help="Override target plugins_data/<ModGUID>/ output directory.")
    ap.add_argument("--config-file", default=None, help="Override Chalk .cfg / config.lua path.")
    ap.add_argument("--manifest", default=None, help="Override conversion_manifest.json path.")
    ap.add_argument("--recipes-dir", default=None, help="Override recipes/ directory path.")
    ap.add_argument("--non-interactive", action="store_true", help="Never prompt on stdin; fail with non-zero exit if paths are missing.")
    args = ap.parse_args(argv)

    rc = run_build(args)
    if getattr(sys, "frozen", False) and not args.non_interactive:
        try:
            input("\nPress Enter to close this window...")
        except EOFError:
            pass
    sys.exit(rc)


if __name__ == "__main__":
    main()
