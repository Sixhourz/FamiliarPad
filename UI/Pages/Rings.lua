-- Rings: the ring manager (as ConsolePort's Ring Manager), two tabs and one page it opens.
--   Rings:   as ConsolePort's (the author, 8 Dec): About this ring on the left, the ring drawn big in
--            the middle as it looks in the game, and the ring list on the right (From the game,
--            Filled by Padline, Yours, + New Ring). One focus (redesign group 3): the lit spot.
--            The list works like tabs: Up / Down change the ring (wrapping), and the ring
--            showing is gold with a gold bar, no outline. The right stick (or D-pad left /
--            right) picks a spot; A Replace (Add on the + spot) opens Add To Ring; X Remove;
--            Y Bind. What a press did shows as the result line.
--   Add To Ring (opened from a spot): everything a ring can hold, in one row of tabs on L2 /
--            R2: the spellbook's own (General and each spec, each with its picture) then Items,
--            Mounts, Macros, Special actions, Toys (UI.ActionTabs { ring = true }, the author 10 Dec).
--            A puts it in that spot and goes back; B goes back.
--   Options: this ring's Keybindings, stick and Remember Last Pick, Rename, Clear All, Delete
--            Ring (those two ask first, UI.Confirm), and the options for every ring.
-- Only your own rings change. Padline's rings fill themselves from what you know and carry.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local LIST_W, ASIDE_W, VISIBLE = 300, 280, 13
local SLOT, BIG_SLOT = 44, 54
-- Forever's own class rings; the rest of Padline's rings fill from bags, pet and markers.
-- (The Main Menu is the game's own Start menu, Core/MainMenu.lua: from the game too.)
local FROM_GAME = { auras = true, blessings = true, seals = true, demons = true, stones = true, mainmenu = true }

-- What the three tabs share: the ring picked, the spot picked, where Items puts a pick.
local edit = { at = 1, spot = 1 }
UI.RingEdit = edit

local function Ring()
	return edit.id and ns.rings[edit.id]
end

local function Own()
	return ns.IsOwnRing(edit.id)
end

-- The spots shown: each slice, and a + spot on your own ring with room left.
local function SpotCount()
	local ring = Ring()
	if not ring then
		return 0
	end
	local count = #ring.slices
	if Own() and count < ns.RING_MAX then
		count = count + 1
	end
	return count
end

-- The ring list: { header = text } and { id = ring id } and { newRing = true }.
local function Entries()
	local groups = { { "From the game" }, { "Filled by Padline" }, { "Yours" } }
	for _, id in ipairs(ns.RING_ORDER) do
		local ring = ns.rings[id]
		if ring then
			if ns.IsOwnRing(id) then
				table.insert(groups[3], id)
			elseif #ring.slices > 0 then
				table.insert(groups[FROM_GAME[id] and 1 or 2], id)
			end
		end
	end
	local list = {}
	for _, group in ipairs(groups) do
		if #group > 1 or group[1] == "Yours" then
			table.insert(list, { header = group[1] })
			for index = 2, #group do
				table.insert(list, { id = group[index] })
			end
		end
	end
	table.insert(list, { newRing = true })
	return list
end

-- Keeps the list cursor on the ring picked (the other tabs can change it).
local function Settle(list)
	for index, entry in ipairs(list) do
		if entry.id and entry.id == edit.id then
			edit.at = index
			return
		end
	end
	edit.at = math.max(1, math.min(edit.at or 1, #list))
	if list[edit.at].header then
		edit.at = edit.at + 1
	end
	edit.id = list[edit.at].id
end

local function SpotName(index, count)
	return ("Spot %d of %d"):format(index, count)
end

-- One round slot of a drawn ring, in the game's crossbar look.
local function MakeSlot(parent, size)
	local slot = CreateFrame("Frame", nil, parent)
	UI.Name(slot, "rings.slot")
	slot:SetSize(size, size)
	slot.icon = slot:CreateTexture(nil, "ARTWORK")
	slot.icon:SetPoint("TOPLEFT", 4, -4)
	slot.icon:SetPoint("BOTTOMRIGHT", -4, 4)
	slot.mask = UI.Round(slot, slot.icon)
	slot.border = slot:CreateTexture(nil, "OVERLAY")
	slot.border:SetAllPoints()
	slot.border:SetAtlas("gamepad-actionbar-circleslot-border-normal")
	slot.plus = UI.Text(slot, "GameFontNormalHuge", C.gold)
	slot.plus:SetPoint("CENTER")
	slot.plus:SetText("+")
	return slot
end

-- A ring drawn on a page: { frame, slots, name, spot } at a slot size.
local function MakeDrawing(parent, size)
	local drawing = { frame = CreateFrame("Frame", nil, parent), slots = {}, size = size }
	UI.Name(drawing.frame, "rings.drawing")
	drawing.wheel = UI.Wheel(drawing.frame)
	drawing.name = UI.Text(drawing.frame, size >= SLOT and "GameFontNormal" or "GameFontNormalSmall", C.gold)
	drawing.name:SetPoint("CENTER", 0, 6)
	drawing.name:SetWordWrap(true)
	drawing.name:SetMaxLines(2)
	drawing.spot = UI.Text(drawing.frame, "GameFontHighlightSmall", C.muted)
	drawing.spot:SetPoint("TOP", drawing.name, "BOTTOM", 0, -4)
	return drawing
end

-- Draws ring (its slices, a + spot when plus) with spot `at` lit; the middle names it. It looks
-- the way Interface › Rings look makes every ring look: the background's darkness and how the
-- picked slice shows. (The middle always says what is being edited.)
local function Draw(drawing, ring, plus, at)
	local look = ns.db.ringLook or {}
	local slices = ring and ring.slices or {}
	local count = #slices + (plus and 1 or 0)
	local size = drawing.size
	-- (As the ring itself: UI.RingRadius, at this drawing's slot size.)
	local radius = math.max(size * 2.5, count * (size * 1.2 + 10) / (2 * math.pi))
	local outer = radius / UI.WHEEL.icons
	drawing.frame:SetSize(2 * outer + 8, 2 * outer + 8)
	drawing.wheel:Set(outer, count, look.back)
	drawing.wheel:Light(at and look.highlight ~= "grow" and at or nil)
	drawing.name:SetWidth(math.floor(2 * outer * UI.WHEEL.hubIn * 0.9))
	for index = 1, count do
		local slot = drawing.slots[index] or MakeSlot(drawing.frame, size)
		drawing.slots[index] = slot
		local angle = ns.SliceAngle(index, count)
		local picked = index == at
		local grow = picked and look.highlight ~= "lit"
		local lit = picked and look.highlight ~= "grow"
		slot:ClearAllPoints()
		slot:SetPoint("CENTER", radius * math.sin(angle), radius * math.cos(angle))
		slot:SetSize(grow and size * 1.2 or size, grow and size * 1.2 or size)
		slot.border:SetAtlas(lit and "gamepad-actionbar-circleslot-border-selected" or "gamepad-actionbar-circleslot-border-normal")
		local action = slices[index]
		slot.icon:SetShown(action ~= nil)
		slot.plus:SetShown(action == nil)
		if action then
			-- (An atlas too: the Main Menu's entries are the game's own pictures. A whole file
			-- after an atlas: its coordinates back to the whole.)
			slot.icon:SetTexCoord(0, 1, 0, 1)
			UI.ShowIcon(slot.icon, action)
		end
		slot:Show()
	end
	for index = count + 1, #drawing.slots do
		drawing.slots[index]:Hide()
	end
	local action = at and slices[at]
	if not ring then
		drawing.name:SetText("")
		drawing.spot:SetText("")
	elseif count == 0 then
		drawing.name:SetText(ring.name .. ": empty")
		drawing.spot:SetText("")
	elseif action then
		drawing.name:SetText(ns.ActionText(action))
		drawing.spot:SetText(SpotName(at, count))
	elseif at then
		drawing.name:SetText("Add an item")
		drawing.spot:SetText(SpotName(at, count))
	else
		drawing.name:SetText(ring.name)
		drawing.spot:SetText("")
	end
end

-- The stick that picks a spot on the page: the ring's own aim stick, by its direction alone
-- (the author, 8 Dec: "It doesn't need a distance"), past a small dead zone so a stick at rest
-- doesn't pick.
local DEAD_ZONE = 0.2
local function StickSpot(count)
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	local stick = state and state.sticks and state.sticks[ns.RingStick(ns.RingOption(edit.id, "stick"))]
	if count > 0 and stick and (stick.len or 0) >= DEAD_ZONE then
		return ns.SliceAt(stick.x, stick.y, count)
	end
end

local function Line(parent, width)
	local line = UI.ListRow(parent, "rings.row")
	line.icon = line:CreateTexture(nil, "ARTWORK")
	line.icon:SetSize(24, 24)
	line.icon:SetPoint("LEFT", 10, 0)
	line.count = UI.Text(line, "GameFontHighlight", C.muted)
	line.count:SetPoint("RIGHT", -12, 0)
	line.count:SetJustifyH("RIGHT")
	line.text = UI.Text(line, "GameFontHighlight", C.text)
	line.text:SetPoint("LEFT", line.icon, "RIGHT", 10, 0)
	line.text:SetWidth(width - 110)
	line.text:SetJustifyH("LEFT")
	line.text:SetWordWrap(false)
	-- (The ring showing, as a tab is: a gold bar down its left edge and gold text.)
	line.bar = UI.Fill(line:CreateTexture(nil, "ARTWORK"), C.gold)
	line.bar:SetPoint("TOPLEFT")
	line.bar:SetPoint("BOTTOMLEFT")
	line.bar:SetWidth(3)
	line.bar:Hide()
	return line
end

local function Heading(frame, page)
	page.heading = UI.Text(frame, "GameFontNormalHuge", C.text)
	page.heading:SetPoint("TOPLEFT", S.pad, -18)
	page.heading:SetText(page.title)
	page.subText = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	page.subText:SetPoint("TOPLEFT", page.heading, "BOTTOMLEFT", 0, -4)
	page.subText:SetText(page.sub or "")
end

local function Aside(frame, left)
	local aside = CreateFrame("Frame", nil, frame)
	UI.Name(aside, "aside")
	local side = left and "LEFT" or "RIGHT"
	aside:SetPoint("TOP" .. side)
	aside:SetPoint("BOTTOM" .. side)
	aside:SetWidth(ASIDE_W)
	UI.Background(aside, C.panel)
	UI.Line(aside, left and "RIGHT" or "LEFT")
	return aside
end

local function Label(parent, anchor, title, gap)
	local label = UI.Text(parent, "GameFontNormalSmall", C.muted)
	label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -(gap or 16))
	label:SetText(title)
	local value = UI.Text(parent, "GameFontHighlight", C.text)
	value:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -6)
	value:SetWidth(ASIDE_W - 2 * S.pad)
	value:SetJustifyH("LEFT")
	return value
end

local ringsPage, itemsPage, optionsPage

---------------------------------------------------------------------------------------------
-- Rings tab
---------------------------------------------------------------------------------------------
ringsPage = { section = "Rings", tab = "Rings", title = "Rings",
	sub = "Pick a ring on the right. It is drawn as it will look in the game." }

function ringsPage:Build(frame)
	local list = CreateFrame("Frame", nil, frame)
	UI.Name(list, "rings.list")
	list:SetPoint("TOPRIGHT", -S.pad, -76)
	list:SetSize(LIST_W, VISIBLE * S.row)
	self.lines = {}
	for index = 1, VISIBLE do
		local line = Line(list, LIST_W - UI.SCROLL_LANE)
		line:SetPoint("TOPLEFT", 0, -(index - 1) * S.row)
		line:SetPoint("TOPRIGHT", -UI.SCROLL_LANE, -(index - 1) * S.row)
		line:SetScript("OnClick", function()
			local entry = self.list and self.list[(self.top or 1) + index - 1]
			if entry and not entry.header then
				edit.at = (self.top or 1) + index - 1
				edit.id, edit.spot = entry.id, 1
				self:Show()
			end
		end)
		self.lines[index] = line
	end

	local aside = Aside(frame, true)
	Heading(aside, self)
	self.heading:SetFontObject("GameFontNormalSmall")
	self.heading:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
	self.heading:SetText("About this ring")
	self.subText:SetText("")
	self.ringName = UI.Text(aside, "GameFontNormalHuge", C.text)
	self.ringName:SetPoint("TOPLEFT", self.heading, "BOTTOMLEFT", 0, -8)
	self.ringName:SetWidth(ASIDE_W - 2 * S.pad)
	self.ringName:SetJustifyH("LEFT")
	self.ringName:SetWordWrap(false)
	self.ringKind = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	self.ringKind:SetPoint("TOPLEFT", self.ringName, "BOTTOMLEFT", 0, -4)
	self.ringKind:SetWidth(ASIDE_W - 2 * S.pad)
	self.ringKind:SetJustifyH("LEFT")
	self.binding = Label(aside, self.ringKind, "Keybindings", 22)
	self.addItems = Label(aside, self.binding, "Add an item")
	self.options = Label(aside, self.addItems, "Options")
	self.note = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	self.note:SetPoint("TOPLEFT", self.options, "BOTTOMLEFT", 0, -16)
	self.note:SetWidth(ASIDE_W - 2 * S.pad)
	self.note:SetJustifyH("LEFT")
	self.result = UI.ResultLine(aside, ASIDE_W - 2 * S.pad)
	self.result:SetPoint("TOPLEFT", self.note, "BOTTOMLEFT", 0, -14)

	local middle = CreateFrame("Frame", nil, frame)
	UI.Name(middle, "rings.middle")
	middle:SetPoint("TOPLEFT", aside, "TOPRIGHT", S.gap, -76)
	middle:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(S.pad + LIST_W + S.gap), S.pad)
	self.drawing = MakeDrawing(middle, SLOT)
	self.drawing.frame:SetPoint("CENTER", 0, 16)
	self.aim = UI.Text(middle, "GameFontHighlightSmall", C.muted)
	self.aim:SetPoint("BOTTOM", 0, 4)
	self.aim:SetWidth(360)

	self:CatchStick(frame)
	-- The stick picks a spot while the page shows.
	frame:SetScript("OnUpdate", function()
		local spot = StickSpot(SpotCount())
		if spot and spot ~= edit.spot then
			edit.spot = spot
			self:Show()
		end
	end)
end

-- The page keeps the aim stick to itself, so pointing at a spot doesn't turn the camera (the author,
-- 8 Dec); the other stick still walks. As ConsolePort's ring manager does: the frame takes stick
-- input, and for each stick says whether the game also gets it. The game names a stick both by
-- its place (Left, Right) and by its job (Movement, Camera, Look).
local KEEP = { Right = { Right = true, Camera = true, Look = true }, Left = { Left = true, Movement = true } }
function ringsPage:CatchStick(frame)
	if not frame.EnableGamePadStick then
		return
	end
	frame:EnableGamePadStick(true)
	frame:SetScript("OnGamePadStick", function(f, stick)
		if InCombatLockdown() then -- (blocked in a fight; the window closes then anyway)
			return
		end
		local keep = KEEP[ns.RingOption(edit.id, "stick")] or KEEP.Right
		f:SetPropagateKeyboardInput(not keep[stick])
	end)
end

function ringsPage:Show()
	local list = Entries()
	self.list = list
	Settle(list)
	self.top = math.max(1, math.min(self.top or 1, edit.at))
	if edit.at > self.top + VISIBLE - 1 then
		self.top = edit.at - VISIBLE + 1
	end
	for index, line in ipairs(self.lines) do
		local entry = list[self.top + index - 1]
		line:SetShown(entry ~= nil)
		if entry then
			local on = self.top + index - 1 == edit.at
			-- (One focus: the lit spot. The ring showing is marked as a tab is; only + New Ring,
			-- which has no spots, wears the focus look.)
			UI.ListRowOn(line, on and entry.newRing)
			line.bar:SetShown(on and entry.id ~= nil)
			line.text:SetFontObject(entry.header and "GameFontNormalSmall" or "GameFontHighlight")
			local color = on and entry.id and C.gold or C.text
			line.text:SetTextColor(color[1], color[2], color[3], 1)
			line.icon:SetShown(entry.id ~= nil)
			if entry.header then
				line.text:SetText("|cff9aa3ad" .. entry.header .. "|r")
				line.count:SetText("")
			elseif entry.newRing then
				line.text:SetText("+ New Ring")
				line.count:SetText("")
			else
				local ring = ns.rings[entry.id]
				line.icon:SetTexCoord(0, 1, 0, 1)
				UI.ShowIcon(line.icon, { kind = "ring", name = entry.id })
				line.text:SetText(ring.name)
				line.count:SetText(ns.IsOwnRing(entry.id) and #ring.slices or "auto")
			end
		end
	end
	self.scroll = self.scroll or UI.ScrollBar(self.lines[1], self.lines[VISIBLE])
	self.scroll:Set(self.top, VISIBLE, #list)

	local ring, own = Ring(), Own()
	local count = SpotCount()
	edit.spot = math.max(1, math.min(edit.spot or 1, math.max(count, 1)))
	Draw(self.drawing, ring, own and #ring.slices < ns.RING_MAX, count > 0 and edit.spot or nil)
	self.drawing.frame:SetShown(ring ~= nil)
	if ring then
		self.ringName:SetText(ring.name)
		self.ringKind:SetText(own and ("Your ring · %d of %d items"):format(#ring.slices, ns.RING_MAX)
			or (FROM_GAME[edit.id] and "From the game · fills itself" or "Filled by Padline · fills itself"))
		self.binding:SetText(ns.WhereBound({ kind = "ring", name = edit.id }))
		self.addItems:SetText(own and "{bottom} on the + spot adds one; on a spot, replaces it."
			or "Make your own ring to choose items.")
		self.options:SetText("Stick, Rename, Clear All, Delete Ring: the Options tab.")
		self.aim:SetText(count > 0 and ("Point " .. (ns.RingOption(edit.id, "stick") == "Left" and "{lstick}" or "{rstick}")
			.. " at a spot.") or "")
	else
		self.ringName:SetText("+ New Ring")
		self.ringKind:SetText("An empty ring of your own.")
		self.binding:SetText("Put it on a button with {top} Bind.")
		self.addItems:SetText("Then fill it: {bottom} on its + spot.")
		self.options:SetText("")
		self.aim:SetText("")
	end
	UI.ShowResult(self, self.message)
	self.message = nil
	if ring and not own then
		self.note:SetText("Padline fills this ring from what you know and carry. Make your own with + New Ring.")
	else
		self.note:SetText("")
	end
	local hints = { { "view", "Search" }, { "lbrb", "Section" }, { "ltrt", "Tab" }, { "right", "Back" } }
	-- (Up / Down change the ring, Left / Right the spot: both said, as the focus is in the ring.)
	table.insert(hints, { "dpadud", "Ring" })
	if count > 0 then
		table.insert(hints, { "dpadlr", "Spot" })
	end
	if not ring then
		table.insert(hints, 1, { "bottom", "New Ring" })
	elseif own then
		local filled = ring.slices[edit.spot] ~= nil
		table.insert(hints, 1, { "bottom", filled and "Replace" or "Add" })
		if filled then
			table.insert(hints, 2, { "left", "Remove" })
		end
	end
	-- (the author, 9 Dec: "bind directly from the rings tab when hovering over a ring".)
	if ring then
		table.insert(hints, 2, { "top", "Bind" })
	end
	UI.SetHints(hints)
end

-- (The look pass: a move sounds when the ring or the spot changes.)
function ringsPage:FocusKey()
	return (edit.at or 0) * 1000 + (edit.spot or 0)
end
function ringsPage:OnPad(spot)
	local list = self.list or Entries()
	if spot == "up" or spot == "down" then
		-- (Wrapping, past the headings; held, the window repeats it.)
		local step = spot == "up" and -1 or 1
		local at = edit.at
		for _ = 1, #list do
			at = (at - 1 + step) % #list + 1
			if not list[at].header then
				break
			end
		end
		if not list[at].header then
			edit.at = at
			edit.id, edit.spot = list[at].id, 1
		end
	elseif spot == "dleft" or spot == "dright" then
		local count = SpotCount()
		if count > 0 then
			edit.spot = (edit.spot - 1 + (spot == "dleft" and -1 or 1)) % count + 1
		end
	elseif spot == "bottom" then
		local entry = list[edit.at]
		if entry and entry.newRing then
			if InCombatLockdown() then
				self.message = "Rings change after the fight."
			else
				edit.id, edit.spot = ns.NewRing(), 1
				ns.Log("ui", "rings: new ring %s", edit.id)
			end
		elseif Own() then
			UI.AddToRing(edit.spot)
			return true
		end
	elseif spot == "left" then
		local gone = Own() and Ring().slices[edit.spot]
		if gone then
			ns.RemoveRingSlice(edit.id, edit.spot)
			self.message = ("%s came out of spot %d."):format(ns.ActionText(gone), edit.spot)
		end
	elseif spot == "top" then
		-- Bind: the ring in hand in Quick Bind, as Bind on a row of Keybindings > Binds; this
		-- tab comes back after.
		if Ring() then
			if InCombatLockdown() then
				self.message = "Binding waits for the fight to end."
			else
				local action = { kind = "ring", name = edit.id }
				if UI.QuickBind.Enter({ carry = { action = action, text = ns.ActionText(action) }, back = self }) then
					return true
				end
			end
		end
	else
		return false
	end
	self:Show()
	return true
end

---------------------------------------------------------------------------------------------
-- Add To Ring (opened from a spot of the Rings tab)
---------------------------------------------------------------------------------------------
local ITEMS_VISIBLE = 11

itemsPage = { section = "Rings", tab = "Add To Ring", hidden = true, title = "Add To Ring",
	sub = "Everything you can put in a ring: the spellbook's tabs, then the rest.", tabIndex = 1, at = 1, top = 1 }

function itemsPage:Build(frame)
	Heading(frame, self)
	local aside = Aside(frame)
	local listW = UI.WINDOW.width - ASIDE_W - 2 * S.pad - S.gap
	-- One row of tabs on L2 / R2, the spellbook's own first (the shared tab row; the author, 10 Dec).
	self.strip = UI.ActionStrip(frame, listW, "rings.kinds")
	self.strip.frame:SetPoint("TOPLEFT", S.pad, -76)
	UI.PickLines(self, frame, { visible = ITEMS_VISIBLE, height = S.row, name = "rings.row", width = listW,
		place = function(line, index)
			line:SetPoint("TOPLEFT", self.strip.frame, "BOTTOMLEFT", 0, -6 - (index - 1) * S.row)
			line:SetWidth(listW)
		end,
		choose = function() self:OnPad("bottom") end })

	self.ringName = UI.Text(aside, "GameFontNormalSmall", C.muted)
	self.ringName:SetPoint("TOPLEFT", S.pad, -18)
	self.ringName:SetWidth(ASIDE_W - 2 * S.pad)
	self.ringName:SetJustifyH("LEFT")
	self.ringName:SetWordWrap(false)
	local holder = CreateFrame("Frame", nil, aside)
	UI.Name(holder, "rings.small")
	holder:SetPoint("TOPLEFT", S.pad, -40)
	holder:SetSize(ASIDE_W - 2 * S.pad, 240)
	self.drawing = MakeDrawing(holder, 30)
	self.drawing.frame:SetPoint("CENTER")
	self.note = UI.Text(aside, "GameFontHighlightSmall", C.text)
	self.note:SetPoint("TOPLEFT", holder, "BOTTOMLEFT", 0, -12)
	self.note:SetWidth(ASIDE_W - 2 * S.pad)
	self.note:SetJustifyH("LEFT")
	self.result = UI.ResultLine(aside, ASIDE_W - 2 * S.pad)
	self.result:SetPoint("TOPLEFT", self.note, "BOTTOMLEFT", 0, -14)
end

-- Opens it for the spot picked (edit.putAt), or for the first free spot.
function UI.AddToRing(spot)
	edit.putAt = spot
	itemsPage.back = ringsPage
	itemsPage.at, itemsPage.top = 1, 1
	UI.ShowPage(itemsPage)
end

function itemsPage:Show()
	local ring, own = Ring(), Own()
	self.back = ringsPage
	self.tabList = UI.ActionTabs({ ring = true })
	self.tabIndex = math.max(1, math.min(self.tabIndex or 1, #self.tabList))
	self.strip:Set(self.tabList, self.tabIndex, function(index)
		self.tabIndex, self.at, self.top = index, 1, 1
		self:Show()
	end)
	local tab = self.tabList[self.tabIndex]
	self.list = tab and tab.entries or {}
	UI.PickDraw(self, function(entry)
		return own and entry.action and ns.RingSpotOf(edit.id, entry.action) and "|cff7fd17fIn Ring|r" or ""
	end)
	self.ringName:SetText(own and ("Adding to " .. ring.name) or "No ring of yours picked")
	Draw(self.drawing, own and ring or nil, own and #ring.slices < ns.RING_MAX, own and edit.putAt or nil)
	self.drawing.frame:SetShown(own)
	if not own then
		self.note:SetText("Pick one of your rings on the Rings tab, or make one with + New Ring.")
	elseif edit.putAt and ring.slices[edit.putAt] then
		self.note:SetText(("{bottom} puts it in spot %d, in place of %s."):format(edit.putAt, ns.ActionText(ring.slices[edit.putAt])))
	elseif edit.putAt then
		self.note:SetText(("{bottom} puts it in spot %d."):format(edit.putAt))
	else
		self.note:SetText("{bottom} adds it to the ring, or takes it out if it says In Ring.")
	end
	UI.ShowResult(self, self.message)
	self.message = nil
	-- (Cross on one already in the ring, from a spot: it moves to that spot. the author sees what it does.)
	local entry = self.list[self.at]
	local here = own and edit.putAt and entry and entry.action and ns.RingSpotOf(edit.id, entry.action)
	local label = not edit.putAt and "Add / Remove" or here == edit.putAt and nil or here and "Move Here" or "Choose"
	self.hints = { { "view", "Search" }, { "lbrb", "Section" }, { "ltrt", "Tab" }, { "right", "Back" } }
	if label then
		table.insert(self.hints, { "bottom", label })
	end
	UI.SetHints(self.hints)
end

function itemsPage:Choose()
	local entry = self.list and self.list[self.at]
	local action = entry and not entry.header and entry.action
	if not action then
		return
	end
	if not Own() then
		self.message = "Pick one of your rings on the Rings tab first."
		return
	end
	local name = ns.ActionText(action)
	local was = edit.putAt and ns.RingSpotOf(edit.id, action)
	if was and was == edit.putAt then
		return -- (already there: nothing to do, and the prompt line offers nothing)
	end
	if edit.putAt then
		local spot, why = ns.SetRingSlice(edit.id, edit.putAt, action)
		if spot then
			-- (One already in the ring moves here: ns.SetRingSlice takes it out of its old spot.)
			edit.spot, edit.putAt = spot, nil
			ringsPage.message = was and ("%s moved from spot %d to spot %d."):format(name, was, spot)
				or ("%s is in spot %d."):format(name, spot)
			UI.ShowPage(ringsPage)
			return true
		end
		self.message = why == "full" and "This ring is full. Remove one on the Rings tab." or "That can't go in this ring."
		return
	end
	local done, spot = ns.ToggleRingAction(edit.id, action)
	if done == "added" then
		self.message = ("%s just went in spot %d."):format(name, spot)
	elseif done == "removed" then
		self.message = ("%s came out of spot %d."):format(name, spot)
	else
		self.message = spot == "full" and ("This ring is full (%d). Remove one on the Rings tab."):format(ns.RING_MAX)
			or "That can't go in this ring."
	end
end

function itemsPage:OnPad(spot)
	if UI.PickMove(self, spot) then
		-- (moved)
	elseif spot == "lt" or spot == "rt" then
		local count = math.max(1, #(self.tabList or {}))
		self.tabIndex = (self.tabIndex - 1 + (spot == "lt" and -1 or 1)) % count + 1
		self.at, self.top = 1, 1
	elseif spot == "bottom" then
		if self:Choose() then
			return true
		end
	elseif spot == "right" then
		edit.putAt = nil
		UI.ShowPage(ringsPage)
		return true
	elseif spot == "lb" or spot == "rb" or spot == "menu" or spot == "view" or spot == "l3" then
		edit.putAt = nil
		return false
	else
		return true
	end
	self:Show()
	return true
end

---------------------------------------------------------------------------------------------
-- Options tab
---------------------------------------------------------------------------------------------
optionsPage = { section = "Rings", tab = "Options", title = "Options",
	sub = "How a ring opens and picks. This ring first, then every ring." }
-- (Its prompt line is the shared one, UI.RowHints: only what works on the row with focus.)

local function Global(key)
	return function() return ns.db.rings[key] end, function(value)
		ns.db.rings[key] = value
		ns.RebuildRings("setting " .. key)
	end
end

-- Takes the ring off every button.
local function UnbindRing(id)
	local action = { kind = "ring", name = id }
	for _, layer in ipairs(ns.BIND_LAYERS) do
		for _, entry in ipairs(ns.SPOTS) do
			local bind = ns.GetBind(layer, entry.spot)
			for _, which in ipairs(ns.WHICH) do
				if bind and ns.SameAction(bind[which], action) then
					ns.SetBind(layer, entry.spot, which, nil)
				end
			end
		end
	end
end

-- A row that can't be undone (Clear All, Delete Ring): A asks first, in the one box (UI.Confirm),
-- focus on Cancel. (It was "Press A again", easy to do by mistake.)
local function Asks(page, label, about, Text, Do)
	local row = { label = label, kind = "text", about = about, openLabel = label }
	row.get = function()
		return Own() and "" or "Your rings only"
	end
	row.format = function(value) return value end
	row.open = function()
		if not Own() then
			return
		end
		local name = Ring().name
		UI.Confirm(label, Text(name), label, function()
			Do()
			page:Show()
			UI.ShowResult(page, ("%s: done for %s."):format(label, name))
		end)
	end
	return row
end

function optionsPage:Build(frame)
	local page = self
	self.ringChoices = {}
	local ringRow = { label = "Ring", kind = "choice", choices = self.ringChoices, width = 180,
		get = function() return edit.id end,
		set = function(id)
			edit.id, edit.spot = id, 1
			page:Show()
		end,
		about = "The ring these options are for. {dpadlr} changes it; the Rings tab picks it too." }
	local bindRow = { label = "Keybindings", kind = "text", width = 180, openLabel = "Set", clearLabel = UI.UNBIND,
		get = function() return edit.id and ns.WhereBound({ kind = "ring", name = edit.id }) or "" end,
		format = function(value) return value end,
		open = function()
			if edit.id then
				page.waiting = edit.id
				page.about:SetText(("Press the button for %s. %s {menu}: Cancel."):format(Ring().name, UI.BIND_HOW))
			end
		end,
		clear = function()
			if edit.id then
				UnbindRing(edit.id)
			end
		end,
		about = "The button that opens this ring. Hold it, point the stick at a spot, let go to cast. {bottom}: press the button; {left}: take it off every button." }
	local stickRow = { label = "Pick With", kind = "choice",
		choices = { { "every", "Every Ring's" }, { "Right", "{rstick}" }, { "Left", "{lstick}" } },
		get = function()
			local options = edit.id and ns.char.ringOptions[edit.id]
			return options and options.stick or "every"
		end,
		set = function(value)
			if edit.id then
				ns.SetRingOption(edit.id, "stick", value ~= "every" and value or nil)
			end
		end,
		default = "every",
		about = "The stick that points at a spot in this ring. Every Ring's follows Aim Stick on the right." }
	local rememberRow = { label = "Remember Last Pick", kind = "choice",
		choices = { { "every", "Every Ring's" }, { "on", "On" }, { "off", "Off" } },
		get = function()
			local options = edit.id and ns.char.ringOptions[edit.id]
			return options and options.remember or "every"
		end,
		set = function(value)
			if edit.id then
				ns.SetRingOption(edit.id, "remember", value ~= "every" and value or nil)
			end
		end,
		default = "every",
		about = "On: letting go in the middle casts the spot you picked last time in this ring." }
	local renameRow = { label = "Rename", kind = "text",
		get = function() return Own() and Ring().name or "Your rings only" end,
		format = function(value) return value end,
		open = function()
			if Own() then
				local id = edit.id
				UI.AskText("Rename " .. Ring().name, "Up to 32 letters.", function(text)
					ns.RenameRing(id, text)
					page:Show()
				end)
			end
		end,
		about = "A new name for this ring (it shows in the middle of the ring)." }
	local clearRow = Asks(self, "Clear All", "Takes every item out of this ring. The ring and its button stay. It asks first.",
		function(name) return ("Take every item out of %s? Its button stays. This can't be undone."):format(name) end,
		function() ns.ClearRing(edit.id) end)
	local deleteRow = Asks(self, "Delete Ring", "Deletes this ring and takes it off its button. It can't be undone, so it asks first.",
		function(name) return ("Delete %s and take it off its button? This can't be undone."):format(name) end,
		function()
			ns.DeleteRing(edit.id)
			edit.id, edit.at = nil, 1
		end)
	local stickGet, stickSet = Global("stick")
	local minGet, minSet = Global("stickMin")
	local rememberGet, rememberSet = Global("remember")
	local castGet, castSet = Global("castOn")
	UI.StandardPage(self, frame, {
		{ { "This ring", { ringRow, bindRow, stickRow, rememberRow, renameRow, clearRow, deleteRow } } },
		{ { "Every ring", {
			{ label = "Cast On", kind = "choice", get = castGet, default = ns.defaults.rings.castOn,
				set = function(value)
					castSet(value)
					ns.ApplyStickButtons("Cast On")
				end,
				choices = { { "stick", "Stick Release" }, { "button", "Button Release" } },
				about = "Stick Release: point at a spot and let the stick go back to the middle; it casts then, as the game's own rings do, and the button can stay held. Button Release: it casts when you let go of the button that opened the ring." },
			{ label = "Aim Stick", kind = "choice", get = stickGet, set = stickSet, default = ns.defaults.rings.stick,
				choices = { { "Right", "{rstick}" }, { "Left", "{lstick}" } },
				about = "The stick that points at a spot while a ring is open." },
			{ label = "Stick Distance", kind = "slider", get = minGet, set = minSet, default = ns.defaults.rings.stickMin,
				min = 0.2, max = 0.9, step = 0.05, format = function(v) return v and ("%d%%"):format(v * 100 + 0.5) or "" end,
				about = "How far the stick must lean before a spot is picked. Letting go nearer the middle picks nothing." },
			{ label = "Remember Last Pick", kind = "toggle", get = rememberGet, set = rememberSet, default = ns.defaults.rings.remember,
				about = "On: letting go in the middle casts the spot you picked last time in that ring. Off: it casts nothing." },
		} } },
	})
end

function optionsPage:Show()
	wipe(self.ringChoices)
	for _, entry in ipairs(Entries()) do
		if entry.id then
			table.insert(self.ringChoices, { entry.id, ns.rings[entry.id].name })
		end
	end
	if not edit.id and self.ringChoices[1] then
		edit.id = self.ringChoices[1][1]
	end
	for _, row in ipairs(self.rows or {}) do
		if row.frame then
			UI.RefreshRow(row)
		end
	end
end

function optionsPage:OnPad(spot)
	if self.waiting then
		if spot == "menu" then
			self.waiting = nil
			UI.BindCancel()
			UI.Select(self, self.selected or 1)
			return true
		end
		local id = self.waiting
		UI.BindPress(spot, function(layer, button)
			self.waiting = nil
			ns.SetBind(layer, button, "combat", { kind = "ring", name = id })
			self:Show()
			UI.Select(self, self.selected or 1)
		end)
		return true
	end
	return false
end

UI.AddPage(ringsPage)
UI.AddPage(itemsPage)
UI.AddPage(optionsPage)
UI.RingsPage, UI.RingItemsPage, UI.RingOptionsPage = ringsPage, itemsPage, optionsPage
