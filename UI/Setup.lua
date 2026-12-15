-- First launch: one question, the rest where you meet it (the author, 15 Dec 10:34 PM CT, "Yes: one screen,
-- hints later"; spec doc section of that name; board SetupFirstRun). It replaces the setup guide (Welcome,
-- Default / Custom, its four Custom pages and the First Steps strip on the bar).
--
-- Why one question: FamiliarPad is set up at install (its targeting, bags, nameplates and quest marks are
-- on by default), so a first launch asks only what it can't be sure of: the controller (the author's
-- Legion Go S was found as Xbox, 15 Dec). Everything else is taught once, where the player meets it
-- (Core/Hints.lua, on the plate of UI/FirstSteps.lua), and is on Home's What's New row.
--
-- Promises:
--  1. One small window in the game's metal frame, titled FamiliarPad: the controller's picture,
--     "FamiliarPad Is On", one line, the controller's name, and "Is this your controller?" under the
--     picture. {bottom} Yes, {dpadlr} Pick Another: the D-pad steps through every controller type
--     (ns.DEVICE_TYPES, the Legion Go S too), the picture and every button picture following.
--  2. Yes keeps that controller (ns.db.device; the one found stays "auto"). Nothing else changes, ever:
--     no bind, no setting, no look.
--  3. Closing it ({right}, {menu}, Escape) or a fight puts back the controller it opened with.
--  4. It opens by itself once (the first login, UI/Shell.lua's welcome, a few seconds in); Help ›
--     Run Setup Again and /fpad setup open it again.
--  5. No text in it says Edit Mode, Recommended, Custom or a settings path.
--  6. Under the controller, a muted line: six short pages follow, nothing to set. Yes goes on to them
--     (UI/SetupPages.lua, the author 15 Dec 2:25 PM CT, board SetupShowMe); {menu} Skip ends here. Their
--     Back on the first page comes back to the question; their Done and Skip end the first launch.
-- It takes the pad while open, so nothing is cast; a fight closes it (the owner, Core/Lifecycle.lua).

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local Setup = {}
UI.Setup = Setup
local part = ns.Part("Setup")

local WIDTH = 680
local EDGE = 28 -- (inside the frame, each side)
local PICTURE_W = 260
local PICTURE_H = math.floor(PICTURE_W * 672 / 960 + 0.5) -- (the controller's part of the 1024 picture: 960 x 672)
local NAME_H = 40
local DIM = 0.3

Setup.TITLE = "FamiliarPad Is On"
Setup.LINE = "Every button does what it did in the game's controller mode."
Setup.QUESTION = "Is this your controller?"
Setup.THEN = "Then 6 short pages show what FamiliarPad adds. Nothing to set."
Setup.HINTS = { { "bottom", "Yes" }, { "dpadlr", "Pick Another" }, { "menu", "Skip" } }

local frame
-- before: ns.db.device as it opened; shown: the controller type shown now.
local state = {}

-- The controller FamiliarPad finds by itself (the device setting on auto).
local function FoundDevice()
	local saved = ns.db.device
	ns.db.device = "auto"
	local found = ns.DeviceType()
	ns.db.device = saved
	return found
end
Setup.FoundDevice = FoundDevice

local function SetDevice(device)
	if ns.db.device ~= device then
		ns.db.device = device
		ns.Send("DEVICE_CHANGED")
	end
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
	-- (The game's gold glow round the frame, as Quick Bind's box: it holds the controller.)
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

	-- (The world behind a little darker: the window has the controller. Its own frame, under every
	-- frame of the interface.)
	frame.dim = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(frame.dim, "setup.dim", "overlay")
	frame.dim:SetFrameStrata("BACKGROUND")
	frame.dim:SetFrameLevel(0)
	frame.dim:SetAllPoints(UIParent)
	frame.dim:EnableMouse(false)
	UI.Fill(frame.dim:CreateTexture(nil, "BACKGROUND"), { 0, 0, 0, DIM }):SetAllPoints()
	frame.dim:Hide()

	local top = UI.FRAME.top + 24
	frame.picture = frame:CreateTexture(nil, "ARTWORK")
	frame.picture:SetSize(PICTURE_W, PICTURE_H)
	frame.picture:SetPoint("TOPLEFT", EDGE, -top)
	frame.picture:SetTexCoord(32 / 1024, 992 / 1024, 224 / 1024, 896 / 1024)
	frame.question = UI.Text(frame, "GameFontNormalLarge", C.text)
	frame.question:SetPoint("TOP", frame.picture, "BOTTOM", 0, -14)
	frame.question:SetWidth(PICTURE_W)
	frame.question:SetJustifyH("CENTER")
	frame.question:SetText(Setup.QUESTION)

	local x = EDGE + PICTURE_W + EDGE
	local width = WIDTH - x - EDGE
	frame.title = UI.Text(frame, "GameFontNormalHuge", C.gold)
	frame.title:SetPoint("TOPLEFT", x, -(top + 10))
	frame.title:SetWidth(width)
	frame.title:SetJustifyH("LEFT")
	frame.title:SetWordWrap(false)
	frame.title:SetText(Setup.TITLE)
	frame.line = UI.Text(frame, "GameFontHighlight", C.text)
	frame.line:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -12)
	frame.line:SetWidth(width)
	frame.line:SetJustifyH("LEFT")
	frame.line:SetText(Setup.LINE)
	-- The controller: "Controller  Xbox", on a filled line (Home's tip line look).
	frame.device = CreateFrame("Frame", nil, frame)
	UI.Name(frame.device, "setup.device")
	frame.device:SetSize(width, NAME_H)
	frame.device:SetPoint("TOPLEFT", frame.line, "BOTTOMLEFT", 0, -14)
	UI.Background(frame.device, C.box)
	frame.device.label = UI.Text(frame.device, "GameFontHighlight", C.muted)
	frame.device.label:SetPoint("LEFT", 12, 0)
	frame.device.label:SetText("Controller")
	frame.device.name = UI.Text(frame.device, "GameFontHighlight", C.text)
	frame.device.name:SetPoint("LEFT", frame.device.label, "RIGHT", 10, 0)
	frame.device.name:SetWordWrap(false)
	frame.device.name:SetJustifyH("LEFT")
	frame.device.name:SetWidth(width - 24 - math.ceil(frame.device.label:GetStringWidth() or 80) - 10)
	frame.next = UI.Text(frame, "GameFontHighlight", C.muted)
	frame.next:SetPoint("TOPLEFT", frame.device, "BOTTOMLEFT", 0, -12)
	frame.next:SetWidth(width)
	frame.next:SetJustifyH("LEFT")
	frame.next:SetText(Setup.THEN)

	frame.hints = CreateFrame("Frame", nil, frame)
	UI.Name(frame.hints, "setup.hints")
	frame.hints:SetPoint("BOTTOMLEFT")
	frame.hints:SetPoint("BOTTOMRIGHT")
	frame.hints:SetHeight(S.hints)
	frame.hintTexts = {}

	frame:SetScript("OnGamePadButtonDown", function(self, key)
		UI.PassKey(self, false)
		Setup.Pad(UI.KeySpot(key))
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

-- Its height from what it holds; its size on a small screen.
local function Place()
	local top = UI.FRAME.top + 24
	local left = PICTURE_H + 14 + math.ceil(frame.question:GetStringHeight() or 20)
	local right = 10 + math.ceil(frame.title:GetStringHeight() or 30) + 12 + math.ceil(frame.line:GetStringHeight() or 20) + 14 + NAME_H
		+ 12 + math.ceil(frame.next:GetStringHeight() or 20)
	local height = top + math.max(left, right) + 24 + S.hints
	local scale = UI.Fit(frame, "setup", WIDTH, height) -- (UI/Fit.lua: the one sizing rule)
	if not frame.fitWatched then
		frame.fitWatched = true
		UI.FitWatch(frame, Place)
	end
	frame:SetSize(WIDTH, height)
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", 0, math.floor(UIParent:GetHeight() * 0.06 / scale))
end

function Setup.Refresh()
	if not (frame and frame:IsShown()) then
		return
	end
	local picture = ns.DevicePicture(state.shown)
	frame.picture:SetTexture(picture and picture.file or nil)
	frame.picture:SetShown(picture ~= nil)
	-- (The pad's own name for the one found, cleaned of its id run; a type picked by hand, its name.)
	local own = state.shown == FoundDevice() and ns.DeviceName and ns.DeviceName()
	frame.device.name:SetText(own or ns.DEVICE_LABEL[state.shown] or state.shown)
	frame.dim:Show()
	UI.PieceHints(frame.hints, frame.hintTexts, Setup.HINTS)
	Place()
end

-- The next controller type on the D-pad (by: -1 or 1), round the list. It is put on for trying: the
-- button pictures everywhere follow it until Yes keeps it or closing puts back.
local function Step(by)
	local list, at = ns.DEVICE_TYPES, 1
	for index, deviceType in ipairs(list) do
		if deviceType == state.shown then
			at = index
		end
	end
	state.shown = list[(at - 1 + by) % #list + 1]
	SetDevice(state.shown == FoundDevice() and state.before == "auto" and "auto" or state.shown)
	ns.Log("ui", "setup: trying %s", state.shown)
	Setup.Refresh()
end

-- Yes: that controller stays (the one found stays on auto, so a new pad is found again), and the pages
-- of what FamiliarPad adds follow.
function Setup.Yes()
	local keep = state.shown == FoundDevice() and state.before == "auto" and "auto" or state.shown
	state.before = keep
	SetDevice(keep)
	ns.Log("ui", "setup: controller %s kept (%s)", tostring(state.shown), keep)
	frame:Hide()
	frame.dim:Hide()
	UI.SetupPages.Show(1)
end

-- The first page's Back: the question again.
function Setup.Back()
	UI.SetupPages.Hide()
	state.shown = ns.DeviceType()
	frame:Show()
	Setup.Refresh()
end

function Setup.Pad(spot)
	ns.Log("input", "setup %s", tostring(spot))
	if spot == "bottom" then
		Setup.Yes()
	elseif spot == "dleft" or spot == "dright" then
		Step(spot == "dleft" and -1 or 1)
	elseif spot == "right" or spot == "menu" then
		Setup.Finish()
	end
end

-- One screen, one way in: Gamepad mode off and a fight refuse it in the owner, which hides FamiliarPad's
-- window as it opens (Core/Lifecycle.lua).
local screen
function Setup.Open()
	return screen.Open()
end
local function OpenNow()
	if not frame then
		Make()
	end
	UI.SetupPages.Hide()
	state.before = ns.db.device
	state.shown = ns.DeviceType()
	frame:Show()
	ns.Log("ui", "setup: open, controller %s (setting %s)", tostring(state.shown), tostring(state.before))
	Setup.Refresh()
end

local function IsOpen()
	return (frame ~= nil and frame:IsShown()) or UI.SetupPages.Showing()
end

-- Closes it, the pages too: the controller it opened with goes back, unless Yes kept another; all a
-- page showed is put back (UI.SetupPages.Hide).
function Setup.Finish()
	ns.db.setupSeen = true
	if not IsOpen() then
		return
	end
	SetDevice(state.before)
	UI.SetupPages.Hide()
	frame:Hide()
	frame.dim:Hide()
	ns.Log("ui", "setup closed")
end

function Setup.Frame()
	return frame
end

function Setup.State()
	return state
end

ns.defaults.setupSeen = false

-- The owner closes it as a fight starts (and with Gamepad mode off), so every button is the player's
-- again at once, and the controller it opened with goes back.
screen = part.Screen({ name = "Setup", Open = OpenNow, Close = function() Setup.Finish() end,
	IsOpen = IsOpen, overWindow = "hide" })

part.Command("setup", function() Setup.Open() end, "the first-launch window: which controller")
