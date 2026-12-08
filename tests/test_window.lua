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
	equal(UI.CurrentPage().section, "Keybindings", "RB moves on to the next section with pages (round to the first)")
	MOCK.Pad("PADFORWARD")
	check(not UI.window:IsShown(), "Menu closes the window")
end
