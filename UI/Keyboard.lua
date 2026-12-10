-- The one on-screen keyboard (rule 9; redesign group 5): the chat keyboard and Search draw this
-- same widget with the same keys and the same buttons: Cross types the key with focus, Square
-- deletes, Triangle is Space (the Style board's closed list: On a keyboard). Only what the screen
-- does with the text differs (chat sends on Options; Search finds as you type).
--   UI.Keyboard(parent, name, keyW, keyH, gap) -> keyboard frame, its size set:
--     keyboard:Draw(at, text)   at = { row, col } or nil (no key has focus); text(key) gives a
--                               key's label (chat shows Shift's capitals), default the key itself.
--     keyboard:Step(at, spot)   moves at for a D-pad press: left / right wrap in the row, up /
--                               down move a row. Returns false at the top or bottom edge, where
--                               the screen decides (chat's suggestions above, Search's results below).
--     keyboard:Key(at)          the key there ("a", "1", "'").
--     keyboard.onClick(row, col) set by the screen: a mouse click on a key.
-- Focus is the one look everywhere: the key's fill with the 2-unit gold outline.

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

UI.KEYBOARD_KEYS = {
	{ "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" },
	{ "q", "w", "e", "r", "t", "y", "u", "i", "o", "p" },
	{ "a", "s", "d", "f", "g", "h", "j", "k", "l", "'" },
	{ "z", "x", "c", "v", "b", "n", "m", ",", ".", "?" },
}
local KEYS = UI.KEYBOARD_KEYS

local Keyboard = {}
Keyboard.__index = Keyboard

function UI.Keyboard(parent, name, keyW, keyH, gap)
	local frame = CreateFrame("Frame", nil, parent)
	UI.Name(frame, name)
	frame:SetSize(#KEYS[1] * keyW + (#KEYS[1] - 1) * gap, #KEYS * keyH + (#KEYS - 1) * gap)
	frame.keys = {}
	for row, line in ipairs(KEYS) do
		frame.keys[row] = {}
		for col in ipairs(line) do
			local key = CreateFrame("Button", nil, frame)
			UI.Name(key, name .. ".key")
			key:SetSize(keyW, keyH)
			key:SetPoint("TOPLEFT", (col - 1) * (keyW + gap), -(row - 1) * (keyH + gap))
			key.back = UI.Background(key, C.selected)
			key.focus = UI.Outline(key, 2)
			key.focus:SetShown(false)
			key.label = UI.Text(key, keyH >= 40 and "GameFontNormalLarge" or "GameFontHighlight", C.text)
			key.label:SetPoint("CENTER")
			key:SetScript("OnClick", function()
				if frame.onClick then
					frame.onClick(row, col)
				end
			end)
			frame.keys[row][col] = key
		end
	end
	for method, fn in pairs(Keyboard) do
		if method ~= "__index" then
			frame[method] = fn
		end
	end
	return frame
end

function Keyboard:Key(at)
	return KEYS[at[1]] and KEYS[at[1]][at[2]]
end

function Keyboard:Draw(at, text)
	for row, line in ipairs(self.keys) do
		for col, key in ipairs(line) do
			local raw = KEYS[row][col]
			key.label:SetText(text and text(raw) or raw)
			key.focus:SetShown(at ~= nil and at[1] == row and at[2] == col)
		end
	end
end

function Keyboard:Step(at, spot)
	local row, col = at[1], at[2]
	if spot == "up" then
		if row == 1 then
			return false
		end
		at[1] = row - 1
	elseif spot == "down" then
		if row == #KEYS then
			return false
		end
		at[1] = row + 1
	elseif spot == "dleft" then
		at[2] = (col - 2) % #KEYS[row] + 1
	elseif spot == "dright" then
		at[2] = col % #KEYS[row] + 1
	else
		return false
	end
	return true
end
