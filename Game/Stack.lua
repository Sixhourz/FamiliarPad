-- Game/: the game's own controls stack (GamepadSharedUtility.InputBindingManager, inputbindingmanager.lua
-- 6236301 at 1.60.1): each game window, Edit Mode, the map or a pop-up puts its set of keys on top, and
-- takes it off again. Read only here; hooks on it go through Game.Hook.
--   Game.Stack()       the manager, or nil
--   Game.OnlyCore()    true when only the game's core set is up, false with a set of a window's on top,
--                      nil when the stack can't say
--   Game.StackTop()    the name of the set on top, or nil

local _, ns = ...
local Game = ns.Game

function Game.Stack()
	local util = Game.Expect("GamepadSharedUtility", rawget(_G, "GamepadSharedUtility"))
	return util and Game.Expect("GamepadSharedUtility.InputBindingManager", util.InputBindingManager) or nil
end

function Game.OnlyCore()
	local manager = Game.Stack()
	if not (manager and type(manager.IsOnlyCoreBindingSetActive) == "function") then
		return nil
	end
	local ok, only = pcall(manager.IsOnlyCoreBindingSetActive, manager)
	if not ok then
		return nil
	end
	return only and true or false
end

function Game.StackTop()
	local manager = Game.Stack()
	if not (manager and type(manager.PeekName) == "function") then
		return nil
	end
	local ok, name = pcall(manager.PeekName, manager)
	return ok and name or nil
end
