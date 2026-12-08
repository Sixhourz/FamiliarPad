-- Padline loads, fills its saved settings, and answers /padline.

function BeforeLoad()
	PadlineDB = { debug = { on = false, layers = { input = false } } }
end

function Run(ns)
	check(type(PadlineDB) == "table" and PadlineDB == ns.db, "PadlineDB is the saved settings")
	equal(PadlineDB.debug.layers.input, false, "a saved setting is kept")
	equal(PadlineDB.debug.layers.press, true, "a missing setting gets its default")
	check(type(PadlineCharDB) == "table", "PadlineCharDB made")
	MOCK.ClearPrinted()
	SlashCmdList.PADLINE("version")
	contains(MOCK.Printed(), "version", "/padline version answers")
	MOCK.ClearPrinted()
	SlashCmdList.PADLINE("nonsense")
	contains(MOCK.Printed(), "/padline debug", "an unknown word lists the commands")
end
