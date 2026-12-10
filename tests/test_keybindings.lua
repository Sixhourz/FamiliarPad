-- Keybindings: two tabs, Binds and Config (UI/Pages/Keybindings.lua, UI/Pages/KeyConfig.lua).
-- Scope, promises and the in-game done test are at the top of UI/Pages/Keybindings.lua. Here:
--  1. Keybindings opens on Binds; its tabs are Binds and Config;
--  2. the list: Not on a button yet (open, the spells on no button), then a section for
--     General, each spec, Items, Macros, Special actions and Rings, each with its count;
--  3. sections open and close with A and the D-pad; left on a row goes to its section;
--  4. a row shows its button, or Not Bound; Special actions is one section with its four
--     groups inside; the game's own buttons and Padline's defaults show too;
--  5. A on a row is Bind: Quick Bind opens with it in hand, the next button takes it, the
--     list comes back and shows it; X is Unbind, and never takes a default off;
--  6. the page passes the layout check at every size with the longest names;
--  7. Config: Hold Time, Out of Combat Buttons, Copy From Another Spec, Reset To Default;
--     the last two can be undone; they are no longer on their old pages.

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
	UI.Open("Keybindings")
	local page = UI.CurrentPage()
	local function Find(text, from)
		for index = from or 1, #page.list do
			if page.list[index].text == text then
				return index
			end
		end
	end
	local function At(text, from)
		page.at = assert(Find(text, from), "no row " .. text)
		page:OnPad("none") -- (redraws nothing: the next press does)
		return page.list[page.at]
	end
	local function Line()
		return page.lines[page.at - page.top + 1]
	end
	local function Names()
		local names = {}
		for _, entry in ipairs(page.list) do
			table.insert(names, (entry.fold and "[" or "") .. entry.text .. (entry.fold and (" " .. entry.count .. "]") or ""))
		end
		return table.concat(names, ", ")
	end

	-- 1. The two tabs.
	equal(page.tab, "Binds", "Keybindings opens on Binds")
	local tabs = {}
	for _, each in ipairs(UI.pages) do
		if each.section == "Keybindings" and not each.hidden then
			table.insert(tabs, each.tab)
		end
	end
	equal(table.concat(tabs, ","), "Binds,Config", "its tabs: Binds and Config")
	check(page.quick and true or page.lines ~= nil, "the list is built")

	-- 2. The list as it opens.
	local specials = #ns.SpecialActions()
	equal(Names(), ("[Not on a button yet 2], Judgement, %s, [General 1], [Retribution 2], [Items 0], [Macros 0], [Special actions %d], [Rings %d]")
		:format(LONG, specials, #(ns.RING_ORDER or {})), "Not on a button yet is open, the rest are closed sections with their counts")
	equal(page.at, 1, "the first row is picked")
	contains(page.name:GetText(), "Not on a button yet", "the panel names the row picked")

	-- 3. Opening and closing.
	MOCK.Pad("PAD1")
	check(not Find("Judgement"), "A on an open section closes it")
	MOCK.Pad("PAD1")
	check(Find("Judgement"), "and A again opens it")
	MOCK.Pad("PADDLEFT")
	check(not Find("Judgement"), "D-pad left closes it")
	MOCK.Pad("PADDRIGHT")
	check(Find("Judgement"), "D-pad right opens it")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	equal(page.list[page.at].text, LONG, "D-pad down moves along the rows")
	MOCK.Pad("PADDLEFT")
	equal(page.list[page.at].fold, "unbound", "D-pad left on a row goes to its section")

	-- 4. A row's button.
	At("Retribution")
	MOCK.Pad("PAD1")
	local seal = At("Seal of Righteousness")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDDOWN")
	equal(page.list[page.at].text, "Seal of Righteousness", "the spell's row under its spec")
	contains(Line().count:GetText(), "trigger-lt", "shows the button it is on: LT held")
	contains(Line().count:GetText(), "buttonx", "and X")
	contains(page.where:GetText(), "In Combat", "the panel says which of the button's actions it is")
	equal(seal.level, 1, "set in under its section")
	MOCK.Pad("PADDDOWN")
	equal(page.list[page.at].text, LONG, "the next row")
	contains(Line().count:GetText(), "Not Bound", "a spell on no button says Not Bound")
	At("Retribution")
	MOCK.Pad("PAD1")
	-- Special actions: one section, its groups inside.
	At("Special actions")
	MOCK.Pad("PAD1")
	local inside = {}
	for index = page.at + 1, page.at + #ns.SPECIAL_GROUPS do
		local entry = page.list[index]
		table.insert(inside, entry.fold and entry.level == 1 and entry.text or "?")
	end
	equal(table.concat(inside, ","), table.concat(ns.SPECIAL_GROUPS, ","), "Special actions opens to its four groups, each a section inside")
	check(not Find("Jump"), "which are closed")
	At("Everyday")
	MOCK.Pad("PAD1")
	local jump = At("Jump")
	equal(jump.level, 2, "a group's actions are set in twice")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDDOWN")
	contains(Line().count:GetText(), "buttona", "Jump shows the game's own A while that is unchanged")
	At("Targeting")
	MOCK.Pad("PAD1")
	At("Target Nearest Enemy")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDDOWN")
	contains(Line().count:GetText(), "trigger-rb", "Target Nearest Enemy shows RB: Padline's default targeting")
	check(ns.CombatAction("", "rb") ~= nil, "set up: RB has Padline's default")
	MOCK.Pad("PAD3")
	equal(ns.DefaultAction("", "rb"), nil, "X takes a default off its button too (the author, 9 Dec: \"I can't unbind them\")")
	contains(page.how:GetText(), "is off its button", "and the panel says so")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDDOWN")
	contains(Line().count:GetText(), "Not Bound", "its row says Not Bound")
	ns.DefaultOff("", "rb", false)
	-- The game's own action on a face button stays: it changes when something else goes there.
	At("Jump")
	MOCK.Pad("PAD3")
	contains(page.how:GetText(), "game's own", "X on Jump, on the game's own A: the panel says why nothing changed")
	check(UI.Bar.Shows("", "bottom") ~= nil, "and A keeps it")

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
	contains(page.how:GetText(), "is off its button", "the panel says so")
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
	local rows = {}
	for index, row in ipairs(config.rows) do
		rows[row.label] = row
		rows[index] = row.label
	end
	equal(table.concat(rows, ", "), "Hold Time, Out of Combat Buttons, Copy From Another Spec, Reset To Default", "its four settings")
	rows["Hold Time"].set(4)
	equal(ns.db.holdTicks, 4, "Hold Time sets how long a Hold is")
	rows["Hold Time"].set(3)
	-- Out of Combat Buttons.
	ns.SetBind("LT", "left", "idle", JUDGE)
	local button = _G["PadlineButton" .. ns.SPOT.left.index]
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
	check(ns.CanUndo(), "and it can be undone")
	ns.UndoProfile()
	equal(MOCK.actions[ns.CrossbarSlot("LT", "left")][2], 20154, "Undo puts back what was there")
	equal(ns.GetBind("", "l3"), nil, "all of it")
	-- Reset To Default.
	rows["Reset To Default"].open()
	equal(MOCK.actions[ns.CrossbarSlot("LT", "left")], nil, "Reset To Default takes every bind off this spec")
	check(ns.CanUndo(), "and can be undone")
	ns.UndoProfile()
	equal(MOCK.actions[ns.CrossbarSlot("LT", "left")][2], 20154, "Undo puts them back")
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
