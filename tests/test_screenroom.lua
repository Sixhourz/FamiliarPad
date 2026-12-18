-- One room (Screen Layout spec, step 1; doc "FamiliarPad: the whole-screen HUD gap", promise 2): inside the
-- bar from Edit Mode, the screen's other pieces stay on screen and can be picked up and moved without leaving.
-- RB on the bar goes in, B comes back out to Edit Mode; the bar's changes are kept as made, the screen's
-- wait for Save and Exit (Exit puts them back); Interface › Bar's Customize Bar opens Edit Mode and goes in.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1280, 800 }
end

function Run(ns)
	local UI, M, E = ns.UI, ns.BarLayouts, ns.BarEdit
	local B, EM = UI.BarBuilder, UI.EditMode
	local function Settle()
		MOCK.Flush()
		MOCK.ResolveLayout()
	end
	local function Hint(spot)
		for _, hint in ipairs(EM.hints or {}) do
			if hint[1] == spot then return hint[2] end
		end
	end
	local function Named(name)
		for _, piece in ipairs(EM.State().pieces) do
			if piece.name == name then return piece end
		end
	end

	-- In Edit Mode, RB on the bar goes inside it.
	check(EM.Enter(), "Edit Mode opens")
	Settle()
	EM.Focus("bar")
	equal(Hint("rb"), "Customize", "on the bar, RB: Customize")
	MOCK.Pad("PADRSHOULDER")
	Settle()
	check(B.IsOpen(), "RB: inside the bar")
	check(ns.ScreenIsOpen("Edit Mode"), "Edit Mode still open around it")
	check(B.Owns(EM.State().at), "the pointer on one of the bar's pieces")
	local barBox = false
	for _, piece in ipairs(EM.State().pieces) do
		if piece.id == "bar" then barBox = true end
	end
	check(not barBox, "the bar's own box gives way to its pieces")

	-- The map and the experience bar are there, dimmed, and move without leaving.
	local map, xp = Named("World Map"), Named("Experience Bar")
	check(map ~= nil, "the World Map is a piece inside the bar")
	check(xp ~= nil, "the Experience Bar is a piece inside the bar")
	check(not B.Owns(map) and not B.Owns(xp), "theirs, not the bar's")
	local box = EM.State().boxes[xp]
	check(not box.name:IsShown(), "a screen piece off the pointer: an outline, no name")
	EM.State().at = xp
	EM.Refresh()
	equal(Hint("bottom"), "Pick Up", "on a screen piece: Pick Up")
	equal(Hint("right"), "Back", "and Back")
	local x0, y0 = xp:Get()
	MOCK.Pad("PAD1")
	check(EM.State().held == xp, "A picks the Experience Bar up inside the bar")
	EM.MoveBy(0, 40, true)
	MOCK.Pad("PAD1")
	Settle()
	local x1, y1 = xp:Get()
	check(B.IsOpen(), "still inside the bar")
	check(math.abs(y1 - y0 - 40) <= 1 and math.abs(x1 - x0) <= 1, ("moved up 40 (%d, %d)"):format(x1 - x0, y1 - y0))
	equal(EM.State().changes, 1, "counted as one of Edit Mode's changes")
	-- Square on a screen piece: picked up with its Settings open (Edit Mode's own).
	MOCK.Pad("PAD3")
	check(EM.State().held == xp and EM.State().options ~= nil, "Square: its Settings, Edit Mode's")
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD2")
	check(EM.State().held == nil, "B, B: Settings closed, put back where it was")
	-- A move of the bar's own piece is kept at once and isn't one of Edit Mode's changes.
	local own
	for _, piece in ipairs(EM.State().pieces) do
		if B.Owns(piece) and piece.kind == "group" then own = piece break end
	end
	EM.State().at = own
	MOCK.Pad("PAD1")
	EM.MoveBy(10, 0, true)
	MOCK.Pad("PAD1")
	Settle()
	equal(EM.State().changes, 1, "a group moved: kept by Customize Bar, not Edit Mode's")

	-- B: back out to Edit Mode, the bar's box again, the moves still there.
	MOCK.Pad("PAD2")
	Settle()
	check(not B.IsOpen() and ns.ScreenIsOpen("Edit Mode"), "B: out of the bar, still in Edit Mode")
	equal(EM.State().at and EM.State().at.id, "bar", "the pointer back on the bar")
	check(Named("World Map") ~= nil, "the screen's pieces as before")
	for piece in pairs(EM.State().boxes) do
		check(not B.Owns(piece), "no box of the bar's left: " .. tostring(piece.name))
	end
	local kept = M.Current()
	equal(kept, "Cross (Custom)", "the bar's change kept: Cross copied and picked")
	-- Exit: the screen's move put back, the bar's kept.
	EM.Leave(true)
	local x2, y2 = xp:Get()
	check(math.abs(y2 - y0) <= 1 and math.abs(x2 - x0) <= 1, "Exit puts the Experience Bar back")
	equal(M.Current(), kept, "and keeps the bar's change")

	-- Interface › Bar's Customize Bar: Edit Mode opens and goes in; out, then Back from Edit Mode: Interface › Bar.
	UI.Open("Interface", "Bar")
	Settle()
	check(B.Open(), "Customize Bar from Interface › Bar")
	check(B.IsOpen() and ns.ScreenIsOpen("Edit Mode"), "inside the bar, in Edit Mode")
	B.Close()
	check(ns.ScreenIsOpen("Edit Mode"), "Back: Edit Mode")
	MOCK.Pad("PAD2")
	Settle()
	check(not ns.ScreenIsOpen("Edit Mode"), "Back again: out of Edit Mode")
	check(UI.window:IsShown(), "and Interface › Bar is back")

	-- A fight closes both, newest first: the screen's moves put back, the bar's kept.
	check(B.Open(), "in again")
	MOCK.EnterCombat()
	Settle()
	check(not B.IsOpen() and not ns.ScreenIsOpen("Edit Mode"), "a fight closes the bar's room and Edit Mode")
	MOCK.LeaveCombat()
	Settle()
end
