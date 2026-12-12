-- The setup guide (reworked 10 Dec; spec doc "Setup guide rework"): it opens the first time
-- FamiliarPad does, on Welcome. Default is one press: FamiliarPad's targeting on L1 / R1 and FamiliarPad's
-- screens, every other button exactly as it was. Custom is three docked pages where the card with
-- focus is put on for trying: Cross keeps it, Circle goes back and puts it back, closing puts back
-- what wasn't kept, a fight closes it and puts back. It ends on the real bar, lit as Quick Bind
-- lights it, with three tiles. Options closes; Help › Run Setup Again opens Welcome; it fits every
-- screen size.

function BeforeLoad()
	MOCK.geometry = true
end

-- Every pad button the game has, alone and with the modifiers FamiliarPad's sets use.
local PAD_KEYS = { "PAD1", "PAD2", "PAD3", "PAD4", "PAD5", "PAD6", "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT",
	"PADLSHOULDER", "PADRSHOULDER", "PADLTRIGGER", "PADRTRIGGER", "PADLSTICK", "PADRSTICK", "PADBACK", "PADFORWARD",
	"PADSYSTEM", "PADSOCIAL", "PADPADDLE1", "PADPADDLE2", "PADPADDLE3", "PADPADDLE4" }
local SHOULDERS = { PADLSHOULDER = true, PADRSHOULDER = true }

local function Serial(value)
	if type(value) ~= "table" then
		return tostring(value)
	end
	local keys = {}
	for key in pairs(value) do table.insert(keys, tostring(key)) end
	table.sort(keys)
	local parts = {}
	for _, key in ipairs(keys) do
		local item = value[key]
		if item == nil then item = value[tonumber(key)] end
		table.insert(parts, key .. "=" .. Serial(item))
	end
	return "{" .. table.concat(parts, ",") .. "}"
end

function Run(ns)
	ns.SetOwnTargeting(false)
	local UI = ns.UI
	local Setup = UI.Setup
	local state = Setup.State()
	local function Pad(key, lt, rt)
		MOCK.Triggers(lt, rt)
		MOCK.Pad(key)
		MOCK.Triggers(false, false)
	end
	-- What every button does: FamiliarPad's binds; what each button of the four sets does (the
	-- game's crossbar slot, or FamiliarPad's bind); and the binding of every pad key, alone and with
	-- the modifiers, but L1 / R1 and the buttons of their sets. (FamiliarPad's targeting takes those
	-- as Controller Forever does, so L1 + Cross can be Target Self; with no shoulder held each
	-- still does the game's action, which the sets' line checks.)
	local function Buttons()
		local keys, sets = {}, {}
		for _, key in ipairs(PAD_KEYS) do
			local spot = UI.KeySpot(key)
			if not SHOULDERS[key] and not ns.IN_BAR[spot] then
				for _, mod in ipairs({ "", "SHIFT-", "CTRL-", "ALT-", "CTRL-SHIFT-" }) do
					keys[mod .. key] = GetBindingAction(mod .. key) or ""
				end
			end
		end
		for _, layer in ipairs(ns.LAYERS_ORDER) do
			for spot in pairs(ns.SPOT) do
				if spot ~= "lb" and spot ~= "rb" then
					sets[layer .. "+" .. spot] = Serial(ns.CombatAction(layer, spot))
				end
			end
		end
		return Serial(ns.Binds()) .. Serial(sets) .. Serial(keys)
	end

	-- First login with FamiliarPad: the guide opens by itself a few seconds in, on Welcome.
	check(not (Setup.Frame() and Setup.Frame():IsShown()), "not straight away at login")
	MOCK.Advance(UI.WELCOME_DELAY)
	local frame = Setup.Frame()
	check(frame and frame:IsShown(), "the first login opens the setup guide by itself")
	check(ns.db.welcomed, "only once")
	equal(state.page, "welcome", "on Welcome")
	Setup.Finish()
	ns.db.welcomed = false

	-- First open: the guide, not the window.
	UI.Toggle()
	check(frame:IsShown(), "the first open shows the setup guide")
	check(not (UI.window and UI.window:IsShown()), "not the settings window")
	equal(state.page, "welcome", "on Welcome")
	check(frame.cards[1]:IsShown() and frame.cards[2]:IsShown() and not frame.cards[3]:IsShown(), "two cards: Default, Custom")
	check(frame.cards[1].tag:IsShown() and not frame.cards[2].tag:IsShown(), "Default is Recommended")

	-- Closing Welcome changes nothing.
	local plates, buttons = GetCVar("nameplateShowAll"), Buttons()
	Pad("PADFORWARD")
	check(not frame:IsShown(), "Options closes it")
	equal(GetCVar("nameplateShowAll"), plates, "and changes nothing")
	equal(Buttons(), buttons, "no button changed")
	check(not ns.OwnTargeting(), "targeting as it was")
	UI.Toggle()
	check(UI.window:IsShown(), "the next open is the settings window")
	UI.Toggle()

	-- Default: one press. FamiliarPad's targeting on L1 / R1 and FamiliarPad's screens; no other button.
	ns.db.bags.look, ns.db.questMarks.show = false, false
	if ns.db.nameplates.started then
		ns.PutBackNameplates()
		ns.db.nameplates.started = false
	end
	local view = ns.GetBind("", "view")
	local viewBefore = Serial(view)
	buttons = Buttons()
	Setup.Open()
	Pad("PAD1")
	equal(state.page, "bar", "Default goes straight to the bar")
	equal(Buttons(), buttons, "Default changes no other button: every bind, every button of the four sets and every other pad key is as it was")
	equal(Serial(ns.GetBind("", "view")), viewBefore, "the chat keyboard isn't put on View: View keeps the game's pop-up focus (the author, 9 Dec)")
	check(ns.OwnTargeting(), "FamiliarPad's targeting on")
	check(ns.db.bags.look and ns.db.nameplates.started and ns.db.questMarks.show, "bags, nameplates and quest marks on")
	check(frame.result:IsShown(), "the result line says what Default set")
	check(frame.result.text:GetText():find("Every other button is the game's", 1, true) ~= nil, "and that every other button is the game's")
	MOCK.ResolveLayout()
	check(frame.result:GetHeight() >= frame.result.text:GetStringHeight() + 16 - 0.5, "the result line grows round its words")

	-- The end: the real bar, lit as Quick Bind lights it, showing the set held.
	equal(UI.Bar.quick, "", "the bar is lit (nothing held: the set without a trigger)")
	check(frame.how.box:IsShown(), "Hold L2 / R2 is boxed until a set has been held")
	Pad("PADLTRIGGER", true, false)
	check(ns.db.setsTried, "holding a trigger counts as tried")
	MOCK.Triggers(true, false)
	Setup.Refresh()
	equal(UI.Bar.quick, "LT", "L2 held: the bar shows L2's set")
	MOCK.Triggers(false, false)
	Setup.Refresh()
	check(not frame.how.box:IsShown(), "the box goes once tried")
	check(frame.tiles[1]:IsShown() and frame.tiles[2]:IsShown() and frame.tiles[3]:IsShown(), "three tiles")
	equal(state.at, 1, "Put a Spell on a Button has focus")
	-- Try a Ring: the ring held open on the game, nothing cast.
	Pad("PADDRIGHT")
	equal(state.at, 2, "D-pad right: Try a Ring")
	Pad("PAD1")
	check(UI.RingDemoFrame() ~= nil or frame.result.text:GetText():find("No ring", 1, true), "Try a Ring opens a ring, or says there is none")
	-- Change Setup: back to Welcome; the bar lets go.
	Pad("PADDRIGHT")
	Pad("PAD1")
	equal(state.page, "welcome", "Change Setup: Welcome")
	equal(UI.Bar.quick, nil, "the bar is the game's again")
	check(UI.RingDemoFrame() == nil, "the ring closes")
	Pad("PADFORWARD")
	check(ns.OwnTargeting() and ns.db.bags.look, "what Default set stays after closing")

	-- Put a Spell on a Button: the guide closes into Quick Bind.
	Setup.Open()
	Pad("PAD1")
	Pad("PAD1")
	check(not frame:IsShown(), "Put a Spell on a Button closes the guide")
	check(UI.QuickBind.IsOpen(), "and opens Quick Bind on the bar")
	UI.QuickBind.Leave(true)

	-- Custom: three docked pages; the card with focus is put on, for trying.
	ns.SetOwnTargeting(false)
	ns.db.bags.look, ns.db.questMarks.show = false, false
	ns.PutBackNameplates()
	ns.db.nameplates.started = false
	ns.db.device = "auto"
	Setup.Open()
	Pad("PADDDOWN")
	Pad("PAD1")
	equal(state.page, "controller", "Custom: Your controller")
	check(frame.progress:IsShown(), "with Custom's progress")
	equal(frame.progress.step:GetText(), "Step 1 of 3", "Step 1 of 3")
	MOCK.ResolveLayout()
	check(math.abs(frame:GetLeft() * frame:GetEffectiveScale() - UI.SCREEN_MARGIN) < 1 and frame:GetBottom() * frame:GetEffectiveScale() >= UI.SCREEN_MARGIN - 1, "docked to the left of the game, 16 clear of the screen's edges")
	check(Setup.Side():IsShown(), "the Live tag on the game beside it")
	Pad("PADDDOWN")
	equal(ns.db.device, ns.DEVICE_TYPES[1], "highlighting Another controller puts it on")
	Pad("PADDRIGHT")
	equal(ns.db.device, ns.DEVICE_TYPES[2], "D-pad right: the next one, on now")
	Pad("PADDUP")
	equal(ns.db.device, "auto", "back on the found one")
	Pad("PAD1")
	equal(state.page, "targeting", "Cross keeps it: Targeting")
	equal(state.kept.controller, "auto", "kept")

	-- Targeting: FamiliarPad's is tried at once; L1 and R1 go through to the game.
	check(ns.OwnTargeting(), "FamiliarPad's targeting on, for trying")
	local hints = {}
	for _, text in ipairs(frame.hintTexts) do
		if text:IsShown() then table.insert(hints, text:GetText() or "") end
	end
	check(table.concat(hints, " "):find("Try", 1, true) ~= nil, "the prompt line says L1 / R1 Try")
	frame:GetScript("OnGamePadButtonDown")(frame, "PADLSHOULDER")
	check(frame.propagate, "L1 goes through to the game on Targeting")
	frame:GetScript("OnGamePadButtonDown")(frame, "PAD1")
	-- (Cross went to the guide, not the game: FamiliarPad's kept.)
	equal(state.page, "screens", "Cross keeps it: FamiliarPad's screens")
	check(not frame.propagate, "Cross is the guide's")
	check(state.kept.targeting == true and ns.OwnTargeting(), "FamiliarPad's targeting kept")

	-- Screens: All is tried; Circle goes back and puts back what was there.
	check(ns.db.bags.look and ns.db.nameplates.started, "All is on for trying")
	local view2 = Serial(ns.GetBind("", "view"))
	equal(view2, viewBefore, "All leaves View alone")
	Pad("PAD2")
	equal(state.page, "targeting", "Circle: back to Targeting")
	check(not ns.db.bags.look and not ns.db.nameplates.started, "and the screens are put back")
	check(ns.OwnTargeting(), "the kept targeting stays")
	Pad("PADDDOWN")
	check(not ns.OwnTargeting(), "highlighting The game's puts the game's targeting on")
	Pad("PAD1")
	equal(state.kept.targeting, false, "kept: the game's")
	-- Pick each: rows On / Off, each put on as it changes, Keep These ends on the bar.
	Pad("PADDDOWN")
	equal(state.at, 2, "Pick each")
	Pad("PAD1")
	equal(state.page, "pick", "Pick each: a row for each screen")
	equal(frame.progress.step:GetText(), "Step 3 of 3", "still Step 3 of 3")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PAD1")
	check(state.pick.chat, "the chat keyboard can be picked")
	equal(ns.GetBind("", "view").hold.name, "CHAT", "and is on View for trying")
	Pad("PAD1")
	check(not state.pick.chat, "and off again")
	equal(Serial(ns.GetBind("", "view")), viewBefore, "View as it was")
	Pad("PADDUP")
	Pad("PADDUP")
	Pad("PADDUP")
	Pad("PAD1")
	check(state.pick.bags and ns.db.bags.look, "bags On, on now")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PAD1")
	equal(state.page, "bar", "Keep These: the bar")
	check(ns.db.bags.look and not ns.db.nameplates.started, "what was picked stays")
	check(frame.result:IsShown(), "the result line says what was set")
	Pad("PADFORWARD")
	check(ns.db.bags.look and not ns.OwnTargeting(), "kept after closing")

	-- Closing in the middle puts back what was only being tried.
	ns.db.bags.look = false
	Setup.Open()
	Pad("PADDDOWN")
	Pad("PAD1")
	Pad("PAD1")
	check(ns.OwnTargeting(), "FamiliarPad's targeting on for trying")
	Pad("PADFORWARD")
	check(not frame:IsShown(), "Options closes")
	check(not ns.OwnTargeting(), "and the game's targeting is back: it was only tried")
	equal(ns.db.device, "auto", "the kept controller stays")

	-- A fight closes it and puts back what was being tried.
	Setup.Open()
	Pad("PADDDOWN")
	Pad("PAD1")
	Pad("PAD1")
	Pad("PAD1")
	check(ns.db.bags.look, "All on for trying")
	MOCK.EnterCombat()
	check(not frame:IsShown(), "a fight closes the guide")
	check(not ns.db.bags.look, "and puts back what was only being tried")
	Setup.Open()
	check(not frame:IsShown(), "it doesn't open in one")
	MOCK.LeaveCombat()
	check(ns.OwnTargeting(), "the kept targeting stays")

	-- Help › Run Setup Again: Welcome, in place of the window.
	UI.Open("Help", "Help")
	local page = UI.CurrentPage()
	for index, row in ipairs(page.rows) do
		if row.label == "Run Setup Again" then
			UI.Select(page, index)
		end
	end
	MOCK.Pad("PAD1")
	check(frame:IsShown(), "Help › Run Setup Again opens it")
	equal(state.page, "welcome", "on Welcome")
	check(not UI.window:IsShown(), "in place of the window")
	Setup.Finish()

	-- Layout: every page at every screen size, with the longest controller name.
	local pages = {
		{ "welcome" }, { "controller" }, { "controller", 2 }, { "targeting" }, { "screens" }, { "pick" }, { "bar" },
	}
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = size
		for _, entry in ipairs(pages) do
			Setup.Open()
			state.other = "steam"
			state.page = entry[1]
			state.at = entry[2] or 1
			state.showResult = entry[1] == "bar"
			state.result = entry[1] == "bar" and "Default set: FamiliarPad's targeting on {lb} {rb}, and the bags' look, nameplates and quest marks. Every other button is the game's." or nil
			Setup.Refresh()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
				check(false, ("%dx%d %s: %s"):format(size[1], size[2], entry[1], problem.text))
			end
			if entry[1] ~= "welcome" and entry[1] ~= "bar" then
				for _, problem in ipairs(LayoutFailures(UI.CheckLayout(Setup.Side()))) do
					check(false, ("%dx%d %s beside: %s"):format(size[1], size[2], entry[1], problem.text))
				end
			end
			Setup.Finish()
		end
	end
end
