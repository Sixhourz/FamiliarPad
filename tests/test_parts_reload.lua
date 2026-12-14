-- A login in a fight (a /reload in one; Core/Lifecycle.lua, promises 4 and 5): a part that sleeps starts
-- asleep, a part with a Setup is made and enabled when the fight ends, not before.

local said = {}
local function Say(line)
	table.insert(said, line)
end
local function Said()
	local text = table.concat(said, ", ")
	wipe(said)
	return text
end

local G, S

function AfterFiles(ns)
	G = ns.Part("TestSleep", { fight = "sleep" })
	G.Ticker(1, function() Say("G tick") end)
	function G.Enable() Say("G enable") end
	function G.Disable() Say("G disable") end
	S = ns.Part("TestSetup")
	function S.Setup() Say("S setup " .. (InCombatLockdown() and "in a fight" or "out")) end
	function S.Enable() Say("S enable") end
	function S.Disable() Say("S disable") end
	-- (The lockdown, as at a /reload in a fight: no PLAYER_REGEN_DISABLED after the login. Whether the game
	-- lets an add-on's login code make protected calls then is not known; the rest of FamiliarPad's login
	-- (Core/Press.lua's state driver) is let through here, so this test is the owner's alone. The game's
	-- answer is the in-game done test's step 4.)
	MOCK.combat = true
	local driver = RegisterStateDriver
	RegisterStateDriver = function(...)
		if not MOCK.combat then
			return driver(...)
		end
	end
end

function Run()
	check(InCombatLockdown(), "logged in in a fight")
	for _ = 1, 20 do
		MOCK.Advance(0.1)
	end
	lacks(Said(), "enable", "in the fight: nothing made, nothing enabled, no tick")
	check(not G.on, "the sleeping part starts asleep")
	MOCK.LeaveCombat()
	equal(Said(), "G enable, S setup out, S enable", "the fight's end: on, made and enabled, in load order")
end
