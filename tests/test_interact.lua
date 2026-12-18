-- Interact (Core/Interact.lua, UI/Pages/Interact.lua): the game's own list, with one line the
-- player can change: a spell or an item where the game would Attack. Scope, promises and the
-- in-game done test are in the spec doc; the promises are at the top of Core/Interact.lua. Here:
--  1. until the Attack line is changed, X is the game's (FamiliarPad doesn't take the button);
--  2. an "enemy targeted" case of the old Interact Button carries over, the others don't;
--  3. out of a fight the press follows the game's list as Lua reads it: the pick where the game
--     would Attack (a targeted enemy, or one in front with none targeted), the game's own press
--     for every other line (something in reach first, loot, an NPC);
--  4. in a fight: the pick with a living enemy targeted; the game's whole press with a corpse
--     or an NPC in front; otherwise the game's Interact tapped and then the pick, in one macro;
--  5. Start Attack Too; a name too long for one macro falls back to the game's press;
--  6. X's own action wins; each talent group keeps its own; Reset To Default gives X back;
--  7. the page: On an Enemy and Start Attack Too as rows, the game's order as a read-only table
--     under them (14, muted); A on On an Enemy opens Choose Action from X on the real bar with
--     spells and items only, choosing moves nothing and comes back; Y resets; a hunter sees the
--     pet line; the layout holds at every screen size.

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

-- (Written for the Interact Prompt Off, as it was out of the box before 18 Dec: tests/test_prompt.lua
-- has it On.)
function AfterFiles(ns)
	ns.defaults.prompt.on = false
end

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
	-- (These are the game's own shoulders: FamiliarPad's Targeting off. On: tests/test_targeting.lua.)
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

	-- 1. Fresh: nothing of FamiliarPad's on X.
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
	check(MOCK.BindingOf("PAD3") ~= nil, "a pick: FamiliarPad takes X")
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
	check(ns.GameFaceOff("left"), "the spell gone, X stays empty: the game's Interact doesn't come back by itself (the author, 11 Dec)")
	ns.SetGameFaceOff("left", false) -- (its Binds row, or Reset To Default, gives it back)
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
	local function Table()
		local said = {}
		for _, line in ipairs(page.tableLines) do
			if line:IsShown() then
				table.insert(said, line.when:GetText() .. " = " .. line.does:GetText())
			end
		end
		return said
	end
	local function Hints()
		local said = {}
		for _, hint in ipairs(UI.OrderHints(UI.RowHints(page, page.rows[page.selected]))) do
			table.insert(said, hint[2])
		end
		return table.concat(said, ", ")
	end
	-- Two rows, yours, under Interact Prompt's switch (Off: its other rows hidden); the game's
	-- order a table under them (Variant A, 11 Dec).
	local enemy, swing = page.rows[10], page.rows[11]
	equal(page.rows[1].label, "Interact Prompt", "Interact Prompt's switch on top")
	-- (Rez Prompt under it, shown with the prompt Off too: Core/Rez.lua.)
	equal(page.rows[2].label, "Rez Prompt", "Rez Prompt's switch under it")
	check(page.rows[2].frame:IsShown(), "shown while the prompt is Off: it works alone")
	-- (Player Options Prompt under that, shown with the prompt Off too: Core/PlayerOptions.lua.)
	equal(page.rows[3].label, "Player Options Prompt", "Player Options Prompt's switch under it")
	check(page.rows[3].frame:IsShown(), "shown while the prompt is Off: it works alone too")
	-- (New Spell Prompt under that, new spells and new ranks, shown with the prompt Off too: Core/NewRank.lua.)
	equal(page.rows[4].label, "New Spell Prompt", "New Spell Prompt's row under it")
	equal(page.rows[4].get(), "both", "Spells and Ranks to start")
	page.rows[4].set("ranks")
	check(ns.NewRankOn() and not ns.NewSpellOn(), "New Ranks Only: new spells not asked")
	page.rows[4].set("off")
	check(not ns.NewRankOn() and not ns.NewSpellOn(), "Off: neither")
	page.rows[4].set("both")
	check(page.rows[4].frame:IsShown(), "shown while the prompt is Off: it works alone as well")
	for index = 5, 9 do
		check(not page.rows[index].frame:IsShown(), "its other rows hidden while it is Off: " .. page.rows[index].label)
	end
	page.selected = 9
	page:Show()
	equal(enemy.label, "On an Enemy", "the first row: On an Enemy")
	equal(enemy.frame.value:GetText(), "Attack", "Attack to start")
	check(not swing.frame:IsShown(), "no Start Attack Too until something is picked")
	local lines = Table()
	equal(#lines, 7, "the game's order: seven lines")
	equal(lines[1], "1. In reach in front of you, with loot = Loot", "the game's first line first")
	equal(lines[5], "5. Target is an enemy = On an Enemy: Attack", "line 5 names On an Enemy")
	equal(lines[6], "6. No enemy targeted, one in front of you = Targets it, then On an Enemy", "line 6 follows it")
	equal(lines[7], "7. Anything else = The game's message", "the rest is the game's message")
	equal(page.tableLines[1].when.font, "GameFontHighlightSmall", "the table's text is 14 (GameFontHighlightSmall)")
	local muted = { page.tableLines[1].when:GetTextColor() }
	equal(muted[1], UI.COLOR.muted[1], "and muted")
	equal(Hints(), "Close, Search, Section, Tab, Live Preview, Reset To Default, Choose, Back", "the prompt line on On an Enemy")
	-- (Focus never leaves the rows: Down wraps to Interact Prompt, Up comes back.)
	MOCK.Pad("PADDDOWN")
	equal(page.selected, 1, "the table can't be picked: Down wraps to the top row")
	MOCK.Pad("PADDUP")
	equal(page.selected, 10, "Up: On an Enemy again")
	-- (A on On an Enemy: Choose Action from X on the real bar.)
	MOCK.Pad("PAD1")
	check(UI.QuickBind.IsOpen(), "A on On an Enemy opens Choose Action on the bar")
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
	equal(enemy.frame.value:GetText(), "Judgement of Righteousness", "On an Enemy shows the pick")
	check(enemy.frame.icon:IsShown(), "with its picture")
	equal(Table()[5], "5. Target is an enemy = On an Enemy: Judgement of Righteousness", "and line 5 names it")
	check(swing.frame:IsShown(), "Start Attack Too shows under it")
	equal(swing.frame.value:GetText(), "On", "on to start")
	MOCK.Pad("PADDDOWN")
	equal(page.selected, 11, "Down: Start Attack Too")
	MOCK.Pad("PADDRIGHT")
	equal(ns.Interact().swing, false, "the D-pad switches Start Attack Too")
	MOCK.Pad("PAD4")
	equal(ns.Interact().swing, true, "Y puts it back to On")
	-- (B from the flyout changes nothing.)
	MOCK.Pad("PADDUP")
	MOCK.Pad("PAD1")
	check(UI.QuickBind.IsOpen(), "Choose again")
	MOCK.Pad("PAD2")
	check(not UI.QuickBind.IsOpen(), "B leaves the flyout")
	equal(ns.Interact().attack.id, JUDGEMENT, "with the pick as it was")
	equal(UI.CurrentPage(), page, "back on the page")
	-- (The layout, with the longest name in the row, each row picked.)
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		for _, index in ipairs({ 1, 2, 9, 10 }) do
			page.selected = index
			page:Show()
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("Interact at %dx%d, row %d: %s"):format(size[1], size[2], index, problem.text))
			end
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	UI.FitToScreen()
	UI.ShowPage(page)
	-- (Y on On an Enemy: Reset To Default.)
	page.selected = 9
	page:Show()
	MOCK.Pad("PAD4")
	equal(ns.Interact().attack, nil, "Y: Attack is back")
	check(not swing.frame:IsShown(), "and Start Attack Too is gone with it")
	equal(Table()[5], "5. Target is an enemy = On an Enemy: Attack", "line 5 says Attack again")
	-- (A hunter or a warlock sees the pet's line on top.)
	MOCK.class = "HUNTER"
	page:Show()
	contains(Table()[1], "pet's Move To", "a hunter: the pet's line first")
	contains(Table()[6], "6. Target is an enemy", "and the numbers move with it")
	MOCK.class = "PALADIN"

	GameInteract, GameJump, GamepadMainActionBarFrame = nil, nil, nil
	UnitIsInInteractRange, UnitHasLootInteraction, UnitIsInteractable, UnitIsGameObject = nil, nil, nil, nil
end
