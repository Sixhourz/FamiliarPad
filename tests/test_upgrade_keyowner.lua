-- Upgrade step 2 (Core/Upgrade.lua, 13 Dec): the key owner is On for everyone (the author, 12 Dec 7:41 PM
-- CT, "This will be default"). A file saved with it Off, at step 1, loads with it On and live at once.

function BeforeLoad()
	FamiliarPadDB = { version = 1, dev = { keyOwner = false, selftest = false }, holdTicks = 5 }
end

function Run(ns)
	equal(FamiliarPadDB.version, ns.SETTINGS_VERSION, "the file gets the newest step")
	check(ns.SETTINGS_VERSION >= 2, "step 2 is there")
	equal(ns.db.dev.keyOwner, true, "a saved Off becomes the default, On")
	equal(ns.KeyOwner.On(), true, "and the key owner is live from this load, no /reload owed")
	equal(ns.KeyOwner.ReloadPending(), false, "nothing waits for a /reload")
	equal(FamiliarPadDB.dev.selftest, false, "another developer switch is kept")
	equal(FamiliarPadDB.holdTicks, 5, "a saved setting is kept")
end
