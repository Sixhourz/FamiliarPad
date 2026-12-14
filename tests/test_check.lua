-- /fpad check: the automatic part finds what the game has (functions, pictures, nameplate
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
	contains(text, "The game's bag: ContainerFrameCombinedBags; NineSlice yes, Bg yes, TitleContainer yes, CountContainer yes, gamepadFooter yes; its placing (UpdateContainerFrameAnchors) yes; FamiliarPad's Look On",
		"the parts of the game's bag FamiliarPad dresses are checked")
	check(not ns.CheckReport():find("{%l+}"), "and the report leaves no token")
	contains(text, "Blocked actions since login or /reload: 0", "a clean log: none")
	check(text:find("Button attributes as written: (%d+) of %1\n") ~= nil and not text:find("Button attributes as written: 0 of 0"),
		"what the press buttons' writer kept is what they hold (Core/Press.lua)")
	contains(text, "A parent's Show and Hide run the children's OnShow and OnHide: parent OnHide, child OnHide, parent OnShow, child OnShow",
		"the line that shows whether, and in what order, a parent's Show and Hide reach its children")
	contains(text, "Forms: ", "a Forms line: the form bar, the stance bar, both override settings and the bar page")
	contains(text, "Stance Bar Override ", "(with the game's Stance Bar Override)")
	-- (the author's run, 11 Dec 9:28 PM: 22 FORBIDDEN lines and the check said 0.)
	local kept = ns.db.debug.lines
	ns.db.debug.lines = { " 125.097 taint   FORBIDDEN SetPreferredGamepadInteractTarget() (Goldwright)",
		" 176.333 taint   FORBIDDEN RunBinding() (Goldwright)", " 200.000 taint   BLOCKED CastSpellByName() (FamiliarPad)" }
	local refused = {}
	for _, line in ipairs(ns.CheckGame()) do
		if line.text:find("Blocked actions", 1, true) then
			refused = line
		end
	end
	equal(refused.text, "Blocked actions since login or /reload: 3 (the game blames: Goldwright 2, FamiliarPad 1)", "FORBIDDEN counts as BLOCKED does, with whom the game blames")
	check(refused.ok == false, "and it is not OK")
	-- (the author's 11:40 PM check: 49 from the session before the reload. Only this session counts.)
	ns.db.debug.lines = { "  46.900 taint   FORBIDDEN RunBinding() (TradeSkillMaster)",
		"  47.100 taint   FORBIDDEN RunBinding() (TradeSkillMaster)", "  51.000 ui      close",
		"   1.392 bind    13 buttons taken from the game (login)", "  20.000 check   started",
		"  21.000 taint   BLOCKED CastSpellByName() (Goldwright)" }
	refused = {}
	for _, line in ipairs(ns.CheckGame()) do
		if line.text:find("Blocked actions", 1, true) then
			refused = line
		end
	end
	equal(refused.text, "Blocked actions since login or /reload: 1 (the game blames: Goldwright 1)", "a session before the reload doesn't count")
	ns.db.debug.lines = { "   1.000 bind    login", "   5.000 ui      open" }
	for _, line in ipairs(ns.CheckGame()) do
		if line.text:find("Blocked actions", 1, true) then
			refused = line
		end
	end
	equal(refused.text, "Blocked actions since login or /reload: 0", "nothing in this session")
	ns.db.debug.lines = kept
	contains(text, "Nameplate settings:", "nameplate settings are checked")
	contains(text, "Nameplate defaults: ShowAll=", "with the game's defaults")
	contains(text, "Game functions:", "game functions are checked")
	contains(text, "Game pictures:", "pictures are checked")
	local report = ns.CheckReport()
	contains(report, "1. Bags:", "the report lists things to try")
	contains(report, "11. Game Menu:", "the Game Menu step")
	contains(report, "12. Quick Bind:", "the Quick Bind step")
	contains(report, "13. Keybindings › All Actions:", "the All Actions step")
	contains(report, "14. Bar:", "all fourteen")
	contains(report, "Interact's Attack line:", "the step for Interact's Attack line")
	local kept = 0
	for _, line in ipairs(ns.db.debug.lines) do
		if line:find(" check ") then kept = kept + 1 end
	end
	check(kept >= 5, "the results go into the log with Debug off")
	SlashCmdList.FAMILIARPAD("check")
	local box = UI.TextBox()
	check(box:IsShown(), "/fpad check shows the report in the box")
	-- (As read-only lines, not one long text in the copy box: the box drew none of the report in
	-- The author's game, 8 to 11 Dec.)
	check(box.list and box.list:IsShown(), "as lines the D-pad moves")
	check(not box.edit:GetParent():IsShown(), "not in the copy box")
	equal(box.list.rows[1]:GetText(), "FamiliarPad check", "the first line on top")
	local all = table.concat(box.list.all, "\n")
	contains(all, "should read 808080", "every line of the report is there, the swatches' too")
	local longest = 0
	for _, line in ipairs(box.list.all) do
		longest = math.max(longest, #line)
	end
	check(longest <= UI.LINE_MAX, ("no line longer than %d letters (longest %d)"):format(UI.LINE_MAX, longest))
	local plain = 0
	for line in report:gmatch("[^\n]+") do
		if #line <= UI.LINE_MAX then
			plain = plain + 1
			check(all:find(line, 1, true) ~= nil, "kept whole: " .. line:sub(1, 40))
		end
	end
	check(plain > 10, "the short lines are kept whole")
	-- A long list breaks into one item a line under its heading.
	local broken = UI.BreakLines("NO  Game pictures: 2 of 40 there, missing: " .. string.rep("some-atlas-name, ", 20) .. "last-one")
	equal(broken[1], "NO  Game pictures: 2 of 40 there, missing:", "the heading on its own line")
	equal(broken[#broken], "        last-one", "then each item on its own line")
	-- The D-pad moves it.
	local first = box.list.top
	box:GetScript("OnGamePadButtonDown")(box, "PADDDOWN")
	equal(box.list.top, first + 1, "D-pad Down: one line on")
	box:GetScript("OnGamePadButtonDown")(box, "PADDUP")
	equal(box.list.top, first, "D-pad Up: back")
	-- The colour swatches above the text (GAME_FACTS "Colours"): black, grey, white, then
	-- FamiliarPad's own as set, each with its value under it, and the game's own yellow text.
	local strip = box.swatches
	check(strip and strip:IsShown(), "the check's box shows the colour swatches")
	local swatches = ns.CheckSwatches()
	check(#swatches == 8, "eight swatches: black, grey, white and five of FamiliarPad's")
	equal(UI.SwatchHex(swatches[2][2]), "808080", "the grey is exactly half")
	equal(UI.SwatchHex(swatches[4][2]), "f0b44c", "Focus is the gold as set")
	contains(strip.cells[4].label:GetText(), "Focus", "each swatch is named")
	contains(strip.cells[4].label:GetText(), "f0b44c", "with its set value")
	equal(strip.game:GetText(), "Game yellow", "and the game's own yellow text at the end")
	MOCK.ResolveLayout()
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(box))) do
		check(false, "check box: " .. problem.text)
	end
	UI.ShowText("Debug log", "x")
	check(not strip:IsShown(), "the swatches show only with the check")
	MOCK.EnterCombat()
	contains(ns.CheckReport(), "not checked (in a fight)", "in a fight the snippet part waits")
	MOCK.LeaveCombat()
end
