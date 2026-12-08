-- Debug mode: off keeps nothing; on keeps lines of each layer turned on, a header first,
-- at most 3,000, and blocked actions and Padline's own errors.

function Run(ns)
	ns.Log("input", "A down")
	equal(#PadlineDB.debug.lines, 0, "off: nothing kept")
	SlashCmdList.PADLINE("debug")
	check(ns.DebugOn(), "/padline debug turns it on")
	contains(PadlineDB.debug.lines[1] or "", "Padline ", "the first line is the header")
	contains(PadlineDB.debug.lines[2] or "", "Addons:", "then the other add-ons")
	ns.Log("input", "%s down · %s", "A", "Button")
	contains(ns.LogText(), "input   A down · Button", "a line has its layer and text")
	PadlineDB.debug.layers.input = false
	ns.Log("input", "B down")
	lacks(ns.LogText(), "B down", "a layer turned off keeps nothing")
	MOCK.Fire("ADDON_ACTION_BLOCKED", "Padline", "UseAction()")
	contains(ns.LogText(), "BLOCKED UseAction() (Padline)", "a blocked action is logged")
	local safe = ns.Safe(function() error("boom") end, "Bar update")
	local ok = pcall(safe)
	check(not ok, "the error still reaches the game")
	contains(ns.LogText(), "Bar update:", "and is logged with where it happened")
	for i = 1, 3100 do
		ns.Log("press", "line %d", i)
	end
	equal(#PadlineDB.debug.lines, 3000, "at most 3,000 lines")
	contains(PadlineDB.debug.lines[3000], "line 3100", "the newest kept")
	SlashCmdList.PADLINE("debug clear")
	equal(#PadlineDB.debug.lines, 0, "debug clear empties it")
	SlashCmdList.PADLINE("debug")
	check(not ns.DebugOn(), "/padline debug again turns it off")
end
