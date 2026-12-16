-- Game/: the game's bag (ContainerFrameCombinedBags, the one-window bag the pad uses in Forever).
--   Game.Bags()   the game's bag frame, or nil
--   Game.BAGS_NAME   its name

local _, ns = ...
local Game = ns.Game

Game.BAGS_NAME = "ContainerFrameCombinedBags" -- (its name, for /fpad check's line)

function Game.Bags()
	return rawget(_G, Game.BAGS_NAME)
end

-- The game's pictures of the worn bags (GamepadBagBar, the pad's bag bar): with the pad the bag lays
-- each one out in its grid, in front of that bag's slots (containerframe.lua 5613773, UpdateItemLayout
-- l.1080). Read only; nil without the bar or that bag.
--   Game.BagPicture(id)   the picture's button for bag id (0 the backpack, the key ring's id too)
function Game.BagPicture(id)
	local bar = rawget(_G, "GamepadBagBar")
	local get = type(bar) == "table" and bar.GetBagButton
	if type(get) ~= "function" then
		return nil
	end
	local ok, button = pcall(get, bar, id)
	return ok and type(button) == "table" and button or nil
end
