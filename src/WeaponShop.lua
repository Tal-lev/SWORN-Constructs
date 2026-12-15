---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- WeaponShop Tab & Aspect Registration for WeaponSworn (All 16 SWORN Aspects)
-- =============================================================================

local SWORN_SHOP_ASPECTS = {
	"StaffMonkAspect",
	"StaffMonkTomeAspect",
	"StaffMonkChimesAspect",
	"StaffMonkMaceAspect",
	"DaggerVigilanteSwordAspect",
	"DaggerVigilanteBoStaffAspect",
	"DaggerVigilanteChakramsAspect",
	"DaggerVigilanteBowAspect",
	"AxeRookHalberdAspect",
	"AxeRookGauntletsAspect",
	"AxeRookGreatHammerAspect",
	"AxeRookHandCannonAspect",
	"TorchSpecterArcaneOrbAspect",
	"TorchSpecterClawsAspect",
	"TorchSpecterScytheAspect",
	"TorchSpecterArcaneBladeAspect",
}

local SWORN_ASPECT_SET = {}
for _, name in ipairs(SWORN_SHOP_ASPECTS) do
	SWORN_ASPECT_SET[name] = true
end

local SWORN_ASPECT_COSTS = {
	-- Monk
	StaffMonkTomeAspect = { MetaCardPointsCommon = 1 },
	StaffMonkChimesAspect = { MetaCardPointsCommon = 2 },
	StaffMonkMaceAspect = { MetaCardPointsCommon = 2 },
	-- Vigilante
	DaggerVigilanteSwordAspect = { MetaCardPointsCommon = 2 },
	DaggerVigilanteBoStaffAspect = { MetaCardPointsCommon = 2 },
	DaggerVigilanteChakramsAspect = { MetaCardPointsCommon = 3 },
	DaggerVigilanteBowAspect = { MetaCardPointsCommon = 3 },
	-- Rook
	AxeRookHalberdAspect = { MetaCardPointsCommon = 2 },
	AxeRookGauntletsAspect = { MetaCardPointsCommon = 3 },
	AxeRookGreatHammerAspect = { MetaCardPointsCommon = 3 },
	AxeRookHandCannonAspect = { MetaCardPointsCommon = 4 },
	-- Specter
	TorchSpecterArcaneOrbAspect = { MetaCardPointsCommon = 2 },
	TorchSpecterClawsAspect = { MetaCardPointsCommon = 3 },
	TorchSpecterScytheAspect = { MetaCardPointsCommon = 3 },
	TorchSpecterArcaneBladeAspect = { MetaCardPointsCommon = 4 },
}

local function add_sworn_aspect_shop_entries(shopEntries)
	for _, aspectName in ipairs(SWORN_SHOP_ASPECTS) do
		local traitData = game.TraitData and game.TraitData[aspectName]
		local iconName = (traitData and traitData.Icon) or "WeaponArt05"
		local isFreeDefault = (aspectName == "StaffMonkAspect")

		if not isFreeDefault then
			shopEntries[aspectName] = {
				Name = aspectName,
				WeaponName = "WeaponSworn",
				HideAfterPurchased = true,
				IconScale = 0.8,
				Graphic = iconName,
				UnlockTextId = "WeaponShopAspectUnlock",
				Cost = SWORN_ASPECT_COSTS[aspectName] or { MetaCardPointsCommon = 2 },
				GameStateRequirements = {
					{
						FunctionName = "SwornIsWeaponUnlocked",
					},
				},
			}
		end

		for rank = 2, 5 do
			local prevItem = (rank == 2) and aspectName or (aspectName .. (rank - 1))
			local itemName = aspectName .. rank
			local reqs
			if isFreeDefault and rank == 2 then
				reqs = {
					{
						FunctionName = "SwornIsWeaponUnlocked",
					},
				}
			else
				reqs = {
					{
						PathTrue = { "GameState", "WeaponsUnlocked", prevItem },
					},
				}
			end

			shopEntries[itemName] = {
				Name = itemName,
				WeaponName = "WeaponSworn",
				HideAfterPurchased = (rank < 5),
				SkipAutoEquip = true,
				IconScale = 0.8,
				Graphic = iconName,
				TraitUpgrade = aspectName,
				Cost = {
					Mixer6Common = 1,
				},
				GameStateRequirements = reqs,
				PreRevealGlobalVoiceLines = "StaffAspectUpgradedVoiceLines",
			}
		end
	end
end

if game.WeaponShopItemData then
	local shopEntries = {}
	add_sworn_aspect_shop_entries(shopEntries)
	game.OverwriteTableKeys(game.WeaponShopItemData, shopEntries)
end

local function is_sworn_shop_item(itemName)
	if SWORN_ASPECT_SET[itemName] then
		return true
	end
	local baseName = string.match(itemName, "^(.+)[2-5]$")
	return baseName ~= nil and SWORN_ASPECT_SET[baseName] == true
end

if game.ScreenData and game.ScreenData.WeaponShop and game.ScreenData.WeaponShop.ItemCategories then
	local cats = game.ScreenData.WeaponShop.ItemCategories

	-- Strip any old SWORN entries from vanilla weapon tabs and avoid duplicates
	for i = #cats, 1, -1 do
		local category = cats[i]
		if category.Name == "WeaponShop_SwornUpgrades" then
			table.remove(cats, i)
		else
			for j = #category, 1, -1 do
				if is_sworn_shop_item(category[j]) then
					table.remove(category, j)
				end
			end
		end
	end

	local swornCategory = {
		Name = "WeaponShop_SwornUpgrades",
		Icon = "MonkIcon_MagicStaff",
		WeaponName = "WeaponSworn",
		GameStateRequirements = {
			{
				FunctionName = "SwornIsWeaponUnlocked",
			},
		},
	}

	for _, aspectName in ipairs(SWORN_SHOP_ASPECTS) do
		if aspectName ~= "StaffMonkAspect" then
			table.insert(swornCategory, aspectName)
		end
		for rank = 2, 5 do
			table.insert(swornCategory, aspectName .. rank)
		end
	end

	-- Insert right before WeaponShop_Tools (or at the end if Tools isn't found)
	local insertIdx = #cats + 1
	for i, category in ipairs(cats) do
		if category.Name == "WeaponShop_Tools" then
			insertIdx = i
			break
		end
	end
	table.insert(cats, insertIdx, swornCategory)

	-- Adjust CategorySpacingX so 9 tabs fit cleanly inside CategoryBacking without clipping
	if #cats >= 9 then
		game.ScreenData.WeaponShop.CategorySpacingX = 84
	end
end
