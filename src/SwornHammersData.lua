---@meta _
---@diagnostic disable: lowercase-global

-- Auto-generated SWORN Weapon Hammers Loader (All 172 Unique Live Hammers)

if game.TraitData then
	game.TraitData.SwornHammerTrait = {
		CodexWeapon = "WeaponSworn",
		DebugOnly = true,
	}

	local pools = {
		import("Vigilante/Hammers.lua"),
		import("Rook/Hammers.lua"),
		import("Specter/Hammers.lua"),
		import("Monk/Hammers.lua"),
	}

	local allHammerNames = {}
	for _, pool in ipairs(pools) do
		if type(pool) == "table" then
			for traitName, traitDef in pairs(pool) do
				traitDef.Name = traitName
				if traitDef.AddOutgoingDamageModifiers and traitDef.AddOutgoingDamageModifiers.ValidWeapons then
					local vw = traitDef.AddOutgoingDamageModifiers.ValidWeapons
					local has4, hasCombo5, hasSpc, hasBlinkSpc = false, false, false, false
					for _, wn in ipairs(vw) do
						if wn == "WeaponSworn4" then has4 = true end
						if wn == "WeaponSwornCombo5" then hasCombo5 = true end
						if wn == "WeaponSwornSpecial" then hasSpc = true end
						if wn == "WeaponSwornBlinkSpecial" then hasBlinkSpc = true end
					end
					if has4 and not hasCombo5 then table.insert(vw, "WeaponSwornCombo5") end
					if hasSpc and not hasBlinkSpc then table.insert(vw, "WeaponSwornBlinkSpecial") end
				end
				if traitDef.PropertyChanges then
					local hasSpc, hasBlinkSpc, has4, hasCombo5 = false, false, false, false
					for _, pc in ipairs(traitDef.PropertyChanges) do
						if pc.WeaponName == "WeaponSwornSpecial" then hasSpc = true end
						if pc.WeaponName == "WeaponSwornBlinkSpecial" then hasBlinkSpc = true end
						if pc.WeaponName == "WeaponSworn4" then has4 = true end
						if pc.WeaponName == "WeaponSwornCombo5" then hasCombo5 = true end
					end
					if hasSpc and not hasBlinkSpc then
						local extra = {}
						for _, pc in ipairs(traitDef.PropertyChanges) do
							if pc.WeaponName == "WeaponSwornSpecial" then
								local clone = game.ShallowCopyTable(pc)
								clone.WeaponName = "WeaponSwornBlinkSpecial"
								table.insert(extra, clone)
							end
						end
						for _, c in ipairs(extra) do table.insert(traitDef.PropertyChanges, c) end
					end
					if has4 and not hasCombo5 then
						local extra = {}
						for _, pc in ipairs(traitDef.PropertyChanges) do
							if pc.WeaponName == "WeaponSworn4" then
								local clone = game.ShallowCopyTable(pc)
								clone.WeaponName = "WeaponSwornCombo5"
								table.insert(extra, clone)
							end
						end
						for _, c in ipairs(extra) do table.insert(traitDef.PropertyChanges, c) end
					end
				end
				game.TraitData[traitName] = traitDef
				if game.SwornExpandTraitPropertyChanges then
					game.SwornExpandTraitPropertyChanges(game.TraitData[traitName])
				else
					game.ProcessDataInheritance(game.TraitData[traitName], game.TraitData)
				end
				table.insert(allHammerNames, traitName)
			end
		end
	end
	table.sort(allHammerNames)

	local function register_in_upgrade_pool(traitList)
		if type(traitList) ~= "table" then return end
		local existing = {}
		for _, n in ipairs(traitList) do existing[n] = true end
		for _, n in ipairs(allHammerNames) do
			if not existing[n] then
				table.insert(traitList, n)
				existing[n] = true
			end
		end
	end

	if game.LootData and game.LootData.WeaponUpgrade and game.LootData.WeaponUpgrade.Traits then
		register_in_upgrade_pool(game.LootData.WeaponUpgrade.Traits)
	end
	if game.LootSetData and game.LootSetData.Loot and game.LootSetData.Loot.WeaponUpgrade and game.LootSetData.Loot.WeaponUpgrade.Traits then
		register_in_upgrade_pool(game.LootSetData.Loot.WeaponUpgrade.Traits)
	end
end
