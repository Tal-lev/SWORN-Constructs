---@meta _
---@diagnostic disable: lowercase-global

local TextOrder = {
	"Id",
	"InheritFrom",
	"DisplayName",
	"Description",
	"DisplayNameMaxLength",
}

local ASPECT_TEXTS = {
	{
		id = "StaffMonkAspect",
		statId = "MonkAspectStatDisplay1",
		displayName = "Aspect of the Monk",
		shopName = "Witch's Staff, Aspect of the Monk",
		description = "Channel the form and magic staff of the Monk.",
		statValue = "{#UpgradeFormat}Monk (Magic Staff)",
		flavor = "A heavy-hitting mystic from another realm lends his form and staff.",
	},
	{
		id = "StaffMonkTomeAspect",
		statId = "MonkTomeAspectStatDisplay1",
		displayName = "Aspect of the Monk's Tome",
		shopName = "Witch's Staff, Aspect of the Monk's Tome",
		description = "Channel the form and arcane tome of the Monk.",
		statValue = "{#UpgradeFormat}Monk (Tome)",
		flavor = "Ancient scriptures bound in iron focus the Monk's incantations.",
	},
	{
		id = "StaffMonkChimesAspect",
		statId = "MonkChimesAspectStatDisplay1",
		displayName = "Aspect of the Monk's Chimes",
		shopName = "Witch's Staff, Aspect of the Monk's Chimes",
		description = "Channel the form and resonant chimes of the Monk.",
		statValue = "{#UpgradeFormat}Monk (Chimes)",
		flavor = "Sacred bells ring out with every strike, echoing across the Crossroads.",
	},
	{
		id = "StaffMonkMaceAspect",
		statId = "MonkMaceAspectStatDisplay1",
		displayName = "Aspect of the Monk's Mace",
		shopName = "Witch's Staff, Aspect of the Monk's Mace",
		description = "Channel the form and heavy mace of the Monk.",
		statValue = "{#UpgradeFormat}Monk (Mace)",
		flavor = "A consecrated mace forged to shatter darkness with overwhelming force.",
	},
}

local traitTextFile = rom.path.combine(rom.paths.Content(), "Game", "Text", "en", "TraitText.en.sjson")
sjson.hook(traitTextFile, function(data)
	for _, entry in ipairs(ASPECT_TEXTS) do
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
