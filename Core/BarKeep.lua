-- Keeping bar layouts (Bar Builder, Interface › Bar's Your Bar Layouts): Undo for 10 minutes, and Share and
-- Import as a code. Uses Core/BarLayouts.lua's contract (ns.BarLayouts) and nothing else of the bar's. No
-- frames, no game calls but the clock.
--
--   K.Before(why, name)   remembers this character's picks and the bar layout called name as they are, just
--                         before a change Undo should take back: "Customize Bar" (UI.BarBuilder, once a visit,
--                         before its first change, with the name as it is then: "Cross" before its copy is
--                         made), "Delete", "Import". The last one is what Undo takes back.
--   K.UndoLeft()          seconds left and its why, or nil: 10 minutes, on this character, until the game
--                         restarts (the clock starts again then, as Profiles' Undo)
--   K.Undo()              puts the picks back, the bar layout back under its name, and takes away the ones
--                         made since (the copy Customize Bar made, the one imported): true, or nil and why
--   K.Code(name)          the bar layout as a code: "FamiliarPadBar1:" and its name and pieces. No character,
--                         no spells, no actions: a bar layout holds none
--   K.Read(code)          { name, layout } (checked: BarLayouts.Validate), or nil, why, the next step in words.
--                         Reads data only; never runs any of it
--   K.Import(code)        keeps it under its own name, or the first free one ("My Bar 2"): never over one
--                         of the player's, never a ready-made one's. The name, or nil, why, next step
--   K.FreeName(name)      that free name

local _, ns = ...

local K = {}
ns.BarKeep = K

local PREFIX = "FamiliarPadBar1:"
local PROFILE_PREFIX = "FamiliarPad1:" -- (Core/Profiles.lua's: a profile pasted here by mistake)
local UNDO_SECONDS = 600
local MOST_LETTERS = 60000 -- (a full bar layout, 16 groups of every button moved, is about 20000)
K.PREFIX, K.UNDO_SECONDS = PREFIX, UNDO_SECONDS

local function Layouts()
	return ns.BarLayouts
end

local function Copy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in pairs(value) do
		copy[key] = Copy(inner)
	end
	return copy
end

-- The player's own bar layouts' names, as a set.
local function OwnNames()
	local names = {}
	for _, entry in ipairs(Layouts().List()) do
		if not entry.ready then
			names[entry.name] = true
		end
	end
	return names
end

local function Taken(name)
	for _, entry in ipairs(Layouts().List()) do
		if entry.name:lower() == name:lower() then
			return true
		end
	end
	return false
end

-- Undo ------------------------------------------------------------------------------------------------

function K.Before(why, name)
	local char = ns.char
	if not char then
		return
	end
	local M = Layouts()
	local own = type(name) == "string" and not M.Ready(name) and M.Get(name)
	char.barUndo = { at = GetTime(), why = why, name = own and name or nil, layout = own and Copy(own) or nil,
		picks = Copy(type(char.barLayout) == "table" and char.barLayout or {}), names = OwnNames() }
	ns.Log("bar", "bar layouts: undo kept (%s%s)", tostring(why), name and (" " .. name) or "")
end

function K.UndoLeft()
	local undo = ns.char and ns.char.barUndo
	if type(undo) ~= "table" or type(undo.at) ~= "number" then
		return nil
	end
	local since = GetTime() - undo.at
	if since < 0 or since > UNDO_SECONDS then
		return nil
	end
	return UNDO_SECONDS - since, undo.why
end

function K.Undo()
	if not K.UndoLeft() then
		return nil, "nothing to undo"
	end
	local M, undo = Layouts(), ns.char.barUndo
	ns.char.barUndo = nil
	-- (The ones made since go: the copy of a ready-made one, an import.)
	for name in pairs(OwnNames()) do
		if not (type(undo.names) == "table" and undo.names[name]) and name ~= undo.name then
			M.Delete(name)
		end
	end
	if type(undo.name) == "string" and type(undo.layout) == "table" then
		M.Save(undo.name, undo.layout)
	end
	ns.char.barLayout = Copy(type(undo.picks) == "table" and undo.picks or {})
	-- (Picked again, so the settings it holds are as it wants and the bar is drawn again.)
	M.Pick((M.Current()))
	ns.Log("bar", "bar layouts: undone (%s)", tostring(undo.why))
	return true
end

-- Share and Import ------------------------------------------------------------------------------------

function K.Code(name)
	local layout = Layouts().Get(name)
	if not layout then
		return nil
	end
	local clean = Layouts().Validate(layout) -- (only what a bar layout may hold: no box size, nothing else)
	return PREFIX .. ns.EncodeText({ name = name, layout = clean })
end

-- The next step for a rule an import broke, in words.
local function NextStep(why)
	local what = why:match("^%d+ ([%a ]+): at most %d+$")
	if what then
		return ("Ask its maker for one with fewer %s."):format(what)
	end
	if why:find("newer FamiliarPad", 1, true) then
		return "Update FamiliarPad, then import it again."
	end
	return "Ask its maker to share it again from FamiliarPad."
end

local function Refuse(why, next)
	return nil, why, next or NextStep(why)
end

function K.Read(code)
	if type(code) ~= "string" then
		return Refuse("there is no code", "Paste the whole code, starting at " .. PREFIX)
	end
	if #code > MOST_LETTERS then
		return Refuse("the code is too long to be a bar layout", "Copy the whole code again: it may have been added to.")
	end
	code = code:gsub("%s", "")
	if code == "" then
		return Refuse("there is no code", "Paste the whole code, starting at " .. PREFIX)
	end
	if code:sub(1, #PROFILE_PREFIX) == PROFILE_PREFIX then
		return Refuse("it is a profile's code, not a bar layout's", "Import it on Profiles, under Share.")
	end
	if code:sub(1, #PREFIX) ~= PREFIX then
		return Refuse("it is not a FamiliarPad bar layout's code", "Copy the whole code, starting at " .. PREFIX)
	end
	local value = ns.DecodeText(code, #PREFIX + 1)
	if type(value) ~= "table" or type(value.layout) ~= "table" then
		return Refuse("the code is damaged", "Copy the whole code again: it may have been cut short.")
	end
	local layout, why = Layouts().Validate(value.layout)
	if not layout then
		return Refuse(why)
	end
	return { name = type(value.name) == "string" and value.name or nil, layout = layout }
end

-- The first free name from name: itself, else "name 2", "name 3" (kept to the longest a name may be).
function K.FreeName(name)
	local M = Layouts()
	local base = type(name) == "string" and name:gsub("|", ""):gsub("^%s+", ""):gsub("%s+$", "") or ""
	if base == "" then
		base = "Imported"
	end
	local most = M.LIMITS.name
	base = base:sub(1, most)
	if M.CleanName(base) and not Taken(base) then
		return base
	end
	for number = 2, 999 do
		local tail = " " .. number
		local try = base:sub(1, most - #tail) .. tail
		if M.CleanName(try) and not Taken(try) then
			return try
		end
	end
	return nil
end

function K.Import(code)
	local read, why, next = K.Read(code)
	if not read then
		ns.Log("bar", "bar layouts: not imported: %s", why)
		return nil, why, next
	end
	local name = K.FreeName(read.name)
	if not name then
		return Refuse("every name like it is taken", "Delete or rename one of yours, then import it again.")
	end
	K.Before("Import")
	local M = Layouts()
	local ok, problem = M.Save(name, read.layout)
	if not ok then
		ns.char.barUndo = nil
		return Refuse(problem)
	end
	M.Pick(name)
	ns.Log("bar", "bar layouts: imported %s", name)
	return name
end
