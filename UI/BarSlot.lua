-- One slot of the on-screen bar, drawn and animated the way Forever draws its own crossbar
-- buttons. A slot only shows: presses go through Press.lua's secure buttons, so nothing here is
-- protected, and nothing here joins the game's own button lists (its event frames and its
-- spell alert manager), so nothing here can taint a cast.
--
-- Read from Forever 1.60.1's files (the numbers and the art, not the code):
--   blizzard_gamepadactionbars/actionbarbutton.lua and .xml: the round and square looks: the
--     icon cut by CircleMask / SquareMask 3 in from the edge, the empty slot's art (the pad's
--     own glyph, no square behind a round slot), the border normal and pressed, the border
--     selected for an action that is on, the round cooldown swipe, the cast and channel art
--     and how far each reaches, the interrupt and area-target looks, the range dot.
--   blizzard_gamepadactionbars/actionbarstyles.lua: a pressed slot is 4 smaller and 2 lower
--     for as long as the button is down; the button's prompt, 15 x 15, at the top right.
--   blizzard_actionbar/mainline/actionbuttontemplate.xml: the three cooldowns (the cooldown: a
--     dark swipe, no edge; loss of control: a red swipe with its own edge; charges: an edge
--     only), the attack flash, the equipped border.
--   blizzard_actionbar/shared/actionbutton.lua: when each shows. A cooldown (the global one
--     too), charges, loss of control, the count, grey when it can't be used and blue without
--     the mana, the selected border while the action is on or queued, the flash every 0.4 s
--     while attacking, green round an equipped item, the fill that crosses the slot over a
--     cast's time (a channel's the other way) with its burst at the end, the red look when a
--     cast is interrupted, the turning highlight while a spell waits for its place.
--   blizzard_actionbar/shared/actionbuttonspellalerts.xml: the glow of a spell that has lit up.
--
-- Game values that are hidden in restricted fights ("secret") can't be read here; the game's
-- duration objects carry a cooldown to the swipe without FamiliarPad reading it.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. A widget maker: the scripts it sets run on frames under ns.Layer.)
ns.Part("BarSlot")
local UI = ns.UI

local Slot = {}
UI.Slot = Slot

local SQUARE = { up = true, down = true, dleft = true, dright = true }
Slot.SQUARE = SQUARE
local ROUND_SWIPE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local FLASH_TIME = 0.4 -- (ATTACK_BUTTON_FLASH_TIME)

-- Per shape: the art's key, the masks, and how far the cast art reaches past (or inside) the
-- slot, resting and held (the game's "collapsed" and "expanded").
local SHAPES = {
	square = {
		key = "squareslot", mask = "SquareMask", equipped = "UI-HUD-ActionBar-IconFrame-Border",
		fillMask = "UI-HUD-ActionBar-IconFrame-Mask", interruptMask = "gamepad-actionbar-squareslot-interrupt_mask",
		interruptIn = 1, interruptOut = 4,
		cast = { rest = { glow = -4, fill = -4, mask = 10, burst = 11 }, held = { glow = -6, fill = -6, mask = 10, burst = 17 } },
	},
	circle = {
		key = "circleslot", mask = "CircleMask", equipped = "gamepad-actionbar-circleslot-iconframe-border",
		fillMask = "CircleMask", interruptMask = "gamepad-actionbar-circleslot-interrupt-mask",
		interruptIn = 3, interruptOut = 3,
		cast = { rest = { glow = -6, fill = -6, mask = -6, burst = 2 }, held = { glow = -8, fill = -8, mask = -6, burst = 3 } },
	},
}

local function Art(shape, part)
	return "gamepad-actionbar-" .. shape.key .. "-" .. part
end

-- The empty slot's art per controller: round letters by the name the controller gives the spot
-- (A on Xbox is at the bottom, on a Switch it's at the right), PlayStation's shapes
-- (actionbarbutton.lua, the icon sets' empty slot textures).
local LETTER = { A = "a", B = "b", X = "x", Y = "y" }
local PS = { bottom = "cross", right = "circle", left = "square", top = "triangle" }
local DPAD = { up = "dpadup", down = "dpaddown", dleft = "dpadleft", dright = "dpadright" }
-- The keyboard action bar's empty slot (Forever's atlas list, AtlasInfo.lua, file 7948328's sheet): every
-- slot of a group with its button's picture in the corner (Classic), the same for every button.
Slot.KEYBOARD_SLOT = "UI-HUD-ActionBar-IconFrame-Slot"

function Slot.ArtAtlas(spot, deviceType)
	deviceType = deviceType or ns.DeviceType()
	if SQUARE[spot] then
		return "gamepad-actionbar-squareslot-generic-" .. DPAD[spot] .. "-normal"
	end
	if deviceType == "ps" then
		return "gamepad-actionbar-circleslot-ps-" .. PS[spot] .. "-normal"
	end
	local letter = LETTER[ns.SpotName(spot, deviceType)] or LETTER[ns.SpotName(spot, "xbox")]
	return "gamepad-actionbar-circleslot-xbox-" .. letter .. "-normal"
end

local function Mask(frame, atlas)
	local mask = frame:CreateMaskTexture()
	mask:SetAtlas(atlas, false, nil, nil, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	return mask
end

local function Inset(region, to, by)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", to, "TOPLEFT", by, -by)
	region:SetPoint("BOTTOMRIGHT", to, "BOTTOMRIGHT", -by, by)
end

-- (A child frame drawn with its parent, as the game's own are: the border stays on top.)
local function Child(kind, parent, template)
	local frame = CreateFrame(kind, nil, parent, template)
	if frame.SetUsingParentLevel then
		frame:SetUsingParentLevel(true)
	end
	return frame
end

local function Cooldown(slot, inset)
	local cooldown = Child("Cooldown", slot, "CooldownFrameTemplate")
	Inset(cooldown, slot, inset)
	if not slot.square and cooldown.SetSwipeTexture then
		cooldown:SetSwipeTexture(ROUND_SWIPE)
	end
	return cooldown
end

local function Step(group, kind, target, order, duration)
	local step = group:CreateAnimation(kind)
	step:SetTarget(target)
	step:SetOrder(order)
	step:SetDuration(duration)
	return step
end

-- The cast look: a glow inside the slot and a fill that crosses it over the cast's time; when
-- the cast lands (or the fill has run out) a ring bursts outward, and then it all goes.
local function MakeCast(slot)
	local shape = slot.shape
	local cast = Child("Frame", slot)
	cast:SetAllPoints()
	cast:Hide()
	cast.glow = cast:CreateTexture(nil, "ARTWORK")
	cast.glow:SetPoint("CENTER")
	cast.fill = cast:CreateTexture(nil, "ARTWORK", nil, 1)
	cast.fill:SetBlendMode("ADD")
	cast.fillMask = Mask(cast, shape.fillMask)
	cast.fillMask:SetPoint("CENTER")
	cast.fill:AddMaskTexture(cast.fillMask)
	cast.sweep = cast:CreateAnimationGroup()
	cast.move = Step(cast.sweep, "Translation", cast.fill, 1, 1)
	cast.move:SetEndDelay(0.5)
	for _, texture in ipairs({ cast.fill, cast.glow }) do
		local fade = Step(cast.sweep, "Alpha", texture, 2, 0.25)
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0)
		fade:SetSmoothing("OUT")
	end
	local burst = Child("Frame", cast)
	burst:SetAllPoints()
	burst:Hide()
	burst.ring = burst:CreateTexture(nil, "ARTWORK", nil, 2)
	burst.ring:SetBlendMode("ADD")
	burst.ring:SetPoint("CENTER")
	burst.mask = Mask(burst, Art(shape, "castend-mask"))
	burst.mask:SetPoint("CENTER")
	burst.ring:AddMaskTexture(burst.mask)
	burst.grow = burst:CreateAnimationGroup()
	local grow = Step(burst.grow, "Scale", burst.ring, 1, 0.5)
	grow:SetScaleFrom(0, 0)
	grow:SetScaleTo(5, 5)
	grow:SetSmoothing("OUT")
	function cast.Burst()
		burst:Show()
		burst.grow:Play()
	end
	cast.sweep:SetScript("OnFinished", cast.Burst)
	burst.grow:SetScript("OnFinished", function() Slot.CastEnd(slot) end)
	slot.cast, slot.burst = cast, burst
end

-- The interrupted look: the red slot for a second, and a highlight that drops through it.
local function MakeInterrupt(slot)
	local shape = slot.shape
	local stop = Child("Frame", slot)
	stop:SetAllPoints()
	stop:Hide()
	stop.base = stop:CreateTexture(nil, "ARTWORK", nil, 3)
	stop.base:SetAtlas(Art(shape, "interrupt"))
	Inset(stop.base, stop, shape.interruptIn)
	stop.light = stop:CreateTexture(nil, "ARTWORK", nil, 4)
	stop.light:SetAtlas("gamepad-actionbar-interrupt-overlayglow")
	stop.light:SetBlendMode("ADD")
	stop.mask = Mask(stop, shape.interruptMask)
	Inset(stop.mask, stop, -shape.interruptOut)
	stop.light:AddMaskTexture(stop.mask)
	stop.fade = stop:CreateAnimationGroup()
	local fade = Step(stop.fade, "Alpha", stop.base, 1, 0.25)
	fade:SetStartDelay(1)
	fade:SetFromAlpha(1)
	fade:SetToAlpha(0)
	fade:SetSmoothing("OUT")
	stop.fade:SetScript("OnFinished", function() stop:Hide() end)
	stop.drop = stop:CreateAnimationGroup()
	stop.fall = Step(stop.drop, "Translation", stop.light, 1, 0.5)
	slot.interrupt = stop
end

-- The area-target look: the slot's own targeting art with a highlight turning round it while
-- the spell waits for its place on the ground.
local function MakeReticle(slot)
	local shape = slot.shape
	local reticle = Child("Frame", slot)
	reticle:SetAllPoints()
	reticle:Hide()
	reticle.base = reticle:CreateTexture(nil, "OVERLAY", nil, 2)
	reticle.base:SetAtlas(Art(shape, "aoetarget"))
	reticle.base:SetAllPoints()
	reticle.light = reticle:CreateTexture(nil, "OVERLAY", nil, 3)
	reticle.light:SetAtlas("gamepad-actionbar-targeting-overlayglow")
	reticle.light:SetBlendMode("ADD")
	reticle.light:SetAlpha(0.8)
	Inset(reticle.light, reticle, -7)
	reticle.mask = Mask(reticle, Art(shape, "aoetarget-mask"))
	Inset(reticle.mask, reticle, -5)
	reticle.light:AddMaskTexture(reticle.mask)
	reticle.turn = reticle:CreateAnimationGroup()
	reticle.turn:SetLooping("REPEAT")
	local turn = Step(reticle.turn, "Rotation", reticle.light, 1, 5)
	turn:SetDegrees(360)
	turn:SetOrigin("CENTER", 0, 0)
	slot.reticle = reticle
end

-- A spell that has lit up (the game's proc alert): its flare (150 on a slot of 45), then its
-- loop, 1.4 times the slot.
local function MakeAlert(slot)
	local alert = CreateFrame("Frame", nil, slot)
	UI.Name(alert, "bar.alert", "overhang")
	alert:SetPoint("CENTER")
	alert:Hide()
	alert.start = alert:CreateTexture(nil, "ARTWORK")
	alert.start:SetAtlas("UI-HUD-ActionBar-Proc-Start-Flipbook")
	alert.start:SetPoint("CENTER")
	alert.loop = alert:CreateTexture(nil, "ARTWORK")
	alert.loop:SetAtlas("UI-HUD-ActionBar-Proc-Loop-Flipbook")
	alert.loop:SetAllPoints()
	alert.loop:SetAlpha(0)
	local function Flip(group, texture, duration)
		local flip = Step(group, "FlipBook", texture, 1, duration)
		flip:SetFlipBookRows(6)
		flip:SetFlipBookColumns(5)
		flip:SetFlipBookFrames(30)
		flip:SetFlipBookFrameWidth(0)
		flip:SetFlipBookFrameHeight(0)
	end
	alert.looping = alert:CreateAnimationGroup()
	alert.looping:SetLooping("REPEAT")
	Flip(alert.looping, alert.loop, 1)
	alert.starting = alert:CreateAnimationGroup()
	Flip(alert.starting, alert.start, 0.7)
	alert.starting:SetScript("OnFinished", function()
		alert.start:SetAlpha(0)
		alert.loop:SetAlpha(1)
		alert.looping:Play()
	end)
	slot.alert = alert
	return alert
end

-- The Hold's mark: a part of the slot's size (about 14 on a slot of 30, readable at 3440 x 1440 at
-- 0.64), its middle a little inside the slot's top left corner, so it sits on the slot's edge.
local HOLD_MARK, HOLD_IN = 0.46, 0.14
local function PlaceHoldMark(slot, size)
	local mark = math.floor(size * HOLD_MARK + 0.5)
	local at = size * HOLD_IN
	for _, part in ipairs({ slot.holdBack, slot.holdIcon, slot.holdMark }) do
		part:ClearAllPoints()
		part:SetPoint("CENTER", slot, "TOPLEFT", at, -at)
		part:SetSize(mark, mark)
	end
	-- (The picture inside the edge, as the slot's own icon is: 3 in from 30.)
	local inside = math.max(1, math.floor(mark * 0.1 + 0.5))
	slot.holdMask:ClearAllPoints()
	slot.holdMask:SetPoint("TOPLEFT", slot.holdMark, "TOPLEFT", inside, -inside)
	slot.holdMask:SetPoint("BOTTOMRIGHT", slot.holdMark, "BOTTOMRIGHT", -inside, inside)
end

-- What the Hold's mark shows: the Hold's picture (hold: its action), only the edge round a dark
-- middle for one with no picture (a command; true: a Hold, which one not said), or nothing (nil).
function Slot.HoldMark(slot, hold)
	slot.holdAction = type(hold) == "table" and hold or nil
	local pictured = slot.holdAction ~= nil and UI.ShowIcon(slot.holdIcon, slot.holdAction) or false
	local on = hold ~= nil and hold ~= false
	slot.holdMark:SetShown(on)
	slot.holdBack:SetShown(on)
	slot.holdIcon:SetShown(on and pictured)
	Slot.HoldUsable(slot)
end

-- The hold timer (UI/HoldTimer.lua): while a button with a Hold is held, a ring fills round its
-- slot over the Hold Time, full exactly when letting go would do the Hold (it follows the press
-- clock's own counts, Core/Press.lua). Then it glows, and the Hold's picture takes the slot's
-- middle until the button is let go. Only drawing: nothing here touches a binding, so it shows in
-- a fight too. The ring is FamiliarPad's own (Media/Ring/HoldRing.tga, filled as a radial progress bar as the
-- game's swing timer fills it), tinted the game's press-and-hold orange, over the game's own dark track and with its
-- casting-complete glow (gamepadpressandhold.blp, file 8525024; the glow, file 6227336).
local HOLD_REACH = 1.62 -- the ring's picture to the slot: its ring sits just outside the slot's edge
local HOLD_RING = "Interface\\AddOns\\FamiliarPad\\Media\\Ring\\HoldRing"
local HOLD_COLOR = { 1, 0.73, 0.42 }
local function MakeHoldTimer(slot)
	local timer = CreateFrame("Frame", nil, slot)
	timer:SetFrameLevel((slot:GetFrameLevel() or 1) + 6)
	timer:SetPoint("CENTER", slot, "CENTER")
	local size = (slot.sized or 30) * HOLD_REACH
	timer:SetSize(size, size)
	timer.track = timer:CreateTexture(nil, "BACKGROUND")
	timer.track:SetAtlas("gamepad-press&hold-loadbar-bg")
	timer.track:SetAllPoints()
	-- (The fill: the cast ring's sweep, a radial progress bar from the top, clockwise, as the game's
	-- swing timer draws it; UI/CastRing.lua NewSweep. A cooldown's swipe drew the wrong side in game.)
	timer.fill = UI.CastRing.NewSweep(timer, 1, true)
	-- (The game's swing timer's two moving parts, gamepadreticle.xml 6429359 l.16-31 and its
	-- FullCircleAnim: a soft glow that grows in as the ring fills, and the bright spinner tip riding
	-- the ring's front edge, turning clockwise once over the whole fill. Both on the same 78x78
	-- canvas as the ring. The author, 11 Dec 4:48 PM: "missing an extra sparkle".)
	timer.grow = timer:CreateTexture(nil, "BACKGROUND", nil, 1)
	timer.grow:SetAtlas("gamepad-press&hold-loadbar-glw-bg")
	timer.grow:SetAllPoints()
	timer.grow:SetAlpha(0)
	timer.top = CreateFrame("Frame", nil, timer)
	timer.top:SetAllPoints()
	timer.top:SetFrameLevel(timer:GetFrameLevel() + 3) -- (over the fill, a frame of its own)
	timer.tip = timer.top:CreateTexture(nil, "OVERLAY")
	timer.tip:SetAtlas("gamepad-press&hold-spinnertip")
	timer.tip:SetAllPoints()
	timer.full = timer:CreateTexture(nil, "ARTWORK")
	timer.full:SetTexture(HOLD_RING)
	timer.full:SetVertexColor(HOLD_COLOR[1], HOLD_COLOR[2], HOLD_COLOR[3], 1)
	timer.full:SetAllPoints()
	timer.glow = timer:CreateTexture(nil, "OVERLAY")
	timer.glow:SetAtlas("gamepad-hud-actionbar-casting-complete-glow")
	timer.glow:SetBlendMode("ADD")
	timer.glow:SetAllPoints()
	-- (The Hold's picture in the slot's middle once the hold is full, over the slot's own.)
	timer.face = slot:CreateTexture(nil, "BACKGROUND", nil, 3)
	timer.face:SetAllPoints(slot.icon)
	timer.face:AddMaskTexture(slot.mask)
	timer.face:Hide()
	timer:Hide()
	slot.holdTimer = timer
	return timer
end
-- progress: 0 to 1, nil to take the timer away; ready: letting go does the Hold now.
function Slot.HoldTimer(slot, progress, ready)
	local timer = slot.holdTimer
	if progress == nil then
		if timer then
			timer:Hide()
			timer.face:Hide()
		end
		return
	end
	timer = timer or MakeHoldTimer(slot)
	timer:Show()
	timer.full:SetShown(ready == true)
	timer.glow:SetShown(ready == true)
	timer.tip:SetShown(not ready)
	if ready then
		timer.fill:Hide()
	else
		UI.CastRing.Sweep(timer.fill, progress, HOLD_COLOR)
		-- (The tip starts at the top, as the fill does, and turns clockwise with its front edge.)
		timer.tip:SetRotation(-progress * 2 * math.pi)
	end
	timer.grow:SetAlpha(ready and 1 or progress)
	local hold = ready and slot.holdAction
	timer.face:SetShown(hold and UI.ShowIcon(timer.face, hold) or false)
end

-- A slot for a spot (round for the face buttons, square for the D-pad; square can be forced).
function Slot.Make(parent, spot, square)
	if square == nil then
		square = SQUARE[spot] == true
	end
	local shape = square and SHAPES.square or SHAPES.circle
	local slot = CreateFrame("Frame", nil, parent)
	UI.Name(slot, "bar.slot")
	slot.spot, slot.square, slot.shape, slot.state = spot, square, shape, "rest"
	slot.shadow = slot:CreateTexture(nil, "BACKGROUND", nil, -3)
	slot.shadow:SetAtlas(Art(shape, "dropshadow"))
	slot.focus = slot:CreateTexture(nil, "BACKGROUND", nil, -3)
	slot.focus:SetAtlas(square and "gamepad-actionbar-focus-bg-square" or "gamepad-actionbar-focus-bg-circ")
	slot.focus:Hide()
	-- (The empty slot: the pad's own glyph for the spot. No square behind a round slot.)
	slot.art = slot:CreateTexture(nil, "BACKGROUND", nil, -1)
	slot.art:SetAllPoints()
	slot.mask = Mask(slot, shape.mask)
	Inset(slot.mask, slot, 3)
	-- (Behind the game's own face icons, which are see-through: black, as the game's.)
	slot.backdrop = slot:CreateTexture(nil, "BACKGROUND", nil, 0)
	slot.backdrop:SetAllPoints()
	slot.backdrop:SetColorTexture(0, 0, 0, 1)
	slot.backdrop:AddMaskTexture(slot.mask)
	slot.backdrop:Hide()
	slot.icon = slot:CreateTexture(nil, "BACKGROUND", nil, 1)
	slot.icon:SetAllPoints()
	slot.icon:AddMaskTexture(slot.mask)
	-- (The game's mark over some override bar icons: a party member's frame, the focus.)
	slot.overlay = slot:CreateTexture(nil, "BACKGROUND", nil, 2)
	slot.overlay:SetAllPoints()
	slot.overlay:AddMaskTexture(slot.mask)
	slot.overlay:Hide()
	slot.flash = slot:CreateTexture(nil, "ARTWORK", nil, 1)
	slot.flash:SetAtlas("UI-HUD-ActionBar-IconFrame-Flash")
	slot.flash:SetAllPoints()
	slot.flash:AddMaskTexture(slot.mask)
	slot.flash:Hide()

	slot.cooldown = Cooldown(slot, 3)
	slot.cooldown:SetDrawEdge(false)
	slot.cooldown:SetDrawBling(false)
	slot.cooldown:SetSwipeColor(0, 0, 0, 0.64)
	slot.locCooldown = Cooldown(slot, 3)
	slot.locCooldown:SetDrawBling(false)
	slot.locCooldown:SetHideCountdownNumbers(true)
	slot.locCooldown:SetSwipeColor(0.17, 0, 0, 0.64)
	slot.locCooldown:SetEdgeTexture("Interface\\Cooldown\\UI-HUD-ActionBar-LoC")
	slot.chargeCooldown = Cooldown(slot, 2)
	slot.chargeCooldown:SetDrawSwipe(false)
	slot.chargeCooldown:SetHideCountdownNumbers(true)

	MakeCast(slot)
	MakeInterrupt(slot)
	MakeReticle(slot)

	slot.equipped = slot:CreateTexture(nil, "OVERLAY", nil, 0)
	slot.equipped:SetAtlas(shape.equipped)
	slot.equipped:SetAllPoints()
	slot.equipped:SetVertexColor(0, 1, 0, 0.5)
	slot.equipped:Hide()
	slot.border = slot:CreateTexture(nil, "OVERLAY", nil, 1)
	slot.border:SetAtlas(Art(shape, "border-normal"))
	slot.border:SetAllPoints()
	slot.checked = slot:CreateTexture(nil, "OVERLAY", nil, 2)
	slot.checked:SetAtlas(Art(shape, "border-selected"))
	slot.checked:SetBlendMode("ADD")
	slot.checked:SetAllPoints()
	slot.checked:Hide()

	-- (Words and marks sit above the cooldowns, as the game's own count does.)
	local over = CreateFrame("Frame", nil, slot)
	over:SetAllPoints()
	over:SetFrameLevel((slot:GetFrameLevel() or 1) + 5)
	slot.over = over
	slot.count = UI.Text(over, "NumberFontNormalSmall")
	slot.count:SetPoint("BOTTOMRIGHT", -2, 2)
	slot.label = UI.Text(over, "GameFontHighlightSmall")
	slot.label:SetPoint("LEFT", 2, 0)
	slot.label:SetPoint("RIGHT", -2, 0)
	slot.label:SetJustifyH("CENTER")
	slot.label:SetWordWrap(false)
	-- (The range dot: grey in range, red out of it, hidden for an action with no range.)
	slot.range = UI.Text(over, "NumberFontNormalSmallGray")
	slot.range:SetText(RANGE_INDICATOR or "●")
	slot.range:SetPoint("CENTER", 10, 10)
	slot.range:Hide()
	-- (A button with a Hold acts on release: the Hold's own picture sits on its corner, small and
	-- round in the game's round slot edge, so the bar says what holding it does. The author, 11 Dec: an
	-- empty ring there said nothing. Its size follows the slot's, Slot.Size.)
	slot.holdMask = Mask(over, "CircleMask")
	slot.holdBack = over:CreateTexture(nil, "OVERLAY", nil, 2)
	slot.holdBack:SetColorTexture(0, 0, 0, 1)
	slot.holdBack:AddMaskTexture(slot.holdMask)
	slot.holdIcon = over:CreateTexture(nil, "OVERLAY", nil, 3)
	slot.holdIcon:AddMaskTexture(slot.holdMask)
	slot.holdMark = over:CreateTexture(nil, "OVERLAY", nil, 4)
	slot.holdMark:SetAtlas("gamepad-actionbar-circleslot-border-normal")
	for _, part in ipairs({ slot.holdBack, slot.holdIcon, slot.holdMark }) do
		part:Hide()
	end
	-- (The button's own picture at the top right, shown on the bar that is held.)
	slot.prompt = UI.Glyph(over, 15)
	UI.Name(slot.prompt, "bar.prompt", "overhang")
	slot.prompt:SetPoint("TOPRIGHT", slot, "TOPRIGHT", square and -1 or 0, square and -1 or -3)
	slot.prompt:Hide()
	Slot.Device(slot)
	return slot
end

-- The controller's pictures on a slot.
function Slot.Device(slot, deviceType)
	slot.device = deviceType
	if slot.keyboard then
		slot.art:SetAtlas(Slot.KEYBOARD_SLOT)
		slot.art:Show()
		if slot.spot then
			slot.prompt:Set(slot.spot, slot.promptState, deviceType)
		end
	elseif slot.spot and (SQUARE[slot.spot] or PS[slot.spot]) then
		slot.art:SetAtlas(Slot.ArtAtlas(slot.spot, deviceType))
		slot.prompt:Set(slot.spot, slot.promptState, deviceType)
	elseif slot.spot then
		-- (L1, R1, L3, R3 as slots: no empty-slot art in the game, so the prompt only; the bar writes the
		-- button's name in an empty one.)
		slot.art:SetTexture(nil)
		slot.prompt:Set(slot.spot, slot.promptState, deviceType)
	end
end

-- The size and the state ("rest" or "held": how far the cast art reaches).
function Slot.Size(slot, size, state)
	slot.state = state or slot.state
	if slot.sized == size and slot.sizedState == slot.state then
		return
	end
	slot.sized, slot.sizedState = size, slot.state
	slot:SetSize(size, size)
	PlaceHoldMark(slot, size)
	if slot.holdTimer then
		slot.holdTimer:SetSize(size * HOLD_REACH, size * HOLD_REACH)
	end
	local reach = slot.shape.cast[slot.state] or slot.shape.cast.rest
	local cast, burst = slot.cast, slot.burst
	cast.glow:SetSize(size + reach.glow, size + reach.glow)
	cast.fill:SetSize(size + reach.fill, size + reach.fill)
	cast.fillMask:SetSize(size + reach.mask, size + reach.mask)
	burst.mask:SetSize(size + reach.burst, size + reach.burst)
	if slot.casting then
		Slot.PlaceFill(slot)
	end
	local stop = slot.interrupt
	stop.light:ClearAllPoints()
	stop.light:SetPoint("CENTER", stop, "CENTER", 0, size)
	stop.light:SetSize(size * 2, size * 2)
	stop.fall:SetOffset(0, -(size * 2.5))
	if slot.alert then
		slot.alert:SetSize(size * 1.4, size * 1.4)
		slot.alert.start:SetSize(size * 150 / 45, size * 150 / 45)
	end
end

-- What the slot draws its numbers from: a crossbar slot, a spell or an item.
local function Source(action)
	if not action then
		return nil
	elseif action.kind == "action" then
		return "action", action.slot
	elseif action.kind == "spell" and action.id then
		return "spell", action.id
	elseif (action.kind == "item" or action.kind == "toy") and action.id then
		return "item", action.id
	end
end

local function Plain(value)
	if ns.Secret(value) then
		return nil
	end
	return value
end

-- The game's calls, by what the slot holds. Looked up at each call (a stand-in can change them).
local CALLS = {
	action = {
		space = "C_ActionBar", cooldown = "GetActionCooldown", charges = "GetActionCharges",
		loc = "GetActionLossOfControlCooldownInfo", duration = "GetActionCooldownDuration",
		chargeDuration = "GetActionChargeDuration", locDuration = "GetActionLossOfControlCooldownDuration",
		count = "GetActionDisplayCount", current = "IsCurrentAction", autoRepeat = "IsAutoRepeatAction",
		attack = "IsAttackAction", equipped = "IsEquippedAction",
	},
	spell = {
		space = "C_Spell", cooldown = "GetSpellCooldown", charges = "GetSpellCharges",
		loc = "GetSpellLossOfControlCooldownInfo", duration = "GetSpellCooldownDuration",
		chargeDuration = "GetSpellChargeDuration", locDuration = "GetSpellLossOfControlCooldownDuration",
		count = "GetSpellDisplayCount", current = "IsCurrentSpell", autoRepeat = "IsAutoRepeatSpell",
		attack = "IsAutoAttackSpell",
	},
	item = { space = "C_Item", current = "IsCurrentItem", equipped = "IsEquippedItem" },
}
local function Call(kind, name, ...)
	local calls = CALLS[kind]
	local space = calls and calls[name] and _G[calls.space]
	local fn = space and space[calls[name]]
	if fn then
		return fn(...)
	end
end

-- Cooldowns ------------------------------------------------------------------------------------

-- A cooldown on its frame: from the game's duration object where there is one (the way a
-- cooldown the game hides can still be shown), else from its numbers where they can be read.
local durationRefused = false
local function SetCooldown(cooldown, show, object, start, duration, modRate)
	if not show then
		cooldown:Clear()
		return
	end
	if object ~= nil and cooldown.SetCooldownFromDurationObject and not durationRefused then
		local ok, err = pcall(cooldown.SetCooldownFromDurationObject, cooldown, object, true)
		if ok then
			return
		end
		-- (Unseen in the game until 9 Dec: if the game refuses it, say so once and use the numbers.)
		durationRefused = true
		ns.Log("error", "cooldown from a duration object: %s", tostring(err))
	end
	start, duration, modRate = Plain(start), Plain(duration), Plain(modRate)
	if start and duration then
		cooldown:SetCooldown(start, duration, modRate or 1)
	else
		cooldown:Clear()
	end
end

-- Whether the global cooldown's swipe shows (Forever's does); UI/Bar.lua sets it from the setting.
Slot.showGlobal = true

function Slot.Cooldown(slot)
	local kind, id = slot.kind, slot.id
	local normal, charge, loc = slot.cooldown, slot.chargeCooldown, slot.locCooldown
	if kind == "action" or kind == "spell" then
		local info = Call(kind, "cooldown", id)
		local chargeInfo = Call(kind, "charges", id)
		local locInfo = Call(kind, "loc", id)
		info = type(info) == "table" and info or nil
		chargeInfo = type(chargeInfo) == "table" and chargeInfo or nil
		locInfo = type(locInfo) == "table" and locInfo or nil
		local replaced = locInfo ~= nil and Plain(locInfo.shouldReplaceNormalCooldown) == true
		local globalOnly = info ~= nil and Plain(info.isOnGCD) == true and not Slot.showGlobal
		SetCooldown(loc, locInfo ~= nil and Plain(locInfo.isActive) == true, Call(kind, "locDuration", id),
			locInfo and locInfo.startTime, locInfo and locInfo.duration, locInfo and locInfo.modRate)
		SetCooldown(charge, not replaced and chargeInfo ~= nil and Plain(chargeInfo.isActive) == true,
			Call(kind, "chargeDuration", id), chargeInfo and chargeInfo.cooldownStartTime,
			chargeInfo and chargeInfo.cooldownDuration, chargeInfo and chargeInfo.chargeModRate)
		SetCooldown(normal, not replaced and not globalOnly and info ~= nil and Plain(info.isActive) == true,
			Call(kind, "duration", id, not Slot.showGlobal), info and info.startTime, info and info.duration,
			info and info.modRate)
	elseif kind == "item" and C_Container and C_Container.GetItemCooldown then
		local start, duration = C_Container.GetItemCooldown(id)
		start, duration = Plain(start), Plain(duration)
		SetCooldown(normal, start ~= nil and duration ~= nil and duration > 0, nil, start, duration)
		charge:Clear()
		loc:Clear()
	else
		normal:Clear()
		charge:Clear()
		loc:Clear()
	end
end

-- Use, range, count, state -----------------------------------------------------------------------

local function PromptState(slot)
	local state = (slot.unusable or slot.outOfRange) and "disabled" or "normal"
	if slot.promptState ~= state then
		slot.promptState = state
		slot.prompt:Set(slot.spot, state, slot.device)
	end
end

-- Grey when it can't be used, blue without the mana (the game's own colours). The game can
-- hand the answer over (ACTION_USABLE_CHANGED); else it is asked.
function Slot.Usable(slot, usable, noMana)
	local kind, id = slot.kind, slot.id
	if slot.mirrored then
		return
	end
	if not ns.Secret(usable) and usable == nil then
		usable, noMana = true, false
		if kind == "action" then
			usable, noMana = ns.API.IsUsableAction(id)
		elseif kind == "spell" and C_Spell and C_Spell.IsSpellUsable then
			usable, noMana = C_Spell.IsSpellUsable(id)
		elseif kind == "item" and C_Item and C_Item.IsUsableItem then
			usable, noMana = C_Item.IsUsableItem(id)
		end
	end
	if ns.Secret(usable) or ns.Secret(noMana) then
		usable, noMana = true, false
	end
	if usable then
		slot.icon:SetVertexColor(1, 1, 1)
	elseif noMana then
		slot.icon:SetVertexColor(0.5, 0.5, 1)
	else
		slot.icon:SetVertexColor(0.4, 0.4, 0.4)
	end
	slot.unusable = not usable
	PromptState(slot)
	Slot.HoldUsable(slot)
end

-- The Hold's picture on the corner takes the same colours as the slot's own (the author, 11 Dec 4:16 PM:
-- it never greyed): grey when it can't be used, blue without the mana, and, having no range dot
-- of its own, red out of range. Asked of the game for the Hold's own spell or item.
function Slot.HoldUsable(slot)
	local hold = slot.holdAction
	if not (hold and slot.holdIcon and slot.holdIcon:IsShown()) then
		return
	end
	local usable, noMana, inRange = true, false, nil
	if hold.kind == "spell" and hold.id and C_Spell then
		if C_Spell.IsSpellUsable then
			usable, noMana = C_Spell.IsSpellUsable(hold.id)
		end
		if C_Spell.IsSpellInRange and UnitExists("target") then
			inRange = C_Spell.IsSpellInRange(hold.id, "target")
		end
	elseif (hold.kind == "item" or hold.kind == "toy") and hold.id and C_Item and C_Item.IsUsableItem then
		usable, noMana = C_Item.IsUsableItem(hold.id)
	end
	if ns.Secret(usable) or ns.Secret(noMana) then
		usable, noMana = true, false
	end
	if ns.Secret(inRange) then
		inRange = nil
	end
	if not usable and noMana then
		slot.holdIcon:SetVertexColor(0.5, 0.5, 1)
	elseif not usable then
		slot.holdIcon:SetVertexColor(0.4, 0.4, 0.4)
	elseif inRange == false then
		slot.holdIcon:SetVertexColor(0.9, 0.2, 0.2)
	else
		slot.holdIcon:SetVertexColor(1, 1, 1)
	end
end

-- The range dot, as Forever's: grey in range, red out of it, none for an action without a
-- range. The icon keeps its colours. The game can hand the answer over
-- (ACTION_RANGE_CHECK_UPDATE); else it is asked.
function Slot.Range(slot, inRange, checks)
	local kind, id = slot.kind, slot.id
	if ns.Secret(checks) or ns.Secret(inRange) or slot.mirrored then
		checks, inRange = false, false
	elseif checks == nil then
		local answer
		if kind == "action" then
			answer = ns.API.IsActionInRange(id)
		elseif kind == "spell" and C_Spell and C_Spell.IsSpellInRange and UnitExists("target") then
			answer = C_Spell.IsSpellInRange(id, "target")
		end
		answer = Plain(answer)
		checks = answer ~= nil
		inRange = answer == true or answer == 1
	end
	slot.outOfRange = checks and not inRange or false
	slot.range:SetShown(checks and true or false)
	if checks then
		if inRange then
			slot.range:SetTextColor(0.6, 0.6, 0.6)
		else
			slot.range:SetTextColor(1, 0.13, 0.13)
		end
	end
	PromptState(slot)
	Slot.HoldUsable(slot) -- (the Hold's range: a range check runs as the target moves)
end

function Slot.Count(slot)
	local kind, id = slot.kind, slot.id
	local text = ""
	if kind == "action" or kind == "spell" then
		-- (The game's own words for the count: charges, uses, how many are in the bags. It may
		-- be hidden in a restricted fight; text is the one thing a hidden value may be given to.)
		text = Call(kind, "count", id)
		if not ns.Secret(text) and text == nil then
			text = ""
		end
	elseif kind == "item" and C_Item and C_Item.GetItemCount then
		local count = Plain(C_Item.GetItemCount(id))
		text = count and count > 1 and count or ""
	end
	slot.count:SetText(text)
end

-- Flashing slots: the red flash goes on and off every 0.4 s (the bar's OnUpdate calls Tick).
local flashing = {}
function Slot.Flashing()
	return next(flashing) ~= nil
end
function Slot.Tick(elapsed)
	for slot in pairs(flashing) do
		slot.flashLeft = slot.flashLeft - elapsed
		if slot.flashLeft <= 0 then
			slot.flashLeft = FLASH_TIME + math.max(slot.flashLeft, -FLASH_TIME)
			slot.flash:SetShown(not slot.flash:IsShown())
		end
	end
end
local function Flash(slot, on)
	if on and not flashing[slot] then
		flashing[slot] = true
		slot.flashLeft = 0
	elseif not on and flashing[slot] then
		flashing[slot] = nil
		slot.flash:Hide()
	end
end
Slot.Flash = Flash

-- On or queued: the selected border. Attacking or auto-repeating: the flash. Equipped: green.
function Slot.State(slot)
	local kind, id = slot.kind, slot.id
	if slot.mirrored then
		return
	end
	local current = Plain(Call(kind, "current", id)) == true
	local autoRepeat = Plain(Call(kind, "autoRepeat", id)) == true
	local attack = Plain(Call(kind, "attack", id)) == true
	slot.checked:SetShown(current or autoRepeat)
	Flash(slot, (attack and current) or autoRepeat)
	slot.equipped:SetShown(Plain(Call(kind, "equipped", id)) == true)
end

-- The spell a slot casts, for matching the game's cast events.
local function SpellOf(kind, id, action)
	if kind == "spell" then
		return id
	elseif kind == "item" then
		return C_Item and C_Item.GetItemSpell and select(2, C_Item.GetItemSpell(id)) or nil
	elseif kind == "action" then
		local what, value, subType = GetActionInfo(id)
		if what == "spell" or (what == "macro" and subType == "spell") then
			return value
		elseif what == "item" then
			return C_ActionBar and C_ActionBar.GetSpell and C_ActionBar.GetSpell(id) or nil
		end
	end
end

-- Casting ----------------------------------------------------------------------------------------

function Slot.PlaceFill(slot)
	local cast = slot.cast
	local width = slot.sized or slot:GetWidth() or 0
	local from = slot.casting == "channel" and width or -width
	cast.fill:ClearAllPoints()
	cast.fill:SetPoint("CENTER", cast, "CENTER", from, 0)
	cast.move:SetOffset(-from, 0)
end

-- Cast effects can be turned off (UI/Bar.lua sets it from the setting).
Slot.castEffects = true

-- The cast look goes, and the cooldown's swipe is back.
function Slot.CastEnd(slot)
	local cast, burst = slot.cast, slot.burst
	slot.casting = nil
	cast.sweep:Stop()
	burst.grow:Stop()
	burst:Hide()
	cast:Hide()
	slot.cooldown:SetSwipeColor(0, 0, 0, 0.64)
end

-- A cast or a channel begins: the fill crosses the slot over its time. (A channel fills from
-- the right; the cooldown's swipe hides while the fill shows, as the game's does.)
-- seconds: a sample's own length (Live Preview's sample cast); nil: the player's cast now.
function Slot.CastStart(slot, kind, seconds)
	if not Slot.castEffects then
		return
	end
	local key = slot.shape.key
	local channel = kind == "channel"
	if not seconds then
		local start, finish
		if channel then
			start, finish = select(4, UnitChannelInfo("player"))
		else
			start, finish = select(4, UnitCastingInfo("player"))
		end
		start, finish = Plain(start), Plain(finish)
		seconds = start and finish and (finish - start) / 1000 or 0
	end
	local cast, burst = slot.cast, slot.burst
	cast.sweep:Stop()
	burst.grow:Stop()
	burst:Hide()
	slot.interrupt:Hide()
	Slot.Reticle(slot, false)
	cast.glow:SetAtlas("gamepad-actionbar-" .. key .. (channel and "-channel" or "-casting"))
	cast.fill:SetAtlas(channel and "gamepad-hud-actionbar-channel-fill" or "gamepad-hud-actionbar-cast-fill")
	burst.ring:SetAtlas(channel and "gamepad-hud-actionbar-channel-complete-glow"
		or "gamepad-hud-actionbar-casting-complete-glow", true)
	burst.ring:SetScale(0.25)
	slot.casting = kind
	Slot.PlaceFill(slot)
	cast.move:SetDuration(math.max(seconds, 0))
	slot.cooldown:SetSwipeColor(0, 0, 0, 0)
	cast:Show()
	cast.sweep:Play()
end

-- The cast ends. kind: only a cast of that kind ("cast" or "channel"; nil: either).
-- landed: the ring bursts, if the fill was still crossing; else it all just goes.
function Slot.CastStop(slot, landed, kind)
	if not slot.casting or (kind and slot.casting ~= kind) then
		return
	end
	local cast = slot.cast
	if not landed then
		Slot.CastEnd(slot)
		return
	end
	-- (The cast is over, so a stop that follows changes nothing: the burst plays out.)
	slot.casting = nil
	if cast.sweep:IsPlaying() then
		cast.sweep:Stop()
		cast.Burst()
	end
end

function Slot.Interrupted(slot)
	if slot.cast:IsShown() then
		Slot.CastEnd(slot)
	end
	if not Slot.castEffects then
		return
	end
	local stop = slot.interrupt
	stop.fade:Stop()
	stop.drop:Stop()
	stop.base:SetAlpha(1)
	stop:Show()
	stop.fade:Play()
	stop.drop:Play()
end

function Slot.Reticle(slot, on)
	local reticle = slot.reticle
	on = on and Slot.castEffects
	if on and not reticle:IsShown() then
		slot.interrupt:Hide()
		reticle:Show()
		reticle.turn:Play()
	elseif not on and reticle:IsShown() then
		reticle.turn:Stop()
		reticle:Hide()
	end
end

-- A spell that has lit up: the game's glow, starting with its flare.
function Slot.Alert(slot, on)
	if on == (slot.alerting == true) then
		return
	end
	slot.alerting = on or nil
	local alert = slot.alert
	if on then
		alert = alert or MakeAlert(slot)
		local size = slot.sized or slot:GetWidth() or 38
		alert:SetSize(size * 1.4, size * 1.4)
		alert.start:SetSize(size * 150 / 45, size * 150 / 45)
		alert.start:SetAlpha(1)
		alert.loop:SetAlpha(0)
		alert:Show()
		alert.looping:Stop()
		alert.starting:Play()
	elseif alert then
		alert.starting:Stop()
		alert.looping:Stop()
		alert:Hide()
	end
end

-- Pressed, for as long as the button is down: the pressed border. (UI/Bar.lua makes the slot
-- smaller and lower.)
function Slot.Press(slot, down)
	slot.pressed = down or nil
	slot.border:SetAtlas(Art(slot.shape, down and "border-pressed" or "border-normal"))
end

-- Filling ----------------------------------------------------------------------------------------

local function Quiet(slot)
	Flash(slot, false)
	slot.checked:Hide()
	slot.equipped:Hide()
	slot.range:Hide()
	slot.outOfRange, slot.unusable = false, false
	if slot.cast:IsShown() then
		Slot.CastEnd(slot)
	end
	slot.interrupt:Hide()
	Slot.Reticle(slot, false)
end

-- What the slot shows: an action (FamiliarPad's bind or a crossbar slot), or nothing.
--   text: a short word for an action with no icon (a command); hold: it also has a Hold.
function Slot.Fill(slot, action, text, hold)
	local kind, id = Source(action)
	local changed = slot.mirrored or slot.kind ~= kind or slot.id ~= id
	slot.mirrored = nil
	slot.action, slot.kind, slot.id = action, kind, id
	slot:SetAlpha(1)
	slot.overlay:Hide()
	slot.backdrop:Hide()
	slot.icon:SetDesaturated(false)
	slot.icon:SetTexCoord(0, 1, 0, 1)
	slot.icon:ClearAllPoints()
	slot.icon:SetAllPoints()
	local icon = UI.ActionIcon(action)
	local atlas = UI.ActionAtlas(action)
	if atlas then
		slot.icon:SetAtlas(atlas)
		icon = true
	else
		slot.icon:SetTexture(icon)
	end
	slot.icon:SetShown(icon ~= nil)
	-- (The short word only for an action with no picture.)
	slot.label:SetText(icon == nil and text or "")
	Slot.HoldMark(slot, hold)
	if changed then
		Quiet(slot)
		slot.spell = SpellOf(kind, id, action)
	end
	Slot.Count(slot)
	Slot.Cooldown(slot)
	Slot.Usable(slot)
	Slot.Range(slot)
	Slot.State(slot)
end

-- One of the game's textures drawn again on FamiliarPad's: its atlas or file, the part of it shown,
-- grey or not, its tint.
local function CopyTexture(to, from)
	local atlas = from.GetAtlas and from:GetAtlas()
	to:SetTexCoord(0, 1, 0, 1)
	if atlas then
		to:SetAtlas(atlas)
	else
		to:SetTexture(from.GetTexture and from:GetTexture())
		if from.GetTexCoord then
			to:SetTexCoord(from:GetTexCoord())
		end
	end
	to:SetDesaturated(from.IsDesaturated ~= nil and Plain(from:IsDesaturated()) == true)
	if from.GetVertexColor then
		local r, g, b = from:GetVertexColor()
		to:SetVertexColor(Plain(r) or 1, Plain(g) or 1, Plain(b) or 1)
	else
		to:SetVertexColor(1, 1, 1)
	end
end

-- The unit whose cursor picture the game's Interact button shows (a vendor's bag, a speech
-- bubble): the game draws it with SetUnitCursorTexture, which leaves nothing to read back from
-- its texture, so a copy of it was black (the author, 9 Dec, with a vendor targeted). The same order
-- as the game's own list (mainactionbarframe.lua, interactActions): the soft interact in
-- range, unless it has loot; else the target if it can be interacted with, unless it has loot.
local function Ask(name, ...)
	local ask = _G[name]
	if not ask then
		return false
	end
	local ok, answer = pcall(ask, ...)
	return ok and Plain(answer) == true
end
function Slot.InteractCursorUnit()
	local pets = _G.C_PetInfo
	if pets and pets.IsPetOrderMoveToPending and pets.IsPetOrderMoveToPending() then
		return nil
	end
	if (Ask("UnitExists", "softinteract") or Ask("UnitIsGameObject", "softinteract"))
		and Ask("UnitIsInInteractRange", "softinteract") then
		return not Ask("UnitHasLootInteraction", "softinteract") and "softinteract" or nil
	end
	if Ask("UnitExists", "target") and not Ask("UnitHasLootInteraction", "target")
		and Ask("UnitIsInteractable", "target") then
		return "target"
	end
	return nil
end

-- Draws a unit's cursor picture on a texture as the game's Interact button does (its own
-- fallback too, UpdateInteractIcons: a unit with no cursor picture of its own, an NPC that only
-- talks, gets the cog, Interface\Cursor\Interact, or UnableInteract out of reach). Returns true
-- when the game gave a picture of the unit's own. Used by the slot and the Interact Prompt's badge.
function Slot.DrawCursor(texture, unit)
	local draw = _G.SetUnitCursorTexture
	local ok, drawn = false, false
	if draw and unit then
		ok, drawn = pcall(draw, texture, unit, nil, nil, false)
	end
	local given = ok and Plain(drawn) == true
	if not given then
		texture:SetTexCoord(0, 1, 0, 1)
		texture:SetTexture("Interface\\Cursor\\" .. ((not unit or Ask("UnitIsInInteractRange", unit)) and "" or "Unable") .. "Interact")
	end
	texture:SetDesaturated(false)
	texture:SetVertexColor(1, 1, 1)
	return given
end

-- A game button's look on a FamiliarPad slot: the icon (a portrait for a unit's button), the mark
-- over it, its cooldown, whether it is on and flashing, and see-through when the game greys it
-- out. Used for Forever's override bars (the targeting bars on LB and RB, shortcuts, stance,
-- vehicle), its class action buttons and its own face buttons (Jump, Interact, Inspect, Back),
-- so FamiliarPad's bar shows exactly what Forever's would.
function Slot.Mirror(slot, game)
	if not slot.mirrored then
		Quiet(slot)
		slot.cooldown:Clear()
		slot.mirroredStart, slot.mirroredDuration = nil, nil
	end
	slot.mirrored = game or true
	slot.action, slot.kind, slot.id, slot.spell = nil, nil, nil, nil
	slot.label:SetText("")
	slot.count:SetText("")
	Slot.HoldMark(slot, nil)
	slot.overlay:Hide()
	slot.backdrop:Hide()
	slot.icon:Hide()
	slot.icon:ClearAllPoints()
	slot.icon:SetAllPoints()
	-- (Drawn again on every cooldown event, which each press brings: the swipe and the flash
	-- change only when the game's do, or a mashed button stops them. The author, 9 Dec.)
	slot.chargeCooldown:Clear()
	slot.locCooldown:Clear()
	slot.checked:Hide()
	slot:SetAlpha(1)
	slot.unusable = false
	if not game then
		if slot.mirroredStart then
			slot.cooldown:Clear()
		end
		slot.mirroredStart, slot.mirroredDuration = nil, nil
		Flash(slot, false)
		PromptState(slot)
		return false
	end
	local special = game.SpecialActionIcon
	local isSpecial = special ~= nil and special:IsShown()
	local source = isSpecial and special or game.icon
	if source and source:IsShown() then
		local unit = game.GetAttribute and game:GetAttribute("type") == "target" and game:GetAttribute("unit")
		if unit and isSpecial then
			SetPortraitTexture(slot.icon, unit)
			slot.icon:SetTexCoord(0, 1, 0, 1)
			slot.icon:SetVertexColor(1, 1, 1)
		else
			CopyTexture(slot.icon, source)
			local draw = _G.SetUnitCursorTexture
			local cursorUnit = isSpecial and draw and ns.GameButton and game == ns.GameButton("", "left")
				and Slot.InteractCursorUnit()
			if cursorUnit then
				-- (Without the game's cog fallback the slot was black there: the author, 9 Dec.)
				Slot.DrawCursor(slot.icon, cursorUnit)
			end
		end
		-- (The game's own face icons are see-through pictures on black. The game sets some of
		-- them past the slot's edge, cut by the mask (Back 6 out, Inspect 3 out) or inside it:
		-- the same share of this slot's size.)
		if isSpecial and not unit then
			slot.backdrop:Show()
			local out = 0
			if special.GetNumPoints and special:GetNumPoints() > 0 then
				local point, _, _, x = special:GetPoint(1)
				local width = Plain(game:GetWidth())
				if point == "TOPLEFT" and Plain(x) and width and width > 0 then
					out = -x * (slot.sized or width) / width
				end
			end
			slot.icon:ClearAllPoints()
			slot.icon:SetPoint("TOPLEFT", -out, out)
			slot.icon:SetPoint("BOTTOMRIGHT", out, -out)
		end
		slot.icon:Show()
	end
	local overlay = game.IconOverlay
	if overlay and overlay:IsShown() and (overlay:GetAtlas() or overlay:GetTexture()) then
		CopyTexture(slot.overlay, overlay)
		slot.overlay:Show()
	end
	local cooldown = game.cooldown
	local start, duration
	if cooldown and cooldown.GetCooldownTimes then
		start, duration = cooldown:GetCooldownTimes()
		start, duration = Plain(start), Plain(duration)
	end
	if start and duration and duration > 0 then
		if slot.mirroredStart ~= start or slot.mirroredDuration ~= duration then
			slot.cooldown:SetCooldown(start / 1000, duration / 1000)
		end
	else
		if slot.mirroredStart then
			slot.cooldown:Clear()
		end
		start, duration = nil, nil
	end
	slot.mirroredStart, slot.mirroredDuration = start, duration
	local count = game.Count
	if count and count.GetText then
		-- (The game's own words for the count; it may be hidden, and text may be given a hidden value.)
		local text = count:GetText()
		if not ns.Secret(text) and text == nil then
			text = ""
		end
		slot.count:SetText(text)
	end
	local checked = game.GetChecked and game:GetChecked()
	local shownCheck = game.CheckedTexture == nil or (game.CheckedTexture:IsShown() and (game.CheckedTexture:GetAlpha() or 1) > 0)
	slot.checked:SetShown(checked == true and shownCheck)
	Flash(slot, game.IsFlashing ~= nil and game:IsFlashing() ~= nil and game:IsFlashing() ~= false)
	if game.IsEnabled and not game:IsEnabled() then
		slot:SetAlpha(Plain(game:GetAlpha()) or 0.3)
	end
	PromptState(slot)
	return true
end
