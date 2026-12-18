-- Keybindings › Config (UI/Pages/KeyConfig.lua). The other tabs: tests/test_yourbuttons.lua and
-- tests/test_allactions.lua. Here:
--  1. Keybindings' tabs are Your Buttons, All Actions and Config;
--  7. Config: Hold Time, Out of Combat Buttons, Copy From Another Spec, Reset Keybindings;
--     the last two can be undone from an Undo row that shows under them while Undo works;
--     focus stays put; they are no longer on their old pages.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spells[20271] = { "Judgement", 135959 }
	MOCK.spellbook = { { "General", 135000, { 20271 } }, { "Retribution", 135001, { 20154 } } }
end

local SEAL, JUDGE = { kind = "spell", id = 20154 }, { kind = "spell", id = 20271 }

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	ns.SetBind("LT", "left", "combat", SEAL)
	UI.Open("Keybindings", "All Actions")
	local page = UI.CurrentPage()
	-- 1. The tabs.
	local tabs = {}
	for _, each in ipairs(UI.pages) do
		if each.section == "Keybindings" and not each.hidden then
			table.insert(tabs, each.tab)
		end
	end
	equal(table.concat(tabs, ","), "Your Buttons,All Actions,Config", "its tabs: Your Buttons, All Actions and Config")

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
	equal(table.concat(rows, ", "), "Hold Time, Hold Timer, Hold Timer Delay, Crosshair Hold Ring Size, Out of Combat Buttons, {menu} Opens FamiliarPad's Main Menu, {menu} Goes Back First, Spellbook Opens Quick Bind, Flyouts Open as Rings, Double Tap {lt}, Double Tap {rt}, Double Tap Speed, Hold {l3} + {r3} to Open, Motion and Sound, Character Specific Keybindings, Copy From Another Spec, Reset Keybindings, Undo, Reset Config", "its sixteen settings, the Undo row, and Reset Config")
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
	check(UI.ConfirmShown(), "A first lists the buttons that change (spec part F)")
	equal(MOCK.actions[ns.CrossbarSlot("LT", "left")][2], 20154, "nothing changed yet")
	MOCK.Pad("PAD1")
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
	check(Labels("Targeting", "Targeting Options")["Auto Loot"], "Auto Loot is under Targeting")
	local sections = {}
	for _, section in ipairs(UI.SECTIONS) do
		sections[section] = true
	end
	check(not sections["Special actions"], "the window has no Special actions section: they are in All Actions")
end
