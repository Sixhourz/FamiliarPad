-- The setup guide: it opens the first time Padline does; every step can be skipped and nothing
-- changes unless it's picked; Just My Controller is one step; the first-spell step has the
-- spellbook's tabs on L2 / R2, and A then the button (LT held: its set) puts the spell there; a
-- ring the same; R1 is Next (Finish on Screens, which sets nothing until then); Options closes;
-- a fight closes it; Help › Run Setup Again opens it; it fits the three screens.

local HS = 78

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[HS] = { "Heroic Strike", 132282 }
	MOCK.spellbook = { { "Arms", 132355, { HS } } }
end

function Run(ns)
	-- (These are the game's own shoulders: Padline's Targeting off. On: tests/test_targeting.lua.)
	ns.SetOwnTargeting(false)
	local UI = ns.UI
	local Setup = UI.Setup
	local state = Setup.State()
	local function Pad(key, lt, rt)
		MOCK.Triggers(lt, rt)
		MOCK.Pad(key)
		MOCK.Triggers(false, false)
	end

	-- First login with Padline: the guide opens by itself a few seconds in.
	check(not (Setup.Frame() and Setup.Frame():IsShown()), "not straight away at login")
	MOCK.Advance(UI.WELCOME_DELAY)
	local frame = Setup.Frame()
	check(frame and frame:IsShown(), "the first login opens the setup guide by itself")
	check(ns.db.welcomed, "only once")
	frame:Hide()
	ns.db.welcomed = false

	-- First open: the guide, not the window.
	UI.Toggle()
	frame = Setup.Frame()
	check(frame and frame:IsShown(), "the first open shows the setup guide")
	check(not (UI.window and UI.window:IsShown()), "not the settings window")
	equal(state.step, 0, "on Welcome")

	-- Skip Setup: nothing changes.
	local before = GetCVar("nameplateShowAll")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PAD1")
	check(not frame:IsShown(), "Skip Setup closes it")
	equal(GetCVar("nameplateShowAll"), before, "and changes nothing")
	equal(ns.BoundButtons(), 0, "no button taken")
	UI.Toggle()
	check(UI.window:IsShown(), "the next open is the settings window")
	UI.Toggle()

	-- Just My Controller: one step, then All set.
	Setup.Open()
	Pad("PADDDOWN")
	Pad("PAD1")
	equal(state.step, 1, "Just My Controller: the controller step")
	Pad("PAD4")
	check(frame.aboutBox:IsShown(), "Y: What Is This?")
	Pad("PAD4")
	check(not frame.aboutBox:IsShown(), "Y again closes it")
	Pad("PADDRIGHT")
	equal(ns.db.device, ns.DEVICE_TYPES[2], "the D-pad picks another controller")
	Pad("PADDLEFT")
	Pad("PAD1")
	equal(state.step, 6, "then All set")
	check(state.done[1]:find("Controller:") ~= nil, "the summary says the controller")
	Pad("PAD1")
	check(not frame:IsShown(), "A: Play")

	-- Show Me Around: every step.
	ns.db.device = "auto"
	Setup.Open()
	Pad("PAD1")
	equal(state.step, 1, "step 1")
	Pad("PAD1")
	equal(state.step, 2, "step 2: the four sets")
	Pad("PADLTRIGGER", true, false)
	check(state.seen.LT, "LT held is seen")
	Pad("PADRTRIGGER", true, true)
	check(state.seen.LTRT, "both held")
	Pad("PADRTRIGGER", false, true)
	equal(state.done[2], "Tried the four sets", "LT and RT seen")
	equal(ns.BoundButtons(), 0, "nothing is cast or bound by trying")
	Pad("PAD1")
	equal(state.step, 3, "step 3: a first spell")
	-- The spellbook's tabs on L2 / R2 (the author, 10 Dec), then Items, Macros, Special actions.
	check(frame.tabs.frame:IsShown(), "the spellbook's tab row shows")
	equal(state.tabs[1].name, "Arms", "its first tab is the spellbook's first")
	check(state.tabs[1].icon ~= nil, "with the spellbook's picture")
	equal(state.entries[1].label, "Heroic Strike", "your spells are listed")
	equal(state.entries[1].value, "Not Bound", "with where they are (Not Bound, as Binds says)")
	Pad("PADRTRIGGER")
	equal(state.tabIndex, 2, "R2 alone: the next tab")
	Pad("PADLTRIGGER")
	equal(state.tabIndex, 1, "L2 alone: back")
	Pad("PAD1")
	check(state.waiting ~= nil, "A: waiting for the button")
	Pad("PAD1", true, false)
	equal(ns.CombatAction("LT", "bottom") and (ns.CombatAction("LT", "bottom").shows or ns.CombatAction("LT", "bottom")).id, HS,
		"LT held + A: Heroic Strike on LT + A")
	equal(state.done[3], "Heroic Strike on {lt} + {bottom}", "the summary says so")
	Pad("PADRSHOULDER")
	equal(state.step, 4, "R1: on to rings")
	Pad("PADRSHOULDER")
	equal(state.done[4], "Skipped", "R1 on a step not done marks it skipped")
	equal(state.step, 5, "step 5: screens")
	equal(state.screens[2], false, "the chat keyboard row starts Off: View is the game's pop-up focus button (the author, 9 Dec)")
	equal(state.screens[3], true, "nameplates show as they are: On (set on first load)")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PAD1")
	equal(state.screens[3], false, "A turns the nameplates row Off")
	check(ns.db.nameplates.started, "nothing set before Menu")
	local view = ns.GetBind("", "view")
	equal(view and view.hold, nil, "View untouched before Menu")
	Pad("PADRSHOULDER")
	equal(state.step, 6, "R1 Finish")
	equal(ns.db.nameplates.started, false, "nameplates Off: the game's values put back")
	view = ns.GetBind("", "view")
	equal(view and view.hold, nil, "the chat keyboard isn't put on View unless picked: View keeps the game's pop-up focus")
	Pad("PAD1")
	check(not frame:IsShown(), "A: Play")

	-- Rings: pick one, press the button; the game's face buttons alone stay the game's.
	Setup.Open()
	Pad("PAD1")
	Pad("PADRSHOULDER")
	Pad("PADRSHOULDER")
	Pad("PADRSHOULDER")
	equal(state.step, 4, "R1 three times: rings")
	check(#state.entries > 0, "the rings are listed")
	local ring = state.entries[1].action
	Pad("PAD1")
	check(state.waiting ~= nil, "A: waiting for a button")
	Pad("PAD3")
	check(state.waiting ~= nil, "X alone is the game's Interact: not taken")
	Pad("PADRSHOULDER")
	equal(ns.CombatAction("", "rb") and ns.CombatAction("", "rb").name, ring.name, "RB opens the ring")
	equal(state.done[4], ns.ActionText(ring) .. " on {rb}", "the summary says so")
	Pad("PADRSHOULDER")
	equal(state.step, 5, "R1 goes on")
	-- Options is Close on every step: it leaves the guide.
	Pad("PADFORWARD")
	check(not frame:IsShown(), "Options closes the guide")

	-- A fight closes it.
	MOCK.EnterCombat()
	check(not frame:IsShown(), "a fight closes the guide")
	Setup.Open()
	check(not frame:IsShown(), "it doesn't open in one")
	MOCK.LeaveCombat()

	-- Help › Run Setup Again.
	UI.Open("Help", "Help")
	local page = UI.CurrentPage()
	for index, row in ipairs(page.rows) do
		if row.label == "Run Setup Again" then
			UI.Select(page, index)
		end
	end
	MOCK.Pad("PAD1")
	check(frame:IsShown(), "Help › Run Setup Again opens it")
	check(not UI.window:IsShown(), "in place of the window")

	-- Layout, every step, at the three screens.
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = size
		for step = 0, 6 do
			Setup.Open()
			if step > 0 then
				state.step = step
				if step == 5 then state.screens = { true, true, true, true, true } end
				Setup.Refresh()
			end
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
				check(false, ("%dx%d step %d: %s"):format(size[1], size[2], step, problem.text))
			end
		end
	end
	Setup.Finish()
end
