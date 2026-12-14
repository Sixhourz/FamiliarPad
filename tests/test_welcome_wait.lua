-- The setup guide's first showing (UI/Shell.lua's welcome, part "Window"): a few seconds after the first
-- login. A fight in those seconds, or the game's Gamepad mode turned off in them, leaves it owed ("not yet
-- shown" as it was), so it still shows later: after the fight, or once Gamepad mode is on again.
-- (A login with Gamepad mode already off: tests/test_gamepadoff_login.lua.)

function Run(ns)
	local UI, Setup = ns.UI, ns.UI.Setup
	local function Shown()
		return Setup.Frame() ~= nil and Setup.Frame():IsShown()
	end
	check(not ns.db.welcomed, "(a first login: the guide is owed)")

	-- A fight starts before the guide's few seconds are up.
	MOCK.EnterCombat()
	MOCK.Advance(UI.WELCOME_DELAY + 1)
	check(not Shown(), "in a fight: the guide doesn't open")
	check(not ns.db.welcomed, "and is still owed")
	MOCK.LeaveCombat()
	check(Shown(), "the fight over: it opens")
	check(ns.db.welcomed, "and is owed no more")
	Setup.Finish()

	-- Gamepad mode off before the few seconds are up (the first login again).
	ns.db.welcomed = false
	MOCK.GamepadMode(false)
	MOCK.GamepadMode(true)
	MOCK.GamepadMode(false)
	MOCK.Advance(UI.WELCOME_DELAY + 1)
	check(not Shown(), "Gamepad mode off: the guide doesn't open")
	check(not ns.db.welcomed, "and is still owed")
	MOCK.GamepadMode(true)
	check(not Shown(), "Gamepad mode on: not straight away")
	MOCK.Advance(UI.WELCOME_DELAY + 1)
	check(Shown() and ns.db.welcomed, "a few seconds later it opens, owed no more")
	Setup.Finish()
end
