-- Starter Set (docs/SPEC.md "Starter Set for new characters"), saving it: Profiles › New Characters ›
-- Starter Set keeps the spec in use's bar layout and its binds that every character can use (promise 1),
-- after a box that counts them; Square clears it after asking (promise 6). A character that had a saved
-- file before isn't given it at its next login (promise 4).

function BeforeLoad()
	MOCK.geometry = true
	FamiliarPadDB = { welcomed = true }
	FamiliarPadCharDB = { binds = {} } -- (a character FamiliarPad knew before: never owed one)
	MOCK.macroList[1] = { name = "Mount Up", icon = 132261, body = "/fpad mount" } -- an account macro
	MOCK.macroList[121] = { name = "Paladin Pull", icon = 135960, body = "/cast Judgement" } -- a character's own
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
	MOCK.Advance(2)
	equal(next(ns.char.starterOwed), nil, "a character with a saved file is owed nothing")

	local spell = { kind = "spell", id = 12294 }
	ns.SetBind("", "top", "combat", spell)
	ns.SetBind("", "top", "idle", { kind = "special", name = "MOUNT" })
	ns.SetBind("LT", "bottom", "combat", { kind = "item", id = 6948 })
	ns.SetBind("LT", "left", "combat", { kind = "command", name = "TOGGLEWORLDMAP" })
	ns.SetBind("LT", "right", "combat", { kind = "macro", name = "Mount Up" })
	ns.SetBind("LT", "top", "combat", { kind = "macro", name = "Paladin Pull" })
	ns.SetBind("RT", "bottom", "combat", { kind = "ring", name = "auras" })
	ns.SetBind("RT", "left", "combat", { kind = "ring", name = "fooddrink" })
	ns.SetBind("RT", "right", "combat", { kind = "ring", name = "acct1" })
	ns.SetBind("RT", "top", "combat", { kind = "ring", name = ns.QUICK_CHAT_RING })
	ns.SetBind("", "left", "combat", spell) -- (the game's Interact leaves the face button for a spell)
	ns.SetBind("LTRT", "bottom", "combat", { kind = "chat", name = "Inc!", text = "/fpad say Inc!" })
	ns.BarLayouts.Pick("Row")

	UI.Open("Profiles")
	local page = UI.CurrentPage()
	local index, row = RowOf(page, "Starter Set")
	check(row, "Profiles has a Starter Set row")
	equal(row.get(), "None", "None saved yet")
	UI.Select(page, index)
	MOCK.Pad("PAD1")
	check(UI.ConfirmShown(), "Cross asks first")
	contains(UI.ConfirmFrame().text:GetText(), "Button Layout: Row", "the box names the bar layout")
	contains(UI.ConfirmFrame().text:GetText(), "Left out: 4 (spells, class rings, this character's macros)", "and counts what is left out")
	equal(ns.Starter(), nil, "nothing saved yet")
	MOCK.Pad("PAD1")
	local starter = ns.Starter()
	check(starter, "Save keeps it")
	equal(starter.from, ns.ProfileName(), "named for the profile it came from")
	equal(row.get(), ns.ProfileName(), "and the row says so")
	local binds = starter.snapshot.binds
	equal(binds[""].top.combat, nil, "a spell is left out")
	equal(binds[""].top.idle.name, "MOUNT", "a special action on the same button is kept")
	equal(binds.LT.bottom.combat.id, 6948, "an item is kept")
	equal(binds.LT.left.combat.name, "TOGGLEWORLDMAP", "a game command is kept")
	equal(binds.LT.right.combat.name, "Mount Up", "an account macro is kept")
	equal(binds.LT.top, nil, "a character's own macro is left out")
	equal(binds.RT.bottom, nil, "a class ring is left out")
	equal(binds.RT.left.combat.name, "fooddrink", "a ring any character has is kept")
	equal(binds.RT.right.combat.name, "acct1", "a My Account ring is kept")
	equal(binds.RT.top.combat.name, ns.QUICK_CHAT_RING, "Quick Chat is kept")
	equal(binds.LTRT.bottom.combat.name, "Inc!", "a quick chat phrase is kept")
	equal(binds[""].left, nil, "the game's Interact taken off only for a spell comes back")
	equal(starter.snapshot.barLayout.name, "Row", "the bar layout in use is kept")
	equal(starter.kept, 8, "eight binds go in")
	equal(starter.left, 4, "four are left out")
	check(page.result:IsShown(), "the result line says it is saved")
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
		check(false, "starter set: " .. problem.text)
	end

	-- A default the player took off stays off.
	local snapshot = ns.StarterOf({ binds = { LT = { dup = { off = true } } } })
	check(snapshot.binds.LT.dup.off, "a default taken off stays off")
	-- Button rules keep only actions every character has.
	snapshot = ns.StarterOf({ binds = { RT = { dup = { combat = { kind = "item", id = 6948 }, rules = {
		{ when = "mounted", action = spell }, { when = "mounted", action = { kind = "command", name = "JUMP" } } } } } } })
	equal(#snapshot.binds.RT.dup.rules, 1, "a rule with a spell is left out, the other kept")

	-- Square clears it, after asking.
	UI.Select(page, index)
	MOCK.Pad("PAD3")
	check(UI.ConfirmShown(), "Square asks first")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD1")
	equal(ns.Starter(), nil, "Clear removes it")
	equal(row.get(), "None", "the row says None")
end
