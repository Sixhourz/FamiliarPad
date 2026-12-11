-- Holding what the sticks do while a ring is open (Core/StickHold.lua, Core/Rings.lua; the author,
-- 11 Dec: rings stopped his walking, and the camera crept): the stick that picks never turns the
-- camera; the other one walks unless Rings look › Walk While a Ring Is Open is off. The ring's own
-- frame takes no stick (a frame that does takes both). The same hold for L1 + R1 zoom and the
-- Rings page. The game's events per frame are MOCK.StickFrame: what nobody kept reaches the game.

function BeforeLoad()
	MOCK.geometry = true
end

local function Reached(left, right)
	local before = { MOCK.stickGame.Movement, MOCK.stickGame.Camera }
	MOCK.StickFrame(left, right)
	return MOCK.stickGame.Movement - before[1], MOCK.stickGame.Camera - before[2]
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
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	check(not ring.frame:IsShown(), "closed")
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "1 1", "closed: both sticks are the game's again")

	-- Off: you hold still while it is open.
	ns.db.rings.walk = false
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "0 0", "Walk While a Ring Is Open off: you hold still, the camera holds")
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	ns.db.rings.walk = true

	-- A ring aimed with the left stick: walking holds, the right stick turns the camera.
	ns.char.ringOptions[ns.MainMenu.ID] = { stick = "Left" }
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "0 1", "aiming with the left stick: it doesn't walk you, the right one is the camera's")
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	ns.char.ringOptions[ns.MainMenu.ID] = nil

	-- In a fight too (the frames are plain: shown and hidden in one).
	MOCK.EnterCombat()
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "1 0", "in a fight: you walk, the camera holds")
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	MOCK.LeaveCombat()

	-- L1 + R1 zoom: the right stick zooms and doesn't turn the camera.
	ns.StickHold("zoom", { Camera = true })
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "1 0", "zoom held: you walk, the camera holds")
	ns.StickHold("zoom", nil)
	moved, turned = Reached(walk, look)
	equal(moved .. " " .. turned, "1 1", "zoom let go: both the game's")

	-- No camera speed is touched any more (the old way left it creeping at 0.1).
	equal(ns.db.ringCameraBefore, nil, "the game's camera speeds are left alone")
end
