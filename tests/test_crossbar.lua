-- The game's crossbar slots are each button's In Combat action: a slot the spellbook's Bind
-- fills is fired by Padline's button, and wins over Padline's own bind.

function Run(ns)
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
	MOCK.fired = {}
	MOCK.Press("SHIFT-PAD1")
	equal(MOCK.fired[1], "action:" .. slot, "LT + A fires the crossbar slot the game filled")
	contains(ns.ActionText(ns.CombatAction("LT", "bottom").shows), "12294", "and shows its spell")

	ns.SetBind("LT", "bottom", "combat", { kind = "spell", id = 7384 })
	MOCK.fired = {}
	MOCK.Press("SHIFT-PAD1")
	equal(MOCK.fired[1], "action:" .. slot, "the crossbar wins over Padline's own bind")

	MOCK.actions[slot] = nil
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", slot)
	MOCK.fired = {}
	MOCK.Press("SHIFT-PAD1")
	equal(MOCK.fired[1], "spell:7384", "slot emptied: Padline's bind fires")
end
