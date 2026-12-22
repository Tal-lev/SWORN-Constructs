# SWORN Constructs

Brings the **Monk** (**Magic Staff** & **Mace**), 20 unique Daedalus Hammers, and **Route Avalon — Biome 1 (Wirral Forest)** from *SWORN* into *Hades II*.

> **Requirement:** You must own and have **SWORN** installed locally on Steam. This mod distributes **zero** SWORN assets; all 3D models, animations, VFX, icons, and audio are generated locally on your PC from your own copy of SWORN using the included standalone `SwornAssetBuilder.exe` (no Python or external tools required).

## Features (v0.1.0 Vertical Slice)

- **Playable SWORN Monk** with custom 3D model, animations, and two weapon aspects:
  - **Magic Staff** (arcane cube attack + 10-stage linear-charging ground shockwave Omega Special + exact-size circular aim guide)
  - **Mace** (cleaving 3-hit melee combo + sequential lightning strike Special)
- **20 Daedalus Hammers** (10 Magic Staff + 10 Mace) with full Olympian God boon VFX & scaling support.
- **Route Avalon — Biome 1 (`Wirral Forest`):**
  - Crossroads Cauldron incantations to unlock the Carmarthen Descending Gate, Knightsworn Armaments Pedestal, Treasure Goblins, and Crystal Cocoons.
  - Full Wirral Forest roster (regular enemies, major variants, Treant Scourge & Questing Beast minibosses, Sir Gawain & Lady Kay bosses).
- **Safe Pre-Flight Asset Guard:** If you launch Hades II before running `SwornAssetBuilder.exe`, the mod cleanly pauses itself and shows an in-game reminder so vanilla Hades II runs without crashing.

## Installation (r2modman)

1. Install [r2modman](https://thunderstore.io/c/hades-ii/p/ebkr/r2modman/) and select **Hades II**.
2. Install **SWORNConstructs** (via the `Online` tab or `Settings -> Import local mod`). All Lua dependencies install automatically.
3. **Run the asset builder once (no Python required):**
   - In r2modman, click **Settings → Browse profile folder**.
   - Open `ReturnOfModding\plugins\JarlUlsfark-SWORNConstructs\builder\`.
   - Double-click **`SwornAssetBuilder.exe`** and wait ~30 seconds for `BUILD COMPLETE`.
   - *(If SWORN is in a non-default library folder and not auto-detected, edit `SwornInstallPath` in `ReturnOfModding\config\JarlUlsfark-SWORNConstructs.cfg` or paste the path when prompted.)*
4. Click **Start Modded** in r2modman.

## Troubleshooting

- Check `ReturnOfModding\plugins_data\JarlUlsfark-SWORNConstructs\sworn_builder.log` for full build diagnostics.
- Check `%USERPROFILE%\Saved Games\Hades II\Hades II.log` for runtime logs.
- All builder source code is publicly auditable in `builder_src/` on GitHub.
