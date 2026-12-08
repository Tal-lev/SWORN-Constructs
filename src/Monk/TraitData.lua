---@meta _
---@diagnostic disable: lowercase-global

local ATTACK_WEAPONS = {
	"WeaponStaffSwing",
	"WeaponStaffSwing2",
	"WeaponStaffSwing3",
	"WeaponStaffDash",
}

local CHARGED_AND_SPECIAL_WEAPONS = {
	"WeaponStaffSwing5",
	"WeaponStaffBall",
	"WeaponStaffBall2",
}

local function make_projectile_changes(attackProj, chargedProj)
	local changes = {}
	for _, weaponName in ipairs(ATTACK_WEAPONS) do
		table.insert(changes, {
			WeaponName = weaponName,
			WeaponProperty = "Projectile",
			ChangeValue = attackProj,
		})
	end
	for _, weaponName in ipairs(CHARGED_AND_SPECIAL_WEAPONS) do
		table.insert(changes, {
			WeaponName = weaponName,
			WeaponProperty = "Projectile",
			ChangeValue = chargedProj,
		})
	end
	return changes
end

local MONK_ASPECTS = {
	{
		name = "StaffMonkAspect",
		mesh = "Monk_MagicStaff_Mesh",
		icon = "MonkIcon_MagicStaff",
		setup = "SetupMonkAspect",
		statLine = "MonkAspectStatDisplay1",
		propertyChanges = {
			{
				WeaponName = "WeaponStaffSwing",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkStaffCubeProjectile",
					SwapOnFire = "null",
					BarrelLength = 50,
				},
			},
			{
				WeaponName = "WeaponStaffDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkStaffCubeProjectile",
					SwapOnFire = "null",
					BarrelLength = 50,
				},
			},
			{
				WeaponName = "WeaponStaffSwing5",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkStaffCubeChargedProjectile",
					BarrelLength = 50,
				},
			},
			{
				WeaponName = "WeaponStaffBall",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkStaffSpecialNova",
					BarrelLength = 0,
					SelfVelocity = 0,
					ShowFreeAimLine = false,
					AutoLock = false,
				},
			},
			{
				WeaponName = "WeaponStaffBall2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkStaffSpecialNovaStage1",
				},
			},
		},
		weaponDataOverride = {
			WeaponStaffSwing = {
				BarrelLength = 50,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
			},
			WeaponStaffBall = {
				BarrelLength = 0,
				SelfVelocity = 0,
				ShowFreeAimLine = false,
				AutoLock = false,
				ChargeWeaponStages = {
					{
						ManaCost = 10,
						Wait = 0.45,
						WeaponProperties = {
							Projectile = "MonkStaffSpecialNovaStage1",
							AdditionalProjectileWaveChance = 0,
							Cooldown = 0.31,
							ClipRegenInterval = 0,
							FireGraphic = "Melinoe_Staff_SpecialEx1_Fire",
							SelfVelocity = 0,
						},
						ProjectileProperties = {
							DamageRadius = 330,
							Damage = 75,
						},
						ApplyEffects = { "Special1DisableMoveHold" },
						FxOnStart = "StaffBoltCharge",
						ChannelSlowEventOnStart = true,
					},
					{
						ManaCost = 20,
						Wait = 0.90,
						WeaponProperties = {
							Projectile = "MonkStaffSpecialNovaStage2",
							AdditionalProjectileWaveChance = 0,
							Cooldown = 0.31,
							ClipRegenInterval = 0,
							FireGraphic = "Melinoe_Staff_SpecialEx1_Fire",
							SelfVelocity = 0,
						},
						ProjectileProperties = {
							DamageRadius = 450,
							Damage = 120,
						},
						ApplyEffects = { "Special1DisableMoveHold" },
						FxOnStart = "StaffBoltCharge",
						ChannelSlowEventOnStart = true,
					},
				},
			},
		},
	},
	{
		name = "StaffMonkTomeAspect",
		mesh = "Monk_Tome_Mesh",
		icon = "MonkIcon_Tome",
		setup = "SetupMonkTomeAspect",
		statLine = "MonkTomeAspectStatDisplay1",
		attackProj = "MonkTomeBolt",
		chargedProj = "MonkTomeChargedBlast",
		weaponDataOverride = {
			WeaponStaffSwing = {
				BarrelLength = 40,
				NumProjectiles = 3,
				ProjectileAngleOffset = 18,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
			},
		},
	},
	{
		name = "StaffMonkChimesAspect",
		mesh = "Monk_Chimes_Mesh",
		icon = "MonkIcon_Chimes",
		setup = "SetupMonkChimesAspect",
		statLine = "MonkChimesAspectStatDisplay1",
		attackProj = "MonkChimesWave",
		chargedProj = "MonkChimesResonanceNova",
		weaponDataOverride = {
			WeaponStaffSwing = {
				BarrelLength = 30,
				AutoLockRange = 600,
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
			{
				WeaponName = "WeaponStaffSwing",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkMaceSwing1",
					BarrelLength = -80,
				},
			},
			{
				WeaponName = "WeaponStaffSwing2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkMaceSwing2",
					BarrelLength = -80,
				},
			},
			{
				WeaponName = "WeaponStaffSwing3",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkMaceSwing3Slam",
					BarrelLength = -60,
				},
			},
			{
				WeaponName = "WeaponStaffDash",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkMaceSwing1",
					BarrelLength = -80,
				},
			},
			{
				WeaponName = "WeaponStaffSwing5",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkMaceHeavySlam",
					BarrelLength = -60,
				},
			},
			{
				WeaponName = "WeaponStaffBall",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkMaceSpecialThunderLine",
					BarrelLength = 40,
					ShowFreeAimLine = true,
					AimLineAnimation = "AuraAimLine",
				},
			},
			{
				WeaponName = "WeaponStaffBall2",
				ExcludeLinked = true,
				WeaponProperties = {
					Projectile = "MonkMaceOmegaSpecialThunderLine",
					BarrelLength = 40,
				},
			},
		},
		weaponDataOverride = {
			WeaponStaffSwing = {
				BarrelLength = -80,
				FireScreenshake = {
					Distance = 6,
					Speed = 350,
					FalloffSpeed = 1400,
					Duration = 0.12,
					Angle = 90,
				},
			},
			WeaponStaffSwing2 = {
				BarrelLength = -80,
			},
			WeaponStaffSwing3 = {
				BarrelLength = -60,
				FireScreenshake = {
					Distance = 10,
					Speed = 450,
					FalloffSpeed = 1600,
					Duration = 0.16,
					Angle = 90,
				},
			},
			WeaponStaffBall = {
				BarrelLength = 40,
				ShowFreeAimLine = true,
				AimLineAnimation = "AuraAimLine",
				ChargeWeaponStages = {
					{
						ManaCost = 15,
						Wait = 0.55,
						WeaponProperties = {
							Projectile = "MonkMaceOmegaSpecialThunderLine",
							AdditionalProjectileWaveChance = 0,
							Cooldown = 0.31,
							ClipRegenInterval = 0,
							FireGraphic = "Melinoe_Staff_SpecialEx1_Fire",
							SelfVelocity = 0,
						},
						ProjectileProperties = {
							DamageRadius = 260,
							Damage = 95,
						},
						ApplyEffects = { "Special1DisableMoveHold" },
						FxOnStart = "StaffBoltCharge",
						ChannelSlowEventOnStart = true,
					},
				},
			},
		},
	},
}

for _, spec in ipairs(MONK_ASPECTS) do
	local aspectData = {
		Name = spec.name,
		InheritFrom = { "WeaponEnchantmentTrait" },
		IsWeaponEnchantment = true,
		InfoBackingAnimation = "WeaponSlotBase",
		Slot = "Aspect",
		HideInHUD = true,
		HideInRunHistory = true,
		Icon = spec.icon,
		RequiredWeapon = "WeaponStaffSwing",
		WeaponKitGrannyModel = spec.mesh,
		ReplacementGrannyModels = {
			WeaponStaff_Mesh = spec.mesh,
		},
		PropertyChanges = spec.propertyChanges or make_projectile_changes(spec.attackProj, spec.chargedProj),
		WeaponDataOverride = spec.weaponDataOverride,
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

	if game.ScreenData and game.ScreenData.WeaponUpgradeScreen and game.ScreenData.WeaponUpgradeScreen.DisplayOrder then
		local staffOrder = game.ScreenData.WeaponUpgradeScreen.DisplayOrder.WeaponStaffSwing
		if staffOrder then
			local found = false
			for _, name in ipairs(staffOrder) do
				if name == spec.name then
					found = true
					break
				end
			end
			if not found then
				table.insert(staffOrder, spec.name)
			end
		end
	end
end
