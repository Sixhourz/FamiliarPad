-- Bags, items in order of kind (promises at the top of UI/BagGroups.lua; board BagGroups, way B; spec
-- "Bags: items grouped by kind"): the game's own grid and size, only which cell sits on which of the
-- game's places changes.
--  1. Off: every cell where the game put it;
--  2. By Kind: Equipment, Consumables, Trade Goods, Quest, Other, Junk, Free, Bags, in reading order,
--     the same item's stacks side by side; every one of the game's places used once;
--  3. a gold line where a kind starts; the band names the kind the pointer is on;
--  4. a slot emptied under the pointer stays in its kind until the pointer leaves;
--  5. in a fight protected cells are not placed; arranged when it ends;
--  6. Off again: the game's places; with BagPad on: nothing arranged;
--  7. /fpad check says it.

local BREAD, SWORD, HELM, FANG, PELT = 8075, 6469, 3392, 3300, 4865

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	local items = {
		[BREAD] = { "Conjured Sourdough", { "Consumable", "Food & Drink", "", 0, 5 }, 1 },
		[SWORD] = { "Venomstrike", { "Weapon", "Sword", "INVTYPE_WEAPON", 2, 7 }, 3 },
		[HELM] = { "Raider's Helm", { "Armor", "Mail", "INVTYPE_HEAD", 4, 3 }, 2 },
		[FANG] = { "Broken Fang", { "Junk", "Junk", "", 15, 0 }, 0 },
		[PELT] = { "Ruined Pelt", { "Trade Goods", "Leather", "", 7, 6 }, 1 },
	}
	for itemID, item in pairs(items) do
		MOCK.cached[itemID], MOCK.itemTypes[itemID], MOCK.qualities[itemID] = item[1], item[2], item[3]
	end
	local L = MOCK.Link
	MOCK.bagLinks[0] = { L(BREAD, "Conjured Sourdough"), L(SWORD, "Venomstrike"), false, false }
	MOCK.bagLinks[1] = { L(HELM, "Raider's Helm"), L(FANG, "Broken Fang"), L(PELT, "Ruined Pelt"), L(BREAD, "Conjured Sourdough"), false, false }
end

function Run(ns)
	local UI = ns.UI
	local Groups, bag = UI.BagGroups, ContainerFrameCombinedBags
	equal(ns.db.bags.group, "off", "Group Items is Off to start")
	SlashCmdList.FAMILIARPAD("debug")
	ToggleAllBags()
	local function Cell(container, slot)
		for _, button in ipairs(bag.Items) do
			if button.bagID == container and button:GetID() == slot and button:IsShown() then return button end
		end
	end
	local function At(object)
		local _, _, _, x, y = object:GetPoint(1)
		return ("%d,%d"):format(x, y)
	end
	local function Places()
		local list = {}
		for _, button in ipairs(bag.Items) do
			if button:IsShown() then table.insert(list, At(button)) end
		end
		for container = 0, 4 do table.insert(list, At(GamepadBagBar.buttons[container])) end
		table.sort(list)
		return table.concat(list, " ")
	end

	-- 1.
	local game = Places()
	local breadHome = At(Cell(0, 1))
	check(not Groups.Arranged(), "Off: nothing arranged")
	contains(Groups.Line(), "Off", "the check says Off")

	-- 2. Fifteen things: the game's top row has five places at the right, its bottom row ten.
	Groups.Set("kind")
	check(Groups.Arranged(), "By Kind: arranged")
	equal(Places(), game, "every one of the game's places is used once")
	local want = {
		{ Cell(0, 2), "-168,46", "equipment" }, { Cell(1, 1), "-126,46", "equipment" },
		{ Cell(0, 1), "-84,46", "consumables" }, { Cell(1, 4), "-42,46", "consumables" },
		{ Cell(1, 3), "0,46", "trade" },
		{ Cell(1, 2), "-378,4", "junk" },
		{ Cell(0, 3), "-336,4", "free" }, { Cell(0, 4), "-294,4", "free" }, { Cell(1, 5), "-252,4", "free" }, { Cell(1, 6), "-210,4", "free" },
		{ GamepadBagBar.buttons[0], "-168,4", "bags" }, { GamepadBagBar.buttons[4], "0,4", "bags" },
	}
	for _, entry in ipairs(want) do
		equal(At(entry[1]), entry[2], entry[3] .. " in its place")
		equal(Groups.KindOf(entry[1]), entry[3], "and known as " .. entry[3])
	end
	equal(Cell(0, 2):GetWidth(), 37, "no cell is resized")
	-- (The author's first try in the game, 12 Dec: a thing the game did not lay out stopped everything.)
	local _, relative, _, x, y = GamepadBagBar.buttons[5]:GetPoint(1)
	check(relative == UIParent and x == -200 and y == 4, "a bag picture the game left off its grid is left alone")
	equal(Groups.KindOf(GamepadBagBar.buttons[5]), nil, "and is no part of the order")
	contains(ns.LogText(), "10 cells and 5 bag pictures on the game's grid, 1 not on it and left alone", "the log says what was on the grid")

	-- 3.
	check(Groups.Marks(Cell(0, 2)).line:IsShown(), "a gold line where Equipment starts")
	check(not Groups.Marks(Cell(1, 1)).line:IsShown(), "none inside a kind")
	check(Groups.Marks(Cell(0, 1)).line:IsShown() and Groups.Marks(Cell(1, 3)).line:IsShown(), "one at Consumables, one at Trade Goods")
	check(Groups.Marks(Cell(0, 1)).tint:IsShown() and not Groups.Marks(Cell(0, 2)).tint:IsShown(), "every other kind is tinted")
	MOCK.PointAt(Cell(0, 1))
	equal(UI.GameBags.Dress().title:GetText(), "Bags · Consumables · Free 4 of 10", "the band names the kind the pointer is on")
	MOCK.PointAt(Cell(1, 2))
	equal(UI.GameBags.Dress().title:GetText(), "Bags · Junk · Free 4 of 10", "and follows it")

	-- 4.
	local hadNav = rawget(_G, "SmartNavigation")
	local pointed = Cell(1, 3)
	SmartNavigation = { GetCurrentButton = function() return pointed end }
	MOCK.bagLinks[1][3] = false -- (the pelt is sold under the pointer)
	bag:Update()
	equal(Groups.KindOf(Cell(1, 3)), "trade", "a slot emptied under the pointer stays in its kind")
	equal(At(Cell(1, 3)), "0,46", "on its place")
	pointed = Cell(0, 1)
	bag:Update()
	equal(Groups.KindOf(Cell(1, 3)), "free", "and joins Free once the pointer has left")
	equal(Places(), game, "still every place once")
	MOCK.bagLinks[1][3] = MOCK.Link(PELT, "Ruined Pelt")
	bag:Update()
	equal(At(Cell(1, 3)), "0,46", "an item that arrives goes to its kind")

	-- 5.
	for _, button in ipairs(bag.Items) do button.protected = true end
	MOCK.EnterCombat()
	MOCK.bagLinks[0][3] = MOCK.Link(FANG, "Broken Fang")
	bag:UpdateFilterIcon() -- (the game's Update, as far as FamiliarPad's hook)
	equal(At(Cell(0, 3)), "-336,4", "in a fight a protected cell is not placed")
	contains(Groups.Line(), "waiting for the fight to end", "the check says it waits")
	MOCK.LeaveCombat()
	equal(Groups.KindOf(Cell(0, 3)), "junk", "after the fight it is arranged")
	equal(At(Cell(0, 3)), "-378,4", "the same item's stacks side by side, in the bags' own order")
	equal(At(Cell(1, 2)), "-336,4", "the second beside the first")
	for _, button in ipairs(bag.Items) do button.protected = nil end

	-- The game lays the bag out again (a bag folded, the bag opened again): arranged again from its fresh places.
	bag:UpdateItemLayout()
	equal(At(Cell(0, 2)), "-168,46", "after the game's own layout: arranged again")
	equal(Places(), game, "on the game's places")

	-- 6.
	Groups.Set("off")
	equal(At(Cell(0, 1)), breadHome, "Off: every cell where the game put it")
	check(not Groups.Marks(Cell(0, 2)).line:IsShown(), "no lines")
	equal(UI.GameBags.Dress().title:GetText(), "Bags · Free 3 of 10", "the band as it was")
	MOCK.loadedAddOns.BagPad = true
	Groups.Set("kind")
	check(not Groups.Arranged(), "with BagPad on: nothing arranged")
	equal(At(Cell(0, 1)), breadHome, "the game's (or BagPad's) places")
	MOCK.loadedAddOns.BagPad = nil

	-- 7.
	Groups.Arrange()
	contains(Groups.Line(), "By Kind: Equipment 2, Consumables 2, Trade Goods 1, Junk 2, Free 3, Bags 5", "the check lists the kinds and their counts")
	Groups.Set("off")
	ToggleAllBags()
	SmartNavigation = hadNav
end
