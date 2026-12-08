---@meta _
---@diagnostic disable: lowercase-global

local ROOK_ASPECTS = {
	{
		name = "AxeRookHalberdAspect",
		mesh = "Rook_Halberd_Mesh",
		icon = "RookIcon_Halberd",
		setup = "SetupRookHalberdAspect",
		statLine = "RookHalberdAspectStatDisplay1",
		propertyChanges = {
			{
				WeaponName = "WeaponAxe",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookHalberdSweep1",
					SwapOnFire = "WeaponAxe2",
					BarrelLength = 0,
				},
			},
			{
				WeaponName = "WeaponAxe2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookHalberdSweep2",
					SwapOnFire = "null",
					BarrelLength = 0,
				},
			},
			{
				WeaponName = "WeaponAxeDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookHalberdSweep1",
					SwapOnFire = "WeaponAxe2",
					BarrelLength = 0,
				},
			},
			{
				WeaponName = "WeaponAxeSpin",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookHalberdCleaveSpin",
					BarrelLength = 0,
				},
			},
			{
				WeaponName = "WeaponAxeSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookHalberdLunge",
					BarrelLength = 120,
					ShowFreeAimLine = true,
					AutoLock = true,
					Cooldown = 0.55,
				},
			},
			{
				WeaponName = "WeaponAxeSpecialSwing",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookHalberdLungeCharged",
					BarrelLength = 140,
					NumProjectiles = 1,
					ProjectileInterval = 0,
					ProjectileSpacing = 0,
					ShowFreeAimLine = true,
					AutoLock = true,
				},
			},
		},
		weaponDataOverride = {
			WeaponAxe = {
				SwapOnFire = "WeaponAxe2",
				BarrelLength = 0,
			},
			WeaponAxe2 = {
				SwapOnFire = "null",
				BarrelLength = 0,
			},
			WeaponAxeSpecial = {
				BarrelLength = 120,
				Cooldown = 0.55,
				ShowFreeAimLine = true,
				AutoLock = true,
			},
			WeaponAxeSpecialSwing = {
				ManaCost = 20,
				BarrelLength = 140,
				NumProjectiles = 1,
				ProjectileInterval = 0,
				ProjectileSpacing = 0,
				ShowFreeAimLine = true,
				AutoLock = true,
			},
		},
	},
	{
		name = "AxeRookGauntletsAspect",
		mesh = "Rook_Gauntlets_Mesh",
		icon = "RookIcon_Gauntlets",
		setup = "SetupRookGauntletsAspect",
		statLine = "RookGauntletsAspectStatDisplay1",
		propertyChanges = {
			{
				WeaponName = "WeaponAxe",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookGauntletJab1",
					SwapOnFire = "WeaponAxe2",
					BarrelLength = 20,
				},
			},
			{
				WeaponName = "WeaponAxe2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookGauntletJab2",
					SwapOnFire = "WeaponAxe3",
					BarrelLength = 25,
				},
			},
			{
				WeaponName = "WeaponAxe3",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookGauntletHook",
					BarrelLength = 35,
				},
			},
			{
				WeaponName = "WeaponAxeDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookGauntletJab1",
					SwapOnFire = "WeaponAxe2",
					BarrelLength = 20,
				},
			},
			{
				WeaponName = "WeaponAxeSpin",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookGauntletRush",
					BarrelLength = 30,
				},
			},
			{
				WeaponName = "WeaponAxeSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookGauntletSlam",
					BarrelLength = 90,
					Cooldown = 0.6,
				},
			},
			{
				WeaponName = "WeaponAxeSpecialSwing",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookGauntletSlamCharged",
					BarrelLength = 110,
					NumProjectiles = 3,
					ProjectileSpacing = 180,
				},
			},
		},
		weaponDataOverride = {
			WeaponAxe = {
				SwapOnFire = "WeaponAxe2",
				BarrelLength = 20,
			},
			WeaponAxe2 = {
				SwapOnFire = "WeaponAxe3",
				BarrelLength = 25,
				ControlWindow = 0.4,
			},
			WeaponAxe3 = {
				BarrelLength = 35,
				ControlWindow = 0.5,
			},
			WeaponAxeSpecial = {
				BarrelLength = 90,
				Cooldown = 0.6,
			},
			WeaponAxeSpecialSwing = {
				ManaCost = 25,
				BarrelLength = 110,
				NumProjectiles = 3,
				ProjectileSpacing = 180,
			},
		},
	},
	{
		name = "AxeRookGreatHammerAspect",
		mesh = "Rook_GreatHammer_Mesh",
		icon = "RookIcon_GreatHammer",
		setup = "SetupRookGreatHammerAspect",
		statLine = "RookGreatHammerAspectStatDisplay1",
		propertyChanges = {
			{
				WeaponName = "WeaponAxe",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookHammerSwing1",
					SwapOnFire = "WeaponAxe2",
					BarrelLength = 0,
				},
			},
			{
				WeaponName = "WeaponAxe2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookHammerSwing2",
					SwapOnFire = "WeaponAxe3",
					BarrelLength = 0,
				},
			},
			{
				WeaponName = "WeaponAxe3",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookHammerSmash3",
					BarrelLength = 220,
				},
			},
			{
				WeaponName = "WeaponAxeDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookHammerSwing1",
					SwapOnFire = "WeaponAxe2",
					BarrelLength = 0,
				},
			},
			{
				WeaponName = "WeaponAxeSpin",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookHammerSpin",
					BarrelLength = 0,
				},
			},
			{
				WeaponName = "WeaponAxeSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookHammerShockwave",
					BarrelLength = 120,
					Cooldown = 0.75,
				},
			},
			{
				WeaponName = "WeaponAxeSpecialSwing",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookHammerQuake",
					BarrelLength = 140,
					NumProjectiles = 3,
					ProjectileSpacing = 220,
				},
			},
		},
		weaponDataOverride = {
			WeaponAxe = {
				SwapOnFire = "WeaponAxe2",
				BarrelLength = 0,
			},
			WeaponAxe2 = {
				SwapOnFire = "WeaponAxe3",
				BarrelLength = 0,
			},
			WeaponAxe3 = {
				BarrelLength = 220,
			},
			WeaponAxeSpecial = {
				BarrelLength = 120,
				Cooldown = 0.75,
			},
			WeaponAxeSpecialSwing = {
				ManaCost = 30,
				BarrelLength = 140,
				NumProjectiles = 3,
				ProjectileSpacing = 220,
			},
		},
	},
	{
		name = "AxeRookHandCannonAspect",
		mesh = "Rook_HandCannon_Mesh",
		icon = "RookIcon_HandCannon",
		setup = "SetupRookHandCannonAspect",
		statLine = "RookHandCannonAspectStatDisplay1",
		propertyChanges = {
			{
				WeaponName = "WeaponAxe",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookCannonShot",
					SwapOnFire = "null",
					BarrelLength = 80,
					AutoLock = true,
					AutoLockRange = 950,
					ShowFreeAimLine = true,
					AimLineAnimation = "AuraAimLine",
				},
			},
			{
				WeaponName = "WeaponAxe2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookCannonShot",
					SwapOnFire = "null",
					BarrelLength = 80,
					AutoLock = true,
					AutoLockRange = 950,
					ShowFreeAimLine = true,
					AimLineAnimation = "AuraAimLine",
				},
			},
			{
				WeaponName = "WeaponAxeDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookCannonShot",
					SwapOnFire = "null",
					BarrelLength = 80,
					AutoLock = true,
					ShowFreeAimLine = true,
					AimLineAnimation = "AuraAimLine",
				},
			},
			{
				WeaponName = "WeaponAxeSpin",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookCannonHeavyBlast",
					BarrelLength = 80,
					AutoLock = true,
					AutoLockRange = 950,
					ShowFreeAimLine = true,
					AimLineAnimation = "AuraAimLine",
				},
			},
			{
				WeaponName = "WeaponAxeSpecial",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookCannonBarrage",
					BarrelLength = 80,
					AutoLock = true,
					AutoLockRange = 900,
					ShowFreeAimLine = true,
					AimLineAnimation = "AuraAimLine",
					Cooldown = 0.65,
				},
			},
			{
				WeaponName = "WeaponAxeSpecialSwing",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "RookCannonBarrageVolley",
					BarrelLength = 80,
					NumProjectiles = 3,
					Spread = 24,
					ProjectileSpacing = 0,
					ProjectileInterval = 0.05,
					AutoLock = true,
					AutoLockRange = 900,
					ShowFreeAimLine = true,
					AimLineAnimation = "AuraAimLine",
				},
			},
		},
		weaponDataOverride = {
			WeaponAxe = {
				SwapOnFire = "null",
				BarrelLength = 80,
				AutoLock = true,
				AutoLockRange = 950,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
			},
			WeaponAxe2 = {
				SwapOnFire = "null",
				BarrelLength = 80,
				AutoLock = true,
				AutoLockRange = 950,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
			},
			WeaponAxeSpin = {
				BarrelLength = 80,
				AutoLock = true,
				AutoLockRange = 950,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
			},
			WeaponAxeSpecial = {
				BarrelLength = 80,
				Cooldown = 0.65,
				AutoLock = true,
				AutoLockRange = 900,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
			},
			WeaponAxeSpecialSwing = {
				ManaCost = 25,
				BarrelLength = 80,
				NumProjectiles = 3,
				Spread = 24,
				ProjectileSpacing = 0,
				ProjectileInterval = 0.05,
				AutoLock = true,
				AutoLockRange = 900,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
			},
		},
	},
}

for _, spec in ipairs(ROOK_ASPECTS) do
	local aspectData = {
		Name = spec.name,
		InheritFrom = { "WeaponEnchantmentTrait" },
		IsWeaponEnchantment = true,
		InfoBackingAnimation = "WeaponSlotBase",
		Slot = "Aspect",
		HideInHUD = true,
		HideInRunHistory = true,
		Icon = spec.icon,
		RequiredWeapon = "WeaponAxe",
		WeaponKitGrannyModel = spec.mesh,
		PropertyChanges = spec.propertyChanges,
		WeaponDataOverride = spec.weaponDataOverride,
		SetupFunction = {
			Threaded = true,
			Name = spec.setup,
		},
		OnUnequipFunctionName = "EndRookAspect",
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
		local axeOrder = game.ScreenData.WeaponUpgradeScreen.DisplayOrder.WeaponAxe
		if axeOrder then
			local found = false
			for _, name in ipairs(axeOrder) do
				if name == spec.name then
					found = true
					break
				end
			end
			if not found then
				table.insert(axeOrder, spec.name)
			end
		end
	end
end
