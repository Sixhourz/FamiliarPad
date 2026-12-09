-- Padline's own targeting (the author, 9 Dec: "we should switch to using our own ... so it matches
-- WoW Forever's own one-to-one").
--
-- Scope: LB and RB are Padline's buttons, and so is every button of their layers. What each
-- does until changed is what Forever's own targeting bars do. Not in scope: the D-pad over raid
-- frames in a raid, and the Shortcuts bar's buttons that hand the pad to the game's own frames.
--
-- Promises:
--  1. LB tapped targets the nearest friend, RB the nearest enemy: on the release, and only if
--     no other button was pressed while it was held.
--  2. LB held + A / X / B: self, pet, the target's target. + D-pad up, right, down, left:
--     party member 1 to 4. + Y: the next target marker.
--  3. RB held + A / X / B / Y: the last enemy, Shoot (by the ranged weapon), the target's
--     target, the marker before.
--  4. LB + RB held + A / X / B: focus, sheathe, bags; D-pad down: Padline's chat keyboard.
--  5. A button with nothing there (RB + D-pad) does nothing: never the bare button's action.
--  6. Every one of these can be changed like any bind; Unbind Key gives the default back.
--  7. Nothing of the game's targeting is clicked, and no script runs from a button.
--  8. The game's class buttons under the side bars are switched off, so LT + LB is Padline's.
--  9. With a trigger held, the trigger's layer wins, and a shoulder pressed then acts at once.
-- 10. Padline's bar and Keybindings show these actions on the shoulder layers.
-- 11. With Padline's Targeting off, the shoulders are the game's again.
--
-- Done when seen in the game: tap L1 with a friend near (targeted), hold L1 and press Cross
-- (yourself targeted, and letting go of L1 targets nobody else), tap R1 at an enemy, hold L2
-- and press L1 (no aura pop-up of the game's).

local clicks = {}

function BeforeLoad()
	MOCK.geometry = true
	local main = CreateFrame("Frame", "GamepadMainActionBarFrame", UIParent)
	main:SetSize(656, 202)
	main:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 110)
	local unit = CreateFrame("Frame", nil, main)
	main.PageUnit = unit
	unit.actionBars = {}
	for _, key in ipairs({ "TopCenteredAnchor", "LeftCenteredAnchor", "RightCenteredAnchor", "BottomCenteredAnchor" }) do
		unit[key] = CreateFrame("Frame", nil, unit)
	end
	for _, side in ipairs({ "Left", "Right" }) do
		local slot = CreateFrame("CheckButton", nil, unit)
		slot.protected = true
		slot.icon = slot:CreateTexture()
		slot:SetAttribute("type", "flyout")
		unit[side .. "ClassAction"] = slot
	end
	MainMenuBarBackpackButton = CreateFrame("Button", nil, UIParent)
	MOCK.spells[5019] = { "Shoot", 135139 }
	MOCK.cvarValues.GamePadEmulateCtrl = "PADLSHOULDER"
	MOCK.cvarValues.GamePadEmulateShift = "PADLTRIGGER"
end

-- A press and a release with the shoulders as given held.
local function Tap(key, lb, rb, lt)
	MOCK.Shoulders(lb, rb)
	MOCK.Triggers(lt or false, false)
	MOCK.Press(key)
	MOCK.Press(key, true)
end

local function Shoulder(key, also)
	local lb = key == "PADLSHOULDER"
	MOCK.fired = {}
	MOCK.Triggers(false, false)
	MOCK.Shoulders(lb, not lb)
	MOCK.Press(key)
	local downFired = #MOCK.fired
	if also then
		MOCK.Press(also)
		MOCK.Press(also, true)
	end
	MOCK.Shoulders(false, false)
	MOCK.Press(key, true)
	return downFired
end

function Run(ns)
	local UI = ns.UI
	check(ns.OwnTargeting(), "Padline's Targeting is on from the start")

	-- 1. The taps.
	local downFired = Shoulder("PADLSHOULDER")
	equal(downFired, 0, "LB down: nothing yet")
	equal(MOCK.fired[1], "macro:/targetfriend", "LB let go with nothing else pressed: Target Nearest Friend")
	Shoulder("PADRSHOULDER")
	equal(MOCK.fired[1], "macro:/targetenemy", "RB tapped: Target Nearest Enemy")

	-- 2. LB's layer, and no tap after it.
	Shoulder("PADLSHOULDER", "PAD1")
	equal(MOCK.fired[1], "macro:/target player", "LB + A: yourself")
	equal(#MOCK.fired, 1, "and letting go of LB targets nobody else")
	local wanted = { PAD3 = "/target pet", PAD2 = "/assist", PADDUP = "/target party1", PADDRIGHT = "/target party2",
		PADDDOWN = "/target party3", PADDLEFT = "/target party4", PAD4 = "/padline mark next" }
	for key, text in pairs(wanted) do
		Shoulder("PADLSHOULDER", key)
		equal(MOCK.fired[1], "macro:" .. text, "LB + " .. key)
		equal(#MOCK.fired, 1, "LB + " .. key .. ": one action")
	end

	-- 3. RB's layer. Shoot follows the ranged weapon.
	Shoulder("PADRSHOULDER", "PAD1")
	equal(MOCK.fired[1], "macro:/targetlastenemy", "RB + A: the last enemy")
	Shoulder("PADRSHOULDER", "PAD2")
	equal(MOCK.fired[1], "macro:/assist", "RB + B: the target's target")
	Shoulder("PADRSHOULDER", "PAD4")
	equal(MOCK.fired[1], "macro:/padline mark previous", "RB + Y: the marker before")
	Shoulder("PADRSHOULDER", "PAD3")
	equal(#MOCK.fired, 0, "RB + X with no ranged weapon: nothing")
	-- 5. Nothing there: nothing, not the bare D-pad's action.
	Shoulder("PADRSHOULDER", "PADDUP")
	equal(#MOCK.fired, 0, "RB + D-pad up: nothing there, nothing done")

	-- 4. Both shoulders.
	MOCK.fired = {}
	MOCK.Shoulders(true, false)
	MOCK.Press("PADLSHOULDER")
	MOCK.Shoulders(true, true)
	MOCK.Press("PADRSHOULDER")
	MOCK.Press("PAD1")
	MOCK.Press("PAD1", true)
	equal(MOCK.fired[1], "macro:/target focus", "LB + RB + A: the focus")
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	equal(MOCK.fired[2], "macro:/click MainMenuBarBackpackButton", "LB + RB + B: bags, by the game's own button")
	MOCK.Shoulders(false, true)
	MOCK.Press("PADLSHOULDER", true)
	MOCK.Shoulders(false, false)
	MOCK.Press("PADRSHOULDER", true)
	equal(#MOCK.fired, 2, "both let go: no tap of either")
	MOCK.fired = {}
	MOCK.Shoulders(true, false)
	MOCK.Press("PADLSHOULDER")
	MOCK.Shoulders(true, true)
	MOCK.Press("PADRSHOULDER")
	MOCK.Shoulders(false, true)
	MOCK.Press("PADLSHOULDER", true)
	MOCK.Shoulders(false, false)
	MOCK.Press("PADRSHOULDER", true)
	equal(#MOCK.fired, 0, "both pressed and let go with nothing else: no tap (they were held for their layer)")

	-- The markers themselves.
	MOCK.units.target = { name = "Kobold" }
	local marker
	GetRaidTargetIndex = function() return marker end
	SetRaidTarget = function(_, index) marker = index ~= 0 and index or nil end
	equal(ns.StepMarker(1), 1, "no marker: the first")
	equal(ns.StepMarker(1), 2, "then the next")
	marker = 8
	equal(ns.StepMarker(1), 0, "after the last: off")
	equal(ns.StepMarker(-1), 8, "the one before, from none: the last")
	GetRaidTargetIndex, SetRaidTarget = nil, nil
	MOCK.units.target = nil

	-- 7. No script, no game targeting button.
	for _, entry in ipairs(ns.SPOTS) do
		local button = _G["PadlineButton" .. entry.index]
		for attribute, value in pairs(button and button.attributes or {}) do
			check(not (type(value) == "string" and value:find("/run", 1, true)), entry.spot .. " " .. tostring(attribute) .. ": no script")
		end
	end
	equal(#clicks, 0, "nothing of the game's targeting clicked")

	-- 6. Changed like any bind; Unbind Key gives the default back.
	ns.SetBind("LB", "bottom", "combat", { kind = "command", name = "SITORSTAND" })
	Shoulder("PADLSHOULDER", "PAD1")
	equal(MOCK.fired[1], "macro:/sit", "LB + A changed: the new action")
	ns.SetBind("LB", "bottom", "combat", nil)
	Shoulder("PADLSHOULDER", "PAD1")
	equal(MOCK.fired[1], "macro:/target player", "unbound: Target Self again")
	ns.SetBind("", "lb", "combat", { kind = "command", name = "TARGETSELF" })
	Shoulder("PADLSHOULDER")
	equal(MOCK.fired[1], "macro:/target player", "LB's own tap can be changed too")
	ns.SetBind("", "lb", "combat", nil)

	-- 9. A trigger held: its layer wins, and a shoulder acts at once.
	ns.SetBind("LT", "lb", "combat", { kind = "command", name = "SITORSTAND" })
	MOCK.fired = {}
	MOCK.Triggers(true, false)
	MOCK.Shoulders(true, false)
	MOCK.Press("PADLSHOULDER")
	equal(MOCK.fired[1], "macro:/sit", "LT held, LB pressed: LT + LB's action, on the press")
	MOCK.Shoulders(false, false)
	MOCK.Press("PADLSHOULDER", true)
	equal(#MOCK.fired, 1, "and no tap after")
	MOCK.Triggers(false, false)
	ns.SetBind("LT", "lb", "combat", nil)

	-- 8. The game's class buttons are off.
	local unit = GamepadMainActionBarFrame.PageUnit
	check(ns.ClassSlotsOff(), "the game's class buttons are switched off")
	equal(unit.LeftClassAction:GetAttribute("*type1"), "macro", "its click is an empty macro")
	equal(unit.LeftClassAction:GetAttribute("*macrotext1"), "", "with nothing in it")
	check(not unit.LeftClassAction:IsShown() and not unit.RightClassAction:IsShown(), "and both are hidden")

	equal(GetCVar("GamePadEmulateCtrl"), "none", "LB is no longer the game's stand-in for Ctrl (it would not arrive as a key)")
	equal(GetCVar("GamePadEmulateShift"), "PADLTRIGGER", "a trigger's stand-in is left alone")

	-- LT + LB: Padline's ring where the game's class button was.
	MOCK.class = "PALADIN"
	if ns.rings.auras then
		local ringDefault = ns.DefaultAction("LT", "lb")
		equal(ringDefault and ringDefault.kind, "ring", "a paladin's LT + LB: a ring")
		equal(ringDefault and ringDefault.name, "auras", "the Auras ring")
	end

	-- 10. The bar and Keybindings show them.
	local Bar = UI.Bar
	equal(ns.ActionText(Bar.Shows("LB", "bottom")), ns.ActionText({ kind = "command", name = "TARGETSELF" }), "the bar's LB layer: A is Target Self")
	equal(Bar.Shows("RB", "up"), nil, "RB + D-pad up: empty")
	UI.Open("Keybindings", "Binds")
	local keys = UI.CurrentPage()
	local function Open(name)
		for index, entry in ipairs(keys.list) do
			if entry.fold and entry.text == name and not entry.open then
				keys.at = index
				MOCK.Pad("PAD1")
			end
		end
	end
	Open("Special actions")
	Open("Targeting")
	Open("Party and Combat")
	local where = {}
	for _, entry in ipairs(keys.list) do
		if entry.action then
			where[entry.action.name or ""] = UI.PlaceKeys(ns.Places(entry.action, keys.map), entry.game)
		end
	end
	equal(where.TARGETSELF, "{lb} + {bottom}", "Keybindings: Target Self says LB + A")
	equal(where.TARGETPARTYMEMBER1, "{lb} + {up}", "party member 1: LB + D-pad up")
	equal(where.TARGETNEARESTFRIEND, "{lb}", "Target Nearest Friend: LB itself")
	MOCK.Flush()
	MOCK.ResolveLayout()
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
		check(false, "keybindings with Padline's targeting: " .. problem.text)
	end
	UI.Toggle()

	-- 11. Off: the game's again.
	ns.SetOwnTargeting(false)
	equal(ns.DefaultAction("LB", "bottom"), nil, "off: no default of Padline's")
	check(not ns.SpotChanged("lb") and not ns.SpotChanged("bottom"), "off: the shoulders and A are the game's")
	check(not ns.ClassSlotsOff(), "and the game's class buttons are its own again")
	equal(unit.LeftClassAction:GetAttribute("*type1"), nil, "nothing of Padline's left on them")
	equal(GetCVar("GamePadEmulateCtrl"), "PADLSHOULDER", "and LB stands in for Ctrl again")
	ns.SetOwnTargeting(true)
	check(ns.SpotChanged("lb"), "on again: LB is Padline's")
	MainMenuBarBackpackButton = nil
	GamepadMainActionBarFrame = nil
end
