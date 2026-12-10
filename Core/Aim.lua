-- Targeting by direction (the author, 9 Dec, item 12: "holding down L1 or R1 ... a little circle at
-- the player's feet for pointing the target direction ... I think we should add it, but make
-- it configurable and on by default").
--
-- What it is: the game's own. With its targeting bars, a shoulder held starts
-- C_GamepadTargeting (blizzard_gamepadtargeting/targetlogic.lua: SetFilter, Enable), the game
-- draws its ring at the character's feet and the right stick picks who it points at; letting
-- go (Disable) keeps the pick. Padline's own targeting takes the shoulders, so the game never
-- starts it. Here Padline starts and ends it, the way Controller Forever's Target Swinger does:
-- only once the right stick is pushed with the shoulder held, until the shoulder is let go.
-- The game's own calls are made directly; nothing is written into the game's tables.
--
-- Scope: LB held by itself and the right stick pushed: friends. RB: enemies. Only with
-- Padline's Targeting on, in play (no window of Padline's or the game's has the pad). Not in
-- scope: the game's zoom, flip and centre of the camera while a shoulder is held.
--
-- Promises:
--  1. Nothing starts from a shoulder just held: the stick must be pushed after the press, so a
--     tap while the camera turns is still a tap.
--  2. Once another button is pressed with the shoulder held (its layer's button, a ring), the
--     stick is that button's: nothing starts until the shoulder is let go and held again.
--  3. While it runs the camera rests (ns.CameraHold), and goes back as it ends.
--  4. Letting the shoulder go ends it and keeps the target; that release is no tap.
--  5. It ends at once when a trigger or the other shoulder is held, when Padline's buttons lose
--     the pad (a window), and when Padline goes off.
--  6. Off (Targeting › Target In Direction), or Padline's Targeting off: nothing of this runs.
--  7. A call the game refuses is logged once and nothing else breaks.
--
-- Done when seen in the game: hold R1, push the right stick toward an enemy: the game's ring
-- shows, the enemy is targeted, the camera doesn't turn; let go of R1: the target stays and no
-- other enemy is taken. Tap R1 while turning the camera: the nearest enemy, as before. The
-- same with L1 and a friend. In a fight too: there, let go of the shoulder before the stick.

local _, ns = ...

ns.defaults.aimTargeting = true
-- How far the stick must move from where it was at the press (squared): about a third of
-- its way. The secure release uses the same number (Core/Press.lua, "aimpush").
ns.AIM_PUSH = 0.12

function ns.AimTargeting()
	return ns.db ~= nil and ns.db.aimTargeting ~= false and ns.OwnTargeting()
end

local SHOULDER = { lb = { "PADLSHOULDER", 5 }, rb = { "PADRSHOULDER", 6 } }
local held -- { spot, x, y, spoiled }: the shoulder down, and where the stick was at its press
local running -- "lb" or "rb" while the game's targeting runs
local ticker
local refused

local function Call(what, fn, ...)
	local ok, problem = pcall(fn, ...)
	if not ok and not refused then
		refused = true
		ns.Log("error", "targeting by direction: %s refused: %s", what, tostring(problem))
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
	return {
		lb = Down("PADLSHOULDER", 5), rb = Down("PADRSHOULDER", 6),
		trigger = Down("PADLTRIGGER", 7) or Down("PADRTRIGGER", 8),
		x = stick and stick.x or 0, y = stick and stick.y or 0,
	}
end

-- Padline's play buttons have the pad: the shoulder's key still clicks one of them.
local function InPlay(spot)
	local action = GetBindingAction and GetBindingAction(SHOULDER[spot][1], true) or ""
	return action:find("^CLICK PadlineButton") ~= nil
end

local function Stop(why)
	if running then
		local api = C_GamepadTargeting
		if api and api.Disable then
			Call("Disable", api.Disable)
		end
		ns.CameraHold("aim", false)
		ns.Log("input", "targeting by direction: ended (%s)", why)
		running = nil
	end
end

local function Start(spot)
	local api, filters = C_GamepadTargeting, Enum and Enum.GamepadTargetingFilters
	if not (api and api.SetFilter and api.Enable and filters) then
		if not refused then
			refused = true
			ns.Log("error", "targeting by direction: the game has no C_GamepadTargeting here")
		end
		return
	end
	local filter = spot == "lb" and filters.Friendly or filters.Hostile
	if Call("SetFilter", api.SetFilter, filter) and Call("Enable", api.Enable) then
		running = spot
		ns.CameraHold("aim", true)
		ns.ShoulderUsed()
		ns.Log("input", "targeting by direction: %s, %s", spot == "lb" and "friends" or "enemies",
			InCombatLockdown() and "in a fight (the release reads the stick)" or "out of a fight")
	end
end

local function Watch()
	local pad = held and Pad()
	local spot = held and held.spot
	local alone = pad and pad[spot] and not pad[spot == "lb" and "rb" or "lb"] and not pad.trigger
	if not alone or not ns.Active() or not ns.AimTargeting() or not InPlay(spot) then
		Stop(not pad and "no pad" or not pad[spot] and "let go" or "the pad is elsewhere")
		-- (Still held with a trigger or the other shoulder: over until it is pressed again.)
		held = nil
		if ticker then
			ticker:Cancel()
			ticker = nil
		end
		return
	end
	if running or held.spoiled then
		return
	end
	local dx, dy = pad.x - held.x, pad.y - held.y
	if dx * dx + dy * dy > ns.AIM_PUSH then
		Start(spot)
	end
end

ns.Listen("PRESS", function(_, _, spot, isDown)
	if not isDown then
		return
	end
	if not SHOULDER[spot] then
		-- (Another button with the shoulder held: the stick is that button's now.)
		if held and not running then
			held.spoiled = true
		end
		return
	end
	if held or not ns.AimTargeting() then
		return
	end
	local pad = Pad()
	if not pad or pad.trigger or pad[spot == "lb" and "rb" or "lb"] then
		return
	end
	held = { spot = spot, x = pad.x, y = pad.y }
	if not ticker and C_Timer and C_Timer.NewTicker then
		ticker = C_Timer.NewTicker(0.05, Watch)
	end
end)

ns.Listen("ACTIVE_CHANGED", function(_, on)
	if not on then
		Stop("Padline off")
	end
end)

-- The setting (Targeting › Target In Direction).
function ns.SetAimTargeting(on)
	ns.db.aimTargeting = on and true or false
	ns.Log("ui", "Target In Direction: %s", on and "On" or "Off")
	if not on then
		Stop("turned off")
	end
	ns.ApplyBinds("Target In Direction " .. (on and "on" or "off"))
end

-- (For the tests and the debug report.)
function ns.AimState()
	return running, held
end
