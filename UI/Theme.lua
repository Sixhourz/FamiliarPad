-- One look for every screen: colours, sizes and the fonts, as in the mockups. A row is 34 tall
-- (UI.SIZES.row); every setting row uses UI/Rows.lua, never its own.

local _, ns = ...
local UI = ns.UI

UI.SIZES = { row = 34, smallRow = 28, tallRow = 44, header = 22, rail = 40, hints = 34, top = 52, pad = 20, gap = 16 }
UI.WINDOW = { width = 1200, height = 720 }

UI.COLOR = {
	window = { 0.082, 0.102, 0.125, 0.97 },
	panel = { 0.075, 0.094, 0.125, 1 },
	line = { 0.165, 0.192, 0.231, 1 },
	selected = { 0.125, 0.149, 0.180, 1 },
	gold = { 0.941, 0.706, 0.298, 1 },
	text = { 0.902, 0.910, 0.922, 1 },
	muted = { 0.604, 0.639, 0.678, 1 },
	box = { 0.059, 0.075, 0.094, 1 },
	green = { 0.498, 0.820, 0.498, 1 },
	red = { 1, 0.541, 0.478, 1 },
	blue = { 0.498, 0.714, 1, 1 },
	yellow = { 0.941, 0.827, 0.424, 1 },
}

function UI.Fill(texture, color)
	texture:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
	return texture
end

-- A text. It may name pad buttons as tokens ("Hold {lt}, then press {bottom}"): each is drawn
-- as that button's picture on the controller in use (ns.Keys, Core/Devices.lua), half as tall
-- again as the letters but no more than 22 (text.keySize sets another size), and drawn again
-- when the controller changes. The game's pictures have room round the button for its shadow,
-- so a line with one in it is about 1.4 times the picture's size tall. Text from the game or the player that happens to hold a token is rare enough to
-- leave; a secret text (a count on the bar) goes through untouched.
local keyed = setmetatable({}, { __mode = "k" }) -- text -> what it was given, tokens and all

local function KeySize(text)
	if text.keySize then
		return text.keySize
	end
	local _, height = text:GetFont()
	return math.min(22, math.floor((height or 12) * 1.5 + 0.5))
end

local function SetKeyedText(text, value)
	if ns.Secret(value) or type(value) ~= "string" or not ns.HasKeys(value) then
		keyed[text] = nil
		return text:SetPlainText(value)
	end
	keyed[text] = value
	return text:SetPlainText(ns.Keys(value, KeySize(text)))
end

function UI.Text(parent, font, color)
	local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
	if color then
		text:SetTextColor(color[1], color[2], color[3], color[4] or 1)
	end
	text.SetPlainText = text.SetText
	text.SetText = SetKeyedText
	return text
end

ns.Listen("DEVICE_CHANGED", function()
	for text, value in pairs(keyed) do
		text:SetPlainText(ns.Keys(value, KeySize(text)))
	end
end)

-- A background filling frame.
function UI.Background(frame, color)
	local texture = frame:CreateTexture(nil, "BACKGROUND")
	texture:SetAllPoints()
	return UI.Fill(texture, color)
end

-- A one-pixel line along an edge of frame ("TOP", "BOTTOM", "LEFT", "RIGHT").
function UI.Line(frame, edge)
	local line = frame:CreateTexture(nil, "BORDER")
	UI.Fill(line, UI.COLOR.line)
	if edge == "TOP" or edge == "BOTTOM" then
		line:SetPoint(edge .. "LEFT")
		line:SetPoint(edge .. "RIGHT")
		line:SetHeight(1)
	else
		line:SetPoint("TOP" .. edge)
		line:SetPoint("BOTTOM" .. edge)
		line:SetWidth(1)
	end
	return line
end

-- Hint colours by button, as on the hint bar: A green, B red, X blue, Y yellow.
UI.HINT_COLOR = { bottom = "green", right = "red", left = "blue", top = "yellow" }
