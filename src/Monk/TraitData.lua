---@meta _
---@diagnostic disable: lowercase-global

local function make_hero_speed_change(mult)
	return {
		UnitProperty = "Speed",
		ChangeValue = mult,
		ChangeType = "Multiply",
	}
end

local MONK_ASPECTS = {
	{
		name = "StaffMonkAspect",
		mesh = "Monk_MagicStaff_Mesh",
		icon = "MonkIcon_MagicStaff",
		setup = "SetupMonkAspect",
		statLine = "MonkAspectStatDisplay1",
		propertyChanges = {
			make_hero_speed_change(0.92),
			{
				WeaponName = "WeaponSworn",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkStaffCubeProjectile",
					SwapOnFire = "WeaponSworn2",
					AddOnFire = "null",
					ChargeTime = 0.333,
					Cooldown = 0.08,
					BarrelLength = 50,
					FullyAutomatic = true,
					LockTrigger = false,
					LockTriggerForCharge = false,
					CancelChargeOnRelease = false,
					ForceReleaseOnSwap = false,
				},
			},
			{
				WeaponName = "WeaponSworn2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkStaffCubeProjectile",
					SwapOnFire = "WeaponSworn",
					AddOnFire = "null",
					ControlWindow = 1.0,
					CancelChargeOnControlRemoved = false,
					ChargeTime = 0.333,
					Cooldown = 0.12,
					BarrelLength = 50,
					FullyAutomatic = true,
					LockTrigger = false,
					LockTriggerForCharge = false,
					CancelChargeOnRelease = false,
					ForceReleaseOnSwap = false,
				},
			},
			{
				WeaponName = "WeaponSwornDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkStaffCubeProjectile",
					SwapOnFire = "WeaponSworn",
					AddOnFire = "null",
					ChargeTime = 0.180,
					Cooldown = 0.08,
					BarrelLength = 50,
					LockTrigger = false,
					LockTriggerForCharge = false,
					CancelChargeOnRelease = false,
					ForceReleaseOnSwap = false,
				},
			},
			{
				WeaponName = "WeaponSworn5",
				ExcludeLinked = true,
				WeaponProperties = {
					Enabled = false,
				},
			},
			{
				WeaponName = "WeaponSwornSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkStaffSpecialNova",
					ChargeTime = 0.267,
					Cooldown = 0.35,
					MinChargeToFire = 0.0,
					BarrelLength = 0,
					SelfVelocity = 0,
					ShowFreeAimLine = false,
					AutoLock = false,
					FireAtAttackTarget = false,
					UseTargetAngle = false,
				},
			},
			{
				WeaponName = "WeaponSwornSpecial2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkStaffSpecialNovaStage1",
					ChargeTime = 0.267,
				},
			},
		},
		weaponDataOverride = {
			WeaponSworn = {
				SwapOnFire = "WeaponSworn2",
				AddOnFire = "null",
				ChargeTime = 0.333,
				Cooldown = 0.08,
				BarrelLength = 50,
				FullyAutomatic = true,
				LockTrigger = false,
				LockTriggerForCharge = false,
				CancelChargeOnRelease = false,
				ForceReleaseOnSwap = false,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
			},
			WeaponSworn2 = {
				SwapOnFire = "WeaponSworn",
				AddOnFire = "null",
				ControlWindow = 1.0,
				CancelChargeOnControlRemoved = false,
				ChargeTime = 0.333,
				Cooldown = 0.12,
				BarrelLength = 50,
				FullyAutomatic = true,
				LockTrigger = false,
				LockTriggerForCharge = false,
				CancelChargeOnRelease = false,
				ForceReleaseOnSwap = false,
			},
			WeaponSwornDash = {
				SwapOnFire = "WeaponSworn",
				AddOnFire = "null",
				ChargeTime = 0.180,
				Cooldown = 0.08,
				BarrelLength = 50,
				LockTrigger = false,
				LockTriggerForCharge = false,
				CancelChargeOnRelease = false,
				ForceReleaseOnSwap = false,
			},
			WeaponSwornSpecial = {
				BarrelLength = 0,
				SelfVelocity = 0,
				ShowFreeAimLine = false,
				AutoLock = false,
				FireAtAttackTarget = false,
				UseTargetAngle = false,
				ChargeTime = 0.267,
				Cooldown = 0.35,
				MinChargeToFire = 0.0,
				MinWeaponChargeTime = 0.02,
				ShowManaIndicator = false,
				SkipManaIndicatorIfZeroManaCost = true,
				ChargeWeaponData = {
					OnChargeStartFunctionName = "SwornStaffSpecialAimStart",
					OnStageReachedFunctionName = "SwornStaffSpecialAimStage",
					EmptyChargeFunctionName = "SwornStaffSpecialAimClear",
				},
				ChargeWeaponStages = {
					{
						ManaCost = 0,
						Wait = 0.09,
						WeaponProperties = {
							Projectile = "MonkStaffSpecialNovaStep1",
							AdditionalProjectileWaveChance = 0,
							BarrelLength = 0,
							FireAtAttackTarget = false,
							AutoLock = false,
							Cooldown = 0.35,
							ClipRegenInterval = 0,
							FireGraphic = "Sworn_SpecialEx_Fire",
							SelfVelocity = 0,
						},
						ProjectileProperties = {
							DamageRadius = 350.5,
							Damage = 57,
						},
						ApplyEffects = { "SwornSpcDisableMoveHold" },
						ChannelSlowEventOnStart = true,
					},
					{
						ManaCost = 0,
						Wait = 0.09,
						WeaponProperties = {
							Projectile = "MonkStaffSpecialNovaStep2",
							AdditionalProjectileWaveChance = 0,
							BarrelLength = 0,
							FireAtAttackTarget = false,
							AutoLock = false,
							Cooldown = 0.35,
							ClipRegenInterval = 0,
							FireGraphic = "Sworn_SpecialEx_Fire",
							SelfVelocity = 0,
						},
						ProjectileProperties = {
							DamageRadius = 376,
							Damage = 64,
						},
						ApplyEffects = { "SwornSpcDisableMoveHold" },
					},
					{
						ManaCost = 0,
						Wait = 0.09,
						WeaponProperties = {
							Projectile = "MonkStaffSpecialNovaStep3",
							AdditionalProjectileWaveChance = 0,
							BarrelLength = 0,
							FireAtAttackTarget = false,
							AutoLock = false,
							Cooldown = 0.35,
							ClipRegenInterval = 0,
							FireGraphic = "Sworn_SpecialEx_Fire",
							SelfVelocity = 0,
						},
						ProjectileProperties = {
							DamageRadius = 401.5,
							Damage = 71,
						},
						ApplyEffects = { "SwornSpcDisableMoveHold" },
					},
					{
						ManaCost = 0,
						Wait = 0.09,
						WeaponProperties = {
							Projectile = "MonkStaffSpecialNovaStep4",
							AdditionalProjectileWaveChance = 0,
							BarrelLength = 0,
							FireAtAttackTarget = false,
							AutoLock = false,
							Cooldown = 0.35,
							ClipRegenInterval = 0,
							FireGraphic = "Sworn_SpecialEx_Fire",
							SelfVelocity = 0,
						},
						ProjectileProperties = {
							DamageRadius = 427,
							Damage = 78,
						},
						ApplyEffects = { "SwornSpcDisableMoveHold" },
					},
					{
						ManaCost = 0,
						Wait = 0.09,
						WeaponProperties = {
							Projectile = "MonkStaffSpecialNovaStage1",
							AdditionalProjectileWaveChance = 0,
							BarrelLength = 0,
							FireAtAttackTarget = false,
							AutoLock = false,
							Cooldown = 0.35,
							ClipRegenInterval = 0,
							FireGraphic = "Sworn_SpecialEx_Fire",
							SelfVelocity = 0,
						},
						ProjectileProperties = {
							DamageRadius = 452.5,
							Damage = 85,
						},
						ApplyEffects = { "SwornSpcDisableMoveHold" },
						FxOnStart = "MonkStaffChargeTickFx",
					},
					{
						ManaCost = 0,
						Wait = 0.09,
						WeaponProperties = {
							Projectile = "MonkStaffSpecialNovaStep6",
							AdditionalProjectileWaveChance = 0,
							BarrelLength = 0,
							FireAtAttackTarget = false,
							AutoLock = false,
							Cooldown = 0.35,
							ClipRegenInterval = 0,
							FireGraphic = "Sworn_SpecialEx_Fire",
							SelfVelocity = 0,
						},
						ProjectileProperties = {
							DamageRadius = 478,
							Damage = 92,
						},
						ApplyEffects = { "SwornSpcDisableMoveHold" },
					},
					{
						ManaCost = 0,
						Wait = 0.09,
						WeaponProperties = {
							Projectile = "MonkStaffSpecialNovaStep7",
							AdditionalProjectileWaveChance = 0,
							BarrelLength = 0,
							FireAtAttackTarget = false,
							AutoLock = false,
							Cooldown = 0.35,
							ClipRegenInterval = 0,
							FireGraphic = "Sworn_SpecialEx_Fire",
							SelfVelocity = 0,
						},
						ProjectileProperties = {
							DamageRadius = 503.5,
							Damage = 99,
						},
						ApplyEffects = { "SwornSpcDisableMoveHold" },
					},
					{
						ManaCost = 0,
						Wait = 0.09,
						WeaponProperties = {
							Projectile = "MonkStaffSpecialNovaStep8",
							AdditionalProjectileWaveChance = 0,
							BarrelLength = 0,
							FireAtAttackTarget = false,
							AutoLock = false,
							Cooldown = 0.35,
							ClipRegenInterval = 0,
							FireGraphic = "Sworn_SpecialEx_Fire",
							SelfVelocity = 0,
						},
						ProjectileProperties = {
							DamageRadius = 529,
							Damage = 106,
						},
						ApplyEffects = { "SwornSpcDisableMoveHold" },
					},
					{
						ManaCost = 0,
						Wait = 0.09,
						WeaponProperties = {
							Projectile = "MonkStaffSpecialNovaStep9",
							AdditionalProjectileWaveChance = 0,
							BarrelLength = 0,
							FireAtAttackTarget = false,
							AutoLock = false,
							Cooldown = 0.35,
							ClipRegenInterval = 0,
							FireGraphic = "Sworn_SpecialEx_Fire",
							SelfVelocity = 0,
						},
						ProjectileProperties = {
							DamageRadius = 554.5,
							Damage = 113,
						},
						ApplyEffects = { "SwornSpcDisableMoveHold" },
					},
					{
						ManaCost = 0,
						Wait = 0.09,
						WeaponProperties = {
							Projectile = "MonkStaffSpecialNovaStage2",
							AdditionalProjectileWaveChance = 0,
							BarrelLength = 0,
							FireAtAttackTarget = false,
							AutoLock = false,
							Cooldown = 0.35,
							ClipRegenInterval = 0,
							FireGraphic = "Sworn_SpecialEx_Fire",
							SelfVelocity = 0,
						},
						ProjectileProperties = {
							DamageRadius = 580,
							Damage = 120,
						},
						ApplyEffects = { "SwornSpcDisableMoveHold" },
						FxOnStart = "MonkStaffChargeTickStage2Fx",
					},
				},
			},
		},
	},
	{
		name = "StaffMonkMaceAspect",
		mesh = "Monk_Mace_Mesh",
		icon = "MonkIcon_Mace",
		setup = "SetupMonkMaceAspect",
		statLine = "MonkMaceAspectStatDisplay1",
		propertyChanges = {
			make_hero_speed_change(0.92),
			{
				WeaponName = "WeaponSworn",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkMaceSwing1",
					SwapOnFire = "WeaponSworn2",
					AddOnFire = "null",
					ChargeTime = 0.167,
					Cooldown = 0.12,
					BarrelLength = 60,
				},
			},
			{
				WeaponName = "WeaponSworn2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkMaceSwing2",
					SwapOnFire = "WeaponSworn3",
					AddOnFire = "null",
					ChargeTime = 0.167,
					Cooldown = 0.12,
					BarrelLength = 60,
				},
			},
			{
				WeaponName = "WeaponSworn3",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkMaceSwing3Slam",
					SwapOnFire = "null",
					AddOnFire = "null",
					ChargeTime = 0.267,
					Cooldown = 0.22,
					BarrelLength = 150,
				},
			},
			{
				WeaponName = "WeaponSwornDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkMaceSwing1",
					SwapOnFire = "WeaponSworn2",
					AddOnFire = "null",
					ChargeTime = 0.200,
					Cooldown = 0.10,
					BarrelLength = 100,
				},
			},
			{
				WeaponName = "WeaponSworn5",
				ExcludeLinked = true,
				WeaponProperties = {
					Enabled = false,
				},
			},
			{
				WeaponName = "WeaponSwornSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkMaceSpecialThunderLine",
					ChargeTime = 0.267,
					Cooldown = 1.20,
					MinChargeToFire = 1.0,
					FireOnRelease = false,
					ConsumeClipOnRelease = false,
					CancelChargeOnRelease = false,
					LockTriggerForCharge = false,
					LockTriggerForMinCharge = false,
					AllowExternalForceRelease = false,
					NumProjectiles = 3,
					ProjectileOffsetStart = "LEFT",
					ProjectileAngleStartOffset = math.rad(90),
					ProjectileAngleOffset = 0,
					BarrelLength = 380,
					ProjectileSpacing = 190,
					ProjectileIntervalStart = 0.01,
					ProjectileInterval = 0.20,
					AutoLock = false,
					ShowFreeAimLine = false,
				},
			},
			{
				WeaponName = "WeaponSwornSpecial2",
				ExcludeLinked = true,
				WeaponProperties = {
					Enabled = false,
				},
			},
		},
		weaponDataOverride = {
			WeaponSworn = {
				SwapOnFire = "WeaponSworn2",
				AddOnFire = "null",
				ChargeTime = 0.167,
				Cooldown = 0.12,
				BarrelLength = 60,
				FireScreenshake = {
					Distance = 6,
					Speed = 350,
					FalloffSpeed = 1400,
					Duration = 0.12,
					Angle = 90,
				},
			},
			WeaponSworn2 = {
				SwapOnFire = "WeaponSworn3",
				AddOnFire = "null",
				ChargeTime = 0.167,
				Cooldown = 0.12,
				BarrelLength = 60,
			},
			WeaponSworn3 = {
				SwapOnFire = "null",
				AddOnFire = "null",
				ChargeTime = 0.267,
				Cooldown = 0.22,
				BarrelLength = 150,
				FireScreenshake = {
					Distance = 10,
					Speed = 450,
					FalloffSpeed = 1600,
					Duration = 0.16,
					Angle = 90,
				},
			},
			WeaponSwornSpecial = {
				NumProjectiles = 3,
				ProjectileOffsetStart = "LEFT",
				ProjectileAngleStartOffset = math.rad(90),
				ProjectileAngleOffset = 0,
				BarrelLength = 380,
				ProjectileSpacing = 190,
				ProjectileIntervalStart = 0.01,
				ProjectileInterval = 0.20,
				AutoLock = false,
				ChargeTime = 0.267,
				Cooldown = 1.20,
				MinChargeToFire = 1.0,
				FireOnRelease = false,
				ConsumeClipOnRelease = false,
				CancelChargeOnRelease = false,
				LockTriggerForCharge = false,
				LockTriggerForMinCharge = false,
				AllowExternalForceRelease = false,
				ShowFreeAimLine = false,
				ShowManaIndicator = false,
				SkipManaIndicatorIfZeroManaCost = true,
				OnChargeFunctionNames = {},
				ChargeWeaponData = {},
				ChargeWeaponStages = {},
			},
		},
	},
}

local MONK_SOUND_CONFIGS = {
	StaffMonkAspect = {
		heroClass = "Monk",
		primaryFire = "MagicStaff_Throw",
		exFire = "MagicStaff_Throw",
		specialCharge = "MagicStaff_Charge_Prepare",
		specialFire = "MagicStaff_Charge_Release_Small",
		specialExFire = "MagicStaff_Charge_Release_Large",
		impactSmall = "Impact_Bludgeoning_Small",
		impactBig = "Impact_Bludgeoning_Big",
	},
	StaffMonkMaceAspect = {
		heroClass = "Monk",
		primaryFire = "Mace_Primary_Swing",
		primary3Fire = "Mace_Primary_Slam",
		exFire = "Mace_Primary_Slam",
		specialFire = "Mace_Secondary_Summon",
		specialExFire = "Mace_Secondary_Lightning",
		impactSmall = "Impact_Bludgeoning_Small",
		impactBig = "Impact_Bludgeoning_Big",
	},
}

for _, spec in ipairs(MONK_ASPECTS) do
	if game.SwornMergeAspectSounds and MONK_SOUND_CONFIGS[spec.name] then
		game.SwornMergeAspectSounds(spec, MONK_SOUND_CONFIGS[spec.name])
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
		OverrideWeaponFireNames = spec.overrideWeaponFireNames,
		SetupFunction = {
			Threaded = true,
			Name = spec.setup,
		},
		OnUnequipFunctionName = "EndMonkAspect",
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
