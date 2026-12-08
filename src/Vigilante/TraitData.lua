---@meta _
---@diagnostic disable: lowercase-global

local VIGILANTE_ASPECTS = {
	{
		name = "DaggerVigilanteSwordAspect",
		mesh = "Vigilante_Sword_Mesh",
		icon = "VigilanteIcon_Sword",
		setup = "SetupVigilanteSwordAspect",
		statLine = "VigilanteSwordAspectStatDisplay1",
		propertyChanges = {
			{
				WeaponName = "WeaponDagger",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteSwordSlash1",
					SwapOnFire = "WeaponDagger2",
					BarrelLength = 25,
				},
			},
			{
				WeaponName = "WeaponDagger2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteSwordSlash2",
					SwapOnFire = "WeaponDaggerDouble",
					BarrelLength = 25,
				},
			},
			{
				WeaponName = "WeaponDaggerDouble",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteSwordSlash3",
					SwapOnFire = "null",
					BarrelLength = 35,
				},
			},
			{
				WeaponName = "WeaponDaggerDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteSwordSlash1",
					BarrelLength = 25,
				},
			},
			{
				WeaponName = "WeaponDagger5",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteSwordHeavyCleave",
					BarrelLength = 35,
				},
			},
			{
				WeaponName = "WeaponDaggerThrow",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteSwordSpin",
					BarrelLength = 0,
					ShowFreeAimLine = false,
					AutoLock = false,
					NumProjectiles = 1,
				},
			},
		},
		weaponDataOverride = {
			WeaponDagger = {
				SwapOnFire = "WeaponDagger2",
				BarrelLength = 25,
			},
			WeaponDagger2 = {
				SwapOnFire = "WeaponDaggerDouble",
				BarrelLength = 25,
			},
			WeaponDaggerDouble = {
				SwapOnFire = "null",
				BarrelLength = 35,
			},
			WeaponDaggerThrow = {
				BarrelLength = 0,
				ShowFreeAimLine = false,
				AutoLock = false,
				ChargeWeaponStages = {
					{
						ManaCost = 15,
						Wait = 0.45,
						WeaponProperties = {
							Projectile = "VigilanteSwordSpinCharged",
							FireGraphic = "Melinoe_Dagger_SpecialEx_Fire",
							NumProjectiles = 1,
							AdditionalProjectileWaveChance = 0,
						},
						ProjectileProperties = {
							Damage = 55,
							DamageRadius = 340,
						},
						ApplyEffects = {
							"WeaponDaggerThrowEXDisable",
							"WeaponDaggerThrowEXDisableCancellable",
							"WeaponDaggerThrowEXDisableMoveHold",
						},
						ChannelSlowEventOnEnter = true,
					},
				},
			},
		},
	},
	{
		name = "DaggerVigilanteBoStaffAspect",
		mesh = "Vigilante_BoStaff_Mesh",
		icon = "VigilanteIcon_BoStaff",
		setup = "SetupVigilanteBoStaffAspect",
		statLine = "VigilanteBoStaffAspectStatDisplay1",
		propertyChanges = {
			{
				WeaponName = "WeaponDagger",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteBoStaffStrike1",
					SwapOnFire = "WeaponDagger2",
					BarrelLength = 40,
					AutoLockRange = 280,
				},
			},
			{
				WeaponName = "WeaponDagger2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteBoStaffStrike2",
					SwapOnFire = "WeaponDaggerMultiStab",
					BarrelLength = 40,
					AutoLockRange = 280,
				},
			},
			{
				WeaponName = "WeaponDaggerMultiStab",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteBoStaffFlurry",
					SwapOnFire = "WeaponDaggerDouble",
					NumProjectiles = 3,
					ProjectileInterval = 0.05,
					BarrelLength = 40,
					AutoLockRange = 300,
				},
			},
			{
				WeaponName = "WeaponDaggerDouble",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteBoStaffFinisher",
					SwapOnFire = "null",
					BarrelLength = 45,
				},
			},
			{
				WeaponName = "WeaponDaggerDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteBoStaffStrike1",
					BarrelLength = 40,
				},
			},
			{
				WeaponName = "WeaponDagger5",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteBoStaffChargedSlam",
					BarrelLength = 0,
				},
			},
			{
				WeaponName = "WeaponDaggerThrow",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteBoStaffHeavySlam",
					BarrelLength = 0,
					ShowFreeAimLine = false,
					AutoLock = false,
					NumProjectiles = 1,
				},
			},
		},
		weaponDataOverride = {
			WeaponDagger = {
				SwapOnFire = "WeaponDagger2",
				BarrelLength = 40,
				AutoLockRange = 280,
			},
			WeaponDagger2 = {
				SwapOnFire = "WeaponDaggerMultiStab",
				BarrelLength = 40,
				AutoLockRange = 280,
			},
			WeaponDaggerMultiStab = {
				SwapOnFire = "WeaponDaggerDouble",
				NumProjectiles = 3,
				ProjectileInterval = 0.05,
				BarrelLength = 40,
			},
			WeaponDaggerDouble = {
				SwapOnFire = "null",
				BarrelLength = 45,
			},
			WeaponDaggerThrow = {
				BarrelLength = 0,
				ShowFreeAimLine = false,
				AutoLock = false,
				ChargeWeaponStages = {
					{
						ManaCost = 15,
						Wait = 0.50,
						WeaponProperties = {
							Projectile = "VigilanteBoStaffChargedSlam",
							FireGraphic = "Melinoe_Dagger_SpecialEx_Fire",
							NumProjectiles = 1,
							AdditionalProjectileWaveChance = 0,
						},
						ProjectileProperties = {
							Damage = 110,
							DamageRadius = 380,
						},
						ApplyEffects = {
							"WeaponDaggerThrowEXDisable",
							"WeaponDaggerThrowEXDisableCancellable",
							"WeaponDaggerThrowEXDisableMoveHold",
						},
						ChannelSlowEventOnEnter = true,
					},
				},
			},
		},
	},
	{
		name = "DaggerVigilanteChakramsAspect",
		mesh = "Vigilante_Chakrams_Mesh",
		icon = "VigilanteIcon_Chakrams",
		setup = "SetupVigilanteChakramsAspect",
		statLine = "VigilanteChakramsAspectStatDisplay1",
		propertyChanges = {
			{
				WeaponName = "WeaponDagger",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteChakramThrow",
					SwapOnFire = "WeaponDagger2",
					BarrelLength = 40,
					ShowFreeAimLine = true,
					AimLineAnimation = "AuraAimLine",
					AutoLockRange = 760,
				},
			},
			{
				WeaponName = "WeaponDagger2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteChakramThrow",
					SwapOnFire = "null",
					BarrelLength = 40,
					AutoLockRange = 760,
				},
			},
			{
				WeaponName = "WeaponDaggerDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteChakramThrow",
					BarrelLength = 40,
				},
			},
			{
				WeaponName = "WeaponDagger5",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteChakramHeavy",
					NumProjectiles = 2,
					ProjectileAngleOffset = 18,
					BarrelLength = 40,
				},
			},
			{
				WeaponName = "WeaponDaggerThrow",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteChakramSpin",
					NumProjectiles = 3,
					ProjectileAngleOffset = 20,
					BarrelLength = 40,
					ShowFreeAimLine = true,
					AimLineAnimation = "AuraAimLine",
				},
			},
		},
		weaponDataOverride = {
			WeaponDagger = {
				SwapOnFire = "WeaponDagger2",
				BarrelLength = 40,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
				AutoLockRange = 760,
			},
			WeaponDagger2 = {
				SwapOnFire = "null",
				BarrelLength = 40,
			},
			WeaponDagger5 = {
				NumProjectiles = 2,
				ProjectileAngleOffset = 18,
				BarrelLength = 40,
			},
			WeaponDaggerThrow = {
				BarrelLength = 40,
				NumProjectiles = 3,
				ProjectileAngleOffset = 20,
				ChargeWeaponStages = {
					{
						ManaCost = 12,
						Wait = 0.38,
						WeaponProperties = {
							Projectile = "VigilanteChakramSpin",
							FireGraphic = "Melinoe_Dagger_SpecialEx_Fire",
							NumProjectiles = 6,
							ProjectileAngleOffset = 60,
							AdditionalProjectileWaveChance = 0,
						},
						ApplyEffects = {
							"WeaponDaggerThrowEXDisable",
							"WeaponDaggerThrowEXDisableCancellable",
							"WeaponDaggerThrowEXDisableMoveHold",
						},
						ChannelSlowEventOnEnter = true,
					},
				},
			},
		},
	},
	{
		name = "DaggerVigilanteBowAspect",
		mesh = "Vigilante_Bow_Mesh",
		icon = "VigilanteIcon_Bow",
		setup = "SetupVigilanteBowAspect",
		statLine = "VigilanteBowAspectStatDisplay1",
		propertyChanges = {
			{
				WeaponName = "WeaponDagger",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteBowArrow",
					SwapOnFire = "null",
					BarrelLength = 50,
					ShowFreeAimLine = true,
					AimLineAnimation = "AuraAimLine",
					AutoLockRange = 900,
				},
			},
			{
				WeaponName = "WeaponDaggerDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteBowArrow",
					BarrelLength = 50,
				},
			},
			{
				WeaponName = "WeaponDagger5",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteBowChargedArrow",
					BarrelLength = 50,
				},
			},
			{
				WeaponName = "WeaponDaggerThrow",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "VigilanteBowBomb",
					BarrelLength = 40,
					NumProjectiles = 1,
					ShowFreeAimLine = true,
					AimLineAnimation = "AuraAimLine",
				},
			},
		},
		weaponDataOverride = {
			WeaponDagger = {
				SwapOnFire = "null",
				BarrelLength = 50,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
				AutoLockRange = 900,
			},
			WeaponDaggerThrow = {
				BarrelLength = 40,
				NumProjectiles = 1,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
				ChargeWeaponStages = {
					{
						ManaCost = 15,
						Wait = 0.50,
						WeaponProperties = {
							Projectile = "VigilanteBowVolleyBomb",
							FireGraphic = "Melinoe_Dagger_SpecialEx_Fire",
							NumProjectiles = 3,
							ProjectileAngleOffset = 18,
							AdditionalProjectileWaveChance = 0,
						},
						ProjectileProperties = {
							Damage = 95,
							DamageRadius = 310,
						},
						ApplyEffects = {
							"WeaponDaggerThrowEXDisable",
							"WeaponDaggerThrowEXDisableCancellable",
							"WeaponDaggerThrowEXDisableMoveHold",
						},
						ChannelSlowEventOnEnter = true,
					},
				},
			},
		},
	},
}

for _, spec in ipairs(VIGILANTE_ASPECTS) do
	local aspectData = {
		Name = spec.name,
		InheritFrom = { "WeaponEnchantmentTrait" },
		IsWeaponEnchantment = true,
		InfoBackingAnimation = "WeaponSlotBase",
		Slot = "Aspect",
		HideInHUD = true,
		HideInRunHistory = true,
		Icon = spec.icon,
		RequiredWeapon = "WeaponDagger",
		WeaponKitGrannyModel = spec.mesh,
		PropertyChanges = spec.propertyChanges,
		WeaponDataOverride = spec.weaponDataOverride,
		SetupFunction = {
			Threaded = true,
			Name = spec.setup,
		},
		OnUnequipFunctionName = "EndVigilanteAspect",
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
		local daggerOrder = game.ScreenData.WeaponUpgradeScreen.DisplayOrder.WeaponDagger
		if daggerOrder then
			local found = false
			for _, name in ipairs(daggerOrder) do
				if name == spec.name then
					found = true
					break
				end
			end
			if not found then
				table.insert(daggerOrder, spec.name)
			end
		end
	end
end
