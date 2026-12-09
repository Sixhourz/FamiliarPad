-- Keybindings: every button where it sits on the controller, laid out as ConsolePort's binding
-- overview is (the author, 8 Dec: "way too condensed"; ConsolePort_Config/View/Guide/OverviewSplash.lua):
-- a big picture in the middle, the buttons down each side spread over the whole page, each with
-- its picture, the shown layer's action by name, and a row of round icons, one for each layer,
-- the shown layer's ringed in gold (a blue dot: it has an Out of Combat action). LT and RT
-- change the layer shown; A opens that button's editor right here, as ConsolePort's
-- OverviewEditor does (the picture steps aside, the buttons shrink to their pictures down the
-- sides, the editor takes the middle; B puts the overview back); X unbinds; R3 swaps to the
-- List view (every layer in one table).

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

-- Callouts down each side, as the buttons sit on the pad.
local LEFT = { "lt", "lb", "view", "l3", "up", "dleft", "dright", "down", "p1", "p3" }
local RIGHT = { "rt", "rb", "menu", "top", "left", "right", "bottom", "r3", "p2", "p4" }
local PADDLES = { p1 = true, p2 = true, p3 = true, p4 = true }
local HAS_PADDLES = { deck = true, steam = true }
-- Where each button's dot sits on the drawn body (controllers without a picture), from its
-- top left (the body is 300 x 190).
local DOT = {
	lt = { 70, -6 }, rt = { 230, -6 }, lb = { 70, -22 }, rb = { 230, -22 }, view = { 120, -64 }, menu = { 180, -64 },
	l3 = { 80, -80 }, r3 = { 190, -122 }, up = { 110, -104 }, down = { 110, -136 }, dleft = { 94, -120 },
	dright = { 126, -120 }, top = { 222, -62 }, left = { 206, -78 }, right = { 238, -78 }, bottom = { 222, -94 },
	p1 = { 96, -176 }, p2 = { 204, -176 }, p3 = { 116, -176 }, p4 = { 184, -176 },
}

local PICTURE_SIZE = 400

-- Places the controller picture (or the drawn body) and every button's dot on it.
local function PlaceDots(pad, dots)
	local picture = ns.DevicePicture()
	pad.picture:SetShown(picture ~= nil)
	pad.drawn:SetShown(picture == nil)
	if picture then
		pad.picture:SetTexture(picture.file)
	end
	local scale = PICTURE_SIZE / 1024
	for spot, dot in pairs(dots) do
		dot:ClearAllPoints()
		local at = picture and picture.spots[spot]
		if at then
			dot:SetPoint("CENTER", pad, "TOPLEFT", at[1] * scale, -at[2] * scale)
		else
			-- The drawn body is 300 x 190 in the middle of the square.
			local place = DOT[spot]
			dot:SetPoint("CENTER", pad, "TOPLEFT", place[1] + (PICTURE_SIZE - 300) / 2, place[2] - (PICTURE_SIZE - 190) / 2)
		end
	end
end

local CALLOUT_W, CALLOUT_H = 380, 70
local CHORD, CHORD_ON, CHORD_STEP = 28, 34, 38
local BOARD_W, BOARD_H = 1240, 580
local EDITOR_W = 1020
local SIDE_W = (BOARD_W - EDITOR_W) / 2 - 8
local TAB_W = 132
local page = { section = "Keybindings", tab = "Controller", title = "Keybindings", layer = "",
	hints = { { "bottom", "Edit" }, { "right", "Back" }, { "left", "Unbind Key" }, { "ltrt", "Layer" },
		{ "lbrb", "Section" }, { "r3", "List" } } }

local function Spots()
	local deviceType = ns.DeviceType()
	local function Keep(list)
		local kept = {}
		for _, spot in ipairs(list) do
			if not PADDLES[spot] or HAS_PADDLES[deviceType] then
				table.insert(kept, spot)
			end
		end
		return kept
	end
	return Keep(LEFT), Keep(RIGHT)
end

-- A layer's action on a button, for its round icon: what it does In Combat, or the game's own
-- on the bare face buttons.
local function ChordAction(layer, spot)
	return ns.CombatAction(layer, spot) or (layer == "" and ns.GAME_FACE and ns.GAME_FACE[spot]) or nil
end

-- The round icons, one for each layer the button can hold, in the layers' order (the tabs'),
-- the shown layer's bigger and ringed in gold, as ConsolePort's chords are.
local function Chords(callout, layer, spot, only)
	local show = spot ~= "lt" and spot ~= "rt"
	local at = 0
	for index, each in ipairs(ns.BIND_LAYERS) do
		local chord = callout.chords[index]
		local here = show and ns.CanBind(each, spot) and spot ~= ns.SHOULDER_SPOT[each] and (not only or each == layer)
		chord:SetShown(here)
		if here then
			local on = each == layer
			local size = on and CHORD_ON or CHORD
			chord:SetSize(size, size)
			chord:ClearAllPoints()
			local x = 50 + at * CHORD_STEP + CHORD_ON / 2
			if callout.side == "left" then
				chord:SetPoint("CENTER", callout, "BOTTOMRIGHT", -x, CHORD_ON / 2 + 2)
			else
				chord:SetPoint("CENTER", callout, "BOTTOMLEFT", x, CHORD_ON / 2 + 2)
			end
			at = at + 1
			local action = ChordAction(each, spot)
			chord.icon:SetShown(UI.ShowIcon(chord.icon, action))
			chord.ring:SetAtlas(on and "gamepad-actionbar-circleslot-border-selected" or "gamepad-actionbar-circleslot-border-normal")
			local bind = ns.GetBind(each, spot)
			chord.idle:SetShown(bind and bind.idle and true or false)
		end
	end
end

local function Describe(callout, layer, spot, only)
	callout.glyph:SetText("{" .. spot .. "}")
	Chords(callout, layer, spot, only)
	local muted = C.muted
	if spot == "lt" or spot == "rt" or spot == ns.SHOULDER_SPOT[layer] then
		-- (The button's own picture is beside it: no need to name it again.)
		callout.name:SetText("Layer")
		callout.name:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
		callout.sub:SetText("Hold to see its buttons")
		callout.icon:Hide()
		callout.empty:Show()
		return
	end
	if not ns.CanBind(layer, spot) then -- (the other shoulder, on a shoulder layer)
		callout.name:SetText("Not on This Layer")
		callout.name:SetTextColor(muted[1], muted[2], muted[3], 1)
		callout.sub:SetText("")
		callout.icon:Hide()
		callout.empty:Show()
		return
	end
	-- Until changed, a shoulder is the game's own layer of targeting buttons, and so is each
	-- button of that layer.
	local shoulderLayer = ns.SHOULDER_SPOT[layer] ~= nil
	if (shoulderLayer or (layer == "" and (spot == "lb" or spot == "rb"))) and not ns.GetBind(layer, spot) then
		callout.name:SetText("Game's Targeting")
		callout.name:SetTextColor(muted[1], muted[2], muted[3], 1)
		callout.sub:SetText(shoulderLayer and "" or "Hold for its own layer")
		callout.icon:Hide()
		callout.empty:Show()
		return
	end
	-- Unchanged bare face buttons keep the game's own: Jump, Interact, Inspect, Back.
	local combat = ns.CombatAction(layer, spot) or (layer == "" and ns.GAME_FACE and ns.GAME_FACE[spot]) or nil
	local bind = ns.GetBind(layer, spot)
	local idle = bind and bind.idle
	local icon = UI.ShowIcon(callout.icon, combat)
	callout.icon:SetShown(icon)
	callout.empty:SetShown(not icon)
	local name = ns.ActionText(combat)
	callout.name:SetText(name)
	local nameColor = combat and C.text or C.muted
	callout.name:SetTextColor(nameColor[1], nameColor[2], nameColor[3], 1)
	if idle then
		callout.sub:SetText("|cff7fb6ffOut of Combat: " .. ns.ActionText(idle) .. "|r")
	elseif bind and bind.hold then
		callout.sub:SetText("Hold: " .. ns.ActionText(bind.hold))
	else
		callout.sub:SetText("")
	end
end

local function MakeCallout(parent, side)
	local callout = CreateFrame("Button", nil, parent)
	UI.Name(callout, "keybindings.callout")
	callout.side = side
	callout:SetSize(CALLOUT_W, CALLOUT_H)
	callout.highlight = UI.Fill(callout:CreateTexture(nil, "BACKGROUND"), C.selected)
	callout.highlight:SetAllPoints()
	callout.glyph = UI.Text(callout, "GameFontHighlightSmall", C.text)
	callout.glyph.keySize = 26
	-- (The shown layer's action: its icon stands with the round ones below; here its name.)
	callout.icon = callout:CreateTexture(nil, "ARTWORK")
	callout.icon:SetSize(1, 1)
	callout.icon:SetAlpha(0)
	callout.empty = callout:CreateTexture(nil, "ARTWORK")
	callout.empty:SetSize(1, 1)
	callout.empty:SetAlpha(0)
	callout.name = UI.Text(callout, "GameFontHighlight", C.text)
	callout.sub = UI.Text(callout, "GameFontHighlightSmall", C.muted)
	for _, piece in ipairs({ callout.name, callout.sub }) do
		piece:SetWordWrap(false)
	end
	callout.name:SetWidth(CALLOUT_W - 60)
	callout.sub:SetWidth(CALLOUT_W - 60)
	if side == "left" then
		callout.glyph:SetPoint("BOTTOMRIGHT", -6, 4)
		callout.name:SetJustifyH("RIGHT")
		callout.sub:SetJustifyH("RIGHT")
		callout.name:SetPoint("TOPRIGHT", -50, -4)
		callout.sub:SetPoint("TOPRIGHT", callout.name, "BOTTOMRIGHT", 0, -2)
	else
		callout.glyph:SetPoint("BOTTOMLEFT", 6, 4)
		callout.name:SetJustifyH("LEFT")
		callout.sub:SetJustifyH("LEFT")
		callout.name:SetPoint("TOPLEFT", 50, -4)
		callout.sub:SetPoint("TOPLEFT", callout.name, "BOTTOMLEFT", 0, -2)
	end
	callout.icon:SetPoint("CENTER")
	callout.empty:SetPoint("CENTER")
	-- One round icon for each layer, the game's round slot look (circle mask, a ring).
	callout.chords = {}
	for index = 1, #ns.BIND_LAYERS do
		local chord = CreateFrame("Frame", nil, callout)
		chord:SetSize(CHORD, CHORD)
		chord.back = UI.Fill(chord:CreateTexture(nil, "BACKGROUND"), C.box)
		chord.back:SetAllPoints()
		chord.icon = chord:CreateTexture(nil, "ARTWORK")
		chord.icon:SetAllPoints()
		chord.mask = chord:CreateMaskTexture()
		chord.mask:SetAllPoints()
		chord.mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		chord.icon:AddMaskTexture(chord.mask)
		chord.back:AddMaskTexture(chord.mask)
		chord.ring = chord:CreateTexture(nil, "OVERLAY")
		chord.ring:SetPoint("TOPLEFT", -3, 3)
		chord.ring:SetPoint("BOTTOMRIGHT", 3, -3)
		chord.ring:SetAtlas("gamepad-actionbar-circleslot-border-normal")
		chord.idle = UI.Fill(chord:CreateTexture(nil, "OVERLAY", nil, 2), { 0.5, 0.71, 1, 1 })
		chord.idle:SetSize(8, 8)
		chord.idle:SetPoint("TOPRIGHT", 1, 1)
		local dotMask = chord:CreateMaskTexture()
		dotMask:SetAllPoints(chord.idle)
		dotMask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		chord.idle:AddMaskTexture(dotMask)
		callout.chords[index] = chord
	end
	callout.line = parent:CreateLine(nil, "BORDER")
	callout.line:SetThickness(1)
	callout.line:SetColorTexture(C.line[1], C.line[2], C.line[3], 1)
	return callout
end

function page:Build(frame)
	self.rows = {}
	local tabs = CreateFrame("Frame", nil, frame)
	UI.Name(tabs, "keybindings.layers")
	tabs:SetPoint("TOPLEFT", S.pad, -12)
	tabs:SetSize(#ns.BIND_LAYERS * (TAB_W + 1) - 1, 30)
	self.layerTabs = {}
	local previous
	for index, layer in ipairs(ns.BIND_LAYERS) do
		local tab = CreateFrame("Button", nil, tabs)
		UI.Name(tab, "tabs.tab")
		tab:SetSize(TAB_W, 28)
		tab:SetPoint("LEFT", previous or tabs, previous and "RIGHT" or "LEFT", previous and 1 or 0, 0)
		tab.bg = UI.Fill(tab:CreateTexture(nil, "BACKGROUND"), C.line)
		tab.bg:SetAllPoints()
		tab.label = UI.Text(tab, "GameFontHighlight", C.text)
		tab.label.keySize = 16
		tab.label:SetPoint("CENTER")
		tab:SetScript("OnClick", function() self:SetLayer(layer) end)
		self.layerTabs[index] = tab
		previous = tab
	end
	local legend = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	legend:SetPoint("TOPRIGHT", -S.pad, -20)
	legend:SetText("Gold ring: the layer shown · |cff7fb6ffblue dot: has an Out of Combat action|r")
	self.legend = legend

	local board = CreateFrame("Frame", nil, frame)
	UI.Name(board, "keybindings.board")
	board:SetPoint("TOP", 0, -50)
	board:SetSize(BOARD_W, BOARD_H)
	self.board = board
	local pad = CreateFrame("Frame", nil, board)
	UI.Name(pad, "keybindings.pad")
	pad:SetSize(PICTURE_SIZE, PICTURE_SIZE)
	pad:SetPoint("CENTER", 0, 0)
	-- The controller's picture; a controller without one gets a plain drawn body.
	pad.picture = pad:CreateTexture(nil, "BACKGROUND")
	pad.picture:SetAllPoints()
	pad.drawn = UI.Fill(pad:CreateTexture(nil, "BACKGROUND"), { 0.2, 0.22, 0.25, 1 })
	pad.drawn:SetSize(300, 190)
	pad.drawn:SetPoint("CENTER")
	self.pad = pad
	self.dots = {}
	for spot in pairs(DOT) do
		-- (A small round end to the callout's line, on the button itself; the author, 8 Dec, saw grey
		-- squares on every button. Gold for the button picked.)
		local dot = pad:CreateTexture(nil, "ARTWORK")
		dot:SetSize(7, 7)
		UI.Fill(dot, C.line)
		local mask = pad:CreateMaskTexture()
		mask:SetAllPoints(dot)
		mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		dot:AddMaskTexture(mask)
		self.dots[spot] = dot
	end
	self.callouts = { left = {}, right = {} }
	for _, side in ipairs({ "left", "right" }) do
		for index = 1, 10 do
			self.callouts[side][index] = MakeCallout(board, side)
		end
	end
	-- Where a button's editor opens, in the middle (ConsolePort's OverviewEditor is 820 wide in
	-- its 1280 window; Padline's editor needs its two columns).
	local host = CreateFrame("Frame", nil, board)
	UI.Name(host, "keybindings.editor")
	host:SetPoint("TOP", 0, 0)
	host:SetSize(EDITOR_W, BOARD_H)
	UI.Background(host, C.panel)
	host:Hide()
	self.editHost = host
end

-- A opens the button's editor right here (ConsolePort's OverviewEditor): the picture and lines
-- step aside, the buttons shrink to their pictures down the sides, the editor takes the middle.
function page:EditInPlace(layer, spot)
	local editor = self.editor
	if not editor then
		editor = setmetatable({ host = self }, { __index = UI.EditorPage })
		editor.frame = CreateFrame("Frame", nil, self.editHost)
		UI.Name(editor.frame, "page")
		editor.frame:SetAllPoints()
		editor:Build(editor.frame)
		self.editor = editor
	end
	editor.layer, editor.spot, editor.back = layer, spot, self
	editor.which, editor.at, editor.top = "combat", 1, 1
	self.editing = true
	ns.Log("ui", "keybindings edit %s here", ns.BindName(layer, spot))
	self:Show()
end

function page:CloseEdit()
	self.editing = false
	self:Show()
	UI.SetHints(self.hints)
	return true
end

function page:SetLayer(layer)
	self.layer = layer
	ns.Log("ui", "keybindings layer %s", ns.LAYER_NAME[layer])
	self:Show()
end

function page:Show()
	for index, layer in ipairs(ns.BIND_LAYERS) do
		local tab = self.layerTabs[index]
		tab.label:SetText(ns.LayerTitle(layer))
		UI.Fill(tab.bg, layer == self.layer and C.selected or C.box)
	end
	local editing = self.editing and self.editor
	PlaceDots(self.pad, self.dots)
	self.pad:SetShown(not editing)
	self.legend:SetShown(not editing)
	self.editHost:SetShown(editing and true or false)
	local left, right = Spots()
	self.order = {}
	for _, side in ipairs({ "left", "right" }) do
		local spots = side == "left" and left or right
		-- (Spread over the board's height, as ConsolePort spreads its own; with paddles the
		-- callouts are shorter and leave out the Out of Combat line, which the round icons'
		-- blue dot and the editor still show.)
		local step = math.floor(BOARD_H / #spots)
		local height = math.min(CALLOUT_H, step - 4)
		local x = side == "left" and 0 or (BOARD_W - CALLOUT_W)
		for index, callout in ipairs(self.callouts[side]) do
			local spot = spots[index]
			callout:SetShown(spot ~= nil)
			callout.line:SetShown(spot ~= nil and not editing)
			if spot then
				callout.spot = spot
				callout:SetHeight(height)
				callout:ClearAllPoints()
				callout:SetPoint("TOPLEFT", x, -(index - 1) * step - math.floor((step - height) / 2))
				-- (Editing: down the sides only each button's picture and the shown layer's icon,
				-- as ConsolePort's guides fold away.)
				callout:SetWidth(editing and SIDE_W or CALLOUT_W)
				if editing and side == "right" then
					callout:ClearAllPoints()
					callout:SetPoint("TOPLEFT", BOARD_W - SIDE_W, -(index - 1) * step - math.floor((step - height) / 2))
				end
				Describe(callout, self.layer, spot, editing and true or false)
				callout.sub:SetShown(height >= CALLOUT_H and not editing)
				callout.name:SetShown(not editing)
				local dot = self.dots[spot]
				callout.line:SetStartPoint(side == "left" and "RIGHT" or "LEFT", callout, 0, 0)
				callout.line:SetEndPoint("CENTER", dot, 0, 0)
				table.insert(self.order, callout)
				local at = #self.order
				callout:SetScript("OnClick", function()
					self:Select(at)
					if ns.CanBind(self.layer, spot) and spot ~= ns.SHOULDER_SPOT[self.layer] and spot ~= "lt" and spot ~= "rt" then
						self:EditInPlace(self.layer, spot)
					end
				end)
			end
		end
	end
	self:Select(self.selected or 1)
	if editing then
		-- The editing button stays picked; its chord moves next to it.
		for index, callout in ipairs(self.order) do
			if callout.spot == editing.spot then
				self:Select(index)
			end
		end
		editing:Show()
		self.hints = nil
		UI.SetHints(editing.hints)
	else
		self.hints = self.baseHints
	end
end

function page:Select(index)
	index = math.max(1, math.min(#self.order, index))
	self.selected = index
	for i, callout in ipairs(self.order) do
		local on = i == index
		callout.highlight:SetShown(on)
		local dot = self.dots[callout.spot]
		if dot then
			UI.Fill(dot, on and C.gold or C.line)
			dot:SetSize(on and 9 or 7, on and 9 or 7)
		end
		local color = on and C.gold or C.line
		callout.line:SetColorTexture(color[1], color[2], color[3], 1)
	end
end

function page:OnPad(spot)
	if self.editing and self.editor then
		local handled = self.editor:OnPad(spot)
		if self.editing then
			UI.SetHints(self.editor.hints)
		end
		return handled
	end
	local callout = self.order[self.selected or 1]
	if spot == "lt" or spot == "rt" then
		local at = 1
		for i, layer in ipairs(ns.BIND_LAYERS) do
			if layer == self.layer then
				at = i
			end
		end
		self:SetLayer(ns.BIND_LAYERS[(at - 1 + (spot == "lt" and -1 or 1)) % #ns.BIND_LAYERS + 1])
		return true
	elseif spot == "up" or spot == "down" then
		self:Select(self.selected + (spot == "up" and -1 or 1))
		return true
	elseif spot == "dleft" or spot == "dright" then
		local leftCount = 0
		for _, c in ipairs(self.callouts.left) do
			if c:IsShown() then
				leftCount = leftCount + 1
			end
		end
		local inLeft = (self.selected or 1) <= leftCount
		if spot == "dright" and inLeft then
			self:Select(self.selected + leftCount)
		elseif spot == "dleft" and not inLeft then
			self:Select(self.selected - leftCount)
		end
		return true
	elseif spot == "bottom" and callout then
		if ns.CanBind(self.layer, callout.spot) and callout.spot ~= ns.SHOULDER_SPOT[self.layer]
			and callout.spot ~= "lt" and callout.spot ~= "rt" then
			self:EditInPlace(self.layer, callout.spot)
		end
		return true
	elseif spot == "left" and callout then
		if not ns.CanBind(self.layer, callout.spot) then
			return true
		end
		ns.SetBind(self.layer, callout.spot, "combat", nil)
		ns.SetBind(self.layer, callout.spot, "idle", nil)
		self:Show()
		return true
	elseif spot == "r3" then
		UI.Open("Keybindings", "List")
		return true
	end
end
page.baseHints = page.hints
UI.AddPage(page)
UI.KeybindingsPage = page
