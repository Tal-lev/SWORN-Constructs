---@meta _
---@diagnostic disable: lowercase-global

local SWORN_PKG_WIRRAL = "JarlUlsfark-SWORNConstructs_BiomeWirralForest"
local SWORN_PKG_BOSS_GAWAIN = "JarlUlsfark-SWORNConstructs_BossGawain"
local SWORN_PKG_BOSS_LADY_KAY = "JarlUlsfark-SWORNConstructs_BossLadyKay"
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
		AIAggroRange = 1100,
		LoadPackages = { SWORN_PKG_WIRRAL },
		StunAnimations = {
			Default = "Enemy_Sworn_MajorHammerMob_HitStun",
			Heavy = "Enemy_Sworn_MajorHammerMob_Stun",
		},
		WeaponOptions = {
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
