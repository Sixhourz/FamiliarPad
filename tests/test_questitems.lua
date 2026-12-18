-- Quest Item Prompt step 1, the probe (Core/QuestItems.lua): quest items in the bags, and per
-- target / soft target what each of the game's ways answers, in /fpad check and the recorder.
-- Nothing is used and no button changes.

local KODO = "Creature-0-1-2-3-4700-00001"
local asked = {}

function BeforeLoad()
	C_QuestItemUse = { CanUseQuestItemOnObject = function(location, unit, range)
		table.insert(asked, ("%s:%d:%s:%s"):format(tostring(location.bag), location.slot, unit, tostring(range)))
		return unit == "target" and range == true
	end }
	ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }
	GetQuestLogSpecialItemInfo = function(index)
		if index == 1 then return "|cffffffff|Hitem:13892::::::::60:::::|h[Kodo Kombobulator]|h|r", 132761, 0, false end
	end
	IsQuestLogSpecialItemInRange = function(index) return index == 1 and 1 or nil end
end

function Run(ns)
	ns.db.debug.on = true
	MOCK.bagLinks[0] = { false, "|cffffffff|Hitem:13892::::::::60:::::|h[Kodo Kombobulator]|h|r", "|cffffffff|Hitem:2589::::::::60:::::|h[Linen Cloth]|h|r" }
	MOCK.questLogList = { { 5561, "Kodo Roundup" } }
	local items = ns.QuestItemsInBags()
	equal(#items, 1, "one quest item: the Kodo Kombobulator (it is the quest log's item); cloth is not")
	equal(items[1].itemID, 13892, "its id")
	equal(items[1].questID, 5561, "its quest, from the quest log")
	equal(items[1].logIndex, 1, "its quest log line")
	equal(items[1].slot, 2, "where it is")

	-- No target: the check says so.
	local lines = ns.QuestItemCheck()
	check(lines[1]:find("Kodo Kombobulator 13892 (quest 5561", 1, true) ~= nil, "the check lists it: " .. lines[1])
	check(lines[2]:find("no target", 1, true) ~= nil, "and that there is nothing to ask about")

	-- An Aged Kodo targeted, with Kodo Roundup on its tooltip.
	MOCK.units.target, MOCK.unitNames.target = KODO, "Aged Kodo"
	MOCK.unitTips.target = { { type = 17, id = 5561, leftText = "Kodo Roundup" } }
	lines = ns.QuestItemCheck()
	local line = lines[2]
	check(line:find("target (Aged Kodo, Creature 4700; tooltip quests 5561)", 1, true) ~= nil, "the unit, its creature id and quests: " .. line)
	check(line:find("CanUse range true, no range false", 1, true) ~= nil, "both questions to the game, with and without range")
	check(line:find("quest on its tooltip yes", 1, true) ~= nil, "the tooltip's quest matches the item's")
	check(line:find("log item in range 1", 1, true) ~= nil, "the quest log button's range")
	check(line:find("IsItemInRange", 1, true) ~= nil, "and the item's own range")
	equal(table.concat(asked, ","), "0:2:target:true,0:2:target:false", "asked with the item's place in the bags")

	-- In /fpad check's report.
	local report = ns.CheckReport()
	check(report:find("Quest Item on target (Aged Kodo", 1, true) ~= nil, "the report has the line")
	check(report:find("Aged Kodo, stand next to it", 1, true) ~= nil, "and the step to try")

	-- The recorder: one line on a new target out of a fight, none for the same one again, none in a fight.
	local function Count()
		local count = 0
		for _, text in ipairs(ns.db.debug.lines) do
			-- (A repeat of the same words folds into a count on its line, Core/Log.lua: each time counts.)
			if tostring(text):find("quest item on ", 1, true) then count = count + ns.LogCount(text) end
		end
		return count
	end
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	MOCK.Flush()
	equal(Count(), 1, "a new target: one recorder line")
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	MOCK.Flush()
	equal(Count(), 1, "the same target: no second line")
	MOCK.units.target = "Creature-0-1-2-3-4700-00002"
	MOCK.combat = true
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	MOCK.Flush()
	equal(Count(), 1, "in a fight: nothing")
	MOCK.combat = false
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	MOCK.Flush()
	equal(Count(), 2, "out of it, the new kodo gets its line")
	-- (the author's log, 18 Dec: a target's GUID came secret out of a fight, and comparing it with the last
	-- one was an error, "attempt to compare local 'guid' (a secret string value)".)
	MOCK.units.target = MOCK.SECRET
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	MOCK.Flush()
	equal(Count(), 2, "a secret GUID is never compared: no line, as the unit can't be told new")
	MOCK.units.target = "Creature-0-1-2-3-4700-00002"
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	MOCK.Flush()
	equal(Count(), 3, "the next readable unit is new again")
	MOCK.units.target = KODO

	-- Without the game's function, the line still comes, saying so.
	local saved = C_QuestItemUse
	C_QuestItemUse = nil
	line = ns.QuestItemCheck()[2]
	check(line:find("CanUse range none", 1, true) ~= nil, "no CanUseQuestItemOnObject: none")
	C_QuestItemUse = saved

	C_QuestItemUse, ItemLocation, GetQuestLogSpecialItemInfo, IsQuestLogSpecialItemInRange = nil, nil, nil, nil
end
