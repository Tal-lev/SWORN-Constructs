"""Compile build_sworn_assets.py into a portable 64-bit Windows PyInstaller --onedir bundle.

Routes ALL PyInstaller build intermediates (--workpath, --specpath, --distpath)
to a temporary system directory so ZERO __pycache__, build/, or .spec artifacts
ever pollute the mod workspace.
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def _is_conda_python() -> bool:
    prefix = Path(sys.prefix)
    return (prefix / "conda-meta").is_dir() or "anaconda" in str(prefix).lower() or "miniconda" in str(prefix).lower()


def compile_onedir(builder_src: Path, out_dir: Path, exe_name: str = "SwornAssetBuilder", use_clean_venv: bool | None = None):
    builder_src = builder_src.resolve()
    out_dir = out_dir.resolve()
    entry = builder_src / "build_sworn_assets.py"
    if not entry.exists():
        raise FileNotFoundError(f"Entry script not found: {entry}")

    if use_clean_venv is None:
        # Automatically isolate Conda/Anaconda hosts into a clean temp venv so PyPI OpenBLAS numpy
        # (~15 MB) is bundled instead of Anaconda's ~610 MB Intel MKL DLL suite (mkl_intel_thread.2.dll, etc.).
        use_clean_venv = _is_conda_python()

    with tempfile.TemporaryDirectory(prefix="sworn_pyinstaller_") as tmp_str:
        tmp = Path(tmp_str)
        work_dir = tmp / "work"
        dist_dir = tmp / "dist"
        spec_dir = tmp / "spec"
        work_dir.mkdir()
        dist_dir.mkdir()
        spec_dir.mkdir()

        py_exe = sys.executable
        if use_clean_venv:
            venv_dir = tmp / "venv"
            print("[compile_builder] Detected Conda/Anaconda host; creating clean temporary build venv (OpenBLAS, zero MKL bloat)...")
            subprocess.run([sys.executable, "-m", "venv", str(venv_dir)], check=True)
            py_exe = str(venv_dir / "Scripts" / "python.exe")
            req_file = builder_src / "requirements.txt"
            install_cmd = [py_exe, "-m", "pip", "install", "--quiet", "--disable-pip-version-check"]
            if req_file.exists():
                install_cmd.extend(["-r", str(req_file)])
            else:
                install_cmd.extend(["UnityPy==1.25.4", "numpy>=1.26,<2.0", "Pillow>=10.0", "lz4>=4.3", "etcpak>=0.9.15", "deppth2", "zstandard"])
            install_cmd.append("pyinstaller")
            print("[compile_builder] Installing slim PyPI wheels into temporary build venv...")
            subprocess.run(install_cmd, check=True)

        cmd = [
            py_exe, "-m", "PyInstaller",
            "--onedir",
            "--console",
            "--clean",
            "--noconfirm",
            "--name", exe_name,
            "--workpath", str(work_dir),
            "--distpath", str(dist_dir),
            "--specpath", str(spec_dir),
            "--paths", str(builder_src),
            # Bundle all native/data dependencies needed on clean Windows PCs without Python/deppth2
            "--collect-all", "deppth2",
            "--collect-all", "PyTexturePacker",
            "--collect-all", "UnityPy",
            "--collect-all", "texture2ddecoder",
            "--collect-all", "astc_encoder",
            "--collect-all", "tpk_ar",
            "--collect-all", "etcpak",
            "--collect-all", "lz4",
            "--collect-data", "archspec",
            "--hidden-import", "fsspec",
            "--hidden-import", "fsspec.implementations.local",
            "--hidden-import", "fsspec.implementations.memory",
            "--hidden-import", "brotli",
            "--hidden-import", "zstandard",
            "--exclude-module", "fmod_toolkit",
            "--exclude-module", "pyfmodex",
            # Exclude unused heavy Pillow optional format codecs (AVIF=7.5 MB, WebP, LCMS, Tk)
            "--exclude-module", "PIL._avif",
            "--exclude-module", "PIL.AvifImagePlugin",
            "--exclude-module", "PIL._webp",
            "--exclude-module", "PIL.WebPImagePlugin",
            "--exclude-module", "PIL._imagingcms",
            "--exclude-module", "PIL.ImageCms",
            "--exclude-module", "PIL._imagingtk",
            "--exclude-module", "PIL.ImageTk",
            "--hidden-import", "PIL.Image",
            "--hidden-import", "PIL.ImageDraw",
            "--hidden-import", "PIL.ImageFilter",
            "--hidden-import", "PIL.ImageChops",
            "--hidden-import", "PIL.ImageEnhance",
            "--hidden-import", "numpy",
            # Explicitly include our local conversion modules from builder_src
            "--hidden-import", "unity_to_hades2",
            "--hidden-import", "pack_combined_gpk",
            "--hidden-import", "build_attached_prop",
            "--hidden-import", "png_to_hades2_pkg",
            "--hidden-import", "optimize_gpk_shadows",
            "--hidden-import", "extract_sworn_vfx",
            "--hidden-import", "transform_vfx",
            "--hidden-import", "build_sworn_audio_bank",
            "--hidden-import", "sgb1_codec",
            "--hidden-import", "extract_sworn_map",
            "--hidden-import", "resolve_map_objects",
            "--hidden-import", "build_hades2_map",
            # Exclude bulky unused GUI/scientific/cloud stacks so zip stays compact even on Anaconda hosts
            "--exclude-module", "matplotlib",
            "--exclude-module", "scipy",
            "--exclude-module", "pandas",
            "--exclude-module", "PyQt5",
            "--exclude-module", "PyQt6",
            "--exclude-module", "PySide2",
            "--exclude-module", "PySide6",
            "--exclude-module", "tkinter",
            "--exclude-module", "_tkinter",
            "--exclude-module", "IPython",
            "--exclude-module", "ipykernel",
            "--exclude-module", "jupyter",
            "--exclude-module", "notebook",
            "--exclude-module", "pytest",
            "--exclude-module", "panel",
            "--exclude-module", "bokeh",
            "--exclude-module", "holoviews",
            "--exclude-module", "botocore",
            "--exclude-module", "boto3",
            "--exclude-module", "s3fs",
            "--exclude-module", "gcsfs",
            "--exclude-module", "dask",
            "--exclude-module", "distributed",
            "--exclude-module", "pyarrow",
            "--exclude-module", "sklearn",
            "--exclude-module", "skimage",
            "--exclude-module", "selenium",
            "--exclude-module", "sphinx",
            "--exclude-module", "docutils",
            "--exclude-module", "babel",
            "--exclude-module", "llvmlite",
            "--exclude-module", "numba",
            "--exclude-module", "paramiko",
            "--exclude-module", "cryptography",
            "--exclude-module", "zmq",
            "--exclude-module", "tornado",
            "--exclude-module", "aiohttp",
            "--exclude-module", "grpc",
            "--exclude-module", "sqlalchemy",
            "--exclude-module", "lxml",
            "--exclude-module", "h5py",
            "--exclude-module", "tables",
            "--exclude-module", "sympy",
            "--exclude-module", "statsmodels",
            "--exclude-module", "networkx",
            "--exclude-module", "astropy",
            "--exclude-module", "cv2",
            "--exclude-module", "torch",
            "--exclude-module", "pygments",
            "--exclude-module", "jedi",
            "--exclude-module", "spyder",
            "--exclude-module", "conda",
            "--exclude-module", "openpyxl",
            "--exclude-module", "xlwings",
            "--exclude-module", "flask",
            "--exclude-module", "django",
            str(entry),
        ]
        print("[compile_builder] Running PyInstaller --onedir (clean temp workpath)...")
        proc = subprocess.run(cmd, cwd=str(tmp))
        if proc.returncode != 0:
            raise RuntimeError(f"PyInstaller failed with exit code {proc.returncode}")

        built_bundle = dist_dir / exe_name
        built_exe = built_bundle / f"{exe_name}.exe"
        built_internal = built_bundle / "_internal"
        if not built_exe.exists() or not built_internal.exists():
            raise RuntimeError(f"Expected --onedir outputs missing in {built_bundle}")

        # Verify deppth2/texconv.exe made it inside _internal
        texconvs = list(built_internal.rglob("texconv.exe"))
        if not texconvs:
            raise RuntimeError("Bundled deppth2/texconv/texconv.exe missing from _internal!")
        print(f"[compile_builder] Verified bundled texconv.exe: {texconvs[0].relative_to(built_bundle)}")

        # Safe trim: strip compiler/linker debug artifacts (*.iobj, *.ipdb, *.pdb, *.lib, *.exp)
        # accidentally packaged inside binary wheels (e.g. astc_encoder / etcpak ~13.4 MB) — never loaded at runtime.
        trimmed_bytes = 0
        trimmed_count = 0
        for junk in list(built_internal.rglob("*")):
            if junk.is_file() and junk.suffix.lower() in {".iobj", ".ipdb", ".pdb", ".lib", ".exp"}:
                trimmed_bytes += junk.stat().st_size
                junk.unlink()
                trimmed_count += 1
        if trimmed_count:
            print(f"[compile_builder] Trimmed {trimmed_count} compiler/linker artifacts ({trimmed_bytes / (1024*1024):.2f} MB)")

        # Deploy cleanly into out_dir, preserving conversion_manifest.json, recipes/, BUILDER_INSTRUCTIONS.txt
        out_dir.mkdir(parents=True, exist_ok=True)
        dst_exe = out_dir / f"{exe_name}.exe"
        dst_internal = out_dir / "_internal"
        if dst_exe.exists():
            dst_exe.unlink()
        if dst_internal.exists():
            shutil.rmtree(dst_internal)

        shutil.copy2(built_exe, dst_exe)
        shutil.copytree(built_internal, dst_internal)

        # Verify zero __pycache__ inside builder_src
        for pc in list(builder_src.rglob("__pycache__")):
            shutil.rmtree(pc, ignore_errors=True)

        total_bytes = dst_exe.stat().st_size + sum(p.stat().st_size for p in dst_internal.rglob("*") if p.is_file())
        print(f"[compile_builder] Deployed {dst_exe} + _internal/ ({total_bytes / (1024*1024):.2f} MB uncompressed)")
        return dst_exe


def main(argv=None):
    ap = argparse.ArgumentParser(description="Compile standalone SwornAssetBuilder.exe (--onedir) with zero workspace clutter.")
    ap.add_argument("--builder-src", required=True, help="Directory containing build_sworn_assets.py and conversion modules.")
    ap.add_argument("--out-dir", required=True, help="Target builder/ directory to receive SwornAssetBuilder.exe and _internal/.")
    ap.add_argument("--name", default="SwornAssetBuilder", help="Executable base name (default: SwornAssetBuilder).")
    ap.add_argument("--no-clean-venv", action="store_true", help="Disable automatic clean-venv isolation on Conda/Anaconda hosts.")
    args = ap.parse_args(argv)
    compile_onedir(
        Path(args.builder_src),
        Path(args.out_dir),
        exe_name=args.name,
        use_clean_venv=False if args.no_clean_venv else None,
    )


if __name__ == "__main__":
    main()
