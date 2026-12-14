-- The setup guide, reworked 10 Dec (the author picked "Build it, ending on the real bar"; spec doc
-- section "Setup guide rework"). It opens the first time FamiliarPad does, and from Help › Run Setup
-- Again. For players new to a controller and for those who used the game's own controller mode.
--   Welcome: what FamiliarPad is, beside the controller's picture. Default (one press) or Custom.
--   Default: FamiliarPad's L1 / R1 targeting, bags, nameplates and quest marks. No button is bound
--     or unbound. (The chat keyboard is not in it: a hold on Create takes the game's pop-up focus,
--     so Release Spirit can't be reached that way, the author 9 Dec. Pick Each offers it.)
--   Custom: Your controller, Targeting, FamiliarPad's screens. The guide docks to the side like Live
--     Preview and the real game is the preview: the card with focus is put on for trying, Cross
--     keeps it, Circle goes back and puts back what was there, closing puts back what wasn't kept.
--   Custom page 4, Moving (12 Dec, board SetupFlow screen 5): the game's two Movement Face Angle
--     settings as four cards (The game's, Tank, Balanced, Follow), each with a picture of the left
--     stick and two rings drawn from its numbers. Default never changes them.
--   The end: First Steps (Core/FirstSteps.lua; the author, 12 Dec 1:08 AM CT "build it as drawn"). The
--     guide closes onto the real bar, lit as Quick Bind lights it, with a strip above it: the row of
--     six, then step 1 Sets (hold L2 / R2 to see a set) and step 2 Bind (Quick Bind), and what
--     changed. Steps 3 to 6 come on a plate while playing (UI/FirstSteps.lua).
-- No drawn pictures of the game (the author, 10 Dec): the game itself shows. A fight closes the guide
-- and puts back what was only being tried. The guide takes the pad, so nothing is cast.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local Setup = {}
UI.Setup = Setup
local part = ns.Part("Setup")

local WELCOME_W, WELCOME_H = 1000, 560
local STRIP_W = 780
local CARD_W, CARD_H = 430, 92
local PICTURE_W, PICTURE_H = 420, 294 -- (the controller's part of the 1024 picture: 960 x 672)
local CUSTOM = { "controller", "targeting", "screens", "moving" }
local CUSTOM_NAME = { controller = "Your controller", targeting = "Targeting", screens = "FamiliarPad's screens", moving = "Moving" }
local DIAL = 72 -- (a Moving card's picture)
local HOW_H = 44 -- (the strip's how line: Home's tip line height)
-- (Bind's box beside the four face buttons. Board BindFaceButtons.)
Setup.FACE_HEAD = "{top} {right} {left} {bottom}   Change Any Button, Even These"
Setup.FACE_PRESS = "{top}{right}{left}{bottom} Pick One Up"
Setup.FACE_TEXT = "In the game these four are fixed: Inspect, Back, Interact, Jump.\nIn FamiliarPad any action can go on them."
local FACE_KEYS = 30 -- (the heading's four buttons)
local ARCS = "Interface\\AddOns\\FamiliarPad\\Media\\Setup\\"
local DIAL_GREY, DIAL_COMBAT, DIAL_TRAVEL = { 0.42, 0.38, 0.34 }, { 0.898, 0.282, 0.302 }, { 0.275, 0.788, 0.353 }

local frame, side
-- page: welcome, controller, targeting, screens, pick, bar. at: the card (or row) with focus.
-- before: each choice as it was when the guide opened; kept: the choices kept with Cross.
local state = { page = "welcome", at = 1, tried = {} }

---------------------------------------------------------------------------
-- What the choices change

-- FamiliarPad's screens: { key, label, about, get(), set(on) }.
local CHAT_HOLD = { kind = "special", name = "CHAT" }
local function ChatOnView()
	local bind = ns.GetBind("", "view")
	return bind and bind.hold and bind.hold.kind == "special" and bind.hold.name == "CHAT" or false
end
local SCREENS = {
	{ "bags", "The game's bag in FamiliarPad's look", "Its frame, the free slots on top, the bar's slot art, the pointer in the item's colour.",
		function() return ns.db.bags.look ~= false end, function(on) ns.UI.GameBags.SetLook(on) end },
	{ "plates", "Nameplates for a controller", "Always shown, a size bigger, health as a number.",
		function() return ns.db.nameplates.started end, function(on)
			if on and not ns.db.nameplates.started then
				ns.StartNameplates(true)
			elseif not on and ns.db.nameplates.started then
				ns.PutBackNameplates()
				ns.db.nameplates.started = false
			end
		end },
	{ "marks", "Quest marks on nameplates", "A skull and 5/12 on enemies your quests need.",
		function() return ns.db.questMarks.show end, function(on) ns.db.questMarks.show = on end },
	{ "chat", "Chat keyboard on {view} (held)", "Holding {view} opens it; {view} then stops focusing the game's pop-ups.",
		ChatOnView, function(on)
			if on ~= ChatOnView() then
				ns.SetBind("", "view", "hold", on and CHAT_HOLD or nil)
			end
		end },
}
-- Default and All: every screen but the chat keyboard (see the top).
local RECOMMENDED_SCREENS = { bags = true, plates = true, marks = true, chat = false }

local function ScreensNow()
	local now = {}
	for _, screen in ipairs(SCREENS) do
		now[screen[1]] = screen[4]() and true or false
	end
	return now
end
local function SetScreens(wanted)
	for _, screen in ipairs(SCREENS) do
		local on = wanted[screen[1]] and true or false
		if (screen[4]() and true or false) ~= on then
			screen[5](on)
		end
	end
	ns.Send("SCREENS_CHANGED")
end

-- The controller FamiliarPad finds by itself (the device setting on auto).
local function FoundDevice()
	local saved = ns.db.device
	ns.db.device = "auto"
	local found = ns.DeviceType()
	ns.db.device = saved
	return found
end
local function SetDevice(device)
	if ns.db.device ~= device then
		ns.db.device = device
		ns.Send("DEVICE_CHANGED")
	end
end

-- Moving: the game's own two settings, Movement Face Angle (travel) and Movement Face Angle Combat,
-- as Camera and feel › Moving has them (UI/Pages/Camera.lua). Facts from ConsolePort 3.3.22 (ideas
-- only): its Movement cards set only these two. Values { travel, combat } in degrees.
local MOVE_CVARS = { "GamePadFaceMovementMaxAngle", "GamePadFaceMovementMaxAngleCombat" }
local function MovingNow()
	return { tonumber(GetCVar(MOVE_CVARS[1])) or 0, tonumber(GetCVar(MOVE_CVARS[2])) or 105 }
end
local function SetMoving(value)
	local now = MovingNow()
	for index, cvar in ipairs(MOVE_CVARS) do
		if now[index] ~= value[index] then
			SetCVar(cvar, tostring(value[index]))
		end
	end
end
local function Same(a, b)
	if type(a) == "table" and type(b) == "table" then
		return a[1] == b[1] and a[2] == b[2]
	end
	return a == b
end

-- What a Moving card says, from its numbers.
local function MovingWords(travel, combat)
	local function Part(angle)
		if angle >= 180 then return "sidesteps and backs up" end
		if angle >= 90 then return "sidesteps" end
		if angle > 0 then return "turns, a little sideways" end
		return "turns"
	end
	return ("In Combat: %s. Travel: %s."):format(Part(combat), Part(travel))
end
Setup.MOVING = ns.MOVING_STYLES -- (UI/Pages/Camera.lua: Camera and feel › Moving Style shows the same list)

-- Each page's cards: { title, lines, value, recommended }.
local function Cards(page)
	if page == "welcome" then
		return {
			{ "Default", "One press: FamiliarPad's screens and targeting. Every other button stays the game's.", "default", true },
			{ "Custom", "Controller, targeting, screens, moving: four short pages.", "custom" },
		}
	elseif page == "controller" then
		local other = state.other or ns.DEVICE_TYPES[1]
		return {
			{ ns.DEVICE_LABEL[FoundDevice()] or "This controller", "The one FamiliarPad found. Button pictures everywhere follow it.", "auto", true },
			{ "Another controller", "{dpadlr} picks: " .. (ns.DEVICE_LABEL[other] or other) .. ".", other },
		}
	elseif page == "targeting" then
		return {
			{ "FamiliarPad's", "You choose what each {lb} / {rb} button does (Keybindings). Taps and holds start as the game's.", true, true },
			{ "The game's", "The game's own targeting bars. What {lb} / {rb} + a button does can't be changed.", false },
		}
	elseif page == "screens" then
		return {
			{ "All", "Bags, nameplates and quest marks.", "all", true },
			{ "Pick each", "Each of FamiliarPad's screens On or Off.", "pick" },
			{ "The game's", "None of FamiliarPad's: the game's own bags and nameplates.", "none" },
		}
	elseif page == "moving" then
		local before = state.before and state.before.moving or MovingNow()
		local list = { { "The game's", MovingWords(before[1], before[2]), before } }
		for _, entry in ipairs(Setup.MOVING) do
			table.insert(list, { entry[1], entry[2], entry[3] })
		end
		return list
	end
	return {}
end

-- Puts a page's choice on: for trying (the card with focus) or kept.
local function Apply(page, value)
	if page == "controller" then
		SetDevice(value)
	elseif page == "targeting" then
		if ns.OwnTargeting() ~= value then
			ns.SetOwnTargeting(value)
		end
	elseif page == "screens" then
		if value == "all" then
			SetScreens(RECOMMENDED_SCREENS)
		elseif value == "none" then
			SetScreens({})
		elseif type(value) == "table" then
			SetScreens(value)
		end
	elseif page == "moving" then
		SetMoving(value)
	end
end

-- What a page was before the guide, or what was kept for it.
local function PutBack(page)
	local before = state.before
	if not before then
		return
	end
	local kept = state.kept[page]
	if kept ~= nil then
		Apply(page, kept)
	elseif page == "controller" then
		SetDevice(before.device)
	elseif page == "targeting" then
		Apply(page, before.targeting)
	elseif page == "screens" then
		SetScreens(before.screens)
	elseif page == "moving" then
		SetMoving(before.moving)
	end
end

---------------------------------------------------------------------------
-- The window

local function Card(parent)
	local card = UI.ListRow(parent, "setup.card", CARD_H)
	UI.Background(card, C.box):SetDrawLayer("BACKGROUND", -8) -- (under the focus fill)
	card.title = UI.Text(card, "GameFontNormalLarge", C.text)
	card.title:SetPoint("TOPLEFT", 14, -12)
	card.title:SetJustifyH("LEFT")
	card.title:SetWordWrap(false)
	card.tag = CreateFrame("Frame", nil, card)
	UI.Name(card.tag, "setup.tag")
	card.tag:SetHeight(20)
	card.tag:SetPoint("LEFT", card.title, "RIGHT", 10, 0)
	UI.Outline(card.tag, 1, C.edge)
	card.tag.text = UI.Text(card.tag, "GameFontHighlightSmall", C.muted)
	card.tag.text:SetPoint("CENTER")
	card.tag.text:SetText("Recommended")
	card.tag:SetWidth(math.floor((card.tag.text:GetStringWidth() or 90) + 16))
	card.lines = UI.Text(card, "GameFontHighlight", C.text)
	card.lines:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -8)
	card.lines:SetJustifyH("LEFT")
	-- Moving's picture: the stick from above, two rings (tools/draw_moving.py): outer In Combat,
	-- inner Travel; the tinted part keeps facing forward, the grey part turns.
	card.dial = CreateFrame("Frame", nil, card)
	UI.Name(card.dial, "setup.dial")
	card.dial:SetSize(DIAL, DIAL)
	card.dial:SetPoint("LEFT", 12, 0)
	local function Ring(size, sub)
		local texture = card.dial:CreateTexture(nil, "ARTWORK", nil, sub)
		texture:SetSize(size, size)
		texture:SetPoint("CENTER")
		return texture
	end
	card.dial.outerGrey, card.dial.outer = Ring(DIAL, 0), Ring(DIAL, 1)
	card.dial.innerGrey, card.dial.inner = Ring(math.floor(DIAL * 0.73), 0), Ring(math.floor(DIAL * 0.73), 1)
	card.dial.stick = Ring(DIAL, 2)
	card.dial.stick:SetTexture(ARCS .. "Stick")
	card.dial:Hide()
	return card
end

-- A Moving card's picture, from its two numbers (to the nearest 5 degrees: Arc000 to Arc180).
local function Arc(texture, degrees, colour)
	local step = math.max(0, math.min(180, math.floor((degrees or 0) / 5 + 0.5) * 5))
	texture:SetTexture(ARCS .. ("Arc%03d"):format(step))
	texture:SetVertexColor(colour[1], colour[2], colour[3], 1)
	texture:SetShown(step > 0)
	texture.degrees = step
end
local function Dial(dial, value)
	Arc(dial.outerGrey, 180, DIAL_GREY)
	Arc(dial.innerGrey, 180, DIAL_GREY)
	Arc(dial.outer, value[2], DIAL_COMBAT)
	Arc(dial.inner, value[1], DIAL_TRAVEL)
	dial:Show()
end

local function Make()
	frame = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(frame, "setup")
	frame:SetFrameStrata("DIALOG")
	frame:EnableMouse(true)
	frame:EnableGamePadButton(true)
	UI.Background(frame, C.window)
	frame.art = UI.GameFrame(frame)
	frame:Hide()
	UI.AddRoot(frame, true)

	-- (The game's gold glow close round the frame, as Quick Bind's and Choose Action's boxes: the guide
	-- holds the controller. The title in the band.)
	if UI.HasArt("gamepad-uiframemetal-focus") then
		frame.glow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
		frame.glow:SetAtlas("gamepad-uiframemetal-focus")
		frame.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		frame.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
	end
	local band = CreateFrame("Frame", nil, frame)
	band:SetAllPoints()
	band:SetFrameLevel(frame:GetFrameLevel() + 25)
	frame.heading = UI.BandTitle(UI.Text(band, "GameFontNormalLarge", C.title))
	frame.heading:SetPoint("CENTER", frame, "TOP", 0, -UI.FRAME.top / 2)
	frame.heading:SetText("FamiliarPad")

	-- While the strip holds the controller on the real bar, the world behind goes dark (the author, 12 Dec:
	-- make it clear the guide is front and centre and other presses do nothing). Under every
	-- frame of the interface: the bar, the strip and the game's own frames stay bright.
	frame.dim = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(frame.dim, "setup.dim", "overlay")
	frame.dim:SetFrameStrata("BACKGROUND")
	frame.dim:SetFrameLevel(0)
	frame.dim:SetAllPoints(UIParent)
	frame.dim:EnableMouse(false)
	UI.Fill(frame.dim:CreateTexture(nil, "BACKGROUND"), { 0, 0, 0, 0.55 }):SetAllPoints()
	frame.dim:Hide()
	frame:HookScript("OnHide", function() frame.dim:Hide() end) -- (its own frame: on a close with Gamepad mode off too)

	-- Custom's progress (not tabs: L1 / R1 don't move it): Custom, a dot for each page, Step 2 of 3.
	frame.progress = CreateFrame("Frame", nil, frame)
	UI.Name(frame.progress, "setup.progress")
	frame.progress:SetHeight(40)
	UI.Line(frame.progress, "BOTTOM")
	frame.progress.label = UI.Text(frame.progress, "GameFontHighlightSmall", C.muted)
	frame.progress.label:SetPoint("LEFT", S.pad, 0)
	frame.progress.label:SetText("Custom")
	frame.progress.dots = {}
	for index = 1, #CUSTOM do
		local dot = frame.progress:CreateTexture(nil, "ARTWORK")
		dot:SetSize(10, 10)
		dot:SetPoint("LEFT", frame.progress.label, "RIGHT", 10 + (index - 1) * 16, 0)
		frame.progress.dots[index] = dot
	end
	frame.progress.step = UI.Text(frame.progress, "GameFontHighlightSmall", C.text)
	frame.progress.step:SetPoint("LEFT", frame.progress.dots[#CUSTOM], "RIGHT", 10, 0)

	frame.title = UI.Text(frame, "GameFontNormalHuge", C.text)
	frame.title:SetJustifyH("LEFT")
	frame.title:SetWordWrap(false)
	frame.sub = UI.Text(frame, "GameFontHighlight", C.text)
	frame.sub:SetJustifyH("LEFT")

	frame.footer = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	frame.footer:SetText("Close and nothing changes.")
	frame.thenLine = UI.Text(frame, "GameFontHighlight", C.text)
	frame.thenLine:SetJustifyH("LEFT")
	frame.thenLine:SetText("Then: First Steps. Six things to try, in the game.")

	-- Moving's key, above its cards: what the two rings and the colours mean.
	frame.key = CreateFrame("Frame", nil, frame)
	UI.Name(frame.key, "setup.key")
	frame.key:SetHeight(40)
	local function Swatch(colour, words, x)
		local swatch = frame.key:CreateTexture(nil, "ARTWORK")
		UI.Fill(swatch, colour)
		swatch:SetSize(14, 7)
		swatch:SetPoint("TOPLEFT", x, -5)
		local text = UI.Text(frame.key, "GameFontHighlightSmall", C.text)
		text:SetPoint("LEFT", swatch, "RIGHT", 5, 0)
		text:SetText(words)
		return text
	end
	local outer = Swatch(DIAL_COMBAT, "Outer: In Combat", 0)
	Swatch(DIAL_TRAVEL, "Inner: Travel", math.floor(outer:GetStringWidth() + 40))
	frame.key.text = UI.Text(frame.key, "GameFontHighlightSmall", C.muted)
	frame.key.text:SetPoint("TOPLEFT", 0, -22)
	frame.key.text:SetJustifyH("LEFT")
	frame.key.text:SetText("Colour: push that way and it keeps facing forward. Grey: it turns.")

	frame.picture = frame:CreateTexture(nil, "ARTWORK")
	frame.picture:SetSize(PICTURE_W, PICTURE_H)
	frame.picture:SetTexCoord(32 / 1024, 992 / 1024, 224 / 1024, 896 / 1024)

	frame.cards = {}
	for index = 1, 4 do
		frame.cards[index] = Card(frame)
	end
	-- Pick each: a row for each screen, then Keep These.
	frame.rows = {}
	for index = 1, #SCREENS + 1 do
		local row = UI.ListRow(frame, "setup.row", S.tallRow)
		UI.Background(row, C.box):SetDrawLayer("BACKGROUND", -8)
		row.label = UI.Text(row, "GameFontHighlight", C.text)
		row.label:SetPoint("LEFT", 12, 0)
		row.label:SetJustifyH("LEFT")
		row.label:SetWordWrap(false)
		row.value = UI.Text(row, "GameFontHighlight", C.text)
		row.value:SetPoint("RIGHT", -12, 0)
		frame.rows[index] = row
	end

	-- Trying now (Custom): what the game beside shows.
	frame.trying = CreateFrame("Frame", nil, frame)
	UI.Name(frame.trying, "setup.trying")
	UI.Background(frame.trying, C.panel)
	UI.Line(frame.trying, "TOP")
	frame.trying.title = UI.Text(frame.trying, "GameFontNormalSmall", C.muted)
	frame.trying.title:SetPoint("TOPLEFT", S.pad, -12)
	frame.trying.title:SetText("Trying now")
	frame.trying.text = UI.Text(frame.trying, "GameFontHighlightSmall", C.text)
	frame.trying.text:SetPoint("TOPLEFT", frame.trying.title, "BOTTOMLEFT", 0, -6)
	frame.trying.text:SetJustifyH("LEFT")

	-- The end, on the real bar: First Steps. The row of six, then step 1 Sets (the line boxed until a
	-- trigger has been held) or step 2 Bind, then what changed (the shared result line).
	frame.chips = UI.FirstSteps.Chips(frame, "setup.chips")
	frame.count = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	frame.count:SetPoint("LEFT", frame.chips, "RIGHT", 12, 0)
	frame.stepName = UI.Text(frame, "GameFontNormalLarge", C.gold)
	frame.stepName:SetJustifyH("LEFT")
	frame.how = CreateFrame("Frame", nil, frame)
	UI.Name(frame.how, "setup.how")
	frame.how:SetHeight(HOW_H)
	-- (Home's tip line look: a filled line, no outline, the buttons' pictures at 22.)
	frame.how.box = UI.Background(frame.how, C.box)
	frame.how.text = UI.Text(frame.how, "GameFontHighlight", C.text)
	frame.how.text.keySize = 22
	frame.how.text:SetPoint("LEFT", 14, 0)
	frame.how.text:SetWordWrap(false)
	-- (Sets: each trigger, held or not yet.)
	frame.held = {}
	for index, spot in ipairs({ "lt", "rt" }) do
		local part = CreateFrame("Frame", nil, frame)
		UI.Name(part, "setup.held")
		part:SetSize(150, 20)
		part.tick = part:CreateTexture(nil, "ARTWORK")
		part.tick:SetSize(16, 16)
		part.tick:SetAtlas("common-icon-checkmark")
		part.tick:SetPoint("LEFT")
		part.text = UI.Text(part, "GameFontHighlightSmall", C.text)
		part.text:SetPoint("LEFT", 22, 0)
		part.spot = spot
		frame.held[index] = part
	end
	-- (Bind leads with its point: the face buttons on their own, which the game never lets a player
	-- change; the author, 12 Dec 9:27 and 10:11 AM CT, board BindFaceButtons. Two plain lines under the heading.)
	frame.face = UI.Text(frame, "GameFontHighlight", C.text)
	frame.face:SetJustifyH("LEFT")
	frame.face:SetText(Setup.FACE_TEXT)
	frame.holds = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	frame.holds:SetJustifyH("LEFT")
	frame.holds:SetText("Only the buttons below work now: the guide has the controller.")
	frame.result = UI.ResultLine(frame, STRIP_W - 2 * S.pad)

	frame.hints = CreateFrame("Frame", nil, frame)
	UI.Name(frame.hints, "setup.hints")
	frame.hints:SetPoint("BOTTOMLEFT")
	frame.hints:SetPoint("BOTTOMRIGHT")
	frame.hints:SetHeight(S.hints)
	frame.hintTexts = {}

	-- Beside the docked guide, on the game: the controller's picture (Your controller) and the
	-- Live tag naming what is being tried (UI/Live.lua's look: the text colour, never gold).
	side = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(side, "setup.side")
	side:SetFrameStrata("DIALOG")
	side:Hide()
	UI.AddRoot(side, true)
	side.tag = CreateFrame("Frame", nil, side)
	UI.Name(side.tag, "setup.livetag")
	side.tag:SetHeight(24)
	side.tag:SetPoint("TOPLEFT")
	UI.Background(side.tag, C.box)
	UI.Outline(side.tag, 1, C.text)
	side.tag.text = UI.Text(side.tag, "GameFontHighlightSmall", C.text)
	side.tag.text:SetPoint("LEFT", 8, 0)
	side.tag.text:SetWordWrap(false)
	side.picture = side:CreateTexture(nil, "ARTWORK")
	side.picture:SetSize(PICTURE_W, PICTURE_H)
	side.picture:SetPoint("TOPLEFT", 0, -40)
	side.picture:SetTexCoord(32 / 1024, 992 / 1024, 224 / 1024, 896 / 1024)

	frame:SetScript("OnGamePadButtonDown", function(self, key)
		-- (On Targeting, L1 and R1 go through to the game: the choice being tried works there.)
		local through = Setup.Through(key)
		UI.PassKey(self, through)
		if not through then
			Setup.Pad(UI.KeySpot(key))
		elseif state.page == "moving" then
			ns.Log("input", "setup moving: %s to the game", key) -- (the proof the stick reaches it)
		end
	end)
	frame:SetScript("OnGamePadButtonUp", function(self, key)
		UI.PassKey(self, Setup.Through(key))
		if state.page == "bar" and (key == "PADLTRIGGER" or key == "PADRTRIGGER") then
			Setup.Refresh()
		end
	end)
	frame:EnableKeyboard(true)
	frame:SetScript("OnKeyDown", function(self, key)
		local escape = key == "ESCAPE"
		UI.PassKey(self, not escape)
		if escape then
			Setup.Finish()
		end
	end)
end

-- The presses the guide lets through to the game. Targeting: {lb} and {rb}, to try them. Moving:
-- the left stick's four directions (with the game's Stick Axis Buttons on, the stick arrives as
-- presses too). The guide never takes the sticks themselves (no EnableGamePadStick), so the walking
-- stick reaches the game as it does with any window (GAME_FACTS, "Sticks reach frames").
local LEFT_STICK = { PADLSTICKUP = true, PADLSTICKDOWN = true, PADLSTICKLEFT = true, PADLSTICKRIGHT = true }
function Setup.Through(key)
	if state.page == "targeting" then
		return key == "PADLSHOULDER" or key == "PADRSHOULDER"
	end
	return state.page == "moving" and LEFT_STICK[key] or false
end

local function Hints(list)
	UI.PieceHints(frame.hints, frame.hintTexts, list)
end

local function Dot(dot, on)
	UI.Fill(dot, on and C.text or C.edge)
	dot:SetAlpha(on and 1 or 0.6)
end

-- Where the guide sits: Welcome in the middle; Custom docked down the left like Live Preview
-- (UI/Shell.lua's sizes); the end above FamiliarPad's bar.
local function Place(page)
	local width, height = UIParent:GetWidth(), UIParent:GetHeight()
	frame:ClearAllPoints()
	if page == "welcome" then
		local scale = math.min(1, (width * 0.9) / WELCOME_W, (height * 0.8) / WELCOME_H)
		frame:SetScale(scale)
		frame:SetSize(WELCOME_W, WELCOME_H)
		frame:SetPoint("CENTER")
	elseif page == "bar" then
		local scale = math.min(1, (width * 0.9) / STRIP_W)
		frame:SetScale(scale)
		local box = UI.Bar and UI.Bar.Box and UI.Bar.Box()
		if box and box:IsShown() and box:GetTop() then
			-- (Clear of everything the bar shows above its box too: the shoulders' row and the class
			-- actions. The author's screenshot, 12 Dec 10:11 AM CT: the strip covered the bar's top.)
			local top = box:GetTop() * box:GetEffectiveScale()
			for _, part in ipairs({ box:GetChildren() }) do
				if part:IsShown() and part:GetTop() then
					top = math.max(top, part:GetTop() * part:GetEffectiveScale())
				end
			end
			for _, part in ipairs({ box:GetRegions() }) do
				if part:IsShown() and part:GetTop() then
					top = math.max(top, part:GetTop() * box:GetEffectiveScale())
				end
			end
			-- (And clear of the Interact Prompt the Interact step shows, wherever it sits: the author's
			-- screenshot, 12 Dec 4:48 PM CT at 3440x1440, the strip covered it.)
			local plate = UI.InteractPrompt and UI.InteractPrompt.Frame and UI.InteractPrompt.Frame()
			if state.prompt and plate and plate:IsShown() and plate:GetTop() then
				top = math.max(top, plate:GetTop() * plate:GetEffectiveScale())
			end
			-- (Too tall for the room left above them on a short screen: smaller, down to 0.6, so it
			-- still fits; past that it sits as high as it can, never past the screen's top.)
			local ui = UIParent:GetEffectiveScale()
			local above = height * ui - top - (16 + UI.SCREEN_MARGIN) * ui
			local tall = (frame:GetHeight() or 0) * ui
			if tall > 0 and above < tall * scale then
				scale = math.max(0.6, above / tall)
				frame:SetScale(scale)
			end
			local lift = top / (scale * ui) + 16
			local room = height / scale - UI.SCREEN_MARGIN / scale
			lift = math.max(0, math.min(lift, room - (frame:GetHeight() or 0)))
			frame:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", width / 2 / scale, lift)
		else
			frame:SetPoint("BOTTOM", 0, 200)
		end
	else
		local scale = math.min(1, math.max(0.75, (width * 0.33) / UI.DOCK.width))
		frame:SetScale(scale)
		local margin = UI.SCREEN_MARGIN
		frame:SetSize(UI.DOCK.width, math.floor((height - 2 * margin) / scale))
		frame:SetPoint("TOPLEFT", margin / scale, -margin / scale)
	end
end

-- dial: a Moving card's { travel, combat }, drawn as its picture left of the words.
local function ShowCard(card, entry, focus, width, dial)
	card:SetShown(entry ~= nil)
	card.dial:Hide()
	if not entry then
		return
	end
	local left = dial and (12 + DIAL + 14) or 14
	card.title:ClearAllPoints()
	card.title:SetPoint("TOPLEFT", left, -12)
	card:SetWidth(width)
	card.title:SetText(entry[1])
	card.tag:SetShown(entry[4] and true or false)
	card.title:SetWidth(math.min(width - left - 14 - (entry[4] and card.tag:GetWidth() + 10 or 0), card.title:GetStringWidth() + 4))
	card.lines:SetWidth(width - left - 14)
	card.lines:SetText(entry[2])
	card:SetHeight(math.max(dial and DIAL + 16 or CARD_H, math.floor(card.lines:GetStringHeight() + 52)))
	if dial then
		Dial(card.dial, dial)
	end
	UI.ListRowOn(card, focus)
end

-- What the strip at the end says changed.
local function Changed()
	if state.result then
		return state.result
	end
	local parts = {}
	local kept = state.kept
	if kept.targeting ~= nil then
		table.insert(parts, kept.targeting and "FamiliarPad's targeting on {lb} {rb}" or "the game's targeting on {lb} {rb}")
	end
	if kept.moving ~= nil and not Same(kept.moving, state.before.moving) then
		for _, entry in ipairs(Setup.MOVING) do
			if Same(entry[3], kept.moving) then
				table.insert(parts, "moving: " .. entry[1])
			end
		end
	end
	if kept.controller ~= nil then
		table.insert(parts, "pictures for " .. (ns.DEVICE_LABEL[ns.DeviceType()] or "your controller"))
	end
	local on = {}
	for _, screen in ipairs(SCREENS) do
		if screen[4]() and not state.before.screens[screen[1]] then
			table.insert(on, (screen[2]:gsub(" .*", ""):lower()))
		end
	end
	if #on > 0 then
		table.insert(parts, "FamiliarPad's " .. table.concat(on, ", "))
	end
	return #parts > 0 and ("Set: " .. table.concat(parts, "; ") .. ".") or "Nothing changed: everything is as the game has it."
end

function Setup.Refresh()
	if not (frame and frame:IsShown()) then
		return
	end
	local page = state.page
	local docked = page == "controller" or page == "targeting" or page == "screens" or page == "pick" or page == "moving"
	Place(page)
	for _, card in ipairs(frame.cards) do card:Hide() end
	for _, row in ipairs(frame.rows) do row:Hide() end
	for _, part in ipairs(frame.held) do part:Hide() end
	frame.picture:Hide()
	frame.footer:Hide()
	frame.thenLine:Hide()
	frame.key:Hide()
	frame.trying:Hide()
	frame.how:Hide()
	frame.chips:Hide()
	frame.count:Hide()
	frame.stepName:Hide()
	frame.face:Hide()
	frame.holds:Hide()
	frame.dim:SetShown(page == "bar")
	frame.result:Hide()
	frame.progress:SetShown(docked)
	frame.heading:SetText(page == "bar" and "First Steps" or "FamiliarPad")
	side:Hide()
	frame.title:ClearAllPoints()
	frame.sub:ClearAllPoints()

	if page == "welcome" then
		frame.picture:SetTexture(ns.DevicePicture() and ns.DevicePicture().file or nil)
		frame.picture:SetShown(ns.DevicePicture() ~= nil)
		frame.picture:ClearAllPoints()
		frame.picture:SetPoint("LEFT", 40, 10)
		local x = 40 + PICTURE_W + 40
		local width = WELCOME_W - x - 40
		frame.title:SetPoint("TOPLEFT", x, -70)
		frame.title:SetWidth(width)
		frame.title:SetText("Welcome to FamiliarPad")
		frame.sub:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -12)
		frame.sub:SetWidth(width)
		frame.sub:SetText("FamiliarPad adds to the game's controller mode.\nAny spell, item or ring on any button.\nBags and nameplates made for a pad.")
		local y = -210
		for index, entry in ipairs(Cards(page)) do
			local card = frame.cards[index]
			card:ClearAllPoints()
			card:SetPoint("TOPLEFT", x, y)
			ShowCard(card, entry, index == state.at, width)
			y = y - card:GetHeight() - 16
		end
		frame.sub:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
		frame.thenLine:ClearAllPoints()
		frame.thenLine:SetPoint("TOPLEFT", x, y - 2)
		frame.thenLine:SetWidth(width)
		frame.thenLine:Show()
		frame.footer:ClearAllPoints()
		frame.footer:SetPoint("TOPLEFT", frame.thenLine, "BOTTOMLEFT", 0, -10)
		frame.footer:Show()
		Hints({ { "dpadud", "Move" }, { "bottom", "Choose" }, { "menu", "Close" } })
		return
	end

	if docked then
		local step = 3
		for index, name in ipairs(CUSTOM) do
			if name == page then step = index end
		end
		frame.progress:ClearAllPoints()
		frame.progress:SetPoint("TOPLEFT", 0, -36)
		frame.progress:SetPoint("TOPRIGHT", 0, -36)
		for index, dot in ipairs(frame.progress.dots) do
			Dot(dot, index <= step)
		end
		frame.progress.step:SetText(("Step %d of %d"):format(step, #CUSTOM))
		local width = UI.DOCK.width - 2 * S.pad
		frame.title:SetPoint("TOPLEFT", S.pad, -92)
		frame.title:SetWidth(width)
		frame.sub:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -6)
		frame.sub:SetWidth(width)
		frame.sub:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
		local trying
		if page == "pick" then
			frame.title:SetText("Pick each")
			frame.sub:SetText("Each shows as you change it.")
			local y = -160
			for index, row in ipairs(frame.rows) do
				local screen = SCREENS[index]
				row:ClearAllPoints()
				row:SetPoint("TOPLEFT", S.pad, y)
				row:SetPoint("TOPRIGHT", -S.pad, y)
				row.label:SetWidth(width - 90)
				row.label:SetText(screen and screen[2] or "Keep These")
				row.value:SetText(screen and (state.pick[screen[1]] and "On" or "Off") or "")
				UI.ListRowOn(row, index == state.at)
				row:Show()
				y = y - S.tallRow - 4
			end
			local screen = SCREENS[state.at]
			trying = screen and screen[3] or "{bottom} keeps these and goes on."
			Hints({ { "dpadud", "Move" }, { "bottom", screen and "Change" or "Choose" }, { "right", "Back" }, { "menu", "Close" } })
		elseif page == "moving" then
			frame.title:SetText("Moving")
			frame.sub:SetText("Highlight one and push {lstick} to try it.\nLater: Camera and feel › Camera › Moving Style.")
			frame.key:ClearAllPoints()
			frame.key:SetPoint("TOPLEFT", S.pad, -150)
			frame.key:SetWidth(width)
			frame.key.text:SetWidth(width)
			frame.key:Show()
			local y = -196
			for index, entry in ipairs(Cards(page)) do
				local card = frame.cards[index]
				card:ClearAllPoints()
				card:SetPoint("TOPLEFT", S.pad, y)
				ShowCard(card, entry, index == state.at, width, entry[3])
				y = y - card:GetHeight() - 10
			end
			trying = "{lstick} moves the character this way now."
			Hints({ { "lstick", "Try" }, { "dpadud", "Move" }, { "bottom", "Choose" }, { "right", "Back" }, { "menu", "Close" } })
		else
			frame.title:SetText(CUSTOM_NAME[page] .. (page == "targeting" and " on {lb} / {rb}" or ""))
			local later = page == "controller" and "Camera and feel › Your Controller"
				or page == "targeting" and "Targeting › Game's Targeting › FamiliarPad's Targeting"
				or "Interface › Bags and Nameplates"
			frame.sub:SetText((page == "controller" and "Button pictures everywhere follow it." or "Highlight one and try it in the game.")
				.. "\nLater: " .. later .. ".")
			local y = -160
			for index, entry in ipairs(Cards(page)) do
				local card = frame.cards[index]
				card:ClearAllPoints()
				card:SetPoint("TOPLEFT", S.pad, y)
				ShowCard(card, entry, index == state.at, width)
				y = y - card:GetHeight() - 12
			end
			local entry = Cards(page)[state.at]
			if page == "controller" then
				trying = "Every button picture now shows the " .. (entry and entry[1] or "") .. "'s."
			elseif page == "targeting" then
				-- (Every button of the sets is listed on Targeting › Targeting Buttons. The list itself
				-- doesn't fit the docked guide under its cards at 1280x800, so it is named here.)
				trying = (entry and entry[3]) and "{lb} and {rb} work FamiliarPad's way in the game beside: try them. Every button of their sets: Help › Targeting Buttons."
					or "{lb} and {rb} work the game's way in the game beside: try them."
			else
				trying = entry and entry[3] == "none" and "The game's own bags and nameplates show now."
					or "The nameplates around you change now; bags open FamiliarPad's way."
			end
			local list = { { "dpadud", "Move" }, { "bottom", "Choose" }, { "right", "Back" }, { "menu", "Close" } }
			if page == "controller" then
				table.insert(list, 2, { "dpadlr", "Another" })
			elseif page == "targeting" then
				table.insert(list, 1, { "lbrb", "Try" })
			end
			Hints(list)
		end
		frame.trying:ClearAllPoints()
		frame.trying:SetPoint("BOTTOMLEFT", 0, S.hints)
		frame.trying:SetPoint("BOTTOMRIGHT", 0, S.hints)
		frame.trying.text:SetWidth(width)
		frame.trying.text:SetText(trying .. " " .. "{bottom} keeps it; {right} puts back what was there.")
		frame.trying:SetHeight(math.floor(frame.trying.text:GetStringHeight() + 44))
		frame.trying:Show()
		-- Beside the guide, on the game: the Live tag, and the controller's picture on its page.
		side:ClearAllPoints()
		side:SetScale(frame:GetScale())
		side:SetSize(PICTURE_W, PICTURE_H + 40)
		side:SetPoint("TOPLEFT", frame, "TOPRIGHT", 40, -24)
		local tag = page == "controller" and ("Live · Trying: " .. (Cards(page)[state.at] or {})[1])
			or page == "targeting" and ("Live · Trying: " .. ((Cards(page)[state.at] or {})[3] and "FamiliarPad's" or "the game's") .. " targeting")
			or "Live · Trying: " .. ((page == "pick" and "Pick each") or (Cards(page)[state.at] or {})[1] or "")
		side.tag.text:SetText(tag)
		side.tag:SetWidth(math.floor(side.tag.text:GetStringWidth() + 16))
		local picture = page == "controller" and ns.DevicePicture()
		side.picture:SetShown(picture and true or false)
		if picture then
			side.picture:SetTexture(picture.file)
		end
		side:Show()
		return
	end

	-- The end, a strip above the real bar: First Steps 1 and 2.
	local FS = ns.FirstSteps
	local key = Setup.StripStep()
	local ending = key == "end"
	local step = FS.Step(key)
	local width = STRIP_W - 2 * S.pad
	frame.chips:ClearAllPoints()
	frame.chips:SetPoint("TOPLEFT", S.pad - 6, -46)
	UI.FirstSteps.ShowChips(frame.chips, ending and Setup.PlateNext() or key)
	frame.chips:Show()
	frame.count:SetText(ending and ("%d of 6 done"):format(FS.Count()) or ("%d of 6"):format(step.index))
	frame.count:Show()
	frame.stepName:ClearAllPoints()
	frame.stepName:SetPoint("TOPLEFT", S.pad, -92)
	-- (Bind's heading is its point, the four face buttons big; Sets keeps its name.)
	frame.stepName.keySize = key == "bind" and FACE_KEYS or nil
	frame.stepName:SetText(key == "bind" and Setup.FACE_HEAD or ending and Setup.END_HEAD or step.name)
	frame.face:SetText(key == "interact" and Setup.InteractText() or ending and Setup.EndText() or Setup.FACE_TEXT)
	frame.stepName:Show()
	local y = key == "bind" and -(92 + math.max(FACE_KEYS, math.ceil(frame.stepName:GetStringHeight())) + 12) or -124
	local saved = FS.Saved()
	if key == "sets" then
		frame.how:ClearAllPoints()
		frame.how:SetPoint("TOPLEFT", S.pad, y)
		frame.how:SetPoint("RIGHT", -S.pad, 0)
		frame.how.text:SetText(step.line())
		frame.how:Show()
		y = y - HOW_H - 10
		for index, part in ipairs(frame.held) do
			local held = state.tried[part.spot] -- (held this time on the guide: each run walks Sets again)
			part:ClearAllPoints()
			part:SetPoint("TOPLEFT", S.pad + (index - 1) * 160, y)
			part.tick:SetShown(held and true or false)
			part.text:ClearAllPoints()
			part.text:SetPoint("LEFT", held and 22 or 0, 0)
			part.text:SetText("{" .. part.spot .. "} " .. (held and "Held" or "Not Yet"))
			local color = held and C.text or C.muted
			part.text:SetTextColor(color[1], color[2], color[3], 1)
			part:Show()
		end
		y = y - 20 - 12
	else
		-- (Bind: the two lines, then one action. No spellbook line, no "only these buttons" line and no
		-- result line here: the dark world says the guide has the controller, Sets showed the result,
		-- and the spellbook's way is on Home's tip line.)
		frame.face:ClearAllPoints()
		frame.face:SetPoint("TOPLEFT", S.pad, y)
		frame.face:SetWidth(width)
		frame.face:Show()
		y = y - math.ceil(frame.face:GetStringHeight()) - 12
		-- (Interact has no how line: its one press, Next, is on the prompt line. A filled line with only
		-- Next in it read as an empty panel, the author's screenshot 12 Dec 4:48 PM CT.)
		if key == "interact" then
			frame.how:Hide()
		else
			frame.how:ClearAllPoints()
			frame.how:SetPoint("TOPLEFT", S.pad, y)
			frame.how:SetPoint("RIGHT", -S.pad, 0)
			frame.how.text:SetText(ending and "{bottom} Done: Back to the Game" or step.line())
			frame.how:Show()
			y = y - HOW_H - 14
		end
	end
	if key == "sets" then
		frame.holds:ClearAllPoints()
		frame.holds:SetPoint("TOPLEFT", S.pad, y)
		frame.holds:SetWidth(width)
		frame.holds:Show()
		y = y - math.floor(frame.holds:GetStringHeight()) - 12
	end
	-- (The result line: on Sets; on Bind only when Sets didn't show it this time, as when the
	-- guide's end opens straight on Bind.)
	if (key == "sets" or not state.resultSeen) and (state.showResult or state.note) then
		state.resultSeen = key == "sets" or state.resultSeen
		frame.result:ClearAllPoints()
		frame.result:SetPoint("TOPLEFT", S.pad, y)
		frame.result.text:SetText(state.note or Changed())
		frame.result:SetHeight(math.max(S.smallRow, math.floor(frame.result.text:GetStringHeight() + 16)))
		frame.result:Show()
		y = y - frame.result:GetHeight() - 12
	end
	frame:SetSize(STRIP_W, -y + S.hints)
	if key == "sets" then
		Hints({ { "ltrt", "Hold: Show Set" }, { "bottom", saved.done.sets and "Next" or "Skip" }, { "right", "Back" }, { "menu", "Close" } })
	elseif key == "interact" then
		Hints({ { "bottom", "Next" }, { "right", "Back" }, { "menu", "Close" } })
	elseif ending then
		Hints({ { "bottom", "Done" }, { "right", "Back" }, { "menu", "Close" } })
	else
		-- (Bind: the four lit face buttons are the try itself, so Back and Skip are on the D-pad. The author,
		-- 12 Dec 4:49 PM CT: Circle, pressed to pick it up, went back a page instead.)
		Hints({ { "press", Setup.FACE_PRESS }, { "dleft", "Back" }, { "dright", "Skip" }, { "menu", "Close" } })
	end
	-- (The bar shows the set held, lit as for Quick Bind.)
	if UI.Bar and UI.Bar.Quick then
		local held = UI.HeldLayer()
		UI.Bar.Quick((held == "LT" or held == "RT" or held == "LTRT") and held or "")
	end
	-- (Bind: the four face buttons lit on the real bar, as Quick Bind lights a selected one, the rest dimmed.)
	if UI.BindWalk then
		UI.BindWalk.Light(key == "bind" or key == "interact", nil,
			key == "interact" and { ns.FirstSteps.InteractSpot() } or nil)
	end
	Setup.ShowPrompt(key == "interact")
	Place("bar") -- (again, now its height and the prompt are known: clear of both)
end

-- The strip's steps, in order (Interact since 12 Dec, board InteractStep).
Setup.STRIP = { "sets", "interact", "bind" }
local ON_STRIP = { sets = true, interact = true, bind = true }
-- Which page of the strip shows: one of its three steps, or "end" (what comes while playing).
-- The guide walks them in order every time it runs, done ones too (the author, 12 Dec 4:25 PM CT:
-- Default "took me straight to bind"); Home's Try It opens on its step.
function Setup.StripStep()
	return state.strip or "sets"
end
-- The first plate step neither done nor skipped (lit on the end page's row), else the last.
function Setup.PlateNext()
	local saved = ns.FirstSteps.Saved()
	for _, step in ipairs(ns.FIRST_STEPS) do
		if step.plate and not saved.done[step.key] and not saved.skipped[step.key] then
			return step.key
		end
	end
	return ns.FIRST_STEPS[#ns.FIRST_STEPS].key
end
-- The end page: the three steps that come while playing, on the plate at the top.
Setup.END_HEAD = "Next, While You Play"
function Setup.EndText()
	local saved, left = ns.FirstSteps.Saved(), {}
	for _, step in ipairs(ns.FIRST_STEPS) do
		if step.plate and not saved.done[step.key] then
			table.insert(left, step.name)
		end
	end
	if #left == 0 then
		return "Setup is done, and so are First Steps.\nHome keeps the list: open FamiliarPad any time."
	end
	local names = #left == 1 and left[1] or (table.concat(left, ", ", 1, #left - 1) .. " and " .. left[#left])
	return names .. " come while you play.\nA plate at the top of the screen shows one at a time, until it's done."
end
-- Shows one page of the strip; a step shown is First Steps' step now, so what it asks ticks it.
local function ShowStep(key)
	state.strip = key
	state.tried = {}
	if key ~= "end" then
		ns.FirstSteps.Try(key)
	end
	ns.Log("ui", "setup strip %s", key)
end
Setup.ShowStep = ShowStep
-- The strip's next page (after Bind: the end page) and its last (before Sets: nil, Welcome).
local function StripNext(key, by)
	local list = { "sets", "interact", "bind", "end" }
	for index, name in ipairs(list) do
		if name == key then
			return list[index + by]
		end
	end
	return nil
end
-- Interact's two lines: with the Interact Prompt On, the prompt is shown above the bar; else its button.
function Setup.InteractText()
	local spot = "{" .. ns.FirstSteps.InteractSpot() .. "}"
	if ns.PromptOn and ns.PromptOn() then
		return "Near an NPC, a mailbox or loot, this fades in above your bar.\nPress " .. spot .. " then: talk, loot, open."
	end
	return "Near an NPC, a mailbox or loot, press " .. spot .. ": talk, loot, open.\nIts button is lit on your bar."
end

-- Interact shows the Interact Prompt in its real place, faded in and lit with the frame's gold glow
-- (the author, 12 Dec 4:02 PM CT: "emboldened and highlighted so their eyes are drawn to it").
local function ShowPrompt(on)
	local Prompt = UI.InteractPrompt
	if not Prompt then
		return
	end
	on = on and ns.PromptOn and ns.PromptOn() or false
	if on == (state.prompt or false) then
		return
	end
	state.prompt = on
	local plate = Prompt.Preview(on)
	if on and plate then
		Prompt.Play("in")
		if not plate.guideGlow then
			plate.guideGlow = plate:CreateTexture(nil, "BACKGROUND", nil, -8)
			plate.guideGlow:SetAtlas("gamepad-uiframemetal-focus")
			plate.guideGlow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
			plate.guideGlow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
		end
		plate.guideGlow:Show()
	else
		local frame = Prompt.Frame()
		if frame and frame.guideGlow then
			frame.guideGlow:Hide()
		end
	end
end
Setup.ShowPrompt = ShowPrompt

-- Leaves a page of Custom: what was only being tried goes back.
local function Leave(page)
	if page == "pick" then
		page = "screens"
	end
	if page == "controller" or page == "targeting" or page == "screens" or page == "moving" then
		PutBack(page)
	end
end


local function Go(page, at)
	if UI.Bar and UI.Bar.Quick and state.page == "bar" and page ~= "bar" then
		UI.Bar.Quick(nil)
		if UI.BindWalk then UI.BindWalk.Light(false) end
		ShowPrompt(false)
	end
	state.page = page
	local cards = Cards(page)
	-- (Focus opens on what was kept, else on Recommended: the first card.)
	state.at = at or 1
	if not at and state.kept[page] ~= nil then
		for index, entry in ipairs(cards) do
			if Same(entry[3], state.kept[page]) or (page == "screens" and type(state.kept[page]) == "table" and entry[3] == "pick") then
				state.at = index
			end
		end
	end
	if cards[state.at] and page ~= "welcome" then
		Apply(page, page == "screens" and cards[state.at][3] == "pick" and state.pick or cards[state.at][3])
	end
	if page == "bar" then
		state.resultSeen = false
		-- (The guide's end walks First Steps 1 to 3 from Sets; Home's Try It set its own step first.)
		ShowStep(state.strip or "sets")
	end
	ns.Log("ui", "setup %s", page)
	Setup.Refresh()
end

local function Keep(page, value)
	state.kept[page] = value
	Apply(page, value)
end

local function Default()
	Keep("targeting", true)
	Keep("screens", "all")
	state.result = "Default set: FamiliarPad's targeting on {lb} {rb}, and the bags' look, nameplates and quest marks. Every other button is the game's."
	state.showResult = true
	Go("bar")
end

-- The guide's buttons (the Style board): Options Close everywhere, Circle Back, Cross Choose,
-- the D-pad moves. On the end strip Circle ends the guide too: there is nothing under it.
function Setup.Pad(spot)
	local page = state.page
	ns.Log("input", "setup %s", spot)
	if spot == "menu" then
		Setup.Finish()
		return
	end
	if page == "bar" then
		-- (Each page leads to the next: Sets, Interact, Bind, then the end page; Skip skips that step
		-- only; Circle goes back one page, from Sets to Welcome. The author, 12 Dec 4:25 PM CT.)
		local FS, key = ns.FirstSteps, Setup.StripStep()
		if (spot == "lt" or spot == "rt") and key == "sets" then
			ns.db.setsTried = true
			state.tried[spot] = true
			FS.Trigger(spot)
			if state.tried.lt and state.tried.rt then
				ShowStep("interact") -- (both held: Sets is done, on to the next)
			end
		elseif spot == "lt" or spot == "rt" then
			FS.Trigger(spot)
		elseif key == "bind" and (spot == "top" or spot == "right" or spot == "left" or spot == "bottom") then
			-- (Try It with that button: Quick Bind opens with it in hand, the walk at 2 of 3, UI/BindWalk.lua.
			-- Leaving Quick Bind, {menu} Back to Setup, brings the guide back: on the end page once Bind is done.)
			Setup.Finish(true)
			if not (UI.QuickBind and UI.QuickBind.Enter
				and UI.QuickBind.Enter({ walk = true, after = Setup.BackFromBind, select = { layer = "", spot = spot } })) then
				Setup.BackFromBind()
			end
			return
		elseif (spot == "right" and key ~= "bind") or (spot == "dleft" and key == "bind") then
			local back = StripNext(key, -1)
			if not back then
				Go("welcome") -- (Change Setup: back to the start, First Steps kept)
				return
			end
			ShowStep(back)
		elseif spot == "bottom" and key == "sets" then
			if not FS.Saved().done.sets then
				FS.Skip("sets")
			end
			ShowStep("interact")
		elseif spot == "bottom" and key == "interact" then
			FS.Done("interact") -- (Next: seen here, no NPC to find)
			ShowStep("bind")
		elseif spot == "dright" and key == "bind" then
			FS.Skip("bind")
			ShowStep("end")
		elseif spot == "bottom" and key == "end" then
			Setup.Finish()
			return
		end
		Setup.Refresh()
		return
	end
	local cards = Cards(page)
	if page == "pick" then
		local count = #frame.rows
		if spot == "up" or spot == "down" then
			state.at = math.max(1, math.min(count, state.at + (spot == "up" and -1 or 1)))
		elseif spot == "right" then
			Go("screens", 2)
			return
		elseif spot == "bottom" then
			local screen = SCREENS[state.at]
			if screen then
				state.pick[screen[1]] = not state.pick[screen[1]]
				Apply("screens", state.pick)
			else
				local wanted = {}
				for key, on in pairs(state.pick) do wanted[key] = on end
				Keep("screens", wanted)
				Go("moving")
				return
			end
		end
		Setup.Refresh()
		return
	end
	if spot == "up" or spot == "down" then
		local at = math.max(1, math.min(#cards, state.at + (spot == "up" and -1 or 1)))
		if at ~= state.at then
			state.at = at
			if page ~= "welcome" then
				local value = cards[at][3]
				Apply(page, page == "screens" and value == "pick" and state.pick or value)
			end
		end
	elseif page == "controller" and (spot == "dleft" or spot == "dright") then
		local list, at = ns.DEVICE_TYPES, 1
		for index, deviceType in ipairs(list) do
			if deviceType == (state.other or list[1]) then at = index end
		end
		state.other = list[(at - 1 + (spot == "dleft" and -1 or 1)) % #list + 1]
		state.at = 2
		Apply(page, state.other)
	elseif spot == "right" then
		if page == "welcome" then
			return
		end
		Leave(page)
		local index = 0
		for i, name in ipairs(CUSTOM) do
			if name == page then index = i end
		end
		Go(index > 1 and CUSTOM[index - 1] or "welcome")
		return
	elseif spot == "bottom" and cards[state.at] then
		local value = cards[state.at][3]
		if page == "welcome" then
			if value == "default" then
				Default()
			else
				Go("controller")
			end
			return
		elseif page == "screens" and value == "pick" then
			Go("pick")
			return
		end
		Keep(page, value)
		if page == "moving" then
			state.showResult = true
			Go("bar")
		else
			for index, name in ipairs(CUSTOM) do
				if name == page then
					Go(CUSTOM[index + 1])
					return
				end
			end
		end
		return
	end
	Setup.Refresh()
end

-- The guide is one screen with three ways in (Open, OpenStrip, BackFromBind): Gamepad mode off and a
-- fight refuse each in the owner, which hides FamiliarPad's window as it opens (Core/Lifecycle.lua).
local screen, ways = nil, {}
function Setup.Open()
	return screen.Open("guide")
end
function Setup.OpenStrip()
	return screen.Open("strip")
end
function Setup.BackFromBind()
	return screen.Open("back")
end
local function OpenNow(way)
	if not frame then
		Make()
	end
	return ways[way]()
end

-- Opens the guide on Welcome.
function ways.guide()
	state.before = { device = ns.db.device, targeting = ns.OwnTargeting(), screens = ScreensNow(), moving = MovingNow() }
	state.kept, state.result, state.showResult, state.other, state.note = {}, nil, false, nil, nil
	state.pick = ScreensNow()
	state.page, state.strip = nil, nil
	frame:Show()
	Go("welcome")
end

-- Opens the guide's end strip by itself (Home's Try It on Sets or Bind): what was set stays.
function ways.strip()
	state.before = { device = ns.db.device, targeting = ns.OwnTargeting(), screens = ScreensNow(), moving = MovingNow() }
	state.kept, state.result, state.showResult, state.other, state.note = {}, nil, false, nil, nil
	state.pick = ScreensNow()
	state.page = nil
	-- (On the step Home's Try It or Help's Show Again made the step now; else from Sets.)
	local now = ns.FirstSteps.Current()
	state.strip = ON_STRIP[now] and now or "sets"
	frame:Show()
	Go("bar")
end

-- Quick Bind opened from the Bind step closed ({menu} Back to Setup): the guide comes back where it
-- was, on the end page once Bind is done, else on Bind again (Skip is there).
function ways.back()
	state.strip = ns.FirstSteps.Saved().done.bind and "end" or "bind"
	state.page = nil
	frame:Show()
	Go("bar")
end

-- Closes it: whatever was only being tried goes back; what was kept stays. Closing the end strip
-- moves First Steps on to the plate (Sets or Bind not done stay unticked on Home), unless it closes
-- for Quick Bind (toQuick), where Bind is done.
function Setup.Finish(toQuick)
	ns.db.setupSeen = true
	if not (frame and frame:IsShown()) then
		return
	end
	for _, page in ipairs(CUSTOM) do
		if state.kept[page] == nil then
			PutBack(page)
		end
	end
	if state.page == "bar" then
		if UI.Bar and UI.Bar.Quick then UI.Bar.Quick(nil) end
		if UI.BindWalk then UI.BindWalk.Light(false) end
		ShowPrompt(false)
		-- (Closed on the strip: the step shown and those after it not done stay unticked on Home, and
		-- First Steps go on to the plate while playing.)
		local FS = ns.FirstSteps
		if not toQuick then
			local key = state.strip
			while key and key ~= "end" do
				if not FS.Saved().done[key] then
					FS.Skip(key)
				end
				key = StripNext(key, 1)
			end
			FS.ToPlate()
		end
	end
	frame:Hide()
	side:Hide()
	ns.Log("ui", "setup closed on %s", tostring(state.page))
end

function Setup.Frame()
	return frame
end

function Setup.Side()
	return side
end

function Setup.State()
	return state
end

ns.defaults.setupSeen = false
ns.defaults.setsTried = false

-- The owner closes the guide as a fight starts (and with Gamepad mode off), so every button is the
-- player's again at once; what was only being tried goes back (FamiliarPad's Targeting waits for the
-- fight to end by itself).
screen = part.Screen({ name = "Setup", Open = OpenNow, Close = function() Setup.Finish() end,
	IsOpen = function() return frame ~= nil and frame:IsShown() end, overWindow = "hide" })

part.Command("setup", function() Setup.Open() end, "the setup guide")
