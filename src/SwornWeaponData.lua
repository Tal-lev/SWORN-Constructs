---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- WeaponSworn: Standalone SWORN Weapon Family + Hub_PreRun Pedestal WeaponKit
-- =============================================================================

local function make_sworn_surface_impacts(soundGuid)
	if not soundGuid then
		return {}
	end
	return {
		Invulnerable = soundGuid,
		Armored = soundGuid,
		Bone = soundGuid,
		Robot = soundGuid,
		Brick = soundGuid,
		Stone = soundGuid,
		Organic = soundGuid,
		StoneObstacle = soundGuid,
		BrickObstacle = soundGuid,
		MetalObstacle = soundGuid,
		BushObstacle = soundGuid,
		Shell = soundGuid,
	}
end

function game.SwornExpandTraitPropertyChanges(traitData)
	if not traitData then
		return
	end
	if traitData.InheritFrom and game.ProcessDataInheritance and game.TraitData then
		game.ProcessDataInheritance(traitData, game.TraitData)
	end
	local autoExpandProperties = {
		WeaponProperties = "WeaponProperty",
		ProjectileProperties = "ProjectileProperty",
		EffectProperties = "EffectProperty",
	}
	if traitData.PropertyChanges ~= nil and not traitData.ExpandedProperties then
		local addlPropertyChanges = {}
		for _, propertyChange in ipairs(traitData.PropertyChanges) do
			for expandFromName, expandToName in pairs(autoExpandProperties) do
				if propertyChange[expandFromName] then
					for property, changeValue in pairs(propertyChange[expandFromName]) do
						if property ~= "ReportValues" then
							local newPropertyChange = game.ShallowCopyTable(propertyChange)
							for autoExpandPropertyName in pairs(autoExpandProperties) do
								newPropertyChange[autoExpandPropertyName] = nil
							end
							newPropertyChange[expandToName] = property
							newPropertyChange.ChangeValue = changeValue
							newPropertyChange.ChangeType = propertyChange.ChangeType or "Absolute"
							if propertyChange[expandFromName].ReportValues then
								for reportKey, reportSourceName in pairs(propertyChange[expandFromName].ReportValues) do
									if reportSourceName == property then
										newPropertyChange.ReportValues = {}
										newPropertyChange.ReportValues[reportKey] = "ChangeValue"
									end
								end
							end
							table.insert(addlPropertyChanges, newPropertyChange)
						end
					end
				end
			end
			if propertyChange.SpeedPropertyChanges and game.WeaponData and game.WeaponData.DefaultWeaponValues then
				local weaponNames = propertyChange.WeaponNames and game.ShallowCopyTable(propertyChange.WeaponNames) or { propertyChange.WeaponName }
				for _, weaponName in pairs(weaponNames) do
					local newPropertyChanges = game.DeepCopyTable(game.WeaponData.DefaultWeaponValues.DefaultSpeedPropertyChanges)
					if game.WeaponData[weaponName] and game.WeaponData[weaponName].SpeedPropertyChanges then
						newPropertyChanges = game.DeepCopyTable(game.WeaponData[weaponName].SpeedPropertyChanges)
					end
					for _, newPropertyChange in pairs(newPropertyChanges) do
						newPropertyChange = game.MergeTables(newPropertyChange, propertyChange)
						newPropertyChange.WeaponNames = nil
						newPropertyChange.WeaponName = weaponName
						newPropertyChange.ChangeType = "Multiply"
						if newPropertyChange.InvertSource then
							if newPropertyChange.ChangeValue then
								newPropertyChange.ChangeValue = 1 / newPropertyChange.ChangeValue
							end
							if newPropertyChange.BaseValue then
								newPropertyChange.BaseValue = 1 / newPropertyChange.BaseValue
							end
						end
						newPropertyChange.SpeedPropertyChanges = nil
						table.insert(addlPropertyChanges, newPropertyChange)
					end
				end
			end
		end
		if not game.IsEmpty(addlPropertyChanges) and game.ConcatTableValues then
			game.ConcatTableValues(traitData.PropertyChanges, addlPropertyChanges)
		end
		traitData.ExpandedProperties = true
	end
end

function game.SwornMergeAspectSounds(aspectEntry, cfg)
	if not aspectEntry or not cfg then
		return
	end
	local a = game.SwornAudio or {}
	local ov = aspectEntry.weaponDataOverride
	if not ov then
		ov = {}
		aspectEntry.weaponDataOverride = ov
	end

	local lightEx = a[cfg.heroClass .. "_Exertion_Light"]
	local medEx = a[cfg.heroClass .. "_Exertion_Medium"]
	local heavyEx = a[cfg.heroClass .. "_Exertion_Heavy"]
	local smallImp = make_sworn_surface_impacts(a[cfg.impactSmall])
	local bigImp = make_sworn_surface_impacts(a[cfg.impactBig])

	local primaryFire = {}
	if lightEx then
		table.insert(primaryFire, { Name = lightEx })
	end
	if cfg.primaryFire then
		table.insert(primaryFire, { Name = a[cfg.primaryFire] })
	end
	local primaryCharge = {}
	if cfg.primaryCharge then
		table.insert(primaryCharge, { Name = a[cfg.primaryCharge], StoppedBy = { "ChargeCancel", "Fired" } })
	end

	local dashFire = {}
	if lightEx then
		table.insert(dashFire, { Name = lightEx })
	end
	if cfg.dashFire or cfg.primaryFire then
		table.insert(dashFire, { Name = a[cfg.dashFire or cfg.primaryFire] })
	end

	local exFire = {}
	if heavyEx or medEx then
		table.insert(exFire, { Name = heavyEx or medEx })
	end
	if cfg.exFire or cfg.primaryFire then
		table.insert(exFire, { Name = a[cfg.exFire or cfg.primaryFire] })
	end
	local exCharge = {}
	if cfg.exCharge or cfg.primaryCharge then
		table.insert(exCharge, { Name = a[cfg.exCharge or cfg.primaryCharge], StoppedBy = { "ChargeCancel", "Fired" } })
	end

	local spcFire = {}
	if medEx then
		table.insert(spcFire, { Name = medEx })
	end
	if cfg.specialFire then
		table.insert(spcFire, { Name = a[cfg.specialFire] })
	end
	local spcCharge = {}
	if cfg.specialCharge then
		table.insert(spcCharge, { Name = a[cfg.specialCharge], StoppedBy = { "ChargeCancel", "Fired" } })
	end

	local spcExFire = {}
	if heavyEx or medEx then
		table.insert(spcExFire, { Name = heavyEx or medEx })
	end
	if cfg.specialExFire or cfg.specialFire then
		table.insert(spcExFire, { Name = a[cfg.specialExFire or cfg.specialFire] })
	end

	local blinkFire = {}
	if cfg.heroClass == "Monk" then
		table.insert(blinkFire, { Name = a.Monk_Dodge_Start })
		table.insert(blinkFire, { Name = a.Monk_Dodge_End })
	elseif cfg.heroClass == "Rook" then
		table.insert(blinkFire, { Name = a.Rook_Dodge_Start })
		table.insert(blinkFire, { Name = a.Rook_Dodge_End })
	elseif cfg.heroClass == "Vigilante" then
		table.insert(blinkFire, { Name = a.Vigilante_Dodge })
	else
		table.insert(blinkFire, { Name = a.Specter_Dodge })
	end

	local castSfx = a[cfg.heroClass .. "_Cast"]
	local castFire = {}
	if medEx then
		table.insert(castFire, { Name = medEx })
	end
	if castSfx then
		table.insert(castFire, { Name = castSfx })
	end

	local map = {
		WeaponSworn = {
			ChargeSounds = primaryCharge,
			FireSounds = primaryFire,
			ImpactSounds = smallImp,
		},
		WeaponSworn2 = {
			ChargeSounds = primaryCharge,
			FireSounds = {
				medEx and { Name = medEx } or nil,
				cfg.primary2Fire and { Name = a[cfg.primary2Fire] } or (cfg.primaryFire and { Name = a[cfg.primaryFire] } or nil),
			},
			ImpactSounds = smallImp,
		},
		WeaponSworn3 = {
			ChargeSounds = primaryCharge,
			FireSounds = {
				heavyEx and { Name = heavyEx } or nil,
				cfg.primary3Fire and { Name = a[cfg.primary3Fire] } or (cfg.primaryFire and { Name = a[cfg.primaryFire] } or nil),
			},
			ImpactSounds = bigImp,
		},
		WeaponSworn4 = {
			ChargeSounds = primaryCharge,
			FireSounds = primaryFire,
			ImpactSounds = smallImp,
		},
		WeaponSwornCombo5 = {
			ChargeSounds = primaryCharge,
			FireSounds = {
				heavyEx and { Name = heavyEx } or nil,
				cfg.primary3Fire and { Name = a[cfg.primary3Fire] } or (cfg.primaryFire and { Name = a[cfg.primaryFire] } or nil),
			},
			ImpactSounds = bigImp,
		},
		WeaponSworn5 = {
			ChargeSounds = exCharge,
			FireSounds = exFire,
			ImpactSounds = bigImp,
		},
		WeaponSwornDash = {
			ChargeSounds = {},
			FireSounds = dashFire,
			ImpactSounds = smallImp,
		},
		WeaponSwornSpecial = {
			ChargeSounds = spcCharge,
			FireSounds = spcFire,
			ImpactSounds = bigImp,
		},
		WeaponSwornSpecial2 = {
			ChargeSounds = spcCharge,
			FireSounds = spcExFire,
			ImpactSounds = bigImp,
		},
		WeaponSwornBlinkSpecial = {
			ChargeSounds = spcCharge,
			FireSounds = spcFire,
			ImpactSounds = bigImp,
		},
		WeaponSwornBow = {
			ChargeSounds = primaryCharge,
			FireSounds = primaryFire,
			ImpactSounds = smallImp,
		},
		WeaponSwornTome = {
			ChargeSounds = primaryCharge,
			FireSounds = primaryFire,
			ImpactSounds = smallImp,
		},
		WeaponSwornAnywhereSpecial = {
			ChargeSounds = spcCharge,
			FireSounds = spcFire,
			ImpactSounds = bigImp,
		},
		WeaponBlink = {
			ChargeSounds = {},
			FireSounds = blinkFire,
			ImpactSounds = smallImp,
		},
		WeaponCast = {
			ChargeSounds = {},
			FireSounds = castFire,
			ImpactSounds = smallImp,
		},
	}

	for wname, snd in pairs(map) do
		ov[wname] = ov[wname] or {}
		ov[wname].Sounds = snd
	end
end

local SWORN_WEAPON_LINKED_ATTACKS = {
	"WeaponSworn2",
	"WeaponSworn3",
	"WeaponSworn4",
	"WeaponSwornCombo5",
	"WeaponSworn5",
	"WeaponSwornDash",
	"WeaponSwornBow",
	"WeaponSwornTome",
}

local SWORN_WEAPON_ALL_SUBWEAPONS = {
	"WeaponSworn2",
	"WeaponSworn3",
	"WeaponSworn4",
	"WeaponSwornCombo5",
	"WeaponSworn5",
	"WeaponSwornDash",
	"WeaponSwornSpecial",
	"WeaponSwornSpecial2",
}

local SWORN_ALL_ASPECT_ORDER = {
	"StaffMonkMaceAspect",
	"StaffMonkAspect",
	"StaffMonkTomeAspect",
	"StaffMonkChimesAspect",
}

local SWORN_ANIM_FALLBACKS = {
	Sworn_Idle = "Monk_Player_Idle",
	Sworn_Run = "Monk_Player_Run",
	Sworn_Dash = "Monk_Player_Idle",
	Sworn_Interact = "Monk_Player_Interact",
	Sworn_Attack1_Start = "Monk_Player_Idle",
	Sworn_Attack1_Fire = "Monk_Player_Attack1",
	Sworn_Attack1_End = "Monk_Player_Idle",
	Sworn_Attack2_Start = "Monk_Player_Idle",
	Sworn_Attack2_Fire = "Monk_Player_Attack2",
	Sworn_Attack2_End = "Monk_Player_Idle",
	Sworn_Attack3_Start = "Monk_Player_Idle",
	Sworn_Attack3_Fire = "Monk_Player_Attack3",
	Sworn_Attack3_End = "Monk_Player_Idle",
	Sworn_Attack4_Start = "Monk_Player_Idle",
	Sworn_Attack4_Fire = "Monk_Player_Attack1",
	Sworn_Attack4_End = "Monk_Player_Idle",
	Sworn_Attack5_Start = "Monk_Player_Idle",
	Sworn_Attack5_Fire = "Monk_Player_Attack3",
	Sworn_Attack5_End = "Monk_Player_Idle",
	Sworn_AttackDash_Start = "Monk_Player_Idle",
	Sworn_AttackDash_Fire = "Monk_Player_Attack1",
	Sworn_AttackDash_End = "Monk_Player_Idle",
	Sworn_AttackEx_Start = "Monk_Player_SpecialCharge",
	Sworn_AttackEx_Fire = "Monk_Player_SpecialSlam",
	Sworn_AttackEx_End = "Monk_Player_Idle",
	Sworn_Special_Start = "Monk_Player_SpecialCharge",
	Sworn_Special_StartLoop = "Monk_Player_SpecialCharge",
	Sworn_Special_Fire = "Monk_Player_SpecialSlam",
	Sworn_Special_End = "Monk_Player_Idle",
	Sworn_Special2_Start = "Monk_Player_SpecialCharge",
	Sworn_Special2_Fire = "Monk_Player_SpecialSlam",
	Sworn_Special2_End = "Monk_Player_Idle",
	Sworn_SpecialEx_Start = "Monk_Player_SpecialCharge",
	Sworn_SpecialEx_Fire = "Monk_Player_SpecialSlam",
	Sworn_SpecialEx_End = "Monk_Player_Idle",
}

local SWORN_EXTRA_KIT_MODELS = {
	"Monk_Player_KitModel",
	"Monk_Tome_Player_KitModel",
	"Monk_Chimes_Player_KitModel",
	"Monk_Mace_Player_KitModel",
	"Vigilante_Sword_Player_KitModel",
	"Vigilante_BoStaff_Player_KitModel",
	"Vigilante_Chakrams_Player_KitModel",
	"Vigilante_Bow_Player_KitModel",
	"Rook_Halberd_Player_KitModel",
	"Rook_Gauntlets_Player_KitModel",
	"Rook_GreatHammer_Player_KitModel",
	"Rook_HandCannon_Player_KitModel",
	"Specter_ArcaneOrb_Player_KitModel",
	"Specter_Claws_Player_KitModel",
	"Specter_Scythe_Player_KitModel",
	"Specter_ArcaneBlade_Player_KitModel",
}

-- -----------------------------------------------------------------------------
-- 1. SJSON PlayerWeapons.sjson Hook (WeaponSworn family)
-- -----------------------------------------------------------------------------
local playerWeaponsFile = rom.path.combine(rom.paths.Content(), "Game", "Weapons", "PlayerWeapons.sjson")
sjson.hook(playerWeaponsFile, function(data)
	if not data or not data.Weapons then
		return
	end

	local function make_attack_effects(prefix, disableFrames, cancelFrames, moveHoldFrames)
		return {
			{
				Name = prefix .. "Disable",
				DurationFrames = disableFrames,
				DisableMove = true,
				DisableRotate = true,
				DisableAttack = true,
				RequestTriggerLock = true,
			},
			{
				Name = prefix .. "DisableCancellable",
				DurationFrames = cancelFrames,
				DisableMove = true,
				DisableRotate = true,
				DisableAttack = true,
				RequestTriggerLock = true,
				Cancelable = true,
			},
			{
				Name = prefix .. "DisableMoveHold",
				DurationFrames = moveHoldFrames,
				DisableMove = true,
				DisableRotate = true,
				Cancelable = true,
			},
		}
	end

	local newWeapons = {
		{
			Name = "WeaponSworn",
			InheritFrom = "1_BaseDamagingWeapon",
			Control = "Attack2",
			Type = "GUN",
			Projectile = "MonkStaffCubeProjectile",
			ClipSize = 1,
			RootOwnerWhileFiring = true,
			BlockMoveInput = true,
			CancelMovement = true,
			ChargeCancelMovement = true,
			FullyAutomatic = true,
			AutoLock = true,
			AutoLockRange = 550,
			AutoLockArcDistance = 140,
			BarrelLength = 50,
			ChargeStartAnimation = "Sworn_Attack1_Start",
			FireGraphic = "Sworn_Attack1_Fire",
			ChargeCancelGraphic = "Sworn_Attack1_End",
			FireFx = "null",
			LockTrigger = false,
			LockTriggerForCharge = false,
			LockTriggerTransferFromOnSwap = false,
			AcceptTriggerLockRequests = false,
			CancelChargeOnRelease = false,
			ChargeStartAnimationUseCharge = true,
			ForceReleaseOnSwap = false,
			AllowExternalForceRelease = false,
			IgnoreTriggerLockDuringCooldown = true,
			SwapOnFire = "WeaponSworn2",
			NumProjectiles = 1,
			ChargeTime = 0.22,
			MinChargeToFire = 1.0,
			Cooldown = 0.08,
			FireOnRelease = false,
			ChargeFx = "null",
			ChargeSelfVelocity = 0,
			SelfVelocity = 0,
			CanCancelDisables = true,
			CanCancelOwnDisables = false,
			CanCancelRotateDisables = true,
			SetCompleteAngleOnFire = true,
			SetCompleteAngleOnCharge = true,
			AddOnFire = "null",
			Effects = make_attack_effects("SwornAtk1", 5, 8, 12),
		},
		{
			Name = "WeaponSworn2",
			InheritFrom = "1_BaseDamagingWeapon",
			Control = "Attack2",
			Type = "GUN",
			Projectile = "MonkStaffCubeProjectile",
			ClipSize = 1,
			RootOwnerWhileFiring = true,
			BlockMoveInput = true,
			CancelMovement = true,
			ChargeCancelMovement = true,
			FullyAutomatic = true,
			AutoLock = true,
			AutoLockRange = 550,
			AutoLockArcDistance = 140,
			BarrelLength = 50,
			ChargeStartAnimation = "Sworn_Attack2_Start",
			FireGraphic = "Sworn_Attack2_Fire",
			ChargeCancelGraphic = "Sworn_Attack2_End",
			FireFx = "null",
			ChargeFx = "null",
			ChargeSelfVelocity = 0,
			SelfVelocity = 0,
			CanCancelDisables = true,
			CanCancelOwnDisables = false,
			CanCancelRotateDisables = true,
			SetCompleteAngleOnFire = true,
			SetCompleteAngleOnCharge = true,
			ForceReleaseOnSwap = false,
			AllowExternalForceRelease = false,
			AcceptTriggerLockRequests = false,
			IgnoreTriggerLockDuringCooldown = true,
			FireOnRelease = false,
			MinChargeToFire = 1.0,
			NumProjectiles = 1,
			SwapOnFire = "WeaponSworn3",
			AddOnFire = "null",
			ControlWindow = 0.50,
			ChargeTime = 0.22,
			Cooldown = 0.08,
			LockTrigger = false,
			LockTriggerForCharge = false,
			LockTriggerTransferFromOnSwap = false,
			CancelChargeOnRelease = false,
			ChargeStartAnimationUseCharge = true,
			CancelChargeOnControlRemoved = false,
			Effects = make_attack_effects("SwornAtk2", 5, 8, 12),
		},
		{
			Name = "WeaponSworn3",
			InheritFrom = "1_BaseDamagingWeapon",
			Control = "Attack2",
			Type = "GUN",
			Projectile = "MonkStaffCubeProjectile",
			ClipSize = 1,
			RootOwnerWhileFiring = true,
			BlockMoveInput = true,
			CancelMovement = true,
			ChargeCancelMovement = true,
			FullyAutomatic = true,
			AutoLock = true,
			AutoLockRange = 550,
			AutoLockArcDistance = 140,
			BarrelLength = 50,
			ChargeStartAnimation = "Sworn_Attack3_Start",
			FireGraphic = "Sworn_Attack3_Fire",
			ChargeCancelGraphic = "Sworn_Attack3_End",
			FireFx = "null",
			ChargeFx = "null",
			ChargeSelfVelocity = 0,
			SelfVelocity = 0,
			CanCancelDisables = true,
			CanCancelOwnDisables = false,
			CanCancelRotateDisables = true,
			SetCompleteAngleOnFire = true,
			SetCompleteAngleOnCharge = true,
			ForceReleaseOnSwap = false,
			AllowExternalForceRelease = false,
			AcceptTriggerLockRequests = false,
			IgnoreTriggerLockDuringCooldown = true,
			FireOnRelease = false,
			MinChargeToFire = 1.0,
			NumProjectiles = 1,
			SwapOnFire = "WeaponSworn",
			AddOnFire = "null",
			ControlWindow = 0.55,
			ChargeTime = 0.24,
			Cooldown = 0.12,
			LockTrigger = false,
			LockTriggerForCharge = false,
			LockTriggerTransferFromOnSwap = false,
			CancelChargeOnRelease = false,
			ChargeStartAnimationUseCharge = true,
			CancelChargeOnControlRemoved = false,
			Effects = make_attack_effects("SwornAtk3", 6, 10, 15),
		},
		{
			Name = "WeaponSworn4",
			InheritFrom = "1_BaseDamagingWeapon",
			Control = "Attack2",
			Type = "GUN",
			Projectile = "MonkStaffCubeProjectile",
			ClipSize = 1,
			RootOwnerWhileFiring = true,
			BlockMoveInput = true,
			CancelMovement = true,
			ChargeCancelMovement = true,
			FullyAutomatic = true,
			AutoLock = true,
			AutoLockRange = 550,
			AutoLockArcDistance = 140,
			BarrelLength = 50,
			ChargeStartAnimation = "Sworn_Attack4_Start",
			FireGraphic = "Sworn_Attack4_Fire",
			ChargeCancelGraphic = "Sworn_Attack4_End",
			FireFx = "null",
			ChargeFx = "null",
			ChargeSelfVelocity = 0,
			SelfVelocity = 0,
			CanCancelDisables = true,
			CanCancelOwnDisables = false,
			CanCancelRotateDisables = true,
			SetCompleteAngleOnFire = true,
			SetCompleteAngleOnCharge = true,
			ForceReleaseOnSwap = false,
			AllowExternalForceRelease = false,
			AcceptTriggerLockRequests = false,
			IgnoreTriggerLockDuringCooldown = true,
			FireOnRelease = false,
			MinChargeToFire = 1.0,
			NumProjectiles = 1,
			SwapOnFire = "null",
			AddOnFire = "null",
			ControlWindow = 0.50,
			ChargeTime = 0.08,
			Cooldown = 0.04,
			LockTrigger = false,
			LockTriggerForCharge = false,
			LockTriggerTransferFromOnSwap = false,
			CancelChargeOnRelease = false,
			ChargeStartAnimationUseCharge = true,
			CancelChargeOnControlRemoved = false,
			Effects = make_attack_effects("SwornAtk4", 4, 7, 10),
		},
		{
			Name = "WeaponSwornCombo5",
			InheritFrom = "1_BaseDamagingWeapon",
			Control = "Attack2",
			Type = "GUN",
			Projectile = "MonkStaffCubeProjectile",
			ClipSize = 1,
			RootOwnerWhileFiring = true,
			BlockMoveInput = true,
			CancelMovement = true,
			ChargeCancelMovement = true,
			FullyAutomatic = true,
			AutoLock = true,
			AutoLockRange = 550,
			AutoLockArcDistance = 140,
			BarrelLength = 50,
			ChargeStartAnimation = "Sworn_Attack5_Start",
			FireGraphic = "Sworn_Attack5_Fire",
			ChargeCancelGraphic = "Sworn_Attack5_End",
			FireFx = "null",
			ChargeFx = "null",
			ChargeSelfVelocity = 0,
			SelfVelocity = 0,
			CanCancelDisables = true,
			CanCancelOwnDisables = false,
			CanCancelRotateDisables = true,
			SetCompleteAngleOnFire = true,
			SetCompleteAngleOnCharge = true,
			ForceReleaseOnSwap = false,
			AllowExternalForceRelease = false,
			AcceptTriggerLockRequests = false,
			IgnoreTriggerLockDuringCooldown = true,
			FireOnRelease = false,
			MinChargeToFire = 1.0,
			NumProjectiles = 1,
			SwapOnFire = "null",
			AddOnFire = "null",
			ControlWindow = 0.55,
			ChargeTime = 0.15,
			Cooldown = 0.14,
			LockTrigger = false,
			LockTriggerForCharge = false,
			LockTriggerTransferFromOnSwap = false,
			CancelChargeOnRelease = false,
			ChargeStartAnimationUseCharge = true,
			CancelChargeOnControlRemoved = false,
			Effects = make_attack_effects("SwornAtk3", 6, 10, 15),
		},
		{
			Name = "WeaponSworn5",
			InheritFrom = "1_BaseDamagingWeapon",
			Control = "Attack2",
			Type = "GUN",
			Projectile = "MonkStaffCubeChargedProjectile",
			ClipSize = 1,
			RootOwnerWhileFiring = true,
			BlockMoveInput = true,
			CancelMovement = true,
			ChargeCancelMovement = true,
			AutoLock = true,
			AutoLockRange = 800,
			AutoLockArcDistance = 130,
			BarrelLength = 50,
			ChargeStartAnimation = "Sworn_AttackEx_Start",
			FireGraphic = "Sworn_AttackEx_Fire",
			ChargeCancelGraphic = "Sworn_AttackEx_End",
			FireFx = "null",
			UseTargetAngle = true,
			ShowFreeAimLine = true,
			AimLineAnimation = "AuraAimLine",
			LockTriggerForCharge = false,
			CancelChargeOnRelease = false,
			NumProjectiles = 1,
			ControlWindow = 0.34,
			ChargeTime = 0.55,
			MinChargeToFire = 1.0,
			ChargeFx = "null",
			ChargeSelfVelocity = 0,
			SelfVelocity = 0,
			SelfVelocityCap = 0,
			FireOnRelease = true,
			ForceMaxChargeRelease = false,
			AllowExternalForceRelease = true,
			SetCompleteAngleOnFire = true,
			SetCompleteAngleOnCharge = true,
			CanUseKeyboardAim = true,
			ForceReleaseOnFire = true,
			PriorityFireRequest = true,
			FullyAutomatic = true,
			ForceReleaseOnSwap = false,
			LoseControlOnRelease = true,
			LoseControlIfNotCharging = false,
			AcceptTriggerLockRequests = false,
			AllowExternalForceReleaseIfAnyCharged = true,
			RemoveControlOnCharge = "WeaponSwornSpecial",
			AddControlOnFire = "WeaponSwornSpecial",
			AddControlOnChargeCancel = "WeaponSwornSpecial",
			Effects = make_attack_effects("SwornAtk5", 10, 22, 30),
		},
		{
			Name = "WeaponSwornDash",
			InheritFrom = "WeaponSworn",
			Projectile = "MonkStaffCubeProjectile",
			ChargeStartAnimation = "Sworn_AttackDash_Start",
			FireGraphic = "Sworn_AttackDash_Fire",
			ChargeCancelGraphic = "Sworn_AttackDash_End",
			Enabled = true,
			SwapOnFire = "WeaponSworn",
			AddOnFire = "null",
			ControlWindow = 0.45,
			FullyAutomatic = false,
			ForceReleaseOnSwap = false,
			ChargeTime = 0.14,
			Cooldown = 0.06,
			CanCancelDisables = true,
			CanCancelOwnDisables = false,
			LockTrigger = false,
			LockTriggerForCharge = false,
			LockTriggerTransferFromOnSwap = false,
			AcceptTriggerLockRequests = false,
			CancelChargeOnRelease = false,
			CancelChargeOnControlRemoved = false,
			AllowExternalForceRelease = false,
			IgnoreTriggerLockDuringCooldown = true,
			DefaultControl = false,
			Effects = make_attack_effects("SwornDash", 4, 8, 12),
		},
		{
			Name = "WeaponSwornSpecial",
			InheritFrom = "1_BaseDamagingWeapon",
			Control = "Attack3",
			Type = "GUN",
			Projectile = "MonkStaffSpecialNova",
			UseTargetAngle = true,
			ChargeSoundFadeTime = 0.20,
			RootOwnerWhileFiring = true,
			BlockMoveInput = true,
			CancelMovement = true,
			ChargeCancelMovement = true,
			FullyAutomatic = false,
			AutoLock = false,
			AutoLockRange = 800,
			AutoLockArcDistance = 100,
			ShowFreeAimLine = false,
			AimLineAnimation = "AuraAimLine",
			FireFx = "null",
			ChargeStartAnimation = "Sworn_Special_Start",
			FireGraphic = "Sworn_Special_Fire",
			ChargeCancelGraphic = "Sworn_Special_End",
			FireEndGraphic = "null",
			LockTrigger = false,
			LockTriggerForCharge = false,
			LockTriggerForMinCharge = false,
			AllowExternalForceRelease = true,
			AllowExternalForceReleaseIfAnyCharged = true,
			FireOnRelease = true,
			CancelChargeOnRelease = false,
			ChargeStartAnimationUseCharge = true,
			ChargeStartFx = "null",
			ChargeFinishFx = "null",
			SelfVelocity = 0,
			ConsumeClipOnRelease = true,
			ClipSize = 1,
			ClipRegenInterval = 0.15,
			ChargeTime = 0.25,
			MinChargeToFire = 1.0,
			OnlyChargeOnce = false,
			Cooldown = 0.55,
			ProjectileSpacing = 0,
			CanCancelDisables = true,
			CanCancelOwnDisables = false,
			IgnoreTriggerLockDuringCooldown = true,
			SetCompleteAngleOnFire = true,
			SetCompleteAngleOnCharge = true,
			CanUseKeyboardAim = true,
			ProjectileAngleOffset = 0,
			ProjectileAngleStartOffset = 0,
			BarrelLength = 0,
			ForceReleaseOnSwap = false,
			LockTriggerTransferFromOnSwap = false,
			AcceptTriggerLockRequests = false,
			Effects = make_attack_effects("SwornSpc", 8, 16, 22),
		},
		{
			Name = "WeaponSwornSpecial2",
			InheritFrom = "WeaponSwornSpecial",
			Projectile = "MonkStaffSpecialNovaStage1",
			ChargeStartAnimation = "Sworn_Special2_Start",
			FireGraphic = "Sworn_Special2_Fire",
			ChargeCancelGraphic = "Sworn_Special2_End",
			SwapOnFire = "null",
			ControlWindow = 0.55,
			ChargeTime = 0.12,
			Cooldown = 0.20,
		},
		{
			Name = "WeaponSwornBlinkSpecial",
			InheritFrom = "1_BasePlayerSlowWeapon",
			Type = "BLINK",
			Control = "Attack3",
			DefaultControl = false,
			ChargeStartAnimation = "Sworn_Special_Start",
			FireGraphic = "Sworn_Special_Fire",
			ChargeCancelGraphic = "Sworn_Special_End",
			UnblockedBlinkFx = "DashStreakLob",
			Projectile = "RookHalberdLunge",
			BarrelLength = 100,
			WeaponRange = 460,
			BlinkMaxRange = 460,
			BlinkSpeed = 1850,
			OtherBlinksCancelFireRequests = true,
			ClipSize = 1,
			ClipRegenInterval = 0.55,
			FullClipRegen = true,
			Cooldown = 0.15,
			ChargeStartFx = "null",
			MinChargeToFire = 0.0,
			ChargeTime = 0.85,
			MinChargeForAimLine = 0.08,
			LockTriggerForCharge = false,
			ChargeRangeMultiplier = 1.85,
			ChargeSpeedMultiplier = 1.35,
			CancelMovement = false,
			AutoLock = false,
			FireOnRelease = true,
			FullyAutomatic = true,
			UseTargetAngle = true,
			BlockMoveInput = true,
			BlinkDetonateOnInterval = 220,
			IgnoreForceCooldown = true,
			ForceReleaseAllOnFire = true,
			CanCancelDisables = true,
			CanCancelOwnDisables = false,
			BlinkDetonateAtEndpoint = false,
			BlinkDetonateAtOrigin = true,
			CheckMovementReactionDistance = 100,
			SilentImpact = true,
			AcceptTriggerLockRequests = true,
			ShowFreeAimLine = true,
			AimLineAnimation = "AuraAimLine",
			CancelAttachedProjectiles = true,
			SetTargetAngleOnRequest = false,
			SetCompleteAngleOnFire = true,
			SetCompleteAngleOnCharge = true,
			ProjectileAngleStartOffset = 0,
			RemoveControlOnCharge = "WeaponSworn",
			AddControlOnFire = "WeaponSworn",
			AddControlOnChargeCancel = "WeaponSworn",
			Effects = make_attack_effects("SwornSpc", 6, 12, 18),
		},
		{
			Name = "WeaponSwornBow",
			InheritFrom = "1_BaseDamagingWeapon",
			Control = "Attack2",
			DefaultControl = false,
			Type = "GUN",
			Projectile = "VigilanteBowArrow",
			ClipSize = 1,
			RootOwnerWhileFiring = true,
			BlockMoveInput = true,
			CancelMovement = true,
			ChargeCancelMovement = true,
			FullyAutomatic = true,
			ForceReleaseOnFire = true,
			AutoLock = true,
			AutoLockRange = 1100,
			AutoLockArcDistance = 110,
			BarrelLength = 50,
			ChargeStartAnimation = "Sworn_Attack1_Start",
			FireGraphic = "Sworn_Attack1_Fire",
			ChargeCancelGraphic = "Sworn_Attack1_End",
			FireFx = "null",
			ChargeFx = "null",
			LockTrigger = false,
			LockTriggerForCharge = false,
			CancelChargeOnRelease = false,
			ChargeStartAnimationUseCharge = true,
			ForceReleaseOnSwap = false,
			SwapOnFire = "null",
			NumProjectiles = 1,
			ChargeTime = 0.60,
			MinChargeToFire = 0.20,
			Cooldown = 0.12,
			FireOnRelease = true,
			ChargeDamageMultiplier = 5.0,
			ChargeRangeMultiplier = 3.0,
			ChargeSpeedMultiplier = 1.45,
			ChargeSelfVelocity = 0,
			SelfVelocity = 0,
			CanCancelDisables = true,
			CanCancelRotateDisables = true,
			AcceptTriggerLockRequests = false,
			SetCompleteAngleOnFire = true,
			SetCompleteAngleOnCharge = false,
			ShowFreeAimLine = true,
			AimLineAnimation = "AuraAimLine",
			Effects = make_attack_effects("SwornAtk1", 5, 10, 14),
		},
		{
			Name = "WeaponSwornTome",
			InheritFrom = "1_BaseDamagingWeapon",
			Control = "Attack2",
			DefaultControl = false,
			Type = "GUN",
			Projectile = "MonkTomeBolt",
			ClipSize = 1,
			RootOwnerWhileFiring = true,
			BlockMoveInput = true,
			CancelMovement = true,
			ChargeCancelMovement = true,
			FullyAutomatic = true,
			ForceReleaseOnFire = true,
			AutoLock = false,
			UseTargetAngle = true,
			BarrelLength = 40,
			ChargeStartAnimation = "Sworn_Attack1_Start",
			FireGraphic = "Sworn_Attack1_Fire",
			ChargeCancelGraphic = "Sworn_Attack1_End",
			FireFx = "null",
			ChargeFx = "null",
			LockTrigger = false,
			LockTriggerForCharge = false,
			LockTriggerTransferFromOnSwap = false,
			CancelChargeOnRelease = false,
			ChargeStartAnimationUseCharge = true,
			ForceReleaseOnSwap = false,
			SwapOnFire = "null",
			AddOnFire = "null",
			NumProjectiles = 3,
			ProjectileOffsetStart = "CENTER",
			ProjectileAngleOffset = 45,
			ProjectileInterval = 0.08,
			ChargeTime = 0.08,
			MinChargeToFire = 0.0,
			Cooldown = 0.34,
			FireOnRelease = true,
			ChargeSelfVelocity = 0,
			SelfVelocity = 0,
			CanCancelDisables = true,
			CanCancelOwnDisables = false,
			CanCancelRotateDisables = true,
			AcceptTriggerLockRequests = false,
			IgnoreTriggerLockDuringCooldown = true,
			AllowExternalForceRelease = true,
			AllowExternalForceReleaseIfAnyCharged = true,
			SetCompleteAngleOnFire = true,
			SetCompleteAngleOnCharge = true,
			ShowFreeAimLine = true,
			AimLineAnimation = "AuraAimLine",
			AimLineCountOverride = 3,
			AimLineAngleOffsetOverride = 45,
			Effects = make_attack_effects("SwornAtk1", 5, 10, 14),
		},
		{
			Name = "WeaponSwornAnywhereSpecial",
			InheritFrom = "1_BaseDamagingWeapon",
			Control = "Attack3",
			DefaultControl = false,
			Type = "GUN",
			Projectile = "MonkTomeChargedBlast",
			ClipSize = 1,
			ClipRegenInterval = 0.15,
			ConsumeClipOnRelease = true,
			RootOwnerWhileFiring = true,
			BlockMoveInput = true,
			CancelMovement = true,
			ChargeCancelMovement = true,
			FullyAutomatic = false,
			AutoLock = false,
			WeaponRange = 650,
			BarrelLength = 32,
			ShowFreeAimLine = true,
			TargetReticleAnimation = "MonkTomeVolleyReticle",
			ManualAiming = true,
			ManualAimingInitialOffset = 420,
			ChargeRangeMultiplier = 1.0,
			ChargeSpeedMultiplier = 1.0,
			ChargeStartAnimation = "Sworn_Special_Start",
			FireGraphic = "Sworn_Special_Fire",
			ChargeCancelGraphic = "Sworn_Special_End",
			FireEndGraphic = "null",
			FireFx = "null",
			ChargeStartFx = "null",
			ChargeFinishFx = "null",
			LockTrigger = false,
			LockTriggerForCharge = false,
			CancelChargeOnRelease = false,
			AcceptTriggerLockRequests = false,
			AllowExternalForceRelease = true,
			AllowExternalForceReleaseIfAnyCharged = true,
			FireOnRelease = true,
			MinChargeToFire = 0.0,
			ChargeTime = 0.25,
			Cooldown = 0.90,
			SwapOnFire = "null",
			ProjectileSpacing = 0,
			SelfVelocity = 0,
			CanCancelDisables = true,
			CanCancelOwnDisables = false,
			IgnoreTriggerLockDuringCooldown = true,
			SetCompleteAngleOnFire = true,
			SetCompleteAngleOnCharge = true,
			IgnoreUnitChargeMultiplier = true,
			Effects = make_attack_effects("SwornSpc", 8, 16, 22),
		},
		{
			Name = "WeaponSwornSpellAim",
			InheritFrom = "1_BaseDamagingWeapon",
			Control = "Attack1",
			DefaultControl = false,
			Type = "GUN",
			Projectile = "SwornSpellDummyCast",
			RootOwnerWhileFiring = true,
			BlockMoveInput = true,
			CancelMovement = true,
			ChargeCancelMovement = true,
			FullyAutomatic = false,
			AutoLock = false,
			WeaponRange = 750,
			BarrelLength = 32,
			ShowFreeAimLine = true,
			TargetReticleAnimation = "SwornSpellAimReticle_StormCall",
			ManualAiming = true,
			ManualAimingInitialOffset = 320,
			ChargeRangeMultiplier = 1.0,
			ChargeSpeedMultiplier = 1.0,
			ChargeStartAnimation = "Melinoe_Cast_Start",
			FireGraphic = "Melinoe_Cast_Fire_Quick",
			ChargeCancelGraphic = "Melinoe_Cast_End",
			FireEndGraphic = "null",
			FireFx = "null",
			ChargeStartFx = "null",
			ChargeFinishFx = "null",
			LockTriggerForCharge = false,
			AcceptTriggerLockRequests = false,
			AllowExternalForceRelease = true,
			FireOnRelease = true,
			MinChargeToFire = 0.0,
			ChargeTime = 0.22,
			Cooldown = 0.35,
			SwapOnFire = "null",
			ProjectileSpacing = 0,
			SelfVelocity = 0,
			CanCancelDisables = true,
			CanCancelOwnDisables = false,
			IgnoreTriggerLockDuringCooldown = true,
			PriorityFireRequest = true,
			SetCompleteAngleOnFire = true,
			SetCompleteAngleOnCharge = true,
			IgnoreUnitChargeMultiplier = true,
			Effects = make_attack_effects("SwornSpc", 6, 12, 18),
		},
		{
			Name = "WeaponSwornSpellInstant",
			InheritFrom = "1_BaseDamagingWeapon",
			Control = "Attack1",
			DefaultControl = false,
			Type = "GUN",
			Projectile = "SwornSpellDummyCast",
			RootOwnerWhileFiring = false,
			BlockMoveInput = false,
			CancelMovement = false,
			ChargeCancelMovement = false,
			FullyAutomatic = false,
			AutoLock = false,
			WeaponRange = 900,
			BarrelLength = 0,
			ShowFreeAimLine = false,
			ManualAiming = false,
			ChargeStartAnimation = "Melinoe_Cast_Start",
			FireGraphic = "Melinoe_Cast_Fire_Quick",
			ChargeCancelGraphic = "Melinoe_Cast_End",
			FireEndGraphic = "null",
			FireFx = "null",
			ChargeStartFx = "null",
			ChargeFinishFx = "null",
			LockTriggerForCharge = false,
			AcceptTriggerLockRequests = false,
			AllowExternalForceRelease = true,
			FireOnRelease = false,
			MinChargeToFire = 1.0,
			ChargeTime = 0.14,
			Cooldown = 0.45,
			SwapOnFire = "null",
			ProjectileSpacing = 0,
			SelfVelocity = 0,
			CanCancelDisables = true,
			CanCancelOwnDisables = false,
			IgnoreTriggerLockDuringCooldown = true,
			PriorityFireRequest = true,
			SetCompleteAngleOnFire = true,
			SetCompleteAngleOnCharge = true,
			IgnoreUnitChargeMultiplier = true,
		},
	}

	for _, w in ipairs(newWeapons) do
		table.insert(data.Weapons, w)
	end
end)

-- -----------------------------------------------------------------------------
-- 2. SJSON Weapon_Animation.sjson Hook (Floating kit + aspect models)
-- -----------------------------------------------------------------------------
local weaponAnimFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "Model", "Weapon_Animation.sjson")
sjson.hook(weaponAnimFile, function(data)
	if not data or not data.Animations then
		return
	end
	local extras = {}
	for _, kitName in ipairs(SWORN_EXTRA_KIT_MODELS) do
		table.insert(extras, { Name = kitName })
	end
	table.insert(data.Animations, {
		Name = "WeaponSwornFloatingIdle",
		InheritFrom = "BaseWeaponKit",
		GrannyModel = "Monk_MagicStaff_Kit_Mesh",
		OffsetZ = 145,
		ExtraGrannyAnimations = extras,
	})
	table.insert(data.Animations, {
		Name = "WeaponSwornFloatingIdleVertical",
		InheritFrom = "WeaponSwornFloatingIdle",
		GrannyRotationX = -26.5,
	})
	table.insert(data.Animations, {
		Name = "WeaponSwornFloatingIdleOff",
		InheritFrom = "WeaponSwornFloatingIdle",
		Red = 0,
		Green = 0,
		Blue = 0,
	})
	table.insert(data.Animations, {
		Name = "WeaponSwornIdle",
		InheritFrom = "WeaponSwornFloatingIdle",
		Loop = false,
		RandomRotationSpeedMin = 0,
		RandomRotationSpeedMax = 0,
		ZWobbleSpeed = 0,
		ZWobbleDistance = 0,
		Scale = 1.1,
		OffsetZ = -25,
		OffsetX = -20,
		GrannyRotationZ = 45,
	})
end)

-- Also attach fallback Sworn_* animations into Hero_Melinoe_Staff_Animation.sjson so
-- if any Sworn_* animation is played before swaps apply, the engine never errors.
local melStaffAnimFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "Model", "Hero_Melinoe_Staff_Animation.sjson")
sjson.hook(melStaffAnimFile, function(data)
	if not data or not data.Animations then
		return
	end
	local seen = {}
	for _, a in ipairs(data.Animations) do
		if a.Name then
			seen[a.Name] = true
		end
	end
	for animName, inheritName in pairs(SWORN_ANIM_FALLBACKS) do
		if not seen[animName] then
			table.insert(data.Animations, {
				Name = animName,
				InheritFrom = "Melinoe_Staff_Idle",
			})
		end
	end
end)

-- -----------------------------------------------------------------------------
-- 3. Lua WeaponData, WeaponSets, WeaponSetLookups, TraitData & Screens
-- -----------------------------------------------------------------------------
if game.WeaponData then
	game.OverwriteTableKeys(game.WeaponData, {
		WeaponSworn = {
			InheritFrom = { "BaseUnlockableWeapon" },
			GrannyModel = "Monk_MagicStaff_Kit_Mesh",
			EquippedKitAnimation = "WeaponSwornFloatingIdleOff",
			UnequippedKitAnimation = "WeaponSwornFloatingIdle",
			UpgradeScreenKitAnimation = "WeaponSwornFloatingIdleVertical",
			BountyScreenKitAnimation = "WeaponSwornIdle",
			FirstTimeEquipAnimation = "Melinoe_Staff_Equip",
			FirstTimeEquipSound = "/SFX/Enemy Sounds/Minotaur/HugeAxeSwing",
			UseText = "UseWeaponKit",
			UpgradeChoiceText = "UpgradeChoiceMenu_Melee",
			NoBountyAvailableText = "ShrineScreen_NoBountyAvailable_Staff",
			DummyTraitName = "DummyWeaponSworn",
			SprintDisableEffectName = "Special1DisableMoveHold",
			CompleteObjectivesOnFire = {},
			SwapAnimations = {
				["MelinoeIdle"] = "Monk_Player_Idle",
				["MelinoeActionIdle"] = "Monk_Player_Idle",
				["MelinoeDashStart"] = "Monk_Player_Idle",
				["MelinoeDash"] = "Monk_Player_Idle",
				["MelinoeSprint"] = "Monk_Player_Run",
				["MelinoeStart"] = "Monk_Player_Run",
				["MelinoeRun"] = "Monk_Player_Run",
				["MelinoeStop"] = "Monk_Player_Idle",
				["MelinoeGetHit"] = "Monk_Player_Idle",
				["Melinoe_GetHit_LastStand"] = "Monk_Player_Idle",
				["Melinoe_Cast_Start"] = "Monk_Player_SpecialCharge",
				["Melinoe_Cast_StartLoop"] = "Monk_Player_SpecialCharge",
				["Melinoe_Cast_Fire"] = "Monk_Player_SpecialSlam",
				["Melinoe_Cast_Fire_Quick"] = "Monk_Player_SpecialSlam",
				["Melinoe_Cast_End"] = "Monk_Player_Idle",
				["Melinoe_CrossCast_Start"] = "Monk_Player_SpecialSlam",
				["Melinoe_ForwardCast_Unequip"] = "Monk_Player_Idle",
				["MelinoeEquip"] = "Monk_Player_Interact",
				["MelinoeInteract"] = "Monk_Player_Interact",
				["MelinoeBoonPreInteract"] = "Monk_Player_Interact",
			},
			UnequipAnimation = "Monk_Player_Idle",
			WeaponInteractAnimation = "Monk_Player_Interact",
			ExpireDashWeaponOnDash = true,
			DashWeapon = "WeaponSwornDash",
			DashSwaps = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSwornCombo5" },
			SecondaryWeapon = "WeaponSwornSpecial",
			DefaultKnockbackForce = 720,
			DefaultKnockbackScale = 0.9,
			SkipAttackNotReadySounds = true,
			CauseImpactReaction = true,
			ManaChanges = { Disabled = {}, Enabled = {} },
			HitSimSlowCooldown = 0.25,
			HitSimSlowParameters = {
				{ ScreenPreWait = 0.02, Fraction = 0.08, LerpTime = 0 },
				{ ScreenPreWait = 0.01, Fraction = 1.00, LerpTime = 0.02 },
			},
			HitRumbleParameters = {
				{ ScreenPreWait = 0.02, RightFraction = 0.17, Duration = 0.18 },
			},
			FireScreenshake = {},
			HitScreenshake = { Distance = 4, Speed = 250, FalloffSpeed = 0, Duration = 0.08, Angle = 0 },
			EquipVoiceLines = {
				[1] = { GlobalVoiceLines = "MiscWeaponEquipVoiceLines" },
				[2] = { GlobalVoiceLines = "SkellyWeaponEquipReactionVoiceLines" },
			},
			Sounds = {
				FireSounds = {
					{ Name = (game.SwornAudio and game.SwornAudio.Monk_Exertion_Light) or "/SFX/Player Sounds/MelStaffSwipeWhoosh" },
					{ Name = (game.SwornAudio and game.SwornAudio.MagicStaff_Throw) or "/SFX/Player Sounds/MelStaffSwipeWhoosh" },
				},
				ImpactSounds = make_sworn_surface_impacts((game.SwornAudio and game.SwornAudio.Impact_Bludgeoning_Small) or "/SFX/StaffImpact"),
			},
		},
		WeaponSworn2 = {
			InheritFrom = { "WeaponSworn" },
			StartingWeapon = false,
			SkipAttackNotReadySounds = true,
			OnChargeFunctionNames = { "BlockDashDisable" },
			CauseImpactReaction = true,
			DefaultKnockbackForce = 720,
			DefaultKnockbackScale = 0.9,
		},
		WeaponSworn3 = {
			InheritFrom = { "WeaponSworn" },
			StartingWeapon = false,
			SkipAttackNotReadySounds = true,
			OnChargeFunctionNames = { "BlockDashDisable" },
			CauseImpactReaction = true,
			DefaultKnockbackForce = 860,
			DefaultKnockbackScale = 1.0,
		},
		WeaponSworn4 = {
			InheritFrom = { "WeaponSworn" },
			StartingWeapon = false,
			SkipAttackNotReadySounds = true,
			OnChargeFunctionNames = { "BlockDashDisable" },
			CauseImpactReaction = true,
			DefaultKnockbackForce = 720,
			DefaultKnockbackScale = 0.9,
		},
		WeaponSwornCombo5 = {
			InheritFrom = { "WeaponSworn" },
			StartingWeapon = false,
			SkipAttackNotReadySounds = true,
			OnChargeFunctionNames = { "BlockDashDisable" },
			CauseImpactReaction = true,
			DefaultKnockbackForce = 860,
			DefaultKnockbackScale = 1.0,
		},
		WeaponSworn5 = {
			InheritFrom = { "WeaponSworn" },
			StartingWeapon = false,
			ManaCost = 20,
			OutOfManaFunctionName = "WeaponCooldownOutOfMana",
			SkipAttackNotReadySounds = true,
			ShowManaIndicator = true,
			HideChargeDuration = 0.25,
		},
		WeaponSwornDash = {
			StartingWeapon = false,
			SkipAttackNotReadySounds = true,
			CauseImpactReaction = true,
			DefaultKnockbackForce = 720,
			DefaultKnockbackScale = 0.9,
			ManaChanges = { Disabled = {}, Enabled = {} },
			HitSimSlowParameters = {
				{ ScreenPreWait = 0.03, Fraction = 0.1, LerpTime = 0.0 },
				{ ScreenPreWait = 0.02, Fraction = 1.0, LerpTime = 0.05 },
			},
			HitRumbleParameters = {
				{ ScreenPreWait = 0.02, LeftFraction = 0.125, Duration = 0.15 },
			},
		},
		WeaponSwornSpecial = {
			StartingWeapon = false,
			ShowManaIndicator = false,
			SkipManaIndicatorIfZeroManaCost = true,
			HideChargeDuration = 0.25,
			OnChargeFunctionNames = { "DoWeaponCharge" },
			ChargeWeaponData = {
				EmptyChargeFunctionName = "EmptyStaffCharge",
				OnStageReachedFunctionName = "StaffChargeStage",
			},
			CauseImpactReaction = true,
			DefaultKnockbackForce = 760,
			DefaultKnockbackScale = 0.9,
			SkipAttackNotReadySounds = true,
			ManaChanges = { Disabled = {}, Enabled = {} },
			HitSimSlowCooldown = 0.25,
			HitSimSlowParameters = {
				{ ScreenPreWait = 0.02, Fraction = 0.08, LerpTime = 0 },
				{ ScreenPreWait = 0.01, Fraction = 1.00, LerpTime = 0.02 },
			},
			HitRumbleParameters = {
				{ ScreenPreWait = 0.02, RightFraction = 0.17, Duration = 0.18 },
			},
			HitScreenshake = { Distance = 4, Speed = 250, FalloffSpeed = 0, Duration = 0.08, Angle = 0 },
		},
		WeaponSwornSpecial2 = {
			InheritFrom = { "WeaponSwornSpecial" },
			StartingWeapon = false,
			ShowManaIndicator = false,
		},
		WeaponSwornBlinkSpecial = {
			InheritFrom = { "WeaponSwornSpecial" },
			StartingWeapon = false,
			IsModifiedByTraits = true,
			ShowManaIndicator = true,
			HideChargeDuration = 0.25,
			OnChargeFunctionNames = { "DoWeaponCharge" },
			ChargeWeaponData = {
				EmptyChargeFunctionName = "EmptyStaffCharge",
				OnStageReachedFunctionName = "StaffChargeStage",
			},
			CauseImpactReaction = true,
			DefaultKnockbackForce = 680,
			DefaultKnockbackScale = 0.85,
			SkipAttackNotReadySounds = true,
		},
		WeaponSwornBow = {
			InheritFrom = { "WeaponSworn" },
			StartingWeapon = false,
			ShowManaIndicator = false,
			SkipManaIndicatorIfZeroManaCost = true,
			OnChargeFunctionNames = { "DoWeaponCharge" },
			ChargeWeaponData = {
				OnChargeStartFunctionName = "SwornStartDeferredCharge",
				OnStageReachedFunctionName = "SwornDeferredChargeStage",
				EmptyChargeFunctionName = "SwornEmptyDeferredCharge",
			},
			CauseImpactReaction = true,
			DefaultKnockbackForce = 560,
			DefaultKnockbackScale = 0.75,
			SkipAttackNotReadySounds = true,
		},
		WeaponSwornTome = {
			InheritFrom = { "WeaponSworn" },
			StartingWeapon = false,
			DashSwaps = { "WeaponSwornTome", "WeaponSworn" },
			ManaCost = 0,
			ShowManaIndicator = false,
			SkipManaIndicatorIfZeroManaCost = true,
			IgnoreManaCostIncreasesIfFree = true,
			OnChargeFunctionNames = { "DoWeaponCharge" },
			ChargeWeaponData = {
				OnChargeStartFunctionName = "SwornStartDeferredCharge",
				OnStageReachedFunctionName = "SwornDeferredChargeStage",
				EmptyChargeFunctionName = "SwornEmptyDeferredCharge",
			},
			CauseImpactReaction = true,
			DefaultKnockbackForce = 580,
			DefaultKnockbackScale = 0.8,
			SkipAttackNotReadySounds = true,
		},
		WeaponSwornAnywhereSpecial = {
			InheritFrom = { "WeaponSwornSpecial" },
			StartingWeapon = false,
			IsModifiedByTraits = true,
			ManaCost = 0,
			ShowManaIndicator = false,
			SkipManaIndicatorIfZeroManaCost = true,
			IgnoreManaCostIncreasesIfFree = true,
			OnChargeFunctionNames = { "SwornOnTomeSpecialAimHold" },
			OnFiredFunctionNames = { "SwornOnAnywhereSpecialFired" },
			ChargeWeaponData = {},
			ChargeWeaponStages = {},
			CauseImpactReaction = true,
			DefaultKnockbackForce = 760,
			DefaultKnockbackScale = 0.9,
			SkipAttackNotReadySounds = true,
		},
		WeaponSwornSpellAim = {
			StartingWeapon = false,
			IsModifiedByTraits = true,
			ShowManaIndicator = false,
			SkipManaIndicatorIfZeroManaCost = true,
			IgnoreManaCostIncreasesIfFree = true,
			SkipManaDisableCheck = true,
			OnChargeFunctionNames = { "SwornOnMonkSpellAimStart" },
			OnFiredFunctionNames = { "SwornOnMonkSpellFired" },
			ChargeWeaponData = {},
			ChargeWeaponStages = {},
			CauseImpactReaction = true,
			DefaultKnockbackForce = 320,
			DefaultKnockbackScale = 0.7,
			SkipAttackNotReadySounds = true,
			Sounds = {},
		},
		WeaponSwornSpellInstant = {
			StartingWeapon = false,
			IsModifiedByTraits = true,
			ShowManaIndicator = false,
			SkipManaIndicatorIfZeroManaCost = true,
			IgnoreManaCostIncreasesIfFree = true,
			SkipManaDisableCheck = true,
			OnFiredFunctionNames = { "SwornOnMonkSpellFired" },
			ChargeWeaponData = {},
			ChargeWeaponStages = {},
			CauseImpactReaction = true,
			DefaultKnockbackForce = 240,
			DefaultKnockbackScale = 0.6,
			SkipAttackNotReadySounds = true,
			Sounds = {},
		},
	})

	-- Ensure Tome Attack, Tome Special, and Monk Spell projectiles are never treated as Omega (Ex) projectiles
	if game.ProjectileData then
		for _, pn in ipairs({
			"MonkTomeBolt",
			"MonkTomeChargedBlast",
			"MonkTomeOmegaVolleyBlast",
			"SwornSpellDummyCast",
			"SwornStormCallStrike",
			"SwornCrystalTurretShard",
			"SwornCrystalTurretShardPiercing",
			"SwornBlackHolePullHit",
			"SwornBlackHoleExplosion",
			"SwornArcaneShieldShatter",
			"SwornArcaneShieldMidnightPulse",
		}) do
			game.ProjectileData[pn] = game.ProjectileData[pn] or {}
			game.ProjectileData[pn].IsNotExProjectile = true
		end
	end

	if game.EffectData then
		game.OverwriteTableKeys(game.EffectData, {
			SwornSpcDisable = {
				EffectData = {
					Duration = 16 / 60,
					DisableMove = true,
					DisableRotate = true,
					DisableAttack = true,
					RequestTriggerLock = true,
				},
			},
			SwornSpcDisableCancellable = {
				EffectData = {
					Duration = 23 / 60,
					DisableMove = true,
					DisableRotate = true,
					DisableAttack = true,
					RequestTriggerLock = true,
					Cancelable = true,
				},
			},
			SwornSpcDisableMoveHold = {
				EffectData = {
					Duration = 0.35,
					DisableRotate = true,
					DisableMove = true,
					Cancelable = true,
				},
			},
		})
	end

	-- Unified Tome 3/4/5-projectile fan spread & aim line sync (constant total span across 3/4/5 projectiles,
	-- supporting both Normal convergence 90°->0° and Reading Backwards widening 10°->90° across all 8 charge stages)
	local TOME_NORMAL_TOTAL_SPANS = { [0] = 90, 80, 70, 60, 50, 40, 30, 20, 0 }
	local TOME_REVERSE_TOTAL_SPANS = { [0] = 10, 20, 30, 40, 50, 60, 70, 80, 90 }
	function game.SwornSyncTomeSpread(heroId, stageIndex)
		local hero = game.CurrentRun and game.CurrentRun.Hero
		heroId = heroId or (hero and hero.ObjectId)
		if not heroId or not game.IdExists or not game.IdExists({ Id = heroId }) or not game.SetWeaponProperty then
			return
		end
		if not (game.HeroHasTrait and game.HeroHasTrait("StaffMonkTomeAspect")) then
			return
		end
		local extra = 0
		if game.HeroHasTrait("SwornHammer_Tome_ExtendedVolume") then
			extra = extra + 1
		end
		if game.HeroHasTrait("SwornHammer_Tome_LengthyText") then
			extra = extra + 1
		end
		local count = 3 + extra
		local gaps = math.max(1, count - 1)
		local idx = stageIndex or 0
		local isReverse = game.HeroHasTrait("SwornHammer_Tome_ReadingBackwards") == true
		local spans = isReverse and TOME_REVERSE_TOTAL_SPANS or TOME_NORMAL_TOTAL_SPANS
		local totalSpanDeg = spans[idx]
		if totalSpanDeg == nil then
			totalSpanDeg = spans[0]
		end
		local intervalRad = math.rad(totalSpanDeg / gaps)
		for _, wn in ipairs({ "WeaponSwornTome", "WeaponSwornDash" }) do
			game.SetWeaponProperty({ WeaponName = wn, DestinationId = heroId, Property = "NumProjectiles", Value = count })
			game.SetWeaponProperty({ WeaponName = wn, DestinationId = heroId, Property = "ProjectileOffsetStart", Value = "CENTER" })
			game.SetWeaponProperty({ WeaponName = wn, DestinationId = heroId, Property = "ProjectileAngleOffset", Value = intervalRad })
			game.SetWeaponProperty({ WeaponName = wn, DestinationId = heroId, Property = "AimLineCountOverride", Value = count })
			game.SetWeaponProperty({ WeaponName = wn, DestinationId = heroId, Property = "AimLineAngleOffsetOverride", Value = intervalRad })
		end
	end

	local deferTokensByWeapon = {}
	local pendingRevertByWeapon = {}
	function game.SwornDeferredChargeStage(weaponName, stageData)
		if weaponName == "WeaponSwornTome" and stageData then
			local hero = game.CurrentRun and game.CurrentRun.Hero
			if hero and hero.ObjectId and stageData.TomeStageIndex then
				game.SwornSyncTomeSpread(hero.ObjectId, stageData.TomeStageIndex)
			end
		end
	end
	function game.SwornStartDeferredCharge(weaponData, chargeStages)
		local wname = weaponData and weaponData.Name
		if wname and pendingRevertByWeapon[wname] and game.CurrentRun and game.CurrentRun.Hero then
			deferTokensByWeapon[wname] = (deferTokensByWeapon[wname] or 0) + 1
			pendingRevertByWeapon[wname] = false
			game.RevertWeaponChanges(game.CurrentRun.Hero, weaponData)
		end
		if wname == "WeaponSwornTome" and game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId then
			local curStage = (game.MapState and game.MapState.WeaponCharge and game.MapState.WeaponCharge[wname]) or 0
			if curStage == 0 then
				game.SwornSyncTomeSpread(game.CurrentRun.Hero.ObjectId, 0)
			end
		end
	end
	function game.SwornEmptyDeferredCharge(weaponName, stageReached, stageData)
		if weaponName == "WeaponSwornAnywhereSpecial" and game.CurrentRun and game.CurrentRun.SwornHammerState then
			game.CurrentRun.SwornHammerState.anticipationToken = (game.CurrentRun.SwornHammerState.anticipationToken or 0) + 1
			game.CurrentRun.SwornHammerState.anticipationRunning = false
		end
		if stageReached and stageReached >= 1 and stageData and stageData.DeferRevert and game.thread and game.wait then
			local nextToken = (deferTokensByWeapon[weaponName] or 0) + 1
			deferTokensByWeapon[weaponName] = nextToken
			pendingRevertByWeapon[weaponName] = true
			local waitDuration = stageData.DeferRevertDuration or 0.30
			game.thread(function()
				game.wait(waitDuration)
				if deferTokensByWeapon[weaponName] ~= nextToken or not pendingRevertByWeapon[weaponName] then
					return
				end
				pendingRevertByWeapon[weaponName] = false
				if game.CurrentRun and game.CurrentRun.Hero then
					local wd = game.GetWeaponData(game.CurrentRun.Hero, weaponName)
					if wd then
						game.RevertWeaponChanges(game.CurrentRun.Hero, wd)
					end
					if weaponName == "WeaponSwornTome" and game.CurrentRun.Hero.ObjectId then
						game.SwornSyncTomeSpread(game.CurrentRun.Hero.ObjectId, 0)
					end
				end
			end)
		elseif weaponName == "WeaponSwornTome" and game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId then
			game.SwornSyncTomeSpread(game.CurrentRun.Hero.ObjectId, 0)
		end
	end
	game.SwornTomeChargeStage = game.SwornDeferredChargeStage
	game.SwornStartTomeCharge = game.SwornStartDeferredCharge
	game.SwornEmptyTomeCharge = game.SwornEmptyDeferredCharge

	-- Monk Magic Staff Special exact-size circular aim reticle (T_Ring_62 measured bright radius = 233.0 px at Scale 1.0)
	local STAFF_AIM_BASE_RADIUS = 233.0
	local STAFF_AIM_ANIMS = { "MonkStaffSpecialAimRing", "MonkStaffSpecialAimRingStage1", "MonkStaffSpecialAimRingStage2" }
	local function stop_staff_aim_rings(heroId)
		if not heroId or not game.StopAnimation then
			return
		end
		for _, aname in ipairs(STAFF_AIM_ANIMS) do
			game.StopAnimation({ Name = aname, DestinationId = heroId })
		end
	end
	local function show_staff_aim_ring(heroId, animName, baseRadius)
		if not heroId or not game.CreateAnimation or not game.IdExists({ Id = heroId }) then
			return
		end
		stop_staff_aim_rings(heroId)
		local blastMult = 1.0
		if game.GetWeaponProperty then
			local bm = game.GetWeaponProperty({ Id = heroId, WeaponName = "WeaponSwornSpecial", Property = "BlastRadiusMultiplier" })
			if type(bm) == "number" and bm > 0 then
				blastMult = bm
			end
		end
		local finalRadius = baseRadius * blastMult
		if game.HeroHasTrait and game.HeroHasTrait("SwornHammer_MagicStaff_SeismicStaff") and baseRadius > 325 then
			finalRadius = finalRadius * 1.4
		end
		game.CreateAnimation({
			Name = animName,
			DestinationId = heroId,
			Scale = finalRadius / STAFF_AIM_BASE_RADIUS,
		})
	end
	function game.SwornStaffSpecialAimStart(weaponData, chargeStages)
		local hero = game.CurrentRun and game.CurrentRun.Hero
		if not hero or not hero.ObjectId then
			return
		end
		local wname = (weaponData and weaponData.Name) or "WeaponSwornSpecial"
		if game.MapState and game.MapState.WeaponCharge and (game.MapState.WeaponCharge[wname] or 0) > 0 then
			return
		end
		show_staff_aim_ring(hero.ObjectId, "MonkStaffSpecialAimRing", 325)
	end
	function game.SwornStaffSpecialAimStage(weaponName, stageData)
		local hero = game.CurrentRun and game.CurrentRun.Hero
		if not hero or not hero.ObjectId or not stageData then
			return
		end
		local rad = (stageData.ProjectileProperties and stageData.ProjectileProperties.DamageRadius) or 452.5
		local animName = "MonkStaffSpecialAimRing"
		if rad >= 575 then
			animName = "MonkStaffSpecialAimRingStage2"
		elseif rad >= 450 then
			animName = "MonkStaffSpecialAimRingStage1"
		end
		show_staff_aim_ring(hero.ObjectId, animName, rad)
	end
	function game.SwornStaffSpecialAimClear(weaponName, stageReached, stageData)
		local hero = game.CurrentRun and game.CurrentRun.Hero
		if hero and hero.ObjectId then
			stop_staff_aim_rings(hero.ObjectId)
		end
	end

	local allSwornNames = {
		"WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4",
		"WeaponSwornCombo5", "WeaponSworn5", "WeaponSwornDash",
		"WeaponSwornBow", "WeaponSwornTome",
		"WeaponSwornSpecial", "WeaponSwornSpecial2", "WeaponSwornBlinkSpecial", "WeaponSwornAnywhereSpecial",
		"WeaponSwornSpellAim", "WeaponSwornSpellInstant",
	}
	for _, wname in ipairs(allSwornNames) do
		if game.WeaponData[wname] then
			game.ProcessDataInheritance(game.WeaponData[wname], game.WeaponData)
		end
	end
end

-- Add to GameData.MissingPackages so GatherAndEquipWeapons won't try to load a nonexistent "WeaponSworn.pkg"
if game.GameData and game.GameData.MissingPackages then
	for _, wname in ipairs({
		"WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4",
		"WeaponSwornCombo5", "WeaponSworn5", "WeaponSwornDash",
		"WeaponSwornBow", "WeaponSwornTome",
		"WeaponSwornSpecial", "WeaponSwornSpecial2", "WeaponSwornBlinkSpecial", "WeaponSwornAnywhereSpecial",
		"WeaponSwornSpellAim", "WeaponSwornSpellInstant",
	}) do
		game.GameData.MissingPackages[wname] = true
	end
end

-- Update WeaponSets + rebuild WeaponSetLookups & LinkedUpgrades (mirrors RunData.lua)
local function append_unique(list, item)
	if not list then return end
	for _, v in ipairs(list) do
		if v == item then return end
	end
	table.insert(list, item)
end

if game.BlinkControlReleaseWeapons then
	for _, w in ipairs({
		"WeaponSworn",
		"WeaponSworn2",
		"WeaponSworn3",
		"WeaponSwornDash",
		"WeaponSwornTome",
		"WeaponSwornSpecial",
		"WeaponSwornAnywhereSpecial",
		"WeaponSwornSpellAim",
		"WeaponSwornSpellInstant",
	}) do
		append_unique(game.BlinkControlReleaseWeapons, w)
	end
end

if game.WeaponSets then
	append_unique(game.WeaponSets.HeroPrimaryWeapons, "WeaponSworn")
	append_unique(game.WeaponSets.HeroSecondaryWeapons, "WeaponSwornSpecial")
	append_unique(game.WeaponSets.HeroSecondaryWeapons, "WeaponSwornBlinkSpecial")
	append_unique(game.WeaponSets.HeroSecondaryWeapons, "WeaponSwornAnywhereSpecial")
	append_unique(game.WeaponSets.HeroRangedWeapons, "WeaponSwornSpellAim")
	append_unique(game.WeaponSets.HeroRangedWeapons, "WeaponSwornSpellInstant")
	append_unique(game.WeaponSets.HeroPrimarySecondaryWeapons, "WeaponSworn")
	append_unique(game.WeaponSets.HeroPrimarySecondaryWeapons, "WeaponSwornBow")
	append_unique(game.WeaponSets.HeroPrimarySecondaryWeapons, "WeaponSwornTome")
	append_unique(game.WeaponSets.HeroPrimarySecondaryWeapons, "WeaponSwornSpecial")
	append_unique(game.WeaponSets.HeroPrimarySecondaryWeapons, "WeaponSwornBlinkSpecial")
	append_unique(game.WeaponSets.HeroPrimarySecondaryWeapons, "WeaponSwornAnywhereSpecial")
	append_unique(game.WeaponSets.HeroDashWeapons, "WeaponSwornDash")
	append_unique(game.WeaponSets.HeroAllWeapons, "WeaponSworn")
	append_unique(game.WeaponSets.HeroAllWeapons, "WeaponSwornBow")
	append_unique(game.WeaponSets.HeroAllWeapons, "WeaponSwornTome")
	append_unique(game.WeaponSets.HeroAllWeapons, "WeaponSwornSpecial")
	append_unique(game.WeaponSets.HeroAllWeapons, "WeaponSwornBlinkSpecial")
	append_unique(game.WeaponSets.HeroAllWeapons, "WeaponSwornAnywhereSpecial")
	append_unique(game.WeaponSets.HeroAllWeapons, "WeaponSwornSpellAim")
	append_unique(game.WeaponSets.HeroAllWeapons, "WeaponSwornSpellInstant")
	append_unique(game.WeaponSets.HeroAllWeaponsAndSprint, "WeaponSworn")
	append_unique(game.WeaponSets.HeroAllWeaponsAndSprint, "WeaponSwornBow")
	append_unique(game.WeaponSets.HeroAllWeaponsAndSprint, "WeaponSwornTome")
	append_unique(game.WeaponSets.HeroAllWeaponsAndSprint, "WeaponSwornSpecial")
	append_unique(game.WeaponSets.HeroAllWeaponsAndSprint, "WeaponSwornBlinkSpecial")
	append_unique(game.WeaponSets.HeroAllWeaponsAndSprint, "WeaponSwornAnywhereSpecial")
	append_unique(game.WeaponSets.HeroAllWeaponsAndSprint, "WeaponSwornSpellAim")
	append_unique(game.WeaponSets.HeroAllWeaponsAndSprint, "WeaponSwornSpellInstant")
	for _, w in ipairs({ "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSwornCombo5", "WeaponSworn5", "WeaponSwornDash", "WeaponSwornBow", "WeaponSwornTome" }) do
		append_unique(game.WeaponSets.HeroMeleeRangeWeapons, w)
	end
	for _, w in ipairs({ "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSwornCombo5", "WeaponSwornDash", "WeaponSwornBow", "WeaponSwornTome", "WeaponSwornSpecial", "WeaponSwornSpecial2", "WeaponSwornBlinkSpecial", "WeaponSwornAnywhereSpecial", "WeaponSwornSpellAim", "WeaponSwornSpellInstant" }) do
		append_unique(game.WeaponSets.HeroNonExWeapons, w)
	end

	game.WeaponSets.HeroWeaponSets = game.WeaponSets.HeroWeaponSets or {}
	game.WeaponSets.HeroWeaponSets.WeaponSworn = game.ShallowCopyTable(SWORN_WEAPON_ALL_SUBWEAPONS)

	game.WeaponSets.LinkedWeaponUpgrades = game.WeaponSets.LinkedWeaponUpgrades or {}
	game.WeaponSets.LinkedWeaponUpgrades.WeaponSworn = game.ShallowCopyTable(SWORN_WEAPON_LINKED_ATTACKS)
	game.WeaponSets.LinkedWeaponUpgrades.WeaponSwornSpecial = { "WeaponSwornSpecial2", "WeaponSwornBlinkSpecial", "WeaponSwornAnywhereSpecial" }

	for weaponName, weaponLinks in pairs(game.WeaponSets.LinkedWeaponUpgrades) do
		for _, weaponLink in pairs(weaponLinks) do
			if game.WeaponData and game.WeaponData[weaponLink] then
				game.WeaponData[weaponLink].LinkedUpgrades = weaponName
			end
		end
	end

	if game.WeaponSets.HeroSecondaryWeapons and game.WeaponSets.HeroRangedWeapons then
		game.WeaponSets.SecondaryAndRangedWeapons = game.ConcatTableValues(
			game.ShallowCopyTable(game.WeaponSets.HeroSecondaryWeapons),
			game.WeaponSets.HeroRangedWeapons
		)
	end

	if game.WeaponSetLookups and game.ToLookup and game.AddLinkedWeapons then
		for key, weaponSet in pairs(game.WeaponSets) do
			if type(weaponSet) == "table" then
				game.WeaponSetLookups[key] = game.ToLookup(weaponSet)
				game.WeaponSetLookups[key .. "Linked"] = game.ShallowCopyTable(game.WeaponSetLookups[key])
				game.WeaponSetLookups[key .. "Linked"] = game.MergeTables(
					game.WeaponSetLookups[key .. "Linked"],
					game.ToLookup(game.AddLinkedWeapons(weaponSet))
				)
			end
		end
	end
end

-- Refresh pre-built ValidWeapons / ValidWeaponsLookup tables on all vanilla & mod TraitData
-- because RunData.lua builds those lookups before mods inject WeaponSworn into WeaponSets.
local SWORN_ALL_PRIMARY_FOR_BOONS = {
	"WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4",
	"WeaponSwornCombo5", "WeaponSworn5", "WeaponSwornDash",
	"WeaponSwornBow", "WeaponSwornTome",
}
local SWORN_ALL_SECONDARY_FOR_BOONS = {
	"WeaponSwornSpecial", "WeaponSwornSpecial2",
	"WeaponSwornBlinkSpecial", "WeaponSwornAnywhereSpecial",
}

local function patch_weapon_list_and_lookup(tbl, listKey, lookupKey, excludeLinked)
	if type(tbl) ~= "table" then
		return
	end
	local list = tbl[listKey]
	if type(list) ~= "table" then
		return
	end
	local isPrimary = false
	local isSecondary = false
	local hasSworn = false
	for _, w in ipairs(list) do
		if w == "WeaponStaffSwing" then isPrimary = true end
		if w == "WeaponStaffBall" then isSecondary = true end
		if w == "WeaponSworn" then hasSworn = true end
		if w == "WeaponSwornSpecial" then hasSworn = true end
	end
	if isPrimary then
		if list == game.WeaponSets.HeroPrimaryWeapons then
			list = game.ShallowCopyTable(list)
			tbl[listKey] = list
		end
		for _, sw in ipairs(SWORN_ALL_PRIMARY_FOR_BOONS) do
			append_unique(list, sw)
		end
	end
	if isSecondary then
		if list == game.WeaponSets.HeroSecondaryWeapons then
			list = game.ShallowCopyTable(list)
			tbl[listKey] = list
		end
		for _, sw in ipairs(SWORN_ALL_SECONDARY_FOR_BOONS) do
			append_unique(list, sw)
		end
	end
	if hasSworn and not excludeLinked and game.AddLinkedWeapons then
		tbl[listKey] = game.AddLinkedWeapons(list)
		list = tbl[listKey]
	end
	if lookupKey and (isPrimary or isSecondary or hasSworn) and game.ToLookup then
		tbl[lookupKey] = game.ToLookup(list)
	end
end

function game.SwornRefreshAllTraitWeaponLookups()
	if not game.TraitData then
		return
	end
	for _, traitData in pairs(game.TraitData) do
		if type(traitData) == "table" and not traitData.ExcludeLinked then
			patch_weapon_list_and_lookup(traitData.AddOutgoingDamageModifiers, "ValidWeapons", "ValidWeaponsLookup", traitData.AddOutgoingDamageModifiers and traitData.AddOutgoingDamageModifiers.ExcludeLinked)
			if type(traitData.AddOutgoingDamageModifiersArray) == "table" then
				for _, d in pairs(traitData.AddOutgoingDamageModifiersArray) do
					patch_weapon_list_and_lookup(d, "ValidWeapons", "ValidWeaponsLookup", d and d.ExcludeLinked)
				end
			end
			patch_weapon_list_and_lookup(traitData.AddOutgoingLifestealModifiers, "ValidWeapons", "ValidWeaponsLookup", traitData.AddOutgoingLifestealModifiers and traitData.AddOutgoingLifestealModifiers.ExcludeLinked)
			patch_weapon_list_and_lookup(traitData.AddOutgoingCritModifiers, "ValidWeapons", "ValidWeaponsLookup", traitData.AddOutgoingCritModifiers and traitData.AddOutgoingCritModifiers.ExcludeLinked)
			patch_weapon_list_and_lookup(traitData.AddOutgoingDoubleDamageModifiers, "ValidWeapons", "ValidWeaponsLookup", traitData.AddOutgoingDoubleDamageModifiers and traitData.AddOutgoingDoubleDamageModifiers.ExcludeLinked)
			patch_weapon_list_and_lookup(traitData.ChargeStageModifiers, "ValidWeapons", "ValidWeaponsLookup", traitData.ChargeStageModifiers and traitData.ChargeStageModifiers.ExcludeLinked)
			if type(traitData.ChargeStageModifiersArray) == "table" then
				for _, d in pairs(traitData.ChargeStageModifiersArray) do
					patch_weapon_list_and_lookup(d, "ValidWeapons", "ValidWeaponsLookup", d and d.ExcludeLinked)
				end
			end
			patch_weapon_list_and_lookup(traitData.OnWeaponFiredFunctions, "ValidWeapons", "ValidWeaponsLookup", traitData.OnWeaponFiredFunctions and traitData.OnWeaponFiredFunctions.ExcludeLinked)
			patch_weapon_list_and_lookup(traitData.OnProjectileDeathFunction, "ValidWeapons", "ValidWeaponsLookup", traitData.OnProjectileDeathFunction and traitData.OnProjectileDeathFunction.ExcludeLinked)
			patch_weapon_list_and_lookup(traitData.OnWeaponChargeFunctions, "ValidWeapons", nil, traitData.OnWeaponChargeFunctions and traitData.OnWeaponChargeFunctions.ExcludeLinked)
			patch_weapon_list_and_lookup(traitData.OnWeaponChargeCanceledFunctions, "ValidWeapons", nil, traitData.OnWeaponChargeCanceledFunctions and traitData.OnWeaponChargeCanceledFunctions.ExcludeLinked)
			patch_weapon_list_and_lookup(traitData.OnEnemyDamagedAction, "ValidWeapons", "ValidWeaponsLookup", traitData.OnEnemyDamagedAction and traitData.OnEnemyDamagedAction.ExcludeLinked)
			if traitData.OnEnemyDamagedAction and traitData.OnEnemyDamagedAction.Args then
				patch_weapon_list_and_lookup(traitData.OnEnemyDamagedAction.Args, "MultihitWeaponWhitelist", "MultihitWeaponWhitelistLookup", traitData.OnEnemyDamagedAction.Args.ExcludeLinked)
			end
			patch_weapon_list_and_lookup(traitData.DamageOnFireWeapons, "WeaponNames", nil, traitData.DamageOnFireWeapons and traitData.DamageOnFireWeapons.ExcludeLinked)
			patch_weapon_list_and_lookup(traitData.AddWeaponsToTraits, "WeaponNames", "WeaponNamesLookup", traitData.AddWeaponsToTraits and traitData.AddWeaponsToTraits.ExcludeLinked)
			patch_weapon_list_and_lookup(traitData.ManaCostModifiers, "WeaponNames", "WeaponNamesLookup", traitData.ManaCostModifiers and traitData.ManaCostModifiers.ExcludeLinked)
			patch_weapon_list_and_lookup(traitData.WeaponSpeedMultiplier, "WeaponNames", "WeaponNamesLookup", traitData.WeaponSpeedMultiplier and traitData.WeaponSpeedMultiplier.ExcludeLinked)
		end
	end
end

game.SwornRefreshAllTraitWeaponLookups()

-- DummyWeaponSworn trait
local dummySworn = {
	Name = "DummyWeaponSworn",
	InheritFrom = { "BaseDummyWeapon" },
	CustomTitle = "WeaponSworn",
	CustomName = "WeaponSworn",
	FlavorText = "WeaponSworn_FlavorText",
	Icon = "MonkIcon_MagicStaff",
}
if game.TraitSetData and game.TraitSetData.DummyWeapons then
	game.TraitSetData.DummyWeapons.DummyWeaponSworn = dummySworn
end
if game.TraitData then
	game.TraitData.DummyWeaponSworn = dummySworn
	if dummySworn.InheritFrom then
		game.ProcessDataInheritance(game.TraitData.DummyWeaponSworn, game.TraitData)
	end
end

-- GameStats base aspect mapping
if game.ScreenData and game.ScreenData.GameStats and game.ScreenData.GameStats.WeaponBaseAspectMapping then
	game.ScreenData.GameStats.WeaponBaseAspectMapping.WeaponSworn = "DummyWeaponSworn"
end

-- WeaponUpgradeScreen FreeUnlocks & DisplayOrder (strip SWORN aspects from vanilla weapons)
if game.ScreenData and game.ScreenData.WeaponUpgradeScreen then
	if game.ScreenData.WeaponUpgradeScreen.FreeUnlocks then
		game.ScreenData.WeaponUpgradeScreen.FreeUnlocks.WeaponSworn = "StaffMonkAspect"
	end
	local disp = game.ScreenData.WeaponUpgradeScreen.DisplayOrder
	if disp then
		local swornSet = {}
		for _, a in ipairs(SWORN_ALL_ASPECT_ORDER) do
			swornSet[a] = true
		end
		for wname, list in pairs(disp) do
			if wname ~= "WeaponSworn" and type(list) == "table" then
				for i = #list, 1, -1 do
					if swornSet[list[i]] then
						table.remove(list, i)
					end
				end
			end
		end
		disp.WeaponSworn = game.ShallowCopyTable(SWORN_ALL_ASPECT_ORDER)
	end
end

-- -----------------------------------------------------------------------------
-- 4. Hub_PreRun Pedestal & 7th WeaponKit01 Placement (Above Staff WeaponKit)
--    Staff kit 40003 is at (4355.67, 5592.21); place SWORN pedestal at (4355, 5390)
-- -----------------------------------------------------------------------------
local SWORN_PEDESTAL_X = 4355
local SWORN_PEDESTAL_Y = 5390

local function sync_sworn_pedestal_visibility()
	if not game.MapState or not game.MapState.SwornPedestalId then
		return
	end
	local pedId = game.MapState.SwornPedestalId
	if not game.IdExists({ Id = pedId }) then
		return
	end
	local unlocked = (game.IsWeaponUnlocked and game.IsWeaponUnlocked("WeaponSworn")) or (game.SwornIsWeaponUnlocked and game.SwornIsWeaponUnlocked())
	if unlocked then
		game.SetAlpha({ Id = pedId, Fraction = 1.0, Duration = 0.2 })
	else
		game.SetAlpha({ Id = pedId, Fraction = 0.35, Duration = 0.2 })
	end
end

function game.SwornRefreshWeaponKitState()
	local unlocked = game.SwornIsWeaponUnlocked and game.SwornIsWeaponUnlocked()
	if unlocked and game.GameState then
		game.GameState.WeaponsUnlocked = game.GameState.WeaponsUnlocked or {}
		game.GameState.WeaponsUnlocked.WeaponSworn = true
		game.GameState.WeaponsUnlocked.StaffMonkAspect = true
		game.GameState.WorldUpgradesAdded = game.GameState.WorldUpgradesAdded or {}
		game.GameState.WorldUpgradesAdded.StaffMonkAspect = true
		game.GameState.WorldUpgradesRevealed = game.GameState.WorldUpgradesRevealed or {}
		game.GameState.WorldUpgradesRevealed.WeaponShop_SwornUpgrades = true
		game.GameState.LastWeaponUpgradeName = game.GameState.LastWeaponUpgradeName or {}
		if not game.GameState.LastWeaponUpgradeName.WeaponSworn then
			game.GameState.LastWeaponUpgradeName.WeaponSworn = "StaffMonkAspect"
		end
	end
	if game.MapState and game.MapState.WeaponKits and game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.Weapons then
		local kit = game.GetWeaponKit and game.GetWeaponKit("WeaponSworn")
		if kit and kit.ObjectId and game.IdExists({ Id = kit.ObjectId }) then
			if unlocked then
				kit.OnUsedFunctionName = "UseWeaponKit"
				game.SetWeaponKitUseText(kit)
				game.UseableOn({ Id = kit.ObjectId })
				game.SetAlpha({ Id = kit.ObjectId, Fraction = 1.0, Duration = 0.2 })
			else
				game.UseableOff({ Id = kit.ObjectId })
				game.SetAlpha({ Id = kit.ObjectId, Fraction = 0.0, Duration = 0.2 })
			end
			if game.UpdateWeaponKits then
				game.UpdateWeaponKits({ FadeTime = 0.2 })
			end
		end
	end
	sync_sworn_pedestal_visibility()
	if game.SwornSyncSpellPedestal then
		game.SwornSyncSpellPedestal()
	end
end

modutil.mod.Path.Wrap("AssignWeaponKits", function(base, eventSource, args)
	args = args or {}
	if game.CurrentHubRoom and game.CurrentHubRoom.Name == "Hub_PreRun" then
		game.LoadPackages({
			Names = {
				"Sworn_Pedestal_Albedo",
				"Monk_Base_Albedo",
				"Monk_MagicStaff_Albedo",
				"Monk_Tome_Albedo",
				"Monk_Mace_Albedo",
				"JarlUlsfark-SWORNConstructs_MonkWeapons",
				"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			},
		})
		local existingIds = game.GetIdsByType({ Name = "WeaponKit01" }) or {}
		if #existingIds < #game.WeaponSets.HeroPrimaryWeapons then
			local kitId = game.SpawnObstacle({
				Name = "WeaponKit01",
				LocationX = SWORN_PEDESTAL_X,
				LocationY = SWORN_PEDESTAL_Y,
				Group = "Standing",
			})
			if kitId and kitId > 0 and game.MapState then
				game.MapState.SwornWeaponKitId = kitId
			end
		end

		if not (game.MapState and game.MapState.SwornPedestalId and game.IdExists({ Id = game.MapState.SwornPedestalId })) then
			local pedId = game.SpawnObstacle({
				Name = "SwornWeaponKitPedestal",
				LocationX = SWORN_PEDESTAL_X,
				LocationY = SWORN_PEDESTAL_Y,
				Group = "Standing",
			})
			if pedId and pedId > 0 then
				game.SetupObstacle({ Name = "SwornWeaponKitPedestal", ObjectId = pedId })
				if game.MapState then
					game.MapState.SwornPedestalId = pedId
				end
			end
		end
	end

	local ret = base(eventSource, args)
	sync_sworn_pedestal_visibility()
	return ret
end)

modutil.mod.Path.Wrap("IsWeaponUnlocked", function(base, weaponName)
	if weaponName == "WeaponSworn" and game.SwornIsWeaponUnlocked and game.SwornIsWeaponUnlocked() then
		return true
	end
	return base(weaponName)
end)

-- Scale Magic Staff kit preview to 80% (2.0 instead of 2.5) and lower its Y position ONLY inside the Weapon Select Menu
local function apply_sworn_upgrade_screen_staff_scale(screen, duration)
	if not screen or not screen.Components or not screen.Components.WeaponImage then
		return
	end
	if not (game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.Weapons and game.CurrentRun.Hero.Weapons.WeaponSworn) then
		return
	end
	local activeAspect = game.GameState and game.GameState.LastWeaponUpgradeName and game.GameState.LastWeaponUpgradeName.WeaponSworn
	local isStaff = (activeAspect == "StaffMonkAspect")
	local targetScale = isStaff and 2.0 or 2.5
	local targetX = 200 + (game.ScreenCenterNativeOffsetX or 0)
	local targetY = (isStaff and 725 or 500) + (game.ScreenCenterNativeOffsetY or 0)
	if game.Teleport then
		game.Teleport({ Id = screen.Components.WeaponImage.Id, OffsetX = targetX, OffsetY = targetY })
	end
	game.SetScale({
		Id = screen.Components.WeaponImage.Id,
		Fraction = targetScale,
		Duration = duration or 0.0,
		EaseIn = 0.9,
		EaseOut = 1.0,
	})
end

if game.UpdateWeaponUpgradeButtons then
	modutil.mod.Path.Wrap("UpdateWeaponUpgradeButtons", function(base, screen, weaponName)
		local ret = base(screen, weaponName)
		apply_sworn_upgrade_screen_staff_scale(screen, 0.0)
		return ret
	end)
end

if game.HandleWeaponUpgradeSelection then
	modutil.mod.Path.Wrap("HandleWeaponUpgradeSelection", function(base, screen, button)
		local ret = base(screen, button)
		if button and button.WeaponName == "WeaponSworn" then
			apply_sworn_upgrade_screen_staff_scale(screen, 0.15)
		end
		return ret
	end)
end
