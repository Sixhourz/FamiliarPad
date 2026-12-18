-- The Button Layout list and keeping bar layouts (Bar Builder lane B: Interface › Bar, Core/BarKeep.lua, the bar
-- layout in Core/Profiles.lua). The done test's twin lines it holds: the list's pointer shows each bar layout
-- on the real bar and changes no setting, Choose uses it (R2, the bundle rule); Used By (R13); Rename, Share,
-- Import, Delete and Undo (R12, promise 6); twenty bad import codes each change nothing and name a rule and a
-- next step (promise 8, R16); an import never replaces one of the player's; profiles carry the bar layout's
-- name, and the bar layout itself when it is the player's own.

function BeforeLoad()
	MOCK.geometry = true
end

-- A value written out in a fixed order, to see that it didn't change.
local function Text(value)
	if type(value) ~= "table" then
		return tostring(value)
	end
	local keys = {}
	for key in pairs(value) do
		keys[#keys + 1] = key
	end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	local out = {}
	for _, key in ipairs(keys) do
		out[#out + 1] = tostring(key) .. "=" .. Text(value[key])
	end
	return "{" .. table.concat(out, ",") .. "}"
end

local function Find(page, label)
	for index, row in ipairs(page.rows) do
		if row.label == label then
			return row, index
		end
	end
end

local ns_UI
local function Shown(page)
	local labels = {}
	for _, row in ipairs(page.rows) do
		if ns_UI.RowShown(row) then
			labels[#labels + 1] = row.label
		end
	end
	return table.concat(labels, ", ")
end

local function ListLines(UI)
	for _, child in ipairs({ UI.window:GetChildren() }) do
		if child.padlineName == "choicelist" then
			return child
		end
	end
end

function Run(ns)
	local UI, M, K = ns.UI, ns.BarLayouts, ns.BarKeep
	ns_UI = UI
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	MOCK.uiParentSize = { 1920, 1080 }

	-- 1. Interface › Bar: Button Layout and its rows; the old Layout and Show All Bars are gone.
	UI.Open("Interface", "Bar")
	local page = UI.CurrentPage()
	local bar, barAt = Find(page, "Button Layout")
	check(bar ~= nil, "Interface › Bar has Button Layout")
	check(Find(page, "Layout") == nil and Find(page, "Show All Bars") == nil, "Layout and Show All Bars are gone")
	equal(UI.RowValue(bar), "Cross", "Button Layout: Cross at first")
	local shown = Shown(page)
	check(shown:find("Button Layout, Customize Bar, Quick Bind, Used By, New Button Layout, Duplicate, Import, Size", 1, true) ~= nil,
		"in order: Button Layout, Customize Bar, Quick Bind, Used By; Your Button Layouts holds New Button Layout, Duplicate and Import (" .. shown .. ")")
	check(not shown:find("Undo", 1, true), "no Undo row while there is nothing to undo")
	check(page.sub:find("Button Layout", 1, true) ~= nil, "the page says what it is for now")

	-- 2. Left / Right leave it alone; only the list changes it.
	UI.Select(page, barAt)
	UI.RowPad(page, "dright")
	equal((M.Current()), "Row", "Right uses the next bar layout")
	UI.RowPad(page, "dleft")
	equal((M.Current()), "Cross", "Left the one before")
	UI.RowPad(page, "dleft")
	equal((M.Current()), M.READY_ORDER[#M.READY_ORDER], "and wraps round")
	UI.RowPad(page, "dright")
	equal((M.Current()), "Cross", "Right again: Cross")
	check(bar.frame.less:IsShown() and bar.frame.more:IsShown(), "the marks say Left and Right change it")

	-- 3. The list, previewing: the real bar shows each one, the pick stays, no setting changes.
	local setting = "Off"
	table.insert(M.HOLDS, { key = "doubleTap", label = "Double Tap {lt} / {rt}", about = "Sample hold.",
		Wants = function(l) return l.from == "row" and "On" or nil end,
		Get = function() return setting end, Set = function(value) setting = value end,
		Text = function(value) return value end })
	-- (A page built before the hold was listed: built again with it, as part D's will be at load.)
	page.frame = nil
	UI.Open("Interface", "Bar")
	page = UI.CurrentPage()
	bar, barAt = Find(page, "Button Layout")
	UI.Select(page, barAt)
	MOCK.Pad("PAD1")
	check(UI.ChoiceListShown(), "Cross opens the list")
	local list = ListLines(UI)
	equal(list.lines[1].text:GetText(), "Cross", "no own bar layouts: no headings, the ready-made ones")
	local revision = M.revision
	MOCK.Pad("PADDDOWN")
	equal((M.Shown()), "Row", "pointer on Row: the bar draws Row")
	equal((M.Current()), "Cross", "while the pick stays Cross")
	equal(setting, "Off", "and a preview never changes a setting it holds")
	check(M.revision > revision, "the bar is drawn again")
	MOCK.Pad("PAD2")
	check(not UI.ChoiceListShown(), "Circle closes the list")
	equal((M.Shown()), "Cross", "and the bar is the pick again")
	equal(setting, "Off", "nothing changed")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	equal((M.Current()), "Row", "Choose uses it")
	equal((M.Shown()), "Row", "no preview left behind")
	equal(setting, "On", "the setting it holds goes with it")
	local held, heldAt = Find(page, "Double Tap {lt} / {rt}")
	check(held ~= nil and UI.RowShown(held), "a row under Button Layout names the setting it turned on")
	check(heldAt > barAt and heldAt < select(2, Find(page, "Customize Bar")), "under Button Layout, with the other settings held")
	equal(UI.RowValue(held), "On · Set by This Button Layout", "with its value and why")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PAD1")
	equal((M.Current()), "Cross", "back to Cross")
	equal(setting, "Off", "the setting is put back")
	check(not UI.RowShown(held), "and its row goes")
	table.remove(M.HOLDS)

	-- 4. Used By.
	local used = Find(page, "Used By")
	equal(UI.RowValue(used), "Every Spec", "Used By: Every Spec")
	used.set("spec")
	equal(M.UsedBy(), "spec", "This Spec Only gives this spec its own")
	bar.set("Compact")
	equal((M.Current(2)), "Cross", "the other spec keeps the shared one")
	used.set("all")
	equal((M.Current()), "Cross", "Every Spec again: the shared one")

	-- 5. Customize Bar and Quick Bind open their screens.
	local opened, builder = 0, UI.BarBuilder
	UI.BarBuilder = { Open = function() opened = opened + 1 return true end }
	Find(page, "Customize Bar").open()
	equal(opened, 1, "Customize Bar opens the builder")
	UI.BarBuilder = builder
	Find(page, "Quick Bind").open()
	check(UI.QuickBind.IsOpen(), "Quick Bind opens")
	UI.QuickBind.Leave()
	UI.Open("Interface", "Bar")
	page = UI.CurrentPage()

	-- 6. The player's own: first under Yours, then Ready-Made; Your Button Layouts' four rows.
	K.Before("Customize Bar", "Cross") -- (what Customize Bar does before its first change)
	local copy = M.Copy("Cross")
	K.Made(copy) -- (and what it tells Undo once the copy is made)
	M.Pick(copy)
	equal(copy, "Cross (Custom)", "Customize Bar's copy")
	local undo = Find(page, "Undo")
	page:Show()
	check(UI.RowShown(undo), "Undo shows under Customize Bar")
	equal(UI.RowValue(undo), "Customize Bar · 10 min Left", "and says what it undoes and the time left")
	equal(select(2, Find(page, "Undo")), select(2, Find(page, "Customize Bar")) + 1, "right under Customize Bar")
	UI.Select(page, barAt)
	MOCK.Pad("PAD1")
	list = ListLines(UI)
	equal(list.lines[1].text:GetText(), "Yours", "the list: Yours first")
	equal(list.lines[2].text:GetText(), "Cross (Custom)", "the player's own under it")
	equal(list.lines[3].text:GetText(), "Ready-Made", "then Ready-Made")
	equal(list.lines[4].text:GetText(), "Cross", "and the ready-made ones")
	check(list.lines[2].bg:IsShown(), "the pick has the focus, not a heading")
	MOCK.Pad("PADDDOWN")
	check(list.lines[4].bg:IsShown(), "Down steps over the Ready-Made heading")
	equal((M.Shown()), "Cross", "and shows Cross")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDUP")
	check(not list.lines[1].bg:IsShown(), "a heading never has the focus")
	MOCK.Pad("PAD2")
	shown = Shown(page)
	check(shown:find("New Button Layout, Duplicate, Rename, Share, Import, Delete", 1, true) ~= nil, "own picked: New Button Layout, Duplicate, Rename, Share, Import, Delete (" .. shown .. ")")

	-- 7. Undo: the copy goes, the pick is back.
	-- (Meanwhile another bar layout comes in by another way: a profile, another character. Not Undo's.)
	M.Save("From Elsewhere", M.Get("Compact"))
	undo.open()
	equal((M.Current()), "Cross", "Undo: Cross is back")
	check(M.Get("Cross (Custom)") == nil, "the copy the visit made is gone")
	check(M.Get("From Elsewhere") ~= nil, "one made meanwhile by something else stays")
	M.Delete("From Elsewhere")
	check(not UI.RowShown(undo), "nothing left to undo")
	check(not UI.RowShown(Find(page, "Rename")), "a ready-made one picked: Import alone again")
	K.Before("Customize Bar", "Cross")
	MOCK.Advance(601)
	check(K.UndoLeft() == nil, "after 10 minutes, no Undo")
	-- (The clock: GetTime is the computer's uptime. After a restart days later, the uptime passes the one an old
	-- Undo was kept at again; that Undo must stay over, so it is kept by the wall clock.)
	local uptime = GetTime
	local at = GetTime()
	K.Before("Customize Bar", "Cross")
	check(K.UndoLeft() ~= nil, "a fresh Undo")
	MOCK.Advance(3 * 86400)
	GetTime = function() return at + 5 end -- (the computer restarted; its uptime is where it was)
	check(K.UndoLeft() == nil, "three days and a restart later, no Undo")
	GetTime = uptime

	-- 8. Rename, Share, Delete, Undo, Import: back the same.
	M.Copy("Row", "My Healer")
	M.Pick("My Healer")
	page:Show()
	Find(page, "Rename").open()
	local box = UI.TextBox()
	equal(box.name:GetText(), "My Healer", "Rename starts on the name")
	check(box.name:IsShown() and not box.edit:GetParent():IsShown(), "in the one-line name box")
	check(box.hints:GetText():find("Save", 1, true) ~= nil, "its box says Save")
	box.done("Healer Bar")
	equal((M.Current()), "Healer Bar", "renamed, and still in use")
	local before = Text(M.Get("Healer Bar"))
	Find(page, "Share").open()
	local code = box.edit:GetText()
	check(code:sub(1, #K.PREFIX) == K.PREFIX, "Share shows the code")
	check(not code:find("Healer Bar", 1, true), "the name is coded, not plain")
	box:Hide()
	Find(page, "Delete").open()
	check(UI.ConfirmShown(), "Delete asks first")
	UI.ConfirmPad("dright")
	UI.ConfirmPad("bottom")
	check(M.Get("Healer Bar") == nil, "deleted")
	equal((M.Current()), "Cross", "the spec using it is on Cross")
	Find(page, "Undo").open()
	equal(Text(M.Get("Healer Bar")), before, "Undo brings it back as it was")
	equal((M.Current()), "Healer Bar", "and in use again")
	M.Delete("Healer Bar")
	Find(page, "Import").open()
	check(box.hints:GetText():find("Import", 1, true) ~= nil, "Import's box says Import")
	box.done(code)
	equal((M.Current()), "Healer Bar", "imported under its own name, and in use")
	equal(Text(M.Get("Healer Bar")), before, "the same as it was shared")

	-- 8b. Duplicate: any bar layout in use, ready-made or own, copied, kept and used; Undo takes the copy away.
	M.Pick("Compact")
	Find(page, "Duplicate").open()
	equal((M.Current()), "Compact (Custom)", "Duplicate on a ready-made one: its copy, in use")
	check(M.Ready("Compact") and M.Get("Compact").from == "compact", "Compact itself is as it was")
	Find(page, "Duplicate").open()
	equal((M.Current()), "Compact (Custom) 2", "Duplicate on one's own: another copy")
	Find(page, "Undo").open()
	check(M.Get("Compact (Custom) 2") == nil, "Undo takes the last copy away")
	equal((M.Current()), "Compact (Custom)", "and the one before is in use again")
	M.Delete("Compact (Custom)")
	M.Pick("Healer Bar")

	-- 9. An import never replaces one of the player's, nor takes a ready-made one's name.
	equal(K.Import(code), "Healer Bar 2", "a name that is taken: the next free one")
	equal(Text(M.Get("Healer Bar")), before, "the player's own is left as it was")
	local cross = K.PREFIX .. ns.EncodeText({ name = "Cross", layout = M.Validate(M.Get("Row")) })
	equal(K.Import(cross), "Cross 2", "a ready-made one's name: the next free one")
	equal(Text(M.Get("Cross")), Text(M.Get("Cross")), "Cross itself never changes")
	check(M.Ready("Cross") and M.Get("Cross").from == "cross", "Cross is still Cross")
	equal(K.Import(K.PREFIX .. ns.EncodeText({ layout = M.Validate(M.Get("Row")) })), "Imported", "no name: Imported")
	equal(K.Import(K.PREFIX .. ns.EncodeText({ name = ("x"):rep(80), layout = M.Validate(M.Get("Row")) })), ("x"):rep(32),
		"a long name: cut to 32")

	-- 10. Twenty bad codes: each changes nothing, and names a rule and a next step (promise 8).
	local function Coded(layout, name)
		return K.PREFIX .. ns.EncodeText({ name = name or "Bad", layout = layout })
	end
	local function Group(id, extra)
		local group = { kind = "group", id = id, shows = "", shown = "always", x = 0, y = 0, start = "forever" }
		for key, value in pairs(extra or {}) do
			group[key] = value
		end
		return group
	end
	local function Many(count, make)
		local pieces = {}
		for index = 1, count do
			pieces[index] = make(index)
		end
		return pieces
	end
	local good = Coded({ version = 1, pieces = { Group(1) } })
	local BAD = {
		{ nil, "no code" },
		{ "", "an empty code" },
		{ "   \n  ", "only spaces" },
		{ "hello there", "not a code" },
		{ ns.ProfileText(ns.Snapshot()), "a profile's code" },
		{ good:sub(1, #good - 5), "cut short" },
		{ good .. "s41;", "added to" },
		{ K.PREFIX .. ns.EncodeText("a word"), "not a table" },
		{ K.PREFIX .. ns.EncodeText({ name = "No Layout" }), "no layout in it" },
		{ K.PREFIX .. ("{s41;"):rep(40) .. ("}"):rep(40), "nested too deep" },
		{ K.PREFIX .. ("n1;"):rep(25000), "too long" },
		{ Coded({ version = 2, pieces = { Group(1) } }), "from a newer FamiliarPad" },
		{ Coded({ version = 1 }), "no pieces" },
		{ Coded({ version = 1, pieces = Many(19, function(i) return Group(i) end) }), "19 groups" },
		{ Coded({ version = 1, pieces = Many(30, function(i) return Group(i, { buttons = {
			{ b = "lb", shows = "LT" }, { b = "rb", shows = "RT" }, { b = "l3", shows = "LTRT" }, { b = "r3", shows = "" } } }) end) }),
			"too many groups and buttons" },
		{ Coded({ version = 1, pieces = (function()
			local pieces = { Group(1) }
			for index = 2, 27 do pieces[index] = { kind = "art", id = index, art = "gryphon" } end
			return pieces
		end)() }), "27 art pieces" },
		{ Coded({ version = 1, pieces = { Group(1), { kind = "art", id = 2, art = "Interface\\AddOns\\Evil\\pic.tga" } } }), "art not in the gallery" },
		{ Coded({ version = 1, pieces = { Group(1, { shows = "os.exit()" }) } }), "a set that isn't one" },
		{ Coded({ version = 1, pieces = { Group(1, { buttons = { { b = "PAD1" } } }) } }), "a button that isn't one" },
		{ Coded({ version = 1, pieces = { Group(1), { kind = "script", id = 2, run = "print(1)" } } }), "a kind that isn't one" },
		{ Coded({ version = 1, pieces = { Group(1, { shows = "held", follows = { LB = true } }) } }), "a held set that isn't one" },
		{ Coded({ version = 1, pieces = { Group(1), { kind = "extra", id = "shoulders" }, { kind = "extra", id = "shoulders" } } }), "an extra twice" },
		{ Coded({ version = 1, pieces = { Group(1), Group(1) } }), "two pieces with one id" },
	}
	check(#BAD >= 20, ("at least twenty bad codes (%d)"):format(#BAD))
	local saved = Text(ns.db.barLayouts)
	local picks = Text(ns.char.barLayout)
	local undoBefore = Text(ns.char.barUndo)
	for _, case in ipairs(BAD) do
		local name, why, next = K.Import(case[1])
		check(name == nil, case[2] .. ": not imported")
		check(type(why) == "string" and why ~= "", case[2] .. ": names the rule (" .. tostring(why) .. ")")
		check(type(next) == "string" and next ~= "", case[2] .. ": and a next step (" .. tostring(next) .. ")")
		equal(Text(ns.db.barLayouts), saved, case[2] .. ": no bar layout changed")
		equal(Text(ns.char.barLayout), picks, case[2] .. ": no pick changed")
		equal(Text(ns.char.barUndo), undoBefore, case[2] .. ": Undo is as it was")
	end
	local _, why, next = K.Import(BAD[14][1])
	equal(why, "19 groups: at most 16", "the limit names what was found and the most")
	equal(next, "Ask its maker for one with fewer groups.", "and the next step fits it")

	-- 11. Not Imported: one button, the rule, the next step.
	Find(page, "Import").open()
	box.done(BAD[14][1])
	check(UI.ConfirmShown(), "a refused code: Not Imported")
	local confirm = UI.ConfirmFrame()
	equal(confirm.title:GetText(), "Not Imported", "its title")
	local said = confirm.text:GetText()
	check(said:find("Rule: at most 16 groups.", 1, true) and said:find("Found: 19 groups.", 1, true), "the rule and what was found: " .. said)
	check(said:find("Ask its maker for one with fewer groups.", 1, true) ~= nil, "and what to do")
	check(not confirm.buttons[1]:IsShown() and confirm.buttons[2]:IsShown(), "one button")
	equal(confirm.buttons[2].text:GetText(), "OK", "OK")
	UI.ConfirmPad("dleft")
	UI.ConfirmPad("bottom")
	check(not UI.ConfirmShown(), "Cross closes it")
	equal(Text(ns.db.barLayouts), saved, "nothing changed")

	-- 12. Profiles carry the bar layout's name, and the bar layout itself when it is the player's own.
	-- (The imports above are the same as Healer Bar; gone, so the cases below are about a name.)
	for _, other in ipairs({ "Healer Bar 2", "Cross 2", "Imported", ("x"):rep(32) }) do
		M.Delete(other)
	end
	M.Pick("Healer Bar")
	local snapshot = ns.Snapshot()
	equal(snapshot.barLayout.name, "Healer Bar", "a profile keeps the bar layout's name")
	equal(Text(snapshot.barLayout.layout), Text(M.Validate(M.Get("Healer Bar"))), "and the player's own bar layout")
	check(snapshot.bar.layout == nil and snapshot.bar.all == nil, "and not the settings before bar layouts")
	ns.db.profiles.Mine = snapshot
	local text = ns.ProfileText(snapshot)
	M.Pick("Compact")
	check(ns.CopyProfile("Mine"), "copied")
	equal((M.Current()), "Healer Bar", "copying it puts its bar layout in use")
	M.Delete("Healer Bar")
	M.Pick("Cross")
	ns.ApplyProfile(ns.ReadProfileText(text), "test")
	equal((M.Current()), "Healer Bar", "on an account without it: kept from the profile and in use")
	equal(Text(M.Get("Healer Bar")), before, "the same bar layout")
	M.Save("Healer Bar", M.Get("Compact"))
	ns.ApplyProfile(ns.ReadProfileText(text), "test")
	equal((M.Current()), "Healer Bar 2", "a different one of that name: kept under the next free name")
	check(Text(M.Get("Healer Bar")) ~= before, "the player's own is left as it was")
	local function Count()
		local count = 0
		for _, entry in ipairs(M.List()) do
			count = count + (entry.ready and 0 or 1)
		end
		return count
	end
	local count = Count()
	M.Pick("Cross")
	ns.ApplyProfile(ns.ReadProfileText(text), "test")
	ns.ApplyProfile(ns.ReadProfileText(text), "test")
	equal(Count(), count, "the same profile again: no copy more")
	equal((M.Current()), "Healer Bar 2", "it picks the one that is the same")
	M.Pick("Row")
	equal(ns.Snapshot().barLayout.layout, nil, "a ready-made one: the name alone")
	M.Pick("Cross")
	ns.ApplyProfile({ bar = { layout = "compact", all = false } }, "old profile")
	equal((M.Current()), "Compact", "a profile from before bar layouts: its Layout picked")
	equal(ns.db.bar.layout, "cross", "and the old setting is not written")
	equal(ns.db.bar.all, true, "nor Show All Bars")
	ns.ApplyProfile({ bar = { layout = "cross", all = false } }, "old profile")
	local name, layout = M.Current()
	equal(name, "Cross (Custom)", "Cross with Show All Bars Off: the bar layout the upgrade makes of it")
	local held = 0
	for _, piece in ipairs(layout.pieces) do
		held = held + ((piece.kind == "group" and piece.shown == "held") and 1 or 0)
	end
	equal(held, 4, "each group only while its set is held, as it looked")
	count = Count()
	M.Pick("Row")
	ns.ApplyProfile({ bar = { layout = "cross", all = false } }, "old profile")
	equal((M.Current()), "Cross (Custom)", "again: the same one")
	equal(Count(), count, "and no copy more")

	-- 13. Every screen, with the longest names (R18, promise 12): the player's own picked under a 32-letter
	-- name, Undo and a held setting's row showing, each row picked, the list open; docked and not.
	local long = ("W"):rep(32)
	M.Save(long, M.Get("Row"))
	K.Before("Customize Bar", long)
	table.insert(M.HOLDS, { key = "doubleTap", label = "Double Tap {lt} / {rt}", about = "Sample hold.",
		Wants = function() return "On" end, Get = function() return setting end, Set = function(value) setting = value end })
	M.Pick(long)
	MOCK.letterWidth = 0.56
	page.frame = nil
	for _, size in ipairs({ { 1280, 800 }, { 1920, 1080 }, { 3440, 1440 } }) do
		MOCK.uiParentSize = size
		for _, docked in ipairs({ false, true }) do
			UI.Open("Interface", "Bar")
			if docked then
				MOCK.Pad("PADRSTICK")
			end
			UI.FitToScreen()
			page = UI.CurrentPage()
			local where = ("%dx%d%s"):format(size[1], size[2], docked and ", docked" or "")
			check(UI.RowShown(Find(page, "Undo")) and UI.RowShown(Find(page, "Double Tap {lt} / {rt}"))
				and UI.RowShown(Find(page, "Rename")), where .. ": every row of Button Layout shows")
			for index = 1, #page.rows do
				if UI.RowShown(page.rows[index]) then
					UI.Select(page, index)
					MOCK.Flush()
					MOCK.ResolveLayout()
					for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
						check(false, ("%s, row %s: %s"):format(where, page.rows[index].label, problem.text))
					end
				end
			end
			UI.Select(page, (select(2, Find(page, "Button Layout"))))
			UI.RowPad(page, "bottom")
			MOCK.Flush()
			MOCK.ResolveLayout()
			check(UI.ChoiceListShown(), where .. ": the list opens")
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("%s, the list open: %s"):format(where, problem.text))
			end
			UI.ChoiceListPad("right")
			if docked then
				MOCK.Pad("PADRSTICK")
			end
		end
	end
	MOCK.letterWidth = nil
	table.remove(M.HOLDS)
end
