-- The ring manager (Rings tab, Items, Options): + New Ring makes an empty ring of your own; A
-- on its + spot goes to Items and puts the pick there; Items' A adds to the first free spot
-- or takes a ticked one out; the stick picks a spot; X removes; a full ring says so. Options:
-- Key Binding waits for a button, Pick With and Remember Last Pick per ring (the snippet reads
-- them), Rename, Clear All and Delete Ring need A twice and Delete takes it off its button.
-- Padline's own rings can't change. Every tab passes the layout check. A shared profile text
-- can't carry code in a ring.

local DEVOTION, RETRIBUTION, CONCENTRATION = 10290, 7294, 19746

function BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "PALADIN"
	MOCK.spells[DEVOTION] = { "Devotion Aura", 135893 }
	MOCK.spells[RETRIBUTION] = { "Retribution Aura", 135873 }
	MOCK.spells[CONCENTRATION] = { "Concentration Aura", 135933 }
	MOCK.spells[458] = { "Brown Horse", 132261 }
	MOCK.spellbook = { { "Holy", 135920, { CONCENTRATION, DEVOTION } }, { "Retribution", 135873, { RETRIBUTION } } }
	C_MountJournal = C_MountJournal or {}
	C_MountJournal.GetMountIDs = function() return { 6, 7 } end
	C_MountJournal.GetMountInfoByID = function(id)
		if id == 6 then
			return "Brown Horse", 458, 132261, false, true, 0, false, false, nil, false, true, 6
		end
		return "Not Mine", 459, 132262, false, true, 0, false, false, nil, false, false, 7
	end
	C_ToyBox = { GetNumToys = function() return 1 end, GetToyFromIndex = function() return 54452 end,
		GetToyInfo = function(id) return id, "Ethereal Portal", 135750 end }
	PlayerHasToy = function() return true end
end

local function RowOf(page, text)
	for index, row in ipairs(page.rows) do
		if row.label == text then
			return index, row
		end
	end
end

local SIZES = MOCK.SCREENS

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	local edit = UI.RingEdit
	UI.Open("Rings", "Rings")
	local rings = UI.CurrentPage()
	equal(rings, UI.RingsPage, "the Rings tab opens")

	-- The list: From the game (the paladin's auras), Filled by Padline, Yours, + New Ring.
	local texts = {}
	for _, entry in ipairs(rings.list) do
		table.insert(texts, entry.header or entry.id or (entry.newRing and "+"))
	end
	local joined = table.concat(texts, ",")
	contains(joined, "From the game,auras", "the auras ring is under From the game")
	check(not joined:find("demons"), "an empty ring of another class isn't listed")
	contains(joined, "Yours", "Yours is always there")
	equal(texts[#texts], "+", "+ New Ring is last")

	-- Padline's ring can't change: A does nothing, no Replace hint.
	equal(edit.id, "auras", "the first ring is picked")
	MOCK.Pad("PAD1")
	equal(UI.CurrentPage(), rings, "A on Padline's ring stays on the Rings tab")
	contains(rings.note:GetText(), "Padline fills this ring", "and says why")

	-- Bind from this tab (the author, 9 Dec): Y takes the ring into Quick Bind, in hand; the button
	-- pressed there opens it, and this tab comes back.
	local function Legend()
		local shown = {}
		for _, text in ipairs(UI.window.hintTexts) do
			if text:IsShown() then
				table.insert(shown, text:GetText())
			end
		end
		return table.concat(shown, " | ")
	end
	contains(Legend(), " Bind", "a ring picked: Y is Bind, and the legend says so")
	MOCK.Pad("PAD4")
	check(UI.QuickBind.IsOpen(), "Y opens Quick Bind")
	local hand = UI.QuickBind.State().carry
	check(hand and hand.action.kind == "ring" and hand.action.name == "auras", "with the ring in hand")
	MOCK.Pad("PADDUP")
	local bound = ns.GetBind("", "up")
	check(bound and bound.combat and bound.combat.kind == "ring" and bound.combat.name == "auras", "the button pressed there opens the ring")
	check(not UI.QuickBind.IsOpen(), "and Quick Bind closes")
	equal(UI.CurrentPage(), rings, "back on the Rings tab")
	equal(edit.id, "auras", "on the same ring")
	contains(rings.binding:GetText(), "dpadup", "which shows its new button")
	ns.SetBind("", "up", "combat", nil)
	MOCK.combat = true
	MOCK.Pad("PAD4")
	check(not UI.QuickBind.IsOpen(), "in a fight Y opens nothing")
	contains(rings.note:GetText(), "waits for the fight", "and says why")
	MOCK.combat = false
	rings:Show()

	-- + New Ring: an empty ring of your own.
	for _ = 1, #rings.list do
		MOCK.Pad("PADDDOWN")
	end
	check(rings.list[edit.at].newRing, "down to + New Ring")
	MOCK.Pad("PAD1")
	local id = edit.id
	check(ns.IsOwnRing(id), "A makes a ring of your own")
	equal(ns.char.rings[id].name, "Ring 1", "named Ring 1")
	equal(rings.ringName:GetText(), "Ring 1", "and shows it")
	contains(rings.ringKind:GetText(), "0 of 12", "empty")

	-- A on the + spot: Items, and the pick goes in that spot.
	MOCK.Pad("PAD1")
	equal(UI.CurrentPage(), UI.RingItemsPage, "A on the + spot opens Items")
	local items = UI.CurrentPage()
	contains(items.note:GetText(), "spot 1", "Items says where the pick goes")
	equal(items.list[items.at].text, "Concentration Aura", "Spells first, in spellbook order")
	MOCK.Pad("PAD1")
	equal(UI.CurrentPage(), rings, "choosing goes back to the Rings tab")
	equal(ns.char.rings[id].slices[1].id, CONCENTRATION, "Concentration Aura is in spot 1")
	equal(#ns.rings[id].slices, 1, "the ring is made again with it")
	contains(rings.note:GetText(), "spot 1", "and says so")

	-- Items' A adds to the first free spot; a ticked one comes out.
	UI.ShowPage(UI.RingItemsPage)
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	equal(ns.char.rings[id].slices[2].id, DEVOTION, "Devotion Aura went in spot 2")
	contains(items.lines[2].count:GetText(), "In Ring", "and is marked In Ring")
	MOCK.Pad("PAD1")
	equal(#ns.char.rings[id].slices, 1, "A on a ticked one takes it out")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PADDRIGHT")
	equal(items.list[1].text, "Brown Horse", "Mounts: only the collected one")
	MOCK.Pad("PAD1")
	equal(ns.char.rings[id].slices[3].kind, "spell", "a mount goes in as its spell")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PADDRIGHT")
	equal(items.list[1].text, "Ethereal Portal", "Toys")
	MOCK.Pad("PAD1")
	local toy = ns.char.rings[id].slices[4]
	equal(toy.kind .. " " .. toy.id, "toy 54452", "a toy")
	equal(ns.rings[id].button:GetAttribute("*typerelease-s4"), "toy", "the ring's button uses it as a toy")
	MOCK.Pad("PADDLEFT")
	equal(items.list[1].text, ns.ActionText(ns.SPECIAL_ACTIONS[4].action), "Special actions: the shared list's own order")
	MOCK.Pad("PAD1")
	contains(ns.rings[id].button:GetAttribute("*macrotext-s5") or "", "/stopattack", "a special action runs its macro")

	-- The stick picks a spot; X removes it.
	UI.ShowPage(rings)
	MOCK.Stick(0, 1)
	rings.frame:GetScript("OnUpdate")(rings.frame, 0.02)
	equal(edit.spot, 1, "stick up: spot 1")
	MOCK.Stick(0.25, 0.05)
	rings.frame:GetScript("OnUpdate")(rings.frame, 0.02)
	equal(edit.spot, 2, "a small push picks by direction alone: no distance needed")
	MOCK.Stick(0.05, 0.1)
	rings.frame:GetScript("OnUpdate")(rings.frame, 0.02)
	equal(edit.spot, 2, "a stick at rest picks nothing new")
	MOCK.Stick(0, 1)
	rings.frame:GetScript("OnUpdate")(rings.frame, 0.02)
	-- The aim stick doesn't turn the camera while the page shows; the other still walks.
	check(rings.frame.gamePadStick, "the page takes stick input")
	MOCK.PadStick("Right", 0, 1)
	equal(rings.frame.propagate, false, "the aim stick stays with the page: the camera doesn't turn")
	MOCK.PadStick("Camera", 0, 1)
	equal(rings.frame.propagate, false, "by its job's name too")
	MOCK.PadStick("Left", 0, 1)
	equal(rings.frame.propagate, true, "the other stick still walks")
	MOCK.Stick(0.87, 0.5)
	rings.frame:GetScript("OnUpdate")(rings.frame, 0.02)
	equal(edit.spot, 2, "stick up and right: spot 2 of 6 (five and the + spot)")
	MOCK.Stick(0, 0)
	equal(rings.drawing.name:GetText(), "Devotion Aura", "the middle names it")
	-- It looks the way Interface › Rings look makes rings look.
	local lit = rings.drawing.slots[2]
	check(lit:GetWidth() > rings.drawing.slots[1]:GetWidth(), "the picked spot is bigger")
	ns.db.ringLook.back, ns.db.ringLook.highlight = 0.3, "lit"
	UI.ShowPage(rings)
	rings.frame:GetScript("OnUpdate")(rings.frame, 0.02)
	near(rings.drawing.wheel.fill:GetAlpha(), 0.3, 0.001, "Rings look's Background sets the wheel's darkness")
	check(rings.drawing.wheel.slice:IsShown(), "and the pick's slice is lit")
	equal(lit:GetWidth(), rings.drawing.slots[1]:GetWidth(), "Highlight Lit Edge: the pick isn't bigger")
	equal(lit.border.atlas, "gamepad-actionbar-circleslot-border-selected", "but its edge is lit")
	ns.db.ringLook.back, ns.db.ringLook.highlight = 0.85, "both"
	MOCK.Pad("PAD3")
	equal(#ns.char.rings[id].slices, 4, "X removes it")
	equal(ns.char.rings[id].slices[2].kind, "spell", "the next one moves up")

	-- A full ring says so.
	for n = 1, 12 do
		ns.char.rings[id].slices[n] = { kind = "item", id = 1000 + n }
	end
	ns.RebuildRings("test")
	UI.ShowPage(UI.RingItemsPage)
	items.kind, items.at, items.top = 1, 1, 1
	items:Show()
	MOCK.Pad("PAD1")
	contains(items.note:GetText(), "full", "a full ring says so")
	equal(#ns.char.rings[id].slices, 12, "and takes nothing")
	ns.ClearRing(id)

	-- Options: Key Binding waits for a button (LT held picks the layer).
	UI.ShowPage(UI.RingOptionsPage)
	local options = UI.CurrentPage()
	local ringIndex, ringRow = RowOf(options, "Ring")
	equal(ringRow.get(), id, "Options are for the ring picked")
	local bindIndex = RowOf(options, "Key Binding")
	UI.Select(options, bindIndex)
	MOCK.Pad("PAD1")
	contains(options.about:GetText(), "Press the button", "A waits for a button")
	MOCK.Triggers(true, false)
	MOCK.Pad("PADDDOWN")
	MOCK.Triggers(false, false)
	local bind = ns.GetBind("LT", "down")
	equal(bind and bind.combat and bind.combat.name, id, "LT + D-pad down opens the ring")
	contains(ns.WhereBound({ kind = "ring", name = id }), "{lt} + {down}", "Key Binding shows it")

	-- Pick With and Remember Last Pick, per ring, reach the press snippet.
	local stickIndex = RowOf(options, "Pick With")
	UI.Select(options, stickIndex)
	MOCK.Pad("PADDRIGHT")
	equal(ns.char.ringOptions[id].stick, "Right", "Pick With: Right Stick for this ring")
	MOCK.Pad("PADDRIGHT")
	equal(ns.char.ringOptions[id].stick, "Left", "Left Stick")
	equal(ns.rings[id].button:GetAttribute("padline-stick"), 1, "the ring's button aims with stick 1")
	MOCK.Pad("PAD4")
	equal(ns.char.ringOptions[id], nil, "Y: back to Every Ring's")
	local rememberIndex = RowOf(options, "Remember Last Pick")
	UI.Select(options, rememberIndex)
	MOCK.Pad("PADDRIGHT")
	equal(ns.rings[id].button:GetAttribute("padline-remember"), "on", "Remember Last Pick: On for this ring")

	-- The ring on its button: remember picks the last spot when let go in the middle.
	ns.char.rings[id].slices = { { kind = "spell", id = DEVOTION, name = "Devotion Aura" },
		{ kind = "spell", id = RETRIBUTION, name = "Retribution Aura" } }
	ns.RebuildRings("test")
	UI.window:Hide()
	MOCK.fired = {}
	MOCK.Triggers(true, false)
	MOCK.Press("PADDDOWN")
	MOCK.Stick(0, -1)
	MOCK.Press("PADDDOWN", true)
	equal(MOCK.fired[#MOCK.fired], "spell:Retribution Aura", "down: Retribution Aura")
	MOCK.fired = {}
	MOCK.Press("PADDDOWN")
	MOCK.Stick(0, 0)
	MOCK.Press("PADDDOWN", true)
	equal(MOCK.fired[#MOCK.fired], "spell:Retribution Aura", "the middle: the last pick again (this ring remembers)")
	MOCK.Triggers(false, false)

	-- Rename, Clear All (A twice), Delete Ring (A twice, and off its button).
	UI.Open("Rings", "Options")
	local _, renameRow = RowOf(options, "Rename")
	renameRow.open()
	local box = UI.TextBox()
	box.edit:SetText("Utility")
	box.done(box.edit:GetText())
	box:Hide()
	equal(ns.char.rings[id].name, "Utility", "Rename")
	equal(ns.rings[id].name, "Utility", "the ring takes the name")
	local clearIndex = RowOf(options, "Clear All")
	UI.Select(options, clearIndex)
	MOCK.Pad("PAD1")
	equal(#ns.char.rings[id].slices, 2, "Clear All: the first A only asks")
	MOCK.Pad("PAD1")
	equal(#ns.char.rings[id].slices, 0, "the second A clears it")
	local deleteIndex = RowOf(options, "Delete Ring")
	UI.Select(options, deleteIndex)
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	check(ns.IsOwnRing(id), "moving away cancels the first A")
	MOCK.Pad("PAD1")
	check(not ns.IsOwnRing(id), "A twice deletes the ring")
	check(ns.rings[id] == nil, "it's gone from the rings")
	equal(ns.GetBind("LT", "down"), nil, "and off its button")
	UI.window:Hide()

	-- Every tab passes the layout check with a ring of yours picked.
	local mine = ns.NewRing()
	for n = 1, 7 do
		ns.SetRingSlice(mine, n, { kind = "item", id = 2000 + n })
	end
	edit.id = mine
	ns.db.welcomed = true
	for _, size in ipairs(SIZES) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.Open("Rings", "Rings")
		UI.FitToScreen()
		for _, page in ipairs({ UI.RingsPage, UI.RingItemsPage, UI.RingOptionsPage }) do
			UI.ShowPage(page)
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("%s at %dx%d: %s"):format(page.tab, size[1], size[2], problem.text))
			end
		end
	end
	UI.window:Hide()

	-- A shared profile text can't carry code in a ring.
	local text = ns.ProfileText({ binds = {}, rings = { own9 = { name = "Bad", slices = {
		{ kind = "chat", name = "Hi", text = "/padline say Hi" },
		{ kind = "chat", name = "Bad", text = "/run DeleteCursorItem()" },
		{ kind = "chat", name = "Bad2", text = "/wave\n/run print(1)" },
		{ kind = "macro", name = "Mine", text = "/run print(2)" },
		{ kind = "nope", id = 1 },
	} } } })
	local back = ns.ReadProfileText(text)
	local slices = back.rings.own9.slices
	equal(#slices, 2, "only the say line and the macro by name are kept")
	equal(slices[1].text, "/padline say Hi", "Padline's own say line stays")
	equal(slices[2].text, nil, "a macro slice keeps only its name")
	C_MountJournal, C_ToyBox, PlayerHasToy = nil, nil, nil
end
