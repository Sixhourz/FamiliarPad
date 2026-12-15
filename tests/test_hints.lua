-- What's New: one-time hints where the player meets each thing (Core/Hints.lua, the plate in
-- UI/FirstSteps.lua, Home's row, Help's row; spec doc "First launch: one question, the rest where you meet
-- it"; board SetupFirstRun).
--  1. Each hint is owed only from its real thing: the game's bag opened in FamiliarPad's look, one of
--     FamiliarPad's nameplates in view, the spellbook opened, FamiliarPad's window opened.
--  2. Each shows once per account, ticked as it shows; never again.
--  3. Never in a fight, a vehicle, with a window over its place: it waits for the next clear moment.
--  4. No button, no bind, no setting: it fades after about 5 s or the next press.
--  5. Home: What's New "Seen in the game: n of 4", a chip each, then New to a Controller?; Show Me
--     opens the hint's page (or starts New to a Controller?); {left} Hide. Help's What's New brings it back.
--  6. The layout check: the plate (top centre and beside the bag), Home's row and Help at every size.

function BeforeLoad()
	MOCK.geometry = true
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
	local Hints = ns.Hints
	local Plate = UI.FirstSteps
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", true, false)
	local function Plated(elapsed)
		Plate.Update(elapsed or 0)
		local frame = Plate.Frame()
		return frame and frame:IsShown() and frame
	end
	local function Settings()
		local copy = {}
		for key, value in pairs(ns.db) do
			if key ~= "hints" and key ~= "debug" and key ~= "seenVersion" then
				copy[key] = value
			end
		end
		return Serial(copy) .. Serial(ns.char) .. Serial(ns.Binds())
	end
	local before = Settings()

	-- 1. Nothing by itself.
	equal(Hints.Count(), 0, "nothing seen at first")
	MOCK.Advance(30)
	check(not Plated(), "no plate before anything is met")
	check(not Hints.Next(), "nothing owed")
	ns.db.nameplates.started, ns.db.questMarks.show = false, false
	MOCK.Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
	check(not Hints.Next(), "the game's own nameplates: no Nameplates hint")
	ns.db.nameplates.started, ns.db.questMarks.show = true, true

	-- 1 and 3. The bag opened in FamiliarPad's look, in a fight: owed, waiting.
	MOCK.combat = true
	OpenAllBags()
	check(Hints.Saved().owed.bags, "the bag opened in FamiliarPad's look: Bags is owed")
	check(not Plated(), "in a fight: no plate")
	check(not Hints.Saved().seen.bags, "and not seen yet")
	MOCK.combat = false
	local frame = Plated()
	check(frame, "the fight over: it shows")
	equal(frame and frame.head:GetText(), "New", "headed New")
	equal(frame and frame.name:GetText(), "Bags", "titled Bags")
	equal(frame and frame.line:GetText(), "FamiliarPad's look. The game's: Interface › Bags.", "its line")
	check(Hints.Saved().seen.bags, "ticked as it shows")
	check(not frame.gamePadButton and not frame:IsMouseEnabled(), "it takes no button")
	-- Beside the bag, on the screen, not on it.
	MOCK.ResolveLayout()
	for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen({ frame }))) do
		check(false, "the Bags plate: " .. problem.text)
	end
	local bag = UI.GameBags.Frame()
	check(frame:GetRight() <= bag:GetLeft() * bag:GetEffectiveScale() / frame:GetEffectiveScale() + 0.5, "beside the bag, not over it")

	-- 4. About 5 seconds, then it fades and goes.
	for _ = 1, 5 do Plated(1) end
	Plated(0.5)
	check(not Plated(), "gone after about 5 seconds")
	CloseAllBags()
	OpenAllBags()
	check(not Hints.Next() and not Plated(), "2. never again")
	CloseAllBags()

	-- 4. The next press ends it. (FamiliarPad's nameplates in view.)
	MOCK.Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
	frame = Plated()
	equal(frame and frame.name:GetText(), "Nameplates", "a nameplate of FamiliarPad's: Nameplates")
	Plated(1)
	MOCK.Triggers(true, false)
	Plated(0.1)
	MOCK.Triggers(false, false)
	Plated(0.4)
	check(not Plated(), "the next press ends it")

	-- 3. A vehicle, a full-screen window: it waits. A left-side window (the spellbook) doesn't count.
	local vehicle = UnitHasVehicleUI
	UnitHasVehicleUI = function() return true end
	ns.Send("SPELLBOOK_SHOWN")
	check(not Plated(), "in a vehicle: it waits")
	UnitHasVehicleUI = vehicle
	local panel = GetUIPanel
	GetUIPanel = function(where) return where == "fullscreen" and {} or nil end
	check(not Plated(), "under a full-screen window: it waits")
	GetUIPanel = function(where) return where == "left" and {} or nil end
	frame = Plated()
	equal(frame and frame.name:GetText(), "Any Button", "beside the spellbook: Any Button")
	equal(Plate.Showing() and Plate.Showing().line, "Any spell, item or ring can go on any button. {left} Quick Bind.", "with the spellbook's Quick Bind")
	GetUIPanel = panel
	for _ = 1, 6 do Plated(1) end

	-- 3. FamiliarPad's window: Rings owed as it opens, shown once it closes.
	SlashCmdList.FAMILIARPAD("")
	check(UI.window:IsShown(), "(the window)")
	check(Hints.Saved().owed.rings, "the window opened: Rings is owed")
	check(not Plated(), "not over the window")
	UI.window:Hide()
	frame = Plated()
	equal(frame and frame.name:GetText(), "Rings", "closed: Rings")
	for _ = 1, 6 do Plated(1) end
	equal(Hints.Count(), 4, "four of four, each once")

	-- 4. No bind, no setting.
	equal(Settings(), before, "the hints changed nothing")

	-- 5. All four seen: Home keeps "4 of 4" until the window closes, then the row goes.
	UI.HomePage.rowKind = nil
	UI.Open("Home")
	local page = UI.CurrentPage()
	equal(page.rowCount:GetText(), "Seen in the game: 4 of 4", "all four: 4 of 4")
	MOCK.Pad("PADDRIGHT")
	page:Show()
	equal(page.rowCount:GetText(), "Seen in the game: 4 of 4", "still there while the window is open")
	UI.window:Hide()
	UI.Open("Home")
	check(page.rowKind ~= "new", "the window closed and opened again: the row is gone")

	-- 5. Home: What's New.
	UI.HomePage.rowKind = nil
	Hints.Saved().allShown = false
	Hints.Saved().seen.rings = nil
	UI.Open("Home")
	check(page.row:IsShown(), "Home shows the row")
	equal(page.rowTitle:GetText(), "What's New", "titled What's New")
	equal(page.rowCount:GetText(), "Seen in the game: 3 of 4", "with the count")
	equal(page.zone, "row", "the focus on the row")
	equal(UI.HOME_NEW[page.rowAt].key, "rings", "on the one not seen")
	contains(page.tipText:GetText(), "Many spells on one button", "the tip line says its line")
	check(page.newChips.chips[1].label:GetText() == "Bags", "a seen one has its tick, no number")
	equal(page.newChips.chips[5].label:GetText(), "New to a Controller?", "then New to a Controller?")
	local hints = {}
	for _, entry in ipairs(page.hints) do hints[entry[2]] = entry[1] end
	equal(hints["Show Me"], "bottom", "{bottom} Show Me")
	equal(hints["Hide"], "left", "{left} Hide")
	-- Show Me opens the hint's page.
	page.rowAt = 1
	page:Show()
	MOCK.Pad("PAD1")
	equal(UI.CurrentPage().tab, "Bags", "Show Me on Bags: Interface › Bags")
	UI.Open("Home")
	page.zone, page.rowAt = "row", 5
	page:Show()
	contains(page.tipText:GetText(), "Sets, Interact, Target, Main Menu", "New to a Controller? says what it is")
	MOCK.Pad("PAD1")
	check(not UI.window:IsShown(), "Show Me on New to a Controller?: the window closes")
	equal(ns.FirstSteps.Current(), "sets", "and they start")
	ns.FirstSteps.Hide()
	-- Hide.
	UI.Open("Home")
	page.zone = "row"
	page:Show()
	equal(page.rowTitle:GetText(), "What's New", "(What's New again)")
	MOCK.Pad("PAD3")
	check(Hints.Saved().hidden, "Hide")
	page:Show()
	check(page.rowKind ~= "new", "the row goes")
	Hints.Met("rings")
	check(not Hints.Next(), "hidden: no more hints in the game")
	-- Help's What's New brings it back.
	UI.Open("Help", "Help")
	local help, row = UI.CurrentPage(), nil
	for _, each in ipairs(help.rows) do
		if each.label == "What's New" then row = each end
	end
	check(row, "Help has a What's New row")
	if row then
		equal(row.get(), "Seen in the game: 3 of 4", "with the count")
		equal(row.openLabel, "Show Me", "{bottom} Show Me")
		row.open()
		check(not Hints.Saved().hidden, "back")
		equal(UI.CurrentPage(), UI.HomePage, "on Home")
		equal(page.rowTitle:GetText(), "What's New", "with the row")
	end

	-- 6. The layout: the plate for each hint, Home's row and Help at every size.
	local sizes = {}
	for _, size in ipairs(MOCK.SCREENS) do table.insert(sizes, size) end
	table.insert(sizes, { 1229, 768, "1920x1200 at UI scale 1 (Legion Go S)" })
	for _, size in ipairs(sizes) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.window:Hide()
		for _, hint in ipairs(ns.HINTS) do
			Hints.Saved().seen[hint.key] = nil
			Hints.Met(hint.key)
			if hint.where == "bag" then OpenAllBags() end
			local plate = Plated()
			MOCK.Flush()
			MOCK.ResolveLayout()
			check(plate, "(the plate: " .. hint.key .. ")")
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(plate))) do
				check(false, ("the plate (%s) at %dx%d: %s"):format(hint.key, size[1], size[2], problem.text))
			end
			for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen({ plate }))) do
				check(false, ("the plate (%s) at %dx%d: %s"):format(hint.key, size[1], size[2], problem.text))
			end
			for _ = 1, 6 do Plated(1) end
			CloseAllBags()
		end
		page.rowKind = nil
		Hints.Saved().allShown = false
		UI.Open("Home")
		MOCK.loadedAddOns.ConsolePort = true
		page:Show()
		MOCK.Flush()
		MOCK.ResolveLayout()
		check(page.row:IsShown(), "(the row is on)")
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Home with What's New at %dx%d: %s"):format(size[1], size[2], problem.text))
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
