-- The Interact Button: off to start, so X stays the game's; once on, X picks on the press with
-- the game's macro conditions: soft interact first (the game's), then the cases set, narrowest
-- first, then the game's again. Each talent group keeps its own cases. The page sets them.

local JUDGEMENT, EXORCISM, REDEMPTION = 20271, 879, 7328

local gameClicks = {}
local function GameFaceButton(name)
	local button = CreateFrame("Button", name, UIParent)
	button:SetScript("OnClick", function(_, _, down)
		table.insert(gameClicks, name .. (down and " down" or " up"))
	end)
	return button
end

function BeforeLoad()
	MOCK.spells[JUDGEMENT] = { "Judgement of Righteousness", 135959 }
	MOCK.spells[EXORCISM] = { "Exorcism", 135903 }
	MOCK.spells[REDEMPTION] = { "Redemption", 135955 }
	MOCK.spellbook = { { "Holy", 135920, { JUDGEMENT, EXORCISM, REDEMPTION } } }
	local right = { [5] = GameFaceButton("GameInteract"), [8] = GameFaceButton("GameJump") }
	GamepadMainActionBarFrame = CreateFrame("Frame", nil, UIParent)
	GamepadMainActionBarFrame.PageUnit = { actionBars = { topBar = {
		GetActionButtonByIndex = function(_, index) return right[index] end,
	} } }
end

local function PressX()
	MOCK.fired = {}
	wipe(gameClicks)
	MOCK.Triggers(false, false)
	MOCK.Press("PAD3")
	MOCK.Press("PAD3", true)
end

local function Target(hostile, dead)
	MOCK.units.target, MOCK.hostile.target, MOCK.dead.target = "Creature-0-1", hostile, dead
end

function Run(ns)
	-- (These are the game's own shoulders: Padline's Targeting off. On: tests/test_targeting.lua.)
	ns.SetOwnTargeting(false)
	equal(ns.Interact().on, false, "off to start")
	ns.SetInteractCase("enemy", { kind = "spell", id = JUDGEMENT })
	equal(MOCK.BindingOf("PAD3"), nil, "a case alone takes nothing: X is the game's until it's turned on")
	ns.SetInteractOn(true)
	check(MOCK.BindingOf("PAD3") ~= nil, "on, with a case: Padline takes X")
	equal(ns.Interact().cases.enemy.attack, true, "Start Attack Too is on to start")

	-- No target: the game's Interact, down on the press and up on the release (hold to loot all).
	PressX()
	equal(table.concat(gameClicks, ", "), "GameInteract down, GameInteract up", "nothing targeted: the game's Interact")
	local function Cast()
		for _, fired in ipairs(MOCK.fired) do
			if fired:find("/cast") then
				return fired
			end
		end
	end
	equal(Cast(), nil, "no spell")

	-- A living enemy targeted: the spell, auto attack first.
	Target(true, false)
	PressX()
	equal(MOCK.fired[1], "macro:/startattack [@target]\n/cast [@target] Judgement of Righteousness", "an enemy: the case's spell")
	equal(#gameClicks, 0, "and not the game's Attack")
	equal(ns.InteractPick().action.id, JUDGEMENT, "the bar's X shows the spell")

	-- Something under soft interact comes first, as in the game's own list.
	MOCK.units.softinteract = "Creature-0-2"
	PressX()
	equal(gameClicks[1], "GameInteract down", "a corpse in front of you: the game's Interact first")
	equal(Cast(), nil, "no spell then")
	equal(ns.InteractPick(), nil, "and the bar shows the game's Interact")
	MOCK.units.softinteract = nil

	-- A dead enemy is loot: the game's.
	Target(true, true)
	PressX()
	equal(gameClicks[1], "GameInteract down", "a dead enemy: the game's Interact")

	-- Narrowest first: Out of Combat before the general enemy case.
	ns.SetInteractCase("enemyidle", { kind = "spell", id = EXORCISM })
	Target(true, false)
	PressX()
	equal(MOCK.fired[1], "macro:/startattack [@target]\n/cast [@target] Exorcism", "out of a fight: the pulling case")
	MOCK.EnterCombat()
	PressX()
	equal(MOCK.fired[1], "macro:/startattack [@target]\n/cast [@target] Judgement of Righteousness", "in a fight: the enemy case")
	MOCK.LeaveCombat()

	-- Start Attack Too off: the spell alone.
	ns.SetInteractAttack("enemyidle", false)
	PressX()
	equal(MOCK.fired[1], "macro:/cast [@target] Exorcism", "Start Attack Too off: no auto attack")

	-- A dead friend.
	ns.SetInteractCase("deadfriend", { kind = "spell", id = REDEMPTION })
	Target(false, true)
	PressX()
	equal(MOCK.fired[1], "macro:/cast [@target] Redemption", "a dead friend: the rez")
	Target(false, false)
	PressX()
	equal(gameClicks[1], "GameInteract down", "a living friend with no case: the game's")

	-- An action of X's own wins: the Interact Button only stands in for the game's Interact.
	equal(ns.InteractCondition(), "[@softinteract,exists] g; [@target,harm,nodead,nocombat] enemyidle; "
		.. "[@target,harm,nodead] enemy; [@target,help,dead] deadfriend; g", "the checks, in order")
	check(ns.InteractHere("", "left"), "X's bare layer is the Interact Button's")
	equal(ns.InteractHere("LT", "left"), false, "other layers aren't")

	-- Each talent group keeps its own.
	MOCK.talentGroup = 2
	equal(ns.InteractActive(), false, "the other spec has none")
	MOCK.talentGroup = 1

	-- Off again: X is the game's.
	ns.SetInteractOn(false)
	equal(MOCK.BindingOf("PAD3"), nil, "off: X back to the game")
	ns.SetInteractOn(true)

	-- The page: Targeting › Interact Button.
	MOCK.units.target = nil
	ns.UI.Open("Targeting", "Interact Button")
	local page = ns.UI.CurrentPage()
	equal(page.tab, "Interact Button", "the page opens")
	equal(page.entries[1].value, "On", "first row: on")
	equal(page.entries[2].label, "Something in front of you", "the game's row first")
	equal(page.entries[#page.entries - 1].label, "Anything else", "and last")
	equal(page.entries[#page.entries].kind, "add", "then Add Case")
	-- X removes a case.
	local function RowOf(kind, key)
		for index, entry in ipairs(page.entries) do
			if entry.kind == kind and entry.key == key then
				return index
			end
		end
	end
	page.at = RowOf("case", "deadfriend")
	MOCK.Pad("PAD3")
	equal(ns.Interact().cases.deadfriend, nil, "X removes the case")
	-- Add Case: when, then what.
	page.at = #page.entries
	MOCK.Pad("PAD1")
	local pick = ns.UI.CurrentPage()
	equal(pick.stage, "when", "Add Case asks when first")
	equal(pick.list[1].when.key, "focus", "the free cases, in order")
	for _ = 1, 3 do MOCK.Pad("PADDDOWN") end
	local chosen = pick.list[pick.at].when.key
	MOCK.Pad("PAD1")
	equal(pick.stage, "what", "then what")
	MOCK.Pad("PAD1")
	equal(ns.UI.CurrentPage(), page, "choosing goes back to the list")
	equal(ns.Interact().cases[chosen].action.id, JUDGEMENT, "the case is set to the spell picked")
	-- B on what steps back to when.
	page.at = #page.entries
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD2")
	equal(pick.stage, "when", "B steps back")
	MOCK.Pad("PAD2")
	equal(ns.UI.CurrentPage(), page, "and B again leaves the picker")
	-- Y on the first row puts it back to Off.
	page.at = 1
	MOCK.Pad("PAD4")
	equal(ns.Interact().on, false, "Y: back to Off")
	GameInteract, GameJump, GamepadMainActionBarFrame = nil, nil, nil
end
