-- A dungeon pull (the author's logs, 18 Dec, build 71542): in a dungeon the game keeps what its API
-- documentation marks secret about an enemy, out of a fight too (its GUID, name, class, its tooltip's quest
-- "completed"). The twin's dungeon switch (MOCK.Dungeon) hides the same. With a quest item in the bags,
-- Debug on and a quest mob on a nameplate, every part that reads a unit runs through target, soft enemy,
-- nameplate, a fight and /fpad check, and FamiliarPad errors nowhere.

local KODO = "Creature-0-1-2-3-4700-00001"

function BeforeLoad()
	C_QuestItemUse = { CanUseQuestItemOnObject = function() return true end }
	ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }
	GetQuestLogSpecialItemInfo = function(index)
		if index == 1 then return "|cffffffff|Hitem:13892::::::::60:::::|h[Kodo Kombobulator]|h|r", 132761, 0, false end
	end
	IsQuestLogSpecialItemInRange = function() return 1 end
end

function Run(ns)
	ns.db.debug.on = true
	MOCK.bagLinks[0] = { false, "|cffffffff|Hitem:13892::::::::60:::::|h[Kodo Kombobulator]|h|r" }
	MOCK.questLogList = { { 5561, "Kodo Roundup" } }
	MOCK.questObjectives[5561] = { { text = "Kodo: 1/5", type = "monster", finished = false } }
	local tip = { { type = 2, leftText = "Aged Kodo" }, { type = 17, leftText = "Kodo Roundup", id = 5561 },
		{ type = 8, leftText = " - Kodo: 1/5", completed = false } }
	local plate = CreateFrame("Frame", nil, UIParent)
	plate:SetSize(120, 20)
	plate:SetPoint("CENTER")
	MOCK.Dungeon(true)
	for _, unit in ipairs({ "target", "softenemy", "nameplate1" }) do
		MOCK.units[unit], MOCK.unitNames[unit], MOCK.hostile[unit], MOCK.unitTips[unit] = KODO, "Aged Kodo", true, tip
	end
	MOCK.plates.nameplate1 = plate
	check(issecretvalue(UnitGUID("target")), "(the twin hides the enemy's GUID, as the game does)")

	local function Pull()
		MOCK.Fire("PLAYER_TARGET_CHANGED")
		MOCK.Fire("PLAYER_SOFT_ENEMY_CHANGED")
		MOCK.Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
		MOCK.Fire("QUEST_LOG_UPDATE")
		MOCK.Flush()
	end
	Pull()
	MOCK.combat = true
	MOCK.Fire("PLAYER_REGEN_DISABLED")
	Pull()
	MOCK.combat = false
	MOCK.Fire("PLAYER_REGEN_ENABLED")
	MOCK.Advance(1)
	local report = ns.CheckReport()
	check(type(report) == "string" and report ~= "", "/fpad check runs")
	ns.SelfTestLines()
	equal(ns.Trouble().errors, 0, "a dungeon pull: no FamiliarPad error")
	local holder = ns.QuestMarksHolder(plate)
	check(holder and holder:IsShown(), "the quest mark still shows: its count says 1/5, though done-or-not is secret")

	MOCK.Dungeon(false)
	for _, unit in ipairs({ "target", "softenemy", "nameplate1" }) do
		MOCK.units[unit], MOCK.unitNames[unit], MOCK.hostile[unit], MOCK.unitTips[unit] = nil, nil, nil, nil
	end
	MOCK.Fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
	C_QuestItemUse, ItemLocation, GetQuestLogSpecialItemInfo, IsQuestLogSpecialItemInRange = nil, nil, nil, nil
end
