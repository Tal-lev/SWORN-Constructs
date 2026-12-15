---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- SWORN Biomes (R -> S -> T -> U) & Pre-Run Hub Descending Gate
--   R = Wirral Forest      (Bosses: Sir Gawain, Lady Kay)
--   S = Cornwall Township  (Bosses: Sir Percival, Sir Dagonet)
--   T = Deep Harbor        (Bosses: Lady Bedivere, Lady Agravain)
--   U = Camelot            (Bosses: King Arthur, Dragon Arthur, Morgana)
-- Uses temporary F biome maps via LoadMap/RequestSave aliasing so vanilla
-- Content\Maps\ files stay untouched and the full R->S->T->U route is playable.
-- Gate obstacle and HelpText entries live in data\Hell2Modding-SJSON\.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Template F Map Cleanup & Camelot Final Exit Helpers
-- -----------------------------------------------------------------------------
function game.SwornCleanupTemplateMapUnits(source, args)
	if game.IdExists({ Id = 510167 }) then
		game.Destroy({ Id = 510167 })
	end
	local unwantedIds = game.GetIdsByType({
		Names = {
			"Hecate",
			"Treant",
			"FogEmitter",
			"NPC_Chronos_01",
			"NPC_Chronos_02",
			"NPC_Nemesis_01",
		},
	})
	if unwantedIds and #unwantedIds > 0 then
		game.Destroy({ Ids = unwantedIds })
	end
end

function game.SwornCamelotVictoryExit(currentRun, exitDoor)
	if currentRun and currentRun.IsDreamRun and game.CheckDreamBiomeCompletion and game.CheckDreamBiomeCompletion() then
		return
	end
	game.AddInputBlock({ Name = "SwornCamelotVictoryExit" })
	game.SetPlayerInvulnerable("SwornCamelotVictoryExit")

	if currentRun then
		currentRun.Cleared = true
		currentRun.ActiveBiomeTimer = false
		if currentRun.Hero then
			currentRun.Hero.Mute = true
		end
	end

	if game.MapState and game.MapState.SpellSummons then
		for _, enemy in pairs(game.MapState.SpellSummons) do
			if enemy and not enemy.IsDead and game.ActiveEnemies and game.ActiveEnemies[enemy.ObjectId] then
				game.thread(game.Kill, enemy, { SuppressSounds = true, SkipDeathWeapons = true })
			end
		end
	end

	game.thread(game.DisplayInfoBanner, nil, {
		TitleText = "SwornRunClearTitle",
		SubtitleText = "Location_BiomeU",
		Delay = 0.15,
		Duration = 2.0,
		AnimationName = "InfoBannerErebusIn",
		AnimationOutName = "InfoBannerErebusOut",
	})
	game.wait(1.2)

	game.OpenRunClearScreen()
	game.EndBiomeRecords()

	game.StopAmbientSound({ All = true })
	game.EndAmbience(0.5)
	game.EndAllBiomeStates()
	game.FadeOut({ Duration = 0.4, Color = game.Color.Black })
	game.wait(0.45)

	game.SetPlayerVulnerable("SwornCamelotVictoryExit")
	game.RemoveInputBlock({ Name = "SwornCamelotVictoryExit" })
	if currentRun and currentRun.Hero then
		game.thread(game.Kill, currentRun.Hero)
	end
	game.wait(0.15)
	game.FadeIn({ Duration = 0.5 })
end

-- -----------------------------------------------------------------------------
-- 4. RoomSetData Builders for Biomes R -> S -> T -> U (F Map Replacements)
-- -----------------------------------------------------------------------------
local SWORN_BIOME_META = {
	R = {
		Icon = "GUI\\Screens\\BountyBoard\\Biome_Erebus",
		BannerIn = "InfoBannerErebusIn",
		BannerOut = "InfoBannerErebusOut",
		NextBiome = "S",
		PreBossDepth = 7,
		BossForcedReward = "MixerFBossDrop",
		BossEncounters = { "BossSwornSirGawain", "BossSwornLadyKay" },
		Minibosses = {
			MiniBoss01 = "MiniBossSwornTreantScourge",
			MiniBoss02 = "MiniBossSwornQuestingBeast",
		},
	},
	S = {
		Icon = "GUI\\Screens\\BountyBoard\\Biome_Ephyra",
		BannerIn = "InfoBannerErebusIn",
		BannerOut = "InfoBannerErebusOut",
		NextBiome = "T",
		PreBossDepth = 7,
		BossForcedReward = "MixerGBossDrop",
		BossEncounters = { "BossSwornSirPercival", "BossSwornSirDagonet" },
		Minibosses = {
			MiniBoss01 = "MiniBossSwornRavingBlight",
			MiniBoss02 = "MiniBossSwornMaulerRat",
		},
	},
	T = {
		Icon = "GUI\\Screens\\BountyBoard\\Biome_Thessaly",
		BannerIn = "InfoBannerErebusIn",
		BannerOut = "InfoBannerErebusOut",
		NextBiome = "U",
		PreBossDepth = 7,
		BossForcedReward = "MixerHBossDrop",
		BossEncounters = { "BossSwornLadyBedivere", "BossSwornLadyAgravain" },
		Minibosses = {
			MiniBoss01 = "MiniBossSwornAbyssalWatcher",
			MiniBoss02 = "MiniBossSwornGalvanicWitch",
		},
	},
	U = {
		Icon = "GUI\\Screens\\BountyBoard\\Biome_Olympus",
		BannerIn = "InfoBannerErebusIn",
		BannerOut = "InfoBannerErebusOut",
		NextBiome = nil,
		PreBossDepth = 6,
		BossForcedReward = "MixerIBossDrop",
		BossEncounters = { "BossSwornKingArthur", "BossSwornDragonArthur", "BossSwornMorgana" },
		Minibosses = nil,
	},
}

local F_COMBAT_TEMPLATE_FALLBACKS = {
	{ EntranceDirection = "Right", ZoomFraction = 0.85 },
	{ EntranceDirection = "Left", ZoomFraction = 0.90 },
	{ EntranceDirection = "LeftRight", ZoomFraction = 0.80 },
	{ EntranceDirection = "Right", ZoomFraction = 0.90 },
	{ EntranceDirection = "LeftRight", ZoomFraction = 0.85 },
	{ EntranceDirection = "Left", ZoomFraction = 0.85 },
	{ EntranceDirection = "Left", ZoomFraction = 0.85 },
	{ EntranceDirection = "LeftRight", ZoomFraction = 0.85 },
	{ EntranceDirection = "LeftRight", ZoomFraction = 0.90 },
	{ EntranceDirection = "Left", ZoomFraction = 0.90 },
	{ EntranceDirection = "LeftRight", ZoomFraction = 0.85, RushMaxRangeOverride = 525 },
	{ EntranceDirection = "Right", ZoomFraction = 0.83 },
	{ EntranceDirection = "LeftRight", ZoomFraction = 0.85 },
	{ EntranceDirection = "Left", ZoomFraction = 0.80 },
	{ EntranceDirection = "Left", ZoomFraction = 0.85 },
	{ EntranceDirection = "Right", ZoomFraction = 0.85 },
}

local function build_sworn_biome_rooms(biome, meta)
	local baseName = "Base" .. biome
	local defaultEncounters = game.EncounterSets[biome .. "EncountersDefault"]
	local set = {}

	set[baseName] = {
		InheritFrom = { "BaseF" },
		DebugOnly = true,
		Icon = meta.Icon,
		LocationText = "Location_Biome" .. biome,
		SaveProfileLocationText = "Location_Biome" .. biome,
		ResultText = "RunHistoryScreenResult_Biome" .. biome,
		LocationAnimName = meta.BannerIn,
		LocationAnimOutName = meta.BannerOut,
		LegalEncounters = defaultEncounters,
		DevotionEncounters = { "Generated" .. biome },
		ChallengeSpawnChance = 0.0,
		TimeChallengeEncounterOptions = { "TimeChallengeF" },
		PerfectClearEncounterOptions = { "PerfectClearChallengeF" },
		EliteChallengeEncounterOptions = { "EliteChallengeF" },
		SecretSpawnChance = 0.08,
		WellShopSpawnChance = 0.25,
		StartThreadedEvents = {},
		MaxAppearancesThisBiome = 1,
	}

	-- Opening / Intro Room
	if biome == "R" then
		set[biome .. "_Opening01"] = {
			InheritFrom = { baseName, "BiomeStartRoom" },
			SwornTemplateMap = "F_Opening01",
			Starting = true,
			LegalEncounters = { "OpeningGeneratedR" },
			RemoveTimerBlock = "InterBiome",
			ForcedRewardStore = "RunProgress",
			EligibleRewards = { "Boon" },
			IneligibleRewards = game.RewardSets and game.RewardSets.OpeningRoomBans or { "Money", "RoomRewardMaxHealthDrop" },
			SpawnRewardOnId = 40055,
			BlockRunProgressUI = true,
			TeleportCatFamiliarOnEncounterStart = true,
			DistanceTriggersPostCombatReload = true,
			MaxAppearancesThisBiome = 1,
			EntranceFunctionName = "RoomEntranceMaterialize",
			EntranceFunctionArgs = { HeroGoalAngle = 225, ZoomStartFraction = 0.55 },
			ZoomFraction = 0.85,
			FlipHorizontalChance = 0.0,
			StartUnthreadedEvents = {
				{ FunctionName = "SwornCleanupTemplateMapUnits" },
				{ FunctionName = "MusicPlayerEvent", Args = { TrackName = "/Music/MusicRunstart_MC" } },
			},
			ThreadedEvents = {
				{
					FunctionName = "DisplayBiomeLocationBanner",
					Args = {
						Text = "Location_BiomeR",
						AnimationName = meta.BannerIn,
						AnimationOutName = meta.BannerOut,
						Delay = 1.5,
					},
				},
			},
		}
	else
		set[biome .. "_Intro"] = {
			InheritFrom = { baseName, "BiomeStartRoom" },
			SwornTemplateMap = "F_Opening01",
			Starting = true,
			LegalEncounters = { "Empty" },
			ForceAtBiomeDepthMin = 0,
			ForceAtBiomeDepthMax = 1,
			MaxAppearancesThisBiome = 1,
			IntroSequenceDuration = 0.9,
			NoReroll = true,
			SkipLastKillPresentation = true,
			HideRewardPreview = true,
			TimerBlock = "IntroRoom",
			RemoveTimerBlock = "InterBiome",
			EntranceFunctionName = "RoomEntranceMaterialize",
			EntranceFunctionArgs = { HeroGoalAngle = 225, ZoomStartFraction = 0.55 },
			UnthreadedEvents = game.EncounterSets.EncounterEventsNonCombat,
			ZoomFraction = 0.85,
			FlipHorizontalChance = 0.0,
			StartUnthreadedEvents = {
				{ FunctionName = "SwornCleanupTemplateMapUnits" },
			},
			ThreadedEvents = {
				{
					FunctionName = "DisplayBiomeLocationBanner",
					Args = {
						Text = "Location_Biome" .. biome,
						AnimationName = meta.BannerIn,
						AnimationOutName = meta.BannerOut,
						Delay = 0.45,
						Duration = 2.0,
					},
				},
			},
		}
	end

	-- 16 Combat Chambers (mapped to F_Combat01..F_Combat16)
	for i = 1, 16 do
		local tmplName = string.format("F_Combat%02d", i)
		local roomName = string.format("%s_Combat%02d", biome, i)
		local refRoom = game.RoomData and game.RoomData[tmplName]
		local fallback = F_COMBAT_TEMPLATE_FALLBACKS[i] or {}
		set[roomName] = {
			InheritFrom = { baseName },
			SwornTemplateMap = tmplName,
			EntranceDirection = (refRoom and refRoom.EntranceDirection) or fallback.EntranceDirection or "LeftRight",
			ZoomFraction = (refRoom and refRoom.ZoomFraction) or fallback.ZoomFraction or 0.85,
			RushMaxRangeOverride = (refRoom and refRoom.RushMaxRangeOverride) or fallback.RushMaxRangeOverride,
			FlipHorizontalChance = 0.0,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
		}
	end

	-- Miniboss Chambers (R, S, T)
	if meta.Minibosses then
		local mb1 = biome .. "_MiniBoss01"
		local mb2 = biome .. "_MiniBoss02"
		local mbPairs = {
			{ name = mb1, tmpl = "F_MiniBoss01", enc = meta.Minibosses.MiniBoss01, other = mb2 },
			{ name = mb2, tmpl = "F_MiniBoss02", enc = meta.Minibosses.MiniBoss02, other = mb1 },
		}
		for _, mb in ipairs(mbPairs) do
			set[mb.name] = {
				InheritFrom = { baseName },
				SwornTemplateMap = mb.tmpl,
				RewardPreviewIcon = "RoomRewardSubIcon_Miniboss",
				HasFishingPoint = false,
				SecretSpawnChance = 0.0,
				FlipHorizontalChance = 0.0,
				ZoomFraction = 0.84,
				LegalEncounters = { mb.enc },
				ForcedRewardStore = "RunProgress",
				EligibleRewards = { "Boon" },
				BoonRaritiesOverride = { Legendary = 0.05, Epic = 0.07, Rare = 0.90 },
				MaxCreationsThisRun = 1,
				ForceAtBiomeDepthMin = 4,
				ForceAtBiomeDepthMax = 5,
				MaxAppearancesThisBiome = 1,
				EntranceDirection = "Right",
				MusicSection = 2,
				MusicActiveStems = { "Guitar", "Bass", "Drums" },
				EndMusicOnCombatOver = 20,
				GameStateRequirements = {
					{
						Path = { "CurrentRun", "RoomsEntered" },
						HasNone = { mb.other },
					},
				},
				StartUnthreadedEvents = {
					{ FunctionName = "SwornCleanupTemplateMapUnits" },
				},
			}
		end
	end

	-- Mid-Biome Charon Shop
	set[biome .. "_Shop01"] = {
		InheritFrom = { baseName },
		SwornTemplateMap = "F_Shop01",
		MaxCreationsThisRun = 1,
		ForceAtBiomeDepthMin = 3,
		ForceAtBiomeDepthMax = 5,
		MaxAppearancesThisBiome = 1,
		LegalEncounters = { "Shop" },
		ForcedReward = "Shop",
		StoreDataName = "WorldShop",
		StartUnthreadedEvents = game.EncounterSets.ShopRoomEvents,
		SpawnRewardOnId = 486418,
		DisableRewardMagnetisim = true,
		NoReroll = true,
		SecretSpawnChance = 0.0,
		FlipHorizontalChance = 0.0,
		ZoomFraction = 0.85,
		EntranceDirection = "LeftRight",
		GameStateRequirements = {
			{
				FunctionName = "RequiredMinExits",
				FunctionArgs = { Count = 2 },
			},
			{
				Path = { "CurrentRun", "BiomeDepthCache" },
				Comparison = "<=",
				Value = 5,
			},
		},
	}

	-- Pre-Boss Charon Shop (links directly into Boss01)
	local bossRoomName = biome .. "_Boss01"
	set[biome .. "_PreBoss01"] = {
		InheritFrom = { baseName },
		SwornTemplateMap = "F_PreBoss01",
		LinkedRoom = bossRoomName,
		ForceAtBiomeDepthMin = meta.PreBossDepth,
		ForceAtBiomeDepthMax = meta.PreBossDepth,
		MaxAppearancesThisBiome = 1,
		RewardPreviewIcon = "RoomRewardSubIcon_PreBoss",
		SecretSpawnChance = 0.0,
		WellShopSpawnChance = 0.0,
		ChallengeSpawnChance = 0.0,
		SkipLastKillPresentation = true,
		LegalEncounters = { "Shop" },
		ForcedFirstReward = "Shop",
		StartUnthreadedEvents = game.EncounterSets.ShopRoomEvents,
		ForcedRewardStore = "RunProgress",
		IneligibleRewards = { "Devotion", "RoomMoneyDrop" },
		SpawnRewardOnId = 561331,
		DisableRewardMagnetisim = true,
		NoReroll = true,
		FlipHorizontalChance = 0.0,
		ZoomFraction = 0.85,
		EntranceDirection = "LeftRight",
		GameStateRequirements = {},
	}

	-- Biome Boss Chamber (F_Boss01 with Hecate 510167 removed on entry)
	local postBossName = meta.NextBiome and (biome .. "_PostBoss01") or nil
	set[bossRoomName] = {
		InheritFrom = { baseName },
		SwornTemplateMap = "F_Boss01",
		RequiresLinked = true,
		LinkedRoom = postBossName,
		ExitFunctionName = (biome == "U") and "SwornCamelotVictoryExit" or nil,
		SkipLoadNextMap = (biome == "U") or nil,
		RewardPreviewIcon = "RoomRewardSubIcon_Boss",
		ExitPreviewAnim = "ExitDownPreview",
		LegalEncounters = meta.BossEncounters,
		ForcedReward = meta.BossForcedReward,
		SkipTimedDropResourceInDream = true,
		CanSpawnDreamReward = true,
		IgnoreForRewardStoreCount = true,
		NoReroll = true,
		SecretSpawnChance = 0.0,
		HasFishingPoint = false,
		ResetBinksOnEnter = true,
		ResetBinksOnExit = true,
		EntranceFunctionName = "RoomEntranceStandard",
		ZoomFraction = 0.80,
		FlipHorizontalChance = 0.0,
		MusicSection = 2,
		MusicActiveStems = { "Guitar", "Bass", "Drums" },
		EndMusicOnCombatOver = 20,
		StartUnthreadedEvents = {
			{ FunctionName = "SwornCleanupTemplateMapUnits" },
		},
		GameStateRequirements = {},
	}

	-- Post-Boss Intermission Room (R -> S, S -> T, T -> U)
	if meta.NextBiome and postBossName then
		set[postBossName] = {
			InheritFrom = { baseName },
			SwornTemplateMap = "F_PostBoss01",
			RequiresLinked = true,
			NextRoomSet = { meta.NextBiome },
			LegalEncounters = { "Empty" },
			UnthreadedEvents = game.EncounterSets.EncounterEventsNonCombat,
			ExitPreviewAnim = "ExitDownPreview",
			IgnoreMusic = true,
			BlockRunProgressUI = true,
			EntranceDirection = "Right",
			NoReward = true,
			NoReroll = true,
			IgnoreForRewardStoreCount = true,
			SkipLastKillPresentation = true,
			SecretSpawnChance = 0.0,
			HasFishingPoint = false,
			IntroSequenceDuration = 0.9,
			ZoomFraction = 0.78,
			FlipHorizontalChance = 0.0,
			LeavePostPresentationEvents = {},
			StartUnthreadedEvents = {
				{ FunctionName = "SwornCleanupTemplateMapUnits" },
			},
			GameStateRequirements = {},
		}
	end

	return set
end

-- Register RoomSetData, RoomData, RoomSets, NextRoomSets, IconData, and RoomSetIcons
local SWORN_DREAM_BIOME_ICONS = {
	R = { key = "BiomeSwornWirralIcon", path = "JarlUlsfark-SWORNConstructs_SwornHammers\\Icon-BiomeSwornR" },
	S = { key = "BiomeSwornCornwallIcon", path = "JarlUlsfark-SWORNConstructs_SwornHammers\\Icon-BiomeSwornS" },
	T = { key = "BiomeSwornDeepHarborIcon", path = "JarlUlsfark-SWORNConstructs_SwornHammers\\Icon-BiomeSwornT" },
	U = { key = "BiomeSwornCamelotIcon", path = "JarlUlsfark-SWORNConstructs_SwornHammers\\Icon-BiomeSwornU" },
}
local SWORN_DREAM_BOSS_MAP = {
	R = { Encounter = "BossSwornSirGawain", OnlyRequireSeen = true },
	S = { Encounter = "BossSwornSirPercival", OnlyRequireSeen = true },
	T = { Encounter = "BossSwornLadyBedivere", OnlyRequireSeen = true },
	U = { Encounter = "BossSwornKingArthur", OnlyRequireSeen = true },
}
for _, biome in ipairs({ "R", "S", "T", "U" }) do
	local meta = SWORN_BIOME_META[biome]
	local roomSetData = build_sworn_biome_rooms(biome, meta)
	game.RoomSetData[biome] = roomSetData
	game.RoomSets[biome] = {}
	local dIcon = SWORN_DREAM_BIOME_ICONS[biome]
	if game.IconData then
		game.IconData[dIcon.key] = { TexturePath = dIcon.path }
	end
	game.RoomSetIcons[biome] = dIcon.key
	if game.BossDifficultyShrineEncounterBiomeMap and not game.BossDifficultyShrineEncounterBiomeMap[biome] then
		game.BossDifficultyShrineEncounterBiomeMap[biome] = SWORN_DREAM_BOSS_MAP[biome]
	end
	if meta.NextBiome then
		game.NextRoomSets[biome] = meta.NextBiome
	end

	local sortedNames = {}
	for roomName, roomData in pairs(roomSetData) do
		roomData.Name = roomName
		roomData.RoomSetName = biome
		game.RoomData[roomName] = roomData
		if not roomData.DebugOnly then
			table.insert(sortedNames, roomName)
		end
	end
	table.sort(sortedNames)
	for _, roomName in ipairs(sortedNames) do
		table.insert(game.RoomSets[biome], roomName)
	end
end

-- Process BaseR/S/T/U inheritance first, then child rooms
for _, biome in ipairs({ "R", "S", "T", "U" }) do
	local baseData = game.RoomSetData[biome]["Base" .. biome]
	if baseData then
		game.ProcessDataInheritance(baseData, game.RoomData)
		baseData.ZoomFractionOriginal = baseData.ZoomFraction
		baseData.LoadPackages = baseData.LoadPackages or {}
		if not game.Contains(baseData.LoadPackages, "JarlUlsfark-SWORNConstructs_Challenges") then
			table.insert(baseData.LoadPackages, "JarlUlsfark-SWORNConstructs_Challenges")
		end
		if not game.Contains(baseData.LoadPackages, "JarlUlsfark-SWORNConstructs_SwornHammers") then
			table.insert(baseData.LoadPackages, "JarlUlsfark-SWORNConstructs_SwornHammers")
		end
	end
end

for _, biome in ipairs({ "R", "S", "T", "U" }) do
	for roomName, roomData in pairs(game.RoomSetData[biome]) do
		if roomName ~= ("Base" .. biome) then
			game.ProcessDataInheritance(roomData, game.RoomData)
			roomData.ZoomFractionOriginal = roomData.ZoomFraction
		end
	end
end

-- -----------------------------------------------------------------------------
-- 4b. Harvest / Shovel / Pickaxe / Exorcism / Fishing Biome Registration
-- -----------------------------------------------------------------------------
local SWORN_RESOURCE_BIOME_MAP = {
	R = "F",
	S = "N",
	T = "O",
	U = "I",
}

for _, tbl in ipairs({
	game.HarvestData,
	game.ShovelPointData,
	game.PickaxePointData,
	game.ExorcismData,
}) do
	if tbl and tbl.WeightedOptions then
		for _, opt in ipairs(tbl.WeightedOptions) do
			if opt.GameStateRequirements then
				for _, req in ipairs(opt.GameStateRequirements) do
					if req.Path and req.Path[1] == "RoomSetName" and req.IsAny then
						for swornBiome, vanillaBiome in pairs(SWORN_RESOURCE_BIOME_MAP) do
							if game.Contains(req.IsAny, vanillaBiome) and not game.Contains(req.IsAny, swornBiome) then
								table.insert(req.IsAny, swornBiome)
							end
						end
					end
				end
			end
		end
	end
end

if game.FishingData and game.FishingData.BiomeFish then
	for swornBiome, vanillaBiome in pairs(SWORN_RESOURCE_BIOME_MAP) do
		if not game.FishingData.BiomeFish[swornBiome] and game.FishingData.BiomeFish[vanillaBiome] then
			game.FishingData.BiomeFish[swornBiome] = game.DeepCopyTable(game.FishingData.BiomeFish[vanillaBiome])
		end
	end
end

-- -----------------------------------------------------------------------------
-- 5. F-Map Aliasing Wrappers (LoadMap & RequestSave)
-- -----------------------------------------------------------------------------
modutil.mod.Path.Wrap("LoadMap", function(base, args)
	if args and args.Name then
		local rd = game.RoomData[args.Name]
		if rd and rd.SwornTemplateMap then
			local flipped = (game.CurrentRun and game.CurrentRun.CurrentRoom and game.CurrentRun.CurrentRoom.Flipped) or false
			game.SetConfigOption({ Name = "FlipMapThings", Value = flipped })
			local copy = game.ShallowCopyTable(args)
			copy.Name = rd.SwornTemplateMap
			return base(copy)
		end
	end
	return base(args)
end)

modutil.mod.Path.Wrap("RequestSave", function(base, args)
	if args and args.StartNextMap then
		local rd = game.RoomData[args.StartNextMap]
		if rd and rd.SwornTemplateMap then
			local copy = game.ShallowCopyTable(args)
			copy.StartNextMap = rd.SwornTemplateMap
			return base(copy)
		end
	end
	return base(args)
end)

-- -----------------------------------------------------------------------------
-- 6. Hub_PreRun Carmarthen Descending Gate (On Line from Scrying/Silver Pool to Fear Shrine)
-- -----------------------------------------------------------------------------
function game.UseSwornHubGate(usee, args)
	game.PlaySound({ Name = "/SFX/Menu Sounds/SecretDoorExitShimmer", Id = usee and usee.ObjectId })
	game.UseEscapeDoor(usee, {
		StartingBiome = "R",
		StartingRoomName = "R_Opening01",
	})
end

function game.SwornSpawnHubDescendingGate(source, args)
	if not game.MapState or not game.CurrentRun or not game.CurrentRun.Hero or not game.CurrentRun.Hero.ObjectId then
		return
	end
	if game.SwornIsRouteUnlocked and not game.SwornIsRouteUnlocked() then
		return
	end
	if game.MapState and game.MapState.SwornHubGateId and game.IdExists({ Id = game.MapState.SwornHubGateId }) then
		return
	end

	game.LoadPackages({ Names = { "JarlUlsfark-SWORNConstructs_Challenges" } })

	-- Place on the line from the Silver/Scrying Pool (558210) to the Fear Shrine (589694),
	-- keeping the same 355-unit distance from the Fear Shrine.
	local gateId
	local hasShrine = game.IdExists({ Id = 589694 })
	local hasPool = game.IdExists({ Id = 558210 })
	if hasShrine and hasPool then
		local shrineLoc = game.GetLocation({ Id = 589694 })
		local poolLoc = game.GetLocation({ Id = 558210 })
		if shrineLoc and poolLoc then
			local dx = (poolLoc.X or 0) - (shrineLoc.X or 0)
			local dy = (poolLoc.Y or 0) - (shrineLoc.Y or 0)
			local len = math.sqrt(dx * dx + dy * dy)
			if len < 1 then
				len = 1
			end
			local ux = dx / len
			local uy = dy / len
			gateId = game.SpawnObstacle({
				Name = "SwornHubDescendingGate",
				Group = "FX_Terrain",
				DestinationId = 589694,
				OffsetX = ux * 355,
				OffsetY = uy * 355,
			})
		end
	elseif hasShrine then
		gateId = game.SpawnObstacle({
			Name = "SwornHubDescendingGate",
			Group = "FX_Terrain",
			DestinationId = 589694,
			OffsetX = -303,
			OffsetY = -185,
		})
	elseif hasPool then
		gateId = game.SpawnObstacle({
			Name = "SwornHubDescendingGate",
			Group = "FX_Terrain",
			DestinationId = 558210,
			OffsetX = 1019,
			OffsetY = 623,
		})
	end

	if not gateId or gateId <= 0 then
		return
	end

	local gateObj = {
		Name = "SwornHubDescendingGate",
		ObjectId = gateId,
		UseText = "UseSwornHubGate",
		InteractDistance = 160,
		UseSound = "/SFX/Menu Sounds/SecretDoorExitShimmer",
		OnUsedFunctionName = "UseSwornHubGate",
		OnUsedFunctionArgs = {
			StartingBiome = "R",
			StartingRoomName = "R_Opening01",
		},
	}
	game.SetupObstacle(gateObj)
	game.UseableOn({ Id = gateId })
	if game.MapState then
		game.MapState.SwornHubGateId = gateId
	end
end

if game.HubRoomData and game.HubRoomData.Hub_PreRun and game.HubRoomData.Hub_PreRun.StartUnthreadedEvents then
	table.insert(game.HubRoomData.Hub_PreRun.StartUnthreadedEvents, {
		FunctionName = "SwornSpawnHubDescendingGate",
	})
end
