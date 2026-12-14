-- Ground Spells (Targeting › Ground Spells, a tab of its own): a spell placed on the ground (Rain
-- of Fire, Blizzard, Flamestrike, Hurricane, Volley, Flare, Distract) takes two presses in the
-- game, one to show the circle and one to drop it. This turns it into one press.
--
--   Press Twice      the game's way. Nothing of FamiliarPad's changes (the default).
--   At Your Target   the cast written twice in one macro: the first line puts the circle on the
--                    target, the second drops it there. A harmful spell needs a living enemy, a
--                    helpful one (Healing Rain) anyone living. With nobody to drop it on, With No
--                    Target says: At the Crosshair, Do Not Cast, or Show the Circle (the game's
--                    own press, the circle up and waiting).
--   At the Crosshair one press drops it where the crosshair points: "/cast [@cursor] <spell>".
--
-- Facts from Controller Forever 3.9.68 (Forms.lua, Ground Spells; tried there on a warlock in the
-- game, 29 Oct): no game setting gives one press from the pad's buttons (SpellTargeting and the
-- gamepad cursor settings only move the circle), and the cast twice in one press does it. A thrown
-- item (a bomb, a grenade) is the same with /use: At the Crosshair throws it in one press, and the
-- line twice at an enemy target throws it there (Controller Forever, 6 Nov; their earlier note,
-- 29 Oct, said a second /use never throws it). Show the Circle with an item is the item's own
-- press: no macro can drop an item's circle.
--
-- In FamiliarPad: ns.GroundMacro(action) is the one place the macro text is made. Core/Press.lua
-- puts it on a layer in place of the action, and takes a button whose crossbar slot holds a
-- ground spell (its other sets still do what the game's slots hold); rings do the same with their
-- slices (Core/Rings.lua). All written out of a fight, when the setting or a slot changes.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("Ground")

ns.defaults.ground = { mode = "twice", noTarget = "cursor" }

ns.GROUND_MODES = { { "twice", "Press Twice" }, { "target", "At Your Target" }, { "cursor", "At the Crosshair" } }
ns.GROUND_NO_TARGET = { { "cursor", "At the Crosshair" }, { "none", "Do Not Cast" }, { "circle", "Show the Circle" } }

-- One rank of each: a spell counts by its name, so every rank does. Ids this game doesn't have
-- are skipped (their English name still counts, for a client that has the spell under another id).
ns.GROUND_SPELLS = {
	{ 5740, "Rain of Fire" },
	{ 10, "Blizzard" },
	{ 2120, "Flamestrike" },
	{ 16914, "Hurricane" },
	{ 1510, "Volley" },
	{ 1543, "Flare" },
	{ 1725, "Distract" },
	{ 73920, "Healing Rain" },
	{ 43265, "Death and Decay" },
	{ 32375, "Mass Dispel" },
	{ 30283, "Shadowfury" },
}

-- Thrown items with a circle: engineering's bombs, grenades and dynamite (not the sapper charges,
-- which go off at your feet). By item id, with the English name for an item not loaded yet.
ns.GROUND_ITEMS = {
	{ 4358, "Rough Dynamite" }, { 4360, "Rough Copper Bomb" }, { 4365, "Coarse Dynamite" },
	{ 4370, "Large Copper Bomb" }, { 4374, "Small Bronze Bomb" }, { 4378, "Heavy Dynamite" },
	{ 4380, "Big Bronze Bomb" }, { 4390, "Iron Grenade" }, { 4394, "Big Iron Bomb" },
	{ 6714, "Ez-Thro Dynamite" }, { 10507, "Solid Dynamite" }, { 10514, "Mithril Frag Bomb" },
	{ 10562, "Hi-Explosive Bomb" }, { 10586, "The Big One" }, { 15993, "Thorium Grenade" },
	{ 16005, "Dark Iron Bomb" }, { 16040, "Arcane Bomb" }, { 18588, "Ez-Thro Dynamite II" },
	{ 18641, "Dense Dynamite" },
}

-- A macro's text may be 255 letters (the game's macro limit); a longer press is the game's own.
ns.GROUND_MAX = 255

local function Choice(list, value, fallback)
	for _, choice in ipairs(list) do
		if choice[1] == value then
			return value
		end
	end
	return fallback
end

-- A choice's words ("At Your Target") from its key.
function ns.GroundLabel(list, value)
	for _, choice in ipairs(list) do
		if choice[1] == value then
			return choice[2]
		end
	end
	return tostring(value)
end

function ns.GroundMode()
	local saved = ns.db and ns.db.ground
	return Choice(ns.GROUND_MODES, saved and saved.mode, "twice")
end
function ns.GroundNoTarget()
	local saved = ns.db and ns.db.ground
	return Choice(ns.GROUND_NO_TARGET, saved and saved.noTarget, "cursor")
end

local function SpellName(id)
	local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
	if not name and C_Spell and C_Spell.GetSpellInfo then
		local info = C_Spell.GetSpellInfo(id)
		name = info and info.name
	end
	return type(name) == "string" and name ~= "" and name or nil
end
local function ItemName(id)
	local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
	return type(name) == "string" and name ~= "" and name or nil
end

-- Every ground spell's name, lower case, read again at login (a name the game hadn't loaded yet).
local names
local function Names()
	if not names then
		names = {}
		for _, entry in ipairs(ns.GROUND_SPELLS) do
			names[entry[2]:lower()] = true
			local name = SpellName(entry[1])
			if name then
				names[name:lower()] = true
			end
		end
	end
	return names
end
local items
local function Items()
	if not items then
		items = {}
		for _, entry in ipairs(ns.GROUND_ITEMS) do
			items[entry[1]] = true
		end
	end
	return items
end
part.On("PLAYER_LOGIN", function() names = nil end)

-- Whether a spell is on the list (by its name, so every rank), and its name.
function ns.IsGroundSpell(id)
	local name = type(id) == "number" and SpellName(id) or nil
	return name ~= nil and Names()[name:lower()] == true, name
end
function ns.IsGroundItem(id)
	return type(id) == "number" and Items()[id] == true
end

-- What a cast names, as Controller Forever's castValue (Forms.lua): the spell's name, with the rank
-- the bind holds ("Rain of Fire(Rank 1)") only when it is lower than the rank the game casts by
-- that name; a talent's version can carry the same "Rank 1" as the old spell, and the name with
-- that rank would cast the old one. The rank is the one number in the subtext, in any language
-- ("Rank 3", "Rang 3"). A name with brackets of its own gets "()" after it.
-- nil while the game hasn't loaded the spell's text yet (its subtext reads ""): the press stays
-- the game's own two presses, which cast the bind's rank, and the buttons are written again out of
-- a fight once the text arrives (SPELL_TEXT_UPDATE), never the highest rank by mistake.
local waiting = {}
local function Subtext(id)
	local sub = C_Spell and C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(id)
	if type(sub) == "string" and sub ~= "" then
		return sub
	end
	if C_Spell and C_Spell.IsSpellDataCached and not C_Spell.IsSpellDataCached(id) then
		waiting[id] = true
		if C_Spell.RequestLoadSpellData then
			C_Spell.RequestLoadSpellData(id)
		end
		return nil
	end
	return ""
end
local function RankNumber(text)
	local number = type(text) == "string" and text:match("^%D*(%d+)%D*$")
	return number and tonumber(number) or nil
end
local function Known(id)
	if C_SpellBook and C_SpellBook.IsSpellKnown then
		return C_SpellBook.IsSpellKnown(id) == true
	end
	return IsSpellKnown and IsSpellKnown(id) == true or false
end
ns.SpellKnown = Known -- (one way to ask, rule 9: Core/Rez.lua too)
-- (The same readings for New Rank, Core/NewRank.lua: a spell's subtext, nil while not loaded, and its rank.)
ns.SpellSubtext, ns.RankNumber = Subtext, RankNumber
local function CastName(id, name)
	local sub = Subtext(id)
	if not sub then
		return nil
	end
	local mine = RankNumber(sub)
	local info = mine and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
	local best = type(info) == "table" and info.spellID or nil
	if mine and type(best) == "number" and best ~= id and Known(id) then
		local bestSub = Subtext(best)
		if not bestSub then
			return nil
		end
		local theirs = RankNumber(bestSub)
		if theirs and mine < theirs and sub:gsub("%d+", "") == bestSub:gsub("%d+", "") then
			return name .. "(" .. sub .. ")"
		end
	end
	return name .. (name:find("%(") and "()" or "")
end
ns.CastName = CastName -- (Start Attack's cast line too, Core/StartAttack.lua)

local function Helpful(id)
	if not (C_Spell and C_Spell.IsSpellHelpful) then
		return false
	end
	return C_Spell.IsSpellHelpful(id) and not (C_Spell.IsSpellHarmful and C_Spell.IsSpellHarmful(id)) and true or false
end

-- The spell or item an action stands for: a FamiliarPad bind, or a crossbar slot ({ kind = "action",
-- shows = ... }). nil for anything else (a macro of the player's own decides for itself).
local function Thing(action)
	if type(action) ~= "table" then
		return nil
	end
	if action.kind == "action" then
		return action.shows
	end
	return action
end

-- The press of a ground spell or thrown item under the setting in use, as macro text; nil with
-- Press Twice, for anything not on the lists, and when the text would be too long.
function ns.GroundMacro(action, mode, noTarget)
	mode = mode or ns.GroundMode()
	if mode == "twice" then
		return nil
	end
	noTarget = noTarget or ns.GroundNoTarget()
	local thing = Thing(action)
	if not thing or type(thing.id) ~= "number" then
		return nil
	end
	local slash, value, on
	if thing.kind == "spell" then
		local yes, name = ns.IsGroundSpell(thing.id)
		if not yes then
			return nil
		end
		-- (A bind that names its spell is cast by name, as FamiliarPad's own spell attribute does: a
		-- ring's slice, its highest rank. One that holds only an id, with that id's rank.)
		slash, value = "/cast ", thing.name or CastName(thing.id, name)
		if not value then
			return nil
		end
		on = Helpful(thing.id) and "[@target,exists,nodead] " or "[@target,harm,nodead] "
	elseif thing.kind == "item" then
		if not ns.IsGroundItem(thing.id) then
			return nil
		end
		slash, value = "/use ", ItemName(thing.id) or ("item:" .. thing.id)
		on = "[@target,harm,nodead] "
	else
		return nil
	end
	local text
	if mode == "cursor" then
		text = slash .. "[@cursor] " .. value
	else
		local orElse = ({ cursor = "; [@cursor] " .. value, circle = "; " .. value })[noTarget] or ""
		text = slash .. on .. value .. orElse .. "\n" .. slash .. on .. value
	end
	if #text > ns.GROUND_MAX then
		return nil
	end
	return text
end

-- The buttons and rings written again with the new press: now, or once the fight is over (both
-- queue themselves in one).
local function Rewrite(why)
	if ns.ApplyBinds then
		ns.ApplyBinds(why)
	end
	if ns.RebuildRings then
		ns.RebuildRings(why)
	end
end

-- A waited-for spell's text has arrived: every button and ring written again (after the fight,
-- if in one), once for a burst of them.
local soon = false
local function TextArrived(_, id)
	if not waiting[id] then
		return
	end
	waiting[id] = nil
	if soon or ns.GroundMode() == "twice" then
		return
	end
	soon = true
	part.After(0.2, function()
		soon = false
		Rewrite("spell text")
	end)
end
part.On("SPELL_TEXT_UPDATE", TextArrived)
part.On("SPELL_DATA_LOAD_RESULT", TextArrived)
-- (Spells learnt while Gamepad mode was off: the names again. A spell text's rewrite dropped with it is
-- free to be asked again.)
function part.Enable()
	names = nil
	soon = false
end

local function Set(key, value, list, label)
	if Choice(list, value, nil) == nil then
		return false
	end
	ns.db.ground = ns.db.ground or {}
	if ns.db.ground[key] == value then
		return true
	end
	ns.db.ground[key] = value
	ns.Log("bind", "%s: %s%s", label, tostring(value), InCombatLockdown() and " (after the fight)" or "")
	Rewrite(label)
	return true
end
function ns.SetGroundMode(mode)
	return Set("mode", mode, ns.GROUND_MODES, "Ground Spells")
end
function ns.SetGroundNoTarget(value)
	return Set("noTarget", value, ns.GROUND_NO_TARGET, "With No Target")
end
