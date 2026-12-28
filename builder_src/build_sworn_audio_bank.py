"""Headless, path-independent SWORN -> Hades II FMOD Studio 2.02 audio bank builder.

Extracts Wwise PCM16 .wem audio from the player's local SWORN installation,
uses the player's local Hades II Content/Audio/Desktop/FrogFamiliar.bank as a
structural FMOD template (never redistributed), compiles SwornWeaponsAudio.bank
and GUIDs.txt deterministically, and live-verifies every generated event GUID
against Hades II's fmodstudio.dll when available.
"""
import argparse
import ctypes
import os
import re
import struct
import uuid
from pathlib import Path

BUS_PLAYER_SFX = "{1d7436ca-3442-4e6d-bf43-f6998366410e}"
BUS_PLAYER_EMOTES = "{4867c4c3-dc13-465a-ab11-b42c7ad98aa9}"
NS = uuid.UUID("7f3b9a40-4d1c-4c88-9b7a-5a3f1e2c8001")
FSB5_SR_CODE = {8000: 1, 11000: 2, 11025: 3, 16000: 4, 22050: 5, 24000: 6, 32000: 7, 44100: 8, 48000: 9}

# Exact deterministic clip specification:
# (lua_key, wem_group_prefix_lower, max_variations, bus_guid, max_duration_sec)
ALL_CLIP_SPECS = [
    # --- Monk Vocalisations (Emotes) ---
    ("Monk_Hurt", "plyr_localplayer_vocalisations_monk_hurt", 3, BUS_PLAYER_EMOTES, 2.0),
    ("Monk_Exertion_Light", "plyr_localplayer_vocalisations_monk_exertion_light", 3, BUS_PLAYER_EMOTES, 1.5),
    ("Monk_Exertion_Medium", "plyr_localplayer_vocalisations_monk_exertion_medium", 2, BUS_PLAYER_EMOTES, 1.5),
    ("Monk_Exertion_Heavy", "plyr_localplayer_vocalisations_monk_exertion_heavy", 2, BUS_PLAYER_EMOTES, 1.8),
    # --- Monk Dodge / Cast / Shared Player Events ---
    ("Monk_Dodge_Start", "plyr_localplayer_themonk_movement_dodge_start", 1, BUS_PLAYER_SFX, 1.2),
    ("Monk_Dodge_End", "plyr_localplayer_themonk_movement_dodge_end", 2, BUS_PLAYER_SFX, 1.2),
    ("Monk_Cast", "plyr_localplayer_abilities_monk_gravitysnap_start", 1, BUS_PLAYER_SFX, 1.8),
    ("LocalPlayer_Death", "plyr_localplayer_death", 1, BUS_PLAYER_SFX, 3.0),
    ("LocalPlayer_Respawn", "plyr_localplayer_respawn", 1, BUS_PLAYER_SFX, 3.0),
    ("LocalPlayer_Revive", "plyr_localplayer_revive", 1, BUS_PLAYER_SFX, 3.0),
    # --- Shared Impacts ---
    ("Impact_Bludgeoning_Small", "plyr_localplayer_impacts_bludgeoning_small", 2, BUS_PLAYER_SFX, 1.2),
    ("Impact_Bludgeoning_Big", "plyr_localplayer_impacts_bludgeoning_big", 2, BUS_PLAYER_SFX, 1.5),
    ("Impact_Slicing_Small", "plyr_localplayer_impacts_slicing_small", 2, BUS_PLAYER_SFX, 1.2),
    ("Impact_Slicing_Big", "plyr_localplayer_impacts_slicing_big", 2, BUS_PLAYER_SFX, 1.5),
    ("Impact_Piercing_Small", "plyr_localplayer_impacts_piercing_small", 2, BUS_PLAYER_SFX, 1.2),
    ("Impact_Piercing_Big", "plyr_localplayer_impacts_piercing_big", 2, BUS_PLAYER_SFX, 1.5),
    ("Impact_Explosive_Small", "plyr_localplayer_impacts_explosive_small", 2, BUS_PLAYER_SFX, 1.5),
    ("Impact_Explosive_Big", "plyr_localplayer_impacts_explosive_big", 2, BUS_PLAYER_SFX, 2.0),
    # --- Monk Magic Staff ---
    ("MagicStaff_Throw", "plyr_localplayer_weapons_magicstaff_primary_projectile_throw", 2, BUS_PLAYER_SFX, 1.5),
    ("MagicStaff_Explode", "plyr_localplayer_weapons_magicstaff_primary_projectile_explode", 2, BUS_PLAYER_SFX, 1.5),
    ("MagicStaff_Charge_Prepare", "plyr_localplayer_weapons_magicstaff_secondary_chargedattack_prepare", 1, BUS_PLAYER_SFX, 2.0),
    ("MagicStaff_Charge_Release_Small", "plyr_localplayer_weapons_magicstaff_secondary_chargedattack_release_small", 1, BUS_PLAYER_SFX, 1.8),
    ("MagicStaff_Charge_Release_Medium", "plyr_localplayer_weapons_magicstaff_secondary_chargedattack_release_medium", 1, BUS_PLAYER_SFX, 1.8),
    ("MagicStaff_Charge_Release_Large", "plyr_localplayer_weapons_magicstaff_secondary_chargedattack_release_large", 1, BUS_PLAYER_SFX, 2.0),
    ("MagicStaff_Special_Explode", "plyr_localplayer_weapons_magicstaff_secondary_upgraded_projectile_explode", 2, BUS_PLAYER_SFX, 2.0),
    # --- Monk Mace ---
    ("Mace_Primary_Swing", "plyr_localplayer_weapons_mace_primary_swing", 2, BUS_PLAYER_SFX, 1.5),
    ("Mace_Primary_Slam", "plyr_localplayer_weapons_mace_primary_slam", 1, BUS_PLAYER_SFX, 1.8),
    ("Mace_Secondary_Summon", "plyr_localplayer_weapons_mace_secondary_summon", 1, BUS_PLAYER_SFX, 1.8),
    ("Mace_Secondary_Lightning", "plyr_localplayer_weapons_mace_secondary_lightningstrikes", 2, BUS_PLAYER_SFX, 1.8),
    # --- Additional SWORN Classes & Weapons (included when requested by full/future slices) ---
    ("Tome_Primary_Prepare", "plyr_localplayer_weapons_tome_primary_chargedattack_prepare", 1, BUS_PLAYER_SFX, 1.8),
    ("Tome_Primary_Fire", "plyr_localplayer_weapons_tome_primary_chargedattack_fire", 2, BUS_PLAYER_SFX, 1.5),
    ("Tome_Primary_End", "plyr_localplayer_weapons_tome_primary_projectile_end", 2, BUS_PLAYER_SFX, 1.5),
    ("Tome_Secondary_Prepare", "plyr_localplayer_weapons_tome_secondary_projectile_prepare", 1, BUS_PLAYER_SFX, 1.8),
    ("Tome_Secondary_Fire", "plyr_localplayer_weapons_tome_secondary_projectile_fire", 1, BUS_PLAYER_SFX, 1.5),
    ("Tome_Secondary_End", "plyr_localplayer_weapons_tome_secondary_projectile_end", 2, BUS_PLAYER_SFX, 1.8),
    ("Chimes_Primary_Throw", "plyr_localplayer_weapons_chimes_primary_projectile_throw", 2, BUS_PLAYER_SFX, 1.5),
    ("Chimes_Primary_Land", "plyr_localplayer_weapons_chimes_primary_projectile_land", 2, BUS_PLAYER_SFX, 1.5),
    ("Chimes_Primary_Explode", "plyr_localplayer_weapons_chimes_primary_projectile_explode", 2, BUS_PLAYER_SFX, 1.8),
    ("Chimes_Secondary_Throw", "plyr_localplayer_weapons_chimes_secondary_projectile_throw", 1, BUS_PLAYER_SFX, 1.8),
    ("Chimes_Secondary_Explode", "plyr_localplayer_weapons_chimes_secondary_projectile_explode", 2, BUS_PLAYER_SFX, 2.0),
    # --- Monk Spells (Storm Call, Crystal Turret, Black Hole, Arcane Shield) ---
    ("StormCall_Release", "plyr_localplayer_abilities_monk_stormcaller_release", 1, BUS_PLAYER_SFX, 1.5),
    ("StormCall_Strike", "plyr_localplayer_abilities_monk_stormcaller_aoe_lightningstrike", 1, BUS_PLAYER_SFX, 1.5),
    ("StormCall_Thunder", "plyr_localplayer_abilities_monk_stormcaller_aoe_thunder", 1, BUS_PLAYER_SFX, 2.0),
    ("StormCall_End", "plyr_localplayer_abilities_monk_stormcaller_aoe_end", 1, BUS_PLAYER_SFX, 1.5),
    ("CrystalTurret_Start", "plyr_localplayer_abilities_monk_summoner_start", 1, BUS_PLAYER_SFX, 1.5),
    ("CrystalTurret_Pulse", "plyr_localplayer_abilities_monk_summoner_lp", 1, BUS_PLAYER_SFX, 1.2),
    ("CrystalTurret_End", "plyr_localplayer_abilities_monk_summoner_end", 1, BUS_PLAYER_SFX, 1.5),
    ("BlackHole_Start", "plyr_localplayer_abilities_monk_gravitysnap_start", 1, BUS_PLAYER_SFX, 1.5),
    ("BlackHole_Explode", "plyr_localplayer_abilities_monk_gravitysnap_explode", 3, BUS_PLAYER_SFX, 1.8),
    ("ArcaneShield_Start", "plyr_localplayer_abilities_monk_cleric_start", 1, BUS_PLAYER_SFX, 1.8),
    ("ArcaneShield_End", "plyr_localplayer_abilities_monk_cleric_shield_end", 1, BUS_PLAYER_SFX, 1.8),
]

MONK_MACE_STAFF_GROUPS = [
    "Monk_Hurt", "Monk_Exertion_Light", "Monk_Exertion_Medium", "Monk_Exertion_Heavy",
    "Monk_Dodge_Start", "Monk_Dodge_End", "Monk_Cast",
    "LocalPlayer_Death", "LocalPlayer_Respawn", "LocalPlayer_Revive",
    "Impact_Bludgeoning_Small", "Impact_Bludgeoning_Big",
    "Impact_Slicing_Small", "Impact_Slicing_Big",
    "Impact_Piercing_Small", "Impact_Piercing_Big",
    "Impact_Explosive_Small", "Impact_Explosive_Big",
    "MagicStaff_Throw", "MagicStaff_Explode", "MagicStaff_Charge_Prepare",
    "MagicStaff_Charge_Release_Small", "MagicStaff_Charge_Release_Medium",
    "MagicStaff_Charge_Release_Large", "MagicStaff_Special_Explode",
    "Mace_Primary_Swing", "Mace_Primary_Slam",
    "Mace_Secondary_Summon", "Mace_Secondary_Lightning",
    "StormCall_Release", "StormCall_Strike", "StormCall_Thunder", "StormCall_End",
    "CrystalTurret_Start", "CrystalTurret_Pulse", "CrystalTurret_End",
    "BlackHole_Start", "BlackHole_Explode",
    "ArcaneShield_Start", "ArcaneShield_End",
]


def load_sworn_wems(sworn_audio_dir: Path):
    def read_bnk(bnkp: Path):
        data = bnkp.read_bytes()
        pos, didx, data_off = 0, [], None
        while pos + 8 <= len(data):
            tag = data[pos : pos + 4]
            sz = struct.unpack_from("<I", data, pos + 4)[0]
            if tag == b"DIDX":
                didx = [struct.unpack_from("<III", data, pos + 8 + i) for i in range(0, sz, 12)]
            elif tag == b"DATA":
                data_off = pos + 8
            pos += 8 + sz
        return {str(wid): data[data_off + off : data_off + off + ln] for wid, off, ln in didx}

    groups = {}
    for base in ["sbk_Shared_Weapons", "sbk_Shared_SFX", "sbk_Shared_Abilities", "sbk_Shared_Foley"]:
        bnk_path = sworn_audio_dir / f"{base}.bnk"
        txt_path = sworn_audio_dir / f"{base}.txt"
        if not bnk_path.exists() or not txt_path.exists():
            raise FileNotFoundError(f"Missing SWORN Wwise soundbank: {bnk_path}")
        blobs = read_bnk(bnk_path)
        section = None
        seen_ids = set()
        with txt_path.open("r", encoding="utf-8", errors="replace") as f:
            for line in f:
                s = line.rstrip("\r\n")
                if not s:
                    continue
                if s.startswith("In Memory Audio\t"):
                    section = "Wem"
                    continue
                elif not s.startswith("\t"):
                    section = None
                    continue
                if section == "Wem":
                    parts = s.split("\t")
                    if len(parts) >= 3 and parts[1] in blobs:
                        wid, wname = parts[1], parts[2]
                        if wid in seen_ids:
                            continue
                        seen_ids.add(wid)
                        norm = re.sub(r"(_\d+|-\d+)$", "", wname).lower()
                        groups.setdefault(norm, [])
                        if not any(x[0] == wid for x in groups[norm]):
                            groups[norm].append((wid, wname, blobs[wid]))
    return groups


def wem_to_mono_pcm16(wem_bytes: bytes, target_sr: int = 24000, max_sec: float = 2.0):
    p = 12
    ch = sr = bps = 0
    pcm = None
    while p + 8 <= len(wem_bytes):
        ct = wem_bytes[p : p + 4]
        csz = struct.unpack_from("<I", wem_bytes, p + 4)[0]
        if ct == b"fmt ":
            _tag_id, ch, sr, _, _, bps = struct.unpack_from("<HHIIHH", wem_bytes, p + 8)
            if bps != 16:
                raise ValueError(f"Unsupported bps={bps}")
        elif ct == b"data":
            pcm = wem_bytes[p + 8 : p + 8 + csz]
        p += 8 + csz + (csz & 1)
    if pcm is None or sr == 0:
        raise ValueError("Missing fmt or data in WEM")

    n_samples = len(pcm) // (2 * ch)
    samples = struct.unpack(f"<{n_samples * ch}h", pcm[: n_samples * 2 * ch])
    if ch == 1:
        mono = list(samples)
    else:
        mono = [int((samples[i * ch] + samples[i * ch + 1]) * 0.5) for i in range(n_samples)]

    if sr == 48000 and target_sr == 24000:
        mono = [int((mono[i] + mono[i + 1]) * 0.5) for i in range(0, len(mono) - 1, 2)]
        sr = 24000
    elif sr != target_sr:
        new_len = max(1, int(round(len(mono) * target_sr / sr)))
        out = []
        ratio = (len(mono) - 1) / max(1, new_len - 1)
        for i in range(new_len):
            pos = i * ratio
            lo = int(pos)
            hi = min(lo + 1, len(mono) - 1)
            frac = pos - lo
            out.append(int(mono[lo] * (1.0 - frac) + mono[hi] * frac))
        mono = out
        sr = target_sr

    max_frames = int(round(max_sec * sr))
    if len(mono) > max_frames:
        mono = mono[:max_frames]
        fade = min(int(0.015 * sr), len(mono))
        for k in range(fade):
            mono[len(mono) - fade + k] = int(mono[len(mono) - fade + k] * (fade - 1 - k) / max(1, fade))

    num_frames = len(mono)
    raw_pcm = struct.pack(f"<{num_frames}h", *[max(-32768, min(32767, v)) for v in mono])
    return raw_pcm, num_frames, sr


def _chunk(tag4: bytes, payload: bytes) -> bytes:
    pad = b"\x00" if (len(payload) & 1) else b""
    return tag4 + struct.pack("<I", len(payload)) + payload + pad


def _list_chunk(list4: bytes, inner_bytes: bytes) -> bytes:
    return _chunk(b"LIST", list4 + inner_bytes)


def _parse_chunks(buf: bytes, start: int, end: int):
    res, pos = [], start
    while pos + 8 <= end:
        tag = buf[pos : pos + 4]
        sz = struct.unpack_from("<I", buf, pos + 4)[0]
        ltype = buf[pos + 8 : pos + 12] if tag == b"LIST" else b""
        res.append((tag, ltype, pos, sz))
        pos += 8 + sz + (sz & 1)
    return res


def extract_templates(template_bank: Path):
    buf = template_bank.read_bytes()
    proj = [c for c in _parse_chunks(buf, 12, len(buf)) if c[0] == b"LIST" and c[1] == b"PROJ"][0]
    tables = {lt: (p, s) for t, lt, p, s in _parse_chunks(buf, proj[2] + 12, proj[2] + 8 + proj[3]) if t == b"LIST"}

    def item_parts(lt, idx):
        p, s = tables[lt]
        subs = [x for x in _parse_chunks(buf, p + 12, p + 8 + s) if x[0] != b"LCNT"]
        t, _lt2, ip, isz = subs[idx]
        if t != b"LIST":
            return bytearray(buf[ip + 8 : ip + 8 + isz])
        return {st: bytearray(buf[sp + 8 : sp + 8 + ss]) for st, _slt, sp, ss in _parse_chunks(buf, ip + 12, ip + 8 + isz)}

    return {
        "IBSS": item_parts(b"IBSS", 1),
        "GBSS": item_parts(b"GBSS", 5),
        "MBSS": item_parts(b"MBSS", 3),
        "EVTS": item_parts(b"EVTS", 1),
        "TLNS": item_parts(b"TLNS", 0),
        "WAIS": item_parts(b"WAIS", 14),
        "WAVS": item_parts(b"WAVS", 0),
    }


def make_guid_le(name: str) -> bytes:
    return uuid.uuid5(NS, "sworn.audio." + name).bytes_le


def fmt_guid(bytes_le: bytes) -> str:
    return "{" + str(uuid.UUID(bytes_le=bytes_le)) + "}"


def build_audio_bank(
    sworn_dir: Path,
    hades2_content_dir: Path,
    out_bank: Path,
    out_guids: Path,
    out_lua: Path | None = None,
    allowed_groups: list[str] | None = None,
    verify_fmod: bool = True,
):
    sworn_audio_dir = sworn_dir / "SWORN_Data" / "StreamingAssets" / "Audio" / "GeneratedSoundBanks" / "Windows"
    template_bank = hades2_content_dir / "Audio" / "Desktop" / "FrogFamiliar.bank"
    if not template_bank.exists():
        raise FileNotFoundError(f"Hades II FMOD template bank not found: {template_bank}")

    specs = ALL_CLIP_SPECS
    if allowed_groups is not None:
        allow_set = set(allowed_groups)
        specs = [s for s in ALL_CLIP_SPECS if s[0] in allow_set]
        if not specs:
            raise ValueError("No matching clip specs for allowed_groups")

    out_bank.parent.mkdir(parents=True, exist_ok=True)
    out_guids.parent.mkdir(parents=True, exist_ok=True)
    groups = load_sworn_wems(sworn_audio_dir)
    tpl = extract_templates(template_bank)

    events = []
    lua_pools = {}
    lua_primary = {}
    guids_lines = []

    bank_guid = make_guid_le("bank:/SwornWeaponsAudio")
    guids_lines.append(f"{fmt_guid(bank_guid)} bank:/SwornWeaponsAudio")
    guids_lines.append(f"{BUS_PLAYER_SFX} bus:/Game/In World/Player SFX")
    guids_lines.append(f"{BUS_PLAYER_EMOTES} bus:/EMOTES/PlayerEmotes")

    for lua_key, norm_key, max_vars, bus_guid_str, max_sec in specs:
        matches = groups.get(norm_key)
        if not matches:
            raise RuntimeError(f"Missing SWORN wem group: {norm_key} (for {lua_key})")
        chosen = matches[:max_vars]
        pool_guids = []
        for idx, (_wid, _wname, wblob) in enumerate(chosen, 1):
            raw_pcm, num_frames, sr = wem_to_mono_pcm16(wblob, target_sr=24000, max_sec=max_sec)
            dur_ms = max(20, int(round(num_frames * 1000.0 / sr)))
            ev_name = f"event:/Sworn/{lua_key}_{idx}"
            ev_guid = make_guid_le(ev_name)
            ev_str = fmt_guid(ev_guid)
            pool_guids.append(ev_str)
            guids_lines.append(f"{ev_str} {ev_name}")

            parent_bus_guid = uuid.UUID(
                BUS_PLAYER_EMOTES if bus_guid_str == BUS_PLAYER_EMOTES else BUS_PLAYER_SFX
            ).bytes_le
            events.append({
                "key": ev_name,
                "g_ev": ev_guid,
                "g_ib": make_guid_le(ev_name + ".ib"),
                "g_gb": make_guid_le(ev_name + ".gb"),
                "g_mb": make_guid_le(ev_name + ".mb"),
                "g_tl": make_guid_le(ev_name + ".tl"),
                "g_wa": make_guid_le(ev_name + ".wa"),
                "g_wv": make_guid_le(ev_name + ".wv"),
                "parent_bus": parent_bus_guid,
                "raw_pcm": raw_pcm,
                "num_frames": num_frames,
                "sr": sr,
                "dur_ms": dur_ms,
            })
        lua_primary[lua_key] = pool_guids[0]
        lua_pools[pool_guids[0]] = pool_guids

    shdrs, sdata_parts = [], []
    cur_off = 0
    sr_code = FSB5_SR_CODE[24000]
    for sample_idx, ev in enumerate(events):
        ev["sample_idx"] = sample_idx
        sh = (sr_code << 1) | ((cur_off >> 4) << 7) | (ev["num_frames"] << 34)
        shdrs.append(struct.pack("<Q", sh))
        pcm = ev["raw_pcm"]
        pad_len = (-len(pcm)) % 32
        sdata_parts.append(pcm + b"\x00" * pad_len)
        cur_off += len(pcm) + pad_len

    shdrs_bytes = b"".join(shdrs)
    sdata_bytes = b"".join(sdata_parts)
    fsb_hdr = struct.pack(
        "<4sIIIIIIQQ16s",
        b"FSB5", 1, len(events), len(shdrs_bytes), 0, len(sdata_bytes), 2, 1, 0,
        make_guid_le("fsb5.sworn_weapons"),
    )
    fsb_bytes = fsb_hdr + shdrs_bytes + sdata_bytes

    ibss_items, gbss_items, mbss_items = [], [], []
    evts_items, tlns_items, wais_items, wavs_items = [], [], [], []
    clean_bus_44 = bytes(tpl["GBSS"][b"BUS "])
    empty_prps = _list_chunk(b"PRPS", b"")
    empty_trns = _list_chunk(b"TRNS", b"")

    for ev in events:
        ibsb = bytearray(tpl["IBSS"][b"IBSB"])
        ibsb[0:16] = ev["g_ib"]
        ibsb[18:34] = ev["parent_bus"]
        ibss_items.append((ev["g_ib"], _list_chunk(b"IBUS", _chunk(b"IBSB", bytes(ibsb)) + _chunk(b"BUS ", bytes(tpl["IBSS"][b"BUS "])) + empty_prps)))

        gbsb = bytearray(tpl["GBSS"][b"GBSB"])
        gbsb[0:16] = ev["g_gb"]
        gbsb[18:34] = ev["g_mb"]
        gbss_items.append((ev["g_gb"], _list_chunk(b"GBUS", _chunk(b"GBSB", bytes(gbsb)) + _chunk(b"BUS ", clean_bus_44) + empty_prps)))

        mbsb = bytearray(tpl["MBSS"][b"MBSB"])
        mbsb[0:16] = ev["g_mb"]
        mbss_items.append((ev["g_mb"], _list_chunk(b"MBUS", _chunk(b"MBSB", bytes(mbsb)) + _chunk(b"BUS ", clean_bus_44) + empty_prps)))

        evtb = bytearray(tpl["EVTS"][b"EVTB"])
        evtb[0:16] = ev["g_ev"]
        evtb[32:48] = ev["g_tl"]
        evtb[48:64] = ev["g_ib"]
        evtb[64:80] = ev["g_mb"]
        evtb[119:135] = ev["g_gb"]
        evts_items.append((ev["g_ev"], _list_chunk(b"EVNT", _chunk(b"EVTB", bytes(evtb)) + empty_prps)))

        tlnb = bytearray(tpl["TLNS"][b"TLNB"])
        tlnb[0:16] = ev["g_tl"]
        tlnb[22:38] = ev["g_wa"]
        struct.pack_into("<I", tlnb, 42, ev["dur_ms"])
        tlns_items.append((ev["g_tl"], _list_chunk(b"TMLN", _chunk(b"TLNB", bytes(tlnb)) + empty_trns + _chunk(b"CTRO", b"\x01\x00"))))

        waib = bytearray(tpl["WAIS"][b"WAIB"])
        waib[0:16] = ev["g_wa"]
        waib[16:32] = ev["g_wv"]
        inst = bytearray(tpl["WAIS"][b"INST"])
        inst[0:16] = ev["g_tl"]
        inst[86:102] = ev["g_gb"]
        wais_items.append((ev["g_wa"], _list_chunk(b"WAIT", _chunk(b"WAIB", bytes(waib)) + _chunk(b"INST", bytes(inst)) + empty_prps)))

        wav_payload = ev["g_wv"] + struct.pack("<IHII", 12, 0, ev["sample_idx"], 0)
        wavs_items.append((ev["g_wv"], _chunk(b"WAV ", wav_payload)))

    def build_table(lt4, items):
        items_sorted = sorted(items, key=lambda x: x[0])
        lcnt = _chunk(b"LCNT", struct.pack("<I", len(items_sorted)))
        return _list_chunk(lt4, lcnt + b"".join(x[1] for x in items_sorted))

    bnki_payload = bank_guid + (b"\x00" * 8) + struct.pack("<II", len(events), 7)

    def build_proj(fsb_abs_off):
        sndh_payload = struct.pack("<HHII", 3, 8, fsb_abs_off, len(fsb_bytes))
        inner = b"".join([
            _chunk(b"BNKI", bnki_payload),
            build_table(b"IBSS", ibss_items),
            build_table(b"GBSS", gbss_items),
            _list_chunk(b"RBSS", b""),
            _list_chunk(b"PRTS", b""),
            build_table(b"MBSS", mbss_items),
            _list_chunk(b"BEFX", b""),
            _list_chunk(b"PEFX", b""),
            _list_chunk(b"SEFX", b""),
            _list_chunk(b"SCFX", b""),
            _list_chunk(b"VCAS", b""),
            build_table(b"EVTS", evts_items),
            build_table(b"TLNS", tlns_items),
            _list_chunk(b"PMLS", b""),
            _list_chunk(b"PRMS", b""),
            _list_chunk(b"CTRS", b""),
            _list_chunk(b"CRVS", b""),
            _list_chunk(b"MPGS", b""),
            _list_chunk(b"MUIS", b""),
            _list_chunk(b"SPIS", b""),
            _list_chunk(b"PRIS", b""),
            _list_chunk(b"EVIS", b""),
            build_table(b"WAIS", wais_items),
            _list_chunk(b"EFIS", b""),
            _list_chunk(b"CMDS", b""),
            _list_chunk(b"SLNS", b""),
            _list_chunk(b"LWVS", b""),
            build_table(b"WAVS", wavs_items),
            _list_chunk(b"SNAS", b""),
            _list_chunk(b"MODS", b""),
            _chunk(b"SNDH", sndh_payload),
            _chunk(b"STDT", b""),
            _chunk(b"STBL", b""),
            _chunk(b"HASH", b""),
            _chunk(b"DEL ", b""),
            _chunk(b"MUTE", b""),
            _chunk(b"REFI", b""),
            _chunk(b"PLAT", b""),
        ])
        return _list_chunk(b"PROJ", inner)

    fmt_c = _chunk(b"FMT ", struct.pack("<II", 0x8E, 0x8C))
    dummy_proj = build_proj(0)
    snd_data_start = 12 + len(fmt_c) + len(dummy_proj) + 8
    pad_to_32 = (-snd_data_start) % 32
    fsb_abs_off = snd_data_start + pad_to_32
    real_proj = build_proj(fsb_abs_off)
    assert len(real_proj) == len(dummy_proj)
    snd_c = _chunk(b"SND ", (b"\x00" * pad_to_32) + fsb_bytes)

    riff_body = b"FEV " + fmt_c + real_proj + snd_c
    bank_bytes = b"RIFF" + struct.pack("<I", len(riff_body)) + riff_body
    out_bank.write_bytes(bank_bytes)
    out_guids.write_text("\n".join(guids_lines) + "\n", encoding="utf-8")

    if out_lua is not None:
        out_lua.parent.mkdir(parents=True, exist_ok=True)
        lua_lines = [
            "---@meta _",
            "---@diagnostic disable: lowercase-global",
            "",
            "-- Deterministic SWORN FMOD event GUIDs (rebuilt locally by SwornAssetBuilder.exe)",
            "",
            "game.SwornAudio = {",
        ]
        for k in [x[0] for x in specs]:
            lua_lines.append(f'\t{k} = "{lua_primary[k]}",')
        lua_lines.append("}")
        lua_lines.append("")
        lua_lines.append("game.SwornAudioPools = {")
        for k in [x[0] for x in specs]:
            primary = lua_primary[k]
            pool = lua_pools[primary]
            joined = ", ".join(f'"{g}"' for g in pool)
            lua_lines.append(f'\t["{primary}"] = {{ {joined} }},')
        lua_lines.append("}")
        lua_lines.append("")
        out_lua.write_text("\n".join(lua_lines), encoding="utf-8")

    verified = 0
    if verify_fmod:
        fmod_candidates = [
            hades2_content_dir.parent / "Ship" / "fmodstudio.dll",
            hades2_content_dir / "Ship" / "fmodstudio.dll",
            hades2_content_dir.parent / "Release" / "fmodstudio.dll",
        ]
        fmod_dll = next((p for p in fmod_candidates if p.exists()), None)
        if fmod_dll is not None:
            ship_dir = str(fmod_dll.parent)
            dll_dir_handle = os.add_dll_directory(ship_dir)
            try:
                dll = ctypes.CDLL(str(fmod_dll))
                fmod_core = ctypes.CDLL(str(fmod_dll.parent / "fmod.dll"))
                sys_ptr = ctypes.c_void_p()
                assert dll.FMOD_Studio_System_Create(ctypes.byref(sys_ptr), 0x00020200) == 0
                core_ptr = ctypes.c_void_p()
                assert dll.FMOD_Studio_System_GetCoreSystem(sys_ptr, ctypes.byref(core_ptr)) == 0
                assert fmod_core.FMOD_System_SetOutput(core_ptr, 4) == 0  # NOSOUND
                assert dll.FMOD_Studio_System_Initialize(sys_ptr, 256, 0, 0, None) == 0
                bank_ptr = ctypes.c_void_p()
                assert dll.FMOD_Studio_System_LoadBankFile(sys_ptr, str(out_bank).encode("utf-8"), 0, ctypes.byref(bank_ptr)) == 0
                assert dll.FMOD_Studio_Bank_LoadSampleData(bank_ptr) == 0
                for ev in events:
                    gstr = fmt_guid(ev["g_ev"]).encode("ascii")
                    desc = ctypes.c_void_p()
                    assert dll.FMOD_Studio_System_GetEvent(sys_ptr, gstr, ctypes.byref(desc)) == 0, f"GetEvent failed: {ev['key']}"
                    inst = ctypes.c_void_p()
                    assert dll.FMOD_Studio_EventDescription_CreateInstance(desc, ctypes.byref(inst)) == 0
                    assert dll.FMOD_Studio_EventInstance_Start(inst) == 0
                    assert dll.FMOD_Studio_EventInstance_Release(inst) == 0
                    verified += 1
                dll.FMOD_Studio_System_Update(sys_ptr)
                dll.FMOD_Studio_System_Release(sys_ptr)
            finally:
                dll_dir_handle.close()

    return {
        "bank_bytes": len(bank_bytes),
        "event_count": len(events),
        "group_count": len(specs),
        "fmod_verified": verified,
    }


def main(argv=None):
    ap = argparse.ArgumentParser(description="Build SwornWeaponsAudio.bank deterministically from local SWORN and Hades II files.")
    ap.add_argument("--sworn-dir", required=True, help="Path to SWORN install directory.")
    ap.add_argument("--hades2-content", required=True, help="Path to Hades II\\Content directory.")
    ap.add_argument("--out-bank", required=True, help="Output path for SwornWeaponsAudio.bank.")
    ap.add_argument("--out-guids", required=True, help="Output path for GUIDs.txt.")
    ap.add_argument("--out-lua", default="", help="Optional output path for SwornAudioIds.lua.")
    ap.add_argument("--groups", nargs="*", default=None, help="Optional subset of clip group names (default: all).")
    ap.add_argument("--skip-fmod-verify", action="store_true", help="Skip live fmodstudio.dll verification.")
    args = ap.parse_args(argv)
    res = build_audio_bank(
        sworn_dir=Path(args.sworn_dir),
        hades2_content_dir=Path(args.hades2_content),
        out_bank=Path(args.out_bank),
        out_guids=Path(args.out_guids),
        out_lua=Path(args.out_lua) if args.out_lua else None,
        allowed_groups=args.groups if args.groups else None,
        verify_fmod=not args.skip_fmod_verify,
    )
    print(f"Built {args.out_bank} ({res['bank_bytes'] / (1024*1024):.2f} MB, {res['event_count']} events across {res['group_count']} groups, fmod_verified={res['fmod_verified']})")


if __name__ == "__main__":
    main()
