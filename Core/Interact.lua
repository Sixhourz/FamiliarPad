-- Interact (the author, 9 Dec): the game's Interact press decides by itself what it does, and one line of
-- its list is the player's to change: where the game would Attack, a spell or an item of theirs.
-- the author: "it would need to fit in the same place the attack fits", and a press that strays from
-- the game's own "gets confusing for players". This replaces the Interact Button's cases (8 Dec).
--
-- The game's list (blizzard_gamepadactionbars/mainactionbarframe.lua, interactActions; the first
-- line that fits wins):
--   pet       a pet's Move To waits for its spot                       places it
--   softloot  something in interact range in front of you, with loot   Loot
--   soft      something in interact range in front of you              Interact
--   targetloot your target has loot                                    Loot
--   target    your target can be interacted with                       Interact
--   attack    your target can be attacked                              Attack       <- the pick
--   front     no such target; an enemy under the aim or in front       target it, Attack <- too
--   cannot    any other target                                         an error line
--   notarget  no target                                                an error line
-- That list is local to the game's file, so FamiliarPad can't change a line of it. FamiliarPad's own
-- button (Core/Press.lua) walks it instead and never guesses which line fits:
--   * in a fight with a living enemy targeted: the pick. The game turns soft interact off there
--     itself (blizzard_gamepadtargeting/targetlogic.lua, UpdateSoftTargetInteract), so that is
--     always the Attack line;
--   * in a fight, a unit under soft interact (a corpse, an NPC): the game's own press, whole, so
--     a hold still loots everything;
--   * in a fight otherwise: nothing in secure code can see a chest or ore, or how far away one
--     is. So the press runs the game's Interact first (a tap of its button) and then casts the
--     pick only if a living enemy is the target by then. A chest in reach is used and nothing is
--     cast; else the game targets the enemy in front and starts the swing, and the pick follows
--     in the same press. (Controller Forever's own Interact goes first the same way.)
--   * out of a fight: Lua may ask what the game asks. ns.GameInteractLine() mirrors the list a
--     few times a second and marks the button: the pick where the game would Attack, the game's
--     own press for every other line.
--
-- Promises (the spec doc has the done test):
--   1. Until the Attack line is changed, the press is the game's own Interact in every case.
--   2. The pick is cast only where the game would Attack.
--   3. Every other line goes to the game's own button.
--   4. In a fight with nothing targeted, something in reach is still used, and nothing is cast.
--   5. The button's picture is the pick where the press will cast it, the game's own otherwise.
--   6. Choosing the pick takes it off no other button. Each talent group keeps its own.
--   7. An "enemy targeted" case of the old page carries over; nothing else does.
--   8. Nothing is bound again in a fight; the press decides in secure code.
--
--   FamiliarPadCharDB.interact[group] = { attack = { kind, id, name } or nil, swing = true }

local _, ns = ...

ns.charDefaults.interact = {}

-- The settings of a talent group (the one in use by default), made if missing. The Interact
-- Button's shape (on, cases) becomes this one: its "Living enemy targeted" case is the pick.
function ns.Interact(group)
	group = group or ns.TalentGroup()
	local all = ns.char.interact
	local settings = all[group] or {}
	all[group] = settings
	if settings.cases or settings.on ~= nil then
		local old = settings.on and settings.cases and settings.cases.enemy
		if old and old.action then
			settings.attack = { kind = old.action.kind, id = old.action.id, name = old.action.name }
			settings.swing = old.attack ~= false
		end
		settings.cases, settings.on = nil, nil
	end
	if settings.swing == nil then
		settings.swing = true
	end
	return settings
end

-- Whether the Attack line is the player's: a spell or an item stands in it.
function ns.InteractActive(group)
	return ns.Interact(group).attack ~= nil
end

local function Changed(why)
	ns.Log("bind", "Interact: %s", why)
	ns.Send("INTERACT_CHANGED")
	if ns.ApplyBinds then
		ns.ApplyBinds("interact changed")
	end
end

-- A spell or an item (a macro by name can't run inside the button's macro).
function ns.InteractActionOK(action)
	return ns.ValidAction(action) and (action.kind == "spell" or action.kind == "item")
end

-- Puts a spell or an item in Attack's place. It stays on its own buttons too.
function ns.SetInteractSpell(action, group)
	assert(ns.InteractActionOK(action), "the pick is a spell or an item")
	ns.Interact(group).attack = { kind = action.kind, id = action.id, name = action.name }
	Changed("Attack is " .. ns.ActionText(action))
end

-- Start Attack Too: whether the swing starts with the pick, as the game's Attack starts it.
function ns.SetInteractSwing(on, group)
	ns.Interact(group).swing = on and true or false
	Changed("Start Attack Too " .. (on and "On" or "Off"))
end

-- Reset To Default: Attack is the game's again, and so is the whole press.
function ns.ResetInteract(group)
	local settings = ns.Interact(group)
	settings.attack, settings.swing = nil, true
	Changed("Attack is the game's again")
end

local function ActionName(action)
	if action.kind == "spell" then
		local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(action.id)
		local info = not name and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(action.id)
		return name or (info and info.name) or action.name or ns.ActionText(action)
	end
	return "item:" .. action.id
end

-- The pick's own press: the enemy the game would attack becomes the target (it is already, or
-- it is the one under the aim or in front), the swing starts if asked, the pick is cast.
local ENEMY = "[@target,harm,nodead][@mouseover,harm,nodead][@softenemy,harm,nodead]"
function ns.InteractMacro(group)
	local settings = ns.Interact(group)
	if not settings.attack then
		return nil
	end
	local lines = { "/target " .. ENEMY }
	if settings.swing then
		table.insert(lines, "/startattack")
	end
	table.insert(lines, (settings.attack.kind == "item" and "/use " or "/cast ") .. ActionName(settings.attack))
	return table.concat(lines, "\n")
end

-- The game's press first, then the pick if a living enemy is the target by then: a tap of the
-- game's Interact button (its hold handler wants the down and the up), then the cast. nil if
-- the game's button has no name to click, or the text is over a macro's 255 letters.
local MACRO_MAX = 255
function ns.InteractAfterMacro(gameName, group)
	local settings = ns.Interact(group)
	if not (settings.attack and gameName) then
		return nil
	end
	local text = ("/click %s LeftButton 1\n/click %s LeftButton\n%s [@target,harm,nodead] %s"):format(gameName, gameName,
		settings.attack.kind == "item" and "/use" or "/cast", ActionName(settings.attack))
	return #text <= MACRO_MAX and text or nil
end

-- The press snippet's choice, as macro options: "s" the pick, "g" the game's own press, "c" the
-- game's press and then the pick, "m" what Lua marked out of a fight (ns.InteractMark). after:
-- whether "c" can be built (ns.InteractAfterMacro).
function ns.InteractCondition(after)
	return "[combat,@target,harm,nodead] s; [combat,@softinteract,exists] g; [combat] " .. (after and "c" or "g") .. "; m"
end

-- Asks the game, as its own list does. nil if it won't say (a call an addon may not make, or a
-- secret value in a fight).
local function Ask(name, ...)
	local fn = _G[name]
	if type(fn) ~= "function" then
		return nil
	end
	local ok, value = pcall(fn, ...)
	if not ok or (_G.issecretvalue and _G.issecretvalue(value)) then
		return nil
	end
	return value
end

-- The line of the game's list that fits right now (the keys at the top of this file).
function ns.GameInteractLine()
	local pet = C_PetInfo and C_PetInfo.IsPetOrderMoveToPending
	if pet then
		local ok, pending = pcall(pet)
		if ok and pending == true then
			return "pet"
		end
	end
	local soft = Ask("UnitExists", "softinteract") or Ask("UnitIsGameObject", "softinteract")
	if soft and Ask("UnitIsInInteractRange", "softinteract") then
		return Ask("UnitHasLootInteraction", "softinteract") and "softloot" or "soft"
	end
	local target = Ask("UnitExists", "target")
	if target and Ask("UnitHasLootInteraction", "target") then
		return "targetloot"
	elseif target and Ask("UnitIsInteractable", "target") then
		return "target"
	elseif target and Ask("UnitCanAttack", "player", "target") then
		return "attack"
	elseif (Ask("UnitExists", "mouseover") and Ask("UnitCanAttack", "player", "mouseover"))
		or (Ask("UnitExists", "softenemy") and Ask("UnitCanAttack", "player", "softenemy")) then
		return "front"
	end
	return target and "cannot" or "notarget"
end

-- Out of a fight: "s" where the game would Attack, "g" for every other line.
function ns.InteractMark()
	local line = ns.GameInteractLine()
	return (line == "attack" or line == "front") and "s" or "g"
end

-- Whether the game's own Interact button shows Attack (its picture is the Attack spell's, or a
-- hunter's Auto Shot). nil if it can't be told.
local function GameShowsAttack()
	local game = ns.GameButton and ns.GameButton("", "left")
	local icon = game and game.SpecialActionIcon
	local texture = icon and icon.GetTexture and icon:GetTexture()
	if texture == nil or not (C_Spell and C_Spell.GetSpellTexture) then
		return nil
	end
	return texture == C_Spell.GetSpellTexture(_G.AUTO_ATTACK_SPELL_ID or 6603)
		or texture == C_Spell.GetSpellTexture(_G.AUTO_RANGED_ATTACK_SPELL_ID or 75)
end

-- What the next press does: "s" the pick, "g" the game's own, "c" the game's and then the pick.
function ns.InteractNext(group)
	if not ns.InteractActive(group) or not SecureCmdOptionParse then
		return "g"
	end
	local pick = SecureCmdOptionParse(ns.InteractCondition(true))
	if pick == "m" then
		pick = ns.InteractMark()
	end
	return pick or "g"
end

-- The pick, if the next press casts it (for the bar's picture): { action }, else nil. Where the
-- game's press goes first, that is when the game's own picture is Attack; its list as Lua sees
-- it if the picture can't be read.
function ns.InteractPick(group)
	local nextPress = ns.InteractNext(group)
	if nextPress == "c" then
		local attack = GameShowsAttack()
		if attack == nil then
			attack = ns.InteractMark() == "s"
		end
		nextPress = attack and "s" or "g"
	end
	if nextPress == "s" then
		return { action = ns.Interact(group).attack }
	end
	return nil
end

-- The mark, kept while the Attack line is the player's and there is no fight (a button's
-- attributes can't change in one). ns.InteractMarked(mark) is Core/Press.lua's.
local ticker
local function Watch()
	if ns.InteractMarked and not InCombatLockdown() then
		ns.InteractMarked(ns.InteractMark())
	end
end
local function Start()
	local want = ns.InteractActive() and not ns.Asleep()
	if want and not ticker then
		ticker = C_Timer.NewTicker(0.15, Watch)
		Watch()
	elseif not want and ticker then
		ticker:Cancel()
		ticker = nil
	end
end
ns.InteractWatch = Start
ns.InteractLook = Watch
ns.Listen("INTERACT_CHANGED", Start)
ns.Listen("BINDS_APPLIED", function()
	Start()
	Watch()
end)
ns.Listen("ACTIVE_CHANGED", Start)
for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_SOFT_INTERACT_CHANGED", "PLAYER_SOFT_ENEMY_CHANGED", "PLAYER_REGEN_ENABLED" }) do
	ns.On(event, function()
		if ticker then
			Watch()
		end
	end)
end
