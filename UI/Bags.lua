-- The bag window: a grid of your items, 8 a row (the author, 9 Dec: "change from a list to a grid for
-- All and for every other section", Bag Idea 1's grid only, no side panel). The game's own
-- tooltip shows beside the selected item, with Currently Equipped beside it.
--   D-pad item (up, down, left, right) · LB/RB next group · LT/RT tab · A Use or Equip ·
--   X Mark as Junk · Y Item Menu (Inspect, Link in Chat, Put in Ring, Bind, Destroy Item) ·
--   Menu Sort · B Close
-- At a vendor the same window has Sell, Buy and Buyback tabs: X Sell Junk, Y Repair All, and
-- anything that is not junk needs A twice to sell. Sell is the grid, junk first; Buy and
-- Buyback stay lists, where the names and prices matter more than the pictures.
--
-- Where they open (Interface › Bags › Position): Left, Middle, Right, Bottom Right, or where Edit
-- Mode puts them (the piece "Bags", Core/Pieces.lua), at a Size of their own; always whole on
-- the screen.
--
-- Promises (scope and done test: the spec doc, "Bags as a grid, and where they open"):
--  1. Every bag tab and Sell show the items as a grid, 8 a row; Buy and Buyback are lists.
--  2. A cell shows the item's picture, its quality colour round it, how many (more than one),
--     the new mark, the quest mark, junk greyed with a coin, and a cooldown's swipe and time left.
--     A stack across bags is one cell, as the list's row was.
--  3. All: the groups in order (Gear, Use, Trade, Quest, Other, Junk), then the free slots as
--     empty cells. The D-pad never lands on an empty cell.
--  4. The line above the grid names the selected item's group and the item; LB / RB go to the
--     next group; the selection stays on its item through a change, a close and a reopen.
--  5. A, X, Y, Menu, B and the vendor's presses do what they did in the list.
--  6. The bags open where Position says, at their Size, whole on the screen at every size.
--  7. In Edit Mode the bags are a piece: moved and saved, Position says "Where Edit Mode puts
--     it"; sized, Size follows; Reset To Default is Middle at 100%; leaving without saving
--     changes nothing.
--  8. The tooltips open on the side of the bags with room for them.
--
-- Using an item has to go through the game's secure code: out of a fight every pad key is bound
-- to FamiliarPadBagUse (UI.PadKeys), a secure item button pointed at the selected item's first slot,
-- and only A's press finds its "type1". A fight closes the window and it doesn't open in one
-- (the game's own bags do): the pad stays the player's, and items are used from a ring.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local Bags = {}
UI.Bags = Bags

local W, H, ROW_H = 680, 600, 30
local extraH = 0 -- (a prompt line in two rows makes the bags this much taller)
local TOP, TABS, HEAD, FOOT = 58, 34, 24, 30
local COLS, CELL, GAP = 8, 58, 8
local COLUMNS = { { "Item", 30 }, { "Count", 360 }, { "Note", 420 }, { "Price", 530 } }
local VENDOR_TABS = { "Sell", "Buy", "Buyback" }
local LIST_TABS = { Buy = true, Buyback = true }
local MARGIN, ABOVE_BAG_BAR = 24, 100 -- from the screen's edge; Bottom Right sits this far up
local POSITIONS = { left = true, middle = true, right = true, bottomright = true, edit = true }

local frame, use
-- (The game's vendor window set aside while FamiliarPad's vendor view is up: GameVendor.)
local vendorAside = false
-- The vendor window's own close button, clicked as the game (a secure macro).
Bags.VENDOR_CLOSE = "/click MerchantFrameCloseButton"
local binding, bindTicker
local state = { tab = 1, vendorTab = 1, at = 1, offset = 0, entries = {}, free = 0, armed = nil, menu = nil }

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

-- Buy and Buyback are lists; everything else is the grid.
local function IsList()
	return ns.atVendor and LIST_TABS[TabName()] or false
end

local function VisibleRows()
	return math.floor((H - TOP - TABS - HEAD - FOOT - S.hints - 8) / ROW_H)
end

local function GridRows()
	return math.floor((H - TOP - TABS - HEAD - FOOT - S.hints - 8 + GAP) / (CELL + GAP))
end

---------------------------------------------------------------------------
-- Where they open.

-- Their scale: the Size setting, but never bigger than leaves room for the tooltips beside
-- them and fits the screen's height.
function Bags.Scale()
	local fit = math.min(UIParent:GetWidth() * 0.62 / W, UIParent:GetHeight() * 0.94 / (H + extraH))
	return math.min(ns.db.bags.scale or 1, fit)
end

-- Their size on the screen, in UIParent's units.
function Bags.Size()
	local scale = Bags.Scale()
	return W * scale, (H + extraH) * scale
end

-- Their middle, from the middle of the screen in UIParent's units (as Edit Mode counts), for
-- the Position set; always whole on the screen.
function Bags.Spot()
	local scale = Bags.Scale()
	local width, height = W * scale, (H + extraH) * scale
	local halfW, halfH = UIParent:GetWidth() / 2, UIParent:GetHeight() / 2
	local where, at = ns.db.bags.where, ns.db.bags.at
	local x, y
	if where == "left" then
		x, y = -halfW + MARGIN + width / 2, 0
	elseif where == "right" then
		x, y = halfW - MARGIN - width / 2, 0
	elseif where == "bottomright" then
		x, y = halfW - MARGIN - width / 2, -halfH + ABOVE_BAG_BAR + height / 2
	elseif where == "edit" and at then
		x, y = at.x, at.y
	else
		x, y = -180 * scale, 0 -- (Middle: a little left of it, so the tooltips have room on the right)
	end
	x = math.max(-halfW + width / 2, math.min(halfW - width / 2, x))
	y = math.max(-halfH + height / 2, math.min(halfH - height / 2, y))
	return x, y
end

local PlaceTooltips
function Bags.Place()
	if not frame then
		return
	end
	local scale = Bags.Scale()
	frame:SetScale(scale)
	local x, y = Bags.Spot()
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", UIParent, "CENTER", x / scale, y / scale)
	if frame:IsShown() then
		PlaceTooltips()
	end
end

-- Interface › Bags › Position.
function Bags.SetPosition(where)
	assert(POSITIONS[where], "no position " .. tostring(where))
	ns.db.bags.where = where
	ns.Log("ui", "bags position = %s", where)
	Bags.Place()
end

---------------------------------------------------------------------------
-- What shows.

-- The items showing now: { row = item, group } (or { buy } / { buyback } on those tabs), in
-- group order; state.free is how many empty cells follow them (All only).
local function Build()
	local entries = {}
	local tab = TabName()
	state.free = 0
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
	local later = {}
	for _, row in ipairs(ns.BagItems()) do
		if tab == "Sell" then
			if row.group == "Junk" then
				table.insert(entries, { row = row, group = "Junk" })
			else
				table.insert(later, { row = row, group = "Everything else" })
			end
		elseif tab == "All" or tab == row.group then
			table.insert(entries, { row = row, group = row.group })
		end
	end
	for _, entry in ipairs(later) do
		table.insert(entries, entry)
	end
	if tab == "All" then
		for _, bag in ipairs(ns.BagSpace()) do
			state.free = state.free + bag.free
		end
	end
	return entries
end

local function Selected()
	local entry = state.entries[state.at]
	return entry and not entry.gone and entry or nil
end

-- While the bags stay open, the grid keeps its places (the author, 10 Dec: an item leaving shifted
-- everything, "disorienting"): an item that leaves leaves an empty cell, new items go at the end,
-- focus stays on its cell. They are put in order again when the bags open, on a tab change, on
-- a junk mark and on Sort. (The list view closes up as before.)
local function KeepPlaces(fresh)
	if not state.stable or not state.order or IsList() then
		return fresh
	end
	local byID, used, out = {}, {}, {}
	for _, entry in ipairs(fresh) do
		if entry.row then
			byID[entry.row.itemID] = entry
		end
	end
	for index, key in ipairs(state.order) do
		local entry = key and byID[key]
		if entry and not used[key] then
			out[index], used[key] = entry, true
		else
			out[index] = { gone = true }
		end
	end
	for _, entry in ipairs(fresh) do
		if not (entry.row and used[entry.row.itemID]) then
			table.insert(out, entry)
		end
	end
	while #out > 0 and out[#out].gone do
		table.remove(out)
	end
	return out
end

-- How many items share the selected one's group, and where it sits among all.
local function GroupCount(group)
	local count = 0
	for _, entry in ipairs(state.entries) do
		if entry.group == group then
			count = count + 1
		end
	end
	return count
end

-- The secure button follows the selected item (out of a fight only).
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
function PlaceTooltips()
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
	if not (frame:IsShown() and entry) then
		GameTooltip:Hide()
		return
	end
	-- (The game places Currently Equipped again whenever it draws it again, a held Shift, say:
	-- FamiliarPad's placing follows each time.)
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
	-- Currently Equipped, for gear: the game draws it, FamiliarPad places it.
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
		list = { { "bottom", "Choose" }, { "right", "Back" }, { "menu", "Close" } }
	elseif ns.atVendor then
		local tab = TabName()
		local action = ({ Sell = "Sell", Buy = "Buy", Buyback = "Buyback" })[tab]
		local entry = Selected()
		if tab == "Sell" and entry and entry.row and state.armed == entry.row.itemID then
			action = "Sell (press again)"
		end
		list = { { "bottom", action }, { "right", "Back" }, { "left", "Sell Junk" }, { "top", "Repair All" },
			{ "menu", "Close" } }
		if not IsList() then
			table.insert(list, { "lbrb", "Group" })
		end
		table.insert(list, { "ltrt", "Tab" })
	else
		local entry = Selected()
		local row = entry and entry.row
		local action = row and C_Item.IsEquippableItem and C_Item.IsEquippableItem(row.itemID) and "Equip" or "Use"
		if InCombatLockdown() then
			action = "In Combat"
		end
		local junk = row and ns.db.bags.junk[row.itemID] and "Not Junk" or "Mark as Junk"
		-- (Options closes and Circle is Back in every piece; Sort changes the order at once, so it
		-- sits on R3, a written exception on the Style board; group 4 review.)
		list = { { "bottom", action }, { "right", "Back" }, { "left", junk }, { "top", "Item Menu" },
			{ "lbrb", "Group" }, { "ltrt", "Tab" }, { "r3", "Sort" }, { "menu", "Close" } }
	end
	UI.PieceHints(frame.hints, frame.hintTexts, list)
end


-- An item's cooldown, as the game's bags show it: the dark swipe over its picture, and the time
-- left written on it. Read from the game each time; a number the game hides (a secret one)
-- shows the swipe's absence, not a guess. view: a cell, or a list row.
local function TimeLeft(seconds)
	if seconds >= 3600 then
		return ("%d hr"):format(math.ceil(seconds / 3600))
	elseif seconds >= 60 then
		return ("%d min"):format(math.ceil(seconds / 60))
	end
	return ("%d sec"):format(math.ceil(seconds))
end

local function DrawCooldown(view)
	local row = view.entry and view.entry.row
	local start, duration, enable
	if row and C_Container and C_Container.GetItemCooldown then
		start, duration, enable = C_Container.GetItemCooldown(row.itemID)
		if ns.Secret(start) or ns.Secret(duration) then
			start, duration = nil, nil
		end
	end
	local left = start and duration and duration > 0 and enable ~= 0 and (start + duration - GetTime()) or 0
	if left > 0 then
		if view.cooldownStart ~= start or view.cooldownLength ~= duration then
			view.cooldown:SetCooldown(start, duration)
			view.cooldownStart, view.cooldownLength = start, duration
		end
		view.cooldown:Show()
		view.time:SetText(TimeLeft(left))
	elseif view.cooldownStart then
		view.cooldown:Clear()
		view.cooldown:Hide()
		view.cooldownStart, view.cooldownLength = nil, nil
		view.time:SetText("")
	end
	return left > 0
end

local function QualityColor(quality)
	local color = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
	if color then
		return { color.r, color.g, color.b, 1 }
	end
end

-- A cell of the grid: an item (entry), an empty slot (empty = true) or nothing.
local function DrawCell(cell, entry, empty)
	cell.entry = entry
	cell:SetShown(entry ~= nil or empty)
	if not entry then
		cell.icon:Hide()
		cell.count:SetText("")
		cell.time:SetText("")
		cell.new:Hide()
		cell.quest:Hide()
		cell.junk:Hide()
		cell.selected:SetShown(false)
		cell.cooldown:Hide()
		cell.cooldownStart, cell.cooldownLength = nil, nil
		for _, edge in ipairs(cell.edges) do
			UI.Fill(edge, C.line)
		end
		cell:SetAlpha(1)
		return
	end
	local row = entry.row
	cell.icon:SetTexture(row.icon)
	cell.icon:Show()
	local junk = row.group == "Junk"
	cell.icon:SetDesaturated(junk)
	cell.count:SetText(row.count > 1 and row.count or "")
	cell.new:SetShown(row.new and true or false)
	cell.quest:SetShown(row.group == "Quest")
	cell.junk:SetShown(junk)
	local color = QualityColor(row.quality)
	if not color or row.quality == 1 then
		color = C.line -- (white items: a plain edge, as in the game)
	end
	for _, edge in ipairs(cell.edges) do
		UI.Fill(edge, color)
	end
	DrawCooldown(cell)
	local dim = ns.atVendor and entry.group ~= "Junk" and state.armed ~= row.itemID
	cell:SetAlpha(dim and 0.45 or 1)
end

-- A row of the Buy and Buyback lists.
local function DrawRow(line, entry)
	line.entry = entry
	local item = entry.buy or entry.buyback
	line.cells[1]:SetText(item.name)
	line.cells[1]:SetTextColor(C.text[1], C.text[2], C.text[3])
	line.cells[2]:SetText(item.quantity and item.quantity > 1 and item.quantity or "")
	line.cells[3]:SetText(entry.buy and item.usable == false and "Can't Use" or "")
	line.cells[4]:SetText(Money(item.price))
	line.icon:SetTexture(item.icon)
	line.icon:SetShown(item.icon ~= nil)
end

-- The selected item's line above the grid: its group and how many, its name and where it sits
-- (at Sell, what the stack sells for).
local function DrawLabel()
	local entry = Selected()
	if not entry or not entry.row then
		frame.group:SetText("")
		frame.where:SetText("")
		return
	end
	frame.group:SetText(("%s  |cff9aa3ad%d|r"):format(entry.group, GroupCount(entry.group)))
	local color = QualityColor(entry.row.quality) or C.text
	local name = ("|cff%02x%02x%02x%s|r"):format(color[1] * 255, color[2] * 255, color[3] * 255, entry.row.name)
	-- (Each mark on a cell is a small picture, so its word is here: the blue dot New, the "!"
	-- Quest Item, the coin Junk; group 4 review.)
	local row = entry.row
	if row.new then
		name = name .. " · New"
	end
	if row.group == "Quest" then
		name = name .. " · Quest Item"
	elseif row.group == "Junk" then
		name = name .. " · Junk"
	end
	if ns.atVendor then
		local money = Money(entry.row.sell * entry.row.count)
		frame.where:SetText(money ~= "" and (name .. " · Sells For " .. money) or name)
	else
		frame.where:SetText(("%s · %d of %d"):format(name, state.at, #state.entries))
	end
end

function Bags.Refresh()
	if not frame or not frame:IsShown() then
		return
	end
	local keep = Selected()
	local keepID = keep and keep.row and keep.row.itemID or ns.db.bags.last
	local stable, keepAt = state.stable and state.order and not IsList(), state.at
	state.entries = KeepPlaces(Build())
	state.at = 1
	if stable then
		state.at = math.max(1, math.min(keepAt, #state.entries))
	else
		for index, entry in ipairs(state.entries) do
			if entry.row and entry.row.itemID == keepID then
				state.at = index
			end
		end
	end
	state.order = {}
	for index, entry in ipairs(state.entries) do
		state.order[index] = entry.row and entry.row.itemID or false
	end
	state.stable = true
	local list = IsList()
	-- What shows: the grid (by rows) or the list (by lines), kept in view.
	if list then
		local visible = VisibleRows()
		if state.at > state.offset + visible then
			state.offset = state.at - visible
		elseif state.at <= state.offset then
			state.offset = math.max(0, state.at - 2)
		end
	else
		local rows = GridRows()
		local row = math.floor((state.at - 1) / COLS)
		if row >= state.offset + rows then
			state.offset = row - rows + 1
		elseif row < state.offset then
			state.offset = row
		end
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
		frame.sub:SetText("Stacks add up across bags. The game's tooltip shows beside the item.")
	end
	for _, column in ipairs(frame.columns) do
		column:SetShown(list)
	end
	frame.listArea:SetShown(list)
	frame.gridArea:SetShown(not list)
	if list then
		local visible = VisibleRows()
		frame.scroll = frame.scroll or UI.ScrollBar(frame.lines[1], frame.lines[visible])
		frame.scroll:Set(state.offset + 1, visible, #state.entries)
		for index, line in ipairs(frame.lines) do
			local entry = state.entries[state.offset + index]
			if entry then
				DrawRow(line, entry)
				local on = state.offset + index == state.at
				line.selected:SetShown(on)
				line.bar:SetShown(on)
				line:Show()
			else
				line:Hide()
			end
		end
	else
		local rows = GridRows()
		local total = math.ceil((#state.entries + state.free) / COLS)
		frame.gridScroll:Set(state.offset + 1, rows, total)
		for index, cell in ipairs(frame.cells) do
			local at = state.offset * COLS + index
			local entry = state.entries[at]
			DrawCell(cell, entry and not entry.gone and entry or nil,
				(entry and entry.gone) or (at > #state.entries and at <= #state.entries + state.free))
			cell.selected:SetShown(at == state.at and state.entries[at] ~= nil)
		end
		DrawLabel()
	end
	frame.empty:SetShown(#state.entries == 0)
	-- (One total, not a number for each bag with no label: the author, 10 Dec.)
	local free, total = 0, 0
	for _, bag in ipairs(ns.BagSpace()) do
		free, total = free + bag.free, total + bag.total
	end
	frame.space:SetText(("Free: %d of %d"):format(free, total))
	frame.money:SetText(Money(GetMoney()))
	local entry = Selected()
	if entry and entry.row then
		ns.db.bags.last = entry.row.itemID
	end
	PointUse()
	Hints()
	ShowTooltip()
end

local function Select(at)
	if state.entries[at] and at ~= state.at then
		state.at = at
		state.armed = nil
		local selected = state.entries[at]
		if selected.row then
			ns.db.bags.last = selected.row.itemID
		end
		Bags.Refresh()
	end
end

-- The D-pad: in the list up and down; in the grid all four ways, never onto an empty cell
-- (down from a row with nothing under it: the last item, if it is on a lower row).
local function Move(spot)
	local at, count = state.at, #state.entries
	if IsList() then
		if spot == "up" or spot == "down" then
			Select(at + (spot == "up" and -1 or 1))
		end
		return
	end
	local column = (at - 1) % COLS
	if spot == "dleft" and column > 0 then
		Select(at - 1)
	elseif spot == "dright" and column < COLS - 1 and at < count then
		Select(at + 1)
	elseif spot == "up" and at > COLS then
		Select(at - COLS)
	elseif spot == "down" then
		if at + COLS <= count then
			Select(at + COLS)
		elseif math.floor((count - 1) / COLS) > math.floor((at - 1) / COLS) then
			Select(count)
		end
	end
end

-- LB / RB: the first item of the next or previous group.
local function JumpGroup(delta)
	local entries, at = state.entries, state.at
	if not entries[at] or IsList() then
		return
	end
	local function Start(index)
		local group = entries[index].group
		while index > 1 and entries[index - 1].group == group do
			index = index - 1
		end
		return index
	end
	if delta > 0 then
		local group, index = entries[at].group, at
		while entries[index] and entries[index].group == group do
			index = index + 1
		end
		Select(index)
	else
		local start = Start(at)
		if start > 1 then
			Select(Start(start - 1))
		end
	end
end

local function ChangeTab(delta)
	local count = #Tabs()
	if ns.atVendor then
		state.vendorTab = (state.vendorTab - 1 + delta) % count + 1
	else
		state.tab = (state.tab - 1 + delta) % count + 1
	end
	state.offset, state.armed, state.stable = 0, nil, false
	Bags.Refresh()
end

-- Bind, as the game's bag menu has it (containerframe.lua, CONTEXT_ACTION_LABEL_BIND_TO_GAMEPAD_ACTION_BAR):
-- the item waits for a button, FamiliarPad's bar lights up as for the spellbook's Bind and follows
-- LT and RT, and the button pressed (with LT or RT held for that layer) gets the item as its
-- In Combat action, in the game's crossbar slot as the game's Bind would put it. Menu cancels.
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
	-- (Into FamiliarPad's chat keyboard, not the game's edit box: ChatFrameUtil.OpenChat from here was
	-- blocked by the game and tainted its controller code until a reload. the author, 10 Dec.)
	{ "Link in Chat", function(row)
		Bags.Close()
		if UI.Chat and UI.Chat.Insert then
			UI.Chat.Insert(row.link)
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
	elseif spot == "menu" then
		state.menu = nil
		DrawMenu()
		Bags.Close()
		return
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
	if spot == "up" or spot == "down" or spot == "dleft" or spot == "dright" then
		Move(spot)
	elseif spot == "lb" then
		JumpGroup(-1)
	elseif spot == "rb" then
		JumpGroup(1)
	elseif spot == "lt" then
		ChangeTab(-1)
	elseif spot == "rt" then
		ChangeTab(1)
	elseif spot == "right" or spot == "menu" then
		Bags.Close()
	elseif spot == "r3" and not ns.atVendor then
		if C_Container.SortBags then
			C_Container.SortBags()
			state.stable = false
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
			state.stable = false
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
	UI.Sized(frame) -- (the window's text sizes: redesign group 4)
	UI.Name(frame, "bags")
	frame:SetSize(W, H)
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

	-- Buy and Buyback: a list.
	local list = CreateFrame("Frame", nil, frame)
	UI.Name(list, "bags.list")
	list:SetPoint("TOPLEFT", S.pad, -(TOP + TABS + HEAD))
	list:SetSize(W - 2 * S.pad, VisibleRows() * ROW_H)
	frame.listArea = list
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

	-- Every other tab: the grid, with the selected item's line above it.
	local grid = CreateFrame("Frame", nil, frame)
	UI.Name(grid, "bags.grid")
	grid:SetPoint("TOPLEFT", S.pad, -(TOP + TABS))
	grid:SetSize(W - 2 * S.pad, HEAD + GridRows() * (CELL + GAP) - GAP)
	frame.gridArea = grid
	local left = (W - 2 * S.pad - (COLS * CELL + (COLS - 1) * GAP)) / 2
	frame.group = UI.Text(grid, "GameFontNormalSmall", C.muted)
	frame.group:SetPoint("TOPLEFT", left, -6)
	frame.group:SetWidth(170)
	frame.group:SetJustifyH("LEFT")
	frame.group:SetWordWrap(false)
	frame.where = UI.Text(grid, "GameFontHighlightSmall", C.muted)
	frame.where:SetPoint("TOPRIGHT", -left, -6)
	frame.where:SetWidth(COLS * CELL + (COLS - 1) * GAP - 180)
	frame.where:SetJustifyH("RIGHT")
	frame.where:SetWordWrap(false)
	local rows = CreateFrame("Frame", nil, grid)
	UI.Name(rows, "bags.cells")
	rows:SetPoint("TOPLEFT", 0, -HEAD)
	rows:SetPoint("BOTTOMRIGHT")
	frame.cells = {}
	for index = 1, GridRows() * COLS do
		local cell = CreateFrame("Frame", nil, rows)
		UI.Name(cell, "bags.cell")
		cell:SetSize(CELL, CELL)
		local column, row = (index - 1) % COLS, math.floor((index - 1) / COLS)
		cell:SetPoint("TOPLEFT", left + column * (CELL + GAP), -row * (CELL + GAP))
		cell.bg = UI.Fill(cell:CreateTexture(nil, "BACKGROUND"), C.box)
		cell.bg:SetAllPoints()
		cell.icon = cell:CreateTexture(nil, "ARTWORK")
		cell.icon:SetPoint("TOPLEFT", 2, -2)
		cell.icon:SetPoint("BOTTOMRIGHT", -2, 2)
		-- (Its quality colour, along the four edges.)
		cell.edges = {}
		for _, edge in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
			local line = cell:CreateTexture(nil, "BORDER")
			if edge == "TOP" or edge == "BOTTOM" then
				line:SetPoint(edge .. "LEFT")
				line:SetPoint(edge .. "RIGHT")
				line:SetHeight(2)
			else
				line:SetPoint("TOP" .. edge)
				line:SetPoint("BOTTOM" .. edge)
				line:SetWidth(2)
			end
			table.insert(cell.edges, line)
		end
		cell.cooldown = CreateFrame("Cooldown", nil, cell, "CooldownFrameTemplate")
		cell.cooldown:SetAllPoints(cell.icon)
		cell.cooldown:SetDrawEdge(false)
		cell.cooldown:SetDrawBling(false)
		cell.cooldown:SetHideCountdownNumbers(true)
		cell.cooldown:Hide()
		-- (Marks and numbers above the swipe.)
		local over = CreateFrame("Frame", nil, cell)
		over:SetAllPoints()
		over:SetFrameLevel(cell.cooldown:GetFrameLevel() + 1)
		-- (Focus: the window's 2 px gold edge, outside the cell with a 2 px dark gap, so it never
		-- sits on a quality edge and reads stronger than any of them; group 4 review. GAP is 8, so
		-- the ring fits between cells.)
		local ring = CreateFrame("Frame", nil, over)
		ring:SetPoint("TOPLEFT", -4, 4)
		ring:SetPoint("BOTTOMRIGHT", 4, -4)
		local gap = CreateFrame("Frame", nil, over)
		gap:SetPoint("TOPLEFT", -2, 2)
		gap:SetPoint("BOTTOMRIGHT", 2, -2)
		local gold, dark = UI.Outline(ring, 2), UI.Outline(gap, 2, { 0.02, 0.02, 0.02, 1 })
		cell.selected = {
			SetShown = function(_, shown)
				gold:SetShown(shown)
				dark:SetShown(shown)
			end,
			IsShown = function() return gold:IsShown() end,
		}
		-- (Gold is focus only: the new-item dot is blue; redesign group 4.)
		cell.new = UI.Fill(over:CreateTexture(nil, "OVERLAY"), C.blue)
		cell.new:SetSize(9, 9)
		cell.new:SetPoint("TOPLEFT", 4, -4)
		cell.quest = UI.Text(over, "GameFontNormalLarge", C.yellow)
		cell.quest:SetPoint("TOPRIGHT", -5, -3)
		cell.quest:SetText("!")
		cell.junk = over:CreateTexture(nil, "OVERLAY")
		cell.junk:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
		cell.junk:SetSize(12, 12)
		cell.junk:SetPoint("BOTTOMLEFT", 4, 4)
		cell.count = UI.Text(over, "NumberFontNormal", C.text)
		cell.count:SetPoint("BOTTOMRIGHT", -4, 4)
		cell.count:SetJustifyH("RIGHT")
		cell.time = UI.Text(over, "GameFontHighlightSmall", C.text)
		cell.time:SetPoint("CENTER")
		frame.cells[index] = cell
	end
	frame.gridScroll = UI.ScrollBar(rows, rows)
	frame.empty = UI.Text(frame, "GameFontHighlight", C.muted)
	frame.empty:SetPoint("TOP", 0, -(TOP + TABS + HEAD + 40))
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
	-- (The footer sits on the prompt line, however many rows it takes: on two rows the money
	-- was drawn over L2 R2 Tab. the author, 10 Dec.)
	foot:ClearAllPoints()
	foot:SetPoint("BOTTOMLEFT", frame.hints, "TOPLEFT")
	foot:SetPoint("BOTTOMRIGHT", frame.hints, "TOPRIGHT")
	frame.hints.grow = function(extra)
		if extra ~= extraH then
			extraH = extra
			frame:SetHeight(H + extra)
		end
	end

	-- The item menu, over the list's right side.
	local menu = CreateFrame("Frame", nil, frame)
	UI.Name(menu, "bags.menu")
	menu:SetSize(300, 44 + #MENU * ROW_H)
	menu:SetPoint("TOPRIGHT", -S.pad, -(TOP + TABS + HEAD))
	menu:SetFrameLevel(frame:GetFrameLevel() + 20)
	UI.Background(menu, C.panel)
	menu.title = UI.Text(menu, "GameFontNormal", C.text)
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
		Bags.Place()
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
		-- (At a vendor the vendor stays open: its window comes back. A press that leaves also
		-- closes it, as the game: PadKeys below.)
		if vendorAside then
			Bags.GameVendor(false)
		end
	end)

	use = CreateFrame("Button", "FamiliarPadBagUse", UIParent, "SecureActionButtonTemplate")
	use:RegisterForClicks("AnyDown")
	use:SetAttribute("useOnKeyDown", true)
	use:Hide()
	-- (Cross only uses the item when Bags.Pad says so. Its PreClick runs before the click reads
	-- type1, so a Cross that chose in the item menu, its Destroy box or Bind finds no action:
	-- the author saw Inspect equip the item, 10 Dec.)
	-- A press that leaves the vendor (Circle, Options) also clicks the game's own close button on
	-- the vendor's window, from the same secure button: the window closes as the game, as if
	-- the player had clicked it. (Closing it from FamiliarPad's code, CloseMerchant, ran the game's
	-- window and controller code as FamiliarPad's: GAME_FACTS, taint.)
	UI.PadKeys(frame, use, "bottom", function(spot)
		local go = Bags.Pad(spot)
		if InCombatLockdown() then
			return
		end
		if spot == "bottom" then
			if go then
				PointUse()
			else
				use:SetAttribute("type1", nil)
				use:SetAttribute("item1", nil)
			end
		elseif spot then
			local leave = ns.atVendor and not frame:IsShown() and _G.MerchantFrameCloseButton and true or nil
			use:SetAttribute("type-" .. spot, leave and "macro" or nil)
			use:SetAttribute("macrotext-" .. spot, leave and Bags.VENDOR_CLOSE or nil)
		end
	end)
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
	state.stable = false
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
-- a second while any item has one (nothing runs while none does, or the bag is closed).
local counting
local function Cooldowns()
	if not (frame and frame:IsShown()) then
		return false
	end
	local any = false
	for _, cell in ipairs(frame.cells) do
		if cell:IsShown() and cell.entry and DrawCooldown(cell) then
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
-- pointer went looking for the window's buttons while FamiliarPad's list was up (the author, 8 Dec).
-- The game has a mark for it (blizzard_gamepadsmartnavigation/utility.lua:
-- SmartNavigation_MarkFrameIgnored, a frame and all its children; _ClearIgnoreStatus undoes it).
local function GameVendor(aside)
	if not MerchantFrame then
		return
	end
	vendorAside = aside and true or false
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
-- FamiliarPad's opens on Sell; leaving the vendor closes it.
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

-- The game's bags open FamiliarPad's bags instead, when Use FamiliarPad's Bags is on: every way the
-- game toggles them (containerframe.lua: ToggleAllBags, the Open All Bags key; ToggleBackpack;
-- ToggleBag, which is what a click of the game's backpack button calls, and so FamiliarPad's own
-- Open All Bags action: the author, 9 Dec, "opens the default bags, and not the FamiliarPad ones"). The
-- game's own bag frames are closed again in the same frame, before they are drawn.
-- (After the game's function, never in place of it: Bagnon swaps the game's nine bag functions
-- for its own (Wildpants autoDisplay.lua), which makes every caller run as an add-on; the game
-- then refuses protected things from them. A hook after the call leaves the game's code its own.)
-- At a vendor the game opens its bags itself (merchantframe.lua OpenAllBags(self)): they close
-- again, FamiliarPad's vendor view is the bag there. Mail, the bank, the auction house and trade
-- keep the game's bags, which those windows use. In a fight the game's bags show.
ns.AfterLoad(function()
	local function Mine()
		return ns.db.bags.use and ns.Active() and not InCombatLockdown()
	end
	local function CloseGame()
		if CloseAllBags then
			CloseAllBags()
		end
	end
	-- (The game's functions call each other, ToggleBackpack calling ToggleBag: one press is
	-- one toggle, the first of them in a frame.)
	local toggledAt
	local function Toggled()
		if not Mine() then
			return
		end
		CloseGame()
		local now = GetTime()
		if toggledAt == now then
			return
		end
		toggledAt = now
		-- (At a vendor FamiliarPad's bag is the vendor view, already open: the key closes nothing.)
		if not ns.atVendor then
			Bags.Toggle()
		end
	end
	for _, name in ipairs({ "ToggleAllBags", "ToggleBackpack" }) do
		if _G[name] then
			hooksecurefunc(name, Toggled)
		end
	end
	if _G.ToggleBag then
		hooksecurefunc("ToggleBag", function(id)
			-- (The bags a character carries, 0 to 4; not the keyring or a bank bag.)
			if type(id) == "number" and id >= 0 and id <= (NUM_BAG_SLOTS or 4) then
				Toggled()
			end
		end)
	end
	if _G.OpenAllBags then
		hooksecurefunc("OpenAllBags", function(opener)
			if opener and opener == _G.MerchantFrame and Mine() then
				CloseGame()
			end
		end)
	end
end)

-- The game's Gamepad mode goes off: the vendor's own window is the game's again.
ns.Listen("ACTIVE_CHANGED", function(_, on)
	if not on and vendorAside then
		GameVendor(false)
	end
end)

ns.Command("bags", function()
	if not ns.Asleep() then
		Bags.Toggle()
	end
end, "open FamiliarPad's bags")
