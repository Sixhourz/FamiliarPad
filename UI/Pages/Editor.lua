-- The button editor: what one button does on one layer (boards E1 and E2; the author, 8 Dec: each spec
-- a tab beside General, and setting spells "not really intuitive").
--  1. On top, three cards: In Combat, Out of Combat, Hold, each with what it is now. The one
--     being set says "Choosing for this".
--  2. One row of tabs on LT / RT: General and each spec of the spellbook, then Items, Macros,
--     Key Bindings, Rings and Game Default.
--  3. The tab's actions as a grid of icons. An action already on a button shows that button;
--     the one this button does now is marked In Combat (or Out of Combat, Hold) in gold.
--  4. Beside the grid, what the picked action is and where it is bound; A sets it.
-- The D-pad moves in the grid; up from its top row reaches the cards, where left and right pick
-- which of the three is being set and down goes back to the grid. X unbinds, B goes back.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local WHICH_LABEL = { combat = "In Combat", idle = "Out of Combat", hold = "Hold" }
-- The editor's own size: it fits the middle of Keybindings (1020 x 580) and sits in the middle
-- of the window's page when opened on its own.
local EDIT_W, EDIT_H = 1020, 580
local PAD = 20
local CARD_Y, CARD_H = -64, 62
local TABS_Y, TABS_H = -140, 30
local GRID_Y, NOTE_H = -180, 24
local PANEL_W = 250
local GRID_W = EDIT_W - 2 * PAD - PANEL_W - 16
local COLUMNS = 6
local CELL_W = math.floor(GRID_W / COLUMNS)
local CELL_H = 92
local ROWS = math.floor((EDIT_H + GRID_Y - NOTE_H) / CELL_H)
local ICON = 48

-- The game's commands a button can do, by their binding names.
UI.COMMANDS = {
	"JUMP", "INTERACTTARGET", "BACK", "INSPECT", "TARGETNEARESTENEMY", "TARGETNEARESTFRIEND", "TARGETNEARESTENEMYPLAYER",
	"TARGETNEARESTFRIENDPLAYER", "ASSISTTARGET", "FOCUSTARGET", "TARGETSELF", "SITORSTAND",
	"STOPCASTING", "STOPATTACK",
	-- (The game's windows, opened by a click of the game's own menu button. the author, 9 Dec: the map
	-- was only under Special actions.)
	"TOGGLEWORLDMAP", "OPENALLBAGS", "TOGGLECHARACTER0", "TOGGLESPELLBOOK", "TOGGLETALENTS", "TOGGLEGAMEMENU",
}

local page = { section = "Keybindings", tab = "Edit", hidden = true, which = "combat", tabIndex = 1, layer = "", spot = "bottom",
	at = 1, topRow = 1, focus = "grid",
	hints = { { "bottom", "Set as In Combat" }, { "right", "Back" }, { "left", "Unbind Key" }, { "dpad", "Move" }, { "ltrt", "Tab" } } }

-- The choices of a tab: a list of { action, text, icon } and { header = text, icon }.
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
	ns.Log("ui", "spells tab: skill lines %s", table.concat(seen, ", "))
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

-- (What the game's own two do, which their one word doesn't say.)
local COMMAND_NOTE = { BACK = "Stop Casting, Cancel, Clear Target", INSPECT = "The Target's Menu" }
local function Commands()
	local list = {}
	for _, name in ipairs(UI.COMMANDS) do
		-- (Only those Padline's button can fire: a slash command, or the game's own Jump and
		-- Interact buttons.)
		if ns.CanFireCommand(name) then
			local action = { kind = "command", name = name }
			local note = COMMAND_NOTE[name]
			table.insert(list, { action = action, icon = UI.ActionIcon(action), atlas = UI.ActionAtlas(action),
				text = ns.ActionText(action) .. (note and ("  |cff9aa3ad" .. note .. "|r") or "") })
		end
	end
	for _, name in ipairs(ns.SPECIAL_ORDER or {}) do
		local action = { kind = "special", name = name }
		table.insert(list, { action = action, text = ns.ActionText(action), icon = UI.ActionIcon(action) })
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
			local text = ns.ActionText(action) .. (#ring.slices == 0 and "  |cff6b7480(empty)|r" or ("  |cff9aa3b5" .. #ring.slices .. "|r"))
			table.insert(list, { action = action, text = text, icon = UI.ActionIcon(action) })
		end
	end
	return list
end
local SOURCES = { Spells, Items, Macros, Commands, Rings, function() return {} end }
-- (The Interact Button's picker offers the same spells and items.)
UI.SpellChoices, UI.ItemChoices = Spells, Items
UI.EditorChoices = SOURCES -- (and Button rules' picker: Spells, Items, Macros, Key Bindings)


-- The tabs: General and each spec of the spellbook (one tab each, the author 8 Dec), then the rest.
-- Each: { name, Entries } where Entries gives the grid's actions (no headers).
local function SpellTabs()
	local tabs, current = {}, nil
	for _, entry in ipairs(Spells()) do
		if entry.header then
			current = { name = entry.header, icon = entry.icon, entries = {} }
			table.insert(tabs, current)
		elseif current then
			entry.sub = (entry.rank and entry.rank > 0 and ("Rank " .. entry.rank .. " · ") or "") .. current.name
			table.insert(current.entries, entry)
		end
	end
	return tabs
end
local OTHER_TABS = {
	{ name = "Items", source = Items, sub = "Item" },
	{ name = "Macros", source = Macros, sub = "Macro" },
	{ name = "Key Bindings", source = Commands, sub = "Key Binding" },
	{ name = "Rings", source = Rings, sub = "Ring" },
	{ name = "Game Default", source = function() return {} end, default = true },
}
local function Tabs()
	local tabs = SpellTabs()
	for _, other in ipairs(OTHER_TABS) do
		local entries = {}
		for _, entry in ipairs(other.source()) do
			if not entry.header then
				entry.sub = entry.sub or other.sub
				table.insert(entries, entry)
			end
		end
		table.insert(tabs, { name = other.name, entries = entries, default = other.default })
	end
	return tabs
end

-- (An action in the game's crossbar slot comes as { kind = "action", shows = the spell }. A
-- spell is the same whatever its rank: the grid holds the highest.)
local function Shown(action)
	if action and action.kind == "action" then
		return action.shows
	end
	return action
end
local function ActionKey(action)
	action = Shown(action)
	if not action then
		return nil
	end
	if action.kind == "spell" then
		local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(action.id)
		return "spell:" .. tostring(name or action.id)
	end
	return tostring(action.kind) .. ":" .. tostring(action.id or action.name)
end
local function Same(a, b)
	local key = ActionKey(a)
	return key ~= nil and key == ActionKey(b)
end

-- A gold outline around frame, shown or not.
local function Outline(frame, size)
	local lines = {}
	for _, edge in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		local line = UI.Line(frame, edge)
		UI.Fill(line, C.gold)
		if edge == "TOP" or edge == "BOTTOM" then line:SetHeight(size or 2) else line:SetWidth(size or 2) end
		table.insert(lines, line)
	end
	return {
		SetShown = function(_, shown)
			for _, line in ipairs(lines) do line:SetShown(shown) end
		end,
		IsShown = function() return lines[1]:IsShown() end,
	}
end

local function MakeCard(page, parent, which, index)
	local card = CreateFrame("Button", nil, parent)
	UI.Name(card, "editor.card")
	local width = math.floor((EDIT_W - 2 * PAD - 2 * 12) / 3)
	card:SetSize(width, CARD_H)
	card:SetPoint("TOPLEFT", PAD + (index - 1) * (width + 12), CARD_Y)
	card.bg = UI.Background(card, C.box)
	card.edge = Outline(card, 1)
	card.icon = card:CreateTexture(nil, "ARTWORK")
	card.icon:SetSize(42, 42)
	card.icon:SetPoint("LEFT", 10, 0)
	card.label = UI.Text(card, "GameFontNormalSmall", C.muted)
	card.label:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 10, 0)
	card.label:SetText(WHICH_LABEL[which]:upper())
	card.name = UI.Text(card, "GameFontHighlight", C.text)
	card.name:SetPoint("LEFT", card.icon, "RIGHT", 10, 0)
	card.name:SetWidth(width - 74)
	card.name:SetJustifyH("LEFT")
	card.name:SetWordWrap(false)
	card.sub = UI.Text(card, "GameFontHighlightSmall", C.muted)
	card.sub:SetPoint("BOTTOMLEFT", card.icon, "BOTTOMRIGHT", 10, 0)
	card.sub:SetWidth(width - 74)
	card.sub:SetJustifyH("LEFT")
	card.sub:SetWordWrap(false)
	card.tag = UI.Text(card, "GameFontNormalSmall", C.gold)
	card.tag:SetPoint("TOPRIGHT", -8, -6)
	card.tag:SetText("Choosing for this")
	card:SetScript("OnClick", function()
		page.which, page.focus = which, "cards"
		page:Show()
	end)
	return card
end

local function MakeCell(page, parent, index)
	local cell = CreateFrame("Button", nil, parent)
	UI.Name(cell, "editor.cell")
	cell:SetSize(CELL_W - 8, CELL_H - 6)
	local column, row = (index - 1) % COLUMNS, math.floor((index - 1) / COLUMNS)
	cell:SetPoint("TOPLEFT", column * CELL_W + 4, -row * CELL_H - 3)
	cell.bg = UI.Fill(cell:CreateTexture(nil, "BACKGROUND"), C.selected)
	cell.bg:SetPoint("TOPLEFT", 2, -2)
	cell.bg:SetPoint("BOTTOMRIGHT", -2, 2)
	cell.edge = Outline(cell, 2)
	cell.icon = cell:CreateTexture(nil, "ARTWORK")
	cell.icon:SetSize(ICON, ICON)
	cell.icon:SetPoint("TOP", 0, -10)
	-- (The button the action is already on, at the icon's corner.)
	cell.badge = UI.Text(cell, "GameFontHighlightSmall", C.text)
	cell.badge.keySize = 18
	cell.badge:SetPoint("CENTER", cell.icon, "TOPRIGHT", 2, -8)
	-- (This button's own action: "In Combat" in gold across the icon's foot.)
	cell.tagBg = UI.Fill(cell:CreateTexture(nil, "OVERLAY"), C.gold)
	cell.tagBg:SetSize(ICON + 22, 13)
	cell.tagBg:SetPoint("CENTER", cell.icon, "BOTTOM", 0, 0)
	cell.tag = UI.Text(cell, "GameFontHighlightSmall", C.box)
	cell.tag:SetPoint("CENTER", cell.tagBg)
	cell.name = UI.Text(cell, "GameFontHighlightSmall", C.text)
	cell.name:SetPoint("TOP", cell.icon, "BOTTOM", 0, -10)
	cell.name:SetWidth(CELL_W - 18)
	cell.name:SetWordWrap(false)
	cell:SetScript("OnClick", function()
		page.at, page.focus = (page.topRow - 1) * COLUMNS + index, "grid"
		page:Choose()
	end)
	return cell
end

function page:Build(frame)
	local body = CreateFrame("Frame", nil, frame)
	UI.Name(body, "editor")
	body:SetSize(EDIT_W, EDIT_H)
	body:SetPoint("TOP", 0, 0)
	self.body = body
	self.heading = UI.Text(body, "GameFontNormalHuge", C.text)
	self.heading.keySize = 26
	self.heading:SetPoint("TOPLEFT", PAD, -14)
	self.sub = UI.Text(body, "GameFontHighlightSmall", C.muted)
	self.sub:SetPoint("LEFT", self.heading, "RIGHT", 16, 0)
	self.sub:SetWidth(EDIT_W - 2 * PAD - 240)
	self.sub:SetJustifyH("LEFT")
	self.sub:SetWordWrap(false)

	self.cards, self.whichRows = {}, {}
	for index, which in ipairs(ns.WHICH) do
		local card = MakeCard(self, body, which, index)
		self.cards[which] = card
		self.whichRows[which] = card
	end

	-- The tab row, LT and RT at its ends.
	local tabsRow = CreateFrame("Frame", nil, body)
	UI.Name(tabsRow, "editor.tabs")
	tabsRow:SetPoint("TOPLEFT", PAD, TABS_Y)
	tabsRow:SetSize(EDIT_W - 2 * PAD, TABS_H)
	UI.Background(tabsRow, C.box)
	local lt = UI.Text(tabsRow, "GameFontHighlight", C.text)
	lt.keySize = 20
	lt:SetPoint("LEFT", 6, 0)
	lt:SetText("{lt}")
	local rt = UI.Text(tabsRow, "GameFontHighlight", C.text)
	rt.keySize = 20
	rt:SetPoint("RIGHT", -6, 0)
	rt:SetText("{rt}")
	self.tabsRow = tabsRow
	self.tabButtons = {}

	local grid = CreateFrame("Frame", nil, body)
	UI.Name(grid, "editor.grid")
	grid:SetPoint("TOPLEFT", PAD, GRID_Y)
	grid:SetSize(COLUMNS * CELL_W, ROWS * CELL_H)
	self.grid = grid
	self.cells = {}
	for index = 1, COLUMNS * ROWS do
		self.cells[index] = MakeCell(self, grid, index)
	end
	self.scroll = UI.ScrollBar(self.cells[COLUMNS], self.cells[COLUMNS * ROWS])
	self.empty = UI.Text(grid, "GameFontHighlight", C.muted)
	self.empty:SetPoint("TOPLEFT", 10, -16)
	self.empty:SetWidth(GRID_W - 20)
	self.empty:SetJustifyH("LEFT")
	self.note = UI.Text(body, "GameFontHighlightSmall", C.muted)
	self.note:SetPoint("BOTTOMLEFT", PAD, 6)
	self.note:SetWidth(GRID_W)
	self.note:SetJustifyH("LEFT")
	self.note:SetWordWrap(false)

	-- Beside the grid: the picked action, or what the picked card means.
	local panel = CreateFrame("Frame", nil, body)
	UI.Name(panel, "editor.panel")
	panel:SetPoint("TOPRIGHT", -PAD, GRID_Y)
	panel:SetSize(PANEL_W, EDIT_H + GRID_Y - NOTE_H)
	UI.Background(panel, C.box)
	panel.icon = panel:CreateTexture(nil, "ARTWORK")
	panel.icon:SetSize(44, 44)
	panel.icon:SetPoint("TOPLEFT", 12, -12)
	panel.title = UI.Text(panel, "GameFontNormalLarge", C.text)
	panel.title:SetPoint("TOPLEFT", panel.icon, "TOPRIGHT", 10, -2)
	panel.title:SetWidth(PANEL_W - 78)
	panel.title:SetJustifyH("LEFT")
	panel.title:SetWordWrap(false)
	panel.kind = UI.Text(panel, "GameFontHighlightSmall", C.muted)
	panel.kind:SetPoint("TOPLEFT", panel.title, "BOTTOMLEFT", 0, -4)
	panel.kind:SetWidth(PANEL_W - 78)
	panel.kind:SetJustifyH("LEFT")
	panel.kind:SetWordWrap(false)
	panel.about = UI.Text(panel, "GameFontHighlightSmall", C.text)
	panel.about:SetPoint("TOPLEFT", 12, -68)
	panel.about:SetWidth(PANEL_W - 24)
	panel.about:SetJustifyH("LEFT")
	panel.where = UI.Text(panel, "GameFontHighlightSmall", C.muted)
	panel.where:SetPoint("TOPLEFT", panel.about, "BOTTOMLEFT", 0, -8)
	panel.where:SetWidth(PANEL_W - 24)
	panel.where:SetJustifyH("LEFT")
	panel.where.keySize = 16
	panel.go = CreateFrame("Frame", nil, panel)
	UI.Name(panel.go, "editor.go")
	panel.go:SetPoint("BOTTOMLEFT", 10, 10)
	panel.go:SetPoint("BOTTOMRIGHT", -10, 10)
	panel.go:SetHeight(40)
	UI.Fill(panel.go:CreateTexture(nil, "BACKGROUND"), { 0.16, 0.13, 0.07, 1 }):SetAllPoints()
	Outline(panel.go, 1)
	panel.goText = UI.Text(panel.go, "GameFontHighlight", C.text)
	panel.goText.keySize = 20
	panel.goText:SetPoint("LEFT", 10, 0)
	panel.goText:SetWidth(PANEL_W - 40)
	panel.goText:SetJustifyH("LEFT")
	panel.goText:SetWordWrap(false)
	self.panel = panel
end

-- Opens the editor on a button; B returns to from. From Keybindings' controller view it opens
-- right there (that page's EditInPlace, as ConsolePort's OverviewEditor); from anywhere else, as
-- its own page.
function UI.EditButton(layer, spot, from)
	if from and from.EditInPlace and from.frame and from.frame:IsShown() then
		return from:EditInPlace(layer, spot)
	end
	page.layer, page.spot, page.back = layer, spot, from
	page.which, page.at, page.topRow, page.focus, page.tabIndex = "combat", 1, 1, "grid", nil
	UI.ShowPage(page)
end

-- What this button does now for which (In Combat, Out of Combat, Hold).
function page:Current(which)
	local bind = ns.GetBind(self.layer, self.spot) or {}
	if which == "combat" then
		return ns.CombatAction(self.layer, self.spot)
	end
	return bind[which]
end

-- Where each action already is, for the badges: the first button found, this layer first.
function page:BoundMap()
	local map = {}
	local layers = { self.layer }
	for _, layer in ipairs(ns.BIND_LAYERS) do
		if layer ~= self.layer then table.insert(layers, layer) end
	end
	for _, layer in ipairs(layers) do
		for _, entry in ipairs(ns.SPOTS) do
			local bind = ns.GetBind(layer, entry.spot) or {}
			for _, action in ipairs({ ns.CombatAction(layer, entry.spot), bind.idle, bind.hold }) do
				local key = ActionKey(action)
				if key and not map[key] then
					map[key] = { layer = layer, spot = entry.spot }
				end
			end
		end
	end
	return map
end

local CARD_SUB = { combat = "Pressed in a fight", idle = "Pick something to change it", hold = "Held for half a second" }
local CARD_ABOUT = {
	combat = "What this button does in a fight, and out of one when Out of Combat is empty. It is also the game's own crossbar slot for this button, when it has one.",
	idle = "What this button does when you are not in a fight. Empty: it does its In Combat action.\n\nExample: Battle Shout in a fight, your mount out of one.",
	hold = "What this button does when you hold it for half a second. A button with a Hold acts when you let go, so a tap can't be mistaken for a hold.",
}

function page:ShowCards()
	for _, which in ipairs(ns.WHICH) do
		local card = self.cards[which]
		local action = self:Current(which)
		local chosen = which == self.which
		-- (A shoulder layer's button with nothing of Padline's: what the game itself has there.)
		local game = which == "combat" and not action and not ns.GetBind(self.layer, self.spot)
			and not ns.OwnTargeting() and ns.GameLayerAction and ns.GameLayerAction(self.layer, self.spot) or nil
		card.icon:SetTexCoord(0, 1, 0, 1)
		if game then
			card.icon:SetShown(UI.ShowGameIcon(card.icon, game))
		else
			card.icon:SetShown(action ~= nil)
			if action then
				UI.ShowIcon(card.icon, action)
			end
		end
		card.name:SetText(action and ns.ActionText(action) or game and game.text
			or (which == "idle" and self:Current("combat") and "Same as In Combat") or "Not Bound")
		card.name:SetTextColor((action and C.text or C.muted)[1], (action and C.text or C.muted)[2], (action and C.text or C.muted)[3])
		local sub = CARD_SUB[which]
		if which == "hold" then
			local bind = ns.GetBind(self.layer, self.spot) or {}
			if ns.HoldAction(self.layer, self.spot) then
				sub = "Set: this button acts on release"
			elseif bind.hold then
				sub = "Off: a key binding can't share a button with Hold"
			end
		elseif which == "idle" and action then
			sub = "Out of a fight"
		elseif game then
			sub = "The game's own, until changed"
		elseif which == "combat" and action and action.default then
			sub = "Padline's own, until changed"
		end
		card.sub:SetText(sub)
		UI.Fill(card.bg, chosen and C.selected or C.box)
		card.edge:SetShown(chosen)
		card.tag:SetShown(chosen)
		card.label:SetTextColor((chosen and C.gold or C.muted)[1], (chosen and C.gold or C.muted)[2], (chosen and C.gold or C.muted)[3])
	end
end

local TAB_ICON = 18
function page:ShowTabs()
	local count = #self.tabList
	local width = math.floor((EDIT_W - 2 * PAD - 96) / math.max(1, count))
	for index, tab in ipairs(self.tabList) do
		local button = self.tabButtons[index]
		if not button then
			button = CreateFrame("Button", nil, self.tabsRow)
			UI.Name(button, "tabs.tab")
			button:SetHeight(TABS_H - 4)
			button.bg = UI.Fill(button:CreateTexture(nil, "BACKGROUND"), C.selected)
			button.bg:SetAllPoints()
			button.line = UI.Fill(button:CreateTexture(nil, "ARTWORK"), C.gold)
			button.line:SetPoint("BOTTOMLEFT")
			button.line:SetPoint("BOTTOMRIGHT")
			button.line:SetHeight(2)
			button.label = UI.Text(button, "GameFontHighlight", C.text)
			button.label:SetPoint("CENTER")
			button.label:SetWordWrap(false)
			-- (The spellbook's own picture of the tab: General and each spec, the author 9 Dec.)
			button.icon = button:CreateTexture(nil, "ARTWORK")
			button.icon:SetSize(TAB_ICON, TAB_ICON)
			button.icon:SetPoint("LEFT", 6, 0)
			button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			button:SetScript("OnClick", function()
				self.tabIndex, self.at, self.topRow, self.focus = button.index, 1, 1, "grid"
				self:Show()
			end)
			self.tabButtons[index] = button
		end
		button.index = index
		button:SetWidth(width - 2)
		button:ClearAllPoints()
		button:SetPoint("LEFT", 48 + (index - 1) * width, 0)
		local room = tab.icon and (TAB_ICON + 4) or 0
		button.icon:SetShown(tab.icon ~= nil)
		button.icon:SetTexture(tab.icon)
		button.label:ClearAllPoints()
		button.label:SetPoint("CENTER", room / 2 + (tab.icon and 2 or 0), 0)
		button.label:SetWidth(width - 10 - room)
		button.label:SetText(tab.name)
		local on = index == self.tabIndex
		button.bg:SetShown(on)
		button.line:SetShown(on)
		button.label:SetTextColor((on and C.text or C.muted)[1], (on and C.text or C.muted)[2], (on and C.text or C.muted)[3])
		button:Show()
	end
	for index = count + 1, #self.tabButtons do
		self.tabButtons[index]:Hide()
	end
end

-- The tab and cell to start on: where this button's action for which already is.
function page:StartAt()
	local current = self:Current(self.which)
	for tabIndex, tab in ipairs(self.tabList) do
		for at, entry in ipairs(tab.entries) do
			if Same(entry.action, current) then
				return tabIndex, at
			end
		end
	end
	return 1, 1
end

function page:Show()
	self.heading:SetText("Edit  " .. ns.BindKeys(self.layer, self.spot))
	local shoulder = ns.SHOULDER_SPOT[self.layer]
	local targeting = ns.OwnTargeting()
	self.sub:SetText(targeting and (shoulder or self.spot == "lb" or self.spot == "rb")
			and (self.layer == "" and "Tapped: let go with no other button pressed. Held, it is a layer. Unbind Key gives Padline's own targeting back."
				or "Padline's own targeting until changed. Unbind Key gives it back.")
		or self.layer == "LBRB" and "In place of the game's Shortcuts button there while {lb} and {rb} are both held. Unbind Key gives it back."
		or shoulder and ("In place of the game's targeting button there while {%s} is held. Unbind Key gives it back."):format(shoulder)
		or ns.CrossbarSlot(self.layer, self.spot) and "In Combat is also the game's own crossbar slot for this button."
		or self.spot == "view" and "The game focuses its pop-ups with this button. Anything set here takes that away; Unbind Key gives it back."
		or "This button has no crossbar slot: Padline keeps its action.")
	self.tabList = Tabs()
	if not self.tabIndex or not self.tabList[self.tabIndex] then
		self.tabIndex, self.at = self:StartAt()
		self.topRow = 1
	end
	local tab = self.tabList[self.tabIndex]
	self.list = tab.entries
	self.at = math.max(1, math.min(self.at or 1, math.max(1, #self.list)))
	self:ShowCards()
	self:ShowTabs()

	-- The grid, scrolled so the picked cell shows.
	local row = math.floor((self.at - 1) / COLUMNS) + 1
	self.topRow = math.max(1, math.min(self.topRow or 1, row))
	if row > self.topRow + ROWS - 1 then
		self.topRow = row - ROWS + 1
	end
	local bound = self:BoundMap()
	local mine = {}
	for _, which in ipairs(ns.WHICH) do
		local key = ActionKey(self:Current(which))
		if key and not mine[key] then mine[key] = WHICH_LABEL[which] end
	end
	for index, cell in ipairs(self.cells) do
		local at = (self.topRow - 1) * COLUMNS + index
		local entry = self.list[at]
		cell:SetShown(entry ~= nil)
		if entry then
			if entry.atlas then
				cell.icon:SetAtlas(entry.atlas)
			else
				cell.icon:SetTexture(entry.icon or 134400)
			end
			cell.name:SetText(entry.text or "?")
			local key = ActionKey(entry.action)
			local where = key and bound[key]
			cell.badge:SetShown(where ~= nil)
			if where then
				cell.badge:SetText(where.layer == self.layer and ("{" .. where.spot .. "}") or ns.BindKeys(where.layer, where.spot))
			end
			local label = key and mine[key]
			cell.tagBg:SetShown(label ~= nil)
			cell.tag:SetShown(label ~= nil)
			cell.tag:SetText(label or "")
			local picked = self.focus == "grid" and at == self.at
			cell.bg:SetShown(picked)
			cell.edge:SetShown(picked)
		end
	end
	self.scroll:Set(self.topRow, ROWS, math.ceil(#self.list / COLUMNS))
	self.empty:SetShown(#self.list == 0)
	self.empty:SetText(tab.default and "Game Default: {bottom} gives this button back to WoW Forever's own controller setup on this layer."
		or "Nothing here yet.")
	self.note:SetText("An action already on a button shows that button. Gold marks what this button does now.")
	self:ShowPanel(tab)

	local label = WHICH_LABEL[self.which]
	if self.focus == "cards" then
		self.hints = { { "bottom", "Choose" }, { "right", "Back" }, { "left", "Unbind Key" }, { "dpad", "Move" }, { "ltrt", "Tab" } }
	else
		self.hints = { { "bottom", tab.default and "Game Default" or ("Set as " .. label) }, { "right", "Back" }, { "left", "Unbind Key" },
			{ "dpad", "Move" }, { "ltrt", "Tab" } }
	end
	if ns.db.advanced then
		table.insert(self.hints, { "r3", "Rules" })
	end
end

function page:ShowPanel(tab)
	local panel = self.panel
	local label = WHICH_LABEL[self.which]
	if self.focus == "cards" then
		local action = self:Current(self.which)
		panel.icon:SetShown(action ~= nil)
		if action then UI.ShowIcon(panel.icon, action) end
		panel.title:SetText(label)
		panel.kind:SetText(action and ns.ActionText(action) or "Not Bound")
		panel.about:SetText(CARD_ABOUT[self.which])
		local rules = #ns.Rules(self.layer, self.spot)
		panel.where:SetText("{down} Pick its action below\n{left} Unbind Key"
			.. (ns.db.advanced and ("\nRules: %s ({r3} opens them)"):format(rules > 0 and rules or "none") or ""))
		panel.goText:SetText("{bottom} Choose")
		return
	end
	local entry = self.list[self.at]
	panel.icon:SetShown(entry ~= nil)
	if not entry then
		panel.title:SetText(tab.name)
		panel.kind:SetText("")
		panel.about:SetText(tab.default and "Takes Padline's action off this button for " .. label .. ": the game's own setup does it again."
			or "Nothing to pick on this tab.")
		panel.where:SetText("")
		panel.goText:SetText(tab.default and ("{bottom} Game Default for " .. label) or "")
		return
	end
	if entry.atlas then panel.icon:SetAtlas(entry.atlas) else panel.icon:SetTexture(entry.icon or 134400) end
	panel.title:SetText(entry.text and entry.text:gsub("|c%x%x%x%x%x%x%x%x(.-)|r", "%1") or "?")
	panel.kind:SetText(entry.sub or "")
	local about = ""
	local action = entry.action
	if action and action.kind == "spell" and C_Spell and C_Spell.GetSpellDescription then
		about = C_Spell.GetSpellDescription(action.id) or ""
	elseif action and action.kind == "item" and C_Item and C_Item.GetItemCount then
		about = ("%d in your bags."):format(C_Item.GetItemCount(action.id) or 0)
	elseif action and action.kind == "ring" then
		about = "Opens this ring while the button is held; let go to cast the spot you point at."
	elseif action and action.kind == "macro" then
		about = "The game's own macro. Write or change it in the game's Macros window (/macro)."
	end
	panel.about:SetText(about)
	local where = action and ns.WhereBound(action) or "Not Bound"
	panel.where:SetText(where == "Not Bound" and "Not on any button yet." or ("On " .. where))
	panel.goText:SetText("{bottom} Set as " .. label)
end

function page:Choose()
	local tab = self.tabList and self.tabList[self.tabIndex]
	if not tab then
		return
	end
	if tab.default then
		ns.SetBind(self.layer, self.spot, self.which, nil)
		self:Show()
		return
	end
	local entry = self.list[self.at]
	if not (entry and entry.action) then
		return
	end
	ns.SetBind(self.layer, self.spot, self.which, entry.action)
	self:Show()
end

local function Step(list, which, step)
	for index, value in ipairs(list) do
		if value == which then
			return list[math.max(1, math.min(#list, index + step))]
		end
	end
	return list[1]
end

function page:MoveInGrid(spot)
	local count = #(self.list or {})
	local at = self.at or 1
	local column = (at - 1) % COLUMNS
	if spot == "dleft" then
		if column > 0 then at = at - 1 end
	elseif spot == "dright" then
		if column < COLUMNS - 1 and at < count then at = at + 1 end
	elseif spot == "up" then
		if at - COLUMNS >= 1 then
			at = at - COLUMNS
		else
			-- (Up from the top row: the cards.)
			self.focus = "cards"
		end
	elseif spot == "down" then
		local lastRow = math.floor((math.max(1, count) - 1) / COLUMNS)
		if math.floor((at - 1) / COLUMNS) < lastRow then
			at = math.min(count, at + COLUMNS)
		end
	end
	self.at = at
	if self.at < (self.topRow - 1) * COLUMNS + 1 then
		self.topRow = math.floor((self.at - 1) / COLUMNS) + 1
	end
end

function page:OnPad(spot)
	local move = spot == "up" or spot == "down" or spot == "dleft" or spot == "dright"
	if move and self.focus == "cards" then
		if spot == "dleft" or spot == "dright" then
			self.which = Step(ns.WHICH, self.which, spot == "dleft" and -1 or 1)
		elseif spot == "down" then
			self.focus = "grid"
		end
	elseif move then
		self:MoveInGrid(spot)
	elseif spot == "lt" or spot == "rt" then
		self.tabIndex = (self.tabIndex - 1 + (spot == "lt" and -1 or 1)) % #self.tabList + 1
		self.at, self.topRow = 1, 1
	elseif spot == "bottom" then
		if self.focus == "cards" then
			-- (A on a card: pick its action in the grid.)
			self.focus = "grid"
		else
			self:Choose()
			return true
		end
	elseif spot == "left" then
		ns.SetBind(self.layer, self.spot, self.which, nil)
	elseif spot == "right" then
		if self.host then
			return self.host:CloseEdit()
		end
		UI.ShowPage(self.back or UI.KeybindingsPage)
		return true
	elseif spot == "r3" and ns.db.advanced then
		UI.EditRules(self.layer, self.spot, self.host or self)
		return true
	else
		return false
	end
	self:Show()
	return true
end
UI.AddPage(page)
UI.EditorPage = page
