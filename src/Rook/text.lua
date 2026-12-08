---@meta _
---@diagnostic disable: lowercase-global

local TextOrder = {
	"Id",
	"InheritFrom",
	"DisplayName",
	"Description",
	"DisplayNameMaxLength",
}

local ROOK_ASPECT_TEXTS = {
	{
		id = "AxeRookHalberdAspect",
		statId = "RookHalberdAspectStatDisplay1",
		displayName = "Aspect of the Rook",
		shopName = "Moonstone Axe, Aspect of the Rook",
		description = "Channel the form and heavy halberd of the Rook.",
		statValue = "{#UpgradeFormat}Rook (Halberd)",
		flavor = "An armored sentinel lends his stalwart guard and long-hafted halberd.",
	},
	{
		id = "AxeRookGauntletsAspect",
		statId = "RookGauntletsAspectStatDisplay1",
		displayName = "Aspect of the Rook's Gauntlets",
		shopName = "Moonstone Axe, Aspect of the Rook's Gauntlets",
		description = "Channel the form and iron gauntlets of the Rook.",
		statValue = "{#UpgradeFormat}Rook (Gauntlets)",
		flavor = "Brutal uppercuts and earth-shaking slams overwhelm any line of defense.",
	},
	{
		id = "AxeRookGreatHammerAspect",
		statId = "RookGreatHammerAspectStatDisplay1",
		displayName = "Aspect of the Rook's Great Hammer",
		shopName = "Moonstone Axe, Aspect of the Rook's Great Hammer",
		description = "Channel the form and crushing great hammer of the Rook.",
		statValue = "{#UpgradeFormat}Rook (Great Hammer)",
		flavor = "Every slow, deliberate arc lands with the weight of a falling siege tower.",
	},
	{
		id = "AxeRookHandCannonAspect",
		statId = "RookHandCannonAspectStatDisplay1",
		displayName = "Aspect of the Rook's Hand Cannon",
		shopName = "Moonstone Axe, Aspect of the Rook's Hand Cannon",
		description = "Channel the form and ordnance hand cannon of the Rook.",
		statValue = "{#UpgradeFormat}Rook (Hand Cannon)",
		flavor = "Heavy black-powder ordnance shells and mortar barrages shatter distant ranks.",
	},
}

local traitTextFile = rom.path.combine(rom.paths.Content(), "Game", "Text", "en", "TraitText.en.sjson")
sjson.hook(traitTextFile, function(data)
	for _, entry in ipairs(ROOK_ASPECT_TEXTS) do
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
