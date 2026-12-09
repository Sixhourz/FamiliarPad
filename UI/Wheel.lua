-- The wheel behind a ring: what makes a ring stand off the game world, as WoW Forever's own
-- wheel (its Start menu) does. the author, 8 Dec, with a picture of the game's: "It has visual
-- elements so it doesn't blend in with the background. Ours needs similar stuff". The game's
-- is one picture of eight slices (gamepad-radial-menu-wheelbg, blizzard_gamepad/ui/radials);
-- a Padline ring has from 1 to 12, so this one is put together: a dark fill, a bronze rim and
-- hub (Padline's own art, Media/Ring, drawn by tools/draw_ring.py), a bronze divider between
-- each two slices, and a soft light behind the slice picked.
--
--   local wheel = UI.Wheel(parent)       drawn in the middle of parent
--   wheel:Set(radius, count, darkness)   radius: the wheel's outer edge; count: its slices
--   wheel:Light(index, size)             lights slice index (nil: none); size: the light's width
--   wheel:Point(x, y)                    the pointer: where the stick leans (nil: hidden)
--
-- Its parts are parent's own textures, in the layers under OVERLAY: so parent's child frames (a
-- ring's slices) and its OVERLAY texts (the name in the hub) are always on top of the wheel,
-- which frames of their own would not promise.
--
-- Where things sit, as parts of the radius (the same numbers as tools/draw_ring.py): slices'
-- icons at UI.WHEEL.icons, the hub's dark middle (for a name) out to UI.WHEEL.hubIn.

local _, ns = ...
local UI = ns.UI

local MEDIA = "Interface\\AddOns\\Padline\\Media\\Ring\\"
UI.WHEEL = { icons = 0.65, hubIn = 0.32, hubOut = 0.40, rimIn = 0.905 }
local FILL = { 22 / 255, 11 / 255, 10 / 255 }
-- A divider: three lines on each other, dark, bronze, then a light one along the middle, each
-- this thick as a part of the radius (no less than a pixel).
local SPOKE = {
	{ 0.040, 30 / 255, 24 / 255, 18 / 255 },
	{ 0.022, 112 / 255, 98 / 255, 66 / 255 },
	{ 0.006, 176 / 255, 158 / 255, 112 / 255 },
}

local function Set(wheel, radius, count, darkness)
	local W = UI.WHEEL
	wheel.radius, wheel.count = radius, count
	wheel.rim:SetSize(2 * radius, 2 * radius)
	local fill = 2 * (W.rimIn + 0.01) * radius
	wheel.fill:SetSize(fill, fill)
	wheel.fill:SetAlpha(darkness or 0.85)
	-- A divider on each edge between two slices (slice N's middle is (N - 1) of a turn from the
	-- top, ns.SliceAngle); one slice alone has none.
	local edges = count >= 2 and count or 0
	local from, to = (W.hubOut - 0.01) * radius, (W.rimIn + 0.01) * radius
	for index = 1, edges do
		local angle = (index - 0.5) * 2 * math.pi / count
		local x, y = math.sin(angle), math.cos(angle)
		local spoke = wheel.spokes[index]
		if not spoke then
			spoke = {}
			for layer = 1, #SPOKE do
				local line = wheel.parent:CreateLine(nil, "BORDER", nil, layer)
				line:SetColorTexture(SPOKE[layer][2], SPOKE[layer][3], SPOKE[layer][4], 1)
				spoke[layer] = line
			end
			wheel.spokes[index] = spoke
		end
		for layer, line in ipairs(spoke) do
			line:SetThickness(math.max(1, SPOKE[layer][1] * radius))
			line:SetStartPoint("CENTER", wheel.parent, from * x, from * y)
			line:SetEndPoint("CENTER", wheel.parent, to * x, to * y)
			line:Show()
		end
	end
	for index = edges + 1, #wheel.spokes do
		for _, line in ipairs(wheel.spokes[index]) do
			line:Hide()
		end
	end
	wheel.glow:Hide()
	return wheel
end

local function Light(wheel, index, size)
	if not index or not wheel.count or wheel.count < 1 then
		wheel.glow:Hide()
		return
	end
	local angle = ns.SliceAngle(index, wheel.count)
	local at = UI.WHEEL.icons * wheel.radius
	size = size or wheel.radius * 0.6
	wheel.glow:SetSize(size, size)
	wheel.glow:ClearAllPoints()
	wheel.glow:SetPoint("CENTER", wheel.parent, "CENTER", at * math.sin(angle), at * math.cos(angle))
	wheel.glow:Show()
end

-- The pointer (the author, 8 Dec: nothing showed where the stick points): a gold needle out of the hub,
-- as long as the stick leans, with a dot at its tip.
local function Point(wheel, x, y)
	local len = x and math.sqrt(x * x + y * y) or 0
	if len < 0.05 or not wheel.radius then
		wheel.needle:Hide()
		wheel.tip:Hide()
		return
	end
	local W = UI.WHEEL
	local dx, dy = x / len, y / len
	local from = W.hubOut * wheel.radius
	local to = from + math.min(1, len) * (W.rimIn - W.hubOut) * wheel.radius * 0.9
	wheel.needle:SetThickness(math.max(2, 0.02 * wheel.radius))
	wheel.needle:SetStartPoint("CENTER", wheel.parent, from * dx, from * dy)
	wheel.needle:SetEndPoint("CENTER", wheel.parent, to * dx, to * dy)
	wheel.needle:Show()
	local size = math.max(6, 0.06 * wheel.radius)
	wheel.tip:SetSize(size, size)
	wheel.tip:ClearAllPoints()
	wheel.tip:SetPoint("CENTER", wheel.parent, "CENTER", to * dx, to * dy)
	wheel.tip:Show()
end

function UI.Wheel(parent)
	local wheel = { parent = parent, spokes = {} }
	wheel.fill = parent:CreateTexture(nil, "BACKGROUND")
	wheel.fill:SetColorTexture(FILL[1], FILL[2], FILL[3], 1)
	wheel.fill:SetPoint("CENTER")
	wheel.fillMask = parent:CreateMaskTexture()
	wheel.fillMask:SetAllPoints(wheel.fill)
	wheel.fillMask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	wheel.fill:AddMaskTexture(wheel.fillMask)
	wheel.glow = parent:CreateTexture(nil, "BACKGROUND", nil, 2)
	wheel.glow:SetTexture(MEDIA .. "Glow")
	wheel.glow:SetBlendMode("ADD")
	wheel.glow:SetVertexColor(UI.COLOR.gold[1], UI.COLOR.gold[2], UI.COLOR.gold[3])
	wheel.glow:SetAlpha(0.55)
	wheel.glow:Hide()
	wheel.rim = parent:CreateTexture(nil, "ARTWORK", nil, -8)
	wheel.rim:SetTexture(MEDIA .. "Wheel")
	wheel.rim:SetPoint("CENTER")
	local gold = UI.COLOR.gold
	wheel.needle = parent:CreateLine(nil, "ARTWORK", nil, 6)
	wheel.needle:SetColorTexture(gold[1], gold[2], gold[3], 0.9)
	wheel.needle:Hide()
	wheel.tip = parent:CreateTexture(nil, "ARTWORK", nil, 7)
	wheel.tip:SetColorTexture(gold[1], gold[2], gold[3], 1)
	wheel.tipMask = parent:CreateMaskTexture()
	wheel.tipMask:SetAllPoints(wheel.tip)
	wheel.tipMask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	wheel.tip:AddMaskTexture(wheel.tipMask)
	wheel.tip:Hide()
	wheel.Set, wheel.Light, wheel.Point = Set, Light, Point
	return wheel
end
