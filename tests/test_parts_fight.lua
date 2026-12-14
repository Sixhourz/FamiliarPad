-- The owner's second build (Core/Lifecycle.lua): parts that sleep in a fight (fight = "sleep", promise 4)
-- and part.Setup (promise 5), logged in with Gamepad mode on, out of a fight. A login in a fight (a
-- /reload): tests/test_parts_reload.lua. The first build's rows: tests/test_parts.lua.

local said = {}
local function Say(line)
	table.insert(said, line)
end
local function Said()
	local text = table.concat(said, ", ")
	wipe(said)
	return text
end

local G, S, T, N, H -- one that sleeps in a fight, one with a Setup, one switched on later, one never on, a second sleeper
local switchT = false

function AfterFiles(ns)
	G = ns.Part("TestSleep", { fight = "sleep" })
	G.Ticker(1, function() Say("G tick") end)
	function G.Enable() Say("G enable") end
	function G.Disable() Say("G disable") end
	S = ns.Part("TestSetup")
	function S.Setup() Say("S setup " .. (InCombatLockdown() and "in a fight" or "out")) end
	function S.Enable() Say("S enable") end
	function S.Disable() Say("S disable") end
	T = ns.Part("TestLateSetup", { on = function() return switchT end })
	function T.Setup() Say("T setup " .. (InCombatLockdown() and "in a fight" or "out")) end
	T.Ticker(1, function() Say("T tick") end)
	function T.Enable() Say("T enable") end
	function T.Disable() Say("T disable") end
	N = ns.Part("TestNeverOn", { on = function() return false end })
	function N.Setup() Say("N setup") end
	H = ns.Part("TestSleepToo", { fight = "sleep" })
	function H.Enable() Say("H enable") end
	function H.Disable() Say("H disable") end
	check(not pcall(ns.Part, "TestBadFight", { fight = "close" }), "fight is \"sleep\" or nothing")
end

local function Wait(seconds)
	for _ = 1, math.floor(seconds * 10 + 0.5) do
		MOCK.Advance(0.1)
	end
end

function Run(ns)
	-- Setup: once, out of a fight, right before the first Enable (after the login handlers).
	contains(Said(), "G enable, S setup out, S enable, H enable, T disable", "login: Setup right before the first Enable, load order")
	check(not N.made, "a part never on never runs its Setup")
	MOCK.GamepadMode(false)
	equal(Said(), "H disable, S disable, G disable", "off: Disable, reverse order")
	MOCK.GamepadMode(true)
	equal(Said(), "G enable, S enable, H enable", "on again: Setup isn't run again")

	-- fight = "sleep": off at once, no tick in the fight, back once after it.
	Wait(1)
	contains(Said(), "G tick", "the sleeping part ticks out of a fight")
	MOCK.EnterCombat()
	equal(Said(), "H disable, G disable", "a fight starts: the sleeping parts go off at once (before the lockdown), reverse load order")
	check(not G.on, "off in the fight")
	check(S.on, "a part that doesn't sleep stays on")
	Wait(2)
	lacks(Said(), "G tick", "no tick of its in the fight")
	G.Look()
	MOCK.GamepadMode(false)
	MOCK.GamepadMode(true)
	lacks(Said(), "G enable", "Look, or Gamepad mode on again, in the fight: still asleep")
	MOCK.LeaveCombat()
	equal(Said(), "G enable, H enable", "the fight's end: on again, once, in load order")
	Wait(1)
	contains(Said(), "G tick", "and ticks again")
	check(#ns.SafeWaiting() == 0, "nothing left in the queue")
	-- Gamepad mode off during the fight: off after it, on with it.
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	MOCK.LeaveCombat()
	Said()
	check(not G.on, "Gamepad mode off in the fight: off after it")
	MOCK.GamepadMode(true)
	contains(Said(), "G enable", "on with Gamepad mode")

	-- A part first switched on in a fight: Setup, its tickers and Enable wait for the fight's end.
	MOCK.EnterCombat()
	Said()
	switchT = true
	T.Look()
	T.Look()
	Wait(2)
	equal(Said(), "", "switched on in a fight: no Setup, no tick, no Enable yet")
	check(T.on, "the part counts as on (its doors open)")
	MOCK.LeaveCombat()
	equal(Said(), "G enable, H enable, T setup out, T enable", "the fight's end: Setup, then Enable, once")
	Wait(1)
	contains(Said(), "T tick", "its ticker starts after Setup")
	-- On, off and on again in a fight before it was made: made once, at the end.
	switchT = false
	T.Look()
	Said()
	-- Made once: off and on again later needs no Setup.
	MOCK.EnterCombat()
	switchT = true
	T.Look()
	MOCK.LeaveCombat()
	lacks(Said(), "T setup", "made once: no Setup again")
	check(T.on and T.made, "on, made")
end
