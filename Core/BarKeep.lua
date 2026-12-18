-- Keeping bar layouts (Bar Builder, Interface › Bar's Your Bar Layouts): Undo for 10 minutes, and Share and
-- Import as a code. Uses Core/BarLayouts.lua's contract (ns.BarLayouts) and nothing else of the bar's. No
-- frames, no game calls but the clock.
--
--   K.Before(why, name)   remembers this character's picks and the bar layout called name as they are, just
--                         before a change Undo should take back: "Customize Bar" (UI.BarBuilder, once a visit,
--                         before its first change, with the name as it is then: "Cross" before its copy is
--                         made), "Delete", "Import". The last one is what Undo takes back.
--   K.Made(name)          a bar layout that change made (Customize Bar's copy of a ready-made one, right after
--                         BarLayouts.Copy; Import's own): Undo takes it away, and no other
--   K.Covers(name)        whether the Undo kept now made that bar layout (New Bar Layout, Duplicate, a copy,
--                         Import): Customize Bar's first change to it then keeps that Undo, which takes the
--                         whole layout away, rather than starting its own
--   K.UndoLeft()          seconds left and its why, or nil: 10 minutes by the wall clock (time()), on this
--                         character; a /reload or a new login keeps it, a clock gone back ends it
--   K.Undo()              puts the picks back, the bar layout back under its name, and takes away the ones
--                         that change made (K.Made). One made meanwhile by anything else stays: bar layouts are
--                         the account's, Undo is the character's: true, or nil and why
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
	-- (The wall clock, not GetTime: that is the computer's uptime, so after a restart an old Undo came back to
	-- life once the uptime passed it again. docs/facts/other-features.md, "The game's clocks".)
	char.barUndo = { at = time(), why = why, name = own and name or nil, layout = own and Copy(own) or nil,
		picks = Copy(type(char.barLayout) == "table" and char.barLayout or {}), made = {},
		account = ns.db and ns.db.barLayoutPick or nil } -- (the account's pick: Core/Shared.lua, promise 7)
	ns.Log("bar", "bar layouts: undo kept (%s%s)", tostring(why), name and (" " .. name) or "")
end

function K.Made(name)
	local undo = K.UndoLeft() and ns.char.barUndo
	if undo and type(name) == "string" then
		undo.made = type(undo.made) == "table" and undo.made or {}
		table.insert(undo.made, name)
	end
end

function K.Covers(name)
	local undo = K.UndoLeft() and ns.char.barUndo
	for _, made in ipairs(undo and type(undo.made) == "table" and undo.made or {}) do
		if made == name then
			return true
		end
	end
	return false
end

function K.UndoLeft()
	local undo = ns.char and ns.char.barUndo
	if type(undo) ~= "table" or type(undo.at) ~= "number" then
		return nil
	end
	local since = time() - undo.at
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
	-- (What that change made goes: the copy of a ready-made one, an import. Nothing else.)
	for _, name in ipairs(type(undo.made) == "table" and undo.made or {}) do
		if type(name) == "string" and name ~= undo.name and M.Get(name) and not M.Ready(name) then
			M.Delete(name)
		end
	end
	if type(undo.name) == "string" and type(undo.layout) == "table" then
		M.Save(undo.name, undo.layout)
	end
	ns.char.barLayout = Copy(type(undo.picks) == "table" and undo.picks or {})
	if ns.db then
		ns.db.barLayoutPick = type(undo.account) == "string" and undo.account or nil
	end
	-- (Picked again, so the settings it holds are as it wants and the bar is drawn again.)
	M.Pick((M.Current()), nil, true)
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
		return Refuse("the code is too long to be a Button Layout", "Copy the whole code again: it may have been added to.")
	end
	code = code:gsub("%s", "")
	if code == "" then
		return Refuse("there is no code", "Paste the whole code, starting at " .. PREFIX)
	end
	if code:sub(1, #PROFILE_PREFIX) == PROFILE_PREFIX then
		return Refuse("it is a profile's code, not a Button Layout's", "Import it on Profiles, under Share.")
	end
	if code:sub(1, #PREFIX) ~= PREFIX then
		return Refuse("it is not a FamiliarPad Button Layout's code", "Copy the whole code, starting at " .. PREFIX)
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
	K.Made(name)
	M.Pick(name)
	ns.Log("bar", "bar layouts: imported %s", name)
	return name
end
