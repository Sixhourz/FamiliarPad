-- Objectives (promises at the top of Core/ZoneQuests.lua and UI/GameTracker.lua): the game's own
-- tracker, this zone's quests first and in FamiliarPad's look. Every press stays the game's:
-- FamiliarPad binds nothing, hides nothing and moves nothing; it reorders the watch list with the
-- game's own untrack / track, out of a fight, and draws its own heading words over the game's faded
-- ones, the other zones' quests at half.

local KODO, CENTAUR, TIGER, PALADIN = 5561, 1386, 185, 1661

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	MOCK.zone = "Desolace"
	-- Where the player stands: an inn (a Micro map) inside the zone's map; the game's zone text names
	-- the inn there (the author's game, 13 Dec: "Elk's Horn Inn · 8 Quests").
	function GetRealZoneText() return "Elk's Horn Inn" end
	MOCK.map = 9001
	function C_Map.GetMapInfo(mapID)
		if mapID == 9001 then return { mapID = 9001, name = "Elk's Horn Inn", mapType = 5, parentMapID = 9000 } end
		if mapID == 9000 then return { mapID = 9000, name = MOCK.zone, mapType = 3, parentMapID = 1414 } end
		if mapID == 1414 then return { mapID = 1414, name = "Kalimdor", mapType = 2, parentMapID = 947 } end
	end
	-- The quest log: a heading, then its quests (C_QuestLog.GetInfo).
	MOCK.log = {
		{ title = "Desolace", isHeader = true },
		{ questID = KODO, title = "Kodo Roundup" },
		{ questID = CENTAUR, title = "Raid on the Kolkar" },
		{ title = "Stranglethorn Vale", isHeader = true },
		{ questID = TIGER, title = "Tiger Mastery" },
		{ title = "Paladin", isHeader = true },
		{ questID = PALADIN, title = "The Tome of Valor" },
	}
	MOCK.onMap = {}
	function C_QuestLog.GetNumQuestLogEntries() return #MOCK.log, #MOCK.log end
	function C_QuestLog.GetInfo(index) return MOCK.log[index] end
	function C_QuestLog.GetTitleForQuestID(questID)
		for _, entry in ipairs(MOCK.log) do
			if entry.questID == questID then return entry.title end
		end
	end
	function C_QuestLog.IsOnMap(questID) return MOCK.onMap[questID] == true, false end
	-- The watch list, in its order; a quest watched again goes last (questobjectivetracker.lua 959085).
	MOCK.watches = { TIGER, KODO, PALADIN, CENTAUR }
	MOCK.watchTypes = { [TIGER] = 1, [KODO] = 0, [PALADIN] = 1, [CENTAUR] = 0 }
	MOCK.watchCalls = {}
	function C_QuestLog.GetNumQuestWatches() return #MOCK.watches end
	function C_QuestLog.GetQuestIDForQuestWatchIndex(index) return MOCK.watches[index] end
	function C_QuestLog.GetQuestWatchType(questID) return MOCK.watchTypes[questID] end
	function C_QuestLog.RemoveQuestWatch(questID)
		table.insert(MOCK.watchCalls, "remove " .. questID)
		for index, id in ipairs(MOCK.watches) do
			if id == questID then table.remove(MOCK.watches, index) break end
		end
		MOCK.watchTypes[questID] = nil
		MOCK.Fire("QUEST_WATCH_LIST_CHANGED", questID, false)
	end
	function C_QuestLog.AddQuestWatch(questID, watchType)
		table.insert(MOCK.watchCalls, "add " .. questID .. " " .. tostring(watchType))
		-- (Seen in the author's game, 13 Dec, Loch Modan: a quest watched again goes to the TOP of the list.
		-- MOCK.addAt = "bottom" for the retail reading; "log" keeps the quest log's order, which no reorder
		-- can change.)
		if MOCK.addAt == "bottom" then
			table.insert(MOCK.watches, questID)
		elseif MOCK.addAt == "log" then
			table.insert(MOCK.watches, questID)
			local rank = MOCK.logOrder
			table.sort(MOCK.watches, function(a, b) return (rank[a] or 0) < (rank[b] or 0) end)
		else
			table.insert(MOCK.watches, 1, questID)
		end
		MOCK.watchTypes[questID] = watchType
		MOCK.Fire("QUEST_WATCH_LIST_CHANGED", questID, true)
	end
	function C_QuestLog.SortQuestWatches() end

	-- The game's tracker and its Quests part (container 5828607, module 5828602): a heading with its
	-- words and fold button, blocks by quest ID, Update each layout.
	ObjectiveTrackerFrame = CreateFrame("Frame", nil, UIParent)
	ObjectiveTrackerFrame:SetSize(260, 600)
	ObjectiveTrackerFrame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -40, -260)
	local module = CreateFrame("Frame", nil, ObjectiveTrackerFrame)
	QuestObjectiveTracker = module
	module:SetSize(260, 400)
	module:SetPoint("TOPLEFT", ObjectiveTrackerFrame, "TOPLEFT", 0, -30)
	module.Header = CreateFrame("Frame", nil, module)
	module.Header:SetSize(260, 26)
	module.Header:SetPoint("TOPLEFT", module, "TOPLEFT", 0, 0)
	module.Header.Text = module.Header:CreateFontString(nil, "ARTWORK", "GameFontNormalMed2")
	module.Header.Text:SetPoint("LEFT", module.Header, "LEFT", 10, 0)
	module.Header.Text:SetTextColor(1, 0.82, 0)
	module.Header.Text:SetText("Quests")
	module.usedBlocks = { QuestObjectiveBlockTemplate = {} }
	function module:EnumerateActiveBlocks(callback)
		for _, blocks in pairs(self.usedBlocks) do
			for _, block in pairs(blocks) do callback(block) end
		end
	end
	function module:Update()
		local blocks = self.usedBlocks.QuestObjectiveBlockTemplate
		local shown = {}
		for index, questID in ipairs(MOCK.watches) do
			local block = blocks[questID] or CreateFrame("Frame", nil, self)
			block.id = questID
			block:SetSize(240, 40)
			block:SetPoint("TOPLEFT", self, "TOPLEFT", 10, -30 - 44 * (index - 1))
			block:Show()
			shown[questID] = block
		end
		for questID, block in pairs(blocks) do
			if not shown[questID] then block:Hide() end
		end
		self.usedBlocks.QuestObjectiveBlockTemplate = shown
		MOCK.layouts = (MOCK.layouts or 0) + 1
	end
	module:Update()
end

local function Order()
	return table.concat(MOCK.watches, " ")
end

function Run(ns)
	local UI = ns.UI
	local Z, T = ns.ZoneQuests, UI.GameTracker
	local module = QuestObjectiveTracker
	equal(ns.Game.QuestTracker(), module, "FamiliarPad dresses the game's own Quests tracker")
	equal(ns.db.tracker.zoneFirst, true, "This Zone First is On to start")
	equal(ns.db.tracker.look, true, "FamiliarPad's Look is On to start")
	check(T.Words() ~= nil and T.Words():GetParent() == module.Header, "its heading words are made at login, on the game's heading")
	check(T.Words().GetObjectType and T.Words():GetObjectType() == "FontString", "a font string, never a frame the pointer could land on")

	-- In a zone, a moment after the game's own sort: this zone's quests first, by untrack and track.
	MOCK.Fire("ZONE_CHANGED_NEW_AREA")
	MOCK.Advance(1)
	equal(Order(), KODO .. " " .. CENTAUR .. " " .. TIGER .. " " .. PALADIN, "this zone's quests first, the other zones' after them in the order they had")
	equal(MOCK.watchTypes[TIGER], 1, "each tracked again with its own watch type (manual)")
	equal(MOCK.watchTypes[CENTAUR], 0, "and a quest the game watched by itself stays automatic")
	equal(#MOCK.watches, 4, "nothing tracked that wasn't, nothing dropped")
	local calls = #MOCK.watchCalls
	MOCK.Fire("QUEST_WATCH_LIST_CHANGED", KODO, true)
	MOCK.Advance(1)
	equal(#MOCK.watchCalls, calls, "an order already right is left alone (its own changes don't start it again)")

	-- Not while a tooltip shows (the change would close it) or the world map is open: once they go.
	MOCK.watches = { TIGER, KODO }
	MOCK.watchTypes = { [TIGER] = 1, [KODO] = 0 }
	GameTooltip:Show()
	MOCK.Fire("ZONE_CHANGED_NEW_AREA")
	MOCK.Advance(2)
	equal(Order(), TIGER .. " " .. KODO, "not while a tooltip shows")
	GameTooltip:Hide()
	MOCK.Advance(1)
	equal(Order(), KODO .. " " .. TIGER, "and put right once it is gone")

	-- The author's Loch Modan list (13 Dec): one quest of this zone, last, under many of other zones.
	-- Watched again it goes to the top; the others keep their order, and it is done in one pass.
	MOCK.watches = { PALADIN, TIGER, CENTAUR, KODO }
	MOCK.watchTypes = { [PALADIN] = 1, [TIGER] = 1, [CENTAUR] = 0, [KODO] = 1 }
	MOCK.Fire("ZONE_CHANGED_NEW_AREA")
	MOCK.Advance(1)
	equal(Order(), CENTAUR .. " " .. KODO .. " " .. PALADIN .. " " .. TIGER, "a quest watched again goes to the top: this zone's are moved, last first, all keep their order")
	MOCK.Advance(5)
	equal(Order(), CENTAUR .. " " .. KODO .. " " .. PALADIN .. " " .. TIGER, "and it stays so: the list never flips back and forth")

	-- Where a quest watched again goes to the bottom, the other zones' are moved after this zone's.
	MOCK.addAt = "bottom"
	MOCK.watches = { TIGER, KODO, PALADIN, CENTAUR }
	MOCK.watchTypes = { [TIGER] = 1, [KODO] = 0, [PALADIN] = 1, [CENTAUR] = 0 }
	MOCK.Fire("ZONE_CHANGED_NEW_AREA")
	MOCK.Advance(1)
	equal(Order(), KODO .. " " .. CENTAUR .. " " .. TIGER .. " " .. PALADIN, "at the bottom: this zone's first too")
	MOCK.addAt = "log"

	-- A list no reorder can change (kept in the quest log's order): tried once, then left alone.
	MOCK.watches = { TIGER, CENTAUR }
	MOCK.logOrder = { [TIGER] = 1, [CENTAUR] = 2 }
	calls = #MOCK.watchCalls
	MOCK.Fire("ZONE_CHANGED_NEW_AREA")
	MOCK.Advance(1)
	local once = #MOCK.watchCalls - calls
	check(once > 0, "a list it can't put right is tried once")
	MOCK.Advance(10)
	MOCK.Fire("QUEST_LOG_UPDATE")
	MOCK.Advance(10)
	equal(#MOCK.watchCalls - calls, once, "and never again while it stays the same: no quest is untracked and tracked twice a second")
	MOCK.addAt = nil
	MOCK.watches = { KODO, CENTAUR, TIGER, PALADIN }
	MOCK.watchTypes = { [TIGER] = 1, [KODO] = 0, [PALADIN] = 1, [CENTAUR] = 0 }
	module:Update()

	-- The heading and the fade.
	module:Update()
	equal(T.Words():GetText(), "Desolace · 2 Quests", "the heading names the zone and how many of its quests are tracked")
	equal(Z.ZoneName(), "Desolace", "standing in an inn, the zone is the zone's map, not the inn")
	check(T.Words():IsShown(), "FamiliarPad's words show")
	equal(module.Header.Text:GetAlpha(), 0, "over the game's own, faded")
	check(module.Header.Text:IsShown(), "faded, never hidden")
	local blocks = module.usedBlocks.QuestObjectiveBlockTemplate
	equal(blocks[KODO]:GetAlpha(), 1, "this zone's quest as the game draws it")
	equal(blocks[TIGER]:GetAlpha(), 0.5, "another zone's faded to half")
	equal(blocks[PALADIN]:GetAlpha(), 0.5, "a class quest is another zone's")
	check(blocks[TIGER]:IsShown(), "faded, still there for the D-pad")

	-- A quest the game says is on this map counts too.
	MOCK.onMap[TIGER] = true
	module:Update()
	equal(T.Words():GetText(), "Desolace · 3 Quests", "a quest on this map (IsOnMap) is this zone's")
	equal(blocks[TIGER]:GetAlpha(), 1, "and is drawn whole")
	MOCK.onMap[TIGER] = nil

	-- One quest: singular; a long name drops Quests, then is cut.
	MOCK.watches = { KODO, TIGER }
	module:Update()
	equal(T.Words():GetText(), "Desolace · 1 Quest", "one quest: Quest")
	MOCK.zone = "The Very Long Zone Name Of Eastern Plaguelands"
	MOCK.log[1].title = MOCK.zone
	module:Update()
	equal(T.Words():GetText(), MOCK.zone .. " · 1", "a long name drops the word Quests first")
	MOCK.zone = "Desolace"
	MOCK.log[1].title = MOCK.zone

	-- None of this zone's tracked: the game's own heading, nothing faded.
	MOCK.zone = "Tanaris"
	module:Update()
	check(not T.Words():IsShown(), "no quest of this zone: FamiliarPad's words gone")
	equal(module.Header.Text:GetAlpha(), 1, "the game's own Quests again")
	equal(module.usedBlocks.QuestObjectiveBlockTemplate[TIGER]:GetAlpha(), 1, "and nothing faded")
	MOCK.zone = "Desolace"

	-- In a fight it waits; the fight's end orders it.
	MOCK.watches = { TIGER, KODO }
	MOCK.watchTypes = { [TIGER] = 1, [KODO] = 0 }
	MOCK.EnterCombat()
	MOCK.Fire("ZONE_CHANGED")
	MOCK.Advance(1)
	equal(Order(), TIGER .. " " .. KODO, "in a fight the order waits")
	MOCK.LeaveCombat()
	MOCK.Flush()
	equal(Order(), KODO .. " " .. TIGER, "and is put right when the fight ends")

	-- Off: the order the game gives, the game's tracker as the game draws it.
	MOCK.watches = { TIGER, KODO }
	Z.SetOn(false)
	MOCK.Fire("ZONE_CHANGED_NEW_AREA")
	MOCK.Advance(1)
	equal(Order(), TIGER .. " " .. KODO, "This Zone First Off: the game's order")
	module:Update()
	T.SetLook(false)
	check(not T.Words():IsShown(), "Look Off: no words of FamiliarPad's")
	equal(module.Header.Text:GetAlpha(), 1, "the game's heading at full")
	for _, block in pairs(module.usedBlocks.QuestObjectiveBlockTemplate) do
		equal(block:GetAlpha(), 1, "every quest at full: the game's tracker exactly as the game draws it")
	end
	T.SetLook(true)
	Z.SetOn(true)
	MOCK.Advance(1)
	equal(Order(), KODO .. " " .. TIGER, "On again: this zone first")

	-- /fpad check says what it found.
	local lines = Z.CheckLines()
	contains(lines[1], "Objectives: zone Desolace; This Zone First On; 2 quests tracked; IsOnMap there", "the check names the zone and the game's calls")
	contains(lines[2], "Kodo Roundup, heading Desolace", "each quest with its heading")
	contains(lines[2], "this zone (heading)", "and why it counts")
	contains(lines[3], "another zone", "and the others")
	contains(T.CheckLines()[1], "Objectives' look On: the game's heading \"Quests\" at alpha 0.0", "and what FamiliarPad draws on the tracker")
	-- (The game's names this test stood in for, taken away again: they are the game's, not FamiliarPad's.)
	ObjectiveTrackerFrame, QuestObjectiveTracker, GetRealZoneText = nil, nil, nil
end
