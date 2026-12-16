-- Sort Quests (Core/ZoneQuests.lua promises 4 and 5, UI/TrackerMenu.lua, Core/QuestSound.lua): the
-- tracker's order as the player likes it, by the game's own watch list; the Sort Quests list on
-- {rstick} while View Objectives has the pad; a sound when an objective is done.

local A, B, C, D = 101, 102, 103, 104 -- (four quests: A and B this zone's, C and D another's)

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	MOCK.zone = "Desolace"
	function GetRealZoneText() return MOCK.zone end
	MOCK.log = {
		{ title = "Desolace", isHeader = true },
		{ questID = A, title = "Kodo Roundup", level = 35 },
		{ questID = B, title = "Centaur Bounty", level = 38 },
		{ title = "Stranglethorn Vale", isHeader = true },
		{ questID = C, title = "Tiger Mastery", level = 37 },
		{ title = "Badlands", isHeader = true },
		{ questID = D, title = "A Dwarf and His Tools", level = 40 },
	}
	MOCK.done, MOCK.distance, MOCK.objectives = {}, {}, {}
	function C_QuestLog.GetNumQuestLogEntries() return #MOCK.log, #MOCK.log end
	function C_QuestLog.GetInfo(index) return MOCK.log[index] end
	function C_QuestLog.GetTitleForQuestID(questID)
		for _, entry in ipairs(MOCK.log) do
			if entry.questID == questID then return entry.title end
		end
	end
	function C_QuestLog.GetLogIndexForQuestID(questID)
		for index, entry in ipairs(MOCK.log) do
			if entry.questID == questID then return index end
		end
	end
	function C_QuestLog.IsOnMap() return false, false end
	function C_QuestLog.IsComplete(questID) return MOCK.done[questID] == true end
	function C_QuestLog.ReadyForTurnIn(questID) return MOCK.done[questID] == true end
	function C_QuestLog.GetDistanceSqToQuest(questID)
		local distance = MOCK.distance[questID]
		return distance, distance ~= nil
	end
	function C_QuestLog.GetQuestObjectives(questID) return MOCK.objectives[questID] end
	-- The focused quest; the game lets go of it when its watch is taken off (its super tracking, on
	-- QUEST_WATCH_LIST_CHANGED: Improved Forever's reading).
	function C_SuperTrack.GetSuperTrackedQuestID() return MOCK.superTrackedQuest or 0 end
	-- The watch list; a quest watched again goes to the top (seen 14 Dec).
	MOCK.watches = { A, B, C, D }
	MOCK.watchTypes = { [A] = 1, [B] = 1, [C] = 1, [D] = 0 }
	MOCK.watchCalls = 0
	function C_QuestLog.GetNumQuestWatches() return #MOCK.watches end
	function C_QuestLog.GetQuestIDForQuestWatchIndex(index) return MOCK.watches[index] end
	function C_QuestLog.GetQuestWatchType(questID) return MOCK.watchTypes[questID] end
	function C_QuestLog.RemoveQuestWatch(questID)
		MOCK.watchCalls = MOCK.watchCalls + 1
		for index, id in ipairs(MOCK.watches) do
			if id == questID then table.remove(MOCK.watches, index) break end
		end
		if MOCK.superTrackedQuest == questID then MOCK.superTrackedQuest = nil end
		MOCK.Fire("QUEST_WATCH_LIST_CHANGED", questID, false)
	end
	function C_QuestLog.AddQuestWatch(questID, watchType)
		table.insert(MOCK.watches, 1, questID)
		MOCK.watchTypes[questID] = watchType
		MOCK.Fire("QUEST_WATCH_LIST_CHANGED", questID, true)
	end
	function C_QuestLog.SortQuestWatches() end

	-- The game's tracker and its Quests part, and the controls stack and manager (the engine's).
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
	module.Header.Text:SetText("Quests")
	module.usedBlocks = {}
	function module:EnumerateActiveBlocks() end
	function module:Update() end
	MOCK.UseKeyStack({ PAD1 = "", PAD2 = "", PADRSTICK = "", PADDUP = "", PADDDOWN = "" })
	MOCK.UseFocusManager()
end

local function Order()
	local names = { [A] = "A", [B] = "B", [C] = "C", [D] = "D" }
	local out = {}
	for _, id in ipairs(MOCK.watches) do table.insert(out, names[id]) end
	return table.concat(out, " ")
end

function Run(ns)
	local UI = ns.UI
	local Z, Menu = ns.ZoneQuests, UI.TrackerMenu
	ns.db.welcomed = true
	equal(ns.db.tracker.sort, "tracked", "Sort Quests starts As Tracked (the game's order)")
	equal(ns.db.tracker.completed, "inplace", "Completed Quests starts In Place")
	equal(ns.db.tracker.focusFirst, false, "Focused Quest First starts Off")
	equal(ns.db.tracker.sound, false, "Objective Done Sound starts Off")
	local function Settle()
		MOCK.Fire("QUEST_LOG_UPDATE")
		MOCK.Advance(1)
	end
	Settle()
	equal(Order(), "A B C D", "As Tracked with this zone's first already: nothing moved")
	equal(MOCK.watchCalls, 0, "and nothing tracked again")

	-- Highest Level First: this zone's first still, each part by level.
	Z.Set("sort", "levelHigh")
	MOCK.Advance(1)
	equal(Order(), "B A D C", "Highest Level First: this zone's by level, then the others by level")
	Z.Set("sort", "level")
	MOCK.Advance(1)
	equal(Order(), "A B C D", "Lowest Level First")
	Z.Set("sort", "title")
	MOCK.Advance(1)
	equal(Order(), "B A D C", "By Name")
	Z.Set("zoneFirst", false)
	MOCK.Advance(1)
	equal(Order(), "D B A C", "This Zone First Off: by name across all zones")
	Z.Set("sort", "zone")
	MOCK.Advance(1)
	equal(Order(), "B A C D", "By Zone: as the quest log's headings, quests alike keeping their order")
	Z.Set("zoneFirst", true)

	-- Nearest First, looked at again as you move.
	MOCK.distance = { [A] = 900, [B] = 100, [C] = 50, [D] = nil }
	Z.Set("sort", "nearest")
	MOCK.Advance(1)
	equal(Order(), "B A C D", "Nearest First: this zone's nearest first, a quest with no spot last")
	MOCK.distance = { [A] = 10, [B] = 100, [C] = 50, [D] = 5 }
	MOCK.Advance(6)
	equal(Order(), "A B D C", "and again a few seconds later, after you moved")
	local calls = MOCK.watchCalls
	MOCK.Advance(20)
	equal(MOCK.watchCalls, calls, "standing still, nothing is tracked again")

	-- Completed Quests At Top / At Bottom, inside this zone's.
	Z.Set("sort", "tracked")
	MOCK.watches = { A, B, C, D }
	MOCK.done[B], MOCK.done[D] = true, true
	Z.Set("completed", "first")
	MOCK.Advance(1)
	equal(Order(), "B A D C", "Completed At Top: the ones ready to hand in first, this zone's first")
	Z.Set("completed", "last")
	MOCK.Advance(1)
	equal(Order(), "A B C D", "Completed At Bottom")
	Z.Set("completed", "inplace")
	MOCK.done = {}

	-- Focused Quest First, and the focus kept through the reorder.
	MOCK.superTrackedQuest = D
	Z.Set("focusFirst", true)
	MOCK.Advance(1)
	equal(Order(), "D A B C", "Focused Quest First: the focused quest above all")
	equal(MOCK.superTrackedQuest, D, "and still focused after it was tracked again")
	Z.Set("focusFirst", false)
	MOCK.Advance(1)
	equal(Order(), "A B D C", "Off: this zone's first, the others keeping the order they had")
	MOCK.superTrackedQuest = nil

	-- Sort Quests on {rstick} while the tracker has the pad.
	local fcm = GamepadMode.FrameControlsManager
	local manager = GamepadSharedUtility.InputBindingManager
	local tracker = ObjectiveTrackerFrame
	local footer = MOCK.KeySet("ObjectiveTrackerFooter", {})
	local OURS = "CLICK FamiliarPadSpellbookKeys:PADRSTICK"
	local before = GetBindingAction("PADRSTICK")
	check(before ~= OURS, "{rstick} isn't the menu's while the tracker hasn't the pad")
	check(not (Menu.HintText() and Menu.HintText():IsShown()), "and no hint on the heading")
	fcm:FrameShown(tracker)
	fcm:FocusFrame(tracker)
	manager:AddBindingSet(footer)
	MOCK.Flush()
	equal(GetBindingAction("PADRSTICK"), OURS, "View Objectives: {rstick} is FamiliarPad's")
	check(Menu.HintText() and Menu.HintText():IsShown(), "and the heading says {rstick} Sort")
	contains(Menu.HintText():GetText(), "Sort", "its words")
	MOCK.Press("PADRSTICK")
	MOCK.Press("PADRSTICK", true)
	MOCK.Flush()
	check(Menu.IsOpen(), "{rstick} opens Sort Quests beside the tracker")
	check(Menu.Frame():GetRight() <= tracker:GetLeft(), "on the tracker's left")
	equal(Menu.State().at, 1, "on its first row")
	-- Down to Focused Quest First, {bottom}: set at once; down past the heading to Nearest First.
	Menu.Pad("down")
	Menu.Pad("bottom")
	equal(ns.db.tracker.focusFirst, true, "a tick box set at once")
	Menu.Pad("down")
	equal(Menu.State().rows[Menu.State().at].text, "As Tracked", "the D-pad steps over the heading")
	Menu.Pad("down")
	Menu.Pad("bottom")
	equal(ns.db.tracker.sort, "nearest", "a choice set at once, the page's own setting")
	MOCK.watches = { A, B, C, D }
	MOCK.distance = { [A] = 900, [B] = 100, [C] = 50, [D] = 5 }
	MOCK.Advance(6)
	equal(Order(), "A B C D", "not reordered while the tracker has the pad (the rows stay under its pointer)")
	Menu.Pad("up")
	Menu.Pad("up")
	equal(Menu.State().rows[Menu.State().at].text, "Focused Quest First", "up, over the heading")
	Menu.Pad("up")
	Menu.Pad("up")
	equal(Menu.State().rows[Menu.State().at].text, "Objective Done Sound", "and past the top it wraps to the last row")
	Menu.Pad("right")
	check(not Menu.IsOpen(), "{right} closes it")
	fcm:FrameHidden(tracker)
	manager:RemoveSet(footer)
	MOCK.Flush()
	equal(GetBindingAction("PADRSTICK"), before, "the tracker let go: {rstick} is as it was")
	MOCK.Advance(6)
	equal(Order(), "B A D C", "and the tracker is sorted once it let go")
	Z.Set("sort", "tracked")
	Z.Set("focusFirst", false)

	-- In a fight it can't open.
	MOCK.EnterCombat()
	check(not Menu.Open(), "not in a fight")
	MOCK.LeaveCombat()
	MOCK.Flush()

	-- Objective Done Sound.
	MOCK.objectives = { [A] = { { finished = false }, { finished = true } }, [B] = { { finished = false } } }
	MOCK.sounds = {}
	Settle()
	equal(#MOCK.sounds, 0, "Off: no sound")
	ns.QuestSound.Set(true)
	MOCK.Flush()
	MOCK.objectives[A][1].finished = true
	Settle()
	equal(MOCK.sounds[#MOCK.sounds], SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01 or 43936, "On: an objective done plays the game's quest sound")
	local count = #MOCK.sounds
	Settle()
	equal(#MOCK.sounds, count, "once, not again on the next update")
	MOCK.objectives[C] = { { finished = true } }
	Settle()
	equal(#MOCK.sounds, count, "a quest seen for the first time, already done: no sound")
	ns.QuestSound.Set(false)
	MOCK.Flush()
	MOCK.objectives[B][1].finished = true
	Settle()
	equal(#MOCK.sounds, count, "Off again: none")

	ObjectiveTrackerFrame, QuestObjectiveTracker, GetRealZoneText = nil, nil, nil
	GamepadSharedUtility = nil
end
