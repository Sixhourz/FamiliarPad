-- Targeting Distance (held list item 13, the author 11 Dec): Targeting › Game's Targeting has the game's
-- own targetNearestDistance in yards, its default the game's; it shows only where the game has it,
-- and /padline check says what the game has.

function BeforeLoad()
	MOCK.geometry = true
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	MOCK.uiParentSize = { 1920, 1080 }
	UI.Open("Targeting", "Game's Targeting")
	local page = UI.CurrentPage()
	local row
	for _, each in ipairs(page.rows) do
		if each.label == "Targeting Distance" then
			row = each
		end
	end
	check(row ~= nil and UI.RowShown(row), "Game's Targeting has Targeting Distance")
	equal(UI.RowValue(row), "41 yards (Game's)", "the game's 41 yards, marked as the game's")
	local said = {}
	for _, choice in ipairs(row.choices) do
		table.insert(said, choice[2])
	end
	equal(table.concat(said, ", "), "20 yards, 30 yards, 41 yards (Game's), 50 yards", "its choices")
	row.set(30)
	equal(GetCVar("targetNearestDistance"), "30", "a choice is the game's own setting")
	equal(row.default, 41, "Undo / Reset go back to the game's")
	row.set(41)
	MOCK.cvarDefaults.targetNearestDistance = nil
	check(not UI.RowShown(row), "a game without the setting: no row")
	MOCK.cvarDefaults.targetNearestDistance = "41"
end
