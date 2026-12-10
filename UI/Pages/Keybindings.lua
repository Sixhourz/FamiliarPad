-- Keybindings › Binds: everything you can bind, in one list, each with the button it is on
-- (the author, 9 Dec: "a full list of everything that can be bound ... similar to ConsolePort";
-- "they're 2 tabs. Config + Binds"; "condense Special Actions into one Group, and children
-- groups"). Boards D1 and D2. The controller picture, the List and the in-window editor it
-- replaces are gone: a button is changed on the real bar, in Quick Bind (UI/QuickBind.lua).
--
-- Scope. On top, Quick Bind: the way in that starts from a button. Under it the list, in
-- sections that open and close: Not on a button yet (the spells known that are on no button;
-- only while there are some), General and each spec of the spellbook, Items, Macros, Special
-- actions (one section, its groups inside as sections of their own) and Rings. They are the
-- lists Quick Bind's Choose Action shows as its tabs (UI.ActionTabs: one list, rule 9). Each
-- row: its picture, its name, and its button or Not Bound. The panel beside says what the row
-- picked does and every place it is.
--   A on a section opens or closes it (D-pad right and left too; left on a row goes to its
--   section). A on a row is Bind: the window closes, the bar lights up with the action in hand,
--   and the next button pressed takes it (the spellbook's own Bind step); then the list is
--   back. X is Unbind: the action comes off every button the player put it on. Y opens Quick Bind.
--
-- Promises.
--  1. Every action that can go on a button is in the list, once in its own section.
--  2. A row's button is where the action is now: what the bar shows first, "+1" for each more.
--  3. Unbind never touches the game's own buttons (Jump on A) or Padline's default targeting.
--  4. Nothing here changes a button without a press of A or X on its row.
--  5. The page passes the layout check at every size, with the longest names.
--
-- Done when seen in the game: Keybindings opens on Binds. Not on a button yet is open and
-- lists spells on no button. A on one: the window closes, the bar is lit, the banner names the
-- spell; hold LT, press B: the list is back, the spell has left Not on a button yet and its
-- row under its spec shows LT + B. X on that row: Not Bound again. Special actions opens to
-- four sections; Targeting opens to its actions, Target Nearest Enemy showing R1.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local ASIDE_W = 300
local LIST_W = UI.WINDOW.width - ASIDE_W - 2 * S.pad - S.gap
local VISIBLE = 13 -- (rows 36 tall since the redesign of 10 Dec)
local MUTED = "|cff9aa3ad%s|r"

local page = { section = "Keybindings", tab = "Binds", title = "Keybindings",
	sub = "Everything you can bind, and the button each is on. A button is changed on your real bar.",
	at = 1, top = 1, rows = {}, open = { unbound = true } }
UI.BindsPage = page
UI.KeybindingsPage = page -- (the page Button rules and the search go back to)

-- The list as it shows now: the sections, and the rows of those that are open.
local function Lay(self)
	local list = {}
	local function Fold(key, text, count, level, about)
		local open = self.open[key] and true or false
		table.insert(list, { fold = key, text = text, count = count, level = level, open = open, about = about })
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
			or tab.spells and "Spells from your spellbook." or nil) then
			if tab.special then
				for _, group in ipairs(ns.SPECIAL_GROUPS) do
					local inside = {}
					for _, entry in ipairs(tab.entries) do
						if entry.group == group then
							table.insert(inside, entry)
						end
					end
					local groupKey = "special:" .. group
					if Fold(groupKey, group, #inside, 1) then
						Rows(inside, 2, groupKey)
					end
				end
			else
				Rows(tab.entries, 1, key)
			end
		end
	end
	self.list = list
end

local function Keys(self, entry)
	return UI.PlaceKeys(ns.Places(entry.action, self.map), entry.game)
end

local function Draw(self)
	UI.PickDraw(self, function(entry)
		if entry.fold then
			return MUTED:format(entry.count)
		end
		return Keys(self, entry) or MUTED:format("Not Bound")
	end)
	local entry = self.list[self.at]
	local fold = entry and entry.fold
	local shown = entry and not fold and UI.ShowIcon(self.icon, entry.action) ~= false
	self.icon:SetShown(shown and true or false)
	self.name:SetPoint("TOPLEFT", self.icon, shown and "TOPRIGHT" or "TOPLEFT", shown and 12 or 0, -2)
	self.name:SetWidth(ASIDE_W - 2 * S.pad - (shown and 56 or 0))
	self.kind:SetWidth(ASIDE_W - 2 * S.pad - (shown and 56 or 0))
	if not entry then
		self.name:SetText("")
		self.kind:SetText("")
		self.about:SetText("")
		self.where:SetText("")
		self.how:SetText("")
	elseif fold then
		self.name:SetText(entry.text)
		self.kind:SetText(entry.count == 1 and "1 action" or (entry.count .. " actions"))
		self.about:SetText(entry.about or "")
		self.where:SetText("")
		self.how:SetText(entry.open and "{bottom} closes it." or "{bottom} opens it.")
	else
		self.name:SetText(entry.text or "?")
		self.kind:SetText(entry.sub or "")
		self.about:SetText(UI.ActionAbout(entry))
		self.where:SetText(ns.WhereBound(entry.action, entry.game, self.map))
		self.how:SetText(self.message or ("{bottom} Bind closes this window: your bar lights up with it in hand, and the button you press takes it.\n\n{left} "
			.. UI.UNBIND .. " takes it off its button."))
	end
	self.message = nil
	UI.SetHints({ { "bottom", fold and (entry.open and "Close" or "Open") or "Bind" }, { "left", UI.UNBIND },
		{ "top", "Quick Bind" }, { "right", "Back" }, { "ltrt", "Tab" }, { "lbrb", "Section" }, { "view", "Search" } })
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
	local count = ns.UnbindAction(entry.action)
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
		return true
	elseif not entry then
		return false
	elseif spot == "bottom" then
		if entry.fold then
			Toggle(self, entry)
		else
			Bind(self, entry)
			if UI.QuickBind.IsOpen() then
				return true
			end
		end
	elseif spot == "left" and not entry.fold then
		Unbind(self, entry)
	elseif spot == "dright" and entry.fold then
		Toggle(self, entry, true)
	elseif spot == "dleft" and entry.fold then
		Toggle(self, entry, false)
	elseif spot == "dleft" then
		for index, each in ipairs(self.list) do
			if each.fold == entry.parent then
				self.at = index
			end
		end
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

	-- Quick Bind, the way in that starts from a button.
	local quick = CreateFrame("Button", nil, frame)
	UI.Name(quick, "binds.quick")
	quick:SetPoint("TOPLEFT", S.pad, -76)
	quick:SetSize(LIST_W, S.tallRow)
	UI.Background(quick, C.box)
	UI.Outline(quick, 1)
	quick.title = UI.Text(quick, "GameFontNormal", C.gold)
	quick.title:SetPoint("LEFT", 16, 0)
	quick.title:SetText("Quick Bind")
	quick.note = UI.Text(quick, "GameFontHighlightSmall", C.text)
	quick.note:SetPoint("LEFT", quick.title, "RIGHT", 16, 0)
	quick.note:SetText("Start from a button instead, on your real bar")
	quick.open = UI.Text(quick, "GameFontHighlightSmall", C.text)
	quick.open.keySize = 18
	quick.open:SetPoint("RIGHT", -16, 0)
	quick.open:SetText("{top} Open")
	quick:SetScript("OnClick", function() UI.QuickBind.Enter() end)

	local label = UI.Text(frame, "GameFontNormalSmall", C.muted)
	label:SetPoint("TOPLEFT", quick, "BOTTOMLEFT", 0, -12)
	label:SetText("EVERYTHING YOU CAN BIND")
	local column = UI.Text(frame, "GameFontNormalSmall", C.muted)
	column:SetPoint("TOPRIGHT", quick, "BOTTOMRIGHT", -20, -12)
	column:SetText("BUTTON")

	UI.PickLines(self, frame, { visible = VISIBLE, height = S.row, name = "binds.row", width = LIST_W, noteWidth = 110,
		keySize = 18,
		place = function(line, index)
			line:SetPoint("TOPLEFT", quick, "BOTTOMLEFT", 0, -32 - (index - 1) * S.row)
			line:SetWidth(LIST_W)
		end,
		choose = function() self:OnPad("bottom") end })

	-- The row picked.
	local width = ASIDE_W - 2 * S.pad
	local title = UI.Text(aside, "GameFontNormalSmall", C.muted)
	title:SetPoint("TOPLEFT", S.pad, -18)
	title:SetText("THE ROW PICKED")
	self.icon = aside:CreateTexture(nil, "ARTWORK")
	self.icon:SetSize(44, 44)
	self.icon:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -12)
	self.name = UI.Text(aside, "GameFontNormalLarge", C.gold)
	self.name:SetJustifyH("LEFT")
	self.name:SetWordWrap(false)
	self.kind = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	self.kind:SetPoint("TOPLEFT", self.name, "BOTTOMLEFT", 0, -4)
	self.kind:SetJustifyH("LEFT")
	self.kind:SetWordWrap(false)
	self.about = UI.Text(aside, "GameFontHighlight", C.text)
	self.about:SetPoint("TOPLEFT", self.icon, "BOTTOMLEFT", 0, -14)
	self.about:SetWidth(width)
	self.about:SetJustifyH("LEFT")
	self.where = UI.Text(aside, "GameFontHighlight", C.gold)
	self.where.keySize = 18
	self.where:SetPoint("TOPLEFT", self.about, "BOTTOMLEFT", 0, -12)
	self.where:SetWidth(width)
	self.where:SetJustifyH("LEFT")
	self.how = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	self.how.keySize = 16
	self.how:SetPoint("TOPLEFT", self.where, "BOTTOMLEFT", 0, -14)
	self.how:SetWidth(width)
	self.how:SetJustifyH("LEFT")
	local foot = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	foot:SetPoint("BOTTOMLEFT", S.pad, 12)
	foot:SetWidth(width)
	foot:SetJustifyH("LEFT")
	foot:SetText("The sections are the same lists as the tabs of Quick Bind's Choose Action.")
end

UI.AddPage(page)
