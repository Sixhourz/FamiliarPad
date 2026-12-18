-- Interact Prompt (Core/Interact.lua, Core/Press.lua, UI/InteractPrompt.lua, UI/Pages/Interact.lua):
-- Interact off its slot; the button of the player's choice keeps its own action and is the game's
-- Interact only while something to use is in reach, and a plate shows for that time. Spec doc
-- "Interact Prompt" (promises 1 to 10, the When it shows table, the done test); board InteractPrompt.
-- Here, the When it shows table row by row (the press and the plate together), then:
--   Off changes nothing; On takes the button and moves an Attack line pick onto it once;
--   the plate shows iff the next press is the game's Interact; its words; it hides while the
--   window or a ring is open; a Hold stays the button's own; a fight binds nothing;
--   the page's rows; the plate's layout at three sizes with the longest name; Edit Mode's piece.

local JUDGEMENT, HOLY_LIGHT = 20271, 635
local LONGEST = "Archmage Antonidas's Most Trusted Apprentice"

local gameClicks = {}
local function GameFaceButton(name)
	local button = CreateFrame("Button", name, UIParent)
	button:SetScript("OnClick", function(_, _, down)
		table.insert(gameClicks, name .. (down and " down" or " up"))
	end)
	return button
end

local reach, loot, talk, object = {}, {}, {}, {}

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	MOCK.class = "PALADIN"
	MOCK.spells[JUDGEMENT] = { "Judgement of Righteousness", 135959 }
	MOCK.spells[HOLY_LIGHT] = { "Holy Light", 135920 }
	MOCK.spellbook = { { "Holy", 135920, { JUDGEMENT, HOLY_LIGHT } } }
	local right = { [5] = GameFaceButton("GameInteract"), [8] = GameFaceButton("GameJump") }
	GamepadMainActionBarFrame = CreateFrame("Frame", nil, UIParent)
	GamepadMainActionBarFrame.PageUnit = { actionBars = { topBar = {
		GetActionButtonByIndex = function(_, index) return right[index] end,
	} } }
	UnitIsInInteractRange = function(unit) return reach[unit] == true end
	UnitHasLootInteraction = function(unit) return loot[unit] == true end
	UnitIsInteractable = function(unit) return talk[unit] == true end
	UnitIsGameObject = function(unit) return object[unit] == true end
	C_Spell.IsSpellHarmful = function(id) return id == JUDGEMENT end
end

local function Clear()
	MOCK.units.target, MOCK.units.softinteract, MOCK.units.softenemy = nil, nil, nil
	MOCK.hostile.target, MOCK.dead.target, MOCK.hostile.softinteract, MOCK.dead.softinteract = nil, nil, nil, nil
	MOCK.unitNames.target, MOCK.unitNames.softinteract = nil, nil
	for _, list in ipairs({ reach, loot, talk, object }) do
		wipe(list)
	end
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	ns.SetOwnTargeting(false)
	local plate = UI.InteractPrompt
	local function Press(key, fight)
		MOCK.fired = {}
		wipe(gameClicks)
		MOCK.Triggers(false, false)
		if not fight then
			ns.PromptLook() -- (the mark, as the ticker and the events keep it)
		end
		MOCK.Press(key)
		MOCK.Press(key, true)
	end
	local function Clicks()
		return table.concat(gameClicks, ", ")
	end
	local function Spell()
		for _, fired in ipairs(MOCK.fired) do
			if fired:find("^spell:") or (fired:find("^macro:") and (fired:find("/cast") or fired:find("/use"))) then
				return fired
			end
		end
	end
	local INTERACT = "GameInteract down, GameInteract up"

	-- 0. On out of the box (the author, 18 Dec); with nothing of its own on the button, the press is
	-- the game's Interact whatever is near, as before.
	equal(ns.PromptOn(), true, "Interact Prompt is On out of the box")
	equal(ns.db.prompt.spot, "left", "on the button the game has Interact on")
	Clear()
	MOCK.units.softenemy, MOCK.hostile.softenemy = "Creature-0-4", true
	Press("PAD3")
	equal(Clicks(), INTERACT, "nothing of its own there: an enemy in front is still the game's Interact")
	Clear()
	ns.SetPrompt(false)

	-- 1. Off: nothing changes (promise 1).
	equal(ns.PromptOn(), false, "Interact Prompt is Off")
	equal(MOCK.BindingOf("PAD3"), nil, "the game's Interact button is the game's")
	equal(ns.PromptNext(), nil, "and there is no prompt press")
	equal(plate.Now(), nil, "and no plate")

	-- 2. On, the button the game has Interact on, an Attack line pick there already: it moves onto it.
	ns.SetInteractSpell({ kind = "spell", id = JUDGEMENT })
	equal(ns.db.prompt.spot, "left", "the button starts on the one the game has Interact on")
	ns.SetPrompt(true)
	local own = ns.GetBind("", "left")
	equal(own and own.combat and own.combat.id, JUDGEMENT, "the Attack line pick moved onto the button")
	equal(ns.Interact().attack, nil, "and left the Attack line")
	equal(ns.InteractActive(), false, "the Attack line is not used while the prompt is On")
	check(MOCK.BindingOf("PAD3") ~= nil, "FamiliarPad takes the button")

	-- 3. The When it shows table, out of a fight.
	Clear()
	Press("PAD3")
	equal(Spell(), "spell:" .. JUDGEMENT, "nothing near: the button's own action")
	equal(Clicks(), "", "and not the game's Interact")
	equal(plate.Now(), nil, "no plate")

	MOCK.units.softinteract, MOCK.unitNames.softinteract = "Creature-0-9", "Tithris"
	reach.softinteract = true
	Press("PAD3")
	equal(Clicks(), INTERACT, "an NPC in reach: the game's Interact, down and up (a hold loots all)")
	equal(Spell(), nil, "nothing cast")
	local now = plate.Now()
	equal(now and now.label, "Interact", "the plate says Interact")
	equal(now and now.name, "Tithris", "with the name")
	contains(plate.Why(), "says", "/fpad check says why the plate shows: what it says")
	contains(plate.Why(), "ticker on", "and that its ticker runs")

	reach.softinteract = false
	Press("PAD3")
	equal(Spell(), "spell:" .. JUDGEMENT, "the NPC out of reach: own action")
	equal(plate.Now(), nil, "and no plate")
	Clear()

	-- A mailbox or ore: a world object, which no macro condition sees; Lua marks it.
	object.softinteract, reach.softinteract = true, true
	MOCK.unitNames.softinteract = "Copper Vein"
	Press("PAD3")
	equal(Clicks(), INTERACT, "ore in reach: the game's press")
	equal(plate.Now().name, "Copper Vein", "the plate names it")
	Clear()

	-- A corpse with loot.
	MOCK.units.softinteract, MOCK.hostile.softinteract, MOCK.dead.softinteract = "Creature-0-4", true, true
	MOCK.unitNames.softinteract = "Defias Bandit"
	reach.softinteract, loot.softinteract = true, true
	Press("PAD3")
	equal(Clicks(), INTERACT, "a corpse with loot: the game's press")
	equal(plate.Now().label, "Loot", "the plate says Loot")
	-- The same corpse with a living enemy targeted: the press goes to the enemy, and the plate says why
	-- it can't loot (the author, 12 Dec 5:22 PM CT).
	MOCK.units.target, MOCK.hostile.target = "Creature-0-6", true
	Press("PAD3")
	equal(Spell(), "spell:" .. JUDGEMENT, "an enemy targeted at a corpse with loot: own action")
	local hint = plate.Now()
	check(hint and hint.blocked, "the plate shows a hint")
	equal(hint and hint.label, "Clear Target to Loot", "short: Clear Target to Loot")
	equal(hint and hint.name, "Defias Bandit", "naming the corpse")
	equal(plate.Line(hint), "{right} Clear Target to Loot: |cffffd100Defias Bandit|r", "on the game's Back, which clears the target")
	plate.Update()
	local frameNow = plate.Frame()
	check(frameNow.badge:IsShown() and frameNow.badge.desaturated, "the loot picture, greyed")
	local r = frameNow.text:GetTextColor()
	check(r < 0.7, "the words in the window's muted grey")
	-- The target cleared: no snap (the author, 12 Dec 6:03 PM CT): the hint fades out over Fade Out while
	-- Loot fades in over Fade In, and the plate's width follows.
	frameNow:SetAlpha(1)
	frameNow:Show()
	local wide = frameNow:GetWidth()
	MOCK.units.target, MOCK.hostile.target = nil, nil
	plate.Update()
	equal(plate.Now().label, "Loot", "the target cleared: Loot again")
	r = frameNow.text:GetTextColor()
	check(r > 0.85, "in the plate's own white again")
	check(plate.Swapping(), "the words change by a fade, not a snap")
	check(frameNow.oldText:IsShown() and frameNow.oldText:GetText():find("Clear Target", 1, true), "the hint stays on, fading out")
	equal(frameNow.text:GetAlpha(), 0, "Loot starts unseen")
	equal(math.floor(frameNow:GetWidth() + 0.5), math.floor(wide + 0.5), "the plate keeps its width at first")
	plate.Tick(0.1) -- (Fade In 0.2, Fade Out 0.3)
	near(frameNow.text:GetAlpha(), 0.5, 0.01, "half way in at 0.1 s")
	near(frameNow.oldText:GetAlpha(), 2 / 3, 0.01, "a third of the way out")
	check(frameNow:GetWidth() < wide, "the plate narrows toward the shorter words")
	plate.Tick(0.25)
	check(not plate.Swapping() and not frameNow.oldText:IsShown(), "done after Fade Out")
	equal(frameNow.text:GetAlpha(), 1, "Loot in full")
	-- And back: an enemy targeted again fades the hint in the same way.
	MOCK.units.target, MOCK.hostile.target = "Creature-0-6", true
	plate.Update()
	check(plate.Swapping() and frameNow.oldText:GetText():find("Loot", 1, true), "Loot fades out as the hint fades in")
	plate.Tick(0.4)
	check(not plate.Swapping(), "and settles")
	MOCK.units.target, MOCK.hostile.target = nil, nil
	plate.Update()
	plate.Tick(0.4)
	Clear()

	-- A target NPC: only in interact range (the game's list asks none there; my call, spec).
	MOCK.units.target, MOCK.unitNames.target = "Creature-0-5", "Innkeeper Farley"
	talk.target = true
	Press("PAD3")
	equal(Spell(), "spell:" .. JUDGEMENT, "an NPC targeted, out of reach: own action")
	equal(plate.Now(), nil, "no plate")
	reach.target = true
	Press("PAD3")
	equal(Clicks(), INTERACT, "in reach: the game's Interact")
	equal(plate.Now().name, "Innkeeper Farley", "the plate names the target")
	Clear()

	-- A living enemy targeted wins, even standing at an NPC (promise 4).
	MOCK.units.softinteract, MOCK.unitNames.softinteract = "Creature-0-9", "Tithris"
	reach.softinteract = true
	MOCK.units.target, MOCK.hostile.target = "Creature-0-6", true
	Press("PAD3")
	equal(Spell(), "spell:" .. JUDGEMENT, "a living enemy targeted at an NPC: own action")
	equal(plate.Now(), nil, "no plate")
	Clear()

	-- An enemy in front, nothing targeted: never the prompt (promise 5).
	MOCK.units.softenemy, MOCK.hostile.softenemy = "Creature-0-7", true
	Press("PAD3")
	equal(Spell(), "spell:" .. JUDGEMENT, "an enemy in front: own action")
	equal(plate.Now(), nil, "no plate")
	Clear()

	-- 4. In a fight: the macro options decide; nothing is bound (promise 6).
	ns.PromptLook()
	MOCK.EnterCombat()
	local before = MOCK.BindingOf("PAD3")
	MOCK.units.target, MOCK.hostile.target = "Creature-0-6", true
	MOCK.units.softinteract, MOCK.dead.softinteract, MOCK.hostile.softinteract = "Creature-0-4", true, true
	Press("PAD3", true)
	equal(Spell(), "spell:" .. JUDGEMENT, "in a fight, a living enemy targeted: own action")
	equal(plate.Now(), nil, "no plate")
	MOCK.units.target, MOCK.hostile.target = nil, nil
	reach.softinteract, loot.softinteract = true, true
	MOCK.unitNames.softinteract = "Defias Bandit"
	Press("PAD3", true)
	equal(Clicks(), INTERACT, "in a fight, a corpse in front, nothing targeted: the game's press")
	equal(plate.Now().label, "Loot", "the plate says Loot")
	MOCK.units.softinteract, MOCK.dead.softinteract, MOCK.hostile.softinteract = "Creature-0-9", nil, nil
	MOCK.unitNames.softinteract = "Tithris"
	loot.softinteract = nil
	Press("PAD3", true)
	equal(Clicks(), INTERACT, "in a fight, a friendly NPC in front: the game's press")
	equal(plate.Now().label, "Interact", "the plate says Interact")
	Clear()
	-- (Nothing a macro can see: the game's tap, then the own harmful spell at a living enemy.)
	Press("PAD3", true)
	equal(Spell(), "macro:/click GameInteract LeftButton 1\n/click GameInteract LeftButton\n/cast [@target,harm,nodead] Judgement of Righteousness",
		"in a fight, nothing seen: the game's tap, then the spell only at a living enemy")
	equal(plate.Now(), nil, "no plate with nothing in reach")
	object.softinteract, reach.softinteract = true, true
	MOCK.unitNames.softinteract = "Copper Vein"
	equal(plate.Now() and plate.Now().name, "Copper Vein", "an object Lua can read in a fight: the plate shows")
	Clear()
	equal(MOCK.BindingOf("PAD3"), before, "nothing was bound in the fight")
	MOCK.LeaveCombat()

	-- 5. A helpful spell on the button: in a fight with nothing seen, the press is the spell alone.
	ns.SetBind("", "left", "combat", { kind = "spell", id = HOLY_LIGHT })
	MOCK.EnterCombat()
	Press("PAD3", true)
	equal(Spell(), "spell:" .. HOLY_LIGHT, "a helpful spell: no game tap first")
	MOCK.LeaveCombat()
	ns.SetBind("", "left", "combat", { kind = "spell", id = JUDGEMENT })

	-- 6. A Hold stays the button's own; its tap still follows the prompt.
	ns.SetBind("", "left", "hold", { kind = "spell", id = HOLY_LIGHT })
	MOCK.units.softinteract, MOCK.unitNames.softinteract = "Creature-0-9", "Tithris"
	reach.softinteract = true
	ns.PromptLook()
	MOCK.fired = {}
	wipe(gameClicks)
	MOCK.Press("PAD3")
	for _ = 1, 4 do
		MOCK.UpdateDrivers()
	end
	MOCK.Press("PAD3", true)
	equal(Spell(), "spell:" .. HOLY_LIGHT, "held: the button's own Hold")
	Press("PAD3")
	equal(Clicks(), INTERACT, "tapped at the NPC: the game's Interact")
	ns.SetBind("", "left", "hold", nil)
	Clear()

	-- 7. Another button: Jump stays Jump until something is in reach.
	ns.SetPromptSpot("bottom")
	equal(MOCK.BindingOf("PAD3") ~= nil, true, "the Interact button keeps its own action (the spell)")
	Press("PAD1")
	equal(Clicks(), "GameJump down, GameJump up", "the prompt on the bottom button: Jump with nothing near")
	MOCK.units.softinteract, MOCK.unitNames.softinteract = "Creature-0-9", "Tithris"
	reach.softinteract = true
	Press("PAD1")
	equal(Clicks(), INTERACT, "and the game's Interact at the NPC")
	Clear()
	ns.SetPromptSpot("left")

	-- 8. The bar's slot never changes for it (promise 7).
	MOCK.units.softinteract, MOCK.unitNames.softinteract = "Creature-0-9", "Tithris"
	reach.softinteract = true
	ns.PromptLook()
	equal(ns.InteractPick(), nil, "the Attack line's picture swap is not used")
	equal(ns.InteractHere("", "left"), false, "nor its press")
	Clear()

	-- 9. Off again: the button is its own action, no prompt press.
	ns.SetPrompt(false)
	equal(ns.PromptNext(), nil, "Off: no prompt press")
	MOCK.units.softinteract, reach.softinteract = "Creature-0-9", true
	Press("PAD3")
	equal(Spell(), "spell:" .. JUDGEMENT, "Off: the button is its own action at the NPC")
	Clear()


	-- 10. The plate's look and fade: one line, the button drawn, never spelled (promise 9).
	ns.SetPrompt(true)
	MOCK.units.softinteract, MOCK.unitNames.softinteract = "Creature-0-9", "Tithris"
	reach.softinteract = true
	plate.Update()
	local frame = plate.Frame()
	check(frame:IsShown(), "something in reach: the plate shows")
	equal(frame.text.raw, "{left} Interact: |cffffd100Tithris|r", "the button's picture, Interact, the name in the game's yellow")
	equal(frame:GetAlpha(), 0, "it starts clear")
	plate.Tick(0.1)
	check(math.abs(frame:GetAlpha() - 0.5) < 0.01, "half way after 0.1 s (Fade In 0.2 s)")
	plate.Tick(0.2)
	equal(frame:GetAlpha(), 1, "full after 0.2 s")
	ns.db.prompt.name = false
	plate.Update()
	equal(frame.text.raw, "{left} Interact", "Show Name Off: the label alone")
	ns.db.prompt.name = true
	-- The badge: what the thing is, at the plate's right end, as the game's Interact button draws it.
	plate.Update()
	local badge = frame.badge
	check(badge:IsShown(), "the badge shows")
	equal(badge.texture, "Interface\\Cursor\\Interact", "no picture from the game (an NPC that only talks): the cog, the game's own fallback")
	equal(plate.badgeFrom, "cog", "(and it says so)")
	SetUnitCursorTexture = function(texture, unit)
		texture:SetTexture("cursor of " .. unit)
		return true
	end
	plate.Update()
	equal(badge.texture, "cursor of softinteract", "a vendor: the game's own picture of what the thing is, for the unit the press uses")
	equal(plate.badgeFrom, "game", "(and it says so)")
	MOCK.Flush()
	MOCK.ResolveLayout()
	check(badge:GetLeft() >= frame.text:GetRight() and badge:GetRight() <= frame:GetRight(), "at the right end, after the name")
	plate.Tick(1) -- (a change of words fades over Fade In / Fade Out first)
	local wide = frame:GetWidth()
	ns.db.prompt.badge = false
	plate.Update()
	check(not badge:IsShown(), "Show Badge Off: no badge")
	near(frame:GetWidth(), wide - 32, 1, "and the plate is narrower by it")
	ns.db.prompt.badge = true
	ns.db.prompt.name = false
	plate.Update()
	MOCK.Flush()
	MOCK.ResolveLayout()
	check(badge:IsShown() and badge:GetLeft() >= frame.text:GetRight(), "no name: the badge follows the word")
	ns.db.prompt.name = true
	loot.softinteract = true
	plate.Update()
	equal(badge.texture, "Interface\\Cursor\\LootAll", "a corpse with loot: the loot cursor")
	loot.softinteract = nil
	SetUnitCursorTexture = nil
	plate.Update()
	Clear()
	plate.Update()
	plate.Tick(0.2)
	equal(frame:GetAlpha(), 1, "gone: it stays 0.25 s first, so walking past doesn't flicker")
	plate.Tick(0.1)
	plate.Tick(0.15)
	check(frame:GetAlpha() < 1 and frame:GetAlpha() > 0, "then fades")
	plate.Tick(0.3)
	check(not frame:IsShown(), "and is gone after Fade Out 0.3 s")

	-- Hidden while FamiliarPad's window is open (promise 10), and in a ring.
	MOCK.units.softinteract, MOCK.unitNames.softinteract = "Creature-0-9", "Tithris"
	reach.softinteract = true
	UI.Open("Targeting", "Interact")
	equal(plate.Now(), nil, "the window open: no plate")
	UI.window:Hide()
	check(plate.Now() ~= nil, "closed: the plate again")
	Clear()

	-- The recorder: a line when the plate shows and when it goes, with unit or object and fight.
	local function LastPrompt()
		local found
		for _, line in ipairs(ns.db.debug.lines) do
			if type(line) == "string" and line:find("prompt ", 1, true) and line:find("fight", 1, true) then
				found = line
			end
		end
		return found
	end
	ns.db.debug.on = true
	MOCK.units.softinteract, MOCK.unitNames.softinteract = "Creature-0-9", "Tithris"
	reach.softinteract = true
	plate.Update()
	local said = LastPrompt()
	check(said and said:find("shows: Interact: Tithris · unit softinteract · badge cog · fight n", 1, true), "the log: what shows, a unit, the badge, no fight")
	Clear()
	plate.Update()
	said = LastPrompt()
	check(said and said:find("prompt gone · fight n", 1, true), "and when it goes")
	ns.db.debug.on = false

	-- The layout at three sizes with the longest name (promise 10).
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		plate.Sample(LONGEST)
		plate.Place()
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
			check(false, ("the plate at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen({ frame }))) do
			check(false, ("the plate at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		check(frame:GetWidth() > 400, "it grows to fit the longest name")
	end
	MOCK.uiParentSize = { 1920, 1080 }
	check(frame.badge:IsShown(), "(the layout checked with the badge)")
	plate.Preview(false)
	check(not frame:IsShown(), "the sample gone")
	check(not frame.badge:IsVisible(), "and the badge with it: never without the plate")

	-- 11. The page: the switch on top; On shows Button, Show Name (Fade In / Out under Advanced).
	ns.SetPrompt(false)
	UI.Open("Targeting", "Interact")
	local page = UI.CurrentPage()
	local function Row(label)
		for _, row in ipairs(page.rows) do
			if row.label == label then
				return row
			end
		end
	end
	equal(page.rows[1].label, "Interact Prompt", "the switch is the first row")
	equal(page.rows[1].frame.value:GetText(), "Off", "Off to start")
	check(not Row("Button").frame:IsShown(), "Off: no Button row")
	check(Row("On an Enemy").frame:IsShown(), "and On an Enemy as built")
	UI.Select(page, 1)
	MOCK.Pad("PADDRIGHT")
	equal(ns.PromptOn(), true, "the D-pad turns it On")
	page:Show()
	check(Row("Button").frame:IsShown() and Row("Show Name").frame:IsShown(), "Button and Show Name show")
	check(not Row("On an Enemy").frame:IsShown() and not Row("Start Attack Too").frame:IsShown(), "the Attack line rows hide")
	check(not Row("Fade In").frame:IsShown(), "Fade In is Advanced")
	contains(page.tableTitle:GetText(), "Is Interact", "the table: when the button is Interact")
	equal(page.tableLines[3].does:GetText(), "Its own action", "a living enemy targeted: its own action")
	ns.db.advanced = true
	page:Show()
	check(Row("Fade In").frame:IsShown() and Row("Fade Out").frame:IsShown(), "Advanced: Fade In and Fade Out")
	equal(Row("Button").frame.value:GetText() ~= nil, true, "the Button row has a value")
	-- (The layout at every size, each row picked, with the longest name in the preview box.)
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		for index = 1, 5 do
			page.selected = index
			page:Show()
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("Interact, prompt On, at %dx%d, row %d: %s"):format(size[1], size[2], index, problem.text))
			end
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	UI.FitToScreen()
	UI.ShowPage(page)
	-- (Live Preview: R3 docks the window; the plate shows on the screen with a sample, marked Live.)
	page.selected = 1
	page:Show()
	MOCK.Pad("PADRSTICK")
	local view = UI.CurrentPage()
	check(view.docking, "R3: the live view")
	check(frame:IsShown() and frame:GetAlpha() == 1, "the plate shows on the screen")
	equal(UI.Live.MarkFrame() and UI.Live.MarkFrame().target, frame, "marked Live")
	equal(view.rows[1].label, "Interact Prompt", "the live view has the prompt's rows")
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(view)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Interact's live view at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	UI.FitToScreen()
	UI.ShowPage(view)
	-- Each row shows its own change on the plate (the author, 12 Dec: "live preview doesn't really show
	-- what happens when I change a setting for Interact Prompt").
	local function ViewRow(label)
		for index, row in ipairs(view.rows) do
			if row.label == label then
				return index, row
			end
		end
	end
	local Live = UI.Live
	-- The switch: Off, the plate goes; On again, it comes back at once.
	UI.Select(view, (ViewRow("Interact Prompt")))
	MOCK.Pad("PADDRIGHT")
	equal(ns.PromptOn(), false, "the switch Off in the live view")
	check(not frame:IsShown() or frame:GetAlpha() == 0, "Off: the plate goes")
	contains(view.liveNote:GetText(), "turn Interact Prompt On", "and the gold line says how to see it")
	MOCK.Pad("PADDRIGHT")
	equal(ns.PromptOn(), true, "On again")
	check(frame:IsShown() and frame:GetAlpha() == 1, "On: the plate comes back at once, with no need to leave the page")
	-- Button: the plate's picture follows the row; the Watch mark rings that slot on the bar.
	local spotIndex = ViewRow("Button")
	UI.Select(view, spotIndex)
	local spot = ns.db.prompt.spot
	local shown = frame.text:GetText()
	contains(shown, "Tithris", "the plate with its sample")
	MOCK.Pad("PADDRIGHT")
	local moved = ns.db.prompt.spot
	check(moved ~= spot, "Right: another button")
	check(frame.text:GetText() ~= shown, "the plate's picture changes with it")
	local watch = Live.WatchFrame()
	check(watch and watch:IsShown(), "the Watch mark shows")
	local slot = UI.Bar.SlotOf("", moved)
	check(slot and watch:GetParent() == slot, "round that button's slot on the bar")
	contains(watch.text:GetText(), "Interact while the prompt shows", "saying what it becomes")
	MOCK.Advance(1.5)
	equal(ns.db.prompt.spot, moved, "Button never takes turns: it moves a pick")
	MOCK.Pad("PADDLEFT")
	equal(ns.db.prompt.spot, spot, "(back as it was)")
	-- Show Name: the change shows at once and stays (only a motion or a time takes turns: the author, 13 Dec).
	UI.Select(view, (ViewRow("Show Name")))
	contains(frame.text:GetText(), "Tithris", "Show Name On: the sample name")
	MOCK.Pad("PADDRIGHT")
	equal(ns.db.prompt.name, false, "Off")
	check(not frame.text:GetText():find("Tithris", 1, true), "the plate without the name")
	MOCK.Advance(1.5)
	check(not frame.text:GetText():find("Tithris", 1, true), "1.5 s on: still without it (no Before and Now)")
	check(not Live.MarkFrame().text:GetText():find("Before", 1, true), "the tag never says Before")
	MOCK.Pad("PADDLEFT")
	equal(ns.db.prompt.name, true, "(back On)")
	-- Show Badge: the same; the sample's badge is a vendor's bag.
	UI.Select(view, (ViewRow("Show Badge")))
	equal(frame.badge.texture, "Interface\\Cursor\\Buy", "the sample's badge: a vendor's bag")
	MOCK.Pad("PADDRIGHT")
	check(not frame.badge:IsShown(), "Off: no badge")
	MOCK.Advance(1.5)
	check(not frame.badge:IsShown(), "1.5 s on: still no badge")
	contains(Live.WatchFrame().text:GetText(), "the badge", "Watch: the badge")
	MOCK.Pad("PADDLEFT")
	equal(ns.db.prompt.badge, true, "(back On)")
	-- Fade In: the plate fades in again every 1.5 s, slowed ×4 under half a second.
	ns.db.advanced = true
	UI.ShowPage(view)
	UI.Select(view, (ViewRow("Fade In")))
	equal(ns.db.prompt.fadeIn, 0.2, "Fade In 0.2 s")
	equal(Live.Stretch(), 4, "under half a second: Slow ×4")
	contains(Live.MarkFrame().text:GetText(), "Slow ×4", "and the tag says so")
	MOCK.Advance(1.5)
	local alpha = frame:GetAlpha()
	check(alpha < 0.2, "each turn the plate starts again from nothing")
	frame.scripts.OnUpdate(frame, 0.4)
	near(frame:GetAlpha(), alpha + 0.5, 0.05, "and fades in over 0.8 s (0.2 s ×4)")
	contains(view.liveNote:GetText(), "fades in", "the gold line says what plays")
	-- Fade Out: the plate goes again every 1.5 s, after the 0.25 s linger.
	UI.Select(view, (ViewRow("Fade Out")))
	MOCK.Advance(1.5)
	check(frame:GetAlpha() > 0.95, "Fade Out: the plate full first")
	frame.scripts.OnUpdate(frame, 0.2)
	equal(frame:GetAlpha(), 1, "the 0.25 s linger first")
	frame.scripts.OnUpdate(frame, 0.6)
	near(frame:GetAlpha(), 0.5, 0.05, "then fades over 1.2 s (0.3 s ×4) after the linger")
	frame.scripts.OnUpdate(frame, 1)
	equal(frame:GetAlpha(), 0, "and is gone till the next turn")
	check(frame:IsShown(), "(still on the screen for the next turn)")
	MOCK.Advance(1.5)
	check(frame:GetAlpha() > 0.95, "next turn: full again")
	UI.Select(view, 1)
	frame.scripts.OnUpdate(frame, 2)
	equal(frame:GetAlpha(), 1, "a row with no fade: the plate full and still")
	ns.db.advanced = false
	UI.ShowPage(view)
	MOCK.Pad("PAD2")
	equal(UI.CurrentPage(), page, "Back: the page again")
	check(not frame:IsShown(), "and the sample is gone")
	ns.db.advanced = false
	UI.window:Hide()

	-- 12. Edit Mode: a piece of its own, Interact Prompt, shown with a sample while it is open.
	local piece
	for _, each in ipairs(ns.PIECES) do
		if each.id == "prompt" then
			piece = each
		end
	end
	check(piece and piece.name == "Interact Prompt", "Edit Mode has an Interact Prompt piece")
	local EM = UI.EditMode
	EM.Enter()
	local state = EM.State()
	check(state.boxes[piece] ~= nil, "it has a box while the prompt is On")
	EM.Focus("prompt")
	check(frame:IsShown(), "picked, the plate shows under its box (as the rings: only while picked)")
	piece:Set(100, -200)
	local x, y = piece:Get()
	check(math.abs(x - 100) < 1 and math.abs(y + 200) < 1, "moved where it was put")
	EM.Leave(true)
	check(not frame:IsShown(), "Edit Mode closed: the sample is gone")
	piece.Reset()
	equal(ns.db.prompt.at, nil, "Reset: above the bar again")
	ns.SetPrompt(false)
	EM.Enter()
	equal(EM.State().boxes[piece], nil, "Off: no box")
	EM.Leave(true)

	GameInteract, GameJump, GamepadMainActionBarFrame = nil, nil, nil
	UnitIsInInteractRange, UnitHasLootInteraction, UnitIsInteractable, UnitIsGameObject = nil, nil, nil, nil
end
