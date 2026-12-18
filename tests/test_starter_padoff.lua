-- Starter Set (docs/SPEC.md "Starter Set for new characters"), promise 5: a new character logging in with
-- Gamepad mode off gets nothing until the mode is on (CLAUDE.md rule 14), then gets it; one waiting for a
-- fight's end that the mode goes off during never goes in.

function BeforeLoad()
	MOCK.gamepadMode = false
	FamiliarPadDB = { starter = { from = "Paladin · Paladin · Holy", kept = 1, left = 0, snapshot = { version = 1,
		binds = { LT = { left = { combat = { kind = "command", name = "TOGGLEWORLDMAP" } } } } } } }
	FamiliarPadCharDB = nil
end

function Run(ns)
	MOCK.Advance(2)
	equal(ns.GetBind("LT", "left"), nil, "Gamepad mode off: nothing put in")
	equal(ns.char.starterOwed[1], true, "still owed")
	MOCK.GamepadMode(true)
	MOCK.Advance(2)
	equal(ns.GetBind("LT", "left") and ns.GetBind("LT", "left").combat.name, "TOGGLEWORLDMAP", "on: it goes in")

	-- Waiting for the fight's end, then the mode goes off: nothing goes in.
	ns.UndoProfile()
	ns.char.starterOwed[1] = true
	MOCK.combat = true
	MOCK.Fire("ACTIVE_TALENT_GROUP_CHANGED", 1, 1)
	MOCK.Advance(0.5)
	MOCK.GamepadMode(false)
	MOCK.combat = false
	MOCK.Fire("PLAYER_REGEN_ENABLED")
	MOCK.Advance(2)
	equal(ns.GetBind("LT", "left"), nil, "the mode went off while it waited for the fight: nothing put in")
end
