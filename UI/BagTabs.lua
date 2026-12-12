-- Bags: tabs by kind on the game's own bag (the author, 12 Dec 10:12 AM: "I was looking for tabbed groups";
-- board BagTabs, OK'd 10:28 AM "Build it as drawn"; spec doc, "Bags: tabs by kind").
--
-- The old bag window's tabs, All, Gear, Use, Trade, Quest, Junk, stand on top of the game's bag in a
-- frame of FamiliarPad's own (on UIParent, never a child of the bag: the game builds its pointer's
-- grid from the bag's children). {lb} / {rb} step through them while the bag has the controller
-- (UI/GameBind.lua takes the two keys, as it takes {top} for the item menu); {lt} / {rt} stay the
-- game's, between its windows.
--
-- The promises (tests/test_bagtabs.lua):
--  1. All is the game's bag exactly: every cell and bag picture on the place the game gave it. The bag
--     opens on All every time.
--  2. Another tab shows the items of its kind only, on the game's own places from the top left, in the
--     bags' order. The bag keeps its size.
--  3. Every other cell and the bag pictures are left with no anchor: the game's own way for the slots
--     of a bag folded on its bag bar (containerframe.lua UpdateItemLayout lays out only the others), so
--     not drawn and no stop for the pointer. Nothing of the game's is hidden, shown or re-parented.
--  4. A tab shows its name only, no number; an empty one is dimmed and stepped over.
--  5. Only things the game put on its grid are touched (the anchor most cells have); the rest is left.
--  6. Protected cells are not placed in a fight: the keys are the game's then and the tab stays.
--  7. Item Tabs Off (Interface › Bags; Off at first), FamiliarPad off, or BagPad on: no tabs, the game's bag.
--  8. /fpad check says the tab, the counts, and whether the game drew its bag again after the last step.
--
-- Unproven until seen in the game (docs/GAME_FACTS.md): that the pointer walks a tab's items cleanly.
-- The pointer's grid is the game's and is built again only in the game's own Update; FamiliarPad never
-- calls it. After a step it asks the game one harmless thing (C_NewItems.RemoveNewItem on a slot that
-- isn't new) whose event, BAG_NEW_ITEMS_UPDATED, makes the game run its own Update; the log says
-- whether that event came.
local _, ns = ...
local UI = ns.UI

local Tabs = {}
UI.BagTabs = Tabs

-- Off at first (the author, 12 Dec 2:00 PM, in the game: on a tab the pointer walked onto cells that were no longer
-- there and vanished). The pointer's grid is the game's and was not built again after a step: the ask below
-- got no answer from the game. Until a clean way to have the game build it is found (/fpad probe bag tries
-- the candidates), the tabs are a switch for trying only. (A new key: the first one was saved On.)
ns.defaults.bags.itemTabs = false

local ORDER = { "all", "gear", "use", "trade", "quest", "junk" }
local NAMES = { all = "All", gear = "Gear", use = "Use", trade = "Trade", quest = "Quest", junk = "Junk" }
Tabs.ORDER, Tabs.NAMES = ORDER, NAMES
-- The game's item classes (Enum.ItemClass) by tab; the rest shows on All only.
local CLASS = { [2] = "gear", [4] = "gear", [0] = "use", [3] = "trade", [5] = "trade", [7] = "trade", [9] = "trade", [12] = "quest" }
local KEYRING = -2
local LEFT = rawget(_G, "GAMEPAD_SHOULDER_LEFT") or "PADLSHOULDER"
local RIGHT = rawget(_G, "GAMEPAD_SHOULDER_RIGHT") or "PADRSHOULDER"
Tabs.KEYS = { LEFT, RIGHT }

local home = setmetatable({}, { __mode = "k" }) -- a cell or bag picture -> the one anchor the game gave it
local current, arranged, pending = "all", false, false
local counts, facts = {}, {}
local strip

local function Bag()
	return UI.GameBags and UI.GameBags.Frame()
end

function Tabs.On()
	if not (ns.db and ns.db.bags and ns.db.bags.itemTabs == true and ns.Active and ns.Active()) then
		return false
	end
	return not (UI.BagMenu and UI.BagMenu.BagPadOn and UI.BagMenu.BagPadOn())
end

-- Whether {lb} / {rb} are FamiliarPad's now (UI/GameBind.lua asks on every change of the game's stack).
function Tabs.Wanted()
	local bag = Bag()
	if not (Tabs.On() and bag and bag:IsShown()) or InCombatLockdown() then
		return false
	end
	if (UI.BagMenu and UI.BagMenu.IsOpen()) or (UI.QuickBind and UI.QuickBind.IsOpen()) then
		return false
	end
	return UI.GameBags.HasPad()
end

-- The bag pictures the game lays out with the cells.
local function Pictures()
	local bar = rawget(_G, "GamepadBagBar")
	local list, folded = {}, {}
	if type(bar) ~= "table" or type(bar.GetBagButton) ~= "function" then
		return list, folded
	end
	local function Take(id)
		local ok, button = pcall(bar.GetBagButton, bar, id)
		if ok and type(button) == "table" then
			table.insert(list, button)
			folded[id] = button.isCollapsed == true
		end
	end
	for id = 0, rawget(_G, "NUM_TOTAL_BAG_FRAMES") or 5 do
		Take(id)
	end
	Take(KEYRING)
	return list, folded
end

-- The cells of every bag not folded, in the bags' own order (the keyring's last), and the pictures.
local function Laid()
	local pictures, folded = Pictures()
	local cells = {}
	for _, cell in ipairs(UI.GameBags.Cells()) do
		local id = cell.GetBagID and cell:GetBagID()
		if id and not folded[id] then
			table.insert(cells, cell)
		end
	end
	local function Key(cell)
		local id = cell:GetBagID()
		return (id == KEYRING and 100 or id) * 1000 + (cell:GetID() or 0)
	end
	table.sort(cells, function(a, b) return Key(a) < Key(b) end)
	return cells, pictures
end

-- The tab an item belongs on; nil for a free slot and for what shows on All only.
function Tabs.Kind(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if not (info and info.itemID) or bag == KEYRING then
		return nil
	end
	if info.quality == 0 then
		return "junk"
	end
	return CLASS[select(6, C_Item.GetItemInfoInstant(info.itemID))]
end

-- The game's fresh layout: each thing's one anchor, as the game set it. Read only.
local function Record()
	local cells, pictures = Laid()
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
	for _, picture in ipairs(pictures) do
		Take(picture)
	end
	arranged = false
end

local function Sign(point)
	return ("%s|%s|%s"):format(tostring(point[1]), tostring(point[2]), tostring(point[3]))
end

-- What the game put on its grid: the cells and pictures that carry the anchor most cells have
-- (GetInitialItemAnchor: one point each on the money line). The author's first try of the old Group
-- Items, 12 Dec: not every picture the bag bar gives is on it.
local function OnGrid()
	local cells, pictures = Laid()
	local votes, grid, most = {}, nil, 0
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
	local function Is(object)
		local point = home[object]
		return point ~= nil and Sign(point) == grid and (not object.IsShown or object:IsShown())
	end
	local kept, others = {}, {}
	for _, cell in ipairs(cells) do
		if Is(cell) then
			table.insert(kept, cell)
		end
	end
	for _, picture in ipairs(pictures) do
		if Is(picture) then
			table.insert(others, picture)
		end
	end
	return kept, others
end

local function Protected(list)
	for _, object in ipairs(list) do
		if object.IsProtected and object:IsProtected() then
			return true
		end
	end
	return false
end

local function Count()
	wipe(counts)
	for _, cell in ipairs((Laid())) do
		local kind = Tabs.Kind(cell:GetBagID(), cell:GetID())
		if kind then
			counts[kind] = (counts[kind] or 0) + 1
		end
	end
end

local Draw

-- Every cell and picture where the tab wants it. Runs after the game's own layout (the hooks at
-- the foot) and after a step.
function Tabs.Arrange()
	local bag = Bag()
	if not (bag and bag.IsShown and bag:IsShown()) then
		return
	end
	Count()
	if not Tabs.On() then
		current = "all"
	end
	local cells, pictures = OnGrid()
	local all = {}
	for _, cell in ipairs(cells) do
		table.insert(all, cell)
	end
	for _, picture in ipairs(pictures) do
		table.insert(all, picture)
	end
	if current == "all" and not arranged then
		pending = false
		Draw()
		return
	end
	if InCombatLockdown() and Protected(all) then
		pending = true
		Draw()
		return
	end
	pending = false
	if current == "all" then
		-- 1.
		for _, object in ipairs(all) do
			local point = home[object]
			object:ClearAllPoints()
			object:SetPoint(point[1], point[2], point[3], point[4], point[5])
		end
		arranged = false
		Draw()
		return
	end
	-- 2. The game's places in reading order: the top row first, each row from the left.
	local places = {}
	for _, object in ipairs(all) do
		table.insert(places, home[object])
	end
	table.sort(places, function(a, b)
		if math.abs((a[5] or 0) - (b[5] or 0)) > 0.5 then
			return (a[5] or 0) > (b[5] or 0)
		end
		return (a[4] or 0) < (b[4] or 0)
	end)
	local at = 0
	for _, cell in ipairs(cells) do
		cell:ClearAllPoints() -- 3.
		if Tabs.Kind(cell:GetBagID(), cell:GetID()) == current then
			at = at + 1
			local place = places[at]
			cell:SetPoint(place[1], place[2], place[3], place[4], place[5])
		end
	end
	for _, picture in ipairs(pictures) do
		picture:ClearAllPoints()
	end
	arranged = true
	Draw()
end

-- The strip: FamiliarPad's own frame standing on the bag's top edge.
local function Make()
	if strip then
		return strip
	end
	strip = CreateFrame("Frame", nil, UIParent)
	UI.Name(strip, "bagtabs")
	strip:SetFrameStrata("HIGH")
	strip:SetHeight(UI.SIZES.smallRow)
	strip:Hide()
	strip.tabs = {}
	strip.left = UI.Text(strip, "GameFontHighlight", UI.COLOR.text)
	strip.left.keySize = 22
	strip.left:SetText("{lb}")
	strip.right = UI.Text(strip, "GameFontHighlight", UI.COLOR.text)
	strip.right.keySize = 22
	strip.right:SetText("{rb}")
	for index, kind in ipairs(ORDER) do
		local tab = UI.Tab(strip, function() Tabs.Set(kind) end, "bagtabs.tab")
		tab:SetHeight(UI.DressTab(tab, "tab") and UI.SIZES.smallRow or UI.SIZES.smallRow - 6)
		strip.tabs[index] = tab
	end
	return strip
end

Draw = function()
	local bag = Bag()
	local show = Tabs.On() and bag ~= nil and bag:IsShown()
	if not show then
		if strip then
			strip:Hide()
		end
		return
	end
	Make()
	strip:SetScale(bag:GetEffectiveScale() / UIParent:GetEffectiveScale())
	strip:ClearAllPoints()
	strip:SetPoint("BOTTOMLEFT", bag, "TOPLEFT", 8, -2)
	strip:SetPoint("BOTTOMRIGHT", bag, "TOPRIGHT", -8, -2)
	strip.left:ClearAllPoints()
	strip.left:SetPoint("LEFT", strip, "LEFT", 0, 0)
	local previous = strip.left
	for index, kind in ipairs(ORDER) do
		local tab = strip.tabs[index]
		local n = counts[kind] or 0
		-- (Names only: the author, 12 Dec 1:29 PM, saw "Gear 5" in the game and asked for the numbers off.)
		UI.TabShow(tab, NAMES[kind], kind == current)
		tab:SetWidth(math.ceil(tab.label:GetStringWidth()) + 18)
		tab:SetAlpha((kind == "all" or n > 0) and 1 or 0.4) -- 4.
		tab:ClearAllPoints()
		if previous == strip.left then
			tab:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 26, 0)
		else
			tab:SetPoint("BOTTOMLEFT", previous, "BOTTOMRIGHT", 2, 0)
		end
		previous = tab
	end
	strip.right:ClearAllPoints()
	strip.right:SetPoint("LEFT", previous, "RIGHT", 4, 0)
	local wanted = Tabs.Wanted()
	strip.left:SetAlpha(wanted and 1 or 0.4)
	strip.right:SetAlpha(wanted and 1 or 0.4)
	strip:Show()
end
Tabs.Draw = function() Draw() end

-- Asks the game for its own Update of the bag (the top of the file): nothing of the game's is called.
local function Nudge()
	facts.asked, facts.came = current, false
	if not (C_NewItems and C_NewItems.RemoveNewItem and C_NewItems.IsNewItem) then
		ns.Log("ui", "bag tabs: no way to ask the game for its Update here; the pointer's grid is the old one until the bag changes")
		return
	end
	for _, cell in ipairs((Laid())) do
		local id, slot = cell:GetBagID(), cell:GetID()
		if id ~= KEYRING and not C_NewItems.IsNewItem(id, slot) then
			C_NewItems.RemoveNewItem(id, slot)
			break
		end
	end
	C_Timer.After(0.3, function()
		if facts.asked and not facts.came then
			ns.Log("ui", "bag tabs: the game did not draw its bag again after the step to %s; the pointer's grid is the old one until the bag changes", NAMES[facts.asked])
		end
	end)
end

ns.On("BAG_NEW_ITEMS_UPDATED", function()
	if facts.asked and facts.came == false then
		facts.came = true
		ns.Log("ui", "bag tabs: the game drew its bag again after the step to %s", NAMES[facts.asked])
	end
end)

function Tabs.Set(kind)
	if not NAMES[kind] or kind == current or not Tabs.On() then
		return
	end
	local bag = Bag()
	if not (bag and bag:IsShown()) then
		return
	end
	if InCombatLockdown() and Protected((OnGrid())) then
		return -- 6.
	end
	current = kind
	ns.Log("ui", "bag tabs: %s (%d)", NAMES[kind], kind == "all" and #(Laid()) or counts[kind] or 0)
	Tabs.Arrange()
	Nudge()
end

-- {lb} / {rb}: the tab before or after, past the empty ones; round at the ends.
function Tabs.Step(by)
	Count()
	local at = 1
	for index, kind in ipairs(ORDER) do
		if kind == current then
			at = index
		end
	end
	for _ = 1, #ORDER do
		at = (at - 1 + by) % #ORDER + 1
		local kind = ORDER[at]
		if kind == "all" or (counts[kind] or 0) > 0 then
			Tabs.Set(kind)
			return
		end
	end
end

function Tabs.Press(key)
	Tabs.Step(key == LEFT and -1 or 1)
end

-- Interface › Bags › Item Tabs.
function Tabs.SetOn(value)
	ns.db.bags.itemTabs = value and true or false
	ns.Log("ui", "bags itemTabs = %s", tostring(ns.db.bags.itemTabs))
	Tabs.Arrange()
	Draw()
	if UI.GameBind then
		UI.GameBind.Refresh()
	end
end

-- /fpad check.
function Tabs.Line()
	if not (ns.db and ns.db.bags and ns.db.bags.itemTabs == true) then
		return "Off"
	end
	if not Tabs.On() then
		return "On, but left to BagPad or FamiliarPad is off"
	end
	local bag = Bag()
	if not (bag and bag:IsShown()) then
		return "On (open the bag for the counts)"
	end
	Count()
	local parts = {}
	for _, kind in ipairs(ORDER) do
		if kind ~= "all" then
			table.insert(parts, ("%s %d"):format(NAMES[kind], counts[kind] or 0))
		end
	end
	local cells, pictures = OnGrid()
	local drew = facts.asked == nil and "no step yet" or facts.came and "the game drew again after the last step" or "the game did NOT draw again after the last step"
	return ("on %s; %s; %d cells and %d bag pictures on the game's grid; %s%s"):format(NAMES[current], table.concat(parts, ", "),
		#cells, #pictures, drew, pending and "; waiting for the fight to end" or "")
end

-- (For the tests.)
function Tabs.Current() return current end
function Tabs.Arranged() return arranged end
function Tabs.Strip() return strip end
function Tabs.Came() return facts.came end

ns.AfterLoad(function()
	local bag = Bag()
	if not bag then
		return
	end
	if type(bag.UpdateItemLayout) == "function" then
		ns.Hook(bag, "UpdateItemLayout", function()
			Record()
			Tabs.Arrange()
		end)
	end
	if type(bag.UpdateFilterIcon) == "function" then
		ns.Hook(bag, "UpdateFilterIcon", function()
			facts.updates = (facts.updates or 0) + 1 -- (the game's own Update ran: /fpad probe bag counts them)
			Tabs.Arrange()
		end)
	end
	-- 1. (The bag closed: All next time. Its cells are placed again by the game's layout on show.)
	ns.HookScript(bag, "OnHide", function()
		current, arranged, pending = "all", false, false
		facts.asked, facts.came = nil, nil
		Draw()
	end)
	ns.HookScript(bag, "OnShow", function() Draw() end)
end)

ns.On("PLAYER_REGEN_ENABLED", function()
	if pending then
		Tabs.Arrange()
	end
	Draw()
end)
ns.On("PLAYER_REGEN_DISABLED", function() Draw() end)
ns.Listen("ACTIVE_CHANGED", function()
	Tabs.Arrange()
	Draw()
end)

-- /fpad probe bag: which harmless call makes the game run its own Update of the open bag (and so build the
-- pointer's grid again)? Each candidate is one of the game's own unprotected calls, set to the value it has
-- or put back at once; the log says, for each, which bag events came and whether the bag's Update ran.
-- One side effect: C_NewItems.ClearAll takes the "new" glow off new items.
local PROBE_EVENTS = { "BAG_UPDATE", "BAG_UPDATE_DELAYED", "BAG_NEW_ITEMS_UPDATED", "BAG_SLOT_FLAGS_UPDATED",
	"INVENTORY_SEARCH_UPDATE", "UNIT_QUEST_LOG_CHANGED", "BAG_CONTAINER_UPDATE", "ITEM_LOCK_CHANGED" }
local probing, seen = nil, {}
for _, event in ipairs(PROBE_EVENTS) do
	ns.On(event, function()
		if probing then
			seen[event] = (seen[event] or 0) + 1
		end
	end)
end
local function Candidates()
	local C, list = C_Container, {}
	local function Add(name, fn)
		table.insert(list, { name, fn })
	end
	if C.SetItemSearch then
		Add("C_Container.SetItemSearch(\"\")", function() C.SetItemSearch("") end)
	end
	if C.GetInsertItemsLeftToRight and C.SetInsertItemsLeftToRight then
		Add("C_Container.SetInsertItemsLeftToRight(same)", function() C.SetInsertItemsLeftToRight(C.GetInsertItemsLeftToRight()) end)
	end
	if C.GetSortBagsRightToLeft and C.SetSortBagsRightToLeft then
		Add("C_Container.SetSortBagsRightToLeft(same)", function() C.SetSortBagsRightToLeft(C.GetSortBagsRightToLeft()) end)
	end
	local flags = Enum and Enum.BagSlotFlags
	local flag = type(flags) == "table" and (flags.DisableAutoSort or flags.ExcludeJunkSell or select(2, next(flags)))
	if flag and C.GetBagSlotFlag and C.SetBagSlotFlag then
		Add("C_Container.SetBagSlotFlag(1, flag, same)", function() C.SetBagSlotFlag(1, flag, C.GetBagSlotFlag(1, flag) and true or false) end)
		Add("C_Container.SetBagSlotFlag(1, flag, other and back)", function()
			local now = C.GetBagSlotFlag(1, flag) and true or false
			C.SetBagSlotFlag(1, flag, not now)
			C.SetBagSlotFlag(1, flag, now)
		end)
	end
	if C_NewItems and C_NewItems.ClearAll then
		Add("C_NewItems.ClearAll()", function() C_NewItems.ClearAll() end)
	end
	return list
end
function Tabs.Probe()
	local bag = Bag()
	if not (bag and bag:IsShown()) or InCombatLockdown() then
		ns.Print("Open the bag first, out of a fight.")
		return false
	end
	local list = Candidates()
	ns.Log("ui", "bag probe: %d candidates", #list)
	local function Step(index)
		local entry = list[index]
		if not entry then
			probing = nil
			ns.Log("ui", "bag probe: done")
			ns.Print("Bag probe done. /reload now so the log is saved.")
			return
		end
		wipe(seen)
		probing = entry[1]
		local before = facts.updates or 0
		local ok, problem = pcall(entry[2])
		C_Timer.After(0.6, function()
			local parts = {}
			for _, event in ipairs(PROBE_EVENTS) do
				if seen[event] then
					table.insert(parts, ("%s x%d"):format(event, seen[event]))
				end
			end
			ns.Log("ui", "bag probe: %s -> %s · events: %s · the bag's own Update ran %d times", entry[1], ok and "ran" or ("failed: " .. tostring(problem)),
				#parts > 0 and table.concat(parts, ", ") or "none", (facts.updates or 0) - before)
			Step(index + 1)
		end)
	end
	Step(1)
	return true
end
ns.Command("probe", function(rest)
	if (rest or ""):lower():match("^%s*bag") then
		Tabs.Probe()
	else
		ns.Print("/fpad probe bag: with the bag open, tries the ways to have the game draw its bag again.")
	end
end, "probe bag: a test for the bag tabs")
