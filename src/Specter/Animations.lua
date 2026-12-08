---@meta _
---@diagnostic disable: lowercase-global

local SPECTER_ANIM_SETS = {
	{
		prefix = "Specter_ArcaneOrb_Player",
		mesh = "Specter_ArcaneOrb_Mesh",
		attachBones = { "hand.r" },
		idle = "Specter_ArcaneOrb_Idle_C_00",
		run = "Specter_ArcaneOrb_Move_C_00",
		dash = "Specter_Base_SwingPullIn_C_00",
		attack1 = "Specter_ArcaneOrb_Attack01_C_00",
		attack2 = "Specter_ArcaneOrb_Attack02_C_00",
		attack3 = "Specter_ArcaneOrb_Attack01_C_00",
		attackEx = "Specter_ArcaneOrb_Attack02_C_00",
		specialCharge = "Specter_Base_LaserStart_C_00",
		special = "Specter_ArcaneOrb_Secondary_C_00",
		interact = "Specter_ArcaneOrb_OpenDoor_C_00",
	},
	{
		prefix = "Specter_Claws_Player",
		mesh = "Specter_Claws_Mesh",
		attachBones = { "hand.r", "hand.l" },
		attachMeshes = {
			["hand.r"] = "Specter_Claws_Mesh",
			["hand.l"] = "Specter_Claws_L_Mesh",
		},
		idle = "Specter_Claws_Idle_C_00",
		run = "Specter_Claws_Move_C_00",
		dash = "Specter_Base_SwingPullIn_C_00",
		attack1 = "Specter_Claws_Attack01_C_00",
		attack2 = "Specter_Claws_Attack02_C_00",
		attack3 = "Specter_Claws_Attack03_C_00",
		attackEx = "Specter_Claws_Attack04_C_00",
		specialCharge = "Specter_Claws_Secondary_C_00",
		special = "Specter_Claws_SecondaryNew_C_00",
		interact = "Specter_Claws_OpenDoor_C_00",
	},
	{
		prefix = "Specter_Scythe_Player",
		mesh = "Specter_Scythe_Mesh",
		attachBones = { "hand.r" },
		idle = "Specter_Scythe_Idle_C_00",
		run = "Specter_Scythe_Move_C_00",
		dash = "Specter_Base_SwingPullIn_C_00",
		attack1 = "Specter_Scythe_Attack01_C_00",
		attack2 = "Specter_Scythe_Attack02_C_00",
		attack3 = "Specter_Scythe_Attack03_C_00",
		attackEx = "Specter_Scythe_Attack03_C_00",
		specialCharge = "Specter_Base_LaserStart_C_00",
		special = "Specter_Scythe_Secondary_C_00",
		interact = "Specter_Scythe_OpenDoor_C_00",
	},
	{
		prefix = "Specter_ArcaneBlade_Player",
		mesh = "Specter_ArcaneBlade_Mesh",
		attachBones = { "hand.r", "hand.l" },
		idle = "Specter_ArcaneBlade_Idle_C_00",
		run = "Specter_ArcaneBlade_Move_C_00",
		dash = "Specter_Base_SwingPullIn_C_00",
		attack1 = "Specter_ArcaneBlade_Attack01_C_00",
		attack2 = "Specter_ArcaneBlade_Attack02_C_00",
		attack3 = "Specter_ArcaneBlade_Attack01_C_00",
		attackEx = "Specter_ArcaneBlade_Attack02_C_00",
		specialCharge = "Specter_Base_LaserStart_C_00",
		special = "Specter_Base_SwingThrow_C_00",
		interact = "Specter_ArcaneBlade_OpenDoor_C_00",
	},
}

local guiBoonsFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "GUI_Boons_VFX.sjson")
sjson.hook(guiBoonsFile, function(data)
	local icons = {
		{ Name = "SpecterIcon_ArcaneOrb", FilePath = "JarlUlsfark-SWORNConstructs_SpecterWeapons\\SpecterWeaponIcons\\T_ArcaneOrbIcon_Base" },
		{ Name = "SpecterIcon_Claws", FilePath = "JarlUlsfark-SWORNConstructs_SpecterWeapons\\SpecterWeaponIcons\\T_ClawsIcon_Base" },
		{ Name = "SpecterIcon_Scythe", FilePath = "JarlUlsfark-SWORNConstructs_SpecterWeapons\\SpecterWeaponIcons\\T_ScytheIcon_Base" },
		{ Name = "SpecterIcon_ArcaneBlade", FilePath = "JarlUlsfark-SWORNConstructs_SpecterWeapons\\SpecterWeaponIcons\\T_ArcaneBladeIcon_Base" },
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
local SPEC_VFX_PKG = "JarlUlsfark-SWORNConstructs_SpecterWeapons\\SpecterAttackVFX\\"
sjson.hook(vfxFile, function(data)
	local vfxAnimations = {
		-- Arcane Orb: 8-frame pulsing orb projectiles, piercing pulse & arcane nova
		{
			Name = "SpecterOrbProjFx",
			FilePath = SPEC_VFX_PKG .. "SpecterOrb\\SpecterOrb",
			GroupName = "FX_Standing_Add",
			ColorFromOwner = "Ignore",
			StartFrame = 1,
			EndFrame = 8,
			NumFrames = 8,
			PlaySpeed = 24.0,
			Scale = 0.52,
			Loop = true,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "SpecterOrbPulseFx",
			InheritFrom = "SpecterOrbProjFx",
			Scale = 0.85,
		},
		{
			Name = "SpecterOrbImpactFx",
			FilePath = SPEC_VFX_PKG .. "T_Flare_1",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.68,
			Green = 0.55,
			Blue = 1.0,
			StartScale = 0.35,
			EndScale = 0.85,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.20,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "SpecterOrbNovaRingFx",
			FilePath = SPEC_VFX_PKG .. "T_Ring_15",
			GroupName = "FX_Terrain_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.62,
			Green = 0.48,
			Blue = 1.0,
			PostRotateScaleY = 0.52,
			StartScale = 0.5,
			EndScale = 1.45,
			StartAlpha = 0.95,
			EndAlpha = 0.0,
			Duration = 0.32,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "SpecterOrbNovaFx",
			FilePath = SPEC_VFX_PKG .. "SpecterOrbNova",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.68,
			Green = 0.52,
			Blue = 1.0,
			PostRotateScaleY = 0.55,
			StartScale = 0.65,
			EndScale = 1.35,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.28,
			TimeModifierFraction = 0.0,
			CreateAnimations = {
				{ Name = "SpecterOrbNovaRingFx" },
			},
		},

		-- Spectral Claws: triple curved slashes, dash lunge & jagged heavy bursts
		{
			Name = "SpecterClawSlashFx",
			FilePath = SPEC_VFX_PKG .. "SpecterClawRend",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.55,
			Green = 0.88,
			Blue = 1.0,
			PostRotateScaleY = 0.65,
			StartScale = 0.85,
			EndScale = 1.05,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.16,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "SpecterClawLungeFx",
			InheritFrom = "SpecterClawSlashFx",
			Red = 0.72,
			Green = 0.65,
			Blue = 1.0,
			StartScale = 1.05,
			EndScale = 1.25,
			Loop = true,
			Duration = 0.24,
		},
		{
			Name = "SpecterClawImpactFx",
			FilePath = SPEC_VFX_PKG .. "T_Impact_17",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.6,
			Green = 0.9,
			Blue = 1.0,
			StartScale = 0.4,
			EndScale = 0.95,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.18,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "SpecterClawGroundCracks",
			FilePath = SPEC_VFX_PKG .. "T_GroundCracks6",
			GroupName = "FX_Terrain_Dark",
			ColorFromOwner = "Ignore",
			PostRotateScaleY = 0.52,
			Scale = 1.0,
			StartAlpha = 0.9,
			EndAlpha = 0.0,
			Duration = 1.1,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "SpecterClawBurstFx",
			FilePath = SPEC_VFX_PKG .. "SpecterClawBurst",
			GroupName = "FX_Terrain_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.58,
			Green = 0.86,
			Blue = 1.0,
			PostRotateScaleY = 0.55,
			StartScale = 0.65,
			EndScale = 1.35,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.28,
			TimeModifierFraction = 0.0,
			CreateAnimations = {
				{ Name = "SpecterClawGroundCracks" },
			},
		},
		{
			Name = "SpecterClawBurstExFx",
			InheritFrom = "SpecterClawBurstFx",
			StartScale = 0.9,
			EndScale = 1.85,
			Duration = 0.36,
		},

		-- Spirit Scythe: wide crescent reaping arcs, waves & execution detonations
		{
			Name = "SpecterScytheSlashFx",
			FilePath = SPEC_VFX_PKG .. "SpecterScytheCrescent",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.52,
			Green = 0.95,
			Blue = 0.82,
			PostRotateScaleY = 0.65,
			StartScale = 1.05,
			EndScale = 1.25,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.22,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "SpecterScytheWaveFx",
			InheritFrom = "SpecterScytheSlashFx",
			StartScale = 1.15,
			EndScale = 1.35,
			Loop = true,
			Duration = 0.26,
		},
		{
			Name = "SpecterScytheImpactFx",
			FilePath = SPEC_VFX_PKG .. "T_Impact_18",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.55,
			Green = 1.0,
			Blue = 0.85,
			StartScale = 0.45,
			EndScale = 1.0,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.20,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "SpecterScytheExecuteRingFx",
			FilePath = SPEC_VFX_PKG .. "T_Ring_30",
			GroupName = "FX_Terrain_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.45,
			Green = 0.95,
			Blue = 0.8,
			PostRotateScaleY = 0.52,
			StartScale = 0.7,
			EndScale = 1.55,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.32,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "SpecterScytheExecuteFx",
			FilePath = SPEC_VFX_PKG .. "SpecterScytheCrescent",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.48,
			Green = 0.98,
			Blue = 0.82,
			PostRotateScaleY = 0.55,
			StartScale = 1.0,
			EndScale = 1.5,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.30,
			TimeModifierFraction = 0.0,
			CreateAnimations = {
				{ Name = "SpecterScytheExecuteRingFx" },
				{ Name = "SpecterClawGroundCracks" },
			},
		},
		{
			Name = "SpecterScytheExecuteExFx",
			InheritFrom = "SpecterScytheExecuteFx",
			StartScale = 1.25,
			EndScale = 1.95,
			Duration = 0.38,
		},

		-- Arcane Blades: spectral thrown daggers & impact sparks
		{
			Name = "SpecterArcaneBladeFx",
			FilePath = SPEC_VFX_PKG .. "SpecterArcaneBlade",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.72,
			Green = 0.62,
			Blue = 1.0,
			Scale = 0.65,
			Loop = true,
			Duration = 0.25,
			TimeModifierFraction = 0.0,
		},
		{
			Name = "SpecterBladeImpactFx",
			FilePath = SPEC_VFX_PKG .. "T_Flare_26",
			GroupName = "FX_Standing_Add",
			AddColor = true,
			ColorFromOwner = "Ignore",
			Red = 0.75,
			Green = 0.65,
			Blue = 1.0,
			StartScale = 0.35,
			EndScale = 0.8,
			StartAlpha = 1.0,
			EndAlpha = 0.0,
			Duration = 0.16,
			TimeModifierFraction = 0.0,
		},
	}

	for _, anim in ipairs(vfxAnimations) do
		table.insert(data.Animations, anim)
	end
end)

local torchAnimFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "Model", "Hero_Melinoe_Torch_Animation.sjson")
sjson.hook(torchAnimFile, function(data)
	for _, set in ipairs(SPECTER_ANIM_SETS) do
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
			GrannyModel = "Specter_Mesh",
			GrannyAnimation = set.idle,
			GrannyAnimationSpeed = 1.0,
			Loop = true,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Run",
			GrannyModel = "Specter_Mesh",
			GrannyAnimation = set.run,
			GrannyAnimationSpeed = 1.0,
			Loop = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Dash",
			GrannyModel = "Specter_Mesh",
			GrannyAnimation = set.dash,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Attack1",
			GrannyModel = "Specter_Mesh",
			GrannyAnimation = set.attack1,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Attack2",
			GrannyModel = "Specter_Mesh",
			GrannyAnimation = set.attack2,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Attack3",
			GrannyModel = "Specter_Mesh",
			GrannyAnimation = set.attack3,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_AttackEx",
			GrannyModel = "Specter_Mesh",
			GrannyAnimation = set.attackEx,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_SpecialCharge",
			GrannyModel = "Specter_Mesh",
			GrannyAnimation = set.specialCharge,
			GrannyAnimationSpeed = 1.0,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Special",
			GrannyModel = "Specter_Mesh",
			GrannyAnimation = set.special,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachments,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Interact",
			GrannyModel = "Specter_Mesh",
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
	for _, set in ipairs(SPECTER_ANIM_SETS) do
		table.insert(data.Animations, {
			Name = set.prefix .. "_KitModel",
			GrannyModel = set.mesh,
		})
	end
	for _, anim in ipairs(data.Animations) do
		if anim.Name == "WeaponTorchFloatingIdle" then
			anim.ExtraGrannyAnimations = anim.ExtraGrannyAnimations or {}
			for _, set in ipairs(SPECTER_ANIM_SETS) do
				table.insert(anim.ExtraGrannyAnimations, { Name = set.prefix .. "_KitModel" })
			end
			break
		end
	end
end)
