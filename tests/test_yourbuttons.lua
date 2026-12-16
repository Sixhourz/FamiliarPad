-- Keybindings › Your Buttons (spec "Home, Your Buttons, All Actions, Reset", part C).
--  1. Keybindings opens on Your Buttons: 8 callouts down the left (lt, lb, view, up, dleft, dright,
--     down, l3), 8 down the right (rt, rb, menu, top, left, right, bottom, r3), each with a line to
--     its button; the game's own say so; an empty one says Not Bound.
--  2. The sets row: only the sets in use; Up from the top reaches it; Left / Right change the set
--     and the callouts follow.
--  3. {bottom}: Choose Action beside the callout, on In Combat; a pick goes straight on, it closes,
--     the notice says what changed. Its {rb} tab fills Out of Combat: the callout's corner shows it.
--  4. {left} Unbind takes it off; the game's own Jump goes off too.
--  5. {top} Quick Bind with that button picked.
--  6. Back buttons: none on an Xbox pad until one is pressed; then p1 at the foot of the left
--     column, dashed; the place of each depends only on which it is.
--  7. The layout check at every size, with every back button and the longest names; and with
--     Choose Action open.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spells[20271] = { "Judgement", 135959 }
	MOCK.spells[99998] = { "Sheathe and Unsheathe the Exceptionally Long Weapon", 135961 }
	MOCK.spellbook = { { "General", 135000, { 20271 } }, { "Retribution", 135001, { 20154 } } }
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", true, false)
	UI.Open("Keybindings")
	local page = UI.CurrentPage()
	-- 1.
	equal(page.tab, "Your Buttons", "Keybindings opens on Your Buttons")
	local left, right = UI.YOUR_BUTTON_COLUMNS[1], UI.YOUR_BUTTON_COLUMNS[2]
	equal(table.concat(left, " ", 1, 8), "lt lb view up dleft dright down l3", "the left hand's, in order")
	equal(table.concat(right, " ", 1, 8), "rt rb menu top left right bottom r3", "the right hand's")
	local shown = 0
	for spot, callout in pairs(page.callouts) do
		if callout:IsShown() then
			shown = shown + 1
			check(callout.dot:IsShown(), spot .. ": a dot on its button")
			check(callout.links[1]:IsShown(), spot .. ": a line to it")
		end
	end
	equal(shown, 16, "16 callouts on an Xbox pad")
	equal(page.callouts.bottom.says.text, "Jump", "the game's own Jump by its name")
	check(page.callouts.bottom.gameTag:IsShown() and page.callouts.bottom.gameTag.text:GetText() == "Game", "and the one Game tag says it is the game's")
	check(not page.callouts.up.gameTag:IsShown(), "no Game tag on a button that is not the game's")
	equal(page.callouts.lt.says.text, "Holds the {lt} set", "LT holds its set")
	equal(page.callouts.up.says.text, "Not Bound", "an empty button: Not Bound")

	-- 2.
	local sets = UI.SetsInUse()
	equal(sets[1], "", "the bare set first")
	check(#sets >= 4, "the game's four bars")
	for _, layer in ipairs(sets) do
		check(layer ~= "LTLT" and layer ~= "RTRT", "Double Tap's sets only while it is on")
	end
	equal(page.focus or "button", "button", "focus on a callout")
	page.spot = "lt"
	page:Show()
	MOCK.Pad("PADDUP")
	equal(page.focus, "sets", "Up from the top callout reaches the sets")
	MOCK.Pad("PADDRIGHT")
	equal(page.layer, "LT", "Right: the LT set")
	equal(page.callouts.lt.says.text, "Held for this set", "the callouts follow: LT is held")
	MOCK.Pad("PADDLEFT")
	equal(page.layer, "", "Left: back")
	MOCK.Pad("PADDDOWN")
	equal(page.focus, "button", "Down: back onto the callouts")

	-- 3.
	page.spot = "up"
	page:Show()
	MOCK.Pad("PAD1")
	check(page.fly.open and page.holder:IsShown(), "Cross opens Choose Action")
	equal(page.fly.which, "combat", "on In Combat")
	equal(page.fly.layer .. "/" .. page.fly.spot, "/up", "for that button (its title has its picture)")
	MOCK.ResolveLayout()
	local fly, callout = MOCK.Rect(page.holder), MOCK.Rect(page.callouts.up)
	check(fly and callout and fly.left >= callout.left + callout.width, "beside the callout, on its right")
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
		check(false, "Choose Action open: " .. problem.text)
	end
	-- (the author's run, 11 Dec 9:30 PM: the page showed through, R1 stood past the edge, badges hid the
	-- pictures, the current action and the cursor were both edged in gold.)
	local strata = { MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
	check((strata[page.holder:GetFrameStrata()] or 0) > (strata[UI.window:GetFrameStrata()] or 0), "it stands over the page, in a stratum above the window's")
	local fill
	for _, region in ipairs({ page.fly.frame:GetRegions() }) do
		if region.colorTexture and not fill then -- (the first: UI.Background, made first)
			fill = region
		end
	end
	check(fill and fill.colorTexture[4] == 1, "on a solid fill")
	local frame, row, grid = MOCK.Rect(page.fly.frame), MOCK.Rect(page.fly.chipRow), MOCK.Rect(page.fly.grid)
	check(row.left >= grid.left - 0.5 and row.left + row.width <= frame.left + frame.width - 8, "L1, the three tabs and R1 all inside")
	local next = MOCK.Rect(page.fly.chipNext)
	check(next.left + next.width <= frame.left + frame.width - 8, "R1 inside the edge")
	local was = ns.CombatAction("", "up")
	ns.SetBind("", "up", "combat", { kind = "spell", id = page.fly.list[1].action.id })
	page.fly:Show()
	MOCK.ResolveLayout()
	local nows = 0
	for index, item in ipairs(page.fly.cells) do
		if item:IsShown() then
			local line, box = MOCK.Rect(item.line), MOCK.Rect(item)
			check(line.left + line.width <= box.left + box.width + 0.5, "an item's line stays inside it (" .. index .. ")")
			if item.line:GetText() == "Now" then
				nows = nows + 1
				local r, g, b = item.line:GetTextColor()
				check(r == UI.COLOR.title[1] and g == UI.COLOR.title[2], "Now in gold (" .. index .. ")")
			end
		end
	end
	equal(nows, 1, "the action the button does now says Now")
	ns.SetBind("", "up", "combat", was)
	page.fly:Show()
	local entry = page.fly.list[page.fly.at]
	check(entry ~= nil, "an action to pick")
	MOCK.Pad("PAD1")
	check(not page.fly.open and not page.holder:IsShown(), "a pick closes it")
	check(ns.SameAction(ns.GetBind("", "up").combat, entry.action), "and it is on the button")
	equal(page.callouts.up.name:GetText(), entry.text, "the callout shows it")
	contains(page.result.text:GetText(), entry.text, "the notice says what changed")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADRSHOULDER")
	equal(page.fly.which, "idle", "RB: Out of Combat")
	MOCK.Pad("PADRTRIGGER")
	local second = page.fly.list[page.fly.at]
	check(second and not ns.SameAction(second.action, entry.action), "another action, on the next tab")
	MOCK.Pad("PAD1")
	check(ns.SameAction(ns.GetBind("", "up").idle, second.action), "it fills Out of Combat")
	check(page.callouts.up.corner:IsShown(), "the callout's corner shows it")
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD2")
	check(not page.fly.open, "Circle closes Choose Action")
	equal(page.tab, "Your Buttons", "and stays on Your Buttons")

	-- 4.
	MOCK.Pad("PAD3")
	equal(ns.GetBind("", "up"), nil, "Square: Unbind takes it off")
	page.spot = "bottom"
	page:Show()
	MOCK.Pad("PAD3")
	check(ns.GameFaceOff("bottom"), "Square on the game's Jump takes it off too")
	ns.SetGameFaceOff("bottom", false)

	-- 5.
	local how
	local enter = UI.QuickBind.Enter
	UI.QuickBind.Enter = function(options) how = options return false end
	page.spot = "right"
	page:Show()
	MOCK.Pad("PAD4")
	check(how and how.select and how.select.spot == "right" and how.select.layer == "", "Triangle: Quick Bind with that button picked")
	UI.QuickBind.Enter = enter

	-- 6.
	check(not page.callouts.p1:IsShown(), "no back buttons on an Xbox pad")
	check(page.noPaddles:IsShown(), "the line says they show once pressed")
	ns.NotePaddles({ [C_GamePad.ButtonBindingToIndex("PADPADDLE1") and C_GamePad.ButtonBindingToIndex("PADPADDLE1") + 1 or 99] = true })
	if not ns.HasSpot("p1") then
		ns.db.paddlesSeen = { p1 = true } -- (the mock has no index for the paddles)
	end
	page:Show()
	check(page.callouts.p1:IsShown(), "pressed once: p1 shows")
	check(not page.callouts.p2:IsShown(), "and only p1")
	check(page.callouts.p1.dashes and #page.callouts.p1.dashes > 0, "its edge dashed")
	MOCK.ResolveLayout()
	local p1, l3 = MOCK.Rect(page.callouts.p1), MOCK.Rect(page.callouts.l3)
	check(p1 and l3 and p1.left == l3.left and p1.bottom < l3.bottom, "at the foot of the left column")
	check(not page.noPaddles:IsShown(), "the line goes")

	-- 6b. About's "in the other sets": a row each, the action's picture and its name on one line
	-- (held list item 20, the author 11 Dec: names with no pictures, a long one on two lines).
	ns.SetBind("LT", "left", "combat", { kind = "spell", id = 20154 })
	ns.SetBind("LB", "left", "combat", { kind = "spell", id = 99998 })
	page.layer, page.spot, page.focus = "", "left", nil
	page:Show()
	local rows = {}
	for _, row in ipairs(page.otherRows) do
		if row:IsShown() then
			rows[row.text:GetText()] = row
		end
	end
	local seal = rows["Seal of Righteousness"]
	check(seal ~= nil, "LT + Square's Seal of Righteousness has its row")
	check(seal and seal.icon:IsShown() and seal.icon:GetTexture() == 135960, "with its picture")
	local long = rows["Sheathe and Unsheathe the Exceptionally Long Weapon"]
	check(long and long.icon:IsShown(), "a long name has its picture too")
	check(long and long.text.wrap == false, "and stays on one line, cut with ...")
	check(not page.others:IsShown(), "no Nothing. line with rows shown")
	ns.SetBind("LT", "left", "combat", nil)
	ns.SetBind("LB", "left", "combat", nil)

	-- 7.
	ns.SetBind("LB", "left", "combat", { kind = "spell", id = 99998 })
	page.layer, page.spot = "", "left"
	ns.db.paddlesSeen = { p1 = true, p2 = true, p3 = true, p4 = true }
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Your Buttons at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
end
