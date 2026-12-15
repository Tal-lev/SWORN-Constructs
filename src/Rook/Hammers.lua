---@meta _
---@diagnostic disable: lowercase-global

-- Rook SWORN Weapon Hammers (45 traits)
return {
	SwornHammer_GreatHammer_AxisOfRotation = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Hammer_Blessing_8",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGreatHammerAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_AxisOfRotation",
	},
	SwornHammer_GreatHammer_Bludgeon = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Hammer_Blessing_7",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGreatHammerAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "RookHammerSwing1", ProjectileProperty = "ImpactVelocity", ChangeValue = 750, ChangeType = "Add", ExcludeLinked = true },
			{ ProjectileName = "RookHammerSwing2", ProjectileProperty = "ImpactVelocity", ChangeValue = 750, ChangeType = "Add", ExcludeLinked = true },
			{ ProjectileName = "RookHammerSmash3", ProjectileProperty = "ImpactVelocity", ChangeValue = 750, ChangeType = "Add", ExcludeLinked = true },
		},
		SwornHammerTag = "OnCollisionReaction_WallSlam",
	},
	SwornHammer_GreatHammer_DigYourHeelsIn = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Hammer_Blessing_8",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGreatHammerAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_DigYourHeelsIn",
	},
	SwornHammer_GreatHammer_EarthShaker = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Hammer_Blessing_9",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGreatHammerAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_EarthShaker",
	},
	SwornHammer_GreatHammer_FullyWound = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Hammer_Blessing_6",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGreatHammerAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 1.3, SourceIsMultiplier = true },
		SwornHammerTag = "OnWeaponFired_ExtraSpin",
	},
	SwornHammer_GreatHammer_InertialStrength = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Hammer_Blessing_11",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGreatHammerAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornSpecial", WeaponProperties = { ChargeTime = 0.67, Cooldown = 0.67 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornSpecial2", WeaponProperties = { ChargeTime = 0.67, Cooldown = 0.67 }, ChangeType = "Multiply", ExcludeLinked = true },
		},
	},
	SwornHammer_GreatHammer_LetItRip = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Hammer_Blessing_11",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGreatHammerAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_LetItRip",
	},
	SwornHammer_GreatHammer_SolidFoundation = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Hammer_Blessing_1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGreatHammerAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_SolidFoundation",
	},
	SwornHammer_GreatHammer_SpinCycle = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Hammer_Blessing_12",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGreatHammerAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ UnitProperty = "Speed", ChangeValue = 1.45, ChangeType = "Multiply" },
		},
	},
	SwornHammer_GreatHammer_SpinningLunge = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Hammer_Blessing_2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGreatHammerAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_SpinningLunge",
	},
	SwornHammer_GreatHammer_SpringLoaded = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Hammer_Blessing_3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGreatHammerAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2", "WeaponSwornBlinkSpecial" }, BaseValue = 1.2, SourceIsMultiplier = true },
		SwornHammerTag = "OnWeaponFired_ExtraSpin",
	},
	SwornHammer_GreatHammer_StarSwinger = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Hammer_Blessing_4",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGreatHammerAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSworn", WeaponProperties = { ChargeTime = 0.71, Cooldown = 0.71 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperties = { ChargeTime = 0.71, Cooldown = 0.71 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn3", WeaponProperties = { ChargeTime = 0.71, Cooldown = 0.71 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn4", WeaponProperties = { ChargeTime = 0.71, Cooldown = 0.71 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn5", WeaponProperties = { ChargeTime = 0.71, Cooldown = 0.71 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornDash", WeaponProperties = { ChargeTime = 0.71, Cooldown = 0.71 }, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 1.15, SourceIsMultiplier = true },
	},
	SwornHammer_GreatHammer_TopHeavy = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Hammer_Blessing_5",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGreatHammerAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_TopHeavy",
	},
	SwornHammer_HandCannon_AgileWindup = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Cannon_Blessing_AgileWindup",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHandCannonAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_AgileWindup",
	},
	SwornHammer_HandCannon_AirCooling = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Cannon_Blessing_Gen1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHandCannonAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_AirCooling",
	},
	SwornHammer_HandCannon_DirectHit = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Cannon_Blessing_DirectHit",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHandCannonAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_DirectHit",
	},
	SwornHammer_HandCannon_HotBarrel = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Cannon_Blessing_HotBarrel",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHandCannonAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_HotBarrel",
	},
	SwornHammer_HandCannon_HotSteel = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Cannon_Blessing_Gen1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHandCannonAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_HotSteel",
	},
	SwornHammer_HandCannon_LinedUp = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Cannon_Blessing_LinedUp",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHandCannonAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_LinedUp",
	},
	SwornHammer_HandCannon_MightyWindup = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Cannon_Blessing_MightyWindup",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHandCannonAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "RookCannonBarrage", ProjectileProperty = "ImpactVelocity", ChangeValue = 520, ChangeType = "Add", ExcludeLinked = true },
			{ ProjectileName = "RookCannonBarrageVolley", ProjectileProperty = "ImpactVelocity", ChangeValue = 520, ChangeType = "Add", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 1.5, SourceIsMultiplier = true },
	},
	SwornHammer_HandCannon_Pummel = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Cannon_Blessing_Pummel",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHandCannonAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "RookCannonBarrage", ProjectileProperty = "ImpactVelocity", ChangeValue = 680, ChangeType = "Add", ExcludeLinked = true },
			{ ProjectileName = "RookCannonBarrageVolley", ProjectileProperty = "ImpactVelocity", ChangeValue = 680, ChangeType = "Add", ExcludeLinked = true },
		},
		SwornHammerTag = "OnCollisionReaction_WallSlam",
	},
	SwornHammer_HandCannon_RapidFire = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Cannon_Blessing_Gen2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHandCannonAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSworn", WeaponProperties = { ChargeTime = 0.5, Cooldown = 0.5 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperties = { ChargeTime = 0.5, Cooldown = 0.5 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn3", WeaponProperties = { ChargeTime = 0.5, Cooldown = 0.5 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn4", WeaponProperties = { ChargeTime = 0.5, Cooldown = 0.5 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn5", WeaponProperties = { ChargeTime = 0.5, Cooldown = 0.5 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornDash", WeaponProperties = { ChargeTime = 0.5, Cooldown = 0.5 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "RookCannonShot", ProjectileProperty = "DamageRadius", ChangeValue = 0.8, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "RookCannonShot", ProjectileProperty = "Scale", ChangeValue = 0.8, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "RookCannonShot", ProjectileProperty = "Range", ChangeValue = 0.8, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 0.72, SourceIsMultiplier = true },
	},
	SwornHammer_HandCannon_SplashDamage = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Cannon_Blessing_SplashDamage",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHandCannonAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "RookCannonShot", ProjectileProperty = "DamageRadius", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "RookCannonShot", ProjectileProperty = "Scale", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 1.2, SourceIsMultiplier = true },
	},
	SwornHammer_HandCannon_TripleBarrage = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Cannon_Blessing_TripleBarrage",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHandCannonAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 0.55, SourceIsMultiplier = true },
		SwornHammerTag = "OnWeaponFired_TripleBarrage",
	},
	SwornHammer_Halberd_Edgebreaker = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Halberd_Blessing_4",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHalberdAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_Edgebreaker",
	},
	SwornHammer_Halberd_Focus = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Halberd_Blessing_5",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHalberdAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSworn", WeaponProperty = "ChargeTime", ChangeValue = 0.7, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperty = "ChargeTime", ChangeValue = 0.7, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn3", WeaponProperty = "ChargeTime", ChangeValue = 0.7, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn4", WeaponProperty = "ChargeTime", ChangeValue = 0.7, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn5", WeaponProperty = "ChargeTime", ChangeValue = 0.7, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornDash", WeaponProperty = "ChargeTime", ChangeValue = 0.7, ChangeType = "Multiply", ExcludeLinked = true },
		},
	},
	SwornHammer_Halberd_HeftyMomentum = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Halberd_Blessing_1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHalberdAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageAdditions_HeftyMomentum",
	},
	SwornHammer_Halberd_LockIn = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Halberd_Blessing_6",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHalberdAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_LockIn",
	},
	SwornHammer_Halberd_ShrugItOff = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Halberd_Blessing_2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHalberdAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_ShrugItOffDR",
	},
	SwornHammer_Halberd_Stinger = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Halberd_Blessing_12",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHalberdAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2", "WeaponSwornBlinkSpecial" }, BaseValue = 1.2, SourceIsMultiplier = true },
		SwornHammerTag = "OnWeaponFired_Stinger",
	},
	SwornHammer_Halberd_ToThePoint = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Halberd_Blessing_13",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHalberdAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_ToThePoint",
	},
	SwornHammer_Halberd_TrueLunge = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Halberd_Blessing_7",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHalberdAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_TrueLunge",
	},
	SwornHammer_Halberd_TrueSlash = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Halberd_Blessing_10",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHalberdAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_TrueSlash",
	},
	SwornHammer_Halberd_TwinLunge = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Halberd_Blessing_9",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookHalberdAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2", "WeaponSwornBlinkSpecial" }, BaseValue = 1.35, SourceIsMultiplier = true },
	},
	SwornHammer_Gauntlets_BarragingBeatdown = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Gauntlet_Blessing_Gen2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGauntletsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_BarragingBeatdown",
	},
	SwornHammer_Gauntlets_ControlledBlows = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Gauntlet_Blessing_SpikedKnuckles",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGauntletsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_ControlledBlows",
	},
	SwornHammer_Gauntlets_FaithfulFighter = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Gauntlet_Blessing_Haymaker",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGauntletsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "RookGauntletJab1", ProjectileProperty = "Speed", ChangeValue = 1.15, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "RookGauntletJab2", ProjectileProperty = "Speed", ChangeValue = 1.15, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "RookGauntletHook", ProjectileProperty = "Speed", ChangeValue = 1.15, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash", "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 1.15, SourceIsMultiplier = true },
	},
	SwornHammer_Gauntlets_FlyingFists = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Gauntlet_Blessing_FlyingFists",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGauntletsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_FlyingFists",
	},
	SwornHammer_Gauntlets_FuriousFists = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Gauntlet_Blessing_FuriousFists",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGauntletsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSworn", WeaponProperties = { ChargeTime = 0.8, Cooldown = 0.8 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperties = { ChargeTime = 0.8, Cooldown = 0.8 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn3", WeaponProperties = { ChargeTime = 0.8, Cooldown = 0.8 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn4", WeaponProperties = { ChargeTime = 0.8, Cooldown = 0.8 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn5", WeaponProperties = { ChargeTime = 0.8, Cooldown = 0.8 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornDash", WeaponProperties = { ChargeTime = 0.8, Cooldown = 0.8 }, ChangeType = "Multiply", ExcludeLinked = true },
		},
	},
	SwornHammer_Gauntlets_Haymaker = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Gauntlet_blessing_Gen1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGauntletsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "RookGauntletSlam", ProjectileProperty = "ImpactVelocity", ChangeValue = 850, ChangeType = "Add", ExcludeLinked = true },
			{ ProjectileName = "RookGauntletSlamCharged", ProjectileProperty = "ImpactVelocity", ChangeValue = 850, ChangeType = "Add", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 1.3, SourceIsMultiplier = true },
		SwornHammerTag = "OnCollisionReaction_WallSlam",
	},
	SwornHammer_Gauntlets_HeavyHanded = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Gauntlet_Blessing_HeavyHitter",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGauntletsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_HeavyHanded",
	},
	SwornHammer_Gauntlets_HeavyHitter = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Gauntlet_Blessing_Gen3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGauntletsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "RookGauntletSlam", ProjectileProperty = "ImpactVelocity", ChangeValue = 650, ChangeType = "Add", ExcludeLinked = true },
			{ ProjectileName = "RookGauntletSlamCharged", ProjectileProperty = "ImpactVelocity", ChangeValue = 650, ChangeType = "Add", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 1.3, SourceIsMultiplier = true },
	},
	SwornHammer_Gauntlets_SoftenThemUp = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Rook_Gauntlets_Icon",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGauntletsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "DamageEnemy_SoftenThemUp",
	},
	SwornHammer_Gauntlets_SpikedKnuckles = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Gauntlet_Blessing_HeavyHanded",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGauntletsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_SpikedKnuckles",
	},
	SwornHammer_Gauntlets_SuckerPunch = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Gauntlet_Blessing_SuckerPunch",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "AxeRookGauntletsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_SuckerPunch",
	},
}
