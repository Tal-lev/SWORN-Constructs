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
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			GroupName = "FX_Standing_Add",
			ImpactLineOfSight = true,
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
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			Damage = 14,
			DamageRadius = 240,
			DamageRadiusScaleY = 0.58,
			StartFuseOnTouchdown = true,
			Fuse = 1.0,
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
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			GroupName = "FX_Standing_Add",
			ImpactLineOfSight = true,
			ImpactVelocity = 1500,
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

		-- Cornwall Township: BombCaster & MajorBombCaster
		{
			Name = "Sworn_BombCasterBomb",
			InheritFrom = "BloodlessGrenadierRanged",
			Type = "LOB",
			AutoAdjustForTarget = true,
			Speed = 950,
			Gravity = 2800,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			Damage = 14,
			DamageRadius = 210,
			DamageRadiusScaleY = 0.58,
			StartFuseOnTouchdown = true,
			Fuse = 0.85,
			DetonateFx = "Sworn_BombCasterExplosionFx",
			Thing = {
				Graphic = "Sworn_BombCasterProjectileFx",
				OffsetZ = 40,
				AttachedAnim = "Sworn_BombCasterTrailFx",
			},
		},
		{
			Name = "Sworn_MajorBombCasterBomb",
			InheritFrom = "Sworn_BombCasterBomb",
			Damage = 18,
			DamageRadius = 250,
			Thing = {
				Graphic = "Sworn_BombCasterProjectileFx",
				Scale = 1.2,
				OffsetZ = 45,
				AttachedAnim = "Sworn_BombCasterTrailFx",
			},
		},
		{
			Name = "Sworn_MajorBombCasterSplitOrb",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 520,
			Range = 420,
			Damage = 10,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_BombCasterExplosionRingFx",
			Thing = {
				Graphic = "Sworn_MajorBombCasterSplitFx",
				OffsetZ = 45,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(36, 36),
			},
		},

		-- Cornwall Township: GooMortar & MajorGooMortar
		{
			Name = "Sworn_GooMortarLob",
			InheritFrom = "BloodlessGrenadierRanged",
			Type = "LOB",
			AutoAdjustForTarget = true,
			Speed = 1000,
			Gravity = 3000,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			Damage = 11,
			DamageRadius = 175,
			DamageRadiusScaleY = 0.58,
			StartFuseOnTouchdown = true,
			Fuse = 0.1,
			DetonateFx = "Sworn_GooMortarSplashFx",
			Thing = {
				Graphic = "Sworn_GooMortarProjectileFx",
				OffsetZ = 40,
				AttachedAnim = "null",
			},
		},
		{
			Name = "Sworn_MajorGooMortarLob",
			InheritFrom = "Sworn_GooMortarLob",
			Damage = 15,
			DamageRadius = 215,
			Thing = {
				Graphic = "Sworn_GooMortarProjectileFx",
				Scale = 1.2,
				OffsetZ = 45,
				AttachedAnim = "null",
			},
		},
		{
			Name = "Sworn_GooMortarPool",
			InheritFrom = "1_BaseEnemyProjectileUnblockable",
			Type = "INSTANT",
			GroupName = "FX_Terrain",
			Range = 0,
			CheckObstacleImpact = false,
			CheckObstacleImpactOnDetonation = false,
			CheckUnitImpact = false,
			UnlimitedUnitPenetration = true,
			DamageRadius = 170,
			DamageRadiusScaleX = 1.0,
			DamageRadiusScaleY = 0.58,
			TotalFuse = 4.0,
			Fuse = 0.45,
			ImmunityDuration = 0.4,
			MultiDetonate = true,
			Damage = 4,
			Effects = {
				{
					Name = "SwornGooSlow",
					Type = "SPEED",
					Duration = 0.7,
					Modifier = 0.55,
					Active = true,
					CanAffectInvulnerable = false,
					FrontFx = "null",
				},
			},
			Thing = {
				Graphic = "Sworn_GooMortarPoolFx",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_MajorGooMortarPool",
			InheritFrom = "Sworn_GooMortarPool",
			DamageRadius = 215,
			TotalFuse = 5.0,
			Damage = 6,
			Thing = {
				Graphic = "Sworn_GooMortarPoolFx",
				Scale = 1.25,
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},

		-- Cornwall Township: Mosquito & MajorMosquito
		{
			Name = "Sworn_MosquitoSpit",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 1050,
			Range = 1100,
			Damage = 10,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_GooMortarSplashFx",
			Thing = {
				Graphic = "Sworn_MosquitoSpitFx",
				OffsetZ = 65,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(38, 38),
			},
		},
		{
			Name = "Sworn_MajorMosquitoSpit",
			InheritFrom = "Sworn_MosquitoSpit",
			Speed = 1200,
			Damage = 12,
			Thing = {
				Graphic = "Sworn_MosquitoSpitFx",
				Scale = 1.15,
				OffsetZ = 70,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(44, 44),
			},
		},
		{
			Name = "Sworn_MajorMosquitoDash",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			GroupName = "FX_Standing_Add",
			ImpactLineOfSight = true,
			ImpactVelocity = 1500,
			AttachToOwner = true,
			RotateWithOwner = true,
			CheckUnitImpact = true,
			CheckObstacleImpact = true,
			TotalFuse = 0.45,
			Damage = 12,
			DieWithOwner = true,
			DetonateFx = "Sworn_AxeThrowerImpactFx",
			Thing = {
				Graphic = "Sworn_MosquitoDashFx",
				OffsetZ = 60,
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(75, 45),
			},
		},

		-- Cornwall Township: Zombie & MajorZombie
		{
			Name = "Sworn_ZombieSwipe",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.12,
			Damage = 12,
			DamageRadius = 155,
			DamageRadiusScaleY = 0.58,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_ZombieSlashFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 50,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_MajorZombieSwipe",
			InheritFrom = "Sworn_ZombieSwipe",
			Damage = 17,
			DamageRadius = 195,
		},
		{
			Name = "Sworn_ZombiePoisonCloud",
			InheritFrom = "1_BaseEnemyProjectileUnblockable",
			Type = "INSTANT",
			GroupName = "FX_Terrain",
			Range = 0,
			CheckObstacleImpact = false,
			CheckObstacleImpactOnDetonation = false,
			CheckUnitImpact = false,
			UnlimitedUnitPenetration = true,
			DamageRadius = 175,
			DamageRadiusScaleX = 1.0,
			DamageRadiusScaleY = 0.58,
			TotalFuse = 3.5,
			Fuse = 0.45,
			ImmunityDuration = 0.4,
			MultiDetonate = true,
			Damage = 5,
			Thing = {
				Graphic = "Sworn_ZombiePoisonCloudFx",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},

		-- Cornwall Township: Berserker & MajorBerserker
		{
			Name = "Sworn_BerserkerWhirlwind",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			AttachToOwner = true,
			Speed = 0,
			Range = 0,
			TotalFuse = 2.0,
			Fuse = 0.35,
			MultiDetonate = true,
			ImmunityDuration = 0.3,
			UnlimitedUnitPenetration = true,
			NumPenetrations = 99999,
			Damage = 8,
			DamageRadius = 195,
			DamageRadiusScaleY = 0.58,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DieWithOwner = true,
			Thing = {
				Graphic = "Sworn_BerserkerWhirlwindFx",
				OffsetZ = 50,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_MajorBerserkerWhirlwind",
			InheritFrom = "Sworn_BerserkerWhirlwind",
			TotalFuse = 2.4,
			Fuse = 0.3,
			ImmunityDuration = 0.25,
			Damage = 11,
			DamageRadius = 235,
			Thing = {
				Graphic = "Sworn_BerserkerWhirlwindFx",
				Scale = 1.2,
				OffsetZ = 55,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_MajorBerserkerWave",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 880,
			Range = 750,
			Damage = 12,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_AxeThrowerImpactFx",
			Thing = {
				Graphic = "Sworn_MajorBerserkerWaveFx",
				OffsetZ = 45,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(65, 55),
			},
		},

		-- Cornwall Township: ExplodingRat
		{
			Name = "Sworn_ExplodingRatBlast",
			InheritFrom = "1_BaseEnemyProjectileUndestroyable",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 24,
			DamageRadius = 250,
			DamageRadiusScaleY = 0.58,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_ExplodingRatExplosionFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},

		-- Cornwall Township: Scarecrow & ShielderScarecrow
		{
			Name = "Sworn_ScarecrowPoisonOrb",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 640,
			Range = 900,
			Damage = 10,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_GooMortarSplashFx",
			Thing = {
				Graphic = "Sworn_ScarecrowPoisonOrbFx",
				OffsetZ = 55,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(38, 38),
			},
		},
		{
			Name = "Sworn_ShielderScarecrowBuff",
			InheritFrom = "1_BaseEnemyProjectileUndestroyable",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 0,
			DamageRadius = 0,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_ShielderScarecrowBuffFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},

		-- Cornwall Township: Pouncer
		{
			Name = "Sworn_PouncerLeap",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			GroupName = "FX_Standing_Add",
			ImpactLineOfSight = true,
			ImpactVelocity = 1500,
			AttachToOwner = true,
			RotateWithOwner = true,
			CheckUnitImpact = true,
			CheckObstacleImpact = true,
			TotalFuse = 0.55,
			Damage = 13,
			DieWithOwner = true,
			DetonateFx = "Sworn_PouncerSlamFx",
			Thing = {
				Graphic = "Sworn_PouncerLeapFx",
				OffsetZ = 45,
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(85, 55),
			},
		},
		{
			Name = "Sworn_PouncerSlam",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 14,
			DamageRadius = 185,
			DamageRadiusScaleY = 0.58,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_PouncerSlamFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},

		-- Deep Harbor: Abomination & MajorAbomination
		{
			Name = "Sworn_AbominationSlam",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.08,
			Damage = 13,
			DamageRadius = 190,
			DamageRadiusScaleY = 0.58,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_AbominationSlamFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_MajorAbominationSlam",
			InheritFrom = "Sworn_AbominationSlam",
			Damage = 17,
			DamageRadius = 230,
			DetonateFx = "Sworn_MajorAbominationSlamFx",
		},
		{
			Name = "Sworn_AbominationJumpSlam",
			InheritFrom = "Sworn_AbominationSlam",
			Damage = 11,
			DamageRadius = 160,
		},

		-- Deep Harbor: BeamShooter & MajorBeamShooter
		{
			Name = "Sworn_BeamShooterBeam",
			InheritFrom = "1_BaseEnemyProjectileUnblockable",
			Type = "BEAM",
			AutoAdjustForTarget = true,
			DieWithOwner = true,
			RotateWithOwner = true,
			CheckUnitImpact = true,
			CheckObstacleImpact = true,
			MultipleUnitCollisions = true,
			MultipleObstacleCollisions = true,
			UnlimitedUnitPenetration = true,
			NumPenetrations = 99999,
			Range = 1300,
			Speed = 0,
			Damage = 9,
			MultiDetonate = true,
			ImmunityDuration = 0.4,
			Fuse = 0.4,
			TotalFuse = 1.6,
			DrawAsBeam = true,
			GroupName = "FX_Standing_Add",
			TipFx = "Sworn_BeamShooterTipFx",
			AttachToOwner = true,
			DissipateFx = "Sworn_BeamShooterEndFx",
			Thing = {
				Graphic = "Sworn_BeamShooterBeamFx",
				OffsetZ = 65,
				AttachedAnim = "null",
				Points = rect_points(22, 22),
			},
		},
		{
			Name = "Sworn_MajorBeamShooterBeam",
			InheritFrom = "Sworn_BeamShooterBeam",
			Damage = 11,
			TotalFuse = 1.8,
			Thing = {
				Graphic = "Sworn_MajorBeamShooterBeamFx",
				OffsetZ = 75,
				AttachedAnim = "null",
				Points = rect_points(26, 26),
			},
		},
		{
			Name = "Sworn_MajorBeamShooterBurstOrb",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 820,
			Range = 950,
			Damage = 11,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_BeamShooterEndFx",
			Thing = {
				Graphic = "Sworn_MajorBeamShooterBurstOrbFx",
				OffsetZ = 65,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(42, 42),
			},
		},

		-- Deep Harbor: OceanBiter & MajorOceanBiter
		{
			Name = "Sworn_OceanBiterDiveSplash",
			InheritFrom = "1_BaseEnemyProjectileUndestroyable",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 0,
			DamageRadius = 0,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_OceanDiveSplashFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_OceanBiterBite",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.08,
			Damage = 14,
			DamageRadius = 175,
			DamageRadiusScaleY = 0.58,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_OceanBiterBiteFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 45,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_MajorOceanBiterBite",
			InheritFrom = "Sworn_OceanBiterBite",
			Damage = 18,
			DamageRadius = 210,
		},
		{
			Name = "Sworn_MajorOceanBiterRing",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 11,
			DamageRadius = 250,
			DamageRadiusScaleY = 0.58,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_MajorOceanBiterSplashFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},

		-- Deep Harbor: WaveWaller & MajorWaveWaller
		{
			Name = "Sworn_WaveWallerWave",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 620,
			Range = 1050,
			Damage = 12,
			CheckObstacleImpact = false,
			UnlimitedObstaclePenetration = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_WaveWallerImpactFx",
			Thing = {
				Graphic = "Sworn_WaveWallerWaveFx",
				OffsetZ = 35,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(75, 65),
			},
		},
		{
			Name = "Sworn_MajorWaveWallerWave",
			InheritFrom = "Sworn_WaveWallerWave",
			Speed = 700,
			Damage = 15,
			Thing = {
				Graphic = "Sworn_MajorWaveWallerWaveFx",
				Scale = 1.2,
				OffsetZ = 40,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(90, 75),
			},
		},
		{
			Name = "Sworn_WaveWallerRingSplash",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.06,
			Damage = 11,
			DamageRadius = 260,
			DamageRadiusScaleY = 0.58,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_WaveWallerRingFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_MajorWaveWallerRingSplash",
			InheritFrom = "Sworn_WaveWallerRingSplash",
			Damage = 14,
			DamageRadius = 310,
		},

		-- Deep Harbor: SwooperGull
		{
			Name = "Sworn_SwooperGullSwoop",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			GroupName = "FX_Standing_Add",
			ImpactLineOfSight = true,
			ImpactVelocity = 1500,
			AttachToOwner = true,
			RotateWithOwner = true,
			CheckUnitImpact = true,
			CheckObstacleImpact = true,
			TotalFuse = 0.65,
			Damage = 10,
			DieWithOwner = true,
			DetonateFx = "Sworn_AxeThrowerImpactFx",
			Thing = {
				Graphic = "Sworn_SwooperGullSwoopFx",
				OffsetZ = 65,
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(85, 55),
			},
		},

		-- Deep Harbor: HarpoonShooter
		{
			Name = "Sworn_HarpoonShooterBolt",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 1650,
			Range = 1450,
			Damage = 14,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_HarpoonImpactFx",
			Thing = {
				Graphic = "Sworn_HarpoonBoltFx",
				OffsetZ = 60,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(55, 32),
			},
		},

		-- Deep Harbor: InkSpitter
		{
			Name = "Sworn_InkSpitterGlob",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 760,
			Range = 800,
			Damage = 9,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_InkSpitSplashFx",
			Effects = {
				{
					Name = "SwornInkSlow",
					Type = "SPEED",
					Duration = 0.8,
					Modifier = 0.65,
					Active = true,
					CanAffectInvulnerable = false,
					FrontFx = "null",
				},
			},
			Thing = {
				Graphic = "Sworn_InkSpitGlobFx",
				OffsetZ = 50,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(40, 40),
			},
		},
		{
			Name = "Sworn_InkSpitterPool",
			InheritFrom = "1_BaseEnemyProjectileUnblockable",
			Type = "INSTANT",
			GroupName = "FX_Terrain",
			Range = 0,
			CheckObstacleImpact = false,
			CheckObstacleImpactOnDetonation = false,
			CheckUnitImpact = false,
			UnlimitedUnitPenetration = true,
			DamageRadius = 110,
			DamageRadiusScaleX = 1.0,
			DamageRadiusScaleY = 0.58,
			TotalFuse = 2.5,
			Fuse = 0.45,
			ImmunityDuration = 0.4,
			MultiDetonate = true,
			Damage = 2,
			Effects = {
				{
					Name = "SwornInkSlow",
					Type = "SPEED",
					Duration = 0.8,
					Modifier = 0.65,
					Active = true,
					CanAffectInvulnerable = false,
					FrontFx = "null",
				},
			},
			Thing = {
				Graphic = "Sworn_InkSpitPoolFx",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},

		-- Deep Harbor: IslandMortar
		{
			Name = "Sworn_IslandMortarLob",
			InheritFrom = "BloodlessGrenadierRanged",
			Type = "LOB",
			AutoAdjustForTarget = true,
			Speed = 1050,
			Gravity = 3000,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			Damage = 12,
			DamageRadius = 210,
			DamageRadiusScaleY = 0.58,
			StartFuseOnTouchdown = true,
			Fuse = 0.75,
			DetonateFx = "Sworn_IslandMortarExplosionFx",
			Thing = {
				Graphic = "Sworn_IslandMortarProjFx",
				OffsetZ = 40,
				AttachedAnim = "null",
			},
		},

		-- Deep Harbor: IslandSwarmer & hop helper
		{
			Name = "Sworn_IslandSwarmerOrb",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 880,
			Range = 900,
			Damage = 7,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_WaveWallerImpactFx",
			Thing = {
				Graphic = "Sworn_IslandSwarmerOrbFx",
				OffsetZ = 50,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(34, 34),
			},
		},
		{
			Name = "Sworn_DeepHarborHopMarker",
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

		-- Camelot: SwordKnight
		{
			Name = "Sworn_SwordKnightSlash",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.08,
			Damage = 14,
			DamageRadius = 175,
			DamageRadiusScaleY = 0.58,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_SwordKnightSlashFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 55,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_SwordKnightLunge",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			GroupName = "FX_Standing_Add",
			ImpactLineOfSight = true,
			ImpactVelocity = 1500,
			AttachToOwner = true,
			RotateWithOwner = true,
			CheckUnitImpact = true,
			CheckObstacleImpact = true,
			TotalFuse = 0.5,
			Damage = 17,
			DieWithOwner = true,
			DetonateFx = "Sworn_SwordKnightSlashFx",
			Thing = {
				Graphic = "Sworn_SwordKnightLungeFx",
				OffsetZ = 55,
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(95, 55),
			},
		},

		-- Camelot: HammerKnight
		{
			Name = "Sworn_HammerKnightSlam",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.08,
			Damage = 18,
			DamageRadius = 210,
			DamageRadiusScaleY = 0.58,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_HammerKnightSlamFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_HammerKnightRing",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.08,
			Damage = 12,
			DamageRadius = 330,
			DamageRadiusScaleY = 0.58,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_HammerKnightQuakeRingFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_HammerKnightQuakeWave",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 760,
			Range = 850,
			Damage = 11,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_HammerKnightSlamRingFx",
			Thing = {
				Graphic = "Sworn_HammerKnightQuakeWaveFx",
				OffsetZ = 35,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(65, 55),
			},
		},
		{
			Name = "Sworn_HammerKnightSpin",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			AttachToOwner = true,
			Speed = 0,
			Range = 0,
			TotalFuse = 2.2,
			Fuse = 0.32,
			MultiDetonate = true,
			ImmunityDuration = 0.28,
			UnlimitedUnitPenetration = true,
			NumPenetrations = 99999,
			Damage = 11,
			DamageRadius = 220,
			DamageRadiusScaleY = 0.58,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DieWithOwner = true,
			Thing = {
				Graphic = "Sworn_HammerKnightSpinFx",
				OffsetZ = 55,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},

		-- Camelot: BowKnight
		{
			Name = "Sworn_BowKnightSniperArrow",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 1850,
			Range = 1550,
			Damage = 17,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_BowKnightArrowImpactFx",
			Thing = {
				Graphic = "Sworn_BowKnightSniperArrowFx",
				OffsetZ = 60,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(55, 32),
			},
		},
		{
			Name = "Sworn_BowKnightSpreadArrow",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 1250,
			Range = 1150,
			Damage = 11,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_BowKnightArrowImpactFx",
			Thing = {
				Graphic = "Sworn_BowKnightSpreadArrowFx",
				OffsetZ = 60,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(46, 30),
			},
		},

		-- Camelot: MageKnight
		{
			Name = "Sworn_MageKnightBurstingOrb",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 620,
			Range = 850,
			Damage = 13,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_MageKnightMortarExplosionFx",
			Thing = {
				Graphic = "Sworn_MageKnightBurstingOrbFx",
				OffsetZ = 60,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(50, 50),
			},
		},
		{
			Name = "Sworn_MageKnightSplitFireball",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 580,
			Range = 550,
			Damage = 9,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_BowKnightArrowImpactFx",
			Thing = {
				Graphic = "Sworn_MageKnightSplitFireballFx",
				OffsetZ = 55,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(38, 38),
			},
		},
		{
			Name = "Sworn_MageKnightMortar",
			InheritFrom = "BloodlessGrenadierRanged",
			Type = "LOB",
			AutoAdjustForTarget = true,
			Speed = 1100,
			Gravity = 3100,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			Damage = 12,
			DamageRadius = 215,
			DamageRadiusScaleY = 0.58,
			StartFuseOnTouchdown = true,
			Fuse = 0.7,
			DetonateFx = "Sworn_MageKnightMortarExplosionFx",
			Thing = {
				Graphic = "Sworn_MageKnightMortarFx",
				OffsetZ = 45,
				AttachedAnim = "null",
			},
		},
		{
			Name = "Sworn_MageKnightTeleportFlash",
			InheritFrom = "1_BaseEnemyProjectileUndestroyable",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 0,
			DamageRadius = 0,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_MageKnightTeleportFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 55,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},

		-- Wirral Forest Miniboss 1: The Treant Scourge (Bane of Crows)
		{
			Name = "Sworn_TreantScourgeBeam",
			InheritFrom = "1_BaseEnemyProjectileUnblockable",
			Type = "BEAM",
			AutoAdjustForTarget = true,
			DieWithOwner = true,
			RotateWithOwner = true,
			CheckUnitImpact = true,
			CheckObstacleImpact = true,
			MultipleUnitCollisions = true,
			MultipleObstacleCollisions = true,
			UnlimitedUnitPenetration = true,
			NumPenetrations = 99999,
			Range = 1600,
			Speed = 0,
			Damage = 14,
			MultiDetonate = true,
			ImmunityDuration = 0.45,
			Fuse = 0.45,
			TotalFuse = 2.6,
			DrawAsBeam = true,
			GroupName = "FX_Standing_Add",
			AttachToOwner = true,
			TipFx = "Sworn_TreantBeamTipFx",
			DissipateFx = "Sworn_TreantBeamEndFx",
			Thing = {
				Graphic = "Sworn_TreantBeamFx",
				OffsetZ = 110,
				AttachedAnim = "null",
				Points = rect_points(28, 28),
			},
		},
		{
			Name = "Sworn_TreantScourgeVolley",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 880,
			Range = 1450,
			Damage = 18,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_TreantVolleyImpactFx",
			Thing = {
				Graphic = "Sworn_TreantVolleyProjFx",
				OffsetZ = 75,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(52, 34),
			},
		},
		{
			Name = "Sworn_TreantScourgeMortar",
			InheritFrom = "BloodlessGrenadierRanged",
			Type = "LOB",
			AutoAdjustForTarget = true,
			Speed = 1050,
			Gravity = 2800,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			Damage = 20,
			DamageRadius = 240,
			DamageRadiusScaleY = 0.58,
			StartFuseOnTouchdown = true,
			Fuse = 0.75,
			DetonateFx = "Sworn_TreantMortarImpactFx",
			Thing = {
				Graphic = "Sworn_TreantMortarProjFx",
				OffsetZ = 60,
				AttachedAnim = "null",
			},
		},
		{
			Name = "Sworn_TreantScourgeJumpSlam",
			InheritFrom = "1_BaseEnemyProjectileUndestroyable",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 26,
			DamageRadius = 280,
			DamageRadiusScaleY = 0.58,
			ImpactVelocity = 1200,
			UseRadialImpact = true,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_TreantJumpSlamFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},

		-- Wirral Forest Miniboss 2: The Questing Beast
		{
			Name = "Sworn_QuestingBeastTrailShot",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 920,
			Range = 1500,
			Damage = 18,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_QBTrailShotImpactFx",
			Thing = {
				Graphic = "Sworn_QBTrailShotProjFx",
				OffsetZ = 80,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(48, 42),
			},
		},
		{
			Name = "Sworn_QuestingBeastMortar",
			InheritFrom = "BloodlessGrenadierRanged",
			Type = "LOB",
			AutoAdjustForTarget = true,
			Speed = 1000,
			Gravity = 2600,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			Damage = 20,
			DamageRadius = 280,
			DamageRadiusScaleY = 0.58,
			StartFuseOnTouchdown = true,
			Fuse = 0.75,
			DetonateFx = "Sworn_QBMortarExplosionFx",
			Thing = {
				Graphic = "Sworn_QBMortarProjFx",
				OffsetZ = 70,
				AttachedAnim = "null",
			},
		},
		{
			Name = "Sworn_QuestingBeastTailSpin",
			InheritFrom = "1_BaseEnemyProjectileUndestroyable",
			Type = "STRAIGHT",
			AttachToOwner = true,
			Speed = 0,
			Range = 0,
			Fuse = 0.12,
			Damage = 26,
			DamageRadius = 380,
			DamageRadiusScaleY = 0.58,
			ImpactVelocity = 1100,
			UseRadialImpact = true,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_QBTailSpinImpactFx",
			Thing = {
				Graphic = "Sworn_QBTailSpinFx",
				OffsetZ = 55,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_QuestingBeastLeapSlam",
			InheritFrom = "1_BaseEnemyProjectileUndestroyable",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 22,
			DamageRadius = 260,
			DamageRadiusScaleY = 0.58,
			ImpactVelocity = 1000,
			UseRadialImpact = true,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_QBLeapLandingFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},

		-- Cornwall Township Miniboss 1: The Raving Blight (Farris)
		{
			Name = "Sworn_RavingBlightClawLunge",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.08,
			Damage = 14,
			DamageRadius = 155,
			DamageRadiusScaleY = 0.6,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_RavingBlightClawSlashFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 55,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_RavingBlightSickleBoomerang",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "HOMING",
			Speed = 950,
			Range = 1050,
			Damage = 12,
			DamageRadius = 90,
			DamageRadiusScaleY = 0.65,
			CheckObstacleImpact = false,
			UnlimitedObstaclePenetration = true,
			CheckUnitImpact = true,
			UnlimitedUnitPenetration = true,
			NumPenetrations = 999,
			RepeatHitOnReturn = true,
			ReturnToOwnerAfterInactiveSeconds = 0.3,
			ImpactFx = "Sworn_RavingBlightSickleImpactFx",
			DetonateFx = "Sworn_RavingBlightSickleImpactFx",
			Thing = {
				Graphic = "Sworn_RavingBlightSickleSpinFx",
				OffsetZ = 70,
				AttachedAnim = "null",
				RotateGeometry = false,
				Grip = 999999,
				Points = rect_points(70, 70),
			},
		},
		{
			Name = "Sworn_RavingBlightMortar",
			InheritFrom = "BloodlessGrenadierRanged",
			Type = "LOB",
			AutoAdjustForTarget = true,
			Speed = 900,
			Gravity = 2400,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			Damage = 10,
			DamageRadius = 210,
			DamageRadiusScaleY = 0.58,
			StartFuseOnTouchdown = true,
			Fuse = 0.85,
			DetonateFx = "Sworn_RavingBlightMortarImpactFx",
			Thing = {
				Graphic = "Sworn_RavingBlightMortarOrbFx",
				OffsetZ = 60,
				AttachedAnim = "null",
			},
		},
		{
			Name = "Sworn_RavingBlightPoisonCloud",
			InheritFrom = "Sworn_GooMortarPool",
			DamageRadius = 210,
			DamageRadiusScaleX = 1.0,
			DamageRadiusScaleY = 0.58,
			TotalFuse = 6.5,
			Fuse = 0.55,
			ImmunityDuration = 0.45,
			MultiDetonate = true,
			Damage = 5,
			Thing = {
				Graphic = "Sworn_RavingBlightPoisonCloudFx",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},

		-- Cornwall Township Miniboss 2: Duo Mauler Rat (Slammer)
		{
			Name = "Sworn_MaulerRatJumpSlam",
			InheritFrom = "1_BaseEnemyProjectileUndestroyable",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.08,
			Damage = 20,
			DamageRadius = 235,
			DamageRadiusScaleY = 0.58,
			ImpactVelocity = 1150,
			UseRadialImpact = true,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_MaulerRatJumpSlamFx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_MaulerRatSeismicStage1",
			InheritFrom = "1_BaseEnemyProjectileUndestroyable",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.06,
			Damage = 14,
			DamageRadius = 220,
			DamageRadiusScaleY = 0.58,
			ImpactVelocity = 900,
			UseRadialImpact = true,
			CheckObstacleImpact = false,
			DetonateFx = "Sworn_MaulerRatSeismicStage1Fx",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
				AttachedAnim = "null",
				Points = { { X = 0, Y = 0 } },
			},
		},
		{
			Name = "Sworn_MaulerRatSeismicStage2",
			InheritFrom = "Sworn_MaulerRatSeismicStage1",
			Damage = 16,
			DamageRadius = 340,
			DetonateFx = "Sworn_MaulerRatSeismicStage2Fx",
		},
		{
			Name = "Sworn_MaulerRatSeismicStage3",
			InheritFrom = "Sworn_MaulerRatSeismicStage1",
			Damage = 18,
			DamageRadius = 480,
			ImpactVelocity = 1200,
			DetonateFx = "Sworn_MaulerRatSeismicStage3Fx",
		},
		{
			Name = "Sworn_MaulerRatCannonShot",
			InheritFrom = "1_BaseEnemyProjectile",
			Type = "STRAIGHT",
			Speed = 1350,
			Range = 900,
			Damage = 16,
			DamageRadius = 220,
			DamageRadiusScaleY = 0.58,
			ImpactVelocity = 950,
			UseRadialImpact = true,
			CheckObstacleImpact = true,
			CheckUnitImpact = true,
			DetonateFx = "Sworn_MaulerRatCannonBlastFx",
			Thing = {
				Graphic = "Sworn_MaulerRatCannonOrbFx",
				OffsetZ = 80,
				AttachedAnim = "null",
				RotateGeometry = true,
				Grip = 999999,
				Points = rect_points(54, 46),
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
		Fuse = 1.0,
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.2, LerpTime = 0 } },
	},
	Sworn_MajorMortoadMortar = {
		Fuse = 1.0,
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
	Sworn_BombCasterBomb = {
		Fuse = 0.85,
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.2, LerpTime = 0 } },
	},
	Sworn_MajorBombCasterBomb = {
		Fuse = 0.85,
		OnDeathFunctionName = "SwornMajorBombCasterSplit",
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.16, LerpTime = 0 } },
	},
	Sworn_MajorBombCasterSplitOrb = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.28, LerpTime = 0 } },
	},
	Sworn_GooMortarLob = {
		Fuse = 0.1,
		OnDeathFunctionName = "SwornSpawnGooPool",
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.22, LerpTime = 0 } },
	},
	Sworn_MajorGooMortarLob = {
		Fuse = 0.1,
		OnDeathFunctionName = "SwornSpawnMajorGooPool",
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_GooMortarPool = {
		HitSimSlowParameters = { { ScreenPreWait = 0.01, Fraction = 0.35, LerpTime = 0 } },
	},
	Sworn_MajorGooMortarPool = {
		HitSimSlowParameters = { { ScreenPreWait = 0.01, Fraction = 0.32, LerpTime = 0 } },
	},
	Sworn_MosquitoSpit = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.28, LerpTime = 0 } },
	},
	Sworn_MajorMosquitoSpit = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.24, LerpTime = 0 } },
	},
	Sworn_MajorMosquitoDash = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.2, LerpTime = 0 } },
	},
	Sworn_ZombieSwipe = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.2, LerpTime = 0 } },
	},
	Sworn_MajorZombieSwipe = {
		OnDeathFunctionName = "SwornSpawnZombiePoisonCloud",
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.16, LerpTime = 0 } },
	},
	Sworn_ZombiePoisonCloud = {
		HitSimSlowParameters = { { ScreenPreWait = 0.01, Fraction = 0.35, LerpTime = 0 } },
	},
	Sworn_BerserkerWhirlwind = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.22, LerpTime = 0 } },
	},
	Sworn_MajorBerserkerWhirlwind = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_MajorBerserkerWave = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.25, LerpTime = 0 } },
	},
	Sworn_ExplodingRatBlast = {
		OnDeathFunctionName = "SwornSpawnExploderPoisonCloud",
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.12, LerpTime = 0 } },
	},
	Sworn_ScarecrowPoisonOrb = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.25, LerpTime = 0 } },
	},
	Sworn_ShielderScarecrowBuff = {
		OnDeathFunctionName = "SwornShielderScarecrowBuff",
	},
	Sworn_PouncerLeap = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_PouncerSlam = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.16, LerpTime = 0 } },
	},
	Sworn_AbominationSlam = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.16, LerpTime = 0 } },
	},
	Sworn_MajorAbominationSlam = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.14, LerpTime = 0 } },
	},
	Sworn_AbominationJumpSlam = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_BeamShooterBeam = {
		HitSimSlowParameters = { { ScreenPreWait = 0.01, Fraction = 0.3, LerpTime = 0 } },
	},
	Sworn_MajorBeamShooterBeam = {
		HitSimSlowParameters = { { ScreenPreWait = 0.01, Fraction = 0.25, LerpTime = 0 } },
	},
	Sworn_MajorBeamShooterBurstOrb = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.24, LerpTime = 0 } },
	},
	Sworn_OceanBiterDiveSplash = {},
	Sworn_OceanBiterBite = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_MajorOceanBiterBite = {
		OnDeathFunctionName = "SwornMajorOceanBiterSplash",
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.14, LerpTime = 0 } },
	},
	Sworn_MajorOceanBiterRing = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.22, LerpTime = 0 } },
	},
	Sworn_WaveWallerWave = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.22, LerpTime = 0 } },
	},
	Sworn_MajorWaveWallerWave = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_WaveWallerRingSplash = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_MajorWaveWallerRingSplash = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.15, LerpTime = 0 } },
	},
	Sworn_SwooperGullSwoop = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.22, LerpTime = 0 } },
	},
	Sworn_HarpoonShooterBolt = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_InkSpitterGlob = {
		OnDeathFunctionName = "SwornSpawnInkPool",
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.26, LerpTime = 0 } },
	},
	Sworn_InkSpitterPool = {
		HitSimSlowParameters = { { ScreenPreWait = 0.01, Fraction = 0.35, LerpTime = 0 } },
	},
	Sworn_IslandMortarLob = {
		Fuse = 0.75,
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_IslandSwarmerOrb = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.3, LerpTime = 0 } },
	},
	Sworn_DeepHarborHopMarker = {},
	Sworn_SwordKnightSlash = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.16, LerpTime = 0 } },
	},
	Sworn_SwordKnightLunge = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.14, LerpTime = 0 } },
	},
	Sworn_HammerKnightSlam = {
		OnDeathFunctionName = "SwornHammerKnightQuakeRing",
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.14, LerpTime = 0 } },
	},
	Sworn_HammerKnightRing = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.2, LerpTime = 0 } },
	},
	Sworn_HammerKnightQuakeWave = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.22, LerpTime = 0 } },
	},
	Sworn_HammerKnightSpin = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_BowKnightSniperArrow = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.16, LerpTime = 0 } },
	},
	Sworn_BowKnightSpreadArrow = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.22, LerpTime = 0 } },
	},
	Sworn_MageKnightBurstingOrb = {
		OnDeathFunctionName = "SwornMageKnightOrbSplit",
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_MageKnightSplitFireball = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.28, LerpTime = 0 } },
	},
	Sworn_MageKnightMortar = {
		Fuse = 0.7,
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_MageKnightTeleportFlash = {},
	Sworn_TreantScourgeBeam = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.22, LerpTime = 0 } },
	},
	Sworn_TreantScourgeVolley = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_TreantScourgeMortar = {
		Fuse = 0.75,
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.16, LerpTime = 0 } },
	},
	Sworn_TreantScourgeJumpSlam = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.12, LerpTime = 0 } },
	},
	Sworn_QuestingBeastTrailShot = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_QuestingBeastMortar = {
		Fuse = 0.75,
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.16, LerpTime = 0 } },
	},
	Sworn_QuestingBeastTailSpin = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.12, LerpTime = 0 } },
	},
	Sworn_QuestingBeastLeapSlam = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.14, LerpTime = 0 } },
	},
	Sworn_RavingBlightClawLunge = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_RavingBlightSickleBoomerang = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_RavingBlightMortar = {
		Fuse = 0.85,
		OnDeathFunctionName = "SwornSpawnRavingBlightPoisonCloud",
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.18, LerpTime = 0 } },
	},
	Sworn_RavingBlightPoisonCloud = {
		HitSimSlowParameters = { { ScreenPreWait = 0.01, Fraction = 0.35, LerpTime = 0 } },
	},
	Sworn_MaulerRatJumpSlam = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.12, LerpTime = 0 } },
	},
	Sworn_MaulerRatSeismicStage1 = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.16, LerpTime = 0 } },
	},
	Sworn_MaulerRatSeismicStage2 = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.14, LerpTime = 0 } },
	},
	Sworn_MaulerRatSeismicStage3 = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.12, LerpTime = 0 } },
	},
	Sworn_MaulerRatCannonShot = {
		HitSimSlowParameters = { { ScreenPreWait = 0.02, Fraction = 0.14, LerpTime = 0 } },
	},
}

if game.ProjectileData then
	game.OverwriteTableKeys(game.ProjectileData, swornProjectileData)
end
