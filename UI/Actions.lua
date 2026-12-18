-- Everything you can bind, as one set of lists (rule 9; the author, 9 Dec: "a full list of everything
-- that can be bound"). Quick Bind's Choose Action shows them as its tabs, Keybindings › All Actions as
-- its tabs, and Interact's Attack line, Button rules, the Rings manager and the setup guide
-- pick from the same ones.
--   UI.ActionTabs(how): { { name, icon, entries, special = true for Special actions }, ... }:
--     General and each spec of the spellbook, then Items, Macros, Special actions, Rings.
--     how.ring: what a ring's spot can hold instead (Items, Mounts, Macros, FamiliarPad's own
--     Special actions, Toys); how.allow(action): only those (a tab left with none goes).
--   UI.ActionRow(parent, width, name, head): the one row of those tabs, across the top of a
--     picker's actions, each with its picture over its name, {lt} and {rt} at its ends (head: words
--     over it instead, where L2 / R2 are the window's tabs: All Actions);
--     row:Set(tabs, index, onPick). UI.ActionRowHeight(head) tall.
--     row:Pad(spot, pick): the D-pad onto the row, the same on every picker: {up} from the actions'
--     first row goes onto it; {dleft} / {dright} step through the tabs, each showing its actions;
--     {down} (or {bottom}) goes back to the actions: the cell it left while the tab is the same,
--     else the first.
-- RULE (the author, 10 Dec, asked more than once): a list of spells is never one list with spec
-- headings. Every picker of actions shows the spellbook's own tabs, General and each spec,
-- each with the spellbook's picture and name, in one row on L2 / R2 across the top of the
-- actions, all in view (the author, 18 Dec) (tests/test_spelltabs.lua).
--     An entry: { action, text, icon or atlas, sub (what it belongs to), about, group }.
--   UI.ActionAbout(entry): a line or two about it, for a panel.
--   UI.PlaceKeys(places, game): where it is, short: the first button's keys and "+2" for more.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. The spellbook kept is read again after it was off.)
local part = ns.Part("ActionLists")
local UI = ns.UI

-- The spellbook: a list of { header = name, icon } and { action, text, icon, rank }. Read once and
-- kept until the spellbook changes (held list item 21: every All Actions visit read the whole
-- spellbook again, "spells: skill lines" in every log).
local spellsKept
for _, event in ipairs({ "SPELLS_CHANGED",
	"ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_LEVEL_UP" }) do
	part.On(event, function()
		spellsKept = nil
	end)
end
-- (Show All Spell Ranks changed in the game's spellbook too: read again.)
part.On("CVAR_UPDATE", function(_, name)
	if type(name) == "string" and name:lower() == "showallspellranks" then
		spellsKept = nil
	end
end)
function part.Enable()
	spellsKept = nil
end
local SpellsNow
local function Spells()
	if not spellsKept then
		spellsKept = SpellsNow()
	end
	return spellsKept
end
function UI.ForgetSpells()
	spellsKept = nil
end

-- The game's Show All Spell Ranks (its spellbook's settings menu, CVar ShowAllSpellRanks; hidden for
-- Warriors and Rogues, blizzard_spellbookframe.lua 6993216): Choose Action reads and writes the same one.
function UI.ShowAllRanksOffered()
	local _, class = UnitClass("player")
	return class ~= "WARRIOR" and class ~= "ROGUE" and GetCVar ~= nil
end
function UI.ShowAllRanks()
	return UI.ShowAllRanksOffered() and GetCVar("ShowAllSpellRanks") == "1"
end
function UI.SetShowAllRanks(on)
	if not UI.ShowAllRanksOffered() then
		return
	end
	SetCVar("ShowAllSpellRanks", on and "1" or "0")
	ns.Log("ui", "Show All Spell Ranks: %s", on and "On" or "Off")
	UI.ForgetSpells()
end
function SpellsNow()
	local list = {}
	local book = C_SpellBook
	if not (book and book.GetNumSpellBookSkillLines) then
		return list
	end
	local bank = Enum.SpellBookSpellBank.Player
	-- Every skill line the game's own spellbook shows (Forever's Blizzard_SpellBookFrame, camelot:
	-- every line not shouldHide), and the same rank filter it uses with Show All Spell Ranks off
	-- (C_SpellBook.IsSpellBookItemLowRank). The author, 8 Dec: only General and one spec showed, and
	-- ranks repeated. The lines seen go to the debug log (layer "ui").
	local seen, byName = {}, {}
	local all = UI.ShowAllRanks()
	for line = 1, book.GetNumSpellBookSkillLines() do
		local info = book.GetSpellBookSkillLineInfo(line)
		if info then
			table.insert(seen, ("%s %d%s"):format(tostring(info.name), info.numSpellBookItems or 0,
				info.shouldHide and " hidden" or ""))
		end
		if info and (info.numSpellBookItems or 0) > 0 and not info.shouldHide then
			local header = { header = info.name, icon = info.iconID }
			table.insert(list, header)
			-- (One row a spell, its highest rank. The author, 8 Dec: Blessing of Might showed four times.
			-- With the game's Show All Spell Ranks on, each rank is its own row, newest first: below.)
			local ranks = {}
			for index = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
				local item = book.GetSpellBookItemInfo(index, bank)
				local low = book.IsSpellBookItemLowRank and book.IsSpellBookItemLowRank(index, bank)
				if all and item and item.spellID and not item.isPassive and item.itemType == Enum.SpellBookItemType.Spell then
					local rank = tonumber((item.subName or ""):match("%d+")) or 0
					local same = ranks[item.name]
					if not same then
						same = {}
						ranks[item.name] = same
						table.insert(list, same)
					end
					table.insert(same, { text = item.name, rank = rank, icon = item.iconID, rankText = item.subName,
						action = { kind = "spell", id = item.spellID } })
				elseif item and item.spellID and not item.isPassive and not low and item.itemType == Enum.SpellBookItemType.Spell then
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
			if all then
				-- (Each name's ranks in its place, newest first; the lower ones picked on purpose.)
				local at = #list
				while at > 0 and list[at] ~= header do
					local same = list[at]
					if same.text == nil then
						table.sort(same, function(a, b) return a.rank > b.rank end)
						table.remove(list, at)
						for n = #same, 1, -1 do
							if n > 1 then
								same[n].action.rankKept = true
							end
							table.insert(list, at, same[n])
						end
					end
					at = at - 1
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
-- Whether a worn item has a Use (the author, 12 Dec: "the intention here is for on use item effects"):
-- the item's spell (C_Item.GetItemSpell, or the older global), else a "Use:" line on its tooltip
-- (C_TooltipInfo.GetInventoryItem), as the game's tooltip shows it. Equip-only effects ("Equip:")
-- and gear with nothing to use are left out.
local function WornUse(slot, itemID)
	local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
	for _, get in ipairs({ C_Item and C_Item.GetItemSpell, rawget(_G, "GetItemSpell") }) do
		local ok, name, spell = pcall(get, link or itemID)
		if ok and (name or spell) then
			return true
		end
	end
	local tip = C_TooltipInfo and C_TooltipInfo.GetInventoryItem
	local ok, data = pcall(function() return tip and tip("player", slot) end)
	local use = rawget(_G, "ITEM_SPELL_TRIGGER_ONUSE") or "Use:"
	for _, line in ipairs(ok and type(data) == "table" and data.lines or {}) do
		local text = line.leftText
		if type(text) == "string" and not ns.Secret(text) and text:sub(1, #use) == use then
			return true
		end
	end
	return false
end

local function Items()
	local list, seen = {}, {}
	local worn = {}
	for slot = EQUIPPED_FIRST, EQUIPPED_LAST do
		local itemID = GetInventoryItemID and GetInventoryItemID("player", slot)
		if itemID and not seen[itemID] and WornUse(slot, itemID) then
			seen[itemID] = true
			local action = { kind = "item", id = itemID }
			table.insert(worn, { action = action, text = ns.ActionText(action), icon = UI.ActionIcon(action), group = "Equipped",
				equipped = slot })
		end
	end
	local names = {}
	for _, entry in ipairs(worn) do
		table.insert(names, entry.text)
	end
	ns.Log("ui", "items: worn with a Use: %s", #names > 0 and table.concat(names, ", ") or "none")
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
-- Rings open while the button is held (Core/Rings.lua); a ring with nothing in it says so. Only the
-- rings that fit this character (ns.RingListed): not another class's.
local function Rings()
	local list = {}
	local map = ns.BoundMap and ns.BoundMap()
	for _, id in ipairs(ns.RING_ORDER or {}) do
		local ring = ns.rings[id]
		if ring and ns.RingListed(id, map) then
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
	{ name = "Rings", source = Rings, sub = "Ring", icon = ns.MENU_ICONS.rings },
}
-- What a ring can hold besides spells. (A ring's spot runs a macro, so only FamiliarPad's own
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
-- only if the game has its list; /fpad check reports C_MountJournal.)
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

-- The tab row of every action picker (Choose Action, All Actions, the rule picker, Add To Ring): one row
-- across the top of the actions, {lt} at its left end and {rt} at its right, as at the ends of the
-- window's own tab rows. Every tab is in view, the gaps between them the same, its picture over its
-- name (a name of two words takes two lines); the one showing has the game's list highlight (options_list_active) and its
-- name gold, the one under the pointer Options_List_Hover (blizzard_categorylist.lua, fdid 5614145).
-- The author, 18 Dec (board ChooseActionTopTabs, card "Every action picker"): the tabs in a row on
-- top, all in view and evenly spaced, so the actions take the picker's whole width. (On 11 Dec a
-- row had lost context because it cut names and scrolled; this one never scrolls.)
UI.ACTION_ROW = 60 -- (4, a picture of 24, 3 under it, two lines of the small font)
local ROW_ICON, ROW_KEY, ROW_HEAD, ROW_GAP = 24, 34, 30, 6
local Strip = {}
Strip.__index = Strip

-- The height of a tab row (with head: the line of words over it).
function UI.ActionRowHeight(head)
	return UI.ACTION_ROW + (head and ROW_HEAD or 0)
end

-- head: words over the row in place of {lt} and {rt}, on the one picker whose L2 / R2 stay the
-- window's page tabs (Keybindings › All Actions, the exception to rule 10): strip:Head(text).
function UI.ActionRow(parent, width, name, head)
	local frame = CreateFrame("Frame", nil, parent)
	UI.Name(frame, name)
	frame:SetSize(width, UI.ActionRowHeight(head))
	local strip = setmetatable({ frame = frame, width = width, name = name, buttons = {}, head = head and true }, Strip)
	local keyY = -(head and ROW_HEAD or 0) - UI.ACTION_ROW / 2
	strip.prev = UI.Text(frame, "GameFontHighlightSmall", UI.COLOR.text)
	strip.prev.keySize = 18
	strip.prev:SetPoint("LEFT", frame, "TOPLEFT", 2, keyY)
	strip.prev:SetText("{lt}")
	strip.next = UI.Text(frame, "GameFontHighlightSmall", UI.COLOR.text)
	strip.next.keySize = 18
	strip.next:SetPoint("RIGHT", frame, "TOPRIGHT", -2, keyY)
	strip.next:SetText("{rt}")
	if head then
		strip.next:Hide()
		strip.prev:ClearAllPoints()
		strip.prev:SetPoint("TOPLEFT", 0, -1)
		strip.prev:SetWidth(width)
		strip.prev:SetJustifyH("LEFT")
		strip.prev:SetWordWrap(false)
		strip.prev:SetTextColor(UI.COLOR.muted[1], UI.COLOR.muted[2], UI.COLOR.muted[3], 1)
		strip.prev:SetText(head)
	end
	return strip
end
function Strip:Head(text)
	self.prev:SetText(text)
end

local function RowTab(strip)
	local button = CreateFrame("Button", nil, strip.frame)
	UI.Name(button, strip.name and (strip.name .. ".tab") or "tabs.tab")
	button.bg = UI.Fill(button:CreateTexture(nil, "BACKGROUND", nil, 2), UI.COLOR.selected)
	button.bg:SetAllPoints()
	button.bg:Hide()
	if UI.HasArt("options_list_active") then
		button.wash = button:CreateTexture(nil, "BACKGROUND", nil, 3)
		button.wash:SetAtlas("options_list_active")
		button.wash:SetAllPoints()
		button.wash:Hide()
	end
	if UI.HasArt("options_list_hover") then
		button.hover = button:CreateTexture(nil, "BACKGROUND", nil, 4)
		button.hover:SetAtlas("options_list_hover")
		button.hover:SetAllPoints()
		button.hover:Hide()
		button:HookScript("OnEnter", function(self) self.hover:SetShown(not self.on) end)
		button:HookScript("OnLeave", function(self) self.hover:Hide() end)
	end
	button.edge = UI.Outline(button, 2)
	button.edge:SetShown(false)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetSize(ROW_ICON, ROW_ICON)
	button.icon:SetPoint("TOP", 0, -4)
	UI.IconEdge(button.icon)
	button.label = UI.Text(button, "GameFontHighlightSmall", UI.COLOR.text)
	button.label:SetPoint("TOP", button.icon, "BOTTOM", 0, -3)
	button.label:SetJustifyH("CENTER")
	button.label:SetWordWrap(true)
	if button.label.SetMaxLines then
		button.label:SetMaxLines(2)
	end
	button.label.padlineMayCut = true -- (past two lines a name ends "…")
	UI.Mouse.Click(button, function(pressed)
		if strip.onPick then
			strip.onPick(pressed.index)
		end
	end)
	return button
end

-- The widest word of a name, in the label's font: a tab is never narrower, so no word is cut; a name of
-- several words wraps between them (two lines at most).
local function WordsWidth(label, name)
	local widest = 0
	for word in tostring(name):gmatch("%S+") do
		label:SetText(word)
		widest = math.max(widest, label:GetStringWidth() or 0)
	end
	return math.ceil(widest)
end

-- onPick(index) runs when a tab is clicked. Each tab as wide as its widest word (its picture at
-- least), the gaps between them all the same, between {lt} and {rt} (the author, 18 Dec: "spaced evenly
-- in between"). Only when even that doesn't fit do they share the width evenly, and a long word is cut.
function Strip:Set(tabs, index, onPick)
	self.onPick = onPick
	local ends = self.head and 0 or ROW_KEY
	local top = self.head and ROW_HEAD or 0
	local room = self.width - 2 * ends
	local widths, total = {}, 0
	for i, tab in ipairs(tabs) do
		local button = self.buttons[i] or RowTab(self)
		self.buttons[i] = button
		button.label:SetWidth(0)
		widths[i] = math.max(ROW_ICON + 8, WordsWidth(button.label, tab.name) + 4)
		total = total + widths[i]
	end
	local gap = (room - total) / math.max(1, #tabs)
	if gap < ROW_GAP then
		for i in ipairs(widths) do
			widths[i] = room / #tabs - ROW_GAP
		end
		gap = ROW_GAP
	end
	local x = ends + gap / 2
	for i, tab in ipairs(tabs) do
		local button = self.buttons[i]
		button.index = i
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", self.frame, "TOPLEFT", math.floor(x), -top)
		button:SetSize(math.floor(widths[i]), UI.ACTION_ROW)
		button.label:SetWidth(math.floor(widths[i]))
		x = x + widths[i] + gap
		local on = i == index
		UI.Picture(button.icon, tab.icon or 134400, ROW_ICON) -- (Rings: FamiliarPad's own ring, whole)
		button.icon:Show()
		button.label:SetText(tab.name)
		local color = on and UI.COLOR.gold or UI.COLOR.text
		button.label:SetTextColor(color[1], color[2], color[3], 1)
		button.on = on
		-- (The row has the D-pad: the focus outline on its tab, none in the actions.)
		button.edge:SetShown(on and self.focused or false)
		if button.wash then
			button.wash:SetShown(on)
		else
			button.bg:SetShown(on)
		end
		if button.hover and on then
			button.hover:Hide()
		end
		button:Show()
	end
	for i = #tabs + 1, #self.buttons do
		self.buttons[i]:Hide()
	end
end

-- The D-pad onto the row, the same on every picker: {up} from the actions' first row goes onto it;
-- {dleft} / {dright} step through the tabs, each showing its actions; {down} (or {bottom}) goes back
-- to the actions: the cell it left while the tab is the same, else the first.
-- pick: { at, columns, count, tab, tabs, atTop (true when nothing is above at; else at is in the
-- first row), SetTab(index), SetAt(at) }. True: the press was the row's; the picker then draws again.
-- LT / RT, Circle and the rest stay the picker's, the row keeping the D-pad.
function Strip:Pad(spot, pick)
	if not self.focused then
		local top = pick.atTop
		if top == nil then
			top = (pick.at or 1) <= pick.columns
		end
		if spot == "up" and (pick.count == 0 or top) and pick.tabs > 0 and self.frame:IsShown() then
			self.focused, self.back, self.backTab = true, pick.at, pick.tab
			UI.Sound("move")
			return true
		end
		return false
	end
	if spot == "dleft" or spot == "dright" then
		local index = (pick.tab - 1 + (spot == "dleft" and -1 or 1)) % math.max(1, pick.tabs) + 1
		if index ~= pick.tab then
			pick.SetTab(index)
			UI.Sound("tab")
		end
		return true
	elseif spot == "down" or spot == "bottom" then
		self.focused = false
		local at = (pick.tab == self.backTab and self.back) or 1
		pick.SetAt(math.max(1, math.min(at, math.max(1, pick.count))))
		UI.Sound("move")
		return true
	elseif spot == "up" then
		return true -- (the row is the top)
	end
	return false
end

-- A grid of actions, columns wide (Choose Action, All Actions): where the D-pad goes from at, of
-- count. Left and Right stop at the row's ends, Up and Down at the first and last rows.
function UI.GridMove(at, count, columns, spot)
	local column = (at - 1) % columns
	if spot == "dleft" then
		if column > 0 then at = at - 1 end
	elseif spot == "dright" then
		if column < columns - 1 and at < count then at = at + 1 end
	elseif spot == "up" then
		if at - columns >= 1 then at = at - columns end
	elseif spot == "down" then
		local lastRow = math.floor((math.max(1, count) - 1) / columns)
		if math.floor((at - 1) / columns) < lastRow then
			at = math.min(count, at + columns)
		end
	end
	return at
end

-- The row lets go of the D-pad (the picker opening again, or closing).
function Strip:Leave()
	self.focused = false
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
		-- (An older rank says the newest one known first: board RankSwapPrompt section 5.)
		local best, bestSub
		if ns.NewerRank then
			best, bestSub = ns.NewerRank(action.id)
		end
		local known = best and bestSub and (bestSub .. " known. ") or ""
		return known .. (C_Spell.GetSpellDescription(action.id) or "")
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
	-- (A way in that is built in, not a bind: holding L3 + R3 for Open FamiliarPad, the zoom's hold.)
	if builtin then
		keys, count = keys or builtin, count + 1
	end
	if not keys then
		return nil
	end
	return count > 1 and ("%s  |cff9aa3ad+%d|r"):format(keys, count - 1) or keys
end
