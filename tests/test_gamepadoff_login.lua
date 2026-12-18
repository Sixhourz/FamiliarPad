-- Logging in with the game's Gamepad mode off: FamiliarPad starts off. Nothing of it shows, no
-- button is taken, and the setup guide waits for Gamepad mode instead of opening by itself.

-- (Written for the Interact Prompt Off, as it was out of the box before 18 Dec: tests/test_prompt.lua
-- has it On.)
function AfterFiles(ns)
	ns.defaults.prompt.on = false
end

function BeforeLoad()
	MOCK.geometry = true
	MOCK.gamepadMode = false
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	GamepadMainActionBarFrame = CreateFrame("Frame", nil, UIParent)
	GamepadMainActionBarFrame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 110)
	GamepadMainActionBarFrame:SetSize(656, 202)
end

function Run(ns)
	-- (These are the game's own shoulders: FamiliarPad's Targeting off. On: tests/test_targeting.lua.)
	ns.SetOwnTargeting(false)
	local UI, Bar = ns.UI, ns.UI.Bar
	check(not ns.PadModeOn(), "logged in with Gamepad mode off: FamiliarPad is off")
	-- (The bar is a part: with Gamepad mode off at login it isn't even made, its login handler waits for on.)
	check(not (Bar.root and Bar.root:IsShown()), "no bar")
	equal(GamepadMainActionBarFrame:GetAlpha() or 1, 1, "the game's bar is left as it is")
	ns.SetBind("LT", "bottom", "idle", { kind = "spell", id = 20154 })
	equal(ns.BoundButtons(), 0, "a bind made now takes no button yet")
	MOCK.Fire("PLAYER_ENTERING_WORLD", true, false)
	MOCK.Advance(UI.WELCOME_DELAY + 1)
	check(not (UI.Setup.Frame() and UI.Setup.Frame():IsShown()), "the setup guide doesn't open by itself")
	check(not ns.db.welcomed, "and is still owed")
	check(not ns.db.nameplates.started, "the nameplate start values aren't set")

	MOCK.GamepadMode(true)
	check(ns.PadModeOn() and Bar.root:IsShown(), "Gamepad mode turned on: the bar shows")
	equal(GamepadMainActionBarFrame:GetAlpha(), 0, "in place of the game's")
	equal(ns.BoundButtons(), 2, "and the bind takes its button (and Start, the Main Menu)")
	check(ns.db.nameplates.started, "the nameplate start values are set now, the first time it is on")
	MOCK.Advance(UI.WELCOME_DELAY + 1)
	check(UI.Setup.Frame() and UI.Setup.Frame():IsShown(), "and the setup guide opens, a few seconds later")
	GamepadMainActionBarFrame = nil
end
