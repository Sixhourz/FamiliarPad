-- Rings: a paladin's Auras ring holds the auras it knows, in order; a button bound to the ring
-- opens it on the press and, on the release, casts the aura the stick points at (by name, so
-- the highest rank). Letting go with the stick in the middle casts nothing. A warlock's stones
-- ring finds Healthstones in the bags. The ring stays on the screen at every size.

local DEVOTION, RETRIBUTION, CONCENTRATION = 10290, 7294, 19746

function BeforeLoad()
	MOCK.geometry = true
	MOCK.cvarValues.GamePadStickAxisButtons = "0"
	MOCK.class = "PALADIN"
	MOCK.spells[DEVOTION] = { "Devotion Aura", 135893 }
	MOCK.spells[RETRIBUTION] = { "Retribution Aura", 135873 }
	MOCK.spells[CONCENTRATION] = { "Concentration Aura", 135933 }
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spellbook = { { "Holy", 135920, { CONCENTRATION, DEVOTION } }, { "Retribution", 135873, { RETRIBUTION, 20154 } } }
end

function Run(ns)
	local auras = ns.rings.auras
	check(auras ~= nil, "the Auras ring is made at login")
	equal(#auras.slices, 3, "three auras known")
	equal(auras.slices[1].name, "Devotion Aura", "in the ring's order, not the spellbook's: Devotion first")
	equal(auras.slices[3].name, "Concentration Aura", "Concentration third")
	equal(#ns.rings.demons.slices, 0, "a paladin's Demons ring is empty")
	equal(#ns.rings.seals.slices, 1, "one seal")

	ns.SetBind("LT", "top", "combat", { kind = "ring", name = "auras" })
	equal(ns.ActionText({ kind = "ring", name = "auras" }), "Ring: Auras", "a ring bind's name")
	MOCK.fired = {}
	MOCK.Stick(0, 0)
	MOCK.Triggers(true, false)
	MOCK.Press("PAD4")
	check(auras.frame:IsShown(), "LT + Y down: the Auras ring opens")
	check(auras.display:IsShown(), "and is drawn")
	equal(#MOCK.fired, 0, "nothing cast on the press")

	-- Point right: slice 2 of 3 sits at 120 degrees, right and down; right is nearest to it.
	MOCK.Stick(0.9, -0.4)
	-- (With Debug on the ring writes down how fast you went; the speed is a secret number in a
	-- fight and can't be compared: the author's error of 11 Dec, 417 times. Left out then.)
	local secret, wasSpeed, wasSecret = {}, GetUnitSpeed, rawget(_G, "issecretvalue")
	GetUnitSpeed = function() return secret end
	issecretvalue = function(value) return value == secret end
	auras.display.walked, auras.display.pushed = auras.display.walked or 0, auras.display.pushed or 0
	local ok, err = pcall(auras.display:GetScript("OnUpdate"), auras.display, 0.02)
	check(ok, "a secret speed is left out of the ring's log (" .. tostring(err) .. ")")
	GetUnitSpeed, issecretvalue = wasSpeed, wasSecret
	auras.display.walked, auras.display.pushed = nil, nil
	auras.display:GetScript("OnUpdate")(auras.display, 0.02)
	equal(auras.display.name:GetText(), "Retribution Aura", "the middle names the slice pointed at")
	MOCK.Press("PAD4", true)
	equal(MOCK.fired[1], "spell:Retribution Aura", "let go: Retribution Aura, cast by name")
	check(not auras.frame:IsShown(), "the ring closes")
	equal(auras.frame:GetAttribute("picked"), 2, "slice 2 picked")

	MOCK.fired = {}
	MOCK.Triggers(true, false)
	MOCK.Stick(0, 0)
	MOCK.Press("PAD4")
	MOCK.Stick(0.1, 0.1)
	MOCK.Press("PAD4", true)
	equal(#MOCK.fired, 0, "the stick in the middle: nothing cast")

	MOCK.fired = {}
	MOCK.EnterCombat()
	MOCK.Triggers(true, false)
	MOCK.Press("PAD4")
	MOCK.Stick(0, 1)
	MOCK.Press("PAD4", true)
	equal(MOCK.fired[1], "spell:Devotion Aura", "in a fight too: up is Devotion")
	MOCK.LeaveCombat()

	-- Circle closes any ring with nothing cast (the author, 11 Dec: "B should close out of a ring if a
	-- player doesn't want to select anything"). Circle's own action never hears that press.
	MOCK.spells[20271] = MOCK.spells[20271] or { "Judgement", 135959 }
	ns.SetBind("", "right", "combat", { kind = "spell", id = 20271 })
	for _, fight in ipairs({ false, true }) do
		local where = fight and " (in a fight)" or ""
		if fight then
			MOCK.EnterCombat()
		end
		MOCK.fired = {}
		MOCK.Stick(0, 0)
		MOCK.Triggers(true, false)
		MOCK.Press("PAD4")
		check(auras.frame:IsShown(), "the ring opens" .. where)
		MOCK.Stick(0.9, -0.4)
		auras.display:GetScript("OnUpdate")(auras.display, 0.02)
		MOCK.Press("PAD2")
		check(not auras.frame:IsShown(), "Circle: the ring closes" .. where)
		equal(auras.frame:GetAttribute("picked"), nil, "with nothing picked" .. where)
		MOCK.Press("PAD2", true)
		MOCK.Press("PAD4", true)
		equal(#MOCK.fired, 0, "the ring's button let go with the stick out: nothing cast, and not Circle's action either" .. where)
		check(not tostring(GetBindingAction("PAD2")):find("FamiliarPadMenuKeys", 1, true), "Circle is Circle again" .. where)
		-- Cast on Stick Release, a slice lit and its direction down: Circle, then the stick back.
		MOCK.fired = {}
		MOCK.Stick(0, 0)
		MOCK.Press("PAD4")
		MOCK.Stick(0.9, -0.4)
		MOCK.Press("PADRSTICKRIGHT")
		auras.display:GetScript("OnUpdate")(auras.display, 0.02)
		MOCK.Press("PAD2")
		MOCK.Stick(0, 0)
		MOCK.Press("PADRSTICKRIGHT", true)
		MOCK.Press("PAD2", true)
		MOCK.Press("PAD4", true)
		equal(#MOCK.fired, 0, "Stick Release, Circle first: the stick coming back casts nothing" .. where)
		check(not auras.frame:IsShown(), "and the ring is closed" .. where)
		-- The next ring opens and casts as before.
		MOCK.fired = {}
		MOCK.Press("PAD4")
		MOCK.Stick(0, 1)
		MOCK.Press("PAD4", true)
		equal(MOCK.fired[1], "spell:Devotion Aura", "the next open casts as before" .. where)
		if fight then
			MOCK.LeaveCombat()
		end
	end
	-- With the ring shut, Circle is its own button again.
	MOCK.fired = {}
	MOCK.Triggers(false, false)
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	equal(MOCK.fired[1], "spell:20271", "no ring open: Circle does its own action")
	ns.SetBind("", "right", "combat", nil)
	MOCK.Triggers(true, false)

	-- Remember Last Pick (Off to start): letting go in the middle casts the last pick.
	ns.db.rings.remember = true
	ns.RebuildRings("test")
	MOCK.fired = {}
	MOCK.Triggers(true, false)
	MOCK.Press("PAD4")
	MOCK.Stick(0, 0)
	MOCK.Press("PAD4", true)
	equal(MOCK.fired[1], "spell:Devotion Aura", "Remember Last Pick: the middle casts the last pick")
	ns.db.rings.remember = false
	ns.RebuildRings("test")
	MOCK.fired = {}
	MOCK.Press("PAD4")
	MOCK.Press("PAD4", true)
	equal(#MOCK.fired, 0, "off again: the middle casts nothing")
	MOCK.Triggers(false, false)

	-- A ring can't be a Hold, nor share a button with one.
	ns.SetBind("LT", "top", "hold", { kind = "spell", id = 20154 })
	equal(ns.HoldAction("LT", "top"), nil, "a ring button has no Hold")
	ns.SetBind("LT", "top", "hold", nil)

	-- On the screen at every size.
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		MOCK.Triggers(true, false)
	MOCK.Press("PAD4")
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(ns.UI.CheckOnScreen({ auras.display }))) do
			check(false, ("%dx%d: %s"):format(size[1], size[2], problem.text))
		end
		for _, problem in ipairs(LayoutFailures(ns.UI.CheckLayout(auras.display))) do
			check(false, ("%dx%d: %s"):format(size[1], size[2], problem.text))
		end
		MOCK.Stick(0, 0)
		MOCK.Press("PAD4", true)
	end

	-- Cast On: Stick Release (the default, as the game's own rings). The stick's directions are
	-- keys while a ring is open (the game's GamePadStickAxisButtons, turned on for it); the last
	-- one let go, the stick back in the middle, casts the spot pointed at.
	equal(ns.db.rings.castOn, "stick", "Cast On starts as Stick Release")
	equal(GetCVar("GamePadStickAxisButtons"), "1", "so the stick's directions are keys")
	check(auras.frame.gamePadStick == false, "Stick Release: the ring leaves the stick to the game, so its directions come as keys")
	SetCVar("GamePadCameraYawSpeed", "3")
	SetCVar("GamePadCameraPitchSpeed", "2")
	ns.RingCamera(true, auras)
	local before = (MOCK.stickGame.Camera + MOCK.stickGame.Right)
	MOCK.StickFrame(nil, { 0.9, 0 })
	equal((MOCK.stickGame.Camera + MOCK.stickGame.Right), before, "while a ring is open its stick doesn't turn the camera (test_stickhold.lua)")
	equal(GetCVar("GamePadCameraYawSpeed") .. GetCVar("GamePadCameraPitchSpeed"), "32", "and the game's camera speeds are left alone")
	ns.RingCamera(false)
	MOCK.fired = {}
	MOCK.Stick(0, 0)
	MOCK.Triggers(true, false)
	MOCK.Press("PAD4")
	check(MOCK.BindingOf("PADRSTICKRIGHT") ~= nil, "the ring open: the stick's directions are bound")
	MOCK.Stick(0.9, -0.4)
	MOCK.Press("PADRSTICKRIGHT")
	auras.display:GetScript("OnUpdate")(auras.display, 0.02)
	check(auras.display.wheel.slice:IsShown(), "the slice pointed at lights up as a whole (no needle)")
	equal(#MOCK.fired, 0, "pushing the stick casts nothing")
	-- (the author, 8 Dec: resting in a slice a while broke it. A held key sent down again, the ring's
	-- button or the direction, changes nothing.)
	MOCK.Press("PAD4")
	MOCK.Press("PADRSTICKRIGHT")
	check(auras.frame:IsShown(), "the ring's button down again while open: still open")
	equal(#MOCK.fired, 0, "and nothing cast")
	-- (The game lets a direction go at half way: the stick is still past Stick Distance, 45%,
	-- as the key comes up. the author, 8 Dec: the ring stayed open on the picked slice.)
	MOCK.Stick(0.5, -0.22)
	MOCK.Press("PADRSTICKRIGHT", true)
	equal(MOCK.fired[1], "spell:Retribution Aura", "the stick back to the middle: the spot pointed at is cast")
	check(not auras.frame:IsShown(), "and the ring closes")
	equal(MOCK.BindingOf("PADRSTICKRIGHT"), nil, "its directions are let go")
	MOCK.Press("PAD4", true)
	equal(#MOCK.fired, 1, "the button let go afterwards casts nothing more")
	-- Two directions down (a diagonal): one let go casts nothing, the last one does.
	MOCK.fired = {}
	MOCK.Press("PAD4")
	MOCK.Stick(0.7, 0.7)
	MOCK.Press("PADRSTICKRIGHT")
	MOCK.Press("PADRSTICKUP")
	MOCK.Stick(0.45, 0.6)
	MOCK.Press("PADRSTICKRIGHT", true)
	equal(#MOCK.fired, 0, "a diagonal: one direction let go, the other still down, casts nothing")
	check(auras.frame:IsShown(), "the ring stays open")
	MOCK.Stick(0.3, 0.45)
	MOCK.Press("PADRSTICKUP", true)
	equal(#MOCK.fired, 1, "the last direction let go casts")
	check(not auras.frame:IsShown(), "and the ring closes")
	MOCK.Press("PAD4", true)
	-- the author's log, 9 Dec: the stick right and down (a diagonal), down let go first, then right,
	-- then the button much later. The game gives a button bound to several keys only one
	-- release, so each direction is its own button: every release arrives.
	MOCK.fired = {}
	MOCK.Press("PAD4")
	check(MOCK.BindingOf("PADLSTICKRIGHT") == nil, "only the aiming stick's directions are bound, not the moving stick's")
	equal(GetBindingAction("PADRSTICKRIGHT"), "CLICK FamiliarPadStick2:LeftButton", "each direction on its own button")
	-- (The screen follows the stick every frame, and what it lights is what is picked: each move
	-- here is a frame.)
	local function Frame(x, y)
		MOCK.Stick(x, y)
		auras.display:GetScript("OnUpdate")(auras.display, 0.02)
	end
	Frame(0.45, -0.25)
	MOCK.Press("PADRSTICKRIGHT")
	Frame(0.87, -0.55)
	MOCK.Press("PADRSTICKDOWN")
	Frame(0.6, -0.1)
	MOCK.Press("PADRSTICKDOWN", true)
	equal(#MOCK.fired, 0, "one direction let go, the other still down: nothing yet")
	Frame(0.11, 0)
	MOCK.Press("PADRSTICKRIGHT", true)
	equal(MOCK.fired[1], "spell:Retribution Aura", "the second direction's release arrives and casts")
	check(not auras.frame:IsShown(), "and the ring closes")
	MOCK.Press("PAD4", true)
	equal(#MOCK.fired, 1, "the button let go afterwards casts nothing more")
	-- And a direction pushed and let go while the button is held: the button's own release still
	-- arrives (it was lost when they shared a button).
	MOCK.fired = {}
	MOCK.Stick(0, 0)
	MOCK.Press("PAD4")
	MOCK.Press("PADRSTICKUP")
	MOCK.Press("PADRSTICKUP", true)
	equal(#MOCK.fired, 0, "a direction pushed and let go with the stick in the middle: nothing yet")
	check(auras.frame:IsShown(), "the ring still open")
	MOCK.Press("PAD4", true)
	check(not auras.frame:IsShown(), "the button let go closes the ring")
	-- A release that was never seen (the stick was pushed before the ring opened): the button
	-- let go casts the spot the stick pointed at.
	MOCK.fired = {}
	MOCK.Stick(0, 1)
	MOCK.Press("PAD4")
	MOCK.Stick(0, 0)
	MOCK.Press("PAD4", true)
	equal(MOCK.fired[1], "spell:Devotion Aura", "a stick pushed before the ring opened, then let go: the button's release casts that spot")
	-- The button let go first: the spot pointed at now, as before.
	MOCK.fired = {}
	MOCK.Press("PAD4")
	MOCK.Stick(0, 1)
	MOCK.Press("PADRSTICKUP")
	MOCK.Press("PAD4", true)
	equal(MOCK.fired[1], "spell:Devotion Aura", "the button let go while pointing: that spot")
	equal(MOCK.BindingOf("PADRSTICKUP"), nil, "and the directions are let go")
	-- Button Release: no stick keys; the game's setting goes back.
	ns.db.rings.castOn = "button"
	ns.ApplyStickButtons("test")
	ns.RebuildRings("test")
	equal(GetCVar("GamePadStickAxisButtons"), "0", "Button Release: the game's setting goes back")
	check(not auras.frame.gamePadStick, "Button Release: the ring's frame takes no stick either (it would take both)")
	MOCK.Stick(0, 0)
	MOCK.Press("PAD4")
	equal(MOCK.BindingOf("PADRSTICKRIGHT"), nil, "and nothing is bound to the stick")
	MOCK.Press("PAD4", true)
	MOCK.Triggers(false, false)
	ns.db.rings.castOn = "stick"
	ns.ApplyStickButtons("test")
	ns.RebuildRings("test")

	-- the author's log of 9 Dec: at login the binds were applied before the rings were made, so a
	-- button bound to a ring did nothing. A ring made after its bind must still open.
	ns.Binds().RT = ns.Binds().RT or {}
	ns.Binds().RT.left = { combat = { kind = "ring", name = "own1" } }
	local made = ns.NewRing("Late")
	equal(made, "own1", "a ring made after a bind names it")
	ns.SetRingSlice(made, 1, { kind = "spell", id = DEVOTION })
	MOCK.Stick(0, 0)
	MOCK.Triggers(false, true)
	MOCK.Press("PAD3")
	check(ns.rings.own1.frame:IsShown(), "a ring made after the binds were applied still opens")
	MOCK.Press("PAD3", true)
	MOCK.Triggers(false, false)
	ns.DeleteRing(made)

	-- A warlock's stones come from the bags.
	MOCK.class = "WARLOCK"
	MOCK.bagLinks[0] = { MOCK.Link(5512, "Healthstone"), MOCK.Link(2589, "Linen Cloth") }
	MOCK.Fire("BAG_UPDATE_DELAYED")
	equal(#ns.rings.stones.slices, 1, "a warlock's stones ring: the Healthstone, not the cloth")
	equal(ns.rings.stones.slices[1].id, 5512, "item 5512")
	equal(#ns.rings.auras.slices, 0, "and no auras")
end
