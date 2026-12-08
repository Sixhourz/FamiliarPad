-- Rings look: the middle says what Centre Text picks; the background follows Background; the
-- pick shows as Highlight says; a new pick rumbles (Light, Strong, Off); Sound on Cast clicks;
-- a ring fades in over Open Animation; Size and Where Rings Open are Edit Mode's; the game's
-- Start menu gets the ring look and goes back to the game's own when Off; the page fits.

local DEVOTION, RETRIBUTION, CONCENTRATION = 10290, 7294, 19746
local SIZES = { { 1280, 800 }, { 1920, 1080 }, { 3440, 1440 } }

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
	equal(display.back:GetAlpha(), 0.6, "Background: 60% to start")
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
	MOCK.sounds = {}
	Close()
	equal(#MOCK.sounds, 0, "Sound on Cast is off to start")

	look.centre, look.back, look.highlight, look.rumble, look.sound, look.open = "pick", 0.3, "lit", "strong", true, 0
	ns.RebuildRings("test")
	Open()
	equal(display.name:GetText(), "", "Only the pick: nothing until a slice is picked")
	equal(display.back:GetAlpha(), 0.3, "Background follows the setting")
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

	-- The game's Start menu: the ring look by default, at the game's own place and size.
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	GamepadRadial:Show()
	MOCK.Flush()
	equal(GamepadRadial.Background:GetAlpha(), 0, "the Start menu's wheel gives way to the ring background")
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
	look.startLook = false
	GamepadRadial:Show()
	equal(GamepadRadial.Background:GetAlpha(), 1, "Off: the game's own look")
	equal(GamepadRadial:GetScale(), 1, "and size")
	_, _, _, x = GamepadRadial:GetPoint(1)
	equal(x, 312, "and place")
	GamepadRadial:Hide()
	GamepadRadial = nil
	ns.db.layout.ring, ns.db.layout.ringScale = nil, 1
end
