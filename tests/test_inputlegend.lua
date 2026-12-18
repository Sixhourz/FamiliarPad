-- The game's Input Legend (Core/InputLegend.lua): its setting held off while FamiliarPad is on, the game's
-- value back with Gamepad mode off, and the player's own tick in the game's Options kept.

function BeforeLoad()
	-- (The game's: on at first, kept for the character; Ketho's CVars list, branch forever.)
	MOCK.cvarValues.GamepadShowPersistentInputLegend = "1"
	MOCK.cvarInfo.GamepadShowPersistentInputLegend = { character = true }
end

function Run(ns)
	local CVAR = "GamepadShowPersistentInputLegend"
	equal(GetCVar(CVAR), "0", "FamiliarPad on: the game's Input Legend is held off")
	check(ns.char.held[CVAR] ~= nil, "in the character's file, where the game keeps it")
	MOCK.GamepadMode(false)
	equal(GetCVar(CVAR), "1", "Gamepad mode off: the game's Input Legend is back")
	MOCK.GamepadMode(true)
	equal(GetCVar(CVAR), "0", "on again: held off again")
	-- The player ticks Show Input Legend again in the game's Options while FamiliarPad is on.
	SetCVar(CVAR, "1")
	MOCK.GamepadMode(false)
	MOCK.GamepadMode(true)
	equal(GetCVar(CVAR), "1", "the player's own tick is kept across off and on")
	MOCK.GamepadMode(false)
	equal(GetCVar(CVAR), "1", "and off leaves it as the game had it")
end
