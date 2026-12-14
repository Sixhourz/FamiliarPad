-- Point at Minimap, from Minimap Settings and its own special action by the minimap (the author, 12 Dec 5:12 PM CT, card "Which way
-- should FamiliarPad show minimap node names?": "Test Point at Minimap first"; board MinimapNodeNames).
--
-- With a mouse, the player hovers a node dot on the minimap and the game names it. No add-on can read the
-- dots (docs/facts/minimap.md): the game names them only for what is under the real mouse pointer
-- (Minimap_OnUpdate -> GameTooltip:SetMinimapMouseover). An add-on may move that pointer, once for each pad
-- press (SetCursorPosition). So this puts the game's world map crosshair on the minimap and, on each press,
-- the real pointer under it: the game then shows its own tooltip. FamiliarPad reads nothing of the minimap
-- or the tooltip but where the pointer is, for the log.
--
-- Promises:
--  1. The menu's last row, Point at Minimap, starts it, out of a fight: the crosshair at the
--     minimap's middle, and the real pointer put there.
--  2. Each D-pad press moves the crosshair a step that way (never past the minimap's round edge) and puts
--     the real pointer under it; {bottom} puts it there again. Either stick does the same while the game
--     lets a stick move the pointer (C_LimitedInput); the character doesn't walk and the camera doesn't
--     turn meanwhile (ns.StickHold). While the game's tooltip names a dot, the pointer stays put until
--     the stick is pushed nearly all the way (STICK_PAST): it sticks to dots.
--  3. {right} goes back to the menu's list; closing the menu or a fight ends it. The game's camera mode
--     (SetGamePadFreeLook) is turned off while it runs, as the pointer needs, and put back as it was.
--  4. The log ("minimap point", kept with Debug off as the check's lines are) says, for each press: allowed or refused, where the pointer was asked to go
--     and where it is, whether it is over the minimap, and whether the game's tooltip showed: the test's
--     answer, read from the saved file.
--
-- SEEN in the game (the author, 12 Dec 5:45 PM CT, "Looks like it works"; his saved file: the pointer put
-- on the minimap, "over minimap true", every press and stick move allowed). The sticky feel on a named dot
-- is not in that log yet.

local _, ns = ...
local UI = ns.UI

local Point = {}
UI.MinimapPoint = Point
local part = ns.Part("MinimapPoint")

local CROSS = "gamepad-mapquestlog-cursor-diamond-gold"
Point.CROSS = CROSS
local STEP, CROSS_SIZE = 4, 22 -- (a step in the minimap's own units: about a node dot's half width)
local STICK_OUT, STICK_WAIT = 0.5, 0.06
-- (the author, 12 Dec 5:35 PM CT: "it snaps to the points". Add-ons can't know where the dots are, so the
-- pointer sticks once the game names one: it stays until the stick is pushed nearly all the way.)
local STICK_PAST = 0.9

local mark, on, freeLookWas, stickWait
local x, y = 0, 0
local tally = { moved = 0, refused = 0, stickMoved = 0, stickRefused = 0 }

local function Map()
	local map = rawget(_G, "Minimap")
	return map and map.GetCenter and map:GetCenter() and map or nil
end

local function Call(name, ...)
	local fn = rawget(_G, name)
	if type(fn) ~= "function" then
		return false, "missing"
	end
	return pcall(fn, ...)
end

-- May the pointer move now (the game's own answer), or nil when the client has no such call.
local function Allowed()
	local limited = rawget(_G, "C_LimitedInput")
	if not (limited and limited.LimitedInputAllowed) then
		return nil
	end
	local kind = rawget(_G, "Enum") and Enum.LimitedInputType and Enum.LimitedInputType.MouseMove or 0
	local ok, yes = pcall(limited.LimitedInputAllowed, kind)
	return ok and yes or false
end

local function Show()
	local map = Map()
	if not (mark and map) then
		return
	end
	mark:ClearAllPoints()
	mark:SetPoint("CENTER", map, "CENTER", x, y)
	mark:Show()
end

-- Where the crosshair is, in the pointer's own units (GetCursorPosition's): a frame's point times its
-- effective scale. SetCursorPosition takes these, not UIParent's: the author's log of 12 Dec 5:31 PM CT
-- read the pointer back at the very numbers asked (asked 2736,1043; pointer raw 2732,1043), and the first
-- build, which sent UIParent's units, put it off the minimap (docs/facts/minimap.md).
local function Spot()
	local map = Map()
	local cx, cy = map:GetCenter()
	local scale = map:GetEffectiveScale() or 1
	return (cx + x) * scale, (cy + y) * scale
end

-- After a frame: where the real pointer is, and what the game did with it (promise 4).
local function Report(how, wantX, wantY, done)
	part.After(0.1, function()
		local map = Map()
		local px, py = GetCursorPosition()
		local over = map and map.IsMouseOver and map:IsMouseOver()
		local tip = rawget(_G, "GameTooltip")
		local shown = tip and tip:IsShown() and true or false
		local lines = shown and tip.NumLines and tip:NumLines() or 0
		local first = shown and rawget(_G, "GameTooltipTextLeft1")
		local text = first and first.GetText and first:GetText() or ""
		local left, bottom, width, height = 0, 0, 0, 0
		if map and map.GetRect then
			left, bottom, width, height = map:GetRect()
			local s = map:GetEffectiveScale() or 1
			left, bottom, width, height = (left or 0) * s, (bottom or 0) * s, (width or 0) * s, (height or 0) * s
		end
		ns.Log("check", "minimap point: %s %s; asked %.0f,%.0f; pointer %.0f,%.0f; minimap %.0f-%.0f, %.0f-%.0f; over minimap %s; game tooltip %s (%d lines) %s",
			how, done, wantX, wantY, px or 0, py or 0, left, left + width, bottom, bottom + height,
			tostring(over), shown and "shown" or "not shown", lines, text)
	end)
end

-- The real pointer under the crosshair: only from a pad press (the game allows one move for each).
local function Put(how)
	if not on then
		return false
	end
	Show()
	local wantX, wantY = Spot()
	local allowed = Allowed()
	local ok, why = Call("SetCursorPosition", wantX, wantY)
	local stick = how == "stick"
	if ok then
		tally[stick and "stickMoved" or "moved"] = tally[stick and "stickMoved" or "moved"] + 1
	else
		tally[stick and "stickRefused" or "refused"] = tally[stick and "stickRefused" or "refused"] + 1
	end
	if not stick or not ok or tally.stickMoved <= 3 then
		Report(how, wantX, wantY, ("%s (game says %s%s)"):format(ok and "moved" or "refused", tostring(allowed),
			ok and "" or (", " .. tostring(why))))
	end
	return ok
end

-- A step, kept inside the minimap's round edge.
local function Step(dx, dy)
	local map = Map()
	local radius = map and (math.min(map:GetWidth(), map:GetHeight()) / 2 - 4) or 60
	x, y = x + dx, y + dy
	local far = math.sqrt(x * x + y * y)
	if far > radius then
		x, y = x / far * radius, y / far * radius
	end
end

local MOVES = { up = { 0, 1 }, down = { 0, -1 }, dleft = { -1, 0 }, dright = { 1, 0 } }

-- The held left stick (ns.heldStickTo): a step its way at most every 0.06 s, if the game lets it move.
local function Named()
	local tip = rawget(_G, "GameTooltip")
	return tip and tip:IsShown() and (not tip.NumLines or tip:NumLines() > 0) or false
end
Point.Named = Named

local function Stick(stick, sx, sy, len)
	if not on or (stick ~= "Left" and stick ~= "Right") or (len or 0) < STICK_OUT then
		return
	end
	if Named() and len < STICK_PAST then
		return -- (stuck on a named dot)
	end
	local now = GetTime()
	if stickWait and now < stickWait then
		return
	end
	stickWait = now + STICK_WAIT
	Step(STEP * sx / len, STEP * sy / len)
	Put("stick")
end
Point.Stick = Stick

function Point.IsOn()
	return on == true
end

function Point.Stop(why)
	if not on then
		return
	end
	on = false
	if mark then
		mark:Hide()
	end
	ns.heldStickTo = nil
	ns.StickHold("minimappoint", nil)
	if freeLookWas ~= nil then
		Call("SetGamePadFreeLook", freeLookWas)
	end
	freeLookWas = nil
	ns.Log("check", "minimap point: off (%s); pad moved %d, refused %d; stick moved %d, refused %d", why or "",
		tally.moved, tally.refused, tally.stickMoved, tally.stickRefused)
end

-- Promise 1: from a press on the menu's row. (Gamepad mode off and a fight refuse it in the owner,
-- Core/Lifecycle.lua: part.Screen; it lives inside Minimap Settings, so the window is already gone.)
local screen
function Point.Start()
	return screen.Open()
end
local function StartNow()
	if on or not Map() then
		return false
	end
	if not mark then
		mark = CreateFrame("Frame", nil, Map())
		mark:SetFrameStrata("TOOLTIP")
		mark:SetSize(CROSS_SIZE, CROSS_SIZE)
		mark.pic = mark:CreateTexture(nil, "OVERLAY")
		mark.pic:SetAllPoints()
		if UI.HasArt(CROSS) then
			mark.pic:SetAtlas(CROSS)
		else
			UI.Fill(mark.pic, UI.COLOR.title)
		end
		mark:Hide()
	end
	on, x, y, stickWait = true, 0, 0, nil
	for key in pairs(tally) do
		tally[key] = 0
	end
	local freeLook = rawget(_G, "IsGamePadFreelookEnabled")
	local ok, was = pcall(freeLook or function() return nil end)
	freeLookWas = ok and was
	if freeLookWas ~= nil then
		Call("SetGamePadFreeLook", false)
	end
	ns.StickHold("minimappoint", { Camera = true, Movement = true })
	ns.heldStickTo = Stick
	ns.Log("check", "minimap point: on (camera mode was %s, can control cursor %s)", tostring(freeLookWas),
		tostring(select(2, Call("CanGamePadControlCursor"))))
	Put("start")
	return true
end

-- Promise 2 and 3: the menu hands it every press while it is on.
function Point.Pad(spot)
	if not on then
		return false
	end
	local move = MOVES[spot]
	if move then
		Step(move[1] * STEP, move[2] * STEP)
		Put(spot)
	elseif spot == "bottom" then
		Put("again")
	elseif spot == "right" then
		Point.Stop("Back")
	end
	return true
end

-- The owner stops it as a fight starts and with Gamepad mode off (why "fight", "padoff").
screen = part.Screen({ name = "Point at Minimap", Open = StartNow, Close = Point.Stop, IsOpen = Point.IsOn })

-- (For the tests.)
function Point.Where() return x, y end
function Point.Tally() return tally end
function Point.Mark() return mark end
