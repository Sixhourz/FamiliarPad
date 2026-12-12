-- Profiles: Save As Profile keeps the one in use; Saved Profile + Copy puts a saved one in and Undo
-- puts back what was there; Reset To Default empties the spec's binds; a shared text reads
-- back the same, a damaged one is refused and never run; Import keeps it as a saved profile.
-- Help › Debug: the switch, Lines Kept, Clear Log, Copy Log's box; /fpad perf.

function BeforeLoad()
	MOCK.geometry = true
end

local function RowOf(page, text)
	for index, row in ipairs(page.rows) do
		if row.label == text then
			return index, row
		end
	end
end

function Run(ns)
	local UI = ns.UI
	local mortal = { kind = "spell", id = 12294 }
	local hearth = { kind = "item", id = 6948 }
	ns.SetBind("LT", "bottom", "combat", mortal)
	ns.SetBind("", "top", "idle", hearth)

	UI.Open("Profiles")
	local page = UI.CurrentPage()
	equal(page.section, "Profiles", "Profiles opens")
	local saveIndex = RowOf(page, "Save As Profile")
	UI.Select(page, saveIndex)
	MOCK.Pad("PAD1")
	local name = ns.ProfileName()
	check(ns.db.profiles[name], "Save As Profile keeps the profile in use under its name")
	equal(ns.db.profiles[name].binds.LT.bottom.combat.id, 12294, "with its binds")

	-- Change the binds, then copy the saved profile back in.
	ns.SetBind("LT", "bottom", "combat", hearth)
	ns.SetBind("RT", "left", "combat", mortal)
	local copyIndex, copy = RowOf(page, "Saved Profile")
	equal(copy.get(), name, "Saved Profile points at the saved profile")
	equal(copy.openLabel, "Copy", "Cross on it: Copy")
	equal(copy.clearLabel, "Delete", "Square on it: Delete")
	check(name:find(" · ", 1, true) and not name:find(" - ", 1, true), "one separator in profile names")
	UI.Select(page, copyIndex)
	MOCK.Pad("PAD1")
	check(UI.ConfirmShown(), "A first lists the buttons that change (spec part F)")
	equal(ns.GetBind("LT", "bottom").combat.id, 6948, "nothing changed yet")
	MOCK.Pad("PAD1")
	equal(ns.GetBind("LT", "bottom").combat.id, 12294, "A again copies it in")
	equal(ns.GetBind("RT", "left"), nil, "binds the saved profile hasn't are taken off")
	equal(ns.GetBind("", "top").idle.id, 6948, "Out of Combat actions too")

	-- Undo.
	check(ns.CanUndo(), "Undo is there after a copy")
	UI.Select(page, RowOf(page, "Undo"))
	MOCK.Pad("PAD1")
	equal(ns.GetBind("LT", "bottom").combat.id, 6948, "Undo puts back what was there")
	equal(ns.GetBind("RT", "left").combat.id, 12294, "all of it")

	-- Reset To Default, then Undo.
	equal(RowOf(page, "Reset To Default"), nil, "Reset To Default is under Keybindings › Config now (tests/test_keybindings.lua)")
	check(ns.ResetProfile(), "Reset To Default")
	equal(ns.GetBind("RT", "left"), nil, "it takes every bind off")
	ns.UndoProfile()
	equal(ns.GetBind("RT", "left").combat.id, 12294, "and Undo brings them back")

	-- In a fight: nothing changes.
	MOCK.combat = true
	check(not ns.CopyProfile(name), "no copying in a fight")
	MOCK.combat = false

	-- Sharing as text.
	local text = ns.ProfileText(ns.db.profiles[name])
	contains(text, "FamiliarPad1:", "the shared text starts with FamiliarPad1:")
	local back = ns.ReadProfileText(text)
	equal(back and back.binds.LT.bottom.combat.id, 12294, "and reads back the same")
	local odd = ns.ProfileText({ binds = {}, note = "a | pipe and ünïcode" })
	equal(ns.ReadProfileText(odd).note, "a | pipe and ünïcode", "any letters survive")
	local bad, why = ns.ReadProfileText(text:sub(1, #text - 5))
	check(bad == nil and why == "the text is damaged", "a cut-off text is refused")
	check(ns.ReadProfileText("return os.exit()") == nil, "text that isn't a profile is refused, never run")

	-- Copy To Clipboard shows the text, selected; Import keeps a pasted one.
	UI.Select(page, RowOf(page, "Copy To Clipboard"))
	MOCK.Pad("PAD1")
	local box = UI.TextBox()
	check(box:IsShown(), "Copy To Clipboard opens the text box")
	contains(box.edit:GetText(), "FamiliarPad1:", "with the profile's text")
	check(box.edit.highlighted, "selected, ready to copy")
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(box))) do
		check(false, "text box: " .. problem.text)
	end
	MOCK.Pad("PAD2")
	check(not box:IsShown(), "B closes it")
	UI.Select(page, RowOf(page, "Import"))
	MOCK.Pad("PAD1")
	box.edit:SetText(text)
	MOCK.Pad("PAD1")
	local imported = 0
	for saved in pairs(ns.db.profiles) do
		if saved:find("^Imported") then imported = imported + 1 end
	end
	equal(imported, 1, "Import keeps the pasted profile as a saved one")

	-- X deletes the saved profile picked, after asking in FamiliarPad's one dialog (group 6):
	-- Cancel first and lit, so A straight away keeps it.
	local function Count()
		local count = 0
		for _ in pairs(ns.db.profiles) do count = count + 1 end
		return count
	end
	local before = Count()
	UI.Select(page, RowOf(page, "Saved Profile"))
	MOCK.Pad("PAD3")
	check(UI.ConfirmShown(), "X asks first")
	equal(Count(), before, "nothing deleted yet")
	MOCK.Pad("PAD1")
	check(not UI.ConfirmShown(), "A on Cancel closes the box")
	equal(Count(), before, "and keeps the profile")
	MOCK.Pad("PAD3")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD1")
	equal(Count(), before - 1, "Right, then A on Delete: the saved profile is deleted")
	check(page.result:IsShown(), "and the result line says so")
	contains(page.result.text:GetText(), "Deleted the saved profile", "in words")
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
		check(false, "profiles: " .. problem.text)
	end

	-- Help › Debug.
	UI.Open("Help", "Debug")
	page = UI.CurrentPage()
	equal(page.tab, "Debug", "Help › Debug opens")
	UI.Select(page, RowOf(page, "Debug"))
	MOCK.Pad("PAD1")
	check(ns.DebugOn(), "A turns Debug on")
	equal(GetCVar("taintLog"), "1", "and the game's taint log")
	local _, kept = RowOf(page, "Lines Kept")
	UI.Select(page, RowOf(page, "Lines Kept"))
	MOCK.Pad("PADDLEFT")
	equal(ns.db.debug.max, 1000, "Lines Kept: 1,000")
	for _ = 1, 1100 do ns.Log("ui", "line") end
	equal(#ns.db.debug.lines, 1000, "the log keeps that many")
	UI.Select(page, RowOf(page, "Copy Log"))
	MOCK.Pad("PAD1")
	contains(UI.TextBox().edit:GetText(), "line", "Copy Log shows the log")
	MOCK.Pad("PAD2")
	UI.Select(page, RowOf(page, "Clear Log"))
	MOCK.Pad("PAD1")
	check(UI.ConfirmShown(), "Clear Log asks first")
	equal(#ns.db.debug.lines, 1000, "nothing cleared yet")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD1")
	equal(#ns.db.debug.lines, 0, "Clear Log on the box empties it")
	contains(page.result.text:GetText(), "Cleared", "and the result line says so")
	UI.Select(page, RowOf(page, "Binds"))
	MOCK.Pad("PAD1")
	equal(ns.db.debug.layers.bind, false, "What to record: Binds off")
	UI.Select(page, RowOf(page, "Debug"))
	MOCK.Pad("PAD1")
	equal(GetCVar("taintLog"), "0", "Debug off puts the taint log back")
	check(kept, "Lines Kept row")
	check(#ns.SpeedReport() >= 1, "/fpad perf answers")
end
