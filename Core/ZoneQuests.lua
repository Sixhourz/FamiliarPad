-- This zone's quests first in the game's tracker (the author, 12 Dec 6:13 PM CT, plan E1 on board
-- ObjectivesTracker; spec doc, "Objectives: this zone's quests first, in the game's own tracker"), and
-- the tracker's order set as the player likes (the author, 16 Dec, Improved Forever's quest tracker
-- settings: "All look good"; board QuestSort).
--
-- Promises (the spec's 2 and 3, then the sort's):
--  2. The quests of the zone you are in come first under Quests, out of a fight, by the game's own
--     watch list only: quests are untracked and tracked again, each keeping its order and its own
--     watch type. Nothing is added that wasn't tracked, nothing is dropped. In a fight it waits until
--     the fight ends. A list it can't put right is left as it is: it never goes round.
--  3. A quest is in this zone when its quest log heading is the zone's name, or the game says it is
--     on this map (C_QuestLog.IsOnMap).
--  4. Sort Quests: As Tracked (the game's order), Nearest First (looked at again every 5 s), By Zone
--     (the quest log's headings in its order), Lowest or Highest Level First, By Name. Completed
--     Quests: In Place, At Top, At Bottom. Focused Quest First: the quest the player focused, above
--     all. Quests alike keep the order they had. The focus is kept through the reorder.
--  5. Never while the world map is open, a tooltip shows, or a window of the game's has the pad
--     (View Objectives among them): after. A setting changed by the player (Quest Options, the settings
--     page) sorts at once, the world map alone waited for (the author, 16 Dec: "nothing updates realtime").

-- Facts (docs/facts/tracker.md): the Quests part lists the watched quests by their watch index
-- (questobjectivetracker.lua 959085, CompareQuestWatchInfos), so the order of the watch list is the
-- order shown; a quest watched again goes to the top (seen 14 Dec). The game sorts the list itself on a zone change
-- (C_QuestLog.SortQuestWatches, blizzard_objectivetracker.lua 959083 OnEvent): this runs after it.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("ZoneQuests")

-- (sort, completed: ZoneQuests.SORTS / COMPLETED; focusFirst: Focused Quest First; sound: Core/QuestSound.lua.
-- All but This Zone First start as the game has it, the author's pick for the fade too, 13 Dec.)
ns.defaults.tracker = { zoneFirst = true, look = true, sort = "tracked", completed = "inplace", focusFirst = false,
	sound = false }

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

-- What the order needs of each quest in the log: its heading, where that heading is in the log, its
-- level and its name (C_QuestLog.GetInfo).
function ZoneQuests.LogFacts()
	local facts, heading, at = {}, nil, 0
	local log = C_QuestLog
	local count = log and log.GetNumQuestLogEntries and log.GetNumQuestLogEntries() or 0
	for index = 1, count do
		local info = log.GetInfo(index)
		if info then
			if info.isHeader then
				heading, at = info.title, index
			elseif info.questID then
				facts[info.questID] = { heading = heading, headingAt = at, level = info.level or info.difficultyLevel or 0,
					title = type(info.title) == "string" and info.title:lower() or "" }
			end
		end
	end
	return facts
end

-- The ways to sort (the author, 16 Dec: "All look good", Improved Forever's quest tracker's set, MIT, read
-- for facts) and where finished quests go. Each value's words as the rows and the menu show them.
ZoneQuests.SORTS = {
	{ "tracked", "As Tracked" },
	{ "nearest", "Nearest First" },
	{ "zone", "By Zone" },
	{ "level", "Lowest Level First" },
	{ "levelHigh", "Highest Level First" },
	{ "title", "By Name" },
}
ZoneQuests.COMPLETED = {
	{ "inplace", "In Place" },
	{ "first", "At Top" },
	{ "last", "At Bottom" },
}

local function Setting(name)
	return ns.db and ns.db.tracker[name]
end

-- Whether a quest is finished: every objective done, ready to hand in.
local function Done(questID)
	local log = C_QuestLog
	if log.ReadyForTurnIn and log.ReadyForTurnIn(questID) then
		return true
	end
	return log.IsComplete and log.IsComplete(questID) and true or false
end

-- How far the quest's spot on the map is (the game's squared distance); off this continent, or with no
-- spot, last.
local FAR = math.huge
local function Distance(questID)
	local get = C_QuestLog.GetDistanceSqToQuest
	if not get then
		return FAR
	end
	local distance, onContinent = get(questID)
	return distance and onContinent and distance or FAR
end

-- The quest the player focused (the game's super tracking), or nil.
function ZoneQuests.Focused()
	local track = rawget(_G, "C_SuperTrack")
	local id = track and track.GetSuperTrackedQuestID and track.GetSuperTrackedQuestID()
	return id and id ~= 0 and id or nil
end

local BY = {
	nearest = function(a, b) return a.distance < b.distance end,
	zone = function(a, b) return a.headingAt < b.headingAt end,
	level = function(a, b) return a.level < b.level end,
	levelHigh = function(a, b) return a.level > b.level end,
	title = function(a, b) return a.title < b.title end,
}

-- The order the settings ask for, from the watch list as it is: the focused quest first (Focused
-- Quest First), then this zone's (This Zone First), then the finished ones at the top or the bottom
-- of each (Completed Quests), then the sort; quests alike keep the order they had.
function ZoneQuests.Wanted(list)
	list = list or ZoneQuests.Watched()
	local facts = ZoneQuests.LogFacts()
	local focused = Setting("focusFirst") and ZoneQuests.Focused() or nil
	local zoneFirst = Setting("zoneFirst") ~= false
	local completed = Setting("completed") or "inplace"
	local by = BY[Setting("sort") or "tracked"]
	local nearest = Setting("sort") == "nearest"
	local rows = {}
	for index, quest in ipairs(list) do
		local fact = facts[quest.questID] or {}
		table.insert(rows, { quest = quest, at = index, focused = quest.questID == focused, here = quest.here,
			done = completed ~= "inplace" and Done(quest.questID) or false,
			distance = nearest and Distance(quest.questID) or FAR,
			headingAt = fact.headingAt or 0, level = fact.level or 0, title = fact.title or "" })
	end
	table.sort(rows, function(a, b)
		if a.focused ~= b.focused then
			return a.focused
		end
		if zoneFirst and a.here ~= b.here then
			return a.here
		end
		if a.done ~= b.done then
			if completed == "first" then
				return a.done
			end
			return b.done
		end
		if by and by(a, b) ~= by(b, a) then
			return by(a, b)
		end
		return a.at < b.at
	end)
	local wanted = {}
	for _, row in ipairs(rows) do
		table.insert(wanted, row.quest)
	end
	return wanted
end

-- Whether anything is to be ordered at all.
function ZoneQuests.Steering()
	if not (ns.db and part.on) then
		return false
	end
	local tracker = ns.db.tracker
	return tracker.zoneFirst ~= false or (tracker.sort or "tracked") ~= "tracked"
		or (tracker.completed or "inplace") ~= "inplace" or tracker.focusFirst == true
end

local function Signature(list)
	local ids = {}
	for _, quest in ipairs(list) do
		table.insert(ids, quest.questID)
	end
	return table.concat(ids, " ")
end

-- Puts the watch list in the order the settings ask for. Returns how many quests were watched again
-- (0: the order was right, or it can't be put right).
-- Seen in the author's game (13 Dec, Loch Modan): a quest watched again goes to the TOP of the game's
-- list, so moving the other zones' quests turned the list upside down on every pass, twice a second,
-- for good. Now the quests up to the last one out of place are watched again, the last first, and
-- where the first one lands is read: at the top, the rest follow it there; at the bottom (as the
-- retail code reads), every quest from the first out of place is watched again in order instead. A
-- list it couldn't put right is never tried again until it, the zone or a setting changes, so it
-- can't go round.
-- When not to watch quests again (Improved Forever's quest tracker found these, MIT, read for facts):
-- while the world map is open, each change makes it build its quest list and pins again (it froze the
-- game for seconds); while a tooltip shows, the change closes it; and while one of the game's windows
-- has the pad (View Objectives among them), the rows would move under its pointer. Tried again after.
-- But a setting the player just changed is put in at once, the tracker's pad and a tooltip
-- notwithstanding (asked): the game keeps each quest's block through it (module.lua 5828602,
-- usedBlocks by quest id, laid out once after), so the pointer stays on the same quest, moved.
-- And the game lets go of the focused quest when its watch is taken off (Improved Forever's reading of
-- the game's super tracking on QUEST_WATCH_LIST_CHANGED): it is focused again after.
function ZoneQuests.Busy(asked)
	local map = rawget(_G, "WorldMapFrame")
	if map and map.IsShown and map:IsShown() then
		return "the world map is open"
	end
	if asked then
		return nil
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
local function Key(list)
	local tracker = ns.db.tracker
	return ("%s: %s (%s %s %s %s)"):format(tostring(ZoneQuests.ZoneName()), Signature(list), tostring(tracker.zoneFirst),
		tostring(tracker.sort), tostring(tracker.completed), tostring(tracker.focusFirst))
end

ns.SafeSlot("zone quests", { kind = "draw" })
function ZoneQuests.Order(asked)
	if not ZoneQuests.Steering() then
		return 0
	end
	if InCombatLockdown() then
		ns.WhenSafe("zone quests", function() ZoneQuests.Order() end)
		return 0
	end
	if ZoneQuests.Busy(asked) then
		ZoneQuests.Soon() -- (again in a moment, until it's clear)
		return 0
	end
	local log = C_QuestLog
	if not (log and log.RemoveQuestWatch and log.AddQuestWatch and log.GetQuestIDForQuestWatchIndex) then
		return 0
	end
	local list = ZoneQuests.Watched()
	local wanted = ZoneQuests.Wanted(list)
	local key = Key(list)
	local first, last
	for index = 1, #list do
		if list[index].questID ~= wanted[index].questID then
			first = first or index
			last = index
		end
	end
	if not first or key == triedAndFailed then
		return 0
	end
	-- (All in one go, in this frame: the tracker lays itself out once after, and a quest whose block
	-- is still there gets no fanfare, module.lua 5828602.)
	local typeOf = log.GetQuestWatchType
	local focused = ZoneQuests.Focused()
	local function Again(quest)
		local watchType = typeOf and typeOf(quest.questID) or nil
		log.RemoveQuestWatch(quest.questID)
		log.AddQuestWatch(quest.questID, watchType)
	end
	Again(wanted[last])
	local moved, how = 1, nil
	if log.GetQuestIDForQuestWatchIndex(1) == wanted[last].questID then
		how = "to the top"
		for index = last - 1, 1, -1 do
			Again(wanted[index])
			moved = moved + 1
		end
	elseif log.GetQuestIDForQuestWatchIndex(#list) == wanted[last].questID then
		how = "to the bottom"
		for index = first, #wanted do
			Again(wanted[index])
			moved = moved + 1
		end
	else
		how = "somewhere else"
	end
	if focused then
		local track = rawget(_G, "C_SuperTrack")
		local function Refocus()
			if track and track.SetSuperTrackedQuestID and not ZoneQuests.Focused() and log.GetLogIndexForQuestID
				and log.GetLogIndexForQuestID(focused) then
				track.SetSuperTrackedQuestID(focused)
			end
		end
		Refocus()
		part.After(0, Refocus)
	end
	local after = ZoneQuests.Watched()
	if Signature(after) ~= Signature(ZoneQuests.Wanted(after)) then
		triedAndFailed = Key(after)
		ns.Log("ui", "zone quests first (%s): %d quests tracked again (%s), the order still isn't right: left as it is",
			tostring(ZoneQuests.ZoneName()), moved, how)
	else
		triedAndFailed = nil
		ns.Log("ui", "zone quests first (%s): %d quests tracked again (%s); sort %s, completed %s, focused first %s",
			tostring(ZoneQuests.ZoneName()), moved, how, tostring(Setting("sort")), tostring(Setting("completed")),
			tostring(Setting("focusFirst")))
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
	ZoneQuests.Set("zoneFirst", on and true or false)
end

-- A setting of the order (zoneFirst, sort, completed, focusFirst) changed: ordered again, now or as
-- soon as nothing holds it.
function ZoneQuests.Set(name, value)
	ns.db.tracker[name] = value
	ns.Log("ui", "tracker %s = %s", name, tostring(value))
	ZoneQuests.Order(true)
	ns.Send("ZONE_QUESTS_CHANGED")
end

-- Nearest First moves as you do: looked at again every few seconds (only reordered when it changed).
local NEAR_EVERY = 5
part.Ticker(NEAR_EVERY, function()
	if ns.db and ns.db.tracker.sort == "nearest" then
		ZoneQuests.Order()
	end
end)

for _, event in ipairs({ "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "QUEST_ACCEPTED",
	"QUEST_WATCH_LIST_CHANGED", "QUEST_LOG_UPDATE", "PLAYER_ENTERING_WORLD", "SUPER_TRACKING_CHANGED" }) do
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
