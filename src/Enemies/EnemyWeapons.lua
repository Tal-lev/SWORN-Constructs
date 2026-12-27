---@meta _
---@diagnostic disable: lowercase-global

function game.SwornAbyssalWatcherSpin(enemy, aiData, args)
	if not enemy or enemy.IsDead then
		return
	end
	local steps = (args and args.Steps) or 96
	local stepWait = (args and args.StepWait) or 0.04
	local stepAngle = (args and args.StepAngle) or 3.6
	local curAngle = game.GetAngle({ Id = enemy.ObjectId }) or 0
	for _ = 1, steps do
		game.wait(stepWait, enemy.AIThreadName)
		if not enemy or enemy.IsDead or not game.IsAlive({ Id = enemy.ObjectId }) then
			return
		end
		curAngle = curAngle + stepAngle
		game.SetAngle({ Id = enemy.ObjectId, Angle = curAngle })
	end
end

function game.SwornMortoadRetreatLeap(enemy, aiData, currentRun, args)
	if not enemy or enemy.IsDead or enemy.IsPolymorphed or not game.IsAlive({ Id = enemy.ObjectId }) then
		return
	end
	if not game.CanMove({ Id = enemy.ObjectId }) then
		return
	end

	local targetId = (aiData and aiData.TargetId) or (game.CurrentRun and game.CurrentRun.Hero and game.CurrentRun.Hero.ObjectId)
	if not targetId or targetId == 0 or not game.IsAlive({ Id = targetId }) then
		return
	end

	local curDistToPlayer = game.GetDistance({ Id = enemy.ObjectId, DestinationId = targetId })
	local minPlayerDist = (aiData and aiData.RetreatLeapMinDistance) or 460
	local maxSearchDist = (aiData and aiData.RetreatLeapDistance) or 1400
	local leapSpeed = (aiData and aiData.LeapSpeed) or 1650
	local chosenDestId = nil
	local destroyChosen = false

	-- 1. Prefer verified arena SpawnPoints that are open, reachable in LoS, and farther from the player
	local nearbyPoints = game.GetClosestIds({ Id = targetId, DestinationName = "SpawnPoints", Distance = maxSearchDist })
	if nearbyPoints ~= nil then
		local bestCandidates = {}
		local fallbackCandidates = {}
		for _, pointId in pairs(nearbyPoints) do
			if pointId ~= nil and game.IsAlive({ Id = pointId }) and not game.IsLocationBlocked({ Id = pointId }) then
				local distFromPlayer = game.GetDistance({ Id = targetId, DestinationId = pointId })
				local distFromEnemy = game.GetDistance({ Id = enemy.ObjectId, DestinationId = pointId })
				if distFromEnemy >= 220 and distFromEnemy <= 620 and distFromPlayer > curDistToPlayer + 80 then
					local hasLoS = game.HasLineOfSight({
						Id = enemy.ObjectId,
						DestinationId = pointId,
						StopsUnits = true,
						StopsProjectiles = false,
						CheckUnits = false,
						LineOfSightBuffer = 45,
						LineOfSightEndBuffer = 45,
					})
					if hasLoS then
						if distFromPlayer >= minPlayerDist then
							table.insert(bestCandidates, pointId)
						else
							table.insert(fallbackCandidates, pointId)
						end
					end
				end
			end
		end
		if #bestCandidates > 0 then
			chosenDestId = game.GetRandomValue(bestCandidates)
		elseif #fallbackCandidates > 0 then
			chosenDestId = game.GetRandomValue(fallbackCandidates)
		end
	end

	-- 2. Fallback: probe unobstructed retreat / lateral-escape vectors if no SpawnPoint matched
	if chosenDestId == nil then
		local awayAngle = game.GetAngleBetween({ Id = targetId, DestinationId = enemy.ObjectId })
		local angleOffsets = { 0, 35, -35, 70, -70, 105, -105, 135, -135 }
		local probeDistances = { 380, 260 }
		for _, dist in ipairs(probeDistances) do
			for _, degOffset in ipairs(angleOffsets) do
				local testAngle = awayAngle + degOffset
				local offset = game.CalcOffset(math.rad(testAngle), dist)
				local probeId = game.SpawnObstacle({
					Name = "InvisibleTarget",
					DestinationId = enemy.ObjectId,
					OffsetX = offset.X,
					OffsetY = offset.Y,
					Group = "Scripting",
				})
				if probeId ~= nil and probeId ~= 0 then
					local blocked = game.IsLocationBlocked({ Id = probeId })
					local hasLoS = (not blocked) and game.HasLineOfSight({
						Id = enemy.ObjectId,
						DestinationId = probeId,
						StopsUnits = true,
						StopsProjectiles = false,
						CheckUnits = false,
						LineOfSightBuffer = 45,
						LineOfSightEndBuffer = 45,
					})
					if hasLoS then
						chosenDestId = probeId
						destroyChosen = true
						break
					else
						game.Destroy({ Id = probeId })
					end
				end
			end
			if chosenDestId ~= nil then
				break
			end
		end
	end

	if chosenDestId == nil then
		-- Completely boxed in: force a mortar shot next instead of stalling
		enemy.ForcedNextWeapon = (aiData and aiData.FallbackWeapon) or "Sworn_MortoadMortar"
		return
	end

	local lockedTargetId = chosenDestId
	if not destroyChosen then
		lockedTargetId = game.SpawnObstacle({ Name = "InvisibleTarget", DestinationId = chosenDestId, Group = "Scripting" })
		destroyChosen = true
	end

	local immuneToForceReset = game.GetThingDataValue({ Id = enemy.ObjectId, Property = "ImmuneToForce" })
	game.SetThingProperty({ DestinationId = enemy.ObjectId, Property = "ImmuneToForce", Value = true })
	game.Stop({ Id = enemy.ObjectId })

	local hopAngle = game.GetAngleBetween({ Id = enemy.ObjectId, DestinationId = lockedTargetId })
	local hopDist = game.GetDistance({ Id = enemy.ObjectId, DestinationId = lockedTargetId })
	local travelTime = math.min(0.38, math.max(0.18, hopDist / leapSpeed))
	local arcHangTime = math.min(0.28, travelTime)

	game.AngleTowardTarget({ Id = enemy.ObjectId, DestinationId = lockedTargetId })
	game.CreateAnimation({ Name = "DustPuffB", DestinationId = enemy.ObjectId })
	if aiData and aiData.LeapAnimation ~= nil then
		game.SetAnimation({ DestinationId = enemy.ObjectId, Name = aiData.LeapAnimation })
	end
	game.ApplyForce({ Id = enemy.ObjectId, Angle = hopAngle, Speed = leapSpeed, SelfApplied = true })
	game.ApplyUpwardForce({ Id = enemy.ObjectId, HangTime = arcHangTime })

	game.wait(game.CalcEnemyWait(enemy, travelTime), enemy.AIThreadName)

	if enemy and not enemy.IsDead and game.IsAlive({ Id = enemy.ObjectId }) then
		game.Stop({ Id = enemy.ObjectId })
		game.CreateAnimation({ Name = "DustPuffB", DestinationId = enemy.ObjectId })
		if aiData and aiData.PostAttackAnimation ~= nil then
			game.SetAnimation({ DestinationId = enemy.ObjectId, Name = aiData.PostAttackAnimation })
		end
		game.AngleTowardTarget({ Id = enemy.ObjectId, DestinationId = targetId })
		game.SetThingProperty({ DestinationId = enemy.ObjectId, Property = "ImmuneToForce", Value = immuneToForceReset })
	end

	if destroyChosen and lockedTargetId ~= nil then
		game.Destroy({ Id = lockedTargetId })
	end
end

function game.SwornChargeRecordStart(enemy, aiData, currentRun, args)
	if not enemy or enemy.IsDead or not game.IsAlive({ Id = enemy.ObjectId }) then
		return
	end
	enemy.SwornChargeStartLoc = game.GetLocation({ Id = enemy.ObjectId })
	enemy.SwornChargeStartTime = game._worldTime or 0
	enemy.SwornChargeStartAngle = game.GetAngle({ Id = enemy.ObjectId }) or 0
	enemy.SwornChargeHitTarget = false
	enemy.SwornNeedsChargeReposition = false
end

function game.SwornChargeDetectWallHit(enemy, aiData, currentRun)
	if not enemy or enemy.IsDead or not game.IsAlive({ Id = enemy.ObjectId }) then
		return
	end
	if enemy.SwornChargeHitTarget then
		enemy.SwornConsecutiveWallCharges = 0
		enemy.SwornNeedsChargeReposition = false
		return
	end

	local startLoc = enemy.SwornChargeStartLoc
	local endLoc = game.GetLocation({ Id = enemy.ObjectId })
	local movedDist = 9999
	if startLoc and endLoc then
		local dx = endLoc.X - startLoc.X
		local dy = endLoc.Y - startLoc.Y
		movedDist = math.sqrt(dx * dx + dy * dy)
	end

	local elapsed = (game._worldTime or 0) - (enemy.SwornChargeStartTime or 0)
	local minTravel = (aiData and aiData.WallStuckMinTravel) or 180
	local fuseDur = aiData and aiData.ChargeFuseDuration

	local hitWall = false
	if fuseDur ~= nil and elapsed < (fuseDur * 0.72) then
		hitWall = true
	elseif movedDist < minTravel then
		hitWall = true
	else
		local targetId = (aiData and aiData.TargetId) or (currentRun and currentRun.Hero and currentRun.Hero.ObjectId)
		local checkAngle = enemy.SwornChargeStartAngle or game.GetAngle({ Id = enemy.ObjectId }) or 0
		local fwdOffset = game.CalcOffset(math.rad(checkAngle), 140)
		local probeId = game.SpawnObstacle({
			Name = "InvisibleTarget",
			DestinationId = enemy.ObjectId,
			OffsetX = fwdOffset.X,
			OffsetY = fwdOffset.Y,
			Group = "Scripting",
		})
		local wallAhead = false
		if probeId ~= nil and probeId ~= 0 then
			wallAhead = game.IsLocationBlocked({ Id = probeId }) or not game.HasLineOfSight({
				Id = enemy.ObjectId,
				DestinationId = probeId,
				StopsUnits = true,
				StopsProjectiles = false,
				CheckUnits = false,
				LineOfSightBuffer = 35,
				LineOfSightEndBuffer = 35,
			})
			game.Destroy({ Id = probeId })
		end
		local hasPlayerLoS = true
		if targetId ~= nil and targetId ~= 0 and game.IsAlive({ Id = targetId }) then
			hasPlayerLoS = game.HasLineOfSight({
				Id = enemy.ObjectId,
				DestinationId = targetId,
				StopsUnits = true,
				StopsProjectiles = false,
				CheckUnits = false,
				LineOfSightBuffer = 60,
				LineOfSightEndBuffer = 50,
			})
		end
		if wallAhead and not hasPlayerLoS then
			hitWall = true
		end
	end

	if hitWall then
		enemy.SwornConsecutiveWallCharges = (enemy.SwornConsecutiveWallCharges or 0) + 1
		if enemy.SwornConsecutiveWallCharges >= 2 then
			enemy.SwornNeedsChargeReposition = true
		end
	else
		enemy.SwornConsecutiveWallCharges = 0
		enemy.SwornNeedsChargeReposition = false
	end
end

function game.SwornChargeRepositionForAngle(enemy, aiData, currentRun)
	if not enemy or not enemy.SwornNeedsChargeReposition then
		return
	end
	enemy.SwornNeedsChargeReposition = false
	enemy.SwornConsecutiveWallCharges = 0

	if enemy.IsDead or enemy.IsPolymorphed or not game.IsAlive({ Id = enemy.ObjectId }) then
		return
	end
	if not game.CanMove({ Id = enemy.ObjectId }) then
		return
	end

	local targetId = (aiData and aiData.TargetId) or (currentRun and currentRun.Hero and currentRun.Hero.ObjectId)
	if not targetId or targetId == 0 or not game.IsAlive({ Id = targetId }) then
		return
	end

	local attackDist = (aiData and aiData.AttackDistance) or 650
	local idealDist = math.min(420, attackDist * 0.65)
	local toPlayerAngle = game.GetAngleBetween({ Id = enemy.ObjectId, DestinationId = targetId })

	local bestDestId = nil
	local bestTier = 99
	local bestScore = 1e9
	local tempProbes = {}

	local function evaluateCandidate(candId)
		if candId == nil or candId == 0 or not game.IsAlive({ Id = candId }) then
			return
		end
		if game.IsLocationBlocked({ Id = candId }) then
			return
		end
		local dEnemy = game.GetDistance({ Id = enemy.ObjectId, DestinationId = candId })
		local dPlayer = game.GetDistance({ Id = targetId, DestinationId = candId })
		if dEnemy < 160 or dEnemy > 700 or dPlayer < 170 or dPlayer > math.max(700, attackDist + 80) then
			return
		end
		local hasLoSToPlayer = game.HasLineOfSight({
			Id = candId,
			DestinationId = targetId,
			StopsUnits = true,
			StopsProjectiles = false,
			CheckUnits = false,
			LineOfSightBuffer = 65,
			LineOfSightEndBuffer = 55,
		})
		local hasLoSFromEnemy = game.HasLineOfSight({
			Id = enemy.ObjectId,
			DestinationId = candId,
			StopsUnits = true,
			StopsProjectiles = false,
			CheckUnits = false,
			LineOfSightBuffer = 45,
			LineOfSightEndBuffer = 45,
		})
		local tier = 99
		if hasLoSToPlayer and hasLoSFromEnemy and dPlayer <= attackDist then
			tier = 1
		elseif hasLoSToPlayer and dPlayer <= attackDist then
			tier = 2
		elseif hasLoSToPlayer then
			tier = 3
		elseif hasLoSFromEnemy then
			tier = 4
		else
			return
		end
		local score = math.abs(dPlayer - idealDist) + (dEnemy * 0.35)
		if tier < bestTier or (tier == bestTier and score < bestScore) then
			bestTier = tier
			bestScore = score
			bestDestId = candId
		end
	end

	-- 1. Check verified arena SpawnPoints for open flanking charge angles
	local nearbyPoints = game.GetClosestIds({ Id = targetId, DestinationName = "SpawnPoints", Distance = 1100 })
	if nearbyPoints ~= nil then
		for _, ptId in pairs(nearbyPoints) do
			evaluateCandidate(ptId)
		end
	end

	-- 2. Probe lateral / diagonal flank vectors around the enemy to step around pillars & corners
	local angleOffsets = { 75, -75, 105, -105, 50, -50, 135, -135, 180 }
	local probeDists = { 300, 440 }
	for _, dist in ipairs(probeDists) do
		for _, degOff in ipairs(angleOffsets) do
			local off = game.CalcOffset(math.rad(toPlayerAngle + degOff), dist)
			local probeId = game.SpawnObstacle({
				Name = "InvisibleTarget",
				DestinationId = enemy.ObjectId,
				OffsetX = off.X,
				OffsetY = off.Y,
				Group = "Scripting",
			})
			if probeId ~= nil and probeId ~= 0 then
				table.insert(tempProbes, probeId)
				evaluateCandidate(probeId)
			end
		end
	end

	local moveTargetId = nil
	if bestDestId ~= nil then
		moveTargetId = game.SpawnObstacle({ Name = "InvisibleTarget", DestinationId = bestDestId, Group = "Scripting" })
	end
	for _, pid in ipairs(tempProbes) do
		game.Destroy({ Id = pid })
	end

	if moveTargetId == nil or moveTargetId == 0 then
		return
	end

	game.Move({
		Id = enemy.ObjectId,
		DestinationId = moveTargetId,
		SuccessDistance = 55,
		LookAheadMultiplier = 2.0,
	})
	enemy.AINotifyName = "SwornChargeReposition_" .. enemy.ObjectId
	game.NotifyWithinDistance({
		Id = enemy.ObjectId,
		DestinationId = moveTargetId,
		Distance = 90,
		Notify = enemy.AINotifyName,
		Timeout = 1.6,
	})
	game.waitUntil(enemy.AINotifyName, enemy.AIThreadName)

	if enemy and not enemy.IsDead and game.IsAlive({ Id = enemy.ObjectId }) then
		game.Stop({ Id = enemy.ObjectId })
		if game.IsAlive({ Id = targetId }) then
			game.AngleTowardTarget({ Id = enemy.ObjectId, DestinationId = targetId })
		end
	end
	game.Destroy({ Id = moveTargetId })
end

local SwornWeaponSetData = {
	-- AxeThrower: throws spinning axe that passes through obstacles
	Sworn_AxeThrowerThrow = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_AxeThrowerAxe",
			BarrelLength = 90,
			PreAttackDuration = 0.55,
			PreAttackAnimationSpeed = 1.0,
			FireDuration = 0.45,
			PostAttackDuration = 1.0,
			PostAttackCooldownMin = 0.4,
			PostAttackCooldownMax = 0.9,
			AttackDistance = 750,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackAnimation = "Enemy_Sworn_AxeThrower_Idle",
			FireAnimation = "Enemy_Sworn_AxeThrower_Throw",
			PostAttackAnimation = "Enemy_Sworn_AxeThrower_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
			ExpireProjectilesOnHitStun = false,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless01/EmoteAttacking" },
			},
		},
	},

	Sworn_MajorAxeThrowerThrow = {
		InheritFrom = { "Sworn_AxeThrowerThrow" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorAxeThrowerAxe",
			NumProjectiles = 3,
			ProjectileAngleInterval = 22,
			AttackDistance = 850,
			PostAttackDuration = 1.1,
			PreAttackAnimation = "Enemy_Sworn_MajorAxeThrower_Idle",
			FireAnimation = "Enemy_Sworn_MajorAxeThrower_Throw",
			PostAttackAnimation = "Enemy_Sworn_MajorAxeThrower_Idle",
		},
	},

	Sworn_MajorAxeThrowerSpiral = {
		InheritFrom = { "Sworn_AxeThrowerThrow" },
		Requirements = {
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorAxeThrowerAxe",
			NumProjectiles = 6,
			ProjectileAngleInterval = 60,
			AttackDistance = 800,
			PreAttackDuration = 0.75,
			FireDuration = 0.5,
			PostAttackDuration = 1.3,
			PreAttackAnimation = "Enemy_Sworn_MajorAxeThrower_Roar",
			FireAnimation = "Enemy_Sworn_MajorAxeThrower_Throw",
			PostAttackAnimation = "Enemy_Sworn_MajorAxeThrower_Idle",
		},
	},

	Sworn_BoarCharge = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_BoarCharge",
			ApplyEffectsOnWeaponFire = {
				{
					EffectName = "RamSpeed",
					ClearEffectOnHit = true,
					DataProperties = {
						Type = "SPEED",
						Modifier = 3.5,
						Duration = 1.6,
					},
				},
			},
			ClearWeaponFireEffectsOnFireEnd = true,
			ExpireProjectilesOnHitStun = true,
			PreAttackFx = "CorruptedShadeMChargeFx",
			PreAttackDuration = 0.85,
			PreAttackEndShake = true,
			PreAttackEndDuration = 0.25,
			WaitUntilProjectileDeath = "Sworn_BoarCharge",
			PostAttackDuration = 0.8,
			PreAttackStop = true,
			StopMoveWithinRange = true,
			FireMoveTowardTarget = true,
			TrackTargetDuringCharge = true,
			PreAttackRotationDampening = 0.2,
			FireRotationDampening = 0.75,
			PostAttackStop = true,
			AttackDistance = 650,
			MoveSuccessDistance = 25,
			RequireUnitLoS = true,
			LoSBuffer = 70,
			MoveWithinRangeTimeout = 3.0,
			SkipAttackIfMoveTimeout = true,
			ChargeFuseDuration = 1.6,
			WallStuckMinTravel = 180,
			FireStartFunctionName = "SwornChargeRecordStart",
			PostAttackFunctionName = "SwornChargeDetectWallHit",
			PostAttackEndFunctionName = "SwornChargeRepositionForAngle",
			PreAttackSound = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteCharging",
			PreAttackAnimation = "Enemy_Sworn_Boar_Windup",
			FireAnimation = "Enemy_Sworn_Boar_Run",
			PostAttackAnimation = "Enemy_Sworn_Boar_RunStop",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteAttacking" },
			},
		},
	},

	Sworn_MajorBoarCharge = {
		InheritFrom = { "Sworn_BoarCharge" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorBoarCharge",
			ApplyEffectsOnWeaponFire = {
				{
					EffectName = "RamSpeed",
					ClearEffectOnHit = true,
					DataProperties = {
						Type = "SPEED",
						Modifier = 4.0,
						Duration = 2.0,
					},
				},
			},
			WaitUntilProjectileDeath = "Sworn_MajorBoarCharge",
			ChargeFuseDuration = 2.0,
			LoSBuffer = 80,
			AttackDistance = 750,
			PreAttackAnimation = "Enemy_Sworn_MajorBoar_Windup",
			FireAnimation = "Enemy_Sworn_MajorBoar_Run",
			PostAttackAnimation = "Enemy_Sworn_MajorBoar_RunStop",
		},
	},

	Sworn_MajorBoarStomp = {
		Requirements = {
			MaxPlayerDistance = 380,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorBoarStomp",
			BarrelLength = 0,
			AttackDistance = 360,
			PreAttackDuration = 0.6,
			FireDuration = 0.45,
			PostAttackDuration = 0.9,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			PreAttackEndShake = true,
			PreAttackAnimation = "Enemy_Sworn_MajorBoar_Windup",
			FireAnimation = "Enemy_Sworn_MajorBoar_Roar",
			PostAttackAnimation = "Enemy_Sworn_MajorBoar_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/CorruptedShadeMedium/EmoteAttacking" },
			},
		},
	},

	Sworn_HammerMobSwing = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_HammerMobSwing",
			BarrelLength = 0,
			FireProjectileStartDelay = 0.05,
			FireProjectileAtTarget = true,
			FireFromTarget = true,
			AttackSlots = {
				{
					OffsetFromAttacker = true,
					UseAttackerAngle = true,
					OffsetDistance = 150,
					AnchorAngleOffset = 0,
				},
			},
			AttackDistance = 260,
			PreAttackDuration = 0.85,
			FireDuration = 0.5,
			PostAttackDuration = 0.9,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackAnimation = "Enemy_Sworn_HammerMob_Attack",
			PostAttackAnimation = "Enemy_Sworn_HammerMob_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" },
			},
		},
	},

	Sworn_MajorHammerMobSwing = {
		InheritFrom = { "Sworn_HammerMobSwing" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorHammerMobSwing",
			BarrelLength = 0,
			AttackDistance = 300,
			PreAttackAnimation = "Enemy_Sworn_MajorHammerMob_Attack",
			PostAttackAnimation = "Enemy_Sworn_MajorHammerMob_Idle",
		},
	},

	Sworn_MajorHammerMobShockwave = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorHammerMobShockwave",
			BarrelLength = 0,
			FireProjectileStartDelay = 0.05,
			FireProjectileAtTarget = true,
			FireFromTarget = true,
			FireTicks = 5,
			FireInterval = 0.10,
			AttackSlotsPerTick = 1,
			AttackSlots = {
				{ OffsetFromAttacker = true, UseAttackerAngle = true, OffsetDistance = 210, AnchorAngleOffset = 0 },
				{ OffsetFromAttacker = true, UseAttackerAngle = true, OffsetDistance = 370, AnchorAngleOffset = 0 },
				{ OffsetFromAttacker = true, UseAttackerAngle = true, OffsetDistance = 530, AnchorAngleOffset = 0 },
				{ OffsetFromAttacker = true, UseAttackerAngle = true, OffsetDistance = 690, AnchorAngleOffset = 0 },
				{ OffsetFromAttacker = true, UseAttackerAngle = true, OffsetDistance = 850, AnchorAngleOffset = 0 },
			},
			AttackDistance = 760,
			PreAttackDuration = 0.85,
			FireDuration = 0.65,
			PostAttackDuration = 0.95,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackAnimation = "Enemy_Sworn_MajorHammerMob_Attack",
			PostAttackAnimation = "Enemy_Sworn_MajorHammerMob_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" },
			},
		},
	},

	Sworn_MortoadMortar = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MortoadMortar",
			FireProjectileAtTarget = true,
			FireProjectileStartDelay = 0.15,
			BarrelLength = 0,
			Spread = 0,
			AttackDistance = 1050,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.65,
			FireDuration = 0.45,
			PostAttackDuration = 1.1,
			PostAttackCooldownMin = 0.4,
			PostAttackCooldownMax = 0.8,
			PreAttackAnimation = "Enemy_Sworn_Mortoad_Idle",
			FireAnimation = "Enemy_Sworn_Mortoad_Attack",
			PostAttackAnimation = "Enemy_Sworn_Mortoad_Idle",
			PreAttackFx = "EnemyChargeFxIn_Guard",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless02/EmoteAttackingMultiMortars" },
			},
		},
	},

	Sworn_MajorMortoadMortar = {
		InheritFrom = { "Sworn_MortoadMortar" },
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_MajorMortoadMortar",
			FireTicks = 3,
			FireInterval = 0.25,
			Spread = 0,
			AttackDistance = 1150,
			PreAttackAnimation = "Enemy_Sworn_MajorMortoad_Idle",
			FireAnimation = "Enemy_Sworn_MajorMortoad_Attack",
			PostAttackAnimation = "Enemy_Sworn_MajorMortoad_Idle",
		},
	},

	Sworn_MortoadJump = {
		Requirements = {
			MaxPlayerDistance = 420,
		},
		AIData = {
			DeepInheritance = true,
			ForceUseIfReady = true,
			SkipFireWeapon = true,
			FireFunctionName = "SwornMortoadRetreatLeap",
			FallbackWeapon = "Sworn_MortoadMortar",
			MoveWithinRange = false,
			AttackDistance = 450,
			LeapSpeed = 1650,
			RetreatLeapDistance = 1400,
			RetreatLeapMinDistance = 460,
			PreAttackDuration = 0.18,
			FireDuration = 0.0,
			PostAttackDuration = 0.18,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_Mortoad_Roar",
			LeapAnimation = "Enemy_Sworn_Mortoad_Move",
			PostAttackAnimation = "Enemy_Sworn_Mortoad_Idle",
		},
	},

	Sworn_MajorMortoadJump = {
		InheritFrom = { "Sworn_MortoadJump" },
		Requirements = {
			MaxPlayerDistance = 420,
		},
		AIData = {
			DeepInheritance = true,
			FallbackWeapon = "Sworn_MajorMortoadMortar",
			PreAttackAnimation = "Enemy_Sworn_MajorMortoad_Roar",
			LeapAnimation = "Enemy_Sworn_MajorMortoad_Move",
			PostAttackAnimation = "Enemy_Sworn_MajorMortoad_Idle",
		},
	},

	Sworn_SnakeLunge = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SnakeLunge",
			FireSelfVelocity = 1500,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			ExpireProjectilesOnHitStun = true,
			AttackDistance = 420,
			StopMoveWithinRange = true,
			RequireUnitLoS = true,
			LoSBuffer = 60,
			MoveWithinRangeTimeout = 3.0,
			SkipAttackIfMoveTimeout = true,
			WallStuckMinTravel = 155,
			FireStartFunctionName = "SwornChargeRecordStart",
			PostAttackFunctionName = "SwornChargeDetectWallHit",
			PostAttackEndFunctionName = "SwornChargeRepositionForAngle",
			PreAttackDuration = 0.45,
			FireDuration = 0.45,
			PostAttackDuration = 0.65,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PostAttackStop = true,
			PreAttackAnimation = "Enemy_Sworn_Snake_Idle",
			FireAnimation = "Enemy_Sworn_Snake_Attack",
			PostAttackAnimation = "Enemy_Sworn_Snake_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Guard/EmoteAttacking" },
			},
		},
	},

	Sworn_SnakeSpit = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SnakeSpit",
			BarrelLength = 60,
			AttackDistance = 750,
			RequireProjectileLoS = true,
			PreAttackDuration = 0.45,
			FireDuration = 0.35,
			PostAttackDuration = 0.8,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackAnimation = "Enemy_Sworn_Snake_Idle",
			FireAnimation = "Enemy_Sworn_Snake_Throw",
			PostAttackAnimation = "Enemy_Sworn_Snake_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Guard/EmoteAttacking" },
			},
		},
	},

	Sworn_TreantScourgeBeam = {
		Requirements = {
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_TreantScourgeBeam",
			BarrelLength = 110,
			AttackDistance = 9999,
			MoveWithinRange = false,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			TrackTargetDuringFire = true,
			PreAttackRotationDampening = 0.45,
			FireRotationDampening = 0.16,
			WaitForAngleTowardTarget = true,
			WaitUntilProjectileDeath = "Sworn_TreantScourgeBeam",
			PreAttackEndShake = true,
			PreAttackDuration = 0.9,
			PostAttackDuration = 1.0,
			PreAttackSound = "/SFX/Enemy Sounds/Treant/EmotePowerCharging",
			PreAttackAnimation = "Enemy_Sworn_TreantScourge_BeamStart",
			FireAnimation = "Enemy_Sworn_TreantScourge_BeamLoop",
			PostAttackAnimation = "Enemy_Sworn_TreantScourge_BeamEnd",
			PreAttackFx = "Sworn_TreantBeamChargeFx",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/HeavyRangedSplitterMiniboss/CrystalBeamFireStartBIG" },
			},
		},
	},

	Sworn_TreantScourgeVolley = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_TreantScourgeVolley",
			BarrelLength = 100,
			FireTicks = 3,
			FireInterval = 0.45,
			NumProjectiles = 5,
			ProjectileAngleInterval = 22,
			AttackDistance = 9999,
			MoveWithinRange = false,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			TrackTargetDuringFire = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.8,
			FireDuration = 1.4,
			PostAttackDuration = 1.0,
			PreAttackSound = "/SFX/Enemy Sounds/Treant/EmotePowerCharging",
			PreAttackAnimation = "Enemy_Sworn_TreantScourge_GroundRing",
			FireAnimation = "Enemy_Sworn_TreantScourge_GroundRing",
			PostAttackAnimation = "Enemy_Sworn_TreantScourge_Idle",
			PreAttackFx = "Sworn_TreantVolleyChargeFx",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless01/EmoteAttacking" },
			},
		},
	},

	Sworn_TreantScourgeMortar = {
		Requirements = {
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_TreantScourgeMortar",
			FireProjectileAtTarget = true,
			FireProjectileStartDelay = 0.15,
			FireTicks = 6,
			FireInterval = 0.25,
			Spread = 55,
			BarrelLength = 90,
			AttackDistance = 9999,
			MoveWithinRange = false,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.85,
			FireDuration = 1.6,
			PostAttackDuration = 1.1,
			PreAttackSound = "/SFX/Enemy Sounds/Treant/EmotePowerCharging",
			PreAttackAnimation = "Enemy_Sworn_TreantScourge_GroundRing",
			FireAnimation = "Enemy_Sworn_TreantScourge_GroundRing",
			PostAttackAnimation = "Enemy_Sworn_TreantScourge_Idle",
			PreAttackFx = "Sworn_TreantMortarChargeFx",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless02/EmoteAttackingMultiMortars" },
			},
		},
	},

	Sworn_TreantScourgeJump = {
		Requirements = {
			MaxConsecutiveUses = 1,
			MinAttacksBetweenUse = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_TreantScourgeJumpSlam",
			BarrelLength = 0,
			MoveWithinRange = false,
			AttackDistance = 9999,
			FireSelfVelocity = 1450,
			FireProjectileStartDelay = 0.55,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PostAttackStop = true,
			PreAttackDuration = 0.45,
			FireDuration = 0.65,
			PostAttackDuration = 0.85,
			PreAttackSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteCharging1",
			PreAttackAnimation = "Enemy_Sworn_TreantScourge_JumpAttack",
			FireAnimation = "Enemy_Sworn_TreantScourge_JumpAttack",
			PostAttackAnimation = "Enemy_Sworn_TreantScourge_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteAttacking1" },
			},
		},
	},

	Sworn_TreantScourgeSummon = {
		Requirements = {
			MaxConsecutiveUses = 1,
			MinAttacksBetweenUse = 4,
		},
		AIData = {
			DeepInheritance = true,
			NoProjectile = true,
			MoveWithinRange = false,
			AttackDistance = 9999,
			PreAttackStop = true,
			StopBeforeFire = true,
			PreAttackDuration = 0.7,
			FireDuration = 0.9,
			PostAttackDuration = 0.9,
			PreAttackSound = "/SFX/Enemy Sounds/Treant/EmotePowerCharging",
			PreAttackAnimation = "Enemy_Sworn_TreantScourge_GroundRing",
			FireAnimation = "Enemy_Sworn_TreantScourge_GroundRing",
			PostAttackAnimation = "Enemy_Sworn_TreantScourge_Idle",
			PreAttackFx = "Sworn_TreantVolleyChargeFx",
			EndPreAttackFx = true,
			SpawnBurstOnFire = true,
			SpawnerOptions = { "Sworn_HammerMob" },
			SpawnsPerBurst = 2,
			MaxActiveSpawns = 2,
			SpawnRate = 0.4,
			SpawnRadius = 1000,
			SpawnOnSpawnPoints = true,
			SpawnAggroed = true,
			SkipLocationBlockedCheck = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Hecate/EmoteCharging" },
			},
		},
	},

	Sworn_QuestingBeastTrailShot = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_QuestingBeastTrailShot",
			BarrelLength = 150,
			NumProjectiles = 3,
			ProjectileAngleInterval = 15,
			FireTicks = 2,
			FireInterval = 0.35,
			AttackDistance = 1050,
			RequireProjectileLoS = true,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			TrackTargetDuringFire = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.65,
			FireDuration = 0.75,
			PostAttackDuration = 0.9,
			PreAttackSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteCharging1",
			PreAttackAnimation = "Enemy_Sworn_QuestingBeast_GroundSpit",
			FireAnimation = "Enemy_Sworn_QuestingBeast_GroundSpit",
			PostAttackAnimation = "Enemy_Sworn_QuestingBeast_Idle",
			PreAttackFx = "Sworn_QBTrailShotChargeFx",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteAttacking1" },
			},
		},
	},

	Sworn_QuestingBeastMortar = {
		Requirements = {
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_QuestingBeastMortar",
			FireProjectileAtTarget = true,
			FireProjectileStartDelay = 0.15,
			FireTicks = 5,
			FireInterval = 0.32,
			Spread = 35,
			BarrelLength = 120,
			AttackDistance = 1150,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.75,
			FireDuration = 1.65,
			PostAttackDuration = 1.0,
			PreAttackSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteCharging2",
			PreAttackAnimation = "Enemy_Sworn_QuestingBeast_AOESpit",
			FireAnimation = "Enemy_Sworn_QuestingBeast_AOESpit",
			PostAttackAnimation = "Enemy_Sworn_QuestingBeast_Idle",
			PreAttackFx = "Sworn_QBMortarChargeFx",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/Bloodless02/EmoteAttackingMultiMortars" },
			},
		},
	},

	Sworn_QuestingBeastTailSpin = {
		Requirements = {
			MaxPlayerDistance = 420,
			MaxConsecutiveUses = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_QuestingBeastTailSpin",
			BarrelLength = 0,
			FireProjectileStartDelay = 0.12,
			AttackDistance = 390,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.55,
			FireDuration = 0.65,
			PostAttackDuration = 0.85,
			PreAttackSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteCharging2",
			PreAttackAnimation = "Enemy_Sworn_QuestingBeast_TailAttack",
			FireAnimation = "Enemy_Sworn_QuestingBeast_TailAttack",
			PostAttackAnimation = "Enemy_Sworn_QuestingBeast_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteAttacking2" },
			},
		},
	},

	Sworn_QuestingBeastLeap = {
		Requirements = {
			MinPlayerDistance = 400,
			MaxConsecutiveUses = 1,
			MinAttacksBetweenUse = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_QuestingBeastLeapSlam",
			BarrelLength = 0,
			FireSelfVelocity = 1650,
			FireProjectileStartDelay = 0.45,
			ApplyEffectsOnWeaponFire = {
				game.WeaponEffectData.AttackHighGrip,
			},
			AttackDistance = 950,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PostAttackStop = true,
			PreAttackDuration = 0.4,
			FireDuration = 0.55,
			PostAttackDuration = 0.7,
			PreAttackSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteCharging1",
			PreAttackAnimation = "Enemy_Sworn_QuestingBeast_LeapAttack",
			FireAnimation = "Enemy_Sworn_QuestingBeast_LeapAttack",
			PostAttackAnimation = "Enemy_Sworn_QuestingBeast_Idle",
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteAttacking1" },
			},
		},
	},

	Sworn_QuestingBeastSummon = {
		Requirements = {
			MaxConsecutiveUses = 1,
			MinAttacksBetweenUse = 4,
		},
		AIData = {
			DeepInheritance = true,
			NoProjectile = true,
			MoveWithinRange = false,
			AttackDistance = 9999,
			PreAttackStop = true,
			StopBeforeFire = true,
			PreAttackDuration = 0.7,
			FireDuration = 1.2,
			PostAttackDuration = 0.9,
			PreAttackSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/BoarSqueal",
			PreAttackAnimation = "Enemy_Sworn_QuestingBeast_Summon",
			FireAnimation = "Enemy_Sworn_QuestingBeast_Summon",
			PostAttackAnimation = "Enemy_Sworn_QuestingBeast_Idle",
			PreAttackFx = "Sworn_QBRoarFx",
			EndPreAttackFx = true,
			SpawnBurstOnFire = true,
			SpawnerOptions = { "Sworn_Snake" },
			SpawnsPerBurst = 5,
			MaxActiveSpawns = 5,
			SpawnRate = 0.4,
			SpawnRadius = 1400,
			SpawnOnSpawnPoints = true,
			SpawnAggroed = true,
			SkipLocationBlockedCheck = true,
		},
		Sounds = {
			FireSounds = {
				{ Name = "/SFX/Enemy Sounds/ZombieBoarMiniboss/BoarSqueal" },
			},
		},
	},

	Sworn_SirGawainWildSwings = {
		Requirements = {
			MaxPlayerDistance = 520,
			MaxConsecutiveUses = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SirGawainCleave",
			BarrelLength = 155,
			FireSelfVelocity = 1150,
			FireProjectileStartDelay = 0.08,
			ChainedWeapon = "Sworn_SirGawainWildRightSwing",
			AttackDistance = 420,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackDuration = 0.5,
			FireDuration = 0.36,
			PostAttackDuration = 0.05,
			PreAttackSound = "/SFX/Enemy Sounds/WretchedThug/EmoteCharging",
			PreAttackAnimation = "Enemy_Sworn_SirGawain_WildSwingStart",
			FireAnimation = "Enemy_Sworn_SirGawain_WildLeftSwing",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/Sword/SwordSwipe" } },
		},
	},

	Sworn_SirGawainWildRightSwing = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SirGawainCleave",
			BarrelLength = 155,
			FireSelfVelocity = 1250,
			MoveWithinRange = false,
			ChainedWeapon = "Sworn_SirGawainWildWhirlwind",
			PreAttackAngleTowardTarget = true,
			PreAttackDuration = 0.12,
			FireDuration = 0.34,
			PostAttackDuration = 0.05,
			FireAnimation = "Enemy_Sworn_SirGawain_WildRightSwing",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/Sword/SwordSwipe" } },
		},
	},

	Sworn_SirGawainWildWhirlwind = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SirGawainWildSpin",
			FireProjectileAtSelf = true,
			FireTicks = 3,
			FireInterval = 0.32,
			FireSelfVelocity = 950,
			TrackTargetDuringFire = true,
			MoveWithinRange = false,
			PreAttackDuration = 0.1,
			FireDuration = 1.0,
			PostAttackDuration = 0.65,
			FireAnimation = "Enemy_Sworn_SirGawain_WildSwingLoop",
			PostAttackAnimation = "Enemy_Sworn_SirGawain_WildSwingEnd",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" } },
		},
	},

	Sworn_SirGawainLeapingSlam = {
		Requirements = {
			MaxConsecutiveUses = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SirGawainLeapSlam",
			FireProjectileAtSelf = true,
			FireSelfVelocity = 1850,
			FireProjectileStartDelay = 0.25,
			ApplyEffectsOnWeaponFire = { game.WeaponEffectData.AttackHighGrip },
			AttackDistance = 760,
			PreAttackStop = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			TrackTargetDuringCharge = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.6,
			FireDuration = 0.45,
			PostAttackDuration = 0.65,
			PreAttackSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteCharging1",
			PreAttackAnimation = "Enemy_Sworn_SirGawain_LeapingAxeStart",
			FireAnimation = "Enemy_Sworn_SirGawain_LeapingAxeLoop",
			PostAttackAnimation = "Enemy_Sworn_SirGawain_LeapingAxeRevert",
			PreAttackFx = "SwornVFX_Gawain_EruptionTelegraphFx",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" } },
		},
	},

	Sworn_SirGawainTripleLeap = {
		Requirements = {
			MaxConsecutiveUses = 1,
			MinAttacksBetweenUse = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SirGawainLeapSlam",
			FireProjectileAtSelf = true,
			FireTicks = 3,
			FireInterval = 0.58,
			FireSelfVelocity = 2050,
			FireProjectileStartDelay = 0.18,
			TrackTargetDuringFire = true,
			AttackDistance = 900,
			PreAttackStop = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.52,
			FireDuration = 1.75,
			PostAttackDuration = 0.75,
			PreAttackSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteCharging2",
			PreAttackAnimation = "Enemy_Sworn_SirGawain_WaveSlamJump",
			FireAnimation = "Enemy_Sworn_SirGawain_WaveSlamAttack",
			PostAttackAnimation = "Enemy_Sworn_SirGawain_Idle",
			PreAttackFx = "SwornVFX_Gawain_EruptionTelegraphFx",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" } },
		},
	},

	Sworn_SirGawainGroundWaves = {
		Requirements = {
			MaxConsecutiveUses = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SirGawainGroundWave",
			NumProjectiles = 3,
			ProjectileAngleInterval = 28,
			BarrelLength = 120,
			AttackDistance = 1250,
			MoveWithinRange = false,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackDuration = 0.62,
			FireDuration = 0.55,
			PostAttackDuration = 0.65,
			PreAttackSound = "/SFX/Enemy Sounds/Bloodless02/EmoteCharging",
			PreAttackAnimation = "Enemy_Sworn_SirGawain_WaveSlamJump",
			FireAnimation = "Enemy_Sworn_SirGawain_HomingWave",
			PostAttackAnimation = "Enemy_Sworn_SirGawain_Idle",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" } },
		},
	},

	Sworn_SirGawainMultiShot = {
		Requirements = {
			MaxConsecutiveUses = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SirGawainMultiShot",
			NumProjectiles = 5,
			ProjectileAngleInterval = 22,
			BarrelLength = 125,
			AttackDistance = 1250,
			MoveWithinRange = false,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackDuration = 0.55,
			FireDuration = 0.48,
			PostAttackDuration = 0.6,
			PreAttackSound = "/SFX/Enemy Sounds/Bloodless01/EmoteCharging",
			PreAttackAnimation = "Enemy_Sworn_SirGawain_ProjectileAttack",
			FireAnimation = "Enemy_Sworn_SirGawain_ProjectileAttack",
			PostAttackAnimation = "Enemy_Sworn_SirGawain_Idle",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/Sword/SwordSwipe" } },
		},
	},

	Sworn_SirGawainEruption = {
		Requirements = {
			MaxConsecutiveUses = 1,
			MinAttacksBetweenUse = 3,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SirGawainEruptionMarker",
			FireProjectileAtTarget = true,
			FireTicks = 10,
			FireInterval = 0.22,
			Spread = 160,
			BarrelLength = 90,
			AttackDistance = 9999,
			MoveWithinRange = false,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.65,
			FireDuration = 2.25,
			PostAttackDuration = 0.85,
			PreAttackSound = "/SFX/Enemy Sounds/Hecate/EmoteCharging",
			PreAttackAnimation = "Enemy_Sworn_SirGawain_RoomMortarStart",
			FireAnimation = "Enemy_Sworn_SirGawain_RoomMortarLoop",
			PostAttackAnimation = "Enemy_Sworn_SirGawain_RoomMortarRevert",
			PreAttackFx = "SwornVFX_Gawain_SummonRoarFx",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/Bloodless02/EmoteAttackingMultiMortar" } },
		},
	},

	Sworn_SirGawainSummon = {
		Requirements = {
			MaxConsecutiveUses = 1,
			MinAttacksBetweenUse = 4,
		},
		AIData = {
			DeepInheritance = true,
			NoProjectile = true,
			MoveWithinRange = false,
			AttackDistance = 9999,
			PreAttackStop = true,
			StopBeforeFire = true,
			PreAttackDuration = 0.65,
			FireDuration = 0.9,
			PostAttackDuration = 0.8,
			PreAttackAnimation = "Enemy_Sworn_SirGawain_Summon",
			FireAnimation = "Enemy_Sworn_SirGawain_Summon",
			PostAttackAnimation = "Enemy_Sworn_SirGawain_Idle",
			PreAttackFx = "SwornVFX_Gawain_SummonRoarFx",
			EndPreAttackFx = true,
			SpawnBurstOnFire = true,
			SpawnerOptions = { "Sworn_AxeThrower", "Sworn_HammerMob", "Sworn_Boar" },
			SpawnsPerBurst = 3,
			MaxActiveSpawns = 3,
			SpawnRate = 0.35,
			SpawnRadius = 1100,
			SpawnOnSpawnPoints = true,
			SpawnAggroed = true,
			SkipLocationBlockedCheck = true,
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAlerted" } },
		},
	},

	Sworn_SirGawainPhaseTaunt = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_SirGawainWildSpin",
			FireProjectileAtSelf = true,
			MoveWithinRange = false,
			PreAttackStop = true,
			PreAttackDuration = 0.25,
			FireDuration = 0.45,
			PostAttackDuration = 0.25,
			FireAnimation = "Enemy_Sworn_SirGawain_Taunt",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAlerted" } },
		},
	},

	Sworn_LadyKayBasicSwing = {
		Requirements = {
			MaxPlayerDistance = 420,
			MaxConsecutiveUses = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_LadyKayShieldSwing",
			BarrelLength = 140,
			FireSelfVelocity = 950,
			AttackDistance = 360,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackDuration = 0.48,
			FireDuration = 0.4,
			PostAttackDuration = 0.55,
			PreAttackSound = "/SFX/Enemy Sounds/WretchedThug/EmoteCharging",
			PreAttackAnimation = "Enemy_Sworn_LadyKay_MeleeAttack",
			FireAnimation = "Enemy_Sworn_LadyKay_MeleeAttack",
			PostAttackAnimation = "Enemy_Sworn_LadyKay_Idle",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" } },
		},
	},

	Sworn_LadyKayBackTurnAoE = {
		Requirements = {
			MaxPlayerDistance = 460,
			MaxConsecutiveUses = 1,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_LadyKayTurnaroundAoE",
			FireProjectileAtSelf = true,
			AttackDistance = 420,
			PreAttackStop = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.55,
			FireDuration = 0.45,
			PostAttackDuration = 0.65,
			PreAttackSound = "/SFX/Enemy Sounds/WretchedThug/EmoteCharging",
			PreAttackAnimation = "Enemy_Sworn_LadyKay_TurnaroundLeft",
			FireAnimation = "Enemy_Sworn_LadyKay_TurnaroundLeft",
			PostAttackAnimation = "Enemy_Sworn_LadyKay_Idle",
			PreAttackFx = "SwornVFX_Kay_StanceSigilFx",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" } },
		},
	},

	Sworn_LadyKayBullRush = {
		Requirements = {
			MaxConsecutiveUses = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_LadyKayBullRush",
			FireTicks = 4,
			FireInterval = 0.22,
			FireSelfVelocity = 2300,
			BarrelLength = 90,
			AttackDistance = 1050,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PostAttackStop = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.58,
			FireDuration = 0.92,
			PostAttackDuration = 0.72,
			PreAttackSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteCharging1",
			PreAttackAnimation = "Enemy_Sworn_LadyKay_BullRushStart",
			FireAnimation = "Enemy_Sworn_LadyKay_BullRushLoop",
			PostAttackAnimation = "Enemy_Sworn_LadyKay_BullRushEnd",
			PreAttackFx = "SwornVFX_Kay_StanceSigilFx",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteAttacking" } },
		},
	},

	Sworn_LadyKayDefenseTurret = {
		Requirements = {
			MaxConsecutiveUses = 1,
			MinAttacksBetweenUse = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_LadyKayTurretBolt",
			NumProjectiles = 3,
			ProjectileAngleInterval = 18,
			FireTicks = 4,
			FireInterval = 0.36,
			BarrelLength = 110,
			AttackDistance = 1350,
			MoveWithinRange = false,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			TrackTargetDuringFire = true,
			WaitForAngleTowardTarget = true,
			PreAttackDuration = 0.6,
			FireDuration = 1.5,
			PostAttackDuration = 0.65,
			PreAttackSound = "/SFX/Enemy Sounds/Bloodless01/EmoteCharging",
			PreAttackAnimation = "Enemy_Sworn_LadyKay_TurretStart",
			FireAnimation = "Enemy_Sworn_LadyKay_TurretLoop",
			PostAttackAnimation = "Enemy_Sworn_LadyKay_TurretEnd",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/Mage/EmoteAttacking" } },
		},
	},

	Sworn_LadyKayThornSpikes = {
		Requirements = {
			MaxConsecutiveUses = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_LadyKayThornSpikeBurst",
			FireProjectileAtSelf = true,
			AttackDistance = 650,
			PreAttackStop = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.58,
			FireDuration = 0.45,
			PostAttackDuration = 0.65,
			PreAttackSound = "/SFX/Enemy Sounds/Treant/EmotePowerCharging",
			PreAttackAnimation = "Enemy_Sworn_LadyKay_ShieldSlam",
			FireAnimation = "Enemy_Sworn_LadyKay_ShieldSlam",
			PostAttackAnimation = "Enemy_Sworn_LadyKay_Idle",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" } },
		},
	},

	Sworn_LadyKayLeapingSlam = {
		Requirements = {
			MaxConsecutiveUses = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_LadyKayVineSlam",
			FireProjectileAtSelf = true,
			FireSelfVelocity = 1750,
			FireProjectileStartDelay = 0.24,
			AttackDistance = 780,
			PreAttackStop = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			TrackTargetDuringCharge = true,
			PreAttackEndShake = true,
			PreAttackDuration = 0.56,
			FireDuration = 0.48,
			PostAttackDuration = 0.68,
			PreAttackSound = "/SFX/Enemy Sounds/ZombieBoarMiniboss/EmoteCharging2",
			PreAttackAnimation = "Enemy_Sworn_LadyKay_VineSlamStart",
			FireAnimation = "Enemy_Sworn_LadyKay_VineSlamLoop",
			PostAttackAnimation = "Enemy_Sworn_LadyKay_VineSlamEnd",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/WretchedThug/EmoteAttackingSlam" } },
		},
	},

	Sworn_LadyKayVineMelee = {
		Requirements = {
			MaxPlayerDistance = 450,
			MaxConsecutiveUses = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_LadyKayVineMelee",
			BarrelLength = 145,
			FireSelfVelocity = 1100,
			ChainedWeapon = "Sworn_LadyKayVineMelee2",
			AttackDistance = 380,
			PreAttackStop = true,
			TrackTargetDuringCharge = true,
			PreAttackAngleTowardTarget = true,
			WaitForAngleTowardTarget = true,
			PreAttackDuration = 0.42,
			FireDuration = 0.34,
			PostAttackDuration = 0.05,
			PreAttackAnimation = "Enemy_Sworn_LadyKay_VineMelee1",
			FireAnimation = "Enemy_Sworn_LadyKay_VineMelee1",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/Sword/SwordSwipe" } },
		},
	},

	Sworn_LadyKayVineMelee2 = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_LadyKayVineMelee",
			BarrelLength = 155,
			FireSelfVelocity = 1250,
			MoveWithinRange = false,
			PreAttackAngleTowardTarget = true,
			PreAttackDuration = 0.1,
			FireDuration = 0.36,
			PostAttackDuration = 0.55,
			FireAnimation = "Enemy_Sworn_LadyKay_VineMelee2",
			PostAttackAnimation = "Enemy_Sworn_LadyKay_VineIdle",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/Sword/SwordSwipe" } },
		},
	},

	Sworn_LadyKayFanSpikes = {
		Requirements = {
			MaxConsecutiveUses = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_LadyKayFanSpike",
			NumProjectiles = 4,
			ProjectileAngleInterval = 20,
			FireTicks = 3,
			FireInterval = 0.38,
			BarrelLength = 110,
			AttackDistance = 1350,
			MoveWithinRange = false,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			TrackTargetDuringFire = true,
			WaitForAngleTowardTarget = true,
			PreAttackDuration = 0.55,
			FireDuration = 1.2,
			PostAttackDuration = 0.6,
			PreAttackSound = "/SFX/Enemy Sounds/Bloodless01/EmoteCharging",
			PreAttackAnimation = "Enemy_Sworn_LadyKay_FanSpikeStart",
			FireAnimation = "Enemy_Sworn_LadyKay_FanSpikeLoop",
			PostAttackAnimation = "Enemy_Sworn_LadyKay_FanSpikeEnd",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/Mage/EmoteAttacking" } },
		},
	},

	Sworn_LadyKayTracingVine = {
		Requirements = {
			MaxConsecutiveUses = 1,
			MinAttacksBetweenUse = 2,
		},
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_LadyKayTracingVineHead",
			NumProjectiles = 2,
			ProjectileAngleInterval = 36,
			BarrelLength = 100,
			AttackDistance = 1300,
			MoveWithinRange = false,
			RequireProjectileLoS = false,
			PreAttackStop = true,
			StopBeforeFire = true,
			TrackTargetDuringCharge = true,
			WaitForAngleTowardTarget = true,
			PreAttackDuration = 0.58,
			FireDuration = 0.75,
			PostAttackDuration = 0.7,
			PreAttackSound = "/SFX/Enemy Sounds/Treant/EmotePowerCharging",
			PreAttackAnimation = "Enemy_Sworn_LadyKay_TracingVineStart",
			FireAnimation = "Enemy_Sworn_LadyKay_TracingVineLoop",
			PostAttackAnimation = "Enemy_Sworn_LadyKay_TracingVineEnd",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/Treant/EmotePowerCharging" } },
		},
	},

	Sworn_LadyKaySummon = {
		Requirements = {
			MaxConsecutiveUses = 1,
			MinAttacksBetweenUse = 4,
		},
		AIData = {
			DeepInheritance = true,
			NoProjectile = true,
			MoveWithinRange = false,
			AttackDistance = 9999,
			PreAttackStop = true,
			StopBeforeFire = true,
			PreAttackDuration = 0.6,
			FireDuration = 0.85,
			PostAttackDuration = 0.75,
			PreAttackAnimation = "Enemy_Sworn_LadyKay_Summon",
			FireAnimation = "Enemy_Sworn_LadyKay_Summon",
			PostAttackAnimation = "Enemy_Sworn_LadyKay_VineIdle",
			PreAttackFx = "SwornVFX_Kay_StanceSigilFx",
			EndPreAttackFx = true,
			SpawnBurstOnFire = true,
			SpawnerOptions = { "Sworn_AxeThrower", "Sworn_Boar", "Sworn_Snake" },
			SpawnsPerBurst = 3,
			MaxActiveSpawns = 3,
			SpawnRate = 0.35,
			SpawnRadius = 1100,
			SpawnOnSpawnPoints = true,
			SpawnAggroed = true,
			SkipLocationBlockedCheck = true,
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/Hecate/EmoteCharging" } },
		},
	},

	Sworn_LadyKayToVineTransition = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_LadyKayStanceBlast",
			FireProjectileAtSelf = true,
			MoveWithinRange = false,
			PreAttackStop = true,
			PreAttackDuration = 0.3,
			FireDuration = 0.55,
			PostAttackDuration = 0.3,
			FireAnimation = "Enemy_Sworn_LadyKay_ShieldToVine",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/Hecate/EmoteCharging" } },
		},
	},

	Sworn_LadyKayToShieldTransition = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_LadyKayStanceBlast",
			FireProjectileAtSelf = true,
			MoveWithinRange = false,
			PreAttackStop = true,
			PreAttackDuration = 0.3,
			FireDuration = 0.55,
			PostAttackDuration = 0.3,
			FireAnimation = "Enemy_Sworn_LadyKay_VineToShield",
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/Hecate/EmoteCharging" } },
		},
	},

	Sworn_CrystalBeaconPulse = {
		AIData = {
			DeepInheritance = true,
			ProjectileName = "Sworn_CrystalBeaconPulse",
			FireProjectileAtSelf = true,
			MoveWithinRange = false,
			AttackDistance = 9999,
			PreAttackStop = true,
			PreAttackDuration = 0.55,
			FireDuration = 0.4,
			PostAttackDuration = 3.6,
			PreAttackAnimation = "Enemy_Sworn_CrystalBeacon_Pulse",
			FireAnimation = "Enemy_Sworn_CrystalBeacon_Pulse",
			PostAttackAnimation = "Enemy_Sworn_CrystalBeacon_Idle",
			PreAttackFx = "SwornVFX_Challenge_CocoonChargeFx",
			EndPreAttackFx = true,
		},
		Sounds = {
			FireSounds = { { Name = "/SFX/Enemy Sounds/HeavyRangedSplitterMiniboss/CrystalBeamFireStartBIG" } },
		},
	},
}

game.OverwriteTableKeys(game.WeaponData, SwornWeaponSetData)
game.OverwriteTableKeys(game.WeaponDataEnemies, SwornWeaponSetData)
for _, weaponData in pairs(SwornWeaponSetData) do
	if weaponData.InheritFrom then
		game.ProcessDataInheritance(weaponData, game.WeaponDataEnemies)
	end
end
