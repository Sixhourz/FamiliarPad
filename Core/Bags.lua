-- Bags: what is in them, one row per item (one cell in the grid, UI/Bags.lua). Stacks of the same
-- item add up wherever they sit (12 Conjured Bread in three bags is one row of 12). Each row knows its slots, its group
-- (Gear, Use, Trade, Quest, Other, Junk), whether the game marks it new, and what a vendor pays.
-- Junk is every grey item plus anything marked as junk (FamiliarPadDB.bags.junk[itemID]).
-- At a vendor: Sell Junk, Repair All, Buy and Buyback, all with the game's own functions.

local _, ns = ...

ns.defaults.bags = { use = true, autoSell = false, autoRepair = false, junk = {}, last = nil,
	where = "middle", -- Interface › Bags › Position: "left", "middle", "right", "bottomright" or "edit"
	at = nil, -- { x, y }: where Edit Mode put them (their middle, from the middle of the screen)
	scale = 1 } -- Size

ns.BAG_GROUPS = { "Gear", "Use", "Trade", "Quest", "Other", "Junk" }
ns.BAG_TABS = { "All", "Gear", "Use", "Trade", "Quest", "Junk" }

-- Item class numbers (Enum.ItemClass) to a group.
local CLASS_GROUP = {
	[2] = "Gear", [4] = "Gear", -- weapon, armor
	[0] = "Use", [15] = "Use", -- consumable, miscellaneous (Hearthstone)
	[5] = "Trade", [7] = "Trade", [9] = "Trade", -- reagent, trade goods, recipe
	[12] = "Quest",
}

function ns.BagList()
	local last = NUM_BAG_SLOTS or 4
	local list = {}
	for bag = 0, last do
		table.insert(list, bag)
	end
	return list
end

function ns.IsJunk(itemID, quality)
	return quality == 0 or ns.db.bags.junk[itemID] == true
end

local function ItemOf(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if not info or not info.itemID then
		return nil
	end
	return info
end

-- Every item in the bags: a list of rows, sorted by group then name.
function ns.BagItems()
	local byID, rows = {}, {}
	for _, bag in ipairs(ns.BagList()) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local info = ItemOf(bag, slot)
			if info then
				local row = byID[info.itemID]
				if not row then
					local name, _, quality, _, _, _, _, _, _, _, sell = C_Item.GetItemInfo(info.hyperlink or info.itemID)
					local classID = select(6, C_Item.GetItemInfoInstant(info.itemID))
					quality = info.quality or quality
					row = {
						itemID = info.itemID, link = info.hyperlink, name = name or info.itemName or ("item " .. info.itemID),
						icon = info.iconFileID, quality = quality, count = 0, slots = {}, sell = sell or 0,
						classID = classID, noValue = info.hasNoValue,
					}
					local questInfo = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(bag, slot)
					if questInfo and (questInfo.isQuestItem or questInfo.questID) then
						row.group = "Quest"
					elseif ns.IsJunk(info.itemID, quality) then
						row.group = "Junk"
					else
						row.group = CLASS_GROUP[classID] or "Other"
					end
					byID[info.itemID] = row
					table.insert(rows, row)
				end
				row.count = row.count + (info.stackCount or 1)
				table.insert(row.slots, { bag, slot })
				if C_NewItems and C_NewItems.IsNewItem and C_NewItems.IsNewItem(bag, slot) then
					row.new = true
				end
			end
		end
	end
	local order = {}
	for index, group in ipairs(ns.BAG_GROUPS) do
		order[group] = index
	end
	table.sort(rows, function(a, b)
		if a.group ~= b.group then
			return order[a.group] < order[b.group]
		end
		return a.name < b.name
	end)
	return rows
end

-- Each bag's free and total slots, for the bag bar.
function ns.BagSpace()
	local list = {}
	for _, bag in ipairs(ns.BagList()) do
		local total = C_Container.GetContainerNumSlots(bag) or 0
		if total > 0 then
			table.insert(list, { bag = bag, free = C_Container.GetContainerNumFreeSlots(bag) or 0, total = total })
		end
	end
	return list
end

function ns.MarkJunk(itemID, on)
	ns.db.bags.junk[itemID] = on and true or nil
	ns.Log("ui", "%s %s as junk", on and "marked" or "unmarked", tostring(itemID))
end

-- Junk to sell: rows and the money they bring.
function ns.JunkToSell(rows)
	local junk, money = {}, 0
	for _, row in ipairs(rows or ns.BagItems()) do
		if row.group == "Junk" and not row.noValue and row.sell > 0 then
			table.insert(junk, row)
			money = money + row.sell * row.count
		end
	end
	return junk, money
end

-- Sells every junk item (a vendor must be open). Anything sold by mistake is in Buyback.
function ns.SellJunk()
	if not ns.atVendor then
		return 0
	end
	local junk, money = ns.JunkToSell()
	local sold = 0
	for _, row in ipairs(junk) do
		for _, at in ipairs(row.slots) do
			C_Container.UseContainerItem(at[1], at[2])
			sold = sold + 1
		end
	end
	ns.Log("ui", "Sell Junk: %d items for %d copper", sold, money)
	return sold, money
end

function ns.SellRow(row)
	if not ns.atVendor or not row or row.noValue then
		return false
	end
	for _, at in ipairs(row.slots) do
		C_Container.UseContainerItem(at[1], at[2])
	end
	ns.Log("ui", "sold %s x%d", row.name, row.count)
	return true
end

-- What Repair All Items costs now, or nil when this vendor can't repair or nothing needs it.
function ns.RepairCost()
	if not (ns.atVendor and CanMerchantRepair and CanMerchantRepair()) then
		return nil
	end
	local cost, needed = GetRepairAllCost()
	if needed and cost and cost > 0 then
		return cost
	end
end

function ns.RepairAll()
	local cost = ns.RepairCost()
	if not cost then
		return false
	end
	RepairAllItems()
	ns.Log("ui", "Repair All Items: %d copper", cost)
	return true
end

-- The vendor's own lists. Buy: { index, name, icon, price, quantity, link }.
function ns.VendorItems()
	local list = {}
	for index = 1, GetMerchantNumItems and GetMerchantNumItems() or 0 do
		local info
		if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
			info = C_MerchantFrame.GetItemInfo(index)
		end
		if info then
			table.insert(list, { index = index, name = info.name, icon = info.texture, price = info.price or 0,
				quantity = info.stackCount or 1, link = GetMerchantItemLink(index), usable = info.isUsable })
		else
			local link = GetMerchantItemLink(index)
			local name = link and (C_Item.GetItemInfo(link)) or (link and link:match("%[(.-)%]"))
			table.insert(list, { index = index, name = name or "?", price = 0, quantity = 1, link = link })
		end
	end
	return list
end

function ns.BuybackItems()
	local list = {}
	for index = 1, GetNumBuybackItems and GetNumBuybackItems() or 0 do
		local name, icon, price, quantity = GetBuybackItemInfo(index)
		if name then
			table.insert(list, { index = index, name = name, icon = icon, price = price or 0, quantity = quantity or 1,
				link = GetBuybackItemLink and GetBuybackItemLink(index) })
		end
	end
	return list
end

ns.On("MERCHANT_SHOW", function()
	ns.atVendor = true
	if ns.db.bags.autoSell then
		ns.SellJunk()
	end
	if ns.db.bags.autoRepair then
		ns.RepairAll()
	end
	ns.Send("VENDOR_CHANGED", true)
end)
ns.On("MERCHANT_CLOSED", function()
	ns.atVendor = false
	ns.Send("VENDOR_CHANGED", false)
end)

-- Put in Ring (the bag's item menu): adds the action to the player's own ring Items, made the
-- first time. 12 slices at most; out of a fight only.
ns.ITEMS_RING = "items"
function ns.PutInRing(action)
	if InCombatLockdown() then
		return false
	end
	local ring = ns.char.rings[ns.ITEMS_RING]
	if not ring then
		ring = { name = "Items", slices = {} }
		ns.char.rings[ns.ITEMS_RING] = ring
	end
	for _, slice in ipairs(ring.slices) do
		if slice.kind == action.kind and slice.id == action.id then
			return true
		end
	end
	if #ring.slices >= 12 then
		return false
	end
	table.insert(ring.slices, action)
	ns.RebuildRings("put in ring")
	return true
end
