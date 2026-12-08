---@meta _
---@diagnostic disable: lowercase-global

local function diamond_points(rx, ry)
	return {
		{ X = 0, Y = ry },
		{ X = rx, Y = 0 },
		{ X = 0, Y = -ry },
		{ X = -rx, Y = 0 },
	}
end

local SWORN_SJSON_UNITS = {
	{
		Name = "Sworn_AxeThrower",
		InheritFrom = "1_BaseEnemy",
		DisplayInEditor = true,
		MoveGraphic = "Enemy_Sworn_AxeThrower_Move",
		StartGraphic = "Enemy_Sworn_AxeThrower_Move",
		StopGraphic = "Enemy_Sworn_AxeThrower_Idle",
		RotationSpeed = 800,
		CosmeticRotationSpeed = 400,
		Speed = 220.0,
		Thing = {
			GrannyModel = "AxeThrower_Mesh",
			EditorOutlineDrawBounds = false,
			Graphic = "Enemy_Sworn_AxeThrower_Idle",
			Tallness = 220,
			Scale = 1.0,
			SelectionHeight = 320.0,
			SelectionWidth = 240.0,
			SelectionShiftY = 60.0,
			Points = diamond_points(64, 32),
		},
	},
	{
		Name = "Sworn_MajorAxeThrower",
		InheritFrom = "Sworn_AxeThrower",
		DisplayInEditor = true,
		MoveGraphic = "Enemy_Sworn_MajorAxeThrower_Move",
		StartGraphic = "Enemy_Sworn_MajorAxeThrower_Move",
		StopGraphic = "Enemy_Sworn_MajorAxeThrower_Idle",
		Speed = 200.0,
		Thing = {
			GrannyModel = "MajorAxeThrower_Mesh",
			Graphic = "Enemy_Sworn_MajorAxeThrower_Idle",
			Tallness = 260,
			Scale = 1.2,
			SelectionHeight = 380.0,
			SelectionWidth = 280.0,
			SelectionShiftY = 70.0,
			Points = diamond_points(80, 40),
		},
	},
	{
		Name = "Sworn_Boar",
		InheritFrom = "1_BaseEnemy",
		DisplayInEditor = true,
		MoveGraphic = "Enemy_Sworn_Boar_Move",
		StartGraphic = "Enemy_Sworn_Boar_Move",
		StopGraphic = "Enemy_Sworn_Boar_Idle",
		RotationSpeed = 700,
		CosmeticRotationSpeed = 350,
		Speed = 300.0,
		Thing = {
			GrannyModel = "Boar_Mesh",
			EditorOutlineDrawBounds = false,
			Graphic = "Enemy_Sworn_Boar_Idle",
			Tallness = 180,
			Scale = 1.0,
			SelectionHeight = 280.0,
			SelectionWidth = 260.0,
			SelectionShiftY = 40.0,
			Points = diamond_points(76, 38),
		},
	},
	{
		Name = "Sworn_MajorBoar",
		InheritFrom = "Sworn_Boar",
		DisplayInEditor = true,
		MoveGraphic = "Enemy_Sworn_MajorBoar_Move",
		StartGraphic = "Enemy_Sworn_MajorBoar_Move",
		StopGraphic = "Enemy_Sworn_MajorBoar_Idle",
		Speed = 280.0,
		Thing = {
			GrannyModel = "MajorBoar_Mesh",
			Graphic = "Enemy_Sworn_MajorBoar_Idle",
			Tallness = 240,
			Scale = 1.25,
			SelectionHeight = 350.0,
			SelectionWidth = 320.0,
			SelectionShiftY = 55.0,
			Points = diamond_points(96, 48),
		},
	},
	{
		Name = "Sworn_HammerMob",
		InheritFrom = "1_BaseEnemy",
		DisplayInEditor = true,
		MoveGraphic = "Enemy_Sworn_HammerMob_Move",
		StartGraphic = "Enemy_Sworn_HammerMob_Move",
		StopGraphic = "Enemy_Sworn_HammerMob_Idle",
		RotationSpeed = 650,
		CosmeticRotationSpeed = 320,
		Speed = 190.0,
		Thing = {
			GrannyModel = "HammerMob_Mesh",
			EditorOutlineDrawBounds = false,
			Graphic = "Enemy_Sworn_HammerMob_Idle",
			Tallness = 240,
			Scale = 1.0,
			SelectionHeight = 340.0,
			SelectionWidth = 260.0,
			SelectionShiftY = 60.0,
			Points = diamond_points(72, 36),
		},
	},
	{
		Name = "Sworn_MajorHammerMob",
		InheritFrom = "Sworn_HammerMob",
		DisplayInEditor = true,
		MoveGraphic = "Enemy_Sworn_MajorHammerMob_Move",
		StartGraphic = "Enemy_Sworn_MajorHammerMob_Move",
		StopGraphic = "Enemy_Sworn_MajorHammerMob_Idle",
		Speed = 175.0,
		Thing = {
			GrannyModel = "MajorHammerMob_Mesh",
			Graphic = "Enemy_Sworn_MajorHammerMob_Idle",
			Tallness = 290,
			Scale = 1.25,
			SelectionHeight = 400.0,
			SelectionWidth = 310.0,
			SelectionShiftY = 75.0,
			Points = diamond_points(90, 45),
		},
	},
	{
		Name = "Sworn_Mortoad",
		InheritFrom = "1_BaseEnemy",
		DisplayInEditor = true,
		MoveGraphic = "Enemy_Sworn_Mortoad_Move",
		StartGraphic = "Enemy_Sworn_Mortoad_Move",
		StopGraphic = "Enemy_Sworn_Mortoad_Idle",
		RotationSpeed = 700,
		CosmeticRotationSpeed = 350,
		Speed = 200.0,
		Thing = {
			GrannyModel = "Mortoad_Mesh",
			EditorOutlineDrawBounds = false,
			Graphic = "Enemy_Sworn_Mortoad_Idle",
			Tallness = 200,
			Scale = 1.0,
			SelectionHeight = 300.0,
			SelectionWidth = 260.0,
			SelectionShiftY = 50.0,
			Points = diamond_points(74, 37),
		},
	},
	{
		Name = "Sworn_MajorMortoad",
		InheritFrom = "Sworn_Mortoad",
		DisplayInEditor = true,
		MoveGraphic = "Enemy_Sworn_MajorMortoad_Move",
		StartGraphic = "Enemy_Sworn_MajorMortoad_Move",
		StopGraphic = "Enemy_Sworn_MajorMortoad_Idle",
		Speed = 185.0,
		Thing = {
			GrannyModel = "MajorMortoad_Mesh",
			Graphic = "Enemy_Sworn_MajorMortoad_Idle",
			Tallness = 250,
			Scale = 1.25,
			SelectionHeight = 360.0,
			SelectionWidth = 310.0,
			SelectionShiftY = 65.0,
			Points = diamond_points(92, 46),
		},
	},
	{
		Name = "Sworn_Snake",
		InheritFrom = "1_BaseEnemy",
		DisplayInEditor = true,
		MoveGraphic = "Enemy_Sworn_Snake_Move",
		StartGraphic = "Enemy_Sworn_Snake_Move",
		StopGraphic = "Enemy_Sworn_Snake_Idle",
		RotationSpeed = 900,
		CosmeticRotationSpeed = 450,
		Speed = 280.0,
		Thing = {
			GrannyModel = "Snake_Mesh",
			EditorOutlineDrawBounds = false,
			Graphic = "Enemy_Sworn_Snake_Idle",
			Tallness = 90,
			Scale = 0.6,
			OffsetZ = 0,
			SelectionHeight = 160.0,
			SelectionWidth = 180.0,
			SelectionShiftY = 20.0,
			Points = diamond_points(50, 25),
		},
	},
}

local enemiesFile = rom.path.combine(rom.paths.Content(), "Game", "Units", "Enemies.sjson")
sjson.hook(enemiesFile, function(data)
	for _, unit in ipairs(SWORN_SJSON_UNITS) do
		table.insert(data.Units, unit)
	end
end)

local SWORN_VFX_PKG = "JarlUlsfark-SWORNConstructs_EnemyVFX"

game.UnitSetData.SwornEnemies = {
	Sworn_AxeThrower = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 180,
		IsAggroedSound = "/SFX/Enemy Sounds/Bloodless01/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Bloodless01/EmoteDying",
		Material = "Bone",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { "AxeThrower_Albedo", SWORN_VFX_PKG },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 900,
		StunAnimations = {
			Default = "Enemy_Sworn_AxeThrower_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_AxeThrowerThrow",
		},
		GeneratorData = {
			DifficultyRating = 35,
		},
	},

	Sworn_MajorAxeThrower = {
		InheritFrom = { "Sworn_AxeThrower" },
		MaxHealth = 420,
		HealthBuffer = 280,
		HealthBarType = "Medium",
		HealthBarOffsetY = -140,
		LoadPackages = { "SwornMajorAxeThrower_Tex", SWORN_VFX_PKG },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorAxeThrower_HitStun",
		},
		WeaponOptions = {
			"Sworn_MajorAxeThrowerThrow",
			"Sworn_MajorAxeThrowerSpiral",
		},
		GeneratorData = {
			DifficultyRating = 75,
		},
	},

	Sworn_Boar = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 220,
		IsAggroedSound = "/SFX/Enemy Sounds/WretchedThug/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/WretchedThug/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { "Boar_Albedo", SWORN_VFX_PKG },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 850,
		StunAnimations = {
			Default = "Enemy_Sworn_Boar_HitStun",
			Heavy = "Enemy_Sworn_Boar_Stun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_BoarCharge",
		},
		GeneratorData = {
			DifficultyRating = 40,
		},
	},

	Sworn_MajorBoar = {
		InheritFrom = { "Sworn_Boar" },
		MaxHealth = 520,
		HealthBuffer = 340,
		HealthBarType = "Medium",
		HealthBarOffsetY = -150,
		LoadPackages = { "SwornMajorBoar_Tex", SWORN_VFX_PKG },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorBoar_HitStun",
			Heavy = "Enemy_Sworn_MajorBoar_Stun",
		},
		WeaponOptions = {
			"Sworn_MajorBoarCharge",
			"Sworn_MajorBoarStomp",
		},
		GeneratorData = {
			DifficultyRating = 85,
		},
	},

	Sworn_HammerMob = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 260,
		IsAggroedSound = "/SFX/Enemy Sounds/WretchedThug/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/WretchedThug/EmoteDying",
		Material = "Stone",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { "HammerMob_Albedo", SWORN_VFX_PKG },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 850,
		StunAnimations = {
			Default = "Enemy_Sworn_HammerMob_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_HammerMobSwing",
		},
		GeneratorData = {
			DifficultyRating = 45,
		},
	},

	Sworn_MajorHammerMob = {
		InheritFrom = { "Sworn_HammerMob" },
		MaxHealth = 600,
		HealthBuffer = 380,
		HealthBarType = "Medium",
		HealthBarOffsetY = -160,
		LoadPackages = { "SwornMajorHammerMob_Tex", SWORN_VFX_PKG },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorHammerMob_HitStun",
			Heavy = "Enemy_Sworn_MajorHammerMob_Stun",
		},
		WeaponOptions = {
			"Sworn_MajorHammerMobSwing",
			"Sworn_MajorHammerMobShockwave",
		},
		GeneratorData = {
			DifficultyRating = 90,
		},
	},

	Sworn_Mortoad = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 200,
		IsAggroedSound = "/SFX/Enemy Sounds/Bloodless02/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Bloodless02/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { "Mortoad_Albedo", SWORN_VFX_PKG },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 950,
		StunAnimations = {
			Default = "Enemy_Sworn_Mortoad_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_MortoadMortar",
			"Sworn_MortoadJump",
		},
		GeneratorData = {
			DifficultyRating = 40,
		},
	},

	Sworn_MajorMortoad = {
		InheritFrom = { "Sworn_Mortoad" },
		MaxHealth = 480,
		HealthBuffer = 300,
		HealthBarType = "Medium",
		HealthBarOffsetY = -145,
		LoadPackages = { "SwornMajorMortoad_Tex", SWORN_VFX_PKG },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorMortoad_HitStun",
		},
		WeaponOptions = {
			"Sworn_MajorMortoadMortar",
			"Sworn_MajorMortoadJump",
		},
		GeneratorData = {
			DifficultyRating = 80,
		},
	},

	Sworn_Snake = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 150,
		IsAggroedSound = "/SFX/Enemy Sounds/Guard/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Guard/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { "Snake_Albedo", SWORN_VFX_PKG },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 900,
		StunAnimations = {
			Default = "Enemy_Sworn_Snake_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_SnakeLunge",
			"Sworn_SnakeSpit",
		},
		GeneratorData = {
			DifficultyRating = 30,
		},
	},
}

game.OverwriteTableKeys(game.EnemyData, game.UnitSetData.SwornEnemies)
for enemyName, _ in pairs(game.UnitSetData.SwornEnemies) do
	if game.EnemyData[enemyName] then
		game.ProcessDataInheritance(game.EnemyData[enemyName], game.EnemyData)
	end
end
