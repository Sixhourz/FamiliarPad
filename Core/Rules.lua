-- Button rules (Advanced): one button and layer can do different things by what's going on,
-- checked top to bottom at the press: "In Defensive Stance: Revenge; Target is a friend:
-- Intervene; Otherwise: the button's In Combat action". A button's rules live with its binds
-- (binds[layer][spot].rules = { { when = key, action = action }, ... }), so each spec and each
-- profile keeps its own.
--
-- How they run (technical): the rules become macro options, "[stance:2] r1; [@target,help] r2;
-- g", which the press snippet reads with SecureCmdOptionParse in the game's secure code, the
-- same way as Interact's pick (Core/Press.lua): a rule's pick runs its macro (i-r1 ...),
-- "g" does the In Combat action. So they cost nothing between presses and work in a fight. An
-- Out of Combat action, when the button has one, still comes first out of a fight; a ring
-- opens on the press, so a layer holding a ring has no rules.

local _, ns = ...
-- A rule's macro body as last written to its button, by macro name (Core/Press.lua's stack watcher reads it).
ns.macroBodies = {}

ns.RULES_MAX = 8

-- The conditions a rule can use, with the game's macro options. Forms and stances are the ones
-- the character knows (GetShapeshiftFormInfo), by their spell names.
local FIXED = {
	{ key = "combat", text = "In Combat", cond = "combat" },
	{ key = "nocombat", text = "Out of Combat", cond = "nocombat" },
	{ key = "harm", text = "Target is an enemy", cond = "@target,harm,nodead", unit = "target" },
	{ key = "help", text = "Target is a friend", cond = "@target,help,nodead", unit = "target" },
	{ key = "dead", text = "Target is dead", cond = "@target,dead", unit = "target" },
	{ key = "notarget", text = "No target", cond = "@target,noexists" },
	{ key = "focus", text = "Focus is an enemy", cond = "@focus,harm,nodead", unit = "focus" },
	{ key = "mounted", text = "Mounted", cond = "mounted" },
	{ key = "swimming", text = "Swimming", cond = "swimming" },
	{ key = "group", text = "In a group", cond = "group" },
	{ key = "nogroup", text = "Not in a group", cond = "nogroup" },
	{ key = "stealth", text = "Stealthed", cond = "stealth" },
}

function ns.RuleConditions()
	local list = {}
	for _, entry in ipairs(FIXED) do
		table.insert(list, entry)
	end
	local count = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
	for index = 1, count do
		local _, _, _, spellID = GetShapeshiftFormInfo(index)
		local name = spellID and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
		table.insert(list, { key = "stance:" .. index, text = "In " .. (name or ("Stance " .. index)),
			cond = "stance:" .. index })
	end
	return list
end

function ns.RuleCondition(key)
	for _, entry in ipairs(ns.RuleConditions()) do
		if entry.key == key then
			return entry
		end
	end
	if key and key:match("^stance:%d+$") then -- (a form this character doesn't know now)
		return { key = key, text = "In Stance " .. key:match("%d+"), cond = key }
	end
end

function ns.Rules(layer, spot, group)
	local bind = ns.GetBind(layer, spot, group)
	return bind and bind.rules or {}
end

-- Rules can be any spell, item, macro or key binding; a ring opens on the press, so not a ring.
function ns.RuleActionAllowed(action)
	return type(action) == "table" and ns.ValidAction(action) and action.kind ~= "ring"
end

-- Sets a button's rules (a list of { when, action }); an empty list clears them.
function ns.SetRules(layer, spot, rules, group)
	local binds = ns.Binds(group)
	local entry = binds[layer][spot] or {}
	local kept = {}
	for _, rule in ipairs(rules or {}) do
		if #kept < ns.RULES_MAX and ns.RuleCondition(rule.when) and ns.RuleActionAllowed(rule.action) then
			local action = rule.action
			table.insert(kept, { when = rule.when,
				action = { kind = action.kind, id = action.id, name = action.name, text = action.text } })
		end
	end
	entry.rules = #kept > 0 and kept or nil
	binds[layer][spot] = next(entry) and entry or nil
	ns.Log("bind", "%s rules: %d", ns.BindName(layer, spot), #kept)
	if ns.ApplyBinds then
		ns.ApplyBinds("rules changed")
	end
end

-- The macro options the press snippet picks with: "[cond] r1; [cond] r2; g".
function ns.RulesOptions(rules)
	local parts = {}
	for index, rule in ipairs(rules) do
		local when = ns.RuleCondition(rule.when)
		if when then
			table.insert(parts, ("[%s] r%d"):format(when.cond, index))
		end
	end
	return table.concat(parts, "; ")
end

-- The macro a rule runs when it's picked. A rule about the focus casts on the focus.
function ns.RuleMacro(rule)
	local action, when = rule.action, ns.RuleCondition(rule.when)
	local unit = when and when.unit == "focus" and "[@focus] " or ""
	local kind = action.kind
	if kind == "spell" then
		local name = action.name or C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(action.id)
		local info = not name and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(action.id)
		local text = ("/cast %s%s"):format(unit, name or (info and info.name) or action.id)
		-- (Start Attack, Core/StartAttack.lua: the attack line after the rule's cast.)
		local fits, spell = ns.StartAttackFits(action.id)
		local line = fits and ns.StartAttackOn(spell) and ns.AttackLine(action.id, spell)
		if line and #text + 1 + #line <= ns.START_ATTACK_MAX then
			text = text .. "\n" .. line
		end
		return text
	elseif kind == "item" then
		return ("/use %sitem:%d"):format(unit, action.id)
	elseif kind == "macro" then
		local index = GetMacroIndexByName and GetMacroIndexByName(action.name)
		local body = index and index > 0 and select(3, GetMacroInfo(index))
		-- (Kept for the stack watcher, Core/Press.lua: a body edited since, in the game's macro window,
		-- needs the full re-bind when that window lets go.)
		ns.macroBodies[action.name] = body or ""
		return body or ""
	elseif kind == "special" then
		return ns.SpecialMacro and ns.SpecialMacro(action.name) or ""
	elseif kind == "command" then
		if ns.COMMAND_MACRO and ns.COMMAND_MACRO[action.name] then
			return ns.COMMAND_MACRO[action.name]
		end
		if not (ns.COMMAND_GAME_BUTTON and ns.COMMAND_GAME_BUTTON[action.name]) and ns.CommandMacro and ns.CommandMacro(action.name) then
			return ns.CommandMacro(action.name)
		end
		local spot = ns.COMMAND_GAME_BUTTON and ns.COMMAND_GAME_BUTTON[action.name]
		local game = spot and ns.GameButton("", spot)
		local name = game and game.GetName and game:GetName()
		if name then -- (the game's Jump or Interact: down, then up)
			return ("/click %s LeftButton 1\n/click %s LeftButton"):format(name, name)
		end
	end
	return ""
end

-- The rule a press would pick now, for the on-screen bar: its action, or nil when no rule is
-- true (the In Combat action then). The same macro conditions the press snippet reads.
function ns.RulePick(layer, spot, group)
	local rules = ns.Rules(layer, spot, group)
	if #rules == 0 or not SecureCmdOptionParse then
		return nil
	end
	local pick = SecureCmdOptionParse(ns.RulesOptions(rules))
	local index = pick and tonumber(pick:match("^r(%d+)$"))
	return index and rules[index] and rules[index].action or nil
end
