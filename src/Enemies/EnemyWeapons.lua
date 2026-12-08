---@meta _
---@diagnostic disable: lowercase-global

local SwornWeaponSetData = {
	-- AxeThrower: throws spinning axe that passes through obstacles
	Sworn_AxeThrowerThrow = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_AxeThrowerAxe",
			BarrelLength = 90,
			PreAttackDuration = 0.55,
			PreAttackAnimationSpeed = 1.0,
			FireDuration = 0.45,
			PostAttackDuration = 1.0,
			PostAttackCooldownMin = 0.4,
			PostAttackCooldownMax = 0.9,
			AttackDistance = 950,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackAnimation = "Enemy_Sworn_AxeThrower_Idle",
			FireAnimation = "Enemy_Sworn_AxeThrower_Throw",
			PostAttackAnimation = "Enemy_Sworn_AxeThrower_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
			ExpireProjectilesOnHitStun = false,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless01/EmoteAttacking" },
			},
		},
	},

	Sworn_MajorAxeThrowerThrow = {
		InheritFrom = { "Sworn_AxeThrowerThrow" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorAxeThrowerAxe",
			NumProjectiles = 3,
			ProjectileAngleInterval = 22,
			AttackDistance = 1050,
			PostAttackDuration = 1.1,
			PreAttackAnimation = "Enemy_Sworn_MajorAxeThrower_Idle",
			FireAnimation = "Enemy_Sworn_MajorAxeThrower_Throw",
			PostAttackAnimation = "Enemy_Sworn_MajorAxeThrower_Idle",
		},
	},

	Sworn_MajorAxeThrowerSpiral = {
		InheritFrom = { "Sworn_AxeThrowerThrow" },
		Requirements = {
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorAxeThrowerAxe",
			NumProjectiles = 6,
			ProjectileAngleInterval = 60,
			AttackDistance = 800,
			PreAttackDuration = 0.75,
			FireDuration = 0.5,
			PostAttackDuration = 1.3,
			PreAttackAnimation = "Enemy_Sworn_MajorAxeThrower_Roar",
			FireAnimation = "Enemy_Sworn_MajorAxeThrower_Throw",
			PostAttackAnimation = "Enemy_Sworn_MajorAxeThrower_Idle",
		},
	},

	-- Boar: forward charge modeled on CorruptedShadeMRam + MajorBoar Stomp
	Sworn_BoarCharge = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_BoarCharge",
			ApplyEffectsOnWeaponFire = {
				{
					EffectName = "RamSpeed",
					ClearEffectOnHit = true,
					DataProperties = {
						Type = "SPEED",
						Modifier = 3.5,
						Duration = 1.6,
					},
				},
			},
			ClearWeaponFireEffectsOnFireEnd = true,
			ExpireProjectilesOnHitStun = true,
			PreAttackFx = "CorruptedShadeMChargeFx",
			PreAttackDuration = 0.85,
			PreAttackEndShake = true,
			PreAttackEndDuration = 0.25,
			WaitUntilProjectileDeath = "Sworn_BoarCharge",
			PostAttackDuration = 0.8,
			PreAttackStop = true,
			StopMoveWithinRange = true,
			FireMoveTowardTarget = true,
			TrackTargetDuringCharge = true,
			PreAttackRotationDampening = 0.2,
			FireRotationDampening = 0.75,
			PostAttackStop = true,
			AttackDistance = 650,
			MoveSuccessDistance = 25,
			PreAttackSound = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteCharging",
			PreAttackAnimation = "Enemy_Sworn_Boar_Windup",
			FireAnimation = "Enemy_Sworn_Boar_Run",
			PostAttackAnimation = "Enemy_Sworn_Boar_RunStop",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteAttacking" },
			},
		},
	},

	Sworn_MajorBoarCharge = {
		InheritFrom = { "Sworn_BoarCharge" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorBoarCharge",
			ApplyEffectsOnWeaponFire = {
				{
					EffectName = "RamSpeed",
					ClearEffectOnHit = true,
					DataProperties = {
						Type = "SPEED",
						Modifier = 4.0,
						Duration = 2.0,
					},
				},
			},
			WaitUntilProjectileDeath = "Sworn_MajorBoarCharge",
			AttackDistance = 750,
			PreAttackAnimation = "Enemy_Sworn_MajorBoar_Windup",
			FireAnimation = "Enemy_Sworn_MajorBoar_Run",
			PostAttackAnimation = "Enemy_Sworn_MajorBoar_RunStop",
		},
	},

	Sworn_MajorBoarStomp = {
		Requirements = {
			MaxPlayerDistance = 380,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorBoarStomp",
			BarrelLength = 0,
			AttackDistance = 360,
			PreAttackDuration = 0.6,
			FireDuration = 0.45,
			PostAttackDuration = 0.9,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			PreAttackEndShake = true,
			PreAttackAnimation = "Enemy_Sworn_MajorBoar_Windup",
			FireAnimation = "Enemy_Sworn_MajorBoar_Roar",
			PostAttackAnimation = "Enemy_Sworn_MajorBoar_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteAttacking" },
			},
		},
	},

	-- HammerMob: heavy melee slam & Major shockwave
	Sworn_HammerMobSwing = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_HammerMobSwing",
			BarrelLength = 150,
			AttackDistance = 260,
			PreAttackDuration = 0.85,
			FireDuration = 0.5,
			PostAttackDuration = 0.9,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackAnimation = "Enemy_Sworn_HammerMob_Attack",
			PostAttackAnimation = "Enemy_Sworn_HammerMob_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" },
			},
		},
	},

	Sworn_MajorHammerMobSwing = {
		InheritFrom = { "Sworn_HammerMobSwing" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorHammerMobSwing",
			BarrelLength = 170,
			AttackDistance = 300,
			PreAttackAnimation = "Enemy_Sworn_MajorHammerMob_Attack",
			PostAttackAnimation = "Enemy_Sworn_MajorHammerMob_Idle",
		},
	},

	Sworn_MajorHammerMobShockwave = {
		InheritFrom = { "Sworn_MajorHammerMobSwing" },
		Requirements = {
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorHammerMobShockwave",
			NumProjectiles = 3,
			ProjectileAngleInterval = 30,
			BarrelLength = 120,
			AttackDistance = 700,
			PreAttackDuration = 0.9,
			FireDuration = 0.5,
			PostAttackDuration = 1.0,
			PreAttackAnimation = "Enemy_Sworn_MajorHammerMob_Roar",
			FireAnimation = "Enemy_Sworn_MajorHammerMob_Attack",
			PostAttackAnimation = "Enemy_Sworn_MajorHammerMob_Idle",
		},
	},

	-- Mortoad: lobbed mortar (>= 500 distance) & defensive hop away (< 500 distance)
	Sworn_MortoadMortar = {
		Requirements = {
			MinPlayerDistance = 500,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MortoadMortar",
			FireProjectileAtTarget = true,
			FireProjectileStartDelay = 0.15,
			BarrelLength = 100,
			Spread = 0,
			AttackDistance = 1050,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.65,
			FireDuration = 0.45,
			PostAttackDuration = 1.1,
			PostAttackCooldownMin = 0.4,
			PostAttackCooldownMax = 0.8,
			PreAttackAnimation = "Enemy_Sworn_Mortoad_Idle",
			FireAnimation = "Enemy_Sworn_Mortoad_Attack",
			PostAttackAnimation = "Enemy_Sworn_Mortoad_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless02/EmoteAttackingMultiMortars" },
			},
		},
	},

	Sworn_MajorMortoadMortar = {
		InheritFrom = { "Sworn_MortoadMortar" },
		Requirements = {
			MinPlayerDistance = 500,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorMortoadMortar",
			FireTicks = 3,
			FireInterval = 0.25,
			Spread = 0,
			AttackDistance = 1150,
			PreAttackAnimation = "Enemy_Sworn_MajorMortoad_Idle",
			FireAnimation = "Enemy_Sworn_MajorMortoad_Attack",
			PostAttackAnimation = "Enemy_Sworn_MajorMortoad_Idle",
		},
	},

	Sworn_MortoadJump = {
		Requirements = {
			MaxPlayerDistance = 500,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MortoadJumpSlam",
			BarrelLength = 0,
			MoveWithinRange = false,
			FireSelfVelocity = 1550,
			FireSelfVelocityAngleOffset = 180,
			AttackDistance = 500,
			PreAttackDuration = 0.25,
			FireDuration = 0.35,
			PostAttackDuration = 0.35,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_Mortoad_Roar",
			FireAnimation = "Enemy_Sworn_Mortoad_Move",
			PostAttackAnimation = "Enemy_Sworn_Mortoad_Idle",
		},
	},

	Sworn_MajorMortoadJump = {
		InheritFrom = { "Sworn_MortoadJump" },
		Requirements = {
			MaxPlayerDistance = 500,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorMortoadJumpSlam",
			PreAttackAnimation = "Enemy_Sworn_MajorMortoad_Roar",
			FireAnimation = "Enemy_Sworn_MajorMortoad_Move",
			PostAttackAnimation = "Enemy_Sworn_MajorMortoad_Idle",
		},
	},

	-- Snake: fast lunge & ranged spit
	Sworn_SnakeLunge = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SnakeLunge",
			FireSelfVelocity = 1500,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			ExpireProjectilesOnHitStun = true,
			AttackDistance = 420,
			PreAttackDuration = 0.45,
			FireDuration = 0.45,
			PostAttackDuration = 0.65,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PostAttackStop = true,
			PreAttackAnimation = "Enemy_Sworn_Snake_Idle",
			FireAnimation = "Enemy_Sworn_Snake_Attack",
			PostAttackAnimation = "Enemy_Sworn_Snake_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Guard/EmoteAttacking" },
			},
		},
	},

	Sworn_SnakeSpit = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SnakeSpit",
			BarrelLength = 60,
			AttackDistance = 750,
			RequireProjectileLoS = true,
			PreAttackDuration = 0.45,
			FireDuration = 0.35,
			PostAttackDuration = 0.8,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_Snake_Idle",
			FireAnimation = "Enemy_Sworn_Snake_Throw",
			PostAttackAnimation = "Enemy_Sworn_Snake_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Guard/EmoteAttacking" },
			},
		},
	},

	-- Cornwall Township: BombCaster & MajorBombCaster
	Sworn_BombCasterThrow = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_BombCasterBomb",
			FireProjectileAtTarget = true,
			FireProjectileStartDelay = 0.15,
			BarrelLength = 90,
			Spread = 0,
			AttackDistance = 950,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.65,
			FireDuration = 0.45,
			PostAttackDuration = 1.0,
			PostAttackCooldownMin = 0.4,
			PostAttackCooldownMax = 0.8,
			PreAttackAnimation = "Enemy_Sworn_BombCaster_AttackStart",
			FireAnimation = "Enemy_Sworn_BombCaster_Attack",
			PostAttackAnimation = "Enemy_Sworn_BombCaster_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless02/EmoteAttackingMultiMortars" },
			},
		},
	},

	Sworn_MajorBombCasterThrow = {
		InheritFrom = { "Sworn_BombCasterThrow" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorBombCasterBomb",
			FireTicks = 2,
			FireInterval = 0.35,
			AttackDistance = 1050,
			PreAttackAnimation = "Enemy_Sworn_MajorBombCaster_AttackStart",
			FireAnimation = "Enemy_Sworn_MajorBombCaster_Attack",
			PostAttackAnimation = "Enemy_Sworn_MajorBombCaster_Idle",
		},
	},

	-- Cornwall Township: GooMortar & MajorGooMortar
	Sworn_GooMortarLob = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_GooMortarLob",
			FireProjectileAtTarget = true,
			FireProjectileStartDelay = 0.18,
			BarrelLength = 100,
			Spread = 0,
			AttackDistance = 1000,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.7,
			FireDuration = 0.55,
			PostAttackDuration = 1.1,
			PostAttackCooldownMin = 0.45,
			PostAttackCooldownMax = 0.9,
			PreAttackAnimation = "Enemy_Sworn_GooMortar_AttackStart",
			FireAnimation = "Enemy_Sworn_GooMortar_AttackLoop",
			PostAttackAnimation = "Enemy_Sworn_GooMortar_AttackEnd",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless02/EmoteAttackingMultiMortars" },
			},
		},
	},

	Sworn_MajorGooMortarLob = {
		InheritFrom = { "Sworn_GooMortarLob" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorGooMortarLob",
			FireTicks = 3,
			FireInterval = 0.28,
			Spread = 25,
			AttackDistance = 1100,
			PreAttackAnimation = "Enemy_Sworn_MajorGooMortar_AttackStart",
			FireAnimation = "Enemy_Sworn_MajorGooMortar_AttackLoop",
			PostAttackAnimation = "Enemy_Sworn_MajorGooMortar_AttackEnd",
		},
	},

	-- Cornwall Township: Mosquito & MajorMosquito
	Sworn_MosquitoSpit = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MosquitoSpit",
			BarrelLength = 65,
			AttackDistance = 850,
			RequireProjectileLoS = true,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackDuration = 0.45,
			FireDuration = 0.35,
			PostAttackDuration = 0.75,
			PreAttackAnimation = "Enemy_Sworn_Mosquito_Idle",
			FireAnimation = "Enemy_Sworn_Mosquito_Attack",
			PostAttackAnimation = "Enemy_Sworn_Mosquito_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Guard/EmoteAttacking" },
			},
		},
	},

	Sworn_MajorMosquitoSpit = {
		InheritFrom = { "Sworn_MosquitoSpit" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorMosquitoSpit",
			NumProjectiles = 3,
			ProjectileAngleInterval = 18,
			AttackDistance = 950,
			PreAttackAnimation = "Enemy_Sworn_MajorMosquito_Idle",
			FireAnimation = "Enemy_Sworn_MajorMosquito_Attack",
			PostAttackAnimation = "Enemy_Sworn_MajorMosquito_Idle",
		},
	},

	Sworn_MajorMosquitoDash = {
		Requirements = {
			MaxPlayerDistance = 420,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorMosquitoDash",
			FireSelfVelocity = 1550,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			ExpireProjectilesOnHitStun = true,
			AttackDistance = 420,
			PreAttackDuration = 0.35,
			FireDuration = 0.45,
			PostAttackDuration = 0.6,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PostAttackStop = true,
			PreAttackAnimation = "Enemy_Sworn_MajorMosquito_Idle",
			FireAnimation = "Enemy_Sworn_MajorMosquito_Attack",
			PostAttackAnimation = "Enemy_Sworn_MajorMosquito_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Guard/EmoteAttacking" },
			},
		},
	},

	-- Cornwall Township: Zombie & MajorZombie
	Sworn_ZombieSwipe = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_ZombieSwipe",
			BarrelLength = 110,
			FireSelfVelocity = 700,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			AttackDistance = 240,
			PreAttackDuration = 0.55,
			FireDuration = 0.4,
			PostAttackDuration = 0.8,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackAnimation = "Enemy_Sworn_Zombie_Idle",
			FireAnimation = "Enemy_Sworn_Zombie_Attack",
			PostAttackAnimation = "Enemy_Sworn_Zombie_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" },
			},
		},
	},

	Sworn_MajorZombieSwipe = {
		InheritFrom = { "Sworn_ZombieSwipe" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorZombieSwipe",
			BarrelLength = 135,
			FireSelfVelocity = 850,
			AttackDistance = 280,
			PreAttackAnimation = "Enemy_Sworn_MajorZombie_Idle",
			FireAnimation = "Enemy_Sworn_MajorZombie_Attack",
			PostAttackAnimation = "Enemy_Sworn_MajorZombie_Idle",
		},
	},

	-- Cornwall Township: Berserker & MajorBerserker
	Sworn_BerserkerWhirlwind = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_BerserkerWhirlwind",
			ApplyEffectsOnWeaponFire = {
				{
					EffectName = "BerserkerSpinSpeed",
					ClearEffectOnHit = false,
					DataProperties = {
						Type = "SPEED",
						Modifier = 1.65,
						Duration = 2.0,
					},
				},
			},
			ClearWeaponFireEffectsOnFireEnd = true,
			ExpireProjectilesOnHitStun = true,
			WaitUntilProjectileDeath = "Sworn_BerserkerWhirlwind",
			FireMoveTowardTarget = true,
			MoveSuccessDistance = 40,
			AttackDistance = 480,
			PreAttackDuration = 0.6,
			PreAttackEndShake = true,
			PostAttackDuration = 0.9,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PostAttackStop = true,
			PreAttackAnimation = "Enemy_Sworn_Berserker_AttackStart",
			FireAnimation = "Enemy_Sworn_Berserker_AttackLoop",
			PostAttackAnimation = "Enemy_Sworn_Berserker_AttackEnd",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteAttacking" },
			},
		},
	},

	Sworn_MajorBerserkerWhirlwind = {
		InheritFrom = { "Sworn_BerserkerWhirlwind" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorBerserkerWhirlwind",
			ApplyEffectsOnWeaponFire = {
				{
					EffectName = "BerserkerSpinSpeed",
					ClearEffectOnHit = false,
					DataProperties = {
						Type = "SPEED",
						Modifier = 1.9,
						Duration = 2.4,
					},
				},
			},
			WaitUntilProjectileDeath = "Sworn_MajorBerserkerWhirlwind",
			AttackDistance = 540,
			PreAttackAnimation = "Enemy_Sworn_MajorBerserker_AttackStart",
			FireAnimation = "Enemy_Sworn_MajorBerserker_AttackLoop",
			PostAttackAnimation = "Enemy_Sworn_MajorBerserker_AttackEnd",
		},
	},

	Sworn_MajorBerserkerWaves = {
		Requirements = {
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorBerserkerWave",
			NumProjectiles = 4,
			ProjectileAngleInterval = 90,
			BarrelLength = 90,
			AttackDistance = 680,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.65,
			FireDuration = 0.4,
			PostAttackDuration = 1.0,
			PreAttackAnimation = "Enemy_Sworn_MajorBerserker_AttackStart",
			FireAnimation = "Enemy_Sworn_MajorBerserker_AttackLoop",
			PostAttackAnimation = "Enemy_Sworn_MajorBerserker_AttackEnd",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" },
			},
		},
	},

	-- Cornwall Township: ExplodingRat
	Sworn_ExplodingRatDetonate = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_ExplodingRatBlast",
			FireFunctionName = "SelfDestruct",
			AttackDistance = 210,
			MoveWithinRange = true,
			MoveWithinRangeTimeout = 8,
			PreAttackDuration = 0.5,
			FireDuration = 0.0,
			PreAttackEndShake = true,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAnimation = "Enemy_Sworn_ExplodingRat_Explode",
			PreAttackFx = "Sworn_ExplodingRatFuseFx",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/HeavyRangedSplitterMiniboss/CrystalBeamFireStartBIG" },
			},
		},
	},

	-- Cornwall Township: Scarecrow & ShielderScarecrow
	Sworn_ScarecrowVolley = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_ScarecrowPoisonOrb",
			NumProjectiles = 8,
			ProjectileAngleInterval = 45,
			MoveWithinRange = false,
			AttackDistance = 950,
			RequireProjectileLoS = false,
			BarrelLength = 60,
			PreAttackStop = true,
			StopBeforeFire = true,
			PreAttackDuration = 0.7,
			FireDuration = 0.45,
			PostAttackDuration = 1.25,
			PreAttackAnimation = "Enemy_Sworn_Scarecrow_Idle",
			FireAnimation = "Enemy_Sworn_Scarecrow_Attack",
			PostAttackAnimation = "Enemy_Sworn_Scarecrow_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless01/EmoteAttacking" },
			},
		},
	},

	Sworn_ShielderScarecrowBuff = {
		Requirements = {
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_ShielderScarecrowBuff",
			MoveWithinRange = false,
			AttackDistance = 1200,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			PreAttackDuration = 0.8,
			FireDuration = 0.45,
			PostAttackDuration = 1.4,
			Cooldown = 5.0,
			PreAttackAnimation = "Enemy_Sworn_Scarecrow_Idle",
			FireAnimation = "Enemy_Sworn_Scarecrow_Attack",
			PostAttackAnimation = "Enemy_Sworn_Scarecrow_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Guard/EmoteAttacking" },
			},
		},
	},

	Sworn_ShielderScarecrowVolley = {
		InheritFrom = { "Sworn_ScarecrowVolley" },
		AIData = {
			DeepInheritance = true,
			NumProjectiles = 6,
			ProjectileAngleInterval = 60,
			PostAttackDuration = 1.3,
		},
	},

	-- Cornwall Township: Pouncer
	Sworn_PouncerLeap = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_PouncerLeap",
			FireSelfVelocity = 1850,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			ExpireProjectilesOnHitStun = true,
			AttackDistance = 560,
			PreAttackDuration = 0.5,
			FireDuration = 0.55,
			PostAttackDuration = 0.1,
			ChainedWeapon = "Sworn_PouncerSlam",
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_Pouncer_Idle",
			FireAnimation = "Enemy_Sworn_Pouncer_Move",
			PostAttackAnimation = "Enemy_Sworn_Pouncer_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteAttacking" },
			},
		},
	},

	Sworn_PouncerSlam = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_PouncerSlam",
			BarrelLength = 50,
			MoveWithinRange = false,
			AttackDistance = 260,
			PreAttackDuration = 0.12,
			FireDuration = 0.35,
			PostAttackDuration = 0.85,
			PreAttackStop = true,
			PostAttackStop = true,
			PreAttackAnimation = "Enemy_Sworn_Pouncer_Attack",
			FireAnimation = "Enemy_Sworn_Pouncer_Attack",
			PostAttackAnimation = "Enemy_Sworn_Pouncer_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" },
			},
		},
	},

	-- Deep Harbor: Abomination & MajorAbomination
	Sworn_AbominationTripleSlam = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_AbominationSlam",
			BarrelLength = 120,
			FireTicks = 3,
			FireInterval = 0.35,
			FireSelfVelocity = 650,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			AttackDistance = 320,
			PreAttackDuration = 0.65,
			FireDuration = 1.05,
			PostAttackDuration = 0.9,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			TrackTargetDuringFire = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PostAttackStop = true,
			PreAttackAnimation = "Enemy_Sworn_Abomination_AttackStart",
			FireAnimation = "Enemy_Sworn_Abomination_AttackLoop",
			PostAttackAnimation = "Enemy_Sworn_Abomination_AttackEnd",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" },
			},
		},
	},

	Sworn_AbominationJump = {
		Requirements = {
			MinPlayerDistance = 360,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_AbominationJumpSlam",
			BarrelLength = 40,
			FireSelfVelocity = 1550,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			AttackDistance = 720,
			PreAttackDuration = 0.45,
			FireDuration = 0.55,
			PostAttackDuration = 0.55,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PostAttackStop = true,
			PreAttackAnimation = "Enemy_Sworn_Abomination_JumpStart",
			FireAnimation = "Enemy_Sworn_Abomination_JumpLoop",
			PostAttackAnimation = "Enemy_Sworn_Abomination_JumpEnd",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteAttacking" },
			},
		},
	},

	Sworn_MajorAbominationQuintupleSlam = {
		InheritFrom = { "Sworn_AbominationTripleSlam" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorAbominationSlam",
			BarrelLength = 140,
			FireTicks = 5,
			FireInterval = 0.32,
			FireSelfVelocity = 720,
			AttackDistance = 380,
			FireDuration = 1.6,
			PostAttackDuration = 1.0,
			PreAttackAnimation = "Enemy_Sworn_MajorAbomination_AttackStart",
			FireAnimation = "Enemy_Sworn_MajorAbomination_AttackLoop",
			PostAttackAnimation = "Enemy_Sworn_MajorAbomination_AttackEnd",
		},
	},

	Sworn_MajorAbominationJump = {
		InheritFrom = { "Sworn_AbominationJump" },
		Requirements = {
			MinPlayerDistance = 380,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			PreAttackAnimation = "Enemy_Sworn_MajorAbomination_JumpStart",
			FireAnimation = "Enemy_Sworn_MajorAbomination_JumpLoop",
			PostAttackAnimation = "Enemy_Sworn_MajorAbomination_JumpEnd",
		},
	},

	-- Deep Harbor: BeamShooter & MajorBeamShooter
	Sworn_BeamShooterBeam = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_BeamShooterBeam",
			BarrelLength = 80,
			AttackDistance = 1050,
			RequireProjectileLoS = true,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			TrackTargetDuringFire = true,
			PreAttackRotationDampening = 0.5,
			FireRotationDampening = 0.35,
			WaitForAngleTowardTarget = true,
			WaitUntilProjectileDeath = "Sworn_BeamShooterBeam",
			PreAttackEndShake = true,
			PreAttackDuration = 0.75,
			PostAttackDuration = 1.0,
			PreAttackAnimation = "Enemy_Sworn_BeamShooter_AttackStart",
			FireAnimation = "Enemy_Sworn_BeamShooter_AttackLoop",
			PostAttackAnimation = "Enemy_Sworn_BeamShooter_AttackEnd",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/HeavyRangedSplitterMiniboss/CrystalBeamFireStartBIG" },
			},
		},
	},

	Sworn_BeamShooterJump = {
		Requirements = {
			MaxPlayerDistance = 360,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_DeepHarborHopMarker",
			BarrelLength = 0,
			MoveWithinRange = false,
			FireSelfVelocity = 1400,
			FireSelfVelocityAngleOffset = 180,
			AttackDistance = 420,
			PreAttackDuration = 0.25,
			FireDuration = 0.35,
			PostAttackDuration = 0.35,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_BeamShooter_JumpStart",
			FireAnimation = "Enemy_Sworn_BeamShooter_JumpLoop",
			PostAttackAnimation = "Enemy_Sworn_BeamShooter_JumpEnd",
		},
	},

	Sworn_MajorBeamShooterBeam = {
		InheritFrom = { "Sworn_BeamShooterBeam" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorBeamShooterBeam",
			NumProjectiles = 2,
			ProjectileAngleInterval = 60,
			WaitUntilProjectileDeath = "Sworn_MajorBeamShooterBeam",
			AttackDistance = 1150,
			PreAttackAnimation = "Enemy_Sworn_MajorBeamShooter_AttackStart",
			FireAnimation = "Enemy_Sworn_MajorBeamShooter_AttackLoop",
			PostAttackAnimation = "Enemy_Sworn_MajorBeamShooter_AttackEnd",
		},
	},

	Sworn_MajorBeamShooterBurst = {
		Requirements = {
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorBeamShooterBurstOrb",
			NumProjectiles = 8,
			ProjectileAngleInterval = 45,
			BarrelLength = 80,
			AttackDistance = 900,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.7,
			FireDuration = 0.45,
			PostAttackDuration = 1.1,
			PreAttackAnimation = "Enemy_Sworn_MajorBeamShooter_AttackStart",
			FireAnimation = "Enemy_Sworn_MajorBeamShooter_AttackLoop",
			PostAttackAnimation = "Enemy_Sworn_MajorBeamShooter_AttackEnd",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless01/EmoteAttacking" },
			},
		},
	},

	Sworn_MajorBeamShooterJump = {
		InheritFrom = { "Sworn_BeamShooterJump" },
		Requirements = {
			MaxPlayerDistance = 380,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			PreAttackAnimation = "Enemy_Sworn_MajorBeamShooter_JumpStart",
			FireAnimation = "Enemy_Sworn_MajorBeamShooter_JumpLoop",
			PostAttackAnimation = "Enemy_Sworn_MajorBeamShooter_JumpEnd",
		},
	},

	-- Deep Harbor: OceanBiter & MajorOceanBiter
	Sworn_OceanBiterDive = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_OceanBiterDiveSplash",
			BarrelLength = 0,
			FireSelfVelocity = 1750,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			ChainedWeapon = "Sworn_OceanBiterBite",
			AttackDistance = 680,
			PreAttackDuration = 0.45,
			FireDuration = 0.48,
			PostAttackDuration = 0.1,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_OceanBiter_Idle",
			FireAnimation = "Enemy_Sworn_OceanBiter_Underwater",
			PostAttackAnimation = "Enemy_Sworn_OceanBiter_AboveWater",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteAttacking" },
			},
		},
	},

	Sworn_OceanBiterBite = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_OceanBiterBite",
			BarrelLength = 85,
			MoveWithinRange = false,
			AttackDistance = 260,
			PreAttackDuration = 0.25,
			FireDuration = 0.4,
			PostAttackDuration = 0.85,
			PreAttackStop = true,
			PostAttackStop = true,
			PreAttackEndShake = true,
			PreAttackAnimation = "Enemy_Sworn_OceanBiter_AboveWater",
			FireAnimation = "Enemy_Sworn_OceanBiter_Attack",
			PostAttackAnimation = "Enemy_Sworn_OceanBiter_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" },
			},
		},
	},

	Sworn_MajorOceanBiterDive = {
		InheritFrom = { "Sworn_OceanBiterDive" },
		AIData = {
			DeepInheritance = true,
			FireSelfVelocity = 1900,
			ChainedWeapon = "Sworn_MajorOceanBiterBite",
			AttackDistance = 760,
			PreAttackAnimation = "Enemy_Sworn_MajorOceanBiter_Idle",
			FireAnimation = "Enemy_Sworn_MajorOceanBiter_Underwater",
			PostAttackAnimation = "Enemy_Sworn_MajorOceanBiter_AboveWater",
		},
	},

	Sworn_MajorOceanBiterBite = {
		InheritFrom = { "Sworn_OceanBiterBite" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorOceanBiterBite",
			FireTicks = 2,
			FireInterval = 0.35,
			FireDuration = 0.7,
			PostAttackDuration = 0.95,
			PreAttackAnimation = "Enemy_Sworn_MajorOceanBiter_AboveWater",
			FireAnimation = "Enemy_Sworn_MajorOceanBiter_Attack",
			PostAttackAnimation = "Enemy_Sworn_MajorOceanBiter_Idle",
		},
	},

	-- Deep Harbor: WaveWaller & MajorWaveWaller
	Sworn_WaveWallerWave = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_WaveWallerWave",
			NumProjectiles = 3,
			ProjectileAngleInterval = 16,
			BarrelLength = 90,
			MoveWithinRange = false,
			AttackDistance = 1000,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.7,
			FireDuration = 0.45,
			PostAttackDuration = 1.05,
			PreAttackAnimation = "Enemy_Sworn_WaveWaller_DiveUp",
			FireAnimation = "Enemy_Sworn_WaveWaller_Attack",
			PostAttackAnimation = "Enemy_Sworn_WaveWaller_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless01/EmoteAttacking" },
			},
		},
	},

	Sworn_WaveWallerRingSplash = {
		Requirements = {
			MaxPlayerDistance = 420,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_WaveWallerRingSplash",
			BarrelLength = 0,
			MoveWithinRange = false,
			AttackDistance = 420,
			PreAttackStop = true,
			StopBeforeFire = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.65,
			FireDuration = 0.45,
			PostAttackDuration = 1.0,
			PreAttackAnimation = "Enemy_Sworn_WaveWaller_Idle",
			FireAnimation = "Enemy_Sworn_WaveWaller_Attack",
			PostAttackAnimation = "Enemy_Sworn_WaveWaller_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" },
			},
		},
	},

	Sworn_WaveWallerDive = {
		Requirements = {
			MaxPlayerDistance = 320,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_OceanBiterDiveSplash",
			BarrelLength = 0,
			MoveWithinRange = false,
			FireSelfVelocity = 1450,
			FireSelfVelocityAngleOffset = 180,
			AttackDistance = 380,
			PreAttackDuration = 0.3,
			FireDuration = 0.4,
			PostAttackDuration = 0.4,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_WaveWaller_Idle",
			FireAnimation = "Enemy_Sworn_WaveWaller_DiveDown",
			PostAttackAnimation = "Enemy_Sworn_WaveWaller_DiveUp",
		},
	},

	Sworn_MajorWaveWallerTripleWave = {
		InheritFrom = { "Sworn_WaveWallerWave" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorWaveWallerWave",
			FireTicks = 3,
			FireInterval = 0.45,
			NumProjectiles = 3,
			ProjectileAngleInterval = 16,
			AttackDistance = 1100,
			FireDuration = 1.35,
			PostAttackDuration = 1.1,
			PreAttackAnimation = "Enemy_Sworn_MajorWaveWaller_DiveUp",
			FireAnimation = "Enemy_Sworn_MajorWaveWaller_Attack",
			PostAttackAnimation = "Enemy_Sworn_MajorWaveWaller_Idle",
		},
	},

	Sworn_MajorWaveWallerDoubleRing = {
		InheritFrom = { "Sworn_WaveWallerRingSplash" },
		Requirements = {
			MaxPlayerDistance = 460,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorWaveWallerRingSplash",
			FireTicks = 2,
			FireInterval = 0.55,
			AttackDistance = 460,
			FireDuration = 1.1,
			PreAttackAnimation = "Enemy_Sworn_MajorWaveWaller_Idle",
			FireAnimation = "Enemy_Sworn_MajorWaveWaller_Attack",
			PostAttackAnimation = "Enemy_Sworn_MajorWaveWaller_Idle",
		},
	},

	Sworn_MajorWaveWallerDive = {
		InheritFrom = { "Sworn_WaveWallerDive" },
		Requirements = {
			MaxPlayerDistance = 350,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			PreAttackAnimation = "Enemy_Sworn_MajorWaveWaller_Idle",
			FireAnimation = "Enemy_Sworn_MajorWaveWaller_DiveDown",
			PostAttackAnimation = "Enemy_Sworn_MajorWaveWaller_DiveUp",
		},
	},

	-- Deep Harbor: SwooperGull
	Sworn_SwooperGullSwoop = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SwooperGullSwoop",
			FireSelfVelocity = 1950,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			ExpireProjectilesOnHitStun = true,
			AttackDistance = 680,
			PreAttackDuration = 0.55,
			FireDuration = 0.65,
			PostAttackDuration = 0.75,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PostAttackStop = true,
			PreAttackAnimation = "Enemy_Sworn_SwooperGull_Idle",
			FireAnimation = "Enemy_Sworn_SwooperGull_Attack",
			PostAttackAnimation = "Enemy_Sworn_SwooperGull_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Guard/EmoteAttacking" },
			},
		},
	},

	-- Deep Harbor: HarpoonShooter
	Sworn_HarpoonShooterShot = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_HarpoonShooterBolt",
			BarrelLength = 90,
			MoveWithinRange = false,
			AttackDistance = 1200,
			RequireProjectileLoS = true,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.85,
			FireDuration = 0.35,
			PostAttackDuration = 1.05,
			PreAttackAnimation = "Enemy_Sworn_HarpoonShooter_Idle",
			FireAnimation = "Enemy_Sworn_HarpoonShooter_Attack",
			PostAttackAnimation = "Enemy_Sworn_HarpoonShooter_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless01/EmoteAttacking" },
			},
		},
	},

	Sworn_HarpoonShooterDive = {
		Requirements = {
			MaxPlayerDistance = 420,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_OceanBiterDiveSplash",
			BarrelLength = 0,
			MoveWithinRange = false,
			FireSelfVelocity = 1500,
			FireSelfVelocityAngleOffset = 180,
			AttackDistance = 460,
			PreAttackDuration = 0.25,
			FireDuration = 0.4,
			PostAttackDuration = 0.4,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_HarpoonShooter_Idle",
			FireAnimation = "Enemy_Sworn_HarpoonShooter_Divein",
			PostAttackAnimation = "Enemy_Sworn_HarpoonShooter_DiveUp",
		},
	},

	-- Deep Harbor: InkSpitter
	Sworn_InkSpitterCone = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_InkSpitterGlob",
			NumProjectiles = 5,
			ProjectileAngleInterval = 14,
			BarrelLength = 70,
			AttackDistance = 760,
			RequireProjectileLoS = true,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackDuration = 0.55,
			FireDuration = 0.4,
			PostAttackDuration = 0.9,
			PreAttackAnimation = "Enemy_Sworn_InkSpitter_Idle",
			FireAnimation = "Enemy_Sworn_InkSpitter_Attack",
			PostAttackAnimation = "Enemy_Sworn_InkSpitter_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Guard/EmoteAttacking" },
			},
		},
	},

	Sworn_InkSpitterJump = {
		Requirements = {
			MaxPlayerDistance = 380,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_DeepHarborHopMarker",
			BarrelLength = 0,
			MoveWithinRange = false,
			FireSelfVelocity = 1400,
			FireSelfVelocityAngleOffset = 180,
			AttackDistance = 420,
			PreAttackDuration = 0.25,
			FireDuration = 0.35,
			PostAttackDuration = 0.35,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_InkSpitter_JumpStart",
			FireAnimation = "Enemy_Sworn_InkSpitter_JumpLoop",
			PostAttackAnimation = "Enemy_Sworn_InkSpitter_JumpEnd",
		},
	},

	-- Deep Harbor: IslandMortar
	Sworn_IslandMortarBarrage = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_IslandMortarLob",
			FireProjectileAtTarget = true,
			FireProjectileStartDelay = 0.15,
			FireTicks = 3,
			FireInterval = 0.3,
			Spread = 22,
			BarrelLength = 90,
			MoveWithinRange = false,
			AttackDistance = 1100,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.7,
			FireDuration = 0.9,
			PostAttackDuration = 1.15,
			PreAttackAnimation = "Enemy_Sworn_IslandMortar_Idle",
			FireAnimation = "Enemy_Sworn_IslandMortar_Attack",
			PostAttackAnimation = "Enemy_Sworn_IslandMortar_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless02/EmoteAttackingMultiMortars" },
			},
		},
	},

	Sworn_IslandMortarJump = {
		Requirements = {
			MaxPlayerDistance = 440,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_DeepHarborHopMarker",
			BarrelLength = 0,
			MoveWithinRange = false,
			FireSelfVelocity = 1450,
			FireSelfVelocityAngleOffset = 180,
			AttackDistance = 460,
			PreAttackDuration = 0.25,
			FireDuration = 0.35,
			PostAttackDuration = 0.35,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_IslandMortar_JumpStart",
			FireAnimation = "Enemy_Sworn_IslandMortar_JumpLoop",
			PostAttackAnimation = "Enemy_Sworn_IslandMortar_JumpEnd",
		},
	},

	-- Deep Harbor: IslandSwarmer
	Sworn_IslandSwarmerSpit = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_IslandSwarmerOrb",
			FireTicks = 2,
			FireInterval = 0.22,
			BarrelLength = 55,
			AttackDistance = 850,
			RequireProjectileLoS = true,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackDuration = 0.4,
			FireDuration = 0.45,
			PostAttackDuration = 0.75,
			PreAttackAnimation = "Enemy_Sworn_IslandSwarmer_Idle",
			FireAnimation = "Enemy_Sworn_IslandSwarmer_Attack",
			PostAttackAnimation = "Enemy_Sworn_IslandSwarmer_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Guard/EmoteAttacking" },
			},
		},
	},

	Sworn_IslandSwarmerHop = {
		Requirements = {
			MaxPlayerDistance = 350,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_DeepHarborHopMarker",
			BarrelLength = 0,
			MoveWithinRange = false,
			FireSelfVelocity = 1500,
			FireSelfVelocityAngleOffset = 180,
			AttackDistance = 380,
			PreAttackDuration = 0.22,
			FireDuration = 0.32,
			PostAttackDuration = 0.3,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_IslandSwarmer_JumpStart",
			FireAnimation = "Enemy_Sworn_IslandSwarmer_JumpLoop",
			PostAttackAnimation = "Enemy_Sworn_IslandSwarmer_JumpEnd",
		},
	},

	-- Camelot: SwordKnight
	Sworn_SwordKnightCombo = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SwordKnightSlash",
			BarrelLength = 120,
			FireTicks = 3,
			FireInterval = 0.34,
			FireSelfVelocity = 850,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			AttackDistance = 280,
			PreAttackDuration = 0.5,
			FireDuration = 1.0,
			PostAttackDuration = 0.85,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			TrackTargetDuringFire = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PostAttackStop = true,
			PreAttackAnimation = "Enemy_Sworn_SwordKnight_Swing01",
			FireAnimation = "Enemy_Sworn_SwordKnight_Swing02",
			PostAttackAnimation = "Enemy_Sworn_SwordKnight_Swing03",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Guard/EmoteAttacking" },
			},
		},
	},

	Sworn_SwordKnightLunge = {
		Requirements = {
			MinPlayerDistance = 260,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SwordKnightLunge",
			FireSelfVelocity = 1850,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			ExpireProjectilesOnHitStun = true,
			AttackDistance = 620,
			PreAttackDuration = 0.55,
			FireDuration = 0.5,
			PostAttackDuration = 0.7,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PostAttackStop = true,
			PreAttackAnimation = "Enemy_Sworn_SwordKnight_Idle",
			FireAnimation = "Enemy_Sworn_SwordKnight_Swing03",
			PostAttackAnimation = "Enemy_Sworn_SwordKnight_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteAttacking" },
			},
		},
	},

	Sworn_SwordKnightJump = {
		Requirements = {
			MinPlayerDistance = 420,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_DeepHarborHopMarker",
			BarrelLength = 0,
			FireSelfVelocity = 1650,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			AttackDistance = 780,
			PreAttackDuration = 0.35,
			FireDuration = 0.45,
			PostAttackDuration = 0.3,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PostAttackStop = true,
			PreAttackAnimation = "Enemy_Sworn_SwordKnight_Move",
			FireAnimation = "Enemy_Sworn_SwordKnight_Swing01",
			PostAttackAnimation = "Enemy_Sworn_SwordKnight_Idle",
		},
	},

	-- Camelot: HammerKnight
	Sworn_HammerKnightRingSlam = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_HammerKnightSlam",
			BarrelLength = 155,
			AttackDistance = 320,
			PreAttackDuration = 0.8,
			FireDuration = 0.5,
			PostAttackDuration = 1.0,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackAnimation = "Enemy_Sworn_HammerKnight_Attack",
			FireAnimation = "Enemy_Sworn_HammerKnight_Attack",
			PostAttackAnimation = "Enemy_Sworn_HammerKnight_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" },
			},
		},
	},

	Sworn_HammerKnightSpin = {
		Requirements = {
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_HammerKnightSpin",
			ApplyEffectsOnWeaponFire = {
				{
					EffectName = "HammerKnightSpinSpeed",
					ClearEffectOnHit = false,
					DataProperties = {
						Type = "SPEED",
						Modifier = 1.55,
						Duration = 2.2,
					},
				},
			},
			ClearWeaponFireEffectsOnFireEnd = true,
			ExpireProjectilesOnHitStun = true,
			WaitUntilProjectileDeath = "Sworn_HammerKnightSpin",
			FireMoveTowardTarget = true,
			MoveSuccessDistance = 40,
			AttackDistance = 540,
			PreAttackDuration = 0.65,
			PreAttackEndShake = true,
			PostAttackDuration = 0.95,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PostAttackStop = true,
			PreAttackAnimation = "Enemy_Sworn_HammerKnight_SwingStart",
			FireAnimation = "Enemy_Sworn_HammerKnight_SwingLoop",
			PostAttackAnimation = "Enemy_Sworn_HammerKnight_SwingEnd",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteAttacking" },
			},
		},
	},

	-- Camelot: BowKnight
	Sworn_BowKnightSniperShot = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_BowKnightSniperArrow",
			BarrelLength = 90,
			AttackDistance = 1250,
			RequireProjectileLoS = true,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.85,
			FireDuration = 0.35,
			PostAttackDuration = 1.0,
			PreAttackAnimation = "Enemy_Sworn_BowKnight_Idle",
			FireAnimation = "Enemy_Sworn_BowKnight_SniperShot",
			PostAttackAnimation = "Enemy_Sworn_BowKnight_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless01/EmoteAttacking" },
			},
		},
	},

	Sworn_BowKnightTripleShot = {
		InheritFrom = { "Sworn_BowKnightSniperShot" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_BowKnightSpreadArrow",
			NumProjectiles = 3,
			ProjectileAngleInterval = 20,
			AttackDistance = 1000,
			PreAttackDuration = 0.65,
			PreAttackAnimation = "Enemy_Sworn_BowKnight_Idle",
			FireAnimation = "Enemy_Sworn_BowKnight_SpreadAttack",
			PostAttackAnimation = "Enemy_Sworn_BowKnight_Idle",
		},
	},

	Sworn_BowKnightJumpAway = {
		Requirements = {
			MaxPlayerDistance = 380,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_DeepHarborHopMarker",
			BarrelLength = 0,
			MoveWithinRange = false,
			FireSelfVelocity = 1600,
			FireSelfVelocityAngleOffset = 180,
			AttackDistance = 420,
			PreAttackDuration = 0.25,
			FireDuration = 0.35,
			PostAttackDuration = 0.35,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_BowKnight_JumpStart",
			FireAnimation = "Enemy_Sworn_BowKnight_JumpLoop",
			PostAttackAnimation = "Enemy_Sworn_BowKnight_JumpEnd",
		},
	},

	-- Camelot: MageKnight
	Sworn_MageKnightBurstingOrb = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MageKnightBurstingOrb",
			BarrelLength = 85,
			MoveWithinRange = false,
			AttackDistance = 1000,
			RequireProjectileLoS = true,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.75,
			FireDuration = 0.45,
			PostAttackDuration = 1.05,
			PreAttackAnimation = "Enemy_Sworn_MageKnight_Idle",
			FireAnimation = "Enemy_Sworn_MageKnight_ExplodingOrbAttack",
			PostAttackAnimation = "Enemy_Sworn_MageKnight_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless01/EmoteAttacking" },
			},
		},
	},

	Sworn_MageKnightMortarBarrage = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MageKnightMortar",
			FireProjectileAtTarget = true,
			FireProjectileStartDelay = 0.12,
			FireTicks = 3,
			FireInterval = 0.16,
			Spread = 24,
			BarrelLength = 80,
			MoveWithinRange = false,
			AttackDistance = 1150,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.7,
			FireDuration = 0.55,
			PostAttackDuration = 1.1,
			PreAttackAnimation = "Enemy_Sworn_MageKnight_MortarShotStart",
			FireAnimation = "Enemy_Sworn_MageKnight_MortarShotLoop",
			PostAttackAnimation = "Enemy_Sworn_MageKnight_MortarShotEnd",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless02/EmoteAttackingMultiMortars" },
			},
		},
	},

	Sworn_MageKnightTeleport = {
		Requirements = {
			MaxPlayerDistance = 360,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MageKnightTeleportFlash",
			BarrelLength = 0,
			MoveWithinRange = false,
			FireSelfVelocity = 2400,
			FireSelfVelocityAngleOffset = 180,
			AttackDistance = 420,
			PreAttackDuration = 0.25,
			FireDuration = 0.3,
			PostAttackDuration = 0.35,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_MageKnight_TeleportDisappear",
			FireAnimation = "Enemy_Sworn_MageKnight_TeleportDisappear",
			PostAttackAnimation = "Enemy_Sworn_MageKnight_TeleportReappear",
		},
	},
}

game.OverwriteTableKeys(game.WeaponData, SwornWeaponSetData)
game.OverwriteTableKeys(game.WeaponDataEnemies, SwornWeaponSetData)
for _, weaponData in pairs(SwornWeaponSetData) do
	if weaponData.InheritFrom then
		game.ProcessDataInheritance(weaponData, game.WeaponDataEnemies)
	end
end
