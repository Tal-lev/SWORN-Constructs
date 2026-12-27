---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- SWORN Biome 1: Wirral Forest (R) & Pre-Run Hub Descending Gate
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

	local curBiome = (currentRun and currentRun.CurrentRoom and currentRun.CurrentRoom.RoomSetName) or "R"
	game.thread(game.DisplayInfoBanner, nil, {
		TitleText = "SwornRunClearTitle",
		SubtitleText = "Location_Biome" .. curBiome,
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
		currentRun.Hero.Mute = false
		game.thread(game.Kill, currentRun.Hero)
	end
	game.wait(0.15)
	game.FadeIn({ Duration = 0.5 })
end

-- -----------------------------------------------------------------------------
-- 1b. Native SWORN 4-Pedestal Shop (No Charon + Elevated Items on Pedestal Tops)
-- -----------------------------------------------------------------------------
if game.StoreData and game.StoreData.WorldShop then
	local swornShop = game.DeepCopyTable(game.StoreData.WorldShop)
	if swornShop.GroupsOf then
		table.insert(swornShop.GroupsOf, {
			WeightedList = true,
			Offers = 1,
			OptionsData = {
				{ Name = "MaxHealthDrop", Weight = 2.5 },
				{ Name = "RoomRewardHealDrop", Weight = 2.0 },
				{ Name = "ArmorBoost", Weight = 1.8 },
				{ Name = "MaxManaDrop", Weight = 1.5 },
				{ Name = "StackUpgrade", Cost = 100, Weight = 1.5, ReplaceRequirements = { NamedRequirements = { "StackUpgradeLegal" } } },
			},
		})
	end
	game.StoreData.SwornWorldShop = swornShop
end

local SWORN_SHOP_ROOMS = {
	R_Shop_01 = true,
	R_PreBoss_01 = true,
}

local SWORN_SHOP_TARGET_Z = 152

local function swornApplyPedestalZ(itemId)
	if not itemId or not game.IdExists({ Id = itemId }) then
		return
	end
	-- Disable gravity and lift physical ZLocation squarely ON TOP of the circular golden pedestal dish
	-- (still well below Interact.MaxZ = 230.0 so E BUY stays instant and price tags float cleanly above the item!)
	if game.IgnoreGravity then
		game.IgnoreGravity({ Id = itemId })
	end
	game.SetThingProperty({ Property = "Gravity", Value = 0, DestinationId = itemId })
	if game.AdjustZLocation then
		local curZLoc = (game.GetZLocation and game.GetZLocation({ Id = itemId })) or 0
		if math.abs(SWORN_SHOP_TARGET_Z - curZLoc) > 2 then
			game.AdjustZLocation({ Id = itemId, Distance = SWORN_SHOP_TARGET_Z - curZLoc, Duration = 0 })
		end
	end
	game.SetThingProperty({ Property = "Tallness", Value = 280, DestinationId = itemId })
	game.SetThingProperty({ Property = "SortBoundsScale", Value = 1.0, DestinationId = itemId })
end

function game.SwornElevateShopItem(itemId)
	swornApplyPedestalZ(itemId)
	-- Re-apply after initial spawn drop ticks in case CreateLoot/SpawnPresentation resets Gravity or ZLocation
	if game.thread and game.wait then
		game.thread(function()
			game.wait(0.05)
			swornApplyPedestalZ(itemId)
			game.wait(0.25)
			swornApplyPedestalZ(itemId)
		end)
	end
end

function game.SwornSetupWorldShop(source, args)
	if not source or source.StoreDataName == nil then
		return
	end
	-- Always ensure all 4 pedestal slots are generated from SwornWorldShop
	if game.StoreData and game.StoreData.SwornWorldShop then
		if source.Store == nil or source.Store.StoreOptions == nil or #source.Store.StoreOptions < 4 then
			source.Store = game.FillInShopOptions({ RoomName = source.Name, StoreData = game.StoreData.SwornWorldShop })
		end
	end
	-- Spawn 4 Hades II purchasable items directly on SWORN's 4 pedestals (NO Charon / NO Boat)
	game.SpawnStoreItemsInWorld(source, args or {})
	-- Safety-net: if any of the 4 LootPoint pedestals remained empty (e.g. ineligible boon/god on debug warp),
	-- stock it immediately with a guaranteed valid shop consumable so 4/4 pedestals are ALWAYS filled!
	local kitIds = game.GetIdsByType({ Name = "LootPoint" }) or {}
	table.sort(kitIds)
	local fallbacks = { "MaxHealthDrop", "ArmorBoost", "RoomRewardHealDrop", "MaxManaDrop" }
	local fbIdx = 1
	for _, kitId in ipairs(kitIds) do
		if not (game.MapState and game.MapState.RewardPointsUsed and game.MapState.RewardPointsUsed[kitId]) then
			local fbName = fallbacks[((fbIdx - 1) % #fallbacks) + 1]
			fbIdx = fbIdx + 1
			local extra = game.SpawnStoreItemInWorld({ Name = fbName, Type = "Consumable" }, kitId)
			if extra and extra.ObjectId then
				game.SwornElevateShopItem(extra.ObjectId)
			end
		end
	end
	if source.Store and source.Store.SpawnedStoreItems then
		for _, item in pairs(source.Store.SpawnedStoreItems) do
			if item and item.ObjectId then
				game.SwornElevateShopItem(item.ObjectId)
			end
		end
	end
	if game.SwornActivatePracticeDummy then
		game.SwornActivatePracticeDummy(source, { Id = 900164 })
	end
end

modutil.mod.Path.Wrap("SpawnStoreItemInWorld", function(base, itemData, kitId)
	local spawned = base(itemData, kitId)
	local curRoom = game.CurrentRun and game.CurrentRun.CurrentRoom
	if spawned and spawned.ObjectId and curRoom and SWORN_SHOP_ROOMS[curRoom.Name] then
		game.SwornElevateShopItem(spawned.ObjectId)
	end
	return spawned
end)

-- -----------------------------------------------------------------------------
-- 4. RoomSetData Builders for Biomes R -> S -> T -> U (F Map Replacements)
-- -----------------------------------------------------------------------------
local SWORN_BIOME_META = {
	R = {
		Icon = "GUI\\Screens\\BountyBoard\\Biome_Erebus",
		BannerIn = "InfoBannerErebusIn",
		BannerOut = "InfoBannerErebusOut",
		NextBiome = nil,
		PreBossDepth = 7,
		BossForcedReward = "MixerFBossDrop",
		BossEncounters = { "BossSwornSirGawain", "BossSwornLadyKay" },
		Minibosses = {
			MiniBoss01 = "MiniBossSwornQuestingBeast",
			MiniBoss02 = "MiniBossSwornTreantScourge",
		},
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

	-- Opening / Intro Room (Native SWORN Kingswood - Intro -> R_Intro_01)
	if biome == "R" then
		set["R_Intro_01"] = {
			InheritFrom = { baseName, "BiomeStartRoom" },
			-- Native SWORN map: no SwornTemplateMap so Hades II loads Content\Maps\R_Intro_01.map_text + bin\R_Intro_01.thing_bin
			Starting = true,
			LegalEncounters = { "OpeningGeneratedR" },
			RemoveTimerBlock = "InterBiome",
			ForcedRewardStore = "RunProgress",
			EligibleRewards = { "Boon" },
			IneligibleRewards = game.RewardSets and game.RewardSets.OpeningRoomBans or { "Money", "RoomRewardMaxHealthDrop" },
			SpawnRewardOnId = 900101,
			BlockRunProgressUI = true,
			TeleportCatFamiliarOnEncounterStart = true,
			DistanceTriggersPostCombatReload = true,
			MaxAppearancesThisBiome = 1,
			EntranceFunctionName = "RoomEntranceMaterialize",
			EntranceFunctionArgs = { HeroGoalAngle = 45, ZoomStartFraction = 0.65 },
			EntranceDirection = "Right",
			ZoomFraction = 0.82,
			FlipHorizontalChance = 0.0,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
			StartUnthreadedEvents = {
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

	-- Native SWORN Wirral Combat Chambers (Kingswood - Barracks -> R_Combat_01, Kingswood - Dodgeball -> R_Combat_02)
	if biome == "R" then
		set["R_Combat_01"] = {
			InheritFrom = { baseName },
			-- Native SWORN map: no SwornTemplateMap so Hades II loads Content\Maps\R_Combat_01.map_text + bin\R_Combat_01.thing_bin
			EntranceDirection = "LeftRight",
			ZoomFraction = 0.80,
			FlipHorizontalChance = 0.0,
			SpawnRewardOnId = 900101,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		}
		set["R_Combat_02"] = {
			InheritFrom = { baseName },
			-- Native SWORN map: no SwornTemplateMap so Hades II loads Content\Maps\R_Combat_02.map_text + bin\R_Combat_02.thing_bin
			EntranceDirection = "LeftRight",
			ZoomFraction = 0.82,
			FlipHorizontalChance = 0.0,
			SpawnRewardOnId = 900101,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		}
		set["R_Combat_03"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Dragon Bones): loads Content\Maps\R_Combat_03.map_text + bin\R_Combat_03.thing_bin
			EntranceDirection = "LeftRight",
			ZoomFraction = 0.80,
			FlipHorizontalChance = 0.0,
			SpawnRewardOnId = 900101,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		}
		set["R_Combat_04"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Figure 8): loads Content\Maps\R_Combat_04.map_text + bin\R_Combat_04.thing_bin
			EntranceDirection = "LeftRight",
			ZoomFraction = 0.78,
			FlipHorizontalChance = 0.0,
			SpawnRewardOnId = 900101,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		}
		set["R_Combat_05"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Floodgates): loads Content\Maps\R_Combat_05.map_text + bin\R_Combat_05.thing_bin
			EntranceDirection = "LeftRight",
			ZoomFraction = 0.78,
			FlipHorizontalChance = 0.0,
			SpawnRewardOnId = 900101,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		}
		set["R_Combat_06"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Island): loads Content\Maps\R_Combat_06.map_text + bin\R_Combat_06.thing_bin
			EntranceDirection = "LeftRight",
			ZoomFraction = 0.78,
			FlipHorizontalChance = 0.0,
			SpawnRewardOnId = 900101,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		}
		set["R_Combat_07"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Narrows): loads Content\Maps\R_Combat_07.map_text + bin\R_Combat_07.thing_bin
			EntranceDirection = "LeftRight",
			ZoomFraction = 0.80,
			FlipHorizontalChance = 0.0,
			SpawnRewardOnId = 900101,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		}
		set["R_Combat_08"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Nexus): loads Content\Maps\R_Combat_08.map_text + bin\R_Combat_08.thing_bin
			EntranceDirection = "LeftRight",
			ZoomFraction = 0.76,
			FlipHorizontalChance = 0.0,
			SpawnRewardOnId = 900101,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		}
		set["R_Combat_09"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Nook): loads Content\Maps\R_Combat_09.map_text + bin\R_Combat_09.thing_bin
			EntranceDirection = "LeftRight",
			ZoomFraction = 0.78,
			FlipHorizontalChance = 0.0,
			SpawnRewardOnId = 900101,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		}
		set["R_Combat_10"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Overlook): loads Content\Maps\R_Combat_10.map_text + bin\R_Combat_10.thing_bin
			EntranceDirection = "LeftRight",
			ZoomFraction = 0.76,
			FlipHorizontalChance = 0.0,
			SpawnRewardOnId = 900101,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		}
		set["R_Combat_11"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Pit): loads Content\Maps\R_Combat_11.map_text + bin\R_Combat_11.thing_bin
			EntranceDirection = "LeftRight",
			ZoomFraction = 0.80,
			FlipHorizontalChance = 0.0,
			SpawnRewardOnId = 900101,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		}
		set["R_Combat_12"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Plus): loads Content\Maps\R_Combat_12.map_text + bin\R_Combat_12.thing_bin
			EntranceDirection = "LeftRight",
			ZoomFraction = 0.78,
			FlipHorizontalChance = 0.0,
			SpawnRewardOnId = 900101,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		}
		set["R_Combat_13"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Three Halls): loads Content\Maps\R_Combat_13.map_text + bin\R_Combat_13.thing_bin
			EntranceDirection = "LeftRight",
			ZoomFraction = 0.78,
			FlipHorizontalChance = 0.0,
			SpawnRewardOnId = 900101,
			LegalEncounters = defaultEncounters,
			GameStateRequirements = {},
			MaxAppearancesThisBiome = 1,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		}
	end

	-- Template Combat Chambers for future unported biomes only (Wirral biome "R" uses 100% native SWORN R_Combat_01..R_Combat_13)
	if biome ~= "R" then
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
	end

	-- Miniboss Chambers (Native SWORN Kingswood - Questing Beast Arena -> R_MiniBoss_01, Kingswood - Bane Of Crows Arena -> R_MiniBoss_02)
	if biome == "R" and meta.Minibosses then
		local nativeMbSpecs = {
			{ name = "R_MiniBoss_01", enc = meta.Minibosses.MiniBoss01, other = "R_MiniBoss_02" },
			{ name = "R_MiniBoss_02", enc = meta.Minibosses.MiniBoss02, other = "R_MiniBoss_01" },
		}
		for _, mb in ipairs(nativeMbSpecs) do
			set[mb.name] = {
				InheritFrom = { baseName },
				-- Native SWORN map: no SwornTemplateMap so Hades II loads Content\Maps\<Room>.map_text + bin\<Room>.thing_bin
				RewardPreviewIcon = "RoomRewardSubIcon_Miniboss",
				HasFishingPoint = false,
				SecretSpawnChance = 0.0,
				FlipHorizontalChance = 0.0,
				ZoomFraction = 0.78,
				SpawnRewardOnId = 900101,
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
				SwornMapPackages = {
					"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				},
				LoadPackages = {
					"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
					"JarlUlsfark-SWORNConstructs_Challenges",
					"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
				},
				GameStateRequirements = {
					{
						Path = { "CurrentRun", "RoomsEntered" },
						HasNone = { mb.other },
					},
				},
				StartUnthreadedEvents = {},
			}
		end
	elseif meta.Minibosses then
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

	-- Mid-Biome SWORN Shop (Native SWORN Kingswood - Mini Boss Shop -> R_Shop_01 with 4 Pedestals, No Charon)
	if biome == "R" then
		set["R_Shop_01"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Mini Boss Shop): loads Content\Maps\R_Shop_01.map_text + bin\R_Shop_01.thing_bin
			MaxCreationsThisRun = 1,
			ForceAtBiomeDepthMin = 3,
			ForceAtBiomeDepthMax = 5,
			MaxAppearancesThisBiome = 1,
			LegalEncounters = { "Shop" },
			ForcedReward = "Shop",
			StoreDataName = "SwornWorldShop",
			StartUnthreadedEvents = {
				{ FunctionName = "SwornSetupWorldShop", Args = {} },
				{ FunctionName = "SwornActivatePracticeDummy", Args = { Id = 900164 } },
			},
			SpawnRewardOnId = 900101,
			DisableRewardMagnetisim = true,
			NoReroll = true,
			SecretSpawnChance = 0.0,
			FlipHorizontalChance = 0.0,
			ZoomFraction = 0.80,
			EntranceDirection = "LeftRight",
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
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
	else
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
	end

	-- Pre-Boss SWORN Shop (Native SWORN Kingswood - Boss Shop -> R_PreBoss_01 linking to R_Boss_01 [Sir Gawain] or R_Boss_02 [Lady Kay], No Charon)
	local bossRoomName = biome .. "_Boss01"
	if biome == "R" then
		set["R_PreBoss_01"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Boss Shop): loads Content\Maps\R_PreBoss_01.map_text + bin\R_PreBoss_01.thing_bin
			LinkedRooms = { "R_Boss_01", "R_Boss_02" },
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
			StoreDataName = "SwornWorldShop",
			StartUnthreadedEvents = {
				{ FunctionName = "SwornSetupWorldShop", Args = {} },
				{ FunctionName = "SwornActivatePracticeDummy", Args = { Id = 900164 } },
			},
			ForcedRewardStore = "RunProgress",
			IneligibleRewards = { "Devotion", "RoomMoneyDrop" },
			SpawnRewardOnId = 900101,
			DisableRewardMagnetisim = true,
			NoReroll = true,
			FlipHorizontalChance = 0.0,
			ZoomFraction = 0.80,
			EntranceDirection = "LeftRight",
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
			GameStateRequirements = {},
		}
	else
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
	end

	-- Biome Boss Chamber(s)
	local postBossName = (biome == "R") and "R_PostBoss_01" or (meta.NextBiome and (biome .. "_PostBoss01") or nil)
	if biome == "R" then
		-- Native SWORN Kingswood - Gawain Arena Final -> R_Boss_01 (Sir Gawain boss arena)
		set["R_Boss_01"] = {
			InheritFrom = { baseName },
			-- Native SWORN map: no SwornTemplateMap so Hades II loads Content\Maps\R_Boss_01.map_text + bin\R_Boss_01.thing_bin
			RequiresLinked = true,
			LinkedRoom = postBossName,
			RewardPreviewIcon = "RoomRewardSubIcon_Boss",
			ExitPreviewAnim = "ExitDownPreview",
			LegalEncounters = { "BossSwornSirGawain" },
			ForcedReward = meta.BossForcedReward,
			SpawnRewardOnId = 900101,
			SkipTimedDropResourceInDream = true,
			CanSpawnDreamReward = true,
			IgnoreForRewardStoreCount = true,
			NoReroll = true,
			SecretSpawnChance = 0.0,
			HasFishingPoint = false,
			ResetBinksOnEnter = true,
			ResetBinksOnExit = true,
			EntranceFunctionName = "RoomEntranceBoss",
			EntranceFunctionArgs = { BossType = "Sworn_SirGawain", EnterWait = 0.75, DreamEnterWait = 0.75, DreamIntroSequenceDuration = 1.4 },
			IntroSequenceDuration = 1.8,
			BlockCameraReattach = true,
			EntranceDirection = "Right",
			ZoomFraction = 0.78,
			FlipHorizontalChance = 0.0,
			MusicSection = 2,
			MusicActiveStems = { "Guitar", "Bass", "Drums" },
			EndMusicOnCombatOver = 20,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_BossGawain",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
			StartUnthreadedEvents = {},
			UnthreadedEvents = {
				{
					FunctionName = "SwornBossRoomIntro",
					Args = { BossType = "Sworn_SirGawain" },
				},
			},
			GameStateRequirements = {
				NamedRequirementsFalse = { "BossDifficultyActive" },
			},
		}
		-- Native SWORN Kingswood - Lady Kay Arena Final -> R_Boss_02 (Lady Kay rose garden boss arena)
		set["R_Boss_02"] = {
			InheritFrom = { baseName },
			-- Native SWORN map: no SwornTemplateMap so Hades II loads Content\Maps\R_Boss_02.map_text + bin\R_Boss_02.thing_bin
			RequiresLinked = true,
			LinkedRoom = postBossName,
			RewardPreviewIcon = "RoomRewardSubIcon_Boss",
			ExitPreviewAnim = "ExitDownPreview",
			LegalEncounters = { "BossSwornLadyKay" },
			ForcedReward = meta.BossForcedReward,
			SpawnRewardOnId = 900101,
			SkipTimedDropResourceInDream = true,
			CanSpawnDreamReward = true,
			IgnoreForRewardStoreCount = true,
			NoReroll = true,
			SecretSpawnChance = 0.0,
			HasFishingPoint = false,
			ResetBinksOnEnter = true,
			ResetBinksOnExit = true,
			EntranceFunctionName = "RoomEntranceBoss",
			EntranceFunctionArgs = { BossType = "Sworn_LadyKay", EnterWait = 0.75, DreamEnterWait = 0.75, DreamIntroSequenceDuration = 1.4 },
			IntroSequenceDuration = 1.8,
			BlockCameraReattach = true,
			EntranceDirection = "Right",
			ZoomFraction = 0.78,
			FlipHorizontalChance = 0.0,
			MusicSection = 2,
			MusicActiveStems = { "Guitar", "Bass", "Drums" },
			EndMusicOnCombatOver = 20,
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_BossLadyKay",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
			StartUnthreadedEvents = {},
			UnthreadedEvents = {
				{
					FunctionName = "SwornBossRoomIntro",
					Args = { BossType = "Sworn_LadyKay" },
				},
			},
			GameStateRequirements = {
				NamedRequirements = { "BossDifficultyActive" },
			},
		}
	else
		-- Template Biome Boss Chamber for future biomes
		set[bossRoomName] = {
			InheritFrom = { baseName },
			SwornTemplateMap = "F_Boss01",
			RequiresLinked = true,
			LinkedRoom = postBossName,
			ExitFunctionName = (meta.NextBiome == nil) and "SwornCamelotVictoryExit" or nil,
			SkipLoadNextMap = (meta.NextBiome == nil) or nil,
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
			EntranceFunctionName = "RoomEntranceBoss",
			EntranceFunctionArgs = { BossType = "Sworn_LadyKay", EnterWait = 0.75, DreamEnterWait = 0.75, DreamIntroSequenceDuration = 1.4 },
			IntroSequenceDuration = 1.8,
			BlockCameraReattach = true,
			ZoomFraction = 0.80,
			FlipHorizontalChance = 0.0,
			MusicSection = 2,
			MusicActiveStems = { "Guitar", "Bass", "Drums" },
			EndMusicOnCombatOver = 20,
			StartUnthreadedEvents = {
				{ FunctionName = "SwornCleanupTemplateMapUnits" },
			},
			UnthreadedEvents = {
				{
					FunctionName = "SwornBossRoomIntro",
					Args = { BossType = "Sworn_LadyKay" },
				},
			},
			GameStateRequirements = {},
		}
	end

	-- Post-Boss Recovery / Rest Room (Native SWORN Kingswood - Wirral Rest -> R_PostBoss_01 with SWORN Healing Fountain + GiftRack!)
	if biome == "R" then
		set["R_PostBoss_01"] = {
			InheritFrom = { baseName },
			-- Native SWORN map (Kingswood - Wirral Rest): loads Content\Maps\R_PostBoss_01.map_text + bin\R_PostBoss_01.thing_bin
			RequiresLinked = true,
			NextRoomSet = meta.NextBiome and { meta.NextBiome } or nil,
			PredeterminedDoorRooms = (meta.NextBiome == nil) and { [900110] = "R_PostBoss_01" } or nil,
			HideRewardPreview = (meta.NextBiome == nil) or nil,
			ExitFunctionName = (meta.NextBiome == nil) and "SwornCamelotVictoryExit" or nil,
			SkipLoadNextMap = (meta.NextBiome == nil) or nil,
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
			ObstacleData = {
				[900160] = {
					Template = "Sworn_Kingswood_HealthFountain",
					Activate = true,
					SetupGameStateRequirements = {},
				},
				[900161] = {
					Template = "GiftRack",
					Activate = true,
					SetupGameStateRequirements = {
						{
							PathTrue = { "GameState", "WorldUpgrades", "WorldUpgradePostBossGiftRack" },
						},
					},
				},
				[900162] = {
					Template = "Sworn_Kingswood_AltarOfExchange",
					Activate = true,
					SetupGameStateRequirements = {},
				},
			},
			SwornMapPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			},
			LoadPackages = {
				"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
				"JarlUlsfark-SWORNConstructs_Challenges",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
			StartUnthreadedEvents = {
				{ FunctionName = "SwornActivatePracticeDummy", Args = { Id = 900164 } },
			},
			GameStateRequirements = {},
		}
	elseif meta.NextBiome and postBossName then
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
	R = { key = "BiomeSwornWirralIcon", path = "JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons\\Icon-BiomeSwornR" },
}
local SWORN_DREAM_BOSS_MAP = {
	R = { Encounter = "BossSwornSirGawain", OnlyRequireSeen = true },
}
for _, biome in ipairs({ "R" }) do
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
for _, biome in ipairs({ "R" }) do
	local baseData = game.RoomSetData[biome]["Base" .. biome]
	if baseData then
		game.ProcessDataInheritance(baseData, game.RoomData)
		baseData.ZoomFractionOriginal = baseData.ZoomFraction
		baseData.LoadPackages = baseData.LoadPackages or {}
		if not game.Contains(baseData.LoadPackages, "JarlUlsfark-SWORNConstructs_Challenges") then
			table.insert(baseData.LoadPackages, "JarlUlsfark-SWORNConstructs_Challenges")
		end
		if not game.Contains(baseData.LoadPackages, "JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons") then
			table.insert(baseData.LoadPackages, "JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons")
		end
	end
end

for _, biome in ipairs({ "R" }) do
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
		if rd and rd.SwornMapPackages then
			game.LoadPackages({ Names = rd.SwornMapPackages })
		end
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
function game.SwornDebugLoadRoom(roomName)
	roomName = roomName or "R_Intro_01"
	local rd = game.RoomData and game.RoomData[roomName]
	if not rd then
		print("[JarlUlsfark-SWORNConstructs] Unknown room: " .. tostring(roomName))
		return false
	end
	game.ForceNextRoom = roomName
	if rd.LegalEncounters and #rd.LegalEncounters == 1 then
		game.ForceNextEncounter = rd.LegalEncounters[1]
	end
	if game.CurrentRun and game.LeaveRoom then
		if roomName == "R_PreBoss_01" or roomName == "R_Boss_01" or roomName == "R_Boss_02" then
			game.CurrentRun.BiomeDepthCache = math.max(game.CurrentRun.BiomeDepthCache or 0, 7)
		elseif roomName == "R_Shop_01" or roomName == "R_MiniBoss_01" or roomName == "R_MiniBoss_02" then
			game.CurrentRun.BiomeDepthCache = math.max(game.CurrentRun.BiomeDepthCache or 0, 4)
		end
		local fakeDoor = { Room = game.CreateRoom(rd) }
		game.thread(game.LeaveRoom, game.CurrentRun, fakeDoor)
	end
	return true
end

function game.UseSwornHubGate(usee, args)
	game.PlaySound({ Name = "/SFX/Menu Sounds/SecretDoorExitShimmer", Id = usee and usee.ObjectId })
	game.UseEscapeDoor(usee, {
		StartingBiome = "R",
		StartingRoomName = "R_Intro_01",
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
			StartingRoomName = "R_Intro_01",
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
