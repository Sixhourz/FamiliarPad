-- Interact Button (the author, 8 Dec): X does something else in the cases the player picks, and is the
-- game's own Interact in every other.
--
-- Forever's X walks a fixed list (blizzard_gamepadactionbars/mainactionbarframe.lua,
-- interactActions): loot or use what soft interact points at, interact with the target, and with
-- an enemy targeted AttackTarget(). That list is local to the game's file, so Padline doesn't
-- touch it. Padline's X button checks first, with the game's macro conditions, which the press
-- snippet reads with SecureCmdOptionParse:
--   1. something under soft interact ([@softinteract,exists]): the game's Interact, always;
--   2. the cases the player set, narrowest first (INTERACT_WHEN's order);
--   3. anything else: the game's Interact.
-- Padline can't ask the game's "in interact range" check, so (1) is any soft interact target.
--
--   PadlineCharDB.interact[group] = { on = false, cases = { [when] = { action = ..., attack = true } } }
--
-- Off to start (the author: first enable changes nothing). Each talent group keeps its own cases.
-- Nothing here calls the game but to read names; Core/Press.lua makes the button.

local _, ns = ...

ns.charDefaults.interact = {}

-- What Padline can tell apart, in the order it checks them. unit: who the spell is cast on.
-- enemy: the case can start auto attack too, as the game's Attack does.
ns.INTERACT_WHEN = {
	{ key = "focus", name = "Focus is a living enemy", about = "Casts on your focus, whatever you've targeted.",
		cond = "@focus,harm,nodead", unit = "focus", enemy = true },
	{ key = "enemyidle", name = "Living enemy targeted · Out of Combat", about = "For pulling.",
		cond = "@target,harm,nodead,nocombat", unit = "target", enemy = true },
	{ key = "enemycombat", name = "Living enemy targeted · In Combat", about = "Only in a fight.",
		cond = "@target,harm,nodead,combat", unit = "target", enemy = true },
	{ key = "enemy", name = "Living enemy targeted", about = "In place of the game's Attack.",
		cond = "@target,harm,nodead", unit = "target", enemy = true },
	{ key = "deadfriend", name = "Dead friendly targeted", about = "For example a rez spell.",
		cond = "@target,help,dead", unit = "target" },
	{ key = "friendcombat", name = "Friendly targeted · In Combat", about = "Only in a fight; out of one {left} stays the game's.",
		cond = "@target,help,nodead,combat", unit = "target" },
	{ key = "friend", name = "Friendly targeted", about = "For example a heal on the party member you've targeted. A friendly NPC in front of you still goes to the game.",
		cond = "@target,help,nodead", unit = "target" },
}
ns.INTERACT = {}
for index, when in ipairs(ns.INTERACT_WHEN) do
	when.index = index
	ns.INTERACT[when.key] = when
end

-- The settings of a talent group (the one in use by default), made if missing.
function ns.Interact(group)
	group = group or ns.TalentGroup()
	local all = ns.char.interact
	all[group] = all[group] or { on = false, cases = {} }
	all[group].cases = all[group].cases or {}
	return all[group]
end

-- The cases set, in the order they're checked: { when, case } each.
function ns.InteractCases(group)
	local cases = ns.Interact(group).cases
	local list = {}
	for _, when in ipairs(ns.INTERACT_WHEN) do
		if cases[when.key] then
			table.insert(list, { when = when, case = cases[when.key] })
		end
	end
	return list
end

-- Whether X is Padline's: turned on, with at least one case.
function ns.InteractActive(group)
	local settings = ns.Interact(group)
	return settings.on == true and next(settings.cases) ~= nil
end

local function Changed(why)
	ns.Log("bind", "Interact Button: %s", why)
	ns.Send("INTERACT_CHANGED")
	if ns.ApplyBinds then
		ns.ApplyBinds("interact button changed")
	end
end

function ns.SetInteractOn(on, group)
	ns.Interact(group).on = on and true or false
	Changed(on and "on" or "off")
end

-- A spell or an item for a case (a macro by name can't run inside the button's macro).
function ns.InteractActionOK(action)
	return ns.ValidAction(action) and (action.kind == "spell" or action.kind == "item")
end

function ns.SetInteractCase(key, action, group)
	local when = assert(ns.INTERACT[key], "no case " .. tostring(key))
	assert(ns.InteractActionOK(action), "a case is a spell or an item")
	local cases = ns.Interact(group).cases
	local old = cases[key]
	cases[key] = { action = { kind = action.kind, id = action.id, name = action.name },
		attack = when.enemy and (old == nil or old.attack ~= false) or nil }
	Changed(when.name .. ": " .. ns.ActionText(action))
end

function ns.SetInteractAttack(key, attack, group)
	local case = ns.Interact(group).cases[key]
	if case and ns.INTERACT[key].enemy then
		case.attack = attack and true or false
		Changed(ns.INTERACT[key].name .. ": Start Attack Too " .. (attack and "On" or "Off"))
	end
end

function ns.RemoveInteractCase(key, group)
	local cases = ns.Interact(group).cases
	if cases[key] then
		cases[key] = nil
		Changed(ns.INTERACT[key].name .. " removed")
	end
end

-- The cases Add Case still offers.
function ns.InteractFree(group)
	local cases = ns.Interact(group).cases
	local list = {}
	for _, when in ipairs(ns.INTERACT_WHEN) do
		if not cases[when.key] then
			table.insert(list, when)
		end
	end
	return list
end

-- The press snippet's choice, as macro options: "g" is the game's Interact, any other value a
-- case's key. Soft interact first, the game's last.
function ns.InteractCondition(group)
	local parts = { "[@softinteract,exists] g" }
	for _, entry in ipairs(ns.InteractCases(group)) do
		table.insert(parts, ("[%s] %s"):format(entry.when.cond, entry.when.key))
	end
	table.insert(parts, "g")
	return table.concat(parts, "; ")
end

-- What a case's press runs: the spell or item on the case's unit, auto attack first if asked.
local function ActionName(action)
	if action.kind == "spell" then
		local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(action.id)
		local info = not name and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(action.id)
		return name or (info and info.name) or action.name or ns.ActionText(action)
	end
	return "item:" .. action.id
end
function ns.InteractMacro(key, case)
	local when = ns.INTERACT[key]
	local lines = {}
	if when.enemy and case.attack ~= false then
		table.insert(lines, "/startattack [@" .. when.unit .. "]")
	end
	local verb = case.action.kind == "item" and "/use" or "/cast"
	table.insert(lines, ("%s [@%s] %s"):format(verb, when.unit, ActionName(case.action)))
	return table.concat(lines, "\n")
end

-- Which case the next press of X picks right now (for the bar's icon): the case's entry, or nil
-- for the game's Interact.
function ns.InteractPick(group)
	if not ns.InteractActive(group) or not SecureCmdOptionParse then
		return nil
	end
	local pick = SecureCmdOptionParse(ns.InteractCondition(group))
	if pick and pick ~= "g" then
		return ns.Interact(group).cases[pick], ns.INTERACT[pick]
	end
	return nil
end
