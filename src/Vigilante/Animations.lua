---@meta _
---@diagnostic disable: lowercase-global

local VIGILANTE_ANIM_SETS = {
	{
		prefix = "Vigilante_Sword_Player",
		mesh = "Vigilante_Sword_Mesh",
		attachBones = { "hand.r" },
		idle = "Vigilante_Sword_Idle_C_00",
		run = "Vigilante_Sword_Move_C_00",
		dash = "Vigilante_Base_Dash_C_00",
		attack1 = "Vigilante_Sword_Attack01_C_00",
		attack2 = "Vigilante_Sword_Attack02_C_00",
		attack3 = "Vigilante_Sword_Attack03_C_00",
		attack4 = "Vigilante_Sword_Attack03_C_00",
		specialCharge = "Vigilante_Base_ShadowStab_C_00",
		special = "Vigilante_Sword_Spin_C_00",
		interact = "Vigilante_Sword_OpenDoor_C_00",
	},
	{
		prefix = "Vigilante_BoStaff_Player",
		mesh = "Vigilante_BoStaff_Mesh",
		attachBones = { "hand.r" },
		idle = "Vigilante_BoStaff_Idle_C_00",
		run = "Vigilante_BoStaff_Move_C_00",
		dash = "Vigilante_Base_Dash_C_00",
		attack1 = "Vigilante_BoStaff_Attack01_C_00",
		attack2 = "Vigilante_BoStaff_Attack02_C_00",
		attack3 = "Vigilante_BoStaff_Attack03_C_00",
		attack4 = "Vigilante_BoStaff_Attack05_C_00",
		specialCharge = "Vigilante_BoStaff_Attack04_C_00",
		special = "Vigilante_BoStaff_Secondary_C_00",
		interact = "Vigilante_BoStaff_OpenDoor_C_00",
	},
	{
		prefix = "Vigilante_Chakrams_Player",
		mesh = "Vigilante_Chakrams_Mesh",
		attachBones = { "hand.r", "hand.l" },
		idle = "Vigilante_Chakrams_Idle_C_00",
		run = "Vigilante_Chakrams_Move_C_00",
		dash = "Vigilante_Base_Dash_C_00",
		attack1 = "Vigilante_Chakrams_Attack01_C_00",
		attack2 = "Vigilante_Chakrams_Attack02_C_00",
		attack3 = "Vigilante_Chakrams_Attack01_C_00",
		attack4 = "Vigilante_Chakrams_Attack02_C_00",
		specialCharge = "Vigilante_Base_DaggerThrow_C_00",
		special = "Vigilante_Base_FlurryFlip_C_00",
		interact = "Vigilante_Chakrams_OpenDoor_C_00",
	},
	{
		prefix = "Vigilante_Bow_Player",
		mesh = "Vigilante_Bow_Mesh",
		attachBones = { "hand.l" },
		idle = "Vigilante_Bow_Idle_C_00",
		run = "Vigilante_Bow_Move_C_00",
		dash = "Vigilante_Base_Dash_C_00",
		attack1 = "Vigilante_Bow_Attack01_C_00",
		attack2 = "Vigilante_Bow_Attack01_C_00",
		attack3 = "Vigilante_Bow_Attack01_C_00",
		attack4 = "Vigilante_Bow_Attack01_C_00",
		specialCharge = "Vigilante_Bow_Attack01_C_00",
		special = "Vigilante_Bow_Special_C_00",
		interact = "Vigilante_Bow_OpenDoor_C_00",
	},
}

local guiBoonsFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "GUI_Boons_VFX.sjson")
sjson.hook(guiBoonsFile, function(data)
	local icons = {
		{ Name = "VigilanteIcon_Sword", FilePath = "JarlUlsfark-SWORNConstructs_VigilanteWeapons\\VigilanteWeaponIcons\\T_SwordIcon_Base" },
		{ Name = "VigilanteIcon_BoStaff", FilePath = "JarlUlsfark-SWORNConstructs_VigilanteWeapons\\VigilanteWeaponIcons\\T_BoStaffIcon_Base" },
		{ Name = "VigilanteIcon_Chakrams", FilePath = "JarlUlsfark-SWORNConstructs_VigilanteWeapons\\VigilanteWeaponIcons\\T_ChakramsIcon_Base" },
		{ Name = "VigilanteIcon_Bow", FilePath = "JarlUlsfark-SWORNConstructs_VigilanteWeapons\\VigilanteWeaponIcons\\T_BombBowIcon_Base" },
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
local VIG_VFX_PKG = "JarlUlsfark-SWORNConstructs_VigilanteWeapons\\VigilanteAttackVFX\\"
sjson.hook(vfxFile, function(data)
	local vfxAnimations = {
		-- Sword: 3-hit slash arcs & 360 spin
		{
			Name = "VigilanteSwordSlash1Fx",
			FilePath = VIG_VFX_PKG .. "VigilanteSlashArc",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.65,
			Green = 0.92,
			Blue = 1.0,
			AngleMin = -18.0,
			AngleMax = -18.0,
			PostRotateScaleY = 0.65,
			StartScale = 0.95,
			EndScale = 1.1,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.16,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "VigilanteSwordSlash2Fx",
			InheritFrom = "VigilanteSwordSlash1Fx",
			AngleMin = 18.0,
			AngleMax = 18.0,
		},
		{
			Name = "VigilanteSwordSlash3Fx",
			InheritFrom = "VigilanteSwordSlash1Fx",
			AngleMin = 0.0,
			AngleMax = 0.0,
			StartScale = 1.15,
			EndScale = 1.35,
			Duration = 0.22,
		},
		{
			Name = "VigilanteSwordSpinFx",
			FilePath = VIG_VFX_PKG .. "VigilanteSpinRing",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.65,
			Green = 0.95,
			Blue = 1.0,
			PostRotateScaleY = 0.5,
			StartScale = 0.85,
			EndScale = 1.25,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.24,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "VigilanteSwordSpinChargedRing",
			FilePath = VIG_VFX_PKG .. "T_Ring_24",
			GroupName = "FX_Terrain_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.55,
			Green = 0.9,
			Blue = 1.0,
			PostRotateScaleY = 0.5,
			StartScale = 0.6,
			EndScale = 1.5,
			StartAlpha = 0.9,
			EndAlpha = 0.0,
			Duration = 0.35,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "VigilanteSwordSpinChargedFx",
			InheritFrom = "VigilanteSwordSpinFx",
			StartScale = 1.15,
			EndScale = 1.65,
			Duration = 0.32,
			CreateAnimations = {
				{ Name = "VigilanteSwordSpinChargedRing" },
			},
		},

		-- Bo Staff: rapid extended strikes & heavy slam
		{
			Name = "VigilanteBoStaffSlash1Fx",
			FilePath = VIG_VFX_PKG .. "VigilanteSlashArc",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.5,
			Green = 0.95,
			Blue = 0.75,
			AngleMin = -14.0,
			AngleMax = -14.0,
			PostRotateScaleY = 0.65,
			StartScale = 1.05,
			EndScale = 1.25,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.16,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "VigilanteBoStaffSlash2Fx",
			InheritFrom = "VigilanteBoStaffSlash1Fx",
			AngleMin = 14.0,
			AngleMax = 14.0,
		},
		{
			Name = "VigilanteBoStaffFlurryFx",
			InheritFrom = "VigilanteBoStaffSlash1Fx",
			StartScale = 0.9,
			EndScale = 1.15,
			Duration = 0.12,
		},
		{
			Name = "VigilanteBoStaffGroundCracks",
			FilePath = VIG_VFX_PKG .. "T_GroundCracks4",
			GroupName = "FX_Terrain_Dark",
			ColorFromOwner = "Ignore",
			PostRotateScaleY = 0.5,
			Scale = 0.95,
			StartAlpha = 0.95,
			EndAlpha = 0.0,
			Duration = 1.1,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "VigilanteBoStaffSlamRing",
			FilePath = VIG_VFX_PKG .. "VigilanteSpinRing",
			GroupName = "FX_Terrain_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.55,
			Green = 0.95,
			Blue = 0.8,
			PostRotateScaleY = 0.5,
			StartScale = 0.65,
			EndScale = 1.35,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.30,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "VigilanteBoStaffSlamFx",
			FilePath = VIG_VFX_PKG .. "T_Flare_1",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.6,
			Green = 1.0,
			Blue = 0.85,
			StartScale = 0.45,
			EndScale = 1.0,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.24,
			TimeModifierFraction = 0.0,
			CreateAnimations = {
				{ Name = "VigilanteBoStaffSlamRing" },
				{ Name = "VigilanteBoStaffGroundCracks" },
			},
		},
		{
			Name = "VigilanteBoStaffChargedSlamRing",
			InheritFrom = "VigilanteBoStaffSlamRing",
			StartScale = 0.9,
			EndScale = 1.85,
			Duration = 0.38,
		},
		{
			Name = "VigilanteBoStaffChargedSlamFx",
			InheritFrom = "VigilanteBoStaffSlamFx",
			StartScale = 0.65,
			EndScale = 1.45,
			Duration = 0.32,
			CreateAnimations = {
				{ Name = "VigilanteBoStaffChargedSlamRing" },
				{ Name = "VigilanteBoStaffGroundCracks" },
			},
		},

		-- Chakrams: 8-frame spinning chakram loop & impact flash
		{
			Name = "VigilanteChakramProjFx",
			FilePath = VIG_VFX_PKG .. "VigilanteChakram\\VigilanteChakram",
			GroupName = "FX_Standing",
			ColorFromOwner = "Ignore",
			StartFrame = 1,
			EndFrame = 8,
			NumFrames = 8,
			PlaySpeed = 30.0,
			Scale = 0.55,
			Loop = true,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "VigilanteChakramHeavyFx",
			InheritFrom = "VigilanteChakramProjFx",
			Scale = 0.8,
		},
		{
			Name = "VigilanteChakramImpactFx",
			FilePath = VIG_VFX_PKG .. "T_Flare_8",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.6,
			Green = 0.95,
			Blue = 1.0,
			StartScale = 0.35,
			EndScale = 0.75,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.18,
			TimeModifierFraction = 0.0,
		},

		-- Bomb Bow: arrows, lobbed bomb, and explosive detonations
		{
			Name = "VigilanteBowArrowFx",
			FilePath = VIG_VFX_PKG .. "VigilanteBowArrow",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.75,
			Green = 0.95,
			Blue = 1.0,
			Scale = 0.6,
			Loop = true,
			Duration = 0.25,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "VigilanteBowChargedArrowFx",
			InheritFrom = "VigilanteBowArrowFx",
			Red = 1.0,
			Green = 0.88,
			Blue = 0.45,
			Scale = 0.9,
		},
		{
			Name = "VigilanteBowBombFx",
			FilePath = VIG_VFX_PKG .. "VigilanteBowBomb",
			GroupName = "FX_Standing",
			ColorFromOwner = "Ignore",
			Scale = 0.45,
			Loop = true,
			Duration = 0.3,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "VigilanteBowBombCracks",
			FilePath = VIG_VFX_PKG .. "T_GroundCracks6",
			GroupName = "FX_Terrain_Dark",
			ColorFromOwner = "Ignore",
			PostRotateScaleY = 0.5,
			Scale = 0.9,
			StartAlpha = 0.95,
			EndAlpha = 0.0,
			Duration = 1.1,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "VigilanteBowBombRingFx",
			FilePath = VIG_VFX_PKG .. "T_Ring_25",
			GroupName = "FX_Terrain_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 1.0,
			Green = 0.6,
			Blue = 0.2,
			PostRotateScaleY = 0.5,
			StartScale = 0.4,
			EndScale = 1.25,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.32,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "VigilanteBowBombExplodeFx",
			FilePath = VIG_VFX_PKG .. "T_Flare_24",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 1.0,
			Green = 0.7,
			Blue = 0.25,
			StartScale = 0.5,
			EndScale = 1.25,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.28,
			TimeModifierFraction = 0.0,
			CreateAnimations = {
				{ Name = "VigilanteBowBombRingFx" },
				{ Name = "VigilanteBowBombCracks" },
			},
		},
		{
			Name = "VigilanteBowVolleyRingFx",
			InheritFrom = "VigilanteBowBombRingFx",
			StartScale = 0.55,
			EndScale = 1.65,
			Duration = 0.38,
		},
		{
			Name = "VigilanteBowVolleyExplodeFx",
			InheritFrom = "VigilanteBowBombExplodeFx",
			StartScale = 0.7,
			EndScale = 1.6,
			Duration = 0.34,
			CreateAnimations = {
				{ Name = "VigilanteBowVolleyRingFx" },
				{ Name = "VigilanteBowBombCracks" },
			},
		},
	}

	for _, anim in ipairs(vfxAnimations) do
		table.insert(data.Animations, anim)
	end
end)

local daggerAnimFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "Model", "Hero_Melinoe_Dagger_Animation.sjson")
sjson.hook(daggerAnimFile, function(data)
	for _, set in ipairs(VIGILANTE_ANIM_SETS) do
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
			GrannyModel = "Vigilante_Mesh",
			GrannyAnimation = set.idle,
			GrannyAnimationSpeed = 1.0,
			Loop = true,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Run",
			GrannyModel = "Vigilante_Mesh",
			GrannyAnimation = set.run,
			GrannyAnimationSpeed = 1.0,
			Loop = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Dash",
			GrannyModel = "Vigilante_Mesh",
			GrannyAnimation = set.dash,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Attack1",
			GrannyModel = "Vigilante_Mesh",
			GrannyAnimation = set.attack1,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Attack2",
			GrannyModel = "Vigilante_Mesh",
			GrannyAnimation = set.attack2,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Attack3",
			GrannyModel = "Vigilante_Mesh",
			GrannyAnimation = set.attack3,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Attack4",
			GrannyModel = "Vigilante_Mesh",
			GrannyAnimation = set.attack4,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_SpecialCharge",
			GrannyModel = "Vigilante_Mesh",
			GrannyAnimation = set.specialCharge,
			GrannyAnimationSpeed = 1.0,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Special",
			GrannyModel = "Vigilante_Mesh",
			GrannyAnimation = set.special,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Interact",
			GrannyModel = "Vigilante_Mesh",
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
	for _, set in ipairs(VIGILANTE_ANIM_SETS) do
		table.insert(data.Animations, {
			Name = set.prefix .. "_KitModel",
			GrannyModel = set.mesh,
		})
	end
	for _, anim in ipairs(data.Animations) do
		if anim.Name == "WeaponDaggerFloatingIdle" then
			anim.ExtraGrannyAnimations = anim.ExtraGrannyAnimations or {}
			for _, set in ipairs(VIGILANTE_ANIM_SETS) do
				table.insert(anim.ExtraGrannyAnimations, { Name = set.prefix .. "_KitModel" })
			end
			break
		end
	end
end)
