-- The Game Menu's FamiliarPad button: it sits under Options and the game's buttons below move down;
-- laid out again it doesn't move twice; A closes the menu with the game's own B and FamiliarPad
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
	local button = _G.FamiliarPadGameMenu
	check(button ~= nil, "FamiliarPad made its Game Menu button at login")
	if not button then
		return
	end
	equal(button:GetParent(), menu, "a direct child of the Game Menu, where the game's cursor finds it")
	equal(button:GetText(), "FamiliarPad", "it says FamiliarPad")

	local function Near(a, b) return a and b and math.abs(a - b) < 0.5 end
	local function Placed(when)
		check(button:IsShown(), "shown " .. when)
		check(Near(button:GetTop(), byText.Options:GetBottom()), "right under Options " .. when)
		local edit = _G.FamiliarPadGameMenuEditMode
		check(edit and edit:IsShown() and Near(edit:GetTop(), button:GetBottom()), "FamiliarPad Edit Mode right under it " .. when)
		check(edit and Near(byText.AddOns:GetTop(), edit:GetBottom() - 20), "AddOns moved down under both " .. when)
		check(Near(byText["Exit Game"]:GetTop(), byText["Log Out"]:GetBottom()), "Log Out and Exit Game still together " .. when)
	end

	menu:Show()
	Placed("when the menu opens")
	local height = menu:GetHeight()
	equal(height, 48 + 36 * 9 + 20 * 2 + 34, "the menu grew by two buttons")
	equal(button:GetAttribute("type"), "macro", "with the game's controller menus on it presses the game's B")
	equal(button:GetAttribute("macrotext"), UI.GameMenu.BACK, "(down, then up)")

	menu:Layout()
	Placed("laid out again")
	equal(menu:GetHeight(), height, "laid out again, it doesn't grow twice")

	-- A on it: the game's B closes the menu, then FamiliarPad opens, once for the press and release.
	MOCK.Advance(1)
	button:Click("LeftButton", true)
	check(not menu:IsShown(), "the press closed the Game Menu the game's own way")
	button:Click("LeftButton", false)
	MOCK.Advance(0.1)
	check(UI.window and UI.window:IsShown(), "FamiliarPad opened")
	UI.window:Hide()
	MOCK.Advance(0.1)
	check(not UI.window:IsShown(), "the release didn't open it a second time")

	-- FamiliarPad Edit Mode under FamiliarPad (the author, 8 Dec 9:28 PM CT: not over the game's Edit Mode button).
	local edit = _G.FamiliarPadGameMenuEditMode
	menu:Show()
	equal(edit:GetText(), "FamiliarPad Edit Mode", "it says FamiliarPad Edit Mode")
	check(not Near(edit:GetTop(), byText["Edit Mode"]:GetTop()), "not over the game's Edit Mode button")
	MOCK.Advance(1)
	edit:Click("LeftButton", true)
	check(not menu:IsShown(), "the press closes the menu the game's own way")
	MOCK.Advance(0.1)
	check(UI.EditMode.State() ~= nil and UI.EditMode.State().pieces ~= nil, "and FamiliarPad's Edit Mode opens")
	UI.EditMode.Leave(true)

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
	check(UI.window:IsShown(), "and FamiliarPad opened")
	UI.window:Hide()
	menu.closeButton = nil

	-- In a fight: the secure button can't move, show or change; the game's buttons still move.
	ERR_NOT_IN_COMBAT = "You can't do that while in combat"
	local errors = {}
	UIErrorsFrame = { AddMessage = function(_, text) table.insert(errors, text) end }
	MOCK.combat = true
	MOCK.Fire("PLAYER_REGEN_DISABLED")
	menu:Show()
	check(Near(byText.AddOns:GetTop(), _G.FamiliarPadGameMenuEditMode:GetBottom() - 20), "in a fight, AddOns still moves down under both")
	MOCK.Advance(1)
	button:Click("LeftButton", true)
	check(not menu:IsShown(), "in a fight, the press still closes the menu")
	MOCK.Advance(0.1)
	-- (Redesign group 1, promise 9: FamiliarPad doesn't open in a fight. The game's own words show in
	-- its red error line, and nothing is queued.)
	check(not UI.window:IsShown(), "and FamiliarPad doesn't open in a fight")
	equal(errors[#errors], ERR_NOT_IN_COMBAT, "the game's own words say why, in its error line")
	MOCK.combat = false
	MOCK.Fire("PLAYER_REGEN_ENABLED")
	-- (the game's own names, made here for the test)
	GameMenuFrame, InputFunctionBindingButton_PAD2, GAMEMENU_OPTIONS, BLIZZARD_STORE = nil, nil, nil, nil
	UIErrorsFrame, ERR_NOT_IN_COMBAT = nil, nil
end
