-- WoW Forever's own nameplate settings (blizzard_settingsdefinitions_frame/nameplates.lua,
-- 1.60.1): FamiliarPad shows and changes the game's settings themselves, never copies. Some are
-- plain on / off or number settings; others are "bitfields", one setting holding several
-- checkboxes (Stack Nameplates: Enemy Units, Friendly Units), read and written one box at a
-- time with C_CVar.GetCVarBitfield / SetCVarBitfield, box n = the game's Enum value n.
--
-- Start values: on FamiliarPad's first load, each setting the game has is set once to a value
-- for a controller and a small screen (the table below, the author's ask: "defaults should be best
-- for controller and handheld"; the author, 8 Dec: fine on first load, not only when picked). The
-- game's own values from before are kept: Put Back the Game's Values (Nameplates page, or Off
-- in the setup guide's Screens step) puts them all back, and Set FamiliarPad's Start Values sets
-- them again.

local _, ns = ...

ns.defaults.nameplates = {
	started = false, -- the start values were set (once)
}
-- (The game's values from before are kept by the ledger, Core/Ledger.lua, held by "nameplates".)

local function Exists(cvar)
	return C_CVar and C_CVar.GetCVar and C_CVar.GetCVar(cvar) ~= nil or GetCVar(cvar) ~= nil
end
ns.NameplateSettingExists = Exists

local function Default(cvar)
	return C_CVar and C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(cvar)
end

-- One box of a bitfield setting. The game's default for it, read from the default's text:
-- a version letter, then 6 boxes a letter (blizzard_sharedxmlbase/cvarutil.lua).
function ns.GetBox(cvar, box)
	return C_CVar.GetCVarBitfield(cvar, box) and true or false
end
function ns.SetBox(cvar, box, on)
	C_CVar.SetCVarBitfield(cvar, box, on and true or false)
end
function ns.DefaultBox(cvar, box)
	local text = Default(cvar)
	if type(text) ~= "string" then
		return nil
	end
	local index = box - 1
	local byte = text:byte(2 + math.floor(index / 6))
	if not byte then
		return false
	end
	return math.floor(byte / 2 ^ (index % 6)) % 2 == 1
end

-- FamiliarPad's start values: { setting, value } for plain ones, { setting, box = n, on } for a box.
-- Size starts one step above the game's own.
local function SizeStart()
	local default = tonumber(Default("nameplateSize")) or 2
	return tostring(math.min(5, default + 1))
end
ns.NAMEPLATE_START = {
	{ "nameplateShowAll", "1" }, -- Always Show Nameplates: no V key on a pad
	{ "nameplateShowEnemies", "1" },
	{ "nameplateShowEnemyMinions", "1" }, -- targeting by stick needs them
	{ "nameplateShowEnemyMinus", "0" }, -- less clutter on a small screen
	{ "nameplateShowFriendlyPlayers", "0" },
	{ "nameplateShowFriendlyNpcs", "0" },
	{ "nameplateSize", SizeStart }, -- readable from the couch
	{ "nameplateAuraScale", "1.2" }, -- icons big enough to see
	{ "nameplateStackingTypes", box = 1, on = true }, -- Enemy Units: plates never overlap
	{ "nameplateInfoDisplay", box = 1, on = true }, -- Health Percentage: one short number
	{ "nameplateThreatDisplay", box = 2, on = true }, -- Flash
	{ "nameplateThreatDisplay", box = 3, on = true }, -- Health Bar Color: a colour reads faster than text
	{ "nameplateCastBarDisplay", box = 1, on = true }, -- Spell Name
	{ "nameplateCastBarDisplay", box = 2, on = true }, -- Spell Icon
	{ "nameplateEnemyNpcAuraDisplay", box = 2, on = true }, -- Personal Debuffs: your own dots
}

-- FamiliarPad's start value of one setting (or box), or nil if it has none.
function ns.NameplateStart(cvar, box)
	for _, entry in ipairs(ns.NAMEPLATE_START) do
		if entry[1] == cvar and entry.box == box then
			if box then
				return entry.on
			end
			local value = entry[2]
			return type(value) == "function" and value() or value
		end
	end
end

-- (Not written in a fight, as Start never was: the ledger waits for its end. The overseer, 14 Dec.)
ns.HoldsWaitInFights("nameplates")
local function Start(force)
	local saved = ns.db.nameplates
	if saved.started and not force then
		return
	end
	if InCombatLockdown() then
		-- (A first on in a fight, a login or Gamepad mode turned on: set as it ends.)
		ns.WhenSafe("nameplate start values", function() Start(force) end, { kind = "secure" })
		return
	end
	saved.started = true
	local count = 0
	for _, entry in ipairs(ns.NAMEPLATE_START) do
		local cvar = entry[1]
		if Exists(cvar) then
			if entry.box then
				-- (Held as it is first, so the ledger keeps the game's value; then the box, as held.)
				ns.Hold("nameplates", cvar, GetCVar(cvar))
				ns.SetBox(cvar, entry.box, entry.on)
				ns.Hold("nameplates", cvar, GetCVar(cvar))
			else
				local value = entry[2]
				ns.Hold("nameplates", cvar, type(value) == "function" and value() or value)
			end
			count = count + 1
		end
	end
	ns.Log("ui", "nameplates: start values set (%d)", count)
end
ns.StartNameplates = Start
-- (Set the first time FamiliarPad is on, never at a login with the game's Gamepad mode off: the
-- lifecycle, the author 14 Dec "Everything off". Held by the ledger: with Gamepad mode off the game's values
-- are back, and on again FamiliarPad's, as the player left them on the Nameplates page.)
local part = ns.Part("NameplateStart")
function part.Enable()
	Start()
end

-- Puts back every value the game had before FamiliarPad's start values.
function ns.PutBackNameplates()
	local count = 0
	for _, cvar in ipairs(ns.HeldBy("nameplates")) do
		ns.Release("nameplates", cvar)
		count = count + 1
	end
	ns.Log("ui", "nameplates: put back the game's %d values", count)
	return count
end

