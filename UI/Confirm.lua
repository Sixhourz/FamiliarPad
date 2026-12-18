-- FamiliarPad's one dialog (redesign group 3, the Style board): it asks before a step that can't be
-- undone, and only then. UI.Confirm(title, text, yes, onYes) shows a box over the window: the
-- title, a line naming what goes, and two buttons, Cancel first and with the focus, then yes
-- (named for the step: "Delete Ring", never "OK"). Left / Right move between them, A chooses,
-- B is Cancel; the window closing (Options, a fight starting) is Cancel too. Used for Clear All
-- and Delete Ring (Rings › Options) and Delete Profile (Profiles, group 6).
-- how (spec part F, mockup section 4; the author OK'd 11 Dec 4:51 PM): the Reset box.
--   how.changes = { { label, from, to }, ... }: each change listed, from your value to the new,
--     before anything changes (Reset <Tab>, Copy From Another Spec, Profiles' Copy); the first 10,
--     then "and n more". how.after: a line under them ("Nothing else changes.").
--   how.yesFirst: the focus starts on yes, so Cross does it and Circle cancels (a step the box
--     has just listed in full).
--   how.short: the prompt line's word for yes in hold mode ("Hold to Reset").
--   how.hold: yes is done by holding Cross until the hold ring fills (HOLD_SECONDS), the ring of
--     a Hold on the bar (UI.Slot.HoldTimer); letting go early does nothing (Reset Everything).
--   how.one: one button, yes alone (named for what it is: "OK"), when there is nothing to choose
--     between: a box that only tells (Not Imported, on Interface › Bar). Cross or Circle closes it.
--   how.over: over the whole screen, not the window: asked from a screen of its own (Customize Bar,
--     whose overlay is FULLSCREEN_DIALOG), which hands it every press while it is up (UI.ConfirmPad).

local _, ns = ...
-- (The lifecycle: on with Gamepad mode; its frames hang from ns.Layer.)
local part = ns.Part("Confirm")
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local WIDTH, BUTTON_W, BUTTON_H = 560, 160, 40
local LIST_MOST, LINE_H = 10, 28
local LABEL_W, VALUE_W, ARROW_W = 230, 120, 24
local HOLD_SECONDS, RING = 1.2, 30
local box

local function Button(parent, index)
	local button = CreateFrame("Button", nil, parent)
	UI.Name(button, "confirm.button")
	button:SetSize(BUTTON_W, BUTTON_H)
	button.bg = UI.Background(button, C.box)
	button.edge = UI.Outline(button, 2)
	button.text = UI.Text(button, "GameFontHighlight", C.text)
	button.text:SetPoint("CENTER")
	UI.Mouse.Click(button, function()
		if box.hold and index == 2 then
			return -- (held, not clicked: the mouse going down starts the ring)
		end
		box.at = index
		box.Choose()
	end)
	return button
end

local function Draw()
	for index, button in ipairs(box.buttons) do
		local on = index == box.at
		UI.Fill(button.bg, on and C.selected or C.box)
		button.edge:SetShown(on)
	end
end

-- Over the window (its child, as it was), or over the whole screen (how.over), above Edit Mode's overlay and
-- its panels as the name box is (UI/TextBox.lua).
local function Hang(over)
	local window = UI.window
	box:ClearAllPoints()
	if over or not window then
		box:SetParent(ns.Layer)
		box:SetAllPoints(UIParent)
		box:SetFrameStrata("TOOLTIP")
	else
		box:SetParent(window)
		box:SetAllPoints(window)
		box:SetFrameStrata(window:GetFrameStrata())
		box:SetFrameLevel(window:GetFrameLevel() + 50)
	end
	box.over = over and true or nil
end

local function Make()
	local window = UI.window
	box = CreateFrame("Frame", nil, window or ns.Layer)
	UI.Name(box, "confirm")
	box:SetAllPoints()
	if window then
		box:SetFrameLevel(window:GetFrameLevel() + 50)
	end
	UI.Mouse.Back(box) -- (the page under it can't be clicked while it asks; a right click is Cancel)
	UI.Background(box, { 0, 0, 0, 0.55 })
	local panel = CreateFrame("Frame", nil, box)
	UI.Name(panel, "confirm.panel")
	panel:SetWidth(WIDTH)
	panel:SetPoint("CENTER")
	UI.Background(panel, C.window)
	UI.Outline(panel, 2, C.edge)
	box.panel = panel
	box.title = UI.Text(panel, "GameFontNormalHuge", C.text)
	box.title:SetPoint("TOPLEFT", 24, -24)
	box.title:SetWidth(WIDTH - 48)
	box.title:SetJustifyH("LEFT")
	box.text = UI.Text(panel, "GameFontHighlight", C.text)
	box.text:SetPoint("TOPLEFT", box.title, "BOTTOMLEFT", 0, -10)
	box.text:SetWidth(WIDTH - 48)
	box.text:SetJustifyH("LEFT")
	-- The changes, one line each: what, your value, the new.
	box.list = CreateFrame("Frame", nil, panel)
	UI.Name(box.list, "confirm.changes")
	box.list:SetPoint("TOPLEFT", box.text, "BOTTOMLEFT", 0, -10)
	box.list:SetSize(WIDTH - 48, 1)
	box.lines = {}
	for index = 1, LIST_MOST + 1 do
		local line = {}
		local y = -(index - 1) * LINE_H
		line.label = UI.Text(box.list, "GameFontHighlight", C.muted)
		line.label:SetPoint("TOPLEFT", 8, y)
		line.label:SetWidth(LABEL_W)
		line.label:SetJustifyH("LEFT")
		line.label:SetWordWrap(false)
		line.label.keySize = 18
		line.label.padlineMayCut = true
		line.from = UI.Text(box.list, "GameFontHighlight", C.text)
		line.from:SetPoint("TOPLEFT", 8 + LABEL_W + 8, y)
		line.from:SetWidth(VALUE_W)
		line.from:SetJustifyH("LEFT")
		line.from:SetWordWrap(false)
		line.from.padlineMayCut = true
		line.arrow = UI.Text(box.list, "GameFontHighlight", C.muted)
		line.arrow:SetPoint("TOPLEFT", line.from, "TOPRIGHT", 4, 0)
		line.arrow:SetWidth(ARROW_W - 8)
		line.arrow:SetText("\226\128\186")
		line.to = UI.Text(box.list, "GameFontHighlight", C.gold)
		line.to:SetPoint("TOPLEFT", line.from, "TOPRIGHT", ARROW_W, 0)
		line.to:SetWidth(VALUE_W)
		line.to:SetJustifyH("LEFT")
		line.to:SetWordWrap(false)
		line.to.padlineMayCut = true
		box.lines[index] = line
	end
	box.after = UI.Text(panel, "GameFontHighlight", C.text)
	box.after:SetPoint("TOPLEFT", box.list, "BOTTOMLEFT", 0, -10)
	box.after:SetWidth(WIDTH - 48)
	box.after:SetJustifyH("LEFT")
	box.buttons = { Button(panel, 1), Button(panel, 2) }
	box.buttons[2]:SetPoint("TOPRIGHT", box.after, "BOTTOMRIGHT", 0, -20)
	-- (Hold to confirm: the hold ring of the bar beside yes's name, filling while Cross is held.)
	local holder = CreateFrame("Frame", nil, box.buttons[2])
	holder:SetSize(RING, RING)
	holder:SetPoint("LEFT", 8, 0)
	box.ring = UI.Slot.Make(holder, nil, false)
	box.ring:SetPoint("CENTER")
	UI.Slot.Size(box.ring, RING / 1.62, "rest")
	for _, region in ipairs({ box.ring:GetRegions() }) do
		region:SetAlpha(0)
	end
	box.ring.over:SetAlpha(0)
	box.holder = holder
	holder:Hide()
	box.buttons[1]:SetPoint("RIGHT", box.buttons[2], "LEFT", -12, 0)
	box.hints = UI.Text(panel, "GameFontHighlightSmall", C.text)
	box.hints.keySize = UI.HINT_KEY_SIZE
	box.hints:SetPoint("TOPRIGHT", box.buttons[2], "BOTTOMRIGHT", 0, -16)
	box.hints:SetText("{dpadlr} Move      {bottom} Choose      {right} Cancel")
	box:Hide()
	-- Held: the ring fills while Cross (or the mouse on yes) stays down; full, yes; let go, nothing.
	box.Hold = function()
		if box.holding then
			return
		end
		box.holding = GetTime()
		UI.Slot.HoldTimer(box.ring, 0, false)
		box.ticker = part.Ticker(0.05, function()
			local down = UI.PadHeld("PAD1", 1) or (IsMouseButtonDown and IsMouseButtonDown("LeftButton") and box.buttons[2]:IsMouseOver())
			local progress = (GetTime() - box.holding) / HOLD_SECONDS
			if not down then
				box.StopHold()
				ns.Log("ui", "confirm %s: let go early", tostring(box.title:GetText()))
			elseif progress >= 1 then
				box.StopHold()
				box.at = 2
				box.Choose()
			else
				UI.Slot.HoldTimer(box.ring, progress, false)
			end
		end)
	end
	box.StopHold = function()
		if box.ticker then
			box.ticker:Cancel()
			box.ticker = nil
		end
		box.holding = nil
		if box.ring then
			UI.Slot.HoldTimer(box.ring, 0, false)
		end
	end
	box.buttons[2]:SetScript("OnMouseDown", function()
		if box.hold then
			box.at = 2
			Draw()
			box.Hold()
		end
	end)
	box.Choose = function()
		local yes = box.at == 2 and box.onYes
		box.onYes = nil
		box.StopHold()
		box:Hide()
		ns.Log("ui", "confirm %s: %s", tostring(box.title:GetText()), yes and "yes" or "cancel")
		-- (The page comes back with its own prompt line, then the step runs and says what it did.)
		local page = UI.CurrentPage and UI.CurrentPage()
		if page and ns.ScreenIsOpen("Window") then
			UI.ShowPage(page)
		end
		if yes then
			yes()
		end
	end
end

function UI.Confirm(title, text, yes, onYes, how)
	how = how or {}
	if not box then
		Make()
	end
	Hang(how.over)
	box.title:SetText(title)
	box.text:SetText(text)
	box.buttons[1].text:SetText(CANCEL or "Cancel")
	box.buttons[2].text:SetText(how.hold and ("Hold to " .. yes) or yes)
	box.buttons[2].text:ClearAllPoints()
	box.buttons[2].text:SetPoint("CENTER", how.hold and (RING / 2 + 4) or 0, 0)
	box.buttons[2]:SetWidth(how.hold and math.max(BUTTON_W, box.buttons[2].text:GetStringWidth() + RING + 40) or BUTTON_W)
	box.holder:SetShown(how.hold and true or false)
	box.hold = how.hold
	box.one = how.one and true or nil
	box.buttons[1]:SetShown(not box.one)
	box.onYes, box.at = onYes, (how.yesFirst or how.one) and 2 or 1
	-- The changes listed: the first LIST_MOST, then how many more.
	local changes = how.changes or {}
	local shown = math.min(#changes, LIST_MOST)
	for index, line in ipairs(box.lines) do
		local change = changes[index]
		local more = index == shown + 1 and #changes > LIST_MOST
		local on = index <= shown
		line.label:SetShown(on or more)
		line.from:SetShown(on)
		line.arrow:SetShown(on)
		line.to:SetShown(on)
		if on then
			line.label:SetText(change[1])
			line.from:SetText(change[2])
			line.to:SetText(change[3])
		elseif more then
			line.label:SetText(("and %d more"):format(#changes - LIST_MOST))
		end
	end
	local lines = shown + (#changes > LIST_MOST and 1 or 0)
	box.list:SetHeight(math.max(1, lines * LINE_H))
	box.list:SetShown(lines > 0)
	box.after:SetText(how.after or "")
	local listHeight = lines > 0 and (10 + lines * LINE_H) or 0
	local afterHeight = (how.after and how.after ~= "") and (10 + box.after:GetStringHeight()) or 0
	local height = 24 + box.title:GetStringHeight() + 10 + box.text:GetStringHeight() + listHeight + afterHeight + 20 + BUTTON_H + 16
		+ box.hints:GetStringHeight() + 24
	box.panel:SetHeight(math.ceil(height))
	local yesHint = how.hold and ("Hold to " .. (how.short or yes)) or "Choose"
	if box.one then
		box.hints:SetText(("{bottom} %s"):format(yes))
		if not how.over then
			UI.SetHints({ { "bottom", yes } })
		end
	else
		box.hints:SetText(("{dpadlr} Move      {bottom} %s      {right} Cancel"):format(yesHint))
		if not how.over then
			UI.SetHints({ { "dpad", "Move" }, { "bottom", yesHint }, { "right", "Cancel" } })
		end
	end
	Draw()
	box:Show()
	ns.Log("ui", "confirm asks: %s%s", title, #changes > 0 and (" (" .. #changes .. " changes)") or "")
	return box
end

function UI.ConfirmFrame() -- (the tests read the box)
	return box
end

function UI.ConfirmShown()
	return box ~= nil and box:IsShown()
end

-- A press while it asks: the box takes every one (L1 / R1, L2 / R2, Search do nothing).
function UI.ConfirmPad(spot)
	if not UI.ConfirmShown() then
		return false
	end
	if spot == "dleft" or spot == "dright" then
		box.at = (spot == "dright" or box.one) and 2 or 1
		Draw()
	elseif spot == "bottom" and box.hold and box.at == 2 then
		box.Hold() -- (yes only once the ring is full; Cancel still takes one press)
	elseif spot == "bottom" then
		box.Choose()
	elseif spot == "right" then
		box.at = box.one and 2 or 1 -- (one button: Circle does what it does, it only closes)
		box.Choose()
	elseif spot == "menu" then
		box.onYes = nil
		box.StopHold()
		box:Hide()
		return false -- (Options closes the window, as everywhere)
	end
	return true
end

-- The window closing is Cancel.
function UI.CloseConfirm()
	if box and box:IsShown() then
		box.onYes = nil
		box.StopHold()
		box:Hide()
		ns.Log("ui", "confirm: cancel (window closed)")
	end
end
