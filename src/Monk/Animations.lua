---@meta _
---@diagnostic disable: lowercase-global

local MONK_ANIM_SETS = {
	{
		prefix = "Monk_Player",
		mesh = "Monk_MagicStaff_Mesh",
		idle = "Monk_Base_Idle_C_00",
		run = "Monk_Base_Move_C_00",
		attack1 = "Monk_Base_Attack01_C_00",
		attack2 = "Monk_Base_Attack02_C_00",
		attack3 = "Monk_Base_Attack01_C_00",
		specialCharge = "Monk_Base_SecondaryCharge_C_00",
		specialSlam = "Monk_Base_SecondarySlam_C_00",
		interact = "Monk_Base_SecondarySlam_C_00",
	},
	{
		prefix = "Monk_Tome_Player",
		mesh = "Monk_Tome_Mesh",
		idle = "Monk_Tome_Idle_C_00",
		run = "Monk_Tome_Move_C_00",
		attack1 = "Monk_Tome_Attack01_C_00",
		attack2 = "Monk_Tome_Attack02_C_00",
		attack3 = "Monk_Tome_Attack01_C_00",
		specialCharge = "Monk_Base_SecondaryCharge_C_00",
		specialSlam = "Monk_Tome_Secondary_C_00",
		interact = "Monk_Tome_OpenDoorTome_C_00",
	},
	{
		prefix = "Monk_Chimes_Player",
		mesh = "Monk_Chimes_Mesh",
		idle = "Monk_Chimes_Idle_C_00",
		run = "Monk_Chimes_Move_C_00",
		attack1 = "Monk_Chimes_Attack01_C_00",
		attack2 = "Monk_Chimes_Attack02_C_00",
		attack3 = "Monk_Chimes_Attack03_C_00",
		specialCharge = "Monk_Base_SecondaryCharge_C_00",
		specialSlam = "Monk_Chimes_Secondary_C_00",
		interact = "Monk_Chimes_DoorOpenChimes_C_00",
	},
	{
		prefix = "Monk_Mace_Player",
		mesh = "Monk_Mace_Mesh",
		idle = "Monk_Mace_Idle_C_00",
		run = "Monk_Mace_Move_C_00",
		attack1 = "Monk_Mace_Attack01_C_00",
		attack2 = "Monk_Mace_Attack02_C_00",
		attack3 = "Monk_Mace_Attack03_C_00",
		specialCharge = "Monk_Base_SecondaryCharge_C_00",
		specialSlam = "Monk_Mace_Secondary_C_00",
		interact = "Monk_Base_SecondarySlam_C_00",
	},
}

local guiBoonsFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "GUI_Boons_VFX.sjson")
sjson.hook(guiBoonsFile, function(data)
	local icons = {
		{ Name = "MonkIcon_MagicStaff", FilePath = "JarlUlsfark-SWORNConstructs_MonkWeapons\\MonkWeaponIcons\\T_MagicStaffIcon_Base" },
		{ Name = "MonkIcon_Tome", FilePath = "JarlUlsfark-SWORNConstructs_MonkWeapons\\MonkWeaponIcons\\T_TomeIcon_Base" },
		{ Name = "MonkIcon_Chimes", FilePath = "JarlUlsfark-SWORNConstructs_MonkWeapons\\MonkWeaponIcons\\T_ChimesIcon_Base" },
		{ Name = "MonkIcon_Mace", FilePath = "JarlUlsfark-SWORNConstructs_MonkWeapons\\MonkWeaponIcons\\T_MaceIcon_Base" },
	}
	for _, icon in ipairs(icons) do
		table.insert(data.Animations, {
			Name = icon.Name,
			InheritFrom = "BoonIcon",
			FilePath = icon.FilePath,
		})
	end
end)

local staffAnimFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "Model", "Hero_Melinoe_Staff_Animation.sjson")
sjson.hook(staffAnimFile, function(data)
	for _, set in ipairs(MONK_ANIM_SETS) do
		local attachName = set.prefix .. "_WeaponAttachment"
		local attachment = {
			{
				Name = attachName,
				ToBone = "hand.r",
			},
		}
		local idleName = set.prefix .. "_Idle"

		table.insert(data.Animations, {
			Name = attachName,
			GrannyModel = set.mesh,
			Loop = true,
		})
		table.insert(data.Animations, {
			Name = idleName,
			GrannyModel = "Monk_Mesh",
			GrannyAnimation = set.idle,
			GrannyAnimationSpeed = 1.0,
			Loop = true,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachment,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Run",
			GrannyModel = "Monk_Mesh",
			GrannyAnimation = set.run,
			GrannyAnimationSpeed = 1.0,
			Loop = true,
			Enable3DShadow = true,
			Attachments = attachment,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Attack1",
			GrannyModel = "Monk_Mesh",
			GrannyAnimation = set.attack1,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachment,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Attack2",
			GrannyModel = "Monk_Mesh",
			GrannyAnimation = set.attack2,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachment,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Attack3",
			GrannyModel = "Monk_Mesh",
			GrannyAnimation = set.attack3,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachment,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_SpecialCharge",
			GrannyModel = "Monk_Mesh",
			GrannyAnimation = set.specialCharge,
			GrannyAnimationSpeed = 1.0,
			Enable3DShadow = true,
			Attachments = attachment,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_SpecialSlam",
			GrannyModel = "Monk_Mesh",
			GrannyAnimation = set.specialSlam,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachment,
		})
		table.insert(data.Animations, {
			Name = set.prefix .. "_Interact",
			GrannyModel = "Monk_Mesh",
			GrannyAnimation = set.interact,
			GrannyAnimationSpeed = 1.0,
			ChainTo = idleName,
			CancelOnOwnerMove = true,
			Enable3DShadow = true,
			Attachments = attachment,
		})
	end
end)
