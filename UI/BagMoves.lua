-- Square at the bank and the mailbox, and hold Triangle to Clean Up (the author, 12 Dec; spec doc section
-- "Bags: Square at the bank and the mailbox, hold Triangle to Clean Up").
--
-- At a banker every item took four steps (Cross picks it up, a trigger to the other window, the D-pad
-- to a free slot, Cross puts it down). Controller Forever's Quick Bank Moves (ControllerForever_BankMove
-- .lua) and BagPad's Bank and Mail keys (BagPad 1.5.4 Input/BankKey.lua, Input/MailKey.lua, MIT) both
-- make it one press of Square; facts only, own code here:
--   * with the bank open, Square on an item in your bags is what a mouse right-click does there, the
--     game's own C_Container.UseContainerItem with the bank's type (ContainerFrameItemButton_OnClick):
--     To Bank. On an item in the bank's slots (a button with GetBankTabID / GetContainerSlotID, the
--     bank panel's pool), UseContainerItem moves it back: To Bags. The server tops up stacks first.
--   * with Send Mail open, Square on an item in your bags picks it up and drops it on the first free
--     attachment (ClickSendMailItemButton): Attach.
--   * the words show only when the move can happen (room on the other side; at the mail not soulbound,
--     not a quest item, an attachment free); otherwise Square is the game's (overseer, 12 Dec). Bank
--     cells carry no buttonContext (BankItemButtonTemplate, GAME_FACTS): known by GetBankTabID.
--   * the bag's hint row says so: FamiliarPad draws the game's row again in front of it, the same
--     prompts from the game's own templates with Square's in its place, and the game's row is made
--     clear by alpha, never hidden (below, "The words on the game's hint row"); under the bank on its side.
-- Holding Triangle on a cell of your bags fills a ring on that cell over the Hold Time, then runs the
-- game's Clean Up Bags (C_Container.SortBags, its sorting sound); let go early, it is a tap: the Item
-- Menu (UI/BagMenu.lua). The keys go through UI/GameBind.lua, as the spellbook's: bound to FamiliarPad's
-- button newest of all while wanted, given back the moment they aren't.
--
-- Square stays the game's with no bank or mail open, the pointer not on an item, at a vendor (Square
-- is the game's Sell there), in a fight, with BagPad on (it has its own keys) and with Bags › Quick
-- Moves Off.

local _, ns = ...
local UI = ns.UI

local Moves = {}
UI.BagMoves = Moves

ns.defaults.bagQuickMoves = true

local BAG_CONTEXT = "ButtonContext_ContainerFrameItemButton"
local PLAYER_BAG = { [0] = true, [1] = true, [2] = true, [3] = true, [4] = true, [5] = true }
local BAGS = { 0, 1, 2, 3, 4, 5 }
local MAIL_MAX = 12

local function Shown(frame)
	return type(frame) == "table" and type(frame.IsShown) == "function" and frame:IsShown() and true or false
end
local function Visible(frame)
	return type(frame) == "table" and type(frame.IsVisible) == "function" and frame:IsVisible() and true or false
end

local function Pointer()
	local nav = rawget(_G, "SmartNavigation")
	local ok, button = pcall(function() return nav and nav.GetCurrentButton and nav:GetCurrentButton() end)
	return ok and type(button) == "table" and button or nil
end

-- The slot a game button is: "bags" or "bank", its bag (or the bank's tab) and slot; nil for
-- anything else (Close, the bag bar, a bank tab's bag button).
local function SlotOf(button)
	if type(button) ~= "table" then
		return nil
	end
	local ok, kind, bag, slot = pcall(function()
		if type(button.GetBankTabID) == "function" and type(button.GetContainerSlotID) == "function" then
			return "bank", button:GetBankTabID(), button:GetContainerSlotID()
		end
		if button.buttonContext == BAG_CONTEXT and type(button.GetBagID) == "function" then
			local bag = button:GetBagID()
			if PLAYER_BAG[bag] then
				return "bags", bag, button:GetID()
			end
		end
	end)
	if ok and kind and type(bag) == "number" and type(slot) == "number" then
		return kind, bag, slot
	end
	return nil
end
Moves.SlotOf = SlotOf

local function ItemAt(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if type(info) == "table" and info.itemID and not info.isLocked then
		return info
	end
	return nil
end

local function BankType()
	local bank = rawget(_G, "BankFrame")
	if not (Shown(bank) and type(bank.GetActiveBankType) == "function") then
		return nil
	end
	local ok, bankType = pcall(bank.GetActiveBankType, bank)
	return ok and bankType or nil
end

-- The bank's tabs (bag indexes) for its type: the ones bought, as the game's bank panel lists them
-- (C_Bank.FetchPurchasedBankTabData, bankframetemplates.lua 7552264); else the character's six or the
-- account's.
local function BankTabs(bankType)
	local fetch = C_Bank and C_Bank.FetchPurchasedBankTabData
	local ok, data = pcall(function() return fetch and fetch(bankType) end)
	if ok and type(data) == "table" and #data > 0 then
		local tabs = {}
		for _, tab in ipairs(data) do
			if type(tab) == "table" and type(tab.ID) == "number" then
				table.insert(tabs, tab.ID)
			end
		end
		if #tabs > 0 then
			return tabs
		end
	end
	local index = Enum and Enum.BagIndex or {}
	local account = Enum and Enum.BankType and Enum.BankType.Account
	local first = (account ~= nil and bankType == account) and (index.AccountBankTab_1 or 12) or (index.CharacterBankTab_1 or 6)
	local tabs = {}
	for offset = 0, 5 do
		table.insert(tabs, first + offset)
	end
	return tabs
end

-- Room on a side for the item: true (a free slot, or a stack of it with room), false (surely none),
-- nil (that side has no slots at all, or isn't read yet: the server answers).
local function RoomFor(bags, itemID)
	local slots = 0
	for _, bag in ipairs(bags) do
		if (C_Container.GetContainerNumFreeSlots(bag) or 0) > 0 then
			return true
		end
		slots = slots + (C_Container.GetContainerNumSlots(bag) or 0)
	end
	if slots == 0 then
		return nil
	end
	local stack = C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(itemID)
	for _, bag in ipairs(bags) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID == itemID and stack and stack > 1 and (info.stackCount or 1) < stack then
				return true
			end
		end
	end
	return false
end

local function MailRoom()
	local has = rawget(_G, "HasSendMailItem")
	if not has then
		return true
	end
	for index = 1, rawget(_G, "ATTACHMENTS_MAX_SEND") or MAIL_MAX do
		if not has(index) then
			return true
		end
	end
	return false
end

-- What can't go in the mail: a soulbound item, a quest item.
local function Mailable(bag, slot, info)
	if info.isBound then
		return false
	end
	local quest = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(bag, slot)
	return not (type(quest) == "table" and (quest.isQuestItem or quest.questID))
end

local function Common()
	if not (ns.db and ns.db.bagQuickMoves ~= false and ns.Active and ns.Active()) or InCombatLockdown() then
		return false
	end
	if UI.BagMenu and (UI.BagMenu.BagPadOn() or UI.BagMenu.IsOpen()) then
		return false
	end
	if (UI.QuickBind and UI.QuickBind.IsOpen()) or ns.atVendor then
		return false
	end
	if (CursorHasItem and CursorHasItem()) or (SpellIsTargeting and SpellIsTargeting()) then
		return false
	end
	-- (Select gives the controller back to the world with the windows open: the pointer is only hidden.)
	local mode = rawget(_G, "GamepadMode")
	local fcm = type(mode) == "table" and mode.FrameControlsManager
	if type(fcm) == "table" and fcm.isUIFocused == false then
		return false
	end
	return true
end

-- What Square does now: { act = "bank" | "bags" | "mail", label, bag, slot, button, bankType } or nil.
-- Only a move that can happen now (overseer, 12 Dec): a full side, a soulbound or quest item at the
-- mail, all attachments taken: nil, and {left} stays the game's, its own prompt showing.
function Moves.Want()
	if not Common() then
		return nil
	end
	local button = Pointer()
	local kind, bag, slot = SlotOf(button)
	local info = kind and ItemAt(bag, slot)
	if not info then
		return nil
	end
	local bankType = BankType()
	if bankType ~= nil then
		if kind == "bags" then
			if RoomFor(BankTabs(bankType), info.itemID) == false then
				return nil
			end
			return { act = "bank", label = "To Bank", bag = bag, slot = slot, button = button, bankType = bankType }
		end
		if RoomFor(BAGS, info.itemID) == false then
			return nil
		end
		return { act = "bags", label = "To Bags", bag = bag, slot = slot, button = button }
	end
	if kind == "bags" and Visible(rawget(_G, "SendMailFrame")) and MailRoom() and Mailable(bag, slot, info) then
		return { act = "mail", label = "Attach", bag = bag, slot = slot, button = button }
	end
	return nil
end

-- The game's own answer to a move (its red text), for a second after it: into the diary.
local movedAt
ns.On("UI_ERROR_MESSAGE", function(_, _, message)
	if movedAt and GetTime() - movedAt <= 1 then
		ns.Log("ui", "bags: the game said: %s", tostring(message))
	end
end)

-- The press: the move runs now, inside the press (a hardware press, never queued for later).
function Moves.Run()
	local want = Moves.Want()
	if not want then
		return false
	end
	local info = ItemAt(want.bag, want.slot)
	movedAt = GetTime()
	if want.act == "bank" then
		C_Container.UseContainerItem(want.bag, want.slot, nil, want.bankType, false)
	elseif want.act == "bags" then
		C_Container.UseContainerItem(want.bag, want.slot)
	else
		C_Container.PickupContainerItem(want.bag, want.slot)
		ClickSendMailItemButton()
		if CursorHasItem and CursorHasItem() then
			ClearCursor()
		end
	end
	ns.Log("ui", "bags: {left} %s · bag %d slot %d · item %s", want.label, want.bag, want.slot, tostring(info.itemID))
	UI.Sound("tab")
	return true
end

-- The words on the game's hint row. -------------------------------------------------------------
-- (The author, 12 Dec: "To Bank" sat in a flat box of its own beside the row, or over "More". It must
-- be an entry of the game's row: the same glyph, words, spacing and order, nothing spilling over.)
--
-- The game's row is its InputPromptLegend (blizzard_gamepadsharedutility/inputprompts/
-- inputlegendpromptgroup.lua, fdid 6220154): a container with the gamepad-footer-slot-bg ground and
-- a gamepad-footer-slot-frame* border, 10 in from its edges, its prompts 15 apart in one row, each
-- prompt a frame of the game's own template (InputPromptOneIconWithTextTemplate: the button's
-- glyph, 4, then the words; inputprompts.xml fdid 6217054). Its layout is the game's and is never
-- touched. So FamiliarPad draws the row again, in front of it: the same prompts from the same
-- templates, with the same glyphs and words, and Square's in its place (where the game's Square
-- prompt was, or second, after Select, where the game puts Square), sized to fit them all. The
-- game's row is made clear by alpha meanwhile, never hidden; it comes back the moment Square is the
-- game's again. With no row of the game's (an item of the bank) ours is a row of one prompt.

local row -- FamiliarPad's copy of the row: row.bg, row.edge, row.prompts (a pool), row.text
local dimmed = {}
local hookedLegends = {}
local LEGEND_PAD, PROMPT_GAP = 10, 15 -- (inputlegendpromptgroup.lua: LEGEND_BACKGROUND_PADDING, STANDARD_PROMPT_PADDING)
local ROW_BG, ROW_EDGE = "gamepad-footer-slot-bg", "gamepad-footer-slot-frameneutral"
local PROMPT_TEMPLATE = "InputPromptOneIconWithTextTemplate"

-- The legend (hint row) under the window a button is in: the bag's footer.
local function LegendOf(button)
	local frame = button
	for _ = 1, 8 do
		if type(frame) ~= "table" or type(frame.GetParent) ~= "function" then
			return nil
		end
		frame = frame:GetParent()
		local footer = type(frame) == "table" and rawget(frame, "gamepadFooter")
		local legend = type(footer) == "table" and footer.inputLegend
		if type(legend) == "table" then
			return legend
		end
	end
	return nil
end
-- The game's Square prompts in a legend (InputLegendPromptGroup: StandardOneIcon + PAD3 + SLASH).
local function IsSquareKey(key)
	return type(key) == "string" and key:find("^%a+PAD3SLASH$") ~= nil
end
-- The game's prompts showing in a legend, left to right, each { frame, square }.
local function GamePrompts(legend)
	local list = {}
	local frames = type(legend) == "table" and legend.promptFrames
	for key, frame in pairs(type(frames) == "table" and frames or {}) do
		if type(frame) == "table" and Shown(frame) then
			table.insert(list, { frame = frame, square = IsSquareKey(key), left = frame:GetLeft() or 0 })
		end
	end
	table.sort(list, function(a, b) return a.left < b.left end)
	return list
end

local function Row()
	if row then
		return row
	end
	row = CreateFrame("Frame", nil, UIParent)
	UI.Name(row, "bagmoves.row")
	row:SetFrameStrata("DIALOG")
	row:EnableMouse(false)
	row:SetClampedToScreen(true)
	row.bg = row:CreateTexture(nil, "BACKGROUND")
	row.bg:SetAllPoints()
	row.edge = row:CreateTexture(nil, "BORDER")
	row.edge:SetAllPoints()
	row.prompts = {}
	row:Hide()
	return row
end

-- One prompt of ours, from the game's own template; a stand-in of the same parts where the template
-- isn't there (the template is the game's: never failing in the game, but checked).
local function NewPrompt(template)
	local ok, prompt = pcall(CreateFrame, "Frame", nil, row, template or PROMPT_TEMPLATE)
	if ok and prompt and prompt.SetPromptText and prompt.ControlDescText then
		return prompt
	end
	prompt = CreateFrame("Frame", nil, row)
	prompt:SetSize(24, 24)
	prompt.glyph = UI.Glyph(prompt, 24)
	prompt.glyph:SetPoint("LEFT")
	prompt.ControlDescText = CreateFrame("Frame", nil, prompt)
	prompt.ControlDescText:SetPoint("LEFT", prompt.glyph, "RIGHT", 4, 0)
	prompt.ControlDescText.FontString = UI.Text(prompt.ControlDescText, "GameFontNormal")
	prompt.ControlDescText.FontString:SetPoint("LEFT")
	function prompt:SetPromptInputIconKey(_, key)
		local spot = "left"
		for _, entry in ipairs(ns.SPOTS or {}) do
			if entry.key == key then
				spot = entry.spot
			end
		end
		self.key = key
		self.glyph:Set(spot)
	end
	function prompt:SetPromptText(text)
		self.ControlDescText.FontString:SetText(text)
		local width = self.ControlDescText.FontString:GetStringWidth() or 0
		self.ControlDescText:SetSize(width, 12)
		self:SetWidth(24 + 4 + width)
	end
	function prompt:EnableOrDisablePrompt(on)
		self.ControlDescText:SetAlpha(on and 1 or 0.5)
	end
	return prompt
end

-- The template a game prompt was made from (promptFrame.template is the legend's name for it).
local function TemplateOf(frame)
	local legends = rawget(_G, "InputPromptLegends")
	local templates = type(legends) == "table" and legends.PromptTemplates
	local entry = type(templates) == "table" and frame.template and templates[frame.template]
	return type(entry) == "table" and entry.template or PROMPT_TEMPLATE
end

-- Our prompt n, made like the game's: its template, every glyph and divider, its words, enabled or not.
local function Copy(index, from, key, text, enabled)
	local template = from and TemplateOf(from) or PROMPT_TEMPLATE
	local prompt = row.prompts[index]
	if not prompt or prompt.madeFrom ~= template then
		if prompt then
			prompt:Hide()
		end
		prompt = NewPrompt(template)
		prompt.madeFrom = template
		row.prompts[index] = prompt
	end
	if from then
		for i, icon in ipairs(from.InputIcons or {}) do
			if icon.mappedButtonKey then
				prompt:SetPromptInputIconKey(i, icon.mappedButtonKey)
			end
		end
		local divider = from.IconDividers and from.IconDividers[1]
		if divider and divider.mappedButtonKey and prompt.SetDividerType then
			prompt:SetDividerType(divider.mappedButtonKey)
		end
		local words = from.ControlDescText and from.ControlDescText.FontString
		text = words and words:GetText() or ""
		enabled = not (from.ControlDescText and from.ControlDescText:GetAlpha() < 1)
	else
		prompt:SetPromptInputIconKey(1, key)
	end
	prompt:SetPromptText(text)
	if prompt.EnableOrDisablePrompt then
		prompt:EnableOrDisablePrompt(enabled ~= false)
	end
	prompt:Show()
	return prompt
end

local function Undim()
	for frame, alpha in pairs(dimmed) do
		frame:SetAlpha(alpha)
		dimmed[frame] = nil
	end
end
local function Dim(frame)
	local alpha = frame:GetAlpha()
	if alpha ~= 0 then
		dimmed[frame] = alpha
		frame:SetAlpha(0)
	end
end

-- Puts the words for what Square does now on the hint row, or takes them away.
function Moves.Draw()
	Undim()
	local want = Moves.Want()
	if not want then
		if row then
			row:Hide()
		end
		return nil
	end
	Row()
	local legend = want.act ~= "bags" and LegendOf(want.button) or nil
	local container = legend and legend.promptContainerFrame
	if legend and not (Shown(legend) and type(container) == "table" and Shown(container)) then
		legend, container = nil, nil
	end
	if legend and not hookedLegends[legend] and type(legend.RefreshWithPromptedBindings) == "function" then
		hookedLegends[legend] = true
		ns.Hook(legend, "RefreshWithPromptedBindings", function() C_Timer.After(0, Moves.Draw) end)
	end
	-- The prompts, in the game's order, Square's ours.
	local squareKey = rawget(_G, "GAMEPAD_FACE_LEFT") or "PAD3"
	local list, placed = {}, false
	for _, entry in ipairs(legend and GamePrompts(legend) or {}) do
		if entry.square then
			if not placed then
				table.insert(list, { key = squareKey, text = want.label })
				placed = true
			end
		else
			table.insert(list, { from = entry.frame })
		end
	end
	if not placed then
		table.insert(list, math.min(2, #list + 1), { key = squareKey, text = want.label })
	end
	-- Laid out as the game lays its row out.
	local x, height = LEGEND_PAD, 24
	for index, entry in ipairs(list) do
		local prompt = Copy(index, entry.from, entry.key, entry.text, true)
		if entry.text == want.label then
			row.text = prompt.ControlDescText.FontString
			row.square = prompt
		end
		prompt:ClearAllPoints()
		prompt:SetPoint("TOPLEFT", row, "TOPLEFT", x, -LEGEND_PAD)
		x = x + prompt:GetWidth() + PROMPT_GAP
		height = math.max(height, prompt:GetHeight())
	end
	for index = #list + 1, #row.prompts do
		row.prompts[index]:Hide()
	end
	row:SetSize(x - PROMPT_GAP + LEGEND_PAD, height + 2 * LEGEND_PAD)
	-- Its ground and edge: the game row's own, as they are now (neutral or focused).
	local bgAtlas = container and container.backgroundSlot and container.backgroundSlot:GetAtlas()
	local edgeAtlas = container and container.backgroundBorder and container.backgroundBorder:GetAtlas()
	row.bg:SetAtlas(bgAtlas or ROW_BG)
	row.edge:SetAtlas(edgeAtlas or ROW_EDGE)
	row.edge:SetShown(not (container and container.backgroundBorder and not container.backgroundBorder:IsShown()))
	-- Where: over the game's row, at its scale; it grows away from the modifier part when the row has
	-- one, else to the left (the bag sits at the screen's right).
	row:ClearAllPoints()
	if container then
		local scale = (container:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
		row:SetScale(scale > 0 and scale or 1)
		if legend.modifierFrame and Shown(legend.modifierFrame) then
			row:SetPoint("TOPLEFT", container, "TOPLEFT")
		else
			row:SetPoint("TOPRIGHT", container, "TOPRIGHT")
		end
		Dim(container)
	else
		row:SetScale(1)
		if want.act == "bags" and Shown(rawget(_G, "BankFrame")) then
			row:SetPoint("TOPRIGHT", BankFrame, "BOTTOMRIGHT", 0, -4)
		else
			row:SetPoint("BOTTOM", want.button, "TOP", 0, 6)
		end
	end
	row:Show()
	return row
end

-- Hold {top} to Clean Up. ------------------------------------------------------------------------

local hold -- { at, need, button, done } while {top} is held on a cell
local ring

-- Whether a hold of {top} may Clean Up now: the pointer on a cell of your bags (an item or empty).
-- Only where a tap opens FamiliarPad's Item Menu: a tap must go somewhere of ours, as the game's own
-- More Actions can't be reached from add-on code (its {top} again, UI/BagMenu.lua). Item Menu Off:
-- {top} is the game's, held or not.
function Moves.CleanWanted()
	if not Common() or not (UI.GameBags and UI.GameBags.HasPad()) then
		return false
	end
	if not (UI.BagMenu and UI.BagMenu.Wanted()) then
		return false
	end
	local kind = SlotOf(Pointer())
	return kind == "bags"
end

local function HoldTime()
	return (ns.db.holdTicks or 3) * 0.2
end

local function Ring()
	if ring then
		return ring
	end
	ring = CreateFrame("Frame", nil, UIParent)
	UI.Name(ring, "bagmoves.ring")
	ring:SetFrameStrata("DIALOG")
	ring:EnableMouse(false)
	-- (A round slot of its own, drawing nothing but the hold timer's ring: UI.Slot.HoldTimer, as the
	-- crosshair's copy does.)
	ring.slot = UI.Slot.Make(ring, nil, false)
	ring.slot:SetPoint("CENTER")
	for _, region in ipairs({ ring.slot:GetRegions() }) do
		region:SetAlpha(0)
	end
	ring.slot.over:SetAlpha(0)
	ring:SetScript("OnUpdate", function()
		Moves.HoldTick()
	end)
	ring:Hide()
	return ring
end

local function Clean()
	ns.Log("ui", "bags: hold {top} -> Clean Up Bags")
	if SOUNDKIT and SOUNDKIT.UI_BAG_SORTING_01 then
		PlaySound(SOUNDKIT.UI_BAG_SORTING_01)
	end
	C_Container.SortBags()
end

function Moves.HoldStart()
	local button = Pointer()
	hold = { at = GetTime(), need = HoldTime(), button = button }
	local box = Ring()
	box:ClearAllPoints()
	local size = button and button.GetWidth and button:GetWidth() or 37
	box:SetSize(size, size)
	box.slot:SetSize(size, size)
	box.slot.sized = size
	if button then
		box:SetPoint("CENTER", button, "CENTER")
	else
		box:SetPoint("CENTER")
	end
	box:Show()
	Moves.HoldTick()
end

function Moves.HoldTick()
	if not hold then
		return
	end
	if InCombatLockdown() then
		Moves.HoldStop()
		return
	end
	-- (A let-go that never reached FamiliarPad's button, the window gone under it: no ring left over.)
	if GetTime() - hold.at > hold.need + 5 or not (UI.GameBags and UI.GameBags.HasPad()) then
		Moves.HoldStop()
		return
	end
	local held = GetTime() - hold.at
	local progress = math.min(1, held / hold.need)
	if progress >= 1 and not hold.done then
		hold.done = true
		Clean()
	end
	-- (Not before the Hold Timer Delay, as on the bar: until then it looks, and is, a tap.)
	local delay = math.min(UI.HoldTimer and UI.HoldTimer.Delay() or 2, math.max(1, ns.db.holdTicks or 3)) * 0.2
	if held < delay and not hold.done then
		UI.Slot.HoldTimer(ring.slot, nil)
		return
	end
	UI.Slot.HoldTimer(ring.slot, progress, hold.done)
end

function Moves.HoldStop()
	local was = hold
	hold = nil
	if ring then
		UI.Slot.HoldTimer(ring.slot, nil)
		ring:Hide()
	end
	return was
end

-- {top} let go: true if the hold did its Clean Up (the release does nothing more), false for a tap.
function Moves.HoldEnd()
	local was = Moves.HoldStop()
	return was ~= nil and was.done == true
end

function Moves.RingSlot()
	return ring and ring.slot
end

function Moves.Holding()
	return hold ~= nil
end

ns.On("PLAYER_REGEN_DISABLED", function()
	Moves.HoldStop()
	Undim()
	if row then
		row:Hide()
	end
end)

-- The bank and the mailbox opening or closing, the Send Mail tab, an item moved: the words follow
-- (the game's controls stack changing redraws them too, UI/GameBind.lua).
for _, event in ipairs({ "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "MAIL_SHOW", "MAIL_CLOSED", "BAG_UPDATE_DELAYED",
	"MAIL_SEND_INFO_UPDATE" }) do
	ns.On(event, function()
		C_Timer.After(0, function()
			Moves.Draw()
			if UI.GameBind then
				UI.GameBind.Refresh()
			end
		end)
	end)
end
