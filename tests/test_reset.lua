-- Reset (spec "Home, Your Buttons, All Actions, Reset", part F; UI/Reset.lua, UI/Confirm.lua).
--  1. A settings tab ends with Reset <Tab>, which counts the settings changed from their
--     default; each changed one has a gold dot before its name, the others none.
--  2. Cross on it lists each change, your value to the default, focus on Reset; Circle cancels
--     with nothing changed; Cross resets those and nothing else; the result line says how many.
--  3. Nothing changed: Cross says so, with no box.
--  4. Reset Everything (Profiles) asks with a hold: a press does nothing, letting go early does
--     nothing, holding until the ring fills resets every setting, this character's binds in
--     every spec, its rings and the layout, after saving Before Reset. My Account rings stay.
--  5. Copying Before Reset brings it all back: settings, binds in every spec, rings, layout.
--  6. Copy From Another Spec lists the buttons that change, from and to, before anything does.
--  7. The layout check at every size with the box up, a long list ("and n more") and the hold.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spells[20271] = { "Judgement", 135959 }
end

local SEAL, JUDGE = { kind = "spell", id = 20154 }, { kind = "spell", id = 20271 }

local function RowOf(page, text)
	for index, row in ipairs(page.rows) do
		if row.label == text then
			return index, row
		end
	end
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	MOCK.padState = { stickCount = 2, sticks = { { x = 0, y = 0, len = 0 }, { x = 0, y = 0, len = 0 } }, buttons = {} }

	-- 1. The Reset row and the gold dots.
	UI.Open("Interface", "Bar")
	local page = UI.CurrentPage()
	local resetIndex, reset = RowOf(page, "Reset Bar")
	check(reset, "the Bar tab ends with Reset Bar")
	equal(resetIndex, #page.rows, "as its last row")
	equal(reset.openLabel, "Reset", "Cross on it: Reset")
	equal(UI.RowValue(reset), "Nothing changed", "nothing changed yet: it says so")
	local _, size = RowOf(page, "Size")
	local _, empty = RowOf(page, "Show Empty Slots")
	local _, alerts = RowOf(page, "Spell Alerts")
	size.set(1.5)
	empty.set(not empty.default)
	UI.ShowPage(page)
	equal(UI.RowValue(reset), "2 changed \226\128\186", "two changed: it counts them")
	check(size.frame.changed:IsShown() and empty.frame.changed:IsShown(), "each changed setting has a gold dot")
	check(not alerts.frame.changed:IsShown(), "one at its default has none")
	check(not reset.frame.changed:IsShown(), "nor the Reset row")
	alerts.set(not alerts.default)
	UI.RefreshRow(alerts)
	check(alerts.frame.changed:IsShown(), "changing a row shows its dot at once")
	equal(UI.RowValue(reset), "3 changed \226\128\186", "and the Reset row counts it")
	alerts.set(alerts.default)
	UI.RefreshRow(alerts)
	check(not alerts.frame.changed:IsShown(), "back at its default: the dot goes")

	-- 2. The box: the changes listed; Circle cancels, Cross resets.
	ns.SetBind("LT", "left", "combat", SEAL)
	UI.Select(page, resetIndex)
	MOCK.Pad("PAD1")
	check(UI.ConfirmShown(), "Cross on Reset Bar opens the box")
	local box = UI.ConfirmFrame()
	equal(box.title:GetText(), "Reset Bar?", "titled for the tab")
	equal(box.lines[1].label:GetText(), "Size", "it lists the first change")
	local said = UI.RowValue(size)
	check(box.lines[1].from:GetText() == said and box.lines[1].to:GetText() ~= said and box.lines[1].to:GetText() ~= "", "from your value to its default")
	equal(box.lines[2].label:GetText(), "Show Empty Slots", "and the second")
	check(not box.lines[3].label:IsShown(), "and no more")
	equal(box.after:GetText(), "Nothing else changes.", "it says nothing else changes")
	equal(box.at, 2, "the focus starts on Reset")
	MOCK.Pad("PAD2")
	check(not UI.ConfirmShown(), "Circle cancels")
	equal(size.get(), 1.5, "and nothing changed")
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD1")
	check(not UI.ConfirmShown(), "Cross resets")
	equal(size.get(), size.default, "Size is back")
	equal(empty.get(), empty.default, "Show Empty Slots is back")
	equal(ns.GetBind("LT", "left").combat.id, 20154, "and nothing else changed: the binds stay")
	contains(page.result.text:GetText(), "2 settings are back", "the result line says how many")
	equal(UI.RowValue(reset), "Nothing changed", "the Reset row says nothing changed")
	check(not size.frame.changed:IsShown(), "the dots went")

	-- 3. Nothing changed: no box.
	MOCK.Pad("PAD1")
	check(not UI.ConfirmShown(), "nothing to reset: no box")
	contains(page.result.text:GetText(), "at its default", "it says so")

	-- Every settings tab with defaults has its Reset row; Profiles and docked pages don't need one.
	UI.Open("Keybindings", "Config")
	check(RowOf(UI.CurrentPage(), "Reset Config"), "Keybindings › Config ends with Reset Config")

	-- 4. Reset Everything.
	ns.SetBind("RT", "top", "combat", JUDGE)
	local current = ns.TalentGroup()
	local other = current == 1 and 2 or 1
	ns.char.binds[other] = { LT = { top = { combat = { kind = "spell", id = 20271 } } } }
	size.set(1.25)
	ns.char.rings.r1 = { name = "Mine", slices = { SEAL } }
	ns.db.accountRings.acct1 = { name = "Shared", slices = { JUDGE } }
	ns.db.layout.ringScale = 1.4
	UI.Open("Profiles")
	page = UI.CurrentPage()
	local everyIndex, every = RowOf(page, "Reset Everything")
	check(every, "Profiles has Reset Everything")
	UI.Select(page, everyIndex)
	MOCK.Pad("PAD1")
	check(UI.ConfirmShown(), "Cross asks first")
	box = UI.ConfirmFrame()
	equal(box.buttons[2].text:GetText(), "Hold to Reset Everything", "the yes button says to hold")
	check(box.holder:IsShown(), "with the hold ring beside its name")
	contains(box.hints:GetText(), "Hold to Reset", "the prompt says to hold")
	contains(box.text:GetText(), "every bind, in every spec, on this character", "the box lists what goes back")
	equal(box.at, 1, "the focus starts on Cancel")
	MOCK.Pad("PADDRIGHT")
	MOCK.padState.buttons[1] = true
	MOCK.Pad("PAD1")
	MOCK.Advance(0.3)
	check(UI.ConfirmShown(), "a short hold: still asking")
	MOCK.padState.buttons[1] = false
	MOCK.Advance(0.1)
	MOCK.Advance(2)
	check(UI.ConfirmShown(), "let go early: nothing happens")
	equal(ns.GetBind("RT", "top").combat.id, 20271, "nothing reset")
	MOCK.padState.buttons[1] = true
	MOCK.Pad("PAD1")
	for _ = 1, 30 do
		MOCK.Advance(0.05)
	end
	MOCK.padState.buttons[1] = false
	check(not UI.ConfirmShown(), "held until the ring fills: done")
	local saved = ns.db.profiles[ns.BEFORE_RESET]
	check(saved, "Before Reset was saved first")
	equal(saved and saved.binds.RT.top.combat.id, 20271, "with this spec's binds")
	equal(saved and saved.allBinds[other].LT.top.combat.id, 20271, "every spec's binds")
	check(saved and saved.settings and saved.settings["Interface › Bar › Size"] == 1.25, "and the settings changed")
	equal(ns.GetBind("RT", "top"), nil, "this spec's binds are gone")
	equal(ns.char.binds[other], nil, "and the other spec's")
	equal(size.get(), size.default, "every setting is back")
	equal(ns.char.rings.r1, nil, "this character's rings are gone")
	check(ns.db.accountRings.acct1, "My Account rings stay")
	equal(ns.db.layout.ringScale, 1, "the layout is as FamiliarPad came")
	contains(page.result.text:GetText(), "Before Reset", "the result line says how to bring it back")
	equal(RowOf(page, "Saved Profile") and select(2, RowOf(page, "Saved Profile")).get(), ns.BEFORE_RESET, "Saved Profile points at Before Reset")

	-- 5. Copying Before Reset brings it all back.
	UI.Select(page, RowOf(page, "Saved Profile"))
	MOCK.Pad("PAD1")
	check(UI.ConfirmShown(), "Copy lists what changes first")
	box = UI.ConfirmFrame()
	check(box.lines[1].label:IsShown(), "the buttons that come back")
	contains(box.after:GetText(), "every spec", "and says the rest comes back too")
	MOCK.Pad("PAD1")
	equal(ns.GetBind("RT", "top").combat.id, 20271, "this spec's binds are back")
	equal(ns.char.binds[other] and ns.char.binds[other].LT.top.combat.id, 20271, "the other spec's too")
	equal(size.get(), 1.25, "the settings too")
	check(ns.char.rings.r1, "the rings too")
	equal(ns.db.layout.ringScale, 1.4, "the layout too")

	-- 6. Copy From Another Spec lists the buttons that change.
	ns.char.binds[other] = { RT = { top = { combat = SEAL } } }
	UI.Open("Keybindings", "Config")
	page = UI.CurrentPage()
	local copyIndex, copy = RowOf(page, "Copy From Another Spec")
	copy.set(other)
	UI.Select(page, copyIndex)
	MOCK.Pad("PAD1")
	check(UI.ConfirmShown(), "Copy From Another Spec asks first")
	box = UI.ConfirmFrame()
	local listed = {}
	for _, line in ipairs(box.lines) do
		if line.from:IsShown() then
			table.insert(listed, line.from:GetText() .. " > " .. line.to:GetText())
		end
	end
	contains(table.concat(listed, "; "), "Judgement > Seal of Righteousness", "from and to, by name")
	contains(table.concat(listed, "; "), "Seal of Righteousness > Not Bound", "a button it empties says Not Bound")
	MOCK.Pad("PAD2")
	equal(ns.GetBind("RT", "top").combat.id, 20271, "Circle: nothing copied")

	-- 7. The layout at every size: a long list, the hold.
	local changes = {}
	for index = 1, 14 do
		table.insert(changes, { "{lt} + {rt} + {top} · Out of Combat", "Seal of the Exceptionally Long Spell " .. index, "Not Bound" })
	end
	for _, screen in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { screen[1], screen[2] }
		UI.FitToScreen()
		UI.Confirm("Reset Everything?", "Every setting, this character's binds in every spec, its rings, and where the bar and rings sit go back to how FamiliarPad came.\n\nFirst they are saved as the profile Before Reset.",
			"Reset Everything", function() end, { hold = true, changes = changes, after = "My Account rings stay: every character shares them." })
		box = UI.ConfirmFrame()
		equal(box.lines[11].label:GetText(), "and 4 more", ("past ten: how many more, at %dx%d"):format(screen[1], screen[2]))
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("the box at %dx%d: %s"):format(screen[1], screen[2], problem.text))
		end
		MOCK.Pad("PAD2")
		UI.Open("Profiles")
		page = UI.CurrentPage()
		UI.Select(page, (RowOf(page, "Reset Everything")))
		MOCK.Pad("PAD1")
		check(UI.ConfirmShown(), ("Reset Everything's box at %dx%d"):format(screen[1], screen[2]))
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Reset Everything at %dx%d: %s"):format(screen[1], screen[2], problem.text))
		end
		MOCK.Pad("PAD2")
	end
end
