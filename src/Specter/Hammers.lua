---@meta _
---@diagnostic disable: lowercase-global

-- Specter SWORN Weapon Hammers (47 traits)
return {
	SwornHammer_ArcaneOrb_ArcaneBombardment = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Orb_Blessing_3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneOrbAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 0.75, SourceIsMultiplier = true },
		SwornHammerTag = "OnWeaponFired_ArcaneBombardment",
	},
	SwornHammer_ArcaneOrb_ArcaneChaos = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Orb_Blessing_1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneOrbAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSworn", WeaponProperties = { NumProjectiles = 5, ProjectileAngleStartOffset = -0.52, ProjectileAngleOffset = 0.26 }, ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperties = { NumProjectiles = 5, ProjectileAngleStartOffset = -0.52, ProjectileAngleOffset = 0.26 }, ExcludeLinked = true },
			{ WeaponName = "WeaponSwornDash", WeaponProperties = { NumProjectiles = 5, ProjectileAngleStartOffset = -0.52, ProjectileAngleOffset = 0.26 }, ExcludeLinked = true },
		},
	},
	SwornHammer_ArcaneOrb_AstralLensing = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Orb_Blessing_7",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneOrbAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSworn", WeaponProperties = { ProjectileAngleStartOffset = -0.12, ProjectileAngleOffset = 0.12 }, ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperties = { ProjectileAngleStartOffset = -0.12, ProjectileAngleOffset = 0.12 }, ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, ValidBaseDamageAddition = 4 },
	},
	SwornHammer_ArcaneOrb_GravityWell = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Orb_Blessing_6",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneOrbAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 1.3, SourceIsMultiplier = true },
		SwornHammerTag = "OnWeaponFired_GravityWell",
	},
	SwornHammer_ArcaneOrb_HomingBolts = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Orb_Blessing_1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneOrbAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 1.2, SourceIsMultiplier = true },
		SwornHammerTag = "OnWeaponFired_HomingBolts",
	},
	SwornHammer_ArcaneOrb_OverflowingBolts = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Orb_Blessing_Gen1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneOrbAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSworn", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornDash", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
		},
	},
	SwornHammer_ArcaneOrb_PlentifulBolts = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Orb_Blessing_4",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneOrbAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSworn", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornDash", WeaponProperty = "NumProjectiles", ChangeValue = 1, ChangeType = "Add", ExcludeLinked = true },
		},
	},
	SwornHammer_ArcaneOrb_ScatterBolts = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Orb_Blessing_2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneOrbAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_ScatterBolts",
	},
	SwornHammer_ArcaneOrb_SoaringBolts = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Orb_Blessing_5",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneOrbAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "SpecterOrbBolt", ProjectileProperty = "Range", ChangeValue = 1.3, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "SpecterOrbPulse", ProjectileProperty = "Range", ChangeValue = 1.3, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, ValidBaseDamageAddition = 4 },
	},
	SwornHammer_ArcaneOrb_Supernova = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Orb_Blessing_Gen2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneOrbAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "SpecterOrbNova", ProjectileProperty = "DamageRadius", ChangeValue = 1.3, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "SpecterOrbNova", ProjectileProperty = "Scale", ChangeValue = 1.3, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 1.15, SourceIsMultiplier = true },
	},
	SwornHammer_ArcaneOrb_UnstableEnergy = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Orb_Blessing_Gen3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneOrbAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "SpecterOrbNova", ProjectileProperty = "Speed", ChangeValue = 1.4, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornSpecial", WeaponProperty = "Cooldown", ChangeValue = 0.8, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornSpecial2", WeaponProperty = "Cooldown", ChangeValue = 0.8, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 1.1, SourceIsMultiplier = true },
	},
	SwornHammer_Scythe_DeathSower = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Scythe_Blessing_8",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterScytheAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "DamageEnemy_SowStacks",
	},
	SwornHammer_Scythe_DeathlyCaster = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Scythe_Blessing_3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterScytheAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_DeathlyCaster",
	},
	SwornHammer_Scythe_EnergyDrain = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Scythe_Blessing_6",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterScytheAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "Kill_EnergyDrain",
	},
	SwornHammer_Scythe_Feed = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Scythe_Blessing_7",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterScytheAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "Kill_FeedHeal",
	},
	SwornHammer_Scythe_Harvest = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Scythe_Blessing_Gen1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterScytheAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "Kill_Harvest",
	},
	SwornHammer_Scythe_KillingTime = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Scythe_Blessing_9",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterScytheAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "StartRoom_KillingTime",
	},
	SwornHammer_Scythe_Malice = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Scythe_Blessing_1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterScytheAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "Kill_MaliceSpeed",
	},
	SwornHammer_Scythe_RazorsEdge = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Scythe_Blessing_10",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterScytheAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_RazorsEdge",
	},
	SwornHammer_Scythe_Reaper = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Scythe_Blessing_2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterScytheAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_Reaper",
	},
	SwornHammer_Scythe_SerratedEdge = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Scythe_Blessing_2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterScytheAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 1.25, SourceIsMultiplier = true },
	},
	SwornHammer_Scythe_SwiftDeath = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Scythe_Blessing_4",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterScytheAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ UnitProperty = "Speed", ChangeValue = 1.25, ChangeType = "Multiply" },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 1.2, SourceIsMultiplier = true },
	},
	SwornHammer_ArcaneBlade_AdeptChanneler = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_5",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_AdeptChanneler",
	},
	SwornHammer_ArcaneBlade_ArcaneRecall = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_5",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_ArcaneRecall",
	},
	SwornHammer_ArcaneBlade_BladeMass = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_7",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "SpecterBladeStorm", ProjectileProperty = "DamageRadius", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "SpecterBladeStorm", ProjectileProperty = "Scale", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "SpecterBladeStormEx", ProjectileProperty = "DamageRadius", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "SpecterBladeStormEx", ProjectileProperty = "Scale", ChangeValue = 1.5, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 1.3, SourceIsMultiplier = true },
	},
	SwornHammer_ArcaneBlade_BladeTorrent = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_9",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornSpecial", WeaponProperties = { ChargeTime = 0.67, Cooldown = 0.67 }, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornSpecial2", WeaponProperties = { ChargeTime = 0.67, Cooldown = 0.67 }, ChangeType = "Multiply", ExcludeLinked = true },
		},
	},
	SwornHammer_ArcaneBlade_Creation = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_Creation",
	},
	SwornHammer_ArcaneBlade_DeadlyDuo = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_4",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, ValidBaseDamageAddition = 4 },
		SwornHammerTag = "OnWeaponFired_ExtraBlades",
	},
	SwornHammer_ArcaneBlade_EmbeddingStrikes = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_Gen1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "SpecterBladeThrow", ProjectileProperty = "UnlimitedUnitPenetration", ChangeValue = false, ChangeType = "Absolute", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 1.45, SourceIsMultiplier = true },
	},
	SwornHammer_ArcaneBlade_KnifeStorm = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSworn", WeaponProperty = "Cooldown", ChangeValue = 0.85, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn2", WeaponProperty = "Cooldown", ChangeValue = 0.85, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn3", WeaponProperty = "Cooldown", ChangeValue = 0.85, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn4", WeaponProperty = "Cooldown", ChangeValue = 0.85, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSworn5", WeaponProperty = "Cooldown", ChangeValue = 0.85, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornDash", WeaponProperty = "Cooldown", ChangeValue = 0.85, ChangeType = "Multiply", ExcludeLinked = true },
		},
		SwornHammerTag = "OnWeaponFired_ExtraBlades",
	},
	SwornHammer_ArcaneBlade_ManaForce = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageAdditions_ManaForce",
	},
	SwornHammer_ArcaneBlade_MysticSmash = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_Gen1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_MysticSmash",
	},
	SwornHammer_ArcaneBlade_SpellWeaver = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_8",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_SpellWeaver",
	},
	SwornHammer_ArcaneBlade_TripleFinale = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_10",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "OnWeaponFired_TripleFinale",
	},
	SwornHammer_ArcaneBlade_Unencumbered = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_6",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageAdditions_Unencumbered",
	},
	SwornHammer_ArcaneBlade_WeavingSlashes = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Daggers_Blessing_3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterArcaneBladeAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 0.75, SourceIsMultiplier = true },
		SwornHammerTag = "OnWeaponFired_WeavingSlashes",
	},
	SwornHammer_Claws_Berserker = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Claws_Blessing_1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterClawsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_Berserker",
	},
	SwornHammer_Claws_DeathLust = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Claws_Blessing_5",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterClawsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "Kill_DeathLust",
	},
	SwornHammer_Claws_DemonicPull = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Claws_Blessing_8",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterClawsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 1.35, SourceIsMultiplier = true },
		SwornHammerTag = "DamageEnemy_DemonicPull",
	},
	SwornHammer_Claws_DemonicReach = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Claws_Blessing_6",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterClawsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "SpecterClawSlash", ProjectileProperty = "DamageRadius", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "SpecterClawSlash", ProjectileProperty = "Scale", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "SpecterClawLunge", ProjectileProperty = "DamageRadius", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "SpecterClawLunge", ProjectileProperty = "Scale", ChangeValue = 1.2, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 1.2, SourceIsMultiplier = true },
	},
	SwornHammer_Claws_DemonicRitual = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Claws_Blessing_2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterClawsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "DamageEnemy_DemonicRitual",
	},
	SwornHammer_Claws_GreaterDevastation = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Claws_Blessing_7",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterClawsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ ProjectileName = "SpecterClawBurst", ProjectileProperty = "DamageRadius", ChangeValue = 1.4, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "SpecterClawBurst", ProjectileProperty = "Scale", ChangeValue = 1.4, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "SpecterClawBurstEx", ProjectileProperty = "DamageRadius", ChangeValue = 1.4, ChangeType = "Multiply", ExcludeLinked = true },
			{ ProjectileName = "SpecterClawBurstEx", ProjectileProperty = "Scale", ChangeValue = 1.4, ChangeType = "Multiply", ExcludeLinked = true },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSwornSpecial", "WeaponSwornSpecial2" }, BaseValue = 1.2, SourceIsMultiplier = true },
	},
	SwornHammer_Claws_LastingDevastation = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Claws_Blessing_3",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterClawsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "DamageEnemy_LastingDevastationBleed",
	},
	SwornHammer_Claws_OnTheProwl = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Claws_blessing_Gen2",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterClawsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornSpecial", WeaponProperty = "SelfVelocity", ChangeValue = 680, ChangeType = "Absolute", ExcludeLinked = true },
		},
	},
	SwornHammer_Claws_RapidDevastation = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Claws_Blessing_4",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterClawsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ WeaponName = "WeaponSwornSpecial", WeaponProperty = "Cooldown", ChangeValue = 0.75, ChangeType = "Multiply", ExcludeLinked = true },
			{ WeaponName = "WeaponSwornSpecial2", WeaponProperty = "Cooldown", ChangeValue = 0.75, ChangeType = "Multiply", ExcludeLinked = true },
		},
	},
	SwornHammer_Claws_SacrificialPower = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Claws_Blessing_9",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterClawsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		SwornHammerTag = "CalculateDamageMultipliers_SacrificialPower",
	},
	SwornHammer_Claws_SpeedDemon = {
		InheritFrom = { "WeaponTrait", "SwornHammerTrait" },
		Icon = "SwornHammerIcon_Claws_Blessing_Gen1",
		GameStateRequirements = {
			{ Path = { "CurrentRun", "Hero", "Weapons" }, HasAll = { "WeaponSworn" } },
			{ Path = { "CurrentRun", "Hero", "TraitDictionary" }, HasAny = { "TorchSpecterClawsAspect" } },
		},
		RarityLevels = { Common = { Multiplier = 1.0 }, Legendary = { Multiplier = 1.33 } },
		PropertyChanges = {
			{ UnitProperty = "Speed", ChangeValue = 1.25, ChangeType = "Multiply" },
		},
		AddOutgoingDamageModifiers = { ValidWeapons = { "WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSworn5", "WeaponSwornDash" }, BaseValue = 1.15, SourceIsMultiplier = true },
	},
}
