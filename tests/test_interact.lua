-- Interact (Core/Interact.lua, UI/Pages/Interact.lua): the game's own list, with one line the
-- player can change: a spell or an item where the game would Attack. Scope, promises and the
-- in-game done test are in the spec doc; the promises are at the top of Core/Interact.lua. Here:
--  1. until the Attack line is changed, X is the game's (Padline doesn't take the button);
--  2. an "enemy targeted" case of the old Interact Button carries over, the others don't;
--  3. out of a fight the press follows the game's list as Lua reads it: the pick where the game
--     would Attack (a targeted enemy, or one in front with none targeted), the game's own press
--     for every other line (something in reach first, loot, an NPC);
--  4. in a fight: the pick with a living enemy targeted; the game's whole press with a corpse
--     or an NPC in front; otherwise the game's Interact tapped and then the pick, in one macro;
--  5. Start Attack Too; a name too long for one macro falls back to the game's press;
--  6. X's own action wins; each talent group keeps its own; Reset To Default gives X back;
--  7. the page: the game's lines in order, A on the Attack line opens Choose Action from X on
--     the real bar with spells and items only, choosing moves nothing and comes back; Y resets;
--     a hunter sees the pet line; the layout holds at every screen size.

local JUDGEMENT, EXORCISM, REDEMPTION = 20271, 879, 7328

local gameClicks = {}
local function GameFaceButton(name)
	local button = CreateFrame("Button", name, UIParent)
	button:SetScript("OnClick", function(_, _, down)
		table.insert(gameClicks, name .. (down and " down" or " up"))
	end)
	return button
end

-- What the game's own questions answer here (the mock has none of them).
local reach, loot, talk, object = {}, {}, {}, {}

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	MOCK.class = "PALADIN"
	MOCK.spells[JUDGEMENT] = { "Judgement of Righteousness", 135959 }
	MOCK.spells[EXORCISM] = { "Exorcism", 135903 }
	MOCK.spells[REDEMPTION] = { "Redemption", 135955 }
	MOCK.spellbook = { { "Holy", 135920, { JUDGEMENT, EXORCISM, REDEMPTION } } }
	local right = { [5] = GameFaceButton("GameInteract"), [8] = GameFaceButton("GameJump") }
	GamepadMainActionBarFrame = CreateFrame("Frame", nil, UIParent)
	GamepadMainActionBarFrame.PageUnit = { actionBars = { topBar = {
		GetActionButtonByIndex = function(_, index) return right[index] end,
	} } }
	UnitIsInInteractRange = function(unit) return reach[unit] == true end
	UnitHasLootInteraction = function(unit) return loot[unit] == true end
	UnitIsInteractable = function(unit) return talk[unit] == true end
	UnitIsGameObject = function(unit) return object[unit] == true end
end

local function Target(hostile, dead)
	MOCK.units.target, MOCK.hostile.target, MOCK.dead.target = "Creature-0-1", hostile, dead
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	-- (These are the game's own shoulders: Padline's Targeting off. On: tests/test_targeting.lua.)
	ns.SetOwnTargeting(false)
	local function PressX()
		MOCK.fired = {}
		wipe(gameClicks)
		MOCK.Triggers(false, false)
		ns.InteractLook() -- (the mark, as the ticker and the events keep it)
		MOCK.Press("PAD3")
		MOCK.Press("PAD3", true)
	end
	local function Macro()
		for _, fired in ipairs(MOCK.fired) do
			if fired:find("^macro:") and (fired:find("/cast") or fired:find("/use")) then
				return fired
			end
		end
	end
	local function Clicks()
		return table.concat(gameClicks, ", ")
	end
	local PICK = "macro:/target [@target,harm,nodead][@mouseover,harm,nodead][@softenemy,harm,nodead]\n/startattack\n/cast Judgement of Righteousness"
	local AFTER = "macro:/click GameInteract LeftButton 1\n/click GameInteract LeftButton\n/cast [@target,harm,nodead] Judgement of Righteousness"

	-- 1. Fresh: nothing of Padline's on X.
	equal(ns.InteractActive(), false, "the Attack line is the game's to start")
	equal(MOCK.BindingOf("PAD3"), nil, "so X is the game's own button")
	equal(ns.InteractPick(), nil, "and the bar shows the game's picture")

	-- 2. The old Interact Button's shape: its enemy case is the pick, the rest is dropped.
	ns.char.interact[1] = { on = true, cases = {
		enemy = { action = { kind = "spell", id = EXORCISM }, attack = false },
		deadfriend = { action = { kind = "spell", id = REDEMPTION } } } }
	equal(ns.Interact().attack.id, EXORCISM, "the old enemy case carries over")
	equal(ns.Interact().swing, false, "with its Start Attack Too")
	equal(ns.Interact().cases, nil, "and the old cases are gone")
	ns.char.interact[1] = { on = false, cases = { enemy = { action = { kind = "spell", id = EXORCISM } } } }
	equal(ns.Interact().attack, nil, "an old page that was Off carries nothing")

	-- 3. Out of a fight.
	ns.SetInteractSpell({ kind = "spell", id = JUDGEMENT })
	check(MOCK.BindingOf("PAD3") ~= nil, "a pick: Padline takes X")
	equal(ns.Interact().swing, true, "Start Attack Too is on to start")
	PressX()
	equal(Clicks(), "GameInteract down, GameInteract up", "no target: the game's Interact, down and up (a hold loots all)")
	equal(Macro(), nil, "and no spell")
	equal(ns.GameInteractLine(), "notarget", "the game's line: no target")
	Target(true, false)
	PressX()
	equal(MOCK.fired[1], PICK, "an enemy targeted: the pick, the swing first")
	equal(#gameClicks, 0, "and not the game's Attack")
	equal(ns.InteractPick().action.id, JUDGEMENT, "the bar's X shows the pick")
	-- (A chest in reach comes first, as in the game's list: a world object, which no macro
	-- condition can see.)
	object.softinteract, reach.softinteract = true, true
	PressX()
	equal(Clicks(), "GameInteract down, GameInteract up", "a chest in reach: the game's own press")
	equal(Macro(), nil, "and nothing is cast")
	equal(ns.InteractPick(), nil, "the bar shows the game's picture then")
	equal(ns.GameInteractLine(), "soft", "the game's line: something in reach")
	reach.softinteract = false
	PressX()
	equal(MOCK.fired[1], PICK, "the chest out of reach: the pick again")
	object.softinteract, reach.softinteract = nil, nil
	-- (A dead enemy with loot, a vendor: the game's.)
	Target(true, true)
	loot.target = true
	PressX()
	equal(gameClicks[1], "GameInteract down", "a target with loot: the game's Loot")
	equal(Macro(), nil, "no spell at a corpse")
	loot.target = nil
	Target(false, false)
	talk.target = true
	PressX()
	equal(gameClicks[1], "GameInteract down", "a vendor targeted: the game's Interact")
	talk.target = nil
	-- (No enemy targeted, one in front of you: the pick; its macro targets it.)
	MOCK.units.target = nil
	MOCK.units.softenemy, MOCK.hostile.softenemy = "Creature-0-3", true
	equal(ns.GameInteractLine(), "front", "the game's line: an enemy in front")
	PressX()
	equal(MOCK.fired[1], PICK, "an enemy in front, none targeted: the pick")
	MOCK.units.softenemy, MOCK.hostile.softenemy = nil, nil

	-- 4. In a fight. (The mark is left alone there, and isn't read.)
	ns.InteractLook()
	MOCK.combat = true
	Target(true, false)
	local function PressInFight()
		MOCK.fired = {}
		wipe(gameClicks)
		MOCK.Press("PAD3")
		MOCK.Press("PAD3", true)
	end
	PressInFight()
	equal(MOCK.fired[1], PICK, "in a fight, an enemy targeted: the pick")
	equal(ns.InteractNext(), "s", "and the next press says so")
	MOCK.units.target = nil
	MOCK.units.softinteract = "Creature-0-2"
	PressInFight()
	equal(Clicks(), "GameInteract down, GameInteract up", "in a fight, a corpse in front, nothing targeted: the game's whole press")
	equal(Macro(), nil, "no spell then")
	MOCK.units.softinteract = nil
	PressInFight()
	equal(MOCK.fired[1], AFTER, "in a fight, nothing targeted: the game's Interact tapped, then the pick if an enemy is targeted by then")
	equal(Clicks(), "GameInteract down, GameInteract up", "the tap reaches the game's button first")
	equal(ns.InteractNext(), "c", "the next press: the game's, then the pick")
	MOCK.units.softenemy, MOCK.hostile.softenemy = "Creature-0-3", true
	equal(ns.InteractPick().action.id, JUDGEMENT, "an enemy in front: the bar shows the pick, since the press ends in it")
	MOCK.units.softenemy, MOCK.hostile.softenemy = nil, nil
	equal(ns.InteractPick(), nil, "nothing to attack: the game's picture")
	MOCK.combat = false

	-- 5. Start Attack Too off; a name too long for one macro.
	ns.SetInteractSwing(false)
	Target(true, false)
	PressX()
	equal(MOCK.fired[1], "macro:/target [@target,harm,nodead][@mouseover,harm,nodead][@softenemy,harm,nodead]\n/cast Judgement of Righteousness",
		"Start Attack Too off: only the cast")
	ns.SetInteractSwing(true)
	equal(ns.InteractAfterMacro(("G"):rep(110)), nil, "a game button's name too long for one macro: no such press")
	equal(ns.InteractCondition(false), "[combat,@target,harm,nodead] s; [combat,@softinteract,exists] g; [combat] g; m",
		"then that case is the game's own press")
	equal(ns.InteractCondition(true), "[combat,@target,harm,nodead] s; [combat,@softinteract,exists] g; [combat] c; m", "the checks, in order")
	ns.SetInteractSpell({ kind = "item", id = 5512 })
	contains(ns.InteractMacro(), "/use item:5512", "an item is used")
	ns.SetInteractSpell({ kind = "spell", id = JUDGEMENT })

	-- 6. X's own action wins; each talent group its own; Reset To Default.
	check(ns.InteractHere("", "left"), "X's bare layer is Interact's")
	equal(ns.InteractHere("LT", "left"), false, "other layers aren't")
	ns.SetBind("", "left", "combat", { kind = "spell", id = EXORCISM })
	equal(ns.InteractHere("", "left"), false, "an action of X's own wins")
	ns.SetBind("", "left", "combat", nil)
	MOCK.talentGroup = 2
	equal(ns.InteractActive(), false, "the other spec has no pick")
	MOCK.talentGroup = 1
	ns.ResetInteract()
	equal(MOCK.BindingOf("PAD3"), nil, "Reset To Default: X back to the game")
	equal(ns.Interact().attack, nil, "and Attack is the game's")

	-- 7. The page.
	MOCK.units.target = nil
	ns.SetBind("LT", "bottom", "combat", { kind = "spell", id = JUDGEMENT })
	UI.Open("Targeting", "Interact")
	local page = UI.CurrentPage()
	equal(page.tab, "Interact", "the page opens")
	local function RowOf(kind, key)
		for index, entry in ipairs(page.entries) do
			if entry.kind == kind and (key == nil or entry.key == key) then
				return index, entry
			end
		end
	end
	equal(page.entries[1].label, "1. In reach in front of you, with loot", "the game's first line first")
	equal(page.entries[1].tag, "THE GAME'S", "marked as the game's")
	equal(page.entries[#page.entries].label, "8. No target", "its last line last")
	local at, attack = RowOf("attack", "attack")
	equal(attack.value, "Attack", "the Attack line says Attack to start")
	equal(attack.tag, "YOURS TO CHANGE", "and is the one to change")
	equal(RowOf("swing"), nil, "no Start Attack Too until it is changed")
	-- (A on a line of the game's does nothing.)
	page.at = 1
	MOCK.Pad("PAD1")
	check(not UI.QuickBind.IsOpen(), "a line of the game's can't be changed")
	-- (A on the Attack line: Choose Action from X on the real bar.)
	page.at = at
	MOCK.Pad("PAD1")
	check(UI.QuickBind.IsOpen(), "A on the Attack line opens Choose Action on the bar")
	check(not UI.window:IsShown(), "the window steps aside")
	local state = UI.QuickBind.State()
	equal(state.choosing and state.choosing.spot, "left", "for X")
	local overlay = UI.QuickBind.Frame()
	local fly = overlay.flyout
	equal(fly.slot and fly.slot.said, "In Place of Attack", "the flyout picks for Attack's place")
	for _, tab in ipairs(fly.tabList) do
		for _, entry in ipairs(tab.entries) do
			check(ns.InteractActionOK(entry.action), "only spells and items: " .. tostring(entry.text))
		end
		check(tab.name ~= "Special actions" and tab.name ~= "Rings" and tab.name ~= "Macros", "no tab for " .. tab.name)
	end
	contains(overlay.title:GetText(), "Attack's place", "the banner says what is chosen")
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.QuickBind.PlaceFlyout()
		fly:Show()
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(overlay))) do
			check(false, ("the flyout for Attack at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	-- (LB / RB, X and R3 have nothing to do here.)
	MOCK.Pad("PADLSHOULDER")
	MOCK.Pad("PAD3")
	check(UI.QuickBind.IsOpen() and fly.which == "combat", "nothing to switch or unbind in this flyout")
	local picked
	for index, entry in ipairs(fly.list) do
		if entry.action.id == JUDGEMENT then
			picked = index
		end
	end
	fly.at = picked
	fly:Show()
	contains(fly.where:GetText(), "It stays there too", "the line under the grid: it stays on its own button")
	MOCK.Pad("PAD1")
	check(not UI.QuickBind.IsOpen(), "choosing closes it")
	equal(ns.Interact().attack and ns.Interact().attack.id, JUDGEMENT, "the pick is in Attack's place")
	local kept = ns.CombatAction("LT", "bottom")
	equal(kept and (kept.shows or kept).id, JUDGEMENT, "and still on its own button")
	equal(ns.GetBind("", "left"), nil, "X itself is bound to nothing")
	equal(UI.CurrentPage(), page, "the page is back")
	check(UI.window:IsShown(), "in the window")
	at, attack = RowOf("attack", "attack")
	equal(attack.value, "Judgement of Righteousness", "the Attack line shows the pick")
	local frontAt, front = RowOf("attack", "front")
	equal(front.value, "Judgement of Righteousness", "and so does the line that follows it")
	equal(front.tag, "FOLLOWS LINE 5", "which says which line it follows")
	equal(front.label, "6. No enemy targeted, one in front of you", "the numbers skip the setting row")
	local swingAt, swing = RowOf("swing")
	equal(swingAt, at + 1, "Start Attack Too sits under the Attack line")
	equal(swing.value, "On", "on to start")
	page.at = swingAt
	MOCK.Pad("PADDRIGHT")
	equal(ns.Interact().swing, false, "the D-pad switches Start Attack Too")
	MOCK.Pad("PAD4")
	equal(ns.Interact().swing, true, "Y puts it back to On")
	-- (B from the flyout changes nothing.)
	page.at = at
	MOCK.Pad("PAD1")
	check(UI.QuickBind.IsOpen(), "Change again")
	MOCK.Pad("PAD2")
	check(not UI.QuickBind.IsOpen(), "B leaves the flyout")
	equal(ns.Interact().attack.id, JUDGEMENT, "with the pick as it was")
	equal(UI.CurrentPage(), page, "back on the page")
	-- (The layout, with the longest name in the line.)
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		for index = 1, #page.entries do
			page.at = index
			page:Show()
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("Interact at %dx%d, line %d: %s"):format(size[1], size[2], index, problem.text))
			end
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	UI.FitToScreen()
	UI.ShowPage(page)
	-- (Y on the Attack line: Reset To Default.)
	page.at = RowOf("attack", "attack")
	MOCK.Pad("PAD4")
	equal(ns.Interact().attack, nil, "Y: Attack is back")
	equal(RowOf("swing"), nil, "and Start Attack Too is gone with it")
	equal(select(2, RowOf("attack", "front")).value, "Attack", "on the line that follows too")
	-- (A hunter or a warlock sees the pet's line on top.)
	MOCK.class = "HUNTER"
	page:Show()
	contains(page.entries[1].label, "pet's Move To", "a hunter: the pet's line first")
	equal(select(2, RowOf("attack", "front")).tag, "FOLLOWS LINE 6", "and the numbers move with it")
	MOCK.class = "PALADIN"

	GameInteract, GameJump, GamepadMainActionBarFrame = nil, nil, nil
	UnitIsInInteractRange, UnitHasLootInteraction, UnitIsInteractable, UnitIsGameObject = nil, nil, nil, nil
end
