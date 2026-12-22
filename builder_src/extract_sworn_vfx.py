#!/usr/bin/env python3
"""Headless SWORN Unity Addressables VFX inspector and patch-resilient asset extractor.

References SWORN assets stably by (bundle_filename, asset_name, asset_type) rather than
hardcoded byte offsets or m_PathIDs so recipes survive future SWORN patches.
"""
import argparse
import glob
import json
import math
import os
import re
import sys
import warnings

warnings.filterwarnings("ignore")

import UnityPy


def detect_unity_version(sworn_dir: str, fallback: str = "2022.3.28f1") -> str:
    ggm = os.path.join(sworn_dir, "SWORN_Data", "globalgamemanagers")
    if os.path.exists(ggm):
        with open(ggm, "rb") as f:
            head = f.read(256)
        m = re.search(rb"20\d\d\.\d+\.\d+[a-z]\d+", head)
        if m:
            return m.group(0).decode("ascii")
    return fallback


def aa_dir(sworn_dir: str) -> str:
    return os.path.join(sworn_dir, "SWORN_Data", "StreamingAssets", "aa", "StandaloneWindows64")


def safe_hex(rgba):
    vals = [x if (isinstance(x, (int, float)) and math.isfinite(x)) else 0.0 for x in rgba]
    r, g, b, a = (vals + [1.0, 1.0, 1.0, 1.0])[:4]
    ri = min(255, max(0, int(round(r * 255))))
    gi = min(255, max(0, int(round(g * 255))))
    bi = min(255, max(0, int(round(b * 255))))
    return f"#{ri:02X}{gi:02X}{bi:02X}"


def cmd_inspect(args):
    ver = detect_unity_version(args.sworn_dir)
    UnityPy.config.FALLBACK_UNITY_VERSION = ver
    bdir = aa_dir(args.sworn_dir)
    q = args.query.lower()

    # Select candidate bundles matching query + core shared VFX bundles for dependency resolution
    all_bundles = sorted(glob.glob(os.path.join(bdir, "*.bundle")))
    matched = [p for p in all_bundles if q in os.path.basename(p).lower() and not os.path.basename(p).lower().endswith(("_audio_assets_all.bundle", "_model_assets_all.bundle"))]
    shared_names = [
        "base_vfx_textures_texture_assets_all.bundle",
        "patch_vfx_textures_texture_assets_all.bundle",
        "base_vfx_meshes_assets_all.bundle",
        "base_vfx_shaders_assets_all.bundle",
        "base_misc_vfx_assets_all.bundle",
        "base_misc_vfx_texture_assets_all.bundle",
        "base_misc_hovlstudio_texture_assets_all.bundle",
        "base_misc_epictoonfx_texture_assets_all.bundle",
        "base_misc_sbsnoise_texture_assets_all.bundle",
    ]
    shared = [os.path.join(bdir, n) for n in shared_names if os.path.exists(os.path.join(bdir, n))]
    load_list = sorted(set(matched + shared))
    if not matched:
        print(f"No bundles matched filename '{args.query}'. Scanning non-level VFX/mob/weapon bundles...", file=sys.stderr)
        load_list = [p for p in all_bundles if any(k in os.path.basename(p).lower() for k in ("weapon", "mob", "vfx", "player")) and not os.path.basename(p).lower().endswith(("_audio_assets_all.bundle", "_model_assets_all.bundle"))]

    env = UnityPy.load(*load_list)
    cab_to_bundle = {}
    obj_index = {}
    for bf_key, bf in env.files.items():
        bname = os.path.basename(bf_key)
        for fname, af in bf.files.items():
            if hasattr(af, "objects"):
                cab_to_bundle[fname.lower()] = bname
                for pid, o in af.objects.items():
                    obj_index[(fname.lower(), pid)] = o

    def resolve_pptr(owner_af, fid, pid):
        if not pid:
            return None, None
        if fid == 0:
            return owner_af.objects.get(pid), cab_to_bundle.get(owner_af.name.lower(), owner_af.name)
        exts = getattr(owner_af, "externals", [])
        if 0 <= fid - 1 < len(exts):
            ext = exts[fid - 1]
            cab = os.path.basename(getattr(ext, "path", "") or getattr(ext, "name", "")).lower()
            o = obj_index.get((cab, pid))
            if o:
                return o, cab_to_bundle.get(cab, cab)
            return None, f"UNLOADED:{cab}#{pid}"
        return None, None

    def summarize_mat(mo):
        mt = mo.read_typetree()
        af = mo.assets_file
        props = mt.get("m_SavedProperties", {})
        floats = {k: round(v, 4) for k, v in props.get("m_Floats", []) if isinstance(v, (int, float)) and any(w in k.lower() for w in ("blend", "src", "dst", "intens", "opac", "erod"))}
        texs = {}
        for k, v in props.get("m_TexEnvs", []):
            tp = v.get("m_Texture", {})
            if tp.get("m_PathID"):
                to, tb = resolve_pptr(af, tp.get("m_FileID", 0), tp.get("m_PathID", 0))
                if to:
                    td = to.read()
                    texs[k] = {"bundle": tb, "asset_name": td.m_Name, "asset_type": to.type.name, "size": f"{getattr(td,'m_Width','?')}x{getattr(td,'m_Height','?')}"}
                else:
                    texs[k] = {"unresolved": tb}
        return {"name": mt.get("m_Name"), "floats": floats, "textures": texs}

    blessing_tags = ("(courage)", "(crit)", "(death)", "(flame)", "(frost)", "(shadow)", "(venom)", "(wind)")
    results = []
    for bf_key, bf in env.files.items():
        bname = os.path.basename(bf_key)
        if matched and os.path.join(bdir, bname) not in matched:
            continue
        for af in bf.files.values():
            if not hasattr(af, "container"):
                continue
            for guid, pptr in af.container.items():
                if pptr.path_id == 0:
                    continue
                obj = pptr.deref()
                if obj.type.name != "GameObject":
                    continue
                d = obj.read()
                nm = getattr(d, "m_Name", "") or ""
                if q not in nm.lower() and not matched:
                    continue
                if not args.include_blessings and any(bt in nm.lower() for bt in blessing_tags):
                    continue
                if "vfx" not in nm.lower() and "prefab" not in nm.lower() and "bolt" not in nm.lower() and "projectile" not in nm.lower():
                    continue

                def walk(go_obj):
                    gt = go_obj.read_typetree()
                    gaf = go_obj.assets_file
                    node = {"name": gt.get("m_Name"), "active": bool(gt.get("m_IsActive", 1)), "ps": None, "renderer": None, "children": []}
                    for cp in gt.get("m_Component", []):
                        c, _ = resolve_pptr(gaf, cp["component"].get("m_FileID", 0), cp["component"].get("m_PathID", 0))
                        if not c:
                            continue
                        if c.type.name == "Transform":
                            tr = c.read_typetree()
                            for ch in tr.get("m_Children", []):
                                cht, _ = resolve_pptr(gaf, ch.get("m_FileID", 0), ch.get("m_PathID", 0))
                                if cht:
                                    go_ref = cht.read_typetree().get("m_GameObject", {})
                                    chgo, _ = resolve_pptr(gaf, go_ref.get("m_FileID", 0), go_ref.get("m_PathID", 0))
                                    if chgo:
                                        node["children"].append(walk(chgo))
                        elif c.type.name == "ParticleSystem":
                            pt = c.read_typetree()
                            im = pt.get("InitialModule", {})
                            uv = pt.get("UVModule", {})
                            mc = im.get("startColor", {}).get("maxColor", {})
                            node["ps"] = {
                                "lifetime": round(im.get("startLifetime", {}).get("scalar", 0), 3),
                                "size": round(im.get("startSize", {}).get("scalar", 0), 3),
                                "start_color": safe_hex([mc.get("r", 1), mc.get("g", 1), mc.get("b", 1), mc.get("a", 1)]),
                                "uv_tiles": [uv.get("tilesX"), uv.get("tilesY")] if uv.get("enabled") else None,
                            }
                        elif c.type.name in ("ParticleSystemRenderer", "MeshRenderer", "TrailRenderer"):
                            rt = c.read_typetree()
                            mats = []
                            for mp in rt.get("m_Materials", []):
                                mo, _ = resolve_pptr(gaf, mp.get("m_FileID", 0), mp.get("m_PathID", 0))
                                if mo:
                                    mats.append(summarize_mat(mo))
                            mesh = None
                            mp = rt.get("m_Mesh")
                            if mp and mp.get("m_PathID"):
                                mo, mb = resolve_pptr(gaf, mp.get("m_FileID", 0), mp.get("m_PathID", 0))
                                mesh = f"{mo.read().m_Name}@{mb}" if mo else mb
                            node["renderer"] = {"type": c.type.name, "mode": rt.get("m_RenderMode"), "mesh": mesh, "materials": mats}
                    return node

                results.append({"bundle": bname, "prefab_name": nm, "container_guid_hint": guid, "tree": walk(obj)})

    out = {"unity_version": ver, "query": args.query, "prefab_count": len(results), "prefabs": sorted(results, key=lambda x: x["prefab_name"])}
    text = json.dumps(out, indent=2)
    if args.out:
        os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
        with open(args.out, "w", encoding="utf-8") as f:
            f.write(text)
        print(f"Wrote {len(results)} prefabs to {args.out}")
    else:
        print(text)


def cmd_extract(args):
    ver = detect_unity_version(args.sworn_dir)
    UnityPy.config.FALLBACK_UNITY_VERSION = ver
    bpath = os.path.join(aa_dir(args.sworn_dir), args.bundle)
    if not os.path.exists(bpath):
        print(f"ERROR: Bundle not found: {bpath}", file=sys.stderr)
        sys.exit(2)

    env = UnityPy.load(bpath)
    want_type = args.type
    matches = []
    for obj in env.objects:
        if obj.type.name != want_type:
            continue
        try:
            d = obj.read()
        except Exception:
            continue
        if getattr(d, "m_Name", None) == args.asset:
            matches.append((obj, d))

    if not matches:
        print(f"ERROR: Asset '{args.asset}' (type={want_type}) not found in {args.bundle}", file=sys.stderr)
        sys.exit(3)

    obj, d = matches[0]
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)

    if want_type == "Texture2D":
        img = d.image.convert("RGBA")
        img.save(args.out, format="PNG", optimize=False)
        info = {
            "bundle": args.bundle,
            "asset_name": d.m_Name,
            "asset_type": want_type,
            "size": [img.width, img.height],
            "texture_format": int(d.m_TextureFormat),
            "out": os.path.abspath(args.out),
        }
        print(json.dumps(info))
    elif want_type == "Mesh":
        obj_txt = d.export()
        with open(args.out, "w", encoding="utf-8") as f:
            f.write(obj_txt)
        print(json.dumps({"bundle": args.bundle, "asset_name": d.m_Name, "asset_type": want_type, "out": os.path.abspath(args.out)}))
    else:
        tree = obj.read_typetree()
        with open(args.out, "w", encoding="utf-8") as f:
            json.dump(tree, f, indent=2, default=str)
        print(json.dumps({"bundle": args.bundle, "asset_name": d.m_Name, "asset_type": want_type, "out": os.path.abspath(args.out)}))


def cmd_extract_batch(args):
    """Extract many SWORN assets grouped by bundle so each Unity bundle is loaded only once."""
    ver = detect_unity_version(args.sworn_dir)
    UnityPy.config.FALLBACK_UNITY_VERSION = ver
    with open(args.spec_json, "r", encoding="utf-8") as f:
        items = json.load(f)

    by_bundle = {}
    for item in items:
        by_bundle.setdefault(item["bundle"], []).append(item)

    extracted = []
    for bundle, bitems in sorted(by_bundle.items()):
        bpath = os.path.join(aa_dir(args.sworn_dir), bundle)
        if not os.path.exists(bpath):
            print(f"ERROR: Bundle not found: {bpath}", file=sys.stderr)
            sys.exit(2)
        env = UnityPy.load(bpath)
        want = {}
        for it in bitems:
            want.setdefault((it["asset_type"], it["asset_name"]), []).append(it["out"])

        found_keys = set()
        for obj in env.objects:
            tname = obj.type.name
            if not any(k[0] == tname for k in want):
                continue
            try:
                d = obj.read()
            except Exception:
                continue
            key = (tname, getattr(d, "m_Name", None))
            if key not in want or key in found_keys:
                continue
            found_keys.add(key)
            outs = want[key]
            for out_path in outs:
                os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
                if tname == "Texture2D":
                    img = d.image.convert("RGBA")
                    img.save(out_path, format="PNG", optimize=False)
                elif tname == "Mesh":
                    with open(out_path, "w", encoding="utf-8") as fh:
                        fh.write(d.export())
                else:
                    with open(out_path, "w", encoding="utf-8") as fh:
                        json.dump(obj.read_typetree(), fh, indent=2, default=str)
                extracted.append({"bundle": bundle, "asset_name": key[1], "asset_type": tname, "out": os.path.abspath(out_path)})

        missing = set(want.keys()) - found_keys
        if missing:
            print(f"ERROR: Missing assets in {bundle}: {sorted(missing)[:5]}", file=sys.stderr)
            sys.exit(3)

    print(json.dumps({"extracted_count": len(extracted), "bundles_loaded": len(by_bundle)}))


def main():
    parser = argparse.ArgumentParser(description="Inspect and extract SWORN VFX assets stably by (bundle, m_Name, asset_type).")
    sub = parser.add_subparsers(dest="command", required=True)

    p_ins = sub.add_parser("inspect", help="Inspect SWORN VFX prefabs, ParticleSystems, Materials, and textures matching a query.")
    p_ins.add_argument("--sworn-dir", required=True, help="Path to SWORN base game directory (READ-ONLY).")
    p_ins.add_argument("--query", required=True, help="Weapon attack or enemy name keyword (e.g., Mace, MagicStaff, HammerKnight).")
    p_ins.add_argument("--include-blessings", action="store_true", help="Include blessing color variants in output.")
    p_ins.add_argument("--out", default=None, help="Optional JSON output path.")
    p_ins.set_defaults(func=cmd_inspect)

    p_ext = sub.add_parser("extract", help="Extract a single SWORN asset stably by bundle filename, m_Name, and class type.")
    p_ext.add_argument("--sworn-dir", required=True, help="Path to SWORN base game directory (READ-ONLY).")
    p_ext.add_argument("--bundle", required=True, help="Bundle filename under StandaloneWindows64/ (e.g., base_vfx_textures_texture_assets_all.bundle).")
    p_ext.add_argument("--asset", required=True, help="Exact Unity m_Name of the asset (e.g., T_Ring_34).")
    p_ext.add_argument("--type", default="Texture2D", choices=["Texture2D", "Mesh", "Material", "GameObject"], help="Unity asset class type.")
    p_ext.add_argument("--out", required=True, help="Output file path (.png for Texture2D, .obj for Mesh, .json otherwise).")
    p_ext.set_defaults(func=cmd_extract)

    p_bat = sub.add_parser("extract-batch", help="Extract many SWORN assets from a JSON spec list, loading each bundle once.")
    p_bat.add_argument("--sworn-dir", required=True, help="Path to SWORN base game directory (READ-ONLY).")
    p_bat.add_argument("--spec-json", required=True, help="JSON file containing [{bundle, asset_name, asset_type, out}, ...].")
    p_bat.set_defaults(func=cmd_extract_batch)

    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
