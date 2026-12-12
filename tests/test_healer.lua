-- Healer {dpad} (Core/Healer.lua): the spec's promises (FamiliarPad spec: Ground Spells, Double Tap,
-- Healer D-pad, step 3), on the secure stand-in.
--  1. With it Off, no button, binding or attribute differs from today.
--  2. With it on, no press ever changes or clears an enemy target (unless Target Who You Pick).
--  3. A helpful spell goes to exactly one of: the living friendly target, the pick, yourself.
--  4. A harmful spell never gets a unit from the picker.
--  5. The name above the D-pad is always who the next helpful spell goes to.
--  6. The pick can be moved, and the mode switched, in a fight. Nothing is bound in a fight.
--  7. A member leaving or joining never leaves the pick on an empty place.
--  8. The D-pad's own binds are kept while it is on and are back when it is Off.
--  9. Out of a party and in a raid, every button does what it does with it Off.

local partyFrame
local FLASH, JUDGE, HOLY, CHARGE, CAT, SEAL = 19750, 20271, 635, 100, 768, 20154

function BeforeLoad()
	MOCK.cvarValues.GamePadEmulateShift = "none"
	MOCK.spells[FLASH] = { "Flash of Light", 135907 }
	MOCK.spells[JUDGE] = { "Judgement", 135959 }
	MOCK.spells[HOLY] = { "Holy Light", 135920 }
	MOCK.spells[CHARGE] = { "Charge", 132337 }
	MOCK.spells[CAT] = { "Cat Form", 132115 }
	MOCK.spells[SEAL] = { "Seal of Righteousness", 135960 }
	C_Spell.IsSpellHelpful = function(id) return id == FLASH or id == HOLY or id == CAT end
	C_Spell.IsSpellHarmful = function(id) return id == JUDGE or id == CHARGE end
	MOCK.geometry = true
	-- (One of the game's party frames, as its compact frames are named.)
	partyFrame = CreateFrame("Frame", "CompactPartyFrameMember2", UIParent)
	partyFrame:SetSize(140, 28)
	partyFrame:SetPoint("TOPLEFT", 20, -200)
	partyFrame:Hide()
end

local function Fire(key)
	MOCK.fired, MOCK.firedUnit = {}, nil
	MOCK.Press(key)
	MOCK.Press(key, true)
	return MOCK.fired[1], MOCK.firedUnit
end

-- Every attribute FamiliarPad writes on its bound buttons and its header, and every key it binds (as
-- tests/test_doubletap.lua).
local PRESS_STATE = { type = true, typerelease = true, macrotext = true, macro = true, spell = true, item = true,
	action = true, unit = true, upmacro = true, useOnKeyDown = true, pressAndHoldAction = true,
	["padline-now"] = true, ["padline-last"] = true, ["padline-pending"] = true, ["padline-tap"] = true,
	["padline-ticks"] = true }
local function Snapshot(ns)
	local lines, bound = {}, {}
	for _, list in pairs(MOCK.bindings) do
		for _, binding in ipairs(list) do
			bound[tostring(binding.target)] = true
			table.insert(lines, "bind " .. tostring(binding.target))
		end
	end
	for key, list in pairs(MOCK.bindings) do
		for _, binding in ipairs(list) do
			table.insert(lines, "bind " .. key .. "=" .. tostring(binding.kind) .. ":" .. tostring(binding.target))
		end
	end
	for name, frame in pairs(_G) do
		if type(name) == "string" and name:match("^FamiliarPadButton%d+$") and type(frame) == "table" and bound[name] then
			for key, value in pairs(frame.attributes or {}) do
				if not PRESS_STATE[key] then
					local shown = type(value) == "table" and (value.GetName and value:GetName() or "frame") or tostring(value)
					table.insert(lines, name .. "." .. key .. "=" .. shown)
				end
			end
		end
	end
	for key, value in pairs(ns.pressHeader.attributes or {}) do
		if type(value) ~= "table" and key ~= "ringpress" then
			table.insert(lines, "header." .. key .. "=" .. tostring(value))
		end
	end
	table.sort(lines)
	return table.concat(lines, "\n")
end

function Run(ns)
	local UI = ns.UI
	local Bar = UI.Bar
	ns.SetOwnTargeting(false)
	MOCK.units.player = "Player-1"
	MOCK.unitNames.player = "Testpal"
	ns.SetBind("", "bottom", "combat", { kind = "spell", id = FLASH })
	ns.SetBind("", "left", "combat", { kind = "spell", id = JUDGE })
	ns.SetBind("LT", "top", "combat", { kind = "spell", id = HOLY })
	ns.SetBind("", "down", "combat", { kind = "spell", id = CHARGE }) -- (the D-pad's own bind)
	ns.SetBind("RT", "up", "combat", { kind = "spell", id = CAT })
	local A = "spell:" .. FLASH -- (the bare face buttons have no crossbar slot: FamiliarPad's own)
	local LT_Y = "action:" .. ns.CrossbarSlot("LT", "top")
	local DOWN = "action:" .. ns.CrossbarSlot("", "down")
	local RT_UP = "action:" .. ns.CrossbarSlot("RT", "up")

	-- 1. Off: nothing differs.
	equal(ns.HealerOn(), false, "Healer starts Off")
	equal(ns.HealerTargetPick(), false, "Target Who You Pick starts Off")
	local before = Snapshot(ns)
	equal(MOCK.BindingOf("PADDDOWN"), nil, "Off: the D-pad is the game's")
	ns.SetHealer(false)
	equal(Snapshot(ns), before, "Off: no button, attribute or binding differs")

	-- Helpful or not.
	check(ns.IsHealSpell(FLASH), "Flash of Light is a heal")
	check(not ns.IsHealSpell(JUDGE), "Judgement isn't")
	MOCK.forms = { CAT }
	check(not ns.IsHealSpell(CAT), "a form the game calls helpful never is")
	MOCK.spells[999] = { "Blessing of Might", 135908 }
	check(ns.IsHealSpell(999), "a Blessing by its name")

	-- On: the D-pad and every button with a heal are FamiliarPad's.
	ns.SetHealer(true)
	for _, key in ipairs({ "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT", "PAD1", "PAD4" }) do
		check(MOCK.BindingOf(key) ~= nil, key .. " is FamiliarPad's while it is on")
	end
	local a = _G["FamiliarPadButton" .. ns.SPOT.bottom.index]
	equal(a:GetAttribute("n-combat-help"), true, "A's Flash of Light carries the mark")
	equal(_G["FamiliarPadButton" .. ns.SPOT.up.index]:GetAttribute("r-combat-help"), nil, "RT + Up's Cat Form doesn't")

	-- 9. Alone: every button as with it Off.
	local fired, unit = Fire("PADDDOWN")
	equal(fired, DOWN, "alone: D-pad Down is its own bind, Charge")
	fired, unit = Fire("PAD1")
	equal(fired, A, "alone: A casts Flash of Light")
	equal(unit, nil, "with no unit from the picker")

	-- In a party of three (party3 an empty place).
	MOCK.group = "party"
	for index, name in pairs({ [1] = "Borgrim", [2] = "Thrallina", [4] = "Zulmara" }) do
		MOCK.units["party" .. index] = "Player-" .. (index + 1)
		MOCK.unitNames["party" .. index] = name
	end
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	MOCK.Flush()
	MOCK.units.target = "Creature-9"
	MOCK.hostile.target = true
	MOCK.UpdateDrivers()
	fired, unit = Fire("PAD1")
	equal(unit, "player", "nobody picked yet: a heal goes to you")
	equal(Bar.HealerName(), "Testpal", "and the bar names you")
	fired = Fire("PADDDOWN")
	equal(fired, "macro:/cleartarget [help]", "Down picks: a friendly target is let go, an enemy stays (2)")
	equal(ns.pressHeader:GetAttribute("healpick"), "party1", "the first member")
	equal(MOCK.units.target, "Creature-9", "the enemy is still the target")
	fired, unit = Fire("PAD1")
	equal(fired, A, "A: Flash of Light")
	equal(unit, "party1", "on the pick (3)")
	fired, unit = Fire("PAD3")
	equal(fired, "spell:" .. JUDGE, "X: Judgement")
	equal(unit, nil, "gets no unit (4)")
	fired, unit = Fire("PAD4")
	equal(unit, nil, "Y, not a heal on its own set: no unit")
	MOCK.Triggers(true, false)
	fired, unit = Fire("PAD4")
	MOCK.Triggers(false, false)
	equal(fired, LT_Y, "LT + Y: Holy Light")
	equal(unit, "party1", "on the pick: helpful spells on every set")
	MOCK.Triggers(false, true)
	fired, unit = Fire("PADDUP")
	MOCK.Triggers(false, false)
	equal(fired, RT_UP, "RT + Up: the D-pad with a trigger is unchanged")
	equal(unit, nil, "Cat Form isn't sent to anyone")
	equal(Bar.HealerName(), "Borgrim", "the bar names the pick (5)")
	Fire("PADDDOWN")
	equal(ns.pressHeader:GetAttribute("healpick"), "party2", "Down again: the second")
	Fire("PADDDOWN")
	equal(ns.pressHeader:GetAttribute("healpick"), "party4", "the empty place is skipped")
	Fire("PADDDOWN")
	equal(ns.pressHeader:GetAttribute("healpick"), "player", "and it wraps to you")
	Fire("PADDUP")
	equal(ns.pressHeader:GetAttribute("healpick"), "party4", "Up: back to the last")
	Fire("PADDLEFT")
	equal(ns.pressHeader:GetAttribute("healpick"), "player", "Left: yourself")
	fired = Fire("PADDRIGHT")
	equal(fired, nil, "Right with no focus: nothing")
	MOCK.units.focus, MOCK.inParty.focus = "Player-3", true
	Fire("PADDRIGHT")
	equal(ns.pressHeader:GetAttribute("healpick"), "focus", "Right: your focus, in the party")
	fired, unit = Fire("PAD1")
	equal(unit, "focus", "a heal goes to the focus")
	MOCK.units.focus, MOCK.inParty.focus = nil, nil
	Fire("PADDDOWN")

	-- A friendly target wins; a pick takes over (the pick lets the friend go); a new friend wins again.
	local function Target(guid, hostile)
		MOCK.hostile.target = hostile or nil
		MOCK.Target(guid)
		MOCK.UpdateDrivers()
	end
	MOCK.unitNames.target = "Thrallina"
	Target("Player-3")
	fired, unit = Fire("PAD1")
	equal(unit, "target", "a living friend targeted: heals go to the target")
	equal(Bar.HealerName(), "Thrallina (Target)", "and the bar says so")
	fired = Fire("PADDDOWN")
	equal(fired, "macro:/cleartarget [help]", "picking lets the friend go")
	fired, unit = Fire("PAD1")
	equal(unit, "party2", "a pick takes over from the friend, before the game has let it go")
	Target(nil)
	fired, unit = Fire("PAD1")
	equal(unit, "party2", "and after")
	MOCK.unitNames.target = "Borgrim"
	Target("Player-2")
	fired, unit = Fire("PAD1")
	equal(unit, "target", "another friend targeted: the target again")
	MOCK.dead.target = true
	MOCK.UpdateDrivers()
	fired, unit = Fire("PAD1")
	equal(unit, "party2", "the friend dead: the pick")
	MOCK.dead.target = nil
	Target("Creature-9", true)

	-- The pick dead or out of range stays picked, its name grey.
	MOCK.dead.party2 = true
	Bar.Healer()
	contains(Bar.HealerName() or "", "Thrallina · Dead", "a dead pick stays picked, grey")
	fired, unit = Fire("PAD1")
	equal(unit, "party2", "so a resurrection can go to them")
	MOCK.dead.party2 = nil

	-- 7. A member leaving: the pick becomes you.
	MOCK.units.party2 = nil
	fired, unit = Fire("PAD1")
	equal(unit, "player", "the pick left: a heal goes to you")
	MOCK.units.party2 = "Player-3"

	-- Target Who You Pick: the pick is targeted.
	ns.SetHealerTargetPick(true)
	fired = Fire("PADDDOWN")
	contains(fired, "macro:/target party", "Target Who You Pick: the pick is targeted")
	ns.SetHealerTargetPick(false)

	-- 6. In a fight: picking and healing work; the special action switches it.
	ns.SetBind("", "l3", "combat", { kind = "special", name = "HEALER" })
	check(MOCK.BindingOf("PADLSTICK") ~= nil, "Healer {dpad} as a special action on L3")
	MOCK.EnterCombat()
	Fire("PADDLEFT")
	equal(ns.pressHeader:GetAttribute("healpick"), "player", "in a fight: Left picks you")
	fired, unit = Fire("PAD1")
	equal(unit, "player", "and a heal goes there")
	Fire("PADLSTICK")
	equal(ns.pressHeader:GetAttribute("heal"), nil, "L3 in the fight: off")
	equal(ns.HealerOn(), false, "saved as Off")
	fired = Fire("PADDDOWN")
	equal(fired, DOWN, "off in the fight: D-pad Down is Charge again (8)")
	fired, unit = Fire("PAD1")
	equal(unit, nil, "and heals go where they would")
	Fire("PADLSTICK")
	equal(ns.pressHeader:GetAttribute("heal"), true, "L3 again: on")
	fired = Fire("PADDDOWN")
	equal(fired, "macro:/cleartarget [help]", "picking again")
	ns.SetHealer(false)
	equal(MOCK.BindingOf("PADLSTICK") ~= nil, true, "the page's switch in a fight: nothing bound or taken off")
	MOCK.LeaveCombat()
	equal(ns.pressHeader:GetAttribute("heal"), nil, "after the fight: Off")
	ns.SetHealer(true)

	-- 9. A raid: every button as with it Off.
	MOCK.group = "raid"
	fired = Fire("PADDDOWN")
	equal(fired, DOWN, "in a raid: D-pad Down is Charge")
	fired, unit = Fire("PAD1")
	equal(unit, nil, "and heals get no unit")
	MOCK.group = "party"

	-- The bar: the bare D-pad's slots are the picker's arrows.
	Bar.Healer()
	check(Bar.bars[""].slots.down.picker, "the bar's D-pad Down shows the picker's arrow")
	check(not Bar.bars[""].slots.bottom.picker, "A shows its spell")

	-- The edge on the pick's party frame.
	partyFrame.unit = "party1"
	partyFrame:Show()
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	MOCK.Flush()
	Fire("PADDLEFT")
	Fire("PADDDOWN")
	check(UI.HealerEdge.Shown() ~= nil, "the pick's party frame has the green edge")
	Fire("PADDLEFT")
	equal(UI.HealerEdge.Shown(), nil, "you, with no frame of yours found: no edge")
	MOCK.EnterCombat()
	Fire("PADDDOWN")
	check(UI.HealerEdge.Shown() ~= nil, "in a fight the edge follows")
	MOCK.LeaveCombat()

	-- 8. Binds: the D-pad's own bind is kept, and says the picker has it.
	contains(ns.WhereBound({ kind = "spell", id = CHARGE }), "{down} (Healer {dpad}: Picks a Party Member)", "Binds: Charge on Down, with the note")

	-- The page.
	UI.Open("Targeting", "Healer {dpad}")
	local page = UI.CurrentPage()
	equal(page.tab, "Healer {dpad}", "Targeting › Healer {dpad}")
	equal(page.rows[1].label .. "," .. page.rows[2].label, "Healer {dpad},Target Who You Pick", "its two rows")
	contains(page.box.now.raw, "In a party of 4. Heals go to:", "the box: who heals go to")
	contains(page.button.does:GetText(), "stick-l3", "its special action's button")
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Healer at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	UI.FitToScreen()
	MOCK.group = nil
	UI.ShowPage(page)
	contains(page.box.now.raw, "Alone: {dpad} does its own binds.", "alone: the box says so")
	MOCK.group = "party"

	-- /fpad check.
	local said = {}
	for _, line in ipairs(ns.CheckGame()) do
		table.insert(said, line.text)
	end
	contains(table.concat(said, "\n"), "Healer D-pad: On, Target Who You Pick Off; party;", "the check's line")

	-- 1 again: Off and its special action off every button: as before.
	MOCK.hostile.target = nil
	MOCK.Target(nil) -- (Interact's mark, made again with the binds, follows the target)
	MOCK.group = nil
	ns.SetBind("", "l3", "combat", nil)
	ns.SetGameFaceOff("l3", false) -- (the game's own Auto Run back, as its Binds row does)
	ns.SetHealer(false)
	equal(Snapshot(ns), before, "Off again: every button, attribute and binding as before")
	_G.CompactPartyFrameMember2 = nil -- (the stand-in for the game's frame)
end
