---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- SWORN Constructs — ReturnOfModding Pre-Flight Asset Guard
-- Validates build_state.json and all required locally generated SWORN assets
-- BEFORE any mod SJSON hooks, LoadPackages, or gameplay overrides run.
-- If any asset is missing or outdated, suppresses all mod hooks and displays a
-- non-crashing Zagreus' Journey-style vanilla Hades II modal notice.
-- =============================================================================

local M = {}

M.EXPECTED_BUILD_SCHEMA = 1
M.EXPECTED_SLICE_ID = "monk_wirral_v1"
M.EXPECTED_MOD_VERSION = "0.1.3"

-- Exact list of generated files expected in plugins_data/<ModGUID>/ after
-- running SwornAssetBuilder.exe (populated per slice).
M.REQUIRED_FILES = {
	"build_state.json",
	"Monk.gpk",
	"Monk.sdb",
	"Monk_Base_Albedo.pkg",
	"Monk_Paladin_Albedo.pkg",
	"Monk_Tempest_Albedo.pkg",
	"Monk_Arachne_Albedos.pkg",
	"Monk_Mace_Albedo.pkg",
	"Monk_MagicStaff_Albedo.pkg",
	"Monk_Tome_Albedo.pkg",
	"Monk_Chimes_Albedo.pkg",
	"JarlUlsfark-SWORNConstructs_MonkWeapons.pkg",
	"JarlUlsfark-SWORNConstructs_MonkWeapons.pkg_manifest",
	"JarlUlsfark-SWORNConstructs_MonkSpells.pkg",
	"JarlUlsfark-SWORNConstructs_MonkSpells.pkg_manifest",
	"Sworn_Pedestal.gpk",
	"Sworn_Pedestal_Albedo.pkg",
	"Sworn_MotifBook.gpk",
	"Sworn_MotifBook_Albedo.pkg",
	"Sworn_CrystalTurret.gpk",
	"Sworn_CrystalTurret_Albedo.pkg",
	"SwornCrystalBeacon.gpk",
	"SwornCrystalSpawner.gpk",
	"SwornLootGoblin.gpk",
	"JarlUlsfark-SWORNConstructs_Challenges.pkg",
	"JarlUlsfark-SWORNConstructs_Challenges.pkg_manifest",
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
	"JarlUlsfark-SWORNConstructs_BiomeWirralForest.pkg",
	"JarlUlsfark-SWORNConstructs_BiomeWirralForest.pkg_manifest",
	"JarlUlsfark-SWORNConstructs_BossGawain.pkg",
	"JarlUlsfark-SWORNConstructs_BossGawain.pkg_manifest",
	"JarlUlsfark-SWORNConstructs_BossLadyKay.pkg",
	"JarlUlsfark-SWORNConstructs_BossLadyKay.pkg_manifest",
	"Audio\\SwornWeaponsAudio.bank",
	"Hell2Modding-SJSON\\Animations\\Z_SwornConstructs_PlayerAnimations.sjson",
	"Hell2Modding-SJSON\\Animations\\Z_SwornConstructs_MonkSpellAnimations.sjson",
	"Hell2Modding-SJSON\\Projectiles\\Z_SwornConstructs_PlayerProjectiles.sjson",
	"Hell2Modding-SJSON\\Units\\Z_SwornConstructs_Enemies.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapObstacles.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Intro_01.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Boss_01.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Boss_02.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_MiniBoss_01.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_MiniBoss_02.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Shop_01.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_PreBoss_01.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_PostBoss_01.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_01.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_02.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_03.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_04.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_05.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_06.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_07.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_08.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_09.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_10.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_11.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_12.sjson",
	"Hell2Modding-SJSON\\Obstacles\\Z_SwornConstructs_MapTerrain_R_Combat_13.sjson",
	"Hell2Modding-SJSON\\Units\\Z_SwornConstructs_MapUnits.sjson",
	"Content\\Maps\\R_Intro_01.map_text",
	"Content\\Maps\\bin\\R_Intro_01.thing_bin",
	"Content\\Maps\\R_Boss_01.map_text",
	"Content\\Maps\\bin\\R_Boss_01.thing_bin",
	"Content\\Maps\\R_Boss_02.map_text",
	"Content\\Maps\\bin\\R_Boss_02.thing_bin",
	"Content\\Maps\\R_MiniBoss_01.map_text",
	"Content\\Maps\\bin\\R_MiniBoss_01.thing_bin",
	"Content\\Maps\\R_MiniBoss_02.map_text",
	"Content\\Maps\\bin\\R_MiniBoss_02.thing_bin",
	"Content\\Maps\\R_Shop_01.map_text",
	"Content\\Maps\\bin\\R_Shop_01.thing_bin",
	"Content\\Maps\\R_PreBoss_01.map_text",
	"Content\\Maps\\bin\\R_PreBoss_01.thing_bin",
	"Content\\Maps\\R_PostBoss_01.map_text",
	"Content\\Maps\\bin\\R_PostBoss_01.thing_bin",
	"Content\\Maps\\R_Combat_01.map_text",
	"Content\\Maps\\bin\\R_Combat_01.thing_bin",
	"Content\\Maps\\R_Combat_02.map_text",
	"Content\\Maps\\bin\\R_Combat_02.thing_bin",
	"Content\\Maps\\R_Combat_03.map_text",
	"Content\\Maps\\bin\\R_Combat_03.thing_bin",
	"Content\\Maps\\R_Combat_04.map_text",
	"Content\\Maps\\bin\\R_Combat_04.thing_bin",
	"Content\\Maps\\R_Combat_05.map_text",
	"Content\\Maps\\bin\\R_Combat_05.thing_bin",
	"Content\\Maps\\R_Combat_06.map_text",
	"Content\\Maps\\bin\\R_Combat_06.thing_bin",
	"Content\\Maps\\R_Combat_07.map_text",
	"Content\\Maps\\bin\\R_Combat_07.thing_bin",
	"Content\\Maps\\R_Combat_08.map_text",
	"Content\\Maps\\bin\\R_Combat_08.thing_bin",
	"Content\\Maps\\R_Combat_09.map_text",
	"Content\\Maps\\bin\\R_Combat_09.thing_bin",
	"Content\\Maps\\R_Combat_10.map_text",
	"Content\\Maps\\bin\\R_Combat_10.thing_bin",
	"Content\\Maps\\R_Combat_11.map_text",
	"Content\\Maps\\bin\\R_Combat_11.thing_bin",
	"Content\\Maps\\R_Combat_12.map_text",
	"Content\\Maps\\bin\\R_Combat_12.thing_bin",
	"Content\\Maps\\R_Combat_13.map_text",
	"Content\\Maps\\bin\\R_Combat_13.thing_bin",
}

local function file_exists(path)
	if not path then return false end
	local f = io.open(path, "rb")
	if f then
		f:close()
		return true
	end
	return false
end

local function read_file(path)
	local f = io.open(path, "rb")
	if not f then return nil end
	local content = f:read("*a")
	f:close()
	return content
end

local function get_data_dir()
	if _PLUGIN and _PLUGIN.plugins_data_mod_folder_path then
		return _PLUGIN.plugins_data_mod_folder_path
	end
	return nil
end

local function get_builder_hint_path()
	if _PLUGIN and _PLUGIN.plugins_mod_folder_path and rom and rom.path and rom.path.combine then
		return rom.path.combine(_PLUGIN.plugins_mod_folder_path, "builder\\SwornAssetBuilder.exe")
	end
	return "ReturnOfModding\\plugins\\JarlUlsfark-SWORNConstructs\\builder\\SwornAssetBuilder.exe"
end

function M.verify(modConfig)
	local result = {
		ok = false,
		reason = "unknown",
		missing = {},
		data_dir = get_data_dir(),
		builder_path = get_builder_hint_path(),
		sworn_path = (modConfig and modConfig.SwornInstallPath) or "C:\\Program Files (x86)\\Steam\\steamapps\\common\\SWORN",
	}

	if not result.data_dir then
		result.reason = "data_dir_unavailable"
		return result
	end

	local statePath = rom.path.combine(result.data_dir, "build_state.json")
	local stateRaw = read_file(statePath)
	if not stateRaw then
		result.reason = "missing_build_state"
		table.insert(result.missing, "build_state.json")
		return result
	end

	-- Lightweight JSON validation (no external JSON dependency required in Lua)
	local statusOk = stateRaw:match('"status"%s*:%s*"ok"') ~= nil
	local schemaNum = tonumber(stateRaw:match('"schema_version"%s*:%s*(%d+)'))
	local sliceId = stateRaw:match('"slice_id"%s*:%s*"([^"]+)"')
	local modVer = stateRaw:match('"mod_version"%s*:%s*"([^"]+)"')
	if not statusOk or schemaNum ~= M.EXPECTED_BUILD_SCHEMA or sliceId ~= M.EXPECTED_SLICE_ID or modVer ~= M.EXPECTED_MOD_VERSION then
		result.reason = "outdated_build_state"
		return result
	end

	for _, rel in ipairs(M.REQUIRED_FILES) do
		local full = rom.path.combine(result.data_dir, rel)
		if not file_exists(full) then
			local ext = rel:sub(-4):lower()
			local foundInOptimized = false
			if (ext == ".gpk" or ext == ".sdb") and rom and rom.paths and rom.paths.Content then
				local fallback = rom.path.combine(rom.paths.Content(), "GR2\\_Optimized\\" .. rel)
				if file_exists(fallback) then
					foundInOptimized = true
				end
			end
			if not foundInOptimized then
				table.insert(result.missing, rel)
			end
		end
	end

	if #result.missing > 0 then
		result.reason = "missing_assets"
		return result
	end

	result.ok = true
	result.reason = "ok"
	return result
end

-- Non-crashing Zagreus' Journey-style vanilla Hades II notice dialog + ImGui Status Panel
local noticeShown = false
local imguiRegistered = false
local liveCheckResult = nil
local liveSetupRef = nil

function M.update_imgui_status(newResult)
	liveCheckResult = newResult
end

function M.register_imgui_panel(checkResult, firstTimeSetupRef)
	liveCheckResult = checkResult
	liveSetupRef = firstTimeSetupRef
	if imguiRegistered then
		return
	end
	if not (rom and rom.gui and rom.gui.add_imgui and rom.ImGui) then
		return
	end
	imguiRegistered = true
	rom.gui.add_imgui(function()
		if rom.ImGui.Begin("SWORN Constructs") then
			local cur = liveCheckResult or checkResult
			local statusOk = (cur and cur.ok == true) or (liveSetupRef and liveSetupRef.InstallationSucceeded == true)
			rom.ImGui.Text("Mod Version: " .. tostring(M.EXPECTED_MOD_VERSION))
			if statusOk then
				rom.ImGui.TextColored(0.35, 0.95, 0.45, 1.0, "Asset Status: Ready")
			elseif liveSetupRef and liveSetupRef.InstallationPending then
				rom.ImGui.TextColored(0.35, 0.80, 1.0, 1.0, string.format("Asset Status: Installing (%d/%d)...", liveSetupRef.StagesCompleted or 0, liveSetupRef.TotalStages or 16))
			else
				rom.ImGui.TextColored(1.0, 0.72, 0.22, 1.0, "Asset Status: Setup Required (" .. tostring(cur and cur.reason or "missing") .. ")")
				rom.ImGui.Separator()
				rom.ImGui.TextWrapped("Run SwornAssetBuilder.exe once (with Hades II closed), then launch Hades II:")
				rom.ImGui.TextWrapped(tostring(cur and cur.builder_path or get_builder_hint_path()))
			end
		end
		rom.ImGui.End()
	end)
end

local function build_log_message(checkResult)
	local summary = ""
	if checkResult.reason == "missing_build_state" then
		summary = "SWORN assets have not been built yet on this PC."
	elseif checkResult.reason == "outdated_build_state" then
		summary = "Generated SWORN assets are outdated for this mod version."
	else
		summary = string.format("%d required SWORN asset file(s) are missing.", #checkResult.missing)
	end
	return summary
		.. "\n\nSWORN Constructs has been safely paused so vanilla Hades II can run without crashing."
		.. "\n\nTo activate the mod:"
		.. "\n1. Close Hades II and run SwornAssetBuilder.exe in:"
		.. "\n" .. tostring(checkResult.builder_path)
		.. "\n2. Verify SwornInstallPath in your mod config if SWORN is in a custom library (or use the folder picker):"
		.. "\n" .. tostring(checkResult.sworn_path)
		.. "\n3. Wait for BUILD COMPLETE, then relaunch Hades II. Check sworn_builder.log in plugins_data if any step fails."
end

local function build_ui_message(checkResult)
	local reasonLine = "SWORN assets have {#DialogLegendaryFormat}not been built yet {#Prev}on this PC."
	if checkResult.reason == "outdated_build_state" then
		reasonLine = "Generated SWORN assets are {#DialogLegendaryFormat}outdated {#Prev}for v" .. tostring(M.EXPECTED_MOD_VERSION) .. "."
	elseif checkResult.reason == "staged_install_failed" then
		reasonLine = "Automatic loading-bar installation {#DialogLegendaryFormat}encountered an error {#Prev}for v" .. tostring(M.EXPECTED_MOD_VERSION) .. "."
	elseif checkResult.reason == "missing_assets" then
		reasonLine = string.format("{#DialogLegendaryFormat}%d required SWORN asset file(s) {#Prev}are missing.", #checkResult.missing)
	end
	-- Hades II TextBox requires literal "\\n" for line breaks and eats Windows "\" backslashes,
	-- so keep UI paths using forward slashes and concise Zagreus' Journey-style rich text.
	return "Welcome to {#DialogLegendaryFormat}SWORN Constructs{#Prev}!\\n\\n "
		.. reasonLine
		.. " The mod has been safely paused so vanilla Hades II can run normally.\\n\\n "
		.. "To activate the mod:\\n "
		.. "1. Close Hades II and open your profile folder in r2modman ({#DialogLegendaryFormat}Settings -> Browse profile folder{#Prev}).\\n "
		.. "2. Run {#DialogLegendaryFormat}SwornAssetBuilder.exe {#Prev}inside {#ItalicFormat}ReturnOfModding/plugins/JarlUlsfark-SWORNConstructs/builder/{#Prev}.\\n "
		.. "3. Wait for {#DialogLegendaryFormat}BUILD COMPLETE {#Prev}(auto-picks your fastest GPU; ~15s on updates), then relaunch Hades II.\\n\\n "
		.. "Check {#ItalicFormat}sworn_builder.log {#Prev}inside {#ItalicFormat}plugins_data/JarlUlsfark-SWORNConstructs/ {#Prev}if any step fails."
end

local function show_modal_notice(checkResult)
	if noticeShown then return end
	if not (game and game.OnScreenOpened and game.CreateScreenFromData and game.ScreenData) then
		return
	end
	noticeShown = true

	local msg = build_ui_message(checkResult)
	local screenDef = {
		Name = "SwornConstructsPreflightNotice",
		Components = {},
		OpenSound = "/SFX/Menu Sounds/HadesLocationTextAppear",
		CloseSound = "/SFX/Menu Sounds/IrisMenuBack",
		BlockPause = true,
		ComponentData = {
			DefaultGroup = "Combat_Menu_TraitTray",
			UseNativeScreenCenter = true,
			BackgroundTint = {
				Graphic = "rectangle01",
				GroupName = "Combat_Menu_TraitTray",
				Scale = 10,
				X = game.ScreenCenterX,
				Y = game.ScreenCenterY,
				Color = { 0, 0, 0, 210 },
			},
			Background = {
				AnimationName = "MythmakerBoxDefault",
				GroupName = "Combat_Menu_TraitTray_Overlay",
				X = game.ScreenCenterX,
				Y = game.ScreenCenterY + 70,
				Scale = 1.15,
				Children = {
					TitleText = {
						GroupName = "Combat_Menu_TraitTray_Overlay",
						OffsetY = -330,
						Text = "SWORN Constructs — Setup Required",
						TextArgs = {
							Justification = "Center",
							VerticalJustification = "Center",
							Font = "P22UndergroundSCMedium",
							FontSize = 32,
							Color = { 221, 211, 211, 255 },
							OutlineColor = { 27, 26, 23, 255 },
							ShadowColor = { 12, 11, 10, 255 },
							ShadowBlur = 0,
							ShadowOffset = { 0, 4 },
							OutlineThickness = 4,
						},
					},
					BodyText = {
						GroupName = "Combat_Menu_TraitTray_Overlay",
						OffsetY = -75,
						Text = msg,
						TextArgs = {
							Justification = "Center",
							VerticalJustification = "Center",
							Font = "LatoMedium",
							FontSize = 20,
							Width = 780,
							LineSpacingBottom = 4,
							TextSymbolScale = 0.8,
							Color = { 207, 225, 217, 255 },
							OutlineColor = { 52, 51, 49, 255 },
							ShadowColor = { 12, 11, 10, 255 },
							ShadowBlur = 0,
							ShadowOffset = { 0, 4 },
							OutlineThickness = 4,
						},
					},
					CloseButton = {
						Graphic = "ButtonDefault",
						GroupName = "Combat_Menu_TraitTray_Overlay",
						Scale = 1.0,
						OffsetY = 205,
						Text = "MarketScreen_ConfirmSellAll",
						TextArgs = {
							Justification = "Center",
							VerticalJustification = "Center",
							Font = "P22UndergroundSCMedium",
							FontSize = 22,
							Width = 600,
							Color = { 255, 255, 255, 255 },
							ShadowBlur = 0,
							ShadowColor = { 0, 0, 0, 0 },
							ShadowOffset = { 0, 3 },
						},
						Data = {
							OnPressedFunctionName = "SwornClosePreflightNotice",
							PressSound = "/SFX/Menu Sounds/IrisMenuBack",
						},
					},
				},
			},
		},
	}

	function game.SwornClosePreflightNotice(screen, button)
		if game.SetConfigOption then
			game.SetConfigOption({ Name = "ExclusiveInteractGroup", Value = nil })
		end
		if game.OnScreenCloseStarted then
			game.OnScreenCloseStarted(screen)
		end
		if game.CloseScreen and screen and screen.Components then
			game.CloseScreen(game.GetAllIds(screen.Components), 0.15)
		end
		if game.OnScreenCloseFinished then
			game.OnScreenCloseFinished(screen)
		end
	end

	pcall(function()
		local screen = game.DeepCopyTable(screenDef)
		game.OnScreenOpened(screen)
		game.CreateScreenFromData(screen, screen.ComponentData)
		if screen.Components and screen.Components.CloseButton and game.TeleportCursor then
			game.TeleportCursor({ DestinationId = screen.Components.CloseButton.Id, ForceUseCheck = true })
		end
		if game.SetConfigOption then
			game.SetConfigOption({ Name = "ExclusiveInteractGroup", Value = "Combat_Menu_TraitTray_Overlay" })
		end
		if screen.Components and screen.Components.BackgroundTint and game.SetAlpha then
			game.SetAlpha({ Id = screen.Components.BackgroundTint.Id, Fraction = 0.0, Duration = 0 })
			game.SetAlpha({ Id = screen.Components.BackgroundTint.Id, Fraction = 0.85, Duration = 0.25 })
		end
		if game.wait then game.wait(0.25) end
		screen.KeepOpen = true
		if game.HandleScreenInput then
			game.HandleScreenInput(screen)
		end
	end)
end

function M.show_install_success_notice()
	if not (game and game.OnScreenOpened and game.CreateScreenFromData and game.ScreenData) then
		return
	end
	local msg = "Welcome to {#DialogLegendaryFormat}SWORN Constructs v" .. tostring(M.EXPECTED_MOD_VERSION) .. "{#Prev}!\\n\\n "
		.. "All SWORN 3D models, animations, VFX, icons, audio, and Wirral Forest terrain assets were built locally and registered automatically.\\n\\n "
		.. "Everything is ready right now — no restart needed!\\n "
		.. "Visit the Crossroads Cauldron to unlock the {#DialogLegendaryFormat}Knightsworn Armaments Pedestal {#Prev}and the {#DialogLegendaryFormat}Gate to Avalon{#Prev}."
	local screenDef = {
		Name = "SwornConstructsInstallSuccess",
		Components = {},
		OpenSound = "/SFX/Menu Sounds/HadesLocationTextAppear",
		CloseSound = "/SFX/Menu Sounds/IrisMenuBack",
		BlockPause = true,
		ComponentData = {
			DefaultGroup = "Combat_Menu_TraitTray",
			UseNativeScreenCenter = true,
			BackgroundTint = {
				Graphic = "rectangle01",
				GroupName = "Combat_Menu_TraitTray",
				Scale = 10,
				X = game.ScreenCenterX,
				Y = game.ScreenCenterY,
				Color = { 0, 0, 0, 210 },
			},
			Background = {
				AnimationName = "MythmakerBoxDefault",
				GroupName = "Combat_Menu_TraitTray_Overlay",
				X = game.ScreenCenterX,
				Y = game.ScreenCenterY + 70,
				Scale = 1.15,
				Children = {
					TitleText = {
						GroupName = "Combat_Menu_TraitTray_Overlay",
						OffsetY = -330,
						Text = "SWORN Constructs — Installation Complete!",
						TextArgs = {
							Justification = "Center",
							VerticalJustification = "Center",
							Font = "P22UndergroundSCMedium",
							FontSize = 32,
							Color = { 221, 211, 211, 255 },
							OutlineColor = { 27, 26, 23, 255 },
							ShadowColor = { 12, 11, 10, 255 },
							ShadowBlur = 0,
							ShadowOffset = { 0, 4 },
							OutlineThickness = 4,
						},
					},
					BodyText = {
						GroupName = "Combat_Menu_TraitTray_Overlay",
						OffsetY = -75,
						Text = msg,
						TextArgs = {
							Justification = "Center",
							VerticalJustification = "Center",
							Font = "LatoMedium",
							FontSize = 20,
							Width = 780,
							LineSpacingBottom = 4,
							TextSymbolScale = 0.8,
							Color = { 207, 225, 217, 255 },
							OutlineColor = { 52, 51, 49, 255 },
							ShadowColor = { 12, 11, 10, 255 },
							ShadowBlur = 0,
							ShadowOffset = { 0, 4 },
							OutlineThickness = 4,
						},
					},
					CloseButton = {
						Graphic = "ButtonDefault",
						GroupName = "Combat_Menu_TraitTray_Overlay",
						Scale = 1.0,
						OffsetY = 205,
						Text = "MarketScreen_ConfirmSellAll",
						TextArgs = {
							Justification = "Center",
							VerticalJustification = "Center",
							Font = "P22UndergroundSCMedium",
							FontSize = 22,
							Width = 600,
							Color = { 255, 255, 255, 255 },
							ShadowBlur = 0,
							ShadowColor = { 0, 0, 0, 0 },
							ShadowOffset = { 0, 3 },
						},
						Data = {
							OnPressedFunctionName = "SwornCloseInstallSuccessNotice",
							PressSound = "/SFX/Menu Sounds/IrisMenuBack",
						},
					},
				},
			},
		},
	}

	function game.SwornCloseInstallSuccessNotice(screen, button)
		if game.SetConfigOption then
			game.SetConfigOption({ Name = "ExclusiveInteractGroup", Value = nil })
		end
		if game.OnScreenCloseStarted then
			game.OnScreenCloseStarted(screen)
		end
		if game.CloseScreen and screen and screen.Components then
			game.CloseScreen(game.GetAllIds(screen.Components), 0.15)
		end
		if game.OnScreenCloseFinished then
			game.OnScreenCloseFinished(screen)
		end
	end

	pcall(function()
		local screen = game.DeepCopyTable(screenDef)
		game.OnScreenOpened(screen)
		game.CreateScreenFromData(screen, screen.ComponentData)
		if screen.Components and screen.Components.CloseButton and game.TeleportCursor then
			game.TeleportCursor({ DestinationId = screen.Components.CloseButton.Id, ForceUseCheck = true })
		end
		if game.SetConfigOption then
			game.SetConfigOption({ Name = "ExclusiveInteractGroup", Value = "Combat_Menu_TraitTray_Overlay" })
		end
		if screen.Components and screen.Components.BackgroundTint and game.SetAlpha then
			game.SetAlpha({ Id = screen.Components.BackgroundTint.Id, Fraction = 0.0, Duration = 0 })
			game.SetAlpha({ Id = screen.Components.BackgroundTint.Id, Fraction = 0.85, Duration = 0.25 })
		end
		if game.wait then game.wait(0.25) end
		screen.KeepOpen = true
		if game.HandleScreenInput then
			game.HandleScreenInput(screen)
		end
	end)
end

-- Sanitize saves that previously had a SWORN weapon equipped so vanilla Hades II and
-- third-party weapon mods (e.g. zerp-WeaponFusion) never crash on nil WeaponData / DisplayOrder
-- while SWORN Constructs is paused awaiting SwornAssetBuilder.exe.
local function is_sworn_weapon_name(name)
	return type(name) == "string" and name:sub(1, 11) == "WeaponSworn"
end

local function sanitize_sworn_save_state()
	if game.GameState then
		if is_sworn_weapon_name(game.GameState.PrimaryWeaponName) or (game.GameState.PrimaryWeaponName ~= nil and game.WeaponData and game.WeaponData[game.GameState.PrimaryWeaponName] == nil) then
			game.GameState.PrimaryWeaponName = "WeaponStaffSwing"
		end
		if game.GameState.WeaponsUnlocked then
			for wname, _ in pairs(game.GameState.WeaponsUnlocked) do
				if is_sworn_weapon_name(wname) then
					game.GameState.WeaponsUnlocked[wname] = nil
				end
			end
		end
		if game.GameState.LastWeaponUpgradeName then
			for wname, _ in pairs(game.GameState.LastWeaponUpgradeName) do
				if is_sworn_weapon_name(wname) then
					game.GameState.LastWeaponUpgradeName[wname] = nil
				end
			end
		end
	end
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if hero and hero.Weapons then
		for wname, _ in pairs(hero.Weapons) do
			if is_sworn_weapon_name(wname) then
				hero.Weapons[wname] = nil
			end
		end
		local hasValidPrimary = false
		if game.WeaponSets and game.WeaponSets.HeroPrimaryWeapons then
			for _, pw in ipairs(game.WeaponSets.HeroPrimaryWeapons) do
				if hero.Weapons[pw] then
					hasValidPrimary = true
					break
				end
			end
		end
		if not hasValidPrimary then
			hero.Weapons["WeaponStaffSwing"] = true
			hero.Weapons["WeaponStaffBall"] = true
		end
	end
end

function M.install_failure_notice(checkResult)
	local header = "[JarlUlsfark-SWORNConstructs] PRE-FLIGHT ASSET CHECK FAILED (" .. tostring(checkResult.reason) .. ")"
	print(header)
	print(build_log_message(checkResult))
	if #checkResult.missing > 0 then
		local preview = {}
		for i = 1, math.min(10, #checkResult.missing) do
			table.insert(preview, checkResult.missing[i])
		end
		print("[JarlUlsfark-SWORNConstructs] Missing sample: " .. table.concat(preview, ", "))
	end

	-- Guard save loading against previously equipped SWORN weapons while mod is paused
	if modutil and modutil.mod and modutil.mod.Path then
		if game and game.GetEquippedWeapon then
			modutil.mod.Path.Wrap("GetEquippedWeapon", function(base, ...)
				local w = base(...)
				if w == nil or is_sworn_weapon_name(w) or (game.WeaponData and game.WeaponData[w] == nil) then
					sanitize_sworn_save_state()
					return "WeaponStaffSwing"
				end
				return w
			end)
		end
		if game and game.EquipWeaponUpgrade then
			modutil.mod.Path.Wrap("EquipWeaponUpgrade", function(base, hero, args)
				sanitize_sworn_save_state()
				return base(hero, args)
			end)
		end
		if game and game.SetupHeroObject then
			modutil.mod.Path.Wrap("SetupHeroObject", function(base, currentRun, applyLuaUpgrades)
				sanitize_sworn_save_state()
				return base(currentRun, applyLuaUpgrades)
			end)
		end
		if game and game.StartRoom then
			modutil.mod.Path.Wrap("StartRoom", function(base, currentRun, currentRoom)
				sanitize_sworn_save_state()
				local ret = base(currentRun, currentRoom)
				if not noticeShown and game.thread then
					game.thread(function()
						if game.wait then game.wait(0.8) end
						show_modal_notice(checkResult)
					end)
				end
				return ret
			end)
		end
	end

	-- Match Zagreus' Journey: hook OnAnyLoad so the setup modal displays cleanly upon entering the Crossroads
	if game and game.OnAnyLoad then
		game.OnAnyLoad({
			function(triggerArgs)
				sanitize_sworn_save_state()
				if not noticeShown and (game.CurrentHubRoom ~= nil or game.CurrentRun ~= nil) then
					if game.thread then
						game.thread(function()
							if game.wait then game.wait(0.5) end
							show_modal_notice(checkResult)
						end)
					else
						show_modal_notice(checkResult)
					end
				end
			end,
		})
	end
end

return M
