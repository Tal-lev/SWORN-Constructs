"""Standalone, zero-dependency SWORN -> Hades II asset builder (SwornAssetBuilder.exe).

Auto-detects whether it is running inside an r2modman / ReturnOfModding profile
or a local Hades II\\Content\\Mods\\<ModGUID> folder, dynamically locates local
SWORN and Hades II installations (never redistributing SWORN or Hades II binaries),
auto-selects the fastest hardware GPU via Windows DXGI for BC7 texconv packing,
parallelizes Wirral arena terrain rendering across CPU cores (preserving pre-shipped
.map_text / .thing_bin layouts), skips unchanged recipes via incremental SHA-256
caching in build_state.json, supports both full one-shot (`--stage all`) and
Zagreus' Journey-style 16-stage loading-bar execution (`--stage <name>`), verifies
collisions, texture parity, and shadow budget, deploys sjson_templates ->
Hell2Modding-SJSON, and writes build_state.json + sworn_builder.log.
"""
import argparse
import concurrent.futures
import ctypes
import datetime
import hashlib
import json
import multiprocessing
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import time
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
CACHE_SCHEMA_VERSION = 1
DEFAULT_SWORN_STEAM = r"C:\Program Files (x86)\Steam\steamapps\common\SWORN"
DEFAULT_HADES2_STEAM = r"C:\Program Files (x86)\Steam\steamapps\common\Hades II\Content"
SHADOW_VB_CAP_MB = 10.00

STAGES_ORDER = [
    "init",
    "vfx_bosses",
    "vfx_monk",
    "models_monk",
    "models_challenges",
    "models_enemies_1",
    "models_enemies_2",
    "model_textures",
    "audio",
    "biome_props",
    "maps_1",
    "maps_2",
    "maps_3",
    "maps_4",
    "biome_pack",
    "finalize",
]


_SUPPRESS_CONSOLE_TITLE = False


def set_console_title(title: str):
    if _SUPPRESS_CONSOLE_TITLE:
        return
    try:
        ctypes.windll.kernel32.SetConsoleTitleW(title)
    except Exception:
        pass


class TeeLogger:
    def __init__(self, log_path: Path, append: bool = False, quiet_stdout: bool = False):
        self.log_path = log_path
        self.quiet_stdout = quiet_stdout
        log_path.parent.mkdir(parents=True, exist_ok=True)
        self._fh = log_path.open("a" if append else "w", encoding="utf-8")

    def log(self, msg: str):
        ts = datetime.datetime.now().strftime("%H:%M:%S")
        line = f"[{ts}] {msg}"
        if not self.quiet_stdout:
            print(line, flush=True)
        self._fh.write(line + "\n")
        self._fh.flush()

    def close(self):
        try:
            self._fh.close()
        except Exception:
            pass


# =============================================================================
# Windows DXGI Fastest-GPU Auto-Detection for DirectXTex texconv.exe (-gpu N)
# =============================================================================
class _GUID(ctypes.Structure):
    _fields_ = [
        ("Data1", ctypes.c_ulong),
        ("Data2", ctypes.c_ushort),
        ("Data3", ctypes.c_ushort),
        ("Data4", ctypes.c_ubyte * 8),
    ]


class _LUID(ctypes.Structure):
    _fields_ = [("LowPart", ctypes.c_uint32), ("HighPart", ctypes.c_int32)]


class _DXGI_ADAPTER_DESC1(ctypes.Structure):
    _fields_ = [
        ("Description", ctypes.c_wchar * 128),
        ("VendorId", ctypes.c_uint),
        ("DeviceId", ctypes.c_uint),
        ("SubSysId", ctypes.c_uint),
        ("Revision", ctypes.c_uint),
        ("DedicatedVideoMemory", ctypes.c_size_t),
        ("DedicatedSystemMemory", ctypes.c_size_t),
        ("SharedSystemMemory", ctypes.c_size_t),
        ("AdapterLuid", _LUID),
        ("Flags", ctypes.c_uint),
    ]


class _MEMORYSTATUSEX(ctypes.Structure):
    _fields_ = [
        ("dwLength", ctypes.c_ulong),
        ("dwMemoryLoad", ctypes.c_ulong),
        ("ullTotalPhys", ctypes.c_ulonglong),
        ("ullAvailPhys", ctypes.c_ulonglong),
        ("ullTotalPageFile", ctypes.c_ulonglong),
        ("ullAvailPageFile", ctypes.c_ulonglong),
        ("ullTotalVirtual", ctypes.c_ulonglong),
        ("ullAvailVirtual", ctypes.c_ulonglong),
        ("ullAvailExtendedVirtual", ctypes.c_ulonglong),
    ]


def get_system_ram_mb() -> tuple[int | None, int | None]:
    """Return (total_phys_mb, avail_phys_mb) via Windows GlobalMemoryStatusEx."""
    try:
        ms = _MEMORYSTATUSEX()
        ms.dwLength = ctypes.sizeof(_MEMORYSTATUSEX)
        if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(ms)):
            return int(ms.ullTotalPhys // (1024 * 1024)), int(ms.ullAvailPhys // (1024 * 1024))
    except Exception:
        pass
    return None, None


def select_auto_worker_count(jobs_arg: int, logger: TeeLogger) -> int:
    """Choose parallel worker count bounded by both CPU threads and available free RAM."""
    if jobs_arg and jobs_arg > 0:
        return int(jobs_arg)
    cpu_cap = min(max(1, (os.cpu_count() or 2) - 1), 6)
    total_mb, avail_mb = get_system_ram_mb()
    if avail_mb is not None:
        # Reserve ~1 GB OS/game headroom and budget ~1 GB free physical RAM per worker
        # so 8 GB minimum-spec PCs (especially while Hades II is open) never thrash the pagefile.
        ram_cap = max(1, (avail_mb - 1024) // 1024)
        workers = min(cpu_cap, ram_cap)
        logger.log(
            f"System RAM  : {avail_mb:,} MB free / {total_mb:,} MB total "
            f"(worker caps: cpu={cpu_cap}, ram={ram_cap} -> {workers})"
        )
        return workers
    return cpu_cap


def enumerate_dxgi_adapters() -> list[dict]:
    """Enumerate Windows DXGI adapters in the exact index order texconv.exe -gpu N expects."""
    adapters: list[dict] = []
    try:
        iid_f1 = _GUID(
            0x770AAE78,
            0xF26F,
            0x4DBA,
            (ctypes.c_ubyte * 8)(0xA8, 0x29, 0x25, 0x3C, 0x83, 0xD1, 0xB3, 0x87),
        )
        dxgi = ctypes.windll.dxgi
        factory = ctypes.c_void_p()
        hr = dxgi.CreateDXGIFactory1(ctypes.byref(iid_f1), ctypes.byref(factory))
        if hr != 0 or not factory.value:
            return adapters
        vtbl = ctypes.cast(ctypes.cast(factory, ctypes.POINTER(ctypes.c_void_p))[0], ctypes.POINTER(ctypes.c_void_p))
        enum_adapters1 = ctypes.WINFUNCTYPE(ctypes.c_long, ctypes.c_void_p, ctypes.c_uint, ctypes.POINTER(ctypes.c_void_p))(vtbl[12])
        release_f = ctypes.WINFUNCTYPE(ctypes.c_ulong, ctypes.c_void_p)(vtbl[2])
        try:
            idx = 0
            while True:
                ad = ctypes.c_void_p()
                if enum_adapters1(factory, idx, ctypes.byref(ad)) != 0 or not ad.value:
                    break
                avtbl = ctypes.cast(ctypes.cast(ad, ctypes.POINTER(ctypes.c_void_p))[0], ctypes.POINTER(ctypes.c_void_p))
                get_desc1 = ctypes.WINFUNCTYPE(ctypes.c_long, ctypes.c_void_p, ctypes.POINTER(_DXGI_ADAPTER_DESC1))(avtbl[10])
                release_a = ctypes.WINFUNCTYPE(ctypes.c_ulong, ctypes.c_void_p)(avtbl[2])
                try:
                    desc = _DXGI_ADAPTER_DESC1()
                    if get_desc1(ad, ctypes.byref(desc)) == 0:
                        is_sw = bool(desc.Flags & 2) or desc.VendorId == 0x1414 or "basic render" in desc.Description.lower()
                        adapters.append({
                            "index": idx,
                            "name": desc.Description.strip(),
                            "vendor_id": int(desc.VendorId),
                            "vram_mb": int(desc.DedicatedVideoMemory // (1024 * 1024)),
                            "is_software": is_sw,
                        })
                finally:
                    release_a(ad)
                idx += 1
        finally:
            release_f(factory)
    except Exception:
        pass
    return adapters


def select_best_texconv_gpu(gpu_arg: str, logger: TeeLogger) -> tuple[str, int | None, str]:
    """Select the fastest hardware DXGI adapter for DirectCompute BC7 compression."""
    req = (gpu_arg or "auto").strip().lower()
    adapters = enumerate_dxgi_adapters()
    if adapters:
        for a in adapters:
            tag = " [software]" if a["is_software"] else ""
            logger.log(f"  DXGI GPU {a['index']}: {a['name']} ({a['vram_mb']} MB VRAM){tag}")

    if req in ("cpu", "nogpu", "none"):
        logger.log("Selected texconv mode: CPU (-nogpu) via --gpu override")
        return "cpu", None, "CPU (-nogpu)"

    if req != "auto":
        try:
            forced_idx = int(req)
            matched = next((a for a in adapters if a["index"] == forced_idx), None)
            label = f"GPU {forced_idx}: {matched['name']}" if matched else f"GPU {forced_idx}"
            logger.log(f"Selected texconv adapter via --gpu override: {label}")
            return "gpu", forced_idx, label
        except ValueError:
            logger.log(f"WARNING: Unrecognized --gpu value {gpu_arg!r}; falling back to auto-detection.")

    hw = [a for a in adapters if not a["is_software"]]
    if not hw:
        logger.log("Selected texconv adapter: default (no hardware DXGI adapter enumerated)")
        return "default", None, "Default DXGI Adapter"

    def _rank(a: dict):
        discrete_vendor = 1 if a["vendor_id"] in (0x10DE, 0x1002) else 0
        return (a["vram_mb"], discrete_vendor, -a["index"])

    best = max(hw, key=_rank)
    label = f"GPU {best['index']}: {best['name']} ({best['vram_mb']} MB VRAM)"
    logger.log(f"Auto-selected fastest BC7 GPU -> {label}")
    return "gpu", best["index"], label


def install_deppth2_gpu_patch(gpu_mode: str, gpu_idx: int | None, logger: TeeLogger):
    """Monkey-patch deppth2.do_texconv in-process to pass -gpu <best_idx> with automatic safety fallback."""
    def _patched_do_texconv(source_dir: str, fmt: str):
        texconv_exe = d2_core.get_texconv_path()
        base_cmd = [texconv_exe, "-r", os.path.join(source_dir, "*.png"), "-f", fmt, "-y", "-m", "1", "-o", source_dir]
        attempts: list[tuple[str, list[str]]] = []
        if gpu_mode == "cpu":
            attempts.append(("cpu (-nogpu)", base_cmd + ["-nogpu"]))
        elif gpu_mode == "gpu" and gpu_idx is not None:
            attempts.append((f"-gpu {gpu_idx}", base_cmd + ["-gpu", str(gpu_idx)]))
            attempts.append(("default GPU", base_cmd))
            attempts.append(("cpu (-nogpu)", base_cmd + ["-nogpu"]))
        else:
            attempts.append(("default GPU", base_cmd))
            attempts.append(("cpu (-nogpu)", base_cmd + ["-nogpu"]))

        for label, cmd in attempts:
            res = subprocess.run(cmd, capture_output=True, text=True)
            dds_found = any(Path(source_dir).rglob("*.dds"))
            if res.returncode == 0 and dds_found:
                return res
            logger.log(f"  WARNING: texconv ({label}) returned rc={res.returncode} (dds_found={dds_found}); trying fallback...")
        raise RuntimeError(f"texconv failed for {source_dir} ({fmt}) across all GPU/CPU fallbacks")

    d2_core.do_texconv = _patched_do_texconv


# =============================================================================
# Layout Detection, Steam Discovery & Native Windows Folder Picker
# =============================================================================
def detect_layout(builder_dir: Path, data_dir_arg: str | None, config_arg: str | None):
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
    m = re.search(r'SwornInstallPath\s*=\s*["\']([^"\']+)["\']', txt)
    if m:
        return m.group(1).replace("\\\\", "\\")
    return None


def pick_folder_dialog(description: str) -> str | None:
    try:
        safe_desc = description.replace("'", "''")
        ps_script = (
            "Add-Type -AssemblyName System.Windows.Forms; "
            "$dlg = New-Object System.Windows.Forms.FolderBrowserDialog; "
            f"$dlg.Description = '{safe_desc}'; "
            "$dlg.ShowNewFolderButton = $false; "
            "$top = New-Object System.Windows.Forms.Form; $top.TopMost = $true; "
            "if ($dlg.ShowDialog($top) -eq [System.Windows.Forms.DialogResult]::OK) { Write-Output $dlg.SelectedPath }"
        )
        res = subprocess.run(
            ["powershell", "-NoProfile", "-STA", "-Command", ps_script],
            capture_output=True,
            text=True,
            timeout=180,
        )
        picked = (res.stdout or "").strip()
        return picked if picked else None
    except Exception:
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

    print("\nCould not auto-detect SWORN. Opening Windows folder picker (select the folder containing SWORN_Data)...")
    picked = pick_folder_dialog("Select your SWORN installation folder (contains SWORN_Data)")
    if picked and is_valid_sworn_dir(Path(picked)):
        logger.log(f"Resolved SWORN directory via folder picker: {picked}")
        return Path(picked).resolve()

    print("Enter the full path to your SWORN folder (containing SWORN_Data):")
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

    print("\nCould not auto-detect Hades II. Opening Windows folder picker (select your Hades II folder)...")
    picked = pick_folder_dialog("Select your Hades II installation folder")
    if picked:
        pp = Path(picked)
        if (pp / "Content").is_dir():
            pp = pp / "Content"
        if is_valid_hades2_content(pp):
            logger.log(f"Resolved Hades II\\Content via folder picker: {pp}")
            return pp.resolve()

    print("Enter the full path to your Hades II folder (or Hades II\\Content):")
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


# =============================================================================
# Deterministic Incremental Recipe Hashing
# =============================================================================
def _sha256_update_file_bytes(h, p: Path):
    if p and p.is_file():
        h.update(str(p.name).encode("utf-8"))
        h.update(p.read_bytes())


def _sha256_update_file_stat(h, p: Path):
    if p and p.is_file():
        st = p.stat()
        h.update(f"{p.name}:{st.st_size}:{int(st.st_mtime)}".encode("utf-8"))
    else:
        h.update(f"{p.name if p else ''}:MISSING".encode("utf-8"))


def compute_vfx_pkg_hash(pkg_name: str, entries: list[dict], pcfg: dict, builder_dir: Path, sworn_aa_dir: Path) -> str:
    h = hashlib.sha256()
    h.update(f"vfx_pkg:v{CACHE_SCHEMA_VERSION}:{pkg_name}".encode("utf-8"))
    h.update(json.dumps(pcfg, sort_keys=True).encode("utf-8"))
    h.update(json.dumps(entries, sort_keys=True).encode("utf-8"))
    seen_bundles = set()
    for e in entries:
        if e.get("original_overlay"):
            _sha256_update_file_bytes(h, builder_dir / e["original_overlay"])
        for src in e.get("sources", []):
            b = src.get("bundle")
            if b and b not in seen_bundles:
                seen_bundles.add(b)
                _sha256_update_file_stat(h, sworn_aa_dir / b)
    return h.hexdigest()


def compute_model_hash(entry: dict, rpath: Path, builder_dir: Path, sworn_aa_dir: Path) -> str:
    h = hashlib.sha256()
    h.update(f"model:v{CACHE_SCHEMA_VERSION}".encode("utf-8"))
    h.update(json.dumps(entry, sort_keys=True).encode("utf-8"))
    _sha256_update_file_bytes(h, rpath)
    recipe = json.loads(rpath.read_text(encoding="utf-8"))
    seen_bundles = set()

    def _scan_bundles(obj):
        if isinstance(obj, dict):
            for k, v in obj.items():
                if k in ("bundle", "model_bundle", "tex_bundle") and isinstance(v, str) and v not in seen_bundles:
                    seen_bundles.add(v)
                    _sha256_update_file_stat(h, sworn_aa_dir / v)
                elif k == "overlay" and isinstance(v, str):
                    _sha256_update_file_bytes(h, builder_dir / v)
                else:
                    _scan_bundles(v)
        elif isinstance(obj, list):
            for it in obj:
                _scan_bundles(it)

    _scan_bundles(recipe)
    return h.hexdigest()


def compute_model_texture_hash(entry: dict, sworn_aa_dir: Path) -> str:
    h = hashlib.sha256()
    h.update(f"model_tex:v{CACHE_SCHEMA_VERSION}".encode("utf-8"))
    h.update(json.dumps(entry, sort_keys=True).encode("utf-8"))
    for src in entry.get("sources", []):
        if src.get("bundle"):
            _sha256_update_file_stat(h, sworn_aa_dir / src["bundle"])
    return h.hexdigest()


def compute_audio_hash(entry: dict, sworn_dir: Path) -> str:
    h = hashlib.sha256()
    h.update(f"audio:v{CACHE_SCHEMA_VERSION}".encode("utf-8"))
    h.update(json.dumps(entry, sort_keys=True).encode("utf-8"))
    sb_dir = sworn_dir / "SWORN_Data" / "StreamingAssets" / "Audio" / "GeneratedSoundBanks" / "Windows"
    if sb_dir.is_dir():
        for p in sorted(sb_dir.glob("*.bnk")):
            _sha256_update_file_stat(h, p)
    return h.hexdigest()


def compute_biome_maps_hash(
    b_key: str,
    biome_pkg: str,
    b_entries: list[dict],
    biome_vfx_entries: list[dict],
    pcfg: dict,
    reg_path: Path,
    builder_dir: Path,
    sworn_aa_dir: Path,
) -> str:
    h = hashlib.sha256()
    h.update(f"biome_maps:v{CACHE_SCHEMA_VERSION}:{b_key}:{biome_pkg}".encode("utf-8"))
    h.update(json.dumps(pcfg, sort_keys=True).encode("utf-8"))
    h.update(json.dumps(b_entries, sort_keys=True).encode("utf-8"))
    h.update(json.dumps(biome_vfx_entries, sort_keys=True).encode("utf-8"))
    _sha256_update_file_bytes(h, reg_path)
    seen_bundles = set()
    for e in biome_vfx_entries:
        if e.get("original_overlay"):
            _sha256_update_file_bytes(h, builder_dir / e["original_overlay"])
        for src in e.get("sources", []):
            b = src.get("bundle")
            if b and b not in seen_bundles:
                seen_bundles.add(b)
                _sha256_update_file_stat(h, sworn_aa_dir / b)
    for e in b_entries:
        for src in e.get("sources", []):
            b = src.get("bundle")
            if b and b not in seen_bundles:
                seen_bundles.add(b)
                _sha256_update_file_stat(h, sworn_aa_dir / b)
    return h.hexdigest()


def load_previous_state(data_dir: Path, force: bool, expected_mod_version: str) -> tuple[dict[str, str], dict | None]:
    """Load incremental recipe hashes from a completed ('ok') or checkpointed ('in_progress') build_state.json."""
    if force:
        return {}, None
    state_path = data_dir / "build_state.json"
    if not state_path.is_file():
        return {}, None
    try:
        prev = json.loads(state_path.read_text(encoding="utf-8"))
        if prev.get("cache_schema_version") != CACHE_SCHEMA_VERSION:
            return {}, None
        status = prev.get("status")
        hashes = prev.get("recipe_hashes")
        if not isinstance(hashes, dict):
            hashes = {}
        if status == "ok":
            return hashes, None
        if status == "in_progress" and prev.get("mod_version") == expected_mod_version:
            return hashes, prev
    except Exception:
        pass
    return {}, None


def _atomic_write_json(path: Path, payload: dict):
    tmp_p = path.with_suffix(path.suffix + ".tmp")
    tmp_p.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
    os.replace(tmp_p, path)


def write_stage_checkpoint(data_dir: Path, manifest: dict, sess: dict, finished_stage: str):
    """Persist an atomic per-stage checkpoint ('status': 'in_progress') so an interrupted install resumes cleanly."""
    if finished_stage not in sess["completed_stages"]:
        sess["completed_stages"].append(finished_stage)
    cp = {
        "schema_version": BUILD_SCHEMA_VERSION,
        "cache_schema_version": CACHE_SCHEMA_VERSION,
        "slice_id": manifest.get("slice_id", "monk_wirral_v1"),
        "mod_version": manifest.get("mod_version", "0.1.0"),
        "status": "in_progress",
        "last_completed_stage": finished_stage,
        "completed_stages": list(sess["completed_stages"]),
        "biome_hashes_in_progress": dict(sess.get("planned_biome_hashes", {})),
        "deferred_merge_queues": dict(sess.get("deferred_merge_queues", {})),
        "updated_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "gpu_used": sess["gpu_label"],
        "map_workers": sess["map_workers"],
        "recipe_hashes": dict(sess["completed_hashes"]),
    }
    _atomic_write_json(data_dir / "build_state.json", cp)


# =============================================================================
# Top-Level Picklable Workers for Parallel ProcessPoolExecutor
# =============================================================================
def _render_props_chunk_worker(job: dict) -> int:
    """Render a disjoint slice of biome map prop sprites in parallel."""
    resolve_map_objects.resolve_and_render_objects(
        extracted_json=None,
        sworn_dir=Path(job["sworn_dir"]),
        registry_path=Path(job["registry_path"]),
        sprite_out_dir=Path(job["sprite_out_dir"]),
        pkg_name=job["pkg_name"],
        sjson_out_dir=None,
        lua_out_path=None,
        write_registry=False,
        render_all_recipes=False,
        tileset_name=job["tileset_name"],
        only_keys=job["keys"],
        generate_water=bool(job.get("generate_water", False)),
    )
    return len(job["keys"])


def _build_single_map_worker(job: dict) -> dict:
    """Render one SWORN arena's isometric terrain tiles (skipping .map_text/.thing_bin when pre-shipped)."""
    res = build_hades2_map.build_hades2_map(
        map_name=job["map_name"],
        room_name=job["room_name"],
        biome=job["biome"],
        sworn_dir=Path(job["sworn_dir"]),
        hades_content=Path(job["hades_content"]),
        clean_mod_dir=Path(job["clean_mod_dir"]),
        active_mod_dir=Path(job["active_mod_dir"]),
        scale=float(job["scale"]),
        yaw_deg=float(job["yaw_deg"]),
        work_dir=Path(job["work_dir"]),
        runtime_only=True,
        registry_path=Path(job["registry_path"]),
        data_dir_override=Path(job["data_dir"]),
        shared_staging_dir=Path(job["shared_staging_dir"]),
        skip_props=True,
        skip_pack=True,
        skip_map_files=True,
    )
    return {
        "room_name": job["room_name"],
        "map_name": job["map_name"],
        "total_things": res["total_things"],
        "terrain_tiles": res["terrain_tiles"],
        "enemy_spawns": res["enemy_spawns"],
        "deployed_rel_paths": job["deployed_rel_paths"],
    }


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

        src_copy = td / "src"
        shutil.copytree(src_dir, src_copy)

        prev_cwd = os.getcwd()
        try:
            os.chdir(pack_work)
            if no_dir_prefix:
                d2_texpacking.build_atlases_hades(str(src_copy), pkg_name, False, False, codec=codec)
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
    vanilla_dir = hades2_content / "GR2" / "_Optimized"
    vanilla_names = {p.name.lower() for p in vanilla_dir.glob("*.gpk")}
    collisions = [g.name for g in built_gpks if g.name.lower() in vanilla_names]
    if collisions:
        raise RuntimeError(f"Vanilla .gpk filename collision detected: {collisions}")
    logger.log(f"  [PASS] Vanilla .gpk collision check: 0 collisions across {len(built_gpks)} models")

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
                    tex_gr2 = info["tex"][0]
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


# =============================================================================
# Stage Helpers (Shared by `--stage all` and individual `--stage <name>` runs)
# =============================================================================
def _partition_models(model_assets: list[dict]) -> dict[str, list[dict]]:
    monk_ids = {"monk_combined", "monk_combined_pack", "sworn_pedestal", "incantation_weapon_pedestal", "sworn_motif_book", "sworn_crystal_turret"}
    chal_ids = {"challenge_crystal_beacon", "challenge_crystal_spawner", "challenge_loot_goblin"}
    monk_list, chal_list, enemies_list = [], [], []
    for e in model_assets:
        aid = e.get("asset_id", "")
        if aid in monk_ids or aid.startswith("monk_") or aid.startswith("sworn_"):
            monk_list.append(e)
        elif aid in chal_ids or aid.startswith("challenge_"):
            chal_list.append(e)
        else:
            enemies_list.append(e)
    mid = (len(enemies_list) + 1) // 2
    return {
        "models_monk": monk_list,
        "models_challenges": chal_list,
        "models_enemies_1": enemies_list[:mid],
        "models_enemies_2": enemies_list[mid:],
    }


def _partition_maps(map_assets: list[dict]) -> dict[str, list[dict]]:
    n = len(map_assets)
    # 4 balanced chunks (e.g. 5, 5, 6, 5 for 21 maps)
    cuts = [n // 4, (2 * n) // 4, (3 * n) // 4, n]
    return {
        "maps_1": map_assets[0:cuts[0]],
        "maps_2": map_assets[cuts[0]:cuts[1]],
        "maps_3": map_assets[cuts[1]:cuts[2]],
        "maps_4": map_assets[cuts[2]:cuts[3]],
    }


def _stage_extract_and_transform_vfx(
    entries: list[dict],
    tmp: Path,
    sworn_dir: Path,
    builder_dir: Path,
    logger: TeeLogger,
) -> dict[str, Path]:
    if not entries:
        return {}
    raw_cache = {}
    batch_spec = []
    for entry in entries:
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

    spec_json = tmp / f"_extract_batch_{abs(hash(tuple(e['asset_id'] for e in entries))) & 0xFFFF:04x}.json"
    spec_json.parent.mkdir(parents=True, exist_ok=True)
    spec_json.write_text(json.dumps(batch_spec, indent=2), encoding="utf-8")
    extract_sworn_vfx.cmd_extract_batch(argparse.Namespace(sworn_dir=str(sworn_dir), spec_json=str(spec_json)))
    logger.log(f"  Extracted {len(batch_spec)} unique SWORN source textures/meshes.")

    out_pkgs: dict[str, Path] = {}
    for entry in entries:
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
            out_pkgs[pkg_name] = tmp / "p" / pkg_name
    return out_pkgs


def _run_vfx_group(
    stage_name: str,
    target_pkgs: list[str],
    vfx_by_pkg: dict[str, list[dict]],
    packages_cfg: dict,
    sess: dict,
    tmp: Path,
    builder_dir: Path,
    data_dir: Path,
    sworn_dir: Path,
    logger: TeeLogger,
):
    dirty_set = set(sess["dirty_standalone_pkgs"])
    present = [pn for pn in target_pkgs if pn in vfx_by_pkg]
    dirty = [pn for pn in present if pn in dirty_set]
    cached = [pn for pn in present if pn not in dirty_set]
    for pn in cached:
        sess["built_files_rel"].append(f"{pn}.pkg")
        sess["built_files_rel"].append(f"{pn}.pkg_manifest")
        if pn in sess["planned_pkg_hashes"]:
            sess["completed_hashes"][f"pkg:{pn}"] = sess["planned_pkg_hashes"][pn]
    if cached:
        logger.log(f"[{stage_name}] Using cached 2D VFX package(s): {', '.join(cached)}")
    if not dirty:
        return

    entries = [e for pn in dirty for e in vfx_by_pkg[pn]]
    logger.log(f"[{stage_name}] Extracting & packing {len(entries)} 2D VFX recipes into {', '.join(dirty)}...")
    staged = _stage_extract_and_transform_vfx(entries, tmp, sworn_dir, builder_dir, logger)
    for pn in sorted(dirty):
        stg_dir = staged[pn]
        pcfg = packages_cfg.get(pn, {})
        codec = pcfg.get("codec", "BC7")
        no_dir_prefix = bool(pcfg.get("no_dir_prefix", False))
        out_pkg = data_dir / f"{pn}.pkg"
        preserved_gr2 = []
        if out_pkg.is_file():
            preserved_gr2 = [
                (ap, pl) for ap, pl in png_to_hades2_pkg.read_pkg_entries(out_pkg)
                if ap.startswith("GR2\\")
            ]
        pack_vfx_pkg_inprocess(stg_dir, pn, out_pkg, codec=codec, no_dir_prefix=no_dir_prefix, logger=logger)
        if preserved_gr2:
            merged = dict(png_to_hades2_pkg.read_pkg_entries(out_pkg))
            for ap, pl in preserved_gr2:
                merged[ap] = pl
            png_to_hades2_pkg.write_pkg(out_pkg, list(merged.items()))
        sess["built_files_rel"].append(f"{pn}.pkg")
        sess["built_files_rel"].append(f"{pn}.pkg_manifest")
        sess["rebuilt_count"] += 1
    for pn in present:
        if pn in sess["planned_pkg_hashes"]:
            sess["completed_hashes"][f"pkg:{pn}"] = sess["planned_pkg_hashes"][pn]


def _run_model_group(
    stage_name: str,
    group_entries: list[dict],
    sess: dict,
    tmp: Path,
    builder_dir: Path,
    recipes_root: Path,
    data_dir: Path,
    sworn_aa_dir: Path,
    granny_dll: Path,
    ref_sdb: Path,
    logger: TeeLogger,
):
    if not group_entries:
        return
    prev_hashes = sess["prev_hashes"]
    active_vfx_pkgs = set(sess["active_vfx_pkgs"])
    dirty_map_pkgs = set(sess["dirty_map_pkgs"])
    merge_queues: dict[str, list[Path]] = {}
    stage_hashes: dict[str, str] = {}
    models_cached = 0
    models_built = 0

    logger.log(f"[{stage_name}] Checking/converting {len(group_entries)} 3D model(s)...")
    for m_idx, entry in enumerate(group_entries, 1):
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

        m_hash = compute_model_hash(entry, rpath, builder_dir, sworn_aa_dir)
        stage_hashes[f"model:{aid}"] = m_hash

        outs = entry.get("outputs", {})
        expected_gpk = Path(outs["gpk_rel_path"]).name if outs.get("gpk_rel_path") else None
        expected_sdb = Path(outs["sdb_rel_path"]).name if outs.get("sdb_rel_path") else None
        expected_pkgs = [Path(p).name for p in outs.get("pkg_rel_paths", [])]
        merged_into = outs.get("merged_into_pkg")
        merged_target_stem = Path(merged_into).stem if merged_into else None
        target_pkg_dirty = merged_target_stem in active_vfx_pkgs if merged_target_stem else False

        can_use_cache = (
            prev_hashes.get(f"model:{aid}") == m_hash
            and expected_gpk is not None
            and (data_dir / expected_gpk).is_file()
            and (expected_sdb is None or (data_dir / expected_sdb).is_file())
            and (merged_into is not None or all((data_dir / ep).is_file() for ep in expected_pkgs))
            and (
                merged_into is None
                or (data_dir / Path(merged_into).name).is_file()
                or Path(merged_into).name in sess.get("deferred_merge_queues", {})
            )
            and not target_pkg_dirty
        )
        if can_use_cache:
            sess["built_gpks"].append(str(data_dir / expected_gpk))
            sess["built_files_rel"].append(expected_gpk)
            if expected_sdb:
                sess["built_files_rel"].append(expected_sdb)
            if merged_into is None:
                for ep in expected_pkgs:
                    sess["built_files_rel"].append(ep)
            else:
                sess["built_files_rel"].append(Path(merged_into).name)
            models_cached += 1
            sess["cached_count"] += 1
            continue

        set_console_title(f"SWORN Asset Builder - [{stage_name}] ({m_idx}/{len(group_entries)}: {aid})")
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

        gpk_src = Path(summary["gpk"])
        gpk_dst = data_dir / gpk_src.name
        shutil.copy2(gpk_src, gpk_dst)
        sess["built_gpks"].append(str(gpk_dst))
        sess["built_files_rel"].append(gpk_src.name)

        if summary.get("sdb"):
            sdb_src = Path(summary["sdb"])
            shutil.copy2(sdb_src, data_dir / sdb_src.name)
            sess["built_files_rel"].append(sdb_src.name)

        if merged_into:
            target_pkg_name = Path(merged_into).name
            for pstr in summary.get("pkgs", []):
                merge_queues.setdefault(target_pkg_name, []).append(Path(pstr))
        else:
            for pstr in summary.get("pkgs", []):
                psrc = Path(pstr)
                shutil.copy2(psrc, data_dir / psrc.name)
                sess["built_files_rel"].append(psrc.name)

        models_built += 1
        sess["rebuilt_count"] += 1
        logger.log(
            f"  Built {gpk_src.name} ({summary['entry_count']} entries: {len(summary['meshes'])} meshes + {summary['clip_count']} clips)"
        )

    if models_cached:
        logger.log(f"  [{stage_name}] summary: {models_built} rebuilt, {models_cached} up-to-date (cached)")

    for target_pkg_name, src_pkgs in sorted(merge_queues.items()):
        if Path(target_pkg_name).stem in dirty_map_pkgs:
            sess["deferred_merge_queues"].setdefault(target_pkg_name, []).extend(str(p) for p in src_pkgs)
            continue
        target_pkg = data_dir / target_pkg_name
        merged = dict(png_to_hades2_pkg.read_pkg_entries(target_pkg)) if target_pkg.exists() else {}
        added_3d = 0
        for sp in src_pkgs:
            for ap, payload in png_to_hades2_pkg.read_pkg_entries(sp):
                merged[ap] = payload
                added_3d += 1
        png_to_hades2_pkg.write_pkg(target_pkg, list(merged.items()))
        sess["built_files_rel"].append(target_pkg_name)
        logger.log(f"  Merged {added_3d} 3D GR2\\ textures into {target_pkg_name} ({len(merged)} total entries)")

    sess["completed_hashes"].update(stage_hashes)


def _run_model_textures(model_texture_assets: list[dict], sess: dict, data_dir: Path, sworn_aa_dir: Path, logger: TeeLogger):
    if not model_texture_assets:
        return
    prev_hashes = sess["prev_hashes"]
    stage_hashes: dict[str, str] = {}
    UnityPy.config.FALLBACK_UNITY_VERSION = "2022.3.28f1"
    logger.log(f"[model_textures] Checking/building {len(model_texture_assets)} standalone 3D texture package(s)...")
    for entry in model_texture_assets:
        aid = entry["asset_id"]
        out_pkg_rel = entry["outputs"].get("pkg_rel_path") or f"{aid}.pkg"
        out_pkg_name = Path(out_pkg_rel).name
        out_pkg_path = data_dir / out_pkg_name
        t_hash = compute_model_texture_hash(entry, sworn_aa_dir)
        stage_hashes[f"model_tex:{aid}"] = t_hash
        if prev_hashes.get(f"model_tex:{aid}") == t_hash and out_pkg_path.is_file():
            sess["built_files_rel"].append(out_pkg_name)
            sess["cached_count"] += 1
            logger.log(f"  Using cached {out_pkg_name}")
            continue

        tr = entry.get("transform", {})
        if tr.get("mode", "") != "cloth_recolor_pkg":
            raise RuntimeError(f"Unsupported model_texture mode {tr.get('mode')!r} in {aid}")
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
            pkg_entries_out.append((f"GR2\\{tex_name}", png_to_hades2_pkg.build_xnbw_bc7(recol_img)))

        png_to_hades2_pkg.write_pkg(out_pkg_path, pkg_entries_out)
        sess["built_files_rel"].append(out_pkg_name)
        sess["rebuilt_count"] += 1
        logger.log(f"  Built {out_pkg_name} ({len(pkg_entries_out)} 512x512 BC7 3D textures)")
    sess["completed_hashes"].update(stage_hashes)


def _run_audio(audio_assets: list[dict], sess: dict, data_dir: Path, sworn_dir: Path, hades2_content: Path, logger: TeeLogger):
    if not audio_assets:
        return
    prev_hashes = sess["prev_hashes"]
    stage_hashes: dict[str, str] = {}
    logger.log("[audio] Checking/building SWORN FMOD audio bank...")
    for entry in audio_assets:
        aid = entry["asset_id"]
        out_bank = data_dir / entry["outputs"]["bank_rel_path"]
        out_guids = data_dir / entry["outputs"]["guids_rel_path"]
        a_hash = compute_audio_hash(entry, sworn_dir)
        stage_hashes[f"audio:{aid}"] = a_hash
        if prev_hashes.get(f"audio:{aid}") == a_hash and out_bank.is_file() and out_guids.is_file():
            sess["built_files_rel"].append(entry["outputs"]["bank_rel_path"].replace("/", "\\"))
            sess["built_files_rel"].append(entry["outputs"]["guids_rel_path"].replace("/", "\\"))
            sess["cached_count"] += 1
            logger.log(f"  Using cached {out_bank.name}")
            continue

        groups = entry.get("transform", {}).get("groups")
        res = build_sworn_audio_bank.build_audio_bank(
            sworn_dir=sworn_dir,
            hades2_content_dir=hades2_content,
            out_bank=out_bank,
            out_guids=out_guids,
            out_lua=None,
            allowed_groups=groups,
            verify_fmod=True,
        )
        sess["built_files_rel"].append(entry["outputs"]["bank_rel_path"].replace("/", "\\"))
        sess["built_files_rel"].append(entry["outputs"]["guids_rel_path"].replace("/", "\\"))
        sess["rebuilt_count"] += 1
        logger.log(
            f"  Built {out_bank.name} ({res['bank_bytes'] / (1024*1024):.2f} MB, "
            f"{res['event_count']} events across {res['group_count']} groups, "
            f"live fmodstudio.dll verified={res['fmod_verified']})"
        )
    sess["completed_hashes"].update(stage_hashes)


def _run_biome_props(
    maps_by_biome: dict[str, list[dict]],
    vfx_by_pkg: dict[str, list[dict]],
    sess: dict,
    tmp: Path,
    builder_dir: Path,
    sworn_dir: Path,
    logger: TeeLogger,
):
    dirty_biomes = set(sess["dirty_biomes"])
    if not dirty_biomes:
        logger.log("[biome_props] All biomes cached - skipping shared props/water & biome Enemy VFX.")
        return
    if "biome_props" in sess.get("resumed_stages", []):
        all_ok = True
        for b_key in dirty_biomes:
            biome_pkg, tileset_name = build_hades2_map.get_biome_pkg_info(b_key)
            props_dir = tmp / "p" / biome_pkg / "Tilesets" / tileset_name / "Props"
            water_dir = tmp / "p" / biome_pkg / "Tilesets" / tileset_name / "Water"
            if not (props_dir.is_dir() and any(props_dir.rglob("*.png")) and water_dir.is_dir() and any(water_dir.rglob("*.png"))):
                all_ok = False
                break
        if all_ok:
            logger.log("[biome_props] Checkpoint hit - already completed in previous run, skipping.")
            return
    for b_key, b_entries in sorted(maps_by_biome.items()):
        if b_key not in dirty_biomes:
            continue
        biome_pkg, tileset_name = build_hades2_map.get_biome_pkg_info(b_key)
        biome_stg = tmp / "p" / biome_pkg
        biome_stg.mkdir(parents=True, exist_ok=True)
        # Stage 2D Enemy VFX belonging to this biome package
        b_vfx = vfx_by_pkg.get(biome_pkg, [])
        if b_vfx:
            logger.log(f"[biome_props] Extracting & transforming {len(b_vfx)} {tileset_name} Enemy VFX recipes...")
            _stage_extract_and_transform_vfx(b_vfx, tmp, sworn_dir, builder_dir, logger)
        # Render shared biome map props & animated water once (parallelized across CPU workers)
        first_reg_path = builder_dir / b_entries[0].get("transform", {}).get("registry", "map_object_registry.json")
        prop_out_dir = biome_stg / "Tilesets" / tileset_name / "Props"
        all_keys = sorted(resolve_map_objects.KINGSWOOD_OBJECT_RECIPES.keys())
        prop_workers = min(max(1, int(sess.get("map_workers", 1))), 6, len(all_keys))
        logger.log(
            f"[biome_props] Rendering {len(all_keys)} shared {tileset_name} map props & water "
            f"across {prop_workers} worker(s) into {biome_pkg}..."
        )
        if prop_workers > 1:
            # Round-robin partition balances heavy/animated props evenly across workers
            chunks: list[list[str]] = [[] for _ in range(prop_workers)]
            for ki, k in enumerate(all_keys):
                chunks[ki % prop_workers].append(k)
            prop_jobs = [
                {
                    "sworn_dir": str(sworn_dir),
                    "registry_path": str(first_reg_path),
                    "sprite_out_dir": str(prop_out_dir),
                    "pkg_name": biome_pkg,
                    "tileset_name": tileset_name,
                    "keys": ch,
                    "generate_water": (ci == 0),
                }
                for ci, ch in enumerate(chunks)
                if ch
            ]
            rendered_total = 0
            with concurrent.futures.ProcessPoolExecutor(max_workers=len(prop_jobs)) as ex:
                for cnt in ex.map(_render_props_chunk_worker, prop_jobs):
                    rendered_total += cnt
            logger.log(f"[biome_props] Finished rendering {rendered_total} {tileset_name} props + animated water.")
        else:
            resolve_map_objects.resolve_and_render_objects(
                extracted_json=None,
                sworn_dir=sworn_dir,
                registry_path=first_reg_path,
                sprite_out_dir=prop_out_dir,
                pkg_name=biome_pkg,
                sjson_out_dir=None,
                lua_out_path=None,
                write_registry=False,
                render_all_recipes=True,
                tileset_name=tileset_name,
            )


def _run_map_batch(
    stage_name: str,
    batch_entries: list[dict],
    sess: dict,
    tmp: Path,
    builder_dir: Path,
    data_dir: Path,
    sworn_dir: Path,
    hades2_content: Path,
    logger: TeeLogger,
):
    dirty_biomes = set(sess["dirty_biomes"])
    active_entries = [e for e in batch_entries if e.get("transform", {}).get("biome", "R") in dirty_biomes]
    if not active_entries:
        for e in batch_entries:
            for rel_out in e.get("outputs", {}).get("deployed_rel_paths", []):
                sess["built_files_rel"].append(rel_out.replace("/", "\\"))
        logger.log(f"[{stage_name}] Biomes cached - skipping {len(batch_entries)} map(s).")
        return

    if stage_name in sess.get("resumed_stages", []):
        all_tiles_ok = True
        for entry in active_entries:
            tr = entry.get("transform", {})
            biome_pkg, tileset_name = build_hades2_map.get_biome_pkg_info(tr.get("biome", "R"))
            room_name = tr["room_name"]
            t_dir = tmp / "p" / biome_pkg / "Tilesets" / tileset_name / "Terrain" / room_name
            if not (t_dir.is_dir() and any(t_dir.glob("*.png"))):
                all_tiles_ok = False
                break
        if all_tiles_ok:
            for entry in batch_entries:
                for rel_out in entry.get("outputs", {}).get("deployed_rel_paths", []):
                    sess["built_files_rel"].append(rel_out.replace("/", "\\"))
            logger.log(f"[{stage_name}] Checkpoint hit - {len(active_entries)} arena(s) already rendered, skipping.")
            return

    map_workers = int(sess["map_workers"])
    map_jobs = []
    for entry in active_entries:
        tr = entry.get("transform", {})
        b_key = tr.get("biome", "R")
        biome_pkg, _ = build_hades2_map.get_biome_pkg_info(b_key)
        biome_stg = tmp / "p" / biome_pkg
        biome_stg.mkdir(parents=True, exist_ok=True)
        reg_path = builder_dir / tr.get("registry", "map_object_registry.json")
        map_jobs.append({
            "map_name": tr["map_name"],
            "room_name": tr["room_name"],
            "biome": b_key,
            "sworn_dir": str(sworn_dir),
            "hades_content": str(hades2_content),
            "clean_mod_dir": str(builder_dir.parent),
            "active_mod_dir": str(data_dir.parent),
            "scale": float(tr.get("scale", 110.0)),
            "yaw_deg": float(tr.get("yaw_deg", 45.0)),
            "work_dir": str(tmp / "maps" / entry["asset_id"]),
            "registry_path": str(reg_path),
            "data_dir": str(data_dir),
            "shared_staging_dir": str(biome_stg),
            "deployed_rel_paths": list(entry.get("outputs", {}).get("deployed_rel_paths", [])),
        })

    total = len(map_jobs)
    workers = min(map_workers, total)
    logger.log(f"[{stage_name}] Rendering terrain tiles for {total} arena(s) across {workers} worker(s)...")
    done = 0
    if workers > 1:
        with concurrent.futures.ProcessPoolExecutor(max_workers=workers) as ex:
            futures = [ex.submit(_build_single_map_worker, j) for j in map_jobs]
            for fut in concurrent.futures.as_completed(futures):
                res = fut.result()
                done += 1
                set_console_title(f"SWORN Asset Builder - [{stage_name}] ({done}/{total}: {res['room_name']})")
                for rel_out in res["deployed_rel_paths"]:
                    sess["built_files_rel"].append(rel_out.replace("/", "\\"))
                logger.log(f"  [{done}/{total}] Rendered {res['room_name']} ('{res['map_name']}', {res['terrain_tiles']} terrain tiles)")
    else:
        for j in map_jobs:
            res = _build_single_map_worker(j)
            done += 1
            for rel_out in res["deployed_rel_paths"]:
                sess["built_files_rel"].append(rel_out.replace("/", "\\"))
            logger.log(f"  [{done}/{total}] Rendered {res['room_name']} ('{res['map_name']}', {res['terrain_tiles']} terrain tiles)")


def _run_biome_pack(
    maps_by_biome: dict[str, list[dict]],
    packages_cfg: dict,
    sess: dict,
    tmp: Path,
    data_dir: Path,
    logger: TeeLogger,
):
    dirty_biomes = set(sess["dirty_biomes"])
    for b_key, b_entries in sorted(maps_by_biome.items()):
        biome_pkg, tileset_name = build_hades2_map.get_biome_pkg_info(b_key)
        if b_key not in dirty_biomes:
            sess["built_files_rel"].append(f"{biome_pkg}.pkg")
            sess["built_files_rel"].append(f"{biome_pkg}.pkg_manifest")
            if b_key in sess["planned_biome_hashes"]:
                sess["completed_hashes"][f"biome:{b_key}"] = sess["planned_biome_hashes"][b_key]
            logger.log(f"[biome_pack] Using cached {biome_pkg}.pkg ({len(b_entries)} {tileset_name} maps).")
            continue

        biome_stg = tmp / "p" / biome_pkg
        out_pkg = data_dir / f"{biome_pkg}.pkg"
        preserved_gr2 = []
        if out_pkg.is_file():
            preserved_gr2 = [
                (ap, pl) for ap, pl in png_to_hades2_pkg.read_pkg_entries(out_pkg)
                if ap.startswith("GR2\\")
            ]

        set_console_title(f"SWORN Asset Builder - [biome_pack] Packing {biome_pkg}.pkg (BC7)")
        pcfg = packages_cfg.get(biome_pkg, {})
        codec = pcfg.get("codec", "BC7")
        no_dir_prefix = bool(pcfg.get("no_dir_prefix", True))
        pack_vfx_pkg_inprocess(biome_stg, biome_pkg, out_pkg, codec=codec, no_dir_prefix=no_dir_prefix, logger=logger)
        sess["built_files_rel"].append(f"{biome_pkg}.pkg")
        sess["built_files_rel"].append(f"{biome_pkg}.pkg_manifest")
        sess["rebuilt_count"] += 1

        src_3d_pkgs = [Path(p) for p in sess["deferred_merge_queues"].pop(f"{biome_pkg}.pkg", [])]
        if preserved_gr2 or src_3d_pkgs:
            merged = dict(png_to_hades2_pkg.read_pkg_entries(out_pkg)) if out_pkg.exists() else {}
            for ap, pl in preserved_gr2:
                merged[ap] = pl
            added_3d = 0
            for sp in src_3d_pkgs:
                if sp.is_file():
                    for ap, payload in png_to_hades2_pkg.read_pkg_entries(sp):
                        merged[ap] = payload
                        added_3d += 1
            png_to_hades2_pkg.write_pkg(out_pkg, list(merged.items()))
            logger.log(
                f"  Merged 3D GR2\\ textures into unified {biome_pkg}.pkg "
                f"(+{added_3d} new, {len(preserved_gr2)} preserved, {len(merged)} total entries)"
            )
        if b_key in sess["planned_biome_hashes"]:
            sess["completed_hashes"][f"biome:{b_key}"] = sess["planned_biome_hashes"][b_key]


def _run_finalize(
    manifest: dict,
    sess: dict,
    data_dir: Path,
    hades2_content: Path,
    granny_dll: Path,
    ref_sdb: Path,
    logger: TeeLogger,
):
    for stale_pkg in sorted(data_dir.glob("JarlUlsfark-SWORNConstructs_Map_R_*.pkg*")):
        try:
            stale_pkg.unlink()
            logger.log(f"  Removed legacy per-map package: {stale_pkg.name}")
        except OSError:
            pass

    set_console_title("SWORN Asset Builder - [finalize] Verifying Assets")
    logger.log("\n[finalize] Running Hades II engine guardrails (collisions, parity, shadow budget)...")
    built_gpks = [Path(p) for p in sorted(set(sess["built_gpks"]))]
    shadow_mb, shadow_verts = verify_built_outputs(data_dir, hades2_content, granny_dll, ref_sdb, built_gpks, logger)

    logger.log("[finalize] Deploying Hell2Modding-SJSON templates & writing build_state.json...")
    tpl_sjson = data_dir / "sjson_templates"
    live_sjson = data_dir / "Hell2Modding-SJSON"
    if tpl_sjson.is_dir():
        live_sjson.mkdir(parents=True, exist_ok=True)
        sjson_count = 0
        for src_f in sorted(tpl_sjson.rglob("*.sjson")):
            rel_f = src_f.relative_to(tpl_sjson)
            dst_f = live_sjson / rel_f
            dst_f.parent.mkdir(parents=True, exist_ok=True)
            if not dst_f.is_file() or dst_f.read_bytes() != src_f.read_bytes():
                shutil.copy2(src_f, dst_f)
            sjson_count += 1
        logger.log(f"  Verified/deployed {sjson_count} SJSON files in {live_sjson}")
    else:
        logger.log(f"  WARNING: sjson_templates directory not found at {tpl_sjson}")

    req_files = manifest.get("required_runtime_files", [])
    missing_req = [r for r in req_files if r != "build_state.json" and not (data_dir / r).is_file()]
    if missing_req:
        raise RuntimeError(f"Post-build check failed; missing required runtime files: {missing_req}")

    elapsed_sec = round(time.time() - float(sess["t_start_epoch"]), 2)
    state = {
        "schema_version": BUILD_SCHEMA_VERSION,
        "cache_schema_version": CACHE_SCHEMA_VERSION,
        "slice_id": manifest.get("slice_id", "monk_wirral_v1"),
        "mod_version": manifest.get("mod_version", "0.1.0"),
        "status": "ok",
        "built_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "build_duration_sec": elapsed_sec,
        "gpu_used": sess["gpu_label"],
        "map_workers": sess["map_workers"],
        "rebuilt_units": sess["rebuilt_count"],
        "cached_units": sess["cached_count"],
        "layout": sess["mode"],
        "sworn_dir": sess["sworn_dir"],
        "hades2_content": sess["hades2_content"],
        "shadow_verts_total": shadow_verts,
        "shadow_budget_mb": shadow_mb,
        "recipe_hashes": sess["completed_hashes"],
        "built_files": sorted(set(sess["built_files_rel"])),
    }
    state_path = data_dir / "build_state.json"
    _atomic_write_json(state_path, state)
    logger.log(f"  Wrote {state_path}")
    set_console_title(f"SWORN Asset Builder - BUILD COMPLETE ({elapsed_sec:.1f}s)")
    logger.log(
        f"\nBUILD COMPLETE in {elapsed_sec:.1f}s "
        f"(rebuilt={sess['rebuilt_count']}, cached={sess['cached_count']}, gpu={sess['gpu_label']})! "
        f"You can now launch/restart Hades II through r2modman."
    )


def run_build(args) -> int:
    stage = (args.stage or "all").strip().lower()
    if stage != "all" and stage not in STAGES_ORDER:
        raise ValueError(f"Unknown --stage {stage!r}. Valid stages: all, {', '.join(STAGES_ORDER)}")

    builder_dir = APP_DIR
    mode, mod_guid, data_dir, cfg_path = detect_layout(builder_dir, args.data_dir, args.config_file)
    data_dir.mkdir(parents=True, exist_ok=True)
    append_log = stage not in ("all", "init")
    quiet_stdout = bool(args.non_interactive and stage != "all")
    global _SUPPRESS_CONSOLE_TITLE
    _SUPPRESS_CONSOLE_TITLE = quiet_stdout
    logger = TeeLogger(data_dir / "sworn_builder.log", append=append_log, quiet_stdout=quiet_stdout)

    manifest_path = Path(args.manifest).resolve() if args.manifest else (builder_dir / "conversion_manifest.json")
    recipes_root = Path(args.recipes_dir).resolve() if args.recipes_dir else (builder_dir / "recipes")
    # Keep intermediate staging under system TEMP with a short 8-char hash of data_dir so nested
    # Tilesets\Wirral\Props\...\*.png paths stay well below Windows MAX_PATH (260 chars) even
    # inside deep r2modman profile folders.
    data_hash = hashlib.sha256(str(data_dir).lower().encode("utf-8")).hexdigest()[:8]
    stage_tmp = Path(tempfile.gettempdir()) / f"sb_{data_hash}"
    sess_file = stage_tmp / "sess.json"

    try:
        if not manifest_path.is_file():
            raise FileNotFoundError(f"conversion_manifest.json not found at {manifest_path}")
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        assets = manifest.get("assets", [])
        packages_cfg = manifest.get("packages", {})

        vfx_assets = [a for a in assets if a.get("layer_role") not in {"3d_model", "attached_prop", "model_texture", "fmod_audio_bank", "hades2_native_map"}]
        model_assets = [a for a in assets if a.get("layer_role") in {"3d_model", "attached_prop"}]
        model_texture_assets = [a for a in assets if a.get("layer_role") == "model_texture"]
        audio_assets = [a for a in assets if a.get("layer_role") == "fmod_audio_bank"]
        map_assets = [a for a in assets if a.get("layer_role") == "hades2_native_map"]

        map_target_pkgs: set[str] = {
            a.get("outputs", {}).get("pkg_name") or build_hades2_map.get_biome_pkg_info(a.get("transform", {}).get("biome", "R"))[0]
            for a in map_assets
        }
        maps_by_biome: dict[str, list[dict]] = {}
        for entry in map_assets:
            b_key = entry.get("transform", {}).get("biome", "R")
            maps_by_biome.setdefault(b_key, []).append(entry)
        vfx_by_pkg: dict[str, list[dict]] = {}
        for entry in vfx_assets:
            pn = entry["outputs"].get("pkg_name")
            if pn:
                vfx_by_pkg.setdefault(pn, []).append(entry)

        # Initialize session on `all` or `init` (or lazily if missing)
        if stage in ("all", "init") or not sess_file.is_file():
            prev_hashes, prev_in_progress = load_previous_state(data_dir, args.force, manifest.get("mod_version", "0.1.0"))

            set_console_title(f"SWORN Asset Builder ({mod_guid}) - Initializing...")
            logger.log("=" * 68)
            logger.log(f"SWORN Asset Builder ({mod_guid}) | layout={mode} | stage={stage}")
            logger.log(f"Builder dir : {builder_dir}")
            logger.log(f"Data output : {data_dir}")
            logger.log(f"Config path : {cfg_path} (exists={cfg_path.exists()})")
            logger.log("=" * 68)

            gpu_mode, gpu_idx, gpu_label = select_best_texconv_gpu(args.gpu, logger)
            map_workers = select_auto_worker_count(args.jobs, logger)
            logger.log(f"Map workers : {map_workers} parallel process(es) | cache={'disabled (--force)' if args.force else 'incremental'}")

            sworn_dir = resolve_sworn_dir(args.sworn_dir, cfg_path, args.non_interactive, logger)
            hades2_content = resolve_hades2_content(args.hades2_dir, builder_dir, args.non_interactive, logger)
            granny_dll = find_granny_dll_in_hades2(hades2_content)
            ref_sdb = hades2_content / "GR2" / "_Optimized" / "Blank.sdb"
            sworn_aa_dir = sworn_dir / "SWORN_Data" / "StreamingAssets" / "aa" / "StandaloneWindows64"

            logger.log(f"Granny DLL  : {granny_dll}")
            logger.log(f"Ref SDB     : {ref_sdb}")
            logger.log(f"Slice       : {manifest.get('slice_id')} (v{manifest.get('mod_version')}, {len(assets)} manifest recipes)")

            planned_pkg_hashes: dict[str, str] = {}
            planned_biome_hashes: dict[str, str] = {}
            cached_count = 0
            dirty_standalone_pkgs: list[str] = []
            for pn, p_entries in sorted(vfx_by_pkg.items()):
                if pn in map_target_pkgs:
                    continue
                phash = compute_vfx_pkg_hash(pn, p_entries, packages_cfg.get(pn, {}), builder_dir, sworn_aa_dir)
                planned_pkg_hashes[pn] = phash
                out_pkg = data_dir / f"{pn}.pkg"
                if prev_hashes.get(f"pkg:{pn}") == phash and out_pkg.is_file() and out_pkg.with_suffix(".pkg_manifest").is_file():
                    cached_count += 1
                else:
                    dirty_standalone_pkgs.append(pn)

            dirty_biomes: list[str] = []
            for b_key, b_entries in sorted(maps_by_biome.items()):
                biome_pkg, _ = build_hades2_map.get_biome_pkg_info(b_key)
                first_reg_path = builder_dir / b_entries[0].get("transform", {}).get("registry", "map_object_registry.json")
                b_hash = compute_biome_maps_hash(
                    b_key, biome_pkg, b_entries, vfx_by_pkg.get(biome_pkg, []),
                    packages_cfg.get(biome_pkg, {}), first_reg_path, builder_dir, sworn_aa_dir,
                )
                planned_biome_hashes[b_key] = b_hash
                out_pkg = data_dir / f"{biome_pkg}.pkg"
                all_maps_exist = all(
                    (data_dir / rel.replace("/", "\\")).is_file()
                    for e in b_entries
                    for rel in e.get("outputs", {}).get("deployed_rel_paths", [])
                )
                if prev_hashes.get(f"biome:{b_key}") == b_hash and out_pkg.is_file() and out_pkg.with_suffix(".pkg_manifest").is_file() and all_maps_exist:
                    cached_count += 1
                else:
                    dirty_biomes.append(b_key)

            dirty_map_pkgs = [build_hades2_map.get_biome_pkg_info(b)[0] for b in dirty_biomes]

            # Check if we are resuming an interrupted ('in_progress') install with intact TEMP staging
            resumed_stages: list[str] = []
            resumed_deferred: dict[str, list[str]] = {}
            preserve_tmp = False
            if prev_in_progress is not None:
                prev_completed = [s for s in prev_in_progress.get("completed_stages", []) if s in STAGES_ORDER]
                prev_biome_h = prev_in_progress.get("biome_hashes_in_progress", {})
                prev_def = prev_in_progress.get("deferred_merge_queues", {})
                staging_intact = (
                    stage_tmp.is_dir()
                    and prev_biome_h == planned_biome_hashes
                    and all(Path(p).is_file() for plist in prev_def.values() for p in plist)
                )
                if staging_intact:
                    preserve_tmp = True
                    resumed_stages = list(prev_completed)
                    resumed_deferred = {k: list(v) for k, v in prev_def.items()}
                    logger.log(f"[init] Resuming interrupted install from checkpoint (completed stages: {', '.join(resumed_stages) or 'none'})")
                else:
                    # TEMP staging was cleared (e.g. PC reboot): drop biome staging stages and re-queue
                    # any 3D models whose textures merge into a dirty biome package, keeping all other outputs cached.
                    staging_stages = {"biome_props", "maps_1", "maps_2", "maps_3", "maps_4", "biome_pack"}
                    resumed_stages = [s for s in prev_completed if s not in staging_stages]
                    dirty_map_pkg_names = {f"{p}.pkg" for p in dirty_map_pkgs}
                    for ma in model_assets:
                        m_target = ma.get("outputs", {}).get("merged_into_pkg")
                        if m_target and Path(m_target).name in dirty_map_pkg_names:
                            prev_hashes.pop(f"model:{ma['asset_id']}", None)
                    logger.log("[init] Resuming interrupted install (TEMP staging missing - reusing finished models/VFX/audio, re-rendering biome staging)")

            if not preserve_tmp:
                if stage_tmp.exists():
                    shutil.rmtree(stage_tmp, ignore_errors=True)
            stage_tmp.mkdir(parents=True, exist_ok=True)

            # Active VFX packages that will force dependent merged-texture models to rebuild.
            # On resume with intact deferred_merge_queues, models already built & queued into dirty_map_pkgs
            # remain cache-valid!
            active_vfx_for_models = set(dirty_standalone_pkgs)
            if not preserve_tmp:
                active_vfx_for_models |= set(dirty_map_pkgs)

            sess = {
                "mode": mode,
                "mod_guid": mod_guid,
                "sworn_dir": str(sworn_dir),
                "hades2_content": str(hades2_content),
                "granny_dll": str(granny_dll),
                "ref_sdb": str(ref_sdb),
                "gpu_mode": gpu_mode,
                "gpu_idx": gpu_idx,
                "gpu_label": gpu_label,
                "map_workers": map_workers,
                "t_start_epoch": time.time(),
                "prev_hashes": prev_hashes,
                "completed_hashes": dict(prev_hashes),
                "planned_pkg_hashes": planned_pkg_hashes,
                "planned_biome_hashes": planned_biome_hashes,
                "resumed_stages": resumed_stages,
                "completed_stages": list(resumed_stages),
                "dirty_standalone_pkgs": dirty_standalone_pkgs,
                "dirty_biomes": dirty_biomes,
                "dirty_map_pkgs": dirty_map_pkgs,
                "active_vfx_pkgs": sorted(active_vfx_for_models),
                "deferred_merge_queues": resumed_deferred,
                "built_gpks": [],
                "built_files_rel": [],
                "rebuilt_count": 0,
                "cached_count": cached_count,
            }
            if stage == "init":
                write_stage_checkpoint(data_dir, manifest, sess, "init")
                _atomic_write_json(sess_file, sess)
                logger.log("[init] Stage session initialized successfully.")
                return 0
            _atomic_write_json(sess_file, sess)
        else:
            sess = json.loads(sess_file.read_text(encoding="utf-8"))

        sworn_dir = Path(sess["sworn_dir"])
        hades2_content = Path(sess["hades2_content"])
        granny_dll = Path(sess["granny_dll"])
        ref_sdb = Path(sess["ref_sdb"])
        sworn_aa_dir = sworn_dir / "SWORN_Data" / "StreamingAssets" / "aa" / "StandaloneWindows64"
        install_deppth2_gpu_patch(sess["gpu_mode"], sess["gpu_idx"], logger)

        model_groups = _partition_models(model_assets)
        map_groups = _partition_maps(map_assets)
        stages_to_run = STAGES_ORDER[1:] if stage == "all" else [stage]

        for st in stages_to_run:
            if st == "vfx_bosses":
                _run_vfx_group(
                    st,
                    [
                        "JarlUlsfark-SWORNConstructs_BossGawain",
                        "JarlUlsfark-SWORNConstructs_BossLadyKay",
                        "JarlUlsfark-SWORNConstructs_Challenges",
                    ],
                    vfx_by_pkg, packages_cfg, sess, stage_tmp, builder_dir, data_dir, sworn_dir, logger,
                )
            elif st == "vfx_monk":
                other_standalone = sorted(
                    pn for pn in vfx_by_pkg
                    if pn not in map_target_pkgs
                    and pn not in {
                        "JarlUlsfark-SWORNConstructs_BossGawain",
                        "JarlUlsfark-SWORNConstructs_BossLadyKay",
                        "JarlUlsfark-SWORNConstructs_Challenges",
                    }
                )
                _run_vfx_group(st, other_standalone, vfx_by_pkg, packages_cfg, sess, stage_tmp, builder_dir, data_dir, sworn_dir, logger)
            elif st in model_groups:
                _run_model_group(st, model_groups[st], sess, stage_tmp, builder_dir, recipes_root, data_dir, sworn_aa_dir, granny_dll, ref_sdb, logger)
            elif st == "model_textures":
                _run_model_textures(model_texture_assets, sess, data_dir, sworn_aa_dir, logger)
            elif st == "audio":
                _run_audio(audio_assets, sess, data_dir, sworn_dir, hades2_content, logger)
            elif st == "biome_props":
                _run_biome_props(maps_by_biome, vfx_by_pkg, sess, stage_tmp, builder_dir, sworn_dir, logger)
            elif st in map_groups:
                _run_map_batch(st, map_groups[st], sess, stage_tmp, builder_dir, data_dir, sworn_dir, hades2_content, logger)
            elif st == "biome_pack":
                _run_biome_pack(maps_by_biome, packages_cfg, sess, stage_tmp, data_dir, logger)
            elif st == "finalize":
                _run_finalize(manifest, sess, data_dir, hades2_content, granny_dll, ref_sdb, logger)
                shutil.rmtree(stage_tmp, ignore_errors=True)
                return 0

            # Stage finished cleanly -> write atomic per-stage checkpoint & persist session
            write_stage_checkpoint(data_dir, manifest, sess, st)
            if stage_tmp.exists():
                _atomic_write_json(sess_file, sess)

        return 0

    except Exception as exc:
        set_console_title(f"SWORN Asset Builder ({mod_guid}) - BUILD FAILED")
        logger.log(f"\nBUILD FAILED (stage={stage}): {exc}")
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
    ap.add_argument("--gpu", default="auto", help="DXGI GPU adapter index for BC7 texconv ('auto', integer index like '0'/'1', or 'cpu').")
    ap.add_argument("--jobs", type=int, default=0, help="Parallel map rendering workers (0 = auto up to 6, 1 = sequential).")
    ap.add_argument("--stage", default="all", help="Build stage to execute ('all' or one of: " + ", ".join(STAGES_ORDER) + ").")
    ap.add_argument("--force", action="store_true", help="Ignore incremental recipe cache and rebuild every asset from scratch.")
    ap.add_argument("--non-interactive", action="store_true", help="Never prompt on stdin or open dialogs; fail with non-zero exit if paths are missing.")
    args = ap.parse_args(argv)

    rc = run_build(args)
    if getattr(sys, "frozen", False) and not args.non_interactive and args.stage == "all":
        try:
            input("\nPress Enter to close this window...")
        except EOFError:
            pass
    sys.exit(rc)


if __name__ == "__main__":
    multiprocessing.freeze_support()
    main()
