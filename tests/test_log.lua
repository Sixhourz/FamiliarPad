-- Debug mode: off keeps nothing; on keeps lines of each layer turned on, a header first,
-- at most 3,000, and blocked actions and FamiliarPad's own errors.

function Run(ns)
	ns.Log("input", "A down")
	equal(#FamiliarPadDB.debug.lines, 0, "off: nothing kept")
	SlashCmdList.FAMILIARPAD("debug")
	check(ns.DebugOn(), "/fpad debug turns it on")
	contains(FamiliarPadDB.debug.lines[1] or "", "FamiliarPad ", "the first line is the header")
	contains(FamiliarPadDB.debug.lines[2] or "", "Addons:", "then the other add-ons")
	ns.Log("input", "%s down · %s", "A", "Button")
	contains(ns.LogText(), "input   A down · Button", "a line has its layer and text")
	FamiliarPadDB.debug.layers.input = false
	ns.Log("input", "B down")
	lacks(ns.LogText(), "B down", "a layer turned off keeps nothing")
	MOCK.Fire("ADDON_ACTION_BLOCKED", "FamiliarPad", "UseAction()")
	contains(ns.LogText(), "BLOCKED UseAction() (FamiliarPad)", "a blocked action is logged")
	local safe = ns.Safe(function() error("boom") end, "Bar update")
	local ok = pcall(safe)
	check(not ok, "the error still reaches the game")
	contains(ns.LogText(), "Bar update:", "and is logged with where it happened")
	for i = 1, 3100 do
		ns.Log("press", "line %d", i)
	end
	equal(#FamiliarPadDB.debug.lines, 3000, "at most 3,000 lines")
	contains(FamiliarPadDB.debug.lines[3000], "line 3100", "the newest kept")
	SlashCmdList.FAMILIARPAD("debug clear")
	equal(#FamiliarPadDB.debug.lines, 0, "debug clear empties it")
	SlashCmdList.FAMILIARPAD("debug")
	check(not ns.DebugOn(), "/fpad debug again turns it off")
end
