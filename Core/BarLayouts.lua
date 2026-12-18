-- Bar layouts: the on-screen bar as a list of pieces, by name (Bar Builder, the design doc's "The data").
-- UI/Bar.lua draws whichever one is picked; this file only keeps them. No frames, no game calls.
--
-- THE CONTRACT. Other files (the Bar Layout list, Customize Bar, Share and Import, Profiles) use this and
-- nothing else of the bar's: ns.BarLayouts, below as M. It changes only with a note to those files' owners.
--
--   A bar layout    { version = 1, from = "cross", pieces = { piece, ... } }. No pieces at all is a bar layout
--                   too (New Bar Layout's start): it draws nothing and breaks nothing.
--                   No spells and no character. The ready-made ones are built here and never saved or
--                   altered: M.Get hands back the one table, so treat it as read-only; customize a copy.
--   A piece         kind = "group" | "art" | "extra", and its own fields, all optional but kind and id:
--     group         id (a number), shows (a set: M.SETS, or "held" = whatever is held, resting on nothing held),
--                   follows ({ [set] = true }: the sets it changes to while one is held, M.FOLLOWS; any other
--                   leaves it on its own set: Cross Hotbar's {lt} group follows {lt} {lt}), shown
--                   (M.SHOWN), x, y (from the bar's middle, the bar's design units), size (0.5 to 2), start
--                   (an arrangement: M.ARRANGEMENTS), use (the arrangement's buttons it keeps, a list; nil: all),
--                   shape (M.SHAPES), heldPicture (the held buttons' picture beside it; default on; "above": centred over it), name
--                   (words over it), hidden, steady (its buttons keep their rest size and place while it is
--                   held; the glow still shows), pictures ("corner": each button's picture always in its
--                   corner; "under": in a row under the buttons), slots ("keyboard": every button in the
--                   keyboard bar's own slot, shown empty too, as "corner" always is), buttons (a list of button
--                   changes, below)
--     a button      b (a button: M.BUTTONS), x, y (from the group's middle, at rest), size (0.5 to 2, on top of
--                   the group's), shape, hide (keeps its place), shows (a set of its own: then it is an added
--                   button, cluster style). An entry whose b is in the group's arrangement and has no shows
--                   changes that button; any other entry adds one.
--     art           id (a number), art (a key of M.ART, the gallery), x, y, size (0.25 to 3), w, h (stretch,
--                   for art that stretches), flip, alpha (0.1 to 1), order ("behind" | "front"), shown
--                   ("always" | "held" | "hidden"), shows (the set "held" means)
--     extra         id (a key of M.EXTRAS: drawn by the bar itself), x, y, size, hidden, w (Menu Buttons, Bag
--                   Buttons, Experience Bar: how wide), h (Experience Bar: how tall; under 42 it is a thin bar
--                   without its words, as the game's). At most one of each; the builder never removes the shoulders or the class
--                   actions, which the game supplies. The Experience Bar extra is only a SPOT the bar layout offers
--                   (17 Dec, replacing the 16 Dec rule that a bar layout set the experience bar): which experience
--                   bar shows is the player's setting alone, and whether it sits on the spot is its own Place
--                   setting (UI/ProgressBars.lua). Customize Bar never adds, picks up or removes it.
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
--   M.HOLDS                       the short list of settings a bar layout may hold (Double Tap; never the
--                                 experience bar, 17 Dec): { key, label, about, Wants(layout) -> value or nil, Get(), Set(value),
--                                 Text(value), Open() }. A group naming a Double Tap set needs Double Tap.
--                                 Use turns on what the layout wants and keeps what was there; another pick
--                                 puts it back, unless the player changed it meanwhile. M.Held() lists them.
--                                 Account-wide settings, so each character's need is settled at its login:
--                                 held while a character whose bar layout wants it plays, given back for one
--                                 whose doesn't.
--                                 A hold's Set may be called as a fight starts: it waits itself if it must.
--   M.SpecChanged()               a spec change is a switch when that spec uses another bar layout (UI/Bar.lua
--                                 calls it on the game's talent group event and at login)
--   M.UsedBy(spec) / M.SetUsedBy("all" | "spec", spec)   one bar layout for every spec, or this spec its own
--   M.Copy(name, newName)         a player's own copy; newName nil: "<name> (Custom)", numbered if taken.
--                                 Returns the new name, or nil and the reason
--   M.Rename(old, new)            true, or nil and the reason. The ready-made ones can't be. Every
--                                 character's pick follows (FamiliarPadDB.barRenames, read at its login)
--   M.Delete(name)                true, or nil and the reason. This character's picks of it go to Cross
--   M.Save(name, layout)          checks it (M.Validate) and keeps a clean copy: true, or nil and the reason
--   M.Validate(layout)            a clean copy (unknown fields dropped, places and sizes clamped), or nil and
--                                 the rule it failed, in words. Reads data only and runs nothing
--   M.Buttons(group)              the group's buttons as drawn: { { key, b, x, y, hx, hy, size, shape, hide,
--                                 shows }, ... } (hx, hy: the place when its group is held)
--   M.Ready(name)                 whether it is a ready-made one
--   M.Reset()                     Cross for every spec of this character (/fpad bar reset)
--   M.revision                    goes up at every change; the message BAR_LAYOUT_CHANGED is sent too
--   M.SETS, M.FOLLOWS, M.SHOWN, M.SHAPES, M.BUTTONS, M.ARRANGEMENTS, M.ART, M.ART_KINDS, M.EXTRAS,
--                                 M.LIMITS: the lists every screen reads its choices from
--   M.CanFlip(key)                whether that art turns to face the other way (a stretched one doesn't)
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

-- Where a group's buttons start, by key, with the name the builder shows (Arrangement). Every button can be
-- moved from there. order: the buttons a group of it holds at first; rest / held: the places at rest and
-- while its set is held, for those and for L1, R1, L3 and R3 when added. Forever's ("forever") is its bar's
-- left-squares-right-circles style (GamepadActionBarStyleUtil); the others are at Forever's spacing, held
-- grown as Forever's bar grows (M.HELD_GROW).
-- (A place moved by hand grows with the group when it is held, as Forever's bar grows: 266 / 208 across,
-- 86 / 68 up.)
M.HELD_GROW = { 266 / 208, 86 / 68 }
local function Grown(rest)
	local held = {}
	for b, place in pairs(rest) do
		held[b] = { place[1] * M.HELD_GROW[1], place[2] * M.HELD_GROW[2] }
	end
	return held
end
local function Spaced(list, y, from, step)
	local places = {}
	for index, b in ipairs(list) do
		places[b] = { from + (index - 1) * step, y }
	end
	return places
end
local function Join(...)
	local out = {}
	for _, part in ipairs({ ... }) do
		for b, place in pairs(part) do
			out[b] = place
		end
	end
	return out
end
local EIGHT = { "dleft", "up", "dright", "down", "left", "top", "right", "bottom" }
M.ARRANGEMENTS = {
	forever = {
		name = "Cross and Diamond", order = EIGHT,
		rest = {
			up = { -58, 17 }, down = { -58, -17 }, dleft = { -92, 0 }, dright = { -24, 0 },
			top = { 55, 18 }, bottom = { 55, -18 }, left = { 25, 0 }, right = { 85, 0 },
			lb = { -58, 48 }, rb = { 55, 48 }, l3 = { -58, -48 }, r3 = { 55, -48 },
		},
		held = {
			up = { -75, 23 }, down = { -75, -23 }, dleft = { -119, 0 }, dright = { -31, 0 },
			top = { 70, 23 }, bottom = { 70, -23 }, left = { 32, 0 }, right = { 108, 0 },
			lb = { -75, 62 }, rb = { 70, 62 }, l3 = { -75, -62 }, r3 = { 70, -62 },
		},
	},
}
-- Row: the eight in one line, D-pad four then face four, 34 apart; L1, R1, L3, R3 after them (Classic's order).
local ROW = { "dleft", "up", "down", "dright", "left", "top", "bottom", "right", "lb", "rb", "l3", "r3" }
local rowRest = Spaced(ROW, 0, -119, 34)
M.ARRANGEMENTS.row = { name = "Row", order = { unpack(ROW, 1, 8) }, rest = rowRest, held = Grown(rowRest) }
-- Two Diamonds: Forever's, the two halves 20 further apart.
local diamonds = {}
for b, place in pairs(M.ARRANGEMENTS.forever.rest) do
	local left = b == "up" or b == "down" or b == "dleft" or b == "dright" or b == "lb" or b == "l3"
	diamonds[b] = { place[1] + (left and -10 or 10), place[2] }
end
M.ARRANGEMENTS.diamonds = { name = "Two Diamonds", order = EIGHT, rest = diamonds, held = Grown(diamonds) }
-- Grid: two rows of four, the D-pad on top and the face buttons under it; L1, L3 left of them, R1, R3 right.
local grid = Join(Spaced({ "dleft", "up", "down", "dright" }, 17, -51, 34), Spaced({ "left", "top", "bottom", "right" }, -17, -51, 34),
	{ lb = { -85, 17 }, l3 = { -85, -17 }, rb = { 85, 17 }, r3 = { 85, -17 } })
M.ARRANGEMENTS.grid = { name = "Grid", order = { "dleft", "up", "down", "dright", "left", "top", "bottom", "right" }, rest = grid,
	held = Grown(grid) }
M.ARRANGEMENT_ORDER = { "forever", "row", "diamonds", "grid" }

-- The gallery: the game's own art, by key. Read from Forever's atlas list, not yet seen in the game:
-- /fpad check says whether the game has each. stretch: drawn to the piece's w and h; nine: a frame of nine
-- parts (corners, edges, middle) stretched to any size, as the keyboard bar's frame is.
local FRAME = "UI-HUD-ActionBar-Frame-"
-- A frame of nine parts from a set of the game's (its four corners and four edges), with the keyboard bar's
-- dark middle under it. corner: how big each corner is drawn; inset: how far in the dark middle starts.
local function Nine(prefix, corner, inset)
	return {
		center = { FRAME .. "Background-NineSlice-Center", inset = inset, alpha = 0.85 },
		topLeft = { prefix .. "CornerTopLeft", corner, corner }, topRight = { prefix .. "CornerTopRight", corner, corner },
		bottomLeft = { prefix .. "CornerBottomLeft", corner, corner }, bottomRight = { prefix .. "CornerBottomRight", corner, corner },
		top = { "_" .. prefix .. "EdgeTop", nil, corner }, bottom = { "_" .. prefix .. "EdgeBottom", nil, corner },
		left = { "!" .. prefix .. "EdgeLeft", corner }, right = { "!" .. prefix .. "EdgeRight", corner },
	}
end
-- The Diamond Frame (17 Dec, in place of the keyboard bar's own frame, "Bar Frame", which the author found
-- bland): Forever's UI-Frame-DiamondMetal set (interface/framegeneral, the c60 sheets 8069120 and the
-- vertical one: corners 128 by 128, edges 128 across, at 2x), its corners drawn 40 across. Gryphon Row,
-- Classic and the held buttons' plaque (UI/Bar.lua, at 0.7) wear it; so Classic no longer matches the game's
-- keyboard bar's frame piece for piece.
M.FRAME_PARTS = Nine("UI-Frame-DiamondMetal-", 40, 4)
M.ART = {
	-- End caps. (Forever's own end caps are 240 by 140, interface/hud/uiactionbarc60, file 7948328: drawn 150
	-- by 141 they came out squashed. The bar also keeps the game's shape when it draws, C_Texture.GetAtlasInfo.)
	{ key = "gryphon", kind = "caps", name = "Gryphon", atlas = "UI-HUD-ActionBar-Gryphon-Left", w = 240, h = 140 },
	{ key = "wyvern", kind = "caps", name = "Wyvern", atlas = "UI-HUD-ActionBar-Wyvern-Left", w = 240, h = 140 },
	-- (17 Dec, more of the game's own art, read from Forever's atlas list with each size (wago.tools 1.60.1:
	-- UiTextureAtlasMember; Ketho's forever AtlasInfo.lua), not yet seen in the game: /fpad check says.)
	{ key = "stone", kind = "caps", name = "Stone Gryphon", atlas = "hud-mainmenubar-gryphon", w = 128, h = 76 },
	{ key = "claw", kind = "caps", name = "Claw Bracket", atlas = "BattleBar-EndCap", w = 127, h = 125 },
	{ key = "dragon", kind = "caps", name = "Dragon Head", atlas = "dragonflight-dragonheadleft", w = 160, h = 74 },
	{ key = "knot", kind = "caps", name = "Bronze Knot", atlas = "ui-frame-thewarwithin-embellishmentleft", w = 91, h = 52 },
	-- Frames and backings.
	{ key = "diamondframe", kind = "frames", name = "Diamond Frame", nine = M.FRAME_PARTS, w = 300, h = 70, stretch = true },
	{ key = "padback", kind = "frames", name = "Pad Bar Backing", atlas = "gamepad-actionbar-bg", w = 208, h = 68 },
	{ key = "bronze", kind = "frames", name = "Heavy Bronze Frame", atlas = "heavybronze-frame-basic", w = 300, h = 80, stretch = true },
	{ key = "cornertop", kind = "frames", name = "Bronze Corner, Top", atlas = "heavybronze-horz-cornerbracket-tl", w = 32, h = 32 },
	{ key = "cornerbottom", kind = "frames", name = "Bronze Corner, Bottom", atlas = "heavybronze-horz-cornerbracket-bl", w = 32, h = 32 },
	{ key = "plate", kind = "frames", name = "Plate", atlas = "ui-notification-expand", w = 300, h = 70, stretch = true },
	{ key = "rail", kind = "frames", name = "Bronze Rail", atlas = "legacy-progressbar-frame", w = 300, h = 26, stretch = true },
	{ key = "leather", kind = "frames", name = "Leather Bar", atlas = "_BattleBar-Mid", w = 400, h = 124, stretch = true },
	{ key = "shadow", kind = "frames", name = "Shadow", atlas = "gamepad-actionbar-focus-bg-section", w = 612, h = 191, stretch = true },
	-- Dividers. (The keyboard bar's in three parts, as the game draws it: its middle tiled down, a cap at each
	-- end, interface/hud/uiactionbarc60, file 7948328: EdgeTop and EdgeBottom 12 by 15.)
	{ key = "divider", kind = "dividers", name = "Divider", atlas = "!UI-HUD-ActionBar-Frame-Divider-ThreeSlice-Center", w = 12, h = 50, stretch = true,
		caps = { top = "UI-HUD-ActionBar-Frame-Divider-ThreeSlice-EdgeTop", bottom = "UI-HUD-ActionBar-Frame-Divider-ThreeSlice-EdgeBottom", w = 12, h = 15 } },
	{ key = "post", kind = "dividers", name = "Post", atlas = "common-framedivider", w = 11, h = 50, stretch = true },
	{ key = "rod", kind = "dividers", name = "Rod", atlas = "bank-divider", w = 432, h = 16 },
	{ key = "glow", kind = "dividers", name = "Glow Line", atlas = "talents-small-divider-c60", w = 355, h = 64 },
	{ key = "jewel", kind = "dividers", name = "Jewel Divider", atlas = "kiosk-mode-divider-c60", w = 623, h = 178 },
	-- Ornaments.
	{ key = "crest", kind = "ornaments", name = "Dragon Crest", atlas = "ui-hud-boss-dragon-center", w = 190, h = 24 },
	{ key = "wings", kind = "ornaments", name = "Gold Wings", atlas = "dragonflight-golddetailtop", w = 180, h = 57 },
	{ key = "bcrest", kind = "ornaments", name = "Bronze Crest", atlas = "ui-frame-thewarwithin-embellishmenttop", w = 186, h = 29 },
	{ key = "ring", kind = "ornaments", name = "Bronze Ring", atlas = "talents-main-ring-c60", w = 55, h = 55 },
	{ key = "goldring", kind = "ornaments", name = "Gold Ring", atlas = "tokens-frame-regular", w = 72, h = 72 },
	-- (At its own size only: stretched, its corners and edges part at the seams.)
	{ key = "diamond", kind = "ornaments", name = "Diamond Box", atlas = "ui-diamonddialogbox-border", w = 70, h = 70 },
	{ key = "cornerbox", kind = "ornaments", name = "Corner Box", atlas = "talents-inner-frame-c60", w = 170, h = 170, stretch = true },
}
-- Add Art's lists, by kind, in this order.
M.ART_KINDS = { { key = "caps", name = "End Caps" }, { key = "frames", name = "Frames and Backings" },
	{ key = "dividers", name = "Dividers" }, { key = "ornaments", name = "Ornaments" } }
-- Art keys gone from the gallery, and what stands for each now: Bar Frame became the Diamond Frame (17 Dec).
-- A saved bar layout is carried over once (Core/Upgrade.lua step 7), an imported code as it is read.
M.ART_RENAMED = { frame = "diamondframe" }
local ART = {}
for _, entry in ipairs(M.ART) do
	ART[entry.key] = entry
end
M.ArtOf = function(key)
	return ART[key]
end
function M.ArtOfKind(kind)
	local list = {}
	for _, entry in ipairs(M.ART) do
		if entry.kind == kind then
			list[#list + 1] = entry
		end
	end
	return list
end
-- (A picture drawn from its own corner of the sheet turns round; a stretched one is drawn by its atlas alone,
-- and a frame of nine parts is the same both ways.)
function M.CanFlip(key)
	local entry = ART[key]
	return entry ~= nil and not entry.stretch and not entry.nine
end
-- Every atlas the gallery draws (for /fpad check).
function M.ArtAtlases(entry)
	if entry.nine then
		local list = {}
		for _, part in pairs(entry.nine) do
			list[#list + 1] = part[1]
		end
		table.sort(list)
		return list
	end
	local list = { entry.atlas }
	if entry.caps then
		list[2], list[3] = entry.caps.top, entry.caps.bottom
	end
	return list
end

-- The bar's extras: pieces the bar draws itself. The shoulders and the class actions show what the game
-- supplies (never removed); the plaque shows the held buttons; Menu Buttons and Bag Buttons are the game's
-- micro menu and bags, for the mouse.
M.EXTRAS = { shoulders = "Shoulder Buttons", classActions = "Class Actions", plaque = "Held Buttons Plaque",
	menu = "Menu Buttons", bags = "Bag Buttons", experience = "Experience Bar" }
-- The Experience Bar piece's height: FamiliarPad's experience bar with its words (UI/ProgressBars.lua).
local EXPERIENCE_H = 42
M.EXPERIENCE_H = EXPERIENCE_H

-- Ready-made bar layouts -----------------------------------------------------------------------------
-- Forever's numbers: the four sets' places in the cross (actionbartemplates.xml), Row and Compact as built
-- 8 Dec. size: the bar's box for Edit Mode, as before.

local READY_ORDER = { "Cross", "Row", "Compact", "Gryphon Row", "Classic", "Cross Hotbar", "Heavy Bronze", "Battle Bar",
	"Dragon", "Stone Row" }
local KEY_NAME = { cross = "Cross", row = "Row", compact = "Compact", gryphon = "Gryphon Row", classic = "Classic",
	hotbar = "Cross Hotbar", bronze = "Heavy Bronze", battle = "Battle Bar", dragon = "Dragon", stone = "Stone Row" }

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

-- Gryphon Row (board 5, and the author's pictures of 17 and 18 Dec): one tight row of eight square buttons at
-- 150% that shows whatever is held, each in the keyboard bar's own slot so the eight read as one solid row,
-- the frame round the buttons alone (18 Dec: a frame round the pictures too cut them off), the buttons'
-- pictures under it, outside, with the divider between the D-pad four and the face four. The held buttons' plaque sits on the frame's
-- top over the face four; a gryphon stands in front of each end, its feet on the frame's bottom and its head
-- over the frame's top, never over a button; a spot for the experience bar runs along the bottom. The
-- shoulders' pictures give way to the plaque; the class actions sit above the left end.
local function GryphonRow()
	local gap = 7
	local buttons = {}
	for index, b in ipairs({ "dleft", "up", "down", "dright", "left", "top", "bottom", "right" }) do
		buttons[#buttons + 1] = { b = b, x = -119 + (index - 1) * 34 + (index <= 4 and -gap or gap), y = 0 }
	end
	local size = 1.5
	local wide = (2 * (119 + gap) + 32) * size + 24
	-- (The frame: 8 round the buttons (24 each way); their pictures under it, to -64, where the gryphons
	-- stand.)
	local top, bottom = 32, -64
	local frameBottom = -32
	-- (Each gryphon 140 high: feet on the frame's bottom. The picture's body ends 23% short of its inner side
	-- (file 7948328), so it overlaps the frame's end by a few units; its head, rows 20 to 40 of 140, clears
	-- the frame's top.)
	local gryphonX = wide / 2 + 0.77 * 240 - 120 - 5
	local gryphonY = bottom + 70
	local layout = { version = 1, from = "gryphon", pieces = {
		{ kind = "art", id = 1, art = "diamondframe", x = 0, y = (top + frameBottom) / 2, w = wide, h = top - frameBottom },
		{ kind = "group", id = 3, shows = "held", follows = { LT = true, RT = true, LTRT = true }, shown = "always",
			x = 0, y = 0, size = size, start = "row", shape = "square", steady = true, heldPicture = false, pictures = "under",
			slots = "keyboard", buttons = buttons },
		{ kind = "art", id = 4, art = "divider", x = 0, y = 0, w = 10, h = 30, order = "front" },
		{ kind = "art", id = 5, art = "gryphon", x = -gryphonX, y = gryphonY, size = 1, order = "front" },
		{ kind = "art", id = 6, art = "gryphon", x = gryphonX, y = gryphonY, size = 1, flip = true, order = "front" },
		-- (On the frame's top over the face four, as a tab.)
		{ kind = "extra", id = "plaque", x = (buttons[5].x + buttons[8].x) / 2 * size - 20, y = top + 12 },
		-- (A spot for the experience bar along the bottom, 17 high: thin, as the game's keyboard one.)
		{ kind = "extra", id = "experience", x = 0, y = bottom - 2 - 17 / 2, w = 2 * gryphonX + 120, h = 17 },
		{ kind = "extra", id = "shoulders", x = 0, y = 0, hidden = true },
		{ kind = "extra", id = "classActions", x = -(wide / 2) + 138, y = 150 },
	} }
	-- (All raised so what it draws, the gryphons' heads (76) to the experience bar's bottom, sits round the
	-- bar's middle: the bar's box is round its middle, and goes no further than they do.)
	local raise = ((bottom - 2 - 17) + (gryphonY + 70)) / -2
	for _, piece in ipairs(layout.pieces) do
		if piece.id ~= "classActions" then
			piece.y = piece.y + raise
		end
	end
	return layout
end

-- Classic (board 5, pictures 6 to 8): the game's keyboard bars, piece for piece at the game's own sizes and
-- places. Rows of twelve square buttons (face four, D-pad four, L1, R1, L3, R3) with the button's picture in
-- each corner: the bottom row shows nothing held and follows {lt} + {rt}, top left is {lt}, top right {rt}.
-- The bottom row, the micro menu and the bags each in their own frame (the Diamond Frame since 17 Dec, no
-- longer the game's own), a gryphon in front of each end, a spot for the experience bar between the rows.
-- (Forever 1.60.1's own numbers, its camelot files: buttons 45, 2 apart (ActionBarButtonTemplate,
-- actionbar.lua minButtonPadding); the main bar's BOTTOMRIGHT 4.5 left of and 4 under the micro menu's
-- BOTTOMLEFT, the bags' BOTTOMLEFT 7 right of and 4 under its BOTTOMRIGHT (editmodepresetlayoutconstants.lua
-- 7658507); micro buttons 32 by 40, 5 over each other; bags 45, the keyring 33, 2 apart; the frames round the
-- main bar -6 / +4, the micro menu 8, the bags -6 / +5 (mainactionbar.xml 7430819, mainmenubarmicromenu.xml
-- 7467830, mainmenubarbagbuttons.xml 7465620); the experience bar 1192 by 17 from the main bar's left, 4 over it
-- (statustrackingbarconstants.lua 7930357, BOTTOM_ACTION_BARS_SPACER_Y); bars 2 and 3 4 over that, 22 and 606
-- from the main bar's left; the end caps 154 by 95, 30 in from the main bar's left and the bags' right, 5 up
-- (editmodepresetlayouts.lua 7406652); the stance bar 30 in, over bar 2 (editmodemanager.lua).)
local CLASSIC_BUTTON = 45
local function Classic()
	-- (The face four first, then the D-pad four: the buttons under the right thumb lead the row.)
	local twelve = { "left", "top", "bottom", "right", "dleft", "up", "down", "dright", "lb", "rb", "l3", "r3" }
	local size = CLASSIC_BUTTON / 32 -- (a square slot is 32 at size 1)
	local pitch = CLASSIC_BUTTON + 2
	local rowWide = 12 * CLASSIC_BUTTON + 11 * 2 -- 562
	local menuWide = 32 + 10 * 27 -- (eleven micro buttons, as Forever shows them)
	local bagsWide = 6 * CLASSIC_BUTTON + 33 + 6 * 2
	-- (Places from the main bar's bottom left; then moved so the whole sits round the bar's middle.)
	local microLeft = rowWide + 4.5
	local bagsLeft = microLeft + menuWide + 7
	local xpY = CLASSIC_BUTTON + 4
	local topY = xpY + 17 + 4
	local wide, tall = 1192, topY + CLASSIC_BUTTON
	local function X(x) return x - wide / 2 end
	local function Y(y) return y - tall / 2 end
	local function Row(id, shows, left, bottom, follows)
		local buttons = {}
		for index, b in ipairs(twelve) do
			buttons[index] = { b = b, x = (index - 6.5) * pitch / size, y = 0 }
		end
		-- (The top rows: their held button's picture centred over them.)
		return { kind = "group", id = id, shows = shows, follows = follows, shown = "always", x = X(left + rowWide / 2),
			y = Y(bottom + CLASSIC_BUTTON / 2), size = size, start = "row", shape = "square", steady = true,
			heldPicture = shows ~= "held" and "above" or false,
			pictures = "corner", buttons = buttons }
	end
	local function Frame(id, left, right, bottom, top)
		return { kind = "art", id = id, art = "diamondframe", x = X((left + right) / 2), y = Y((bottom + top) / 2), w = right - left,
			h = top - bottom }
	end
	local capH = 95
	local capY = Y(CLASSIC_BUTTON / 2 + 5)
	return { version = 1, from = "classic", pieces = {
		Frame(1, -6, rowWide + 4, -5, CLASSIC_BUTTON + 6),
		Frame(9, microLeft - 8, microLeft + menuWide + 8, 4 - 8, 4 + 40 + 8),
		Frame(10, bagsLeft - 6, bagsLeft + bagsWide + 5, -5, CLASSIC_BUTTON + 6),
		Row(2, "held", 0, 0, { LTRT = true }),
		Row(3, "LT", 22, topY),
		Row(4, "RT", 606, topY),
		{ kind = "extra", id = "menu", x = X(microLeft + menuWide / 2), y = Y(4 + 20), w = menuWide },
		{ kind = "extra", id = "bags", x = X(bagsLeft + bagsWide / 2), y = Y(CLASSIC_BUTTON / 2), w = bagsWide },
		{ kind = "extra", id = "experience", x = X(wide / 2), y = Y(xpY + 17 / 2), w = wide, h = 17 },
		-- (The end caps in front: 154 by 95 in the game; the gryphon keeps its own shape at that height.)
		{ kind = "art", id = 7, art = "gryphon", x = X(30 - 154 / 2), y = capY, size = capH / 140, order = "front" },
		{ kind = "art", id = 8, art = "gryphon", x = X(bagsLeft + bagsWide - 30 + 154 / 2), y = capY, size = capH / 140, flip = true,
			order = "front" },
		{ kind = "extra", id = "shoulders", x = 0, y = 0, hidden = true },
		{ kind = "extra", id = "classActions", x = X(30 + 50), y = Y(topY + CLASSIC_BUTTON + 4 + 15) },
	} }
end

-- Cross Hotbar (board 6): FFXIV's line. The {lt} group on the left and the {rt} group on the right, each a
-- cross and a diamond, following its Double Tap set (so the bar layout turns Double Tap on when used); the
-- nothing-held group small in the middle while nothing is held; {lt} + {rt} takes the middle while held.
local function CrossHotbar()
	return { version = 1, from = "hotbar", pieces = {
		-- (Far enough out that {lt} + {rt}, held at full size in the middle, never covers or sits under them.)
		{ kind = "group", id = 1, shows = "LT", follows = { LTLT = true }, shown = "always", x = -300, y = 0, size = 1, start = "forever" },
		{ kind = "group", id = 2, shows = "RT", follows = { RTRT = true }, shown = "always", x = 300, y = 0, size = 1, start = "forever" },
		{ kind = "group", id = 3, shows = "", shown = "nothing", x = 0, y = 0, size = 0.8, start = "forever" },
		{ kind = "group", id = 4, shows = "LTRT", shown = "held", x = 0, y = 0, size = 1, start = "forever" },
		{ kind = "extra", id = "shoulders", x = 0, y = 40 },
		{ kind = "extra", id = "classActions", x = 0, y = -58 },
	} }
end

-- The four whole bars of the 17 Dec gallery (board BarArt2Styles): one group that shows whatever is held, the
-- art round it, the held buttons' plaque, the shoulders' pictures given way to it, the class actions above.
-- They hold no setting.
local ALL_HELD = { LT = true, RT = true, LTRT = true }
local function HeldGroup(extra)
	local group = { kind = "group", id = 3, shows = "held", follows = ALL_HELD, shown = "always", x = 0, y = 0,
		steady = true, heldPicture = false }
	for key, value in pairs(extra) do
		group[key] = value
	end
	return group
end
-- (A row of eight squares, the D-pad four and the face four a little apart, as Gryphon Row's.)
local function RowOfEight(size)
	local buttons, gap = {}, 7
	for index, b in ipairs({ "dleft", "up", "down", "dright", "left", "top", "bottom", "right" }) do
		buttons[#buttons + 1] = { b = b, x = -119 + (index - 1) * 34 + (index <= 4 and -gap or gap), y = 0 }
	end
	return HeldGroup({ size = size, start = "row", shape = "square", pictures = "under", buttons = buttons })
end
-- (A row of twelve squares at Classic's pitch, the face four first, then the D-pad, L1, R1, L3, R3.)
local function RowOfTwelve()
	local buttons, size, pitch = {}, CLASSIC_BUTTON / 32, CLASSIC_BUTTON + 2
	for index, b in ipairs({ "left", "top", "bottom", "right", "dleft", "up", "down", "dright", "lb", "rb", "l3", "r3" }) do
		buttons[index] = { b = b, x = (index - 6.5) * pitch / size, y = 0 }
	end
	return HeldGroup({ size = size, start = "row", shape = "square", pictures = "corner", buttons = buttons })
end
local function Whole(from, pieces, actionsX)
	table.insert(pieces, { kind = "extra", id = "shoulders", x = 0, y = 0, hidden = true })
	table.insert(pieces, { kind = "extra", id = "classActions", x = actionsX or 0, y = 150 })
	return { version = 1, from = from, pieces = pieces }
end
local function HeavyBronze()
	return Whole("bronze", {
		{ kind = "art", id = 1, art = "bronze", x = 0, y = -15, w = 480, h = 118 },
		RowOfEight(1.5),
		{ kind = "art", id = 4, art = "post", x = 0, y = 0, w = 11, h = 52, order = "front" },
		{ kind = "art", id = 5, art = "jewel", x = 0, y = -96, size = 0.6 },
		{ kind = "extra", id = "plaque", x = 0, y = 62 },
	}, -120)
end
local function BattleBar()
	return Whole("battle", {
		{ kind = "art", id = 1, art = "leather", x = 0, y = 0, w = 520, h = 124 },
		HeldGroup({ size = 1.5, start = "forever" }),
		{ kind = "art", id = 5, art = "claw", x = -300, y = 4, order = "front" },
		{ kind = "art", id = 6, art = "claw", x = 300, y = 4, flip = true, order = "front" },
		{ kind = "extra", id = "plaque", x = 0, y = 80 },
	})
end
local function Dragon()
	return Whole("dragon", {
		{ kind = "art", id = 1, art = "shadow", x = 0, y = 0, w = 620, h = 190 },
		HeldGroup({ size = 1.4, start = "forever" }),
		{ kind = "art", id = 5, art = "dragon", x = -290, y = 0 },
		{ kind = "art", id = 6, art = "dragon", x = 290, y = 0, flip = true },
		{ kind = "art", id = 7, art = "wings", x = 0, y = 66, size = 0.8 },
		{ kind = "art", id = 8, art = "glow", x = 0, y = -70 },
		{ kind = "extra", id = "plaque", x = 0, y = -92 },
	})
end
local function StoneRow()
	return Whole("stone", {
		{ kind = "art", id = 1, art = "plate", x = 0, y = 0, w = 590, h = 64 },
		RowOfTwelve(),
		{ kind = "art", id = 5, art = "stone", x = -350, y = 8, order = "front" },
		{ kind = "art", id = 6, art = "stone", x = 350, y = 8, flip = true, order = "front" },
		{ kind = "art", id = 7, art = "rod", x = 0, y = -46 },
		{ kind = "extra", id = "plaque", x = 0, y = 50 },
	})
end

local READY = {
	Cross = { version = 1, from = "cross", size = { 680, 220 }, pieces = Four(WHERE.cross, "always") },
	Row = { version = 1, from = "row", size = { 1140, 130 }, pieces = Four(WHERE.row, "always") },
	Compact = { version = 1, from = "compact", size = { 300, 130 }, pieces = {
		{ kind = "group", id = 1, shows = "held", follows = { LT = true, RT = true, LTRT = true }, shown = "always",
			x = 0, y = 0, size = 1, start = "forever" },
		{ kind = "extra", id = "shoulders", x = 0, y = 0 },
		{ kind = "extra", id = "classActions", x = 0, y = 0 },
	} },
	["Gryphon Row"] = GryphonRow(),
	Classic = Classic(),
	["Cross Hotbar"] = CrossHotbar(),
	["Heavy Bronze"] = HeavyBronze(),
	["Battle Bar"] = BattleBar(),
	Dragon = Dragon(),
	["Stone Row"] = StoneRow(),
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

-- Whether a bar layout names a set: a group that shows it or follows it.
function M.Names(layout, set)
	for _, piece in ipairs(layout and layout.pieces or {}) do
		if piece.kind == "group" and (piece.shows == set or (piece.follows and piece.follows[set])) then
			return true
		end
		for _, button in ipairs(piece.buttons or {}) do
			if button.shows == set then
				return true
			end
		end
	end
	return false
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

-- A name as it is called now: one renamed (on any character) followed to its new name.
local function Followed(name)
	local renames = ns.db and type(ns.db.barRenames) == "table" and ns.db.barRenames or {}
	for _ = 1, 20 do
		if not name or M.Get(name) or not renames[name] then
			return name
		end
		name = renames[name]
	end
	return name
end
M.Followed = Followed

-- The pick for a spec: its own, the character's, the account's carried-over one (Upgrade step 6), or nil.
local function PickOf(spec)
	local picks = ns.char and type(ns.char.barLayout) == "table" and ns.char.barLayout or {}
	local key = picks[Spec(spec)] and Spec(spec) or picks.all and "all" or nil
	if key then
		local now = Followed(picks[key])
		picks[key] = now
		return now
	end
	return Followed(ns.db and ns.db.barLayoutPick)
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

-- Settings a bar layout holds (see the contract). The record is account-wide, as the settings are (below,
-- Holds()).
-- Each: key, label (the setting's name as its page says it, buttons as tokens), about (why a bar layout holds
-- it and where it lives), Wants(layout) -> value or nil, Get(), Set(value) (it waits for a fight's end
-- itself if it must), Text(value), Open() (to its page; may be missing).
local function DoubleTap(which, set)
	local token = "{" .. which:lower() .. "}"
	return {
		key = "doubleTap" .. which, label = "Double Tap " .. token,
		about = ("This Button Layout has a group that shows %s %s, the set held after a tap of %s and a second press. It turned Double Tap %s on, on Keybindings › Config; picking another Button Layout puts it back as you had it."):format(token, token, token, token),
		Wants = function(layout) return M.Names(layout, set) and true or nil end,
		Get = function() return ns.DoubleTapOn and ns.DoubleTapOn(which) or false end,
		Set = function(value) if ns.SetDoubleTap then ns.SetDoubleTap(which, value) end end,
		Text = function(value) return value and "On" or "Off" end,
		Open = function() if ns.UI and ns.UI.Open then ns.UI.Open("Keybindings", "Config") end end,
	}
end
M.HOLDS = {
	DoubleTap("LT", "LTLT"),
	DoubleTap("RT", "RTRT"),
}
-- The record of what is held lives where the settings do, account-wide: FamiliarPadDB.barHolds[key] =
-- { before = the player's value, set = the held value, users = { [character] = true }, active = whether the
-- held value is applied now }. Each character's need is settled at its login (M.SpecChanged): the setting is
-- what this character's bar layout wants while it plays, and given back for a character whose doesn't.
local function Holds()
	local db = ns.db
	if not db then
		return {}
	end
	if type(db.barHolds) ~= "table" then
		db.barHolds = {}
	end
	return db.barHolds
end
local function Me()
	return ns.CharacterKey and ns.CharacterKey() or "?"
end

function M.ApplyHolds(layout)
	local held, me = Holds(), Me()
	for _, hold in ipairs(M.HOLDS) do
		local want = layout and hold.Wants(layout)
		local entry = held[hold.key]
		if want ~= nil then
			local now = hold.Get()
			if not entry then
				-- (Turned on, and what was there kept. Already as wanted: nothing to hold.)
				if now ~= want then
					held[hold.key] = { before = now, set = want, users = { [me] = true }, active = true }
					hold.Set(want)
				end
			elseif not entry.active and entry.declined and entry.declined[me] then
				-- (This character turned it off by hand while held: that stands until its next pick.)
				entry.users[me] = true
			elseif not entry.active then
				-- (Given back while another character played: on again for this one.)
				entry.before, entry.set, entry.active = now, want, true
				entry.users[me] = true
				if now ~= want then
					hold.Set(want)
				end
			else
				-- (Already held: left alone, so the player's own change since stands. A layout that now wants
				-- another value (an older build's, an edit, an import) moves the hold with it while the player
				-- hasn't changed it; back to what was before, there is nothing left to hold.)
				entry.users[me] = true
				if entry.set ~= want and now == entry.set then
					hold.Set(want)
					if want == entry.before then
						held[hold.key] = nil
					else
						entry.set = want
					end
				end
			end
		elseif entry then
			entry.users[me] = nil
			if entry.active then
				-- (Given back, unless the player changed it meanwhile: then the player's value is the base.)
				if hold.Get() == entry.set then
					hold.Set(entry.before)
				else
					-- (Changed by hand while held: it stands, and each character that wanted it keeps a mark,
					-- so its login doesn't turn it on again; cleared by that character's next pick.)
					entry.declined = entry.declined or {}
					for user in pairs(entry.users) do
						entry.declined[user] = true
					end
				end
				entry.active = false
			end
			if next(entry.users) == nil and not (entry.declined and next(entry.declined)) then
				held[hold.key] = nil
			end
		end
	end
	if ns.char then
		ns.char.barHoldsFor = layout and M.NameOf(layout) or nil
	end
end

-- The name a bar layout table is kept under, or nil.
function M.NameOf(layout)
	for name, ready in pairs(READY) do
		if ready == layout then
			return name
		end
	end
	for name, saved in pairs(Saved()) do
		if saved == layout then
			return name
		end
	end
	return nil
end

-- A spec changed, the game loaded, or the pick changed under the player (Used By, a delete): the settings
-- become what the bar layout in use now wants (given back for what it doesn't). Safe to run again: a setting
-- already held is left alone, so the player's own change stands.
function M.SpecChanged()
	local name, layout = M.Current()
	M.ApplyHolds(layout)
	if ns.char then
		ns.char.barHoldsFor = name
	end
end

function M.Held()
	local list = {}
	local me = Me()
	for _, hold in ipairs(M.HOLDS) do
		local entry = Holds()[hold.key]
		if entry and entry.active and entry.users[me] then
			list[#list + 1] = hold.key
		end
	end
	return list
end

-- (The preview is kept by name: a save under that name is drawn at once.)
local preview
function M.Preview(name)
	name = name and M.Get(name) and name or nil
	if preview == name then
		return
	end
	preview = name
	Changed(name and ("preview " .. name) or "preview ends")
end

function M.Shown()
	local layout = preview and M.Get(preview)
	if layout then
		return preview, layout
	end
	return M.Current()
end

function M.Pick(name, spec, kept)
	if not M.Get(name) then
		return nil, "no Button Layout is called that"
	end
	local picks = Picks()
	spec = Spec(spec)
	if kept then
		-- (The picks as they are, put back by Undo (Core/BarKeep.lua): only the settings and the drawing again.)
	elseif picks[spec] then
		picks[spec] = name
	elseif ns.SharedBindsOn and ns.SharedBindsOn() and ns.db then
		-- (For every spec, on a character that shares: the account's pick, which every character that
		-- shares follows, as the game's key bindings: docs/SPEC.md "Shared binds", promise 7.)
		picks.all = nil
		ns.db.barLayoutPick = name
	else
		picks.all = name
	end
	preview = nil
	-- (A new choice: this character's own changes to held settings no longer stand in its way.)
	for key, entry in pairs(Holds()) do
		if entry.declined then
			entry.declined[Me()] = nil
			if next(entry.declined) == nil then
				entry.declined = nil
				if next(entry.users) == nil and not entry.active then
					Holds()[key] = nil
				end
			end
		end
	end
	M.ApplyHolds(M.Get(name))
	if ns.char then
		ns.char.barHoldsFor = name
	end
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
	M.SpecChanged() -- (the layout in use may have changed: its settings with it)
	Changed("used by " .. tostring(mode))
	return true
end

-- Character Specific Keybindings (Core/Shared.lua) On: the Button Layout shown now becomes this character's
-- own pick; Off: its own pick for every spec goes, and it follows the account's.
function M.OwnPick(on)
	local picks = Picks()
	if on then
		-- (What the specs without their own pick show now: the account's.)
		picks.all = picks.all or Followed(ns.db and ns.db.barLayoutPick)
	else
		picks.all = nil
	end
	Changed(on and "own pick" or "account's pick")
end

function M.Reset()
	local picks = Picks()
	for key in pairs(picks) do
		picks[key] = nil
	end
	-- (A character that shares: Cross for the account, as every pick for all specs is; one with Character
	-- Specific Keybindings On: its own. Core/Shared.lua.)
	if ns.SharedBindsOn and ns.SharedBindsOn() and ns.db then
		ns.db.barLayoutPick = "Cross"
	else
		picks.all = "Cross"
	end
	preview = nil
	M.ApplyHolds(READY.Cross)
	Changed("reset to Cross")
	return true
end

-- Names: a player's own, 1 to 32 letters, no "|" (the game's text codes), not a ready-made one's.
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
			return nil, ready .. " is a ready-made Button Layout's name"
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
	if out.shows == "held" or piece.follows ~= nil then
		out.follows = {}
		if piece.follows ~= nil and type(piece.follows) ~= "table" then
			return nil, where .. ": what it follows is not a list"
		end
		for set, on in pairs(piece.follows or {}) do
			if not CAN_FOLLOW[set] then
				return nil, ("%s follows %s, which it can't"):format(where, tostring(set))
			end
			out.follows[set] = on == true or nil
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
		-- ("above": the held button's picture centred over the group, as Classic's top rows.)
		out.heldPicture = piece.heldPicture == "above" and "above" or piece.heldPicture == true
	end
	out.name = Words(piece.name, M.LIMITS.label)
	out.hidden = piece.hidden == true or nil
	out.steady = piece.steady == true or nil
	if piece.pictures ~= nil and piece.pictures ~= "corner" and piece.pictures ~= "under" then
		return nil, ("%s: %s is not where button pictures go"):format(where, tostring(piece.pictures))
	end
	out.pictures = piece.pictures
	out.slots = piece.slots == "keyboard" and "keyboard" or nil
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
	if M.ART_RENAMED[piece.art] then
		piece = Copy(piece)
		piece.art = M.ART_RENAMED[piece.art]
	end
	if not ART[piece.art] then
		return nil, ("%s: %s is not in the art gallery"):format(where, tostring(piece.art))
	end
	local out = { kind = "art", art = piece.art }
	Place(piece, out)
	out.size = Num(piece.size, 0.25, 3, 1)
	if piece.w ~= nil then out.w = Num(piece.w, 4, 2400, ART[piece.art].w) end
	if piece.h ~= nil then out.h = Num(piece.h, 4, 1200, ART[piece.art].h) end
	out.flip = piece.flip == true and M.CanFlip(piece.art) or nil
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
	if piece.w ~= nil then out.w = Num(piece.w, 40, 1200, 200) end
	if piece.h ~= nil and piece.id == "experience" then out.h = Num(piece.h, 8, EXPERIENCE_H, EXPERIENCE_H) end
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
		return nil, "it is not a Button Layout"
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
	-- (An older build's layout.experience, which experience bar to show, is no longer a bar layout's to say:
	-- dropped, as any unknown field.)
	local groups, buttons, arts, ids, extras = 0, 0, 0, {}, {}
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
			buttons = buttons + #M.Buttons(clean)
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
	-- (No button showing, or no piece at all, is a bar layout too: New Bar Layout starts empty, and Customize
	-- Bar asks once before leaving one with no group of buttons.)
	return out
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
		return nil, "no Button Layout is called that"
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
			-- (Too long with the name in it: "Custom N", the first one free.)
			number = 1
			repeat
				newName = ("Custom %d"):format(number)
				number = number + 1
			until not Taken(newName) and not READY[newName]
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
	-- (Every character follows: a pick of a name renamed since is looked up through db.barRenames.)
	if ns.db then
		ns.db.barRenames = type(ns.db.barRenames) == "table" and ns.db.barRenames or {}
		ns.db.barRenames[old] = new
		ns.db.barRenames[new] = nil
	end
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
		return nil, "a ready-made Button Layout can't be renamed"
	end
	local saved = Saved()
	if not saved[old] then
		return nil, "no Button Layout is called that"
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
	-- (What is kept by its name goes with it: Leave Anyway's mark, and the Screen Layouts that use it.)
	local left = ns.db and ns.db.barLeftEmpty
	if left and left[old] then
		left[new], left[old] = true, nil
	end
	for _, record in pairs(ns.db and ns.db.screenLayouts or {}) do
		if record.button == old then
			record.button = new
		end
	end
	Changed(("renamed %s to %s"):format(old, new))
	return true
end

function M.Delete(name)
	if READY[name] then
		return nil, "a ready-made Button Layout can't be deleted"
	end
	local saved = Saved()
	if not saved[name] then
		return nil, "no Button Layout is called that"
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
	if ns.db and ns.db.barLeftEmpty then
		ns.db.barLeftEmpty[name] = nil -- (a new one under that name is asked again)
	end
	M.SpecChanged() -- (this character's pick may have gone to Cross: its settings with it)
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
