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
	{ Id = "Sworn_BombCaster", DisplayName = "Bomb Caster" },
	{ Id = "Sworn_MajorBombCaster", DisplayName = "Major Bomb Caster" },
	{ Id = "Sworn_GooMortar", DisplayName = "Goo Mortar" },
	{ Id = "Sworn_MajorGooMortar", DisplayName = "Major Goo Mortar" },
	{ Id = "Sworn_Mosquito", DisplayName = "Mosquito" },
	{ Id = "Sworn_MajorMosquito", DisplayName = "Major Mosquito" },
	{ Id = "Sworn_Zombie", DisplayName = "Zombie" },
	{ Id = "Sworn_MajorZombie", DisplayName = "Major Zombie" },
	{ Id = "Sworn_Berserker", DisplayName = "Berserker" },
	{ Id = "Sworn_MajorBerserker", DisplayName = "Major Berserker" },
	{ Id = "Sworn_ExplodingRat", DisplayName = "Exploding Rat" },
	{ Id = "Sworn_Scarecrow", DisplayName = "Scarecrow" },
	{ Id = "Sworn_ShielderScarecrow", DisplayName = "Shielder Scarecrow" },
	{ Id = "Sworn_Pouncer", DisplayName = "Pouncer" },
	{ Id = "Sworn_Abomination", DisplayName = "Abomination" },
	{ Id = "Sworn_MajorAbomination", DisplayName = "Major Abomination" },
	{ Id = "Sworn_BeamShooter", DisplayName = "Beam Shooter" },
	{ Id = "Sworn_MajorBeamShooter", DisplayName = "Major Beam Shooter" },
	{ Id = "Sworn_OceanBiter", DisplayName = "Ocean Biter" },
	{ Id = "Sworn_MajorOceanBiter", DisplayName = "Major Ocean Biter" },
	{ Id = "Sworn_WaveWaller", DisplayName = "Wave Waller" },
	{ Id = "Sworn_MajorWaveWaller", DisplayName = "Major Wave Waller" },
	{ Id = "Sworn_SwooperGull", DisplayName = "Swooper Gull" },
	{ Id = "Sworn_HarpoonShooter", DisplayName = "Harpoon Shooter" },
	{ Id = "Sworn_InkSpitter", DisplayName = "Ink Spitter" },
	{ Id = "Sworn_IslandMortar", DisplayName = "Island Mortar" },
	{ Id = "Sworn_IslandSwarmer", DisplayName = "Island Swarmer" },
	{ Id = "Sworn_SwordKnight", DisplayName = "Sword Knight" },
	{ Id = "Sworn_HammerKnight", DisplayName = "Hammer Knight" },
	{ Id = "Sworn_BowKnight", DisplayName = "Bow Knight" },
	{ Id = "Sworn_MageKnight", DisplayName = "Mage Knight" },
	{ Id = "Sworn_TreantScourge", DisplayName = "The Treant Scourge" },
	{ Id = "Sworn_QuestingBeast", DisplayName = "The Questing Beast" },
	{ Id = "TreantScourgeMinibossDefeatedMessage", DisplayName = "THE TREANT SCOURGE VANQUISHED" },
	{ Id = "QuestingBeastMinibossDefeatedMessage", DisplayName = "THE QUESTING BEAST VANQUISHED" },
	{ Id = "Sworn_RavingBlight", DisplayName = "The Raving Blight" },
	{ Id = "Sworn_MaulerRat", DisplayName = "Mauler Rat" },
	{ Id = "Sworn_MaulerRatTwin", DisplayName = "Mauler Rat" },
	{ Id = "RavingBlightMinibossDefeatedMessage", DisplayName = "THE RAVING BLIGHT VANQUISHED" },
	{ Id = "MaulerRatMinibossDefeatedMessage", DisplayName = "DUO MAULER RATS VANQUISHED" },
}

local screenTextFile = rom.path.combine(rom.paths.Content(), "Game", "Text", "en", "ScreenText.en.sjson")
sjson.hook(screenTextFile, function(data)
	for _, entry in ipairs(ENEMY_TEXTS) do
		table.insert(data.Texts, sjson.to_object(entry, TextOrder))
	end
end)
