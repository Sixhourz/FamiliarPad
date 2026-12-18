-- Keybindings › Your Buttons (spec "Home, Your Buttons, All Actions, Reset", part C; the author OK'd the
-- mockup 11 Dec 4:51 PM, its flow 4:55 PM, the back buttons 5:11 PM). A controller player thinks in
-- buttons, so the first tab is the controller.
--   The controller's picture, a callout for every button with a line to it: down the left the left
--   hand's (lt, lb, view, up, dleft, dright, down, l3), down the right the right hand's (rt, rb,
--   menu, top, left, right, bottom, r3). Each: the button's picture, the action's picture and name;
--   the game's own say so; an empty one says Not Bound. An Out of Combat action shows small in the
--   corner of the action's picture.
--   A row of sets along the top, only those in use. Up from the top callouts reaches it; Left /
--   Right change the set and the callouts follow.
--   {bottom}: the same Choose Action as Quick Bind's (UI/Flyout.lua) opens beside the callout, its
--   pointer to it, on In Combat; its {lb} / {rb} tabs pick which of the button's three it fills. A
--   pick goes straight on, it closes, and a notice line says what changed. {left} Unbind (as Quick
--   Bind's). {top} Quick Bind on the real bar with that button picked.
--   About: the picked button's In Combat, Out of Combat and Hold, then the same button in every
--   other set.
--   Back buttons: at the foot of their hand's column (p1 and p3 left, p2 and p4 right), upper first,
--   their callout and line dashed. A button's place depends only on which it is. Shown on a Deck or
--   Steam Controller, and on any controller once the game has seen one pressed (ns.HasSpot).

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local ASIDE_W = 280
local CALLOUT_W, CALLOUT_H, ICON, CORNER = 228, 52, 32, 16
local ICON_X = 50 -- (the button's picture first, then the action's in the spellbook's frame: board ActionNames)
local SET_H, SET_GAP = 34, 14
local SET_PAD, SET_TAB_GAP, SET_MORE_W = 24, 6, 26 -- (a set tab's room round its name, between tabs, a "..." and its gap)
local ROW_STEP = 72 -- (8 a side; closer when back buttons add rows: the most is 10 a side)
local OTHER_H, OTHER_ICON, OTHER_KEYS_W, OTHER_MAX = 26, 20, 124, 10 -- (About's "in the other sets" rows)
local LINE_OUT = 14 -- (the line leaves a callout level, then goes to its button)
UI.YOUR_BUTTONS = { callout = CALLOUT_W, height = CALLOUT_H }

-- Each hand's column, in order: the front buttons always 8 + 8, then its back buttons.
local COLUMNS = {
	{ "lt", "lb", "view", "up", "dleft", "dright", "down", "l3", "p1", "p3" },
	{ "rt", "rb", "menu", "top", "left", "right", "bottom", "r3", "p2", "p4" },
}
local PADDLE = { p1 = true, p2 = true, p3 = true, p4 = true }
UI.YOUR_BUTTON_COLUMNS = COLUMNS

-- The sets shown: the game's four bars always, the shoulders' while something is on them (FamiliarPad's
-- targeting or the game's own bars), and Double Tap's while it is on.
function UI.SetsInUse()
	local list = {}
	for _, layer in ipairs(ns.BIND_LAYERS) do
		local use = layer == "" or layer == "LT" or layer == "RT" or layer == "LTRT"
		if layer == "LTLT" or layer == "RTRT" then
			use = ns.DoubleTapOn and ns.DoubleTapOn(layer:sub(1, 2)) or false
		elseif not use then
			for _, entry in ipairs(ns.SPOTS) do
				if not use and ns.CanBind(layer, entry.spot) and (ns.CombatAction(layer, entry.spot)
					or ns.GameLayerAction(layer, entry.spot)) then
					use = true
				end
			end
		end
		if use then
			table.insert(list, layer)
		end
	end
	return list
end

-- What a callout says: { text, action (for its picture) or game (the game's own bar's), idle,
-- dim (nothing to choose), held (held for this set), gameOwn }.
function UI.ButtonCallout(layer, spot)
	for _, modifier in ipairs(ns.LAYER_SPOTS[layer] or {}) do
		if modifier == spot then
			return { text = "Held for this set", dim = true, held = true }
		end
	end
	if spot == "lt" or spot == "rt" then
		return { text = ("Holds the {%s} set"):format(spot), dim = true, held = true }
	end
	if not ns.CanBind(layer, spot) then
		return { text = "Held for this set", dim = true, held = true }
	end
	-- (In a form whose bar covers this set, the form's own slot: spec "Forms and stances in v1".)
	local form = ns.FormAction and ns.FormAction(layer, spot)
	if form ~= nil then
		local _, name = ns.FormCover()
		return form and { text = ns.ActionText(form) .. " (" .. name .. ")", action = form, form = true }
			or { text = "Not Bound (" .. name .. ")", dim = true, form = true }
	end
	local action = ns.ButtonAction(layer, spot)
	local bind = ns.GetBind(layer, spot)
	local idle = bind and bind.idle and ns.db.idleButtons and bind.idle or nil
	if action then
		local game = action.kind == "game"
		return { text = ns.ActionText(action), action = action, idle = idle, gameOwn = game }
	end
	local game = ns.GameLayerAction(layer, spot)
	if game then
		return { text = game.text, game = game, idle = idle, gameOwn = true }
	end
	if idle then
		return { text = ns.ActionText(idle), action = idle, idle = idle }
	end
	return { text = "Not Bound", dim = true }
end

-- The game's own bar's picture: a unit's face, an atlas or a file.
local function ShowGame(texture, game)
	texture:SetTexCoord(0, 1, 0, 1)
	if game.unit and SetPortraitTexture then
		SetPortraitTexture(texture, game.unit)
	elseif game.atlas then
		texture:SetAtlas(game.atlas)
	elseif game.texture then
		texture:SetTexture(game.texture)
		if game.coords then
			texture:SetTexCoord(unpack(game.coords))
		end
	end
end

local page = { section = "Keybindings", tab = "Your Buttons", title = "Your Buttons",
	sub = "Every button and what it does. {bottom} chooses what a button does.", layer = "", spot = "bottom" }

local function Dashes(parent, count)
	local list = {}
	for index = 1, count do
		local dash = parent:CreateLine(nil, "ARTWORK")
		dash:SetThickness(1)
		list[index] = dash
	end
	return list
end

local function MakeCallout(self, area, spot)
	local callout = UI.ListRow(area, "yourbuttons.callout", CALLOUT_H)
	callout:SetWidth(CALLOUT_W)
	callout.spot = spot
	-- (The same dress as every action item, the author 12 Dec 12:21 PM: the spellbook's torn-paper
	-- backplate behind, the picture in its gold frame; the flat box and its outline went. UI.ActionItemDress.)
	if PADDLE[spot] then
		-- (a dashed edge: a back button, under the controller)
		callout.dashes = {}
		local step, dash = 10, 5
		for x = 0, CALLOUT_W - dash, step do
			for _, edge in ipairs({ "TOPLEFT", "BOTTOMLEFT" }) do
				local line = callout:CreateTexture(nil, "BORDER")
				UI.Fill(line, C.edge)
				line:SetSize(dash, 1)
				line:SetPoint(edge, x, 0)
				table.insert(callout.dashes, line)
			end
		end
		for y = 0, CALLOUT_H - dash, step do
			for _, edge in ipairs({ "TOPLEFT", "TOPRIGHT" }) do
				local line = callout:CreateTexture(nil, "BORDER")
				UI.Fill(line, C.edge)
				line:SetSize(1, dash)
				line:SetPoint(edge, 0, -y)
				table.insert(callout.dashes, line)
			end
		end
	end
	callout.key = UI.Text(callout, "GameFontHighlight", C.text)
	callout.key.keySize = 24
	callout.key:SetPoint("LEFT", 10, 0)
	callout.key:SetText("{" .. spot .. "}")
	callout.icon = callout:CreateTexture(nil, "ARTWORK")
	callout.icon:SetSize(ICON, ICON)
	callout.icon:SetPoint("LEFT", ICON_X, 0)
	-- (an empty socket where the action's picture goes: the bar's own empty slot)
	local socket = CreateFrame("Frame", nil, callout)
	UI.Name(socket, "yourbuttons.socket")
	socket:SetAllPoints(callout.icon)
	if UI.HasArt("gamepad-actionbar-slot-bg-empty") then
		socket.slot = socket:CreateTexture(nil, "ARTWORK")
		socket.slot:SetAtlas("gamepad-actionbar-slot-bg-empty")
		socket.slot:SetAllPoints()
	else
		UI.Outline(socket, 1, C.edge)
	end
	callout.empty = socket
	callout.frameArt, callout.plate = UI.ActionItemDress(callout, callout.icon, 34, 14, 4, -8)
	callout.corner = callout:CreateTexture(nil, "OVERLAY")
	callout.corner:SetSize(CORNER, CORNER)
	callout.corner:SetPoint("BOTTOMRIGHT", callout.icon, "BOTTOMRIGHT", 4, -4)
	callout.corner.padlineOverhang = true -- (it sits over the picture's corner on purpose)
	callout.name = UI.Text(callout, "GameFontHighlight", C.text)
	callout.name:SetPoint("LEFT", callout.icon, "RIGHT", 10, 0)
	callout.name:SetWidth(CALLOUT_W - ICON_X - ICON - 10 - 8)
	callout.name:SetJustifyH("LEFT")
	callout.name:SetWordWrap(false)
	callout.name.padlineMayCut = true -- (About has it whole)
	-- (The game's own action: the window's one Game tag after the name, as on a group of the game's
	-- settings; the review of 15 Dec, one mark for the game's everywhere.)
	UI.GameTag(callout, callout.name)
	callout.gameTag:Hide()
	-- (A spell's rank under its name, gold when a newer one is known: UI.RankOf, board RankSwapPrompt.)
	callout.rank = UI.Text(callout, "GameFontHighlightSmall", C.text)
	callout.rank:SetPoint("TOPLEFT", callout.name, "BOTTOMLEFT", 0, -2)
	callout.rank:SetWidth(CALLOUT_W - ICON_X - ICON - 10 - 8)
	callout.rank:SetJustifyH("LEFT")
	callout.rank:SetWordWrap(false)
	callout.rank.padlineMayCut = true
	callout.rank:Hide()
	-- The line to its button, and a dot on the button.
	callout.links = PADDLE[spot] and Dashes(area, 24) or { area:CreateLine(nil, "ARTWORK"), area:CreateLine(nil, "ARTWORK") }
	callout.dot = area:CreateTexture(nil, "OVERLAY")
	callout.dot:SetSize(7, 7)
	UI.Fill(callout.dot, C.edge)
	UI.Round(area, callout.dot)
	UI.Mouse.Click(callout, function()
		self.focus, self.spot = "button", spot
		self:OnPad("bottom")
	end)
	UI.Mouse.Hover(callout, function()
		if self.focus ~= "button" or self.spot ~= spot then
			self.focus, self.spot = "button", spot
			self:Show()
		end
	end)
	return callout
end

function page:Build(frame)
	self.frame = frame
	-- About: the button picked.
	local aside = CreateFrame("Frame", nil, frame)
	UI.Name(aside, "aside")
	aside:SetPoint("TOPRIGHT")
	aside:SetPoint("BOTTOMRIGHT")
	aside:SetWidth(ASIDE_W)
	UI.Background(aside, C.panel)
	UI.Line(aside, "LEFT")
	self.aside = aside
	local inner = ASIDE_W - 2 * S.pad
	self.aboutHead = UI.Text(aside, "GameFontNormal", C.text)
	self.aboutHead.keySize = 20
	self.aboutHead:SetPoint("TOPLEFT", S.pad, -18)
	self.aboutHead:SetWidth(inner)
	self.aboutHead:SetJustifyH("LEFT")
	self.whichRows = {}
	local previous = self.aboutHead
	for index, which in ipairs(ns.WHICH) do
		local row = CreateFrame("Frame", nil, aside)
		UI.Name(row, "yourbuttons.which")
		row:SetSize(inner, 36)
		row:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, index == 1 and -12 or -4)
		row.label = UI.Text(row, "GameFontHighlightSmall", C.muted)
		row.label:SetPoint("LEFT")
		row.label:SetWidth(96)
		row.label:SetJustifyH("LEFT")
		row.label:SetText(ns.WHICH_SAID[which])
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(28, 28)
		row.icon:SetPoint("LEFT", 100, 0)
		row.text = UI.Text(row, "GameFontHighlightSmall", C.text)
		row.text:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
		row.text:SetWidth(inner - 100 - 28 - 8)
		row.text:SetJustifyH("LEFT")
		row.text:SetWordWrap(false)
		row.text.padlineMayCut = true
		self.whichRows[which] = row
		previous = row
	end
	self.otherHead = UI.Text(aside, "GameFontNormalSmall", C.muted)
	self.otherHead:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -18)
	self.otherHead.keySize = 16
	self.otherHead:SetWidth(inner)
	self.otherHead:SetJustifyH("LEFT")
	self.others = UI.Text(aside, "GameFontHighlightSmall", C.text)
	self.others.keySize = 16
	self.others:SetPoint("TOPLEFT", self.otherHead, "BOTTOMLEFT", 0, -8)
	self.others:SetWidth(inner)
	self.others:SetJustifyH("LEFT")
	self.others:SetSpacing(6)
	-- (The same button in the other sets, one row each: its buttons, the action's picture and its
	-- name on one line, cut with "..." when long. Held list item 20, the author 11 Dec: names without
	-- pictures, and a long one wrapped onto a second line.)
	self.otherRows = {}
	self.OtherRow = function(index)
		local row = self.otherRows[index]
		if row then
			return row
		end
		row = CreateFrame("Frame", nil, aside)
		UI.Name(row, "yourbuttons.other")
		row:SetSize(inner, OTHER_H)
		row:SetPoint("TOPLEFT", self.otherHead, "BOTTOMLEFT", 0, -8 - (index - 1) * OTHER_H)
		row.keys = UI.Text(row, "GameFontHighlightSmall", C.text)
		row.keys.keySize = 16
		row.keys:SetPoint("LEFT")
		row.keys:SetJustifyH("LEFT")
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(OTHER_ICON, OTHER_ICON)
		row.icon:SetPoint("LEFT", OTHER_KEYS_W, 0)
		row.text = UI.Text(row, "GameFontHighlightSmall", C.text)
		row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
		row.text:SetWidth(inner - OTHER_KEYS_W - OTHER_ICON - 6)
		row.text:SetJustifyH("LEFT")
		row.text:SetWordWrap(false)
		row.text.padlineMayCut = true
		self.otherRows[index] = row
		return row
	end
	self.result = UI.ResultLine(aside, inner)
	self.result:SetPoint("BOTTOMLEFT", S.pad, S.pad)

	-- The sets.
	self.setLabel = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	self.setLabel:SetPoint("TOPLEFT", S.pad, -S.pad - 9)
	self.setLabel:SetText("Set")
	self.sets = {}

	-- The controller and its callouts.
	local area = CreateFrame("Frame", nil, frame)
	UI.Name(area, "yourbuttons.map")
	area:SetPoint("TOPLEFT", S.pad, -(S.pad + SET_H + SET_GAP))
	area:SetPoint("BOTTOMRIGHT", aside, "BOTTOMLEFT", -S.pad, S.pad)
	self.area = area
	self.picture = area:CreateTexture(nil, "ARTWORK")
	self.picture:SetTexCoord(32 / 1024, 992 / 1024, 224 / 1024, 896 / 1024)
	self.callouts = {}
	for _, column in ipairs(COLUMNS) do
		for _, spot in ipairs(column) do
			self.callouts[spot] = MakeCallout(self, area, spot)
		end
	end
	self.noPaddles = UI.Text(area, "GameFontHighlightSmall", C.muted)
	self.noPaddles:SetText("Back buttons show here once you press one.")

	-- Choose Action: the same flyout as Quick Bind's, in the window.
	local holder = CreateFrame("Frame", nil, UI.window)
	UI.Name(holder, "yourbuttons.flyout")
	holder:SetSize(UI.FlyoutSize())
	-- (Over the page in a stratum of its own: the page's callouts showed through it, the author's run
	-- 11 Dec 9:30 PM.)
	holder:SetFrameStrata("FULLSCREEN")
	holder:SetFrameLevel((UI.window:GetFrameLevel() or 1) + 60)
	holder:Hide()
	self.holder = holder
	local host = {}
	function host.CloseChoose()
		self:CloseChoose()
		return true
	end
	function host.Chosen(_, which, action, text, from)
		self:CloseChoose()
		self.message = ("%s %s: %s.%s"):format(ns.BindKeys(self.layer, self.spot), ns.WHICH_SAID[which]:lower(),
			text or ns.ActionText(action), from and (" Moved from %s."):format(ns.BindKeys(from.layer, from.spot)) or "")
		ns.Log("ui", "your buttons: %s %s = %s", ns.BindName(self.layer, self.spot), which, ns.ActionText(action))
		self:Show()
	end
	self.fly = UI.Flyout(host, holder)
end

-- Which spots show: the front 16 always, a back button once the controller has it.
local function Shown(spot)
	return not PADDLE[spot] or ns.HasSpot(spot)
end

-- The picture's size: the room between the two columns of callouts, kept to its shape.
local function PictureBox(self)
	-- (From the window, not the area: the area takes its size only when the frame is next drawn,
	-- and the prompt line can take two rows on a small screen.)
	local window = UI.window
	local width = (window:GetWidth() or UI.WINDOW.width) - 2 * UI.FRAME.side - ASIDE_W - 2 * S.pad
	local height = (window:GetHeight() or UI.WINDOW.height) - UI.FRAME.top - UI.FRAME.bottom - S.rail - S.tabs
		- S.prompt * (window.hintRows or 1) - (S.pad + SET_H + SET_GAP) - S.pad
	local roomW = width - 2 * (CALLOUT_W + 2 * LINE_OUT + 8)
	local pw = math.min(roomW, math.floor(height * 0.62 * 960 / 672))
	return pw, math.floor(pw * 672 / 960 + 0.5), width, height
end

-- Where a button is on the picture, from its top left; a back button with no place drawn goes to
-- its hand's grip.
local function SpotPoint(picture, spot, pw, ph, column)
	local at = picture and picture.spots[spot]
	if at then
		return (at[1] - 32) / 960 * pw, (at[2] - 224) / 672 * ph
	end
	return (column == 1 and 0.2 or 0.8) * pw, 0.86 * ph
end

local function Link(callout, area, picture, pw, ph, column, from, to, on)
	local color = on and C.gold or C.edge
	callout.dot:ClearAllPoints()
	callout.dot:SetPoint("CENTER", picture, "TOPLEFT", to[1], -to[2])
	UI.Fill(callout.dot, color)
	callout.dot:Show()
	local fx, fy = from[1], from[2]
	local mx = fx + (column == 1 and LINE_OUT or -LINE_OUT)
	if callout.dashes and #callout.links > 2 then
		-- (dashed: the path cut in pieces, every other one drawn)
		local px, py = to[1] + picture.left, -to[2] + picture.top
		local points = { { fx, fy }, { mx, fy }, { px, py } }
		local length = math.abs(mx - fx) + math.sqrt((px - mx) ^ 2 + (py - fy) ^ 2)
		local pieces = #callout.links
		local function At(d)
			local first = math.abs(mx - fx)
			if d <= first then
				return fx + (mx - fx) * d / math.max(first, 1), fy
			end
			local rest = math.max(length - first, 1)
			local t = (d - first) / rest
			return mx + (px - mx) * t, fy + (py - fy) * t
		end
		for index, dash in ipairs(callout.links) do
			local a, b = (index - 1) / pieces * length, (index - 0.5) / pieces * length
			local ax, ay = At(a)
			local bx, by = At(b)
			dash:SetColorTexture(color[1], color[2], color[3], 1)
			dash:SetThickness(on and 2 or 1)
			dash:SetStartPoint("TOPLEFT", area, ax, ay)
			dash:SetEndPoint("TOPLEFT", area, bx, by)
			dash:Show()
		end
		return points
	end
	local first, second = callout.links[1], callout.links[2]
	for _, line in ipairs({ first, second }) do
		line:SetColorTexture(color[1], color[2], color[3], 1)
		line:SetThickness(on and 2 or 1)
		line:Show()
	end
	first:SetStartPoint("TOPLEFT", area, fx, fy)
	first:SetEndPoint("TOPLEFT", area, mx, fy)
	second:SetStartPoint("TOPLEFT", area, mx, fy)
	second:SetEndPoint("TOPLEFT", picture, to[1], -to[2])
end

local function HideCallout(callout)
	callout:Hide()
	callout.dot:Hide()
	for _, line in ipairs(callout.links) do
		line:Hide()
	end
end

-- The column a spot is in, and its place there among the shown.
local function Where(spot)
	for column, list in ipairs(COLUMNS) do
		local at = 0
		for _, each in ipairs(list) do
			if Shown(each) then
				at = at + 1
				if each == spot then
					return column, at
				end
			end
		end
	end
end
local function ShownList(column)
	local list = {}
	for _, spot in ipairs(COLUMNS[column]) do
		if Shown(spot) then
			table.insert(list, spot)
		end
	end
	return list
end

-- The prompt line, first: how many rows it takes sets the room for the callouts.
local function Hints(self)
	if self.fly.open then
		self.fly:Show()
		UI.SetHints(self.fly.hints)
		return
	end
	local hints = { { "view", "Search" }, { "lbrb", "Section" }, { "ltrt", "Tab" }, { "dpad", "Move" }, { "right", "Back" } }
	if self.focus == "sets" then
		table.insert(hints, 1, { "dpadlr", "Set" })
	else
		local says = UI.ButtonCallout(self.layer, self.spot)
		table.insert(hints, 1, { "top", "Quick Bind" })
		if not says.held then
			if says.action or (says.game and not says.dim) then
				table.insert(hints, 1, { "left", UI.UNBIND })
			end
			table.insert(hints, 1, { "bottom", "Choose Action" })
		end
	end
	self.hints = hints
	UI.SetHints(hints)
end

function page:Show()
	local sets = UI.SetsInUse()
	self.setList = sets
	local known = false
	for _, layer in ipairs(sets) do
		known = known or layer == self.layer
	end
	if not known then
		self.layer = ""
	end
	if not Shown(self.spot) then
		self.spot = "bottom"
	end
	Hints(self)
	-- The sets row. It stays left of About (held list item 19, the author 11 Dec: "L1 + R1 + Button" ran
	-- off the row's end, under About's button picture): first the room in each tab halves (the gap
	-- between them stays, the layout check's least); if that's not enough, the tabs round the set shown are kept and a "..." each end says
	-- there are more ({dleft} {dright} still go through them all).
	local current = 1
	for index, layer in ipairs(sets) do
		local tab = self.sets[index]
		if not tab then
			tab = UI.Tab(self.frame, function(me)
				self.layer, self.focus = me.layer, "sets"
				self:Show()
			end, "yourbuttons.set")
			tab:SetHeight(SET_H)
			tab.edge = UI.Outline(tab, 2)
			self.sets[index] = tab
		end
		tab.layer = layer
		tab.label.keySize = 18
		UI.TabShow(tab, ns.LayerTitle(layer), layer == self.layer)
		tab.edge:SetShown(self.focus == "sets" and layer == self.layer)
		tab.textW = math.ceil(tab.label:GetStringWidth())
		if layer == self.layer then
			current = index
		end
	end
	for index = #sets + 1, #self.sets do
		self.sets[index]:Hide()
	end
	local frameW = self.frame:GetWidth() or 0
	local room = frameW - ASIDE_W - S.pad - (S.pad + math.ceil(self.setLabel:GetStringWidth() or 0) + 10)
	local function Width(from, to, pad, gap)
		local total = 0
		for index = from, to do
			total = total + self.sets[index].textW + pad + (index > from and gap or 0)
		end
		return total
	end
	local pad, gap = SET_PAD, SET_TAB_GAP
	if frameW > 0 and Width(1, #sets, pad, gap) > room then
		pad = math.floor(SET_PAD / 2)
	end
	local first, last = 1, #sets
	if frameW > 0 and #sets > 0 and Width(1, #sets, pad, gap) > room then
		-- (Round the set shown: one more each side in turn while they fit, with room for the "...".)
		local more = SET_MORE_W
		first, last = current, current
		local grew = true
		while grew do
			grew = false
			for _, step in ipairs({ 1, -1 }) do
				local a, b = first, last
				if step == 1 then b = b + 1 else a = a - 1 end
				if a >= 1 and b <= #sets and Width(a, b, pad, gap) + (a > 1 and more or 0) + (b < #sets and more or 0) <= room then
					first, last, grew = a, b, true
				end
			end
		end
	end
	self.setsBefore = self.setsBefore or UI.Text(self.frame, "GameFontHighlightSmall", C.muted)
	self.setsAfter = self.setsAfter or UI.Text(self.frame, "GameFontHighlightSmall", C.muted)
	self.setsBefore:SetText("...")
	self.setsAfter:SetText("...")
	self.setsBefore:ClearAllPoints()
	self.setsBefore:SetPoint("LEFT", self.setLabel, "RIGHT", 10, 0)
	self.setsBefore:SetShown(first > 1)
	local previous, after = first > 1 and self.setsBefore or self.setLabel, nil
	for index = 1, #sets do
		local tab = self.sets[index]
		if index < first or index > last then
			tab:Hide()
		else
			tab:SetWidth(tab.textW + pad)
			tab:ClearAllPoints()
			tab:SetPoint("LEFT", previous, "RIGHT", previous == self.setLabel and 10 or (previous == self.setsBefore and 6 or gap), 0)
			tab:Show()
			previous, after = tab, tab
		end
	end
	self.setsAfter:ClearAllPoints()
	if after then
		self.setsAfter:SetPoint("LEFT", after, "RIGHT", 6, 0)
	end
	self.setsAfter:SetShown(last < #sets and after ~= nil)

	-- The picture and the callouts.
	local device = ns.DevicePicture()
	local pw, ph, width, height = PictureBox(self)
	self.picture:SetSize(pw, ph)
	self.picture:ClearAllPoints()
	self.picture:SetPoint("TOP", self.area, "TOP", 0, -math.floor((height - ph) * 0.3))
	self.picture:SetTexture(device and device.file or nil)
	self.picture:SetShown(device ~= nil)
	self.picture.left = math.floor((width - pw) / 2)
	self.picture.top = -math.floor((height - ph) * 0.3)
	local rows = math.max(#ShownList(1), #ShownList(2))
	local step = math.min(ROW_STEP, math.floor((height - CALLOUT_H) / (rows - 1)))
	local top = math.max(0, math.floor((height - (CALLOUT_H + (rows - 1) * step)) / 2))
	self.rowStep = step
	local anyPaddle = false
	for column, list in ipairs(COLUMNS) do
		local at = 0
		for _, spot in ipairs(list) do
			local callout = self.callouts[spot]
			if Shown(spot) then
				anyPaddle = anyPaddle or PADDLE[spot] or false
				at = at + 1
				local y = top + (at - 1) * step
				callout:ClearAllPoints()
				if column == 1 then
					callout:SetPoint("TOPLEFT", self.area, "TOPLEFT", 0, -y)
				else
					callout:SetPoint("TOPRIGHT", self.area, "TOPRIGHT", 0, -y)
				end
				local says = UI.ButtonCallout(self.layer, spot)
				callout.says = says
				callout.icon:SetTexCoord(0, 1, 0, 1)
				local pictured = false
				if says.action then
					pictured = UI.ShowIcon(callout.icon, says.action)
				elseif says.game then
					ShowGame(callout.icon, says.game)
					pictured = true
				end
				callout.icon:SetShown(pictured)
				callout.empty:SetShown(not pictured)
				callout.corner:SetShown(says.idle ~= nil and says.action ~= says.idle)
				if says.idle and says.action ~= says.idle then
					UI.ShowIcon(callout.corner, says.idle)
				end
				callout.name:SetText(says.text)
				local full = CALLOUT_W - ICON_X - ICON - 10 - 8
				if says.gameOwn then
					local room = full - callout.gameTag:GetWidth() - 8
					callout.name:SetWidth(math.max(1, math.min(room, callout.name:GetStringWidth() + 1)))
				else
					callout.name:SetWidth(full)
				end
				callout.gameTag:SetShown(says.gameOwn == true)
				local on = self.focus ~= "sets" and spot == self.spot
				local tint = on and C.gold or says.dim and C.muted or C.text
				callout.name:SetTextColor(tint[1], tint[2], tint[3], 1)
				local rank, older = UI.RankOf(not says.form and says.action or nil)
				callout.rank:SetShown(rank ~= nil)
				callout.rank:SetText(rank or "")
				local rc = older and C.gold or C.text
				callout.rank:SetTextColor(rc[1], rc[2], rc[3], 1)
				callout.name:ClearAllPoints()
				callout.name:SetPoint("LEFT", callout.icon, "RIGHT", 10, rank and 8 or 0)
				UI.ListRowOn(callout, on)
				callout:Show()
				local fromX = column == 1 and CALLOUT_W or (width - CALLOUT_W)
				local to = { SpotPoint(device, spot, pw, ph, column) }
				if device then
					Link(callout, self.area, self.picture, pw, ph, column, { fromX, -(y + CALLOUT_H / 2) }, to, on)
				end
			else
				HideCallout(callout)
			end
		end
	end
	-- (No back button known: one dim line under the picture.)
	self.noPaddles:ClearAllPoints()
	self.noPaddles:SetPoint("TOP", self.picture, "BOTTOM", 0, -10)
	self.noPaddles:SetShown(not anyPaddle and device ~= nil)

	self:Describe()
	UI.ShowResult(self, self.message)
	self.message = nil
end

-- About: the button's three, then the same button in the other sets.
function page:Describe()
	local spot = self.spot
	local keys = ns.BindKeys(self.layer, spot)
	self.aboutHead:SetText(self.focus == "sets" and ns.LayerTitle(self.layer) or keys)
	local bind = ns.GetBind(self.layer, spot) or {}
	local says = UI.ButtonCallout(self.layer, spot)
	for _, which in ipairs(ns.WHICH) do
		local row = self.whichRows[which]
		local action = which == "combat" and (says.action or nil) or bind[which]
		local shown = which ~= "idle" or ns.db.idleButtons
		row:SetShown(shown and self.focus ~= "sets")
		local pictured = action and UI.ShowIcon(row.icon, action)
		if which == "combat" and says.game then
			ShowGame(row.icon, says.game)
			pictured = true
		end
		row.icon:SetShown(pictured and true or false)
		local text = which == "combat" and (says.gameOwn and says.text .. " (Game)" or says.text) or action and ns.ActionText(action)
			or (which == "idle" and "Same as In Combat" or "Not set")
		row.text:SetText(text)
		local tint = (which == "combat" and says.dim or not action and which ~= "combat") and C.muted or C.text
		row.text:SetTextColor(tint[1], tint[2], tint[3], 1)
	end
	for _, row in ipairs(self.otherRows) do
		row:Hide()
	end
	self.others:Show()
	if self.focus == "sets" then
		self.otherHead:SetText("")
		self.others:SetText("{dleft} {dright} change the set; the callouts follow.")
		return
	end
	self.otherHead:SetText(("{%s} in the other sets"):format(spot))
	local count = 0
	for _, layer in ipairs(self.setList or {}) do
		if layer ~= self.layer and count < OTHER_MAX then
			local other = UI.ButtonCallout(layer, spot)
			if not other.dim then
				count = count + 1
				local row = self.OtherRow(count)
				row.keys:SetText(ns.BindKeys(layer, spot))
				local pictured = other.action and UI.ShowIcon(row.icon, other.action)
				if other.game then
					ShowGame(row.icon, other.game)
					pictured = true
				end
				row.icon:SetShown(pictured and true or false)
				row.text:SetText(other.text)
				row:Show()
			end
		end
	end
	self.others:SetShown(count == 0)
	self.others:SetText(count == 0 and "Nothing." or "")
end

-- Choose Action beside the callout, its pointer to it: to the right of a left-hand callout, to the
-- left of a right-hand one, as high as the callout but always inside the window.
function page:OpenChoose()
	local callout = self.callouts[self.spot]
	local holder = self.holder
	local column = Where(self.spot) or 1
	local window = UI.window
	local top, bottom = window:GetTop(), window:GetBottom()
	local mid = callout:GetTop() and callout:GetBottom() and (callout:GetTop() + callout:GetBottom()) / 2
	local room = { top = (top or 0) - UI.FRAME.top - S.rail - S.tabs - 8, bottom = (bottom or 0) + UI.FRAME.bottom + S.prompt + 8 }
	-- (As many rows of actions as the window holds, from four up: UI.FlyoutRowsFor.)
	if top and bottom then
		self.fly:SetRows(UI.FlyoutRowsFor(room.top - room.bottom))
	end
	local _, height = UI.FlyoutSize(self.fly.items.rows)
	local flyTop = mid and math.max(room.bottom + height, math.min(room.top, mid + height / 2)) or nil
	holder:ClearAllPoints()
	if column == 1 then
		holder:SetPoint("LEFT", callout, "RIGHT", 14, 0)
	else
		holder:SetPoint("RIGHT", callout, "LEFT", -14, 0)
	end
	local y = height / 2
	if mid and flyTop then
		local shift = flyTop - (mid + height / 2)
		holder:ClearAllPoints()
		if column == 1 then
			holder:SetPoint("LEFT", callout, "RIGHT", 14, shift)
		else
			holder:SetPoint("RIGHT", callout, "LEFT", -14, shift)
		end
		y = flyTop - mid
	end
	self.fly:Aim(self.layer, self.spot)
	self.fly:PointSide(y, column ~= 1)
	self.fly.open = true
	holder:Show()
	ns.Log("ui", "your buttons: choose action for %s", ns.BindName(self.layer, self.spot))
	self:Show()
end

function page:CloseChoose()
	self.fly.open = nil
	self.fly:Hide()
	self.holder:Hide()
	self:Show()
end

function page:FocusKey()
	return (self.focus == "sets" and "sets:" or "") .. tostring(self.layer) .. ":" .. tostring(self.spot)
end

local function StepSet(self, delta)
	local list = self.setList or { "" }
	local at = 1
	for index, layer in ipairs(list) do
		if layer == self.layer then
			at = index
		end
	end
	self.layer = list[(at - 1 + delta) % #list + 1]
end

function page:OnPad(spot)
	if self.fly.open then
		if not self.fly:OnPad(spot) then
			return spot ~= "menu" and true or false
		end
		if self.fly.open then
			UI.SetHints(self.fly.hints)
		end
		return true
	end
	if self.focus == "sets" then
		if spot == "dleft" or spot == "dright" then
			StepSet(self, spot == "dleft" and -1 or 1)
			UI.Sound("tab")
		elseif spot == "down" or spot == "bottom" then
			self.focus = "button"
			local column = Where(self.spot) or 1
			self.spot = ShownList(column)[1]
		elseif spot == "up" then
			-- (the top already)
		else
			return false
		end
		self:Show()
		return true
	end
	local column, at = Where(self.spot)
	column, at = column or 1, at or 1
	local says = self.callouts[self.spot].says or UI.ButtonCallout(self.layer, self.spot)
	if spot == "up" then
		if at == 1 then
			self.focus = "sets"
		else
			self.spot = ShownList(column)[at - 1]
		end
	elseif spot == "down" then
		local list = ShownList(column)
		self.spot = list[math.min(#list, at + 1)]
	elseif spot == "dleft" or spot == "dright" then
		local other = spot == "dleft" and 1 or 2
		if other ~= column then
			local list = ShownList(other)
			self.spot = list[math.min(#list, at)]
		end
	elseif spot == "bottom" then
		if says.held then
			self.message = ("%s holds a set; it takes no action of its own."):format("{" .. self.spot .. "}")
		elseif self.spot == "menu" then
			self.message = "{menu} opens the Main Menu, set under Keybindings › Config."
		elseif InCombatLockdown() then
			self.message = "Binding waits for the fight to end."
		else
			self:OpenChoose()
			return true
		end
	elseif spot == "left" then
		if InCombatLockdown() then
			self.message = "Binding waits for the fight to end."
		elseif not says.held then
			local text = UI.QuickBind.UnbindButton(self.layer, self.spot)
			if text then
				UI.Sound("off")
				self.message = ("%s: %s. It is off the button."):format(text, UI.UNBIND)
			end
		end
	elseif spot == "top" then
		if UI.QuickBind.Enter({ select = { layer = self.layer, spot = self.spot }, back = self }) then
			return true
		end
	else
		return false
	end
	self:Show()
	return true
end

UI.YourButtonsPage = UI.AddPage(page)
