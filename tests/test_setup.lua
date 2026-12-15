-- First launch: one question (UI/Setup.lua; spec doc "First launch: one question, the rest where you meet
-- it"; board SetupFirstRun; the author, 15 Dec 10:34 PM CT). The first login shows one small window:
-- the controller found, its picture and "Is this your controller?". {bottom} Yes keeps it, the D-pad
-- picks another (the picture and every button picture follow), closing or a fight puts back the one it
-- opened with. Nothing but ns.db.device ever changes. Help › Run Setup Again opens it again. It fits
-- every screen size, the Legion Go S's 1920x1200 at UI scale 1 too.

function BeforeLoad()
	MOCK.geometry = true
end

local function Serial(value)
	if type(value) ~= "table" then
		return tostring(value)
	end
	local keys = {}
	for key in pairs(value) do table.insert(keys, tostring(key)) end
	table.sort(keys)
	local parts = {}
	for _, key in ipairs(keys) do
		local item = value[key]
		if item == nil then item = value[tonumber(key)] end
		table.insert(parts, key .. "=" .. Serial(item))
	end
	return "{" .. table.concat(parts, ",") .. "}"
end

-- The words first launch must never say (the brief: no Edit Mode, Recommended, Custom or settings path).
local BANNED = { "Edit Mode", "Recommended", "Custom", "›" }

function Run(ns)
	local UI = ns.UI
	local Setup = UI.Setup
	local state = Setup.State()
	local pad = C_GamePad
	pad.GetActiveDeviceID = function() return 1 end
	pad.GetAllDeviceIDs = function() return { 1 } end
	pad.GetDeviceRawState = function() return { name = "DualSense Wireless Controller" } end

	-- Everything but the device setting and the log: Yes and closing change nothing else.
	local function Settings()
		local copy = {}
		for key, value in pairs(ns.db) do
			if key ~= "device" and key ~= "debug" and key ~= "setupSeen" and key ~= "welcomed" and key ~= "seenVersion" and key ~= "hints" then
				copy[key] = value
			end
		end
		local cvars = {}
		for _, cvar in ipairs({ "nameplateShowAll", "GamePadFaceMovementMaxAngle", "GamePadFaceMovementMaxAngleCombat" }) do
			cvars[cvar] = GetCVar(cvar)
		end
		return Serial(copy) .. Serial(ns.char) .. Serial(ns.Binds()) .. Serial(cvars)
	end
	local function Texts(frame)
		local list = {}
		for _, region in ipairs({ frame:GetRegions() }) do
			if region.GetText and region:IsShown() and region:GetText() then
				table.insert(list, region:GetText())
			end
		end
		for _, child in ipairs({ frame:GetChildren() }) do
			for _, text in ipairs(Texts(child)) do
				table.insert(list, text)
			end
		end
		return list
	end

	-- The first login: it opens by itself a few seconds in, once.
	check(not (Setup.Frame() and Setup.Frame():IsShown()), "not straight away at login")
	local before = Settings()
	MOCK.Advance(UI.WELCOME_DELAY)
	local frame = Setup.Frame()
	check(frame and frame:IsShown(), "the first login opens the first-launch window by itself")
	check(ns.db.welcomed, "only once")
	check(not (UI.window and UI.window:IsShown()), "the window only: not the settings window")
	check(not frame.cards and not frame.chips and not frame.progress, "no Default / Custom cards, no Custom pages, no strip")
	equal(frame.heading:GetText(), "FamiliarPad", "titled FamiliarPad")
	equal(frame.title:GetText(), "FamiliarPad Is On", "FamiliarPad Is On")
	equal(frame.line:GetText(), "Every button does what it did in the game's controller mode.", "one line")
	equal(frame.question:GetText(), "Is this your controller?", "the question under the picture")
	equal(state.shown, "ps", "the controller found: a DualSense")
	equal(frame.device.name:GetText(), "DualSense Wireless Controller", "its own name")
	check(frame.picture:IsShown(), "and its picture")
	local yes, other = false, false
	for _, text in ipairs(frame.hintTexts) do
		local words = text.GetText and text:GetText() or ""
		yes = yes or (text:IsShown() and words:find("Yes", 1, true) ~= nil)
		other = other or (text:IsShown() and words:find("Pick Another", 1, true) ~= nil)
	end
	check(yes and other, "{bottom} Yes and {dpadlr} Pick Another")
	equal(frame.next:GetText(), "Then 6 short pages show what FamiliarPad adds. Nothing to set.", "and what follows Yes")
	for _, text in ipairs(Texts(frame)) do
		for _, word in ipairs(BANNED) do
			check(not text:find(word, 1, true), ("no %q on first launch: %s"):format(word, text))
		end
	end

	-- Yes with the one found: it stays on auto, and nothing else changes.
	MOCK.Pad("PAD1")
	check(not frame:IsShown(), "Yes closes it")
	check(UI.SetupPages.Showing() and UI.SetupPages.At() == 1, "and the pages of what FamiliarPad adds follow")
	MOCK.Pad("PADFORWARD")
	check(not UI.SetupPages.Showing() and not ns.ScreenOpen(), "{menu} Skip on them ends the first launch")
	equal(ns.db.device, "auto", "the one found stays automatic")
	equal(Settings(), before, "Yes changes nothing else: no bind, no setting")
	UI.Toggle()
	check(UI.window:IsShown(), "the next open is the settings window")
	UI.Toggle()

	-- Pick Another: the D-pad steps through every type, the picture and the button pictures following.
	local changed = 0
	ns.Listen("DEVICE_CHANGED", function() changed = changed + 1 end)
	Setup.Open()
	check(frame:IsShown(), "/fpad setup's way opens it again")
	local seen = {}
	for _ = 1, #ns.DEVICE_TYPES do
		MOCK.Pad("PADDRIGHT")
		seen[state.shown] = true
		equal(ns.DeviceType(), state.shown, "the type shown is put on for trying: " .. state.shown)
		equal(frame.device.name:GetText(), ns.DEVICE_LABEL[state.shown] ~= nil and (state.shown == "ps" and "DualSense Wireless Controller" or ns.DEVICE_LABEL[state.shown]) or nil, "named: " .. state.shown)
		local picture = ns.DevicePicture(state.shown)
		equal(frame.picture:IsShown(), picture ~= nil, "its picture: " .. state.shown)
	end
	for _, deviceType in ipairs(ns.DEVICE_TYPES) do
		check(seen[deviceType], "Pick Another reaches " .. deviceType)
	end
	check(seen.legion, "the Legion Go S too")
	check(changed > 0, "button pictures everywhere told")

	-- Closing puts back the one it opened with ({right}, {menu}, Escape).
	for _, how in ipairs({ "PAD2", "PADFORWARD", "ESCAPE" }) do
		Setup.Open()
		MOCK.Pad("PADDLEFT")
		check(ns.db.device ~= "auto", "(trying another)")
		if how == "ESCAPE" then
			frame.scripts.OnKeyDown(frame, "ESCAPE")
		else
			MOCK.Pad(how)
		end
		check(not frame:IsShown(), how .. " closes it")
		equal(ns.db.device, "auto", how .. ": the controller it opened with is back")
	end
	equal(Settings(), before, "closing changes nothing")

	-- Yes on another keeps it; the next opening starts on it, and closing keeps it.
	Setup.Open()
	while state.shown ~= "legion" do
		MOCK.Pad("PADDRIGHT")
	end
	MOCK.Pad("PAD1")
	equal(ns.db.device, "legion", "Yes keeps the Legion Go S")
	MOCK.Pad("PADFORWARD")
	equal(ns.DeviceType(), "legion", "and pictures follow it")
	Setup.Open()
	equal(state.shown, "legion", "the next opening shows the one kept")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PADFORWARD")
	equal(ns.db.device, "legion", "closing puts back the one kept")
	equal(Settings(), before, "still nothing else")

	-- A fight closes it and puts back; it doesn't open in one.
	Setup.Open()
	MOCK.Pad("PADDRIGHT")
	MOCK.EnterCombat()
	check(not frame:IsShown(), "a fight closes it")
	equal(ns.db.device, "legion", "and puts back")
	Setup.Open()
	check(not frame:IsShown(), "it doesn't open in one")
	MOCK.LeaveCombat()
	ns.db.device = "auto"

	-- Help › Run Setup Again: in place of the window.
	UI.Open("Help", "Help")
	local page = UI.CurrentPage()
	for index, row in ipairs(page.rows) do
		if row.label == "Run Setup Again" then
			UI.Select(page, index)
		end
	end
	MOCK.Pad("PAD1")
	check(frame:IsShown(), "Help › Run Setup Again opens it")
	check(not UI.window:IsShown(), "in place of the window")
	Setup.Finish()

	-- Layout: every screen size, the Legion Go S's 1920x1200 at UI scale 1, the longest names.
	local sizes = {}
	for _, size in ipairs(MOCK.SCREENS) do table.insert(sizes, size) end
	table.insert(sizes, { 1229, 768, "1920x1200 at UI scale 1 (Legion Go S)" })
	pad.GetDeviceRawState = function() return { name = "Xbox Wireless Controller For Windows Bluetooth LE Edition" } end
	for _, size in ipairs(sizes) do
		MOCK.uiParentSize = size
		for _, deviceType in ipairs({ "auto", "other", "legion" }) do
			ns.db.device = deviceType
			Setup.Open()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
				check(false, ("%dx%d %s: %s"):format(size[1], size[2], deviceType, problem.text))
			end
			for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen({ frame }))) do
				check(false, ("%dx%d %s on screen: %s"):format(size[1], size[2], deviceType, problem.text))
			end
			Setup.Finish()
		end
	end
	ns.db.device = "auto"
end
