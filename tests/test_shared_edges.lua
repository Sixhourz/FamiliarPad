-- Shared binds (docs/SPEC.md "Shared binds, as the game shares key bindings"), the edges a review found:
-- Character Specific Keybindings On keeps what every spec shows; /fpad bar reset and a Button Layout Undo
-- keep the account's pick right; Off again gives a bare face button the game's action back; a spec put
-- back whole (Before Reset) keeps its own actions.

function BeforeLoad()
	FamiliarPadDB = { welcomed = true }
end

function Run(ns)
	local M, K = ns.BarLayouts, ns.BarKeep
	local mount = { kind = "special", name = "MOUNT" }
	local frost = { kind = "spell", id = 116 }

	-- Character Specific Keybindings On, with This Spec Only on the spec in use.
	M.Pick("Row") -- (the account's)
	M.SetUsedBy("spec")
	M.Pick("Compact")
	ns.SetOwnBinds(true)
	equal(ns.char.barLayout.all, "Row", "On: the other specs keep showing the account's Row")
	equal((M.Current()), "Compact", "this spec its own")
	ns.SetOwnBinds(false)
	M.SetUsedBy("all")

	-- /fpad bar reset on a character that shares: Cross for the account.
	M.Pick("Row")
	M.Reset()
	equal(ns.db.barLayoutPick, "Cross", "reset: the account's pick is Cross")
	equal(ns.char.barLayout.all, nil, "and this character follows it")
	-- With Character Specific Keybindings On: its own only.
	M.Pick("Row")
	ns.SetOwnBinds(true)
	M.Reset()
	equal(ns.db.barLayoutPick, "Row", "On: the account's pick is left alone")
	equal(ns.char.barLayout.all, "Cross", "its own is Cross")
	ns.SetOwnBinds(false)

	-- Undo of a Button Layout change puts the picks back as they were, the account's too.
	ns.char.barLayout.all = "Cross" -- (a character's own pick from before shared binds)
	ns.db.barLayoutPick = "Row"
	K.Before("test")
	M.Pick("Compact")
	equal(ns.db.barLayoutPick, "Compact", "a pick for every spec is the account's")
	K.Undo()
	equal(ns.char.barLayout.all, "Cross", "Undo: the character's own pick back")
	equal(ns.db.barLayoutPick, "Row", "and the account's, not overwritten")

	-- Off again: a bare face button whose own shared action goes gets the game's action back.
	ns.SetOwnBinds(true)
	ns.SetBind("", "bottom", "combat", mount)
	check(ns.GameFaceOff("bottom"), "(Mount on A takes the game's Jump off)")
	ns.SetOwnBinds(false)
	equal(ns.GetBind("", "bottom"), nil, "Off: Mount goes")
	check(not ns.GameFaceOff("bottom"), "and A is the game's Jump again")

	-- A spec put back whole keeps its own actions over the account's.
	ns.SetBind("LT", "left", "combat", mount)
	equal(ns.Binds(2).LT.left.combat.name, "MOUNT", "(the other spec has the account's Mount)")
	ns.ApplyProfile({ binds = ns.CopyTable(ns.Binds()), owner = ns.CharacterKey(),
		allBinds = { [2] = { LT = { left = { combat = frost } } } } }, "test")
	equal(ns.Binds(2).LT.left.combat.id, 116, "the other spec put back whole keeps its own Frostbolt")
	equal(ns.db.sharedBinds.LT.left.combat.name, "MOUNT", "and the account keeps Mount")
end
