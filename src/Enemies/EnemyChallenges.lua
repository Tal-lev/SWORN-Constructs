---@meta _
---@diagnostic disable: lowercase-global

-- SWORN Challenge / Special Encounters & Associated Mechanics
-- 1. Enemy Cocoons (Crystal Spawners -> destroy for 1 Meta Currency [Ash/Bone], or hatches after delay)
-- 2. Collection of Holy Water (Luna Blossom -> collect short-lived Sacred Water drops & deliver to center while fending off waves)
-- 3. Elite Captain Hunt (Defeat the Elite Captain while reinforcements continuously spawn until the Elite dies)
-- 4. Area Capture (Stand in sequential channeling zones to 100% while fighting infinite waves)
-- 5. Destroy Every Beacon (Destroy pulsing Crystal Beacons spawning defenders)
-- 6. Onslaught / Survival (Survive timed enemy onslaughts earning Gold & meta drops per kill)
-- 7. Treasure / Loot Goblin Hunt (Hunt fleeing Treasure Goblin before it escapes via portal)
-- Obstacles and HelpText entries live in data\Hell2Modding-SJSON\.

-- =============================================================================
-- 1. ConsumableData, ObstacleData, ObjectiveData & ObjectiveSetData
-- =============================================================================
if game.ConsumableData then
	game.OverwriteTableKeys(game.ConsumableData, {
		Sworn_ChallengeAshDrop = {
			InheritFrom = { "BaseResource" },
			SpawnSound = "/SFX/AshRewardDrop",
			ConsumeSound = "/SFX/AshRewardPickup",
			ConsumeFx = "ItemConsumeFx",
			CanDuplicate = false,
			LastRewardEligible = false,
			NPCDrop = true,
			Icon = "MetaCardPointsCommonDrop",
			IconPath = game.ResourceData and game.ResourceData.MetaCardPointsCommon and game.ResourceData.MetaCardPointsCommon.IconPath,
			TextIconPath = game.ResourceData and game.ResourceData.MetaCardPointsCommon and game.ResourceData.MetaCardPointsCommon.TextIconPath,
			AddResources = {
				MetaCardPointsCommon = 1,
			},
		},
		Sworn_ChallengeBoneDrop = {
			InheritFrom = { "BaseResource" },
			SpawnSound = "/SFX/BoneRewardDrop",
			ConsumeSound = "/SFX/BoneRewardPickup",
			ConsumeFx = "ItemConsumeFx",
			CanDuplicate = false,
			LastRewardEligible = false,
			NPCDrop = true,
			Icon = "MetaCurrencyDrop",
			IconPath = game.ResourceData and game.ResourceData.MetaCurrency and game.ResourceData.MetaCurrency.IconPath,
			TextIconPath = game.ResourceData and game.ResourceData.MetaCurrency and game.ResourceData.MetaCurrency.TextIconPath,
			AddResources = {
				MetaCurrency = 1,
			},
		},
		Sworn_GoblinGoldDrop = {
			InheritFrom = { "RoomMoneyDrop" },
			CanDuplicate = false,
			LastRewardEligible = false,
			BlockExitText = "nil",
			OnSpawnVoiceLines = "nil",
			DropMoney = 100,
		},
	})
	for _, cname in ipairs({ "Sworn_ChallengeAshDrop", "Sworn_ChallengeBoneDrop", "Sworn_GoblinGoldDrop" }) do
		if game.ConsumableData[cname] and game.ConsumableData[cname].InheritFrom then
			game.ProcessDataInheritance(game.ConsumableData[cname], game.ConsumableData)
		end
	end
end

if game.ObstacleData then
	game.OverwriteTableKeys(game.ObstacleData, {
		Sworn_LunaDrop = {
			UseText = "UseSwornLunaDrop",
			OnUsedFunctionName = "SwornOnLunaDropUsed",
			InteractDistance = 175,
			BlocksLootInteraction = false,
		},
		Sworn_LunaBlossomPlant = {
			UseText = "UseSwornLunaBlossom",
			OnUsedFunctionName = "SwornOnLunaBlossomUsed",
			InteractDistance = 215,
			BlocksLootInteraction = false,
		},
	})
end

if game.ObjectiveData and game.ObjectiveSetData then
	game.OverwriteTableKeys(game.ObjectiveData, {
		SwornObj_Cocoons = { Name = "SwornObj_Cocoons", Description = "Objective_SwornCocoons", LuaKey = "SwornCocoonsRemaining", StartingLuaValue = 18 },
		SwornObj_LunaBlossom = { Name = "SwornObj_LunaBlossom", Description = "Objective_SwornLunaBlossom", LuaKey = "TempTextData", StartingLuaValue = { Done = 0, Total = 4 } },
		SwornObj_EliteHunt = { Name = "SwornObj_EliteHunt", Description = "Objective_SwornEliteHunt", LuaKey = "TempTextData", StartingLuaValue = { TargetName = "Elite Captain" } },
		SwornObj_AreaCapture = { Name = "SwornObj_AreaCapture", Description = "Objective_SwornAreaCapture", LuaKey = "TempTextData", StartingLuaValue = { Zone = 1, Total = 3, Progress = 0 } },
		SwornObj_DestroyBeacons = { Name = "SwornObj_DestroyBeacons", Description = "Objective_SwornDestroyBeacons", LuaKey = "TempTextData", StartingLuaValue = { Done = 0, Total = 3 } },
		SwornObj_Onslaught = { Name = "SwornObj_Onslaught", Description = "Objective_SwornOnslaught", LuaKey = "TempTextData", StartingLuaValue = { Seconds = 30 } },
		SwornObj_LootGoblin = { Name = "SwornObj_LootGoblin", Description = "Objective_SwornLootGoblin", LuaKey = "TempTextData", StartingLuaValue = { Seconds = 25 } },
	})

	for _, objKey in ipairs({
		"SwornObj_Cocoons",
		"SwornObj_LunaBlossom",
		"SwornObj_EliteHunt",
		"SwornObj_AreaCapture",
		"SwornObj_DestroyBeacons",
		"SwornObj_Onslaught",
		"SwornObj_LootGoblin",
	}) do
		game.ObjectiveSetData[objKey] = {
			Name = objKey,
			ManualActivationOnly = true,
			OverrideExistingObjective = true,
			AllowRepeat = true,
			Objectives = { { objKey } },
		}
	end
end

-- =============================================================================
-- 4. Biome Config & Shared Challenge Helpers
-- =============================================================================
local SWORN_CHALLENGE_CFG = {
	R = {
		MinorPool = { "Sworn_AxeThrower", "Sworn_Boar", "Sworn_HammerMob", "Sworn_Mortoad", "Sworn_Snake" },
		ElitePool = { "Sworn_MajorAxeThrower", "Sworn_MajorBoar", "Sworn_MajorHammerMob", "Sworn_MajorMortoad" },
		CocoonCount = 15,
		CocoonHp = 190,
		CocoonHatchDelay = 6.0,
		DropsRequired = 4,
		ZonesTotal = 3,
		BeaconsTotal = 3,
		BeaconHp = 520,
		OnslaughtDuration = 30,
		GoblinHp = 1250,
		SpawnCap = 5,
		SpawnInterval = 3.2,
		MetaBonus = 3,
	},
	S = {
		MinorPool = { "Sworn_BombCaster", "Sworn_GooMortar", "Sworn_Mosquito", "Sworn_Zombie", "Sworn_Berserker", "Sworn_Scarecrow", "Sworn_Pouncer" },
		ElitePool = { "Sworn_MajorBombCaster", "Sworn_MajorGooMortar", "Sworn_MajorMosquito", "Sworn_MajorZombie", "Sworn_MajorBerserker" },
		CocoonCount = 16,
		CocoonHp = 240,
		CocoonHatchDelay = 5.5,
		DropsRequired = 4,
		ZonesTotal = 3,
		BeaconsTotal = 3,
		BeaconHp = 680,
		OnslaughtDuration = 32,
		GoblinHp = 1650,
		SpawnCap = 6,
		SpawnInterval = 2.9,
		MetaBonus = 4,
	},
	T = {
		MinorPool = { "Sworn_Abomination", "Sworn_BeamShooter", "Sworn_OceanBiter", "Sworn_WaveWaller", "Sworn_SwooperGull", "Sworn_HarpoonShooter", "Sworn_InkSpitter", "Sworn_IslandMortar" },
		ElitePool = { "Sworn_MajorAbomination", "Sworn_MajorBeamShooter", "Sworn_MajorOceanBiter", "Sworn_MajorWaveWaller" },
		CocoonCount = 18,
		CocoonHp = 290,
		CocoonHatchDelay = 5.2,
		DropsRequired = 5,
		ZonesTotal = 3,
		BeaconsTotal = 4,
		BeaconHp = 820,
		OnslaughtDuration = 35,
		GoblinHp = 2100,
		SpawnCap = 6,
		SpawnInterval = 2.6,
		MetaBonus = 5,
	},
	U = {
		MinorPool = { "Sworn_SwordKnight", "Sworn_HammerKnight", "Sworn_BowKnight", "Sworn_MageKnight" },
		ElitePool = { "Sworn_HammerKnight", "Sworn_SwordKnight", "Sworn_MageKnight" },
		CocoonCount = 20,
		CocoonHp = 330,
		CocoonHatchDelay = 5.0,
		DropsRequired = 5,
		ZonesTotal = 3,
		BeaconsTotal = 4,
		BeaconHp = 950,
		OnslaughtDuration = 35,
		GoblinHp = 2450,
		SpawnCap = 6,
		SpawnInterval = 2.4,
		MetaBonus = 6,
	},
}

local function get_biome_cfg(encounter)
	local b = encounter and encounter.SwornBiome
	if not b and game.CurrentRun and game.CurrentRun.CurrentRoom then
		b = game.CurrentRun.CurrentRoom.RoomSetName
	end
	return SWORN_CHALLENGE_CFG[b] or SWORN_CHALLENGE_CFG.R
end

local function ensure_challenge_pkg()
	game.LoadPackages({ Names = { "JarlUlsfark-SWORNConstructs_Challenges" } })
end

local function get_spawn_points()
	local pts = {}
	for _, typeName in ipairs({ "EnemyPoint", "EnemyPointMelee", "EnemyPointRanged" }) do
		local ids = game.GetIdsByType({ Name = typeName })
		if ids then
			for _, id in ipairs(ids) do
				if not game.Contains(pts, id) then
					table.insert(pts, id)
				end
			end
		end
	end
	if #pts == 0 and game.CurrentRun and game.CurrentRun.Hero then
		table.insert(pts, game.CurrentRun.Hero.ObjectId)
	end
	return pts
end

local function pick_distant_point(pts, refId, minDist)
	if not pts or #pts == 0 then
		return refId
	end
	local candidates = {}
	for _, id in ipairs(pts) do
		local d = game.GetDistance({ Id = refId, DestinationId = id })
		if d >= (minDist or 260) then
			table.insert(candidates, id)
		end
	end
	if #candidates > 0 then
		return game.GetRandomValue(candidates)
	end
	return game.GetRandomValue(pts)
end

local function pick_center_point(pts, heroId)
	if not pts or #pts == 0 then
		return heroId
	end
	local sumX, sumY = 0, 0
	for _, id in ipairs(pts) do
		local loc = game.GetLocation({ Id = id })
		if loc then
			sumX = sumX + (loc.X or 0)
			sumY = sumY + (loc.Y or 0)
		end
	end
	local cx, cy = sumX / #pts, sumY / #pts
	local bestId, bestD = pts[1], 999999
	for _, id in ipairs(pts) do
		local loc = game.GetLocation({ Id = id })
		if loc then
			local d = ((loc.X - cx) ^ 2 + (loc.Y - cy) ^ 2)
			if d < bestD then
				bestD = d
				bestId = id
			end
		end
	end
	return bestId
end

local function count_alive_challenge_enemies(encounter)
	local count = 0
	if not encounter or not encounter.ActiveSpawns then
		return 0
	end
	for id, _ in pairs(encounter.ActiveSpawns) do
		local e = game.ActiveEnemies and game.ActiveEnemies[id]
		if e and not e.IsDead then
			count = count + 1
		end
	end
	return count
end

local function spawn_challenge_enemy(encounter, enemyName, destId, overrides, preSpawn)
	local baseData = game.EnemyData and game.EnemyData[enemyName]
	if not baseData then
		return nil
	end
	local newEnemy = game.DeepCopyTable(baseData)
	if overrides then
		game.OverwriteTableKeys(newEnemy, overrides)
	end
	newEnemy.ObjectId = game.SpawnUnit({
		Name = enemyName,
		Group = "Standing",
		DestinationId = destId,
	})
	if not newEnemy.ObjectId or newEnemy.ObjectId <= 0 then
		return nil
	end
	newEnemy.Encounter = encounter
	newEnemy.StartAggroed = true
	newEnemy.BlockRespawnShrineUpgrade = true
	encounter.ActiveSpawns = encounter.ActiveSpawns or {}
	encounter.ActiveSpawns[newEnemy.ObjectId] = true
	game.RequiredKillEnemies[newEnemy.ObjectId] = newEnemy
	game.SetupUnit(newEnemy, game.CurrentRun, {
		SkipPresentation = (preSpawn == true),
		IgnoreActivateVerticalForce = true,
	})
	return newEnemy
end

function game.SwornPreSpawnChallengeGuards(encounter, args)
	if not encounter or encounter.SpawnsSkipped or encounter.SwornPreSpawnedGuards then
		return
	end
	encounter.SwornPreSpawnedGuards = true
	local cfg = get_biome_cfg(encounter)
	local pts = get_spawn_points()
	if not pts or #pts == 0 then
		return
	end
	local heroId = (game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId) or pts[1]
	local count = (args and args.Count) or 2
	local usedPts = {}
	for _ = 1, count do
		local pt = pick_distant_point(pts, heroId, 320)
		local attempts = 0
		while game.Contains(usedPts, pt) and attempts < 8 do
			pt = game.GetRandomValue(pts)
			attempts = attempts + 1
		end
		table.insert(usedPts, pt)
		local gName = game.GetRandomValue(cfg.MinorPool)
		if gName then
			spawn_challenge_enemy(encounter, gName, pt, nil, true)
		end
	end
end

local function spawn_single_meta_drop(destId, forceType)
	if not destId or destId <= 0 then
		return
	end
	local dropName = forceType
	if not dropName then
		dropName = game.RandomChance(0.5) and "Sworn_ChallengeAshDrop" or "Sworn_ChallengeBoneDrop"
	end
	local dropId = game.SpawnObstacle({
		Name = dropName,
		DestinationId = destId,
		Group = "Standing",
		OffsetX = game.RandomInt(-32, 32),
		OffsetY = game.RandomInt(-24, 24),
	})
	if dropId and dropId > 0 then
		game.CreateConsumableItem(dropId, dropName, 0)
		game.ApplyUpwardForce({ Id = dropId, Speed = game.RandomFloat(460, 620) })
		game.ApplyForce({ Id = dropId, Speed = game.RandomFloat(90, 210), Angle = game.RandomFloat(0, 360), SelfApplied = true })
	end
end

local function grant_bonus_meta_drops(destId, count)
	for i = 1, (count or 1) do
		local kind = (i % 2 == 1) and "Sworn_ChallengeAshDrop" or "Sworn_ChallengeBoneDrop"
		spawn_single_meta_drop(destId, kind)
	end
end

local function safe_wipe_challenge_enemies(encounter)
	if not game.RequiredKillEnemies then
		return
	end
	local snapshot = game.ShallowCopyTable(game.RequiredKillEnemies)
	for id, enemy in pairs(snapshot) do
		if enemy and not enemy.IsDead then
			enemy.MoneyDropOnDeath = nil
			enemy.MetaPointDropOnDeath = nil
			enemy.SwornHatched = true
			enemy.SwornChallengeWiped = true
			game.thread(game.Kill, enemy, { BlockLoot = true, SkipDeathWeapons = true, Silent = true })
		end
	end
end

local function show_floating_text(targetId, textStr, color)
	if not targetId or targetId <= 0 then
		return
	end
	game.thread(game.InCombatTextArgs, {
		TargetId = targetId,
		Text = textStr,
		Duration = 1.0,
		OffsetY = -85,
		Color = color or game.Color.White,
	})
end

local function start_ambient_wave_loop(encounter, cfg, maxConcurrent, intervalOverride)
	local pts = get_spawn_points()
	local interval = intervalOverride or cfg.SpawnInterval or 3.0
	local cap = maxConcurrent or cfg.SpawnCap or 5
	while encounter.SwornChallengeActive do
		local alive = count_alive_challenge_enemies(encounter)
		if alive < cap then
			local heroId = game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId
			local spawnPt = pick_distant_point(pts, heroId or pts[1], 360)
			local enemyName = game.GetRandomValue(cfg.MinorPool)
			if enemyName then
				spawn_challenge_enemy(encounter, enemyName, spawnPt)
			end
		end
		game.wait(interval, encounter.SwornChallengeThread)
	end
end

local function update_objective_safe(objName, luaKey, luaValue, args)
	if game.ScreenState and game.ScreenState.ActiveObjectives and game.ScreenState.ActiveObjectives[objName] then
		game.UpdateObjective(objName, luaKey, luaValue, args)
		return
	end
	game.thread(function()
		for _ = 1, 10 do
			game.wait(0.05)
			if game.ScreenState and game.ScreenState.ActiveObjectives and game.ScreenState.ActiveObjectives[objName] then
				game.UpdateObjective(objName, luaKey, luaValue, args)
				return
			end
		end
	end)
end

local function start_challenge_header(encounter, objSetName, bannerTitle, startLuaValue)
	ensure_challenge_pkg()
	encounter.SwornChallengeActive = true
	encounter.SwornChallengeThread = encounter.Name .. "_ChallengeThread"
	encounter.ActiveSpawns = encounter.ActiveSpawns or {}
	if startLuaValue ~= nil and game.ObjectiveData and game.ObjectiveData[objSetName] then
		game.ObjectiveData[objSetName].StartingLuaValue = startLuaValue
	end
	game.CheckObjectiveSet(objSetName)
	local heroId = game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId
	if heroId and bannerTitle then
		show_floating_text(heroId, bannerTitle, { 115, 240, 255, 255 })
	end
end

-- =============================================================================
-- 5. Mechanics 1: Enemy Cocoons (Crystal Spawners)
-- =============================================================================
function game.SwornCrystalSpawnerAI(enemy)
	if not enemy or enemy.IsDead then
		return
	end
	local encounter = enemy.Encounter
	local cfg = get_biome_cfg(encounter)
	local hatchDelay = enemy.SwornHatchDelay or cfg.CocoonHatchDelay or 5.5
	local chargeFx = game.CreateAnimation({ Name = "SwornVFX_Challenge_CocoonChargeFx", DestinationId = enemy.ObjectId })

	local ticks = math.max(3, math.floor(hatchDelay))
	for t = 1, ticks do
		if enemy.IsDead or not encounter or not encounter.SwornChallengeActive then
			return
		end
		if t >= ticks - 1 then
			game.SetAnimation({ DestinationId = enemy.ObjectId, Name = "Enemy_Sworn_CrystalSpawner_Charge" })
		end
		local ratio = t / ticks
		game.Shake({ Id = enemy.ObjectId, Distance = 3.0 * ratio, Speed = 420, Duration = 0.25 })
		game.Flash({ Id = enemy.ObjectId, Speed = 3, MinFraction = 0, MaxFraction = 0.75 * ratio, Color = game.Color.Purple, ExpireAfterCycle = true })
		game.PlaySound({ Name = "/SFX/RevenantBeep", Id = enemy.ObjectId })
		game.wait(hatchDelay / ticks, enemy.AIThreadName)
	end

	if enemy.IsDead or not encounter or not encounter.SwornChallengeActive then
		return
	end

	-- Timer expired -> Hatch into a biome enemy (no meta currency drop)
	enemy.SwornHatched = true
	encounter.CocoonsResolved = (encounter.CocoonsResolved or 0) + 1
	local remaining = math.max(0, (encounter.CocoonsTotal or 18) - encounter.CocoonsResolved)
	update_objective_safe("SwornObj_Cocoons", "SwornCocoonsRemaining", remaining)
	local hatchName = enemy.SwornHatchUnit or game.GetRandomValue(cfg.MinorPool)
	if hatchName then
		spawn_challenge_enemy(encounter, hatchName, enemy.ObjectId)
	end
	show_floating_text(enemy.ObjectId, "Cocoon Hatched!", { 255, 130, 120, 255 })
	game.PlaySound({ Name = "/SFX/Enemy Sounds/HydraHead/HydraEggHatch", Id = enemy.ObjectId })
	game.CreateAnimation({ Name = "SwornVFX_Challenge_CrystalBreakFx", DestinationId = enemy.ObjectId })
	if chargeFx then
		game.StopAnimation({ Name = "SwornVFX_Challenge_CocoonChargeFx", DestinationId = enemy.ObjectId })
	end
	game.Kill(enemy, { BlockLoot = true, SkipDeathWeapons = true, Silent = true })
end

function game.SwornOnCrystalSpawnerDeath(victim, triggerArgs)
	if not victim then
		return
	end
	local encounter = victim.Encounter or (game.CurrentRun and game.CurrentRun.CurrentRoom and game.CurrentRun.CurrentRoom.Encounter)
	if victim.SwornHatched or victim.SwornChallengeWiped then
		return
	end
	-- Player destroyed the crystal cocoon before hatching -> reward single meta currency!
	spawn_single_meta_drop(victim.ObjectId)
	if encounter then
		encounter.CocoonsDestroyed = (encounter.CocoonsDestroyed or 0) + 1
		encounter.CocoonsResolved = (encounter.CocoonsResolved or 0) + 1
		local remaining = math.max(0, (encounter.CocoonsTotal or 18) - encounter.CocoonsResolved)
		update_objective_safe("SwornObj_Cocoons", "SwornCocoonsRemaining", remaining, { Pulse = true })
	end
end

function game.SwornRunCocoonChallenge(encounter, args)
	if encounter.SpawnsSkipped then
		return
	end
	local cfg = get_biome_cfg(encounter)
	local pts = get_spawn_points()
	local totalCocoons = cfg.CocoonCount or 15
	encounter.CocoonsTotal = totalCocoons
	encounter.CocoonsDestroyed = 0
	encounter.CocoonsResolved = 0

	start_challenge_header(encounter, "SwornObj_Cocoons", "Destroy Crystal Cocoons!", totalCocoons)
	update_objective_safe("SwornObj_Cocoons", "SwornCocoonsRemaining", totalCocoons)

	local spawned = 0
	while spawned < totalCocoons and encounter.SwornChallengeActive do
		local activeCocoons = 0
		for id, _ in pairs(encounter.ActiveSpawns) do
			local e = game.ActiveEnemies and game.ActiveEnemies[id]
			if e and not e.IsDead and e.Name == "Sworn_CrystalSpawner" then
				activeCocoons = activeCocoons + 1
			end
		end
		if activeCocoons < 10 then
			spawned = spawned + 1
			local heroId = game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId
			local pt = pick_distant_point(pts, heroId or pts[1], 240)
			game.thread(spawn_challenge_enemy, encounter, "Sworn_CrystalSpawner", pt, {
				MaxHealth = cfg.CocoonHp or 220,
				HealthBuffer = 0,
				HealthBufferMultiplier = 0,
				BlockEliteAttributes = true,
				SwornHatchDelay = cfg.CocoonHatchDelay or 5.5,
				SwornHatchUnit = game.GetRandomValue(cfg.MinorPool),
			})
			if spawned < totalCocoons then
				game.wait(game.RandomFloat(1.0, 2.0), encounter.SwornChallengeThread)
			end
		else
			game.wait(0.5, encounter.SwornChallengeThread)
		end
	end

	-- Allow final threaded spawn to register in ActiveSpawns before polling completion
	game.wait(0.6, encounter.SwornChallengeThread)

	-- Wait until all spawned cocoons have hatched or been destroyed
	while (encounter.CocoonsResolved or 0) < totalCocoons do
		local anyCocoonAlive = false
		for id, _ in pairs(encounter.ActiveSpawns) do
			local e = game.ActiveEnemies and game.ActiveEnemies[id]
			if e and not e.IsDead and e.Name == "Sworn_CrystalSpawner" then
				anyCocoonAlive = true
				break
			end
		end
		if not anyCocoonAlive then
			break
		end
		game.wait(0.25, encounter.SwornChallengeThread)
	end

	encounter.SwornChallengeActive = false
	game.MarkObjectiveComplete("SwornObj_Cocoons")
end

-- =============================================================================
-- 6. Mechanics 2: Collection of Holy Water (Luna Blossom)
-- =============================================================================
function game.SwornOnLunaDropUsed(usee, args, user)
	local encounter = game.CurrentRun and game.CurrentRun.CurrentRoom and game.CurrentRun.CurrentRoom.Encounter
	if not encounter or not encounter.SwornChallengeActive then
		return
	end
	if encounter.SwornCarryingWater then
		show_floating_text(usee.ObjectId, "Flask Already Full!", { 255, 220, 110, 255 })
		game.PlaySound({ Name = "/Leftovers/SFX/OutOfAmmo", Id = usee.ObjectId })
		return
	end
	encounter.SwornCarryingWater = true
	if encounter.SwornActiveDrops then
		encounter.SwornActiveDrops[usee.ObjectId] = nil
	end
	local heroId = game.CurrentRun.Hero.ObjectId
	game.CreateAnimation({ Name = "SwornVFX_Challenge_WaterCarryFx", DestinationId = heroId })
	game.PlaySound({ Name = "/SFX/AshRewardPickup", Id = heroId })
	show_floating_text(heroId, "Bring to Luna Blossom!", { 110, 240, 255, 255 })
	game.Destroy({ Id = usee.ObjectId })
end

function game.SwornOnLunaBlossomUsed(usee, args, user)
	local encounter = game.CurrentRun and game.CurrentRun.CurrentRoom and game.CurrentRun.CurrentRoom.Encounter
	if not encounter or not encounter.SwornChallengeActive then
		return
	end
	if not encounter.SwornCarryingWater then
		show_floating_text(usee.ObjectId, "Collect Sacred Water Drops!", { 255, 215, 115, 255 })
		return
	end
	encounter.SwornCarryingWater = false
	local heroId = game.CurrentRun.Hero.ObjectId
	game.StopAnimation({ Name = "SwornVFX_Challenge_WaterCarryFx", DestinationId = heroId })
	encounter.DropsDelivered = (encounter.DropsDelivered or 0) + 1
	game.PlaySound({ Name = "/SFX/Menu Sounds/ObjectiveCompletedSparkles", Id = usee.ObjectId })
	game.CreateAnimation({ Name = "SwornVFX_Challenge_LunaCompleteFx", DestinationId = usee.ObjectId })
	game.UpdateObjective("SwornObj_LunaBlossom", "TempTextData", {
		Done = encounter.DropsDelivered,
		Total = encounter.DropsRequired or 4,
	}, { Pulse = true })
	show_floating_text(usee.ObjectId, "Sacred Water Delivered!", { 130, 255, 195, 255 })
end

local function count_table(t)
	local c = 0
	if t then
		for _ in pairs(t) do c = c + 1 end
	end
	return c
end

function game.SwornRunLunaBlossomChallenge(encounter, args)
	if encounter.SpawnsSkipped then
		return
	end
	local cfg = get_biome_cfg(encounter)
	local pts = get_spawn_points()
	local heroId = game.CurrentRun.Hero.ObjectId
	local centerPt = pick_center_point(pts, heroId)

	encounter.DropsDelivered = 0
	encounter.DropsRequired = cfg.DropsRequired or 4
	encounter.SwornCarryingWater = false
	encounter.SwornActiveDrops = {}

	start_challenge_header(encounter, "SwornObj_LunaBlossom", "Restore the Luna Blossom!")
	game.UpdateObjective("SwornObj_LunaBlossom", "TempTextData", {
		Done = 0,
		Total = encounter.DropsRequired,
	})

	-- Central Luna Blossom plant basin
	local plantId = game.SpawnObstacle({ Name = "Sworn_LunaBlossomPlant", DestinationId = centerPt, Group = "Standing" })
	local plantTbl = {
		Name = "Sworn_LunaBlossomPlant",
		ObjectId = plantId,
		UseText = "UseSwornLunaBlossom",
		OnUsedFunctionName = "SwornOnLunaBlossomUsed",
		InteractDistance = 215,
	}
	game.SetupObstacle(plantTbl)
	game.UseableOn({ Id = plantId })

	-- Continuous wave spawner while gathering water
	game.thread(start_ambient_wave_loop, encounter, cfg, cfg.SpawnCap or 5, (cfg.SpawnInterval or 3.0) + 0.3)

	-- Periodic Sacred Water orb spawner (short-lived: 11s lifetime)
	game.thread(function()
		while encounter.SwornChallengeActive do
			if count_table(encounter.SwornActiveDrops) < 2 then
				local dropPt = pick_distant_point(pts, plantId, 320)
				local dropId = game.SpawnObstacle({
					Name = "Sworn_LunaDrop",
					DestinationId = dropPt,
					Group = "Standing",
					OffsetX = game.RandomInt(-60, 60),
					OffsetY = game.RandomInt(-45, 45),
				})
				if dropId and dropId > 0 then
					local dropTbl = {
						Name = "Sworn_LunaDrop",
						ObjectId = dropId,
						UseText = "UseSwornLunaDrop",
						OnUsedFunctionName = "SwornOnLunaDropUsed",
						InteractDistance = 175,
					}
					game.SetupObstacle(dropTbl)
					game.UseableOn({ Id = dropId })
					encounter.SwornActiveDrops[dropId] = true
					game.PlaySound({ Name = "/SFX/AshRewardDrop", Id = dropId })

					-- Short-lived drop decay timer (8s steady + 3s warning blink)
					game.thread(function()
						game.wait(8.0, encounter.SwornChallengeThread)
						for _ = 1, 3 do
							if not encounter.SwornChallengeActive or not encounter.SwornActiveDrops[dropId] then
								return
							end
							game.Flash({ Id = dropId, Speed = 4, MinFraction = 0.2, MaxFraction = 1.0, Color = game.Color.White, ExpireAfterCycle = true })
							game.wait(1.0, encounter.SwornChallengeThread)
						end
						if encounter.SwornActiveDrops[dropId] then
							encounter.SwornActiveDrops[dropId] = nil
							game.CreateAnimation({ Name = "SwornVFX_Challenge_CrystalBreakFx", DestinationId = dropId })
							game.Destroy({ Id = dropId })
						end
					end)
				end
			end
			game.wait(3.8, encounter.SwornChallengeThread)
		end
	end)

	local elapsed = 0
	while encounter.DropsDelivered < encounter.DropsRequired do
		game.wait(0.25, encounter.SwornChallengeThread)
		elapsed = elapsed + 0.25
	end

	-- Completed! Bloom the Luna Blossom, wipe enemies, clean up drops & reward currency
	encounter.SwornChallengeActive = false
	encounter.SwornCarryingWater = false
	game.StopAnimation({ Name = "SwornVFX_Challenge_WaterCarryFx", DestinationId = heroId })
	game.UseableOff({ Id = plantId })
	game.SetAnimation({ DestinationId = plantId, Name = "SwornVFX_Challenge_LunaBlossomFullFx" })
	game.CreateAnimation({ Name = "SwornVFX_Challenge_LunaCompleteFx", DestinationId = plantId })
	game.PlaySound({ Name = "/SFX/Menu Sounds/ObjectiveCompletedSparkles", Id = plantId })

	for dropId, _ in pairs(encounter.SwornActiveDrops) do
		game.Destroy({ Id = dropId })
	end
	encounter.SwornActiveDrops = {}

	safe_wipe_challenge_enemies(encounter)
	local bonusCount = (cfg.MetaBonus or 3) + ((elapsed <= 65) and 2 or 0)
	grant_bonus_meta_drops(plantId, bonusCount)
	game.MarkObjectiveComplete("SwornObj_LunaBlossom")
	game.wait(0.35, encounter.SwornChallengeThread)
end

-- =============================================================================
-- 7. Mechanics 3: Elite Captain Hunt
-- =============================================================================
function game.SwornRunEliteHuntChallenge(encounter, args)
	if encounter.SpawnsSkipped then
		return
	end
	local cfg = get_biome_cfg(encounter)
	local pts = get_spawn_points()
	local heroId = game.CurrentRun.Hero.ObjectId
	local eliteName = game.GetRandomValue(cfg.ElitePool) or "Sworn_MajorBoar"
	local baseData = game.EnemyData[eliteName]
	local elitePt = pick_distant_point(pts, heroId, 380)

	start_challenge_header(encounter, "SwornObj_EliteHunt", "Defeat the Elite Captain!")
	game.UpdateObjective("SwornObj_EliteHunt", "TempTextData", { TargetName = eliteName:gsub("^Sworn_", ""):gsub("([a-z])([A-Z])", "%1 %2") })

	local elite = spawn_challenge_enemy(encounter, eliteName, elitePt, {
		MaxHealth = math.floor((baseData.MaxHealth or 400) * 2.1),
		HealthBuffer = math.floor((baseData.MaxHealth or 400) * 0.75),
		UseBossHealthBar = true,
		HealthBarTextId = eliteName,
	})
	if elite and elite.ObjectId then
		game.SetScale({ Id = elite.ObjectId, Fraction = 1.24 })
		game.CreateAnimation({ Name = "SwornVFX_Challenge_EliteAuraFx", DestinationId = elite.ObjectId })
		game.thread(game.CreateBossHealthBar, elite)
	end

	-- Initial escort squad
	for _ = 1, 2 do
		local escPt = pick_distant_point(pts, heroId, 300)
		local mName = game.GetRandomValue(cfg.MinorPool)
		if mName then
			spawn_challenge_enemy(encounter, mName, escPt)
		end
	end

	-- Continuous reinforcements while Elite Captain stays alive
	game.thread(function()
		while encounter.SwornChallengeActive and elite and not elite.IsDead do
			if count_alive_challenge_enemies(encounter) < (cfg.SpawnCap or 5) then
				local rPt = pick_distant_point(pts, heroId, 350)
				local rName = game.GetRandomValue(cfg.MinorPool)
				if rName then
					spawn_challenge_enemy(encounter, rName, rPt)
				end
			end
			game.wait(3.6, encounter.SwornChallengeThread)
		end
	end)

	while elite and not elite.IsDead do
		game.wait(0.25, encounter.SwornChallengeThread)
	end

	encounter.SwornChallengeActive = false
	if elite and elite.ObjectId then
		grant_bonus_meta_drops(elite.ObjectId, cfg.MetaBonus or 3)
	end
	game.MarkObjectiveComplete("SwornObj_EliteHunt")
	-- Remaining minions get cleaned up normally by CheckForAllEnemiesDead -> SpawnRoomReward
end

-- =============================================================================
-- 8. Mechanics 4: Area Capture (Sequential Roaming Zones)
-- =============================================================================
function game.SwornRunAreaCaptureChallenge(encounter, args)
	if encounter.SpawnsSkipped then
		return
	end
	local cfg = get_biome_cfg(encounter)
	local pts = get_spawn_points()
	local heroId = game.CurrentRun.Hero.ObjectId
	local zonesTotal = cfg.ZonesTotal or 3

	start_challenge_header(encounter, "SwornObj_AreaCapture", "Capture the Marked Zones!", { Zone = 1, Total = zonesTotal, Progress = 0 })
	game.thread(start_ambient_wave_loop, encounter, cfg, cfg.SpawnCap or 5, cfg.SpawnInterval or 3.0)

	local lastPt = heroId
	local elapsed = 0
	for z = 1, zonesTotal do
		local zonePt = pick_distant_point(pts, lastPt, 360)
		lastPt = zonePt
		local zoneId = game.SpawnObstacle({ Name = "Sworn_AreaCaptureZone", DestinationId = zonePt, Group = "FX_Terrain_Add" })
		local progress = 0
		local active = false
		update_objective_safe("SwornObj_AreaCapture", "TempTextData", { Zone = z, Total = zonesTotal, Progress = 0 })

		while progress < 100 do
			local dist = game.GetDistance({ Id = heroId, DestinationId = zoneId, ScaleY = 0.55 })
			local inside = dist <= 315
			if inside ~= active then
				active = inside
				game.SetAnimation({
					DestinationId = zoneId,
					Name = inside and "SwornVFX_Challenge_CaptureZoneActiveFx" or "SwornVFX_Challenge_CaptureZoneIdleFx",
				})
			end
			if inside then
				progress = math.min(100, progress + 2.0)
				update_objective_safe("SwornObj_AreaCapture", "TempTextData", {
					Zone = z,
					Total = zonesTotal,
					Progress = math.floor(progress),
				})
			end
			game.wait(0.2, encounter.SwornChallengeThread)
			elapsed = elapsed + 0.2
		end

		game.CreateAnimation({ Name = "SwornVFX_Challenge_LunaCompleteFx", DestinationId = zoneId })
		game.PlaySound({ Name = "/SFX/Menu Sounds/ObjectiveCompletedSparkles", Id = zoneId })
		show_floating_text(zoneId, "Zone Captured!", { 125, 255, 185, 255 })
		game.Destroy({ Id = zoneId })
	end

	encounter.SwornChallengeActive = false
	safe_wipe_challenge_enemies(encounter)
	local bonusCount = (cfg.MetaBonus or 3) + ((elapsed <= 55) and 2 or 0)
	grant_bonus_meta_drops(lastPt, bonusCount)
	game.MarkObjectiveComplete("SwornObj_AreaCapture")
	game.wait(0.35, encounter.SwornChallengeThread)
end

-- =============================================================================
-- 9. Mechanics 5: Destroy Every Beacon (DestroyTargets)
-- =============================================================================
function game.SwornOnCrystalBeaconDeath(victim, triggerArgs)
	if not victim or victim.SwornChallengeWiped then
		return
	end
	spawn_single_meta_drop(victim.ObjectId)
	local encounter = victim.Encounter or (game.CurrentRun and game.CurrentRun.CurrentRoom and game.CurrentRun.CurrentRoom.Encounter)
	if encounter then
		encounter.BeaconsDestroyed = (encounter.BeaconsDestroyed or 0) + 1
		update_objective_safe("SwornObj_DestroyBeacons", "TempTextData", {
			Done = encounter.BeaconsDestroyed,
			Total = encounter.BeaconsTotal or 3,
		}, { Pulse = true })
		show_floating_text(victim.ObjectId, "Beacon Destroyed!", { 110, 235, 255, 255 })
	end
end

function game.SwornRunDestroyBeaconsChallenge(encounter, args)
	if encounter.SpawnsSkipped then
		return
	end
	local cfg = get_biome_cfg(encounter)
	local pts = get_spawn_points()
	local beaconsTotal = cfg.BeaconsTotal or 3
	encounter.BeaconsTotal = beaconsTotal
	encounter.BeaconsDestroyed = 0

	start_challenge_header(encounter, "SwornObj_DestroyBeacons", "Destroy Every Crystal Beacon!", { Done = 0, Total = beaconsTotal })
	update_objective_safe("SwornObj_DestroyBeacons", "TempTextData", { Done = 0, Total = beaconsTotal })

	local usedPts = {}
	local beaconIds = {}
	local lastId = game.CurrentRun.Hero.ObjectId
	for _ = 1, beaconsTotal do
		local pt = pick_distant_point(pts, lastId, 340)
		local attempts = 0
		while game.Contains(usedPts, pt) and attempts < 8 do
			pt = game.GetRandomValue(pts)
			attempts = attempts + 1
		end
		table.insert(usedPts, pt)
		lastId = pt
		local b = spawn_challenge_enemy(encounter, "Sworn_CrystalBeacon", pt, {
			MaxHealth = cfg.BeaconHp or 650,
			HealthBuffer = math.floor((cfg.BeaconHp or 650) * 0.4),
		})
		if b and b.ObjectId then
			table.insert(beaconIds, b.ObjectId)
		end
	end

	if not encounter.SwornPreSpawnedGuards then
		game.SwornPreSpawnChallengeGuards(encounter, { Count = 2 })
	end
	game.thread(start_ambient_wave_loop, encounter, cfg, (cfg.SpawnCap or 5) + 1, cfg.SpawnInterval or 3.0)

	local elapsed = 0
	while (encounter.BeaconsDestroyed or 0) < beaconsTotal do
		local aliveBeacons = 0
		for _, id in ipairs(beaconIds) do
			local b = game.ActiveEnemies and game.ActiveEnemies[id]
			if b and not b.IsDead then
				aliveBeacons = aliveBeacons + 1
			end
		end
		if aliveBeacons == 0 then
			break
		end
		game.wait(0.25, encounter.SwornChallengeThread)
		elapsed = elapsed + 0.25
	end

	encounter.SwornChallengeActive = false
	safe_wipe_challenge_enemies(encounter)
	local bonusCount = (cfg.MetaBonus or 3) + ((elapsed <= 50) and 2 or 0)
	grant_bonus_meta_drops(game.CurrentRun.Hero.ObjectId, bonusCount)
	game.MarkObjectiveComplete("SwornObj_DestroyBeacons")
	game.wait(0.35, encounter.SwornChallengeThread)
end

-- =============================================================================
-- 10. Mechanics 6: Onslaught / Survival
-- =============================================================================
function game.SwornOnOnslaughtKill(victim, triggerArgs)
	if not victim or victim.SwornChallengeWiped then
		return
	end
	game.AddResource("Money", 5, "SwornOnslaught")
	if game.RandomChance(0.25) then
		spawn_single_meta_drop(victim.ObjectId)
	end
end

function game.SwornRunOnslaughtChallenge(encounter, args)
	if encounter.SpawnsSkipped then
		return
	end
	local cfg = get_biome_cfg(encounter)
	local dur = cfg.OnslaughtDuration or 30
	local pts = get_spawn_points()

	start_challenge_header(encounter, "SwornObj_Onslaught", "Survive the Onslaught!")
	game.UpdateObjective("SwornObj_Onslaught", "TempTextData", { Seconds = dur })

	game.thread(function()
		while encounter.SwornChallengeActive do
			if count_alive_challenge_enemies(encounter) < (cfg.SpawnCap or 6) + 1 then
				local heroId = game.CurrentRun.Hero.ObjectId
				local pt = pick_distant_point(pts, heroId, 340)
				local enemyName = game.GetRandomValue(cfg.MinorPool)
				if enemyName then
					spawn_challenge_enemy(encounter, enemyName, pt)
				end
			end
			game.wait(math.max(1.2, (cfg.SpawnInterval or 2.8) * 0.7), encounter.SwornChallengeThread)
		end
	end)

	for rem = dur, 1, -1 do
		game.UpdateObjective("SwornObj_Onslaught", "TempTextData", { Seconds = rem })
		game.wait(1.0, encounter.SwornChallengeThread)
	end

	encounter.SwornChallengeActive = false
	safe_wipe_challenge_enemies(encounter)
	grant_bonus_meta_drops(game.CurrentRun.Hero.ObjectId, cfg.MetaBonus or 3)
	game.MarkObjectiveComplete("SwornObj_Onslaught")
	game.wait(0.35, encounter.SwornChallengeThread)
end

-- =============================================================================
-- 11. Mechanics 7: Treasure / Loot Goblin Hunt
-- =============================================================================
function game.SwornLootGoblinAI(enemy)
	if not enemy or enemy.IsDead then
		return
	end
	local pts = get_spawn_points()
	game.SetAnimation({ DestinationId = enemy.ObjectId, Name = "Enemy_Sworn_LootGoblin_Panic" })
	local currentDest = nil
	while enemy and not enemy.IsDead and not enemy.SwornEscaped do
		local heroId = game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId
		local gobLoc = game.GetLocation({ Id = enemy.ObjectId })
		local heroLoc = heroId and game.GetLocation({ Id = heroId })
		local needRetarget = (currentDest == nil)
		if not needRetarget and currentDest and gobLoc then
			local destLoc = game.GetLocation({ Id = currentDest })
			if destLoc then
				local distToDest = math.sqrt((destLoc.X - gobLoc.X) ^ 2 + (destLoc.Y - gobLoc.Y) ^ 2)
				if distToDest < 140 then
					needRetarget = true
				end
				if heroLoc then
					local heroToDest = math.sqrt((destLoc.X - heroLoc.X) ^ 2 + (destLoc.Y - heroLoc.Y) ^ 2)
					local heroToGob = math.sqrt((gobLoc.X - heroLoc.X) ^ 2 + (gobLoc.Y - heroLoc.Y) ^ 2)
					if heroToDest < 360 then
						needRetarget = true
					elseif heroToGob < 360 then
						local gx, gy = gobLoc.X - heroLoc.X, gobLoc.Y - heroLoc.Y
						local dx, dy = destLoc.X - gobLoc.X, destLoc.Y - gobLoc.Y
						if (gx * dx + gy * dy) < 0 then
							needRetarget = true
						end
					end
				end
			else
				needRetarget = true
			end
		end

		if needRetarget and pts and #pts > 0 then
			local awayX, awayY = 0, 0
			if gobLoc and heroLoc then
				local dx, dy = gobLoc.X - heroLoc.X, gobLoc.Y - heroLoc.Y
				local len = math.sqrt(dx * dx + dy * dy)
				if len > 1 then
					awayX, awayY = dx / len, dy / len
				end
			end
			local bestPt = pts[1]
			local bestScore = -1e12
			for _, id in ipairs(pts) do
				local ptLoc = game.GetLocation({ Id = id })
				if ptLoc then
					local distFromHero = heroLoc and math.sqrt((ptLoc.X - heroLoc.X) ^ 2 + (ptLoc.Y - heroLoc.Y) ^ 2) or 500
					local distFromGob = gobLoc and math.sqrt((ptLoc.X - gobLoc.X) ^ 2 + (ptLoc.Y - gobLoc.Y) ^ 2) or 500
					local dotAway = 0
					if gobLoc and heroLoc then
						local toPtX, toPtY = ptLoc.X - gobLoc.X, ptLoc.Y - gobLoc.Y
						local toPtLen = math.sqrt(toPtX * toPtX + toPtY * toPtY)
						if toPtLen > 1 then
							dotAway = (toPtX / toPtLen) * awayX + (toPtY / toPtLen) * awayY
						end
					end
					local score = distFromHero + dotAway * 280 - (distFromGob < 180 and 500 or 0) - (distFromHero < 320 and 600 or 0) + game.RandomFloat(-35, 35)
					if score > bestScore then
						bestScore = score
						bestPt = id
					end
				end
			end
			currentDest = bestPt
		end

		if currentDest then
			game.Move({ Id = enemy.ObjectId, DestinationId = currentDest, SuccessDistance = 40 })
		end
		game.wait(0.30, enemy.AIThreadName)
	end
end

function game.SwornOnLootGoblinDamaged(victim, triggerArgs)
	if not victim or victim.IsDead or victim.SwornEscaped then
		return
	end
end

function game.SwornOnLootGoblinDeath(victim, triggerArgs)
	if not victim or victim.SwornEscaped or victim.SwornChallengeWiped then
		return
	end
	local dropId = game.SpawnObstacle({
		Name = "RoomMoneyDrop",
		DestinationId = victim.ObjectId,
		Group = "Standing",
	})
	if dropId and dropId > 0 then
		local reward = game.CreateConsumableItem(dropId, "Sworn_GoblinGoldDrop", 0)
		if reward then
			reward.DropMoney = 100
		end
		game.ApplyUpwardForce({ Id = dropId, Speed = game.RandomFloat(460, 580) })
		game.ApplyForce({ Id = dropId, Speed = game.RandomFloat(80, 160), Angle = game.RandomFloat(0, 360), SelfApplied = true })
	end
	show_floating_text(victim.ObjectId, "Treasure Goblin Slain!", { 255, 225, 80, 255 })
end

function game.SwornRunLootGoblinChallenge(encounter, args)
	if encounter.SpawnsSkipped then
		return
	end
	local cfg = get_biome_cfg(encounter)
	local pts = get_spawn_points()
	local heroId = game.CurrentRun.Hero.ObjectId
	local gobPt = pick_distant_point(pts, heroId, 420)
	local escapeDur = 25

	start_challenge_header(encounter, "SwornObj_LootGoblin", "Catch the Treasure Goblin!")
	game.UpdateObjective("SwornObj_LootGoblin", "TempTextData", { Seconds = escapeDur })

	local goblin = spawn_challenge_enemy(encounter, "Sworn_LootGoblin", gobPt, {
		MaxHealth = cfg.GoblinHp or 1400,
	})
	if goblin and goblin.ObjectId then
		game.thread(game.CreateBossHealthBar, goblin)
	end

	-- Bodyguard squad (2 guards pre-spawned at room load, or fallback here) + periodic guards
	if not encounter.SwornPreSpawnedGuards then
		game.SwornPreSpawnChallengeGuards(encounter, { Count = 2 })
	end
	game.thread(start_ambient_wave_loop, encounter, cfg, math.max(3, (cfg.SpawnCap or 5) - 1), (cfg.SpawnInterval or 3.0) + 1.2)

	local rem = escapeDur
	while rem > 0 and goblin and not goblin.IsDead do
		game.UpdateObjective("SwornObj_LootGoblin", "TempTextData", { Seconds = rem })
		game.wait(1.0, encounter.SwornChallengeThread)
		rem = rem - 1
	end

	encounter.SwornChallengeActive = false
	if goblin and not goblin.IsDead then
		-- Timer expired -> Treasure Goblin escapes through a portal
		goblin.SwornEscaped = true
		goblin.SwornChallengeWiped = true
		if goblin.AIThreadName then
			game.killTaggedThreads(goblin.AIThreadName)
		end
		game.Stop({ Id = goblin.ObjectId })
		game.SetUnitInvulnerable(goblin, "SwornGoblinEscape")
		game.SetAnimation({ DestinationId = goblin.ObjectId, Name = "Enemy_Sworn_LootGoblin_Portal" })
		game.CreateAnimation({ Name = "SwornVFX_Challenge_GoblinPortalFx", DestinationId = goblin.ObjectId })
		game.PlaySound({ Name = "/SFX/Enemy Sounds/Mage/EmoteCharging", Id = goblin.ObjectId })
		show_floating_text(goblin.ObjectId, "Treasure Goblin Escaped!", { 255, 130, 120, 255 })
		game.wait(0.85, encounter.SwornChallengeThread)
		game.SetUnitVulnerable(goblin, "SwornGoblinEscape")
		if game.RequiredKillEnemies and goblin.ObjectId then
			game.RequiredKillEnemies[goblin.ObjectId] = nil
		end
		if encounter.ActiveSpawns and goblin.ObjectId then
			encounter.ActiveSpawns[goblin.ObjectId] = nil
		end
		if not goblin.IsDead then
			game.Kill(goblin, { BlockLoot = true, SkipDeathWeapons = true, Silent = true })
		end
		if game.RemoveEnemyUI then
			game.RemoveEnemyUI(goblin)
		end
		if goblin.ObjectId and game.IdExists({ Id = goblin.ObjectId }) then
			game.Destroy({ Id = goblin.ObjectId })
		end
		if game.MarkObjectiveFailed then
			game.MarkObjectiveFailed("SwornObj_LootGoblin", true)
		end
	else
		game.MarkObjectiveComplete("SwornObj_LootGoblin")
	end

	-- Prune any dead or missing units from RequiredKillEnemies so CheckForAllEnemiesDead never hangs
	if game.RequiredKillEnemies then
		for id, enemy in pairs(game.ShallowCopyTable(game.RequiredKillEnemies)) do
			if not enemy or enemy.IsDead or not game.IdExists({ Id = id }) then
				game.RequiredKillEnemies[id] = nil
			end
		end
		if game.IsEmpty(game.RequiredKillEnemies) then
			game.notifyExistingWaiters("AllRequiredKillEnemiesDead")
		end
	end
	-- Remaining guards finish naturally via CheckForAllEnemiesDead -> SpawnRoomReward
end

-- =============================================================================
-- 12. Challenge UnthreadedEvents Registration in EncounterSets
-- =============================================================================
if game.EncounterSets then
	game.OverwriteTableKeys(game.EncounterSets, {
		EncounterEventsSwornCocoons = {
			{ FunctionName = "EncounterAudio" },
			{ FunctionName = "SwornRunCocoonChallenge" },
			{ FunctionName = "CheckForAllEnemiesDead" },
			{ FunctionName = "PostCombatAudio" },
			{ FunctionName = "SpawnRoomReward" },
		},
		EncounterEventsSwornLunaBlossom = {
			{ FunctionName = "EncounterAudio" },
			{ FunctionName = "SwornRunLunaBlossomChallenge" },
			{ FunctionName = "CheckForAllEnemiesDead" },
			{ FunctionName = "PostCombatAudio" },
			{ FunctionName = "SpawnRoomReward" },
		},
		EncounterEventsSwornEliteHunt = {
			{ FunctionName = "EncounterAudio" },
			{ FunctionName = "SwornRunEliteHuntChallenge" },
			{ FunctionName = "CheckForAllEnemiesDead" },
			{ FunctionName = "PostCombatAudio" },
			{ FunctionName = "SpawnRoomReward" },
		},
		EncounterEventsSwornAreaCapture = {
			{ FunctionName = "EncounterAudio" },
			{ FunctionName = "SwornRunAreaCaptureChallenge" },
			{ FunctionName = "CheckForAllEnemiesDead" },
			{ FunctionName = "PostCombatAudio" },
			{ FunctionName = "SpawnRoomReward" },
		},
		EncounterEventsSwornDestroyBeacons = {
			{ FunctionName = "EncounterAudio" },
			{ FunctionName = "SwornRunDestroyBeaconsChallenge" },
			{ FunctionName = "CheckForAllEnemiesDead" },
			{ FunctionName = "PostCombatAudio" },
			{ FunctionName = "SpawnRoomReward" },
		},
		EncounterEventsSwornOnslaught = {
			{ FunctionName = "EncounterAudio" },
			{ FunctionName = "SwornRunOnslaughtChallenge" },
			{ FunctionName = "CheckForAllEnemiesDead" },
			{ FunctionName = "PostCombatAudio" },
			{ FunctionName = "SpawnRoomReward" },
		},
		EncounterEventsSwornLootGoblin = {
			{ FunctionName = "EncounterAudio" },
			{ FunctionName = "SwornRunLootGoblinChallenge" },
			{ FunctionName = "CheckForAllEnemiesDead" },
			{ FunctionName = "PostCombatAudio" },
			{ FunctionName = "SpawnRoomReward" },
		},
	})
end

-- =============================================================================
-- 13. Exit-Door Sub-Icon Preview for Special SWORN Challenge Encounters
-- =============================================================================
local SWORN_SUBICON_BIOMES = { R = true, S = true, T = true, U = true }

modutil.mod.Path.Wrap("CreateDoorRewardPreview", function(base, exitDoor, chosenRewardType, chosenLootName, index, args)
	local room = exitDoor and exitDoor.Room
	if room and SWORN_SUBICON_BIOMES[room.RoomSetName] and not room.NextRoomSet and not room.NoReward then
		if room.Encounter == nil and room.Encounters == nil and room.LegalEncounters ~= nil then
			local enc = game.ChooseEncounter(game.CurrentRun, room)
			if enc then
				room.Encounter = enc
				enc.SwornPreRolled = true
			end
		end
		if room.Encounter and room.Encounter.SwornSubIcon and room.RewardPreviewIcon == nil then
			game.LoadPackages({ Names = { "JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons" } })
			room.RewardPreviewIcon = room.Encounter.SwornSubIcon
		end
	end
	return base(exitDoor, chosenRewardType, chosenLootName, index, args)
end)

modutil.mod.Path.Wrap("StartRoom", function(base, currentRun, currentRoom)
	if currentRoom and currentRoom.Encounter and currentRoom.Encounter.SwornPreRolled then
		currentRoom.Encounter.SwornPreRolled = nil
		game.RecordEncounter(currentRun, currentRoom.Encounter)
	end
	return base(currentRun, currentRoom)
end)
