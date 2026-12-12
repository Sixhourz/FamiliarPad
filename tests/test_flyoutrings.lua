-- Flyouts Open as Rings (Core/RingSources.lua; the author, 12 Dec: "if a player places a native flyout and
-- uses it, it just works and uses [FamiliarPad's] ring"; he chose "Yes, rings, with a switch"):
--  1. a flyout of the spellbook in a game bar slot (the D-pad) opens as a FamiliarPad ring of its
--     spells: one slice a spell, its highest rank known, in the flyout's order; unknown spells left out;
--  2. let go with the stick pointing: that spell is cast (by name, the highest rank);
--  3. the ring isn't listed with the others (Choose Action's Rings, the Rings page);
--  4. Keybindings › Config › Flyouts Open as Rings Off: the button is the game's own bar button again
--     (its pop-up), On at first;
--  5. Quick Bind with a flyout in hand puts it as its ring on a button with no bar slot (bare Cross);
--  6. a ring has no Hold.

local MIGHT1, MIGHT2, WISDOM, KINGS = 19740, 19834, 19742, 20217
local BLESSINGS = 7

function BeforeLoad()
	MOCK.geometry = true
	MOCK.cvarValues.GamePadStickAxisButtons = "0"
	MOCK.class = "PALADIN"
	MOCK.spells[MIGHT1] = { "Blessing of Might", 135906 }
	MOCK.spells[MIGHT2] = { "Blessing of Might", 135906 }
	MOCK.spells[WISDOM] = { "Blessing of Wisdom", 135970 }
	MOCK.spells[KINGS] = { "Blessing of Kings", 135995 }
	local slots = {
		{ MIGHT1, true, "Blessing of Might" }, { WISDOM, true, "Blessing of Wisdom" },
		{ MIGHT2, true, "Blessing of Might" }, { KINGS, false, "Blessing of Kings" },
	}
	GetFlyoutInfo = function(id)
		if id == BLESSINGS then
			return "Blessings", "", #slots, true
		end
	end
	GetFlyoutSlotInfo = function(id, index)
		local slot = id == BLESSINGS and slots[index]
		if slot then
			return slot[1], slot[1], slot[2], slot[3], nil
		end
	end
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	check(ns.db.flyoutRings == true, "Flyouts Open as Rings is On at first")
	local RING = ns.FlyoutRingId(BLESSINGS)
	local dleft = _G["FamiliarPadButton" .. ns.SPOT.dleft.index]
	local function RingOn(button)
		return button:GetAttribute("frameref-n-ring") ~= nil
	end

	-- 1. The game put Blessings on D-pad Left (its own Bind, or dragged).
	local slot = ns.CrossbarSlot("", "dleft")
	MOCK.actions[slot] = { "flyout", BLESSINGS }
	ns.ApplyBinds("test")
	MOCK.Flush()
	MOCK.Advance(0.1)
	local ring = ns.rings[RING]
	check(ring ~= nil, "a ring is made for the flyout")
	equal(ring and ring.name, "Blessings", "named as the game names it")
	equal(ring and #ring.slices, 2, "one slice a spell; Kings not known")
	equal(ring and ring.slices[1].id, MIGHT2, "Might at its highest rank known")
	equal(ring and ring.slices[2].name, "Blessing of Wisdom", "Wisdom second, the flyout's order")
	check(RingOn(dleft), "D-pad Left opens the ring")
	equal(ns.HoldAction("", "dleft"), nil, "6. no Hold on a ring")

	-- 2. Press, point, let go.
	MOCK.fired = {}
	MOCK.Stick(0, 0)
	MOCK.Press("PADDLEFT")
	check(ring.frame:IsShown(), "D-pad Left down: the Blessings ring opens")
	MOCK.Stick(0, 0.9) -- (up: slice 1)
	MOCK.Press("PADDLEFT", true)
	equal(MOCK.fired[1], "spell:Blessing of Might", "let go pointing up: Blessing of Might, by name")
	check(not ring.frame:IsShown(), "the ring closes")

	-- 3. Not in the lists.
	check(ring.look and ring.look.hidden, "the ring is kept out of the lists of rings")

	-- 4. Off: the game's own bar button again.
	ns.db.flyoutRings = false
	ns.ApplyBinds("Flyouts Open as Rings Off")
	check(not RingOn(dleft), "Off: D-pad Left no longer opens a ring")
	ns.db.flyoutRings = true
	ns.ApplyBinds("Flyouts Open as Rings On")
	check(RingOn(dleft), "On again: the ring")
	MOCK.actions[slot] = nil
	ns.ApplyBinds("test")

	-- 5. Quick Bind with the flyout in hand, onto bare Cross (no bar slot).
	UI.QuickBind.Enter({ carry = { text = "Blessings", icon = 135993, flyout = { id = BLESSINGS, index = 12, bank = 0 } } })
	MOCK.Flush()
	MOCK.Pad("PAD1")
	local bind = ns.GetBind("", "bottom")
	equal(bind and bind.combat and bind.combat.kind, "ring", "bare Cross takes the flyout as its ring")
	equal(bind and bind.combat and bind.combat.name, RING, "the Blessings ring")
	equal(ns.ActionText(bind.combat), "Ring: Blessings", "named Ring: Blessings")
	MOCK.Advance(1)
	ns.SetBind("", "bottom", "combat", nil)

	GetFlyoutInfo, GetFlyoutSlotInfo = nil, nil
end
