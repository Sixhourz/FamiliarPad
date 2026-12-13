-- This zone's quests first in the game's tracker (the author, 12 Dec 6:13 PM CT, plan E1 on board
-- ObjectivesTracker; spec doc, "Objectives: this zone's quests first, in the game's own tracker").
--
-- Promises (the spec's 2 and 3):
--  2. The quests of the zone you are in come first under Quests, out of a fight, by the game's own
--     watch list only: the other zones' quests are untracked and tracked again, in the order they
--     had, each with its own watch type. Nothing is added that wasn't tracked, nothing is dropped.
--     In a fight it waits until the fight ends.
--  3. A quest is in this zone when its quest log heading is the zone's name, or the game says it is
--     on this map (C_QuestLog.IsOnMap).
--
-- Facts (docs/facts/tracker.md): the Quests part lists the watched quests by their watch index
-- (questobjectivetracker.lua 959085, CompareQuestWatchInfos), so the order of the watch list is the
-- order shown; a quest watched again goes last. The game sorts the list itself on a zone change
-- (C_QuestLog.SortQuestWatches, blizzard_objectivetracker.lua 959083 OnEvent): this runs after it.

local _, ns = ...

ns.defaults.tracker = { zoneFirst = true, look = true }

local ZoneQuests = {}
ns.ZoneQuests = ZoneQuests

local WAIT = 0.5 -- (after the game's own sort on a zone change, which runs in its handler)

function ZoneQuests.On()
	return ns.db and ns.db.tracker.zoneFirst ~= false and ns.Active() or false
end

-- The zone's name, never a place inside it (the author, 13 Dec 7:49 PM CT: the heading said "Elk's Horn
-- Inn", not the zone): the player's map, walked up to its Zone-type map (Enum.UIMapType.Zone, 3; an
-- inn or a cave is a Micro or Dungeon map inside it). Without a map (in an instance), the game's zone text.
local ZONE_TYPE = 3
function ZoneQuests.ZoneName()
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or ZONE_TYPE
	for _ = 1, 8 do
		local info = map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
		if not info then
			break
		end
		if info.mapType == zoneType and type(info.name) == "string" and info.name ~= "" then
			return info.name
		end
		if (info.mapType or 0) < zoneType then
			break -- (a continent or above: the player isn't in a zone's map)
		end
		map = info.parentMapID
	end
	local get = rawget(_G, "GetRealZoneText") or rawget(_G, "GetZoneText")
	local name = get and get()
	return type(name) == "string" and name ~= "" and name or nil
end

-- Each quest in the log -> the heading it sits under (the log lists a heading, then its quests).
function ZoneQuests.Headings()
	local headings, heading = {}, nil
	local log = C_QuestLog
	local count = log and log.GetNumQuestLogEntries and log.GetNumQuestLogEntries() or 0
	for index = 1, count do
		local info = log.GetInfo(index)
		if info then
			if info.isHeader then
				heading = info.title
			elseif info.questID then
				headings[info.questID] = heading
			end
		end
	end
	return headings
end

-- Whether a quest is this zone's, and why ("heading", "map" or nil).
function ZoneQuests.Here(questID, headings, zone)
	zone = zone or ZoneQuests.ZoneName()
	headings = headings or ZoneQuests.Headings()
	if zone and headings[questID] == zone then
		return true, "heading"
	end
	local onMap = C_QuestLog and C_QuestLog.IsOnMap
	if onMap and onMap(questID) then
		return true, "map"
	end
	return false
end

-- The watch list, in its order: { { questID, here, why }, ... }.
function ZoneQuests.Watched()
	local list = {}
	local log = C_QuestLog
	if not (log and log.GetNumQuestWatches and log.GetQuestIDForQuestWatchIndex) then
		return list
	end
	local headings, zone = ZoneQuests.Headings(), ZoneQuests.ZoneName()
	for index = 1, log.GetNumQuestWatches() or 0 do
		local questID = log.GetQuestIDForQuestWatchIndex(index)
		if questID then
			local here, why = ZoneQuests.Here(questID, headings, zone)
			table.insert(list, { questID = questID, here = here, why = why })
		end
	end
	return list
end

-- How many of the watched quests are this zone's.
function ZoneQuests.Count()
	local count = 0
	for _, quest in ipairs(ZoneQuests.Watched()) do
		if quest.here then
			count = count + 1
		end
	end
	return count
end

-- Puts this zone's quests first. Returns how many quests were watched again (0: the order was right).
ns.SafeSlot("zone quests", { kind = "draw" })
function ZoneQuests.Order()
	if not ZoneQuests.On() then
		return 0
	end
	if InCombatLockdown() then
		ns.WhenSafe("zone quests", function() ZoneQuests.Order() end)
		return 0
	end
	local log = C_QuestLog
	if not (log and log.RemoveQuestWatch and log.AddQuestWatch) then
		return 0
	end
	local list = ZoneQuests.Watched()
	-- (Only the other zones' quests before this zone's last one are out of place; if none is, nothing to do.)
	local last = 0
	for index, quest in ipairs(list) do
		if quest.here then
			last = index
		end
	end
	local moving = {}
	local outOfPlace = false
	for index, quest in ipairs(list) do
		if not quest.here then
			table.insert(moving, quest)
			if index < last then
				outOfPlace = true
			end
		end
	end
	if not outOfPlace then
		return 0
	end
	-- (All in one go, in this frame: the tracker lays itself out once after, and a quest whose block
	-- is still there gets no fanfare, module.lua 5828602.)
	local typeOf = log.GetQuestWatchType
	for _, quest in ipairs(moving) do
		quest.watchType = typeOf and typeOf(quest.questID) or nil
		log.RemoveQuestWatch(quest.questID)
	end
	for _, quest in ipairs(moving) do
		log.AddQuestWatch(quest.questID, quest.watchType)
	end
	ns.Log("ui", "zone quests first (%s): %d other quests tracked again after %d of this zone",
		tostring(ZoneQuests.ZoneName()), #moving, #list - #moving)
	return #moving
end

-- After a change, a moment later (one run for many events).
local timer
function ZoneQuests.Soon()
	if timer then
		timer:Cancel()
	end
	timer = C_Timer.NewTimer(WAIT, function()
		timer = nil
		ZoneQuests.Order()
		ns.Send("ZONE_QUESTS_CHANGED")
	end)
end

function ZoneQuests.SetOn(on)
	ns.db.tracker.zoneFirst = on and true or false
	ns.Log("ui", "tracker zoneFirst = %s", tostring(ns.db.tracker.zoneFirst))
	ZoneQuests.Order()
	ns.Send("ZONE_QUESTS_CHANGED")
end

for _, event in ipairs({ "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "QUEST_ACCEPTED",
	"QUEST_WATCH_LIST_CHANGED", "QUEST_LOG_UPDATE", "PLAYER_ENTERING_WORLD" }) do
	ns.On(event, function()
		if ns.db then
			ZoneQuests.Soon()
		end
	end)
end
ns.Listen("ACTIVE_CHANGED", function() ZoneQuests.Soon() end)

-- /fpad check: the zone, each watched quest, and why it counts as this zone's or not.
function ZoneQuests.CheckLines()
	local lines = {}
	local zone = ZoneQuests.ZoneName()
	local headings = ZoneQuests.Headings()
	local watched = ZoneQuests.Watched()
	local log = C_QuestLog
	table.insert(lines, ("Objectives: zone %s; This Zone First %s; %d quests tracked; IsOnMap %s; SortQuestWatches %s"):format(
		tostring(zone), ns.db.tracker.zoneFirst ~= false and "On" or "Off", #watched,
		log and log.IsOnMap and "there" or "missing", log and log.SortQuestWatches and "there" or "missing"))
	for index, quest in ipairs(watched) do
		local title = log.GetTitleForQuestID and log.GetTitleForQuestID(quest.questID) or tostring(quest.questID)
		local onMap = log.IsOnMap and log.IsOnMap(quest.questID)
		table.insert(lines, ("Objectives %d: %s, heading %s, on map %s, watch type %s: %s"):format(index, tostring(title),
			tostring(headings[quest.questID]), tostring(onMap), tostring(log.GetQuestWatchType and log.GetQuestWatchType(quest.questID)),
			quest.here and ("this zone (" .. quest.why .. ")") or "another zone"))
	end
	return lines
end
