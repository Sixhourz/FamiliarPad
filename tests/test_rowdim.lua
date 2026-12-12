-- A row greyed by another row's value (the author, 12 Dec: "Show all bars does nothing on compact"):
-- Interface › Bar's Show All Bars greys with Layout Compact, at once as Layout changes, and a
-- greyed row is left as it is. Interface › Rings look's Tooltip Delay greys with Slice Tooltips Off.

function BeforeLoad()
	MOCK.geometry = true
end

local function Find(page, label)
	for _, row in ipairs(page.rows) do
		if row.label == label then
			return row
		end
	end
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	MOCK.uiParentSize = { 1920, 1080 }
	UI.Open("Interface", "Bar")
	local page = UI.CurrentPage()
	local layout, all = Find(page, "Layout"), Find(page, "Show All Bars")
	check(layout ~= nil and all ~= nil, "Interface › Bar has Layout and Show All Bars")
	ns.db.bar.layout = "cross"
	UI.RefreshRow(all)
	check(not UI.RowDimmed(all), "Layout Cross: Show All Bars can be changed")
	local alpha = all.frame.label:GetAlpha()
	local at
	for index, choice in ipairs(layout.choices) do
		if choice[1] == "compact" then
			at = index
		end
	end
	UI.ChangeRow(layout, 0, at)
	equal(ns.db.bar.layout, "compact", "Layout Compact")
	check(UI.RowDimmed(all), "Layout Compact: Show All Bars is greyed")
	check(all.frame.label:GetAlpha() < alpha, "and drawn greyed at once, not on the page's next visit")
	local before = ns.db.bar.all
	check(not UI.ChangeRow(all, 1), "a greyed row is left as it is")
	equal(ns.db.bar.all, before, "Show All Bars unchanged")
	UI.ChangeRow(layout, 0, 1)
	check(not UI.RowDimmed(all), "back to Cross: it can be changed again")
	check(math.abs(all.frame.label:GetAlpha() - alpha) < 0.001, "and drawn as before")

	UI.Open("Interface", "Rings look")
	page = UI.CurrentPage()
	local tips, delay = Find(page, "Slice Tooltips"), Find(page, "Tooltip Delay")
	check(tips ~= nil and delay ~= nil, "Rings look has Slice Tooltips and Tooltip Delay under it")
	equal(UI.RowValue(delay), "0.05 s", "Tooltip Delay starts at 0.05 s (the author, 12 Dec: smaller than the old 0.25 s)")
	UI.ChangeRow(tips, 1)
	check(UI.RowDimmed(delay), "Slice Tooltips Off: Tooltip Delay greyed")
	UI.ChangeRow(tips, 1)
	check(not UI.RowDimmed(delay), "On again: not greyed")
end
