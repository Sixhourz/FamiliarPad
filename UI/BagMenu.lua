-- FamiliarPad's item menu on {top} in the game's bag (the author, 12 Dec 1:05 AM chose it; board BagItemMenu
-- OK'd 1:10 AM with Inspect added for equipment; spec "Bags: FamiliarPad's item menu on Triangle").
--
-- The game's More Actions can't be changed: an add-on's entry taints it (GAME_FACTS, "The game's
-- menus"). So, as BagPad does (UI/ItemMenu.lua, MIT; facts only), {top} on an item opens a short list
-- of FamiliarPad's own beside the cell, and {top} again is the game's own More Actions.
--
-- Taking {top}: the spellbook's way (UI/GameBind.lua): while the bag has the controller and the
-- pointer is on an item, out of a fight, {top} is bound to FamiliarPad's key button, newest of all,
-- again after every change of the game's controls stack. Never at a vendor, with an item in hand,
-- with the switch Off, or with BagPad on (its own item menu is on {top}).
-- While the list is open: every pad key but {top} is FamiliarPad's (UI.PadKeys, as the chat
-- keyboard), so {top} reaches the game's footer: its More Actions opens, and the list closes. The bag
-- and its pointer stay the game's: nothing of the game's is hidden, moved or called.
--
-- Rows, in this order, only those that apply:
--   Quick Bind (an item with a Use): Quick Bind with the item in hand (the bag stays open under it);
--   Inspect (equipment): FamiliarPad's own model of you wearing it, beside the list (the game's
--     Dressing Room is a game window: opened from add-on code it would be blocked later);
--   Feed Pet (a hunter's pet food): the game's Feed Pet on that item, through a secure button;
--   Split Stack (more than one, not locked): {dpadlr} sets how many, {bottom} splits, the new stack
--     in hand (C_Container.SplitContainerItem, as the game's StackSplitFrame does);
--   Share in Chat: the link in FamiliarPad's chat keyboard (the game's chat is never opened from here);
--   Destroy Item (red, last): the game's own box asks (C_Item.ConfirmDeleteItem, as the game's entry).
--
-- The character panel (the author, 12 Dec 8:34 AM: "binding from character panel needs the same treatment as
-- binding from a bag"): the same list on {top} on a worn item with a Use (a trinket), with Quick Bind
-- and Share in Chat. The game's own (camelot paperdollframe.lua 7300285, CreateGamepadPromptedBindings):
-- {top} on a slot ("ButtonContext_PaperDollItemSlotButton") is More Actions with Toggle Item Compare,
-- Bind to Gamepad Action Bar (GamepadActionBarEditFrame:BindItem), Share in Chat and Use, built in a
-- local as the bag's is, so nothing can be added to it. On a worn item with no Use {top} stays the
-- game's: the list would hold Share in Chat alone. Controller Forever 3.9.68 has nothing for this.

local _, ns = ...
local UI = ns.UI
-- Its part and screen (Core/Lifecycle.lua): refused while off and in a fight, closed as a fight starts;
-- every pad key but {top} the list's while it shows (screen.Keys).
local part = ns.Part("BagMenu")
local screen
local C = UI.COLOR

local Menu = {}
UI.BagMenu = Menu

ns.defaults.bagItemMenu = true

-- Compact (the author, 12 Dec 8:20 AM, from the game: "Needs polish and compaction"; board BagItemMenu): the
-- item's picture and name in the band, rows of 28 straight under it, one prompt row that makes its
-- own room when it wraps (it sat on the last row), no title and no line of bag and slot.
local WIDTH, ICON, ROW_H, PAD, HINTS_H = 256, 20, 28, 10, 26
local MODEL_W, MODEL_H = 220, 300
local FEED_PET = 6991

local frame, keys, model
local Usable, Focus
local state -- { bag, slot, itemID, link, rows, at, amount, most, inspect } while open

local function Word(name, fallback)
	local value = rawget(_G, name)
	return type(value) == "string" and value ~= "" and value or fallback
end

-- A worn item under the game's pointer in the character panel: the same shape as a bag item's info,
-- with `worn` its inventory slot. Not while the panel is hidden or in its character view ({left}:
-- there {top} is Reset View and the pointer still names the slot).
local function Worn(button)
	local panel, doll = rawget(_G, "CharacterFrame"), rawget(_G, "PaperDollFrame")
	if type(button.GetID) ~= "function" or not (panel and panel.IsShown and panel:IsShown()) then
		return nil
	end
	local viewer = type(doll) == "table" and doll.CharacterViewerFooter or nil
	if type(viewer) == "table" and (viewer.isShown == true or (viewer.IsShown and viewer:IsShown())) then
		return nil
	end
	local slot = button:GetID()
	local id = GetInventoryItemID and GetInventoryItemID("player", slot)
	if not id then
		return nil
	end
	local link = GetInventoryItemLink("player", slot)
	return button, { itemID = id, hyperlink = link, iconFileID = GetInventoryItemTexture("player", slot) or C_Item.GetItemIconByID(id),
		quality = GetInventoryItemQuality and GetInventoryItemQuality("player", slot), stackCount = 1, worn = slot,
		itemName = C_Item.GetItemNameByID and C_Item.GetItemNameByID(id) }
end

-- The game's pointer, when it is on an item of the bag or on a worn item.
local function Pointed()
	local button = ns.Game.Pointed()
	if button and button.buttonContext == "ButtonContext_PaperDollItemSlotButton" then
		return Worn(button)
	end
	if not button or button.buttonContext ~= "ButtonContext_ContainerFrameItemButton" then
		return nil
	end
	if type(button.GetBagID) ~= "function" or type(button.GetID) ~= "function" then
		return nil
	end
	local info = C_Container.GetContainerItemInfo(button:GetBagID(), button:GetID())
	if type(info) ~= "table" or not info.itemID then
		return nil
	end
	return button, info
end
Menu.Pointed = Pointed

local function BagPadOn()
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("BagPad")
	return loaded and true or false
end

Menu.BagPadOn = BagPadOn

function Usable(id)
	return ((C_Item.IsUsableItem and C_Item.IsUsableItem(id)) or (C_Item.GetItemSpell and C_Item.GetItemSpell(id))) and true or false
end

function Menu.IsOpen()
	return frame ~= nil and frame:IsShown()
end

-- Whether {top} is FamiliarPad's now (UI/GameBind.lua asks on every change of the game's stack).
function Menu.Wanted()
	if not (ns.db and ns.db.bagItemMenu ~= false and part.on) or InCombatLockdown() then
		return false
	end
	if Menu.IsOpen() or ns.ScreenIsOpen("Quick Bind") then
		return false
	end
	-- (At a vendor {top} is the game's: Core/Bags.lua's own flag, MERCHANT_SHOW to MERCHANT_CLOSED.)
	if ns.atVendor or (CursorHasItem and CursorHasItem()) then
		return false
	end
	local _, info = Pointed()
	if not info then
		return false
	end
	if info.worn then
		return Usable(info.itemID) -- (a worn item: only for Quick Bind)
	end
	-- (BagPad's own item menu is on {top} in the bag; the character panel it leaves alone.)
	return not BagPadOn() and UI.GameBags and UI.GameBags.HasPad() or false
end

-- The rows that apply to an item, in their order.
local function Rows(info, bag, slot)
	local rows = {}
	local id = info.itemID
	if Usable(id) then
		table.insert(rows, { kind = "quickbind", text = "Quick Bind" })
	end
	if info.worn then
		-- (A worn item: Quick Bind and Share in Chat. The rest is a bag's.)
		local link = info.hyperlink
		if link then
			table.insert(rows, { kind = "share", text = Word("SHARE_IN_CHAT", "Share in Chat") })
		end
		return rows, link
	end
	if C_Item.IsDressableItemByID and C_Item.IsDressableItemByID(id) then
		table.insert(rows, { kind = "inspect", text = "Inspect" })
	end
	local hunter = UnitClass and select(2, UnitClass("player")) == "HUNTER"
	if hunter and C_Spell.IsSpellUsable and C_Spell.IsSpellUsable(FEED_PET) and C_PetInfo and C_PetInfo.CanPetEatItem
		and C_PetInfo.CanPetEatItem(id) then
		table.insert(rows, { kind = "feed", text = Word("CONTEXT_ACTION_LABEL_FEED_TO_PET", "Feed Pet") })
	end
	if (info.stackCount or 0) > 1 and not info.isLocked then
		table.insert(rows, { kind = "split", text = Word("CONTEXT_ACTION_LABEL_SPLIT_ITEM_STACK", "Split Stack") })
	end
	local link = info.hyperlink or C_Container.GetContainerItemLink(bag, slot)
	if link then
		table.insert(rows, { kind = "share", text = Word("SHARE_IN_CHAT", "Share in Chat") })
	end
	table.insert(rows, { kind = "destroy", text = Word("CONTEXT_ACTION_LABEL_DESTROY_ITEM", "Destroy Item"), red = true })
	return rows, link
end
Menu.Rows = Rows

-- The secure button's action: Feed Pet while its row is picked, else nothing. Out of a fight.
local function Arm()
	if not keys or InCombatLockdown() then
		return
	end
	local row = state and state.rows[state.at]
	if row and row.kind == "feed" then
		keys:SetAttribute("type1", "spell")
		keys:SetAttribute("spell", FEED_PET)
		keys:SetAttribute("target-bag", state.bag)
		keys:SetAttribute("target-slot", state.slot)
	else
		keys:SetAttribute("type1", nil)
	end
end

local MORE = Word("CONTEXT_ACTION_LABEL_MORE_ACTIONS", "More Actions")
local function Draw()
	if not state then
		return
	end
	for index, widget in ipairs(frame.rows) do
		local row = state.rows[index]
		widget:SetShown(row ~= nil)
		if row then
			local text = row.text
			if row.kind == "split" and state.amount then
				text = ("%s: %d of %d"):format(row.text, state.amount, state.most)
			end
			widget.text:SetText(text)
			local color = row.red and { 1, 0.27, 0.22 } or C.text
			widget.text:SetTextColor(color[1], color[2], color[3])
			UI.ListRowOn(widget, index == state.at)
		end
	end
	frame.base = UI.FRAME.top + 4 + #state.rows * ROW_H + 4 + HINTS_H + UI.FRAME.bottom
	frame:SetHeight(frame.base)
	UI.Fit(frame, "bagmenu", WIDTH, frame.base) -- (UI/Fit.lua: the one sizing rule)
	local row = state.rows[state.at]
	local hints
	if row and row.kind == "split" and state.amount then
		-- (Setting the amount: only what answers now. {top} still reaches the game's More.)
		hints = { { "dpadlr", "Amount" }, { "bottom", row.text }, { "right", "Back" } }
	else
		hints = { { "top", MORE }, { "bottom", "Select" }, { "right", "Back" } }
	end
	UI.PieceHints(frame.hintBar, frame.hintTexts, hints)
	model:SetShown(state.inspect and true or false)
	Arm()
end

local function Place(cell)
	frame:ClearAllPoints()
	local left = cell and cell.GetLeft and cell:GetLeft()
	local scale = cell and cell.GetEffectiveScale and cell:GetEffectiveScale() / UIParent:GetEffectiveScale() or 1
	if left and left * scale > WIDTH * (frame:GetScale() or 1) + 24 then
		frame:SetPoint("TOPRIGHT", cell, "TOPLEFT", -8, 0)
		model:ClearAllPoints()
		model:SetPoint("TOPRIGHT", frame, "TOPLEFT", -8, 0)
	elseif cell then
		frame:SetPoint("TOPLEFT", cell, "TOPRIGHT", 8, 0)
		model:ClearAllPoints()
		model:SetPoint("TOPLEFT", frame, "TOPRIGHT", 8, 0)
	else
		frame:SetPoint("CENTER")
		model:ClearAllPoints()
		model:SetPoint("LEFT", frame, "RIGHT", 8, 0)
	end
end

function Menu.Close(why)
	if not Menu.IsOpen() then
		return
	end
	state = nil
	frame:Hide()
	model:Hide()
	ns.Log("ui", "bag item menu: closed (%s)", why or "")
	if UI.GameBind then
		UI.GameBind.Refresh()
	end
end

local function Run()
	local row = state and state.rows[state.at]
	if not row then
		return
	end
	local bag, slot, itemID, link = state.bag, state.slot, state.itemID, state.link
	ns.Log("ui", "bag item menu: %s", row.kind)
	if row.kind == "quickbind" then
		local name = C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
		Menu.Close("Quick Bind")
		local action = { kind = "item", id = itemID }
		UI.QuickBind.Enter({ carry = { action = action, text = name or ns.ActionText(action) } })
	elseif row.kind == "inspect" then
		state.inspect = not state.inspect
		if state.inspect then
			model:SetUnit("player")
			model:TryOn(link)
		end
		UI.Sound("tab")
		Draw()
	elseif row.kind == "feed" then
		-- (The secure button casts Feed Pet on the item on this press: Arm. Then the list goes.)
		part.After(0, function() Menu.Close("Feed Pet") end)
	elseif row.kind == "split" then
		if not state.amount then
			state.amount = math.max(1, math.floor(state.most / 2))
			UI.Sound("tab")
			Draw()
			return
		end
		local amount = state.amount
		Menu.Close("Split Stack")
		local info = C_Container.GetContainerItemInfo(bag, slot)
		if info and info.itemID == itemID and not info.isLocked and not CursorHasItem() then
			C_Container.SplitContainerItem(bag, slot, math.min(amount, (info.stackCount or 1) - 1))
		end
	elseif row.kind == "share" then
		Menu.Close("Share in Chat")
		UI.Chat.Insert(link)
	elseif row.kind == "destroy" then
		Menu.Close("Destroy Item")
		local location = ItemLocation and ItemLocation:CreateFromBagAndSlot(bag, slot)
		local guid = location and location:IsValid() and C_Item.GetItemGUID(location)
		if guid then
			C_Item.ConfirmDeleteItem(guid)
		end
	end
end

local function Pad(spot)
	if not state then
		return
	end
	local row = state.rows[state.at]
	if spot == "up" or spot == "down" then
		state.at = (state.at - 1 + (spot == "up" and -1 or 1)) % #state.rows + 1
		state.amount, state.inspect = nil, nil
		UI.Sound("move")
		Draw()
	elseif (spot == "dleft" or spot == "dright") and row and row.kind == "split" and state.amount then
		state.amount = math.max(1, math.min(state.most - 1, state.amount + (spot == "dleft" and -1 or 1)))
		UI.Sound("move")
		Draw()
	elseif spot == "bottom" then
		Run()
	elseif spot == "right" then
		if state.amount or state.inspect then
			state.amount, state.inspect = nil, nil
			Draw()
		else
			UI.Sound("close")
			Menu.Close("Back")
		end
	end
end
Menu.Pad = Pad

local function Make()
	frame = CreateFrame("Frame", nil, ns.Layer)
	UI.Sized(frame)
	UI.Name(frame, "bagmenu")
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetSize(WIDTH, 200)
	frame:Hide()
	UI.Background(frame, C.window)
	UI.GameFrame(frame)
	if UI.HasArt("gamepad-uiframemetal-focus") then
		frame.glow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
		frame.glow:SetAtlas("gamepad-uiframemetal-focus")
		frame.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		frame.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
	end
	local band = CreateFrame("Frame", nil, frame)
	band:SetAllPoints()
	band:SetFrameLevel(frame:GetFrameLevel() + 25)
	-- The band is the item: its picture, then its name in its quality colour.
	frame.icon = band:CreateTexture(nil, "ARTWORK")
	frame.icon:SetSize(ICON, ICON)
	frame.icon:SetPoint("LEFT", frame, "TOPLEFT", PAD + 4, -UI.FRAME.top / 2)
	frame.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	frame.name = UI.BandTitle(UI.Text(band, "GameFontNormal", C.text))
	frame.name:SetPoint("LEFT", frame.icon, "RIGHT", 8, 0)
	frame.name:SetWidth(WIDTH - (PAD + 4) * 2 - ICON - 8)
	frame.name:SetJustifyH("LEFT")
	frame.name:SetWordWrap(false)
	frame.name.padlineMayCut = true
	frame.rows = {}
	for index = 1, 6 do
		local row = UI.ListRow(frame, "bagmenu.row", ROW_H)
		row:SetPoint("TOPLEFT", PAD, -(UI.FRAME.top + 4 + (index - 1) * ROW_H))
		row:SetPoint("RIGHT", -PAD, 0)
		row.text = UI.Text(row, "GameFontHighlight", C.text)
		row.text:SetPoint("LEFT", 10, 0)
		row.text:SetPoint("RIGHT", -10, 0)
		row.text:SetJustifyH("LEFT")
		row.text:SetWordWrap(false)
		UI.Mouse.Click(row, function()
			if state and state.rows[index] then
				state.at = index
				Run()
			end
		end)
		frame.rows[index] = row
	end
	local hints = CreateFrame("Frame", nil, frame)
	UI.Name(hints, "bagmenu.hints")
	hints:SetPoint("BOTTOMLEFT", 6, UI.FRAME.bottom)
	hints:SetPoint("BOTTOMRIGHT", -6, UI.FRAME.bottom)
	hints:SetHeight(HINTS_H)
	hints:SetWidth(WIDTH - 12) -- (known before the first layout: the prompts are fitted to it)
	hints.rowHeight, hints.leftPad = HINTS_H, 8
	-- (Too many prompts for one row, a long language: the bar grows up and the list by as much, so a
	-- prompt never sits on a row. The author's screenshot, 12 Dec 8:20 AM: More was on Destroy.)
	hints.grow = function(extra)
		frame:SetHeight((frame.base or frame:GetHeight()) + extra)
	end
	frame.hintBar, frame.hintTexts = hints, {}
	-- Inspect: FamiliarPad's own model, beside the list.
	model = CreateFrame("DressUpModel", nil, ns.Layer)
	UI.Name(model, "bagmenu.model")
	model:SetFrameStrata("FULLSCREEN_DIALOG")
	model:SetSize(MODEL_W, MODEL_H)
	UI.Background(model, C.window)
	UI.GameFrame(model)
	model:Hide()
	-- The pad: every key but {top} is the list's while it is open (UI.PadKeys); the secure button
	-- runs Feed Pet on {bottom} when that row is picked.
	keys = CreateFrame("Button", "FamiliarPadBagMenu", UIParent, "SecureActionButtonTemplate")
	keys:RegisterForClicks("AnyDown")
	keys:Hide()
	screen.Keys(frame, keys, "bottom", Pad, { top = true })
end

-- The item tooltip goes while the list is open: it draws in the tooltip layer, over the list. The
-- cell's own update shows it again every 0.2 s (containerframe.lua 5613773, UpdateTooltip:
-- SetBagItem, then the comparison), so it is hidden again each time it shows. It comes back when the
-- pointer next moves.
local function QuietTip()
	if not Menu.IsOpen() then
		return
	end
	local tip = rawget(_G, "GameTooltip")
	if tip and tip:IsShown() then
		tip:Hide()
	end
	for _, shopping in ipairs(tip and type(tip.shoppingTooltips) == "table" and tip.shoppingTooltips or {}) do
		if shopping.Hide then
			shopping:Hide()
		end
	end
end
Menu.QuietTip = QuietTip
local tipHooked = false
local function HookTip()
	local tip = rawget(_G, "GameTooltip")
	if tipHooked or not (tip and tip.HookScript) then
		return
	end
	tipHooked = true
	part.HookScript(tip, "OnShow", QuietTip)
	if rawget(_G, "GameTooltip_ShowCompareItem") then
		part.Hook("GameTooltip_ShowCompareItem", QuietTip)
	end
end

-- Opens the list for the item under the game's pointer (UI/GameBind.lua's {top}).
local function OpenNow()
	if not Menu.Wanted() then
		return false
	end
	local cell, info = Pointed()
	if not frame then
		Make()
	end
	local bag, slot
	if not info.worn then
		bag, slot = cell:GetBagID(), cell:GetID()
	end
	local rows, link = Rows(info, bag, slot)
	state = { bag = bag, slot = slot, worn = info.worn, itemID = info.itemID, link = link, rows = rows, at = 1,
		most = info.stackCount or 1, focus = Focus() }
	frame.icon:SetTexture(info.iconFileID)
	local name = info.itemName or (link and link:match("%[(.-)%]")) or ""
	local r, g, b = 1, 1, 1
	if info.quality and C_Item.GetItemQualityColor then
		r, g, b = C_Item.GetItemQualityColor(info.quality)
	end
	frame.name:SetText(name)
	frame.name:SetTextColor(r, g, b)
	Place(cell)
	frame:Show()
	HookTip()
	QuietTip()
	Draw()
	ns.Log("ui", "bag item menu: open on %s (%d rows)", name, #rows)
	if UI.GameBind then
		UI.GameBind.Refresh() -- ({top} is the game's again: More Actions)
	end
	return true
end

screen = part.Screen({ name = "Item Menu", Open = OpenNow, Close = function(why) Menu.Close(why) end,
	IsOpen = function() return Menu.IsOpen() end })
Menu.Open = screen.Open

-- The window the game gives the controller to now (read only).
function Focus()
	return ns.Game.Focused()
end

-- The game's controls stack changed while the list is open: a game menu came up ({top}, More
-- Actions) and the list goes; else its keys go on top again (UI.PadKeys, newest).
function Menu.StackChanged()
	if not Menu.IsOpen() or InCombatLockdown() then
		return
	end
	-- (The window the game gives the pad to, read only: the bag, or a menu over it. The author's 12:55 AM
	-- log: More Actions open = "window with the pad" a nameless menu frame.)
	local focus = Focus()
	local bag = UI.GameBags and UI.GameBags.Frame()
	local gone
	if state.worn then
		-- (The character panel: whatever window had the controller when the list opened still has it,
		-- and the pointer is on that worn item.)
		local _, info = Pointed()
		gone = focus ~= state.focus or not (info and info.worn == state.worn and info.itemID == state.itemID)
	else
		gone = (focus ~= nil and bag ~= nil and focus ~= bag) or not (UI.GameBags and UI.GameBags.HasPad()) or not Pointed()
	end
	if gone then
		Menu.Close("the game's window took the controller")
		return
	end
	frame:Hide()
	frame:Show() -- (UI.PadKeys binds again on show: newest of all)
	Draw()
end

-- The bag changed under the list (the item moved, sold, used up): rows again, or closed.
part.On("BAG_UPDATE_DELAYED", function()
	if not (Menu.IsOpen() and state) or state.worn then
		return
	end
	local info = C_Container.GetContainerItemInfo(state.bag, state.slot)
	if not info or info.itemID ~= state.itemID then
		Menu.Close("the item is gone")
		return
	end
	state.rows, state.link = Rows(info, state.bag, state.slot)
	state.most = info.stackCount or 1
	state.at = math.min(state.at, #state.rows)
	Draw()
end)

-- The worn item changed under the list: closed.
part.On("PLAYER_EQUIPMENT_CHANGED", function()
	if Menu.IsOpen() and state and state.worn and GetInventoryItemID("player", state.worn) ~= state.itemID then
		Menu.Close("the item is gone")
	end
end)

-- (For the tests.)
function Menu.State() return state end
function Menu.Frame() return frame end
function Menu.Model() return model end
