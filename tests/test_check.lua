-- /padline check: the automatic part finds what the game has (functions, pictures, nameplate
-- settings, what secure snippets get) and the report lists the things to try with the pad.
-- Its lines go into the log even with Debug off. Help › Check In Game shows it in the box.

function BeforeLoad()
	MOCK.geometry = true
end

function Run(ns)
	local UI = ns.UI
	check(not ns.DebugOn(), "Debug starts off")
	local lines = ns.CheckGame()
	local text = {}
	for _, line in ipairs(lines) do
		table.insert(text, line.text)
	end
	text = table.concat(text, "\n")
	contains(text, "Secure snippets can call: GetGamePadState PlayerInCombat", "the secure code's functions are checked in a snippet")
	contains(text, "Nameplate settings:", "nameplate settings are checked")
	contains(text, "Nameplate defaults: ShowAll=", "with the game's defaults")
	contains(text, "Game functions:", "game functions are checked")
	contains(text, "Game pictures:", "pictures are checked")
	local report = ns.CheckReport()
	contains(report, "1. Bags:", "the report lists things to try")
	contains(report, "9. Bar:", "all nine")
	local kept = 0
	for _, line in ipairs(ns.db.debug.lines) do
		if line:find(" check ") then kept = kept + 1 end
	end
	check(kept >= 5, "the results go into the log with Debug off")
	SlashCmdList.PADLINE("check")
	local box = UI.TextBox()
	check(box:IsShown(), "/padline check shows the report in the box")
	contains(box.edit:GetText(), "Padline check", "with the report")
	MOCK.ResolveLayout()
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(box))) do
		check(false, "check box: " .. problem.text)
	end
	MOCK.EnterCombat()
	contains(ns.CheckReport(), "not checked (in a fight)", "in a fight the snippet part waits")
	MOCK.LeaveCombat()
end
