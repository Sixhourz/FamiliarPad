-- The game's crossbar slots are each button's In Combat action: a slot the spellbook's Bind
-- fills is fired by FamiliarPad's button, and wins over FamiliarPad's own bind.

function Run(ns)
	-- (These are the game's own shoulders: FamiliarPad's Targeting off. On: tests/test_targeting.lua.)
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
	contains(ns.ActionText(ns.CombatAction("LT", "bottom").shows), "12294", "FamiliarPad shows its spell")

	-- A taken for another layer: LT + A still fires the game's slot.
	ns.SetBind("", "bottom", "idle", { kind = "command", name = "TARGETNEARESTENEMY" })
	MOCK.fired = {}
	MOCK.Triggers(true, false)
	MOCK.Press("PAD1")
	MOCK.Triggers(false, false)
	equal(MOCK.fired[1], "action:" .. slot, "LT + A fires the crossbar slot the game filled")

	ns.SetBind("LT", "bottom", "combat", { kind = "spell", id = 7384 })
	equal(MOCK.actions[slot][2], 7384, "setting In Combat in FamiliarPad fills the game's slot, as its Bind would")

	MOCK.actions[slot] = nil
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", slot)
	MOCK.fired = {}
	MOCK.Triggers(true, false)
	MOCK.Press("PAD1")
	MOCK.Triggers(false, false)
	equal(MOCK.fired[1], "spell:7384", "slot emptied: FamiliarPad's own bind fires")

	-- The game sends ACTIONBAR_SLOT_CHANGED each time a slot's action is USED too (the author's log,
	-- 9 Dec: every cast re-made all ten buttons, felt as input delay). Only a change of what
	-- the slot holds re-makes them.
	MOCK.actions[slot] = { "spell", 12294 }
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", slot)
	local applies, changes = 0, 0
	ns.Listen("BINDS_APPLIED", function() applies = applies + 1 end)
	ns.Listen("CROSSBAR_CHANGED", function() changes = changes + 1 end)
	for _ = 1, 5 do
		MOCK.Fire("ACTIONBAR_SLOT_CHANGED", slot)
	end
	equal(applies, 0, "a cast (the slot's event, nothing new in it) re-makes no button")
	equal(changes, 0, "and draws no bar slot again")
	MOCK.actions[slot] = { "spell", 6673 }
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", slot)
	equal(applies, 1, "a new spell in the slot re-makes them, once")
	equal(changes, 1, "and the bar hears of it")
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", 0)
	equal(applies, 1, "the game's 'every slot' event with nothing new: nothing")
	local other = ns.CrossbarSlot("RT", "up")
	MOCK.actions[other] = { "item", 118 }
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", 0)
	equal(applies, 2, "the 'every slot' event finds a slot that did change")

	-- A flyout in the slot (a paladin's Auras): only the game's own crossbar button can open the
	-- game's pop-up (from another button: SpellFlyout.lua:389, the author's error of 9 Dec). So the
	-- press goes to the game's button for that layer and spot, down and up.
	local clicks = {}
	local game = CreateFrame("Button", "GameLeftA", UIParent)
	game:RegisterForClicks("AnyDown", "AnyUp")
	game:SetScript("OnClick", function(_, _, down) table.insert(clicks, down and "down" or "up") end)
	GamepadMainActionBarFrame = CreateFrame("Frame", nil, UIParent)
	GamepadMainActionBarFrame.PageUnit = { actionBars = { leftBar = {
		GetActionButtonByIndex = function(_, index) return index == 8 and game or nil end } } }
	MOCK.actions[slot] = { "flyout", 82 }
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", slot)
	MOCK.fired = {}
	MOCK.Triggers(true, false)
	MOCK.Press("PAD1")
	MOCK.Press("PAD1", true)
	equal(MOCK.fired[1], "macro:/click GameLeftA LeftButton 1", "a flyout: the game's own button is pressed, not the slot")
	equal(table.concat(clicks, " "), "down up", "down on the press and up on the release")
	MOCK.Triggers(false, false)
	MOCK.actions[slot] = { "spell", 12294 }
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", slot)
	MOCK.fired = {}
	MOCK.Triggers(true, false)
	MOCK.Press("PAD1")
	MOCK.Triggers(false, false)
	equal(MOCK.fired[1], "action:" .. slot, "a spell there again: the slot itself")
	GamepadMainActionBarFrame, GameLeftA = nil, nil
end
