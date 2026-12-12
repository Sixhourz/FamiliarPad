-- Moving around the window (the author's first test in the game, 8 Dec, items 18 to 24).
--
-- Promises:
--  1. The pages of a section show as tabs under the rail, the one showing marked, with the
--     buttons that change them at the ends. A section of one page shows no buttons.
--  2. A page opened from another (Button rules) says where B goes back to.
--  3. B on Help > Debug goes back to Help; B there closes the window.
--  4. Choose Action says what changes In Combat / Out of Combat / Hold, and marks the one being set.
--  5. A list longer than its rows has a scroll bar: a thumb, and a chevron at each end lit
--     while there is more that way. A list that fits has none.
--  6. Every special action in Choose Action has a picture, and the game's own Back is among them.
--  7. The spells have every spellbook tab, one icon a spell: its highest rank.

function BeforeLoad()
	MOCK.geometry = true
	local general = {}
	for index = 1, 14 do
		MOCK.spells[1000 + index] = { "General Spell " .. index, 136000 + index }
		general[index] = 1000 + index
	end
	MOCK.spells[19740] = { "Blessing of Might", 135906, "Rank 1" }
	MOCK.spells[19834] = { "Blessing of Might", 135906, "Rank 2" }
	MOCK.spells[19835] = { "Blessing of Might", 135906, "Rank 3" }
	MOCK.spells[635] = { "Holy Light", 135920, "Rank 1" }
	MOCK.spells[639] = { "Holy Light", 135920, "Rank 2" }
	MOCK.spells[853] = { "Hammer of Justice", 135963, "Rank 1" }
	MOCK.spellbook = { { "General", 135000, general }, { "Holy", 135001, { 639, 635 } },
		{ "Protection", 135002, { 853 } }, { "Retribution", 135003, { 19740, 19834, 19835 } } }
end

local function ShownTabs(UI)
	local names, on = {}, nil
	for _, tab in ipairs(UI.window.pageTabs) do
		if tab:IsShown() then
			table.insert(names, tab.label:GetText())
			if tab.on then on = tab.label:GetText() end
		end
	end
	return names, on
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true

	-- 1. Tabs.
	UI.Open("Keybindings")
	local names, on = ShownTabs(UI)
	equal(table.concat(names, ","), "Your Buttons,All Actions,Config", "Keybindings shows its pages as tabs")
	equal(on, "Your Buttons", "the one showing is marked")
	check(UI.window.tabPrev:IsShown() and UI.window.tabNext:IsShown(), "with the buttons that change them")
	check(UI.window.tabPrev:GetText():find("|A:", 1, true) ~= nil, "as pictures")
	MOCK.Pad("PADRTRIGGER")
	MOCK.Pad("PADRTRIGGER")
	names, on = ShownTabs(UI)
	equal(on, "Config", "RT twice: the Config tab is marked")
	MOCK.Pad("PADRTRIGGER")
	names, on = ShownTabs(UI)
	equal(on, "Your Buttons", "RT again: round to Your Buttons")
	UI.Open("Help")
	UI.Open("Targeting")
	local railOn
	for _, tab in ipairs(UI.window.tabs) do
		if tab.on then railOn = tab.section end
	end
	equal(railOn, "Targeting", "the rail marks the section")

	-- 2. A page opened from another: Button rules (the Advanced view).
	UI.Open("Keybindings", "All Actions")
	UI.EditRules("LT", "bottom", UI.CurrentPage())
	names = ShownTabs(UI)
	equal(#names, 0, "Button rules isn't a tab")
	check(UI.window.crumb:IsShown() and UI.window.crumb:GetText():find("Back to Keybindings", 1, true) ~= nil,
		"it says where Back goes: " .. tostring(UI.window.crumb:GetText()))
	MOCK.Pad("PAD2")
	equal(UI.CurrentPage().tab, "All Actions", "B goes back there")

	-- 4. Choose Action (Quick Bind's flyout) marks which action is being set.
	check(UI.QuickBind.Enter({ choose = { layer = "LT", spot = "bottom" } }), "Choose Action for LT + A")
	local editor = UI.QuickBind.Frame().flyout
	check(editor.chips.combat.on and not editor.chips.idle.on, "In Combat is marked as the one being set")
	MOCK.Pad("PADRSHOULDER")
	check(editor.chips.idle.on and not editor.chips.combat.on, "RB: Out of Combat is")
	MOCK.Pad("PADLSHOULDER")

	-- 7. Spells: a tab a spellbook tab, one cell a spell, the highest rank.
	local tabs, might, holy = {}, {}, nil
	for _, tab in ipairs(editor.tabList) do
		table.insert(tabs, tab.name)
		for _, entry in ipairs(tab.entries) do
			if entry.text == "Blessing of Might" then table.insert(might, entry.action.id) end
			if entry.text == "Holy Light" then holy = entry.action.id end
		end
	end
	equal(table.concat(tabs, ",", 1, 4), "General,Holy,Protection,Retribution", "every spellbook tab is a tab")
	equal(#might, 1, "Blessing of Might once")
	equal(might[1], 19835, "its highest rank")
	equal(holy, 639, "whatever order the book has the ranks in")

	-- 5. A tab with more than the grid holds scrolls, with a bar.
	local bar = editor.scroll
	equal(editor.tabList[editor.tabIndex].name, "General", "General first")
	equal(bar:IsShown(), #editor.list > #editor.cells, "a bar only when the tab doesn't fit the grid")
	local keyTab
	for index, tab in ipairs(editor.tabList) do
		if tab.name == "Special actions" then keyTab = index end
	end
	editor.tabIndex, editor.at, editor.topRow = keyTab, 1, 1
	editor:Show()
	local cells = #editor.cells
	check(#editor.list > cells and bar:IsShown(), "the bar shows when the tab doesn't fit")
	check(not bar.more.up and bar.more.down, "at the top: more below only")
	for _ = 1, 30 do MOCK.Pad("PADDDOWN") end
	check(bar.more.up and not bar.more.down, "at the bottom: more above only")
	equal(editor.tabList[editor.tabIndex].name, "Special actions", "Special actions")

	-- 6. Special actions: each with a picture; the game's Back is there.
	local back
	for _, entry in ipairs(editor.list) do
		check(entry.icon ~= nil or entry.atlas ~= nil, "a picture for " .. tostring(entry.text))
		if entry.action.name == "BACK" then back = entry end
	end
	check(back ~= nil and back.text:find("^Back") ~= nil, "the game's Back is in the list")
	check(ns.CanFireCommand("BACK"), "and a button can do it")
	equal(#editor.list, #ns.SpecialActions(), "the tab holds the whole shared list, the same as Keybindings › All Actions")
	MOCK.Pad("PAD2")
	check(not UI.QuickBind.IsOpen(), "opened for one button, B leaves Quick Bind")

	-- 3. Help > Debug.
	UI.Open("Help", "Debug")
	equal(UI.CurrentPage().tab, "Debug", "Help > Debug opens")
	MOCK.Pad("PAD2")
	check(UI.window:IsShown() and UI.CurrentPage().tab == "Help", "B goes back to Help")
	MOCK.Pad("PAD2")
	check(not UI.window:IsShown(), "B again closes the window")
end
