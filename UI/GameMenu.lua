-- A FamiliarPad button in the game's Game Menu (Start › Game Menu, or Escape; the one with Options
-- and Log Out), so someone who doesn't know Hold L3 + R3 or /fpad can still find FamiliarPad.
--
-- How the Game Menu works in Forever 1.60.1 (blizzard_gamemenu/shared/gamemenuframe.lua and
-- blizzard_sharedxml/shared/frame/mainmenuframetemplates.lua): each time it shows, InitButtons
-- takes its buttons from a pool and Layout stacks them (36 high, no gap, sections 20 apart).
-- FamiliarPad doesn't add to that list: a button the game's list holds runs its click from the
-- game's own code, and a click handler of an addon's in there would count every button of the
-- menu (Log Out, Exit Game) as touched by an addon. So the button is FamiliarPad's own, a direct
-- child of the menu (the game's controller cursor finds buttons there), placed under Options
-- (or the Shop, if the game shows one) after every Layout, with the game's buttons below moved
-- down to make room.
--
-- Closing the menu: an addon that hides the Game Menu from its own code marks the game's window
-- handling as an addon's, and the game's bars can be blocked in the next fight. So the button is
-- a secure one that closes the menu the game's own way, then FamiliarPad opens:
--   * with the game's controller menus on (FamiliarPad needs the Gamepad setting on, so nearly
--     always): it presses the game's own B (the menu's Back, InputFunctionBindingButton_PAD2);
--   * with them off the menu has a Return to Game button (AddCloseButton), and it clicks that.
-- A secure button can't be shown, moved or changed in a fight, so it is made at login and placed
-- out of a fight; in a fight it stays where it last was and still works, and only the game's own
-- buttons are moved down.

local _, ns = ...

-- Its part (Core/Lifecycle.lua). Each Enable hooks the game's menu and makes the two secure buttons, once,
-- out of a fight (in one, when it ends: a login in a fight too); a menu that loads later
-- (Blizzard_GameMenu) is hooked then, or once its fight is over. (Enable, not Setup: a menu that loaded
-- while FamiliarPad was off is hooked at the next on.)
local part = ns.Part("GameMenu")
local UI = ns.UI

local GameMenu = {}
UI.GameMenu = GameMenu

GameMenu.NAME = "FamiliarPadGameMenu"
GameMenu.EDIT_NAME = "FamiliarPadGameMenuEditMode"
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

-- After the press has closed the game's menu, FamiliarPad opens (once: the press and the release
-- both come through, and a mouse click acts on the release).
local function Open()
	local now = GetTime()
	if now - lastOpen < 0.5 then
		return
	end
	lastOpen = now
	part.After(0, function()
		if not (UI.window and UI.window:IsShown()) then
			UI.Toggle()
		end
	end)
end

-- FamiliarPad Edit Mode, a second button right under FamiliarPad (the author, 8 Dec 9:28 PM CT: lying over the
-- game's own Edit Mode button was buggy; the game's Edit Mode button stays the game's).
local function OpenEditMode()
	local now = GetTime()
	if now - lastEdit < 0.5 then
		return
	end
	lastEdit = now
	part.After(0, function()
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
	button = MakeOne(GameMenu.NAME, "FamiliarPad", menu, Open)
	editButton = MakeOne(GameMenu.EDIT_NAME, "FamiliarPad " .. (type(HUD_EDIT_MODE_MENU) == "string" and HUD_EDIT_MODE_MENU or "Edit Mode"), menu, OpenEditMode)
	return button
end

-- After each Layout of the game's menu: FamiliarPad and FamiliarPad Edit Mode under Options (or the
-- Shop), the rest down.
function GameMenu.Place()
	local menu = _G.GameMenuFrame
	if not menu or not button then
		return
	end
	local line, all = GameButtons(menu)
	if not InCombatLockdown() then
		-- (With the game's Gamepad mode off, FamiliarPad is off: the menu is the game's own.)
		if not line or not part.on then
			button:Hide()
			editButton:Hide()
			return
		end
		local width = line:GetWidth() > 0 and line:GetWidth() or 200
		Aim(menu)
		Aim(menu, editButton)
		button:SetSize(width, GameMenu.HEIGHT)
		button:ClearAllPoints()
		-- (Held to the menu's top, not to a game button: those come from a pool and change.)
		button:SetPoint("TOP", menu, "TOP", 0, line:GetBottom() - menu:GetTop())
		button:Show()
		editButton:SetSize(width, GameMenu.HEIGHT)
		editButton:ClearAllPoints()
		editButton:SetPoint("TOP", button, "BOTTOM")
		editButton:Show()
	end
	if not line or not button:IsShown() then
		return
	end
	for _, gameButton in ipairs(GameMenu.Below(line:GetBottom(), all)) do
		local point, relative, relativePoint, x, y = gameButton:GetPoint(1)
		if point then
			gameButton:ClearAllPoints()
			gameButton:SetPoint(point, relative, relativePoint, x, (y or 0) - 2 * GameMenu.HEIGHT)
		end
	end
	-- (The menu holds a secure button now, so its size can't change in a fight; there the last
	-- button sits 2 points into the bottom edge until the fight ends.)
	if not InCombatLockdown() then
		menu:SetHeight(menu:GetHeight() + 2 * GameMenu.HEIGHT)
	end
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
		part.Hook(menu, "Layout", function() Try("place", GameMenu.Place) end)
	else
		part.HookScript(menu, "OnShow", function() Try("place", GameMenu.Place) end)
	end
end

function part.Enable()
	ns.WhenSafe("game menu hook", function() Try("hook", Hook) end, { kind = "secure" })
end
part.On("ADDON_LOADED", function(_, name)
	if name == "Blizzard_GameMenu" then
		ns.WhenSafe("game menu hook", function() Try("hook", Hook) end, { kind = "secure" })
	end
end)
-- (With Gamepad mode off the menu is the game's own: the two buttons go, after the fight if in one.
-- Its next Layout lays the game's buttons out as the game has them; on again, FamiliarPad's next.)
function part.Disable()
	ns.WhenSafe("game menu buttons off", function()
		if button and not part.on then
			button:Hide()
			editButton:Hide()
		end
	end, { kind = "secure" })
end
