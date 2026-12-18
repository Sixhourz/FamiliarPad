-- Edit Mode: boxes for every piece, the D-pad jumps toward a piece, A picks up, the left stick
-- slides, the D-pad nudges, snapping lines up with the middle, B puts back, LT / RT size,
-- Square Settings (in hand) or the panel, Menu saves (the game's pieces into the game's own layout, a "FamiliarPad"
-- copy when a preset is in use), B leaves and puts everything back, a fight closes it.

local saves, added = MOCK.editModeSaves, MOCK.editModeAdded
local EMref

-- (Written for the Interact Prompt Off, as it was out of the box before 18 Dec: tests/test_prompt.lua
-- has it On.)
function AfterFiles(ns)
	ns.defaults.prompt.on = false
end

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
end

local function Place(piece)
	return EMref.State().places[piece]
end

function Run(ns)
	local UI = ns.UI
	local EM = UI.EditMode
	EMref = EM
	local bar, player, target = ns.Piece("bar"), ns.Piece("player"), ns.Piece("target")
	-- (The bags' box out of the way of the jumps below: the game's bag opens bottom right.)
	ns.db.bags.where = "left"
	-- (The progress bars' piece out of the way too: it sits under the bar. Its own test: test_progressbars.lua.)
	ns.db.progress.show = "game"
	-- (And Hide Chat's Activity Feed: it starts at the chat window's bottom left, under the Player Frame.
	-- Its own test: test_chathide_feed.lua.)
	ns.db.chatHide.feedAt = { x = -480, y = 120 }
	-- (And the World Map's stand-in box, the map's size in the middle: its own test, test_worldmapplace.lua.)
	ns.SetPieceTicked("worldmap", false)

	MOCK.combat = true
	check(not EM.Enter(), "Edit Mode won't open in combat")
	MOCK.combat = false

	UI.Open("Edit Mode")
	local page = UI.CurrentPage()
	local labels = {}
	for _, row in ipairs(page.rows) do labels[row.label] = row end
	check(labels["Player Frame"] and labels["Target Frame"] and labels["FamiliarPad Bar"], "the page lists the game's pieces and FamiliarPad's")
	equal(labels["Target Frame"].get(), "Open ›", "a row says what a press does")
	contains(UI.RowAbout(labels["Target Frame"]), "+300 across, +250 up", "and its About says where it is")

	UI.Select(page, 1)
	MOCK.Pad("PAD1")
	check(EM.IsOpen(), "A on Open Edit Mode opens it")
	check(not UI.window:IsShown(), "the window steps aside")
	local state = EM.State()
	equal(state.at, bar, "the first piece is chosen")
	check(state.boxes[player] and state.boxes[target] and state.boxes[bar], "every piece has a box")
	contains(state.boxes[target].name:GetText(), "Target Frame", "with its name")
	-- The bar's box takes in the {lb} and {rb} buttons over it (the author, 14 Dec: they stood outside
	-- it). (The game's shoulder picture: 42 above the Button set's middle, 50 by 45, 108 out.)
	do
		local Bar = UI.Bar
		local box, root = state.boxes[bar], Bar.root
		local bx, by = Bar.bars[""]:GetCenter()
		local scale = root:GetScale() or 1
		local reach = (by + 42 + 45) * scale
		check(Bar.extras.shoulders[1].bg:IsShown(), "set up: L1 shows")
		check(box:GetTop() and box:GetTop() >= reach - 0.5, "the bar's box reaches over L1 and R1 ("
			.. tostring(box:GetTop()) .. " vs " .. reach .. ")")
		check(box:GetTop() - reach < 2, "and no higher")
		check(box:GetLeft() <= (bx - 108 - 50) * scale + 0.5 and box:GetRight() >= (bx + 108 + 50) * scale - 0.5,
			"and their sides")
		check(math.abs(box:GetBottom() - root:GetBottom() * scale) < 1, "its bottom stays the bar's")
	end

	-- The piece picked stands out: a thick gold edge (the author, 8 Dec: clearer), the others thin.
	check(state.boxes[bar].edges.TOP:GetHeight() >= 4, "the picked box has a thick edge")
	check(state.boxes[player].edges.TOP:GetHeight() <= 1, "the others a thin one")
	-- Show Grid: R3 turns it on; lines cross the screen.
	equal(ns.db.layout.grid, false, "the grid starts off")
	MOCK.Pad("PADRSTICK")
	local overlayLines = 0
	for _, line in ipairs(UI.EditMode.GridLines and UI.EditMode.GridLines() or {}) do
		if line:IsShown() then overlayLines = overlayLines + 1 end
	end
	check(ns.db.layout.grid == true and overlayLines > 20, "R3 shows the grid: " .. overlayLines .. " lines")
	MOCK.Pad("PADRSTICK")
	equal(ns.db.layout.grid, false, "R3 again hides it")

	-- The D-pad jumps toward a piece.
	local ring = ns.Piece("ring")
	MOCK.Pad("PADDUP")
	equal(state.at, ns.Piece("castbar"), "D-pad up from the bar goes to the nearest piece above: FamiliarPad's cast bar, just above it")
	MOCK.Pad("PADDUP")
	equal(state.at, ring, "then the Ring, in the middle")
	MOCK.Pad("PADDUP")
	equal(state.at, player, "up again: Player Frame (the first of two as near)")
	MOCK.Pad("PADDRIGHT")
	equal(state.at, target, "D-pad right goes to Target Frame")
	MOCK.Pad("PADDRIGHT")
	equal(state.at, target, "nothing further right: it stays")
	EM.Stick("Right", -1, 0, 1)
	EM.Update(0.1)
	equal(state.at, player, "the right stick jumps too")
	EM.Stick("Right", 0, 0, 0)
	EM.Update(0.1)

	-- Pick up the Target Frame, slide it, nudge it.
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD1")
	equal(state.held, target, "A picks it up")
	check(state.boxes[target].ghost:IsShown(), "a grey outline marks where it was")
	MOCK.PadStick("Left", 1, 0)
	EM.Update(0.5)
	MOCK.PadStick("Left", 0, 0)
	EM.Update(0.5)
	near(Place(target)[1], 510, 1, "the left stick slides it (420 a second at full push)")
	MOCK.Pad("PADDLEFT")
	near(Place(target)[1], 509, 0.01, "the D-pad nudges it one step")
	local _, _, _, x = TargetFrame:GetPoint(1)
	near(x, 509, 0.01, "the game's frame moves with it, to show where it goes")

	-- Snapping: near the middle of the screen it lines up there.
	EM.MoveBy(-505, 0)
	equal(Place(target)[1], 0, "4 from the middle: it snaps to the middle")
	contains(EM.Overlay().lined:GetText(), "middle of the screen", "and says what it lined up with")
	MOCK.Pad("PADLSTICK")
	check(not ns.db.layout.snap, "L3 turns snapping off")
	EM.MoveBy(1, 0)
	near(Place(target)[1], 5, 0.01, "without snapping it goes exactly where pushed")
	MOCK.Pad("PADLSTICK")
	EM.MoveBy(-5, 0, true)
	MOCK.Pad("PAD1")
	equal(state.held, nil, "A puts it down")
	equal(state.changes, 1, "one change")

	-- B puts back.
	MOCK.Pad("PADDLEFT")
	equal(state.at, player, "D-pad left to Player Frame")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PAD2")
	near(Place(player)[2], 250, 0.01, "B puts it back where it was")
	equal(state.changes, 1, "and that isn't a change")

	-- FamiliarPad's bar: size, Options, Show.
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	equal(state.at, bar, "D-pad down three times to the bar (the Ring, the cast bar, the bar)")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADRTRIGGER")
	near(ns.db.bar.scale, 1.05, 0.001, "RT makes it bigger")
	MOCK.Pad("PAD3")
	check(state.options and state.options.rows[1].label == "Size", "Square on a piece in hand opens its Settings, Size first")
	local names = {}
	for _, row in ipairs(state.options.rows) do table.insert(names, row.label) end
	equal(table.concat(names, ", "), "Size, Position X, Position Y, Show, Lock in Place, Customize Bar, All Settings", "the bar's Settings, Customize Bar, then its page")
	-- (the author, 11 Dec: the box was buried under the pieces' boxes and see-through.)
	local panel = UI.EditMode.Overlay().options
	local over = true
	for _, box in pairs(state.boxes) do
		if box:GetFrameLevel() >= panel:GetFrameLevel() then over = false end
	end
	check(over, "Options sits over every piece's box")
	local solid = false
	for _, region in ipairs(panel.regions or {}) do
		if region.colorTexture and region.colorTexture[4] == 1 then solid = true end
	end
	check(solid, "on a solid fill, nothing seen through it")
	local _, _, _, _, noteTop = panel.note:GetPoint(1)
	check(-noteTop >= 40 + 5 * UI.SIZES.row, "the help under the rows, a full row each")
	check(panel:GetHeight() >= -noteTop + panel.note:GetStringHeight(), "and inside the box")
	MOCK.Pad("PADRSHOULDER")
	near(ns.db.bar.scale, 1.15, 0.001, "RB changes a row by 10")
	-- With Settings open the right stick slides the piece (the D-pad has the rows); the left doesn't.
	local piece = state.held
	local bx, by = piece:Get()
	EM.Stick("Left", 1, 0, 1)
	EM.Update(0.25)
	EM.Stick("Left", 0, 0, 0)
	local lx = piece:Get()
	near(lx, bx, 0.01, "Settings open: the left stick doesn't move the piece")
	EM.Stick("Right", 1, 0, 1)
	EM.Update(0.25)
	EM.Stick("Right", 0, 0, 0)
	local rx, ry = piece:Get()
	check(rx > bx + 20 and math.abs(ry - by) < 10, ("Settings open: the right stick slides the piece (%.1f,%.1f to %.1f,%.1f)"):format(bx, by, rx, ry))
	check(state.options ~= nil, "and Settings stay open")
	EM.Stick("Right", -1, 0, 1)
	EM.Update(0.25)
	EM.Stick("Right", 0, 0, 0)
	EM.Update(0.1)
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDRIGHT")
	equal(ns.db.bar.when, "combat", "Show: In Combat")
	MOCK.Pad("PAD2")
	check(not state.options, "B closes Options")
	MOCK.Pad("PAD1")
	equal(state.changes, 3, "size and Show are changes")

	-- Game pieces have a Size (the game's own setting) but no Show.
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDUP")
	equal(state.at, target, "up three times (the cast bar, the Ring): Target Frame, now right above")
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD3")
	names = {}
	for _, row in ipairs(state.options.rows) do table.insert(names, row.label) end
	equal(table.concat(names, ", "), "Size, Position X, Position Y, Lock in Place", "a game piece's options")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDRIGHT")
	check(ns.db.layout.locked.target, "Lock in Place")
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD1")
	equal(state.held, nil, "a locked piece won't pick up")

	-- Options closes through the game's unsaved box (group 4 review: Options means the same in
	-- every piece); Save and Exit saves: FamiliarPad's settings stay, the game's pieces go into a
	-- "FamiliarPad" copy of the preset.
	local words = {}
	for _, text in ipairs(EM.Overlay().hints) do
		if text:IsShown() then
			words[#words + 1] = text:GetText() or ""
		end
	end
	words = table.concat(words, " | ")
	check(not words:find("Close", 1, true), "no Close on the tab (Menu still leaves as Back: one row, board EditModeLook)")
	contains(words, "Back", "Circle Back")
	contains(words, "Next Piece", "Create: each piece in turn")
	contains(words, "Piece That Way", "the D-pad: the piece that way")
	check(not words:find("Save", 1, true), "no Save on the prompt line: it lives in the unsaved box")
	MOCK.Pad("PADFORWARD")
	check(EM.IsOpen() and state.unsaved, "Options with changes asks first, in the game's box")
	MOCK.Pad("PAD1")
	check(not EM.IsOpen(), "Save and Exit saves and closes")
	check(UI.window:IsShown(), "the window comes back")
	equal(#saves, 1, "the game's layout is saved once")
	local saved = saves[1]
	equal(#saved.layouts, 3, "the two presets and the new layout")
	local layout = saved.layouts[3]
	equal(layout.layoutName, "FamiliarPad", "a copy of the preset named FamiliarPad")
	equal(layout.layoutType, 1, "an account layout")
	equal(saved.activeLayout, 3, "and in use")
	equal(added[1] and added[1][1], 3, "the game is told a layout was added")
	local anchor = layout.systems[2].anchorInfo
	equal(anchor.point .. " " .. anchor.relativeTo .. " " .. anchor.offsetX .. " " .. anchor.offsetY, "CENTER UIParent 0 250",
		"Target Frame's place, from the middle of the screen")
	equal(layout.systems[1].anchorInfo.offsetX, 20, "Player Frame, put back, isn't changed")
	equal(ns.db.bar.when, "combat", "the bar's Show is kept")
	check(not UI.Bar.root:IsShown(), "In Combat: hidden out of a fight")
	MOCK.EnterCombat()
	check(UI.Bar.root:IsShown(), "and shown in one")
	MOCK.LeaveCombat()

	-- B leaves and puts everything back (asking once when there are changes).
	ns.db.layout.locked.target = nil
	EM.Enter()
	state = EM.State()
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDLEFT")
	MOCK.Pad("PAD1")
	local moved = state.changes
	check(moved > 0, "a nudge is a change")
	-- (The bar can't be hidden: Show Bar is gone, the author, 12 Dec 10:09 AM. Square is Settings now,
	-- board EditModeLook: with changes made the unsaved box asks first, and Cancel stays.)
	MOCK.Pad("PAD3")
	equal(ns.db.bar.show, nil, "Square hides nothing")
	check(UI.EditPanel.Shown(), "Square with nothing in hand: the panel")
	MOCK.Pad("PAD2")
	check(EM.IsOpen() and not UI.EditPanel.Shown(), "B: back to Edit Mode")
	equal(state.changes, moved, "and the change is still there")
	local hintWords = {}
	for _, text in ipairs(EM.Overlay().hints) do
		if text:IsShown() then
			hintWords[#hintWords + 1] = text:GetText() or ""
		end
	end
	local words = table.concat(hintWords, " "):gsub("Hide Prompts", "")
	check(not words:find("Hide", 1, true), "no Hide on the prompt line (but Hide Prompts)")
	-- Leaving with changes made asks, in the game's own words (the author, 9 Dec: "it's easy to quit
	-- without saving ... options to save or not").
	local ask = EM.Overlay().unsaved
	MOCK.Pad("PAD2")
	check(EM.IsOpen() and ask:IsShown(), "B with changes made: the box asks first")
	contains(ask.text:GetText(), "lose any unsaved changes", "in the game's own words for its Edit Mode")
	equal(ask.rows[1].label:GetText() .. " / " .. ask.rows[2].label:GetText() .. " / " .. ask.rows[3].label:GetText(),
		"Save and Exit / Exit / Cancel", "with the game's three answers")
	check(ask.rows[1].bg:IsShown() and not ask.rows[2].bg:IsShown(), "Save and Exit is picked first")
	MOCK.Pad("PAD2")
	check(EM.IsOpen() and not ask:IsShown(), "B again: Cancel, still in Edit Mode")
	equal(state.changes, moved, "and the change is still there")
	MOCK.Pad("PAD2")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	check(EM.IsOpen() and not ask:IsShown(), "Cancel chosen: the same")
	MOCK.Pad("PAD2")
	MOCK.Pad("PADDDOWN")
	check(ask.rows[2].bg:IsShown(), "D-pad down: Exit")
	MOCK.Pad("PAD1")
	check(not EM.IsOpen(), "Exit leaves without saving")
	equal(ns.db.bar.scale, 1.15, "with its saved size")
	local point, _, _, px = PlayerFrame:GetPoint(1)
	equal(point .. " " .. px, "CENTER -300", "Player Frame's own anchor is back")
	equal(#saves, 1, "nothing saved")

	-- Y on FamiliarPad's piece: Reset To Default.
	EM.Enter()
	state = EM.State()
	MOCK.Pad("PAD4")
	equal(ns.db.bar.scale, 1, "Y puts the bar's size back")
	equal(ns.db.bar.when, "always", "and its Show")
	EM.Leave(true)

	-- A fight starting closes it and puts things back.
	EM.Enter()
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PAD1")
	equal(EM.State().held, target, "holding Target Frame")
	MOCK.Pad("PADDUP")
	MOCK.EnterCombat()
	check(not EM.IsOpen(), "a fight closes Edit Mode")
	MOCK.LeaveCombat()
	local _, _, _, _, py = TargetFrame:GetPoint(1)
	equal(py, 250, "and its moves are put back")

	-- The overlay's own text passes the layout check at every size.
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = size
		EM.Enter()
		MOCK.Pad("PAD1")
		MOCK.Pad("PAD3")
		MOCK.Flush()
		MOCK.ResolveLayout()
		local overlay = UI.EditMode.Overlay()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(overlay))) do
			check(false, ("edit mode at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		for _, problem in ipairs(UI.CheckOnScreen({ overlay.tab, overlay.options })) do
			check(false, ("edit mode at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		-- The status line and the legend: at the top, over the pieces' boxes, never covered
		-- (the author, 9 Dec: at the bottom the legend was covered by the pieces there).
		MOCK.Pad("PAD2")
		MOCK.Pad("PAD2")
		MOCK.Flush()
		MOCK.ResolveLayout()
		local state = EM.State()
		check(overlay.tab:GetTop() > size[2] - 100, ("the legend is at the top at %dx%d"):format(size[1], size[2]))
		for piece, box in pairs(state.boxes) do
			check(overlay.tab:GetFrameLevel() > box:GetFrameLevel() and overlay.head:GetFrameLevel() > box:GetFrameLevel(),
				"and drawn over the box of " .. piece.name)
		end
		for _, problem in ipairs(UI.CheckOnScreen({ overlay.tab, overlay.head })) do
			check(false, ("edit mode's legend at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		-- The unsaved changes box, in the middle and whole (a nudge is the change).
		MOCK.Pad("PAD1")
		MOCK.Pad("PADDLEFT")
		MOCK.Pad("PAD1")
		MOCK.Pad("PAD2")
		MOCK.Flush()
		MOCK.ResolveLayout()
		check(overlay.unsaved:IsShown(), "the unsaved changes box is up")
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(overlay))) do
			check(false, ("edit mode's unsaved box at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		for _, problem in ipairs(UI.CheckOnScreen({ overlay.unsaved, overlay.tab })) do
			check(false, ("edit mode's unsaved box at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		MOCK.Pad("PADDDOWN")
		MOCK.Pad("PAD1")
		check(not EM.IsOpen(), "Exit")
	end
	MOCK.uiParentSize = MOCK.SCREENS[2]
	-- A piece picked at the top of the screen: the legend goes to the bottom, out of its way.
	EM.Enter()
	do
		local overlay, state = EM.Overlay(), EM.State()
		local high
		for _, piece in ipairs(state.pieces) do
			local box = state.boxes[piece]
			if box:GetTop() and (not high or box:GetTop() > state.boxes[high]:GetTop()) then
				high = piece
			end
		end
		EM.Focus(high.id)
		MOCK.Pad("PAD1")
		for _ = 1, 80 do
			if state.boxes[high]:GetTop() and state.boxes[high]:GetTop() > MOCK.uiParentSize[2] - 100 then
				break
			end
			EM.MoveBy(0, 10)
			MOCK.Flush()
			MOCK.ResolveLayout()
		end
		MOCK.Pad("PAD1")
		MOCK.Flush()
		MOCK.ResolveLayout()
		check(state.boxes[high]:GetTop() > MOCK.uiParentSize[2] - 150, "set up: a piece at the top of the screen")
		check(overlay.tab:GetBottom() < 100, "the legend is at the bottom while that piece is picked")
		check(overlay.head:GetBottom() >= overlay.tab:GetTop() - 1, "the head over it")
	end
	EM.Leave(true)
	-- With a character layout saved, the "FamiliarPad" copy goes before it (the game keeps account
	-- layouts first), and a frame at scale 0.5 saves its offsets in its own scale.
	local getLayouts = C_EditMode.GetLayouts
	C_EditMode.GetLayouts = function()
		return { activeLayout = 2, layouts = { { layoutName = "Mine", layoutType = 2, systems = {} } } }
	end
	TargetFrame:SetScale(0.5)
	local before = #saves
	ns.SaveGameLayout({ { TargetFrame, 100, 50 } })
	local info = saves[before + 1]
	equal(info.layouts[3].layoutName .. ", " .. info.layouts[4].layoutName, "FamiliarPad, Mine",
		"the FamiliarPad copy goes before a character layout")
	equal(info.activeLayout, 3, "and is the one in use")
	local scaled = info.layouts[3].systems[2].anchorInfo
	equal(scaled.offsetX .. " " .. scaled.offsetY, "200 100", "offsets in the frame's own scale")
	TargetFrame:SetScale(1)
	-- The layout the add-on made under its old name is taken over and renamed, never copied again
	-- (the author's game has one: the rename, 11 Dec 5:40 PM).
	C_EditMode.GetLayouts = function()
		return { activeLayout = 2, layouts = { { layoutName = "Pad" .. "line", layoutType = 1, systems = { { system = TargetFrame.system, systemIndex = TargetFrame.systemIndex } } } } }
	end
	before = #saves
	ns.SaveGameLayout({ { TargetFrame, 100, 50 } })
	info = saves[before + 1]
	equal(#info.layouts, 3, "no second copy: the two presets and the old one")
	equal(info.layouts[3].layoutName, "FamiliarPad", "the old one renamed FamiliarPad")
	equal(info.activeLayout, 3, "and in use")
	C_EditMode.GetLayouts = getLayouts
	MOCK.editModeLayouts = { activeLayout = 1, layouts = {} } -- (the twin keeps what was saved: start afresh)

	-- A game piece's size (the author, 8 Dec: "FamiliarPad can't resize the elements?"): LT / RT step it by
	-- the game's own step, the frame shows it, and Save writes the game's setting into its layout.
	local function Find(id)
		for _, piece in ipairs(EM.State().pieces) do
			if piece.id == id then return piece end
		end
	end
	EM.Enter()
	local playerPiece = Find("player")
	check(playerPiece and playerPiece.scale, "the Player Frame has a size")
	EM.State().at = playerPiece
	MOCK.Pad("PAD1")
	MOCK.Pad("PADRTRIGGER")
	MOCK.Pad("PADRTRIGGER")
	near(playerPiece.scale.get(), 1.1, 0.001, "RT twice: 110%, in the game's steps of 5")
	near(PlayerFrame:GetScale(), 1.1, 0.001, "and the frame shows it")
	MOCK.Pad("PAD3")
	MOCK.Pad("PADDLEFT")
	near(playerPiece.scale.get(), 1.05, 0.001, "Options' Size steps by the game's step too")
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD1")
	before = #saves
	EM.Save()
	local savedSystem = saves[before + 1].layouts[saves[before + 1].activeLayout].systems[1]
	local sizeValue
	for _, each in ipairs(savedSystem.settings or {}) do
		if each.setting == Enum.EditModeUnitFrameSetting.FrameSize then sizeValue = each.value end
	end
	equal(sizeValue, 1, "saved as the game keeps it: (105 - 100) / 5")
	PlayerFrame:SetScale(1)
	MOCK.editModeLayouts = { activeLayout = 1, layouts = {} } -- (back to the preset: 100%)
	EM.Enter()
	EM.State().at = Find("player")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADLTRIGGER")
	near(PlayerFrame:GetScale(), 1, 0.001, "LT stops at the game's smallest, 100%")
	MOCK.Pad("PADRTRIGGER")
	near(PlayerFrame:GetScale(), 1.05, 0.001, "RT makes it bigger")
	MOCK.Pad("PAD1")
	EM.Leave(true)
	near(PlayerFrame:GetScale(), 1, 0.001, "leaving without saving puts its size back")

	-- The Chat Frame (the author, 8 Dec: "isn't resizable"): the game sizes it by a width and a height,
	-- each kept as hundreds and the rest. Options has both; LT and RT size both at once.
	Enum.EditModeSystem.ChatFrame = 5
	EditModeSettingDisplayInfoManager.displayInfoMap[5] = {
		[10] = { setting = 10, type = 2, minValue = 250, maxValue = 800, stepSize = 1, isCompositeNumberSetting = true,
			compositeNumberHundredsSetting = 0, compositeNumberTensAndOnesSetting = 1 },
		[11] = { setting = 11, type = 2, minValue = 120, maxValue = 800, stepSize = 1, isCompositeNumberSetting = true,
			compositeNumberHundredsSetting = 2, compositeNumberTensAndOnesSetting = 3 },
	}
	local chat = CreateFrame("Frame", "FamiliarPadTestChat", UIParent)
	chat:SetSize(430, 190)
	chat:SetPoint("CENTER", UIParent, "CENTER", -500, -300)
	chat.system, chat.systemIndex, chat.systemNameString = 5, 1, "Chat Frame"
	EditModeManagerFrame = { registeredSystemFrames = { PlayerFrame, chat } }
	EM.Enter()
	local chatPiece
	for _, piece in ipairs(EM.State().pieces) do
		if piece.name == "Chat Frame" then chatPiece = piece end
	end
	check(chatPiece and chatPiece.dims and not chatPiece.scale, "the Chat Frame has a width and a height")
	EM.State().at = chatPiece
	MOCK.Pad("PAD1")
	MOCK.Pad("PADRTRIGGER")
	equal(chat:GetWidth(), 450, "RT: 20 wider")
	equal(chat:GetHeight(), 200, "and 10 taller")
	MOCK.Pad("PAD3")
	names = {}
	for _, row in ipairs(EM.State().options.rows) do table.insert(names, row.label) end
	equal(table.concat(names, ", "), "Width, Height, Position X, Position Y, Lock in Place", "its options: Width and Height")
	MOCK.Pad("PADDRIGHT")
	equal(chat:GetWidth(), 460, "Options' Width: 10 at a time")
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD1")
	before = #saves
	EM.Save()
	local chatSaved
	for _, system in ipairs(saves[before + 1].layouts[saves[before + 1].activeLayout].systems) do
		if system.system == 5 then chatSaved = system end
	end
	local kept = {}
	for _, each in ipairs(chatSaved and chatSaved.settings or {}) do kept[each.setting] = each.value end
	equal(("%s %s %s %s"):format(tostring(kept[0]), tostring(kept[1]), tostring(kept[2]), tostring(kept[3])), "4 60 2 0",
		"saved as the game keeps them: width 4 hundreds and 60, height 2 hundreds and 0")
	EM.Enter()
	for _, piece in ipairs(EM.State().pieces) do
		if piece.name == "Chat Frame" then chatPiece = piece end
	end
	EM.State().at = chatPiece
	MOCK.Pad("PAD1")
	for _ = 1, 60 do MOCK.Pad("PADLTRIGGER") end
	equal(chatPiece.dims[1].get(), 250, "LT stops at the game's narrowest, 250")
	equal(chatPiece.dims[2].get(), 120, "and its shortest, 120")
	MOCK.Pad("PAD1")
	local wide, tall = chat:GetWidth(), chat:GetHeight()
	EM.Leave(true)
	check(chat:GetWidth() ~= wide and chat:GetHeight() ~= tall, "leaving without saving puts its size back")
	EditModeManagerFrame = nil
	_G.FamiliarPadTestChat = nil

	-- Every piece the game's own Edit Mode has, from its list (the author, 8 Dec: the XP and reputation
	-- bars and the Damage Meter were missing).
	local function System(name, system, label, shown)
		local frame = CreateFrame("Frame", name, UIParent)
		frame:SetSize(200, 20)
		frame:SetPoint("CENTER")
		frame.system, frame.systemIndex, frame.systemNameString = system, 1, label
		if not shown then
			frame:Hide()
		end
		return frame
	end
	local xp = System("MainStatusTrackingBarContainer", 30, "Experience Bar", false)
	local meter = System("DamageMeter", 40, "Damage Meter", false)
	local quiet = System("TalkingHeadFrame", 41, "Talking Head", false)
	local gameBar = _G.GamepadMainActionBarFrame
	EditModeManagerFrame = { registeredSystemFrames = { PlayerFrame, xp, meter, quiet, gameBar } }
	Enum.EditModeAccountSetting = Enum.EditModeAccountSetting or { ShowDamageMeter = 33 }
	local accountSettings = C_EditMode.GetAccountSettings
	C_EditMode.GetAccountSettings = function() return { { setting = Enum.EditModeAccountSetting.ShowDamageMeter, value = 1 } } end
	local names = {}
	for _, piece in ipairs(ns.PiecesInUse()) do
		if piece.game then
			names[piece.name] = true
		end
	end
	check(names["Experience Bar"], "the XP and reputation bar, even with nothing to show")
	check(names["Damage Meter"], "the Damage Meter while its Show box in the game's Edit Mode is ticked")
	check(not names["Talking Head"], "a hidden piece whose Show box isn't ticked stays out, as in the game")
	check(names[PlayerFrame.systemNameString or ""] or names["Player Frame"] or names["PlayerFrame"], "the pieces on the screen")
	local count = 0
	for _ in pairs(names) do count = count + 1 end
	equal(count, 3, "and not the game's controller bar under FamiliarPad's")
	-- The game's tick seeds FamiliarPad's own once; after that FamiliarPad's panel decides.
	C_EditMode.GetAccountSettings = function() return {} end
	equal(ns.PieceTicked("DamageMeter"), true, "the game's tick, kept")
	ns.SetPieceTicked("DamageMeter", false)
	names = {}
	for _, piece in ipairs(ns.PiecesInUse()) do
		names[piece.name] = true
	end
	check(not names["Damage Meter"], "unticked in the panel: no Damage Meter")
	ns.db.layout.ticks.DamageMeter = nil
	-- Party Frames: the game's PartyFrame stays shown with no party, only its member frames hide
	-- (partyframe.lua). Unticked, it has a box only while a member shows; seen 17 Dec with one anyway.
	local party = System("PartyFrame", 0, "Party Frames", true)
	party.systemIndex = 2
	party.MemberFrame1 = CreateFrame("Frame", nil, party)
	party.MemberFrame1:Hide()
	EditModeManagerFrame.registeredSystemFrames = { PlayerFrame, party }
	ns.SetPieceTicked("PartyFrames", false)
	local function HasParty()
		for _, piece in ipairs(ns.PiecesInUse()) do
			if piece.name == "Party Frames" then return true end
		end
		return false
	end
	check(not HasParty(), "Party Frames unticked, no party: no box, though the game's PartyFrame is shown")
	party.MemberFrame1:Show()
	check(HasParty(), "in a party: the box, as the game shows what is on the screen")
	party.MemberFrame1:Hide()
	ns.SetPieceTicked("PartyFrames", true)
	check(HasParty(), "ticked: the box with no party too")
	ns.db.layout.ticks.PartyFrames = nil
	_G.PartyFrame = nil
	C_EditMode.GetAccountSettings = accountSettings
	EditModeManagerFrame = nil
	_G.MainStatusTrackingBarContainer, _G.DamageMeter, _G.TalkingHeadFrame = nil, nil, nil
end
