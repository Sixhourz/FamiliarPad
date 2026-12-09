-- /padline check: the automatic part finds what the game has (functions, pictures, nameplate
-- settings, what secure snippets get) and the report lists the things to try with the pad.
-- Its lines go into the log even with Debug off. Help › Check In Game shows it in the box.

function BeforeLoad()
	MOCK.geometry = true
end

function Run(ns)
	local UI = ns.UI
	check(not ns.DebugOn(), "Debug starts off")
	MOCK.units.player = "Player-1"
	MOCK.units.softinteract = "Creature-0-9"
	MOCK.unitNames.softinteract = "Plainstrider"
	local lines = ns.CheckGame()
	local text = {}
	for _, line in ipairs(lines) do
		table.insert(text, line.text)
	end
	text = table.concat(text, "\n")
	contains(text, "Secure snippets can call: GetGamePadState PlayerInCombat SecureCmdOptionParse @unit", "the secure code's functions are checked in a snippet")
	contains(text, "Soft interact: Plainstrider (the macro check [@softinteract,exists] says yes)", "what soft interact points at, and what the macro check says")
	contains(text, "Bags take the pad's keys: {bottom} = CLICK PadlineBagUse:LeftButton, {left} = CLICK PadlineBagUse:left", "the bags' bindings win over Padline's own")
	contains(ns.CheckReport(), "Bags take the pad's keys: A = CLICK", "the report to copy names the buttons in words")
	check(not ns.CheckReport():find("{%l+}"), "and leaves no token")
	check(not UI.Bags.Frame():IsShown(), "and the bags close again")
	contains(text, "Nameplate settings:", "nameplate settings are checked")
	contains(text, "Nameplate defaults: ShowAll=", "with the game's defaults")
	contains(text, "Game functions:", "game functions are checked")
	contains(text, "Game pictures:", "pictures are checked")
	local report = ns.CheckReport()
	contains(report, "1. Bags:", "the report lists things to try")
	contains(report, "11. Game Menu:", "the Game Menu step")
	contains(report, "12. Quick Bind:", "the Quick Bind step")
	contains(report, "13. Keybindings › Binds:", "the Binds step")
	contains(report, "14. Bar:", "all fourteen")
	contains(report, "Interact's Attack line:", "the step for Interact's Attack line")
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
