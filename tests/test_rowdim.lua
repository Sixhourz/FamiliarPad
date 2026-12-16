-- A row greyed by another row's value (the author, 12 Dec: "Show all bars does nothing on compact"; that
-- pair went with bar layouts): Interface › Bar's Experience Bar Style greys with Show The Game's Bars, at
-- once as Show changes, and a greyed row is left as it is. Rings › Look's Tooltip Delay greys with Slice Tooltips Off.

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
	local show, style = Find(page, "Show"), Find(page, "Style")
	check(show ~= nil and style ~= nil, "Interface › Bar has Experience Bar's Show and Style")
	ns.db.progress.show = "padline"
	UI.RefreshRow(style)
	check(not UI.RowDimmed(style), "FamiliarPad Bars: Style can be changed")
	local alpha = style.frame:GetAlpha()
	local at
	for index, choice in ipairs(show.choices) do
		if choice[1] == "game" then
			at = index
		end
	end
	UI.ChangeRow(show, 0, at)
	equal(ns.db.progress.show, "game", "Show: The Game's Bars")
	check(UI.RowDimmed(style), "The Game's Bars: Style is greyed")
	check(style.frame:GetAlpha() < alpha, "and drawn greyed at once, not on the page's next visit")
	local before = UI.ProgressBars.Set("style")
	check(not UI.ChangeRow(style, 1), "a greyed row is left as it is")
	equal(UI.ProgressBars.Set("style"), before, "Style unchanged")
	UI.ChangeRow(show, 0, 1)
	check(not UI.RowDimmed(style), "back to FamiliarPad Bars: it can be changed again")
	check(math.abs(style.frame:GetAlpha() - alpha) < 0.001, "and drawn as before")

	UI.Open("Rings", "Look")
	page = UI.CurrentPage()
	local tips, delay = Find(page, "Slice Tooltips"), Find(page, "Tooltip Delay")
	check(tips ~= nil and delay ~= nil, "Rings look has Slice Tooltips and Tooltip Delay under it")
	equal(UI.RowValue(delay), "0.05 s", "Tooltip Delay starts at 0.05 s (the author, 12 Dec: smaller than the old 0.25 s)")
	UI.ChangeRow(tips, 1)
	check(UI.RowDimmed(delay), "Slice Tooltips Off: Tooltip Delay greyed")
	UI.ChangeRow(tips, 1)
	check(not UI.RowDimmed(delay), "On again: not greyed")
end
