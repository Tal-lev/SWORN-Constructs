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
local preflight_ok = false
local preflight_result = nil

-- Register native SWORN map .pkg groups in Game/MapGroups.sjson at early plugin load time
-- (must run before modutil.once_loaded.game so Hades II's SJSON loader sees them for World::Begin).
if config.enabled ~= false and sjson and sjson.hook then
	local early_pf = preflight.verify(config)
	if early_pf and early_pf.ok then
		local mapGroupsFile = rom.path.combine(rom.paths.Content(), "Game/MapGroups.sjson")
		sjson.hook(mapGroupsFile, function(data)
			if not data or not data.MapGroups then return end
			local mapGroupsToAdd = {
				{
					Name = "JarlUlsfark-SWORNConstructs_BiomeWirralForest",
					Maps = {
						{ Name = "R_*" },
					},
				},
			}
			for _, grp in ipairs(mapGroupsToAdd) do
				table.insert(data.MapGroups, sjson.to_object(grp, { "Name", "Maps" }))
			end
		end)
	end
end

local function on_ready()
	if config.enabled == false then return end
	mod = modutil.mod.Mod.Register(_PLUGIN.guid)

	preflight_result = preflight.verify(config)
	preflight_ok = preflight_result.ok == true
	public.PreflightPassed = preflight_ok
	if not preflight_ok then
		preflight.install_failure_notice(preflight_result)
		return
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

local function on_reload()
	if config.enabled == false or not preflight_ok then return end
	import 'reload.lua'
end

local function on_ready_late()
	if config.enabled == false or not preflight_ok then return end
	import 'ready_late.lua'
end

local function on_reload_late()
	if config.enabled == false or not preflight_ok then return end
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
