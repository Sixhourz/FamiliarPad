-- Square at the bank and the mailbox, hold Triangle to Clean Up (spec doc, "Bags: Square at the bank
-- and the mailbox, hold Triangle to Clean Up"). Its done test, in the mock:
--  1. bank open, the pointer on an item in your bags: {left} is FamiliarPad's, says To Bank on the
--     game's own Square prompt (made clear, never hidden), and one press is the game's own
--     UseContainerItem with the bank's type;
--  2. on an item in the bank's slots: To Bags, UseContainerItem moves it back;
--  3. a full side: no words and {left} stays the game's; a stack with room still goes; the game's
--     own answer to a move (its red text) goes into the diary;
--  4. Send Mail open: Attach picks the item up and drops it on the attachments; all twelve taken,
--     a soulbound item, a quest item: no words, the game's;
--  5. {left} is the game's with nothing open, at a vendor, with BagPad on, with Quick Moves Off,
--     in a fight, on an empty cell; the words go and the game's prompt comes back;
--  6. holding {top} on an item shows a ring only after the Hold Timer Delay, fills it and runs the
--     game's Clean Up Bags once, its sound too;
--     letting go after it does nothing more; a tap is still the Item Menu; a fight stops the ring.

local BREAD, SWORD, ORE = 8075, 6469, 2770

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	MOCK.cached[BREAD], MOCK.itemTypes[BREAD] = "Conjured Sourdough", { "Consumable", "Food & Drink", "", 0, 5 }
	MOCK.cached[SWORD], MOCK.itemTypes[SWORD] = "Venomstrike", { "Weapon", "Sword", "INVTYPE_WEAPON", 2, 7 }
	MOCK.cached[ORE], MOCK.itemTypes[ORE] = "Copper Ore", { "Trade Goods", "Metal & Stone", "", 7, 7 }
	local L = MOCK.Link
	MOCK.bagLinks[0] = { L(BREAD, "Conjured Sourdough"), L(SWORD, "Venomstrike"), L(ORE, "Copper Ore"), false }
	MOCK.stacks["0:1"] = 6
	-- The character's bank: its first tab (bag 6), two slots.
	MOCK.bagLinks[6] = { L(ORE, "Copper Ore"), false }
	MOCK.stacks["6:1"] = 4
	C_Item.GetItemMaxStackSizeByID = function(id) return (id == BREAD or id == ORE) and 20 or 1 end
	local manager = { stack = {} }
	function manager:AddBindingSet(set)
		for index, entry in ipairs(self.stack) do
			if entry == set then table.remove(self.stack, index) break end
		end
		table.insert(self.stack, set)
		for key, name in pairs(set.keys) do
			SetOverrideBindingClick(UIParent, true, key, name, "LeftButton")
		end
	end
	function manager:RemoveSet(set)
		for index, entry in ipairs(self.stack) do
			if entry == set then table.remove(self.stack, index) break end
		end
	end
	function manager:ClearBindings() wipe(self.stack) end
	function manager:IsOnlyCoreBindingSetActive() return #self.stack == 0 end
	GamepadSharedUtility = { InputBindingManager = manager }
	GamepadMode = { FrameControlsManager = {} }
	SmartNavigation = { GetCurrentButton = function() return MOCK.navButton end }
	for _, key in ipairs({ "PAD1", "PAD2", "PAD3", "PAD4", "PADDDOWN", "PADDUP" }) do
		local button = CreateFrame("Button", "TestMoveFooter_" .. key, UIParent)
		button:RegisterForClicks("AnyDown")
		button:SetScript("OnClick", function() MOCK.footer = MOCK.footer or {} MOCK.footer[key] = (MOCK.footer[key] or 0) + 1 end)
	end
	-- The mailbox's Send Mail (mailframe.lua): twelve attachments.
	MOCK.attached = {}
	ATTACHMENTS_MAX_SEND = 12
	function HasSendMailItem(index) return MOCK.attached[index] ~= nil end
	function ClickSendMailItemButton()
		local cursor = MOCK.cursor
		for index = 1, 12 do
			if not MOCK.attached[index] then
				MOCK.attached[index] = cursor and (cursor[2] .. ":" .. cursor[3])
				MOCK.cursor = nil
				return
			end
		end
	end
end

function Run(ns)
	local UI = ns.UI
	local Moves = UI.BagMoves
	ns.db.welcomed = true
	SlashCmdList.FAMILIARPAD("debug")
	local manager = GamepadSharedUtility.InputBindingManager
	local fcm = GamepadMode.FrameControlsManager
	local footer = { name = "ContainerFrameCombinedBagsFooter", keys = {} }
	for _, key in ipairs({ "PAD1", "PAD2", "PAD3", "PAD4", "PADDDOWN", "PADDUP" }) do
		footer.keys[key] = "TestMoveFooter_" .. key
	end
	local bag = ContainerFrameCombinedBags
	-- The bag's hint row (the footer's legend) with the game's Square prompt in it.
	local legend = CreateFrame("Frame", nil, bag)
	legend:SetSize(400, 30)
	legend:SetPoint("TOP", bag, "BOTTOM")
	local square = CreateFrame("Frame", nil, legend)
	square:SetSize(90, 24)
	square:SetPoint("LEFT", legend, "LEFT", 100, 0)
	legend.promptFrames = { XBOXPAD3SLASH = square }
	bag.gamepadFooter.inputLegend = legend
	local function On(key) return GetBindingAction(key) end
	local SQUARE, TRIANGLE = "CLICK FamiliarPadSpellbookKeys:PAD3", "CLICK FamiliarPadSpellbookKeys:PAD4"
	local function Cell(slot)
		for _, button in ipairs(bag.Items) do
			if button.bagID == 0 and button:GetID() == slot then
				button.buttonContext = "ButtonContext_ContainerFrameItemButton"
				return button
			end
		end
	end
	local function Point(button)
		MOCK.navButton = button
		manager:AddBindingSet(footer)
		MOCK.Flush()
	end
	local function Square()
		MOCK.Press("PAD3")
		MOCK.Press("PAD3", true)
		MOCK.Flush()
	end
	local function Words()
		local chip = Moves.Draw()
		return chip and chip:IsShown() and chip.text:GetText() or nil
	end
	local used
	local use = C_Container.UseContainerItem
	C_Container.UseContainerItem = function(b, s, unit, bankType, reagent)
		used = { b, s, bankType }
		use(b, s)
	end
	-- The bank (bankframe.lua): its type, and a slot of its own (the bank panel's pool).
	local bank = CreateFrame("Frame", "BankFrame", UIParent)
	bank:SetSize(500, 400)
	bank:SetPoint("LEFT")
	bank.GetActiveBankType = function() return 0 end
	bank:Hide()
	local bankSlot = CreateFrame("Button", nil, bank)
	bankSlot:SetSize(37, 37)
	bankSlot:SetPoint("CENTER", bank)
	bankSlot.GetBankTabID = function() return 6 end
	bankSlot.GetContainerSlotID = function() return 1 end
	local mail = CreateFrame("Frame", "SendMailFrame", UIParent)
	mail:Hide()

	ToggleAllBags()
	bag:FocusGamepad()
	fcm.focusedFrame = bag
	Point(Cell(2))
	check(On("PAD3") ~= SQUARE, "nothing open: {left} is the game's")
	equal(Words(), nil, "and no words")

	-- 1.
	bank:Show()
	MOCK.Fire("BANKFRAME_OPENED")
	MOCK.Flush()
	equal(On("PAD3"), SQUARE, "bank open, on an item: {left} is FamiliarPad's")
	equal(On("PAD4"), TRIANGLE, "and {top} still its (the Item Menu)")
	contains(Words() or "", "To Bank", "the words say To Bank")
	equal(square:GetAlpha(), 0, "on the game's Square prompt, made clear")
	check(square:IsShown(), "never hidden")
	Square()
	equal(used and table.concat({ used[1], used[2], tostring(used[3]) }, " "), "0 2 0", "one press: UseContainerItem with the bank's type")
	contains(ns.LogText(), "bags: {left} To Bank · bag 0 slot 2", "the diary says so")
	equal(MOCK.footer and MOCK.footer.PAD3, nil, "the game's Square didn't run too")

	-- 2.
	used = nil
	Point(bankSlot)
	equal(On("PAD3"), SQUARE, "on the bank's slot: FamiliarPad's")
	contains(Words() or "", "To Bags", "the words say To Bags")
	Square()
	equal(used and (used[1] .. ":" .. used[2]), "6:1", "To Bags: UseContainerItem on the bank's slot")
	equal(used and used[3], nil, "with no bank type")

	-- 3. The bank's one free slot taken: the sword can't go, the ore still stacks.
	MOCK.bagLinks[6][2] = MOCK.Link(SWORD, "Venomstrike")
	used = nil
	Point(Cell(2))
	check(On("PAD3") ~= SQUARE, "bank full, the sword: {left} is the game's")
	equal(Words(), nil, "no words")
	equal(square:GetAlpha(), 1, "the game's prompt as it is")
	Square()
	equal(used, nil, "nothing of FamiliarPad's moves")
	Point(Cell(3))
	contains(Words() or "", "To Bank", "the ore: its stack in the bank has room")
	Square()
	equal(used and (used[1] .. ":" .. used[2]), "0:3", "the ore tops up the bank's stack")
	MOCK.Fire("UI_ERROR_MESSAGE", 3, "Item is locked.")
	contains(ns.LogText(), "bags: the game said: Item is locked.", "the game's answer in the diary")
	MOCK.Advance(2)
	MOCK.Fire("UI_ERROR_MESSAGE", 3, "Out of range.")
	check(not ns.LogText():find("the game said: Out of range", 1, true), "only right after a move")
	MOCK.bagLinks[6][2] = false
	MOCK.bagLinks[0][4] = MOCK.Link(SWORD, "Venomstrike")
	used = nil
	Point(bankSlot)
	MOCK.bagLinks[6][1] = MOCK.Link(SWORD, "Venomstrike")
	for b = 1, 5 do MOCK.bagSizes[b] = 0 end
	manager:AddBindingSet(footer)
	MOCK.Flush()
	check(On("PAD3") ~= SQUARE, "bags full: To Bags is the game's")
	equal(Words(), nil, "no words")
	MOCK.bagLinks[0][4] = false
	MOCK.bagLinks[6][1] = MOCK.Link(ORE, "Copper Ore")
	bank:Hide()
	MOCK.Fire("BANKFRAME_CLOSED")
	MOCK.Flush()
	Point(Cell(2))
	check(On("PAD3") ~= SQUARE, "bank closed: the game's again")
	equal(Words(), nil, "the words go")
	equal(square:GetAlpha(), 1, "the game's prompt back")

	-- 4.
	mail:Show()
	MOCK.Fire("MAIL_SHOW")
	MOCK.Flush()
	equal(On("PAD3"), SQUARE, "Send Mail open: FamiliarPad's")
	contains(Words() or "", "Attach", "the words say Attach")
	Square()
	equal(MOCK.attached[1], "0:2", "Attach: on the first free attachment")
	check(not CursorHasItem(), "nothing left in hand")
	for index = 1, 12 do MOCK.attached[index] = MOCK.attached[index] or "x" end
	Point(Cell(3))
	check(On("PAD3") ~= SQUARE, "all twelve taken: the game's")
	equal(Words(), nil, "no words")
	MOCK.attached = {}
	Point(Cell(3))
	equal(On("PAD3"), SQUARE, "(room again)")
	local info, quest = C_Container.GetContainerItemInfo, C_Container.GetContainerItemQuestInfo
	C_Container.GetContainerItemInfo = function(b, s)
		local item = info(b, s)
		if item and b == 0 and s == 3 then item.isBound = true end
		return item
	end
	Point(Cell(3))
	check(On("PAD3") ~= SQUARE, "a soulbound item can't be mailed: the game's")
	C_Container.GetContainerItemInfo = info
	C_Container.GetContainerItemQuestInfo = function(b, s)
		return { isQuestItem = b == 0 and s == 3, isActive = false }
	end
	Point(Cell(3))
	check(On("PAD3") ~= SQUARE, "nor a quest item")
	C_Container.GetContainerItemQuestInfo = quest
	mail:Hide()
	MOCK.Fire("MAIL_CLOSED")
	MOCK.Flush()

	-- 5.
	bank:Show()
	MOCK.Fire("BANKFRAME_OPENED")
	MOCK.Flush()
	Point(Cell(2))
	equal(On("PAD3"), SQUARE, "(bank open again)")
	MOCK.Fire("MERCHANT_SHOW")
	MOCK.Flush()
	UI.GameBind.Refresh()
	check(On("PAD3") ~= SQUARE, "at a vendor: the game's (its Sell)")
	MOCK.Fire("MERCHANT_CLOSED")
	MOCK.Flush()
	UI.GameBind.Refresh()
	MOCK.loadedAddOns.BagPad = true
	UI.GameBind.Refresh()
	check(On("PAD3") ~= SQUARE, "BagPad on: its own keys")
	MOCK.loadedAddOns.BagPad = nil
	ns.db.bagQuickMoves = false
	UI.GameBind.Refresh()
	check(On("PAD3") ~= SQUARE, "Quick Moves Off: the game's")
	equal(Words(), nil, "and no words")
	ns.db.bagQuickMoves = true
	Point(Cell(4))
	check(On("PAD3") ~= SQUARE, "an empty cell: the game's")
	Point(Cell(2))
	MOCK.EnterCombat()
	check(On("PAD3") ~= SQUARE, "a fight: the game's at once")
	equal(square:GetAlpha(), 1, "its prompt back")
	MOCK.LeaveCombat()
	MOCK.Flush()
	bank:Hide()
	MOCK.Fire("BANKFRAME_CLOSED")
	MOCK.Flush()

	-- 6.
	Point(Cell(2))
	MOCK.sorted = nil
	SOUNDKIT.UI_BAG_SORTING_01 = 4711 -- (a stand-in number: the game's constant)
	local sounds = #MOCK.sounds
	MOCK.Press("PAD4")
	check(Moves.Holding(), "{top} down on an item: the hold starts")
	local function RingShown()
		local slot = select(1, Moves.RingSlot and Moves.RingSlot())
		return slot and slot.holdTimer and slot.holdTimer:IsShown() or false
	end
	MOCK.Advance(0.2)
	Moves.HoldTick()
	equal(RingShown(), false, "before the Hold Timer Delay: no ring (a tap still)")
	MOCK.Advance(0.25)
	Moves.HoldTick()
	equal(RingShown(), true, "after it: the ring")
	equal(MOCK.sorted, nil, "not full: nothing yet")
	MOCK.Advance(0.2)
	Moves.HoldTick()
	equal(MOCK.sorted, true, "full: the game's Clean Up Bags")
	contains(ns.LogText(), "bags: hold {top} -> Clean Up Bags", "the diary says so")
	equal(MOCK.sounds[sounds + 1], SOUNDKIT.UI_BAG_SORTING_01, "with its sound")
	MOCK.sorted = nil
	Moves.HoldTick()
	equal(MOCK.sorted, nil, "once")
	MOCK.Press("PAD4", true)
	MOCK.Flush()
	check(not Moves.Holding(), "let go: the ring goes")
	check(not UI.BagMenu.IsOpen(), "and the Item Menu doesn't open")
	MOCK.Press("PAD4")
	MOCK.Advance(0.1)
	Moves.HoldTick()
	MOCK.Press("PAD4", true)
	MOCK.Flush()
	equal(MOCK.sorted, nil, "a tap: no Clean Up")
	check(UI.BagMenu.IsOpen(), "a tap: the Item Menu")
	MOCK.Pad("PAD2")
	Point(Cell(2))
	MOCK.Press("PAD4")
	MOCK.EnterCombat()
	MOCK.Advance(1)
	Moves.HoldTick()
	check(not Moves.Holding(), "a fight stops the ring")
	equal(MOCK.sorted, nil, "and no Clean Up")
	MOCK.LeaveCombat()
	MOCK.Flush()

	C_Container.UseContainerItem = use
	SOUNDKIT.UI_BAG_SORTING_01 = nil
	bag:UnfocusGamepad()
	ToggleAllBags()
	manager:RemoveSet(footer)
	GamepadSharedUtility, GamepadMode, SmartNavigation = nil, nil, nil
	BankFrame, SendMailFrame, ATTACHMENTS_MAX_SEND, HasSendMailItem, ClickSendMailItemButton = nil, nil, nil, nil, nil
end
