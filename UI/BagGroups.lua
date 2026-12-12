-- Bags: items in order of kind (the author, 12 Dec 9:25 AM: "I would like the bag groups to be in"; board
-- BagGroups, way B; spec doc, "Bags: items grouped by kind").
--
-- The game's own bag, the same grid and the same size: FamiliarPad only changes which cell sits on
-- which place of the game's grid. Equipment first, then Consumables, Trade Goods, Quest, Other, Junk,
-- the free slots, and the bag pictures last. A gold line marks where each kind starts, every other
-- kind has a warm tint, and the title band names the kind the pointer is on.
--
-- Promises:
--  1. Group Items Off: the bag is exactly the game's (every cell back on the place the game gave it).
--  2. Every cell the game laid out is on the grid once: the places are the game's own, only dealt
--     out in another order. No cell is made, hidden, shown or resized; none of the game's fields is
--     written.
--  3. Every press stays the game's.
--  4. The places are the game's, so the pointer's grid has the game's own shape.
--  5. An item picked up, sold or used up: arranged again before the game rebuilds the pointer's
--     grid; a slot emptied under the pointer stays where it was until the pointer leaves it.
--  6. In a fight nothing is placed if the cells are protected; arranged when the fight ends.
--  7. With BagPad loaded, nothing is arranged.
--
-- Facts (containerframe.lua 5613773; GAME_FACTS "The game's bags"): the game lays the cells and the
-- bag pictures (GamepadBagBar:GetBagButton) out in ContainerFrameMixin:UpdateItemLayout, one anchor
-- each on a grid from the bottom right, and rebuilds the pointer's grid in UpdateSearchBox
-- (SmartNavigation:RefreshButtonGroups), which Update calls right after UpdateFilterIcon. BagPad
-- Forever 1.5.4 (MIT, read for facts) places the same cells again in post-hooks of both, so the
-- rebuilt grid matches. A cell of a bag folded on the bag bar (its picture's isCollapsed) is not laid
-- out by the game and is left alone here.

local _, ns = ...
local UI = ns.UI

local Groups = {}
UI.BagGroups = Groups

ns.defaults.bags.group = "off"

local ORDER = { "equipment", "consumables", "trade", "quest", "other", "junk", "free", "bags" }
local NAMES = { equipment = "Equipment", consumables = "Consumables", trade = "Trade Goods", quest = "Quest",
	other = "Other", junk = "Junk", free = "Free", bags = "Bags" }
local RANK = {}
for index, kind in ipairs(ORDER) do
	RANK[kind] = index
end
Groups.ORDER, Groups.NAMES = ORDER, NAMES

-- The game's item classes (Enum.ItemClass) by kind; the rest is Other.
local CLASS = { [2] = "equipment", [4] = "equipment", [0] = "consumables", [3] = "trade", [5] = "trade", [7] = "trade",
	[8] = "trade", [9] = "trade", [12] = "quest" }
local KEYRING = -2
local TINT = { 0.94, 0.71, 0.30, 0.22 }

local home = setmetatable({}, { __mode = "k" }) -- a cell or bag picture -> the one anchor the game gave it
local marks = setmetatable({}, { __mode = "k" }) -- -> FamiliarPad's line and tint on it
local kindOf = setmetatable({}, { __mode = "k" }) -- -> its kind as last arranged
local arranged, pending, summary = false, false, nil

local function Bag()
	return UI.GameBags and UI.GameBags.Frame()
end

function Groups.On()
	if not (ns.db and ns.db.bags and ns.db.bags.group == "kind" and ns.Active and ns.Active()) then
		return false
	end
	return not (UI.BagMenu and UI.BagMenu.BagPadOn and UI.BagMenu.BagPadOn())
end

-- The bag pictures the game lays out with the cells, by bag.
local function Pictures()
	local bar = rawget(_G, "GamepadBagBar")
	local list = {}
	if type(bar) ~= "table" or type(bar.GetBagButton) ~= "function" then
		return list
	end
	local last = rawget(_G, "NUM_TOTAL_BAG_FRAMES") or 5
	for bag = 0, last do
		local ok, button = pcall(bar.GetBagButton, bar, bag)
		if ok and type(button) == "table" then
			list[bag] = button
		end
	end
	local ok, button = pcall(bar.GetBagButton, bar, KEYRING)
	if ok and type(button) == "table" then
		list[KEYRING] = button
	end
	return list
end

-- What the game laid out, in the bags' own order: each bag's cells by slot, the keyring's last,
-- then the bag pictures.
local function Laid()
	local bag = Bag()
	local pictures = Pictures()
	local list = {}
	for _, cell in ipairs(UI.GameBags.Cells()) do
		local id = cell.GetBagID and cell:GetBagID()
		local picture = id and pictures[id]
		if id and not (picture and picture.isCollapsed == true) then
			table.insert(list, cell)
		end
	end
	local function Key(cell)
		local id = cell:GetBagID()
		return (id == KEYRING and 100 or id) * 1000 + (cell:GetID() or 0)
	end
	table.sort(list, function(a, b) return Key(a) < Key(b) end)
	local icons = {}
	for id, picture in pairs(pictures) do
		table.insert(icons, { id == KEYRING and 100 or id, picture })
	end
	table.sort(icons, function(a, b) return a[1] < b[1] end)
	return list, icons, bag
end

local function Pointed()
	local nav = rawget(_G, "SmartNavigation")
	local ok, button = pcall(function() return nav and nav.GetCurrentButton and nav:GetCurrentButton() end)
	return ok and button or nil
end

function Groups.Kind(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if not (info and info.itemID) then
		return "free"
	end
	if bag == KEYRING then
		return "other", info.itemID
	end
	if info.quality == 0 then
		return "junk", info.itemID
	end
	local class = select(6, C_Item.GetItemInfoInstant(info.itemID))
	return CLASS[class] or "other", info.itemID
end

-- The game's fresh layout: each thing's one anchor, as the game set it. Read only.
local function Record()
	local cells, icons = Laid()
	local function Take(object)
		if object.GetNumPoints and object:GetNumPoints() == 1 then
			home[object] = { object:GetPoint(1) }
		else
			home[object] = nil
		end
	end
	for _, cell in ipairs(cells) do
		Take(cell)
	end
	for _, entry in ipairs(icons) do
		Take(entry[2])
	end
	arranged = false
end

local function Marks(object)
	local mine = marks[object]
	if not mine then
		mine = {}
		mine.tint = object:CreateTexture(nil, "BACKGROUND", nil, -8)
		mine.tint:SetColorTexture(TINT[1], TINT[2], TINT[3], TINT[4])
		mine.tint:SetPoint("TOPLEFT", -3, 3)
		mine.tint:SetPoint("BOTTOMRIGHT", 3, -3)
		mine.line = object:CreateTexture(nil, "OVERLAY", nil, 3)
		mine.line:SetColorTexture(1, 0.82, 0, 1)
		mine.line:SetPoint("TOPLEFT", -4, 1)
		mine.line:SetPoint("BOTTOMLEFT", -4, -1)
		mine.line:SetWidth(2)
		marks[object] = mine
		-- The band names the kind the pointer is on (the game runs a button's OnEnter as it lands).
		if object.HookScript then
			ns.HookScript(object, "OnEnter", function(self)
				if arranged and kindOf[self] and UI.GameBags.Note then
					UI.GameBags.Note(NAMES[kindOf[self]])
				end
			end)
		end
	end
	return mine
end

local function Unmark()
	for _, mine in pairs(marks) do
		mine.tint:Hide()
		mine.line:Hide()
	end
	if UI.GameBags.Note then
		UI.GameBags.Note(nil)
	end
end

local function Protected(list)
	for _, object in ipairs(list) do
		if object.IsProtected and object:IsProtected() then
			return true
		end
	end
	return false
end

-- Every cell back on the place the game gave it.
local function Restore()
	if not arranged then
		Unmark()
		return
	end
	local cells, icons = Laid()
	local all = {}
	for _, cell in ipairs(cells) do
		table.insert(all, cell)
	end
	for _, entry in ipairs(icons) do
		table.insert(all, entry[2])
	end
	if InCombatLockdown() and Protected(all) then
		pending = true
		return
	end
	for _, object in ipairs(all) do
		local point = home[object]
		if point then
			object:ClearAllPoints()
			object:SetPoint(point[1], point[2], point[3], point[4], point[5])
		end
	end
	arranged, summary = false, nil
	wipe(kindOf)
	Unmark()
	ns.Log("ui", "bag groups: the game's order again")
end

function Groups.Arrange()
	local bag = Bag()
	if not (bag and bag.IsShown and bag:IsShown()) then
		return
	end
	if not Groups.On() then
		Restore()
		return
	end
	local cells, icons = Laid()
	-- The game's grid: the anchor most cells have (containerframe.lua GetInitialItemAnchor: one point each
	-- on the money line). A cell or bag picture the game did not put on it (seen 12 Dec, the author's
	-- first try: 72 things found, fewer laid out; a picture of a bag that isn't there keeps the bag bar's
	-- own anchor) is left alone, as the game left it.
	local votes, grid, most = {}, nil, 0
	local function Sign(point)
		return ("%s|%s|%s"):format(tostring(point[1]), tostring(point[2]), tostring(point[3]))
	end
	for _, cell in ipairs(cells) do
		local point = home[cell]
		if point then
			local sign = Sign(point)
			votes[sign] = (votes[sign] or 0) + 1
			if votes[sign] > most then
				grid, most = sign, votes[sign]
			end
		end
	end
	local function OnGrid(object)
		local point = home[object]
		return point ~= nil and Sign(point) == grid and (not object.IsShown or object:IsShown())
	end
	local kept, keptIcons, left = {}, {}, 0
	for _, cell in ipairs(cells) do
		if OnGrid(cell) then
			table.insert(kept, cell)
		else
			left = left + 1
		end
	end
	for _, entry in ipairs(icons) do
		if OnGrid(entry[2]) then
			table.insert(keptIcons, entry)
		else
			left = left + 1
		end
	end
	cells, icons = kept, keptIcons
	local all, places, taken = {}, {}, {}
	for _, cell in ipairs(cells) do
		table.insert(all, cell)
	end
	for _, entry in ipairs(icons) do
		table.insert(all, entry[2])
	end
	-- (Two things on one place: not a layout known here. Nothing is touched.)
	for _, object in ipairs(all) do
		local point = home[object]
		local spot = ("%d,%d"):format(math.floor((point[4] or 0) + 0.5), math.floor((point[5] or 0) + 0.5))
		if taken[spot] then
			if summary ~= "unknown" then
				summary = "unknown"
				ns.Log("ui", "bag groups: two things on one place of the game's grid (%s; %d things, %d left alone): left as the game's", spot, #all, left)
			end
			return
		end
		taken[spot] = true
		table.insert(places, point)
	end
	if left ~= Groups.left then
		Groups.left = left
		ns.Log("ui", "bag groups: %d cells and %d bag pictures on the game's grid, %d not on it and left alone", #cells, #icons, left)
	end
	if #all == 0 then
		return
	end
	if InCombatLockdown() and Protected(all) then
		pending = true
		return
	end
	pending = false
	-- Reading order: the top row first, each row from the left.
	table.sort(places, function(a, b)
		if math.abs((a[5] or 0) - (b[5] or 0)) > 0.5 then
			return (a[5] or 0) > (b[5] or 0)
		end
		return (a[4] or 0) < (b[4] or 0)
	end)
	-- The order: by kind; in a kind the same item's stacks side by side, else the bags' own order.
	local pointed = Pointed()
	local entries, first, counts = {}, {}, {}
	for index, cell in ipairs(cells) do
		local kind, id = Groups.Kind(cell:GetBagID(), cell:GetID())
		-- (A slot emptied under the pointer stays in its kind until the pointer leaves: no jump.)
		if kind == "free" and cell == pointed and kindOf[cell] and kindOf[cell] ~= "free" then
			kind = kindOf[cell]
		end
		local key = id and (kind .. id)
		if key and not first[key] then
			first[key] = index
		end
		table.insert(entries, { object = cell, kind = kind, at = key and first[key] or index, index = index })
	end
	table.sort(entries, function(a, b)
		if RANK[a.kind] ~= RANK[b.kind] then
			return RANK[a.kind] < RANK[b.kind]
		end
		if a.at ~= b.at then
			return a.at < b.at
		end
		return a.index < b.index
	end)
	for _, entry in ipairs(icons) do
		table.insert(entries, { object = entry[2], kind = "bags" })
	end
	local last, band = nil, 0
	for index, entry in ipairs(entries) do
		local object, place = entry.object, places[index]
		object:ClearAllPoints()
		object:SetPoint(place[1], place[2], place[3], place[4], place[5])
		kindOf[object] = entry.kind
		counts[entry.kind] = (counts[entry.kind] or 0) + 1
		local mine = Marks(object)
		if entry.kind ~= last then
			band = band + 1
		end
		mine.line:SetShown(entry.kind ~= last)
		mine.tint:SetShown(band % 2 == 0)
		last = entry.kind
	end
	arranged = true
	local parts = {}
	for _, kind in ipairs(ORDER) do
		if counts[kind] then
			table.insert(parts, ("%s %d"):format(NAMES[kind], counts[kind]))
		end
	end
	local text = table.concat(parts, ", ")
	if text ~= summary then
		summary = text
		ns.Log("ui", "bag groups: %s", text)
	end
	if pointed and kindOf[pointed] and UI.GameBags.Note then
		UI.GameBags.Note(NAMES[kindOf[pointed]])
	end
end

-- Interface › Bags › Group Items.
function Groups.Set(value)
	ns.db.bags.group = value == "kind" and "kind" or "off"
	ns.Log("ui", "bags group = %s", ns.db.bags.group)
	Groups.Arrange()
end

-- For /fpad check.
function Groups.Line()
	if not (ns.db and ns.db.bags and ns.db.bags.group == "kind") then
		return "Off (the game's order)"
	end
	if not Groups.On() then
		return "By Kind, but left to BagPad or the controller interface is off"
	end
	if summary == "unknown" then
		return "By Kind, but the game's layout is not the one known: left as the game's"
	end
	return "By Kind: " .. (summary or "not arranged yet (open the bag)") .. (pending and "; waiting for the fight to end" or "")
end

-- (For the tests.)
function Groups.KindOf(object) return kindOf[object] end
function Groups.Marks(object) return marks[object] end
function Groups.Arranged() return arranged end

ns.AfterLoad(function()
	local bag = Bag()
	if not bag then
		return
	end
	if type(bag.UpdateItemLayout) == "function" then
		ns.Hook(bag, "UpdateItemLayout", function()
			Record()
			Groups.Arrange()
		end)
	end
	if type(bag.UpdateFilterIcon) == "function" then
		ns.Hook(bag, "UpdateFilterIcon", function() Groups.Arrange() end)
	end
end)

ns.On("PLAYER_REGEN_ENABLED", function()
	if pending then
		Groups.Arrange()
	end
end)

ns.Listen("ACTIVE_CHANGED", function() Groups.Arrange() end)
