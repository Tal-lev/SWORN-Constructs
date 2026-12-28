---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- SWORN Dash Boons (Monk / WeaponSworn)
-- Replaces Sprint-only Olympian Rush boons (Zeus, Hera, Poseidon, Demeter,
-- Apollo, Hestia + PoseidonSplashSprintBoon) with Dash-triggered equivalents
-- following the MelinoeCallsForAid Chronos DashBoons architecture, without
-- modifying the Monk's 2-charge dash (WeaponBlink).
-- Aphrodite, Hephaestus, and Ares Sprint boons already trigger natively on
-- WeaponBlink and remain unchanged.
-- =============================================================================

-- Zeus: Thunder Dash (two lightning bolts on surrounding foes)
function game.SwornZeusDashZap(weaponData, functionArgs, triggerArgs)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId then
		return
	end
	local manaCost = 0
	if functionArgs.CostPerStrike and functionArgs.CostPerStrike > 0 then
		manaCost = game.GetManaCost(weaponData, true, { ManaCostOverride = functionArgs.CostPerStrike, TraitSource = true })
	end
	if game.CheckCooldown("SwornConstructs.SwornZeusDashZap", functionArgs.Cooldown, true) then
		if hero.Mana >= manaCost or game.LastMomentManaRestoreEligible(manaCost) then
			game.CreateZeusBolt({
				SourceId = functionArgs.TargetId or hero.ObjectId,
				Range = functionArgs.Range,
				SeekTarget = true,
				ProjectileName = functionArgs.ProjectileName,
				DamageMultiplier = functionArgs.DamageMultiplier,
				RunFunctionNameOnTarget = functionArgs.RunFunctionNameOnTarget,
				RunFunctionArgsOnTarget = functionArgs,
				InitialDelay = 0,
				Delay = 0.1,
				Count = 1,
			})
			game.wait(0.1)
			if not (game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId and game.IdExists({ Id = game.CurrentRun.Hero.ObjectId })) then
				return
			end
			game.CreateZeusBolt({
				SourceId = functionArgs.TargetId or game.CurrentRun.Hero.ObjectId,
				Range = functionArgs.Range,
				SeekTarget = true,
				ProjectileName = functionArgs.ProjectileName,
				DamageMultiplier = functionArgs.DamageMultiplier,
				RunFunctionNameOnTarget = functionArgs.RunFunctionNameOnTarget,
				RunFunctionArgsOnTarget = functionArgs,
				InitialDelay = 0,
				Delay = 0.1,
				Count = 1,
			})
		end
	end
end

-- Hera (Nexus Dash) & Demeter (Frigid Dash): directional dash projectile with DoubleOlympianProjectile support
function game.SwornHeraDashProjectileSpawn(weaponData, functionArgs, triggerArgs)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId then
		return
	end
	game.CreateProjectileFromUnit({
		Name = functionArgs.ProjectileName,
		Id = hero.ObjectId,
		DamageMultiplier = functionArgs.DamageMultiplier,
	})
	local doubleChance = (game.GetTotalHeroTraitValue("DoubleOlympianProjectileChance") or 0) * (game.GetTotalHeroTraitValue("LuckMultiplier", { IsMultiplier = true }) or 1)
	if doubleChance > 0 and game.RandomChance(doubleChance) then
		game.wait(game.GetTotalHeroTraitValue("DoubleOlympianProjectileInterval") or 0.15)
		if not (game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId and game.IdExists({ Id = game.CurrentRun.Hero.ObjectId })) then
			return
		end
		local angle = game.GetAngle({ Id = game.CurrentRun.Hero.ObjectId })
		game.CreateProjectileFromUnit({
			Name = functionArgs.ProjectileName,
			Id = game.CurrentRun.Hero.ObjectId,
			Angle = angle,
			DamageMultiplier = functionArgs.DamageMultiplier,
			FireFromTarget = true,
			ProjectileCap = 2,
		})
	end
end

-- Poseidon: Breaker Dash (wave blast right as the Monk's 0.21s dash lands)
function game.SwornPoseidonDash(weaponData, functionArgs, triggerArgs)
	game.wait(0.22)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId or not game.IdExists({ Id = hero.ObjectId }) then
		return
	end
	game.CreateProjectileFromUnit({
		Name = functionArgs.ProjectileName,
		Id = hero.ObjectId,
		DamageMultiplier = functionArgs.DamageMultiplier,
		FireFromTarget = true,
		ProjectileCap = 1,
	})
end

-- Apollo: Blinding Dash (blinding blast before and right after the Monk's 0.21s dash)
function game.SwornApolloDash(weaponData, functionArgs, triggerArgs)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId or not game.IdExists({ Id = hero.ObjectId }) then
		return
	end
	game.CreateProjectileFromUnit({
		Name = functionArgs.ProjectileName,
		Id = hero.ObjectId,
		DamageMultiplier = functionArgs.DamageMultiplier,
		FireFromTarget = true,
		ProjectileCap = 1,
	})
	game.wait(0.22)
	hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId or not game.IdExists({ Id = hero.ObjectId }) then
		return
	end
	game.CreateProjectileFromUnit({
		Name = functionArgs.ProjectileName,
		Id = hero.ObjectId,
		DamageMultiplier = functionArgs.DamageMultiplier,
		FireFromTarget = true,
		ProjectileCap = 1,
	})
end

-- Hestia: Heat Dash (5 cinder trail puddles spaced along the dash)
function game.SwornHestiaDashFlames(weaponData, functionArgs, triggerArgs)
	for i = 1, 5 do
		local hero = game.CurrentRun and game.CurrentRun.Hero
		if not hero or not hero.ObjectId or not game.IdExists({ Id = hero.ObjectId }) then
			return
		end
		game.SessionMapState.LastHestiaProjectileId = game.CreateProjectileFromUnit({
			Name = functionArgs.ProjectileName,
			DestinationId = hero.ObjectId,
			Id = hero.ObjectId,
			DamageMultiplier = functionArgs.DamageMultiplier,
			FizzleOldestProjectileCount = functionArgs.MaxSpawns,
		})
		if i < 5 then
			game.wait(0.05)
		end
	end
end

-- =============================================================================
-- Pool Exclusion for Vanilla Sprint-Only Boons when WeaponSworn is Equipped
-- =============================================================================
local function append_unique(list, value)
	if type(list) ~= "table" then
		return
	end
	for _, v in ipairs(list) do
		if v == value then
			return
		end
	end
	table.insert(list, value)
end

local function insert_at_unique(list, pos, value)
	if type(list) ~= "table" then
		return
	end
	for _, v in ipairs(list) do
		if v == value then
			return
		end
	end
	table.insert(list, math.min(pos, #list + 1), value)
end

local VANILLA_SPRINT_EXCLUDES = {
	"ZeusSprintBoon",
	"HeraSprintBoon",
	"PoseidonSprintBoon",
	"PoseidonSplashSprintBoon",
	"DemeterSprintBoon",
	"ApolloSprintBoon",
	"HestiaSprintBoon",
}

if game.TraitData then
	for _, traitName in ipairs(VANILLA_SPRINT_EXCLUDES) do
		local td = game.TraitData[traitName]
		if td then
			td.GameStateRequirements = td.GameStateRequirements or {}
			table.insert(td.GameStateRequirements, {
				Path = { "CurrentRun", "Hero", "Weapons" },
				HasNone = { "WeaponSworn" },
			})
		end
	end
end

-- =============================================================================
-- Register SWORN Dash-Triggered Rush Boons in TraitData
-- =============================================================================
local SWORN_DASH_REQ = {
	{
		Path = { "CurrentRun", "Hero", "Weapons" },
		HasAll = { "WeaponSworn" },
	},
}

local NEW_SWORN_DASH_BOONS = {
	-- Zeus: Thunder Dash
	SwornZeusSprintBoon = {
		Icon = "Boon_Zeus_28",
		InheritFrom = { "BaseTrait", "AirBoon" },
		Slot = "Rush",
		RarityLevels = {
			Common = { Multiplier = 1.00 },
			Rare = { Multiplier = 1.25 },
			Epic = { Multiplier = 1.50 },
			Heroic = { Multiplier = 1.75 },
		},
		OnWeaponFiredFunctions = {
			ValidWeapons = { "WeaponBlink", "WeaponSprint" },
			FunctionName = "SwornZeusDashZap",
			FunctionArgs = {
				ProjectileName = "ZeusSprintStrike",
				Cooldown = 0.35,
				RunFunctionNameOnTarget = "ZeusSprintSpend",
				Range = 655,
				DamageMultiplier = {
					BaseValue = 1,
					AbsoluteStackValues = {
						[1] = 0.25,
					},
				},
				ReportValues = {
					ReportedMultiplier = "DamageMultiplier",
					ReportedCost = "CostPerStrike",
					ReportedFuse = "Cooldown",
				},
			},
		},
		StatLines = {
			"BoltDamageStatDisplay3",
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_DASH_REQ),
		ExtractValues = {
			{
				Key = "ReportedMultiplier",
				ExtractAs = "Damage",
				Format = "MultiplyByBase",
				BaseType = "Projectile",
				BaseName = "ZeusSprintStrike",
				BaseProperty = "Damage",
			},
			{
				ExtractAs = "Fuse",
				Key = "ReportedFuse",
				SkipAutoExtract = true,
				DecimalPlaces = 2,
			},
		},
	},

	-- Hera: Nexus Dash
	SwornHeraSprintBoon = {
		Icon = "Boon_Hera_28",
		InheritFrom = { "BaseTrait", "FireBoon" },
		Slot = "Rush",
		RarityLevels = {
			Common = { Multiplier = 1.00 },
			Rare = { Multiplier = 1.25 },
			Epic = { Multiplier = 1.50 },
			Heroic = { Multiplier = 1.75 },
		},
		OnWeaponFiredFunctions = {
			ValidWeapons = { "WeaponBlink" },
			FunctionName = "SwornHeraDashProjectileSpawn",
			FunctionArgs = {
				ProjectileName = "ProjectileHeraOmega",
				DamageMultiplier = {
					BaseValue = 0.3333,
					DecimalPlaces = 4,
					AbsoluteStackValues = {
						[1] = 0.0833,
					},
				},
				ReportValues = {
					ReportedMultiplier = "DamageMultiplier",
				},
			},
		},
		StatLines = {
			"HeraRiftDamageStatDisplay1",
		},
		ExtractValues = {
			{
				Key = "ReportedMultiplier",
				ExtractAs = "Damage",
				Format = "MultiplyByBase",
				BaseType = "Projectile",
				BaseName = "ProjectileHeraOmega",
				BaseProperty = "Damage",
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_DASH_REQ),
	},

	-- Poseidon: Breaker Dash
	SwornPoseidonSprintBoon = {
		Icon = "Boon_Poseidon_28",
		InheritFrom = { "BaseTrait", "WaterBoon" },
		Slot = "Rush",
		RarityLevels = {
			Common = { Multiplier = 80 / 80 },
			Rare = { Multiplier = 100 / 80 },
			Epic = { Multiplier = 120 / 80 },
			Heroic = { Multiplier = 140 / 80 },
		},
		OnWeaponFiredFunctions = {
			ValidWeapons = { "WeaponBlink" },
			FunctionName = "SwornPoseidonDash",
			FunctionArgs = {
				ProjectileName = "SwornRushPoseidonBlast",
				DamageMultiplier = {
					BaseValue = 1,
					DecimalPlaces = 4,
					AbsoluteStackValues = {
						[1] = 0.25,
					},
				},
				ReportValues = {
					ReportedMultiplier = "DamageMultiplier",
				},
			},
		},
		StatLines = {
			"SplashDamageStatDisplay1",
		},
		ExtractValues = {
			{
				Key = "ReportedMultiplier",
				ExtractAs = "Damage",
				Format = "MultiplyByBase",
				BaseType = "Projectile",
				BaseName = "SwornRushPoseidonBlast",
				BaseProperty = "Damage",
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_DASH_REQ),
	},

	-- Demeter: Frigid Dash
	SwornDemeterSprintBoon = {
		Icon = "Boon_Demeter_28",
		InheritFrom = { "BaseTrait", "WaterBoon" },
		Slot = "Rush",
		RarityLevels = {
			Common = { Multiplier = 80 / 80 },
			Rare = { Multiplier = 100 / 80 },
			Epic = { Multiplier = 120 / 80 },
			Heroic = { Multiplier = 140 / 80 },
		},
		OnWeaponFiredFunctions = {
			ValidWeapons = { "WeaponBlink" },
			FunctionName = "SwornHeraDashProjectileSpawn",
			FunctionArgs = {
				ProjectileName = "SwornDemeterRushProjectile",
				DamageMultiplier = {
					BaseValue = 0.25,
					DecimalPlaces = 4,
					AbsoluteStackValues = {
						[1] = 0.0625,
					},
				},
				ReportValues = {
					ReportedMultiplier = "DamageMultiplier",
				},
			},
		},
		StatLines = {
			"StormDamageStatDisplay",
		},
		ExtractValues = {
			{
				Key = "ReportedMultiplier",
				ExtractAs = "Damage",
				Format = "MultiplyByBase",
				BaseType = "Projectile",
				BaseName = "SwornDemeterRushProjectile",
				BaseProperty = "Damage",
			},
			{
				ExtractAs = "Fuse",
				SkipAutoExtract = true,
				External = true,
				BaseType = "ProjectileBase",
				BaseName = "SwornDemeterRushProjectile",
				BaseProperty = "Fuse",
				DecimalPlaces = 2,
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_DASH_REQ),
	},

	-- Apollo: Blinding Dash
	SwornApolloSprintBoon = {
		Icon = "Boon_Apollo_28",
		InheritFrom = { "BaseTrait", "FireBoon" },
		Slot = "Rush",
		RarityLevels = {
			Common = { Multiplier = 80 / 80 },
			Rare = { Multiplier = 100 / 80 },
			Epic = { Multiplier = 120 / 80 },
			Heroic = { Multiplier = 140 / 80 },
		},
		OnWeaponFiredFunctions = {
			ValidWeapons = { "WeaponBlink" },
			FunctionName = "SwornApolloDash",
			FunctionArgs = {
				ProjectileName = "SwornRushApolloBlast",
				DamageMultiplier = 1,
			},
		},
		OnEnemyDamagedAction = {
			ValidProjectiles = { "SwornRushApolloBlast" },
			EffectName = "BlindEffect",
			Chance = {
				BaseValue = 0.20,
				AbsoluteStackValues = {
					[1] = 0.05,
					[2] = 0.03,
					[3] = 0.02,
					[4] = 0.01,
				},
			},
			ReportValues = { ReportedChance = "Chance" },
		},
		StatLines = {
			"BlindChanceStatDisplay1",
		},
		ExtractValues = {
			{
				Key = "ReportedChance",
				ExtractAs = "Chance",
				Format = "LuckModifiedPercent",
			},
			{
				ExtractAs = "BlindDuration",
				SkipAutoExtract = true,
				External = true,
				BaseType = "EffectData",
				BaseName = "BlindEffect",
				BaseProperty = "Duration",
			},
			{
				ExtractAs = "BlindChance",
				SkipAutoExtract = true,
				External = true,
				BaseType = "EffectData",
				BaseName = "BlindEffect",
				BaseProperty = "MissChance",
				Format = "Percent",
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_DASH_REQ),
	},

	-- Hestia: Heat Dash
	SwornHestiaSprintBoon = {
		Icon = "Boon_Hestia_28",
		InheritFrom = { "BaseTrait", "FireBoon" },
		Slot = "Rush",
		RarityLevels = {
			Common = { Multiplier = 1.00 },
			Rare = { Multiplier = 1.5 },
			Epic = { Multiplier = 2.0 },
			Heroic = { Multiplier = 2.5 },
		},
		DamageClamps = {
			ValidProjectiles = {
				"ZombieHRFire",
				"GreekFire",
				"OilPuddleFire",
				"OilPuddleFire02",
				"OilPuddleFire03",
				"OilPuddleFire04",
				"InfestedCerberusExplosiveFireball",
				"CerberusMagmaPuddle",
				"PrometheusFireCircle",
				"PrometheusFireCircleSmall",
				"PrometheusFireCircleLarge",
				"LavaTileWeapon",
				"LavaTileTriangle01Weapon",
				"LavaTileTriangle02Weapon",
			},
			Value = 1,
			ReportValues = { ReportedDamage = "Value" },
		},
		StatLines = {
			"SprintDamageStatDisplay1",
		},
		OnWeaponFiredFunctions = {
			ValidWeapons = { "WeaponBlink" },
			FunctionName = "SwornHestiaDashFlames",
			FunctionArgs = {
				ProjectileName = "HestiaSprintPuddle",
				MaxSpawns = 5,
				DamageMultiplier = {
					BaseValue = 1,
					AbsoluteStackValues = {
						[1] = 0.5,
						[2] = 0.3,
						[3] = 0.2,
					},
				},
				ReportValues = { ReportedMultiplier = "DamageMultiplier" },
			},
		},
		ExtractValues = {
			{
				Key = "ReportedDamage",
				ExtractAs = "DamageTaken",
				SkipAutoExtract = true,
			},
			{
				ExtractAs = "Fuse",
				SkipAutoExtract = true,
				External = true,
				BaseType = "ProjectileBase",
				BaseName = "HestiaSprintPuddle",
				BaseProperty = "Fuse",
				DecimalPlaces = 2,
			},
			{
				Key = "ReportedMultiplier",
				ExtractAs = "ReportedDamage",
				Format = "MultiplyByBase",
				BaseType = "Projectile",
				BaseName = "HestiaSprintPuddle",
				BaseProperty = "Damage",
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_DASH_REQ),
	},
}

if game.TraitData then
	game.OverwriteTableKeys(game.TraitData, NEW_SWORN_DASH_BOONS)
	for traitName, _ in pairs(NEW_SWORN_DASH_BOONS) do
		local td = game.TraitData[traitName]
		if td then
			td.Name = traitName
			if game.ProcessDataInheritance then
				game.ProcessDataInheritance(td, game.TraitData)
			end
			if td.OnWeaponFiredFunctions and td.OnWeaponFiredFunctions.ValidWeapons and game.ToLookup then
				if not td.OnWeaponFiredFunctions.ExcludeLinked and game.AddLinkedWeapons then
					td.OnWeaponFiredFunctions.ValidWeapons = game.AddLinkedWeapons(td.OnWeaponFiredFunctions.ValidWeapons)
				end
				td.OnWeaponFiredFunctions.ValidWeaponsLookup = game.ToLookup(td.OnWeaponFiredFunctions.ValidWeapons)
			end
			if td.OnEnemyDamagedAction then
				if td.OnEnemyDamagedAction.ValidProjectiles and game.ToLookup then
					td.OnEnemyDamagedAction.ValidProjectilesLookup = game.ToLookup(td.OnEnemyDamagedAction.ValidProjectiles)
				end
				if td.OnEnemyDamagedAction.ValidWeapons and game.ToLookup then
					if not td.OnEnemyDamagedAction.ExcludeLinked and game.AddLinkedWeapons then
						td.OnEnemyDamagedAction.ValidWeapons = game.AddLinkedWeapons(td.OnEnemyDamagedAction.ValidWeapons)
					end
					td.OnEnemyDamagedAction.ValidWeaponsLookup = game.ToLookup(td.OnEnemyDamagedAction.ValidWeapons)
				end
			end
		end
	end
end

-- =============================================================================
-- Register in Olympian Loot Tables (WeaponUpgrades + PriorityUpgrades)
-- =============================================================================
local LOOT_WIRING = {
	{ loot = "ZeusUpgrade", trait = "SwornZeusSprintBoon" },
	{ loot = "HeraUpgrade", trait = "SwornHeraSprintBoon" },
	{ loot = "PoseidonUpgrade", trait = "SwornPoseidonSprintBoon" },
	{ loot = "DemeterUpgrade", trait = "SwornDemeterSprintBoon" },
	{ loot = "ApolloUpgrade", trait = "SwornApolloSprintBoon" },
	{ loot = "HestiaUpgrade", trait = "SwornHestiaSprintBoon" },
}

if game.LootData then
	for _, item in ipairs(LOOT_WIRING) do
		local lootDef = game.LootData[item.loot]
		if lootDef then
			append_unique(lootDef.WeaponUpgrades, item.trait)
			insert_at_unique(lootDef.PriorityUpgrades, 4, item.trait)
		end
	end
end

-- =============================================================================
-- Codex TraitRequirements + LinkedTraitData + Duo Prerequisites
-- =============================================================================
local MONK_ASPECTS = { "StaffMonkAspect", "StaffMonkTomeAspect", "StaffMonkChimesAspect", "StaffMonkMaceAspect" }

if game.TraitRequirements then
	game.OverwriteTableKeys(game.TraitRequirements, {
		SwornZeusSprintBoon = { OneOf = game.ShallowCopyTable(MONK_ASPECTS) },
		SwornHeraSprintBoon = { OneOf = game.ShallowCopyTable(MONK_ASPECTS) },
		SwornPoseidonSprintBoon = { OneOf = game.ShallowCopyTable(MONK_ASPECTS) },
		SwornDemeterSprintBoon = { OneOf = game.ShallowCopyTable(MONK_ASPECTS) },
		SwornApolloSprintBoon = { OneOf = game.ShallowCopyTable(MONK_ASPECTS) },
		SwornHestiaSprintBoon = { OneOf = game.ShallowCopyTable(MONK_ASPECTS) },
	})
end

if game.LinkedTraitData then
	append_unique(game.LinkedTraitData.ZeusCoreTraits, "SwornZeusSprintBoon")
	append_unique(game.LinkedTraitData.ZeusBoltTraits, "SwornZeusSprintBoon")
	append_unique(game.LinkedTraitData.HeraCoreTraits, "SwornHeraSprintBoon")
	append_unique(game.LinkedTraitData.HeraLinkTraits, "SwornHeraSprintBoon")
	append_unique(game.LinkedTraitData.PoseidonCoreTraits, "SwornPoseidonSprintBoon")
	append_unique(game.LinkedTraitData.PoseidonKnockbackTraits, "SwornPoseidonSprintBoon")
	append_unique(game.LinkedTraitData.DemeterCoreTraits, "SwornDemeterSprintBoon")
	append_unique(game.LinkedTraitData.ApolloCoreTraits, "SwornApolloSprintBoon")
	append_unique(game.LinkedTraitData.ApolloBlindTraits, "SwornApolloSprintBoon")
	append_unique(game.LinkedTraitData.HestiaCoreTraits, "SwornHestiaSprintBoon")
end

-- Mirror every vanilla <God>SprintBoon Duo/Legendary requirement set (excluding PoseidonSplashSprintBoon)
local SPRINT_TO_SWORN = {
	ZeusSprintBoon = "SwornZeusSprintBoon",
	HeraSprintBoon = "SwornHeraSprintBoon",
	PoseidonSprintBoon = "SwornPoseidonSprintBoon",
	DemeterSprintBoon = "SwornDemeterSprintBoon",
	ApolloSprintBoon = "SwornApolloSprintBoon",
	HestiaSprintBoon = "SwornHestiaSprintBoon",
}

if game.TraitRequirements then
	for reqName, reqData in pairs(game.TraitRequirements) do
		if reqName ~= "PoseidonSplashSprintBoon" and type(reqData) == "table" then
			if type(reqData.OneFromEachSet) == "table" then
				for _, setTbl in ipairs(reqData.OneFromEachSet) do
					if type(setTbl) == "table" then
						for vanillaName, swornName in pairs(SPRINT_TO_SWORN) do
							for _, entry in ipairs(setTbl) do
								if entry == vanillaName then
									append_unique(setTbl, swornName)
									break
								end
							end
						end
					end
				end
			end
			if type(reqData.OneOf) == "table" then
				for vanillaName, swornName in pairs(SPRINT_TO_SWORN) do
					for _, entry in ipairs(reqData.OneOf) do
						if entry == vanillaName then
							append_unique(reqData.OneOf, swornName)
							break
						end
					end
				end
			end
		end
	end
end
