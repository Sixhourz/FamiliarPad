-- Rings: the ring manager, in three tabs (as ConsolePort's Ring Manager).
--   Rings:   as ConsolePort's (the author, 8 Dec): what the ring is and its options on the left, the
--            ring drawn big in the middle as it looks in the game (with a pointer where the
--            stick leans), and the ring list on the right (From the game, Filled by Padline,
--            Yours, + New Ring). The right stick (or D-pad left / right) picks a spot; A Replace (or Add on
--            the + spot) goes to Items to choose what goes there; X Remove.
--   Items:   everything a ring can hold, by kind (Spells, Items, Mounts, Macros, Special
--            actions, Toys); A puts it in the first free spot, or takes it out if ticked.
--   Options: this ring's Key Binding, stick and Remember Last Pick, Rename, Clear All, Delete
--            Ring, and the options for every ring.
-- Only your own rings change. Padline's rings fill themselves from what you know and carry.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local LIST_W, ASIDE_W, VISIBLE = 300, 280, 13
local SLOT, BIG_SLOT = 44, 54
-- Forever's own class rings; the rest of Padline's rings fill from bags, pet and markers.
local FROM_GAME = { auras = true, blessings = true, seals = true, demons = true, stones = true }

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
	slot.mask = slot:CreateMaskTexture()
	slot.mask:SetAllPoints(slot.icon)
	slot.mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	slot.icon:AddMaskTexture(slot.mask)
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
			slot.icon:SetTexture(UI.ActionIcon(action))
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
	local line = CreateFrame("Button", nil, parent)
	UI.Name(line, "rings.row")
	line:SetHeight(S.row)
	line.bg = UI.Fill(line:CreateTexture(nil, "BACKGROUND"), C.selected)
	line.bg:SetAllPoints()
	line.edge = UI.Fill(line:CreateTexture(nil, "ARTWORK"), C.gold)
	line.edge:SetPoint("TOPLEFT")
	line.edge:SetPoint("BOTTOMLEFT")
	line.edge:SetWidth(3)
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
	label:SetText(title:upper())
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
		local line = Line(list, LIST_W)
		line:SetPoint("TOPLEFT", 0, -(index - 1) * S.row)
		line:SetPoint("TOPRIGHT", 0, -(index - 1) * S.row)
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
	self.heading:SetFontObject("GameFontNormalLarge")
	self.subText:SetWidth(ASIDE_W - 2 * S.pad)
	self.subText:SetJustifyH("LEFT")
	self.ringName = UI.Text(aside, "GameFontNormalLarge", C.gold)
	self.ringName:SetPoint("TOPLEFT", self.subText, "BOTTOMLEFT", 0, -18)
	self.ringName:SetWidth(ASIDE_W - 2 * S.pad)
	self.ringName:SetJustifyH("LEFT")
	self.ringName:SetWordWrap(false)
	self.ringKind = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	self.ringKind:SetPoint("TOPLEFT", self.ringName, "BOTTOMLEFT", 0, -4)
	self.ringKind:SetWidth(ASIDE_W - 2 * S.pad)
	self.ringKind:SetJustifyH("LEFT")
	self.binding = Label(aside, self.ringKind, "Key Binding", 22)
	self.addItems = Label(aside, self.binding, "Add Items")
	self.options = Label(aside, self.addItems, "Options")
	self.note = UI.Text(aside, "GameFontHighlightSmall", C.yellow)
	self.note:SetPoint("BOTTOMLEFT", S.pad, 18)
	self.note:SetWidth(ASIDE_W - 2 * S.pad)
	self.note:SetJustifyH("LEFT")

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
			line.bg:SetShown(on)
			line.edge:SetShown(on)
			line.icon:SetShown(entry.id ~= nil)
			if entry.header then
				line.text:SetText("|cff9aa3ad" .. entry.header:upper() .. "|r")
				line.count:SetText("")
			elseif entry.newRing then
				line.text:SetText("|cfff0b44c+ New Ring|r")
				line.count:SetText("")
			else
				local ring = ns.rings[entry.id]
				line.icon:SetTexture(UI.ActionIcon({ kind = "ring", name = entry.id }))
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
		self.addItems:SetText(own and "Items tab ({rt})" or "Make your own ring to choose items.")
		self.options:SetText("Options tab: stick, Rename, Clear All, Delete Ring")
		self.aim:SetText(count > 0 and ("Point " .. (ns.RingOption(edit.id, "stick") == "Left" and "{lstick}" or "{rstick}")
			.. " at a spot.") or "")
	else
		self.ringName:SetText("+ New Ring")
		self.ringKind:SetText("An empty ring of your own.")
		self.binding:SetText("Put it on a button on the Options tab.")
		self.addItems:SetText("Then fill it on the Items tab.")
		self.options:SetText("")
		self.aim:SetText("")
	end
	if self.message then
		self.note:SetText(self.message)
		self.message = nil
	elseif ring and not own then
		self.note:SetText("Padline fills this ring from what you know and carry. Make your own with + New Ring.")
	else
		self.note:SetText("")
	end
	local hints = { { "right", "Back" }, { "dpad", "Ring / Spot" }, { "ltrt", "Tab" }, { "lbrb", "Section" } }
	if not ring then
		table.insert(hints, 1, { "bottom", "New Ring" })
	elseif own then
		local filled = ring.slices[edit.spot] ~= nil
		table.insert(hints, 1, { "bottom", filled and "Replace" or "Add" })
		if filled then
			table.insert(hints, 2, { "left", "Remove" })
		end
	end
	UI.SetHints(hints)
end

function ringsPage:OnPad(spot)
	local list = self.list or Entries()
	if spot == "up" or spot == "down" then
		local step = spot == "up" and -1 or 1
		local at = edit.at + step
		if list[at] and list[at].header then
			at = at + step
		end
		if list[at] and not list[at].header then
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
			edit.putAt = edit.spot
			UI.ShowPage(itemsPage)
			return true
		end
	elseif spot == "left" then
		if Own() and Ring().slices[edit.spot] then
			ns.RemoveRingSlice(edit.id, edit.spot)
		end
	else
		return false
	end
	self:Show()
	return true
end

---------------------------------------------------------------------------------------------
-- Items tab
---------------------------------------------------------------------------------------------
local function Mounts()
	local list = {}
	local journal = C_MountJournal
	if not (journal and journal.GetMountIDs and journal.GetMountInfoByID) then
		return list
	end
	for _, mountID in ipairs(journal.GetMountIDs() or {}) do
		local name, spellID, icon, _, _, _, _, _, _, hide, collected = journal.GetMountInfoByID(mountID)
		if name and spellID and collected and not hide then
			table.insert(list, { action = { kind = "spell", id = spellID, name = name }, text = name, icon = icon })
		end
	end
	table.sort(list, function(a, b) return a.text < b.text end)
	return list
end

local function Macros()
	local list = {}
	local account, character = GetNumMacros()
	local function Add(index)
		local name, icon = GetMacroInfo(index)
		if name then
			table.insert(list, { action = { kind = "macro", name = name }, text = name, icon = icon })
		end
	end
	for index = 1, account or 0 do
		Add(index)
	end
	for index = 121, 120 + (character or 0) do
		Add(index)
	end
	return list
end

local function Specials()
	local list = {}
	-- (The one list of fixed actions, Core/Specials.lua; a ring's spot runs a macro, so only
	-- Padline's own, not the game's commands.)
	for _, entry in ipairs(ns.SpecialActions()) do
		local action = entry.action
		if action.kind == "special" then
			table.insert(list, { action = action, text = ns.ActionText(action), icon = UI.ActionIcon(action) })
		end
	end
	return list
end

local function Toys()
	local list = {}
	local box = C_ToyBox
	if not (box and box.GetNumToys and box.GetToyFromIndex and box.GetToyInfo) then
		return list
	end
	for index = 1, box.GetNumToys() or 0 do
		local itemID = box.GetToyFromIndex(index)
		if itemID and itemID > 0 and (not PlayerHasToy or PlayerHasToy(itemID)) then
			local _, name, icon = box.GetToyInfo(itemID)
			if name then
				table.insert(list, { action = { kind = "toy", id = itemID }, text = name, icon = icon })
			end
		end
	end
	table.sort(list, function(a, b) return a.text < b.text end)
	return list
end

local KINDS = {
	{ "Spells", function() return UI.SpellChoices and UI.SpellChoices() or {} end },
	{ "Items", function() return UI.ItemChoices and UI.ItemChoices() or {} end },
	{ "Mounts", Mounts },
	{ "Macros", Macros },
	{ "Special actions", Specials },
	{ "Toys", Toys },
}
local ITEMS_VISIBLE = 11

itemsPage = { section = "Rings", tab = "Items", title = "Rings",
	sub = "Everything you can put in a ring, the same lists as Keybindings.", kind = 1, at = 1, top = 1 }

function itemsPage:Build(frame)
	Heading(frame, self)
	local aside = Aside(frame)
	local listW = UI.WINDOW.width - ASIDE_W - 2 * S.pad - S.gap
	local strip = CreateFrame("Frame", nil, frame)
	UI.Name(strip, "rings.kinds")
	strip:SetPoint("TOPLEFT", S.pad, -76)
	strip:SetSize(listW, 28)
	self.kindTabs = {}
	local tabW = math.floor((listW - #KINDS + 1) / #KINDS)
	for index, kind in ipairs(KINDS) do
		local tab = CreateFrame("Button", nil, strip)
		UI.Name(tab, "tabs.tab")
		tab:SetSize(tabW, 28)
		tab:SetPoint("TOPLEFT", (index - 1) * (tabW + 1), 0)
		tab.bg = UI.Fill(tab:CreateTexture(nil, "BACKGROUND"), C.box)
		tab.bg:SetAllPoints()
		tab.label = UI.Text(tab, "GameFontHighlight", C.text)
		tab.label:SetPoint("CENTER")
		tab.label:SetText(kind[1])
		tab:SetScript("OnClick", function()
			self.kind, self.at, self.top = index, 1, 1
			self:Show()
		end)
		self.kindTabs[index] = tab
	end
	self.lines = {}
	for index = 1, ITEMS_VISIBLE do
		local line = Line(frame, listW)
		line:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, -6 - (index - 1) * S.row)
		line:SetWidth(listW)
		line:SetScript("OnClick", function()
			self.at = self.top + index - 1
			self:Choose()
		end)
		self.lines[index] = line
	end
	self.empty = UI.Text(frame, "GameFontHighlight", C.muted)
	self.empty:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 10, -20)
	self.empty:SetWidth(listW - 20)
	self.empty:SetJustifyH("LEFT")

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
end

function itemsPage:Show()
	local ring, own = Ring(), Own()
	for index, tab in ipairs(self.kindTabs) do
		UI.Fill(tab.bg, index == self.kind and C.selected or C.box)
	end
	self.list = KINDS[self.kind][2]()
	if self.list[self.at] and self.list[self.at].header then
		self.at = self.at + 1
	end
	self.at = math.max(1, math.min(self.at, math.max(#self.list, 1)))
	self.top = math.max(1, math.min(self.top, self.at))
	if self.at > self.top + ITEMS_VISIBLE - 1 then
		self.top = self.at - ITEMS_VISIBLE + 1
	end
	for index, line in ipairs(self.lines) do
		local entry = self.list[self.top + index - 1]
		line:SetShown(entry ~= nil)
		if entry then
			local on = self.top + index - 1 == self.at
			line.icon:SetShown(entry.icon ~= nil)
			if entry.icon then
				line.icon:SetTexture(entry.icon)
			end
			if entry.header then
				line.text:SetText("|cff9aa3ad" .. entry.header:upper() .. "|r")
				line.count:SetText("")
				line.bg:Hide()
				line.edge:Hide()
			else
				line.text:SetText(entry.text or "?")
				local inRing = own and ns.RingSpotOf(edit.id, entry.action)
				line.count:SetText(inRing and "|cff7fd17fIn Ring|r" or "")
				line.bg:SetShown(on)
				line.edge:SetShown(on)
			end
		end
	end
	self.scroll = self.scroll or UI.ScrollBar(self.lines[1], self.lines[ITEMS_VISIBLE])
	self.scroll:Set(self.top, ITEMS_VISIBLE, #self.list)
	self.empty:SetShown(#self.list == 0)
	self.empty:SetText("Nothing here yet.")
	self.ringName:SetText(own and (ring.name:upper() .. " NOW") or "NO RING OF YOURS PICKED")
	Draw(self.drawing, own and ring or nil, own and #ring.slices < ns.RING_MAX, nil)
	self.drawing.frame:SetShown(own)
	if self.message then
		self.note:SetText(self.message)
		self.message = nil
	elseif not own then
		self.note:SetText("Pick one of your rings on the Rings tab, or make one with + New Ring.")
	elseif edit.putAt then
		self.note:SetText(("A puts it in spot %d of %s."):format(edit.putAt, ring.name))
	else
		self.note:SetText("A on an item adds it to the ring, or takes it off if it is ticked.")
	end
	UI.SetHints({ { "bottom", edit.putAt and "Choose" or "Add / Remove" }, { "right", "Back" },
		{ "dpad", "Kind" }, { "ltrt", "Tab" }, { "lbrb", "Section" } })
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
	if edit.putAt then
		local spot, why = ns.SetRingSlice(edit.id, edit.putAt, action)
		if spot then
			edit.spot, edit.putAt = spot, nil
			ringsPage.message = ("%s is in spot %d."):format(name, spot)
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
	if spot == "up" or spot == "down" then
		local step = spot == "up" and -1 or 1
		local at = self.at + step
		if self.list[at] and self.list[at].header then
			at = at + step
		end
		if self.list[at] then
			self.at = at
		end
	elseif spot == "dleft" or spot == "dright" then
		self.kind = (self.kind - 1 + (spot == "dleft" and -1 or 1)) % #KINDS + 1
		self.at, self.top = 1, 1
	elseif spot == "bottom" then
		if self:Choose() then
			return true
		end
	elseif spot == "right" and edit.putAt then
		edit.putAt = nil
		UI.ShowPage(ringsPage)
		return true
	elseif spot == "lt" or spot == "rt" or spot == "right" then
		edit.putAt = nil
		return false
	else
		return false
	end
	self:Show()
	return true
end

---------------------------------------------------------------------------------------------
-- Options tab
---------------------------------------------------------------------------------------------
optionsPage = { section = "Rings", tab = "Options", title = "Rings",
	sub = "How a ring opens and picks. This ring first, then every ring.",
	-- (X unbinds Key Binding and Y puts a setting back: the author, 8 Dec, X wasn't shown.)
	hints = { { "dpad", "Change" }, { "bottom", "Choose" }, { "right", "Back" }, { "left", "Unbind Key" },
		{ "top", "Reset To Default" }, { "ltrt", "Tab" }, { "lbrb", "Section" } } }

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

-- A row that needs A twice (Clear All, Delete Ring).
local function Twice(page, label, about, Do)
	local row = { label = label, kind = "text", about = about }
	row.get = function()
		if not Own() then
			return "Your rings only"
		end
		return page.confirm == row and "Press {bottom} again" or ""
	end
	row.format = function(value) return value end
	row.open = function()
		if not Own() then
			return
		end
		if page.confirm == row then
			page.confirm = nil
			Do()
			page:Show()
		else
			page.confirm = row
			UI.RefreshRow(row)
		end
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
	local bindRow = { label = "Key Binding", kind = "text", width = 180,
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
	local clearRow = Twice(self, "Clear All", "Takes every item out of this ring. The ring and its button stay.",
		function() ns.ClearRing(edit.id) end)
	local deleteRow = Twice(self, "Delete Ring", "Deletes this ring and takes it off its button.", function()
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
	if spot ~= "bottom" and self.confirm then
		local row = self.confirm
		self.confirm = nil
		UI.RefreshRow(row)
	end
	return false
end

UI.AddPage(ringsPage)
UI.AddPage(itemsPage)
UI.AddPage(optionsPage)
UI.RingsPage, UI.RingItemsPage, UI.RingOptionsPage = ringsPage, itemsPage, optionsPage
