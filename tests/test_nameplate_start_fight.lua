-- FamiliarPad's nameplate start values (Core/Nameplates.lua, part "NameplateStart") are set the first time
-- it is on, never in a fight: Start in a lockdown waits for the fight's end (ns.WhenSafe), not the next
-- login. A first Gamepad mode on in a fight no longer reaches it (the owner holds the whole turn-on to the
-- fight's end: tests/test_first_on_fight.lua), and a whole login in a fight can't run in the twin
-- (Core/Press.lua's state driver; the in-game list's own step). So Start is reached here as a first on
-- does, owed and called in a fight, with no write let through.

function Run(ns)
	check(ns.db.nameplates.started, "(set at the login, out of a fight)")
	ns.db.nameplates.started = false
	MOCK.EnterCombat()
	ns.StartNameplates()
	check(not ns.db.nameplates.started, "owed and asked in a fight: nothing set in it")
	MOCK.LeaveCombat()
	check(ns.db.nameplates.started, "the fight over: the start values are set")
end
