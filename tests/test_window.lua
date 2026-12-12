-- The window: opens with /fpad, every page passes the layout check at the Deck's size,
-- 1080p and ultrawide, the pad moves along the rail and changes a setting, Y puts it back.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.cvarValues.GamePadCameraYawSpeed = "1.3"
	MOCK.cvarValues.gamepadInvertPitch = "0"
end

local SIZES = MOCK.SCREENS

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true -- (the first open is the setup guide: tests/test_setup.lua)
	SlashCmdList.FAMILIARPAD("")
	check(UI.window and UI.window:IsShown(), "/fpad opens the window")
	for _, size in ipairs(SIZES) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		for _, page in ipairs(UI.pages) do
			UI.ShowPage(page)
			MOCK.Flush()
			MOCK.ResolveLayout()
			local problems = LayoutFailures(UI.CheckLayout(UI.window))
			for _, problem in ipairs(problems) do
				check(false, ("%s at %dx%d: %s"):format(page.title or page.section, size[1], size[2], problem.text))
			end
			check(UI.window:GetScale() * UI.WINDOW.width <= size[1], "the window fits the screen's width")
			-- (The line under the title, pictures and all, ends clear of the rows: the author's screenshot
			-- of Healer {dpad}, 11 Dec, had the first heading on it.)
			if page.subText and page.body and page.subText:GetText() ~= "" then
				local sub, body = MOCK.Rect(page.subText), MOCK.Rect(page.body)
				if sub and body then
					local clear = sub.bottom - (body.bottom + body.height)
					check(clear >= UI.PAGE_GAP, ("%s at %dx%d: the line under the title ends %s above the rows (%d wanted)"):format(
						page.title or page.section, size[1], size[2], math.floor(clear * 10 + 0.5) / 10, UI.PAGE_GAP))
				end
			end
		end
	end

	-- Each page's title names the page it is (its tab), and a group of the game's own settings
	-- says Game once, on its heading, never on each row (overseer, row 2 of the redraw, 10 Dec).
	for _, each in ipairs(UI.pages) do
		if not each.hidden then
			UI.ShowPage(each)
			if each.titleText then
				equal(each.titleText.raw or each.titleText:GetText(), each.tab, each.tab .. ": the title names the page")
			end
			for _, row in ipairs(each.rows or {}) do
				check(not tostring(row.label or ""):find("· Game", 1, true), each.tab .. ": no row says Game itself (" .. tostring(row.label) .. ")")
			end
		end
	end
	UI.Open("Interface", "Nameplates")
	local plates, tags = UI.CurrentPage(), {}
	for _, item in ipairs(plates.items) do
		if item.heading then
			tags[item.frame.text:GetText()] = item.frame.gameTag and item.frame.gameTag:IsShown() or false
		end
	end
	equal(tags["Quest marks"], false, "Nameplates: FamiliarPad's quest marks have no Game tag")
	equal(tags["Nameplates"], true, "Nameplates: the game's group says Game on its heading")
	UI.Open("Camera and feel", "Camera")
	local page = UI.CurrentPage()
	equal(page.section, "Camera and feel", "Camera and feel open")
	MOCK.Pad("PADDRIGHT")
	equal(GetCVar("GamePadCameraYawSpeed"), "1.4", "D-pad right raises Turn Speed by a step")
	MOCK.Pad("PAD4")
	equal(GetCVar("GamePadCameraYawSpeed"), "1.3", "Y puts it back to the default")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	equal(GetCVar("gamepadInvertPitch"), "1", "A on a toggle flips it")
	MOCK.Pad("PADRSHOULDER")
	equal(UI.CurrentPage().section, "Profiles", "RB moves on to the next section")
	MOCK.Pad("PADFORWARD")
	check(not UI.window:IsShown(), "Menu closes the window")

	-- The first open shows the setup guide, once.
	ns.db.welcomed = false
	UI.Toggle()
	check(UI.Setup.Frame():IsShown(), "the first open shows the setup guide")
	UI.Setup.Finish()
	UI.Toggle()
	check(UI.window:IsShown(), "after that it opens as usual")
	UI.Toggle()

	-- Hold L3 + R3 for a second: FamiliarPad opens, once per hold. (Time goes in tenths, as the
	-- ticker reads the pad.)
	local function Wait(seconds)
		for _ = 1, math.floor(seconds * 10 + 0.5) do MOCK.Advance(0.1) end
	end
	MOCK.padState = { stickCount = 2, sticks = { { x = 0, y = 0, len = 0 }, { x = 0, y = 0, len = 0 } },
		buttons = { [9] = true, [10] = true } }
	Wait(0.5)
	check(not UI.window:IsShown(), "half a second: not yet")
	Wait(0.6)
	check(UI.window:IsShown(), "a second: FamiliarPad opens")
	Wait(2)
	check(UI.window:IsShown(), "and stays open while still held")
	MOCK.padState.buttons = {}
	Wait(0.2)
	MOCK.padState.buttons = { [9] = true, [10] = true }
	Wait(1.1)
	check(not UI.window:IsShown(), "let go and hold again: it closes")
	MOCK.padState.buttons = {}
	Wait(0.2)
end
