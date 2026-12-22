---@meta _
---@diagnostic disable: lowercase-global

local function sworn_challenge(selfName, biomeKey, baseGen, eventsName, minDepth, subIcon, onKillFn, extraFields)
	local enc = {
		InheritFrom = { baseGen },
		SwornBiome = biomeKey,
		SwornSubIcon = subIcon,
		PreSpawnEnemies = false,
		SpawnAggroed = true,
		CanEncounterSkip = false,
		BlockAthenaEncounterKeepsake = true,
		BlockDionysusEncounterKeepsake = true,
		UnthreadedEvents = eventsName,
		GameStateRequirements = {
			{
				Path = { "CurrentRun", "BiomeDepthCache" },
				Comparison = ">=",
				Value = minDepth,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { selfName },
			},
		},
	}
	if onKillFn then
		enc.OnKillFunctionName = onKillFn
	end
	if extraFields then
		for k, v in pairs(extraFields) do
			enc[k] = v
		end
	end
	return enc
end

local function build_biome_encounter_pool(regularSpecs, challengeNames)
	local pool = {}
	for _, spec in ipairs(regularSpecs) do
		for _ = 1, (spec.Count or 1) do
			table.insert(pool, spec.Name)
		end
	end
	for _, cname in ipairs(challengeNames) do
		table.insert(pool, cname)
	end
	return pool
end

local BASE_GENERATED_ENCOUNTERS = {
	GeneratedR = {
		InheritFrom = { "Generated" },
		CanEncounterSkip = true,
		BlockAthenaEncounterKeepsake = false,
		EnemySet = game.EnemySets.BiomeSwornWirralForest,
		SpawnIntervalMin = 0.200,
		SpawnIntervalMax = 0.400,
		ActiveEnemyCapBase = 4.0,
		ActiveEnemyCapMax = 10,
		ActiveEnemyCapDepthRamp = 0.35,
		MinTypes = 2,
		MaxTypes = 2,
		MinWaves = 1,
		MaxWaves = 3,
		TypeCountDepthRamp = 0.20,
		MaxTypesCap = 3,
		BaseDifficulty = 75,
		DepthDifficultyRamp = 20,
		MaxEliteTypes = 1,
		MoneyDropCapMin = 15,
		MoneyDropCapMax = 25,
		MoneyDropCapDepthRamp = 0.5,
	},
	OpeningGeneratedR = {
		InheritFrom = { "GeneratedR" },
		CanEncounterSkip = false,
		BlockAthenaEncounterKeepsake = true,
		CatFamiliarTeleportToHero = true,
		GroupReinforcements = false,
		MinWaves = 1,
		MaxWaves = 1,
		MinTypes = 2,
		MaxTypes = 2,
		MaxTypesCap = 2,
		ActiveEnemyCapBase = 10,
		ActiveEnemyCapMax = 10,
		ActiveEnemyCapDepthRamp = 0.0,
		BaseDifficulty = 55,
		DepthDifficultyRamp = 0,
		DelayedStart = true,
		DreamBiomeData = "nil",
		PreSpawnEnemies = false,
		UnthreadedEvents = {
			{
				FunctionName = "SpawnRoomReward",
				Args = {
					WaitUntilPickup = true,
				},
			},
			{ FunctionName = "EncounterAudio" },
			{ FunctionName = "BeginOpeningEncounter" },
			{ FunctionName = "HandleEnemySpawns" },
			{ FunctionName = "CheckForAllEnemiesDead" },
			{ FunctionName = "PostCombatAudio" },
		},
	},
}

game.OverwriteTableKeys(game.EncounterData, BASE_GENERATED_ENCOUNTERS)
for encounterName, _ in pairs(BASE_GENERATED_ENCOUNTERS) do
	if game.EncounterData[encounterName] then
		game.ProcessDataInheritance(game.EncounterData[encounterName], game.EncounterData)
	end
end

local SWORN_ENCOUNTERS = {
	-- =========================================================================
	-- 1st Biome: Wirral Forest (Biome R)
	-- =========================================================================

	-- Regular Encounters
	GeneratedSwornWirral = {
		InheritFrom = { "GeneratedR" },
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

	-- Challenge Encounters (7 SWORN Challenge Types)
	ChallengeSwornCocoonsR = sworn_challenge("ChallengeSwornCocoonsR", "R", "GeneratedR", game.EncounterSets.EncounterEventsSwornCocoons, 2, "RoomRewardSubIcon_SwornCocoons"),
	ChallengeSwornLunaBlossomR = sworn_challenge("ChallengeSwornLunaBlossomR", "R", "GeneratedR", game.EncounterSets.EncounterEventsSwornLunaBlossom, 2, "RoomRewardSubIcon_SwornLunaBlossom"),
	ChallengeSwornEliteHuntR = sworn_challenge("ChallengeSwornEliteHuntR", "R", "GeneratedR", game.EncounterSets.EncounterEventsSwornEliteHunt, 2, "RoomRewardSubIcon_SwornEliteHunt"),
	ChallengeSwornAreaCaptureR = sworn_challenge("ChallengeSwornAreaCaptureR", "R", "GeneratedR", game.EncounterSets.EncounterEventsSwornAreaCapture, 2, "RoomRewardSubIcon_SwornAreaCapture"),
	ChallengeSwornDestroyBeaconsR = sworn_challenge("ChallengeSwornDestroyBeaconsR", "R", "GeneratedR", game.EncounterSets.EncounterEventsSwornDestroyBeacons, 2, "RoomRewardSubIcon_SwornDestroyBeacons", nil, { StartRoomUnthreadedEvents = { { FunctionName = "SwornPreSpawnChallengeGuards", Args = { Count = 2 } } } }),
	ChallengeSwornOnslaughtR = sworn_challenge("ChallengeSwornOnslaughtR", "R", "GeneratedR", game.EncounterSets.EncounterEventsSwornOnslaught, 2, "RoomRewardSubIcon_SwornOnslaught", "SwornOnOnslaughtKill"),
	ChallengeSwornLootGoblinR = sworn_challenge("ChallengeSwornLootGoblinR", "R", "GeneratedR", game.EncounterSets.EncounterEventsSwornLootGoblin, 2, "RoomRewardSubIcon_SwornLootGoblin", nil, { StartRoomUnthreadedEvents = { { FunctionName = "SwornPreSpawnChallengeGuards", Args = { Count = 2 } } } }),

	-- Miniboss Encounters
	MiniBossSwornTreantScourge = {
		InheritFrom = { "MinibossEncounter", "GeneratedR" },
		PreSpawnEnemies = false,
		SpawnAggroed = true,
		MinWaves = 1,
		MaxWaves = 1,
		MinTypes = 1,
		MaxTypes = 1,
		TypeCountDepthRamp = 0,
		EnemyCountDepthRamp = 0,
		MaxEliteTypes = 2,
		ActiveEnemyCapBase = 6,
		ActiveEnemyCapMax = 6,
		SpawnIntervalMin = 0.05,
		SpawnIntervalMax = 0.05,
		EndMusicOnCombatOver = 20,
		MoneyDropCapMin = 20,
		MoneyDropCapMax = 30,
		MoneyDropCapDepthRamp = 0,
		BlockHighlightEncounter = true,
		SkipIntroEncounterCheck = true,
		NoFirstWaveStartDelay = false,
		DreamBiomeData = "nil",
		GameStateRequirements = {
			{
				Path = { "CurrentRun", "BiomeDepthCache" },
				Comparison = ">=",
				Value = 3,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "MiniBossSwornTreantScourge" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_TreantScourge",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "MiniBossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_TreantScourge" },
		WipeEnemiesOnKill = "Sworn_TreantScourge",
	},

	MiniBossSwornQuestingBeast = {
		InheritFrom = { "MinibossEncounter", "GeneratedR" },
		PreSpawnEnemies = false,
		SpawnAggroed = true,
		MinWaves = 1,
		MaxWaves = 1,
		MinTypes = 1,
		MaxTypes = 1,
		TypeCountDepthRamp = 0,
		EnemyCountDepthRamp = 0,
		MaxEliteTypes = 2,
		ActiveEnemyCapBase = 6,
		ActiveEnemyCapMax = 6,
		SpawnIntervalMin = 0.05,
		SpawnIntervalMax = 0.05,
		EndMusicOnCombatOver = 20,
		MoneyDropCapMin = 20,
		MoneyDropCapMax = 30,
		MoneyDropCapDepthRamp = 0,
		BlockHighlightEncounter = true,
		SkipIntroEncounterCheck = true,
		NoFirstWaveStartDelay = false,
		DreamBiomeData = "nil",
		GameStateRequirements = {
			{
				Path = { "CurrentRun", "BiomeDepthCache" },
				Comparison = ">=",
				Value = 3,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "MiniBossSwornQuestingBeast" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_QuestingBeast",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "MiniBossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_QuestingBeast" },
		WipeEnemiesOnKill = "Sworn_QuestingBeast",
	},

	-- Boss Encounters
	-- Wirral Forest Biome Boss 1: Gawain, Butcher of Wirral
	BossSwornSirGawain = {
		InheritFrom = { "BossEncounter", "GeneratedR" },
		PreSpawnEnemies = false,
		SpawnAggroed = true,
		MinWaves = 1,
		MaxWaves = 1,
		MinTypes = 1,
		MaxTypes = 1,
		TypeCountDepthRamp = 0,
		EnemyCountDepthRamp = 0,
		ActiveEnemyCapBase = 6,
		ActiveEnemyCapMax = 6,
		SpawnIntervalMin = 0.05,
		SpawnIntervalMax = 0.05,
		BlockHighlightEncounter = true,
		SkipIntroEncounterCheck = true,
		EndMusicOnCombatOver = 20,
		GameStateRequirements = {
			{
				Path = { "CurrentRun", "BiomeDepthCache" },
				Comparison = ">=",
				Value = 4,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "BossSwornSirGawain" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_SirGawain",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "BossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_SirGawain" },
		WipeEnemiesOnKill = "Sworn_SirGawain",
	},

	-- Wirral Forest Biome Boss 2: Lady Kay, Wall of Camelot
	BossSwornLadyKay = {
		InheritFrom = { "BossEncounter", "GeneratedR" },
		PreSpawnEnemies = false,
		SpawnAggroed = true,
		MinWaves = 1,
		MaxWaves = 1,
		MinTypes = 1,
		MaxTypes = 1,
		TypeCountDepthRamp = 0,
		EnemyCountDepthRamp = 0,
		ActiveEnemyCapBase = 6,
		ActiveEnemyCapMax = 6,
		SpawnIntervalMin = 0.05,
		SpawnIntervalMax = 0.05,
		BlockHighlightEncounter = true,
		SkipIntroEncounterCheck = true,
		EndMusicOnCombatOver = 20,
		GameStateRequirements = {
			{
				Path = { "CurrentRun", "BiomeDepthCache" },
				Comparison = ">=",
				Value = 4,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "BossSwornLadyKay" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_LadyKay",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "BossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_LadyKay" },
		WipeEnemiesOnKill = "Sworn_LadyKay",
	},

}

for _, biomeKey in ipairs({ "R" }) do
	local cocoonEnc = SWORN_ENCOUNTERS["ChallengeSwornCocoons" .. biomeKey]
	if cocoonEnc and cocoonEnc.GameStateRequirements then
		table.insert(cocoonEnc.GameStateRequirements, { FunctionName = "SwornIsCocoonsUnlocked" })
	end
	local goblinEnc = SWORN_ENCOUNTERS["ChallengeSwornLootGoblin" .. biomeKey]
	if goblinEnc and goblinEnc.GameStateRequirements then
		table.insert(goblinEnc.GameStateRequirements, { FunctionName = "SwornIsGoblinUnlocked" })
	end
end

game.OverwriteTableKeys(game.EncounterData, SWORN_ENCOUNTERS)
for encounterName, _ in pairs(SWORN_ENCOUNTERS) do
	if game.EncounterData[encounterName] then
		game.ProcessDataInheritance(game.EncounterData[encounterName], game.EncounterData)
	end
end

game.OverwriteTableKeys(game.EncounterSets, {
	-- 1st Biome: Wirral Forest
	SwornWirralEncounters = {
		"GeneratedSwornWirral",
		"GeneratedSwornWirral_Smaller",
		"GeneratedSwornWirral_Bigger",
	},
	SwornWirralChallengeEncounters = {
		"ChallengeSwornCocoonsR",
		"ChallengeSwornLunaBlossomR",
		"ChallengeSwornEliteHuntR",
		"ChallengeSwornAreaCaptureR",
		"ChallengeSwornDestroyBeaconsR",
		"ChallengeSwornOnslaughtR",
		"ChallengeSwornLootGoblinR",
	},
	SwornWirralMinibossEncounters = {
		"MiniBossSwornTreantScourge",
		"MiniBossSwornQuestingBeast",
	},
	SwornWirralBossEncounters = {
		"BossSwornSirGawain",
		"BossSwornLadyKay",
	},

	-- Combined Sets (Wirral Forest slice)
	SwornChallengeEncounters = {
		"ChallengeSwornCocoonsR",
		"ChallengeSwornLunaBlossomR",
		"ChallengeSwornEliteHuntR",
		"ChallengeSwornAreaCaptureR",
		"ChallengeSwornDestroyBeaconsR",
		"ChallengeSwornOnslaughtR",
		"ChallengeSwornLootGoblinR",
	},
	SwornMinibossEncounters = {
		"MiniBossSwornTreantScourge",
		"MiniBossSwornQuestingBeast",
	},
	SwornBossEncounters = {
		"BossSwornSirGawain",
		"BossSwornLadyKay",
	},

	-- Dedicated SWORN Biome Room Encounter Pools (Biome R: Wirral Forest)
	REncountersDefault = build_biome_encounter_pool({
		{ Name = "GeneratedR", Count = 4 },
		{ Name = "GeneratedSwornWirral", Count = 4 },
		{ Name = "GeneratedSwornWirral_Smaller", Count = 4 },
		{ Name = "GeneratedSwornWirral_Bigger", Count = 4 },
	}, {
		"ChallengeSwornCocoonsR",
		"ChallengeSwornLunaBlossomR",
		"ChallengeSwornEliteHuntR",
		--"ChallengeSwornAreaCaptureR",
		"ChallengeSwornDestroyBeaconsR",
		"ChallengeSwornOnslaughtR",
		"ChallengeSwornLootGoblinR",
	}),
	REncountersSmaller = {
		"GeneratedSwornWirral_Smaller",
	},
	REncountersBigger = {
		"GeneratedSwornWirral_Bigger",
	},
})
