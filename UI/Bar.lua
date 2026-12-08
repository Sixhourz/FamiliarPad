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
--   * a press: the slot's pressed border, 4 smaller and 2 lower for a moment
-- Every one of those numbers is a setting on Interface › Layer change, with Forever's as the
-- default.
--
-- Each slot shows what its button does now: the In Combat action in a fight, the Out of
-- Combat action (if it has one) out of it, with the cooldown, the count, and the icon greyed
-- when it can't be used, blue without the mana, red out of range.
--
-- While the game's spellbook Bind is waiting for a button (GamepadActionBarEditFrame), the
-- game's own bar is made see-through and this bar lights up instead, following LT and RT.

local _, ns = ...
local UI = ns.UI

ns.defaults.bar = {
	show = true, when = "always", scale = 1, x = 0, y = 130, -- at = { x, y } once Edit Mode moves it
	all = true, -- all four bars; off: only the held layer's (Forever's compact look)
	empty = true, -- empty slots shown
	prompts = true, -- the button glyphs on the held bar
	hideGame = true, -- the game's own bar made see-through
	bindHere = true, -- the spellbook's Bind lights this bar
	-- Layer change (Forever's numbers):
	expand = true, highlight = true, focusAlpha = 0.375, shadowTo = 0.4, shadowTime = 0.33,
	flashTime = 0.3, glowFrom = 0.7, glowTo = 0.2, glowIn = 0.5, glowOut = 0.33,
	pressTime = 0.15, pressShrink = 4, pressDip = 2,
}

local Bar = {}
UI.Bar = Bar

-- Forever's sizes and places (GamepadActionBarStyleUtil, the left-squares-right-circles style).
Bar.SIZE = { rest = { 208, 68 }, held = { 266, 86 } }
Bar.SQUARE = { rest = 32, held = 40 }
Bar.CIRCLE = { rest = 30, held = 38 }
Bar.SHADOW = { rest = 4, held = 13 }
local PLACES = {
	rest = {
		up = { -58, 17 }, down = { -58, -17 }, dleft = { -92, 0 }, dright = { -24, 0 },
		top = { 55, 18 }, bottom = { 55, -18 }, left = { 25, 0 }, right = { 85, 0 },
	},
	held = {
		up = { -75, 23 }, down = { -75, -23 }, dleft = { -119, 0 }, dright = { -31, 0 },
		top = { 70, 23 }, bottom = { 70, -23 }, left = { 32, 0 }, right = { 108, 0 },
	},
}
Bar.PLACES = PLACES
Bar.WHERE = { [""] = { 0, 58 }, LT = { -195, 0 }, RT = { 195, 0 }, LTRT = { 0, -58 } }
Bar.SLOTS = { "dleft", "up", "dright", "down", "left", "top", "right", "bottom" }
local SQUARE = { up = true, down = true, dleft = true, dright = true }

-- The glyph on each slot, per controller: round letters by the name the controller gives the
-- spot (A on Xbox is at the bottom, on a Switch it's at the right), PlayStation's shapes.
local LETTER = { A = "a", B = "b", X = "x", Y = "y" }
local PS = { bottom = "cross", right = "circle", left = "square", top = "triangle" }
local DPAD = { up = "dpadup", down = "dpaddown", dleft = "dpadleft", dright = "dpadright" }
function Bar.GlyphAtlas(spot, deviceType)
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

function Bar.TriggerAtlas(side, deviceType)
	deviceType = deviceType or ns.DeviceType()
	local suffix = deviceType == "ps" and "-ps" or deviceType == "switch" and "-switch" or ""
	return "gamepad-actionbar-fx-trigger" .. side .. "-top" .. suffix
end

-- A call on the game's own frames: logged, never stopping Padline, if the game refuses it.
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

-- The layer the triggers make now: Forever's own crossbar modifiers (GamepadMode, in
-- blizzard_gamepad/utility/bindings/holdbindings.lua).
function Bar.HeldLayer()
	local mode = _G.GamepadMode
	local lt = mode and mode.IsLeftModifierDown and mode.IsLeftModifierDown()
	local rt = mode and mode.IsRightModifierDown and mode.IsRightModifierDown()
	return lt and rt and "LTRT" or lt and "LT" or rt and "RT" or ""
end

-- What a slot shows now: in a fight its In Combat action, out of one its Out of Combat
-- action if it has one.
-- (PLAYER_REGEN_DISABLED comes before the lockdown starts, so the bar keeps its own flag.)
local fighting = false
-- The game's own face buttons on the bare layer, which Padline leaves alone until changed
-- (blizzard_gamepadactionbars/mainactionbarframe.lua, the top bar's reserved slots): A Jump,
-- X Interact, Y Inspect (the target's menu), B Back (stop casting or targeting, clear the
-- target, land a flight). Shown with the game's own icons.
local GAME_FACE = {
	bottom = { kind = "game", name = "JUMP", atlas = "gamepad-ability-icon-jump" },
	left = { kind = "game", name = "INTERACTTARGET", texture = "Interface\\Cursor\\Interact" },
	top = { kind = "game", name = "INSPECT", atlas = "crosshair_inspect_32" },
	right = { kind = "game", name = "BACK", atlas = "128-redbutton-exit" },
}
ns.GAME_FACE = GAME_FACE
function Bar.Shows(layer, spot)
	local combat = ns.CombatAction(layer, spot) or (layer == "" and GAME_FACE[spot]) or nil
	-- (The Interact Button: X shows what its next press picks, a case's spell or the game's.)
	if ns.InteractHere and ns.InteractHere(layer, spot) then
		local case = ns.InteractPick()
		combat = case and case.action or combat
	end
	if fighting or InCombatLockdown() then
		return combat
	end
	local bind = ns.GetBind(layer, spot)
	return bind and bind.idle or combat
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

local function MakeSlot(bar, spot)
	local square = SQUARE[spot]
	local shape = square and "squareslot" or "circleslot"
	local slot = CreateFrame("Frame", nil, bar)
	UI.Name(slot, "bar.slot")
	slot.spot, slot.square = spot, square
	slot.shadow = Atlas(slot:CreateTexture(nil, "BACKGROUND", nil, 1), "gamepad-actionbar-" .. shape .. "-dropshadow")
	slot.focus = Atlas(slot:CreateTexture(nil, "BACKGROUND", nil, 2),
		square and "gamepad-actionbar-focus-bg-square" or "gamepad-actionbar-focus-bg-circ")
	slot.empty = Atlas(slot:CreateTexture(nil, "BACKGROUND", nil, 3), "gamepad-actionbar-slot-bg-empty")
	slot.empty:SetAllPoints()
	slot.icon = slot:CreateTexture(nil, "ARTWORK")
	slot.icon:SetAllPoints()
	if not square then
		slot.mask = slot:CreateMaskTexture()
		slot.mask:SetAllPoints()
		slot.mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		slot.icon:AddMaskTexture(slot.mask)
	end
	slot.cooldown = CreateFrame("Cooldown", nil, slot, "CooldownFrameTemplate")
	slot.cooldown:SetAllPoints()
	slot.cooldown:SetDrawEdge(false)
	slot.border = Atlas(slot:CreateTexture(nil, "OVERLAY", nil, 1), "gamepad-actionbar-" .. shape .. "-border-normal")
	slot.border:SetAllPoints()
	slot.proc = Atlas(slot:CreateTexture(nil, "OVERLAY", nil, 2), "gamepad-actionbar-" .. shape .. "-border-selected")
	slot.proc:SetAllPoints()
	slot.proc:SetVertexColor(1, 0.82, 0.3)
	slot.proc:Hide()
	slot.glyph = Atlas(slot:CreateTexture(nil, "OVERLAY", nil, 3), Bar.GlyphAtlas(spot))
	slot.glyph:SetSize(18, 18)
	slot.glyph:SetPoint("CENTER", slot, square and "BOTTOMLEFT" or "BOTTOM", square and 2 or 0, square and 2 or -2)
	-- (A button with a Hold acts on release: a small ring in its corner says so.)
	slot.holdMark = Atlas(slot:CreateTexture(nil, "OVERLAY", nil, 4), "gamepad-actionbar-circleslot-border-hover")
	slot.holdMark:SetSize(12, 12)
	slot.holdMark:SetPoint("CENTER", slot, "TOPRIGHT", -3, -3)
	slot.count = UI.Text(slot, "NumberFontNormalSmall")
	slot.count:SetPoint("BOTTOMRIGHT", -2, 2)
	slot.label = UI.Text(slot, "GameFontHighlightSmall")
	slot.label:SetPoint("LEFT", 2, 0)
	slot.label:SetPoint("RIGHT", -2, 0)
	slot.label:SetJustifyH("CENTER")
	slot.label:SetWordWrap(false)
	return slot
end

local function PlaceSlot(bar, slot, state)
	local size = (slot.square and Bar.SQUARE or Bar.CIRCLE)[state]
	if slot.pressed then
		size = size - Set("pressShrink")
	end
	local place = PLACES[state][slot.spot]
	slot:ClearAllPoints()
	slot:SetPoint("CENTER", bar, "CENTER", place[1], place[2] - (slot.pressed and Set("pressDip") or 0))
	slot:SetSize(size, size)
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
	SITORSTAND = "Sit", ASSISTTARGET = "Assist", TARGETSELF = "Self", FOCUSTARGET = "Focus" }

local function Cooldown(action)
	if action.kind == "action" then
		return ns.API.GetActionCooldown(action.slot)
	elseif action.kind == "spell" and C_Spell and C_Spell.GetSpellCooldown then
		local info = C_Spell.GetSpellCooldown(action.id)
		if info then
			return info.startTime, info.duration
		end
	elseif action.kind == "item" and C_Container and C_Container.GetItemCooldown then
		return C_Container.GetItemCooldown(action.id)
	end
end

local function Usable(action)
	if action.kind == "action" then
		return ns.API.IsUsableAction(action.slot)
	elseif action.kind == "spell" and C_Spell and C_Spell.IsSpellUsable then
		return C_Spell.IsSpellUsable(action.id)
	end
	return true, false
end

local function Count(action)
	if action.kind == "action" then
		local shows = action.shows
		if shows and shows.kind == "item" then
			return ns.API.GetActionCount(action.slot)
		end
	elseif action.kind == "item" and C_Item and C_Item.GetItemCount then
		return C_Item.GetItemCount(action.id)
	end
end

local function SpellOf(action)
	local shows = action and (action.kind == "action" and action.shows or action)
	return shows and shows.kind == "spell" and shows.id or nil
end

local procs = {}

local function Tint(slot)
	local action = slot.action
	if not action then
		return
	end
	local usable, noMana = Usable(action)
	local range = action.kind == "action" and ns.API.IsActionInRange(action.slot)
	if ns.Secret(usable) or ns.Secret(noMana) or ns.Secret(range) then
		usable, noMana, range = nil, nil, nil
	end
	if range == false then
		slot.icon:SetVertexColor(0.8, 0.1, 0.1)
	elseif noMana then
		slot.icon:SetVertexColor(0.5, 0.5, 1)
	elseif usable == false then
		slot.icon:SetVertexColor(0.4, 0.4, 0.4)
	else
		slot.icon:SetVertexColor(1, 1, 1)
	end
end

local function FillSlot(slot, layer)
	local action = Bar.Shows(layer, slot.spot)
	slot.action = action
	local icon = UI.ActionIcon(action)
	if action and action.atlas then
		slot.icon:SetAtlas(action.atlas)
		icon = true
	else
		slot.icon:SetTexture(icon)
	end
	slot.icon:SetShown(icon ~= nil)
	local text = ""
	if action and action.kind == "command" then
		text = SHORT[action.name] or (ns.ActionText(action):match("^%S+") or ""):sub(1, 5)
	end
	slot.label:SetText(text)
	local count = action and Count(action)
	if ns.Secret(count) then
		count = nil
	end
	slot.count:SetText(count and count > 1 and count or "")
	local start, duration = nil, nil
	if action then
		start, duration = Cooldown(action)
	end
	-- (A cooldown the game keeps secret in a restricted fight can't be compared: shown as none.)
	if ns.Secret(start) or ns.Secret(duration) then
		start, duration = nil, nil
	end
	if start and duration and duration > 1.5 then
		slot.cooldown:SetCooldown(start, duration)
		slot.cooldown:Show()
	else
		slot.cooldown:Clear()
		slot.cooldown:Hide()
	end
	slot.proc:SetShown(procs[SpellOf(action) or 0] == true)
	slot.holdMark:SetShown(ns.HoldAction(layer, slot.spot) ~= nil)
	Tint(slot)
	slot:SetShown(action ~= nil or Set("empty"))
end

-- Bars ----------------------------------------------------------------------------------------

local bars = {}
Bar.bars = bars

local function MakeBar(layer)
	local bar = CreateFrame("Frame", nil, root)
	UI.Name(bar, "bar.layer")
	bar.layer = layer
	-- (Wider than the art: the D-pad's left slot reaches past the bar's back, as on Forever's.)
	bar:SetSize(280, 100)
	bar:SetPoint("CENTER", root, "CENTER", Bar.WHERE[layer][1], Bar.WHERE[layer][2])
	bar.back = Atlas(bar:CreateTexture(nil, "BACKGROUND"), "gamepad-actionbar-bg")
	bar.back:SetPoint("CENTER")
	bar.focus = Atlas(bar:CreateTexture(nil, "BACKGROUND", nil, -1), "gamepad-actionbar-focus-bg-section")
	bar.focus:SetSize(512, 160)
	bar.focus:SetPoint("CENTER")
	bar.focus:Hide()
	bar.keybind = Atlas(bar:CreateTexture(nil, "BACKGROUND", nil, -2), "gamepad-actionbar-focus-keybind-bg")
	bar.keybind:SetSize(512, 160)
	bar.keybind:SetPoint("CENTER")
	bar.keybind:Hide()
	bar.slots = {}
	for _, spot in ipairs(Bar.SLOTS) do
		bar.slots[spot] = MakeSlot(bar, spot)
	end
	bars[layer] = bar
	return bar
end

-- The trigger glyphs under the side bars and the pair under the bottom one, with the flash on
-- top and the glow behind, as Forever's ModifierIcons.
local triggers = {}
local function MakeTrigger(key, side, layer, x)
	local trigger = CreateFrame("Frame", nil, bars[layer])
	UI.Name(trigger, "bar.trigger", "overlay")
	trigger:SetSize(32, 32)
	trigger:SetPoint("CENTER", bars[layer], "CENTER", x, -35)
	trigger.side = side
	trigger.behind = Atlas(trigger:CreateTexture(nil, "BACKGROUND"), "gamepad-actionbar-fx-trigger-behind")
	trigger.behind:SetPoint("TOPLEFT", -16, 16)
	trigger.behind:SetPoint("BOTTOMRIGHT", 16, -16)
	trigger.behind:SetAlpha(0)
	trigger.top = trigger:CreateTexture(nil, "OVERLAY")
	trigger.top:SetAllPoints()
	trigger.top:SetAlpha(0)
	trigger.name = UI.Text(trigger, "GameFontNormalSmall", UI.COLOR.text)
	trigger.name:SetPoint("CENTER")
	triggers[key] = trigger
	return trigger
end

-- The look of each bar for the layer held now.
local held, binding = nil, false

local function ShowBar(bar, isHeld, animate)
	local state = isHeld and Set("expand") and "held" or "rest"
	local size = Bar.SIZE[state]
	bar.back:SetSize(size[1], size[2])
	bar.state = state
	local highlight = isHeld and Set("highlight")
	bar.focus:SetShown(highlight and not binding)
	bar.focus:SetAlpha(Set("focusAlpha"))
	bar.keybind:SetShown(isHeld and binding)
	for _, slot in pairs(bar.slots) do
		PlaceSlot(bar, slot, state)
		slot.glyph:SetShown(isHeld and Set("prompts"))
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
	bar:SetShown(isHeld or Set("all") or binding)
end

local function TriggerHeld(trigger, isHeld, animate)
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

-- Called on every change of the triggers: the held bar grows and glows, the others rest.
function Bar.Update(animate)
	if not root or not root:IsShown() then
		return
	end
	local layer = Bar.HeldLayer()
	local changed = layer ~= held
	held = layer
	for _, each in ipairs(ns.LAYERS_ORDER) do
		ShowBar(bars[each], each == layer, animate and changed)
	end
	TriggerHeld(triggers.lt, layer == "LT" or layer == "LTRT", animate)
	TriggerHeld(triggers.rt, layer == "RT" or layer == "LTRT", animate)
	TriggerHeld(triggers.both1, layer == "LTRT", animate)
	TriggerHeld(triggers.both2, layer == "LTRT", animate)
	if changed then
		ns.Log("bar", "layer %s", ns.LAYER_NAME[layer])
	end
end

-- Fills every slot again: binds, the crossbar, combat, cooldowns, counts.
function Bar.Refresh()
	if not root then
		return
	end
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		for _, slot in pairs(bars[layer].slots) do
			FillSlot(slot, layer)
		end
	end
	RangeChecks()
	Bar.Update(false)
	Wake()
end

local function Glyphs()
	local device = ns.DeviceType()
	for _, bar in pairs(bars) do
		for spot, slot in pairs(bar.slots) do
			slot.glyph:SetAtlas(Bar.GlyphAtlas(spot, device))
		end
	end
	for _, trigger in pairs(triggers) do
		trigger.top:SetAtlas(Bar.TriggerAtlas(trigger.side, device))
		trigger.name:SetText(ns.SpotName(trigger.side == "L" and "lt" or "rt", device))
	end
end
Bar.Glyphs = Glyphs

-- Where the bar sits and how big: bottom middle by default; once Edit Mode moves it, its
-- middle is ns.db.bar.at, from the middle of the screen.
function Bar.Place()
	if not root then
		return
	end
	root:ClearAllPoints()
	local scale = Set("scale")
	local at = Set("at")
	if at then
		root:SetPoint("CENTER", UIParent, "CENTER", at.x / scale, at.y / scale)
	else
		root:SetPoint("BOTTOM", UIParent, "BOTTOM", Set("x"), Set("y"))
	end
	root:SetScale(scale)
	root:SetShown(Bar.Wanted())
end

-- Whether the bar shows now: Show Bar, and Edit Mode's Show (Always, In Combat, Out of Combat).
function Bar.Wanted()
	if not Set("show") then
		return false
	end
	local when = Set("when") or "always"
	if when == "always" then
		return true
	end
	return (when == "combat") == (fighting or InCombatLockdown())
end

-- The game's own bar: see-through while Padline's shows (its alpha survives the game
-- showing it again after the spellbook's Bind). Never hidden or moved, so nothing taints.
function Bar.GameBar()
	local game = _G.GamepadMainActionBarFrame
	if not game or InCombatLockdown() then
		return
	end
	local alpha = (Set("show") and Set("hideGame")) and 0 or 1
	if game:GetAlpha() ~= alpha then
		Try("game bar alpha", function() game:SetAlpha(alpha) end)
		ns.Log("bar", "game's bar alpha %d", alpha)
	end
end

local function Pressed(_, layer, spot)
	local bar = layer and bars[layer]
	local slot = bar and bar.slots[spot]
	if not slot then
		return
	end
	slot.pressed = true
	slot.border:SetAtlas("gamepad-actionbar-" .. (slot.square and "squareslot" or "circleslot") .. "-border-pressed")
	PlaceSlot(bar, slot, bar.state or "rest")
	C_Timer.After(Set("pressTime"), function()
		slot.pressed = nil
		slot.border:SetAtlas("gamepad-actionbar-" .. (slot.square and "squareslot" or "circleslot") .. "-border-normal")
		PlaceSlot(bar, slot, bar.state or "rest")
	end)
end

-- The spellbook's Bind: the game shows GamepadActionBarEditFrame with its own copy of the bar
-- while it waits for a button. Its bar goes see-through and this one lights up.
local function Binding(on)
	if not Set("bindHere") then
		on = false
	end
	binding = on
	local edit = _G.GamepadActionBarEditFrame
	if edit and edit.PageUnit and not InCombatLockdown() then
		Try("bind bar alpha", function() edit.PageUnit:SetAlpha(on and 0 or 1) end)
	end
	root:SetFrameStrata(on and "DIALOG" or "MEDIUM")
	if on then
		root:Show()
	else
		root:SetShown(Bar.Wanted())
	end
	ns.Log("bar", "spellbook Bind %s", on and "waiting" or "done")
	Bar.Refresh()
end
Bar.Binding = Binding

-- Range: the game says when a slot's range changes (C_ActionBar.EnableActionRangeCheck and
-- ACTION_RANGE_CHECK_UPDATE) where it can; else the slots are looked at every 0.2 s, only
-- while there's a target. Nothing runs every frame while nothing changes.
local rangeEvents = C_ActionBar and C_ActionBar.EnableActionRangeCheck ~= nil
local rangeWait = 0
local function TintAll()
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		for _, slot in pairs(bars[layer].slots) do
			Tint(slot)
		end
	end
end

local function Needed()
	return #fades > 0 or (not rangeEvents and UnitExists("target"))
end

local function OnUpdate(self, elapsed)
	RunFades(elapsed)
	if not rangeEvents then
		rangeWait = rangeWait - elapsed
		if rangeWait <= 0 then
			rangeWait = 0.2
			if UnitExists("target") then
				TintAll()
			end
		end
	end
	if not Needed() then
		self:SetScript("OnUpdate", nil)
	end
end

function Wake()
	if root and Needed() and not root:GetScript("OnUpdate") then
		root:SetScript("OnUpdate", OnUpdate)
	end
end

-- The game checks range only for slots it is asked to: every crossbar slot a bar shows.
local checking = {}
function RangeChecks()
	if not rangeEvents then
		return
	end
	local wanted = {}
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		for _, slot in pairs(bars[layer].slots) do
			if slot.action and slot.action.kind == "action" then
				wanted[slot.action.slot] = true
			end
		end
	end
	for slot in pairs(checking) do
		if not wanted[slot] then
			C_ActionBar.EnableActionRangeCheck(slot, false)
			checking[slot] = nil
		end
	end
	for slot in pairs(wanted) do
		if not checking[slot] then
			C_ActionBar.EnableActionRangeCheck(slot, true)
			checking[slot] = true
		end
	end
end

function Bar.Make()
	if root then
		return root
	end
	root = CreateFrame("Frame", nil, UIParent)
	UI.Name(root, "bar")
	root:SetSize(680, 220)
	root:SetFrameStrata("MEDIUM")
	Bar.root = root
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		MakeBar(layer)
	end
	MakeTrigger("lt", "L", "LT", 0)
	MakeTrigger("rt", "R", "RT", 0)
	MakeTrigger("both1", "L", "LTRT", -18)
	MakeTrigger("both2", "R", "LTRT", 18)
	UI.AddRoot(root, true)
	Glyphs()
	Bar.Place()
	Bar.Refresh()
	local edit = _G.GamepadActionBarEditFrame
	if edit and edit.HookScript then
		edit:HookScript("OnShow", function() Binding(true) end)
		edit:HookScript("OnHide", function() Binding(false) end)
	end
	return root
end

-- Settings changed on the page: everything follows.
function Bar.Apply()
	if not root then
		return
	end
	Bar.Place()
	Glyphs()
	Bar.GameBar()
	Bar.Refresh()
end

ns.On("PLAYER_LOGIN", function()
	Bar.Make()
	Bar.GameBar()
end)
-- The game says when LT or RT goes down or up.
ns.On("PLAYER_LOGIN", function()
	local mode = _G.GamepadMode
	if mode and mode.RegisterCrossBarModifierStateChanged then
		mode.RegisterCrossBarModifierStateChanged(function() Bar.Update(true) end, Bar)
	end
end)
ns.On("PLAYER_REGEN_DISABLED", function()
	fighting = true
	if root and not binding then root:SetShown(Bar.Wanted()) end
end)
ns.On("PLAYER_REGEN_ENABLED", function()
	fighting = false
	if root and not binding then root:SetShown(Bar.Wanted()) end
end)
for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "ACTIONBAR_SLOT_CHANGED",
	"ACTIONBAR_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN", "ACTIONBAR_UPDATE_USABLE", "SPELL_UPDATE_USABLE",
	"BAG_UPDATE_DELAYED", "PLAYER_TARGET_CHANGED", "UPDATE_BINDINGS",
	"PLAYER_SOFT_INTERACT_CHANGED", "PLAYER_FOCUS_CHANGED" }) do
	ns.On(event, function() Bar.Refresh() end)
end
ns.On("PLAYER_REGEN_ENABLED", function() Bar.GameBar() end)
ns.Listen("INTERACT_CHANGED", function() Bar.Refresh() end)
ns.On("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", function(_, spellID)
	procs[spellID] = true
	Bar.Refresh()
end)
ns.On("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", function(_, spellID)
	procs[spellID] = nil
	Bar.Refresh()
end)
ns.On("ACTION_RANGE_CHECK_UPDATE", function()
	if root then TintAll() end
end)
ns.Listen("BINDS_APPLIED", function() Bar.Refresh() end)
ns.Listen("PRESSED", Pressed)
ns.Listen("DEVICE_CHANGED", function()
	Glyphs()
end)
