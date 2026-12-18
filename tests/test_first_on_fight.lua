-- The first Gamepad mode on after a login with it off, in a fight (Core/Lifecycle.lua, the overseers'
-- ruling, 14 Dec): the parts' login handlers are still owed (Core/Press.lua's makes a state driver), so the
-- whole turn-on waits for the fight's end. Nothing of FamiliarPad comes on in the fight, nothing protected
-- is called (the write guard would stop the test), and one line says so; the fight over, everything comes
-- on in the usual order. Mode off again before the end: tests/test_first_on_fight_off.lua.

local HOLD = "comes on when the fight ends (In Combat)"

-- (Written for the Interact Prompt Off, as it was out of the box before 18 Dec: tests/test_prompt.lua
-- has it On.)
function AfterFiles(ns)
	ns.defaults.prompt.on = false
end

function BeforeLoad()
	MOCK.geometry = true
	MOCK.gamepadMode = false
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
end

local function Count(text, what)
	local n = 0
	for _ in text:gmatch(what:gsub("%p", "%%%0")) do
		n = n + 1
	end
	return n
end

function Run(ns)
	local UI, Bar = ns.UI, ns.UI.Bar
	ns.SetOwnTargeting(false)
	ns.SetBind("LT", "bottom", "idle", { kind = "spell", id = 20154 })
	MOCK.Fire("PLAYER_ENTERING_WORLD", true, false)
	check(not ns.PadModeOn(), "logged in with Gamepad mode off: FamiliarPad is off")

	MOCK.EnterCombat()
	MOCK.ClearPrinted()
	MOCK.GamepadMode(true)
	check(not ns.PadModeOn(), "Gamepad mode on in a fight, the first since the login: FamiliarPad stays off")
	check(not (Bar.root and Bar.root:IsShown()), "no bar")
	equal(ns.BoundButtons(), 0, "no button taken")
	check(not ns.db.nameplates.started, "no nameplate start value written")
	for _, screen in ipairs(ns.Screens()) do
		check(not screen.IsOpen(), "no screen open: " .. screen.name)
	end
	equal(Count(MOCK.Printed(), HOLD), 1, "one line says it waits for the fight's end, in the game's words")
	MOCK.GamepadMode(true)
	MOCK.Fire("GAME_PAD_ACTIVE_CHANGED", true)
	equal(Count(MOCK.Printed(), HOLD), 1, "another pad event in the fight: no second line")
	MOCK.ClearPrinted()
	UI.Toggle()
	check(not (UI.window and UI.window:IsShown()), "the window doesn't open in the hold")
	check(MOCK.Printed():find(HOLD, 1, true), "a refused open says the hold's line, not the off line")
	check(not MOCK.Printed():find("off while the game's Gamepad mode is off", 1, true), "(not the off line)")

	MOCK.LeaveCombat()
	check(ns.PadModeOn(), "the fight over: FamiliarPad is on")
	check(Bar.root and Bar.root:IsShown(), "the bar shows")
	equal(ns.BoundButtons(), 2, "the bind takes its button (and Start, the Main Menu), as a usual first on")
	check(ns.db.nameplates.started, "the nameplate start values are set, out of the fight")

	-- (A later on in a fight goes at once: its login handlers ran.)
	MOCK.GamepadMode(false)
	check(not ns.PadModeOn(), "off again")
	MOCK.EnterCombat()
	MOCK.ClearPrinted()
	MOCK.GamepadMode(true)
	check(ns.PadModeOn(), "a later on in a fight: on at once")
	check(not MOCK.Printed():find(HOLD, 1, true), "with no hold line")
	MOCK.LeaveCombat()
end
