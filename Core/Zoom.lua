-- The camera while L1 and R1 are both held (the author, 10 Dec: "The default WoW Forever is L1 + R1 +
-- moving right stick up/down"). In the game's own controller mode, holding both shoulders turns on
-- its HUD binding group (blizzard_gamepadtargeting/targetlogic.lua, GamepadHUDModifierBindings):
-- the right stick's up and down zoom (CameraZoomIn / CameraZoomOut, cameraZoomSpeed times how far
-- the stick is pushed, each frame), L3 centres the camera (CenterCamera) and R3 held turns it round
-- (FlipCameraYaw 180, turned back on the release or when the shoulders are let go). FamiliarPad's own
-- targeting takes the shoulders, so none of it ran: it is done here instead, as Controller Forever
-- does (ControllerForever_Shoulders.lua: the zoom with LB + RB held; it may call these in a fight).
--
-- Scope: the zoom while both shoulders are held and FamiliarPad's buttons have the pad; L3 and R3
-- pressed meanwhile centre and turn the camera (read here, not taken from the game: a FamiliarPad
-- button on L3 has nothing to do with no shoulder held, and the game's own L3 would be lost);
-- Center Camera, Flip Camera, Zoom In and Zoom Out as special actions for any button.
--
-- Promises:
--  1. With FamiliarPad's Targeting on, L1 + R1 held and the right stick pushed up zooms in, down zooms
--     out, as fast as the game's own; in a fight too.
--  2. While both are held the camera doesn't turn with that stick (ns.StickHold: its Camera share
--     is held, the stick still read here), and turns again once either is let go. (It used to set
--     the game's camera speeds to their least, 0.1, so the camera still crept: the author, 11 Dec.)
--  3. A camera turned round by Flip Camera turns back when the shoulders are let go, as the game's.
--  4. Nothing runs with FamiliarPad's Targeting off: the game's own holds are back then.
--
-- Done when seen in the game: hold L1 and R1, push the right stick up: the camera comes in; down:
-- it goes out; the camera doesn't turn meanwhile. Press L3 with both held: the camera centres
-- behind you. Press R3 with both held: it looks behind; let go of the shoulders: forward again.
-- Zoom In on a button: one press, one step in.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode; off, a camera hold under way ends. Its /fpad words say the
-- off line with it off.)
local part = ns.Part("Zoom")

local STEP = 2 -- (yards a press of Zoom In / Zoom Out: about a mouse wheel's notch)
local ticker, flipped, refused

local function Call(what, fn, ...)
	if type(fn) ~= "function" then
		return false
	end
	local ok, problem = pcall(fn, ...)
	if not ok and not refused then
		refused = true
		ns.Log("error", "camera: %s refused: %s", what, tostring(problem))
	end
	return ok
end

local function Pad()
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	if not state then
		return nil
	end
	local buttons = state.buttons or {}
	local function Down(key, fallback)
		local index = C_GamePad.ButtonBindingToIndex and C_GamePad.ButtonBindingToIndex(key)
		return buttons[index and index + 1 or fallback] == true
	end
	local stick = state.sticks and state.sticks[ns.RingStick("Right")]
	return { both = Down("PADLSHOULDER", 5) and Down("PADRSHOULDER", 6), y = stick and stick.y or 0,
		l3 = Down("PADLSTICK", 9), r3 = Down("PADRSTICK", 10) }
end

local function Speed()
	return tonumber(GetCVar and GetCVar("cameraZoomSpeed") or "") or 20
end

local function Unflip()
	if flipped then
		flipped = false
		Call("FlipCameraYaw", FlipCameraYaw, 180)
	end
end

local last, sticks
local function Stop(why)
	if ticker then
		ticker:Cancel()
		ticker = nil
		ns.StickHold("zoom", nil)
		Unflip()
		ns.Log("input", "camera hold: ended (%s)", why)
	end
end

local function Watch()
	local pad = Pad()
	if not (pad and pad.both and part.on and ns.OwnTargeting()) then
		Stop(pad and pad.both and "off" or "let go")
		return
	end
	local now = GetTime()
	local elapsed = math.min(now - (last or now), 0.1)
	last = now
	-- (L3 and R3 on their press, unless something of yours is on L1 + R1 + that stick.)
	for _, spot in ipairs({ "l3", "r3" }) do
		local was = sticks[spot]
		sticks[spot] = pad[spot]
		if pad[spot] and not was and not ns.CombatAction("LBRB", spot) and not ns.Binds().LBRB[spot] then
			ns.Log("input", "camera hold: %s", spot)
			if spot == "l3" then
				Call("CenterCamera", CenterCamera)
			elseif Call("FlipCameraYaw", FlipCameraYaw, 180) then
				flipped = not flipped
			end
		end
	end
	local y = pad.y
	if y > 0.15 then
		Call("CameraZoomIn", CameraZoomIn, Speed() * y * elapsed)
	elseif y < -0.15 then
		Call("CameraZoomOut", CameraZoomOut, Speed() * -y * elapsed)
	end
end

-- Started by the second shoulder's press (either order); runs until one is let go.
part.Listen("PRESS", function(_, _, spot, isDown)
	if not isDown or (spot ~= "lb" and spot ~= "rb") or ticker or not ns.OwnTargeting() then
		return
	end
	local pad = Pad()
	if not (pad and pad.both) then
		return
	end
	last = GetTime()
	-- (A stick already down when the hold starts isn't a press.)
	sticks = { l3 = pad.l3, r3 = pad.r3 }
	ticker = part.Ticker(0.02, Watch)
	ns.StickHold("zoom", { Camera = true })
	ns.Log("input", "camera hold: L1 + R1 (zoom on the right stick)")
end)

function part.Disable()
	Stop("FamiliarPad off")
end

part.Command("zoomin", function()
	Call("CameraZoomIn", CameraZoomIn, STEP)
end, "zoom the camera in a step")
part.Command("zoomout", function()
	Call("CameraZoomOut", CameraZoomOut, STEP)
end, "zoom the camera out a step")
part.Command("centercamera", function()
	Call("CenterCamera", CenterCamera)
end, "put the camera behind you")
-- (From a button there is no release to wait for: each press turns it round; letting go of L1 +
-- R1 turns it back, as the game's.)
part.Command("flipcamera", function()
	if Call("FlipCameraYaw", FlipCameraYaw, 180) and ticker then
		flipped = not flipped
	end
end, "turn the camera round")
-- (For the tests.)
function ns.ZoomState()
	return ticker ~= nil, flipped
end
