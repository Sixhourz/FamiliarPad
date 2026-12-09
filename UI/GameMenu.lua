-- A Padline button in the game's Game Menu (Start › Game Menu, or Escape; the one with Options
-- and Log Out), so someone who doesn't know Hold L3 + R3 or /padline can still find Padline.
--
-- How the Game Menu works in Forever 1.60.1 (blizzard_gamemenu/shared/gamemenuframe.lua and
-- blizzard_sharedxml/shared/frame/mainmenuframetemplates.lua): each time it shows, InitButtons
-- takes its buttons from a pool and Layout stacks them (36 high, no gap, sections 20 apart).
-- Padline doesn't add to that list: a button the game's list holds runs its click from the
-- game's own code, and a click handler of an addon's in there would count every button of the
-- menu (Log Out, Exit Game) as touched by an addon. So the button is Padline's own, a direct
-- child of the menu (the game's controller cursor finds buttons there), placed under Options
-- (or the Shop, if the game shows one) after every Layout, with the game's buttons below moved
-- down to make room.
--
-- Closing the menu: an addon that hides the Game Menu from its own code marks the game's window
-- handling as an addon's, and the game's bars can be blocked in the next fight. So the button is
-- a secure one that closes the menu the game's own way, then Padline opens:
--   * with the game's controller menus on (Padline needs the Gamepad setting on, so nearly
--     always): it presses the game's own B (the menu's Back, InputFunctionBindingButton_PAD2);
--   * with them off the menu has a Return to Game button (AddCloseButton), and it clicks that.
-- A secure button can't be shown, moved or changed in a fight, so it is made at login and placed
-- out of a fight; in a fight it stays where it last was and still works, and only the game's own
-- buttons are moved down.

local _, ns = ...
local UI = ns.UI

local GameMenu = {}
UI.GameMenu = GameMenu

GameMenu.NAME = "PadlineGameMenu"
GameMenu.EDIT_NAME = "PadlineGameMenuEditMode"
GameMenu.HEIGHT = 36 -- MainMenuFrameButtonTemplate (mainmenuframetemplates.xml); the game's buttons stack with no gap
GameMenu.BACK = "/click InputFunctionBindingButton_PAD2 LeftButton 1\n/click InputFunctionBindingButton_PAD2 LeftButton 0"

local button, editButton
local lastOpen, lastEdit = -1, -1

local function Try(what, fn, ...)
	local ok, problem = pcall(fn, ...)
	if not ok then
		ns.Log("error", "game menu %s: %s", what, tostring(problem))
	end
end

-- The game's Options and Shop buttons in the menu, and every button of its pool.
local function GameButtons(menu)
	local line, all = nil, {}
	local pool = menu.buttonPool
	if pool and pool.EnumerateActive then
		for gameButton in pool:EnumerateActive() do
			table.insert(all, gameButton)
			local text = gameButton.GetText and gameButton:GetText()
			if (text == GAMEMENU_OPTIONS or text == BLIZZARD_STORE) and gameButton:GetBottom()
				and (not line or gameButton:GetBottom() < line:GetBottom()) then
				line = gameButton
			end
		end
	end
	return line, all
end

-- (Pure) the buttons that sit below a line (their top at or under its bottom), to move down.
function GameMenu.Below(lineBottom, buttons)
	local out = {}
	for _, gameButton in ipairs(buttons) do
		local top = gameButton:GetTop()
		if top and lineBottom and top <= lineBottom + 1 then
			table.insert(out, gameButton)
		end
	end
	return out
end

-- How the button closes the menu, set out of a fight: the game's B, or its Return to Game.
local function Aim(menu, which)
	which = which or button
	local back = menu.closeButton
	if back and back.Click then
		which:SetAttribute("type", "click")
		which:SetAttribute("clickbutton", back)
		which:SetAttribute("macrotext", nil)
	else
		which:SetAttribute("type", "macro")
		which:SetAttribute("macrotext", GameMenu.BACK)
		which:SetAttribute("clickbutton", nil)
	end
end

-- After the press has closed the game's menu, Padline opens (once: the press and the release
-- both come through, and a mouse click acts on the release).
local function Open()
	local now = GetTime()
	if now - lastOpen < 0.5 then
		return
	end
	lastOpen = now
	C_Timer.After(0, function()
		if not (UI.window and UI.window:IsShown()) then
			UI.Toggle()
		end
	end)
end

-- The game's Edit Mode button opens Padline's Edit Mode instead (the author, 8 Dec). The game's button
-- isn't touched (its click is the game's own code); Padline's own button, made the same way as
-- the Padline button, lies over it, a level up, so the press lands on Padline's. Edit Mode's page
-- has a row to give the game's button back (the game's Edit Mode is still where the game's
-- pieces are sized).
local function OpenEditMode()
	local now = GetTime()
	if now - lastEdit < 0.5 then
		return
	end
	lastEdit = now
	C_Timer.After(0, function()
		if UI.EditMode and UI.EditMode.Enter then
			UI.EditMode.Enter()
		end
	end)
end

local function MakeOne(name, text, menu, postClick)
	local ok, made = pcall(CreateFrame, "Button", name, menu, "MainMenuFrameButtonTemplate,SecureActionButtonTemplate")
	local one = ok and made or CreateFrame("Button", name, menu, "SecureActionButtonTemplate")
	one:SetSize(200, GameMenu.HEIGHT)
	one:SetText(text)
	-- (The press acts whatever the game's key-down setting says; a mouse click or the game's
	-- cursor acts on the release, SecureActionButton_OnClick.)
	one:RegisterForClicks("AnyDown", "AnyUp")
	one:SetAttribute("useOnKeyDown", true)
	one:SetScript("PostClick", postClick)
	Aim(menu, one)
	one:Hide()
	return one
end

function GameMenu.Make()
	local menu = _G.GameMenuFrame
	if button or not menu or InCombatLockdown() then
		return button
	end
	button = MakeOne(GameMenu.NAME, "Padline", menu, Open)
	editButton = MakeOne(GameMenu.EDIT_NAME, type(HUD_EDIT_MODE_MENU) == "string" and HUD_EDIT_MODE_MENU or "Edit Mode", menu, OpenEditMode)
	editButton:SetFrameLevel((menu:GetFrameLevel() or 1) + 10)
	return button
end

-- The game's Edit Mode button in the menu, if it shows one.
local function GameEditButton(all)
	local label = type(HUD_EDIT_MODE_MENU) == "string" and HUD_EDIT_MODE_MENU or "Edit Mode"
	for _, gameButton in ipairs(all) do
		if gameButton.GetText and gameButton:GetText() == label then
			return gameButton
		end
	end
end

-- After each Layout of the game's menu: the button under Options (or the Shop), the rest down.
function GameMenu.Place()
	local menu = _G.GameMenuFrame
	if not menu or not button then
		return
	end
	local line, all = GameButtons(menu)
	if not InCombatLockdown() then
		-- (With the game's Gamepad mode off, Padline is off: the menu is the game's own.)
		if not line or not ns.Active() then
			button:Hide()
			return
		end
		Aim(menu)
		button:SetSize(line:GetWidth() > 0 and line:GetWidth() or 200, GameMenu.HEIGHT)
		button:ClearAllPoints()
		-- (Held to the menu's top, not to a game button: those come from a pool and change.)
		button:SetPoint("TOP", menu, "TOP", 0, line:GetBottom() - menu:GetTop())
		button:Show()
	end
	if not line or not button:IsShown() then
		return
	end
	for _, gameButton in ipairs(GameMenu.Below(line:GetBottom(), all)) do
		local point, relative, relativePoint, x, y = gameButton:GetPoint(1)
		if point then
			gameButton:ClearAllPoints()
			gameButton:SetPoint(point, relative, relativePoint, x, (y or 0) - GameMenu.HEIGHT)
		end
	end
	-- (The menu holds a secure button now, so its size can't change in a fight; there the last
	-- button sits 2 points into the bottom edge until the fight ends.)
	if not InCombatLockdown() then
		menu:SetHeight(menu:GetHeight() + GameMenu.HEIGHT)
		GameMenu.PlaceEditMode(all)
	end
end

-- Padline's Edit Mode button over the game's, when Edit Mode's page says so. Out of a fight only.
function GameMenu.PlaceEditMode(all)
	local menu = _G.GameMenuFrame
	if not (menu and editButton) or InCombatLockdown() then
		return
	end
	local gameEdit = GameEditButton(all or select(2, GameButtons(menu)))
	if not gameEdit or not ns.Active() or ns.db.layout.gameMenuEditMode == "game" or not gameEdit:GetTop() then
		editButton:Hide()
		return
	end
	Aim(menu, editButton)
	editButton:SetSize(gameEdit:GetWidth() > 0 and gameEdit:GetWidth() or 200, GameMenu.HEIGHT)
	editButton:ClearAllPoints()
	editButton:SetPoint("TOP", menu, "TOP", 0, gameEdit:GetTop() - menu:GetTop())
	editButton:Show()
end

local hooked = false
local function Hook()
	local menu = _G.GameMenuFrame
	if hooked or not menu or InCombatLockdown() then
		return
	end
	hooked = true
	GameMenu.Make()
	if menu.Layout then
		hooksecurefunc(menu, "Layout", function() Try("place", GameMenu.Place) end)
	else
		menu:HookScript("OnShow", function() Try("place", GameMenu.Place) end)
	end
end

ns.On("PLAYER_LOGIN", function() Try("hook", Hook) end)
ns.On("ADDON_LOADED", function(_, name)
	if name == "Blizzard_GameMenu" then
		Try("hook", Hook)
	end
end)
ns.On("PLAYER_REGEN_ENABLED", function() Try("hook", Hook) end)
