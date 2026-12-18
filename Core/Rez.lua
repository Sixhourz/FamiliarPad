-- Rez Prompt (the author, 12 Dec 6:19 PM CT: "the plate's nice ... I don't have to custom bind the res
-- spell"; board RezPrompt OK'd 6:22 PM; 6:22 PM "what's the precedent?": a second plate, docs/facts/rezzing.md).
-- Out of a fight, when a dead player is near, a plate names them on the button that already holds the
-- class's rez, and that press rezzes them. No new bind, no special action.
--
-- Facts (docs/facts/rezzing.md): in controller mode the game holds SoftTargetFriend at 0, so nothing
-- hands an add-on "the dead friend in front of you"; a rez with no target is the engine's (the hand
-- cursor, or its TargetAutoFriend pick). Controller Forever 3.9.69's Rez Radar: out of a fight Lua
-- aims a secure button at the best dead player (healers, then tanks, then the rest), skips someone
-- with a rez coming (UnitHasIncomingResurrection), offline, out of range; facts only, own code.
--
-- How: Core/Press.lua marks each layer whose action is the class's rez ("<prefix><mode>rez"). Out
-- of a fight Lua sets the press header's "rezunit" to the pick; the press gives a marked layer that
-- unit while not in a fight and the unit is still dead (restricted: PlayerInCombat, UnitExists,
-- UnitIsDead). In a fight nothing changes: the attribute is cleared as the fight starts.
--
-- Promises (spec doc "Rez Prompt"; tests/test_rez.lua):
--   1. Off, nothing changes: no plate, no unit on any press.
--   2. The plate shows only when a press of the button on it rezzes the player it names: out of a
--      fight, you alive, the rez known and on a button FamiliarPad presses, the player dead (not a
--      ghost), connected, visible, in the rez's range, no rez already coming.
--   3. The button on the plate is the one that holds the rez; the press rezzes the named player.
--   4. Order: your dead friendly target; then healers, tanks, the rest (group order inside each).
--   5. Nothing is bound or set in a fight; in a fight the rez button is as it was.
--   6. The plate is a second one in the Interact Prompt's look, just above where its plate sits, so
--      Interact or Loot on one button and the rez on another both show (the author, 6:22 PM).
--
--   FamiliarPadDB.rez = { on }

local _, ns = ...

-- Its part (Core/Lifecycle.lua): on while Gamepad mode is on and the switch is On, asleep in a fight.
local part = ns.Part("RezPrompt", { on = function() return ns.RezOn() end, fight = "sleep" })

ns.defaults.rez = { on = true }

-- The rez of each class, cast by name (the game casts the highest rank known). A druid's Rebirth
-- can be cast in a fight too; out of a fight it is aimed the same way.
ns.REZ_SPELLS = {
	PALADIN = { name = "Redemption", ids = { 7328, 10322, 10324, 20772, 20773 }, icon = "Interface\\Icons\\Spell_Holy_Resurrection" },
	PRIEST = { name = "Resurrection", ids = { 2006, 2010, 10880, 10881, 20770 }, icon = "Interface\\Icons\\Spell_Holy_Resurrection" },
	SHAMAN = { name = "Ancestral Spirit", ids = { 2008, 20609, 20610, 20776, 20777 }, icon = "Interface\\Icons\\Spell_Nature_Regenerate" },
	DRUID = { name = "Rebirth", ids = { 20484, 20739, 20742, 20747, 20748 }, icon = "Interface\\Icons\\Spell_Nature_Reincarnation" },
}
-- Classes that can rez, for the order when the game has no roles set.
local HEALER_CLASS = { PALADIN = true, PRIEST = true, SHAMAN = true, DRUID = true }

-- How plates share the screen (the author, 12 Dec 6:24 PM CT: "what if in the future there are 5
-- different things"; 14 Dec 6:30 AM CT, after asking how games do it: one at a time, ranked): one
-- plate, the highest in PROMPT_RANK that has something to say; the next shows once that one is
-- done, out of reach or the target changes. Lines for one button never stack: the Interact
-- button's Loot, Interact and quest item are one line by the game's own order.
-- (New Rank second, the author 14 Dec: right after training the trainer is in front, and Interact
-- would hide it every time.)
ns.PROMPT_RANK = { "rez", "newrank", "interact", "options" }
ns.PROMPT_MAX = 1
function ns.PromptShows(kind, wanting)
	local count = 0
	for _, each in ipairs(ns.PROMPT_RANK) do
		if wanting[each] then
			count = count + 1
			if each == kind then
				return count <= ns.PROMPT_MAX
			end
		end
	end
	return false
end

local function Class(unit)
	local ok, _, class = pcall(UnitClass, unit)
	return ok and type(class) == "string" and class or nil
end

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
	if not ok or (ns.Secret and ns.Secret(value)) then
		return nil
	end
	return value
end

function ns.RezOn()
	return ns.db ~= nil and type(ns.db.rez) == "table" and ns.db.rez.on ~= false
end

-- The player's rez: { name, ids, icon } when the class has one and knows a rank of it, else nil.
function ns.RezSpell()
	local class = Class("player")
	local rez = class and ns.REZ_SPELLS[class]
	if not rez then
		return nil
	end
	for _, id in ipairs(rez.ids) do
		if ns.SpellKnown(id) then
			return rez
		end
	end
	return nil
end

-- Whether an action is the class's rez (any rank), so its layer carries the mark.
function ns.RezMark(action)
	if type(action) ~= "table" then
		return false
	end
	local thing = action.kind == "action" and action.shows or action
	if not thing or thing.kind ~= "spell" or not thing.id then
		return false
	end
	local class = Class("player")
	local rez = class and ns.REZ_SPELLS[class]
	if not rez then
		return false
	end
	for _, id in ipairs(rez.ids) do
		if id == thing.id then
			return true
		end
	end
	return Ask("C_Spell.GetSpellName", thing.id) == rez.name
end

-- Whether a button holds the rez on any live set (it is FamiliarPad's then, Core/Press.lua), while On.
function ns.RezSpot(spot)
	if not ns.RezOn() then
		return false
	end
	for _, layer in ipairs(ns.BIND_LAYERS) do
		if ns.LayerLive(layer) and ns.CanBind(layer, spot) then
			local bind = ns.GetBind(layer, spot) or {}
			if ns.RezMark(ns.CombatAction(layer, spot)) or (ns.db.idleButtons and ns.RezMark(bind.idle)) then
				return true
			end
		end
	end
	return false
end

-- The button that holds the rez: layer and spot, on a button FamiliarPad presses; nil when none.
-- The bare set first, then the game's order of sets; buttons in ns.SPOTS order.
function ns.RezButton()
	for _, layer in ipairs(ns.BIND_LAYERS) do
		if ns.LayerLive(layer) then
			for _, entry in ipairs(ns.SPOTS) do
				local spot = entry.spot
				if ns.CanBind(layer, spot) and ns.SpotButton(spot) then
					local bind = ns.GetBind(layer, spot) or {}
					local idle = ns.db.idleButtons and bind.idle
					if ns.RezMark(ns.CombatAction(layer, spot)) or ns.RezMark(idle) then
						return layer, spot
					end
				end
			end
		end
	end
	return nil
end

-- The units a rez may go to, in order (promise 4): the target, then the group by rank.
local function Rank(unit)
	local role = Ask("UnitGroupRolesAssigned", unit)
	if role == "HEALER" then
		return 1
	elseif role == "TANK" then
		return 2
	elseif role == "DAMAGER" then
		return 3
	end
	return HEALER_CLASS[Class(unit)] and 1 or 3
end
function ns.RezUnits()
	local list = { "target" }
	local group = {}
	if Ask("IsInRaid") then
		for index = 1, 40 do
			group[#group + 1] = "raid" .. index
		end
	elseif Ask("IsInGroup") then
		for index = 1, 4 do
			group[#group + 1] = "party" .. index
		end
	end
	local ranks = {}
	for order, unit in ipairs(group) do
		ranks[unit] = Rank(unit) * 100 + order
	end
	table.sort(group, function(a, b) return ranks[a] < ranks[b] end)
	for _, unit in ipairs(group) do
		list[#list + 1] = unit
	end
	return list
end

-- Whether a unit can take the rez now (promise 2), and why not, for the log.
function ns.RezFits(unit, rez)
	if not Ask("UnitExists", unit) or Ask("UnitIsUnit", unit, "player") then
		return false, "none"
	end
	if not Ask("UnitIsPlayer", unit) or not (Ask("UnitIsFriend", "player", unit) or Ask("UnitCanAssist", "player", unit)) then
		return false, "not a friendly player"
	end
	if not Ask("UnitIsDead", unit) or Ask("UnitIsGhost", unit) then
		return false, "not dead"
	end
	if Ask("UnitIsConnected", unit) == false then
		return false, "offline"
	end
	if Ask("UnitHasIncomingResurrection", unit) then
		return false, "rez coming"
	end
	if Ask("UnitIsVisible", unit) == false then
		return false, "out of sight"
	end
	local range = Ask("C_Spell.IsSpellInRange", rez.name, unit)
	if range ~= true then
		return false, "out of range"
	end
	return true
end

-- What the rez plate says now, or nil (promise 2): { label, name, unit, layer, spot, icon, rez }.
function ns.RezNow()
	if not part.on then
		return nil
	end
	if InCombatLockdown() or Ask("UnitAffectingCombat", "player") or Ask("UnitIsDeadOrGhost", "player") then
		return nil
	end
	local rez = ns.RezSpell()
	if not rez then
		return nil
	end
	-- (The dead player first, the button only then: the walk of every button is the dear part, and
	-- nearly always nobody is dead. The author's /fpad perf, 18 Dec: Rez Prompt 0.03 to 0.19 ms a frame.)
	local seen = {}
	for _, unit in ipairs(ns.RezUnits()) do
		local guid = Ask("UnitGUID", unit) or unit
		if not seen[guid] then
			seen[guid] = true
			if ns.RezFits(unit, rez) then
				local layer, spot = ns.RezButton()
				if not layer then
					return nil
				end
				local name = Ask("UnitName", unit)
				return { label = rez.name, name = type(name) == "string" and name ~= "" and name or nil, unit = unit,
					layer = layer, spot = spot, icon = rez.icon, rez = true }
			end
		end
	end
	return nil
end

-- The watch: out of a fight, five times a second while the switch is On, the pick goes onto the
-- press header and the plate is told. Cleared as a fight starts (promise 5).
local header = ns.pressHeader
local aimed
local function Aim(unit)
	if unit == aimed or InCombatLockdown() then
		return
	end
	aimed = unit
	header:SetAttribute("rezunit", unit)
	ns.Log("press", "rez aims at %s", unit or "nobody")
end
ns.RezAim = Aim
-- The watch's last pick: the plate reads it (ns.RezShown) rather than ask again on every other plate's
-- tick, and is told (REZ_TICK) only when it changes.
local said, current, sent
function ns.RezShown()
	return current
end
local function Watch()
	local now = ns.RezNow()
	current = now
	Aim(now and now.unit or nil)
	local text = now and ("%s on %s"):format(now.name or "?", ns.BindName(now.layer, now.spot)) or nil
	if text ~= said then
		said = text
		ns.Log("press", "rez plate %s", text or "gone")
	end
	local key = text and (text .. "\0" .. tostring(now.unit)) or false
	if key ~= sent then
		sent = key
		ns.Send("REZ_TICK")
	end
end
ns.RezLook = Watch
-- The ticker runs while the part is on and the class knows its rez. The part is off with Gamepad mode
-- off, the switch Off, and in a fight (it sleeps: off as the fight starts, back after it, Core/Lifecycle.lua).
local ticker
local function Stop()
	if ticker then
		ticker:Cancel()
		ticker = nil
	end
	if aimed and InCombatLockdown() then
		-- (The press clears it in a fight by itself: PlayerInCombat in the press's snippet.)
		ns.Log("press", "rez watch: off in a fight, the aim left for the press to ignore")
	end
	Aim(nil)
	current, sent = nil, nil
	ns.Send("REZ_TICK")
end
local function Start()
	local want = part.on and ns.RezSpell() ~= nil
	if want and InCombatLockdown() then
		-- (Not known whether a sleeping part can find itself on in a lockdown: a login in a fight.)
		ns.Log("press", "rez watch: not started, in a fight")
		want = false
	end
	if want and not ticker then
		ticker = part.Ticker(0.2, Watch)
		Watch()
	elseif not want and ticker then
		Stop()
	end
end
ns.RezWatch = Start
part.Enable = Start
part.Disable = Stop
part.Listen("BINDS_APPLIED", Start)
part.On("SPELLS_CHANGED", Start)

function ns.SetRez(on)
	ns.db.rez.on = on and true or false
	ns.Log("bind", "Rez Prompt: %s", on and "On" or "Off")
	ns.ApplyBinds("Rez Prompt " .. (on and "On" or "Off"))
	part.Look("Rez Prompt " .. (on and "On" or "Off"))
	ns.Send("REZ_TICK")
end
