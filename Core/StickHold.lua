-- Holding what a stick does (walking, turning the camera) while the stick itself still reaches the
-- game, so its direction keys still come (Cast On: Stick Release, Core/Press.lua) and FamiliarPad can
-- read it from the pad (C_GamePad.GetDeviceMappedState). One helper for every place that needs
-- it (rule 9): an open ring, L1 + R1 zoom, the Rings page's Live Preview.
--
-- How the game sends sticks (Controller Forever's notes, Wheel.lua camHold, proved in its game
-- 11 Nov): each frame, first each real stick that moved (Left, Right, Gyro), then what the game
-- does with each (Movement, Camera, Look), in that order. A frame that takes sticks gets every one
-- of them; one that lets input through passes each on, one that doesn't keeps what it gets. That
-- let-through flag can only be set out of a fight, and a frame takes both sticks or neither, so a
-- ring's frame that took the sticks stopped the walking too (the author, 11 Dec). Here, as Controller
-- Forever and ConsolePort do it, two plain frames: a watcher (lets everything through) sees which
-- sticks moved, and a catcher (keeps everything) is shown just before the events to hold and
-- hidden before the ones to let by. A held share keeps its real stick too (Right with Camera): in
-- Forever the real stick turns the camera by itself. Plain frames shown and hidden: fine in a fight.
--
--   ns.StickHold(who, holds)   holds = { Movement = true, Camera = true } (nil: let go). The
--                              catch is what any holder asks for.
--   ns.heldStickTo             nil, or a function(stick, x, y, len) given each held stick event (the
--                              game's own event: a pad hardware event, UI/MinimapPoint.lua).

local _, ns = ...

-- Its part (Core/Lifecycle.lua). Setup makes the two frames once, out of a fight, the first time FamiliarPad
-- is on (a login in a fight: when it ends); ns.StickHold still makes them if asked first. Off hides them.
local part = ns.Part("StickHold")

local TWIN = { Left = "Movement", Right = "Camera", Gyro = "Look" }
-- (The order the game sends them in each frame.)
local SEQ = { "Left", "Right", "Gyro", "Movement", "Camera", "Look" }
local AT = { Left = 1, Right = 2, Gyro = 3, Movement = 4, Camera = 5, Look = 6 }
-- (A real stick turns the camera or walks by itself: the author's log of 11 Dec 8:02 AM kept 502 Camera
-- events in a ring and the camera still turned when he stood still. So a held share keeps its real
-- stick too: Camera keeps Right (and Gyro, and Look), Movement keeps Left.)
local KEEPS = { Left = "Movement", Movement = "Movement", Right = "Camera", Camera = "Camera", Gyro = "Camera", Look = "Camera" }
local holders, wanted = {}, {}
local watch, catch, ready
local moved, before = {}, {}
ns.stickHeld = {} -- (for the log and the tests: what was kept this session, by name)

local function Wants(name)
	return wanted[KEEPS[name]] or (name == "Look" and wanted.Look)
end

-- What is to come this frame: the real sticks out on the pad now (read at the end of the frame
-- before), with what the game does with each. A stick only just out counts once the game has
-- sent it (a frame), so a resting stick's jitter never counts.
local coming, index = {}, { Left = 1, Right = 2 }
local OUT, STILL_OUT = 0.2, 0.05
local function Coming()
	wipe(coming)
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	for name, at in pairs(index) do
		local stick = state and state.sticks and state.sticks[at]
		local len = stick and stick.len
		if (len and (len > OUT or (before[name] and len > STILL_OUT))) or (not len and before[name]) then
			coming[name], coming[TWIN[name]] = true, true
		end
	end
	if before.Gyro then
		coming.Gyro, coming.Look = true, true
	end
end

-- Up for what comes next if it is held, down if it is to go by, in the game's order. Nothing
-- known to come (sticks at rest): up if anything is held.
local function Place(at)
	for i = at + 1, #SEQ do
		local name = SEQ[i]
		if moved[name] or coming[name] then
			catch:SetShown(Wants(name) and true or false)
			return
		end
	end
	catch:SetShown(at == 0 and next(wanted) ~= nil)
end

local function Seen(stick, len)
	if TWIN[stick] and (len or 0) > 0 then
		moved[stick] = true
		moved[TWIN[stick]] = true
	end
end

-- The catcher keeps what it gets.
local function Caught(_, stick, x, y, len)
	Seen(stick, len)
	ns.stickHeld[stick] = (ns.stickHeld[stick] or 0) + 1
	if ns.heldStickTo then
		ns.heldStickTo(stick, x, y, len) -- (one taker at a time: Point at Minimap reads the held left stick)
	end
	if AT[stick] then Place(AT[stick]) end
end

-- The watcher sees every stick that gets past the catcher.
local function Watched(_, stick, _, _, len)
	Seen(stick, len)
	if AT[stick] then Place(AT[stick]) end
end

local function FrameEnd()
	moved, before = before, moved
	wipe(moved)
	Coming()
	Place(0)
end

local function Make()
	if ready ~= nil then
		return ready
	end
	if InCombatLockdown() or not CreateFrame then
		return false
	end
	watch = CreateFrame("Frame", nil, ns.Layer)
	catch = CreateFrame("Frame", nil, ns.Layer)
	if not (watch.EnableGamePadStick and watch.SetPropagateKeyboardInput) then
		ready = false
		return ready
	end
	for _, frame in ipairs({ watch, catch }) do
		frame:SetAllPoints(UIParent)
		frame:EnableGamePadStick(true)
		frame:Hide()
	end
	watch:SetFrameStrata("BACKGROUND")
	catch:SetFrameStrata("TOOLTIP")
	watch:SetPropagateKeyboardInput(true)
	catch:SetPropagateKeyboardInput(false)
	watch:SetScript("OnGamePadStick", ns.Metered("StickHold", Watched))
	catch:SetScript("OnGamePadStick", ns.Metered("StickHold", Caught))
	watch:SetScript("OnUpdate", ns.Metered("StickHold", FrameEnd))
	ready = true
	return ready
end
part.Setup = Make

-- The frames as the holders want them (made, out of a fight or in one: plain frames).
local function Apply()
	if next(wanted) and part.on then
		if ns.RingStick then
			index.Left, index.Right = ns.RingStick("Left"), ns.RingStick("Right")
		end
		watch:Show()
		Coming()
		Place(0)
	else
		watch:Hide()
		catch:Hide()
	end
	return true
end

function ns.StickHold(who, holds)
	holders[who] = holds
	wipe(wanted)
	for _, asked in pairs(holders) do
		for name, on in pairs(asked) do
			wanted[name] = wanted[name] or on
		end
	end
	if not Make() then
		return false
	end
	return Apply()
end
function part.Disable()
	if watch then
		watch:Hide()
		catch:Hide()
	end
end
function part.Enable()
	if ready then
		Apply()
	end
end
