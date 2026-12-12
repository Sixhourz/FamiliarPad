-- Keybindings › All Actions: everything you can bind, as Choose Action shows it, each with the
-- button it is on (spec doc "Home, Your Buttons, All Actions, Reset", part D, 12 Dec; mockup
-- section 2, OK'd by the author 11 Dec 4:51 PM CT). It replaces the two-column Binds list (the author, 9 Dec:
-- "a full list of everything that can be bound"; 11 Dec 4:54 PM: one layout, Choose Action's).
--
-- Scope. Choose Action's own layout: the tab column down the left (UI.ActionColumn), the grid
-- of actions (UI.ActionCell, the same cells), and beside them About this action. The column, in
-- order: Not on a Button (the spells you know that are on no button), General, each spec of the
-- spellbook, Items, Macros, Special actions, Rings (UI.ActionTabs: one list, rule 9). Under each
-- cell, where the action is: its button's pictures (UI.PlaceKeys); a cell on no button is dimmed
-- and says Not on a button.
--   {bottom} on a cell: Quick Bind with the action in hand (the window closes, the bar lights up,
--   the next button pressed takes it), then this page again. {left}: Unbind; on several buttons
--   a choice list asks which, or Every Button. {top}: Quick Bind from any cell (the author's pick, 10
--   Dec). {view}: Search.
--   RULE 10 EXCEPTION (the author, 11 Dec 4:54 PM: on Your Buttons' mockup he saw L2 / R2 doing two
--   jobs): here {lt} / {rt} stay the window's page tabs, so the column is reached by the D-pad
--   only: {dleft} from the grid's left edge onto it, {up} / {down} through it, {dright} back. Its
--   head row says so in place of {lt} {rt}. The only screen allowed it (CLAUDE.md rule 10;
--   tests/verify.py's spell-list check).
--
-- Promises.
--  1. Every action that can go on a button is in the grid, once, under its tab (spells under
--     Not on a Button too while they are on none).
--  2. A cell's line is where the action is now: what the bar shows first, "+1" for each more;
--     else it is dimmed and says Not on a button.
--  3. Unbind never touches the game's own buttons unless asked on its own cell (as the list
--     did), and changes nothing in a fight.
--  4. Nothing changes a button without a press of {bottom} or {left} on its cell.
--  5. The page passes the layout check at every size, with the longest names.
--  6. {lt} / {rt} always change the window's tab here; the D-pad alone reaches the column.
--  7. The prompt line names only what works on the cell with focus: Unbind only on one that is
--     on a button.
--  8. The panel names every button the cell is on, and in words what the last press did.
--
-- Done when seen in the game: All Actions, {dleft} from the left edge onto the column, {up} /
-- {down} through it, {dright} back. A bound spell shows its button; {left} empties it. {bottom}
-- on an unbound one: Quick Bind opens with it in hand; a button pressed takes it; the page is
-- back and the cell shows that button.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local ASIDE_W = 300
local FRAMED = UI.ICON_FRAME
local COLUMNS, ROWS = 6, 6
local CELL_W, CELL_H = 116, 84
local ICON_TOP = 6 -- (the icon's top in its cell; its button's line under it)
local KEYS_H = 20
local GAP = 16
local GRID_X = S.pad + UI.ACTION_SIDE + GAP
local LOOSE = "Not on a Button"
local LOOSE_ICON = 134400 -- (the game's question mark: the spells still looking for a button)
local HEAD = "{dleft} Onto the tabs"
local HEAD_ON = "{up} {down} Tab  {dright} Back"

local page = { section = "Keybindings", tab = "All Actions", title = "All Actions",
	sub = "Everything you can bind, and the button each is on. {bottom} puts it on a button of your real bar.",
	rows = {}, at = 1, topRow = 1 }
UI.AllActionsPage = page
UI.KeybindingsPage = page -- (the page Button rules and Quick Bind go back to)

local function Builtin(entry)
	return entry.builtin and entry.builtin() or nil
end

local function Keys(self, entry)
	return UI.PlaceKeys(ns.Places(entry.action, self.map), entry.game, Builtin(entry))
end

-- The column: Not on a Button first, then the lists every picker shows.
local function Tabs(self)
	local tabs = UI.ActionTabs()
	local loose = { name = LOOSE, icon = LOOSE_ICON, entries = {}, loose = true }
	for _, tab in ipairs(tabs) do
		if tab.spells then
			for _, entry in ipairs(tab.entries) do
				if not ns.Places(entry.action, self.map) then
					table.insert(loose.entries, entry)
				end
			end
		end
	end
	table.insert(tabs, 1, loose)
	return tabs
end

-- Every button it is on, as places to take it off one at a time.
local function Spots(self, entry)
	local spots = {}
	for _, place in ipairs(ns.Places(entry.action, self.map) or {}) do
		table.insert(spots, place)
	end
	if entry.game and not ns.CombatAction("", entry.game) and not ns.GameFaceOff(entry.game) then
		table.insert(spots, 1, { layer = "", spot = entry.game, which = "combat", game = true })
	end
	return spots
end

page.Spots = Spots

-- The prompt line: only what works on the cell with focus (promise 7), in the fixed order.
local function Hints(self, entry)
	local list = { { "view", "Search" }, { "lbrb", "Section" }, { "ltrt", "Tab" }, { "dpad", "Move" } }
	if self.strip and self.strip.focused then
		table.insert(list, { "top", "Quick Bind" })
		table.insert(list, { "right", "Back" })
		return list
	end
	if entry and #self.Spots(self, entry) > 0 then
		table.insert(list, { "left", UI.UNBIND })
	end
	table.insert(list, { "top", "Quick Bind" })
	if entry then
		table.insert(list, { "bottom", "Bind" })
	end
	table.insert(list, { "right", "Back" })
	return list
end
page.HintsFor = Hints

local function DrawAside(self, entry)
	local shown = entry and UI.ShowIcon(self.icon, entry.action) ~= false
	self.icon:SetShown(shown and true or false)
	local framed = self.icon.frame ~= nil
	if framed then
		self.icon.frame:SetShown(shown and true or false)
	end
	local beside = shown and (framed and 12 + FRAMED.right or 12) or -self.iconX
	local taken = shown and self.iconX + 44 + beside or 0
	self.name:SetPoint("TOPLEFT", self.icon, shown and "TOPRIGHT" or "TOPLEFT", beside, -2)
	self.name:SetWidth(ASIDE_W - 2 * S.pad - taken)
	self.kind:SetWidth(ASIDE_W - 2 * S.pad - taken)
	self.where:SetText("")
	local tab = self.tabList[self.tabIndex]
	if self.strip.focused or not entry then
		self.aboutTitle:SetText("About this tab")
		self.name:SetText(tab and tab.name or "")
		local count = tab and #tab.entries or 0
		self.kind:SetText(count == 1 and "1 action" or (count .. " actions"))
		self.about:SetText(tab and tab.loose and "The spells you know that are on no button." or "")
		self.icon:Hide()
		if framed then
			self.icon.frame:Hide()
		end
		self.name:SetPoint("TOPLEFT", self.icon, "TOPLEFT", -self.iconX, -2)
		self.name:SetWidth(ASIDE_W - 2 * S.pad)
	else
		self.aboutTitle:SetText("About this action")
		self.name:SetText(entry.text or "?")
		self.kind:SetText(entry.sub or "")
		self.about:SetText(UI.ActionAbout(entry))
		self.where:SetText("On: " .. ns.WhereBound(entry.action, entry.game, self.map, Builtin(entry)))
	end
	-- (A long name, cut short nowhere here, may take two lines.)
	local below = self.name:GetStringHeight() + 4 + self.kind:GetStringHeight() + 2
	local under = shown and framed and FRAMED.bottom or 0
	self.about:SetPoint("TOPLEFT", self.icon, "BOTTOMLEFT", -(self.iconX or 0), -14 - math.max(under, below - 44))
end

local function Draw(self)
	self.tabIndex = math.max(1, math.min(self.tabIndex or 1, #self.tabList))
	local tab = self.tabList[self.tabIndex]
	self.list = tab and tab.entries or {}
	self.at = math.max(1, math.min(self.at or 1, math.max(1, #self.list)))
	self.strip:Set(self.tabList, self.tabIndex, function(index)
		self.tabIndex, self.at, self.topRow = index, 1, 1
		self.strip:Leave()
		Draw(self)
	end)
	self.strip:Head(self.strip.focused and HEAD_ON or HEAD)

	-- The grid, scrolled so the cell with focus shows.
	local row = math.floor((self.at - 1) / COLUMNS) + 1
	self.topRow = math.max(1, math.min(self.topRow or 1, row))
	if row > self.topRow + ROWS - 1 then
		self.topRow = row - ROWS + 1
	end
	for index, cell in ipairs(self.cells) do
		local at = (self.topRow - 1) * COLUMNS + index
		local entry = self.list[at]
		UI.ActionCellShow(cell, entry, entry ~= nil and at == self.at and not self.strip.focused, false)
		if entry then
			local keys = Keys(self, entry)
			cell.keys:SetText(keys or "Not on a button")
			local color = keys and C.text or C.muted
			cell.keys:SetTextColor(color[1], color[2], color[3], 1)
			cell.keys:Show()
			-- (Dimmed: on no button.)
			cell.icon:SetDesaturated(not keys)
			cell.icon:SetAlpha(keys and 1 or 0.55)
		else
			cell.keys:Hide()
		end
		cell:SetShown(#self.list > 0) -- (an empty tab: its words alone, no empty sockets under them)
	end
	self.scroll:Set(self.topRow, ROWS, math.ceil(#self.list / COLUMNS))
	self.empty:SetShown(#self.list == 0)
	self.empty:SetText(tab and tab.loose and "Every spell you know is on a button." or "Nothing here yet.")

	local entry = self.list[self.at]
	DrawAside(self, entry)
	UI.ShowResult(self, self.message)
	self.message = nil
	UI.SetHints(Hints(self, entry))
end

function page:Refresh()
	self.map = ns.BoundMap()
	self.tabList = Tabs(self)
	-- (First opened: on Not on a Button while it holds spells, else General.)
	self.tabIndex = self.tabIndex or (#self.tabList[1].entries > 0 and 1 or 2)
	Draw(self)
end
function page:Show()
	self:Refresh()
end
-- What has the focus, for the window's move tick: the tab, the cell, and whether the column has it.
function page:FocusKey()
	return (self.tabIndex or 0) * 100000 + (self.at or 0) * 2 + (self.strip and self.strip.focused and 1 or 0)
end

-- Picks the cell of the action named text (its first tab, or tabName's): true if found. For the
-- tests and the search.
function page:Find(text, tabName)
	self.map = self.map or ns.BoundMap()
	self.tabList = self.tabList or Tabs(self)
	for index, tab in ipairs(self.tabList) do
		if not tabName or tab.name == tabName then
			for at, entry in ipairs(tab.entries) do
				if entry.text == text then
					self.tabIndex, self.at = index, at
					if self.strip then
						self.strip:Leave()
					end
					return entry
				end
			end
		end
	end
end

local function Bind(self, entry)
	if InCombatLockdown() then
		self.message = "Binding waits for the fight to end."
		return
	end
	-- (Its own table, not the cell's: the lists are made again when the window comes back.)
	UI.QuickBind.Enter({ carry = { action = entry.action, text = entry.text, which = entry.which }, back = self })
end

local function Unbound(self, entry, count)
	if count > 0 then
		self.message = ("%s is off %s."):format(entry.text, count == 1 and "its button" or (count .. " buttons"))
	elseif Keys(self, entry) then
		self.message = "That way in is built in: it stays."
	else
		self.message = ("%s is on no button."):format(entry.text)
	end
	ns.Log("ui", "all actions: unbind %s (%d)", tostring(entry.text), count)
	self.map = ns.BoundMap()
	self.tabList = Tabs(self)
end

-- On several buttons: which (the author's spec, 11 Dec: "a choice list when it's on several").
local function UnbindList(self, entry, cell)
	local spots = Spots(self, entry)
	local choices = {}
	for index, place in ipairs(spots) do
		local keys = ns.BindKeys(place.layer, place.spot)
		table.insert(choices, { index, ("Off %s (%s)"):format(keys, place.game and "the game's" or ns.WHICH_SAID[place.which]) })
	end
	table.insert(choices, { "all", "Off Every Button" })
	return {
		label = UI.UNBIND, kind = "choice", menu = true, choices = choices, page = self, frame = cell, anchor = cell,
		get = function() return nil end,
		set = function(what)
			if InCombatLockdown() then
				self.message = "Binding waits for the fight to end."
				Draw(self)
				return
			end
			if what == "all" then
				Unbound(self, entry, ns.UnbindAction(entry.action, nil, entry.game))
			else
				Unbound(self, entry, ns.UnbindPlace(entry.action, spots[what]))
			end
			Draw(self)
		end,
	}
end

local function Unbind(self, entry)
	if InCombatLockdown() then
		self.message = "Binding waits for the fight to end."
		return
	end
	if #Spots(self, entry) > 1 then
		local cell = self.cells[self.at - (self.topRow - 1) * COLUMNS]
		UI.OpenChoiceList(UnbindList(self, entry, cell or self.grid))
		return true
	end
	Unbound(self, entry, ns.UnbindAction(entry.action, nil, entry.game))
end

function page:OnPad(spot)
	local count = #(self.list or {})
	if self.strip:Pad(spot, { at = self.at or 1, columns = COLUMNS, count = count, tab = self.tabIndex,
		tabs = #self.tabList, top = self.topRow,
		SetTab = function(index) self.tabIndex, self.at, self.topRow = index, 1, 1 end,
		SetAt = function(at) self.at = at end }) then
		Draw(self)
		return true
	end
	local entry = self.list and self.list[self.at]
	if spot == "up" or spot == "down" or spot == "dleft" or spot == "dright" then
		self.at = UI.GridMove(self.at or 1, count, COLUMNS, spot) -- (the window ticks: FocusKey)
	elseif spot == "top" then
		UI.QuickBind.Enter({ back = self })
		return UI.QuickBind.IsOpen() or (Draw(self) or true)
	elseif spot == "bottom" and self.strip.focused then
		return true
	elseif spot == "bottom" and entry then
		Bind(self, entry)
		if UI.QuickBind.IsOpen() then
			return true
		end
	elseif spot == "left" and entry and not self.strip.focused then
		if Unbind(self, entry) then
			return true
		end
	elseif spot == "bottom" or spot == "left" then
		return true
	else
		return false -- (L2 / R2: the window's page tabs; Circle, Search: the window's)
	end
	Draw(self)
	return true
end

function page:Build(frame)
	local heading = UI.Text(frame, "GameFontNormalHuge", C.text)
	heading:SetPoint("TOPLEFT", S.pad, -18)
	heading:SetText(self.title)
	local sub = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	sub:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -4)
	sub:SetText(self.sub)

	local aside = CreateFrame("Frame", nil, frame)
	UI.Name(aside, "aside")
	aside:SetPoint("TOPRIGHT")
	aside:SetPoint("BOTTOMRIGHT")
	aside:SetWidth(ASIDE_W)
	UI.Background(aside, C.panel)
	UI.Line(aside, "LEFT")

	-- Down the left, the tabs: the D-pad's alone here (the rule 10 exception, see the top).
	self.strip = UI.ActionColumn(frame, ROWS * CELL_H, "allactions.tabs", HEAD)
	self.strip.frame:SetPoint("TOPLEFT", S.pad, -UI.PAGE_TOP)

	local grid = CreateFrame("Frame", nil, frame)
	UI.Name(grid, "allactions.grid")
	grid:SetPoint("TOPLEFT", GRID_X, -UI.PAGE_TOP)
	grid:SetSize(COLUMNS * CELL_W + UI.SCROLL_GAP + UI.SCROLL_BAR, ROWS * CELL_H) -- (its scroll bar's lane too)
	self.grid, self.cells = grid, {}
	local dressed = UI.ActionCellDressed()
	for index = 1, COLUMNS * ROWS do
		local cell = UI.ActionCell(grid, "allactions.cell", CELL_W - 8, CELL_H - 4, dressed, function()
			local at = (self.topRow - 1) * COLUMNS + index
			if self.list and self.list[at] then
				self.at = at
				self.strip:Leave()
				self:OnPad("bottom")
			end
		end)
		local column, row = (index - 1) % COLUMNS, math.floor((index - 1) / COLUMNS)
		cell:SetPoint("TOPLEFT", column * CELL_W + 4, -row * CELL_H - 2)
		cell.icon:ClearAllPoints()
		cell.icon:SetPoint("TOP", cell, "TOP", 0, -ICON_TOP)
		-- Where it is: its button's pictures, or Not on a button.
		cell.keys = UI.Text(cell, "GameFontHighlightSmall", C.text)
		cell.keys.keySize = 16
		cell.keys:SetPoint("BOTTOM", cell, "BOTTOM", 0, 2)
		cell.keys:SetSize(CELL_W - 8, KEYS_H)
		cell.keys:SetJustifyH("CENTER")
		cell.keys:SetWordWrap(false)
		cell.keys.padlineMayCut = true -- (three buttons and a count end "…"; the panel has them all)
		UI.Mouse.Hover(cell, function()
			local at = (self.topRow - 1) * COLUMNS + index
			if self.list and self.list[at] then
				self.at = at
				self.strip:Leave()
				Draw(self)
			end
		end)
		self.cells[index] = cell
	end
	self.scroll = UI.ScrollBar(self.cells[COLUMNS], self.cells[COLUMNS * ROWS])
	self.empty = UI.Text(grid, "GameFontHighlight", C.muted)
	self.empty:SetPoint("TOPLEFT", 10, -16)
	self.empty:SetWidth(COLUMNS * CELL_W - 20)
	self.empty:SetJustifyH("LEFT")

	-- About the cell with focus: no gold (gold is focus and the current tab only).
	local width = ASIDE_W - 2 * S.pad
	self.aboutTitle = UI.Text(aside, "GameFontNormalSmall", C.muted)
	self.aboutTitle:SetPoint("TOPLEFT", S.pad, -18)
	UI.AboutRule(aside, self.aboutTitle, width)
	self.icon = aside:CreateTexture(nil, "ARTWORK")
	self.icon:SetSize(44, 44)
	self.iconX = 0
	if UI.IconFrame(self.icon) then
		self.iconX = FRAMED.left - 16
	end
	self.icon:SetPoint("TOPLEFT", self.aboutTitle, "BOTTOMLEFT", self.iconX, self.iconX > 0 and -(12 + FRAMED.top - 4) or -12)
	self.name = UI.Text(aside, "GameFontNormalLarge", C.text)
	self.name:SetJustifyH("LEFT")
	self.kind = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	self.kind:SetPoint("TOPLEFT", self.name, "BOTTOMLEFT", 0, -4)
	self.kind:SetJustifyH("LEFT")
	self.kind:SetWordWrap(false)
	self.about = UI.Text(aside, "GameFontHighlight", C.text)
	self.about:SetPoint("TOPLEFT", self.icon, "BOTTOMLEFT", -self.iconX, -14)
	self.about:SetWidth(width)
	self.about:SetJustifyH("LEFT")
	self.where = UI.Text(aside, "GameFontHighlight", C.text)
	self.where.keySize = 20
	self.where:SetPoint("TOPLEFT", self.about, "BOTTOMLEFT", 0, -12)
	self.where:SetWidth(width)
	self.where:SetJustifyH("LEFT")
	local result = UI.ResultLine(aside, width)
	UI.Name(result, "allactions.result")
	result:SetPoint("TOPLEFT", self.where, "BOTTOMLEFT", 0, -14)
	self.result = result
end

UI.AddPage(page)
