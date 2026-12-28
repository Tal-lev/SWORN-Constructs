---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- MelSkin Custom Character Registration: SWORN Monk
-- Soft dependency on zerp-MelSkin (matching JarlUlsfark-MelinoeCallsForAid).
-- Registers the Monk (covering all 4 weapons: Mace, Magic Staff, Tome, Chimes)
-- with all 8 Arachne Dress recolors (appearing first), followed by SWORN's
-- Paladin Outfit and Tempest Outfit, while keeping all Monk weapons unchanged.
-- =============================================================================

local monkDressData = {
	Lavender = {
		GrannyTexture = "GR2/Monk_Arachne_Lavender",
		GrannyModel = "Monk_Mesh",
		Color = { 206, 168, 238, 255 },
		IsArachne = true,
		DisableMelArmGlow = true,
	},
	Azure = {
		GrannyTexture = "GR2/Monk_Arachne_Azure",
		GrannyModel = "Monk_Mesh",
		Color = { 0, 89, 220, 255 },
		IsArachne = true,
		DisableMelArmGlow = true,
	},
	Emerald = {
		GrannyTexture = "GR2/Monk_Arachne_Emerald",
		GrannyModel = "Monk_Mesh",
		Color = { 20, 200, 40, 255 },
		IsArachne = true,
		DisableMelArmGlow = true,
	},
	Onyx = {
		GrannyTexture = "GR2/Monk_Arachne_Onyx",
		GrannyModel = "Monk_Mesh",
		Color = { 49, 41, 41, 255 },
		IsArachne = true,
		DisableMelArmGlow = true,
	},
	Fuchsia = {
		GrannyTexture = "GR2/Monk_Arachne_Fuchsia",
		GrannyModel = "Monk_Mesh",
		Color = { 200, 69, 134, 255 },
		IsArachne = true,
		DisableMelArmGlow = true,
	},
	Gilded = {
		GrannyTexture = "GR2/Monk_Arachne_Gilded",
		GrannyModel = "Monk_Mesh",
		Color = { 216, 171, 0, 255 },
		IsArachne = true,
		DisableMelArmGlow = true,
	},
	Moonlight = {
		GrannyTexture = "GR2/Monk_Arachne_Moonlight",
		GrannyModel = "Monk_Mesh",
		Color = { 204, 215, 243, 255 },
		IsArachne = true,
		DisableMelArmGlow = true,
	},
	Crimson = {
		GrannyTexture = "GR2/Monk_Arachne_Crimson",
		GrannyModel = "Monk_Mesh",
		Color = { 220, 0, 0, 255 },
		IsArachne = true,
		DisableMelArmGlow = true,
	},
	["Paladin Outfit"] = {
		GrannyTexture = "GR2/Monk_Paladin_Albedo",
		GrannyModel = "Monk_Paladin_Mesh",
		DisableMelArmGlow = true,
		Color = { 235, 200, 110, 255 },
	},
	["Tempest Outfit"] = {
		GrannyTexture = "GR2/Monk_Tempest_Albedo",
		GrannyModel = "Monk_Tempest_Mesh",
		DisableMelArmGlow = true,
		Color = { 95, 195, 225, 255 },
	},
	None = {
		GrannyTexture = "",
		GrannyModel = "Monk_Mesh",
		DisableMelArmGlow = true,
	},
}

local dressOrder = {
	"Lavender",
	"Azure",
	"Emerald",
	"Onyx",
	"Fuchsia",
	"Gilded",
	"Moonlight",
	"Crimson",
	"Paladin Outfit",
	"Tempest Outfit",
	"None",
}

local function isMonkActive()
	if not game.HeroHasTrait then
		return false
	end
	if game.HeroHasTrait("StaffMonkMaceAspect")
		or game.HeroHasTrait("StaffMonkAspect")
		or game.HeroHasTrait("StaffMonkTomeAspect")
		or game.HeroHasTrait("StaffMonkChimesAspect")
	then
		return true
	end
	local hero = game.CurrentRun and game.CurrentRun.Hero
	return hero ~= nil and hero.Weapons ~= nil and hero.Weapons["WeaponSworn"] == true
end

local menuParams = {
	OffsetY = -60,
	ZoomFraction = 0.85,
}

melskin.RegisterCustomCharacter("Monk", monkDressData, dressOrder, isMonkActive, menuParams, "Monk_Mesh")
