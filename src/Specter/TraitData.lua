---@meta _
---@diagnostic disable: lowercase-global

local function make_hero_speed_change(mult)
	return {
		UnitProperty = "Speed",
		ChangeValue = mult,
		ChangeType = "Multiply",
	}
end

local SPECTER_ASPECTS = {
	{
		name = "TorchSpecterArcaneOrbAspect",
		mesh = "Specter_ArcaneOrb_Mesh",
		icon = "SpecterIcon_ArcaneOrb",
		setup = "SetupSpecterArcaneOrbAspect",
		statLine = "SpecterArcaneOrbAspectStatDisplay1",
		propertyChanges = {
			make_hero_speed_change(1.08),
			{
				WeaponName = "WeaponSworn",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterOrbBolt",
					SwapOnFire = "WeaponSworn2",
					ChargeTime = 0.167,
					Cooldown = 0.16,
					NumProjectiles = 3,
					ProjectileOffsetStart = "CENTER",
					ProjectileAngleStartOffset = 0,
					ProjectileAngleOffset = math.rad(14),
					ProjectileInterval = 0.04,
					AutoLockRange = 850,
				},
			},
			{
				WeaponName = "WeaponSworn2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterOrbBolt",
					SwapOnFire = "null",
					ChargeTime = 0.167,
					Cooldown = 0.22,
					NumProjectiles = 3,
					ProjectileOffsetStart = "CENTER",
					ProjectileAngleStartOffset = 0,
					ProjectileAngleOffset = math.rad(14),
					ProjectileInterval = 0.04,
					AutoLockRange = 850,
				},
			},
			{
				WeaponName = "WeaponSwornDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterOrbBolt",
					SwapOnFire = "null",
					ChargeTime = 0.120,
					Cooldown = 0.16,
					NumProjectiles = 3,
					ProjectileOffsetStart = "CENTER",
					ProjectileAngleStartOffset = 0,
					ProjectileAngleOffset = math.rad(14),
					ProjectileInterval = 0.04,
				},
			},
			{
				WeaponName = "WeaponSworn5",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterOrbPulse",
				},
			},
			{
				WeaponName = "WeaponSwornSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterOrbNova",
					ChargeTime = 0.383,
					Cooldown = 1.25,
					MinChargeToFire = 0.0,
					BarrelLength = 0,
				},
			},
		},
		weaponDataOverride = {
			WeaponSworn = {
				SwapOnFire = "WeaponSworn2",
				ChargeTime = 0.167,
				Cooldown = 0.16,
				NumProjectiles = 3,
				ProjectileOffsetStart = "CENTER",
				ProjectileAngleStartOffset = 0,
				ProjectileAngleOffset = math.rad(14),
				ProjectileInterval = 0.04,
				AutoLockRange = 850,
			},
			WeaponSworn2 = {
				SwapOnFire = "null",
				ChargeTime = 0.167,
				Cooldown = 0.22,
				NumProjectiles = 3,
				ProjectileOffsetStart = "CENTER",
				ProjectileAngleStartOffset = 0,
				ProjectileAngleOffset = math.rad(14),
				ProjectileInterval = 0.04,
			},
			WeaponSwornSpecial = {
				BarrelLength = 0,
				ChargeTime = 0.383,
				Cooldown = 1.25,
				MinChargeToFire = 0.0,
				ChargeWeaponStages = {
					{
						ManaCost = 20,
						Wait = 0.55,
						ChannelSlowEventOnStart = true,
						ForceRelease = true,
						WeaponProperties = {
							Projectile = "SpecterOrbOrbitEx",
							NumProjectiles = 3,
							ProjectileAngleStartOffset = math.rad(-120),
							ProjectileAngleOffset = math.rad(120),
							FireGraphic = "Sworn_SpecialEx_Fire",
							FireFx = "TorchOrbitStartSwirl_Base",
							Cooldown = 1.25,
							AdditionalProjectileWaveChance = 0,
						},
						ProjectileProperties = {
							ArcEnd = -1080,
						},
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
			make_hero_speed_change(1.08),
			{
				WeaponName = "WeaponSworn",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterClawSlash",
					SwapOnFire = "WeaponSworn2",
					ChargeTime = 0.033,
					Cooldown = 0.04,
					BarrelLength = 35,
				},
			},
			{
				WeaponName = "WeaponSworn2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterClawSlash",
					SwapOnFire = "WeaponSworn3",
					ChargeTime = 0.050,
					Cooldown = 0.04,
					BarrelLength = 35,
				},
			},
			{
				WeaponName = "WeaponSworn3",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterClawSlash",
					SwapOnFire = "WeaponSworn4",
					ChargeTime = 0.083,
					Cooldown = 0.04,
					BarrelLength = 40,
				},
			},
			{
				WeaponName = "WeaponSworn4",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterClawSlash",
					SwapOnFire = "null",
					ChargeTime = 0.083,
					Cooldown = 0.12,
					BarrelLength = 45,
				},
			},
			{
				WeaponName = "WeaponSwornDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterClawLunge",
					SwapOnFire = "WeaponSworn2",
					ChargeTime = 0.083,
					Cooldown = 0.06,
					BarrelLength = 40,
				},
			},
			{
				WeaponName = "WeaponSworn5",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterClawLunge",
					BarrelLength = 40,
				},
			},
			{
				WeaponName = "WeaponSwornSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterClawBurst",
					ChargeTime = 0.050,
					Cooldown = 0.90,
					MinChargeToFire = 0.0,
					BarrelLength = 0,
				},
			},
		},
		weaponDataOverride = {
			WeaponSworn = {
				SwapOnFire = "WeaponSworn2",
				ChargeTime = 0.033,
				Cooldown = 0.04,
				BarrelLength = 35,
			},
			WeaponSworn2 = {
				SwapOnFire = "WeaponSworn3",
				ChargeTime = 0.050,
				Cooldown = 0.04,
				BarrelLength = 35,
			},
			WeaponSworn3 = {
				SwapOnFire = "WeaponSworn4",
				ChargeTime = 0.083,
				Cooldown = 0.04,
				BarrelLength = 40,
			},
			WeaponSworn4 = {
				SwapOnFire = "null",
				ChargeTime = 0.083,
				Cooldown = 0.12,
				BarrelLength = 45,
			},
			WeaponSwornSpecial = {
				BarrelLength = 0,
				ChargeTime = 0.050,
				Cooldown = 0.90,
				MinChargeToFire = 0.0,
				ChargeWeaponStages = {
					{
						ManaCost = 22,
						Wait = 0.55,
						ChannelSlowEventOnStart = true,
						ForceRelease = true,
						WeaponProperties = {
							Projectile = "SpecterClawBurstEx",
							NumProjectiles = 1,
							FireGraphic = "Sworn_SpecialEx_Fire",
							Cooldown = 0.90,
							AdditionalProjectileWaveChance = 0,
						},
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
			make_hero_speed_change(1.08),
			{
				WeaponName = "WeaponSworn",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterScytheSlash",
					SwapOnFire = "WeaponSworn2",
					ChargeTime = 0.183,
					Cooldown = 0.10,
					BarrelLength = 40,
				},
			},
			{
				WeaponName = "WeaponSworn2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterScytheSlash",
					SwapOnFire = "WeaponSworn3",
					ChargeTime = 0.167,
					Cooldown = 0.10,
					BarrelLength = 40,
				},
			},
			{
				WeaponName = "WeaponSworn3",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterScytheWave",
					SwapOnFire = "null",
					ChargeTime = 0.167,
					Cooldown = 0.20,
					BarrelLength = 40,
				},
			},
			{
				WeaponName = "WeaponSwornDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterScytheSlash",
					SwapOnFire = "WeaponSworn2",
					ChargeTime = 0.050,
					Cooldown = 0.08,
					BarrelLength = 40,
				},
			},
			{
				WeaponName = "WeaponSworn5",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterScytheWave",
					BarrelLength = 40,
				},
			},
			{
				WeaponName = "WeaponSwornSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterScytheExecute",
					ChargeTime = 0.333,
					Cooldown = 0.70,
					MinChargeToFire = 0.0,
					BarrelLength = 80,
				},
			},
		},
		weaponDataOverride = {
			WeaponSworn = {
				SwapOnFire = "WeaponSworn2",
				ChargeTime = 0.183,
				Cooldown = 0.10,
				BarrelLength = 40,
			},
			WeaponSworn2 = {
				SwapOnFire = "WeaponSworn3",
				ChargeTime = 0.167,
				Cooldown = 0.10,
				BarrelLength = 40,
			},
			WeaponSworn3 = {
				SwapOnFire = "null",
				ChargeTime = 0.167,
				Cooldown = 0.20,
				BarrelLength = 40,
			},
			WeaponSwornSpecial = {
				BarrelLength = 80,
				ChargeTime = 0.333,
				Cooldown = 0.70,
				MinChargeToFire = 0.0,
				ChargeWeaponStages = {
					{
						ManaCost = 25,
						Wait = 0.65,
						ChannelSlowEventOnStart = true,
						ForceRelease = true,
						WeaponProperties = {
							Projectile = "SpecterScytheExecuteEx",
							NumProjectiles = 2,
							ProjectileAngleStartOffset = math.rad(-12.5),
							ProjectileAngleOffset = math.rad(25),
							FireGraphic = "Sworn_SpecialEx_Fire",
							Cooldown = 0.70,
							AdditionalProjectileWaveChance = 0,
						},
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
			make_hero_speed_change(1.08),
			{
				WeaponName = "WeaponSworn",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterBladeThrow",
					SwapOnFire = "WeaponSworn2",
					ChargeTime = 0.067,
					Cooldown = 0.10,
					NumProjectiles = 3,
					ProjectileOffsetStart = "CENTER",
					ProjectileAngleStartOffset = 0,
					ProjectileAngleOffset = math.rad(12),
					ProjectileInterval = 0.033,
					AutoLock = true,
					AutoLockRange = 900,
					ShowFreeAimLine = true,
					AimLineAnimation = "AuraAimLine",
				},
			},
			{
				WeaponName = "WeaponSworn2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterBladeThrow",
					SwapOnFire = "null",
					ChargeTime = 0.083,
					Cooldown = 0.14,
					NumProjectiles = 3,
					ProjectileOffsetStart = "CENTER",
					ProjectileAngleStartOffset = 0,
					ProjectileAngleOffset = math.rad(12),
					ProjectileInterval = 0.033,
					AutoLock = true,
					AutoLockRange = 900,
				},
			},
			{
				WeaponName = "WeaponSwornDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterBladeThrow",
					SwapOnFire = "WeaponSworn2",
					ChargeTime = 0.067,
					Cooldown = 0.08,
					NumProjectiles = 3,
					ProjectileOffsetStart = "CENTER",
					ProjectileAngleStartOffset = 0,
					ProjectileAngleOffset = math.rad(12),
					ProjectileInterval = 0.033,
				},
			},
			{
				WeaponName = "WeaponSworn5",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterBladeFan",
					NumProjectiles = 3,
					Spread = 22,
				},
			},
			{
				WeaponName = "WeaponSwornSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "SpecterBladeStorm",
					ChargeTime = 0.383,
					Cooldown = 1.25,
					MinChargeToFire = 0.0,
					NumProjectiles = 3,
					ProjectileAngleStartOffset = math.rad(-120),
					ProjectileAngleOffset = math.rad(120),
				},
			},
		},
		weaponDataOverride = {
			WeaponSworn = {
				SwapOnFire = "WeaponSworn2",
				ChargeTime = 0.067,
				Cooldown = 0.10,
				NumProjectiles = 3,
				ProjectileOffsetStart = "CENTER",
				ProjectileAngleStartOffset = 0,
				ProjectileAngleOffset = math.rad(12),
				ProjectileInterval = 0.033,
				AutoLock = true,
				AutoLockRange = 900,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
			},
			WeaponSworn2 = {
				SwapOnFire = "null",
				ChargeTime = 0.083,
				Cooldown = 0.14,
				NumProjectiles = 3,
				ProjectileOffsetStart = "CENTER",
				ProjectileAngleStartOffset = 0,
				ProjectileAngleOffset = math.rad(12),
				ProjectileInterval = 0.033,
			},
			WeaponSwornSpecial = {
				ChargeTime = 0.383,
				Cooldown = 1.25,
				MinChargeToFire = 0.0,
				NumProjectiles = 3,
				ProjectileAngleStartOffset = math.rad(-120),
				ProjectileAngleOffset = math.rad(120),
				ChargeWeaponStages = {
					{
						ManaCost = 25,
						Wait = 0.60,
						ChannelSlowEventOnStart = true,
						ForceRelease = true,
						WeaponProperties = {
							Projectile = "SpecterBladeStormEx",
							NumProjectiles = 6,
							ProjectileAngleStartOffset = math.rad(-180),
							ProjectileAngleOffset = math.rad(60),
							FireGraphic = "Sworn_SpecialEx_Fire",
							FireFx = "TorchOrbitStartSwirl_Base",
							Cooldown = 1.25,
							AdditionalProjectileWaveChance = 0,
						},
						ProjectileProperties = {
							ArcEnd = -1080,
						},
					},
				},
			},
		},
	},
}

local SPECTER_SOUND_CONFIGS = {
	TorchSpecterArcaneOrbAspect = {
		heroClass = "Specter",
		primaryFire = "Orb_Primary_Fire",
		exFire = "Orb_Primary_Fire",
		specialFire = "Orb_Secondary_Fire",
		specialExFire = "Orb_Secondary_Fire",
		impactSmall = "Impact_Piercing_Small",
		impactBig = "Impact_Explosive_Big",
	},
	TorchSpecterClawsAspect = {
		heroClass = "Specter",
		primaryFire = "Claws_Swing_OneHanded",
		primary3Fire = "Claws_Swing_TwoHanded",
		dashFire = "Claws_Swing_OneHanded",
		exFire = "Claws_Swing_TwoHanded",
		specialFire = "Claws_Secondary_Swing",
		specialExFire = "Claws_Secondary_Activate",
		impactSmall = "Impact_Slicing_Small",
		impactBig = "Impact_Slicing_Big",
	},
	TorchSpecterScytheAspect = {
		heroClass = "Specter",
		primaryFire = "Scythe_Swing",
		primary3Fire = "Scythe_Spin",
		exFire = "Scythe_Spin",
		specialFire = "Scythe_Slam",
		specialExFire = "Scythe_Slam",
		impactSmall = "Impact_Slicing_Small",
		impactBig = "Impact_Slicing_Big",
	},
	TorchSpecterArcaneBladeAspect = {
		heroClass = "Specter",
		primaryFire = "ArcaneBlade_Throw",
		exFire = "ArcaneBlade_Throw",
		specialFire = "ArcaneBlade_Secondary_Swing",
		specialExFire = "ArcaneBlade_Secondary_Swing",
		impactSmall = "Impact_Piercing_Small",
		impactBig = "Impact_Piercing_Big",
	},
}

for _, spec in ipairs(SPECTER_ASPECTS) do
	if game.SwornMergeAspectSounds and SPECTER_SOUND_CONFIGS[spec.name] then
		game.SwornMergeAspectSounds(spec, SPECTER_SOUND_CONFIGS[spec.name])
	end
	local aspectData = {
		Name = spec.name,
		InheritFrom = { "WeaponEnchantmentTrait" },
		IsWeaponEnchantment = true,
		InfoBackingAnimation = "WeaponSlotBase",
		Slot = "Aspect",
		HideInHUD = true,
		HideInRunHistory = true,
		Icon = spec.icon,
		RequiredWeapon = "WeaponSworn",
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
	if game.SwornExpandTraitPropertyChanges then
		game.SwornExpandTraitPropertyChanges(aspectData)
	end

	if game.ScreenData and game.ScreenData.WeaponUpgradeScreen and game.ScreenData.WeaponUpgradeScreen.DisplayOrder then
		local swornOrder = game.ScreenData.WeaponUpgradeScreen.DisplayOrder.WeaponSworn
		if swornOrder then
			local found = false
			for _, name in ipairs(swornOrder) do
				if name == spec.name then
					found = true
					break
				end
			end
			if not found then
				table.insert(swornOrder, spec.name)
			end
		end
	end
end
