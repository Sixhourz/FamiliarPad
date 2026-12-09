-- Moving around the window (the author's first test in the game, 8 Dec, items 18 to 24).
--
-- Promises:
--  1. The pages of a section show as tabs under the rail, the one showing marked, with the
--     buttons that change them at the ends. A section of one page shows no buttons.
--  2. A page opened from another (the button editor) says where B goes back to.
--  3. B on Help > Debug goes back to Help; B there closes the window.
--  4. The editor says what changes In Combat / Out of Combat / Hold, and marks the one being set.
--  5. A list longer than its rows has a scroll bar: a thumb, and a chevron at each end lit
--     while there is more that way. A list that fits has none.
--  6. Every Key Binding in the editor has a picture, and the game's own Back is among them.
--  7. The Spells tab has every spellbook tab, one row a spell: its highest rank.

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
			if tab.underline:IsShown() then on = tab.label:GetText() end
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
	equal(table.concat(names, ","), "Controller,List", "Keybindings shows its two pages as tabs")
	equal(on, "Controller", "the one showing is marked")
	check(UI.window.tabPrev:IsShown() and UI.window.tabNext:IsShown(), "with the buttons that change them")
	check(UI.window.tabPrev:GetText():find("|A:", 1, true) ~= nil, "as pictures")
	MOCK.Pad("PADRTRIGGER")
	MOCK.Pad("PADRTRIGGER")
	MOCK.Pad("PADRTRIGGER")
	UI.Open("Keybindings", "List")
	names, on = ShownTabs(UI)
	equal(on, "List", "the List tab is marked on the List")
	UI.Open("Special actions")
	names = ShownTabs(UI)
	equal(table.concat(names, ","), table.concat(ns.SPECIAL_GROUPS, ","), "Special actions: one tab per group of the shared list")
	UI.Open("Help")
	names = ShownTabs(UI)
	UI.Open("Special actions")
	local railOn
	for _, tab in ipairs(UI.window.tabs) do
		if tab.bg:IsShown() then railOn = tab.section end
	end
	equal(railOn, "Special actions", "the rail marks the section")

	-- 2, 4. The editor (as its own page, from the List view; from the controller view it opens in
	-- place, test_keybindings).
	UI.Open("Keybindings", "List")
	UI.EditButton("LT", "bottom", UI.CurrentPage())
	local editor = UI.CurrentPage()
	names = ShownTabs(UI)
	equal(#names, 0, "the editor isn't a tab")
	check(UI.window.crumb:IsShown() and UI.window.crumb:GetText():find("Back to Keybindings", 1, true) ~= nil,
		"it says where Back goes: " .. tostring(UI.window.crumb:GetText()))
	check(editor.whichRows.combat.edge:IsShown() and not editor.whichRows.idle.edge:IsShown(), "In Combat is marked as the one being set")
	editor.at = 1
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDRIGHT")
	check(editor.whichRows.idle.edge:IsShown() and not editor.whichRows.combat.edge:IsShown(), "up to the cards, D-pad right: Out of Combat is")
	MOCK.Pad("PADDLEFT")
	MOCK.Pad("PADDDOWN")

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
	local keyTab
	for index, tab in ipairs(editor.tabList) do
		if tab.name == "Special actions" then keyTab = index end
	end
	editor.tabIndex, editor.at, editor.topRow = keyTab, 1, 1
	editor:Show()
	local cells = #editor.cells
	check(#editor.list > cells == bar:IsShown(), "the bar shows only when the tab doesn't fit")
	if #editor.list > cells then
		check(not bar.more.up and bar.more.down, "at the top: more below only")
		for _ = 1, 30 do MOCK.Pad("PADDDOWN") end
		check(bar.more.up and not bar.more.down, "at the bottom: more above only")
	end
	equal(editor.tabList[editor.tabIndex].name, "Special actions", "Special actions")

	-- 6. Special actions: each with a picture; the game's Back is there.
	local back
	for _, entry in ipairs(editor.list) do
		check(entry.icon ~= nil or entry.atlas ~= nil, "a picture for " .. tostring(entry.text))
		if entry.action.name == "BACK" then back = entry end
	end
	check(back ~= nil and back.text:find("^Back") ~= nil, "the game's Back is in the list")
	check(ns.CanFireCommand("BACK"), "and a button can do it")
	equal(#editor.list, #ns.SpecialActions(), "the tab holds the whole shared list, the same as the Special actions page")
	MOCK.Pad("PAD2")

	-- 3. Help > Debug.
	UI.Open("Help", "Debug")
	equal(UI.CurrentPage().tab, "Debug", "Help > Debug opens")
	MOCK.Pad("PAD2")
	check(UI.window:IsShown() and UI.CurrentPage().tab == "Help", "B goes back to Help")
	MOCK.Pad("PAD2")
	check(not UI.window:IsShown(), "B again closes the window")
end
