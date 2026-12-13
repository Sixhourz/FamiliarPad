-- The game's controls manager when Select gives the pad back to the world with a window open (ForeverTwin's
-- engine/focus.lua, held to the game's framecontrolsmanager.lua 7375357 by its tests/test_focus.lua):
-- focusedFrame and shownFrames stay, isUIFocused goes false. What FamiliarPad's gate (Game.WindowUp) says
-- then. Read in the game's code, not seen in the game (docs/facts/window-list.md).

function BeforeLoad()
	MOCK.UseFocusManager()
end

function Run(ns)
	local Game = ns.Game
	local fcm = GamepadMode.FrameControlsManager
	local bag = MOCK.guard.Own(CreateFrame("Frame", nil, UIParent))
	fcm:FrameShown(bag)
	equal(Game.Focused(), bag, "a window open: it has the pad")
	equal(Game.UIFocused(), true, "and the manager says the window has it")
	check(Game.WindowUp(), "the gate: a game window is up")
	fcm:ToggleUIFocus()
	equal(Game.UIFocused(), false, "Select: the manager says the world has the pad")
	equal(Game.Focused(), bag, "but the window stays the focused one")
	check(Game.WindowUp(), "Select gave the pad to the world: Game.WindowUp still says yes")
	bag:Hide()
	fcm:FrameHidden(bag)
	check(not Game.WindowUp(), "the window closed: no game window is up")
	GamepadMode.FrameControlsManager = nil
end
