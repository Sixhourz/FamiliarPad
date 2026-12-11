-- Holding what a stick does (walking, turning the camera) while the stick itself still reaches the
-- game, so its direction keys still come (Cast On: Stick Release, Core/Press.lua) and Padline can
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
-- hidden after them, and at each frame's end. Plain frames shown and hidden: fine in a fight.
--
--   ns.StickHold(who, holds)   holds = { Movement = true, Camera = true } (nil: let go). The
--                              catch is what any holder asks for.

local _, ns = ...

local TWIN = { Left = "Movement", Right = "Camera", Gyro = "Look" }
local NEXT = { Movement = "Camera", Camera = "Look" }
local holders, wanted = {}, {}
local watch, catch, ready
local moved = {}
ns.stickHeld = {} -- (for the log and the tests: what was kept this session, by name)

local function Wants(name)
	return wanted[name] or (name == "Look" and wanted.Camera)
end

-- The catcher keeps what it gets: a real stick still to come (which holds nothing itself: noted,
-- and it stays up), or an event to hold, after which it steps aside unless the next one is held too.
local function Caught(_, stick, _, _, len)
	if TWIN[stick] then
		if (len or 0) > 0 then
			moved[stick] = true
			moved[TWIN[stick]] = true
		end
		return
	end
	ns.stickHeld[stick] = (ns.stickHeld[stick] or 0) + 1
	local after = NEXT[stick]
	while after and not moved[after] do
		after = NEXT[after]
	end
	if not (after and Wants(after)) then
		catch:Hide()
	end
end

-- The watcher sees every stick that gets past the catcher.
local function Watched(_, stick, _, _, len)
	if TWIN[stick] then
		if (len or 0) > 0 then
			moved[stick] = true
			moved[TWIN[stick]] = true
		end
		-- (The first event to hold comes after the last real stick: shown now, it keeps the
		-- real sticks still to come too, which hold nothing themselves.)
		local first = moved.Movement and "Movement" or moved.Camera and "Camera" or moved.Look and "Look"
		if first and Wants(first) then
			catch:Show()
		end
	elseif NEXT[stick] then
		-- (One that went by, not held: hold what comes next if it is wanted.)
		local after = NEXT[stick]
		while after and not moved[after] do
			after = NEXT[after]
		end
		if after and Wants(after) then
			catch:Show()
		end
	end
end

local function FrameEnd()
	wipe(moved)
	catch:Hide()
end

local function Make()
	if ready ~= nil then
		return ready
	end
	if InCombatLockdown() or not CreateFrame then
		return false
	end
	watch = CreateFrame("Frame", nil, UIParent)
	catch = CreateFrame("Frame", nil, UIParent)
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
	watch:SetScript("OnGamePadStick", Watched)
	catch:SetScript("OnGamePadStick", Caught)
	watch:SetScript("OnUpdate", FrameEnd)
	ready = true
	return ready
end
ns.On("PLAYER_LOGIN", Make)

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
	if next(wanted) then
		watch:Show()
	else
		watch:Hide()
		catch:Hide()
	end
	return true
end
