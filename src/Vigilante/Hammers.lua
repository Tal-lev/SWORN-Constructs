---@meta _
---@diagnostic disable: lowercase-global

-- Vigilante SWORN Weapon Hammers (41 traits)
return {
	SwornHammer_Sword_Acceleration = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Sword_Blessing_8",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteSwordAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ UnitProperty = "Speed", ChangeValue = 1.10, ChangeType = "Multiply" },
			{ WeaponName = "WeaponSworn", WeaponProperties = { ChargeTime = 0.77, Cooldown = 0.77 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperties = { ChargeTime = 0.77, Cooldown = 0.77 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn3", WeaponProperties = { ChargeTime = 0.77, Cooldown = 0.77 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn4", WeaponProperties = { ChargeTime = 0.77, Cooldown = 0.77 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn5", WeaponProperties = { ChargeTime = 0.77, Cooldown = 0.77 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornDash", WeaponProperties = { ChargeTime = 0.77, Cooldown = 0.77 }, ChangeType = "Multiply", ExcludeLinked = true },
		},
	},
	SwornHammer_Sword_BladeWave = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Sword_Blessing_3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteSwordAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_BladeWave",
	},
	SwornHammer_Sword_CursedBlade = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Sword_Blessing_6",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteSwordAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_CursedBlade",
	},
	SwornHammer_Sword_DoubleEdge = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Sword_Blessing_9",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteSwordAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 0.75, SourceIsMultiplier = true },
		SwornHammerTag = "OnWeaponFired_DoubleEdge",
	},
	SwornHammer_Sword_FencingFoil = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Sword_Blessing_7",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteSwordAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_FencingFoil",
	},
	SwornHammer_Sword_HonedEcho = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Sword_Blessing_5",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteSwordAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_HonedEcho",
	},
	SwornHammer_Sword_Hurricane = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Sword_Blessing_4",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteSwordAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_Hurricane",
	},
	SwornHammer_Sword_LongSword = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Sword_Blessing_5",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteSwordAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "VigilanteSwordSlash1", ProjectileProperty = "DamageRadius", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteSwordSlash1", ProjectileProperty = "Scale", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteSwordSlash2", ProjectileProperty = "DamageRadius", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteSwordSlash2", ProjectileProperty = "Scale", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteSwordSlash3", ProjectileProperty = "DamageRadius", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteSwordSlash3", ProjectileProperty = "Scale", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteSwordHeavyCleave", ProjectileProperty = "DamageRadius", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteSwordHeavyCleave", ProjectileProperty = "Scale", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 1.15, SourceIsMultiplier = true },
	},
	SwornHammer_Sword_Magnesis = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Sword_Blessing_10",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteSwordAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "VigilanteSwordSpin", ProjectileProperty = "DamageRadius", ChangeValue = 1.25, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteSwordSpin", ProjectileProperty = "Scale", ChangeValue = 1.25, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteSwordSpinCharged", ProjectileProperty = "DamageRadius", ChangeValue = 1.25, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteSwordSpinCharged", ProjectileProperty = "Scale", ChangeValue = 1.25, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 1.3, SourceIsMultiplier = true },
		SwornHammerTag = "OnWeaponFired_MagnesisPull",
	},
	SwornHammer_Sword_VengefulBlade = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Sword_Blessing_2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteSwordAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_VengefulBlade",
	},
	SwornHammer_Sword_Whirlpool = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Sword_Blessing_1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteSwordAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornSpecial", WeaponProperty = "Cooldown", ChangeValue = 0.75, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornSpecial2", WeaponProperty = "Cooldown", ChangeValue = 0.75, ChangeType = "Multiply", ExcludeLinked = true },
		},
	},
	SwornHammer_Bow_DeepQuiver = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Bow_Blessing_10",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBowAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_DeepQuiver",
	},
	SwornHammer_Bow_FocusFire = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Bow_Blessing_3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBowAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2", "WeaponSwornAnywhereSpecial" }, ValidBaseDamageAddition = 10 },
	},
	SwornHammer_Bow_HeavyDraw = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Bow_Blessing_7",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBowAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornBow", WeaponProperty = "ChargeTime", ChangeValue = 1.25, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn5", WeaponProperty = "ChargeTime", ChangeValue = 1.25, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornBow", "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 1.5, SourceIsMultiplier = true },
	},
	SwornHammer_Bow_HomingVolley = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Bow_Blessing_2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBowAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "VigilanteBowBomb", ProjectileProperty = "DamageRadius", ChangeValue = 1.25, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteBowVolleyBomb", ProjectileProperty = "DamageRadius", ChangeValue = 1.25, ChangeType = "Multiply", ExcludeLinked = true },
		},
	},
	SwornHammer_Bow_RainOfArrows = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Bow_Blessing_1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBowAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_RainOfArrows",
	},
	SwornHammer_Bow_RapidFire = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Bow_Blessing_4",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBowAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornBow", WeaponProperty = "ChargeTime", ChangeValue = 0.67, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn", WeaponProperty = "ChargeTime", ChangeValue = 0.67, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperty = "ChargeTime", ChangeValue = 0.67, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn5", WeaponProperty = "ChargeTime", ChangeValue = 0.67, ChangeType = "Multiply", ExcludeLinked = true },
		},
	},
	SwornHammer_Bow_Skyfall = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Bow_Blessing_6",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBowAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornAnywhereSpecial", WeaponProperties = { ChargeTime = 0.77, Cooldown = 0.77 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornSpecial", WeaponProperties = { ChargeTime = 0.77, Cooldown = 0.77 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornSpecial2", WeaponProperties = { ChargeTime = 0.77, Cooldown = 0.77 }, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2", "WeaponSwornAnywhereSpecial" }, BaseValue = 1.3, SourceIsMultiplier = true },
	},
	SwornHammer_Bow_Sniper = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Bow_Blessing_5",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBowAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_Sniper",
	},
	SwornHammer_Bow_SteadyHand = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Bow_Blessing_9",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBowAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "VigilanteBowArrow", ProjectileProperty = "Range", ChangeValue = 1.35, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteBowChargedArrow", ProjectileProperty = "Range", ChangeValue = 1.35, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornBow", WeaponProperty = "ChargeTime", ChangeValue = 0.8, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn", WeaponProperty = "ChargeTime", ChangeValue = 0.8, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn5", WeaponProperty = "ChargeTime", ChangeValue = 0.8, ChangeType = "Multiply", ExcludeLinked = true },
		},
	},
	SwornHammer_Bow_TripleShot = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Bow_Blessing_8",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBowAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornBow", WeaponProperties = { NumProjectiles = 3, ProjectileOffsetStart = "CENTER", ProjectileAngleOffset = math.rad(15) }, ExcludeLinked = true },
			{ WeaponName = "WeaponSworn", WeaponProperties = { NumProjectiles = 3, ProjectileOffsetStart = "CENTER", ProjectileAngleOffset = math.rad(15) }, ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperties = { NumProjectiles = 3, ProjectileOffsetStart = "CENTER", ProjectileAngleOffset = math.rad(15) }, ExcludeLinked = true },
			{ WeaponName = "WeaponSworn5", WeaponProperties = { NumProjectiles = 3, ProjectileOffsetStart = "CENTER", ProjectileAngleOffset = math.rad(15) }, ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornBow", "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 0.7, SourceIsMultiplier = true },
	},
	SwornHammer_BoStaff_AboveItAll = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_BoStaff_Blessing_3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBoStaffAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_AboveItAllInvuln",
	},
	SwornHammer_BoStaff_CoiledSerpent = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_BoStaff_Blessing_6",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBoStaffAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn5" }, BaseValue = 1.35, SourceIsMultiplier = true },
		SwornHammerTag = "OnWeaponFired_CoiledSerpentLunge",
	},
	SwornHammer_BoStaff_CoursingRiver = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_BoStaff_Blessing_Gen2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBoStaffAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ UnitProperty = "Speed", ChangeValue = 1.20, ChangeType = "Multiply" },
		},
		SwornHammerTag = "CalculateDamageMultipliers_CoursingRiver",
	},
	SwornHammer_BoStaff_FivefoldStrike = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_BoStaff_Blessing_4",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBoStaffAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_FivefoldStrike",
	},
	SwornHammer_BoStaff_HeavyImpact = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_BoStaff_Blessing_1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBoStaffAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "VigilanteBoStaffHeavySlam", ProjectileProperty = "ImpactVelocity", ChangeValue = 650, ChangeType = "Add", ExcludeLinked = true },
			{ ProjectileName = "VigilanteBoStaffChargedSlam", ProjectileProperty = "ImpactVelocity", ChangeValue = 650, ChangeType = "Add", ExcludeLinked = true },
		},
		SwornHammerTag = "OnCollisionReaction_WallSlam",
	},
	SwornHammer_BoStaff_HelmSplitter = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_BoStaff_Blessing_2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBoStaffAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_HelmSplitter",
	},
	SwornHammer_BoStaff_LightImpact = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_BoStaff_Blessing_Gen1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBoStaffAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "VigilanteBoStaffStrike1", ProjectileProperty = "ImpactVelocity", ChangeValue = 420, ChangeType = "Add", ExcludeLinked = true },
			{ ProjectileName = "VigilanteBoStaffStrike2", ProjectileProperty = "ImpactVelocity", ChangeValue = 420, ChangeType = "Add", ExcludeLinked = true },
			{ ProjectileName = "VigilanteBoStaffFlurry", ProjectileProperty = "ImpactVelocity", ChangeValue = 420, ChangeType = "Add", ExcludeLinked = true },
			{ ProjectileName = "VigilanteBoStaffFinisher", ProjectileProperty = "ImpactVelocity", ChangeValue = 420, ChangeType = "Add", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 1.25, SourceIsMultiplier = true },
	},
	SwornHammer_BoStaff_RegeneratingStrike = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_BoStaff_Blessing_Gen3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBoStaffAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "DamageEnemy_RegeneratingStrikeMana",
	},
	SwornHammer_BoStaff_RisingTide = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_BoStaff_Blessing_8",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBoStaffAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "VigilanteBoStaffStrike1", ProjectileProperty = "DamageRadius", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteBoStaffStrike1", ProjectileProperty = "Scale", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteBoStaffStrike2", ProjectileProperty = "DamageRadius", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteBoStaffStrike2", ProjectileProperty = "Scale", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteBoStaffFlurry", ProjectileProperty = "DamageRadius", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteBoStaffFlurry", ProjectileProperty = "Scale", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteBoStaffFinisher", ProjectileProperty = "DamageRadius", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteBoStaffFinisher", ProjectileProperty = "Scale", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
		},
	},
	SwornHammer_BoStaff_UnendingTorrent = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_BoStaff_Blessing_7",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteBoStaffAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_UnendingTorrent",
	},
	SwornHammer_Chakrams_BladedGarb = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chakram_Blessing_1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteChakramsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornSpecial", WeaponProperty = "Cooldown", ChangeValue = 0.85, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornSpecial2", WeaponProperty = "Cooldown", ChangeValue = 0.85, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 1.25, SourceIsMultiplier = true },
	},
	SwornHammer_Chakrams_GreatRazors = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chakram_Blessing_2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteChakramsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "VigilanteChakramThrow", ProjectileProperty = "Scale", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteChakramHeavy", ProjectileProperty = "Scale", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 1.3, SourceIsMultiplier = true },
	},
	SwornHammer_Chakrams_Pirouette = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chakram_Blessing_4",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteChakramsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_Pirouette",
	},
	SwornHammer_Chakrams_RazorDance = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chakram_Blessing_3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteChakramsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ UnitProperty = "Speed", ChangeValue = 1.50, ChangeType = "Multiply" },
		},
		SwornHammerTag = "OnWeaponFired_RazorDance",
	},
	SwornHammer_Chakrams_RazorVortex = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chakram_Blessing_5",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteChakramsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "VigilanteChakramSpin", ProjectileProperty = "DamageRadius", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteChakramSpin", ProjectileProperty = "Scale", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 1.3, SourceIsMultiplier = true },
	},
	SwornHammer_Chakrams_ReboundingBlades = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chakram_Blessing_10",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteChakramsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_ReboundingBlades",
	},
	SwornHammer_Chakrams_SerratedReturn = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chakram_Blessing_6",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteChakramsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_SerratedReturn",
	},
	SwornHammer_Chakrams_SpareBlade = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chakram_Blessing_7",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteChakramsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_SpareBlade",
	},
	SwornHammer_Chakrams_Streamline = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chakram_Blessing_9",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteChakramsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "VigilanteChakramThrow", ProjectileProperty = "Range", ChangeValue = 1.4, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteChakramHeavy", ProjectileProperty = "Range", ChangeValue = 1.4, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteChakramThrow", ProjectileProperty = "Speed", ChangeValue = 1.4, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "VigilanteChakramHeavy", ProjectileProperty = "Speed", ChangeValue = 1.4, ChangeType = "Multiply", ExcludeLinked = true },
		},
	},
	SwornHammer_Chakrams_WhirlingSteel = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Chakram_Blessing_8",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "DaggerVigilanteChakramsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_WhirlingSteel",
	},
}
