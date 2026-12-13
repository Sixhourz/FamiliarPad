-- Quest Items ring (Core/RingSources.lua, the author's pick 13 Dec 8:23 PM CT): a ring of FamiliarPad's
-- that holds the items of the tracked quests, in the tracker's order, each the game's own quest item
-- (GetQuestLogSpecialItemInfo), a done quest's only when the game still shows it; it fills and empties
-- itself as quests are tracked and finished, out of a fight; a pick uses the item.

local KODO, ARROWS, DONE, PLAIN = 5561, 4021, 1386, 185
local KOMBOBULATOR, FLARE, OLD = 13892, 15209, 16000

function BeforeLoad()
	MOCK.geometry = true
	MOCK.cvarValues.GamePadStickAxisButtons = "0"
	MOCK.cached[KOMBOBULATOR] = "Kodo Kombobulator"
	MOCK.cached[FLARE] = "Signal Flare"
	MOCK.cached[OLD] = "Spent Totem"
	local L = MOCK.Link
	MOCK.bagLinks[0] = { L(KOMBOBULATOR, "Kodo Kombobulator"), L(FLARE, "Signal Flare"), L(OLD, "Spent Totem") }
	MOCK.watches = { ARROWS, KODO, DONE, PLAIN }
	MOCK.logIndex = { [KODO] = 1, [ARROWS] = 2, [DONE] = 3, [PLAIN] = 4 }
	MOCK.special = { [1] = { L(KOMBOBULATOR, "Kodo Kombobulator"), false }, [2] = { L(FLARE, "Signal Flare"), false },
		[3] = { L(OLD, "Spent Totem"), false } }
	MOCK.questLog[DONE] = true
	function C_QuestLog.GetNumQuestWatches() return #MOCK.watches end
	function C_QuestLog.GetQuestIDForQuestWatchIndex(index) return MOCK.watches[index] end
	function C_QuestLog.GetLogIndexForQuestID(questID) return MOCK.logIndex[questID] end
	function GetQuestLogSpecialItemInfo(index)
		local item = MOCK.special[index]
		if item then return item[1], 134400, 0, item[2] end
	end
end

local function Ids(ring)
	local ids = {}
	for _, slice in ipairs(ring.slices) do table.insert(ids, slice.id) end
	return table.concat(ids, " ")
end

function Run(ns)
	local ring = ns.rings.questitems
	check(ring ~= nil, "the Quest Items ring is made at login")
	equal(ring.name, "Quest Items", "named Quest Items")
	equal(Ids(ring), FLARE .. " " .. KOMBOBULATOR, "the tracked quests' items, in the tracker's order")
	equal(ring.slices[1].kind, "item", "each slice is the item itself")

	-- A done quest's item shows when the game still shows it on the tracker.
	MOCK.special[3][2] = true
	MOCK.Fire("QUEST_LOG_UPDATE")
	MOCK.Advance(1)
	equal(Ids(ring), FLARE .. " " .. KOMBOBULATOR .. " " .. OLD, "a done quest's item, when the game keeps showing it")

	-- Untracked: gone, on its own; in a fight, after the fight.
	MOCK.EnterCombat()
	table.remove(MOCK.watches, 1)
	MOCK.Fire("QUEST_WATCH_LIST_CHANGED", ARROWS, false)
	MOCK.Advance(1)
	equal(Ids(ring), FLARE .. " " .. KOMBOBULATOR .. " " .. OLD, "in a fight the ring stays as it was")
	MOCK.LeaveCombat()
	MOCK.Flush()
	equal(Ids(ring), KOMBOBULATOR .. " " .. OLD, "after the fight the untracked quest's item is gone")

	-- On a button: a pick uses the item.
	ns.SetBind("LT", "top", "combat", { kind = "ring", name = "questitems" })
	MOCK.fired = {}
	MOCK.Stick(0, 0)
	MOCK.Triggers(true, false)
	MOCK.Press("PAD4")
	check(ring.frame:IsShown(), "the ring opens on its button")
	MOCK.Stick(0, 0.9)
	ring.display:GetScript("OnUpdate")(ring.display, 0.02)
	MOCK.Press("PAD4", true)
	contains(MOCK.fired[1] or "", "item:" .. KOMBOBULATOR, "the pick uses the quest's item")

	-- No tracked quest with an item: the ring is empty, and still listed, so it can be bound before.
	MOCK.watches = {}
	MOCK.Fire("QUEST_WATCH_LIST_CHANGED", KODO, false)
	MOCK.Advance(1)
	equal(#ring.slices, 0, "no tracked quest with an item: the ring is empty")
	local listed = false
	for _, group in ipairs(ns.UI.RingCardGroups()) do
		for _, entry in ipairs(group.entries) do
			if entry.id == "questitems" then listed = group.group end
		end
	end
	equal(listed, "game", "an empty Quest Items ring is still listed under From the game")
	equal(ns.UI.ActionIcon({ kind = "ring", name = "questitems" }), "Interface\\Icons\\INV_Misc_Note_01", "with the note's picture while empty")
	equal(#ns.rings.demons.slices, 0, "another ring of the game's with nothing in it")
	local demons = false
	for _, group in ipairs(ns.UI.RingCardGroups()) do
		for _, entry in ipairs(group.entries) do
			if entry.id == "demons" then demons = true end
		end
	end
	check(not demons, "is still left out of the list")

	-- (The game's names this test stood in for, taken away again.)
	GetQuestLogSpecialItemInfo = nil
end
