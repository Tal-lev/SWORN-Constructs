# SWORN Constructs

This mod aims to bring aspects from the game SWORN into Hades 2. 

SWORN is a 1-4 player co-op action rogue-like. Explore and reclaim a fallen Camelot from the reign of a corrupted Arthur and his Knights of the Round Table.

https://store.steampowered.com/app/1763250/SWORN/

> **Requirement:** You must own and have **SWORN** installed locally. This mod distributes **zero** SWORN assets; all 3D models, animations, VFX, icons, and audio are generated locally on your PC from your own copy of SWORN using the included standalone `SwornAssetBuilder.exe` (no Python or external tools required).

## Features 

### Playable Character Monk

   - Monk Construct with custom 3D model, animations, and four distinct weapons and four distinct Spell Casts:

#### Mace

- Attack :cleaving 3-hit melee combo
- Special: sequential lightning strikes.
     <div style="display: flex; justify-content: space-between; margin-bottom: 8px;">
        <img src="https://media.githubusercontent.com/media/Tal-lev/SWORN-Constructs/refs/heads/main/images/MonkMace.PNG" alt="MonkMace" width="60%">
     </div>
#### Magic Staff
- Attack: arcane cube attack 
- Special: A chargeable ground shockwave.
      <div style="display: flex; justify-content: space-between; margin-bottom: 8px;">
        <img src="https://media.githubusercontent.com/media/Tal-lev/SWORN-Constructs/refs/heads/main/images/MonkMagicStaff.PNG" alt="MonkMagicStaff" width="60%">
     </div>
#### Tome
- Attack: chargeable multi-projectile volley
- Special: manual-aim arcane burst.
     <div style="display: flex; justify-content: space-between; margin-bottom: 8px;">
        <img src="https://media.githubusercontent.com/media/Tal-lev/SWORN-Constructs/refs/heads/main/images/MonkTome.PNG" alt="MonkTome" width="60%">
     </div>

#### Chimes 

- Attack: 1/2/3 resonant note detonations.
- Special: dual-arc intersecting sonic blast.

#### Monk Spell Casts**

- Storm Call: Creates a thunder storm at target location.
- Crystal Turret: Conjures a friendly turret that fires on nearby enemies.
- Black Hole: fire a black hole that pulls enemies in before exploding for large damage.
- Arcane Shield: Creates a shield that reduces incoming damage of the next hit by 50% and deals damage and its destroyed.

- **52 Daedalus Hammers** (10 Mace + 10 Magic Staff + 10 Tome + 10 Chimes + 12 Spell Casts Hammers) with full Olympian God boon VFX & scaling support.
- **Route Avalon — Biome 1 (`Wirral Forest`):**
  - Crossroads Cauldron incantations to unlock the Gate to Avalon, Knightsworn Armaments Pedestal, Treasure Goblins, and Crystal Cocoons.
  - Full Wirral Forest roster (regular enemies, major variants, Treant Scourge & Questing Beast minibosses, Sir Gawain & Lady Kay bosses with Vow of Rivals routing).
  - **All 21 playable SWORN Wirral Forest arenas** (`R_Intro_01`, `R_Combat_01`–`R_Combat_13`, `R_MiniBoss_01`–`02`, `R_Shop_01`, `R_PreBoss_01`, `R_Boss_01`–`02`, and `R_PostBoss_01`)
    <div style="display: flex; justify-content: space-between; margin-bottom: 8px;">
        <img src="https://media.githubusercontent.com/media/Tal-lev/SWORN-Constructs/refs/heads/main/images/WirralForest.PNG" alt="WirralForest" width="60%">
     </div>
- **Safe Pre-Flight Asset Guard:** If you launch Hades II before running `SwornAssetBuilder.exe`, the mod cleanly pauses itself and shows an in-game reminder so vanilla Hades II runs without crashing.

## Installation (r2modman)

1. Install [r2modman](https://thunderstore.io/c/hades-ii/p/ebkr/r2modman/) and select **Hades II**.
2. Install **SWORNConstructs** (via the `Online` tab or `Settings -> Import local mod`). All Lua dependencies install automatically.
3. **Run the asset builder once (no Python required):**
   - In r2modman, click **Settings → Browse profile folder**.
   - Open `ReturnOfModding\plugins\JarlUlsfark-SWORNConstructs\builder\`.
   - Double-click **`SwornAssetBuilder.exe`** and wait for `BUILD COMPLETE`.
   - *(If SWORN is in a non-default library folder and not auto-detected, edit `SwornInstallPath` in `ReturnOfModding\config\JarlUlsfark-SWORNConstructs.cfg` or paste the path when prompted.)*
4. Until Hell2Modding is updated it is required to cut all .gpk and .sdb from `plugins_data\JarlUlsfark-SWORNConstructs` into the base Hades2 directory `Hades II\Content\GR2\_Optimized`
5. Click **Start Modded** in r2modman.

## Safe Uninstall

1. Ensure you are at the crossroads and your save is not equipping one of the sworn weapons.
2. Uninstall using r2modman
3. in r2modmanPlus-local\HadesII\cache delete the JarlUlsfark-SWORNConstructs (required for a 2nd install of the same version of the mod).
4. Remove all .gpk and .sdb from of the this mod from the base Hades2 directory `Hades II\Content\GR2\_Optimized`, be careful not to delete any of the base Hades2 assets.

## Troubleshooting

- Check `ReturnOfModding\plugins_data\JarlUlsfark-SWORNConstructs\sworn_builder.log` for full build diagnostics.
- Check `%USERPROFILE%\Saved Games\Hades II\Hades II.log` for runtime logs.
- All builder source code is publicly auditable in `builder_src/` on GitHub.
