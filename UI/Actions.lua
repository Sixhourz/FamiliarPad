-- Everything you can bind, as one set of lists (rule 9; the author, 9 Dec: "a full list of everything
-- that can be bound"). Quick Bind's Choose Action shows them as its tabs, Keybindings › Binds as
-- its sections, and the Interact Button, Button rules, the Rings manager and the setup guide
-- pick from the same ones.
--   UI.ActionTabs(): { { name, icon, entries, special = true for Special actions }, ... }:
--     General and each spec of the spellbook, then Items, Macros, Special actions, Rings.
--     An entry: { action, text, icon or atlas, sub (what it belongs to), about, group }.
--   UI.ActionAbout(entry): a line or two about it, for a panel.
--   UI.PlaceKeys(places, game): where it is, short: the first button's keys and "+2" for more.

local _, ns = ...
local UI = ns.UI

-- The spellbook: a list of { header = name, icon } and { action, text, icon, rank }.
local function Spells()
	local list = {}
	local book = C_SpellBook
	if not (book and book.GetNumSpellBookSkillLines) then
		return list
	end
	local bank = Enum.SpellBookSpellBank.Player
	-- Every skill line the game's own spellbook shows (Forever's Blizzard_SpellBookFrame, camelot:
	-- every line not shouldHide), and the same rank filter it uses with Show All Spell Ranks off
	-- (C_SpellBook.IsSpellBookItemLowRank). the author, 8 Dec: only General and one spec showed, and
	-- ranks repeated. The lines seen go to the debug log (layer "ui").
	local seen, byName = {}, {}
	for line = 1, book.GetNumSpellBookSkillLines() do
		local info = book.GetSpellBookSkillLineInfo(line)
		if info then
			table.insert(seen, ("%s %d%s"):format(tostring(info.name), info.numSpellBookItems or 0,
				info.shouldHide and " hidden" or ""))
		end
		if info and (info.numSpellBookItems or 0) > 0 and not info.shouldHide then
			local header = { header = info.name, icon = info.iconID }
			table.insert(list, header)
			-- (One row a spell, its highest rank. the author, 8 Dec: Blessing of Might showed four times.)
			for index = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
				local item = book.GetSpellBookItemInfo(index, bank)
				local low = book.IsSpellBookItemLowRank and book.IsSpellBookItemLowRank(index, bank)
				if item and item.spellID and not item.isPassive and not low and item.itemType == Enum.SpellBookItemType.Spell then
					local rank = tonumber((item.subName or ""):match("%d+")) or 0
					local entry = byName[item.name]
					if not entry then
						entry = { text = item.name, rank = -1 }
						byName[item.name] = entry
						table.insert(list, entry)
					end
					if rank >= entry.rank then
						entry.rank, entry.icon = rank, item.iconID
						entry.action = { kind = "spell", id = item.spellID }
					end
				end
			end
			if list[#list] == header then
				table.remove(list) -- (a tab of passives only)
			end
		end
	end
	ns.Log("ui", "spells: skill lines %s", table.concat(seen, ", "))
	return list
end

local function Items()
	local list, seen = {}, {}
	for bag = 0, 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local link = C_Container.GetContainerItemLink(bag, slot)
			local itemID = link and tonumber(link:match("item:(%d+)"))
			if itemID and not seen[itemID] then
				seen[itemID] = true
				local action = { kind = "item", id = itemID }
				table.insert(list, { action = action, text = ns.ActionText(action), icon = UI.ActionIcon(action) })
			end
		end
	end
	table.sort(list, function(a, b) return a.text < b.text end)
	return list
end

local function Macros()
	local list = {}
	local account, character = GetNumMacros()
	local function Add(index)
		local name, icon = GetMacroInfo(index)
		if name then
			table.insert(list, { action = { kind = "macro", name = name }, text = name, icon = icon })
		end
	end
	for index = 1, account do
		Add(index)
	end
	for index = 121, 120 + character do
		Add(index)
	end
	return list
end

-- The fixed actions: the one list (ns.SPECIAL_ACTIONS, Core/Specials.lua), each with its group.
local function Commands()
	local list = {}
	for _, entry in ipairs(ns.SpecialActions()) do
		local action = entry.action
		table.insert(list, { action = action, icon = UI.ActionIcon(action), atlas = UI.ActionAtlas(action),
			text = ns.ActionText(action), about = entry.about, group = entry.group, which = entry.which, game = entry.game })
	end
	return list
end
-- Rings open while the button is held (Core/Rings.lua); a ring with nothing in it says so.
local function Rings()
	local list = {}
	for _, id in ipairs(ns.RING_ORDER or {}) do
		local ring = ns.rings[id]
		if ring then
			local action = { kind = "ring", name = id }
			table.insert(list, { action = action, text = ns.ActionText(action), icon = UI.ActionIcon(action),
				count = #ring.slices, about = #ring.slices == 0 and "This ring is empty: fill it under Rings." or nil })
		end
	end
	return list
end
-- (The Interact Button's picker and the setup guide offer the same spells and items; Button
-- rules' picker Spells, Items, Macros and Special actions, in this order.)
UI.SpellChoices, UI.ItemChoices = Spells, Items
UI.EditorChoices = { Spells, Items, Macros, Commands, Rings }

-- The tabs: General and each spec of the spellbook (one each, the author 8 Dec), then the rest, each
-- with a picture (the author, 9 Dec: a tab named by one letter can't be told from the next).
local OTHER_TABS = {
	{ name = "Items", source = Items, sub = "Item", icon = "Interface\\Icons\\INV_Misc_Bag_08" },
	{ name = "Macros", source = Macros, sub = "Macro", icon = "Interface\\Icons\\INV_Misc_Note_01" },
	{ name = "Special actions", source = Commands, sub = "Special action", icon = "Interface\\Icons\\INV_Misc_Gear_01", special = true },
	{ name = "Rings", source = Rings, sub = "Ring", icon = "Interface\\Icons\\INV_Jewelry_Ring_03" },
}
function UI.ActionTabs()
	local tabs, current = {}, nil
	for _, entry in ipairs(Spells()) do
		if entry.header then
			current = { name = entry.header, icon = entry.icon, entries = {}, spells = true }
			table.insert(tabs, current)
		elseif current then
			entry.sub = (entry.rank and entry.rank > 0 and ("Rank " .. entry.rank .. " · ") or "") .. current.name
			entry.tab = current.name
			table.insert(current.entries, entry)
		end
	end
	for _, other in ipairs(OTHER_TABS) do
		local entries = {}
		for _, entry in ipairs(other.source()) do
			entry.sub = entry.group and (other.name .. " · " .. entry.group) or other.sub
			entry.tab = other.name
			table.insert(entries, entry)
		end
		table.insert(tabs, { name = other.name, icon = other.icon, entries = entries, special = other.special })
	end
	return tabs
end

-- A line or two about an entry: the game's own description of a spell, how many of an item.
function UI.ActionAbout(entry)
	local action = entry and entry.action
	if not action then
		return ""
	end
	if entry.about then
		return entry.about
	end
	if action.kind == "spell" and C_Spell and C_Spell.GetSpellDescription then
		return C_Spell.GetSpellDescription(action.id) or ""
	elseif action.kind == "item" and C_Item and C_Item.GetItemCount then
		return ("%d in your bags."):format(C_Item.GetItemCount(action.id) or 0)
	elseif action.kind == "ring" then
		return "Opens this ring while the button is held; let go to cast the spot you point at."
	elseif action.kind == "macro" then
		return "The game's own macro. Write or change it in the game's Macros window (/macro)."
	end
	return ""
end

-- Where an action is, short, for a list's column: the first button's keys, "+2" for two more.
-- places: ns.Places(action, map); game: the game's own button for it, while unchanged.
function UI.PlaceKeys(places, game)
	local keys, count = nil, places and #places or 0
	if game and not ns.CombatAction("", game) then
		keys, count = "{" .. game .. "}", count + 1
	elseif count > 0 then
		keys = ns.BindKeys(places[1].layer, places[1].spot)
	end
	if not keys then
		return nil
	end
	return count > 1 and ("%s  |cff9aa3ad+%d|r"):format(keys, count - 1) or keys
end
