-- Keybindings › All Actions (spec "Home, Your Buttons, All Actions, Reset", part D; scope,
-- promises and the in-game done test at the top of UI/Pages/AllActions.lua). Here:
--  1. Keybindings' tabs are Your Buttons, All Actions and Config; the tab row, in order: Not on a
--     Button, General, each spec, Items, Macros, Special actions, Rings; it opens on Not on a
--     Button while spells are on no button;
--  2. the D-pad alone reaches the tab row (Up from the grid's first row, Left / Right along it,
--     Down back), the line over it says so; L2 / R2 change the window's tab (the rule 10 exception);
--  3. a cell shows its button's pictures, or is dimmed and says Not on a button; the prompt line
--     names Unbind only on one on a button;
--  4. {left} Unbind: off its one button; on several, a choice list asks which, or Every Button;
--     FamiliarPad's default targeting and the game's own face action come off too;
--  5. {bottom}: Quick Bind with the action in hand; a button takes it; the page is back and shows
--     it; {top} Quick Bind from any cell; in a fight nothing changes;
--  6. the layout check at every size, with the longest names, the tab row focused too.

local LONG = "Seal of the Exceptionally Long Spell Name Crusader"

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spells[20271] = { "Judgement", 135959 }
	MOCK.spells[99999] = { LONG, 135961 }
	MOCK.spellbook = { { "General", 135000, { 20271 } }, { "Retribution", 135001, { 20154, 99999 } } }
end

local SEAL = { kind = "spell", id = 20154 }

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	ns.SetBind("LT", "left", "combat", SEAL)
	UI.Open("Keybindings", "All Actions")
	local page = UI.CurrentPage()
	local function Names(list)
		local names = {}
		for _, each in ipairs(list) do
			table.insert(names, each.name or each.text)
		end
		return table.concat(names, ",")
	end
	local function Cell()
		local item = page.items:ItemAt(page.at)
		return item
	end
	local function At(text, tab)
		assert(page:Find(text, tab), "no cell " .. text)
		page:Show()
		return page.list[page.at]
	end
	local function HintText()
		local said = {}
		for _, hint in ipairs(UI.OrderHints(page.HintsFor(page, page.list[page.at]))) do
			table.insert(said, hint[2])
		end
		return table.concat(said, ", ")
	end

	-- 1. Tabs and the tab row.
	equal(page.tab, "All Actions", "Keybindings › All Actions")
	local tabs = {}
	for _, each in ipairs(UI.pages) do
		if each.section == "Keybindings" and not each.hidden then
			table.insert(tabs, each.tab)
		end
	end
	equal(table.concat(tabs, ","), "Your Buttons,All Actions,Config", "Keybindings' tabs")
	equal(Names(page.tabList), "Not on a Button,General,Retribution,Items,Macros,Special actions,Rings",
		"the tab row: Not on a Button, General, each spec, Items, Macros, Special actions, Rings")
	equal(page.tabIndex, 1, "it opens on Not on a Button while spells are on no button")
	equal(Names(page.list), "Judgement," .. LONG, "the spells on no button")
	contains(page.strip.prev.raw or page.strip.prev:GetText(), "Onto the tabs", "the line over the tab row says the D-pad reaches it")
	check(not page.strip.next:IsShown(), "and has no {rt} picture: L2 / R2 are the window's tabs here")
	check(page.strip.buttons[1].on and page.strip.buttons[1]:IsShown(), "Not on a Button lit in the tab row")
	contains(Cell().line:GetText(), "Not on a button", "an unbound cell says so")
	check(Cell().icon:IsDesaturated(), "and is dimmed")
	equal(HintText(), "Close, Search, Section, Tab, Move, Quick Bind, Bind, Back", "on no button: no Unbind")
	equal(page.name:GetText(), "Judgement", "the panel names the cell with focus")

	-- 2. The D-pad onto the tab row and back.
	MOCK.Pad("PADDRIGHT")
	equal(page.at, 2, "D-pad Right: the next cell")
	MOCK.Pad("PADDLEFT")
	equal(page.at, 1, "Left: back")
	check(not page.strip.focused, "not yet on the tab row")
	MOCK.Pad("PADDUP")
	check(page.strip.focused, "Up from the first row: onto the tab row")
	contains(page.strip.prev.raw or page.strip.prev:GetText(), "Back", "the line over it says how back")
	check(not Cell().picked:IsShown(), "no cell lit while the tab row has the D-pad")
	equal(HintText(), "Close, Search, Section, Tab, Move, Quick Bind, Back", "the prompt line on the tab row")
	MOCK.Pad("PADDRIGHT")
	equal(page.tabList[page.tabIndex].name, "General", "Right: General")
	equal(Names(page.list), "Judgement", "its spells show")
	equal(page.name:GetText(), "General", "the panel names the tab")
	MOCK.Pad("PADDRIGHT")
	equal(page.tabList[page.tabIndex].name, "Retribution", "Right: Retribution")
	MOCK.Pad("PADDDOWN")
	check(not page.strip.focused and page.at == 1, "Down: back to the grid, its first cell")
	equal(page.list[page.at].text, "Seal of Righteousness", "Seal first in Retribution")
	-- L2 / R2: the window's tabs.
	MOCK.Pad("PADRTRIGGER")
	equal(UI.CurrentPage().tab, "Config", "R2: the Config tab, not a tab of the row")
	MOCK.Pad("PADLTRIGGER")
	equal(UI.CurrentPage(), page, "L2: back on All Actions")
	equal(page.tabList[page.tabIndex].name, "Retribution", "the tab row where it was")
	MOCK.Pad("PADLTRIGGER")
	equal(UI.CurrentPage().tab, "Your Buttons", "L2 again: Your Buttons")
	UI.ShowPage(page)

	-- 3. A bound cell.
	At("Seal of Righteousness", "Retribution")
	contains(Cell().line:GetText(), "trigger-lt", "Seal shows its button: LT held")
	contains(Cell().line:GetText(), "buttonx", "and X")
	check(not Cell().icon:IsDesaturated(), "not dimmed")
	equal(HintText(), "Close, Search, Section, Tab, Move, Quick Bind, " .. UI.UNBIND .. ", Bind, Back", "on a button: Unbind and Bind")
	contains(page.where:GetText(), "In Combat", "the panel says which of the button's actions it is")

	-- 4. Unbind: one button.
	MOCK.Pad("PAD3")
	equal(MOCK.actions[ns.CrossbarSlot("LT", "left")], nil, "Square: off its button")
	contains(page.result.text:GetText(), "is off its button", "the panel says so")
	contains(Cell().line:GetText(), "Not on a button", "the cell says Not on a button")
	equal(#page.tabList[1].entries, 3, "and it is under Not on a Button")
	-- Several buttons: a choice list.
	ns.SetBind("LT", "left", "combat", SEAL)
	ns.SetBind("RT", "top", "combat", SEAL)
	At("Seal of Righteousness", "Retribution")
	MOCK.Pad("PAD3")
	check(UI.ChoiceListShown(), "on two buttons Square opens a choice list")
	check(MOCK.actions[ns.CrossbarSlot("LT", "left")] and MOCK.actions[ns.CrossbarSlot("RT", "top")], "nothing off yet")
	equal(UI.ChoiceListAt()[2]:find("^Off ") and true, true, "its first choice: off one button")
	MOCK.Pad("PAD1")
	check(not UI.ChoiceListShown(), "Cross picks")
	local left, top = MOCK.actions[ns.CrossbarSlot("LT", "left")], MOCK.actions[ns.CrossbarSlot("RT", "top")]
	check((left == nil) ~= (top == nil), "off that one button only")
	contains(page.result.text:GetText(), "is off its button", "the panel says so")
	ns.SetBind("LT", "left", "combat", SEAL)
	At("Seal of Righteousness", "Retribution")
	MOCK.Pad("PAD3")
	MOCK.Pad("PADDUP") -- (Up from the first wraps to the last)
	equal(UI.ChoiceListAt()[2], "Off Every Button", "the last choice: every button")
	MOCK.Pad("PAD1")
	check(not MOCK.actions[ns.CrossbarSlot("LT", "left")] and not MOCK.actions[ns.CrossbarSlot("RT", "top")], "off both")
	contains(page.result.text:GetText(), "is off 2 buttons", "the panel says how many")
	ns.SetBind("LT", "left", "combat", SEAL)
	ns.SetBind("RT", "top", "combat", SEAL)
	At("Seal of Righteousness", "Retribution")
	MOCK.Pad("PAD3")
	MOCK.Pad("PAD2")
	check(not UI.ChoiceListShown() and MOCK.actions[ns.CrossbarSlot("LT", "left")] and MOCK.actions[ns.CrossbarSlot("RT", "top")], "Circle: nothing changes")
	ns.SetBind("RT", "top", "combat", nil)
	-- (Off every button: straight off, or from the list's last choice when on several.)
	local function OffEvery()
		MOCK.Pad("PAD3")
		if UI.ChoiceListShown() then
			MOCK.Pad("PADDUP")
			MOCK.Pad("PAD1")
		end
	end
	-- FamiliarPad's default targeting and the game's own Jump.
	At("Target Nearest Enemy", "Special actions")
	contains(Cell().line:GetText(), "trigger-rb", "Target Nearest Enemy shows RB: FamiliarPad's default")
	OffEvery()
	equal(ns.DefaultAction("", "rb"), nil, "Square takes a default off its button too")
	contains(Cell().line:GetText(), "Not on a button", "and it says Not on a button")
	ns.DefaultOff("", "rb", false)
	At("Jump", "Special actions")
	contains(Cell().line:GetText(), "buttona", "Jump shows the game's own A")
	OffEvery()
	contains(page.result.text:GetText(), "Jump is off", "Square on Jump: off the game's A")
	equal(UI.Bar.Shows("", "bottom"), nil, "and A shows nothing")
	ns.SetGameFaceOff("bottom", false)

	-- 6. Layout, with the longest name, the tab row focused, and Special actions' many cells.
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		for _, pick in ipairs({ { LONG, "Retribution" }, { "Target Nearest Enemy", "Special actions" }, { "tab row" } }) do
			if pick[1] == "tab row" then
				page.at = 1
				page:Show()
				MOCK.Pad("PADDUP")
			else
				At(pick[1], pick[2])
			end
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("All Actions at %dx%d, %s: %s"):format(size[1], size[2], pick[1], problem.text))
			end
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	UI.FitToScreen()
	UI.ShowPage(page)

	-- 5. Bind from a cell.
	At(LONG, "Retribution")
	MOCK.Pad("PAD1")
	check(UI.QuickBind.IsOpen() and not UI.window:IsShown(), "Cross: the window closes and Quick Bind opens")
	check(UI.QuickBind.State().carry and UI.QuickBind.State().carry.action.id == 99999, "with that action in hand")
	MOCK.Triggers(true, false)
	MOCK.Advance(0.1)
	MOCK.Flush()
	MOCK.Pad("PAD2")
	MOCK.Triggers(false, false)
	MOCK.Advance(0.1)
	MOCK.Flush()
	local slot = MOCK.actions[ns.CrossbarSlot("LT", "right")]
	equal(slot and slot[2], 99999, "LT + B takes it")
	check(not UI.QuickBind.IsOpen() and UI.window:IsShown() and UI.CurrentPage() == page, "and All Actions is back")
	equal(page.list[page.at] and page.list[page.at].text, LONG, "on the same cell")
	contains(Cell().line:GetText(), "buttonb", "which shows the new button")
	-- Triangle: Quick Bind from any cell.
	MOCK.Pad("PAD4")
	check(UI.QuickBind.IsOpen(), "Triangle opens Quick Bind (the author's pick, 10 Dec)")
	UI.QuickBind.Leave()
	check(UI.window:IsShown() and UI.CurrentPage() == page, "and leaving it comes back here")
	-- In a fight nothing changes.
	MOCK.combat = true
	At("Seal of Righteousness", "Retribution")
	MOCK.Pad("PAD3")
	equal(MOCK.actions[ns.CrossbarSlot("LT", "left")][2], 20154, "Square in a fight: nothing changes")
	contains(page.result.text:GetText(), "waits for the fight", "and the panel says why")
	MOCK.Pad("PAD1")
	check(not UI.QuickBind.IsOpen(), "nor does Bind open")
	MOCK.combat = false
end
