-- Holding what the sticks do while a ring is open (Core/StickHold.lua, Core/Rings.lua; the author,
-- 11 Dec: rings stopped his walking, and the camera crept): the stick that picks never turns the
-- camera; the other one walks unless Rings look › Walk While a Ring Is Open is off. The ring's own
-- frame takes no stick (a frame that does takes both). The same hold for L1 + R1 zoom and the
-- Rings page. The game's events per frame are MOCK.StickFrame: what nobody kept reaches the game.

function BeforeLoad()
	MOCK.geometry = true
end

-- (You walk when both the real Left stick and its Movement reach the game; the camera turns when
-- either the real Right stick or its Camera does: the author's log of 11 Dec 8:02 AM kept 502 Camera
-- events and the camera still turned while he stood still.)
-- (Each case is a stick held: one frame to settle, then the frame measured. The catch reads
-- what is to come from the pad at the frame before's end, so a stick's first frame out, or the
-- first frame after it comes back, can still slip one way: one frame, under 1/60 s.)
local function Reached(left, right)
	MOCK.StickFrame(left, right)
	local game = MOCK.stickGame
	local before = { game.Movement, game.Camera, game.Left, game.Right }
	MOCK.StickFrame(left, right)
	local walked = (game.Movement > before[1] and game.Left > before[3]) and 1 or 0
	local turned = (game.Camera > before[2] or game.Right > before[4]) and 1 or 0
	return walked, turned
end

function Run(ns)
	ns.SetOwnTargeting(false)
	local ring = ns.rings[ns.MainMenu.ID]
	local walk, look = { 0, 0.9 }, { 0.9, 0 }

	-- Nothing open: both sticks do what they do.
	local moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "1 1", "no ring: the left stick walks, the right turns the camera")

	-- A ring open (Start: the Main Menu), Walk While a Ring Is Open on (the default).
	equal(ns.db.rings.walk, true, "Walk While a Ring Is Open: on by default")
	MOCK.Stick(0, 0)
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	check(ring.frame:IsShown(), "the Main Menu is open")
	check(not ring.frame.gamePadStick, "its frame takes no stick (a frame that does takes both)")
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "1 0", "both sticks out: you walk, the camera holds")
	moved, turned = Reached(nil, look)
	equal(moved .. " " .. turned, "0 0", "the right stick alone: the camera holds")
	moved, turned = Reached(walk, nil)
	equal(moved .. " " .. turned, "1 0", "the left stick alone: you walk")
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "1 0", "and again the next frame (the catch is set up afresh each frame)")
	MOCK.Stick(0, 0)
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	check(not ring.frame:IsShown(), "closed")
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "1 1", "closed: both sticks are the game's again")

	-- Off: you hold still while it is open.
	ns.db.rings.walk = false
	MOCK.Stick(0, 0)
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "0 0", "Walk While a Ring Is Open off: you hold still, the camera holds")
	MOCK.Stick(0, 0)
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	ns.db.rings.walk = true

	-- A ring aimed with the left stick: walking holds, the right stick turns the camera.
	ns.char.ringOptions[ns.MainMenu.ID] = { stick = "Left" }
	MOCK.Stick(0, 0)
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "0 1", "aiming with the left stick: it doesn't walk you, the right one is the camera's")
	MOCK.Stick(0, 0)
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	ns.char.ringOptions[ns.MainMenu.ID] = nil

	-- In a fight too (the frames are plain: shown and hidden in one).
	MOCK.EnterCombat()
	MOCK.Stick(0, 0)
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "1 0", "in a fight: you walk, the camera holds")
	MOCK.Stick(0, 0)
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	MOCK.LeaveCombat()

	-- L1 + R1 zoom: the right stick zooms and doesn't turn the camera.
	ns.StickHold("zoom", { Camera = true })
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "1 0", "zoom held: you walk, the camera holds")
	-- (the author, 11 Dec: held while walking, but standing still the camera pitched with the stick.)
	local keptRight = ns.stickHeld.Right or 0
	for frame = 1, 3 do
		moved, turned = Reached(nil, look)
		equal(moved .. " " .. turned, "0 0", "zoom, standing still, frame " .. frame .. ": the camera holds")
	end
	check((ns.stickHeld.Right or 0) >= keptRight + 3, "the real right stick is kept too (it turns the camera by itself)")
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "1 0", "zoom, walking off again: you walk, the camera holds")
	moved, turned = Reached(nil, look)
	equal(moved .. " " .. turned, "0 0", "and stopping: the camera holds")
	-- (A game that sends a resting stick too, at length 0: the same.)
	MOCK.stickRestSends = true
	for _, case in ipairs({ { nil, look, "0 0", "standing still" }, { walk, look, "1 0", "walking" },
		{ walk, nil, "1 0", "walking, right stick at rest" }, { nil, look, "0 0", "standing again" } }) do
		for frame = 1, 2 do
			moved, turned = Reached(case[1], case[2])
			equal(moved .. " " .. turned, case[3], "resting sticks sent too, " .. case[4] .. ", frame " .. frame)
		end
	end
	MOCK.stickRestSends = nil
	-- (A stick only just out, under the pad's line: kept for its first frame at most.)
	moved, turned = Reached({ 0, 0.1 }, nil)
	equal(moved, 1, "a slight walk gets through from its second frame")
	ns.StickHold("zoom", nil)
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "1 1", "zoom let go: both the game's")

	-- No camera speed is touched any more (the old way left it creeping at 0.1).
	equal(ns.db.held.GamePadCameraYawSpeed, nil, "the game's camera speeds are left alone")
end
