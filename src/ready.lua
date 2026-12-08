---@meta _
-- globals we define are private to our plugin!
---@diagnostic disable: lowercase-global

local function ensure_granny_assets()
	local src_dir = _PLUGIN.plugins_data_mod_folder_path
	if not src_dir then return end

	local dst_dir = rom.path.combine(rom.paths.Content(), "GR2", "_Optimized")
	local files = {
		"Monk.gpk", "Monk.sdb",
		"Monk_MagicStaff.gpk", "Monk_MagicStaff.sdb",
		"Monk_Tome.gpk", "Monk_Tome.sdb",
		"Monk_Chimes.gpk", "Monk_Chimes.sdb",
		"Monk_Mace.gpk", "Monk_Mace.sdb",
		"AxeThrower.gpk", "AxeThrower.sdb",
		"MajorAxeThrower.gpk", "MajorAxeThrower.sdb",
		"Boar.gpk", "Boar.sdb",
		"MajorBoar.gpk", "MajorBoar.sdb",
		"HammerMob.gpk", "HammerMob.sdb",
		"MajorHammerMob.gpk", "MajorHammerMob.sdb",
		"Mortoad.gpk", "Mortoad.sdb",
		"MajorMortoad.gpk", "MajorMortoad.sdb",
		"Snake.gpk", "Snake.sdb",
	}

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

local MONK_ANIM_TARGETS = {
	["MelinoeIdle"] = "_Idle",
	["Melinoe_Staff_Idle"] = "_Idle",
	["MelinoeStart"] = "_Run",
	["Melinoe_Staff_Run_Start"] = "_Run",
	["MelinoeRun"] = "_Run",
	["Melinoe_Staff_Run_FireLoop"] = "_Run",
	["MelinoeSprint"] = "_Run",
	["Melinoe_Staff_Sprint_FireLoop"] = "_Run",
	["MelinoeStop"] = "_Idle",
	["Melinoe_Staff_Run_End"] = "_Idle",
	["MelinoeDashStart"] = "_Run",
	["Melinoe_Staff_Dash_Start"] = "_Run",
	["MelinoeDash"] = "_Run",
	["Melinoe_Staff_Dash_Fire"] = "_Run",
	["Melinoe_Staff_Attack1_Start"] = "_Idle",
	["Melinoe_Staff_Attack1_Fire"] = "_Attack1",
	["Melinoe_Staff_Attack1_End"] = "_Idle",
	["Melinoe_Staff_Attack2_Start"] = "_Idle",
	["Melinoe_Staff_Attack2_Fire"] = "_Attack2",
	["Melinoe_Staff_Attack2_End"] = "_Idle",
	["Melinoe_Staff_Attack3_Start"] = "_Idle",
	["Melinoe_Staff_Attack3_Fire"] = "_Attack3",
	["Melinoe_Staff_Attack3_End"] = "_Idle",
	["Melinoe_Staff_AttackDash1_Start"] = "_Idle",
	["Melinoe_Staff_AttackDash1_Fire"] = "_Attack1",
	["Melinoe_Staff_AttackDash1_End"] = "_Idle",
	["Melinoe_Staff_AttackEx1_Start"] = "_SpecialCharge",
	["Melinoe_Staff_AttackEx1_Start_Fast"] = "_SpecialCharge",
	["Melinoe_Staff_AttackEx1_StartLoop"] = "_SpecialCharge",
	["Melinoe_Staff_AttackEx1_Fire"] = "_SpecialSlam",
	["Melinoe_Staff_AttackEx1_End"] = "_Idle",
	["Melinoe_Staff_Special1_Start"] = "_SpecialCharge",
	["Melinoe_Staff_Special1_StartLoop"] = "_SpecialCharge",
	["Melinoe_Staff_Special1_Fire"] = "_SpecialSlam",
	["Melinoe_Staff_SpecialEx1_Fire"] = "_SpecialSlam",
	["Melinoe_Staff_Special1_End"] = "_Idle",
	["Melinoe_Staff_SpecialEx1_End"] = "_Idle",
	["Melinoe_Cast_Start"] = "_SpecialCharge",
	["Melinoe_Staff_Cast_Start"] = "_SpecialCharge",
	["Melinoe_Cast_StartLoop"] = "_SpecialCharge",
	["Melinoe_Staff_Cast_StartLoop"] = "_SpecialCharge",
	["Melinoe_Cast_Fire"] = "_SpecialSlam",
	["Melinoe_Staff_Cast_Fire"] = "_SpecialSlam",
	["Melinoe_Cast_Fire_Quick"] = "_SpecialSlam",
	["Melinoe_Staff_Cast_Fire_Quick"] = "_SpecialSlam",
	["Melinoe_Cast_End"] = "_Idle",
	["Melinoe_Staff_Cast_End"] = "_Idle",
	["Melinoe_CrossCast_Start"] = "_SpecialSlam",
	["Melinoe_Staff_CrossCast_Start"] = "_SpecialSlam",
	["Melinoe_ForwardCast_Unequip"] = "_Idle",
	["Melinoe_Staff_ForwardCast_Unequip"] = "_Idle",
	["MelinoeInteract"] = "_Interact",
	["MelinoeInteractWeaponless"] = "_Interact",
	["Melinoe_Staff_Interact"] = "_Interact",
	["Melinoe_Staff_InteractUnequip"] = "_Interact",
	["Melinoe_InteractToEquip"] = "_Interact",
	["MelinoeBoonPreInteract"] = "_Interact",
	["MelinoeBoonInteract"] = "_Interact",
	["MelinoeBoonInteractLoop"] = "_Idle",
	["MelinoeBoonInteractPowerUp"] = "_Interact",
	["MelinoeBoonInteractPowerUpCancellable"] = "_Interact",
	["MelinoeIdlePostInteract"] = "_Idle",
	["MelinoeDeathReEnter"] = "_Idle",
	["MelinoeDeathReEnterHeadUp"] = "_Idle",
	["MelinoeDeathReEnterToIdle"] = "_Idle",
	["MelinoeDeathReEnterToIdleCancelable"] = "_Idle",
	["Melinoe_DeathHover_Start"] = "_Idle",
	["MelinoeCrossCastAnticReverse"] = "_Idle",
	["MelinoeEquip"] = "_Interact",
	["Melinoe_Drop_Exit_Start"] = "_SpecialCharge",
	["Melinoe_Drop_Exit_FireLoop"] = "_SpecialCharge",
	["Melinoe_Drop_Exit_End"] = "_Idle",
	["Melinoe_Drop_Entrance_Fire"] = "_SpecialSlam",
	["Melinoe_Drop_Entrance_Fire_NoEquip"] = "_SpecialSlam",
	["Melinoe_HeroLanding"] = "_Idle",
	["Melinoe_Combat_Return_ReEnter"] = "_Idle",
	["Melinoe_Witchcraft_Start"] = "_SpecialCharge",
	["Melinoe_Witchcraft_End"] = "_Idle",
	["MelinoeSpellCharge"] = "_SpecialCharge",
	["MelinoeSpellMovingCharge"] = "_SpecialCharge",
	["MelinoeSpellFire"] = "_SpecialSlam",
	["MelinoeSpellFireHold"] = "_SpecialCharge",
	["MelinoeSpellFireHoldFrame"] = "_SpecialCharge",
	["MelinoeSpellFireCancellable"] = "_SpecialSlam",
	["MelinoeSpellMovingFire"] = "_SpecialSlam",
	["MelinoeSpellFireReturn"] = "_Idle",
	["MelinoeSpellMovingReturnToIdle"] = "_Idle",
	["MelinoeSpellStanding"] = "_Idle",
}

local ASPECT_TO_PREFIX = {
	StaffMonkAspect = "Monk_Player",
	StaffMonkTomeAspect = "Monk_Tome_Player",
	StaffMonkChimesAspect = "Monk_Chimes_Player",
	StaffMonkMaceAspect = "Monk_Mace_Player",
}

local function load_monk_packages()
	game.LoadPackages({
		Names = {
			"JarlUlsfark-SWORNConstructs_MonkWeapons",
			"JarlUlsfark-SWORNConstructs_EnemyVFX",
			"Monk_Base_Albedo",
			"Monk_MagicStaff_Albedo",
			"Monk_Tome_Albedo",
			"Monk_Chimes_Albedo",
			"Monk_Mace_Albedo",
			"AxeThrower_Albedo",
			"SwornMajorAxeThrower_Tex",
			"Boar_Albedo",
			"SwornMajorBoar_Tex",
			"HammerMob_Albedo",
			"SwornMajorHammerMob_Tex",
			"Mortoad_Albedo",
			"SwornMajorMortoad_Tex",
			"Snake_Albedo",
		},
	})
end

local function setup_monk_variant(prefix)
	if not game.CurrentRun or not game.CurrentRun.Hero or not game.CurrentRun.Hero.ObjectId then
		return
	end
	load_monk_packages()
	local heroId = game.CurrentRun.Hero.ObjectId
	game.SetThingProperty({ Property = "GrannyModel", Value = "Monk_Mesh", DestinationId = heroId })
	for fromAnim, suffix in pairs(MONK_ANIM_TARGETS) do
		game.SwapAnimation({ Name = fromAnim, DestinationName = prefix .. suffix })
	end
	game.SetAnimation({ Name = prefix .. "_Idle", DestinationId = heroId })
end

function game.SetupMonkAspect()
	setup_monk_variant("Monk_Player")
end

function game.SetupMonkTomeAspect()
	setup_monk_variant("Monk_Tome_Player")
end

function game.SetupMonkChimesAspect()
	setup_monk_variant("Monk_Chimes_Player")
end

function game.SetupMonkMaceAspect()
	setup_monk_variant("Monk_Mace_Player")
end

function game.EndMonkAspect()
	for fromAnim, _ in pairs(MONK_ANIM_TARGETS) do
		game.SwapAnimation({ Name = fromAnim, Reverse = true })
	end
	if game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId then
		local heroId = game.CurrentRun.Hero.ObjectId
		game.SetThingProperty({ Property = "GrannyModel", Value = "Melinoe_Mesh", DestinationId = heroId })
		game.HandleWeaponAnimSwaps()
		game.SetAnimation({ Name = "MelinoeIdle", DestinationId = heroId })
	end
end

local function apply_active_monk_variant()
	if not game.CurrentRun or not game.CurrentRun.Hero then
		return
	end
	for aspectName, prefix in pairs(ASPECT_TO_PREFIX) do
		if game.HeroHasTrait(aspectName) then
			setup_monk_variant(prefix)
			break
		end
	end
end

modutil.mod.Path.Wrap("OpenWeaponUpgradeScreen", function(base, args)
	load_monk_packages()
	return base(args)
end)

modutil.mod.Path.Wrap("OpenWeaponShopScreen", function(base, args)
	load_monk_packages()
	return base(args)
end)

modutil.mod.Path.Wrap("SetupMap", function(base, ...)
	load_monk_packages()
	return base(...)
end)

modutil.mod.Path.Wrap("StartNewRun", function(base, prevRun, args)
	local run = base(prevRun, args)
	if run and run.Hero and run.Hero.Weapons and run.Hero.Weapons.WeaponStaffSwing then
		local lastAspect = game.GameState and game.GameState.LastWeaponUpgradeName and game.GameState.LastWeaponUpgradeName.WeaponStaffSwing
		if lastAspect and ASPECT_TO_PREFIX[lastAspect] and not game.HeroHasTrait(lastAspect) then
			local numRanks = game.GetWeaponUpgradeLevel(lastAspect)
			local rarity = game.TraitRarityData.WeaponRarityUpgradeOrder[numRanks]
			game.AddTraitToHero({
				SkipNewTraitHighlight = true,
				SkipUIUpdate = true,
				TraitName = lastAspect,
				Rarity = rarity,
			})
			if game.WeaponData and game.WeaponData.WeaponStaffSwing and game.WeaponData.WeaponStaffSwing.DummyTraitName then
				game.RemoveTrait(run.Hero, game.WeaponData.WeaponStaffSwing.DummyTraitName)
			end
		end
	end
	return run
end)

modutil.mod.Path.Wrap("EquipWeaponUpgrade", function(base, hero, args)
	local ret = base(hero, args)
	apply_active_monk_variant()
	return ret
end)

modutil.mod.Path.Wrap("SetupHeroObject", function(base, room, applyLuaUpgrades)
	local ret = base(room, applyLuaUpgrades)
	apply_active_monk_variant()
	return ret
end)

modutil.mod.Path.Wrap("HandleWeaponAnimSwaps", function(base, ...)
	local ret = base(...)
	apply_active_monk_variant()
	return ret
end)
