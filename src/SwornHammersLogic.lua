---@meta _
---@diagnostic disable: lowercase-global

-- =============================================================================
-- SWORN Weapon Hammers Runtime Mechanics (All 16 Aspects / 172 Unique Hammers)
-- Converts SWORN Unity hammer mechanics faithfully into Hades II systems:
--   * Sweetspot / distance scaling (CalculateDamageMultipliers)
--   * Flat & scaling resource bonuses (CalculateDamageAdditions)
--   * Bonus / replacement projectiles, waves, bolts, novas (OnWeaponFired)
--   * On-hit statuses, heals, mana, pulls, double triggers, Sow stacks (DamageEnemy)
--   * On-kill mana/heal/speed buffs (Kill wrap)
--   * Wall Slam bonus damage via native OnCollisionReaction + ImpactVelocity
-- =============================================================================

local SWORN_LIGHT_WEAPONS = {
	WeaponSworn = true,
	WeaponSworn2 = true,
	WeaponSworn3 = true,
	WeaponSworn4 = true,
	WeaponSwornCombo5 = true,
	WeaponSworn5 = true,
	WeaponSwornDash = true,
	WeaponSwornBow = true,
	WeaponSwornTome = true,
}

local SWORN_SPECIAL_WEAPONS = {
	WeaponSwornSpecial = true,
	WeaponSwornSpecial2 = true,
	WeaponSwornBlinkSpecial = true,
	WeaponSwornAnywhereSpecial = true,
}

local SWORN_PRIMARY_ATTACK_LIST = {
	"WeaponSworn",
	"WeaponSworn2",
	"WeaponSworn3",
	"WeaponSworn4",
	"WeaponSwornCombo5",
	"WeaponSworn5",
	"WeaponSwornDash",
	"WeaponSwornBow",
	"WeaponSwornTome",
}

-- Register custom SWORN hammer status effects safely in EffectData
if game.EffectData then
	game.OverwriteTableKeys(game.EffectData, {
		SwornSoftenVulnerable = {
			InheritFrom = { "BaseDebuff" },
			DisplaySuffix = "Softened",
			DataProperties = {
				Type = "DAMAGE_TAKEN",
				Duration = 1.0,
				Modifier = 1.30,
				Active = true,
			},
		},
		SwornArcaneAilment = {
			InheritFrom = { "BaseDebuff" },
			DisplaySuffix = "ArcaneAilment",
			DataProperties = {
				Type = "SPEED",
				Duration = 3.0,
				Modifier = 0.90,
				Active = true,
			},
		},
		SwornClawBleedDoT = {
			InheritFrom = { "NoSlowFrameEffect", "NoShakeEffect" },
			DisplaySuffix = "Bleed",
			DataProperties = {
				Type = "DAMAGE_OVER_TIME",
				Duration = 2.0,
				Cooldown = 0.5,
				Amount = 15,
				CanAffectInvulnerable = true,
			},
		},
		SwornIonizedMark = {
			InheritFrom = { "BaseDebuff" },
			DisplaySuffix = "Ionized",
			DataProperties = {
				Type = "SPEED",
				Duration = 60.0,
				Modifier = 0.98,
				Active = true,
			},
		},
	})
end

local function has_trait(name)
	return game.HeroHasTrait and game.HeroHasTrait(name)
end

local function get_hammer_state()
	if not game.CurrentRun then
		return { buffs = {} }
	end
	local st = game.CurrentRun.SwornHammerState
	if not st then
		st = {
			buffs = {},
			roomDamaged = false,
			sowStacks = 0,
			lastHeavySow = 0,
			heftyChain = 0,
			sniperStacks = 0,
			fivefoldHits = 0,
			fivefoldEmpowered = false,
			gauntletHitCount = {},
			cannonHeat = 0,
			cannonOverheated = false,
			cannonLastShotTime = 0,
			cannonCoolLoopToken = 0,
			bladesRemaining = 6,
			bladesMax = 6,
			halberdWasCharged = false,
			halberdStoredCharge = false,
			magicGuardHitDuringHeavy = false,
			magicGuardCharging = false,
			doubleEdgeReady = true,
			tomeChamberBonus = 0,
			killTimeRunning = false,
			anticipationRunning = false,
		}
		game.CurrentRun.SwornHammerState = st
	else
		st.buffs = st.buffs or {}
		st.gauntletHitCount = st.gauntletHitCount or {}
	end
	return st
end

local function set_timed_buff(key, duration, maxStacks)
	local st = get_hammer_state()
	local now = game._worldTimeUnmodified or os.clock()
	local cur = st.buffs[key]
	if maxStacks and maxStacks > 1 and cur and cur.expires > now then
		cur.stacks = math.min(maxStacks, (cur.stacks or 1) + 1)
		cur.expires = now + duration
	else
		st.buffs[key] = { stacks = 1, expires = now + duration }
	end
end

local function get_buff_stacks(key)
	local st = get_hammer_state()
	local b = st.buffs and st.buffs[key]
	if not b then
		return 0
	end
	local now = game._worldTimeUnmodified or os.clock()
	if b.expires <= now then
		st.buffs[key] = nil
		return 0
	end
	return b.stacks or 1
end

local function is_valid_hammer_enemy(enemy, hero)
	if not enemy or not enemy.ObjectId or enemy == hero or enemy.IsDead then
		return false
	end
	if not (game.IdExists and game.IdExists({ Id = enemy.ObjectId })) then
		return false
	end
	if game.IsUntargetable and game.IsUntargetable({ Id = enemy.ObjectId }) then
		return false
	end
	if enemy.TrainingTarget then
		return true
	end
	if enemy.SkipModifiers or enemy.DamageType == "Neutral" or enemy.FriendlyToPlayer then
		return false
	end
	return true
end

local function get_active_enemy_list(maxDist, originId)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not game.ActiveEnemies then
		return {}
	end
	local refId = originId or hero.ObjectId
	local out = {}
	for _, enemy in pairs(game.ActiveEnemies) do
		if is_valid_hammer_enemy(enemy, hero) then
			local d = game.GetDistance({ Id = refId, DestinationId = enemy.ObjectId }) or 99999
			if not maxDist or d <= maxDist then
				table.insert(out, { enemy = enemy, dist = d })
			end
		end
	end
	table.sort(out, function(a, b) return a.dist < b.dist end)
	return out
end

local function spawn_hammer_proj(projName, opts)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId then
		return
	end
	opts = opts or {}
	local angle = opts.angleDeg or game.GetAngle({ Id = hero.ObjectId })
	game.CreateProjectileFromUnit({
		Name = projName,
		Id = hero.ObjectId,
		DestinationId = opts.destId or hero.ObjectId,
		FireFromTarget = opts.fromTarget or false,
		Angle = angle,
		DamageMultiplier = opts.mult or 1.0,
		ScaleMultiplier = opts.scaleMult,
		BlastRadiusModifier = opts.radiusMult,
		Range = opts.range,
	})
end

local function trigger_temp_speed_buff(key, duration, maxStacks, atkSpeedBonus, moveSpeedBonus)
	local prev = get_buff_stacks(key)
	set_timed_buff(key, duration, maxStacks)
	local cur = get_buff_stacks(key)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId or not (game.thread and game.wait) then
		return
	end
	if maxStacks == 1 and prev > 0 then
		return
	end
	if maxStacks and cur > maxStacks then
		return
	end

	if moveSpeedBonus and moveSpeedBonus > 0 then
		local mMult = 1.0 + moveSpeedBonus
		game.SetUnitProperty({ Property = "Speed", Value = mMult, ValueChangeType = "Multiply", DestinationId = hero.ObjectId })
		game.thread(function()
			game.wait(duration)
			if hero.ObjectId and game.IdExists({ Id = hero.ObjectId }) then
				game.SetUnitProperty({ Property = "Speed", Value = 1.0 / mMult, ValueChangeType = "Multiply", DestinationId = hero.ObjectId })
			end
		end)
	end
	if atkSpeedBonus and atkSpeedBonus > 0 then
		local ctMult = 1.0 / (1.0 + atkSpeedBonus)
		for _, wn in ipairs(SWORN_PRIMARY_ATTACK_LIST) do
			game.SetWeaponProperty({ WeaponName = wn, DestinationId = hero.ObjectId, Property = "ChargeTime", Value = ctMult, ValueChangeType = "Multiply" })
			game.SetWeaponProperty({ WeaponName = wn, DestinationId = hero.ObjectId, Property = "Cooldown", Value = ctMult, ValueChangeType = "Multiply" })
		end
		game.thread(function()
			game.wait(duration)
			if hero.ObjectId and game.IdExists({ Id = hero.ObjectId }) then
				local inv = 1.0 / ctMult
				for _, wn in ipairs(SWORN_PRIMARY_ATTACK_LIST) do
					game.SetWeaponProperty({ WeaponName = wn, DestinationId = hero.ObjectId, Property = "ChargeTime", Value = inv, ValueChangeType = "Multiply" })
					game.SetWeaponProperty({ WeaponName = wn, DestinationId = hero.ObjectId, Property = "Cooldown", Value = inv, ValueChangeType = "Multiply" })
				end
			end
		end)
	end
end

local function flag_wall_slam_victim(victim, bonusDamage)
	if not victim then
		return
	end
	local now = game._worldTimeUnmodified or os.clock()
	victim.SwornWallSlamUntil = now + 0.50
	victim.SwornWallSlamDamage = math.max(victim.SwornWallSlamDamage or 0, bonusDamage or 60)
end

local function get_weapon_scale_and_blast(heroId, weaponName)
	local scaleMult, blastMult = 1.0, 1.0
	if heroId and game.GetWeaponProperty then
		local s = game.GetWeaponProperty({ Id = heroId, WeaponName = weaponName, Property = "ProjectileScaleMultiplier" })
		if type(s) == "number" and s > 0 then
			scaleMult = s
		end
		local b = game.GetWeaponProperty({ Id = heroId, WeaponName = weaponName, Property = "BlastRadiusMultiplier" })
		if type(b) == "number" and b > 0 then
			blastMult = b
		end
	end
	return scaleMult, blastMult
end

local function find_enemy_near_point(px, py, maxDist)
	if not game.GetLocation then
		return nil
	end
	local hero = game.CurrentRun and game.CurrentRun.Hero
	local limit = maxDist or 300
	local bestId, bestDist = nil, limit
	local seen = {}

	local function consider_enemy_id(eid)
		if not eid or eid <= 0 or seen[eid] then
			return
		end
		seen[eid] = true
		if hero and eid == hero.ObjectId then
			return
		end
		if not (game.IdExists and game.IdExists({ Id = eid })) then
			return
		end
		if game.IsUntargetable and game.IsUntargetable({ Id = eid }) then
			return
		end
		local enemy = game.ActiveEnemies and game.ActiveEnemies[eid]
		if enemy then
			if enemy.IsDead then
				return
			end
			if not enemy.TrainingTarget and (enemy.SkipModifiers or enemy.DamageType == "Neutral" or enemy.FriendlyToPlayer) then
				return
			end
		end
		local loc = game.GetLocation({ Id = eid })
		if loc and loc.X and loc.Y then
			local dx = loc.X - px
			local dy = loc.Y - py
			local d = math.sqrt(dx * dx + dy * dy)
			if d < bestDist then
				bestDist = d
				bestId = eid
			end
		end
	end

	-- 1. Check engine EnemyTeam near the original lightning location
	if game.GetClosestIds and game.SpawnObstacle and game.Destroy then
		local probe = game.SpawnObstacle({ Name = "InvisibleTarget", LocationX = px, LocationY = py })
		if probe and probe > 0 then
			local ids = game.GetClosestIds({
				Id = probe,
				DestinationName = "EnemyTeam",
				IgnoreInvulnerable = true,
				IgnoreHomingIneligible = true,
				Distance = limit,
			})
			game.Destroy({ Id = probe })
			if ids then
				for _, eid in pairs(ids) do
					consider_enemy_id(eid)
				end
			end
		end
	end

	-- 2. Also scan ActiveEnemies (ensures TrainingTarget like Schelemeus + all active enemies are included)
	if game.ActiveEnemies then
		for eid, enemy in pairs(game.ActiveEnemies) do
			if is_valid_hammer_enemy(enemy, hero) then
				consider_enemy_id(enemy.ObjectId or eid)
			end
		end
	end

	return bestId
end

local function create_mace_bolt_at(px, py, opts)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId or not game.IdExists({ Id = hero.ObjectId }) then
		return
	end
	opts = opts or {}

	local scaleMult, blastMult = get_weapon_scale_and_blast(hero.ObjectId, "WeaponSwornSpecial")
	local derivedProps = nil
	if game.GetDerivedPropertyChangeValues then
		local derived = game.GetDerivedPropertyChangeValues({
			ProjectileName = "MonkMaceSpecialThunderLine",
			WeaponName = "WeaponSwornSpecial",
			Type = "Projectile",
		})
		derivedProps = derived and derived.PropertyChanges or nil
	end

	local function strike_bolt_at(origX, origY, dmgMult)
		if not hero.ObjectId or not game.IdExists({ Id = hero.ObjectId }) then
			return
		end
		local snapEnemyId = nil
		if has_trait("SwornHammer_Mace_LightningRod") then
			snapEnemyId = find_enemy_near_point(origX, origY, 300)
		end

		if snapEnemyId and game.IdExists({ Id = snapEnemyId }) then
			game.CreateProjectileFromUnit({
				Name = "MonkMaceSpecialThunderLine",
				WeaponName = "WeaponSwornSpecial",
				Id = hero.ObjectId,
				DestinationId = snapEnemyId,
				FireFromTarget = true,
				DataProperties = derivedProps,
				DamageMultiplier = dmgMult or 1.0,
				ScaleMultiplier = scaleMult,
				BlastRadiusModifier = blastMult,
			})
			return
		end

		local marker = game.SpawnObstacle({ Name = "InvisibleTarget", LocationX = origX, LocationY = origY })
		if marker and marker > 0 then
			game.CreateProjectileFromUnit({
				Name = "MonkMaceSpecialThunderLine",
				WeaponName = "WeaponSwornSpecial",
				Id = hero.ObjectId,
				DestinationId = marker,
				FireFromTarget = true,
				DataProperties = derivedProps,
				DamageMultiplier = dmgMult or 1.0,
				ScaleMultiplier = scaleMult,
				BlastRadiusModifier = blastMult,
			})
			if game.thread and game.wait then
				game.thread(function()
					game.wait(0.15)
					if game.IdExists and game.IdExists({ Id = marker }) then
						game.Destroy({ Id = marker })
					end
				end)
			else
				game.Destroy({ Id = marker })
			end
		end
	end

	strike_bolt_at(px, py, opts.mult or 1.0)

	if opts.allowEcho and has_trait("SwornHammer_Mace_EchoStrike") and game.thread and game.wait then
		local luck = (game.GetTotalHeroTraitValue and game.GetTotalHeroTraitValue("LuckMultiplier", { IsMultiplier = true })) or 1.0
		if game.RandomChance(0.50 * luck) then
			game.thread(function()
				game.wait(0.14)
				strike_bolt_at(px, py, opts.mult or 1.0)
			end)
		end
	end
end

local function fire_mace_bolt_line(distances, interval, allowEcho)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId or not game.GetLocation then
		return
	end
	local hloc = game.GetLocation({ Id = hero.ObjectId })
	if not hloc or not hloc.X or not hloc.Y then
		return
	end
	local angleRad = math.rad(game.GetAngle({ Id = hero.ObjectId }) or 0)
	local pts = {}
	for _, dist in ipairs(distances) do
		local off = game.CalcOffset and game.CalcOffset(angleRad, dist) or { X = math.cos(angleRad) * dist, Y = -math.sin(angleRad) * dist }
		table.insert(pts, { x = hloc.X + off.X, y = hloc.Y + off.Y })
	end
	if #pts == 0 then
		return
	end
	create_mace_bolt_at(pts[1].x, pts[1].y, { allowEcho = allowEcho })
	if #pts > 1 and game.thread and game.wait then
		game.thread(function()
			for i = 2, #pts do
				game.wait(interval)
				if not hero.ObjectId or not game.IdExists({ Id = hero.ObjectId }) then
					break
				end
				create_mace_bolt_at(pts[i].x, pts[i].y, { allowEcho = allowEcho })
			end
		end)
	end
end

local function start_scythe_killing_time_loop()
	local st = get_hammer_state()
	if st.killTimeRunning or not (game.thread and game.wait) then
		return
	end
	st.killTimeRunning = true
	game.thread(function()
		while game.CurrentRun and game.CurrentRun.Hero and has_trait("SwornHammer_Scythe_KillingTime") do
			game.wait(1.5)
			if not (game.CurrentRun and game.CurrentRun.Hero and has_trait("SwornHammer_Scythe_KillingTime")) then
				break
			end
			local curSt = get_hammer_state()
			curSt.sowStacks = math.min(20, (curSt.sowStacks or 0) + 1)
		end
		if game.CurrentRun and game.CurrentRun.SwornHammerState then
			game.CurrentRun.SwornHammerState.killTimeRunning = false
		end
	end)
end

-- =============================================================================
-- Rook Hand Cannon Overheating Mechanic + HUD Gauge UI
-- =============================================================================
local CANNON_HEAT_PER_SHOT = 20
local CANNON_HEAT_EX_SHOT = 30
local CANNON_COOL_DELAY = 0.45
local CANNON_COOL_RATE = 26
local CANNON_OVERHEAT_COOL_RATE = 34
local CANNON_LOCKED_WEAPONS = { "WeaponSworn", "WeaponSwornDash", "WeaponSworn5" }

local function set_cannon_primary_enabled(enabled)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId or not game.IdExists({ Id = hero.ObjectId }) then
		return
	end
	if enabled and game.SessionMapState and game.SessionMapState.WeaponsDisabled then
		return
	end
	for _, wn in ipairs(CANNON_LOCKED_WEAPONS) do
		if hero.Weapons and hero.Weapons[wn] then
			if enabled and wn == "WeaponSworn5" and (has_trait("StaffMonkAspect") or has_trait("StaffMonkMaceAspect") or has_trait("StaffMonkChimesAspect")) then
				game.SetWeaponProperty({ WeaponName = wn, DestinationId = hero.ObjectId, Property = "Enabled", Value = false })
			else
				game.SetWeaponProperty({ WeaponName = wn, DestinationId = hero.ObjectId, Property = "Enabled", Value = enabled })
			end
		end
	end
end

local function destroy_cannon_heat_ui()
	if not game.ScreenAnchors then
		return
	end
	local ids = {}
	if game.ScreenAnchors.SwornCannonHeatBack then
		table.insert(ids, game.ScreenAnchors.SwornCannonHeatBack)
		game.ScreenAnchors.SwornCannonHeatBack = nil
	end
	if game.ScreenAnchors.SwornCannonHeatFill then
		table.insert(ids, game.ScreenAnchors.SwornCannonHeatFill)
		game.ScreenAnchors.SwornCannonHeatFill = nil
	end
	if #ids > 0 and game.Destroy then
		game.Destroy({ Ids = ids })
	end
end

local function update_cannon_heat_ui(forceShow)
	if not game.CurrentRun or not game.CurrentRun.Hero or not has_trait("__SwornDisabledSliceAspect") then
		destroy_cannon_heat_ui()
		return
	end
	if not (game.ShowingCombatUI or forceShow) then
		return
	end
	if not (game.ScreenAnchors and game.CreateScreenObstacle) then
		return
	end
	local anchors = game.ScreenAnchors
	local backId = anchors.SwornCannonHeatBack
	local fillId = anchors.SwornCannonHeatFill
	local barX = 325
	local barY = (game.ScreenHeight or 1080) - 142
	if not backId or not game.IdExists({ Id = backId }) then
		backId = game.CreateScreenObstacle({
			Name = "BlankObstacle",
			Group = "HUD_Main",
			X = barX,
			Y = barY,
		})
		anchors.SwornCannonHeatBack = backId
		game.SetScale({ Id = backId, Fraction = 0.5 })
		game.SetAnimation({ Name = "HealthBarFill", DestinationId = backId })
		game.SetAnimationFrameTarget({ Name = "HealthBarFill", Fraction = 0, DestinationId = backId, Instant = true })
		game.SetColor({ Id = backId, Color = { 24, 18, 20, 220 } })
		game.CreateTextBox({
			Id = backId,
			Text = "HEAT 0%",
			Font = "NumericP22UndergroundSCHeavy",
			FontSize = 20,
			OffsetX = 0,
			OffsetY = -1,
			Color = { 255, 240, 215, 255 },
			OutlineColor = { 18, 14, 14, 255 },
			OutlineThickness = 2,
			ShadowRed = 0.1,
			ShadowGreen = 0.1,
			ShadowBlue = 0.1,
			ShadowAlpha = 1.0,
			ShadowBlur = 1,
			ShadowOffset = { 0, 2 },
			Justification = "Center",
		})
	end
	if not fillId or not game.IdExists({ Id = fillId }) then
		fillId = game.CreateScreenObstacle({
			Name = "BlankObstacle",
			Group = "HUD_Main",
			X = barX,
			Y = barY,
		})
		anchors.SwornCannonHeatFill = fillId
		game.SetScale({ Id = fillId, Fraction = 0.5 })
		game.SetAnimation({ Name = "HealthBarFill", DestinationId = fillId })
	end

	local st = get_hammer_state()
	local heat = math.max(0, math.min(100, st.cannonHeat or 0))
	local frac = heat / 100.0
	local alpha = (game.ConfigOptionCache and game.ConfigOptionCache.HUDOpacity) or 1.0
	game.SetAlpha({ Ids = { backId, fillId }, Fraction = alpha, Duration = 0 })
	game.SetAnimationFrameTarget({ Name = "HealthBarFill", Fraction = 1.0 - frac, DestinationId = fillId, Instant = true })

	local barColor
	local label
	if st.cannonOverheated then
		local pulse = 0.5 + 0.5 * math.sin((game._worldTimeUnmodified or 0) * 14)
		barColor = { 255, math.floor(30 + 60 * pulse), 25, 255 }
		label = string.format("OVERHEATED! %d%%", math.ceil(heat))
	elseif heat >= 60 then
		barColor = { 255, 92, 24, 255 }
		label = string.format("HEAT %d%%", math.floor(heat + 0.5))
	else
		barColor = { 255, 175, 50, 255 }
		label = string.format("HEAT %d%%", math.floor(heat + 0.5))
	end
	game.SetColor({ Id = fillId, Color = barColor })
	game.ModifyTextBox({ Id = backId, Text = label })
end

local function hide_cannon_heat_ui()
	if not game.ScreenAnchors then
		return
	end
	local ids = {}
	if game.ScreenAnchors.SwornCannonHeatBack and game.IdExists({ Id = game.ScreenAnchors.SwornCannonHeatBack }) then
		table.insert(ids, game.ScreenAnchors.SwornCannonHeatBack)
	end
	if game.ScreenAnchors.SwornCannonHeatFill and game.IdExists({ Id = game.ScreenAnchors.SwornCannonHeatFill }) then
		table.insert(ids, game.ScreenAnchors.SwornCannonHeatFill)
	end
	if #ids > 0 and game.SetAlpha then
		game.SetAlpha({ Ids = ids, Fraction = 0, Duration = 0.15 })
	end
end

local function ensure_cannon_cool_loop()
	if not (game.thread and game.wait) then
		return
	end
	local st = get_hammer_state()
	if st.cannonCoolRunning then
		return
	end
	st.cannonCoolLoopToken = (st.cannonCoolLoopToken or 0) + 1
	local myToken = st.cannonCoolLoopToken
	st.cannonCoolRunning = true
	game.thread(function()
		local dt = 0.05
		while game.CurrentRun and game.CurrentRun.Hero and has_trait("__SwornDisabledSliceAspect") do
			game.wait(dt)
			local curSt = get_hammer_state()
			if curSt.cannonCoolLoopToken ~= myToken or not has_trait("__SwornDisabledSliceAspect") then
				break
			end
			local now = game._worldTimeUnmodified or os.clock()
			if curSt.cannonOverheated then
				curSt.cannonHeat = math.max(0, (curSt.cannonHeat or 0) - CANNON_OVERHEAT_COOL_RATE * dt)
				if curSt.cannonHeat <= 0 then
					curSt.cannonHeat = 0
					curSt.cannonOverheated = false
					set_cannon_primary_enabled(true)
					local hero = game.CurrentRun and game.CurrentRun.Hero
					if hero and hero.ObjectId and game.PlaySound then
						game.PlaySound({ Name = "/SFX/Player Sounds/ZagreusGunReloadComplete", Id = hero.ObjectId })
					end
				end
				update_cannon_heat_ui(false)
			elseif (curSt.cannonHeat or 0) > 0 then
				if (now - (curSt.cannonLastShotTime or 0)) >= CANNON_COOL_DELAY then
					curSt.cannonHeat = math.max(0, (curSt.cannonHeat or 0) - CANNON_COOL_RATE * dt)
					update_cannon_heat_ui(false)
				end
			else
				break
			end
		end
		if game.CurrentRun and game.CurrentRun.SwornHammerState and game.CurrentRun.SwornHammerState.cannonCoolLoopToken == myToken then
			game.CurrentRun.SwornHammerState.cannonCoolRunning = false
		end
	end)
end

function game.SwornSyncCannonHeatUI()
	local st = get_hammer_state()
	if has_trait("__SwornDisabledSliceAspect") then
		if st.cannonOverheated then
			set_cannon_primary_enabled(false)
		else
			set_cannon_primary_enabled(true)
		end
		update_cannon_heat_ui(true)
		if (st.cannonHeat or 0) > 0 or st.cannonOverheated then
			ensure_cannon_cool_loop()
		end
	else
		st.cannonHeat = 0
		st.cannonOverheated = false
		st.cannonCoolLoopToken = (st.cannonCoolLoopToken or 0) + 1
		st.cannonCoolRunning = false
		set_cannon_primary_enabled(true)
		destroy_cannon_heat_ui()
	end
end

local function apply_tome_ancient_enchantment_buff(hero)
	if not hero or not hero.ObjectId or not game.IdExists or not game.IdExists({ Id = hero.ObjectId }) then
		return
	end
	local st = get_hammer_state()
	-- Exact SWORN base duration from 'Tome - Heavy Buff (weapon blessing)': duration = 5.0s, percentDamageIncrease = 0.25
	set_timed_buff("ancient_enchantment", 5.0, 1)
	st.ancientEnchantToken = (st.ancientEnchantToken or 0) + 1
	local myToken = st.ancientEnchantToken
	if game.RemoveOutgoingDamageModifier then
		game.RemoveOutgoingDamageModifier(hero, "SwornTomeAncientEnchantment")
	end
	if game.AddOutgoingDamageModifier then
		game.AddOutgoingDamageModifier(hero, {
			Name = "SwornTomeAncientEnchantment",
			ValidWeaponsLookup = {
				WeaponSworn = true,
				WeaponSworn2 = true,
				WeaponSworn3 = true,
				WeaponSworn4 = true,
				WeaponSwornCombo5 = true,
				WeaponSworn5 = true,
				WeaponSwornDash = true,
				WeaponSwornBow = true,
				WeaponSwornTome = true,
			},
			ValidWeaponMultiplier = 1.25,
			Multiplicative = true,
		})
	end
	if game.StopAnimation and game.CreateAnimation then
		game.StopAnimation({ Name = "MonkTomeAncientEnchantBuffFx", DestinationId = hero.ObjectId })
		game.CreateAnimation({ Name = "MonkTomeAncientEnchantBuffFx", DestinationId = hero.ObjectId })
	end
	if game.PlaySound then
		game.PlaySound({ Name = "/SFX/Player Sounds/MelDashPressPoof", Id = hero.ObjectId })
	end
	if game.thread and game.wait then
		local hId = hero.ObjectId
		game.thread(function()
			game.wait(5.0)
			local curSt = get_hammer_state()
			if curSt.ancientEnchantToken == myToken then
				local curHero = game.CurrentRun and game.CurrentRun.Hero
				if curHero and game.RemoveOutgoingDamageModifier then
					game.RemoveOutgoingDamageModifier(curHero, "SwornTomeAncientEnchantment")
				end
				if hId and game.IdExists and game.IdExists({ Id = hId }) and game.StopAnimation then
					game.StopAnimation({ Name = "MonkTomeAncientEnchantBuffFx", DestinationId = hId })
				end
			end
		end)
	end
end

local function check_tome_ancient_enchantment_at(hero, tx, ty)
	if not hero or not hero.ObjectId or not tx or not ty or not has_trait("SwornHammer_Tome_AncientEnchantment") then
		return
	end
	local _, blastMult = get_weapon_scale_and_blast(hero.ObjectId, "WeaponSwornAnywhereSpecial")
	local effRad = 250 * (blastMult or 1.0)
	local heroLoc = game.GetLocation and game.GetLocation({ Id = hero.ObjectId })
	if not heroLoc then
		return
	end
	local dx = (heroLoc.X or 0) - tx
	local dy = ((heroLoc.Y or 0) - ty) / 0.6
	if (dx * dx + dy * dy) <= (effRad * effRad) then
		apply_tome_ancient_enchantment_buff(hero)
	end
end

function game.SwornOnTomeSpecialAimHold(triggerArgs, weaponData)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId or not has_trait("SwornHammer_Tome_Anticipation") then
		return
	end
	local st = get_hammer_state()
	if st.anticipationRunning or not (game.thread and game.wait) then
		return
	end
	st.anticipationRunning = true
	local token = (st.anticipationToken or 0) + 1
	st.anticipationToken = token
	game.thread(function()
		for _ = 1, 14 do
			game.wait(0.35)
			if st.anticipationToken ~= token then
				break
			end
			local curHero = game.CurrentRun and game.CurrentRun.Hero
			if not curHero or not curHero.ObjectId or not game.IdExists({ Id = curHero.ObjectId }) then
				break
			end
			if game.GetWeaponChargeFraction and game.GetWeaponChargeFraction({ Name = "WeaponSwornAnywhereSpecial" }) <= 0 then
				break
			end
			spawn_hammer_proj("SwornHammerTomePrefireBolt", { angleDeg = game.GetAngle({ Id = curHero.ObjectId }) })
		end
		if st.anticipationToken == token then
			st.anticipationRunning = false
		end
	end)
end

function game.SwornOnAnywhereSpecialFired(owner, weaponData, functionArgs, triggerArgs)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId or not (hero.Weapons and hero.Weapons.WeaponSworn) then
		return
	end
	local st = get_hammer_state()
	st.anticipationToken = (st.anticipationToken or 0) + 1
	st.anticipationRunning = false
	local tx = triggerArgs and (triggerArgs.ProjectileX or triggerArgs.LocationX)
	local ty = triggerArgs and (triggerArgs.ProjectileY or triggerArgs.LocationY)
	if not tx or not ty then
		return
	end
	if has_trait("StaffMonkTomeAspect") then
		local projName = "MonkTomeChargedBlast"
		local scaleMult, blastMult = get_weapon_scale_and_blast(hero.ObjectId, "WeaponSwornAnywhereSpecial")
		st.tomeAnywhereFiredAt = game._worldTimeUnmodified or os.clock()
		check_tome_ancient_enchantment_at(hero, tx, ty)
		if has_trait("SwornHammer_Tome_PaperStorm") then
			local offsets = { { -115, 55 }, { 115, -55 } }
			local function drop_tome_at(x, y)
				local marker = game.SpawnObstacle({ Name = "InvisibleTarget", LocationX = x, LocationY = y })
				if marker and marker > 0 then
					local dataProps = nil
					if (scaleMult and scaleMult ~= 1.0) or (blastMult and blastMult ~= 1.0) then
						dataProps = { Scale = scaleMult or 1.0, DamageRadius = 250 * (blastMult or 1.0) }
					end
					st.tomePaperStormSpawning = true
					game.CreateProjectileFromUnit({
						Name = projName,
						Id = hero.ObjectId,
						DestinationId = marker,
						FireFromTarget = true,
						DamageMultiplier = 0.60,
						DataProperties = dataProps,
					})
					st.tomePaperStormSpawning = false
					game.Destroy({ Id = marker })
					check_tome_ancient_enchantment_at(hero, x, y)
				end
			end
			if game.thread and game.wait then
				game.thread(function()
					for _, off in ipairs(offsets) do
						game.wait(0.08)
						if not hero.ObjectId or not game.IdExists({ Id = hero.ObjectId }) then
							return
						end
						drop_tome_at(tx + off[1], ty + off[2])
					end
				end)
			else
				for _, off in ipairs(offsets) do
					drop_tome_at(tx + off[1], ty + off[2])
				end
			end
		end
		return
	end
	local function drop_bomb_at(x, y, mult)
		local marker = game.SpawnObstacle({ Name = "InvisibleTarget", LocationX = x, LocationY = y })
		if marker and marker > 0 then
			game.CreateProjectileFromUnit({
				Name = "VigilanteBowBomb",
				Id = hero.ObjectId,
				DestinationId = marker,
				FireFromTarget = true,
				DamageMultiplier = mult or 1.0,
			})
			game.Destroy({ Id = marker })
		end
	end
	if has_trait("SwornHammer_Bow_DeepQuiver") then
		drop_bomb_at(tx + 95, ty, 0.85)
	end
	if has_trait("SwornHammer_Bow_RainOfArrows") then
		drop_bomb_at(tx - 110, ty + 45, 0.85)
		drop_bomb_at(tx + 110, ty - 45, 0.85)
	end
end

local function handle_sworn_weapon_fired(weaponName)
	local hero = game.CurrentRun and game.CurrentRun.Hero
	if not hero or not hero.ObjectId or not (hero.Weapons and hero.Weapons.WeaponSworn) then
		return
	end
	local st = get_hammer_state()
	local angle = game.GetAngle({ Id = hero.ObjectId })
	local isLight = SWORN_LIGHT_WEAPONS[weaponName] == true
	local isSpecial = SWORN_SPECIAL_WEAPONS[weaponName] == true

	if weaponName == "WeaponCast" then
		if has_trait("SwornHammer_Scythe_DeathlyCaster") then
			set_timed_buff("deathly_caster", 8.0, 1)
		end
		if has_trait("SwornHammer_ArcaneBlade_SpellWeaver") then
			set_timed_buff("spell_weaver", 8.0, 5)
		end
		if has_trait("SwornHammer_BoStaff_UnendingTorrent") then
			trigger_temp_speed_buff("unending_torrent", 3.0, 1, 0.40, 0)
		end
		return
	end

	if weaponName == "WeaponBlink" then
		if has_trait("SwornHammer_HandCannon_AgileWindup") then
			trigger_temp_speed_buff("agile_windup", 2.0, 1, 0.25, 0)
		end
		if has_trait("SwornHammer_Halberd_LockIn") and st.halberdWasCharged then
			st.halberdStoredCharge = true
			st.halberdWasCharged = false
		end
		return
	end

	if not isLight and not isSpecial then
		return
	end

	-- === VIGILANTE SWORD ===
	if isLight and has_trait("SwornHammer_Sword_BladeWave") then
		spawn_hammer_proj("SwornHammerSwordWave", { angleDeg = angle })
	end
	if isSpecial and has_trait("SwornHammer_Sword_HonedEcho") then
		spawn_hammer_proj("SwornHammerSwordWave", { angleDeg = angle, mult = 1.4 })
	end
	if isSpecial and has_trait("SwornHammer_Sword_Hurricane") then
		spawn_hammer_proj("SwornHammerSwordVortex", { angleDeg = angle })
		if game.thread and game.wait then
			game.thread(function()
				for _ = 1, 3 do
					game.wait(0.45)
					if hero.ObjectId and game.IdExists({ Id = hero.ObjectId }) then
						spawn_hammer_proj("SwornHammerSwordVortex", { angleDeg = game.GetAngle({ Id = hero.ObjectId }), mult = 0.85 })
					end
				end
			end)
		end
	end
	if isSpecial and has_trait("SwornHammer_Sword_Magnesis") then
		for _, item in ipairs(get_active_enemy_list(540)) do
			local pullAng = game.GetAngleBetween({ Id = item.enemy.ObjectId, DestinationId = hero.ObjectId })
			game.ApplyForce({ Id = item.enemy.ObjectId, Speed = 580, Angle = pullAng })
		end
	end
	if isSpecial and has_trait("SwornHammer_Sword_DoubleEdge") then
		if st.doubleEdgeReady then
			st.doubleEdgeReady = false
			game.SetWeaponProperty({ WeaponName = "WeaponSwornSpecial", DestinationId = hero.ObjectId, Property = "Cooldown", Value = 0.08 })
			if game.thread and game.wait then
				game.thread(function()
					game.wait(0.75)
					if game.CurrentRun and game.CurrentRun.SwornHammerState then
						game.CurrentRun.SwornHammerState.doubleEdgeReady = true
					end
				end)
			end
		else
			game.SetWeaponProperty({ WeaponName = "WeaponSwornSpecial", DestinationId = hero.ObjectId, Property = "Cooldown", Value = 0.75 })
		end
	end

	-- === VIGILANTE BOW ===
	if isSpecial and weaponName ~= "WeaponSwornAnywhereSpecial" and has_trait("SwornHammer_Bow_DeepQuiver") then
		spawn_hammer_proj("VigilanteBowBomb", { angleDeg = angle + 10 })
	end
	if isSpecial and weaponName ~= "WeaponSwornAnywhereSpecial" and has_trait("SwornHammer_Bow_RainOfArrows") then
		spawn_hammer_proj("VigilanteBowBomb", { angleDeg = angle - 12 })
		spawn_hammer_proj("VigilanteBowBomb", { angleDeg = angle + 12 })
	end

	-- === VIGILANTE BOSTAFF ===
	if weaponName == "WeaponSwornCombo5" and has_trait("SwornHammer_BoStaff_CoiledSerpent") then
		game.ApplyForce({ Id = hero.ObjectId, Speed = 520, Angle = angle })
	end
	if isSpecial and has_trait("SwornHammer_BoStaff_AboveItAll") then
		game.SetPlayerInvulnerable("SwornBoStaffAboveItAll")
		if game.thread and game.wait then
			game.thread(function()
				game.wait(0.45)
				game.SetPlayerVulnerable("SwornBoStaffAboveItAll")
			end)
		end
	end

	-- === VIGILANTE CHAKRAMS ===
	if isLight and has_trait("SwornHammer_Chakrams_SpareBlade") then
		spawn_hammer_proj("SwornHammerChakramMini", { angleDeg = angle + 12, mult = 0.9 })
	end
	if isLight and has_trait("SwornHammer_Chakrams_SerratedReturn") and game.thread and game.wait then
		game.thread(function()
			game.wait(0.42)
			if hero.ObjectId and game.IdExists({ Id = hero.ObjectId }) then
				spawn_hammer_proj("SwornHammerBladeBurst", { mult = 0.50 })
			end
		end)
	end
	if isSpecial and (has_trait("SwornHammer_Chakrams_Pirouette") or has_trait("SwornHammer_Chakrams_RazorDance") or has_trait("SwornHammer_Chakrams_WhirlingSteel")) then
		local extra = 0
		if has_trait("SwornHammer_Chakrams_Pirouette") then extra = extra + 1 end
		if has_trait("SwornHammer_Chakrams_RazorDance") then extra = extra + 1 end
		if has_trait("SwornHammer_Chakrams_WhirlingSteel") then extra = extra + 2 end
		if game.thread and game.wait then
			game.thread(function()
				for _ = 1, extra do
					game.wait(0.16)
					if hero.ObjectId and game.IdExists({ Id = hero.ObjectId }) then
						spawn_hammer_proj("VigilanteChakramSpin", { angleDeg = game.GetAngle({ Id = hero.ObjectId }), mult = 0.85 })
					end
				end
			end)
		end
	end

	-- === ROOK GREATHAMMER ===
	if weaponName == "WeaponSworn3" and has_trait("SwornHammer_GreatHammer_EarthShaker") then
		for step = 1, 3 do
			spawn_hammer_proj("SwornHammerHammerShockwave", { angleDeg = angle, range = step * 160 })
		end
	end
	if weaponName == "WeaponSwornDash" and has_trait("SwornHammer_GreatHammer_SpinningLunge") then
		spawn_hammer_proj("RookHammerSpin", { angleDeg = angle })
	end
	if isSpecial then
		local extraSpins = 0
		if has_trait("SwornHammer_GreatHammer_SolidFoundation") then extraSpins = extraSpins + 1 end
		if has_trait("SwornHammer_GreatHammer_FullyWound") then extraSpins = extraSpins + 1 end
		if has_trait("SwornHammer_GreatHammer_SpringLoaded") then extraSpins = extraSpins + 1 end
		if has_trait("SwornHammer_GreatHammer_LetItRip") then extraSpins = extraSpins + 2 end
		if extraSpins > 0 and game.thread and game.wait then
			local speedDelay = has_trait("SwornHammer_GreatHammer_InertialStrength") and 0.12 or 0.18
			game.thread(function()
				for _ = 1, extraSpins do
					game.wait(speedDelay)
					if hero.ObjectId and game.IdExists({ Id = hero.ObjectId }) then
						spawn_hammer_proj("RookHammerSpin", { angleDeg = game.GetAngle({ Id = hero.ObjectId }) })
					end
				end
				if has_trait("SwornHammer_GreatHammer_DigYourHeelsIn") and hero.ObjectId and game.IdExists({ Id = hero.ObjectId }) then
					for i = 0, 7 do
						spawn_hammer_proj("SwornHammerHammerShockwave", { angleDeg = i * 45, mult = 0.5 + 0.25 * extraSpins })
					end
				end
			end)
		elseif has_trait("SwornHammer_GreatHammer_DigYourHeelsIn") then
			for i = 0, 7 do
				spawn_hammer_proj("SwornHammerHammerShockwave", { angleDeg = i * 45, mult = 0.65 })
			end
		end
	end

	-- === ROOK HANDCANNON ===
	if isLight and has_trait("__SwornDisabledSliceAspect") then
		local now = game._worldTimeUnmodified or os.clock()
		local delta = (weaponName == "WeaponSworn5") and CANNON_HEAT_EX_SHOT or CANNON_HEAT_PER_SHOT
		st.cannonHeat = math.min(100, (st.cannonHeat or 0) + delta)
		st.cannonLastShotTime = now
		if st.cannonHeat >= 100 and not st.cannonOverheated then
			st.cannonOverheated = true
			set_cannon_primary_enabled(false)
			if game.PlaySound then
				game.PlaySound({ Name = "/SFX/Player Sounds/ZagreusGunReloadStart", Id = hero.ObjectId })
			end
			if game.InCombatTextArgs then
				game.thread(game.InCombatTextArgs, { TargetId = hero.ObjectId, Text = "OVERHEATED!", Duration = 1.1, OffsetY = -120, Color = { 255, 65, 35, 255 } })
			end
		end
		update_cannon_heat_ui(true)
		ensure_cannon_cool_loop()
	end
	if isLight and has_trait("SwornHammer_HandCannon_TripleBarrage") then
		spawn_hammer_proj("SwornHammerCannonShrapnel", { angleDeg = angle - 16, mult = 0.5 })
		spawn_hammer_proj("SwornHammerCannonShrapnel", { angleDeg = angle + 16, mult = 0.5 })
	end
	if isSpecial and has_trait("SwornHammer_HandCannon_AirCooling") and has_trait("__SwornDisabledSliceAspect") then
		st.cannonHeat = math.max(0, (st.cannonHeat or 0) * 0.6)
		if st.cannonOverheated and st.cannonHeat <= 0 then
			st.cannonOverheated = false
			set_cannon_primary_enabled(true)
		end
		update_cannon_heat_ui(true)
	end

	-- === ROOK HALBERD ===
	if weaponName == "WeaponSworn5" and has_trait("SwornHammer_Halberd_LockIn") then
		st.halberdWasCharged = true
	end
	if isSpecial and has_trait("SwornHammer_Halberd_ToThePoint") then
		spawn_hammer_proj("SwornHammerHalberdWave", { angleDeg = angle, mult = 0.85 })
	end
	if isSpecial and has_trait("SwornHammer_Halberd_Stinger") then
		game.ApplyForce({ Id = hero.ObjectId, Speed = 500, Angle = angle })
	end

	-- === ROOK GAUNTLETS ===
	if weaponName == "WeaponSworn5" and has_trait("SwornHammer_Gauntlets_FlyingFists") then
		game.ApplyForce({ Id = hero.ObjectId, Speed = 640, Angle = angle })
		spawn_hammer_proj("SwornHammerGauntletShockwave", { angleDeg = angle, mult = 1.25 })
	end
	if isSpecial and has_trait("SwornHammer_Gauntlets_HeavyHanded") then
		spawn_hammer_proj("SwornHammerGauntletShockwave", { angleDeg = angle, mult = 1.35 })
	end

	-- === SPECTER ARCANE ORB ===
	if isSpecial and has_trait("SwornHammer_ArcaneOrb_ScatterBolts") then
		for i = 0, 9 do
			spawn_hammer_proj("SwornHammerOrbScatterBolt", { angleDeg = i * 36, mult = 0.55 })
		end
	end
	if isSpecial and has_trait("SwornHammer_ArcaneOrb_ArcaneBombardment") then
		spawn_hammer_proj("SpecterOrbNova", { angleDeg = angle - 22, mult = 0.75 })
		spawn_hammer_proj("SpecterOrbNova", { angleDeg = angle + 22, mult = 0.75 })
	end
	if isSpecial and has_trait("SwornHammer_ArcaneOrb_GravityWell") then
		for _, item in ipairs(get_active_enemy_list(520)) do
			local pullAng = game.GetAngleBetween({ Id = item.enemy.ObjectId, DestinationId = hero.ObjectId })
			game.ApplyForce({ Id = item.enemy.ObjectId, Speed = 520, Angle = pullAng })
		end
	end
	if isLight and has_trait("SwornHammer_ArcaneOrb_HomingBolts") then
		spawn_hammer_proj("SwornHammerOrbHomingBolt", { angleDeg = angle, mult = 0.35 })
	end

	-- === SPECTER SCYTHE ===
	if isSpecial and has_trait("SwornHammer_Scythe_Reaper") then
		spawn_hammer_proj("SwornHammerScytheSweep", { angleDeg = angle })
	end
	if isSpecial and not has_trait("SwornHammer_Scythe_Harvest") then
		st.lastHeavySow = st.sowStacks or 0
		st.sowStacks = 0
	elseif isSpecial then
		st.lastHeavySow = st.sowStacks or 0
	end

	-- === SPECTER ARCANE BLADE ===
	if isLight then
		st.bladesRemaining = (st.bladesRemaining or st.bladesMax) - 1
		if st.bladesRemaining <= 0 then
			if has_trait("SwornHammer_ArcaneBlade_TripleFinale") then
				spawn_hammer_proj("SpecterBladeThrow", { angleDeg = angle - 8 })
				spawn_hammer_proj("SpecterBladeThrow", { angleDeg = angle + 8 })
			end
			if has_trait("SwornHammer_ArcaneBlade_Creation") then
				spawn_hammer_proj("SwornHammerBladeBurst", { mult = 1.0 })
			end
			if has_trait("SwornHammer_ArcaneBlade_ArcaneRecall") then
				for _, item in ipairs(get_active_enemy_list(700)) do
					spawn_hammer_proj("SpecterBladeThrow", {
						destId = item.enemy.ObjectId,
						fromTarget = true,
						angleDeg = game.GetAngleBetween({ Id = item.enemy.ObjectId, DestinationId = hero.ObjectId }),
						mult = 0.75,
					})
				end
			end
			local extraB = (has_trait("SwornHammer_ArcaneBlade_DeadlyDuo") and 2 or 0) + (has_trait("SwornHammer_ArcaneBlade_KnifeStorm") and 2 or 0)
			st.bladesMax = 6 + extraB
			st.bladesRemaining = st.bladesMax
		end
	end
	if isSpecial then
		if has_trait("SwornHammer_ArcaneBlade_MysticSmash") then
			spawn_hammer_proj("SwornHammerBladeSmash", { angleDeg = angle })
		elseif has_trait("SwornHammer_ArcaneBlade_WeavingSlashes") and game.thread and game.wait then
			game.thread(function()
				game.wait(0.14)
				if hero.ObjectId and game.IdExists({ Id = hero.ObjectId }) then
					spawn_hammer_proj("SpecterBladeStorm", { angleDeg = game.GetAngle({ Id = hero.ObjectId }), mult = 0.75 })
				end
			end)
		end
		if has_trait("SwornHammer_ArcaneBlade_AdeptChanneler") and game.thread and game.wait then
			game.thread(function()
				for _ = 1, 2 do
					game.wait(0.25)
					if hero.ObjectId and game.IdExists({ Id = hero.ObjectId }) then
						spawn_hammer_proj("SpecterBladeThrow", { angleDeg = game.GetAngle({ Id = hero.ObjectId }), mult = 0.8 })
					end
				end
			end)
		end
	end

	-- === MONK MACE ===
	if weaponName == "WeaponSwornDash" and has_trait("SwornHammer_Mace_Discharge") then
		local dists = has_trait("SwornHammer_Mace_ThunderousCall") and { 150, 310 } or { 150 }
		local interval = has_trait("SwornHammer_Mace_LightningFast") and 0.08 or 0.14
		fire_mace_bolt_line(dists, interval, false)
	end
	if weaponName == "WeaponSworn3" and has_trait("SwornHammer_Mace_Grounding") then
		local dists = has_trait("SwornHammer_Mace_ThunderousCall") and { 150, 310 } or { 150 }
		local interval = has_trait("SwornHammer_Mace_LightningFast") and 0.08 or 0.14
		fire_mace_bolt_line(dists, interval, false)
	end
	if isSpecial and has_trait("StaffMonkMaceAspect") and (has_trait("SwornHammer_Mace_ThunderousCall") or has_trait("SwornHammer_Mace_EchoStrike") or has_trait("SwornHammer_Mace_LightningRod")) then
		local boltCount = has_trait("SwornHammer_Mace_ThunderousCall") and 4 or 3
		local interval = has_trait("SwornHammer_Mace_LightningFast") and 0.08 or 0.20
		local dists = {}
		for i = 1, boltCount do
			table.insert(dists, 190 * i)
		end
		fire_mace_bolt_line(dists, interval, true)
	end

	-- === MONK MAGIC STAFF ===
	if isLight and has_trait("SwornHammer_MagicStaff_CubicSpread") then
		local scaleMult, blastMult = get_weapon_scale_and_blast(hero.ObjectId, "WeaponSworn")
		spawn_hammer_proj("MonkStaffCubeProjectile", { angleDeg = angle - 22, mult = 0.60, scaleMult = scaleMult, radiusMult = blastMult })
		spawn_hammer_proj("MonkStaffCubeProjectile", { angleDeg = angle + 22, mult = 0.60, scaleMult = scaleMult, radiusMult = blastMult })
	end
	if isSpecial and has_trait("SwornHammer_MagicStaff_ShapingSlam") then
		local scaleMult, blastMult = get_weapon_scale_and_blast(hero.ObjectId, "WeaponSworn")
		for _, dAng in ipairs({ -30, -10, 10, 30 }) do
			spawn_hammer_proj("MonkStaffCubeProjectile", { angleDeg = angle + dAng, mult = 1.0, scaleMult = scaleMult, radiusMult = blastMult })
		end
	end

	-- === MONK TOME ===
	-- Note: PaperStorm & AncientEnchantment for WeaponSwornAnywhereSpecial are handled at the targeted reticle in SwornOnAnywhereSpecialFired & OnProjectileCreation.
	if isSpecial and weaponName ~= "WeaponSwornAnywhereSpecial" and not has_trait("StaffMonkTomeAspect") and has_trait("SwornHammer_Tome_PaperStorm") then
		spawn_hammer_proj("MonkTomeChargedBlast", { angleDeg = angle - 16, mult = 0.60 })
		spawn_hammer_proj("MonkTomeChargedBlast", { angleDeg = angle + 16, mult = 0.60 })
	end

	-- === MONK CHIMES (Exact SWORN Curved Fixed-Pattern Attack + Opposite-Arc Intersecting Special) ===
	if has_trait("StaffMonkChimesAspect") then
		local CHIMES_GODS = { "Aphrodite", "Apollo", "Ares", "Demeter", "Hephaestus", "Hera", "Hestia", "Poseidon", "Zeus" }

		local function get_chimes_god_suffix(slotSuffix)
			for _, g in ipairs(CHIMES_GODS) do
				if has_trait(g .. slotSuffix) then
					return "_" .. g
				end
			end
			return ""
		end

		local function get_derived_proj_props(projName, wName)
			if not game.GetDerivedPropertyChangeValues then
				return nil, nil
			end
			local derived = game.GetDerivedPropertyChangeValues({
				ProjectileName = projName,
				WeaponName = wName,
				Type = "Projectile",
			})
			return derived and derived.PropertyChanges or nil, derived and derived.ThingPropertyChanges or nil
		end

		-- Convert local (fwd, lat) in aim-frame to world (dx, dy)
		-- Note: Hades II angleDeg=0 is +X (East), angleDeg=90 is -Y (North), matching CalcOffset(cos, -sin).
		local function local_to_world_delta(aimRad, fwd, lat)
			local fx = math.cos(aimRad)
			local fy = -math.sin(aimRad)
			-- Perpendicular right vector (clockwise 90 deg from forward)
			local rx = -fy
			local ry = fx
			return fx * fwd + rx * lat, fy * fwd + ry * lat
		end

		local function spawn_chimes_blast_at(projName, wName, bx, by, dmgMult, scaleMult, blastMult)
			local curHero = game.CurrentRun and game.CurrentRun.Hero
			if not curHero or not curHero.ObjectId or not game.IdExists({ Id = curHero.ObjectId }) then
				return
			end
			local dProps, tProps = get_derived_proj_props(projName, wName)
			local marker = game.SpawnObstacle({ Name = "InvisibleTarget", LocationX = bx, LocationY = by })
			if not marker or marker <= 0 then
				return
			end
			game.CreateProjectileFromUnit({
				Name = projName,
				WeaponName = wName,
				Id = curHero.ObjectId,
				DestinationId = marker,
				FireFromTarget = true,
				DataProperties = dProps,
				ThingProperties = tProps,
				DamageMultiplier = dmgMult or 1.0,
				ScaleMultiplier = scaleMult or 1.0,
				BlastRadiusModifier = blastMult or 1.0,
			})
			if game.thread and game.wait then
				game.thread(function()
					game.wait(0.15)
					if game.IdExists and game.IdExists({ Id = marker }) then
						game.Destroy({ Id = marker })
					end
				end)
			else
				game.Destroy({ Id = marker })
			end
		end

		-- Launch a single fixed-pattern curving Light Attack Note (unblocked by units/obstacles; damages ONLY on end explosion!)
		local function launch_chimes_light_note(sx, sy, endX, endY, ctrlX, ctrlY, opts)
			opts = opts or {}
			local wName = opts.weaponName or "WeaponSworn"
			local flightDur = opts.flightDur or 0.33
			local dmgMult = opts.dmgMult or 1.0
			local allowEcho = (opts.allowEcho ~= false)
			local scaleMult, blastMult = get_weapon_scale_and_blast(hero.ObjectId, wName)
			local atkGod = get_chimes_god_suffix("WeaponBoon")
			local noteAnim = "MonkChimesNoteFx" .. atkGod
			local landAnim = "MonkChimesLandingFx" .. atkGod

			local function run_note()
				local curHero = game.CurrentRun and game.CurrentRun.Hero
				if not curHero or not curHero.ObjectId or not game.IdExists({ Id = curHero.ObjectId }) then
					return
				end
				local originId = game.SpawnObstacle({ Name = "InvisibleTarget", LocationX = sx, LocationY = sy })
				local carrierId = game.SpawnObstacle({ Name = "BlankObstacle", LocationX = sx, LocationY = sy, Group = "FX_Standing_Add" })
				if not originId or originId <= 0 or not carrierId or carrierId <= 0 then
					if originId and originId > 0 then game.Destroy({ Id = originId }) end
					if carrierId and carrierId > 0 then game.Destroy({ Id = carrierId }) end
					return
				end

				game.SetAnimation({ Name = noteAnim, DestinationId = carrierId })
				if scaleMult and scaleMult ~= 1.0 and game.SetScale then
					game.SetScale({ Id = carrierId, Fraction = scaleMult, Duration = 0 })
				end

				-- Smooth 50 Hz quadratic Bezier flight: B(t) = (1-t)^2*P0 + 2*(1-t)*t*P1 + t^2*P2
				local dt = 0.02
				local steps = math.max(1, math.floor(flightDur / dt + 0.5))
				local prevX, prevY = sx, sy
				for step = 1, steps do
					if not game.IdExists({ Id = carrierId }) or not game.IdExists({ Id = originId }) then
						break
					end
					local t = step / steps
					local u = 1.0 - t
					local px = u * u * sx + 2.0 * u * t * ctrlX + t * t * endX
					local py = u * u * sy + 2.0 * u * t * ctrlY + t * t * endY
					local tx = px - prevX
					local ty = py - prevY
					if (tx * tx + ty * ty) > 0.01 and game.SetAngle then
						local tangDeg = math.deg(math.atan2(-ty, tx))
						game.SetAngle({ Id = carrierId, Angle = tangDeg, Duration = 0 })
					end
					game.Move({ Id = carrierId, DestinationId = originId, OffsetX = px - sx, OffsetY = py - sy, Duration = dt })
					prevX, prevY = px, py
					game.wait(dt)
				end

				-- Landing phase (skipped immediately if Hollow Pitch is active!)
				local instantDetonate = has_trait("SwornHammer_Chimes_HollowPitch")
				local landId = nil
				if not instantDetonate and game.IdExists({ Id = carrierId }) then
					if game.PlaySound and game.SwornAudio and game.SwornAudio.Chimes_Primary_Land then
						game.PlaySound({ Name = game.SwornAudio.Chimes_Primary_Land, Id = carrierId })
					end
					landId = game.SpawnObstacle({ Name = "BlankObstacle", LocationX = endX, LocationY = endY, Group = "FX_Terrain_Add" })
					if landId and landId > 0 then
						game.SetAnimation({ Name = landAnim, DestinationId = landId })
						if blastMult and blastMult ~= 1.0 and game.SetScale then
							game.SetScale({ Id = landId, Fraction = blastMult, Duration = 0 })
						end
					end
					game.wait(0.48)
				end

				if landId and landId > 0 and game.IdExists({ Id = landId }) then
					game.Destroy({ Id = landId })
				end
				if game.IdExists({ Id = carrierId }) then
					game.Destroy({ Id = carrierId })
				end
				if game.IdExists({ Id = originId }) then
					game.Destroy({ Id = originId })
				end

				-- Final Explosion (15 base damage, triggers all Attack Boons & modifiers)
				spawn_chimes_blast_at("MonkChimesLightBlast", wName, endX, endY, dmgMult, scaleMult, blastMult)

				-- Echoing Notes Hammer: second explosion after short delay for 65% damage (SWORN damageReduction=0.35)
				if allowEcho and has_trait("SwornHammer_Chimes_EchoingNotes") then
					game.wait(0.45)
					spawn_chimes_blast_at("MonkChimesLightBlast", wName, endX, endY, dmgMult * 0.65, scaleMult, blastMult)
				end
			end

			if game.thread and game.wait then
				game.thread(run_note)
			else
				spawn_chimes_blast_at("MonkChimesLightBlast", wName, endX, endY, dmgMult, scaleMult, blastMult)
			end
		end

		-- Launch Light Attack pattern from (hx, hy) along aimDeg
		local function launch_chimes_pattern_note(hx, hy, aimRad, endFwd, endLat, arcFwd, arcLat, wName, flightDur)
			local edx, edy = local_to_world_delta(aimRad, endFwd, endLat)
			local cdx, cdy = local_to_world_delta(aimRad, arcFwd, arcLat)
			launch_chimes_light_note(hx, hy, hx + edx, hy + edy, hx + cdx, hy + cdy, {
				weaponName = wName,
				flightDur = flightDur or 0.33,
			})
		end

		-- Special: Two notes flying in opposite arcs, penetrating enemies for 15 dmg, exploding for 45 dmg on intersection!
		local function fire_chimes_special_volley(sx, sy, aimDeg, isReverberateBounce)
			local curHero = game.CurrentRun and game.CurrentRun.Hero
			if not curHero or not curHero.ObjectId or not game.IdExists({ Id = curHero.ObjectId }) then
				return
			end
			local scaleMult, blastMult = get_weapon_scale_and_blast(curHero.ObjectId, "WeaponSwornSpecial")
			local noteDProps, noteTProps = get_derived_proj_props("MonkChimesSpecialNote", "WeaponSwornSpecial")
			local hasOrnamental = has_trait("SwornHammer_Chimes_OrnamentalNote")
			local hasGrazioso = has_trait("SwornHammer_Chimes_Grazioso")

			local targetEnemyId = nil
			local aimRad = math.rad(aimDeg)
			local defaultDist = 620
			local endX, endY
			if isReverberateBounce then
				-- Exact SWORN Path (2)/(3) - Reverberate: bounce outward in symmetric loops and intersect back at origin (or nearest enemy with Grazioso)
				endX, endY = sx, sy
			else
				local edx, edy = local_to_world_delta(aimRad, defaultDist, 0)
				endX, endY = sx + edx, sy + edy
			end

			if hasGrazioso then
				local originProbe = game.SpawnObstacle({ Name = "InvisibleTarget", LocationX = sx, LocationY = sy })
				local enemies = get_active_enemy_list(780, (originProbe and originProbe > 0) and originProbe or curHero.ObjectId)
				if originProbe and originProbe > 0 then
					game.Destroy({ Id = originProbe })
				end
				if #enemies > 0 then
					targetEnemyId = enemies[1].enemy.ObjectId
					local eloc = game.GetLocation({ Id = targetEnemyId })
					if eloc and eloc.X and eloc.Y then
						endX, endY = eloc.X, eloc.Y
						aimRad = math.atan2(-(endY - sy), endX - sx)
					end
				end
			end

			local function run_special()
				local h = game.CurrentRun and game.CurrentRun.Hero
				if not h or not h.ObjectId or not game.IdExists({ Id = h.ObjectId }) then
					return
				end
				local originId = game.SpawnObstacle({ Name = "InvisibleTarget", LocationX = sx, LocationY = sy })
				local carrierL = game.SpawnObstacle({ Name = "InvisibleTarget", LocationX = sx, LocationY = sy })
				local carrierR = game.SpawnObstacle({ Name = "InvisibleTarget", LocationX = sx, LocationY = sy })
				local carrierM = hasOrnamental and game.SpawnObstacle({ Name = "InvisibleTarget", LocationX = sx, LocationY = sy }) or nil

				local function cleanup_all(pids)
					if pids and #pids > 0 and game.ExpireProjectiles then
						game.ExpireProjectiles({ ProjectileIds = pids, BlockSpawns = true })
					end
					for _, cid in ipairs({ carrierL, carrierR, carrierM, originId }) do
						if cid and cid > 0 and game.IdExists({ Id = cid }) then
							game.Destroy({ Id = cid })
						end
					end
				end

				if not originId or originId <= 0 or not carrierL or carrierL <= 0 or not carrierR or carrierR <= 0 then
					cleanup_all(nil)
					return
				end

				local function spawn_attached_note(carrierId)
					local pid = game.CreateProjectileFromUnit({
						Name = "MonkChimesSpecialNote",
						WeaponName = "WeaponSwornSpecial",
						Id = h.ObjectId,
						DestinationId = carrierId,
						FireFromTarget = true,
						Angle = aimDeg,
						DataProperties = noteDProps,
						ThingProperties = noteTProps,
						ScaleMultiplier = scaleMult,
					})
					if pid and pid > 0 and game.AttachProjectiles then
						game.AttachProjectiles({ Ids = { pid }, DestinationId = carrierId })
					end
					return pid
				end

				local projIds = {}
				local pidL = spawn_attached_note(carrierL)
				local pidR = spawn_attached_note(carrierR)
				if pidL and pidL > 0 then table.insert(projIds, pidL) end
				if pidR and pidR > 0 then table.insert(projIds, pidR) end
				if carrierM and carrierM > 0 then
					local pidM = spawn_attached_note(carrierM)
					if pidM and pidM > 0 then table.insert(projIds, pidM) end
				end

				local dt = 0.02
				local flightDur = isReverberateBounce and 0.62 or 0.52
				local steps = math.max(1, math.floor(flightDur / dt + 0.5))
				local curEndX, curEndY = endX, endY
				local ix, iy = curEndX, curEndY
				local prevLx, prevLy = sx, sy
				local prevRx, prevRy = sx, sy

				for step = 1, steps do
					if not game.IdExists({ Id = carrierL }) or not game.IdExists({ Id = carrierR }) or not game.IdExists({ Id = originId }) then
						break
					end
					-- Dynamic Grazioso homing updates target convergence point if enemy moves
					if hasGrazioso and targetEnemyId and game.IdExists({ Id = targetEnemyId }) then
						local enemyTbl = game.ActiveEnemies and game.ActiveEnemies[targetEnemyId]
						if not enemyTbl or not enemyTbl.IsDead then
							local eloc = game.GetLocation({ Id = targetEnemyId })
							if eloc and eloc.X and eloc.Y then
								curEndX, curEndY = eloc.X, eloc.Y
							end
						end
					end

					local t = step / steps
					local pxL, pyL, pxR, pyR, pxM, pyM
					if isReverberateBounce then
						-- SWORN Path (2)/(3) Reverberate: two mirrored loops bulging wide outward (amp = +-260, fwd = +-180) and meeting back at curEnd!
						local theta = t * math.pi * 2.0
						local baseX = sx + (curEndX - sx) * t
						local baseY = sy + (curEndY - sy) * t
						local loopFwd = math.sin(theta) * 165
						local loopLat = (1.0 - math.cos(theta)) * 0.5 * 265
						local dLx, dLy = local_to_world_delta(aimRad, loopFwd, -loopLat)
						local dRx, dRy = local_to_world_delta(aimRad, loopFwd, loopLat)
						pxL, pyL = baseX + dLx, baseY + dLy
						pxR, pyR = baseX + dRx, baseY + dRy
						if carrierM then
							local dMx, dMy = local_to_world_delta(aimRad, (1.0 - math.cos(theta)) * 0.5 * 240, 0)
							pxM, pyM = baseX + dMx, baseY + dMy
						end
					else
						-- SWORN Chime Secondary Entity symmetric opposite arcs (vesica shape):
						-- Straight chord from (sx, sy) -> (curEndX, curEndY), plus symmetric sin(pi*t) lateral bulge +-180!
						local chordX = curEndX - sx
						local chordY = curEndY - sy
						local chordLen = math.sqrt(chordX * chordX + chordY * chordY)
						if chordLen < 1.0 then chordLen = 1.0 end
						local perpX = -chordY / chordLen
						local perpY = chordX / chordLen
						local bulge = math.sin(t * math.pi) * math.min(200, math.max(110, chordLen * 0.30))
						local baseX = sx + chordX * t
						local baseY = sy + chordY * t
						pxL, pyL = baseX - perpX * bulge, baseY - perpY * bulge
						pxR, pyR = baseX + perpX * bulge, baseY + perpY * bulge
						if carrierM then
							pxM, pyM = baseX, baseY
						end
					end

					if game.SetAngle then
						local dLx, dLy = pxL - prevLx, pyL - prevLy
						if (dLx * dLx + dLy * dLy) > 0.01 then
							local angL = math.deg(math.atan2(-dLy, dLx))
							game.SetAngle({ Id = carrierL, Angle = angL, Duration = 0 })
						end
						local dRx, dRy = pxR - prevRx, pyR - prevRy
						if (dRx * dRx + dRy * dRy) > 0.01 then
							local angR = math.deg(math.atan2(-dRy, dRx))
							game.SetAngle({ Id = carrierR, Angle = angR, Duration = 0 })
						end
					end
					prevLx, prevLy = pxL, pyL
					prevRx, prevRy = pxR, pyR

					game.Move({ Id = carrierL, DestinationId = originId, OffsetX = pxL - sx, OffsetY = pyL - sy, Duration = dt })
					game.Move({ Id = carrierR, DestinationId = originId, OffsetX = pxR - sx, OffsetY = pyR - sy, Duration = dt })
					if carrierM and pxM then
						game.Move({ Id = carrierM, DestinationId = originId, OffsetX = pxM - sx, OffsetY = pyM - sy, Duration = dt })
					end

					game.wait(dt)

					-- Check projectile intersection in second half of flight
					if t >= 0.55 then
						local ddx = pxL - pxR
						local ddy = pyL - pyR
						if (ddx * ddx + ddy * ddy) <= (36 * 36) or step == steps then
							ix = (pxL + pxR) * 0.5
							iy = (pyL + pyR) * 0.5
							break
						end
					end
				end

				-- Intersection reached! Destroy BOTH (all) special projectiles & trigger 45-damage blast!
				cleanup_all(projIds)
				spawn_chimes_blast_at("MonkChimesSpecialBlast", "WeaponSwornSpecial", ix, iy, 1.0, scaleMult, blastMult)

				-- Jitterbug Hammer: fires 3 Light Notes in random directions when Special explodes!
				if has_trait("SwornHammer_Chimes_Jitterbug") then
					local baseRand = game.RandomFloat and game.RandomFloat(0, 360) or math.random(0, 359)
					for j = 0, 2 do
						local rDeg = baseRand + j * 120 + ((game.RandomFloat and game.RandomFloat(-25, 25)) or 0)
						local rRad = math.rad(rDeg)
						local jDist = 255
						local edx, edy = local_to_world_delta(rRad, jDist, 0)
						local cdx, cdy = local_to_world_delta(rRad, jDist * 0.5, (j % 2 == 0) and 65 or -65)
						launch_chimes_light_note(ix, iy, ix + edx, iy + edy, ix + cdx, iy + cdy, {
							weaponName = "WeaponSworn",
							flightDur = 0.28,
						})
					end
				end

				-- Reverberate Hammer: bounces into a second mirrored arc and explodes a second time!
				if (not isReverberateBounce) and has_trait("SwornHammer_Chimes_Reverberate") then
					game.wait(0.08)
					fire_chimes_special_volley(ix, iy, aimDeg, true)
				end
			end

			if game.thread and game.wait then
				game.thread(run_special)
			else
				spawn_chimes_blast_at("MonkChimesSpecialBlast", "WeaponSwornSpecial", endX, endY, 1.0, scaleMult, blastMult)
			end
		end

		local hloc = game.GetLocation and game.GetLocation({ Id = hero.ObjectId })
		if hloc and hloc.X and hloc.Y then
			local hx, hy = hloc.X, hloc.Y
			local aimRad = math.rad(angle)
			if isLight then
				if game.CreateAnimation then
					game.CreateAnimation({ Name = "MonkChimesCastFx", DestinationId = hero.ObjectId })
				end
				if weaponName == "WeaponSworn" then
					-- Attack 1: Single Note (SWORN Primary Combo 1)
					launch_chimes_pattern_note(hx, hy, aimRad, 420, 0, 210, 90, weaponName, 0.33)
				elseif weaponName == "WeaponSworn2" then
					-- Attack 2: Two Notes with central overlap zone so a well-aimed target takes both hits
					launch_chimes_pattern_note(hx, hy, aimRad, 440, 85, 220, 150, weaponName, 0.33)
					launch_chimes_pattern_note(hx, hy, aimRad, 440, -85, 220, -150, weaponName, 0.33)
				elseif weaponName == "WeaponSworn3" or weaponName == "WeaponSwornDash" then
					if weaponName == "WeaponSworn3" and has_trait("SwornHammer_Chimes_Coda") then
						-- Coda Hammer: SWORN Primary Combo 4 (5-Note Cross Finisher with overlapping center)
						launch_chimes_pattern_note(hx, hy, aimRad, 465, 0, 235, 65, weaponName, 0.34)
						launch_chimes_pattern_note(hx, hy, aimRad, 345, 0, 175, -60, weaponName, 0.30)
						launch_chimes_pattern_note(hx, hy, aimRad, 225, 0, 115, 55, weaponName, 0.25)
						launch_chimes_pattern_note(hx, hy, aimRad, 345, -110, 175, -165, weaponName, 0.32)
						launch_chimes_pattern_note(hx, hy, aimRad, 345, 110, 175, 165, weaponName, 0.32)
					else
						-- Attack 3 & Dash Attack: Compact overlapping 3-note triangle (all 3 overlap at centroid)
						launch_chimes_pattern_note(hx, hy, aimRad, 450, 0, 225, 65, weaponName, 0.33)
						launch_chimes_pattern_note(hx, hy, aimRad, 355, 78, 180, 135, weaponName, 0.31)
						launch_chimes_pattern_note(hx, hy, aimRad, 355, -78, 180, -135, weaponName, 0.31)
					end
				end

				-- Resonant Blast Hammer: creates an extra Light Note at the position of your weapon
				if has_trait("SwornHammer_Chimes_ResonantBlast") then
					launch_chimes_light_note(hx, hy, hx, hy, hx, hy - 30, {
						weaponName = weaponName,
						flightDur = 0.06,
					})
				end

				-- Capriccio Hammer: launches an additional Note at a random nearby foe
				if has_trait("SwornHammer_Chimes_Cappriccio") then
					local list = get_active_enemy_list(680)
					if #list > 0 then
						local pick = list[game.RandomInt(1, #list)]
						local eloc = game.GetLocation({ Id = pick.enemy.ObjectId })
						if eloc and eloc.X and eloc.Y then
							local midX = (hx + eloc.X) * 0.5
							local midY = (hy + eloc.Y) * 0.5
							local dx = eloc.X - hx
							local dy = eloc.Y - hy
							local len = math.max(1.0, math.sqrt(dx * dx + dy * dy))
							local side = (math.random(0, 1) == 0) and 85 or -85
							launch_chimes_light_note(hx, hy, eloc.X, eloc.Y, midX - (dy / len) * side, midY + (dx / len) * side, {
								weaponName = weaponName,
								flightDur = 0.32,
							})
						end
					end
				end
			elseif isSpecial then
				if game.CreateAnimation then
					game.CreateAnimation({ Name = "MonkChimesCastFx", DestinationId = hero.ObjectId })
				end
				fire_chimes_special_volley(hx, hy, angle, false)
			end
		end
	end
end

-- Native engine OnWeaponFired subscription for ALL SWORN weapon events
if game.OnWeaponFired then
	game.OnWeaponFired({
		{
			"WeaponSworn", "WeaponSworn2", "WeaponSworn3", "WeaponSworn4", "WeaponSwornCombo5",
			"WeaponSworn5", "WeaponSwornDash", "WeaponSwornBow", "WeaponSwornTome",
			"WeaponSwornSpecial", "WeaponSwornSpecial2", "WeaponSwornBlinkSpecial", "WeaponSwornAnywhereSpecial",
			"WeaponCast", "WeaponBlink",
		},
		function(triggerArgs)
			if triggerArgs and triggerArgs.name then
				handle_sworn_weapon_fired(triggerArgs.name)
			end
		end,
	})
end

-- Native engine OnProjectileCreation fallback for Tome Special (guarantees AncientEnchantment & PaperStorm even if OverrideWeaponFireNames omits ProjectileX on OnWeaponFired)
if game.OnProjectileCreation then
	game.OnProjectileCreation({
		{ "MonkTomeChargedBlast" },
		function(triggerArgs)
			local hero = game.CurrentRun and game.CurrentRun.Hero
			if not hero or not hero.ObjectId or not triggerArgs or triggerArgs.TriggeredByTable ~= hero then
				return
			end
			local st = get_hammer_state()
			if st.tomePaperStormSpawning then
				return
			end
			local tx = triggerArgs.ProjectileX or triggerArgs.LocationX
			local ty = triggerArgs.ProjectileY or triggerArgs.LocationY
			if (not tx or not ty) and triggerArgs.ProjectileId and game.GetLocation then
				local ploc = game.GetLocation({ Id = triggerArgs.ProjectileId })
				if ploc then
					tx, ty = ploc.X, ploc.Y
				end
			end
			if tx and ty then
				check_tome_ancient_enchantment_at(hero, tx, ty)
			end
		end,
	})
end

-- Native engine OnPerfectChargeWindowEntered white flash indicator for Monk Tome Book Mark (Hades 1 Bow Perfect Shot feel)
if game.OnPerfectChargeWindowEntered then
	game.OnPerfectChargeWindowEntered({
		function(triggerArgs)
			local hero = game.CurrentRun and game.CurrentRun.Hero
			if not hero or not hero.ObjectId or not has_trait("SwornHammer_Tome_BookMark") then
				return
			end
			if triggerArgs and triggerArgs.OwnerTable and triggerArgs.OwnerTable ~= hero then
				return
			end
			if game.Flash then
				game.Flash({ Id = hero.ObjectId, Speed = 0.85, MinFraction = 0.90, MaxFraction = 0.0, Color = game.Color.White, Duration = 0.275 })
			end
			if game.CreateAnimation then
				game.CreateAnimation({ Name = "MonkTomePerfectFlashFx", DestinationId = hero.ObjectId })
			end
		end,
	})
end

-- Native engine OnCollisionReaction for Wall Slam bonus damage
if game.OnCollisionReaction then
	game.OnCollisionReaction({
		function(triggerArgs)
			local collider = triggerArgs and triggerArgs.TriggeredByTable
			local collidee = triggerArgs and triggerArgs.CollideeTable
			if not collider or not collider.ObjectId or collider.IsDead or collider == game.CurrentRun.Hero then
				return
			end
			if collidee and collidee == game.CurrentRun.Hero then
				return
			end
			local now = game._worldTimeUnmodified or os.clock()
			if collider.SwornWallSlamUntil and collider.SwornWallSlamUntil >= now then
				local slamDmg = collider.SwornWallSlamDamage or 60
				collider.SwornWallSlamUntil = nil
				if game.DamageEnemy and game.CurrentRun and game.CurrentRun.Hero then
					game.thread(game.DamageEnemy, collider, {
						AttackerTable = game.CurrentRun.Hero,
						AttackerId = game.CurrentRun.Hero.ObjectId,
						SourceWeapon = "WeaponSwornSpecial",
						SourceProjectile = "SwornHammerHammerShockwave",
						DamageAmount = slamDmg,
						IsWallSlam = true,
					})
				end
			end
		end,
	})
end

if modutil and modutil.mod and modutil.mod.Path then
	modutil.mod.Path.Wrap("SetupMap", function(base, ...)
		destroy_cannon_heat_ui()
		return base(...)
	end)

	modutil.mod.Path.Wrap("StartNewRun", function(base, prevRun, args)
		destroy_cannon_heat_ui()
		local run = base(prevRun, args)
		if run then
			run.SwornHammerState = nil
		end
		return run
	end)

	modutil.mod.Path.Wrap("StartRoom", function(base, currentRun, currentRoom)
		local st = get_hammer_state()
		st.roomDamaged = false
		st.fivefoldHits = 0
		st.fivefoldEmpowered = false
		st.gauntletHitCount = {}
		st.cannonHeat = 0
		st.cannonOverheated = false
		st.cannonCoolLoopToken = (st.cannonCoolLoopToken or 0) + 1
		st.cannonCoolRunning = false
		if has_trait("SwornHammer_Tome_AncientKnowledge") and currentRun and currentRun.RoomHistory then
			st.tomeChamberBonus = #currentRun.RoomHistory * 0.005
		end
		if has_trait("SwornHammer_Scythe_KillingTime") then
			start_scythe_killing_time_loop()
		end
		if currentRun and currentRun.Hero and get_buff_stacks("ancient_enchantment") <= 0 and game.RemoveOutgoingDamageModifier then
			game.RemoveOutgoingDamageModifier(currentRun.Hero, "SwornTomeAncientEnchantment")
		end
		local ret = base(currentRun, currentRoom)
		if game.SwornSyncCannonHeatUI then
			game.SwornSyncCannonHeatUI()
		end
		if game.SwornSyncTomeSpread and currentRun and currentRun.Hero and currentRun.Hero.ObjectId then
			game.SwornSyncTomeSpread(currentRun.Hero.ObjectId, 0)
		end
		return ret
	end)

	if game.ShowCombatUI then
		modutil.mod.Path.Wrap("ShowCombatUI", function(base, flag, args)
			local ret = base(flag, args)
			if has_trait("__SwornDisabledSliceAspect") then
				update_cannon_heat_ui(false)
			end
			return ret
		end)
	end

	if game.HideCombatUI then
		modutil.mod.Path.Wrap("HideCombatUI", function(base, flag, args)
			local ret = base(flag, args)
			hide_cannon_heat_ui()
			return ret
		end)
	end

	if game.DoWeaponCharge then
		modutil.mod.Path.Wrap("DoWeaponCharge", function(base, triggerArgs, weaponData, args)
			local wname = (weaponData and weaponData.Name) or ""
			if SWORN_SPECIAL_WEAPONS[wname] then
				local st = get_hammer_state()
				if has_trait("SwornHammer_MagicStaff_MagicGuard") then
					st.magicGuardCharging = true
					if game.thread and game.wait then
						game.thread(function()
							game.wait(0.70)
							st.magicGuardCharging = false
						end)
					end
				end
				if has_trait("SwornHammer_Tome_Anticipation") and not st.anticipationRunning and game.thread and game.wait then
					st.anticipationRunning = true
					local token = (st.anticipationToken or 0) + 1
					st.anticipationToken = token
					game.thread(function()
						for _ = 1, 10 do
							game.wait(0.32)
							if st.anticipationToken ~= token then
								break
							end
							local hero = game.CurrentRun and game.CurrentRun.Hero
							if not hero or not hero.ObjectId or not game.IdExists({ Id = hero.ObjectId }) then
								break
							end
							spawn_hammer_proj("SwornHammerTomePrefireBolt", { angleDeg = game.GetAngle({ Id = hero.ObjectId }) })
						end
						if st.anticipationToken == token then
							st.anticipationRunning = false
						end
					end)
				end
			elseif SWORN_LIGHT_WEAPONS[wname] and has_trait("StaffMonkTomeAspect") then
				local hero = game.CurrentRun and game.CurrentRun.Hero
				if hero and hero.ObjectId and game.SwornSyncTomeSpread then
					game.SwornSyncTomeSpread(hero.ObjectId, 0)
				end
			end
			return base(triggerArgs, weaponData, args)
		end)
	end

	modutil.mod.Path.Wrap("CalculateDamageMultipliers", function(base, attacker, victim, weaponData, triggerArgs)
		local mult = base(attacker, victim, weaponData, triggerArgs)
		local hero = game.CurrentRun and game.CurrentRun.Hero
		if not hero or not (hero.Weapons and hero.Weapons.WeaponSworn) then
			return mult
		end
		local st = get_hammer_state()
		local wname = triggerArgs and triggerArgs.SourceWeapon or (weaponData and weaponData.Name)
		local pname = triggerArgs and triggerArgs.SourceProjectile
		local isLight = SWORN_LIGHT_WEAPONS[wname] == true
		local isSpecial = SWORN_SPECIAL_WEAPONS[wname] == true
		local factor = 1.0

		local function commit_factor()
			if factor ~= 1.0 then
				-- Update Hades II's global multiplier state via addDamageMultiplier so downstream
				-- mod wraps that ignore base()'s return value (e.g. HermesDuos / Flip_the_Arcana)
				-- still preserve our hammer multipliers.
				if game.addDamageMultiplier then
					game.addDamageMultiplier({ Name = "SwornHammer", Multiplicative = true }, factor)
				end
				return mult * factor
			end
			return mult
		end

		if victim == hero and attacker ~= hero then
			if has_trait("SwornHammer_Mace_HolyFervor") and hero.ActiveWeapon and SWORN_LIGHT_WEAPONS[hero.ActiveWeapon] then
				factor = factor * 0.60
			end
			if has_trait("SwornHammer_MagicStaff_MagicGuard") and st.magicGuardCharging then
				factor = factor * 0.10
				st.magicGuardHitDuringHeavy = true
			end
			if has_trait("SwornHammer_Halberd_ShrugItOff") and hero.ActiveWeapon and SWORN_LIGHT_WEAPONS[hero.ActiveWeapon] then
				factor = factor * 0.40
			end
			return commit_factor()
		end

		if attacker ~= hero or not victim or not victim.ObjectId then
			return mult
		end

		local dist = game.GetDistance({ Id = hero.ObjectId, DestinationId = victim.ObjectId }) or 0

		if (isLight or isSpecial) and has_trait("SwornHammer_Sword_CursedBlade") and hero.Health and hero.MaxHealth and hero.MaxHealth > 0 then
			factor = factor * (1 + math.min(0.90, (1 - hero.Health / hero.MaxHealth) * 0.90))
		end
		if isSpecial and has_trait("SwornHammer_Sword_VengefulBlade") and st.roomDamaged then
			factor = factor * 1.40
		end
		if (wname == "WeaponSworn3" or wname == "WeaponSwornDash") and has_trait("SwornHammer_Sword_FencingFoil") then
			factor = factor * 1.50
		end

		if (wname == "WeaponSworn5" or wname == "WeaponSwornBow") and has_trait("SwornHammer_Bow_Sniper") then
			if triggerArgs and (triggerArgs.SourceProjectile == "VigilanteBowChargedArrow" or wname == "WeaponSworn5") then
				factor = factor * (1 + math.min(10, st.sniperStacks or 0) * 0.05)
			end
		end

		if isSpecial and has_trait("SwornHammer_BoStaff_HelmSplitter") and dist <= 220 then
			factor = factor * 1.40
		end
		if wname == "WeaponSwornDash" and has_trait("SwornHammer_BoStaff_CoursingRiver") and dist >= 180 then
			factor = factor * 1.40
		end
		if wname == "WeaponSworn3" and has_trait("SwornHammer_BoStaff_FivefoldStrike") and st.fivefoldEmpowered then
			factor = factor * 2.0
		end

		if (isLight or isSpecial) and has_trait("SwornHammer_Chakrams_ReboundingBlades") and dist <= 260 then
			factor = factor * 1.50
		end

		if isSpecial and has_trait("SwornHammer_GreatHammer_AxisOfRotation") then
			local frac = math.max(0, math.min(1, 1 - (dist - 100) / 180))
			factor = factor * (1 + 0.50 * frac)
		end
		if isLight and has_trait("SwornHammer_GreatHammer_TopHeavy") and dist >= 190 then
			factor = factor * 1.40
		end

		if isLight and has_trait("SwornHammer_HandCannon_DirectHit") and dist <= 200 then
			factor = factor * 1.40
		end
		if isSpecial and has_trait("SwornHammer_HandCannon_HotBarrel") and dist >= 150 then
			factor = factor * 1.40
		end
		if isSpecial and has_trait("SwornHammer_HandCannon_HotSteel") and (st.cannonHeat or 0) >= 60 then
			factor = factor * 1.60
		end
		if isLight and has_trait("SwornHammer_HandCannon_LinedUp") and get_buff_stacks("lined_up") > 0 then
			factor = factor * 1.40
		end

		if isLight and has_trait("SwornHammer_Halberd_Edgebreaker") then
			local frac = math.max(0, math.min(1, dist / 380))
			factor = factor * (1 + 0.50 * frac)
		end
		if (wname == "WeaponSworn5" or st.halberdStoredCharge) and (wname == "WeaponSworn5" and has_trait("SwornHammer_Halberd_TrueSlash") or st.halberdStoredCharge) then
			factor = factor * 1.50
			if st.halberdStoredCharge then
				st.halberdStoredCharge = false
			end
		end
		if isSpecial and has_trait("SwornHammer_Halberd_TrueLunge") then
			factor = factor * 1.50
		end

		if (wname == "WeaponSworn" or wname == "WeaponSworn2" or wname == "WeaponSworn3") and has_trait("SwornHammer_Gauntlets_SpikedKnuckles") and dist >= 150 then
			factor = factor * 1.60
		end
		if isSpecial and has_trait("SwornHammer_Gauntlets_ControlledBlows") and dist >= 165 then
			factor = factor * 1.60
		end
		if isSpecial and has_trait("SwornHammer_Gauntlets_SuckerPunch") and victim.Health and victim.MaxHealth and victim.Health >= victim.MaxHealth * 0.99 then
			factor = factor * 2.50
		end
		if isLight and has_trait("SwornHammer_Gauntlets_BarragingBeatdown") then
			local c = st.gauntletHitCount[victim.ObjectId] or 0
			if c > 0 and c % 5 == 0 then
				factor = factor * 4.0
			end
		end

		if isSpecial and (has_trait("SwornHammer_Scythe_DeathSower") or has_trait("SwornHammer_Scythe_KillingTime")) then
			local sow = st.lastHeavySow or st.sowStacks or 0
			factor = factor * (1 + math.min(2.0, sow * 0.15))
		end
		if isSpecial and has_trait("SwornHammer_Scythe_DeathlyCaster") and get_buff_stacks("deathly_caster") > 0 then
			factor = factor * 2.0
		end
		if isLight and has_trait("SwornHammer_Scythe_RazorsEdge") and dist >= 200 then
			factor = factor * 1.40
		end

		if isSpecial and has_trait("SwornHammer_ArcaneBlade_SpellWeaver") then
			local swStacks = get_buff_stacks("spell_weaver")
			if swStacks > 0 then
				factor = factor * (1 + 0.20 * swStacks)
			end
		end

		if (isLight or isSpecial) and has_trait("SwornHammer_Claws_SacrificialPower") and hero.Health and hero.MaxHealth and hero.MaxHealth > 0 then
			factor = factor * (1 + math.min(1.0, (1 - hero.Health / hero.MaxHealth)))
		end
		if isSpecial and has_trait("SwornHammer_Claws_Berserker") then
			factor = factor * 2.0
		end

		local isMaceAttackHit = (isLight or pname == "MonkMaceSwing1" or pname == "MonkMaceSwing2" or pname == "MonkMaceSwing3Slam" or pname == "MonkMaceHeavySlam")
			and (not triggerArgs or triggerArgs.EffectName == nil)
		if isMaceAttackHit and has_trait("SwornHammer_Mace_Morningstar") and dist >= 115 then
			factor = factor * 1.40
		end

		if isSpecial and has_trait("SwornHammer_MagicStaff_MagicGuard") and st.magicGuardHitDuringHeavy then
			factor = factor * 1.50
		end
		if wname == "WeaponCast" and has_trait("SwornHammer_MagicStaff_ArcaneAilment") and victim.ActiveEffects and victim.ActiveEffects.SwornArcaneAilment then
			factor = factor * 1.40
		end

		-- Note: SwornHammer_Tome_AncientEnchantment applies a native OutgoingDamageModifier directly in apply_tome_ancient_enchantment_buff().
		if isSpecial and has_trait("SwornHammer_Tome_AncientKnowledge") and (st.tomeChamberBonus or 0) > 0 then
			factor = factor * (1 + st.tomeChamberBonus)
		end

		-- Note: SwornHammer_Chimes_Grazioso applies its +50% Special damage natively via AddOutgoingDamageModifiers in Monk/Hammers.lua.

		return commit_factor()
	end)

	modutil.mod.Path.Wrap("CalculateDamageAdditions", function(base, attacker, victim, weaponData, triggerArgs)
		local add = base(attacker, victim, weaponData, triggerArgs)
		local hero = game.CurrentRun and game.CurrentRun.Hero
		if attacker ~= hero or not (hero and hero.Weapons and hero.Weapons.WeaponSworn) then
			return add
		end
		local st = get_hammer_state()
		local wname = triggerArgs and triggerArgs.SourceWeapon or (weaponData and weaponData.Name)
		local isLight = SWORN_LIGHT_WEAPONS[wname] == true
		local isSpecial = SWORN_SPECIAL_WEAPONS[wname] == true

		if (isLight or isSpecial) and has_trait("SwornHammer_Halberd_HeftyMomentum") then
			add = add + math.min(10, st.heftyChain or 0) * 5
		end
		if isSpecial and has_trait("SwornHammer_ArcaneBlade_ManaForce") and hero.Mana and hero.MaxMana then
			local missingCharges = math.max(0, math.floor((hero.MaxMana - hero.Mana) / 20))
			add = add + missingCharges * 2
		end
		if isSpecial and has_trait("SwornHammer_ArcaneBlade_Unencumbered") then
			local missingBlades = math.max(0, (st.bladesMax or 6) - (st.bladesRemaining or 6))
			add = add + missingBlades * 2
		end
		return add
	end)

	modutil.mod.Path.Wrap("DamageEnemy", function(base, victim, triggerArgs)
		local hero = game.CurrentRun and game.CurrentRun.Hero
		if hero and victim == hero and triggerArgs and (triggerArgs.DamageAmount or 0) > 0 and hero.Weapons and hero.Weapons.WeaponSworn then
			get_hammer_state().roomDamaged = true
		end
		local ret = base(victim, triggerArgs)
		if not hero or not (hero.Weapons and hero.Weapons.WeaponSworn) then
			return ret
		end
		if not triggerArgs or triggerArgs.AttackerTable ~= hero or not victim or not victim.ObjectId or victim == hero or victim.IsDead then
			return ret
		end
		local st = get_hammer_state()
		local wname = triggerArgs.SourceWeapon
		local pname = triggerArgs.SourceProjectile
		local isLight = SWORN_LIGHT_WEAPONS[wname] == true
		local isSpecial = SWORN_SPECIAL_WEAPONS[wname] == true

		if isSpecial and (has_trait("SwornHammer_Gauntlets_Haymaker") or has_trait("SwornHammer_MagicStaff_Reckoning") or has_trait("SwornHammer_HandCannon_Pummel") or has_trait("SwornHammer_BoStaff_HeavyImpact")) then
			flag_wall_slam_victim(victim, 60)
		end
		if isLight and has_trait("SwornHammer_GreatHammer_Bludgeon") then
			flag_wall_slam_victim(victim, 60)
		end

		if (wname == "WeaponSworn5" or isSpecial) and has_trait("SwornHammer_Halberd_HeftyMomentum") then
			st.heftyChain = math.min(10, (st.heftyChain or 0) + 1)
		end
		if (wname == "WeaponSworn5" or wname == "WeaponSwornBow") and has_trait("SwornHammer_Bow_Sniper") then
			if triggerArgs and (triggerArgs.SourceProjectile == "VigilanteBowChargedArrow" or wname == "WeaponSworn5") then
				st.sniperStacks = math.min(10, (st.sniperStacks or 0) + 1)
			end
		end

		if isLight and has_trait("SwornHammer_Gauntlets_BarragingBeatdown") then
			st.gauntletHitCount[victim.ObjectId] = (st.gauntletHitCount[victim.ObjectId] or 0) + 1
		end
		if isLight and has_trait("SwornHammer_Gauntlets_SoftenThemUp") and game.EffectData.SwornSoftenVulnerable then
			game.ApplyEffect({ DestinationId = victim.ObjectId, Id = hero.ObjectId, EffectName = "SwornSoftenVulnerable", DataProperties = game.EffectData.SwornSoftenVulnerable.DataProperties })
		end

		if isLight and has_trait("SwornHammer_BoStaff_FivefoldStrike") then
			st.fivefoldHits = (st.fivefoldHits or 0) + 1
			st.fivefoldEmpowered = (st.fivefoldHits >= 4)
			if wname == "WeaponSworn3" then
				st.fivefoldHits = 0
				st.fivefoldEmpowered = false
			end
		end
		if isSpecial and has_trait("SwornHammer_BoStaff_RegeneratingStrike") then
			game.ManaDelta(18)
		end

		if isSpecial and has_trait("SwornHammer_HandCannon_LinedUp") then
			set_timed_buff("lined_up", 2.0, 1)
		end

		if isLight and has_trait("SwornHammer_Scythe_DeathSower") then
			st.sowStacks = math.min(20, (st.sowStacks or 0) + 1)
		end
		if isSpecial and st.buffs and st.buffs.deathly_caster then
			st.buffs.deathly_caster = nil
		end

		if isLight and has_trait("SwornHammer_Claws_DemonicPull") then
			local pullAng = game.GetAngleBetween({ Id = victim.ObjectId, DestinationId = hero.ObjectId })
			game.ApplyForce({ Id = victim.ObjectId, Speed = 380, Angle = pullAng })
		end
		if isSpecial and has_trait("SwornHammer_Claws_Berserker") then
			game.SacrificeHealth({ SacrificeHealth = 1, MinHealth = 1, Silent = true, DeductHealth = true, NotDamageTaken = true })
		end
		if isSpecial and has_trait("SwornHammer_Claws_DemonicRitual") then
			game.SacrificeHealth({ SacrificeHealth = 5, MinHealth = 1, Silent = true, DeductHealth = true, NotDamageTaken = true })
			set_timed_buff("demonic_ritual", 4.0, 1)
		end
		if isLight and get_buff_stacks("demonic_ritual") > 0 and game.Heal then
			game.Heal(hero, { HealAmount = 1, SourceName = "SwornHammer_Claws_DemonicRitual", Silent = true })
		end
		if isSpecial and has_trait("SwornHammer_Claws_LastingDevastation") and game.EffectData.SwornClawBleedDoT then
			local props = game.ShallowCopyTable(game.EffectData.SwornClawBleedDoT.DataProperties)
			props.Amount = math.max(5, math.floor((triggerArgs.DamageAmount or 40) * 0.125))
			game.ApplyEffect({ DestinationId = victim.ObjectId, Id = hero.ObjectId, EffectName = "SwornClawBleedDoT", DataProperties = props })
		end

		local isMaceLightProj = (pname == "MonkMaceSwing1" or pname == "MonkMaceSwing2" or pname == "MonkMaceSwing3Slam" or pname == "MonkMaceHeavySlam")
		if pname == "MonkMaceSpecialThunderLine" or pname == "MonkMaceOmegaSpecialThunderLine" or pname == "SwornHammerMaceLightningBolt" then
			if has_trait("SwornHammer_Mace_Ionization") then
				victim.SwornIonizedToken = (victim.SwornIonizedToken or 0) + 1
				local myToken = victim.SwornIonizedToken
				victim.SwornIonizedActive = true
				if game.RemoveIncomingDamageModifier then
					game.RemoveIncomingDamageModifier(victim, "SwornMaceIonized")
				end
				if game.AddIncomingDamageModifier then
					game.AddIncomingDamageModifier(victim, {
						Name = "SwornMaceIonized",
						ValidProjectilesLookup = {
							MonkMaceSwing1 = true,
							MonkMaceSwing2 = true,
							MonkMaceSwing3Slam = true,
							MonkMaceHeavySlam = true,
						},
						ValidWeaponMultiplier = 2.0,
						Multiplicative = true,
					})
				end
				if game.StopAnimation and game.CreateAnimation then
					game.StopAnimation({ Name = "MonkMaceIonizedStatusFx", DestinationId = victim.ObjectId })
					game.CreateAnimation({ Name = "MonkMaceIonizedStatusFx", DestinationId = victim.ObjectId })
				end
				if game.thread and game.wait then
					local vId = victim.ObjectId
					game.thread(function()
						game.wait(60.0)
						if victim and victim.SwornIonizedToken == myToken and victim.SwornIonizedActive then
							victim.SwornIonizedActive = nil
							if game.RemoveIncomingDamageModifier then
								game.RemoveIncomingDamageModifier(victim, "SwornMaceIonized")
							end
							if vId and game.IdExists and game.IdExists({ Id = vId }) and game.StopAnimation then
								game.StopAnimation({ Name = "MonkMaceIonizedStatusFx", DestinationId = vId })
							end
						end
					end)
				end
			end
		elseif victim.SwornIonizedActive and isMaceLightProj and triggerArgs.EffectName == nil then
			victim.SwornIonizedActive = nil
			victim.SwornIonizedToken = (victim.SwornIonizedToken or 0) + 1
			if game.RemoveIncomingDamageModifier then
				game.RemoveIncomingDamageModifier(victim, "SwornMaceIonized")
			end
			if game.StopAnimation then
				game.StopAnimation({ Name = "MonkMaceIonizedStatusFx", DestinationId = victim.ObjectId })
			end
		end

		if isSpecial and has_trait("SwornHammer_MagicStaff_ArcaneAilment") and game.EffectData.SwornArcaneAilment then
			game.ApplyEffect({ DestinationId = victim.ObjectId, Id = hero.ObjectId, EffectName = "SwornArcaneAilment", DataProperties = game.EffectData.SwornArcaneAilment.DataProperties })
		end
		if isLight and pname == "MonkStaffCubeProjectile" then
			local scaleMult, blastMult = get_weapon_scale_and_blast(hero.ObjectId, "WeaponSworn")
			local cubeDetonateProps = nil
			if game.GetDerivedPropertyChangeValues then
				local derived = game.GetDerivedPropertyChangeValues({
					ProjectileName = "MonkStaffCubeProjectile",
					WeaponName = "WeaponSworn",
					Type = "Projectile",
				})
				if derived and derived.PropertyChanges and derived.PropertyChanges.DetonateFx then
					cubeDetonateProps = { DetonateFx = derived.PropertyChanges.DetonateFx }
				end
			end
			if has_trait("SwornHammer_MagicStaff_PiercingArcanery") then
				game.CreateProjectileFromUnit({
					Name = "SwornHammerStaffExplode",
					WeaponName = "WeaponSworn",
					Id = hero.ObjectId,
					DestinationId = victim.ObjectId,
					FireFromTarget = true,
					DataProperties = cubeDetonateProps,
					ScaleMultiplier = scaleMult,
					BlastRadiusModifier = blastMult,
				})
			end
			if has_trait("SwornHammer_MagicStaff_Singularity") then
				game.CreateProjectileFromUnit({
					Name = "SwornHammerStaffSingularity",
					WeaponName = "WeaponSworn",
					Id = hero.ObjectId,
					DestinationId = victim.ObjectId,
					FireFromTarget = true,
					DataProperties = cubeDetonateProps,
					ScaleMultiplier = scaleMult,
					BlastRadiusModifier = blastMult,
				})
				if game.EffectData and game.EffectData.DamageOverTime and game.ApplyEffect then
					local dotProps = game.ShallowCopyTable(game.EffectData.DamageOverTime.DataProperties)
					dotProps.Duration = 3.0
					dotProps.Cooldown = 0.5
					dotProps.Amount = 16
					local singRadius = 210 * blastMult
					local hitAny = false
					for _, item in ipairs(get_active_enemy_list(singRadius, victim.ObjectId)) do
						game.ApplyEffect({
							DestinationId = item.enemy.ObjectId,
							Id = hero.ObjectId,
							EffectName = "DamageOverTime",
							DataProperties = dotProps,
						})
						hitAny = true
					end
					if not hitAny then
						game.ApplyEffect({
							DestinationId = victim.ObjectId,
							Id = hero.ObjectId,
							EffectName = "DamageOverTime",
							DataProperties = dotProps,
						})
					end
				end
			end
		end

		-- Note: SwornHammer_Chimes_EchoingNotes triggers directly at the Light Note explosion location inside launch_chimes_light_note().

		return ret
	end)

	modutil.mod.Path.Wrap("Kill", function(base, victim, triggerArgs)
		local hero = game.CurrentRun and game.CurrentRun.Hero
		if hero and (hero.Weapons and hero.Weapons.WeaponSworn) and victim and victim ~= hero and triggerArgs and triggerArgs.AttackerTable == hero then
			local st = get_hammer_state()
			local wname = triggerArgs.SourceWeapon
			local isLight = SWORN_LIGHT_WEAPONS[wname] == true
			local isSpecial = SWORN_SPECIAL_WEAPONS[wname] == true
			if isSpecial and has_trait("SwornHammer_Scythe_EnergyDrain") then
				game.ManaDelta(25)
			end
			if isSpecial and has_trait("SwornHammer_Scythe_Feed") and (st.lastHeavySow or st.sowStacks or 0) > 0 and game.Heal then
				local healAmt = math.min(10, st.lastHeavySow or st.sowStacks or 0)
				game.Heal(hero, { HealAmount = healAmt, SourceName = "SwornHammer_Scythe_Feed" })
			end
			if isSpecial and has_trait("SwornHammer_Scythe_Harvest") then
				st.sowStacks = math.max(st.sowStacks or 0, st.lastHeavySow or 0)
			end
			if isSpecial and has_trait("SwornHammer_Scythe_Malice") then
				trigger_temp_speed_buff("malice", 3.0, 1, 0.40, 0)
			end
			if isLight and has_trait("SwornHammer_Claws_DeathLust") then
				trigger_temp_speed_buff("death_lust", 5.0, 3, 0.20, 0.20)
			end
		end
		return base(victim, triggerArgs)
	end)
end
