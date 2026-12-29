---@meta _
-- grabbing our dependencies

---@diagnostic disable-next-line: undefined-global
local mods = rom.mods

---@module 'LuaENVY-ENVY-auto'
mods['LuaENVY-ENVY'].auto()
---@diagnostic disable: lowercase-global

---@diagnostic disable-next-line: undefined-global
rom = rom
---@diagnostic disable-next-line: undefined-global
_PLUGIN = _PLUGIN

---@module 'game'
game = rom.game
---@module 'game-import'
import_as_fallback(game)

---@module 'SGG_Modding-SJSON'
sjson = mods['SGG_Modding-SJSON']
---@module 'SGG_Modding-ModUtil'
modutil = mods['SGG_Modding-ModUtil']
---@module 'SGG_Modding-Chalk'
chalk = mods["SGG_Modding-Chalk"]
---@module 'SGG_Modding-ReLoad'
reload = mods['SGG_Modding-ReLoad']

---@module 'config'
config = chalk.auto 'config.lua'
public.config = config

---@module 'zerp-MelSkin'
melskin = rom.mods["zerp-MelSkin"]

local preflight = import 'preflight_guard.lua'
local first_time_setup = import 'FirstTimeSetup.lua'
local preflight_ok = false
local can_load_mod = false
local preflight_result = nil

local function on_ready()
	if config.enabled == false then return end
	mod = modutil.mod.Mod.Register(_PLUGIN.guid)

	preflight_result = preflight.verify(config)
	preflight_ok = preflight_result.ok == true
	can_load_mod = preflight_ok
	public.PreflightPassed = preflight_ok

	-- When assets are missing/outdated on fresh startup before the loading bar,
	-- attempt Zagreus' Journey-style 16-stage loading-bar installation if whitelisted
	-- for os.execute(); otherwise fall back cleanly to the non-crashing setup notice.
	local staged_started = false
	if not preflight_ok then
		staged_started = first_time_setup.begin_staged_install(config, preflight, preflight_result)
		if staged_started then
			can_load_mod = true
		end
	end

	if preflight.register_imgui_panel then
		preflight.register_imgui_panel(preflight_result, first_time_setup)
	end

	if not can_load_mod then
		if preflight_result and preflight_result.data_dir and first_time_setup.cleanup_leftover_sjson then
			first_time_setup.cleanup_leftover_sjson(preflight_result.data_dir)
		end
		preflight.install_failure_notice(preflight_result)
		return
	end

	-- Register MapGroups.sjson hook for Wirral Forest (R_* -> BiomeWirralForest)
	-- (when staged_started is true, FirstTimeSetup already hooks MapGroups.sjson at stage 15)
	if not staged_started then
		first_time_setup.ensure_map_groups_hook()
		if preflight_result and preflight_result.data_dir then
			first_time_setup.maybe_queue_install_success_modal(preflight_result.data_dir, preflight)
		end
	end

	import 'SwornAudioIds.lua'
	import 'SwornIncantations.lua'
	import 'SwornWeaponData.lua'
	import 'Monk/TraitData.lua'
	import 'Monk/Spells.lua'
	import 'Monk/Costumes.lua'
	import 'SwornCastBoons.lua'
	import 'SwornGodBoonVFX.lua'
	import 'SwornHammersLogic.lua'
	import 'SwornHammersData.lua'
	import 'SwornDashBoons.lua'
	import 'Enemies/EnemyProjectiles.lua'
	import 'Enemies/EnemyWeapons.lua'
	import 'Enemies/EnemyUnits.lua'
	import 'Enemies/EnemySets.lua'
	import 'Enemies/EnemyChallenges.lua'
	import 'Enemies/EnemyEncounters.lua'
	import 'Enemies/SwornMapObjects.lua'
	import 'Enemies/SwornBiomes.lua'
	import 'WeaponShop.lua'
	import 'ready.lua'
	if melskin and melskin.RegisterCustomCharacter then
		import 'Monk/MelSkin.lua'
	end
end

local function is_mod_active()
	if config.enabled == false then return false end
	if first_time_setup.InstallationFailed then return false end
	return preflight_ok or first_time_setup.InstallationSucceeded or first_time_setup.InstallationPending
end

local function on_reload()
	if not is_mod_active() then return end
	import 'reload.lua'
end

local function on_ready_late()
	if not is_mod_active() then return end
	import 'ready_late.lua'
end

local function on_reload_late()
	if not is_mod_active() then return end
	import 'reload_late.lua'
end

local loader = reload.auto_multiple()

modutil.once_loaded.game(function()
	loader.load("early", on_ready, on_reload)
end)

mods.on_all_mods_loaded(function()
	modutil.once_loaded.game(function()
		loader.load("late", on_ready_late, on_reload_late)
	end)
end)
