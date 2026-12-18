-- A bar layout from nothing, more of the game's art, the Diamond Frame, the four whole bars, and the experience
-- bar's own place (17 Dec; project files FamiliarPad/bar-builder/BRIEF-NEW-BAR.md, its promises):
--   1  an empty bar layout saves, picks and draws nothing without an error, in play and in Customize Bar
--   2  New Button Layout makes one under the typed name, never over a name in use; Undo takes exactly it away
--   4  a starter under the pointer is never saved; chosen, it is saved once; leaving the list drops the trial
--   5  More Buttons adds and takes away exactly its buttons, the others in place, each showing its action
--   6  every new piece draws at its size and flips where Flip is offered
--   7  no Bar Frame anywhere: ready-made, imported, the plaque (saved: test_barlayouts_upgrade7.lua)
--   9  the new lists pass the layout check at 1280x800, 1920x1080 and 3440x1440
--   10 Heavy Bronze, Battle Bar, Dragon and Stone Row: drawn without overlap at the three sizes, inside the
--      screen, showing the held set's actions, duplicated and customized; no setting held
--   11 moving the experience bar in Edit Mode on Classic keeps it there; the bar layout is untouched
--   12 Place back to Button Layout's Spot: on the spot, its width, following the bar
--   13 The Game's Bars on Classic sticks; no pick changes it back
-- (3, the last group and the question on leaving, is in test_barbuilder.lua; 8 in test_padoff_clean.lua.)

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

local function Find(page, label)
	for index, row in ipairs(page.rows) do
		if row.label == label then
			return row, index
		end
	end
end

function Run(ns)
	local UI, M, E, K = ns.UI, ns.BarLayouts, ns.BarEdit, ns.BarKeep
	local B, EM, Bar, PB = UI.BarBuilder, UI.EditMode, UI.Bar, UI.ProgressBars
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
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
		for index, row in ipairs(B.State().panel and B.State().panel.rows or {}) do
			if row.label == label then
				return index, row
			end
		end
	end
	local function Labels()
		local labels = {}
		for _, row in ipairs(B.State().panel.rows) do
			labels[#labels + 1] = row.label
		end
		return table.concat(labels, ", ")
	end
	local function GoTo(label)
		local want = Row(label)
		check(want ~= nil, "the panel has " .. label)
		local guard = 0
		while want and B.State().panel.at ~= want and guard < 40 do
			MOCK.Pad("PADDDOWN")
			guard = guard + 1
		end
	end
	local function Said()
		return EM.Overlay().say:GetText() or ""
	end
	local function Hint(spot)
		for _, hint in ipairs(EM.hints or {}) do
			if hint[1] == spot then return hint[2] end
		end
	end
	-- Edges on the screen, in UIParent's units.
	local function Edges(frame)
		local k = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
		return frame:GetLeft() * k, frame:GetRight() * k, frame:GetTop() * k, frame:GetBottom() * k
	end
	local function Overlap(a, b)
		local al, ar, at, ab = Edges(a)
		local bl, br, bt, bb = Edges(b)
		return math.min(ar, br) - math.max(al, bl) > 1 and math.min(at, bt) - math.max(ab, bb) > 1
	end
	local function Piece(id)
		for _, piece in ipairs(ns.PIECES) do
			if piece.id == id then return piece end
		end
	end
	-- (The twin has no atlas sizes of its own for the new pieces: each as the gallery lists it, from its own
	-- corner of a sheet, so the drawing's shape and flip can be read back.)
	for index, entry in ipairs(M.ART) do
		if entry.atlas and not entry.stretch and not C_Texture.GetAtlasInfo(entry.atlas) then
			MOCK.atlasInfo[entry.atlas] = { file = 9000 + index, width = entry.w, height = entry.h,
				leftTexCoord = 0.1, rightTexCoord = 0.3, topTexCoord = 0.2, bottomTexCoord = 0.4 }
		end
	end

	-- 2 and 1. New Button Layout, on Interface › Bar: a free name offered, an empty layout opened in Customize Bar.
	M.Pick("Row")
	M.Copy("Row", "My Bar")
	local myBar = Text(M.Get("My Bar"))
	UI.Open("Interface", "Bar")
	local page = UI.CurrentPage()
	page:Show()
	local new = Find(page, "New Button Layout")
	check(new ~= nil and UI.RowShown(new), "Your Button Layouts has New Button Layout")
	local _, newAt = Find(page, "New Button Layout")
	local _, dupAt = Find(page, "Duplicate")
	check(newAt < dupAt, "first under Your Button Layouts, before Duplicate")
	equal(new.get(), "Start Empty \226\128\186", "its value: Start Empty ›")
	new.open()
	local box = UI.TextBox()
	check(box:IsShown() and box.name:IsShown(), "the one-line name box")
	equal(box.title:GetText(), "New Button Layout", "titled New Button Layout")
	equal(box.name:GetText(), "My Bar 2", "a free name offered: My Bar is taken")
	check(box.hints:GetText():find("Create", 1, true) ~= nil, "its button says Create")
	box.name:SetText("My Bar")
	box.name:GetScript("OnEnterPressed")(box.name) -- (Enter, as typed)
	Settle()
	check(not box:IsShown(), "the name box closes")
	equal((M.Current()), "My Bar 2", "a name in use typed: the next free one, never over it")
	equal(Text(M.Get("My Bar")), myBar, "My Bar is as it was")
	equal(#M.Get("My Bar 2").pieces, 0, "the new bar layout is empty")
	check(B.IsOpen(), "Customize Bar opens on it")
	equal(B.State().panel and B.State().panel.title, "Add Piece", "Add Piece opens by itself")
	equal(Labels(), "Group, Art, Menu Buttons, Bag Buttons, Held Buttons Plaque", "Add Piece: Group, Art, then the extras")
	check(Row("Experience Bar") == nil, "never the Experience Bar")
	local _, menuRow = Row("Menu Buttons")
	equal(menuRow.get(), "Add", "an extra not on the bar: Add")
	equal(EM.State().pieces[1].name, "Empty Button Layout", "one box on an empty bar layout, Empty Button Layout")
	check(EM.State().pieces[2] == nil or not B.Owns(EM.State().pieces[2]), "and no other of the bar's")
	local drew = pcall(function()
		Bar.Update(true)
		MOCK.Triggers(true, false)
		Bar.Update(false)
		MOCK.Triggers(false, false)
		Bar.Update(false)
	end)
	check(drew, "the empty bar draws in Customize Bar without an error")
	-- (Quick Bind, the Edit Mode box and the list's preview on an empty bar layout: nothing to show, no error.)
	B.Close()
	EM.Leave(true) -- (out of the bar, then out of Edit Mode)
	Settle()
	local quiet = pcall(function()
		UI.QuickBind.Enter()
		Settle()
		UI.QuickBind.Leave(true)
		Settle()
		M.Preview("My Bar 2")
		Bar.Update(true)
		M.Preview(nil)
		local box = Bar.Box()
		check(box ~= nil, "the bar still has its Edit Mode box")
	end)
	check(quiet, "Quick Bind, the box and the preview on an empty bar layout: no error")
	check(B.Open(), "Customize Bar again on the empty bar layout")
	Settle()
	MOCK.Pad("PAD2")
	contains(EM.Overlay().head.line:GetText() or "", "Nothing on this Button Layout yet.", "the line: nothing on it yet")
	equal(Hint("top"), "Add Piece", "Triangle: Add Piece")
	equal(Hint("right"), "Back", "Circle: Back")
	local _, why = K.UndoLeft()
	equal(why, "New Button Layout", "Undo is kept for New Button Layout")

	-- 4. Add Group: the starter under the pointer is drawn, never saved; B drops it; A saves it once.
	MOCK.Pad("PAD4")
	GoTo("Group")
	MOCK.Pad("PAD1")
	equal(B.State().panel.title, "Add Group", "Group: the starters")
	equal(Labels(), "Both Diamonds, Face Buttons, {dpad}, Row of Eight, Row of Twelve, Grid", "the starters (no group to copy yet)")
	check(Bar.testing ~= nil and Count(Bar.testing, "group") == 1, "the starter under the pointer is drawn on the bar")
	equal(#M.Get("My Bar 2").pieces, 0, "and never saved")
	MOCK.Pad("PADDDOWN")
	equal(Text(Bar.testing.pieces[1].use), Text({ "left", "top", "bottom", "right" }), "down: Face Buttons drawn in its place")
	equal(#M.Get("My Bar 2").pieces, 0, "still nothing saved")
	MOCK.Pad("PAD2")
	check(Bar.testing == nil, "leaving the list drops the trial")
	equal(#M.Get("My Bar 2").pieces, 0, "nothing saved")
	GoTo("Group")
	MOCK.Pad("PAD1")
	GoTo("Row of Twelve")
	MOCK.Pad("PAD1")
	Settle()
	check(Bar.testing == nil, "chosen: the trial goes")
	equal(Count(M.Get("My Bar 2"), "group"), 1, "chosen: saved once")
	local twelve = M.Get("My Bar 2").pieces[1]
	equal(#M.Buttons(twelve), 12, "a row of twelve")
	equal(E.MorePick(twelve), "all", "with {lb} {rb} {l3} {r3}")
	equal(E.ButtonsPick(twelve), "both", "Buttons doesn't read Custom for them")
	check(B.State().panel == nil, "the lists close")
	equal(select(2, K.UndoLeft()), "New Button Layout", "the change keeps New Button Layout's Undo, which names it")
	-- A Copy: the group the pointer is on, under it, never over it.
	MOCK.Pad("PAD4")
	GoTo("Group")
	MOCK.Pad("PAD1")
	GoTo("A Copy")
	check(Bar.testing ~= nil and Count(Bar.testing, "group") == 2, "A Copy drawn as a trial")
	MOCK.Pad("PAD1")
	Settle()
	equal(Count(M.Get("My Bar 2"), "group"), 2, "A Copy saved")
	local copyGroup = M.Get("My Bar 2").pieces[2]
	check(copyGroup.y < twelve.y - 40, "the copy under the first, clear of it")
	MOCK.Pad("PAD2")
	Settle()
	check(not B.IsOpen() and not UI.ConfirmShown(), "Circle with groups: Customize Bar closes, nothing asked")
	-- Undo takes exactly the new bar layout away.
	UI.Open("Interface", "Bar")
	page = UI.CurrentPage()
	page:Show()
	local undo = Find(page, "Undo")
	contains(undo.get(), "New Button Layout", "the Undo row names New Button Layout")
	undo.open()
	check(M.Get("My Bar 2") == nil, "Undo: the new bar layout is gone")
	equal(Text(M.Get("My Bar")), myBar, "My Bar stays as it was")
	equal((M.Current()), "Row", "and Row is in use again")
	M.Delete("My Bar")
	if UI.WindowScreen.IsOpen() then UI.Toggle() end

	-- 5. More Buttons: exactly its buttons, the others where they were, each showing its action.
	local group = { kind = "group", id = 1, shows = "", shown = "always", start = "forever", x = 0, y = 0 }
	local function Places(g)
		local places = {}
		for _, button in ipairs(M.Buttons(g)) do
			places[button.key] = button.x .. "," .. button.y
		end
		return places
	end
	local function Has(g)
		local list = {}
		for _, button in ipairs(M.Buttons(g)) do
			list[#list + 1] = button.b
		end
		table.sort(list)
		return table.concat(list, " ")
	end
	local before = Places(group)
	E.SetMorePick(group, "shoulders")
	equal(Has(group), "bottom dleft down dright lb left rb right top up", "{lb} {rb}: those two added")
	E.SetMorePick(group, "sticks")
	equal(Has(group), "bottom dleft down dright l3 left r3 right top up", "{l3} {r3}: those two, the shoulders gone")
	E.SetMorePick(group, "all")
	equal(E.MorePick(group), "all", "all four")
	for key, place in pairs(before) do
		equal(Places(group)[key], place, "the others keep their places: " .. key)
	end
	equal(E.ButtonsPick(group), "both", "Buttons still reads {dpad} and Face")
	M.Save("More", { version = 1, pieces = { group } })
	M.Pick("More")
	ns.SetBind("", "lb", "combat", { kind = "spell", id = 20154 })
	Bar.Refresh()
	local lb = Bar.bars[""].slots.lb
	check(lb ~= nil and lb:IsShown() and lb.icon:IsShown() and lb.label:GetText() == "", "an added {lb} shows its bound action")
	ns.SetBind("", "lb", "combat", nil)
	-- Through Settings: More Buttons steps None, {lb} {rb}, {l3} {r3}, all four.
	check(B.Open(), "Customize Bar on More")
	EM.Focus("bb.group.1")
	MOCK.Pad("PAD3")
	GoTo("More Buttons")
	local _, moreRow = Row("More Buttons")
	equal(moreRow.get(), "{lb} {rb} {l3} {r3}", "the row reads all four")
	MOCK.Pad("PADDRIGHT")
	equal(E.MorePick(M.Get(B.State().name).pieces[1]), "none", "right: None, saved")
	equal(Has(M.Get(B.State().name).pieces[1]), "bottom dleft down dright left right top up", "back to the eight")
	MOCK.Pad("PADDRIGHT")
	equal(E.MorePick(M.Get(B.State().name).pieces[1]), "shoulders", "right: {lb} {rb}")
	B.Close()
	EM.Leave(true) -- (out of the bar, then out of Edit Mode)
	M.Pick("Row")
	M.Delete("More")

	-- 6. The gallery: by kind, each piece at its size, flipped where Flip is offered.
	local kinds = {}
	for _, kind in ipairs(M.ART_KINDS) do
		kinds[#kinds + 1] = kind.name .. " " .. #M.ArtOfKind(kind.key)
	end
	equal(table.concat(kinds, ", "), "End Caps 6, Frames and Backings 9, Dividers 5, Ornaments 7", "the four kinds")
	check(M.ArtOf("frame") == nil, "Bar Frame has left the gallery")
	check(M.CanFlip("diamond") and not M.ArtOf("diamond").stretch, "Diamond Box at its own size, and it flips")
	for _, entry in ipairs(M.ART) do
		local flip = M.CanFlip(entry.key)
		local piece = { kind = "art", id = 2, art = entry.key, x = 0, y = 0, flip = flip or nil }
		if entry.stretch then
			piece.w, piece.h = entry.w, entry.h
		end
		local ok = M.Save("Art Test", { version = 1, pieces = { { kind = "group", id = 1, shows = "" }, piece } })
		check(ok, "saved with " .. entry.key)
		M.Pick("Art Test")
		Bar.Update(true)
		local drawn = Bar.arts[1]
		check(drawn ~= nil and drawn:IsShown(), "drawn: " .. entry.name)
		if drawn then
			check(math.abs(drawn:GetWidth() - entry.w) < 0.5 and math.abs(drawn:GetHeight() - entry.h) < 0.5,
				("%s at its size, %dx%d (%.0fx%.0f)"):format(entry.name, entry.w, entry.h, drawn:GetWidth(), drawn:GetHeight()))
			if flip then
				local left, right = drawn.texture:GetTexCoord()
				local info = C_Texture.GetAtlasInfo(entry.atlas)
				check(left == info.rightTexCoord and right == info.leftTexCoord, "flipped: " .. entry.name)
			end
		end
	end
	-- The Diamond Frame: nine parts of the game's DiamondMetal set over the dark middle, its corners 40, never
	-- more than half the frame.
	M.Save("Art Test", { version = 1, pieces = { { kind = "group", id = 1, shows = "" },
		{ kind = "art", id = 2, art = "diamondframe", w = 400, h = 100 }, { kind = "art", id = 3, art = "diamondframe", y = 200, w = 400, h = 56 } } })
	Bar.Update(true)
	local tall, short = Bar.arts[1], Bar.arts[2]
	equal(tall.parts.topLeft:GetAtlas(), "UI-Frame-DiamondMetal-CornerTopLeft", "the Diamond Frame's corner")
	equal(tall.parts.left:GetAtlas(), "!UI-Frame-DiamondMetal-EdgeLeft", "and its edge")
	equal(tall.parts.center:GetAtlas(), "UI-HUD-ActionBar-Frame-Background-NineSlice-Center", "the dark middle under it")
	equal(tall.parts.topLeft:GetWidth(), 40, "corners 40 on a bar")
	check(short.parts.topLeft:GetHeight() <= 28, "corners at most half a frame 56 high")
	M.Pick("Row")
	M.Delete("Art Test")

	-- 7. No Bar Frame: the ready-made ones, an old code, the plaque.
	for _, name in ipairs(M.READY_ORDER) do
		for _, piece in ipairs(M.Get(name).pieces) do
			check(piece.art ~= "frame", name .. ": no Bar Frame")
		end
	end
	local arts = {}
	for _, piece in ipairs(M.Get("Classic").pieces) do
		if piece.kind == "art" then arts[#arts + 1] = piece.art end
	end
	equal(table.concat(arts, " "), "diamondframe diamondframe diamondframe gryphon gryphon", "Classic: three Diamond Frames, two gryphons")
	local old = K.PREFIX .. ns.EncodeText({ name = "Old Code", layout = { version = 1, experience = "padline", pieces = {
		{ kind = "group", id = 1, shows = "" }, { kind = "art", id = 2, art = "frame", w = 300, h = 60 } } } })
	equal(K.Import(old), "Old Code", "an old code with Bar Frame imports")
	equal(M.Get("Old Code").pieces[2].art, "diamondframe", "its Bar Frame comes in as the Diamond Frame")
	check(M.Get("Old Code").experience == nil, "its old choice of experience bar is not kept")
	K.Undo()
	M.Pick("Gryphon Row")
	Bar.Update(true)
	local plaque = Bar.extras.plaqueHolder
	equal(plaque.parts.topLeft:GetAtlas(), "UI-Frame-DiamondMetal-CornerTopLeft", "the plaque wears the Diamond Frame")

	-- 10. The four whole bars, after Cross Hotbar: ten in all.
	equal(table.concat(M.READY_ORDER, ", "),
		"Cross, Row, Compact, Gryphon Row, Classic, Cross Hotbar, Heavy Bronze, Battle Bar, Dragon, Stone Row", "ten ready-made")
	ns.SetBind("", "bottom", "combat", { kind = "spell", id = 20154 })
	ns.SetBind("LT", "bottom", "combat", { kind = "spell", id = 635 })
	M.Pick("Cross")
	Bar.Apply()
	Bar.Update(true)
	Settle()
	local ltBottom = Bar.bars.LT.slots.bottom.id
	for _, size in ipairs({ { 1280, 800 }, { 1920, 1080 }, { 3440, 1440 } }) do
		MOCK.uiParentSize = size
		UI.FitAgain()
		for _, name in ipairs({ "Heavy Bronze", "Battle Bar", "Dragon", "Stone Row" }) do
			local where = ("%s at %dx%d"):format(name, size[1], size[2])
			M.Pick(name)
			Bar.Apply()
			Bar.Update(true)
			Settle()
			equal(#M.Held(), 0, where .. ": holds no setting")
			local face = Bar.bars[""]
			check(face and face:IsShown(), where .. ": its group shows")
			local slot = face.slots.bottom
			check(slot.icon:IsShown(), where .. ": a slot shows its action")
			local shown = 0
			for _, art in ipairs(Bar.arts) do
				shown = shown + (art:IsShown() and 1 or 0)
			end
			equal(shown, Count(M.Get(name), "art"), where .. ": every art piece drawn")
			-- Inside the screen.
			local l, r, t, b = Edges(Bar.root)
			check(l >= -1 and r <= size[1] + 1 and b >= -1 and t <= size[2] + 1,
				("%s: inside the screen (%.0f..%.0f, %.0f..%.0f)"):format(where, l, r, b, t))
			-- Nothing in front, and not the plaque, over a button.
			for _, button in pairs(face.slots) do
				if button:IsShown() then
					for _, art in ipairs(Bar.arts) do
						if art.piece.order == "front" and art.piece.art ~= "post" then
							check(not Overlap(art, button), ("%s: %s clear of a button"):format(where, art.piece.art))
						end
					end
					if Bar.extras.plaqueHolder:IsShown() then
						check(not Overlap(Bar.extras.plaqueHolder, button), where .. ": the plaque clear of the buttons")
					end
				end
			end
			-- Held: the held set's actions.
			MOCK.Triggers(true, false)
			Bar.Update(false)
			Settle()
			local held = Bar.bars.LT
			check(held and held:IsShown() and not face:IsShown(), where .. ": {lt} held, the group shows {lt}")
			local heldSlot = held and held.slots.bottom
			check(heldSlot and heldSlot.id == ltBottom and heldSlot.id ~= face.slots.bottom.id,
				("%s: with {lt}'s actions, as Cross's {lt} group shows them (%s)"):format(where, tostring(heldSlot and heldSlot.id)))
			MOCK.Triggers(false, false)
			Bar.Update(false)
		end
	end
	ns.SetBind("", "bottom", "combat", nil)
	ns.SetBind("LT", "bottom", "combat", nil)
	MOCK.uiParentSize = { 1280, 800 }
	UI.FitAgain()
	for _, name in ipairs({ "Heavy Bronze", "Battle Bar", "Dragon", "Stone Row" }) do
		local copy = M.Copy(name)
		check(copy ~= nil and M.Get(copy) ~= nil, name .. ": duplicated")
		M.Pick(name)
		check(B.Open(), name .. ": Customize Bar opens")
		EM.Focus("bb.group.3")
		MOCK.Pad("PAD3")
		GoTo("Size")
		MOCK.Pad("PADDRIGHT")
		Settle()
		equal(B.State().name, name .. " (Custom 2)", name .. ": customized as a copy")
		B.Close()
		EM.Leave(true) -- (out of the bar, then out of Edit Mode)
		check(M.Get(name .. " (Custom 2)") ~= nil and M.Ready(name), name .. ": the ready-made one never changes")
		M.Pick("Row")
		M.Delete(copy)
		M.Delete(name .. " (Custom 2)")
	end

	-- (Seen while drawing, 17 Dec: a Cross and Diamond group's box stood a little right of its buttons.)
	M.Pick("Cross")
	Bar.Apply()
	Bar.Update(true)
	Settle()
	check(B.Open(), "Customize Bar on Cross")
	local wrap
	for _, each in ipairs(EM.State().pieces) do
		if each.kind == "group" and each.pid == 1 then wrap = each end
	end
	local boxX, boxY = wrap.Get()
	local left, right, top, bottom = math.huge, -math.huge, -math.huge, math.huge
	for _, slot in pairs(Bar.bars[""].slots) do
		if slot:IsShown() then
			local l, r, t, b = Edges(slot)
			left, right, top, bottom = math.min(left, l), math.max(right, r), math.max(top, t), math.min(bottom, b)
		end
	end
	local midX, midY = (left + right) / 2 - UIParent:GetWidth() / 2, (top + bottom) / 2 - UIParent:GetHeight() / 2
	check(math.abs(boxX - midX) < 3 and math.abs(boxY - midY) < 3,
		("a group's box round its buttons (box middle %.1f, %.1f; buttons' %.1f, %.1f)"):format(boxX, boxY, midX, midY))
	local gx = M.Get("Cross").pieces[1].x
	wrap.Set(wrap, wrap.Get())
	Settle()
	equal(B.State().layout.pieces[1].x, gx, "put down where it was: its place unchanged")
	B.Close()
	EM.Leave(true) -- (out of the bar, then out of Edit Mode)
	M.Pick("Cross")
	if M.Get("Cross (Custom)") then
		M.Delete("Cross (Custom)")
	end

	-- 11 to 13. The experience bar: the player's to switch and to move; a bar layout only offers a spot.
	local xp = Piece("progress")
	M.Pick("Classic")
	PB.Apply()
	Settle()
	check(PB.OnBar() ~= nil, "Classic: the experience bar on its spot")
	check(xp.rows[1].shown(), "its Place row shows while the bar layout offers a spot")
	equal(xp.rows[1].get(), "Button Layout's Spot", "Place: Button Layout's Spot")
	local classic = Text(M.Get("Classic"))
	local undoBefore = Text(ns.char.barUndo)
	xp.Set(xp, 100, -200)
	Settle()
	equal(ns.db.progress.place, "own", "moved in Edit Mode: Own Place")
	check(PB.OnBar() == nil, "off the spot")
	local x, y = ns.MiddleOf(PB.Frame())
	check(math.abs(x - 100) < 2 and math.abs(y + 200) < 2, ("where it was put (%.0f, %.0f)"):format(x, y))
	equal(Text(ns.db.progress.at), Text({ x = 100, y = -200 }), "kept in the saved settings, over a reload")
	equal((M.Current()), "Classic", "the bar layout's pick is unchanged")
	equal(Text(M.Get("Classic")), classic, "and its data")
	check(M.Get("Classic (Custom)") == nil, "no copy made")
	equal(Text(ns.char.barUndo), undoBefore, "no Undo started")
	equal(xp.rows[1].get(), "Own Place", "Place: Own Place")
	-- 12. Back on the spot: its width, following the bar.
	xp.rows[1].change(1)
	Settle()
	check(PB.OnBar() ~= nil, "Place: Button Layout's Spot again")
	local spot = Bar.extras.experienceHolder
	local sl, sr = Edges(spot)
	local fl, fr = Edges(PB.Frame())
	check(math.abs(sl - fl) < 2 and math.abs(sr - fr) < 2, ("at the spot's width at 1280x800 (%.0f..%.0f, spot %.0f..%.0f)"):format(fl, fr, sl, sr))
	check(fl >= -1 and fr <= 1281, "inside the screen with the bar's fit")
	local barPiece = Piece("bar")
	local bx, by = barPiece.Get(barPiece)
	barPiece.Set(barPiece, bx, by + 60)
	Settle()
	local _, ny = ns.MiddleOf(PB.Frame())
	local _, sy = ns.MiddleOf(spot)
	check(math.abs(ny - sy) < 2, "the bar moved: the experience bar with it")
	barPiece.Set(barPiece, bx, by)
	Settle()
	-- In Edit Mode: a move then Put Back leaves Place as it was; the Place row moves the box with the bar.
	check(EM.Enter(), "Edit Mode opens on Classic")
	EM.Focus("progress")
	MOCK.Pad("PAD1")
	EM.MoveBy(0, 80, true)
	equal(ns.db.progress.place, "own", "moved off the spot: Own Place")
	MOCK.Pad("PAD2")
	Settle()
	check(ns.db.progress.place == nil and PB.OnBar() ~= nil, "Put Back: on the bar layout's spot again, following the bar")
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD3")
	local function OptionRow(label)
		for index, row in ipairs(EM.State().options.rows) do
			if row.label == label then return index end
		end
	end
	check(OptionRow("Width") == nil and OptionRow("Height") == nil, "on the spot: no Width or Height, the spot's size")
	EM.State().options.at = OptionRow("Place")
	MOCK.Pad("PADDRIGHT")
	Settle()
	equal(ns.db.progress.place, "own", "the Place row: Own Place")
	local px, py = ns.MiddleOf(PB.Frame())
	local held = EM.State().held
	check(math.abs(EM.State().places[held][1] - px) < 1 and math.abs(EM.State().places[held][2] - py) < 1,
		("the box goes where the Place row put it (%.0f, %.0f)"):format(px, py))
	check(OptionRow("Width") ~= nil, "Own Place: Width again")
	equal(EM.State().options.rows[EM.State().options.at].label, "Place", "the pointer stays on Place")
	EM.Leave(true)
	Settle()
	check(ns.db.progress.place == nil and PB.OnBar() ~= nil, "Exit: on the spot, as before")
	-- On Interface › Bar: Place beside the experience bar's rows, only while a spot is offered.
	UI.Open("Interface", "Bar")
	page = UI.CurrentPage()
	page:Show()
	local place = Find(page, "Place")
	check(place and UI.RowShown(place), "Interface › Bar: Place, on Classic")
	M.Pick("Cross")
	page:Show()
	check(not UI.RowShown(place), "not on Cross, which offers no spot")
	Settle()
	local ow, oh = PB.Frame():GetWidth(), PB.Frame():GetHeight()
	check(math.abs(ow - (ns.db.progress.width or 596)) < 1 and oh > 30 and not PB.Thin(),
		("Classic then Cross: its own width and full height again (%.0f x %.0f)"):format(ow, oh))
	-- 13. The Game's Bars on Classic sticks.
	M.Pick("Classic")
	Find(page, "Show").set("game")
	M.SpecChanged()
	M.Pick("Gryphon Row")
	M.Pick("Classic")
	M.SpecChanged()
	Settle()
	equal(ns.db.progress.show, "game", "The Game's Bars on Classic: no pick or login changes it back")
	check(ns.db.barHolds == nil or ns.db.barHolds.experienceBar == nil, "no experience bar hold")
	Find(page, "Show").set("padline")
	if UI.WindowScreen.IsOpen() then UI.Toggle() end

	-- 9. The new lists at the three sizes, with the longest names.
	M.Save("Lists", { version = 1, pieces = {} })
	M.Pick("Lists")
	for _, size in ipairs({ { 1280, 800 }, { 1920, 1080 }, { 3440, 1440 } }) do
		MOCK.uiParentSize = size
		UI.FitAgain()
		for _, which in ipairs({ "piece", "group", "caps", "frames", "dividers", "ornaments" }) do
			check(B.Open(), "open on the empty bar layout")
			if which == "group" then
				GoTo("Group")
				MOCK.Pad("PAD1")
			elseif which ~= "piece" then
				GoTo("Art")
				MOCK.Pad("PAD1")
				for index, kind in ipairs(M.ART_KINDS) do
					if kind.key == which then
						GoTo(kind.name)
						MOCK.Pad("PAD1")
					end
					local _ = index
				end
			end
			Settle()
			local where = ("%s at %dx%d"):format(which, size[1], size[2])
			check(B.Panel():IsShown(), where .. ": the panel shows")
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(B.Panel()))) do
				check(false, ("%s: %s"):format(where, problem.text))
			end
			for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen({ B.Panel(), EM.Overlay().head }))) do
				check(false, ("%s on screen: %s"):format(where, problem.text))
			end
			B.Close()
			EM.Leave(true) -- (out of the bar, then out of Edit Mode)
			Settle()
			check(Bar.testing == nil, where .. ": closing drops any trial")
		end
	end
	MOCK.uiParentSize = { 1280, 800 }
	UI.FitAgain()
	M.Pick("Row")
	M.Delete("Lists")

	-- New Button Layout refused (a save the model turns down): the earlier Undo is left as it was.
	if EM.State() then EM.Leave(true) end
	K.Before("Duplicate", "Row")
	local undoWas = ns.char.barUndo
	check(undoWas ~= nil, "an Undo to keep")
	local realSave = M.Save
	M.Save = function() return nil, "a test refusal" end
	UI.Open("Interface", "Bar")
	local page2 = UI.CurrentPage()
	page2:Show()
	Find(page2, "New Button Layout").open()
	local box2 = UI.TextBox()
	box2.name:SetText("Refused")
	box2.name:GetScript("OnEnterPressed")(box2.name)
	Settle()
	M.Save = realSave
	check(M.Get("Refused") == nil, "refused: nothing made")
	check(ns.char.barUndo == undoWas, "a refused New Button Layout leaves the earlier Undo as it was")
	if UI.WindowScreen.IsOpen() then UI.Toggle() end
end
