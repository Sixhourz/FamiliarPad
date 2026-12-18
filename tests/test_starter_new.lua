-- Starter Set (docs/SPEC.md "Starter Set for new characters"), a new character: its first login with
-- FamiliarPad puts the Starter Set in the spec in use, bar layout and binds, with one chat line, and Undo
-- takes it off (promise 2); buttons it leaves empty keep what the game put there (promise 3); the other
-- spec gets it when first used, after the fight if in one (promise 5); a spec with binds never does
-- (promise 4).

local group = 1

function BeforeLoad()
	MOCK.geometry = true
	FamiliarPadDB = { welcomed = true, starter = { from = "Paladin · Paladin · Holy", kept = 2, left = 1, snapshot = {
		version = 1,
		binds = { [""] = { top = { idle = { kind = "special", name = "MOUNT" } } },
			LT = { left = { combat = { kind = "command", name = "TOGGLEWORLDMAP" } } } },
		barLayout = { name = "Row" } } } }
	FamiliarPadCharDB = nil -- (a new character)
	C_SpecializationInfo.GetActiveSpecGroup = function() return group end
end

function Run(ns)
	MOCK.Advance(2)
	equal(ns.GetBind("LT", "left") and ns.GetBind("LT", "left").combat.name, "TOGGLEWORLDMAP", "a new character's first login: its binds are in")
	equal(ns.GetBind("", "top").idle.name, "MOUNT", "all of them")
	equal(ns.BarLayouts.Current(), "Row", "its bar layout is picked")
	contains(MOCK.Printed(), "Starter Set on: 2 binds, Button Layout Row", "one chat line says so")
	equal(ns.char.starterOwed[1], nil, "spec 1 is no longer owed")
	equal(ns.char.starterOwed[2], true, "spec 2 still is")
	equal(ns.GetBind("RT", "bottom"), nil, "a button it leaves empty is the game's")

	check(ns.CanUndo(), "Undo is there")
	ns.UndoProfile()
	equal(ns.GetBind("LT", "left"), nil, "Undo takes it off")
	MOCK.Advance(2)
	equal(ns.GetBind("LT", "left"), nil, "and it doesn't come back")

	-- Spec 2, first used in a fight: after the fight.
	group = 2
	MOCK.combat = true
	MOCK.Fire("ACTIVE_TALENT_GROUP_CHANGED", 2, 1)
	MOCK.Advance(0.5)
	equal(ns.GetBind("LT", "left"), nil, "in a fight it waits")
	MOCK.combat = false
	MOCK.Fire("PLAYER_REGEN_ENABLED")
	MOCK.Advance(0.5)
	equal(ns.GetBind("LT", "left") and ns.GetBind("LT", "left").combat.name, "TOGGLEWORLDMAP", "after the fight, spec 2 gets it")
	equal(ns.char.starterOwed[2], nil, "and is no longer owed")

	-- A spec with a bind already: left alone.
	group = 1
	ns.char.starterOwed[1] = true
	ns.SetBind("RT", "left", "combat", { kind = "item", id = 6948 })
	MOCK.Fire("ACTIVE_TALENT_GROUP_CHANGED", 1, 2)
	MOCK.Advance(0.5)
	equal(ns.GetBind("LT", "left"), nil, "a spec with a bind never gets it")
	equal(ns.char.starterOwed[1], nil, "and is no longer owed")
end
