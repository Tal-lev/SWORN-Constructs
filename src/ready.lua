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

-- Load the Monk texture packages whenever Schelemeus (NPC_Skelly_01) is loaded
if game.EnemyData and game.EnemyData.NPC_Skelly_01 then
	game.EnemyData.NPC_Skelly_01.LoadPackages = game.EnemyData.NPC_Skelly_01.LoadPackages or {}
	table.insert(game.EnemyData.NPC_Skelly_01.LoadPackages, "Monk_Base_Albedo")
	table.insert(game.EnemyData.NPC_Skelly_01.LoadPackages, "Monk_MagicStaff_Albedo")
end

-- Convert Skelly's unit model to Monk_Mesh
local npcsFile = rom.path.combine(rom.paths.Content(), "Game", "Units", "NPCs.sjson")
sjson.hook(npcsFile, function(data)
	for _, entry in ipairs(data.Units) do
		if entry.Name == "NPC_Skelly_01" and entry.Thing then
			entry.Thing.GrannyModel = "Monk_Mesh"
			entry.Thing.Graphic = "Skelly_Idle"
		end
	end
end)

-- Convert Skelly's base model and idle animation to the Monk's model and idle animation
local skellyAnimFile = rom.path.combine(rom.paths.Content(), "Game", "Animations", "Model", "NPC_Skelly_Animation.sjson")
sjson.hook(skellyAnimFile, function(data)
	for _, entry in ipairs(data.Animations) do
		if entry.Name == "NPCSkellyBaseAnimations" then
			entry.GrannyModel = "Monk_Mesh"
		elseif entry.Name == "Skelly_Idle" then
			entry.GrannyModel = "Monk_Mesh"
			entry.GrannyAnimation = "Monk_Base_Idle_C_00"
		end
	end
end)
