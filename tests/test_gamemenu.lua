-- The Game Menu's Padline button: it sits under Options and the game's buttons below move down;
-- laid out again it doesn't move twice; A closes the menu with the game's own B and Padline
-- opens once; with the game's controller menus off it clicks Return to Game instead; in a fight
-- the secure button is left alone and still works.

local menu, pool, byText, back

-- A small copy of Forever's Game Menu (gamemenuframe.lua): buttons from a pool, stacked by
-- Layout 36 high with no gap, sections 20 apart, 48 top padding and 34 bottom.
local LIST = { "Options", false, "AddOns", "Edit Mode", "Support", "Macros", false, "Log Out", "Exit Game" }

function BeforeLoad()
	MOCK.geometry = true
	GAMEMENU_OPTIONS, BLIZZARD_STORE = "Options", "Shop"
	menu = CreateFrame("Frame", nil, UIParent)
	menu:SetPoint("CENTER")
	menu:SetSize(256, 400)
	menu:Hide()
	pool, byText = {}, {}
	for _, text in ipairs(LIST) do
		if text then
			local gameButton = CreateFrame("Button", nil, menu)
			gameButton:SetSize(200, 36)
			gameButton:SetText(text)
			table.insert(pool, gameButton)
			byText[text] = gameButton
		end
	end
	menu.buttonPool = { EnumerateActive = function()
		local index = 0
		return function()
			index = index + 1
			return pool[index]
		end
	end }
	function menu:Layout()
		local y, index = -48, 0
		for _, text in ipairs(LIST) do
			if text then
				index = index + 1
				local gameButton = pool[index]
				gameButton:ClearAllPoints()
				gameButton:SetPoint("TOP", self, "TOP", 0, y)
				y = y - 36
			else
				y = y - 20
			end
		end
		self:SetHeight(-y + 34)
	end
	menu:SetScript("OnShow", function(self) self:Layout() end)
	GameMenuFrame = menu
	-- The game's B while its menu is up (Smart Navigation's Back): closes the menu, on the press.
	back = CreateFrame("Button", "InputFunctionBindingButton_PAD2", UIParent)
	back:SetScript("OnClick", function(_, _, down)
		if down then
			menu:Hide()
		end
	end)
end

function Run(ns)
	ns.db.welcomed = true -- (the first open shows the setup guide; that has its own test)
	local UI = ns.UI
	local button = _G.PadlineGameMenu
	check(button ~= nil, "Padline made its Game Menu button at login")
	if not button then
		return
	end
	equal(button:GetParent(), menu, "a direct child of the Game Menu, where the game's cursor finds it")
	equal(button:GetText(), "Padline", "it says Padline")

	local function Near(a, b) return a and b and math.abs(a - b) < 0.5 end
	local function Placed(when)
		check(button:IsShown(), "shown " .. when)
		check(Near(button:GetTop(), byText.Options:GetBottom()), "right under Options " .. when)
		check(Near(byText.AddOns:GetTop(), button:GetBottom() - 20), "AddOns moved down under it " .. when)
		check(Near(byText["Exit Game"]:GetTop(), byText["Log Out"]:GetBottom()), "Log Out and Exit Game still together " .. when)
	end

	menu:Show()
	Placed("when the menu opens")
	local height = menu:GetHeight()
	equal(height, 48 + 36 * 8 + 20 * 2 + 34, "the menu grew by one button")
	equal(button:GetAttribute("type"), "macro", "with the game's controller menus on it presses the game's B")
	equal(button:GetAttribute("macrotext"), UI.GameMenu.BACK, "(down, then up)")

	menu:Layout()
	Placed("laid out again")
	equal(menu:GetHeight(), height, "laid out again, it doesn't grow twice")

	-- A on it: the game's B closes the menu, then Padline opens, once for the press and release.
	MOCK.Advance(1)
	button:Click("LeftButton", true)
	check(not menu:IsShown(), "the press closed the Game Menu the game's own way")
	button:Click("LeftButton", false)
	MOCK.Advance(0.1)
	check(UI.window and UI.window:IsShown(), "Padline opened")
	UI.window:Hide()
	MOCK.Advance(0.1)
	check(not UI.window:IsShown(), "the release didn't open it a second time")

	-- The game's Edit Mode button: Padline's lies over it and opens Padline's Edit Mode (the author, 8 Dec).
	local edit = _G.PadlineGameMenuEditMode
	menu:Show()
	check(edit and edit:IsShown(), "Padline's Edit Mode button shows in the menu")
	check(Near(edit:GetTop(), byText["Edit Mode"]:GetTop()) and Near(edit:GetBottom(), byText["Edit Mode"]:GetBottom()),
		"right over the game's Edit Mode button")
	check(edit:GetFrameLevel() > byText["Edit Mode"]:GetFrameLevel(), "and above it, so the press lands on Padline's")
	MOCK.Advance(1)
	edit:Click("LeftButton", true)
	check(not menu:IsShown(), "the press closes the menu the game's own way")
	MOCK.Advance(0.1)
	check(UI.EditMode.State() ~= nil and UI.EditMode.State().pieces ~= nil, "and Padline's Edit Mode opens")
	UI.EditMode.Leave(true)
	ns.db.layout.gameMenuEditMode = "game"
	menu:Show()
	check(not edit:IsShown(), "The Game's: the game's own Edit Mode button is left uncovered")
	menu:Hide()
	ns.db.layout.gameMenuEditMode = "padline"

	-- Controller menus off: the menu has Return to Game, and the button clicks that.
	local closer = CreateFrame("Button", "TestReturnToGame", menu)
	closer:SetScript("OnClick", function() menu:Hide() end)
	menu.closeButton = closer
	menu:Show()
	equal(button:GetAttribute("type"), "click", "with Return to Game there, it clicks that")
	equal(button:GetAttribute("clickbutton"), closer, "(the menu's own)")
	MOCK.Advance(1)
	button:Click("LeftButton", true)
	check(not menu:IsShown(), "Return to Game closed the menu")
	MOCK.Advance(0.1)
	check(UI.window:IsShown(), "and Padline opened")
	UI.window:Hide()
	menu.closeButton = nil

	-- In a fight: the secure button can't move, show or change; the game's buttons still move.
	MOCK.combat = true
	MOCK.Fire("PLAYER_REGEN_DISABLED")
	menu:Show()
	check(Near(byText.AddOns:GetTop(), button:GetBottom() - 20), "in a fight, AddOns still moves down under it")
	MOCK.Advance(1)
	button:Click("LeftButton", true)
	check(not menu:IsShown(), "in a fight, the press still closes the menu")
	MOCK.Advance(0.1)
	check(UI.window:IsShown(), "and Padline opens (its window isn't secure)")
	UI.window:Hide()
	MOCK.combat = false
	MOCK.Fire("PLAYER_REGEN_ENABLED")
	-- (the game's own names, made here for the test)
	GameMenuFrame, InputFunctionBindingButton_PAD2, GAMEMENU_OPTIONS, BLIZZARD_STORE = nil, nil, nil, nil
end
