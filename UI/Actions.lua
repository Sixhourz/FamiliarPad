-- Everything you can bind, as one set of lists (rule 9; the author, 9 Dec: "a full list of everything
-- that can be bound"). Quick Bind's Choose Action shows them as its tabs, Keybindings › Binds as
-- its sections, and Interact's Attack line, Button rules, the Rings manager and the setup guide
-- pick from the same ones.
--   UI.ActionTabs(how): { { name, icon, entries, special = true for Special actions }, ... }:
--     General and each spec of the spellbook, then Items, Macros, Special actions, Rings.
--     how.ring: what a ring's spot can hold instead (Items, Mounts, Macros, Padline's own
--     Special actions, Toys); how.allow(action): only those (a tab left with none goes).
--   UI.ActionStrip(parent, width, name): the one row of those tabs inside the window, each
--     with its picture and name, {lt} and {rt} at the ends; strip:Set(tabs, index, onPick).
--     Give it the page's width up to its panel, not the 600 column.
-- RULE (the author, 10 Dec, asked more than once): a list of spells is never one list with spec
-- headings. Every picker of actions shows the spellbook's own tabs, General and each spec,
-- each with the spellbook's picture and name, in one row on L2 / R2 (tests/test_spelltabs.lua).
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
						entry.rank, entry.icon, entry.rankText = rank, item.iconID, item.subName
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

-- Items: first what is worn and has a Use (a trinket), as the character panel's Bind offers it
-- (the author, 11 Dec), then the bags. The item itself is bound, as the game does when a trinket goes
-- on a bar, so it follows the item, not the slot.
local EQUIPPED_FIRST, EQUIPPED_LAST = 1, 19
local function Items()
	local list, seen = {}, {}
	local worn = {}
	for slot = EQUIPPED_FIRST, EQUIPPED_LAST do
		local itemID = GetInventoryItemID and GetInventoryItemID("player", slot)
		local spell = itemID and C_Item and C_Item.GetItemSpell and C_Item.GetItemSpell(itemID)
		if spell and not seen[itemID] then
			seen[itemID] = true
			local action = { kind = "item", id = itemID }
			table.insert(worn, { action = action, text = ns.ActionText(action), icon = UI.ActionIcon(action), group = "Equipped" })
		end
	end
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
	table.sort(worn, function(a, b) return a.text < b.text end)
	for index = #worn, 1, -1 do
		table.insert(list, 1, worn[index])
	end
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
			text = ns.ActionText(action), about = entry.about, group = entry.group, which = entry.which, game = entry.game, builtin = entry.builtin })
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
-- (Interact's Attack line and the setup guide offer the same spells and items.)
UI.SpellChoices, UI.ItemChoices = Spells, Items

-- The tabs: General and each spec of the spellbook (one each, the author 8 Dec), then the rest, each
-- with a picture (the author, 9 Dec: a tab named by one letter can't be told from the next).
local OTHER_TABS = {
	{ name = "Items", source = Items, sub = "Item", icon = "Interface\\Icons\\INV_Misc_Bag_08" },
	{ name = "Macros", source = Macros, sub = "Macro", icon = "Interface\\Icons\\INV_Misc_Note_01" },
	{ name = "Special actions", source = Commands, sub = "Special action", icon = "Interface\\Icons\\INV_Misc_Gear_01", special = true },
	{ name = "Rings", source = Rings, sub = "Ring", icon = "Interface\\Icons\\INV_Jewelry_Ring_03" },
}
-- What a ring can hold besides spells. (A ring's spot runs a macro, so only Padline's own
-- special actions, not the game's commands; mounts are the mount spells you have.)
local function Mounts()
	local list = {}
	local journal = C_MountJournal
	if not (journal and journal.GetMountIDs and journal.GetMountInfoByID) then
		return list
	end
	for _, mountID in ipairs(journal.GetMountIDs() or {}) do
		local name, spellID, icon, _, _, _, _, _, _, hide, collected = journal.GetMountInfoByID(mountID)
		if name and spellID and collected and not hide then
			table.insert(list, { action = { kind = "spell", id = spellID, name = name }, text = name, icon = icon })
		end
	end
	table.sort(list, function(a, b) return a.text < b.text end)
	return list
end

local function OwnSpecials()
	local list = {}
	for _, entry in ipairs(Commands()) do
		if entry.action.kind == "special" then
			table.insert(list, entry)
		end
	end
	return list
end

local function Toys()
	local list = {}
	local box = C_ToyBox
	if not (box and box.GetNumToys and box.GetToyFromIndex and box.GetToyInfo) then
		return list
	end
	for index = 1, box.GetNumToys() or 0 do
		local itemID = box.GetToyFromIndex(index)
		if itemID and itemID > 0 and (not PlayerHasToy or PlayerHasToy(itemID)) then
			local _, name, icon = box.GetToyInfo(itemID)
			if name then
				table.insert(list, { action = { kind = "toy", id = itemID }, text = name, icon = icon })
			end
		end
	end
	table.sort(list, function(a, b) return a.text < b.text end)
	return list
end

-- (Mounts and Toys: not yet proven in Forever, whose mounts may all be bag items. Each tab shows
-- only if the game has its list; /padline check reports C_MountJournal.)
local RING_TABS = {
	{ name = "Items", source = Items, sub = "Item", icon = "Interface\\Icons\\INV_Misc_Bag_08" },
	{ name = "Mounts", source = Mounts, sub = "Mount", icon = "Interface\\Icons\\Ability_Mount_RidingHorse",
		has = function() return C_MountJournal and C_MountJournal.GetMountIDs and true end },
	{ name = "Macros", source = Macros, sub = "Macro", icon = "Interface\\Icons\\INV_Misc_Note_01" },
	{ name = "Special actions", source = OwnSpecials, sub = "Special action", icon = "Interface\\Icons\\INV_Misc_Gear_01", special = true },
	{ name = "Toys", source = Toys, sub = "Toy", icon = "Interface\\Icons\\INV_Misc_Gift_01",
		has = function() return C_ToyBox and C_ToyBox.GetNumToys and true end },
}

function UI.ActionTabs(how)
	how = how or {}
	local allow = how.allow or function() return true end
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
	for _, other in ipairs(how.ring and RING_TABS or OTHER_TABS) do
		if other.has and not other.has() then
			-- (the game has no such list: no tab)
		else
			local entries = {}
			for _, entry in ipairs(other.source()) do
				entry.sub = entry.group and (other.name .. " · " .. entry.group) or other.sub
				entry.tab = other.name
				table.insert(entries, entry)
			end
			table.insert(tabs, { name = other.name, icon = other.icon, entries = entries, special = other.special })
		end
	end
	if how.allow then
		-- (Only what may go there; a tab that had some and has none left goes, an empty one stays.)
		for index = #tabs, 1, -1 do
			local tab, kept = tabs[index], {}
			for _, entry in ipairs(tab.entries) do
				if allow(entry.action) then
					table.insert(kept, entry)
				end
			end
			if #kept == 0 and #tab.entries > 0 then
				table.remove(tabs, index)
			else
				tab.entries = kept
			end
		end
	end
	return tabs
end

-- The tab row inside the window (the rule picker, a ring's Add To Ring): {lt}, the tabs, {rt}.
-- Each tab is its picture and its name; the one showing is gold (UI.TabShow). It takes the room
-- it is given (the page's width up to its panel): a paladin's seven tabs all show at 1280x800.
-- Only when they truly don't fit does it scroll: the run of tabs that holds the one showing, and
-- the next tab cut off at the edge (its name clipped) so it is plain there are more.
local STRIP_GAP, STRIP_ICON, STRIP_KEY, PEEK_MIN = 4, 18, 34, 48 -- (STRIP_KEY: the key's picture, 28, and the 6 beside it)
local Strip = {}
Strip.__index = Strip

function UI.ActionStrip(parent, width, name)
	local S = UI.SIZES
	local frame = CreateFrame("Frame", nil, parent)
	UI.Name(frame, name)
	frame:SetSize(width, S.tabs - 6)
	local strip = setmetatable({ frame = frame, width = width, name = name, buttons = {}, first = 1 }, Strip)
	strip.prev = UI.Text(frame, "GameFontHighlightSmall", UI.COLOR.text)
	strip.prev.keySize = 20
	strip.prev:SetPoint("LEFT")
	strip.prev:SetText("{lt}")
	strip.next = UI.Text(frame, "GameFontHighlightSmall", UI.COLOR.text)
	strip.next.keySize = 20
	strip.next:SetText("{rt}")
	-- ("…" where more tabs are before the first one shown, or after when none fits cut off.)
	strip.more = { UI.Text(frame, "GameFontHighlightSmall", UI.COLOR.muted), UI.Text(frame, "GameFontHighlightSmall", UI.COLOR.muted) }
	for _, mark in ipairs(strip.more) do
		mark:SetText("…")
	end
	return strip
end

-- onPick(index) runs when a tab is clicked.
function Strip:Set(tabs, index, onPick)
	local widths = {}
	for i, tab in ipairs(tabs) do
		local button = self.buttons[i]
		if not button then
			button = UI.Tab(self.frame, function(pressed)
				if self.onPick then
					self.onPick(pressed.index)
				end
			end, self.name and (self.name .. ".tab") or nil)
			button:SetHeight(self.frame:GetHeight())
			UI.DressTab(button, "tab") -- (the game's Settings tabs, as the window's strip: the look pass)
			self.buttons[i] = button
		end
		button.index = i
		button.label:SetWidth(0) -- (a tab cut off before is whole again)
		UI.TabShow(button, tab.name, i == index, tab.icon or 134400)
		widths[i] = math.ceil(button.label:GetStringWidth()) + STRIP_ICON + 24
	end
	self.onPick = onPick
	local room = self.width - 2 * STRIP_KEY
	-- The last tab of the run from first that fits whole.
	local function Fits(first)
		local used, last = 0, first - 1
		for i = first, #tabs do
			local need = widths[i] + (i > first and STRIP_GAP or 0)
			if used + need > room and i > first then
				break
			end
			used, last = used + need, i
		end
		return last, used
	end
	local first = math.max(1, math.min(self.first or 1, index, #tabs))
	while select(1, Fits(first)) < index and first < index do
		first = first + 1
	end
	-- (Scrolled back as far as it can while the one showing still fits: no room left empty.)
	while first > 1 and select(1, Fits(first - 1)) >= index and select(1, Fits(first - 1)) >= select(1, Fits(first)) do
		first = first - 1
	end
	self.first = first
	local last, used = Fits(first)
	local peek = last < #tabs and room - used - STRIP_GAP >= PEEK_MIN and last + 1 or nil
	local previous = self.prev
	self.more[1]:ClearAllPoints()
	if first > 1 then
		self.more[1]:SetPoint("LEFT", previous, "RIGHT", 2, 0)
		previous = self.more[1]
	end
	self.more[1]:SetShown(first > 1)
	for i, button in ipairs(self.buttons) do
		local shown = tabs[i] ~= nil and i >= first and (i <= last or i == peek)
		button:SetShown(shown)
		if shown then
			button:ClearAllPoints()
			local width = i == peek and (room - used - STRIP_GAP) or widths[i]
			button:SetWidth(width)
			button:SetPoint("LEFT", previous, "RIGHT", previous == self.prev and 6 or STRIP_GAP, 0)
			-- (The cut-off tab keeps its picture; its name is clipped to the room left.)
			UI.TabShow(button, nil, i == index, tabs[i].icon or 134400, i == peek)
			previous = button
		end
	end
	self.more[2]:ClearAllPoints()
	self.more[2]:SetPoint("LEFT", previous, "RIGHT", 2, 0)
	self.more[2]:SetShown(last < #tabs and not peek)
	self.peek = peek
	self.next:ClearAllPoints()
	self.next:SetPoint("LEFT", (last < #tabs and not peek) and self.more[2] or previous, "RIGHT", 6, 0)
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
function UI.PlaceKeys(places, game, builtin)
	local keys, count = nil, places and #places or 0
	if game and not ns.CombatAction("", game) then
		keys, count = "{" .. game .. "}", count + 1
	elseif count > 0 then
		keys = ns.BindKeys(places[1].layer, places[1].spot)
	end
	-- (A way in that is built in, not a bind: holding L3 + R3 for Open Padline, the zoom's hold.)
	if builtin then
		keys, count = keys or builtin, count + 1
	end
	if not keys then
		return nil
	end
	return count > 1 and ("%s  |cff9aa3ad+%d|r"):format(keys, count - 1) or keys
end
