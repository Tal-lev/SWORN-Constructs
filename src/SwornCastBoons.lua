---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- SWORN Spell Cast Boons (Monk / WeaponSworn)
-- 1. Disables vanilla binding-circle Cast boons & Cast-synergy boons when
--    WeaponSworn is equipped (following MelinoeCallsForAid Nemesis CastBoons).
-- 2. Registers 9 Olympian Slot="Ranged" Cast Boons tailored for SWORN Spells
--    (WeaponSwornSpellAim / WeaponSwornSpellInstant) that mirror each god's
--    Attack/Special boon mechanics and color all 4 Monk Spells' VFX to each
--    god's palette, with numeric damage additions scaled to:
--      Cast = Special + (Special - Attack)
-- =============================================================================

local SWORN_SPELL_WEAPONS = {
	"WeaponSwornSpellAim",
	"WeaponSwornSpellInstant",
}

local SWORN_SPELL_PROJECTILES = {
	"SwornStormCallStrike",
	"SwornCrystalTurretShard",
	"SwornCrystalTurretShardPiercing",
	"SwornBlackHolePullHit",
	"SwornBlackHoleExplosion",
	"SwornArcaneShieldShatter",
	"SwornArcaneShieldMidnightPulse",
}

local SWORN_CAST_GODS = {
	"Aphrodite",
	"Apollo",
	"Ares",
	"Demeter",
	"Hephaestus",
	"Hera",
	"Hestia",
	"Poseidon",
	"Zeus",
}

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

local function has_weapon_sworn_exclusion(reqs)
	if type(reqs) ~= "table" then
		return false
	end
	for _, req in ipairs(reqs) do
		if type(req) == "table" and type(req.Path) == "table"
			and req.Path[1] == "CurrentRun" and req.Path[2] == "Hero" and req.Path[3] == "Weapons"
			and type(req.HasNone) == "table"
		then
			for _, w in ipairs(req.HasNone) do
				if w == "WeaponSworn" then
					return true
				end
			end
		end
	end
	return false
end

local function build_spell_vfx_property_changes(god)
	return {
		{
			WeaponNames = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ProjectileName = "SwornStormCallStrike",
			ProjectileProperty = "DetonateFx",
			ChangeValue = "SwornStormCallStrikeFx_" .. god,
			ChangeType = "Absolute",
			ExcludeLinked = true,
		},
		{
			WeaponNames = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ProjectileName = "SwornCrystalTurretShard",
			ProjectileProperty = "Graphic",
			ChangeValue = "SwornCrystalTurretShardFx_" .. god,
			ChangeType = "Absolute",
			ExcludeLinked = true,
		},
		{
			WeaponNames = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ProjectileName = "SwornCrystalTurretShard",
			ProjectileProperty = "ImpactFx",
			ChangeValue = "SwornCrystalTurretImpactFx_" .. god,
			ChangeType = "Absolute",
			ExcludeLinked = true,
		},
		{
			WeaponNames = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ProjectileName = "SwornCrystalTurretShard",
			ProjectileProperty = "DetonateFx",
			ChangeValue = "SwornCrystalTurretImpactFx_" .. god,
			ChangeType = "Absolute",
			ExcludeLinked = true,
		},
		{
			WeaponNames = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ProjectileName = "SwornCrystalTurretShardPiercing",
			ProjectileProperty = "Graphic",
			ChangeValue = "SwornCrystalTurretShardFx_" .. god,
			ChangeType = "Absolute",
			ExcludeLinked = true,
		},
		{
			WeaponNames = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ProjectileName = "SwornCrystalTurretShardPiercing",
			ProjectileProperty = "ImpactFx",
			ChangeValue = "SwornCrystalTurretImpactFx_" .. god,
			ChangeType = "Absolute",
			ExcludeLinked = true,
		},
		{
			WeaponNames = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ProjectileName = "SwornCrystalTurretShardPiercing",
			ProjectileProperty = "DetonateFx",
			ChangeValue = "SwornCrystalTurretImpactFx_" .. god,
			ChangeType = "Absolute",
			ExcludeLinked = true,
		},
		{
			WeaponNames = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ProjectileName = "SwornBlackHoleExplosion",
			ProjectileProperty = "DetonateFx",
			ChangeValue = "SwornBlackHoleExplodeFx_" .. god,
			ChangeType = "Absolute",
			ExcludeLinked = true,
		},
		{
			WeaponNames = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ProjectileName = "SwornArcaneShieldShatter",
			ProjectileProperty = "DetonateFx",
			ChangeValue = "SwornArcaneShieldShatterFx_" .. god,
			ChangeType = "Absolute",
			ExcludeLinked = true,
		},
		{
			WeaponNames = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ProjectileName = "SwornArcaneShieldMidnightPulse",
			ProjectileProperty = "DetonateFx",
			ChangeValue = "SwornArcaneShieldMidnightPulseFx_" .. god,
			ChangeType = "Absolute",
			ExcludeLinked = true,
		},
	}
end

-- =============================================================================
-- 1. Disable Vanilla Cast & Binding-Circle Synergy Boons for WeaponSworn
--    (Matches MelinoeCallsForAid Nemesis CastBoons exclusion list)
-- =============================================================================
local VANILLA_CAST_EXCLUDES = {
	-- Zeus
	"ZeusCastBoon",
	"CastAnywhereBoon",
	-- Hera
	"HeraCastBoon",
	"SpawnCastDamageBoon",
	-- Poseidon
	"PoseidonCastBoon",
	"PoseidonExCastBoon",
	-- Demeter
	"DemeterCastBoon",
	"CastAttachBoon",
	-- Apollo
	"ApolloCastBoon",
	"ApolloExCastBoon",
	"ApolloCastAreaBoon",
	"ApolloSecondStageCastBoon",
	-- Aphrodite
	"AphroditeCastBoon",
	-- Hephaestus
	"HephaestusCastBoon",
	-- Hestia
	"HestiaCastBoon",
	"CastProjectileBoon",
	-- Ares
	"AresCastBoon",
	"SelfCastBoon",
	-- Artemis
	"OmegaCastVolleyBoon",
	"InsideCastCritBoon",
	-- Hermes
	"HermesCastDiscountBoon",
	-- Dionysus
	"CastLobBoon",
	-- Hades
	"HadesCastProjectileBoon",
}

local VANILLA_CAST_EXCLUDE_SET = {}
for _, tn in ipairs(VANILLA_CAST_EXCLUDES) do
	VANILLA_CAST_EXCLUDE_SET[tn] = true
end

if game.TraitData then
	for _, traitName in ipairs(VANILLA_CAST_EXCLUDES) do
		local td = game.TraitData[traitName]
		if td then
			td.GameStateRequirements = td.GameStateRequirements or {}
			if not has_weapon_sworn_exclusion(td.GameStateRequirements) then
				table.insert(td.GameStateRequirements, {
					Path = { "CurrentRun", "Hero", "Weapons" },
					HasNone = { "WeaponSworn" },
				})
			end
		end
	end
end

-- Ensure Hades's random boon grant never hands out Howling Soul (HadesCastProjectileBoon) to Monk
if modutil and modutil.mod and modutil.mod.Path and game.GiveRandomHadesBoonAndBoostBoons then
	modutil.mod.Path.Wrap("GiveRandomHadesBoonAndBoostBoons", function(base, args, traitData)
		local hero = game.CurrentRun and game.CurrentRun.Hero
		if not (hero and hero.Weapons and hero.Weapons.WeaponSworn) then
			return base(args, traitData)
		end
		if game.RandomSynchronize then
			game.RandomSynchronize()
		end
		if not hero.IsDead and (not game.IsFateValid or game.IsFateValid()) then
			if not game.CurrentRun.DeathDefianceDamageBoonEligible
				and game.GameState and game.GameState.MetaUpgradeState
				and game.GameState.MetaUpgradeState.LastStand
				and game.GameState.MetaUpgradeState.LastStand.Equipped
			then
				game.CurrentRun.DeathDefianceDamageBoonEligible = true
			end
			local hadesTraits = game.UnitSetData
				and game.UnitSetData.NPC_Hades
				and game.UnitSetData.NPC_Hades.NPC_Hades_Field_01
				and game.UnitSetData.NPC_Hades.NPC_Hades_Field_01.Traits
			if not hadesTraits then
				return base(args, traitData)
			end
			local eligibleTraits = {}
			for _, traitName in pairs(hadesTraits) do
				if traitName ~= "HadesCastProjectileBoon"
					and game.TraitData[traitName]
					and game.IsTraitEligible(game.TraitData[traitName])
					and not game.HeroHasTrait(traitName)
				then
					table.insert(eligibleTraits, traitName)
				end
			end
			local chosenName = game.GetRandomArrayValue(eligibleTraits)
			if chosenName then
				local newTrait = game.GetProcessedTraitData({ Unit = hero, TraitName = chosenName })
				newTrait.GrantedTrait = true
				game.AddTraitToHero({ TraitData = newTrait, SkipUIUpdate = true })
				game.UpdateHeroTraitDictionary()
				if newTrait and game.HadesKeepsakeAcquiredPresentation then
					game.thread(game.HadesKeepsakeAcquiredPresentation, newTrait.Name)
				end
			end
		end
	end)
end

-- =============================================================================
-- 2. Register All 9 Olympian SWORN Spell Cast Boons (Slot = "Ranged")
--    Formula: Cast = Special + (Special - Attack)
-- =============================================================================
local SWORN_CAST_REQ = {
	{
		Path = { "CurrentRun", "Hero", "Weapons" },
		HasAll = { "WeaponSworn" },
	},
}

local apolloPropChanges = build_spell_vfx_property_changes("Apollo")
table.insert(apolloPropChanges, {
	WeaponNames = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
	WeaponProperty = "ProjectileScaleMultiplier",
	ChangeValue = 1.4,
	ChangeType = "Multiply",
	ExcludeLinked = true,
})
table.insert(apolloPropChanges, {
	WeaponNames = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
	WeaponProperty = "BlastRadiusMultiplier",
	ChangeValue = 1.4,
	ChangeType = "Multiply",
	ExcludeLinked = true,
	ReportValues = { ReportedAoEIncrease = "ChangeValue" },
})

local aresMissingBase = (game.EffectData and game.EffectData.AresStatus and game.EffectData.AresStatus.BonusBaseDamageOnInflict) or 50

local NEW_SWORN_CAST_BOONS = {
	-- 1. Aphrodite: Attack +80/100/120/140%, Special +100/150/200/250% => Cast +120/200/280/360%
	SwornAphroditeCastBoon = {
		Icon = "Boon_Aphrodite_29",
		InheritFrom = { "BaseTrait", "WaterBoon" },
		Slot = "Ranged",
		RarityLevels = {
			Common = { Multiplier = 1.00 },
			Rare = { Multiplier = 200 / 120 },
			Epic = { Multiplier = 280 / 120 },
			Heroic = { Multiplier = 360 / 120 },
		},
		AddOutgoingDamageModifiers = {
			ValidWeapons = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ProximityThreshold = 430,
			ProximityThresholdExclusionBoon = "AllCloseBoon",
			ProximityMultiplier = {
				BaseValue = 2.20,
				SourceIsMultiplier = true,
				AbsoluteStackValues = {
					[1] = 1.75,
					[2] = 1.45,
					[3] = 1.30,
					[4] = 1.15,
				},
			},
			ReportValues = {
				ReportedWeaponMultiplier = "ProximityMultiplier",
			},
		},
		PropertyChanges = build_spell_vfx_property_changes("Aphrodite"),
		StatLines = {
			"NearbyDamageStatDisplay1",
		},
		ExtractValues = {
			{
				Key = "ReportedWeaponMultiplier",
				ExtractAs = "TooltipDamageBonus",
				Format = "PercentDelta",
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_CAST_REQ),
	},

	-- 2. Apollo: Attack +40/60/80/100%, Special +60/80/100/120% => Cast +80/100/120/140% (+40% Area)
	SwornApolloCastBoon = {
		Icon = "Boon_Apollo_29",
		InheritFrom = { "BaseTrait", "AirBoon" },
		Slot = "Ranged",
		RarityLevels = {
			Common = { Multiplier = 1.00 },
			Rare = { Multiplier = 100 / 80 },
			Epic = { Multiplier = 120 / 80 },
			Heroic = { Multiplier = 140 / 80 },
		},
		AddOutgoingDamageModifiers = {
			ValidWeapons = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ValidWeaponMultiplier = {
				BaseValue = 1.80,
				SourceIsMultiplier = true,
				AbsoluteStackValues = {
					[1] = 1.25,
					[2] = 1.20,
					[3] = 1.15,
					[4] = 1.10,
				},
			},
			ReportValues = {
				ReportedWeaponMultiplier = "ValidWeaponMultiplier",
			},
		},
		PropertyChanges = apolloPropChanges,
		StatLines = {
			"CastDamageStatDisplay1",
		},
		ExtractValues = {
			{
				Key = "ReportedWeaponMultiplier",
				ExtractAs = "TooltipDamageBonus",
				Format = "PercentDelta",
			},
			{
				Key = "ReportedAoEIncrease",
				ExtractAs = "AOEBonus",
				Format = "PercentDelta",
				SkipAutoExtract = true,
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_CAST_REQ),
	},

	-- 3. Ares: Attack +20/30/40/50%, Special +30/40/50/60% => Cast +40/50/60/70% + Wounds
	SwornAresCastBoon = {
		Icon = "Boon_Ares_29",
		InheritFrom = { "BaseTrait", "EarthBoon" },
		Slot = "Ranged",
		RarityLevels = {
			Common = { Multiplier = 1.00 },
			Rare = { Multiplier = 50 / 40 },
			Epic = { Multiplier = 60 / 40 },
			Heroic = { Multiplier = 70 / 40 },
		},
		AddOutgoingDamageModifiers = {
			ValidWeapons = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			MissingEffectDamage = aresMissingBase,
			MissingEffectName = "AresStatus",
			MissingDamagePresentation = {
				TextStartColor = game.Color and game.Color.AresDamageLight,
				TextColor = game.Color and game.Color.AresDamage,
				FunctionName = "AresRendApplyPresentation",
				SimSlowDistanceThreshold = 180,
				HitSimSlowCooldown = 0.8,
				HitSimSlowParameters = {
					{ ScreenPreWait = 0.02, Fraction = 0.13, LerpTime = 0 },
					{ ScreenPreWait = 0.10, Fraction = 1.0, LerpTime = 0.05 },
				},
			},
			ValidWeaponMultiplier = {
				BaseValue = 1.40,
				SourceIsMultiplier = true,
				AbsoluteStackValues = {
					[1] = 1.10,
					[2] = 1.05,
				},
			},
			ReportValues = {
				ReportedWeaponMultiplier = "ValidWeaponMultiplier",
			},
		},
		OnEnemyDamagedAction = {
			ValidWeapons = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			EffectName = "AresStatus",
		},
		PropertyChanges = build_spell_vfx_property_changes("Ares"),
		Using = "AresMissingDamageFx",
		StatLines = {
			"CastDamageStatDisplay1",
		},
		ExtractValues = {
			{
				Key = "ReportedWeaponMultiplier",
				ExtractAs = "TooltipDamageBonus",
				Format = "PercentDelta",
			},
			{
				ExtractAs = "AresCurseDuration",
				SkipAutoExtract = true,
				External = true,
				BaseType = "EffectData",
				BaseName = "AresStatus",
				BaseProperty = "Duration",
			},
			{
				ExtractAs = "AresCursePowerBonus",
				SkipAutoExtract = true,
				External = true,
				BaseType = "EffectLuaData",
				BaseName = "AresStatus",
				BaseProperty = "BonusBaseDamageOnInflict",
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_CAST_REQ),
	},

	-- 4. Demeter: Attack +30/45/60/75%, Special +40/60/80/100% => Cast +50/75/100/125% + Freeze
	SwornDemeterCastBoon = {
		Icon = "Boon_Demeter_29",
		InheritFrom = { "BaseTrait", "WaterBoon" },
		Slot = "Ranged",
		RarityLevels = {
			Common = { Multiplier = 1.0 },
			Rare = { Multiplier = 1.5 },
			Epic = { Multiplier = 2.0 },
			Heroic = { Multiplier = 2.5 },
		},
		OnEnemyDamagedAction = {
			ValidWeapons = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			FunctionName = "ApplyRoot",
			Args = {
				EffectName = "ChillEffect",
			},
		},
		AddOutgoingDamageModifiers = {
			ValidWeapons = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ValidWeaponMultiplier = {
				BaseValue = 1.50,
				SourceIsMultiplier = true,
				AbsoluteStackValues = {
					[1] = 1.25,
					[2] = 1.10,
					[3] = 1.05,
				},
			},
			ReportValues = {
				ReportedWeaponMultiplier = "ValidWeaponMultiplier",
			},
		},
		PropertyChanges = build_spell_vfx_property_changes("Demeter"),
		StatLines = {
			"CastDamageStatDisplay1",
		},
		ExtractValues = {
			{
				Key = "ReportedWeaponMultiplier",
				ExtractAs = "TooltipDamageBonus",
				Format = "PercentDelta",
			},
			{
				ExtractAs = "ChillDuration",
				SkipAutoExtract = true,
				External = true,
				BaseType = "EffectData",
				BaseName = "ChillEffect",
				BaseProperty = "Duration",
			},
			{
				ExtractAs = "ChillActiveDuration",
				SkipAutoExtract = true,
				External = true,
				BaseType = "EffectData",
				BaseName = "ChillEffect",
				BaseProperty = "ActiveDuration",
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_CAST_REQ),
	},

	-- 5. Hephaestus: Attack 400 (12/10/8/6s), Special 500 (14/12/10/8s) => Cast 600 (16/14/12/10s)
	SwornHephaestusCastBoon = {
		Icon = "Boon_Hephaestus_29",
		InheritFrom = { "BaseTrait", "FireBoon" },
		PriorityDisplay = true,
		Slot = "Ranged",
		RarityLevels = {
			Common = { Multiplier = 1.00 },
			Rare = { Multiplier = 14 / 16 },
			Epic = { Multiplier = 12 / 16 },
			Heroic = { Multiplier = 10 / 16 },
		},
		SetupFunction = {
			Name = "MassiveAttackSetup",
			Args = {
				TraitName = "SwornHephaestusCastBoon",
			},
		},
		OnEnemyDamagedAction = {
			ValidWeapons = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			FunctionName = "CheckMassiveAttack",
			Args = {
				ExcludeLinked = true,
				MultihitWeaponWhitelist = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
				MultihitProjectileWhitelist = game.ShallowCopyTable(SWORN_SPELL_PROJECTILES),
				Name = "MassiveCast",
				TraitName = "SwornHephaestusCastBoon",
				ProjectileName = "MassiveSlamBlast",
				Cooldown = {
					BaseValue = 16,
					MinimumSourceValue = 2,
					AbsoluteStackValues = {
						[1] = -2,
						[2] = -1,
					},
				},
				BlastDelay = 0.08,
				DamageMultiplier = 3.0,
				ReportValues = {
					ReportedMultiplier = "DamageMultiplier",
					ReportedCooldown = "Cooldown",
				},
			},
		},
		BlastReadyVfx = "SwornHephaestusCastReadyFx",
		BlastReadyDarkVfx = "SwornHephaestusCastReadyFx_Dark",
		PropertyChanges = build_spell_vfx_property_changes("Hephaestus"),
		StatLines = {
			"CooldownAltStatDisplay1",
		},
		ExtractValues = {
			{
				Key = "ReportedCooldown",
				ExtractAs = "Cooldown",
				Format = "SpeedModifiedDuration",
				DecimalPlaces = 1,
			},
			{
				Key = "ReportedCooldown",
				ExtractAs = "UnmodifiedCooldown",
				DecimalPlaces = 1,
			},
			{
				Key = "ReportedMultiplier",
				ExtractAs = "Damage",
				Format = "MultiplyByBase",
				BaseType = "Projectile",
				BaseName = "MassiveSlamBlast",
				BaseProperty = "Damage",
				DecimalPlaces = 1,
				SkipAutoExtract = true,
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_CAST_REQ),
	},

	-- 6. Hera: Attack +50/60/70/80%, Special +60/70/80/90% => Cast +70/80/90/100% + Hitch
	SwornHeraCastBoon = {
		Icon = "Boon_Hera_29",
		InheritFrom = { "BaseTrait", "EarthBoon" },
		Slot = "Ranged",
		RarityLevels = {
			Common = { Multiplier = 1.0 },
			Rare = { Multiplier = 80 / 70 },
			Epic = { Multiplier = 90 / 70 },
			Heroic = { Multiplier = 100 / 70 },
		},
		AddOutgoingDamageModifiers = {
			ValidWeapons = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			ValidWeaponMultiplier = {
				BaseValue = 1.70,
				SourceIsMultiplier = true,
				AbsoluteStackValues = {
					[1] = 1.15,
					[2] = 1.10,
				},
			},
			ReportValues = {
				ReportedWeaponMultiplier = "ValidWeaponMultiplier",
			},
		},
		OnEnemyDamagedAction = {
			ValidWeapons = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			FunctionName = "ApplyDamageShare",
			Args = {
				EffectName = "DamageShareEffect",
			},
		},
		PropertyChanges = build_spell_vfx_property_changes("Hera"),
		StatLines = {
			"CastDamageStatDisplay1",
		},
		ExtractValues = {
			{
				Key = "ReportedWeaponMultiplier",
				ExtractAs = "TooltipDamageBonus",
				Format = "PercentDelta",
			},
			{
				ExtractAs = "DamageShareDuration",
				SkipAutoExtract = true,
				External = true,
				BaseType = "EffectData",
				BaseName = "DamageShareEffect",
				BaseProperty = "Duration",
			},
			{
				ExtractAs = "DamageShareAmount",
				SkipAutoExtract = true,
				External = true,
				BaseType = "EffectData",
				BaseName = "DamageShareEffect",
				BaseProperty = "Amount",
				Format = "Percent",
				HideSigns = true,
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_CAST_REQ),
	},

	-- 7. Hestia: Attack 30, Special 35 (+10/tier) => Cast 40/50/60/70 Scorch
	SwornHestiaCastBoon = {
		Icon = "Boon_Hestia_29",
		InheritFrom = { "BaseTrait", "FireBoon" },
		Slot = "Ranged",
		RarityLevels = {
			Common = { Multiplier = 1.0 },
			Rare = { Multiplier = 50 / 40 },
			Epic = { Multiplier = 60 / 40 },
			Heroic = { Multiplier = 70 / 40 },
		},
		OnEnemyDamagedAction = {
			ValidWeapons = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			FunctionName = "ApplyBurn",
			Args = {
				EffectName = "BurnEffect",
				NumStacks = {
					BaseValue = 40,
					MinValue = 1,
					AbsoluteStackValues = {
						[1] = 10,
						[2] = 10,
						[3] = 5,
					},
					AsInt = true,
				},
				ReportValues = {
					ReportedDamage = "NumStacks",
				},
			},
		},
		PropertyChanges = build_spell_vfx_property_changes("Hestia"),
		StatLines = {
			"BurnDamageStatDisplay1",
		},
		ExtractValues = {
			{
				Key = "ReportedDamage",
				ExtractAs = "TooltipDamage",
			},
			{
				ExtractAs = "BurnRate",
				SkipAutoExtract = true,
				External = true,
				BaseType = "EffectLuaData",
				BaseName = "BurnEffect",
				BaseProperty = "DamagePerSecond",
				DecimalPlaces = 1,
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_CAST_REQ),
	},

	-- 8. Poseidon: Attack 20/25/30/35, Special 25/30/35/40 => Cast 30/35/40/45 Splash
	SwornPoseidonCastBoon = {
		Icon = "Boon_Poseidon_29",
		InheritFrom = { "BaseTrait", "WaterBoon" },
		Slot = "Ranged",
		RarityLevels = {
			Common = { Multiplier = 1.0 },
			Rare = { Multiplier = 35 / 30 },
			Epic = { Multiplier = 40 / 30 },
			Heroic = { Multiplier = 45 / 30 },
		},
		OnEnemyDamagedAction = {
			ValidWeapons = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			FunctionName = "CheckPoseidonSplash",
			Args = {
				ProjectileName = "PoseidonSplashSplinter",
				CooldownName = "PoseidonCast",
				MultihitWeaponWhitelist = {},
				MultihitWeaponConditions = {},
				MultihitProjectileWhitelist = game.ShallowCopyTable(SWORN_SPELL_PROJECTILES),
				MultihitProjectileConditions = {
					SwornStormCallStrike = { Cooldown = 0.12 },
					SwornCrystalTurretShard = { Cooldown = 0.08 },
					SwornCrystalTurretShardPiercing = { Cooldown = 0.12 },
					SwornBlackHolePullHit = { Cooldown = 0.12 },
					SwornBlackHoleExplosion = { Cooldown = 0.12 },
					SwornArcaneShieldShatter = { Cooldown = 0.12 },
					SwornArcaneShieldMidnightPulse = { Cooldown = 0.12 },
				},
				Cooldown = 0.033,
				DamageMultiplier = {
					BaseValue = 30 / 20,
					AbsoluteStackValues = {
						[1] = 0.25,
					},
				},
				ReportValues = {
					ReportedMultiplier = "DamageMultiplier",
				},
			},
		},
		PropertyChanges = build_spell_vfx_property_changes("Poseidon"),
		StatLines = {
			"SplashDamageStatDisplay1",
		},
		ExtractValues = {
			{
				Key = "ReportedMultiplier",
				ExtractAs = "Damage",
				Format = "MultiplyByBase",
				BaseType = "Projectile",
				BaseName = "PoseidonSplashSplinter",
				BaseProperty = "Damage",
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_CAST_REQ),
	},

	-- 9. Zeus: Attack 80, Special 100 (+30/tier) => Cast 120/150/180/210 Blitz
	SwornZeusCastBoon = {
		Icon = "Boon_Zeus_29",
		InheritFrom = { "BaseTrait", "AirBoon" },
		Slot = "Ranged",
		RarityLevels = {
			Common = { Multiplier = 1.2 },
			Rare = { Multiplier = 1.5 },
			Epic = { Multiplier = 1.8 },
			Heroic = { Multiplier = 2.1 },
		},
		OnEnemyDamagedAction = {
			ValidWeapons = game.ShallowCopyTable(SWORN_SPELL_WEAPONS),
			EffectName = "DamageEchoEffect",
			Args = {
				Modifier = {
					BaseValue = 1.00,
					AbsoluteStackValues = {
						[1] = 0.3,
						[2] = 0.2,
						[3] = 0.1,
					},
				},
				ReportValues = {
					ReportedMultiplier = "Modifier",
				},
			},
		},
		PropertyChanges = build_spell_vfx_property_changes("Zeus"),
		StatLines = {
			"StrainDamageStatDisplay1",
		},
		ExtractValues = {
			{
				Key = "ReportedMultiplier",
				ExtractAs = "Damage",
				Format = "MultiplyByBase",
				BaseType = "Projectile",
				BaseName = "ZeusEchoStrike",
				BaseProperty = "Damage",
			},
			{
				ExtractAs = "EchoDuration",
				SkipAutoExtract = true,
				External = true,
				BaseType = "EffectData",
				BaseName = "DamageEchoEffect",
				BaseProperty = "Duration",
			},
			{
				ExtractAs = "EchoThreshold",
				SkipAutoExtract = true,
				External = true,
				BaseType = "EffectData",
				BaseName = "DamageEchoEffect",
				BaseProperty = "DamageThreshold",
			},
		},
		GameStateRequirements = game.DeepCopyTable(SWORN_CAST_REQ),
	},
}

if game.TraitData then
	game.OverwriteTableKeys(game.TraitData, NEW_SWORN_CAST_BOONS)
	for traitName, _ in pairs(NEW_SWORN_CAST_BOONS) do
		local td = game.TraitData[traitName]
		if td then
			td.Name = traitName
			if game.ProcessDataInheritance then
				game.ProcessDataInheritance(td, game.TraitData)
			end
			if td.AddOutgoingDamageModifiers and td.AddOutgoingDamageModifiers.ValidWeapons and game.ToLookup then
				td.AddOutgoingDamageModifiers.ValidWeaponsLookup = game.ToLookup(td.AddOutgoingDamageModifiers.ValidWeapons)
			end
			if td.OnEnemyDamagedAction then
				if td.OnEnemyDamagedAction.ValidWeapons and game.ToLookup then
					td.OnEnemyDamagedAction.ValidWeaponsLookup = game.ToLookup(td.OnEnemyDamagedAction.ValidWeapons)
				end
				if td.OnEnemyDamagedAction.Args then
					if td.OnEnemyDamagedAction.Args.MultihitWeaponWhitelist and game.ToLookup then
						td.OnEnemyDamagedAction.Args.MultihitWeaponWhitelistLookup = game.ToLookup(td.OnEnemyDamagedAction.Args.MultihitWeaponWhitelist)
					end
					if td.OnEnemyDamagedAction.Args.MultihitProjectileWhitelist and game.ToLookup then
						td.OnEnemyDamagedAction.Args.MultihitProjectileWhitelistLookup = game.ToLookup(td.OnEnemyDamagedAction.Args.MultihitProjectileWhitelist)
					end
				end
			end
		end
	end
end

-- =============================================================================
-- 3. Register in All 9 Olympian Loot Tables (WeaponUpgrades + PriorityUpgrades)
-- =============================================================================
if game.LootData then
	for _, god in ipairs(SWORN_CAST_GODS) do
		local lootDef = game.LootData[god .. "Upgrade"]
		local traitName = "Sworn" .. god .. "CastBoon"
		if lootDef then
			append_unique(lootDef.WeaponUpgrades, traitName)
			insert_at_unique(lootDef.PriorityUpgrades, 3, traitName)
		end
	end
end

-- =============================================================================
-- 4. Codex TraitRequirements + LinkedTraitData + Duo/Legendary Prerequisites
-- =============================================================================
local MONK_ASPECTS = {
	"StaffMonkAspect",
	"StaffMonkTomeAspect",
	"StaffMonkChimesAspect",
	"StaffMonkMaceAspect",
}

if game.TraitRequirements then
	local codexReqs = {}
	for _, god in ipairs(SWORN_CAST_GODS) do
		codexReqs["Sworn" .. god .. "CastBoon"] = { OneOf = game.ShallowCopyTable(MONK_ASPECTS) }
	end
	game.OverwriteTableKeys(game.TraitRequirements, codexReqs)
end

if game.LinkedTraitData then
	for _, god in ipairs(SWORN_CAST_GODS) do
		local traitName = "Sworn" .. god .. "CastBoon"
		append_unique(game.LinkedTraitData[god .. "CoreTraits"], traitName)
		append_unique(game.LinkedTraitData.CastTraits, traitName)
	end
	append_unique(game.LinkedTraitData.ZeusBoltTraits, "SwornZeusCastBoon")
	append_unique(game.LinkedTraitData.HeraLinkTraits, "SwornHeraCastBoon")
	append_unique(game.LinkedTraitData.PoseidonKnockbackTraits, "SwornPoseidonCastBoon")
	append_unique(game.LinkedTraitData.DemeterRootTraits, "SwornDemeterCastBoon")
	append_unique(game.LinkedTraitData.HestiaBurnTraits, "SwornHestiaCastBoon")
	append_unique(game.LinkedTraitData.AresRendTraits, "SwornAresCastBoon")
	append_unique(game.LinkedTraitData.HephaestusMassiveTraits, "SwornHephaestusCastBoon")
end

-- Additional Attack/Special-mechanic synergies for SWORN Cast Boons
if game.TraitRequirements then
	if game.TraitRequirements.DoubleMassiveAttackBoon and game.TraitRequirements.DoubleMassiveAttackBoon.OneFromEachSet and game.TraitRequirements.DoubleMassiveAttackBoon.OneFromEachSet[1] then
		append_unique(game.TraitRequirements.DoubleMassiveAttackBoon.OneFromEachSet[1], "SwornHephaestusCastBoon")
	end
	if game.TraitRequirements.AllCloseBoon and game.TraitRequirements.AllCloseBoon.OneFromEachSet and game.TraitRequirements.AllCloseBoon.OneFromEachSet[2] then
		append_unique(game.TraitRequirements.AllCloseBoon.OneFromEachSet[2], "SwornAphroditeCastBoon")
	end
	if game.TraitRequirements.BlindChanceBoon and game.TraitRequirements.BlindChanceBoon.OneOf then
		append_unique(game.TraitRequirements.BlindChanceBoon.OneOf, "SwornApolloCastBoon")
	end
end

-- Mirror every vanilla <God>CastBoon Duo/Legendary requirement set (skipping excluded vanilla Cast boons)
local CAST_TO_SWORN = {}
for _, god in ipairs(SWORN_CAST_GODS) do
	CAST_TO_SWORN[god .. "CastBoon"] = "Sworn" .. god .. "CastBoon"
end

if game.TraitRequirements then
	for reqName, reqData in pairs(game.TraitRequirements) do
		if not VANILLA_CAST_EXCLUDE_SET[reqName] and type(reqData) == "table" then
			if type(reqData.OneFromEachSet) == "table" then
				for _, setTbl in ipairs(reqData.OneFromEachSet) do
					if type(setTbl) == "table" then
						for vanillaName, swornName in pairs(CAST_TO_SWORN) do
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
				for vanillaName, swornName in pairs(CAST_TO_SWORN) do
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
