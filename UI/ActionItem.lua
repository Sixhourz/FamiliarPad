-- THE action item and THE grid of them (rule 9; the author, 12 Dec 11:53 AM and 12:23 PM: "a change to
-- one must be a change to all"). Every list of actions draws them: Choose Action (Quick Bind and Your
-- Buttons, UI/Flyout.lua), Keybindings › All Actions, and the ring editor's Add To Ring. Your Buttons'
-- callouts wear the same dress (UI.ActionItemDress). Boards ActionNames and RingNames, approved
-- 12 Dec 12:55 PM CT.
--
-- An item is the game's own spellbook item (blizzard_spellbookitem.xml fdid 5408623, 1.60.1.71346:
-- 220 by 60, its button 40 at the left with the picture 36, the gold frame spellbook-item-iconframe at
-- the button's TOPLEFT -11, 1 and BOTTOMRIGHT 1, -7 (blizzard_spellbookitem.lua 5408635), the picture under
-- the game's mask spellbook-item-spellicon-mask, the name at
-- 50 and the line under it, the torn-paper backplate spellbook-item-backplate (256 by 64) at 0.33 on
-- CENTER 5, -5; the name and line centred together, the game's TextContainer). The spellbook sets them
-- 3 a row, 15 and 10 apart (blizzard_spellbookframe.xml 5484850).
--   * The line under the name says where the action sits (the caller's words: its buttons, Now in gold,
--     Not on a button dimmed, In Ring · Spot n).
--   * A spell with ranks says its rank under the name, the game's own subtext ("Rank 4"), as the spellbook
--     item writes SubName; in gold when a newer rank is known (board RankSwapPrompt section 5, the author
--     14 Dec). The place line comes under it.
--   * The one picked keeps Quick Bind's gold mark (the bar's selected border and focus shadow) and its
--     name turns gold.
--   * Start Attack On: its mark on the picture's top right corner.
-- Two sizes: full (All Actions, the spellbook's own) and compact (Choose Action and Add To Ring: 146 by
-- 52, picture 32, the name at 14).

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

UI.ACTION_ITEM = {
	full = { w = 220, h = 60, xpad = 15, ypad = 10, button = 40, icon = 36, nameX = 50, font = "GameFontHighlight", key = 16 },
	compact = { w = 146, h = 52, xpad = 8, ypad = 8, button = 36, icon = 32, nameX = 42, font = "GameFontHighlightSmall", key = 14 },
}
local ART = {
	plate = "spellbook-item-backplate", frame = "spellbook-item-iconframe", mask = "spellbook-item-spellicon-mask",
	picked = "gamepad-actionbar-squareslot-border-selected", focus = "gamepad-actionbar-focus-bg-square",
}
local PLATE_ALPHA = 0.33
local NAME_GAP = 2
local ATTACK = 12

-- The picture cut by the game's own mask for a spellbook item (blizzard_spellbookitem.xml 5408623, IconMask
-- on the Icon's corners; blizzard_spellbookitem.lua 5408635, ArtSet.Square.iconMask): its rounded corners
-- and a 3 / 64 margin keep the picture inside the gold frame and the picked mark (the author, 12 Dec 4:23 PM:
-- some spells "barely are overflowing under").
local function MaskIcon(owner, icon)
	if not (UI.HasArt(ART.mask) and owner.CreateMaskTexture and icon.AddMaskTexture) then
		return nil
	end
	local mask = owner:CreateMaskTexture()
	mask:SetAtlas(ART.mask, false, nil, nil, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(icon)
	icon:AddMaskTexture(mask)
	return mask
end

-- The spellbook's dress on any picture: the gold frame round it, as the game's item puts it on its
-- button (the button 4 bigger than the picture: TOPLEFT -11, 1 / BOTTOMRIGHT 1, -7 of the button), and
-- the backplate behind owner from left (its x in owner) to the right edge. Returns frame, plate.
function UI.ActionItemDress(owner, icon, plateLeft, plateRight, plateTop, plateBottom)
	local frame, plate
	MaskIcon(owner, icon)
	if UI.HasArt(ART.frame) then
		frame = owner:CreateTexture(nil, "OVERLAY", nil, 1)
		frame:SetAtlas(ART.frame)
		frame:SetPoint("TOPLEFT", icon, "TOPLEFT", -13, 3)
		frame:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 3, -9)
		frame.padlineOverhang = true -- (the game's frame stands out round the picture, as in its spellbook)
	end
	if UI.HasArt(ART.plate) then
		plate = owner:CreateTexture(nil, "BACKGROUND", nil, 1)
		plate:SetAtlas(ART.plate)
		plate:SetAlpha(PLATE_ALPHA)
		plate:SetPoint("TOPLEFT", owner, "TOPLEFT", plateLeft or 0, plateTop or 4)
		plate:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", plateRight or 14, plateBottom or -8)
		plate.padlineOverhang = true -- (torn paper: past the item's edge on purpose, as the game's)
	end
	return frame, plate
end

-- One item. size: "full" or "compact"; width: the item's own (Add To Ring's are wider); onClick() on a click.
function UI.ActionItem(parent, name, size, width, onClick)
	local how = UI.ACTION_ITEM[size] or UI.ACTION_ITEM.full
	local w = width or how.w
	local item = CreateFrame("Button", nil, parent)
	UI.Name(item, name)
	item:SetSize(w, how.h)
	item.how, item.w = how, w
	if UI.HasArt(ART.plate) then
		item.plate = item:CreateTexture(nil, "BACKGROUND", nil, 0)
		item.plate:SetAtlas(ART.plate)
		item.plate:SetSize(math.floor(w * 256 / 220 + 0.5), math.floor(how.h * 64 / 60 + 0.5))
		item.plate:SetPoint("CENTER", 5, -5)
		item.plate:SetAlpha(PLATE_ALPHA)
		item.plate.padlineOverhang = true
	end
	local button = CreateFrame("Frame", nil, item)
	UI.Name(button, name .. ".button")
	button:SetSize(how.button, how.button)
	button:SetPoint("LEFT", 0, 0)
	item.button = button
	local mark = math.floor(how.icon * 80 / 64 + 0.5) -- (the bar's selected border: 80 to its picture's 64)
	if UI.HasArt(ART.focus, ART.picked) then
		item.focus = button:CreateTexture(nil, "BACKGROUND", nil, 1)
		item.focus:SetAtlas(ART.focus)
		item.focus:SetSize(mark, mark)
		item.focus:SetPoint("CENTER")
		item.picked = button:CreateTexture(nil, "OVERLAY", nil, 3)
		item.picked:SetAtlas(ART.picked)
		item.picked:SetSize(mark, mark)
		item.picked:SetPoint("CENTER")
		item.picked.padlineOverhang = true
	else
		local edge = CreateFrame("Frame", nil, button)
		edge:SetPoint("TOPLEFT", -3, 3)
		edge:SetPoint("BOTTOMRIGHT", 3, -3)
		item.picked = UI.Outline(edge, 3)
		item.pickedFrame = edge
	end
	item.icon = button:CreateTexture(nil, "ARTWORK")
	item.icon:SetSize(how.icon, how.icon)
	item.icon:SetPoint("CENTER")
	UI.IconEdge(item.icon)
	item.iconMask = MaskIcon(button, item.icon)
	if UI.HasArt(ART.frame) then
		item.frame = button:CreateTexture(nil, "OVERLAY", nil, 1)
		item.frame:SetAtlas(ART.frame)
		item.frame:SetPoint("TOPLEFT", -11, 1)
		item.frame:SetPoint("BOTTOMRIGHT", 1, -7)
		item.frame.padlineOverhang = true
	end
	item.attack = UI.AttackChip(button, ATTACK)
	item.attack:SetPoint("CENTER", button, "TOPRIGHT", -3, -3)
	local textW = w - how.nameX - 2
	item.name = UI.Text(item, how.font, C.text)
	item.name:SetWidth(textW)
	item.name:SetJustifyH("LEFT")
	item.name:SetWordWrap(true)
	if item.name.SetMaxLines then
		item.name:SetMaxLines(2)
	end
	item.name.padlineMayCut = true -- (a third line ends "…": the tooltip or About has it whole)
	item.rank = UI.Text(item, "GameFontHighlightSmall", C.text)
	item.rank:SetPoint("TOPLEFT", item.name, "BOTTOMLEFT", 0, -NAME_GAP)
	item.rank:SetWidth(textW)
	item.rank:SetJustifyH("LEFT")
	item.rank:SetWordWrap(false)
	item.rank.padlineMayCut = true
	item.rank:Hide()
	item.line = UI.Text(item, "GameFontHighlightSmall", C.text)
	item.line.keySize = how.key
	item.line:SetPoint("TOPLEFT", item.name, "BOTTOMLEFT", 0, -NAME_GAP)
	item.line:SetWidth(textW)
	item.line:SetJustifyH("LEFT")
	item.line:SetWordWrap(false)
	item.line.padlineMayCut = true -- (three buttons and a count end "…"; the tooltip or About has them)
	if onClick then
		UI.Mouse.Click(item, onClick)
	end
	return item
end

-- A spell's rank as the game writes it ("Rank 4"), and whether a newer rank is known; nil for anything
-- without a rank. known: the subtext when the caller has it (the spellbook's own entry).
function UI.RankOf(action, known)
	if type(action) ~= "table" or action.kind ~= "spell" or type(action.id) ~= "number" then
		return nil
	end
	local sub = known or ns.SpellSubtext(action.id)
	if type(sub) ~= "string" or not ns.RankNumber(sub) then
		return nil
	end
	return sub, ns.NewerRank(action.id) ~= nil
end

-- Draws an item: entry (an action of UI.ActionTabs) or nil (hidden). how: { picked, line (its words),
-- lineColor, dim (on no button: the picture greyed) }.
function UI.ActionItemShow(item, entry, how)
	how = how or {}
	item:SetShown(entry ~= nil)
	if not entry then
		return
	end
	if entry.atlas then
		item.icon:SetAtlas(entry.atlas)
	else
		item.icon:SetTexture(entry.icon or 134400)
		UI.IconEdge(item.icon)
	end
	item.icon:SetDesaturated(how.dim and true or false)
	item.icon:SetAlpha(how.dim and 0.55 or 1)
	item.name:SetText(entry.text or "?")
	local rank, older = UI.RankOf(entry.action, entry.rankText)
	item.rank:SetShown(rank ~= nil)
	item.rank:SetText(rank or "")
	local rc = older and C.gold or C.text
	item.rank:SetTextColor(rc[1], rc[2], rc[3], 1)
	item.line:ClearAllPoints()
	item.line:SetPoint("TOPLEFT", rank and item.rank or item.name, "BOTTOMLEFT", 0, -NAME_GAP)
	-- (Three lines in a compact item: the name keeps one, as there is no room for two.)
	if item.name.SetMaxLines then
		item.name:SetMaxLines((rank and how.line and how.line ~= "" and item.how.h < 60) and 1 or 2)
	end
	item.line:SetText(how.line or "")
	local lc = how.lineColor or C.text
	item.line:SetTextColor(lc[1], lc[2], lc[3], 1)
	local nc = how.picked and C.title or C.text
	item.name:SetTextColor(nc[1], nc[2], nc[3], 1)
	item.picked:SetShown(how.picked and true or false)
	if item.focus then
		item.focus:SetShown(how.picked and true or false)
	end
	item.attack:SetShown(UI.AttackOn(entry.action) and true or false)
	-- (The name and its line together, in the middle of the item: the game's TextContainer.)
	local total = (item.name:GetStringHeight() or 0)
	if rank then
		total = total + NAME_GAP + (item.rank:GetStringHeight() or 0)
	end
	if how.line and how.line ~= "" then
		total = total + NAME_GAP + math.max(item.how.key, item.line:GetStringHeight() or 0)
	end
	item.name:ClearAllPoints()
	item.name:SetPoint("TOPLEFT", item, "TOPLEFT", item.how.nameX, -math.max(0, math.floor((item.how.h - total) / 2)))
end

-- THE grid: columns by rows of items from the top left, the spellbook's gaps, a scroll bar in its own
-- lane on the right, words for an empty tab. opts: { size, width (an item's), columns, rows,
-- click(at), hover(at) }. grid.frame is placed by the caller.
local Grid = {}
Grid.__index = Grid
function UI.ActionGridSize(size, width, columns, rows)
	local how = UI.ACTION_ITEM[size]
	local w = width or how.w
	return columns * w + (columns - 1) * how.xpad, rows * how.h + (rows - 1) * how.ypad
end
function UI.ActionGrid(parent, name, opts)
	local how = UI.ACTION_ITEM[opts.size]
	local w = opts.width or how.w
	local grid = setmetatable({ columns = opts.columns, rows = opts.rows, items = {}, all = {}, how = how, topRow = 1,
		size = opts.size, width = w }, Grid)
	local frame = CreateFrame("Frame", nil, parent)
	UI.Name(frame, name)
	local gw, gh = UI.ActionGridSize(opts.size, w, opts.columns, opts.rows)
	frame:SetSize(gw + UI.SCROLL_LANE, gh) -- (its scroll bar's lane too)
	grid.frame = frame
	for index = 1, opts.columns * opts.rows do
		local item = UI.ActionItem(frame, name .. ".item", opts.size, w, opts.click and function()
			opts.click((grid.topRow - 1) * grid.columns + index)
		end)
		local column, row = (index - 1) % opts.columns, math.floor((index - 1) / opts.columns)
		item:SetPoint("TOPLEFT", column * (w + how.xpad), -row * (how.h + how.ypad))
		if opts.hover then
			UI.Mouse.Hover(item, function()
				opts.hover((grid.topRow - 1) * grid.columns + index)
			end)
		end
		grid.items[index] = item
		grid.all[index] = item
	end
	grid.scroll = UI.ScrollBar(grid.items[opts.columns], grid.items[opts.columns * opts.rows])
	grid.empty = UI.Text(frame, "GameFontHighlight", C.muted)
	grid.empty:SetPoint("TOPLEFT", 10, -16)
	grid.empty:SetWidth(gw - 20)
	grid.empty:SetJustifyH("LEFT")
	grid.empty:SetText("Nothing here yet.")
	return grid
end

-- Draws list from the row that keeps at in view. show(entry, at) gives UI.ActionItemShow's how.
-- free: topRow as given, at may be out of view (the mouse wheel scrolls, the pick stays: UI.WheelScroll).
-- Returns the first row shown.
function Grid:Draw(list, at, topRow, show, free)
	local cols, rows = self.columns, self.rows
	local row = math.floor(((at or 1) - 1) / cols) + 1
	if not free then
		topRow = math.max(1, math.min(topRow or 1, row))
		if row > topRow + rows - 1 then
			topRow = row - rows + 1
		end
	end
	topRow = math.max(1, math.min(topRow or 1, math.max(1, math.ceil(#list / cols) - rows + 1)))
	self.topRow = topRow
	for index, item in ipairs(self.items) do
		local n = (topRow - 1) * cols + index
		local entry = list[n]
		UI.ActionItemShow(item, entry, entry and show(entry, n) or nil)
	end
	self.scroll:Set(topRow, rows, math.ceil(#list / cols))
	self.empty:SetShown(#list == 0)
	return topRow
end

-- Shows only the first rows rows (up to the rows it was made with): the frame and its scroll bar
-- take their height. True when it changed (draw it again).
function Grid:SetRows(rows)
	rows = math.max(1, math.min(rows, #self.all / self.columns))
	if rows == self.rows then
		return false
	end
	self.rows = rows
	local count = self.columns * rows
	for index, item in ipairs(self.all) do
		self.items[index] = index <= count and item or nil
		if index > count then
			item:Hide()
		end
	end
	local _, height = UI.ActionGridSize(self.size, self.width, self.columns, rows)
	self.frame:SetHeight(height)
	self.scroll:SetPoint("BOTTOMLEFT", self.all[count], "BOTTOMRIGHT", UI.SCROLL_GAP, 0)
	return true
end

-- The item drawing the action at at, while it shows.
function Grid:ItemAt(at)
	local item = self.items[at - (self.topRow - 1) * self.columns]
	return item and item:IsShown() and item or nil
end
