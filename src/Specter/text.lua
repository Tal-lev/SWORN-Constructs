---@meta _
---@diagnostic disable: lowercase-global

local TextOrder = {
	"Id",
	"InheritFrom",
	"DisplayName",
	"Description",
	"DisplayNameMaxLength",
}

local SPECTER_ASPECT_TEXTS = {
	{
		id = "TorchSpecterArcaneOrbAspect",
		statId = "SpecterArcaneOrbAspectStatDisplay1",
		displayName = "Aspect of the Specter",
		shopName = "Umbral Flames, Aspect of the Specter",
		description = "Channel the form and arcane orb of the Specter.",
		statValue = "{#UpgradeFormat}Specter (Arcane Orb)",
		flavor = "An ethereal conjurer lends his spectral cloak and levitating focus.",
	},
	{
		id = "TorchSpecterClawsAspect",
		statId = "SpecterClawsAspectStatDisplay1",
		displayName = "Aspect of the Specter's Claws",
		shopName = "Umbral Flames, Aspect of the Specter's Claws",
		description = "Channel the form and spectral claws of the Specter.",
		statValue = "{#UpgradeFormat}Specter (Spectral Claws)",
		flavor = "Razor-edged phantasmal talons tear through the veil at blinding speed.",
	},
	{
		id = "TorchSpecterScytheAspect",
		statId = "SpecterScytheAspectStatDisplay1",
		displayName = "Aspect of the Specter's Scythe",
		shopName = "Umbral Flames, Aspect of the Specter's Scythe",
		description = "Channel the form and reaping scythe of the Specter.",
		statValue = "{#UpgradeFormat}Specter (Spirit Scythe)",
		flavor = "Sweeping crescent arcs gather souls before a devastating execution.",
	},
	{
		id = "TorchSpecterArcaneBladeAspect",
		statId = "SpecterArcaneBladeAspectStatDisplay1",
		displayName = "Aspect of the Specter's Arcane Blades",
		shopName = "Umbral Flames, Aspect of the Specter's Arcane Blades",
		description = "Channel the form and summoned blades of the Specter.",
		statValue = "{#UpgradeFormat}Specter (Arcane Blades)",
		flavor = "Spectral daggers rain forward and orbit their conjurer in a whirling storm.",
	},
}

local traitTextFile = rom.path.combine(rom.paths.Content(), "Game", "Text", "en", "TraitText.en.sjson")
sjson.hook(traitTextFile, function(data)
	for _, entry in ipairs(SPECTER_ASPECT_TEXTS) do
		table.insert(data.Texts, sjson.to_object({
			Id = entry.id,
			InheritFrom = "BaseBoonMultiline",
			DisplayName = entry.displayName,
			Description = entry.description,
		}, TextOrder))

		table.insert(data.Texts, sjson.to_object({
			Id = entry.statId,
			InheritFrom = "BaseStatLine",
			DisplayName = "{!Icons.Bullet}{#PropertyFormat}Form:",
			Description = entry.statValue,
		}, TextOrder))

		table.insert(data.Texts, sjson.to_object({
			Id = entry.id .. "_Shop",
			InheritFrom = entry.id,
			DisplayName = entry.shopName,
			DisplayNameMaxLength = 50,
		}, TextOrder))

		table.insert(data.Texts, sjson.to_object({
			Id = entry.id .. "_Upgrade",
			InheritFrom = "BaseBoon",
			DisplayName = entry.displayName .. " {$TooltipData.AspectRarityText}",
			DisplayNameMaxLength = 50,
		}, TextOrder))

		table.insert(data.Texts, sjson.to_object({
			Id = entry.id .. "_FlavorText",
			InheritFrom = "BaseBoonMultiline",
			DisplayName = entry.flavor,
		}, TextOrder))
	end
end)
