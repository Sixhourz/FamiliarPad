-- Off to on takes the login's order (Core/Lifecycle.lua): each part's missed PLAYER_LOGIN handlers, then its
-- missed PLAYER_ENTERING_WORLD handlers, then Enable, in load order. Every part is on before any Enable runs,
-- so a message one part sends from its Enable (Core/Press.lua's re-bind, BINDS_APPLIED) is heard by a part
-- later in the order, in the same turn-on. Logged in with Gamepad mode off.

local said = {}
local function Say(line)
	table.insert(said, line)
end
local function Said()
	local text = table.concat(said, ", ")
	wipe(said)
	return text
end

local Q, P

function BeforeLoad()
	MOCK.gamepadMode = false
end

function AfterFiles(ns)
	-- (Earlier in the order: its Enable sends a message, as Core/Press.lua's re-bind does.)
	Q = ns.Part("TestSender")
	function Q.Enable()
		Say("Q enable")
		ns.Send("TEST_BINDS")
	end
	function Q.Disable() Say("Q disable") end
	P = ns.Part("TestOrder")
	P.On("PLAYER_LOGIN", function() Say("P login") end)
	P.On("PLAYER_ENTERING_WORLD", function() Say("P world") end)
	P.Listen("TEST_BINDS", function() Say("P heard binds") end)
	function P.Enable() Say("P enable") end
	function P.Disable() Say("P disable") end
end

function Run()
	check(not P.on, "logged in with Gamepad mode off: the part is off")
	Said()
	MOCK.GamepadMode(true)
	equal(Said(), "P login, P world, Q enable, P heard binds, P enable",
		"on: login replay, world replay, then Enable in load order; the message Q's Enable sends is heard by P")
	MOCK.GamepadMode(false)
	equal(Said(), "P disable, Q disable", "off: Disable, reverse load order")
	MOCK.GamepadMode(true)
	equal(Said(), "Q enable, P heard binds, P enable", "on again: nothing to replay; Q's message heard, then P's Enable")
end
