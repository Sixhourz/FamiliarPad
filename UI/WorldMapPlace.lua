-- The world map's place (the author, 18 Dec, card "Add the world map as a piece you can move in Edit Mode?":
-- "Yes, with a stand-in box"; docs/SPEC.md "World Map in Edit Mode").
--
-- The game's Edit Mode has no world map piece (Enum.EditModeSystem in Forever has none), and FamiliarPad never
-- opens the map (rule 11), so FamiliarPad Edit Mode shows a stand-in box, World Map, at the map's size. Put
-- somewhere, the map opens there: each time the game shows it or lays it out again (WorldMapFrame is a UI panel,
-- RegisterUIPanel area "left" in blizzard_worldmap.lua 1983862; the game's panel layout sets its points on every
-- open, small to full, and another panel beside it), FamiliarPad sets its middle back to the place.
--
-- Only ClearAllPoints and SetPoint on the map, after the game has placed it: it is never opened, closed, hidden
-- or marked, and none of its functions are called. The map is not a protected frame, so this works in a fight;
-- if the game ever makes it one, the place waits for the fight's end (ns.WhenSafe). Off with Gamepad mode
-- (rule 14): the map stays where the game puts it, which it does again at its next open.

local _, ns = ...
local part = ns.Part("WorldMapPlace")

ns.defaults.worldMap = {
	at = nil, -- { x, y }: the map's middle from the screen's middle; nil = where the game puts it
}

local WorldMap = {}
ns.WorldMapPlace = WorldMap

local placing = false -- (our own SetPoint, which the SetPoint hook sees too)
local hooked = nil -- (the map frame hooked, once)
local gamePoints = nil -- the points the game last gave the map, to give them back
local gameMiddle = nil -- { x, y }: where those put its middle
local moved = false -- the map is where FamiliarPad put it now

local function Map()
	local map = rawget(_G, "WorldMapFrame")
	return type(map) == "table" and map.SetPoint and map or nil
end

-- The map's size on the screen, in UIParent's units (as it opens now: small or full).
function WorldMap.Size()
	local map = Map()
	local width, height = map and map:GetWidth() or 0, map and map:GetHeight() or 0
	if width <= 0 or height <= 0 then
		width, height = 1002, 668 -- (the small map's size in the game's templates, until the map has one)
	end
	local ratio = map and (map:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1) or 1
	return width * ratio, height * ratio
end

-- Where its middle is: the place, else where the game last put it, else the screen's middle.
function WorldMap.Get()
	local at = ns.db.worldMap.at
	if at then
		return at.x, at.y
	end
	if gameMiddle then
		return gameMiddle[1], gameMiddle[2]
	end
	local map = Map()
	if map and map:GetNumPoints() > 0 and not moved then
		return ns.AnchoredMiddle(map)
	end
	return 0, 0
end

-- The map to its place, while it shows and Gamepad mode is on.
function WorldMap.Place()
	local map, at = Map(), ns.db.worldMap.at
	if not (part.on and map and at and map:IsShown()) or placing then
		return
	end
	if InCombatLockdown() and map:IsProtected() then
		ns.WhenSafe("worldmap.place", WorldMap.Place)
		return
	end
	-- (Kept on the screen at the size it opens now: a place set on the small map, the full one bigger.)
	local width, height = WorldMap.Size()
	local roomX = math.max(0, (UIParent:GetWidth() - width) / 2)
	local roomY = math.max(0, (UIParent:GetHeight() - height) / 2)
	local x = math.max(-roomX, math.min(roomX, at.x))
	local y = math.max(-roomY, math.min(roomY, at.y))
	local ratio = (map:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
	placing = true
	map:ClearAllPoints()
	map:SetPoint("CENTER", UIParent, "CENTER", x / ratio, y / ratio)
	placing = false
	moved = true
end

-- The map back where the game last put it (no place, Gamepad mode off): its own points again.
function WorldMap.GiveBack()
	local map = Map()
	if not (map and moved and gamePoints) then
		return
	end
	if InCombatLockdown() and map:IsProtected() then
		ns.WhenSafe("worldmap.place", WorldMap.GiveBack)
		return
	end
	placing = true
	map:ClearAllPoints()
	for _, point in ipairs(gamePoints) do
		map:SetPoint(unpack(point))
	end
	placing = false
	moved = false
end

-- After the game set a point: its points and the middle they give, kept; then the place again.
local function GameSet()
	if placing then
		return
	end
	local map = Map()
	moved = false
	gamePoints = {}
	for index = 1, map:GetNumPoints() do
		gamePoints[index] = { map:GetPoint(index) }
	end
	gameMiddle = { ns.AnchoredMiddle(map) }
	WorldMap.Place()
end

-- (The game's panel layout sets the map's points on each open and each re-layout: after any SetPoint of the
-- game's, the place again. Shown: the same, for an open that sets no point.)
local function Hook()
	local map = Map()
	if not map or hooked == map then
		return
	end
	hooked = map
	part.Hook(map, "SetPoint", GameSet, "worldmap SetPoint")
	-- (A new scale moves a point set in the map's own units: the place again.)
	part.Hook(map, "SetScale", function() if moved then WorldMap.Place() end end, "worldmap SetScale")
	part.HookScript(map, "OnShow", WorldMap.Place, "worldmap OnShow")
end

part.On("ADDON_LOADED", function(name)
	if name == "Blizzard_WorldMap" then
		Hook()
	end
end)
function part.Enable()
	Hook() -- (a map loaded while off is hooked now)
	WorldMap.Place()
end
-- (Off: the map back at the game's place now, not only at its next open: rule 14.)
function part.Disable()
	WorldMap.GiveBack()
end

-- Edit Mode's piece: the stand-in box (its own frame none: the map may not be opened).
ns.OwnPiece({
	id = "worldmap", name = "World Map",
	Frame = function() return nil end,
	Size = WorldMap.Size,
	Get = function() return WorldMap.Get() end,
	Set = function(_, x, y)
		ns.db.worldMap.at = { x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
		WorldMap.Place()
	end,
	Reset = function()
		ns.db.worldMap.at = nil
		WorldMap.GiveBack()
	end,
	Remember = function()
		return { at = ns.db.worldMap.at }
	end,
	Restore = function(before)
		ns.db.worldMap.at = before.at
		if before.at then
			WorldMap.Place()
		else
			WorldMap.GiveBack()
		end
	end,
})
