-- Off to on takes the login's order (Core/Lifecycle.lua): each part's missed PLAYER_LOGIN handlers, then its
-- missed PLAYER_ENTERING_WORLD handlers, then ACTIVE_CHANGED (true) for the files not moved yet, then
-- Enable. A part's doors are open by the time ACTIVE_CHANGED goes out, so a message sent from it (the binds,
-- BINDS_APPLIED) is heard by the parts. Logged in with Gamepad mode off.

local said = {}
local function Say(line)
	table.insert(said, line)
end
local function Said()
	local text = table.concat(said, ", ")
	wipe(said)
	return text
end

local P

function BeforeLoad()
	MOCK.gamepadMode = false
end

function AfterFiles(ns)
	P = ns.Part("TestOrder")
	P.On("PLAYER_LOGIN", function() Say("P login") end)
	P.On("PLAYER_ENTERING_WORLD", function() Say("P world") end)
	P.Listen("TEST_BINDS", function() Say("P heard binds") end)
	function P.Enable() Say("P enable") end
	function P.Disable() Say("P disable") end
	-- (A file not moved yet: it hears ACTIVE_CHANGED and sends a message, as Core/Press.lua re-binds.)
	ns.Listen("ACTIVE_CHANGED", function(_, on)
		Say("active " .. tostring(on))
		ns.Send("TEST_BINDS")
	end)
end

function Run()
	check(not P.on, "logged in with Gamepad mode off: the part is off")
	Said()
	MOCK.GamepadMode(true)
	equal(Said(), "P login, P world, active true, P heard binds, P enable",
		"on: login replay, world replay, ACTIVE_CHANGED true (its message heard by the part), then Enable")
	MOCK.GamepadMode(false)
	equal(Said(), "P disable, active false", "off as before: Disable, then ACTIVE_CHANGED false (not heard by the part)")
	MOCK.GamepadMode(true)
	equal(Said(), "active true, P heard binds, P enable", "on again: nothing to replay; ACTIVE_CHANGED, then Enable")
end
