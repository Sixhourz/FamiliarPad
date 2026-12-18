-- The first Gamepad mode on after a login with it off, in a fight, then off again before the fight ends
-- (Core/Lifecycle.lua): the held turn-on is dropped, nothing comes on at the fight's end, and the next on,
-- out of a fight, is the usual first on. (A /reload forgets a hold: the owner keeps it in no saved file,
-- and the login look starts it afresh.)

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

function Run(ns)
	local Bar = ns.UI.Bar
	ns.SetOwnTargeting(false)
	ns.SetBind("LT", "bottom", "idle", { kind = "spell", id = 20154 })
	MOCK.Fire("PLAYER_ENTERING_WORLD", true, false)

	MOCK.EnterCombat()
	MOCK.ClearPrinted()
	MOCK.GamepadMode(true)
	check(MOCK.Printed():find(HOLD, 1, true), "on in the fight: held")
	MOCK.GamepadMode(false)
	MOCK.LeaveCombat()
	check(not ns.PadModeOn(), "off again before the fight's end: nothing at its end")
	check(not (Bar.root and Bar.root:IsShown()), "no bar")
	equal(ns.BoundButtons(), 0, "no button taken")
	check(not ns.db.nameplates.started, "no nameplate start value written")

	MOCK.GamepadMode(true)
	check(ns.PadModeOn() and Bar.root:IsShown(), "on later, out of a fight: the usual first on")
	equal(ns.BoundButtons(), 2, "the bind takes its button")
	check(ns.db.nameplates.started, "the nameplate start values are set")
end
