-- The game's crossbar slots are each button's In Combat action: a slot the spellbook's Bind
-- fills is fired by Padline's button, and wins over Padline's own bind.

function Run(ns)
	-- (These are the game's own shoulders: Padline's Targeting off. On: tests/test_targeting.lua.)
	ns.SetOwnTargeting(false)
	equal(ns.PageUnitSlot("", "bottom"), nil, "A on its own is reserved (the game's Jump)")
	equal(ns.PageUnitSlot("", "up"), 2, "D-pad up is slot 2 of the top bar")
	equal(ns.PageUnitSlot("LT", "bottom"), 16, "LT + A is the left bar's A")
	equal(ns.PageUnitSlot("LTRT", "left"), 29, "LT + RT + X")
	equal(ns.PageUnitSlot("", "lb"), nil, "shoulders have no crossbar slot")
	-- Page 1, first slot 145; reserved slots 5 to 8 are skipped in storage.
	equal(ns.CrossbarSlot("", "dleft"), 145, "slot 1 is the first storage slot")
	equal(ns.CrossbarSlot("LT", "dleft"), 145 + 8 - 4, "slot 9 after the four reserved")

	local slot = ns.CrossbarSlot("LT", "bottom")
	MOCK.actions[slot] = { "spell", 12294 }
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", slot)
	equal(MOCK.BindingOf("PAD1"), nil, "a slot the game filled is the game's to fire: A isn't taken")
	contains(ns.ActionText(ns.CombatAction("LT", "bottom").shows), "12294", "Padline shows its spell")

	-- A taken for another layer: LT + A still fires the game's slot.
	ns.SetBind("", "bottom", "idle", { kind = "command", name = "TARGETNEARESTENEMY" })
	MOCK.fired = {}
	MOCK.Triggers(true, false)
	MOCK.Press("PAD1")
	MOCK.Triggers(false, false)
	equal(MOCK.fired[1], "action:" .. slot, "LT + A fires the crossbar slot the game filled")

	ns.SetBind("LT", "bottom", "combat", { kind = "spell", id = 7384 })
	equal(MOCK.actions[slot][2], 7384, "setting In Combat in Padline fills the game's slot, as its Bind would")

	MOCK.actions[slot] = nil
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", slot)
	MOCK.fired = {}
	MOCK.Triggers(true, false)
	MOCK.Press("PAD1")
	MOCK.Triggers(false, false)
	equal(MOCK.fired[1], "spell:7384", "slot emptied: Padline's own bind fires")
end
