-- Screen Layouts (spec "Screen Layout", step 2; doc "FamiliarPad: the whole-screen HUD gap"): the whole
-- screen as one named thing. A Screen Layout is one of the game's Edit Mode layouts, with what FamiliarPad
-- keeps under its name: its own pieces' places (Core/Layouts.lua, layoutPlaces), and here the Button Layout
-- in use and the look settings below. Switching layout (Core/Layouts.lua Follow) keeps them for the one left
-- and puts back the new one's, so places, look and Button Layout change together and switching back restores
-- the first exactly. A Screen Layout rearranges and restyles; it never changes what a button does: no binds,
-- no ring, no behaviour setting (targeting, camera, Double Tap) is in it.
--
--   SL.Keep(name)        records the Button Layout in use and the look settings for that layout's name
--   SL.PutBack(name)     puts them back (out of a fight: Layouts.Follow waits for its end); false if none kept
--   SL.Code(name)        the layout as a code: "FamiliarPadScreen1:", its name, the screen size it was made on,
--                        the game's pieces (as numbers, from C_EditMode's own layout data, never its layout
--                        text), FamiliarPad's places, the look and the Button Layout whole
--   SL.Read(code)        the code read back as data and checked; never run. { ... } or nil, why, next step
--   SL.Import(code)      adds a new account layout under a free name, never over one, fitted to this screen;
--                        the Button Layout in it is kept under a free name, never over one of the player's.
--                        Not switched to: picking it is the player's. The name, or nil, why, next step
--   SL.Fit(x, y, fromW, fromH, toW, toH)   a place from the middle, kept in the same relation to the edges
--                        and the middle on another screen size, and on it

local _, ns = ...

local SL = {}
ns.ScreenLayouts = SL

ns.defaults.screenLayouts = {} -- the game layout's name -> { button = a Button Layout's name, look = { ... } }

local PREFIX = "FamiliarPadScreen1:"
SL.PREFIX = PREFIX
local MOST_LETTERS = 120000

-- The look settings a Screen Layout keeps (the spec's table): which experience bar shows and how, the cast
-- bar's and the crosshair's look, and the bar's empty slots and button pictures. Places and sizes are the
-- pieces' own (layoutPlaces); a Button Layout holds the buttons' shape.
SL.LOOK = {
	progress = { "show", "style", "words", "pet", "background", "height", "motion" },
	cast = { "show", "width", "height", "name", "time", "target", "interrupt" },
	crosshair = { "look", "colour", "size", "edge" },
	bar = { "empty", "prompts" },
}

local function Copy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for key, inner in pairs(value) do
		out[key] = Copy(inner)
	end
	return out
end

local function LookNow()
	local look = {}
	for group, keys in pairs(SL.LOOK) do
		local db = ns.db[group] or {}
		look[group] = {}
		for _, key in ipairs(keys) do
			look[group][key] = Copy(db[key])
		end
	end
	return look
end
SL.LookNow = LookNow

-- (Each value checked against its default's type; a word only of letters: data only, never anything run.)
local function CleanLook(look)
	if type(look) ~= "table" then
		return nil
	end
	local out = {}
	for group, keys in pairs(SL.LOOK) do
		local given, defaults = look[group], ns.defaults[group] or {}
		if type(given) == "table" then
			out[group] = {}
			for _, key in ipairs(keys) do
				local value, default = given[key], defaults[key]
				if value ~= nil and type(value) == type(default) and (type(value) ~= "string" or value:match("^%a+$")) then
					out[group][key] = value
				end
			end
		end
	end
	return out
end

local function ApplyLook(look)
	for group, values in pairs(look or {}) do
		local db = ns.db[group]
		if type(db) == "table" then
			for key, value in pairs(values) do
				db[key] = Copy(value)
			end
		end
	end
	local UI = ns.UI or {}
	for _, owner in ipairs({ "ProgressBars", "CastBar", "CastRing", "Crosshair", "Bar" }) do
		local apply = UI[owner] and UI[owner].Apply
		if apply then
			ns.RunHandler("screen layout look: " .. owner, apply)
		end
	end
end

local function Records()
	if type(ns.db.screenLayouts) ~= "table" then
		ns.db.screenLayouts = {}
	end
	return ns.db.screenLayouts
end
SL.Records = Records

-- withButton false: the look only, the Button Layout kept as it was (a layout another character left).
function SL.Keep(name, withButton)
	if not name then
		return
	end
	local old = Records()[name]
	local button = (ns.BarLayouts.Current())
	if withButton == false then
		button = old and old.button
	end
	Records()[name] = { button = button, look = LookNow() }
end

function SL.PutBack(name, withButton)
	local record = name and Records()[name]
	if not record or InCombatLockdown() then
		return false
	end
	ApplyLook(record.look)
	local M = ns.BarLayouts
	if withButton ~= false and record.button and M.Get(record.button) and record.button ~= (M.Current()) then
		M.Pick(record.button)
	end
	ns.Log("ui", "screen layout %s: look and Button Layout %s put back", name, tostring(record.button))
	return true
end

-- Renamed or deleted with its game layout (Core/Layouts.lua).
function SL.Renamed(old, new)
	local records = Records()
	records[new], records[old] = records[old], nil
end
function SL.Deleted(name)
	Records()[name] = nil
end

---------------------------------------------------------------------------
-- Another screen size: a place nearer an edge than the middle keeps its distance from that edge; one nearer
-- the middle keeps its distance from the middle; then it is kept on the screen.

local function Axis(value, from, to)
	if math.abs(value) > from / 2 then
		local sign = value < 0 and -1 or 1
		value = sign * (to - (from - math.abs(value)))
	end
	return math.max(-to, math.min(to, value))
end
function SL.Fit(x, y, fromW, fromH, toW, toH)
	return Axis(x, fromW / 2, toW / 2), Axis(y, fromH / 2, toH / 2)
end

-- FamiliarPad's places: every { x, y } in a piece's kept settings is a middle from the screen's middle.
local function FitPlaces(value, fromW, fromH, toW, toH, depth)
	if type(value) ~= "table" or depth > 4 then
		return
	end
	if type(value.x) == "number" and type(value.y) == "number" then
		value.x, value.y = SL.Fit(value.x, value.y, fromW, fromH, toW, toH)
		value.x, value.y = math.floor(value.x + 0.5), math.floor(value.y + 0.5)
	end
	for _, inner in pairs(value) do
		FitPlaces(inner, fromW, fromH, toW, toH, depth + 1)
	end
end

-- The game's pieces: an offset along an edge it is anchored to stays (kept on the screen); one from the
-- middle is fitted as FamiliarPad's.
local function FitSystem(system, fromW, fromH, toW, toH)
	local anchor = system.anchorInfo
	local point = anchor.point
	local xEdge, yEdge = point:find("LEFT") or point:find("RIGHT"), point:find("TOP") or point:find("BOTTOM")
	if xEdge then
		anchor.offsetX = math.max(-toW, math.min(toW, anchor.offsetX))
	else
		anchor.offsetX = Axis(anchor.offsetX, fromW / 2, toW / 2)
	end
	if yEdge then
		anchor.offsetY = math.max(-toH, math.min(toH, anchor.offsetY))
	else
		anchor.offsetY = Axis(anchor.offsetY, fromH / 2, toH / 2)
	end
end

---------------------------------------------------------------------------
-- The code.

local POINTS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true, BOTTOMLEFT = true,
	BOTTOM = true, BOTTOMRIGHT = true }

-- One of the game's pieces as C_EditMode keeps it, numbers and point names only; nil if anything else.
local function CleanSystem(system)
	if type(system) ~= "table" or type(system.system) ~= "number" then
		return nil
	end
	local anchor = system.anchorInfo
	if type(anchor) ~= "table" or not POINTS[anchor.point] or not POINTS[anchor.relativePoint]
		or type(anchor.relativeTo) ~= "string" or not anchor.relativeTo:match("^[%w_]+$")
		or type(anchor.offsetX) ~= "number" or type(anchor.offsetY) ~= "number" then
		return nil
	end
	local out = { system = system.system, systemIndex = type(system.systemIndex) == "number" and system.systemIndex or nil,
		anchorInfo = { point = anchor.point, relativeTo = anchor.relativeTo, relativePoint = anchor.relativePoint,
			offsetX = anchor.offsetX, offsetY = anchor.offsetY },
		isInDefaultPosition = system.isInDefaultPosition == true or nil }
	if type(system.settings) == "table" then
		out.settings = {}
		for _, setting in ipairs(system.settings) do
			if type(setting) == "table" and type(setting.setting) == "number" and type(setting.value) == "number" then
				out.settings[#out.settings + 1] = { setting = setting.setting, value = setting.value }
			end
		end
	end
	return out
end

-- FamiliarPad's places: only its own pieces' ids, only numbers, words and true / false.
local function CleanPlain(value, depth)
	local kind = type(value)
	if kind == "number" or kind == "boolean" or (kind == "string" and #value <= 40 and value:match("^[%w_ ]*$")) then
		return value
	end
	if kind ~= "table" or depth > 4 then
		return nil
	end
	local out = {}
	for key, inner in pairs(value) do
		if type(key) == "string" or type(key) == "number" then
			out[key] = CleanPlain(inner, depth + 1)
		end
	end
	return out
end
local function CleanPlaces(places)
	local out = {}
	if type(places) ~= "table" then
		return out
	end
	for _, piece in ipairs(ns.PIECES or {}) do
		if piece.own and piece.Restore and type(places[piece.id]) == "table" then
			out[piece.id] = CleanPlain(places[piece.id], 0)
		end
	end
	return out
end

local function Entry(name)
	for _, entry in ipairs((ns.Layouts.List())) do
		if entry.name == name then
			return entry
		end
	end
end

local function ScreenSize()
	return math.floor(UIParent:GetWidth() + 0.5), math.floor(UIParent:GetHeight() + 0.5)
end

function SL.Code(name)
	local entry = Entry(name)
	if not entry then
		return nil
	end
	local inUse = ns.Layouts.InUse()
	if inUse and inUse.name == name then
		ns.Layouts.Keep(name) -- (as it is on the screen now)
	end
	local record = Records()[name] or {}
	local systems = {}
	for _, system in ipairs(entry.layout and entry.layout.systems or {}) do
		systems[#systems + 1] = CleanSystem(system)
	end
	local M = ns.BarLayouts
	local button = record.button and M.Get(record.button) and { name = record.button, layout = M.Validate(M.Get(record.button)) }
	local w, h = ScreenSize()
	return PREFIX .. ns.EncodeText({ name = name, screen = { w = w, h = h }, systems = systems,
		places = CleanPlaces(ns.db.layoutPlaces[name]), look = record.look, button = button })
end

local function Refuse(why, next)
	return nil, why, next
end

function SL.Read(code)
	local paste = "Paste the whole code, starting at " .. PREFIX
	if type(code) ~= "string" then
		return Refuse("there is no code", paste)
	end
	if #code > MOST_LETTERS then
		return Refuse("the code is too long to be a screen layout", "Copy the whole code again: it may have been added to.")
	end
	code = code:gsub("%s", "")
	if code == "" then
		return Refuse("there is no code", paste)
	end
	if ns.BarKeep and code:sub(1, #ns.BarKeep.PREFIX) == ns.BarKeep.PREFIX then
		return Refuse("it is a Button Layout's code, not a screen layout's", "Import it on Interface › Bar, under Your Button Layouts.")
	end
	if code:sub(1, #PREFIX) ~= PREFIX then
		return Refuse("it is not a FamiliarPad screen layout's code", paste)
	end
	local value = ns.DecodeText(code, #PREFIX + 1)
	if type(value) ~= "table" or type(value.screen) ~= "table" or type(value.screen.w) ~= "number"
		or type(value.screen.h) ~= "number" or value.screen.w < 100 or value.screen.h < 100 then
		return Refuse("the code is damaged", "Copy the whole code again: it may have been cut short.")
	end
	local read = { name = type(value.name) == "string" and value.name or "Imported", screen = { w = value.screen.w, h = value.screen.h },
		systems = {}, places = CleanPlaces(value.places), look = CleanLook(value.look) }
	for _, system in ipairs(type(value.systems) == "table" and value.systems or {}) do
		read.systems[#read.systems + 1] = CleanSystem(system)
	end
	if type(value.button) == "table" and type(value.button.layout) == "table" then
		local layout, why = ns.BarLayouts.Validate(value.button.layout)
		if not layout then
			return Refuse("its Button Layout breaks a rule: " .. tostring(why), "Ask its maker to share it again from FamiliarPad.")
		end
		read.button = { name = type(value.button.name) == "string" and value.button.name or "Imported", layout = layout }
	end
	return read
end

-- The first free game layout name from name: itself, else "name 2" (the game's 30 letters).
local function FreeLayoutName(name)
	local base = (name or ""):gsub("|", ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, 30)
	if base == "" then
		base = "Imported"
	end
	if not ns.Layouts.NameProblem(base) then
		return base
	end
	for number = 2, 99 do
		local tail = " " .. number
		local try = base:sub(1, 30 - #tail) .. tail
		if not ns.Layouts.NameProblem(try) then
			return try
		end
	end
end

local function Same(a, b)
	if type(a) ~= type(b) then
		return false
	end
	if type(a) ~= "table" then
		return a == b
	end
	for key, value in pairs(a) do
		if not Same(value, b[key]) then
			return false
		end
	end
	for key in pairs(b) do
		if a[key] == nil then
			return false
		end
	end
	return true
end

function SL.Import(code)
	if InCombatLockdown() then
		return Refuse("in combat", "Import it again after the fight.")
	end
	local read, why, next = SL.Read(code)
	if not read then
		ns.Log("ui", "screen layouts: not imported: %s", why)
		return nil, why, next
	end
	local room, full = ns.Layouts.Room()
	if not room then
		return Refuse(full, "Delete one of your layouts in Edit Mode, then import it again.")
	end
	local name = FreeLayoutName(read.name)
	if not name then
		return Refuse("every name like it is taken", "Rename or delete one of your layouts, then import it again.")
	end
	local w, h = ScreenSize()
	for _, system in ipairs(read.systems) do
		FitSystem(system, read.screen.w, read.screen.h, w, h)
	end
	FitPlaces(read.places, read.screen.w, read.screen.h, w, h, 0)
	-- (Its Button Layout first, under a free name: never over one of the player's, never a ready-made one.)
	local button
	local M = ns.BarLayouts
	local ready = read.button and M.Ready(read.button.name) and M.Get(read.button.name)
	local saved = false -- (a copy saved here, taken away again if the layout can't be added)
	if ready and Same(M.Validate(ready), read.button.layout) then
		button = read.button.name -- (a ready-made one as it ships: named, nothing saved)
	elseif read.button then
		saved = true
		button = ns.BarKeep.FreeName(read.button.name)
		local ok, problem = nil, nil
		if button then
			ok, problem = ns.BarLayouts.Save(button, read.button.layout)
		end
		if not ok then
			return Refuse(problem or "every Button Layout name like it is taken", "Delete or rename one of your Button Layouts, then import it again.")
		end
	end
	local added, problem = ns.Layouts.Add(name, read.systems)
	if not added then
		if saved and button then
			ns.BarLayouts.Delete(button)
		end
		return Refuse(problem, "Import it again out of a fight.")
	end
	ns.db.layoutPlaces[name] = read.places
	Records()[name] = { button = button, look = read.look }
	ns.Log("ui", "screen layouts: imported %s (made on %dx%d)%s", name, read.screen.w, read.screen.h,
		button and (", Button Layout " .. button) or "")
	return name
end
