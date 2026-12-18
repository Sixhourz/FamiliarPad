-- Screen Layouts (Core/ScreenLayouts.lua; spec "Screen Layout", step 2, doc "FamiliarPad: the whole-screen HUD
-- gap"). The promises' twin lines: a Button Layout never sets or moves anything outside the bar, and a look
-- setting or a moved piece never copies one (1); switching layout puts back places, look and Button Layout
-- together, and switching back restores the first exactly (3); a code made on one screen size keeps every
-- piece on another, in the same relation to its edges and middle (4); Import reads data only, adds a layout
-- under a free name, keeps its Button Layout under a free name and changes no bind, ring or behaviour
-- setting (5); Experience Bar › Show on an imported layout changes that one setting (6); only C_EditMode is
-- called for the game's pieces, and nothing changes in a fight (7). And Edit Mode's panel: Screen Layout,
-- Share Layout, Import Layout.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1280, 800 }
end

local function Text(value)
	if type(value) ~= "table" then
		return tostring(value)
	end
	local keys = {}
	for key in pairs(value) do
		keys[#keys + 1] = key
	end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	local out = {}
	for _, key in ipairs(keys) do
		out[#out + 1] = tostring(key) .. "=" .. Text(value[key])
	end
	return "{" .. table.concat(out, ",") .. "}"
end

function Run(ns)
	local UI, M, SL, Layouts = ns.UI, ns.BarLayouts, ns.ScreenLayouts, ns.Layouts
	local PB = UI.ProgressBars
	MOCK.editModeLayouts = { activeLayout = 1, layouts = {} }
	local function Settle()
		MOCK.Flush()
		MOCK.ResolveLayout()
	end
	local function IndexOf(name)
		for _, entry in ipairs((Layouts.List())) do
			if entry.name == name then return entry.index end
		end
	end
	local function InUse()
		local entry = Layouts.InUse()
		return entry and entry.name
	end
	local function XP()
		for _, piece in ipairs(ns.PIECES) do
			if piece.id == "progress" then return piece end
		end
	end
	local function Middle()
		return ns.MiddleOf(PB.Frame())
	end

	-- Two layouts, each with its own Button Layout, look and experience bar place.
	local a = Layouts.New(false)
	Settle()
	equal(InUse(), a, "a new layout in use: " .. tostring(a))
	M.Pick("Gryphon Row")
	ns.db.crosshair.look = "cross"
	ns.db.progress.words = "full"
	ns.db.progress.place = "own"
	XP().Set(XP(), 500, -300)
	Settle()
	local b = Layouts.New(true)
	Settle()
	equal(InUse(), b, "a copy in use: " .. tostring(b))
	equal(M.Current(), "Gryphon Row", "the copy starts with the same Button Layout")
	M.Pick("Cross")
	ns.db.crosshair.look = "circle"
	ns.db.progress.words = "short"
	XP().Set(XP(), -100, 120)
	Settle()
	-- 1. A look setting or a moved piece never copies a Button Layout.
	check(M.Get("Cross (Custom)") == nil and M.Get("Gryphon Row (Custom)") == nil, "a look setting or a moved piece copies no Button Layout")

	-- 3. Switching: places, look and Button Layout together; back restores the first exactly.
	check(Layouts.Use(IndexOf(a)), "switch to " .. a)
	Settle()
	equal(M.Current(), "Gryphon Row", "switching layout picks its Button Layout")
	equal(ns.db.crosshair.look, "cross", "and puts back its crosshair look")
	equal(ns.db.progress.words, "full", "and its experience bar's words")
	local x, y = Middle()
	check(math.abs(x - 500) < 2 and math.abs(y + 300) < 2, ("and its experience bar's place (%.0f, %.0f)"):format(x, y))
	local recordA = Text(SL.Records()[a])
	check(Layouts.Use(IndexOf(b)), "switch to " .. b)
	Settle()
	equal(M.Current(), "Cross", "the other's Button Layout")
	equal(ns.db.crosshair.look, "circle", "the other's crosshair")
	check(Layouts.Use(IndexOf(a)), "and back")
	Settle()
	equal(Text(SL.Records()[a]), recordA, "switching back restores the first exactly")
	equal(M.Current(), "Gryphon Row", "its Button Layout again")

	-- 4 and 5. Share on 1280x800, import on 1920x1080.
	local code = SL.Code(a)
	check(type(code) == "string" and code:sub(1, #SL.PREFIX) == SL.PREFIX, "Share: a code starting " .. SL.PREFIX)
	local bindsBefore = Text({ doubleTap = ns.db.doubleTap, rings = ns.db.accountRings, ringOptions = ns.db.rings,
		targeting = ns.db.ownTargeting, binds = ns.char.binds, charRings = ns.char.rings })
	local pickBefore, inUseBefore = M.Current(), InUse()
	local savesBefore = #MOCK.editModeSaves
	MOCK.uiParentSize = { 1920, 1080 }
	UI.FitAgain()
	local name, why = SL.Import(code)
	Settle()
	check(name ~= nil, "Import: added (" .. tostring(why) .. ")")
	check(name ~= a and IndexOf(name) ~= nil, "under a free name, never over one: " .. tostring(name))
	equal(InUse(), inUseBefore, "added, not switched to")
	equal(M.Current(), pickBefore, "the Button Layout in use unchanged by Import")
	equal(Text({ doubleTap = ns.db.doubleTap, rings = ns.db.accountRings, ringOptions = ns.db.rings,
		targeting = ns.db.ownTargeting, binds = ns.char.binds, charRings = ns.char.rings }), bindsBefore,
		"Import changes no bind, ring or behaviour setting")
	local carried = SL.Records()[name].button
	equal(carried, "Gryphon Row", "a ready-made Button Layout as it ships: named, nothing saved")
	check(M.Get("Gryphon Row 2") == nil, "no copy of it made")
	check(#MOCK.editModeSaves > savesBefore, "the game's layout written through C_EditMode.SaveLayouts")
	local place = ns.db.layoutPlaces[name].progress.at
	equal(place.x, 820, "4: a place near the right edge keeps its distance from it (500 of 640 -> 820 of 960)")
	equal(place.y, -440, "4: and from the bottom edge (-300 of 400 -> -440 of 540)")
	-- 6. On the imported layout, Experience Bar › Show changes that one setting.
	check(Layouts.Use(IndexOf(name)), "pick the imported layout")
	Settle()
	equal(M.Current(), carried, "its Button Layout in use")
	equal(ns.db.crosshair.look, "cross", "its look")
	local mx, my = Middle()
	check(math.abs(mx - 820) < 2 and math.abs(my + 440) < 2, ("its experience bar on screen where fitted (%.0f, %.0f)"):format(mx, my))
	ns.db.progress.show = "game"
	PB.Apply()
	Settle()
	equal(M.Current(), carried, "6: Show changed: the Button Layout's name unchanged")
	equal(ns.db.crosshair.look, "cross", "6: nothing else changed")
	ns.db.progress.show = "padline"
	PB.Apply()

	-- 5. A Button Layout of the player's own travels whole, kept under a free name, never over one.
	M.Copy("Cross", "Mine")
	M.Get("Mine").pieces[1].x = 11
	Layouts.Use(IndexOf(b))
	Settle()
	M.Pick("Mine")
	local mineCode = SL.Code(b)
	local name2 = SL.Import(mineCode)
	Settle()
	local carried2 = SL.Records()[name2].button
	check(carried2 ~= nil and carried2 ~= "Mine" and M.Get(carried2) ~= nil and not M.Ready(carried2),
		"its Button Layout kept under a free name, never over one of yours: " .. tostring(carried2))
	equal(Text(M.Get(carried2).pieces), Text(M.Validate(M.Get("Mine")).pieces), "the Button Layout whole")

	-- A login never changes or records a Button Layout: another character left the layout in use.
	local recordB = SL.Records()[b].button
	local myPick = M.Current()
	ns.db.layoutInUseBy = "Someone-Else"
	ns.char.barLayout.all = "Row" -- (this character's own pick, as its login finds it)
	ns.db.layoutInUse = a -- (and the layout another character left in use, though the game's is b)
	Layouts.Follow()
	Settle()
	equal(SL.Records()[a].button, "Gryphon Row", "a login: the layout left keeps its Button Layout, not this character's pick")
	equal(M.Current(), "Row", "a login: this character's Button Layout unchanged")
	equal(SL.Records()[b].button, recordB, "and the layout in use keeps its record")
	ns.char.barLayout.all = myPick

	-- 7. Nothing in a fight: Import refused, a switch waits for its end.
	MOCK.EnterCombat()
	local refused, fightWhy = SL.Import(code)
	check(refused == nil and fightWhy == "in combat", "7: Import refused in a fight")
	check(not Layouts.Use(IndexOf(a)), "7: a switch refused in a fight")
	MOCK.LeaveCombat()
	Settle()

	-- Codes that aren't one: refused with the next step, nothing changed.
	local count = #(Layouts.List())
	local none, notWhy, next = SL.Read(ns.BarKeep.Code("Cross"))
	check(none == nil and notWhy:find("Button Layout", 1, true) and next ~= nil, "a Button Layout's code: refused, with where it goes")
	check(SL.Read(SL.PREFIX .. "garbage") == nil, "a damaged code: refused")
	local evil = SL.PREFIX .. ns.EncodeText({ name = "X", screen = { w = 1280, h = 800 }, systems = { { system = 3, systemIndex = 1,
		anchorInfo = { point = "TOPLEFT", relativeTo = "UIParent; DoSomething()", relativePoint = "TOPLEFT", offsetX = 1, offsetY = 1 } } },
		look = { crosshair = { look = "x(); y" } } })
	local readEvil = SL.Read(evil)
	check(readEvil ~= nil and #readEvil.systems == 0 and readEvil.look.crosshair.look == nil,
		"data only: a piece anchored to anything but a frame name, or a look word that isn't one, is dropped")
	equal(#(Layouts.List()), count, "reading adds nothing")

	-- A changed ready-made Button Layout is saved as a copy; if the layout then can't be added, the copy goes.
	local changed = SL.Read(code)
	changed.button.layout.pieces[1].x = (changed.button.layout.pieces[1].x or 0) + 7
	local changedCode = SL.PREFIX .. ns.EncodeText({ name = "Changed", screen = changed.screen, systems = changed.systems,
		places = changed.places, look = changed.look, button = changed.button })
	local realAdd = Layouts.Add
	Layouts.Add = function() return nil, "a test refusal" end
	local none2 = SL.Import(changedCode)
	Layouts.Add = realAdd
	check(none2 == nil and M.Get("Gryphon Row 2") == nil, "a refused import takes back the copy it saved of a changed ready-made one")

	-- Edit Mode's panel: Screen Layout, Share Layout, Import Layout.
	check(UI.EditMode.Enter(), "Edit Mode opens")
	UI.EditPanel.Open()
	local st = UI.EditPanel.State()
	st.at, st.col = 1, 1
	MOCK.Pad("PAD1")
	local words = {}
	for _, entry in ipairs(st.list and st.list.entries or {}) do
		words[#words + 1] = tostring(entry.words)
	end
	words = table.concat(words, ", ")
	contains(words, "Share Layout", "the layouts list: Share Layout")
	contains(words, "Import Layout", "and Import Layout")
	MOCK.Pad("PAD2")
	UI.EditMode.Leave(true)
end
