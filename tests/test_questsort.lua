-- Sort Quests (Core/ZoneQuests.lua promises 4 and 5, UI/TrackerMenu.lua, Core/QuestSound.lua): the
-- tracker's order as the player likes it, by the game's own watch list; Quest Options on {top} on a
-- quest while View Objectives has the pad, {top} again the game's Options; a sound when an objective
-- is done; View Objectives greyed while the game holds the tracker.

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
	-- Quest D's block: its POI button and its name, as the game's pointer sees them (959083 SetUpGamepad).
	local block = CreateFrame("Frame", nil, module)
	block:SetSize(240, 60)
	block:SetPoint("TOPLEFT", module, "TOPLEFT", 20, -120)
	block.id = D
	block.poiButton = CreateFrame("Button", nil, block)
	block.poiButton.buttonContext = "ButtonContext_QuestPOIButton"
	block.HeaderButton = CreateFrame("Button", nil, block)
	block.HeaderButton.buttonContext = "ButtonContext_QuestHeaderButton"
	MOCK.questBlock = block
	SmartNavigation = { GetCurrentButton = function() return MOCK.navButton end }
	function GetQuestLink(questID) return "|Hquest:" .. questID .. "|h[quest]|h" end
	function module:EnumerateActiveBlocks() end
	function module:Update() end
	MOCK.UseKeyStack({ PAD1 = "", PAD2 = "", PAD4 = "", PADRSTICK = "", PADDUP = "", PADDDOWN = "" })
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

	-- Quest Options on {top} on a quest while the tracker has the pad.
	local fcm = GamepadMode.FrameControlsManager
	local manager = GamepadSharedUtility.InputBindingManager
	local tracker = ObjectiveTrackerFrame
	local footer = MOCK.KeySet("ObjectiveTrackerFooter", {})
	local OURS = "CLICK FamiliarPadSpellbookKeys:PAD4"
	local before = GetBindingAction("PAD4")
	check(before ~= OURS, "{top} isn't Quest Options' while the tracker hasn't the pad")
	fcm:FrameShown(tracker)
	fcm:FocusFrame(tracker)
	manager:AddBindingSet(footer)
	MOCK.Flush()
	check(GetBindingAction("PAD4") ~= OURS, "View Objectives, the pointer on no quest: {top} is the game's")
	MOCK.navButton = MOCK.questBlock.poiButton
	manager:RemoveSet(footer)
	manager:AddBindingSet(footer)
	MOCK.Flush()
	equal(GetBindingAction("PAD4"), OURS, "the pointer on a quest: {top} is FamiliarPad's")
	MOCK.Press("PAD4")
	MOCK.Press("PAD4", true)
	MOCK.Flush()
	check(Menu.IsOpen(), "{top} opens Quest Options")
	equal(Menu.State().questID, D, "on the quest the pointer is on")
	equal(Menu.Frame().title:GetText(), "A Dwarf and His Tools", "titled with the quest")
	check(Menu.Frame():GetRight() <= tracker:GetLeft(), "on the tracker's left")
	check(math.abs(Menu.Frame():GetTop() - MOCK.questBlock:GetTop()) < 1, "at the quest's top")
	equal(Menu.State().rows[1].text, "Focus", "first row: Focus")
	equal(Menu.State().rows[2].text, "Share in Chat", "then Share in Chat")
	check(GetBindingAction("PAD4") ~= OURS, "while it shows {top} is the game's again (its own Options)")
	-- Down past the heading to This Zone First, Focused Quest First: set at once.
	Menu.Pad("down")
	Menu.Pad("down")
	equal(Menu.State().rows[Menu.State().at].text, "This Zone First", "the D-pad steps over the heading")
	Menu.Pad("down")
	Menu.Pad("bottom")
	equal(ns.db.tracker.focusFirst, true, "a tick box set at once")
	Menu.Pad("down")
	equal(Menu.State().rows[Menu.State().at].text, "As Tracked", "over the next heading")
	Menu.Pad("down")
	MOCK.watches = { A, B, C, D }
	MOCK.distance = { [A] = 900, [B] = 100, [C] = 50, [D] = 5 }
	Menu.Pad("bottom")
	equal(ns.db.tracker.sort, "nearest", "a choice set at once, the page's own setting")
	equal(Order(), "B A D C", "and the tracker sorted at once, though it has the pad (picked by the player)")
	MOCK.distance = { [A] = 900, [B] = 100, [C] = 5, [D] = 50 }
	MOCK.Advance(6)
	equal(Order(), "B A D C", "Nearest First's own re-check waits while the tracker has the pad")
	Menu.Pad("up")
	Menu.Pad("up")
	Menu.Pad("up")
	equal(Menu.State().rows[Menu.State().at].text, "This Zone First", "up, over the heading")
	Menu.Pad("up")
	Menu.Pad("up")
	Menu.Pad("up")
	equal(Menu.State().rows[Menu.State().at].text, "Objective Done Sound", "and past the top it wraps to the last row")
	-- Focus: the quest focused, and the list closes.
	Menu.State().at = 1
	MOCK.superTrackedQuest = nil
	Menu.Pad("bottom")
	equal(MOCK.superTrackedQuest, D, "Focus: the quest focused, as the game's Focus")
	check(Menu.IsOpen(), "and the list stays open (closed, the next press turned the focus off again)")
	equal(Menu.State().rows[1].text, "Stop Focus", "its row now Stop Focus")
	Menu.Pad("bottom")
	equal(MOCK.superTrackedQuest, 0, "Stop Focus: the focus off")
	equal(Menu.State().rows[1].text, "Focus", "and the row Focus again")
	Menu.Pad("bottom")
	Menu.Pad("right")
	equal(GetBindingAction("PAD4"), OURS, "{top} is Quest Options' again")
	MOCK.Press("PAD4")
	MOCK.Press("PAD4", true)
	MOCK.Flush()
	equal(Menu.State().rows[1].text, "Stop Focus", "opened on the focused quest: Stop Focus")
	-- {top} again: the game's Options opens (a pop-up takes the pad) and the list goes.
	local popup = CreateFrame("Frame", nil, UIParent)
	popup:Show()
	fcm:FrameShown(popup, true)
	manager:AddBindingSet(MOCK.KeySet("Menu", {}))
	MOCK.Flush()
	check(not Menu.IsOpen(), "the game's Options came up: the list closed")
	fcm:FrameHidden(popup)
	fcm:FrameHidden(tracker)
	manager:RemoveSet(footer)
	MOCK.Flush()
	equal(GetBindingAction("PAD4"), before, "the tracker let go: {top} is as it was")
	MOCK.navButton = nil
	MOCK.superTrackedQuest = nil
	MOCK.Advance(6)
	equal(Order(), "B A C D", "and Nearest First looked at again once it let go")
	Z.Set("sort", "tracked")
	Z.Set("focusFirst", false)
	MOCK.superTrackedQuest = nil

	-- View Objectives (Main Menu) while the game holds the tracker with the pad on the world: greyed, and
	-- it says {view} gives the pad back.
	tracker:Show()
	fcm:FrameShown(tracker)
	fcm.isUIFocused = false
	check(ns.Game.TrackerHeld(), "the tracker on the game's list, the pad on the world: held")
	local objectives
	for page in pairs(ns.MainMenu.PAGE_KEYS) do
		for _, slice in ipairs(ns.MainMenu.PageSlices(page)) do
			if slice.name == "objectives" then objectives = slice end
		end
	end
	check(objectives and not objectives.usable(), "View Objectives greyed then (the game's FrameShown would do nothing)")
	contains(UI.GameRingWhy(objectives) or "", "{view}", "and it says to press View")
	fcm.isUIFocused = true
	check(not ns.Game.TrackerHeld(), "the tracker with the pad: not held")
	fcm:FrameHidden(tracker)
	check(objectives and objectives.usable(), "closed: View Objectives can be used")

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

	ObjectiveTrackerFrame, QuestObjectiveTracker, GetRealZoneText, SmartNavigation, GetQuestLink = nil, nil, nil, nil, nil
	GamepadSharedUtility = nil
end
