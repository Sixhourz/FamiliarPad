-- Button rules: checked top to bottom at the press in the game's macro conditions; the first
-- true one runs, else the In Combat action; a rule about the focus casts on the focus; an Out of
-- Combat action still comes first out of a fight; with the Interact Button, what's in front of
-- you still comes first; the editor's R3 opens them in the Advanced view; A adds (when, then
-- do), X deletes, LT / RT move; a profile keeps them; the pages fit.

local HEROIC, REVENGE, INTERVENE, PUMMEL, HAMSTRING = 78, 6572, 3411, 6552, 1715
local SIZES = { { 1280, 800 }, { 1920, 1080 }, { 3440, 1440 } }
local gameClicks = {}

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
	check(MOCK.BindingOf("PAD1") ~= nil, "a button with rules is Padline's")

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

	-- With the Interact Button: what's in front of you first, then the rules, then its cases.
	ns.SetInteractOn(true)
	ns.SetInteractCase("enemy", { kind = "spell", id = HAMSTRING })
	ns.SetRules("", "left", { { when = "mounted", action = { kind = "spell", id = REVENGE } } })
	MOCK.conditions = { mounted = true }
	equal(Press("PAD3"), "macro:/cast Revenge", "X: the rule")
	MOCK.units.softinteract = "Creature-2"
	Press("PAD3")
	equal(gameClicks[1], "down", "something in front of you: the game's Interact first")
	MOCK.units.softinteract = nil
	MOCK.conditions = {}
	MOCK.units.target, MOCK.hostile.target = "Creature-3", true
	equal(Press("PAD3"), "macro:/startattack [@target]\n/cast [@target] Hamstring", "no rule true: the Interact Button's case")
	MOCK.units.target = nil
	ns.SetRules("", "left", nil)
	ns.SetInteractOn(false)

	-- A profile keeps the rules.
	local snapshot = ns.Snapshot()
	ns.SetRules("", "bottom", nil)
	ns.ApplyProfile(snapshot, "test")
	equal(#ns.Rules("", "bottom"), 3, "applying a profile brings the rules back")

	-- The screens: R3 in the editor (Advanced view) opens the rules.
	ns.db.welcomed = true
	ns.db.advanced = true
	UI.Open("Keybindings")
	UI.EditButton("", "bottom", UI.CurrentPage())
	local editor = UI.CurrentPage()
	MOCK.Pad("PADRSTICK")
	local page = UI.CurrentPage()
	equal(page.tab, "Rules", "R3: the button's rules")
	equal(page.lines[1].when:GetText(), "In Stance 2", "rule 1's when")
	equal(page.lines[1].action:GetText(), ns.ActionText({ kind = "spell", id = REVENGE }), "and what it does")
	equal(page.lines[4].when:GetText(), "Otherwise", "then Otherwise")
	equal(page.lines[4].action:GetText(), ns.ActionText({ kind = "spell", id = HEROIC }), "the In Combat action")
	MOCK.Pad("PADRTRIGGER")
	equal(ns.Rules("", "bottom")[2].when, "stance:2", "RT moves a rule down")
	MOCK.Pad("PADLTRIGGER")
	equal(ns.Rules("", "bottom")[1].when, "stance:2", "LT moves it back up")
	MOCK.Pad("PAD3")
	equal(#ns.Rules("", "bottom"), 2, "X deletes it")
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
	MOCK.Pad("PAD2")
	equal(UI.CurrentPage(), editor, "B: back to the editor")
	ns.db.advanced = false
	UI.ShowPage(editor)
	MOCK.Pad("PADRSTICK")
	equal(UI.CurrentPage(), editor, "Simple view: R3 doesn't open rules")
	GamepadMainActionBarFrame = nil
end
