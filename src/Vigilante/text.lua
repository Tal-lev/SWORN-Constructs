---@meta _
---@diagnostic disable: lowercase-global

local TextOrder = {
	"Id",
	"InheritFrom",
	"DisplayName",
	"Description",
	"DisplayNameMaxLength",
}

local VIGILANTE_ASPECT_TEXTS = {
	{
		id = "DaggerVigilanteSwordAspect",
		statId = "VigilanteSwordAspectStatDisplay1",
		displayName = "Aspect of the Vigilante",
		shopName = "Sister Blades, Aspect of the Vigilante",
		description = "Channel the form and duelist sword of the Vigilante.",
		statValue = "{#UpgradeFormat}Vigilante (Sword)",
		flavor = "A swift blade-dancer from another realm lends his form and tempered steel.",
	},
	{
		id = "DaggerVigilanteBoStaffAspect",
		statId = "VigilanteBoStaffAspectStatDisplay1",
		displayName = "Aspect of the Vigilante's Bo Staff",
		shopName = "Sister Blades, Aspect of the Vigilante's Bo Staff",
		description = "Channel the form and iron-shod bo staff of the Vigilante.",
		statValue = "{#UpgradeFormat}Vigilante (Bo Staff)",
		flavor = "Rapid flurries keep foes at bay before a crushing overhead slam.",
	},
	{
		id = "DaggerVigilanteChakramsAspect",
		statId = "VigilanteChakramsAspectStatDisplay1",
		displayName = "Aspect of the Vigilante's Chakrams",
		shopName = "Sister Blades, Aspect of the Vigilante's Chakrams",
		description = "Channel the form and returning chakrams of the Vigilante.",
		statValue = "{#UpgradeFormat}Vigilante (Chakrams)",
		flavor = "Twin crescent rings carve through ranks of foes and return to the hand.",
	},
	{
		id = "DaggerVigilanteBowAspect",
		statId = "VigilanteBowAspectStatDisplay1",
		displayName = "Aspect of the Vigilante's Bomb Bow",
		shopName = "Sister Blades, Aspect of the Vigilante's Bomb Bow",
		description = "Channel the form and explosive bomb bow of the Vigilante.",
		statValue = "{#UpgradeFormat}Vigilante (Bomb Bow)",
		flavor = "Black-powder charges and razor arrows turn every skirmish into a salvo.",
	},
}

local traitTextFile = rom.path.combine(rom.paths.Content(), "Game", "Text", "en", "TraitText.en.sjson")
sjson.hook(traitTextFile, function(data)
	for _, entry in ipairs(VIGILANTE_ASPECT_TEXTS) do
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
