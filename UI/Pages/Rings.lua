-- Rings: the ring manager (as ConsolePort's Ring Manager), two tabs and one page it opens.
--   Rings:   as ConsolePort's (the author, 8 Dec): About this ring on the left, the ring drawn big in
--            the middle as it looks in the game, and the ring list on the right (From the game,
--            Filled by FamiliarPad, Yours, + New Ring). One focus (redesign group 3): the lit spot.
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
-- Only your own rings change. FamiliarPad's rings fill themselves from what you know and carry.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local ASIDE_W = 280
local SLOT, BIG_SLOT = 44, 54
-- Forever's own class rings; the rest of FamiliarPad's rings fill from bags, pet and markers.
-- (The Main Menu is the game's own Start menu, Core/MainMenu.lua: from the game too.)
local FROM_GAME = { auras = true, blessings = true, seals = true, demons = true, stones = true, mainmenu = true }

-- What the three tabs share: the ring picked, the spot picked, where Items puts a pick.
local edit = { spot = 1 }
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

-- Every ring the Rings tab shows, in its order (the Options tab's Ring choice).
local function Entries()
	local list = {}
	for _, group in ipairs(UI.RingCardGroups()) do
		for _, entry in ipairs(group.entries) do
			if entry.id then
				table.insert(list, { id = entry.id })
			end
		end
	end
	return list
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
	-- (Your own rings: a slice this character can't use is greyed, and the middle says why.)
	local known = ring and ring.own and ns.KnownSpells() or nil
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
			local missing = known and ns.SliceMissing(action, known)
			slot.icon:SetDesaturated(missing and true or false)
			slot.icon:SetAlpha(missing and 0.5 or 1)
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
		local missing = known and ns.SliceMissing(action, known)
		drawing.name:SetText(ns.ActionText(action) .. (missing and ("\n" .. missing) or ""))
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

local ringsPage, itemsPage, optionsPage, cardsPage

---------------------------------------------------------------------------------------------
-- Rings tab: the rings as cards (the AccountRings board, agreed 11 Dec; ConsolePort's ring list,
-- The author: "the same grouping and UI"). Groups on the Binds section bar, folding: this character by
-- name, My Account (every character has it), From the game (FamiliarPad fills them). A card: the name
-- in gold, "N Items", its bind here as button pictures or a muted Not Bound, and one big round
-- picture on the right. A + card ends each group you can add to: {bottom} there makes an empty
-- ring in that group. D-pad moves card to card; {bottom} opens the ring editor, {top} binds,
-- {left} opens More: Rename, Move to, Copy to, Delete Ring.
---------------------------------------------------------------------------------------------
local CARD_W, CARD_H, CARD_GAP, CARD_ROW_GAP, CARD_PIC = 266, 96, 12, 10, 64
local CARD_TOP = 24
cardsPage = { section = "Rings", tab = "Rings", title = "Rings", fold = {},
	sub = "Your rings, then My Account's, then the game's. {bottom} opens one." }

-- The groups and their cards: { group, name, entries = { { id } | { plus = place } } }.
local function CardGroups()
	local me = UnitName and UnitName("player") or "This Character"
	local groups = {
		{ group = "char", name = me, entries = {} },
		{ group = "account", name = "My Account", entries = {} },
		{ group = "game", name = "From the game", entries = {} },
	}
	for _, id in ipairs(ns.RING_ORDER) do
		local ring = ns.rings[id]
		if ring and not (ring.look and ring.look.hidden) then
			if ns.IsAccountRing(id) and ns.IsOwnRing(id) then
				table.insert(groups[2].entries, { id = id })
			elseif ns.IsOwnRing(id) then
				table.insert(groups[1].entries, { id = id })
			elseif #ring.slices > 0 then
				table.insert(groups[3].entries, { id = id })
			end
		end
	end
	table.insert(groups[1].entries, { plus = "char" })
	table.insert(groups[2].entries, { plus = "account" })
	return groups
end
UI.RingCardGroups = CardGroups

-- What a card is, as a key that outlives a redraw.
local function CardKey(item)
	return item.bar and ("bar:" .. item.bar) or item.plus and ("plus:" .. item.plus) or item.id
end

-- A ring's buttons on this character, as pictures ("Not Bound" for none).
local function CardBind(id)
	local said = {}
	for _, place in ipairs(ns.Places({ kind = "ring", name = id }) or {}) do
		table.insert(said, ns.BindKeys(place.layer, place.spot))
	end
	return #said > 0 and table.concat(said, ", ") or nil
end

local function MakeCard(parent)
	local card = UI.ListRow(parent, "rings.card", CARD_H)
	card:SetWidth(CARD_W)
	card.back = UI.Background(card, C.box)
	card.back:SetDrawLayer("BACKGROUND", -1)
	card.line = UI.Outline(card, 1, C.line)
	card.pic = card:CreateTexture(nil, "ARTWORK")
	card.pic:SetSize(CARD_PIC - 12, CARD_PIC - 12)
	card.pic:SetPoint("RIGHT", -12 - 6, 0)
	card.mask = UI.Round(card, card.pic)
	card.rim = card:CreateTexture(nil, "OVERLAY")
	card.rim:SetSize(CARD_PIC, CARD_PIC)
	card.rim:SetPoint("CENTER", card.pic, "CENTER")
	card.rim:SetAtlas("gamepad-actionbar-circleslot-border-normal")
	card.name = UI.Text(card, "GameFontNormalLarge", C.gold)
	card.name:SetPoint("TOPLEFT", 14, -12)
	card.name:SetWidth(CARD_W - 14 - CARD_PIC - 12 - 12)
	card.name:SetJustifyH("LEFT")
	card.name:SetWordWrap(false)
	card.name.padlineMayCut = true -- (About has it whole)
	card.count = UI.Text(card, "GameFontHighlight", C.text)
	card.count:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -4)
	card.bind = UI.Text(card, "GameFontHighlightSmall", C.text)
	card.bind:SetPoint("TOPLEFT", card.count, "BOTTOMLEFT", 0, -4)
	card.bind:SetWidth(CARD_W - 14 - CARD_PIC - 12 - 12)
	card.bind:SetJustifyH("LEFT")
	card.bind:SetWordWrap(false)
	card.bind.padlineMayCut = true
	-- (The + card: a dark round with a + in it.)
	card.disc = card:CreateTexture(nil, "ARTWORK")
	card.disc:SetSize(52, 52)
	card.disc:SetPoint("CENTER")
	UI.Fill(card.disc, { 1, 1, 1, 0.05 })
	card.discMask = UI.Round(card, card.disc)
	card.plus = UI.Text(card, "GameFontNormalHuge", C.muted)
	card.plus:SetPoint("CENTER", 0, 1)
	card.plus:SetText("+")
	return card
end

local function MakeBar(parent)
	local bar = UI.ListRow(parent, "rings.barrow", S.row)
	bar.bar = UI.Strip(bar, "BACKGROUND", 2)
	bar.text = UI.Text(bar, "GameFontHighlight", C.text)
	bar.text:SetPoint("LEFT", 14, 0)
	bar.count = UI.Text(bar, "GameFontHighlightSmall", C.muted)
	bar.count:SetPoint("RIGHT", -UI.FOLD_BAR - 16, 0)
	return bar
end

-- The rows of the page: a bar, then its cards in rows of `columns`.
local function CardRows(page, columns)
	local rows = {}
	for _, group in ipairs(CardGroups()) do
		local open = not page.fold[group.group]
		table.insert(rows, { { bar = group.group, name = group.name, count = #group.entries - (group.group == "game" and 0 or 1), open = open } })
		if open then
			local row
			for index, entry in ipairs(group.entries) do
				if (index - 1) % columns == 0 then
					row = {}
					table.insert(rows, row)
				end
				entry.group = group.group
				table.insert(row, entry)
			end
		end
	end
	return rows
end

local function RowHeight(row)
	return row[1].bar and (S.row + 4) or (CARD_H + CARD_ROW_GAP)
end

function cardsPage:Build(frame)
	self.frame = frame
	local aside = Aside(frame)
	self.aside = aside
	local head = UI.Text(aside, "GameFontNormalSmall", C.muted)
	head:SetPoint("TOPLEFT", S.pad, -18)
	head:SetText("About this ring")
	self.aboutHead = head
	self.ringName = UI.Text(aside, "GameFontNormalHuge", C.text)
	self.ringName:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -8)
	self.ringName:SetWidth(ASIDE_W - 2 * S.pad)
	self.ringName:SetJustifyH("LEFT")
	self.ringName:SetWordWrap(true)
	self.ringKind = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	self.ringKind:SetPoint("TOPLEFT", self.ringName, "BOTTOMLEFT", 0, -4)
	self.ringKind:SetWidth(ASIDE_W - 2 * S.pad)
	self.ringKind:SetJustifyH("LEFT")
	self.binding = Label(aside, self.ringKind, "Keybindings", 22)
	self.where = Label(aside, self.binding, "Where it lives")
	self.result = UI.ResultLine(aside, ASIDE_W - 2 * S.pad)
	self.result:SetPoint("TOPLEFT", self.where, "BOTTOMLEFT", 0, -14)
	self.area = CreateFrame("Frame", nil, frame)
	UI.Name(self.area, "rings.cards")
	self.area:SetPoint("TOPLEFT", S.pad, -CARD_TOP)
	self.area:SetPoint("BOTTOMRIGHT", aside, "BOTTOMLEFT", -S.gap, S.pad + S.smallRow)
	self.cards, self.bars = {}, {}
	self.rowCount = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	self.rowCount:SetPoint("TOPRIGHT", self.area, "BOTTOMRIGHT", 0, -6)
end

-- The card (or bar) with the focus, found again by its key.
local function Focused(page)
	local row = page.cardRows[page.row or 1]
	return row and row[math.min(page.col or 1, #row)]
end

function cardsPage:Show()
	local width = self.area:GetWidth() or 0
	if width <= 0 then
		width = UI.WINDOW.width - ASIDE_W - 2 * S.pad - S.gap
	end
	local columns = math.max(1, math.floor((width + CARD_GAP) / (CARD_W + CARD_GAP)))
	self.columns = columns
	self.cardRows = CardRows(self, columns)
	-- (Focus kept on the same card: by its key, else on the ring being edited, else the first card.)
	local want = self.focusKey or edit.id
	self.row, self.col = nil, nil
	for r, row in ipairs(self.cardRows) do
		for c, item in ipairs(row) do
			if not self.row and want and CardKey(item) == want then
				self.row, self.col = r, c
			end
		end
	end
	-- (First visit: the first ring there is, else the first card.)
	for r, row in ipairs(self.cardRows) do
		for c, item in ipairs(row) do
			if not self.row and item.id then
				self.row, self.col = r, c
			end
		end
	end
	if not self.row then
		self.row, self.col = math.min(2, #self.cardRows), 1
	end
	local item = Focused(self)
	self.focusKey = CardKey(item)
	if item and item.id then
		edit.id = item.id
	end
	-- (The view: from row `top`, as many rows as fit; the focus always in it.)
	local height = self.area:GetHeight() or 0
	if height <= 0 then
		height = 520
	end
	self.top = math.max(1, math.min(self.top or 1, self.row))
	local function Fits(top)
		local used = 0
		for r = top, self.row do
			used = used + RowHeight(self.cardRows[r])
		end
		return used - CARD_ROW_GAP <= height
	end
	while self.top < self.row and not Fits(self.top) do
		self.top = self.top + 1
	end
	local y, shown, cardAt, barAt = 0, 0, 0, 0
	for r = self.top, #self.cardRows do
		local row = self.cardRows[r]
		if y + RowHeight(row) - CARD_ROW_GAP > height then
			break
		end
		shown = r
		for c, entry in ipairs(row) do
			local on = r == self.row and c == math.min(self.col, #row)
			if entry.bar then
				barAt = barAt + 1
				local bar = self.bars[barAt] or MakeBar(self.area)
				self.bars[barAt] = bar
				bar:ClearAllPoints()
				bar:SetPoint("TOPLEFT", 0, -y)
				bar:SetPoint("TOPRIGHT", 0, -y)
				local barred = bar.bar:Set({ "options_listexpand_left", "_options_listexpand_middle",
					entry.open and "options_listexpand_right_expanded" or "options_listexpand_right" }, UI.FOLD_BAR,
					{ left = 4, right = 4, bottom = math.floor((S.row - UI.FOLD_BAR) / 2) })
				bar.text:SetText((barred and "" or (entry.open and "− " or "+ ")) .. entry.name)
				bar.count:SetText(entry.count > 0 and tostring(entry.count) or "")
				UI.Mouse.Click(bar, function()
					self.row, self.col = r, 1
					self.focusKey = CardKey(entry)
					self:OnPad("bottom")
				end)
				UI.ListRowOn(bar, on)
				bar:Show()
			else
				cardAt = cardAt + 1
				local card = self.cards[cardAt] or MakeCard(self.area)
				self.cards[cardAt] = card
				card:ClearAllPoints()
				card:SetPoint("TOPLEFT", (c - 1) * (CARD_W + CARD_GAP), -y)
				local plus = entry.plus ~= nil
				for _, part in ipairs({ card.pic, card.rim, card.name, card.count, card.bind }) do
					part:SetShown(not plus)
				end
				card.disc:SetShown(plus)
				card.plus:SetShown(plus)
				local color = on and C.gold or C.muted
				card.plus:SetTextColor(color[1], color[2], color[3], 1)
				if not plus then
					local ring = ns.rings[entry.id]
					card.name:SetText(ring.name)
					card.count:SetText(("%d Items"):format(#ring.slices))
					local bind = CardBind(entry.id)
					card.bind:SetText(bind or "Not Bound")
					local tint = bind and C.text or C.muted
					card.bind:SetTextColor(tint[1], tint[2], tint[3], 1)
					card.pic:SetTexCoord(0, 1, 0, 1)
					UI.ShowIcon(card.pic, { kind = "ring", name = entry.id })
				end
				UI.Mouse.Click(card, function()
					self.row, self.col = r, c
					self.focusKey = CardKey(entry)
					self:OnPad("bottom")
				end)
				UI.ListRowOn(card, on)
				card:Show()
			end
		end
		y = y + RowHeight(row)
	end
	for index = cardAt + 1, #self.cards do
		self.cards[index]:Hide()
	end
	for index = barAt + 1, #self.bars do
		self.bars[index]:Hide()
	end
	self.rowCount:SetShown(self.top > 1 or shown < #self.cardRows)
	self.rowCount:SetText(("Rows %d to %d of %d"):format(self.top, shown, #self.cardRows))
	self:Describe(item)
	UI.ShowResult(self, self.message)
	self.message = nil
	local hints = { { "view", "Search" }, { "lbrb", "Section" }, { "ltrt", "Tab" }, { "dpad", "Move" }, { "right", "Back" } }
	if item and item.bar then
		table.insert(hints, 1, { "bottom", item.open and "Hide" or "Show" })
	elseif item and item.plus then
		table.insert(hints, 1, { "bottom", "New Ring" })
	elseif item then
		table.insert(hints, 1, { "bottom", "Open" })
		table.insert(hints, 2, { "top", "Bind" })
		table.insert(hints, 3, { "left", "More" })
	end
	self.hints = hints
	UI.SetHints(hints)
end

-- About: the ring with the focus, where it lives, its buttons.
function cardsPage:Describe(item)
	local me = UnitName and UnitName("player") or "This Character"
	self.aboutHead:SetText(item and item.id and "About this ring" or "About this")
	if not item then
		self.ringName:SetText("")
		self.ringKind:SetText("")
		self.binding:SetText("")
		self.where:SetText("")
	elseif item.bar then
		self.ringName:SetText(item.name)
		self.ringKind:SetText(("%d %s"):format(item.count, item.count == 1 and "ring" or "rings"))
		self.binding:SetText("")
		self.where:SetText(item.bar == "account" and "Rings every character on this account has."
			or item.bar == "game" and "Rings FamiliarPad fills itself from what you know and carry. They can be copied, not changed."
			or ("Rings only %s has."):format(me))
	elseif item.plus then
		self.ringName:SetText("New Ring")
		self.ringKind:SetText(item.plus == "account" and "In My Account" or ("Only " .. me))
		self.binding:SetText("Put it on a button with {top} Bind, once it is made.")
		self.where:SetText(item.plus == "account"
			and ("Makes an empty ring in My Account: every character on this account has it. The + under %s makes one only %s has. It opens in the ring editor."):format(me, me)
			or ("Makes an empty ring only %s has. The + under My Account makes one every character has. It opens in the ring editor."):format(me))
	else
		local ring = ns.rings[item.id]
		local account = ns.IsAccountRing(item.id)
		self.ringName:SetText(ring.name)
		if ns.IsOwnRing(item.id) then
			self.ringKind:SetText(("%s · %d of %d Items"):format(account and "My Account ring" or (me .. "'s ring"), #ring.slices, ns.RING_MAX))
		else
			self.ringKind:SetText("From the game · fills itself")
		end
		self.binding:SetText(ns.WhereBound({ kind = "ring", name = item.id }))
		self.where:SetText(account and "Every character on this account has it. A change here changes it for all of them; its options go with it. Binds stay each character's own."
			or ns.IsOwnRing(item.id) and ("Only %s has it. {left} More › Move to puts it in My Account, so every character has it."):format(me)
			or "FamiliarPad fills it from what you know and carry. {left} More › Copy to makes one of your own from it.")
	end
end

function cardsPage:FocusKey()
	return self.focusKey
end

-- More: what a ring allows, in the one list (the choice list, UI/Rows.lua).
local function MoreList(page, item, card)
	local me = UnitName and UnitName("player") or "This Character"
	local own, account = ns.IsOwnRing(item.id), ns.IsAccountRing(item.id)
	local choices = {}
	if own then
		table.insert(choices, { "rename", "Rename" })
		table.insert(choices, { "move", account and ("Move to " .. me) or "Move to My Account" })
		table.insert(choices, { "copy", account and ("Copy to " .. me) or "Copy to My Account" })
		table.insert(choices, { "delete", "Delete Ring" })
	else
		table.insert(choices, { "copychar", "Copy to " .. me })
		table.insert(choices, { "copyaccount", "Copy to My Account" })
	end
	local id = item.id
	local function Done(text, to)
		if to then
			page.focusKey, edit.id = to, to
		end
		page.message = text
		page:Show()
	end
	return {
		label = "More", kind = "choice", menu = true, choices = choices, page = page, frame = card, anchor = card,
		get = function() return nil end,
		set = function(what)
			if InCombatLockdown() then
				Done("Rings change after the fight.")
				return
			end
			local name = ns.rings[id] and ns.rings[id].name or "?"
			if what == "rename" then
				-- (FamiliarPad's keyboard, above the window: the paste box was behind the cards, the author 11 Dec.)
				UI.Chat.Ask("Rename " .. name, "Up to 32 letters.", name, 32, function(text)
					ns.RenameRing(id, text)
					Done(("Renamed to %s."):format(ns.rings[id] and ns.rings[id].name or text))
				end)
			elseif what == "move" then
				local to = ns.MoveRing(id)
				Done(("%s moved to %s."):format(name, account and me or "My Account"), to)
			elseif what == "copy" or what == "copychar" or what == "copyaccount" then
				local into = what == "copyaccount" or (what == "copy" and not account)
				local to = ns.CopyRing(id, into)
				Done(("%s copied to %s."):format(name, into and "My Account" or me), to)
			elseif what == "delete" then
				UI.Confirm("Delete Ring", ("Delete %s and take it off its button? This can't be undone."):format(name), "Delete Ring", function()
					ns.DeleteRing(id)
					page.focusKey = nil
					Done(("%s deleted."):format(name))
				end)
			end
			ns.Log("ui", "rings: More › %s on %s", what, tostring(id))
		end,
		closed = function() page:Show() end,
		about = "What you can do with this ring.",
	}
end

function cardsPage:OnPad(spot)
	local rows = self.cardRows or {}
	local item = Focused(self)
	if spot == "up" or spot == "down" then
		local r = self.row + (spot == "up" and -1 or 1)
		if r < 1 then
			r = #rows
		elseif r > #rows then
			r = 1
		end
		self.row = r
		self.col = math.min(self.col or 1, #rows[r])
		self.focusKey = CardKey(rows[r][self.col])
	elseif spot == "dleft" or spot == "dright" then
		-- (Card to card in reading order, over the rows, never onto a bar.)
		local flat, at = {}, 1
		for r, row in ipairs(rows) do
			for c, each in ipairs(row) do
				if not each.bar then
					table.insert(flat, { r, c })
					if r == self.row and c == self.col then
						at = #flat
					end
				end
			end
		end
		if item and not item.bar and #flat > 0 then
			at = math.max(1, math.min(#flat, at + (spot == "dleft" and -1 or 1)))
			self.row, self.col = flat[at][1], flat[at][2]
			self.focusKey = CardKey(rows[self.row][self.col])
		end
	elseif spot == "bottom" and item then
		if item.bar then
			self.fold[item.bar] = item.open or nil
		elseif item.plus then
			if InCombatLockdown() then
				self.message = "Rings change after the fight."
			else
				edit.id, edit.spot = ns.NewRing(nil, item.plus == "account"), 1
				self.focusKey = edit.id
				ns.Log("ui", "rings: new ring %s (%s)", edit.id, item.plus)
				UI.ShowPage(ringsPage)
				return true
			end
		else
			edit.id, edit.spot = item.id, 1
			UI.ShowPage(ringsPage)
			return true
		end
	elseif spot == "top" and item and item.id then
		if InCombatLockdown() then
			self.message = "Binding waits for the fight to end."
		else
			local action = { kind = "ring", name = item.id }
			if UI.QuickBind.Enter({ carry = { action = action, text = ns.ActionText(action) }, back = self }) then
				return true
			end
		end
	elseif spot == "left" and item and item.id then
		local card
		for _, each in ipairs(self.cards) do
			if each:IsShown() and each.edge:IsShown() then
				card = each
			end
		end
		UI.OpenChoiceList(MoreList(self, item, card or self.area))
		return true
	else
		return false
	end
	self:Show()
	return true
end


---------------------------------------------------------------------------------------------
-- Rings tab
---------------------------------------------------------------------------------------------
ringsPage = { section = "Rings", tab = "Ring", title = "Rings", hidden = true,
	sub = "The ring drawn as it will look in the game." }

function ringsPage:Build(frame)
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
	middle:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -S.pad, S.pad)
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
-- 8 Dec); the other stick still walks. The one stick hold every ring uses (ns.StickHold).
function ringsPage:CatchStick(frame)
	local function Hold()
		local left = ns.RingOption(edit.id, "stick") == "Left"
		ns.StickHold("ringspage", left and { Movement = true } or { Camera = true })
	end
	frame:HookScript("OnShow", Hold)
	frame:HookScript("OnHide", function() ns.StickHold("ringspage", nil) end)
	if frame:IsShown() then
		Hold()
	end
end

function ringsPage:Show()
	self.back = cardsPage
	local ring, own = Ring(), Own()
	local count = SpotCount()
	edit.spot = math.max(1, math.min(edit.spot or 1, math.max(count, 1)))
	Draw(self.drawing, ring, own and #ring.slices < ns.RING_MAX, count > 0 and edit.spot or nil)
	self.drawing.frame:SetShown(ring ~= nil)
	if ring then
		self.ringName:SetText(ring.name)
		self.ringKind:SetText(own and ("%s · %d of %d Items"):format(ns.IsAccountRing(edit.id) and "My Account ring" or "Your ring",
			#ring.slices, ns.RING_MAX) or "From the game · fills itself")
		self.binding:SetText(ns.WhereBound({ kind = "ring", name = edit.id }))
		self.addItems:SetText(own and "{bottom} on the + spot adds one; on a spot, replaces it."
			or "Make your own ring to choose items.")
		self.options:SetText("Stick, Rename, Clear All, Delete Ring: the Options tab.")
		self.aim:SetText(count > 0 and ("Point " .. (ns.RingOption(edit.id, "stick") == "Left" and "{lstick}" or "{rstick}")
			.. " at a spot.") or "")
	else
		self.ringName:SetText("No ring")
		self.ringKind:SetText("Pick one on the Rings tab.")
		self.binding:SetText("")
		self.addItems:SetText("")
		self.options:SetText("")
		self.aim:SetText("")
	end
	UI.ShowResult(self, self.message)
	self.message = nil
	if ring and not own then
		self.note:SetText("FamiliarPad fills this ring from what you know and carry. Make your own with the + card on the Rings tab, or More › Copy to.")
	else
		self.note:SetText("")
	end
	local hints = { { "view", "Search" }, { "lbrb", "Section" }, { "right", "Back" } }
	-- (The D-pad walks the spots round the ring.)
	if count > 0 then
		table.insert(hints, { "dpad", "Spot" })
	end
	if own then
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
	self.hints = hints
	UI.SetHints(hints)
end

-- (The look pass: a move sounds when the ring or the spot changes.)
function ringsPage:FocusKey()
	return tostring(edit.id) .. ":" .. (edit.spot or 0)
end
function ringsPage:OnPad(spot)
	if spot == "up" or spot == "down" or spot == "dleft" or spot == "dright" then
		local count = SpotCount()
		if count > 0 then
			edit.spot = (edit.spot - 1 + ((spot == "dleft" or spot == "up") and -1 or 1)) % count + 1
		end
	elseif spot == "lt" or spot == "rt" then
		return true -- (the editor is one page: {right} goes back to the cards)
	elseif spot == "bottom" then
		if Own() then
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
	-- One column of tabs on L2 / R2 down the left, the spellbook's own first (the shared tab
	-- column; the author, 10 and 11 Dec).
	self.strip = UI.ActionColumn(frame, ITEMS_VISIBLE * S.row, "rings.kinds")
	self.strip.frame:SetPoint("TOPLEFT", S.pad, -76)
	local rowsW = listW - UI.ACTION_SIDE - 12
	UI.PickLines(self, frame, { visible = ITEMS_VISIBLE, height = S.row, name = "rings.row", width = rowsW,
		place = function(line, index)
			line:SetPoint("TOPLEFT", self.strip.frame, "TOPRIGHT", 12, -(index - 1) * S.row)
			line:SetWidth(rowsW)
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
	if itemsPage.strip then itemsPage.strip:Leave() end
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
	-- (Cross on one already in the ring, from a spot: it moves to that spot. The author sees what it does.)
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
			local options = ns.RingOwnOptions(edit.id)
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
			local options = ns.RingOwnOptions(edit.id)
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
				UI.Chat.Ask("Rename " .. Ring().name, "Up to 32 letters.", Ring().name, 32, function(text)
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
			edit.id = nil
			cardsPage.focusKey = nil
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

UI.AddPage(cardsPage)
UI.AddPage(ringsPage)
UI.AddPage(itemsPage)
UI.AddPage(optionsPage)
UI.RingsPage, UI.RingItemsPage, UI.RingOptionsPage, UI.RingCardsPage = ringsPage, itemsPage, optionsPage, cardsPage
