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

function game.SwornSpawnDagonetGooPool(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_SirDagonetGooPool", { 0 })
end

function game.SwornSpawnDagonetRageCloud(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_SirDagonetRageCloud", { 0 })
end

function game.SwornSpawnArthurSwordPillar(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_KingArthurSwordPillar", { 0 })
end

function game.SwornSpawnArthurMeteor(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_KingArthurMeteorBlast", { 0 })
end

function game.SwornSpawnDragonMeteor(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_DragonArthurMeteorBlast", { 0 })
end

function game.SwornSpawnMorganaCrystalWeb(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_MorganaCrystalWebHazard", { 0 })
end

function game.SwornSpawnAgravainQuillBlast(projectileData, triggerArgs)
	spawn_sub_projectiles(triggerArgs, "Sworn_LadyAgravainQuillMortarBlast", { 0 })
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
		Fuse = 1.0,
	},
	Sworn_MajorMortoadMortar = {
		Fuse = 1.0,
	},
	Sworn_MortoadJumpSlam = {
	},
	Sworn_MajorMortoadJumpSlam = {
	},
	Sworn_SnakeLunge = {
	},
	Sworn_SnakeSpit = {
	},
	Sworn_BombCasterBomb = {
		Fuse = 0.85,
	},
	Sworn_MajorBombCasterBomb = {
		Fuse = 0.85,
		OnDeathFunctionName = "SwornMajorBombCasterSplit",
	},
	Sworn_MajorBombCasterSplitOrb = {
	},
	Sworn_GooMortarLob = {
		Fuse = 0.1,
		OnDeathFunctionName = "SwornSpawnGooPool",
	},
	Sworn_MajorGooMortarLob = {
		Fuse = 0.1,
		OnDeathFunctionName = "SwornSpawnMajorGooPool",
	},
	Sworn_GooMortarPool = {
	},
	Sworn_MajorGooMortarPool = {
	},
	Sworn_MosquitoSpit = {
	},
	Sworn_MajorMosquitoSpit = {
	},
	Sworn_MajorMosquitoDash = {
	},
	Sworn_ZombieSwipe = {
	},
	Sworn_MajorZombieSwipe = {
		OnDeathFunctionName = "SwornSpawnZombiePoisonCloud",
	},
	Sworn_ZombiePoisonCloud = {
	},
	Sworn_BerserkerWhirlwind = {
	},
	Sworn_MajorBerserkerWhirlwind = {
	},
	Sworn_MajorBerserkerWave = {
	},
	Sworn_ExplodingRatBlast = {
		OnDeathFunctionName = "SwornSpawnExploderPoisonCloud",
	},
	Sworn_ScarecrowPoisonOrb = {
	},
	Sworn_ShielderScarecrowBuff = {
		OnDeathFunctionName = "SwornShielderScarecrowBuff",
	},
	Sworn_PouncerLeap = {
	},
	Sworn_PouncerSlam = {
	},
	Sworn_AbominationSlam = {
	},
	Sworn_MajorAbominationSlam = {
	},
	Sworn_AbominationJumpSlam = {
	},
	Sworn_BeamShooterBeam = {
	},
	Sworn_MajorBeamShooterBeam = {
	},
	Sworn_MajorBeamShooterBurstOrb = {
	},
	Sworn_OceanBiterDiveSplash = {},
	Sworn_OceanBiterBite = {
	},
	Sworn_MajorOceanBiterBite = {
		OnDeathFunctionName = "SwornMajorOceanBiterSplash",
	},
	Sworn_MajorOceanBiterRing = {
	},
	Sworn_WaveWallerWave = {
	},
	Sworn_MajorWaveWallerWave = {
	},
	Sworn_WaveWallerRingSplash = {
	},
	Sworn_MajorWaveWallerRingSplash = {
	},
	Sworn_SwooperGullSwoop = {
	},
	Sworn_HarpoonShooterBolt = {
	},
	Sworn_InkSpitterGlob = {
		OnDeathFunctionName = "SwornSpawnInkPool",
	},
	Sworn_InkSpitterPool = {
	},
	Sworn_IslandMortarLob = {
		Fuse = 0.75,
	},
	Sworn_IslandSwarmerOrb = {
	},
	Sworn_DeepHarborHopMarker = {},
	Sworn_SwordKnightSlash = {
	},
	Sworn_SwordKnightLunge = {
	},
	Sworn_HammerKnightSlam = {
		OnDeathFunctionName = "SwornHammerKnightQuakeRing",
	},
	Sworn_HammerKnightRing = {
	},
	Sworn_HammerKnightQuakeWave = {
	},
	Sworn_HammerKnightSpin = {
	},
	Sworn_BowKnightSniperArrow = {
	},
	Sworn_BowKnightSpreadArrow = {
	},
	Sworn_MageKnightBurstingOrb = {
		OnDeathFunctionName = "SwornMageKnightOrbSplit",
	},
	Sworn_MageKnightSplitFireball = {
	},
	Sworn_MageKnightMortar = {
		Fuse = 0.7,
	},
	Sworn_MageKnightTeleportFlash = {},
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
	Sworn_RavingBlightClawLunge = {
	},
	Sworn_RavingBlightSickleBoomerang = {
	},
	Sworn_RavingBlightMortar = {
		Fuse = 0.85,
		OnDeathFunctionName = "SwornSpawnRavingBlightPoisonCloud",
	},
	Sworn_RavingBlightPoisonCloud = {
	},
	Sworn_MaulerRatJumpSlam = {
	},
	Sworn_MaulerRatSeismicStage1 = {
	},
	Sworn_MaulerRatSeismicStage2 = {
	},
	Sworn_MaulerRatSeismicStage3 = {
	},
	Sworn_MaulerRatCannonShot = {
	},
	Sworn_AbyssalWatcherBeam = {
	},
	Sworn_AbyssalWatcherMortar = {
		Fuse = 0.8,
	},
	Sworn_AbyssalWatcherBite = {
	},
	Sworn_GalvanicWitchOrb = {
	},
	Sworn_GalvanicWitchLightningStrike = {
		Fuse = 0.75,
	},
	Sworn_GalvanicWitchStabClose = {
	},
	Sworn_GalvanicWitchStabFar = {
	},
	Sworn_GalvanicWitchDiveSplash = {
	},
	Sworn_PercivalSlashDash = {
	},
	Sworn_PercivalChargeThrust = {
	},
	Sworn_PercivalSpinSlash = {
	},
	Sworn_PercivalPhantomThrust = {
	},
	Sworn_PercivalGooberMortar = {
		Fuse = 0.8,
		OnDeathFunctionName = "SwornSpawnPercivalGooPool",
	},
	Sworn_PercivalGooPool = {
	},
	-- Sir Gawain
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
	-- Lady Kay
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
	-- Sir Dagonet
	Sworn_SirDagonetBasicSlash = {
	},
	Sworn_SirDagonetMeatHook = {
	},
	Sworn_SirDagonetHookCircle = {
	},
	Sworn_SirDagonetLassoSweep = {
	},
	Sworn_SirDagonetGooMortar = {
		Fuse = 0.75,
		OnDeathFunctionName = "SwornSpawnDagonetGooPool",
	},
	Sworn_SirDagonetGooPool = {
	},
	Sworn_SirDagonetRatBalloon = {
		Fuse = 0.85,
	},
	Sworn_SirDagonetFireworkBarrel = {
		Fuse = 1.05,
	},
	Sworn_SirDagonetRageCloud = {
	},
	Sworn_SirDagonetCleaverJump = {
	},
	-- King Arthur
	Sworn_KingArthurSlash = {
	},
	Sworn_KingArthurSpinSlash = {
	},
	Sworn_KingArthurHolyCrescent = {
	},
	Sworn_KingArthurSolarRing = {
	},
	Sworn_KingArthurSolarBeam = {
	},
	Sworn_KingArthurPhantomBlade = {
	},
	Sworn_KingArthurSwordMarker = {
		Fuse = 0.65,
		OnDeathFunctionName = "SwornSpawnArthurSwordPillar",
	},
	Sworn_KingArthurSwordPillar = {
	},
	Sworn_KingArthurFlameBreath = {
	},
	Sworn_KingArthurMeteorMarker = {
		Fuse = 0.72,
		OnDeathFunctionName = "SwornSpawnArthurMeteor",
	},
	Sworn_KingArthurMeteorBlast = {
	},
	-- Dragon Arthur
	Sworn_DragonArthurBite = {
	},
	Sworn_DragonArthurFistSlam = {
	},
	Sworn_DragonArthurClawSwipe = {
	},
	Sworn_DragonArthurFireBreath = {
	},
	Sworn_DragonArthurStormOrb = {
	},
	Sworn_DragonArthurMeteorMarker = {
		Fuse = 0.7,
		OnDeathFunctionName = "SwornSpawnDragonMeteor",
	},
	Sworn_DragonArthurMeteorBlast = {
	},
	Sworn_DragonArthurRoarBlast = {
	},
	-- Morgana
	Sworn_MorganaSlash = {
	},
	Sworn_MorganaRush = {
	},
	Sworn_MorganaRushExplosion = {
	},
	Sworn_MorganaFaeBolt = {
	},
	Sworn_MorganaBeamRay = {
	},
	Sworn_MorganaCrystalWebMarker = {
		Fuse = 0.65,
		OnDeathFunctionName = "SwornSpawnMorganaCrystalWeb",
	},
	Sworn_MorganaCrystalWebHazard = {
	},
	Sworn_MorganaSharkBolt = {
	},
	Sworn_MorganaReviveBlast = {
	},
	-- Lady Bedivere
	Sworn_LadyBedivereSpearSlash = {
	},
	Sworn_LadyBedivereGunShot = {
	},
	Sworn_LadyBedivereTidalWave = {
	},
	Sworn_LadyBedivereAbyssBubble = {
	},
	Sworn_LadyBedivereEruptionSlam = {
	},
	Sworn_LadyBedivereSharkWave = {
	},
	-- Lady Agravain
	Sworn_LadyAgravainClawSlash = {
	},
	Sworn_LadyAgravainKickShockwave = {
	},
	Sworn_LadyAgravainSwoopRush = {
	},
	Sworn_LadyAgravainQuillBolt = {
	},
	Sworn_LadyAgravainQuillMortarMarker = {
		Fuse = 0.62,
		OnDeathFunctionName = "SwornSpawnAgravainQuillBlast",
	},
	Sworn_LadyAgravainQuillMortarBlast = {
	},
	Sworn_LadyAgravainScreamRing = {
	},
	Sworn_LadyAgravainShadowCloneDash = {
	},
	-- Challenge Entities
	Sworn_CrystalBeaconPulse = {
	},
}

if game.ProjectileData then
	game.OverwriteTableKeys(game.ProjectileData, swornProjectileData)
end
