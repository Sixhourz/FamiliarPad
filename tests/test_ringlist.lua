-- Which rings the lists offer (ns.RingListed, Core/Rings.lua): the Rings page's From the game group
-- and Choose Action's Rings tab. The author, 14 Dec, on a paladin: Stance Bar, Demons, Pet Actions and
-- Healthstones showed, all empty, as noise. A ring of FamiliarPad's is offered when it holds something,
-- when it is the character's class's, when it waits to be filled (Quest Items) or when it is on a
-- button; the player's own rings always.

local function Listed(ns)
	local cards, tab = {}, {}
	for _, group in ipairs(ns.UI.RingCardGroups()) do
		for _, entry in ipairs(group.entries) do
			if entry.id then cards[entry.id] = true end
		end
	end
	for _, each in ipairs(ns.UI.ActionTabs()) do
		if each.name == "Rings" then
			for _, entry in ipairs(each.entries) do tab[entry.action.name] = true end
		end
	end
	return cards, tab
end

function Run(ns)
	MOCK.class = "PALADIN"
	MOCK.forms = { 465, 7294 }
	MOCK.petActions = {}
	ns.RebuildRings("test: paladin")
	local cards, tab = Listed(ns)
	for _, id in ipairs({ "forms", "demons", "stones", "pet" }) do
		equal(#ns.rings[id].slices, 0, id .. ": empty on a paladin")
		check(not cards[id], "a paladin's Rings page leaves out another class's empty ring: " .. id)
		check(not tab[id], "and so does Choose Action's Rings tab: " .. id)
	end
	check(cards.auras and tab.auras, "the paladin's Auras ring is offered")
	check(cards.questitems and tab.questitems, "Quest Items is offered while empty (to bind before)")

	-- On a button: offered, so it can be seen and changed.
	ns.SetBind("LT", "top", "combat", { kind = "ring", name = "demons" })
	cards, tab = Listed(ns)
	check(cards.demons and tab.demons, "an empty ring on a button is still offered")
	ns.SetBind("LT", "top", "combat", nil)

	-- The class's own: offered while empty.
	MOCK.class = "HUNTER"
	ns.RebuildRings("test: hunter")
	cards, tab = Listed(ns)
	equal(#ns.rings.pet.slices, 0, "a hunter with no pet out: Pet Actions is empty")
	check(cards.pet and tab.pet, "and still offered to a hunter, to bind before the pet comes")
	check(not cards.auras and not tab.auras, "a hunter isn't offered the paladin's Auras")
	MOCK.class = "WARLOCK"
	ns.RebuildRings("test: warlock")
	cards = Listed(ns)
	check(cards.demons and cards.stones and cards.pet, "a warlock: Demons, Healthstones and Pet Actions")
	MOCK.class = "WARRIOR"
	MOCK.forms = {}
	ns.RebuildRings("test: warrior")
	cards = Listed(ns)
	check(cards.forms, "a warrior: Stances, even before one is learned")
end
