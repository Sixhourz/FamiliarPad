-- The owner and its parts (Core/Lifecycle.lua), logged in with Gamepad mode off: parts are off before
-- their login handlers, which are kept, not lost; Disable runs in reverse order (safe on a part that never
-- enabled); turned on, three passes: missed login handlers (once ever), missed world handlers, Enable.

local said = {}
local function Say(line)
	table.insert(said, line)
end
local function Said()
	local text = table.concat(said, ", ")
	wipe(said)
	return text
end

local A, B, C
function BeforeLoad()
	MOCK.gamepadMode = false
end

function AfterFiles(ns)
	A = ns.Part("TestA")
	A.On("PLAYER_LOGIN", function() Say("A login") end)
	A.On("PLAYER_ENTERING_WORLD", function(_, first) Say("A world " .. tostring(first)) end)
	A.Ticker(1, function() Say("A tick") end)
	function A.Enable() Say("A enable") end
	function A.Disable() Say("A disable") end
	B = ns.Part("TestB")
	B.On("PLAYER_LOGIN", function() Say("B login") end)
	B.On("PLAYER_ENTERING_WORLD", function(_, first) Say("B world " .. tostring(first)) end)
	function B.Enable() Say("B enable") end
	function B.Disable() Say("B disable") end
	C = ns.Part("TestC", { always = "a test of an always part" })
	C.On("PLAYER_LOGIN", function() Say("C login") end)
	function C.Enable() Say("C enable") end
	function C.Disable() Say("C disable") end
	-- (A pad event before the login: the login's look gives the answer, nothing is turned off before it.)
	MOCK.Fire("GAME_PAD_CONFIGS_CHANGED")
	MOCK.Fire("CVAR_UPDATE", "GamePadEnable", "1")
end

function Run(ns)
	local heard = {}
	ns.Listen("ACTIVE_CHANGED", function(_, on) table.insert(heard, tostring(on)) end)
	equal(Said(), "C login, C enable, B disable, A disable",
		"login with Gamepad mode off: no login handler of a part off; Disable in reverse order; the always part on")
	check(not ns.Active() and not A.on and not B.on and C.on, "the parts off, the always part on")
	MOCK.Advance(2)
	equal(Said(), "", "no ticker, no world handler")

	-- (A zone change while off: the replay still says it was the first login.)
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	MOCK.GamepadMode(true)
	equal(Said(), "A login, B login, A world true, B world true, A enable, B enable",
		"on: missed login handlers, then missed world handlers (the last arguments), then Enable, each in load order")
	equal(table.concat(heard, " "), "true", "ACTIVE_CHANGED true")
	MOCK.Advance(1)
	equal(Said(), "A tick", "the ticker starts")

	MOCK.GamepadMode(false)
	equal(Said(), "B disable, A disable", "off: Disable, reverse order")
	MOCK.GamepadMode(true)
	equal(Said(), "A enable, B enable", "on again: a login handler runs once ever")
end
