---@meta _
---@diagnostic disable: lowercase-global

local SPECTER_ASPECTS = {
	{
		name = "TorchSpecterArcaneOrbAspect",
		mesh = "Specter_ArcaneOrb_Mesh",
		icon = "SpecterIcon_ArcaneOrb",
		setup = "SetupSpecterArcaneOrbAspect",
		statLine = "SpecterArcaneOrbAspectStatDisplay1",
		propertyChanges = {
			{
				WeaponName = "WeaponTorch",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterOrbBolt",
					Cooldown = 0.28,
					AutoLockRange = 850,
				},
			},
			{
				WeaponName = "WeaponTorchSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterOrbNova",
					BarrelLength = 0,
					Cooldown = 0.5,
				},
			},
		},
		weaponDataOverride = {
			WeaponTorch = {
				Cooldown = 0.28,
				AutoLockRange = 850,
				ChargeWeaponStages = {
					{
						SkipManaSpendOnFire = true,
						ManaCost = 10,
						Wait = 0.85,
						ManualHandlePerfectCharge = true,
						ResetChargeOnFire = true,
						WeaponProperties = {
							ChargeStartAnimation = "Melinoe_Torch_Attack4_Start",
							FireGraphic = "Melinoe_Torch_Attack4_Fire",
							Projectile = "SpecterOrbPulse",
							AdditionalProjectileWaveChance = 0,
						},
						CompleteObjective = "WeaponTorchCharged",
					},
				},
			},
			WeaponTorchSpecial = {
				BarrelLength = 0,
				Cooldown = 0.5,
				ChargeWeaponStages = {
					{
						ManaCost = 20,
						Wait = 0.8,
						ChannelSlowEventOnStart = true,
						ForceRelease = true,
						WeaponProperties = {
							Projectile = "SpecterOrbOrbitEx",
							NumProjectiles = 3,
							ProjectileAngleStartOffset = math.rad(-120),
							ProjectileAngleOffset = math.rad(120),
							FireGraphic = "Melinoe_Torch_Special1Ex_Fire",
							FireFx = "TorchOrbitStartSwirl_Base",
							AdditionalProjectileWaveChance = 0,
						},
						ProjectileProperties = {
							ArcEnd = -1080,
						},
						CompleteObjective = "WeaponTorchSpecialCharged",
					},
				},
			},
		},
	},
	{
		name = "TorchSpecterClawsAspect",
		mesh = "Specter_Claws_Mesh",
		leftMesh = "Specter_Claws_L_Mesh",
		icon = "SpecterIcon_Claws",
		setup = "SetupSpecterClawsAspect",
		statLine = "SpecterClawsAspectStatDisplay1",
		propertyChanges = {
			{
				WeaponName = "WeaponTorch",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterClawSlash",
					Cooldown = 0.18,
					BarrelLength = 35,
				},
			},
			{
				WeaponName = "WeaponTorchSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterClawBurst",
					BarrelLength = 0,
					Cooldown = 0.55,
				},
			},
		},
		weaponDataOverride = {
			WeaponTorch = {
				Cooldown = 0.18,
				BarrelLength = 35,
				ChargeWeaponStages = {
					{
						SkipManaSpendOnFire = true,
						ManaCost = 8,
						Wait = 0.55,
						ManualHandlePerfectCharge = true,
						ResetChargeOnFire = true,
						WeaponProperties = {
							ChargeStartAnimation = "Melinoe_Torch_Attack4_Start",
							FireGraphic = "Melinoe_Torch_Attack4_Fire",
							Projectile = "SpecterClawLunge",
							AdditionalProjectileWaveChance = 0,
						},
						CompleteObjective = "WeaponTorchCharged",
					},
				},
			},
			WeaponTorchSpecial = {
				BarrelLength = 0,
				Cooldown = 0.55,
				ChargeWeaponStages = {
					{
						ManaCost = 22,
						Wait = 0.7,
						ChannelSlowEventOnStart = true,
						ForceRelease = true,
						WeaponProperties = {
							Projectile = "SpecterClawBurstEx",
							NumProjectiles = 1,
							FireGraphic = "Melinoe_Torch_Special1Ex_Fire",
							AdditionalProjectileWaveChance = 0,
						},
						CompleteObjective = "WeaponTorchSpecialCharged",
					},
				},
			},
		},
	},
	{
		name = "TorchSpecterScytheAspect",
		mesh = "Specter_Scythe_Mesh",
		icon = "SpecterIcon_Scythe",
		setup = "SetupSpecterScytheAspect",
		statLine = "SpecterScytheAspectStatDisplay1",
		propertyChanges = {
			{
				WeaponName = "WeaponTorch",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterScytheSlash",
					Cooldown = 0.36,
					BarrelLength = 40,
				},
			},
			{
				WeaponName = "WeaponTorchSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterScytheExecute",
					BarrelLength = 80,
					Cooldown = 0.7,
				},
			},
		},
		weaponDataOverride = {
			WeaponTorch = {
				Cooldown = 0.36,
				BarrelLength = 40,
				ChargeWeaponStages = {
					{
						SkipManaSpendOnFire = true,
						ManaCost = 12,
						Wait = 0.8,
						ManualHandlePerfectCharge = true,
						ResetChargeOnFire = true,
						WeaponProperties = {
							ChargeStartAnimation = "Melinoe_Torch_Attack4_Start",
							FireGraphic = "Melinoe_Torch_Attack4_Fire",
							Projectile = "SpecterScytheWave",
							AdditionalProjectileWaveChance = 0,
						},
						CompleteObjective = "WeaponTorchCharged",
					},
				},
			},
			WeaponTorchSpecial = {
				BarrelLength = 80,
				Cooldown = 0.7,
				ChargeWeaponStages = {
					{
						ManaCost = 25,
						Wait = 0.85,
						ChannelSlowEventOnStart = true,
						ForceRelease = true,
						WeaponProperties = {
							Projectile = "SpecterScytheExecuteEx",
							NumProjectiles = 2,
							ProjectileAngleOffset = math.rad(25),
							FireGraphic = "Melinoe_Torch_Special1Ex_Fire",
							AdditionalProjectileWaveChance = 0,
						},
						CompleteObjective = "WeaponTorchSpecialCharged",
					},
				},
			},
		},
	},
	{
		name = "TorchSpecterArcaneBladeAspect",
		mesh = "Specter_ArcaneBlade_Mesh",
		icon = "SpecterIcon_ArcaneBlade",
		setup = "SetupSpecterArcaneBladeAspect",
		statLine = "SpecterArcaneBladeAspectStatDisplay1",
		propertyChanges = {
			{
				WeaponName = "WeaponTorch",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterBladeThrow",
					Cooldown = 0.22,
					AutoLock = true,
					AutoLockRange = 900,
					ShowFreeAimLine = true,
					AimLineAnimation = "AuraAimLine",
				},
			},
			{
				WeaponName = "WeaponTorchSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterBladeStorm",
					NumProjectiles = 3,
					ProjectileAngleOffset = math.rad(120),
					Cooldown = 0.55,
				},
			},
		},
		weaponDataOverride = {
			WeaponTorch = {
				Cooldown = 0.22,
				AutoLock = true,
				AutoLockRange = 900,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
				ChargeWeaponStages = {
					{
						SkipManaSpendOnFire = true,
						ManaCost = 10,
						Wait = 0.65,
						ManualHandlePerfectCharge = true,
						ResetChargeOnFire = true,
						WeaponProperties = {
							ChargeStartAnimation = "Melinoe_Torch_Attack4_Start",
							FireGraphic = "Melinoe_Torch_Attack4_Fire",
							Projectile = "SpecterBladeFan",
							NumProjectiles = 3,
							Spread = 22,
							AdditionalProjectileWaveChance = 0,
						},
						CompleteObjective = "WeaponTorchCharged",
					},
				},
			},
			WeaponTorchSpecial = {
				Cooldown = 0.55,
				ChargeWeaponStages = {
					{
						ManaCost = 25,
						Wait = 0.8,
						ChannelSlowEventOnStart = true,
						ForceRelease = true,
						WeaponProperties = {
							Projectile = "SpecterBladeStormEx",
							NumProjectiles = 6,
							ProjectileAngleStartOffset = math.rad(-180),
							ProjectileAngleOffset = math.rad(60),
							FireGraphic = "Melinoe_Torch_Special1Ex_Fire",
							FireFx = "TorchOrbitStartSwirl_Base",
							AdditionalProjectileWaveChance = 0,
						},
						ProjectileProperties = {
							ArcEnd = -1080,
						},
						CompleteObjective = "WeaponTorchSpecialCharged",
					},
				},
			},
		},
	},
}

for _, spec in ipairs(SPECTER_ASPECTS) do
	local aspectData = {
		Name = spec.name,
		InheritFrom = { "WeaponEnchantmentTrait" },
		IsWeaponEnchantment = true,
		InfoBackingAnimation = "WeaponSlotBase",
		Slot = "Aspect",
		HideInHUD = true,
		HideInRunHistory = true,
		Icon = spec.icon,
		RequiredWeapon = "WeaponTorch",
		WeaponKitGrannyModel = spec.mesh,
		PropertyChanges = spec.propertyChanges,
		WeaponDataOverride = spec.weaponDataOverride,
		SetupFunction = {
			Threaded = true,
			Name = spec.setup,
		},
		OnUnequipFunctionName = "EndSpecterAspect",
		RarityLevels = {
			Common = { Multiplier = 1 },
			Rare = { Multiplier = 1.5 },
			Epic = { Multiplier = 2.0 },
			Heroic = { Multiplier = 2.5 },
			Legendary = { Multiplier = 3.0 },
			Perfect = { Multiplier = 4.5 },
		},
		StatLines = {
			spec.statLine,
		},
		FlavorText = spec.name .. "_FlavorText",
	}

	if game.TraitSetData and game.TraitSetData.Aspects then
		game.TraitSetData.Aspects[spec.name] = aspectData
	end
	if game.TraitData then
		game.TraitData[spec.name] = aspectData
	end

	if game.ScreenData and game.ScreenData.WeaponUpgradeScreen and game.ScreenData.WeaponUpgradeScreen.DisplayOrder then
		local torchOrder = game.ScreenData.WeaponUpgradeScreen.DisplayOrder.WeaponTorch
		if torchOrder then
			local found = false
			for _, name in ipairs(torchOrder) do
				if name == spec.name then
					found = true
					break
				end
			end
			if not found then
				table.insert(torchOrder, spec.name)
			end
		end
	end
end
