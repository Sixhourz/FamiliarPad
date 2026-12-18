-- Edit Mode's panel, Pieces and Layout (board EditModePanel, docs/SPEC.md "Edit Mode panel and Layouts"):
-- Square with nothing in hand opens it; a tick takes a piece's box away or brings it back; Layout
-- switches the game's layouts (asking first with changes made), New, Copy, Rename and Delete them;
-- FamiliarPad's own places are kept with each layout; a profile names the layout it was saved with.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
end

function Run(ns)
	local UI = ns.UI
	local EM, Panel, Layouts = UI.EditMode, UI.EditPanel, ns.Layouts
	MOCK.editModeLayouts = { activeLayout = 1, layouts = {} }
	-- (The game's own words, globalstrings enUS 1.60.1: its %s is the plus picture.)
	HUD_EDIT_MODE_NEW_LAYOUT = "%s |cnPURE_GREEN_COLOR:New Layout|r"

	-- A row's words as read: no pictures, no colour codes.
	local function Plain(words)
		return (tostring(words):gsub("|A.-|a%s*", ""):gsub("|cn[^:]*:", ""):gsub("|r", ""))
	end

	local function Names()
		local names = {}
		for _, entry in ipairs((Layouts.List())) do
			table.insert(names, entry.name)
		end
		return table.concat(names, ", ")
	end
	local function InUse()
		local entry = Layouts.InUse()
		return entry and entry.name
	end
	-- The row and column of an item in the panel.
	local function Tick(key)
		local st = Panel.State()
		for index, row in ipairs(st.rows) do
			for col, item in ipairs(row.items or {}) do
				if item.key == key then
					st.at, st.col = index, col
					return item
				end
			end
		end
	end
	-- Open the Layout list and choose an entry by its words.
	local function Choose(words)
		local st = Panel.State()
		st.at, st.col = 1, 1
		MOCK.Pad("PAD1")
		check(st.list ~= nil, "set up: the Layout list for " .. words)
		local at
		for index, entry in ipairs(st.list and st.list.entries or {}) do
			if Plain(entry.words) == words then at = index end
		end
		check(at ~= nil, "the list has " .. words)
		st.list.at = at or 1
		MOCK.Pad("PAD1")
		MOCK.Flush()
	end

	-- Square with nothing in hand: the panel; the prompts' head steps aside.
	check(EM.Enter(), "Edit Mode opens")
	MOCK.Pad("PAD3")
	MOCK.Flush()
	check(Panel.Shown(), "Square: Pieces and Layout")
	check(ns.ScreenIsOpen("Edit Mode"), "inside Edit Mode")
	check(not EM.Overlay().head:IsShown(), "the head hides while it shows")
	local st = Panel.State()
	local kinds = {}
	for _, row in ipairs(st.rows) do
		if row.kind == "head" then table.insert(kinds, row.words) end
	end
	equal(kinds[1], "FamiliarPad", "FamiliarPad's own group first")
	equal(st.rows[1].kind .. " " .. st.rows[2].kind .. " " .. st.rows[3].kind, "layout grid snap", "Layout, Show Grid, Snap on top")

	-- Untick the Ring: its box goes, kept; tick it: back.
	local ring = ns.Piece("ring")
	check(EM.State().boxes[ring] ~= nil, "set up: the Ring has a box")
	check(Tick("ring"), "the Ring is in the panel")
	MOCK.Pad("PAD1")
	equal(ns.db.layout.ticks.ring, false, "Cross: unticked, kept")
	check(EM.State().boxes[ring] == nil, "and its box is gone")
	Tick("ring")
	MOCK.Pad("PAD1")
	check(ns.db.layout.ticks.ring and EM.State().boxes[ring] ~= nil, "ticked: its box is back")

	-- LB / RB: the group before or after, from any row of a group.
	local function GroupOf(at)
		while at > 1 and st.rows[at].kind ~= "head" do at = at - 1 end
		return st.rows[at].kind == "head" and st.rows[at].group or nil
	end
	local heads = {}
	for index, row in ipairs(st.rows) do
		if row.kind == "head" then table.insert(heads, index) end
	end
	check(#heads >= 2, "set up: two groups or more")
	st.at, st.col = 1, 1
	MOCK.Pad("PADRSHOULDER")
	equal(st.at, heads[1] + 1, "RB from the top: the first group's first row")
	MOCK.Pad("PADRSHOULDER")
	equal(st.at, heads[2] + 1, "RB: the next group")
	if st.rows[st.at + 1] and st.rows[st.at + 1].kind ~= "head" then
		st.at = st.at + 1 -- (a later row of the same group)
	end
	MOCK.Pad("PADLSHOULDER")
	equal(GroupOf(st.at), st.rows[heads[1]].group, "LB from a later row: the group before, not this one's top")
	MOCK.Pad("PADLSHOULDER")
	equal(st.at, 1, "LB before the first group: the top row")

	-- Show Grid and its size on the same row.
	st.at, st.col = 2, 1
	local grid = ns.db.layout.grid
	MOCK.Pad("PAD1")
	equal(ns.db.layout.grid, not grid, "Cross on Show Grid flips it")
	MOCK.Pad("PADDRIGHT")
	equal(st.col, 2, "Right: Grid Size")
	local size = ns.db.layout.gridSize or 40
	MOCK.Pad("PADDRIGHT")
	equal(ns.db.layout.gridSize, math.min(100, size + 10), "Right on Grid Size: 10 bigger")
	ns.db.layout.grid = grid

	-- Layouts: the presets are the game's; Rename and Delete are greyed there.
	st.at, st.col = 1, 1
	MOCK.Pad("PAD1")
	check(st.list ~= nil, "Cross on Layout: the list")
	local words, off = {}, {}
	for _, entry in ipairs(st.list.entries) do
		table.insert(words, Plain(entry.words))
		if entry.off then table.insert(off, Plain(entry.words)) end
	end
	equal(table.concat(words, ", "), "Modern, Classic, New Layout, Copy Layout, Rename Layout, Delete Layout, Share Layout, Import Layout",
		"the game's layouts, then what to do")
	equal(table.concat(off, ", "), "Rename Layout, Delete Layout", "a preset can't be renamed or deleted")
	-- New Layout as the game words it (EditModeLayoutManagerUtil.GetNewLayoutText): the plus, never "%s".
	local newWords = st.list.entries[3].words
	check(not newWords:find("%s", 1, true), "New Layout: no %s left in it (" .. newWords .. ")")
	contains(newWords, "|A:editmode-new-layout-plus:0:0|a", "New Layout: the game's plus picture")
	MOCK.Pad("PAD2")
	check(st.list == nil and Panel.Shown(), "B closes the list only")

	-- (A place set outside Edit Mode, as a saved one would be.)
	local function PlaceBar(x)
		EM.Leave(true)
		ns.db.bar.at = { x = x, y = 22 }
		EM.Enter()
		MOCK.Pad("PAD3")
		st = Panel.State()
	end

	-- New Layout: made, in use, and FamiliarPad's places for the one before are kept.
	-- (In the game, OnLayoutAdded's activate left the old layout in use, seen 17 Dec: the stand-in does the same here.)
	local added = C_EditMode.OnLayoutAdded
	C_EditMode.OnLayoutAdded = function(index) return added(index, false) end
	PlaceBar(11)
	Choose("New Layout")
	C_EditMode.OnLayoutAdded = added
	equal(Names(), "Modern, Classic, Layout 1", "New Layout: Layout 1")
	equal(InUse(), "Layout 1", "and in use")
	equal(ns.db.layoutInUse, "Layout 1", "FamiliarPad follows it")
	check(ns.db.layoutPlaces.Modern and ns.db.layoutPlaces.Modern.bar, "Modern's places kept")

	-- Places per layout: move the bar in Layout 1, switch to Modern and back.
	PlaceBar(300)
	Choose("Modern")
	equal(InUse(), "Modern", "switched to Modern")
	equal(ns.db.bar.at and ns.db.bar.at.x, 11, "the bar is where it was in Modern")
	Choose("Layout 1")
	equal(ns.db.bar.at and ns.db.bar.at.x, 300, "and back where it was in Layout 1")

	-- A switch made in the game's own Edit Mode is followed too.
	C_EditMode.SetActiveLayout(1)
	MOCK.Flush()
	equal(ns.db.layoutInUse, "Modern", "the game's own switch is followed")
	equal(ns.db.bar.at and ns.db.bar.at.x, 11, "with Modern's places")
	Choose("Layout 1")

	-- The sticks move nothing behind the panel.
	local picked = EM.State().at
	EM.Stick("Right", 1, 0, 1)
	EM.Stick("Left", 1, 0, 1)
	for _ = 1, 10 do EM.Update(0.1) end
	EM.Stick("Right", 0, 0, 0)
	EM.Stick("Left", 0, 0, 0)
	equal(EM.State().at, picked, "the sticks pick nothing while the panel shows")

	-- With changes made: the switch asks first; B keeps them and stays.
	Panel.Hide()
	EM.Focus("bags")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDLEFT")
	MOCK.Pad("PAD1")
	check(EM.Changes() > 0, "set up: a change")
	MOCK.Pad("PAD3")
	st = Panel.State()
	Choose("Classic")
	check(st.ask ~= nil, "a switch with changes made asks first")
	contains(st.ask and st.ask.text or "", "Changes: 1", "saying how many")
	MOCK.Pad("PAD2")
	equal(InUse(), "Layout 1", "B: no switch")
	check(EM.Changes() > 0, "and the change is still there")
	Choose("Classic")
	MOCK.Pad("PAD1")
	MOCK.Flush()
	equal(InUse(), "Classic", "Cross: switched")
	equal(EM.Changes(), 0, "the changes put back first")
	Choose("Layout 1")

	-- Rename: a name box; an empty or taken name is refused, in the game's words.
	Choose("Rename Layout")
	local box = UI.TextBox()
	check(box:IsShown(), "Rename Layout: the text box")
	-- (In front: it was drawn behind the panel, in the overlay's strata, seen 17 Dec. A frame takes its
	-- nearest strata set.)
	local RANK = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
	local function Rank(frame)
		while frame do
			if frame.strata then return RANK[frame.strata] end
			frame = frame:GetParent()
		end
		return RANK.MEDIUM
	end
	check(Rank(box) > Rank(Panel.Frame()), "the name box is drawn over the panel and the overlay")
	-- (One line, the old name in it and selected, as the game's rename dialog; not the big paste box, seen 17 Dec.)
	check(box.name:IsShown() and not box.edit:GetParent():IsShown(), "one line to type in, not the big box")
	equal(box.name:GetText(), "Layout 1", "starting on the old name")
	check(box:GetWidth() <= 420 and box:GetHeight() <= 150, "a small box: " .. box:GetWidth() .. " x " .. box:GetHeight())
	contains(box.hints:GetText(), "Save", "its {bottom} says Save")
	MOCK.Pad("PAD3")
	check(box:IsShown() and Panel.Shown(), "the panel leaves the pad to it")
	box.name:SetText("Modern")
	MOCK.Pad("PAD1")
	check(st.said ~= nil and InUse() == "Layout 1", "a taken name is refused: " .. tostring(st.said))
	Choose("Rename Layout")
	box.name:SetText("  Raid  ")
	MOCK.Pad("PAD1")
	MOCK.Flush()
	equal(InUse(), "Raid", "renamed, spaces trimmed")
	equal(ns.db.layoutInUse, "Raid", "FamiliarPad follows the name")
	check(ns.db.layoutPlaces["Layout 1"] == nil, "and its places go with it")

	-- Copy: a copy of the one in use, named after it.
	Choose("Copy Layout")
	equal(Names(), "Modern, Classic, Raid, Raid Copy", "Copy Layout: Raid Copy")
	equal(InUse(), "Raid Copy", "in use")
	equal(ns.db.bar.at and ns.db.bar.at.x, 300, "with Raid's places")

	-- At most 5 of the add-on's own: the game's limit, in its words, said before anything is put back.
	for _ = 1, 3 do Choose("New Layout") end
	equal(#C_EditMode.GetLayouts().layouts, 5, "five saved layouts")
	-- (The game drops a sixth account layout without a word: New Layout did nothing in the author's game,
	-- 18 Dec, with five. The limit is per kind, so the sixth is this character's, as the game's own New
	-- Layout dialog can make.)
	local before = MOCK.editModeLayouts.activeLayout
	Choose("New Layout")
	local saved = C_EditMode.GetLayouts().layouts
	equal(#saved, 6, "with five account layouts, New Layout still makes one")
	equal(saved[6].layoutType, Enum.EditModeLayoutType.Character, "this character's, as the account's are full")
	equal(InUse(), saved[6].layoutName, "and in use")
	for n = 2, 5 do
		table.insert(MOCK.editModeLayouts.layouts, { layoutName = "Mine " .. n, layoutType = Enum.EditModeLayoutType.Character, systems = {} })
	end
	C_EditMode.SetActiveLayout(before)
	MOCK.Flush()
	Panel.Hide()
	EM.Focus("bags")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDLEFT")
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD3")
	st = Panel.State()
	local made = EM.Changes()
	check(made > 0, "set up: a change")
	Choose("New Layout")
	equal(#C_EditMode.GetLayouts().layouts, 10, "five of each kind: no eleventh")
	check(st.ask == nil and st.said ~= nil, "saying why, with no question: " .. tostring(st.said))
	local note = Panel.Frame().note
	local r, g = note:GetTextColor()
	check(note:GetText() == st.said and r > 0.9 and g > 0.7, "in yellow, so it reads as an answer")
	equal(EM.Changes(), made, "and the changes are kept")
	for _ = 1, 5 do
		table.remove(MOCK.editModeLayouts.layouts)
	end

	-- Delete with changes made says they are put back; a click elsewhere is never its yes.
	Choose("Delete Layout")
	contains(st.ask and st.ask.text or "", "Changes: " .. made, "Delete names the changes it puts back")
	local before = Names()
	local line = Panel.Frame().lines[3]
	line.cells[1]:GetScript("OnClick")(line.cells[1], "LeftButton")
	check(st.ask ~= nil and Names() == before, "a click on another row while it asks: nothing deleted")
	MOCK.Pad("PAD2")
	check(st.ask == nil and Names() == before, "B: nothing deleted")

	-- The rows made again with fewer: the cursor stays on a row.
	st.at = #st.rows
	ns.SetPieceTicked("ring", true)
	local rows = st.rows
	st.rows = { rows[1], rows[2], rows[3] }
	ns.Send("EDIT_LAYOUTS_UPDATED")
	check(st.rows[st.at] ~= nil and st.rows[st.at].kind ~= "head", "after the rows change, the cursor is on a row")
	EM.Leave(true)
	EM.Enter()
	MOCK.Pad("PAD3")
	st = Panel.State()

	-- Delete: asks; Cross deletes; the preset is in use after.
	Choose("Raid Copy")
	Choose("Delete Layout")
	contains(st.ask and st.ask.text or "", "Delete Raid Copy?", "Delete asks first")
	MOCK.Pad("PAD1")
	MOCK.Flush()
	check(not Names():find("Raid Copy", 1, true), "deleted")

	-- In a fight the panel does nothing.
	Choose("Raid")
	MOCK.EnterCombat()
	check(not EM.IsOpen(), "a fight closes Edit Mode")
	MOCK.LeaveCombat()
	check(not Panel.Shown(), "and the panel with it")

	-- Save and Exit from a preset: the game's pieces go to the "FamiliarPad" layout, and FamiliarPad's
	-- own places as saved go with it (not the ones kept for it before).
	EM.Enter()
	MOCK.Pad("PAD3")
	st = Panel.State()
	Choose("Modern")
	Panel.Hide()
	EM.Leave(true)
	EM.Enter()
	ns.db.layoutPlaces.FamiliarPad = { bar = { at = { x = -500, y = 0 } } }
	local bar = ns.Piece("bar")
	EM.Focus("bar")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD1")
	local barAt = ns.db.bar.at and ns.db.bar.at.x
	EM.Focus("target")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD1")
	EM.Save()
	MOCK.Flush()
	equal(InUse(), "FamiliarPad", "saved from a preset: the FamiliarPad layout in use")
	check(barAt ~= nil and ns.db.bar.at and ns.db.bar.at.x == barAt, "the bar stays where it was saved")
	check(bar ~= nil, "the bar piece")
	for _, entry in ipairs((Layouts.List())) do
		if entry.name == "Raid" then Layouts.Use(entry.index) end
	end
	MOCK.Flush()

	-- A profile keeps the layout's name and switches to it.
	local snapshot = ns.Snapshot()
	equal(snapshot.layout.name, "Raid", "a profile names the layout in use")
	C_EditMode.SetActiveLayout(2)
	MOCK.Flush()
	equal(InUse(), "Classic", "set up: another layout")
	ns.ApplyProfile(snapshot, "test")
	MOCK.Flush()
	equal(InUse(), "Raid", "putting the profile in switches to its layout")
	snapshot.layout.name = "Gone"
	ns.ApplyProfile(snapshot, "test")
	MOCK.Flush()
	equal(InUse(), "Raid", "a layout that isn't there any more: no switch")

	-- The panel passes the layout check and is whole at every size.
	for _, screen in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = screen
		EM.Enter()
		MOCK.Pad("PAD3")
		MOCK.Flush()
		MOCK.ResolveLayout()
		local frame = Panel.Frame()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
			check(false, ("panel at %dx%d: %s"):format(screen[1], screen[2], problem.text))
		end
		for _, problem in ipairs(UI.CheckOnScreen({ frame, frame.tab })) do
			check(false, ("panel at %dx%d: %s"):format(screen[1], screen[2], problem.text))
		end
		check(frame.tab:IsShown(), ("its prompts under it at %dx%d"):format(screen[1], screen[2]))
		MOCK.Pad("PAD2")
		check(not Panel.Shown() and not frame.tab:IsShown() and EM.IsOpen(), ("B closes the panel only at %dx%d"):format(screen[1], screen[2]))
		EM.Leave(true)
	end
	MOCK.uiParentSize = { 1920, 1080 }
	rawset(_G, "HUD_EDIT_MODE_NEW_LAYOUT", nil)
end
