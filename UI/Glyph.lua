-- A button's picture: the game's own prompt art for the controller in use, drawn the way the
-- game draws it (InputIconTextureFrameTemplate, blizzard_sharedxml/shared/inputicons): a box of
-- the size asked for, with the picture reaching a little out of it where the art has room
-- round the button for its shadow, so the button itself fills the box. Buttons the game has no
-- picture for (back paddles) are drawn as a key with their name on it.
--
-- Used wherever FamiliarPad names a button: the author's rule is that a button is always shown, never
-- spelled out.
--
--   local glyph = UI.Glyph(parent, 20)
--   glyph:Set("bottom")                the A / Cross button
--   glyph:Set("lt", "focus")           a trigger while it holds its bar
--   glyph:Set("p1")                    a paddle: a key that says L4
-- UI.GlyphRow(parent, size) draws several in a line ("LT + RT + A"): row:Set({ "lt", "rt", "bottom" }).

local _, ns = ...
local UI = ns.UI

local function SetGlyph(glyph, spot, state, deviceType)
	glyph.spot, glyph.state = spot, state or "normal"
	local atlas = spot and ns.SpotAtlas(spot, deviceType, glyph.state)
	local size = glyph.size
	if atlas then
		local pad = ns.GlyphPad(atlas, size)
		glyph.picture:ClearAllPoints()
		glyph.picture:SetPoint("TOPLEFT", -pad, pad)
		glyph.picture:SetPoint("BOTTOMRIGHT", pad, -pad)
		glyph.picture:SetAtlas(atlas)
		glyph.picture:Show()
		glyph.key:Hide()
		glyph.name:Hide()
		glyph:SetWidth(size)
	elseif spot then
		-- (No picture: a key with the button's short name, wide enough for it.)
		glyph.picture:Hide()
		glyph.name:SetText(ns.SpotName(spot, deviceType))
		glyph:SetWidth(math.max(size, (glyph.name:GetStringWidth() or 0) + 8))
		glyph.key:Show()
		glyph.name:Show()
		local dim = glyph.state == "disabled"
		glyph.name:SetAlpha(dim and 0.4 or 1)
		glyph.key:SetAlpha(dim and 0.4 or 1)
	else
		glyph.picture:Hide()
		glyph.key:Hide()
		glyph.name:Hide()
	end
	return glyph
end

function UI.Glyph(parent, size)
	local glyph = CreateFrame("Frame", nil, parent)
	UI.Name(glyph, "glyph")
	glyph.size = size or 20
	glyph:SetSize(glyph.size, glyph.size)
	glyph.picture = glyph:CreateTexture(nil, "ARTWORK")
	glyph.picture:Hide()
	glyph.key = glyph:CreateTexture(nil, "BACKGROUND")
	glyph.key:SetAllPoints()
	glyph.key:SetColorTexture(0.16, 0.17, 0.2, 1)
	glyph.key:Hide()
	glyph.name = glyph:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	glyph.name:SetPoint("CENTER")
	glyph.name:Hide()
	glyph.Set = SetGlyph
	return glyph
end

-- Several buttons in a line, with the game's "+" between them. row:Set(spots, state) draws
-- them from the left and makes the row as wide as they take; row:Set(nil) hides it.
local function SetRow(row, spots, state, deviceType)
	local size = row.size
	local x, shown = 0, 0
	for index, spot in ipairs(spots or {}) do
		if index > 1 then
			local plus = row.plus[index - 1]
			if not plus then
				plus = row:CreateTexture(nil, "ARTWORK")
				plus:SetAtlas(ns.GLYPH_PLUS)
				row.plus[index - 1] = plus
			end
			-- (The game's two-button prompt: a third of a button, a sixth away on each side.)
			local plusSize = math.floor(size / 3 + 0.5)
			local gap = math.floor(size / 6 + 0.5)
			plus:SetSize(plusSize, plusSize)
			plus:ClearAllPoints()
			plus:SetPoint("LEFT", row, "LEFT", x + gap, 0)
			plus:Show()
			x = x + plusSize + gap * 2
		end
		local glyph = row.glyphs[index]
		if not glyph then
			glyph = UI.Glyph(row, size)
			row.glyphs[index] = glyph
		end
		glyph:Set(spot, state, deviceType)
		glyph:ClearAllPoints()
		glyph:SetPoint("LEFT", row, "LEFT", x, 0)
		glyph:Show()
		x = x + glyph:GetWidth()
		shown = index
	end
	for index = shown + 1, #row.glyphs do
		row.glyphs[index]:Hide()
	end
	for index = math.max(shown, 1), #row.plus do
		row.plus[index]:Hide()
	end
	row:SetWidth(math.max(x, 1))
	row:SetShown(shown > 0)
	return row
end

function UI.GlyphRow(parent, size)
	local row = CreateFrame("Frame", nil, parent)
	UI.Name(row, "glyphs")
	row.size = size or 20
	row:SetSize(1, row.size)
	row.glyphs, row.plus = {}, {}
	row.Set = SetRow
	return row
end

-- The buttons of a layer and a spot, in the order they're pressed: { "lt", "rt", "bottom" }.
function UI.LayerSpots(layer, spot)
	local spots = {}
	for _, modifier in ipairs(ns.LAYER_SPOTS[layer] or {}) do
		table.insert(spots, modifier)
	end
	if spot then
		table.insert(spots, spot)
	end
	return spots
end
