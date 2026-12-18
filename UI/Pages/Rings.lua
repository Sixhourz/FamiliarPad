-- Rings: the ring manager (as ConsolePort's Ring Manager), two tabs and the editor they open.
--   Rings:   the rings as cards in groups (this character, My Account, From the game); {bottom}
--            opens the ring editor, {top} binds, a + card makes a ring.
--   The ring editor (one page, board RingEditorList, the author 12 Dec): Add To Ring's list on the left
--            in the shared tab row (L2 / R2: the spellbook's own tabs, then Items, Mounts, Macros,
--            Special actions, Toys; UI.ActionTabs { ring = true }), the ring on the right at its
--            real size. The ring's stick picks the spot; {bottom} puts the lit row in it; {left}
--            Remove; {top} Bind; {right} back to the cards. What a press did shows as the result line.
--   Options: this ring's Keybindings, stick and Remember Last Pick, Rename, Clear All, Delete
--            Ring (those two ask first, UI.Confirm), and the options for every ring.
-- Only your own rings change. FamiliarPad's rings fill themselves from what you know and carry.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode, as the window. Its OnShow / OnHide hooks on its own frames stay
-- the frame's: the hold is given back as the window closes, whenever that is.)
ns.Part("RingsPage")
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

-- A ring from the game whose spots are picked here: the Totems ring (Core/Totems.lua). Its list shows
-- as an own ring's, and {bottom} makes the lit totem its element's.
local function Picks()
	local ring = Ring()
	return ring and not Own() and ring.look and ring.look.totems and true or false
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
-- the way Rings › Look makes every ring look: the background's darkness and how the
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
		-- (A quick chat phrase: its words, as on the ring itself, UI/Ring.lua.)
		local words = UI.SliceWords(slot, action, radius, count, size >= SLOT and "GameFontHighlight" or "GameFontHighlightSmall")
		UI.SliceWordsLit(slot, picked)
		if not words and action == nil then
			slot.icon:Hide()
		end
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

local ringsPage, optionsPage, cardsPage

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
	local map = ns.BoundMap and ns.BoundMap()
	for _, id in ipairs(ns.RING_ORDER) do
		local ring = ns.rings[id]
		if ring and ns.RingListed(id, map) then
			if ns.IsAccountRing(id) and ns.IsOwnRing(id) then
				table.insert(groups[2].entries, { id = id })
			elseif ns.IsOwnRing(id) then
				table.insert(groups[1].entries, { id = id })
			else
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
	card.disc:SetPoint("CENTER", 0, 9)
	UI.Fill(card.disc, { 1, 1, 1, 0.05 })
	card.discMask = UI.Round(card, card.disc)
	card.plus = UI.Text(card, "GameFontNormalHuge", C.muted)
	card.plus:SetPoint("CENTER", card.disc, "CENTER", 0, 1)
	card.plus:SetText("+")
	-- (The + card says what it makes: an icon with a label, the review of 15 Dec.)
	card.plusLabel = UI.Text(card, "GameFontHighlightSmall", C.muted)
	card.plusLabel:SetPoint("TOP", card.disc, "BOTTOM", 0, -4)
	card.plusLabel:SetText("New Ring")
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
				card.plusLabel:SetShown(plus)
				local color = on and C.gold or C.muted
				card.plus:SetTextColor(color[1], color[2], color[3], 1)
				card.plusLabel:SetTextColor(color[1], color[2], color[3], 1)
				if not plus then
					local ring = ns.rings[entry.id]
					card.name:SetText(ring.name)
					card.count:SetText(("%d Items"):format(#ring.slices))
					local bind = CardBind(entry.id)
					card.bind:SetText(bind or "Not Bound")
					local tint = bind and C.text or C.muted
					card.bind:SetTextColor(tint[1], tint[2], tint[3], 1)
					card.pic:SetTexCoord(0, 1, 0, 1)
					card.pic:SetTexture(nil)
					-- (A ring with no picture of its own shows its first item's, never an empty
					-- circle: the review of 15 Dec.)
					if not UI.ShowIcon(card.pic, { kind = "ring", name = entry.id }) then
						for _, slice in ipairs(ring.slices) do
							if type(slice) == "table" and UI.ShowIcon(card.pic, slice) then
								break
							end
						end
					end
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
		self.where:SetText(account and "Every character on this account has it; a change here changes it for all.\nBinds: each character's own."
			or ns.IsOwnRing(item.id) and ("Only %s has it.\nEvery character: {left} More › Move to My Account."):format(me)
			or "FamiliarPad fills it from what you know and carry.\nYour own copy: {left} More › Copy to My Account.")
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
				local id = ns.NewRing(nil, item.plus == "account")
				self.focusKey = id
				ns.Log("ui", "rings: new ring %s (%s)", id, item.plus)
				UI.EditRing(id, 1)
				return true
			end
		else
			UI.EditRing(item.id, 1)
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
-- The ring editor, with Add To Ring in it (the author, 11 Dec 12:27 PM CT; board RingEditorList, approved
-- 12 Dec 9:36 AM CT): one page. The left half is everything a ring can hold, in the shared tab
-- row across its top (L2 / R2, the D-pad Up onto it: rule 10; the author 18 Dec) and THE grid of action
-- items under it, three a row with their names (UI.ActionGrid, compact; board RingNames, the author 12 Dec
-- 12:23 PM: one shared piece for every list of actions), the D-pad moving through it; the right half
-- is the ring at its real size, its name, whose it is, how many and its button over it. The ring's
-- own stick picks the spot, so one hand moves through the list while the other points at the ring.
-- {bottom}: the lit row goes in the picked spot (Add on the + spot, Replace on a filled one, Move Here
-- for one already in the ring). After an add on the + spot the pick moves on to the new + spot;
-- after a replace or a move it stays. {left}: Remove the picked spot. {top}: Bind this ring (Quick
-- Bind, then back here). {right}: Back to Rings. A ring from the game shows on the right and the
-- left says how to make one you can change: no list.
---------------------------------------------------------------------------------------------
-- (The list half is as wide as its tab row needs: nine tabs (three specs, Items, Mounts, Macros, Special
-- actions, Toys) with each one's longest word whole, a warlock's Demonology and Destruction the widest.
-- The tab row on top takes a row's height, so six rows of three.)
local LIST_W = 700
local ITEM_COLUMNS, ITEM_ROWS = 3, 6
local ITEM_W = math.floor((LIST_W - UI.SCROLL_LANE - (ITEM_COLUMNS - 1) * UI.ACTION_ITEM.compact.xpad) / ITEM_COLUMNS)

ringsPage = { section = "Rings", tab = "Ring", title = "Rings", hidden = true,
	sub = "The ring drawn as it will look in the game.", tabIndex = 1, at = 1, top = 1 }

function ringsPage:Build(frame)
	-- The list half.
	self.listHead = UI.Text(frame, "GameFontNormalSmall", C.muted)
	self.listHead:SetPoint("TOPLEFT", S.pad, -14)
	self.listHead:SetText("Add To Ring")
	self.strip = UI.ActionRow(frame, LIST_W, "rings.kinds")
	self.strip.frame:SetPoint("TOPLEFT", S.pad, -36)
	self.items = UI.ActionGrid(frame, "rings.grid", { size = "compact", width = ITEM_W, columns = ITEM_COLUMNS,
		rows = ITEM_ROWS,
		click = function(at)
			if self.list and self.list[at] then
				self.at = at
				self.strip:Leave()
				self:OnPad("bottom")
			end
		end })
	self.items.frame:SetPoint("TOPLEFT", self.strip.frame, "BOTTOMLEFT", 0, -6)
	self.empty = self.items.empty
	self.listCount = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	self.listCount:SetPoint("TOPLEFT", self.items.frame, "BOTTOMLEFT", 0, -6)
	-- (A ring from the game: in place of the list, how to make one you can change.)
	self.note = UI.Text(frame, "GameFontHighlight", C.muted)
	self.note:SetPoint("TOPLEFT", S.pad, -40)
	self.note:SetWidth(LIST_W - 20)
	self.note:SetJustifyH("LEFT")
	local divider = UI.Fill(frame:CreateTexture(nil, "ARTWORK"), C.line or { 1, 1, 1, 0.12 })
	divider:SetPoint("TOPLEFT", S.pad + LIST_W + 16, -8)
	divider:SetPoint("BOTTOMLEFT", S.pad + LIST_W + 16, S.pad)
	divider:SetWidth(1)

	-- The ring half: its name, whose it is and its button, the ring, and what {bottom} does there.
	local right = CreateFrame("Frame", nil, frame)
	UI.Name(right, "rings.middle")
	right:SetPoint("TOPLEFT", S.pad + LIST_W + 32, -8)
	right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -S.pad, S.pad)
	-- (The words span the ring half, whatever its width.)
	self.ringName = UI.Text(right, "GameFontNormalHuge", C.text)
	self.ringName:SetPoint("TOPLEFT", 0, -6)
	self.ringName:SetPoint("TOPRIGHT", 0, -6)
	self.ringName:SetWordWrap(false)
	self.ringKind = UI.Text(right, "GameFontHighlightSmall", C.muted)
	self.ringKind:SetPoint("TOPLEFT", self.ringName, "BOTTOMLEFT", 0, -6)
	self.ringKind:SetPoint("TOPRIGHT", self.ringName, "BOTTOMRIGHT", 0, -6)
	self.ringKind:SetWordWrap(false)
	self.drawing = MakeDrawing(right, SLOT)
	self.drawing.frame:SetPoint("CENTER", 0, 4)
	self.aim = UI.Text(right, "GameFontHighlightSmall", C.muted)
	self.aim:SetPoint("BOTTOMLEFT", 0, 42)
	self.aim:SetPoint("BOTTOMRIGHT", 0, 42)
	self.put = UI.Text(right, "GameFontHighlight", C.text)
	self.put:SetPoint("BOTTOMLEFT", 0, 6)
	self.put:SetPoint("BOTTOMRIGHT", 0, 6)
	self.put:SetWordWrap(false)
	-- (What a press did shows where the {bottom} line is, for two seconds, as on the other pages.)
	self.result = UI.ResultLine(right, 460)
	self.result:SetPoint("BOTTOM", 0, 2)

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

-- Opens the editor on a ring (from the cards): a new visit starts the list on its first tab.
function UI.EditRing(id, spot)
	edit.id, edit.spot = id, spot or 1
	ringsPage.tabIndex, ringsPage.at, ringsPage.top = 1, 1, 1
	if ringsPage.strip then
		ringsPage.strip:Leave()
	end
	UI.ShowPage(ringsPage)
end

-- What {bottom} does with the lit row on the picked spot: "Add", "Replace", "Move Here" or nil
-- (it is that spot already), and the line under the ring that says so.
function ringsPage:Put(entry)
	local ring = Ring()
	local action = entry and not entry.header and entry.action
	if ring and Picks() and action then
		local element = ns.TotemElement(action)
		if not element then
			return nil, "Only totems go in this ring."
		end
		local name, pick = ns.ActionText(action), ns.TotemPick(element)
		if pick and ns.SameAction(pick, action) then
			return nil, ("%s is your %s totem."):format(name, element.name)
		end
		return "Pick", ("{bottom} makes %s your %s totem."):format(name, element.name)
	end
	if not (ring and Own() and action) then
		return nil
	end
	local name = ns.ActionText(action)
	local here = ns.RingSpotOf(edit.id, action)
	local filled = ring.slices[edit.spot]
	if here and (here == edit.spot or not filled) then
		-- (On the + spot, one already in the ring stays where it is: Move Here is for a filled spot.)
		return nil, ("%s is in spot %d."):format(name, here)
	elseif here then
		return "Move Here", ("{bottom} moves %s from spot %d to spot %d."):format(name, here, edit.spot)
	elseif filled then
		return "Replace", ("{bottom} puts %s in spot %d, in place of %s."):format(name, edit.spot, ns.ActionText(filled))
	elseif #ring.slices >= ns.RING_MAX then
		return nil, ("This ring is full (%d). {left} takes the picked spot out."):format(ns.RING_MAX)
	end
	return "Add", ("{bottom} puts %s in spot %d."):format(name, edit.spot)
end

function ringsPage:Show()
	self.back = cardsPage
	local ring, own = Ring(), Own()
	local listed = own or Picks()
	local count = SpotCount()
	edit.spot = math.max(1, math.min(edit.spot or 1, math.max(count, 1)))
	Draw(self.drawing, ring, own and #ring.slices < ns.RING_MAX, count > 0 and edit.spot or nil)
	self.drawing.frame:SetShown(ring ~= nil)
	-- The list (your own rings only).
	self.tabList = listed and UI.ActionTabs({ ring = true }) or {}
	self.tabIndex = math.max(1, math.min(self.tabIndex or 1, math.max(#self.tabList, 1)))
	local tab = self.tabList[self.tabIndex]
	self.list = {}
	for _, entry in ipairs(tab and tab.entries or {}) do
		if not entry.header then
			table.insert(self.list, entry) -- (a grid has no headings: the tab names the kind)
		end
	end
	self.at = math.max(1, math.min(self.at or 1, math.max(1, #self.list)))
	self.strip.frame:SetShown(listed)
	self.items.frame:SetShown(listed)
	self.listHead:SetShown(listed)
	self.listHead:SetText(own and "Add To Ring" or "Pick Totems")
	if listed then
		self.strip:Set(self.tabList, self.tabIndex, function(index)
			self.tabIndex, self.at, self.top = index, 1, 1
			self:Show()
		end)
		local picking = not self.strip.focused
		self.top = self.items:Draw(self.list, self.at, self.wheelTop or self.top, function(entry, at)
			local spot = entry.action and ns.RingSpotOf(edit.id, entry.action)
			local element = spot and not own and ns.TotemElement(entry.action)
			return { picked = at == self.at and picking, line = element and ("In Ring · %s"):format(element.name)
				or spot and ("In Ring · Spot %d"):format(spot) or "", lineColor = C.green }
		end, self.wheelTop ~= nil)
		self.wheelTop = self.wheelTop and self.top
		self.listCount:SetText(tab and ("%d in %s"):format(#self.list, tab.name) or "")
	else
		self.empty:Hide()
		self.listCount:SetText("")
	end
	self.listCount:SetShown(listed)
	-- The ring half.
	local bound = ring and ns.WhereBound({ kind = "ring", name = edit.id })
	if ring then
		self.ringName:SetText(ring.name)
		local whose = not own and "From the game" or ns.IsAccountRing(edit.id) and "My Account ring" or "Your ring"
		self.ringKind:SetText(("%s · %d of %d Items · %s"):format(whose, #ring.slices, ns.RING_MAX,
			bound ~= "" and bound or "|cff9aa3adNot Bound|r"))
		self.aim:SetText(count > 0 and ("Point " .. (ns.RingOption(edit.id, "stick") == "Left" and "{lstick}" or "{rstick}")
			.. " at a spot.") or "")
	else
		self.ringName:SetText("No ring")
		self.ringKind:SetText("Pick one on the Rings tab.")
		self.aim:SetText("")
	end
	if ring and not listed then
		self.note:SetText("FamiliarPad fills this ring from what you know and carry. More › Copy to on the Rings tab makes one you can change.")
	else
		self.note:SetText("")
	end
	local label, line = self:Put(self.list[self.at])
	if listed and not (self.strip.focused and self.strip.frame:IsShown()) then
		self.put:SetText(line or "")
	else
		self.put:SetText("")
	end
	UI.ShowResult(self, self.message)
	self.message = nil
	-- (The result line shows where the {bottom} line is, for its two seconds.)
	self.put:SetShown(not (self.result and self.result:IsShown()))
	local hints = {}
	if listed and label then
		table.insert(hints, { "bottom", label })
	end
	if own and ring.slices[edit.spot] then
		table.insert(hints, { "left", "Remove" })
	elseif not own and ring and ring.slices[edit.spot] and ring.slices[edit.spot].element then
		table.insert(hints, { "left", "Leave Out" })
	end
	-- (the author, 9 Dec: "bind directly from the rings tab when hovering over a ring".)
	if ring then
		table.insert(hints, { "top", "Bind" })
	end
	table.insert(hints, { "view", "Search" })
	table.insert(hints, { "lbrb", "Section" })
	if listed then
		table.insert(hints, { "ltrt", "Tab" })
		table.insert(hints, { "dpad", "Move" })
	end
	table.insert(hints, { "right", "Back" })
	self.hints = hints
	UI.SetHints(hints)
end

-- (The look pass: a move sounds when the ring, the spot, the tab or the row changes.)
function ringsPage:FocusKey()
	return tostring(edit.id) .. ":" .. (edit.spot or 0) .. ":" .. (self.tabIndex or 0) .. ":" .. (self.at or 0)
end

-- {bottom}: the lit row into the picked spot.
function ringsPage:Choose()
	local entry = self.list and self.list[self.at]
	local action = entry and not entry.header and entry.action
	if action and Picks() then
		if self:Put(entry) then
			local element = ns.SetTotemPick(action)
			self.message = element and ("%s is your %s totem."):format(ns.ActionText(action), element.name)
		end
		return
	end
	if not (action and Own()) then
		return
	end
	local name = ns.ActionText(action)
	if not self:Put(entry) then
		return -- (already there, or full: nothing to do, and the prompt line offers nothing)
	end
	local was = ns.RingSpotOf(edit.id, action)
	local plus = Ring().slices[edit.spot] == nil
	local spot, why = ns.SetRingSlice(edit.id, edit.spot, action)
	if not spot then
		self.message = why == "full" and ("This ring is full (%d). {left} takes the picked spot out."):format(ns.RING_MAX)
			or "That can't go in this ring."
		return
	end
	self.message = was and ("%s moved from spot %d to spot %d."):format(name, was, spot)
		or ("%s is in spot %d."):format(name, spot)
	-- (After an add on the + spot the pick moves on to the new + spot, so {bottom} again adds the
	-- next; after a replace or a move it stays.)
	edit.spot = (plus and not was) and spot + 1 or spot
	ns.Log("ui", "rings: %s -> %s spot %d", name, tostring(edit.id), spot)
end

-- The mouse wheel scrolls the grid, the pick stays (UI.WheelScroll; UI.WheelDone on the next press).
function ringsPage:Wheel(delta)
	if not (Own() or Picks()) then
		return
	end
	self.wheelTop = math.max(1, (self.wheelTop or self.top or 1) + (delta > 0 and -1 or 1))
	self:Show()
end

function ringsPage:OnPad(spot)
	local own = Own() or Picks()
	local count = #(self.list or {})
	if own and self.strip:Pad(spot, { at = self.at or 1, columns = ITEM_COLUMNS, count = count, tab = self.tabIndex,
		tabs = #(self.tabList or {}), top = self.top,
		SetTab = function(index) self.tabIndex, self.at, self.top = index, 1, 1 end,
		SetAt = function(at) self.at = at end }) then
		-- (onto / off the tab row, or along it)
	elseif own and (spot == "up" or spot == "down" or spot == "dleft" or spot == "dright") then
		self.at = UI.GridMove(self.at or 1, count, ITEM_COLUMNS, spot)
	elseif spot == "up" or spot == "down" or spot == "dleft" or spot == "dright" then
		-- (A ring from the game: nothing to move through.)
	elseif spot == "lt" or spot == "rt" then
		if own then
			local count = math.max(1, #(self.tabList or {}))
			self.tabIndex = (self.tabIndex - 1 + (spot == "lt" and -1 or 1)) % count + 1
			self.at, self.top = 1, 1
		end
	elseif spot == "bottom" then
		if own then
			self:Choose()
		end
	elseif spot == "left" then
		local gone = own and Ring().slices[edit.spot]
		local element = gone and Picks() and ns.TotemElement(gone)
		if element then
			ns.LeaveOutTotem(element)
			self.message = ("%s is left out. {bottom} on a %s totem brings it back."):format(element.name, element.name)
		elseif gone and not Picks() then -- (on the Totems ring, Drop Next Totem stays)
			ns.RemoveRingSlice(edit.id, edit.spot)
			self.message = ("%s came out of spot %d."):format(ns.ActionText(gone), edit.spot)
		end
	elseif spot == "top" then
		-- Bind: the ring in hand in Quick Bind, as Bind on a row of Keybindings > Binds; this
		-- page comes back after.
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
		choices = { { "every", "Same as All Rings" }, { "Right", "{rstick}" }, { "Left", "{lstick}" } },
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
		about = "The stick that points at a spot in this ring.\nSame as All Rings: follows Aim Stick under All Rings." }
	local rememberRow = { label = "Remember Last Pick", kind = "choice",
		choices = { { "every", "Same as All Rings" }, { "on", "On" }, { "off", "Off" } },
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
		{ { "This Ring", { ringRow, bindRow, stickRow, rememberRow, renameRow } } },
		{ { "All Rings", {
			{ label = "Cast On", kind = "choice", get = castGet, default = ns.defaults.rings.castOn,
				set = function(value)
					castSet(value)
					ns.ApplyStickButtons("Cast On")
				end,
				choices = { { "stick", "Stick Release" }, { "button", "Button Release" } },
				about = "Stick Release: point, then let the stick go back to the middle; it casts then, as the game's rings do.\nButton Release: it casts when you let go of the ring's button." },
			{ label = "Aim Stick", kind = "choice", get = stickGet, set = stickSet, default = ns.defaults.rings.stick,
				choices = { { "Right", "{rstick}" }, { "Left", "{lstick}" } },
				about = "The stick that points at a spot while a ring is open." },
			{ label = "Stick Distance", kind = "slider", get = minGet, set = minSet, default = ns.defaults.rings.stickMin,
				min = 0.2, max = 0.9, step = 0.05, format = function(v) return v and ("%d%%"):format(v * 100 + 0.5) or "" end,
				about = "How far the stick must lean before a spot is picked. Letting go nearer the middle picks nothing." },
			{ label = "Remember Last Pick", kind = "toggle", get = rememberGet, set = rememberSet, default = ns.defaults.rings.remember,
				about = "On: letting go in the middle casts the spot you picked last time in that ring. Off: it casts nothing." },
		} } },
		-- (What can't be undone goes last, under its own heading, as on Profiles: the review of 15 Dec.)
		{ { "Start Over", { clearRow, deleteRow } } },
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
UI.AddPage(optionsPage)
UI.RingsPage, UI.RingOptionsPage, UI.RingCardsPage = ringsPage, optionsPage, cardsPage
