---@meta _
---@diagnostic disable: lowercase-global

local TextOrder = {
	"Id",
	"InheritFrom",
	"DisplayName",
	"Description",
	"OverwriteLocalization",
}

local ENEMY_TEXTS = {
	{ Id = "Sworn_AxeThrower", DisplayName = "Axe Thrower" },
	{ Id = "Sworn_MajorAxeThrower", DisplayName = "Major Axe Thrower" },
	{ Id = "Sworn_Boar", DisplayName = "Boar" },
	{ Id = "Sworn_MajorBoar", DisplayName = "Major Boar" },
	{ Id = "Sworn_HammerMob", DisplayName = "Hammer Mob" },
	{ Id = "Sworn_MajorHammerMob", DisplayName = "Major Hammer Mob" },
	{ Id = "Sworn_Mortoad", DisplayName = "Mortoad" },
	{ Id = "Sworn_MajorMortoad", DisplayName = "Major Mortoad" },
	{ Id = "Sworn_Snake", DisplayName = "Snake" },
}

local screenTextFile = rom.path.combine(rom.paths.Content(), "Game", "Text", "en", "ScreenText.en.sjson")
sjson.hook(screenTextFile, function(data)
	for _, entry in ipairs(ENEMY_TEXTS) do
		table.insert(data.Texts, sjson.to_object(entry, TextOrder))
	end
end)
