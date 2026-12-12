-- Game/: the game's bag (ContainerFrameCombinedBags, the one-window bag the pad uses in Forever).
--   Game.Bags()   the game's bag frame, or nil

local _, ns = ...
local Game = ns.Game

function Game.Bags()
	return rawget(_G, "ContainerFrameCombinedBags")
end
