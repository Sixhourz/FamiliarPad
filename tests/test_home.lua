-- Home (spec "Home, Your Buttons, All Actions, Reset", part B).
--  1. Home is the first section on the rail, and the first open after a login or reload shows it;
--     a later open goes back to the last place.
--  2. The hero: FamiliarPad, the version, the controller's name and picture, Ready; the first
--     problem in Ready's place when a check fails (Gamepad setting off, no controller, another
--     controller add-on on).
--  3. Three cards and See Everything New: the D-pad moves and wraps, {bottom} opens each.
--  4. What's New: the short list, New until Home has been seen at this version.
--  5. Another controller add-on: a line on Home's checks, and in chat once per account.
--  6. The layout check at every size.

function BeforeLoad()
	MOCK.geometry = true
	C_GamePad.GetActiveDeviceID = function() return 1 end
	C_GamePad.GetDeviceRawState = function() return { name = "DualSense Wireless Controller" } end
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	ns.db.hints.hidden = true -- (Home's What's New and Next rows: tests/test_hints.lua; here the cards)
	for _, step in ipairs(ns.NEXT_STEPS) do
		ns.char.nextSeen[step.key] = true
	end
	MOCK.Fire("PLAYER_ENTERING_WORLD", true, false)
	-- 1.
	equal(UI.SECTIONS[1], "Home", "Home is the first section")
	equal(UI.SECTION_ICONS.Home, ns.MENU_ICONS.familiarpad, "with FamiliarPad's own picture")
	SlashCmdList.FAMILIARPAD("")
	local page = UI.CurrentPage()
	equal(page.section, "Home", "the first open shows Home")
	equal(page, UI.HomePage, "Home's page")
	UI.ShowSection("Rings")
	UI.Toggle()
	check(not UI.window:IsShown(), "closed")
	SlashCmdList.FAMILIARPAD("")
	equal(UI.CurrentPage().section, "Rings", "a later open goes back to the last place")
	UI.ShowSection("Home")
	page = UI.CurrentPage()

	-- 2.
	equal(page.word:GetText(), "FamiliarPad", "the hero names FamiliarPad")
	contains(page.meta:GetText(), "Version 0.8.0", "the version")
	contains(page.meta:GetText(), "DualSense Wireless Controller", "the controller's name")
	check(page.picture:IsShown(), "the controller's picture")
	equal(page.status:GetText(), "Ready", "Ready")
	MOCK.padEnabled = false
	page:Show()
	equal(page.status:GetText(), "Gamepad setting off", "the first problem in Ready's place")
	MOCK.padEnabled = nil
	MOCK.loadedAddOns.ControllerForever = true
	page:Show()
	equal(page.status:GetText(), "Controller Forever is on too", "another controller add-on")
	local warned
	for _, line in ipairs(page.checks) do
		if line:IsShown() and line.text:GetText():find("Controller Forever", 1, true) then
			warned = line
		end
	end
	check(warned and not warned.ok, "Checks lists it with a warning")
	equal(warned and warned.mark.atlas, "services-icon-warning", "the game's warning mark")
	-- 5.
	MOCK.ClearPrinted()
	ns.TellOtherPads()
	contains(MOCK.Printed(), "Controller Forever is also on", "said in chat once")
	MOCK.ClearPrinted()
	ns.TellOtherPads()
	equal(MOCK.Printed(), "", "and not again")
	MOCK.loadedAddOns.ControllerForever = nil
	page:Show()
	equal(page.status:GetText(), "Ready", "Ready again")
	equal(page.checks[1].mark.atlas, "common-icon-checkmark", "a check that passes has the game's tick")

	-- 3.
	equal(page.at, 1, "the focus starts on Quick Bind")
	check(page.cards[1].edge:IsShown(), "lit")
	MOCK.Pad("PADDRIGHT")
	equal(page.at, 2, "Right: Rings")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PADDRIGHT")
	equal(page.at, 4, "then See Everything New")
	MOCK.Pad("PADDRIGHT")
	equal(page.at, 1, "and round to the first")
	MOCK.Pad("PADDLEFT")
	equal(page.at, 4, "Left wraps too")
	MOCK.Pad("PAD1")
	local box = UI.TextBox()
	check(box and box:IsShown(), "See Everything New opens the whole list")
	MOCK.Pad("PAD2")
	check(not box:IsShown(), "Circle closes it")
	UI.ShowSection("Home")
	page.at = 2
	page:Show()
	MOCK.Pad("PAD1")
	equal(UI.CurrentPage().section, "Rings", "Rings opens the Rings section")
	UI.ShowSection("Home")
	local entered
	local enter = UI.EditMode.Enter
	UI.EditMode.Enter = function() entered = true end
	page.at = 3
	page:Show()
	MOCK.Pad("PAD1")
	check(entered, "FamiliarPad Edit Mode opens Edit Mode")
	UI.EditMode.Enter = enter
	local quick
	local qEnter = UI.QuickBind.Enter
	UI.QuickBind.Enter = function() quick = true end
	UI.Open("Home")
	page.at = 1
	page:Show()
	MOCK.Pad("PAD1")
	check(quick, "Quick Bind opens Quick Bind")
	UI.QuickBind.Enter = qEnter
	-- (the mouse: a click on a card opens it)
	UI.Open("Home")
	page.cards[2]:Click("LeftButton")
	equal(UI.CurrentPage().section, "Rings", "a click on the Rings card opens Rings")

	-- 4.
	ns.db.seenVersion = nil
	UI.Open("Home")
	check(page.newTag:IsShown(), "New shows the first time at this version")
	page:Show()
	check(not page.newTag:IsShown(), "and not after")
	contains(page.newsHead:GetText(), "0.8.0", "What's New names the version")
	contains(page.news:GetText(), ns.WHATS_NEW_SHORT[1], "the short list")

	-- 6.
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		MOCK.loadedAddOns.ConsolePort = true -- (the longest the checks get)
		UI.ShowPage(page)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Home at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
end
