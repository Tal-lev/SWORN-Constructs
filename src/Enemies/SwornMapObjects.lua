---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- SWORN Map Interactive Objects (Exit Doors, Destructibles, Traps)
-- Managed by sworn-to-hades2-map (builder/map_object_registry.json)
-- =============================================================================

local SWORN_MAP_OBSTACLE_DATA = {
	Sworn_Kingswood_ExitDoor = {
		InheritFrom = { "ExitDoor" },
		RewardPreviewOffsetZ = 140,
		RewardPreviewOffsetY = 0,
		RewardPreviewOffsetX = 0,
		ExitThroughCenter = true,
		UnlockedUseTextCannotReroll = "UseLeaveRoom_CannotReroll",
		UnlockedAnimation = "Sworn_Kingswood_ExitDoor_Unlocked",
		ExitDoorOpenAnimation = "Sworn_Kingswood_ExitDoor_Open",
	},
	Sworn_Kingswood_GawainExitDoor = {
		InheritFrom = { "ExitDoor" },
		RewardPreviewOffsetZ = 155,
		RewardPreviewOffsetY = 0,
		RewardPreviewOffsetX = 0,
		ExitThroughCenter = true,
		UnlockedUseTextCannotReroll = "UseLeaveRoom_CannotReroll",
		UnlockedAnimation = "Sworn_Kingswood_GawainExitDoor_Unlocked",
		ExitDoorOpenAnimation = "Sworn_Kingswood_GawainExitDoor_Open",
	},
	Sworn_Kingswood_HealthFountain = {
		InheritFrom = { "HealthFountain" },
		HealingSpentAnimation = "Sworn_Kingswood_HealthFountain_Empty",
	},
	Sworn_Kingswood_AltarOfExchange = {
		UseText = "UseTraitShop_Unlocked",
		AvailableUseText = "UseTraitShop_Unlocked",
		OnUsedFunctionName = "SwornUseAltarOfExchange",
		InteractDistance = 240,
		UsePromptOffsetX = 0,
		UsePromptOffsetY = -40,
	},
	SwornDestructible_Kingswood_Vase = {
		InheritFrom = { "BaseBreakable" },
		DeathSound = "/SFX/CeramicPotSmash",
		DeathFx = "BreakableDeathAnim",
		BreakableValueOptions = {
			{
				Chance = 0.01,
				MoneyDropOnDeath = { Chance = 1.0, MinParcels = 1, MaxParcels = 1, MinValue = 15, MaxValue = 15, IgnoreRoomMoneyStore = true },
				Animation = "SwornDestructible_Kingswood_Vase_Gold",
				DataOverrides = {
					OnKillGlobalVoiceLines = "BreakableHighValueDestroyedVoiceLines",
					DeathFx = "BreakableHighValueChronosPotShatter",
					DeathSound = "/SFX/GoldObjectSmash",
				},
				GameStateRequirements = {},
			},
			{
				Chance = 0.02,
				MoneyDropOnDeath = { Chance = 1.0, MinParcels = 1, MaxParcels = 1, MinValue = 10, MaxValue = 10, IgnoreRoomMoneyStore = true },
				Animation = "SwornDestructible_Kingswood_Vase_Gold",
				DataOverrides = {
					OnKillGlobalVoiceLines = "BreakableHighValueDestroyedVoiceLines",
					DeathFx = "BreakableHighValueChronosPotShatter",
					DeathSound = "/SFX/GoldObjectSmash",
				},
				GameStateRequirements = {},
			},
			{
				Chance = 0.02,
				MoneyDropOnDeath = { Chance = 1.0, MinParcels = 1, MaxParcels = 1, MinValue = 5, MaxValue = 5, IgnoreRoomMoneyStore = true },
				Animation = "SwornDestructible_Kingswood_Vase_Gold",
				DataOverrides = {
					OnKillGlobalVoiceLines = "BreakableHighValueDestroyedVoiceLines",
					DeathFx = "BreakableHighValueChronosPotShatter",
					DeathSound = "/SFX/GoldObjectSmash",
				},
				GameStateRequirements = {},
			},
		},
	},
}

if game.ObstacleData then
	game.OverwriteTableKeys(game.ObstacleData, SWORN_MAP_OBSTACLE_DATA)
	for obsName, _ in pairs(SWORN_MAP_OBSTACLE_DATA) do
		if game.ObstacleData[obsName] and game.ProcessDataInheritance then
			game.ProcessDataInheritance(game.ObstacleData[obsName], game.ObstacleData)
		end
	end
end

function game.SwornUseAltarOfExchange(usee, args)
	if not game.CurrentRun or not game.CurrentRun.CurrentRoom then
		return
	end
	if game.CheckRoomExitsReady and not game.CheckRoomExitsReady(game.CurrentRun.CurrentRoom) then
		return
	end
	if game.PlaySound then
		game.PlaySound({ Name = "/SFX/WellShopUnlocked", Id = usee and usee.ObjectId })
	end
	if game.CurrentRun.CurrentRoom.SellOptions == nil and game.GenerateSellTraitShop then
		game.GenerateSellTraitShop(game.CurrentRun.CurrentRoom)
	end
	if game.OpenSellTraitMenu then
		game.OpenSellTraitMenu()
	end
end

-- SWORN Functional Floor Traps (Pressure-Plate Spike Traps matching SWORN timing & damage)
local SWORN_MAP_TRAP_WEAPONS = {
	SwornTrap_Kingswood_SpikeTrap_Weapon = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "SwornTrap_Kingswood_SpikeTrap_Proj",
			TargetSelf = true,
			MoveWithinRange = false,
			PreAttackDuration = 0.35,
			FireDuration = 0.30,
			PostAttackDuration = 0.50,
			PreAttackEndShake = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/SpikeTrapFire" },
			},
		},
	},
	SwornTrap_Kingswood_ArrowTrap_Weapon = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "SwornTrap_Kingswood_ArrowTrap_Proj",
			TargetSelf = true,
			MoveWithinRange = false,
			SkipFireWeapon = true,
			FireThreadedFunctionName = "SwornArrowPadTriggerShooters",
			PreAttackDuration = 0.14,
			FireDuration = 0.45,
			PostAttackDuration = 0.40,
			PreAttackEndShake = true,
		},
	},
}

local SWORN_ARROW_SHOOTER_SPECS = {
	{ Name = "SwornProp_Kingswood_ArrowShooter_SE", Angle = 333.43, Dx = 0.8944, Dy = 0.4472 },
	{ Name = "SwornProp_Kingswood_ArrowShooter_NW", Angle = 153.43, Dx = -0.8944, Dy = -0.4472 },
	{ Name = "SwornProp_Kingswood_ArrowShooter_SW", Angle = 206.57, Dx = -0.8944, Dy = 0.4472 },
	{ Name = "SwornProp_Kingswood_ArrowShooter_NE", Angle = 26.57, Dx = 0.8944, Dy = -0.4472 },
}

function game.SwornArrowPadTriggerShooters(enemy, aiData, currentRun)
	if not enemy or not enemy.ObjectId or not game.IdExists({ Id = enemy.ObjectId }) then
		return
	end
	local padLoc = game.GetLocation({ Id = enemy.ObjectId })
	if not padLoc then
		return
	end
	local padId = enemy.ObjectId
	local padGroup = (padId >= 946000 and padId < 949000) and math.floor((padId - 946000) / 100) or nil
	local linked = {}
	for _, spec in ipairs(SWORN_ARROW_SHOOTER_SPECS) do
		local ids = game.GetIdsByType({ Name = spec.Name }) or {}
		for _, sid in ipairs(ids) do
			if game.IdExists({ Id = sid }) then
				if padGroup ~= nil and sid >= 946000 and sid < 949000 then
					if math.floor((sid - 946000) / 100) == padGroup then
						table.insert(linked, { Id = sid, Name = spec.Name, Angle = spec.Angle })
					end
				elseif padGroup == nil then
					local sloc = game.GetLocation({ Id = sid })
					if sloc then
						local vx = padLoc.X - sloc.X
						local vy = padLoc.Y - sloc.Y
						local dist = math.sqrt(vx * vx + vy * vy)
						if dist > 40 and dist <= 930 then
							local dot = (vx * spec.Dx + vy * spec.Dy) / dist
							if dot >= 0.78 then
								table.insert(linked, { Id = sid, Name = spec.Name, Angle = spec.Angle })
							end
						end
					end
				end
			end
		end
	end

	if #linked == 0 then
		-- Fallback if no wall shooter blocks exist near this pad
		game.PlaySound({ Name = "/SFX/ArtemisBoonArrow", Id = enemy.ObjectId })
		for _, ang in ipairs({ 26.57, 153.43, 206.57, 333.43 }) do
			game.CreateProjectileFromUnit({
				Name = "SwornTrap_Kingswood_ArrowTrap_Proj",
				Id = enemy.ObjectId,
				DestinationId = enemy.ObjectId,
				FireFromTarget = true,
				Angle = ang,
			})
		end
		return
	end

	-- 1. Telegraph: flash crimson eyes & skull mouth on all linked SWORN shooter blocks
	for _, s in ipairs(linked) do
		if game.IdExists({ Id = s.Id }) then
			game.SetAnimation({ DestinationId = s.Id, Name = s.Name .. "_PreFire" })
		end
	end
	game.PlaySound({ Name = "/SFX/SpikeTrapSetWithShake", Id = enemy.ObjectId })
	if game.wait then game.wait(0.32) end

	-- 2. Volley: fire parallel glowing crimson SWORN arrows across the trigger pad
	for i, s in ipairs(linked) do
		if game.IdExists({ Id = s.Id }) then
			if i == 1 then
				game.PlaySound({ Name = "/SFX/ArtemisBoonArrow", Id = s.Id })
			end
			game.CreateProjectileFromUnit({
				Name = "SwornTrap_Kingswood_ArrowTrap_Proj",
				Id = enemy.ObjectId,
				DestinationId = s.Id,
				FireFromTarget = true,
				Angle = s.Angle,
			})
		end
	end
	if game.wait then game.wait(0.35) end

	-- 3. Reset skull blocks back to mossy Idle state
	for _, s in ipairs(linked) do
		if game.IdExists({ Id = s.Id }) then
			game.SetAnimation({ DestinationId = s.Id, Name = s.Name .. "_Idle" })
		end
	end
end

if game.WeaponData then
	game.OverwriteTableKeys(game.WeaponData, SWORN_MAP_TRAP_WEAPONS)
end

local SWORN_MAP_TRAP_PROJECTILES = {
	SwornTrap_Kingswood_SpikeTrap_Proj = {
		InheritFrom = { "SpikeTrapWeapon" },
		HitScreenshake = { Distance = 3, Speed = 1000, Duration = 0.12, FalloffSpeed = 3000 },
	},
	SwornTrap_Kingswood_ArrowTrap_Proj = {
		InheritFrom = { "SpikeTrapWeapon" },
		HitScreenshake = { Distance = 2, Speed = 800, Duration = 0.10, FalloffSpeed = 2500 },
	},
}

if game.ProjectileData then
	game.OverwriteTableKeys(game.ProjectileData, SWORN_MAP_TRAP_PROJECTILES)
	for pName, _ in pairs(SWORN_MAP_TRAP_PROJECTILES) do
		if game.ProjectileData[pName] and game.ProcessDataInheritance then
			game.ProcessDataInheritance(game.ProjectileData[pName], game.ProjectileData)
		end
	end
end

local SWORN_MAP_TRAP_UNITS = {
	SwornTrap_Kingswood_SpikeTrap = {
		InheritFrom = { "BaseTrap" },
		DefaultAIData = {
			DeepInheritance = true,
			PreAttackDuration = 0.35,
			PostAttackCooldown = 2.4,
			AttackDistance = 165,
			AIResetDistance = 185,
			TargetGroups = { "GroundEnemies", "HeroTeam", "DestructibleGeo" },
			IdleAnimation = "SwornTrap_Kingswood_SpikeTrap_Idle",
			PreAttackAnimation = "SwornTrap_Kingswood_SpikeTrap_PreFire",
			PreAttackSound = "/SFX/SpikeTrapSetWithShake",
			PostAttackAnimation = "SwornTrap_Kingswood_SpikeTrap_Pressed",
			ReloadingLoopSound = "/SFX/TrapSettingLoop",
			ReloadedSound = "/SFX/TrapSet",
			DisabledAnimation = "SwornTrap_Kingswood_SpikeTrap_Idle",
		},
		Material = "MetalObstacle",
		WeaponOptions = { "SwornTrap_Kingswood_SpikeTrap_Weapon" },
		AIOptions = { "GuardAI" },
		ToggleTrap = true,
		IdleAnimation = "SwornTrap_Kingswood_SpikeTrap_Idle",
		DisableImmediately = true,
	},
	SwornTrap_Kingswood_ExplosiveBarrel = {
		InheritFrom = { "FireBarrel" },
		FuseAnimation = "SwornTrap_Kingswood_ExplosiveBarrel_Lit",
		IdleAnimation = "SwornTrap_Kingswood_ExplosiveBarrel_Idle",
		FuseWarningProjectileName = "FireBarrelExplosionShips",
		OnDeathFireWeapons = { "FireBarrelExplosionShips" },
	},
	SwornTrap_Kingswood_ArrowTrap = {
		InheritFrom = { "BaseTrap" },
		DefaultAIData = {
			DeepInheritance = true,
			PreAttackDuration = 0.45,
			PostAttackCooldown = 2.6,
			AttackDistance = 165,
			AIResetDistance = 185,
			TargetGroups = { "GroundEnemies", "HeroTeam", "DestructibleGeo" },
			IdleAnimation = "SwornTrap_Kingswood_ArrowTrap_Idle",
			PreAttackAnimation = "SwornTrap_Kingswood_ArrowTrap_PreFire",
			PreAttackSound = "/SFX/SpikeTrapSetWithShake",
			PostAttackAnimation = "SwornTrap_Kingswood_ArrowTrap_Pressed",
			ReloadingLoopSound = "/SFX/TrapSettingLoop",
			ReloadedSound = "/SFX/TrapSet",
			DisabledAnimation = "SwornTrap_Kingswood_ArrowTrap_Idle",
		},
		Material = "MetalObstacle",
		WeaponOptions = { "SwornTrap_Kingswood_ArrowTrap_Weapon" },
		AIOptions = { "GuardAI" },
		ToggleTrap = true,
		IdleAnimation = "SwornTrap_Kingswood_ArrowTrap_Idle",
		DisableImmediately = true,
	},
	Sworn_Kingswood_PracticeDummy = {
		InheritFrom = { "BaseVulnerableEnemy" },
		RequiredKill = false,
		TrainingTarget = true,
		FamiliarTarget = true,
		IgnoreAutoLock = false,
		MaxHealth = 999999,
		HideHealthBar = true,
		UseShrineUpgrades = false,
		BlockRaiseDead = true,
		BlockCharm = true,
		ImmuneToPolymorph = true,
		SkipDamagePresentation = false,
		SkipDamageText = false,
		MeterMultiplier = 0,
		IgnoreSprintPhasingStun = true,
		Groups = { "NPCs", "GroundEnemies", "TrainingEnemies" },
		Material = "Wood",
		OnDamagedFunctionName = "SwornPracticeDummyOnHit",
	},
}

function game.SwornActivatePracticeDummy(eventSource, args)
	local dummyId = args and args.Id or 900164
	if not game.IdExists({ Id = dummyId }) then
		return
	end
	if game.ActiveEnemies and game.ActiveEnemies[dummyId] then
		return
	end
	local enemyData = game.EnemyData and game.EnemyData.Sworn_Kingswood_PracticeDummy
	if not enemyData then
		return
	end
	local dummy = game.DeepCopyTable(enemyData)
	dummy.ObjectId = dummyId
	if game.SetupUnit then
		game.SetupUnit(dummy, game.CurrentRun, { IgnoreAI = true, SkipPresentation = true })
	end
end

function game.SwornPracticeDummyOnHit(victim, triggerArgs)
	if not victim or not victim.ObjectId then
		return
	end
	victim.Health = victim.MaxHealth or 999999
	if game.IdExists({ Id = victim.ObjectId }) then
		if game.Shake then
			game.Shake({ Id = victim.ObjectId, Distance = 4, Speed = 380, Duration = 0.14 })
		end
		if game.Flash then
			game.Flash({ Id = victim.ObjectId, Speed = 2.0, MinFraction = 0.0, MaxFraction = 0.65, Color = game.Color.White, Duration = 0.12 })
		end
	end
end

if game.EnemyData then
	game.OverwriteTableKeys(game.EnemyData, SWORN_MAP_TRAP_UNITS)
	for uName, _ in pairs(SWORN_MAP_TRAP_UNITS) do
		if game.EnemyData[uName] and game.ProcessDataInheritance then
			game.ProcessDataInheritance(game.EnemyData[uName], game.EnemyData)
		end
	end
end
