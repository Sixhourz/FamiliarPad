-- Bags: one row per item (stacks in several bags add up), in groups; the D-pad moves, LB / RB
-- jump groups, LT / RT change tab; A goes on to the secure button pointed at the row (and
-- never in a fight); X marks junk; Y opens the item menu; Menu sorts. The game's bag key opens
-- Padline's bags. At a vendor: Sell tab with junk first, X Sell Junk, Y Repair All, A twice
-- for anything that isn't junk, Buy and Buyback tabs.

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
	-- (These are the game's own shoulders: Padline's Targeting off. On: tests/test_targeting.lua.)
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

	-- The game's bag key opens Padline's bags instead.
	ToggleAllBags()
	local frame = Bags.Frame()
	check(frame and frame:IsShown(), "the game's bag key opens Padline's bags")
	check(not MOCK.gameBagsOpen, "and the game's own bags close again")
	local state = Bags.State()
	local first = state.entries[state.at]
	check(first.row and first.row.group == "Gear", "the first item is selected, not a header")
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
	-- (The game places them again by itself, a held Shift say: Padline's placing follows.)
	TooltipComparisonManager:AnchorShoppingTooltips(true, true)
	Beside(equipped, "TOPRIGHT", GameTooltip, "TOPLEFT", "the game draws it again: still in its place")
	MOCK.equippedTwo, MOCK.tooltipWidth = nil, nil
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", -180, 0)
	MOCK.ResolveLayout()
	Bags.Refresh()
	Beside(equipped, "TOPLEFT", GameTooltip, "TOPRIGHT", "(back to the right)")
	check(not second:IsShown(), "(one equipped item again)")

	-- Moving.
	MOCK.Pad("PADDDOWN")
	local second = state.entries[state.at]
	check(second.row and second.row ~= first.row, "D-pad down: the next item")
	MOCK.Pad("PADRSHOULDER")
	equal(state.entries[state.at].row.group, "Use", "RB jumps to the first item of the next group")
	MOCK.Pad("PADLSHOULDER")
	equal(state.entries[state.at].row.group, "Gear", "LB jumps back")
	MOCK.Pad("PADRTRIGGER")
	equal(state.tab, 2, "RT: the next tab")
	for _, entry in ipairs(state.entries) do
		check(entry.header or entry.row.group == "Gear", "the Gear tab shows only gear")
	end
	MOCK.Pad("PADLTRIGGER")

	-- A uses the item through the secure button; not in a fight.
	MOCK.Pad("PADRSHOULDER")
	local hearth = state.entries[state.at].row
	equal(hearth.name, "Conjured Sourdough", "Use group, by name")
	local use = _G.PadlineBagUse
	equal(use:GetAttribute("item1"), hearth.slots[1][1] .. " " .. hearth.slots[1][2], "the secure button points at the row's slot")
	check(not frame.gamePadButton, "out of a fight the window doesn't catch the pad: its keys are bindings")
	equal(MOCK.BindingOf("PADDDOWN").target, "PadlineBagUse", "the D-pad is bound to the bag button too")
	MOCK.fired = {}
	local at = state.at
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDUP")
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

	-- X marks junk; Y opens the item menu; Menu sorts.
	local selected = state.entries[state.at].row
	MOCK.Pad("PAD3")
	check(ns.db.bags.junk[selected.itemID], "X marks it as junk")
	equal(state.entries[state.at].row.itemID, selected.itemID, "the selection stays on it in its new group")
	equal(state.entries[state.at].row.group, "Junk", "now in Junk")
	MOCK.Pad("PAD3")
	check(not ns.db.bags.junk[selected.itemID], "X again takes the mark off")
	MOCK.Pad("PAD4")
	check(frame.menu:IsShown(), "Y opens the item menu")
	MOCK.Pad("PAD1")
	equal(#MOCK.dressed, 1, "Inspect shows it in the dressing room")
	MOCK.Pad("PAD4")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	check(ns.char.rings.items and #ns.char.rings.items.slices == 1, "Put in Ring adds it to the Items ring")
	-- Bind, as the game's bag menu: the item waits for a button, Padline's bar lights up, and
	-- the button pressed (LT held: its LT layer) gets it as its In Combat action.
	local bindRow = state.entries[state.at].row
	MOCK.Pad("PAD4")
	for _ = 1, 3 do MOCK.Pad("PADDDOWN") end
	MOCK.Pad("PAD1")
	check(Bags.Binding() == bindRow, "Bind: the item waits for a button")
	check(not frame.menu:IsShown(), "the menu closes")
	check(UI.Bar.root:GetFrameStrata() == "DIALOG", "Padline's bar lights up, as for the spellbook's Bind")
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
	MOCK.Pad("PAD1")
	equal(#MOCK.deleted, 1, "Destroy picked: it is destroyed")
	MOCK.Pad("PADFORWARD")
	check(MOCK.sorted, "Menu sorts with the game's own bag sort")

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

	-- At a vendor.
	MOCK.repairCost = 3500
	MOCK.vendorPrices[1] = 25
	MOCK.OpenVendor(1234, "Vendor", { MOCK.Link(HELM, "Raider's Helm") })
	check(frame:IsShown(), "a vendor opens the bags")
	equal(MerchantFrame:GetAlpha(), 0, "the game's vendor window steps aside")
	equal(MerchantFrame.navIgnored, true, "and the game's controller pointer is told to leave it alone")
	equal(state.entries[1].header, "Junk", "Sell: junk on top")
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
	MOCK.Pad("PAD1")
	equal(MOCK.bought[1][1], 1, "A buys one")
	MOCK.Pad("PADRTRIGGER")
	equal(#state.entries, 2, "Buyback: what was sold")
	MOCK.Pad("PAD1")
	equal(#MOCK.buyback, 1, "A buys it back")
	MOCK.ResolveLayout()
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
		check(false, "vendor: " .. problem.text)
	end
	MOCK.Pad("PAD2")
	check(not frame:IsShown(), "B closes")
	equal(MerchantFrame:GetAlpha(), 1, "and the game's vendor window is back")
	equal(MerchantFrame.navIgnored, nil, "with the pointer's mark taken off")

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
	for _, line in ipairs(Bags.Frame().lines) do
		if line:IsShown() and line.entry and line.entry.row and line.entry.row.itemID == HEARTH then
			hearth = line
		end
	end
	check(hearth ~= nil, "the Hearthstone has a row")
	if hearth then
		check(hearth.cooldown:IsShown(), "an item on cooldown has the swipe over its picture")
		contains(hearth.cells[3]:GetText() or "", "29 min", "and the time left in its row")
		MOCK.itemCooldowns[HEARTH] = nil
		Bags.Cooldowns()
		check(not hearth.cooldown:IsShown(), "and neither once it is ready")
		lacks(hearth.cells[3]:GetText() or "", "min", "the row's note is its own again")
	end
end
