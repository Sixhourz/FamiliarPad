-- Snap in Edit Mode (docs/SPEC.md "Snap guides"): a held piece's left side, middle or right side lines
-- up with the same of another piece's box, the screen or the grid, and its top, middle or bottom the
-- same way; the game's red guide crosses the screen there, the box lined up with turns red, and the
-- words name it. A D-pad nudge snaps only within half a step, a hidden box is no target, a snap never
-- pushes a piece off the screen, and putting the piece down takes the guides away.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
end

function Run(ns)
	local UI = ns.UI
	local EM = UI.EditMode
	ns.db.bags.where = "left"
	ns.db.progress.show = "game"
	ns.db.chatHide.feedAt = { x = -480, y = 120 }
	ns.db.layout.snap = true
	ns.db.layout.grid = false

	check(EM.Enter(), "Edit Mode opens")
	local state, overlay = EM.State(), EM.Overlay()
	local player, target, bar = ns.Piece("player"), ns.Piece("target"), ns.Piece("bar")
	EM.Focus("target")
	EM.PickUp()
	equal(state.held, target, "the Target Frame is in hand")

	-- A box's sides as distances from the middle of the screen (the boxes hang from the overlay).
	local cx, cy = UIParent:GetWidth() / 2, UIParent:GetHeight() / 2
	local function Sides(piece)
		local box = state.boxes[piece]
		return box:GetLeft() - cx, box:GetRight() - cx, box:GetBottom() - cy, box:GetTop() - cy
	end
	local function Place(piece)
		return state.places[piece]
	end
	-- Puts the held piece exactly at x, y (no snapping), then slides it by dx, dy.
	local function From(x, y, dx, dy)
		ns.db.layout.snap = false
		-- (A slide keeps its own exact place apart from the snapped one: from there.)
		local place = state.raw or Place(target)
		EM.MoveBy(x - place[1], y - place[2], true)
		ns.db.layout.snap = true
		EM.MoveBy(dx, dy)
	end
	local function Red(texture)
		local c = texture.colorTexture
		return c and c[1] == 1 and c[2] == 0 and c[3] == 0
	end

	-- Only the Player Frame, the Target Frame and the bar shown, so nothing else is near (a box not
	-- shown is no target: checked again below).
	local hidden = {}
	for piece, box in pairs(state.boxes) do
		if piece ~= player and piece ~= target and piece ~= bar and box:IsShown() then
			box:Hide()
			hidden[#hidden + 1] = box
		end
	end
	local pl, pr, pb, pt = Sides(player)
	local tl, tr, tb, tt = Sides(target)
	local tw = tr - tl
	local px = Place(player)[1]
	check(tw > 40, "the Target Frame's box is " .. tw .. " wide")

	-- Left side to left side (the bar is wider than the Target Frame, so only the sides meet): 6 off,
	-- it lines up and the guide shows there.
	local low = 100 -- (a height where nothing else lines up, up or down)
	local bl = Sides(bar)
	local dl = tl - Place(target)[1] -- (its box's left side against where it sits)
	From(bl + 6 - dl, low, 0, 0)
	local l = Sides(target)
	near(l, bl, 0.01, "6 off: its left side lines up with the bar's left side")
	check(overlay.snapX:IsShown(), "a guide shows")
	check(Red(overlay.snapX), "in the game's red")
	local _, _, _, gx = overlay.snapX:GetPoint(1)
	near(gx, bl, 0.01, "along that side")
	check(not overlay.snapY:IsShown(), "nothing lined up the other way: no second guide")
	contains(overlay.lined:GetText(), "lined up: " .. bar.name, "the words name the piece")
	check(state.lined and state.lined[bar], "the bar is the one lit")
	check(Red(state.boxes[bar].edges.TOP), "its box turns red")
	check(not Red(state.boxes[player].edges.TOP), "the others stay blue")

	-- Middle to middle (not an edge): 7 off.
	local offset = Place(target)[1] - (l + tw / 2) -- (where it sits against its box's middle)
	From(px + offset + 7, low, 0, 0)
	local l2, r2 = Sides(target)
	near((l2 + r2) / 2, (pl + pr) / 2, 0.01, "7 off: its middle lines up with the Player Frame's middle")
	check(overlay.snapX:IsShown(), "with the guide")
	check(not Red(state.boxes[bar].edges.TOP), "moved on: the bar's box is blue again")

	-- Too far: 15 off, nothing.
	From(px + offset + 15, low, 0, 0)
	near(Place(target)[1], px + offset + 15, 0.01, "15 off: it stays where it was put")
	check(not overlay.snapX:IsShown(), "and no guide")
	check(not state.lined or not state.lined[player], "and the Player Frame's box is blue again")
	check(not Red(state.boxes[player].edges.TOP), "(not red)")

	-- Both ways at once: its middle on the Player Frame's middle across, its top on the Player
	-- Frame's top up and down.
	local _, _, _, tt2 = Sides(target)
	local yOffset = Place(target)[2] - tt2 -- (where it sits against its box's top)
	From(px + offset + 3, pt + yOffset - 5, 0, 0)
	local _, _, _, top = Sides(target)
	near(top, pt, 0.01, "its top lines up with the Player Frame's top")
	check(overlay.snapX:IsShown() and overlay.snapY:IsShown(), "two guides")
	equal(overlay.lined:GetText(), "lined up: Player Frame", "one piece named once")

	-- The edge of the screen.
	local halfW = UIParent:GetWidth() / 2
	local rightOffset = Place(target)[1] - select(2, Sides(target))
	From(halfW + rightOffset - 4, low, 0, 0)
	near(select(2, Sides(target)), halfW, 0.01, "4 from the right edge: its right side meets the screen's")
	contains(overlay.lined:GetText(), "the edge of the screen", "and says so")

	-- A D-pad nudge snaps within half a step only, so the guide shows when it reaches the line.
	ns.db.layout.snap = false
	From(px + offset + 1.3, low, 0, 0)
	ns.db.layout.snap = true
	EM.MoveBy(-1, 0, true)
	near(Place(target)[1], px + offset, 0.001, "a nudge 0.3 short of the middle lands on it")
	check(overlay.snapX:IsShown(), "the guide shows")
	EM.MoveBy(-1, 0, true)
	near(Place(target)[1], px + offset - 1, 0.001, "the next nudge goes one on: it never sticks")
	check(not overlay.snapX:IsShown(), "and the guide goes")
	ns.db.layout.snap = false
	From(px + offset + 3, low, 0, 0)
	ns.db.layout.snap = true
	EM.MoveBy(-1, 0, true)
	near(Place(target)[1], px + offset + 2, 0.001, "two away, a nudge doesn't jump")

	-- A box not shown is no target.
	state.boxes[player]:Hide()
	From(px + offset + 4, low, 0, 0)
	near(Place(target)[1], px + offset + 4, 0.01, "the Player Frame's box hidden: nothing to line up with")
	state.boxes[player]:Show()

	-- Snap off: no guides.
	ns.db.layout.snap = false
	EM.MoveBy(-3, 0)
	check(not overlay.snapX:IsShown() and overlay.lined:GetText() == "", "Snap off: no guide, no words")
	ns.db.layout.snap = true

	-- Putting it down takes the guides away.
	From(px + offset + 2, low, 0, 0)
	check(overlay.snapX:IsShown(), "lined up again")
	EM.PutDown(true)
	check(not overlay.snapX:IsShown() and not overlay.snapY:IsShown(), "put down: the guides go")
	equal(overlay.lined:GetText(), "", "and the words")
	check(not state.lined, "and no box stays lit")
	for _, box in ipairs(hidden) do
		box:Show()
	end
	EM.Leave(true)
end
