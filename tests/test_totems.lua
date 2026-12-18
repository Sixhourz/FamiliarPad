-- Totems, for a shaman (spec "Totems", Core/Totems.lua): the Totems ring holds one totem for each
-- element, Earth, Fire, Water, Air, then Drop Next Totem; each element has a ring of every totem
-- of it known; the picks start at the defaults the shaman knows; Drop Next Totem is one /castsequence of the picks, reset after a fight or 15 seconds, and
-- only a shaman sees it. In the ring editor {bottom} on a totem makes it its element's pick, wherever
-- the stick points; a spell that isn't a totem says so and changes nothing; {left} leaves an element
-- out and a totem of it brings it back. A pick in a fight reaches the buttons after it. The editor
-- passes the layout check on the Totems ring.

local SEARING, STONESKIN, EARTHBIND, STRENGTH, WINDFURY, HEALING, MANASPRING, BOLT =
	3599, 8071, 2484, 8075, 8512, 5394, 5675, 403

function BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "SHAMAN"
	MOCK.spells[SEARING] = { "Searing Totem", 135825 }
	MOCK.spells[STONESKIN] = { "Stoneskin Totem", 136098 }
	MOCK.spells[EARTHBIND] = { "Earthbind Totem", 136102 }
	MOCK.spells[STRENGTH] = { "Strength of Earth Totem", 136023 }
	MOCK.spells[WINDFURY] = { "Windfury Totem", 136114 }
	MOCK.spells[HEALING] = { "Healing Stream Totem", 135127 }
	MOCK.spells[MANASPRING] = { "Mana Spring Totem", 136053 }
	MOCK.spells[BOLT] = { "Lightning Bolt", 136048 }
	MOCK.spellbook = { { "Elemental", 136048, { BOLT, SEARING, STONESKIN, EARTHBIND } },
		{ "Enhancement", 136051, { STRENGTH, WINDFURY } }, { "Restoration", 136052, { HEALING, MANASPRING } } }
end

local DROP = { kind = "special", name = "DROPTOTEMS" }

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true

	-- The ring: each element's default, in the totem bar's order, then Drop Next Totem.
	local ring = ns.rings.totems
	check(ring ~= nil, "a shaman has the Totems ring")
	local names = {}
	for _, slice in ipairs(ring.slices) do
		table.insert(names, ns.ActionText(slice))
	end
	equal(table.concat(names, ", "), "Strength of Earth Totem, Searing Totem, Mana Spring Totem, Windfury Totem, Drop Next Totem",
		"Earth, Fire, Water, Air (the defaults known), then Drop Next Totem")
	check(ns.RingListed("totems"), "listed for a shaman")
	equal(ns.TotemDropMacro(), "/castsequence reset=combat/15 Strength of Earth Totem, Searing Totem, Mana Spring Totem, Windfury Totem",
		"Drop Next Totem: one totem a press, in the ring's order, again after a fight or 15 seconds")
	equal(ns.SliceAttributes(DROP).macrotext, ns.TotemDropMacro(), "in the ring, Drop Next Totem runs the same text")

	-- A ring for each element: every totem of it known, listed for a shaman.
	local function Names(id)
		local list = {}
		for _, slice in ipairs(ns.rings[id].slices) do
			table.insert(list, ns.ActionText(slice))
		end
		return table.concat(list, ", ")
	end
	equal(Names("totemsearth"), "Strength of Earth Totem, Stoneskin Totem, Earthbind Totem", "Earth Totems: every Earth totem known")
	equal(Names("totemsfire"), "Searing Totem", "Fire Totems")
	equal(Names("totemswater"), "Mana Spring Totem, Healing Stream Totem", "Water Totems")
	equal(Names("totemsair"), "Windfury Totem", "Air Totems")
	equal(ns.rings.totemsearth.name, "Earth Totems", "named for its element")
	check(ns.RingListed("totemsair"), "listed for a shaman")

	-- Drop Next Totem is a shaman's special action only.
	local function Offered()
		for _, entry in ipairs(ns.SpecialActions()) do
			if ns.SameAction(entry.action, DROP) then
				return entry
			end
		end
	end
	local entry = Offered()
	check(entry ~= nil and entry.which == "combat", "Special actions offer Drop Next Totem to a shaman, In Combat")
	MOCK.class = "PALADIN"
	check(Offered() == nil, "not to a paladin")
	MOCK.class = "SHAMAN"

	-- On a button: the press runs the drop.
	ns.SetBind("", "dleft", "combat", DROP)
	MOCK.fired = {}
	MOCK.Press("PADDLEFT")
	MOCK.Press("PADDLEFT", true)
	equal(MOCK.fired[1], "macro:" .. ns.TotemDropMacro(), "the button drops the next totem")

	-- The ring editor: the Totems ring's list is there, named for picking.
	UI.Open("Rings", "Rings")
	local edit, rings = UI.RingEdit, UI.RingsPage
	UI.EditRing("totems", 2)
	equal(UI.CurrentPage(), rings, "the editor opens on the Totems ring")
	equal(rings.listHead:GetText(), "Pick Totems", "its list says what it is for")
	check(rings.items.frame:IsShown(), "the list shows, as on your own ring")
	local function Light(text)
		for tab = 1, #rings.tabList do
			rings.tabIndex, rings.at, rings.top = tab, 1, 1
			rings:Show()
			for at, row in ipairs(rings.list) do
				if row.text == text then
					rings.at = at
					rings:Show()
					return row
				end
			end
		end
		error("no row " .. text)
	end

	-- A spell that isn't a totem: said, nothing changes.
	Light("Lightning Bolt")
	equal(rings.put:GetText(), "Only totems go in this ring.", "Lightning Bolt: only totems")
	MOCK.Pad("PAD1")
	equal(ns.char.totemPicks.EARTH, nil, "nothing picked")

	-- Stoneskin, with the stick on the Fire spot: it goes to Earth, its own element.
	Light("Stoneskin Totem")
	contains(rings.put:GetText(), "makes Stoneskin Totem your Earth totem.", "the line says what {bottom} does")
	MOCK.Pad("PAD1")
	equal(ns.char.totemPicks.EARTH, "Stoneskin Totem", "Stoneskin is the Earth pick")
	equal(ns.ActionText(ns.rings.totems.slices[1]), "Stoneskin Totem", "the ring's Earth spot holds it")
	equal(ns.ActionText(ns.rings.totems.slices[2]), "Searing Totem", "Fire is untouched")
	contains(rings.result.text:GetText(), "Stoneskin Totem is your Earth totem.", "the result line says so")
	Light("Stoneskin Totem")
	equal(rings.put:GetText(), "Stoneskin Totem is your Earth totem.", "lit again: it is the pick already")
	MOCK.fired = {}
	MOCK.Press("PADDLEFT")
	MOCK.Press("PADDLEFT", true)
	equal(MOCK.fired[1], "macro:/castsequence reset=combat/15 Stoneskin Totem, Searing Totem, Mana Spring Totem, Windfury Totem",
		"the button's drop follows the pick")

	-- Leave Out: the stick on Air, {left}; a totem of it brings Air back.
	edit.spot = 4
	rings:Show()
	local hinted = false
	for _, hint in ipairs(rings.hints) do
		hinted = hinted or (hint[1] == "left" and hint[2] == "Leave Out")
	end
	check(hinted, "{left} Leave Out on an element's spot")
	MOCK.Pad("PAD3")
	equal(ns.char.totemPicks.AIR, false, "Air left out")
	equal(#ns.rings.totems.slices, 4, "three totems and the drop")
	equal(ns.TotemDropMacro(), "/castsequence reset=combat/15 Stoneskin Totem, Searing Totem, Mana Spring Totem", "the drop skips Air")
	Light("Windfury Totem")
	MOCK.Pad("PAD1")
	equal(ns.char.totemPicks.AIR, "Windfury Totem", "a totem of it brings Air back")
	equal(#ns.rings.totems.slices, 5, "four totems and the drop again")

	-- In a fight: the pick is saved at once, the buttons and the ring after the fight.
	MOCK.combat = true
	Light("Healing Stream Totem")
	MOCK.Pad("PAD1")
	equal(ns.char.totemPicks.WATER, "Healing Stream Totem", "saved at once")
	MOCK.fired = {}
	MOCK.Press("PADDLEFT")
	MOCK.Press("PADDLEFT", true)
	equal(MOCK.fired[1], "macro:/castsequence reset=combat/15 Stoneskin Totem, Searing Totem, Mana Spring Totem, Windfury Totem",
		"in the fight the button keeps the drop it had")
	MOCK.combat = false
	MOCK.Fire("PLAYER_REGEN_ENABLED")
	MOCK.Flush()
	MOCK.fired = {}
	MOCK.Press("PADDLEFT")
	MOCK.Press("PADDLEFT", true)
	equal(MOCK.fired[1], "macro:/castsequence reset=combat/15 Stoneskin Totem, Searing Totem, Healing Stream Totem, Windfury Totem",
		"after it, the new pick")
	equal(ns.ActionText(ns.rings.totems.slices[3]), "Healing Stream Totem", "and in the ring")

	-- The layout check on the Totems ring's editor.
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.EditRing("totems", 1)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Totems ring editor at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	UI.window:Hide()
end
