-- Shared binds (docs/SPEC.md "Shared binds, as the game shares key bindings"), promise 8: a later
-- character from before the update keeps its own binds (they still win), the same action on the same
-- button becomes the account's, and its empty buttons get the account's.

function BeforeLoad()
	FamiliarPadDB = { welcomed = true, sharedSeeded = true, sharedBinds = {
		LT = { lb = { combat = { kind = "special", name = "MOUNT" } }, rb = { combat = { kind = "command", name = "JUMP" } } },
		RT = { rb = { combat = { kind = "command", name = "TOGGLEWORLDMAP" } } },
	} }
	FamiliarPadCharDB = { binds = { [1] = {
		LT = { lb = { combat = { kind = "special", name = "MOUNT" } }, rb = { combat = { kind = "command", name = "TOGGLEAUTORUN" } } },
	} } }
end

function Run(ns)
	check(ns.SharedTagged("LT", "lb", "combat", 1), "the same action on the same button is the account's")
	equal(ns.GetBind("LT", "rb").combat.name, "TOGGLEAUTORUN", "a different one stays its own and wins")
	check(not ns.SharedTagged("LT", "rb", "combat", 1), "(its own)")
	equal(ns.db.sharedBinds.LT.rb.combat.name, "JUMP", "the account's is left as it was")
	equal(ns.GetBind("RT", "rb") and ns.GetBind("RT", "rb").combat.name, "TOGGLEWORLDMAP", "an empty button gets the account's")
	ns.SetBind("LT", "lb", "combat", nil)
	equal(ns.db.sharedBinds.LT.lb, nil, "taking the shared one off takes it off the account")
end
