---@meta _
---@diagnostic disable: lowercase-global

local SWORN_ENCOUNTERS = {
	-- 1st Biome: Wirral Forest (Surface Biome N - City of Ephyra)
	GeneratedSwornWirral = {
		InheritFrom = { "GeneratedN" },
		EnemySet = game.EnemySets.BiomeSwornWirralForest,
		BaseDifficulty = 110,
		DepthDifficultyRamp = 25,
	},

	GeneratedSwornWirral_Smaller = {
		InheritFrom = { "GeneratedSwornWirral" },
		MaxTypesCap = 2,
		BaseDifficulty = 85,
		DepthDifficultyRamp = 25,
	},

	GeneratedSwornWirral_Bigger = {
		InheritFrom = { "GeneratedSwornWirral" },
		BaseDifficulty = 135,
		MinWaves = 2,
		MaxWaves = 3,
		DepthDifficultyRamp = 25,
	},

	-- 2nd Biome: Cornwall Township (Surface Biome O - Rift of Thessaly)
	GeneratedSwornCornwall = {
		InheritFrom = { "Generated" },
		CanEncounterSkip = true,
		BlockAthenaEncounterKeepsake = false,
		EnemySet = game.EnemySets.BiomeSwornCornwallTownship,
		ActiveEnemyCapBase = 4.0,
		ActiveEnemyCapMax = 10,
		ActiveEnemyCapDepthRamp = 0.75,
		MinTypes = 1,
		MaxTypes = 2,
		MaxTypesCap = 3,
		TypeCountDepthRamp = 0.35,
		EscalateTypeCount = true,
		MinWaves = 1,
		MaxWaves = 2,
		BaseDifficulty = 120,
		DepthDifficultyRamp = 55,
		UseEncounterDepth = true,
		MaxEliteTypes = 2,
		MoneyDropCapMin = 20,
		MoneyDropCapMax = 30,
		MoneyDropCapDepthRamp = 0,
	},

	-- 3rd Biome: Deep Harbor (Surface Biome P - Mount Olympus)
	GeneratedSwornDeepHarbor = {
		InheritFrom = { "Generated" },
		CanEncounterSkip = true,
		BlockAthenaEncounterKeepsake = false,
		EnemySet = game.EnemySets.BiomeSwornDeepHarbor,
		ActiveEnemyCapBase = 5.0,
		ActiveEnemyCapMax = 10,
		ActiveEnemyCapDepthRamp = 0.5,
		MinTypes = 1,
		MaxTypes = 2,
		MaxTypesCap = 3,
		TypeCountDepthRamp = 0.33,
		MinWaves = 1,
		MaxWaves = 2,
		BaseDifficulty = 230,
		DepthDifficultyRamp = 45,
		MaxEliteTypes = 3,
		MoneyDropCapMin = 25,
		MoneyDropCapMax = 35,
		MoneyDropCapDepthRamp = 0,
		GameStateRequirements = {
			{
				Path = { "CurrentRun", "BiomeDepthCache" },
				Comparison = "<",
				Value = 10,
			},
		},
	},

	GeneratedSwornDeepHarbor_Large = {
		InheritFrom = { "GeneratedSwornDeepHarbor" },
		MinWaves = 3,
		MaxWaves = 3,
		GameStateRequirements = {
			{
				Path = { "CurrentRun", "BiomeDepthCache" },
				Comparison = ">=",
				Value = 9,
			},
		},
	},

	-- 4th Biome: Camelot (Surface Biome Q - The Summit)
	GeneratedSwornCamelot = {
		InheritFrom = { "Generated" },
		CanEncounterSkip = true,
		BlockAthenaEncounterKeepsake = false,
		EnemySet = game.EnemySets.BiomeSwornCamelot,
		ActiveEnemyCapBase = 4,
		ActiveEnemyCapMax = 7,
		ActiveEnemyCapDepthRamp = 0.35,
		MinTypes = 2,
		MaxTypes = 3,
		MaxTypesCap = 4,
		TypeCountDepthRamp = 0.25,
		EscalateTypeCount = true,
		MinWaves = 1,
		MaxWaves = 1,
		BaseDifficulty = 175,
		DepthDifficultyRamp = 30,
		UseEncounterDepth = true,
		UseEncounterDepthForTypes = true,
		MaxEliteTypes = 2,
		MoneyDropCapMin = 60,
		MoneyDropCapMax = 85,
		MoneyDropCapDepthRamp = 0,
	},

	GeneratedSwornCamelot_Large = {
		InheritFrom = { "GeneratedSwornCamelot" },
		ActiveEnemyCapBase = 6,
		ActiveEnemyCapDepthRamp = 0.5,
		BaseDifficulty = 450,
		DepthDifficultyRamp = 30,
	},
}

game.OverwriteTableKeys(game.EncounterData, SWORN_ENCOUNTERS)
for encounterName, _ in pairs(SWORN_ENCOUNTERS) do
	if game.EncounterData[encounterName] then
		game.ProcessDataInheritance(game.EncounterData[encounterName], game.EncounterData)
	end
end

game.OverwriteTableKeys(game.EncounterSets, {
	SwornWirralEncounters = {
		"GeneratedSwornWirral",
		"GeneratedSwornWirral_Smaller",
		"GeneratedSwornWirral_Bigger",
	},
	SwornCornwallEncounters = {
		"GeneratedSwornCornwall",
	},
	SwornDeepHarborEncounters = {
		"GeneratedSwornDeepHarbor",
		"GeneratedSwornDeepHarbor_Large",
	},
	SwornCamelotEncounters = {
		"GeneratedSwornCamelot",
		"GeneratedSwornCamelot_Large",
	},
})

local function AppendToEncounterSet(setName, encounterNames)
	local set = game.EncounterSets[setName]
	if not set then return end
	for _, name in ipairs(encounterNames) do
		table.insert(set, name)
	end
end

AppendToEncounterSet("NEncountersDefault", { "GeneratedSwornWirral" })
AppendToEncounterSet("NEncountersSmaller", { "GeneratedSwornWirral_Smaller" })
AppendToEncounterSet("NEncountersBigger", { "GeneratedSwornWirral_Bigger" })
AppendToEncounterSet("OEncountersDefault", { "GeneratedSwornCornwall" })
AppendToEncounterSet("PEncountersDefault", { "GeneratedSwornDeepHarbor", "GeneratedSwornDeepHarbor_Large" })
AppendToEncounterSet("QEncountersDefault", { "GeneratedSwornCamelot" })
AppendToEncounterSet("QEncountersIslands", { "GeneratedSwornCamelot" })
AppendToEncounterSet("QEncountersPreBoss", { "GeneratedSwornCamelot_Large" })
