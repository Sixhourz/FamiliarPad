-- The Replace notice in Choose Action (spec "Home, Your Buttons, All Actions, Reset", part E;
-- UI/Flyout.lua). Here:
--  1. on a button with an action, the first A on another binds nothing: the line under the grid
--     turns amber, old picture to new, "Replace <old> here?" (the title names the button); the prompt says Replace / Keep;
--  2. B keeps: the notice goes, the flyout stays, nothing changed; A twice replaces;
--  3. moving to another action clears it;
--  4. an action on another of the player's buttons: one A, and it stays there too (as the game lets a
--     spell sit in several slots); on FamiliarPad's default, the notice says where it leaves;
--  5. an empty button and an action on no button: one A;
--  6. each action in the grid wears a badge of where it sits;
--  7. the layout check at every size with the notice up and the longest names.

local LONG = "Seal of the Exceptionally Long Spell Name Crusader"

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spells[20271] = { "Judgement", 135959 }
	MOCK.spells[99999] = { LONG, 135961 }
	MOCK.spellbook = { { "General", 135000, { 20271, 20154, 99999 } } }
end

local SEAL, JUDGE = { kind = "spell", id = 20154 }, { kind = "spell", id = 20271 }

function Run(ns)
	local UI = ns.UI
	local Quick = UI.QuickBind
	ns.db.welcomed = true
	UI.Open("Keybindings", "Config") -- (the window made, for its sizes)
	UI.window:Hide()
	local function Slot(layer, spot)
		local bind = ns.GetBind(layer, spot)
		return bind and bind.combat and bind.combat.id
	end
	local fly
	local function Open(layer, spot)
		if Quick.IsOpen() then
			Quick.Leave(true)
		end
		check(Quick.Enter({ choose = { layer = layer, spot = spot } }), "Choose Action for " .. layer .. " " .. spot)
		fly = Quick.Frame().flyout
	end
	local function Pick(text)
		for tabIndex, tab in ipairs(fly.tabList) do
			for at, entry in ipairs(tab.entries) do
				if entry.text == text then
					fly.tabIndex, fly.at = tabIndex, at
					fly:Show()
					return entry
				end
			end
		end
		error("no " .. text)
	end
	local function Hints()
		local said = {}
		for _, hint in ipairs(fly.hints) do
			table.insert(said, hint[2])
		end
		return table.concat(said, ", ")
	end

	-- 1. A button with an action.
	ns.SetBind("LT", "left", "combat", SEAL)
	Open("LT", "left")
	Pick("Judgement")
	check(not fly.notice:IsShown(), "no notice before A")
	MOCK.Pad("PAD1")
	equal(Slot("LT", "left"), 20154, "the first A binds nothing")
	check(fly.notice:IsShown() and fly.frame:IsVisible(), "the amber line shows, the flyout stays")
	contains(fly.notice.ask:GetText(), "Replace Seal of Righteousness here?", "it asks to replace the old")
	check(not fly.notice.ask:GetText():find("|a[ ]*[%?%.,]") and not fly.notice.also:GetText():find("|a[ ]*[%?%.,]"), "no mark straight after a button's picture")
	contains(fly.heading:GetText(), "trigger-lt", "the title names the button, by its pictures")
	check(fly.notice.old:IsShown() and fly.notice.new:IsShown(), "old picture, then new")
	equal(fly.notice.also:GetText(), "", "Judgement is on no other button: no second line")
	equal(Hints(), "Replace, Keep, Move, Tab", "the prompt says Replace and Keep")
	-- 2. B keeps; A twice replaces.
	MOCK.Pad("PAD2")
	check(not fly.notice:IsShown(), "B: the notice goes")
	check(Quick.State() and Quick.State().choosing, "and the flyout stays")
	equal(Slot("LT", "left"), 20154, "nothing changed")
	MOCK.Pad("PAD1")
	check(fly.notice:IsShown(), "A: asks again")
	MOCK.Pad("PAD1")
	equal(Slot("LT", "left"), 20271, "A again: replaced")

	-- 3. Moving clears it.
	Open("LT", "left")
	Pick("Seal of Righteousness")
	MOCK.Pad("PAD1")
	check(fly.notice:IsShown(), "asks")
	MOCK.Pad("PADDRIGHT")
	check(not fly.notice:IsShown(), "D-pad Right: the notice goes")
	MOCK.Pad("PADDLEFT")
	check(not fly.notice:IsShown(), "and coming back doesn't bring it back")
	MOCK.Pad("PAD1")
	check(fly.notice:IsShown(), "A asks again")
	MOCK.Pad("PADRSHOULDER")
	check(not fly.notice:IsShown(), "changing which action (RB) clears it too")
	Quick.Leave(true)

	-- 4. An action on another of the player's buttons, put on an empty one: copied, not moved.
	ns.SetBind("LT", "left", "combat", SEAL)
	Open("RT", "down")
	Pick("Seal of Righteousness")
	contains(fly.where:GetText(), "It stays there too", "the line under the grid says it stays on the other")
	MOCK.Pad("PAD1")
	equal(Slot("RT", "down"), 20154, "one A: on the new button, no notice")
	equal(Slot("LT", "left"), 20154, "and still on the other")
	ns.SetBind("LT", "left", "combat", nil)
	-- FamiliarPad's default (Target Nearest Friend on LB) still gives it up: the notice says so.
	local FRIEND = { kind = "command", name = "TARGETNEARESTFRIEND" }
	check(ns.DefaultAction("", "lb") ~= nil, "set up: LB's default")
	Open("RT", "left")
	local friend = Pick(ns.ActionText(FRIEND))
	check(friend ~= nil, "Target Nearest Friend in the list")
	MOCK.Pad("PAD1")
	equal(ns.GetBind("RT", "left"), nil, "the first A moves nothing")
	check(fly.notice:IsShown(), "the notice shows")
	contains(fly.notice.ask:GetText(), "here?", "it asks to move it")
	check(not fly.notice.old:IsShown(), "no old picture: the button is empty")
	contains(fly.notice.also:GetText(), "comes off", "and says where it leaves")
	MOCK.Pad("PAD1")
	local put = ns.GetBind("RT", "left")
	check(put and put.combat and put.combat.name == "TARGETNEARESTFRIEND", "A again: on the new button")
	equal(ns.DefaultAction("", "lb"), nil, "and off the default")
	ns.SetBind("RT", "left", "combat", nil)

	-- 5. Empty button, action on no button: one A.
	Open("RT", "up")
	Pick("Judgement")
	equal(Slot("LT", "left"), nil, "set up: Judgement on no button")
	MOCK.Pad("PAD1")
	equal(Slot("RT", "up"), 20271, "one A binds")
	-- (The flyout closed: Choose Action for one button closes once it binds.)

	-- 6. The badges.
	Open("LB", "up")
	local seal = Pick("Seal of Righteousness")
	-- (Board ActionNames: where it sits is the line under its name.)
	local cell = fly.items:ItemAt(fly.at)
	contains(cell.line:GetText(), "trigger-rt", "Seal's line says where it sits: RT held")
	Pick(LONG)
	cell = fly.items:ItemAt(fly.at)
	equal(cell.line:GetText(), "", "an action on no button: an empty line")
	check(seal ~= nil, "set up")

	-- 7. Layout with the notice up and the longest names.
	ns.SetBind("LB", "up", "combat", { kind = "spell", id = 99999 })
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		Open("LB", "up")
		Pick("Seal of Righteousness")
		MOCK.Pad("PAD1")
		check(fly.notice:IsShown(), ("the notice at %dx%d"):format(size[1], size[2]))
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(Quick.Frame().host))) do
			check(false, ("Choose Action with the notice at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	Quick.Leave(true)
	check(JUDGE ~= nil, "done")
end
