-- The bag window: one row per item, big text, in groups (Gear, Use, Trade, Quest, Other, Junk).
-- The game's own tooltip shows beside the selected row, with Currently Equipped beside it.
--   D-pad up/down item · LB/RB next group · LT/RT tab · A Use or Equip · X Mark as Junk
--   Y Item Menu (Inspect, Link in Chat, Put in Ring, Bind, Destroy Item) · Menu Sort · B Close
-- At a vendor the same window has Sell, Buy and Buyback tabs: X Sell Junk, Y Repair All, and
-- anything that is not junk needs A twice to sell.
--
-- Using an item has to go through the game's secure code: out of a fight every pad key is bound
-- to PadlineBagUse (UI.PadKeys), a secure item button pointed at the selected row's first slot,
-- and only A's press finds its "type1". A fight closes the window and it doesn't open in one
-- (the game's own bags do): the pad stays the player's, and items are used from a ring.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local Bags = {}
UI.Bags = Bags

local W, H, ROW_H = 760, 600, 30
local TOP, TABS, HEAD, FOOT = 58, 34, 24, 30
local COLUMNS = { { "Item", 30 }, { "Count", 420 }, { "Note", 490 }, { "Sells For", 610 } }
local VENDOR_TABS = { "Sell", "Buy", "Buyback" }

local frame, use
local state = { tab = 1, vendorTab = 1, at = 1, offset = 0, entries = {}, armed = nil, menu = nil }

local function Money(copper)
	if not copper or copper <= 0 then
		return ""
	end
	if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then
		return C_CurrencyInfo.GetCoinTextureString(copper)
	end
	return GetCoinTextureString and GetCoinTextureString(copper) or tostring(copper)
end

local function Tabs()
	return ns.atVendor and VENDOR_TABS or ns.BAG_TABS
end

local function TabName()
	return Tabs()[ns.atVendor and state.vendorTab or state.tab]
end

local function VisibleRows()
	return math.floor((H - TOP - TABS - HEAD - FOOT - S.hints - 8) / ROW_H)
end

-- The list showing now: headers ({ header = name, count }) and rows ({ row = item }).
local function Build()
	local entries = {}
	local tab = TabName()
	if tab == "Buy" then
		for _, item in ipairs(ns.VendorItems()) do
			table.insert(entries, { buy = item })
		end
		return entries
	elseif tab == "Buyback" then
		for _, item in ipairs(ns.BuybackItems()) do
			table.insert(entries, { buyback = item })
		end
		return entries
	end
	local rows = ns.BagItems()
	local groups, order = {}, {}
	for _, row in ipairs(rows) do
		local group = row.group
		if tab == "Sell" then
			group = row.group == "Junk" and "Junk" or "Everything else"
		end
		if tab == "All" or tab == "Sell" or tab == row.group then
			if not groups[group] then
				groups[group] = {}
				table.insert(order, group)
			end
			table.insert(groups[group], row)
		end
	end
	if tab == "Sell" then
		table.sort(order, function(a) return a == "Junk" end)
	end
	for _, group in ipairs(order) do
		table.insert(entries, { header = group, count = #groups[group] })
		for _, row in ipairs(groups[group]) do
			table.insert(entries, { row = row })
		end
	end
	return entries
end

local function Selected()
	return state.entries[state.at]
end

local function Selectable(entry)
	return entry and not entry.header
end

-- The secure button follows the selected row (out of a fight only).
local function PointUse()
	if InCombatLockdown() then
		return
	end
	local entry = Selected()
	local row = entry and entry.row
	if row and not ns.atVendor then
		use:SetAttribute("type1", "item")
		use:SetAttribute("item1", row.slots[1][1] .. " " .. row.slots[1][2])
	else
		use:SetAttribute("type1", nil)
		use:SetAttribute("item1", nil)
	end
end

-- Where the item's tooltip and Currently Equipped go: in a line beside the bags, the item's
-- first, on the right if there is room for all of them there, else on the left. Never on each
-- other and never on the list.
-- (The game's own placing, TooltipComparisonManager:AnchorShoppingTooltips, can't do this for a
-- tooltip that hangs beside a window: left to itself it put Currently Equipped over the bags,
-- and given the bags as its anchor it put it on the item's tooltip. Both seen 8 Dec, 3440x1440.)
local function PlaceTooltips()
	if not (frame and frame:IsShown() and GameTooltip:IsShown() and GameTooltip:GetOwner() == frame) then
		return
	end
	local compared = {}
	for _, tip in ipairs(GameTooltip.shoppingTooltips or {}) do
		if tip:IsShown() then
			table.insert(compared, tip)
		end
	end
	local scale = GameTooltip:GetEffectiveScale() or 1
	local wide = (GameTooltip:GetWidth() or 0) * scale
	for _, tip in ipairs(compared) do
		wide = wide + (tip:GetWidth() or 0) * (tip:GetEffectiveScale() or scale)
	end
	local frameScale = frame:GetEffectiveScale() or 1
	local screen = (UIParent:GetWidth() or 0) * (UIParent:GetEffectiveScale() or 1)
	-- The side with the room for them; if both have it, the right. Else the side with more room
	-- (the author, 8 Dec: at a vendor the list sat on the right and the tooltip ran off the screen;
	-- the tooltip's width isn't known until it has drawn, so it is placed again a frame later).
	local roomRight = screen - ((frame:GetRight() or 0) + 8) * frameScale
	local roomLeft = ((frame:GetLeft() or 0) - 8) * frameScale
	local right
	if wide <= roomRight then
		right = true
	elseif wide <= roomLeft then
		right = false
	else
		right = roomRight >= roomLeft
	end
	ns.Log("ui", "bag tooltips %s: %d wide, room %d left / %d right", right and "right" or "left", wide, roomLeft, roomRight)
	GameTooltip:ClearAllPoints()
	GameTooltip:SetPoint(right and "TOPLEFT" or "TOPRIGHT", frame, right and "TOPRIGHT" or "TOPLEFT", right and 8 or -8, 0)
	local beside = GameTooltip
	for _, tip in ipairs(compared) do
		tip:ClearAllPoints()
		tip:SetPoint(right and "TOPLEFT" or "TOPRIGHT", beside, right and "TOPRIGHT" or "TOPLEFT", 0, 0)
		beside = tip
	end
end
Bags.PlaceTooltips = PlaceTooltips

local comparing = false
local function ShowTooltip()
	local entry = Selected()
	if not (frame:IsShown() and entry and not entry.header) then
		GameTooltip:Hide()
		return
	end
	-- (The game places Currently Equipped again whenever it draws it again, a held Shift, say:
	-- Padline's placing follows each time.)
	if not comparing and TooltipComparisonManager and TooltipComparisonManager.AnchorShoppingTooltips then
		comparing = true
		hooksecurefunc(TooltipComparisonManager, "AnchorShoppingTooltips", PlaceTooltips)
	end
	GameTooltip:SetOwner(frame, "ANCHOR_NONE")
	GameTooltip:ClearAllPoints()
	GameTooltip:SetPoint("TOPLEFT", frame, "TOPRIGHT", 8, 0)
	if entry.row then
		local at = entry.row.slots[1]
		GameTooltip:SetBagItem(at[1], at[2])
	elseif entry.buy then
		GameTooltip:SetMerchantItem(entry.buy.index)
	elseif entry.buyback then
		GameTooltip:SetBuybackItem(entry.buyback.index)
	end
	GameTooltip:Show()
	-- Currently Equipped, for gear: the game draws it, Padline places it.
	if entry.row and GameTooltip_ShowCompareItem and C_Item.IsEquippableItem and C_Item.IsEquippableItem(entry.row.itemID) then
		GameTooltip_ShowCompareItem(GameTooltip)
	else
		for _, tip in ipairs(GameTooltip.shoppingTooltips or {}) do
			tip:Hide()
		end
	end
	PlaceTooltips()
	if C_Timer and C_Timer.After then
		C_Timer.After(0, PlaceTooltips)
	end
end

local function Hints()
	local list
	if binding then
		list = { { "menu", "Cancel" } }
	elseif state.menu then
		list = { { "bottom", "Choose" }, { "right", "Back" } }
	elseif ns.atVendor then
		local tab = TabName()
		local action = ({ Sell = "Sell", Buy = "Buy", Buyback = "Buyback" })[tab]
		local entry = Selected()
		if tab == "Sell" and entry and entry.row and state.armed == entry.row.itemID then
			action = "Sell (press again)"
		end
		list = { { "bottom", action }, { "right", "Close" }, { "left", "Sell Junk" }, { "top", "Repair All" },
			{ "lbrb", "Group" }, { "ltrt", "Tab" } }
	else
		local entry = Selected()
		local row = entry and entry.row
		local action = row and C_Item.IsEquippableItem and C_Item.IsEquippableItem(row.itemID) and "Equip" or "Use"
		if InCombatLockdown() then
			action = "In Combat"
		end
		local junk = row and ns.db.bags.junk[row.itemID] and "Not Junk" or "Mark as Junk"
		list = { { "bottom", action }, { "right", "Close" }, { "left", junk }, { "top", "Item Menu" },
			{ "lbrb", "Group" }, { "ltrt", "Tab" }, { "menu", "Sort" } }
	end
	UI.DrawHints(frame.hints, frame.hintTexts, list)
end

-- An item's cooldown, as the game's bags show it: the dark swipe over its picture, and the time
-- left written in the row (the picture is too small for the game's numbers). Read from the
-- game each time; a number the game hides (a secret one) shows the swipe's absence, not a guess.
local function TimeLeft(seconds)
	if seconds >= 3600 then
		return ("%d hr"):format(math.ceil(seconds / 3600))
	elseif seconds >= 60 then
		return ("%d min"):format(math.ceil(seconds / 60))
	end
	return ("%d sec"):format(math.ceil(seconds))
end

local function DrawCooldown(line)
	local row = line.entry and line.entry.row
	local start, duration, enable
	if row and C_Container and C_Container.GetItemCooldown then
		start, duration, enable = C_Container.GetItemCooldown(row.itemID)
		if ns.Secret(start) or ns.Secret(duration) then
			start, duration = nil, nil
		end
	end
	local left = start and duration and duration > 0 and enable ~= 0 and (start + duration - GetTime()) or 0
	if left > 0 then
		if line.cooldownStart ~= start or line.cooldownLength ~= duration then
			line.cooldown:SetCooldown(start, duration)
			line.cooldownStart, line.cooldownLength = start, duration
		end
		line.cooldown:Show()
		line.cells[3]:SetText(line.note ~= "" and (line.note .. " · " .. TimeLeft(left)) or TimeLeft(left))
	elseif line.cooldownStart then
		line.cooldown:Clear()
		line.cooldown:Hide()
		line.cooldownStart, line.cooldownLength = nil, nil
		line.cells[3]:SetText(line.note or "")
	end
	return left > 0
end

local function DrawRow(line, entry)
	line.entry = entry
	line.note = ""
	line.icon:Hide()
	line.header:Hide()
	for _, text in ipairs(line.cells) do
		text:SetText("")
	end
	if entry.header then
		line.header:SetText(("%s  |cff9aa3ad%d|r"):format(entry.header, entry.count))
		line.header:Show()
		line.bg:Hide()
		return
	end
	local name, count, note, money, icon, quality
	if entry.row then
		local row = entry.row
		name, count, icon, quality = row.name, row.count, row.icon, row.quality
		local notes = {}
		if row.new then table.insert(notes, "New") end
		if row.group == "Quest" then table.insert(notes, "Quest") end
		if ns.db.bags.junk[row.itemID] then table.insert(notes, "Junk") end
		note = table.concat(notes, " · ")
		money = Money(row.sell * row.count)
	else
		local item = entry.buy or entry.buyback
		name, count, icon, money = item.name, item.quantity, item.icon, Money(item.price)
		note = entry.buy and item.usable == false and "Can't Use" or ""
	end
	line.cells[1]:SetText(name)
	local color = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
	if color then
		line.cells[1]:SetTextColor(color.r, color.g, color.b)
	else
		line.cells[1]:SetTextColor(C.text[1], C.text[2], C.text[3])
	end
	line.cells[2]:SetText(count and count > 1 and count or "")
	line.note = note or ""
	line.cells[3]:SetText(line.note)
	line.cells[4]:SetText(money or "")
	if icon then
		line.icon:SetTexture(icon)
		line.icon:Show()
	end
	line.bg:Show()
	DrawCooldown(line)
	local dim = ns.atVendor and TabName() == "Sell" and entry.row and entry.row.group ~= "Junk"
	line:SetAlpha(dim and state.armed ~= entry.row.itemID and 0.6 or 1)
end

function Bags.Refresh()
	if not frame or not frame:IsShown() then
		return
	end
	local keep = Selected()
	local keepID = keep and keep.row and keep.row.itemID or ns.db.bags.last
	state.entries = Build()
	state.at = nil
	for index, entry in ipairs(state.entries) do
		if entry.row and entry.row.itemID == keepID then
			state.at = index
		end
	end
	if not state.at then
		state.at = 1
		while state.entries[state.at] and state.entries[state.at].header do
			state.at = state.at + 1
		end
	end
	local visible = VisibleRows()
	if state.at > state.offset + visible then
		state.offset = state.at - visible
	elseif state.at <= state.offset then
		state.offset = math.max(0, state.at - 2)
	end
	frame.title:SetText(ns.atVendor and "Bags · At a Vendor" or "Bags")
	for index, tab in ipairs(frame.tabs) do
		local name = Tabs()[index]
		tab.label:SetText(name or "")
		tab:SetShown(name ~= nil)
		local on = index == (ns.atVendor and state.vendorTab or state.tab)
		tab.underline:SetShown(on)
		tab.label:SetTextColor(unpack(on and C.gold or C.text))
	end
	-- The vendor strip: Sell Junk and Repair All Items, with their money.
	if ns.atVendor then
		local junk, money = ns.JunkToSell()
		local cost = ns.RepairCost()
		frame.sub:SetText(("Sell Junk: %d items · %s     Repair All Items: %s"):format(#junk, money > 0 and Money(money) or "nothing",
			cost and Money(cost) or "nothing to repair"))
	else
		frame.sub:SetText("Stacks add up across bags. The game's tooltip shows beside the row.")
	end
	frame.columns[4]:SetText(ns.atVendor and TabName() ~= "Sell" and "Price" or "Sells For")
	frame.scroll = frame.scroll or UI.ScrollBar(frame.lines[1], frame.lines[visible])
	frame.scroll:Set(state.offset + 1, visible, #state.entries)
	for index, line in ipairs(frame.lines) do
		local entry = state.entries[state.offset + index]
		if entry then
			DrawRow(line, entry)
			local on = state.offset + index == state.at and not entry.header
			line.selected:SetShown(on)
			line.bar:SetShown(on)
			line:Show()
		else
			line:Hide()
		end
	end
	frame.empty:SetShown(#state.entries == 0)
	local space = {}
	for _, bag in ipairs(ns.BagSpace()) do
		table.insert(space, ("%d / %d"):format(bag.free, bag.total))
	end
	frame.space:SetText("Free: " .. table.concat(space, "   "))
	frame.money:SetText(Money(GetMoney()))
	local entry = Selected()
	if entry and entry.row then
		ns.db.bags.last = entry.row.itemID
	end
	PointUse()
	Hints()
	ShowTooltip()
end

local function Move(delta)
	local at = state.at
	repeat
		at = at + delta
	until not state.entries[at] or Selectable(state.entries[at])
	if state.entries[at] then
		state.at = at
		state.armed = nil
		local selected = state.entries[at]
		if selected.row then
			ns.db.bags.last = selected.row.itemID
		end
		Bags.Refresh()
	end
end

-- LB / RB: the first item of the next or previous group.
local function JumpGroup(delta)
	local at = state.at
	local headers = {}
	for index, entry in ipairs(state.entries) do
		if entry.header then
			table.insert(headers, index)
		end
	end
	local target
	if delta > 0 then
		for _, index in ipairs(headers) do
			if index > at then target = index break end
		end
	else
		local current
		for _, index in ipairs(headers) do
			if index < at then current = index end
		end
		for _, index in ipairs(headers) do
			if current and index < current then target = index end
		end
	end
	if target and state.entries[target + 1] then
		state.at = target + 1
		state.armed = nil
		local entry = state.entries[state.at]
		ns.db.bags.last = entry.row and entry.row.itemID
		Bags.Refresh()
	end
end

local function ChangeTab(delta)
	local count = #Tabs()
	if ns.atVendor then
		state.vendorTab = (state.vendorTab - 1 + delta) % count + 1
	else
		state.tab = (state.tab - 1 + delta) % count + 1
	end
	state.offset, state.armed = 0, nil
	Bags.Refresh()
end

-- Bind, as the game's bag menu has it (containerframe.lua, CONTEXT_ACTION_LABEL_BIND_TO_GAMEPAD_ACTION_BAR):
-- the item waits for a button, Padline's bar lights up as for the spellbook's Bind and follows
-- LT and RT, and the button pressed (with LT or RT held for that layer) gets the item as its
-- In Combat action, in the game's crossbar slot as the game's Bind would put it. Menu cancels.
local binding, bindTicker
local function StopBinding()
	binding = nil
	if bindTicker then
		bindTicker:Cancel()
		bindTicker = nil
	end
	if UI.Bar and UI.Bar.Binding and UI.Bar.root then
		UI.Bar.Binding(false)
	end
end
Bags.StopBinding = StopBinding

local function StartBinding(row)
	binding = row
	if UI.Bar and UI.Bar.Binding and UI.Bar.root then
		UI.Bar.Binding(true)
		bindTicker = C_Timer.NewTicker(0.05, function() UI.Bar.Update(true) end)
	end
	ns.Log("ui", "bags: %s waits for a button", row.name)
end

function Bags.Binding()
	return binding
end

local MENU = {
	{ "Inspect", function(row)
		if DressUpItemLink then DressUpItemLink(row.link) end
	end },
	{ "Link in Chat", function(row)
		if ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow() then
			ChatFrameUtil.InsertLink(row.link)
		elseif ChatFrameUtil and ChatFrameUtil.OpenChat then
			ChatFrameUtil.OpenChat(row.link)
		end
	end },
	{ "Put in Ring", function(row)
		ns.PutInRing({ kind = "item", id = row.itemID })
	end },
	{ type(_G.CONTEXT_ACTION_LABEL_BIND_TO_GAMEPAD_ACTION_BAR) == "string" and _G.CONTEXT_ACTION_LABEL_BIND_TO_GAMEPAD_ACTION_BAR or "Bind", function(row)
		StartBinding(row)
	end },
	{ "Destroy Item", function(row)
		return "confirm"
	end },
}

local function MenuEntries()
	if state.menu.confirm then
		return { { "Destroy " .. state.menu.row.name }, { "Keep It" } }
	end
	return MENU
end

local function DrawMenu()
	local box = frame.menu
	if not state.menu then
		box:Hide()
		return
	end
	local entries = MenuEntries()
	for index, line in ipairs(box.lines) do
		local entry = entries[index]
		line:SetShown(entry ~= nil)
		if entry then
			line.text:SetText(entry[1])
			line.selected:SetShown(index == state.menu.at)
		end
	end
	box.title:SetText(state.menu.confirm and "Destroy Item" or state.menu.row.name)
	box:SetHeight(44 + #entries * ROW_H)
	box:Show()
end

local function MenuPad(spot)
	local menu = state.menu
	local entries = MenuEntries()
	if spot == "up" then
		menu.at = math.max(1, menu.at - 1)
	elseif spot == "down" then
		menu.at = math.min(#entries, menu.at + 1)
	elseif spot == "right" then
		state.menu = nil
	elseif spot == "bottom" then
		if menu.confirm then
			if menu.at == 1 and not InCombatLockdown() then
				local at = menu.row.slots[1]
				C_Container.PickupContainerItem(at[1], at[2])
				DeleteCursorItem()
				ns.Log("ui", "destroyed %s", menu.row.name)
			end
			state.menu = nil
		else
			local result = MENU[menu.at][2](menu.row)
			if result == "confirm" then
				menu.confirm, menu.at = true, 2
			else
				state.menu = nil
			end
		end
	end
	DrawMenu()
	Hints()
end

-- A press, as a spot ("bottom", "up", "lt"...). Returns true when the press should go on to
-- the binding (A on an item outside a vendor: the secure button uses it).
function Bags.Pad(spot)
	if binding then
		-- (Every pad button can take the item, B too, so Menu cancels; LT and RT pick the layer.)
		if spot == "menu" then
			StopBinding()
		else
			local row = binding
			UI.BindPress(spot, function(layer, button)
				StopBinding()
				ns.SetBind(layer, button, "combat", { kind = "item", id = row.itemID })
				ns.Log("ui", "bags: %s bound to %s", row.name, ns.BindName(layer, button))
				if ns.Print then
					ns.Print("%s: %s", ns.BindKeys(layer, button), row.name)
				end
				Hints()
				Bags.Refresh()
			end)
		end
		Hints()
		Bags.Refresh()
		return false
	end
	if state.menu then
		MenuPad(spot)
		return false
	end
	local entry = Selected()
	if spot == "up" then
		Move(-1)
	elseif spot == "down" then
		Move(1)
	elseif spot == "lb" then
		JumpGroup(-1)
	elseif spot == "rb" then
		JumpGroup(1)
	elseif spot == "lt" then
		ChangeTab(-1)
	elseif spot == "rt" then
		ChangeTab(1)
	elseif spot == "right" then
		Bags.Close()
	elseif spot == "menu" and not ns.atVendor then
		if C_Container.SortBags then
			C_Container.SortBags()
			ns.Log("ui", "sort bags")
		end
	elseif ns.atVendor then
		local tab = TabName()
		if spot == "left" then
			ns.SellJunk()
		elseif spot == "top" then
			ns.RepairAll()
		elseif spot == "bottom" and entry then
			if entry.row then
				if entry.row.group == "Junk" or state.armed == entry.row.itemID then
					ns.SellRow(entry.row)
					state.armed = nil
				else
					state.armed = entry.row.itemID
				end
			elseif entry.buy and tab == "Buy" then
				BuyMerchantItem(entry.buy.index, 1)
				ns.Log("ui", "bought %s", entry.buy.name)
			elseif entry.buyback then
				BuybackItem(entry.buyback.index)
				ns.Log("ui", "bought back %s", entry.buyback.name)
			end
		end
		Bags.Refresh()
	elseif entry and entry.row then
		if spot == "bottom" then
			return not InCombatLockdown()
		elseif spot == "left" then
			ns.MarkJunk(entry.row.itemID, not ns.db.bags.junk[entry.row.itemID])
			Bags.Refresh()
		elseif spot == "top" then
			state.menu = { row = entry.row, at = 1 }
			DrawMenu()
			Hints()
		end
	end
	return false
end

local function Make()
	frame = CreateFrame("Frame", nil, UIParent)
	UI.Name(frame, "bags")
	frame:SetSize(W, H)
	frame:SetPoint("CENTER", -180, 0)
	frame:SetFrameStrata("DIALOG")
	frame:EnableMouse(true)
	UI.Background(frame, C.window)
	frame:Hide()
	UI.AddRoot(frame, true)

	frame.title = UI.Text(frame, "GameFontNormalLarge", C.text)
	frame.title:SetPoint("TOPLEFT", S.pad, -12)
	frame.sub = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	frame.sub:SetPoint("TOPLEFT", S.pad, -36)
	frame.sub:SetWidth(W - 2 * S.pad)
	frame.sub:SetJustifyH("LEFT")
	frame.sub:SetWordWrap(false)

	local strip = CreateFrame("Frame", nil, frame)
	UI.Name(strip, "bags.tabs")
	strip:SetPoint("TOPLEFT", 0, -TOP)
	strip:SetPoint("TOPRIGHT", 0, -TOP)
	strip:SetHeight(TABS)
	UI.Background(strip, C.panel)
	UI.Line(strip, "BOTTOM")
	frame.tabs = {}
	for index = 1, #ns.BAG_TABS do
		local tab = CreateFrame("Frame", nil, strip)
		UI.Name(tab, "bags.tab")
		tab:SetSize(96, TABS)
		tab:SetPoint("LEFT", S.pad + (index - 1) * 100, 0)
		tab.label = UI.Text(tab, "GameFontHighlight", C.text)
		tab.label:SetPoint("CENTER")
		tab.underline = UI.Fill(tab:CreateTexture(nil, "ARTWORK"), C.gold)
		tab.underline:SetPoint("BOTTOMLEFT")
		tab.underline:SetPoint("BOTTOMRIGHT")
		tab.underline:SetHeight(2)
		frame.tabs[index] = tab
	end
	local glyph = UI.Text(strip, "GameFontHighlightSmall", C.muted)
	glyph:SetPoint("RIGHT", -S.pad, 0)
	glyph:SetText("{lt} {rt}")
	frame.tabGlyph = glyph

	frame.columns = {}
	for index, column in ipairs(COLUMNS) do
		local text = UI.Text(frame, "GameFontNormalSmall", C.muted)
		text:SetPoint("TOPLEFT", S.pad + column[2], -(TOP + TABS + 6))
		text:SetText(column[1])
		frame.columns[index] = text
	end

	local list = CreateFrame("Frame", nil, frame)
	UI.Name(list, "bags.list")
	list:SetPoint("TOPLEFT", S.pad, -(TOP + TABS + HEAD))
	list:SetSize(W - 2 * S.pad, VisibleRows() * ROW_H)
	frame.lines = {}
	for index = 1, VisibleRows() do
		local line = CreateFrame("Frame", nil, list)
		UI.Name(line, "bags.row")
		line:SetSize(W - 2 * S.pad, ROW_H - 2)
		line:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_H)
		line.bg = UI.Fill(line:CreateTexture(nil, "BACKGROUND"), C.box)
		line.bg:SetAllPoints()
		line.selected = UI.Fill(line:CreateTexture(nil, "BORDER"), C.selected)
		line.selected:SetAllPoints()
		line.bar = UI.Fill(line:CreateTexture(nil, "ARTWORK"), C.gold)
		line.bar:SetPoint("TOPLEFT")
		line.bar:SetPoint("BOTTOMLEFT")
		line.bar:SetWidth(3)
		line.icon = line:CreateTexture(nil, "ARTWORK")
		line.icon:SetSize(22, 22)
		line.icon:SetPoint("LEFT", 4, 0)
		line.cooldown = CreateFrame("Cooldown", nil, line, "CooldownFrameTemplate")
		line.cooldown:SetAllPoints(line.icon)
		line.cooldown:SetDrawEdge(false)
		line.cooldown:SetDrawBling(false)
		line.cooldown:SetHideCountdownNumbers(true)
		line.cooldown:Hide()
		line.header = UI.Text(line, "GameFontNormal", C.gold)
		line.header:SetPoint("LEFT", 4, 0)
		line.cells = {}
		for column, spec in ipairs(COLUMNS) do
			local text = UI.Text(line, column == 1 and "GameFontHighlight" or "GameFontHighlightSmall", C.text)
			text:SetPoint("LEFT", spec[2], 0)
			local nextX = COLUMNS[column + 1] and COLUMNS[column + 1][2] or (W - 2 * S.pad)
			text:SetWidth(nextX - spec[2] - 10)
			text:SetJustifyH("LEFT")
			text:SetWordWrap(false)
			line.cells[column] = text
		end
		frame.lines[index] = line
	end
	frame.empty = UI.Text(list, "GameFontHighlight", C.muted)
	frame.empty:SetPoint("TOP", 0, -40)
	frame.empty:SetText("Nothing here.")

	local foot = CreateFrame("Frame", nil, frame)
	UI.Name(foot, "bags.foot")
	foot:SetPoint("BOTTOMLEFT", 0, S.hints)
	foot:SetPoint("BOTTOMRIGHT", 0, S.hints)
	foot:SetHeight(FOOT)
	UI.Line(foot, "TOP")
	frame.space = UI.Text(foot, "GameFontHighlightSmall", C.muted)
	frame.space:SetPoint("LEFT", S.pad, 0)
	frame.money = UI.Text(foot, "GameFontHighlightSmall", C.text)
	frame.money:SetPoint("RIGHT", -S.pad, 0)

	frame.hints = CreateFrame("Frame", nil, frame)
	UI.Name(frame.hints, "bags.hints")
	frame.hints:SetPoint("BOTTOMLEFT")
	frame.hints:SetPoint("BOTTOMRIGHT")
	frame.hints:SetHeight(S.hints)
	UI.Line(frame.hints, "TOP")
	frame.hintTexts = {}

	-- The item menu, over the list's right side.
	local menu = CreateFrame("Frame", nil, frame)
	UI.Name(menu, "bags.menu")
	menu:SetSize(300, 44 + #MENU * ROW_H)
	menu:SetPoint("TOPRIGHT", -S.pad, -(TOP + TABS + HEAD))
	menu:SetFrameLevel(frame:GetFrameLevel() + 20)
	UI.Background(menu, C.panel)
	menu.title = UI.Text(menu, "GameFontNormal", C.gold)
	menu.title:SetPoint("TOPLEFT", 14, -12)
	menu.title:SetWidth(272)
	menu.title:SetJustifyH("LEFT")
	menu.title:SetWordWrap(false)
	menu.lines = {}
	for index = 1, #MENU do
		local line = CreateFrame("Frame", nil, menu)
		UI.Name(line, "bags.menu.row")
		line:SetSize(276, ROW_H - 2)
		line:SetPoint("TOPLEFT", 12, -(36 + (index - 1) * ROW_H))
		line.selected = UI.Fill(line:CreateTexture(nil, "BACKGROUND"), C.selected)
		line.selected:SetAllPoints()
		line.text = UI.Text(line, "GameFontHighlight", C.text)
		line.text:SetPoint("LEFT", 10, 0)
		line.text:SetWidth(256)
		line.text:SetJustifyH("LEFT")
		line.text:SetWordWrap(false)
		menu.lines[index] = line
	end
	menu:Hide()
	frame.menu = menu

	frame:EnableKeyboard(true)
	-- Keys go on to the game unless it is Escape; in a fight that can't be changed, so it is
	-- set to "go on" before one starts (PLAYER_REGEN_DISABLED comes before the lockdown).
	local function PassKeys()
		if not InCombatLockdown() then
			frame:SetPropagateKeyboardInput(true)
		end
	end
	ns.On("PLAYER_REGEN_DISABLED", PassKeys)
	frame:SetScript("OnKeyDown", function(self, key)
		local escape = key == "ESCAPE"
		if not InCombatLockdown() then -- blocked in combat
			self:SetPropagateKeyboardInput(not escape)
		end
		if escape then
			Bags.Close()
		end
	end)
	frame:SetScript("OnShow", function()
		local scale = math.min(1, (UIParent:GetWidth() * 0.62) / W, (UIParent:GetHeight() * 0.94) / H)
		frame:SetScale(scale)
		PassKeys()
		ns.Log("ui", "open Bags")
	end)
	frame:SetScript("OnHide", function()
		state.menu = nil
		if binding then
			StopBinding()
		end
		GameTooltip:Hide()
		ns.Log("ui", "close Bags")
	end)

	use = CreateFrame("Button", "PadlineBagUse", UIParent, "SecureActionButtonTemplate")
	use:RegisterForClicks("AnyDown")
	use:SetAttribute("useOnKeyDown", true)
	use:Hide()
	UI.PadKeys(frame, use, "bottom", function(spot) Bags.Pad(spot) end)
end

-- Not in a fight: the pad must stay the player's (the game's own bags open instead, and items
-- are used from a ring).
function Bags.Open()
	if InCombatLockdown() or not ns.Active() then
		return false
	end
	if not frame then
		Make()
	end
	frame:Show()
	frame.menu:Hide()
	Bags.Refresh()
end

function Bags.Close()
	if binding then
		StopBinding()
	end
	if frame and frame:IsShown() then
		frame:Hide()
		if ns.atVendor and CloseMerchant then
			CloseMerchant()
		end
	end
end

function Bags.Toggle()
	if frame and frame:IsShown() then
		Bags.Close()
	else
		Bags.Open()
	end
end

function Bags.Frame()
	return frame
end

function Bags.State()
	return state
end

-- After a fight the secure button follows the selected row again.
ns.On("PLAYER_REGEN_ENABLED", function()
	if frame and frame:IsShown() then
		Bags.Refresh()
	end
end)
ns.On("BAG_UPDATE_DELAYED", function() Bags.Refresh() end)

-- Cooldowns: drawn again when the game says one changed, and the time left counted down twice
-- a second while any row has one (nothing runs while none does, or the bag is closed).
local counting
local function Cooldowns()
	if not (frame and frame:IsShown()) then
		return false
	end
	local any = false
	for _, line in ipairs(frame.lines) do
		if line:IsShown() and DrawCooldown(line) then
			any = true
		end
	end
	return any
end
function Bags.Cooldowns()
	local any = Cooldowns()
	if any and not counting and C_Timer and C_Timer.NewTicker then
		counting = C_Timer.NewTicker(0.5, function()
			if not Cooldowns() and counting then
				counting:Cancel()
				counting = nil
			end
		end)
	end
	return any
end
ns.On("BAG_UPDATE_COOLDOWN", function() Bags.Cooldowns() end)
ns.On("SPELL_UPDATE_COOLDOWN", function() Bags.Cooldowns() end)
ns.On("MERCHANT_UPDATE", function() Bags.Refresh() end)

-- The game's vendor window, out of the way or back: see-through (hidden would close the
-- vendor), and out of the game's controller pointer's reach. Without the second the yellow
-- pointer went looking for the window's buttons while Padline's list was up (the author, 8 Dec).
-- The game has a mark for it (blizzard_gamepadsmartnavigation/utility.lua:
-- SmartNavigation_MarkFrameIgnored, a frame and all its children; _ClearIgnoreStatus undoes it).
local function GameVendor(aside)
	if not MerchantFrame then
		return
	end
	MerchantFrame:SetAlpha(aside and 0 or 1)
	local mark = aside and SmartNavigation_MarkFrameIgnored or SmartNavigation_ClearIgnoreStatus
	if mark then
		local ok, err = pcall(mark, MerchantFrame)
		if not ok then
			ns.Log("error", "vendor window pointer mark: %s", tostring(err))
		end
	end
	ns.Log("ui", "game's vendor window %s", aside and "set aside" or "back")
end
Bags.GameVendor = GameVendor

-- At a vendor the game's own window steps aside (still open, so the vendor stays open) and
-- Padline's opens on Sell; leaving the vendor closes it.
ns.Listen("VENDOR_CHANGED", function(_, open)
	if not ns.db.bags.use or (open and not ns.Active()) then
		return
	end
	if open then
		state.vendorTab, state.offset, state.armed = 1, 0, nil
		GameVendor(true)
		Bags.Open()
	else
		GameVendor(false)
		if frame and frame:IsShown() then
			frame:Hide()
		end
	end
end)

-- The game's bag keys (Open All Bags, the backpack) open Padline's bags instead, when Use
-- Padline's Bags is on. The game's own bag frames are closed again right after they open.
ns.AfterLoad(function()
	local function Instead()
		if not ns.db.bags.use or ns.atVendor or InCombatLockdown() or not ns.Active() then
			return
		end
		if CloseAllBags then
			CloseAllBags()
		end
		Bags.Toggle()
	end
	for _, name in ipairs({ "ToggleAllBags", "ToggleBackpack" }) do
		if _G[name] then
			hooksecurefunc(name, Instead)
		end
	end
end)

-- The game's Gamepad mode goes off: the vendor's own window is the game's again.
ns.Listen("ACTIVE_CHANGED", function(_, on)
	if not on and MerchantFrame and MerchantFrame:GetAlpha() == 0 then
		GameVendor(false)
	end
end)

ns.Command("bags", function()
	if not ns.Asleep() then
		Bags.Toggle()
	end
end, "open Padline's bags")
