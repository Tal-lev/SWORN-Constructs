---@meta _
---@diagnostic disable: lowercase-global

local projFile = rom.path.combine(rom.paths.Content(), "Game", "Projectiles", "PlayerProjectiles.sjson")
sjson.hook(projFile, function(data)
	local projectiles = {
		-- Magic Staff: Cube projectile that detonates into square ground patterns
		{
			Name = "MonkStaffCubeProjectile",
			InheritFrom = "ProjectileStaffBall",
			Type = "STRAIGHT",
			StartDelay = 0.0,
			Speed = 1300,
			Range = 750,
			Damage = 35,
			DamageRadius = 210,
			DamageRadiusScaleY = 0.6,
			UnlimitedUnitPenetration = false,
			DetonateAtVictimLocation = false,
			UseRadialImpact = true,
			DetonateFx = "MonkStaffCubeDetonateFx",
			DetonateSound = "/SFX/Player Sounds/StaffRangedDetonateLarge",
			Thing = {
				Graphic = "MonkStaffCubeProjectileFx",
				OffsetZ = 65,
				RotateGeometry = false,
			},
		},
		{
			Name = "MonkStaffCubeChargedProjectile",
			InheritFrom = "MonkStaffCubeProjectile",
			Damage = 85,
			DamageRadius = 340,
			Range = 850,
			Speed = 1500,
			Thing = {
				Graphic = "MonkStaffCubeChargedProjectileFx",
				OffsetZ = 65,
				RotateGeometry = false,
			},
		},
		-- Magic Staff Special: Erupts at player's location, scaling up via ChargeWeaponStages
		{
			Name = "MonkStaffSpecialNova",
			InheritFrom = "ProjectileStaffBallCharged",
			Type = "STRAIGHT",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 40,
			DamageRadius = 220,
			DamageRadiusScaleY = 0.6,
			UnlimitedUnitPenetration = true,
			DetonateAtVictimLocation = false,
			UseRadialImpact = true,
			DetonateFx = "MonkStaffSpecialDetonateFx",
			DetonateSound = "/SFX/Player Sounds/StaffRangedDetonateLarge",
			Thing = {
				Graphic = "null",
				OffsetZ = 0,
			},
		},
		{
			Name = "MonkStaffSpecialNovaStage1",
			InheritFrom = "MonkStaffSpecialNova",
			Damage = 75,
			DamageRadius = 330,
			DetonateFx = "MonkStaffSpecialDetonateFxStage1",
		},
		{
			Name = "MonkStaffSpecialNovaStage2",
			InheritFrom = "MonkStaffSpecialNova",
			Damage = 120,
			DamageRadius = 450,
			DetonateFx = "MonkStaffSpecialDetonateFxStage2",
		},

		-- Tome: Homing arcane rune bolts
		{
			Name = "MonkTomeBolt",
			InheritFrom = "ProjectileStaffBolt",
			Speed = 1800,
			Acceleration = 0,
			Range = 900,
			Damage = 28,
			DamageRadius = 120,
			DamageRadiusScaleY = 0.6,
			DetonateFx = "MonkTomeDetonateFx",
			Thing = {
				Graphic = "MonkTomeBoltFx",
				OffsetZ = 65,
				RotateGeometry = true,
			},
		},
		{
			Name = "MonkTomeChargedBlast",
			InheritFrom = "MonkTomeBolt",
			Damage = 75,
			DamageRadius = 260,
			Speed = 2400,
			DetonateFx = "MonkTomeDetonateFx",
			Thing = {
				Graphic = "MonkTomeBoltFx",
				OffsetZ = 65,
				RotateGeometry = true,
			},
		},

		-- Chimes: Resonant sonic waves & expanding rings
		{
			Name = "MonkChimesWave",
			InheritFrom = "ProjectileStaffSwing1",
			Speed = 1400,
			Range = 600,
			Damage = 32,
			DamageRadius = 220,
			DamageRadiusScaleY = 0.6,
			UnlimitedUnitPenetration = true,
			UseRadialImpact = true,
			DetonateFx = "MonkChimesDetonateFx",
			Thing = {
				Graphic = "MonkChimesNoteFx",
				OffsetZ = 60,
				RotateGeometry = true,
			},
		},
		{
			Name = "MonkChimesResonanceNova",
			InheritFrom = "ProjectileStaffBallCharged",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 90,
			DamageRadius = 350,
			DamageRadiusScaleY = 0.6,
			UseRadialImpact = true,
			DetonateFx = "MonkChimesDetonateFx",
			Thing = {
				Graphic = "MonkChimesRingFx",
				OffsetZ = 0,
			},
		},

		-- Mace: 3-hit combo (2 wide swings + ground-cracking slam) & Thunder line specials
		{
			Name = "MonkMaceSwing1",
			InheritFrom = "ProjectileStaffSwing1",
			Speed = 2200,
			Range = 240,
			Damage = 45,
			DamageRadius = 180,
			DamageRadiusScaleY = 0.6,
			UseRadialImpact = true,
			DetonateFx = "null",
			Thing = {
				Graphic = "MonkMaceSwing1Fx",
				OffsetZ = 55,
				RotateGeometry = true,
			},
		},
		{
			Name = "MonkMaceSwing2",
			InheritFrom = "MonkMaceSwing1",
			Damage = 50,
			Thing = {
				Graphic = "MonkMaceSwing2Fx",
				OffsetZ = 55,
				RotateGeometry = true,
			},
		},
		{
			Name = "MonkMaceSwing3Slam",
			InheritFrom = "ProjectileStaffSwing3",
			Speed = 0,
			Range = 0,
			Fuse = 0.05,
			Damage = 85,
			DamageRadius = 240,
			DamageRadiusScaleY = 0.6,
			UseRadialImpact = true,
			DetonateFx = "MonkMaceSwing3SlamFx",
			Thing = {
				Graphic = "null",
			},
		},
		{
			Name = "MonkMaceHeavySlam",
			InheritFrom = "MonkMaceSwing3Slam",
			Damage = 135,
			DamageRadius = 340,
			DetonateFx = "MonkMaceThunderExplosionFx",
		},
		{
			Name = "MonkMaceSpecialThunderLine",
			InheritFrom = "1_BaseDamagingProjectile",
			Type = "STRAIGHT",
			Speed = 1600,
			Range = 640,
			Damage = 55,
			DamageRadius = 175,
			DamageRadiusScaleY = 0.6,
			CheckUnitImpact = false,
			CheckObstacleImpact = false,
			UseRadialImpact = true,
			MultiDetonate = true,
			FuseStart = 0.06,
			Fuse = 0.12,
			TotalFuse = 0.42,
			DetonateFx = "MonkMaceThunderExplosionFx",
			DetonateSound = "/SFX/Player Sounds/ZeusLightningImpact",
			Thing = {
				Graphic = "null",
			},
		},
		{
			Name = "MonkMaceOmegaSpecialThunderLine",
			InheritFrom = "MonkMaceSpecialThunderLine",
			Speed = 1650,
			Range = 1100,
			Damage = 95,
			DamageRadius = 260,
			FuseStart = 0.05,
			Fuse = 0.10,
			TotalFuse = 0.62,
			DetonateFx = "MonkMaceOmegaThunderExplosionFx",
		},
	}

	for _, proj in ipairs(projectiles) do
		table.insert(data.Projectiles, proj)
	end
end)
