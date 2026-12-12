-- Game/: which of the game's windows has the pad (the game's controls manager, GamepadMode's
-- FrameControlsManager), its pop-ups, and the game's own pad screens. Read only: FamiliarPad never
-- opens, closes, hides or marks a game window (CLAUDE.md rule 11).
--   Game.Mode()             the game's GamepadMode table, or nil
--   Game.FocusManager()     its FrameControlsManager, or nil
--   Game.Focused()          the window the game gives the pad to now, or nil
--   Game.ShownFrames()      the manager's list of shown windows (a table, maybe empty), or nil
--   Game.UIFocused()        the manager's isUIFocused (false: Select gave the pad back to the world), or nil
--   Game.Popups()           the pop-ups the game shows now (a list, maybe empty)
--   Game.ModifierDown(side) "LT" / "RT": the game's own answer to "is this trigger held", or nil if it can't say
--   Game.WindowUp()         whether any window of the game's has the pad (ns.GameWindowUp, Core/Press.lua's gate)

local _, ns = ...
local Game = ns.Game

function Game.Mode()
	return Game.Expect("GamepadMode", rawget(_G, "GamepadMode"))
end

function Game.FocusManager()
	local mode = Game.Mode()
	return mode and Game.Expect("GamepadMode.FrameControlsManager", mode.FrameControlsManager) or nil
end

function Game.Focused()
	local fcm = Game.FocusManager()
	return fcm and fcm.focusedFrame or nil
end

function Game.ShownFrames()
	local fcm = Game.FocusManager()
	local shown = fcm and fcm.shownFrames
	return type(shown) == "table" and shown or nil
end

function Game.UIFocused()
	local fcm = Game.FocusManager()
	if not fcm then
		return nil
	end
	return fcm.isUIFocused
end

function Game.Popups()
	local mode = Game.Mode()
	local handler = mode and mode.PopupHandler
	local popups = type(handler) == "table" and handler.visiblePopups
	return type(popups) == "table" and popups or {}
end

function Game.ModifierDown(side)
	local mode = Game.Mode()
	local ask = mode and (side == "LT" and mode.IsLeftModifierDown or mode.IsRightModifierDown)
	if type(ask) ~= "function" then
		return nil
	end
	return ask()
end

-- (The game's own pad screens with no window of the controls manager: Edit Mode, its Bind and Edit
-- Action Bar, its HUD mode (gamepadhudmode.xml 8126915) and the Start wheel (gamepadradial.xml 8131544).)
local PAD_SCREENS = { "EditModeManagerFrame", "GamepadActionBarEditFrame", "GamepadHudMode", "GamepadRadial" }
function Game.WindowUp()
	local fcm = Game.FocusManager()
	if fcm then
		if Game.Shown(fcm.focusedFrame) then
			return true
		end
		for _, frame in ipairs(type(fcm.shownFrames) == "table" and fcm.shownFrames or {}) do
			if Game.Shown(frame) then
				return true
			end
		end
	end
	for _, frame in ipairs(Game.Popups()) do
		if Game.Shown(frame) then
			return true
		end
	end
	for _, name in ipairs(PAD_SCREENS) do
		if Game.Shown(rawget(_G, name)) then
			return true
		end
	end
	return false
end
