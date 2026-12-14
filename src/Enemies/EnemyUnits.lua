---@meta _
---@diagnostic disable: lowercase-global

local SWORN_PKG_WIRRAL = "JarlUlsfark-SWORNConstructs_BiomeWirralForest"
local SWORN_PKG_CORNWALL = "JarlUlsfark-SWORNConstructs_BiomeCornwallTownship"
local SWORN_PKG_DEEP_HARBOR = "JarlUlsfark-SWORNConstructs_BiomeDeepHarbor"
local SWORN_PKG_CAMELOT = "JarlUlsfark-SWORNConstructs_BiomeCamelot"
local SWORN_PKG_BOSS_PERCIVAL = "JarlUlsfark-SWORNConstructs_BossPercival"
local SWORN_PKG_BOSS_GAWAIN = "JarlUlsfark-SWORNConstructs_BossGawain"
local SWORN_PKG_BOSS_LADY_KAY = "JarlUlsfark-SWORNConstructs_BossLadyKay"
local SWORN_PKG_BOSS_DAGONET = "JarlUlsfark-SWORNConstructs_BossDagonet"
local SWORN_PKG_BOSS_KING_ARTHUR = "JarlUlsfark-SWORNConstructs_BossKingArthur"
local SWORN_PKG_BOSS_DRAGON_ARTHUR = "JarlUlsfark-SWORNConstructs_BossDragonArthur"
local SWORN_PKG_BOSS_MORGANA = "JarlUlsfark-SWORNConstructs_BossMorgana"
local SWORN_PKG_BOSS_BEDIVERE = "JarlUlsfark-SWORNConstructs_BossBedivere"
local SWORN_PKG_BOSS_AGRAVAIN = "JarlUlsfark-SWORNConstructs_BossAgravain"
local SWORN_PKG_CHALLENGES = "JarlUlsfark-SWORNConstructs_Challenges"

function game.SwornBossStagedAI(enemy)
	if not enemy or enemy.IsDead then
		return
	end
	if enemy.UseBossHealthBar and not enemy.HasHealthBar then
		game.thread(game.CreateBossHealthBar, enemy)
	end
	if enemy.BossIntroAnimation ~= nil then
		game.SetUnitInvulnerable(enemy)
		game.SetAnimation({ DestinationId = enemy.ObjectId, Name = enemy.BossIntroAnimation })
		if enemy.BossIntroFx ~= nil then
			game.CreateAnimation({ Name = enemy.BossIntroFx, DestinationId = enemy.ObjectId })
		end
		game.wait(enemy.BossIntroDuration or 1.4, enemy.AIThreadName)
		if not enemy.IsDead then
			game.SetUnitVulnerable(enemy)
		end
	end
	if not enemy.IsDead then
		game.StagedAI(enemy)
	end
end

function game.SwornKillSpawnerMinions(victim)
	if not victim or not victim.ObjectId or not game.ActiveEnemies then
		return
	end
	local spawnGroupName = "Spawner" .. victim.ObjectId
	local ids = game.GetIds({ Name = spawnGroupName })
	if not ids then
		return
	end
	for _, minionId in ipairs(ids) do
		local minion = game.ActiveEnemies[minionId]
		if minion and not minion.IsDead and minion.Name ~= "Sworn_MaulerRatTwin" then
			game.thread(game.Kill, minion, { BlockLoot = true, Silent = true })
		end
	end
end

function game.SwornMaulerRatOnDeath(victim, args)
	if game.ActiveEnemies then
		for enemyId, enemy in pairs(game.ActiveEnemies) do
			if enemy and not enemy.IsDead and enemyId ~= victim.ObjectId and (enemy.Name == "Sworn_MaulerRat" or enemy.Name == "Sworn_MaulerRatTwin") then
				enemy.MaulerRatTwinDead = true
				game.CreateAnimation({ Name = "Sworn_MaulerRatRoarFx", DestinationId = enemyId })
				return
			end
		end
	end
	game.GenericBossKillPresentation(victim, args)
end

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
		LoadPackages = { SWORN_PKG_WIRRAL },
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
		LoadPackages = { SWORN_PKG_WIRRAL },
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
		LoadPackages = { SWORN_PKG_WIRRAL },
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
		LoadPackages = { SWORN_PKG_WIRRAL },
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
		LoadPackages = { SWORN_PKG_WIRRAL },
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
		LoadPackages = { SWORN_PKG_WIRRAL },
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
		LoadPackages = { SWORN_PKG_WIRRAL },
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
		LoadPackages = { SWORN_PKG_WIRRAL },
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
		LoadPackages = { SWORN_PKG_WIRRAL },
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

	Sworn_TreantScourge = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = false,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "TreantScourgeMinibossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_TreantScourge_Death",
		DeathSound = "/SFX/Enemy Sounds/Treant/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteHurt",
		MaxHealth = 4200,
		HealthBarOffsetY = -250,
		Material = "Organic",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_WIRRAL },
		StunAnimations = {},
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 3.0,
		},
		OutgoingDamageModifiers = {
			{
				NonPlayerMultiplier = 0,
			},
		},
		AIOptions = {
			"AttackerAI",
		},
		WeaponOptions = {
			"Sworn_TreantScourgeBeam",
			"Sworn_TreantScourgeVolley",
			"Sworn_TreantScourgeMortar",
			"Sworn_TreantScourgeJump",
			"Sworn_TreantScourgeSummon",
		},
		GeneratorData = {
			DifficultyRating = 100,
		},
	},

	Sworn_QuestingBeast = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = false,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "QuestingBeastMinibossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_QuestingBeast_Death",
		DeathSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteHurt",
		MaxHealth = 5000,
		HealthBarOffsetY = -250,
		Material = "Organic",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_WIRRAL },
		StunAnimations = {},
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 3.0,
		},
		OutgoingDamageModifiers = {
			{
				NonPlayerMultiplier = 0,
			},
		},
		AIOptions = {
			"AttackerAI",
		},
		WeaponOptions = {
			"Sworn_QuestingBeastTrailShot",
			"Sworn_QuestingBeastMortar",
			"Sworn_QuestingBeastTailSpin",
			"Sworn_QuestingBeastLeap",
			"Sworn_QuestingBeastSummon",
		},
		GeneratorData = {
			DifficultyRating = 100,
		},
	},

	-- Cornwall Township (Biome 2) Enemies
	Sworn_BombCaster = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 180,
		IsAggroedSound = "/SFX/Enemy Sounds/Bloodless02/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Bloodless02/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_CORNWALL },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 950,
		StunAnimations = {
			Default = "Enemy_Sworn_BombCaster_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_BombCasterThrow",
		},
		GeneratorData = {
			DifficultyRating = 40,
		},
	},

	Sworn_MajorBombCaster = {
		InheritFrom = { "Sworn_BombCaster" },
		MaxHealth = 440,
		HealthBuffer = 280,
		HealthBarType = "Medium",
		HealthBarOffsetY = -145,
		LoadPackages = { SWORN_PKG_CORNWALL },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorBombCaster_HitStun",
		},
		WeaponOptions = {
			"Sworn_MajorBombCasterThrow",
		},
		GeneratorData = {
			DifficultyRating = 80,
		},
	},

	Sworn_GooMortar = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 220,
		IsAggroedSound = "/SFX/Enemy Sounds/Bloodless02/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Bloodless02/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_CORNWALL },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 1000,
		StunAnimations = {
			Default = "Enemy_Sworn_GooMortar_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_GooMortarLob",
		},
		GeneratorData = {
			DifficultyRating = 45,
		},
	},

	Sworn_MajorGooMortar = {
		InheritFrom = { "Sworn_GooMortar" },
		MaxHealth = 520,
		HealthBuffer = 340,
		HealthBarType = "Medium",
		HealthBarOffsetY = -150,
		LoadPackages = { SWORN_PKG_CORNWALL },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorGooMortar_HitStun",
		},
		WeaponOptions = {
			"Sworn_MajorGooMortarLob",
		},
		GeneratorData = {
			DifficultyRating = 85,
		},
	},

	Sworn_Mosquito = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainSmall",
		ActivateFx2 = "EnemyPreSpawnStandingSmall",
		ActivateFxPreSpawn = "EnemySpawnBurstSmall",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 130,
		IsAggroedSound = "/SFX/Enemy Sounds/Guard/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Guard/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_CORNWALL },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 950,
		StunAnimations = {
			Default = "Enemy_Sworn_Mosquito_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_MosquitoSpit",
		},
		GeneratorData = {
			DifficultyRating = 30,
		},
	},

	Sworn_MajorMosquito = {
		InheritFrom = { "Sworn_Mosquito" },
		MaxHealth = 320,
		HealthBuffer = 220,
		HealthBarType = "Medium",
		HealthBarOffsetY = -140,
		LoadPackages = { SWORN_PKG_CORNWALL },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorMosquito_HitStun",
		},
		WeaponOptions = {
			"Sworn_MajorMosquitoSpit",
			"Sworn_MajorMosquitoDash",
		},
		GeneratorData = {
			DifficultyRating = 65,
		},
	},

	Sworn_Zombie = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 175,
		IsAggroedSound = "/SFX/Enemy Sounds/WretchedThug/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/WretchedThug/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_CORNWALL },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 850,
		StunAnimations = {
			Default = "Enemy_Sworn_Zombie_HitStun",
			Heavy = "Enemy_Sworn_Zombie_Stun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_ZombieSwipe",
		},
		GeneratorData = {
			DifficultyRating = 32,
		},
	},

	Sworn_MajorZombie = {
		InheritFrom = { "Sworn_Zombie" },
		MaxHealth = 420,
		HealthBuffer = 260,
		HealthBarType = "Medium",
		HealthBarOffsetY = -145,
		LoadPackages = { SWORN_PKG_CORNWALL },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorZombie_HitStun",
			Heavy = "Enemy_Sworn_MajorZombie_Stun",
		},
		WeaponOptions = {
			"Sworn_MajorZombieSwipe",
		},
		GeneratorData = {
			DifficultyRating = 70,
		},
	},

	Sworn_Berserker = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 230,
		IsAggroedSound = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_CORNWALL },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 900,
		StunAnimations = {
			Default = "Enemy_Sworn_Berserker_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_BerserkerWhirlwind",
		},
		GeneratorData = {
			DifficultyRating = 48,
		},
	},

	Sworn_MajorBerserker = {
		InheritFrom = { "Sworn_Berserker" },
		MaxHealth = 560,
		HealthBuffer = 360,
		HealthBarType = "Medium",
		HealthBarOffsetY = -160,
		LoadPackages = { SWORN_PKG_CORNWALL },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorBerserker_HitStun",
		},
		WeaponOptions = {
			"Sworn_MajorBerserkerWhirlwind",
			"Sworn_MajorBerserkerWaves",
		},
		GeneratorData = {
			DifficultyRating = 95,
		},
	},

	Sworn_ExplodingRat = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainSmall",
		ActivateFx2 = "EnemyPreSpawnStandingSmall",
		ActivateFxPreSpawn = "EnemySpawnBurstSmall",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 95,
		IsAggroedSound = "/SFX/Enemy Sounds/Wisp/EmoteTaunting",
		DeathSound = "/SFX/Enemy Sounds/Wisp/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_CORNWALL },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 900,
		StunAnimations = {
			Default = "Enemy_Sworn_ExplodingRat_HitStun",
			Heavy = "Enemy_Sworn_ExplodingRat_Stun",
		},
		StopAnimationsOnDeath = { "Sworn_ExplodingRatFuseFx" },
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_ExplodingRatDetonate",
		},
		GeneratorData = {
			DifficultyRating = 25,
		},
	},

	Sworn_Scarecrow = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 200,
		IsAggroedSound = "/SFX/Enemy Sounds/Bloodless01/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Bloodless01/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_CORNWALL },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 1000,
		StunAnimations = {
			Default = "Enemy_Sworn_Scarecrow_HitStun",
			Heavy = "Enemy_Sworn_Scarecrow_Stun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_ScarecrowVolley",
		},
		GeneratorData = {
			DifficultyRating = 38,
		},
	},

	Sworn_ShielderScarecrow = {
		InheritFrom = { "Sworn_Scarecrow" },
		MaxHealth = 240,
		HealthBuffer = 120,
		HealthBarType = "Medium",
		HealthBarOffsetY = -145,
		PreferredSpawnPoint = "EnemyPointSupport",
		LoadPackages = { SWORN_PKG_CORNWALL },
		StunAnimations = {
			Default = "Enemy_Sworn_Scarecrow_HitStun",
			Heavy = "Enemy_Sworn_Scarecrow_Stun",
		},
		WeaponOptions = {
			"Sworn_ShielderScarecrowBuff",
			"Sworn_ShielderScarecrowVolley",
		},
		GeneratorData = {
			DifficultyRating = 55,
		},
	},

	Sworn_Pouncer = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 190,
		IsAggroedSound = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_CORNWALL },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 900,
		StunAnimations = {
			Default = "Enemy_Sworn_Pouncer_HitStun",
			Heavy = "Enemy_Sworn_Pouncer_Stun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_PouncerLeap",
		},
		GeneratorData = {
			DifficultyRating = 42,
		},
	},

	-- Cornwall Township Minibosses: The Raving Blight & Duo Mauler Rat
	Sworn_RavingBlight = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = false,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "RavingBlightMinibossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_RavingBlight_Death",
		DeathSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteHurt",
		MaxHealth = 6000,
		HealthBarOffsetY = -250,
		Material = "Organic",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_CORNWALL },
		StunAnimations = {},
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 3.0,
		},
		OutgoingDamageModifiers = {
			{
				NonPlayerMultiplier = 0,
			},
		},
		AIOptions = {
			"AttackerAI",
		},
		WeaponOptions = {
			"Sworn_RavingBlightClawCombo",
			"Sworn_RavingBlightSickleThrow",
			"Sworn_RavingBlightPoisonBarrage",
			"Sworn_RavingBlightSummon",
		},
		GeneratorData = {
			DifficultyRating = 100,
		},
	},

	Sworn_MaulerRat = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = false,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		OnDeathFunctionName = "SwornMaulerRatOnDeath",
		OnDeathFunctionArgs = {
			Message = "MaulerRatMinibossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_MaulerRat_Death",
		DeathSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteHurt",
		MaxHealth = 4000,
		HealthBarOffsetY = -265,
		Material = "Organic",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_CORNWALL },
		StunAnimations = {},
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 3.0,
		},
		OutgoingDamageModifiers = {
			{
				NonPlayerMultiplier = 0,
			},
		},
		AIOptions = {
			"AttackerAI",
		},
		WeaponOptions = {
			"Sworn_MaulerRatSpawnTwin",
			"Sworn_MaulerRatJumpSlam",
			"Sworn_MaulerRatSeismicSlam1",
			"Sworn_MaulerRatArmCannon",
			"Sworn_MaulerRatSummon",
		},
		GeneratorData = {
			DifficultyRating = 100,
		},
	},

	Sworn_MaulerRatTwin = {
		InheritFrom = { "Sworn_MaulerRat" },
		SkipAISetupOnActivate = false,
		WeaponOptions = {
			"Sworn_MaulerRatJumpSlam",
			"Sworn_MaulerRatSeismicSlam1",
			"Sworn_MaulerRatArmCannon",
			"Sworn_MaulerRatSummon",
		},
	},

	-- Cornwall Township Biome Boss: Sir Percival, The Pestilent Overseer (5-Stage SWORN Progression)
	Sworn_SirPercival = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = true,
		UseBossHealthBar = true,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		HealthBarTextId = "Sworn_SirPercival",
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "SirPercivalBossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
			IsBiomeBoss = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_SirPercival_Death",
		DeathSound = "/SFX/Enemy Sounds/Mage/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/Mage/EmoteHurt",
		MaxHealth = 10000,
		HealthBarOffsetY = -285,
		Material = "Armor",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_BOSS_PERCIVAL, SWORN_PKG_CORNWALL },
		StunAnimations = {},
		BossIntroAnimation = "Enemy_Sworn_SirPercival_Intro",
		BossIntroFx = "Sworn_PercivalPhaseSigilFx",
		BossIntroDuration = 1.6,
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 2.5,
		},
		OutgoingDamageModifiers = {
			{
				NonPlayerMultiplier = 0,
			},
		},
		AIOptions = {
			"SwornBossStagedAI",
		},
		WeaponOptions = {},
		AIEndHealthThreshold = 0.80,
		AIStages = {
			-- Stage 1 (100% -> 80%): Slash Dash (3), Charge & Spin, Goober Toss (2)
			{
				RandomAIFunctionNames = { "AttackerAI" },
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_PercivalSlashDash3",
					"Sworn_PercivalChargeThrust",
					"Sworn_PercivalGooberToss2",
				},
				AIData = {
					AIEndHealthThreshold = 0.80,
				},
			},
			-- Stage 2 (80% -> 65%): Unlocks Summon Phantoms (1) and 3-Mortar Goober Toss
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_SirPercival_CommandStart",
				TransitionSound = "/SFX/Enemy Sounds/Mage/EmoteAlerted",
				ClearEffects = true,
				FireWeapon = "Sworn_PercivalPhantom1",
				WaitDuration = 0.4,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_PercivalSlashDash3",
					"Sworn_PercivalChargeThrust",
					"Sworn_PercivalGooberToss3",
					"Sworn_PercivalPhantom1",
				},
				AIData = {
					AIEndHealthThreshold = 0.65,
				},
			},
			-- Stage 3 (65% -> 45%): Escalates Slash Dash to 5 dashes
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_SirPercival_SpiralStart",
				ClearEffects = true,
				FireWeapon = "Sworn_PercivalSlashDash5",
				WaitDuration = 0.35,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_PercivalSlashDash5",
					"Sworn_PercivalChargeThrust",
					"Sworn_PercivalGooberToss3",
					"Sworn_PercivalPhantom1",
				},
				AIData = {
					AIEndHealthThreshold = 0.45,
				},
			},
			-- Stage 4 (45% -> 30%): Escalates Summon Phantoms to 3-Phantom fan volley
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_SirPercival_CommandStart",
				TransitionSound = "/SFX/Enemy Sounds/Mage/EmoteAlerted",
				ClearEffects = true,
				FireWeapon = "Sworn_PercivalPhantom3",
				WaitDuration = 0.35,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_PercivalSlashDash5",
					"Sworn_PercivalChargeThrust",
					"Sworn_PercivalGooberToss3",
					"Sworn_PercivalPhantom3",
				},
				AIData = {
					AIEndHealthThreshold = 0.30,
				},
			},
			-- Stage 5 (30% -> 0%): Final Desperation — 7-Point Slash Dash + 5-Phantom dual volley + 3-Mortar Goober Toss
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_SirPercival_CommandStart",
				TransitionSound = "/SFX/Enemy Sounds/Mage/EmoteAlerted",
				ClearEffects = true,
				FireWeapon = "Sworn_PercivalPhantom5",
				WaitDuration = 0.3,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_PercivalSlashDash7",
					"Sworn_PercivalChargeThrust",
					"Sworn_PercivalGooberToss3",
					"Sworn_PercivalPhantom5",
				},
				AIData = {
					AIEndHealthThreshold = 0.0,
				},
			},
		},
		GeneratorData = {
			DifficultyRating = 200,
		},
	},

	-- Wirral Forest Boss 1: Gawain, Butcher of Wirral (4-Stage SWORN Progression)
	Sworn_SirGawain = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = true,
		UseBossHealthBar = true,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		HealthBarTextId = "Sworn_SirGawain",
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "SirGawainBossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
			IsBiomeBoss = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_SirGawain_Death",
		DeathSound = "/SFX/Enemy Sounds/WretchedThug/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/WretchedThug/EmoteHurt",
		MaxHealth = 6800,
		HealthBarOffsetY = -290,
		Material = "Armor",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_BOSS_GAWAIN, SWORN_PKG_WIRRAL },
		StunAnimations = {},
		BossIntroAnimation = "Enemy_Sworn_SirGawain_Intro",
		BossIntroFx = "SwornVFX_Gawain_SummonRoarFx",
		BossIntroDuration = 1.6,
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 2.5,
		},
		OutgoingDamageModifiers = {
			{
				NonPlayerMultiplier = 0,
			},
		},
		AIOptions = {
			"SwornBossStagedAI",
		},
		WeaponOptions = {},
		AIEndHealthThreshold = 0.80,
		AIStages = {
			-- Stage 1 (100% -> 80%): Wild Swings, Leaping Slam, Multi Shot
			{
				RandomAIFunctionNames = { "AttackerAI" },
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_SirGawainWildSwings",
					"Sworn_SirGawainLeapingSlam",
					"Sworn_SirGawainMultiShot",
				},
				AIData = {
					AIEndHealthThreshold = 0.80,
				},
			},
			-- Stage 2 (80% -> 60%): Unlocks Ground Waves + Summon Wirral Allies
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_SirGawain_Taunt",
				TransitionSound = "/SFX/Enemy Sounds/WretchedThug/EmoteAlerted",
				ClearEffects = true,
				FireWeapon = "Sworn_SirGawainPhaseTaunt",
				WaitDuration = 0.45,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_SirGawainWildSwings",
					"Sworn_SirGawainLeapingSlam",
					"Sworn_SirGawainMultiShot",
					"Sworn_SirGawainGroundWaves",
					"Sworn_SirGawainSummon",
				},
				AIData = {
					AIEndHealthThreshold = 0.60,
				},
			},
			-- Stage 3 (60% -> 40%): Unlocks Triple Leap Strike & 10-pillar Eruption
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_SirGawain_Taunt",
				TransitionSound = "/SFX/Enemy Sounds/WretchedThug/EmoteAlerted",
				ClearEffects = true,
				FireWeapon = "Sworn_SirGawainPhaseTaunt",
				WaitDuration = 0.4,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_SirGawainWildSwings",
					"Sworn_SirGawainTripleLeap",
					"Sworn_SirGawainGroundWaves",
					"Sworn_SirGawainMultiShot",
					"Sworn_SirGawainEruption",
				},
				AIData = {
					AIEndHealthThreshold = 0.40,
				},
			},
			-- Stage 4 (40% -> 0%): Enraged Butcher — Triple Leap, Eruption, Ground Waves, Wild Swings, Multi Shot, Summon
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_SirGawain_Taunt",
				TransitionSound = "/SFX/Enemy Sounds/WretchedThug/EmoteAlerted",
				ClearEffects = true,
				FireWeapon = "Sworn_SirGawainPhaseTaunt",
				WaitDuration = 0.35,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_SirGawainTripleLeap",
					"Sworn_SirGawainEruption",
					"Sworn_SirGawainGroundWaves",
					"Sworn_SirGawainWildSwings",
					"Sworn_SirGawainMultiShot",
					"Sworn_SirGawainSummon",
				},
				AIData = {
					AIEndHealthThreshold = 0.0,
				},
			},
		},
		GeneratorData = {
			DifficultyRating = 185,
		},
	},

	-- Wirral Forest Boss 2: Lady Kay, Wall of Camelot (4-Stage Dual-Stance SWORN Progression)
	Sworn_LadyKay = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = true,
		UseBossHealthBar = true,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		HealthBarTextId = "Sworn_LadyKay",
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "LadyKayBossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
			IsBiomeBoss = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_LadyKay_Death",
		DeathSound = "/SFX/Enemy Sounds/WretchedThug/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/WretchedThug/EmoteHurt",
		MaxHealth = 6400,
		HealthBarOffsetY = -280,
		Material = "Armor",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_BOSS_LADY_KAY, SWORN_PKG_WIRRAL },
		StunAnimations = {},
		BossIntroAnimation = "Enemy_Sworn_LadyKay_Intro",
		BossIntroFx = "SwornVFX_Kay_StanceSigilFx",
		BossIntroDuration = 1.6,
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 2.5,
		},
		OutgoingDamageModifiers = {
			{
				NonPlayerMultiplier = 0,
			},
		},
		AIOptions = {
			"SwornBossStagedAI",
		},
		WeaponOptions = {},
		AIEndHealthThreshold = 0.75,
		AIStages = {
			-- Stage 1 (100% -> 75%): Shield Stance
			{
				RandomAIFunctionNames = { "AttackerAI" },
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_LadyKayBasicSwing",
					"Sworn_LadyKayBackTurnAoE",
					"Sworn_LadyKayBullRush",
					"Sworn_LadyKayDefenseTurret",
					"Sworn_LadyKayThornSpikes",
				},
				AIData = {
					AIEndHealthThreshold = 0.75,
				},
			},
			-- Stage 2 (75% -> 50%): Vine Stance (Shield to Vine Transition)
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_LadyKay_ShieldToVine",
				TransitionSound = "/SFX/Enemy Sounds/Hecate/EmoteCharging",
				ClearEffects = true,
				FireWeapon = "Sworn_LadyKayToVineTransition",
				WaitDuration = 0.5,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_LadyKayVineMelee",
					"Sworn_LadyKayFanSpikes",
					"Sworn_LadyKayTracingVine",
					"Sworn_LadyKaySummon",
					"Sworn_LadyKayLeapingSlam",
				},
				AIData = {
					AIEndHealthThreshold = 0.50,
				},
			},
			-- Stage 3 (50% -> 25%): Bastion Shield Stance Escalation (Vine to Shield Transition)
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_LadyKay_VineToShield",
				TransitionSound = "/SFX/Enemy Sounds/Hecate/EmoteCharging",
				ClearEffects = true,
				FireWeapon = "Sworn_LadyKayToShieldTransition",
				WaitDuration = 0.5,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_LadyKayBullRush",
					"Sworn_LadyKayDefenseTurret",
					"Sworn_LadyKayThornSpikes",
					"Sworn_LadyKayLeapingSlam",
					"Sworn_LadyKayBackTurnAoE",
					"Sworn_LadyKayBasicSwing",
				},
				AIData = {
					AIEndHealthThreshold = 0.25,
				},
			},
			-- Stage 4 (25% -> 0%): Enraged Hybrid Shield & Vine Assault
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_LadyKay_ShieldToVine",
				TransitionSound = "/SFX/Enemy Sounds/Hecate/EmoteCharging",
				ClearEffects = true,
				FireWeapon = "Sworn_LadyKayToVineTransition",
				WaitDuration = 0.45,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_LadyKayFanSpikes",
					"Sworn_LadyKayTracingVine",
					"Sworn_LadyKayBullRush",
					"Sworn_LadyKayLeapingSlam",
					"Sworn_LadyKayDefenseTurret",
					"Sworn_LadyKayVineMelee",
					"Sworn_LadyKaySummon",
				},
				AIData = {
					AIEndHealthThreshold = 0.0,
				},
			},
		},
		GeneratorData = {
			DifficultyRating = 185,
		},
	},

	-- Cornwall Township Boss 2: Sir Dagonet, Grasp of The Mire (3-Stage SWORN Progression w/ 70% & 30% Rage Mode)
	Sworn_SirDagonet = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = true,
		UseBossHealthBar = true,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		HealthBarTextId = "Sworn_SirDagonet",
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "SirDagonetBossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
			IsBiomeBoss = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_SirDagonet_Death",
		DeathSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteHurt",
		MaxHealth = 9500,
		HealthBarOffsetY = -310,
		Material = "Organic",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_BOSS_DAGONET, SWORN_PKG_CORNWALL },
		StunAnimations = {},
		BossIntroAnimation = "Enemy_Sworn_SirDagonet_Intro",
		BossIntroFx = "SwornVFX_Dagonet_RageCloudFx",
		BossIntroDuration = 1.6,
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 2.5,
		},
		OutgoingDamageModifiers = {
			{
				NonPlayerMultiplier = 0,
			},
		},
		AIOptions = {
			"SwornBossStagedAI",
		},
		WeaponOptions = {},
		AIEndHealthThreshold = 0.70,
		AIStages = {
			-- Stage 1 (100% -> 70%): Meat Hook, Hook Slash 1-2-3, Basic Slash, Goo Toss (3x), Rat Balloon (3x), Firework Barrel (4x)
			{
				RandomAIFunctionNames = { "AttackerAI" },
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_SirDagonetMeatHook",
					"Sworn_SirDagonetHookSlashCombo",
					"Sworn_SirDagonetBasicSlash",
					"Sworn_SirDagonetGooToss",
					"Sworn_SirDagonetRatBalloon",
					"Sworn_SirDagonetFireworkBarrel",
				},
				AIData = {
					AIEndHealthThreshold = 0.70,
				},
			},
			-- Stage 2 (70% -> 30%): First Breakpoint — Unlocks Cowboy Lasso + Escalated Goo (4x) / Rat (4x) / Barrel (5x)
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_SirDagonet_AngryBlow",
				TransitionSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteCharging1",
				ClearEffects = true,
				FireWeapon = "Sworn_SirDagonetCowboyLasso",
				WaitDuration = 0.45,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_SirDagonetCowboyLasso",
					"Sworn_SirDagonetMeatHook",
					"Sworn_SirDagonetHookSlashCombo",
					"Sworn_SirDagonetGooTossMulti",
					"Sworn_SirDagonetRatBalloonMulti",
					"Sworn_SirDagonetFireworkBarrelMulti",
					"Sworn_SirDagonetBellyBite",
				},
				AIData = {
					AIEndHealthThreshold = 0.30,
				},
			},
			-- Stage 3 (30% -> 0%): Second Breakpoint (RAGE MODE) — Rage Poison Cloud, Chase & Cleaver Rampage, Frenzy Hook Spin
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_SirDagonet_AngryBlow",
				TransitionSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteCharging2",
				ClearEffects = true,
				FireWeapon = "Sworn_SirDagonetEnterRageMode",
				WaitDuration = 0.55,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_SirDagonetRageChaseSlash",
					"Sworn_SirDagonetRageHookSlash",
					"Sworn_SirDagonetCowboyLasso",
					"Sworn_SirDagonetGooTossMulti",
					"Sworn_SirDagonetFireworkBarrelMulti",
					"Sworn_SirDagonetBellyBite",
				},
				AIData = {
					AIEndHealthThreshold = 0.0,
				},
			},
		},
		GeneratorData = {
			DifficultyRating = 210,
		},
	},

	-- Camelot Final Boss 1: King Arthur, Lord of Camelot (4-Stage Phase 1 -> Phase 2 Ascension)
	Sworn_KingArthur = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = true,
		UseBossHealthBar = true,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		HealthBarTextId = "Sworn_KingArthur",
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "KingArthurBossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
			IsBiomeBoss = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_KingArthur_Death",
		DeathSound = "/SFX/Enemy Sounds/WretchedThug/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/WretchedThug/EmoteHurt",
		MaxHealth = 12500,
		HealthBarOffsetY = -295,
		Material = "Armor",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_BOSS_KING_ARTHUR, SWORN_PKG_CAMELOT },
		StunAnimations = {},
		BossIntroAnimation = "Enemy_Sworn_KingArthur_Intro",
		BossIntroFx = "SwornVFX_Arthur_ReviveSigilFx",
		BossIntroDuration = 1.6,
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 2.5,
		},
		OutgoingDamageModifiers = {
			{ NonPlayerMultiplier = 0 },
		},
		AIOptions = { "SwornBossStagedAI" },
		WeaponOptions = {},
		AIEndHealthThreshold = 0.70,
		AIStages = {
			-- Stage 1 (100% -> 70%): Sword Combo 1, Sword Spin 1, Holy Projectiles, Solar Rings
			{
				RandomAIFunctionNames = { "AttackerAI" },
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_KingArthurSwordCombo1",
					"Sworn_KingArthurSwordSpin1",
					"Sworn_KingArthurProjThrow1",
					"Sworn_KingArthurRings",
				},
				AIData = { AIEndHealthThreshold = 0.70 },
			},
			-- Stage 2 (70% -> 45%): Unlocks Solar Beam Cross, Sword Mortars, Phantom Blades
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_KingArthur_SwordStoneStart",
				TransitionSound = "/SFX/Enemy Sounds/Hecate/EmoteCharging",
				ClearEffects = true,
				FireWeapon = "Sworn_KingArthurRings",
				WaitDuration = 0.45,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_KingArthurSwordCombo1",
					"Sworn_KingArthurSwordSpin1",
					"Sworn_KingArthurBeam1",
					"Sworn_KingArthurSwordMortars",
					"Sworn_KingArthurPhantomBlades",
				},
				AIData = { AIEndHealthThreshold = 0.45 },
			},
			-- Stage 3 (45% -> 25%): PHASE 2 ASCENSION — Unlocks Phase 2 Combo/Spin/Beam + Flame Breath
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_KingArthur_Transition",
				TransitionSound = "/SFX/Enemy Sounds/Hecate/EmoteCharging",
				ClearEffects = true,
				FireWeapon = "Sworn_KingArthurReviveTransition",
				WaitDuration = 0.65,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_KingArthurSwordCombo2",
					"Sworn_KingArthurSwordSpin2",
					"Sworn_KingArthurBeam2",
					"Sworn_KingArthurFlameBreath",
					"Sworn_KingArthurPhantomBlades",
					"Sworn_KingArthurRings",
				},
				AIData = { AIEndHealthThreshold = 0.25 },
			},
			-- Stage 4 (25% -> 0%): Final Desperation — Unlocks Meteor Storm / Flame Mortar Barrage
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_KingArthur_Transition",
				TransitionSound = "/SFX/Enemy Sounds/WretchedThug/EmoteAlerted",
				ClearEffects = true,
				FireWeapon = "Sworn_KingArthurFlameMortarBarrage",
				WaitDuration = 0.45,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_KingArthurSwordCombo2",
					"Sworn_KingArthurSwordSpin2",
					"Sworn_KingArthurBeam2",
					"Sworn_KingArthurFlameBreath",
					"Sworn_KingArthurFlameMortarBarrage",
					"Sworn_KingArthurSwordMortars",
					"Sworn_KingArthurPhantomBlades",
				},
				AIData = { AIEndHealthThreshold = 0.0 },
			},
		},
		GeneratorData = { DifficultyRating = 240 },
	},

	-- Camelot Final Boss 2: Dragon Arthur (3-Stage Wyrm Form)
	Sworn_DragonArthur = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = true,
		UseBossHealthBar = true,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		HealthBarTextId = "Sworn_DragonArthur",
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "DragonArthurBossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
			IsBiomeBoss = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_DragonArthur_Death",
		DeathSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteHurt",
		MaxHealth = 14000,
		HealthBarOffsetY = -330,
		Material = "Organic",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_BOSS_DRAGON_ARTHUR, SWORN_PKG_CAMELOT },
		StunAnimations = {},
		BossIntroAnimation = "Enemy_Sworn_DragonArthur_Intro",
		BossIntroFx = "SwornVFX_Dragon_RoarWaveFx",
		BossIntroDuration = 1.6,
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 2.5,
		},
		OutgoingDamageModifiers = {
			{ NonPlayerMultiplier = 0 },
		},
		AIOptions = { "SwornBossStagedAI" },
		WeaponOptions = {},
		AIEndHealthThreshold = 0.65,
		AIStages = {
			-- Stage 1 (100% -> 65%): Bite, Fist Slam Chain, Claw Swipe, 5-Beam Fire Breath
			{
				RandomAIFunctionNames = { "AttackerAI" },
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_DragonArthurBite",
					"Sworn_DragonArthurFistSlamChain",
					"Sworn_DragonArthurSwipeSlam",
					"Sworn_DragonArthurFireBreath",
				},
				AIData = { AIEndHealthThreshold = 0.65 },
			},
			-- Stage 2 (65% -> 35%): Unlocks Storm Linear Projectiles & Camelot Knight Summon
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_DragonArthur_MeteorStart",
				TransitionSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteCharging1",
				ClearEffects = true,
				FireWeapon = "Sworn_DragonArthurRoarTransition",
				WaitDuration = 0.5,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_DragonArthurBite",
					"Sworn_DragonArthurFistSlamChain",
					"Sworn_DragonArthurSwipeSlam",
					"Sworn_DragonArthurFireBreath",
					"Sworn_DragonArthurStormProjectiles",
					"Sworn_DragonArthurSummon",
				},
				AIData = { AIEndHealthThreshold = 0.35 },
			},
			-- Stage 3 (35% -> 0%): Enraged Wyrm — Unlocks Spiral Projectiles + All Dragonfire Attacks
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_DragonArthur_MeteorStart",
				TransitionSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteCharging2",
				ClearEffects = true,
				FireWeapon = "Sworn_DragonArthurRoarTransition",
				WaitDuration = 0.5,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_DragonArthurSpiralProjectiles",
					"Sworn_DragonArthurStormProjectiles",
					"Sworn_DragonArthurFireBreath",
					"Sworn_DragonArthurFistSlamChain",
					"Sworn_DragonArthurSwipeSlam",
					"Sworn_DragonArthurBite",
					"Sworn_DragonArthurSummon",
				},
				AIData = { AIEndHealthThreshold = 0.0 },
			},
		},
		GeneratorData = { DifficultyRating = 250 },
	},

	-- Camelot Final Boss 3: Morgana, The Mutinous Fae (+ Morgana's Phantom Clone)
	Sworn_Morgana = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = true,
		UseBossHealthBar = true,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		HealthBarTextId = "Sworn_Morgana",
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "MorganaBossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
			IsBiomeBoss = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_Morgana_Death",
		DeathSound = "/SFX/Enemy Sounds/Mage/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/Mage/EmoteHurt",
		MaxHealth = 13500,
		HealthBarOffsetY = -295,
		Material = "Organic",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_BOSS_MORGANA, SWORN_PKG_CAMELOT },
		StunAnimations = {},
		BossIntroAnimation = "Enemy_Sworn_Morgana_Intro",
		BossIntroFx = "SwornVFX_Morgana_ReviveBurstFx",
		BossIntroDuration = 1.6,
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 2.5,
		},
		OutgoingDamageModifiers = {
			{ NonPlayerMultiplier = 0 },
		},
		AIOptions = { "SwornBossStagedAI" },
		WeaponOptions = {},
		AIEndHealthThreshold = 0.70,
		AIStages = {
			-- Stage 1 (100% -> 70%): Multi Slash, Fae Rush, Float Shoot, Spiral Bolts
			{
				RandomAIFunctionNames = { "AttackerAI" },
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_MorganaMultiSlash1",
					"Sworn_MorganaRush1",
					"Sworn_MorganaFloatShoot",
					"Sworn_MorganaSpiral1",
				},
				AIData = { AIEndHealthThreshold = 0.70 },
			},
			-- Stage 2 (70% -> 45%): Unlocks Beam Circle & Crystal Web
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_Morgana_CastStart",
				TransitionSound = "/SFX/Enemy Sounds/Hecate/EmoteCharging",
				ClearEffects = true,
				FireWeapon = "Sworn_MorganaCrystalWeb1",
				WaitDuration = 0.45,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_MorganaMultiSlash1",
					"Sworn_MorganaRush1",
					"Sworn_MorganaBeamCircle1",
					"Sworn_MorganaSpiral1",
					"Sworn_MorganaCrystalWeb1",
				},
				AIData = { AIEndHealthThreshold = 0.45 },
			},
			-- Stage 3 (45% -> 25%): PHASE 2 REVIVE — Unlocks Summon Clones (3x) & Phase 2 Escalations
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_Morgana_Explosion",
				TransitionSound = "/SFX/Enemy Sounds/Hecate/EmoteCharging",
				ClearEffects = true,
				FireWeapon = "Sworn_MorganaReviveTransition",
				WaitDuration = 0.6,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_MorganaSummonClones",
					"Sworn_MorganaMultiSlash2",
					"Sworn_MorganaRush2",
					"Sworn_MorganaBeamCircle2",
					"Sworn_MorganaSpiral2",
				},
				AIData = { AIEndHealthThreshold = 0.25 },
			},
			-- Stage 4 (25% -> 0%): Mutinous Fae — Unlocks Circling Sharks & Crystal Web 2
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_Morgana_Explosion",
				TransitionSound = "/SFX/Enemy Sounds/Hecate/EmoteCharging",
				ClearEffects = true,
				FireWeapon = "Sworn_MorganaReviveTransition",
				WaitDuration = 0.5,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_MorganaCirclingSharks",
					"Sworn_MorganaCrystalWeb2",
					"Sworn_MorganaBeamCircle2",
					"Sworn_MorganaSpiral2",
					"Sworn_MorganaRush2",
					"Sworn_MorganaMultiSlash2",
					"Sworn_MorganaSummonClones",
				},
				AIData = { AIEndHealthThreshold = 0.0 },
			},
		},
		GeneratorData = { DifficultyRating = 245 },
	},

	Sworn_MorganaClone = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		SkipAISetupOnActivate = false,
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "SwornVFX_Morgana_RushExplosionFx",
		MaxHealth = 450,
		IsAggroedSound = "/SFX/Enemy Sounds/Mage/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Mage/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_BOSS_MORGANA },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 1200,
		StunAnimations = {
			Default = "Enemy_Sworn_Morgana_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_MorganaCloneSlash",
			"Sworn_MorganaCloneRush",
		},
		GeneratorData = {
			DifficultyRating = 45,
		},
	},

	-- Deep Harbor Minibosses: The Abyssal Watcher & The Galvanic Witch
	Sworn_AbyssalWatcher = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = false,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "AbyssalWatcherMinibossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_AbyssalWatcher_Death",
		DeathSound = "/SFX/Enemy Sounds/HeavyRangedSplitterMiniboss/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/HeavyRangedSplitterMiniboss/EmoteHurt",
		MaxHealth = 7500,
		HealthBarOffsetY = -280,
		Material = "Organic",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		StunAnimations = {},
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 3.0,
		},
		OutgoingDamageModifiers = {
			{
				NonPlayerMultiplier = 0,
			},
		},
		AIOptions = {
			"AttackerAI",
		},
		WeaponOptions = {
			"Sworn_AbyssalWatcherBeam",
			"Sworn_AbyssalWatcherMortar",
			"Sworn_AbyssalWatcherBite",
			"Sworn_AbyssalWatcherSummon",
		},
		GeneratorData = {
			DifficultyRating = 120,
		},
	},

	Sworn_GalvanicWitch = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = false,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "GalvanicWitchMinibossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_GalvanicWitch_Death",
		DeathSound = "/SFX/Enemy Sounds/Mage/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/Mage/EmoteHurt",
		MaxHealth = 10000,
		HealthBarOffsetY = -290,
		Material = "Organic",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		StunAnimations = {},
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 3.0,
		},
		OutgoingDamageModifiers = {
			{
				NonPlayerMultiplier = 0,
			},
		},
		AIOptions = {
			"AttackerAI",
		},
		WeaponOptions = {
			"Sworn_GalvanicWitchOrbs",
			"Sworn_GalvanicWitchLightningBarrage",
			"Sworn_GalvanicWitchStabClose",
			"Sworn_GalvanicWitchDive",
			"Sworn_GalvanicWitchSummon",
		},
		GeneratorData = {
			DifficultyRating = 130,
		},
	},

	-- Deep Harbor (Biome 3) Enemies
	Sworn_Abomination = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 280,
		IsAggroedSound = "/SFX/Enemy Sounds/WretchedThug/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/WretchedThug/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 900,
		StunAnimations = {
			Default = "Enemy_Sworn_Abomination_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_AbominationTripleSlam",
			"Sworn_AbominationJump",
		},
		GeneratorData = {
			DifficultyRating = 55,
		},
	},

	Sworn_MajorAbomination = {
		InheritFrom = { "Sworn_Abomination" },
		MaxHealth = 680,
		HealthBuffer = 440,
		HealthBarType = "Medium",
		HealthBarOffsetY = -165,
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorAbomination_HitStun",
		},
		WeaponOptions = {
			"Sworn_MajorAbominationQuintupleSlam",
			"Sworn_MajorAbominationJump",
		},
		GeneratorData = {
			DifficultyRating = 110,
		},
	},

	Sworn_BeamShooter = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 240,
		IsAggroedSound = "/SFX/Enemy Sounds/HeavyRangedSplitterMiniboss/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/HeavyRangedSplitterMiniboss/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 1050,
		StunAnimations = {
			Default = "Enemy_Sworn_BeamShooter_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_BeamShooterBeam",
			"Sworn_BeamShooterJump",
		},
		GeneratorData = {
			DifficultyRating = 50,
		},
	},

	Sworn_MajorBeamShooter = {
		InheritFrom = { "Sworn_BeamShooter" },
		MaxHealth = 580,
		HealthBuffer = 380,
		HealthBarType = "Medium",
		HealthBarOffsetY = -160,
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorBeamShooter_HitStun",
		},
		WeaponOptions = {
			"Sworn_MajorBeamShooterBeam",
			"Sworn_MajorBeamShooterBurst",
			"Sworn_MajorBeamShooterJump",
		},
		GeneratorData = {
			DifficultyRating = 100,
		},
	},

	Sworn_OceanBiter = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 240,
		IsAggroedSound = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 950,
		StunAnimations = {
			Default = "Enemy_Sworn_OceanBiter_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_OceanBiterDive",
		},
		GeneratorData = {
			DifficultyRating = 52,
		},
	},

	Sworn_MajorOceanBiter = {
		InheritFrom = { "Sworn_OceanBiter" },
		MaxHealth = 600,
		HealthBuffer = 400,
		HealthBarType = "Medium",
		HealthBarOffsetY = -155,
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorOceanBiter_HitStun",
		},
		WeaponOptions = {
			"Sworn_MajorOceanBiterDive",
		},
		GeneratorData = {
			DifficultyRating = 105,
		},
	},

	Sworn_WaveWaller = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 250,
		IsAggroedSound = "/SFX/Enemy Sounds/Bloodless01/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Bloodless01/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 1050,
		StunAnimations = {
			Default = "Enemy_Sworn_WaveWaller_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_WaveWallerWave",
			"Sworn_WaveWallerRingSplash",
			"Sworn_WaveWallerDive",
		},
		GeneratorData = {
			DifficultyRating = 55,
		},
	},

	Sworn_MajorWaveWaller = {
		InheritFrom = { "Sworn_WaveWaller" },
		MaxHealth = 620,
		HealthBuffer = 400,
		HealthBarType = "Medium",
		HealthBarOffsetY = -160,
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorWaveWaller_HitStun",
		},
		WeaponOptions = {
			"Sworn_MajorWaveWallerTripleWave",
			"Sworn_MajorWaveWallerDoubleRing",
			"Sworn_MajorWaveWallerDive",
		},
		GeneratorData = {
			DifficultyRating = 105,
		},
	},

	Sworn_SwooperGull = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainSmall",
		ActivateFx2 = "EnemyPreSpawnStandingSmall",
		ActivateFxPreSpawn = "EnemySpawnBurstSmall",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 155,
		IsAggroedSound = "/SFX/Enemy Sounds/Guard/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Guard/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 950,
		StunAnimations = {
			Default = "Enemy_Sworn_SwooperGull_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_SwooperGullSwoop",
		},
		GeneratorData = {
			DifficultyRating = 35,
		},
	},

	Sworn_HarpoonShooter = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 195,
		IsAggroedSound = "/SFX/Enemy Sounds/Bloodless01/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Bloodless01/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 1150,
		StunAnimations = {
			Default = "Enemy_Sworn_HarpoonShooter_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_HarpoonShooterShot",
			"Sworn_HarpoonShooterDive",
		},
		GeneratorData = {
			DifficultyRating = 42,
		},
	},

	Sworn_InkSpitter = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 190,
		IsAggroedSound = "/SFX/Enemy Sounds/Guard/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Guard/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 950,
		StunAnimations = {
			Default = "Enemy_Sworn_InkSpitter_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_InkSpitterCone",
			"Sworn_InkSpitterJump",
		},
		GeneratorData = {
			DifficultyRating = 38,
		},
	},

	Sworn_IslandMortar = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 235,
		IsAggroedSound = "/SFX/Enemy Sounds/Bloodless02/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Bloodless02/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 1050,
		StunAnimations = {
			Default = "Enemy_Sworn_IslandMortar_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_IslandMortarBarrage",
			"Sworn_IslandMortarJump",
		},
		GeneratorData = {
			DifficultyRating = 48,
		},
	},

	Sworn_IslandSwarmer = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainSmall",
		ActivateFx2 = "EnemyPreSpawnStandingSmall",
		ActivateFxPreSpawn = "EnemySpawnBurstSmall",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 125,
		IsAggroedSound = "/SFX/Enemy Sounds/Guard/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Guard/EmoteDying",
		Material = "Organic",
		HealthBarType = "Small",
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_DEEP_HARBOR },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 950,
		StunAnimations = {
			Default = "Enemy_Sworn_IslandSwarmer_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_IslandSwarmerSpit",
			"Sworn_IslandSwarmerHop",
		},
		GeneratorData = {
			DifficultyRating = 25,
		},
	},

	-- Camelot (Biome 4) Knights
	Sworn_SwordKnight = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 480,
		HealthBuffer = 320,
		IsAggroedSound = "/SFX/Enemy Sounds/Guard/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Guard/EmoteDying",
		Material = "Bone",
		HealthBarType = "Medium",
		HealthBarOffsetY = -150,
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_CAMELOT },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 950,
		StunAnimations = {
			Default = "Enemy_Sworn_SwordKnight_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_SwordKnightCombo",
			"Sworn_SwordKnightLunge",
			"Sworn_SwordKnightJump",
		},
		GeneratorData = {
			DifficultyRating = 85,
		},
	},

	Sworn_HammerKnight = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 640,
		HealthBuffer = 440,
		IsAggroedSound = "/SFX/Enemy Sounds/WretchedThug/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/WretchedThug/EmoteDying",
		Material = "Bone",
		HealthBarType = "Medium",
		HealthBarOffsetY = -165,
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_CAMELOT },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 950,
		StunAnimations = {
			Default = "Enemy_Sworn_HammerKnight_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_HammerKnightRingSlam",
			"Sworn_HammerKnightSpin",
		},
		GeneratorData = {
			DifficultyRating = 110,
		},
	},

	Sworn_BowKnight = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 440,
		HealthBuffer = 280,
		IsAggroedSound = "/SFX/Enemy Sounds/Bloodless01/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Bloodless01/EmoteDying",
		Material = "Bone",
		HealthBarType = "Medium",
		HealthBarOffsetY = -150,
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_CAMELOT },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 1100,
		StunAnimations = {
			Default = "Enemy_Sworn_BowKnight_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_BowKnightSniperShot",
			"Sworn_BowKnightTripleShot",
			"Sworn_BowKnightJumpAway",
		},
		GeneratorData = {
			DifficultyRating = 90,
		},
	},

	Sworn_MageKnight = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFx2 = "EnemyPreSpawnStandingMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		ActivateStartAlpha = 1.0,
		DeathFx = "EnemyDeathFxIris",
		MaxHealth = 520,
		HealthBuffer = 360,
		IsAggroedSound = "/SFX/Enemy Sounds/Bloodless02/EmoteAlerted",
		DeathSound = "/SFX/Enemy Sounds/Bloodless02/EmoteDying",
		Material = "Bone",
		HealthBarType = "Medium",
		HealthBarOffsetY = -155,
		PreferredSpawnPoint = "EnemyPointRanged",
		LoadPackages = { SWORN_PKG_CAMELOT },
		AIOptions = { "AggroAI" },
		PostAggroAI = "AttackerAI",
		AIAggroRange = 1100,
		StunAnimations = {
			Default = "Enemy_Sworn_MageKnight_HitStun",
		},
		DefaultAIData = {
			DeepInheritance = true,
		},
		WeaponOptions = {
			"Sworn_MageKnightBurstingOrb",
			"Sworn_MageKnightMortarBarrage",
			"Sworn_MageKnightTeleport",
		},
		GeneratorData = {
			DifficultyRating = 105,
		},
	},

	-- Deep Harbor Boss 1: Lady Bedivere, The Abyss Commander
	Sworn_LadyBedivere = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = true,
		UseBossHealthBar = true,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		HealthBarTextId = "Sworn_LadyBedivere",
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "LadyBedivereBossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
			IsBiomeBoss = true,
		},
		OnDeathThreadedFunctionName = "SwornKillSpawnerMinions",
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_LadyBedivere_Death",
		DeathSound = "/SFX/Enemy Sounds/Mage/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/Mage/EmoteHurt",
		MaxHealth = 10800,
		HealthBarOffsetY = -280,
		Material = "Organic",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_BOSS_BEDIVERE, SWORN_PKG_DEEP_HARBOR },
		StunAnimations = {},
		BossIntroAnimation = "Enemy_Sworn_LadyBedivere_Intro",
		BossIntroFx = "SwornVFX_Bedivere_CommanderSigilFx",
		BossIntroDuration = 1.5,
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 2.5,
		},
		OutgoingDamageModifiers = {
			{ NonPlayerMultiplier = 0 },
		},
		AIOptions = { "SwornBossStagedAI" },
		WeaponOptions = {},
		AIEndHealthThreshold = 0.75,
		AIStages = {
			-- Stage 1 (100% -> 75%): Spear Sweep, Triple Spear, Flintlock Burst, Retreating Sweep
			{
				RandomAIFunctionNames = { "AttackerAI" },
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_LadyBedivereSpearSweep",
					"Sworn_LadyBedivereTripleSpear",
					"Sworn_LadyBedivereGunshot",
					"Sworn_LadyBedivereRetreatingSweep",
				},
				AIData = { AIEndHealthThreshold = 0.75 },
			},
			-- Stage 2 (75% -> 50%): Unlocks Tidal Waves & Abyssal Bubbles
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_LadyBedivere_EruptionSlam",
				TransitionSound = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam",
				ClearEffects = true,
				FireWeapon = "Sworn_LadyBedivereStagePulse",
				WaitDuration = 0.45,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_LadyBedivereWaveAttack",
					"Sworn_LadyBedivereBubbleBarrage",
					"Sworn_LadyBedivereTripleSpear",
					"Sworn_LadyBedivereSpearSweep",
					"Sworn_LadyBedivereGunshot",
					"Sworn_LadyBedivereRetreatingSweep",
				},
				AIData = { AIEndHealthThreshold = 0.50 },
			},
			-- Stage 3 (50% -> 25%): Unlocks Eruption Slam & Acrobatic Gun Jump Fan
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_LadyBedivere_EruptionSlam",
				TransitionSound = "/SFX/Enemy Sounds/Hecate/EmoteCharging",
				ClearEffects = true,
				FireWeapon = "Sworn_LadyBedivereStagePulse",
				WaitDuration = 0.45,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_LadyBedivereEruptionSlam",
					"Sworn_LadyBedivereGunJumpAttack",
					"Sworn_LadyBedivereWaveAttack",
					"Sworn_LadyBedivereBubbleBarrage",
					"Sworn_LadyBedivereTripleSpear",
					"Sworn_LadyBedivereGunshot",
					"Sworn_LadyBedivereRetreatingSweep",
				},
				AIData = { AIEndHealthThreshold = 0.25 },
			},
			-- Stage 4 (25% -> 0%): Abyss Commander — Unlocks Shark Surge & Crew Summons
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_LadyBedivere_SharkSummon",
				TransitionSound = "/SFX/Enemy Sounds/Hecate/EmoteCharging",
				ClearEffects = true,
				FireWeapon = "Sworn_LadyBedivereStagePulse",
				WaitDuration = 0.5,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_LadyBedivereSharkSummon",
					"Sworn_LadyBedivereEruptionSlam",
					"Sworn_LadyBedivereGunJumpAttack",
					"Sworn_LadyBedivereWaveAttack",
					"Sworn_LadyBedivereBubbleBarrage",
					"Sworn_LadyBedivereTripleSpear",
					"Sworn_LadyBedivereGunshot",
					"Sworn_LadyBedivereSpearSweep",
				},
				AIData = { AIEndHealthThreshold = 0.0 },
			},
		},
		GeneratorData = { DifficultyRating = 220 },
	},

	-- Deep Harbor Boss 2: Lady Agravain, Scourge of Ships
	Sworn_LadyAgravain = {
		InheritFrom = { "BaseBossEnemy", "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		IsBoss = true,
		UseBossHealthBar = true,
		SkipAISetupOnActivate = false,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		IgnoreSprintPhasingStasisStun = true,
		BlockRespawnShrineUpgrade = true,
		StartAggroed = true,
		HealthBarTextId = "Sworn_LadyAgravain",
		OnDeathFunctionName = "GenericBossKillPresentation",
		OnDeathFunctionArgs = {
			Message = "LadyAgravainBossDefeatedMessage",
			StartPanTime = 1.0,
			EndPanTime = 5.0,
			EndAngle = 270,
			FlashRed = true,
			MessageDelay = 0.5,
			EndMusicEarly = true,
			IsBiomeBoss = true,
		},
		DeathFx = "EnemyDeathFx_Medium",
		DeathAnimation = "Enemy_Sworn_LadyAgravain_Death",
		DeathSound = "/SFX/Enemy Sounds/HarpyCutter/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/Mage/EmoteHurt",
		MaxHealth = 10500,
		HealthBarOffsetY = -285,
		Material = "Organic",
		PreferredSpawnPoint = "EnemyPointMelee",
		LoadPackages = { SWORN_PKG_BOSS_AGRAVAIN, SWORN_PKG_DEEP_HARBOR },
		StunAnimations = {},
		BossIntroAnimation = "Enemy_Sworn_LadyAgravain_Intro",
		BossIntroFx = "SwornVFX_Agravain_StormSigilFx",
		BossIntroDuration = 1.5,
		DefaultAIData = {
			DeepInheritance = true,
			MoveWithinRangeTimeout = 2.5,
		},
		OutgoingDamageModifiers = {
			{ NonPlayerMultiplier = 0 },
		},
		AIOptions = { "SwornBossStagedAI" },
		WeaponOptions = {},
		AIEndHealthThreshold = 0.70,
		AIStages = {
			-- Stage 1 (100% -> 70%): 3-Hit Claw Combo, Advancing Kick, Harpy Rush, 3-Quill Fan
			{
				RandomAIFunctionNames = { "AttackerAI" },
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_LadyAgravainClawCombo3",
					"Sworn_LadyAgravainAdvancingKick",
					"Sworn_LadyAgravainHarpyRush",
					"Sworn_LadyAgravainQuillToss3",
				},
				AIData = { AIEndHealthThreshold = 0.70 },
			},
			-- Stage 2 (70% -> 35%): Unlocks 4-Hit Claws, 5-Quill Fan, Quill Spin, Dive Attack, Scream & Shadow Clone
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_LadyAgravain_Scream",
				TransitionSound = "/SFX/Enemy Sounds/HarpyCutter/EmoteAlerted",
				ClearEffects = true,
				FireWeapon = "Sworn_LadyAgravainScream",
				WaitDuration = 0.45,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_LadyAgravainClawCombo4",
					"Sworn_LadyAgravainDiveAttack",
					"Sworn_LadyAgravainHarpyRush",
					"Sworn_LadyAgravainQuillToss5",
					"Sworn_LadyAgravainQuillSpin",
					"Sworn_LadyAgravainShadowClone",
					"Sworn_LadyAgravainScream",
					"Sworn_LadyAgravainAdvancingKick",
				},
				AIData = { AIEndHealthThreshold = 0.35 },
			},
			-- Stage 3 (35% -> 0%): Scourge of Ships — Unlocks 6-Volley Quill Mortar Feather Rain
			{
				RandomAIFunctionNames = { "AttackerAI" },
				TransitionFunction = "BossStageTransition",
				TransitionAnimation = "Enemy_Sworn_LadyAgravain_Scream",
				TransitionSound = "/SFX/Enemy Sounds/HarpyCutter/EmoteAlerted",
				ClearEffects = true,
				FireWeapon = "Sworn_LadyAgravainScream",
				WaitDuration = 0.5,
				UnequipAllWeapons = true,
				EquipWeapons = {
					"Sworn_LadyAgravainQuillMortar",
					"Sworn_LadyAgravainShadowClone",
					"Sworn_LadyAgravainQuillSpin",
					"Sworn_LadyAgravainDiveAttack",
					"Sworn_LadyAgravainHarpyRush",
					"Sworn_LadyAgravainClawCombo4",
					"Sworn_LadyAgravainQuillToss5",
					"Sworn_LadyAgravainScream",
				},
				AIData = { AIEndHealthThreshold = 0.0 },
			},
		},
		GeneratorData = { DifficultyRating = 220 },
	},

	-- Challenge & Special Encounter Entities
	Sworn_CrystalSpawner = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		SkipAISetupOnActivate = false,
		StartAggroed = true,
		HealthBuffer = 0,
		HealthBufferMultiplier = 0,
		BlockEliteAttributes = true,
		EndThreadWaitsOnStun = false,
		ImmuneToStun = true,
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		DeathFx = "SwornVFX_Challenge_CrystalBreakFx",
		DeathAnimation = "Enemy_Sworn_CrystalSpawner_Death",
		DeathSound = "/SFX/Enemy Sounds/HeavyRangedSplitterMiniboss/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/HeavyRangedSplitterMiniboss/EmoteHurt",
		OnDeathFunctionName = "SwornOnCrystalSpawnerDeath",
		MaxHealth = 220,
		HealthBarType = "Medium",
		HealthBarOffsetY = -180,
		Material = "Stone",
		LoadPackages = { SWORN_PKG_CHALLENGES },
		StunAnimations = {},
		DefaultAIData = {
			DeepInheritance = true,
		},
		AIOptions = { "SwornCrystalSpawnerAI" },
		WeaponOptions = {},
		GeneratorData = { DifficultyRating = 35 },
	},

	Sworn_CrystalBeacon = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		BlockCharm = true,
		IgnoreSpeedShrine = true,
		ImmuneToPolymorph = true,
		StartAggroed = true,
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		DeathFx = "SwornVFX_Challenge_CrystalBreakFx",
		DeathAnimation = "Enemy_Sworn_CrystalBeacon_Death",
		DeathSound = "/SFX/Enemy Sounds/HeavyRangedSplitterMiniboss/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/HeavyRangedSplitterMiniboss/EmoteHurt",
		OnDeathFunctionName = "SwornOnCrystalBeaconDeath",
		MaxHealth = 650,
		HealthBuffer = 250,
		HealthBarType = "Large",
		HealthBarOffsetY = -220,
		Material = "Stone",
		LoadPackages = { SWORN_PKG_CHALLENGES },
		StunAnimations = {},
		DefaultAIData = {
			DeepInheritance = true,
		},
		AIOptions = { "AttackerAI" },
		WeaponOptions = { "Sworn_CrystalBeaconPulse" },
		GeneratorData = { DifficultyRating = 65 },
	},

	Sworn_LootGoblin = {
		InheritFrom = { "BaseFEnemy", "BaseVulnerableEnemy" },
		BlockRaiseDead = true,
		BlockCharm = true,
		ImmuneToPolymorph = true,
		ImmuneToStun = true,
		EndThreadWaitsOnStun = false,
		IgnoreCastSlow = true,
		StartAggroed = true,
		ActivateFx = "EnemyPreSpawnTerrainMedium",
		ActivateFxPreSpawn = "EnemySpawnBurstMedium",
		DeathFx = "SwornVFX_Challenge_GoblinPortalFx",
		DeathSound = "/SFX/Enemy Sounds/Wisp/EmoteDying",
		HealthDamageSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteHurt",
		OnDamagedFunctionName = "SwornOnLootGoblinDamaged",
		OnDeathFunctionName = "SwornOnLootGoblinDeath",
		MaxHealth = 1400,
		HealthBarType = "Boss",
		HealthBarOffsetY = -195,
		Material = "Organic",
		LoadPackages = { SWORN_PKG_CHALLENGES },
		StunAnimations = {},
		DefaultAIData = {
			DeepInheritance = true,
		},
		AIOptions = { "SwornLootGoblinAI" },
		WeaponOptions = {},
		GeneratorData = { DifficultyRating = 90 },
	},
}

game.OverwriteTableKeys(game.EnemyData, game.UnitSetData.SwornEnemies)
for enemyName, _ in pairs(game.UnitSetData.SwornEnemies) do
	if game.EnemyData[enemyName] then
		game.ProcessDataInheritance(game.EnemyData[enemyName], game.EnemyData)
	end
end
