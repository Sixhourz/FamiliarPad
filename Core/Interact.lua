-- Interact (the author, 9 Dec): the game's Interact press decides by itself what it does, and one line of
-- its list is the player's to change: where the game would Attack, a spell or an item of theirs.
-- The author: "it would need to fit in the same place the attack fits", and a press that strays from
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

-- Whether the Attack line is the player's: a spell or an item stands in it. (Interact Prompt On:
-- never; the prompt's button decides instead, further down.)
-- Its two parts (Core/Lifecycle.lua). The watch keeps the Attack line's mark: on with Gamepad mode,
-- asleep in a fight (it marks nothing there). The prompt keeps its own: on with its switch, and awake in a
-- fight, where an object in reach still shows (ns.PromptNow).
local watchPart = ns.Part("InteractWatch", { fight = "sleep" })
local promptPart = ns.Part("InteractPrompt", { on = function() return ns.PromptOn() end })

function ns.InteractActive(group)
	if ns.PromptOn and ns.PromptOn() then
		return false
	end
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

-- The game's press first, then an action if a living enemy is the target by then: a tap of the
-- game's Interact button (its hold handler wants the down and the up), then the cast. nil if
-- the game's button has no name to click, or the text is over a macro's 255 letters.
local MACRO_MAX = 255
function ns.AfterMacro(gameName, action)
	if not (action and gameName) then
		return nil
	end
	local text = ("/click %s LeftButton 1\n/click %s LeftButton\n%s [@target,harm,nodead] %s"):format(gameName, gameName,
		action.kind == "item" and "/use" or "/cast", ActionName(action))
	return #text <= MACRO_MAX and text or nil
end
function ns.InteractAfterMacro(gameName, group)
	return ns.AfterMacro(gameName, ns.Interact(group).attack)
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
	local space, key = name:match("^([%w_]+)%.([%w_]+)$")
	if space then
		fn = type(_G[space]) == "table" and _G[space][key] or nil
	end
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
local function Stop()
	if ticker then
		ticker:Cancel()
		ticker = nil
	end
end
local function Start()
	local want = watchPart.on and ns.InteractActive()
	if want and InCombatLockdown() then
		-- (Not known whether a sleeping part can find itself on in a lockdown: a login in a fight.)
		ns.Log("press", "interact watch: not started, in a fight")
		want = false
	end
	if want and not ticker then
		ticker = watchPart.Ticker(0.15, Watch)
		Watch()
	elseif not want and ticker then
		Stop()
	end
end
ns.InteractWatch = Start
ns.InteractLook = Watch
watchPart.Enable = Start
watchPart.Disable = Stop
watchPart.Listen("INTERACT_CHANGED", Start)
watchPart.Listen("BINDS_APPLIED", function()
	Start()
	Watch()
end)
for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_SOFT_INTERACT_CHANGED", "PLAYER_SOFT_ENEMY_CHANGED", "PLAYER_REGEN_ENABLED" }) do
	watchPart.On(event, function()
		if ticker then
			Watch()
		end
	end)
end

-- Interact Prompt (the author, 11 Dec 10:30 PM; plate picked 10:44 PM; spec doc "Interact Prompt"; board
-- InteractPrompt). Switch On: Interact has no slot of its own. One face button keeps its own
-- action, set in Keybindings like any other, and is the game's Interact only while something to
-- use is in reach; a plate fades in for that time (UI/InteractPrompt.lua). The author: "The Square slot
-- would not change at all. The prompt is the only thing that would show, and it takes over the
-- slot that's configured." Attack never shows it. As Controller Forever 3.9.68's "Interact Out of
-- a Fight" does it (GAME_FACTS): units by macro conditions, objects marked from Lua out of a fight.
--
-- The press (Core/Press.lua, the button's bare layer, In Combat and Out of Combat; a Hold stays
-- the button's own Hold and its tap follows this), macro options picking:
--   "o" the button's own action, "p" the game's own Interact press, whole (a hold of it loots
--   all), "c" the game's Interact tapped, then the own action at a living enemy if one is the
--   target by then (ns.AfterMacro), "m" what Lua marked out of a fight (ns.PromptMark):
--   * a living enemy targeted: own, in and out of a fight;
--   * in a fight, a corpse or a friendly unit under soft interact: the game's press;
--   * in a fight otherwise: "c" when the own action is a harmful spell or item, so an object in
--     reach is used and nothing is cast (the author asked for a way, 10:49 PM); any other action: own;
--   * out of a fight: Lua's mark, "p" on the game's lines pet, softloot, soft, and targetloot /
--     target in interact range; "o" for every other line.
--
-- Promises (spec doc, Interact Prompt; the done test is there too):
--   1. Off, nothing changes: the press, the bar and the Interact page are as built.
--   2. The prompt shows only when the next press will interact, and always when it will.
--   3. The press that interacts is the game's own Interact, so a hold loots as the game's does.
--   4. With a living enemy targeted the press is the button's own action, in and out of a fight.
--   5. Attack, an enemy in front, and no target never show the prompt or change the press.
--   6. Nothing is bound again in a fight; the press decides in secure code.
--   7. The plate is the only thing that shows: no slot on the bar changes for it.
--   8. Fade In 0.2 s, Fade Out 0.3 s, and 0.25 s more after the thing leaves reach.
--   9. The button is drawn as its picture, never spelled; with no name the label stands alone.
--  10. The plate passes the layout check at three sizes with the longest name, and hides while
--      FamiliarPad's window, a ring or the Main Menu is open.
--
--   FamiliarPadDB.prompt = { on, spot, name, badge, fadeIn, fadeOut, at = { x, y } or nil, scale }

ns.defaults.prompt = { on = false, spot = "left", name = true, badge = true, fadeIn = 0.2, fadeOut = 0.3, scale = 1 }
ns.PROMPT_SPOTS = { "bottom", "right", "left", "top" }

function ns.PromptOn()
	return ns.db ~= nil and ns.db.prompt.on == true
end

-- The prompt's button, while the switch is On; else nil.
function ns.PromptSpot()
	return ns.PromptOn() and ns.db.prompt.spot or nil
end

-- Whether an action is a harmful spell or item, as the game says (C_Spell.IsSpellHarmful,
-- C_Item.IsHarmfulItem, both in Forever's list); a crossbar slot by what it holds. false when
-- the game can't say.
function ns.HarmfulAction(action)
	if type(action) ~= "table" then
		return false
	end
	local thing = action.kind == "action" and action.shows or action
	if not thing then
		return false
	end
	if thing.kind == "spell" and thing.id then
		return Ask("C_Spell.IsSpellHarmful", thing.id) == true
	elseif thing.kind == "item" and thing.id then
		return Ask("C_Item.IsHarmfulItem", thing.id) == true
	end
	return false
end

-- The "c" press for the prompt's button: the game's tap, then its own harmful spell or item.
-- nil where the own action is anything else (the press is then the action alone).
function ns.PromptAfterMacro(gameName, action)
	if not ns.HarmfulAction(action) then
		return nil
	end
	local thing = action.kind == "action" and action.shows or action
	return ns.AfterMacro(gameName, thing)
end

-- The macro options the press snippet reads (after: whether "c" can be built).
function ns.PromptCondition(after)
	return "[combat,@target,harm,nodead] o; [combat,@softinteract,exists,dead] p; [combat,@softinteract,exists,noharm] p; [combat] "
		.. (after and "c" or "o") .. "; m"
end

-- Out of a fight, from the game's list as Lua reads it: "p" the game's press, "o" the button's own.
local PROMPT_LINES = { pet = true, softloot = true, soft = true }
local function LivingEnemyTarget()
	return Ask("UnitExists", "target") and Ask("UnitCanAttack", "player", "target") and not Ask("UnitIsDead", "target")
end
function ns.PromptMark()
	if LivingEnemyTarget() then
		return "o"
	end
	local line = ns.GameInteractLine()
	if PROMPT_LINES[line] then
		return "p", line
	elseif (line == "targetloot" or line == "target") and Ask("UnitIsInInteractRange", "target") then
		return "p", line
	end
	return "o", line
end

-- What the next press of the prompt's button does: "p", "c" or "o" (nil: the prompt is Off).
function ns.PromptNext()
	if not ns.PromptOn() or not SecureCmdOptionParse then
		return nil
	end
	local own = ns.CombatAction("", ns.db.prompt.spot)
	local game = ns.GameButton and ns.GameButton("", "left")
	local after = ns.PromptAfterMacro(game and game.GetName and game:GetName(), own) ~= nil
	local pick = SecureCmdOptionParse(ns.PromptCondition(after))
	if pick == "m" then
		pick = ns.PromptMark()
	end
	return pick or "o"
end

-- What the plate says now, or nil when it is hidden: { label = "Interact" or "Loot", name or nil,
-- unit }. Shown only where the next press is the game's Interact (promise 2). In a fight "c"
-- shows only for an object Lua can read in reach (unseen whether it can there).
-- A corpse with loot in reach while a living enemy is targeted: the press goes to the enemy, so the
-- plate says why it can't loot (the author, 12 Dec 5:22 PM CT: "inform them ... it needs to be short").
-- Its button is the game's Back ({right}), which clears the target, while FamiliarPad has nothing of
-- its own there; else the words alone.
local function BlockedLoot()
	if not LivingEnemyTarget() then
		return nil
	end
	if not Ask("UnitExists", "softinteract") or not Ask("UnitHasLootInteraction", "softinteract") then
		return nil
	end
	if Ask("UnitIsInInteractRange", "softinteract") == false then
		return nil
	end
	local name = Ask("UnitName", "softinteract")
	local back = ns.CombatAction and ns.CombatAction("", "right") == nil
	return { label = "Clear Target to Loot", blocked = true, spot = back and "right" or nil,
		name = type(name) == "string" and name ~= "" and name or nil, unit = "softinteract" }
end
ns.PromptBlockedLoot = BlockedLoot

function ns.PromptNow()
	local nextPress = ns.PromptNext()
	if nextPress == "o" then
		return BlockedLoot()
	end
	if nextPress ~= "p" and nextPress ~= "c" then
		return nil
	end
	local unit, loot
	if InCombatLockdown() or (UnitAffectingCombat and UnitAffectingCombat("player")) then
		local soft = Ask("UnitExists", "softinteract") or Ask("UnitIsGameObject", "softinteract")
		if not soft then
			return nil
		end
		-- (Out of reach the game's press does something else: no plate. Unreadable: the macro check said so.)
		if Ask("UnitIsInInteractRange", "softinteract") == false then
			return nil
		end
		if nextPress == "c" and not Ask("UnitIsGameObject", "softinteract") then
			return nil
		end
		unit, loot = "softinteract", Ask("UnitHasLootInteraction", "softinteract")
	else
		local _, line = ns.PromptMark()
		if line == "pet" then
			return { label = ns.GameText("INTERACT", "Interact") }
		end
		unit = (line == "softloot" or line == "soft") and "softinteract" or "target"
		loot = line == "softloot" or line == "targetloot"
	end
	local name = Ask("UnitName", unit)
	return { label = loot and ns.GameText("LOOT", "Loot") or ns.GameText("INTERACT", "Interact"),
		name = type(name) == "string" and name ~= "" and name or nil, unit = unit }
end

-- The switch. On: an Attack line pick moves onto the button once, where the button holds the
-- game's Interact (each talent group with a pick).
function ns.SetPrompt(on)
	ns.db.prompt.on = on and true or false
	if on then
		local spot = ns.db.prompt.spot
		for group, settings in pairs(ns.char.interact) do
			local face = ns.GetBind("", spot, group)
			local holdsInteract = spot == "left" and not (face and (face.combat or face.off))
			if settings.attack and holdsInteract and ns.ValidAction(settings.attack) then
				ns.SetBind("", spot, "combat", settings.attack, group)
				ns.Log("bind", "Interact Prompt: %s moved onto the button (group %s)", ns.ActionText(settings.attack), tostring(group))
				settings.attack = nil
			end
		end
	end
	promptPart.Look("Interact Prompt " .. (on and "On" or "Off"))
	Changed("Interact Prompt " .. (on and "On" or "Off"))
end

function ns.SetPromptSpot(spot)
	assert(ns.GAME_FACE[spot], "a face button")
	ns.db.prompt.spot = spot
	Changed("Interact Prompt on " .. spot)
end

-- Out of a fight Lua keeps the mark on the button; at a fight's start it goes back to "o" (the
-- macro options decide there; Controller Forever clears its mark the same way).
local promptTicker
local lastTick
-- Whether the prompt's ticker runs, and how long since it last ran (Prompt.Why).
function ns.PromptTicking()
	return promptTicker ~= nil, lastTick and (GetTime() - lastTick) or nil
end
local function PromptWatch()
	lastTick = GetTime()
	if ns.PromptMarked and not InCombatLockdown() then
		ns.PromptMarked((ns.PromptMark()))
	end
	ns.Send("PROMPT_TICK")
end
ns.PromptLook = PromptWatch
local function PromptStop()
	if promptTicker then
		promptTicker:Cancel()
		promptTicker = nil
		ns.Send("PROMPT_TICK")
	end
end
local function PromptStart()
	if promptPart.on and not promptTicker then
		promptTicker = promptPart.Ticker(0.1, PromptWatch)
		PromptWatch()
	elseif not promptPart.on then
		PromptStop()
	end
end
ns.PromptWatch = PromptStart
promptPart.Enable = PromptStart
promptPart.Disable = PromptStop
promptPart.Listen("BINDS_APPLIED", function()
	PromptStart()
	if promptTicker then
		PromptWatch()
	end
end)
for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_SOFT_INTERACT_CHANGED", "PLAYER_REGEN_ENABLED" }) do
	promptPart.On(event, function()
		if promptTicker then
			PromptWatch()
		end
	end)
end
-- (A reaction, not an off: the prompt stays awake in a fight; the mark goes back to "o" as it starts.)
promptPart.On("PLAYER_REGEN_DISABLED", function()
	if ns.PromptMarked then
		ns.PromptMarked("o")
	end
end)
