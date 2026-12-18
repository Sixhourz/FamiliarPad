-- FamiliarPad is for the game's Gamepad mode. With that off (Options, Gamepad), FamiliarPad is off, for
-- all intents and purposes (the author, 8 Dec, after its bar stayed up in the top left): no bar, the
-- game's own bar as the game has it, no button taken from the game, no window, no setup guide,
-- the game's own bags, Start menu and cast bar. Turning Gamepad mode on brings it all back as
-- it was. In a fight the bar goes at once and the buttons are handed back when the fight ends.

-- (Written for the Interact Prompt Off, as it was out of the box before 18 Dec: tests/test_prompt.lua
-- has it On.)
function AfterFiles(ns)
	ns.defaults.prompt.on = false
end

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	GamepadMainActionBarFrame = CreateFrame("Frame", nil, UIParent)
	GamepadMainActionBarFrame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 110)
	GamepadMainActionBarFrame:SetSize(656, 202)
	GamepadRadial = CreateFrame("Frame", nil, UIParent)
	GamepadRadial.Background = GamepadRadial:CreateTexture(nil, "OVERLAY")
	GamepadRadial:SetPoint("CENTER", 312, 0)
	GamepadRadial:Hide()
end

local function Wait(seconds)
	for _ = 1, math.floor(seconds * 10 + 0.5) do MOCK.Advance(0.1) end
end

function Run(ns)
	-- (These are the game's own shoulders: FamiliarPad's Targeting off. On: tests/test_targeting.lua.)
	ns.SetOwnTargeting(false)
	local UI, Bar = ns.UI, ns.UI.Bar
	ns.db.welcomed = true
	ns.db.ringLook.startAt = "centre"
	ns.db.cast.show = "padline"
	UI.CastBar.Apply()
	ns.SetBind("LT", "bottom", "idle", { kind = "spell", id = 20154 })

	-- On: as ever.
	check(ns.PadModeOn(), "Gamepad mode on: FamiliarPad is on")
	check(Bar.root:IsShown(), "its bar shows")
	equal(GamepadMainActionBarFrame:GetAlpha(), 0, "the game's bar is see-through")
	equal(ns.BoundButtons(), 2, "and the button FamiliarPad was given is FamiliarPad's, and Start (the Main Menu)")
	GamepadRadial:Show()
	GamepadRadial:GetScript("OnShow")(GamepadRadial)
	local _, _, _, startX = GamepadRadial:GetPoint(1)
	equal(startX, 0, "the Start menu opens where FamiliarPad was told to put it")
	GamepadRadial:Hide()
	SlashCmdList.FAMILIARPAD("")
	check(UI.window:IsShown(), "/fpad opens the window")

	-- The game's Gamepad mode is turned off.
	MOCK.ClearPrinted()
	MOCK.GamepadMode(false)
	check(not ns.PadModeOn(), "Gamepad mode off: FamiliarPad is off")
	check(not Bar.root:IsShown(), "no bar")
	equal(GamepadMainActionBarFrame:GetAlpha(), 1, "the game's bar is the game's again")
	equal(ns.BoundButtons(), 0, "no button is taken from the game")
	equal(GetBindingAction("SHIFT-PAD1", true) or "", "", "its key goes where the game sends it")
	check(not UI.window:IsShown(), "the window closes")
	SlashCmdList.FAMILIARPAD("")
	check(not UI.window:IsShown(), "/fpad doesn't open it")
	check(MOCK.Printed():find("off while the game's Gamepad mode is off", 1, true), "and says why")
	-- (The diagnostics work in both modes: always parts.)
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("check")
	check(not MOCK.Printed():find("off while the game's Gamepad mode is off", 1, true), "/fpad check works with Gamepad mode off")
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("profile")
	check(MOCK.Printed():find("off while the game's Gamepad mode is off", 1, true), "/fpad profile is off with it")
	MOCK.padState = { stickCount = 2, sticks = { { x = 0, y = 0, len = 0 }, { x = 0, y = 0, len = 0 } },
		buttons = { [9] = true, [10] = true } }
	Wait(1.2)
	check(not UI.window:IsShown(), "holding L3 and R3 doesn't either")
	MOCK.padState.buttons = {}
	Wait(0.2)
	ToggleAllBags()
	check(MOCK.gameBagsOpen, "the bag key opens the game's own bags")
	check(not (UI.GameBags.Dress() and UI.GameBags.Dress():IsShown()), "as the game draws them: no frame of FamiliarPad's")
	ToggleAllBags()
	SlashCmdList.FAMILIARPAD("setup")
	check(not (UI.Setup.Frame() and UI.Setup.Frame():IsShown()), "the setup guide doesn't open")
	SlashCmdList.FAMILIARPAD("chat")
	check(not (UI.Chat.Frame() and UI.Chat.Frame():IsShown()), "nor the chat keyboard")
	check(not UI.EditMode.Enter(), "nor Edit Mode")
	GamepadRadial:Show()
	GamepadRadial:GetScript("OnShow")(GamepadRadial)
	_, _, _, startX = GamepadRadial:GetPoint(1)
	equal(startX, 312, "the Start menu is back at the game's own place")
	GamepadRadial:Hide()
	local gameCast = PlayerCastingBarFrame or CastingBarFrame
	if gameCast then
		equal(gameCast:GetAlpha(), 1, "and so is the cast bar")
	end
	-- (Something that would redraw the bar doesn't bring it back.)
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	MOCK.Flush()
	MOCK.EnterCombat()
	MOCK.LeaveCombat()
	check(not Bar.root:IsShown(), "still no bar after a fight")
	equal(GamepadMainActionBarFrame:GetAlpha(), 1, "and the game's bar still shows")

	-- On again: all back.
	MOCK.GamepadMode(true)
	check(ns.PadModeOn() and Bar.root:IsShown(), "Gamepad mode on again: the bar is back")
	equal(GamepadMainActionBarFrame:GetAlpha(), 0, "the game's bar see-through again")
	equal(ns.BoundButtons(), 2, "FamiliarPad's buttons are FamiliarPad's again")
	SlashCmdList.FAMILIARPAD("")
	check(UI.window:IsShown(), "and /fpad opens the window")
	UI.window:Hide()

	-- Turned off in a fight: the bar goes at once; the buttons are handed back after it.
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	check(not Bar.root:IsShown(), "off in a fight: the bar goes at once")
	equal(ns.BoundButtons(), 2, "the buttons can't be handed back in a fight")
	MOCK.LeaveCombat()
	equal(ns.BoundButtons(), 0, "it is when the fight ends")
	equal(GamepadMainActionBarFrame:GetAlpha(), 1, "and the game's bar is the game's")
	MOCK.GamepadMode(true)
	check(Bar.root:IsShown(), "(on again)")

	-- Off and on again in one fight: the game's bar stays see-through; the queued put-back sees the bar on
	-- again at the fight's end and does nothing.
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	MOCK.GamepadMode(true)
	check(Bar.root:IsShown(), "off and on in one fight: the bar shows")
	MOCK.LeaveCombat()
	equal(GamepadMainActionBarFrame:GetAlpha(), 0, "and the game's bar stays see-through after it")
	equal(ns.BoundButtons(), 2, "and the buttons are FamiliarPad's")

	-- The game's Enable Gamepad setting off: the same.
	MOCK.padEnabled = false
	MOCK.Fire("CVAR_UPDATE", "GamePadEnable", "0")
	check(not ns.PadModeOn() and not Bar.root:IsShown(), "Enable Gamepad off: FamiliarPad is off, no bar")
	equal(ns.BoundButtons(), 0, "and no button taken")
	MOCK.padEnabled = nil
	MOCK.Fire("CVAR_UPDATE", "GamePadEnable", "1")
	check(ns.PadModeOn() and Bar.root:IsShown(), "on: back")
	GamepadMainActionBarFrame, GamepadRadial = nil, nil
end
