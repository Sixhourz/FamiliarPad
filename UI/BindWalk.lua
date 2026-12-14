-- The Bind step's walk (the author, 12 Dec 9:27 AM CT: the setup guide should "point out that you can
-- rebind A, B, X, Y, the buttons that you can't rebind in the native gamepad, and highlight the set.
-- And a player can try picking it up and then putting it back down, and it walks them through that
-- seamlessly". Board BindFaceButtons; spec doc "Setup guide and First Steps").
--
-- Scope. Two parts, both only watching:
--   Light   the four face buttons on their own (the game's fixed Jump, Back, Interact and Inspect)
--           lit on the real bar with Quick Bind's own selected ring and glow, everything else on the
--           bar dimmed: on the guide's Bind strip, and in Quick Bind opened from it until something
--           is picked up. One of them (EXAMPLE) carries a Press tag in Quick Bind.
--   Walk    one filled line at the foot of Quick Bind's box, opened from the Bind strip's Try It:
--             1 of 3  nothing in hand yet: press {top} alone, what is on it comes into your hand;
--             2 of 3  something in hand: press the button it came from again, it goes back;
--             3 of 3  it was put down anywhere: Bind done (First Steps' Bind ticks).
--
-- Promises.
--  1. The walk never takes a press: Quick Bind does exactly what it does without it; the line only
--     reads Quick Bind's state after each change (Quick's Draw).
--  2. Any button may be pressed: whatever is in hand, the line names the button it came from.
--  3. Picking up and putting back on the same button changes no bind (Quick Bind's own put back).
--  4. Bind ticks once something has been picked up and put down, wherever it went.
--  5. The lit rings and the dimming go when the strip or Quick Bind closes, or once something is picked up.
--  6. Nothing here outside Quick Bind opened from the Bind strip: Quick Bind from anywhere else shows
--     no walk line and no lit set.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode; its frames hang from ns.Layer.)
local life = ns.Part("BindWalk")
local UI = ns.UI
local C = UI.COLOR

local Walk = {}
UI.BindWalk = Walk

Walk.FACES = {} -- (top, right, left, bottom: written as words, verify.py reads a { "top", ... } pair as a hint)
for spot in ("top right left bottom"):gmatch("%a+") do
	table.insert(Walk.FACES, spot)
end
Walk.EXAMPLE = "top" -- (the game's Inspect when nothing else is on it: the one a player misses least)
Walk.H = 44 -- (the guide's how line: Home's tip line height)
local PAD = 16
-- (Quick Bind's mark art, UI/QuickMark.lua: the game's selected border and glow round a round slot.)
local RING, GLOW = 80 / 64, 104 / 64

-- The bare set's slot on the real bar, or nil.
local function Slot(spot)
	return UI.Bar and UI.Bar.SlotOf and UI.Bar.SlotOf("", spot) or nil
end

local function Dress(slot)
	local art = UI.QuickMark and UI.QuickMark.ART and UI.QuickMark.ART.circle or {}
	slot.walkGlow = slot:CreateTexture(nil, "OVERLAY", nil, 5)
	slot.walkGlow:SetPoint("CENTER")
	slot.walkGlow:SetAtlas(art.glow or "gamepad-actionbar-fx-circglw")
	slot.walkRing = slot:CreateTexture(nil, "OVERLAY", nil, 6)
	slot.walkRing:SetPoint("CENTER")
	slot.walkRing:SetAtlas(art.ring or "gamepad-actionbar-circleslot-border-selected")
	slot.walkTag = CreateFrame("Frame", nil, slot)
	UI.Name(slot.walkTag, "bindwalk.tag", "overhang")
	slot.walkTag:SetPoint("BOTTOMLEFT", slot, "TOPRIGHT", -8, 2)
	slot.walkTag.back = UI.Background(slot.walkTag, { 0.10, 0.08, 0.06, 0.92 })
	slot.walkTag.text = UI.Text(slot.walkTag, "GameFontHighlightSmall", C.title)
	slot.walkTag.text:SetPoint("CENTER")
	slot.walkTag.text:SetText("Press")
	slot.walkTag:SetSize(math.ceil(slot.walkTag.text:GetStringWidth()) + 14, 20)
	slot.walkTag:Hide()
end

-- Everything else the bar shows: every other slot of every set, the shoulders' row and the class actions.
Walk.DIM = 0.25 -- (the author, 12 Dec 10:11 AM CT: "dim the other sets and just have" the four "lit up")
local function Others()
	local list, seen = {}, {}
	local face = {}
	for _, spot in ipairs(Walk.litSpots or Walk.FACES) do
		local slot = Slot(spot)
		if slot then
			face[slot] = true
		end
	end
	for _, layer in ipairs(ns.LAYERS_ORDER or { "" }) do
		for _, entry in ipairs(ns.SPOTS or {}) do
			local slot = UI.Bar.SlotOf(layer, entry.spot)
			if slot and not face[slot] and not seen[slot] then
				seen[slot] = true
				table.insert(list, slot)
			end
		end
	end
	local extras = UI.Bar.extras
	for _, shoulder in ipairs(extras and extras.shoulders or {}) do
		for _, part in ipairs({ shoulder.bg, shoulder.icon, shoulder.own, shoulder.lit }) do
			table.insert(list, part)
		end
	end
	for _, action in ipairs(extras and extras.actions or {}) do
		table.insert(list, action.holder or action)
	end
	return list
end

-- The four face buttons lit (on), one of them tagged Press (tag: a spot), or none. While they are
-- lit, the rest of the bar is dimmed; off puts it back.
local function Dim(on)
	for _, part in ipairs(Others()) do
		part:SetAlpha(on and Walk.DIM or 1)
	end
end
-- only: the face buttons to light (default the four; the Interact step lights the one Interact is on,
-- board InteractStep): the other face buttons are dimmed with the rest.
function Walk.Light(on, tag, only)
	local lit = {}
	for _, spot in ipairs(only or Walk.FACES) do
		lit[spot] = true
	end
	if UI.Bar and UI.Bar.SlotOf and Walk.lit and on then
		Dim(false) -- (what was dimmed for another set of lit buttons comes back first)
	end
	Walk.litSpots = on and (only or Walk.FACES) or Walk.litSpots
	if UI.Bar and UI.Bar.SlotOf and (on or Walk.lit) then
		Dim(on)
	end
	if not on then
		Walk.litSpots = nil
	end
	-- (A slot drawn again sets its own alpha back to 1, BarSlot.lua's Fill and its mirror of a game
	-- button: while lit, the dimming is put on again every 0.1 s. Only while the guide shows it.)
	if on and not Walk.ticker then
		Walk.ticker = life.Ticker(0.1, function()
			if Walk.lit then
				Dim(true)
			end
		end)
	elseif not on and Walk.ticker then
		Walk.ticker:Cancel()
		Walk.ticker = nil
	end
	for _, spot in ipairs(Walk.FACES) do
		local slot = Slot(spot)
		if slot and on and not slot.walkRing then
			Dress(slot)
		end
		if slot and slot.walkRing then
			local size = slot:GetWidth() or 0
			slot.walkRing:SetSize(size * RING, size * RING)
			slot.walkGlow:SetSize(size * GLOW, size * GLOW)
			slot.walkRing:SetShown((on and lit[spot]) and true or false)
			slot.walkGlow:SetShown((on and lit[spot]) and true or false)
			slot.walkTag:SetShown((on and spot == tag) and true or false)
		end
	end
	Walk.lit = on and true or false
end

-- The line at the foot of Quick Bind's box.
local function Line(banner)
	if Walk.line then
		return Walk.line
	end
	local line = CreateFrame("Frame", nil, banner)
	UI.Name(line, "bindwalk.line")
	line:SetHeight(Walk.H)
	line:SetPoint("BOTTOMLEFT", PAD, 14)
	line:SetPoint("BOTTOMRIGHT", -PAD, 14)
	line.box = UI.Background(line, C.box)
	line.count = UI.Text(line, "GameFontHighlightSmall", C.muted)
	line.count:SetPoint("LEFT", 14, 0)
	line.tick = line:CreateTexture(nil, "ARTWORK")
	line.tick:SetSize(18, 18)
	line.tick:SetAtlas("common-icon-checkmark")
	line.text = UI.Text(line, "GameFontHighlight", C.text)
	line.text.keySize = 22
	line.text:SetWordWrap(false)
	line.text:SetJustifyH("LEFT")
	Walk.line = line
	return line
end

-- Starts the walk (Quick Bind opened from the Bind strip's Try It).
function Walk.Start()
	Walk.on, Walk.had, Walk.done = true, false, false
	ns.Log("ui", "bind walk: start")
end

-- Ends it (Quick Bind closed): the line and the lit set go.
function Walk.Stop()
	if Walk.on then
		ns.Log("ui", "bind walk: end%s", Walk.done and " (done)" or "")
	end
	Walk.on = false
	if Walk.line then
		Walk.line:Hide()
	end
	Walk.Light(false)
end

-- After each change in Quick Bind (its Draw): the line says the next thing, from what is in hand.
-- Returns the room the line takes in the box (0 with no walk).
function Walk.Draw(state, overlay)
	if not (Walk.on and state and overlay and overlay.banner) then
		if Walk.line then
			Walk.line:Hide()
		end
		return 0
	end
	local sel = state.sel
	local inHand = sel and sel.own and not state.choosing and true or false
	if inHand then
		Walk.had = true
	elseif Walk.had and not Walk.done then
		Walk.done = true
		ns.Log("ui", "bind walk: put down")
		if ns.FirstSteps and ns.FirstSteps.Current() == "bind" then
			ns.FirstSteps.Done("bind")
		end
	end
	local line = Line(overlay.banner)
	local count, text
	if Walk.done and not inHand then
		count, text = "Try It · 3 of 3", "Bind done: any button takes any action.   {menu} Back to Setup"
	elseif inHand then
		local keys = ns.BindKeys(sel.layer, sel.spot)
		count = "Try It · 2 of 3"
		text = sel.loose and ("What was there is in your hand. Press %s: it goes on the empty button."):format(keys)
			or ("Its button is empty now. Press %s again: it goes back."):format(keys)
	else
		count, text = "Try It · 1 of 3", ("Press {%s} alone: what is on it comes into your hand."):format(Walk.EXAMPLE)
	end
	line.count:SetText(count)
	line.tick:SetShown(Walk.done and not inHand)
	line.text:ClearAllPoints()
	if line.tick:IsShown() then
		line.tick:ClearAllPoints()
		line.tick:SetPoint("LEFT", line.count, "RIGHT", 10, 0)
		line.text:SetPoint("LEFT", line.tick, "RIGHT", 6, 0)
	else
		line.text:SetPoint("LEFT", line.count, "RIGHT", 10, 0)
	end
	line.text:SetPoint("RIGHT", -14, 0)
	line.text:SetText(text)
	line:Show()
	Walk.Light(not Walk.had, Walk.EXAMPLE)
	return Walk.H + 10
end
