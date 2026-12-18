-- Shared binds (docs/SPEC.md "Shared binds, as the game shares key bindings"), on a character that
-- shares: an action every character can use is the account's (promise 1); a spell, and what the game's
-- action slot keeps, the character's (2); the character's own wins and the account's shows through when
-- it goes (3); a profile, a reset and Undo change the account's too (6); a Button Layout for every spec is
-- the account's (7); Character Specific Keybindings, both ways (5).

function BeforeLoad()
	MOCK.geometry = true
	FamiliarPadDB = { welcomed = true }
	MOCK.macroList[1] = { name = "Mount Up", icon = 132261, body = "/fpad mount" }
	MOCK.macroList[121] = { name = "Paladin Pull", icon = 135960, body = "/cast Judgement" }
end

local function RowOf(page, text)
	for index, row in ipairs(page.rows) do
		if row.label == text then
			return index, row
		end
	end
end

function Run(ns)
	local UI = ns.UI
	local account = function(layer, spot, which)
		local spots = ns.db.sharedBinds and ns.db.sharedBinds[layer]
		return spots and spots[spot] and spots[spot][which or "combat"]
	end
	local mount = { kind = "special", name = "MOUNT" }
	local spell = { kind = "spell", id = 12294 }

	-- Promise 1 and 2: what goes to the account.
	ns.SetBind("LT", "lb", "combat", mount)
	equal(account("LT", "lb") and account("LT", "lb").name, "MOUNT", "a special action is the account's")
	ns.SetBind("", "top", "idle", { kind = "command", name = "TOGGLEWORLDMAP" })
	equal(account("", "top", "idle") and account("", "top", "idle").name, "TOGGLEWORLDMAP", "an Out of Combat command too")
	ns.SetBind("RT", "lb", "combat", { kind = "macro", name = "Mount Up" })
	check(account("RT", "lb"), "an account macro too")
	ns.SetBind("RT", "rb", "combat", { kind = "macro", name = "Paladin Pull" })
	equal(account("RT", "rb"), nil, "a character's own macro is not")
	ns.SetBind("LTRT", "lb", "combat", { kind = "ring", name = "auras" })
	equal(account("LTRT", "lb"), nil, "a class ring is not")
	ns.SetBind("LTRT", "rb", "combat", { kind = "ring", name = "fooddrink" })
	check(account("LTRT", "rb"), "a ring every character has is")
	ns.SetBind("LT", "rb", "combat", spell)
	equal(account("LT", "rb"), nil, "a spell is not")
	check(ns.CrossbarSlot("LT", "bottom"), "(LT + A has a slot of the game's)")
	ns.SetBind("LT", "bottom", "combat", { kind = "item", id = 6948 })
	equal(account("LT", "bottom"), nil, "an item the game's action slot keeps is the character's")
	ns.SetBind("LT", "p1", "combat", { kind = "item", id = 6948 })
	check(account("LT", "p1"), "an item on a button with no slot is the account's")

	-- The other spec has the account's at once.
	local other = ns.Binds(2)
	equal(other.LT.lb and other.LT.lb.combat.name, "MOUNT", "the other spec has it")
	equal(other.LT.rb, nil, "but not the spell")

	-- Promise 3: own wins, the account's shows through.
	ns.SetBind("LT", "lb", "combat", spell)
	equal(ns.GetBind("LT", "lb").combat.id, 12294, "a spell over the account's Mount: the spell, here")
	equal(account("LT", "lb").name, "MOUNT", "the account keeps Mount")
	equal(other.LT.lb.combat.name, "MOUNT", "the other spec too")
	ns.SetBind("LT", "lb", "combat", nil)
	equal(ns.GetBind("LT", "lb") and ns.GetBind("LT", "lb").combat.name, "MOUNT", "the spell taken off: Mount shows again")
	ns.SetBind("LT", "lb", "combat", nil)
	equal(account("LT", "lb"), nil, "Mount taken off: gone from the account")
	equal(ns.Binds(2).LT.lb, nil, "and from the other spec")

	-- Promise 6: Reset Keybindings, then Undo.
	ns.SetBind("LT", "lb", "combat", mount)
	check(ns.ResetProfile(), "Reset Keybindings")
	equal(account("LT", "lb"), nil, "takes the account's off too")
	equal(ns.GetBind("LT", "lb"), nil, "and they are off here")
	ns.UndoProfile()
	equal(account("LT", "lb") and account("LT", "lb").name, "MOUNT", "Undo puts the account's back")
	equal(ns.GetBind("LT", "rb").combat.id, 12294, "and the spell")

	-- Promise 7: a Button Layout for every spec.
	ns.BarLayouts.Pick("Row")
	equal(ns.db.barLayoutPick, "Row", "the account's pick")
	equal(ns.char.barLayout.all, nil, "not the character's own")
	equal(ns.BarLayouts.Current(), "Row", "in use here")

	-- Promise 5: Character Specific Keybindings.
	UI.Open("Keybindings", "Config")
	local page = UI.CurrentPage()
	local index, row = RowOf(page, "Character Specific Keybindings")
	check(row, "Keybindings › Config has the game's Character Specific Keybindings")
	equal(row.get(), false, "Off at first")
	UI.Select(page, index)
	MOCK.Pad("PAD1")
	check(ns.char.ownBinds, "Cross turns it On")
	equal(ns.char.barLayout.all, "Row", "its Button Layout is its own now")
	ns.SetBind("RT", "p2", "combat", { kind = "command", name = "TOGGLEWORLDMAP" })
	equal(account("RT", "p2"), nil, "On: nothing it binds reaches the account")
	ns.SetBind("LT", "lb", "combat", nil)
	equal(account("LT", "lb") and account("LT", "lb").name, "MOUNT", "nor takes anything off it")
	ns.db.sharedBinds.LTRT.p2 = { combat = { kind = "command", name = "JUMP" } }
	ns.SharedMerge()
	equal(ns.GetBind("LTRT", "p2"), nil, "and nothing of the account's comes in")
	MOCK.Pad("PAD1")
	check(UI.ConfirmShown(), "Off asks first")
	check(ns.char.ownBinds, "nothing changed yet")
	MOCK.Pad("PAD1")
	check(not ns.char.ownBinds, "Off")
	equal(ns.GetBind("RT", "p2"), nil, "its own shared action goes")
	equal(ns.GetBind("LTRT", "p2") and ns.GetBind("LTRT", "p2").combat.name, "JUMP", "the account's come in")
	equal(ns.GetBind("LT", "lb") and ns.GetBind("LT", "lb").combat.name, "MOUNT", "Mount too")
	equal(ns.GetBind("LT", "rb").combat.id, 12294, "spells stay")
	equal(ns.char.barLayout.all, nil, "and it follows the account's Button Layout")
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
		check(false, "config: " .. problem.text)
	end
end
