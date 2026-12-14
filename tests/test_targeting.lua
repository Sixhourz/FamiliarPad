-- FamiliarPad's own targeting (the author, 9 Dec: "we should switch to using our own ... so it matches
-- WoW Forever's own one-to-one").
--
-- Scope: LB and RB are FamiliarPad's buttons, and so is every button of their layers. What each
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
--  4. LB + RB held + A / X / B: focus, sheathe, bags; D-pad down: FamiliarPad's chat keyboard.
--  5. A button with nothing there (RB + D-pad) does nothing: never the bare button's action.
--  6. Every one of these can be changed like any bind; Unbind Key gives the default back.
--  7. Nothing of the game's targeting is clicked, and no script runs from a button.
--  8. The game's class buttons under the side bars are switched off, so LT + LB is FamiliarPad's.
--  9. With a trigger held, the trigger's layer wins, and a shoulder pressed then acts at once.
-- 10. FamiliarPad's bar and Keybindings show these actions on the shoulder layers.
-- 11. With FamiliarPad's Targeting off, the shoulders are the game's again.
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
	-- (The game's Inspect, the top face button of its top bar: it acts on the up click.)
	local inspect = CreateFrame("Button", "GameInspect", UIParent)
	inspect:SetScript("OnClick", function(_, _, down)
		table.insert(clicks, "inspect " .. (down and "down" or "up"))
	end)
	unit.actionBars.topBar = { GetActionButtonByIndex = function(_, index) return index == 6 and inspect or nil end }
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
	check(ns.OwnTargeting(), "FamiliarPad's Targeting is on from the start")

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
		PADDDOWN = "/target party3", PADDLEFT = "/target party4" }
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
	-- (The markers: the game's own secure action on FamiliarPad's button, clicked by the macro.
	-- SetRaidTarget itself is forbidden to addons here: the author's log, 9 Dec.)
	check(FamiliarPadMark ~= nil, "the marker button is there by name, for the macro to click")
	equal(FamiliarPadMark:GetAttribute("type"), "raidtarget", "and it is the game's own marker action")
	equal(FamiliarPadMark:GetAttribute("unit"), "target", "on the target")
	Shoulder("PADLSHOULDER", "PAD4")
	equal(MOCK.fired[1], "macro:/click FamiliarPadMark LeftButton 1", "LB + Y: the next marker, by a click of the marker button")
	equal(MOCK.fired[2], "raidtarget:set:1", "no marker: the first")
	equal(#MOCK.fired, 2, "one marker a press (the release gives none)")
	Shoulder("PADLSHOULDER", "PAD4")
	equal(MOCK.fired[2], "raidtarget:set:2", "then the next")
	Shoulder("PADRSHOULDER", "PAD4")
	equal(MOCK.fired[1], "macro:/click FamiliarPadMark RightButton 1", "RB + Y: the marker before")
	equal(MOCK.fired[2], "raidtarget:set:1", "back to the first")
	Shoulder("PADRSHOULDER", "PAD4")
	equal(MOCK.fired[2], "raidtarget:clear", "before the first: off")
	Shoulder("PADRSHOULDER", "PAD4")
	equal(MOCK.fired[2], "raidtarget:set:8", "the one before, from none: the last")
	Shoulder("PADLSHOULDER", "PAD4")
	equal(MOCK.fired[2], "raidtarget:clear", "after the last: off")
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

	-- The markers follow the target: out of a fight the button is told which one it wears.
	MOCK.units.target = { name = "Kobold" }
	local marker = 5
	GetRaidTargetIndex = function() return marker end
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	equal(FamiliarPadMark:GetAttribute("pl-at"), 5, "a new target: the button knows the marker it wears")
	MOCK.fired = {}
	FamiliarPadMark:Click("LeftButton", true)
	equal(MOCK.fired[1], "raidtarget:set:6", "and the next press gives the one after it")
	FamiliarPadMark:Click("LeftButton", false)
	equal(#MOCK.fired, 1, "a release gives none")
	marker = nil
	MOCK.Fire("RAID_TARGET_UPDATE")
	equal(FamiliarPadMark:GetAttribute("pl-at"), 0, "a marker taken off by someone else: known too")
	-- In a fight nothing may be told to the button: it walks on from the last it gave.
	MOCK.combat = true
	marker = 3
	local okFight = pcall(MOCK.Fire, "PLAYER_TARGET_CHANGED")
	check(okFight, "a target change in a fight touches no secure button")
	equal(FamiliarPadMark:GetAttribute("pl-at"), 0, "in a fight the button keeps its own count")
	MOCK.combat = false
	MOCK.Fire("PLAYER_REGEN_ENABLED")
	equal(FamiliarPadMark:GetAttribute("pl-at"), 3, "after the fight it is told again")
	GetRaidTargetIndex = nil
	MOCK.units.target = nil
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	check(ns.StepMarker == nil, "no code of FamiliarPad's calls SetRaidTarget")

	-- Pings: the game's own /ping, a unit first, else the spot; by number, in the game's words.
	local ping = ns.SPECIALS.PINGATTACK
	equal(ping.Macro(), "/ping [@mouseover,exists][@target,exists] 1\n/stopmacro [@mouseover,exists][@target,exists]\n/ping 1",
		"Ping: Attack is the game's /ping on a unit, else the spot, one ping a press")
	equal(ns.SPECIALS.PING.Macro(), "/ping [@mouseover,exists][@target,exists]\n/stopmacro [@mouseover,exists][@target,exists]\n/ping",
		"Ping with no kind: the game picks it")
	equal(ns.SPECIALS.PINGASSIST.Macro():match("/ping (%d)$"), "4", "Assist is kind 4")
	equal(ns.ActionText({ kind = "special", name = "PINGONMYWAY" }), "Ping: On My Way", "named in the game's words")
	local listed = {}
	for _, entry in ipairs(ns.SPECIAL_ACTIONS) do
		listed[entry.action.name] = entry
	end
	for _, name in ipairs({ "PING", "PINGATTACK", "PINGWARNING", "PINGONMYWAY", "PINGASSIST" }) do
		check(listed[name] and listed[name].which == "combat", name .. " is in the special actions list, for a fight")
		check(#ns.SPECIALS[name].Macro() <= 255, name .. " fits a macro")
		check(not ns.SPECIALS[name].Macro():find("/run", 1, true), name .. " runs no script")
	end

	-- 7. No script, no game targeting button.
	for _, entry in ipairs(ns.SPOTS) do
		local button = _G["FamiliarPadButton" .. entry.index]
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

	-- LT + LB: FamiliarPad's ring where the game's class button was.
	MOCK.class = "PALADIN"
	if ns.rings.auras then
		local ringDefault = ns.DefaultAction("LT", "lb")
		equal(ringDefault and ringDefault.kind, "ring", "a paladin's LT + LB: a ring")
		equal(ringDefault and ringDefault.name, "auras", "the Auras ring")
	end
	-- A druid's forms on LT + LB, a warrior's stances on RT + RB (the game's class button's sides,
	-- classspellflyout.lua): the class ring, made from the game's form bar, named for the class.
	MOCK.class = "DRUID"
	ns.RebuildRings("test: druid")
	equal(ns.rings.forms and ns.rings.forms.name, "Forms", "a druid's class ring: Forms")
	local druid = ns.DefaultAction("LT", "lb")
	equal(druid and druid.name, "forms", "a druid's LT + LB: the Forms ring")
	equal(ns.DefaultAction("RT", "rb"), nil, "(and RT + RB stays free)")
	MOCK.class = "WARRIOR"
	ns.RebuildRings("test: warrior")
	equal(ns.rings.forms and ns.rings.forms.name, "Stances", "a warrior's class ring: Stances")
	local warrior = ns.DefaultAction("RT", "rb")
	equal(warrior and warrior.name, "forms", "a warrior's RT + RB: the Stances ring")
	equal(ns.DefaultAction("LT", "lb"), nil, "(and LT + LB stays free)")
	MOCK.class = "ROGUE"
	ns.RebuildRings("test: rogue")
	equal(ns.rings.forms and ns.rings.forms.name, "Stance Bar", "another class's: Stance Bar, the game's word")
	local forms = MOCK.forms
	MOCK.forms = { 5487, 768 }
	local slices = ns.FormSlices()
	equal(#slices, 2, "one slice for each form on the game's form bar")
	equal(slices[2].id, 768, "in its order, by spell")
	equal(slices[2].form, 2, "knowing which form it is")
	-- A paladin's form bar holds the auras (the author's paladin, 13 Dec: a second ring of the
	-- same three beside Auras): the Auras ring takes them, the form ring stays empty and unlisted.
	MOCK.forms = { 465, 7294 }
	MOCK.class = "PALADIN"
	ns.RebuildRings("test: paladin")
	equal(#ns.rings.forms.slices, 0, "a paladin: no second ring of the auras")
	equal(#ns.rings.auras.slices, 2, "the Auras ring: the game's form bar")
	equal(ns.rings.auras.slices[2].form, 2, "so the aura you are in glows")
	MOCK.forms = forms
	ns.RebuildRings("test: back")
	MOCK.class = "PALADIN"

	-- 10. The bar and Keybindings show them.
	local Bar = UI.Bar
	equal(ns.ActionText(Bar.Shows("LB", "bottom")), ns.ActionText({ kind = "command", name = "TARGETSELF" }), "the bar's LB layer: A is Target Self")
	equal(Bar.Shows("RB", "up"), nil, "RB + D-pad up: empty")
	UI.Open("Keybindings", "All Actions")
	local keys = UI.CurrentPage()
	keys:Find("Target Self", "Special actions")
	keys:Show()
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
		check(false, "keybindings with FamiliarPad's targeting: " .. problem.text)
	end
	UI.Toggle()

	-- A shoulder's release that never comes (the author, 9 Dec: L1 + R1 + the bags, whose window takes
	-- the pad's keys, left the bar on the L1 + R1 layout): the pad itself is asked.
	local indexWas = C_GamePad.ButtonBindingToIndex
	C_GamePad.ButtonBindingToIndex = function(key)
		return ({ PADLSHOULDER = 4, PADRSHOULDER = 5, PADLTRIGGER = 6, PADRTRIGGER = 7 })[key]
	end
	MOCK.Triggers(false, false)
	MOCK.Shoulders(true, true)
	MOCK.Press("PADLSHOULDER")
	MOCK.Press("PADRSHOULDER")
	equal(UI.Bar.ShoulderHeld(), "LBRB", "both shoulders down: the bar shows their layer")
	MOCK.Advance(0.3)
	equal(UI.Bar.ShoulderHeld(), "LBRB", "still held on the pad: still shown")
	-- (Let go while another window had the keys: no release reaches FamiliarPad's buttons.)
	MOCK.Shoulders(false, false)
	_G.FamiliarPadButton9.keyHeld, _G.FamiliarPadButton10.keyHeld = nil, nil
	MOCK.Advance(0.3)
	equal(UI.Bar.ShoulderHeld(), nil, "let go with the release lost: the bar is back within a moment")
	C_GamePad.ButtonBindingToIndex = indexWas

	-- The defaults can be taken off and moved (the author, 9 Dec: he bound Target Nearest Friend to R1 +
	-- R3 and Target Nearest Enemy to R3, "but the defaults stayed, and I can't unbind them";
	-- and the bar's two shoulder slots kept showing them).
	local FRIEND, ENEMY = { kind = "command", name = "TARGETNEARESTFRIEND" }, { kind = "command", name = "TARGETNEARESTENEMY" }
	local left, right = UI.Bar.extras.shoulders[1], UI.Bar.extras.shoulders[2]
	UI.Bar.Refresh()
	check(left.bg:IsShown() and left.icon:IsShown() and not left.own:IsShown(), "LB's slot on the bar: the game's picture for the default")
	-- Bound elsewhere, as Bind from the list does it: the default leaves LB.
	ns.SetBind("RB", "r3", "combat", FRIEND)
	equal(ns.UnbindAction(FRIEND, { layer = "RB", spot = "r3", which = "combat" }), 1, "put on R1 + R3: one other place gave it up")
	equal(ns.DefaultAction("", "lb"), nil, "the default is off LB")
	equal(ns.ButtonAction("", "lb"), nil, "LB tapped does nothing now")
	UI.Bar.Refresh()
	check(left.bg:IsShown() and not left.icon:IsShown(), "and LB's button shows empty: no targeting picture (the author, 13 Dec: the button itself stays, as on the game's bar)")
	check(left.glyph:IsShown() and left.glyph.spot == "lb", "with the pad's own LB picture on it, as an empty slot shows its button's (the author, 14 Dec)")
	ns.db.bar.empty = false
	UI.Bar.Refresh()
	check(not left.bg:IsShown(), "with Show Empty Slots off, it goes, as an empty slot does")
	check(not left.glyph:IsShown(), "its picture too")
	ns.db.bar.empty = true
	UI.Bar.Refresh()
	check(right.bg:IsShown(), "RB's stays: its default is still there")
	equal(ns.ButtonAction("LB", "bottom") and ns.ButtonAction("LB", "bottom").name, "TARGETSELF", "LB held still reaches its layer")
	-- Unbind from the list on a default itself.
	equal(ns.UnbindAction(ENEMY), 1, "Unbind on Target Nearest Enemy, on nothing but its default: taken off")
	equal(ns.DefaultAction("", "rb"), nil, "RB's default is off")
	UI.Bar.Refresh()
	check(right.bg:IsShown() and not right.icon:IsShown(), "and its button shows empty")
	-- Something else on the shoulder's tap: its slot shows that.
	MOCK.spells[20271] = MOCK.spells[20271] or { "Judgement", 135959 }
	ns.SetBind("", "rb", "combat", { kind = "spell", id = 20271 })
	UI.Bar.Refresh()
	check(right.bg:IsShown() and right.own:IsShown() and not right.icon:IsShown(), "a spell put on RB: the slot shows the spell's picture")
	check(not right.glyph:IsShown(), "and not the RB picture")
	-- (A real slot: its cooldown, its press and its use show, as on any other. The author, 11 Dec 8:43 AM:
	-- "Buttons on R1/L1 do not show cooldown or visuals of use".)
	check(right.own.icon:IsShown() and right.own.kind == "spell" and right.own.id == 20271, "RB's slot holds the spell")
	MOCK.spellCooldowns[20271] = { 100, 8 }
	MOCK.Fire("SPELL_UPDATE_COOLDOWN")
	equal(right.own.cooldown.cooldownDuration, 8, "its cooldown shows on RB's slot")
	MOCK.spellCooldowns[20271] = nil
	MOCK.Fire("SPELL_UPDATE_COOLDOWN")
	equal(right.own.cooldown.cooldownDuration, nil, "and goes when it's over")
	ns.Send("PRESS", "", "rb", true)
	check(right.own.pressed, "RB down: its slot shows the press")
	ns.Send("PRESS", "", "rb", false)
	check(not right.own.pressed, "and up again")
	MOCK.Fire("UNIT_SPELLCAST_START", "player", "cast-rb", 20271)
	check(right.own.casting, "casting the spell: RB's slot shows the cast")
	MOCK.Fire("UNIT_SPELLCAST_STOP", "player", "cast-rb", 20271)
	-- A trigger set held: the shoulder shows that set's press of it, as the other slots do (the
	-- author, 14 Dec: R2 + R1 bound, R2 held, "there's no spell shown in the R1 button").
	MOCK.spells[19750] = MOCK.spells[19750] or { "Flash of Light", 135907 }
	ns.SetBind("RT", "rb", "combat", { kind = "spell", id = 19750 })
	MOCK.Triggers(false, true)
	UI.Bar.Update(false)
	equal(UI.Bar.HeldLayer(), "RT", "R2 held")
	check(right.own:IsShown() and right.own.id == 19750, "R2 held: RB's slot shows R2 + R1's spell")
	check(not right.glyph:IsShown() and not right.icon:IsShown(), "and nothing else on it")
	check(left.bg:IsShown() and left.glyph:IsShown() and not left.own:IsShown(), "LB, nothing on R2 + L1: its own picture")
	MOCK.Triggers(false, false)
	UI.Bar.Update(false)
	check(right.own:IsShown() and right.own.id == 20271, "R2 let go: back to the bare tap's spell")
	ns.SetBind("RT", "rb", "combat", nil)
	-- That spell taken off again: RB stays empty. Unbound means unbound.
	ns.SetBind("", "rb", "combat", nil)
	equal(ns.DefaultAction("", "rb"), nil, "the spell taken off again: the default stays off")
	equal(ns.GetBind("", "rb") and ns.GetBind("", "rb").off, true, "kept with the button's binds")
	-- Profiles' Undo and Reset To Default treat it as any bind.
	local snapshot = ns.Snapshot and ns.Snapshot() or nil
	if snapshot then
		ns.DefaultOff("", "rb", false)
		check(ns.DefaultAction("", "rb") ~= nil, "put back")
		ns.ApplyProfile(snapshot, "test")
		equal(ns.DefaultAction("", "rb"), nil, "a saved set of buttons with the default off: off again when it is applied")
	end
	check(ns.ResetProfile(), "Reset To Default")
	check(ns.DefaultAction("", "lb") ~= nil and ns.DefaultAction("", "rb") ~= nil, "gives both defaults back")
	equal(ns.GetBind("RB", "r3"), nil, "and takes the player's binds off, as before")
	UI.Bar.Refresh()
	check(left.bg:IsShown() and left.icon:IsShown() and right.icon:IsShown(), "both defaults back: both slots with the game's pictures")

	-- The game's Inspect moved onto a shoulder's layer (the author, 9 Dec, RB + D-pad up: "It worked
	-- on some slots, but not others"): its down and its up both arrive, in a fight too, and
	-- also when the shoulder is let go before the button.
	ns.SetBind("RB", "up", "combat", { kind = "command", name = "INSPECT" })
	ns.SetBind("LB", "top", "combat", { kind = "command", name = "INSPECT" })
	for _, fight in ipairs({ false, true }) do
		local when = fight and " (in a fight)" or " (out of a fight)"
		if fight then
			MOCK.EnterCombat()
		end
		for _, try in ipairs({ { "PADRSHOULDER", "PADDUP", "RB + D-pad up" }, { "PADLSHOULDER", "PAD4", "LB + Y" } }) do
			local lb = try[1] == "PADLSHOULDER"
			for _, first in ipairs({ "button", "shoulder" }) do
				wipe(clicks)
				MOCK.fired = {}
				MOCK.Shoulders(lb, not lb)
				MOCK.Press(try[1])
				MOCK.Press(try[2])
				equal(table.concat(clicks, ", "), "inspect down", try[3] .. when .. ": Inspect goes down")
				if first == "button" then
					MOCK.Press(try[2], true)
					MOCK.Shoulders(false, false)
					MOCK.Press(try[1], true)
				else
					MOCK.Shoulders(false, false)
					MOCK.Press(try[1], true)
					MOCK.Press(try[2], true)
				end
				equal(table.concat(clicks, ", "), "inspect down, inspect up",
					try[3] .. when .. ", the " .. first .. " let go first: and comes up")
				for _, fired in ipairs(MOCK.fired) do
					check(not fired:find("/target", 1, true), try[3] .. when .. ": the shoulder's release is no tap (" .. fired .. ")")
				end
			end
		end
		if fight then
			MOCK.LeaveCombat()
		end
	end
	ns.SetBind("RB", "up", "combat", nil)
	ns.SetBind("LB", "top", "combat", nil)

	-- 11. Off: the game's again.
	ns.SetOwnTargeting(false)
	equal(ns.DefaultAction("LB", "bottom"), nil, "off: no default of FamiliarPad's")
	check(not ns.SpotChanged("lb") and not ns.SpotChanged("bottom"), "off: the shoulders and A are the game's")
	check(not ns.ClassSlotsOff(), "and the game's class buttons are its own again")
	equal(unit.LeftClassAction:GetAttribute("*type1"), nil, "nothing of FamiliarPad's left on them")
	equal(GetCVar("GamePadEmulateCtrl"), "PADLSHOULDER", "and LB stands in for Ctrl again")
	ns.SetOwnTargeting(true)
	check(ns.SpotChanged("lb"), "on again: LB is FamiliarPad's")
	MainMenuBarBackpackButton = nil
	GamepadMainActionBarFrame = nil
	GameInspect = nil
end
