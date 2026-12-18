-- New to a Controller? (Core/FirstSteps.lua, the plate in UI/FirstSteps.lua, Home's row, Help's row;
-- spec doc "First launch: one question, the rest where you meet it"): the game's own controller basics,
-- Sets, Interact, Target, Main Menu, one at a time on the plate, never pushed.
--  1. They only watch: starting, ticking, skipping and hiding change no bind and no setting.
--  2. The plate hides in a fight, with FamiliarPad's window, a ring or a game window.
--  3. Each step ticks only from the real thing: each trigger held, an interact window opened, a target
--     taken with {lb} / {rb}, the Main Menu ring. A tick shows green about 1.5 s, then the next step.
--  4. Skip All ends them in one press; Help's Show Me brings them back from the first not done.
--  5. Five minutes of play with no tick moves a step on; it stays unticked on Home.
--  6. They start only from Home's What's New row or Help: never by themselves, never at first launch.
--  7. Home: the row "New to a Controller? n of 4 done"; Try It and Skip All; Next for this character
--     after; a chip opens its page; no chips, no row.
--  8. The layout check: the plate and Home's row at every size.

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
	ns.db.hints.hidden = true -- (What's New out of the way: tests/test_hints.lua)
	MOCK.Fire("PLAYER_ENTERING_WORLD", true, false)
	local function Plated()
		Plate.Update(0)
		local frame = Plate.Frame()
		return frame and frame:IsShown() and frame
	end

	-- 6. Nothing starts by itself.
	check(not FS.Current(), "no step before they start")
	-- (the author's /fpad perf, 18 Dec: 0.03 to 0.08 ms a frame with nothing on the plate.)
	local Next, looks = ns.Hints.Next, 0
	ns.Hints.Next = function(...) looks = looks + 1 return Next(...) end
	for _ = 1, 15 do Plate.Drive(0.016) end
	equal(looks, 0, "nothing on the plate: the frames in a quarter second don't look for a hint")
	Plate.Drive(0.016)
	equal(looks, 1, "then it looks once")
	ns.Hints.Next = Next
	MOCK.Advance(400)
	check(not Plated(), "no plate before they start")
	check(not FS.Running(), "no row on Home before they start")
	ns.Send("RING_OPENED", "mainmenu")
	MOCK.Fire("GOSSIP_SHOW")
	equal(FS.Count(), 0, "nothing ticks before they start")

	-- 1. Starting changes no bind and no setting (only firstSteps itself).
	local function Settings()
		local copy = {}
		for key, value in pairs(ns.db) do
			if key ~= "firstSteps" and key ~= "debug" and key ~= "seenVersion" and key ~= "hints" then
				copy[key] = value
			end
		end
		return Serial(copy) .. Serial(ns.char)
	end
	local before = Settings()
	FS.Start()
	equal(FS.Current(), "sets", "Start: from the first, Sets")
	local frame = Plated()
	check(frame, "the plate shows")
	equal(frame.name:GetText(), "Sets", "with the step's name")
	contains(frame.head:GetText(), "New to a Controller? · 1 of 4", "and its number")

	-- 3. Sets: each trigger held once, from the pad itself.
	MOCK.Triggers(true, false)
	Plated()
	MOCK.Triggers(false, false)
	check(not FS.Saved().done.sets, "one trigger is not enough")
	MOCK.Triggers(false, true)
	Plated()
	MOCK.Triggers(false, false)
	check(FS.Saved().done.sets, "both: Sets ticks")
	MOCK.Advance(FS.TICK_SHOW + 0.1)
	equal(FS.Current(), "interact", "then Interact")
	equal(Plated() and Plated().name:GetText(), "Interact", "on the plate")
	MOCK.Fire("GOSSIP_SHOW")
	check(FS.Saved().done.interact, "talking to someone ticks Interact")
	MOCK.Advance(FS.TICK_SHOW + 0.1)
	equal(FS.Current(), "target", "then Target")

	-- 2. The plate hides under each thing.
	check(Plated(), "the plate shows Target")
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
	equal(frame and frame.name:GetText(), "Main Menu", "after about 1.5 s the next step")
	ns.Send("RING_OPENED", "rings1")
	check(not FS.Saved().done.menu, "another ring does not tick it")
	ns.Send("RING_OPENED", "mainmenu")
	check(FS.Saved().done.menu, "the Main Menu ring ticks it")
	equal(FS.Count(), 4, "four of four")

	-- 1. Nothing but firstSteps changed.
	equal(Settings(), before, "no bind, no setting changed by them")

	-- 7. Home's row: "4 of 4 done" until the window closes, then Next; a chip opens its page; none, no row.
	UI.HomePage.rowKind = nil
	UI.Open("Home")
	local page = UI.CurrentPage()
	equal(page, UI.HomePage, "(Home)")
	check(page.row:IsShown(), "Home shows the row")
	equal(page.rowTitle:GetText(), "New to a Controller?", "titled New to a Controller?")
	equal(page.rowCount:GetText(), "4 of 4 done", "Home shows 4 of 4")
	check(page.zone ~= "row", "with the focus on the cards")
	MOCK.Pad("PADDRIGHT")
	page:Show()
	equal(page.rowCount:GetText(), "4 of 4 done", "and keeps it while the window is open")
	UI.window:Hide()
	UI.Open("Home")
	equal(page.rowTitle:GetText(), "Next", "the window closed and opened again: Next (What's New hidden)")
	local healer = page.next[1]
	equal(healer and healer.step.key, "healer", "a paladin: Healer {dpad}")
	contains(healer.why, "heals", "with why")
	page.zone, page.rowAt = "row", 1
	page:Show()
	MOCK.Pad("PAD1")
	equal(UI.CurrentPage().tab, "Healer {dpad}", "a chip opens its page")
	check(ns.char.nextSeen.healer, "and leaves")
	UI.Open("Home")
	page.zone = "row"
	page:Show()
	MOCK.Pad("PAD3")
	page:Show()
	check(not page.row:IsShown(), "no chips: no row")
	local _, anchor2 = page.cards[1]:GetPoint(1)
	equal(anchor2, page.hero, "and the cards are under the hero, as before")

	-- 7. While they run: Try It, Skip This Step, Skip All.
	for key in pairs(FS.Saved().done) do FS.Saved().done[key] = nil end
	FS.Saved().allShown = false
	FS.Start()
	page.rowKind = nil
	UI.Open("Home")
	equal(page.zone, "row", "(on the row)")
	equal(page.rowCount:GetText(), "0 of 4 done", "with the count")
	equal(ns.FIRST_STEPS[page.rowAt].key, "sets", "on the step now")
	contains(page.tipText:GetText(), "Sets:", "the tip line says the chip in focus")
	local _, anchor = page.cards[1]:GetPoint(1)
	equal(anchor, page.row, "the cards sit under the row")
	MOCK.Pad("PADDRIGHT")
	equal(ns.FIRST_STEPS[page.rowAt].key, "interact", "Right: the next chip")
	MOCK.Pad("PAD4")
	check(FS.Saved().skipped.interact and not FS.Saved().done.interact, "Skip This Step: skipped, unticked")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD1")
	check(not UI.window:IsShown(), "Try It closes the window")
	equal(FS.Current(), "target", "and that step is now")
	equal(Plated() and Plated().name:GetText(), "Target", "on the plate")

	-- 5. Five minutes with no tick moves it on.
	MOCK.Advance(1)
	for _ = 1, 31 do
		Plate.Update(10)
	end
	check(FS.Saved().skipped.target, "five minutes of play: Target moves on")
	check(not FS.Saved().done.target, "unticked")
	check(FS.Current() ~= "target", "another step now")

	-- 4. Skip All from Home ({left}); Help's Show Me brings them back.
	UI.Open("Home")
	page.zone = "row"
	page:Show()
	MOCK.Pad("PAD3")
	check(FS.Saved().hidden, "Skip All")
	check(not FS.Current(), "no step now")
	check(not Plated(), "no plate")
	UI.Open("Help", "Help")
	local help, row = UI.CurrentPage(), nil
	for _, each in ipairs(help.rows) do
		if each.label == "New to a Controller?" then row = each end
	end
	check(row, "Help has a New to a Controller? row")
	if row then
		equal(row.get(), "0 of 4 done", "with the count")
		contains(row.about(), "Sets, Interact, Target, Main Menu", "and what they are")
		equal(row.openLabel, "Show Me", "{bottom} Show Me")
		row.open()
		check(not FS.Saved().hidden, "Show Me brings them back")
		equal(FS.Current(), "sets", "from the first not done")
		check(not UI.window:IsShown(), "on the plate, the window closed")
	end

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

	-- Camera and feel › Moving Style: moving is set there, never at first launch.
	UI.Open("Camera and feel", "Camera")
	local camera = UI.CurrentPage()
	local style
	for _, each in ipairs(camera.rows) do
		if each.label == "Moving Style" then style = each end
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

	-- 8. The layout: the plate and Home's row at every size.
	FS.Saved().allShown = false
	for key in pairs(FS.Saved().done) do FS.Saved().done[key] = nil end
	FS.Start()
	local sizes = {}
	for _, size in ipairs(MOCK.SCREENS) do table.insert(sizes, size) end
	table.insert(sizes, { 1229, 768, "1920x1200 at UI scale 1 (Legion Go S)" })
	for _, size in ipairs(sizes) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		for _, key in ipairs({ "sets", "interact", "target", "menu" }) do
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
			check(false, ("Home with New to a Controller? at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		MOCK.loadedAddOns.ConsolePort = nil
	end
end
