-- Keybindings: every button where it sits on the controller, for the layer shown (Button,
-- LT + Button, RT + Button, LT + RT + Button, and the shoulder layers LB + Button, RB + Button). Each button's callout has its icon, its In
-- Combat action and, in blue, its Out of Combat one. LT and RT change the layer shown; A
-- edits a button; X unbinds it; R3 swaps to the List view (every layer in one table).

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

local PICTURE_SIZE = 320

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

local CALLOUT_W, CALLOUT_H = 320, 40
local MINI = 14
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

local function Minis(callout, layer, spot)
	local show = spot ~= "lt" and spot ~= "rt" and ns.CanBind("", spot)
	for index, each in ipairs(ns.LAYERS_ORDER) do
		local mini = callout.minis[index]
		mini:SetShown(show)
		if show then
			local action = ns.CombatAction(each, spot) or (each == "" and ns.GAME_FACE and ns.GAME_FACE[spot]) or nil
			mini.icon:SetShown(UI.ShowIcon(mini.icon, action))
			mini.edge:SetShown(each == layer)
		end
	end
end

local function Describe(callout, layer, spot)
	callout.glyph:SetText("{" .. spot .. "}")
	Minis(callout, layer, spot)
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
	callout:SetSize(CALLOUT_W, CALLOUT_H)
	callout.highlight = UI.Fill(callout:CreateTexture(nil, "BACKGROUND"), C.selected)
	callout.highlight:SetAllPoints()
	callout.glyph = UI.Text(callout, "GameFontHighlightSmall", C.text)
	callout.glyph.keySize = 22
	callout.icon = callout:CreateTexture(nil, "ARTWORK")
	callout.icon:SetSize(26, 26)
	callout.empty = UI.Fill(callout:CreateTexture(nil, "ARTWORK"), C.box)
	callout.empty:SetSize(26, 26)
	callout.name = UI.Text(callout, "GameFontHighlight", C.text)
	callout.sub = UI.Text(callout, "GameFontHighlightSmall", C.muted)
	for _, piece in ipairs({ callout.name, callout.sub }) do
		piece:SetWordWrap(false)
		piece:SetWidth(CALLOUT_W - 80)
	end
	if side == "left" then
		callout.glyph:SetPoint("RIGHT", -6, 0)
		callout.icon:SetPoint("RIGHT", -40, 0)
		callout.name:SetJustifyH("RIGHT")
		callout.sub:SetJustifyH("RIGHT")
		callout.name:SetPoint("BOTTOMRIGHT", callout.icon, "LEFT", -8, 0)
		callout.sub:SetPoint("TOPRIGHT", callout.icon, "LEFT", -8, -1)
	else
		callout.glyph:SetPoint("LEFT", 6, 0)
		callout.icon:SetPoint("LEFT", 40, 0)
		callout.name:SetJustifyH("LEFT")
		callout.sub:SetJustifyH("LEFT")
		callout.name:SetPoint("BOTTOMLEFT", callout.icon, "RIGHT", 8, 0)
		callout.sub:SetPoint("TOPLEFT", callout.icon, "RIGHT", 8, -1)
	end
	callout.empty:SetAllPoints(callout.icon)
	-- Every layer's action on this button, small, in the layers' order, the one shown edged in
	-- gold (as ConsolePort's binding view shows all of a button's actions on its line).
	callout.minis = {}
	local previous
	for index = 1, #ns.LAYERS_ORDER do
		local mini = CreateFrame("Frame", nil, callout)
		mini:SetSize(MINI, MINI)
		mini.edge = UI.Fill(mini:CreateTexture(nil, "BACKGROUND"), C.gold)
		mini.edge:SetPoint("TOPLEFT", -1, 1)
		mini.edge:SetPoint("BOTTOMRIGHT", 1, -1)
		mini.box = UI.Fill(mini:CreateTexture(nil, "BORDER"), C.box)
		mini.box:SetAllPoints()
		mini.icon = mini:CreateTexture(nil, "ARTWORK")
		mini.icon:SetAllPoints()
		if side == "left" then
			mini:SetPoint("TOPRIGHT", previous or callout.icon, previous and "TOPLEFT" or "LEFT", previous and -3 or -8, previous and 0 or -2)
		else
			mini:SetPoint("TOPLEFT", previous or callout.icon, previous and "TOPRIGHT" or "RIGHT", previous and 3 or 8, previous and 0 or -2)
		end
		callout.minis[index] = mini
		previous = mini
	end
	callout.sub:ClearAllPoints()
	if side == "left" then
		callout.sub:SetPoint("RIGHT", previous, "LEFT", -6, 0)
	else
		callout.sub:SetPoint("LEFT", previous, "RIGHT", 6, 0)
	end
	callout.sub:SetWidth(CALLOUT_W - 80 - #ns.LAYERS_ORDER * (MINI + 3) - 6)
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
	legend:SetText("White: In Combat · |cff7fb6ffBlue: Out of Combat|r · dashed: Not Bound")

	local board = CreateFrame("Frame", nil, frame)
	UI.Name(board, "keybindings.board")
	board:SetPoint("TOP", 0, -52)
	board:SetSize(960, 440)
	self.board = board
	local pad = CreateFrame("Frame", nil, board)
	UI.Name(pad, "keybindings.pad")
	pad:SetSize(PICTURE_SIZE, PICTURE_SIZE)
	pad:SetPoint("CENTER", 0, -10)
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
	PlaceDots(self.pad, self.dots)
	local left, right = Spots()
	self.order = {}
	for _, side in ipairs({ "left", "right" }) do
		local spots = side == "left" and left or right
		local x = side == "left" and 0 or (960 - CALLOUT_W)
		local step = math.floor(440 / #spots)
		for index, callout in ipairs(self.callouts[side]) do
			local spot = spots[index]
			callout:SetShown(spot ~= nil)
			callout.line:SetShown(spot ~= nil)
			if spot then
				callout.spot = spot
				callout:ClearAllPoints()
				callout:SetPoint("TOPLEFT", x, -(index - 1) * step)
				Describe(callout, self.layer, spot)
				local dot = self.dots[spot]
				callout.line:SetStartPoint(side == "left" and "RIGHT" or "LEFT", callout, 0, 0)
				callout.line:SetEndPoint("CENTER", dot, 0, 0)
				table.insert(self.order, callout)
				callout:SetScript("OnClick", function()
					self.selected = #self.order
					UI.EditButton(self.layer, spot, self)
				end)
			end
		end
	end
	self:Select(self.selected or 1)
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
		if ns.CanBind(self.layer, callout.spot) and callout.spot ~= ns.SHOULDER_SPOT[self.layer] then
			UI.EditButton(self.layer, callout.spot, self)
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
UI.AddPage(page)
UI.KeybindingsPage = page
