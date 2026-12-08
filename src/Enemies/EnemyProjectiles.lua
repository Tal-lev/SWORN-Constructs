---@meta _
---@diagnostic disable: lowercase-global

local function rect_points(halfX, halfY)
	return {
		{ X = halfX, Y = halfY },
		{ X = halfX, Y = -halfY },
		{ X = -halfX, Y = -halfY },
		{ X = -halfX, Y = halfY },
	}
end

local projFile = rom.path.combine(rom.paths.Content(), "Game", "Projectiles", "Enemy_BiomeG_Projectiles.sjson")
sjson.hook(projFile, function(data)
	local projectiles = {
		-- AxeThrower: thrown axe that passes through obstacles
		{
			Name = "Sworn_AxeThrowerAxe",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 950,
			Range = 1400,
			Damage = 12,
			CheckObstacleImpact = false,
			UnlimitedObstaclePenetration = true,
			CheckUnitImpact = true,
			UnlimitedUnitPenetration = false,
			DetonateFx = "Sworn_AxeThrowerImpactFx",
			DetonateSound = "/SFX/Enemy Sounds/Bloodless01/EmoteAttacking",
			Thing = {
				Graphic = "Sworn_AxeThrowerAxeFx",
				OffsetZ = 65,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(55, 55),
			},
		},
		{
			Name = "Sworn_MajorAxeThrowerAxe",
			InheritFrom = "Sworn_AxeThrowerAxe",
			Speed = 1100,
			Damage = 16,
			Thing = {
				Graphic = "Sworn_AxeThrowerAxeFx",
				Scale = 1.2,
				OffsetZ = 65,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(65, 65),
			},
		},

		-- Boar: forward charge (pushes player sideways on impact) & stomp
		{
			Name = "Sworn_BoarCharge",
			InheritFrom = "CorruptedShadeMRam",
			AttachToOwner = true,
			RotateWithOwner = true,
			CheckUnitImpact = true,
			CheckObstacleImpact = true,
			ImpactVelocity = 0,
			TotalFuse = 1.6,
			Damage = 14,
			DieWithOwner = true,
			DetonateFx = "Sworn_BoarStompCracksFx",
			Thing = {
				Graphic = "Sworn_BoarChargeShieldFx",
				OffsetZ = 58,
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(110, 65),
			},
		},
		{
			Name = "Sworn_MajorBoarCharge",
			InheritFrom = "Sworn_BoarCharge",
			TotalFuse = 2.0,
			Damage = 20,
			Thing = {
				Graphic = "Sworn_BoarChargeShieldFx",
				Scale = 1.25,
				OffsetZ = 68,
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(135, 80),
			},
		},
		{
			Name = "Sworn_MajorBoarStomp",
			InheritFrom = "1_BaseEnemyProjectileUndestroyable",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 22,
			DamageRadius = 320,
			DamageRadiusScaleY = 0.58,
			UseRadialImpact = true,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_BoarStompCracksFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},

		-- HammerMob: heavy melee slam (Nemesis Special disorient) & Major shockwave
		{
			Name = "Sworn_HammerMobSwing",
			InheritFrom = "1_BaseEnemyProjectileUndestroyable",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 18,
			DamageRadius = 220,
			DamageRadiusScaleY = 0.58,
			ImpactVelocity = 1400,
			UseRadialImpact = true,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_HammerMobGroundCracksFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
			Effects = {
				{
					Name = "HeroOnHitStun",
					Duration = 0.5,
					DisableMove = true,
					DisableRotate = true,
					DisableAttack = true,
					Active = true,
					CanAffectInvulnerable = false,
					Cancelable = false,
					FrontFx = "DionysusStunnedFx",
				},
				{
					Name = "KnockbackGrip",
					Type = "GRIP",
					Duration = 0.1,
					Modifier = 0.01,
					HaltOnEnd = true,
					Active = true,
					CanAffectInvulnerable = true,
				},
			},
		},
		{
			Name = "Sworn_MajorHammerMobSwing",
			InheritFrom = "Sworn_HammerMobSwing",
			Damage = 24,
			DamageRadius = 280,
		},
		{
			Name = "Sworn_MajorHammerMobShockwave",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 750,
			Range = 900,
			Damage = 20,
			DamageRadius = 180,
			DamageRadiusScaleY = 0.58,
			ImpactVelocity = 1400,
			CheckObstacleImpact = false,
			UnlimitedObstaclePenetration = true,
			UnlimitedUnitPenetration = true,
			DetonateFx = "Sworn_HammerMobGroundCracksFx",
			Thing = {
				Graphic = "Sworn_HammerMobShockwaveFx",
				OffsetZ = 15,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(80, 60),
			},
			Effects = {
				{
					Name = "HeroOnHitStun",
					Duration = 0.5,
					DisableMove = true,
					DisableRotate = true,
					DisableAttack = true,
					Active = true,
					CanAffectInvulnerable = false,
					Cancelable = false,
					FrontFx = "DionysusStunnedFx",
				},
				{
					Name = "KnockbackGrip",
					Type = "GRIP",
					Duration = 0.1,
					Modifier = 0.01,
					HaltOnEnd = true,
					Active = true,
					CanAffectInvulnerable = true,
				},
			},
		},

		-- Mortoad: lobbed mortar & hop slam
		{
			Name = "Sworn_MortoadMortar",
			InheritFrom = "BloodlessGrenadierRanged",
			Type = "LOB",
			AutoAdjustForTarget = true,
			Speed = 1100,
			Gravity = 3200,
			CheckObstacleImpact = false,
			Damage = 14,
			DamageRadius = 240,
			DamageRadiusScaleY = 0.58,
			StartFuseOnTouchdown = true,
			Fuse = 0.35,
			DetonateFx = "Sworn_MortoadExplosionFx",
			Thing = {
				Graphic = "Sworn_MortoadProjectileFx",
				OffsetZ = 40,
				AttachedAnim = "null",
			},
		},
		{
			Name = "Sworn_MajorMortoadMortar",
			InheritFrom = "Sworn_MortoadMortar",
			Damage = 20,
			DamageRadius = 300,
			Thing = {
				Graphic = "Sworn_MortoadProjectileFx",
				Scale = 1.2,
				OffsetZ = 45,
				AttachedAnim = "null",
			},
		},
		{
			Name = "Sworn_MortoadJumpSlam",
			InheritFrom = "1_BaseEnemyProjectileUndestroyable",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 0,
			DamageRadius = 0,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "DustPuffB",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_MajorMortoadJumpSlam",
			InheritFrom = "Sworn_MortoadJumpSlam",
			Damage = 0,
			DamageRadius = 0,
		},

		-- Snake: forward lunge & ranged spit
		{
			Name = "Sworn_SnakeLunge",
			InheritFrom = "CorruptedShadeMRam",
			AttachToOwner = true,
			RotateWithOwner = true,
			CheckUnitImpact = true,
			CheckObstacleImpact = true,
			TotalFuse = 0.45,
			Damage = 10,
			DieWithOwner = true,
			DetonateFx = "Sworn_AxeThrowerImpactFx",
			Thing = {
				Graphic = "Sworn_SnakeLungeShieldFx",
				OffsetZ = 45,
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(85, 50),
			},
		},
		{
			Name = "Sworn_SnakeSpit",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 1000,
			Range = 900,
			Damage = 9,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_AxeThrowerImpactFx",
			Thing = {
				Graphic = "Sworn_SnakeLungeWispRedFx",
				OffsetZ = 50,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(40, 40),
			},
		},
	}

	for _, proj in ipairs(projectiles) do
		table.insert(data.Projectiles, proj)
	end
end)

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

local swornProjectileData = {
	Sworn_AxeThrowerAxe = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.25, LerpTime = 0 } },
	},
	Sworn_MajorAxeThrowerAxe = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.25, LerpTime = 0 } },
	},
	Sworn_BoarCharge = {
		OnHitFunctionNames = { "SwornBoarChargeSidePush" },
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.15, LerpTime = 0 } },
	},
	Sworn_MajorBoarCharge = {
		OnHitFunctionNames = { "SwornBoarChargeSidePush" },
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.12, LerpTime = 0 } },
	},
	Sworn_MajorBoarStomp = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.12, LerpTime = 0 } },
	},
	Sworn_HammerMobSwing = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.15, LerpTime = 0 } },
	},
	Sworn_MajorHammerMobSwing = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.12, LerpTime = 0 } },
	},
	Sworn_MajorHammerMobShockwave = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.15, LerpTime = 0 } },
	},
	Sworn_MortoadMortar = {
		Fuse = 0.35,
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.2, LerpTime = 0 } },
	},
	Sworn_MajorMortoadMortar = {
		Fuse = 0.35,
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.15, LerpTime = 0 } },
	},
	Sworn_MortoadJumpSlam = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.2, LerpTime = 0 } },
	},
	Sworn_MajorMortoadJumpSlam = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.15, LerpTime = 0 } },
	},
	Sworn_SnakeLunge = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.25, LerpTime = 0 } },
	},
	Sworn_SnakeSpit = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.3, LerpTime = 0 } },
	},
}

if game.ProjectileData then
	game.OverwriteTableKeys(game.ProjectileData, swornProjectileData)
end
