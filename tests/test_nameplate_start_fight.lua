-- FamiliarPad's nameplate start values (Core/Nameplates.lua, part "NameplateStart") are set the first time
-- it is on. That first on in a fight (a first login, or /reload, in one) sets nothing then, and sets them
-- as the fight ends (ns.WhenSafe), not at the next login.

local driver
function AfterFiles()
	-- (The lockdown at the login. One write is let through, and only in the fight: Core/Press.lua's
	-- RegisterStateDriver(clock, "padlinehold", "idle") in its Enable. The twin's write guard blocks it
	-- when Gamepad mode comes on in a fight; what the game does is the in-game list's own step, unseen.
	-- Any other state driver written in the fight still goes to the guard, so this test is the
	-- nameplates' alone and hides no other write.)
	MOCK.combat = true
	driver = RegisterStateDriver
	RegisterStateDriver = function(frame, state, ...)
		local from = debug.getinfo(2, "S").source or ""
		if MOCK.combat and state == "padlinehold" and from:find("Core/Press.lua", 1, true) then
			return
		end
		return driver(frame, state, ...)
	end
end

function Run(ns)
	check(InCombatLockdown(), "(logged in in a fight)")
	check(not ns.db.nameplates.started, "a first on in a fight: nothing set in it")
	MOCK.LeaveCombat()
	check(ns.db.nameplates.started, "the fight over: the start values are set")
	RegisterStateDriver = driver
end
