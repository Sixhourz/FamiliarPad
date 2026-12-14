-- Targeting by direction (the author, 9 Dec, item 12: "holding down L1 or R1 ... a little circle at
-- the player's feet for pointing the target direction ... I think we should add it, but make
-- it configurable and on by default").
--
-- What it is: the game's own. With its targeting bars, a shoulder held starts
-- C_GamepadTargeting (blizzard_gamepadtargeting/targetlogic.lua: SetFilter, Enable), the game
-- draws its ring at the character's feet at once and the right stick picks who it points at;
-- letting go (Disable) keeps the pick, and with nothing picked the release is a tap. FamiliarPad's
-- own targeting takes the shoulders, so the game never starts it: FamiliarPad starts and ends it the
-- same way, on the hold (the author, 10 Dec: "only shows the target circle ... when I start moving the
-- right stick"; it waited for the stick before, Controller Forever's way). The game's own calls
-- are made directly; nothing is written into the game's tables.
--
-- Scope: a shoulder held by itself whose tap is Target Nearest Friend (friends) or Target
-- Nearest Enemy (enemies), wherever the player put them (the author, 10 Dec: "if I switch the
-- targeting bindings, R1 still takings the target in direction"). Only the shoulders: they are
-- the buttons whose tap waits for the release, so a hold costs nothing. Only with FamiliarPad's
-- Targeting on, in play (no window of FamiliarPad's or the game's has the pad). Both shoulders held
-- is the camera (Core/Zoom.lua).
--
-- Promises:
--  1. The ring shows as soon as the shoulder is held; a release with the stick never pushed is
--     the shoulder's tap (the nearest one), as the game's.
--  2. A shoulder whose tap is neither targeting action does only its own bind: no ring.
--  3. Once another button is pressed with the shoulder held (its layer's button, a ring), the
--     picking ends and the stick is that button's until the shoulder is let go and held again.
--  4. While the stick picks, the camera rests (ns.CameraHold), and goes back as it ends.
--  5. Letting the shoulder go ends it and keeps the target; after a push that release is no tap.
--  6. It ends at once when a trigger or the other shoulder is held, when FamiliarPad's buttons lose
--     the pad (a window), and when FamiliarPad goes off.
--  7. Off (Targeting › Target In Direction), or FamiliarPad's Targeting off: nothing of this runs.
--  8. A call the game refuses is logged once and nothing else breaks.
--
-- Done when seen in the game: hold R1: the game's ring shows at your feet at once; push the right
-- stick toward an enemy: it is targeted and the camera doesn't turn; let go: the target stays.
-- Tap R1: the nearest enemy, as before. The same with L1 and a friend. Put Target Nearest Enemy
-- on L1 and something else on R1: holding L1 now picks enemies, R1 does only its new bind. In a
-- fight too: there, let go of the shoulder before the stick.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode; off, an aim under way stops.)
local part = ns.Part("Aim")

ns.defaults.aimTargeting = true
-- How far the stick must move from where it was at the press (squared): about a third of
-- its way. The secure release uses the same number (Core/Press.lua, "aimpush").
ns.AIM_PUSH = 0.12

function ns.AimTargeting()
	return ns.db ~= nil and ns.db.aimTargeting ~= false and ns.OwnTargeting()
end

local SHOULDER = { lb = { "PADLSHOULDER", 5 }, rb = { "PADRSHOULDER", 6 } }
local PICKS = { TARGETNEARESTFRIEND = "friends", TARGETNEARESTENEMY = "enemies" }

-- What holding a shoulder picks: "friends", "enemies" or nil, from the action its tap does now.
function ns.AimPicks(spot)
	local action = SHOULDER[spot] and ns.ButtonAction and ns.ButtonAction("", spot)
	return action and action.kind == "command" and PICKS[action.name] or nil
end
-- The shoulder that picks "friends" or "enemies" now, or nil (the action is on no shoulder).
function ns.AimShoulder(picks)
	for spot in pairs(SHOULDER) do
		if ns.AimPicks(spot) == picks then
			return spot
		end
	end
	return nil
end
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

-- FamiliarPad's play buttons have the pad: the shoulder's key still clicks one of them.
local function InPlay(spot)
	local action = GetBindingAction and GetBindingAction(SHOULDER[spot][1], true) or ""
	return action:find("^CLICK FamiliarPadButton") ~= nil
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

local function Start(spot, picks)
	local api, filters = C_GamepadTargeting, Enum and Enum.GamepadTargetingFilters
	if not (api and api.SetFilter and api.Enable and filters) then
		if not refused then
			refused = true
			ns.Log("error", "targeting by direction: the game has no C_GamepadTargeting here")
		end
		return
	end
	local filter = picks == "friends" and filters.Friendly or filters.Hostile
	if Call("SetFilter", api.SetFilter, filter) and Call("Enable", api.Enable) then
		running = spot
		ns.Log("input", "targeting by direction: %s on %s, %s", picks, spot,
			InCombatLockdown() and "in a fight (the release reads the stick)" or "out of a fight")
	end
end

-- The stick pushed while the ring shows: it picks now, so the camera rests and the release is
-- no tap.
local function Pushed()
	if held and not held.pushed then
		held.pushed = true
		ns.CameraHold("aim", true)
		ns.ShoulderUsed()
	end
end

local function Watch()
	local pad = held and Pad()
	local spot = held and held.spot
	local alone = pad and pad[spot] and not pad[spot == "lb" and "rb" or "lb"] and not pad.trigger
	if not alone or not part.on or not ns.AimTargeting() or not InPlay(spot) then
		Stop(not pad and "no pad" or not pad[spot] and "let go" or "the pad is elsewhere")
		-- (Still held with a trigger or the other shoulder: over until it is pressed again.)
		held = nil
		if ticker then
			ticker:Cancel()
			ticker = nil
		end
		return
	end
	if not running or held.pushed then
		return
	end
	local dx, dy = pad.x - held.x, pad.y - held.y
	if dx * dx + dy * dy > ns.AIM_PUSH then
		Pushed()
	end
end

part.Listen("PRESS", function(_, _, spot, isDown)
	if not isDown then
		return
	end
	if not SHOULDER[spot] then
		-- (Another button with the shoulder held: the stick is that button's now.)
		if held and not held.pushed then
			Stop("another button")
		end
		return
	end
	if held or not ns.AimTargeting() then
		return
	end
	local picks = ns.AimPicks(spot)
	local pad = picks and Pad()
	if not pad or pad.trigger or pad[spot == "lb" and "rb" or "lb"] then
		return
	end
	held = { spot = spot, x = pad.x, y = pad.y }
	Start(spot, picks)
	if not ticker then
		ticker = part.Ticker(0.05, Watch)
	end
end)

function part.Disable()
	Stop("FamiliarPad off")
	held = nil
	if ticker then
		ticker:Cancel()
		ticker = nil
	end
end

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
