-- The game's hint row: one helper for every place FamiliarPad draws prompts the game's way (rule 9).
--
-- The game's row is its InputPromptLegend (blizzard_gamepadsharedutility/inputprompts/
-- inputlegendpromptgroup.lua, fdid 6220154): a container with the gamepad-footer-slot-bg ground and
-- a gamepad-footer-slot-frame* border (each the game's nine-slice), its prompts 10 in from the edges
-- and 15 apart, rows 11 apart when it wraps, each prompt a frame of InputPromptOneIconWithTextTemplate
-- (the button's glyph, 24; 4; the words in GameFontNormal; inputprompts.xml fdid 6217054).
-- The game's bind window hangs one from its box (promptedbindingfooter.lua fdid 7419447,
-- ApplyInputLegendAttachment: the legend's TOPLEFT on the box's BOTTOMLEFT, as wide as the box,
-- wrapping), in the order of KEYS_IN_SORT_ORDER: face bottom, face left, face top, D-pad, menu,
-- shoulders, sticks, triggers, face right (Back) last.
--
-- Used by the bags' Square prompt (UI/BagMoves.lua: the game's own prompts copied, Square's ours)
-- and by Quick Bind's tab under its box (UI/QuickBind.lua: FamiliarPad's prompts in the game's look).

local _, ns = ...
local UI = ns.UI

local Row = {}
UI.HintRow = Row

Row.PAD, Row.GAP, Row.ROW_GAP = 10, 15, 11 -- (LEGEND_BACKGROUND_PADDING, STANDARD_PROMPT_PADDING, the wrap's row gap)
Row.ICON = 24
Row.BG, Row.EDGE = "gamepad-footer-slot-bg", "gamepad-footer-slot-frameneutral"
Row.TEMPLATE = "InputPromptOneIconWithTextTemplate"
-- The game's order (KEYS_IN_SORT_ORDER), in FamiliarPad's hint names. "press" (any button) first:
-- it names no one button. "holds" is the shoulders and triggers in one prompt.
Row.ORDER = { press = 0, bottom = 1, left = 2, top = 3, dpad = 4, dpadud = 4, dpadlr = 4, leftright = 4,
	menu = 5, view = 5, lbrb = 6, lb = 6, rb = 6, holds = 6, l3 = 7, r3 = 7, ls = 7, rs = 7,
	ltrt = 8, ltlt = 8, rtrt = 8, doubletap = 8, right = 10 }

-- A row: its ground and edge, a pool of prompts. parent and name as any frame of FamiliarPad's.
function Row.New(parent, name)
	local row = CreateFrame("Frame", nil, parent)
	UI.Name(row, name)
	row.bg = row:CreateTexture(nil, "BACKGROUND")
	row.bg:SetAllPoints()
	row.edge = row:CreateTexture(nil, "BORDER")
	row.edge:SetAllPoints()
	row.prompts, row.texts = {}, {}
	Row.Dress(row)
	row:Hide()
	return row
end

-- Its ground and edge: the game's (or the ones given, copied from a game row as it is now).
function Row.Dress(row, bg, edge, edgeShown)
	row.bg:SetAtlas(bg or Row.BG)
	row.edge:SetAtlas(edge or Row.EDGE)
	row.edge:SetShown(edgeShown ~= false)
end

-- One prompt of the game's own template; a stand-in of the same parts where the template isn't
-- there (the template is the game's: never failing in the game, but checked).
function Row.Prompt(row, template)
	local ok, prompt = pcall(CreateFrame, "Frame", nil, row, template or Row.TEMPLATE)
	if ok and prompt and prompt.SetPromptText and prompt.ControlDescText then
		return prompt
	end
	prompt = CreateFrame("Frame", nil, row)
	prompt:SetSize(Row.ICON, Row.ICON)
	prompt.glyph = UI.Glyph(prompt, Row.ICON)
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
		self:SetWidth(Row.ICON + 4 + width)
	end
	function prompt:EnableOrDisablePrompt(on)
		self.ControlDescText:SetAlpha(on and 1 or 0.5)
	end
	return prompt
end

-- Lays prompts out as the game does: from the top left, 15 apart; with a width, the row is that wide
-- and a prompt that doesn't fit starts the next row, 11 under; without, one row as wide as they take.
-- Returns how many rows.
function Row.Lay(row, prompts, width)
	local pad, gap = Row.PAD, Row.GAP
	local x, y, rows, height, widest = pad, pad, 1, Row.ICON, 0
	for _, prompt in ipairs(prompts) do
		height = math.max(height, prompt.GetStringWidth and Row.ICON or prompt:GetHeight() or 0)
	end
	for _, prompt in ipairs(prompts) do
		-- (a text: as wide as its words and pictures; a game prompt: its own width)
		local w = prompt.GetStringWidth and math.ceil(prompt:GetStringWidth() or 0) or prompt:GetWidth() or 0
		if width and x > pad and x + w > width - pad then
			y, x, rows = y + height + Row.ROW_GAP, pad, rows + 1
		end
		prompt:ClearAllPoints()
		prompt:SetPoint("LEFT", row, "TOPLEFT", x, -(y + height / 2))
		x = x + w + gap
		widest = math.max(widest, x - gap + pad)
	end
	row:SetSize(width or math.max(widest, 2 * pad), rows * height + (rows - 1) * Row.ROW_GAP + 2 * pad)
	return rows
end

-- FamiliarPad's own prompts in the row: list = { { spot, words }, ... } in the window's hint names
-- (UI.HintText draws the button's pictures), put in the game's order, Back last. Each is a text in the
-- game prompt's font with its glyphs at the game's size. Returns the texts shown, in order.
local function Ordered(list)
	local sorted = {}
	for index, hint in ipairs(list) do
		sorted[index] = { hint[1], hint[2], index }
	end
	table.sort(sorted, function(a, b)
		local x, y = Row.ORDER[a[1]] or 4, Row.ORDER[b[1]] or 4
		if x ~= y then
			return x < y
		end
		return a[3] < b[3]
	end)
	return sorted
end
Row.Ordered = Ordered
function Row.Words(row, list, width)
	for _, text in ipairs(row.texts) do
		text:Hide()
	end
	local shown = {}
	for index, hint in ipairs(Ordered(list)) do
		local text = row.texts[index] or UI.Text(row, "GameFontNormal")
		row.texts[index] = text
		text.keySize = Row.ICON
		text.spot = hint[1]
		text:SetText(UI.HintText(hint[1], hint[2]))
		text:Show()
		shown[index] = text
	end
	Row.Lay(row, shown, width)
	return shown
end
