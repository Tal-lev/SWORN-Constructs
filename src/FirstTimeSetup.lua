---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- SWORN Constructs — Zagreus' Journey-Style Pre-Start-Menu First-Time Setup
-- When whitelisted for os.execute() in Hell2Modding, runs SwornAssetBuilder.exe
-- incrementally across 16 Hades II SJSON loading-bar hooks BEFORE the Start
-- Menu, manually registering every generated file via Hell2Modding's runtime
-- APIs so the mod activates in the very same session with no restart required:
--   - .gpk / .sdb           -> rom.data.add_granny_file(basename, fullPath)
--   - .pkg / .pkg_manifest  -> rom.data.add_package_file(basename, fullPath)
--   - .map_text/.thing_bin  -> rom.data.register_plugin_file(basename, fullPath)
--   - Hell2Modding-SJSON    -> rom.data.register_sjson_file(fullPath)
--   - .bank                 -> loaded dynamically via rom.audio.load_bank()
--
-- If os.execute() is unavailable (not yet whitelisted) or SWORN is not found,
-- returns cleanly with zero side effects so preflight_guard.lua shows the
-- non-crashing setup notice while vanilla Hades II runs normally.
-- =============================================================================

local M = {}

M.InstallationPending = false
M.InstallationSucceeded = false
M.InstallationFailed = false
M.FailureReason = nil
M.StagesCompleted = 0
M.TotalStages = 16

local mapGroupsHookRegistered = false
local installSuccessShown = false
local registeredRuntimeFiles = {}

-- Exact 59 SJSON files shipped inside plugins_data/<ModGUID>/sjson_templates/
M.SJSON_TEMPLATE_FILES = {
	"Animations\\Z_SwornConstructs_EnemyModelAnimations.sjson",
	"Animations\\Z_SwornConstructs_EnemyVFXAnimations.sjson",
	"Animations\\Z_SwornConstructs_HammerAnimations.sjson",
	"Animations\\Z_SwornConstructs_MapAnimations.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Boss_01.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Boss_02.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Combat_01.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Combat_02.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Combat_03.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Combat_04.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Combat_05.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Combat_06.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Combat_07.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Combat_08.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Combat_09.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Combat_10.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Combat_11.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Combat_12.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Combat_13.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Intro_01.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_MiniBoss_01.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_MiniBoss_02.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_PostBoss_01.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_PreBoss_01.sjson",
	"Animations\\Z_SwornConstructs_MapTerrain_R_Shop_01.sjson",
	"Animations\\Z_SwornConstructs_MonkSpellAnimations.sjson",
	"Animations\\Z_SwornConstructs_PlayerAnimations.sjson",
	"Obstacles\\Z_SwornConstructs_MapObstacles.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Boss_01.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Boss_02.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_01.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_02.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_03.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_04.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_05.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_06.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_07.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_08.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_09.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_10.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_11.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_12.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_13.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Intro_01.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_MiniBoss_01.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_MiniBoss_02.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_PostBoss_01.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_PreBoss_01.sjson",
	"Obstacles\\Z_SwornConstructs_MapTerrain_R_Shop_01.sjson",
	"Obstacles\\Z_SwornConstructs_Obstacles.sjson",
	"Projectiles\\Z_SwornConstructs_EnemyProjectiles.sjson",
	"Projectiles\\Z_SwornConstructs_MapProjectiles.sjson",
	"Projectiles\\Z_SwornConstructs_PlayerProjectiles.sjson",
	"Text\\en\\Z_SwornConstructs_HammerText.en.sjson",
	"Text\\en\\Z_SwornConstructs_HelpText.en.sjson",
	"Text\\en\\Z_SwornConstructs_ScreenText.en.sjson",
	"Text\\en\\Z_SwornConstructs_TraitText.en.sjson",
	"Units\\Z_SwornConstructs_Enemies.sjson",
	"Units\\Z_SwornConstructs_MapUnits.sjson",
}

-- All binary plugin files registered per stage via Hell2Modding's runtime APIs
-- (.gpk/.sdb -> add_granny_file, .pkg/.pkg_manifest -> add_package_file).
-- Audio\SwornWeaponsAudio.bank is loaded dynamically by ready.lua via rom.audio.load_bank().
M.STAGE_OUTPUT_FILES = {
	vfx_bosses = {
		"JarlUlsfark-SWORNConstructs_BossGawain.pkg",
		"JarlUlsfark-SWORNConstructs_BossGawain.pkg_manifest",
		"JarlUlsfark-SWORNConstructs_BossLadyKay.pkg",
		"JarlUlsfark-SWORNConstructs_BossLadyKay.pkg_manifest",
		"JarlUlsfark-SWORNConstructs_Challenges.pkg",
		"JarlUlsfark-SWORNConstructs_Challenges.pkg_manifest",
	},
	vfx_monk = {
		"JarlUlsfark-SWORNConstructs_MonkWeapons.pkg",
		"JarlUlsfark-SWORNConstructs_MonkWeapons.pkg_manifest",
		"JarlUlsfark-SWORNConstructs_MonkSpells.pkg",
		"JarlUlsfark-SWORNConstructs_MonkSpells.pkg_manifest",
	},
	models_monk = {
		"Monk.gpk",
		"Monk.sdb",
		"Monk_Base_Albedo.pkg",
		"Monk_Paladin_Albedo.pkg",
		"Monk_Tempest_Albedo.pkg",
		"Monk_Mace_Albedo.pkg",
		"Monk_MagicStaff_Albedo.pkg",
		"Monk_Tome_Albedo.pkg",
		"Monk_Chimes_Albedo.pkg",
		"Sworn_Pedestal.gpk",
		"Sworn_Pedestal_Albedo.pkg",
		"Sworn_MotifBook.gpk",
		"Sworn_MotifBook_Albedo.pkg",
		"Sworn_CrystalTurret.gpk",
		"Sworn_CrystalTurret_Albedo.pkg",
	},
	models_challenges = {
		"SwornCrystalBeacon.gpk",
		"SwornCrystalSpawner.gpk",
		"SwornLootGoblin.gpk",
	},
	models_enemies_1 = {
		"AxeThrower.gpk",
		"AxeThrower.sdb",
		"MajorAxeThrower.gpk",
		"MajorAxeThrower.sdb",
		"Boar.gpk",
		"Boar.sdb",
		"MajorBoar.gpk",
		"MajorBoar.sdb",
		"HammerMob.gpk",
		"HammerMob.sdb",
		"MajorHammerMob.gpk",
		"MajorHammerMob.sdb",
		"Mortoad.gpk",
		"Mortoad.sdb",
	},
	models_enemies_2 = {
		"MajorMortoad.gpk",
		"MajorMortoad.sdb",
		"Snake.gpk",
		"Snake.sdb",
		"TreantScourge.gpk",
		"TreantScourge.sdb",
		"QuestingBeast.gpk",
		"QuestingBeast.sdb",
		"SirGawain.gpk",
		"SirGawain.sdb",
		"LadyKay.gpk",
		"LadyKay.sdb",
	},
	model_textures = {
		"Monk_Arachne_Albedos.pkg",
	},
	audio = {
		"Audio\\SwornWeaponsAudio.bank",
	},
	biome_pack = {
		"JarlUlsfark-SWORNConstructs_BiomeWirralForest.pkg",
		"JarlUlsfark-SWORNConstructs_BiomeWirralForest.pkg_manifest",
	},
}

-- 16 verified base Hades II SJSON files hooked in engine load order so the
-- Hades II loading bar advances smoothly step-by-step before the Start Menu.
M.STAGE_HOOKS = {
	{ sjsonRel = "Game\\Units\\Enemies.sjson",                    stage = "init",              label = "Initializing SWORN asset builder" },
	{ sjsonRel = "Game\\Units\\NPCs.sjson",                       stage = "vfx_bosses",        label = "Building Boss & Challenge VFX packages" },
	{ sjsonRel = "Game\\Weapons\\PlayerWeapons.sjson",            stage = "vfx_monk",          label = "Building Monk Weapons & Spells VFX packages" },
	{ sjsonRel = "Game\\Projectiles\\PlayerProjectiles.sjson",    stage = "models_monk",       label = "Converting Monk & Hub 3D models" },
	{ sjsonRel = "Game\\Obstacles\\Asphodel.sjson",               stage = "models_challenges", label = "Converting Challenge 3D models" },
	{ sjsonRel = "Game\\Obstacles\\Elysium.sjson",                stage = "models_enemies_1",  label = "Converting Wirral enemy 3D models (1/2)" },
	{ sjsonRel = "Game\\Obstacles\\Gameplay.sjson",               stage = "models_enemies_2",  label = "Converting Wirral enemy & boss 3D models (2/2)" },
	{ sjsonRel = "Game\\Obstacles\\Graybox.sjson",                stage = "model_textures",    label = "Building Monk Arachne costume textures" },
	{ sjsonRel = "Game\\Obstacles\\House.sjson",                  stage = "audio",             label = "Building SWORN FMOD audio bank" },
	{ sjsonRel = "Game\\Obstacles\\Styx.sjson",                   stage = "biome_props",       label = "Rendering Wirral shared props & water" },
	{ sjsonRel = "Game\\Obstacles\\Surface.sjson",                stage = "maps_1",            label = "Rendering Wirral arena terrain (1/4)" },
	{ sjsonRel = "Game\\Obstacles\\Tartarus.sjson",               stage = "maps_2",            label = "Rendering Wirral arena terrain (2/4)" },
	{ sjsonRel = "Game\\Obstacles\\Temple.sjson",                 stage = "maps_3",            label = "Rendering Wirral arena terrain (3/4)" },
	{ sjsonRel = "Game\\Obstacles\\Travel.sjson",                 stage = "maps_4",            label = "Rendering Wirral arena terrain (4/4)" },
	{ sjsonRel = "Game\\MapGroups.sjson",                         stage = "biome_pack",        label = "Packing unified Wirral biome package", isMapGroups = true },
	{ sjsonRel = "Game\\Animations\\Obstacle_General_VFX.sjson",  stage = "finalize",          label = "Verifying & finalizing SWORN installation", isFinalize = true },
}

local function log_info(msg)
	local line = "[JarlUlsfark-SWORNConstructs][Install] " .. tostring(msg)
	if rom and rom.log and rom.log.info then
		rom.log.info(line)
	else
		print(line)
	end
end

local function log_warn(msg)
	local line = "[JarlUlsfark-SWORNConstructs][Install] " .. tostring(msg)
	if rom and rom.log and rom.log.warning then
		rom.log.warning(line)
	else
		print(line)
	end
end

local function path_exists(p)
	if not p or p == "" then return false end
	if rom and rom.path and rom.path.exists then
		local ok, res = pcall(rom.path.exists, p)
		if ok then return res == true end
	end
	local f = io.open(p, "rb")
	if f then
		f:close()
		return true
	end
	return false
end

local function basename(relPath)
	return (relPath:match("([^\\/]+)$")) or relPath
end

local function register_runtime_file_safe(relPath, dataDir)
	if not (rom and rom.data) then
		return false
	end
	local fullPath = rom.path.combine(dataDir, relPath)
	local name = basename(relPath)
	local low = name:lower()

	if low:sub(-4) == ".gpk" or low:sub(-4) == ".sdb" then
		if rom.data.add_granny_file then
			pcall(rom.data.add_granny_file, name, fullPath)
			return true
		end
	elseif low:sub(-4) == ".pkg" or low:sub(-13) == ".pkg_manifest" then
		if rom.data.add_package_file then
			pcall(rom.data.add_package_file, name, fullPath)
			return true
		end
	elseif low:sub(-9) == ".map_text" or low:sub(-10) == ".thing_bin" then
		if rom.data.register_plugin_file then
			pcall(rom.data.register_plugin_file, name, fullPath)
			return true
		end
	end
	return false
end

function M.register_all_runtime_files(dataDir, preflight, onlyExisting)
	if not (dataDir and rom and rom.data) then
		return
	end
	local registered = 0
	for _, rel in ipairs(preflight.REQUIRED_FILES or {}) do
		local low = rel:lower()
		if low:sub(-4) == ".pkg"
			or low:sub(-13) == ".pkg_manifest"
			or low:sub(-4) == ".gpk"
			or low:sub(-4) == ".sdb"
			or low:sub(-9) == ".map_text"
			or low:sub(-10) == ".thing_bin"
		then
			local key = low
			if not registeredRuntimeFiles[key] then
				local fullPath = rom.path.combine(dataDir, rel)
				if (not onlyExisting) or path_exists(fullPath) then
					if register_runtime_file_safe(rel, dataDir) then
						registeredRuntimeFiles[key] = true
						registered = registered + 1
					end
				end
			end
		end
	end
	if registered > 0 then
		log_info("Registered " .. tostring(registered) .. " new runtime asset file(s) with Hell2Modding.")
	end
end

function M.register_stage_files(stageId, dataDir, preflight)
	if preflight then
		M.register_all_runtime_files(dataDir, preflight, true)
		return
	end
	local list = M.STAGE_OUTPUT_FILES[stageId]
	if not list then return end
	for _, rel in ipairs(list) do
		local fullPath = rom.path.combine(dataDir, rel)
		if path_exists(fullPath) then
			register_runtime_file_safe(rel, dataDir)
		end
	end
end

-- Safe whitelist probe: never throws; returns true ONLY if Hell2Modding permits os.execute()
-- NOTE: Must NOT use `return os.execute(...)` (Lua proper tail-call OP_TAILCALL pops the Lua
-- frame before blocked_lua_function inspects stack frame 1, leaving C's pcall "=[C]" on top!).
-- Assigning to locals before returning forces a normal OP_CALL so FirstTimeSetup.lua stays at frame 1.
function M.can_use_os_execute()
	if type(os) ~= "table" or type(os.execute) ~= "function" then
		return false, "os.execute_missing"
	end
	local ok, r1, r2, r3 = pcall(function()
		local a, b, c = os.execute("rem")
		return a, b, c
	end)
	if not ok then
		return false, tostring(r1)
	end
	local succeeded = (r1 == true) or (r1 == 0) or (r2 == "exit" and r3 == 0)
	if not succeeded then
		return false, "os.execute_returned_error"
	end
	return true, nil
end

local function is_valid_sworn_folder(folder)
	if not folder or folder == "" then return false end
	local marker = rom.path.combine(folder, "SWORN_Data\\StreamingAssets\\aa\\StandaloneWindows64")
	return path_exists(marker)
end

-- Pure-Lua Steam library discovery matching SwornAssetBuilder.exe's search order
function M.confirm_sworn_installation(modConfig)
	local candidates = {}
	local function add_candidate(p)
		if p and p ~= "" then
			p = p:gsub("^[\"'%s]+", ""):gsub("[\"'%s]+$", "")
			if p ~= "" then
				table.insert(candidates, p)
			end
		end
	end

	if modConfig and modConfig.SwornInstallPath then
		add_candidate(modConfig.SwornInstallPath)
	end

	-- Sibling of Hades II install folder (same Steam library)
	if rom and rom.paths and rom.paths.GameInstall and rom.path and rom.path.get_parent then
		local ok, gi = pcall(rom.paths.GameInstall)
		if ok and gi and gi ~= "" then
			local parent = rom.path.get_parent(gi)
			if parent and parent ~= "" then
				add_candidate(rom.path.combine(parent, "SWORN"))
				local gp = rom.path.get_parent(parent)
				if gp and gp ~= "" then
					add_candidate(rom.path.combine(gp, "SWORN"))
				end
			end
		end
	end

	add_candidate("C:\\Program Files (x86)\\Steam\\steamapps\\common\\SWORN")
	add_candidate("C:\\Program Files\\Steam\\steamapps\\common\\SWORN")

	-- Parse Steam libraryfolders.vdf if present
	local vdfPaths = {
		"C:\\Program Files (x86)\\Steam\\steamapps\\libraryfolders.vdf",
		"C:\\Program Files\\Steam\\steamapps\\libraryfolders.vdf",
	}
	for _, vp in ipairs(vdfPaths) do
		local f = io.open(vp, "r")
		if f then
			local txt = f:read("*a") or ""
			f:close()
			for libPath in txt:gmatch('"path"%s+"([^"]+)"') do
				local norm = libPath:gsub("\\\\", "\\")
				add_candidate(rom.path.combine(norm, "steamapps\\common\\SWORN"))
			end
		end
	end

	local seen = {}
	for _, cand in ipairs(candidates) do
		local key = cand:lower()
		if not seen[key] then
			seen[key] = true
			if is_valid_sworn_folder(cand) then
				log_info("Confirmed SWORN installation at: " .. cand)
				return true, cand
			end
		end
	end
	return false, nil
end

local function get_sjson_data_root(dataDir)
	if _PLUGIN and _PLUGIN.sjson_data_path and _PLUGIN.sjson_data_path ~= "" then
		return _PLUGIN.sjson_data_path
	end
	return rom.path.combine(dataDir, "Hell2Modding-SJSON")
end

-- Copy all 59 SJSON templates -> Hell2Modding-SJSON/ and register them BEFORE the loading bar
function M.deploy_and_register_sjson_templates(dataDir)
	local tplRoot = rom.path.combine(dataDir, "sjson_templates")
	local destRoot = get_sjson_data_root(dataDir)
	if not path_exists(tplRoot) then
		log_warn("sjson_templates folder missing at: " .. tostring(tplRoot))
		return false
	end

	if rom and rom.path and rom.path.create_directory and not path_exists(destRoot) then
		rom.path.create_directory(destRoot)
	end

	local count = 0
	for _, rel in ipairs(M.SJSON_TEMPLATE_FILES) do
		local src = rom.path.combine(tplRoot, rel)
		local dest = rom.path.combine(destRoot, rel)
		if not path_exists(src) then
			log_warn("Missing SJSON template: " .. src)
			return false
		end
		if rom and rom.path and rom.path.get_parent and rom.path.create_directory then
			local parentDir = rom.path.get_parent(dest)
			if parentDir and parentDir ~= "" and not path_exists(parentDir) then
				rom.path.create_directory(parentDir)
			end
		end
		-- rom.path.copy_file uses copy_options::none (never overwrites), so remove any stale file first
		if path_exists(dest) then
			pcall(os.remove, dest)
		end
		local ok, err = rom.path.copy_file(src, dest)
		if not ok then
			log_warn("Failed copying SJSON template " .. rel .. ": " .. tostring(err))
			return false
		end
		if rom and rom.data and rom.data.register_sjson_file then
			pcall(rom.data.register_sjson_file, dest)
		end
		count = count + 1
	end
	log_info("Deployed and registered " .. tostring(count) .. " Hell2Modding-SJSON files pre-loading-bar.")
	return true
end

-- Remove only deployed Hell2Modding-SJSON files (preserving any in_progress build_state.json
-- checkpoint and already-completed asset files so the next run can resume where it left off).
function M.cleanup_leftover_sjson(dataDir)
	if not dataDir then return end
	local destRoot = get_sjson_data_root(dataDir)
	for _, rel in ipairs(M.SJSON_TEMPLATE_FILES) do
		local dest = rom.path.combine(destRoot, rel)
		if path_exists(dest) then
			pcall(os.remove, dest)
		end
	end
end

local function cleanup_failed_sjson(dataDir)
	M.cleanup_leftover_sjson(dataDir)
end

local function run_builder_stage(exePath, stageId, swornDir, hadesContentDir, dataDir)
	-- Windows cmd.exe outer-quote rule: wrapping the entire command line in outer quotes
	-- preserves inner quoted paths containing spaces (e.g. "Program Files (x86)", "Added Stuff").
	-- Redirect <nul >nul 2>&1 so child stdout/stderr NEVER block on Windows Console QuickEdit
	-- Mode or ReturnOfModding's shared Win32 console lock (all logs go to sworn_builder.log).
	local cmd = string.format(
		'""%s" --non-interactive --stage %s --sworn-dir "%s" --hades2-dir "%s" --data-dir "%s" <nul >nul 2>&1"',
		exePath,
		stageId,
		swornDir,
		hadesContentDir,
		dataDir
	)
	local callOk, r1, r2, r3 = pcall(function()
		local a, b, c = os.execute(cmd)
		return a, b, c
	end)
	if not callOk then
		return false, tostring(r1)
	end
	local succeeded = (r1 == true) or (r1 == 0) or (r2 == "exit" and r3 == 0)
	if not succeeded then
		return false, string.format("stage=%s exit=(%s, %s, %s)", stageId, tostring(r1), tostring(r2), tostring(r3))
	end
	return true, nil
end

function M.inject_wirral_map_groups(data)
	if not data or not data.MapGroups then return end
	for _, existing in ipairs(data.MapGroups) do
		if existing and existing.Name == "JarlUlsfark-SWORNConstructs_BiomeWirralForest" then
			return
		end
	end
	local grp = {
		Name = "JarlUlsfark-SWORNConstructs_BiomeWirralForest",
		Maps = {
			{ Name = "R_*" },
		},
	}
	table.insert(data.MapGroups, sjson.to_object(grp, { "Name", "Maps" }))
end

function M.ensure_map_groups_hook()
	if mapGroupsHookRegistered or not (sjson and sjson.hook) then
		return
	end
	mapGroupsHookRegistered = true
	local mapGroupsFile = rom.path.combine(rom.paths.Content(), "Game\\MapGroups.sjson")
	sjson.hook(mapGroupsFile, function(data)
		M.inject_wirral_map_groups(data)
	end)
end

-- Zagreus' Journey-style one-time "Installation Complete!" modal on Crossroads load.
-- Persisted via a marker file in plugins_data because Hades II resets the Lua VM when
-- transitioning from the Start Menu into a loaded save file.
local function get_install_notice_marker_path(dataDir)
	return rom.path.combine(dataDir, ".install_success_pending")
end

local function write_install_notice_marker(dataDir)
	local p = get_install_notice_marker_path(dataDir)
	local f = io.open(p, "w")
	if f then
		f:write("ok\n")
		f:close()
	end
end

function M.maybe_queue_install_success_modal(dataDir, preflight)
	if not dataDir or not (game and game.OnAnyLoad) then return end
	local markerPath = get_install_notice_marker_path(dataDir)
	if not M.InstallationSucceeded and not path_exists(markerPath) then
		return
	end
	game.OnAnyLoad({
		function(triggerArgs)
			if installSuccessShown then return end
			if not M.InstallationSucceeded and not path_exists(markerPath) then return end
			if game.CurrentHubRoom ~= nil and game.CurrentHubRoom.Name == "Hub_PreRun" then
				installSuccessShown = true
				pcall(os.remove, markerPath)
				if preflight and preflight.show_install_success_notice then
					if game.thread then
						game.thread(function()
							if game.wait then game.wait(0.6) end
							preflight.show_install_success_notice()
						end)
					else
						preflight.show_install_success_notice()
					end
				end
			end
		end,
	})
end

---Attempt to start Zagreus' Journey-style pre-Start-Menu staged installation.
---@param modConfig table
---@param preflight table preflight_guard module
---@param checkResult table result from preflight.verify(modConfig)
---@return boolean started True if staged loading-bar install is armed and mod scripts should load
---@return string|nil reason Failure/fallback reason if started == false
function M.begin_staged_install(modConfig, preflight, checkResult)
	if not (sjson and sjson.hook) then
		return false, "sjson_unavailable"
	end

	-- Only run staged install on fresh game startup BEFORE the loading bar (when GameState == nil)
	if game and game.GameState ~= nil then
		return false, "past_loading_bar"
	end

	local execOk, execErr = M.can_use_os_execute()
	if not execOk then
		log_info("Automatic loading-bar installation skipped (os.execute not whitelisted: " .. tostring(execErr) .. "). Falling back to standalone builder notice.")
		return false, "os_execute_blocked"
	end

	local dataDir = checkResult and checkResult.data_dir
	local exePath = checkResult and checkResult.builder_path
	if not dataDir or not exePath or not path_exists(exePath) then
		log_warn("SwornAssetBuilder.exe not found at: " .. tostring(exePath))
		return false, "builder_missing"
	end

	local swornOk, swornDir = M.confirm_sworn_installation(modConfig)
	if not swornOk or not swornDir then
		log_warn("SWORN installation not found; cannot run automatic loading-bar install.")
		return false, "sworn_not_found"
	end

	local hadesContentDir = rom.paths.Content()

	-- Pre-Loading-Bar step: deploy & register all 59 Hell2Modding-SJSON files and pre-register runtime files
	if not M.deploy_and_register_sjson_templates(dataDir) then
		cleanup_failed_sjson(dataDir)
		return false, "sjson_deploy_failed"
	end

	-- Pre-register pre-shipped maps (.map_text / .thing_bin) and any already-cached .pkg/.gpk/.sdb files
	-- before the loading bar starts; newly built files are registered as each stage completes and in finalize.
	M.register_all_runtime_files(dataDir, preflight, true)

	M.InstallationPending = true
	M.InstallationSucceeded = false
	M.InstallationFailed = false
	M.FailureReason = nil
	M.StagesCompleted = 0
	M.TotalStages = #M.STAGE_HOOKS

	log_info("Armed " .. tostring(M.TotalStages) .. "-stage loading-bar installation (SWORN: " .. swornDir .. ").")

	-- Hook all 16 verified base Hades II SJSON files so Hades II's loading bar moves smoothly per stage
	local completedStages = {}
	for idx, step in ipairs(M.STAGE_HOOKS) do
		if step.isMapGroups then
			mapGroupsHookRegistered = true
		end
		local targetFile = rom.path.combine(hadesContentDir, step.sjsonRel)
		sjson.hook(targetFile, function(data)
			if M.InstallationPending and not M.InstallationFailed and not completedStages[idx] then
				completedStages[idx] = true
				log_info(string.format("[%d/%d] %s (--stage %s)...", idx, M.TotalStages, step.label, step.stage))
				local ok, err = run_builder_stage(exePath, step.stage, swornDir, hadesContentDir, dataDir)
				if not ok then
					M.InstallationFailed = true
					M.InstallationPending = false
					M.FailureReason = tostring(err)
					log_warn(string.format("Stage %d/%d (%s) FAILED: %s", idx, M.TotalStages, step.stage, tostring(err)))
					cleanup_failed_sjson(dataDir)
					if public then public.PreflightPassed = false end
				else
					M.StagesCompleted = idx
					M.register_stage_files(step.stage, dataDir, preflight)
				end
			end

			if step.isMapGroups and not M.InstallationFailed then
				M.inject_wirral_map_groups(data)
			end

			if step.isFinalize then
				if M.InstallationPending and not M.InstallationFailed then
					local postCheck = preflight.verify(modConfig)
					if postCheck and postCheck.ok then
						M.register_all_runtime_files(dataDir, preflight, true)
						M.InstallationPending = false
						M.InstallationSucceeded = true
						write_install_notice_marker(dataDir)
						if public then public.PreflightPassed = true end
						if preflight.update_imgui_status then
							preflight.update_imgui_status(postCheck)
						end
						log_info("SWORN Constructs loading-bar installation completed successfully! All assets registered.")
					else
						M.InstallationFailed = true
						M.InstallationPending = false
						M.FailureReason = (postCheck and postCheck.reason) or "post_verify_failed"
						log_warn("Post-install verification failed: " .. tostring(M.FailureReason))
						cleanup_failed_sjson(dataDir)
						if public then public.PreflightPassed = false end
						if preflight.install_failure_notice then
							preflight.install_failure_notice(postCheck or checkResult)
						end
					end
				elseif M.InstallationFailed then
					if preflight.install_failure_notice then
						local failRes = checkResult or {}
						failRes.ok = false
						failRes.reason = "staged_install_failed"
						preflight.install_failure_notice(failRes)
					end
				end
			end
		end)
	end

	M.maybe_queue_install_success_modal(dataDir, preflight)
	return true, nil
end

return M
