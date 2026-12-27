"""Pure-Python Supergiant Binary v12 (SGB1 .thing_bin) reader/writer & .map_text generator for Hades II.

Verified byte-for-byte against base Hades II Content\\Maps\\bin\\*.thing_bin files.
Zero external dependencies; runs headlessly inside both dev Python and SwornAssetBuilder.exe.
"""
import argparse
import json
import struct
from pathlib import Path
from typing import Any


def _read_opt_str(buf: bytes, off: int) -> tuple[str | None, int]:
    has = buf[off]
    off += 1
    if not has:
        return None, off
    ln = struct.unpack_from("<I", buf, off)[0]
    off += 4
    return buf[off : off + ln].decode("utf-8", errors="replace"), off + ln


def _write_opt_str(out: bytearray, s: str | None) -> None:
    if s is None:
        out.append(0)
    else:
        raw = s.encode("utf-8")
        out.append(1)
        out.extend(struct.pack("<I", len(raw)))
        out.extend(raw)


def read_thing_bin(path: Path) -> list[dict[str, Any]]:
    """Decode a Hades II SGB1 v12 .thing_bin file into a list of Thing dicts."""
    b = path.read_bytes()
    if b[:4] != b"SGB1":
        raise ValueError(f"Invalid SGB1 magic in {path}: {b[:4]!r}")
    ver, count = struct.unpack_from("<II", b, 4)
    if ver != 12:
        raise ValueError(f"Unsupported SGB1 version {ver} in {path} (expected 12)")

    off = 12
    things: list[dict[str, Any]] = []
    for idx in range(count):
        active, allow_drawable, attach_to_owner = b[off], b[off + 1], b[off + 2]
        alpha, angle = struct.unpack_from("<ff", b, off + 3)
        off += 11

        n_attach = struct.unpack_from("<I", b, off)[0]
        off += 4
        attach_ids = list(struct.unpack_from(f"<{n_attach}I", b, off)) if n_attach else []
        off += 4 * n_attach

        attached_to_id = struct.unpack_from("<I", b, off)[0]
        off += 4

        # 22 fixed bytes: flags3(3) + Color(u32) + DataMutation(f32) + FlipH(u8) + LayerFlag(u8) + pad9(9)
        flags3 = b[off : off + 3]
        color = struct.unpack_from("<I", b, off + 3)[0]
        data_mut = struct.unpack_from("<f", b, off + 7)[0]
        flip_h = b[off + 11]
        layer_flag = b[off + 12]
        pad9 = b[off + 13 : off + 22]
        off += 22

        n_groups = struct.unpack_from("<I", b, off)[0]
        off += 4
        groups: list[str] = []
        for _ in range(n_groups):
            gs, off = _read_opt_str(b, off)
            if gs is not None:
                groups.append(gs)

        help_text, off = _read_opt_str(b, off)
        mid12 = b[off : off + 12]
        off += 12
        tid = struct.unpack_from("<I", b, off)[0]
        off += 4
        invert2 = b[off : off + 2]
        off += 2
        loc_x, loc_y = struct.unpack_from("<ff", b, off)
        off += 8

        name, off = _read_opt_str(b, off)
        offset_z, parallax, n_pts = struct.unpack_from("<ffI", b, off)
        off += 12
        pts: list[tuple[float, float]] = []
        for _ in range(n_pts):
            px, py = struct.unpack_from("<ff", b, off)
            pts.append((px, py))
            off += 8

        scale, scale_x, sort_bounds_scale, skew_angle, skew_scale, tallness = struct.unpack_from("<6f", b, off)
        tail4 = b[off + 24 : off + 28]
        off += 28

        things.append({
            "Active": bool(active),
            "AllowDrawable": bool(allow_drawable),
            "AttachToOwner": bool(attach_to_owner),
            "Alpha": alpha,
            "Angle": angle,
            "AttachIds": attach_ids,
            "AttachedToId": attached_to_id,
            "Flags3": list(flags3),
            "Color": color,
            "DataMutation": data_mut,
            "FlipHorizontal": bool(flip_h),
            "LayerFlag": layer_flag,
            "Pad9": list(pad9),
            "GroupNames": groups,
            "HelpTextId": help_text,
            "Mid12": list(mid12),
            "Id": tid,
            "Invert2": list(invert2),
            "Location": {"X": loc_x, "Y": loc_y},
            "Name": name,
            "OffsetZ": offset_z,
            "ParallaxAmount": parallax,
            "Points": [{"X": px, "Y": py} for px, py in pts],
            "Scale": scale,
            "ScaleX": scale_x,
            "SortBoundsScale": sort_bounds_scale,
            "SkewAngle": skew_angle,
            "SkewScale": skew_scale,
            "Tallness": tallness,
            "Tail4": list(tail4),
        })

    if off != len(b):
        raise ValueError(f"SGB1 v12 trailing bytes in {path}: parsed {off}/{len(b)} bytes")
    return things


def write_thing_bin(things: list[dict[str, Any]], out_path: Path) -> Path:
    """Encode a list of Thing dicts into a Hades II SGB1 v12 .thing_bin file."""
    out = bytearray()
    out.extend(b"SGB1")
    out.extend(struct.pack("<II", 12, len(things)))

    for t in things:
        active = 1 if t.get("Active", True) else 0
        allow_draw = 1 if t.get("AllowDrawable", True) else 0
        attach_owner = 1 if t.get("AttachToOwner", False) else 0
        alpha = float(t.get("Alpha", -1.0))
        angle = float(t.get("Angle", 0.0))
        out.extend(struct.pack("<BBBff", active, allow_draw, attach_owner, alpha, angle))

        attach_ids = t.get("AttachIds", [])
        out.extend(struct.pack("<I", len(attach_ids)))
        for aid in attach_ids:
            out.extend(struct.pack("<I", int(aid)))

        out.extend(struct.pack("<I", int(t.get("AttachedToId", 0))))

        flags3 = bytes(t.get("Flags3", [0, 0, 1]))
        color = int(t.get("Color", 0xFFFFFFFF))
        data_mut = float(t.get("DataMutation", 0.0))
        flip_h = 1 if t.get("FlipHorizontal", False) else 0
        layer_flag = int(t.get("LayerFlag", 1))
        pad9 = bytes(t.get("Pad9", [0] * 9))
        out.extend(flags3)
        out.extend(struct.pack("<IfBB", color, data_mut, flip_h, layer_flag))
        out.extend(pad9)

        groups = t.get("GroupNames", ["Standing"])
        out.extend(struct.pack("<I", len(groups)))
        for g in groups:
            _write_opt_str(out, g)

        _write_opt_str(out, t.get("HelpTextId", None))
        out.extend(bytes(t.get("Mid12", [0] * 12)))
        out.extend(struct.pack("<I", int(t["Id"])))
        out.extend(bytes(t.get("Invert2", [0, 0])))

        loc = t.get("Location", {"X": 0.0, "Y": 0.0})
        out.extend(struct.pack("<ff", float(loc["X"]), float(loc["Y"])))

        _write_opt_str(out, t.get("Name"))

        pts = t.get("Points", [])
        out.extend(struct.pack("<ffI", float(t.get("OffsetZ", 0.0)), float(t.get("ParallaxAmount", 1.0)), len(pts)))
        for pt in pts:
            out.extend(struct.pack("<ff", float(pt["X"]), float(pt["Y"])))

        out.extend(struct.pack(
            "<6f",
            float(t.get("Scale", 1.0)),
            float(t.get("ScaleX", 0.0)),
            float(t.get("SortBoundsScale", 1.0)),
            float(t.get("SkewAngle", 0.0)),
            float(t.get("SkewScale", 0.0)),
            float(t.get("Tallness", 0.0)),
        ))
        out.extend(bytes(t.get("Tail4", [0, 0, 0, 0])))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_bytes(bytes(out))
    return out_path


def make_thing(
    tid: int,
    name: str,
    x: float,
    y: float,
    group: str = "Standing",
    groups: list[str] | None = None,
    scale: float = 1.0,
    angle: float = 0.0,
    flip_h: bool = False,
    offset_z: float = 0.0,
    tallness: float = 0.0,
    color: int = 0xFFFFFFFF,
    points: list[tuple[float, float]] | None = None,
    layer_flag: int = 1,
) -> dict[str, Any]:
    """Build a canonical SGB1 v12 Thing record dict."""
    return {
        "Active": True,
        "AllowDrawable": True,
        "AttachToOwner": False,
        "Alpha": -1.0,
        "Angle": float(angle),
        "AttachIds": [],
        "AttachedToId": 0,
        "Flags3": [0, 0, 1],
        "Color": color,
        "DataMutation": 0.0,
        "FlipHorizontal": bool(flip_h),
        "LayerFlag": layer_flag,
        "Pad9": [0] * 9,
        "GroupNames": list(groups) if groups else [group],
        "HelpTextId": None,
        "Mid12": [0] * 12,
        "Id": int(tid),
        "Invert2": [0, 0],
        "Location": {"X": float(x), "Y": float(y)},
        "Name": name,
        "OffsetZ": float(offset_z),
        "ParallaxAmount": 1.0,
        "Points": [{"X": float(px), "Y": float(py)} for px, py in (points or [])],
        "Scale": float(scale),
        "ScaleX": 0.0,
        "SortBoundsScale": 1.0,
        "SkewAngle": 0.0,
        "SkewScale": 0.0,
        "Tallness": float(tallness),
        "Tail4": [0, 0, 0, 0],
    }


def generate_map_text(
    out_path: Path,
    ref_map_text: Path | None = None,
    ambient_rgb: tuple[float, float, float] = (0.58, 0.72, 0.68),
    brightness: float = 0.55,
    backdrop_rgba: tuple[int, int, int, int] = (8, 14, 14, 255),
) -> Path:
    """Create a valid Hades II .map_text JSON file cloning standard ThingGroups from a reference map."""
    if ref_map_text and ref_map_text.exists():
        data = json.loads(ref_map_text.read_text(encoding="utf-8"))
    else:
        default_groups = [
            "Terrain_01", "Terrain_02", "Terrain_Decor_01", "Terrain_Decor_02",
            "FX_Terrain", "FX_Terrain_Top", "Standing", "FX_Standing_Add",
            "Impassable", "SpawnPoints", "Scripting", "Default",
        ]
        data = {
            "AmbientLightColor": {"X": ambient_rgb[0], "Y": ambient_rgb[1], "Z": ambient_rgb[2]},
            "BackdropColor": {"R": backdrop_rgba[0], "G": backdrop_rgba[1], "B": backdrop_rgba[2], "A": backdrop_rgba[3]},
            "Brightness": brightness,
            "ThingGroups": [
                {
                    "BlendMode": 0, "ChildGroups": [], "Id": gid,
                    "NumSelectedAsDraw": 0, "NumSelectedAsLogic": 0, "NumThings": 0,
                    "NumThingsFrozen": 0, "NumThingsSelectable": 0, "NumThingsVisible": 0,
                    "ParentGroup": "", "Visible": True,
                }
                for gid in default_groups
            ],
        }
    data["AmbientLightColor"] = {"X": round(ambient_rgb[0], 3), "Y": round(ambient_rgb[1], 3), "Z": round(ambient_rgb[2], 3)}
    data["BackdropColor"] = {"R": backdrop_rgba[0], "G": backdrop_rgba[1], "B": backdrop_rgba[2], "A": backdrop_rgba[3]}
    data["Brightness"] = round(brightness, 3)

    # Ensure core groups exist
    existing = {g.get("Id") for g in data.get("ThingGroups", [])}
    for req in ("Terrain_01", "Terrain_Decor_01", "FX_Terrain", "Standing", "Impassable", "SpawnPoints", "Scripting", "Default"):
        if req not in existing:
            data.setdefault("ThingGroups", []).append({
                "BlendMode": 0, "ChildGroups": [], "Id": req,
                "NumSelectedAsDraw": 0, "NumSelectedAsLogic": 0, "NumThings": 0,
                "NumThingsFrozen": 0, "NumThingsSelectable": 0, "NumThingsVisible": 0,
                "ParentGroup": "", "Visible": True,
            })

    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    return out_path


def main(argv=None):
    ap = argparse.ArgumentParser(description="Pure-Python Hades II SGB1 v12 (.thing_bin) codec & verifier.")
    ap.add_argument("--inspect", type=Path, help="Decode and summarize a .thing_bin file.")
    ap.add_argument("--roundtrip-test", nargs="+", type=Path, help="Verify byte-for-byte decode->encode round-trip on .thing_bin files.")
    args = ap.parse_args(argv)

    if args.inspect:
        things = read_thing_bin(args.inspect)
        print(f"{args.inspect.name}: {len(things)} things")
        for t in things[:20]:
            print(f"  Id={t['Id']:6d} Name={t['Name']!r:32s} Group={t['GroupNames']} Loc=({t['Location']['X']:.1f},{t['Location']['Y']:.1f}) Scale={t['Scale']:.2f} Pts={len(t['Points'])}")

    if args.roundtrip_test:
        import tempfile
        with tempfile.TemporaryDirectory() as td:
            for p in args.roundtrip_test:
                orig = p.read_bytes()
                things = read_thing_bin(p)
                tmp_out = Path(td) / p.name
                write_thing_bin(things, tmp_out)
                rebuilt = tmp_out.read_bytes()
                if orig != rebuilt:
                    # Find first differing byte
                    diff_i = next((i for i in range(min(len(orig), len(rebuilt))) if orig[i] != rebuilt[i]), min(len(orig), len(rebuilt)))
                    raise SystemExit(f"[FAIL] {p.name}: mismatch at byte {diff_i} (orig={len(orig)}B, rebuilt={len(rebuilt)}B)")
                print(f"[PASS] {p.name}: {len(things)} things, {len(orig):,} bytes IDENTICAL round-trip!")


if __name__ == "__main__":
    main()
