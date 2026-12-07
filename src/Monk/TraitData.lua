---@meta _
---@diagnostic disable: lowercase-global

local MONK_ASPECTS = {
	{
		name = "StaffMonkAspect",
		mesh = "Monk_MagicStaff_Mesh",
		icon = "MonkIcon_MagicStaff",
		setup = "SetupMonkAspect",
		statLine = "MonkAspectStatDisplay1",
	},
	{
		name = "StaffMonkTomeAspect",
		mesh = "Monk_Tome_Mesh",
		icon = "MonkIcon_Tome",
		setup = "SetupMonkTomeAspect",
		statLine = "MonkTomeAspectStatDisplay1",
	},
	{
		name = "StaffMonkChimesAspect",
		mesh = "Monk_Chimes_Mesh",
		icon = "MonkIcon_Chimes",
		setup = "SetupMonkChimesAspect",
		statLine = "MonkChimesAspectStatDisplay1",
	},
	{
		name = "StaffMonkMaceAspect",
		mesh = "Monk_Mace_Mesh",
		icon = "MonkIcon_Mace",
		setup = "SetupMonkMaceAspect",
		statLine = "MonkMaceAspectStatDisplay1",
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
