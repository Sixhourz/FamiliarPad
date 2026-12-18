-- The game's Input Legend kept off while FamiliarPad runs (the game's Options › Gamepad › Show Input
-- Legend, the CVar GamepadShowPersistentInputLegend, on at first, kept for the character).
--
-- The legend is GamepadPersistentInputLegend (blizzard_gamepad/ui/persistentinputlegend/
-- gamepadpersistentinputlegend.lua 6840487, 1.60.1.71346): a box at the screen's top left whose lines are
-- written into the game's code (L1 Friendly Targeting, R1 Enemy Targeting, R3 Ping, L3 Auto-Run, and fixed
-- lists while the shoulders are held). It never reads the binds, so with FamiliarPad on those buttons most
-- of its lines are untrue. docs/facts/controller-binds.md, "The game's Input Legend".
--
-- Promises:
--  1. The first time FamiliarPad is on for a character, the setting is held at 0 through the ledger: the
--     game's own CVar callback hides the box. Nothing of the legend's frames is touched (rule 11).
--  2. With Gamepad mode off the ledger gives the game's value back (the legend is the game's again).
--  3. The player's own choice wins: ticked again in the game's Options while FamiliarPad is on, the ledger
--     keeps the tick at off and writes it back at on, and this part never holds it at 0 again.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("InputLegend")

local CVAR = "GamepadShowPersistentInputLegend"
local WHO = "input legend"

function part.Enable()
	if not ns.Holds(WHO, CVAR) and GetCVar(CVAR) ~= nil then
		ns.Hold(WHO, CVAR, "0")
		ns.Log("ui", "the game's Input Legend held off (its lines name the game's buttons, not FamiliarPad's)")
	end
end
