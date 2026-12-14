-- The ledger (Core/Ledger.lua) with another character: the account's file holds Immersion Mode's game
-- settings from a character that left it on (a logout while active). This character, with Immersion Mode
-- off, lets them go at login: it never keeps the other's. And an older character file's Immersion
-- before-values (settings step 3) move into the ledger, in the file the game's answer chooses.

function BeforeLoad()
	FamiliarPadDB = { version = 4, welcomed = true, held = {
		floatingCombatTextCombatDamage = { before = "1", value = "0", by = { immersion = true }, out = false } } }
	FamiliarPadCharDB = { version = 3, immersion = { on = false, cvars = { UnitNameFriendlyPlayerName = "1" } } }
	MOCK.cvarValues.floatingCombatTextCombatDamage = "0"
	MOCK.cvarValues.UnitNameFriendlyPlayerName = "0"
end

function Run(ns)
	equal(GetCVar("floatingCombatTextCombatDamage"), "1", "another character's Immersion setting: given back at this login")
	equal(GetCVar("UnitNameFriendlyPlayerName"), "1", "this character's older file's too (Immersion Mode off)")
	equal(#ns.HeldBy("immersion"), 0, "nothing held for Immersion Mode")
	equal(ns.char.immersion.cvars, nil, "the old place is gone")
end
