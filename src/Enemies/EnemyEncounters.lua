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
	GeneratedS = {
		InheritFrom = { "Generated" },
		CanEncounterSkip = true,
		BlockAthenaEncounterKeepsake = false,
		EnemySet = game.EnemySets.BiomeSwornCornwallTownship,
		SpawnIntervalMin = 0.175,
		SpawnIntervalMax = 0.350,
		ActiveEnemyCapBase = 5.0,
		ActiveEnemyCapMax = 11,
		ActiveEnemyCapDepthRamp = 0.35,
		MinTypes = 2,
		MaxTypes = 3,
		MinWaves = 2,
		MaxWaves = 3,
		TypeCountDepthRamp = 0.20,
		MaxTypesCap = 4,
		BaseDifficulty = 160,
		DepthDifficultyRamp = 30,
		MaxEliteTypes = 2,
		MoneyDropCapMin = 20,
		MoneyDropCapMax = 30,
		MoneyDropCapDepthRamp = 0.5,
	},
	GeneratedT = {
		InheritFrom = { "Generated" },
		CanEncounterSkip = true,
		BlockAthenaEncounterKeepsake = false,
		EnemySet = game.EnemySets.BiomeSwornDeepHarbor,
		SpawnIntervalMin = 0.150,
		SpawnIntervalMax = 0.300,
		ActiveEnemyCapBase = 6.0,
		ActiveEnemyCapMax = 12,
		ActiveEnemyCapDepthRamp = 0.35,
		MinTypes = 2,
		MaxTypes = 3,
		MinWaves = 2,
		MaxWaves = 3,
		TypeCountDepthRamp = 0.20,
		MaxTypesCap = 4,
		BaseDifficulty = 270,
		DepthDifficultyRamp = 40,
		MaxEliteTypes = 2,
		MoneyDropCapMin = 25,
		MoneyDropCapMax = 35,
		MoneyDropCapDepthRamp = 0.5,
	},
	GeneratedU = {
		InheritFrom = { "Generated" },
		CanEncounterSkip = true,
		BlockAthenaEncounterKeepsake = false,
		EnemySet = game.EnemySets.BiomeSwornCamelot,
		SpawnIntervalMin = 0.150,
		SpawnIntervalMax = 0.280,
		ActiveEnemyCapBase = 7.0,
		ActiveEnemyCapMax = 12,
		ActiveEnemyCapDepthRamp = 0.35,
		MinTypes = 2,
		MaxTypes = 4,
		MinWaves = 2,
		MaxWaves = 3,
		TypeCountDepthRamp = 0.20,
		MaxTypesCap = 4,
		BaseDifficulty = 420,
		DepthDifficultyRamp = 55,
		MaxEliteTypes = 3,
		MoneyDropCapMin = 30,
		MoneyDropCapMax = 45,
		MoneyDropCapDepthRamp = 0.5,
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

	-- =========================================================================
	-- 2nd Biome: Cornwall Township (Biome S)
	-- =========================================================================

	-- Regular Encounters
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

	-- Challenge Encounters (7 SWORN Challenge Types)
	ChallengeSwornCocoonsS = sworn_challenge("ChallengeSwornCocoonsS", "S", "GeneratedS", game.EncounterSets.EncounterEventsSwornCocoons, 2, "RoomRewardSubIcon_SwornCocoons"),
	ChallengeSwornLunaBlossomS = sworn_challenge("ChallengeSwornLunaBlossomS", "S", "GeneratedS", game.EncounterSets.EncounterEventsSwornLunaBlossom, 2, "RoomRewardSubIcon_SwornLunaBlossom"),
	ChallengeSwornEliteHuntS = sworn_challenge("ChallengeSwornEliteHuntS", "S", "GeneratedS", game.EncounterSets.EncounterEventsSwornEliteHunt, 2, "RoomRewardSubIcon_SwornEliteHunt"),
	ChallengeSwornAreaCaptureS = sworn_challenge("ChallengeSwornAreaCaptureS", "S", "GeneratedS", game.EncounterSets.EncounterEventsSwornAreaCapture, 2, "RoomRewardSubIcon_SwornAreaCapture"),
	ChallengeSwornDestroyBeaconsS = sworn_challenge("ChallengeSwornDestroyBeaconsS", "S", "GeneratedS", game.EncounterSets.EncounterEventsSwornDestroyBeacons, 2, "RoomRewardSubIcon_SwornDestroyBeacons", nil, { StartRoomUnthreadedEvents = { { FunctionName = "SwornPreSpawnChallengeGuards", Args = { Count = 2 } } } }),
	ChallengeSwornOnslaughtS = sworn_challenge("ChallengeSwornOnslaughtS", "S", "GeneratedS", game.EncounterSets.EncounterEventsSwornOnslaught, 2, "RoomRewardSubIcon_SwornOnslaught", "SwornOnOnslaughtKill"),
	ChallengeSwornLootGoblinS = sworn_challenge("ChallengeSwornLootGoblinS", "S", "GeneratedS", game.EncounterSets.EncounterEventsSwornLootGoblin, 2, "RoomRewardSubIcon_SwornLootGoblin", nil, { StartRoomUnthreadedEvents = { { FunctionName = "SwornPreSpawnChallengeGuards", Args = { Count = 2 } } } }),

	-- Miniboss Encounters
	MiniBossSwornRavingBlight = {
		InheritFrom = { "MinibossEncounter", "GeneratedS" },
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
				Value = 4,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "MiniBossSwornRavingBlight" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_RavingBlight",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "MiniBossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_RavingBlight" },
		WipeEnemiesOnKill = "Sworn_RavingBlight",
	},

	-- Cornwall Township Miniboss 2: Duo Mauler Rat (primary rat spawns Sworn_MaulerRatTwin on aggro)
	MiniBossSwornMaulerRat = {
		InheritFrom = { "MinibossEncounter", "GeneratedS" },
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
				Value = 4,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "MiniBossSwornMaulerRat" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_MaulerRat",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "MiniBossEncounterStartVoiceLines",
	},

	-- Boss Encounters
	-- Cornwall Township Biome Boss 1: Sir Percival, The Pestilent Overseer
	BossSwornSirPercival = {
		InheritFrom = { "BossEncounter", "GeneratedS" },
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
				Value = 5,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "BossSwornSirPercival" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_SirPercival",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "BossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_SirPercival" },
		WipeEnemiesOnKill = "Sworn_SirPercival",
	},

	-- Cornwall Township Biome Boss 2: Sir Dagonet, Grasp of The Mire
	BossSwornSirDagonet = {
		InheritFrom = { "BossEncounter", "GeneratedS" },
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
				Value = 5,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "BossSwornSirDagonet" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_SirDagonet",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "BossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_SirDagonet" },
		WipeEnemiesOnKill = "Sworn_SirDagonet",
	},

	-- =========================================================================
	-- 3rd Biome: Deep Harbor (Biome T)
	-- =========================================================================

	-- Regular Encounters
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

	-- Challenge Encounters (7 SWORN Challenge Types)
	ChallengeSwornCocoonsT = sworn_challenge("ChallengeSwornCocoonsT", "T", "GeneratedT", game.EncounterSets.EncounterEventsSwornCocoons, 2, "RoomRewardSubIcon_SwornCocoons"),
	ChallengeSwornLunaBlossomT = sworn_challenge("ChallengeSwornLunaBlossomT", "T", "GeneratedT", game.EncounterSets.EncounterEventsSwornLunaBlossom, 2, "RoomRewardSubIcon_SwornLunaBlossom"),
	ChallengeSwornEliteHuntT = sworn_challenge("ChallengeSwornEliteHuntT", "T", "GeneratedT", game.EncounterSets.EncounterEventsSwornEliteHunt, 2, "RoomRewardSubIcon_SwornEliteHunt"),
	ChallengeSwornAreaCaptureT = sworn_challenge("ChallengeSwornAreaCaptureT", "T", "GeneratedT", game.EncounterSets.EncounterEventsSwornAreaCapture, 2, "RoomRewardSubIcon_SwornAreaCapture"),
	ChallengeSwornDestroyBeaconsT = sworn_challenge("ChallengeSwornDestroyBeaconsT", "T", "GeneratedT", game.EncounterSets.EncounterEventsSwornDestroyBeacons, 2, "RoomRewardSubIcon_SwornDestroyBeacons", nil, { StartRoomUnthreadedEvents = { { FunctionName = "SwornPreSpawnChallengeGuards", Args = { Count = 2 } } } }),
	ChallengeSwornOnslaughtT = sworn_challenge("ChallengeSwornOnslaughtT", "T", "GeneratedT", game.EncounterSets.EncounterEventsSwornOnslaught, 2, "RoomRewardSubIcon_SwornOnslaught", "SwornOnOnslaughtKill"),
	ChallengeSwornLootGoblinT = sworn_challenge("ChallengeSwornLootGoblinT", "T", "GeneratedT", game.EncounterSets.EncounterEventsSwornLootGoblin, 2, "RoomRewardSubIcon_SwornLootGoblin", nil, { StartRoomUnthreadedEvents = { { FunctionName = "SwornPreSpawnChallengeGuards", Args = { Count = 2 } } } }),

	-- Miniboss Encounters
	MiniBossSwornAbyssalWatcher = {
		InheritFrom = { "MinibossEncounter", "GeneratedT" },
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
		MoneyDropCapMin = 25,
		MoneyDropCapMax = 35,
		MoneyDropCapDepthRamp = 0,
		BlockHighlightEncounter = true,
		SkipIntroEncounterCheck = true,
		NoFirstWaveStartDelay = false,
		DreamBiomeData = "nil",
		GameStateRequirements = {
			{
				Path = { "CurrentRun", "BiomeDepthCache" },
				Comparison = ">=",
				Value = 4,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "MiniBossSwornAbyssalWatcher" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_AbyssalWatcher",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "MiniBossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_AbyssalWatcher" },
		WipeEnemiesOnKill = "Sworn_AbyssalWatcher",
	},

	MiniBossSwornGalvanicWitch = {
		InheritFrom = { "MinibossEncounter", "GeneratedT" },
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
		MoneyDropCapMin = 25,
		MoneyDropCapMax = 35,
		MoneyDropCapDepthRamp = 0,
		BlockHighlightEncounter = true,
		SkipIntroEncounterCheck = true,
		NoFirstWaveStartDelay = false,
		DreamBiomeData = "nil",
		GameStateRequirements = {
			{
				Path = { "CurrentRun", "BiomeDepthCache" },
				Comparison = ">=",
				Value = 4,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "MiniBossSwornGalvanicWitch" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_GalvanicWitch",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "MiniBossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_GalvanicWitch" },
		WipeEnemiesOnKill = "Sworn_GalvanicWitch",
	},

	-- Boss Encounters
	-- Deep Harbor Biome Boss 1: Lady Bedivere, The Abyss Commander
	BossSwornLadyBedivere = {
		InheritFrom = { "BossEncounter", "GeneratedT" },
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
				Value = 5,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "BossSwornLadyBedivere" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_LadyBedivere",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "BossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_LadyBedivere" },
		WipeEnemiesOnKill = "Sworn_LadyBedivere",
	},

	-- Deep Harbor Biome Boss 2: Lady Agravain, Scourge of Ships
	BossSwornLadyAgravain = {
		InheritFrom = { "BossEncounter", "GeneratedT" },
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
				Value = 5,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "BossSwornLadyAgravain" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_LadyAgravain",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "BossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_LadyAgravain" },
		WipeEnemiesOnKill = "Sworn_LadyAgravain",
	},

	-- =========================================================================
	-- 4th Biome: Camelot (Biome U)
	-- =========================================================================

	-- Regular Encounters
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

	-- Challenge Encounters (7 SWORN Challenge Types)
	ChallengeSwornCocoonsU = sworn_challenge("ChallengeSwornCocoonsU", "U", "GeneratedU", game.EncounterSets.EncounterEventsSwornCocoons, 1, "RoomRewardSubIcon_SwornCocoons"),
	ChallengeSwornLunaBlossomU = sworn_challenge("ChallengeSwornLunaBlossomU", "U", "GeneratedU", game.EncounterSets.EncounterEventsSwornLunaBlossom, 1, "RoomRewardSubIcon_SwornLunaBlossom"),
	ChallengeSwornEliteHuntU = sworn_challenge("ChallengeSwornEliteHuntU", "U", "GeneratedU", game.EncounterSets.EncounterEventsSwornEliteHunt, 1, "RoomRewardSubIcon_SwornEliteHunt"),
	ChallengeSwornAreaCaptureU = sworn_challenge("ChallengeSwornAreaCaptureU", "U", "GeneratedU", game.EncounterSets.EncounterEventsSwornAreaCapture, 1, "RoomRewardSubIcon_SwornAreaCapture"),
	ChallengeSwornDestroyBeaconsU = sworn_challenge("ChallengeSwornDestroyBeaconsU", "U", "GeneratedU", game.EncounterSets.EncounterEventsSwornDestroyBeacons, 1, "RoomRewardSubIcon_SwornDestroyBeacons", nil, { StartRoomUnthreadedEvents = { { FunctionName = "SwornPreSpawnChallengeGuards", Args = { Count = 2 } } } }),
	ChallengeSwornOnslaughtU = sworn_challenge("ChallengeSwornOnslaughtU", "U", "GeneratedU", game.EncounterSets.EncounterEventsSwornOnslaught, 1, "RoomRewardSubIcon_SwornOnslaught", "SwornOnOnslaughtKill"),
	ChallengeSwornLootGoblinU = sworn_challenge("ChallengeSwornLootGoblinU", "U", "GeneratedU", game.EncounterSets.EncounterEventsSwornLootGoblin, 1, "RoomRewardSubIcon_SwornLootGoblin", nil, { StartRoomUnthreadedEvents = { { FunctionName = "SwornPreSpawnChallengeGuards", Args = { Count = 2 } } } }),

	-- Boss Encounters
	-- Camelot Final Boss 1: King Arthur, Lord of Camelot
	BossSwornKingArthur = {
		InheritFrom = { "BossEncounter", "GeneratedU" },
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
				Value = 3,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "BossSwornKingArthur" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_KingArthur",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "BossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_KingArthur" },
		WipeEnemiesOnKill = "Sworn_KingArthur",
	},

	-- Camelot Final Boss 2: Dragon Arthur
	BossSwornDragonArthur = {
		InheritFrom = { "BossEncounter", "GeneratedU" },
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
				Value = 3,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "BossSwornDragonArthur" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_DragonArthur",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "BossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_DragonArthur" },
		WipeEnemiesOnKill = "Sworn_DragonArthur",
	},

	-- Camelot Final Boss 3: Morgana, The Mutinous Fae
	BossSwornMorgana = {
		InheritFrom = { "BossEncounter", "GeneratedU" },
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
				Value = 3,
			},
			{
				Path = { "CurrentRun", "EncountersOccurredCache" },
				HasNone = { "BossSwornMorgana" },
			},
		},
		ManualWaveTemplates = {
			[1] = {
				Spawns = {
					{
						Name = "Sworn_Morgana",
						TotalCount = 1,
						ForceFirst = true,
					},
				},
				StartDelay = 0.7,
			},
		},
		StartGlobalVoiceLines = "BossEncounterStartVoiceLines",
		CancelSpawnsOnKill = { "Sworn_Morgana" },
		WipeEnemiesOnKill = "Sworn_Morgana",
	},
}

for _, biomeKey in ipairs({ "R", "S", "T", "U" }) do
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

	-- 2nd Biome: Cornwall Township
	SwornCornwallEncounters = {
		"GeneratedSwornCornwall",
	},
	SwornCornwallChallengeEncounters = {
		"ChallengeSwornCocoonsS",
		"ChallengeSwornLunaBlossomS",
		"ChallengeSwornEliteHuntS",
		"ChallengeSwornAreaCaptureS",
		"ChallengeSwornDestroyBeaconsS",
		"ChallengeSwornOnslaughtS",
		"ChallengeSwornLootGoblinS",
	},
	SwornCornwallMinibossEncounters = {
		"MiniBossSwornRavingBlight",
		"MiniBossSwornMaulerRat",
	},
	SwornCornwallBossEncounters = {
		"BossSwornSirPercival",
		"BossSwornSirDagonet",
	},

	-- 3rd Biome: Deep Harbor
	SwornDeepHarborEncounters = {
		"GeneratedSwornDeepHarbor",
		"GeneratedSwornDeepHarbor_Large",
	},
	SwornDeepHarborChallengeEncounters = {
		"ChallengeSwornCocoonsT",
		"ChallengeSwornLunaBlossomT",
		"ChallengeSwornEliteHuntT",
		"ChallengeSwornAreaCaptureT",
		"ChallengeSwornDestroyBeaconsT",
		"ChallengeSwornOnslaughtT",
		"ChallengeSwornLootGoblinT",
	},
	SwornDeepHarborMinibossEncounters = {
		"MiniBossSwornAbyssalWatcher",
		"MiniBossSwornGalvanicWitch",
	},
	SwornDeepHarborBossEncounters = {
		"BossSwornLadyBedivere",
		"BossSwornLadyAgravain",
	},

	-- 4th Biome: Camelot
	SwornCamelotEncounters = {
		"GeneratedSwornCamelot",
		"GeneratedSwornCamelot_Large",
	},
	SwornCamelotChallengeEncounters = {
		"ChallengeSwornCocoonsU",
		"ChallengeSwornLunaBlossomU",
		"ChallengeSwornEliteHuntU",
		"ChallengeSwornAreaCaptureU",
		"ChallengeSwornDestroyBeaconsU",
		"ChallengeSwornOnslaughtU",
		"ChallengeSwornLootGoblinU",
	},
	SwornCamelotBossEncounters = {
		"BossSwornKingArthur",
		"BossSwornDragonArthur",
		"BossSwornMorgana",
	},

	-- Combined Sets (ordered by biome -> challenge/miniboss/boss)
	SwornChallengeEncounters = {
		"ChallengeSwornCocoonsR",
		"ChallengeSwornLunaBlossomR",
		"ChallengeSwornEliteHuntR",
		"ChallengeSwornAreaCaptureR",
		"ChallengeSwornDestroyBeaconsR",
		"ChallengeSwornOnslaughtR",
		"ChallengeSwornLootGoblinR",
		"ChallengeSwornCocoonsS",
		"ChallengeSwornLunaBlossomS",
		"ChallengeSwornEliteHuntS",
		"ChallengeSwornAreaCaptureS",
		"ChallengeSwornDestroyBeaconsS",
		"ChallengeSwornOnslaughtS",
		"ChallengeSwornLootGoblinS",
		"ChallengeSwornCocoonsT",
		"ChallengeSwornLunaBlossomT",
		"ChallengeSwornEliteHuntT",
		"ChallengeSwornAreaCaptureT",
		"ChallengeSwornDestroyBeaconsT",
		"ChallengeSwornOnslaughtT",
		"ChallengeSwornLootGoblinT",
		"ChallengeSwornCocoonsU",
		"ChallengeSwornLunaBlossomU",
		"ChallengeSwornEliteHuntU",
		"ChallengeSwornAreaCaptureU",
		"ChallengeSwornDestroyBeaconsU",
		"ChallengeSwornOnslaughtU",
		"ChallengeSwornLootGoblinU",
	},
	SwornMinibossEncounters = {
		"MiniBossSwornTreantScourge",
		"MiniBossSwornQuestingBeast",
		"MiniBossSwornRavingBlight",
		"MiniBossSwornMaulerRat",
		"MiniBossSwornAbyssalWatcher",
		"MiniBossSwornGalvanicWitch",
	},
	SwornBossEncounters = {
		"BossSwornSirGawain",
		"BossSwornLadyKay",
		"BossSwornSirPercival",
		"BossSwornSirDagonet",
		"BossSwornLadyBedivere",
		"BossSwornLadyAgravain",
		"BossSwornKingArthur",
		"BossSwornDragonArthur",
		"BossSwornMorgana",
	},

	-- Dedicated SWORN Biome Room Encounter Pools (Biomes R -> S -> T -> U)
	-- Multiple copies of regular encounters keep special challenge rooms ~30% (16 regular vs 7 challenges).
	-- 1st Biome: Wirral Forest (Biome R)
	REncountersDefault = build_biome_encounter_pool({
		{ Name = "GeneratedR", Count = 4 },
		{ Name = "GeneratedSwornWirral", Count = 4 },
		{ Name = "GeneratedSwornWirral_Smaller", Count = 4 },
		{ Name = "GeneratedSwornWirral_Bigger", Count = 4 },
	}, {
		"ChallengeSwornCocoonsR",
		"ChallengeSwornLunaBlossomR",
		"ChallengeSwornEliteHuntR",
		"ChallengeSwornAreaCaptureR",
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

	-- 2nd Biome: Cornwall Township (Biome S)
	SEncountersDefault = build_biome_encounter_pool({
		{ Name = "GeneratedS", Count = 8 },
		{ Name = "GeneratedSwornCornwall", Count = 8 },
	}, {
		"ChallengeSwornCocoonsS",
		"ChallengeSwornLunaBlossomS",
		"ChallengeSwornEliteHuntS",
		"ChallengeSwornAreaCaptureS",
		"ChallengeSwornDestroyBeaconsS",
		"ChallengeSwornOnslaughtS",
		"ChallengeSwornLootGoblinS",
	}),

	-- 3rd Biome: Deep Harbor (Biome T)
	TEncountersDefault = build_biome_encounter_pool({
		{ Name = "GeneratedT", Count = 6 },
		{ Name = "GeneratedSwornDeepHarbor", Count = 5 },
		{ Name = "GeneratedSwornDeepHarbor_Large", Count = 5 },
	}, {
		"ChallengeSwornCocoonsT",
		"ChallengeSwornLunaBlossomT",
		"ChallengeSwornEliteHuntT",
		"ChallengeSwornAreaCaptureT",
		"ChallengeSwornDestroyBeaconsT",
		"ChallengeSwornOnslaughtT",
		"ChallengeSwornLootGoblinT",
	}),

	-- 4th Biome: Camelot (Biome U)
	UEncountersDefault = build_biome_encounter_pool({
		{ Name = "GeneratedU", Count = 6 },
		{ Name = "GeneratedSwornCamelot", Count = 5 },
		{ Name = "GeneratedSwornCamelot_Large", Count = 5 },
	}, {
		"ChallengeSwornCocoonsU",
		"ChallengeSwornLunaBlossomU",
		"ChallengeSwornEliteHuntU",
		"ChallengeSwornAreaCaptureU",
		"ChallengeSwornDestroyBeaconsU",
		"ChallengeSwornOnslaughtU",
		"ChallengeSwornLootGoblinU",
	}),
	UEncountersIslands = {
		"GeneratedSwornCamelot",
	},
	UEncountersPreBoss = {
		"GeneratedSwornCamelot_Large",
	},
})
