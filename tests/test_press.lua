-- Binds become presses: each layer is its own key, a press fires on the way down, and a
-- fight swaps Out of Combat actions for In Combat ones without binding anything insecurely.

local MS, OP, EAT = 12294, 7384, 5512

function Run(ns)
	equal(GetCVar("GamePadEmulateShift"), "PADLTRIGGER", "LT is the pad's Shift")
	equal(GetCVar("GamePadEmulateCtrl"), "PADRTRIGGER", "RT is the pad's Ctrl")

	ns.SetBind("", "bottom", "combat", { kind = "spell", id = MS })
	ns.SetBind("", "bottom", "idle", { kind = "command", name = "INTERACTTARGET" })
	ns.SetBind("LT", "left", "combat", { kind = "spell", id = OP })
	ns.SetBind("", "right", "combat", { kind = "item", id = EAT })
	equal(ns.BoundButtons(), 3, "three buttons bound")

	MOCK.fired = {}
	MOCK.Press("PAD1")
	equal(MOCK.fired[1], "command:INTERACTTARGET", "out of a fight A interacts")
	MOCK.Press("SHIFT-PAD3")
	local slot = ns.CrossbarSlot("LT", "left")
	equal(MOCK.fired[2], "action:" .. slot, "LT + X is its own key and fires its crossbar slot")
	equal(MOCK.actions[slot] and MOCK.actions[slot][2], OP, "which Padline filled with Overpower, as the game's Bind would")
	MOCK.Press("PAD2")
	equal(MOCK.fired[3], "item:item:" .. EAT, "B uses the item")
	MOCK.Press("PAD2", true)
	equal(#MOCK.fired, 3, "nothing fires on the way up")

	local blocked = MOCK.blocked
	MOCK.EnterCombat()
	MOCK.fired = {}
	MOCK.Press("PAD1")
	equal(MOCK.fired[1], "spell:" .. MS, "in a fight A casts Mortal Strike")
	equal(MOCK.blocked, blocked, "nothing blocked by the swap")

	-- A change in a fight waits, and is made when it ends.
	ns.SetBind("", "top", "combat", { kind = "spell", id = 5308 })
	check(MOCK.BindingOf("PAD4") == nil, "a new bind waits during the fight")
	contains(ns.LogText and ns.LogText() or "", "", "log readable")
	MOCK.LeaveCombat()
	MOCK.fired = {}
	MOCK.Press("PAD4")
	equal(MOCK.fired[1], "spell:5308", "made once the fight ended")
	MOCK.Press("PAD1")
	equal(MOCK.fired[2], "command:INTERACTTARGET", "and A interacts again")

	-- Clearing a bind frees its key.
	ns.SetBind("LT", "left", "combat", nil)
	equal(MOCK.BindingOf("SHIFT-PAD3"), nil, "cleared: LT + X bound to nothing")

	-- The other talent group has its own binds.
	MOCK.talentGroup = 2
	MOCK.Fire("ACTIVE_TALENT_GROUP_CHANGED")
	equal(MOCK.BindingOf("PAD1"), nil, "talent group 2 starts empty")
	MOCK.talentGroup = 1
	MOCK.Fire("ACTIVE_TALENT_GROUP_CHANGED")
	check(MOCK.BindingOf("PAD1") ~= nil, "back to group 1: A bound again")

	SlashCmdList.PADLINE("debug")
	MOCK.Press("PAD4")
	MOCK.Fire("UNIT_SPELLCAST_SENT", "player", "", "", 5308)
	contains(ns.LogText(), "press   Y · spell 5308", "debug: the press is logged")
	contains(ns.LogText(), "cast    sent 5308 +", "and the time to the cast")
	equal(ns.BindName("LT", "bottom", "ps"), "L2 + Cross", "names follow the controller")
	equal(ns.BindName("LTRT", "p1", "deck"), "L2 + R2 + L4", "the Deck's back buttons")

	-- Hold: X gets a Hold action. A tap fires its own action on the release, a hold of three
	-- clock counts (the game's driver check, every 0.2 s) fires the Hold action.
	local HEAL, SEAL = 635, 20154
	ns.SetBind("", "left", "combat", { kind = "spell", id = SEAL })
	ns.SetBind("", "left", "hold", { kind = "spell", id = HEAL })
	MOCK.fired = {}
	MOCK.Press("PAD3")
	equal(#MOCK.fired, 0, "a button with a Hold waits: nothing on the press")
	MOCK.Press("PAD3", true)
	equal(ns.CrossbarSlot("", "left"), nil, "(X alone has no crossbar slot: the game keeps it)")
	equal(MOCK.fired[1], "spell:" .. SEAL, "a quick release: the tap's action")
	MOCK.fired = {}
	MOCK.Press("PAD3")
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers()
	MOCK.Press("PAD3", true)
	equal(MOCK.fired[1], "spell:" .. SEAL, "two counts is still a tap")
	MOCK.fired = {}
	MOCK.Press("PAD3")
	for _ = 1, 3 do
		MOCK.UpdateDrivers()
	end
	MOCK.Press("PAD3", true)
	equal(MOCK.fired[1], "spell:" .. HEAL, "held three counts: the Hold action")
	MOCK.fired = {}
	MOCK.Press("PAD2")
	equal(MOCK.fired[1], "item:item:" .. EAT, "a button without a Hold still fires on the press")
	MOCK.EnterCombat()
	MOCK.fired = {}
	MOCK.Press("PAD3")
	for _ = 1, 4 do
		MOCK.UpdateDrivers()
	end
	MOCK.Press("PAD3", true)
	equal(MOCK.fired[1], "spell:" .. HEAL, "and in a fight")
	MOCK.LeaveCombat()

	-- A command can't be a Hold, nor the tap of a button with one.
	ns.SetBind("", "bottom", "hold", { kind = "spell", id = HEAL })
	equal(ns.HoldAction("", "bottom"), nil, "A's Out of Combat is Interact: no Hold, A stays on the press")
	MOCK.fired = {}
	MOCK.Press("PAD1")
	equal(MOCK.fired[1], "command:INTERACTTARGET", "A still interacts on the press")
end
