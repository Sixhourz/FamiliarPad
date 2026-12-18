-- Totems, for a shaman (spec "Totems"): the Totems ring, a ring for each element, and Drop Next Totem.
--
-- A shaman picks one totem for each element: Earth, Fire, Water and Air, the game's totem bar's order
-- (MultiCastActionBarFrame). The Totems ring holds the four picks and, last, Drop Next Totem: point
-- and let go for one totem, or for the next of the four. Drop Next Totem on a button of its own drops
-- the four one press at a time, in that order; it starts again at Earth after a fight or 15 seconds
-- without a press. Controller Forever's Totem wheel and its drop button do the same (3.9.75; facts
-- only, never its code).
--
-- The picks are made in the ring editor (UI/Pages/Rings.lua): {bottom} on a totem makes it its
-- element's pick, whatever spot the stick points at; {left} leaves an element out. Kept per character
-- (ns.char.totemPicks: element -> the totem's name, or false: left out). An element with no pick
-- has the first totem it knows of DEFAULTS, else the first it knows at all.
--
-- The game's facts (docs/facts/totems.md):
--   * Each totem is one spell; every rank shares its name, and "/cast <name>" casts the highest
--     rank known. Forever's spell data (SkillLineAbility, 1.60.1.71309) holds the shaman's totems
--     below; Fire Nova is a spell on Forever, not a totem.
--   * A /castsequence keeps where it stands by its text (CastSequenceManager.lua), so a new text
--     starts at its first totem. The text is written out of a fight only, as every bind.
--   * In a fight the game hides the totems that are down (GetTotemInfo is secret), so nothing here
--     reads them.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. It only listens for new spells, to write the drop again.)
local part = ns.Part("Totems")

ns.charDefaults.totemPicks = {}

-- The four elements, in the game's totem bar's order; each one's totems, the defaults first.
ns.TOTEM_ELEMENTS = {
	{ key = "EARTH", name = "Earth", icon = "Interface\\Icons\\Spell_Nature_StoneSkinTotem", totems = {
		"Strength of Earth Totem", "Stoneskin Totem", "Stoneclaw Totem", "Earthbind Totem", "Tremor Totem",
		"Decoy Totem" } },
	{ key = "FIRE", name = "Fire", icon = "Interface\\Icons\\Spell_Fire_SearingTotem", totems = {
		"Searing Totem", "Flametongue Totem", "Magma Totem", "Frost Resistance Totem" } },
	{ key = "WATER", name = "Water", icon = "Interface\\Icons\\Spell_Nature_ManaRegenTotem", totems = {
		"Mana Spring Totem", "Healing Stream Totem", "Mana Tide Totem", "Poison Cleansing Totem",
		"Disease Cleansing Totem", "Fire Resistance Totem" } },
	{ key = "AIR", name = "Air", icon = "Interface\\Icons\\Spell_Nature_InvisibilityTotem", totems = {
		"Windfury Totem", "Grace of Air Totem", "Grounding Totem",
		"Nature Resistance Totem", "Windwall Totem", "Sentry Totem" } },
}
local ELEMENT_OF = {}
for _, element in ipairs(ns.TOTEM_ELEMENTS) do
	for _, name in ipairs(element.totems) do
		ELEMENT_OF[name] = element
	end
end

local function IsShaman()
	local _, class = UnitClass("player")
	return class == "SHAMAN"
end

local function Picks()
	if not ns.char then
		return {}
	end
	ns.char.totemPicks = ns.char.totemPicks or {}
	return ns.char.totemPicks
end

-- The element a spell is the totem of (an action or a name), or nil.
function ns.TotemElement(action)
	local name = action
	if type(action) == "table" then
		if action.kind ~= "spell" then
			return nil
		end
		name = action.name or (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(action.id))
	end
	return name and ELEMENT_OF[name] or nil
end

-- An element's totem now, as a spell action { kind, name, id }, or nil (left out, or none known). known: ns.KnownSpells().
function ns.TotemPick(element, known)
	known = known or ns.KnownSpells()
	local picked = Picks()[element.key]
	if picked == false then
		return nil
	end
	if picked and known[picked] then
		return { kind = "spell", name = picked, id = known[picked] }
	end
	for _, name in ipairs(element.totems) do
		if known[name] then
			return { kind = "spell", name = name, id = known[name] }
		end
	end
	return nil
end

-- The picks in the ring's order, each { element, name, id }.
function ns.TotemPicks()
	local list = {}
	if not IsShaman() then
		return list
	end
	local known = ns.KnownSpells()
	for _, element in ipairs(ns.TOTEM_ELEMENTS) do
		local pick = ns.TotemPick(element, known)
		if pick then
			table.insert(list, { element = element, name = pick.name, id = pick.id })
		end
	end
	return list
end

-- What Drop Next Totem casts: one totem a press, in the picks' order, from the first again after a
-- fight or 15 seconds without a press. nil with no totem known.
function ns.TotemDropMacro()
	local names = {}
	for _, pick in ipairs(ns.TotemPicks()) do
		table.insert(names, pick.name)
	end
	if #names == 0 then
		return nil
	end
	return "/castsequence reset=combat/15 " .. table.concat(names, ", ")
end

local dropWas
-- The ring and the drop's buttons written again (after the fight, if one is on).
local function Changed(why)
	ns.RebuildRings(why)
	local now = ns.TotemDropMacro()
	if now ~= dropWas then
		dropWas = now
		if ns.SpecialUsed and ns.SpecialUsed("DROPTOTEMS") then
			ns.ApplyBinds(why)
		end
	end
end

-- Makes a totem its element's pick. Returns the element, or nil (not a totem).
function ns.SetTotemPick(action)
	local element = ns.TotemElement(action)
	if not element then
		return nil
	end
	local name = type(action) == "table" and (action.name or C_Spell.GetSpellName(action.id)) or action
	Picks()[element.key] = name
	ns.Log("ui", "totems: %s is the %s totem", name, element.name)
	Changed("totem picked")
	return element
end

-- Leaves an element out of the ring and the drop (a totem of it put in again brings it back).
function ns.LeaveOutTotem(element)
	Picks()[element.key] = false
	ns.Log("ui", "totems: %s left out", element.name)
	Changed("totem left out")
end

ns.SPECIALS.DROPTOTEMS = {
	text = "Drop Next Totem",
	icon = "Interface\\Icons\\Spell_Nature_StoneClawTotem",
	Macro = function() return ns.TotemDropMacro() end,
}

-- The Totems ring: each element's pick, then Drop Next Totem.
ns.AddRingSource("totems", "Totems", function()
	local slices = {}
	for _, pick in ipairs(ns.TotemPicks()) do
		table.insert(slices, { kind = "spell", id = pick.id, name = pick.name, element = pick.element.key })
	end
	if #slices > 0 then
		table.insert(slices, { kind = "special", name = "DROPTOTEMS" })
	end
	return slices
end, "Your totem for each element, and Drop Next Totem. {bottom} on a totem in the ring editor makes it its element's.",
	{ classes = { SHAMAN = true }, totems = true })

-- A ring for each element: every totem of it the shaman knows, in DEFAULTS order (the author, 18 Dec:
-- a low-level shaman's totems are all Earth, so the one Earth spot hid the rest).
for _, element in ipairs(ns.TOTEM_ELEMENTS) do
	ns.AddRingSource("totems" .. element.key:lower(), element.name .. " Totems", function()
		local slices = {}
		if not IsShaman() then
			return slices
		end
		local known = ns.KnownSpells()
		for _, name in ipairs(element.totems) do
			if known[name] then
				table.insert(slices, { kind = "spell", id = known[name], name = name })
			end
		end
		return slices
	end, "Every " .. element.name .. " totem you know.", { classes = { SHAMAN = true } })
end

-- A totem learnt: the defaults may have changed, and with them the drop.
part.On("SPELLS_CHANGED", function()
	local now = IsShaman() and ns.TotemDropMacro() or nil
	if now ~= dropWas then
		dropWas = now
		if ns.SpecialUsed and ns.SpecialUsed("DROPTOTEMS") then
			ns.ApplyBinds("totems learnt")
		end
	end
end)
-- (Spells learnt while Gamepad mode was off: the drop's text is made again with the binds.)
function part.Enable()
	dropWas = IsShaman() and ns.TotemDropMacro() or nil
end
