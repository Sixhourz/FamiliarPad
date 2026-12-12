-- Double Tap (Core/DoubleTap.lua): the spec's promises (FamiliarPad spec: Ground Spells, Double Tap,
-- Healer D-pad, step 2), as presses and clock counts on the secure stand-in.
--  1. With both switches Off, the triggers' keys are not bound and no button differs from today.
--  2. Tap, then hold inside the wait: every button does its Double Tap action, or nothing, until
--     the trigger is let go.
--  3. A trigger held and used for its own set, let go and pressed again, never opens it.
--  4. A single tap does nothing new; the trigger's own set works on the next hold.
--  5. With the other trigger held, the second press is the LT + RT set, never a Double Tap set.
--  6. Letting go always ends it; nothing can leave a Double Tap set up.
--  7. Nothing is bound in a fight; switching it in a fight takes hold when the fight ends.

local MS, OP, HEAL, FIRE, SEAL, CHARGE = 12294, 7384, 635, 26573, 20154, 100

function BeforeLoad()
	MOCK.cvarValues.GamePadEmulateShift = "none"
end

local function Trigger(lt, rt, key, up)
	MOCK.Triggers(lt, rt)
	MOCK.Press(key, up)
end
-- LT pressed and let go, nothing else.
local function TapLT()
	Trigger(true, false, "PADLTRIGGER")
	Trigger(false, false, "PADLTRIGGER", true)
end
local function Fire(key)
	MOCK.fired = {}
	MOCK.Press(key)
	MOCK.Press(key, true)
	return MOCK.fired[1]
end

-- Every attribute FamiliarPad writes out of a fight and every key it binds (as tests/test_ground.lua).
local PRESS_STATE = { type = true, typerelease = true, macrotext = true, macro = true, spell = true, item = true,
	action = true, unit = true, upmacro = true, useOnKeyDown = true, pressAndHoldAction = true,
	["padline-now"] = true, ["padline-last"] = true, ["padline-pending"] = true, ["padline-tap"] = true,
	["padline-ticks"] = true }
-- (Only buttons a key is bound to: a button made once stays, unbound and hidden, when it is no
-- longer taken. The header's last ring press is press state too.)
local function Snapshot(ns)
	local lines, bound = {}, {}
	for _, list in pairs(MOCK.bindings) do
		for _, binding in ipairs(list) do
			bound[tostring(binding.target)] = true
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
	for key, list in pairs(MOCK.bindings) do
		for _, binding in ipairs(list) do
			table.insert(lines, "bind " .. key .. "=" .. tostring(binding.kind) .. ":" .. tostring(binding.target))
		end
	end
	table.sort(lines)
	return table.concat(lines, "\n")
end

function Run(ns)
	ns.SetOwnTargeting(false)
	-- A few binds on the usual sets, and the Double Tap set.
	ns.SetBind("", "bottom", "combat", { kind = "spell", id = MS })
	ns.SetBind("", "bottom", "idle", { kind = "spell", id = CHARGE }) -- (taken today: an Out of Combat action)
	ns.SetBind("LT", "bottom", "combat", { kind = "spell", id = OP })
	ns.SetBind("LTRT", "bottom", "combat", { kind = "spell", id = SEAL })

	local LT_A, LTRT_A = "action:" .. ns.CrossbarSlot("LT", "bottom"), "action:" .. ns.CrossbarSlot("LTRT", "bottom")
	-- 1. Off: the triggers aren't bound, and binding Double Tap sets changes nothing until On.
	equal(ns.DoubleTapOn(), false, "both switches start Off")
	equal(ns.DoubleTapSpeed(), "fast", "Double Tap Speed starts Fast")
	local before = Snapshot(ns)
	ns.SetBind("LTLT", "bottom", "combat", { kind = "spell", id = HEAL })
	ns.SetBind("LTLT", "dleft", "combat", { kind = "spell", id = FIRE })
	ns.SetBind("RTRT", "up", "combat", { kind = "spell", id = FIRE })
	equal(MOCK.BindingOf("PADLTRIGGER"), nil, "Off: LT's key isn't bound")
	equal(MOCK.BindingOf("PADRTRIGGER"), nil, "Off: nor RT's")
	equal(Snapshot(ns), before, "Off: no button, attribute or binding differs, Double Tap binds or not")
	equal(ns.BindKeys("LTLT", "bottom"), "{lt} {lt} + {bottom}", "the set's buttons as tokens")
	equal(ns.LayerTitle("RTRT"), "{rt} {rt} + Button", "and its title")
	equal(ns.BindName("LTLT", "bottom", "xbox"), "LT LT + A", "and in words for the log")

	-- On: LT's key, with every modifier mix, goes to FamiliarPad's trigger button; the bar's buttons
	-- and the stick clicks are taken.
	ns.SetDoubleTap("LT", true)
	equal((MOCK.BindingOf("PADLTRIGGER") or {}).target, "FamiliarPadTrigger1", "On: LT's key is FamiliarPad's")
	equal((MOCK.BindingOf("SHIFT-PADLTRIGGER") or {}).target, "FamiliarPadTrigger1", "with Shift too (LT may stand in for it)")
	equal(MOCK.BindingOf("PADRTRIGGER"), nil, "RT's switch is Off: RT isn't")
	for _, key in ipairs({ "PADDLEFT", "PADDUP", "PADDRIGHT", "PADDDOWN", "PAD1", "PAD2", "PAD3", "PAD4", "PADLSTICK", "PADRSTICK" }) do
		check(MOCK.BindingOf(key) ~= nil, key .. " is FamiliarPad's while Double Tap is On")
	end

	-- 4. One tap: nothing new; the usual sets work.
	TapLT()
	equal(Fire("PAD1"), "spell:" .. CHARGE, "after a single tap, A is its own (out of a fight: Charge)")
	TapLT()
	Fire("PAD3")
	Trigger(true, false, "PADLTRIGGER")
	-- (A press between the tap and the second press: this hold is LT's own set.)
	equal(Fire("PAD1"), LT_A, "a press between tap and second press: LT + A, Overpower")
	Trigger(false, false, "PADLTRIGGER", true)

	-- 2. Tap, then press again inside the wait and hold: the Double Tap set.
	TapLT()
	MOCK.UpdateDrivers() -- (one count: inside Fast's two)
	Trigger(true, false, "PADLTRIGGER")
	equal(ns.DoubleTapHeld(), "LTLT", "tap, then hold: LT LT")
	equal(Fire("PAD1"), "spell:" .. HEAL, "LT LT + A: Holy Light")
	equal(Fire("PADDLEFT"), "spell:" .. FIRE, "LT LT + D-pad Left")
	equal(Fire("PAD2"), nil, "an empty button of the set does nothing, never LT + B")
	MOCK.EnterCombat()
	equal(Fire("PAD1"), "spell:" .. HEAL, "and in a fight")
	MOCK.LeaveCombat()
	-- 6. Let go: ended.
	Trigger(false, false, "PADLTRIGGER", true)
	equal(ns.DoubleTapHeld(), nil, "let go: no mark")
	Trigger(true, false, "PADLTRIGGER")
	equal(Fire("PAD1"), LT_A, "LT held again: LT + A, not Double Tap (the release isn't a tap)")
	Trigger(false, false, "PADLTRIGGER", true)

	-- The wait runs out: Fast is two counts.
	TapLT()
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers()
	Trigger(true, false, "PADLTRIGGER")
	equal(ns.DoubleTapHeld(), nil, "two counts after the tap: too late on Fast")
	Trigger(false, false, "PADLTRIGGER", true)
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers()
	-- Slow: five counts.
	ns.SetDoubleTapSpeed("slow")
	TapLT()
	for _ = 1, 4 do
		MOCK.UpdateDrivers()
	end
	Trigger(true, false, "PADLTRIGGER")
	equal(ns.DoubleTapHeld(), "LTLT", "Slow: four counts is still inside")
	Trigger(false, false, "PADLTRIGGER", true)
	ns.SetDoubleTapSpeed("normal")
	TapLT()
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers()
	Trigger(true, false, "PADLTRIGGER")
	equal(ns.DoubleTapHeld(), "LTLT", "Normal: two counts inside")
	Trigger(false, false, "PADLTRIGGER", true)
	ns.SetDoubleTapSpeed("fast")

	-- 3. LT held and used for its own set, let go, pressed again at once: LT's set.
	Trigger(true, false, "PADLTRIGGER")
	equal(Fire("PAD1"), LT_A, "LT + A")
	Trigger(false, false, "PADLTRIGGER", true)
	Trigger(true, false, "PADLTRIGGER")
	equal(ns.DoubleTapHeld(), nil, "used for its set: never a Double Tap")
	equal(Fire("PAD1"), LT_A, "still LT + A")
	Trigger(false, false, "PADLTRIGGER", true)
	-- Held past the hold time with nothing pressed (looking at the bar): no tap either.
	Trigger(true, false, "PADLTRIGGER")
	for _ = 1, 3 do
		MOCK.UpdateDrivers()
	end
	Trigger(false, false, "PADLTRIGGER", true)
	Trigger(true, false, "PADLTRIGGER")
	equal(ns.DoubleTapHeld(), nil, "held past the hold time: no tap")
	Trigger(false, false, "PADLTRIGGER", true)

	-- 5. The other trigger held at the second press: LT + RT.
	TapLT()
	Trigger(true, true, "PADLTRIGGER")
	equal(ns.DoubleTapHeld(), nil, "RT held: no mark")
	equal(Fire("PAD1"), LTRT_A, "LT + RT + A")
	Trigger(false, false, "PADLTRIGGER", true)
	-- RT pressed during a Double Tap hold: the press is LT + RT's, and the mark is gone.
	TapLT()
	Trigger(true, false, "PADLTRIGGER")
	MOCK.Triggers(true, true)
	equal(Fire("PAD1"), LTRT_A, "RT added: LT + RT + A")
	equal(ns.DoubleTapHeld(), nil, "and the mark is gone")
	MOCK.Triggers(true, false)
	equal(Fire("PAD1"), LT_A, "RT let go: LT + A, not back to Double Tap")
	Trigger(false, false, "PADLTRIGGER", true)

	-- 6. A missed release: the next press with LT not held clears the mark; a fight starting with
	-- no trigger held clears it too.
	TapLT()
	Trigger(true, false, "PADLTRIGGER")
	MOCK.Triggers(false, false) -- (the release never arrives)
	equal(Fire("PAD1"), "spell:" .. CHARGE, "LT not held: the bare A, mark or not")
	equal(ns.DoubleTapHeld(), nil, "and the stale mark goes")
	TapLT()
	Trigger(true, false, "PADLTRIGGER")
	MOCK.Triggers(false, false)
	MOCK.EnterCombat()
	equal(ns.DoubleTapHeld(), nil, "a fight starting with no trigger held: no mark")
	MOCK.LeaveCombat()
	MOCK.Press("PADLTRIGGER", true)

	-- A Hold, a ring and an Out of Combat action on the Double Tap set.
	ns.SetBind("LTLT", "top", "combat", { kind = "spell", id = SEAL })
	ns.SetBind("LTLT", "top", "hold", { kind = "spell", id = HEAL })
	ns.SetBind("LTLT", "right", "idle", { kind = "spell", id = CHARGE })
	ns.SetBind("LTLT", "right", "combat", { kind = "spell", id = MS })
	TapLT()
	Trigger(true, false, "PADLTRIGGER")
	MOCK.fired = {}
	MOCK.Press("PAD4")
	equal(#MOCK.fired, 0, "a Hold on LT LT + Y waits")
	MOCK.Press("PAD4", true)
	equal(MOCK.fired[1], "spell:" .. SEAL, "its tap")
	MOCK.fired = {}
	MOCK.Press("PAD4")
	for _ = 1, 3 do
		MOCK.UpdateDrivers()
	end
	MOCK.Press("PAD4", true)
	equal(MOCK.fired[1], "spell:" .. HEAL, "its Hold")
	equal(Fire("PAD2"), "spell:" .. CHARGE, "out of a fight: its Out of Combat action")
	MOCK.EnterCombat()
	equal(Fire("PAD2"), "spell:" .. MS, "in a fight: its In Combat action")
	MOCK.LeaveCombat()
	Trigger(false, false, "PADLTRIGGER", true)
	local ring = ns.NewRing("Heals")
	ns.SetRingSlice(ring, 1, { kind = "spell", id = HEAL })
	ns.SetBind("LTLT", "down", "combat", { kind = "ring", name = ring })
	TapLT()
	Trigger(true, false, "PADLTRIGGER")
	MOCK.Press("PADDDOWN")
	check(ns.rings[ring].frame:IsShown(), "a ring on LT LT + D-pad Down opens")
	MOCK.Press("PADDDOWN", true)
	Trigger(false, false, "PADLTRIGGER", true)

	-- RT RT: its own switch.
	ns.SetDoubleTap("RT", true)
	equal((MOCK.BindingOf("PADRTRIGGER") or {}).target, "FamiliarPadTrigger2", "RT's key is FamiliarPad's")
	Trigger(false, true, "PADRTRIGGER")
	Trigger(false, false, "PADRTRIGGER", true)
	Trigger(false, true, "PADRTRIGGER")
	equal(ns.DoubleTapHeld(), "RTRT", "RT RT")
	equal(Fire("PADDUP"), "spell:" .. FIRE, "RT RT + D-pad Up")
	Trigger(false, false, "PADRTRIGGER", true)
	-- LT tapped, RT pressed second: no Double Tap.
	TapLT()
	Trigger(false, true, "PADRTRIGGER")
	equal(ns.DoubleTapHeld(), nil, "LT then RT: not a double tap of either")
	Trigger(false, false, "PADRTRIGGER", true)

	-- 7. In a fight: saved, bound after.
	MOCK.EnterCombat()
	ns.SetDoubleTap("LT", false)
	ns.SetDoubleTap("RT", false)
	equal(ns.db.doubleTap.LT, false, "saved at once")
	check(MOCK.BindingOf("PADLTRIGGER") ~= nil, "nothing bound again in the fight")
	MOCK.LeaveCombat()
	equal(MOCK.BindingOf("PADLTRIGGER"), nil, "after it: LT's key is the game's")
	equal(MOCK.BindingOf("SHIFT-PADRTRIGGER"), nil, "RT's too")

	-- 1 again: both Off, everything as it was with the Double Tap binds left in.
	ns.SetBind("LTLT", "top", "combat", nil)
	ns.SetBind("LTLT", "top", "hold", nil)
	ns.SetBind("LTLT", "right", "idle", nil)
	ns.SetBind("LTLT", "right", "combat", nil)
	ns.SetBind("LTLT", "down", "combat", nil)
	ns.DeleteRing(ring)
	equal(Snapshot(ns), before, "Off again: every button, attribute and binding as before")

	-- Screens (board DoubleTap). The bar: while LT LT is held, LT's own bar shows that set, lit as a
	-- held bar is, with LT's picture twice; let go, its own set again.
	local UI = ns.UI
	local Bar, Quick = UI.Bar, UI.QuickBind
	ns.SetDoubleTap("LT", true)
	local ltBar = Bar.bars.LT
	equal(ltBar.slots.bottom.spell, OP, "resting: LT's bar shows LT + A")
	TapLT()
	Trigger(true, false, "PADLTRIGGER")
	equal(Bar.DoubleTapShown(), "LTLT", "the bar hears the set held")
	equal(ltBar.slots.bottom.spell, HEAL, "LT's bar shows LT LT + A, Holy Light")
	check(ltBar.slots.bottom:IsShown(), "shown")
	check(Bar.bars.LT.state == "held", "lit as a held bar is")
	check(Bar.triggers.lt.twin:IsShown(), "LT's picture twice under it")
	MOCK.fired = {}
	MOCK.Press("PAD1")
	MOCK.Press("PAD1", true)
	equal(MOCK.fired[1], "spell:" .. HEAL, "a press there casts what the bar shows")
	Trigger(false, false, "PADLTRIGGER", true)
	equal(Bar.DoubleTapShown(), nil, "let go: no Double Tap set on the bar")
	equal(ltBar.slots.bottom.spell, OP, "LT's bar shows its own set again")
	check(not Bar.triggers.lt.twin:IsShown(), "with LT's picture once")
	check(Bar.bars.LT.state ~= "held", "and resting: the game's modifier, stale while LT's key is FamiliarPad's, isn't asked")
	-- (the author, 11 Dec: "it can also prevent using the trigger normally". The game's modifier doesn't
	-- follow LT while its key is FamiliarPad's: the bar follows LT's own button and the pad.)
	Trigger(true, false, "PADLTRIGGER")
	check(Bar.bars.LT.state == "held", "LT held on its own: LT's bar is the held one")
	equal(Bar.HeldLayer(), "LT", "the set held: LT")
	Trigger(false, false, "PADLTRIGGER", true)
	check(Bar.bars.LT.state ~= "held", "let go: resting")
	equal(Bar.HeldLayer(), "", "no set held")
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers() -- (that press was a tap: its wait runs out)

	-- A second press whose release never came (the game gave it to another bind) leaves no set
	-- up: the next hold of LT is LT's own.
	TapLT()
	Trigger(true, false, "PADLTRIGGER")
	equal(ns.DoubleTapHeld(), "LTLT", "tap, then hold: LT LT")
	MOCK.Triggers(false, false) -- (let go, but the release is lost)
	_G.FamiliarPadTrigger1.keyHeld = nil
	Trigger(true, false, "PADLTRIGGER")
	equal(ns.DoubleTapHeld(), nil, "LT pressed again: no Double Tap set left from before")
	equal(Fire("PAD1"), LT_A, "LT + A, Overpower")
	Trigger(false, false, "PADLTRIGGER", true)
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers()
	-- ...and at the clock's next look, with nothing pressed: the pad says LT is up.
	TapLT()
	Trigger(true, false, "PADLTRIGGER")
	equal(ns.DoubleTapHeld(), "LTLT", "tap, then hold: LT LT again")
	MOCK.Triggers(false, false)
	_G.FamiliarPadTrigger1.keyHeld = nil
	MOCK.UpdateDrivers()
	equal(ns.DoubleTapHeld(), nil, "its release lost: the clock's next look ends it")
	equal(Bar.DoubleTapShown(), nil, "and the bar shows it")
	TapLT()
	Trigger(true, false, "PADLTRIGGER")
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers()
	equal(ns.DoubleTapHeld(), "LTLT", "held: the clock leaves it be")
	Trigger(false, false, "PADLTRIGGER", true)
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers()

	-- Binds: a Double Tap bind is named where it is while its switch is On, as tokens; Off, nowhere,
	-- and Unbind still takes it off.
	contains(ns.WhereBound({ kind = "spell", id = HEAL }), "{lt} {lt} + {bottom}", "Binds: Holy Light is on LT LT + A")
	ns.SetDoubleTap("RT", true)
	ns.SetDoubleTap("LT", false)
	equal(ns.WhereBound({ kind = "spell", id = FIRE }), "In Combat: {rt} {rt} + {up}", "Off: LT LT's binds aren't named; RT RT's still are (its switch is On)")
	ns.SetDoubleTap("RT", false)
	equal(ns.WhereBound({ kind = "spell", id = FIRE }), "Not Bound", "both Off: Not Bound")
	ns.SetDoubleTap("LT", true)

	-- Quick Bind: tap LT, then hold it: that set, the box names it; the next button pressed takes
	-- what is in hand there. The prompt line names the Double Tap sets while a switch is On.
	ns.db.welcomed = true
	local function Tick()
		MOCK.Advance(0.1)
		MOCK.Flush()
	end
	check(Quick.Enter(), "Quick Bind opens")
	local overlay = Quick.Frame()
	local words = {}
	for _, text in ipairs(overlay.hints) do
		if text:IsShown() then
			table.insert(words, text:GetText() or "")
		end
	end
	contains(table.concat(words, " | "), "Double Tap: More Sets", "the prompt line: Double Tap: More Sets")
	MOCK.Triggers(true, false)
	Tick()
	equal(Quick.State().layer, "LT", "LT held: its own set")
	MOCK.Triggers(false, false)
	Tick()
	MOCK.Triggers(true, false)
	Tick()
	equal(Quick.State().layer, "LTLT", "tapped, then held: LT LT")
	equal(select(2, overlay.sub:GetText():gsub("trigger%-lt", "")), 2, "the box names the set: LT's picture twice")
	contains(overlay.sub:GetText(), "+ Button.", "and + Button")
	equal(Bar.DoubleTapShown(), "LTLT", "the bar shows it")
	MOCK.Pad("PAD1")
	equal(Quick.State().sel and Quick.State().sel.layer, "LTLT", "A: LT LT + A is selected")
	MOCK.Pad("PAD3")
	equal((ns.GetBind("LTLT", "left") or {}).combat and ns.GetBind("LTLT", "left").combat.id, HEAL, "X: Holy Light moves to LT LT + X")
	MOCK.Triggers(false, false)
	Tick()
	equal(Quick.State().layer, "", "let go: the Button set")
	MOCK.Triggers(true, false)
	for _ = 1, 8 do
		Tick()
	end
	MOCK.Triggers(false, false)
	Tick()
	MOCK.Triggers(true, false)
	Tick()
	equal(Quick.State().layer, "LT", "held past the Hold Time, let go, held again: LT's own set")
	MOCK.Triggers(false, false)
	Tick()
	Quick.Leave(true)
	ns.SetDoubleTap("LT", false)
	check(Quick.Enter(), "Quick Bind again, both switches Off")
	words = {}
	for _, text in ipairs(overlay.hints) do
		if text:IsShown() then
			table.insert(words, text:GetText() or "")
		end
	end
	lacks(table.concat(words, " | "), "Double Tap", "Off: the prompt line is as before")
	MOCK.Triggers(true, false)
	Tick()
	MOCK.Triggers(false, false)
	Tick()
	MOCK.Triggers(true, false)
	Tick()
	equal(Quick.State().layer, "LT", "Off: tap and hold is LT's own set")
	MOCK.Triggers(false, false)
	Tick()
	Quick.Leave(true)

	-- /fpad check names the switches and what the triggers are bound to.
	ns.SetDoubleTap("LT", true)
	local said = {}
	for _, line in ipairs(ns.CheckGame()) do
		table.insert(said, line.text)
	end
	said = table.concat(said, "\n")
	contains(said, "Double Tap: LT On, RT Off, Speed fast; LT: CLICK FamiliarPadTrigger1:LeftButton", "the check's line: switches and LT's binding")
	contains(said, "set held: none", "and the set held")

	-- A shoulder that is FamiliarPad's (its own targeting) between the tap and the second press ends
	-- the wait, as the bar's buttons do. (A button the game keeps isn't seen: GAME_FACTS.)
	ns.SetOwnTargeting(true)
	check(MOCK.BindingOf("PADRSHOULDER") ~= nil, "own targeting: the shoulders are FamiliarPad's")
	TapLT()
	Fire("PADRSHOULDER")
	Trigger(true, false, "PADLTRIGGER")
	equal(ns.DoubleTapHeld(), nil, "tap, a shoulder, then hold: LT's own set, not Double Tap")
	Trigger(false, false, "PADLTRIGGER", true)
	ns.SetOwnTargeting(false)

	-- Profiles carry the sets.
	local snapshot = ns.Snapshot()
	check(snapshot.binds.LTLT and snapshot.binds.LTLT.left ~= nil, "a profile keeps LT LT's binds")
	check(snapshot.binds.RTRT and snapshot.binds.RTRT.up ~= nil, "and RT RT's")
end
