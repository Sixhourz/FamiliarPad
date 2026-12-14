-- Quick Bind's mark (the author, 11 Dec 7:22-7:26 AM CT: the white In Hand square looked wrong; he
-- wanted a gold glow that follows the button's shape, a tag clear of the buttons beside it and a
-- lifted look; board QuickBindLook, approved by the review thread with three conditions).
--
-- Scope. One mark on the button Quick Bind works from, made of the game's own action bar art:
--   ring    the game's selected border for the slot's shape (round on face buttons and the row
--           off the bar, square on the D-pad's slots): Selected, In Hand, From Here, Choosing.
--   lifted  what is in hand, beside its empty slot, toward the middle of the screen: its
--           picture a little bigger, the game's focus shadow under it and its glow round it.
--   tag     one or two words on a dark chip: the game's yellow, or the text colour for Changed.
--   flash   Changed: the game's glow on the slot once (400 ms), then the plain tag.
--
-- Promises.
--  1. No white square: every mark is the game's art and follows the slot's shape; without the
--     art, a plain edge in the same colour (never a white box).
--  2. Gold only where you are: Selected, In Hand, From Here and Choosing are gold; Changed is
--     plain, so one gold mark shows at a time.
--  3. The lifted action sits beside its own slot and never covers another button, the box's
--     text or the screen's edge: the first clear place of a few is taken, else it is not shown
--     (the empty slot and the gold ring still say In Hand). For a button of the row off the bar,
--     whose panel has no room beside it, it rests just above the panel over its own button.
--  4. The tag is tried above, above leaning outward, on the outer side and below: the first
--     that touches no other button, the lifted action, the box, the row off the bar (for a bar
--     button) or the screen's edge. Kept inside its panel for a button of the row off the bar.
--  5. Motion and Sound Off: the same mark, standing still (the lifted action at its rest spot,
--     no glide in, no flash). On: the action glides out of its slot in 100 ms, Changed flashes.
--  6. Made once; it moves with the slot (its child) and nothing runs each frame.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. A widget maker: the scripts it sets run on frames under ns.Layer.)
ns.Part("QuickMark")
local UI = ns.UI
local C = UI.COLOR

local Mark = {}
UI.QuickMark = Mark

-- The game's art (actionbarbutton.xml, actionbarstyles.lua at 1.60.1.71309). Its selected border
-- is 80 to the slot art's 64; its glow ring's hole is about three quarters of its 104.
local ART = {
	circle = { ring = "gamepad-actionbar-circleslot-border-selected", glow = "gamepad-actionbar-fx-circglw",
		shadow = "gamepad-actionbar-focus-bg-circ" },
	square = { ring = "gamepad-actionbar-squareslot-border-selected", glow = "gamepad-actionbar-fx-squareglw",
		shadow = "gamepad-actionbar-focus-bg-square" },
}
Mark.ART = ART
-- (The glow and focus shadow as the game's button draws them, actionbarbutton.xml fdid 7050712:
-- the shadow the button's size, the glow 4 or 5 wider each side. The -c60 art they replace is not in
-- the game: the author's check, 11 Dec 9:30 PM.)
local RING, GLOW, SHADOW, LIFT = 80 / 64, 74 / 64, 1, 1.08
local GAP = 3 -- (between the tag and what it is clear of)

local mark

local function Make()
	mark = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(mark, "quick.mark", "overhang")
	mark:SetFrameStrata("FULLSCREEN")
	mark.ring = mark:CreateTexture(nil, "OVERLAY", nil, 3)
	mark.ring:SetPoint("CENTER")
	-- (Without the game's ring: a plain edge, 2 wide, in the mark's colour.)
	mark.edges = { UI.Line(mark, "TOP"), UI.Line(mark, "BOTTOM"), UI.Line(mark, "LEFT"), UI.Line(mark, "RIGHT") }
	for _, line in ipairs(mark.edges) do
		if line:GetHeight() == 1 then line:SetHeight(2) else line:SetWidth(2) end
	end
	mark.flash = mark:CreateTexture(nil, "OVERLAY", nil, 4)
	mark.flash:SetPoint("CENTER")
	mark.flash:SetBlendMode("ADD")
	mark.flash:SetAlpha(0)
	local flash = mark:CreateAnimationGroup()
	local fade = flash:CreateAnimation("Alpha")
	fade:SetTarget(mark.flash)
	fade:SetFromAlpha(1)
	fade:SetToAlpha(0)
	fade:SetDuration(UI.MOTION.glow)
	fade:SetSmoothing("IN")
	mark.flashGroup = flash

	local lifted = CreateFrame("Frame", nil, mark)
	UI.Name(lifted, "quick.lifted", "overhang")
	lifted.shadow = lifted:CreateTexture(nil, "BACKGROUND")
	lifted.shadow:SetPoint("CENTER")
	lifted.icon = lifted:CreateTexture(nil, "ARTWORK")
	lifted.icon:SetAllPoints()
	lifted.round = UI.Round(lifted, lifted.icon)
	lifted.glow = lifted:CreateTexture(nil, "OVERLAY")
	lifted.glow:SetPoint("CENTER")
	lifted.glow:SetBlendMode("ADD")
	local glide = lifted:CreateAnimationGroup()
	glide.jump = glide:CreateAnimation("Translation")
	glide.jump:SetDuration(0)
	glide.jump:SetOrder(1)
	glide.move = glide:CreateAnimation("Translation")
	glide.move:SetDuration(UI.MOTION.glide)
	glide.move:SetOrder(2)
	glide.move:SetSmoothing("OUT")
	lifted.glide = glide
	lifted:Hide()
	mark.lifted = lifted

	local tag = CreateFrame("Frame", nil, mark)
	UI.Name(tag, "quick.tag", "overhang")
	tag:SetHeight(20)
	UI.Background(tag, { 0.06, 0.05, 0.04, 0.92 })
	UI.Outline(tag, 1, C.edge)
	tag.text = UI.Text(tag, "GameFontNormalSmall", C.title)
	tag.text:SetPoint("CENTER")
	tag.text:SetWordWrap(false)
	mark.tag, mark.text = tag, tag.text
	mark:Hide()
	UI.AddRoot(mark, true)
end

-- A frame's rectangle in the target's own units (frames under another scale converted).
local function Rect(frame, unit)
	local left, bottom, width, height = frame:GetLeft(), frame:GetBottom(), frame:GetWidth(), frame:GetHeight()
	if not (left and bottom) then
		return nil
	end
	local ratio = (frame:GetEffectiveScale() or 1) / unit
	return { left = left * ratio, bottom = bottom * ratio, right = (left + (width or 0)) * ratio,
		top = (bottom + (height or 0)) * ratio }
end
local function Touch(a, b, gap)
	gap = gap or 0
	return a.left < b.right + gap and a.right > b.left - gap and a.bottom < b.top + gap and a.top > b.bottom - gap
end
local function Within(a, b)
	return a.left >= b.left - 0.5 and a.right <= b.right + 0.5 and a.bottom >= b.bottom - 0.5 and a.top <= b.top + 0.5
end
local function Clear(box, blocks, screen, inside)
	if not Within(box, inside or screen) then
		return false
	end
	for _, block in ipairs(blocks) do
		if Touch(box, block, GAP) then
			return false
		end
	end
	return true
end

-- Where the lifted action can go, around the slot (centre x, y and size s), in the order tried:
-- level toward the middle of the screen, further that way, up and toward the middle, straight
-- up, level outward, down toward the middle. Each is clear of the slot itself.
local function LiftSpots(x, y, s, inward)
	return {
		{ x + inward * s * 1.15, y }, { x + inward * s * 1.65, y }, { x + inward * s * 1.15, y + s * 0.8 },
		{ x, y + s * 1.2 }, { x - inward * s * 1.15, y }, { x + inward * s * 1.15, y - s * 0.8 },
	}
end

-- Shows the mark on target (nil hides it). how = { kind = "selected" | "hand" | "from" |
-- "choosing" | "changed", text, action (what is in hand, for its picture), game (a game's own
-- shoulder button's picture), blocks = { frames it keeps clear of }, inside = the panel it
-- stays in (a button of the row off the bar), lift = false to show no lifted action }.
function Mark.Show(target, how)
	if not target then
		Mark.Hide()
		return
	end
	if not mark then
		Make()
	end
	how = how or {}
	local kind = how.kind or "selected"
	local gold = kind ~= "changed"
	local shape = target.square and "square" or "circle"
	local art = ART[shape]
	local was = mark.target
	mark.target, mark.kind, mark.shape = target, kind, shape
	mark:SetParent(target)
	mark:SetFrameStrata("FULLSCREEN")
	mark:SetFrameLevel((target:GetFrameLevel() or 1) + 30)
	mark:ClearAllPoints()
	mark:SetAllPoints(target)
	mark:Show()

	local size = math.min(target:GetWidth() or 40, target:GetHeight() or 40)
	-- (The ring: the game's selected border round the slot, gold kinds only.)
	local ringArt = gold and UI.HasArt(art.ring)
	mark.ring:SetShown(ringArt and true or false)
	if ringArt then
		mark.ring:SetAtlas(art.ring)
		mark.ring:SetSize(size * RING, size * RING)
	end
	local colour = gold and C.title or C.text
	for _, line in ipairs(mark.edges) do
		line:SetShown(gold and not ringArt)
		line:SetColorTexture(colour[1], colour[2], colour[3], 1)
	end
	mark.ring.plain = gold and not ringArt or nil

	-- (Changed: the game's glow on the slot once.)
	mark.flashGroup:Stop()
	mark.flash:SetAlpha(0)
	if kind == "changed" and UI.Lively() and UI.HasArt(art.glow) then
		mark.flash:SetAtlas(art.glow)
		mark.flash:SetSize(size * GLOW, size * GLOW)
		mark.flashGroup:Play()
		mark.flashed = true
	end

	local unit = target:GetEffectiveScale() or 1
	local slot = Rect(target, unit)
	local screen = { left = 0, bottom = 0, right = (UIParent:GetWidth() or 1280) * (UIParent:GetEffectiveScale() or 1) / unit,
		top = (UIParent:GetHeight() or 768) * (UIParent:GetEffectiveScale() or 1) / unit }
	local blocks = {}
	for _, frame in ipairs(how.blocks or {}) do
		if frame ~= target and frame:IsVisible() then
			local box = Rect(frame, unit)
			if box then
				table.insert(blocks, box)
			end
		end
	end
	local inside = how.inside and Rect(how.inside, unit) or nil

	-- (The lifted action: In Hand and From Here.)
	local lifted = mark.lifted
	local liftBox
	lifted:Hide()
	lifted.glide:Stop()
	if (kind == "hand" or kind == "from") and how.lift ~= false and slot
		and (how.action and UI.ShowIcon(lifted.icon, how.action) ~= false or how.game and UI.ShowGameIcon(lifted.icon, how.game)) then
		local big = size * LIFT
		local x, y = (slot.left + slot.right) / 2, (slot.bottom + slot.top) / 2
		local inward = x > screen.right / 2 and -1 or 1
		local spots, liftBlocks = LiftSpots(x, y, size, inward), blocks
		if inside then
			-- (A button of the row off the bar: its panel has no room beside it, so the action rests
			-- just above the panel, over its own button, clear of the panel.)
			spots = { { x, inside.top + GAP + big / 2 } }
			liftBlocks = { unpack(blocks) }
			table.insert(liftBlocks, inside)
		end
		for _, spot in ipairs(spots) do
			local box = { left = spot[1] - big / 2, right = spot[1] + big / 2, bottom = spot[2] - big / 2, top = spot[2] + big / 2 }
			if Clear(box, liftBlocks, screen) and not Touch(box, slot, 0) then
				liftBox = box
				break
			end
		end
		if liftBox then
			lifted:SetSize(big, big)
			lifted:ClearAllPoints()
			local dx, dy = (liftBox.left + liftBox.right) / 2 - x, (liftBox.bottom + liftBox.top) / 2 - y
			lifted:SetPoint("CENTER", mark, "CENTER", dx, dy)
			lifted.round:SetShown(shape == "circle")
			if shape == "circle" then
				lifted.icon:SetTexCoord(0, 1, 0, 1)
			else
				UI.IconEdge(lifted.icon)
			end
			lifted.glow:SetShown(UI.HasArt(art.glow))
			if lifted.glow:IsShown() then
				lifted.glow:SetAtlas(art.glow)
				lifted.glow:SetSize(big * GLOW, big * GLOW)
			end
			lifted.shadow:SetShown(UI.HasArt(art.shadow))
			if lifted.shadow:IsShown() then
				lifted.shadow:SetAtlas(art.shadow)
				lifted.shadow:SetSize(big * SHADOW, big * SHADOW)
			end
			lifted:Show()
			-- (Out of its slot in 100 ms, the first time it shows for this slot.)
			if UI.Lively() and was ~= target then
				lifted.glide.jump:SetOffset(-dx, -dy)
				lifted.glide.move:SetOffset(dx, dy)
				lifted.glide:Play()
			end
		end
	end
	mark.liftBox = liftBox

	-- (The tag: where it touches nothing.)
	local tag = mark.tag
	local text = how.text
	tag:SetShown(text ~= nil)
	if text and slot then
		tag.text:SetText(text)
		tag.text:SetTextColor(colour[1], colour[2], colour[3], 1)
		local width, height = math.floor((tag.text:GetStringWidth() or 60) + 16), tag:GetHeight() or 20
		tag:SetWidth(width)
		local ring = size * (gold and ringArt and RING or 1)
		local x, y = (slot.left + slot.right) / 2, (slot.bottom + slot.top) / 2
		local outward = x > screen.right / 2 and 1 or -1
		if inside then
			outward = 1
		end
		local half = ring / 2
		local spots = {
			{ x - width / 2, y + half + GAP }, -- above
			{ outward > 0 and x or x - width, y + half + GAP }, -- above, leaning outward
			{ outward > 0 and x + half + GAP or x - half - GAP - width, y - height / 2 }, -- outer side
			{ x - width / 2, y - half - GAP - height }, -- below
		}
		local tagBlocks = {}
		for _, block in ipairs(blocks) do
			table.insert(tagBlocks, block)
		end
		if liftBox then
			table.insert(tagBlocks, liftBox)
		end
		local pick
		for _, spot in ipairs(spots) do
			local box = { left = spot[1], bottom = spot[2], right = spot[1] + width, top = spot[2] + height }
			if Clear(box, tagBlocks, screen, inside) then
				pick = spot
				break
			end
		end
		pick = pick or spots[1]
		mark.tagPlace = pick
		tag:ClearAllPoints()
		tag:SetPoint("BOTTOMLEFT", mark, "BOTTOMLEFT", pick[1] - slot.left, pick[2] - slot.bottom)
	end
end

function Mark.Hide()
	if not mark then
		return
	end
	mark.target = nil
	mark.flashGroup:Stop()
	mark.lifted.glide:Stop()
	mark:Hide()
	mark:SetParent(ns.Layer)
end

function Mark.Frame()
	return mark
end
