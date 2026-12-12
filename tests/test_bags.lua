-- Bags (promises at the top of UI/Bags.lua): a grid, 8 a row, one cell per item (stacks in
-- several bags add up), in groups, then the free slots (All); the D-pad moves four ways and never
-- onto an empty cell, LB / RB jump groups, LT / RT change tab; A goes on to the secure button
-- pointed at the item (and never in a fight); X marks junk; Y opens the item menu; R3 sorts;
-- Options closes and Circle is Back; each mark is named on the line above the grid.
-- The game's bag key opens FamiliarPad's bags. At a vendor: Sell is the grid with junk first, X
-- Sell Junk, Y Repair All, A twice for anything that isn't junk; Buy and Buyback are lists.
-- Where they open: Position (Left, Middle, Right, Bottom Right, Edit Mode's place) and Size,
-- whole on the screen at every size; the bags are a piece of Edit Mode.

local BREAD, SWORD, HELM, FANG, PELT, HEARTH, SCROLL = 8075, 6469, 3392, 3300, 4865, 6948, 1712

function BeforeLoad()
	MOCK.geometry = true
	local items = {
		[BREAD] = { "Conjured Sourdough", { "Consumable", "Food & Drink", "", 0, 5 }, 1, 2 },
		[SWORD] = { "Venomstrike of the Longest Name Possible", { "Weapon", "Sword", "INVTYPE_WEAPON", 2, 7 }, 3, 10200 },
		[HELM] = { "Raider's Helm", { "Armor", "Mail", "INVTYPE_HEAD", 4, 3 }, 2, 1400 },
		[FANG] = { "Broken Fang", { "Junk", "Junk", "", 15, 0 }, 0, 9 },
		[PELT] = { "Ruined Pelt", { "Trade Goods", "Leather", "", 7, 6 }, 1, 40 },
		[HEARTH] = { "Hearthstone", { "Miscellaneous", "Junk", "", 15, 0 }, 1, 0 },
		[SCROLL] = { "Scroll of Strength II", { "Consumable", "Scroll", "", 0, 4 }, 1, 25 },
	}
	for itemID, item in pairs(items) do
		MOCK.cached[itemID] = item[1]
		MOCK.itemTypes[itemID] = item[2]
		MOCK.qualities[itemID] = item[3]
		MOCK.sellPrices[itemID] = item[4]
	end
	local L = MOCK.Link
	MOCK.bagLinks[0] = { L(HEARTH, "Hearthstone"), L(BREAD, "Conjured Sourdough"), L(SWORD, items[SWORD][1]), false }
	MOCK.bagLinks[1] = { L(BREAD, "Conjured Sourdough"), L(FANG, "Broken Fang"), L(HELM, "Raider's Helm"), false, false, false }
	MOCK.bagLinks[2] = { L(PELT, "Ruined Pelt"), L(SCROLL, "Scroll of Strength II") }
	MOCK.stacks["0:2"], MOCK.stacks["1:1"], MOCK.stacks["1:2"] = 8, 4, 4
	MOCK.newSlots["0:3"] = true
	MOCK.money = 124510
end

function Run(ns)
	-- (These are the game's own shoulders: FamiliarPad's Targeting off. On: tests/test_targeting.lua.)
	ns.SetOwnTargeting(false)
	local UI = ns.UI
	local Bags = UI.Bags

	-- Rows.
	local rows = ns.BagItems()
	local byName = {}
	for _, row in ipairs(rows) do byName[row.name] = row end
	equal(byName["Conjured Sourdough"].count, 12, "stacks in two bags add up to one row of 12")
	equal(#byName["Conjured Sourdough"].slots, 2, "and the row knows both slots")
	equal(byName["Raider's Helm"].group, "Gear", "armour is Gear")
	equal(byName["Hearthstone"].group, "Use", "the Hearthstone is Use")
	equal(byName["Ruined Pelt"].group, "Trade", "trade goods are Trade")
	equal(byName["Broken Fang"].group, "Junk", "grey items are Junk")
	check(byName[MOCK.cached[SWORD]].new, "the game's new mark shows")
	equal(rows[1].group, "Gear", "Gear comes first")
	equal(rows[#rows].group, "Junk", "and Junk last")

	-- The game's bag key opens FamiliarPad's bags instead.
	ToggleAllBags()
	local frame = Bags.Frame()
	check(frame and frame:IsShown(), "the game's bag key opens FamiliarPad's bags")
	check(not MOCK.gameBagsOpen, "and the game's own bags close again")
	local state = Bags.State()
	local first = state.entries[state.at]
	check(first.row and first.row.group == "Gear", "the first item is selected")
	equal(GameTooltip.itemID, first.row.itemID, "the game's tooltip shows the selected item")
	check(MOCK.compared > 0, "with Currently Equipped beside gear")
	check(GameTooltip.points[1][2] == frame, "beside the window")
	-- The item's tooltip and Currently Equipped sit in a line, never on each other or the list.
	-- (Seen stacked in the game, 8 Dec: the game's own placing put one on the other.)
	MOCK.ResolveLayout()
	local equipped, second = GameTooltip.shoppingTooltips[1], GameTooltip.shoppingTooltips[2]
	local function Beside(tip, point, other, otherPoint, message)
		local at = tip.points[1]
		check(#tip.points == 1 and at[1] == point and at[2] == other and at[3] == otherPoint,
			("%s (%s to %s of %s)"):format(message, tostring(at[1]), tostring(at[3]), tostring(at[2] and at[2].name or at[2])))
	end
	local room = UIParent:GetWidth() - frame:GetRight() - 8
	check(room >= 600, ("(room for two tooltips on the right here: %d)"):format(room))
	check(equipped:IsShown(), "Currently Equipped shows")
	Beside(GameTooltip, "TOPLEFT", frame, "TOPRIGHT", "room on the right: the item's tooltip is right of the bags")
	Beside(equipped, "TOPLEFT", GameTooltip, "TOPRIGHT", "and Currently Equipped right of that, not on it")
	-- (Two equipped, a ring or a trinket: three in a line.)
	MOCK.equippedTwo = true
	MOCK.tooltipWidth = 200
	Bags.Refresh()
	Beside(second, "TOPLEFT", equipped, "TOPRIGHT", "a second equipped item goes right of the first")
	-- No room on the right (the bags near the screen's right edge): the whole line goes left.
	frame:ClearAllPoints()
	frame:SetPoint("RIGHT", UIParent, "RIGHT", -100, 0)
	MOCK.ResolveLayout()
	Bags.Refresh()
	Beside(GameTooltip, "TOPRIGHT", frame, "TOPLEFT", "no room on the right: the item's tooltip is left of the bags")
	Beside(equipped, "TOPRIGHT", GameTooltip, "TOPLEFT", "Currently Equipped left of that")
	Beside(second, "TOPRIGHT", equipped, "TOPLEFT", "and the second left of that")
	-- (The game places them again by itself, a held Shift say: FamiliarPad's placing follows.)
	TooltipComparisonManager:AnchorShoppingTooltips(true, true)
	Beside(equipped, "TOPRIGHT", GameTooltip, "TOPLEFT", "the game draws it again: still in its place")
	MOCK.equippedTwo, MOCK.tooltipWidth = nil, nil
	Bags.Place()
	MOCK.ResolveLayout()
	Bags.Refresh()
	Beside(equipped, "TOPLEFT", GameTooltip, "TOPRIGHT", "(back to the right)")
	check(not second:IsShown(), "(one equipped item again)")

	-- The grid: 8 a row, the items in group order, then the free slots as empty cells.
	local cells = frame.cells
	equal(cells[1].entry, state.entries[1], "the first cell is the first item")
	local _, y1 = cells[1]:GetCenter()
	local _, y8 = cells[8]:GetCenter()
	local _, y9 = cells[9]:GetCenter()
	check(y1 == y8 and y9 < y1, "8 a row")
	local count = #state.entries
	equal(count, 7, "seven items (the bread's two stacks are one cell)")
	local free = 0
	for _, bag in ipairs(ns.BagSpace()) do free = free + bag.free end
	check(free > 0, "(some free slots here)")
	for index = count + 1, count + free do
		check(cells[index]:IsShown() and cells[index].entry == nil, "a free slot is an empty cell: " .. index)
	end
	check(not cells[count + free + 1]:IsShown(), "and nothing after them")
	local function CellOf(name)
		for _, cell in ipairs(cells) do
			if cell.entry and cell.entry.row.name == name then return cell end
		end
	end
	equal(CellOf("Conjured Sourdough").count:GetText(), 12, "how many, on the cell")
	equal(CellOf("Raider's Helm").count:GetText(), "", "nothing for one")
	check(CellOf(MOCK.cached[SWORD]).new:IsShown(), "the new mark")
	check(not CellOf("Raider's Helm").new:IsShown(), "only on new items")
	local fang = CellOf("Broken Fang")
	check(fang.junk:IsShown() and fang.icon.desaturated, "junk: the coin and a grey picture")
	check(cells[state.at].selected:IsShown(), "the selected cell has the gold edge")
	contains(frame.group:GetText(), "Gear", "the line above the grid names the group, in sentence case")
	contains(frame.where:GetText(), first.row.name, "and the item")

	-- Moving.
	MOCK.Pad("PADDRIGHT")
	local second = state.entries[state.at]
	check(second.row and second.row ~= first.row and state.at == 2, "D-pad right: the next item")
	MOCK.Pad("PADDLEFT")
	equal(state.at, 1, "D-pad left: back")
	MOCK.Pad("PADDLEFT")
	equal(state.at, 1, "nothing left of the first column")
	MOCK.Pad("PADDDOWN")
	equal(state.at, 1, "nothing under it (the row below is free slots): it stays")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PADRSHOULDER")
	equal(state.entries[state.at].row.group, "Use", "RB jumps to the first item of the next group")
	MOCK.Pad("PADLSHOULDER")
	equal(state.entries[state.at].row.group, "Gear", "LB jumps back")
	MOCK.Pad("PADRTRIGGER")
	equal(state.tab, 2, "RT: the next tab")
	for _, entry in ipairs(state.entries) do
		check(entry.row.group == "Gear", "the Gear tab shows only gear")
	end
	check(not cells[#state.entries + 1]:IsShown(), "and no empty cells on a tab")
	MOCK.Pad("PADLTRIGGER")

	-- A uses the item through the secure button; not in a fight.
	MOCK.Pad("PADRSHOULDER")
	local hearth = state.entries[state.at].row
	equal(hearth.name, "Conjured Sourdough", "Use group, by name")
	local use = _G.FamiliarPadBagUse
	equal(use:GetAttribute("item1"), hearth.slots[1][1] .. " " .. hearth.slots[1][2], "the secure button points at the row's slot")
	check(not frame.gamePadButton, "out of a fight the window doesn't catch the pad: its keys are bindings")
	equal(MOCK.BindingOf("PADDDOWN").target, "FamiliarPadBagUse", "the D-pad is bound to the bag button too")
	MOCK.fired = {}
	local at = state.at
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PADDLEFT")
	equal(#MOCK.fired, 0, "moving uses nothing: only A's press finds the button's action")
	equal(state.at, at, "the D-pad still moves through the bindings")
	MOCK.Pad("PAD1")
	equal(MOCK.fired[1], "item:" .. use:GetAttribute("item1"), "A's binding clicks the secure button, which uses it")
	-- A fight closes the bags before the lockdown, so the pad is the player's at once; in one
	-- they don't open (the game's own bags do).
	MOCK.EnterCombat()
	check(not frame:IsShown(), "a fight closes the bags")
	equal(MOCK.BindingOf("PAD1"), nil, "and gives A back to the game before the lockdown")
	equal(Bags.Open(), false, "they don't open in a fight")
	check(not frame:IsShown(), "still shut")
	MOCK.LeaveCombat()
	Bags.Open()
	state.at = at
	ns.UI.Bags.Refresh()
	check(MOCK.BindingOf("PAD1") ~= nil, "after the fight they open again, with A")

	-- X marks junk; Y opens the item menu; R3 sorts.
	local selected = state.entries[state.at].row
	MOCK.Pad("PAD3")
	check(ns.db.bags.junk[selected.itemID], "X marks it as junk")
	equal(state.entries[state.at].row.itemID, selected.itemID, "the selection stays on it in its new group")
	equal(state.entries[state.at].row.group, "Junk", "now in Junk")
	MOCK.Pad("PAD3")
	check(not ns.db.bags.junk[selected.itemID], "X again takes the mark off")
	MOCK.Pad("PAD4")
	check(frame.menu:IsShown(), "Y opens the item menu")
	MOCK.fired = {}
	MOCK.Pad("PAD1")
	equal(#MOCK.dressed, 1, "Inspect shows it in the dressing room")
	equal(#MOCK.fired, 0, "and the Cross that chose it uses nothing (the author saw Inspect equip the item, 10 Dec)")
	MOCK.Pad("PAD4")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	check(ns.char.rings.items and #ns.char.rings.items.slices == 1, "Put in Ring adds it to the Items ring")
	-- Bind, as the game's bag menu: the item waits for a button, FamiliarPad's bar lights up, and
	-- the button pressed (LT held: its LT layer) gets it as its In Combat action.
	local bindRow = state.entries[state.at].row
	MOCK.Pad("PAD4")
	for _ = 1, 3 do MOCK.Pad("PADDDOWN") end
	MOCK.Pad("PAD1")
	check(Bags.Binding() == bindRow, "Bind: the item waits for a button")
	check(not frame.menu:IsShown(), "the menu closes")
	check(UI.Bar.root:GetFrameStrata() == "DIALOG", "FamiliarPad's bar lights up, as for the spellbook's Bind")
	MOCK.Pad("PADFORWARD")
	check(Bags.Binding() == nil, "Menu cancels")
	MOCK.Pad("PAD4")
	for _ = 1, 3 do MOCK.Pad("PADDDOWN") end
	MOCK.Pad("PAD1")
	MOCK.Triggers(true, false)
	MOCK.Pad("PAD3")
	MOCK.Triggers(false, false)
	local bound = ns.GetBind("LT", "left")
	check(bound and bound.combat and bound.combat.kind == "item" and bound.combat.id == bindRow.itemID,
		"LT held + X: LT + X gets the item")
	check(Bags.Binding() == nil and UI.Bar.root:GetFrameStrata() == "MEDIUM", "and the bar goes back")
	check(not ns.db.bags.junk[bindRow.itemID], "the X press only bound it")
	MOCK.Pad("PAD4")
	for _ = 1, 4 do MOCK.Pad("PADDDOWN") end
	MOCK.Pad("PAD1")
	check(frame.menu:IsShown(), "Destroy Item asks first")
	MOCK.Pad("PAD1")
	equal(#MOCK.deleted, 0, "Keep It is picked first, so A twice keeps it")
	MOCK.Pad("PAD4")
	for _ = 1, 4 do MOCK.Pad("PADDDOWN") end
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDUP")
	MOCK.fired = {}
	MOCK.Pad("PAD1")
	equal(#MOCK.deleted, 1, "Destroy picked: it is destroyed")
	equal(#MOCK.fired, 0, "and nothing is used by that Cross")
	MOCK.Pad("PADRSTICK")
	check(MOCK.sorted, "R3 sorts with the game's own bag sort")
	-- Options and Circle mean the same in every piece (group 4 review): Options closes, Circle
	-- is Back, and Sort is off Options because it changes the order at once.
	local words = {}
	for _, text in ipairs(frame.hintTexts) do
		if text:IsShown() then
			words[#words + 1] = text:GetText() or ""
		end
	end
	words = table.concat(words, " | ")
	contains(words, "Close", "the prompt line: Options Close")
	contains(words, "Back", "Circle Back")
	contains(words, "Sort", "and R3 Sort")
	-- Link in Chat: into FamiliarPad's own chat keyboard, never the game's edit box (the game blocked
	-- that from FamiliarPad's code and its controller code stayed tainted: the author, 10 Dec).
	local linked = state.entries[state.at].row
	local opened = 0
	local was = ChatFrameUtil
	ChatFrameUtil = { OpenChat = function() opened = opened + 1 end, InsertLink = function() opened = opened + 1 end,
		GetActiveWindow = function() return nil end }
	MOCK.Pad("PAD4")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	equal(opened, 0, "Link in Chat calls none of the game's chat code")
	check(not frame:IsShown(), "it closes the bags")
	check(ns.UI.Chat.Frame() and ns.UI.Chat.Frame():IsShown(), "and opens FamiliarPad's chat keyboard")
	contains(ns.UI.Chat.State().text, linked.link, "with the item's link in it")
	ChatFrameUtil = was
	ns.UI.Chat.Close()
	ns.UI.Chat.State().text = ""
	Bags.Open()
	MOCK.Pad("PAD4")
	check(frame.menu:IsShown(), "(the item menu is open)")
	MOCK.Pad("PADFORWARD")
	check(not frame:IsShown(), "Options in the item menu closes the bags")
	check(not frame.menu:IsShown(), "and the menu")
	Bags.Open()
	MOCK.Pad("PADFORWARD")
	check(not frame:IsShown(), "Options closes the bags")
	Bags.Open()
	-- While open, an item that leaves leaves an empty cell; nothing else moves (the author, 10 Dec).
	do
		local before, removed = {}, state.entries[2].row
		for index, entry in ipairs(state.entries) do before[index] = entry.row and entry.row.itemID end
		local saved = {}
		for bag, links in pairs(MOCK.bagLinks) do
			for slot, link in pairs(links) do
				if link and link:find("item:" .. removed.itemID .. ":", 1, true) then
					saved[#saved + 1] = { bag, slot, link }
					links[slot] = false
				end
			end
		end
		check(#saved > 0, "(an item taken out of the bags)")
		state.at = 3
		MOCK.Fire("BAG_UPDATE_DELAYED")
		check(state.entries[2] and state.entries[2].gone, "its cell stays, empty")
		for index, id in ipairs(before) do
			if index ~= 2 then
				equal(state.entries[index].row and state.entries[index].row.itemID, id, "cell " .. index .. " keeps its item")
			end
		end
		equal(state.at, 3, "focus stays on its cell")
		for _, each in ipairs(saved) do MOCK.bagLinks[each[1]][each[2]] = each[3] end
		Bags.Close()
		Bags.Open()
		check(not state.entries[2].gone, "opening again puts them in order")
	end
	-- Each mark is named in words on the line above the grid.
	for at, entry in ipairs(state.entries) do
		if entry.row and entry.row.group == "Junk" then
			state.at = at
			Bags.Refresh()
			contains(frame.where:GetText(), "· Junk", "the coin is named: Junk")
			break
		end
	end
	for at, entry in ipairs(state.entries) do
		if entry.row and entry.row.new then
			state.at = at
			Bags.Refresh()
			contains(frame.where:GetText(), "· New", "the blue dot is named: New")
			break
		end
	end
	check(cells[1].selected.IsShown, "(the focus ring answers IsShown)")

	-- Layout, at the three screens.
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = size
		frame:Hide()
		frame:Show()
		Bags.Refresh()
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
			check(false, ("bags %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		local off = UI.CheckOnScreen({ frame })
		check(#off == 0, ("bags on the screen at %dx%d: %s"):format(size[1], size[2], off[1] and off[1].text or ""))
	end
	MOCK.Pad("PAD2")
	check(not frame:IsShown(), "B closes")

	-- Every way the game toggles its bags opens FamiliarPad's (the author, 9 Dec: the backpack button,
	-- which FamiliarPad's own Open All Bags action clicks, opened the game's bags).
	local function NextFrame() MOCK.now = MOCK.now + 0.02 end
	NextFrame()
	ToggleBag(0)
	check(frame:IsShown() and not MOCK.gameBagsOpen, "the game's backpack button (ToggleBag) opens FamiliarPad's bags, not the game's")
	NextFrame()
	ToggleBag(0)
	check(not frame:IsShown() and not MOCK.gameBagsOpen, "and closes them again")
	NextFrame()
	ToggleBackpack()
	check(frame:IsShown() and not MOCK.gameBagsOpen, "ToggleBackpack, which calls ToggleBag itself: one toggle, not two")
	NextFrame()
	ToggleBackpack()
	check(not frame:IsShown(), "and closed by it")
	NextFrame()
	ToggleBag(-2)
	check(not frame:IsShown() and MOCK.gameBagsOpen, "the keyring is the game's own")
	CloseAllBags()
	NextFrame()

	-- At a vendor.
	MOCK.repairCost = 3500
	MOCK.vendorPrices[1] = 25
	MOCK.OpenVendor(1234, "Vendor", { MOCK.Link(HELM, "Raider's Helm") })
	check(frame:IsShown(), "a vendor opens the bags")
	-- (The game's vendor window opens the game's bags itself: merchantframe.lua.)
	OpenAllBags(MerchantFrame)
	check(not MOCK.gameBagsOpen, "the game's own bags, opened by its vendor window, close again (the author, 9 Dec: both showed)")
	ToggleAllBags()
	check(frame:IsShown() and not MOCK.gameBagsOpen, "the bag key at a vendor: FamiliarPad's vendor view stays, the game's bags stay shut")
	OpenAllBags(UIParent)
	check(MOCK.gameBagsOpen, "another window's bags (mail, the bank) are left to the game")
	CloseAllBags()
	equal(MerchantFrame:GetAlpha(), 0, "the game's vendor window steps aside")
	equal(MerchantFrame.navIgnored, true, "and the game's controller pointer is told to leave it alone")
	equal(state.entries[1].group, "Junk", "Sell: junk on top")
	check(frame.gridArea:IsShown() and not frame.listArea:IsShown(), "Sell is the grid")
	check(frame.cells[1].entry.row.name == "Broken Fang" and frame.cells[1]:GetAlpha() == 1, "junk first, bright")
	check(frame.cells[2]:GetAlpha() < 1, "everything else dimmed")
	contains(frame.where:GetText(), "Sells For", "the line above says what it sells for")
	contains(frame.sub:GetText(), "Sell Junk: 1 items", "the strip says what Sell Junk sells")
	local useWas = #MOCK.used
	MOCK.Pad("PADRSHOULDER")
	local keep = state.entries[state.at].row
	check(keep.group ~= "Junk", "RB: everything else")
	MOCK.Pad("PAD1")
	equal(#MOCK.used, useWas, "A once doesn't sell what isn't junk")
	MOCK.Pad("PAD1")
	equal(MOCK.sold[#MOCK.sold], keep.name, "A again sells it")
	MOCK.Pad("PAD3")
	equal(MOCK.sold[#MOCK.sold], "Broken Fang", "X: Sell Junk")
	MOCK.Pad("PAD4")
	equal(MOCK.repaired, 1, "Y: Repair All")
	MOCK.Pad("PADRTRIGGER")
	equal(state.entries[1].buy.name, "Raider's Helm", "Buy tab: the vendor's list")
	check(frame.listArea:IsShown() and not frame.gridArea:IsShown(), "Buy is a list")
	equal(frame.lines[1].cells[1]:GetText(), "Raider's Helm", "a row with its name")
	MOCK.Pad("PAD1")
	equal(MOCK.bought[1][1], 1, "A buys one")
	MOCK.Pad("PADRTRIGGER")
	equal(#state.entries, 2, "Buyback: what was sold")
	MOCK.Pad("PAD1")
	equal(#MOCK.buyback, 1, "A buys it back")
	-- (The most money there is and the widest prompt line: footer and prompt line never overlap.)
	local moneyWas = MOCK.money
	MOCK.money = 99999999999
	UI.Bags.Refresh()
	MOCK.ResolveLayout()
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
		check(false, "vendor, 9999999g: " .. problem.text)
	end
	do
		local foot, hints = frame.space:GetParent(), frame.hints
		check(foot:GetBottom() >= hints:GetTop() - 0.5, "the footer sits above the prompt line")
	end
	MOCK.money = moneyWas
	UI.Bags.Refresh()
	MOCK.ResolveLayout()
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
		check(false, "vendor: " .. problem.text)
	end
	local firedWas = #MOCK.fired
	MOCK.Pad("PAD2")
	check(not frame:IsShown(), "B closes")
	equal(MOCK.fired[firedWas + 1], "macro:" .. UI.Bags.VENDOR_CLOSE,
		"and leaves the vendor through its window's own close button, clicked as the game (not CloseMerchant from FamiliarPad's code)")
	equal(MOCK.vendorClosedBy, "the game's close button", "which closes the vendor")
	equal(MerchantFrame:GetAlpha(), 1, "and the game's vendor window is back")
	equal(MerchantFrame.navIgnored, nil, "with the pointer's mark taken off")
	-- (A fight hides the bags at a vendor: the vendor's window comes back, the vendor stays.)
	MOCK.OpenVendor(1234, "Vendor", { MOCK.Link(HELM, "Raider's Helm") })
	check(frame:IsShown() and MerchantFrame:GetAlpha() == 0, "a vendor again")
	MOCK.EnterCombat()
	check(not frame:IsShown() and MerchantFrame:GetAlpha() == 1, "a fight: the bags close and the game's vendor window is back")
	MOCK.LeaveCombat()
	CloseMerchant()

	-- Sell Junk on its own when a vendor opens.
	ns.db.bags.autoSell = true
	MOCK.bagLinks[1][2] = MOCK.Link(FANG, "Broken Fang")
	local soldWas = #MOCK.sold
	MOCK.OpenVendor(1234, "Vendor", {})
	equal(#MOCK.sold, soldWas + 1, "Sell Junk on its own sells junk as the vendor opens")

	-- Cooldowns (the author, 8 Dec: "Items in bags should show cooldowns"): the game's swipe over the
	-- item's picture and the time left in the row, counted down while the bag is open.
	MOCK.CloseVendor = MOCK.CloseVendor or function() MOCK.Fire("MERCHANT_CLOSED") end
	MOCK.CloseVendor()
	Bags.Close()
	MOCK.itemCooldowns[HEARTH] = { GetTime() - 60, 1800 }
	Bags.Open()
	local hearth
	for _, cell in ipairs(Bags.Frame().cells) do
		if cell:IsShown() and cell.entry and cell.entry.row.itemID == HEARTH then
			hearth = cell
		end
	end
	check(hearth ~= nil, "the Hearthstone has a cell")
	if hearth then
		check(hearth.cooldown:IsShown(), "an item on cooldown has the swipe over its picture")
		contains(hearth.time:GetText() or "", "29 min", "and the time left on it")
		MOCK.itemCooldowns[HEARTH] = nil
		Bags.Cooldowns()
		check(not hearth.cooldown:IsShown(), "and neither once it is ready")
		lacks(hearth.time:GetText() or "", "min", "the time is gone")
	end

	-- Where they open (Interface › Bags › Position), whole on the screen at every size; the
	-- tooltips on the side with room.
	local PRESETS = { "left", "middle", "right", "bottomright" }
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = size
		for _, where in ipairs(PRESETS) do
			Bags.SetPosition(where)
			frame:Hide()
			frame:Show()
			Bags.Refresh()
			MOCK.ResolveLayout()
			local off = UI.CheckOnScreen({ frame })
			check(#off == 0, ("%s at %dx%d: whole on the screen %s"):format(where, size[1], size[2], off[1] and off[1].text or ""))
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	local function Middle()
		MOCK.ResolveLayout()
		local x, y = frame:GetCenter()
		local scale = frame:GetScale()
		return x * scale - UIParent:GetWidth() / 2, y * scale - UIParent:GetHeight() / 2
	end
	Bags.SetPosition("left")
	frame:Hide() frame:Show() Bags.Refresh()
	check(Middle() < -200, "Left: left of the middle")
	Beside(GameTooltip, "TOPLEFT", frame, "TOPRIGHT", "at Left the tooltip opens right of the bags")
	Bags.SetPosition("right")
	frame:Hide() frame:Show() Bags.Refresh()
	check(Middle() > 200, "Right: right of the middle")
	Beside(GameTooltip, "TOPRIGHT", frame, "TOPLEFT", "at Right the tooltip opens left of the bags")
	Bags.SetPosition("bottomright")
	local _, low = Middle()
	check(low < 0, "Bottom Right: below the middle")
	-- (the author, 9 Dec: "What if the bag is on the bottom right? There's no room." The tooltip opens
	-- on the side with room, from the bags' top; the game keeps the tooltip itself on the screen.)
	frame:Hide() frame:Show() Bags.Refresh()
	Beside(GameTooltip, "TOPRIGHT", frame, "TOPLEFT", "at Bottom Right the tooltip opens left of the bags")
	ns.db.bags.at = { x = 2000, y = -2000 }
	Bags.SetPosition("edit")
	frame:Hide() frame:Show() Bags.Refresh()
	Beside(GameTooltip, "TOPRIGHT", frame, "TOPLEFT", "moved into the bottom right corner in Edit Mode: the tooltip opens left")
	ns.db.bags.at = { x = -2000, y = 2000 }
	Bags.Place()
	frame:Hide() frame:Show() Bags.Refresh()
	Beside(GameTooltip, "TOPLEFT", frame, "TOPRIGHT", "moved into the top left corner: the tooltip opens right")
	ns.db.bags.at = nil
	Bags.SetPosition("bottomright")
	-- (Size: bigger, never past what fits.)
	local small = select(1, Bags.Size())
	ns.db.bags.scale = 1.5
	Bags.Place()
	check(select(1, Bags.Size()) > small, "Size 150%: bigger")
	MOCK.uiParentSize = { 1280, 800 }
	Bags.Place()
	check(select(1, Bags.Size()) <= 1280 * 0.62 + 1, "but never past what leaves the tooltip room")
	MOCK.uiParentSize = { 1920, 1080 }
	ns.db.bags.scale = 1
	frame:Hide()

	-- In Edit Mode the bags are a piece: moved and saved, Position is Edit Mode's place.
	Bags.SetPosition("middle")
	local EM = UI.EditMode
	check(EM.Enter(), "Edit Mode opens")
	EM.Focus("bags")
	local piece = EM.State().at
	equal(piece and piece.id, "bags", "the bags are a piece")
	local w, h = Bags.Size()
	local box = EM.State().boxes[piece]
	MOCK.ResolveLayout()
	check(math.abs(box:GetWidth() - w) < 2 and math.abs(box:GetHeight() - h) < 2, "its box is the bags' size")
	MOCK.Pad("PAD1")
	EM.MoveBy(300, 0)
	MOCK.Pad("PAD1")
	equal(ns.db.bags.where, "edit", "moved: Position is Where Edit Mode puts it")
	EM.Leave()
	check(EM.State().unsaved, "leaving with a change asks first (the game's unsaved changes box)")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	check(not EM.IsOpen(), "Exit leaves")
	equal(ns.db.bags.where, "middle", "left without saving: Middle again")
	EM.Enter()
	EM.Focus("bags")
	MOCK.Pad("PAD1")
	EM.MoveBy(300, 0)
	MOCK.Pad("PAD1")
	local saved = ns.db.bags.at and ns.db.bags.at.x
	MOCK.Pad("PADFORWARD")
	MOCK.Pad("PAD1") -- (Options asks first: Save and Exit)
	equal(ns.db.bags.where, "edit", "saved: Where Edit Mode puts it")
	Bags.Open()
	check(math.abs(Middle() - saved) < 2, "they open there")
	Bags.Close()
	-- (Interface › Bags has the setting, and a way into Edit Mode on the bags.)
	UI.Open("Interface", "Bags")
	local page = UI.CurrentPage()
	equal(page.tab, "Bags", "Interface › Bags")
end
