-- The World Map piece (docs/SPEC.md "World Map in Edit Mode"): Edit Mode lists a stand-in box at the map's
-- size; put somewhere, the game's map opens there, and goes back there when the game lays it out again (its
-- panel layout sets its points on each open); Reset To Default leaves it to the game; Gamepad mode off leaves it
-- to the game; never more than ClearAllPoints and SetPoint on the map.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
end

function Run(ns)
	local UI = ns.UI
	local EM = UI.EditMode
	local W = ns.WorldMapPlace
	local map = WorldMapFrame
	map:SetSize(1002, 668)
	-- (The game's panel layout: area "left", its points set on each open.)
	local function GameLays()
		map:ClearAllPoints()
		map:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
	end
	GameLays()

	local piece = ns.Piece("worldmap")
	check(piece ~= nil, "a World Map piece")
	equal(piece and piece.name, "World Map", "named World Map")
	local listed = false
	for _, each in ipairs(ns.PiecesInUse()) do
		listed = listed or each == piece
	end
	check(listed, "Edit Mode lists it, the map shut (a stand-in box)")
	local w, h = W.Size()
	equal(math.floor(w), 1002, "its box is the map's width")
	equal(math.floor(h), 668, "and height")
	local gx, gy = W.Get()
	near(gx, -960 + 16 + 501, 0.5, "with no place: where the game last put it (x)")
	near(gy, 540 - 116 - 334, 0.5, "(y)")
	check(not map:IsShown(), "the map isn't opened")

	-- Moved in Edit Mode, put down, saved.
	check(EM.Enter(), "Edit Mode opens")
	ns.db.layout.snap = false
	EM.Focus("worldmap")
	MOCK.Pad("PAD1")
	EM.MoveBy(300 - gx, 20 - gy, true)
	MOCK.Pad("PAD1")
	check(not map:IsShown(), "Edit Mode never opens the map")
	EM.Save()
	if EM.IsOpen() then EM.Leave(true) end
	ns.db.layout.snap = true
	equal(ns.db.worldMap.at and ns.db.worldMap.at.x, 300, "the place is kept")

	-- The game opens the map: it opens at the place.
	GameLays()
	map:Show()
	local x, y = ns.MiddleOf(map)
	near(x, 300, 0.5, "opened: its middle is at the place (x)")
	near(y, 20, 0.5, "(y)")
	-- The game lays it out again (another panel, small to full): back to the place.
	GameLays()
	x, y = ns.MiddleOf(map)
	near(x, 300, 0.5, "laid out again by the game: back at the place")
	map:SetSize(1400, 900)
	GameLays()
	x, y = ns.MiddleOf(map)
	near(x, 960 - 700, 0.5, "full size: kept on the screen, its right side at the screen's edge")
	near(y, 20, 0.5, "(y: room enough, at the place)")
	map:SetSize(1002, 668)
	GameLays()
	x = ns.MiddleOf(map)
	near(x, 300, 0.5, "small again: at the place")
	-- (A new scale moves a point set in the map's own units: placed again.)
	map:SetScale(0.8)
	x, y = ns.MiddleOf(map)
	near(x, 300, 0.5, "a new scale: still at the place (x)")
	near(y, 20, 0.5, "(y)")
	map:SetScale(1)

	-- In a fight: the map isn't protected, so the same.
	map:Hide()
	MOCK.EnterCombat()
	GameLays()
	map:Show()
	x = ns.MiddleOf(map)
	near(x, 300, 0.5, "in a fight: at the place")
	map:Hide()
	MOCK.LeaveCombat()
	MOCK.Flush()

	-- Reset To Default with the map open: back where the game put it at once, and the box says so.
	GameLays()
	map:Show()
	piece:Reset()
	check(ns.db.worldMap.at == nil, "Reset To Default takes the place away")
	x = ns.MiddleOf(map)
	near(x, -960 + 16 + 501, 0.5, "the open map goes back where the game put it")
	near((piece:Get()), -960 + 16 + 501, 0.5, "and the box shows the game's place, not the old one")
	map:Hide()
	GameLays()
	map:Show()
	x = ns.MiddleOf(map)
	near(x, -960 + 16 + 501, 0.5, "and the map opens where the game puts it")
	map:Hide()

	-- Gamepad mode off with the map open: back to the game's place at once.
	piece:Set(-200, 0)
	GameLays()
	map:Show()
	near((ns.MiddleOf(map)), -200, 0.5, "set and opened: at the place")
	MOCK.GamepadMode(false)
	MOCK.Flush()
	near((ns.MiddleOf(map)), -960 + 16 + 501, 0.5, "Gamepad mode off: the open map goes back to the game's place")
	map:Hide()
	-- Off: left to the game.
	MOCK.Flush()
	GameLays()
	map:Show()
	x = ns.MiddleOf(map)
	near(x, -960 + 16 + 501, 0.5, "Gamepad mode off: where the game puts it")
	map:Hide()
	MOCK.GamepadMode(true)
	MOCK.Flush()
	GameLays()
	map:Show()
	x = ns.MiddleOf(map)
	near(x, -200, 0.5, "on again: at the place")
	map:Hide()

	-- Kept with each layout, as the other pieces' places are.
	local kept = piece.Remember()
	equal(kept.at and kept.at.x, -200, "Remember keeps the place")
	piece.Restore({ at = nil })
	check(ns.db.worldMap.at == nil, "Restore puts a layout's place back")
	ns.db.worldMap.at = nil
end
