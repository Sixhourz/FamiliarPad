-- FamiliarPad loads, fills its saved settings, and answers /fpad.

function BeforeLoad()
	FamiliarPadDB = { debug = { on = false, layers = { input = false } } }
end

function Run(ns)
	check(type(FamiliarPadDB) == "table" and FamiliarPadDB == ns.db, "FamiliarPadDB is the saved settings")
	equal(FamiliarPadDB.debug.layers.input, false, "a saved setting is kept")
	equal(FamiliarPadDB.debug.layers.press, true, "a missing setting gets its default")
	check(type(FamiliarPadCharDB) == "table", "FamiliarPadCharDB made")
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("version")
	contains(MOCK.Printed(), "version", "/fpad version answers")
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("nonsense")
	contains(MOCK.Printed(), "/fpad debug", "an unknown word lists the commands")
end
