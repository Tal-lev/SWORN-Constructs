---@meta _
-- globals we define are private to our plugin!
---@diagnostic disable: lowercase-global

local function build_sworn_anim_targets(dashSuffix, specialSuffix)
	local targets = {
		-- Locomotion & Base Idle/Run/GetHit
		["MelinoeIdle"] = "_Idle",
		["MelinoeActionIdle"] = "_Idle",
		["Melinoe_Staff_Idle"] = "_Idle",
		["MelinoeStart"] = "_Run",
		["Melinoe_Staff_Run_Start"] = "_Run",
		["MelinoeRun"] = "_Run",
		["Melinoe_Staff_Run_FireLoop"] = "_Run",
		["MelinoeSprint"] = "_Run",
		["Melinoe_Staff_Sprint_FireLoop"] = "_Run",
		["MelinoeStop"] = "_Idle",
		["Melinoe_Staff_Run_End"] = "_Idle",
		["MelinoeDashStart"] = dashSuffix,
		["Melinoe_Staff_Dash_Start"] = dashSuffix,
		["MelinoeDash"] = dashSuffix,
		["Melinoe_Staff_Dash_Fire"] = dashSuffix,
		["MelinoeGetHit"] = "_Idle",
		["Melinoe_GetHit_LastStand"] = "_Idle",
		["Melinoe_Staff_GetHit"] = "_Idle",
		["Melinoe_Staff_GetHit_LastStand"] = "_Idle",
		-- WeaponSworn Attack / Dash / Special States (Start = windup, Fire = mid-swing / slam contact)
		["Sworn_Attack1_Start"] = "_Attack1_Start",
		["Sworn_Attack1_Fire"] = "_Attack1_Fire",
		["Sworn_Attack1_End"] = "_Idle",
		["Sworn_Attack2_Start"] = "_Attack2_Start",
		["Sworn_Attack2_Fire"] = "_Attack2_Fire",
		["Sworn_Attack2_End"] = "_Idle",
		["Sworn_Attack3_Start"] = "_Attack3_Start",
		["Sworn_Attack3_Fire"] = "_Attack3_Fire",
		["Sworn_Attack3_End"] = "_Idle",
		["Sworn_Attack4_Start"] = "_Attack4_Start",
		["Sworn_Attack4_Fire"] = "_Attack4_Fire",
		["Sworn_Attack4_End"] = "_Idle",
		["Sworn_Attack5_Start"] = "_Attack5_Start",
		["Sworn_Attack5_Fire"] = "_Attack5_Fire",
		["Sworn_Attack5_End"] = "_Idle",
		["Sworn_AttackDash_Start"] = "_AttackDash_Start",
		["Sworn_AttackDash_Fire"] = "_AttackDash_Fire",
		["Sworn_AttackDash_End"] = "_Idle",
		["Sworn_AttackEx_Start"] = "_AttackEx_Start",
		["Sworn_AttackEx_Fire"] = "_AttackEx_Fire",
		["Sworn_AttackEx_End"] = "_Idle",
		["Sworn_Special_Start"] = "_Special_Start",
		["Sworn_Special_StartLoop"] = "_Special_StartLoop",
		["Sworn_Special_Fire"] = "_Special_Fire",
		["Sworn_Special_End"] = "_Idle",
		["Sworn_Special2_Start"] = "_Special2_Start",
		["Sworn_Special2_Fire"] = "_Special2_Fire",
		["Sworn_Special2_End"] = "_Idle",
		["Sworn_SpecialEx_Start"] = "_SpecialEx_Start",
		["Sworn_SpecialEx_Fire"] = "_SpecialEx_Fire",
		["Sworn_SpecialEx_End"] = "_Idle",
		-- Cast & Spells
		["Melinoe_Cast_Start"] = "_SpecialCharge",
		["Melinoe_Staff_Cast_Start"] = "_SpecialCharge",
		["Melinoe_Cast_StartLoop"] = "_SpecialCharge",
		["Melinoe_Staff_Cast_StartLoop"] = "_SpecialCharge",
		["Melinoe_Cast_Fire"] = specialSuffix,
		["Melinoe_Staff_Cast_Fire"] = specialSuffix,
		["Melinoe_Cast_Fire_Quick"] = specialSuffix,
		["Melinoe_Staff_Cast_Fire_Quick"] = specialSuffix,
		["Melinoe_Cast_End"] = "_Idle",
		["Melinoe_Staff_Cast_End"] = "_Idle",
		["Melinoe_CrossCast_Start"] = specialSuffix,
		["Melinoe_Staff_CrossCast_Start"] = specialSuffix,
		["Melinoe_ForwardCast_Unequip"] = "_Idle",
		["Melinoe_Staff_ForwardCast_Unequip"] = "_Idle",
		-- Interactions & Transitions
		["MelinoeInteract"] = "_Interact",
		["MelinoeInteractWeaponless"] = "_Interact",
		["Melinoe_Staff_Interact"] = "_Interact",
		["Melinoe_Staff_InteractUnequip"] = "_Interact",
		["Melinoe_Staff_Equip"] = "_Interact",
		["Melinoe_Staff_Unequip"] = "_Idle",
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
		["Melinoe_Drop_Entrance_Fire"] = specialSuffix,
		["Melinoe_Drop_Entrance_Fire_NoEquip"] = specialSuffix,
		["Melinoe_HeroLanding"] = "_Idle",
		["Melinoe_Combat_Return_ReEnter"] = "_Idle",
		["Melinoe_Witchcraft_Start"] = "_SpecialCharge",
		["Melinoe_Witchcraft_End"] = "_Idle",
		["MelinoeSpellCharge"] = "_SpecialCharge",
		["MelinoeSpellMovingCharge"] = "_SpecialCharge",
		["MelinoeSpellFire"] = specialSuffix,
		["MelinoeSpellFireHold"] = "_SpecialCharge",
		["MelinoeSpellFireHoldFrame"] = "_SpecialCharge",
		["MelinoeSpellFireCancellable"] = specialSuffix,
		["MelinoeSpellMovingFire"] = specialSuffix,
		["MelinoeSpellFireReturn"] = "_Idle",
		["MelinoeSpellMovingReturnToIdle"] = "_Idle",
		["MelinoeSpellStanding"] = "_Idle",
	}
	return targets
end

local MONK_ANIM_TARGETS = build_sworn_anim_targets("_Run", "_SpecialSlam")

local ASPECT_TO_PREFIX = {
	StaffMonkAspect = "Monk_Player",
	StaffMonkTomeAspect = "Monk_Tome_Player",
	StaffMonkChimesAspect = "Monk_Chimes_Player",
	StaffMonkMaceAspect = "Monk_Mace_Player",
}




local SWORN_ASPECTS = {}
local function register_sworn_aspects(prefixMap, modelName, targetTable, heroClass)
	for aspectName, prefix in pairs(prefixMap) do
		SWORN_ASPECTS[aspectName] = {
			name = aspectName,
			prefix = prefix,
			model = modelName,
			targets = targetTable,
			heroClass = heroClass,
		}
	end
end
register_sworn_aspects(ASPECT_TO_PREFIX, "Monk_Mesh", MONK_ANIM_TARGETS, "Monk")

local swornAudioBankLoaded = false
local function ensure_sworn_audio_bank_loaded()
	if swornAudioBankLoaded then
		return
	end
	if rom and rom.audio and rom.audio.load_bank and _PLUGIN and _PLUGIN.plugins_data_mod_folder_path then
		local bankPath = rom.path.combine(_PLUGIN.plugins_data_mod_folder_path, "Audio\\SwornWeaponsAudio.bank")
		local ok = pcall(rom.audio.load_bank, bankPath)
		if ok then
			swornAudioBankLoaded = true
		end
	end
end
-- Note: Do not call rom.audio.load_bank during InitLua (before AudioManager initializes FMOD).
-- Bank loading happens inside AudioStateInit / apply_sworn_spec once FMOD is ready.

local function get_sworn_class_sounds(heroClass)
	local a = game.SwornAudio or {}
	return {
		DamagedSound = a.Monk_Hurt,
		FrozenSound = a.Monk_Hurt,
		ChokingSound = a.Monk_Hurt,
		UnFrozenSound = a.Monk_Exertion_Light,
	}
end

local activeSworn = nil
local isApplyingSworn = false
local pendingWeaponKitName = nil
local isSelectingAspect = false
local packagesLoadedRoom = nil

local function get_current_room_key()
	if game.CurrentRun and game.CurrentRun.CurrentRoom and game.CurrentRun.CurrentRoom.Name then
		return game.CurrentRun.CurrentRoom.Name
	end
	return "__hub"
end

local function load_monk_packages()
	game.LoadPackages({
		Names = {
			"Sworn_Pedestal_Albedo",
			"Sworn_MotifBook_Albedo",
			"Sworn_CrystalTurret_Albedo",
			"JarlUlsfark-SWORNConstructs_MonkWeapons",
			"JarlUlsfark-SWORNConstructs_MonkSpells",
			"JarlUlsfark-SWORNConstructs_BiomeWirralForest",
			"JarlUlsfark-SWORNConstructs_BossGawain",
			"JarlUlsfark-SWORNConstructs_BossLadyKay",
			"JarlUlsfark-SWORNConstructs_Challenges",
			"JarlUlsfark-SWORNConstructs_DreamDiveBiomeIcons",
			"Monk_Base_Albedo",
			"Monk_Paladin_Albedo",
			"Monk_Tempest_Albedo",
			"Monk_Arachne_Albedos",
			"Monk_MagicStaff_Albedo",
			"Monk_Tome_Albedo",
			"Monk_Chimes_Albedo",
			"Monk_Mace_Albedo",
		},
	})
end

local function ensure_monk_packages_loaded(force)
	local roomKey = get_current_room_key()
	if not force and packagesLoadedRoom == roomKey then
		return
	end
	load_monk_packages()
	packagesLoadedRoom = roomKey
end

local function restore_base_weapon_swaps()
	if not game.CurrentRun or not game.CurrentRun.Hero or not game.CurrentRun.Hero.Weapons then
		return
	end
	for weaponName, _ in pairs(game.CurrentRun.Hero.Weapons) do
		local weaponData = game.GetWeaponData(game.CurrentRun.Hero, weaponName)
		if weaponData ~= nil and weaponData.SwapAnimations ~= nil then
			for fromAnim, toAnim in pairs(weaponData.SwapAnimations) do
				game.SwapAnimation({ Name = fromAnim, DestinationName = toAnim })
			end
		end
	end
end

local function reverse_sworn_swaps(targets)
	if not targets then
		return
	end
	for fromAnim, _ in pairs(targets) do
		game.SwapAnimation({ Name = fromAnim, Reverse = true })
	end
end

local function is_other_custom_hero_active()
	if not game.HeroHasTrait then
		return false
	end
	return game.HeroHasTrait("ChronosAspect") or game.HeroHasTrait("NemesisAspect")
end

local SWORN_ASPECT_PRIMARY_WEAPON = {
	StaffMonkTomeAspect = "WeaponSwornTome",
}

local SWORN_ASPECT_SPECIAL_WEAPON = {
	StaffMonkTomeAspect = "WeaponSwornAnywhereSpecial",
}

local function scrub_stale_sworn_aspect_property_changes()
	local pcl = game.SessionState and game.SessionState.PropertyChangeList
	if not pcl then
		return
	end
	local function is_stale_aspect(parentName)
		return parentName ~= nil and SWORN_ASPECTS[parentName] ~= nil and not (game.HeroHasTrait and game.HeroHasTrait(parentName))
	end
	local function prune_list(arr)
		if type(arr) ~= "table" then
			return
		end
		for i = #arr, 1, -1 do
			if arr[i] and is_stale_aspect(arr[i].ParentTraitName) then
				table.remove(arr, i)
			end
		end
	end
	for _, propMap in pairs(pcl.WeaponChanges or {}) do
		for _, arr in pairs(propMap or {}) do
			prune_list(arr)
		end
	end
	for _, propMap in pairs(pcl.ProjectileChanges or {}) do
		for _, arr in pairs(propMap or {}) do
			prune_list(arr)
		end
	end
	for _, effMap in pairs(pcl.EffectChanges or {}) do
		for _, propMap in pairs(effMap or {}) do
			for _, arr in pairs(propMap or {}) do
				prune_list(arr)
			end
		end
	end
end

local function sync_sworn_subweapon_swaps(heroId, targetPrimary, targetSpecial)
	if not heroId or not game.IdExists({ Id = heroId }) then
		return
	end
	scrub_stale_sworn_aspect_property_changes()

	local hero = game.CurrentRun and game.CurrentRun.Hero
	local mapEquipped = game.MapState and game.MapState.EquippedWeapons
	local hasSwornBase = hero and hero.Weapons and hero.Weapons["WeaponSworn"] == true
	local didSwap = false

	if targetPrimary == "WeaponSwornTome" then
		-- Equip and swap ONLY for StaffMonkTomeAspect
		if game.EquipWeapon and not (mapEquipped and mapEquipped["WeaponSwornTome"]) then
			game.EquipWeapon({ Name = "WeaponSwornTome", DestinationId = heroId, LoadPackages = false })
			didSwap = true
		end
		if game.SwapWeapon and (not mapEquipped or mapEquipped["WeaponSworn"]) then
			game.SwapWeapon({ Name = "WeaponSworn", SwapWeaponName = "WeaponSwornTome", DestinationId = heroId, StompOriginalWeapon = true })
			didSwap = true
		end
		if mapEquipped then
			mapEquipped["WeaponSworn"] = nil
			mapEquipped["WeaponSwornTome"] = true
		end
	else
		-- For Mace, Magic Staff, Chimes, or unequipping SWORN: unconditionally strip Tome weapons!
		local hadTome = mapEquipped and mapEquipped["WeaponSwornTome"]
		if hadTome and hasSwornBase and not mapEquipped["WeaponSworn"] and game.SwapWeapon then
			game.SwapWeapon({ Name = "WeaponSwornTome", SwapWeaponName = targetPrimary, DestinationId = heroId, StompOriginalWeapon = true })
			didSwap = true
		end
		if game.UnequipWeapon then
			game.UnequipWeapon({ Name = "WeaponSwornTome", DestinationId = heroId, UnloadPackages = false })
		end
		if mapEquipped then
			mapEquipped["WeaponSwornTome"] = nil
		end
		if hasSwornBase then
			if mapEquipped and not mapEquipped[targetPrimary] then
				if game.EquipWeapon then
					game.EquipWeapon({ Name = targetPrimary, DestinationId = heroId, LoadPackages = false })
				end
				mapEquipped[targetPrimary] = true
				didSwap = true
			end
			if hadTome then
				if game.ResetWeapon then
					game.ResetWeapon({ DestinationId = heroId, Name = targetPrimary })
					game.ResetWeapon({ DestinationId = heroId, Name = "WeaponSwornDash" })
				end
				if game.AddWeaponControl then
					game.AddWeaponControl({ DestinationId = heroId, Name = targetPrimary })
				end
				didSwap = true
			end
		end
	end

	if targetSpecial == "WeaponSwornAnywhereSpecial" then
		if game.EquipWeapon and not (mapEquipped and mapEquipped["WeaponSwornAnywhereSpecial"]) then
			game.EquipWeapon({ Name = "WeaponSwornAnywhereSpecial", DestinationId = heroId, LoadPackages = false })
			didSwap = true
		end
		if game.SwapWeapon and (not mapEquipped or mapEquipped["WeaponSwornSpecial"]) then
			game.SwapWeapon({ Name = "WeaponSwornSpecial", SwapWeaponName = "WeaponSwornAnywhereSpecial", DestinationId = heroId, StompOriginalWeapon = true })
			didSwap = true
		end
		if mapEquipped then
			mapEquipped["WeaponSwornSpecial"] = nil
			mapEquipped["WeaponSwornAnywhereSpecial"] = true
		end
	else
		local hadAnywhere = mapEquipped and mapEquipped["WeaponSwornAnywhereSpecial"]
		if hadAnywhere and hasSwornBase and not mapEquipped["WeaponSwornSpecial"] and game.SwapWeapon then
			game.SwapWeapon({ Name = "WeaponSwornAnywhereSpecial", SwapWeaponName = targetSpecial, DestinationId = heroId, StompOriginalWeapon = true })
			didSwap = true
		end
		if game.UnequipWeapon then
			game.UnequipWeapon({ Name = "WeaponSwornAnywhereSpecial", DestinationId = heroId, UnloadPackages = false })
		end
		if mapEquipped then
			mapEquipped["WeaponSwornAnywhereSpecial"] = nil
		end
		if hasSwornBase then
			if mapEquipped and not mapEquipped[targetSpecial] then
				if game.EquipWeapon then
					game.EquipWeapon({ Name = targetSpecial, DestinationId = heroId, LoadPackages = false })
				end
				mapEquipped[targetSpecial] = true
				didSwap = true
			end
			if hadAnywhere then
				if game.ResetWeapon then
					game.ResetWeapon({ DestinationId = heroId, Name = targetSpecial })
				end
				if game.AddWeaponControl then
					game.AddWeaponControl({ DestinationId = heroId, Name = targetSpecial })
				end
				didSwap = true
			end
		end
	end

	-- Re-apply Aspect/Boon/Hammer PropertyChanges whenever SwapWeapon/EquipWeapon changed an active weapon
	if didSwap and hasSwornBase and game.OrderAndApplyPropertyChanges and game.ToLookup then
		game.OrderAndApplyPropertyChanges(game.ToLookup({
			"WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4",
			"WeaponSwornCombo5", "WeaponSworn5", "WeaponSwornDash", "WeaponSwornTome",
			"WeaponSwornSpecial", "WeaponSwornSpecial2", "WeaponSwornAnywhereSpecial",
		}))
	end
end

local function apply_sworn_dash_mode(heroId, forceProps)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not heroId or not game.IdExists({ Id = heroId }) then
		return
	end
	local didUnequip = false
	if hero.Weapons and hero.Weapons["WeaponSprint"] then
		hero.SwornUnequippedSprint = true
		didUnequip = true
		if game.UnequipWeapon then
			game.UnequipWeapon({ Name = "WeaponSprint", DestinationId = heroId, UnloadPackages = false })
		end
		hero.Weapons["WeaponSprint"] = nil
		if game.MapState and game.MapState.EquippedWeapons then
			game.MapState.EquippedWeapons["WeaponSprint"] = nil
		end
	end
	if (forceProps or didUnequip) and game.SetWeaponProperty then
		-- Mirror Hades 1 RushWeapon (2 charges, no Sprint, no DashAttackQueue attack-disable effect)
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "ClipSize", Value = 2 })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "ChargeTime", Value = 0 })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "BlinkDuration", Value = 0.21 })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "BlinkEaseOut", Value = 0.8 })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "WeaponRange", Value = 300 })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "BlinkMaxRange", Value = 400 })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "BlockMoveInput", Value = true })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "SwapOnFire", Value = "null" })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "FullyAutomatic", Value = false })
		if game.SetEffectProperty then
			game.SetEffectProperty({ WeaponName = "WeaponBlink", EffectName = "DashAttackQueue", DestinationId = heroId, Property = "Active", Value = false })
		end
		if game.RunWeaponMethod then
			game.RunWeaponMethod({ Id = heroId, Weapon = "WeaponBlink", Method = "forceReload" })
		end
	end
end

local function restore_vanilla_dash_mode(heroId)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not heroId or not game.IdExists({ Id = heroId }) then
		return
	end
	if hero.SwornUnequippedSprint or (hero.Weapons and not hero.Weapons["WeaponSprint"]) then
		hero.SwornUnequippedSprint = nil
		hero.Weapons = hero.Weapons or {}
		hero.Weapons["WeaponSprint"] = true
		if game.EquipWeapon then
			game.EquipWeapon({ Name = "WeaponSprint", DestinationId = heroId })
		end
		if game.MapState and game.MapState.EquippedWeapons then
			game.MapState.EquippedWeapons["WeaponSprint"] = true
		end
		if game.SessionMapState and game.SessionMapState.WeaponsDisabled and game.SetWeaponProperty then
			game.SetWeaponProperty({ WeaponName = "WeaponSprint", DestinationId = heroId, Property = "Enabled", Value = false })
		end
	end
	if game.SetWeaponProperty then
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "ClipSize", Value = 1 })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "ChargeTime", Value = 0.05 })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "BlinkDuration", Value = 0.20 })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "BlinkEaseOut", Value = 0 })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "WeaponRange", Value = 320 })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "BlinkMaxRange", Value = 450 })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "BlockMoveInput", Value = false })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "SwapOnFire", Value = "WeaponSprint" })
		game.SetWeaponProperty({ WeaponName = "WeaponBlink", DestinationId = heroId, Property = "FullyAutomatic", Value = true })
		if game.SetEffectProperty then
			game.SetEffectProperty({ WeaponName = "WeaponBlink", EffectName = "DashAttackQueue", DestinationId = heroId, Property = "Active", Value = true })
		end
		if game.RunWeaponMethod then
			game.RunWeaponMethod({ Id = heroId, Weapon = "WeaponBlink", Method = "forceReload" })
		end
	end
end

local SWORN_CHARGE_INDICATOR_WEAPONS = {
	"WeaponSworn", "WeaponSwornBow", "WeaponSwornTome", "WeaponSworn5",
	"WeaponSwornSpecial", "WeaponSwornSpecial2", "WeaponSwornBlinkSpecial", "WeaponSwornAnywhereSpecial",
	"WeaponSwornSpellAim", "WeaponSwornSpellInstant",
}

local function clear_sworn_mana_indicator(specificWeapon)
	if not game.MapState then
		return
	end
	local list = specificWeapon and { specificWeapon } or SWORN_CHARGE_INDICATOR_WEAPONS
	for _, wn in ipairs(list) do
		if game.killWaitUntilThreads then
			game.killWaitUntilThreads(wn .. "IndicatorFire")
		end
		if game.MapState.ChargedManaWeapons then
			game.MapState.ChargedManaWeapons[wn] = nil
		end
	end
	if game.killTaggedThreads then
		game.killTaggedThreads("ManaChargeComplete")
	end
	if game.MapState.ShowManaChargeIndicator and game.ClearManaChargeIndicator then
		game.ClearManaChargeIndicator(specificWeapon or "WeaponSwornSpecial")
	end
end

local function clear_sworn_variant(fallbackTargets, skipSetIdle)
	isApplyingSworn = true
	clear_sworn_mana_indicator()
	local targetsToReverse = (activeSworn and activeSworn.targets) or fallbackTargets
	if targetsToReverse ~= nil then
		reverse_sworn_swaps(targetsToReverse)
	end
	activeSworn = nil
	if game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId then
		local heroId = game.CurrentRun.Hero.ObjectId
		sync_sworn_subweapon_swaps(heroId, "WeaponSworn", "WeaponSwornSpecial")
		if game.SwornRestoreVanillaCast then
			game.SwornRestoreVanillaCast(heroId)
		end
		restore_vanilla_dash_mode(heroId)
		restore_base_weapon_swaps()
		if game.SwornSyncCannonHeatUI then
			game.SwornSyncCannonHeatUI()
		end
		if not is_other_custom_hero_active() then
			game.CurrentRun.Hero.SilenceMelinoe = nil
			game.CurrentRun.Hero.DamagedSound = "/VO/MelinoeEmotes/EmoteHurt"
			game.CurrentRun.Hero.FrozenSound = "/VO/MelinoeEmotes/EmoteHurt"
			game.CurrentRun.Hero.ChokingSound = "/VO/MelinoeEmotes/EmoteStunned"
			game.CurrentRun.Hero.UnFrozenSound = "/VO/MelinoeEmotes/EmoteGasping"
			game.SetThingProperty({ Property = "GrannyModel", Value = "Melinoe_Mesh", DestinationId = heroId })
			game.SetThingProperty({ Property = "Graphic", Value = "LaurelCindersSpawner", DestinationId = heroId })
			game.SetUnitProperty({ Property = "StartGraphic", Value = "MelinoeStart", DestinationId = heroId })
			game.SetUnitProperty({ Property = "MoveGraphic", Value = "MelinoeRun", DestinationId = heroId })
			game.SetUnitProperty({ Property = "StopGraphic", Value = "MelinoeStop", DestinationId = heroId })
			if melskin and game.SetupCostume then
				pcall(game.SetupCostume)
			end
			if not skipSetIdle then
				game.SetAnimation({ Name = "MelinoeIdle", DestinationId = heroId })
			end
		end
	end
	isApplyingSworn = false
end

local function get_active_sworn_spec()
	if not game.CurrentRun or not game.CurrentRun.Hero then
		return nil
	end
	for aspectName, spec in pairs(SWORN_ASPECTS) do
		if game.HeroHasTrait(aspectName) then
			return spec
		end
	end
	if game.CurrentRun.Hero.Weapons and game.CurrentRun.Hero.Weapons["WeaponSworn"] then
		local lastAspect = game.GameState and game.GameState.LastWeaponUpgradeName and game.GameState.LastWeaponUpgradeName["WeaponSworn"]
		if lastAspect and SWORN_ASPECTS[lastAspect] then
			return SWORN_ASPECTS[lastAspect]
		end
		return SWORN_ASPECTS["StaffMonkAspect"]
	end
	return nil
end

local function get_weapon_last_sworn_spec(weaponName)
	if weaponName ~= "WeaponSworn" then
		return nil
	end
	local lastAspect = game.GameState and game.GameState.LastWeaponUpgradeName and game.GameState.LastWeaponUpgradeName["WeaponSworn"]
	if lastAspect ~= nil and SWORN_ASPECTS[lastAspect] then
		return SWORN_ASPECTS[lastAspect]
	end
	return SWORN_ASPECTS["StaffMonkAspect"]
end

local SWORN_PLAYABLE_CUTSCENE_ROOMS = {
	I_DeathAreaRestored = true,
	E_Intro = true,
	E_Story01 = true,
	Return01 = true,
	Return02 = true,
	Return03 = true,
	Return04 = true,
	Return05 = true,
	Return06 = true,
	I_PostBoss01 = true,
}

local function is_sworn_blocked()
	if game.SessionMapState and game.SessionMapState.WeaponsDisabled then
		return true
	end
	local room = game.CurrentRun and game.CurrentRun.CurrentRoom
	if room then
		if room.Name and SWORN_PLAYABLE_CUTSCENE_ROOMS[room.Name] then
			return true
		end
		if room.HeroOverwrites ~= nil then
			return true
		end
		local roomData = game.RoomData and game.RoomData[room.Name]
		if roomData and roomData.BlockCombat then
			return true
		end
	end
	if game.CurrentHubRoom and game.CurrentHubRoom.BlockCombat then
		return true
	end
	return false
end

local apply_sworn_spec
local reassertToken = 0

local function schedule_swap_reassert(expectedPrefix)
	reassertToken = reassertToken + 1
	local myToken = reassertToken
	if game.thread and game.wait then
		game.thread(function()
			game.wait(0.25)
			if myToken ~= reassertToken or isApplyingSworn or isSelectingAspect or is_sworn_blocked() then
				return
			end
			local spec = get_active_sworn_spec()
			if spec ~= nil and spec.prefix == expectedPrefix then
				apply_sworn_spec(spec, { swapsOnly = true })
			end
		end)
	end
end

local MONK_MELSKIN_MODELS = {
	["Paladin Outfit"] = "Monk_Paladin_Mesh",
	["Tempest Outfit"] = "Monk_Tempest_Mesh",
}

local function has_active_monk_arachne_costume()
	if not game.HeroHasTrait or not game.SwornMonkCostumeSet then
		return false
	end
	for cname, _ in pairs(game.SwornMonkCostumeSet) do
		if game.HeroHasTrait(cname) then
			return true
		end
	end
	return false
end

local function get_effective_sworn_model(spec)
	if spec and spec.heroClass == "Monk" then
		-- Active Arachne Boon costume always renders on Monk_Mesh (matching T_Monk_Base_Albedo UVs)
		if has_active_monk_arachne_costume() then
			return "Monk_Mesh"
		end
		if melskin and melskin.GetCurrentDress then
			local ok, dress = pcall(melskin.GetCurrentDress)
			if ok and dress and MONK_MELSKIN_MODELS[dress] then
				return MONK_MELSKIN_MODELS[dress]
			end
		end
	end
	return spec and spec.model or "Monk_Mesh"
end

apply_sworn_spec = function(spec, opts)
	if is_sworn_blocked() then
		if activeSworn ~= nil then
			clear_sworn_variant(nil, false)
		end
		return
	end
	if not spec or not game.CurrentRun or not game.CurrentRun.Hero or not game.CurrentRun.Hero.ObjectId then
		return
	end
	opts = opts or {}
	local heroId = game.CurrentRun.Hero.ObjectId
	ensure_sworn_audio_bank_loaded()
	ensure_monk_packages_loaded(false)
	isApplyingSworn = true
	if activeSworn ~= nil and activeSworn.targets ~= spec.targets then
		reverse_sworn_swaps(activeSworn.targets)
	end
	for fromAnim, suffix in pairs(spec.targets) do
		game.SwapAnimation({ Name = fromAnim, DestinationName = spec.prefix .. suffix })
	end
	game.CurrentRun.Hero.SilenceMelinoe = true
	local clsSounds = get_sworn_class_sounds(spec.heroClass)
	if clsSounds.DamagedSound then
		game.CurrentRun.Hero.DamagedSound = clsSounds.DamagedSound
	end
	if clsSounds.FrozenSound then
		game.CurrentRun.Hero.FrozenSound = clsSounds.FrozenSound
	end
	if clsSounds.ChokingSound then
		game.CurrentRun.Hero.ChokingSound = clsSounds.ChokingSound
	end
	if clsSounds.UnFrozenSound then
		game.CurrentRun.Hero.UnFrozenSound = clsSounds.UnFrozenSound
	end
	if not opts.swapsOnly then
		-- Always re-apply model, graphics, and idle because other hero mods
		-- (e.g. MelinoeCallsForAid) reset Melinoe defaults during EquipWeaponUpgrade.
		local targetModel = get_effective_sworn_model(spec)
		game.SetThingProperty({ Property = "GrannyModel", Value = targetModel, DestinationId = heroId })
		game.SetThingProperty({ Property = "Graphic", Value = spec.prefix .. "_Idle", DestinationId = heroId })
		game.SetUnitProperty({ Property = "StartGraphic", Value = spec.prefix .. "_Run", DestinationId = heroId })
		game.SetUnitProperty({ Property = "MoveGraphic", Value = spec.prefix .. "_Run", DestinationId = heroId })
		game.SetUnitProperty({ Property = "StopGraphic", Value = spec.prefix .. "_Idle", DestinationId = heroId })
		if melskin and game.SetupCostume then
			pcall(game.SetupCostume)
		end
		game.SetAnimation({ Name = spec.prefix .. "_Idle", DestinationId = heroId })
		schedule_swap_reassert(spec.prefix)
	end
	activeSworn = {
		name = spec.name,
		heroId = heroId,
		prefix = spec.prefix,
		model = spec.model,
		targets = spec.targets,
		heroClass = spec.heroClass,
	}
	if not opts.swapsOnly then
		local targetPrimary = SWORN_ASPECT_PRIMARY_WEAPON[spec.name] or "WeaponSworn"
		local targetSpecial = SWORN_ASPECT_SPECIAL_WEAPON[spec.name] or "WeaponSwornSpecial"
		sync_sworn_subweapon_swaps(heroId, targetPrimary, targetSpecial)
		if game.SwornApplySelectedMonkSpell then
			game.SwornApplySelectedMonkSpell(heroId)
		end
	end
	apply_sworn_dash_mode(heroId, not opts.swapsOnly)
	if game.SwornSyncSpellPedestal then
		game.SwornSyncSpellPedestal()
	end
	if game.SwornSyncCannonHeatUI then
		game.SwornSyncCannonHeatUI()
	end
	if game.SwornApplyActiveGodBoonVFX then
		game.SwornApplyActiveGodBoonVFX()
	end
	if game.SwornSyncTomeSpread then
		game.SwornSyncTomeSpread(heroId, 0)
	end
	if not opts.swapsOnly then
		clear_sworn_mana_indicator()
	end
	isApplyingSworn = false
end

local function sync_sworn_variant(opts)
	if isApplyingSworn then
		return
	end
	if is_sworn_blocked() then
		if activeSworn ~= nil then
			clear_sworn_variant(nil, false)
		end
		return
	end
	local spec = get_active_sworn_spec()
	if spec ~= nil then
		apply_sworn_spec(spec, opts)
	elseif activeSworn ~= nil then
		clear_sworn_variant(nil, false)
	end
end

local function run_setup_aspect(aspectName)
	if isSelectingAspect or isApplyingSworn then
		return
	end
	apply_sworn_spec(SWORN_ASPECTS[aspectName], {})
end

local function run_end_aspect(targets)
	if pendingWeaponKitName ~= nil or isSelectingAspect or isApplyingSworn then
		return
	end
	clear_sworn_variant(targets, false)
end

function game.SetupMonkAspect()
	run_setup_aspect("StaffMonkAspect")
end

function game.SetupMonkTomeAspect()
	run_setup_aspect("StaffMonkTomeAspect")
end

function game.SetupMonkChimesAspect()
	run_setup_aspect("StaffMonkChimesAspect")
end

function game.SetupMonkMaceAspect()
	run_setup_aspect("StaffMonkMaceAspect")
end

function game.EndMonkAspect()
	run_end_aspect(MONK_ANIM_TARGETS)
end
















modutil.mod.Path.Wrap("OpenWeaponUpgradeScreen", function(base, args)
	if game.ApplySwornConfigUnlocks then
		game.ApplySwornConfigUnlocks()
	end
	ensure_monk_packages_loaded(false)
	return base(args)
end)

modutil.mod.Path.Wrap("OpenWeaponShopScreen", function(base, args)
	if game.ApplySwornConfigUnlocks then
		game.ApplySwornConfigUnlocks()
	end
	ensure_monk_packages_loaded(false)
	return base(args)
end)

modutil.mod.Path.Wrap("SetupMap", function(base, ...)
	packagesLoadedRoom = nil
	swornAudioBankLoaded = false
	activeSworn = nil
	pendingWeaponKitName = nil
	isSelectingAspect = false
	if game.ApplySwornConfigUnlocks then
		game.ApplySwornConfigUnlocks({ skipKitRefresh = true })
	end
	ensure_monk_packages_loaded(true)
	return base(...)
end)

modutil.mod.Path.Wrap("AudioStateInit", function(base, triggerArgs)
	ensure_sworn_audio_bank_loaded()
	return base(triggerArgs)
end)

modutil.mod.Path.Wrap("StartNewRun", function(base, prevRun, args)
	if game.ApplySwornConfigUnlocks then
		game.ApplySwornConfigUnlocks({ skipKitRefresh = true })
	end
	local run = base(prevRun, args)
	if run and run.Hero and run.Hero.Weapons and run.Hero.Weapons["WeaponSworn"] then
		local lastAspect = game.GameState and game.GameState.LastWeaponUpgradeName and game.GameState.LastWeaponUpgradeName["WeaponSworn"]
		if not lastAspect or not SWORN_ASPECTS[lastAspect] then
			lastAspect = "StaffMonkAspect"
		end
		if not game.HeroHasTrait(lastAspect) then
			local numRanks = game.GetWeaponUpgradeLevel(lastAspect)
			if numRanks < 1 then
				numRanks = 1
			end
			local rarity = game.TraitRarityData.WeaponRarityUpgradeOrder[numRanks]
			game.AddTraitToHero({
				SkipNewTraitHighlight = true,
				SkipUIUpdate = true,
				TraitName = lastAspect,
				Rarity = rarity,
			})
			if game.WeaponData and game.WeaponData["WeaponSworn"] and game.WeaponData["WeaponSworn"].DummyTraitName then
				game.RemoveTrait(run.Hero, game.WeaponData["WeaponSworn"].DummyTraitName)
			end
		end
	end
	return run
end)

local lateWrapsRegistered = false

function RegisterSwornLateWraps()
	if lateWrapsRegistered then
		return
	end
	lateWrapsRegistered = true

	-- When WeaponSprint is unequipped (Monk's Hades-1-style 2-charge dash),
	-- skip vanilla CheckAutoSprint / HoldSprintUntilInput so SessionMapState.SprintActive
	-- is never stuck true (which would prevent vanilla CheckDashManeuverEnd from running).
	local function is_sworn_no_sprint_active()
		local hero = game.CurrentRun and game.CurrentRun.Hero
		return hero ~= nil and hero.Weapons ~= nil and hero.Weapons["WeaponSworn"] ~= nil and not hero.Weapons["WeaponSprint"]
	end

	local function clear_phantom_sprint_state()
		if game.SessionMapState then
			game.SessionMapState.SprintActive = nil
			game.SessionMapState.LockSprintActive = nil
			game.SessionMapState.WaitUntilAutoSprintInput = nil
		end
	end

	if game.CheckAutoSprint then
		modutil.mod.Path.Wrap("CheckAutoSprint", function(base, ...)
			if is_sworn_no_sprint_active() then
				clear_phantom_sprint_state()
				return
			end
			return base(...)
		end)
	end

	if game.HoldSprintUntilInput then
		modutil.mod.Path.Wrap("HoldSprintUntilInput", function(base, ...)
			if is_sworn_no_sprint_active() then
				clear_phantom_sprint_state()
				return
			end
			return base(...)
		end)
	end

	local function is_sworn_no_mana_indicator_weapon(weaponName, weaponData)
		local wn = weaponName or (weaponData and weaponData.Name)
		if wn == "WeaponSwornTome" or wn == "WeaponSwornSpellAim" or wn == "WeaponSwornSpellInstant" then
			return true
		end
		if wn == "WeaponSwornAnywhereSpecial" and game.HeroHasTrait and game.HeroHasTrait("StaffMonkTomeAspect") then
			return true
		end
		if weaponData and weaponData.ShowManaIndicator == false and wn and string.sub(wn, 1, 11) == "WeaponSworn" then
			return true
		end
		return false
	end

	if game.HandleManaChargeIndicator then
		modutil.mod.Path.Wrap("HandleManaChargeIndicator", function(base, triggerArgs)
			local wn = triggerArgs and triggerArgs.name
			local wd = (wn and game.CurrentRun and game.CurrentRun.Hero and game.GetWeaponData) and game.GetWeaponData(game.CurrentRun.Hero, wn) or nil
			if is_sworn_no_mana_indicator_weapon(wn, wd) then
				return
			end
			return base(triggerArgs)
		end)
	end

	if game.ManaChargeCompletePresentation then
		modutil.mod.Path.Wrap("ManaChargeCompletePresentation", function(base, weaponData, maxStage)
			if is_sworn_no_mana_indicator_weapon(nil, weaponData) then
				return
			end
			return base(weaponData, maxStage)
		end)
	end

	if game.ManaChargeCompletePresentationThread then
		modutil.mod.Path.Wrap("ManaChargeCompletePresentationThread", function(base, weaponData, duration)
			if is_sworn_no_mana_indicator_weapon(nil, weaponData) then
				return
			end
			return base(weaponData, duration)
		end)
	end

	if game.WeaponChargeStageReachedPresentation then
		modutil.mod.Path.Wrap("WeaponChargeStageReachedPresentation", function(base, triggerArgs, weaponData, args, stageData, stage, maxStage)
			if weaponData and weaponData.Name == "WeaponSwornTome" and not (game.HeroHasTrait and game.HeroHasTrait("SwornHammer_Tome_BookMark")) then
				return base(triggerArgs, weaponData, args, stageData, stage, (maxStage or stage) + 1)
			end
			return base(triggerArgs, weaponData, args, stageData, stage, maxStage)
		end)
	end

	modutil.mod.Path.Wrap("EmptyWeaponCharge", function(base, weaponData, stageReached, stageData, args)
		local ret = base(weaponData, stageReached, stageData, args)
		if weaponData and weaponData.Name and string.sub(weaponData.Name, 1, 11) == "WeaponSworn" then
			clear_sworn_mana_indicator(weaponData.Name)
		end
		return ret
	end)

	modutil.mod.Path.Wrap("PlaySound", function(base, args)
		if args and args.Name then
			local name = args.Name
			if activeSworn ~= nil and game.SwornAudio then
				if name == "/VO/MelinoeEmotes/EmoteLastStand" then
					name = game.SwornAudio.LocalPlayer_Revive or name
				elseif name == "/VO/MelinoeEmotes/EmoteDying" or name == "/SFX/Player Sounds/MelDeath" or string.find(name, "/VO/MelinoeEmotes/EmoteDying", 1, true) then
					name = game.SwornAudio.LocalPlayer_Death or name
				end
			end
			local pools = game.SwornAudioPools
			local pool = pools and pools[name]
			if pool and #pool > 1 then
				name = pool[math.random(#pool)]
			end
			if name ~= args.Name then
				local copy = game.ShallowCopyTable(args)
				copy.Name = name
				return base(copy)
			end
		end
		return base(args)
	end)

	modutil.mod.Path.Wrap("OpenRunClearScreen", function(base, ...)
		ensure_monk_packages_loaded(false)
		return base(...)
	end)

	modutil.mod.Path.Wrap("OpenRunHistoryScreen", function(base, ...)
		ensure_monk_packages_loaded(false)
		return base(...)
	end)

	modutil.mod.Path.Wrap("PickupWeaponKit", function(base, weaponKit, args)
		pendingWeaponKitName = weaponKit and weaponKit.Name
		local ok, ret = pcall(base, weaponKit, args)
		pendingWeaponKitName = nil
		if not ok then
			error(ret)
		end
		sync_sworn_variant({})
		return ret
	end)

	modutil.mod.Path.Wrap("SelectWeaponUpgrade", function(base, screen, weaponName, traitData)
		isSelectingAspect = true
		local ok, ret = pcall(base, screen, weaponName, traitData)
		isSelectingAspect = false
		if not ok then
			error(ret)
		end
		sync_sworn_variant({})
		return ret
	end)

	modutil.mod.Path.Wrap("EquipWeaponUpgrade", function(base, hero, args)
		local ret = base(hero, args)
		if not isSelectingAspect and not isApplyingSworn then
			sync_sworn_variant({})
		end
		return ret
	end)

	modutil.mod.Path.Wrap("SetupHeroObject", function(base, room, applyLuaUpgrades)
		local ret = base(room, applyLuaUpgrades)
		sync_sworn_variant({})
		return ret
	end)

	modutil.mod.Path.Wrap("SetupCostume", function(base, skipCostume)
		local ret = base(skipCostume)
		if activeSworn ~= nil and activeSworn.heroClass == "Monk" and game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId then
			local heroId = game.CurrentRun.Hero.ObjectId
			local targetModel = get_effective_sworn_model(activeSworn)
			if game.GetThingDataValue then
				local curModel = game.GetThingDataValue({ Id = heroId, Property = "GrannyModel" })
				if curModel ~= targetModel then
					game.SetThingProperty({ Property = "GrannyModel", Value = targetModel, DestinationId = heroId })
				end
			end
		end
		return ret
	end)

	modutil.mod.Path.Wrap("DisableWeapons", function(base, ...)
		local ret = base(...)
		if activeSworn ~= nil and not isApplyingSworn then
			clear_sworn_variant(nil, false)
		end
		return ret
	end)

	modutil.mod.Path.Wrap("HecatePolymorphClear", function(base, triggerArgs)
		local ret = base(triggerArgs)
		sync_sworn_variant({})
		return ret
	end)

	modutil.mod.Path.Wrap("HandleWeaponAnimSwaps", function(base, ...)
		local ret = base(...)
		if isApplyingSworn or isSelectingAspect then
			return ret
		end
		if is_sworn_blocked() then
			if activeSworn ~= nil then
				clear_sworn_variant(nil, false)
			end
			return ret
		end
		if pendingWeaponKitName ~= nil then
			local targetSpec = get_weapon_last_sworn_spec(pendingWeaponKitName)
			if targetSpec ~= nil then
				apply_sworn_spec(targetSpec, {})
			elseif activeSworn ~= nil then
				clear_sworn_variant(nil, false)
			end
		else
			local spec = get_active_sworn_spec()
			if spec ~= nil then
				apply_sworn_spec(spec, { swapsOnly = true })
			end
		end
		return ret
	end)

	modutil.mod.Path.Wrap("SelectNextDreamBiome", function(base, source, args)
		local ret = base(source, args)
		if not (config and config.enableSwornBiomesInDreamDives == true) then
			return ret
		end
		local run = game.CurrentRun
		if not run or not run.CurrentRoom then
			return ret
		end
		local swornBiomes = { "R" }

		-- Support zerp-DreamDiveTweaks pre-rolled route when present
		local ddRoute = run["zerp-DreamDiveTweaksGeneratedRoute"]
		if type(ddRoute) == "table" and #ddRoute > 0 and not run.SwornDreamRouteInjected then
			run.SwornDreamRouteInjected = true
			local alreadyHasSworn = false
			for _, b in ipairs(ddRoute) do
				if b == "R" or b == "S" or b == "T" or b == "U" then
					alreadyHasSworn = true
					break
				end
			end
			if not alreadyHasSworn then
				local candidates = {}
				for i = 1, #ddRoute do
					table.insert(candidates, i)
				end
				game.FYShuffle(candidates)
				local swornShuffled = game.ShallowCopyTable(swornBiomes)
				game.FYShuffle(swornShuffled)
				local injectCount = math.min(2, #swornShuffled, #candidates)
				for idx = 1, injectCount do
					local slot = candidates[idx]
					ddRoute[slot] = swornShuffled[idx]
				end
				if run.CurrentRoom and (run.EnteredBiomes or 0) == 0 then
					run.CurrentRoom.NextRoomSet = { ddRoute[1] }
					run.DreamBiomePool = game.DeepCopyTable(ddRoute)
					game.RemoveValueAndCollapse(run.DreamBiomePool, ddRoute[1])
				end
			end
			return ret
		end

		-- Support vanilla DreamRunLogic pool
		if not run.SwornDreamPoolInjected and type(run.DreamBiomePool) == "table" then
			run.SwornDreamPoolInjected = true
			for _, sb in ipairs(swornBiomes) do
				if not game.Contains(run.DreamBiomePool, sb) then
					table.insert(run.DreamBiomePool, sb)
				end
			end
			-- Give SWORN biomes an equal chance as first biome too
			if (run.EnteredBiomes or 0) == 0 and run.CurrentRoom.NextRoomSet and run.CurrentRoom.NextRoomSet[1] then
				local total = #run.DreamBiomePool + 1
				if game.RandomInt(1, total) <= #swornBiomes then
					local chosen = swornBiomes[game.RandomInt(1, #swornBiomes)]
					local prevFirst = run.CurrentRoom.NextRoomSet[1]
					game.RemoveValueAndCollapse(run.DreamBiomePool, chosen)
					table.insert(run.DreamBiomePool, prevFirst)
					run.CurrentRoom.NextRoomSet = { chosen }
					if game.GameState then
						game.GameState.LastDreamStartingBiome = chosen
					end
				end
			end
		end
		return ret
	end)
end

if mod ~= nil then
	mod.RegisterSwornLateWraps = RegisterSwornLateWraps
end
if public ~= nil then
	public.RegisterSwornLateWraps = RegisterSwornLateWraps
end
