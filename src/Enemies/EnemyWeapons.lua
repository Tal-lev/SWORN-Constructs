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
			Spread = 40,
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
			Spread = 80,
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
}

game.OverwriteTableKeys(game.WeaponData, SwornWeaponSetData)
game.OverwriteTableKeys(game.WeaponDataEnemies, SwornWeaponSetData)
for _, weaponData in pairs(SwornWeaponSetData) do
	if weaponData.InheritFrom then
		game.ProcessDataInheritance(weaponData, game.WeaponDataEnemies)
	end
end
