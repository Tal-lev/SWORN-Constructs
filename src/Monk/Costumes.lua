---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- SWORN Monk — Arachne Costumes (Boons & Melinoe Costume Restrictions)
-- Mirrors JarlUlsfark-MelinoeCallsForAid (Chronos/Costumes.lua & Nemesis/Costumes.lua)
-- so the Monk receives his own 8 Arachne Robes and never sees Melinoe's (or other
-- custom heroes') Arachne dresses.
-- =============================================================================

local MONK_ASPECTS = {
	"StaffMonkMaceAspect",
	"StaffMonkAspect",
	"StaffMonkTomeAspect",
	"StaffMonkChimesAspect",
}

local function make_monk_req()
	return {
		Path = { "CurrentRun", "Hero", "TraitDictionary" },
		HasAny = game.ShallowCopyTable(MONK_ASPECTS),
	}
end

local function make_not_monk_req()
	return {
		Path = { "CurrentRun", "Hero", "TraitDictionary" },
		HasNone = game.ShallowCopyTable(MONK_ASPECTS),
	}
end

local MONK_COSTUME_DEFS = {
	{
		name = "MonkVitalityCostume",
		inherit = "VitalityCostume",
		costume = "GR2/Monk_Arachne_Emerald",
		optionReqs = {},
	},
	{
		name = "MonkManaCostume",
		inherit = "ManaCostume",
		costume = "GR2/Monk_Arachne_Azure",
		optionReqs = {},
	},
	{
		name = "MonkAgilityCostume",
		inherit = "AgilityCostume",
		costume = "GR2/Monk_Arachne_Lavender",
		optionReqs = {},
	},
	{
		name = "MonkIncomeCostume",
		inherit = "IncomeCostume",
		costume = "GR2/Monk_Arachne_Gilded",
		optionReqs = {
			{ PathTrue = { "GameState", "TextLinesRecord", "ArachneFirstMeeting" } },
			{ PathFalse = { "CurrentRun", "TextLinesRecord", "ArachneFirstMeeting" } },
		},
	},
	{
		name = "MonkCastDamageCostume",
		inherit = "CastDamageCostume",
		costume = "GR2/Monk_Arachne_Fuchsia",
		optionReqs = {
			{ PathTrue = { "GameState", "TextLinesRecord", "ArachneFirstMeeting" } },
			{ PathFalse = { "CurrentRun", "TextLinesRecord", "ArachneFirstMeeting" } },
		},
	},
	{
		name = "MonkHighArmorCostume",
		inherit = "HighArmorCostume",
		costume = "GR2/Monk_Arachne_Onyx",
		optionReqs = {
			{
				Path = { "GameState", "LifetimeResourcesSpent", "MetaFabric" },
				Comparison = ">=",
				Value = 3,
			},
			{ PathTrue = { "GameState", "TextLinesRecord", "ArachneFirstMeeting" } },
			{ PathFalse = { "CurrentRun", "TextLinesRecord", "ArachneFirstMeeting" } },
		},
	},
	{
		name = "MonkSpellCostume",
		inherit = "SpellCostume",
		costume = "GR2/Monk_Arachne_Moonlight",
		optionReqs = {
			{ PathTrue = { "GameState", "TextLinesRecord", "ArachneFirstMeeting" } },
			{ PathFalse = { "CurrentRun", "TextLinesRecord", "ArachneFirstMeeting" } },
		},
	},
	{
		name = "MonkEscalatingCostume",
		inherit = "EscalatingCostume",
		costume = "GR2/Monk_Arachne_Crimson",
		traitReqs = {
			{ PathTrue = { "GameState", "TextLinesRecord", "ArachneGrantsReward01" } },
		},
		optionReqs = {
			{ PathTrue = { "GameState", "TextLinesRecord", "ArachneGrantsReward01" } },
		},
		priorityAnim = "BoonEntranceNew",
	},
}

local MONK_COSTUME_SET = {}
local newTraits = {}
for _, def in ipairs(MONK_COSTUME_DEFS) do
	MONK_COSTUME_SET[def.name] = true
	local reqs = { make_monk_req() }
	if def.traitReqs then
		for _, r in ipairs(def.traitReqs) do
			table.insert(reqs, game.DeepCopyTable(r))
		end
	end
	newTraits[def.name] = {
		Name = def.name,
		InheritFrom = { def.inherit },
		Costume = def.costume,
		GameStateRequirements = reqs,
	}
end

if game.TraitData then
	game.OverwriteTableKeys(game.TraitData, newTraits)
	if game.ProcessDataInheritance then
		for _, def in ipairs(MONK_COSTUME_DEFS) do
			game.ProcessDataInheritance(game.TraitData[def.name], game.TraitData)
		end
	end
end

-- Register Monk Costumes on Arachne's Trait pool
if game.EnemyData and game.EnemyData.NPC_Arachne_01 and game.EnemyData.NPC_Arachne_01.Traits then
	local arachneTraits = game.EnemyData.NPC_Arachne_01.Traits
	for _, def in ipairs(MONK_COSTUME_DEFS) do
		if not game.Contains(arachneTraits, def.name) then
			table.insert(arachneTraits, def.name)
		end
	end
end

-- Restrict vanilla Melinoe costumes and any non-Monk Arachne options so Monk only gets Monk Robes
local VANILLA_ARACHNE_COSTUMES = {
	"VitalityCostume",
	"ManaCostume",
	"AgilityCostume",
	"CastDamageCostume",
	"IncomeCostume",
	"HighArmorCostume",
	"SpellCostume",
	"EscalatingCostume",
}

local function reqs_has_monk_exclusion(reqs)
	if type(reqs) ~= "table" then
		return false
	end
	for _, r in ipairs(reqs) do
		if type(r) == "table" and type(r.HasNone) == "table" and game.Contains(r.HasNone, "StaffMonkAspect") then
			return true
		end
	end
	return false
end

function game.SwornRestrictNonMonkArachneCostumes()
	if game.TraitData then
		for _, cname in ipairs(VANILLA_ARACHNE_COSTUMES) do
			local td = game.TraitData[cname]
			if td then
				td.GameStateRequirements = td.GameStateRequirements or {}
				if not reqs_has_monk_exclusion(td.GameStateRequirements) then
					table.insert(td.GameStateRequirements, make_not_monk_req())
				end
			end
		end
		-- Also restrict any other custom-hero Arachne costumes added by other mods
		if game.EnemyData and game.EnemyData.NPC_Arachne_01 and game.EnemyData.NPC_Arachne_01.Traits then
			for _, tname in ipairs(game.EnemyData.NPC_Arachne_01.Traits) do
				if not MONK_COSTUME_SET[tname] and game.TraitData[tname] then
					local td = game.TraitData[tname]
					td.GameStateRequirements = td.GameStateRequirements or {}
					if not reqs_has_monk_exclusion(td.GameStateRequirements) then
						table.insert(td.GameStateRequirements, make_not_monk_req())
					end
				end
			end
		end
	end

	local choices = game.PresetEventArgs and game.PresetEventArgs.ArachneCostumeChoices
	if choices and choices.UpgradeOptions then
		for _, opt in ipairs(choices.UpgradeOptions) do
			if opt.ItemName and not MONK_COSTUME_SET[opt.ItemName] then
				opt.GameStateRequirements = opt.GameStateRequirements or {}
				if not reqs_has_monk_exclusion(opt.GameStateRequirements) then
					table.insert(opt.GameStateRequirements, make_not_monk_req())
				end
			end
		end
	end
end

game.SwornRestrictNonMonkArachneCostumes()

-- Add Monk Costumes to PresetEventArgs.ArachneCostumeChoices.UpgradeOptions
local choices = game.PresetEventArgs and game.PresetEventArgs.ArachneCostumeChoices
if choices and choices.UpgradeOptions then
	local existingOpts = {}
	for _, opt in ipairs(choices.UpgradeOptions) do
		if opt.ItemName then
			existingOpts[opt.ItemName] = true
		end
	end
	for _, def in ipairs(MONK_COSTUME_DEFS) do
		if not existingOpts[def.name] then
			local optReqs = { make_monk_req() }
			for _, r in ipairs(def.optionReqs) do
				table.insert(optReqs, game.DeepCopyTable(r))
			end
			local optEntry = {
				Type = "Trait",
				ItemName = def.name,
				Rarity = "Common",
				GameStateRequirements = optReqs,
			}
			if def.priorityAnim then
				optEntry.PrioritySlotEntranceAnimation = def.priorityAnim
				optEntry.PriorityRequirements = {
					{ PathFalse = { "GameState", "TraitsSeen", def.name } },
				}
			end
			table.insert(choices.UpgradeOptions, optEntry)
		end
	end
end

game.SwornMonkCostumeSet = MONK_COSTUME_SET
