---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- SWORN Monk Spells (Cast Replacement), 12 Spell Hammers, 2nd Hub Pedestal,
-- Unpurgeable Boon Integration, and Aspect-Style Spell Selection Menu
-- =============================================================================

local SWORN_SPELL_MANA_COST = 50
local SWORN_SPELL_PEDESTAL_X = 4205
local SWORN_SPELL_PEDESTAL_Y = 5390
local SWORN_TURRET_CAP = 4
local SWORN_TURRET_RANGE_X = 650
local SWORN_TURRET_RANGE_SCALE_Y = 0.56

local SWORN_SPELL_ORDER = {
	"SwornSpell_StormCall",
	"SwornSpell_CrystalTurret",
	"SwornSpell_BlackHole",
	"SwornSpell_ArcaneShield",
}

local SWORN_SPELL_SET = {}
for _, sid in ipairs(SWORN_SPELL_ORDER) do
	SWORN_SPELL_SET[sid] = true
end

local SWORN_SPELL_SPECS = {
	SwornSpell_StormCall = {
		TraitName = "SwornSpell_StormCall",
		WeaponName = "WeaponSwornSpellAim",
		Icon = "SwornSpellIcon_StormCall",
		PedestalOrb = "SwornSpellPedestalOrb_StormCall",
		PreviewOrb = "SwornSpellPreviewOrb_StormCall",
		ReticleAnim = "SwornSpellAimReticle_StormCall",
		LargeReticleAnim = "SwornSpellAimReticle_StormCallLarge",
		LargeHammer = "SwornHammer_Spell_StormCall_Maelstrom",
		BaseRadius = 230,
		LargeRadius = 310,
		AimRange = 750,
		InitialOffset = 320,
		SelectSoundKey = "StormCall_Release",
	},
	SwornSpell_CrystalTurret = {
		TraitName = "SwornSpell_CrystalTurret",
		WeaponName = "WeaponSwornSpellInstant",
		Icon = "SwornSpellIcon_CrystalTurret",
		PedestalOrb = "SwornSpellPedestalOrb_CrystalTurret",
		PreviewOrb = "SwornSpellPreviewOrb_CrystalTurret",
		ReticleAnim = "SwornSpellAimReticle_StormCall",
		BaseRadius = 230,
		AimRange = 130,
		InitialOffset = 130,
		SelectSoundKey = "CrystalTurret_Start",
	},
	SwornSpell_BlackHole = {
		TraitName = "SwornSpell_BlackHole",
		WeaponName = "WeaponSwornSpellAim",
		Icon = "SwornSpellIcon_BlackHole",
		PedestalOrb = "SwornSpellPedestalOrb_BlackHole",
		PreviewOrb = "SwornSpellPreviewOrb_BlackHole",
		ReticleAnim = "SwornSpellAimReticle_BlackHole",
		LargeReticleAnim = "SwornSpellAimReticle_BlackHoleLarge",
		LargeHammer = "SwornHammer_Spell_BlackHole_Supermassive",
		BaseRadius = 330,
		LargeRadius = 412,
		AimRange = 750,
		InitialOffset = 340,
		SelectSoundKey = "BlackHole_Start",
	},
	SwornSpell_ArcaneShield = {
		TraitName = "SwornSpell_ArcaneShield",
		WeaponName = "WeaponSwornSpellAim",
		Icon = "SwornSpellIcon_ArcaneShield",
		PedestalOrb = "SwornSpellPedestalOrb_ArcaneShield",
		PreviewOrb = "SwornSpellPreviewOrb_ArcaneShield",
		ReticleAnim = "SwornSpellAimReticle_ArcaneShield",
		BaseRadius = 360,
		AimRange = 700,
		InitialOffset = 0,
		SelectSoundKey = "ArcaneShield_Start",
	},
}

local SWORN_CAST_REPLACE_WEAPONS = {
	"WeaponCast",
	"WeaponSwornSpellAim",
	"WeaponSwornSpellInstant",
	"WeaponAnywhereCast",
	"WeaponCastLob",
	"WeaponCastProjectile",
	"WeaponCastProjectileHades",
}

local SWORN_VANILLA_CAST_FORM_BOONS = {
	"CastAnywhereBoon",
	"CastProjectileBoon",
	"CastLobBoon",
	"HadesCastProjectileBoon",
	"SelfCastBoon",
}

-- =============================================================================
-- 1. Register the 4 Monk Spell Traits (Regular Unpurgeable Boons) & Cast Guards
-- =============================================================================
if game.TraitData then
	for _, spellId in ipairs(SWORN_SPELL_ORDER) do
		local spec = SWORN_SPELL_SPECS[spellId]
		game.TraitData[spellId] = {
			Name = spellId,
			InheritFrom = { "BaseTrait" },
			-- No Slot and no ShowInHUD so the Spell displays in the regular Boon/Hammer
			-- columns of the Boon Info Menu (TraitTrayScreen) instead of a custom HUD slot
			-- or the bottom Keepsake bar, and can never be purged, sold, or sacrificed.
			Icon = spec.Icon,
			Title = spellId,
			InfoBackingAnimation = "WeaponSlotBase",
			StatLines = { spellId .. "_StatLine" },
			FlavorText = spellId .. "_FlavorText",
			BlockInRunRarify = true,
			BlockStacking = true,
			ExcludeFromTraitRoll = true,
			ExcludeTraitFromLastRunBoonPool = true,
		}
		if game.ProcessDataInheritance then
			game.ProcessDataInheritance(game.TraitData[spellId], game.TraitData)
		end
	end

	-- Keep vanilla Cast-shape-overwriting boons out of Monk runs so Attack1 remains the SWORN Spell
	for _, boonName in ipairs(SWORN_VANILLA_CAST_FORM_BOONS) do
		local td = game.TraitData[boonName]
		if td then
			td.GameStateRequirements = td.GameStateRequirements or {}
			table.insert(td.GameStateRequirements, {
				Path = { "CurrentRun", "Hero", "Weapons" },
				HasNone = { "WeaponSworn" },
			})
		end
	end
end

-- =============================================================================
-- 2. Helpers & Runtime State
-- =============================================================================
local spellRoomToken = 0
local activeTurrets = {}
local midnightPulseToken = 0
local allowSwornSpellTraitRemoval = false

local function has_trait(name)
	return game.HeroHasTrait and game.HeroHasTrait(name) == true
end

local function is_monk_active()
	local hero = game.CurrentRun and game.CurrentRun.Hero
	return hero ~= nil and hero.Weapons ~= nil and hero.Weapons.WeaponSworn == true
end

local function has_zagreus_journey()
	if rom and rom.mods and rom.mods["NikkelM-Zagreus_Journey"] ~= nil then
		return true
	end
	local wu = game.ScreenData and game.ScreenData.WeaponUpgradeScreen and game.ScreenData.WeaponUpgradeScreen.ComponentData
	return wu ~= nil and wu.ModsNikkelMHadesBiomesFastestTimeRecordLabel ~= nil
end

local function purge_all_sworn_spell_hud_components()
	local hud = game.HUDScreen
	if not hud then
		return
	end
	for _, container in ipairs({ hud.SlottedTraitComponents, hud.ActiveTraitComponents }) do
		if container then
			local toRemove = {}
			for id, comp in pairs(container) do
				local td = comp and comp.TraitData
				if td and td.Name and SWORN_SPELL_SET[td.Name] then
					table.insert(toRemove, { id = id, trait = td })
				end
			end
			for _, item in ipairs(toRemove) do
				if game.TraitUIRemove and item.trait.AnchorId then
					game.TraitUIRemove(item.trait)
				else
					container[item.id] = nil
					if game.IdExists and game.IdExists({ Id = item.id }) and game.Destroy then
						game.Destroy({ Id = item.id })
					end
				end
			end
		end
	end
end

local function is_valid_spell_enemy(enemy, hero)
	if not enemy or not enemy.ObjectId or enemy == hero or enemy.IsDead then
		return false
	end
	if not (game.IdExists and game.IdExists({ Id = enemy.ObjectId })) then
		return false
	end
	if game.IsUntargetable and game.IsUntargetable({ Id = enemy.ObjectId }) then
		return false
	end
	if enemy.TrainingTarget then
		return true
	end
	if enemy.SkipModifiers or enemy.DamageType == "Neutral" or enemy.FriendlyToPlayer then
		return false
	end
	return true
end

local function find_nearest_enemy_from_point(px, py, maxDist)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not game.ActiveEnemies or not game.GetLocation then
		return nil, nil, nil
	end
	local bestId, bestDist, bestX, bestY = nil, maxDist or 99999, nil, nil
	for _, enemy in pairs(game.ActiveEnemies) do
		if is_valid_spell_enemy(enemy, hero) then
			local loc = game.GetLocation({ Id = enemy.ObjectId })
			if loc and loc.X and loc.Y then
				local dx = loc.X - px
				local dy = loc.Y - py
				local d = math.sqrt(dx * dx + dy * dy)
				if d <= bestDist then
					bestDist = d
					bestId = enemy.ObjectId
					bestX = loc.X
					bestY = loc.Y
				end
			end
		end
	end
	return bestId, bestX, bestY
end

local function get_enemies_in_ellipse(cx, cy, radiusX, scaleY)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not game.ActiveEnemies or not game.GetLocation then
		return {}
	end
	local sy = scaleY or 0.58
	local out = {}
	for _, enemy in pairs(game.ActiveEnemies) do
		if is_valid_spell_enemy(enemy, hero) then
			local loc = game.GetLocation({ Id = enemy.ObjectId })
			if loc and loc.X and loc.Y then
				local dx = loc.X - cx
				local dy = (loc.Y - cy) / sy
				local d = math.sqrt(dx * dx + dy * dy)
				if d <= radiusX then
					table.insert(out, { enemy = enemy, x = loc.X, y = loc.Y, dist = d })
				end
			end
		end
	end
	return out
end

local function find_nearest_enemy_in_ellipse(cx, cy, radiusX, scaleY)
	local list = get_enemies_in_ellipse(cx, cy, radiusX, scaleY)
	local best = nil
	for _, item in ipairs(list) do
		if not best or item.dist < best.dist then
			best = item
		end
	end
	if best then
		return best.enemy.ObjectId, best.x, best.y
	end
	return nil, nil, nil
end

local function play_spell_sound(key, sourceId)
	local a = game.SwornAudio
	if a and a[key] and game.PlaySound then
		game.PlaySound({ Name = a[key], Id = sourceId })
	end
end

local function get_spell_mana_cost(weaponName)
	local cost = SWORN_SPELL_MANA_COST
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if hero and hero.HeroTraitValuesCache and hero.HeroTraitValuesCache.ManaCostModifiers then
		local mult = 1.0
		for _, data in ipairs(hero.HeroTraitValuesCache.ManaCostModifiers) do
			if not data.ExWeapons then
				local validWeapon = (data.WeaponNamesLookup == nil) or (weaponName and data.WeaponNamesLookup[weaponName])
				if data.InvalidWeapon and weaponName == data.InvalidWeapon.WeaponName then
					validWeapon = false
				end
				if validWeapon then
					if data.ManaCostAdd then
						cost = cost + data.ManaCostAdd
					end
					if data.ManaCostMultiplier then
						mult = mult * data.ManaCostMultiplier
					end
				end
			end
		end
		cost = math.max(0, math.floor(cost * mult + 0.5))
	end
	return cost
end

local function can_afford_spell(hero, cost)
	if cost <= 0 then
		return true
	end
	if game.SessionState and game.SessionState.UnlimitedMana then
		return true
	end
	if hero and (hero.Mana or 0) >= cost then
		return true
	end
	if game.LastMomentManaRestoreEligible and game.LastMomentManaRestoreEligible(cost) then
		return true
	end
	return false
end

local SWORN_CAST_GODS = {
	"Aphrodite",
	"Apollo",
	"Ares",
	"Demeter",
	"Hephaestus",
	"Hera",
	"Hestia",
	"Poseidon",
	"Zeus",
}

local function get_active_cast_god()
	for _, god in ipairs(SWORN_CAST_GODS) do
		if has_trait("Sworn" .. god .. "CastBoon") then
			return god
		end
	end
	return nil
end

local function spell_vfx_name(baseAnim)
	local god = get_active_cast_god()
	if god then
		return baseAnim .. "_" .. god
	end
	return baseAnim
end

local function get_spell_apollo_area_mult()
	if has_trait("SwornApolloCastBoon") then
		return 1.4
	end
	return 1.0
end

local function get_spell_derived_props(projName, wname)
	if not game.GetDerivedPropertyChangeValues then
		return nil, nil
	end
	local derived = game.GetDerivedPropertyChangeValues({
		ProjectileName = projName,
		WeaponName = wname,
		Type = "Projectile",
	})
	if derived then
		return derived.PropertyChanges, derived.ThingPropertyChanges
	end
	return nil, nil
end

local function get_arcane_shield_bubble_anim()
	if has_trait("SwornHammer_Spell_ArcaneShield_DivineShielding") then
		return spell_vfx_name("SwornArcaneShieldBubbleDivineFx")
	end
	return spell_vfx_name("SwornArcaneShieldBubbleFx")
end

local function stop_arcane_shield_vfx(heroId)
	if not heroId or not game.StopAnimation or not (game.IdExists and game.IdExists({ Id = heroId })) then
		return
	end
	game.StopAnimation({ Name = "SwornArcaneShieldBubbleFx", DestinationId = heroId })
	game.StopAnimation({ Name = "SwornArcaneShieldBubbleDivineFx", DestinationId = heroId })
	for _, god in ipairs(SWORN_CAST_GODS) do
		game.StopAnimation({ Name = "SwornArcaneShieldBubbleFx_" .. god, DestinationId = heroId })
		game.StopAnimation({ Name = "SwornArcaneShieldBubbleDivineFx_" .. god, DestinationId = heroId })
	end
end

local function ensure_arcane_shield_visual_and_pulse(hero)
	if not hero or not hero.ObjectId or not (game.IdExists and game.IdExists({ Id = hero.ObjectId })) then
		return
	end
	if not hero.SwornArcaneShieldActive then
		stop_arcane_shield_vfx(hero.ObjectId)
		return
	end
	stop_arcane_shield_vfx(hero.ObjectId)
	if game.CreateAnimation then
		game.CreateAnimation({ Name = get_arcane_shield_bubble_anim(), DestinationId = hero.ObjectId })
	end
	if has_trait("SwornHammer_Spell_ArcaneShield_MidnightPulse") and game.thread and game.wait then
		midnightPulseToken = midnightPulseToken + 1
		local myPulse = midnightPulseToken
		local myRoom = spellRoomToken
		game.thread(function()
			while myPulse == midnightPulseToken and myRoom == spellRoomToken do
				game.wait(1.0)
				if myPulse ~= midnightPulseToken or myRoom ~= spellRoomToken then
					break
				end
				local curHero = game.CurrentRun and game.CurrentRun.Hero
				if not curHero or not curHero.SwornArcaneShieldActive or not curHero.ObjectId or not game.IdExists({ Id = curHero.ObjectId }) then
					break
				end
				if not has_trait("SwornHammer_Spell_ArcaneShield_MidnightPulse") then
					break
				end
				local hloc = game.GetLocation and game.GetLocation({ Id = curHero.ObjectId })
				if hloc then
					local nearId = find_nearest_enemy_from_point(hloc.X, hloc.Y, 950)
					if nearId then
						local apolloMult = get_spell_apollo_area_mult()
						local dp, tp = get_spell_derived_props("SwornArcaneShieldMidnightPulse", "WeaponSwornSpellAim")
						game.CreateProjectileFromUnit({
							Name = "SwornArcaneShieldMidnightPulse",
							WeaponName = "WeaponSwornSpellAim",
							Id = curHero.ObjectId,
							DestinationId = curHero.ObjectId,
							FireFromTarget = true,
							BlastRadiusModifier = apolloMult,
							ScaleMultiplier = apolloMult,
							DataProperties = dp,
							ThingProperties = tp,
						})
					end
				end
			end
		end)
	end
end

local function consume_arcane_shield(hero, triggerShatter)
	if not hero then
		return
	end
	hero.SwornArcaneShieldActive = nil
	midnightPulseToken = midnightPulseToken + 1
	if hero.ObjectId and game.IdExists and game.IdExists({ Id = hero.ObjectId }) then
		stop_arcane_shield_vfx(hero.ObjectId)
		if triggerShatter and game.CreateProjectileFromUnit then
			local apolloMult = get_spell_apollo_area_mult()
			local dp, tp = get_spell_derived_props("SwornArcaneShieldShatter", "WeaponSwornSpellAim")
			game.CreateProjectileFromUnit({
				Name = "SwornArcaneShieldShatter",
				WeaponName = "WeaponSwornSpellAim",
				Id = hero.ObjectId,
				DestinationId = hero.ObjectId,
				FireFromTarget = true,
				BlastRadiusModifier = apolloMult,
				ScaleMultiplier = apolloMult,
				DataProperties = dp,
				ThingProperties = tp,
			})
		end
	end
end

local function expire_turret_entry(entry, playDeath)
	if not entry or entry.expired then
		return
	end
	entry.expired = true
	if entry.ringId and entry.ringId > 0 and game.IdExists and game.IdExists({ Id = entry.ringId }) then
		game.Destroy({ Id = entry.ringId })
	end
	entry.ringId = nil
	local tid = entry.turretId
	if tid and tid > 0 and game.IdExists and game.IdExists({ Id = tid }) then
		if playDeath then
			play_spell_sound("CrystalTurret_End", tid)
			if game.SetAnimation then
				game.SetAnimation({ Name = "Sworn_CrystalTurret_Death", DestinationId = tid })
			end
			if game.thread and game.wait then
				game.thread(function()
					game.wait(0.45)
					if game.IdExists and game.IdExists({ Id = tid }) then
						game.Destroy({ Id = tid })
					end
				end)
			else
				game.Destroy({ Id = tid })
			end
		else
			game.Destroy({ Id = tid })
		end
	end
end

local function cleanup_all_turrets(playDeath)
	local old = activeTurrets
	activeTurrets = {}
	for _, entry in ipairs(old) do
		expire_turret_entry(entry, playDeath)
	end
end

-- =============================================================================
-- 3. Selected Spell State, Cast Replacement & Reticle Sync
-- =============================================================================
function game.SwornGetSelectedMonkSpell()
	local chosen = game.GameState and game.GameState.SwornSelectedMonkSpell
	if chosen and SWORN_SPELL_SPECS[chosen] then
		return chosen
	end
	return "SwornSpell_StormCall"
end

function game.SwornSyncMonkSpellReticle(heroId)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	heroId = heroId or (hero and hero.ObjectId)
	if not heroId or not (game.IdExists and game.IdExists({ Id = heroId })) or not game.SetWeaponProperty then
		return
	end
	local spellId = game.SwornGetSelectedMonkSpell()
	local spec = SWORN_SPELL_SPECS[spellId]
	if not spec or spec.WeaponName ~= "WeaponSwornSpellAim" then
		return
	end
	local isLarge = (spec.LargeHammer ~= nil and has_trait(spec.LargeHammer))
	local baseReticle = (isLarge and spec.LargeReticleAnim) or spec.ReticleAnim
	local god = get_active_cast_god()
	local reticle = god and ("SwornSpellAimReticleRing_" .. god) or baseReticle
	local radius = ((isLarge and spec.LargeRadius) or spec.BaseRadius or 230) * get_spell_apollo_area_mult()
	game.SetWeaponProperty({ WeaponName = "WeaponSwornSpellAim", DestinationId = heroId, Property = "TargetReticleAnimation", Value = reticle })
	game.SetWeaponProperty({ WeaponName = "WeaponSwornSpellAim", DestinationId = heroId, Property = "WeaponRange", Value = spec.AimRange or 750 })
	game.SetWeaponProperty({ WeaponName = "WeaponSwornSpellAim", DestinationId = heroId, Property = "ManualAimingInitialOffset", Value = spec.InitialOffset or 320 })
	if game.SetProjectileProperty then
		-- Hades II scales TargetReticleAnimation by Projectile.DamageRadius / ScaleRadius
		game.SetProjectileProperty({
			WeaponName = "WeaponSwornSpellAim",
			ProjectileName = "SwornSpellDummyCast",
			DestinationId = heroId,
			Property = "DamageRadius",
			Value = radius,
		})
	end
end

function game.SwornApplySelectedMonkSpell(heroId)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	heroId = heroId or (hero and hero.ObjectId)
	if not hero or not heroId or not (game.IdExists and game.IdExists({ Id = heroId })) then
		return
	end
	if not (hero.Weapons and hero.Weapons.WeaponSworn) then
		return
	end
	local selected = game.SwornGetSelectedMonkSpell()
	local spec = SWORN_SPELL_SPECS[selected]
	if not spec then
		return
	end

	-- Enforce strictly ONE SWORN Spell trait equipped at any time (regular unpurgeable boon)
	allowSwornSpellTraitRemoval = true
	if hero.Traits then
		local keptSelected = false
		for i = #hero.Traits, 1, -1 do
			local t = hero.Traits[i]
			if t and t.Name and SWORN_SPELL_SET[t.Name] then
				if t.Name == selected and not keptSelected then
					-- Strip any legacy saved Slot/ShowInHUD fields so the spell displays in the regular boon grid
					t.Slot = nil
					t.ShowInHUD = nil
					t.Rarity = nil
					t.BlockInRunRarify = true
					t.BlockStacking = true
					t.ExcludeTraitFromLastRunBoonPool = true
					keptSelected = true
				else
					if game.RemoveTraitData then
						game.RemoveTraitData(hero, t)
					elseif game.RemoveTrait then
						game.RemoveTrait(hero, t.Name)
					end
				end
			end
		end
	end
	allowSwornSpellTraitRemoval = false
	purge_all_sworn_spell_hud_components()

	if not has_trait(selected) and game.AddTraitToHero then
		game.AddTraitToHero({
			TraitName = selected,
			SkipNewTraitHighlight = true,
			SkipUIUpdate = true,
		})
	end
	if game.UpdateHeroTraitDictionary then
		game.UpdateHeroTraitDictionary()
	end
	purge_all_sworn_spell_hud_components()

	local targetWeapon = spec.WeaponName
	if game.EquipWeapon then
		game.EquipWeapon({ Name = targetWeapon, DestinationId = heroId, LoadPackages = false })
	end
	if game.SwapWeapon then
		for _, prevWeapon in ipairs(SWORN_CAST_REPLACE_WEAPONS) do
			if prevWeapon ~= targetWeapon then
				local isEq = (game.MapState and game.MapState.EquippedWeapons and game.MapState.EquippedWeapons[prevWeapon])
					or (hero.Weapons and hero.Weapons[prevWeapon])
				if isEq then
					game.SwapWeapon({ Name = prevWeapon, SwapWeaponName = targetWeapon, DestinationId = heroId, StompOriginalWeapon = true })
				end
			end
		end
	end
	if game.MapState and game.MapState.EquippedWeapons then
		game.MapState.EquippedWeapons[targetWeapon] = true
		for _, prevWeapon in ipairs(SWORN_CAST_REPLACE_WEAPONS) do
			if prevWeapon ~= targetWeapon then
				game.MapState.EquippedWeapons[prevWeapon] = nil
			end
		end
	end
	if game.SetWeaponProperty then
		local disabled = game.SessionMapState and game.SessionMapState.WeaponsDisabled
		game.SetWeaponProperty({ WeaponName = targetWeapon, DestinationId = heroId, Property = "Enabled", Value = not disabled })
		game.SetWeaponProperty({ WeaponName = targetWeapon, DestinationId = heroId, Property = "AllowFire", Value = true })
	end

	game.SwornSyncMonkSpellReticle(heroId)
	if hero.SwornArcaneShieldActive then
		ensure_arcane_shield_visual_and_pulse(hero)
	end
	if game.SwornSyncSpellPedestal then
		game.SwornSyncSpellPedestal()
	end
end

function game.SwornRestoreVanillaCast(heroId)
	spellRoomToken = spellRoomToken + 1
	cleanup_all_turrets(false)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	heroId = heroId or (hero and hero.ObjectId)
	if hero then
		consume_arcane_shield(hero, false)
		allowSwornSpellTraitRemoval = true
		if hero.Traits then
			for i = #hero.Traits, 1, -1 do
				local t = hero.Traits[i]
				if t and t.Name and SWORN_SPELL_SET[t.Name] then
					if game.RemoveTraitData then
						game.RemoveTraitData(hero, t)
					elseif game.RemoveTrait then
						game.RemoveTrait(hero, t.Name)
					end
				end
			end
		end
		allowSwornSpellTraitRemoval = false
	end
	purge_all_sworn_spell_hud_components()

	if heroId and game.IdExists and game.IdExists({ Id = heroId }) then
		if game.SwapWeapon then
			for _, sw in ipairs({ "WeaponSwornSpellAim", "WeaponSwornSpellInstant" }) do
				game.SwapWeapon({ Name = sw, SwapWeaponName = "WeaponCast", DestinationId = heroId, StompOriginalWeapon = true })
			end
		end
		if game.UnequipWeapon then
			game.UnequipWeapon({ Name = "WeaponSwornSpellAim", DestinationId = heroId, UnloadPackages = false })
			game.UnequipWeapon({ Name = "WeaponSwornSpellInstant", DestinationId = heroId, UnloadPackages = false })
		end
		if game.EquipWeapon then
			game.EquipWeapon({ Name = "WeaponCast", DestinationId = heroId, LoadPackages = false })
		end
		if game.MapState and game.MapState.EquippedWeapons then
			game.MapState.EquippedWeapons.WeaponSwornSpellAim = nil
			game.MapState.EquippedWeapons.WeaponSwornSpellInstant = nil
			game.MapState.EquippedWeapons.WeaponCast = true
		end
		if game.SetWeaponProperty then
			local disabled = game.SessionMapState and game.SessionMapState.WeaponsDisabled
			game.SetWeaponProperty({ WeaponName = "WeaponCast", DestinationId = heroId, Property = "Enabled", Value = not disabled })
			game.SetWeaponProperty({ WeaponName = "WeaponCast", DestinationId = heroId, Property = "AllowFire", Value = true })
		end
	end
	if game.SwornSyncSpellPedestal then
		game.SwornSyncSpellPedestal()
	end
end

-- =============================================================================
-- 4. Exact SWORN Spell Execution (All 4 Spells + All 12 Spell Hammers)
-- =============================================================================
local function cast_storm_call(hero, tx, ty, wname)
	local myRoom = spellRoomToken
	local hasMaelstrom = has_trait("SwornHammer_Spell_StormCall_Maelstrom")
	local hasPursuing = has_trait("SwornHammer_Spell_StormCall_PursuingStorm")
	local hasSurge = has_trait("SwornHammer_Spell_StormCall_StormSurge")

	local baseDmgMult = hasMaelstrom and 1.20 or 1.0
	local radiusMult = (hasMaelstrom and 1.35 or 1.0) * get_spell_apollo_area_mult()
	local delays = hasSurge
		and { 0.20, 0.32, 0.40, 0.33, 0.27, 0.22, 0.18, 0.15 }
		or { 0.08, 0.50, 0.50, 0.50, 0.50, 0.50, 0.50, 0.50 }

	local anchorId = game.SpawnObstacle({ Name = "BlankObstacle", LocationX = tx, LocationY = ty, Group = "FX_Terrain_Add" })
	if not anchorId or anchorId <= 0 then
		return
	end
	local originId = game.SpawnObstacle({ Name = "InvisibleTarget", LocationX = tx, LocationY = ty })
	game.SetAnimation({ Name = spell_vfx_name("SwornStormCallVortexFx"), DestinationId = anchorId })
	if radiusMult ~= 1.0 and game.SetScale then
		game.SetScale({ Id = anchorId, Fraction = radiusMult, Duration = 0 })
	end
	play_spell_sound("StormCall_Release", anchorId)

	local function run_storm()
		local curX, curY = tx, ty
		local pursueSpeed = 165.0
		local dt = 0.05

		for i, delay in ipairs(delays) do
			local elapsed = 0.0
			while elapsed < delay do
				if spellRoomToken ~= myRoom or not (game.IdExists and game.IdExists({ Id = anchorId })) then
					break
				end
				local step = math.min(dt, delay - elapsed)
				if hasPursuing and originId and originId > 0 and game.IdExists({ Id = originId }) then
					local _, ex, ey = find_nearest_enemy_from_point(curX, curY, 680)
					if ex and ey then
						local dx = ex - curX
						local dy = ey - curY
						local dist = math.sqrt(dx * dx + dy * dy)
						if dist > 8.0 then
							local moveDist = math.min(dist, pursueSpeed * step)
							curX = curX + (dx / dist) * moveDist
							curY = curY + (dy / dist) * moveDist
							game.Move({ Id = anchorId, DestinationId = originId, OffsetX = curX - tx, OffsetY = curY - ty, Duration = step })
						end
					end
				end
				game.wait(step)
				elapsed = elapsed + step
			end

			if spellRoomToken ~= myRoom or not (game.IdExists and game.IdExists({ Id = anchorId })) then
				break
			end
			local curHero = game.CurrentRun and game.CurrentRun.Hero
			if not curHero or not curHero.ObjectId or not game.IdExists({ Id = curHero.ObjectId }) then
				break
			end

			local surgeMult = hasSurge and ((25.0 + 3.0 * (i - 1)) / 25.0) or 1.0
			if i == 1 or i == 5 then
				play_spell_sound("StormCall_Thunder", anchorId)
			end
			local dp, tp = get_spell_derived_props("SwornStormCallStrike", wname)
			game.CreateProjectileFromUnit({
				Name = "SwornStormCallStrike",
				WeaponName = wname,
				Id = curHero.ObjectId,
				DestinationId = anchorId,
				FireFromTarget = true,
				DamageMultiplier = baseDmgMult * surgeMult,
				BlastRadiusModifier = radiusMult,
				ScaleMultiplier = radiusMult,
				DataProperties = dp,
				ThingProperties = tp,
			})
		end

		if spellRoomToken == myRoom and game.IdExists and game.IdExists({ Id = anchorId }) then
			game.wait(0.35)
		end
		if game.IdExists and game.IdExists({ Id = anchorId }) then
			play_spell_sound("StormCall_End", anchorId)
			game.Destroy({ Id = anchorId })
		end
		if originId and originId > 0 and game.IdExists and game.IdExists({ Id = originId }) then
			game.Destroy({ Id = originId })
		end
	end

	if game.thread and game.wait then
		game.thread(run_storm)
	end
end

local function cast_crystal_turret(hero, tx, ty, wname)
	local myRoom = spellRoomToken
	local hasDualCore = has_trait("SwornHammer_Spell_CrystalTurret_DualCore")
	local hasPiercing = has_trait("SwornHammer_Spell_CrystalTurret_PiercingShards")
	local hasRapidFire = has_trait("SwornHammer_Spell_CrystalTurret_RapidFire")
	local apolloMult = get_spell_apollo_area_mult()

	local duration = hasDualCore and 27.0 or 18.0
	local maxVolleys = hasDualCore and 9 or 6
	local interval = hasRapidFire and 0.60 or 1.50
	if hasRapidFire then
		maxVolleys = math.floor(maxVolleys * 2.5 + 0.5)
	end
	local dmgMult = hasRapidFire and 0.55 or 1.0
	local projName = hasPiercing and "SwornCrystalTurretShardPiercing" or "SwornCrystalTurretShard"
	local shotsPerVolley = hasDualCore and 2 or 1
	local effRangeX = SWORN_TURRET_RANGE_X * apolloMult

	-- Prune dead entries and enforce concurrent cap (4)
	for i = #activeTurrets, 1, -1 do
		local e = activeTurrets[i]
		if e.expired or not (e.turretId and game.IdExists and game.IdExists({ Id = e.turretId })) then
			table.remove(activeTurrets, i)
		end
	end
	while #activeTurrets >= SWORN_TURRET_CAP do
		local oldest = table.remove(activeTurrets, 1)
		expire_turret_entry(oldest, true)
	end

	local turretId = game.SpawnObstacle({ Name = "SwornCrystalTurretUnit", LocationX = tx, LocationY = ty, Group = "Standing" })
	if not turretId or turretId <= 0 then
		return
	end
	game.SetupObstacle({ Name = "SwornCrystalTurretUnit", ObjectId = turretId })
	game.SetAnimation({ Name = "Sworn_CrystalTurret_Idle", DestinationId = turretId })
	if game.CreateAnimation then
		game.CreateAnimation({ Name = spell_vfx_name("SwornCrystalTurretSummonFlashFx"), DestinationId = turretId })
	end
	play_spell_sound("CrystalTurret_Start", turretId)

	local ringId = game.SpawnObstacle({ Name = "BlankObstacle", LocationX = tx, LocationY = ty, Group = "FX_Terrain_Add" })
	if ringId and ringId > 0 then
		game.SetAnimation({ Name = spell_vfx_name("SwornCrystalTurretRangeRingFx"), DestinationId = ringId })
		if apolloMult ~= 1.0 and game.SetScale then
			game.SetScale({ Id = ringId, Fraction = apolloMult, Duration = 0 })
		end
	end

	local entry = { turretId = turretId, ringId = ringId, expired = false }
	table.insert(activeTurrets, entry)

	local function run_turret()
		local elapsed = 0.0
		local volleysFired = 0
		local cooldown = 0.35
		local pollDt = 0.10

		while not entry.expired and spellRoomToken == myRoom and elapsed < duration and volleysFired < maxVolleys do
			if not (game.IdExists and game.IdExists({ Id = turretId })) then
				break
			end
			local curHero = game.CurrentRun and game.CurrentRun.Hero
			if not curHero or not curHero.ObjectId or not game.IdExists({ Id = curHero.ObjectId }) then
				break
			end

			if cooldown <= 0 then
				local tloc = game.GetLocation and game.GetLocation({ Id = turretId })
				local curTx = (tloc and tloc.X) or tx
				local curTy = (tloc and tloc.Y) or ty
				-- Match exact elliptical footprint of SwornCrystalTurretRangeRingFx (radiusX=650*apolloMult, scaleY=0.56)
				local targetId, ex, ey = find_nearest_enemy_in_ellipse(curTx, curTy, effRangeX, SWORN_TURRET_RANGE_SCALE_Y)
				if targetId and ex and ey then
					volleysFired = volleysFired + 1
					cooldown = interval
					local aimDeg = (game.GetAngleBetween and game.GetAngleBetween({ Id = turretId, DestinationId = targetId }))
						or math.deg(math.atan2(-(ey - curTy), ex - curTx))
					if game.SetAnimation then
						game.SetAnimation({ Name = "Sworn_CrystalTurret_Fire", DestinationId = turretId })
					end
					play_spell_sound("CrystalTurret_Pulse", turretId)

					for shotIdx = 1, shotsPerVolley do
						if shotIdx > 1 then
							game.wait(0.09)
							elapsed = elapsed + 0.09
							if entry.expired or spellRoomToken ~= myRoom or not game.IdExists({ Id = turretId }) then
								break
							end
							local tid2, ex2, ey2 = find_nearest_enemy_in_ellipse(curTx, curTy, effRangeX, SWORN_TURRET_RANGE_SCALE_Y)
							if tid2 and ex2 and ey2 then
								aimDeg = (game.GetAngleBetween and game.GetAngleBetween({ Id = turretId, DestinationId = tid2 }))
									or math.deg(math.atan2(-(ey2 - curTy), ex2 - curTx))
							end
							play_spell_sound("CrystalTurret_Pulse", turretId)
						end
						local dp, tp = get_spell_derived_props(projName, wname)
						game.CreateProjectileFromUnit({
							Name = projName,
							WeaponName = wname,
							Id = curHero.ObjectId,
							DestinationId = turretId,
							FireFromTarget = true,
							Angle = aimDeg,
							DamageMultiplier = dmgMult,
							ScaleMultiplier = apolloMult,
							DataProperties = dp,
							ThingProperties = tp,
						})
					end
				end
			end

			game.wait(pollDt)
			elapsed = elapsed + pollDt
			cooldown = cooldown - pollDt
		end

		expire_turret_entry(entry, true)
	end

	if game.thread and game.wait then
		game.thread(run_turret)
	end
end

local function cast_black_hole(hero, tx, ty, wname)
	local myRoom = spellRoomToken
	local hasCollapse = has_trait("SwornHammer_Spell_BlackHole_Collapse")
	local hasEventHorizon = has_trait("SwornHammer_Spell_BlackHole_EventHorizon")
	local hasSupermassive = has_trait("SwornHammer_Spell_BlackHole_Supermassive")

	local radiusMult = (hasSupermassive and 1.25 or 1.0) * get_spell_apollo_area_mult()
	local dmgMult = hasSupermassive and 1.15 or 1.0
	local effRadius = 330.0 * radiusMult

	local function run_cycle(cycleMult)
		if spellRoomToken ~= myRoom then
			return
		end
		local curHero = game.CurrentRun and game.CurrentRun.Hero
		if not curHero or not curHero.ObjectId or not game.IdExists({ Id = curHero.ObjectId }) then
			return
		end

		local marker = game.SpawnObstacle({ Name = "BlankObstacle", LocationX = tx, LocationY = ty, Group = "FX_Standing_Add" })
		if not marker or marker <= 0 then
			return
		end
		game.SetAnimation({ Name = spell_vfx_name("SwornBlackHolePullVortexFx"), DestinationId = marker })
		if radiusMult ~= 1.0 and game.SetScale then
			game.SetScale({ Id = marker, Fraction = radiusMult, Duration = 0 })
		end
		play_spell_sound("BlackHole_Start", marker)

		-- Initial pull hit (30 base damage)
		local pullDp, pullTp = get_spell_derived_props("SwornBlackHolePullHit", wname)
		game.CreateProjectileFromUnit({
			Name = "SwornBlackHolePullHit",
			WeaponName = wname,
			Id = curHero.ObjectId,
			DestinationId = marker,
			FireFromTarget = true,
			DamageMultiplier = dmgMult * cycleMult,
			BlastRadiusModifier = radiusMult,
			DataProperties = pullDp,
			ThingProperties = pullTp,
		})

		-- Pull non-boss enemies smoothly toward center over 0.45s (3 pulses) & count for Collapse
		local seenEnemies = {}
		local pulledCount = 0
		for pulse = 1, 3 do
			if spellRoomToken ~= myRoom or not game.IdExists({ Id = marker }) then
				break
			end
			local victims = get_enemies_in_ellipse(tx, ty, effRadius, 0.58)
			for _, item in ipairs(victims) do
				local eid = item.enemy.ObjectId
				if not seenEnemies[eid] then
					seenEnemies[eid] = true
					pulledCount = pulledCount + 1
				end
				if not item.enemy.IsBoss and not item.enemy.IgnoreForces and item.dist > 34 and game.ApplyForce then
					local pullAng = math.deg(math.atan2(-(ty - item.y), tx - item.x))
					local pullSpeed = math.min(620, math.max(160, item.dist * 1.65))
					game.ApplyForce({ Id = eid, Speed = pullSpeed, Angle = pullAng })
				end
			end
			game.wait(0.15)
		end

		-- Detonation at t = 0.45s (105 base + 20 per enemy with Collapse)
		if spellRoomToken == myRoom and game.IdExists({ Id = marker }) then
			curHero = game.CurrentRun and game.CurrentRun.Hero
			if curHero and curHero.ObjectId and game.IdExists({ Id = curHero.ObjectId }) then
				local collapseMult = hasCollapse and ((105.0 + 20.0 * pulledCount) / 105.0) or 1.0
				local expDp, expTp = get_spell_derived_props("SwornBlackHoleExplosion", wname)
				game.CreateProjectileFromUnit({
					Name = "SwornBlackHoleExplosion",
					WeaponName = wname,
					Id = curHero.ObjectId,
					DestinationId = marker,
					FireFromTarget = true,
					DamageMultiplier = dmgMult * cycleMult * collapseMult,
					BlastRadiusModifier = radiusMult,
					ScaleMultiplier = radiusMult,
					DataProperties = expDp,
					ThingProperties = expTp,
				})
			end
		end

		game.wait(0.15)
		if game.IdExists and game.IdExists({ Id = marker }) then
			game.Destroy({ Id = marker })
		end
	end

	if game.thread and game.wait then
		game.thread(function()
			run_cycle(1.0)
			if hasEventHorizon and spellRoomToken == myRoom then
				game.wait(0.25)
				run_cycle(0.80)
			end
		end)
	end
end

local function cast_arcane_shield(hero, tx, ty, wname)
	if not hero or not hero.ObjectId or not game.IdExists({ Id = hero.ObjectId }) then
		return
	end
	local apolloMult = get_spell_apollo_area_mult()
	local marker = game.SpawnObstacle({ Name = "BlankObstacle", LocationX = tx, LocationY = ty, Group = "FX_Terrain_Add" })
	if marker and marker > 0 then
		game.SetAnimation({ Name = spell_vfx_name("SwornArcaneShieldCastFx"), DestinationId = marker })
		if apolloMult ~= 1.0 and game.SetScale then
			game.SetScale({ Id = marker, Fraction = apolloMult, Duration = 0 })
		end
		play_spell_sound("ArcaneShield_Start", marker)
		if game.thread and game.wait then
			game.thread(function()
				game.wait(0.65)
				if game.IdExists and game.IdExists({ Id = marker }) then
					game.Destroy({ Id = marker })
				end
			end)
		end
	else
		play_spell_sound("ArcaneShield_Start", hero.ObjectId)
	end

	-- Apply shield if Monk is inside the 360*apolloMult px arcane ward radius
	local wardRadius = 360.0 * apolloMult
	local hloc = game.GetLocation and game.GetLocation({ Id = hero.ObjectId })
	local inRange = true
	if hloc and hloc.X and hloc.Y then
		local dx = hloc.X - tx
		local dy = (hloc.Y - ty) / 0.58
		inRange = (dx * dx + dy * dy) <= (wardRadius * wardRadius)
	end
	if not inRange then
		return
	end

	-- Reapplying Arcane Shield while already shielded triggers Shatter immediately and refreshes the ward!
	if hero.SwornArcaneShieldActive then
		consume_arcane_shield(hero, true)
	end

	hero.SwornArcaneShieldActive = true
	ensure_arcane_shield_visual_and_pulse(hero)
end

-- =============================================================================
-- 5. Weapon Charge & Fire Callbacks (50 Mana Cost, No Charged Version)
-- =============================================================================
function game.SwornOnMonkSpellAimStart(triggerArgs, weaponData)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId or not is_monk_active() then
		return
	end
	game.SwornSyncMonkSpellReticle(hero.ObjectId)
	local wname = (weaponData and weaponData.Name) or "WeaponSwornSpellAim"
	local cost = get_spell_mana_cost(wname)
	if not can_afford_spell(hero, cost) and game.WeaponFailedNoManaPresentation then
		game.WeaponFailedNoManaPresentation(weaponData or game.WeaponData[wname], { Force = true })
	end
end

function game.SwornOnMonkSpellFired(owner, weaponData, functionArgs, triggerArgs)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId or not is_monk_active() then
		return
	end
	if game.SessionMapState and game.SessionMapState.WeaponsDisabled then
		return
	end

	local wname = (weaponData and weaponData.Name) or "WeaponSwornSpellAim"
	local cost = get_spell_mana_cost(wname)
	if not can_afford_spell(hero, cost) then
		if game.WeaponFailedNoManaPresentation then
			game.WeaponFailedNoManaPresentation(weaponData or game.WeaponData[wname], { Force = true })
		end
		return
	end

	if cost > 0 and game.ManaDelta then
		game.ManaDelta(-cost)
	end
	play_spell_sound("Monk_Exertion_Medium", hero.ObjectId)

	local spellId = game.SwornGetSelectedMonkSpell()
	local spec = SWORN_SPELL_SPECS[spellId]
	if not spec then
		return
	end

	local hloc = game.GetLocation and game.GetLocation({ Id = hero.ObjectId }) or { X = 0, Y = 0 }
	local tx = triggerArgs and (triggerArgs.ProjectileX or triggerArgs.LocationX)
	local ty = triggerArgs and (triggerArgs.ProjectileY or triggerArgs.LocationY)

	if spellId == "SwornSpell_CrystalTurret" or not tx or not ty then
		local ang = game.GetAngle and game.GetAngle({ Id = hero.ObjectId }) or 0
		local rad = math.rad(ang)
		local dist = spec.InitialOffset or 130
		tx = (hloc.X or 0) + math.cos(rad) * dist
		ty = (hloc.Y or 0) - math.sin(rad) * dist
	end

	if spellId == "SwornSpell_StormCall" then
		cast_storm_call(hero, tx, ty, wname)
	elseif spellId == "SwornSpell_CrystalTurret" then
		cast_crystal_turret(hero, tx, ty, wname)
	elseif spellId == "SwornSpell_BlackHole" then
		cast_black_hole(hero, tx, ty, wname)
	elseif spellId == "SwornSpell_ArcaneShield" then
		cast_arcane_shield(hero, tx, ty, wname)
	end
end

-- =============================================================================
-- 6. Hub_PreRun 2nd Pedestal (Beside 1st SWORN Weapon Pedestal)
-- =============================================================================
function game.SwornSyncSpellPedestal()
	if not (game.CurrentHubRoom and game.CurrentHubRoom.Name == "Hub_PreRun") then
		return
	end
	if not game.MapState then
		return
	end
	local pedId = game.MapState.SwornSpellPedestalId
	local bookId = game.MapState.SwornSpellPedestalBookId
	if not pedId or not (game.IdExists and game.IdExists({ Id = pedId })) then
		return
	end

	local unlocked = (game.IsWeaponUnlocked and game.IsWeaponUnlocked("WeaponSworn"))
		or (game.SwornIsWeaponUnlocked and game.SwornIsWeaponUnlocked())
	local monkEquipped = is_monk_active() and unlocked
	local alpha = unlocked and 1.0 or 0.35

	game.SetAlpha({ Id = pedId, Fraction = alpha, Duration = 0.15 })
	if bookId and game.IdExists({ Id = bookId }) then
		game.SetAlpha({ Id = bookId, Fraction = alpha, Duration = 0.15 })
	end

	if game.StopAnimation then
		game.StopAnimation({ Name = "SwornSpellPedestalBlueAuraFx", DestinationId = pedId })
		game.StopAnimation({ Name = "SwornSpellPedestalBlueFlameFx", DestinationId = pedId })
		for _, sid in ipairs(SWORN_SPELL_ORDER) do
			local sp = SWORN_SPELL_SPECS[sid]
			if sp and sp.PedestalOrb then
				game.StopAnimation({ Name = sp.PedestalOrb, DestinationId = pedId })
			end
		end
	end

	local prevBookOpen = game.MapState.SwornSpellBookOpenState
	if monkEquipped then
		if game.UseableOn then
			game.UseableOn({ Id = pedId })
		end
		if bookId and game.IdExists({ Id = bookId }) and game.SetAnimation then
			if prevBookOpen == false then
				game.SetAnimation({ Name = "Sworn_MotifBook_Opening", DestinationId = bookId })
			elseif prevBookOpen == nil then
				game.SetAnimation({ Name = "Sworn_MotifBook_Open", DestinationId = bookId })
			end
		end
		game.MapState.SwornSpellBookOpenState = true
		local selected = game.SwornGetSelectedMonkSpell()
		local spec = SWORN_SPELL_SPECS[selected]
		if game.CreateAnimation then
			game.CreateAnimation({ Name = "SwornSpellPedestalBlueAuraFx", DestinationId = pedId })
			if spec and spec.PedestalOrb then
				game.CreateAnimation({ Name = spec.PedestalOrb, DestinationId = pedId })
			end
		end
	else
		if game.UseableOff then
			game.UseableOff({ Id = pedId })
		end
		if bookId and game.IdExists({ Id = bookId }) and game.SetAnimation then
			if prevBookOpen == true then
				game.SetAnimation({ Name = "Sworn_MotifBook_Closing", DestinationId = bookId })
			elseif prevBookOpen == nil then
				game.SetAnimation({ Name = "Sworn_MotifBook_Closed", DestinationId = bookId })
			end
		end
		game.MapState.SwornSpellBookOpenState = false
	end
end

local function spawn_hub_spell_pedestal()
	if not (game.CurrentHubRoom and game.CurrentHubRoom.Name == "Hub_PreRun") then
		return
	end
	if not game.MapState then
		return
	end
	game.LoadPackages({
		Names = {
			"Sworn_Pedestal_Albedo",
			"Sworn_MotifBook_Albedo",
			"Sworn_CrystalTurret_Albedo",
			"JarlUlsfark-SWORNConstructs_MonkSpells",
		},
	})

	if not (game.MapState.SwornSpellPedestalId and game.IdExists({ Id = game.MapState.SwornSpellPedestalId })) then
		local pedId = game.SpawnObstacle({
			Name = "SwornSpellPedestal",
			LocationX = SWORN_SPELL_PEDESTAL_X,
			LocationY = SWORN_SPELL_PEDESTAL_Y,
			Group = "Standing",
		})
		if pedId and pedId > 0 then
			local pedObj = {
				Name = "SwornSpellPedestal",
				ObjectId = pedId,
				UseText = "UseSwornSpellPedestal",
				OnUsedFunctionName = "SwornOpenSpellSelectScreen",
				UseSound = "/SFX/Menu Sounds/MirrorMenuOpen",
			}
			game.SetupObstacle(pedObj)
			if game.AttachLua then
				game.AttachLua({ Id = pedId, Table = pedObj })
			end
			if game.MapState.ActiveObstacles then
				game.MapState.ActiveObstacles[pedId] = pedObj
			end
			game.MapState.SwornSpellPedestalId = pedId
		end
	end

	if not (game.MapState.SwornSpellPedestalBookId and game.IdExists({ Id = game.MapState.SwornSpellPedestalBookId })) then
		local bookId = game.SpawnObstacle({
			Name = "SwornSpellPedestalBook",
			LocationX = SWORN_SPELL_PEDESTAL_X,
			LocationY = SWORN_SPELL_PEDESTAL_Y,
			Group = "Standing",
		})
		if bookId and bookId > 0 then
			game.SetupObstacle({ Name = "SwornSpellPedestalBook", ObjectId = bookId })
			game.MapState.SwornSpellPedestalBookId = bookId
		end
	end

	game.SwornSyncSpellPedestal()
end

-- =============================================================================
-- 7. Aspect-Style Monk Spell Selection Screen (SwornSpellSelectScreen)
--    Includes bottom-left Victory / Fear Stats Banner (vanilla + Zagreus' Journey)
-- =============================================================================
local function make_stat_label_args()
	return {
		Font = "LatoMedium",
		FontSize = 17,
		Color = { 241, 241, 241, 255 },
		ShadowBlur = 0,
		ShadowColor = { 0, 0, 0, 1 },
		ShadowOffset = { 0, 2 },
		OutlineThickness = 2,
		OutlineColor = { 0, 0, 0, 1 },
		Justification = "Left",
		TextSymbolScale = 0.8,
	}
end

local function make_stat_value_args()
	return {
		Color = { 1.000, 0.910, 0.510, 1.0 },
		FontSize = 21,
		Font = "NumericP22UndergroundSCMedium",
		ShadowBlur = 0,
		ShadowColor = { 0, 0, 0, 1 },
		ShadowOffset = { 0, 2 },
		OutlineThickness = 2,
		OutlineColor = { 0, 0, 0, 1 },
		Justification = "Right",
	}
end

local function build_spell_select_screen_def()
	local baseUpgrade = (game.ScreenData and game.ScreenData.WeaponUpgradeScreen) or {}
	local uc = (game.ScreenData and game.ScreenData.UpgradeChoice) or {}
	local ui = game.UIData or {}
	local cx = game.ScreenCenterX or 960
	local cy = game.ScreenCenterY or 540
	local hasZJ = has_zagreus_journey()

	local compData = {
		DefaultGroup = "Combat_Menu",
		UseNativeScreenCenter = true,
		Order = {
			"BackgroundDim",
			"Background",
			"ActionBarBackground",
			"PreviewAura",
			"PreviewOrb",
			"StatsBox",
		},
		BackgroundDim = {
			Graphic = "rectangle01",
			ScaleX = 10.0,
			ScaleY = 20.0,
			X = cx,
			Y = cy,
			Color = { 0.090, 0.055, 0.157, 0.6 },
		},
		Background = {
			AnimationName = "WeaponUpgradeIn",
			X = cx,
			Y = cy,
			Alpha = 1,
			Children = {
				TitleText = {
					TextArgs = {
						Font = "P22UndergroundSCMedium",
						FontSize = 25,
						OffsetX = -747,
						OffsetY = 120,
						Justification = "Center",
						Color = game.Color and game.Color.White or { 255, 255, 255, 255 },
						ShadowBlur = 0,
						ShadowColor = { 0, 0, 0, 1 },
						ShadowOffset = { 0, 2 },
					},
				},
				TitleFlavorText = {
					TextArgs = {
						UseDescription = true,
						Font = "LatoItalic",
						FontSize = 17,
						Width = 340,
						OffsetX = -747,
						OffsetY = 152,
						Justification = "Center",
						Color = { 1, 1, 1, 0.65 },
						ShadowBlur = 0,
						ShadowColor = { 0, 0, 0, 0 },
						ShadowOffset = { 0, 2 },
					},
				},
			},
		},
		PreviewAura = {
			Graphic = "BlankObstacle",
			AnimationName = "SwornSpellPreviewAuraFx",
			X = 213,
			Y = 400,
			Alpha = 0.0,
			AlphaTarget = 1.0,
			AlphaTargetDuration = 0.35,
			Group = "Combat_Menu_Overlay_Additive",
		},
		PreviewOrb = {
			Graphic = "BlankObstacle",
			X = 213,
			Y = 400,
			Alpha = 0.0,
			AlphaTarget = 1.0,
			AlphaTargetDuration = 0.35,
			Group = "Combat_Menu_Overlay",
		},
		StatsBox = {
			AnimationName = hasZJ
				and "NikkelM-HadesBiomesCrossroads\\GUI\\Screens\\WeaponUpgrade\\StatsBacking"
				or "GUI\\Screens\\WeaponUpgrade\\StatsBacking",
			X = 215,
			Y = hasZJ and 845 or 808,
			Alpha = 0.0,
			AlphaTarget = 1.0,
			AlphaTargetDuration = 0.4,
		},
		ClearsLabel = {
			X = 44,
			Y = 785,
			Text = "WeaponUpgradeScreen_Clears",
			TextArgs = make_stat_label_args(),
		},
		ClearsValue = {
			X = 380,
			Y = 785,
			TextArgs = make_stat_value_args(),
		},
		UnderworldClearTimeRecordLabel = {
			X = 44,
			Y = 835,
			Text = "WeaponUpgradeScreen_ClearTimeRecord_Underworld",
			TextArgs = make_stat_label_args(),
		},
		UnderworldClearTimeRecordValue = {
			X = 380,
			Y = 835,
			TextArgs = make_stat_value_args(),
		},
		UnderworldShrinePointRecordLabel = {
			X = 44,
			Y = 865,
			Text = "WeaponUpgradeScreen_ShrinePointRecord_Underworld",
			TextArgs = make_stat_label_args(),
		},
		UnderworldShrinePointRecordValue = {
			X = 380,
			Y = 865,
			TextArgs = make_stat_value_args(),
		},
		SurfaceClearTimeRecordLabel = {
			X = 44,
			Y = 905,
			Text = "WeaponUpgradeScreen_ClearTimeRecord_Surface",
			TextArgs = make_stat_label_args(),
		},
		SurfaceClearTimeRecordValue = {
			X = 380,
			Y = 905,
			TextArgs = make_stat_value_args(),
		},
		SurfaceShrinePointRecordLabel = {
			X = 44,
			Y = 935,
			Text = "WeaponUpgradeScreen_ShrinePointRecord_Surface",
			TextArgs = make_stat_label_args(),
		},
		SurfaceShrinePointRecordValue = {
			X = 380,
			Y = 935,
			TextArgs = make_stat_value_args(),
		},
		ActionBarBackground = {
			AnimationName = "GUI\\ActionBar",
			X = cx,
			Y = ui.ActionBarY or 1040,
			UseScreenScaleX = true,
		},
		ActionBar = {
			X = ui.ContextualButtonXRight or 1780,
			Y = ui.ContextualButtonY or 1042,
			AutoAlignContextualButtons = true,
			AutoAlignJustification = "Right",
			ChildrenOrder = { "CloseButton", "SelectButton" },
			Children = {
				SelectButton = {
					Graphic = "ContextualActionButton",
					Alpha = 0.0,
					Data = {},
					Text = "Menu_ChangeAspect",
					TextArgs = ui.ContextualButtonFormatRight,
				},
				CloseButton = {
					Graphic = "ContextualActionButton",
					Data = {
						OnMouseOverFunctionName = "MouseOverContextualAction",
						OnMouseOffFunctionName = "MouseOffContextualAction",
						OnPressedFunctionName = "CloseSwornSpellSelectScreen",
						ControlHotkeys = { "Cancel" },
					},
					Text = "Menu_Exit",
					TextArgs = ui.ContextualButtonFormatRight,
				},
			},
		},
	}

	if hasZJ then
		compData.ModsNikkelMHadesBiomesFastestTimeRecordLabel = {
			X = 44,
			Y = 980,
			Text = "WeaponUpgradeScreen_ClearTimeRecord_ModsNikkelMHadesBiomesModdedRoute",
			TextArgs = make_stat_label_args(),
		}
		compData.ModsNikkelMHadesBiomesFastestTimeRecordValue = {
			X = 380,
			Y = 980,
			TextArgs = make_stat_value_args(),
		}
		compData.ModsNikkelMHadesBiomesHighestShrinePointsRecordLabel = {
			X = 44,
			Y = 1010,
			Text = "WeaponUpgradeScreen_ShrinePointRecord_ModsNikkelMHadesBiomesModdedRoute",
			TextArgs = make_stat_label_args(),
		}
		compData.ModsNikkelMHadesBiomesHighestShrinePointsRecordValue = {
			X = 380,
			Y = 1010,
			TextArgs = make_stat_value_args(),
		}
	end

	return {
		Name = "SwornSpellSelectScreen",
		BlockPause = true,
		HasZagreusJourney = hasZJ,
		Components = {},
		OpenSound = "/SFX/Menu Sounds/MirrorMenuOpen",
		CloseSound = "/SFX/Menu Sounds/AspectMenuClose",
		GamepadNavigation = baseUpgrade.GamepadNavigation and game.DeepCopyTable(baseUpgrade.GamepadNavigation) or {
			FreeFormSelectWrapY = false,
			FreeFormSelectGridLock = true,
			FreeFormSelectStepDistance = 8,
			FreeFormSelectSuccessDistanceStep = 8,
			FreeFormSelectRepeatDelay = 0.6,
			FreeFormSelectRepeatInterval = 0.1,
			FreeFormSelecSearchFromId = 0,
		},
		ItemStartX = 970,
		ItemStartY = 185,
		ItemSpacingY = 225,
		TooltipOffsetX = 710,
		DefaultGroup = "Combat_Menu",
		EquippedIcon = baseUpgrade.EquippedIcon and game.DeepCopyTable(baseUpgrade.EquippedIcon) or {
			Name = "BlankObstacle",
			Animation = "ActiveAspectLoop",
			Group = "Combat_Menu_Additive",
			Alpha = 0.0,
			Scale = 1.2,
			OffsetX = -504,
			OffsetY = -54,
		},
		Highlight = {
			Name = "BlankObstacle",
			Group = "Combat_Menu",
		},
		ButtonSlotData = baseUpgrade.ButtonSlotData and game.DeepCopyTable(baseUpgrade.ButtonSlotData) or {
			Graphic = (uc.PurchaseButton and uc.PurchaseButton.Name) or "BoonSlotBase",
			GroupName = "Combat_Menu",
			ChildrenOrder = { "InfoBoxIcon", "InfoBoxFrame" },
			Children = {
				InfoBoxIcon = {
					Graphic = "BlankObstacle",
					Scale = (uc.Icon and uc.Icon.Scale) or 0.85,
					OffsetX = uc.IconOffsetX or -320,
					OffsetY = uc.IconOffsetY or 0,
					Alpha = 0.0,
					AlphaTarget = 1.0,
					AlphaTargetDuration = 0.35,
				},
				InfoBoxFrame = {
					Graphic = "BlankObstacle",
					Animation = "Frame_Boon_Menu_Rare",
					Scale = (uc.Frame and uc.Frame.Scale) or 0.85,
					OffsetX = uc.IconOffsetX or -320,
					OffsetY = uc.IconOffsetY or 0,
					Alpha = 0.0,
					AlphaTarget = 1.0,
					AlphaTargetDuration = 0.35,
				},
				InfoBoxName = { TextArgs = uc.TitleText },
				InfoBoxRarity = { TextArgs = uc.RarityText },
				InfoBoxDescription = { TextArgs = uc.DescriptionText },
				InfoBoxStatLineLeft = { TextArgs = uc.StatLineLeft },
				InfoBoxStatLineRight = { TextArgs = uc.StatLineRight },
				InfoBoxFlavor = { TextArgs = uc.FlavorText },
			},
		},
		ComponentData = compData,
	}
end

local function update_spell_stats_banner(screen, spellId)
	if not screen or not screen.Components or not spellId then
		return
	end
	local components = screen.Components
	local stat = game.GameState and game.GameState.LifetimeTraitStats and game.GameState.LifetimeTraitStats[spellId]

	local function set_val(compName, val)
		local c = components[compName]
		if c and c.Id then
			game.ModifyTextBox({ Id = c.Id, Text = (val ~= nil and tostring(val)) or " " })
		end
	end

	set_val("ClearsValue", stat and stat.ClearCount)
	set_val("UnderworldClearTimeRecordValue", stat and stat.FastestTimeUnderworld and game.GetTimerString and game.GetTimerString(stat.FastestTimeUnderworld, 2))
	set_val("UnderworldShrinePointRecordValue", stat and stat.HighestShrinePointsUnderworld)
	set_val("SurfaceClearTimeRecordValue", stat and stat.FastestTimeSurface and game.GetTimerString and game.GetTimerString(stat.FastestTimeSurface, 2))
	set_val("SurfaceShrinePointRecordValue", stat and stat.HighestShrinePointsSurface)

	if screen.HasZagreusJourney then
		set_val("ModsNikkelMHadesBiomesFastestTimeRecordValue", stat and stat.ModsNikkelMHadesBiomesFastestTime and game.GetTimerString and game.GetTimerString(stat.ModsNikkelMHadesBiomesFastestTime, 2))
		set_val("ModsNikkelMHadesBiomesHighestShrinePointsRecordValue", stat and stat.ModsNikkelMHadesBiomesHighestShrinePoints)
	end
end

local function update_spell_select_buttons(screen)
	local components = screen.Components
	local selected = game.SwornGetSelectedMonkSpell()
	for idx = 1, #SWORN_SPELL_ORDER do
		local key = "PurchaseButton" .. idx
		local btn = components[key]
		if btn and btn.SpellId and components[key .. "EquippedIcon"] then
			local isEq = (btn.SpellId == selected)
			game.SetAlpha({ Id = components[key .. "EquippedIcon"].Id, Fraction = isEq and 1.0 or 0.0, Duration = 0.1 })
		end
	end
end

function game.SwornOpenSpellSelectScreen(usee, args)
	if not is_monk_active() then
		return
	end
	game.LoadPackages({
		Names = {
			"Sworn_MotifBook_Albedo",
			"Sworn_CrystalTurret_Albedo",
			"JarlUlsfark-SWORNConstructs_MonkSpells",
		},
	})

	if game.AltAspectRatioFramesShow then
		game.AltAspectRatioFramesShow()
	end

	local screen = build_spell_select_screen_def()
	if game.HideCombatUI then
		game.HideCombatUI(screen.Name)
	end
	if game.wait then
		game.wait(0.1)
	end
	game.OnScreenOpened(screen)
	game.CreateScreenFromData(screen, screen.ComponentData)
	screen.ItemStartX = screen.ItemStartX + (game.ScreenCenterNativeOffsetX or 0)
	screen.ItemStartY = screen.ItemStartY + (game.ScreenCenterNativeOffsetY or 0)

	local components = screen.Components
	game.ModifyTextBox({ Id = components.TitleText.Id, Text = "SwornSpellSelectScreen_Title" })
	game.ModifyTextBox({ Id = components.TitleFlavorText.Id, Text = "SwornSpellSelectScreen_Title", UseDescription = true })
	game.PlaySound({ Name = "/SFX/Menu Sounds/GeneralWhooshMENULoud" })

	local selectedSpell = game.SwornGetSelectedMonkSpell()
	local rarityColor = (game.Color and game.Color.BoonPatchRare) or { 96, 180, 255, 255 }

	for itemIndex, spellId in ipairs(SWORN_SPELL_ORDER) do
		local spec = SWORN_SPELL_SPECS[spellId]
		local rawTraitData = game.TraitData and game.TraitData[spellId]
		if spec and rawTraitData then
			local traitData = game.GetProcessedTraitData({ Unit = game.CurrentRun.Hero, TraitName = spellId, Rarity = "Rare" })
			if game.SetTraitTextData then
				game.SetTraitTextData(traitData)
			end

			local purchaseButtonKey = "PurchaseButton" .. itemIndex
			local slotData = game.DeepCopyTable(screen.ButtonSlotData)
			slotData.X = screen.ItemStartX
			slotData.Y = screen.ItemStartY + ((itemIndex - 1) * screen.ItemSpacingY)
			slotData.Alpha = 0.0
			slotData.AlphaTarget = 1.0
			slotData.AlphaTargetDuration = 0.35
			slotData.Animation = rawTraitData.InfoBackingAnimation or "WeaponSlotBase"

			local button = game.CreateComponentFromData(screen, slotData)
			components[purchaseButtonKey] = button
			button.OnPressedFunctionName = "HandleSwornSpellSelection"
			button.OnMouseOverFunctionName = "MouseOverSwornSpell"
			button.OnMouseOffFunctionName = "MouseOffSwornSpell"
			button.Screen = screen
			button.SpellId = spellId
			button.SpellSpec = spec
			button.TraitData = traitData
			game.SetInteractProperty({ DestinationId = button.Id, Property = "TooltipOffsetX", Value = screen.TooltipOffsetX })
			game.AttachLua({ Id = button.Id, Table = button })

			local highlight = game.ShallowCopyTable(screen.Highlight)
			highlight.X = button.X
			highlight.Y = button.Y
			components[purchaseButtonKey .. "Highlight"] = game.CreateScreenComponent(highlight)
			button.Highlight = components[purchaseButtonKey .. "Highlight"]

			-- Hidden description for keyword tooltip support
			game.CreateTextBox({
				Id = button.Id,
				Text = traitData.Name,
				UseDescription = true,
				Color = game.Color.Transparent,
				LuaKey = "TooltipData",
				LuaValue = traitData,
			})

			local equippedIcon = game.CreateScreenComponent(screen.EquippedIcon)
			components[purchaseButtonKey .. "EquippedIcon"] = equippedIcon
			button.EquippedIcon = equippedIcon
			game.Attach({ Id = equippedIcon.Id, DestinationId = button.Id, OffsetX = screen.EquippedIcon.OffsetX, OffsetY = screen.EquippedIcon.OffsetY })

			local childrenNames = game.GetAllKeys(slotData.Children)
			for _, name in pairs(childrenNames) do
				if game.Contains(slotData.ChildrenOrder, name) then
					slotData.ChildrenOrder[game.GetKey(slotData.ChildrenOrder, name)] = name .. itemIndex
				end
				slotData.Children[name .. itemIndex] = slotData.Children[name]
				slotData.Children[name] = nil
			end
			game.AttachChildrenFromData(screen, button, slotData, screen)

			if spec.Icon then
				game.SetAnimation({ Name = spec.Icon, DestinationId = components["InfoBoxIcon" .. itemIndex].Id })
				game.SetAlpha({ Id = components["InfoBoxIcon" .. itemIndex].Id, Fraction = 1.0, Duration = 0.2 })
				game.SetAlpha({ Id = components["InfoBoxFrame" .. itemIndex].Id, Fraction = 1.0, Duration = 0.2 })
			end
			game.SetAnimation({ DestinationId = components["InfoBoxFrame" .. itemIndex].Id, Name = "Frame_Boon_Menu_Rare" })

			game.ModifyTextBox({
				Id = components["InfoBoxName" .. itemIndex].Id,
				Text = spellId,
				LuaKey = "TooltipData",
				LuaValue = traitData,
				Color = rarityColor,
			})
			game.ModifyTextBox({
				Id = components["InfoBoxRarity" .. itemIndex].Id,
				Text = "",
				Color = rarityColor,
			})
			game.ModifyTextBox({
				Id = components["InfoBoxDescription" .. itemIndex].Id,
				Text = spellId,
				UseDescription = true,
				LuaKey = "TooltipData",
				LuaValue = traitData,
			})
			if traitData.StatLines and traitData.StatLines[1] then
				local statLine = traitData.StatLines[1]
				game.ModifyTextBox({
					Id = components["InfoBoxStatLineLeft" .. itemIndex].Id,
					AppendToId = components["InfoBoxDescription" .. itemIndex].Id,
					Text = statLine,
					LuaKey = "TooltipData",
					LuaValue = traitData,
					FadeTarget = 1.0,
				})
				game.ModifyTextBox({
					Id = components["InfoBoxStatLineRight" .. itemIndex].Id,
					AppendToId = components["InfoBoxDescription" .. itemIndex].Id,
					Text = statLine,
					UseDescription = true,
					LuaKey = "TooltipData",
					LuaValue = traitData,
					FadeTarget = 1.0,
				})
			end
			if traitData.FlavorText then
				game.ModifyTextBox({
					Id = components["InfoBoxFlavor" .. itemIndex].Id,
					Text = traitData.FlavorText,
				})
			end

			if spellId == selectedSpell then
				game.SetAnimation({ Name = spec.PreviewOrb, DestinationId = components.PreviewOrb.Id })
				game.TeleportCursor({ OffsetX = (game.ScreenCenterX or 960) + 40, OffsetY = 20 + itemIndex * 220, ForceUseCheck = true })
			end
		end
	end

	update_spell_select_buttons(screen)
	update_spell_stats_banner(screen, selectedSpell)
	screen.KeepOpen = true
	screen.CanClose = true
	game.HandleScreenInput(screen)
end

function game.HandleSwornSpellSelection(screen, button)
	if not screen or not button or not button.SpellId then
		return
	end
	if game.SwornGetSelectedMonkSpell() == button.SpellId then
		return
	end

	game.GameState = game.GameState or {}
	game.GameState.SwornSelectedMonkSpell = button.SpellId
	screen.SpellChanged = true

	local spec = button.SpellSpec
	local switchFx = game.CreateScreenObstacle({
		Name = "BlankObstacle",
		X = 213 + (game.ScreenCenterNativeOffsetX or 0),
		Y = 400 + (game.ScreenCenterNativeOffsetY or 0),
		Group = "Combat_Menu_Overlay_Additive",
	})
	if switchFx and switchFx > 0 then
		game.SetAnimation({ Name = "WeaponUpgradeSwitchFx", DestinationId = switchFx })
		game.DestroyOnDelay({ Id = switchFx, 2.5 })
	end
	if spec and spec.SelectSoundKey then
		play_spell_sound(spec.SelectSoundKey)
	else
		game.PlaySound({ Name = "/Leftovers/SFX/PerfectTiming" })
	end

	local hero = game.CurrentRun and game.CurrentRun.Hero
	if hero and hero.ObjectId then
		game.SwornApplySelectedMonkSpell(hero.ObjectId)
	end

	update_spell_select_buttons(screen)
	update_spell_stats_banner(screen, button.SpellId)
	game.SetAlpha({ Id = screen.Components.SelectButton.Id, Fraction = 0, Duration = 0.1 })
	if button.EquippedIcon then
		game.SetAnimation({ DestinationId = button.EquippedIcon.Id, Name = "ActiveAspectFlash" })
	end
	if spec and spec.PreviewOrb and screen.Components.PreviewOrb then
		game.SetScale({ Id = screen.Components.PreviewOrb.Id, Fraction = 0.65 })
		game.SetScale({ Id = screen.Components.PreviewOrb.Id, Fraction = 1.0, Duration = 0.16, EaseIn = 0.9, EaseOut = 1.0 })
		game.SetAnimation({ Name = spec.PreviewOrb, DestinationId = screen.Components.PreviewOrb.Id })
	end
end

function game.MouseOverSwornSpell(button)
	local screen = button and button.Screen
	if not screen then
		return
	end
	if game.SwornGetSelectedMonkSpell() ~= button.SpellId then
		game.SetAlpha({ Id = screen.Components.SelectButton.Id, Fraction = 1, Duration = 0.1 })
	end
	game.PlaySound({ Name = "/SFX/Menu Sounds/GodBoonMenuToggle", Id = button.Id })
	if button.Highlight then
		game.SetAnimation({ DestinationId = button.Highlight.Id, Name = "BoonHighlightIn" })
	end
end

function game.MouseOffSwornSpell(button)
	local screen = button and button.Screen
	if not screen then
		return
	end
	game.SetAlpha({ Id = screen.Components.SelectButton.Id, Fraction = 0, Duration = 0.1 })
	if button.Highlight then
		game.SetAnimation({ DestinationId = button.Highlight.Id, Name = "BoonHighlightOut" })
	end
end

function game.CloseSwornSpellSelectScreen(screen)
	if not screen or not screen.CanClose then
		return
	end
	screen.CanClose = false
	if screen.Components and screen.Components.Background then
		game.SetAnimation({ DestinationId = screen.Components.Background.Id, Name = "WeaponUpgradeOut" })
	end
	game.PlaySound({ Name = "/SFX/Menu Sounds/GeneralWhooshMENULoudLow" })
	game.SetConfigOption({ Name = "ExclusiveInteractGroup", Value = nil })
	game.SetConfigOption({ Name = "FreeFormSelectStepDistance", Value = 16.0 })

	if screen.SpellChanged and game.RequestPreRunLoadoutChangeSave then
		game.RequestPreRunLoadoutChangeSave()
	end

	game.OnScreenCloseStarted(screen)
	game.CloseScreen(game.GetAllIds(screen.Components), 0.15)
	if game.AltAspectRatioFramesHide then
		game.AltAspectRatioFramesHide()
	end
	game.OnScreenCloseFinished(screen)
	if game.ShowCombatUI then
		game.ShowCombatUI(screen.Name)
	end
end

-- =============================================================================
-- 8. Combat, Unpurgeable Guard, Room & Hub Hooks
-- =============================================================================
if modutil and modutil.mod and modutil.mod.Path then
	modutil.mod.Path.Wrap("AssignWeaponKits", function(base, eventSource, args)
		local ret = base(eventSource, args)
		spawn_hub_spell_pedestal()
		return ret
	end)

	-- Ensure SWORN Spells are never treated as sellable/purgeable/sacrificable God Boons
	if game.IsGodTrait then
		modutil.mod.Path.Wrap("IsGodTrait", function(base, traitName, args)
			if traitName and SWORN_SPELL_SET[traitName] then
				return false
			end
			return base(traitName, args)
		end)
	end

	if game.GenerateSellTraitValues then
		modutil.mod.Path.Wrap("GenerateSellTraitValues", function(base, currentRoom, args)
			local ret = base(currentRoom, args)
			if currentRoom and currentRoom.SellValues then
				for spellId, _ in pairs(SWORN_SPELL_SET) do
					currentRoom.SellValues[spellId] = nil
				end
			end
			return ret
		end)
	end

	-- Hard in-run protection: prevent purging, selling, or sacrificing an active SWORN Spell during a run
	if game.RemoveTraitData then
		modutil.mod.Path.Wrap("RemoveTraitData", function(base, unit, trait, args)
			local hero = game.CurrentRun and game.CurrentRun.Hero
			if not allowSwornSpellTraitRemoval
				and unit == hero
				and trait and trait.Name and SWORN_SPELL_SET[trait.Name]
				and game.CurrentHubRoom == nil
				and is_monk_active()
			then
				return
			end
			return base(unit, trait, args)
		end)
	end

	modutil.mod.Path.Wrap("SetupMap", function(base, ...)
		spellRoomToken = spellRoomToken + 1
		cleanup_all_turrets(false)
		midnightPulseToken = midnightPulseToken + 1
		return base(...)
	end)

	modutil.mod.Path.Wrap("StartNewRun", function(base, prevRun, args)
		spellRoomToken = spellRoomToken + 1
		cleanup_all_turrets(false)
		midnightPulseToken = midnightPulseToken + 1
		local run = base(prevRun, args)
		if run and run.Hero then
			run.Hero.SwornArcaneShieldActive = nil
			if run.Hero.Weapons and run.Hero.Weapons.WeaponSworn then
				local selected = game.SwornGetSelectedMonkSpell()
				if not has_trait(selected) and game.AddTraitToHero then
					game.AddTraitToHero({
						TraitName = selected,
						SkipNewTraitHighlight = true,
						SkipUIUpdate = true,
					})
				end
			end
		end
		return run
	end)

	if game.LeaveRoom then
		modutil.mod.Path.Wrap("LeaveRoom", function(base, currentRun, door)
			spellRoomToken = spellRoomToken + 1
			cleanup_all_turrets(false)
			midnightPulseToken = midnightPulseToken + 1
			return base(currentRun, door)
		end)
	end

	if game.StartRoom then
		modutil.mod.Path.Wrap("StartRoom", function(base, currentRun, currentRoom)
			local ret = base(currentRun, currentRoom)
			local hero = currentRun and currentRun.Hero
			if hero and is_monk_active() and hero.SwornArcaneShieldActive then
				ensure_arcane_shield_visual_and_pulse(hero)
			end
			return ret
		end)
	end

	if game.AddTraitData then
		modutil.mod.Path.Wrap("AddTraitData", function(base, unit, traitData, args)
			local ret = base(unit, traitData, args)
			local hero = game.CurrentRun and game.CurrentRun.Hero
			if unit == hero and is_monk_active() and traitData and traitData.Name then
				local tn = traitData.Name
				if tn == "SwornHammer_Spell_StormCall_Maelstrom" or tn == "SwornHammer_Spell_BlackHole_Supermassive" then
					game.SwornSyncMonkSpellReticle(hero.ObjectId)
				elseif tn == "SwornHammer_Spell_ArcaneShield_DivineShielding" or tn == "SwornHammer_Spell_ArcaneShield_MidnightPulse" then
					if hero.SwornArcaneShieldActive then
						ensure_arcane_shield_visual_and_pulse(hero)
					end
				elseif string.sub(tn, 1, 5) == "Sworn" and string.sub(tn, -8) == "CastBoon" then
					game.SwornSyncMonkSpellReticle(hero.ObjectId)
					if hero.SwornArcaneShieldActive then
						ensure_arcane_shield_visual_and_pulse(hero)
					end
				end
			end
			return ret
		end)
	end

	-- Arcane Shield: Divine Shielding 100% block & base 50% damage reduction + Shatter on break
	modutil.mod.Path.Wrap("Damage", function(base, victim, triggerArgs)
		local hero = game.CurrentRun and game.CurrentRun.Hero
		if not (hero and victim == hero and hero.SwornArcaneShieldActive and triggerArgs) then
			return base(victim, triggerArgs)
		end
		if triggerArgs.PureDamage
			or triggerArgs.IsInvulnerable
			or (victim.InvulnerableFlags ~= nil and not game.IsEmpty(victim.InvulnerableFlags))
			or (game.SessionState and game.SessionState.BlockHeroDamage)
			or (triggerArgs.DamageAmount or 0) <= 0
		then
			return base(victim, triggerArgs)
		end

		if has_trait("SwornHammer_Spell_ArcaneShield_DivineShielding") then
			consume_arcane_shield(hero, true)
			if game.BlockedDamageInvulnerablePresentation and not triggerArgs.Silent then
				game.thread(game.BlockedDamageInvulnerablePresentation, victim, triggerArgs)
			end
			if game.CheckInvulnerabilityFrameTrigger then
				game.thread(game.CheckInvulnerabilityFrameTrigger, victim, triggerArgs)
			end
			return
		end

		local projData = triggerArgs.SourceProjectile and game.ProjectileData and game.ProjectileData[triggerArgs.SourceProjectile]
		if projData and projData.IgnoreAllModifiers then
			triggerArgs.DamageAmount = math.max(1, math.floor(triggerArgs.DamageAmount * 0.5 + 0.5))
			hero.SwornArcaneShieldAbsorbing = nil
		else
			hero.SwornArcaneShieldAbsorbing = true
		end
		local ok, ret = pcall(base, victim, triggerArgs)
		hero.SwornArcaneShieldAbsorbing = nil
		consume_arcane_shield(hero, true)
		if not ok then
			error(ret)
		end
		return ret
	end)

	-- Arcane Shield 50% incoming DR + Arcane Power (+15% outgoing damage while shielded) + Magic Staff Arcane Ailment (+40% Spell damage)
	modutil.mod.Path.Wrap("CalculateDamageMultipliers", function(base, attacker, victim, weaponData, triggerArgs)
		local mult = base(attacker, victim, weaponData, triggerArgs)
		local hero = game.CurrentRun and game.CurrentRun.Hero
		if not hero or not is_monk_active() then
			return mult
		end
		local factor = 1.0
		if victim == hero and attacker ~= hero and hero.SwornArcaneShieldAbsorbing then
			factor = factor * 0.5
		elseif attacker == hero and victim ~= hero then
			if hero.SwornArcaneShieldActive and has_trait("SwornHammer_Spell_ArcaneShield_ArcanePower") then
				factor = factor * 1.15
			end
			local wname = (triggerArgs and triggerArgs.SourceWeapon) or (weaponData and weaponData.Name)
			if (wname == "WeaponSwornSpellAim" or wname == "WeaponSwornSpellInstant")
				and has_trait("SwornHammer_MagicStaff_ArcaneAilment")
				and victim and victim.ActiveEffects and victim.ActiveEffects.SwornArcaneAilment
			then
				factor = factor * 1.40
			end
		end
		if factor ~= 1.0 then
			if game.addDamageMultiplier then
				game.addDamageMultiplier({ Name = "SwornMonkSpell", Multiplicative = true }, factor)
			end
			return mult * factor
		end
		return mult
	end)
end
