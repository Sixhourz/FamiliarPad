-- The ledger (the lifecycle, step 5; the author 14 Dec 9:14 AM CT "Everything off"): THE one place the game
-- settings FamiliarPad holds are written and given back. A feature holds a setting (ns.Hold) and lets it go
-- (ns.Release); the ledger keeps what the game had before, in the saved file where the game keeps that
-- setting (C_CVar.GetCVarInfo: a setting the game stores for the character in the character's file, every
-- other in the account's), so another character's login, a reload or a crash still finds it.
--
--   ns.Hold(who, cvar, value)        FamiliarPad wants cvar at value (who: the feature, a word); the first
--                                    hold of a setting keeps the game's value as "before"
--                                    (Holding the value already held writes nothing, even if the game's
--                                    value has drifted since: a holder that must say it again holds
--                                    another value first, as the ring sticks do with "0" then "1".)
--   ns.HoldsWaitInFights(who)        what who holds is never written in a fight (it waits for the end)
--   ns.Release(who, cvar)            who lets go; when nobody holds it, the game's value goes back
--   ns.Holds(who, cvar)              whether who holds it
--   ns.HeldBy(who)                   the settings who holds, a list
--   ns.HeldLines()                   /fpad check: each held setting, where the game keeps it, secure or not
--
-- Gamepad mode off (the part's Disable, also at a login with it off): each held setting's value now is
-- remembered (a change the player made while on is kept) and "before" is written back. On again (Enable):
-- the value now is read again as the new "before" (the player may have changed it in the game's options
-- while off) and the remembered value written. A held setting left by a session that ended while on
-- (logout, crash) still has the game's "before": off at the next login puts it back, on keeps it.
-- A secure setting (GetCVarInfo), and one held by a feature whose holds wait, is not written in a fight: the ledger
-- writes what is wanted once the fight ends (ns.WhenSafe), and until then nothing it waits to give back is
-- read as a new "before". (Not C_CVar.SetTempCVar: untested for add-ons, the overseer's ruling.)

local _, ns = ...

-- cvar -> { before = the game's value, value = FamiliarPad's, by = { who = true }, out = true when "before"
-- is the one in the game, stale = true when value isn't written yet }
ns.defaults.held = {}
ns.charDefaults.held = {}

local part = ns.Part("Ledger")

local function Info(cvar)
	if not (C_CVar and C_CVar.GetCVarInfo) then
		return false, false
	end
	local value, _, _, character, _, secure = C_CVar.GetCVarInfo(cvar)
	if value == nil then
		return false, false
	end
	return character == true, secure == true
end

-- (The entry, and the table it is in: either file, as an older file or the game's answer put it.)
local function Find(cvar)
	if ns.char and ns.char.held and ns.char.held[cvar] then
		return ns.char.held[cvar], ns.char.held
	end
	if ns.db.held[cvar] then
		return ns.db.held[cvar], ns.db.held
	end
end

local waitsInFights = {} -- who -> true
function ns.HoldsWaitInFights(who)
	waitsInFights[who] = true
end
local function Waits(cvar, entry)
	if not InCombatLockdown() then
		return false
	end
	local _, secure = Info(cvar)
	if secure then
		return true
	end
	for who in pairs(entry.by) do
		if waitsInFights[who] then
			return true
		end
	end
	return entry.released ~= nil and waitsInFights[entry.released] == true
end

local Sync
local function Later()
	ns.WhenSafe("the ledger", function() Sync() end)
end

-- One setting brought to what is wanted: FamiliarPad's value while on and held, else the game's. Answers
-- false when it has to wait for the fight's end.
local function Settle(cvar, entry, store)
	local released = next(entry.by) == nil
	local want = part.on and not released
	if want and (entry.out or entry.stale) or not want and not entry.out then
		if Waits(cvar, entry) then
			return false
		end
	end
	if want then
		if entry.out then
			entry.before = GetCVar(cvar)
		end
		if entry.out or entry.stale then
			SetCVar(cvar, entry.value)
		end
		entry.out, entry.stale = false, nil
	else
		if not entry.out then
			if not entry.stale then
				entry.value = GetCVar(cvar) or entry.value
			end
			if entry.before ~= nil then
				SetCVar(cvar, entry.before)
			end
			entry.out = true
		end
		if released then
			store[cvar] = nil
		end
	end
	return true
end

-- (Each entry in the file the game's answer chooses: an older file, or an answer that changed, moves it.)
local function Place()
	for _, pair in ipairs({ { ns.char.held, ns.db.held, false }, { ns.db.held, ns.char.held, true } }) do
		local from, to, character = pair[1], pair[2], pair[3]
		for cvar, entry in pairs(from) do
			if Info(cvar) == character and to[cvar] == nil then
				to[cvar], from[cvar] = entry, nil
			end
		end
	end
end

Sync = function()
	Place()
	local waiting = false
	for _, store in ipairs({ ns.db.held, ns.char.held }) do
		local cvars = {}
		for cvar in pairs(store) do
			table.insert(cvars, cvar)
		end
		for _, cvar in ipairs(cvars) do
			if not Settle(cvar, store[cvar], store) then
				waiting = true
			end
		end
	end
	if waiting then
		Later()
	end
end

function ns.Hold(who, cvar, value)
	local entry, store = Find(cvar)
	value = tostring(value)
	if not entry then
		store = Info(cvar) and ns.char.held or ns.db.held
		entry = { before = GetCVar(cvar), by = {}, out = true }
		store[cvar] = entry
	end
	entry.by[who] = true
	entry.released = nil
	if entry.value ~= value or entry.out then
		entry.value, entry.stale = value, not entry.out or nil
	end
	if not Settle(cvar, entry, store) then
		Later()
	end
end

function ns.Release(who, cvar)
	local entry, store = Find(cvar)
	if not (entry and entry.by[who]) then
		return
	end
	entry.by[who] = nil
	if next(entry.by) == nil then
		entry.released = who -- (the last to let go: whether the give-back waits for a fight's end)
	end
	if next(entry.by) == nil and not Settle(cvar, entry, store) then
		Later()
	end
end

function ns.Holds(who, cvar)
	local entry = Find(cvar)
	return entry ~= nil and entry.by[who] == true
end

function ns.HeldBy(who)
	local list = {}
	for _, store in ipairs({ ns.db.held, ns.char.held }) do
		for cvar, entry in pairs(store) do
			if entry.by[who] then
				table.insert(list, cvar)
			end
		end
	end
	table.sort(list)
	return list
end

function ns.HeldLines()
	local lines = {}
	for _, store in ipairs({ ns.db.held, ns.char.held }) do
		for cvar, entry in pairs(store) do
			local character, secure = Info(cvar)
			local who = {}
			for name in pairs(entry.by) do
				table.insert(who, name)
			end
			table.sort(who)
			table.insert(lines, ("%s (%s): the game keeps it for the %s%s; in the %s file"):format(cvar,
				table.concat(who, ", "), character and "character" or "account", secure and ", secure" or "",
				store == ns.char.held and "character's" or "account's"))
		end
	end
	table.sort(lines)
	return lines
end

function part.Enable()
	Sync()
end
function part.Disable()
	Sync()
end
