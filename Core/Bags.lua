-- Bags: what is in them, one row per item. Stacks of the same item add up wherever they sit (12
-- Conjured Bread in three bags is one row of 12). Each row knows its slots, its group (Gear, Use,
-- Trade, Quest, Other, Junk), whether the game marks it new, and what a vendor pays. Junk is every
-- grey item plus anything marked as junk by FamiliarPad's old bag window (FamiliarPadDB.bags.junk).
-- At a vendor, on their own when switched on: Sell Junk and Repair All, with the game's functions.
-- The bag itself is the game's (UI/GameBags.lua).

local _, ns = ...

ns.defaults.bags = { look = true, autoSell = false, autoRepair = false, junk = {}, last = nil,
	-- Interface › Bags › Position: "bottomright" (where the game puts them), "left", "middle", "right" or "edit"
	where = "bottomright",
	at = nil, -- { x, y }: where Edit Mode put them (their middle, from the middle of the screen)
	scale = 1 } -- Size

ns.BAG_GROUPS = { "Gear", "Use", "Trade", "Quest", "Other", "Junk" }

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

-- (With the game's Gamepad mode off, nothing is sold or repaired on its own: the lifecycle, the author
-- 14 Dec "Everything off". A vendor closed while off is not heard, so off forgets the vendor; on with a
-- vendor open, only the flag comes back, read from the vendor's window: nothing is sold or repaired then.)
local part = ns.Part("VendorAuto")
function part.Enable()
	ns.atVendor = MerchantFrame ~= nil and MerchantFrame:IsShown() or false
end
function part.Disable()
	ns.atVendor = false
end
part.On("MERCHANT_SHOW", function()
	ns.atVendor = true
	if ns.db.bags.autoSell then
		ns.SellJunk()
	end
	if ns.db.bags.autoRepair then
		ns.RepairAll()
	end
end)
part.On("MERCHANT_CLOSED", function()
	ns.atVendor = false
end)
