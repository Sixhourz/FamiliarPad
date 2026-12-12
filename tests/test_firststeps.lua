-- First Steps (spec doc "Setup guide and First Steps", promises 1 to 9; Core/FirstSteps.lua,
-- UI/FirstSteps.lua, Home's row, Help's row).
--  1. They only watch: starting, ticking, skipping and hiding change no bind and no setting.
--  2. The plate hides in a fight, with FamiliarPad's window, a ring, the setup guide or a game window.
--  3. Each step ticks only from the real thing: a target taken with {lb} / {rb}, an interact
--     window opened, the Main Menu ring, the window opened by holding both sticks, a bind made.
--     A tick shows green about 1.5 s, then the next step.
--  4. Hide First Steps ends them in one press; Help's Show Again brings them back from the first
--     not done.
--  5. Five minutes of play with no tick moves a step on; it stays unticked on Home.
--  6. They start only from the guide's end, Home's Try It or Help: never by themselves.
--  7. Home: the row "First Steps n of 6 done" between the hero and the cards; Try It and Hide; after
--     the six (shown once), Next for this character; a chip opens its page; no chips, no row.
--  8. Help: the row "First Steps" with "n of 6 done"; Show Again.
--  9. The layout check: the plate, Home's row and Help's row at every size.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "PALADIN"
end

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
	local UI = ns.UI
	local FS = ns.FirstSteps
	local Plate = UI.FirstSteps
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", true, false)
	local function Plated()
		Plate.Update(0)
		local frame = Plate.Frame()
		return frame and frame:IsShown() and frame
	end

	-- 6. Nothing starts by itself.
	check(not FS.Current(), "no step before they start")
	MOCK.Advance(400)
	check(not Plated(), "no plate before they start")
	check(FS.HomeRow() == nil, "no row on Home before they start")
	ns.Send("RING_OPENED", "mainmenu")
	equal(FS.Count(), 0, "nothing ticks before they start")

	-- 1. Starting changes no bind and no setting (only firstSteps itself).
	local function Settings()
		local copy = {}
		for key, value in pairs(ns.db) do
			if key ~= "firstSteps" and key ~= "debug" and key ~= "seenVersion" then
				copy[key] = value
			end
		end
		return Serial(copy) .. Serial(ns.char)
	end
	local before = Settings()
	FS.Start()
	equal(FS.Current(), "sets", "Start: from the first not done")

	-- 3. Sets: each trigger held once.
	FS.Trigger("lt")
	check(not FS.Saved().done.sets, "one trigger is not enough")
	FS.Trigger("rt")
	check(FS.Saved().done.sets, "both: Sets ticks")
	equal(FS.Current(), "interact", "then Interact (on the guide's strip since 12 Dec, board InteractStep)")
	check(not FS.Step("interact").plate, "Interact is not a plate step: no NPC to find while playing")
	FS.Skip("interact")
	equal(FS.Current(), "bind", "then Bind")
	FS.Skip("bind")
	equal(FS.Current(), "target", "Bind skipped: Target")
	check(FS.Saved().skipped.bind and not FS.Saved().done.bind, "a skipped step stays unticked")

	-- 2. The plate shows Target while playing, and hides under each thing.
	local frame = Plated()
	check(frame, "the plate shows")
	equal(frame.name:GetText(), "Target", "with the step's name")
	contains(frame.head:GetText(), "4 of 6", "and its number")
	MOCK.combat = true
	check(not Plated(), "hidden in a fight")
	MOCK.combat = false
	SlashCmdList.FAMILIARPAD("")
	check(UI.window:IsShown(), "(the window)")
	check(not Plated(), "hidden with FamiliarPad's window")
	UI.window:Hide()
	local ringOpen = ns.RingOpen
	ns.RingOpen = function() return true end
	check(not Plated(), "hidden with a ring or the Main Menu open")
	ns.RingOpen = ringOpen
	local panel = GetUIPanel
	GetUIPanel = function(where) return where == "left" and {} or nil end
	check(not Plated(), "hidden with a game window")
	GetUIPanel = panel
	check(Plated(), "back after")

	-- 3. Target: a target taken alone does nothing; with {rb} it ticks.
	MOCK.units.target = "Creature-0-1"
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	check(not FS.Saved().done.target, "a target taken another way does not tick")
	MOCK.Advance(5)
	ns.Send("PRESS", "", "rb", true)
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	check(FS.Saved().done.target, "a target taken with {rb} ticks")
	frame = Plated()
	check(frame and frame.tick:IsShown(), "the tick shows")
	equal(frame.name:GetText(), "Target", "on the step's name")
	MOCK.Advance(FS.TICK_SHOW + 0.1)
	frame = Plated()
	equal(frame and frame.name:GetText(), "Main Menu", "after about 1.5 s the next step (Interact is on the guide's strip)")

	-- 3. Interact: shown on the guide's strip (test_setup), and a window the game opens on interact still ticks it.
	MOCK.Fire("GOSSIP_SHOW")
	check(FS.Saved().done.interact, "talking to someone ticks Interact")
	MOCK.Advance(2)
	equal(FS.Current(), "menu", "then Main Menu")
	ns.Send("RING_OPENED", "rings1")
	check(not FS.Saved().done.menu, "another ring does not tick it")
	ns.Send("RING_OPENED", "mainmenu")
	check(FS.Saved().done.menu, "the Main Menu ring ticks it")
	equal(FS.Current(), "open", "then FamiliarPad")
	ns.Send("OPENED_BY_HOLD")
	check(FS.Saved().done.open, "the window opened by the hold ticks it")
	equal(FS.Count(), 5, "five of six")
	check(not FS.Current() or FS.Current() == "bind", "only the skipped Bind is left")

	-- 1. Nothing but firstSteps changed.
	equal(Settings(), before, "no bind, no setting changed by them")

	-- 7. Home's row: 5 of 6, focus on the row.
	UI.HomePage.rowKind = nil -- (Home was seen above, with Target then)
	UI.Open("Home")
	local page = UI.CurrentPage()
	equal(page, UI.HomePage, "(Home)")
	check(page.row:IsShown(), "Home shows the First Steps row")
	equal(page.rowTitle:GetText(), "First Steps", "titled First Steps")
	equal(page.rowCount:GetText(), "5 of 6 done", "with the count")
	equal(page.zone, "row", "the focus starts on the row")
	equal(ns.FIRST_STEPS[page.rowAt].key, "bind", "on the step not done")
	contains(page.tipText:GetText(), "Any button, the face buttons too", "the tip line says the chip in focus")
	local _, _, _, _, rowY = page.row:GetPoint(1)
	local _, anchor = page.cards[1]:GetPoint(1)
	equal(anchor, page.row, "the cards sit under the row")
	MOCK.Pad("PADDDOWN")
	check(page.zone ~= "row", "Down: onto the cards")
	check(page.cards[1].edge:IsShown(), "Quick Bind lit")
	MOCK.Pad("PADDUP")
	equal(page.zone, "row", "Up: back on the row")
	MOCK.Pad("PADDRIGHT")
	equal(ns.FIRST_STEPS[page.rowAt].key, "target", "Right: the next chip")
	-- Try It on a plate step: the window closes, that step shows.
	MOCK.Pad("PAD1")
	check(not UI.window:IsShown(), "Try It closes the window")
	equal(FS.Current(), "target", "and that step is now")
	equal(Plated() and Plated().name:GetText(), "Target", "on the plate")

	-- 5. Five minutes with no tick moves it on.
	FS.Start("bind")
	FS.Try("menu")
	FS.Saved().done.menu = nil
	MOCK.Advance(1)
	for _ = 1, 31 do
		Plate.Update(10)
	end
	check(FS.Saved().skipped.menu, "five minutes of play: Main Menu moves on")
	check(not FS.Saved().done.menu, "unticked")
	check(FS.Current() ~= "menu", "another step now")
	FS.Saved().done.menu = true

	-- 4. Hide First Steps from Home ({left}).
	UI.Open("Home")
	page.zone = "row"
	page:Show()
	MOCK.Pad("PAD3")
	check(FS.Saved().hidden, "Hide First Steps")
	check(not FS.Current(), "no step now")
	check(not Plated(), "no plate")
	-- After hiding: Next for this character (a paladin).
	page:Show()
	equal(FS.HomeRow(), "next", "Next shows once hidden")
	equal(page.rowTitle:GetText(), "Next", "titled Next")
	local healer = page.next[1]
	equal(healer and healer.step.key, "healer", "a paladin: Healer {dpad}")
	contains(healer.why, "heals", "with why")

	-- 8. Help's row and Show Again.
	UI.Open("Help", "Help")
	local help = UI.CurrentPage()
	local row
	for _, each in ipairs(help.rows) do
		if each.label == "First Steps" then
			row = each
		end
	end
	check(row, "Help has a First Steps row")
	if row then
		equal(row.get(), "5 of 6 done", "with the count")
		contains(row.about(), "Six things to try in the game", "and what they are")
		equal(row.openLabel, "Show Again", "{bottom} Show Again")
		row.open()
		check(not FS.Saved().hidden, "Show Again brings them back")
		equal(FS.Current(), "bind", "from the first not done")
		check(UI.Setup.Frame() and UI.Setup.Frame():IsShown(), "Bind is on the guide's strip")
		UI.Setup.Finish(true)
	end

	-- 7. All six: "6 of 6 done" once, then Next; a chip opens its page; none, no row.
	FS.Done("bind")
	equal(FS.Count(), 6, "six of six")
	page.rowKind = nil
	UI.Open("Home")
	equal(page.rowCount:GetText(), "6 of 6 done", "Home shows 6 of 6 once")
	check(page.zone ~= "row", "with the focus on the cards")
	page:Show()
	equal(page.rowTitle:GetText(), "Next", "then Next")
	page.zone, page.rowAt = "row", 1
	page:Show()
	MOCK.Pad("PAD1")
	equal(UI.CurrentPage().tab, "Healer {dpad}", "a chip opens its page")
	check(ns.char.nextSeen.healer, "and leaves")
	UI.Open("Home")
	for _, entry in ipairs(page.next or {}) do
		check(entry.step.key ~= "healer", "Healer is gone from Next")
	end
	page.zone = "row"
	page:Show()
	MOCK.Pad("PAD3")
	page:Show()
	check(not page.row:IsShown(), "no chips: no row")
	local _, anchor2 = page.cards[1]:GetPoint(1)
	equal(anchor2, page.hero, "and the cards are under the hero, as before")

	-- The plate says the player's own buttons (the author, 12 Dec: it showed {rb} / {lb} when his were elsewhere).
	contains(FS.TargetLine(), "{rb} Nearest Enemy", "Target: the enemy tap where it is now")
	contains(FS.TargetLine(), "{lb} Nearest Friend", "and the friend tap")
	ns.SetBind("", "rb", "combat", { kind = "command", name = "TARGETSELF" })
	ns.SetBind("LT", "r3", "combat", { kind = "command", name = "TARGETNEARESTENEMY" })
	local line = FS.TargetLine()
	check(not line:find("{rb} Nearest Enemy", 1, true), "Nearest Enemy moved off {rb}: the plate no longer says {rb}")
	contains(line, "{r3} Nearest Enemy", "it names the button it is on now")
	ns.SetBind("", "rb", "combat", nil)
	ns.SetBind("LT", "r3", "combat", nil)
	ns.db.aimTargeting = false
	check(not FS.TargetLine():find("That Way", 1, true), "Target In Direction off: no Hold + {rstick}")
	ns.db.aimTargeting = true
	contains(FS.OpenLine(), "Hold {l3} + {r3} for 1 Second", "FamiliarPad: the hold, said as a hold")
	ns.SetBind("LTRT", "view", "combat", { kind = "special", name = "OPENPADLINE" })
	contains(FS.OpenLine(), "{view}", "and any button Open FamiliarPad is bound to")
	ns.db.holdToOpen = false
	check(not FS.OpenLine():find("{l3}", 1, true), "the hold off in Help: not said")
	ns.SetBind("LTRT", "view", "combat", nil)
	contains(FS.OpenLine(), "Not Bound", "neither: where to bind it")
	ns.db.holdToOpen = true

	-- Skip This Step from Home ({top}).
	for key in pairs(FS.Saved().done) do FS.Saved().done[key] = nil end
	FS.Start()
	page.rowKind = nil
	UI.Open("Home")
	equal(page.zone, "row", "(on the row)")
	local at = ns.FIRST_STEPS[page.rowAt].key
	MOCK.Pad("PAD4")
	check(FS.Saved().skipped[at] and not FS.Saved().done[at], "Skip This Step: skipped, unticked")
	check(FS.Current() ~= at, "the next one is now")
	for key in pairs(FS.Saved().done) do FS.Saved().done[key] = nil end

	-- Camera and feel › Moving Style: the guide's Moving choice has a setting in the window.
	UI.Open("Camera and feel", "Camera")
	local camera = UI.CurrentPage()
	local style
	for _, row in ipairs(camera.rows) do
		if row.label == "Moving Style" then style = row end
	end
	check(style, "Camera has Moving Style")
	if style then
		equal(style.get(), "game", "the game's at first")
		style.set("Tank")
		equal(GetCVar("GamePadFaceMovementMaxAngleCombat"), "180", "Tank: In Combat 180")
		equal(style.get(), "Tank", "and it reads Tank")
		SetCVar("GamePadFaceMovementMaxAngle", "40")
		equal(style.format(style.get()), "Your Own", "angles set by hand: Your Own")
		style.set("game")
	end

	-- 9. The layout: the plate, Home's row, Help's row at every size.
	FS.Saved().allShown = false
	for key in pairs(FS.Saved().done) do FS.Saved().done[key] = nil end
	FS.Start()
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		for _, key in ipairs({ "target", "menu", "open" }) do
			FS.Try(key)
			UI.window:Hide()
			local plate = Plated()
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(plate))) do
				check(false, ("the plate (%s) at %dx%d: %s"):format(key, size[1], size[2], problem.text))
			end
			for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen({ plate }))) do
				check(false, ("the plate (%s) at %dx%d: %s"):format(key, size[1], size[2], problem.text))
			end
		end
		page.rowKind = nil
		UI.Open("Home")
		MOCK.loadedAddOns.ConsolePort = true
		page:Show()
		MOCK.Flush()
		MOCK.ResolveLayout()
		check(page.row:IsShown(), "(the row is on)")
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Home with First Steps at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		MOCK.loadedAddOns.ConsolePort = nil
		UI.Open("Help", "Help")
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Help at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
end
