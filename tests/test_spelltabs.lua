-- The author's rule (10 Dec, asked more than once and dropped before): a list of spells is never one
-- list with spec headings. Every picker of actions shows the spellbook's own tabs, General and
-- each spec, each with the spellbook's picture and name, in one row on L2 / R2 across the top
-- of the actions, all in view, then the other lists; the D-pad goes onto that row from the actions'
-- first row and back (the author, 11 Dec; the row, 18 Dec). This test holds every picker in the window to it: the rule picker and Add To Ring
-- (and Quick Bind's Choose Action, which uses the same lists). tests/verify.py also fails any
-- new file that reads the spell list itself (UI.SpellChoices) instead of UI.ActionTabs.
-- Keybindings › All Actions has the same row, after Not on a Button; there L2 / R2 are the
-- window's tabs and the D-pad alone reaches it (CLAUDE.md rule 10's one exception).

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
-- and no list row is a heading. from: tabs before the spellbook's (All Actions' Not on a Button).
local function Holds(name, tabs, strip, list, from)
	for index, book in ipairs(BOOK) do
		index = index + (from or 0)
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
	UI.Open("Keybindings", "All Actions")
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
	-- Seven tabs with the longest spec names all show at 1280x800, side by side across the top of
	-- the list, the gaps between them the same, nothing cut off (a cut tab reads as his tabs dropped again).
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
			local before = pick.strip.buttons[index - 1]
			check(button:GetLeft() > before:GetRight(), "seven long tabs: " .. seven[index].name .. " right of the one before")
			if index > 2 then
				local gap = button:GetLeft() - before:GetRight()
				local last = before:GetLeft() - pick.strip.buttons[index - 2]:GetRight()
				check(math.abs(gap - last) <= 1, ("seven long tabs: the same gap between them (%d, %d)"):format(gap, last))
			end
		end
	end
	check(pick.strip.frame:GetBottom() >= pick.lines[1]:GetTop(), "the row over the list")
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
		check(false, "rule picker with seven long tabs: " .. problem.text)
	end
	pick:Show()
	UI.window:Hide()

	-- Keybindings › All Actions: Not on a Button, then the spellbook's tabs; the D-pad onto them.
	UI.Open("Keybindings", "All Actions")
	local all = UI.CurrentPage()
	equal(all.tabList[1].name, "Not on a Button", "All Actions: Not on a Button first")
	Holds("All Actions", all.tabList, all.strip, all.list, 1)
	all.tabIndex, all.at = 2, 1
	all:Show()
	MOCK.Pad("PADDUP")
	check(all.strip.focused, "All Actions: {up} from the first row onto the tab row")
	MOCK.Pad("PADDRIGHT")
	equal(all.tabList[all.tabIndex].name, "Holy", "{dright}: Holy")
	equal(all.list[1].text, "Holy Light", "Holy's spells")
	MOCK.Pad("PADRTRIGGER")
	check(UI.CurrentPage() ~= all, "R2 is the window's tab here, not the column's")
	UI.window:Hide()

	-- Add To Ring, inside the ring editor (the author, 12 Dec).
	local id = ns.NewRing()
	UI.Open("Rings", "Rings")
	UI.EditRing(id, 1)
	local add = UI.CurrentPage()
	equal(add, UI.RingsPage, "the ring editor, with Add To Ring in it, opens")
	Holds("Add To Ring", add.tabList, add.strip, add.list)
	-- The D-pad onto the tab row and back (the author, 11 Dec, held item 9: the standard on every picker).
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
	MOCK.Pad("PADDUP")
	check(Focused(add.strip), "Add To Ring: {up} from the first row goes onto the tab row, its tab outlined")
	local litRow = false
	for _, item in ipairs(add.items.items) do
		litRow = litRow or (item:IsShown() and item.picked:IsShown())
	end
	check(not litRow, "and no row of the list keeps the focus")
	MOCK.Pad("PADDDOWN")
	check(not add.strip.focused and add.at == left, "{down}: back to the cell it left")
	MOCK.Pad("PADDUP")
	local before = add.tabIndex
	MOCK.Pad("PADDRIGHT")
	equal(add.tabIndex, before % #add.tabList + 1, "{dright} on the row: the next tab, its actions shown")
	check(add.strip.focused, "the row keeps the D-pad")
	MOCK.Pad("PADDLEFT")
	equal(add.tabIndex, before, "{dleft}: back a tab")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD1")
	check(not add.strip.focused and add.at >= 1, "{bottom} on the row also goes back to the list")
	UI.window:Hide()

	-- Quick Bind's Choose Action: the same lists, in the same strip (redrawn 10 Dec: its own tab
	-- row cut the names to fit eight in a row).
	Holds("Choose Action", UI.ActionTabs(), nil, {})
	local Quick = UI.QuickBind
	check(Quick.Enter({ choose = { layer = "", spot = "bottom" } }), "Quick Bind opens on Choose Action for A")
	local fly = Quick.Frame().flyout
	check(Quick.State().choosing ~= nil and fly.strip ~= nil, "Choose Action: the flyout's tabs are UI.ActionRow")
	Holds("Choose Action flyout", fly.tabList, fly.strip, {})
	-- The same D-pad on Choose Action's grid: {up} onto the row only from the first row.
	local many = 0
	for index, each in ipairs(fly.tabList) do
		if #each.entries > many then fly.tabIndex, many = index, #each.entries end
	end
	check(many > 0, "Choose Action: a tab with actions")
	fly.at = 2
	fly:Show()
	MOCK.Pad("PADDUP")
	check(Focused(fly.strip), "Choose Action: {up} from the first row, onto the tab row")
	local tab = fly.tabIndex
	MOCK.Pad("PADDRIGHT")
	equal(fly.tabIndex, tab % #fly.tabList + 1, "{dright}: the next tab")
	MOCK.Pad("PADDDOWN")
	check(not fly.strip.focused and fly.at >= 1, "{down}: back into the grid")
	fly.tabIndex, fly.at = tab, 2
	fly:Show()
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDDOWN")
	equal(fly.at, 2, "the tab unchanged: back on the cell it left")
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

	-- Nine tabs (a warlock's Add To Ring: three long spec names, Mounts and Toys) in Add To Ring's row:
	-- every one in view, in order, none past the row's ends, no word cut.
	local strip = UI.ActionRow(UI.window, 700, "test.strip")
	strip.frame:SetPoint("TOPLEFT", 10, -10)
	local nine = {}
	for _, name in ipairs({ "General", "Affliction", "Demonology", "Destruction", "Items", "Mounts", "Macros", "Special actions", "Toys" }) do
		table.insert(nine, { name = name, icon = 1 })
	end
	strip:Set(nine, 9)
	MOCK.Flush()
	MOCK.ResolveLayout()
	for index = 1, 9 do
		local button = strip.buttons[index]
		check(button:IsShown(), "nine tabs: " .. nine[index].name .. " in view")
		check(button:GetLeft() >= strip.frame:GetLeft() and button:GetRight() <= strip.frame:GetRight(), "nine tabs: " .. nine[index].name .. " inside the row")
		check(not button.label:IsTruncated(), "nine tabs: " .. nine[index].name .. " whole")
		-- (The twin wraps anywhere; the game wraps between words only, so each word must fit the tab.)
		for word in nine[index].name:gmatch("%S+") do
			local probe = UI.Text(UI.window, "GameFontHighlightSmall", UI.COLOR.text)
			probe:SetText(word)
			check(probe:GetStringWidth() <= button.label:GetWidth(), ("nine tabs: %s fits its tab (%d of %d)"):format(word, probe:GetStringWidth(), button.label:GetWidth()))
			probe:Hide()
		end
	end
	check(strip.buttons[9].on and strip.buttons[9].label:GetTextColor() == UI.COLOR.gold[1], "the last one showing, its name gold")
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
