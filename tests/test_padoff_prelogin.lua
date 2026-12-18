-- Before the login FamiliarPad is off: the game sends some events before PLAYER_LOGIN (its Edit Mode's
-- EDIT_MODE_LAYOUTS_UPDATED, seen in every login's log on 18 Dec; tests/verify.py sends it so), and no part
-- may hear one before the login look knows the Gamepad mode. Seen 18 Dec: logged in with the mode off, the
-- Layouts part followed that early event, put a Button Layout back, and Progress Bars held the game's
-- experience and reputation bars see-through; let go a moment later, the fade had not drawn yet, so the
-- let-go was lost and the game's bars stayed at alpha 0 with FamiliarPad off.

local made = {}
local function Global(name, frame)
	_G[name] = frame
	table.insert(made, name)
	return frame
end

function BeforeLoad()
	MOCK.gamepadMode = false
	FamiliarPadDB = { layoutInUse = "Wide Screen" } -- (the last session's layout, as in the author's file)
	local main = Global("MainStatusTrackingBarContainer", CreateFrame("Frame", "MainStatusTrackingBarContainer", UIParent))
	main:SetSize(596, 14)
	local second = Global("SecondaryStatusTrackingBarContainer", CreateFrame("Frame", "SecondaryStatusTrackingBarContainer", UIParent))
	second:SetSize(596, 14)
end

-- What a frame shows as: the value of one of FamiliarPad's fades playing on it, else its own alpha.
local function Seen(driver, frame)
	for _, group in ipairs(driver.animationGroups or {}) do
		local step = group.steps[1]
		if group.playing and step and step.target == frame then
			return step.toAlpha
		end
	end
	return frame:GetAlpha() or 1
end

function Run(ns)
	local Im = ns.Immersion
	local driver = Im.driver
	-- (The twin's Advance runs timers only: the fades step on the driver's OnUpdate, ticked here.)
	local function tick(seconds)
		for _ = 1, math.ceil(seconds / 0.05) do
			MOCK.Advance(0.05)
			local update = driver.scripts.OnUpdate
			if update then
				update(driver, 0.05)
			end
		end
	end
	check(not ns.PadModeOn(), "logged in with Gamepad mode off")
	equal(ns.db.layoutInUse, "Wide Screen", "the game's layouts sent before the login: no part heard them")
	tick(1)
	equal(Seen(driver, MainStatusTrackingBarContainer), 1, "the game's experience bar shows")
	equal(Seen(driver, SecondaryStatusTrackingBarContainer), 1, "and its reputation bar")
	check(not Im.Faded(MainStatusTrackingBarContainer), "nothing of FamiliarPad's held on it")

	-- A hold let go in the same moment, before its fade drew a frame: nothing stays on the game's frame.
	local frame = CreateFrame("Frame", nil, UIParent)
	Im.Hold(frame, true)
	Im.Hold(frame, false)
	tick(1)
	equal(Seen(driver, frame), 1, "a hold let go before its fade drew: the frame shows")
	check(not Im.Faded(frame), "and isn't faded")

	MOCK.GamepadMode(true)
	check(ns.PadModeOn(), "Gamepad mode on")
	tick(1)
	check(ns.db.layoutInUse ~= "Wide Screen", "on: the layout in use is followed now")
	for _, name in ipairs(made) do
		_G[name] = nil
	end
end
