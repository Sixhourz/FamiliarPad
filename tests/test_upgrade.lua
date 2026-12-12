-- The saved settings' version (Core/Upgrade.lua, restructure step B3). Promise 16: a saved file of
-- today (no version) loads with every setting kept, and gets the newest step's number.

function BeforeLoad()
	FamiliarPadDB = { debug = { on = false, layers = { input = false } }, holdTicks = 5, welcomed = true }
	FamiliarPadCharDB = { rings = { { id = "mine", name = "Mine" } } }
end

function Run(ns)
	equal(FamiliarPadDB.version, ns.SETTINGS_VERSION, "the account file gets the newest step")
	equal(FamiliarPadCharDB.version, ns.SETTINGS_VERSION, "the character file too")
	equal(FamiliarPadDB.debug.layers.input, false, "a saved setting is kept")
	equal(FamiliarPadDB.holdTicks, 5, "a saved number is kept")
	equal(FamiliarPadDB.welcomed, true, "a saved switch is kept")
	equal(FamiliarPadCharDB.rings[1] and FamiliarPadCharDB.rings[1].id, "mine", "a character's ring is kept")
	equal(FamiliarPadDB.debug.layers.press, true, "a missing setting still gets its default")
	check(ns.SETTINGS_VERSION >= 1, "step 1 is there")
	lacks(MOCK.Printed(), "newer FamiliarPad", "an older file says nothing")
end
