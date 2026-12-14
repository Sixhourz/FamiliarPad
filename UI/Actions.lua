-- Everything you can bind, as one set of lists (rule 9; the author, 9 Dec: "a full list of everything
-- that can be bound"). Quick Bind's Choose Action shows them as its tabs, Keybindings › All Actions as
-- its tabs, and Interact's Attack line, Button rules, the Rings manager and the setup guide
-- pick from the same ones.
--   UI.ActionTabs(how): { { name, icon, entries, special = true for Special actions }, ... }:
--     General and each spec of the spellbook, then Items, Macros, Special actions, Rings.
--     how.ring: what a ring's spot can hold instead (Items, Mounts, Macros, FamiliarPad's own
--     Special actions, Toys); how.allow(action): only those (a tab left with none goes).
--   UI.ActionColumn(parent, height, name, head): the one column of those tabs, down the left of a
--     picker's actions, each with its picture and name, {lt} and {rt} on its head row (head: words
--     there instead, where L2 / R2 are the window's tabs: All Actions);
--     column:Set(tabs, index, onPick). UI.ACTION_SIDE wide.
--     column:Pad(spot, pick): the D-pad onto the column, the same on every picker (the author, 11 Dec,
--     held item 9): {dleft} from the actions' left edge goes onto it; {up} / {down} step through
--     the tabs, each showing its actions; {dright} (or {bottom}) goes back to the actions: the
--     cell it left while the tab is the same, else the row level with the tab.
-- RULE (the author, 10 Dec, asked more than once): a list of spells is never one list with spec
-- headings. Every picker of actions shows the spellbook's own tabs, General and each spec,
-- each with the spellbook's picture and name, in one column on L2 / R2 down the left of the
-- actions (the author, 11 Dec: a row of them lost context) (tests/test_spelltabs.lua).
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

-- The tab column of every action picker (Choose Action, the rule picker, Add To Ring): {lt} on
-- top, the tabs down the left of the actions, {rt} under them. Each tab is its picture and its
-- name; the one showing has the game's list highlight (options_list_active) and its name gold.
-- {lt} and {rt} sit on the column's head row, as at the ends of the window's own tab rows.
-- The author, 11 Dec 2:20 PM: with the tabs in a row "you kind of lose context as you move"; in a
-- column every tab is in view at once, and the same column is on every picker ("consistent
-- pattern everywhere", 2:23 PM). Only when they truly don't fit does it scroll: the run that
-- holds the one showing, and "a to b of n" under it, as the Binds lists say it.
-- Its look is the game's own Settings category list (the author, 12 Dec 11:52 AM: the dark box read odd
-- and the column could take more room; board ActionNames, approved 12:55 PM): blizzard_settingspanel.xml
-- (fdid 5612678) CategoryList 199 wide; blizzard_categorylist.lua (5614145) Options_CategoryHeader_1
-- (199 by 144: the head's bar, then its side lines) behind the head, Options_List_Active on the entry
-- showing, Options_List_Hover on the one under the pointer. Rows 32, pictures 24.
UI.ACTION_SIDE = 199
local SIDE_ROW, SIDE_ICON, SIDE_KEY, SIDE_COUNT, SIDE_FOOT = 32, 24, 36, 18, 6
local SIDE_INSET = 6 -- (the entries sit 6 in from the column's sides, inside the head's side lines)
local HEAD_ART, HEAD_TOP = "options_categoryheader_1", 40 -- (the bar is the art's first 40 rows; the rest its side lines)
local Strip = {}
Strip.__index = Strip

-- How many of count tabs a column of this height shows at once (a line under them says which
-- when not all fit).
function UI.ActionColumnRows(height, count)
	local rows = math.floor((height - SIDE_KEY - SIDE_FOOT) / SIDE_ROW)
	if count and count > rows then
		rows = math.floor((height - SIDE_KEY - SIDE_COUNT - SIDE_FOOT) / SIDE_ROW)
	end
	return math.max(1, rows)
end
-- The height a column needs for count tabs, all in view.
function UI.ActionColumnHeight(count)
	return SIDE_KEY + count * SIDE_ROW + SIDE_FOOT
end

-- A band of rows of an atlas (from top to bottom, in the art's own rows), from its place in its file
-- (C_Texture.GetAtlasInfo: SetTexCoord after SetAtlas would count from the whole file); nil without it.
local function AtlasRows(texture, atlas, top, bottom)
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
	if not (info and info.file and info.height and info.height > 0) then
		return nil
	end
	local t, b = info.topTexCoord, info.bottomTexCoord
	texture:SetTexture(info.file)
	texture:SetTexCoord(info.leftTexCoord, info.rightTexCoord, t + (b - t) * top / info.height,
		t + (b - t) * math.min(bottom, info.height) / info.height)
	return texture
end

-- head: words for the head row in place of {lt} and {rt}, on the one picker whose L2 / R2 stay the
-- window's page tabs (Keybindings › All Actions, the exception to rule 10): strip:Head(text).
function UI.ActionColumn(parent, height, name, head)
	local frame = CreateFrame("Frame", nil, parent)
	UI.Name(frame, name)
	frame:SetSize(UI.ACTION_SIDE, height)
	-- (The Settings list's head: its bar at its own height, its side lines stretched down the column.)
	if UI.HasArt(HEAD_ART) then
		frame.headBar = AtlasRows(frame:CreateTexture(nil, "BACKGROUND", nil, 1), HEAD_ART, 0, HEAD_TOP)
		frame.headSides = AtlasRows(frame:CreateTexture(nil, "BACKGROUND", nil, 1), HEAD_ART, HEAD_TOP, 144)
	end
	if frame.headBar and frame.headSides then
		frame.headBar:SetPoint("TOPLEFT")
		frame.headBar:SetPoint("TOPRIGHT")
		frame.headBar:SetHeight(HEAD_TOP)
		frame.headSides:SetPoint("TOPLEFT", 0, -HEAD_TOP)
		frame.headSides:SetPoint("BOTTOMRIGHT")
	end
	local strip = setmetatable({ frame = frame, height = height, name = name, buttons = {}, first = 1 }, Strip)
	strip.prev = UI.Text(frame, "GameFontHighlightSmall", UI.COLOR.text)
	strip.prev.keySize = 18
	strip.prev:SetPoint("LEFT", frame, "TOPLEFT", 12, -16)
	strip.prev:SetText("{lt}")
	strip.next = UI.Text(frame, "GameFontHighlightSmall", UI.COLOR.text)
	strip.next.keySize = 18
	strip.next:SetPoint("RIGHT", frame, "TOPRIGHT", -12, -16)
	strip.next:SetText("{rt}")
	strip.count = UI.Text(frame, "GameFontHighlightSmall", UI.COLOR.muted)
	strip.count:SetPoint("BOTTOM", 0, 3)
	strip.count:Hide()
	if head then
		strip.next:Hide()
		strip.prev:SetWidth(UI.ACTION_SIDE - 24)
		strip.prev:SetJustifyH("LEFT")
		strip.prev:SetWordWrap(false)
		strip.prev:SetText(head)
	end
	return strip
end
function Strip:Head(text)
	self.prev:SetText(text)
end

local function SideTab(strip, index)
	local button = CreateFrame("Button", nil, strip.frame)
	UI.Name(button, strip.name and (strip.name .. ".tab") or "tabs.tab")
	local width = UI.ACTION_SIDE - 2 * SIDE_INSET
	button:SetSize(width, SIDE_ROW)
	button.bg = UI.Fill(button:CreateTexture(nil, "BACKGROUND", nil, 2), UI.COLOR.selected)
	button.bg:SetAllPoints()
	button.bg:Hide()
	if UI.HasArt("options_list_active") then
		button.wash = button:CreateTexture(nil, "BACKGROUND", nil, 3)
		button.wash:SetAtlas("options_list_active")
		button.wash:SetPoint("LEFT")
		button.wash:SetPoint("RIGHT")
		button.wash:SetHeight(SIDE_ROW - 4)
		button.wash:Hide()
	end
	-- (Under the pointer: the game's Options_List_Hover, as its Settings list.)
	if UI.HasArt("options_list_hover") then
		button.hover = button:CreateTexture(nil, "BACKGROUND", nil, 4)
		button.hover:SetAtlas("options_list_hover")
		button.hover:SetPoint("LEFT")
		button.hover:SetPoint("RIGHT")
		button.hover:SetHeight(SIDE_ROW - 4)
		button.hover:Hide()
		button:HookScript("OnEnter", function(self) self.hover:SetShown(not self.on) end)
		button:HookScript("OnLeave", function(self) self.hover:Hide() end)
	end
	button.edge = UI.Outline(button, 2)
	button.edge:SetShown(false)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetSize(SIDE_ICON, SIDE_ICON)
	button.icon:SetPoint("LEFT", 8, 0)
	UI.IconEdge(button.icon)
	button.label = UI.Text(button, "GameFontHighlight", UI.COLOR.text)
	button.label:SetPoint("LEFT", button.icon, "RIGHT", 10, 0)
	button.label:SetWidth(width - 8 - SIDE_ICON - 10 - 6)
	button.label:SetJustifyH("LEFT")
	button.label:SetWordWrap(false)
	button.label.padlineMayCut = true -- (a name past the column's width ends "…": a hunter's "Beast Mastery" is whole)
	UI.Mouse.Click(button, function(pressed)
		if strip.onPick then
			strip.onPick(pressed.index)
		end
	end)
	return button
end

-- onPick(index) runs when a tab is clicked.
function Strip:Set(tabs, index, onPick)
	self.onPick = onPick
	local rows = UI.ActionColumnRows(self.height, #tabs)
	self.rows = rows
	local first = math.max(1, math.min(self.first or 1, index or 1))
	if (index or 1) > first + rows - 1 then
		first = index - rows + 1
	end
	first = math.max(1, math.min(first, math.max(1, #tabs - rows + 1)))
	self.first = first
	local last = math.min(#tabs, first + rows - 1)
	for i, tab in ipairs(tabs) do
		local button = self.buttons[i] or SideTab(self, i)
		self.buttons[i] = button
		button.index = i
		local shown = i >= first and i <= last
		button:SetShown(shown)
		if shown then
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", self.frame, "TOPLEFT", SIDE_INSET, -SIDE_KEY - (i - first) * SIDE_ROW)
			local on = i == index
			UI.Picture(button.icon, tab.icon or 134400, SIDE_ICON) -- (Rings: FamiliarPad's own ring, whole)
			button.icon:Show()
			button.label:SetText(tab.name)
			local color = on and UI.COLOR.gold or UI.COLOR.text
			button.label:SetTextColor(color[1], color[2], color[3], 1)
			button.on = on
			-- (The column has the D-pad: the focus outline on its tab, none in the actions.)
			button.edge:SetShown(on and self.focused or false)
			if button.wash then
				button.wash:SetShown(on)
			else
				button.bg:SetShown(on)
			end
			if button.hover and on then
				button.hover:Hide()
			end
		end
	end
	for i = #tabs + 1, #self.buttons do
		self.buttons[i]:Hide()
	end
	local scrolls = #tabs > rows
	self.count:SetShown(scrolls)
	if scrolls then
		self.count:SetText(("%d to %d of %d"):format(first, last, #tabs))
	end
end

-- The D-pad onto the column (see the top). pick: { at, columns, count, tab, tabs, top (first row
-- shown, from 1), SetTab(index), SetAt(at) }. True: the press was the column's; the picker then
-- draws again. LT / RT, Circle and the rest stay the picker's, the column keeping the D-pad.
function Strip:Pad(spot, pick)
	if not self.focused then
		local edge = pick.count == 0 or (pick.at - 1) % pick.columns == 0
		if spot == "dleft" and edge and pick.tabs > 0 and self.frame:IsShown() then
			self.focused, self.back, self.backTab = true, pick.at, pick.tab
			UI.Sound("move")
			return true
		end
		return false
	end
	if spot == "up" or spot == "down" then
		local index = (pick.tab - 1 + (spot == "up" and -1 or 1)) % math.max(1, pick.tabs) + 1
		if index ~= pick.tab then
			pick.SetTab(index)
			UI.Sound("tab")
		end
		return true
	elseif spot == "dright" or spot == "bottom" then
		self.focused = false
		local at = 1
		if pick.tab == self.backTab and self.back then
			at = self.back
		else
			-- (The row level with the tab: its place in the column, from the first row shown.)
			local level = pick.tab - (self.first or 1)
			local rows = math.max(1, math.ceil(pick.count / pick.columns))
			local row = math.max(1, math.min(rows, (pick.top or 1) + level))
			at = (row - 1) * pick.columns + 1
		end
		pick.SetAt(math.max(1, math.min(at, math.max(1, pick.count))))
		UI.Sound("move")
		return true
	elseif spot == "dleft" then
		return true -- (the column is the leftmost)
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

-- The column lets go of the D-pad (the picker opening again, or closing).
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
