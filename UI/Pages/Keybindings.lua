-- Keybindings › Binds: everything you can bind, in one list, each with the button it is on
-- (the author, 9 Dec: "a full list of everything that can be bound ... similar to ConsolePort";
-- "they're 2 tabs. Config + Binds"; "condense Special Actions into one Group, and children
-- groups"). Boards D1 and D2. The controller picture, the List and the in-window editor it
-- replaces are gone: a button is changed on the real bar, in Quick Bind (UI/QuickBind.lua).
--
-- Redesign group 2 (10 Dec, spec doc "Redesign group 2", boards G2Binds and G2Special): Quick
-- Bind is the list's first row, the list is one level deep, the prompt line names only what
-- works on the row, and the panel is About this action, with no gold.
--
-- Scope. The list's first row is Quick Bind: the way in that starts from a button. Under it, in
-- sections that open and close: Not on a button yet (the spells known that are on no button;
-- only while there are some), General and each spec of the spellbook, Items, Macros, Special
-- actions (one section, its four groups inside as headings that focus skips) and Rings. They are the
-- lists Quick Bind's Choose Action shows as its tabs (UI.ActionTabs: one list, rule 9). Each
-- row: its picture, its name, and its button or Not Bound. The panel beside says what the row
-- picked does and every place it is.
--   A on a section shows or hides it. D-pad Left and Right hop to the row at the same height in
--   the other column, the view moving on one column past its edge. A on a row is Bind: the window closes, the bar lights up with the action in hand,
--   and the next button pressed takes it (the spellbook's own Bind step); then the list is
--   back. X is Unbind: the action comes off every button the player put it on. A on Quick Bind
--   opens it. Y does nothing here (Triangle is the closed list of second actions: an action in
--   this list has none).
--
-- Promises.
--  1. Every action that can go on a button is in the list, once in its own section.
--  2. A row's button is where the action is now: what the bar shows first, "+1" for each more.
--  3. Unbind never touches the game's own buttons (Jump on A) or Padline's default targeting.
--  4. Nothing here changes a button without a press of A or X on its row.
--  5. The page passes the layout check at every size, with the longest names.
--  6. Quick Bind is reached like any row; the list is never more than one level deep.
--  7. The prompt line names only what works on the row with focus: Unbind only on a row that
--     is on a button; A says Bind, Show, Hide or Open.
--  8. The panel names every button the row is on, and in words what the last press did.
--  9. Two columns (11 Dec): Down from the foot of the left column goes to the top of the right;
--     the view moves a whole column, never half; Left and Right hop columns; a name cut short in
--     its column ends in "..." and is whole in the panel; under the columns, "Rows 1 to 26 of 68".
--
-- Done when seen in the game: Keybindings opens on Binds, focus on Quick Bind. Not on a button
-- yet is open and lists spells on no button. A on one: the window closes, the bar is lit, the banner names the
-- spell; hold LT, press B: the list is back, the spell has left Not on a button yet and its
-- row under its spec shows LT + B. X on that row: Not Bound again. Special actions opens to
-- four headings that Down skips; Target Nearest Enemy shows R1.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

-- Two columns (the author's pick on a card, 10 Dec 6:29 PM CT: "so much white space right of
-- bindings"): the list runs down the left column, then the right, 26 rows in view. The About
-- panel is 300 here (360 elsewhere) so each column is 436. The only page in two columns: its rows
-- have no Left / Right values (Style board).
local ASIDE_W = 300
local LIST_W = 436
local COLUMN_GAP = 24
local FRAMED = UI.ICON_FRAME
local PER_COLUMN = 13 -- (rows 36 tall since the redesign of 10 Dec)
local VISIBLE = 2 * PER_COLUMN
local MUTED = "|cff9aa3ad%s|r"

local page = { section = "Keybindings", tab = "Binds", title = "Binds",
	sub = "Everything you can bind, and the button each is on. A button is changed on your real bar.",
	at = 1, top = 1, rows = {}, open = { unbound = true } }
UI.BindsPage = page
UI.KeybindingsPage = page -- (the page Button rules and the search go back to)

-- The list as it shows now: the sections, and the rows of those that are open.
local function Lay(self)
	local list = { { quick = true, text = "Quick Bind", about = "Starts from a button instead: the window closes, your bar lights up, and the button you press is the one you change." } }
	local function Fold(key, text, count, level, about, icon)
		local open = self.open[key] and true or false
		table.insert(list, { fold = key, text = text, count = count, level = level, open = open, about = about, icon = icon })
		return open
	end
	local function Rows(entries, level, parent)
		for _, entry in ipairs(entries) do
			-- (A row of its own: a spell is under its spec and, while unbound, on top too.)
			table.insert(list, setmetatable({ level = level, parent = parent }, { __index = entry }))
		end
	end
	local loose = {}
	for _, tab in ipairs(self.tabs) do
		if tab.spells then
			for _, entry in ipairs(tab.entries) do
				if not ns.Places(entry.action, self.map) then
					table.insert(loose, entry)
				end
			end
		end
	end
	if #loose > 0 and Fold("unbound", "Not on a button yet", #loose, 0, "The spells you know that are on no button.") then
		Rows(loose, 1, "unbound")
	end
	for _, tab in ipairs(self.tabs) do
		local key = "tab:" .. tab.name
		if Fold(key, tab.name, #tab.entries, 0, tab.special and "The actions every class has, in four groups."
			or tab.spells and "Spells from your spellbook." or nil, tab.icon) then
			if tab.special then
				for _, group in ipairs(ns.SPECIAL_GROUPS) do
					local inside = {}
					for _, entry in ipairs(tab.entries) do
						if entry.group == group then
							table.insert(inside, entry)
						end
					end
					-- (A heading, not a section in a section: the list is one level deep.)
					if #inside > 0 then
						table.insert(list, { header = group, level = 1 })
						Rows(inside, 1, key)
					end
				end
			else
				Rows(tab.entries, 1, key)
			end
		end
	end
	self.list = list
end

local function Builtin(entry)
	return entry.builtin and entry.builtin() or nil
end
local function Keys(self, entry)
	return UI.PlaceKeys(ns.Places(entry.action, self.map), entry.game, Builtin(entry))
end

-- The prompt line for the row with focus: only what works on it (promise 7), in the fixed order.
local function Hints(self, entry)
	local list = { { "view", "Search" }, { "lbrb", "Section" }, { "ltrt", "Tab" }, { "dpad", "Move" } }
	if entry and not entry.fold and not entry.quick and ns.Places(entry.action, self.map) then
		table.insert(list, { "left", UI.UNBIND })
	end
	-- (Triangle opens Quick Bind from any row: the author's pick, 10 Dec, over the review's call to
	-- take it away. The Quick Bind row stays, Cross on it.)
	table.insert(list, { "top", "Quick Bind" })
	if entry then
		table.insert(list, { "bottom", entry.quick and "Open" or entry.fold and (entry.open and "Hide" or "Show") or "Bind" })
	end
	table.insert(list, { "right", "Back" })
	return list
end
page.HintsFor = Hints

local function Draw(self)
	UI.PickDraw(self, function(entry)
		if entry.quick then
			return "{bottom} Start from a button \226\128\186"
		elseif entry.fold then
			return MUTED:format(entry.count)
		end
		return Keys(self, entry) or MUTED:format("Not Bound")
	end)
	local entry = self.list[self.at]
	local plain = entry and (entry.fold or entry.quick)
	local shown = entry and not plain and UI.ShowIcon(self.icon, entry.action) ~= false
	self.icon:SetShown(shown and true or false)
	-- (In the spellbook's frame, the words keep clear of it: UI.ICON_FRAME.)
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
	if not entry then
		self.title:SetText("")
		self.name:SetText("")
		self.kind:SetText("")
		self.about:SetText("")
	elseif entry.quick then
		self.title:SetText("About Quick Bind")
		self.name:SetText(entry.text)
		self.kind:SetText("On your real bar")
		self.about:SetText(entry.about)
	elseif entry.fold then
		self.title:SetText("About this section")
		self.name:SetText(entry.text)
		self.kind:SetText(entry.count == 1 and "1 action" or (entry.count .. " actions"))
		self.about:SetText(entry.about or "")
	else
		self.title:SetText("About this action")
		self.name:SetText(entry.text or "?")
		self.kind:SetText(entry.sub or "")
		self.about:SetText(UI.ActionAbout(entry))
		self.where:SetText("On: " .. ns.WhereBound(entry.action, entry.game, self.map, Builtin(entry)))
	end
	-- (A long name, cut short in its column, is whole here: it may take two lines.)
	local below = self.name:GetStringHeight() + 4 + self.kind:GetStringHeight() + 2
	local under = shown and framed and FRAMED.bottom or 0
	self.about:SetPoint("TOPLEFT", self.icon, "BOTTOMLEFT", -(self.iconX or 0), -14 - math.max(under, below - 44))
	-- What the last press did, in words (promise 8): shown once, until the next press.
	UI.ShowResult(self, self.message)
	self.message = nil
	UI.SetHints(Hints(self, entry))
end

function page:Refresh()
	self.tabs, self.map = UI.ActionTabs(), ns.BoundMap()
	Lay(self)
	Draw(self)
end
function page:Show()
	self:Refresh()
end

-- Opens or closes the section picked (to: true, false or nil for the other way).
local function Toggle(self, entry, to)
	if to == nil then
		to = not entry.open
	end
	if entry.open == to then
		return
	end
	self.open[entry.fold] = to or nil
	Lay(self)
end

local function Bind(self, entry)
	if InCombatLockdown() then
		self.message = "Binding waits for the fight to end."
		return
	end
	-- (Its own table, not the row: the list is made again when the window comes back.)
	UI.QuickBind.Enter({ carry = { action = entry.action, text = entry.text, which = entry.which } })
end

local function Unbind(self, entry)
	if InCombatLockdown() then
		self.message = "Binding waits for the fight to end."
		return
	end
	local count = ns.UnbindAction(entry.action, nil, entry.game)
	if count > 0 then
		self.message = ("%s is off %s."):format(entry.text, count == 1 and "its button" or (count .. " buttons"))
	elseif Keys(self, entry) then
		self.message = "That button is the game's own: it changes when something else is put on it."
	else
		self.message = ("%s is on no button."):format(entry.text)
	end
	ns.Log("ui", "binds: unbind %s (%d)", tostring(entry.text), count)
	self.tabs, self.map = UI.ActionTabs(), ns.BoundMap()
	Lay(self)
end

function page:OnPad(spot)
	local entry = self.list and self.list[self.at]
	if UI.PickMove(self, spot) then
		-- (moved)
	elseif spot == "top" then
		UI.QuickBind.Enter()
		return UI.QuickBind.IsOpen() or (Draw(self) or true)
	elseif not entry then
		return false
	elseif spot == "bottom" and entry.quick then
		UI.QuickBind.Enter()
		return UI.QuickBind.IsOpen() or (Draw(self) or true)
	elseif spot == "bottom" then
		if entry.fold then
			Toggle(self, entry)
		else
			Bind(self, entry)
			if UI.QuickBind.IsOpen() then
				return true
			end
		end
	elseif spot == "left" and not entry.fold and not entry.quick then
		Unbind(self, entry)
	elseif UI.PickHop(self, spot) then
		-- (hopped a column)
	else
		return false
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

	-- (The column labels stand on the game's divider, as its Settings lists: the look pass.)
	local labels = CreateFrame("Frame", nil, frame)
	labels:SetPoint("TOPLEFT", S.pad + 8, -UI.PAGE_TOP + 4)
	labels:SetSize(2 * LIST_W + COLUMN_GAP, 22)
	UI.Divider(labels, "BOTTOM")
	local label = UI.Text(frame, "GameFontNormalSmall", C.muted)
	label:SetPoint("TOPLEFT", S.pad + 8, -UI.PAGE_TOP + 4)
	label:SetText("Everything you can bind")
	for side = 0, 1 do
		local column = UI.Text(frame, "GameFontNormalSmall", C.muted)
		column:SetPoint("TOPLEFT", S.pad + 8 + side * (LIST_W + COLUMN_GAP) + LIST_W - 12 - 60, -UI.PAGE_TOP + 4)
		column:SetWidth(60)
		column:SetJustifyH("RIGHT")
		column:SetText("Button")
	end

	UI.PickLines(self, frame, { visible = VISIBLE, perColumn = PER_COLUMN, height = S.row, name = "binds.row",
		width = LIST_W, noteWidth = 130, keySize = 20,
		place = function(line, index)
			local side, row = math.floor((index - 1) / PER_COLUMN), (index - 1) % PER_COLUMN
			line:SetPoint("TOPLEFT", S.pad + 8 + side * (LIST_W + COLUMN_GAP), -UI.PAGE_TOP - 24 - row * S.row)
			line:SetWidth(LIST_W)
		end,
		choose = function() self:OnPad("bottom") end })

	-- About the row with focus: no gold (gold is focus and the current tab only).
	local width = ASIDE_W - 2 * S.pad
	self.title = UI.Text(aside, "GameFontNormalSmall", C.muted)
	self.title:SetPoint("TOPLEFT", S.pad, -18)
	local rule = UI.Divider(aside)
	rule:SetPoint("TOPLEFT", self.title, "BOTTOMLEFT", 0, -6)
	rule:SetWidth(width)
	self.icon = aside:CreateTexture(nil, "ARTWORK")
	self.icon:SetSize(44, 44)
	-- (The spellbook's gold frame round the picture, the look pass: the picture moves in and down
	-- by what the frame takes, inside the panel and under the divider.)
	self.iconX = 0
	if UI.IconFrame(self.icon) then
		self.iconX = FRAMED.left - 16
	end
	self.icon:SetPoint("TOPLEFT", self.title, "BOTTOMLEFT", self.iconX, self.iconX > 0 and -(12 + FRAMED.top - 4) or -12)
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
	-- (THE result line, UI.ResultLine: it glows once as it shows.)
	local result = UI.ResultLine(aside, width)
	UI.Name(result, "binds.result")
	result:SetPoint("TOPLEFT", self.where, "BOTTOMLEFT", 0, -14)
	self.result = result
end

UI.AddPage(page)
