-- What's New: one-time hints where the player meets each thing (Core/Hints.lua, the plate in
-- UI/FirstSteps.lua, Home's row, Help's row; spec doc "First launch: one question, the rest where you meet
-- it"; board SetupFirstRun).
--  1. Each hint is owed only from its real thing: the game's bag opened (Item Menu On), the bank or
--     Send Mail opened (Quick Moves On), one of FamiliarPad's nameplates in view, the spellbook opened,
--     FamiliarPad's window opened. With the switch Off or BagPad on: ticked, never shown.
--  2. Each shows once per account, ticked as it shows; never again.
--  3. Never in a fight, a vehicle, with a window over its place: it waits for the next clear moment.
--  4. No button, no bind, no setting: it fades after about 10 s or the next press; its time left is a
--     gold line round the plate's edge, as long as the time left (UI.PromptPlate.Timer).
--  5. Home: What's New "Seen in the game: n of 5", a chip each, then New to a Controller?; Show Me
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

	-- 1. The Item Menu Off, or BagPad on: the bag's line would be untrue: ticked, never shown.
	ns.db.bagItemMenu = false
	OpenAllBags()
	check(Hints.Saved().seen.bags and not Hints.Next(), "Item Menu Off: Bags ticked, not owed")
	check(not Plated(), "and not shown")
	CloseAllBags()
	Hints.Saved().seen.bags = nil
	ns.db.bagItemMenu = true
	MOCK.loadedAddOns.BagPad = true
	OpenAllBags()
	check(Hints.Saved().seen.bags and not Hints.Next(), "BagPad on: Bags ticked, not owed")
	CloseAllBags()
	MOCK.loadedAddOns.BagPad = nil
	Hints.Saved().seen.bags = nil

	-- 1 and 3. The bag opened, in a fight: owed, waiting.
	MOCK.combat = true
	OpenAllBags()
	check(Hints.Saved().owed.bags, "the bag opened: Bags is owed")
	check(not Plated(), "in a fight: no plate")
	check(not Hints.Saved().seen.bags, "and not seen yet")
	MOCK.combat = false
	local frame = Plated()
	check(frame, "the fight over: it shows")
	equal(frame and frame.head:GetText(), "New", "headed New")
	equal(frame and frame.name:GetText(), "Bags", "titled Bags")
	equal(Plate.ShowingLine(), "{top} on an item: Quick Bind, Split Stack, Inspect and more.", "its line names the Item Menu")
	check(Hints.Saved().seen.bags, "ticked as it shows")
	check(not frame.gamePadButton and not frame:IsMouseEnabled(), "it takes no button")
	-- Beside the bag, on the screen, not on it.
	MOCK.ResolveLayout()
	for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen({ frame }))) do
		check(false, "the Bags plate: " .. problem.text)
	end
	local bag = UI.GameBags.Frame()
	check(frame:GetRight() <= bag:GetLeft() * bag:GetEffectiveScale() / frame:GetEffectiveScale() + 0.5, "beside the bag, not over it")

	-- 4. Its time left round the edge: all the way round at first, half at half, then gone.
	local timer = frame.timer
	Plated(0)
	check(timer.left and timer.left > 0.99, "the time line starts full")
	check(math.abs(timer.lit - timer.length) < 0.5, "lit all the way round at first")
	check(timer.length > 2 * frame:GetWidth(), "(the whole outline)")
	local first = timer.lines[1]
	check(first:IsShown() and first.startPoint[3] == frame:GetWidth() / 2 and first.startPoint[4] == -1, "it starts at the top centre, on the edge")
	check(first.endPoint[3] > first.startPoint[3], "and runs clockwise (right)")
	Plated(ns.Hints.SHOW / 2)
	check(math.abs(timer.left - 0.5) < 0.01, "half the time: half left")
	check(math.abs(timer.lit - timer.length / 2) < 0.5, "lit for half the outline")
	check(timer.lines[1]:IsShown() and not timer.lines[7]:IsShown(), "from the start, the last part unlit")
	Plated(ns.Hints.SHOW / 2)
	check(timer.lit < 0.5, "the time out: the line is gone")
	for _ = 1, 2 do Plated(1) end
	Plated(0.5)
	check(not Plated(), "gone after about 10 seconds")
	CloseAllBags()
	OpenAllBags()
	check(not Hints.Next() and not Plated(), "2. never again")
	CloseAllBags()

	-- 1. The bank (Quick Moves On): Bank and Mail, with the bank's line.
	MOCK.Fire("BANKFRAME_OPENED")
	frame = Plated()
	equal(frame and frame.name:GetText(), "Bank and Mail", "the bank: Bank and Mail")
	equal(Plate.ShowingLine(), "{left} on an item: To Bank.", "with To Bank")
	for _ = 1, ns.Hints.SHOW + 1 do Plated(1) end
	MOCK.Fire("BANKFRAME_CLOSED")
	MOCK.Fire("BANKFRAME_OPENED")
	check(not Hints.Next(), "once, whichever comes first")
	-- The mail's Send Mail, when it is the first: its line.
	Hints.Saved().seen.bankmail = nil
	local mail = CreateFrame("Frame", "SendMailFrame", UIParent)
	mail:Hide()
	MOCK.Fire("MAIL_SHOW")
	check(not Hints.Next(), "the inbox: not yet")
	mail:Show()
	frame = Plated()
	equal(Plate.ShowingLine(), "{left} on an item: Attach.", "Send Mail: Attach")
	for _ = 1, ns.Hints.SHOW + 1 do Plated(1) end
	mail:Hide()
	-- Quick Moves Off: ticked, never shown.
	Hints.Saved().seen.bankmail = nil
	ns.db.bagQuickMoves = false
	MOCK.Fire("BANKFRAME_OPENED")
	check(Hints.Saved().seen.bankmail and not Hints.Next(), "Quick Moves Off: ticked, not owed")
	ns.db.bagQuickMoves = true
	SendMailFrame = nil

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
	equal(Plate.ShowingLine(), "Any spell, item or ring can go on any button. {left} Quick Bind.", "with the spellbook's Quick Bind")
	GetUIPanel = panel
	for _ = 1, ns.Hints.SHOW + 1 do Plated(1) end

	-- 3. FamiliarPad's window: Rings owed as it opens, shown once it closes.
	SlashCmdList.FAMILIARPAD("")
	check(UI.window:IsShown(), "(the window)")
	check(Hints.Saved().owed.rings, "the window opened: Rings is owed")
	check(not Plated(), "not over the window")
	UI.window:Hide()
	frame = Plated()
	equal(frame and frame.name:GetText(), "Rings", "closed: Rings")
	for _ = 1, ns.Hints.SHOW + 1 do Plated(1) end
	equal(Hints.Count(), 5, "five of five, each once")

	-- 4. No bind, no setting.
	equal(Settings(), before, "the hints changed nothing")

	-- 5. All five seen: Home keeps "5 of 5" until the window closes, then the row goes.
	UI.HomePage.rowKind = nil
	UI.Open("Home")
	local page = UI.CurrentPage()
	equal(page.rowCount:GetText(), "Seen in the game: 5 of 5", "all five: 5 of 5")
	MOCK.Pad("PADDRIGHT")
	page:Show()
	equal(page.rowCount:GetText(), "Seen in the game: 5 of 5", "still there while the window is open")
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
	equal(page.rowCount:GetText(), "Seen in the game: 4 of 5", "with the count")
	equal(page.zone, "row", "the focus on the row")
	equal(UI.HOME_NEW[page.rowAt].key, "rings", "on the one not seen")
	contains(page.tipText:GetText(), "Many spells on one button", "the tip line says its line")
	check(page.newChips.chips[1].label:GetText() == "Bags", "a seen one has its tick, no number")
	equal(page.newChips.chips[6].label:GetText(), "New to a Controller?", "then New to a Controller?")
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
	page.zone, page.rowAt = "row", 6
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
		equal(row.get(), "Seen in the game: 4 of 5", "with the count")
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
			for _ = 1, ns.Hints.SHOW + 1 do Plated(1) end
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
