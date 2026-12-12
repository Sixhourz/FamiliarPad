-- Game/: the game's bag (ContainerFrameCombinedBags, the one-window bag the pad uses in Forever).
--   Game.Bags()   the game's bag frame, or nil
--   Game.BAGS_NAME   its name

local _, ns = ...
local Game = ns.Game

Game.BAGS_NAME = "ContainerFrameCombinedBags" -- (its name, for /fpad check's line)

function Game.Bags()
	return rawget(_G, Game.BAGS_NAME)
end
