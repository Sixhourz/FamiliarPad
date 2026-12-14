-- FamiliarPad's own rings, made from what the character has: the spells it knows (by name, from
-- the spellbook, so the highest rank is cast), the items in its bags and its pet's actions.
-- Food and drink, potions and markers come from MiniPie (the author's own, Rings/Sources.lua);
-- the paladin and warlock rings are the groups Forever puts in its own class rings.
-- A ring with nothing in it is still listed, empty, so a bind to it never breaks.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode; the rings it fills are off with it.)
local part = ns.Part("RingSources")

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

-- The class ring (spec "Forms and stances in v1"): the game's own form bar, in its order, the form
-- you are in marked (UI/Ring.lua). It stands in for the game's class button on {lt} + {lb} (druid) or
-- {rt} + {rb} (warrior), classspellflyout.lua, which FamiliarPad's Targeting switches off
-- (Core/Targeting.lua CLASS_RING). Named for what the class has on that bar (the author, 13 Dec: one
-- "Forms and Stances" name read wrong on a paladin): a druid's Forms, a warrior's Stances, any other
-- class's Stance Bar (the game's word, GAMEPAD_STANCE_BAR_OVERRIDE). A paladin's form bar holds the
-- auras, so the paladin has the Auras ring below and none of this one: one ring, not two.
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
local FORM_RING_NAME = { DRUID = "Forms", WARRIOR = "Stances" }
function ns.FormRingName()
	local _, class = UnitClass("player")
	return FORM_RING_NAME[class or ""] or "Stance Bar"
end
ns.AddRingSource("forms", ns.FormRingName, function()
	local _, class = UnitClass("player")
	return class == "PALADIN" and {} or ns.FormSlices()
end, "Your class's forms or stances, as the game's form bar has them; the one you are in glows.",
	{ classes = { DRUID = true, WARRIOR = true } })

-- (The class each ring is for: listed for it even while empty, not for any other: ns.RingListed.)
local PALADIN, WARLOCK = { classes = { PALADIN = true } }, { classes = { WARLOCK = true } }

-- Paladin.
-- (Auras: the game's form bar when it has them, so the one you are in glows; else by name.)
local auraSpells = Spells({ "Devotion Aura", "Retribution Aura", "Concentration Aura", "Sanctity Aura",
	"Shadow Resistance Aura", "Frost Resistance Aura", "Fire Resistance Aura" })
ns.AddRingSource("auras", "Auras", ForClass("PALADIN", function()
	local slices = ns.FormSlices()
	return #slices > 0 and slices or auraSpells()
end), "The paladin's auras you know; the one you are in glows.", PALADIN)
ns.AddRingSource("blessings", "Blessings", ForClass("PALADIN", Spells({ "Blessing of Might", "Blessing of Wisdom",
	"Blessing of Kings", "Blessing of Salvation", "Blessing of Light", "Blessing of Sanctuary", "Blessing of Freedom",
	"Blessing of Protection", "Blessing of Sacrifice", "Greater Blessing of Might", "Greater Blessing of Wisdom",
	"Greater Blessing of Kings", "Greater Blessing of Salvation", "Greater Blessing of Light",
	"Greater Blessing of Sanctuary" })), "The paladin's blessings you know, greater ones too.", PALADIN)
ns.AddRingSource("seals", "Seals", ForClass("PALADIN", Spells({ "Seal of Righteousness", "Seal of the Crusader",
	"Seal of Command", "Seal of Justice", "Seal of Light", "Seal of Wisdom" })), "The paladin's seals you know.", PALADIN)

-- Warlock.
ns.AddRingSource("demons", "Demons", ForClass("WARLOCK", Spells({ "Summon Imp", "Summon Voidwalker",
	"Summon Succubus", "Summon Felhunter", "Fel Domination", "Inferno", "Ritual of Doom", "Ritual of Summoning" })),
	"Summon a demon, and the warlock's rituals.", WARLOCK)
ns.AddRingSource("stones", "Healthstones and Soulstones", ForClass("WARLOCK", function()
	local slices = Items(function(_, name) return name:find("Healthstone") or name:find("Soulstone") end)()
	local known = ns.KnownSpells()
	for _, name in ipairs({ "Create Healthstone", "Create Soulstone", "Create Spellstone", "Create Firestone" }) do
		if known[name] then
			table.insert(slices, { kind = "spell", id = known[name], name = name })
		end
	end
	return slices
end), "Use a Healthstone or Soulstone from your bags, or make one.", WARLOCK)
ns.AddRingSource("pet", "Pet Actions", function()
	local slices = {}
	for index = 1, NUM_PET_ACTION_SLOTS or 10 do
		local name = GetPetActionInfo and GetPetActionInfo(index)
		if name then
			table.insert(slices, { kind = "pet", id = index })
		end
	end
	return slices
end, "Your pet's own buttons: Attack, Follow, Stay and its spells.",
	-- (A hunter or warlock with no pet out still has it, to bind before the pet comes.)
	{ classes = { HUNTER = true, WARLOCK = true } })

-- Everyone (MiniPie's).
ns.AddRingSource("fooddrink", "Food and Drink", Items(function(itemID)
	local classID, subClassID = Class(itemID)
	return classID == CONSUMABLE and subClassID == SUB.Fooddrink
end), "Every food and drink in your bags.")
ns.AddRingSource("potions", "Potions and Bandages", Items(function(itemID)
	local classID, subClassID = Class(itemID)
	return classID == CONSUMABLE and (subClassID == SUB.Potion or subClassID == SUB.Bandage)
end), "Potions and bandages in your bags.")
-- Quest Items (the author, 13 Dec 8:23 PM CT, from the tracker ideas: "The only one I really like is #4"):
-- the items of the quests you track, the ones the game puts on the tracker's item buttons, in the
-- tracker's order (This Zone First puts this zone's first: Core/ZoneQuests.lua). ConsolePort's rings do
-- the same (ConsolePort_Rings Auto.lua; read for facts). The game's own way of choosing the item: the
-- tracker shows a quest's item when QuestUtil.QuestShowsItemByIndex(logIndex, isComplete) says so
-- (questobjectivetracker.lua 959085), its item from GetQuestLogSpecialItemInfo(logIndex): link, icon,
-- charges, showItemWhenComplete (the item button, 1368716). Without QuestUtil: a done quest's item
-- only with showItemWhenComplete.
local function ItemOfLink(link)
	return link and tonumber(tostring(link):match("item:(%d+)"))
end
function ns.QuestItemSlices()
	local slices, seen = {}, {}
	local log = C_QuestLog
	local special = rawget(_G, "GetQuestLogSpecialItemInfo")
	if not (log and log.GetNumQuestWatches and log.GetQuestIDForQuestWatchIndex and log.GetLogIndexForQuestID and special) then
		return slices
	end
	for index = 1, log.GetNumQuestWatches() or 0 do
		local questID = log.GetQuestIDForQuestWatchIndex(index)
		local logIndex = questID and log.GetLogIndexForQuestID(questID)
		if logIndex then
			local ok, link, _, _, showWhenDone = pcall(special, logIndex)
			local itemID = ok and ItemOfLink(link)
			local done = log.IsComplete and log.IsComplete(questID)
			local shows = not done or showWhenDone
			local util = rawget(_G, "QuestUtil")
			if util and type(util.QuestShowsItemByIndex) == "function" then
				local asked, answer = pcall(util.QuestShowsItemByIndex, logIndex, done)
				if asked then
					shows = answer and true or false
				end
			end
			if itemID and not seen[itemID] and shows then
				seen[itemID] = true
				table.insert(slices, { kind = "item", id = itemID, quest = questID })
			end
		end
	end
	return slices
end
ns.AddRingSource("questitems", "Quest Items", ns.QuestItemSlices,
	"The items of the quests you track, as the tracker shows them, this zone's first. It fills and empties itself as you take and finish quests.",
	-- (Listed even while empty, so it can be put on a button before a quest with an item is tracked: the
	-- author found no Quest Items card, 13 Dec 4:09 PM CT, with no tracked quest's item; the note's picture
	-- stands for it then.)
	{ always = true, icon = "Interface\\Icons\\INV_Misc_Note_01" })
-- (Made again when the tracked quests or their items change, once for many events, only when the
-- items are not the same: a ring is made again out of a fight only, Core/Rings.lua.)
local questItemsWere = ""
local questItemsAsked = 0
local function QuestItemsChanged()
	-- (The latest ask only: an earlier one waiting is let go.)
	questItemsAsked = questItemsAsked + 1
	local mine = questItemsAsked
	part.After(0.5, function()
		if mine ~= questItemsAsked then
			return
		end
		local ids = {}
		for _, slice in ipairs(ns.QuestItemSlices()) do
			table.insert(ids, slice.id)
		end
		local now = table.concat(ids, " ")
		if now ~= questItemsWere then
			questItemsWere = now
			if ns.rings and ns.rings.questitems then
				ns.RebuildRings("quest items")
			end
		end
	end)
end
for _, event in ipairs({ "QUEST_WATCH_LIST_CHANGED", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_LOG_UPDATE" }) do
	part.On(event, QuestItemsChanged)
end
-- (Quests changed while Gamepad mode was off: looked at again.)
part.Enable = QuestItemsChanged

ns.AddRingSource("markers", "Raid Target Icons", function()
	local slices = {}
	for marker = 1, 8 do
		slices[marker] = { kind = "marker", id = marker }
	end
	return slices
end, "Put a raid target icon on your target.")

-- The spellbook's flyouts (a paladin's Blessings, a mage's Portals), each a ring of its own, so a
-- flyout the game put on a button opens as FamiliarPad's ring of its spells (the author, 12 Dec 1:1x AM:
-- "if a player places a native flyout and uses it, it just works and uses [FamiliarPad's] ring";
-- he chose "Yes, rings, with a switch"). Keybindings › Config › Flyouts Open as Rings, On at first.
-- The slices: the flyout's spells the character knows, in the flyout's order (GetFlyoutSlotInfo).
-- These rings aren't listed with the others (the paladin's own Blessings ring is there already);
-- Quick Bind puts one on a button with no crossbar slot.
ns.defaults.flyoutRings = true
-- (The game's own pop-up reads them so, spellflyout.lua 7430841 l.295 and l.313: GetFlyoutInfo gives
-- name, description, slots, known; GetFlyoutSlotInfo gives spellID, override, known, name.)
local function FlyoutInfo(flyoutID)
	local get = rawget(_G, "GetFlyoutInfo")
	if get then
		return get(flyoutID)
	end
end
local function FlyoutSlot(flyoutID, index)
	local get = rawget(_G, "GetFlyoutSlotInfo")
	if get then
		return get(flyoutID, index)
	end
end
local flyoutSources = {}

function ns.FlyoutRingId(flyoutID)
	return "flyout:" .. tostring(flyoutID)
end

-- (One slice a spell, its highest rank known, as the game's controller pop-up shows it:
-- GamepadSpellFlyoutMixin:ShowAllRanks is false, spellflyoutradial.lua 8474103.)
local function FlyoutSlices(flyoutID)
	local slices, byName = {}, {}
	local _, _, count = FlyoutInfo(flyoutID)
	for index = 1, count or 0 do
		local spellID, _, known, name = FlyoutSlot(flyoutID, index)
		if spellID and known then
			local key = name or spellID
			if byName[key] then
				byName[key].id = spellID
			else
				byName[key] = { kind = "spell", id = spellID, name = name }
				table.insert(slices, byName[key])
			end
		end
	end
	return slices
end

local function AddFlyout(flyoutID)
	if not flyoutID or flyoutSources[flyoutID] then
		return
	end
	local name = FlyoutInfo(flyoutID)
	if not name then
		return
	end
	flyoutSources[flyoutID] = true
	ns.AddRingSource(ns.FlyoutRingId(flyoutID), name, function() return FlyoutSlices(flyoutID) end,
		"The spellbook's " .. name .. ", as a ring.", { flyout = flyoutID, hidden = true })
end

-- A flyout's picture: the spellbook's own for it (its iconID, as the game's spellbook draws it), else
-- its first spell's. For a flyout in hand when its slot has none to give (the author, 12 Dec 8:20 AM:
-- Blessings in Quick Bind's box with no picture).
function ns.FlyoutIcon(flyoutID)
	if not flyoutID then
		return nil
	end
	local book = C_SpellBook
	local kinds = Enum and Enum.SpellBookItemType
	if book and book.GetNumSpellBookSkillLines and kinds and kinds.Flyout then
		local bank = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
		for line = 1, book.GetNumSpellBookSkillLines() or 0 do
			local info = book.GetSpellBookSkillLineInfo(line)
			local first = (info and info.itemIndexOffset or 0) + 1
			for index = first, first + (info and info.numSpellBookItems or 0) - 1 do
				local item = book.GetSpellBookItemInfo(index, bank)
				if item and item.itemType == kinds.Flyout and item.actionID == flyoutID then
					local icon = item.iconID or (book.GetSpellBookItemTexture and book.GetSpellBookItemTexture(index, bank))
					if icon then
						return icon
					end
				end
			end
		end
	end
	local _, _, count = FlyoutInfo(flyoutID)
	for index = 1, count or 0 do
		local spellID = FlyoutSlot(flyoutID, index)
		local icon = spellID and C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spellID)
		if icon then
			return icon
		end
	end
	return nil
end

-- Every flyout in the spellbook and in the game's bar slots gets its ring (Core/Rings.lua asks before
-- it makes the rings again).
function ns.AddFlyoutSources()
	local book = C_SpellBook
	local kinds = Enum and Enum.SpellBookItemType
	if book and book.GetNumSpellBookSkillLines and kinds and kinds.Flyout then
		local bank = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
		for line = 1, book.GetNumSpellBookSkillLines() or 0 do
			local info = book.GetSpellBookSkillLineInfo(line)
			local first = (info and info.itemIndexOffset or 0) + 1
			for index = first, first + (info and info.numSpellBookItems or 0) - 1 do
				local item = book.GetSpellBookItemInfo(index, bank)
				if item and item.itemType == kinds.Flyout then
					AddFlyout(item.actionID)
				end
			end
		end
	end
	for layer in pairs(ns.LAYER_NAME or {}) do
		for spot in pairs(ns.IN_BAR or {}) do
			local crossbar = ns.CrossbarAction and ns.CrossbarAction(layer, spot)
			if crossbar and crossbar.flyoutID then
				AddFlyout(crossbar.flyoutID)
			end
		end
	end
end

-- The ring a flyout opens as now, or nil (the switch Off, or not made yet: the game's own pop-up).
function ns.FlyoutRingOf(flyoutID)
	if not (flyoutID and ns.db and ns.db.flyoutRings) then
		return nil
	end
	local id = ns.FlyoutRingId(flyoutID)
	if ns.rings[id] then
		return id
	end
	if flyoutSources[flyoutID] == nil and not InCombatLockdown() then
		flyoutSources[flyoutID] = false -- (asked once)
		-- (A flyout the rings haven't seen yet: made next frame; RINGS_CHANGED re-binds.)
		part.After(0, function()
			AddFlyout(flyoutID)
			ns.RebuildRings("a flyout on a button")
		end)
	end
	return nil
end

part.Listen("CROSSBAR_CHANGED", function()
	for layer in pairs(ns.LAYER_NAME or {}) do
		for spot in pairs(ns.IN_BAR or {}) do
			local crossbar = ns.CrossbarAction(layer, spot)
			if crossbar and crossbar.flyoutID and flyoutSources[crossbar.flyoutID] == nil and not InCombatLockdown() then
				ns.RebuildRings("a flyout on the game's bar")
				return
			end
		end
	end
end)
