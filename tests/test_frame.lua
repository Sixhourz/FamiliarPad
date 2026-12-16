-- The window frame and the menu (redesign group 1, 10 Dec; the spec doc's section "Redesign
-- group 1" has the 13 promises): sizes 14 / 16 / 20, one column of rows, the prompt line in its
-- one order with only what works on the row with focus, a section with one tab has no tab row,
-- L3 shown in the title band, docked shows no buttons that do nothing, the Live mark isn't
-- gold, and a fight closes the window and keeps it shut.

function BeforeLoad()
	MOCK.geometry = true
end

local function Texts(bar)
	local list = {}
	for _, text in ipairs(bar.texts) do
		if text:IsShown() then
			table.insert(list, text)
		end
	end
	-- (drawn right to left; left to right is the order a player reads)
	table.sort(list, function(a, b) return a:GetLeft() < b:GetLeft() end)
	local words = {}
	for _, text in ipairs(list) do
		table.insert(words, text.raw)
	end
	return words
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	MOCK.uiParentSize = { 1280, 800 }
	UI.Open("Targeting")
	MOCK.Flush()
	MOCK.ResolveLayout()
	local window = UI.window

	-- 1. The title band: FamiliarPad in the game's yellow, 20; L3 beside Simple / Advanced (12).
	local _, size = window.title:GetFont()
	equal(size, 20, "the title is 20")
	local r, g, b = window.title:GetTextColor()
	check(r == 1 and math.abs(g - 0.82) < 0.01 and b == 0, "in the game's yellow")
	check(window.view.raw:find("{l3}", 1, true) ~= nil, "L3's picture sits beside the mode")
	check(window.view.raw:find("Simple", 1, true) ~= nil, "which says Simple")

	-- Sizes: every text in the window is 14, 16 or 20.
	local sizes = {}
	local function Walk(frame)
		for _, region in ipairs({ frame:GetRegions() }) do
			if region.kind == "FontString" then
				local _, height = region:GetFont()
				sizes[height] = true
			end
		end
		for _, child in ipairs({ frame:GetChildren() }) do
			Walk(child)
		end
	end
	Walk(window)
	for height in pairs(sizes) do
		check(height == 14 or height == 16 or height == 20, ("text in the window is 14, 16 or 20, not %s"):format(height))
	end

	-- 13. One column: every row of the page starts at the same left edge.
	local page = UI.CurrentPage()
	local left
	for _, row in ipairs(page.rows) do
		if row.frame:IsShown() then
			left = left or row.frame:GetLeft()
			equal(row.frame:GetLeft(), left, row.label .. ": in the one column")
		end
	end
	-- Left and Right change the value and never move focus.
	local before = page.selected
	MOCK.Pad("PADDRIGHT")
	equal(page.selected, before, "D-pad right keeps focus on its row")
	MOCK.Pad("PADDLEFT")
	equal(page.selected, before, "and so does D-pad left")

	-- 5. The prompt line, in its one order, says only what works on the row with focus.
	local bar = { texts = window.hintTexts }
	local function Raw()
		for _, text in ipairs(window.hintTexts) do
			text.raw = text.raw or ""
		end
		return Texts(bar)
	end
	local function Has(words, label)
		for _, word in ipairs(words) do
			if word:find(label, 1, true) then
				return true
			end
		end
		return false
	end
	local words = Raw()
	check(words[1]:find("{menu}", 1, true) == 1, "Close is first, at the far left")
	check(words[#words]:find("{right}", 1, true) == 1, "Back is last, in the corner")
	check(page.rows[page.selected].kind == "toggle", "(a switch has focus)")
	check(Has(words, "Change"), "a switch shows Change")
	check(not Has(words, "Choose") and not Has(words, "Open"), "and not Choose: Change is what it does")

	-- 3. A section with one tab has no tab row; one with more has one.
	check(window.strip:IsShown(), "Targeting has two tabs: the tab row shows")
	-- (The rail and the strip show their own buttons, so the prompt line leaves Section and Tab
	-- out: the review of 15 Dec.)
	local onLine = Raw()
	check(not Has(onLine, "Section") and not Has(onLine, "Tab"), "no Section or Tab on the prompt line")
	UI.Open("Profiles")
	MOCK.Flush()
	MOCK.ResolveLayout()
	if #UI.CurrentPage().section > 0 then
		local count = 0
		for _, each in ipairs(UI.pages) do
			if each.section == "Profiles" and not each.hidden and (not each.advanced or ns.db.advanced) then
				count = count + 1
			end
		end
		if count == 1 then
			check(not window.strip:IsShown(), "Profiles has one tab: no tab row")
			local words = Raw()
			check(not Has(words, "Tab"), "and no Tab on the prompt line")
		end
	end
	-- (A row that opens something says what Choose does there, on a page of setting rows.)
	local found
	for _, each in ipairs(UI.pages) do
		if not each.hints and not each.hidden and not each.advanced and not found then
			UI.ShowPage(each)
			for index, row in ipairs(each.rows or {}) do
				if row.open and row.frame and not found then
					found = row
					UI.Select(each, index)
					check(Has(Raw(), row.openLabel or "Open"), row.label .. ": Choose says what it does")
				end
			end
		end
	end
	check(found ~= nil, "(a page with a row that opens something)")

	-- 2. L1 / R1 wrap: R1 on the last section goes to the first.
	UI.Open("Help")
	MOCK.Pad("PADRSHOULDER")
	equal(UI.CurrentPage().section, "Home", "R1 on Help goes round to Home, the first")
	MOCK.Pad("PADLSHOULDER")
	equal(UI.CurrentPage().section, "Help", "L1 on Keybindings goes round to Help")

	-- 11. Docked (the live view): LB, RB, LT and RT do nothing there, so they aren't shown.
	local live
	for _, each in ipairs(UI.pages) do
		if each.live and not each.hidden then
			live = each
			break
		end
	end
	if live then
		UI.ShowPage(live)
		MOCK.Pad("PADRSTICK")
		MOCK.Flush()
		MOCK.ResolveLayout()
		check(UI.CurrentPage().docking, "R3 opens the live view, docked")
		check(not window.prevGlyph:IsShown() and not window.nextGlyph:IsShown(), "docked: no LB / RB pictures")
		check(not window.tabPrev:IsShown() and not window.tabNext:IsShown(), "docked: no LT / RT pictures")
		local words = Raw()
		check(not Has(words, "Search") and not Has(words, "Section"), "docked: no Search or Section on the prompt line")
		MOCK.Pad("PAD2")
	end

	-- 9. A fight closes the window; it doesn't open in one, and the game's words say why.
	local errors = {}
	UIErrorsFrame = { AddMessage = function(_, text) table.insert(errors, text) end }
	ERR_NOT_IN_COMBAT = "You can't do that while in combat"
	UI.Open("Targeting")
	check(window:IsShown(), "(open)")
	MOCK.combat = true
	MOCK.Fire("PLAYER_REGEN_DISABLED")
	check(not window:IsShown(), "a fight closes the window as it starts")
	UI.Toggle()
	check(not window:IsShown(), "it doesn't open in a fight")
	equal(errors[#errors], ERR_NOT_IN_COMBAT, "the game's own words say why")
	SlashCmdList.FAMILIARPAD("")
	check(not window:IsShown(), "nor with /fpad")
	MOCK.combat = false
	MOCK.Fire("PLAYER_REGEN_ENABLED")
	check(not window:IsShown(), "nothing is queued: it stays shut after the fight")
	UI.Toggle()
	check(window:IsShown(), "after the fight it opens")
	equal(UI.CurrentPage().section, "Targeting", "where it was")
	UIErrorsFrame, ERR_NOT_IN_COMBAT = nil, nil
end
