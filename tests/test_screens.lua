-- Screens (Core/Lifecycle.lua, part.Screen; the second build's promises 6 to 9 and 11). A test-made
-- screen of each kind, and the four real screens on screen.Keys: Add-on Buttons, the bag Item Menu,
-- Minimap Settings, the chat keyboard.
--   6. No screen opens in a fight unless it says so; the refusal is the game's red line, nothing queued.
--   7. A fight starts: every open screen closes (but one that stays), and the keys of each go.
--   8. Gamepad mode off closes every open screen, in a fight too.
--   A part's own switch off: Open is refused the screen's way. ns.ScreenOpen(): the newest open.

local errors = {}
local switchT = true
local T, S, O, plain, stays, opens, keep
local why = {}

local function MakeScreen(part, name, fight, extra)
	local frame = MOCK.guard.Own(CreateFrame("Frame", nil, UIParent))
	frame:Hide()
	local spec = { name = name, fight = fight,
		Open = function() frame:Show() return true end,
		Close = function(reason) table.insert(why, name .. " " .. tostring(reason)) frame:Hide() end,
		IsOpen = function() return frame:IsShown() end }
	for key, value in pairs(extra or {}) do
		spec[key] = value
	end
	local screen = part.Screen(spec)
	screen.frame = frame
	return screen
end

function BeforeLoad()
	UIErrorsFrame = { AddMessage = function(_, text) table.insert(errors, text) end }
	ERR_NOT_IN_COMBAT = "You can't do that while in combat"
end

function AfterFiles(ns)
	T = ns.Part("TestScreens", { on = function() return switchT end })
	S = ns.Part("TestStays")
	O = ns.Part("TestOpens")
	plain = MakeScreen(T, "Plain", nil, { overWindow = "hide", Off = function() table.insert(why, "Plain says it is off") end })
	stays = MakeScreen(S, "Stays", "stays")
	opens = MakeScreen(O, "Opens", "opens", { Keep = function() return keep end })
	-- (Its keys: every pad key clicks this button while the screen's frame shows.)
	local button = MOCK.guard.Own(CreateFrame("Button", "TestScreenKeys", UIParent, "SecureActionButtonTemplate"))
	plain.pressed = {}
	plain.Keys(plain.frame, button, "bottom", function(spot) table.insert(plain.pressed, spot) end)
	local stayKeys = MOCK.guard.Own(CreateFrame("Button", "TestStayKeys", UIParent, "SecureActionButtonTemplate"))
	stays.keyFrame = MOCK.guard.Own(CreateFrame("Frame", nil, stays.frame))
	stays.keyFrame:Hide()
	stays.Keys(stays.keyFrame, stayKeys, "bottom", function() end)
	local openKeys = MOCK.guard.Own(CreateFrame("Button", "TestOpenKeys", UIParent, "SecureActionButtonTemplate"))
	-- (Like the Add-on Buttons box: its keys on a frame of their own, shown while it is open.)
	opens.keyFrame = MOCK.guard.Own(CreateFrame("Frame", nil, opens.frame))
	opens.Keys(opens.keyFrame, openKeys, "bottom", function() end)
end

local function Said()
	local text = table.concat(why, ", ")
	wipe(why)
	return text
end

local function Bound(name)
	local binding = MOCK.BindingOf("PAD1")
	return binding ~= nil and binding.target ~= nil and tostring(binding.target):find(name, 1, true) ~= nil
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	-- Out of a fight: it opens, FamiliarPad's window goes, its keys are the screen's.
	UI.Toggle()
	check(UI.window and UI.window:IsShown(), "the window is open")
	check(plain.Open(), "out of a fight: Plain opens")
	check(not UI.window:IsShown(), "overWindow hide: the window went as it opened")
	check(Bound("TestScreenKeys"), "its keys: the pad's {bottom} clicks its button")
	equal(ns.ScreenOpen(), plain, "ns.ScreenOpen(): Plain")
	check(stays.Open(), "Stays opens too")
	equal(ns.ScreenOpen(), stays, "ns.ScreenOpen(): the newest")
	stays.keyFrame:Show()
	plain.Close("done")
	equal(Said(), "Plain done", "Close hands its reason on")
	check(not Bound("TestScreenKeys"), "closed: its keys go")
	equal(ns.ScreenOpen(), stays, "ns.ScreenOpen(): the one still open")
	plain.Close("again")
	equal(Said(), "", "Close on a closed screen calls nothing")

	-- A fight starts: Plain and Opens close, Stays stays; every screen's keys go.
	plain.Open()
	opens.Open()
	MOCK.EnterCombat()
	equal(Said(), "Opens fight, Plain fight", "a fight: each open screen closes, newest first, the reason \"fight\"")
	check(stays.IsOpen(), "a screen that stays stays open")
	check(not stays.keyFrame:IsShown(), "and its keys frame goes")
	MOCK.LeaveCombat()
	check(not Bound("TestScreenKeys") and not Bound("TestStayKeys"), "after the fight's queue: no key of a screen still bound")
	-- Newest first is the order opened, not made: Opens (made last) opened first closes last.
	opens.Open()
	plain.Open()
	MOCK.EnterCombat()
	equal(Said(), "Plain fight, Opens fight", "a fight: the newest opened closes first")
	MOCK.LeaveCombat()
	opens.Open()
	plain.Open()
	MOCK.GamepadMode(false)
	equal(Said(), "Plain padoff, Opens padoff, Stays padoff", "Gamepad mode off: the newest opened closes first, across parts")
	MOCK.GamepadMode(true)

	-- In a fight: Plain is refused with the game's red line, nothing queued; Opens and Stays open.
	MOCK.EnterCombat()
	wipe(errors)
	local waiting = #ns.SafeWaiting()
	check(plain.Open() == false, "in a fight: Plain is refused")
	check(not plain.IsOpen(), "and doesn't open")
	equal(errors[#errors], ERR_NOT_IN_COMBAT, "the game's own red line says why")
	equal(#ns.SafeWaiting(), waiting, "nothing is queued")
	check(opens.Open() and opens.IsOpen(), "a screen that opens in a fight opens")
	MOCK.LeaveCombat()
	-- Keep: a screen that opens in a fight and says to keep it stays open as one starts.
	keep = true
	MOCK.EnterCombat()
	check(opens.IsOpen(), "Keep true: kept open as the fight starts")
	keep = false
	-- Kept open with its keys set: the keys still go as the fight starts (its keys frame drops
	-- before the lockdown), so neither a close in the fight nor Gamepad mode off leaves one.
	opens.keyFrame:Show()
	check(not Bound("TestOpenKeys"), "its keys frame shown in a fight binds nothing (the lockdown)")
	MOCK.LeaveCombat()
	opens.keyFrame:Hide()
	opens.keyFrame:Show()
	check(Bound("TestOpenKeys"), "out of a fight: its keys")
	keep = true
	MOCK.EnterCombat()
	check(opens.IsOpen() and not Bound("TestOpenKeys"), "kept into the fight, its keys gone as it started")
	keep = false
	-- Gamepad mode off in the fight: every open screen closes, the reason "padoff".
	Said()
	MOCK.GamepadMode(false)
	contains(Said(), "Opens padoff", "Gamepad mode off in a fight: the screen closes")
	check(not stays.IsOpen() and not opens.IsOpen(), "every screen closed")
	MOCK.LeaveCombat()
	check(not Bound("TestOpenKeys") and not Bound("TestStayKeys"), "Gamepad mode off in a fight: no screen key after it")
	MOCK.GamepadMode(true)
	check(not Bound("TestOpenKeys") and not Bound("TestStayKeys") and not Bound("TestScreenKeys"), "on again: no screen key claimed again")
	MOCK.GamepadMode(false)
	MOCK.ClearPrinted()
	check(plain.Open() == false, "Gamepad mode off: refused")
	contains(MOCK.Printed(), "off while the game's Gamepad mode is off", "in the one line")
	MOCK.GamepadMode(true)

	-- The part's own switch off: refused the screen's way (its Off), not the Gamepad line.
	switchT = false
	T.Look()
	MOCK.ClearPrinted()
	check(plain.Open() == false, "its switch off: refused")
	equal(Said(), "Plain says it is off", "the screen's own way")
	lacks(MOCK.Printed(), "Gamepad mode", "not the Gamepad mode line")
	switchT = true
	T.Look()
	plain.Open()
	switchT = false
	T.Look()
	equal(Said(), "Plain off", "the switch off closes it")
	switchT = true
	T.Look()

	-- The real screens: refused in a fight with the red line; closed as one starts.
	wipe(errors)
	MOCK.EnterCombat()
	check(not UI.MinimapMenu.Open(), "in a fight: Minimap Settings is refused")
	check(not UI.Chat.Open(), "the chat keyboard is refused")
	equal(#errors, 2, "each with the game's red line")
	MOCK.LeaveCombat()
	check(UI.MinimapMenu.Open() and UI.MinimapMenu.IsOpen(), "out of a fight: Minimap Settings opens")
	MOCK.EnterCombat()
	check(not UI.MinimapMenu.IsOpen(), "a fight closes it")
	MOCK.LeaveCombat()
	UI.Chat.Open()
	check(UI.Chat.Frame():IsShown(), "the chat keyboard opens")
	check(ns.ScreenOpen() and ns.ScreenOpen().name == "Chat Keyboard", "ns.ScreenOpen(): the keyboard")
	MOCK.GamepadMode(false)
	check(not UI.Chat.Frame():IsShown(), "Gamepad mode off closes it")
	check(MOCK.BindingOf("PAD1") == nil, "and no key of it is left bound")
	MOCK.GamepadMode(true)
	check(UI.MinimapMenu.Open(), "Minimap Settings open again")
	MOCK.GamepadMode(false)
	check(not UI.MinimapMenu.IsOpen() and MOCK.BindingOf("PAD1") == nil, "Gamepad mode off: it closes, no key left")
	MOCK.GamepadMode(true)
	check(not UI.MinimapMenu.IsOpen() and not Bound("Minimap"), "on again: still closed, none of its keys claimed again")

	-- Quick Bind (overWindow "reopen"): the window it hid comes back after its own close, not after a
	-- quiet one, a fight or Gamepad mode off; a fight closes it with its words, refused in one.
	local Quick = UI.QuickBind
	UI.Toggle()
	check(UI.window:IsShown(), "the window is open again")
	check(Quick.Enter(), "Quick Bind opens")
	check(not UI.window:IsShown(), "the window went as it opened")
	equal(ns.ScreenOpen() and ns.ScreenOpen().name, "Quick Bind", "ns.ScreenOpen(): Quick Bind")
	Quick.Leave()
	check(not Quick.IsOpen() and UI.window:IsShown(), "its close brings the window back")
	Quick.Enter()
	Quick.Leave(true)
	check(not UI.window:IsShown(), "a quiet close leaves the window shut")
	UI.Toggle()
	Quick.Enter()
	MOCK.ClearPrinted()
	MOCK.EnterCombat()
	check(not Quick.IsOpen(), "a fight closes Quick Bind")
	contains(MOCK.Printed(), "Quick Bind closed: a fight started.", "in its own words")
	check(not UI.window:IsShown(), "and the window stays shut")
	wipe(errors)
	check(not Quick.Enter(), "in a fight: Quick Bind is refused")
	equal(errors[1], ERR_NOT_IN_COMBAT, "with the game's red line")
	MOCK.LeaveCombat()
	UI.Toggle()
	Quick.Enter()
	MOCK.GamepadMode(false)
	check(not Quick.IsOpen() and not UI.window:IsShown(), "Gamepad mode off closes it, the window shut")
	MOCK.GamepadMode(true)
	check(not Quick.IsOpen(), "on again: it stays closed")
	-- Opened from the window with an action in hand, and with a button picked: the window hides after
	-- Quick Bind has opened (the owner), and what it holds survives that.
	UI.Toggle()
	local carry = { action = { kind = "spell", id = 20154 }, text = "Seal of Righteousness" }
	check(Quick.Enter({ carry = carry }), "from the window, with an action in hand")
	check(not UI.window:IsShown() and Quick.Frame():IsShown(), "the window hid, Quick Bind's overlay shows")
	equal(Quick.State() and Quick.State().carry, carry, "the action is still in hand after the window's hide")
	Quick.Leave(true)
	UI.Toggle()
	check(Quick.Enter({ select = { layer = "", spot = "bottom" } }), "from the window, a button picked")
	local sel = Quick.State() and Quick.State().sel
	check(sel and sel.layer == "" and sel.spot == "bottom", "the pick survives the window's hide")
	Quick.Leave(true)
	-- The setup guide's Bind step opens Quick Bind (after = back to the guide): a fight, or Gamepad mode
	-- off, closes it quietly; neither the guide nor the window comes back.
	for _, how in ipairs({ "a fight", "Gamepad mode off" }) do
		UI.Setup.Open()
		UI.Setup.Finish(true)
		check(Quick.Enter({ walk = true, after = UI.Setup.BackFromBind }), how .. ": (Quick Bind from the guide)")
		if how == "a fight" then
			MOCK.EnterCombat()
		else
			MOCK.GamepadMode(false)
		end
		check(not Quick.IsOpen(), how .. ": Quick Bind closes")
		check(not UI.Setup.Frame():IsShown(), how .. ": the guide doesn't come back")
		check(not UI.window:IsShown(), how .. ": nor the window")
		if how == "a fight" then
			MOCK.LeaveCombat()
		else
			MOCK.GamepadMode(true)
		end
		check(not UI.Setup.Frame():IsShown() and not UI.window:IsShown(), how .. ": nor after it")
	end

	-- Edit Mode (overWindow "hide", brings the window back itself): the same, its own words in a fight.
	local Edit = UI.EditMode
	UI.Toggle()
	check(UI.window:IsShown(), "the window is open")
	check(Edit.Enter(), "Edit Mode opens")
	check(not UI.window:IsShown(), "the window went as it opened")
	Edit.Leave(true)
	check(not Edit.IsOpen() and UI.window:IsShown(), "its Exit brings the window back")
	Edit.Enter()
	MOCK.ClearPrinted()
	MOCK.EnterCombat()
	check(not Edit.IsOpen(), "a fight closes Edit Mode")
	contains(MOCK.Printed(), "Edit Mode closed: a fight started. Nothing was saved.", "in its own words")
	check(not UI.window:IsShown(), "and the window stays shut")
	wipe(errors)
	check(not Edit.Enter(), "in a fight: Edit Mode is refused")
	equal(errors[1], ERR_NOT_IN_COMBAT, "with the game's red line")
	MOCK.LeaveCombat()
	UI.Toggle()
	Edit.Enter()
	MOCK.GamepadMode(false)
	check(not Edit.IsOpen() and not UI.window:IsShown(), "Gamepad mode off closes Edit Mode, the window shut")
	MOCK.GamepadMode(true)
	check(not Edit.IsOpen(), "on again: Edit Mode stays closed")
	-- Edit Mode over the window (opened from it): a fight, or Gamepad mode off, closes both; the window
	-- doesn't come back, after it either.
	for _, how in ipairs({ "a fight", "Gamepad mode off" }) do
		UI.Toggle()
		Edit.Enter()
		equal(ns.ScreenOpen() and ns.ScreenOpen().name, "Edit Mode", how .. ": (Edit Mode over the window)")
		if how == "a fight" then
			MOCK.EnterCombat()
		else
			MOCK.GamepadMode(false)
		end
		check(not Edit.IsOpen() and not UI.window:IsShown() and ns.ScreenOpen() == nil, how .. ": both shut, nothing open")
		if how == "a fight" then
			MOCK.LeaveCombat()
		else
			MOCK.GamepadMode(true)
		end
		check(not Edit.IsOpen() and not UI.window:IsShown(), how .. ": nothing reopens after it")
	end


	-- Point at Minimap (inside Minimap Settings): stopped as a fight starts and with Gamepad mode off,
	-- refused in a fight with the red line.
	local Point = UI.MinimapPoint
	UI.MinimapMenu.Open()
	check(Point.Start() and Point.IsOn(), "Point at Minimap starts")
	MOCK.EnterCombat()
	check(not Point.IsOn(), "a fight stops it")
	wipe(errors)
	check(not Point.Start(), "in a fight: refused")
	equal(errors[1], ERR_NOT_IN_COMBAT, "with the game's red line")
	MOCK.LeaveCombat()
	UI.MinimapMenu.Open()
	Point.Start()
	MOCK.GamepadMode(false)
	check(not Point.IsOn() and ns.heldStickTo == nil, "Gamepad mode off stops it, the stick given back")
	MOCK.GamepadMode(true)
	check(not Point.IsOn(), "on again: still off")
	UIErrorsFrame, ERR_NOT_IN_COMBAT = nil, nil
end
