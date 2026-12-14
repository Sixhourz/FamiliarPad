-- The mouse in FamiliarPad's window (the author, 11 Dec 5:17 PM: the mouse in v1, the keyboard after;
-- spec "Mouse in FamiliarPad's window", promises 1 to 9). The controller stays the first way in:
-- a click does what a button does, through the same handler, so nothing the mouse does differs.
--   Mouse.Click(button, left[, back])  left click: left(button); right click: Back (promise 6)
--   Mouse.Back(frame)                  a plain frame that takes the mouse: its right click is Back
--   Mouse.Hover(frame, fn)             fn(frame) when the pointer comes onto it by moving (promise 8)
--   Mouse.Press(spot)                  a press as the pad's, into the window
-- No keyboard here, and never an Escape handler (783a7d8: it tainted the game's whole Escape).

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. A widget maker: the scripts it sets run on frames under ns.Layer.)
ns.Part("Mouse")
local UI = ns.UI

local Mouse = {}
UI.Mouse = Mouse

-- A press from the mouse goes where the same press from the pad goes: FamiliarPad's keyboard
-- first while it asks (UI/Shell.lua does the same), else the window. Only while the window shows:
-- Quick Bind and Edit Mode stay the controller's (out of v1).
function Mouse.Press(spot)
	if UI.Chat and UI.Chat.Asking and UI.Chat.Asking() then
		UI.Chat.Pad(spot)
		return true
	end
	if UI.window and UI.window:IsShown() and UI.Pad then
		UI.Pad(spot)
		return true
	end
	return false
end

-- Whether the pointer has moved since the last look. Every press of the pad looks too (UI.Pad),
-- so a row that comes under a still pointer, because the list moved, never takes the pick.
local lastX, lastY
function Mouse.Moved()
	local x, y = GetCursorPosition()
	local moved = x ~= lastX or y ~= lastY
	lastX, lastY = x, y
	return moved
end
Mouse.Look = Mouse.Moved

function Mouse.Click(button, left, back)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:SetScript("OnClick", function(self, which, ...)
		if which == "RightButton" then
			if back then
				back(self)
			else
				Mouse.Press("right")
			end
		elseif left then
			left(self, which, ...)
		end
	end)
	button.padlineMouse = true
end

function Mouse.Back(frame, back)
	frame:EnableMouse(true)
	frame:SetScript("OnMouseUp", function(self, which)
		if which == "RightButton" then
			if back then
				back(self)
			else
				Mouse.Press("right")
			end
		end
	end)
	frame.padlineMouse = true
end

function Mouse.Hover(frame, fn)
	frame:HookScript("OnEnter", function(self)
		if Mouse.Moved() then
			fn(self)
		end
	end)
	frame.padlineHover = true
end

-- A small button laid over a part that isn't one (a slider's or a choice's arrow, a choice's
-- box): the part keeps its look, the button takes the click. Inside its row, so the layout check
-- sees nothing new.
function Mouse.Hit(parent, over, width, height, left)
	local hit = CreateFrame("Button", nil, parent)
	UI.Name(hit, "mouse.hit", "overlay")
	if width then
		hit:SetSize(width, height)
		hit:SetPoint("CENTER", over, "CENTER")
	else
		hit:SetAllPoints(over)
	end
	hit:SetFrameLevel(parent:GetFrameLevel() + 5)
	Mouse.Click(hit, left)
	return hit
end

-- The prompt line (promise 1): each hint can be clicked and presses its button. A pair is a
-- click for each picture; a hint for a group of buttons (the D-pad's Change, Move) has no one
-- button to press, so it takes none: the row's own arrows and boxes do those.
local PAIRS = { lbrb = { "lb", "rb" }, ltrt = { "lt", "rt" }, leftright = { "dleft", "dright" } }
local NONE = { dpad = true, dpadud = true, dpadlr = true, press = true, holds = true, ltlt = true, rtrt = true,
	doubletap = true, ls = true, rs = true }
Mouse.HINT_PAIRS, Mouse.HINT_NONE = PAIRS, NONE

local function HintButton(bar)
	local hit = CreateFrame("Button", nil, bar)
	UI.Name(hit, "hint.hit", "overlay")
	hit:SetFrameLevel(bar:GetFrameLevel() + 5)
	Mouse.Click(hit, function(self)
		if self.spot and bar.press then
			ns.Log("input", "mouse: %s", self.spot)
			bar.press(self.spot)
		end
	end)
	return hit
end

-- Lays the hits over one hint's text; called by UI.DrawHints for a bar with a press.
function Mouse.HintHits(bar, text, spot)
	text.hits = text.hits or {}
	for _, hit in ipairs(text.hits) do
		hit:Hide()
		hit.spot = nil
	end
	if not bar.press or NONE[spot] then
		return
	end
	local spots = PAIRS[spot] or { spot }
	local key = text.keySize or UI.HINT_KEY_SIZE or 18
	for index, each in ipairs(spots) do
		local hit = text.hits[index] or HintButton(bar)
		text.hits[index] = hit
		hit:ClearAllPoints()
		if #spots == 1 then
			hit:SetAllPoints(text)
		else
			-- (a picture each: the first from the text's left, the second after it)
			hit:SetPoint("TOPLEFT", text, "TOPLEFT", (index - 1) * key, 0)
			hit:SetPoint("BOTTOMLEFT", text, "BOTTOMLEFT", (index - 1) * key, 0)
			hit:SetWidth(key)
		end
		hit.spot = each
		hit:Show()
	end
end

function Mouse.HideHints(text)
	for _, hit in ipairs(text.hits or {}) do
		hit:Hide()
	end
end
