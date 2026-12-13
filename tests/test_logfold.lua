-- The recorder folds a repeat (Core/Log.lua; the author's 12 Dec 6:39 PM file lost his test to another add-on's
-- taint spam): a line of the game's, taint or error layers equal to one of the last few bumps a count on it,
-- the first occurrence's words and time unchanged; /fpad check still counts every blocked action.

function Run(ns)
	ns.SetDebug(true)
	ns.ClearLog()
	local lines = ns.db.debug.lines
	local blocked = "BLOCKED SetOverrideBindingClick() (GatherMate2)"
	ns.Log("taint", blocked)
	local first = lines[#lines]
	MOCK.Advance(0.25)
	for _ = 1, 34 do
		ns.Log("taint", blocked)
	end
	equal(#lines, 1, "35 equal lines are one line")
	local count, head = ns.LogCount(lines[1])
	equal(count, 35, "with its count")
	equal(head, first, "and the first occurrence's own words and time")
	contains(lines[1], "[x35, last ", "the count and the last time on the line")
	-- (Other lines between: still folded within the last few.)
	ns.Log("game", "the game's controls: set off ScriptErrorsFrame_1")
	ns.Log("game", "the game's controls: set on ScriptErrorsFrame_2")
	ns.Log("taint", blocked)
	equal(#lines, 3, "a repeat a few lines back folds too")
	equal(ns.LogCount(lines[1]), 36, "onto the same line")
	-- (Far back: a new line.)
	for index = 1, 20 do
		ns.Log("game", "a different line " .. index)
	end
	ns.Log("taint", blocked)
	equal(ns.LogCount(lines[#lines]), 1, "a repeat past the last few lines is a line of its own")
	-- (Layers that never fold: every press keeps its own line and time.)
	ns.Log("press", "A down")
	ns.Log("press", "A down")
	equal(lines[#lines - 1]:match("press   (.*)$"), "A down", "a press line stays as it is")
	equal(lines[#lines]:match("press   (.*)$"), "A down", "and its repeat is a line of its own")
	-- (/fpad check counts each time.)
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("check")
	contains(table.concat(lines, "\n"), "Blocked actions since login or /reload: 37 (the game blames: GatherMate2 37)",
		"/fpad check counts a folded line as every time it happened")
	-- (Trimmed at the front: the fold follows its line.)
	ns.db.debug.max = 5
	ns.Log("error", "same error")
	for index = 1, 3 do
		ns.Log("error", "same error")
	end
	equal(ns.LogCount(lines[#lines]), 4, "a fold still finds its line after the front was trimmed")
	ns.db.debug.max = 3000
	ns.ClearLog()
	ns.Log("taint", blocked)
	equal(ns.LogCount(lines[1]), 1, "after a clear, nothing folds onto a line that is gone")
end
