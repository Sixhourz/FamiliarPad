-- Game/: what FamiliarPad relies on in the game, one line each: where it is, what it must be, and
-- who reads it. The login self-test (Core/Check.lua, plan step A3) checks each line; a line here is
-- added in the same commit as the read that needs it.
--   Game.CONTRACT        the list: { path, kind, why }
--   Game.CheckContract() one result per line: { path, kind, why, ok, found } (found: the type there)

local _, ns = ...
local Game = ns.Game

Game.CONTRACT = {
	{ "GamepadMode", "table", "the game's pad mode: its controls manager and trigger modifiers (Game/Focus.lua)" },
	{ "GamepadMode.FrameControlsManager", "table", "which window has the pad (Game.Focused, Game.WindowUp)" },
	{ "GamepadMode.IsLeftModifierDown", "function", "one trigger held, the game's answer (Game.ModifierDown)" },
	{ "GamepadMode.IsRightModifierDown", "function", "the other trigger held, the game's answer (Game.ModifierDown)" },
	{ "GamepadMode.RegisterCrossBarModifierStateChanged", "function", "the bar redraws when a trigger changes (UI/Bar.lua)" },
	{ "GamepadSharedUtility.InputBindingManager", "table", "the game's controls stack (Game/Stack.lua)" },
	{ "GamepadSharedUtility.InputBindingManager.RemoveSet", "function", "FamiliarPad takes its keys back after a game set goes (Core/Press.lua)" },
	{ "GamepadSharedUtility.InputBindingManager.AddBindingSet", "function", "a game set put up (Core/Press.lua, UI/GameBind.lua, Core/Record.lua)" },
	{ "GamepadSharedUtility.InputBindingManager.IsOnlyCoreBindingSetActive", "function", "the gate: only the game's core set is up (Game.OnlyCore)" },
	{ "SmartNavigation", "table", "the game's pad pointer (Game/Pointer.lua)" },
	{ "SmartNavigation.GetCurrentButton", "function", "the button the pointer is on (Game.Pointed)" },
	{ "GamepadMainActionBarFrame", "table", "the game's pad bar (Game.Bar)" },
	{ "GamepadMainActionBarFrame.PageUnit", "table", "its four sets and override bars (Game.PageUnit)" },
	{ "GamepadActionBarEditFrame", "table", "the spellbook's Bind and Edit Action Bar (Game.EditFrame)" },
	{ "ContainerFrameCombinedBags", "table", "the game's bag (Game.Bags)" },
	{ "EditModeManagerFrame", "table", "Edit Mode (Game.EditMode)" },
}

local function Find(path)
	local value
	for part in path:gmatch("[^.]+") do
		if value == nil then
			value = rawget(_G, part)
		elseif type(value) ~= "table" then
			return nil
		else
			value = value[part]
		end
		if value == nil then
			return nil
		end
	end
	return value
end

function Game.CheckContract()
	local results = {}
	for _, line in ipairs(Game.CONTRACT) do
		local value = Find(line[1])
		table.insert(results, { path = line[1], kind = line[2], why = line[3], ok = type(value) == line[2], found = type(value) })
	end
	return results
end
