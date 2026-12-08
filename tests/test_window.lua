-- The window: opens with /padline, every page passes the layout check at the Deck's size,
-- 1080p and ultrawide, the pad moves along the rail and changes a setting, Y puts it back.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.cvarValues.GamePadCameraYawSpeed = "1.3"
	MOCK.cvarValues.gamepadInvertPitch = "0"
end

local SIZES = { { 1280, 800 }, { 1920, 1080 }, { 3440, 1440 } }

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true -- (the first open is the setup guide: tests/test_setup.lua)
	SlashCmdList.PADLINE("")
	check(UI.window and UI.window:IsShown(), "/padline opens the window")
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
		end
	end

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

	-- Hold L3 + R3 for a second: Padline opens, once per hold. (Time goes in tenths, as the
	-- ticker reads the pad.)
	local function Wait(seconds)
		for _ = 1, math.floor(seconds * 10 + 0.5) do MOCK.Advance(0.1) end
	end
	MOCK.padState = { stickCount = 2, sticks = { { x = 0, y = 0, len = 0 }, { x = 0, y = 0, len = 0 } },
		buttons = { [9] = true, [10] = true } }
	Wait(0.5)
	check(not UI.window:IsShown(), "half a second: not yet")
	Wait(0.6)
	check(UI.window:IsShown(), "a second: Padline opens")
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
