-- Start Attack, per spell (the author, 12 Dec 12:39 AM: "a toggle to enable Start Attack on button press
-- for spells when binding ... per spell"; place picked 12:47 AM: Quick Bind's Options with the spell
-- in hand. Board StartAttack, spec doc section "Start Attack, per spell").
--
-- A spell with Start Attack On is pressed as one macro: the cast, then the attack line. As
-- Controller Forever's "Attack After a Spell" (ControllerForever_Forms.lua, 3.9.68; facts only):
--   melee: /startattack after any spell;
--   a wand in the ranged slot: !Shoot only after an instant spell (Shoot during a cast cuts it off);
--   a hunter: !Auto Shot only after an instant shot;
--   [harm,nodead] on the target, then [@softenemy,harm,nodead]; a spell that also helps (Holy Shock)
--   the target only; ground spells and spells that break on damage never get it.
-- Off is today's press, byte for byte. Written out of a fight only (rule 3), again when a wand goes
-- on or off and when a spell's text arrives.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("StartAttack")

ns.charDefaults.startAttack = {} -- [spell name, lower case] = true: every rank of it

ns.START_ATTACK_MAX = 255

-- The game's auto attacks: never a Start Attack of their own.
local AUTO = { 6603, 5019, 75, 2764, 2480, 7918, 7919 }
-- Spells whose effect breaks on damage (Controller Forever's "Never Attack After" list, by id).
ns.ATTACK_EXCLUDE = { 1776, 6770, 2094, 1725, 921, 118, 28272, 28271, 122, 20066, 2878, 19503, 1499,
	19386, 1513, 2637, 339, 9484, 8122, 605, 5782, 5484, 6358, 710, 5246 }
-- Channelled spells (no cast time, but Shoot or Auto Shot after them would cut them off).
local CHANNELS = { 5143, 15407, 689, 1120, 5138, 1949, 755, 7268 }

local function SpellName(id)
	local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
	if not name and C_Spell and C_Spell.GetSpellInfo then
		local info = C_Spell.GetSpellInfo(id)
		name = info and info.name
	end
	return type(name) == "string" and name ~= "" and name or nil
end

-- Names, lower case, of a list of ids (every rank shares a name), read when first asked.
local function NameSet(ids)
	local set = {}
	for _, id in ipairs(ids) do
		local name = SpellName(id)
		if name then
			set[name:lower()] = true
		end
	end
	return set
end
local sets = {}
local function In(which, ids, name)
	if not sets[which] or not next(sets[which]) then
		sets[which] = NameSet(ids)
	end
	return sets[which][name:lower()] == true
end
part.On("PLAYER_LOGIN", function() wipe(sets) end)
-- (Spells or the ranged slot changed while Gamepad mode was off: found again.)
function part.Enable()
	wipe(sets)
end

-- The spell an action stands for (a bind, or a crossbar slot's), or nil.
local function Spell(action)
	if type(action) ~= "table" then
		return nil
	end
	local thing = action.kind == "action" and action.shows or action
	if type(thing) == "table" and thing.kind == "spell" and type(thing.id) == "number" then
		return thing
	end
	return nil
end
ns.StartAttackSpell = Spell

-- Whether a spell can have Start Attack: harmful, not a ground spell, not an auto attack, not one
-- that breaks on damage. Second value: its name.
function ns.StartAttackFits(id)
	local name = type(id) == "number" and SpellName(id) or nil
	if not name then
		return false
	end
	if not (C_Spell and C_Spell.IsSpellHarmful and C_Spell.IsSpellHarmful(id)) then
		return false, name
	end
	if (ns.IsGroundSpell and ns.IsGroundSpell(id)) or In("auto", AUTO, name) or In("exclude", ns.ATTACK_EXCLUDE, name) then
		return false, name
	end
	return true, name
end

function ns.StartAttackOn(name)
	return type(name) == "string" and ns.char and ns.char.startAttack and ns.char.startAttack[name:lower()] == true or false
end

-- Turns it on or off for a spell (every rank, this character); the buttons and rings are written
-- again (after the fight, if in one).
function ns.SetStartAttack(name, on)
	if type(name) ~= "string" then
		return
	end
	ns.char.startAttack = ns.char.startAttack or {}
	ns.char.startAttack[name:lower()] = on and true or nil
	ns.Log("bind", "Start Attack %s: %s", name, on and "On" or "Off")
	if ns.ApplyBinds then
		ns.ApplyBinds("Start Attack")
	end
	if ns.RebuildRings then
		ns.RebuildRings("Start Attack")
	end
	ns.Send("START_ATTACK", name)
end

-- What the ranged slot holds: "wand", or nil.
local function Wand()
	local id = GetInventoryItemID and GetInventoryItemID("player", 18)
	if not id or not (C_Item and C_Item.GetItemInfoInstant) then
		return false
	end
	local classID, subclassID = select(6, C_Item.GetItemInfoInstant(id))
	return classID == 2 and subclassID == 19
end

local function Instant(id, name)
	if In("channel", CHANNELS, name) then
		return false
	end
	local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(id)
	return type(info) == "table" and (info.castTime or 0) == 0
end

-- The attack line for a spell, or nil (a wand or a hunter after a spell with a cast time).
function ns.AttackLine(id, name, short)
	local enemy = not (C_Spell and C_Spell.IsSpellHelpful and C_Spell.IsSpellHelpful(id))
	local class = UnitClass and select(2, UnitClass("player"))
	local function Options(extra)
		local target = "[" .. (extra or "") .. "harm,nodead]"
		if enemy and not short then
			return target .. "[" .. (extra or "") .. "@softenemy,harm,nodead]"
		end
		return enemy and target or "[" .. (extra or "") .. "@target,harm,nodead]"
	end
	if class == "HUNTER" then
		local shot = SpellName(75)
		return shot and Instant(id, name) and ("/cast " .. Options() .. " !" .. shot) or nil
	elseif Wand() then
		local shoot = SpellName(5019)
		return shoot and Instant(id, name) and ("/cast " .. Options("equipped:Wands,") .. " !" .. shoot) or nil
	end
	return "/startattack " .. Options()
end

-- The press of a spell with Start Attack On, as macro text; nil for anything else (the press
-- stays what it was). Too long: the soft enemy goes first, then the attack line; never the cast.
function ns.AttackMacro(action)
	local spell = Spell(action)
	if not spell then
		return nil
	end
	local fits, name = ns.StartAttackFits(spell.id)
	if not fits or not ns.StartAttackOn(name) then
		return nil
	end
	local cast = spell.name or (ns.CastName and ns.CastName(spell.id, name))
	if not cast then
		return nil -- (the spell's text isn't loaded yet: the game's own press, written again once it is)
	end
	cast = "/cast " .. cast
	local line = ns.AttackLine(spell.id, name)
	if not line then
		return cast
	end
	local text = cast .. "\n" .. line
	if #text > ns.START_ATTACK_MAX then
		text = cast .. "\n" .. ns.AttackLine(spell.id, name, true)
		ns.Log("bind", "Start Attack %s: too long, the soft enemy left out", name)
		if #text > ns.START_ATTACK_MAX then
			text = cast
			ns.Log("bind", "Start Attack %s: too long, the attack line left out", name)
		end
	end
	return text
end

-- Any spell On: a wand going on or off changes the attack line, so the buttons are written again.
part.On("PLAYER_EQUIPMENT_CHANGED", function(_, slot)
	if slot ~= 18 or not (ns.char and ns.char.startAttack and next(ns.char.startAttack)) then
		return
	end
	if ns.ApplyBinds then
		ns.ApplyBinds("ranged slot changed (Start Attack)")
	end
	if ns.RebuildRings then
		ns.RebuildRings("ranged slot changed (Start Attack)")
	end
end)
