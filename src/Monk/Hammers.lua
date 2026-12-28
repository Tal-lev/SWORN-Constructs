---@meta _
---@diagnostic disable: lowercase-global

-- Monk SWORN Weapon Hammers (Mace & Magic Staff slice: 20 traits)
return {
	SwornHammer_Mace_Discharge = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Mace_Blessing_Discharge",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkMaceAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_MaceDischarge",
	},
	SwornHammer_Mace_EchoStrike = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Mace_Blessing_Gen2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkMaceAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{
				WeaponName = "WeaponSwornSpecial",
				WeaponProperties = {
					Projectile = "SwornMaceSpecialDummy",
					NumProjectiles = 1,
					BarrelLength = 0,
					ProjectileSpacing = 0,
					ProjectileInterval = 0.01,
				},
				ExcludeLinked = true,
			},
		},
		SwornHammerTag = "OnWeaponFired_MaceEchoStrike",
	},
	SwornHammer_Mace_GreaterSmite = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Mace_Blessing_GreaterSmite",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkMaceAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornSpecial", WeaponProperty = "ProjectileScaleMultiplier", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornSpecial", WeaponProperty = "BlastRadiusMultiplier", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornSpecial2", WeaponProperty = "ProjectileScaleMultiplier", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornSpecial2", WeaponProperty = "BlastRadiusMultiplier", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, ValidWeaponMultiplier = { BaseValue = 1.2, SourceIsMultiplier = true } },
	},
	SwornHammer_Mace_Grounding = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Mace_Blessing_Grounding",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkMaceAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_MaceGrounding",
	},
	SwornHammer_Mace_HolyFervor = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Mace_Blessing_HolyFervor",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkMaceAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_HolyFervorDR",
	},
	SwornHammer_Mace_Ionization = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Mace_Blessing_Ionization",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkMaceAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "DamageEnemy_MaceIonization",
	},
	SwornHammer_Mace_LightningFast = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Mace_Blessing_Gen3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkMaceAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornSpecial", WeaponProperty = "ProjectileInterval", ChangeValue = 0.08, ChangeType = "Absolute", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornSpecial2", WeaponProperty = "ProjectileInterval", ChangeValue = 0.08, ChangeType = "Absolute", ExcludeLinked = true },
		},
	},
	SwornHammer_Mace_LightningRod = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Mace_Blessing_Gen1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkMaceAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{
				WeaponName = "WeaponSwornSpecial",
				WeaponProperties = {
					Projectile = "SwornMaceSpecialDummy",
					NumProjectiles = 1,
					BarrelLength = 0,
					ProjectileSpacing = 0,
					ProjectileInterval = 0.01,
				},
				ExcludeLinked = true,
			},
		},
		SwornHammerTag = "OnWeaponFired_MaceLightningRod",
	},
	SwornHammer_Mace_Morningstar = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Mace_Blessing_MorningStar",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkMaceAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_MaceMorningstar",
	},
	SwornHammer_Mace_ThunderousCall = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Mace_Blessing_ThunderousCall",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkMaceAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{
				WeaponName = "WeaponSwornSpecial",
				WeaponProperties = {
					Projectile = "SwornMaceSpecialDummy",
					NumProjectiles = 1,
					BarrelLength = 0,
					ProjectileSpacing = 0,
					ProjectileInterval = 0.01,
				},
				ExcludeLinked = true,
			},
		},
		SwornHammerTag = "OnWeaponFired_MaceThunderousCall",
	},
	SwornHammer_MagicStaff_Accelerator = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Staff_Blessing_Gen1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponNames = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSwornCombo5", "WeaponSwornDash" }, WeaponProperty = "ChargeTime", ChangeValue = 0.80, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponNames = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSwornCombo5", "WeaponSwornDash" }, WeaponProperty = "Cooldown", ChangeValue = 0.80, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, ValidWeaponMultiplier = { BaseValue = 1.25, SourceIsMultiplier = true } },
	},
	SwornHammer_MagicStaff_ArcaneAilment = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Staff_Blessing_Gen3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "DamageEnemy_StaffArcaneAilment",
	},
	SwornHammer_MagicStaff_CubicSpread = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Staff_Blessing_CubicSpread",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, ValidWeaponMultiplier = { BaseValue = 0.6, SourceIsMultiplier = true } },
		SwornHammerTag = "OnWeaponFired_CubicSpread",
	},
	SwornHammer_MagicStaff_MagicGuard = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Staff_Blessing_MagicGuard",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "DoWeaponCharge_MagicGuard",
	},
	SwornHammer_MagicStaff_PiercingArcanery = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Staff_Blessing_Gen2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponNames = { "WeaponSworn", "WeaponSworn2", "WeaponSwornDash" }, ProjectileName = "MonkStaffCubeProjectile", ProjectileProperty = "UnlimitedUnitPenetration", ChangeValue = true, ChangeType = "Absolute", ExcludeLinked = true },
			{ WeaponNames = { "WeaponSworn", "WeaponSworn2", "WeaponSwornDash" }, ProjectileName = "MonkStaffCubeProjectile", ProjectileProperty = "NumPenetrations", ChangeValue = 999, ChangeType = "Absolute", ExcludeLinked = true },
			{ WeaponNames = { "WeaponSworn", "WeaponSworn2", "WeaponSwornDash" }, ProjectileName = "MonkStaffCubeProjectile", ProjectileProperty = "DetonateOnImpact", ChangeValue = false, ChangeType = "Absolute", ExcludeLinked = true },
		},
		SwornHammerTag = "DamageEnemy_PiercingArcanery",
	},
	SwornHammer_MagicStaff_PowerCore = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Staff_Blessing_PowerCore",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponNames = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSwornCombo5", "WeaponSwornDash", "WeaponSworn5" }, WeaponProperty = "ProjectileScaleMultiplier", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponNames = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSwornCombo5", "WeaponSwornDash", "WeaponSworn5" }, WeaponProperty = "BlastRadiusMultiplier", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, ValidWeaponMultiplier = { BaseValue = 1.25, SourceIsMultiplier = true } },
	},
	SwornHammer_MagicStaff_Reckoning = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Staff_Blessing_Reckoning",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponNames = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, ProjectileNames = { "MonkStaffSpecialNova", "MonkStaffSpecialNovaStep1", "MonkStaffSpecialNovaStep2", "MonkStaffSpecialNovaStep3", "MonkStaffSpecialNovaStep4", "MonkStaffSpecialNovaStage1", "MonkStaffSpecialNovaStep6", "MonkStaffSpecialNovaStep7", "MonkStaffSpecialNovaStep8", "MonkStaffSpecialNovaStep9", "MonkStaffSpecialNovaStage2" }, ProjectileProperty = "ImpactVelocity", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, ValidWeaponMultiplier = { BaseValue = 1.3, SourceIsMultiplier = true } },
		SwornHammerTag = "OnCollisionReaction_WallSlam",
	},
	SwornHammer_MagicStaff_SeismicStaff = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Staff_Blessing_SeismicStaff",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponNames = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, ProjectileNames = { "MonkStaffSpecialNovaStep1", "MonkStaffSpecialNovaStep2", "MonkStaffSpecialNovaStep3", "MonkStaffSpecialNovaStep4", "MonkStaffSpecialNovaStage1", "MonkStaffSpecialNovaStep6", "MonkStaffSpecialNovaStep7", "MonkStaffSpecialNovaStep8", "MonkStaffSpecialNovaStep9", "MonkStaffSpecialNovaStage2" }, ProjectileProperty = "DamageRadius", ChangeValue = 1.4, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, ValidWeaponMultiplier = { BaseValue = 1.35, SourceIsMultiplier = true } },
	},
	SwornHammer_MagicStaff_ShapingSlam = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Staff_Blessing_ShapingSlam",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_ShapingSlam",
	},
	SwornHammer_MagicStaff_Singularity = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Staff_Blessing_Singularity",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "DamageEnemy_StaffSingularity",
	},
	SwornHammer_Tome_AncientEnchantment = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Tome_Blessing_Enchantment",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkTomeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_AncientEnchantment",
	},
	SwornHammer_Tome_AncientKnowledge = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Tome_Blessing_AncientKnowledge",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkTomeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_AncientKnowledge",
	},
	SwornHammer_Tome_Anticipation = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Tome_Blessing_Anticipation",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkTomeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "DoWeaponCharge_Anticipation",
	},
	SwornHammer_Tome_BookMark = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Tome_Blessing_Gen_2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkTomeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		StagePerfectChargeWindow = 0.275,
		AddOutgoingDamageModifiers = {
			PerfectChargeMultiplier = {
				BaseValue = 1.5,
				SourceIsMultiplier = true,
			},
			ReportValues = { ReportedWeaponMultiplier = "PerfectChargeMultiplier" },
		},
		SwornHammerTag = "PerfectCharge_BookMark",
	},
	SwornHammer_Tome_ExtendedVolume = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Tome_Blessing_Gen_1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkTomeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornTome", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornTome", WeaponProperty = "AimLineCountOverride", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn", WeaponProperty = "AimLineCountOverride", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn5", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornDash", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
		},
	},
	SwornHammer_Tome_LeadenPages = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Tome_Blessing_LeadenPages",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkTomeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponNames = { "WeaponSwornAnywhereSpecial", "WeaponSwornSpecial", "WeaponSwornSpecial2" }, WeaponProperty = "ProjectileScaleMultiplier", ChangeValue = 1.4, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponNames = { "WeaponSwornAnywhereSpecial", "WeaponSwornSpecial", "WeaponSwornSpecial2" }, WeaponProperty = "BlastRadiusMultiplier", ChangeValue = 1.4, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornAnywhereSpecial", "WeaponSwornSpecial", "WeaponSwornSpecial2" }, ValidWeaponMultiplier = { BaseValue = 1.25, SourceIsMultiplier = true } },
	},
	SwornHammer_Tome_LengthyText = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Tome_Blessing_LengthyText",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkTomeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornTome", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornTome", WeaponProperty = "AimLineCountOverride", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn", WeaponProperty = "AimLineCountOverride", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn5", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornDash", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
		},
	},
	SwornHammer_Tome_PaperStorm = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Tome_Blessing_PaperStorm",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkTomeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornAnywhereSpecial", "WeaponSwornSpecial", "WeaponSwornSpecial2" }, ValidWeaponMultiplier = { BaseValue = 0.6, SourceIsMultiplier = true } },
		SwornHammerTag = "OnWeaponFired_PaperStorm",
	},
	SwornHammer_Tome_ReadingBackwards = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Tome_Blessing_ReadingBackwards",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkTomeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "DoWeaponCharge_ReadingBackwards",
	},
	SwornHammer_Tome_ScholarlyFocus = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Tome_Blessing_ScholarlyFocus",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkTomeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponNames = { "WeaponSwornTome", "WeaponSworn", "WeaponSwornDash" }, ProjectileName = "MonkTomeBolt", ProjectileProperty = "Range", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornTome", "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, ValidWeaponMultiplier = { BaseValue = 1.2, SourceIsMultiplier = true } },
	},
	SwornHammer_Chimes_Cappriccio = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chimes_Blessing_Capriccio",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkChimesAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_ChimesCappriccio",
	},
	SwornHammer_Chimes_Coda = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chimes_Blessing_Coda",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkChimesAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_ChimesCoda",
	},
	SwornHammer_Chimes_EchoingNotes = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chimes_Blessing_EchoingNotes",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkChimesAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_ChimesEchoingNotes",
	},
	SwornHammer_Chimes_Grazioso = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chimes_Blessing_Grazioso",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkChimesAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, ValidWeaponMultiplier = { BaseValue = 1.5, SourceIsMultiplier = true } },
		SwornHammerTag = "OnWeaponFired_ChimesGrazioso",
	},
	SwornHammer_Chimes_HollowPitch = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chimes_Blessing_HollowPitch",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkChimesAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, ValidWeaponMultiplier = { BaseValue = 1.25, SourceIsMultiplier = true } },
		SwornHammerTag = "OnWeaponFired_ChimesHollowPitch",
	},
	SwornHammer_Chimes_Jitterbug = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chimes_Blessing_Jitterbug",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkChimesAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_ChimesJitterbug",
	},
	SwornHammer_Chimes_OrnamentalNote = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chimes_Blessing_OrnamentalNote",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkChimesAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_ChimesOrnamentalNote",
	},
	SwornHammer_Chimes_ResonantBlast = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chimes_Blessing_ResonantBlast",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkChimesAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_ChimesResonantBlast",
	},
	SwornHammer_Chimes_Reverberate = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chimes_Blessing_Reverberate",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "StaffMonkChimesAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_ChimesReverberate",
	},
	-- Monk Spell Hammers (12 total: 3 per Spell)
	SwornHammer_Spell_StormCall_Maelstrom = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Spell_StormCall_Maelstrom",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "SwornSpell_StormCall" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "MonkSpell_StormCall_Maelstrom",
	},
	SwornHammer_Spell_StormCall_PursuingStorm = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Spell_StormCall_PursuingStorm",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "SwornSpell_StormCall" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "MonkSpell_StormCall_PursuingStorm",
	},
	SwornHammer_Spell_StormCall_StormSurge = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Spell_StormCall_StormSurge",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "SwornSpell_StormCall" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "MonkSpell_StormCall_StormSurge",
	},
	SwornHammer_Spell_CrystalTurret_DualCore = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Spell_CrystalTurret_DualCore",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "SwornSpell_CrystalTurret" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "MonkSpell_CrystalTurret_DualCore",
	},
	SwornHammer_Spell_CrystalTurret_PiercingShards = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Spell_CrystalTurret_PiercingShards",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "SwornSpell_CrystalTurret" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "MonkSpell_CrystalTurret_PiercingShards",
	},
	SwornHammer_Spell_CrystalTurret_RapidFire = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Spell_CrystalTurret_RapidFire",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "SwornSpell_CrystalTurret" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "MonkSpell_CrystalTurret_RapidFire",
	},
	SwornHammer_Spell_BlackHole_Collapse = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Spell_BlackHole_Collapse",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "SwornSpell_BlackHole" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "MonkSpell_BlackHole_Collapse",
	},
	SwornHammer_Spell_BlackHole_EventHorizon = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Spell_BlackHole_EventHorizon",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "SwornSpell_BlackHole" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "MonkSpell_BlackHole_EventHorizon",
	},
	SwornHammer_Spell_BlackHole_Supermassive = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Spell_BlackHole_Supermassive",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "SwornSpell_BlackHole" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "MonkSpell_BlackHole_Supermassive",
	},
	SwornHammer_Spell_ArcaneShield_ArcanePower = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Spell_ArcaneShield_ArcanePower",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "SwornSpell_ArcaneShield" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "MonkSpell_ArcaneShield_ArcanePower",
	},
	SwornHammer_Spell_ArcaneShield_DivineShielding = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Spell_ArcaneShield_DivineShielding",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "SwornSpell_ArcaneShield" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "MonkSpell_ArcaneShield_DivineShielding",
	},
	SwornHammer_Spell_ArcaneShield_MidnightPulse = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Spell_ArcaneShield_MidnightPulse",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "SwornSpell_ArcaneShield" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "MonkSpell_ArcaneShield_MidnightPulse",
	},
}
