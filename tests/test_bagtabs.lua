-- Bags, tabs by kind (promises at the top of UI/BagTabs.lua; board BagTabs; spec "Bags: tabs by kind").
--  1. All: every cell where the game put it; the bag opens on All;
--  2. another tab: its items only, on the game's places from the top left, the bag's size kept;
--  3. every other cell and the bag pictures: no anchor;
--  4. names only on the tabs; an empty tab is dimmed and stepped over;
--  5. a thing the game left off its grid is left alone;
--  6. in a fight the keys are the game's and protected cells are not placed;
--  7. Off or BagPad on: no tabs;
--  8. /fpad check says it; {lb} / {rb} are FamiliarPad's only while the bag has the controller.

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
	-- The game's controls stack, as far as UI/GameBind.lua hooks it.
	local manager = { stack = {} }
	function manager:AddBindingSet(set)
		table.insert(self.stack, set)
		for key, name in pairs(set.keys or {}) do
			SetOverrideBindingClick(UIParent, true, key, name, "LeftButton")
		end
	end
	function manager:RemoveSet(set) end
	function manager:IsOnlyCoreBindingSetActive() return #self.stack == 0 end
	GamepadSharedUtility = { InputBindingManager = manager }
	for _, key in ipairs({ "PADLSHOULDER", "PADRSHOULDER" }) do
		local button = CreateFrame("Button", "TestBagFooter_" .. key, UIParent)
		button:RegisterForClicks("AnyDown")
		button:SetScript("OnClick", function() MOCK.footer = MOCK.footer or {} MOCK.footer[key] = (MOCK.footer[key] or 0) + 1 end)
	end
end

function Run(ns)
	local UI = ns.UI
	local Tabs, bag = UI.BagTabs, ContainerFrameCombinedBags
	ns.db.welcomed = true
	SlashCmdList.FAMILIARPAD("debug")
	equal(ns.db.bags.itemTabs, false, "Item Tabs is Off to start (the pointer loses its place on a tab, 12 Dec in the game)")
	ToggleAllBags()
	check(not (Tabs.Strip() and Tabs.Strip():IsShown()) and not Tabs.Wanted(), "Off: no tabs, the keys are the game's")
	ToggleAllBags()
	Tabs.SetOn(true)
	local manager = GamepadSharedUtility.InputBindingManager
	local footer = { name = "ContainerFrameCombinedBagsFooter", keys = { PADLSHOULDER = "TestBagFooter_PADLSHOULDER", PADRSHOULDER = "TestBagFooter_PADRSHOULDER" } }
	local function On(key) return GetBindingAction(key) end
	local function Press(key)
		MOCK.Press(key)
		MOCK.Press(key, true)
		MOCK.Flush()
	end
	local function Cell(container, slot)
		for _, button in ipairs(bag.Items) do
			if button.bagID == container and button:GetID() == slot and button:IsShown() then return button end
		end
	end
	local function At(object)
		if object:GetNumPoints() == 0 then return "none" end
		local _, _, _, x, y = object:GetPoint(1)
		return ("%d,%d"):format(x, y)
	end
	local function Places()
		local list = {}
		for _, button in ipairs(bag.Items) do
			if button:IsShown() then table.insert(list, At(button)) end
		end
		for container = 0, 5 do table.insert(list, At(GamepadBagBar.buttons[container])) end
		return table.concat(list, " ")
	end
	local function Label(index) return Tabs.Strip().tabs[index].label:GetText() end

	-- 1.
	ToggleAllBags()
	manager:AddBindingSet(footer)
	local game = Places()
	equal(Tabs.Current(), "all", "the bag opens on All")
	check(not Tabs.Arranged(), "All: nothing placed by FamiliarPad")
	check(Tabs.Strip() and Tabs.Strip():IsShown(), "the tabs show with the bag")
	check(Tabs.Strip():GetParent() == UIParent, "in a frame of FamiliarPad's own, not the bag's child")
	-- 4.
	equal(Label(1) .. "|" .. Label(2) .. "|" .. Label(3) .. "|" .. Label(4) .. "|" .. Label(5) .. "|" .. Label(6),
		"All|Gear|Use|Trade|Quest|Junk", "the tabs show their names only, no numbers")
	equal(Tabs.Strip().tabs[5]:GetAlpha(), 0.4, "an empty tab is dimmed")
	check(Tabs.Strip().tabs[1].on, "All is the one lit")
	-- 8.
	equal(On("PADRSHOULDER"), "CLICK FamiliarPadSpellbookKeys:PADRSHOULDER", "{rb} is FamiliarPad's while the bag has the controller")
	equal(On("PADLSHOULDER"), "CLICK FamiliarPadSpellbookKeys:PADLSHOULDER", "and {lb}")

	-- The tooltip beside the bag (UI/GameBags.lua TipPlace): the game's own call, then FamiliarPad's place.
	local function Tip(cell)
		GameTooltip:ClearAllPoints()
		ContainerFrameItemButton_CalculateItemTooltipAnchors(cell, GameTooltip)
		local last = GameTooltip.points[#GameTooltip.points]
		return ("%s %s %s"):format(last[1], last[2] == bag and "bag" or last[2] == cell and "cell" or "?", last[3]), #GameTooltip.points
	end
	local where, count = Tip(Cell(0, 1))
	equal(where, "BOTTOMRIGHT bag BOTTOMLEFT", "an item's tooltip sits beside the bag, on the side with more room")
	equal(count, 1, "on one anchor")
	UI.GameBags.SetTipBeside(false)
	equal((Tip(Cell(0, 1))), "BOTTOMRIGHT cell TOPLEFT", "Tooltip Beside the Bag Off: where the game puts it")
	UI.GameBags.SetTipBeside(true)
	MOCK.loadedAddOns.BagPad = true
	equal((Tip(Cell(0, 1))), "BOTTOMRIGHT cell TOPLEFT", "with BagPad on: the game's place")
	MOCK.loadedAddOns.BagPad = nil

	-- 2. Fifteen things on the grid: the top row has five places at the right, the bottom row ten.
	Press("PADRSHOULDER")
	equal(Tabs.Current(), "gear", "{rb}: Gear")
	equal(MOCK.footer and MOCK.footer.PADRSHOULDER, nil, "the game's jump to the bag pictures didn't run")
	equal(At(Cell(0, 2)), "-168,46", "the sword on the first place")
	equal(At(Cell(1, 1)), "-126,46", "the helm beside it")
	equal(Cell(0, 2):GetWidth(), 37, "no cell is resized")
	-- 3.
	equal(At(Cell(0, 1)), "none", "the bread has no anchor")
	equal(At(Cell(0, 3)), "none", "nor a free slot")
	equal(At(GamepadBagBar.buttons[0]), "none", "nor a bag picture")
	check(Cell(0, 1):IsShown(), "nothing of the game's is hidden")
	-- 5.
	local _, relative, _, x, y = GamepadBagBar.buttons[5]:GetPoint(1)
	check(relative == UIParent and x == -200 and y == 4, "a bag picture the game left off its grid is left alone")
	check(Tabs.Strip().tabs[2].on and not Tabs.Strip().tabs[1].on, "Gear is the one lit")
	check(Tabs.Came(), "the game was asked for its own Update and it came")
	contains(ns.LogText(), "bag tabs: the game drew its bag again after the step to Gear", "the log says so")

	-- 4. Quest is empty: stepped over.
	Press("PADRSHOULDER")
	Press("PADRSHOULDER")
	equal(Tabs.Current(), "trade", "{rb} twice: Trade")
	equal(At(Cell(1, 3)), "-168,46", "the pelt on the first place")
	equal(At(Cell(0, 2)), "none", "the sword off the grid")
	Press("PADRSHOULDER")
	equal(Tabs.Current(), "junk", "{rb}: past Quest, which is empty, to Junk")
	Press("PADRSHOULDER")
	equal(Tabs.Current(), "all", "{rb} from the last: All again")
	equal(Places(), game, "All: every cell and picture where the game put it")
	Press("PADLSHOULDER")
	equal(Tabs.Current(), "junk", "{lb} from All: the last tab with something in it")

	-- An item arrives while a tab shows: the game's Update, then FamiliarPad's places again.
	MOCK.bagLinks[0][3] = MOCK.Link(FANG, "Broken Fang")
	bag:UpdateItemLayout()
	bag:Update()
	equal(At(Cell(0, 3)), "-168,46", "a new grey item joins Junk, in the bags' order")
	equal(At(Cell(1, 2)), "-126,46", "the other after it")

	-- A game that doesn't answer the ask: said in the log and the check.
	MOCK.newItemsQuiet = true
	Press("PADLSHOULDER")
	equal(Tabs.Current(), "trade", "{lb}: Trade")
	MOCK.Advance(0.5)
	contains(ns.LogText(), "the game did not draw its bag again after the step to Trade", "the log says the game did not draw again")
	contains(Tabs.Line(), "did NOT draw again", "and the check")
	MOCK.newItemsQuiet = nil

	-- 6.
	for _, button in ipairs(bag.Items) do button.protected = true end
	MOCK.EnterCombat()
	check(On("PADRSHOULDER") ~= "CLICK FamiliarPadSpellbookKeys:PADRSHOULDER" or not Tabs.Wanted(), "in a fight the keys are not asked for")
	Tabs.Set("gear")
	equal(Tabs.Current(), "trade", "in a fight the tab stays")
	MOCK.LeaveCombat()
	for _, button in ipairs(bag.Items) do button.protected = nil end

	-- 8.
	contains(Tabs.Line(), "on Trade; Gear 2, Use 2, Trade 1, Quest 0, Junk 2; 10 cells and 5 bag pictures on the game's grid", "the check says the tab and the counts")

	-- 1. Closed and opened again: All.
	ToggleAllBags()
	equal(Tabs.Current(), "all", "closing the bag: All next time")
	check(not Tabs.Strip():IsShown(), "the tabs go with the bag")
	ToggleAllBags()
	equal(Places(), game, "opened again: the game's bag")

	-- 7.
	Tabs.Set("gear")
	Tabs.SetOn(false)
	equal(Places(), game, "Item Tabs Off: the game's places")
	check(not Tabs.Strip():IsShown(), "and no tabs")
	check(not Tabs.Wanted(), "the keys are the game's")
	contains(Tabs.Line(), "Off", "the check says Off")
	Tabs.SetOn(true)
	MOCK.loadedAddOns.BagPad = true
	Tabs.Arrange()
	Tabs.Draw()
	check(not Tabs.Strip():IsShown(), "with BagPad on: no tabs")
	Tabs.Set("gear")
	equal(Tabs.Current(), "all", "and no tab to change")
	MOCK.loadedAddOns.BagPad = nil
	-- /fpad probe bag: each candidate, the events that came, whether the bag's Update ran.
	SlashCmdList.FAMILIARPAD("probe bag")
	MOCK.Advance(8)
	contains(ns.LogText(), "bag probe: done", "the probe runs to its end")
	contains(ns.LogText(), "the bag's own Update ran", "and says for each candidate whether the bag's Update ran")
	ToggleAllBags()
	GamepadSharedUtility = nil
end
