-- My Account rings and the Rings tab's cards (the AccountRings board, agreed 11 Dec; the author's YES
-- 9:18 AM CT to rings every character shares). The + card under My Account makes a ring kept in
-- FamiliarPadDB, so every character has it; binds stay each character's own. More (Square) on a card
-- of your own: Rename, Move to, Copy to, Delete Ring, in the one choice list; on a game ring:
-- Copy to this character or My Account. Move takes this character's binds with it; Delete takes
-- the ring off its buttons. A slice this character can't use is greyed with "Not known", never
-- dropped. A group's bar folds. Many rings scroll with "Rows a to b of n", the focus always in
-- view, and every size passes the layout check.

local DEVOTION, RETRIBUTION, FROST = 10290, 7294, 116

function BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "PALADIN"
	MOCK.spells[DEVOTION] = { "Devotion Aura", 135893 }
	MOCK.spells[RETRIBUTION] = { "Retribution Aura", 135873 }
	MOCK.spells[FROST] = { "Frostbolt", 135846 }
	MOCK.spellbook = { { "Holy", 135920, { DEVOTION } }, { "Retribution", 135873, { RETRIBUTION } } }
end

local SIZES = MOCK.SCREENS

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	MOCK.unitNames.player = "Testpal"
	local edit = UI.RingEdit
	UI.Open("Rings", "Rings")
	local cards = UI.CurrentPage()
	equal(cards, UI.RingCardsPage, "the Rings tab is the cards")
	local function Legend()
		local shown = {}
		for _, text in ipairs(UI.window.hintTexts) do
			if text:IsShown() then
				table.insert(shown, text:GetText())
			end
		end
		return table.concat(shown, " | ")
	end
	local function Lit()
		for _, card in ipairs(cards.cards) do
			if card:IsShown() and card.edge:IsShown() then
				return card
			end
		end
	end
	local function Go(key)
		-- (Left to the first card, then Right card to card until the one wanted.)
		for _ = 1, 40 do
			MOCK.Pad("PADDLEFT")
		end
		for _ = 1, 40 do
			if cards:FocusKey() == key then
				return true
			end
			MOCK.Pad("PADDRIGHT")
		end
		return cards:FocusKey() == key
	end
	local function Group(name)
		for _, group in ipairs(UI.RingCardGroups()) do
			if group.group == name then
				local ids = {}
				for _, entry in ipairs(group.entries) do
					table.insert(ids, entry.id or "+")
				end
				return table.concat(ids, ",")
			end
		end
	end

	-- The + card under My Account: an empty ring every character has, straight into the editor.
	check(Go("plus:account"), "Right reaches My Account's + card")
	contains(cards.where:GetText(), "every character on this account", "About says who gets it")
	MOCK.Pad("PAD1")
	local acct = edit.id
	equal(acct, "acct1", "Cross makes My Account's first ring")
	equal(UI.CurrentPage(), UI.RingsPage, "and opens it in the editor")
	check(FamiliarPadDB.accountRings.acct1 ~= nil, "kept in FamiliarPadDB, which every character reads")
	check(ns.char.rings.acct1 == nil, "not in this character's file")
	contains(UI.RingsPage.ringKind:GetText(), "My Account ring", "the editor says whose it is")

	-- A slice this character can't use: greyed, "Not known" in the middle, never dropped.
	ns.SetRingSlice(acct, 1, { kind = "spell", id = DEVOTION, name = "Devotion Aura" })
	ns.SetRingSlice(acct, 2, { kind = "spell", id = FROST, name = "Frostbolt" })
	UI.RingsPage:Show()
	local drawing = UI.RingsPage.drawing
	check(not drawing.slots[1].icon:IsDesaturated(), "a spell this paladin knows is in colour")
	check(drawing.slots[2].icon:IsDesaturated(), "Frostbolt, a mage's, is greyed")
	near(drawing.slots[2].icon:GetAlpha(), 0.5, 0.01, "and dimmed")
	edit.spot = 2
	UI.RingsPage:Show()
	contains(drawing.name:GetText(), "Not known", "the middle says Not known on it")
	equal(#ns.rings[acct].slices, 2, "and it stays in the ring")
	MOCK.Pad("PAD2")
	equal(UI.CurrentPage(), cards, "Circle: back to the cards")
	equal(Group("account"), "acct1,+", "the ring is under My Account, before its + card")
	local lit = Lit()
	equal(lit.name:GetText(), "Ring 1", "on its card: its name")
	equal(lit.count:GetText(), "2 Items", "how many it holds")
	equal(lit.bind:GetText(), "Not Bound", "and Not Bound")
	near(lit.bind:GetTextColor(), UI.COLOR.muted[1], 0.001, "muted")

	-- Bind it here, then More › Move to Testpal: the bind goes with it.
	ns.SetBind("LT", "up", "combat", { kind = "ring", name = acct })
	cards:Show()
	contains(Lit().bind:GetText(), "trigger-lt", "bound: its card shows the buttons")
	contains(Legend(), " More", "Square says More")
	MOCK.Pad("PAD3")
	check(UI.ChoiceListShown(), "Square opens More in the one choice list")
	local choices = {}
	for index = 1, 4 do
		local choice = UI.ChoiceListAt()
		table.insert(choices, choice and choice[2] or "?")
		MOCK.Pad("PADDDOWN")
	end
	equal(table.concat(choices, ","), "Rename,Move to Testpal,Copy to Testpal,Delete Ring", "More on a My Account ring")
	contains(Legend(), " Cancel", "Circle is Cancel there")
	MOCK.Pad("PAD2")
	check(not UI.ChoiceListShown(), "Circle closes it")
	equal(ns.OwnRing(acct) and "kept", "kept", "and nothing changed")
	contains(Legend(), " More", "the cards' prompt line is back")
	MOCK.combat = true
	MOCK.Pad("PAD3")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	MOCK.combat = false
	check(ns.OwnRing(acct) ~= nil, "in a fight, Move waits")
	contains(cards.result.text:GetText(), "after the fight", "and says so")
	MOCK.Pad("PAD3")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	check(FamiliarPadDB.accountRings.acct1 == nil, "Move to Testpal: gone from My Account")
	local mine = edit.id
	check(ns.char.rings[mine] ~= nil and not ns.IsAccountRing(mine), "and this character's own now")
	equal(#ns.char.rings[mine].slices, 2, "with its slices")
	local bind = ns.GetBind("LT", "up")
	equal(bind and bind.combat and bind.combat.name, mine, "the bind went with it")
	contains(cards.result.text:GetText(), "moved to Testpal", "the result line says so")
	equal(cards:FocusKey(), mine, "the focus follows it")
	equal(Group("account"), "+", "My Account has only its + card again")

	-- More › Copy to My Account: a copy, the first one stays where it was.
	MOCK.Pad("PAD3")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	equal(UI.ChoiceListAt()[2], "Copy to My Account", "on this character's ring, Copy to My Account")
	MOCK.Pad("PAD1")
	local copy = edit.id
	check(ns.IsAccountRing(copy), "the copy is in My Account")
	equal(FamiliarPadDB.accountRings[copy].name, "Ring 1", "with the same name")
	check(ns.char.rings[mine] ~= nil, "the first one stays")
	bind = ns.GetBind("LT", "up")
	equal(bind and bind.combat and bind.combat.name, mine, "and keeps its bind")
	FamiliarPadDB.accountRings[copy].slices[1] = nil
	equal(#ns.char.rings[mine].slices, 2, "a copy, not the same table")

	-- More › Rename, on FamiliarPad's keyboard, above the window (the author, 11 Dec: the paste box was
	-- drawn behind the cards).
	check(Go(copy), "Right to the copy")
	MOCK.Pad("PAD3")
	MOCK.Pad("PAD1")
	local keys = UI.Chat.Frame()
	check(keys and keys:IsShown() and UI.Chat.State().ask, "Rename opens FamiliarPad's keyboard, asking for the name")
	check(keys.strata == "FULLSCREEN_DIALOG" and keys.raised, "above FamiliarPad's window")
	equal(UI.Chat.State().text, "Ring 1", "it starts with the name it has")
	equal(keys.askTitle:GetText(), "Rename Ring 1", "titled Rename and the ring's name")
	check(not keys.channels[1]:IsShown(), "no chat channels")
	for _ = 1, 6 do
		MOCK.Pad("PAD3") -- (Square deletes)
	end
	equal(UI.Chat.State().text, "", "Square deletes")
	UI.Chat.State().text, UI.Chat.State().cursor = "Shared", 6
	MOCK.Pad("PADFORWARD") -- (Options: Done)
	check(not keys:IsShown(), "Options: Done, the keyboard shuts")
	check(not UI.Chat.State().ask and keys.strata == "DIALOG", "and is the chat keyboard again")
	equal(FamiliarPadDB.accountRings[copy].name, "Shared", "renamed")
	equal(Lit().name:GetText(), "Shared", "its card says so")

	-- More › Delete Ring asks first in the one box, then takes it off its button.
	check(Go(mine), "Right to this character's ring")
	MOCK.Pad("PAD3")
	for _ = 1, 3 do
		MOCK.Pad("PADDDOWN")
	end
	equal(UI.ChoiceListAt()[2], "Delete Ring", "Delete Ring is last")
	MOCK.Pad("PAD1")
	check(UI.ConfirmShown(), "it asks first")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD1")
	check(ns.char.rings[mine] == nil, "deleted")
	equal(ns.GetBind("LT", "up"), nil, "and off its button")
	contains(cards.result.text:GetText(), "deleted", "the result line says so")

	-- A game ring: More copies it, to this character or My Account; it can't change.
	check(Go("auras"), "Right to the auras ring From the game")
	contains(Legend(), " More", "Square says More on a game ring too")
	MOCK.Pad("PAD3")
	choices = {}
	for _ = 1, 2 do
		table.insert(choices, UI.ChoiceListAt()[2])
		MOCK.Pad("PADDDOWN")
	end
	equal(table.concat(choices, ","), "Copy to Testpal,Copy to My Account", "More on a game ring: copies only")
	MOCK.Pad("PAD1")
	local aurasCopy = edit.id
	check(ns.char.rings[aurasCopy] ~= nil, "Copy to Testpal makes one of your own")
	equal(#ns.char.rings[aurasCopy].slices, #ns.rings.auras.slices, "with every aura")
	equal(ns.char.rings[aurasCopy].name, ns.rings.auras.name, "and its name")
	contains(Group("game"), "auras", "the game's ring stays")

	-- A bar folds its group; its count stays.
	check(Go(aurasCopy), "Right to the copy")
	for _ = 1, 10 do
		local row = cards.cardRows[cards.row]
		if row[1].bar == "char" then
			break
		end
		MOCK.Pad("PADDUP")
	end
	equal(cards.cardRows[cards.row][1].bar, "char", "Up reaches this character's bar")
	contains(Legend(), " Hide", "Cross says Hide")
	contains(cards.ringName:GetText(), "Testpal", "About: the group")
	MOCK.Pad("PAD1")
	check(cards.fold.char, "Cross folds it")
	check(not Group("char"):find("^%+") and cards.cardRows[cards.row + 1][1].bar == "account",
		"its cards are hidden: the next row is My Account's bar")
	contains(Legend(), " Show", "Cross says Show now")
	MOCK.Pad("PAD1")
	check(not cards.fold.char, "and opens it again")

	-- Many rings: the rows scroll, the focus always in view, every size passes the layout check.
	for n = 1, 14 do
		local id = ns.NewRing(("Ring of many names number %d"):format(n), n % 2 == 0)
		ns.SetRingSlice(id, 1, { kind = "spell", id = DEVOTION, name = "Devotion Aura" })
	end
	for _, size in ipairs(SIZES) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.Open("Rings", "Rings")
		UI.FitToScreen()
		UI.ShowPage(cards)
		cards.focusKey, cards.top = nil, 1
		cards:Show()
		for _ = 1, 30 do
			MOCK.Pad("PADDDOWN")
			MOCK.Flush()
			MOCK.ResolveLayout()
			local card = Lit()
			local bar = not card and cards.cardRows[cards.row][1].bar
			check(card or bar, ("%dx%d: the focus is on a shown card or bar"):format(size[1], size[2]))
			if card then
				check(card:GetBottom() >= cards.area:GetBottom() - 0.5,
					("%dx%d: the focused card is inside the view"):format(size[1], size[2]))
			end
		end
		if size[2] <= 800 then
			check(cards.rowCount:IsShown(), "1280x800: more rows than fit say Rows a to b of n")
			contains(cards.rowCount:GetText(), "Rows ", "in those words")
		end
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("cards at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		-- (More opens inside the window at every size.)
		Go("auras")
		MOCK.Pad("PAD3")
		if UI.ChoiceListShown() then
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("More at %dx%d: %s"):format(size[1], size[2], problem.text))
			end
			MOCK.Pad("PAD2")
		end
	end
	UI.window:Hide()
	MOCK.unitNames.player = nil
end
