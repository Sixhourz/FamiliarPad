-- This zone's quests first in the game's tracker (the author, 12 Dec 6:13 PM CT, plan E1 on board
-- ObjectivesTracker; spec doc, "Objectives: this zone's quests first, in the game's own tracker").
--
-- Promises (the spec's 2 and 3):
--  2. The quests of the zone you are in come first under Quests, out of a fight, by the game's own
--     watch list only: quests are untracked and tracked again, each keeping its order and its own
--     watch type. Nothing is added that wasn't tracked, nothing is dropped. In a fight it waits until
--     the fight ends. A list it can't put right is left as it is: it never goes round.
--  3. A quest is in this zone when its quest log heading is the zone's name, or the game says it is
--     on this map (C_QuestLog.IsOnMap).
--
-- Facts (docs/facts/tracker.md): the Quests part lists the watched quests by their watch index
-- (questobjectivetracker.lua 959085, CompareQuestWatchInfos), so the order of the watch list is the
-- order shown; a quest watched again goes to the top (seen 14 Dec). The game sorts the list itself on a zone change
-- (C_QuestLog.SortQuestWatches, blizzard_objectivetracker.lua 959083 OnEvent): this runs after it.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("ZoneQuests")

ns.defaults.tracker = { zoneFirst = true, look = true }

local ZoneQuests = {}
ns.ZoneQuests = ZoneQuests

local WAIT = 0.5 -- (after the game's own sort on a zone change, which runs in its handler)

function ZoneQuests.On()
	return ns.db and ns.db.tracker.zoneFirst ~= false and part.on or false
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

-- Whether the list has an other zone's quest before this zone's last one.
local function OutOfPlace(list)
	local last = 0
	for index, quest in ipairs(list) do
		if quest.here then
			last = index
		end
	end
	for index = 1, last - 1 do
		if not list[index].here then
			return true
		end
	end
	return false
end
local function Signature(list)
	local ids = {}
	for _, quest in ipairs(list) do
		table.insert(ids, quest.questID)
	end
	return table.concat(ids, " ")
end

-- Puts this zone's quests first. Returns how many quests were watched again (0: the order was right,
-- or it can't be put right).
-- Seen in the author's game (13 Dec, Loch Modan): a quest watched again goes to the TOP of the game's
-- list, so moving the other zones' quests turned the list upside down on every pass, twice a second,
-- for good. Now this zone's quests are watched again, the last first, and where the first one lands
-- is read: at the top, the rest follow it there; at the bottom (as the retail code reads), the other
-- zones' quests are moved after it instead. A list it couldn't put right is never tried again until it
-- or the zone changes, so it can't go round.
-- When not to watch quests again (Improved Forever's quest tracker found these, MIT, read for facts):
-- while the world map is open, each change makes it build its quest list and pins again (it froze the
-- game for seconds); while a tooltip shows, the change closes it; and while one of the game's windows
-- has the pad (View Objectives among them), the rows would move under its pointer. Tried again after.
function ZoneQuests.Busy()
	local map = rawget(_G, "WorldMapFrame")
	if map and map.IsShown and map:IsShown() then
		return "the world map is open"
	end
	local tip = rawget(_G, "GameTooltip")
	if tip and tip.IsShown and tip:IsShown() then
		return "a tooltip shows"
	end
	if ns.Game.WindowUp and ns.Game.WindowUp() then
		return "a window of the game's has the controller"
	end
	return nil
end

local triedAndFailed -- the watch list as FamiliarPad left it when the order still wasn't right
ns.SafeSlot("zone quests", { kind = "draw" })
function ZoneQuests.Order()
	if not ZoneQuests.On() then
		return 0
	end
	if InCombatLockdown() then
		ns.WhenSafe("zone quests", function() ZoneQuests.Order() end)
		return 0
	end
	if ZoneQuests.Busy() then
		ZoneQuests.Soon() -- (again in a moment, until it's clear)
		return 0
	end
	local log = C_QuestLog
	if not (log and log.RemoveQuestWatch and log.AddQuestWatch and log.GetQuestIDForQuestWatchIndex) then
		return 0
	end
	local list = ZoneQuests.Watched()
	local key = tostring(ZoneQuests.ZoneName()) .. ": " .. Signature(list)
	if not OutOfPlace(list) or key == triedAndFailed then
		return 0
	end
	local here, others = {}, {}
	for _, quest in ipairs(list) do
		table.insert(quest.here and here or others, quest)
	end
	-- (All in one go, in this frame: the tracker lays itself out once after, and a quest whose block
	-- is still there gets no fanfare, module.lua 5828602.)
	local typeOf = log.GetQuestWatchType
	local function Again(quest)
		local watchType = typeOf and typeOf(quest.questID) or nil
		log.RemoveQuestWatch(quest.questID)
		log.AddQuestWatch(quest.questID, watchType)
	end
	local moved = 0
	local last = here[#here]
	Again(last)
	moved = 1
	local how
	if log.GetQuestIDForQuestWatchIndex(1) == last.questID then
		how = "to the top"
		for index = #here - 1, 1, -1 do
			Again(here[index])
			moved = moved + 1
		end
	else
		how = "others to the bottom"
		for _, quest in ipairs(others) do
			Again(quest)
			moved = moved + 1
		end
	end
	local after = ZoneQuests.Watched()
	if OutOfPlace(after) then
		triedAndFailed = tostring(ZoneQuests.ZoneName()) .. ": " .. Signature(after)
		ns.Log("ui", "zone quests first (%s): %d quests tracked again (%s), the order still isn't right: left as it is",
			tostring(ZoneQuests.ZoneName()), moved, how)
	else
		triedAndFailed = nil
		ns.Log("ui", "zone quests first (%s): %d quests tracked again (%s); %d of this zone first",
			tostring(ZoneQuests.ZoneName()), moved, how, #here)
	end
	return moved
end

-- After a change, a moment later (one run for many events).
local asked = 0
function ZoneQuests.Soon()
	-- (The latest ask only: an earlier one waiting is let go.)
	asked = asked + 1
	local mine = asked
	part.After(WAIT, function()
		if mine ~= asked then
			return
		end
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
	part.On(event, function()
		if ns.db then
			ZoneQuests.Soon()
		end
	end)
end
-- (On: the zone's quests first again. Off: the order is left as the game has it now, and the tracker's
-- heading told at once, as a timer would be dropped.)
function part.Enable()
	ZoneQuests.Soon()
end
function part.Disable()
	ns.Send("ZONE_QUESTS_CHANGED")
end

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
