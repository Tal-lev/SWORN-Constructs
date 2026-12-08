---@meta _
---@diagnostic disable: lowercase-global

local projFile = rom.path.combine(rom.paths.Content(), "Game", "Projectiles", "PlayerProjectiles.sjson")
sjson.hook(projFile, function(data)
	local projectiles = {
		-- Arcane Orb: rapid homing arcane bolts + piercing pulse + nova & orbiting focus wisps
		{
			Name = "SpecterOrbBolt",
			InheritFrom = "ProjectileTorchBall",
			Damage = 38,
			Speed = 1450,
			Range = 2000,
			TotalFuse = 0.85,
			DetonateFx = "SpecterOrbImpactFx",
			Thing = {
				Graphic = "SpecterOrbProjFx",
				OffsetZ = 60,
				RotateGeometry = true,
			},
		},
		{
			Name = "SpecterOrbPulse",
			InheritFrom = "ProjectileTorchWave",
			Damage = 95,
			DamageRadius = 210,
			Speed = 1850,
			MaxPierces = 10,
			DetonateFx = "SpecterOrbNovaFx",
			Thing = {
				Graphic = "SpecterOrbPulseFx",
				OffsetZ = 60,
				RotateGeometry = true,
			},
		},
		{
			Name = "SpecterOrbNova",
			InheritFrom = "1_BaseDamagingProjectile",
			Type = "INSTANT",
			Fuse = 0.01,
			Range = 0,
			Damage = 70,
			DamageRadius = 290,
			DamageRadiusScaleY = 0.6,
			UseRadialImpact = true,
			DetonateFx = "SpecterOrbNovaFx",
			Thing = {
				Graphic = "null",
			},
		},
		{
			Name = "SpecterOrbOrbitEx",
			InheritFrom = "ProjectileTorchOrbitEx",
			Damage = 55,
			DetonateFx = "SpecterOrbImpactFx",
			Thing = {
				Graphic = "SpecterOrbProjFx",
				OffsetZ = 60,
				RotateGeometry = true,
			},
		},

		-- Spectral Claws: rapid melee slashes + piercing dash lunge + radial heavy burst
		{
			Name = "SpecterClawSlash",
			InheritFrom = "1_BaseDamagingProjectile",
			Type = "INSTANT",
			Fuse = 0.01,
			Range = 0,
			Damage = 35,
			DamageRadius = 200,
			DamageRadiusScaleY = 0.65,
			UseRadialImpact = true,
			DetonateFx = "null",
			Thing = {
				Graphic = "SpecterClawSlashFx",
				OffsetZ = 60,
				RotateGeometry = true,
			},
		},
		{
			Name = "SpecterClawLunge",
			InheritFrom = "1_BaseDamagingProjectile",
			Type = "STRAIGHT",
			Range = 550,
			Speed = 2400,
			MaxPierces = 12,
			Damage = 85,
			DamageRadius = 170,
			DamageRadiusScaleY = 0.65,
			ImpactVelocity = 350,
			DetonateFx = "SpecterClawImpactFx",
			Thing = {
				Graphic = "SpecterClawLungeFx",
				OffsetZ = 60,
				RotateGeometry = true,
			},
		},
		{
			Name = "SpecterClawBurst",
			InheritFrom = "1_BaseDamagingProjectile",
			Type = "INSTANT",
			Fuse = 0.01,
			Range = 0,
			Damage = 75,
			DamageRadius = 280,
			DamageRadiusScaleY = 0.62,
			UseRadialImpact = true,
			ImpactVelocity = 400,
			DetonateFx = "SpecterClawBurstFx",
			Thing = {
				Graphic = "null",
			},
		},
		{
			Name = "SpecterClawBurstEx",
			InheritFrom = "SpecterClawBurst",
			Damage = 155,
			DamageRadius = 390,
			ImpactVelocity = 650,
			DetonateFx = "SpecterClawBurstExFx",
		},

		-- Spirit Scythe: wide reaping slashes + crescent wave + execute slam
		{
			Name = "SpecterScytheSlash",
			InheritFrom = "1_BaseDamagingProjectile",
			Type = "INSTANT",
			Fuse = 0.01,
			Range = 0,
			Damage = 65,
			DamageRadius = 285,
			DamageRadiusScaleY = 0.62,
			UseRadialImpact = true,
			DetonateFx = "null",
			Thing = {
				Graphic = "SpecterScytheSlashFx",
				OffsetZ = 60,
				RotateGeometry = true,
			},
		},
		{
			Name = "SpecterScytheWave",
			InheritFrom = "1_BaseDamagingProjectile",
			Type = "STRAIGHT",
			Range = 850,
			Speed = 1950,
			MaxPierces = 15,
			Damage = 115,
			DamageRadius = 220,
			DamageRadiusScaleY = 0.65,
			ImpactVelocity = 400,
			DetonateFx = "SpecterScytheImpactFx",
			Thing = {
				Graphic = "SpecterScytheWaveFx",
				OffsetZ = 60,
				RotateGeometry = true,
			},
		},
		{
			Name = "SpecterScytheExecute",
			InheritFrom = "1_BaseDamagingProjectile",
			Type = "INSTANT",
			Fuse = 0.12,
			Range = 0,
			Damage = 135,
			DamageRadius = 330,
			DamageRadiusScaleY = 0.6,
			UseRadialImpact = true,
			ImpactVelocity = 550,
			DetonateFx = "SpecterScytheExecuteFx",
			Thing = {
				Graphic = "null",
			},
		},
		{
			Name = "SpecterScytheExecuteEx",
			InheritFrom = "SpecterScytheExecute",
			Fuse = 0.05,
			Damage = 195,
			DamageRadius = 420,
			ImpactVelocity = 750,
			DetonateFx = "SpecterScytheExecuteExFx",
		},

		-- Arcane Blades: piercing thrown blades + multi-blade fan + orbiting Blade Storm
		{
			Name = "SpecterBladeThrow",
			InheritFrom = "1_BaseDamagingProjectile",
			Type = "STRAIGHT",
			Range = 1050,
			Speed = 2300,
			MaxPierces = 2,
			Damage = 36,
			DamageRadius = 85,
			DamageRadiusScaleY = 0.7,
			ImpactVelocity = 200,
			DetonateFx = "SpecterBladeImpactFx",
			Thing = {
				Graphic = "SpecterArcaneBladeFx",
				OffsetZ = 60,
				RotateGeometry = true,
			},
		},
		{
			Name = "SpecterBladeFan",
			InheritFrom = "SpecterBladeThrow",
			MaxPierces = 6,
			Damage = 58,
			DamageRadius = 110,
		},
		{
			Name = "SpecterBladeStorm",
			InheritFrom = "ProjectileTorchOrbit",
			Damage = 35,
			Speed = 1350,
			Range = 290,
			DetonateFx = "SpecterBladeImpactFx",
			Thing = {
				Graphic = "SpecterArcaneBladeFx",
				OffsetZ = 60,
				RotateGeometry = true,
			},
		},
		{
			Name = "SpecterBladeStormEx",
			InheritFrom = "ProjectileTorchOrbitEx",
			Damage = 52,
			Speed = 320,
			Range = 540,
			Fuse = 5.5,
			DetonateFx = "SpecterBladeImpactFx",
			Thing = {
				Graphic = "SpecterArcaneBladeFx",
				OffsetZ = 60,
				RotateGeometry = true,
			},
		},
	}

	for _, proj in ipairs(projectiles) do
		table.insert(data.Projectiles, proj)
	end
end)
