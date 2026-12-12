-- The mouse in FamiliarPad's window (spec "Mouse in FamiliarPad's window", 12 Dec; the author 11 Dec
-- 5:17 PM: the mouse in v1). The done test in the cloud: every control has a mouse path.
--  1. Every hint on the prompt line can be clicked and presses its button; a pair is a click each.
--  2. A click on a row picks it; a switch flips, a row that opens something opens it.
--  3. A slider: a press on its track puts the value there, holding drags it, its arrows step it;
--     a click on the row's words never moves the value.
--  4. A choice: its arrows step it, its box opens the list, a click on a line picks it.
--  5. The tabs' and the rail's end pictures press L2 / R2 and L1 / R1.
--  6. A right click anywhere in the window is Back.
--  7. The wheel scrolls the list and never moves the pick (the author, 12 Dec); a pad press brings the pick back.
--  8. Pointing picks a row only when the pointer moved.
--  9. Every page: each shown setting row, slider and choice takes the mouse.

function BeforeLoad()
	MOCK.geometry = true
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	MOCK.uiParentSize = { 1920, 1080 }
	SlashCmdList.FAMILIARPAD("")
	check(UI.window and UI.window:IsShown(), "/fpad opens the window")
	local presses = {}
	local pad = UI.Pad
	UI.Pad = function(spot, ...)
		table.insert(presses, spot)
		return pad(spot, ...)
	end
	local function Pressed(text)
		local last = presses[#presses]
		presses = {}
		return last
	end

	-- 9. Every page: each shown row, slider, choice box and arrow takes the mouse.
	ns.db.advanced = true
	local rows, sliders, boxes = 0, 0, 0
	local toggle, slider, choice
	for _, page in ipairs(UI.pages) do
		if not page.hidden then
			UI.ShowPage(page)
			MOCK.Flush()
			for index, row in ipairs(page.rows or {}) do
				local frame = row.frame
				if frame and frame:IsShown() and row.kind then
					local name = ("%s › %s › %s"):format(page.section, page.tab or "", tostring(row.label))
					rows = rows + 1
					check(frame.padlineMouse, name .. ": the row takes a click")
					check(frame.padlineHover, name .. ": the row picks by pointing")
					if frame.slider then
						sliders = sliders + 1
						check(frame.slider.padlineMouse, name .. ": the slider takes the mouse")
						check(frame.lessHit and frame.moreHit, name .. ": the slider's arrows take a click")
						if not slider and not page.live and not UI.RowDimmed(row) and row.get() > row.min
							and row.get() < row.max then
							slider = { page = page, row = row, index = index }
						end
					elseif frame.box then
						boxes = boxes + 1
						check(frame.boxHit and frame.lessHit and frame.moreHit, name .. ": the choice's box and arrows take a click")
						if not choice and not page.live and not UI.RowDimmed(row) and #row.choices >= 3 then
							choice = { page = page, row = row, index = index }
						end
					elseif row.kind == "toggle" and not toggle and not page.live and not UI.RowDimmed(row) then
						toggle = { page = page, row = row, index = index }
					end
				end
			end
		end
	end
	check(rows > 50 and sliders > 3 and boxes > 3, ("rows %d, sliders %d, choices %d found"):format(rows, sliders, boxes))
	check(toggle and slider and choice, "a switch, a slider and a choice to try")

	-- 2. A click on a switch's row picks it and flips it.
	UI.Open(toggle.page.section, toggle.page.tab)
	local before = toggle.row.get()
	toggle.row.frame:Click("LeftButton")
	equal(UI.CurrentPage().selected, toggle.index, "a click picks the switch's row")
	equal(toggle.row.get(), not before, "and flips it")
	toggle.row.frame:Click("LeftButton")
	equal(toggle.row.get(), before, "a second click flips it back")

	-- 3. A slider.
	UI.Open(slider.page.section, slider.page.tab)
	MOCK.ResolveLayout()
	local row, frame = slider.row, slider.row.frame
	before = row.get()
	frame:Click("LeftButton")
	equal(UI.CurrentPage().selected, slider.index, "a click on the slider's row picks it")
	equal(row.get(), before, "a click on the words leaves the value")
	frame.moreHit:Click("LeftButton")
	check(row.get() > before, "the more arrow steps it up")
	frame.lessHit:Click("LeftButton")
	equal(row.get(), before, "the less arrow steps it back")
	local track = MOCK.Rect(frame.slider)
	check(track ~= nil, "the slider has a place")
	if track then
		local scale = frame.slider:GetEffectiveScale()
		MOCK.cursorX = (track.left + track.width + 40) * scale
		frame.slider:GetScript("OnMouseDown")(frame.slider, "LeftButton")
		equal(row.get(), row.max, "a press past the right end puts it at the most")
		MOCK.held = { LeftButton = true }
		MOCK.cursorX = (track.left - 40) * scale
		frame.slider:GetScript("OnUpdate")(frame.slider, 0.02)
		equal(row.get(), row.min, "holding and dragging left takes it to the least")
		MOCK.cursorX = (track.left + track.width / 2) * scale
		frame.slider:GetScript("OnUpdate")(frame.slider, 0.02)
		check(row.get() > row.min and row.get() < row.max, "and to the middle")
		MOCK.held = nil
		frame.slider:GetScript("OnUpdate")(frame.slider, 0.02)
		check(frame.slider:GetScript("OnUpdate") == nil, "letting go ends the drag")
		local value = row.get()
		MOCK.cursorX = (track.left + track.width) * scale
		check(frame.slider:GetScript("OnUpdate") == nil, "no drag after letting go")
		equal(row.get(), value, "the value stays where it was let go")
		frame.slider:GetScript("OnMouseUp")(frame.slider, "LeftButton")
	end
	row.set(before)

	-- 4. A choice.
	UI.Open(choice.page.section, choice.page.tab)
	row, frame = choice.row, choice.row.frame
	before = UI.RowValue(row)
	frame:Click("LeftButton")
	equal(UI.RowValue(row), before, "a click on a choice's words leaves it")
	check(not UI.ChoiceListShown(), "and opens nothing")
	frame.moreHit:Click("LeftButton")
	check(UI.RowValue(row) ~= before, "the more arrow steps the choice")
	frame.lessHit:Click("LeftButton")
	equal(UI.RowValue(row), before, "the less arrow steps it back")
	frame.boxHit:Click("LeftButton")
	check(UI.ChoiceListShown(), "a click on the box opens the list")
	local list
	for _, child in ipairs({ UI.window:GetChildren() }) do
		if child.padlineName == "choicelist" then
			list = child
		end
	end
	local pick
	for index, line in ipairs(list and list.lines or {}) do
		if line:IsShown() and line.text:GetText() ~= before and not pick then
			pick = line
		end
	end
	check(pick ~= nil, "the list has another choice")
	if pick then
		local name = pick.text:GetText()
		pick:Click("LeftButton")
		check(not UI.ChoiceListShown(), "a click on a line closes the list")
		equal(UI.RowValue(row), name, "and picks it")
	end
	frame.boxHit:Click("LeftButton")
	list:GetScript("OnMouseUp")(list, "RightButton")
	check(not UI.ChoiceListShown(), "a right click on the list closes it")
	frame:Click("LeftButton")
	frame.lessHit:Click("LeftButton")
	frame.boxHit:Click("LeftButton")
	MOCK.Pad("PAD2")
	row.set(row.choices[1] and row.choices[1][1] or row.get())

	-- 1. The prompt line: every hint that names one button presses it; a pair is two.
	UI.Open(choice.page.section, choice.page.tab)
	UI.Select(UI.CurrentPage(), choice.index)
	local spots, clicked = {}, 0
	for _, text in ipairs(UI.window.hintTexts) do
		if text:IsShown() then
			for _, hit in ipairs(text.hits or {}) do
				if hit:IsShown() then
					spots[hit.spot] = true
				end
			end
		end
	end
	check(spots.bottom and spots.right, "Cross and Circle on the prompt take a click")
	for _, text in ipairs(UI.window.hintTexts) do
		local hits = text:IsShown() and text.hits or {}
		local hit = hits[1]
		if hit and hit:IsShown() and hit.spot == "right" then
			presses = {}
			hit:Click("LeftButton")
			equal(presses[1], "right", "a click on Back's hint presses Circle")
			clicked = clicked + 1
		end
	end
	check(clicked == 1, "one Back hint")
	-- (a pair: a picture each)
	local bar = { press = function(spot) table.insert(presses, spot) end, GetFrameLevel = function() return 1 end }
	local fake = CreateFrame("Frame", nil, UI.window)
	local textHost = UI.Text(fake, "GameFontHighlight")
	bar = CreateFrame("Frame", nil, UI.window)
	bar.press = function(spot) table.insert(presses, "pair:" .. spot) end
	UI.Mouse.HintHits(bar, textHost, "lbrb")
	presses = {}
	textHost.hits[1]:Click("LeftButton")
	textHost.hits[2]:Click("LeftButton")
	equal(table.concat(presses, ","), "pair:lb,pair:rb", "a pair's hint is a click for each picture")
	UI.Mouse.HintHits(bar, textHost, "dpad")
	check(not textHost.hits[1]:IsShown(), "a hint for the whole D-pad takes no click")
	fake:Hide()
	bar:Hide()

	-- 5. The ends of the tab row and the rail.
	local window = UI.window
	UI.Open(choice.page.section, choice.page.tab)
	presses = {}
	check(window.tabNext.hit:IsShown(), "the tab row's right picture takes a click")
	local page = UI.CurrentPage()
	window.tabNext.hit:Click("LeftButton")
	equal(presses[1], "rt", "it presses R2")
	check(UI.CurrentPage() ~= page, "and goes to the next tab")
	presses = {}
	window.nextGlyph.hit:Click("LeftButton")
	equal(presses[1], "rb", "the rail's right picture presses R1")

	-- 6. A right click is Back: on the window, on a row.
	UI.Open(choice.page.section, choice.page.tab)
	presses = {}
	window:GetScript("OnMouseUp")(window, "RightButton")
	equal(presses[1], "right", "a right click on the window presses Circle")
	UI.Open(choice.page.section, choice.page.tab)
	presses = {}
	choice.row.frame:Click("RightButton")
	equal(presses[1], "right", "a right click on a row presses Circle")
	window:GetScript("OnMouseUp")(window, "LeftButton")

	-- 7. The wheel scrolls; it never moves the pick (the author, 12 Dec, v1 checklist: "only scroll").
	UI.Open(toggle.page.section, toggle.page.tab)
	page = UI.CurrentPage()
	UI.Select(page, toggle.index)
	presses = {}
	window:GetScript("OnMouseWheel")(window, -1)
	window:GetScript("OnMouseWheel")(window, 1)
	equal(#presses, 0, "the wheel presses nothing")
	equal(page.selected, toggle.index, "and leaves the pick where it was")
	-- A page longer than the window: the rows move by three, the pick stays, even out of view.
	local long, most = nil, 0
	for _, each in ipairs(UI.pages) do
		if not each.hidden and not each.live and each.section == "Interface" then
			UI.Open(each.section, each.tab)
			if each.items and #each.items > most and each.first then
				long, most = each, #each.items
			end
		end
	end
	UI.Open(long.section, long.tab)
	UI.Select(long, 1)
	local first = long.first
	local picked = long.selected
	window:GetScript("OnMouseWheel")(window, -1)
	equal(long.selected, picked, long.tab .. ": a wheel turn down leaves the pick on its row")
	check(long.first > first, long.tab .. ": and the rows move on (first shown " .. first .. " -> " .. long.first .. ")")
	check(not long.rows[picked].frame:IsShown(), "the picked row may scroll out of view")
	window:GetScript("OnMouseWheel")(window, -1)
	window:GetScript("OnMouseWheel")(window, -1)
	window:GetScript("OnMouseWheel")(window, -1)
	window:GetScript("OnMouseWheel")(window, -1)
	window:GetScript("OnMouseWheel")(window, -1)
	window:GetScript("OnMouseWheel")(window, -1)
	check(long.items[#long.items].frame:IsShown(), "turned all the way: the last row shows, no gap after it")
	equal(long.selected, picked, "the pick still where it was")
	UI.Pad("down")
	check(long.rows[long.selected].frame:IsShown(), "a press of the pad brings the pick back into view")
	-- A list of picks (Add To Ring in the ring editor): the same.
	local ring = ns.NewRing()
	UI.EditRing(ring, 1)
	local editor = UI.CurrentPage()
	-- (A grid of action items now, board RingNames: the wheel scrolls a row of the grid at a time.)
	local grid = editor.items
	local shown = grid.columns * grid.rows
	for index, tab in ipairs(editor.tabList) do
		if #tab.entries > shown + grid.columns then editor.tabIndex = index end
	end
	editor:Show()
	if #editor.list > shown + grid.columns then
		local at = editor.at
		window:GetScript("OnMouseWheel")(window, -1)
		equal(editor.at, at, "a grid of picks: the wheel leaves the pick")
		equal(editor.top, 2, "and scrolls by a row")
		UI.Pad("down")
		equal(editor.at, at + grid.columns, "the pad moves the pick")
		local row = math.floor((editor.at - 1) / grid.columns) + 1
		check(editor.top <= row and row < editor.top + grid.rows, "and brings it back into view")
	end
	ns.DeleteRing(ring)
	UI.Open(toggle.page.section, toggle.page.tab)
	page = UI.CurrentPage()
	UI.Select(page, toggle.index)

	-- 8. Pointing picks only when the pointer moved.
	local other
	for index, each in ipairs(page.rows) do
		if index ~= page.selected and each.frame and each.frame:IsShown() and each.kind and not UI.RowDimmed(each) then
			other = other or index
		end
	end
	check(other ~= nil, "another row to point at")
	UI.Mouse.Look()
	page.rows[other].frame:Enter()
	equal(page.selected, toggle.index, "a row coming under a still pointer doesn't take the pick")
	MOCK.cursorX = MOCK.cursorX + 30
	page.rows[other].frame:Enter()
	equal(page.selected, other, "moving the pointer onto a row picks it")
	MOCK.Pad("PADDDOWN")
	local moved = page.selected
	page.rows[other].frame:Enter()
	equal(page.selected, moved, "after a press, a still pointer leaves the pick where the pad put it")
end
