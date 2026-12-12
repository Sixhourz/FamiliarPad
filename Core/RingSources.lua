-- FamiliarPad's own rings, made from what the character has: the spells it knows (by name, from
-- the spellbook, so the highest rank is cast), the items in its bags and its pet's actions.
-- Food and drink, potions and markers come from MiniPie (the author's own, Rings/Sources.lua);
-- the paladin and warlock rings are the groups Forever puts in its own class rings.
-- A ring with nothing in it is still listed, empty, so a bind to it never breaks.

local _, ns = ...

-- Every spell in the player's spellbook, by name: name -> spellID.
function ns.KnownSpells()
	local known = {}
	local book = C_SpellBook
	if not (book and book.GetNumSpellBookSkillLines) then
		return known
	end
	local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
	for line = 1, book.GetNumSpellBookSkillLines() do
		local info = book.GetSpellBookSkillLineInfo(line)
		if info then
			for index = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
				local item = book.GetSpellBookItemInfo(index, bank)
				if item and item.spellID and item.name and not item.isPassive then
					known[item.name] = item.spellID
				end
			end
		end
	end
	return known
end

-- The spells of a list the player knows, in the list's order.
local function Spells(names)
	return function()
		local known, slices = ns.KnownSpells(), {}
		for _, name in ipairs(names) do
			if known[name] then
				table.insert(slices, { kind = "spell", id = known[name], name = name })
			end
		end
		return slices
	end
end

local function EachBagItem(fn)
	local seen = {}
	for bag = 0, NUM_BAG_SLOTS or 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local itemID = info and info.itemID
			if itemID and not seen[itemID] then
				seen[itemID] = true
				fn(itemID, info)
			end
		end
	end
end

-- Bag items whose name holds one of the words ("Healthstone"), or that pass a test.
local function Items(test)
	return function()
		local slices = {}
		EachBagItem(function(itemID, info)
			if test(itemID, info.itemName or (C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)) or "") then
				table.insert(slices, { kind = "item", id = itemID })
			end
		end)
		table.sort(slices, function(a, b) return a.id > b.id end)
		return slices
	end
end

local CONSUMABLE = Enum and Enum.ItemClass and Enum.ItemClass.Consumable or 0
local SUB = Enum and Enum.ItemConsumableSubclass or {}
local function Class(itemID)
	local _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(itemID)
	return classID, subClassID
end

local function ForClass(wanted, spells)
	return function()
		local _, class = UnitClass("player")
		if class ~= wanted then
			return {}
		end
		return spells()
	end
end

-- Druid forms and warrior stances (spec "Forms and stances in v1"): the game's own form bar, in its
-- order, the form you are in marked (UI/Ring.lua). It stands in for the game's class button on
-- {lt} + {lb} (druid) or {rt} + {rb} (warrior), classspellflyout.lua, which FamiliarPad's
-- Targeting switches off (Core/Targeting.lua CLASS_RING).
function ns.FormSlices()
	local slices = {}
	for index = 1, GetNumShapeshiftForms and GetNumShapeshiftForms() or 0 do
		local _, _, _, spell = GetShapeshiftFormInfo(index)
		if spell then
			table.insert(slices, { kind = "spell", id = spell, form = index })
		end
	end
	return slices
end
ns.AddRingSource("forms", "Forms and Stances", ns.FormSlices,
	"A druid's forms or a warrior's stances, as the game's form bar has them; the one you are in glows.")

-- Paladin.
ns.AddRingSource("auras", "Auras", ForClass("PALADIN", Spells({ "Devotion Aura", "Retribution Aura",
	"Concentration Aura", "Sanctity Aura", "Shadow Resistance Aura", "Frost Resistance Aura", "Fire Resistance Aura" })),
	"The paladin's auras you know.")
ns.AddRingSource("blessings", "Blessings", ForClass("PALADIN", Spells({ "Blessing of Might", "Blessing of Wisdom",
	"Blessing of Kings", "Blessing of Salvation", "Blessing of Light", "Blessing of Sanctuary", "Blessing of Freedom",
	"Blessing of Protection", "Blessing of Sacrifice", "Greater Blessing of Might", "Greater Blessing of Wisdom",
	"Greater Blessing of Kings", "Greater Blessing of Salvation", "Greater Blessing of Light",
	"Greater Blessing of Sanctuary" })), "The paladin's blessings you know, greater ones too.")
ns.AddRingSource("seals", "Seals", ForClass("PALADIN", Spells({ "Seal of Righteousness", "Seal of the Crusader",
	"Seal of Command", "Seal of Justice", "Seal of Light", "Seal of Wisdom" })), "The paladin's seals you know.")

-- Warlock.
ns.AddRingSource("demons", "Demons", ForClass("WARLOCK", Spells({ "Summon Imp", "Summon Voidwalker",
	"Summon Succubus", "Summon Felhunter", "Fel Domination", "Inferno", "Ritual of Doom", "Ritual of Summoning" })),
	"Summon a demon, and the warlock's rituals.")
ns.AddRingSource("stones", "Healthstones and Soulstones", ForClass("WARLOCK", function()
	local slices = Items(function(_, name) return name:find("Healthstone") or name:find("Soulstone") end)()
	local known = ns.KnownSpells()
	for _, name in ipairs({ "Create Healthstone", "Create Soulstone", "Create Spellstone", "Create Firestone" }) do
		if known[name] then
			table.insert(slices, { kind = "spell", id = known[name], name = name })
		end
	end
	return slices
end), "Use a Healthstone or Soulstone from your bags, or make one.")
ns.AddRingSource("pet", "Pet Actions", function()
	local slices = {}
	for index = 1, NUM_PET_ACTION_SLOTS or 10 do
		local name = GetPetActionInfo and GetPetActionInfo(index)
		if name then
			table.insert(slices, { kind = "pet", id = index })
		end
	end
	return slices
end, "Your pet's own buttons: Attack, Follow, Stay and its spells.")

-- Everyone (MiniPie's).
ns.AddRingSource("fooddrink", "Food and Drink", Items(function(itemID)
	local classID, subClassID = Class(itemID)
	return classID == CONSUMABLE and subClassID == SUB.Fooddrink
end), "Every food and drink in your bags.")
ns.AddRingSource("potions", "Potions and Bandages", Items(function(itemID)
	local classID, subClassID = Class(itemID)
	return classID == CONSUMABLE and (subClassID == SUB.Potion or subClassID == SUB.Bandage)
end), "Potions and bandages in your bags.")
ns.AddRingSource("markers", "Raid Target Icons", function()
	local slices = {}
	for marker = 1, 8 do
		slices[marker] = { kind = "marker", id = marker }
	end
	return slices
end, "Put a raid target icon on your target.")
