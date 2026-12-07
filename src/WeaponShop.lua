---@meta _
---@diagnostic disable: lowercase-global

local MONK_SHOP_ASPECTS = {
	"StaffMonkAspect",
	"StaffMonkTomeAspect",
	"StaffMonkChimesAspect",
	"StaffMonkMaceAspect",
}

if game.WeaponShopItemData then
	local shopEntries = {}
	for _, aspectName in ipairs(MONK_SHOP_ASPECTS) do
		shopEntries[aspectName] = {
			Name = aspectName,
			WeaponName = "WeaponStaffSwing",
			HideAfterPurchased = true,
			IconScale = 0.8,
			Graphic = "WeaponArt05",
			UnlockTextId = "WeaponShopAspectUnlock",
			Cost = {
				MetaCardPointsCommon = 1,
			},
			GameStateRequirements = {
				{
					PathTrue = { "GameState", "WorldUpgrades", "WorldUpgradeWeaponUpgradeSystem" },
				},
			},
		}

		for rank = 2, 5 do
			local prevItem = (rank == 2) and aspectName or (aspectName .. (rank - 1))
			local itemName = aspectName .. rank
			shopEntries[itemName] = {
				Name = itemName,
				WeaponName = "WeaponStaffSwing",
				HideAfterPurchased = (rank < 5),
				SkipAutoEquip = true,
				IconScale = 0.8,
				Graphic = "WeaponArt05",
				TraitUpgrade = aspectName,
				Cost = {
					Mixer6Common = 1,
				},
				GameStateRequirements = {
					{
						PathTrue = { "GameState", "WeaponsUnlocked", prevItem },
					},
				},
				PreRevealGlobalVoiceLines = "StaffAspectUpgradedVoiceLines",
			}
		end
	end

	game.OverwriteTableKeys(game.WeaponShopItemData, shopEntries)
end

if game.ScreenData and game.ScreenData.WeaponShop and game.ScreenData.WeaponShop.ItemCategories then
	for _, category in ipairs(game.ScreenData.WeaponShop.ItemCategories) do
		if category.Name == "WeaponShop_StaffUpgrades" then
			for _, aspectName in ipairs(MONK_SHOP_ASPECTS) do
				table.insert(category, aspectName)
				for rank = 2, 5 do
					table.insert(category, aspectName .. rank)
				end
			end
			break
		end
	end
end
