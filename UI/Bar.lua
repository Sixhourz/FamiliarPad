-- The on-screen bar: four bars of eight, one per layer, that change the way Forever's own
-- crossbar does when LT or RT is held. It only shows: presses go through Press.lua's secure
-- buttons, so nothing here is protected and nothing here can taint a cast.
--
-- Copied from Forever 1.60.1's bar (blizzard_gamepadactionbars):
--   * where the bars sit: Button above the middle (0, 58), LT + Button left (-195, 0), RT +
--     Button right (195, 0), LT + RT + Button below (0, -58) (actionbartemplates.xml)
--   * each bar: the D-pad's four square slots on the left, the face buttons' four round ones
--     on the right; 208 x 68 when resting, 266 x 86 when its layer is held; squares 32 -> 40,
--     circles 30 -> 38; shadow 4 -> 13 out from each slot; the slots' places for both
--     (actionbarstyles.lua, GamepadActionBarStyleUtil)
--   * the held bar: the focus glow behind it at 0.375, its slots' shadows fading 1 -> 0.4 in
--     0.33 s, the trigger's glyph flashing 1 -> 0 in 0.3 s and the glow behind it 0.7 -> 0.2
--     in 0.5 s, then to 0 in 0.33 s once let go (actionbarbutton.xml, actionbartemplates.xml)
--   * a press: the slot's pressed border, 4 smaller and 2 lower, for as long as the button is
--     down (actionbarstyles.lua)
-- Every one of those numbers is a setting on Interface › Set change, with Forever's as the
-- default.
--
-- Each slot shows what its button does now: the In Combat action in a fight, the Out of
-- Combat action (if it has one) out of it, drawn and animated as Forever's own buttons are
-- (UI/BarSlot.lua): the cooldown, the count, grey when it can't be used, the range dot, the
-- cast crossing the slot.
--
-- FamiliarPad's bar is all of Forever's: while the game swaps one of its override bars in for a
-- layer (the targeting bars on LB and RB, shortcuts, stance, vehicle), FamiliarPad's bar for that
-- layer shows that bar's buttons; the game's own face buttons (Jump, Interact, Inspect, Back),
-- the shoulder icons and the class action buttons are drawn too, and the bar sits where the
-- game's is.
--
-- While the game's spellbook Bind is waiting for a button (GamepadActionBarEditFrame), the
-- game's own bar is made see-through and this bar lights up instead, following LT and RT.
--
-- This file decides what each slot shows and when to look again; UI/BarSlot.lua draws it.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. Off: the bar hidden with the layer, the game's bar and its Bind copy
-- as the game had them (after the fight if off came in one), every press shown let go.)
local life = ns.Part("Bar")
local UI = ns.UI
local Slot = UI.Slot

-- The layer held, and whether the game's spellbook Bind is waiting (every slot shows then): the slot
-- fills read them; the layer code and Binding (below) set them.
local held, binding = nil, false

ns.defaults.bar = {
	-- (It sits where the game's bar is; x and y place it only when there's no game bar.)
	when = "always", scale = 1, x = 0, y = 130, -- at = { x, y } once Edit Mode moves it
	all = true, -- all four bars; off: only the held layer's (Forever's compact look)
	-- How the four bars sit (the author, 8 Dec: compact and other layouts are in v1): "cross" as
	-- Forever's (Button above, LT left, RT right, LT + RT below); "row" side by side; "compact"
	-- one bar in one place, the layer held (Controller Forever's three layouts, own code).
	layout = "cross",
	empty = true, -- empty slots shown
	prompts = true, -- the button glyphs on the held bar
	hideGame = true, -- the game's own bar made see-through
	bindHere = true, -- the spellbook's Bind lights this bar
	-- Set change (Forever's numbers):
	expand = true, highlight = true, focusAlpha = 0.375, shadowTo = 0.4, shadowTime = 0.33,
	flashTime = 0.3, glowFrom = 0.7, glowTo = 0.2, glowIn = 0.5, glowOut = 0.33,
	pressTime = 0, pressShrink = 4, -- (a press shows while the button is down; pressTime: at least this long)
	-- The slots (Forever shows all three):
	globalCooldown = true, castEffects = true, alerts = true,
}

local Bar = {}
UI.Bar = Bar

-- Forever's sizes and places (GamepadActionBarStyleUtil, the left-squares-right-circles style).
Bar.SIZE = { rest = { 208, 68 }, held = { 266, 86 } }
Bar.SQUARE = { rest = 32, held = 40 }
Bar.CIRCLE = { rest = 30, held = 38 }
Bar.SHADOW = { rest = 4, held = 13 }
-- (The places of a group's buttons and where the sets sit are bar layout data now: Core/BarLayouts.lua.)
local Layouts = ns.BarLayouts
local PLACES = Layouts.ARRANGEMENTS.forever
Bar.PLACES = PLACES
Bar.WHERE = Layouts.WHERE.cross

-- What the bar draws: a bar layout (Core/BarLayouts.lua), seen through a view that adds its box for Edit
-- Mode and where each set sits. One view per bar layout table, so the same layout is the same view.
local views = setmetatable({}, { __mode = "k" })
-- The experience bar's place on the bar (Classic): FamiliarPad's experience bar, the xp row and its words.
local EXPERIENCE_H = Layouts.EXPERIENCE_H
-- (How far under a group's middle its held buttons' picture reaches: 35 down, the picture 24 with the room
-- round it the game's newer pictures have, 34.)
local TRIGGER_DROP = 35 + 34 / 2
local function Box(layout)
	local wide, tall = 150, 65
	local span = { left = -150, right = 150, top = 65, bottom = -65 }
	-- (The lowest thing drawn: the held buttons' pictures under a group reach below its buttons, MakeTrigger.)
	local lowest
	for _, piece in ipairs(layout.pieces) do
		local w, h, counts, drop = 0, 0, true, nil
		if piece.kind == "group" then
			-- (As far as its buttons reach, half a slot past the outermost: Classic's rows at 45 counted as
			-- 70 high kept the bar off the screen's bottom, in game 17 Dec.)
			local reachX, reachY = 0, 0
			for _, button in ipairs(Layouts.Buttons(piece)) do
				reachX, reachY = math.max(reachX, math.abs(button.x or 0)), math.max(reachY, math.abs(button.y or 0))
			end
			w, h = (reachX + 20) * (piece.size or 1), (reachY + 20) * (piece.size or 1)
			-- (Its buttons' pictures in a row under them: 10 under a slot of 32, the picture 23, FaceSlots.)
			drop = piece.pictures == "under" and (reachY + 16 + 10 + 23) * (piece.size or 1) or h
			if piece.heldPicture ~= false and piece.heldPicture ~= "above" and piece.shows ~= "" then
				drop = math.max(drop, TRIGGER_DROP * (piece.size or 1))
			end
		elseif piece.kind == "art" then
			local art = Layouts.ArtOf(piece.art) or {}
			w, h = (piece.w or art.w or 0) * (piece.size or 1) / 2, (piece.h or art.h or 0) * (piece.size or 1) / 2
		else
			-- (Extras by what they draw: the plaque, the menu and bag buttons. The shoulders and the class actions
			-- stand outside the box, as on Forever's bar (the shoulders' reach is Bar.Reach). Counting their place
			-- made Gryphon Row's box twice as tall as the bar, so it couldn't go near the screen's bottom.)
			local EXTRA = { plaque = { 70, 18 }, menu = { (piece.w or 0) / 2, 20 }, bags = { (piece.w or 0) / 2, 20 },
				experience = { (piece.w or 0) / 2, (piece.h or EXPERIENCE_H) / 2 } }
			local size = EXTRA[piece.id]
			counts = size ~= nil and not piece.hidden
			w, h = size and size[1] * (piece.size or 1) or 0, size and size[2] * (piece.size or 1) or 0
		end
		if counts then
			local x, y = piece.x or 0, piece.y or 0
			-- (The experience bar's spot is only a place offered, drawn on by the experience bar when it sits
			-- there: the bar's own bottom edge is what its buttons and art reach.)
			if piece.id ~= "experience" then
				lowest = math.min(lowest or 0, y - (drop or h))
			end
			wide = math.max(wide, math.abs(x) + w)
			tall = math.max(tall, math.abs(y) + h)
			span.left, span.right = math.min(span.left, x - w), math.max(span.right, x + w)
			span.bottom, span.top = math.min(span.bottom, y - h), math.max(span.top, y + h)
		end
	end
	-- (span: how far what it draws reaches, one end to the other. The box is round the middle, so one piece
	-- moved far out doubles it; the bar is shrunk to fit by what it draws, never by that empty other half.
	-- Its edges, from the bar's middle, too: the bar keeps its bottom edge from one bar layout to another,
	-- Bar.Place.)
	local edges = { left = span.left, right = span.right, top = span.top, bottom = lowest or span.bottom }
	if layout.size then
		-- (A ready-made box: Cross, Row and Compact keep theirs, as before bar layouts.)
		return { layout.size[1], layout.size[2], edges = edges }
	end
	return { wide * 2, tall * 2, span = { span.right - span.left, span.top - span.bottom }, edges = edges }
end
local function View(layout)
	local view = views[layout]
	if not view then
		view = { layout = layout, size = Box(layout), where = {} }
		for _, piece in ipairs(layout.pieces) do
			if piece.kind == "group" then
				local sets = piece.shows == "held" and { "", "LT", "RT", "LTRT" } or { piece.shows }
				for _, set in ipairs(sets) do
					view.where[set] = view.where[set] or { piece.x or 0, piece.y or 0 }
				end
			end
		end
		views[layout] = view
	end
	return view
end
Bar.View = View
Bar.LAYOUTS = {
	cross = View(Layouts.Get("Cross")),
	row = View(Layouts.Get("Row")),
	compact = View(Layouts.Get("Compact")),
}
function Bar.Layout()
	-- (While a button is being bound, Quick Bind or the spellbook's Bind, the bar keeps the bar layout in
	-- use: every group shows, and a set with no group of its own shows on the group that follows what is
	-- held (Build). Until bar layouts it opened to all four sets in the cross, whatever the layout.)
	if Bar.testing then
		return View(Bar.testing)
	end
	return View(select(2, Layouts.Shown()))
end
Bar.SLOTS = { "dleft", "up", "dright", "down", "left", "top", "right", "bottom" }

-- The flash over a trigger's picture when its bar is held (actionbarfocusfx.lua).
function Bar.TriggerAtlas(side, deviceType)
	deviceType = deviceType or ns.DeviceType()
	local suffix = deviceType == "ps" and "-ps" or deviceType == "switch" and "-switch" or ""
	return "gamepad-actionbar-fx-trigger" .. side .. "-top" .. suffix
end

-- A call on the game's own frames: logged, never stopping FamiliarPad, if the game refuses it.
local function Try(where, fn)
	local ok, err = pcall(fn)
	if not ok then
		ns.Log("error", "%s: %s", where, tostring(err))
	end
	return ok
end

local function Set(key)
	return ns.db.bar[key]
end

-- (Show Bar is gone, 12 Dec: a saved Off from before is dropped, so the bar shows again.)
ns.AfterLoad(function()
	if ns.db.bar and ns.db.bar.show ~= nil then
		ns.Log("bar", "Show Bar was %s: the setting is gone, the bar shows", tostring(ns.db.bar.show))
		ns.db.bar.show = nil
	end
end)

-- The layer the triggers make now: Forever's own crossbar modifiers (GamepadMode, in
-- blizzard_gamepad/utility/bindings/holdbindings.lua).
-- (While a FamiliarPad window holds the pad's keys, the game's modifiers don't hear LT and RT, so
-- the pad itself is asked too.)
-- (unknown: nil instead of false when the pad can't be read.)
local function PadDown(key, unknown)
	local pad = C_GamePad
	local index = pad and pad.ButtonBindingToIndex and pad.ButtonBindingToIndex(key)
	local state = index and pad.GetDeviceMappedState and pad.GetDeviceMappedState()
	if unknown and not (state and state.buttons) then
		return nil
	end
	return state and state.buttons and state.buttons[index + 1] == true or false
end
function Bar.HeldLayer()
	if Bar.demo then
		return Bar.demo -- (Interface › Set change plays the change by itself, UI/Live.lua)
	end
	-- (Core/DoubleTap.lua: the game's modifier, or the pad while the trigger's key is FamiliarPad's.
	-- A trigger the pad says is up is up: its release can go to a window that took the pad's keys
	-- as it opened, and the game's modifier stays down (the author's log of 11 Dec 7:58 AM: placed from
	-- the Binds list with R2 held, the bar stayed on R2 until the next press of it).)
	local lt = ns.TriggerHeld("LT") and PadDown("PADLTRIGGER", true) ~= false
	local rt = ns.TriggerHeld("RT") and PadDown("PADRTRIGGER", true) ~= false
	return lt and rt and "LTRT" or lt and "LT" or rt and "RT" or ""
end

-- What a slot shows now: in a fight its In Combat action, out of one its Out of Combat
-- action if it has one.
-- (PLAYER_REGEN_DISABLED comes before the lockdown starts, so the bar keeps its own flag.)
local fighting = false
-- The game's own face buttons on the bare layer, which FamiliarPad leaves alone until changed
-- (blizzard_gamepadactionbars/mainactionbarframe.lua, the top bar's reserved slots): A Jump,
-- X Interact, Y Inspect (the target's menu), B Back (stop casting or targeting, clear the
-- target, land a flight). Shown with the game's own icons.
-- (The table and ns.ButtonAction are in Core/Crossbar.lua: every screen asks the same one.)
function Bar.Shows(layer, spot)
	-- (Quick Bind: the action in hand has left its slot, as in the game's Edit Action Bars.)
	local lifted = Bar.lifted
	if lifted and lifted.layer == layer and lifted.spot == spot then
		return nil
	end
	local combat = ns.ButtonAction(layer, spot)
	-- (Interact, Core/Interact.lua: X shows the player's pick where the next press casts it.)
	local case = ns.InteractHere and ns.InteractHere(layer, spot) and ns.InteractPick()
	if case then
		combat = case.action or combat
	else
		-- (Button rules: the rule a press would pick now, else the In Combat action.)
		combat = ns.RulePick and ns.RulePick(layer, spot) or combat
	end
	if fighting or InCombatLockdown() then
		return combat
	end
	local bind = ns.GetBind(layer, spot)
	return ns.db.idleButtons and bind and bind.idle or combat
end

-- Fades: { texture, from, to, time, at, after }. One OnUpdate runs them, and stops when
-- none are left.
local fades = {}
local root

local Wake, RangeChecks -- (set below: the OnUpdate only while needed; the game's range checks)

local function Fade(texture, from, to, time, after)
	for index = #fades, 1, -1 do
		if fades[index].texture == texture then
			table.remove(fades, index)
		end
	end
	if not time or time <= 0 then
		texture:SetAlpha(to)
		if after then after() end
		return
	end
	-- (Live Preview plays a time under half a second four times slower: UI/Live.lua. Only the
	-- preview: the setting stays as it is.)
	time = time * (UI.Live and UI.Live.Stretch and UI.Live.Stretch() or 1)
	texture:SetAlpha(from)
	table.insert(fades, { texture = texture, from = from, to = to, time = time, at = 0, after = after })
	Wake()
end

local function RunFades(elapsed)
	for index = #fades, 1, -1 do
		local fade = fades[index]
		fade.at = fade.at + elapsed
		local share = math.min(fade.at / fade.time, 1)
		fade.texture:SetAlpha(fade.from + (fade.to - fade.from) * share)
		if share >= 1 then
			table.remove(fades, index)
			if fade.after then fade.after() end
		end
	end
end
Bar.fades = fades

-- Slots ---------------------------------------------------------------------------------------

local function Atlas(texture, atlas)
	texture:SetAtlas(atlas)
	return texture
end

local function PlaceSlot(bar, slot, state)
	local button = slot.button
	local size = (slot.square and Bar.SQUARE or Bar.CIRCLE)[state] * (button and button.size or 1)
	local dip = 0
	if slot.pressed then
		-- (Forever's: 4 smaller, and half of that lower.)
		size = size - Set("pressShrink")
		dip = math.floor(Set("pressShrink") / 2 + 0.5)
	end
	local x, y
	if button then
		x, y = state == "held" and button.hx or button.x, state == "held" and button.hy or button.y
	else
		local place = PLACES[state][slot.spot]
		x, y = place[1], place[2]
	end
	slot:ClearAllPoints()
	slot:SetPoint("CENTER", bar, "CENTER", x, y - dip)
	Slot.Size(slot, size, state)
	local shadow = Bar.SHADOW[state]
	local piece = state == "held" and slot.focus or slot.shadow
	local other = state == "held" and slot.shadow or slot.focus
	piece:ClearAllPoints()
	piece:SetPoint("TOPLEFT", -shadow, shadow)
	piece:SetPoint("BOTTOMRIGHT", shadow, -shadow)
	piece:Show()
	other:Hide()
end

-- Short names for commands, which have no icon: what the slot shows in their place.
local SHORT = { JUMP = "Jump", INTERACTTARGET = "Use", TARGETNEARESTENEMY = "Tab", TOGGLEAUTORUN = "Run",
	TOGGLEGAMEMENU = "Menu", TOGGLEWORLDMAP = "Map", OPENALLBAGS = "Bags", TOGGLEBACKPACK = "Bags",
	SITORSTAND = "Sit", ASSISTTARGET = "Assist", TARGETSELF = "Self", FOCUSTARGET = "Focus",
	STOPCASTING = "Stop", STOPATTACK = "Stop" }

-- Spells the game has lit up (a proc), by spell: their slots glow.
local procs = {}
local function LitUp(spell)
	if not spell or not Set("alerts") then
		return false
	end
	if procs[spell] then
		return true
	end
	local overlay = C_SpellActivationOverlay
	local lit = overlay and overlay.IsSpellOverlayed and overlay.IsSpellOverlayed(spell)
	return not ns.Secret(lit) and lit == true
end

-- The shoulder layer showing on the Button bar now: the game's targeting bar of LB or RB is
-- over it, or that shoulder is a button of FamiliarPad's and is down (the game's bar never shows
-- then). A button with an action of FamiliarPad's on that layer shows it, since its press does it;
-- every other button there shows the game's.
local shoulderDown = {}
local function ShoulderShown(layer, cover)
	if cover then
		return ns.ShoulderLayer(cover)
	end
	return layer == "" and (shoulderDown.lb and shoulderDown.rb and "LBRB" or shoulderDown.lb and "LB"
		or shoulderDown.rb and "RB") or nil
end

-- The shoulder layer the Button bar shows now ("LB", "RB", "LBRB"), or nil.
function Bar.ShoulderHeld()
	return ShoulderShown("", nil)
end

local FillInner
local NAMED_SLOT = { lb = true, rb = true, l3 = true, r3 = true }
-- (A button hidden in its group keeps its place and never shows.)
local function FillSlot(slot, layer)
	FillInner(slot, layer)
	if slot.hidden then
		slot:Hide()
	end
end
function FillInner(slot, layer)
	local cover = ns.LayerCover and ns.LayerCover(layer)
	local shoulder = ShoulderShown(layer, cover)
	local own = shoulder and ns.ShoulderOwn(shoulder, slot.spot) and Bar.Shows(shoulder, slot.spot) or nil
	if cover and not own then
		local shown = Slot.Mirror(slot, ns.OverrideButton(cover, slot.spot))
		Slot.Alert(slot, false)
		slot:SetShown(shown or Set("empty") or binding)
		return
	end
	-- (Healer {dpad}, Core/Healer.lua: in a party the bare D-pad picks a member; its slots show the
	-- picker's arrows, the D-pad's own pictures, in place of their actions.)
	if layer == "" and not own and ns.DPAD_DIRS[slot.spot] and ns.HealerPick and ns.HealerPick() then
		Slot.Fill(slot, nil)
		local atlas = ns.SpotAtlas(slot.spot, ns.DeviceType())
		if atlas then
			slot.icon:SetAtlas(atlas)
			slot.icon:Show()
		end
		slot.picker = true
		Slot.Alert(slot, false)
		slot:Show()
		return
	end
	slot.picker = nil
	local action = own or Bar.Shows(layer, slot.spot)
	if own then
		layer = shoulder
	elseif shoulder and not cover and ns.OwnTargeting() then
		-- (FamiliarPad's own targeting: a button with nothing on the shoulder's layer does nothing
		-- while it is held, so it shows nothing; never the bare button's action.)
		action, layer = nil, shoulder
	end
	-- (The game's own face buttons: its button's look, which changes with the target.)
	local face = action and action.kind == "game" and ns.GameButton(layer, slot.spot)
	-- (The game's Interact, Back, Jump or Inspect put on another button: the game's own button's
	-- look too, so Interact shows the sword on an enemy as the game's does. The author, 8 Dec, saw a
	-- cog in its place.)
	if not face and action and action.kind == "command" and ns.COMMAND_GAME_BUTTON and ns.COMMAND_GAME_BUTTON[action.name] then
		face = ns.GameButton("", ns.COMMAND_GAME_BUTTON[action.name])
	end
	if face and face.SpecialActionIcon then
		Slot.Mirror(slot, face)
		Slot.Alert(slot, false)
		slot:Show()
		return
	end
	local text
	if action and action.kind == "command" then
		text = SHORT[action.name] or (ns.ActionText(action):match("^%S+") or ""):sub(1, 5)
	end
	Slot.Fill(slot, action, text, ns.HoldAction(layer, slot.spot))
	-- (L1, R1, L3, R3 as slots, Classic's: with nothing on them, the button's name alone, as the shoulder
	-- pictures show it; the game has no empty-slot art for them.)
	if NAMED_SLOT[slot.spot] then
		local empty = action == nil
		if empty then
			slot.label:SetText(ns.SpotName(slot.spot, ns.DeviceType()))
		end
		slot.label:SetTextColor(empty and 0.72 or 1, empty and 0.72 or 1, empty and 0.72 or 1)
	end
	Slot.Alert(slot, LitUp(slot.spell))
	slot:SetShown(action ~= nil or Set("empty") or binding or slot.keyboard == true)
end

-- Groups --------------------------------------------------------------------------------------
-- A group of the bar layout is drawn as one frame per set it can show (a "face"): one for a group that
-- shows one set, one for nothing held and one per set followed for a group that shows whatever is held
-- (only the face of the set held now shows). Each face holds the group's buttons as slots
-- (UI/BarSlot.lua). Faces are kept in a pool and handed out again when the bar layout changes, so a
-- change makes no new frames once the pool is big enough.

local faces = {} -- the faces in use, in the bar layout's order
local bars = {} -- set -> the first face showing it (Quick Bind, the samples, the tests ask by set)
Bar.bars = bars
Bar.faces = faces
local pool = {}
local arts, artPool = {}, {} -- artPool: spare art frames by picture (Layouts.ArtOf key)

-- Double Tap (Core/DoubleTap.lua): while a Double Tap set is held, its trigger's own bar (left for
-- LT, right for RT) shows that set, lit as a held bar is, with the trigger's picture twice. Not
-- drawn while resting, so the screen is as busy as today (board DoubleTap, 3).
local DOUBLE_TAP_SIDE = { LTLT = "LT", RTRT = "RT" }
local doubleTap -- "LTLT" / "RTRT" while one is held
-- The set a bar shows now: its own, or the Double Tap set in its place.
local function Shown(layer)
	return doubleTap and DOUBLE_TAP_SIDE[doubleTap] == layer and doubleTap or layer
end
Bar.ShownLayer = Shown

-- The set a slot shows: its button's own (cluster style), else its face's (or the Double Tap set in its place).
local function SlotLayer(face, slot)
	return slot.button and slot.button.shows or Shown(face.layer)
end

local function MakeFace()
	local bar = CreateFrame("Frame", nil, root)
	UI.Name(bar, "bar.layer")
	-- (Wider than the art: the D-pad's left slot reaches past the bar's back, as on Forever's.)
	bar:SetSize(280, 100)
	-- (Forever's bar has this frame too, LeftButtonFrame / RightButtonFrame in
	-- actionbartemplates.xml, but always hidden: both of actionbarstyles.lua's styles Hide it.
	-- Shown, it drew a dark box behind each bar, seen in the game 8 Dec. Kept hidden, for its size.)
	bar.back = Atlas(bar:CreateTexture(nil, "BACKGROUND"), "gamepad-actionbar-bg")
	bar.back:SetPoint("CENTER")
	bar.back:Hide()
	bar.focus = Atlas(bar:CreateTexture(nil, "BACKGROUND", nil, -1), "gamepad-actionbar-focus-bg-section")
	bar.focus:SetSize(512, 160)
	bar.focus:SetPoint("CENTER")
	bar.focus:Hide()
	bar.keybind = Atlas(bar:CreateTexture(nil, "BACKGROUND", nil, -2), "gamepad-actionbar-focus-keybind-bg")
	bar.keybind:SetSize(512, 160)
	bar.keybind:SetPoint("CENTER")
	bar.keybind:Hide()
	bar.slots = {}
	bar.made = {} -- (every slot it has made, by button and shape: kept for the next bar layout)
	bar.triggerSet = {}
	bar.triggers = {}
	return bar
end

-- The triggers' pictures under the side bars and the pair under the bottom one, as Forever's
-- ModifierIcons (actionbartemplates.xml: the game's button picture, 24, 35 under the bar's
-- middle; the pair with the game's plus between), with the flash on top (62) and the glow
-- behind (88) (actionbarfocusfx.lua).
local triggers = {} -- (the first face's of each: lt, rt, both1, both2)
Bar.triggers = triggers
local function MakeTrigger(bar, side, x)
	local trigger = CreateFrame("Frame", nil, bar)
	UI.Name(trigger, "bar.trigger", "overlay")
	trigger:SetSize(24, 24)
	trigger:SetPoint("CENTER", bar, "CENTER", x, -35)
	trigger.side, trigger.spot = side, side == "L" and "lt" or "rt"
	trigger.behind = Atlas(trigger:CreateTexture(nil, "BACKGROUND"), "gamepad-actionbar-fx-trigger-behind")
	trigger.behind:SetSize(88, 88)
	trigger.behind:SetPoint("CENTER")
	trigger.behind:SetAlpha(0)
	trigger.glyph = UI.Glyph(trigger, 24)
	trigger.glyph:SetPoint("CENTER")
	trigger.top = trigger.glyph:CreateTexture(nil, "OVERLAY")
	trigger.top:SetSize(62, 62)
	trigger.top:SetPoint("CENTER")
	trigger.top:SetAlpha(0)
	-- (Double Tap: the picture a second time beside the first while its set is held.)
	trigger.twin = UI.Glyph(trigger, 24)
	trigger.twin:SetPoint("LEFT", trigger, "RIGHT", 2, 0)
	trigger.twin:Hide()
	return trigger
end

-- The held buttons' pictures under a face, for its set: which triggers, and when each lights.
-- (A trigger's picture lights while its trigger is down: LT's under the LT bar lights with LT + RT too.)
local TRIGGER_SETS = {
	LT = { { "lt", "L", 0, { LT = true, LTRT = true } } },
	RT = { { "rt", "R", 0, { RT = true, LTRT = true } } },
	LTRT = { { "both1", "L", -20, { LTRT = true } }, { "both2", "R", 20, { LTRT = true } } },
}
TRIGGER_SETS.LTLT, TRIGGER_SETS.RTRT = TRIGGER_SETS.LT, TRIGGER_SETS.RT
local function FaceTriggers(bar, set, on, above)
	for _, trigger in ipairs(bar.triggers) do
		trigger:Hide()
	end
	wipe(bar.triggers)
	if bar.plus then
		bar.plus:Hide()
	end
	if not on then
		return
	end
	for _, info in ipairs(TRIGGER_SETS[set] or {}) do
		local trigger = bar.triggerSet[info[1]]
		if not trigger then
			trigger = MakeTrigger(bar, info[2], info[3])
			bar.triggerSet[info[1]] = trigger
		end
		trigger.key, trigger.lights = info[1], info[4]
		-- (Forever's place under the bar, or centred over the group's buttons.)
		trigger:ClearAllPoints()
		trigger:SetPoint("CENTER", bar, "CENTER", info[3], above and above or -35)
		-- (A face of its own for a Double Tap set: the trigger's picture twice, always.)
		local double = DOUBLE_TAP_SIDE[set] ~= nil
		trigger.double = double or nil
		trigger.glyph:ClearAllPoints()
		trigger.glyph:SetPoint("CENTER", trigger, "CENTER", double and -13 or 0, 0)
		trigger.twin:ClearAllPoints()
		trigger.twin:SetPoint("CENTER", trigger, "CENTER", 13, 0)
		trigger.twin:SetShown(double)
		trigger:Show()
		table.insert(bar.triggers, trigger)
		triggers[info[1]] = triggers[info[1]] or trigger
	end
	if set == "LTRT" then
		-- (The pair under the bottom bar: 24, the plus of 8 between, 4 away on each side.)
		if not bar.plus then
			bar.plus = Atlas(bar:CreateTexture(nil, "ARTWORK"), ns.GLYPH_PLUS)
			bar.plus:SetSize(8, 8)
		end
		bar.plus:ClearAllPoints()
		bar.plus:SetPoint("CENTER", bar, "CENTER", 0, above and above or -35)
		bar.plus:Show()
	end
end

-- A face's slots: the group's buttons, each made once per face, button and shape.
local SHAPE_SQUARE = { square = true, round = false }
local function FaceSlots(bar, group)
	for _, slot in pairs(bar.slots) do
		slot:Hide()
		slot.button = nil
	end
	wipe(bar.slots)
	for _, button in ipairs(Layouts.Buttons(group)) do
		local shape = button.shape or group.shape
		local square = SHAPE_SQUARE[shape or "forever"]
		local made = button.b .. ":" .. tostring(square) .. ":" .. button.key
		local slot = bar.made[made]
		if not slot then
			slot = Slot.Make(bar, button.b, square)
			bar.made[made] = slot
		end
		slot.button = button
		slot.hidden = button.hide or nil
		bar.slots[button.key] = slot
		-- (Pictures "corner", Classic's keyboard keys: every slot the keyboard bar's own empty slot, shown
		-- empty too, the button only in its corner; never the pad's slot art, which only the D-pad and the face
		-- buttons have.)
		-- (Slots "keyboard", Gryphon Row's: the same slot, the picture where pictures says.)
		local keyboard = (group.pictures == "corner" or group.slots == "keyboard") or nil
		if slot.keyboard ~= keyboard then
			slot.keyboard = keyboard
			Slot.Device(slot, slot.device or ns.DeviceType())
		end
		-- (Pictures "under": the button's picture in a row under the buttons, Gryphon Row's strip.)
		if group.pictures == "under" and not slot.under then
			slot.under = UI.Glyph(slot.over, 16)
			UI.Name(slot.under, "bar.under", "overhang")
			slot.under:SetPoint("TOP", slot, "BOTTOM", 0, -10) -- (under it, clear of a frame round the buttons)
		end
		if slot.under then
			slot.under:SetShown(group.pictures == "under")
		end
	end
	-- (The held glow behind the face, as wide as its buttons reach: Forever's 512 for its eight.)
	local reach = 0
	for _, button in ipairs(Layouts.Buttons(group)) do
		reach = math.max(reach, math.abs(button.x or 0))
	end
	bar.focus:SetSize(512 * math.max(1, (reach + 20) / 112), 160)
	bar.keybind:SetSize(512 * math.max(1, (reach + 20) / 112), 160)
end

-- Builds the faces for a view: every group of its bar layout (but a hidden one), the art and the extras.
local built, builtRevision, builtBinding
local PlaceExtras, PlaceArt -- (below)
local function Build(view)
	for _, bar in ipairs(faces) do
		bar:Hide()
		bar.group = nil
		table.insert(pool, bar)
	end
	wipe(faces)
	wipe(bars)
	wipe(triggers)
	-- (While binding, every set is on the bar: one with no group of its own shows on the first group that
	-- follows what is held, so Quick Bind reaches it in the bar layout in use.)
	local owned, spare = {}, nil
	for _, piece in ipairs(view.layout.pieces) do
		if piece.kind == "group" and not piece.hidden and piece.shown ~= "hidden" then
			owned[piece.shows == "held" and "" or piece.shows] = true
			for set in pairs(piece.follows or {}) do
				owned[set] = true
			end
			spare = spare or (piece.shows == "held" and piece) or nil
		end
	end
	for _, piece in ipairs(view.layout.pieces) do
		if piece.kind == "group" and not piece.hidden and piece.shown ~= "hidden" then
			-- (A group's faces: its own set (nothing held for a "held" group), then each set it follows.)
			local base = piece.shows == "held" and "" or piece.shows
			local sets, followSet = { base }, {}
			for _, set in ipairs(Layouts.FOLLOWS) do
				local follows = piece.follows and piece.follows[set]
				local lent = binding and piece == spare and not owned[set]
				if set ~= base and (follows or lent) then
					table.insert(sets, set)
					followSet[set] = true
				end
			end
			local size = piece.size or 1
			for _, set in ipairs(sets) do
				local bar = table.remove(pool, 1) or MakeFace()
				bar.group, bar.layer, bar.base, bar.followSet = piece, set, base, followSet
				-- (A later piece draws over an earlier one: Cross Hotbar's {lt} + {rt} over its neighbours.)
				bar:SetFrameLevel((root:GetFrameLevel() or 1) + 2 + math.min(#faces, 16))
				bar.follows = next(followSet) ~= nil
				bar.state = nil
				bar:SetScale(size)
				bar:ClearAllPoints()
				bar:SetPoint("CENTER", root, "CENTER", (piece.x or 0) / size, (piece.y or 0) / size)
				FaceSlots(bar, piece)
				local above
				if piece.heldPicture == "above" then
					local reach = 0
					for _, button in ipairs(Layouts.Buttons(piece)) do
						reach = math.max(reach, button.y or 0)
					end
					above = reach + 16 + 4 + 12 -- (half a slot, a gap, half the picture)
				end
				FaceTriggers(bar, set, piece.heldPicture ~= false, above)
				table.insert(faces, bar)
				bars[set] = bars[set] or bar
			end
		end
	end
	PlaceArt(view.layout)
	PlaceExtras(view.layout)
	built, builtRevision, builtBinding = view, Layouts.revision, binding
	-- (What the slots show and how they look: drawn for the new faces.)
	Bar.Glyphs()
	Bar.Refresh()
	ns.Log("bar", "drawn from %d pieces: %d faces", #view.layout.pieces, #faces)
end

-- The set a group that follows shows now: the one held, if it follows it, else its own (nothing held for a
-- whatever-is-held group).
local function Current(bar, layer)
	local follows = bar.followSet
	if doubleTap and follows[doubleTap] then
		return doubleTap
	end
	return follows[layer] and layer or bar.base
end

-- A face's own set held: a trigger set (or its Double Tap set), or a shoulder set (LB, RB, LB + RB) while
-- only that shoulder is down, as the Button bar shows it.
local SHOULDER_SET = { LB = true, RB = true, LBRB = true }
local function OwnHeld(mine, layer)
	if mine == layer or (doubleTap ~= nil and mine == doubleTap) then
		return true
	end
	return SHOULDER_SET[mine] ~= nil and layer == "" and Bar.ShoulderHeld() == mine
end

-- Whether a face shows now, with layer held (Visible: always, while held, while not, while nothing is held).
-- While binding (Quick Bind, the spellbook's Bind) the same rule, with the set Quick Bind holds: so two groups
-- in one place (Cross Hotbar's middle) never show together.
local function FaceShown(bar, layer)
	local mine = bar.layer
	if bar.follows then
		local now = Current(bar, layer)
		if mine ~= now then
			return false
		end
		local shown = bar.group.shown
		local isHeld = now ~= bar.base or layer == bar.base
		return shown == "always" or (shown == "held" and isHeld) or (shown == "notheld" and not isHeld)
			or (shown == "nothing" and layer == "")
	end
	local shown = bar.group.shown
	local isHeld = OwnHeld(mine, layer)
	return shown == "always" or (shown == "held" and isHeld) or (shown == "notheld" and not isHeld)
		or (shown == "nothing" and layer == "")
end
Bar.FaceShown = FaceShown

-- The look of each bar for the layer held now.
-- (held and binding are declared at the top: the slot fills above read binding.)

local function ShowBar(bar, isHeld, animate, layer)
	-- (Steady: the buttons keep their rest size and place while held; the glow still shows.)
	local state = isHeld and Set("expand") and not bar.group.steady and "held" or "rest"
	local pictures = bar.group.pictures
	local size = Bar.SIZE[state]
	bar.back:SetSize(size[1], size[2])
	bar.state = state
	local highlight = isHeld and Set("highlight")
	bar.focus:SetShown(highlight and not binding)
	bar.focus:SetAlpha(Set("focusAlpha"))
	bar.keybind:SetShown(isHeld and binding)
	for _, slot in pairs(bar.slots) do
		PlaceSlot(bar, slot, state)
		-- (Pictures "corner": each button's picture always in its corner, as Classic's keyboard keys.)
		slot.prompt:SetShown(pictures == "corner" or (pictures ~= "under" and isHeld and (Set("prompts") or binding)))
		if state == "held" then
			if animate and highlight then
				Fade(slot.focus, 1, Set("shadowTo"), Set("shadowTime"))
			else
				slot.focus:SetAlpha(Set("shadowTo"))
			end
		else
			slot.shadow:SetAlpha(1)
		end
	end
	bar:SetShown(FaceShown(bar, layer))
end

local function TriggerHeld(trigger, isHeld, animate)
	-- (The picture itself lights while its bar is held: the game's "focus" look.)
	local state = isHeld and "focus" or "normal"
	if trigger.glyph.state ~= state then
		trigger.glyph:Set(trigger.spot, state, ns.DeviceType())
	end
	if not Set("highlight") then
		trigger.behind:SetAlpha(0)
		trigger.top:SetAlpha(0)
		return
	end
	if isHeld and not trigger.held then
		Fade(trigger.top, 1, 0, animate and Set("flashTime") or 0)
		Fade(trigger.behind, Set("glowFrom"), Set("glowTo"), animate and Set("glowIn") or 0)
	elseif not isHeld and trigger.held then
		Fade(trigger.behind, trigger.behind:GetAlpha() or Set("glowTo"), 0, animate and Set("glowOut") or 0)
	end
	trigger.held = isHeld
end

-- Every slot of every face, with the set it shows: fn(slot, layer, face).
local function EachSlot(fn)
	for _, bar in ipairs(faces) do
		for _, slot in pairs(bar.slots) do
			fn(slot, SlotLayer(bar, slot), bar)
		end
	end
end

-- A Double Tap set held or let go (the press header's mark, Core/DoubleTap.lua): its trigger's
-- bar shows it, or its own set again.
function Bar.DoubleTap(layer)
	if layer ~= nil and not DOUBLE_TAP_SIDE[layer] then
		layer = nil
	end
	if layer == doubleTap then
		return
	end
	local was = doubleTap
	doubleTap = layer
	ns.Log("bar", "Double Tap set %s", layer and ns.LAYER_NAME[layer] or "let go")
	if not root then
		return
	end
	for _, each in pairs({ was or false, layer or false }) do
		local side = each and DOUBLE_TAP_SIDE[each]
		if side then
			for _, bar in ipairs(faces) do
				if bar.layer == side then
					for _, slot in pairs(bar.slots) do
						FillSlot(slot, SlotLayer(bar, slot))
					end
					local twin = Shown(side) ~= side
					for _, trigger in ipairs(bar.triggers) do
						-- (The pair sits where the one picture was: each half its width aside.)
						trigger.glyph:ClearAllPoints()
						trigger.glyph:SetPoint("CENTER", trigger, "CENTER", twin and -13 or 0, 0)
						trigger.twin:ClearAllPoints()
						trigger.twin:SetPoint("CENTER", trigger, "CENTER", 13, 0)
						if twin then
							trigger.twin:Set(trigger.spot, "focus", ns.DeviceType())
						end
						trigger.twin:SetShown(twin)
					end
				end
			end
		end
	end
	Bar.Update(true)
end
function Bar.DoubleTapShown()
	return doubleTap
end

-- Called on every change of the triggers: the held bar grows and glows, the others rest.
local triggerWatch
function Bar.Update(animate)
	if not root or not root:IsShown() then
		return
	end
	local layer = Bar.HeldLayer()
	local changed = layer ~= held
	held = layer
	for _, bar in ipairs(faces) do
		local mine = bar.layer
		ShowBar(bar, OwnHeld(mine, layer), animate and changed, layer)
		for _, trigger in ipairs(bar.triggers) do
			TriggerHeld(trigger, trigger.lights[layer] == true, animate)
		end
	end
	for _, art in ipairs(arts) do
		local piece = art.piece
		-- (No Visible given, as on the ready-made ones, which never go through Validate: always.)
		local shown = piece.shown or "always"
		art:SetShown(shown == "always" or (shown == "held" and OwnHeld(piece.shows or "", layer)))
	end
	if changed then
		ns.Log("bar", "layer %s", ns.LAYER_NAME[layer])
		Bar.Extras()
	end
	-- (While a trigger set shows, the pad is asked ten times a second, for a release that never
	-- reached the game: see Bar.HeldLayer.)
	if layer ~= "" and not Bar.demo and not triggerWatch then
		triggerWatch = life.Ticker(0.1, function()
			if held == "" or not root or not root:IsShown() then
				triggerWatch:Cancel()
				triggerWatch = nil
				return
			end
			Bar.Update(true)
		end)
	end
end

-- Fills every slot again: binds, the crossbar, combat, cooldowns, counts.
function Bar.Refresh()
	if not root then
		return
	end
	EachSlot(function(slot, layer)
		FillSlot(slot, layer)
	end)
	RangeChecks()
	Bar.Extras()
	Bar.Healer()
	Bar.Update(false)
	Wake()
end

-- The controller's pictures: each slot's empty art and prompt, the triggers, the class
-- actions' prompts.
local function Glyphs()
	local device = ns.DeviceType()
	for _, bar in ipairs(faces) do
		for _, slot in pairs(bar.slots) do
			Slot.Device(slot, device)
			if slot.under then
				slot.under:Set(slot.spot, "normal", device)
			end
		end
		for _, trigger in ipairs(bar.triggers) do
			trigger.top:SetAtlas(Bar.TriggerAtlas(trigger.side, device))
			trigger.glyph:Set(trigger.spot, trigger.glyph.state, device)
			if trigger.double then
				trigger.twin:Set(trigger.spot, "focus", device)
			end
		end
	end
	for _, slot in ipairs(Bar.extras and Bar.extras.actions or {}) do
		slot.keys:Set(slot.info.keys, "normal", device)
	end
	for _, shoulder in ipairs(Bar.extras and Bar.extras.shoulders or {}) do
		if shoulder.glyph.spot then
			shoulder.glyph:Set(shoulder.glyph.spot, "normal", device)
		end
	end
	if Bar.extras then
		Bar.Plaque(held or "", device)
	end
end
Bar.Glyphs = Glyphs

-- An atlas drawn, flipped left to right if asked. (SetTexCoord after SetAtlas counts from the whole file,
-- docs/facts/look.md: a flip is cut from the atlas's own place in its file, C_Texture.GetAtlasInfo.) A picture
-- that keeps its shape is always drawn the same way, its file and its own corners, flipped or not: a texture
-- that once held a flipped cut and is then given SetAtlas can keep the old corners (seen in the game, 17 Dec:
-- the left gryphon broke after a switch of bar layout). stretch: a picture tiled or stretched, drawn by name.
function Bar.ArtTexture(texture, atlas, flip, stretch)
	local info = not stretch and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
	if info and info.file then
		texture:SetTexture(info.file)
		if flip then
			texture:SetTexCoord(info.rightTexCoord, info.leftTexCoord, info.topTexCoord, info.bottomTexCoord)
		else
			texture:SetTexCoord(info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord)
		end
	else
		texture:SetTexCoord(0, 1, 0, 1)
		texture:SetAtlas(atlas)
	end
end

-- A frame of nine parts (Core/BarLayouts.lua M.FRAME_PARTS: { atlas, w, h }): the corners at their own size,
-- the edges stretched between them ("_" atlases tiled across, as the game's keyboard bar draws them), the
-- middle inset under them. size: the piece's, so the edges grow with it.
local NINE_POINTS = {
	topLeft = { "TOPLEFT" }, topRight = { "TOPRIGHT" }, bottomLeft = { "BOTTOMLEFT" }, bottomRight = { "BOTTOMRIGHT" },
	top = { "TOPLEFT", "topLeft", "TOPRIGHT", "TOPRIGHT", "topRight", "TOPLEFT" },
	bottom = { "BOTTOMLEFT", "bottomLeft", "BOTTOMRIGHT", "BOTTOMRIGHT", "bottomRight", "BOTTOMLEFT" },
	left = { "TOPLEFT", "topLeft", "BOTTOMLEFT", "BOTTOMLEFT", "bottomLeft", "TOPLEFT" },
	right = { "TOPRIGHT", "topRight", "BOTTOMRIGHT", "BOTTOMRIGHT", "bottomRight", "TOPRIGHT" },
}
local NINE_ORDER = { "center", "topLeft", "topRight", "bottomLeft", "bottomRight", "top", "bottom", "left", "right" }
function Bar.NineSlice(frame, nine, size)
	size = size or 1
	-- (Corners never larger than half the frame: two that overlap would leave the edges between them a
	-- negative length. Classic's rows, 56 high, have the Diamond Frame's corners at 28, not 40.)
	local most = 0
	for _, key in ipairs({ "topLeft", "topRight", "bottomLeft", "bottomRight" }) do
		most = math.max(most, nine[key][2], nine[key][3])
	end
	local w, h = frame:GetWidth() or 0, frame:GetHeight() or 0
	if most > 0 and w > 0 and h > 0 then
		size = math.min(size, math.min(w, h) / 2 / most)
	end
	frame.parts = frame.parts or {}
	local parts = frame.parts
	for index, key in ipairs(NINE_ORDER) do -- (corners before the edges hung from them)
		local info = nine[key]
		local part = parts[key]
		if not part then
			part = frame:CreateTexture(nil, key == "center" and "BACKGROUND" or "BORDER", nil, index <= 5 and 1 or 0)
			parts[key] = part
		end
		local atlas = info[1]
		part:SetAtlas(atlas)
		part:ClearAllPoints()
		if key == "center" then
			local inset = (info.inset or 0) * size
			part:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
			part:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
			part:SetAlpha(info.alpha or 1)
		else
			local at = NINE_POINTS[key]
			if #at == 1 then
				part:SetSize(info[2] * size, info[3] * size)
				part:SetPoint(at[1], frame, at[1])
			else
				part:SetPoint(at[1], parts[at[2]], at[3])
				part:SetPoint(at[4], parts[at[5]], at[6])
				if info[3] then
					part:SetHeight(info[3] * size)
				else
					part:SetWidth(info[2] * size)
				end
			end
			part:SetHorizTile(atlas:sub(1, 1) == "_")
			part:SetVertTile(atlas:sub(1, 1) == "!")
		end
		part:Show()
	end
end

-- Art pieces: the game's own pictures from the gallery, never taking a press or the mouse.
function PlaceArt(layout)
	for _, art in ipairs(arts) do
		art:Hide()
		artPool[art.key] = artPool[art.key] or {}
		table.insert(artPool[art.key], art)
	end
	wipe(arts)
	local level = root:GetFrameLevel() or 1
	for _, piece in ipairs(layout.pieces) do
		local entry = piece.kind == "art" and Layouts.ArtOf(piece.art)
		if entry and piece.shown ~= "hidden" then
			-- (One picture to a frame: a frame is never handed from one picture to another.)
			local art = artPool[piece.art] and table.remove(artPool[piece.art], 1)
			if not art then
				art = CreateFrame("Frame", nil, root)
				UI.Name(art, "bar.art", "overhang")
				art.texture = art:CreateTexture(nil, "ARTWORK")
				art.texture:SetAllPoints()
			end
			local size = piece.size or 1
			art.key, art.piece = piece.art, piece
			local w, h = piece.w or entry.w, piece.h or entry.h
			-- (A picture that doesn't stretch keeps the game's own shape: its height, and the width the atlas has
			-- for it.)
			local info = not entry.stretch and entry.atlas and C_Texture and C_Texture.GetAtlasInfo
				and C_Texture.GetAtlasInfo(entry.atlas)
			if info and (info.width or 0) > 0 and (info.height or 0) > 0 then
				w = h * info.width / info.height
			end
			art:SetSize(w * size, h * size)
			art:ClearAllPoints()
			art:SetPoint("CENTER", root, "CENTER", piece.x or 0, piece.y or 0)
			art:SetFrameLevel(piece.order == "front" and level + 20 or level)
			if entry.nine then
				art.texture:Hide()
				Bar.NineSlice(art, entry.nine, size)
			else
				if art.parts then
					for _, part in pairs(art.parts) do
						part:Hide()
					end
				end
				art.texture:Show()
				Bar.ArtTexture(art.texture, entry.atlas, piece.flip, entry.stretch)
				-- (A three-part picture, the divider: a cap past each end of its middle, as wide as it.)
				if entry.caps then
					if not art.caps then
						art.caps = { top = art:CreateTexture(nil, "ARTWORK", nil, 1), bottom = art:CreateTexture(nil, "ARTWORK", nil, 1) }
						art.caps.top:SetPoint("BOTTOM", art, "TOP")
						art.caps.bottom:SetPoint("TOP", art, "BOTTOM")
					end
					for side, cap in pairs(art.caps) do
						cap:SetAtlas(entry.caps[side])
						cap:SetSize(w * size, entry.caps.h * size * w / entry.caps.w)
					end
				end
			end
			art:SetAlpha(piece.alpha or 1)
			art:Show()
			table.insert(arts, art)
		end
	end
end
Bar.arts = arts

-- The bar's box on the screen: its view's, and how much it is shrunk to fit a smaller screen. A bar layout
-- wider or taller than the screen is shrunk as one, never cut off (the design doc's "A bar layout on another
-- screen"); on a screen it fits it is as the player sized it.
-- While Customize Bar is open the fit is held where it was when it opened: moving a piece far out never
-- shrinks the bar under the pointer (in game, 17 Dec); the new fit comes once it closes.
local heldFit
function Bar.ScreenFit(view, scale)
	local span = view.size.span or view.size
	local fit = (UI.FitScale("bar.screen", span[1] * scale, span[2] * scale))
	if ns.ScreenIsOpen and ns.ScreenIsOpen("Customize Bar") then
		heldFit = heldFit or fit
		return heldFit
	end
	heldFit = nil
	return fit
end

-- How far the bar keeps over the experience bar at its start place, in screen units.
Bar.CLEAR = 6

-- Where the bar sits and how big: bottom middle by default; once Edit Mode moves it, its
-- middle is ns.db.bar.at, from the middle of the screen.
function Bar.Place()
	if not root then
		return
	end
	-- (The bar layout: its faces, art and extras are drawn again only when it changed.)
	local view = Bar.Layout()
	if view ~= built or builtRevision ~= Layouts.revision or builtBinding ~= binding then
		Build(view)
	end
	root:SetSize(view.size[1], view.size[2])
	root:ClearAllPoints()
	local scale = Set("scale")
	scale = scale * Bar.ScreenFit(view, scale)
	local at = Set("at")
	local edges = view.size.edges
	if at then
		-- (Its bottom edge stays where the player put it, whatever bar layout is drawn: the place is the
		-- account's, the bar layout each character's own. at.low is the bottom edge of the bar layout it was
		-- put with, from its middle, in the bar's own units; a place from before has it filled from the bar
		-- layout drawn now.)
		if type(at.low) ~= "number" then
			at.low = edges.bottom
		end
		at = { x = at.x or 0, y = (at.y or 0) + (at.low - edges.bottom) * scale }
	else
		-- (Until Edit Mode moves it, it sits where the game's bar is: the same middle, so every part
		-- lines up with the game's, flyouts too.)
		local game = ns.Game.Bar()
		if game and game.GetNumPoints and game:GetNumPoints() > 0 and game:GetCenter() then
			local x, y = ns.MiddleOf(game)
			at = { x = x, y = y }
		end
	end
	-- (Never over the experience bar under it, at its own place: on a new character the account's places
	-- met a taller bar layout than the one they were made with, and the bar reached down over it, in game
	-- 18 Dec; a first login has nothing moved, and the bar layout may be taller than the game's bar.)
	local px, py, pw, ph
	if UI.ProgressBars and UI.ProgressBars.OwnBox then
		px, py, pw, ph = UI.ProgressBars.OwnBox()
	end
	if px then
		-- (With no game bar: its box's bottom Set("y") over the screen's, in the bar's own units.)
		local x = at and at.x or (Set("x") or 0) * scale
		local y = at and at.y or (-UIParent:GetHeight() / 2 + ((Set("y") or 0) + view.size[2] / 2) * scale)
		local left, right = x + edges.left * scale, x + edges.right * scale
		local clear = py + ph / 2 + Bar.CLEAR
		local bottom = y + edges.bottom * scale
		if py < y and left < px + pw / 2 and right > px - pw / 2 and bottom < clear then
			at = { x = x, y = y + clear - bottom }
		end
	end
	if at then
		root:SetPoint("CENTER", UIParent, "CENTER", at.x / scale, at.y / scale)
	else
		root:SetPoint("BOTTOM", UIParent, "BOTTOM", Set("x"), Set("y"))
	end
	root:SetScale(scale)
	root:SetShown(Bar.Wanted())
	-- (The experience bar on its place again once the bar's size and fit are set: laid only from the extras'
	-- places it kept the size before the fit, on a screen narrower than the bar.)
	if UI.ProgressBars and UI.ProgressBars.Place then
		UI.ProgressBars.Place()
	end
	-- (The menu and bag buttons over their places: UI/BarButtons.lua, after a fight if in one.)
	if UI.BarButtons then
		UI.BarButtons.Follow()
	end
end

-- Whether the bar shows now: Edit Mode's Show (Always, In Combat, Out of Combat). There is no way
-- to switch it off while FamiliarPad is on (the author, 12 Dec 10:09 AM: the bar is "the meat and
-- potatoes" of FamiliarPad; Show Bar Off, flipped by one D-pad press, left his buttons FamiliarPad's under
-- the game's own bar). Turning the add-on off is the way to have the game's bar.
function Bar.Wanted()
	if not life.on then
		return false
	end
	local when = Set("when") or "always"
	if when == "always" or Bar.live then -- (its settings pages show it whatever Edit Mode's Show says)
		return true
	end
	return (when == "combat") == (fighting or InCombatLockdown())
end

-- The game's own bar: see-through while FamiliarPad's shows (its alpha survives the game
-- showing it again after the spellbook's Bind). Never hidden or moved, so nothing taints.
--
-- FamiliarPad's bar is the whole of Forever's: what the game's bar would show, FamiliarPad's shows in
-- its place. Forever's override bars (the targeting bars on LB and RB, shortcuts, stance,
-- vehicle) are drawn on FamiliarPad's bar for the layer they cover (MirrorSlot), and so are the
-- shoulder buttons' icons and the class action buttons (Extras below). The game's stay
-- see-through, and FamiliarPad's bar sits where the game's is, so the game's flyouts (which open
-- from its own buttons) open in the right place.
local hooked = {}
local RefreshSoon -- (set below: now, and again a moment later, once the game has redrawn its own)
local function Hook(frame, ...)
	if frame and frame.HookScript and not hooked[frame] then
		hooked[frame] = true
		for _, script in ipairs({ ... }) do
			life.HookScript(frame, script, function() RefreshSoon() end)
		end
	end
end

-- The game's bar for a layer: the bar a press goes to now.
local function LayerOfGameBar(bar)
	local unit = ns.Game.PageUnit()
	local own = unit and unit.actionBars
	if own then
		for key, layer in pairs({ topBar = "", leftBar = "LT", rightBar = "RT", bottomBar = "LTRT" }) do
			if own[key] == bar then
				return layer
			end
		end
	end
	return bar and ns.OverrideLayer and ns.OverrideLayer(bar) or nil
end

function Bar.GameBar()
	local game = ns.Game.Bar()
	if not game or InCombatLockdown() then
		return
	end
	-- (With the game's Gamepad mode off, the game's bar is the game's again.)
	local alpha = (Set("hideGame") and life.on) and 0 or 1
	if game:GetAlpha() ~= alpha then
		Try("game bar alpha", function() game:SetAlpha(alpha) end)
		ns.Log("bar", "game's bar alpha %d", alpha)
	end
	-- (An override bar or class action button showing or hiding changes what FamiliarPad's shows.)
	for _, bar in ipairs(ns.OverrideBars and ns.OverrideBars() or {}) do
		Hook(bar, "OnShow", "OnHide")
	end
	local unit = game.PageUnit
	if unit then
		Hook(unit.LeftClassAction, "OnShow", "OnHide")
		Hook(unit.RightClassAction, "OnShow", "OnHide")
	end
	if not hooked.shoulders and game.SetShoulderIcons then
		hooked.shoulders = true
		life.Hook(game, "SetShoulderIcons", function() Bar.Extras() end)
		if game.UpdateShoulderHighlight then
			life.Hook(game, "UpdateShoulderHighlight", function() Bar.Extras() end)
		end
	end
	-- (The game's own face buttons change their icons: what Interact would do, Back on a
	-- flight, the flash while attacking.)
	if not hooked.face then
		hooked.face = true
		for _, method in ipairs({ "UpdateInteractIcons", "UpdateBackIcons", "RefreshAttackFlash" }) do
			if game[method] then
				life.Hook(game, method, function() Bar.Face() end)
			end
		end
	end
	-- (A press of a button FamiliarPad hasn't taken goes through the game's bar: the game says
	-- which, down and up. The slot shows pressed for as long as it is down, as the game's.)
	if not hooked.press and game.PressActionButton then
		hooked.press = true
		life.Hook(game, "PressActionButton", function(_, index, _, down)
			local spot = Bar.SLOTS[index]
			if not spot then
				return
			end
			local layer
			if down then
				local unit = game.PageUnit
				local active = unit and unit.GetActiveBar and unit:GetActiveBar()
				-- (The game's bar in use is stale while a trigger's key is FamiliarPad's.)
				local stale = ns.DoubleTapBound("LT") or ns.DoubleTapBound("RT")
				layer = (not stale and LayerOfGameBar(active)) or Bar.HeldLayer()
			end
			Bar.Press(layer, spot, down and true or false)
		end)
	end
end

-- The shoulder buttons' icons above the Button bar and the class action buttons below the
-- LT + RT bar, in Forever's places (mainactionbarframe.xml: the shoulders 108 out and 42 up
-- from the top bar's middle; the class actions 138 out and 50 down from the bottom bar's, their
-- LB + LT / RB + RT prompts 30 lower).
local extras
local SHOULDERS = {
	{ key = "Left", spot = "lb", point = "BOTTOMRIGHT", x = -108, bg = "gamepad-targeting-left-shoulder-bg",
		lit = "gamepad-targeting-left-shoulder-pressed", icon = "gamepad-targeting-friendly" },
	{ key = "Right", spot = "rb", point = "BOTTOMLEFT", x = 108, bg = "gamepad-targeting-right-shoulder-bg",
		lit = "gamepad-targeting-right-shoulder-pressed", icon = "gamepad-targeting-hostile" },
}
local SHOULDER_SLOT = 28 -- (inside the game's shoulder picture, 50 by 45)
local PLAQUE = { "lb", "lt", "rt", "rb" }
local CLASS_ACTIONS = {
	{ key = "LeftClassAction", x = -138, keys = { "lb", "lt" } },
	{ key = "RightClassAction", x = 138, keys = { "rb", "rt" } },
}

-- (Each extra is a piece of the bar layout: a holder at its place, sized with it, hidden with it. Its
-- parts sit round the holder's middle as they sat round their set's bar in Forever's places.)
local function Holder(name)
	local holder = CreateFrame("Frame", nil, root)
	UI.Name(holder, name, "overhang")
	holder:SetSize(1, 1)
	return holder
end

local function MakeExtras()
	extras = { shoulders = {}, actions = {} }
	Bar.extras = extras
	local shoulders = Holder("bar.shoulders")
	extras.shouldersHolder = shoulders
	for _, info in ipairs(SHOULDERS) do
		local shoulder = {}
		shoulder.bg = shoulders:CreateTexture(nil, "BACKGROUND", nil, -1)
		shoulder.bg:SetAtlas(info.bg, true)
		shoulder.bg:SetPoint(info.point, shoulders, "CENTER", info.x, 42)
		shoulder.icon = shoulders:CreateTexture(nil, "BACKGROUND")
		shoulder.icon:SetAtlas(info.icon, true)
		shoulder.icon:SetPoint("CENTER", shoulder.bg)
		-- (What a tap of the shoulder does, when it is something else than the default: a real
		-- slot, so its cooldown, its press, grey when it can't be used, its cast and its glow show
		-- as on any other. A bare picture showed none of it: the author, 11 Dec 8:43 AM.)
		shoulder.own = Slot.Make(shoulders, nil, false)
		UI.Name(shoulder.own, "bar.shoulder", "overhang")
		Slot.Size(shoulder.own, SHOULDER_SLOT, "rest")
		shoulder.own:SetPoint("CENTER", shoulder.bg)
		shoulder.own.shoulder = info.spot
		shoulder.own:Hide()
		-- (Nothing on the tap: the pad's own picture of the shoulder (L1, LB), as an empty slot shows
		-- its button's (the author, 14 Dec: "it shows like an X or an O"). The game has no empty-slot
		-- art for a shoulder, so it is the same picture the bar draws under LT's and RT's sets.)
		-- (Nothing on it: the shoulder's name alone, L1 or LB, as the game's empty face slots carry
		-- their letter in the slot with no button drawn round it. The game's own L1 / LB pictures
		-- all come in a button of their own (gamepad-ps-triggerl1, gamepad-ps-32x-l1,
		-- Gamepad_Ltr_LShoulder_64), which read as a button on a button (the author, 14 Dec: "I just
		-- want the label"), and it has no empty-slot art for a shoulder.)
		shoulder.glyph = CreateFrame("Frame", nil, shoulders)
		UI.Name(shoulder.glyph, "bar.shoulderglyph")
		shoulder.glyph:SetSize(SHOULDER_SLOT, SHOULDER_SLOT)
		shoulder.glyph:SetPoint("CENTER", shoulder.bg)
		shoulder.glyph.name = shoulder.glyph:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
		shoulder.glyph.name:SetPoint("CENTER")
		shoulder.glyph.name:SetTextColor(0.72, 0.72, 0.72)
		shoulder.glyph.Set = function(label, spot, _, device)
			label.spot = spot
			label.name:SetText(ns.SpotName(spot, device))
			return label
		end
		shoulder.glyph:Hide()
		shoulder.lit = shoulders:CreateTexture(nil, "OVERLAY")
		shoulder.lit:SetAtlas(info.lit, true)
		shoulder.lit:SetPoint("CENTER", shoulder.bg)
		shoulder.lit:Hide()
		shoulder.info = info
		table.insert(extras.shoulders, shoulder)
	end
	local size = Bar.CIRCLE.held
	local actions = Holder("bar.classactions")
	extras.actionsHolder = actions
	for _, info in ipairs(CLASS_ACTIONS) do
		-- (The holder is as big as what it holds: the slot, and the two buttons' pictures with
		-- their middle 30 under the slot's.)
		local holder = CreateFrame("Frame", nil, actions)
		UI.Name(holder, "bar.classaction", "overhang")
		holder:SetSize(64, size / 2 + 30 + 12)
		holder:SetPoint("TOP", actions, "CENTER", info.x, -50 + size / 2)
		local slot = Slot.Make(holder, nil, false)
		slot:SetPoint("TOP", holder, "TOP")
		Slot.Size(slot, size, "rest")
		slot.shadow:SetPoint("TOPLEFT", -4, 4)
		slot.shadow:SetPoint("BOTTOMRIGHT", 4, -4)
		slot.keys = UI.GlyphRow(holder, 24)
		slot.keys:SetPoint("BOTTOM", holder, "BOTTOM")
		slot.info = info
		slot.holder = holder
		table.insert(extras.actions, slot)
	end
	-- The held buttons' plaque (Gryphon Row's): L1, L2, R2, R1 in a frame of the game's keyboard bar, each
	-- lit while it is held.
	local plaque = Holder("bar.plaque")
	extras.plaqueHolder = plaque
	plaque:SetSize(4 * 26 + 3 * 4 + 24, 36)
	Bar.NineSlice(plaque, Layouts.FRAME_PARTS, 0.7)
	extras.plaque = {}
	for index, spot in ipairs(PLAQUE) do
		local glyph = UI.Glyph(plaque, 24)
		glyph:SetPoint("CENTER", plaque, "CENTER", (index - 2.5) * 30, 0)
		glyph.spot = spot
		table.insert(extras.plaque, glyph)
	end
	-- Menu Buttons and Bag Buttons: their place on the bar, as wide as the piece says. The buttons are
	-- UI/BarButtons.lua's, put over these holders after the bar is placed.
	extras.menuHolder = Holder("bar.menu")
	extras.menuHolder:SetHeight(40)
	extras.bagsHolder = Holder("bar.bags")
	extras.bagsHolder:SetHeight(32)
	-- The Experience Bar: FamiliarPad's own experience bar (UI/ProgressBars.lua) sits on this, as wide as the
	-- piece, its bar at the bottom.
	extras.experienceHolder = Holder("bar.experience")
	extras.experienceHolder:SetHeight(EXPERIENCE_H)
end

-- Which held buttons light the plaque: each while it is down (a trigger set held, or a shoulder).
local PLAQUE_LIT = {
	lt = { LT = true, LTRT = true, LTLT = true },
	rt = { RT = true, LTRT = true, RTRT = true },
}
function Bar.Plaque(layer, device)
	for _, glyph in ipairs(extras and extras.plaque or {}) do
		local lit
		if glyph.spot == "lb" or glyph.spot == "rb" then
			lit = shoulderDown[glyph.spot] == true
		else
			lit = PLAQUE_LIT[glyph.spot][Shown(layer)] == true
		end
		local state = lit and "focus" or "normal"
		if glyph.state ~= state or device then
			glyph:Set(glyph.spot, state, device or ns.DeviceType())
			glyph.state = state
		end
		glyph:SetAlpha(lit and 1 or 0.6)
	end
end

-- Where the extras sit, from the bar layout's extra pieces (one that isn't there is hidden).
function PlaceExtras(layout)
	if not extras then
		return
	end
	local place = {}
	for _, piece in ipairs(layout.pieces) do
		if piece.kind == "extra" then
			place[piece.id] = piece
		end
	end
	for id, holder in pairs({ shoulders = extras.shouldersHolder, classActions = extras.actionsHolder,
		plaque = extras.plaqueHolder, menu = extras.menuHolder, bags = extras.bagsHolder,
		experience = extras.experienceHolder }) do
		local piece = place[id]
		local size = piece and piece.size or 1
		holder:SetScale(size)
		holder:ClearAllPoints()
		holder:SetPoint("CENTER", root, "CENTER", (piece and piece.x or 0) / size, (piece and piece.y or 0) / size)
		if piece and piece.w and (id == "menu" or id == "bags" or id == "experience") then
			holder:SetWidth(piece.w)
		end
		if id == "experience" then
			holder:SetHeight(piece and piece.h or EXPERIENCE_H)
		end
		holder:SetShown(piece ~= nil and not piece.hidden)
	end
	extras.place = place
	if UI.ProgressBars and UI.ProgressBars.Place then
		UI.ProgressBars.Place() -- (the experience bar follows its place on the bar, or leaves it)
	end
end

-- The spot the bar layout in use offers the experience bar, while it has one (nil otherwise). Whether the
-- experience bar sits on it is its own Place setting (UI/ProgressBars.lua), never the bar layout's.
function Bar.ExperiencePlace()
	local holder = extras and extras.experienceHolder
	if holder and holder:IsShown() then
		return holder
	end
end

function Bar.Extras()
	if not extras then
		return
	end
	Bar.Plaque(Bar.HeldLayer())
	local unit = ns.Game.PageUnit()
	for _, shoulder in ipairs(extras.shoulders) do
		local key = shoulder.info.key
		local gameIcon = unit and unit[key .. "ShoulderIcon"]
		local atlas = gameIcon and gameIcon.GetAtlas and gameIcon:GetAtlas()
		if atlas then
			shoulder.icon:SetAtlas(atlas, true)
		end
		local lit = unit and unit[key .. "ShoulderHighlight"]
		shoulder.lit:SetShown(lit ~= nil and lit:IsShown() == true)
		local shown = unit == nil or not unit[key .. "ShoulderBackground"] or unit[key .. "ShoulderBackground"]:IsShown()
		-- (FamiliarPad's own targeting: the slot shows what a tap of the shoulder does now. Its
		-- default: the game's own picture. Something else put there: that action's. Nothing: the
		-- game's shoulder button still shows with the shoulder's own picture (L1, LB), as an empty
		-- slot shows its button's (Show Empty Slots), never the targeting picture for a tap that no
		-- longer targets (the author, 9 Dec: the pictures
		-- stayed after he moved the actions off; 13 Dec: the L1 and R1 buttons themselves must
		-- show, as on the game's bar).)
		-- (A trigger set held: the shoulder shows what that set's press of it does, as every
		-- other slot on the bar does (the author, 14 Dec: R2 + R1 bound, R2 held, the R1 button
		-- showed nothing). Those presses are FamiliarPad's whoever does the bare tap's targeting.)
		local own, empty
		local layer = Bar.HeldLayer()
		if layer ~= "" or (ns.OwnTargeting and ns.OwnTargeting()) then
			local action = Bar.Shows(layer, shoulder.info.spot)
			empty = action == nil
			shown = not empty or Set("empty") or binding
			own = action and (layer ~= "" or not action.default) and action or nil
		end
		shoulder.layer = layer
		shoulder.bg:SetShown(shown and true or false)
		shoulder.icon:SetShown(shown and not own and not empty or false)
		if shown and empty then
			shoulder.glyph:Set(shoulder.info.spot, "normal", ns.DeviceType())
		end
		shoulder.glyph:SetShown(shown and empty or false)
		if own then
			local text = own.kind == "command" and (SHORT[own.name] or (ns.ActionText(own):match("^%S+") or ""):sub(1, 5)) or nil
			Slot.Fill(shoulder.own, own, text, ns.HoldAction(layer, shoulder.info.spot))
			Slot.Alert(shoulder.own, LitUp(shoulder.own.spell))
		elseif shoulder.own.kind or shoulder.own.action then
			Slot.Fill(shoulder.own, nil)
		end
		shoulder.own:SetShown(own ~= nil)
	end
	for _, slot in ipairs(extras.actions) do
		local button = unit and unit[slot.info.key]
		local shows = button ~= nil and button:IsShown() == true
		slot.holder:SetShown(shows)
		if shows then
			Slot.Mirror(slot, button)
		end
	end
end

-- A press, for as long as the button is down: the slot of the bar it went to. The release
-- puts back the slot that went down, whatever is held by then. (Press Time: at least that long.)
local down = {}
local function Release(spot, entry)
	if down[spot] ~= entry then
		return
	end
	down[spot] = nil
	for _, each in ipairs(entry.list) do
		Slot.Press(each.slot, false)
		PlaceSlot(each.bar, each.slot, each.bar.state or "rest")
	end
end

-- A shoulder's release can be lost: a window that takes the pad's keys (the bags, the chat
-- keyboard) opened while it was held, so the release went to that window (the author, 9 Dec: L1 + R1
-- + the bags left the bar on the L1 + R1 layout). While a shoulder is marked held the pad
-- itself is asked, ten times a second; one that is up by then is let go here too.
local SHOULDER_KEY = { lb = "PADLSHOULDER", rb = "PADRSHOULDER" }
local shoulderWatch
local function WatchShoulders()
	for spot, key in pairs(SHOULDER_KEY) do
		if shoulderDown[spot] and not Bar.quick and PadDown(key, true) == false then
			ns.Log("bar", "%s is up on the pad, its release never came: let go", key)
			Bar.Press("", spot, false)
		end
	end
	if shoulderWatch and not (shoulderDown.lb or shoulderDown.rb) then
		shoulderWatch:Cancel()
		shoulderWatch = nil
	end
end

-- Any other button's release can be lost the same way (in game 18 Dec: Gryphon Row's D-pad Left stayed
-- pressed, its slot smaller and lower, after a cast): while a slot is shown pressed the pad is asked ten
-- times a second, and a button that is up by then, past Press Time, is let go.
local SPOT_KEY = {}
for _, info in ipairs(ns.SPOTS) do
	SPOT_KEY[info.spot] = info.key
end
local pressWatch
local function WatchPresses()
	for spot, entry in pairs(down) do
		local key = SPOT_KEY[spot]
		local held = (Set("pressTime") or 0) - (GetTime() - entry.at)
		if key and not SHOULDER_KEY[spot] and held <= 0 and PadDown(key, true) == false then
			ns.Log("bar", "%s is up on the pad, its release never came: let go", key)
			Release(spot, entry)
		end
	end
	if pressWatch and not next(down) then
		pressWatch:Cancel()
		pressWatch = nil
	end
end
Bar.WatchPresses = WatchPresses

function Bar.Press(layer, spot, isDown)
	-- (A shoulder layer's buttons are on the Button bar. A shoulder of FamiliarPad's going down or
	-- up changes what that bar shows.)
	if ns.SHOULDER_SPOT[layer or ""] then
		layer = ""
	end
	local asked = layer -- (a Double Tap set: its own face's slots too, Cross Hotbar's)
	layer = DOUBLE_TAP_SIDE[layer or ""] or layer
	if (spot == "lb" or spot == "rb") and (shoulderDown[spot] or false) ~= isDown then
		shoulderDown[spot] = isDown or nil
		if isDown and not shoulderWatch then
			shoulderWatch = life.Ticker(0.1, WatchShoulders)
		end
		if root then
			for _, bar in ipairs(faces) do
				for _, slot in pairs(bar.slots) do
					if SlotLayer(bar, slot) == "" then
						FillSlot(slot, "")
					end
				end
			end
			-- (A group of a shoulder set, While Held: it comes and goes with the shoulder.)
			Bar.Update(true)
		end
	end
	-- (A shoulder's own tap shows its press on its slot above the bar.)
	for _, shoulder in ipairs(extras and extras.shoulders or {}) do
		if shoulder.info.spot == spot and layer == "" then
			Slot.Press(shoulder.own, isDown and shoulder.own.action ~= nil)
		end
	end
	local entry = down[spot]
	if isDown then
		if entry then
			Release(spot, entry)
		end
		-- (Every slot of that button on that set, wherever the bar layout put it.)
		local list = {}
		for _, bar in ipairs(faces) do
			for _, slot in pairs(bar.slots) do
				local shows = slot.button and slot.button.shows or bar.layer
				if layer and slot.spot == spot and (shows == layer or (shows == asked and asked ~= layer)) then
					list[#list + 1] = { bar = bar, slot = slot }
				end
			end
		end
		if #list == 0 then
			return
		end
		entry = { list = list, at = GetTime() }
		down[spot] = entry
		if not pressWatch then
			pressWatch = life.Ticker(0.1, WatchPresses)
		end
		for _, each in ipairs(list) do
			Slot.Press(each.slot, true)
			PlaceSlot(each.bar, each.slot, each.bar.state or "rest")
		end
	elseif entry then
		local stretch = UI.Live and UI.Live.Stretch and UI.Live.Stretch() or 1
		local left = (Set("pressTime") or 0) * stretch - (GetTime() - entry.at)
		if left > 0 then
			life.After(left, function() Release(spot, entry) end)
		else
			Release(spot, entry)
		end
	end
end

-- The spellbook's Bind: the game shows GamepadActionBarEditFrame with its own copy of the bar
-- while it waits for a button. Its bar goes see-through and this one lights up.
local function Binding(on, quick)
	if not quick and (not Set("bindHere") or not life.on) then
		on = false
	end
	local opened = (Bar.binding or false) ~= (on or false)
	binding = on
	Bar.binding = on or nil
	if opened and not InCombatLockdown() then
		Bar.Place()
	end
	local edit = ns.Game.EditFrame()
	if not quick and edit and edit.PageUnit and not InCombatLockdown() then
		Try("bind bar alpha", function() edit.PageUnit:SetAlpha(on and 0 or 1) end)
	end
	root:SetFrameStrata(on and "DIALOG" or "MEDIUM")
	if on then
		root:Show()
	else
		root:SetShown(Bar.Wanted())
	end
	ns.Log("bar", "%s %s", quick and "Quick Bind" or "spellbook Bind", on and "waiting" or "done")
	Bar.Refresh()
end
Bar.Binding = Binding

-- Quick Bind (UI/QuickBind.lua): the bar lights as it does for the spellbook's Bind, on top of
-- everything, every slot shown, and shows the layer it is told (the pad's keys are Quick
-- Bind's then, so the game's own modifiers hear nothing). nil ends it.
local QUICK_TRIGGERS = { LT = "LT", RT = "RT", LTRT = "LTRT", LTLT = "LT", RTRT = "RT" }
function Bar.Quick(layer)
	if not root then
		return
	end
	-- (A Double Tap set: its trigger's bar shows it, as in play.)
	Bar.DoubleTap(DOUBLE_TAP_SIDE[layer or ""] and layer or ns.DoubleTapHeld and ns.DoubleTapHeld() or nil)
	local was = Bar.quick
	Bar.quick = layer
	Bar.demo = layer and (QUICK_TRIGGERS[layer] or "") or nil
	shoulderDown.lb = (layer == "LB" or layer == "LBRB") or nil
	shoulderDown.rb = (layer == "RB" or layer == "LBRB") or nil
	if (was ~= nil) ~= (layer ~= nil) then
		Binding(layer ~= nil, true)
	else
		Bar.Refresh()
	end
	Bar.Update(true)
end
-- The slot a button has on the bar (a shoulder layer's are on the Button bar), or nil.
function Bar.SlotOf(layer, spot)
	-- (A set's own face first, a Double Tap set's own included; else its trigger's; else nothing held's.)
	local bar = bars[layer or ""] or bars[QUICK_TRIGGERS[layer] or ""]
	return bar and (bar.slots[spot] or nil) or nil
end

-- Looking again -------------------------------------------------------------------------------
-- Each of the game's events redraws only what it changes: a cooldown event the swipes, a use
-- event the colours. Only a change of what a slot holds fills it again (Bar.Refresh).

-- Every slot that shows an action of FamiliarPad's or the crossbar's (not one mirrored from a game
-- button). only: just the slots holding this crossbar slot, or casting this spell.
local function Each(fn, key, value)
	if not root then
		return
	end
	for _, bar in ipairs(faces) do
		for _, slot in pairs(bar.slots) do
			if not slot.mirrored and (key == nil or slot[key] == value) then
				fn(slot)
			end
		end
	end
	-- (A shoulder's own tap, above the Button bar.)
	for _, shoulder in ipairs(extras and extras.shoulders or {}) do
		local slot = shoulder.own
		if slot.action and (key == nil or slot[key] == value) then
			fn(slot)
		end
	end
end

-- Slots mirrored from a game button are drawn again from it.
local function Mirrors()
	if not root then
		return
	end
	EachSlot(function(slot, layer)
		if slot.mirrored then
			FillSlot(slot, layer)
		end
	end)
	Bar.Extras()
end

-- The game's own face buttons changed their look (the Button bar's round slots).
function Bar.Face()
	if not root then
		return
	end
	EachSlot(function(slot, layer, bar)
		if slot.mirrored and not (ns.LayerCover and ns.LayerCover(bar.layer)) then
			FillSlot(slot, layer)
		end
	end)
	Wake()
end

-- Range: the game says when a crossbar slot's range changes (ACTION_RANGE_CHECK_UPDATE, for
-- the slots it is asked to watch). A spell that isn't on the crossbar is asked about every
-- 0.2 s, only while there's a target. Nothing runs every frame while nothing changes.
local rangeWait = 0
local function Polled()
	if not UnitExists("target") then
		return false
	end
	for _, bar in ipairs(faces) do
		for _, slot in pairs(bar.slots) do
			if slot.kind == "spell" and not slot.mirrored then
				return true
			end
		end
	end
	return false
end

local polled = false
local function Needed()
	return #fades > 0 or Slot.Flashing() or polled
end

local function OnUpdate(self, elapsed)
	RunFades(elapsed)
	Slot.Tick(elapsed)
	if polled then
		rangeWait = rangeWait - elapsed
		if rangeWait <= 0 then
			rangeWait = 0.2
			Each(Slot.Range, "kind", "spell")
		end
	end
	if not Needed() then
		self:SetScript("OnUpdate", nil)
	end
end

function Wake()
	if not root then
		return
	end
	polled = Polled()
	if Needed() and not root:GetScript("OnUpdate") then
		root:SetScript("OnUpdate", ns.Metered("Bar", OnUpdate))
	end
end

-- The game checks range only for slots it is asked to: every crossbar slot a bar shows. (Only
-- ever asked for, never called off: the game's own buttons ask for the same slots, and the
-- game keeps no count of who asked.)
local checking = {}
function RangeChecks()
	local enable = C_ActionBar and C_ActionBar.EnableActionRangeCheck
	if not enable then
		return
	end
	Each(function(slot)
		if not checking[slot.id] then
			checking[slot.id] = true
			enable(slot.id, true)
		end
	end, "kind", "action")
end

-- How far the {lb} and {rb} buttons reach past the bar's box, above and to each side, on the
-- screen: Edit Mode's box for the bar takes them in (the author, 14 Dec: they stood outside it).
-- The bar's own box stays as it is, so the windows and Quick Bind keep their room round it.
-- (The shoulder picture: 42 above the Button set's middle, 50 by 45, 108 out from it.)
function Bar.Reach()
	if not root or not extras then
		return 0, 0
	end
	local shown = false
	for _, shoulder in ipairs(extras.shoulders) do
		shown = shown or shoulder.bg:IsShown()
	end
	local piece = extras.place and extras.place.shoulders
	if not (shown and piece and extras.shouldersHolder:IsShown()) then
		return 0, 0
	end
	local layout = Bar.Layout()
	local size = piece.size or 1
	local scale = root:GetScale() or 1
	local up = math.max(0, piece.y + (42 + 45) * size - layout.size[2] / 2)
	local side = math.max(0, math.abs(piece.x) + (108 + 50) * size - layout.size[1] / 2)
	return up * scale, side * scale
end

-- What the Live mark goes round: the bar.
function Bar.Box()
	return root
end

-- Live preview (UI/Live.lua). Interface › Bar: the bar shows while its page does. Interface ›
-- Set change: the bar plays the change by itself, a second held and a second not, so it is
-- seen without holding anything.
local demo
local livePart -- (Bar.LivePart sets it; Bar.Live clears it when Live Preview stops)
function Bar.Live(on, play)
	Bar.live = on or nil
	if not on then
		livePart = nil
	end
	if demo then
		demo:Cancel()
		demo = nil
	end
	Bar.demo = nil
	if on and play then
		demo = life.Ticker(1, function()
			Bar.demo = Bar.demo == "LT" and "" or "LT"
			Bar.Update(true)
			Wake()
		end)
	end
	Bar.Apply()
	Bar.Update(true)
end

-- Live Preview before and after (UI/Live.lua; board LiveBeforeAfter, the author OK'd 11 Dec 10:41 PM):
-- on Interface › Set change, only the part the row picked is about moves. The {lt} set stays
-- held and that part plays again each time Live asks (every 1.5 s); nothing else flashes, grows
-- or fades. part: "shadow", "flash", "glow", "glowOut", "press", or "held" (still: Before and Now
-- show it); nil: the whole change plays by itself again, as before.
function Bar.LivePart(part)
	livePart = part
	if not Bar.live then
		return
	end
	if part then
		if demo then
			demo:Cancel()
			demo = nil
		end
		Bar.demo = "LT"
		Bar.Update(false)
		Wake()
	else
		Bar.Live(true, true)
	end
end

-- The part, played once from its start (its own fade, from the settings now).
function Bar.LivePlay()
	if not (root and Bar.live and livePart) then
		return
	end
	local bar, trigger = bars.LT or bars[""], triggers.lt
	if not (bar and trigger) then
		return
	end
	if livePart == "shadow" then
		for _, slot in pairs(bar.slots) do
			Fade(slot.focus, 1, Set("shadowTo"), Set("shadowTime"))
		end
	elseif livePart == "flash" then
		Fade(trigger.top, 1, 0, Set("flashTime"))
	elseif livePart == "glow" then
		Fade(trigger.behind, Set("glowFrom"), Set("glowTo"), Set("glowIn"))
	elseif livePart == "glowOut" then
		Fade(trigger.behind, Set("glowTo"), 0, Set("glowOut"))
	elseif livePart == "press" then
		local slot = bar.slots.bottom
		if slot then
			Slot.Press(slot, true)
			PlaceSlot(bar, slot, bar.state or "held")
			local stretch = UI.Live and UI.Live.Stretch and UI.Live.Stretch() or 1
			life.After(math.max(Set("pressTime") or 0, 0.2) * stretch, function()
				Slot.Press(slot, false)
				PlaceSlot(bar, slot, bar.state or "held")
			end)
		end
	end
	Wake()
end

-- Interface › Bar's samples (the author, 12 Dec: Show Global Cooldown, Cast Effects, Spell Alerts and
-- Show Numbers for Cooldowns showed nothing in Live Preview): on one slot of the bar, played
-- again each time Live asks, as the setting has it now (Before and Now take turns on it).
--   gcd: the global cooldown's 1.5 s sweep, or none with Show Global Cooldown Off
--   cast: a 1.2 s cast crossing the slot and bursting, or nothing with Cast Effects Off
--   alert: the game's spell alert glow, or none with Spell Alerts Off
--   numbers: a 9 s cooldown, its seconds counted down as the game's Show Numbers for Cooldowns says
local SAMPLE_CAST = 1.2
local sampleSlot
function Bar.LiveSlot()
	local bar = bars and bars[""]
	if not (root and bar) then
		return nil
	end
	local best
	for _, spot in ipairs({ "bottom", "right", "left", "top" }) do
		local slot = bar.slots[spot]
		if slot and slot:IsShown() then
			if slot.action then
				return slot
			end
			best = best or slot
		end
	end
	return best or bar.slots.bottom
end
function Bar.LiveSample(kind)
	local slot = Bar.LiveSlot()
	if not slot then
		return nil
	end
	if sampleSlot and (sampleSlot ~= slot or kind == nil) then
		Slot.Alert(sampleSlot, false)
		Slot.CastEnd(sampleSlot)
		sampleSlot.cooldown:Clear()
		sampleSlot = nil
	end
	if not kind then
		return nil
	end
	sampleSlot = slot
	if kind == "gcd" then
		if Set("globalCooldown") ~= false then
			slot.cooldown:SetCooldown(GetTime(), 1.5)
		else
			slot.cooldown:Clear()
		end
	elseif kind == "cast" then
		Slot.CastEnd(slot)
		Slot.castEffects = Set("castEffects") ~= false
		Slot.CastStart(slot, "cast", SAMPLE_CAST)
		if slot.casting then
			life.After(SAMPLE_CAST, function()
				if sampleSlot == slot and slot.casting then
					Slot.CastStop(slot, true)
				end
			end)
		end
	elseif kind == "alert" then
		Slot.Alert(slot, Set("alerts") ~= false)
	elseif kind == "numbers" then
		slot.cooldown:SetCooldown(GetTime(), 9)
	end
	Wake()
	return slot
end

-- What the Watch mark rings for a part: { region, words } (words name it, buttons as tokens).
function Bar.LiveWatch(part)
	if not root then
		return nil
	end
	local bar, trigger = bars.LT or bars[""], triggers.lt
	if not (bar and trigger) then
		return nil
	end
	if part == "shadow" or part == "held" then
		return bar.back, part == "shadow" and "the slots' shadows" or "the held bar"
	elseif part == "flash" then
		return trigger, "the flash on {lt}"
	elseif part == "glow" or part == "glowOut" then
		return trigger.behind, "the glow behind {lt}"
	elseif part == "press" then
		return bar.slots.bottom, "a pressed slot"
	end
	return nil
end

function Bar.Make()
	if root then
		return root
	end
	root = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(root, "bar")
	root:SetSize(680, 220)
	root:SetFrameStrata("MEDIUM")
	Bar.root = root
	MakeExtras()
	UI.AddRoot(root, true)
	Glyphs()
	Bar.Place()
	Bar.Refresh()
	local edit = ns.Game.EditFrame()
	if edit and edit.HookScript then
		life.HookScript(edit, "OnShow", function() Binding(true) end)
		life.HookScript(edit, "OnHide", function() Binding(false) end)
	end
	return root
end

-- Settings changed on the page: everything follows.
function Bar.Apply()
	if not root then
		return
	end
	Slot.showGlobal = Set("globalCooldown") ~= false
	Slot.castEffects = Set("castEffects") ~= false
	if not Slot.castEffects then
		Each(function(slot)
			Slot.CastEnd(slot)
			Slot.Reticle(slot, false)
			slot.interrupt:Hide()
		end)
	end
	Bar.Place()
	Glyphs()
	Bar.GameBar()
	Bar.Refresh()
end

life.On("PLAYER_LOGIN", function()
	Slot.showGlobal = Set("globalCooldown") ~= false
	Slot.castEffects = Set("castEffects") ~= false
	Bar.Make()
	Bar.GameBar()
end)
-- The game says when LT or RT goes down or up.
life.On("PLAYER_LOGIN", function()
	local mode = ns.Game.Mode()
	if mode and mode.RegisterCrossBarModifierStateChanged then
		-- (The game keeps the callback for good: with Gamepad mode off it does nothing.)
		mode.RegisterCrossBarModifierStateChanged(function()
			if life.on then
				Bar.Update(true)
			end
		end, Bar)
	end
end)
-- ...and FamiliarPad's trigger buttons, while a trigger's key is theirs (Double Tap): the game says
-- nothing then.
life.Listen("DOUBLE_TAP_TRIGGER", function() Bar.Update(true) end)
life.On("PLAYER_REGEN_DISABLED", function()
	fighting = true
	if root and not binding then root:SetShown(Bar.Wanted()) end
end)
life.On("PLAYER_REGEN_ENABLED", function()
	fighting = false
	if root and not binding then root:SetShown(Bar.Wanted()) end
	if root and UI.BarButtons then UI.BarButtons.Follow() end
end)
-- What a slot holds may have changed: fill them all again.
-- (Not ACTIONBAR_SLOT_CHANGED itself: the game sends it at every use of a slot. Core/Crossbar.lua
-- passes it on as CROSSBAR_CHANGED when what a slot holds really changed.)
life.Listen("CROSSBAR_CHANGED", function() Bar.Refresh() end)
for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
	"BAG_UPDATE_DELAYED", "UPDATE_BINDINGS", "PLAYER_SOFT_INTERACT_CHANGED", "PLAYER_SOFT_ENEMY_CHANGED", "SPELLS_CHANGED",
	"PLAYER_EQUIPMENT_CHANGED" }) do
	life.On(event, function() Bar.Refresh() end)
end
life.On("PLAYER_REGEN_ENABLED", function() Bar.GameBar() end)
-- The game's bar moved in the game's Edit Mode: follow it (unless FamiliarPad's Edit Mode placed
-- this bar, which saves the game's bar to the same place).
life.On("EDIT_MODE_LAYOUTS_UPDATED", function()
	if not InCombatLockdown() then
		Bar.Place()
	end
end)
-- What the override bars show changes with the target, raid marks, party, focus and forms. The
-- game redraws its buttons on the same events, maybe after FamiliarPad: look again a moment later.
local again = false
function RefreshSoon()
	Bar.Refresh()
	if not again then
		again = true
		life.After(0.05, function()
			again = false
			Bar.Refresh()
		end)
	end
end
for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "RAID_TARGET_UPDATE", "GROUP_ROSTER_UPDATE", "UNIT_PORTRAIT_UPDATE",
	"PLAYER_FOCUS_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_VEHICLE_ACTIONBAR", "PET_BAR_UPDATE",
	"UPDATE_SHAPESHIFT_FORM", "PLAYER_MOUNT_DISPLAY_CHANGED", "UPDATE_STEALTH", "ZONE_CHANGED_INDOORS" }) do
	life.On(event, RefreshSoon)
end
-- (On: the fight's flag as it is now (its events went unheard), the look-again free to be asked again
-- (a dropped one left it set), then everything drawn. Off: presses let go, the spellbook's Bind copy and
-- the game's bar as the game had them, the bar hidden.)
function life.Enable()
	pressWatch = nil -- (a ticker dropped at off)
	fighting = InCombatLockdown() and true or false
	again = false
	Bar.Apply()
end
function life.Disable()
	for spot, entry in pairs(down) do
		Release(spot, entry)
	end
	wipe(shoulderDown)
	if binding and not Bar.quick then
		Binding(false)
	end
	Bar.Apply()
	if InCombatLockdown() then
		ns.WhenSafe("the bar: the game's bar back", function()
			if not life.on then
				Bar.GameBar()
			end
		end)
	end
end
life.Listen("INTERACT_CHANGED", function() Bar.Refresh() end)
life.Listen("INTERACT_MARK", function() Bar.Refresh() end)
life.Listen("BINDS_APPLIED", function() Bar.Refresh() end)
life.Listen("BINDS_DRAWN", function() Bar.Refresh() end) -- (keys waiting on a game window: Core/Press.lua)
life.Listen("DOUBLE_TAP", function(_, layer) Bar.DoubleTap(layer) end)
-- A bar layout picked, previewed, saved, renamed or deleted (Core/BarLayouts.lua): drawn again.
life.Listen("BAR_LAYOUT_CHANGED", function() Bar.Apply() end)
-- A spec with a bar layout of its own is a switch: the settings bar layouts hold follow (Core/BarLayouts.lua).
life.On("PLAYER_LOGIN", function() Layouts.SpecChanged() end)
life.On("ACTIVE_TALENT_GROUP_CHANGED", function()
	Layouts.SpecChanged()
	Bar.Apply()
end)

-- /fpad bar test: the 96-button test bar (16 groups of 6, every set), for its cost in the game's profiler
-- (/fpad check's step); again, or /reload, puts the picked one back. /fpad bar reset: Cross for every spec.
function Bar.Test(on)
	if on == nil then
		on = not Bar.testing
	end
	Bar.testing = on and Layouts.FullTest() or nil
	Bar.Apply()
	return Bar.testing ~= nil
end
life.Command("bar", function(args)
	local word = (args or ""):match("^%s*(%S*)"):lower()
	if word == "test" then
		local on = Bar.Test()
		ns.Print(on and "bar test: 96 buttons in 16 groups. Fight for 30 s, then /fpad perf; /fpad bar test again to put yours back."
			or "bar test: off, your Button Layout is back.")
	elseif word == "reset" then
		Layouts.Reset()
		ns.Print("bar: Cross, for every spec.")
	else
		ns.Print("bar: %s. /fpad bar reset: Cross; /fpad bar test: the 96-button test bar.", (Layouts.Shown()))
	end
end, "the Button Layout: reset (Cross), test (96 buttons, for its cost)")

-- Healer {dpad} (Core/Healer.lua): who the next helpful spell goes to, above the D-pad of the
-- Button bar, grey when dead, offline or out of range; the D-pad's slots follow the switch.
function Bar.Healer()
	if not root then
		return
	end
	-- (Above D-pad up of the first group showing nothing held, else above that group, else the bar.)
	local bar = bars[""]
	if not Bar.healerName then
		Bar.healerName = UI.Text(root, "GameFontHighlightSmall", UI.COLOR.text)
		UI.Name(Bar.healerName, "bar.healer")
		Bar.healerName:SetWordWrap(false)
	end
	local text = Bar.healerName
	local over = bar and (bar.slots.up or bar) or root
	if text.over ~= over then
		text.over = over
		text:ClearAllPoints()
		text:SetPoint("BOTTOM", over, "TOP", 0, 6)
	end
	local who = ns.HealerWho and ns.HealerWho()
	local name = who and UI.HealerName and UI.HealerName(who)
	text:SetText(name and (name .. (who == "target" and " (Target)" or "")) or "")
	text:SetShown(name ~= nil)
	local picking = ns.HealerPick and ns.HealerPick() ~= nil
	if picking ~= (Bar.picking or false) then
		Bar.picking = picking
		EachSlot(function(slot, layer)
			if layer == "" and ns.DPAD_DIRS[slot.spot] then
				FillSlot(slot, "")
			end
		end)
	end
end
function Bar.HealerName()
	local text = Bar.healerName
	return text and text:IsShown() and text:GetText() or nil
end
life.Listen("HEALER_PICK", function() Bar.Healer() end)
life.Listen("HEALER_CHANGED", function() Bar.Healer() end)
life.On("GROUP_ROSTER_UPDATE", function() Bar.Healer() end)
life.On("PLAYER_TARGET_CHANGED", function() Bar.Healer() end)
life.On("UNIT_HEALTH", function(_, unit)
	if unit and ns.HealerWho and unit == ns.HealerWho() then
		Bar.Healer()
	end
end)
life.On("UNIT_CONNECTION", function() Bar.Healer() end)
life.Listen("DEVICE_CHANGED", function() Glyphs() end)

-- Cooldowns: the swipes, and the charges' count.
for _, event in ipairs({ "ACTIONBAR_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_CHARGES",
	"BAG_UPDATE_COOLDOWN", "LOSS_OF_CONTROL_ADDED", "LOSS_OF_CONTROL_UPDATE" }) do
	life.On(event, function()
		Each(Slot.Cooldown)
		if event == "SPELL_UPDATE_CHARGES" then
			Each(Slot.Count)
		end
		Mirrors()
	end)
end
-- Use: the game hands over the crossbar slots that changed; spells and items are asked about.
life.On("ACTION_USABLE_CHANGED", function(_, changes)
	for _, change in ipairs(type(changes) == "table" and changes or {}) do
		Each(function(slot)
			if slot.id == change.slot then
				Slot.Usable(slot, change.usable, change.noMana)
			end
		end, "kind", "action")
	end
end)
for _, event in ipairs({ "SPELL_UPDATE_USABLE", "ACTIONBAR_UPDATE_USABLE" }) do
	life.On(event, function() Each(Slot.Usable) end)
end
life.On("ACTION_RANGE_CHECK_UPDATE", function(_, action, inRange, checksRange)
	Each(function(slot)
		if slot.id == action then
			Slot.Range(slot, inRange, checksRange)
		end
	end, "kind", "action")
end)
-- On, queued, attacking, auto-repeating: the selected border and the flash.
for _, event in ipairs({ "ACTIONBAR_UPDATE_STATE", "CURRENT_SPELL_CAST_CHANGED", "PLAYER_ENTER_COMBAT",
	"PLAYER_LEAVE_COMBAT", "START_AUTOREPEAT_SPELL", "STOP_AUTOREPEAT_SPELL", "TRADE_SKILL_SHOW",
	"TRADE_SKILL_CLOSE" }) do
	life.On(event, function()
		Each(Slot.State)
		Wake()
	end)
end
-- A spell lights up (a proc): its slots glow as the game's do.
local function Lit(spell, on)
	if ns.Secret(spell) or spell == nil then
		return
	end
	procs[spell] = on or nil
	Each(function(slot) Slot.Alert(slot, LitUp(slot.spell)) end, "spell", spell)
end
life.On("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", function(_, spell) Lit(spell, true) end)
life.On("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", function(_, spell) Lit(spell, false) end)
-- Casting: the slots of the spell being cast show it, as the game's do (the game matches its
-- buttons by the event's spell too; UNIT_SPELLCAST_SENT carries it one place later).
local CASTS = {
	UNIT_SPELLCAST_START = function(slot) Slot.CastStart(slot, "cast") end,
	UNIT_SPELLCAST_STOP = function(slot)
		Slot.CastStop(slot, false, "cast")
		Slot.Reticle(slot, false)
	end,
	UNIT_SPELLCAST_SUCCEEDED = function(slot)
		Slot.CastStop(slot, true, "cast")
		Slot.Reticle(slot, false)
	end,
	UNIT_SPELLCAST_CHANNEL_START = function(slot) Slot.CastStart(slot, "channel") end,
	UNIT_SPELLCAST_CHANNEL_STOP = function(slot) Slot.CastStop(slot, true, "channel") end,
	UNIT_SPELLCAST_INTERRUPTED = function(slot) Slot.Interrupted(slot) end,
	UNIT_SPELLCAST_RETICLE_TARGET = function(slot) Slot.Reticle(slot, true) end,
	UNIT_SPELLCAST_RETICLE_CLEAR = function(slot) Slot.Reticle(slot, false) end,
	UNIT_SPELLCAST_SENT = function(slot) Slot.Reticle(slot, false) end,
	UNIT_SPELLCAST_FAILED = function(slot) Slot.Reticle(slot, false) end,
}
for event, fn in pairs(CASTS) do
	life.On(event, function(_, unit, ...)
		local spell = select(event == "UNIT_SPELLCAST_SENT" and 3 or 2, ...)
		if unit == "player" and not ns.Secret(spell) and spell ~= nil then
			Each(fn, "spell", spell)
		end
	end)
end
-- A press of one of FamiliarPad's own buttons, down and up (Core/Press.lua).
life.Listen("PRESS", function(_, layer, spot, isDown) Bar.Press(layer, spot, isDown) end)
