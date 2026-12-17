-- Bags: the game's own bag in FamiliarPad's look (the author, 11 Dec 7:22 AM CT, after trying BagPad in his
-- game: "take the actual bag and redesign it", so every function the game gives it keeps working;
-- board BagsGameLook; spec doc, "Bags: the game's own bag in FamiliarPad's look"). FamiliarPad's own
-- bag window is retired.
--
-- Promises:
--  1. Every press on the bags is the game's: Cross picks up and puts down, Square does the item's
--     job, Triangle More Actions, Circle closes, L2 / R2 move between open windows, the mouse as the
--     game's. FamiliarPad never binds a key for the bags, never opens, closes, hides or rewrites a
--     part of them, and never calls the game's bag code: it only draws (its own textures, and the
--     game's art faded with SetAlpha) and, out of a fight, sets where they sit and their size.
--  2. The game's own frame, title, count and portrait as the game draws them, Look on or off
--     (16 Dec: FamiliarPad's frame round it looked worse than the game's).
--  3. With FamiliarPad's Look on: the item level on gear; the cells, their quality edges, count,
--     quest mark, junk coin, new-item glow and cooldown stay as the game draws them.
--  4. The item the pointer is on glows in its quality colour (white on a plain item or an empty
--     cell: the author, 11 Dec 3:14 PM).
--  5. They open where Interface › Bags › Position says, at its Size, whole on the screen; in a
--     fight the game's own place, until the fight ends.
--  6. Look Off: the game's bag exactly as the game draws it.
--
-- Facts (containerframe.lua 5613773 / .xml 5613972, smartnavigation.lua 6188143, at 1.60.1.71346;
-- GAME_FACTS "The game's bags"): with the pad the bag is always ContainerFrameCombinedBags; the
-- game sets its scale and pins it bottom right in UpdateContainerFrameAnchors on every open, so the
-- place is set again after it (a post-hook, BagPad's and Controller Forever's way); the pointer
-- locks the button's highlight and runs its OnEnter; the bag has the controller while its own
-- footer (gamepadFooter, FocusGamepad) shows. Hiding a part of the game's runs its OnHide in
-- FamiliarPad's name (taint): parts are faded, never hidden. Nothing here is made while the bag is
-- open (the pointer builds its grid from what is there); the art is made at login.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("GameBags")
local UI = ns.UI
local C = UI.COLOR

local GameBags = {}
UI.GameBags = GameBags

local MARGIN = 24 -- from the screen's edge
local SHADOW = 88 / 64 -- the bar's slot shadow, as a part of the slot
-- the focus glow, as a part of the slot: the game's own, 5 wider each side than the button
-- (actionbarbutton.xml fdid 7050712, SquareGlowFocus; the -c60 art is not in the game: the author's
-- check, 11 Dec 9:30 PM)
local GLOW = 74 / 64
local LEVEL_FONT = "NumberFontNormalSmall"

local dress -- FamiliarPad's frame under the game's bag: the fill, the metal frame, the glow, the band
local cells = setmetatable({}, { __mode = "k" }) -- the game's item button -> FamiliarPad's parts

local Bag = ns.Game.Bags

function GameBags.Frame()
	return Bag()
end

-- Whether FamiliarPad's Look is on now (and the pad is in use: the game's mouse bags are left alone).
function GameBags.On()
	return ns.db and ns.db.bags.look ~= false and part.on
end

---------------------------------------------------------------------------
-- Where they sit.

-- The game's own scale for the bags (containerframe.lua GetContainerScale), times Size.
local function GameScale()
	local get = rawget(_G, "GetContainerScale")
	local ok, scale = pcall(get or function() return 1 end)
	return ok and type(scale) == "number" and scale > 0 and scale or 1
end

-- The bag alone on the screen, in UIParent's units.
local SideWidth
-- (Bags On The Side, below: the column's room, also in Edit Mode's sample.)
local SIDE_GAP = 6 -- between the bag's edge and the column's frame, in the bag's units
local SIDE_PAD = 9 -- the column's frame round its pictures
local SIDE_CELL = 37 -- a picture (the game's item size)
function GameBags.BagSize()
	local bag = Bag()
	local width, height = bag and bag:GetWidth() or 0, bag and bag:GetHeight() or 0
	if width <= 0 or height <= 0 then
		width, height = 467, 480 -- (ten cells of 37 and the game's padding; before the first open)
	end
	local scale = GameScale() * (ns.db.bags.scale or 1)
	return width * scale, height * scale
end

-- Their size on the screen with the bags' column on the left (Edit Mode's box, Position's room).
function GameBags.Size()
	local width, height = GameBags.BagSize()
	return width + SideWidth() * GameScale() * (ns.db.bags.scale or 1), height
end

-- Their middle, from the middle of the screen in UIParent's units, as Edit Mode counts; always whole
-- on the screen. Bottom Right is the game's own place.
function GameBags.Spot()
	local width, height = GameBags.Size()
	local halfW, halfH = UIParent:GetWidth() / 2, UIParent:GetHeight() / 2
	local where, at = ns.db.bags.where, ns.db.bags.at
	local x, y
	if where == "left" then
		x, y = -halfW + MARGIN + width / 2, 0
	elseif where == "right" then
		x, y = halfW - MARGIN - width / 2, 0
	elseif where == "middle" then
		x, y = 0, 0
	elseif where == "edit" and at then
		x, y = at.x, at.y
	else
		local bag = Bag()
		local right, bottom = bag and bag:GetRight(), bag and bag:GetBottom()
		local scale = bag and bag:GetEffectiveScale() / UIParent:GetEffectiveScale() or 1
		if right and bottom then
			x, y = right * scale - width / 2 - halfW, bottom * scale + height / 2 - halfH
		else
			x, y = halfW - MARGIN - width / 2, -halfH + 100 + height / 2
		end
	end
	x = math.max(-halfW + width / 2, math.min(halfW - width / 2, x))
	y = math.max(-halfH + height / 2, math.min(halfH - height / 2, y))
	return x, y
end

-- After the game has placed them (and when a setting changes): Size, and the place Position says.
local SampleFollows
ns.SafeSlot("bag place", { kind = "secure" })
function GameBags.Place()
	if SampleFollows then
		SampleFollows()
	end
	local bag = Bag()
	if not bag or not ns.db or not part.on then
		return
	end
	if InCombatLockdown() then
		-- (The bag's cells are the game's secure buttons: a fight refuses this. Once it ends: Core/Safe.lua.)
		ns.WhenSafe("bag place", function() GameBags.Place() end, { kind = "secure" })
		return
	end
	local size = ns.db.bags.scale or 1
	local where = ns.db.bags.where
	if (where == "bottomright" or not where) and size == 1 then
		return -- (the game's own place and size: nothing to do)
	end
	local base = GameScale()
	local scale = base * size
	if where == "bottomright" or not where then
		-- (The game's corner, kept: its offsets were in the bag's own units at the game's scale.)
		local point, parent, rel, x, y = bag:GetPoint(1)
		if point then
			local was = bag:GetScale() or base
			bag:SetScale(scale)
			bag:ClearAllPoints()
			bag:SetPoint(point, parent, rel, (x or 0) * was / scale, (y or 0) * was / scale)
		end
		return
	end
	bag:SetScale(scale)
	local x, y = GameBags.Spot()
	x = x + SideWidth() * scale / 2 -- (Spot is the middle of the bag and its column together)
	local ratio = UIParent:GetEffectiveScale() / bag:GetEffectiveScale()
	bag:ClearAllPoints()
	bag:SetPoint("CENTER", UIParent, "CENTER", x * ratio, y * ratio)
end

-- Interface › Bags › Position.
local POSITIONS = { left = true, middle = true, right = true, bottomright = true, edit = true }
function GameBags.SetPosition(where)
	assert(POSITIONS[where], "no position " .. tostring(where))
	ns.db.bags.where = where
	ns.Log("ui", "bags position = %s", where)
	GameBags.Place()
end

---------------------------------------------------------------------------
-- The frame round the bag.

local function FreeText()
	local free, total = 0, 0
	for _, bag in ipairs(ns.BagList()) do
		local slots = C_Container.GetContainerNumSlots(bag) or 0
		total = total + slots
		free = free + (C_Container.GetContainerNumFreeSlots(bag) or 0)
	end
	return ("Bags · Free %d of %d"):format(free, total), free, total
end
GameBags.FreeText = FreeText

-- The band's words: with a note (a kind of item, when a part of the bag names one) between the two.
local note
local function Title()
	local text, free, total = FreeText()
	if note then
		text = ("Bags · %s · Free %d of %d"):format(note, free, total)
	end
	return text
end
function GameBags.Note(text)
	if text == note then
		return
	end
	note = text
	if dress and dress.title and GameBags.On() then
		dress.title:SetText(Title())
	end
end

-- The game's parts FamiliarPad draws in place of, faded (never hidden).
local function GameParts(bag)
	-- (The portrait stays: it is the bag menu button too, which the pointer lands on.)
	local list = {}
	for _, key in ipairs({ "NineSlice", "Bg", "TitleContainer", "CountContainer" }) do
		if bag[key] then
			table.insert(list, bag[key])
		end
	end
	return list
end

-- The bag's look on a frame of FamiliarPad's: the fill, the window's metal frame and the title band.
-- (One look for the dress under the game's bag and Edit Mode's sample of it: rule 9.)
local function Look(dress)
	dress.fill = UI.Fill(dress:CreateTexture(nil, "BACKGROUND", nil, -6), { C.window[1], C.window[2], C.window[3], 0.96 })
	dress.fill:SetPoint("TOPLEFT", 4, -4)
	dress.fill:SetPoint("BOTTOMRIGHT", -4, 4)
	-- The window's metal frame (the game's NineSlice layout, drawn on this frame, so under the cells).
	local util, layouts = rawget(_G, "NineSliceUtil"), rawget(_G, "NineSliceLayouts")
	if util and util.ApplyLayoutByName and type(layouts) == "table" and layouts.ButtonFrameTemplateNoPortrait then
		local ok, problem = pcall(util.ApplyLayoutByName, dress, "ButtonFrameTemplateNoPortrait")
		dress.metal = ok
		if not ok then
			ns.Log("error", "the bags' frame: %s", tostring(problem))
		end
	end
	if not dress.metal then
		dress.line = UI.Outline(dress, 2, C.edge)
	end
	-- The title band: Bags · Free X of Y (the game's own "(13)" count is faded).
	local band = CreateFrame("Frame", nil, dress)
	band:SetAllPoints()
	band:SetFrameLevel(dress:GetFrameLevel())
	dress.title = UI.BandTitle(UI.Text(band, "GameFontNormal", C.title))
	dress.title:SetPoint("CENTER", dress, "TOP", 0, -(UI.FRAME and UI.FRAME.top or 30) / 2)
	return dress
end

local function MakeDress(bag)
	dress = CreateFrame("Frame", nil, bag)
	UI.Name(dress, "gamebags.dress", "overlay")
	dress:SetAllPoints(bag)
	dress:SetFrameLevel(math.max((bag:GetFrameLevel() or 1) - 1, 0))
	dress:EnableMouse(false)
	Look(dress)
	-- The gold glow, only while the bag has the controller.
	if UI.HasArt("gamepad-uiframemetal-focus") then
		dress.glow = dress:CreateTexture(nil, "BACKGROUND", nil, -8)
		dress.glow:SetAtlas("gamepad-uiframemetal-focus")
		dress.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		dress.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
		dress.glow:Hide()
	end
	dress:Hide()
	-- (The bag has the controller from its FocusGamepad to its UnfocusGamepad, which show and hide
	-- its footer. The footer is a plain table, PromptedBindingFooterMixin made by
	-- GamepadSharedUtility.CreatePromptedBindingFooter (promptedbindingfooter.lua, fdid 7419447), not
	-- a frame: no IsShown, no scripts; its own flag is isShown. The author's run, 11 Dec 9:28 PM: calling
	-- IsShown on it failed on every open. GAME_FACTS "The game's bags".)
	for name, on in pairs({ FocusGamepad = true, UnfocusGamepad = false }) do
		if type(bag[name]) == "function" then
			part.Hook(bag, name, function() GameBags.Focus(on) end)
		end
	end
end

-- Whether the bag has the controller now: its footer's own flag.
local function HasPad(bag)
	local footer = bag and bag.gamepadFooter
	return type(footer) == "table" and footer.isShown == true
end
GameBags.HasPad = function() return HasPad(Bag()) end

function GameBags.Focus(on)
	if dress and dress.glow then
		dress.glow:Hide() -- (the game's frame shows which window has the controller)
	end
	if dress and dress.side and dress.side.glow then
		dress.side.glow:SetShown(on and GameBags.On() and dress.side:IsShown() and true or false)
	end
end

function GameBags.Dress()
	return dress
end

---------------------------------------------------------------------------
-- The cells.

local function QualityColor(quality)
	local color = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
	if color then
		return color.r, color.g, color.b
	end
end

local function Point(cell)
	local parts = cells[cell]
	if not parts then
		return
	end
	local r, g, b = 1, 1, 1
	if parts.quality and parts.quality >= 2 then
		r, g, b = QualityColor(parts.quality)
		r, g, b = r or 1, g or 1, b or 1
	end
	parts.point:SetVertexColor(r, g, b, 1)
end

-- FamiliarPad's parts on one of the game's cells: its own textures, the button's own fields untouched.
local function Parts(cell)
	local parts = cells[cell]
	if parts then
		return parts
	end
	parts = {}
	local size = cell:GetWidth() > 0 and cell:GetWidth() or 37
	parts.shadow = cell:CreateTexture(nil, "BACKGROUND", nil, -7)
	parts.shadow:SetAtlas("gamepad-actionbar-squareslot-dropshadow")
	parts.shadow:SetPoint("CENTER", 0, -2)
	parts.shadow:SetSize(size * SHADOW, size * SHADOW)
	parts.edge = cell:CreateTexture(nil, "OVERLAY", nil, 1)
	parts.edge:SetAtlas("gamepad-actionbar-squareslot-border-normal")
	parts.edge:SetAllPoints()
	parts.point = cell:CreateTexture(nil, "OVERLAY", nil, 2)
	parts.point:SetAtlas("gamepad-actionbar-fx-squareglw")
	parts.point:SetPoint("CENTER")
	parts.point:SetSize(size * GLOW, size * GLOW)
	parts.point:SetBlendMode("ADD")
	parts.point:Hide()
	parts.level = cell:CreateFontString(nil, "OVERLAY", LEVEL_FONT)
	parts.level:SetPoint("TOPLEFT", 3, -3)
	parts.level:SetTextColor(1, 1, 1, 1)
	cells[cell] = parts
	-- The pointer's glow: the game runs a button's OnEnter as its pointer lands, and the mouse's too.
	part.HookScript(cell, "OnEnter", function(self)
		local mine = cells[self]
		if mine and GameBags.On() then
			Point(self)
			mine.point:Show()
		end
	end)
	part.HookScript(cell, "OnLeave", function(self)
		local mine = cells[self]
		if mine then
			mine.point:Hide()
		end
	end)
	return parts
end
GameBags.Parts = function(cell) return cells[cell] end

-- The game's parts of a cell FamiliarPad draws in place of: the button's plain edge and the game's
-- quality border (FamiliarPad's edge carries the colour).
local function CellGameParts(cell)
	local list = {}
	local normal = cell.GetNormalTexture and cell:GetNormalTexture() or cell.NormalTexture
	if normal then
		table.insert(list, normal)
	end
	if cell.IconBorder then
		table.insert(list, cell.IconBorder)
	end
	return list
end

local function ItemLevel(itemID, link)
	if not (itemID and link) then
		return nil
	end
	local classID = select(6, C_Item.GetItemInfoInstant(itemID))
	if classID ~= 2 and classID ~= 4 then
		return nil
	end
	local level
	if C_Item.GetDetailedItemLevelInfo then
		level = C_Item.GetDetailedItemLevelInfo(link)
	end
	level = level or select(4, C_Item.GetItemInfo(link))
	return level and level > 1 and level or nil
end

local function DrawCell(cell, on)
	local parts = Parts(cell)
	for _, region in ipairs(CellGameParts(cell)) do
		region:SetAlpha(1)
	end
	parts.shadow:Hide()
	parts.edge:Hide()
	parts.level:SetShown(on)
	if not on then
		parts.point:Hide()
		return
	end
	local bag, slot = cell.GetBagID and cell:GetBagID(), cell:GetID()
	local info = bag and slot and C_Container.GetContainerItemInfo(bag, slot)
	parts.quality = info and info.quality or nil
	if info then
		local r, g, b = 1, 1, 1
		if parts.quality and parts.quality >= 2 then
			r, g, b = QualityColor(parts.quality)
		end
		parts.edge:SetVertexColor(r or 1, g or 1, b or 1, 1)
		parts.edge:SetAlpha(0.95)
		local level = parts.quality and parts.quality >= 1 and ItemLevel(info.itemID, info.hyperlink)
		parts.level:SetText(level and tostring(level) or "")
	else
		parts.edge:SetVertexColor(1, 1, 1, 1)
		parts.edge:SetAlpha(0.45) -- (an empty slot: the bar's socket, as the game draws its own)
		parts.level:SetText("")
	end
	if parts.point:IsShown() then
		Point(cell)
	end
end

local function Cells(bag)
	local list = {}
	if bag.EnumerateValidItems then
		local ok = pcall(function()
			for _, cell in bag:EnumerateValidItems() do
				table.insert(list, cell)
			end
		end)
		if ok and #list > 0 then
			return list
		end
		list = {}
	end
	for _, cell in ipairs(bag.Items or {}) do
		table.insert(list, cell)
	end
	return list
end
GameBags.Cells = function() local bag = Bag() return bag and Cells(bag) or {} end

-- Item cooldowns: the game draws them (ContainerFrameItemButtonMixin:UpdateCooldown, containerframe.lua
-- 5613773 l.1990: C_Container.GetContainerItemCooldown into the cell's own Cooldown frame); FamiliarPad
-- draws nothing over a cell's Cooldown and never writes to it. The author, 12 Dec 8:45 AM: an item answered
-- "Item is not ready yet" and its cell showed no cooldown. So what the game says, written down
-- (/fpad check, and the recorder on that red text): for a cell, what the game's call gives and
-- whether the cell's Cooldown frame shows. Read only; a number the game keeps secret prints as "secret".
local function Plain(value)
	local ok, text = pcall(function() return ("%.1f"):format(value) end)
	return ok and text or (value == nil and "none" or "secret")
end

function GameBags.CooldownFacts(cell)
	local bag, slot = cell.GetBagID and cell:GetBagID(), cell.GetID and cell:GetID()
	local info = bag and slot and C_Container.GetContainerItemInfo(bag, slot)
	if not info then
		return nil
	end
	local start, duration, enable
	if C_Container.GetContainerItemCooldown then
		local ok, a, b, c = pcall(C_Container.GetContainerItemCooldown, bag, slot)
		if ok then
			start, duration, enable = a, b, c
		end
	end
	local frame = cell.Cooldown
	local shown = type(frame) == "table" and frame.IsShown and frame:IsShown() or false
	local running = false
	pcall(function() running = (duration or 0) > 0 end)
	local name = info.itemName or (info.hyperlink and info.hyperlink:match("%[(.-)%]")) or tostring(info.itemID)
	local text = ("%s: the game's cooldown start %s, length %s, enable %s; the cell's Cooldown %s, alpha %s"):format(name,
		Plain(start), Plain(duration), tostring(enable), frame and (shown and "shown" or "hidden") or "missing",
		frame and frame.GetAlpha and Plain(frame:GetAlpha()) or "none")
	return text, running, shown
end

-- The cells with a cooldown running or showing, for /fpad check: at most six.
function GameBags.CooldownLines()
	local lines = {}
	for _, cell in ipairs(GameBags.Cells()) do
		local text, running, shown = GameBags.CooldownFacts(cell)
		if text and (running or shown) and #lines < 6 then
			table.insert(lines, text)
		end
	end
	return lines
end

part.On("UI_ERROR_MESSAGE", function(_, _, text)
	if text ~= rawget(_G, "ERR_ITEM_COOLDOWN") or not GameBags.HasPad() then
		return
	end
	local cell = UI.BagMenu and UI.BagMenu.Pointed and UI.BagMenu.Pointed()
	local facts = cell and cell.GetBagID and GameBags.CooldownFacts(cell)
	if facts then
		ns.Log("game", "bag cooldown: %s", facts)
	end
end)

---------------------------------------------------------------------------
-- Edit Mode's sample of the bag (the author, 12 Dec 1:32 PM CT: the rings, the Interact Prompt and the
-- cast bar fade in while their box is picked; the bags should too). FamiliarPad never opens the game's
-- bag (CLAUDE.md rule 11), so the sample is a frame of FamiliarPad's: the bag's look (Look), its size
-- and place (Size, Spot) and the player's own items, read with C_Container, laid out as the game lays
-- out the combined bag (containerframe.lua 5613773: 10 columns, items 37 with 5 between, filled from
-- the bottom right, the money under them). It takes no mouse and no pad, and is made the first time
-- Edit Mode picks the bags, never while the game's bag is open.

local SAMPLE = { columns = 10, cell = 37, gap = 5, right = 8, bottom = 30, top = 62 }
local sample

local function SampleScale()
	return GameScale() * (ns.db.bags.scale or 1)
end

local function SampleItems()
	local list = {}
	for _, bag in ipairs(ns.BagList()) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			table.insert(list, C_Container.GetContainerItemInfo(bag, slot) or false)
		end
	end
	return list
end

local function SampleCell(index)
	local cell = sample.cells[index]
	if cell then
		return cell
	end
	local size = SAMPLE.cell
	cell = CreateFrame("Frame", nil, sample)
	cell:SetSize(size, size)
	cell.empty = cell:CreateTexture(nil, "BACKGROUND", nil, -6)
	cell.empty:SetAtlas("gamepad-actionbar-slot-bg-empty")
	cell.empty:SetAllPoints()
	cell.shadow = cell:CreateTexture(nil, "BACKGROUND", nil, -7)
	cell.shadow:SetAtlas("gamepad-actionbar-squareslot-dropshadow")
	cell.shadow:SetPoint("CENTER", 0, -2)
	cell.shadow:SetSize(size * SHADOW, size * SHADOW)
	cell.icon = cell:CreateTexture(nil, "ARTWORK")
	cell.icon:SetAllPoints()
	cell.edge = cell:CreateTexture(nil, "OVERLAY", nil, 1)
	cell.edge:SetAtlas("gamepad-actionbar-squareslot-border-normal")
	cell.edge:SetAllPoints()
	cell.level = cell:CreateFontString(nil, "OVERLAY", LEVEL_FONT)
	cell.level:SetPoint("TOPLEFT", 3, -3)
	cell.count = cell:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	cell.count:SetPoint("BOTTOMRIGHT", -2, 2)
	sample.cells[index] = cell
	return cell
end

-- The sample's column, as the bag's (Bags On The Side): the backpack's picture (the game's own, as its
-- portrait, containerframe.lua UpdateMiscellaneousFrames) and each worn bag's, bottom-aligned with the rows.
local BACKPACK_ICON = "Interface\\Icons\\INV_Misc_Bag_08"
local function SamplePictures()
	local list = { BACKPACK_ICON }
	local toSlot = C_Container and C_Container.ContainerIDToInventoryID
	for _, bag in ipairs(ns.BagList()) do
		if bag > 0 and toSlot then
			local ok, slot = pcall(toSlot, bag)
			local icon = ok and slot and GetInventoryItemTexture("player", slot)
			if icon then
				table.insert(list, icon)
			end
		end
	end
	return list
end
local SideFrame
local function SampleSide()
	if not sample.side then
		sample.side = SideFrame(sample)
		sample.side.cells = {}
	end
	local frame = sample.side
	if not GameBags.SideWanted() then
		frame:Hide()
		return
	end
	local icons = SamplePictures()
	local step = SAMPLE.cell + SAMPLE.gap
	for index = 1, math.max(#icons, #frame.cells) do
		local cell = frame.cells[index]
		if not cell and icons[index] then
			cell = CreateFrame("Frame", nil, frame)
			cell:SetSize(SAMPLE.cell, SAMPLE.cell)
			cell.icon = cell:CreateTexture(nil, "ARTWORK")
			cell.icon:SetAllPoints()
			frame.cells[index] = cell
		end
		if cell then
			cell:SetShown(icons[index] and true or false)
			if icons[index] then
				cell.icon:SetTexture(icons[index])
				cell:ClearAllPoints()
				cell:SetPoint("BOTTOMRIGHT", sample, "BOTTOMLEFT", -SIDE_GAP - SIDE_PAD, SAMPLE.bottom + (#icons - index) * step)
			end
		end
	end
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", frame.cells[1], "TOPLEFT", -SIDE_PAD, SIDE_PAD)
	frame:SetPoint("BOTTOMRIGHT", frame.cells[#icons], "BOTTOMRIGHT", SIDE_PAD, -SIDE_PAD)
	frame:Show()
	frame.art:SetScale(GameBags.SideArtScale(SAMPLE.cell + 2 * SIDE_PAD, (#icons - 1) * step + SAMPLE.cell + 2 * SIDE_PAD))
end

local function DrawSample()
	local scale = SampleScale()
	local width, height = GameBags.BagSize()
	width, height = width / scale, height / scale
	sample:SetScale(scale)
	sample:SetSize(width, height)
	sample.title:SetText(Title())
	local items = SampleItems()
	local step = SAMPLE.cell + SAMPLE.gap
	local rows = math.max(0, math.floor((height - SAMPLE.top - SAMPLE.bottom + SAMPLE.gap) / step))
	local shown = math.min(#items, rows * SAMPLE.columns)
	for index = 1, math.max(shown, #sample.cells) do
		local cell = index <= shown and SampleCell(index) or sample.cells[index]
		if index > shown then
			cell:Hide()
		else
			-- (BottomRightToTopLeft: the last item at the bottom right, the top row the short one.)
			local back = shown - index
			cell:ClearAllPoints()
			cell:SetPoint("BOTTOMRIGHT", sample, "BOTTOMRIGHT", -SAMPLE.right - (back % SAMPLE.columns) * step,
				SAMPLE.bottom + math.floor(back / SAMPLE.columns) * step)
			local info = items[index]
			cell.icon:SetShown(info and true or false)
			cell.empty:SetShown(not info)
			if info then
				cell.icon:SetTexture(info.iconFileID)
				local r, g, b = 1, 1, 1
				if info.quality and info.quality >= 2 then
					r, g, b = QualityColor(info.quality)
				end
				cell.edge:SetVertexColor(r or 1, g or 1, b or 1, 1)
				cell.edge:SetAlpha(0.95)
				local level = info.quality and info.quality >= 1 and ItemLevel(info.itemID, info.hyperlink)
				cell.level:SetText(level and tostring(level) or "")
				cell.count:SetText(info.stackCount and info.stackCount > 1 and tostring(info.stackCount) or "")
			else
				cell.edge:SetVertexColor(1, 1, 1, 1)
				cell.edge:SetAlpha(0.45)
				cell.level:SetText("")
				cell.count:SetText("")
			end
			cell:Show()
		end
	end
	SampleSide()
	local coins = rawget(_G, "GetCoinTextureString") or (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString)
	local money = rawget(_G, "GetMoney")
	sample.money:SetText(coins and money and coins(money()) or "")
	sample.shown = shown
end

local function PlaceSample()
	local scale = SampleScale()
	local x, y = GameBags.Spot()
	x = x + SideWidth() * scale / 2
	sample:ClearAllPoints()
	sample:SetPoint("CENTER", UIParent, "CENTER", x / scale, y / scale)
end

-- Edit Mode's preview of the bags piece (Core/Pieces.lua): on, the sample fades in where they open.
function GameBags.Sample(on)
	if not on then
		if sample then
			sample:Hide()
		end
		return nil
	end
	if not sample then
		sample = CreateFrame("Frame", nil, ns.Layer)
		UI.Name(sample, "gamebags.sample", "overlay")
		sample:SetFrameStrata("MEDIUM")
		sample:EnableMouse(false)
		sample.cells = {}
		Look(sample)
		sample.money = sample:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		sample.money:SetPoint("BOTTOMRIGHT", -SAMPLE.right - 4, 10)
		sample:Hide()
	end
	DrawSample()
	PlaceSample()
	if not sample:IsShown() then
		sample:Show()
		UI.FadeIn(sample, UI.MOTION.page)
	end
	ns.Log("ui", "edit: bags sample %d items, %.0f x %.0f", sample.shown, GameBags.Size())
	return sample
end
function GameBags.SampleFrame()
	return sample and sample:IsShown() and sample or nil
end

-- Edit Mode moved or sized the bags: the sample follows.
function SampleFollows()
	if sample and sample:IsShown() then
		DrawSample()
		PlaceSample()
	end
end

---------------------------------------------------------------------------
-- Drawing.

function GameBags.Refresh()
	local bag = Bag()
	if not bag then
		return
	end
	if not dress then
		MakeDress(bag)
	end
	local on = GameBags.On()
	-- (The game's own frame, title and count always: FamiliarPad's frame round the bag looked worse
	-- than the game's, cutting into its portrait and running its title past the band. Only the item
	-- level and the pointer's glow are added.)
	for _, piece in ipairs(GameParts(bag)) do
		piece:SetAlpha(1)
	end
	dress:Hide()
	for _, cell in ipairs(Cells(bag)) do
		DrawCell(cell, on)
	end
end

-- Interface › Bags › FamiliarPad's Look.
function GameBags.SetLook(on)
	ns.db.bags.look = on and true or false
	ns.Log("ui", "bags look = %s", tostring(on))
	GameBags.Refresh()
	GameBags.SideApply()
end

---------------------------------------------------------------------------
-- The bags on the side (the author, 16 Dec: "Can this be moved to the left side like a side panel?";
-- board BagSidePanel, picked 16 Dec 12:52 AM CT; spec doc "Bags: your bags in a column on the left").
-- With the pad the game lays each worn bag's picture (Game.BagPicture) out in the grid, in front of
-- that bag's slots (containerframe.lua 5613773, UpdateItemLayout l.1080: one list, AnchorUtil.GridLayout
-- BottomRightToTopLeft, ten a row). Right after it, FamiliarPad puts the slots on the grid's squares in
-- the same order with the pictures left out, and the pictures in a column of their own left of the bag,
-- each on a grid row's height, bottom-aligned. The pictures stay the game's buttons: every press on them
-- is the game's (Select, Collapse / Expand, Manage Bag, L1 / R1, the jump Up from the backpack).
--
-- Why bottom-aligned (smartnavigation.lua 6188143, GetButtonInDirectionGrid l.1399): the pointer's grid
-- is one column per centre X, and with the bag's height compensation it lines columns up from the
-- bottom; so a picture on the n-th row from the bottom is what Left from that row's first slot reaches.
-- Why inside the game's layout: the pointer builds its grid from where the buttons are when the bag
-- takes the pad, after the layout; moved later, its grid is stale (Controller Forever's Bag Skin moves
-- them in the same hook for that reason, ControllerForever_Skins.lua "UpdateItemLayout").
-- Moved only out of a fight (the cells are secure); the game's own points are kept to put back.
ns.defaults.bags.side = true
ns.SafeSlot("bag side", { kind = "secure" })
local side = { game = {}, pictures = {}, moved = false }

local function Inside(frame, bag)
	while frame do
		if frame == bag then
			return true
		end
		frame = frame.GetParent and frame:GetParent() or nil
	end
	return false
end

local function Points(piece)
	local list = {}
	for index = 1, piece:GetNumPoints() do
		list[index] = { piece:GetPoint(index) }
	end
	return list
end

-- The bags whose pictures the game may lay out: the key ring (when the game has one), the backpack and
-- each bag (containerframe.lua l.1-17: STARTING_BAG_INDEX to ENDING_BAG_INDEX).
local function PictureIds()
	local ids = {}
	local keyring = rawget(_G, "KEYRING_CONTAINER")
	if type(keyring) == "number" then
		table.insert(ids, keyring)
	end
	local last = rawget(_G, "NUM_TOTAL_BAG_FRAMES") or rawget(_G, "NUM_BAG_FRAMES") or 4
	for id = 0, last do
		table.insert(ids, id)
	end
	return ids
end

function GameBags.SideWanted()
	return GameBags.On() and ns.db.bags.side ~= false and true or false
end

local function Round(value)
	return math.floor(value * 100 + 0.5) / 100
end

-- The game's grid read back from its own points: every piece on one anchor, BottomRightToTopLeft.
-- Gives { anchor, columns, dx, dy, x0, y0, order = pieces by their place in the grid } or nil, why.
local function ReadGrid(bag)
	local all = {}
	for piece, points in pairs(side.game) do
		if #points ~= 1 then
			return nil, "a piece with " .. #points .. " anchors"
		end
		table.insert(all, { piece = piece, point = points[1] })
	end
	if #all == 0 then
		return nil
	end
	local first = all[1].point
	local xs, ys, seenX, seenY = {}, {}, {}, {}
	for _, entry in ipairs(all) do
		local p = entry.point
		if p[1] ~= first[1] or p[2] ~= first[2] or p[3] ~= first[3] then
			return nil, "pieces on different anchors"
		end
		local x, y = Round(p[4] or 0), Round(p[5] or 0)
		if not seenX[x] then
			seenX[x] = true
			table.insert(xs, x)
		end
		if not seenY[y] then
			seenY[y] = true
			table.insert(ys, y)
		end
	end
	table.sort(xs, function(a, b) return a > b end)
	table.sort(ys)
	local size = all[1].piece:GetWidth()
	local dx = xs[2] and xs[1] - xs[2] or (size > 0 and size or 37) + 5
	local dy = ys[2] and ys[2] - ys[1] or dx
	local columns = #ys > 1 and #xs or 10
	local grid = { anchor = first, columns = columns, dx = dx, dy = dy, x0 = xs[1], y0 = ys[1], order = {} }
	for _, entry in ipairs(all) do
		local column = Round((grid.x0 - (entry.point[4] or 0)) / dx)
		local row = Round(((entry.point[5] or 0) - grid.y0) / dy)
		if column ~= math.floor(column) or row ~= math.floor(row) then
			return nil, "a piece off the game's grid"
		end
		entry.index = row * columns + column
	end
	table.sort(all, function(a, b) return a.index < b.index end)
	for _, entry in ipairs(all) do
		table.insert(grid.order, entry)
	end
	return grid
end

local function SetAt(piece, grid, x, y)
	local a = grid.anchor
	piece:ClearAllPoints()
	piece:SetPoint(a[1], a[2], a[3], x, y)
end

-- The column's frame: the metal of the bag's own frame (the game's ButtonFrameTemplateNoPortrait, the bag's
-- layout without its portrait corner), made at login with the dress. Its corners are as big as the bag's,
-- wider together than the column, and a nine-slice narrower than its two corners draws its edges inside out
-- (docs/facts/bags-grid.md): so the metal is drawn on a frame of its own, scaled down until they fit.
local SIDE_LAYOUT = "ButtonFrameTemplateNoPortrait"

-- How far the metal must shrink to fit a box w x h: its corners' parts inside the box, side by side, no wider
-- than w and, one above the other, no taller than h (1 when they fit as they are).
function GameBags.SideArtScale(w, h)
	local layouts = rawget(_G, "NineSliceLayouts")
	local layout = type(layouts) == "table" and layouts[SIDE_LAYOUT]
	if type(layout) ~= "table" or not (w and h) or w <= 0 or h <= 0 then
		return 1
	end
	local function Size(piece)
		local info = piece and piece.atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(piece.atlas)
		return info and info.width or 0, info and info.height or 0
	end
	local function Inside(piece, along, sign)
		if not piece then
			return 0
		end
		local width, height = Size(piece)
		local size = along == "x" and width or height
		return math.max(size + sign * (piece[along] or 0), 0)
	end
	local tl, tr, bl = layout.TopLeftCorner, layout.TopRightCorner, layout.BottomLeftCorner
	local needW = Inside(tl, "x", 1) + Inside(tr, "x", -1)
	local needH = Inside(tl, "y", -1) + Inside(bl, "y", 1)
	local scale = 1
	if needW > w then
		scale = math.min(scale, w / needW)
	end
	if needH > h then
		scale = math.min(scale, h / needH)
	end
	return scale
end

function SideFrame(bag)
	local frame = CreateFrame("Frame", nil, bag)
	UI.Name(frame, "gamebags.side", "overlay")
	frame:SetFrameLevel(math.max((bag:GetFrameLevel() or 1) - 1, 0))
	frame:EnableMouse(false)
	frame.fill = UI.Fill(frame:CreateTexture(nil, "BACKGROUND", nil, -6), { C.window[1], C.window[2], C.window[3], 0.96 })
	frame.fill:SetPoint("TOPLEFT", 2, -2)
	frame.fill:SetPoint("BOTTOMRIGHT", -2, 2)
	-- (Anchored to the column on all sides, a scaled frame is the column's size in its own, larger units.)
	local art = CreateFrame("Frame", nil, frame)
	art:SetFrameLevel(frame:GetFrameLevel())
	art:SetAllPoints(frame)
	art:EnableMouse(false)
	frame.art = art
	local util, layouts = rawget(_G, "NineSliceUtil"), rawget(_G, "NineSliceLayouts")
	if util and util.ApplyLayoutByName and type(layouts) == "table" and layouts[SIDE_LAYOUT] then
		local ok, problem = pcall(util.ApplyLayoutByName, art, SIDE_LAYOUT)
		frame.metal = ok
		if not ok then
			ns.Log("error", "the bags' column frame: %s", tostring(problem))
		end
	end
	if not frame.metal then
		frame.line = UI.Outline(frame, 2, C.edge)
	end
	if UI.HasArt("gamepad-uiframemetal-focus") then
		frame.glow = art:CreateTexture(nil, "BACKGROUND", nil, -8)
		frame.glow:SetAtlas("gamepad-uiframemetal-focus")
		frame.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		frame.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
		frame.glow:Hide()
	end
	frame:Hide()
	return frame
end

local function DrawSide()
	local frame = dress and dress.side
	if not frame then
		return
	end
	local top, bottom = side.pictures[1], side.pictures[#side.pictures]
	if not (side.moved and top) then
		frame:Hide()
		return
	end
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", top, "TOPLEFT", -SIDE_PAD, SIDE_PAD)
	frame:SetPoint("BOTTOMRIGHT", bottom, "BOTTOMRIGHT", SIDE_PAD, -SIDE_PAD)
	frame:Show()
	local w, h = (top:GetWidth() or 0) + 2 * SIDE_PAD, (top:GetTop() or 0) - (bottom:GetBottom() or 0) + 2 * SIDE_PAD
	frame.art:SetScale(GameBags.SideArtScale(w, h))
	if frame.glow then
		frame.glow:SetShown(dress.glow and dress.glow:IsShown() or false)
	end
end

-- The room the column takes left of the bag, in the bag's units: 0 while the pictures are in the grid;
-- before the bag is first laid out, the room it will take (Edit Mode's box and sample).
function SideWidth()
	if not GameBags.SideWanted() then
		return 0
	end
	if side.moved then
		return side.width or 0
	end
	if next(side.game) == nil then
		return SIDE_CELL + 2 * SIDE_PAD + SIDE_GAP
	end
	return 0
end
GameBags.SideWidth = function() return SideWidth() end

-- Every piece back on the game's own square, the bag at the game's height.
local function PutBack(bag)
	for piece, points in pairs(side.game) do
		piece:ClearAllPoints()
		for _, point in ipairs(points) do
			piece:SetPoint(unpack(point))
		end
	end
	if side.gameHeight and bag then
		bag:SetHeight(side.gameHeight)
		side.ourHeight = nil
	end
	side.moved = false
	DrawSide()
end

-- The pictures to the column, or back into the grid, as the switch and the look say.
function GameBags.SideApply()
	local bag = Bag()
	if not bag or not next(side.game) then
		return
	end
	local want = GameBags.SideWanted()
	if not want and not side.moved then
		DrawSide()
		return
	end
	if InCombatLockdown() then
		ns.WhenSafe("bag side", function() GameBags.SideApply() end, { kind = "secure" })
		return
	end
	if not want then
		PutBack(bag)
		ns.Log("ui", "bags: the bag pictures back in the grid")
		if ns.db.bags.where and ns.db.bags.where ~= "bottomright" then
			GameBags.Place()
		end
		return
	end
	if #side.pictures == 0 then
		return
	end
	local grid, why = ReadGrid(bag)
	if not grid then
		if why and why ~= side.why then
			side.why = why
			ns.Log("ui", "bags: the bag pictures stay in the grid (%s)", why)
		end
		if side.moved then
			PutBack(bag)
		end
		return
	end
	local isPicture = {}
	for _, picture in ipairs(side.pictures) do
		isPicture[picture] = true
	end
	-- The slots on the grid's squares from the bottom right, in the game's own order.
	local k, pictures = 0, {}
	for _, entry in ipairs(grid.order) do
		if isPicture[entry.piece] then
			table.insert(pictures, entry)
		else
			SetAt(entry.piece, grid, grid.x0 - (k % grid.columns) * grid.dx, grid.y0 + math.floor(k / grid.columns) * grid.dy)
			k = k + 1
		end
	end
	-- The pictures in the order they read in the grid (the backpack first), bottom-aligned.
	side.pictures = {}
	local size = pictures[1].piece:GetWidth()
	size = size > 0 and size or SIDE_CELL
	-- (right of the column's frame SIDE_GAP left of the bag's edge, which is side.inset left of the grid)
	local x = grid.x0 - (grid.columns - 1) * grid.dx - size - (side.inset or 8) - SIDE_GAP - SIDE_PAD
	for index = #pictures, 1, -1 do
		local row = index - 1
		SetAt(pictures[index].piece, grid, x, grid.y0 + row * grid.dy)
		table.insert(side.pictures, pictures[index].piece)
	end
	side.width = size + 2 * SIDE_PAD + SIDE_GAP
	-- The bag as tall as its slots need now (the game's height counts a square for every picture).
	local shown = rawget(bag, "shownSlots")
	local frames = rawget(_G, "NUM_CONTAINER_FRAMES")
	if type(shown) == "number" and type(frames) == "number" and side.gameHeight then
		local gameRows = math.ceil((shown + frames) / grid.columns)
		local rows = math.max(1, math.ceil(k / grid.columns))
		local shrink = math.max(0, gameRows - rows) * grid.dy
		if shrink > 0 then
			side.ourHeight = side.gameHeight - shrink
			bag:SetHeight(side.ourHeight)
		end
	end
	side.moved = true
	side.why = nil
	DrawSide()
	if ns.db.bags.where and ns.db.bags.where ~= "bottomright" then
		GameBags.Place()
	end
end

-- The game has just laid the bag out (its UpdateItemLayout): its own points, read before anything moves.
function GameBags.SideLaid()
	local bag = Bag()
	if not bag then
		return
	end
	side.game, side.pictures, side.moved = {}, {}, false
	local seen = {}
	for _, id in ipairs(PictureIds()) do
		local picture = ns.Game.BagPicture(id)
		if picture and not seen[picture] and picture:GetNumPoints() > 0 and Inside(select(2, picture:GetPoint(1)), bag) then
			seen[picture] = true
			table.insert(side.pictures, picture)
			side.game[picture] = Points(picture)
		end
	end
	for _, cell in ipairs(Cells(bag)) do
		if not seen[cell] and cell:GetNumPoints() > 0 and Inside(select(2, cell:GetPoint(1)), bag) then
			seen[cell] = true
			side.game[cell] = Points(cell)
		end
	end
	-- (how far the grid's left column stands in from the bag's edge, as the game laid it)
	local least
	for piece in pairs(side.game) do
		local left = piece:GetLeft()
		if left and (not least or left < least) then
			least = left
		end
	end
	local bagLeft = bag:GetLeft()
	side.inset = least and bagLeft and math.max(0, least - bagLeft) or nil
	local height = bag:GetHeight()
	if height and height > 0 and height ~= side.ourHeight then
		side.gameHeight = height
	end
	GameBags.SideApply()
end

-- The game sized the bag again (its UpdateFrameSize): its height is the game's own now.
function GameBags.SideSized()
	local bag = Bag()
	if not bag then
		return
	end
	side.gameHeight, side.ourHeight = bag:GetHeight(), nil
	if side.moved then
		side.moved = false -- (the squares are still ours; only the height went back)
		GameBags.SideApply()
	end
end

-- The pictures in the column, top to bottom (empty while they are in the grid).
function GameBags.SidePictures()
	return side.moved and side.pictures or {}
end

-- Interface › Bags › Bags On The Side.
function GameBags.SetSide(on)
	ns.db.bags.side = on and true or false
	ns.Log("ui", "bags side = %s", tostring(ns.db.bags.side))
	GameBags.SideApply()
end

-- (After the game's functions, never in their place: a hook leaves the game's code its own.)
ns.AfterLoad(function()
	-- (the author's settings from FamiliarPad's own bag window: its default place was Middle; the game's
	-- bag starts where the game puts it.)
	if not ns.db.bags.gameBag then
		ns.db.bags.gameBag = true
		if ns.db.bags.where == "middle" then
			ns.db.bags.where = "bottomright"
		end
	end
	if rawget(_G, "UpdateContainerFrameAnchors") then
		part.Hook("UpdateContainerFrameAnchors", function() GameBags.Place() end)
	end
	if rawget(_G, "ContainerFrameItemButton_CalculateItemTooltipAnchors") then
		part.Hook("ContainerFrameItemButton_CalculateItemTooltipAnchors", function(cell, tip) GameBags.TipPlace(cell, tip) end)
	end
	local bag = Bag()
	if not bag then
		ns.Log("ui", "the game's bag (Game.Bags) isn't there: its look is left alone")
		return
	end
	MakeDress(bag) -- (at login, before the bag is ever open: the pointer never sees a frame appear)
	dress.side = SideFrame(bag)
	-- (The column first, inside the game's layout call: before the pointer reads where the buttons are.)
	if type(bag.UpdateItemLayout) == "function" then
		part.Hook(bag, "UpdateItemLayout", function() GameBags.SideLaid() end)
	end
	if type(bag.UpdateFrameSize) == "function" then
		part.Hook(bag, "UpdateFrameSize", function() GameBags.SideSized() end)
	end
	for _, name in ipairs({ "UpdateItems", "UpdateItemLayout", "Update" }) do
		if type(bag[name]) == "function" then
			part.Hook(bag, name, function() GameBags.Refresh() end)
		end
	end
	if bag.HookScript then
		part.HookScript(bag, "OnShow", function()
			GameBags.Refresh()
			if part.on then
				ns.Send("BAG_SHOWN") -- (What's New's Bags hint, the item menu's: Core/Hints.lua; any look)
			end
		end)
	end
	GameBags.Refresh()
end)

-- An item's tooltip beside the bag, not over it (the author, 12 Dec 1:30 PM: "push them right outside the
-- bag, so it doesn't block anything else in the bag"). The game places it on the cell's top corner each
-- frame the pointer is on the cell (containerframe.lua 5613773 l.1624, called from the cell's OnUpdate
-- before SetBagItem and the comparison); right after, FamiliarPad puts it on the bag's foot, on the
-- side with more room. The comparison tooltips follow it as the game places them.
ns.defaults.bags.tipBeside = true
local TIP_GAP = 6
function GameBags.TipPlace(cell, tip)
	local bag = Bag()
	if not (ns.db and ns.db.bags and ns.db.bags.tipBeside ~= false and part.on) then
		return
	end
	if UI.BagMenu and UI.BagMenu.BagPadOn and UI.BagMenu.BagPadOn() then
		return
	end
	if not (bag and bag:IsShown() and tip and tip == rawget(_G, "GameTooltip") and type(cell) == "table" and cell.GetParent and cell:GetParent() == bag) then
		return
	end
	local left, right = bag:GetLeft(), bag:GetRight()
	local wide = (GetScreenWidth and GetScreenWidth() or 0) / (bag:GetEffectiveScale() / UIParent:GetEffectiveScale())
	-- (The game has just set the anchor type ANCHOR_LEFT or ANCHOR_RIGHT, which places the tooltip on the
	-- cell again as it shows and grows, over any point set here: the author's screenshot, 16 Dec, the
	-- tooltip on the bag's top corner. With ANCHOR_NONE the points below hold, as GameTooltip_SetDefaultAnchor
	-- does it.)
	if type(tip.SetAnchorType) == "function" then
		tip:SetAnchorType("ANCHOR_NONE")
	end
	local column = dress and dress.side and dress.side:IsShown() and dress.side or nil
	if column and column:GetLeft() then
		left = column:GetLeft()
	end
	tip:ClearAllPoints()
	if left and right and left > wide - right then
		tip:SetPoint("BOTTOMRIGHT", column or bag, "BOTTOMLEFT", -TIP_GAP, column and (bag:GetBottom() or 0) - (column:GetBottom() or 0) or 0)
	else
		tip:SetPoint("BOTTOMLEFT", bag, "BOTTOMRIGHT", TIP_GAP, 0)
	end
end
function GameBags.SetTipBeside(on)
	ns.db.bags.tipBeside = on and true or false
	ns.Log("ui", "bags tipBeside = %s", tostring(ns.db.bags.tipBeside))
end


-- (Off, and at a login with it off: the game's bag undressed, as the game has it. On: dressed and placed.)
function part.Enable()
	GameBags.Refresh()
	GameBags.SideApply()
	GameBags.Place()
end
part.Disable = part.Enable
