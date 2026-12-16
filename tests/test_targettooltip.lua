-- Target Tooltip: targeting something shows its tooltip, in FamiliarPad's own named tooltip, at the
-- game's default spot; it goes after Show For (a new target starts the time again), or stays
-- until the target changes; never two for one unit (it waits while GameTooltip shows the
-- target, and sits above GameTooltip when that shows another); hidden with FamiliarPad's window,
-- a ring, a vehicle, a cinematic; Off shows none; in a fight its health bar stays quiet.
-- Show For has no "As the Game's Soft Target" when the client has no such time, and greys out
-- while the switch is Off. The page fits at every size.

local SIZES = MOCK.SCREENS
local WOLF, BOAR = "Creature-0-1-36-1-299-0000000001", "Creature-0-1-36-1-113-0000000002"

function BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "PALADIN"
	MOCK.spells[10290] = { "Devotion Aura", 135893 }
	MOCK.spellbook = { { "Holy", 135920, { 10290 } } }
end

function Run(ns)
	local UI, Tip = ns.UI, ns.UI.TargetTooltip
	ns.db.welcomed = true
	MOCK.unitNames.wolf, MOCK.unitNames.boar = "Young Wolf", "Stonetusk Boar"

	-- The choices, without the game's time (no Lua file of 71346 names it).
	local texts = {}
	for _, choice in ipairs(Tip.Choices()) do table.insert(texts, choice[2]) end
	equal(table.concat(texts, ", "), "3 s, 5 s, 10 s, Until the Target Changes", "no game time: As the Game's Soft Target is left out")
	equal(Tip.ShowFor(), 5, "and 5 s is the default")
	check(Tip.On(), "On by default")

	-- Targeting shows it, for 5 s.
	MOCK.units.wolf = WOLF
	MOCK.Target(WOLF)
	local tip = _G.FamiliarPadTargetTooltip
	check(tip ~= nil, "its own tooltip, named FamiliarPadTargetTooltip")
	check(tip ~= GameTooltip, "never GameTooltip, which the crosshair owns")
	check(tip:IsShown(), "targeting shows it")
	equal(tip.unit, "target", "for the target")
	check(MOCK.defaultAnchored > 0, "at the game's default tooltip spot")
	check(not tip.StatusBar:IsShown(), "its health bar is hidden")
	MOCK.Advance(4)
	check(tip:IsShown(), "still up at 4 s")
	MOCK.Advance(1.1)
	check(not tip:IsShown(), "gone after Show For's 5 s")

	-- A new target starts the time again.
	MOCK.Target(WOLF)
	MOCK.Advance(3)
	MOCK.units.boar = BOAR
	MOCK.Target(BOAR)
	MOCK.Advance(3)
	check(tip:IsShown(), "a new target at 3 s: up 3 s later (the first timer is void)")
	MOCK.Advance(2.1)
	check(not tip:IsShown(), "and gone 5 s after the new target")

	-- No target hides it.
	MOCK.Target(WOLF)
	MOCK.Target(nil)
	check(not tip:IsShown(), "no target: hidden")

	-- Never two for one unit.
	MOCK.Target(WOLF)
	MOCK.ShowUnitTooltip("wolf")
	check(not tip:IsShown(), "GameTooltip shows the target (crosshair on it): ours waits hidden")
	check(GameTooltip:IsShown() and GameTooltip.unit == "wolf", "the game's own crosshair tooltip still shows")
	MOCK.Advance(1)
	GameTooltip:Hide()
	MOCK.Flush()
	check(tip:IsShown(), "GameTooltip lets go: ours shows for the time left")
	MOCK.ShowUnitTooltip("boar")
	check(tip:IsShown(), "GameTooltip shows another unit: ours stays")
	local point, relative = tip:GetPoint(1)
	check(point == "BOTTOMRIGHT" and relative == GameTooltip, "just above GameTooltip")
	GameTooltip:Hide()
	MOCK.Flush()
	check(tip:IsShown(), "GameTooltip goes: still shown")
	local _, back = tip:GetPoint(1)
	check(back ~= GameTooltip, "back at the default spot")
	equal(tip.unit, "target", "filled again for the target after the move")
	MOCK.Advance(4.1)
	check(not tip:IsShown(), "and gone when the 5 s are up")

	-- Until the Target Changes.
	Tip.SetShowFor(0)
	MOCK.Target(WOLF)
	MOCK.Advance(60)
	check(tip:IsShown(), "Until the Target Changes: up after a minute")
	MOCK.Target(nil)
	check(not tip:IsShown(), "and gone when there is no target")
	Tip.SetShowFor(5)

	-- In the way: FamiliarPad's window, a ring, a vehicle, a cinematic.
	MOCK.Target(WOLF)
	UI.Open("Targeting", "Targeting Options")
	check(not tip:IsShown(), "FamiliarPad's window opens: hidden")
	UI.window:Hide()
	check(tip:IsShown(), "window closed within the time: back")
	ns.SetBind("LT", "top", "combat", { kind = "ring", name = "auras" })
	MOCK.Stick(0, 0)
	MOCK.Triggers(true, false)
	MOCK.Press("PAD4")
	check(ns.rings.auras.frame:IsShown(), "a ring opens")
	check(not tip:IsShown(), "a ring open: hidden")
	MOCK.Press("PAD4", true)
	MOCK.Triggers(false, false)
	check(not ns.rings.auras.frame:IsShown(), "the ring closes")
	check(tip:IsShown(), "ring closed: back")
	MOCK.vehicle = true
	MOCK.Fire("UNIT_ENTERED_VEHICLE", "player")
	check(not tip:IsShown(), "in a vehicle: hidden")
	MOCK.Target(BOAR)
	check(not tip:IsShown(), "a new target in a vehicle: still hidden")
	MOCK.vehicle = nil
	MOCK.Fire("CINEMATIC_START")
	MOCK.Target(WOLF)
	check(not tip:IsShown(), "in a cinematic: hidden")
	MOCK.Fire("CINEMATIC_STOP")
	check(tip:IsShown(), "cinematic over within the time: back")

	-- In a fight: shown, the health bar quiet.
	MOCK.EnterCombat()
	MOCK.Target(BOAR)
	check(tip:IsShown(), "in a fight: shown")
	tip.StatusBar:Show()
	check(not tip.StatusBar:IsShown(), "its health bar stays hidden (the game's health is a secret number there)")
	MOCK.LeaveCombat()

	-- Off: none.
	ns.db.targetTooltip = false
	MOCK.Target(WOLF)
	check(not tip:IsShown(), "Off: no tooltip")
	ns.db.targetTooltip = nil

	-- The page: Targeting › Target Tooltip, Show For greyed while Off.
	UI.Open("Targeting", "Target Tooltip")
	local page = UI.CurrentPage()
	equal(page.tab, "Target Tooltip", "Targeting › Target Tooltip opens")
	local switch, showFor = page.rows[1], page.rows[2]
	equal(switch.label, "Target Tooltip", "first row: the switch")
	equal(showFor.label, "Show For", "second row: Show For")
	equal(UI.RowValue(showFor), "5 s", "Show For reads 5 s")
	UI.Select(page, 2)
	MOCK.Pad("PADDRIGHT")
	equal(UI.RowValue(showFor), "10 s", "D-pad Right: 10 s")
	UI.Select(page, 1)
	MOCK.Pad("PAD1")
	check(not Tip.On(), "Cross on the switch: Off")
	check(UI.RowDimmed(showFor), "Show For greys out")
	equal(showFor.frame:GetAlpha(), 0.5, "drawn at half")
	UI.Select(page, 2)
	MOCK.Pad("PADDRIGHT")
	equal(UI.RowValue(showFor), "10 s", "greyed: the D-pad leaves it as it is")
	MOCK.Pad("PAD4")
	equal(UI.RowValue(showFor), "10 s", "and Triangle (default) does too")
	UI.Select(page, 1)
	MOCK.Pad("PAD1")
	check(Tip.On() and not UI.RowDimmed(showFor), "On again: Show For back")
	equal(showFor.frame:GetAlpha(), 1, "drawn whole")
	check(page.live ~= nil, "the page has Live Preview")
	for _, size in ipairs(SIZES) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("target tooltip page at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	UI.window:Hide()
	Tip.SetShowFor(5)

	-- With the game's time: the choice is there and is the default.
	MOCK.cvarValues.SoftTargetTooltipDurationMs = "2000"
	equal(Tip.Choices()[1][2], "As the Game's Soft Target", "the game has a time: As the Game's Soft Target first")
	ns.db.targetTooltipFor = nil
	equal(Tip.ShowFor(), "game", "and it is the default")
	MOCK.Target(BOAR)
	MOCK.Advance(2.1)
	check(not tip:IsShown(), "gone after the game's 2 s")
	MOCK.cvarValues.SoftTargetTooltipDurationMs = nil
	equal(Tip.ShowFor(), 5, "the choice gone: back to 5 s")

	-- Ring slice tooltips: the lit slice's tooltip after 0.25 s, beside the wheel, in the same frame.
	MOCK.Target(nil)
	local auras = ns.rings.auras
	local display = auras.display
	MOCK.Stick(0, 0)
	MOCK.Triggers(true, false)
	MOCK.Press("PAD4")
	check(auras.frame:IsShown(), "the Auras ring opens")
	MOCK.Stick(0, 0.9)
	display:GetScript("OnUpdate")(display, 0.02)
	equal(display.at, 1, "the stick lights Devotion Aura")
	check(not tip:IsShown(), "no tooltip at once")
	MOCK.Advance(0.06)
	check(tip:IsShown(), "after Tooltip Delay's 0.05 s (the author, 12 Dec) the slice's tooltip shows")
	equal(tip.spellID, 10290, "the game's own tooltip for the spell")
	local _, anchor = tip:GetPoint(1)
	check(anchor == display, "beside the wheel")
	MOCK.units.boar = BOAR
	MOCK.Target(BOAR)
	check(tip:IsShown() and tip.spellID == 10290, "a new target while the ring is open: the slice's tooltip stays")
	MOCK.Stick(0, 0)
	MOCK.Press("PAD4", true)
	MOCK.Triggers(false, false)
	check(not auras.frame:IsShown(), "let go: the ring closes")
	check(not tip:IsShown() or tip.unit == "target", "and the slice's tooltip goes")
	MOCK.Target(nil)
	-- Tooltip Delay 0.25 s: not at 0.1 s, then shown.
	ns.db.ringLook.tipDelay = 0.25
	MOCK.Stick(0, 0)
	MOCK.Triggers(true, false)
	MOCK.Press("PAD4")
	MOCK.Stick(0, 0.9)
	display:GetScript("OnUpdate")(display, 0.02)
	MOCK.Advance(0.1)
	check(not tip:IsShown(), "Tooltip Delay 0.25 s: none at 0.1 s")
	MOCK.Advance(0.16)
	check(tip:IsShown(), "Tooltip Delay 0.25 s: shown after it")
	MOCK.Stick(0, 0)
	MOCK.Press("PAD4", true)
	MOCK.Triggers(false, false)
	ns.db.ringLook.tipDelay = nil
	MOCK.Target(nil)
	ns.db.ringLook.tips = false
	MOCK.Stick(0, 0)
	MOCK.Triggers(true, false)
	MOCK.Press("PAD4")
	MOCK.Stick(0, 0.9)
	display:GetScript("OnUpdate")(display, 0.02)
	MOCK.Advance(0.3)
	check(not tip:IsShown(), "Slice Tooltips Off: none")
	MOCK.Stick(0, 0)
	MOCK.Press("PAD4", true)
	MOCK.Triggers(false, false)
	ns.db.ringLook.tips = nil

	-- /fpad check names the game's soft-target tooltip settings.
	local found
	for _, line in ipairs(ns.CheckGame()) do
		if line.text:find("^Target Tooltip:") then found = line.text end
	end
	check(found and found:find("Enemy=") and found:find("DurationMs=none"), "check line: " .. tostring(found))
end
