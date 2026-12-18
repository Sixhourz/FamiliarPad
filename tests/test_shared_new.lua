-- Shared binds (docs/SPEC.md "Shared binds, as the game shares key bindings"), promise 4: a new
-- character starts with the account's shared binds and Button Layout, in every spec; the buttons they
-- leave empty are the game's (its own face actions, its slots).

function BeforeLoad()
	MOCK.geometry = true
	FamiliarPadDB = { welcomed = true, barLayoutPick = "Row", sharedSeeded = true, sharedBinds = {
		LT = { lb = { combat = { kind = "special", name = "MOUNT" } } },
		[""] = { top = { combat = { kind = "command", name = "TOGGLEWORLDMAP" } } },
	} }
	FamiliarPadCharDB = nil -- (a new character)
end

function Run(ns)
	equal(ns.GetBind("LT", "lb") and ns.GetBind("LT", "lb").combat.name, "MOUNT", "a new character has the account's Mount")
	equal(ns.GetBind("", "top") and ns.GetBind("", "top").combat.name, "TOGGLEWORLDMAP", "and Map")
	check(ns.GameFaceOff("top"), "Map on the bare face button takes the game's own action off it, as on the first character")
	equal(ns.Binds(2).LT.lb and ns.Binds(2).LT.lb.combat.name, "MOUNT", "in its other spec too")
	equal(ns.BarLayouts.Current(), "Row", "the account's Button Layout")
	equal(ns.GetBind("", "bottom"), nil, "a button the account leaves empty is the game's")
	equal(ns.ButtonAction("", "bottom").name, "JUMP", "(the game's Jump)")

	-- Taken off on this character: the game's face action comes back, and it is gone for the account.
	ns.SetBind("", "top", "combat", nil)
	check(not ns.GameFaceOff("top"), "Map taken off: the game's own action is back")
	equal(ns.db.sharedBinds[""], nil, "and the account has no Map")
end
