-- FamiliarPad's item menu on {top} in the game's bag (UI/BagMenu.lua; spec "Bags: FamiliarPad's item menu
-- on Triangle", board BagItemMenu):
--  1. the bag has the controller, the pointer on an item, out of a fight: {top} is FamiliarPad's;
--  2. {top} opens the list beside the item: only the rows that apply, in their order;
--  3. while it is open every pad key but {top} is the list's; {top} stays the game's (More Actions),
--     and the list goes when the game's menu takes the controller;
--  4. Circle closes it; the pointer was never moved, nothing of the game's hidden;
--  5. the rows: Quick Bind (the item in hand), Inspect (FamiliarPad's own model, no game window),
--     Split Stack (an amount, then the split), Share in Chat (FamiliarPad's keyboard), Destroy (the
--     game's own box asks);
--  6. {top} is the game's at a vendor, with an item in hand, in a fight, with the switch Off, with
--     BagPad on, and on the bag pictures;
--  7. the layout check at every screen with the longest name.

local BREAD, SWORD, LONG = 8075, 6469, 999301

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	MOCK.cached[BREAD], MOCK.itemTypes[BREAD] = "Conjured Sourdough", { "Consumable", "Food & Drink", "", 0, 5 }
	MOCK.cached[SWORD], MOCK.itemTypes[SWORD] = "Venomstrike", { "Weapon", "Sword", "INVTYPE_WEAPON", 2, 7 }
	MOCK.cached[LONG] = ("Everburning Ancient Runeblade "):rep(3)
	MOCK.itemTypes[LONG] = { "Weapon", "Sword", "INVTYPE_WEAPON", 2, 7 }
	local L = MOCK.Link
	MOCK.bagLinks[0] = { L(BREAD, "Conjured Sourdough"), L(SWORD, "Venomstrike"), L(LONG, MOCK.cached[LONG]), false }
	MOCK.stacks["0:1"] = 6
	-- The game's controls stack and controls manager (the engine's, held to the game's
	-- inputbindingmanager.lua and framecontrolsmanager.lua), and the bag's footer as one of the stack's sets.
	MOCK.UseKeyStack({ PAD1 = "", PAD2 = "", PAD3 = "", PAD4 = "",
		PADDUP = "", PADDDOWN = "", PADDLEFT = "", PADDRIGHT = "" })
	MOCK.UseFocusManager()
	SmartNavigation = { GetCurrentButton = function() return MOCK.navButton end }
	for _, key in ipairs({ "PAD1", "PAD2", "PAD3", "PAD4", "PADDDOWN", "PADDUP" }) do
		local button = CreateFrame("Button", "TestBagFooter_" .. key, UIParent)
		button:RegisterForClicks("AnyDown")
		button:SetScript("OnClick", function() MOCK.footer = MOCK.footer or {} MOCK.footer[key] = (MOCK.footer[key] or 0) + 1 end)
	end
end

function Run(ns)
	local UI = ns.UI
	local Menu = UI.BagMenu
	ns.db.welcomed = true
	SlashCmdList.FAMILIARPAD("debug")
	local manager = GamepadSharedUtility.InputBindingManager
	local fcm = GamepadMode.FrameControlsManager
	local keys = {}
	for _, key in ipairs({ "PAD1", "PAD2", "PAD3", "PAD4", "PADDDOWN", "PADDUP" }) do
		keys[key] = "TestBagFooter_" .. key
	end
	local footer = MOCK.KeySet("ContainerFrameCombinedBagsFooter", keys)
	-- A window of the game's takes the pad (shown to the controls manager, as its OnShow does) or goes.
	local function Take(frame)
		frame:Show()
		fcm:FrameShown(frame)
		fcm:FocusFrame(frame)
	end
	local function Drop(frame)
		frame:Hide()
		fcm:FrameHidden(frame)
	end
	local bag = ContainerFrameCombinedBags
	local function On(key) return GetBindingAction(key) end
	local OURS = "CLICK FamiliarPadSpellbookKeys:PAD4"
	local function Cell(slot)
		for _, button in ipairs(bag.Items) do
			if button.bagID == 0 and button:GetID() == slot then
				button.buttonContext = "ButtonContext_ContainerFrameItemButton"
				return button
			end
		end
	end
	local function Point(slot)
		MOCK.navButton = Cell(slot)
		manager:AddBindingSet(footer) -- (the footer binds itself again on every move)
	end
	local function Triangle()
		MOCK.Press("PAD4")
		MOCK.Press("PAD4", true)
		MOCK.Flush()
	end
	local function Rows()
		local list = {}
		for _, row in ipairs(Menu.State and Menu.State().rows or {}) do
			table.insert(list, row.kind)
		end
		return table.concat(list, " ")
	end

	-- 1.
	ToggleAllBags()
	Take(bag)
	Point(2)
	equal(On("PAD4"), OURS, "{top} on an item: FamiliarPad's")
	equal(On("PAD1"), "CLICK TestBagFooter_PAD1:LeftButton", "Cross stays the game's")

	-- 2.
	GameTooltip:SetOwner(UIParent)
	GameTooltip:Show() -- (the item's tooltip, as the pointer landed)
	Triangle()
	check(Menu.IsOpen(), "{top} opens the list")
	-- (The item tooltip drew over the list, the author's screenshot 16 Dec: it goes while the list is open,
	-- also when the cell's own update shows it again with its comparison.)
	check(not GameTooltip:IsShown(), "the item tooltip goes as the list opens")
	GameTooltip:Show()
	GameTooltip_ShowCompareItem(GameTooltip)
	check(not GameTooltip:IsShown(), "and again when the cell's update shows it")
	check(not GameTooltip.shoppingTooltips[1].shown, "its comparison too")
	equal(Rows(), "quickbind inspect share destroy", "a sword: Quick Bind, Inspect, Share in Chat, Destroy Item")
	equal(MOCK.footer and MOCK.footer.PAD4, nil, "the game's More Actions didn't open")
	contains(ns.LogText(), "bag item menu: open on Venomstrike", "on the item pointed at")

	-- 3.
	check(On("PAD4") ~= OURS, "{top} is the game's again while the list is open")
	equal(On("PADDDOWN"), "CLICK FamiliarPadBagMenu:down", "the D-pad is the list's")
	equal(On("PAD1"), "CLICK FamiliarPadBagMenu:LeftButton", "and Cross")

	-- 5. Inspect
	MOCK.Pad("PADDDOWN")
	equal(Menu.State().rows[Menu.State().at].kind, "inspect", "Down: Inspect")
	MOCK.Pad("PAD1")
	local model = Menu.Model()
	check(model:IsShown(), "Inspect: FamiliarPad's model beside the list")
	check(model.triedOn and model.triedOn:find("item:" .. SWORD), "wearing the sword")
	equal(#MOCK.dressed, 0, "the game's Dressing Room never opened")
	MOCK.Pad("PAD2")
	check(not model:IsShown() and Menu.IsOpen(), "Circle: the model goes, the list stays")

	-- 3. The game's menu takes the controller: the list goes.
	local more = MOCK.guard.Own(CreateFrame("Frame", nil, UIParent))
	Take(more)
	manager:AddBindingSet(MOCK.KeySet("MoreActionsMenu", {}))
	MOCK.Flush()
	check(not Menu.IsOpen(), "the game's More Actions came up: the list went")
	Drop(more)
	fcm:FocusFrame(bag)
	manager:AddBindingSet(footer)

	-- 4.
	Triangle()
	check(Menu.IsOpen(), "open again")
	MOCK.Pad("PAD2")
	check(not Menu.IsOpen(), "Circle closes it")
	equal(MOCK.navButton, Cell(2), "the pointer is where it was")
	check(bag:IsShown(), "the bag stays open")
	equal(On("PAD4"), OURS, "{top} FamiliarPad's again")

	-- 5. Split Stack, on the bread (6 of them).
	local split
	C_Container.SplitContainerItem = function(b, s, n) split = { b, s, n } end
	Point(1)
	Triangle()
	equal(Rows(), "quickbind split share destroy", "bread: Quick Bind, Split Stack, Share in Chat, Destroy Item")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	equal(Menu.State().amount, 3, "Split Stack: half to start")
	MOCK.Pad("PADDRIGHT")
	equal(Menu.State().amount, 4, "Right: one more")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PADDRIGHT")
	equal(Menu.State().amount, 5, "never all of them")
	MOCK.Pad("PAD1")
	equal(split and split[3], 5, "Cross splits 5 off")
	check(not Menu.IsOpen(), "and the list goes, the new stack in hand")
	C_Container.SplitContainerItem = nil

	-- 5. Quick Bind
	Point(1)
	Triangle()
	MOCK.Pad("PAD1")
	check(UI.QuickBind.IsOpen(), "Quick Bind opens")
	contains(ns.LogText(), "quick bind: open with Conjured Sourdough in hand", "with the item in hand")
	check(bag:IsShown(), "the bag stays open under it")
	UI.QuickBind.Leave()

	-- 5. Share in Chat and Destroy
	Point(2)
	Triangle()
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	check(UI.Chat.Frame() and UI.Chat.Frame():IsShown(), "Share in Chat: FamiliarPad's keyboard")
	check(UI.Chat.State().text:find("Venomstrike"), "with the link in it")
	UI.Chat.Close()
	local deleted
	C_Item.GetItemGUID = function() return "Item-1-2" end
	C_Item.ConfirmDeleteItem = function(guid) deleted = guid end
	local hadLocation = ItemLocation
	ItemLocation = ItemLocation or { CreateFromBagAndSlot = function() return { IsValid = function() return true end } end }
	Point(2)
	Triangle()
	MOCK.Pad("PADDUP")
	equal(Menu.State().rows[Menu.State().at].kind, "destroy", "Up from the top: Destroy Item, last")
	MOCK.Pad("PAD1")
	equal(deleted, "Item-1-2", "Destroy: the game's own box asks")
	C_Item.GetItemGUID, C_Item.ConfirmDeleteItem, ItemLocation = nil, nil, hadLocation

	-- 5. Feed Pet: a hunter's pet food, through the secure button.
	local wasClass = MOCK.class
	MOCK.class = "HUNTER"
	local usable, eats = C_Spell.IsSpellUsable, C_PetInfo
	C_Spell.IsSpellUsable = function(id) return id == 6991 end
	C_PetInfo = { CanPetEatItem = function(id) return id == BREAD end }
	Point(1)
	Triangle()
	equal(Rows(), "quickbind feed split share destroy", "a hunter's bread: Feed Pet after Quick Bind")
	MOCK.Pad("PADDDOWN")
	local keys = _G.FamiliarPadBagMenu
	equal(keys:GetAttribute("type1"), "spell", "on Feed Pet, Cross casts")
	equal(keys:GetAttribute("spell"), 6991, "the game's Feed Pet")
	equal(keys:GetAttribute("target-slot"), 1, "on that item")
	MOCK.Pad("PADDDOWN")
	equal(keys:GetAttribute("type1"), nil, "on another row, Cross casts nothing")
	MOCK.Pad("PAD2")
	C_Spell.IsSpellUsable, C_PetInfo, MOCK.class = usable, eats, wasClass

	-- 6.
	Point(2)
	MOCK.Fire("MERCHANT_SHOW")
	MOCK.Flush()
	ns.UI.GameBind.Refresh()
	check(On("PAD4") ~= OURS, "at a vendor: the game's")
	MOCK.Fire("MERCHANT_CLOSED")
	MOCK.Flush()
	ns.UI.GameBind.Refresh()
	equal(On("PAD4"), OURS, "vendor gone: FamiliarPad's")
	ns.db.bagItemMenu = false
	ns.UI.GameBind.Refresh()
	check(On("PAD4") ~= OURS, "the switch Off: the game's")
	ns.db.bagItemMenu = true
	MOCK.loadedAddOns.BagPad = true
	ns.UI.GameBind.Refresh()
	check(On("PAD4") ~= OURS, "BagPad on: its own item menu has it")
	MOCK.loadedAddOns.BagPad = nil
	MOCK.navButton = CreateFrame("Button", nil, UIParent)
	manager:AddBindingSet(footer)
	check(On("PAD4") ~= OURS, "on anything but an item: the game's")
	Point(2)
	MOCK.EnterCombat()
	check(On("PAD4") ~= OURS, "a fight: the game's at once")
	MOCK.LeaveCombat()
	equal(On("PAD4"), OURS, "after it: FamiliarPad's")

	-- 7.
	Point(3)
	Triangle()
	-- Compact (the author, 12 Dec 8:20 AM): the item in the band, no bag and slot line, rows 28 tall.
	local menu = Menu.Frame()
	check(menu.sub == nil and menu.title == nil, "compact: no More title, no bag and slot line")
	check(menu.name:GetText() ~= nil and menu.name:GetText() ~= "", "compact: the item's name in the band")
	equal(menu:GetWidth(), 256, "compact: 256 wide")
	check(menu:GetHeight() >= menu.base, "compact: tall enough for its rows and one row of prompts")
	check(menu.base <= 30 + 4 + #Menu.State().rows * 28 + 4 + 26 + 10, "compact: rows 28 tall, prompts 26")
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(Menu.Frame()))) do
			check(false, ("the item menu at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	MOCK.Pad("PAD2")
	bag:UnfocusGamepad()
	ToggleAllBags()

	-- 8. The character panel (the author, 12 Dec 8:34 AM): {top} on a worn item with a Use opens the same list,
	-- Quick Bind and Share in Chat; on a worn item with no Use, and in the character view, the game's.
	local TRINKET, RING = 999302, 999303
	MOCK.cached[TRINKET], MOCK.cached[RING] = "Rune of Duty", "Plain Band"
	local worn = { [13] = TRINKET, [11] = RING }
	local wasID, wasLink, wasSpell, wasUsable = GetInventoryItemID, GetInventoryItemLink, C_Item.GetItemSpell, C_Item.IsUsableItem
	GetInventoryItemID = function(_, slot) return worn[slot] end
	GetInventoryItemLink = function(_, slot) return worn[slot] and MOCK.Link(worn[slot], MOCK.cached[worn[slot]]) end
	C_Item.GetItemSpell = function(id) if id == TRINKET then return "Duty", 1 end end
	C_Item.IsUsableItem = function(id) return id == TRINKET end
	local hadPanel, hadDoll = rawget(_G, "CharacterFrame"), rawget(_G, "PaperDollFrame")
	CharacterFrame = CreateFrame("Frame", nil, UIParent)
	CharacterFrame:SetSize(400, 500)
	CharacterFrame:SetPoint("CENTER")
	PaperDollFrame = { CharacterViewerFooter = { isShown = false } }
	local function Slot(id)
		local button = CreateFrame("Button", nil, CharacterFrame)
		button:SetSize(37, 37)
		button:SetPoint("TOPLEFT", 20, -60)
		button:SetID(id)
		button.buttonContext = "ButtonContext_PaperDollItemSlotButton"
		return button
	end
	local trinket, ring = Slot(13), Slot(11)
	Take(CharacterFrame)
	MOCK.navButton = trinket
	manager:AddBindingSet(footer)
	equal(On("PAD4"), OURS, "character panel, a trinket with a Use: FamiliarPad's")
	MOCK.navButton = ring
	manager:AddBindingSet(footer)
	check(On("PAD4") ~= OURS, "a worn item with no Use: the game's")
	MOCK.navButton = trinket
	PaperDollFrame.CharacterViewerFooter.isShown = true
	manager:AddBindingSet(footer)
	check(On("PAD4") ~= OURS, "the character view: the game's (Reset View)")
	PaperDollFrame.CharacterViewerFooter.isShown = false
	manager:AddBindingSet(footer)
	Triangle()
	check(Menu.IsOpen(), "{top} on the trinket opens the list")
	equal(Rows(), "quickbind share", "a worn trinket: Quick Bind, Share in Chat")
	equal(Menu.Frame().name:GetText(), "Rune of Duty", "its name in the band")
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(Menu.Frame()))) do
			check(false, ("the item menu on a worn item at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	manager:AddBindingSet(footer)
	check(Menu.IsOpen(), "the footer binding itself again leaves it open")
	Take(more) -- (the game's More Actions took the controller)
	manager:AddBindingSet(footer)
	check(not Menu.IsOpen(), "another window with the controller: closed")
	Drop(more)
	fcm:FocusFrame(CharacterFrame)
	manager:AddBindingSet(footer)
	Triangle()
	worn[13] = nil
	MOCK.Fire("PLAYER_EQUIPMENT_CHANGED", 13, true)
	check(not Menu.IsOpen(), "the trinket taken off: closed")
	worn[13] = TRINKET
	manager:AddBindingSet(footer)
	Triangle()
	MOCK.Pad("PAD1")
	MOCK.Flush()
	check(not Menu.IsOpen() and UI.QuickBind.IsOpen(), "Quick Bind: open with the trinket in hand")
	contains(ns.LogText(), "bag item menu: quickbind", "from the list")
	UI.QuickBind.Leave()
	CharacterFrame:Hide()
	manager:AddBindingSet(footer)
	check(On("PAD4") ~= OURS, "the panel closed: the game's")
	GetInventoryItemID, GetInventoryItemLink, C_Item.GetItemSpell, C_Item.IsUsableItem = wasID, wasLink, wasSpell, wasUsable
	CharacterFrame, PaperDollFrame = hadPanel, hadDoll
	manager:RemoveSet(footer)
	GamepadSharedUtility, GamepadMode, SmartNavigation = nil, nil, nil
end
