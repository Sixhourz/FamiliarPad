-- Customize Bar (UI/BarBuilder.lua, Core/BarEdit.lua; the Bar Builder's lane C, boards BarBuilder2Customize and
-- BarBuilder3ButtonsArt). The done test's twin lines: a script of pad presses alone adds a group, moves it,
-- adds a button, adds a gryphon and saves (promise 5); removing the last visible button is refused (6); a
-- fight closes the builder and keeps the changes (7); the builder and its Settings pass the layout check at
-- 1280 x 800, 1920 x 1080 and 3440 x 1440 (12). And the screen's own promises: a ready-made bar layout is
-- copied on the first change and never altered (3); Edit Mode's overlay, boxes, pick-up and nudge are the
-- ones moving the pieces (rule 9); the name tag on the pointer's piece; a group's Settings in four blocks
-- with Remove last and red; the Double Tap sets always listed; Remove undone with L3; Preview Held; All
-- Pieces; inside a group: Add Button, a button's Settings, Arrangement, the tidy tools; Add Art; the mouse
-- for each step (R10); refused in a fight; gone with Gamepad mode off.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1280, 800 }
end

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

function Run(ns)
	local UI, M, E = ns.UI, ns.BarLayouts, ns.BarEdit
	local B, EM, Bar = UI.BarBuilder, UI.EditMode, UI.Bar
	local function Settle()
		MOCK.Flush()
		MOCK.ResolveLayout()
	end
	local function Count(layout, kind)
		local count = 0
		for _, piece in ipairs(layout.pieces) do
			if piece.kind == kind then count = count + 1 end
		end
		return count
	end
	local function Row(label)
		local st = B.State()
		for index, row in ipairs(st.panel and st.panel.rows or {}) do
			if row.label == label then
				return index, row
			end
		end
	end
	-- Moves the panel's pointer to a row by pressing down, as the pad would.
	local function GoTo(label)
		local want = Row(label)
		check(want ~= nil, "the panel has " .. label)
		local guard = 0
		while B.State().panel.at ~= want and guard < 30 do
			MOCK.Pad("PADDDOWN")
			guard = guard + 1
		end
		equal(B.State().panel.at, want, "the pointer reaches " .. label)
	end
	local function Said()
		return EM.Overlay().say:GetText() or ""
	end
	local function Hint(spot)
		for _, hint in ipairs(EM.hints or {}) do
			if hint[1] == spot then return hint[2] end
		end
	end
	-- The bar's own pieces (the screen's others are there too, inside the bar).
	local function Own()
		local list = {}
		for _, piece in ipairs(EM.State().pieces) do
			if B.Owns(piece) then list[#list + 1] = piece end
		end
		return list
	end
	local function Wrap(kind, id)
		for _, piece in ipairs(EM.State().pieces) do
			if piece.kind == kind and piece.pid == id then return piece end
		end
	end

	local crossBefore = Text(M.Get("Cross"))

	-- Opening: Edit Mode's overlay, the bar layout in use, a box per piece, the tag on the pointer's piece.
	check(B.Open(), "Customize Bar opens")
	Settle()
	check(ns.ScreenIsOpen("Customize Bar"), "its screen is open")
	check(ns.ScreenIsOpen("Edit Mode"), "inside Edit Mode, which stays open around it")
	check(EM.Overlay():IsShown(), "on Edit Mode's own overlay")
	equal(B.State().name, "Cross", "on the bar layout in use, Cross")
	equal(#Own(), 6, "Cross: four groups and the two extras are pieces")
	check(#EM.State().pieces > 6, "and the screen's other pieces are still there")
	local at = EM.State().at
	local box = EM.State().boxes[at]
	equal(box.named, "tag", "the pointer's piece carries its name on a tag")
	check(box.name:IsShown(), "and shows it")
	for piece, other in pairs(EM.State().boxes) do
		if piece ~= at and B.Owns(piece) then
			check(not other.name:IsShown(), "another piece is an outline only: " .. piece.name)
		end
	end
	equal(Hint("top"), "Add Piece", "Triangle: Add Piece")
	equal(Hint("rb"), "Preview Held", "RB: Preview Held")
	equal(Hint("view"), "All Pieces", "View: All Pieces")
	equal(Hint("left"), "Settings", "Square: Settings")
	equal(Hint("right"), "Back", "Circle: Back")
	equal(M.Current(), "Cross", "nothing is copied by opening")

	-- 1. The pad alone: Triangle › Group › A Copy adds a group, a copy of the one picked; a ready-made one is
	-- copied first.
	MOCK.Pad("PAD4")
	equal(B.State().panel.title, "Add Piece", "Triangle: Add Piece")
	GoTo("Group")
	MOCK.Pad("PAD1")
	equal(B.State().panel.title, "Add Group", "Group: the starters")
	GoTo("A Copy")
	MOCK.Pad("PAD1")
	Settle()
	local name = B.State().name
	equal(name, "Cross (Custom)", "a copy was made: Cross (Custom)")
	equal(Text(M.Get("Cross")), crossBefore, "Cross itself is byte for byte as it was (promise 3)")
	check(Said():find("copy was made", 1, true) ~= nil, "it says a copy was made")
	equal(Count(M.Get(name), "group"), 5, "the copy has five groups")
	equal((M.Shown()), name, "the bar draws the copy while the builder is open")
	equal((M.Current()), "Cross", "nothing is picked until the builder is left")
	local added = M.Get(name).pieces[#M.Get(name).pieces]
	equal(added.kind, "group", "the new piece is a group")
	equal(EM.State().at.pid, added.id, "the pointer is on the new group")

	-- Move it: A picks it up (Edit Mode's own pick-up), the D-pad nudges, A puts it down.
	local x0 = added.x
	MOCK.Pad("PAD1")
	check(EM.State().held ~= nil, "A picks it up, as in Edit Mode")
	check(EM.State().boxes[EM.State().held].ghost:IsShown(), "with Edit Mode's ghost where it was")
	for _ = 1, 20 do
		MOCK.Pad("PADDLEFT")
	end
	MOCK.Pad("PAD1")
	Settle()
	check(EM.State().held == nil, "A puts it down")
	local moved = E.Find(M.Get(name), "group", added.id)
	check(moved.x < x0 - 10, ("the D-pad moved it left (%s from %s)"):format(tostring(moved.x), tostring(x0)))

	-- Square: its Settings in four blocks, Remove last and red.
	MOCK.Pad("PAD3")
	local panel = B.Panel()
	check(panel:IsShown(), "Square: the group's Settings")
	local rows = B.State().panel.rows
	local labels = {}
	for _, row in ipairs(rows) do labels[#labels + 1] = (row.gap and "| " or "") .. row.label end
	equal(table.concat(labels, ", "), "Actions, | Visible, Size, Show Held Buttons, | Buttons, More Buttons, Arrangement, Edit Buttons, | Name, Duplicate, Remove",
		"four blocks: whose actions, on screen, its buttons, the group itself")
	check(rows[#rows].warn, "Remove is last and red")
	-- Actions lists every set, the Double Tap ones too.
	local list = E.ActionsList()
	local joined = table.concat(list, ",")
	check(joined:find("LTLT", 1, true) and joined:find("RTRT", 1, true), "Actions always lists the Double Tap sets")
	equal(list[#list], "held", "and Whatever Is Held last")
	-- Visible on a Nothing Held group: three values that each do something.
	equal(table.concat(E.VisibleList({ shows = "" }), ","), "always,nothing,hidden", "a Nothing Held group: Always, While Nothing Is Held, Never")
	equal(E.VisibleOf({ shows = "", shown = "held" }), "nothing", "a stored While Held reads as While Nothing Is Held there")
	equal(#E.VisibleList({ shows = "LT" }), 5, "another group: all five")

	-- Inside the group: Edit Buttons, Add Button (L1).
	GoTo("Edit Buttons")
	MOCK.Pad("PAD1")
	Settle()
	equal(B.State().depth, "buttons", "Edit Buttons: inside the group")
	check(not panel:IsShown(), "the panel goes")
	equal(#Own(), 8, "every button is a piece")
	equal(Hint("top"), "Add Button", "Triangle: Add Button")
	equal(Hint("view"), "Tidy", "View: Tidy")
	equal(Hint("right"), "Back to Pieces", "Circle: Back to Pieces")
	MOCK.Pad("PAD4")
	equal(B.State().panel.title, "Add Button", "Triangle: the Add Button list")
	local first = B.State().panel.rows[1]
	equal(first.picture, "lb", "the buttons not in the group, as pictures: L1 first")
	check(B.Panel().lines[1].picture:IsShown(), "drawn as the button's picture")
	MOCK.Pad("PAD1")
	Settle()
	equal(#Own(), 9, "L1 added: nine buttons")
	local group = E.Find(M.Get(name), "group", added.id)
	local hasL1 = false
	for _, button in ipairs(M.Buttons(group)) do hasL1 = hasL1 or button.b == "lb" end
	check(hasL1, "the saved group holds L1")
	-- A button's Settings: Size, Shape, Actions, Visible, Remove from Group.
	MOCK.Pad("PAD3")
	labels = {}
	for _, row in ipairs(B.State().panel.rows) do labels[#labels + 1] = row.label end
	equal(table.concat(labels, ", "), "Size, Shape, Actions, Visible, Remove from Group", "a button's Settings")
	GoTo("Shape")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PADDRIGHT")
	group = E.Find(M.Get(name), "group", added.id)
	local entry = E.EntryOf(group, "lb")
	equal(entry and entry.shape, "square", "Shape: Square, kept")
	MOCK.Pad("PAD2")
	-- Tidy: Mirror Left to Right puts each button on the other side.
	MOCK.Pad("PADBACK")
	equal(B.State().panel.title, "Tidy", "View: Tidy")
	local upBefore
	for _, button in ipairs(M.Buttons(group)) do if button.b == "dleft" then upBefore = button.x end end
	GoTo("Mirror Left to Right")
	MOCK.Pad("PAD1")
	group = E.Find(M.Get(name), "group", added.id)
	for _, button in ipairs(M.Buttons(group)) do
		if button.b == "dleft" then equal(button.x, -upBefore, "Mirror: the D-pad's left button to the other side") end
	end
	GoTo("Reset to Arrangement")
	MOCK.Pad("PAD1")
	group = E.Find(M.Get(name), "group", added.id)
	for _, button in ipairs(M.Buttons(group)) do
		if button.b == "dleft" then equal(button.x, upBefore, "Reset to Arrangement: back where Forever puts it") end
	end
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD2")
	equal(B.State().depth, "pieces", "Circle: back to the pieces")
	equal(EM.State().at.pid, added.id, "on the group it came from")

	-- Add Piece › Art: the gallery; the one under the pointer is on the screen; A keeps it.
	MOCK.Pad("PAD4")
	GoTo("Art")
	MOCK.Pad("PAD1")
	equal(B.State().panel.title, "Add Art", "Art: the gallery, by kind")
	equal(B.State().panel.rows[1].label, "End Caps", "End Caps first")
	check(Bar.testing == nil, "nothing tried while picking a kind")
	MOCK.Pad("PAD1")
	equal(B.State().panel.title, "Add Art · End Caps", "End Caps: its pieces")
	check(Bar.testing ~= nil and Count(Bar.testing, "art") == 1, "the art under the pointer is drawn on the bar while choosing")
	equal(Count(M.Get(name), "art"), 0, "and never saved")
	MOCK.Pad("PADDDOWN")
	local trial = Bar.testing.pieces[#Bar.testing.pieces]
	equal(trial.art, M.ArtOfKind("caps")[2].key, "down: the next art shows in its place")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PAD1")
	Settle()
	local gryphon = M.Get(name).pieces[#M.Get(name).pieces]
	equal(gryphon.art, "gryphon", "A: the gryphon is kept")
	check(Bar.testing == nil, "the bar draws the bar layout again")
	equal(EM.State().at.kind, "art", "the pointer on it")
	-- Its Settings: Flip, Order.
	MOCK.Pad("PAD3")
	GoTo("Flip")
	MOCK.Pad("PADDRIGHT")
	GoTo("Order")
	MOCK.Pad("PADDRIGHT")
	gryphon = E.Find(M.Get(name), "art", gryphon.id)
	check(gryphon.flip == true and gryphon.order == "front", "Flip and Order kept")
	MOCK.Pad("PAD2")
	-- An art trial taken back: B in the gallery leaves nothing behind.
	MOCK.Pad("PAD4")
	GoTo("Art")
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD1")
	check(Bar.testing ~= nil and Count(Bar.testing, "art") == 2, "a second one shows while choosing")
	equal(Count(M.Get(name), "art"), 1, "not saved")
	MOCK.Pad("PAD2")
	check(Bar.testing == nil, "Circle: it goes again")
	equal(Count(M.Get(name), "art"), 1, "one art kept")
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD2")
	check(B.State().panel == nil, "Circle again: out of the lists")

	-- Leave: kept, and the copy picked.
	MOCK.Pad("PAD2")
	Settle()
	check(not B.IsOpen(), "Circle: Customize Bar closes")
	equal((M.Current()), name, "the copy is the bar layout in use")
	equal(Count(M.Get(name), "group"), 5, "five groups kept")
	equal(Count(M.Get(name), "art"), 1, "the gryphon kept")
	equal(Text(M.Get("Cross")), crossBefore, "Cross is still as it was")
	check(Bar.demo == nil, "nothing previewed after")

	-- Add Art opened and left with nothing chosen: no copy, the pick as it was; a fight the same.
	M.Pick("Row")
	check(B.Open(), "open on Row")
	MOCK.Pad("PAD4")
	GoTo("Art")
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD1")
	check(Bar.testing ~= nil, "an art piece tried on Row")
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD2")
	Settle()
	check(M.Get("Row (Custom)") == nil, "Add Art backed out of: no copy of Row")
	equal((M.Current()), "Row", "and Row still picked")
	check(Bar.testing == nil, "nothing left drawn")
	check(B.Open(), "open on Row again")
	MOCK.Pad("PAD4")
	GoTo("Art")
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD1")
	MOCK.EnterCombat()
	Settle()
	check(not B.IsOpen(), "a fight closes it with Add Art open")
	check(M.Get("Row (Custom)") == nil, "the art only looked at is not kept, no copy")
	equal((M.Current()), "Row", "Row still picked")
	check(Bar.testing == nil, "and not drawn")
	MOCK.LeaveCombat()
	Settle()
	-- Add Button never lands on a button: its arrangement's place, else past the right-most one.
	for _, key in ipairs(E.Arrangements()) do
		local g = { kind = "group", shows = "", start = key }
		for _, b in ipairs(E.CanAdd(g)) do
			local try = E.Copy(g)
			E.AddButton(try, b)
			local list = M.Buttons(try)
			local new = list[#list]
			for index = 1, #list - 1 do
				local other = list[index]
				check(math.abs(other.x - new.x) >= 30 or math.abs(other.y - new.y) >= 30,
					("%s: %s added clear of %s (%d, %d)"):format(key, b, other.b, new.x, other.x))
			end
		end
	end
	M.Pick(name)

	-- 2. Remove, and L3 puts it back. All Pieces reaches each piece.
	check(B.Open(), "open again, on the player's own")
	equal(B.State().name, name, "on " .. name)
	MOCK.Pad("PADBACK")
	equal(B.State().panel.title, "All Pieces", "View: All Pieces")
	local entries = B.State().panel.rows
	equal(#entries, 8, "every piece listed: five groups, the gryphon, the two extras")
	equal(entries[1].kind, "group", "groups first")
	GoTo(entries[2].label)
	MOCK.Pad("PAD1")
	local second = EM.State().at
	equal(second.kind, "group", "A: the pointer goes to it")
	local removedId = second.pid
	MOCK.Pad("PAD3")
	GoTo("Remove")
	MOCK.Pad("PAD1")
	Settle()
	check(E.Find(M.Get(name), "group", removedId) == nil, "Remove: gone at once, no question")
	equal(Hint("l3"), "Undo Remove", "L3: Undo Remove")
	check(Said():find("puts it back", 1, true) ~= nil, "it says how to put it back")
	MOCK.Pad("PADLSTICK")
	check(E.Find(M.Get(name), "group", removedId) ~= nil, "L3: back")
	check(Hint("l3") == nil, "and L3 is the snap again")

	-- 3. Preview Held: RB steps through the sets with nothing held; the bar shows each.
	MOCK.Pad("PADRSHOULDER")
	equal(Bar.demo, "LT", "RB: Preview Held {lt}")
	equal(Bar.HeldLayer(), "LT", "the bar is as with L2 held")
	check(Said():find("Preview Held", 1, true) ~= nil, "it says so")
	local steps = 1
	while Bar.demo ~= nil and steps < 20 do
		MOCK.Pad("PADRSHOULDER")
		steps = steps + 1
	end
	equal(steps, #M.SETS, "every set, then nothing held")
	MOCK.Pad("PADRSHOULDER")
	MOCK.Pad("PAD2")
	check(Bar.demo == nil, "leaving ends the preview")

	-- 4. The last group can be removed (17 Dec; refused before): the line says so, L3 puts it back, and leaving
	-- with no group of buttons asks once, over Customize Bar, holding the pad: Cancel stays, Leave Anyway keeps
	-- it (new-bar promise 3).
	M.Pick("Compact")
	check(B.Open(), "open on Compact")
	local only
	for _, piece in ipairs(EM.State().pieces) do if piece.kind == "group" then only = piece end end
	EM.Focus(only.id)
	MOCK.Pad("PAD3")
	GoTo("Remove")
	MOCK.Pad("PAD1")
	Settle()
	equal(B.State().name, "Compact (Custom)", "removing the last group copies Compact")
	equal(Count(M.Get("Compact (Custom)"), "group"), 0, "and it has no group")
	equal(Count(M.Get("Compact"), "group"), 1, "Compact itself keeps its group")
	contains(Said(), "No buttons are on this Button Layout now", "it says no buttons are left")
	local head = EM.Overlay().head
	contains(head.line:GetText() or "", "No Buttons", "the head's line says so, short")
	check(head.title:GetRight() <= head.line:GetLeft() and head.title:GetLeft() >= head.whose:GetRight(),
		("at 1280x800 the head's title clears its line (%.0f..%.0f, line from %.0f)"):format(head.title:GetLeft(),
			head.title:GetRight(), head.line:GetLeft()))
	MOCK.Pad("PADLSTICK")
	Settle()
	equal(Count(M.Get("Compact (Custom)"), "group"), 1, "L3: Undo Remove puts it back")
	for _, piece in ipairs(EM.State().pieces) do if piece.kind == "group" then only = piece end end
	EM.Focus(only.id)
	MOCK.Pad("PAD3")
	GoTo("Remove")
	MOCK.Pad("PAD1")
	Settle()
	equal(Count(M.Get("Compact (Custom)"), "group"), 0, "removed again")
	MOCK.Pad("PAD2")
	check(UI.ConfirmShown(), "Circle with no group: the question")
	equal(UI.ConfirmFrame().title:GetText(), "No Buttons on This Button Layout", "named for it")
	equal(UI.ConfirmFrame().buttons[2].text:GetText(), "Leave Anyway", "Cancel or Leave Anyway")
	equal(UI.ConfirmFrame():GetParent(), ns.Layer, "over the screen, not the closed window")
	equal(UI.ConfirmFrame():GetFrameStrata(), "TOOLTIP", "above Customize Bar's overlay")
	check(B.IsOpen(), "Customize Bar still open under it")
	MOCK.Pad("PAD2")
	check(not UI.ConfirmShown() and B.IsOpen(), "a second Circle is Cancel: the screen stays (it closed before)")
	MOCK.Pad("PAD2")
	check(UI.ConfirmShown(), "Circle again: asked again")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD1")
	Settle()
	check(not UI.ConfirmShown() and not B.IsOpen(), "Leave Anyway: Customize Bar closes")
	equal((M.Current()), "Compact (Custom)", "the bar layout with no buttons is the one in use")
	equal(Count(M.Get("Compact (Custom)"), "group"), 0, "kept as it is")
	check(B.Open(), "open again on it")
	MOCK.Pad("PAD2")
	check(not UI.ConfirmShown() and not B.IsOpen(), "asked once: Leave Anyway is kept for this bar layout")
	M.Rename("Compact (Custom)", "Bare")
	check(ns.db.barLeftEmpty and ns.db.barLeftEmpty.Bare, "Rename carries Leave Anyway's mark")
	M.Rename("Bare", "Compact (Custom)")
	M.Pick("Compact")
	M.Delete("Compact (Custom)")
	check(not (ns.db.barLeftEmpty and ns.db.barLeftEmpty["Compact (Custom)"]), "Delete clears Leave Anyway's mark")

	-- Stepping Actions never rewrites Visible; a Nothing Held group lists only what the bar does.
	M.Pick(name)
	check(B.Open(), "open for Actions and Visible")
	local left = E.Find(B.State().layout, "group", 2)
	left.shows, left.shown = "LT", "held"
	EM.Focus("bb.group.2")
	MOCK.Pad("PAD3")
	GoTo("Actions")
	local guard = 0
	repeat MOCK.Pad("PADDLEFT") guard = guard + 1 until (E.Find(M.Get(name), "group", 2).shows or "") == "" or guard > 12
	equal(E.Find(M.Get(name), "group", 2).shows, "", "stepped onto Nothing Held")
	MOCK.Pad("PADDRIGHT")
	local back = E.Find(M.Get(name), "group", 2)
	equal(back.shows, "LT", "and back onto {lt}")
	equal(back.shown, "held", "Visible is still While Held")
	equal(#E.VisibleList({ shows = "", shown = "notheld" }), 4, "a Nothing Held group's stored While Not Held is listed")
	equal(#E.VisibleList({ shows = "", shown = "always" }), 3, "else three")
	equal(E.VisibleOf({ shows = "", shown = "notheld" }), "notheld", "and read as itself, as the bar draws it")
	-- The interact prompt doesn't draw over the builder.
	check(UI.InteractPrompt.Covered(), "the interact prompt is covered while Customize Bar is open")
	B.Close()

	-- The bar shows while the builder is open, whatever Show says, and Show is given back.
	ns.db.bar.when = "combat"
	Bar.Place()
	Settle()
	check(not Bar.root:IsShown(), "set up: Show In Combat, out of a fight: no bar")
	check(B.Open(), "open with Show In Combat")
	Settle()
	check(Bar.root:IsShown(), "the bar shows while Customize Bar is open")
	B.Close()
	Settle()
	check(not Bar.root:IsShown(), "closed: Show In Combat again")
	check(B.Open(), "open again")
	MOCK.GamepadMode(false)
	Settle()
	MOCK.GamepadMode(true)
	Settle()
	check(not Bar.live, "Gamepad mode off gives Show back too")
	ns.db.bar.when = "always"
	Bar.Place()

	-- 5. A fight closes it and keeps the changes (7); in a fight it is refused.
	M.Pick(name)
	check(B.Open(), "open on " .. name)
	EM.Focus("bb.group.1")
	MOCK.Pad("PAD3")
	GoTo("Size")
	MOCK.Pad("PADDRIGHT")
	local grown = E.Find(M.Get(name), "group", 1).size
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD1") -- (a piece in hand as the fight starts)
	MOCK.ClearPrinted()
	MOCK.EnterCombat()
	Settle()
	check(not B.IsOpen(), "a fight closes Customize Bar")
	check(not EM.Overlay():IsShown(), "and the overlay with it")
	equal(E.Find(M.Get(name), "group", 1).size, grown, "the change is kept")
	equal((M.Current()), name, "and picked")
	check(MOCK.Printed():find("Changes kept", 1, true) ~= nil, "one line says so")
	check(not B.Open(), "refused in a fight")
	check(not B.IsOpen(), "not open")
	MOCK.LeaveCombat()
	Settle()

	-- 6. The mouse (R10): a press picks up, a drag moves, the wheel sizes, a right click opens Settings.
	check(B.Open(), "open for the mouse")
	local target = Wrap("group", 1)
	local tbox = EM.State().boxes[target]
	check(tbox:IsMouseEnabled(), "the boxes take the mouse in Customize Bar")
	local sx, sy = EM.State().places[target][1], EM.State().places[target][2]
	local scale = UIParent:GetEffectiveScale()
	local function Cursor(x, y)
		MOCK.cursorX = (x + UIParent:GetWidth() / 2) * scale
		MOCK.cursorY = (y + UIParent:GetHeight() / 2) * scale
	end
	-- (Snap off for the drag: with it on, a side may line up with another piece's on the way,
	-- tests/test_editsnap.lua.)
	local snapWas = ns.db.layout.snap
	ns.db.layout.snap = false
	Cursor(sx, sy)
	tbox:GetScript("OnMouseDown")(tbox, "LeftButton")
	equal(EM.State().held, target, "a press picks it up")
	Cursor(sx + 37, sy + 23)
	MOCK.Advance(0.1)
	EM.Update(0.1)
	tbox:GetScript("OnMouseUp")(tbox, "LeftButton")
	Settle()
	check(EM.State().held == nil, "let go: put down")
	local placed = EM.State().places[target]
	check(math.abs(placed[1] - (sx + 37)) <= 1 and math.abs(placed[2] - (sy + 23)) <= 1,
		("the drag moved it with the pointer (%d, %d)"):format(placed[1] - sx, placed[2] - sy))
	ns.db.layout.snap = snapWas
	local before = E.Find(M.Get(name), "group", 1).size
	tbox:GetScript("OnMouseWheel")(tbox, 1)
	MOCK.Advance(0.1)
	EM.Update(0.1)
	Settle()
	check(E.Find(M.Get(name), "group", 1).size > before, "the wheel makes it bigger")
	tbox:GetScript("OnMouseUp")(tbox, "RightButton")
	check(B.Panel():IsShown(), "a right click: its Settings")
	local index = Row("Show Held Buttons")
	B.Panel().lines[index]:GetScript("OnClick")(B.Panel().lines[index], "LeftButton")
	equal(E.Find(M.Get(name), "group", 1).heldPicture, false, "a click on a row changes it")
	B.Panel().lines[index]:GetScript("OnClick")(B.Panel().lines[index], "RightButton")
	check(B.State().panel == nil, "a right click on the panel: back")
	B.Close()
	check(not B.IsOpen() and ns.ScreenIsOpen("Edit Mode"), "Back: out of the bar, in Edit Mode")
	-- Edit Mode itself stays the pad's: its boxes take no mouse.
	for _, each in pairs(EM.State().boxes) do
		check(not each:IsMouseEnabled(), "an Edit Mode box takes no mouse")
		break
	end
	-- And the bar's Settings there open Customize Bar.
	EM.Focus("bar")
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD3")
	local custom
	for at2, row in ipairs(EM.State().options.rows) do if row.label == "Customize Bar" then custom = at2 end end
	check(custom ~= nil, "the bar's Settings in Edit Mode: Customize Bar")
	EM.State().options.at = custom
	MOCK.Pad("PAD1")
	Settle()
	check(B.IsOpen(), "A: Customize Bar opens")
	B.Close()
	EM.Leave(true)

	-- 7. The layout check: the head, the Settings and each list at three screen sizes, the longest names.
	for _, size in ipairs({ { 1280, 800 }, { 1920, 1080 }, { 3440, 1440 } }) do
		MOCK.uiParentSize = size
		UI.FitAgain()
		check(B.Open(), "open at " .. size[1])
		EM.Focus("bb.group.1")
		local group1 = E.Find(B.State().layout, "group", 1)
		group1.name = string.rep("W", M.LIMITS.label)
		MOCK.Pad("PAD3")
		for _, which in ipairs({ "settings", "follows", "add" }) do
			if which == "follows" then
				GoTo("Actions")
				for _ = 1, 20 do
					if B.State().layout.pieces[1].shows == "held" then break end
					MOCK.Pad("PADDRIGHT")
				end
				GoTo("Follows")
				MOCK.Pad("PAD1")
			elseif which == "add" then
				B.Close()
				B.Open()
				MOCK.Pad("PAD4")
			end
			Settle()
			check(B.Panel():IsShown(), ("%s at %dx%d: the panel shows"):format(which, size[1], size[2]))
			for _, frame in ipairs({ EM.Overlay().head, EM.Overlay().tab }) do
				for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
					check(false, ("%s at %dx%d, the head: %s"):format(which, size[1], size[2], problem.text))
				end
			end
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(B.Panel()))) do
				check(false, ("%s at %dx%d: %s"):format(which, size[1], size[2], problem.text))
			end
			for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen({ B.Panel(), EM.Overlay().head }))) do
				check(false, ("%s at %dx%d on screen: %s"):format(which, size[1], size[2], problem.text))
			end
			for _, problem in ipairs(UI.FitProblems(EM.Overlay())) do
				check(false, ("%s at %dx%d: %s"):format(which, size[1], size[2], problem.text))
			end
		end
		B.Close()
	end
	-- The head's prompts with the most of them (after a Remove: Undo Remove too), at each size.
	for _, size in ipairs({ { 1280, 800 }, { 1920, 1080 }, { 3440, 1440 } }) do
		MOCK.uiParentSize = size
		UI.FitAgain()
		check(B.Open(), "open at " .. size[1] .. " for the head")
		EM.Focus("bb.art." .. tostring(gryphon.id))
		MOCK.Pad("PAD3")
		GoTo("Remove")
		MOCK.Pad("PAD1")
		Settle()
		equal(Hint("l3"), "Undo Remove", "eight prompts")
		for _, frame in ipairs({ EM.Overlay().head, EM.Overlay().tab }) do
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
				check(false, ("pieces at %dx%d, the head: %s"):format(size[1], size[2], problem.text))
			end
		end
		MOCK.Pad("PADLSTICK")
		B.Close()
	end
	MOCK.uiParentSize = { 1280, 800 }

	-- 8. Gamepad mode off: closed, nothing left (promise 11; test_padoff_clean holds the rest).
	check(B.Open(), "open before Gamepad mode goes off")
	MOCK.GamepadMode(false)
	Settle()
	check(not B.IsOpen(), "Gamepad mode off closes it")
	check(not EM.Overlay():IsShown(), "no overlay left")
	check(not B.Open(), "and it won't open")
	MOCK.GamepadMode(true)
	Settle()
end
