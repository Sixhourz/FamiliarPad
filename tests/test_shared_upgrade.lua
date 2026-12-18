-- Shared binds (docs/SPEC.md "Shared binds, as the game shares key bindings"), promise 8: the first
-- character to load after the update gives the account its shared actions and keeps every bind it had.

function BeforeLoad()
	FamiliarPadDB = { welcomed = true }
	FamiliarPadCharDB = { binds = { [1] = {
		LT = { lb = { combat = { kind = "special", name = "MOUNT" } }, rb = { combat = { kind = "spell", id = 12294 } } },
	}, [2] = {
		LT = { lb = { combat = { kind = "command", name = "JUMP" } } },
		RT = { lb = { idle = { kind = "item", id = 6948 } } },
	} } }
end

function Run(ns)
	local account = ns.db.sharedBinds
	equal(account.LT.lb.combat.name, "MOUNT", "its shared action is the account's (spec 1 first)")
	equal(account.RT.lb.idle.id, 6948, "spec 2's, where spec 1 has none")
	equal(account.LT.rb, nil, "never a spell")
	equal(ns.Binds(1).LT.rb.combat.id, 12294, "its spell stays")
	equal(ns.Binds(2).LT.lb.combat.name, "JUMP", "spec 2's own different action stays its own")
	equal(ns.Binds(1).RT.lb.idle.id, 6948, "spec 1's empty button gets the account's")
	check(ns.SharedTagged("LT", "lb", "combat", 1), "the same one is the account's now")
	check(not ns.SharedTagged("LT", "lb", "combat", 2), "a different one isn't")
	check(ns.db.sharedSeeded, "the account is seeded once")
end
