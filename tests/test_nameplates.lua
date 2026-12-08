-- Nameplates: Padline's start values are set once on first load and the game's old values
-- kept; Put Back the Game's Values restores them; the page shows the game's settings with
-- Game beside them and Y gives Padline's start value; quest marks show a skull and 5/12 for a
-- kill, a bag and 2/8 for an item, never a finished objective, never on a friend, two at
-- most, and go when the quest log changes.

function BeforeLoad()
	MOCK.geometry = true
end

local function RowOf(page, text)
	for index, row in ipairs(page.rows) do
		if row.label == text then
			return index, row
		end
	end
end

function Run(ns)
	local UI = ns.UI
	-- Start values, once, on the first load.
	equal(GetCVar("nameplateShowAll"), "1", "Always Show Nameplates starts On")
	equal(GetCVar("nameplateShowFriendlyPlayers"), "0", "Friendly Player Nameplates start Off")
	equal(GetCVar("nameplateSize"), "3", "Size starts one step above the game's own (2)")
	equal(GetCVar("nameplateAuraScale"), "1.2", "Buff/Debuff Scale starts at 1.2")
	check(ns.GetBox("nameplateStackingTypes", 1), "Stack Nameplates: Enemy Units starts On")
	check(ns.GetBox("nameplateThreatDisplay", 3) and ns.GetBox("nameplateThreatDisplay", 2), "Aggro Display: Health Bar Color and Flash")
	check(ns.GetBox("nameplateThreatDisplay", 1), "the game's own Progressive stays on")
	equal(ns.db.nameplates.before.nameplateShowAll, "0", "the game's old value is kept")
	SetCVar("nameplateShowAll", "0")
	MOCK.Fire("PLAYER_LOGIN")
	equal(GetCVar("nameplateShowAll"), "0", "a later login leaves the player's choice alone")
	equal(ns.DefaultBox("nameplateEnemyNpcAuraDisplay", 2), true, "the game's default of a box is read from its text")
	equal(ns.DefaultBox("nameplateEnemyNpcAuraDisplay", 3), false, "and a box that's off")

	-- The page.
	UI.Open("Interface", "Nameplates")
	local page = UI.CurrentPage()
	equal(page.tab, "Nameplates", "Interface › Nameplates opens")
	local index, size = RowOf(page, "Size · Game")
	check(size, "the game's Size, marked Game")
	UI.Select(page, index)
	MOCK.Pad("PADDRIGHT")
	equal(GetCVar("nameplateSize"), "4", "D-pad right makes the game's nameplates bigger")
	MOCK.Pad("PAD4")
	equal(GetCVar("nameplateSize"), "3", "Y puts back Padline's start value")
	local _, style = RowOf(page, "Style · Game")
	equal(style and style.get(), "1", "Style: the game's own, left as it is (Default)")
	local stackIndex = RowOf(page, "Stack Nameplates: Friendly Units · Game")
	check(stackIndex, "a box of a bitfield setting is its own row, with its setting's name")
	UI.Select(page, stackIndex)
	MOCK.Pad("PAD1")
	check(ns.GetBox("nameplateStackingTypes", 2), "A turns the box on")
	check(ns.GetBox("nameplateStackingTypes", 1), "and leaves the other box alone")

	-- Put back.
	local putIndex = RowOf(page, "Put Back the Game's Values")
	UI.Select(page, putIndex)
	MOCK.Pad("PAD1")
	equal(GetCVar("nameplateSize"), "2", "Put Back gives the game's own Size")
	equal(GetCVar("nameplateShowFriendlyPlayers"), "1", "and Friendly Player Nameplates")
	check(not ns.GetBox("nameplateStackingTypes", 1), "and stacking as it was")
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
		check(false, "nameplates: " .. problem.text)
	end
	UI.window:Hide()

	-- Quest marks.
	MOCK.questObjectives[101] = {
		{ text = "Kobold Vermin slain: 5/12", type = "monster", finished = false },
		{ text = "Candle: 2/8", type = "item", finished = false },
		{ text = "Gold Dust: 10/10", type = "item", finished = true },
	}
	local plate = CreateFrame("Frame", nil, UIParent)
	plate:SetSize(120, 20)
	plate:SetPoint("CENTER")
	MOCK.plates.nameplate1 = plate
	MOCK.hostile.nameplate1 = true
	MOCK.unitTips.nameplate1 = {
		{ type = 2, leftText = "Kobold Vermin" },
		{ type = 17, leftText = "Wanted: Kobolds", id = 101 },
		{ type = 8, leftText = " - Gold Dust: 10/10", completed = true },
		{ type = 8, leftText = " - Kobold Vermin slain: 5/12", completed = false },
		{ type = 8, leftText = " - Candle: 2/8", completed = false },
		{ type = 8, leftText = " - Something else: 1/3", completed = false },
	}
	MOCK.Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
	local holder = plate.padlineMarks
	check(holder and holder:IsShown(), "an enemy with quest objectives gets marks")
	equal(holder.marks[1].kind, "kill", "first: a skull for the kill objective")
	equal(holder.marks[1].text:GetText(), "5/12", "with its count")
	equal(holder.marks[2].kind, "item", "second: a bag for the item it drops")
	equal(holder.marks[2].text:GetText(), "2/8", "with its count")
	equal(#holder.marks, 2, "two at most")
	equal(holder.marks[1].icon.texture, ns.QUEST_MARK_ICON.kill, "the skull picture")

	-- Done: the quest log changes and the mark goes.
	MOCK.unitTips.nameplate1[4].completed = true
	MOCK.unitTips.nameplate1[5].completed = true
	MOCK.unitTips.nameplate1[6].completed = true
	MOCK.Fire("QUEST_LOG_UPDATE")
	check(not holder:IsShown(), "all done: no marks")

	-- A friend gets none; the setting turns them off.
	local friend = CreateFrame("Frame", nil, UIParent)
	MOCK.plates.nameplate2 = friend
	MOCK.unitTips.nameplate2 = MOCK.unitTips.nameplate1
	MOCK.unitTips.nameplate1[4].completed = false
	MOCK.Fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
	check(not friend.padlineMarks, "a friendly unit gets no marks")
	MOCK.Fire("QUEST_LOG_UPDATE")
	check(holder:IsShown(), "back when an objective isn't done")
	ns.db.questMarks.show = false
	ns.RedrawQuestMarks()
	check(not holder:IsShown(), "Show Quest Marks off hides them")
	MOCK.Fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
end
