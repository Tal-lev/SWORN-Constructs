# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- **Monk — Chimes Weapon & 10 Daedalus Hammers:** Ported the Monk Chimes aspect with its 3D model, animations, weapon icons, SWORN audio & VFX, 3-hit resonant note Attack combo (1/2/3 notes with overlapping detonation spread), dual-arc intersecting Special blast, and all 10 Chimes Daedalus Hammers.
- **Monk — 4 SWORN Spells, 12 Spell Hammers, 2nd Hub Pedestal & Spell Menu:** Ported **Storm Call**, **Crystal Turret**, **Black Hole**, and **Arcane Shield** replacing Cast (50 Magick each), complete with an animated Motif Book 2nd Hub pedestal beside the SWORN weapon pedestal, an aspect-style Spell selection menu (with vanilla & Zagreus' Journey Victory/Fear stat banner and Escape-to-exit), unpurgeable Spell boon integration, and all 12 Spell Daedalus Hammers.
- **9 Olympian SWORN Spell Cast Boons & God-Colored Spell VFX:** Disabled all 23 vanilla binding-circle Cast & Cast-synergy boons when playing Monk and added 9 tailored `Slot = "Ranged"` Olympian Cast Boons (*Flutter Spell*, *Nova Spell*, *Vicious Spell*, *Ice Spell*, *Volcanic Spell*, *Sworn Spell*, *Flame Spell*, *Wave Spell*, *Heaven Spell*) with `Special + (Special - Attack)` scaling, Apollo 40% area scaling, Duo/Legendary prerequisites, and full 9-god Spell VFX recoloring across all 4 Monk Spells.
- **MelSkin Integration & Monk Outfits:** Added `zerp-MelSkin` soft dependency registering Monk and all 4 weapons, plus animated SWORN **Paladin** and **Tempest** outfits and color-matched **Arachne Dress** costumes with Monk-specific Arachne boons.
- **Asset Builder Speedups & Zagreus' Journey-Style Pre-Menu Setup:** Added 16-stage loading-bar installation (`FirstTimeSetup.lua` + `--stage` CLI mode) with runtime Hell2Modding registration (`rom.data.add_granny_file` for `.gpk`/`.sdb`, `rom.data.add_package_file` for `.pkg`/`.pkg_manifest`, `rom.data.register_plugin_file` for `.map_text`/`.thing_bin`, and `rom.data.register_sjson_file` for `Hell2Modding-SJSON` files, activating seamlessly in the same session when whitelisted for `os.execute()`, with automatic non-crashing standalone fallback when not whitelisted); pre-shipped all 42 Wirral map layout files (`21` `.map_text` + `21` `.thing_bin`, zero SWORN assets) directly in `data/Content/Maps/` so end-user machines only render terrain tiles; added automatic Windows DXGI fastest-GPU selection for BC7 `.pkg` compression, parallel multi-core Wirral map rendering, incremental SHA-256 recipe caching (mod updates skip unchanged assets and finish in seconds), native Windows folder picker if SWORN isn't auto-detected, an ImGui `SWORN Constructs` asset status panel, and `.gpk`/`.sdb` `GR2\_Optimized` fallback checks in the pre-flight guard.

### Changed
- **SWORN Weapon Select Screen:** Reordered aspects to `Mace -> Magic Staff -> Tome -> Chimes`, shortened bottom-left banner text to prevent clipping, aligned upright Weapon Kit poses for Mace/Magic Staff/Tome, and tuned Magic Staff preview framing in the aspect select menu.

### Fixed
- **Permanent Attack/Special Lockouts:** Overhauled Monk weapon control/cooldown handling against base Hades II & Hades I patterns to eliminate permanent Attack/Special lockouts across all 4 weapons (including dash-attack/special chains).
- **Weapon Aspect Switching & Grips:** Isolated Tome aspect overrides so switching from Tome to Mace or Magic Staff restores exact Attack/Special behaviors; fixed Chimes upright orientation, Mace/Magic Staff/Tome palm grip alignment, and back-foot idle tilt on Chimes & Mace.
- **Crystal Turret Shards:** Fixed Crystal Turret shards dissipating prematurely before hitting targets while preserving straight-line flight.
- **GitHub Release Workflow:** Updated `release.yaml` to Node.js 24-compatible `actions/setup-python@v6` and `actions/download-artifact@v8`.

## [0.1.2] - 2026-12-24

### Added
- **Monk — Tome Weapon & 10 Daedalus Hammers:** Ported the Monk Tome aspect with its 3D model, animations, SWORN attack/special VFX, icons, zero-mana chargeable Attack, manual-aim `CastAnywhere`-style Special, and all 10 Tome Daedalus Hammers (including `BookMark` perfect-attack timing, `Ancient Enchantment` attack buff, `Scholarly Focus` range boost, and `Lengthy Text` + `Extended Volume` 4/5-projectile scaling with `Reading Backwards`).
- **Complete Native SWORN Wirral Forest Map Suite (21 Arenas):** Replaced all remaining Erebus template rooms with native SWORN arenas built locally by `SwornAssetBuilder.exe`—all 13 combat arenas (`R_Combat_01`–`R_Combat_13`), `R_MiniBoss_01` (*Questing Beast Arena*), `R_MiniBoss_02` (*Bane Of Crows Arena*), `R_Shop_01` (*Mini Boss Shop*), `R_PreBoss_01` (*Boss Shop*), `R_Boss_02` (*Lady Kay Arena Final*), and `R_PostBoss_01` (*Wirral Rest* with Healing Fountain, Keepsake Rack, Altar of Exchange Purge Station, Campfire, Tent, Chest & Practice Dummy).
- **Monk Dash-Compatible Sprint Boons:** Replaced Olympian Sprint boons when playing Monk so they trigger cleanly off Monk's double dash.
- **Vow of Rivals Boss Routing:** `R_Boss_01` (Sir Gawain) is now always the Wirral boss unless Vow of Rivals is active, which routes the boss encounter to `R_Boss_02` (Lady Kay), followed by clean post-boss progression after `R_PostBoss_01`.
- **Interactive Practice Dummy & Sandy Arena Ring:** Added the sandy Practice Dummy ring and hittable Practice Dummy at their SWORN positions in `R_Shop_01`, `R_PreBoss_01`, and `R_PostBoss_01`.

### Changed
- **Unified Per-Biome Wirral Package (`Tilesets\Wirral\`):** Consolidated all 21 separate per-map Wirral `.pkg`/`.pkg_manifest` archives (42 files) into a single vanilla-style biome package (`JarlUlsfark-SWORNConstructs_BiomeWirralForest.pkg`) with map props, animated water, and terrain organized under `Tilesets\Wirral\`, registered via a single `MapGroups.sjson` wildcard (`R_*`) matching base Hades II. Biome map props and water are now rendered once instead of 21 times during local builds, significantly reducing build time and package clutter.

### Fixed
- **SWORN Map Architecture & Traps:** Added continuous mossy stone exit-door walls across all 13 `R_Combat` maps; overhauled `R_Combat_12` (*Plus*) with its corner Knight Shrine & arches, Arrow Trap backing walls & glowing grails, center grass-and-chalice planter, and continuous water-edge walls; fixed animated opening SWORN exit doors, Arrow Trap solid damage and obstacle/unit impact without penetration, and Fire Barrel burst-only explosions (no lingering AoE).
- **`R_PostBoss_01` (*Wirral Rest*) Polish:** Added the bottom broken stone wall, roots/briars, basalt rocks, and tall grass; enlarged the glowing Healing Fountain with trillium flowers and moonlight beam; replaced the static firepit and torch with a 12-frame animated roaring Campfire and 8-frame animated Wall Torch; darkened terrain lighting to match SWORN's twilight atmosphere; and framed the exit area with carved stone Exit Doors, fortress walls, and spiked Cornwall Exit Mantlets.
- **`R_Shop_01` & `R_PreBoss_01` Shop Polish:** Raised shop items directly onto pedestals (`Z = 152`, `IgnoreGravity`, without Charon); flattened water-edge basalt stones; darkened overly bright shop terrain to moody gothic slate; added crenellated SWORN Exit Towers, carved stone Exit Doors, and connecting walls; and added octagonal corner pillars at railing intersections topped with 10-frame animated roaring Braziers and 8-frame animated Wall Torches.
- **Monk Weapons & Hammers:** Fixed Mace attack lockups, allowed Mace Special while dashing, fixed `Morningstar` and `Lightning Rod` (snaps lightning onto enemies within 300), and tuned Tome Attack cooldown to match SWORN.
- **Wirral Enemies:** Made Snake melee-only, fixed Axe Thrower / Major Axe Thrower idle animations, reduced Axe Thrower / Major Hammer Mob max attack ranges by 200, set Boar / Major Boar charge knockback to `ImpactVelocity = 500`, and added anti-wall-charge line-of-sight and flank-repositioning AI for Boar, Major Boar, and Snake.

## [0.1.1] - 2026-12-23

### Added
- Native SWORN Wirral Forest arena maps built locally from your copy of SWORN via `SwornAssetBuilder.exe`:
  - **`R_Intro_01`** (*Kingswood - Intro*): SWORN isometric ground terrain, perimeter walls & arches, animated water, tall biome edge props, destructible gold urns, and dual Wirral exit doors.
  - **`R_Boss_01`** (*Kingswood - Gawain Arena Final*): Continuous perimeter fencing, aligned spear spike traps, boss arena terrain/props, and an authentic Hades II-style pre-fight boss entry cadence before Sir Gawain / Lady Kay engage.

### Fixed
- **Scourge Treant & Questing Beast VFX:** Restored all missing SWORN crimson beam, volley, and mortar VFX animations with proper Hades II `DrawAsBeam` stretching and SWORN crimson mortar visuals.
- **Sir Gawain & Lady Kay Boss VFX:** Rebuilt boss attack sprites and blend modes to match SWORN (alpha-blended deep crimson danger telegraphs, dark-ink-backed neon-emerald shockwaves, ground-plane cleave arcs, vertical ground waves, and compact axe waves without white washout over grass).
- **Pre-Flight Asset Guard & Builder:** Updated `SwornAssetBuilder.exe` and `preflight_guard.lua` to build and validate the new native maps and cleanly prompt `0.1.0` upgraders to re-run the builder for `0.1.1`.

## [0.1.0] - 2026-12-22

### Added
- First vertical slice release: **Monk** hero with **Magic Staff** and **Mace** aspects, 20 Daedalus Hammers, and **Route Avalon — Biome 1 (Wirral Forest)** including enemies, minibosses, Sir Gawain & Lady Kay bosses, Special Encounters, and Crossroads Cauldron incantations.
- Standalone zero-dependency Windows builder (`builder/SwornAssetBuilder.exe`) that converts all SWORN 3D models, 2D VFX, icons, and FMOD audio locally from your own copy of SWORN (zero SWORN assets redistributed).
- Non-crashing ReturnOfModding pre-flight asset guard with an in-game setup notice if assets have not been built yet.
