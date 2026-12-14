-- The ledger (Core/Ledger.lua) at a login with Gamepad mode off, after a session that ended while on (a
-- logout or a crash): the game's values are put back at login, FamiliarPad's kept for the next on. The
-- ledger is the account's, so this is also another character's login after one that left it on.

function BeforeLoad()
	MOCK.gamepadMode = false
	FamiliarPadDB = { version = 3, welcomed = true, held = {
		nameplateShowAll = { before = "0", value = "1", by = { nameplates = true }, out = false } } }
	MOCK.cvarValues.nameplateShowAll = "1"
end

function Run(ns)
	equal(GetCVar("nameplateShowAll"), "0", "login with Gamepad mode off: the game's value is back")
	check(ns.db.held.nameplateShowAll.out, "and the ledger knows it")
	MOCK.GamepadMode(true)
	equal(GetCVar("nameplateShowAll"), "1", "Gamepad mode on: FamiliarPad's again")
end
