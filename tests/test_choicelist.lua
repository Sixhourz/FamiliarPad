-- The choice list (UI/Rows.lua; the ChoiceList board, agreed 11 Dec): {bottom} on any choice row
-- opens a list of every choice.
--  1. The prompt says {bottom} Open List on a choice row; the list opens under the box, every choice
--     in it, the current one ticked and with the focus.
--  2. Up / Down move and wrap; {bottom} picks and closes; {right} closes and leaves it as it was.
--  3. Left / Right on the row still cycle, as before.
--  4. On a Live Preview page, moving shows each choice at once; {right} puts the old one back.
--  5. Low on the page it opens above the box; it widens to the longest name, up to the row.
--  6. Past 8 choices it scrolls, with "Rows a to b of n".
--  7. A greyed row opens nothing; another page or the window closing leaves the value as it was.
--  8. Every page with it open passes the layout check at every size.

local SIZES = MOCK.SCREENS

function BeforeLoad()
	MOCK.geometry = true
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	MOCK.uiParentSize = { 1920, 1080 }
	local hints
	local set = UI.SetHints
	UI.SetHints = function(list)
		hints = {}
		for _, hint in ipairs(list) do
			table.insert(hints, hint[2])
		end
		hints = table.concat(hints, ", ")
		return set(list)
	end
	local function Line(index)
		local list = UI.window
		for _, child in ipairs({ list:GetChildren() }) do
			if child.padlineName == "choicelist" then
				return child.lines[index], child
			end
		end
	end

	-- 1. Keybindings › Config › Hold Time (no Live Preview).
	UI.Open("Keybindings", "Config")
	local page = UI.CurrentPage()
	local hold, at
	for index, row in ipairs(page.rows) do
		if row.label == "Hold Time" then
			hold, at = row, index
		end
	end
	check(hold ~= nil, "Config has Hold Time")
	UI.Select(page, at)
	contains(hints, "Open List", "the prompt on a choice row says Open List")
	equal(UI.RowValue(hold), "0.6 s", "Hold Time reads 0.6 s")
	MOCK.Pad("PAD1")
	check(UI.ChoiceListShown(), "Cross opens the list")
	local first, list = Line(1)
	equal(first.text:GetText(), "0.4 s", "every choice in it, in order")
	equal(Line(4).text:GetText(), "1.0 s", "the last")
	check(not Line(5):IsShown(), "and no more")
	check(Line(2).tick:IsShown() and not first.tick:IsShown(), "the current one is ticked")
	check(Line(2).bg:IsShown(), "and has the focus")
	-- (Its look, held list item 1: the game's diamond glow round it and its dropdown dot on the current one.)
	equal(Line(2).tick:GetAtlas(), "common-dropdown-icon-radialtick-yellow", "the current one has the game's dropdown dot")
	check(list.glow and list.glow:IsShown(), "the game's gold glow round the open list")
	equal(list.glow:GetAtlas(), "gamepad-uiframediamondmetal-focus-small", "the one the game puts round its diamond frame")
	check(list:GetTop() <= hold.frame.box:GetBottom() + 0.5, "it opens under the box")
	equal(hints, "Move, Choose, Cancel", "the prompt while it is open")
	contains(page.about:GetText(), "0.6 s", "About names the choice with the focus")

	-- 2. Move, pick, cancel.
	MOCK.Pad("PADDDOWN")
	check(Line(3).bg:IsShown(), "Down moves the focus")
	equal(UI.RowValue(hold), "0.6 s", "no Live Preview here: the value waits for Cross")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	check(first.bg:IsShown(), "Down at the last wraps to the first")
	MOCK.Pad("PADDUP")
	check(Line(4).bg:IsShown(), "Up at the first wraps to the last")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDLEFT")
	equal(UI.RowValue(hold), "0.6 s", "Left / Right do nothing while it is open")
	MOCK.Pad("PAD1")
	check(not UI.ChoiceListShown(), "Cross picks and closes")
	equal(UI.RowValue(hold), "0.8 s", "0.8 s picked")
	equal(ns.db.holdTicks, 4, "and saved")
	contains(hints, "Open List", "the row's own prompt is back")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PAD2")
	check(not UI.ChoiceListShown(), "Circle closes it")
	equal(UI.RowValue(hold), "0.8 s", "and leaves it as it was")
	check(UI.window:IsShown() and UI.CurrentPage() == page, "Circle closes only the list")

	-- 3. Left / Right still cycle.
	MOCK.Pad("PADDLEFT")
	equal(UI.RowValue(hold), "0.6 s", "Left on the row: the one before")
	ns.SetHoldTicks(3)

	-- 7. Another page, the window closing.
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADRSHOULDER")
	check(UI.ChoiceListShown() and UI.CurrentPage() == page, "R1 does nothing while it is open")
	UI.Open("Targeting", "Target Tooltip")
	check(not UI.ChoiceListShown(), "another page closes the list")
	equal(ns.db.holdTicks, 3, "with the value as it was")
	UI.Open("Keybindings", "Config")
	UI.Select(page, at)
	MOCK.Pad("PAD1")
	UI.window:Hide()
	check(not UI.ChoiceListShown(), "the window closing closes it")

	-- 4. A Live Preview page: Targeting › Target Tooltip › Show For.
	UI.Open("Targeting", "Target Tooltip")
	local tips = UI.CurrentPage()
	local showFor = tips.rows[2]
	equal(showFor.label, "Show For", "Show For")
	UI.Select(tips, 2)
	local before = UI.RowValue(showFor)
	MOCK.Pad("PAD1")
	check(UI.ChoiceListShown(), "the list opens")
	MOCK.Pad("PADDDOWN")
	check(UI.RowValue(showFor) ~= before, "Live Preview: moving shows the choice at once")
	MOCK.Pad("PAD2")
	equal(UI.RowValue(showFor), before, "Circle puts the old one back")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDDOWN")
	local moved = UI.RowValue(showFor)
	MOCK.Pad("PAD1")
	equal(UI.RowValue(showFor), moved, "Cross keeps the one shown")
	UI.TargetTooltip.SetShowFor(5)
	-- Greyed: nothing opens.
	ns.db.targetTooltip = false
	UI.ShowPage(tips)
	UI.Select(tips, 2)
	MOCK.Pad("PAD1")
	check(not UI.ChoiceListShown(), "a greyed row opens nothing")
	ns.db.targetTooltip = nil

	-- 5. Low on the page and wide: Camera › Turn Player with Camera.
	UI.Open("Camera and feel", "Camera")
	local camera = UI.CurrentPage()
	ns.db.advanced = true
	UI.ShowPage(camera)
	local turn, turnAt
	for index, row in ipairs(camera.rows) do
		if row.label == "Turn Player with Camera" then
			turn, turnAt = row, index
		end
	end
	if turn then
		UI.Select(camera, turnAt)
		MOCK.Flush()
		MOCK.ResolveLayout()
		MOCK.Pad("PAD1")
		local _, wide = Line(1)
		check(wide:GetWidth() >= turn.frame.box:GetWidth(), "at least as wide as the box")
		check(wide:GetWidth() <= turn.frame:GetWidth(), "never wider than the row")
		check(wide:GetBottom() >= camera.frame:GetBottom() - 0.5, "it stays on the page")
		MOCK.Pad("PAD2")
	else
		check(false, "Camera has Turn Player with Camera")
	end

	-- 6. Past 8: a scroll and its count.
	local many = {}
	for index = 1, 12 do
		many[index] = { index, "Choice " .. index }
	end
	local value = 1
	local long = { label = "Long List", kind = "choice", choices = many, page = page, frame = hold.frame,
		get = function() return value end, set = function(to) value = to end }
	UI.Open("Keybindings", "Config")
	UI.Select(page, at)
	UI.OpenChoiceList(long)
	local _, scroll = Line(1)
	check(scroll.count:IsShown(), "12 choices: the count shows")
	equal(scroll.count:GetText(), "Rows 1 to 8 of 12", "Rows 1 to 8 of 12")
	for _ = 1, 9 do
		MOCK.Pad("PADDDOWN")
	end
	equal(scroll.count:GetText(), "Rows 3 to 10 of 12", "moving past the last row scrolls")
	equal(Line(8).text:GetText(), "Choice 10", "the focus row shows")
	MOCK.Pad("PAD1")
	equal(value, 10, "Cross picks Choice 10")

	-- 8. The layout check with the list open, at every size.
	for _, size in ipairs(SIZES) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		for _, where in ipairs({ { "Keybindings", "Config", "Hold Time" }, { "Targeting", "Target Tooltip", "Show For" },
			{ "Camera and feel", "Camera", "Turn Player with Camera" } }) do
			UI.Open(where[1], where[2])
			local shown = UI.CurrentPage()
			for index, row in ipairs(shown.rows) do
				if row.label == where[3] then
					UI.Select(shown, index)
				end
			end
			MOCK.Flush()
			MOCK.ResolveLayout()
			MOCK.Pad("PAD1")
			MOCK.ResolveLayout()
			check(UI.ChoiceListShown(), ("%s open at %dx%d"):format(where[3], size[1], size[2]))
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("%s list at %dx%d: %s"):format(where[3], size[1], size[2], problem.text))
			end
			MOCK.Pad("PAD2")
		end
	end
	UI.window:Hide()
	UI.SetHints = set
end
