-- The wheel behind a ring: what makes a ring stand off the game world, as WoW Forever's own
-- wheel (its Start menu) does. the author, 8 Dec, with a picture of the game's: "It has visual
-- elements so it doesn't blend in with the background. Ours needs similar stuff". The game's
-- is one picture of eight slices (gamepad-radial-menu-wheelbg, blizzard_gamepad/ui/radials);
-- a FamiliarPad ring has from 1 to 12, so this one is put together: a dark fill (a disc out to the
-- middle of the rim, lighter by the hub and darker toward the rim as the game's, so a little of
-- the world shows through: the author, 11 Dec), a bronze rim and hub (FamiliarPad's own art, Media/Ring, drawn by tools/draw_ring.py), a bronze divider between
-- each two slices, and the slice picked lit as a whole.
--
--   local wheel = UI.Wheel(parent)       drawn in the middle of parent
--   wheel:Set(radius, count, darkness)   radius: the wheel's outer edge; count: its slices
--   wheel:Light(index)                   lights slice index as a whole (nil: none)
--
-- Its parts are parent's own textures, in the layers under OVERLAY: so parent's child frames (a
-- ring's slices) and its OVERLAY texts (the name in the hub) are always on top of the wheel,
-- which frames of their own would not promise.
--
-- Where things sit, as parts of the radius (the same numbers as tools/draw_ring.py): slices'
-- icons at UI.WHEEL.icons, the hub's dark middle (for a name) out to UI.WHEEL.hubIn.

local _, ns = ...
local UI = ns.UI

local MEDIA = "Interface\\AddOns\\FamiliarPad\\Media\\Ring\\"
UI.WHEEL = { icons = 0.65, hubIn = 0.355, hubOut = 0.40, rimIn = 0.945, rimOut = 0.985 }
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
	-- (The fill is FamiliarPad's own disc, drawn out to the middle of the rim: its edge is always under
	-- the rim. A round mask's soft margin left a ring of the world showing between the two: the author's
	-- screenshot of the Main Menu, 11 Dec.)
	wheel.fill:SetSize(2 * radius, 2 * radius)
	wheel.fill:SetAlpha(darkness or 0.85)
	-- A divider on each edge between two slices (slice N's middle is (N - 1) of a turn from the
	-- top, ns.SliceAngle); one slice alone has none. Each runs the whole way from the hub's ring
	-- to the rim, its ends under the middle of each (the rim and hub are drawn over it), as the
	-- game's own wheel's do (the author, 11 Dec: "full length between the inner and outer circle").
	local edges = count >= 2 and count or 0
	local from, to = (W.hubIn + W.hubOut) / 2 * radius, (W.rimIn + W.rimOut) / 2 * radius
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
	wheel.slice:Hide()
	return wheel
end

-- The slice picked, lit as a whole as ConsolePort's ring manager lights its active slice (the author,
-- 8 Dec: no needle, no distance; check how ConsolePort shows it): a gold wedge from the hub to the
-- rim (Media/Ring/Slice<count>, turned to the slice), and the two dividers on its edges gold.
local function Light(wheel, index)
	local count = wheel.count
	for _, spoke in ipairs(wheel.spokes) do
		for layer, line in ipairs(spoke) do
			line:SetColorTexture(SPOKE[layer][2], SPOKE[layer][3], SPOKE[layer][4], 1)
		end
	end
	if not index or not count or count < 1 then
		wheel.slice:Hide()
		return
	end
	local diameter = 2 * wheel.radius
	wheel.slice:SetTexture(MEDIA .. ("Slice%d"):format(math.min(12, count))) -- (Slice1 to Slice12)
	wheel.slice:SetSize(diameter, diameter)
	-- (Slice N's middle is (N - 1) of a turn clockwise from the top; SetRotation turns the other way.)
	wheel.slice:SetRotation(-ns.SliceAngle(index, count))
	wheel.slice:Show()
	wheel.lit = index
	if count >= 2 then
		-- (Divider N sits between slice N and slice N + 1.)
		local gold = UI.COLOR.gold
		for _, edge in ipairs({ index, (index - 2) % count + 1 }) do
			local spoke = wheel.spokes[edge]
			if spoke then
				spoke[2]:SetColorTexture(gold[1], gold[2], gold[3], 1)
				spoke[3]:SetColorTexture(1, 0.92, 0.7, 1)
			end
		end
	end
end

function UI.Wheel(parent)
	local wheel = { parent = parent, spokes = {} }
	wheel.fill = parent:CreateTexture(nil, "BACKGROUND")
	wheel.fill:SetTexture(MEDIA .. "Disc")
	wheel.fill:SetVertexColor(FILL[1], FILL[2], FILL[3], 1)
	wheel.fill:SetPoint("CENTER")
	wheel.slice = parent:CreateTexture(nil, "BACKGROUND", nil, 2)
	wheel.slice:SetPoint("CENTER")
	wheel.slice:SetBlendMode("ADD")
	wheel.slice:SetVertexColor(UI.COLOR.gold[1], UI.COLOR.gold[2], UI.COLOR.gold[3])
	wheel.slice:SetAlpha(0.5)
	wheel.slice:Hide()
	wheel.rim = parent:CreateTexture(nil, "ARTWORK", nil, -8)
	wheel.rim:SetTexture(MEDIA .. "Wheel")
	wheel.rim:SetPoint("CENTER")
	wheel.Set, wheel.Light = Set, Light
	return wheel
end
