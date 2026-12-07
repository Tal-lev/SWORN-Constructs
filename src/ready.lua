---@meta _
-- globals we define are private to our plugin!
---@diagnostic disable: lowercase-global

local function ensure_granny_assets()
	local src_dir = _PLUGIN.plugins_data_mod_folder_path
	if not src_dir then return end

	local dst_dir = rom.path.combine(rom.paths.Content(), "GR2", "_Optimized")
	local files = { "Monk.gpk", "Monk.sdb", "Monk_MagicStaff.gpk", "Monk_MagicStaff.sdb" }

	for _, filename in ipairs(files) do
		local dst_path = rom.path.combine(dst_dir, filename)
		local existing = io.open(dst_path, "rb")
		if existing then
			existing:close()
		else
			local src_path = rom.path.combine(src_dir, filename)
			local src_file = io.open(src_path, "rb")
			if src_file then
				local content = src_file:read("*a")
				src_file:close()
				local dst_file = io.open(dst_path, "wb")
				if dst_file then
					dst_file:write(content)
					dst_file:close()
				end
			end
		end
	end
end

ensure_granny_assets()

local MONK_ANIM_SWAPS = {
	["MelinoeIdle"] = "Monk_Player_Idle",
	["Melinoe_Staff_Idle"] = "Monk_Player_Idle",
	["MelinoeStart"] = "Monk_Player_Run",
	["Melinoe_Staff_Run_Start"] = "Monk_Player_Run",
	["MelinoeRun"] = "Monk_Player_Run",
	["Melinoe_Staff_Run_FireLoop"] = "Monk_Player_Run",
	["MelinoeSprint"] = "Monk_Player_Run",
	["Melinoe_Staff_Sprint_FireLoop"] = "Monk_Player_Run",
	["MelinoeStop"] = "Monk_Player_Idle",
	["Melinoe_Staff_Run_End"] = "Monk_Player_Idle",
	["MelinoeDashStart"] = "Monk_Player_Run",
	["Melinoe_Staff_Dash_Start"] = "Monk_Player_Run",
	["MelinoeDash"] = "Monk_Player_Run",
	["Melinoe_Staff_Dash_Fire"] = "Monk_Player_Run",
	["Melinoe_Staff_Attack1_Start"] = "Monk_Player_Idle",
	["Melinoe_Staff_Attack1_Fire"] = "Monk_Player_Attack1",
	["Melinoe_Staff_Attack1_End"] = "Monk_Player_Idle",
	["Melinoe_Staff_Attack2_Start"] = "Monk_Player_Idle",
	["Melinoe_Staff_Attack2_Fire"] = "Monk_Player_Attack2",
	["Melinoe_Staff_Attack2_End"] = "Monk_Player_Idle",
	["Melinoe_Staff_Attack3_Start"] = "Monk_Player_Idle",
	["Melinoe_Staff_Attack3_Fire"] = "Monk_Player_Attack1",
	["Melinoe_Staff_Attack3_End"] = "Monk_Player_Idle",
	["Melinoe_Staff_AttackDash1_Start"] = "Monk_Player_Idle",
	["Melinoe_Staff_AttackDash1_Fire"] = "Monk_Player_Attack1",
	["Melinoe_Staff_AttackDash1_End"] = "Monk_Player_Idle",
	["Melinoe_Staff_AttackEx1_Start"] = "Monk_Player_SpecialCharge",
	["Melinoe_Staff_AttackEx1_Start_Fast"] = "Monk_Player_SpecialCharge",
	["Melinoe_Staff_AttackEx1_StartLoop"] = "Monk_Player_SpecialCharge",
	["Melinoe_Staff_AttackEx1_Fire"] = "Monk_Player_SpecialSlam",
	["Melinoe_Staff_AttackEx1_End"] = "Monk_Player_Idle",
	["Melinoe_Staff_Special1_Start"] = "Monk_Player_SpecialCharge",
	["Melinoe_Staff_Special1_StartLoop"] = "Monk_Player_SpecialCharge",
	["Melinoe_Staff_Special1_Fire"] = "Monk_Player_SpecialSlam",
	["Melinoe_Staff_SpecialEx1_Fire"] = "Monk_Player_SpecialSlam",
	["Melinoe_Staff_Special1_End"] = "Monk_Player_Idle",
	["Melinoe_Staff_SpecialEx1_End"] = "Monk_Player_Idle",
	["Melinoe_Cast_Start"] = "Monk_Player_SpecialCharge",
	["Melinoe_Staff_Cast_Start"] = "Monk_Player_SpecialCharge",
	["Melinoe_Cast_StartLoop"] = "Monk_Player_SpecialCharge",
	["Melinoe_Staff_Cast_StartLoop"] = "Monk_Player_SpecialCharge",
	["Melinoe_Cast_Fire"] = "Monk_Player_SpecialSlam",
	["Melinoe_Staff_Cast_Fire"] = "Monk_Player_SpecialSlam",
	["Melinoe_Cast_Fire_Quick"] = "Monk_Player_SpecialSlam",
	["Melinoe_Staff_Cast_Fire_Quick"] = "Monk_Player_SpecialSlam",
	["Melinoe_Cast_End"] = "Monk_Player_Idle",
	["Melinoe_Staff_Cast_End"] = "Monk_Player_Idle",
	["Melinoe_CrossCast_Start"] = "Monk_Player_SpecialSlam",
	["Melinoe_Staff_CrossCast_Start"] = "Monk_Player_SpecialSlam",
	["Melinoe_ForwardCast_Unequip"] = "Monk_Player_Idle",
	["Melinoe_Staff_ForwardCast_Unequip"] = "Monk_Player_Idle",
	["MelinoeInteract"] = "Monk_Player_Interact",
	["MelinoeInteractWeaponless"] = "Monk_Player_Interact",
	["Melinoe_Staff_Interact"] = "Monk_Player_Interact",
	["Melinoe_Staff_InteractUnequip"] = "Monk_Player_Interact",
	["Melinoe_InteractToEquip"] = "Monk_Player_Interact",
	["MelinoeBoonPreInteract"] = "Monk_Player_Interact",
	["MelinoeBoonInteract"] = "Monk_Player_Interact",
	["MelinoeBoonInteractLoop"] = "Monk_Player_Idle",
	["MelinoeBoonInteractPowerUp"] = "Monk_Player_Interact",
	["MelinoeBoonInteractPowerUpCancellable"] = "Monk_Player_Interact",
	["MelinoeIdlePostInteract"] = "Monk_Player_Idle",
	["MelinoeSpellCharge"] = "Monk_Player_SpecialCharge",
	["MelinoeSpellMovingCharge"] = "Monk_Player_SpecialCharge",
	["MelinoeSpellFire"] = "Monk_Player_SpecialSlam",
	["MelinoeSpellFireHold"] = "Monk_Player_SpecialCharge",
	["MelinoeSpellFireHoldFrame"] = "Monk_Player_SpecialCharge",
	["MelinoeSpellFireCancellable"] = "Monk_Player_SpecialSlam",
	["MelinoeSpellMovingFire"] = "Monk_Player_SpecialSlam",
	["MelinoeSpellFireReturn"] = "Monk_Player_Idle",
	["MelinoeSpellMovingReturnToIdle"] = "Monk_Player_Idle",
	["MelinoeSpellStanding"] = "Monk_Player_Idle",
}

local function load_monk_packages()
	game.LoadPackages({ Names = { "Monk_Base_Albedo", "Monk_MagicStaff_Albedo" } })
end

function game.SetupMonkAspect()
	if not game.CurrentRun or not game.CurrentRun.Hero or not game.CurrentRun.Hero.ObjectId then
		return
	end
	load_monk_packages()
	local heroId = game.CurrentRun.Hero.ObjectId
	game.SetThingProperty({ Property = "GrannyModel", Value = "Monk_Mesh", DestinationId = heroId })
	for fromAnim, toAnim in pairs(MONK_ANIM_SWAPS) do
		game.SwapAnimation({ Name = fromAnim, DestinationName = toAnim })
	end
	game.SetAnimation({ Name = "Monk_Player_Idle", DestinationId = heroId })
end

function game.EndMonkAspect()
	for fromAnim, _ in pairs(MONK_ANIM_SWAPS) do
		game.SwapAnimation({ Name = fromAnim, Reverse = true })
	end
	if game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId then
		local heroId = game.CurrentRun.Hero.ObjectId
		game.SetThingProperty({ Property = "GrannyModel", Value = "Melinoe_Mesh", DestinationId = heroId })
		game.HandleWeaponAnimSwaps()
		game.SetAnimation({ Name = "MelinoeIdle", DestinationId = heroId })
	end
end

-- Register the Monk Staff aspect trait
local monkAspectData = {
	Name = "StaffMonkAspect",
	InheritFrom = { "WeaponEnchantmentTrait" },
	IsWeaponEnchantment = true,
	InfoBackingAnimation = "WeaponSlotBase",
	Slot = "Aspect",
	HideInHUD = true,
	HideInRunHistory = true,
	Icon = "Hammer_Staff_40",
	RequiredWeapon = "WeaponStaffSwing",
	WeaponKitGrannyModel = "Monk_MagicStaff_Mesh",
	ReplacementGrannyModels = {
		WeaponStaff_Mesh = "Monk_MagicStaff_Mesh",
	},
	SetupFunction = {
		Threaded = true,
		Name = "SetupMonkAspect",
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
		"MonkAspectStatDisplay1",
	},
	FlavorText = "StaffMonkAspect_FlavorText",
}

if game.TraitSetData and game.TraitSetData.Aspects then
	game.TraitSetData.Aspects.StaffMonkAspect = monkAspectData
end
if game.TraitData then
	game.TraitData.StaffMonkAspect = monkAspectData
end

-- Add StaffMonkAspect to the Staff aspect selection screen
if game.ScreenData and game.ScreenData.WeaponUpgradeScreen and game.ScreenData.WeaponUpgradeScreen.DisplayOrder then
	local staffOrder = game.ScreenData.WeaponUpgradeScreen.DisplayOrder.WeaponStaffSwing
	if staffOrder then
		local found = false
		for _, name in ipairs(staffOrder) do
			if name == "StaffMonkAspect" then
				found = true
				break
			end
		end
		if not found then
			table.insert(staffOrder, "StaffMonkAspect")
		end
	end
end

-- Load Monk packages when opening the Weapon Upgrade screen
modutil.mod.Path.Wrap("OpenWeaponUpgradeScreen", function(base, args)
	load_monk_packages()
	return base(args)
end)

-- Register StaffMonkAspect (1 Ash) and ranks 2-5 (1 Darkness each) in the Silver Pool Weapon Shop
if game.WeaponShopItemData then
	game.WeaponShopItemData.StaffMonkAspect = {
		Name = "StaffMonkAspect",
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
		local prevItem = (rank == 2) and "StaffMonkAspect" or ("StaffMonkAspect" .. (rank - 1))
		local itemName = "StaffMonkAspect" .. rank
		game.WeaponShopItemData[itemName] = {
			Name = itemName,
			WeaponName = "WeaponStaffSwing",
			HideAfterPurchased = (rank < 5),
			SkipAutoEquip = true,
			IconScale = 0.8,
			Graphic = "WeaponArt05",
			TraitUpgrade = "StaffMonkAspect",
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

if game.ScreenData and game.ScreenData.WeaponShop and game.ScreenData.WeaponShop.ItemCategories then
	for _, category in ipairs(game.ScreenData.WeaponShop.ItemCategories) do
		if category.Name == "WeaponShop_StaffUpgrades" then
			local shopItems = {
				"StaffMonkAspect",
				"StaffMonkAspect2",
				"StaffMonkAspect3",
				"StaffMonkAspect4",
				"StaffMonkAspect5",
			}
			for _, itemName in ipairs(shopItems) do
				table.insert(category, itemName)
			end
			break
		end
	end
end

-- Ensure Monk textures are loaded when entering rooms/maps if the aspect is active
modutil.mod.Path.Wrap("SetupMap", function(base, ...)
	load_monk_packages()
	return base(...)
end)

-- Re-apply Monk model/animations if starting a room or equipping with StaffMonkAspect
modutil.mod.Path.Wrap("EquipWeaponUpgrade", function(base, hero, args)
	local ret = base(hero, args)
	if game.HeroHasTrait("StaffMonkAspect") then
		game.SetupMonkAspect()
	end
	return ret
end)

-- Add Monk player animations and staff attachment to Hero_Melinoe_Staff_Animation.sjson
local staffAnimFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "Model", "Hero_Melinoe_Staff_Animation.sjson")
sjson.hook(staffAnimFile, function(data)
	local staffAttachment = {
		{
			Name = "Monk_Staff_Attachment",
			ToBone = "hand.r",
		},
	}

	table.insert(data.Animations, {
		Name = "Monk_Staff_Attachment",
		GrannyModel = "Monk_MagicStaff_Mesh",
		Loop = true,
	})
	table.insert(data.Animations, {
		Name = "Monk_Player_Idle",
		GrannyModel = "Monk_Mesh",
		GrannyAnimation = "Monk_Base_Idle_C_00",
		GrannyAnimationSpeed = 1.0,
		Loop = true,
		CancelOnOwnerMove = true,
		Enable3DShadow = true,
		Attachments = staffAttachment,
	})
	table.insert(data.Animations, {
		Name = "Monk_Player_Run",
		GrannyModel = "Monk_Mesh",
		GrannyAnimation = "Monk_Base_Move_C_00",
		GrannyAnimationSpeed = 1.0,
		Loop = true,
		Enable3DShadow = true,
		Attachments = staffAttachment,
	})
	table.insert(data.Animations, {
		Name = "Monk_Player_Attack1",
		GrannyModel = "Monk_Mesh",
		GrannyAnimation = "Monk_Base_Attack01_C_00",
		GrannyAnimationSpeed = 1.0,
		ChainTo = "Monk_Player_Idle",
		CancelOnOwnerMove = true,
		Enable3DShadow = true,
		Attachments = staffAttachment,
	})
	table.insert(data.Animations, {
		Name = "Monk_Player_Attack2",
		GrannyModel = "Monk_Mesh",
		GrannyAnimation = "Monk_Base_Attack02_C_00",
		GrannyAnimationSpeed = 1.0,
		ChainTo = "Monk_Player_Idle",
		CancelOnOwnerMove = true,
		Enable3DShadow = true,
		Attachments = staffAttachment,
	})
	table.insert(data.Animations, {
		Name = "Monk_Player_SpecialCharge",
		GrannyModel = "Monk_Mesh",
		GrannyAnimation = "Monk_Base_SecondaryCharge_C_00",
		GrannyAnimationSpeed = 1.0,
		Enable3DShadow = true,
		Attachments = staffAttachment,
	})
	table.insert(data.Animations, {
		Name = "Monk_Player_SpecialSlam",
		GrannyModel = "Monk_Mesh",
		GrannyAnimation = "Monk_Base_SecondarySlam_C_00",
		GrannyAnimationSpeed = 1.0,
		ChainTo = "Monk_Player_Idle",
		CancelOnOwnerMove = true,
		Enable3DShadow = true,
		Attachments = staffAttachment,
	})
	table.insert(data.Animations, {
		Name = "Monk_Player_Interact",
		GrannyModel = "Monk_Mesh",
		GrannyAnimation = "Monk_Chimes_DoorOpenChimes_C_00",
		GrannyAnimationSpeed = 1.0,
		ChainTo = "Monk_Player_Idle",
		CancelOnOwnerMove = true,
		Enable3DShadow = true,
		Attachments = staffAttachment,
	})
end)

-- Add Aspect display text to TraitText.en.sjson
local traitTextFile = rom.path.combine(rom.paths.Content(), "Game", "Text", "en", "TraitText.en.sjson")
sjson.hook(traitTextFile, function(data)
	table.insert(data.Texts, {
		Id = "StaffMonkAspect",
		InheritFrom = "BaseBoonMultiline",
		DisplayName = "Aspect of the Monk",
		Description = "Channel the form and magic staff of the Monk.",
	})
	table.insert(data.Texts, {
		Id = "MonkAspectStatDisplay1",
		InheritFrom = "BaseStatLine",
		DisplayName = "{!Icons.Bullet}{#PropertyFormat}Form:",
		Description = "{#UpgradeFormat}Monk",
	})
	table.insert(data.Texts, {
		Id = "StaffMonkAspect_Shop",
		InheritFrom = "StaffMonkAspect",
		DisplayName = "Witch's Staff, Aspect of the Monk",
		DisplayNameMaxLength = 50,
	})
	table.insert(data.Texts, {
		Id = "StaffMonkAspect_Upgrade",
		InheritFrom = "BaseBoon",
		DisplayName = "Aspect of the Monk {$TooltipData.AspectRarityText}",
		DisplayNameMaxLength = 50,
	})
	table.insert(data.Texts, {
		Id = "StaffMonkAspect_FlavorText",
		DisplayName = "A heavy-hitting mystic from another realm lends his form and staff.",
	})
end)
