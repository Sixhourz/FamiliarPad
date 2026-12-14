-- The ledger (the lifecycle, step 5; the author 14 Dec 9:14 AM CT "Everything off"): THE one place the game
-- settings FamiliarPad holds are written and given back. A feature holds a setting (ns.Hold) and lets it go
-- (ns.Release); the ledger keeps what the game had before, in the account's saved file (the game keeps
-- these settings for the account, as FamiliarPad's saved before-values always were), so another character's
-- login, a reload or a crash still finds it.
--
--   ns.Hold(who, cvar, value)   FamiliarPad wants cvar at value (who: the feature, a word); the first hold
--                               of a setting keeps the game's value as "before"
--   ns.Release(who, cvar)       who lets go; when nobody holds it, the game's value goes back
--   ns.Holds(who, cvar)         whether who holds it
--
-- Gamepad mode off (the part's Disable, also at a login with it off): each held setting's value now is
-- remembered (a change the player made while on is kept) and "before" is written back. On again (Enable):
-- the value now is read again as the new "before" (the player may have changed it in the game's options
-- while off) and the remembered value written. A held setting left by a session that ended while on
-- (logout, crash) still has the game's "before": off at the next login puts it back, on keeps it.
-- (Not C_CVar.SetTempCVar: untested for add-ons, the overseer's ruling.)

local _, ns = ...

ns.defaults.held = {} -- cvar -> { before = the game's value, value = FamiliarPad's, by = { who = true }, out = true when "before" is in the game }

local part = ns.Part("Ledger")

local function Held()
	return ns.db.held
end

local function Write(cvar, value)
	if value ~= nil then
		SetCVar(cvar, value)
	end
end

function ns.Hold(who, cvar, value)
	local held = Held()
	local entry = held[cvar]
	value = tostring(value)
	if not entry then
		entry = { before = GetCVar(cvar), by = {}, out = not part.on }
		held[cvar] = entry
	end
	entry.by[who] = true
	entry.value = value
	if part.on then
		entry.out = false
		Write(cvar, value)
	end
end

function ns.Release(who, cvar)
	local held = Held()
	local entry = held[cvar]
	if not (entry and entry.by[who]) then
		return
	end
	entry.by[who] = nil
	if next(entry.by) then
		return
	end
	held[cvar] = nil
	if not entry.out then
		Write(cvar, entry.before)
	end
end

function ns.Holds(who, cvar)
	local entry = Held()[cvar]
	return entry ~= nil and entry.by[who] == true
end

function part.Enable()
	local count = 0
	for cvar, entry in pairs(Held()) do
		if entry.out then
			entry.before = GetCVar(cvar)
			entry.out = false
			Write(cvar, entry.value)
			count = count + 1
		end
	end
	if count > 0 then
		ns.Log("ui", "held game settings written again: %d", count)
	end
end

function part.Disable()
	local count = 0
	for cvar, entry in pairs(Held()) do
		if not entry.out then
			entry.value = GetCVar(cvar) or entry.value
			entry.out = true
			Write(cvar, entry.before)
			count = count + 1
		end
	end
	if count > 0 then
		ns.Log("ui", "held game settings given back: %d", count)
	end
end
