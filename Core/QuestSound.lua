-- Objective Done Sound (the author, 16 Dec: "All look good", the fifth of Improved Forever's quest
-- tracker ideas; its ObjectiveSound.lua, MIT, read for facts): a sound each time an objective of a
-- tracked quest is done.
--
-- Promises:
--  1. With the setting On (Off to start), each quest log update that turns an objective of a tracked
--     quest from not done to done plays the game's own sound for an objective coming in
--     (SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01, which the game's tracker plays for a quest's next step,
--     questobjectivetracker.lua 959085), once for the update, however many were done.
--  2. A quest seen for the first time (the login, a quest just tracked) is only remembered: no sound.
--  3. Nothing of the game's is touched; the game's own quest sounds play as they do.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("QuestSound", { on = function() return ns.db and ns.db.tracker.sound == true end })

local QuestSound = {}
ns.QuestSound = QuestSound

local FALLBACK = 43936 -- (SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01 in the game's sound kit table)

local seen = {} -- questID -> { [objective] = done }

-- Each tracked quest's objectives, done or not.
local function Tracked()
	local now = {}
	local log = C_QuestLog
	if not (log and log.GetNumQuestWatches and log.GetQuestObjectives) then
		return now
	end
	for index = 1, log.GetNumQuestWatches() or 0 do
		local questID = log.GetQuestIDForQuestWatchIndex(index)
		local objectives = questID and log.GetQuestObjectives(questID)
		if type(objectives) == "table" then
			local states = {}
			for at, objective in ipairs(objectives) do
				states[at] = objective.finished and true or false
			end
			now[questID] = states
		end
	end
	return now
end

-- Looks again; true when an objective was done since the last look.
function QuestSound.Scan()
	local now, done = Tracked(), false
	for questID, states in pairs(now) do
		local before = seen[questID]
		for at, finished in ipairs(states) do
			if finished and before and before[at] == false then
				done = true
			end
		end
	end
	seen = now
	if done then
		local kit = rawget(_G, "SOUNDKIT")
		PlaySound(kit and kit.UI_QUEST_ROLLING_FORWARD_01 or FALLBACK)
		ns.Log("ui", "objective done: sound")
	end
	return done
end

function QuestSound.Set(on)
	ns.db.tracker.sound = on and true or false
	ns.Log("ui", "tracker sound = %s", tostring(ns.db.tracker.sound))
	part.Look()
end

part.On("QUEST_LOG_UPDATE", QuestSound.Scan)
-- (On: what is done now is only remembered. Updates missed while off are not played.)
function part.Enable()
	seen = {}
	QuestSound.Scan()
end
function part.Disable()
	seen = {}
end
