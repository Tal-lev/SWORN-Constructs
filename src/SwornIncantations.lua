---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- SWORN Constructs: Crossroads Cauldron Incantations & Config Unlocks
-- Uses BlueRaja-IncantationsAPI (with safe WorldUpgradeData fallback).
-- =============================================================================

local IncantationsAPI = nil
do
	local ok, modApi = pcall(function()
		return (rom and rom.mods and rom.mods["BlueRaja-IncantationsAPI"]) or (mods and mods["BlueRaja-IncantationsAPI"])
	end)
	if ok and type(modApi) == "table" and modApi.addIncantation then
		IncantationsAPI = modApi
	end
end

local SWORN_INCANTATION_IDS = {
	Route = "SwornConstructs_UnlockRoute",
	Weapon = "SwornConstructs_UnlockWeapon",
	Goblin = "SwornConstructs_UnlockGoblin",
	Cocoons = "SwornConstructs_UnlockCocoons",
}

local SWORN_ALL_ASPECT_TRAITS = {
	"StaffMonkAspect",
	"StaffMonkTomeAspect",
	"StaffMonkChimesAspect",
	"StaffMonkMaceAspect",
	"DaggerVigilanteSwordAspect",
	"DaggerVigilanteBoStaffAspect",
	"DaggerVigilanteChakramsAspect",
	"DaggerVigilanteBowAspect",
	"AxeRookHalberdAspect",
	"AxeRookGauntletsAspect",
	"AxeRookGreatHammerAspect",
	"AxeRookHandCannonAspect",
	"TorchSpecterArcaneOrbAspect",
	"TorchSpecterClawsAspect",
	"TorchSpecterScytheAspect",
	"TorchSpecterArcaneBladeAspect",
}

function game.SwornIsIncantationUnlocked(id)
	if config and config.unlockAllSwornIncantations == true then
		return true
	end
	if IncantationsAPI and IncantationsAPI.isIncantationEnabled then
		local ok, enabled = pcall(IncantationsAPI.isIncantationEnabled, id)
		if ok and enabled then
			return true
		end
	end
	if game.GameState then
		if game.GameState.WorldUpgradesAdded and game.GameState.WorldUpgradesAdded[id] then
			return true
		end
		if game.GameState.WorldUpgrades and game.GameState.WorldUpgrades[id] then
			return true
		end
	end
	return false
end

function game.SwornIsRouteUnlocked()
	return game.SwornIsIncantationUnlocked(SWORN_INCANTATION_IDS.Route)
end

function game.SwornIsWeaponUnlocked()
	if config and config.unlockAllSwornWeapons == true then
		return true
	end
	if game.SwornIsIncantationUnlocked(SWORN_INCANTATION_IDS.Weapon) then
		return true
	end
	if game.GameState and game.GameState.WeaponsUnlocked and game.GameState.WeaponsUnlocked.WeaponSworn then
		return true
	end
	return false
end

function game.SwornIsGoblinUnlocked()
	return game.SwornIsIncantationUnlocked(SWORN_INCANTATION_IDS.Goblin)
end

function game.SwornIsCocoonsUnlocked()
	return game.SwornIsIncantationUnlocked(SWORN_INCANTATION_IDS.Cocoons)
end

function game.ApplySwornConfigUnlocks(opts)
	opts = opts or {}
	if not game.GameState then
		return
	end
	local gs = game.GameState
	gs.WorldUpgrades = gs.WorldUpgrades or {}
	gs.WorldUpgradesAdded = gs.WorldUpgradesAdded or {}
	gs.WorldUpgradesRevealed = gs.WorldUpgradesRevealed or {}
	gs.WeaponsUnlocked = gs.WeaponsUnlocked or {}
	gs.LastWeaponUpgradeName = gs.LastWeaponUpgradeName or {}

	if config and config.unlockAllSwornIncantations == true then
		for _, id in pairs(SWORN_INCANTATION_IDS) do
			gs.WorldUpgrades[id] = true
			gs.WorldUpgradesAdded[id] = true
			gs.WorldUpgradesRevealed[id] = true
		end
	end

	local weaponUnlocked = game.SwornIsWeaponUnlocked()
	if weaponUnlocked or (config and config.unlockAllSwornWeapons == true) then
		gs.WeaponsUnlocked.WeaponSworn = true
		gs.WorldUpgrades.WeaponSworn = true
		gs.WorldUpgradesAdded.WeaponSworn = true
		gs.WeaponsUnlocked.StaffMonkAspect = true
		gs.WorldUpgrades.StaffMonkAspect = true
		gs.WorldUpgradesAdded.StaffMonkAspect = true
		gs.WorldUpgradesRevealed.WeaponShop_SwornUpgrades = true
		if not gs.LastWeaponUpgradeName.WeaponSworn then
			gs.LastWeaponUpgradeName.WeaponSworn = "StaffMonkAspect"
		end
	end

	if config and config.unlockAllSwornWeapons == true then
		for _, traitName in ipairs(SWORN_ALL_ASPECT_TRAITS) do
			gs.WeaponsUnlocked[traitName] = true
			gs.WorldUpgrades[traitName] = true
			gs.WorldUpgradesAdded[traitName] = true
			gs.WorldUpgradesRevealed[traitName] = true
		end
	end

	if not opts.skipKitRefresh then
		if game.SwornRefreshWeaponKitState then
			game.SwornRefreshWeaponKitState()
		end
		if game.CurrentHubRoom and game.CurrentHubRoom.Name == "Hub_PreRun" and game.SwornIsRouteUnlocked() and game.SwornSpawnHubDescendingGate then
			game.SwornSpawnHubDescendingGate()
		end
	end
end

local INCANTATION_DEFS = {
	{
		Id = SWORN_INCANTATION_IDS.Route,
		Name = "Passage to Broken Avalon",
		Description = "Unseal the {#Emph}Carmarthen Descending Gate{#Prev} in the Training Grounds, opening a perilous route through {#Emph}Wirral Forest, Cornwall, Deep Harbor, and Camelot{#Prev}.",
		FlavorText = "Where Arthur's corrupted banner still flies, a faint moonlit stair yet leads beyond.",
		Icon = "GUI\\Screens\\CriticalItemShop\\Icons\\cauldron_ward",
		Cost = {
			MetaCardPointsCommon = 3,
			PlantFMoly = 2,
		},
		GameStateRequirements = {},
		OnEnabled = function(source, incantationId)
			-- Only spawn during active gameplay purchase; during save Load() preScriptLoadTask
			-- is running concurrently with loadPackagesTask and StartUnthreadedEvents handles Hub_PreRun.
			if source == "purchase" and game.CurrentHubRoom and game.CurrentHubRoom.Name == "Hub_PreRun" and game.SwornSpawnHubDescendingGate then
				game.SwornSpawnHubDescendingGate()
			end
		end,
	},
	{
		Id = SWORN_INCANTATION_IDS.Weapon,
		Name = "Summoning of Knightsworn Arms",
		Description = "Manifest the {#Emph}Knightsworn Armaments Pedestal{#Prev} above the Witch's Staff in the Training Grounds. Forge {#Emph}SWORN Aspects{#Prev} at the Silver Pool.",
		FlavorText = "Forged for the Fae-sworn orders of Avalon, sixteen relics await a worthy wielder.",
		Icon = "GUI\\Screens\\CriticalItemShop\\Icons\\cauldron_altar",
		Cost = {
			MetaFabric = 3,
			OreFSilver = 2,
		},
		GameStateRequirements = {
			{
				PathTrue = { "GameState", "WorldUpgradesAdded", SWORN_INCANTATION_IDS.Route },
			},
		},
		OnEnabled = function(source, incantationId)
			if source == "load" then
				game.ApplySwornConfigUnlocks({ skipKitRefresh = true })
			else
				game.ApplySwornConfigUnlocks()
			end
		end,
	},
	{
		Id = SWORN_INCANTATION_IDS.Goblin,
		Name = "Lure of the Hoarder's Coin",
		Description = "Attract fleeing {#Emph}Treasure Goblins{#Prev} into Avalon's chambers ({#Emph}Special Encounters{#Prev}). Slay them before they escape to claim showers of {!Icons.MoneyDrop} and Boons.",
		FlavorText = "Every stolen chalice clinking in a leather sack draws gremlins from Camelot's vaults.",
		Icon = "GUI\\Screens\\CriticalItemShop\\Icons\\cauldron_reagent",
		Cost = {
			MetaCurrency = 15,
			PlantGCattail = 1,
		},
		GameStateRequirements = {
			{
				PathTrue = { "GameState", "WorldUpgradesAdded", SWORN_INCANTATION_IDS.Route },
			},
		},
	},
	{
		Id = SWORN_INCANTATION_IDS.Cocoons,
		Name = "Awakening of Crystal Cocoons",
		Description = "Stir volatile {#Emph}Crystal Cocoons{#Prev} within Avalon's chambers ({#Emph}Special Encounters{#Prev}). Shatter all chrysalides before they hatch and overwhelm you.",
		FlavorText = "Corrupted Silk spins dormant horrors beneath the roots of Wirral Forest.",
		Icon = "GUI\\Screens\\CriticalItemShop\\Icons\\cauldron_element",
		Cost = {
			MetaCardPointsCommon = 4,
			PlantFMoly = 1,
		},
		GameStateRequirements = {},
	},
}

local function register_sworn_incantations()
	for _, def in ipairs(INCANTATION_DEFS) do
		if IncantationsAPI and IncantationsAPI.addIncantation then
			IncantationsAPI.addIncantation({
				Id = def.Id,
				Name = def.Name,
				Description = def.Description,
				FlavorText = def.FlavorText,
				WorldUpgradeData = {
					Icon = def.Icon,
					Cost = def.Cost,
					GameStateRequirements = def.GameStateRequirements,
					IncantationVoiceLines = {
						{
							PreLineWait = 0.3,
							{ Cue = "/VO/Melinoe_1318", Text = "{#Emph}By moonlight and ash, let this passage and power be unbound." },
						},
					},
				},
				OnEnabled = def.OnEnabled,
			})
		elseif game.WorldUpgradeData then
			game.WorldUpgradeData[def.Id] = {
				InheritFrom = { "DefaultHubItem", "DefaultCriticalItem" },
				Name = def.Id,
				Icon = def.Icon,
				Cost = def.Cost,
				GameStateRequirements = def.GameStateRequirements,
			}
			if game.ScreenData and game.ScreenData.GhostAdmin and game.ScreenData.GhostAdmin.ItemCategories and game.ScreenData.GhostAdmin.ItemCategories[1] then
				local cat = game.ScreenData.GhostAdmin.ItemCategories[1]
				if not game.Contains(cat, def.Id) then
					table.insert(cat, def.Id)
				end
			end
		end
	end
end

register_sworn_incantations()
