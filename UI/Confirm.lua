-- FamiliarPad's one dialog (redesign group 3, the Style board): it asks before a step that can't be
-- undone, and only then. UI.Confirm(title, text, yes, onYes) shows a box over the window: the
-- title, a line naming what goes, and two buttons, Cancel first and with the focus, then yes
-- (named for the step: "Delete Ring", never "OK"). Left / Right move between them, A chooses,
-- B is Cancel; the window closing (Options, a fight starting) is Cancel too. Used for Clear All
-- and Delete Ring (Rings › Options) and Delete Profile (Profiles, group 6).

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local WIDTH, BUTTON_W, BUTTON_H = 500, 160, 40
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

local function Make()
	local window = UI.window
	box = CreateFrame("Frame", nil, window)
	UI.Name(box, "confirm")
	box:SetAllPoints()
	box:SetFrameLevel(window:GetFrameLevel() + 50)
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
	box.buttons = { Button(panel, 1), Button(panel, 2) }
	box.buttons[2]:SetPoint("TOPRIGHT", box.text, "BOTTOMRIGHT", 0, -20)
	box.buttons[1]:SetPoint("RIGHT", box.buttons[2], "LEFT", -12, 0)
	box.hints = UI.Text(panel, "GameFontHighlightSmall", C.text)
	box.hints.keySize = UI.HINT_KEY_SIZE
	box.hints:SetPoint("TOPRIGHT", box.buttons[2], "BOTTOMRIGHT", 0, -16)
	box.hints:SetText("{dpadlr} Move      {bottom} Choose      {right} Cancel")
	box:Hide()
	box.Choose = function()
		local yes = box.at == 2 and box.onYes
		box.onYes = nil
		box:Hide()
		ns.Log("ui", "confirm %s: %s", tostring(box.title:GetText()), yes and "yes" or "cancel")
		-- (The page comes back with its own prompt line, then the step runs and says what it did.)
		local page = UI.CurrentPage and UI.CurrentPage()
		if page and UI.window:IsShown() then
			UI.ShowPage(page)
		end
		if yes then
			yes()
		end
	end
end

function UI.Confirm(title, text, yes, onYes)
	if not box then
		Make()
	end
	box.title:SetText(title)
	box.text:SetText(text)
	box.buttons[1].text:SetText(CANCEL or "Cancel")
	box.buttons[2].text:SetText(yes)
	box.onYes, box.at = onYes, 1
	local height = 24 + box.title:GetStringHeight() + 10 + box.text:GetStringHeight() + 20 + BUTTON_H + 16
		+ box.hints:GetStringHeight() + 24
	box.panel:SetHeight(math.ceil(height))
	Draw()
	box:Show()
	UI.SetHints({ { "dpad", "Move" }, { "bottom", "Choose" }, { "right", "Cancel" } })
	ns.Log("ui", "confirm asks: %s", title)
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
		box.at = spot == "dleft" and 1 or 2
		Draw()
	elseif spot == "bottom" then
		box.Choose()
	elseif spot == "right" then
		box.at = 1
		box.Choose()
	elseif spot == "menu" then
		box.onYes = nil
		box:Hide()
		return false -- (Options closes the window, as everywhere)
	end
	return true
end

-- The window closing is Cancel.
function UI.CloseConfirm()
	if box and box:IsShown() then
		box.onYes = nil
		box:Hide()
		ns.Log("ui", "confirm: cancel (window closed)")
	end
end
