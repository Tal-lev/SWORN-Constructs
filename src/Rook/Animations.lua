---@meta _
---@diagnostic disable: lowercase-global

local ROOK_ANIM_SETS = {
	{
		prefix = "Rook_Halberd_Player",
		mesh = "Rook_Halberd_Mesh",
		attachBones = { "hand.r" },
		idle = "Rook_Halberd_Idle_C_00",
		run = "Rook_Halberd_Move_C_00",
		dash = "Rook_GreatHammer_Dash_C_00",
		attack1 = "Rook_Halberd_Attack01_C_00",
		attack2 = "Rook_Halberd_Attack02_C_00",
		attack3 = "Rook_Halberd_Attack02_C_00",
		attackEx = "Rook_Halberd_Attack02_C_00",
		specialCharge = "Rook_Base_Counter_C_00",
		special = "Rook_Halberd_Secondary_C_00",
		interact = "Rook_Halberd_OpenDoor_C_00",
	},
	{
		prefix = "Rook_Gauntlets_Player",
		mesh = "Rook_Gauntlets_Mesh",
		attachBones = { "hand.r", "hand.l" },
		attachMeshes = {
			["hand.r"] = "Rook_Gauntlets_Mesh",
			["hand.l"] = "Rook_Gauntlets_L_Mesh",
		},
		idle = "Rook_Gauntlets_Idle_C_00",
		run = "Rook_Gauntlets_Move_C_00",
		dash = "Rook_Gauntlets_Dash_C_00",
		attack1 = "Rook_Gauntlets_LeftJab_C_00",
		attack2 = "Rook_Gauntlets_RightJab_C_00",
		attack3 = "Rook_Gauntlets_RightHook_C_00",
		attackEx = "Rook_Gauntlets_DashAttack_C_00",
		specialCharge = "Rook_Gauntlets_HeldRightHook_C_00",
		special = "Rook_Gauntlets_Slam_C_00",
		interact = "Rook_Gauntlets_OpenDoor_C_00",
	},
	{
		prefix = "Rook_GreatHammer_Player",
		mesh = "Rook_GreatHammer_Mesh",
		attachBones = { "hand.r" },
		idle = "Rook_GreatHammer_Idle_C_00",
		run = "Rook_GreatHammer_Move_C_00",
		dash = "Rook_GreatHammer_Dash_C_00",
		attack1 = "Rook_GreatHammer_Attack01_C_00",
		attack2 = "Rook_GreatHammer_Attack02_C_00",
		attack3 = "Rook_GreatHammer_Attack03_C_00",
		attackEx = "Rook_GreatHammer_SecondaryLoop_C_00",
		specialCharge = "Rook_GreatHammer_SecondaryStart_C_00",
		special = "Rook_GreatHammer_SecondaryEnd_C_00",
		interact = "Rook_GreatHammer_OpenDoor_C_00",
	},
	{
		prefix = "Rook_HandCannon_Player",
		mesh = "Rook_HandCannon_Mesh",
		attachBones = { "hand.r" },
		idle = "Rook_HandCannon_Idle_C_00",
		run = "Rook_HandCannon_Move_C_00",
		dash = "Rook_GreatHammer_Dash_C_00",
		attack1 = "Rook_HandCannon_Attack_C_00",
		attack2 = "Rook_HandCannon_Attack_C_00",
		attack3 = "Rook_HandCannon_Attack_C_00",
		attackEx = "Rook_HandCannon_Attack_C_00",
		specialCharge = "Rook_Base_Counter_C_00",
		special = "Rook_HandCannon_Secondary_C_00",
		interact = "Rook_HandCannon_OpenDoor_C_00",
	},
}

local guiBoonsFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "GUI_Boons_VFX.sjson")
sjson.hook(guiBoonsFile, function(data)
	local icons = {
		{ Name = "RookIcon_Halberd", FilePath = "JarlUlsfark-SWORNConstructs_RookWeapons\\RookWeaponIcons\\T_HalberdIcon_Base" },
		{ Name = "RookIcon_Gauntlets", FilePath = "JarlUlsfark-SWORNConstructs_RookWeapons\\RookWeaponIcons\\T_GauntletsIcon_Base" },
		{ Name = "RookIcon_GreatHammer", FilePath = "JarlUlsfark-SWORNConstructs_RookWeapons\\RookWeaponIcons\\T_GreatHammerIcon_Base" },
		{ Name = "RookIcon_HandCannon", FilePath = "JarlUlsfark-SWORNConstructs_RookWeapons\\RookWeaponIcons\\T_HandCannonIcon_Base" },
	}
	for _, icon in ipairs(icons) do
		table.insert(data.Animations, {
			Name = icon.Name,
			InheritFrom = "BoonIcon",
			FilePath = icon.FilePath,
		})
	end
end)

local vfxFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "Melinoe_1Base_VFX.sjson")
local ROOK_VFX_PKG = "JarlUlsfark-SWORNConstructs_RookWeapons\\RookAttackVFX\\"
sjson.hook(vfxFile, function(data)
	local vfxAnimations = {
		-- Halberd: wide cleave arcs, whirlwind spin & piercing lunge
		{
			Name = "RookHalberdSweep1Fx",
			FilePath = ROOK_VFX_PKG .. "RookCleaveArc",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.85,
			Green = 0.92,
			Blue = 1.0,
			AngleMin = -14.0,
			AngleMax = -14.0,
			PostRotateScaleY = 0.65,
			StartScale = 1.15,
			EndScale = 1.35,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.22,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "RookHalberdSweep2Fx",
			InheritFrom = "RookHalberdSweep1Fx",
			AngleMin = 14.0,
			AngleMax = 14.0,
			StartScale = 1.3,
			EndScale = 1.55,
			Duration = 0.26,
		},
		{
			Name = "RookHalberdSpinFx",
			FilePath = ROOK_VFX_PKG .. "RookSlamRing",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.8,
			Green = 0.92,
			Blue = 1.0,
			PostRotateScaleY = 0.55,
			StartScale = 0.9,
			EndScale = 1.55,
			StartAlpha = 0.95,
			EndAlpha = 0.0,
			Duration = 0.28,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "RookHalberdLungeFx",
			FilePath = ROOK_VFX_PKG .. "RookLungeThrust",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.85,
			Green = 0.94,
			Blue = 1.0,
			StartScale = 0.95,
			EndScale = 1.15,
			Loop = true,
			Duration = 0.28,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "RookHalberdLungeChargedFx",
			InheritFrom = "RookHalberdLungeFx",
			Red = 1.0,
			Green = 0.88,
			Blue = 0.45,
			StartScale = 1.2,
			EndScale = 1.5,
		},
		{
			Name = "RookHalberdLungeImpactFx",
			FilePath = ROOK_VFX_PKG .. "T_Flare_2",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.85,
			Green = 0.95,
			Blue = 1.0,
			StartScale = 0.4,
			EndScale = 0.95,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.18,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "RookHalberdLungeChargedImpactFx",
			InheritFrom = "RookHalberdLungeImpactFx",
			Red = 1.0,
			Green = 0.82,
			Blue = 0.4,
			StartScale = 0.6,
			EndScale = 1.35,
			Duration = 0.25,
		},

		-- Gauntlets: fast fist impacts, rush bursts & heavy ground-cracking slams
		{
			Name = "RookGauntletJab1Fx",
			FilePath = ROOK_VFX_PKG .. "RookFistImpact",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 1.0,
			Green = 0.86,
			Blue = 0.55,
			AngleMin = -10.0,
			AngleMax = -10.0,
			StartScale = 0.75,
			EndScale = 0.95,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.15,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "RookGauntletJab2Fx",
			InheritFrom = "RookGauntletJab1Fx",
			AngleMin = 10.0,
			AngleMax = 10.0,
		},
		{
			Name = "RookGauntletHookFx",
			InheritFrom = "RookGauntletJab1Fx",
			AngleMin = 0.0,
			AngleMax = 0.0,
			StartScale = 0.95,
			EndScale = 1.25,
			Duration = 0.22,
		},
		{
			Name = "RookGauntletRushFx",
			InheritFrom = "RookGauntletJab1Fx",
			StartScale = 0.85,
			EndScale = 1.15,
			Duration = 0.16,
		},
		{
			Name = "RookGauntletGroundCracks",
			FilePath = ROOK_VFX_PKG .. "T_GroundCracks6",
			GroupName = "FX_Terrain_Dark",
			ColorFromOwner = "Ignore",
			PostRotateScaleY = 0.52,
			Scale = 1.05,
			StartAlpha = 0.95,
			EndAlpha = 0.0,
			Duration = 1.2,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "RookGauntletSlamFx",
			FilePath = ROOK_VFX_PKG .. "RookSlamRing",
			GroupName = "FX_Terrain_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 1.0,
			Green = 0.78,
			Blue = 0.35,
			PostRotateScaleY = 0.52,
			StartScale = 0.65,
			EndScale = 1.35,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.28,
			TimeModifierFraction = 0.0,
			CreateAnimations = {
				{ Name = "RookGauntletGroundCracks" },
			},
		},
		{
			Name = "RookGauntletSlamChargedFx",
			InheritFrom = "RookGauntletSlamFx",
			StartScale = 0.85,
			EndScale = 1.75,
			Duration = 0.36,
		},

		-- Great Hammer: massive arcs, smash shockwaves & seismic quakes
		{
			Name = "RookHammerSwing1Fx",
			FilePath = ROOK_VFX_PKG .. "RookCleaveArc",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 1.0,
			Green = 0.72,
			Blue = 0.32,
			AngleMin = -18.0,
			AngleMax = -18.0,
			PostRotateScaleY = 0.65,
			StartScale = 1.15,
			EndScale = 1.35,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.24,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "RookHammerSwing2Fx",
			InheritFrom = "RookHammerSwing1Fx",
			AngleMin = 18.0,
			AngleMax = 18.0,
			StartScale = 1.25,
			EndScale = 1.45,
		},
		{
			Name = "RookHammerGroundCracks",
			FilePath = ROOK_VFX_PKG .. "T_GroundCracks31",
			GroupName = "FX_Terrain_Dark",
			ColorFromOwner = "Ignore",
			PostRotateScaleY = 0.52,
			Scale = 1.25,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 1.4,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "RookHammerSmashFx",
			FilePath = ROOK_VFX_PKG .. "RookSlamRing",
			GroupName = "FX_Terrain_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 1.0,
			Green = 0.68,
			Blue = 0.25,
			PostRotateScaleY = 0.52,
			StartScale = 0.8,
			EndScale = 1.75,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.34,
			TimeModifierFraction = 0.0,
			CreateAnimations = {
				{ Name = "RookHammerGroundCracks" },
			},
		},
		{
			Name = "RookHammerSpinFx",
			FilePath = ROOK_VFX_PKG .. "T_Ring_15",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 1.0,
			Green = 0.72,
			Blue = 0.3,
			PostRotateScaleY = 0.52,
			StartScale = 0.9,
			EndScale = 1.65,
			StartAlpha = 0.95,
			EndAlpha = 0.0,
			Duration = 0.28,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "RookHammerShockwaveFx",
			InheritFrom = "RookHammerSmashFx",
			StartScale = 0.7,
			EndScale = 1.45,
			Duration = 0.30,
		},
		{
			Name = "RookHammerQuakeFx",
			InheritFrom = "RookHammerSmashFx",
			StartScale = 0.95,
			EndScale = 1.95,
			Duration = 0.40,
		},

		-- Hand Cannon: 8-frame spinning cannonball & fiery ordnance detonations
		{
			Name = "RookCannonballFx",
			FilePath = ROOK_VFX_PKG .. "RookCannonball\\RookCannonball",
			GroupName = "FX_Standing",
			ColorFromOwner = "Ignore",
			StartFrame = 1,
			EndFrame = 8,
			NumFrames = 8,
			PlaySpeed = 24.0,
			Scale = 0.65,
			Loop = true,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "RookCannonGroundScorch",
			FilePath = ROOK_VFX_PKG .. "T_GroundCracks32",
			GroupName = "FX_Terrain_Dark",
			ColorFromOwner = "Ignore",
			PostRotateScaleY = 0.52,
			Scale = 0.95,
			StartAlpha = 0.95,
			EndAlpha = 0.0,
			Duration = 1.2,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "RookCannonBlastRingFx",
			FilePath = ROOK_VFX_PKG .. "T_Ring_32",
			GroupName = "FX_Terrain_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 1.0,
			Green = 0.52,
			Blue = 0.12,
			PostRotateScaleY = 0.52,
			StartScale = 0.5,
			EndScale = 1.4,
			StartAlpha = 0.95,
			EndAlpha = 0.0,
			Duration = 0.32,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "RookCannonBlastFx",
			FilePath = ROOK_VFX_PKG .. "RookCannonBlast",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 1.0,
			Green = 0.62,
			Blue = 0.18,
			StartScale = 0.55,
			EndScale = 1.25,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.28,
			TimeModifierFraction = 0.0,
			CreateAnimations = {
				{ Name = "RookCannonBlastRingFx" },
			},
		},
		{
			Name = "RookCannonBlastLargeFx",
			InheritFrom = "RookCannonBlastFx",
			StartScale = 0.85,
			EndScale = 1.85,
			Duration = 0.36,
			CreateAnimations = {
				{ Name = "RookCannonBlastRingFx" },
				{ Name = "RookCannonGroundScorch" },
			},
		},
	}

	for _, anim in ipairs(vfxAnimations) do
		table.insert(data.Animations, anim)
	end
end)

local axeAnimFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "Model", "Hero_Melinoe_Axe_Animation.sjson")
sjson.hook(axeAnimFile, function(data)
	for _, set in ipairs(ROOK_ANIM_SETS) do
		local attachments = {}
		local multiBone = #set.attachBones > 1
		for idx, boneName in ipairs(set.attachBones) do
			local suffix = ""
			if multiBone then
				if boneName == "hand.r" then
					suffix = "_R"
				elseif boneName == "hand.l" then
					suffix = "_L"
				else
					suffix = "_" .. tostring(idx)
				end
			end
			local boneAttachName = set.prefix .. "_WeaponAttachment" .. suffix
			local boneMesh = (set.attachMeshes and set.attachMeshes[boneName]) or set.mesh
			table.insert(data.Animations, {
				Name = boneAttachName,
				GrannyModel = boneMesh,
				Loop = true,
			})
			table.insert(attachments, {
				Name = boneAttachName,
				ToBone = boneName,
			})
		end
		local idleName = set.prefix .. "_Idle"
		table.insert(data.Animations, {
			Name = idleName,
			GrannyModel = "Rook_Mesh",
			GrannyAnimation = set.idle,
			GrannyAnimationSpeed = 1.0,
			Loop = true,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Run",
			GrannyModel = "Rook_Mesh",
			GrannyAnimation = set.run,
			GrannyAnimationSpeed = 1.0,
			Loop = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Dash",
			GrannyModel = "Rook_Mesh",
			GrannyAnimation = set.dash,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Attack1",
			GrannyModel = "Rook_Mesh",
			GrannyAnimation = set.attack1,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Attack2",
			GrannyModel = "Rook_Mesh",
			GrannyAnimation = set.attack2,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Attack3",
			GrannyModel = "Rook_Mesh",
			GrannyAnimation = set.attack3,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_AttackEx",
			GrannyModel = "Rook_Mesh",
			GrannyAnimation = set.attackEx,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_SpecialCharge",
			GrannyModel = "Rook_Mesh",
			GrannyAnimation = set.specialCharge,
			GrannyAnimationSpeed = 1.0,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Special",
			GrannyModel = "Rook_Mesh",
			GrannyAnimation = set.special,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Interact",
			GrannyModel = "Rook_Mesh",
			GrannyAnimation = set.interact,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
	end
end)

local weaponAnimFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "Model", "Weapon_Animation.sjson")
sjson.hook(weaponAnimFile, function(data)
	for _, set in ipairs(ROOK_ANIM_SETS) do
		table.insert(data.Animations, {
			Name = set.prefix .. "_KitModel",
			GrannyModel = set.mesh,
		})
	end
	for _, anim in ipairs(data.Animations) do
		if anim.Name == "WeaponAxeFloatingIdle" then
			anim.ExtraGrannyAnimations = anim.ExtraGrannyAnimations or {}
			for _, set in ipairs(ROOK_ANIM_SETS) do
				table.insert(anim.ExtraGrannyAnimations, { Name = set.prefix .. "_KitModel" })
			end
			break
		end
	end
end)
