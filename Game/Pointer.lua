-- Game/: the game's pad pointer (SmartNavigation): whether it is up, the button it is on, and that
-- button's kind (its buttonContext). Read only: FamiliarPad never moves it.
--   Game.Nav()            the pointer's table, or nil
--   Game.PointerShown()   whether the pointer is up (false if it can't say)
--   Game.Pointed()        the button the pointer is on (a table), or nil
--   Game.PointedKind()    that button's buttonContext ("ButtonContext_ContainerFrameItemButton"...), or nil

local _, ns = ...
local Game = ns.Game

function Game.Nav()
	return Game.Expect("SmartNavigation", rawget(_G, "SmartNavigation"))
end

function Game.PointerShown()
	local nav = Game.Nav()
	if not (nav and type(nav.IsShown) == "function") then
		return false
	end
	local ok, up = pcall(nav.IsShown, nav)
	return ok and up and true or false
end

function Game.Pointed()
	local nav = Game.Nav()
	local ok, button = pcall(function() return nav and nav.GetCurrentButton and nav:GetCurrentButton() end)
	return ok and type(button) == "table" and button or nil
end

function Game.PointedKind()
	local button = Game.Pointed()
	return button and button.buttonContext or nil
end
