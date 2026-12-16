-- Game/: what FamiliarPad relies on in the game, one line each: where it is, what it must be, and
-- who reads it. The login self-test (Core/Check.lua, plan step A3) checks each line; a line here is
-- added in the same commit as the read that needs it.
--   Game.CONTRACT        the list: { path, kind, why }
--   Game.CheckContract() one result per line: { path, kind, why, ok, found } (found: the type there)

local _, ns = ...
local Game = ns.Game

Game.CONTRACT = {
	{ "GamepadMode", "table", "the game's pad mode: its controls manager and trigger modifiers (Game/Focus.lua)" },
	{ "GamepadMode.FrameControlsManager", "table", "which window has the pad (Game.Focused, Game.WindowUp; Hide Chat's GP.Managed)" },
	{ "GamepadMode.IsLeftModifierDown", "function", "one trigger held, the game's answer (Game.ModifierDown)" },
	{ "GamepadMode.IsRightModifierDown", "function", "the other trigger held, the game's answer (Game.ModifierDown)" },
	{ "GamepadMode.RegisterCrossBarModifierStateChanged", "function", "the bar redraws when a trigger changes (UI/Bar.lua)" },
	{ "GamepadSharedUtility.InputBindingManager", "table", "the game's controls stack (Game/Stack.lua)" },
	{ "GamepadSharedUtility.InputBindingManager.RemoveSet", "function", "FamiliarPad takes its keys back after a game set goes (Core/Press.lua)" },
	{ "GamepadSharedUtility.InputBindingManager.AddBindingSet", "function", "a game set put up (Core/Press.lua, UI/GameBind.lua, Core/Record.lua)" },
	{ "GamepadSharedUtility.InputBindingManager.IsOnlyCoreBindingSetActive", "function", "the gate: only the game's core set is up (Game.OnlyCore)" },
	{ "SmartNavigation", "table", "the game's pad pointer (Game/Pointer.lua)" },
	{ "SmartNavigation.GetCurrentButton", "function", "the button the pointer is on (Game.Pointed; Hide Chat's GP.Focused)" },
	{ "GamepadMainActionBarFrame", "table", "the game's pad bar (Game.Bar)" },
	{ "GamepadMainActionBarFrame.PageUnit", "table", "its four sets and override bars (Game.PageUnit)" },
	{ "GamepadActionBarEditFrame", "table", "the spellbook's Bind and Edit Action Bar (Game.EditFrame)" },
	{ "ContainerFrameCombinedBags", "table", "the game's bag (Game.Bags)" },
	{ "GamepadBagBar", "nil-or-table", "the worn bags' pictures the bag lays out in its grid (Game.BagPicture, UI/GameBags.lua's column)" },
	{ "ObjectiveTrackerFrame", "table", "the game's objectives tracker (Game.Tracker)" },
	{ "QuestObjectiveTracker", "table", "its Quests part: heading and blocks (Game.QuestTracker, UI/GameTracker.lua)" },
	{ "QuestObjectiveTracker.Header.Text", "table", "the Quests heading's words, faded under FamiliarPad's (UI/GameTracker.lua)" },
	{ "QuestObjectiveTracker.EnumerateActiveBlocks", "function", "the quests shown, to fade other zones' (UI/GameTracker.lua)" },
	{ "EditModeManagerFrame", "table", "Edit Mode (Game.EditMode)" },
	{ "GamepadMode.PopupHandler", "table", "the pop-ups that have the pad (Game.Popups)" },
	{ "GamepadMode.FrameControlsManager.shownFrames", "table", "the windows shown (Game.ShownFrames, Game.WindowUp; Hide Chat's GP.Managed)" },
	{ "SmartNavigation.IsShown", "function", "the pointer up (Game.PointerShown; Hide Chat's GP.Focused)" },
	{ "GamepadSharedUtility.InputBindingManager.PeekName", "function", "the top set's name (Game.StackTop, the gate's log)" },
	{ "SmartNavigation.activeInfo", "nil-or-table", "the window the pointer walks and its grid, for the debug log (Game.PointerPanel)" },
	{ "GamepadRadial", "table", "the Start wheel (Game.Radial; it loads with Blizzard_GamePad)" },
	{ "GamepadMode.FrameControlsManager.FrameShown", "function", "a window of FamiliarPad's own joins the list (Game.JoinList: /fpad listtest, Add-on Buttons)" },
	{ "GamepadMode.FrameControlsManager.FrameHidden", "function", "and leaves it (Game.LeaveList: /fpad listtest, Add-on Buttons)" },
	{ "SmartNavigation.SetTargetButtonForFrame", "function", "the cursor put on a button of FamiliarPad's own window (Game.PointAt: /fpad listtest)" },
	{ "SmartNavigation.RefreshButtonGroups", "function", "the cursor's map of FamiliarPad's own window built again (Game.Rescan: /fpad listtest)" },
	{ "SmartNavigation_AddIgnoreInputNavigationOverride", "function", "the cursor stays on a row for Left / Right (Game.HoldSideways: /fpad listtest)" },
	{ "SMART_NAV_INPUT_DIRECTION", "table", "the cursor's directions, for the override (Game.HoldSideways, Game.FunctionJump)" },
	-- Hide Chat (Core/ChatHide/Gamepad.lua, Forever Chat Toggle's engine, kept as it is: rule 11) reads these itself.
	{ "GamepadMode.FrameControlsManager.topSuspendedFrame", "nil-or-table", "Hide Chat's freeze guard walks the suspend chain (GP.SuspendLoop)" },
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
		-- ("nil-or-table": a field the game sets only at times, here only while a window is suspended.)
		local ok = type(value) == line[2] or (line[2] == "nil-or-table" and (value == nil or type(value) == "table"))
		table.insert(results, { path = line[1], kind = line[2], why = line[3], ok = ok, found = type(value) })
	end
	return results
end
