-- The ring manager (Rings tab, Add To Ring, Options; redesign group 3, the cards 11 Dec): the
-- Rings tab is cards in groups (this character, My Account, From the game); Cross opens the
-- ring editor, Circle comes back; Triangle binds; a + card makes an empty ring of your own; A on its + spot opens Add To Ring and puts the pick there; its tabs are the
-- spellbook's own (each spec with its picture) then Items, Mounts, Macros, Special actions,
-- Toys, on L2 / R2; A adds to the first free spot or takes an In Ring one out; the stick picks a
-- spot; X removes; a full ring says so; what a press did is the result line. Options:
-- Keybindings waits for a button (Square: Unbind Key), Pick With and Remember Last Pick per
-- ring (the snippet reads them), Rename, Clear All and Delete Ring ask in the one box (focus on
-- Cancel, B and a fight cancel) and Delete takes it off its button.
-- FamiliarPad's own rings can't change. Every tab passes the layout check. A shared profile text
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
	MOCK.unitNames.player = "Testpal"
	UI.Open("Rings", "Rings")
	local cards = UI.CurrentPage()
	equal(cards, UI.RingCardsPage, "the Rings tab opens on the cards")
	local rings = UI.RingsPage

	-- The cards, in groups as ConsolePort: this character by name, My Account, From the game.
	local texts = {}
	for _, row in ipairs(cards.cardRows) do
		for _, item in ipairs(row) do
			table.insert(texts, item.bar and ("[" .. item.name .. "]") or item.plus and "+" or item.id)
		end
	end
	local joined = table.concat(texts, ",")
	contains(joined, "[Testpal],quickchat,+,[My Account],+,[From the game],auras",
		"the groups (Quick Chat is this character's own), each you can add to ending in a + card")
	check(not joined:find("demons"), "an empty ring of another class isn't shown")
	local function Lit()
		for _, card in ipairs(cards.cards) do
			if card:IsShown() and card.edge:IsShown() then
				return card
			end
		end
	end
	-- The first ring has the focus; its card says what it is.
	equal(edit.id, "quickchat", "the first ring has the focus")
	contains(cards.ringKind:GetText(), "Testpal's ring", "About: this character's ring")
	-- Right steps card to card, over the + cards, into the next group.
	MOCK.Pad("PADDRIGHT")
	equal(cards:FocusKey(), "plus:char", "Right: this character's + card")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PADDRIGHT")
	equal(edit.id, "auras", "Right twice more: the first ring From the game")
	local lit = Lit()
	check(lit, "one card wears the focus look")
	equal(lit.name:GetText(), ns.rings.auras.name, "its name, in gold")
	equal(lit.count:GetText(), ("%d Items"):format(#ns.rings.auras.slices), "how many it holds")
	contains(lit.bind:GetText(), "trigger-lt", "its button here, as pictures")
	check(lit.pic:IsShown(), "with its round picture")
	contains(cards.ringKind:GetText(), "From the game", "About says where it comes from")

	-- Cross opens the ring editor; FamiliarPad's ring can't change there; Circle comes back.
	MOCK.Pad("PAD1")
	equal(UI.CurrentPage(), rings, "Cross opens the ring editor")
	equal(edit.id, "auras", "on that ring")
	MOCK.Pad("PAD1")
	equal(UI.CurrentPage(), rings, "A on FamiliarPad's ring stays in the editor")
	contains(rings.note:GetText(), "FamiliarPad fills this ring", "and says why")
	MOCK.Pad("PAD2")
	equal(UI.CurrentPage(), cards, "Circle goes back to the cards")
	equal(edit.id, "auras", "on the same card")

	-- Bind from the cards (the author, 9 Dec): Triangle takes the ring into Quick Bind, in hand; the
	-- button pressed there opens it, and the cards come back.
	local function Legend()
		local shown = {}
		for _, text in ipairs(UI.window.hintTexts) do
			if text:IsShown() then
				table.insert(shown, text:GetText())
			end
		end
		return table.concat(shown, " | ")
	end
	contains(Legend(), " Bind", "a ring card: Triangle is Bind, and the legend says so")
	contains(Legend(), " More", "Square is More")
	MOCK.Pad("PAD4")
	check(UI.QuickBind.IsOpen(), "Triangle opens Quick Bind")
	local hand = UI.QuickBind.State().carry
	check(hand and hand.action.kind == "ring" and hand.action.name == "auras", "with the ring in hand")
	MOCK.Pad("PADDUP")
	local bound = ns.GetBind("", "up")
	check(bound and bound.combat and bound.combat.kind == "ring" and bound.combat.name == "auras", "the button pressed there opens the ring")
	check(not UI.QuickBind.IsOpen(), "and Quick Bind closes")
	equal(UI.CurrentPage(), cards, "back on the cards")
	equal(edit.id, "auras", "on the same ring")
	contains(Lit().bind:GetText(), "dpadup", "its card shows its new button")
	contains(cards.binding:GetText(), "dpadup", "and so does About")
	ns.SetBind("", "up", "combat", nil)
	MOCK.combat = true
	MOCK.Pad("PAD4")
	check(not UI.QuickBind.IsOpen(), "in a fight Triangle opens nothing")
	contains(cards.result.text:GetText(), "waits for the fight", "and says why, as the result line")
	MOCK.combat = false
	cards:Show()

	-- A + card: an empty ring of this character's own, straight into the editor.
	MOCK.Pad("PADDLEFT")
	equal(cards:FocusKey(), "plus:account", "Left from the first game ring: My Account's + card")
	contains(Legend(), "New Ring", "Cross says New Ring")
	MOCK.Pad("PADDLEFT")
	equal(cards:FocusKey(), "plus:char", "Left again: this character's + card")
	MOCK.Pad("PAD1")
	local id = edit.id
	equal(UI.CurrentPage(), rings, "Cross makes the ring and opens it")
	check(ns.IsOwnRing(id) and not ns.IsAccountRing(id), "a ring of this character's own")
	equal(ns.char.rings[id].name, "Ring 1", "named Ring 1")
	contains(Legend(), " Spot", "the editor's D-pad steps the spots")
	equal(rings.ringName:GetText(), "Ring 1", "and shows it")
	contains(rings.ringKind:GetText(), "0 of 12", "empty")

	-- A on the + spot: Add To Ring, and the pick goes in that spot.
	MOCK.Pad("PAD1")
	equal(UI.CurrentPage(), UI.RingItemsPage, "A on the + spot opens Add To Ring")
	local items = UI.CurrentPage()
	contains(items.note:GetText(), "spot 1", "it says where the pick goes")
	contains(items.ringName:GetText(), "Adding to Ring 1", "and which ring, in sentence case")
	-- The spellbook's own tabs (the author, 10 Dec): one row on L2 / R2, each spec with its picture.
	local names = {}
	for index, tab in ipairs(items.tabList) do
		names[index] = tab.name
	end
	equal(table.concat(names, ","), "Holy,Retribution,Items,Mounts,Macros,Special actions,Toys",
		"tabs: each spellbook tab, then Items, Mounts, Macros, Special actions, Toys")
	equal(items.strip.buttons[1].icon.texture, 135920, "the Holy tab shows the spellbook's Holy picture")
	equal(items.strip.buttons[1].label:GetText(), "Holy", "and its name")
	for _, entry in ipairs(items.list) do
		check(not entry.header, "no spec headings in the list")
	end
	equal(items.list[items.at].text, "Concentration Aura", "Holy first, in spellbook order")
	MOCK.Pad("PAD1")
	equal(UI.CurrentPage(), rings, "choosing goes back to the Rings tab")
	equal(ns.char.rings[id].slices[1].id, CONCENTRATION, "Concentration Aura is in spot 1")
	equal(#ns.rings[id].slices, 1, "the ring is made again with it")
	contains(rings.result.text:GetText(), "spot 1", "and says so, as the result line")

	-- Add To Ring's A adds to the first free spot; an In Ring one comes out.
	UI.ShowPage(UI.RingItemsPage)
	items.tabIndex, items.at, items.top = 1, 1, 1
	items:Show()
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	equal(ns.char.rings[id].slices[2].id, DEVOTION, "Devotion Aura went in spot 2")
	contains(items.lines[2].count:GetText(), "In Ring", "and is marked In Ring")
	MOCK.Pad("PAD1")
	equal(#ns.char.rings[id].slices, 1, "A on a ticked one takes it out")
	MOCK.Pad("PAD1")
	for _ = 1, 3 do
		MOCK.Pad("PADRTRIGGER")
	end
	equal(items.tabList[items.tabIndex].name, "Mounts", "R2 steps the tabs: Mounts")
	equal(UI.CurrentPage(), items, "and stays on Add To Ring (L2 / R2 are its tabs here)")
	equal(items.list[1].text, "Brown Horse", "Mounts: only the collected one")
	MOCK.Pad("PAD1")
	equal(ns.char.rings[id].slices[3].kind, "spell", "a mount goes in as its spell")
	for _ = 1, 3 do
		MOCK.Pad("PADRTRIGGER")
	end
	equal(items.list[1].text, "Ethereal Portal", "Toys")
	MOCK.Pad("PAD1")
	local toy = ns.char.rings[id].slices[4]
	equal(toy.kind .. " " .. toy.id, "toy 54452", "a toy")
	equal(ns.rings[id].button:GetAttribute("*typerelease-s4"), "toy", "the ring's button uses it as a toy")
	MOCK.Pad("PADLTRIGGER")
	equal(items.list[1].text, ns.ActionText(ns.SPECIAL_ACTIONS[5].action), "Special actions: the shared list's own order")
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
	-- (The one stick hold every ring uses: Core/StickHold.lua, test_stickhold.lua.)
	MOCK.StickFrame({ 0, 1 }, { 0, 1 }) -- (sticks held: a frame to settle, then the one measured)
	local moved, turned = MOCK.stickGame.Movement, (MOCK.stickGame.Camera + MOCK.stickGame.Right)
	MOCK.StickFrame({ 0, 1 }, { 0, 1 })
	equal((MOCK.stickGame.Camera + MOCK.stickGame.Right), turned, "the aim stick stays with the page: the camera doesn't turn")
	equal(MOCK.stickGame.Movement, moved + 1, "the other stick still walks")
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
	contains(rings.result.text:GetText(), "Devotion Aura came out of spot 2", "and the result line names what went")
	contains(Legend(), " Spot", "the prompt line says the D-pad steps the spots")
	-- From a spot, one already in the ring says Move Here, and moves.
	local moving = ns.char.rings[id].slices[2] -- (the mount)
	edit.spot = 1
	UI.AddToRing(1)
	items.tabIndex, items.at, items.top = 1, 1, 1
	for index, tab in ipairs(items.tabList) do
		if tab.name == "Mounts" then items.tabIndex = index end
	end
	items:Show()
	equal(items.list[1].text, "Brown Horse", "on Mounts")
	contains(Legend(), "Move Here", "a mount already in the ring: Cross says Move Here")
	MOCK.Pad("PAD1")
	equal(ns.char.rings[id].slices[1].id, moving.id, "it moved to spot 1")
	contains(rings.result.text:GetText(), "moved from spot", "and the result line says so")
	equal(#ns.char.rings[id].slices, 4, "nothing doubled")
	equal(ns.char.rings[id].slices[2].kind, "spell", "the next one moves up")

	-- A full ring says so.
	for n = 1, 12 do
		ns.char.rings[id].slices[n] = { kind = "item", id = 1000 + n }
	end
	ns.RebuildRings("test")
	UI.ShowPage(UI.RingItemsPage)
	items.tabIndex, items.at, items.top = 1, 1, 1
	items:Show()
	MOCK.Pad("PAD1")
	contains(items.result.text:GetText(), "full", "a full ring says so")
	equal(#ns.char.rings[id].slices, 12, "and takes nothing")
	ns.ClearRing(id)

	-- Options: Keybindings waits for a button (LT held picks the set).
	UI.ShowPage(UI.RingOptionsPage)
	local options = UI.CurrentPage()
	local ringIndex, ringRow = RowOf(options, "Ring")
	equal(ringRow.get(), id, "Options are for the ring picked")
	local bindIndex = RowOf(options, "Keybindings")
	UI.Select(options, bindIndex)
	contains(Legend(), UI.UNBIND, "Square on Keybindings says Unbind, the same word as Binds (the shared prompt line)")
	contains(Legend(), " Set", "and Cross says Set")
	MOCK.Pad("PAD1")
	contains(options.about:GetText(), "Press the button", "A waits for a button")
	MOCK.Triggers(true, false)
	MOCK.Pad("PADDDOWN")
	MOCK.Triggers(false, false)
	local bind = ns.GetBind("LT", "down")
	equal(bind and bind.combat and bind.combat.name, id, "LT + D-pad down opens the ring")
	contains(ns.WhereBound({ kind = "ring", name = id }), "{lt} + {down}", "Keybindings shows it")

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

	-- Rename, Clear All and Delete Ring (they ask in the one box, focus on Cancel).
	UI.Open("Rings", "Options")
	local _, renameRow = RowOf(options, "Rename")
	renameRow.open()
	check(UI.Chat.State().ask, "Rename asks on FamiliarPad's keyboard")
	MOCK.Pad("PAD2")
	check(not UI.Chat.Frame():IsShown() and ns.char.rings[id].name ~= "Utility", "Circle leaves it unchanged")
	renameRow.open()
	UI.Chat.State().text, UI.Chat.State().cursor = "Utility", 7
	MOCK.Pad("PADFORWARD")
	equal(ns.char.rings[id].name, "Utility", "Rename")
	equal(ns.rings[id].name, "Utility", "the ring takes the name")
	local clearIndex = RowOf(options, "Clear All")
	UI.Select(options, clearIndex)
	MOCK.Pad("PAD1")
	check(UI.ConfirmShown(), "Clear All asks first, in the box")
	equal(#ns.char.rings[id].slices, 2, "and nothing went yet")
	contains(Legend(), " Cancel", "the prompt line says Circle is Cancel")
	MOCK.Pad("PAD1")
	check(not UI.ConfirmShown(), "A on the first button (Cancel, with the focus) closes it")
	equal(#ns.char.rings[id].slices, 2, "and keeps every item")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD1")
	equal(#ns.char.rings[id].slices, 0, "Right to Clear All, A: it clears")
	contains(options.result.text:GetText(), "Clear All", "and the result line says so")
	local deleteIndex = RowOf(options, "Delete Ring")
	UI.Select(options, deleteIndex)
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD2")
	check(not UI.ConfirmShown() and ns.IsOwnRing(id), "B cancels, even with Delete Ring lit")
	equal(UI.CurrentPage(), options, "and stays on Options")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDRIGHT")
	MOCK.combat = true
	MOCK.Fire("PLAYER_REGEN_DISABLED")
	MOCK.combat = false
	check(not UI.ConfirmShown() and ns.IsOwnRing(id), "a fight starting cancels it (the window closes)")
	UI.Open("Rings", "Options")
	UI.Select(options, deleteIndex)
	MOCK.Pad("PAD1")
	contains(UI.ConfirmShown() and "yes" or "", "yes", "asked again")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD1")
	check(not ns.IsOwnRing(id), "Right to Delete Ring, A: it deletes the ring")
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
		for _, page in ipairs({ UI.RingCardsPage, UI.RingsPage, UI.RingItemsPage, UI.RingOptionsPage }) do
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
		{ kind = "chat", name = "Hi", text = "/fpad say Hi" },
		{ kind = "chat", name = "Bad", text = "/run DeleteCursorItem()" },
		{ kind = "chat", name = "Bad2", text = "/wave\n/run print(1)" },
		{ kind = "macro", name = "Mine", text = "/run print(2)" },
		{ kind = "nope", id = 1 },
	} } } })
	local back = ns.ReadProfileText(text)
	local slices = back.rings.own9.slices
	equal(#slices, 2, "only the say line and the macro by name are kept")
	equal(slices[1].text, "/fpad say Hi", "FamiliarPad's own say line stays")
	equal(slices[2].text, nil, "a macro slice keeps only its name")
	C_MountJournal, C_ToyBox, PlayerHasToy = nil, nil, nil
	MOCK.unitNames.player = nil
end
