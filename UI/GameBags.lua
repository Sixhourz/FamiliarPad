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
--  2. With FamiliarPad's Look on: the window's metal frame round the bag, its gold glow only while
--     the bag has the controller, and a title band "Bags · Free X of Y".
--  3. Every cell in the bar's square slot art, its edge in the item's quality colour (green and up),
--     the item level on gear; the game's own count, quest mark, junk coin, new-item glow and
--     cooldown stay as the game draws them. Every free slot is its own empty cell (the author, 3:13 PM).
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
local waiting -- a place to set once the fight ends

local function Bag()
	return rawget(_G, "ContainerFrameCombinedBags")
end

function GameBags.Frame()
	return Bag()
end

-- Whether FamiliarPad's Look is on now (and the pad is in use: the game's mouse bags are left alone).
function GameBags.On()
	return ns.db and ns.db.bags.look ~= false and ns.Active() and not ns.Asleep()
end

---------------------------------------------------------------------------
-- Where they sit.

-- The game's own scale for the bags (containerframe.lua GetContainerScale), times Size.
local function GameScale()
	local get = rawget(_G, "GetContainerScale")
	local ok, scale = pcall(get or function() return 1 end)
	return ok and type(scale) == "number" and scale > 0 and scale or 1
end

-- Their size on the screen, in UIParent's units (Edit Mode's box).
function GameBags.Size()
	local bag = Bag()
	local width, height = bag and bag:GetWidth() or 0, bag and bag:GetHeight() or 0
	if width <= 0 or height <= 0 then
		width, height = 467, 480 -- (ten cells of 37 and the game's padding; before the first open)
	end
	local scale = GameScale() * (ns.db.bags.scale or 1)
	return width * scale, height * scale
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
function GameBags.Place()
	local bag = Bag()
	if not bag or not ns.db or not ns.Active() then
		return
	end
	if InCombatLockdown() then
		waiting = true -- (the bag's cells are the game's secure buttons: a fight refuses this)
		return
	end
	waiting = nil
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

local function MakeDress(bag)
	dress = CreateFrame("Frame", nil, bag)
	UI.Name(dress, "gamebags.dress", "overlay")
	dress:SetAllPoints(bag)
	dress:SetFrameLevel(math.max((bag:GetFrameLevel() or 1) - 1, 0))
	dress:EnableMouse(false)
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
	-- The gold glow, only while the bag has the controller.
	if UI.HasArt("gamepad-uiframemetal-focus") then
		dress.glow = dress:CreateTexture(nil, "BACKGROUND", nil, -8)
		dress.glow:SetAtlas("gamepad-uiframemetal-focus")
		dress.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		dress.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
		dress.glow:Hide()
	end
	-- The title band: Bags · Free X of Y (the game's own "(13)" count is faded).
	local band = CreateFrame("Frame", nil, dress)
	band:SetAllPoints()
	band:SetFrameLevel(dress:GetFrameLevel())
	dress.title = UI.BandTitle(UI.Text(band, "GameFontNormal", C.title))
	dress.title:SetPoint("CENTER", dress, "TOP", 0, -(UI.FRAME and UI.FRAME.top or 30) / 2)
	dress:Hide()
	-- (The bag has the controller from its FocusGamepad to its UnfocusGamepad, which show and hide
	-- its footer. The footer is a plain table, PromptedBindingFooterMixin made by
	-- GamepadSharedUtility.CreatePromptedBindingFooter (promptedbindingfooter.lua, fdid 7419447), not
	-- a frame: no IsShown, no scripts; its own flag is isShown. The author's run, 11 Dec 9:28 PM: calling
	-- IsShown on it failed on every open. GAME_FACTS "The game's bags".)
	for name, on in pairs({ FocusGamepad = true, UnfocusGamepad = false }) do
		if type(bag[name]) == "function" then
			ns.Hook(bag, name, function() GameBags.Focus(on) end)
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
		dress.glow:SetShown(on and GameBags.On() and true or false)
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
	ns.HookScript(cell, "OnEnter", function(self)
		local mine = cells[self]
		if mine and GameBags.On() then
			Point(self)
			mine.point:Show()
		end
	end)
	ns.HookScript(cell, "OnLeave", function(self)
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
		region:SetAlpha(on and 0 or 1)
	end
	parts.shadow:SetShown(on)
	parts.edge:SetShown(on)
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

ns.On("UI_ERROR_MESSAGE", function(_, _, text)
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
	for _, part in ipairs(GameParts(bag)) do
		part:SetAlpha(on and 0 or 1)
	end
	dress:SetShown(on)
	if on then
		dress.title:SetText(Title())
		GameBags.Focus(HasPad(bag))
	end
	for _, cell in ipairs(Cells(bag)) do
		DrawCell(cell, on)
	end
end

-- Interface › Bags › FamiliarPad's Look.
function GameBags.SetLook(on)
	ns.db.bags.look = on and true or false
	ns.Log("ui", "bags look = %s", tostring(on))
	GameBags.Refresh()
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
		ns.Hook("UpdateContainerFrameAnchors", function() GameBags.Place() end)
	end
	local bag = Bag()
	if not bag then
		ns.Log("ui", "the game's bag (ContainerFrameCombinedBags) isn't there: its look is left alone")
		return
	end
	MakeDress(bag) -- (at login, before the bag is ever open: the pointer never sees a frame appear)
	for _, name in ipairs({ "UpdateItems", "UpdateItemLayout", "Update" }) do
		if type(bag[name]) == "function" then
			ns.Hook(bag, name, function() GameBags.Refresh() end)
		end
	end
	if bag.HookScript then
		ns.HookScript(bag, "OnShow", function() GameBags.Refresh() end)
	end
	GameBags.Refresh()
end)

ns.On("PLAYER_REGEN_ENABLED", function()
	if waiting then
		GameBags.Place()
	end
end)

ns.Listen("ACTIVE_CHANGED", function()
	GameBags.Refresh()
	GameBags.Place()
end)
