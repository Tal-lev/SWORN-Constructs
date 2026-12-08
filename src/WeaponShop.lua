---@meta _
---@diagnostic disable: lowercase-global

local MONK_SHOP_ASPECTS = {
	"StaffMonkAspect",
	"StaffMonkTomeAspect",
	"StaffMonkChimesAspect",
	"StaffMonkMaceAspect",
}

local VIGILANTE_SHOP_ASPECTS = {
	"DaggerVigilanteSwordAspect",
	"DaggerVigilanteBoStaffAspect",
	"DaggerVigilanteChakramsAspect",
	"DaggerVigilanteBowAspect",
}

local ROOK_SHOP_ASPECTS = {
	"AxeRookHalberdAspect",
	"AxeRookGauntletsAspect",
	"AxeRookGreatHammerAspect",
	"AxeRookHandCannonAspect",
}

local SPECTER_SHOP_ASPECTS = {
	"TorchSpecterArcaneOrbAspect",
	"TorchSpecterClawsAspect",
	"TorchSpecterScytheAspect",
	"TorchSpecterArcaneBladeAspect",
}

local function add_aspect_shop_entries(shopEntries, aspectList, weaponName, upgradeVoiceLines)
	for _, aspectName in ipairs(aspectList) do
		shopEntries[aspectName] = {
			Name = aspectName,
			WeaponName = weaponName,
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
				WeaponName = weaponName,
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
				PreRevealGlobalVoiceLines = upgradeVoiceLines,
			}
		end
	end
end

if game.WeaponShopItemData then
	local shopEntries = {}
	add_aspect_shop_entries(shopEntries, MONK_SHOP_ASPECTS, "WeaponStaffSwing", "StaffAspectUpgradedVoiceLines")
	add_aspect_shop_entries(shopEntries, VIGILANTE_SHOP_ASPECTS, "WeaponDagger", "DaggerAspectUpgradedVoiceLines")
	add_aspect_shop_entries(shopEntries, ROOK_SHOP_ASPECTS, "WeaponAxe", "AxeAspectUpgradedVoiceLines")
	add_aspect_shop_entries(shopEntries, SPECTER_SHOP_ASPECTS, "WeaponTorch", "TorchAspectUpgradedVoiceLines")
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
		elseif category.Name == "WeaponShop_DaggerUpgrades" then
			for _, aspectName in ipairs(VIGILANTE_SHOP_ASPECTS) do
				table.insert(category, aspectName)
				for rank = 2, 5 do
					table.insert(category, aspectName .. rank)
				end
			end
		elseif category.Name == "WeaponShop_AxeUpgrades" then
			for _, aspectName in ipairs(ROOK_SHOP_ASPECTS) do
				table.insert(category, aspectName)
				for rank = 2, 5 do
					table.insert(category, aspectName .. rank)
				end
			end
		elseif category.Name == "WeaponShop_TorchUpgrades" then
			for _, aspectName in ipairs(SPECTER_SHOP_ASPECTS) do
				table.insert(category, aspectName)
				for rank = 2, 5 do
					table.insert(category, aspectName .. rank)
				end
			end
		end
	end
end
