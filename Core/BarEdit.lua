-- Customize Bar's changes to a bar layout (the Bar Builder's lane C): what each row of the builder does to
-- the bar layout being edited, and the words each value is shown in. Pure data work on the layout table
-- the builder holds; no frames, no game calls, nothing saved here. UI/BarBuilder.lua saves through
-- ns.BarLayouts (its contract, Core/BarLayouts.lua) after each change, and the model's checks have the last
-- word: a change they refuse is taken back.
--
-- Words (the design doc after its UI/UX review, 16 Dec): Actions (whose actions a group draws), Visible
-- (when it is on screen, its last value Never), Arrangement, Show Held Buttons. Buttons are tokens ({lt}),
-- never spelled (rule 8).

local _, ns = ...

local E = {}
ns.BarEdit = E
local M = ns.BarLayouts

-- Words ----------------------------------------------------------------------------------------------

-- A set's words: "Nothing Held", or the buttons held as pictures ("{lt} + {rt}", "{lt} {lt}").
function E.SetWords(set)
	if set == "held" then
		return "Whatever Is Held"
	end
	if set == nil or set == "" then
		return "Nothing Held"
	end
	return ns.LayerHeld(set)
end

-- Actions: every set the add-on has (the Double Tap sets always among them: naming one is what makes the bar
-- layout need Double Tap), then Whatever Is Held.
function E.ActionsList()
	local list = {}
	for _, set in ipairs(M.SETS) do
		list[#list + 1] = set
	end
	list[#list + 1] = "held"
	return list
end

E.VISIBLE_WORDS = { always = "Always", held = "While Held", notheld = "While Not Held",
	nothing = "While Nothing Is Held", hidden = "Never" }

-- Visible's choices for a group. A Nothing Held group's While Held does what While Nothing Is Held does, so
-- it has Always, While Nothing Is Held and Never; a stored "held" reads as While Nothing Is Held. Its While Not
-- Held (on screen only while something is held, as UI/Bar.lua's FaceShown draws it) is listed only while it
-- is the one stored, so the row never says what the bar doesn't do. Only the Visible row writes Visible.
function E.VisibleList(group)
	if (group.shows or "") == "" then
		if group.shown == "notheld" then
			return { "always", "notheld", "nothing", "hidden" }
		end
		return { "always", "nothing", "hidden" }
	end
	return { "always", "held", "notheld", "nothing", "hidden" }
end
function E.VisibleOf(group)
	local shown = group.shown or "always"
	if (group.shows or "") == "" and shown == "held" then
		return "nothing"
	end
	return shown
end

E.ART_VISIBLE = { "always", "held", "hidden" }
E.ART_VISIBLE_WORDS = { always = "Always", held = "While Held", hidden = "Never" }

E.SHAPE_WORDS = { forever = "As Forever", round = "Round", square = "Square" }
E.ORDER_WORDS = { behind = "Behind the Buttons", front = "In Front" }

-- An arrangement's name: its own (part A's data may carry one), else these.
local ARRANGEMENT_WORDS = { forever = "Cross and Diamond", row = "Row", diamonds = "Two Diamonds", grid = "Grid" }
function E.ArrangementWords(key)
	local entry = M.ARRANGEMENTS[key or "forever"]
	return entry and entry.name or ARRANGEMENT_WORDS[key or "forever"] or tostring(key)
end
function E.Arrangements()
	local list = {}
	for _, key in ipairs({ "forever", "row", "diamonds", "grid" }) do
		if M.ARRANGEMENTS[key] then
			list[#list + 1] = key
		end
	end
	for key in pairs(M.ARRANGEMENTS) do
		if not ARRANGEMENT_WORDS[key] then
			list[#list + 1] = key
		end
	end
	return list
end

-- A piece's name in the builder: "Group: {lt}", "Art: Gryphon", "Shoulder Buttons".
function E.PieceName(piece)
	if piece.kind == "group" then
		return "Group: " .. (piece.name or E.SetWords(piece.shows))
	elseif piece.kind == "art" then
		local entry = M.ArtOf(piece.art)
		return "Art: " .. (entry and entry.name or tostring(piece.art))
	end
	return M.EXTRAS[piece.id] or tostring(piece.id)
end

-- The Buttons quick pick: {dpad} and Face (all eight), {dpad} Only, Face Only; Custom is whatever Edit Buttons
-- made, shown but never picked.
local DPAD = { "dleft", "up", "dright", "down" }
local FACE = { "left", "top", "right", "bottom" }
E.BUTTONS_PICKS = { "both", "dpad", "face" }
E.BUTTONS_WORDS = { both = "{dpad} and Face", dpad = "{dpad} Only", face = "Face Only", custom = "Custom" }
local function Has(list, value)
	for _, each in ipairs(list or {}) do
		if each == value then
			return true
		end
	end
	return false
end
local function SameSet(a, b)
	if #a ~= #b then
		return false
	end
	for _, value in ipairs(a) do
		if not Has(b, value) then
			return false
		end
	end
	return true
end
-- (L1, R1, L3 and R3 are More Buttons' row: added, they don't make Buttons read Custom.)
local MORE = { "lb", "rb", "l3", "r3" }
function E.ButtonsPick(group)
	local added = false
	for _, entry in ipairs(group.buttons or {}) do
		local order = M.ARRANGEMENTS[group.start or "forever"].order
		if entry.shows or not (Has(MORE, entry.b) or Has(group.use or order, entry.b)) then
			added = true
		end
	end
	if added then
		return "custom"
	end
	if not group.use then
		return "both"
	end
	if SameSet(group.use, DPAD) then
		return "dpad"
	elseif SameSet(group.use, FACE) then
		return "face"
	elseif SameSet(group.use, M.ARRANGEMENTS[group.start or "forever"].order) then
		return "both"
	end
	return "custom"
end
function E.SetButtonsPick(group, pick)
	local order = M.ARRANGEMENTS[group.start or "forever"].order
	local keep = pick == "dpad" and DPAD or pick == "face" and FACE or nil
	if keep then
		local use = {}
		for _, b in ipairs(order) do
			if Has(keep, b) then
				use[#use + 1] = b
			end
		end
		group.use = use
	else
		group.use = nil
	end
	-- (Changes to a button no longer kept go with it.)
	if group.buttons then
		local kept = {}
		for _, entry in ipairs(group.buttons) do
			if entry.shows or Has(group.use or order, entry.b) or not Has(order, entry.b) then
				kept[#kept + 1] = entry
			end
		end
		group.buttons = #kept > 0 and kept or nil
	end
end

-- More Buttons: None, {lb} {rb}, {l3} {r3}, or all four, on any group. Shown from the buttons the group has
-- (one with Actions of its own doesn't count); a group with one of a pair alone reads as that pair's.
E.MORE_PICKS = { "none", "shoulders", "sticks", "all" }
E.MORE_WORDS = { none = "None", shoulders = "{lb} {rb}", sticks = "{l3} {r3}", all = "{lb} {rb} {l3} {r3}" }
local MORE_OF = { none = {}, shoulders = { "lb", "rb" }, sticks = { "l3", "r3" }, all = { "lb", "rb", "l3", "r3" } }
local function MoreThere(group)
	local there = {}
	for _, button in ipairs(M.Buttons(group)) do
		if not button.shows and Has(MORE, button.b) then
			there[button.b] = true
		end
	end
	return there
end
function E.MorePick(group)
	local there = MoreThere(group)
	local shoulders, sticks = there.lb or there.rb, there.l3 or there.r3
	return shoulders and sticks and "all" or shoulders and "shoulders" or sticks and "sticks" or "none"
end
-- Adds and takes away only the buttons that change; the rest keep their places.
function E.SetMorePick(group, pick)
	local want = {}
	for _, b in ipairs(MORE_OF[pick] or {}) do
		want[b] = true
	end
	local there = MoreThere(group)
	for _, b in ipairs(MORE) do
		if there[b] and not want[b] then
			E.RemoveButton(group, b)
		end
	end
	for _, b in ipairs(MORE) do
		if want[b] and not there[b] then
			E.AddButton(group, b)
		end
	end
end

-- Pieces ---------------------------------------------------------------------------------------------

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
E.Copy = Copy

function E.Find(layout, kind, id)
	for index, piece in ipairs(layout.pieces) do
		if piece.kind == kind and piece.id == id then
			return piece, index
		end
	end
	return nil
end

local function NewId(layout)
	local most = 0
	for _, piece in ipairs(layout.pieces) do
		if type(piece.id) == "number" and piece.id > most then
			most = piece.id
		end
	end
	return most + 1
end

-- A new group: a copy of the group given (so it is never empty), a step down and right; else Nothing Held.
function E.AddGroup(layout, like)
	local group = like and like.kind == "group" and Copy(like) or { kind = "group", shows = "", shown = "always", size = 1,
		start = "forever", x = 0, y = 0 }
	group.id = NewId(layout)
	group.name = nil
	group.x, group.y = (group.x or 0) + 30, (group.y or 0) - 30
	table.insert(layout.pieces, group)
	return group
end

-- Art from the gallery, in the middle of the bar unless a place is given.
function E.AddArt(layout, key, x, y)
	local art = { kind = "art", id = NewId(layout), art = key, x = x or 0, y = y or 0, size = 1, alpha = 1,
		order = "behind", shown = "always" }
	table.insert(layout.pieces, art)
	return art
end

-- The bar's extras Add Piece offers, one of each, and Customize Bar can take away again (the shoulders and
-- the class actions, which the game supplies, never; the Experience Bar's spot isn't Customize Bar's).
E.ADDABLE = { "menu", "bags", "plaque" }
E.REMOVABLE = { menu = true, bags = true, plaque = true }
-- Where each goes when added, and how wide (Classic's widths: eleven micro buttons, six bags and the keyring).
local EXTRA_START = { menu = { x = -170, y = -80, w = 32 + 10 * 27 }, bags = { x = 170, y = -80, w = 6 * 45 + 33 + 6 * 2 },
	plaque = { x = 0, y = 70 } }
function E.AddExtra(layout, id)
	if not E.REMOVABLE[id] or E.Find(layout, "extra", id) then
		return nil
	end
	local start = EXTRA_START[id]
	local extra = { kind = "extra", id = id, x = start.x, y = start.y, w = start.w }
	table.insert(layout.pieces, extra)
	return extra
end

-- Add Group's starters: a group of buttons in a starting shape, showing whatever is held. name, words, the
-- group's fields, the More Buttons it starts with.
local FACE_FOUR, DPAD_FOUR = { "left", "top", "bottom", "right" }, { "dleft", "up", "down", "dright" }
E.STARTERS = {
	{ key = "both", name = "Both Diamonds", words = "{dpad} and Face", fields = { start = "forever" } },
	{ key = "face", name = "Face Buttons", words = "One Diamond", fields = { start = "forever", use = FACE_FOUR } },
	{ key = "dpad", name = "{dpad}", words = "One Diamond", fields = { start = "forever", use = DPAD_FOUR } },
	{ key = "eight", name = "Row of Eight", words = "Square Buttons", fields = { start = "row", shape = "square" } },
	{ key = "twelve", name = "Row of Twelve", words = "With {lb} {rb} {l3} {r3}", fields = { start = "row", shape = "square" },
		more = "all" },
	{ key = "grid", name = "Grid", words = "Two Rows of Four", fields = { start = "grid", shape = "square" } },
}
-- The lowest a group of the layout reaches (its middle less its buttons' reach), or nil with no group.
local function Lowest(layout)
	local low
	for _, piece in ipairs(layout.pieces) do
		if piece.kind == "group" then
			local reach = 0
			for _, button in ipairs(M.Buttons(piece)) do
				reach = math.max(reach, math.abs(button.y) + 20 * (button.size or 1))
			end
			local bottom = (piece.y or 0) - reach * (piece.size or 1)
			low = low and math.min(low, bottom) or bottom
		end
	end
	return low
end
-- A new group from a starter: in the bar's middle on an empty bar layout, else under the lowest group, clear
-- of it. like: a group to copy instead ("A Copy").
function E.StartGroup(layout, starter, like)
	local low = Lowest(layout)
	local group
	if like then
		group = E.AddGroup(layout, like)
	else
		group = E.AddGroup(layout, nil)
		group.shows, group.follows, group.shown = "held", { LT = true, RT = true, LTRT = true }, "always"
		for key, value in pairs(starter.fields) do
			group[key] = type(value) == "table" and Copy(value) or value
		end
		if starter.more then
			E.SetMorePick(group, starter.more)
		end
	end
	if low then
		local reach = 0
		for _, button in ipairs(M.Buttons(group)) do
			reach = math.max(reach, math.abs(button.y) + 20 * (button.size or 1))
		end
		group.x, group.y = like and (like.x or 0) or 0, math.floor(low - 16 - reach * (group.size or 1))
	else
		group.x, group.y = 0, 0
	end
	return group
end

-- A copy of a group or art piece beside it (the bar's extras are never copied).
function E.Duplicate(layout, piece)
	if piece.kind == "extra" then
		return nil
	end
	local copy = Copy(piece)
	copy.id = NewId(layout)
	copy.x, copy.y = (copy.x or 0) + 30, (copy.y or 0) - 30
	local _, index = E.Find(layout, piece.kind, piece.id)
	table.insert(layout.pieces, (index or #layout.pieces) + 1, copy)
	return copy
end

-- Takes a group, an art piece or an extra Add Piece adds out; gives back what Undo Remove needs to put it
-- back where it was.
function E.Remove(layout, piece)
	if piece.kind == "extra" and not E.REMOVABLE[piece.id] then
		return nil
	end
	local _, index = E.Find(layout, piece.kind, piece.id)
	if not index then
		return nil
	end
	table.remove(layout.pieces, index)
	return { piece = piece, index = index }
end
function E.PutBack(layout, removed)
	if not removed then
		return nil
	end
	local index = math.min(removed.index, #layout.pieces + 1)
	if E.Find(layout, removed.piece.kind, removed.piece.id) then
		removed.piece.id = NewId(layout)
	end
	table.insert(layout.pieces, index, removed.piece)
	return removed.piece
end

-- A list setting stepped by one: the value after (or before) now, wrapping.
function E.Step(list, now, by)
	local at = 1
	for index, value in ipairs(list) do
		if value == now then
			at = index
		end
	end
	return list[(at - 1 + (by > 0 and 1 or -1)) % #list + 1]
end

function E.Clamp(value, low, high)
	return math.max(low, math.min(high, value))
end
-- A size stepped: 5% a press, 25% with the shoulders, kept to whole percents.
function E.StepSize(now, by, low, high)
	local step = math.abs(by) >= 10 and 0.25 or 0.05
	local value = (now or 1) + (by > 0 and step or -step)
	return E.Clamp(math.floor(value * 100 + 0.5) / 100, low, high)
end

-- Inside a group: buttons --------------------------------------------------------------------------

-- The entry of group.buttons that changes the drawn button with this key (M.Buttons' keys), or nil. The
-- model reads entries in order: one with no Actions of its own changes the button of its kind already
-- there; any other adds a button.
function E.EntryOf(group, key)
	local arrangement = M.ARRANGEMENTS[group.start or "forever"] or M.ARRANGEMENTS.forever
	local count, keyOf, byB = {}, {}, {}
	local function Key(b)
		count[b] = (count[b] or 0) + 1
		return count[b] == 1 and b or (b .. "#" .. count[b])
	end
	for _, b in ipairs(group.use or arrangement.order) do
		byB[b] = Key(b)
	end
	for index, entry in ipairs(group.buttons or {}) do
		local drawn = not entry.shows and byB[entry.b]
		if not drawn then
			drawn = Key(entry.b)
			if not entry.shows then
				byB[entry.b] = drawn
			end
		end
		keyOf[index] = drawn
	end
	for index, drawn in ipairs(keyOf) do
		if drawn == key then
			return group.buttons[index], index
		end
	end
	return nil
end

-- The entry for a button, made if it has none (an arrangement button with no change yet).
function E.EntryFor(group, key)
	local entry = E.EntryOf(group, key)
	if entry then
		return entry
	end
	local b = key:match("^([^#]+)")
	group.buttons = group.buttons or {}
	entry = { b = b }
	table.insert(group.buttons, entry)
	return entry
end

-- The buttons a group can still take: the pad's twelve (M.BUTTONS) less those drawn with no Actions of their
-- own (a cluster-style button doesn't count: the same button can show another set beside it).
function E.CanAdd(group)
	local there = {}
	for _, button in ipairs(M.Buttons(group)) do
		if not button.shows then
			there[button.b] = true
		end
	end
	local list = {}
	for _, b in ipairs(M.BUTTONS) do
		if not there[b] then
			list[#list + 1] = b
		end
	end
	return list
end

function E.AddButton(group, b)
	local order = M.ARRANGEMENTS[group.start or "forever"].order
	if group.use and Has(order, b) and not Has(group.use, b) then
		-- (One of its arrangement's, left out by Buttons: kept again, in the arrangement's order.)
		local use = {}
		for _, each in ipairs(order) do
			if each == b or Has(group.use, each) then
				use[#use + 1] = each
			end
		end
		group.use = use
		return b
	end
	group.buttons = group.buttons or {}
	-- (Where its arrangement has a place for it, there; else one step past the right-most button as drawn.)
	if M.ARRANGEMENTS[group.start or "forever"].rest[b] then
		table.insert(group.buttons, { b = b })
		return b
	end
	local right, half = nil, 0
	for _, button in ipairs(M.Buttons(group)) do
		local edge = button.x + 18 * (button.size or 1)
		if not right or edge > right then
			right, half = edge, 18 * (button.size or 1)
		end
	end
	table.insert(group.buttons, { b = b, x = math.floor((right or 0) + 4 + 18 + 0.5), y = 0 })
	return b
end

-- Out of the group: an arrangement button leaves its kept list, an added one its entry.
function E.RemoveButton(group, key)
	local entry, index = E.EntryOf(group, key)
	local b = key:match("^([^#]+)")
	local order = M.ARRANGEMENTS[group.start or "forever"].order
	local isAdded = entry and (entry.shows or not Has(group.use or order, b))
	if isAdded or (entry and key:find("#")) then
		table.remove(group.buttons, index)
	else
		local use = {}
		for _, each in ipairs(group.use or order) do
			if each ~= b then
				use[#use + 1] = each
			end
		end
		group.use = use
		if index then
			table.remove(group.buttons, index)
		end
	end
	if group.buttons and #group.buttons == 0 then
		group.buttons = nil
	end
end

-- A button's own Actions: nil (as its group) or a set. A button with a set of its own is an added one in
-- the model, so an arrangement button given one leaves the kept list and keeps its place.
function E.SetButtonShows(group, key, set)
	local list = M.Buttons(group)
	local drawn
	for _, button in ipairs(list) do
		if button.key == key then
			drawn = button
		end
	end
	if not drawn then
		return
	end
	local entry = E.EntryOf(group, key)
	if set and not drawn.shows and not drawn.added then
		local x, y, size, shape, hide = drawn.x, drawn.y, drawn.size, drawn.shape, drawn.hide
		E.RemoveButton(group, key)
		group.buttons = group.buttons or {}
		table.insert(group.buttons, { b = drawn.b, shows = set, x = x, y = y, size = size ~= 1 and size or nil,
			shape = shape, hide = hide })
		return
	end
	entry = entry or E.EntryFor(group, key)
	entry.shows = set
	if entry.x == nil then
		entry.x, entry.y = drawn.x, drawn.y
	end
end

-- Arrangement: the group starts from it, and every button goes back to the arrangement's places (sizes,
-- shapes and hiding stay). Added buttons keep their places. Reset to Arrangement is the same, for the one
-- the group has.
function E.SetArrangement(group, key)
	local order = M.ARRANGEMENTS[group.start or "forever"].order
	group.start = key
	local newOrder = M.ARRANGEMENTS[key].order
	if group.use then
		local use = {}
		for _, b in ipairs(newOrder) do
			if Has(group.use, b) then
				use[#use + 1] = b
			end
		end
		group.use = #use < #newOrder and use or nil
	end
	for _, entry in ipairs(group.buttons or {}) do
		if not entry.shows and Has(order, entry.b) then
			entry.x, entry.y = nil, nil
		end
	end
end
function E.ResetToArrangement(group)
	E.SetArrangement(group, group.start or "forever")
end

-- Tidy tools: they write each button's place, so a button can still go anywhere after.
local function Places(group)
	local list = {}
	for _, button in ipairs(M.Buttons(group)) do
		list[#list + 1] = { key = button.key, x = button.x, y = button.y }
	end
	return list
end
local function Write(group, places)
	for _, place in ipairs(places) do
		local entry = E.EntryFor(group, place.key)
		entry.x, entry.y = math.floor(place.x + 0.5), math.floor(place.y + 0.5)
	end
end

-- Mirror Left to Right: every button to the other side of the group's middle.
function E.Mirror(group)
	local places = Places(group)
	for _, place in ipairs(places) do
		place.x = -place.x
	end
	Write(group, places)
end

-- Rows and columns: buttons within this far of each other on one axis share a line.
local LINE = 10
local function Lines(places, axis)
	local sorted = {}
	for _, place in ipairs(places) do
		sorted[#sorted + 1] = place
	end
	table.sort(sorted, function(a, b) return a[axis] < b[axis] end)
	local lines, line = {}, nil
	for _, place in ipairs(sorted) do
		if line and place[axis] - line[#line][axis] <= LINE then
			line[#line + 1] = place
		else
			line = { place }
			lines[#lines + 1] = line
		end
	end
	return lines
end

-- Align: buttons nearly in a row are put in it, and nearly in a column too (the line's middle).
function E.Align(group)
	local places = Places(group)
	for _, axis in ipairs({ "y", "x" }) do
		for _, line in ipairs(Lines(places, axis)) do
			local sum = 0
			for _, place in ipairs(line) do
				sum = sum + place[axis]
			end
			for _, place in ipairs(line) do
				place[axis] = sum / #line
			end
		end
	end
	Write(group, places)
end

-- Even Spacing: in each row, the buttons evenly apart between its two ends.
function E.EvenSpacing(group)
	local places = Places(group)
	for _, row in ipairs(Lines(places, "y")) do
		if #row > 2 then
			table.sort(row, function(a, b) return a.x < b.x end)
			local first, last = row[1].x, row[#row].x
			for index, place in ipairs(row) do
				place.x = first + (last - first) * (index - 1) / (#row - 1)
			end
		end
	end
	Write(group, places)
end
