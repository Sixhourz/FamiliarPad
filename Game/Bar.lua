-- Game/: the game's pad bar and its screens: the main bar (GamepadMainActionBarFrame) and its page unit
-- (the four sets, the override bars, the class slots), the spellbook's Bind and Edit Action Bar frame
-- (GamepadActionBarEditFrame), the Start wheel (GamepadRadial) and Edit Mode (EditModeManagerFrame).
--   Game.Bar()           the game's main pad bar, or nil
--   Game.PageUnit()      its page unit, or nil
--   Game.EditFrame()     the Bind / Edit Action Bar frame, or nil
--   Game.Radial()        the Start wheel, or nil (it loads with Blizzard_GamePad)
--   Game.EditMode()      Edit Mode's manager, or nil

local _, ns = ...
local Game = ns.Game

function Game.Bar()
	return rawget(_G, "GamepadMainActionBarFrame")
end

function Game.PageUnit()
	local bar = Game.Bar()
	return type(bar) == "table" and bar.PageUnit or nil
end

function Game.EditFrame()
	return rawget(_G, "GamepadActionBarEditFrame")
end

function Game.Radial()
	return rawget(_G, "GamepadRadial")
end

function Game.EditMode()
	return rawget(_G, "EditModeManagerFrame")
end
