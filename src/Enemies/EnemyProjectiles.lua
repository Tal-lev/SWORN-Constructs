---@meta _
---@diagnostic disable: lowercase-global

function game.SwornBoarChargeSidePush(victim, victimId, triggerArgs)
	if victimId == nil then
		return
	end
	local chargeAngle = (triggerArgs.AttackerId and game.GetAngle({ Id = triggerArgs.AttackerId })) or triggerArgs.ImpactAngle or 0
	local toVictimAngle = (triggerArgs.AttackerId and game.GetAngleBetween({ Id = triggerArgs.AttackerId, DestinationId = victimId })) or chargeAngle
	local diff = ((toVictimAngle - chargeAngle + 180) % 360) - 180
	local sideAngle = (diff >= 0) and (chargeAngle + 90) or (chargeAngle - 90)
	local pushSpeed = (triggerArgs.SourceProjectile == "Sworn_MajorBoarCharge") and 1650 or 1400
	game.ApplyForce({ Id = victimId, Speed = pushSpeed, Angle = sideAngle, SelfApplied = false })
end

local function spawn_sub_projectiles(triggerArgs, projectileName, angles)
	if not triggerArgs or triggerArgs.LocationX == nil or triggerArgs.LocationY == nil then
		return
	end
	local dropId = game.SpawnObstacle({
		Name = "InvisibleTarget",
		LocationX = triggerArgs.LocationX,
		LocationY = triggerArgs.LocationY,
	})
	if not dropId or dropId <= 0 then
		return
	end
	local ownerId = triggerArgs.AttackerId or (triggerArgs.AttackerTable and triggerArgs.AttackerTable.ObjectId) or triggerArgs.OwnerId or dropId
	for _, angleDeg in ipairs(angles) do
		game.CreateProjectileFromUnit({
			Name = projectileName,
			Id = ownerId,
			DestinationId = dropId,
			FireFromTarget = true,
			Angle = angleDeg,
		})
	end
	game.Destroy({ Id = dropId })
end

function game.SwornMajorBombCasterSplit(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_MajorBombCasterSplitOrb", { 45, 135, 225, 315 })
end

function game.SwornSpawnGooPool(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_GooMortarPool", { 0 })
end

function game.SwornSpawnMajorGooPool(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_MajorGooMortarPool", { 0 })
end

function game.SwornSpawnZombiePoisonCloud(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_ZombiePoisonCloud", { 0 })
end

function game.SwornSpawnExploderPoisonCloud(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_ZombiePoisonCloud", { 0 })
end

function game.SwornMajorOceanBiterSplash(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_MajorOceanBiterRing", { 0 })
end

function game.SwornSpawnInkPool(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_InkSpitterPool", { 0 })
end

function game.SwornHammerKnightQuakeRing(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_HammerKnightRing", { 0 })
	spawn_sub_projectiles(triggerArgs, "Sworn_HammerKnightQuakeWave", { 0, 90, 180, 270 })
end

function game.SwornMageKnightOrbSplit(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_MageKnightSplitFireball", { 0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330 })
end

function game.SwornSpawnRavingBlightPoisonCloud(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_RavingBlightPoisonCloud", { 0 })
end

function game.SwornSpawnPercivalGooPool(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_PercivalGooPool", { 0 })
end

function game.SwornSpawnGawainEruptionPillar(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_SirGawainEruptionPillar", { 0 })
end

function game.SwornSpawnKayTracingVine(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_LadyKayTracingVinePatch", { 0 })
end

function game.SwornShielderScarecrowBuff(projectileData, triggerArgs)
	local casterId = triggerArgs and (triggerArgs.AttackerId or (triggerArgs.AttackerTable and triggerArgs.AttackerTable.ObjectId) or triggerArgs.OwnerId)
	if not casterId or not game.ActiveEnemies then
		return
	end
	local count = 0
	for enemyId, enemy in pairs(game.ActiveEnemies) do
		if enemy and not enemy.IsDead and enemyId ~= casterId then
			local dist = game.GetDistance({ Id = casterId, DestinationId = enemyId })
			if dist <= 650 then
				game.AddEnemyHitShield(enemy)
				game.CreateAnimation({ Name = "Sworn_ShielderScarecrowAllyFx", DestinationId = enemyId, OffsetZ = 60 })
				count = count + 1
				if count >= 4 then
					break
				end
			end
		end
	end
	if count == 0 then
		local caster = game.ActiveEnemies[casterId]
		if caster and not caster.IsDead then
			game.AddEnemyHitShield(caster)
			game.CreateAnimation({ Name = "Sworn_ShielderScarecrowAllyFx", DestinationId = casterId, OffsetZ = 60 })
		end
	end
end

local swornProjectileData = {
	Sworn_AxeThrowerAxe = {
	},

	Sworn_MajorAxeThrowerAxe = {
	},

	Sworn_BoarCharge = {
		OnHitFunctionNames = { "SwornBoarChargeSidePush" },
	},

	Sworn_MajorBoarCharge = {
		OnHitFunctionNames = { "SwornBoarChargeSidePush" },
	},

	Sworn_MajorBoarStomp = {
	},

	Sworn_HammerMobSwing = {
	},

	Sworn_MajorHammerMobSwing = {
	},

	Sworn_MajorHammerMobShockwave = {
	},

	Sworn_MortoadMortar = {
	},

	Sworn_MajorMortoadMortar = {
	},

	Sworn_MortoadJumpSlam = {
	},

	Sworn_MajorMortoadJumpSlam = {
	},

	Sworn_SnakeLunge = {
	},

	Sworn_SnakeSpit = {
	},

	Sworn_TreantScourgeBeam = {
	},

	Sworn_TreantScourgeVolley = {
	},

	Sworn_TreantScourgeMortar = {
		Fuse = 0.75,
	},

	Sworn_TreantScourgeJumpSlam = {
	},

	Sworn_QuestingBeastTrailShot = {
	},

	Sworn_QuestingBeastMortar = {
		Fuse = 0.75,
	},

	Sworn_QuestingBeastTailSpin = {
	},

	Sworn_QuestingBeastLeapSlam = {
	},

	Sworn_SirGawainCleave = {
	},

	Sworn_SirGawainWildSpin = {
	},

	Sworn_SirGawainLeapSlam = {
	},

	Sworn_SirGawainGroundWave = {
	},

	Sworn_SirGawainMultiShot = {
	},

	Sworn_SirGawainEruptionMarker = {
		Fuse = 0.68,
		OnDeathFunctionName = "SwornSpawnGawainEruptionPillar",
	},

	Sworn_SirGawainEruptionPillar = {
	},

	Sworn_LadyKayShieldSwing = {
	},

	Sworn_LadyKayTurnaroundAoE = {
	},

	Sworn_LadyKayBullRush = {
	},

	Sworn_LadyKayTurretBolt = {
	},

	Sworn_LadyKayThornSpikeBurst = {
	},

	Sworn_LadyKayVineMelee = {
	},

	Sworn_LadyKayVineSlam = {
	},

	Sworn_LadyKayFanSpike = {
	},

	Sworn_LadyKayTracingVineHead = {
		TotalFuse = 3.2,
		OnDeathFunctionName = "SwornSpawnKayTracingVine",
	},

	Sworn_LadyKayTracingVinePatch = {
	},

	Sworn_LadyKayStanceBlast = {
	},

	Sworn_CrystalBeaconPulse = {
	},
}

if game.ProjectileData then
	game.OverwriteTableKeys(game.ProjectileData, swornProjectileData)
end
