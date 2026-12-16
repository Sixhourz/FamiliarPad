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

-- The quest the tracker's pointer is on, and its block, while the tracker has the pad: the pointer on a
-- quest's POI or its name (the contexts the game's Options takes, blizzard_objectivetracker.lua 959083
-- SetUpGamepad; the block is the button's parent, as its OpenQuestOptionsFromTracker reads it).
local QUEST_CONTEXTS = { ButtonContext_QuestPOIButton = true, ButtonContext_QuestHeaderButton = true }
function Game.PointedQuest()
	if not Game.TrackerHasPad() then
		return nil
	end
	local button = Game.Pointed()
	if not (button and QUEST_CONTEXTS[button.buttonContext] and button.GetParent) then
		return nil
	end
	local block = button:GetParent()
	local questID = type(block) == "table" and rawget(block, "id")
	if type(questID) ~= "number" then
		return nil
	end
	return questID, block
end

-- Whether the game holds the tracker with the pad on the world: still on the controls manager's list of
-- shown windows, so View Objectives (FrameControlsManager:FrameShown, a no-op for a window already on the
-- list, framecontrolsmanager.lua 7375357) does nothing until the game's View (TOGGLEUIFOCUS) gives the
-- pad back to it. Seen 16 Dec (the author's log: the controller let go of the tracker without it closing,
-- then View Objectives did nothing).
function Game.TrackerHeld()
	local tracker = Game.Tracker()
	local shown = Game.ShownFrames()
	if not (tracker and shown) or Game.UIFocused() ~= false then
		return false
	end
	for _, frame in ipairs(shown) do
		if frame == tracker then
			return true
		end
	end
	return false
end
