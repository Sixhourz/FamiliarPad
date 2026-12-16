-- Bar layouts, carried over once (Core/Upgrade.lua step 6, the Bar Builder doc's "Today's settings"): a saved
-- file with Row and Show All Bars Off becomes a bar layout of the player's own, Row (Custom), that draws the
-- same (each group only while its set is held), picked; Show All Bars goes back to its default.

function BeforeLoad()
	MOCK.geometry = true
	FamiliarPadDB = { welcomed = true, bar = { layout = "row", all = false } }
end

function Run(ns)
	local M, Bar = ns.BarLayouts, ns.UI.Bar
	local saved = FamiliarPadDB.barLayouts and FamiliarPadDB.barLayouts["Row (Custom)"]
	check(saved ~= nil, "Row with Show All Bars Off is kept as Row (Custom)")
	equal(FamiliarPadDB.barLayoutPick, "Row (Custom)", "and picked")
	equal(FamiliarPadDB.bar.all, true, "Show All Bars is no longer read")
	equal((M.Current()), "Row (Custom)", "it is the one in use")
	local groups = 0
	for _, piece in ipairs(saved.pieces) do
		if piece.kind == "group" then
			groups = groups + 1
			equal(piece.shown, "held", "each group only while its set is held")
		end
	end
	equal(groups, 4, "Row's four groups")
	MOCK.Triggers(false, false)
	Bar.Update(false)
	check(Bar.bars[""]:IsShown() and not Bar.bars.LT:IsShown(), "drawn as before: only the nothing-held group")
	local x = select(4, Bar.bars.LTRT:GetPoint(1))
	equal(x, 420, "in Row's places")
end
