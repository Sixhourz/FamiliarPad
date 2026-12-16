-- The game's objectives tracker (blizzard_objectivetracker, 1.60.1.71309: the container 959083 /
-- 5828607, the quests' module 959085, the module's base 5828602). FamiliarPad only reads it and
-- draws over it (UI/GameTracker.lua, docs/facts/tracker.md).

local _, ns = ...
local Game = ns.Game

Game.TRACKER_NAME = "ObjectiveTrackerFrame"
Game.QUEST_TRACKER_NAME = "QuestObjectiveTracker"

-- The whole tracker (All Objectives), and the Quests part of it.
function Game.Tracker() return rawget(_G, Game.TRACKER_NAME) end
function Game.QuestTracker() return rawget(_G, Game.QUEST_TRACKER_NAME) end

-- Whether the tracker has the game's pad now (View Objectives: the controls manager's focused window is
-- the tracker, and the pad is on the windows, not the world).
function Game.TrackerHasPad()
	local tracker = Game.Tracker()
	return tracker ~= nil and Game.Focused() == tracker and Game.UIFocused() ~= false
end
