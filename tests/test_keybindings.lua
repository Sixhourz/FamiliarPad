-- Keybindings: two tabs, Binds and Config (UI/Pages/Keybindings.lua, UI/Pages/KeyConfig.lua).
-- Scope, promises and the in-game done test are at the top of UI/Pages/Keybindings.lua. Here:
--  1. Keybindings opens on Binds; its tabs are Binds and Config;
--  2. the list: Quick Bind first, Not on a button yet (open, the spells on no button), then a
--     section for General, each spec, Items, Macros, Special actions and Rings, with counts;
--  3. sections open and close with A; the list runs in two columns, D-pad Left / Right hop them;
--  4. a row shows its button, or Not Bound; Special actions is one section with its four
--     groups inside as headings that focus skips; the game's own buttons and FamiliarPad's
--     defaults show too; the prompt line names only what works (redesign group 2);
--  5. A on a row is Bind: Quick Bind opens with it in hand, the next button takes it, the
--     list comes back and shows it; X is Unbind, the game's own face action too;
--  6. the page passes the layout check at every size with the longest names;
--  7. Config: Hold Time, Out of Combat Buttons, Copy From Another Spec, Reset Keybindings;
--     the last two can be undone from an Undo row that shows under them while Undo works;
--     focus stays put; they are no longer on their old pages.

local LONG = "Seal of the Exceptionally Long Spell Name Crusader"

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spells[20271] = { "Judgement", 135959 }
	MOCK.spells[99999] = { LONG, 135961 }
	MOCK.spellbook = { { "General", 135000, { 20271 } }, { "Retribution", 135001, { 20154, 99999 } } }
end

local SEAL, JUDGE = { kind = "spell", id = 20154 }, { kind = "spell", id = 20271 }

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	ns.SetBind("LT", "left", "combat", SEAL)
	UI.Open("Keybindings", "Binds") -- (Your Buttons is first since 12 Dec: tests/test_yourbuttons.lua)
	local page = UI.CurrentPage()
	-- (Two columns, each a list: Find looks in the one with focus, then the other, and gives
	-- that one the focus.)
	local function Find(text, from)
		for _, side in ipairs({ page.side, 3 - page.side }) do
			local list = page.panes[side].list
			for index = side == page.side and from or 1, #list do
				if list[index].text == text then
					page.side = side
					return index
				end
			end
		end
	end
	local function OpenGroup(group)
		page.open["group:" .. group] = true
		page:Refresh()
	end
	local function At(text, from)
		page.at = assert(Find(text, from), "no row " .. text)
		page:OnPad("none") -- (redraws nothing: the next press does)
		return page.list[page.at]
	end
	local function Line()
		return page.lines[page.at - page.top + 1]
	end
	local function Names(side)
		local names = {}
		for _, entry in ipairs(page.panes[side or page.side].list) do
			table.insert(names, (entry.fold and "[" or "") .. entry.text .. (entry.fold and (" " .. entry.count .. "]") or ""))
		end
		return table.concat(names, ", ")
	end

	-- 1. The two tabs.
	equal(page.tab, "Binds", "Keybindings › Binds")
	local tabs = {}
	for _, each in ipairs(UI.pages) do
		if each.section == "Keybindings" and not each.hidden then
			table.insert(tabs, each.tab)
		end
	end
	equal(table.concat(tabs, ","), "Your Buttons,Binds,Config", "its tabs: Your Buttons, Binds and Config")
	check(page.quick and true or page.lines ~= nil, "the list is built")

	-- 2. The list as it opens.
	local specials = #ns.SpecialActions()
	equal(Names(1), ("Quick Bind, [Not on a button yet 2], Judgement, %s, [General 1], [Retribution 2]"):format(LONG),
		"the left column, Spellbook: Not on a button yet open, the spellbook's sections shut, with their counts")
	local groupNames = {}
	for _, group in ipairs(ns.SPECIAL_GROUPS) do
		local all, bound = 0, 0
		for _, entry in ipairs(ns.SpecialActions()) do
			if entry.group == group then
				all = all + 1
			end
		end
		if all > 0 then
			for _, entry in ipairs(page.panes[2].list) do
				if entry.fold == "group:" .. group then
					bound = tonumber(entry.count:match("^(%d+)"))
					check(entry.sub and entry.level == 1 and not entry.open, group .. ": a smaller section, one step in, shut at first")
				end
			end
			table.insert(groupNames, ("[%s %d of %d bound]"):format(group, bound, all))
		end
	end
	equal(Names(2), ("[Items 0], [Macros 0], [Special actions %d], %s, [Rings %d]"):format(specials, table.concat(groupNames, ", "), #(ns.RING_ORDER or {})),
		"the right column: Special actions open, its groups shut with how many are bound; Items, Macros, Rings shut")
	equal(page.side, 1, "the focus starts in the left column")
	equal(page.at, 1, "the first row is picked: Quick Bind (promise 6)")
	equal(page.name:GetText(), "Quick Bind", "the panel names it")
	local function HintText()
		local said = {}
		for _, hint in ipairs(UI.OrderHints(page.HintsFor(page, page.list[page.at]))) do
			table.insert(said, hint[2])
		end
		return table.concat(said, ", ")
	end
	equal(HintText(), "Close, Search, Section, Tab, Move, Quick Bind, Open, Back", "the prompt line on Quick Bind")
	contains(page.lines[1].count.raw or "", "{bottom}", "the Quick Bind row shows Cross's picture beside Start from a button")
	MOCK.Pad("PAD4")
	check(UI.QuickBind.IsOpen(), "Triangle opens Quick Bind (the author's pick, 10 Dec)")
	UI.QuickBind.Leave()
	check(UI.window:IsShown() and UI.CurrentPage() == page, "and leaving it comes back to Binds")
	MOCK.Pad("PADDUP")
	equal(page.list[page.at].text ~= "Quick Bind" and page.at, #page.list, "Up on the first row wraps to the last")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	contains(page.name:GetText(), "Not on a button yet", "Down: the section, named in the panel")
	equal(HintText(), "Close, Search, Section, Tab, Move, Quick Bind, Hide, Back", "on an open section A says Hide, not Close")
	-- Up and Down held repeat and speed up (group 2's long list); the pad is asked.
	local padHeld, from = UI.PadHeld, page.at
	UI.PadHeld = function() return true end
	UI.StartRepeat("down", "PADDDOWN")
	UI.RepeatTick(0.3)
	equal(page.at, from, "held Down: nothing more before 0.4 s")
	UI.RepeatTick(0.15)
	equal(page.at, from + 1, "then it repeats")
	UI.RepeatTick(0.1)
	equal(page.at, from + 2, "every 0.1 s")
	UI.PadHeld = function() return false end
	UI.RepeatTick(0.5)
	equal(page.at, from + 2, "let go: it stops")
	UI.PadHeld = padHeld
	page.at = from
	page:OnPad("none")

	-- 3. Opening and closing.
	MOCK.Pad("PAD1")
	check(not Find("Judgement"), "A on an open section closes it")
	MOCK.Pad("PAD1")
	check(Find("Judgement"), "and A again opens it")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	equal(page.list[page.at].text, LONG, "D-pad down moves along the rows")
	local short = page.at
	MOCK.Pad("PADDLEFT")
	check(page.side == 1 and page.at == short, "D-pad left from the left column: nothing moves")
	MOCK.Pad("PADDRIGHT")
	equal(page.side, 2, "D-pad right: the right column")
	equal(page.at, math.min(short, #page.list), "the row at the same height, or its last")
	MOCK.Pad("PADDRIGHT")
	equal(page.side, 2, "right again from the right column: nothing")
	MOCK.Pad("PADDLEFT")
	check(page.side == 1 and page.at == short, "and left: back where it was")

	-- 4. A row's button.
	At("Retribution")
	MOCK.Pad("PAD1")
	local seal = At("Seal of Righteousness")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDDOWN")
	equal(page.list[page.at].text, "Seal of Righteousness", "the spell's row under its spec")
	equal(HintText(), "Close, Search, Section, Tab, Move, Quick Bind, " .. UI.UNBIND .. ", Bind, Back", "a row on a button: Unbind and Bind")
	contains(Line().count:GetText(), "trigger-lt", "shows the button it is on: LT held")
	contains(Line().count:GetText(), "buttonx", "and X")
	contains(page.where:GetText(), "In Combat", "the panel says which of the button's actions it is")
	equal(seal.level, 1, "set in under its section")
	MOCK.Pad("PADDDOWN")
	equal(page.list[page.at].text, LONG, "the next row")
	contains(Line().count:GetText(), "Not Bound", "a spell on no button says Not Bound")
	equal(HintText(), "Close, Search, Section, Tab, Move, Quick Bind, Bind, Back", "on no button: no Unbind")
	At("Retribution")
	MOCK.Pad("PAD1")
	-- Special actions: one section, its groups inside as sections, shut at first (the author, 11 Dec).
	local special = At("Special actions")
	equal(page.side, 2, "Special actions is in the right column")
	check(special.open, "and open at first")
	local everyday = At("Everyday")
	MOCK.Pad("PAD1")
	check(page.list[page.at + 1] and page.list[page.at + 1].group == "Everyday", "A on a group opens it: its actions under it")
	equal(HintText(), "Close, Search, Section, Tab, Move, Quick Bind, Hide, Back", "on an open group A says Hide")
	check(everyday.sub, "drawn as a section in a section")
	OpenGroup("Targeting")
	-- Two columns, each a list of its own with its own view (the author, 11 Dec; board G8Binds).
	equal(#page.panes[1].lines + #page.panes[2].lines, 26, "13 rows in view in each column")
	local _, _, _, x1, y1 = page.panes[1].lines[1]:GetPoint()
	local _, _, _, x2, y2 = page.panes[2].lines[1]:GetPoint()
	check(x2 > x1 + 400 and y2 == y1, "the right column's first row is level with the left's")
	-- Fill the right column past its view (Everyday and Targeting open).
	check(#page.panes[2].list > 13, "set up: the right column has more rows than fit (" .. #page.panes[2].list .. ")")
	page.side = 2
	page.at = #page.list
	page:Refresh()
	equal(page.top, #page.list - 12, "the right view at its foot")
	contains(page.rowCount:GetText(), ("Rows %d to %d of %d"):format(#page.list - 12, #page.list, #page.list), "its own count under it")
	check(page.rowCount:IsShown() and not page.scroll, "and no scroll bar")
	check(not page.panes[1].rowCount:IsShown(), "the left column fits: no count under it, its rows from the top")
	MOCK.Pad("PADDDOWN")
	check(page.side == 2 and page.at == 1, "Down from the foot wraps to the top of the same column, never into the other")
	equal(page.top, 1, "its view goes with it")
	page.at = #page.list
	page:Refresh()
	local leftTop = page.panes[1].top
	MOCK.Pad("PADDLEFT")
	equal(page.side, 1, "Left: the left column")
	equal(page.panes[1].top, leftTop, "its view does not move")
	equal(page.panes[2].top, #page.panes[2].list - 12, "and the right view stays at its foot")
	equal(page.at, math.min(page.top + 12, #page.list), "on the row at the same height, or its last when shorter")
	MOCK.Pad("PADDRIGHT")
	equal(page.side, 2, "Right: back")
	equal(page.top, #page.list - 12, "the right view where it was")
	equal(page.at, #page.list - 12 + math.min(12, #page.panes[1].list - 1), "on the row at the height it came from")
	-- One focus: the other column's rows are drawn unlit.
	for _, line in ipairs(page.panes[3 - page.side].lines) do
		check(not (line:IsShown() and line.edge:IsShown()), "no lit row in the other column")
	end
	local jump = At("Jump")
	equal(jump.level, 1, "a group's actions are set in once")
	special = Find("Special actions")
	page.at = special
	MOCK.Pad("PADDDOWN")
	equal(page.list[page.at].text, "Everyday", "Down from Special actions: its first group")
	At("Jump")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDDOWN")
	contains(Line().count:GetText(), "buttona", "Jump shows the game's own A while that is unchanged")
	At("Target Nearest Enemy")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDDOWN")
	contains(Line().count:GetText(), "trigger-rb", "Target Nearest Enemy shows RB: FamiliarPad's default targeting")
	check(ns.CombatAction("", "rb") ~= nil, "set up: RB has FamiliarPad's default")
	MOCK.Pad("PAD3")
	equal(ns.DefaultAction("", "rb"), nil, "X takes a default off its button too (the author, 9 Dec: \"I can't unbind them\")")
	contains(page.result.text:GetText(), "is off its button", "and the panel says so")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDDOWN")
	contains(Line().count:GetText(), "Not Bound", "its row says Not Bound")
	ns.DefaultOff("", "rb", false)
	-- The game's own action on a face button comes off too (the author, 10 Dec: Back couldn't).
	At("Jump")
	MOCK.Pad("PAD3")
	contains(page.result.text:GetText(), "Jump is off its button", "X on Jump, on the game's own A: off it")
	equal(UI.Bar.Shows("", "bottom"), nil, "and A shows nothing")
	ns.SetGameFaceOff("bottom", false)

	-- 6. Layout, with everything open and the longest name picked.
	At(LONG)
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		for _, pick in ipairs({ LONG, "Special actions", "Target Nearest Enemy" }) do
			At(pick)
			MOCK.Pad("PADDUP")
			MOCK.Pad("PADDDOWN")
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("Binds at %dx%d, %s picked: %s"):format(size[1], size[2], pick, problem.text))
			end
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	UI.FitToScreen()
	UI.ShowPage(page)

	-- 5. Bind from a row, and Unbind.
	At(LONG)
	MOCK.Pad("PAD1")
	check(UI.QuickBind.IsOpen() and not UI.window:IsShown(), "A on a row: the window closes and Quick Bind opens")
	check(UI.QuickBind.State().carry and UI.QuickBind.State().carry.action.id == 99999, "with that action in hand")
	MOCK.Triggers(true, false)
	MOCK.Advance(0.1)
	MOCK.Flush()
	MOCK.Pad("PAD2")
	MOCK.Triggers(false, false)
	MOCK.Advance(0.1) -- (Quick Bind leaves once every button is up)
	MOCK.Flush()
	local slot = MOCK.actions[ns.CrossbarSlot("LT", "right")]
	equal(slot and slot[2], 99999, "LT + B takes it")
	check(not UI.QuickBind.IsOpen() and UI.window:IsShown() and UI.CurrentPage() == page, "and the list is back")
	local loose = page.list[assert(Find("Not on a button yet"))]
	equal(loose.count, 1, "the spell has left Not on a button yet")
	At("Retribution")
	MOCK.Pad("PAD1")
	At(LONG, Find("Retribution"))
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDDOWN")
	contains(Line().count:GetText(), "buttonb", "its row under its spec shows the new button")
	MOCK.Pad("PAD3")
	equal(MOCK.actions[ns.CrossbarSlot("LT", "right")], nil, "X: Unbind takes it off its button")
	equal(page.list[assert(Find("Not on a button yet"))].count, 2, "and it is back under Not on a button yet")
	contains(page.result.text:GetText(), "is off its button", "the panel says so")
	-- The game's own Back on B can be unbound from its row too (the author, 10 Dec), and is then on no button.
	do
		local BACK = { kind = "command", name = "BACK" }
		contains(ns.WhereBound(BACK, "right"), "{right} (game)", "set up: Back is on the game's B")
		equal(ns.UnbindAction(BACK, nil, "right"), 1, "Unbind on Back takes it off B")
		check(ns.GameFaceOff("right"), "saved as B's off")
		equal(ns.WhereBound(BACK, "right"), "Not Bound", "and its row says Not Bound")
		ns.SetGameFaceOff("right", false)
		contains(ns.WhereBound(BACK, "right"), "{right} (game)", "put back: on B again")
		-- Put on another button, it moves there: B is left with nothing (the author, 11 Dec).
		ns.SetBind("LT", "up", "combat", BACK)
		equal(ns.UnbindAction(BACK, { layer = "LT", spot = "up", which = "combat" }), 1, "Back put on LT + Up: it comes off B")
		check(ns.GameFaceOff("right"), "B's game Back is off")
		contains(ns.WhereBound(BACK, "right"), "{lt} + {up}", "its row says where it is now")
		check(not ns.WhereBound(BACK, "right"):find("%(game%)"), "and not B any more")
		equal(ns.UnbindAction(BACK, { layer = "", spot = "right", which = "combat" }), 1, "put back on B itself: off LT + Up")
		ns.SetBind("", "right", "combat", nil)
		ns.SetGameFaceOff("right", false)
		contains(ns.WhereBound(BACK, "right"), "{right} (game)", "and B is the game's Back again")
	end
	-- In a fight neither changes anything.
	MOCK.combat = true
	At("Seal of Righteousness", Find("Retribution"))
	MOCK.Pad("PAD3")
	equal(MOCK.actions[ns.CrossbarSlot("LT", "left")][2], 20154, "X in a fight: nothing changes")
	MOCK.Pad("PAD1")
	check(not UI.QuickBind.IsOpen(), "nor does Bind open")
	MOCK.combat = false

	-- 7. Config.
	MOCK.Pad("PADRTRIGGER")
	local config = UI.CurrentPage()
	equal(config.tab, "Config", "RT: the Config tab")
	local rows, at = {}, {}
	for index, row in ipairs(config.rows) do
		rows[row.label] = row
		rows[index] = row.label
		at[row.label] = index
	end
	equal(table.concat(rows, ", "), "Hold Time, Hold Timer, Hold Timer Delay, Crosshair Hold Ring Size, Out of Combat Buttons, {menu} Opens FamiliarPad's Main Menu, {menu} Goes Back First, Double Tap {lt}, Double Tap {rt}, Double Tap Speed, Copy From Another Spec, Reset Keybindings, Undo", "its eleven settings, and the Undo row")
	-- Double Tap (Core/DoubleTap.lua, tests/test_doubletap.lua): both Off, Fast.
	equal(UI.RowValue(rows["Double Tap Speed"]), "Fast", "Double Tap Speed starts Fast")
	check(not rows["Double Tap {lt}"].get() and not rows["Double Tap {rt}"].get(), "both Double Tap switches start Off")
	rows["Double Tap {lt}"].set(true)
	check(ns.DoubleTapOn("LT") and not ns.DoubleTapOn("RT"), "Double Tap {lt} On: only LT's")
	rows["Double Tap {lt}"].set(false)
	check(not ns.DoubleTapOn(), "Off again")
	local RESET = at["Reset Keybindings"]
	check(not UI.RowShown(rows["Undo"]), "Undo shows only while there is something to undo")
	rows["Hold Time"].set(4)
	equal(ns.db.holdTicks, 4, "Hold Time sets how long a Hold is")
	rows["Hold Time"].set(3)
	-- Out of Combat Buttons.
	ns.SetBind("LT", "left", "idle", JUDGE)
	local button = _G["FamiliarPadButton" .. ns.SPOT.left.index]
	check(button:GetAttribute("l-idle-type") ~= nil, "a button with an Out of Combat action uses it")
	rows["Out of Combat Buttons"].set(false)
	equal(button:GetAttribute("l-idle-type"), nil, "Out of Combat Buttons off: no button uses its Out of Combat action")
	check(ns.GetBind("LT", "left").idle ~= nil, "which stays saved")
	equal(UI.Bar.Shows("LT", "left").shows and UI.Bar.Shows("LT", "left").shows.id or UI.Bar.Shows("LT", "left").id, 20154, "and the bar shows the In Combat action")
	rows["Out of Combat Buttons"].set(true)
	check(button:GetAttribute("l-idle-type") ~= nil, "on again: it is used again")
	ns.SetBind("LT", "left", "idle", nil)
	-- Copy From Another Spec.
	local copy = rows["Copy From Another Spec"]
	equal(UI.RowValue(copy), "No Other Spec Yet", "no other spec has buttons: it says so")
	copy.open()
	equal(MOCK.actions[ns.CrossbarSlot("LT", "left")][2], 20154, "and A changes nothing")
	ns.char.binds[2] = { LT = { top = { combat = { kind = "spell", id = 20271 } } }, [""] = { l3 = { combat = { kind = "command", name = "JUMP" } } } }
	UI.ShowPage(config)
	equal(UI.RowValue(copy), ns.SpecName(2), "another spec with buttons is offered by its name")
	copy.open()
	equal(MOCK.actions[ns.CrossbarSlot("LT", "top")] and MOCK.actions[ns.CrossbarSlot("LT", "top")][2], 20271, "A: this spec has that spec's buttons")
	equal(MOCK.actions[ns.CrossbarSlot("LT", "left")], nil, "in place of what was here")
	equal(ns.GetBind("", "l3").combat.name, "JUMP", "the buttons off the bar too")
	check(ns.char.binds[2].LT.top ~= nil, "the other spec keeps its own")
	check(ns.CanUndo() and UI.RowShown(rows["Undo"]), "and it can be undone: the Undo row shows")
	ns.UndoProfile()
	equal(MOCK.actions[ns.CrossbarSlot("LT", "left")][2], 20154, "Undo puts back what was there")
	equal(ns.GetBind("", "l3"), nil, "all of it")
	-- Reset Keybindings, then Undo, with the pad (promise 6 of group 2).
	UI.ShowPage(config)
	UI.Select(config, RESET)
	local function ConfigHints()
		local said = {}
		for _, hint in ipairs(UI.OrderHints(UI.RowHints(config, config.rows[config.selected]))) do
			table.insert(said, hint[2])
		end
		return table.concat(said, ", ")
	end
	equal(ConfigHints(), "Close, Search, Section, Tab, Reset, Back", "the prompt line names Reset")
	MOCK.Pad("PAD1")
	equal(MOCK.actions[ns.CrossbarSlot("LT", "left")], nil, "A: Reset Keybindings takes every bind off this spec, with no question")
	equal(config.selected, RESET, "focus stays on Reset Keybindings, so a second A doesn't undo")
	check(config.result:IsShown(), "the result line says what happened")
	check(UI.RowShown(rows["Undo"]) and rows["Undo"].frame:IsShown(), "the Undo row shows under it")
	contains(UI.RowValue(rows["Undo"]), "left", "with the time left")
	MOCK.Pad("PADDDOWN")
	equal(config.selected, RESET + 1, "Undo is one Down away")
	equal(ConfigHints(), "Close, Search, Section, Tab, Undo, Back", "A says Undo")
	MOCK.Pad("PAD1")
	equal(MOCK.actions[ns.CrossbarSlot("LT", "left")][2], 20154, "A on Undo puts them back")
	check(not UI.RowShown(rows["Undo"]) and not rows["Undo"].frame:IsShown(), "and the row goes")
	equal(config.selected, RESET, "focus back on Reset Keybindings")
	-- Undo ends: after 10 minutes, in another spec, or once the game restarts.
	ns.ResetProfile()
	MOCK.now = MOCK.now + 601
	check(not ns.CanUndo(), "Undo ends after 10 minutes")
	ns.char.undo.at = MOCK.now + 50
	check(not ns.CanUndo(), "and after the game restarts (the clock went back)")
	ns.char.undo.at, ns.char.undo.group = MOCK.now, 99
	check(not ns.CanUndo(), "and in another spec")
	ns.char.undo.group = ns.TalentGroup()
	ns.UndoProfile()
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(config)
		for index = 1, #config.rows do
			UI.Select(config, index)
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("Config at %dx%d, row %d: %s"):format(size[1], size[2], index, problem.text))
			end
		end
	end
	-- They are no longer where they were.
	local function Labels(section, tab)
		UI.Open(section, tab)
		local labels = {}
		for _, row in ipairs(UI.CurrentPage().rows) do
			labels[row.label] = true
		end
		return labels
	end
	check(not Labels("Camera and feel", "Your Controller")["Hold Time"], "Hold Time has left Your Controller")
	local profiles = Labels("Profiles", "Profiles")
	check(not profiles["Reset To Default"] and profiles["Undo"], "Reset To Default has left Profiles; Undo stays")
	check(Labels("Targeting", "Game's Targeting")["Auto Loot"], "Auto Loot is under Targeting")
	local sections = {}
	for _, section in ipairs(UI.SECTIONS) do
		sections[section] = true
	end
	check(not sections["Special actions"], "the window has no Special actions section: they are in the Binds list")
end
