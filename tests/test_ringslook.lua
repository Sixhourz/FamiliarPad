-- Rings look: a ring is a wheel like the game's own (dark fill, rim, hub, a divider between each
-- two slices); the hub says what Centre Text picks; the fill follows Background; the pick shows
-- as Highlight says; a new pick rumbles (Light, Strong, Off); Sound on Cast clicks; a ring fades
-- in over Open Animation; Size and Where Rings Open are Edit Mode's; the game's Start menu keeps
-- its own look and opens where Position says; the page fits.

local DEVOTION, RETRIBUTION, CONCENTRATION = 10290, 7294, 19746
local SIZES = MOCK.SCREENS

function BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "PALADIN"
	MOCK.spells[DEVOTION] = { "Devotion Aura", 135893 }
	MOCK.spells[RETRIBUTION] = { "Retribution Aura", 135873 }
	MOCK.spells[CONCENTRATION] = { "Concentration Aura", 135933 }
	MOCK.spellbook = { { "Holy", 135920, { CONCENTRATION, DEVOTION } }, { "Retribution", 135873, { RETRIBUTION } } }
	GamepadRadial = CreateFrame("Frame", nil, UIParent)
	GamepadRadial.Background = GamepadRadial:CreateTexture(nil, "OVERLAY")
	GamepadRadial:SetPoint("CENTER", 312, 0)
	GamepadRadial:Hide()
end

function Run(ns)
	local UI = ns.UI
	local look = ns.db.ringLook
	local auras = ns.rings.auras
	ns.SetBind("LT", "top", "combat", { kind = "ring", name = "auras" })
	local display
	local function Open()
		MOCK.Stick(0, 0)
		MOCK.Triggers(true, false)
		MOCK.Press("PAD4")
		display = auras.display
		display:GetScript("OnUpdate")(display, 0)
	end
	local function Aim(x, y)
		MOCK.Stick(x, y)
		display:GetScript("OnUpdate")(display, 0.02)
	end
	local function Close()
		MOCK.Press("PAD4", true)
		MOCK.Triggers(false, false)
	end

	-- Centre Text, Background, fade in.
	Open()
	equal(display.name:GetText(), "Auras", "Ring, then pick: the ring's name first")
	-- The wheel: what stands a ring off the world (the author, 8 Dec, beside the game's own wheel).
	local wheel = display.wheel
	equal(wheel.fill:GetAlpha(), 0.85, "Background: the wheel's fill, 85% dark to start")
	contains(wheel.rim.texture, "Media\\Ring\\Wheel", "a rim and a hub round it")
	-- (The fill is FamiliarPad's own disc as big as the rim: its edge, drawn out to the middle of the
	-- rim, is always under it, so no ring of the world shows between them: the author, 11 Dec.)
	contains(wheel.fill.texture, "Media\\Ring\\Disc", "the fill is the disc drawn to the middle of the rim")
	equal(math.floor(wheel.fill:GetWidth() + 0.5), math.floor(wheel.rim:GetWidth() + 0.5), "as big as the rim")
	local outer = UI.WheelRadius(3)
	equal(wheel.rim:GetWidth(), 2 * outer, "as wide as the ring")
	near(outer * UI.WHEEL.icons, UI.RingRadius(3), 0.001, "the slices sit in the band between hub and rim")
	local shown = 0
	for _, spoke in ipairs(wheel.spokes) do
		shown = shown + (spoke[1]:IsShown() and 1 or 0)
	end
	equal(shown, 3, "three slices: three dividers")
	local _, _, x, y = unpack(wheel.spokes[1][1].startPoint)
	near(math.deg(math.atan2(x, y)), 60, 0.01, "the first halfway between slice 1 (top) and slice 2")
	near(math.sqrt(x * x + y * y), (UI.WHEEL.hubIn + UI.WHEEL.hubOut) / 2 * outer, 0.01, "from under the hub's ring")
	_, _, x, y = unpack(wheel.spokes[1][1].endPoint)
	near(math.sqrt(x * x + y * y), (UI.WHEEL.rimIn + UI.WHEEL.rimOut) / 2 * outer, 0.01, "to under the rim: the whole way, as the game's (the author, 11 Dec)")
	check(not wheel.slice:IsShown(), "no slice lit until the stick points")
	check(display.name:GetWidth() <= 2 * outer * UI.WHEEL.hubIn, "the name fits across the hub")
	check(display:GetAlpha() < 1, "it fades in")
	display:GetScript("OnUpdate")(display, 0.2)
	equal(display:GetAlpha(), 1, "and is whole after Open Animation's 0.1 s")
	MOCK.rumbles = {}
	Aim(0.9, -0.4)
	equal(display.name:GetText(), "Retribution Aura", "then the pick's")
	equal(MOCK.rumbles[1] and MOCK.rumbles[1][2], 0.25, "a new pick rumbles lightly")
	MOCK.Advance(0.1)
	equal(MOCK.rumbles[2], "stop", "for a moment")
	local slot = display.slots[2]
	equal(slot:GetWidth(), 44 * 1.2, "Bigger and lit: the pick grows")
	equal(slot.border.atlas, "gamepad-actionbar-circleslot-border-selected", "and is lit")
	check(wheel.slice:IsShown(), "with the slice lit")
	near(wheel.slice.rotation, -2 * math.pi / wheel.count, 0.001, "the whole of slice 2 lit, turned to it")
	equal(wheel.slice.texture, "Interface\\AddOns\\FamiliarPad\\Media\\Ring\\Slice" .. wheel.count, "a wedge the size of one slice")
	equal(wheel.spokes[1][2].colorTexture[1], UI.COLOR.gold[1], "the divider before it gold")
	equal(wheel.spokes[2][2].colorTexture[1], UI.COLOR.gold[1], "and the one after it")
	check(wheel.spokes[3][2].colorTexture[1] ~= UI.COLOR.gold[1], "the other bronze")
	MOCK.sounds = {}
	Close()
	equal(#MOCK.sounds, 0, "Sound on Cast is off to start")

	look.centre, look.back, look.highlight, look.rumble, look.sound, look.open = "pick", 0.3, "lit", "strong", true, 0
	ns.RebuildRings("test")
	Open()
	equal(display.name:GetText(), "", "Only the pick: nothing until a slice is picked")
	equal(display.wheel.fill:GetAlpha(), 0.3, "Background follows the setting")
	equal(display:GetAlpha(), 1, "Open Animation Off: whole at once")
	MOCK.rumbles = {}
	Aim(0.9, -0.4)
	equal(display.slots[2]:GetWidth(), 44, "Lit edge: the pick doesn't grow")
	equal(display.slots[2].border.atlas, "gamepad-actionbar-circleslot-border-selected", "but is lit")
	equal(MOCK.rumbles[1] and MOCK.rumbles[1][2], 0.6, "Strong rumble")
	MOCK.sounds = {}
	Close()
	equal(#MOCK.sounds, 1, "Sound on Cast: a click when a slice is cast")
	look.highlight, look.rumble, look.centre = "grow", "off", "none"
	Open()
	equal(display.name:GetText(), "", "Nothing: the middle stays empty")
	MOCK.rumbles = {}
	Aim(0.9, -0.4)
	equal(display.slots[2].border.atlas, "gamepad-actionbar-circleslot-border-normal", "Bigger: not lit")
	check(not display.wheel.slice:IsShown(), "and no slice lit")
	equal(display.slots[2]:GetWidth(), 44 * 1.2, "but bigger")
	equal(#MOCK.rumbles, 0, "Rumble Off")
	Close()
	for key, value in pairs(ns.defaults.ringLook) do look[key] = value end

	-- The page: Size and Where Rings Open are Edit Mode's.
	ns.db.welcomed = true
	ns.db.advanced = true
	UI.Open("Interface", "Rings look")
	local page = UI.CurrentPage()
	equal(page.tab, "Rings look", "Interface › Rings look opens")
	local function RowNamed(label)
		for _, row in ipairs(page.rows) do
			if row.label == label then return row end
		end
	end
	RowNamed("Size").set(1.3)
	equal(auras.frame:GetScale(), 1.3, "Size scales every ring")
	ns.db.layout.ring = { x = 100, y = 50 }
	equal(RowNamed("Where Rings Open").get(), "edit", "a ring moved in Edit Mode: Where Edit Mode puts it")
	RowNamed("Where Rings Open").set("centre")
	check(ns.db.layout.ring == nil, "Screen centre: rings open in the middle")
	RowNamed("Where Rings Open").set("edit")
	equal(ns.db.layout.ring.x, 100, "and the Edit Mode place comes back")
	for _, size in ipairs(SIZES) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		for _, view in ipairs({ false, true }) do
			ns.db.advanced = view
			UI.ShowPage(page)
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("rings look at %dx%d: %s"):format(size[1], size[2], problem.text))
			end
		end
	end

	-- The game's Start menu: its own wheel, at the game's own place and size.
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	GamepadRadial:Show()
	MOCK.Flush()
	equal(GamepadRadial.Background:GetAlpha(), 1, "the Start menu keeps the game's own wheel")
	equal(GamepadRadial:GetScale(), 1, "at the game's size")
	local _, _, _, x = GamepadRadial:GetPoint(1)
	equal(x, 312, "at the game's place, off the bar")
	GamepadRadial:Hide()
	look.startAt = "centre"
	GamepadRadial:Show()
	equal(GamepadRadial:GetScale(), 1.3, "in the middle: at the rings' size")
	_, _, _, x = GamepadRadial:GetPoint(1)
	equal(x, 0, "in the middle of the screen")
	GamepadRadial:Hide()
	look.startAt = "rings"
	GamepadRadial:Show()
	_, _, _, x = GamepadRadial:GetPoint(1)
	equal(math.floor(x * 1.3 + 0.5), 100, "or where rings open")
	GamepadRadial:Hide()
	look.startAt = "game"
	GamepadRadial:Show()
	_, _, _, x = GamepadRadial:GetPoint(1)
	equal(GamepadRadial:GetScale(), 1, "back at the game's place: the game's size")
	equal(x, 312, "and place")
	GamepadRadial:Hide()
	equal(GamepadRadial.Background:GetAlpha(), 1, "its look never touched")
	GamepadRadial = nil
	ns.db.layout.ring, ns.db.layout.ringScale = nil, 1
end
