-- the author's rule (10 Dec, asked more than once and dropped before): a list of spells is never one
-- list with spec headings. Every picker of actions shows the spellbook's own tabs, General and
-- each spec, each with the spellbook's picture and name, in one column on L2 / R2 down the left
-- of the actions, then the other lists; the D-pad goes onto that column from the actions' left
-- edge and back (the author, 11 Dec). This test holds every picker in the window to it: the rule picker and Add To Ring
-- (and Quick Bind's Choose Action, which uses the same lists). tests/verify.py also fails any
-- new file that reads the spell list itself (UI.SpellChoices) instead of UI.ActionTabs.
-- Keybindings › Binds folds each spec as a row of its list (the author's OK of 9 Dec); each of those rows
-- shows the spellbook's picture for it, after its chevron (the author, 10 Dec).

local HOLY_LIGHT, SEAL, JUDGE, BLESS = 635, 21084, 20271, 19740
local GENERAL_ICON, HOLY_ICON, RET_ICON = 135724, 135920, 135873

function BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "PALADIN"
	MOCK.spells[HOLY_LIGHT] = { "Holy Light", 135981 }
	MOCK.spells[SEAL] = { "Seal of Righteousness", 132325 }
	MOCK.spells[JUDGE] = { "Judgement", 135959 }
	MOCK.spells[BLESS] = { "Blessing of Might", 135906 }
	MOCK.spellbook = { { "General", GENERAL_ICON, { JUDGE } }, { "Holy", HOLY_ICON, { HOLY_LIGHT } },
		{ "Retribution", RET_ICON, { SEAL, BLESS } } }
end

local BOOK = { { "General", GENERAL_ICON }, { "Holy", HOLY_ICON }, { "Retribution", RET_ICON } }

-- A picker passes when its tab row starts with the spellbook's tabs, each its picture and name,
-- and no list row is a heading.
local function Holds(name, tabs, strip, list)
	for index, book in ipairs(BOOK) do
		local tab = tabs[index]
		equal(tab and tab.name, book[1], name .. ": tab " .. index .. " is the spellbook's " .. book[1])
		equal(tab and tab.icon, book[2], name .. ": with the spellbook's picture")
		if strip then
			local button = strip.buttons[index]
			equal(button and button.label:GetText(), book[1], name .. ": the tab shows its name")
			equal(button and button.icon:IsShown() and button.icon.texture, book[2], name .. ": and its picture")
		end
	end
	for _, tab in ipairs(tabs) do
		check(tab.name ~= "Spells", name .. ": no Spells tab")
	end
	for _, entry in ipairs(list) do
		check(not entry.header, name .. ": no headings in the list (" .. tostring(entry.header) .. ")")
	end
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	ns.db.advanced = true

	-- The rule picker: when, then what.
	UI.Open("Keybindings", "Binds")
	UI.EditRules("", "bottom", UI.CurrentPage())
	UI.PickRule(nil)
	local pick = UI.CurrentPage()
	MOCK.Pad("PAD1")
	equal(pick.stage, "what", "the rule picker asks what")
	Holds("rule picker", pick.tabList, pick.strip, pick.list)
	equal(pick.list[1].text, "Judgement", "General's spells first")
	MOCK.Pad("PADRTRIGGER")
	equal(pick.tabList[pick.tabIndex].name, "Holy", "R2: Holy")
	equal(pick.list[1].text, "Holy Light", "Holy's spells")
	equal(UI.CurrentPage(), pick, "L2 / R2 are the picker's tabs here")
	local names = {}
	for _, tab in ipairs(pick.tabList) do table.insert(names, tab.name) end
	equal(table.concat(names, ","), "General,Holy,Retribution,Items,Macros,Special actions", "then Items, Macros, Special actions")
	-- Seven tabs with the longest spec names all show at 1280x800, one under another down the
	-- left of the list, nothing cut off (a cut tab reads as his tabs dropped again).
	MOCK.uiParentSize = { 1280, 800 }
	UI.FitToScreen()
	local seven = {}
	for _, name in ipairs({ "General", "Beast Mastery", "Marksmanship", "Assassination", "Items", "Macros", "Special actions" }) do
		table.insert(seven, { name = name, icon = 1 })
	end
	pick.strip:Set(seven, 1)
	MOCK.Flush()
	MOCK.ResolveLayout()
	for index = 1, 7 do
		local button = pick.strip.buttons[index]
		check(button:IsShown(), "seven long tabs: tab " .. index .. " shows")
		check(not button.label:IsTruncated(), "seven long tabs: " .. seven[index].name .. " whole")
		if index > 1 then
			check(button:GetTop() < pick.strip.buttons[index - 1]:GetTop(), "seven long tabs: " .. seven[index].name .. " under the one before")
		end
	end
	check(not pick.strip.count:IsShown(), "and no count: all in view")
	check(pick.strip.frame:GetRight() <= pick.lines[1]:GetLeft(), "the column left of the list")
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
		check(false, "rule picker with seven long tabs: " .. problem.text)
	end
	pick:Show()
	UI.window:Hide()

	-- Keybindings › Binds: each spellbook tab is a section row with its picture, after the chevron.
	UI.Open("Keybindings", "Binds")
	local binds = UI.CurrentPage()
	for _, book in ipairs(BOOK) do
		local at
		for index, entry in ipairs(binds.list) do
			if entry.fold == "tab:" .. book[1] then at = index end
		end
		check(at ~= nil, "Binds: a section row for " .. book[1])
		equal(at and binds.list[at].icon, book[2], "Binds: " .. book[1] .. " has the spellbook's picture")
		local line = at and binds.lines[at - binds.top + 1]
		if line then
			equal(line.icon:IsShown() and line.icon.texture, book[2], "Binds: " .. book[1] .. "'s row draws it")
			-- (The look pass: the game's section bar, its + or − at the right end, stands for the chevron.)
			check(line.bar:IsShown() and not (line.fold and line.fold:IsShown()), "Binds: " .. book[1] .. "'s row on the game's section bar")
			MOCK.ResolveLayout()
			check(line.bar[1]:GetLeft() < line.icon:GetLeft(), "Binds: the bar, then picture")
			check(line.icon:GetLeft() < line.text:GetLeft(), "Binds: picture, then name")
		end
	end
	UI.window:Hide()

	-- Add To Ring.
	local id = ns.NewRing()
	UI.RingEdit.id = id
	UI.Open("Rings", "Rings")
	UI.AddToRing(1)
	local add = UI.CurrentPage()
	equal(add, UI.RingItemsPage, "Add To Ring opens")
	Holds("Add To Ring", add.tabList, add.strip, add.list)
	-- The D-pad onto the column and back (the author, 11 Dec, held item 9: the standard on every picker).
	local function Focused(strip)
		for _, button in ipairs(strip.buttons) do
			if button:IsShown() and button.on then
				return strip.focused and button.edge.lines[1]:IsShown()
			end
		end
	end
	add.at = 2
	add:Show()
	local left = add.at
	MOCK.Pad("PADDLEFT")
	check(Focused(add.strip), "Add To Ring: {dleft} goes onto the tab column, its tab outlined")
	local litRow = false
	for _, line in ipairs(add.lines) do
		litRow = litRow or (line.selected and line.selected:IsShown())
	end
	check(not litRow, "and no row of the list keeps the focus")
	MOCK.Pad("PADDRIGHT")
	check(not add.strip.focused and add.at == left, "{dright}: back to the row it left")
	MOCK.Pad("PADDLEFT")
	local before = add.tabIndex
	MOCK.Pad("PADDDOWN")
	equal(add.tabIndex, before % #add.tabList + 1, "{down} on the column: the next tab, its actions shown")
	check(add.strip.focused, "the column keeps the D-pad")
	MOCK.Pad("PADDUP")
	equal(add.tabIndex, before, "{up}: back a tab")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	check(not add.strip.focused and add.at >= 1, "{bottom} on the column also goes back to the list")
	UI.window:Hide()

	-- Quick Bind's Choose Action: the same lists, in the same strip (redrawn 10 Dec: its own tab
	-- row cut the names to fit eight in a row).
	Holds("Choose Action", UI.ActionTabs(), nil, {})
	local Quick = UI.QuickBind
	check(Quick.Enter({ choose = { layer = "", spot = "bottom" } }), "Quick Bind opens on Choose Action for A")
	local fly = Quick.Frame().flyout
	check(Quick.State().choosing ~= nil and fly.strip ~= nil, "Choose Action: the flyout's tabs are UI.ActionColumn")
	Holds("Choose Action flyout", fly.tabList, fly.strip, {})
	-- The same D-pad on Choose Action's grid: {dleft} only from the left edge.
	for index, each in ipairs(fly.tabList) do
		if #each.entries >= 2 and fly.tabIndex == 1 then fly.tabIndex = index end
	end
	fly.at = 2
	fly:Show()
	MOCK.Pad("PADDLEFT")
	check(not fly.strip.focused and fly.at == 1, "Choose Action: {dleft} inside the grid moves in the grid")
	MOCK.Pad("PADDLEFT")
	check(Focused(fly.strip), "from the left edge, onto the tab column")
	local tab = fly.tabIndex
	MOCK.Pad("PADDDOWN")
	equal(fly.tabIndex, tab % #fly.tabList + 1, "{down}: the next tab")
	MOCK.Pad("PADDRIGHT")
	check(not fly.strip.focused and fly.at >= 1, "{dright}: back into the grid")
	MOCK.Pad("PADDLEFT")
	MOCK.Pad("PADDRIGHT")
	equal(fly.at, 1, "the tab unchanged: back on the cell it left")
	-- A tooltip with only the action's name (the game's Attack) isn't shown beside the window:
	-- the line under the grid already names it (11 Dec screenshot, a lone "Attack" box).
	fly.tabIndex, fly.at = 1, 1
	fly:Show()
	check(GameTooltip:IsShown(), "a spell with its lines: its tooltip beside Choose Action")
	MOCK.spellNameOnly = { [JUDGE] = true }
	fly:Show()
	check(not GameTooltip:IsShown(), "a name-only tooltip: not shown")
	MOCK.spellNameOnly = nil
	for index, tab in ipairs(fly.tabList) do
		local button = fly.strip.buttons[index]
		if button and button:IsShown() then
			equal(button.label:GetText(), tab.name, "Choose Action flyout: " .. tab.name .. " shows its whole name")
		end
	end
	Quick.Leave()

	-- A short column still shows the tab showing (it scrolls), with its picture, and says where.
	local strip = UI.ActionColumn(UI.window, 200, "test.strip")
	local many = {}
	for n = 1, 9 do
		table.insert(many, { name = "Tab number " .. n, icon = 1000 + n })
	end
	strip:Set(many, 8)
	check(strip.buttons[8]:IsShown(), "too many for the column: the one showing is still in it")
	check(not strip.buttons[1]:IsShown(), "and the first ones make room")
	check(strip.count:IsShown() and strip.count:GetText():find("of 9") ~= nil, "with a to b of n under them: " .. tostring(strip.count:GetText()))
	strip:Set(many, 1)
	check(strip.buttons[1]:IsShown() and not strip.buttons[9]:IsShown(), "back at the top: the first ones again")
	strip.frame:Hide()

	-- Worn items with a Use (a trinket) first in Items, the item itself bound (the author, 11 Dec: a
	-- trinket couldn't go on a ring). One without a Use isn't offered.
	local worn = { [13] = 11111, [11] = 22222 }
	local wasID, wasSpell = GetInventoryItemID, C_Item.GetItemSpell
	GetInventoryItemID = function(_, slot) return worn[slot] end
	C_Item.GetItemSpell = function(id) if id == 11111 then return "Use: Earthstrike", 25891 end end
	for _, how in ipairs({ {}, { ring = true } }) do
		local items
		for _, tab in ipairs(UI.ActionTabs(how)) do
			if tab.name == "Items" then items = tab end
		end
		local first = items and items.entries[1]
		check(first and first.action.kind == "item" and first.action.id == 11111,
			(how.ring and "Add To Ring" or "Choose Action") .. ": the worn trinket comes first in Items")
		equal(first and first.sub, "Items · Equipped", "under Equipped")
		local ring = false
		for _, entry in ipairs(items and items.entries or {}) do
			ring = ring or entry.action.id == 22222
		end
		check(not ring, "a worn item with no Use isn't offered")
	end
	GetInventoryItemID, C_Item.GetItemSpell = wasID, wasSpell
end
