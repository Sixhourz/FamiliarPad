-- Bar layouts: the on-screen bar as a list of pieces, by name (Bar Builder, the design doc's "The data").
-- UI/Bar.lua draws whichever one is picked; this file only keeps them. No frames, no game calls.
--
-- THE CONTRACT. Other files (the Bar Layout list, Customize Bar, Share and Import, Profiles) use this and
-- nothing else of the bar's: ns.BarLayouts, below as M. It changes only with a note to those files' owners.
--
--   A bar layout    { version = 1, from = "cross", pieces = { piece, ... } }
--                   No spells and no character. The ready-made ones are built here and never saved or
--                   altered: M.Get hands back the one table, so treat it as read-only; customize a copy.
--   A piece         kind = "group" | "art" | "extra", and its own fields, all optional but kind and id:
--     group         id (a number), shows (a set: M.SETS, or "held" = whatever is held), follows ({ [set] = true },
--                   only with "held": the sets it changes for; others leave it on nothing held), shown
--                   (M.SHOWN), x, y (from the bar's middle, the bar's design units), size (0.5 to 2), start
--                   (an arrangement: M.ARRANGEMENTS), use (the arrangement's buttons it keeps, a list; nil: all),
--                   shape (M.SHAPES), heldPicture (the held buttons' picture beside it; default on), name
--                   (words over it), hidden, buttons (a list of button changes, below)
--     a button      b (a button: M.BUTTONS), x, y (from the group's middle, at rest), size (0.5 to 2, on top of
--                   the group's), shape, hide (keeps its place), shows (a set of its own: then it is an added
--                   button, cluster style). An entry whose b is in the group's arrangement and has no shows
--                   changes that button; any other entry adds one.
--     art           id (a number), art (a key of M.ART, the gallery), x, y, size (0.25 to 3), w, h (stretch,
--                   for art that stretches), flip, alpha (0.1 to 1), order ("behind" | "front"), shown
--                   ("always" | "held" | "hidden"), shows (the set "held" means)
--     extra         id (a key of M.EXTRAS: what the game supplies, drawn in Forever's look), x, y, size, hidden.
--                   Never removed or duplicated: at most one of each.
--
--   M.List()                      { { name, ready = true/false }, ... }: the ready-made ones in order, then the
--                                 player's own by name
--   M.Get(name)                   the bar layout, or nil
--   M.Current(spec)               name, layout: the one in use for a spec (the spec in use if nil). Never nil:
--                                 a pick that is gone falls back to Cross
--   M.Pick(name, spec)            uses it: for that spec if it has its own (Used By), else for every spec.
--                                 Applies the settings it holds (M.HOLDS) and gives back the last one's
--   M.Preview(name)               draws it in place of the pick, settings untouched (the list's pointer);
--                                 M.Preview(nil) ends it. M.Shown() is what the bar draws: preview, else pick
--   M.HOLDS                       the short list of settings a bar layout may hold (Experience Bar, Double
--                                 Tap: part D): { key, Wants(layout) -> value or nil, Get(), Set(value) }.
--                                 Use turns on what the layout wants and keeps what was there; another pick
--                                 puts it back, unless the player changed it meanwhile. M.Held() lists them
--   M.UsedBy(spec) / M.SetUsedBy("all" | "spec", spec)   one bar layout for every spec, or this spec its own
--   M.Copy(name, newName)         a player's own copy; newName nil: "<name> (Custom)", numbered if taken.
--                                 Returns the new name, or nil and the reason
--   M.Rename(old, new)            true, or nil and the reason. The ready-made ones can't be
--   M.Delete(name)                true, or nil and the reason. This character's picks of it go to Cross
--   M.Save(name, layout)          checks it (M.Validate) and keeps a clean copy: true, or nil and the reason
--   M.Validate(layout)            a clean copy (unknown fields dropped, places and sizes clamped), or nil and
--                                 the rule it failed, in words. Reads data only and runs nothing
--   M.Buttons(group)              the group's buttons as drawn: { { key, b, x, y, hx, hy, size, shape, hide,
--                                 shows }, ... } (hx, hy: the place when its group is held)
--   M.Ready(name)                 whether it is a ready-made one
--   M.Reset()                     Cross for every spec of this character (/fpad bar reset)
--   M.revision                    goes up at every change; the message BAR_LAYOUT_CHANGED is sent too
--   M.SETS, M.FOLLOWS, M.SHOWN, M.SHAPES, M.BUTTONS, M.ARRANGEMENTS, M.ART, M.EXTRAS, M.LIMITS: the lists
--                                 every screen reads its choices from
--
-- Kept in: FamiliarPadDB.barLayouts[name] (account-wide) and FamiliarPadCharDB.barLayout = { all = name,
-- [spec] = name } (a spec's own only with Used By: This Spec Only). The settings before bar layouts
-- (bar.layout = "cross" / "row" / "compact" and Show All Bars) are read while nothing is picked yet, so a
-- player who never picks sees the bar as before; Core/Upgrade.lua's step 6 turns Show All Bars Off into a
-- bar layout of the player's own, once.

local _, ns = ...

local M = { revision = 0 }
ns.BarLayouts = M

ns.defaults.barLayouts = {}

M.LIMITS = { groups = 16, buttons = 96, art = 24, name = 32, label = 24, place = { 1600, 900 } }

-- What a group can show: the add-on's sets (Core/Devices.lua's one list), or "held".
M.SETS = {}
for _, set in ipairs(ns.BIND_LAYERS) do
	M.SETS[#M.SETS + 1] = set
end
local IS_SET = {}
for _, set in ipairs(M.SETS) do
	IS_SET[set] = true
end
-- The sets a "held" group can change for: what the triggers make, and the Double Tap sets (a group that names
-- one needs Double Tap: the bar layout turns it on when used, part D's hold). Without its own face, a Double
-- Tap set shows where its trigger's set does, as before.
M.FOLLOWS = { "LT", "RT", "LTRT", "LTLT", "RTRT" }
local CAN_FOLLOW = { LT = true, RT = true, LTRT = true, LTLT = true, RTRT = true }
-- When a group shows: always; while its set is held; while it isn't; while nothing is held; never.
M.SHOWN = { "always", "held", "notheld", "nothing", "hidden" }
local IS_SHOWN = { always = true, held = true, notheld = true, nothing = true, hidden = true }
M.SHAPES = { "forever", "round", "square" } -- (forever: the D-pad square, the face buttons round)
local IS_SHAPE = { forever = true, round = true, square = true }

-- The buttons a group can hold (the triggers are never slots: they are what is held). From ns.SPOTS, so a
-- later one is a line there.
local SLOT_BUTTONS = { up = true, down = true, dleft = true, dright = true, bottom = true, right = true, left = true,
	top = true, lb = true, rb = true, l3 = true, r3 = true }
M.BUTTONS = {}
for _, entry in ipairs(ns.SPOTS) do
	if SLOT_BUTTONS[entry.spot] then
		M.BUTTONS[#M.BUTTONS + 1] = entry.spot
	end
end
local IS_BUTTON = SLOT_BUTTONS

-- Where a group's buttons start (Forever's bar: GamepadActionBarStyleUtil, the left-squares-right-circles
-- style), at rest and while held. Every button can be moved from there.
M.ARRANGEMENTS = {
	forever = {
		order = { "dleft", "up", "dright", "down", "left", "top", "right", "bottom" },
		rest = {
			up = { -58, 17 }, down = { -58, -17 }, dleft = { -92, 0 }, dright = { -24, 0 },
			top = { 55, 18 }, bottom = { 55, -18 }, left = { 25, 0 }, right = { 85, 0 },
		},
		held = {
			up = { -75, 23 }, down = { -75, -23 }, dleft = { -119, 0 }, dright = { -31, 0 },
			top = { 70, 23 }, bottom = { 70, -23 }, left = { 32, 0 }, right = { 108, 0 },
		},
	},
}
-- (A place moved by hand grows with the group when it is held, as Forever's bar grows: 266 / 208 across,
-- 86 / 68 up.)
M.HELD_GROW = { 266 / 208, 86 / 68 }

-- The gallery: the game's own art, by key. Read from Forever's atlas list, not yet seen in the game:
-- /fpad check says whether the game has each.
M.ART = {
	{ key = "gryphon", name = "Gryphon", atlas = "UI-HUD-ActionBar-Gryphon-Left", w = 150, h = 141 },
	{ key = "wyvern", name = "Wyvern", atlas = "UI-HUD-ActionBar-Wyvern-Left", w = 150, h = 141 },
	{ key = "padback", name = "Pad Bar Backing", atlas = "gamepad-actionbar-bg", w = 208, h = 68 },
}
local ART = {}
for _, entry in ipairs(M.ART) do
	ART[entry.key] = entry
end
M.ArtOf = function(key)
	return ART[key]
end

-- The bar's built-in extras: what the game supplies, as pieces (moved, sized, hidden; never removed).
M.EXTRAS = { shoulders = "Shoulder Buttons", classActions = "Class Actions" }

-- Ready-made bar layouts -----------------------------------------------------------------------------
-- Forever's numbers: the four sets' places in the cross (actionbartemplates.xml), Row and Compact as built
-- 8 Dec. size: the bar's box for Edit Mode, as before.

local READY_ORDER = { "Cross", "Row", "Compact" }
local READY_KEY = { Cross = "cross", Row = "row", Compact = "compact" }
local KEY_NAME = { cross = "Cross", row = "Row", compact = "Compact" }

local function Four(where, shown)
	local pieces = {}
	for index, set in ipairs({ "", "LT", "RT", "LTRT" }) do
		pieces[#pieces + 1] = { kind = "group", id = index, shows = set, shown = shown, x = where[set][1], y = where[set][2],
			size = 1, start = "forever" }
	end
	pieces[#pieces + 1] = { kind = "extra", id = "shoulders", x = where[""][1], y = where[""][2] }
	pieces[#pieces + 1] = { kind = "extra", id = "classActions", x = where.LTRT[1], y = where.LTRT[2] }
	return pieces
end
local WHERE = {
	cross = { [""] = { 0, 58 }, LT = { -195, 0 }, RT = { 195, 0 }, LTRT = { 0, -58 } },
	row = { [""] = { -420, 0 }, LT = { -140, 0 }, RT = { 140, 0 }, LTRT = { 420, 0 } },
}
M.WHERE = WHERE
local READY = {
	Cross = { version = 1, from = "cross", size = { 680, 220 }, pieces = Four(WHERE.cross, "always") },
	Row = { version = 1, from = "row", size = { 1140, 130 }, pieces = Four(WHERE.row, "always") },
	Compact = { version = 1, from = "compact", size = { 300, 130 }, pieces = {
		{ kind = "group", id = 1, shows = "held", follows = { LT = true, RT = true, LTRT = true }, shown = "always",
			x = 0, y = 0, size = 1, start = "forever" },
		{ kind = "extra", id = "shoulders", x = 0, y = 0 },
		{ kind = "extra", id = "classActions", x = 0, y = 0 },
	} },
}
M.READY_ORDER = READY_ORDER

-- Cross or Row with Show All Bars Off, as it was before bar layouts: each group only while its set is held.
local HELD_ONLY = {}
local function HeldOnly(key)
	if not HELD_ONLY[key] then
		local from = READY[KEY_NAME[key]]
		HELD_ONLY[key] = { version = 1, from = key, size = from.size, pieces = Four(WHERE[key], "held") }
	end
	return HELD_ONLY[key]
end
M.HeldOnly = HeldOnly

function M.Ready(name)
	return READY[name] ~= nil
end

-- Kept ones ------------------------------------------------------------------------------------------

local function Saved()
	local db = ns.db
	if not db then
		return {}
	end
	if type(db.barLayouts) ~= "table" then
		db.barLayouts = {}
	end
	return db.barLayouts
end

local function Picks()
	local char = ns.char
	if not char then
		return {}
	end
	if type(char.barLayout) ~= "table" then
		char.barLayout = {}
	end
	return char.barLayout
end

local function Changed(why)
	M.revision = M.revision + 1
	if ns.Log then
		ns.Log("bar", "bar layouts: %s", why)
	end
	if ns.Send then
		ns.Send("BAR_LAYOUT_CHANGED")
	end
end

function M.List()
	local list = {}
	for _, name in ipairs(READY_ORDER) do
		list[#list + 1] = { name = name, ready = true }
	end
	local own = {}
	for name in pairs(Saved()) do
		own[#own + 1] = name
	end
	table.sort(own, function(a, b) return a:lower() < b:lower() end)
	for _, name in ipairs(own) do
		list[#list + 1] = { name = name, ready = false }
	end
	return list
end

function M.Get(name)
	if type(name) ~= "string" then
		return nil
	end
	return READY[name] or Saved()[name]
end

local function Spec(spec)
	return spec or (ns.TalentGroup and ns.TalentGroup()) or 1
end

-- The pick for a spec: its own, the character's, the account's carried-over one (Upgrade step 6), or nil.
local function PickOf(spec)
	local picks = ns.char and type(ns.char.barLayout) == "table" and ns.char.barLayout or {}
	return picks[Spec(spec)] or picks.all or (ns.db and ns.db.barLayoutPick)
end

function M.Current(spec)
	local name = PickOf(spec)
	local layout = name and M.Get(name)
	if layout then
		return name, layout
	end
	-- (Nothing picked yet: the bar as the settings before bar layouts drew it.)
	local bar = ns.db and ns.db.bar or {}
	local key = KEY_NAME[bar.layout] and bar.layout or "cross"
	if key ~= "compact" and bar.all == false then
		return KEY_NAME[key], HeldOnly(key)
	end
	return KEY_NAME[key], READY[KEY_NAME[key]]
end

-- Settings a bar layout holds (see the contract). Kept per character: FamiliarPadCharDB.barHolds[key] =
-- { before = value, set = value } while held.
M.HOLDS = {}
local function Holds()
	local char = ns.char
	if not char then
		return {}
	end
	if type(char.barHolds) ~= "table" then
		char.barHolds = {}
	end
	return char.barHolds
end

function M.ApplyHolds(layout)
	local held = Holds()
	for _, hold in ipairs(M.HOLDS) do
		local want = layout and hold.Wants(layout)
		local entry = held[hold.key]
		if entry and want == nil then
			-- (Given back, unless the player changed it meanwhile.)
			if hold.Get() == entry.set then
				hold.Set(entry.before)
			end
			held[hold.key] = nil
		elseif want ~= nil then
			local now = hold.Get()
			if not entry then
				if now ~= want then
					held[hold.key] = { before = now, set = want }
					hold.Set(want)
				end
			elseif now ~= want then
				entry.set = want
				hold.Set(want)
			end
		end
	end
end

function M.Held()
	local list = {}
	for _, hold in ipairs(M.HOLDS) do
		if Holds()[hold.key] then
			list[#list + 1] = hold.key
		end
	end
	return list
end

local preview
function M.Preview(name)
	local layout = name and M.Get(name)
	if (preview and preview.name) == (layout and name) then
		return
	end
	preview = layout and { name = name, layout = layout } or nil
	Changed(layout and ("preview " .. name) or "preview ends")
end

function M.Shown()
	if preview then
		return preview.name, preview.layout
	end
	return M.Current()
end

function M.Pick(name, spec)
	if not M.Get(name) then
		return nil, "no bar layout is called that"
	end
	local picks = Picks()
	spec = Spec(spec)
	if picks[spec] then
		picks[spec] = name
	else
		picks.all = name
	end
	preview = nil
	M.ApplyHolds(M.Get(name))
	Changed("picked " .. name)
	return true
end

function M.UsedBy(spec)
	return Picks()[Spec(spec)] and "spec" or "all"
end

function M.SetUsedBy(mode, spec)
	local picks = Picks()
	spec = Spec(spec)
	if mode == "spec" then
		picks[spec] = picks[spec] or (M.Current(spec))
	else
		picks[spec] = nil
	end
	Changed("used by " .. tostring(mode))
	return true
end

function M.Reset()
	local picks = Picks()
	for key in pairs(picks) do
		picks[key] = nil
	end
	picks.all = "Cross"
	if ns.db then
		ns.db.barLayoutPick = nil
	end
	Changed("reset to Cross")
	return true
end

-- Names: a player's own, 1 to 32 letters, no "|" (the game's text codes), not a ready-made one's.
local function CleanName(name)
	if type(name) ~= "string" then
		return nil, "a name is needed"
	end
	name = name:gsub("|", ""):gsub("^%s+", ""):gsub("%s+$", "")
	if name == "" then
		return nil, "a name is needed"
	end
	if #name > M.LIMITS.name then
		return nil, ("a name is at most %d letters"):format(M.LIMITS.name)
	end
	for _, ready in ipairs(READY_ORDER) do
		if ready:lower() == name:lower() then
			return nil, ready .. " is a ready-made bar layout's name"
		end
	end
	return name
end
M.CleanName = CleanName

local function Taken(name)
	for other in pairs(Saved()) do
		if other:lower() == name:lower() then
			return other
		end
	end
	return nil
end

-- Checking ------------------------------------------------------------------------------------------

local function Num(value, low, high, default)
	value = tonumber(value)
	if not value or value ~= value then -- (nil, or not a number)
		return default
	end
	return math.max(low, math.min(high, value))
end

local function Place(piece, out)
	local most = M.LIMITS.place
	out.x = Num(piece.x, -most[1], most[1], 0)
	out.y = Num(piece.y, -most[2], most[2], 0)
end

local function Words(text, most)
	if type(text) ~= "string" then
		return nil
	end
	text = text:gsub("|", ""):sub(1, most)
	return text ~= "" and text or nil
end

local function CleanButton(entry, where)
	if type(entry) ~= "table" then
		return nil, where .. " is not a button"
	end
	if not IS_BUTTON[entry.b] then
		return nil, ("%s: %s is not a button a group can hold"):format(where, tostring(entry.b))
	end
	local out = { b = entry.b }
	if entry.x ~= nil or entry.y ~= nil then
		Place(entry, out)
	end
	if entry.size ~= nil then
		out.size = Num(entry.size, 0.5, 2, 1)
	end
	if entry.shape ~= nil then
		if not IS_SHAPE[entry.shape] then
			return nil, ("%s: %s is not a shape"):format(where, tostring(entry.shape))
		end
		out.shape = entry.shape
	end
	if entry.shows ~= nil then
		if not IS_SET[entry.shows] then
			return nil, ("%s: %s is not a set"):format(where, tostring(entry.shows))
		end
		out.shows = entry.shows
	end
	out.hide = entry.hide == true or nil
	return out
end

local function CleanGroup(piece, where)
	local out = { kind = "group" }
	if piece.shows ~= "held" and not IS_SET[piece.shows or ""] then
		return nil, ("%s shows %s, which is not a set"):format(where, tostring(piece.shows))
	end
	out.shows = piece.shows or ""
	if out.shows == "held" then
		out.follows = {}
		if type(piece.follows) == "table" then
			for set, on in pairs(piece.follows) do
				if not CAN_FOLLOW[set] then
					return nil, ("%s follows %s, which it can't"):format(where, tostring(set))
				end
				out.follows[set] = on == true or nil
			end
		end
	end
	if piece.shown ~= nil and not IS_SHOWN[piece.shown] then
		return nil, ("%s: %s is not a Visible choice"):format(where, tostring(piece.shown))
	end
	out.shown = piece.shown or "always"
	Place(piece, out)
	out.size = Num(piece.size, 0.5, 2, 1)
	if piece.start ~= nil and not M.ARRANGEMENTS[piece.start] then
		return nil, ("%s: %s is not an arrangement"):format(where, tostring(piece.start))
	end
	out.start = piece.start or "forever"
	if piece.use ~= nil then
		if type(piece.use) ~= "table" then
			return nil, where .. ": its buttons are not a list"
		end
		local places = M.ARRANGEMENTS[out.start].rest
		out.use = {}
		for _, b in ipairs(piece.use) do
			if not places[b] then
				return nil, ("%s: %s is not in its arrangement"):format(where, tostring(b))
			end
			out.use[#out.use + 1] = b
		end
	end
	if piece.shape ~= nil and not IS_SHAPE[piece.shape] then
		return nil, ("%s: %s is not a shape"):format(where, tostring(piece.shape))
	end
	out.shape = piece.shape
	if piece.heldPicture ~= nil then
		out.heldPicture = piece.heldPicture == true
	end
	out.name = Words(piece.name, M.LIMITS.label)
	out.hidden = piece.hidden == true or nil
	if piece.buttons ~= nil then
		if type(piece.buttons) ~= "table" then
			return nil, where .. ": its buttons are not a list"
		end
		out.buttons = {}
		for index, entry in ipairs(piece.buttons) do
			local button, problem = CleanButton(entry, ("%s, button %d"):format(where, index))
			if not button then
				return nil, problem
			end
			out.buttons[#out.buttons + 1] = button
		end
	end
	return out
end

local function CleanArt(piece, where)
	if not ART[piece.art] then
		return nil, ("%s: %s is not in the art gallery"):format(where, tostring(piece.art))
	end
	local out = { kind = "art", art = piece.art }
	Place(piece, out)
	out.size = Num(piece.size, 0.25, 3, 1)
	if piece.w ~= nil then out.w = Num(piece.w, 4, 2400, ART[piece.art].w) end
	if piece.h ~= nil then out.h = Num(piece.h, 4, 1200, ART[piece.art].h) end
	out.flip = piece.flip == true or nil
	out.alpha = Num(piece.alpha, 0.1, 1, 1)
	if piece.order ~= nil and piece.order ~= "behind" and piece.order ~= "front" then
		return nil, ("%s: %s is not Behind or In Front"):format(where, tostring(piece.order))
	end
	out.order = piece.order or "behind"
	if piece.shown ~= nil and piece.shown ~= "always" and piece.shown ~= "held" and piece.shown ~= "hidden" then
		return nil, ("%s: %s is not a Visible choice for art"):format(where, tostring(piece.shown))
	end
	out.shown = piece.shown or "always"
	if piece.shows ~= nil then
		if not IS_SET[piece.shows] then
			return nil, ("%s: %s is not a set"):format(where, tostring(piece.shows))
		end
		out.shows = piece.shows
	end
	return out
end

local function CleanExtra(piece, where)
	if not M.EXTRAS[piece.id] then
		return nil, ("%s: %s is not one of the bar's extras"):format(where, tostring(piece.id))
	end
	local out = { kind = "extra", id = piece.id }
	Place(piece, out)
	out.size = Num(piece.size, 0.5, 2, 1)
	out.hidden = piece.hidden == true or nil
	return out
end

-- The group's buttons as drawn (see the contract).
function M.Buttons(group)
	local arrangement = M.ARRANGEMENTS[group.start or "forever"] or M.ARRANGEMENTS.forever
	local grow = M.HELD_GROW
	local list, byB, count = {}, {}, {}
	local function Key(b)
		count[b] = (count[b] or 0) + 1
		return count[b] == 1 and b or (b .. "#" .. count[b])
	end
	for _, b in ipairs(group.use or arrangement.order) do
		local rest, held = arrangement.rest[b], arrangement.held[b]
		local button = { key = Key(b), b = b, x = rest[1], y = rest[2], hx = held[1], hy = held[2], size = 1 }
		list[#list + 1] = button
		byB[b] = button
	end
	for _, entry in ipairs(group.buttons or {}) do
		local button = not entry.shows and byB[entry.b]
		if not button then
			-- (An added button: where the entry says, else beside the group's right end.)
			local rest = arrangement.rest[entry.b]
			local held = arrangement.held[entry.b]
			button = { key = Key(entry.b), b = entry.b, x = rest and rest[1] or 140, y = rest and rest[2] or 0,
				hx = held and held[1], hy = held and held[2], size = 1, shows = entry.shows, added = true }
			list[#list + 1] = button
			if not entry.shows then
				byB[entry.b] = button
			end
		end
		if entry.x ~= nil then
			button.x, button.y = entry.x, entry.y
			button.hx, button.hy = entry.x * grow[1], entry.y * grow[2]
		end
		button.hx = button.hx or button.x * grow[1]
		button.hy = button.hy or button.y * grow[2]
		button.size = entry.size or button.size
		button.shape = entry.shape or button.shape
		button.hide = entry.hide or button.hide
	end
	return list
end

function M.Validate(layout)
	if type(layout) ~= "table" then
		return nil, "it is not a bar layout"
	end
	if layout.version ~= nil and layout.version ~= 1 then
		return nil, ("it is from a newer FamiliarPad (version %s)"):format(tostring(layout.version))
	end
	if type(layout.pieces) ~= "table" then
		return nil, "it has no pieces"
	end
	local out = { version = 1, pieces = {} }
	if type(layout.from) == "string" and KEY_NAME[layout.from] then
		out.from = layout.from
	end
	local groups, buttons, arts, ids, extras, visible = 0, 0, 0, {}, {}, false
	for index, piece in ipairs(layout.pieces) do
		local where = "piece " .. index
		if type(piece) ~= "table" then
			return nil, where .. " is not a piece"
		end
		local clean, problem
		if piece.kind == "group" then
			clean, problem = CleanGroup(piece, where)
		elseif piece.kind == "art" then
			clean, problem = CleanArt(piece, where)
		elseif piece.kind == "extra" then
			clean, problem = CleanExtra(piece, where)
		else
			return nil, ("%s is a %s, not a group, art or extra"):format(where, tostring(piece.kind))
		end
		if not clean then
			return nil, problem
		end
		if clean.kind == "extra" then
			if extras[clean.id] then
				return nil, ("%s: %s is there twice"):format(where, M.EXTRAS[clean.id])
			end
			extras[clean.id] = true
		else
			local id = tonumber(piece.id)
			if not id or id ~= math.floor(id) or id < 1 or ids[id] then
				return nil, ("%s has no id of its own"):format(where)
			end
			ids[id] = true
			clean.id = id
		end
		if clean.kind == "group" then
			groups = groups + 1
			local list = M.Buttons(clean)
			buttons = buttons + #list
			if not clean.hidden and clean.shown ~= "hidden" then
				for _, button in ipairs(list) do
					visible = visible or not button.hide
				end
			end
		elseif clean.kind == "art" then
			arts = arts + 1
		end
		out.pieces[#out.pieces + 1] = clean
	end
	if groups > M.LIMITS.groups then
		return nil, ("%d groups: at most %d"):format(groups, M.LIMITS.groups)
	end
	if buttons > M.LIMITS.buttons then
		return nil, ("%d buttons: at most %d"):format(buttons, M.LIMITS.buttons)
	end
	if arts > M.LIMITS.art then
		return nil, ("%d art pieces: at most %d"):format(arts, M.LIMITS.art)
	end
	if not visible then
		return nil, "no button would show: a bar layout keeps at least one"
	end
	return out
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

function M.Save(name, layout)
	local clean, problem = CleanName(name)
	if not clean then
		return nil, problem
	end
	local checked
	checked, problem = M.Validate(layout)
	if not checked then
		return nil, problem
	end
	local saved = Saved()
	local taken = Taken(clean)
	if taken and taken ~= clean then
		saved[taken] = nil
	end
	saved[clean] = checked
	Changed("saved " .. clean)
	return true, clean
end

function M.Copy(name, newName)
	local from = M.Get(name)
	if not from then
		return nil, "no bar layout is called that"
	end
	local problem
	if newName then
		newName, problem = CleanName(newName)
		if not newName then
			return nil, problem
		end
		if Taken(newName) then
			return nil, newName .. " is taken"
		end
	else
		local base = (name .. " (Custom)")
		newName = base
		local number = 2
		while Taken(newName) or READY[newName] do
			newName = ("%s (Custom %d)"):format(name, number)
			number = number + 1
		end
		if #newName > M.LIMITS.name then
			newName = ("Custom %d"):format(number)
		end
	end
	local copy = Copy(from)
	copy.size = nil -- (a player's own takes its box from its pieces)
	copy.from = from.from
	local ok
	ok, problem = M.Save(newName, copy)
	if not ok then
		return nil, problem
	end
	return newName
end

local function Repoint(old, new)
	local picks = Picks()
	for key, name in pairs(picks) do
		if name == old then
			picks[key] = new
		end
	end
	if ns.db and ns.db.barLayoutPick == old then
		ns.db.barLayoutPick = new
	end
end

function M.Rename(old, new)
	if READY[old] then
		return nil, "a ready-made bar layout can't be renamed"
	end
	local saved = Saved()
	if not saved[old] then
		return nil, "no bar layout is called that"
	end
	local problem
	new, problem = CleanName(new)
	if not new then
		return nil, problem
	end
	local taken = Taken(new)
	if taken and taken ~= old then
		return nil, new .. " is taken"
	end
	local layout = saved[old]
	saved[old] = nil
	saved[new] = layout
	Repoint(old, new)
	Changed(("renamed %s to %s"):format(old, new))
	return true
end

function M.Delete(name)
	if READY[name] then
		return nil, "a ready-made bar layout can't be deleted"
	end
	local saved = Saved()
	if not saved[name] then
		return nil, "no bar layout is called that"
	end
	saved[name] = nil
	local picks = Picks()
	for key, picked in pairs(picks) do
		if picked == name then
			picks[key] = key == "all" and "Cross" or nil
		end
	end
	if ns.db and ns.db.barLayoutPick == name then
		ns.db.barLayoutPick = nil
	end
	Changed("deleted " .. name)
	return true
end

-- The test bar for /fpad bar test (the 96-button cost, /fpad check): 16 groups of 6 in a 4 by 4 grid, every
-- set showing. Never saved; Bar.lua draws it in place of the pick while the test runs.
function M.FullTest()
	local pieces = {}
	local sets = { "", "LT", "RT", "LTRT" }
	for index = 1, M.LIMITS.groups do
		local column, row = (index - 1) % 4, math.floor((index - 1) / 4)
		pieces[#pieces + 1] = { kind = "group", id = index, shows = sets[(index - 1) % 4 + 1], shown = "always",
			x = (column - 1.5) * 280, y = (1.5 - row) * 90, size = 1, start = "forever",
			use = { "dleft", "up", "dright", "left", "top", "right" } }
	end
	pieces[#pieces + 1] = { kind = "extra", id = "shoulders", x = -140, y = 180 }
	pieces[#pieces + 1] = { kind = "extra", id = "classActions", x = 140, y = -180 }
	return { version = 1, from = "cross", pieces = pieces }
end
