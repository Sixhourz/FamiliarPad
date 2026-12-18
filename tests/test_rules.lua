-- Button rules: checked top to bottom at the press in the game's macro conditions; the first
-- true one runs, else the In Combat action; a rule about the focus casts on the focus; an Out of
-- Combat action still comes first out of a fight; with Interact's Attack line changed, what's in
-- front of you still comes first; R3 in Choose Action opens them in the Advanced view; A adds (when, then
-- do), A on a rule shows Change / Move Up / Move Down, X deletes and says what went, L2 / R2 do
-- nothing (redesign group 2); a profile keeps them; the pages fit.

local HEROIC, REVENGE, INTERVENE, PUMMEL, HAMSTRING = 78, 6572, 3411, 6552, 1715
local SIZES = MOCK.SCREENS
local gameClicks = {}

-- (Written for the Interact Prompt Off, as it was out of the box before 18 Dec: tests/test_prompt.lua
-- has it On.)
function AfterFiles(ns)
	ns.defaults.prompt.on = false
end

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[HEROIC] = { "Heroic Strike", 132282 }
	MOCK.spells[REVENGE] = { "Revenge", 132353 }
	MOCK.spells[INTERVENE] = { "Intervene", 132365 }
	MOCK.spells[PUMMEL] = { "Pummel", 132938 }
	MOCK.spells[HAMSTRING] = { "Hamstring", 132316 }
	MOCK.spellbook = { { "Arms", 132355, { HEROIC, REVENGE, INTERVENE, PUMMEL, HAMSTRING } } }
	local interact = CreateFrame("Button", "TestGameInteract", UIParent)
	interact:SetScript("OnClick", function(_, _, down) table.insert(gameClicks, down and "down" or "up") end)
	GamepadMainActionBarFrame = CreateFrame("Frame", nil, UIParent)
	GamepadMainActionBarFrame.PageUnit = { actionBars = { topBar = {
		GetActionButtonByIndex = function(_, index) return index == 5 and interact or nil end,
	} } }
end

local function Press(key)
	MOCK.fired = {}
	wipe(gameClicks)
	MOCK.Triggers(false, false)
	MOCK.Press(key)
	MOCK.Press(key, true)
	return MOCK.fired[1]
end

function Run(ns)
	local UI = ns.UI
	ns.SetBind("", "bottom", "combat", { kind = "spell", id = HEROIC })
	ns.SetRules("", "bottom", {
		{ when = "stance:2", action = { kind = "spell", id = REVENGE } },
		{ when = "help", action = { kind = "spell", id = INTERVENE } },
		{ when = "focus", action = { kind = "spell", id = PUMMEL } },
	})
	equal(#ns.Rules("", "bottom"), 3, "three rules kept")
	check(MOCK.BindingOf("PAD1") ~= nil, "a button with rules is FamiliarPad's")

	equal(Press("PAD1"), "spell:78", "no rule true: the In Combat action")
	MOCK.conditions = { ["stance:2"] = true }
	equal(Press("PAD1"), "macro:/cast Revenge", "In Stance 2: Revenge")
	MOCK.units.target, MOCK.hostile.target = "Player-1", false
	equal(Press("PAD1"), "macro:/cast Revenge", "the first true rule wins")
	local barSlot = UI.Bar.bars[""].slots.bottom
	UI.Bar.Refresh()
	equal(barSlot.action and barSlot.action.id, REVENGE, "the bar shows what a press does now: Revenge")
	MOCK.conditions = {}
	UI.Bar.Refresh()
	equal(barSlot.action and barSlot.action.id, INTERVENE, "the stance goes: the bar shows Intervene")
	equal(Press("PAD1"), "macro:/cast Intervene", "a friend targeted: Intervene")
	MOCK.units.target = nil
	MOCK.units.focus, MOCK.hostile.focus = "Creature-1", true
	equal(Press("PAD1"), "macro:/cast [@focus] Pummel", "a rule about the focus casts on the focus")
	MOCK.units.focus = nil
	MOCK.EnterCombat()
	MOCK.conditions = { ["stance:2"] = true }
	equal(Press("PAD1"), "macro:/cast Revenge", "in a fight too")
	MOCK.LeaveCombat()
	MOCK.conditions = {}

	-- An Out of Combat action comes first out of a fight.
	ns.SetBind("", "bottom", "idle", { kind = "spell", id = HAMSTRING })
	MOCK.conditions = { ["stance:2"] = true }
	equal(Press("PAD1"), "spell:1715", "out of a fight: the Out of Combat action")
	MOCK.EnterCombat()
	equal(Press("PAD1"), "macro:/cast Revenge", "in one: the rules")
	MOCK.LeaveCombat()
	MOCK.conditions = {}
	ns.SetBind("", "bottom", "idle", nil)

	-- A ring can't be a rule; nine rules keep eight.
	local many = {}
	for _ = 1, 9 do table.insert(many, { when = "combat", action = { kind = "spell", id = HEROIC } }) end
	table.insert(many, 1, { when = "combat", action = { kind = "ring", name = "auras" } })
	ns.SetRules("", "right", many)
	equal(#ns.Rules("", "right"), 8, "no ring, and eight rules at most")
	ns.SetRules("", "right", nil)
	equal(ns.GetBind("", "right"), nil, "no rules: nothing kept")

	-- With Interact's Attack line changed (Core/Interact.lua): what's in front of you first, then
	-- the rules, then Interact's own press.
	ns.SetInteractSpell({ kind = "spell", id = HAMSTRING })
	ns.SetRules("", "left", { { when = "mounted", action = { kind = "spell", id = REVENGE } } })
	MOCK.conditions = { mounted = true }
	equal(Press("PAD3"), "macro:/cast Revenge", "X: the rule")
	MOCK.units.softinteract = "Creature-2"
	Press("PAD3")
	equal(gameClicks[1], "down", "something in front of you: the game's Interact first")
	MOCK.units.softinteract = nil
	MOCK.conditions = {}
	MOCK.units.target, MOCK.hostile.target = "Creature-3", true
	ns.InteractLook() -- (the game's list, as Lua reads it out of a fight)
	equal(Press("PAD3"), "macro:/target [@target,harm,nodead][@mouseover,harm,nodead][@softenemy,harm,nodead]\n/startattack\n/cast Hamstring",
		"no rule true: Interact's pick for Attack")
	MOCK.units.target = nil
	ns.SetRules("", "left", nil)
	ns.ResetInteract()

	-- A profile keeps the rules.
	local snapshot = ns.Snapshot()
	ns.SetRules("", "bottom", nil)
	ns.ApplyProfile(snapshot, "test")
	equal(#ns.Rules("", "bottom"), 3, "applying a profile brings the rules back")

	-- The screens: R3 in Choose Action (Advanced view) opens the rules.
	ns.db.welcomed = true
	ns.db.advanced = true
	UI.Open("Keybindings", "All Actions")
	-- (Quick Bind: Triangle on All Actions; Choose Action for A, as Your Buttons opens it (A
	-- selected puts the game's Jump in hand, and Y would place it); R3 there is its rules.)
	MOCK.Pad("PAD4")
	UI.QuickBind.Leave()
	UI.QuickBind.Enter({ choose = { layer = "", spot = "bottom" } })
	check(UI.QuickBind.State() and UI.QuickBind.State().choosing, "Choose Action is open for A")
	local hinted = false
	for _, hint in ipairs(UI.QuickBind.Frame().flyout.hints) do
		hinted = hinted or hint[1] == "r3"
	end
	check(hinted, "and its hints name Rules in the Advanced view")
	MOCK.Pad("PADRSTICK")
	local page = UI.CurrentPage()
	check(not UI.QuickBind.IsOpen() and UI.window:IsShown(), "R3: Quick Bind closes and FamiliarPad's window is back")
	equal(page.tab, "Rules", "on the button's rules")
	equal(page.lines[1].when:GetText(), "In Stance 2", "rule 1's when")
	equal(page.lines[1].action:GetText(), ns.ActionText({ kind = "spell", id = REVENGE }), "and what it does")
	equal(page.lines[4].when:GetText(), "Otherwise", "then Otherwise")
	equal(page.lines[4].action:GetText(), ns.ActionText({ kind = "spell", id = HEROIC }), "the In Combat action")
	local function Said()
		local said = {}
		for _, hint in ipairs(UI.OrderHints(page:HintsFor(page.entries[page.at]))) do
			table.insert(said, hint[2])
		end
		return table.concat(said, ", ")
	end
	equal(Said(), "Close, Search, Section, Delete Rule, Change, Back", "the prompt line on a rule")
	MOCK.Pad("PADRTRIGGER")
	equal(ns.Rules("", "bottom")[1].when, "stance:2", "R2 does nothing here (it is the tab button everywhere else)")
	equal(UI.CurrentPage(), page, "and stays on the page")
	MOCK.Pad("PAD1")
	equal(page.entries[page.at].sub, "change", "A on rule 1: its rows show, focus on Change")
	local subs = {}
	for _, entry in ipairs(page.entries) do
		if entry.sub then table.insert(subs, entry.text) end
	end
	equal(table.concat(subs, ", "), "Change, Move Down", "rule 1 has no Move Up")
	equal(Said(), "Close, Search, Section, Change, Back", "no Delete Rule on these rows")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	equal(ns.Rules("", "bottom")[2].when, "stance:2", "Move Down moves it down")
	equal(page.entries[page.at].sub, "down", "focus follows it, on Move Down again")
	equal(page.entries[page.at].rule, 2, "under rule 2")
	MOCK.Pad("PADDUP")
	equal(page.entries[page.at].sub, "up", "Up: Move Up")
	MOCK.Pad("PAD1")
	equal(ns.Rules("", "bottom")[1].when, "stance:2", "Move Up moves it back")
	equal(page.entries[page.at].sub, "change", "on rule 1 Move Up is gone: focus on Change")
	MOCK.Pad("PAD2")
	equal(page.open, nil, "B hides the rows")
	equal(page.entries[page.at].rule, 1, "focus back on the rule")
	equal(UI.CurrentPage(), page, "still on the rules")
	MOCK.Pad("PAD3")
	equal(#ns.Rules("", "bottom"), 2, "X deletes it")
	contains(page.result.text:GetText(), "Rule 1 went: In Stance 2", "and the panel says which went")
	-- + Add Rule: when (Mounted), then do (a spell).
	for _ = 1, 3 do MOCK.Pad("PADDDOWN") end
	equal(page.entries[page.at].add, true, "down to + Add Rule")
	MOCK.Pad("PAD1")
	local pick = UI.CurrentPage()
	equal(pick.stage, "when", "A: when first")
	for index, entry in ipairs(pick.list) do
		if entry.when == "mounted" then pick.at = index end
	end
	MOCK.Pad("PAD1")
	equal(pick.stage, "what", "then what")
	for index, entry in ipairs(pick.list) do
		if entry.action and entry.action.id == HAMSTRING then pick.at = index end
	end
	for _, size in ipairs(SIZES) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		for _, shown in ipairs({ pick, page }) do
			UI.ShowPage(shown)
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("%s at %dx%d: %s"):format(shown.tab, size[1], size[2], problem.text))
			end
		end
	end
	UI.ShowPage(pick)
	MOCK.Pad("PAD1")
	equal(UI.CurrentPage(), page, "chosen: back to the rules")
	local rules = ns.Rules("", "bottom")
	equal(rules[#rules].when, "mounted", "the new rule is last")
	equal(rules[#rules].action.id, HAMSTRING, "with its spell")
	-- Otherwise: the button's In Combat action, chosen on the real bar, then back here.
	for index, entry in ipairs(page.entries) do
		if entry.otherwise then page.at = index end
	end
	MOCK.Pad("PAD1")
	local quick = UI.QuickBind.State()
	check(quick and quick.choosing and quick.choosing.layer == "" and quick.choosing.spot == "bottom", "A on Otherwise: Choose Action for that button")
	MOCK.Pad("PAD2")
	check(not UI.QuickBind.IsOpen() and UI.window:IsShown() and UI.CurrentPage() == page, "B: back on the rules")
	MOCK.Pad("PAD2")
	equal(UI.CurrentPage(), UI.AllActionsPage, "B: back to Keybindings")
	ns.db.advanced = false
	MOCK.Pad("PAD4")
	UI.QuickBind.Leave()
	UI.QuickBind.Enter({ choose = { layer = "", spot = "bottom" } })
	MOCK.Pad("PADRSTICK")
	check(UI.QuickBind.State() and UI.QuickBind.State().choosing, "Simple view: R3 doesn't open rules")
	MOCK.Pad("PADFORWARD")
	check(not UI.QuickBind.IsOpen(), "Menu leaves Quick Bind from the flyout")
	GamepadMainActionBarFrame = nil
end
