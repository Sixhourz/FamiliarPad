-- The key owner sleeps with the game's Gamepad mode off (Core/KeyOwner.lua, the lifecycle's step 5): nothing
-- of FamiliarPad's is bound at any level; a claim made while asleep is kept, not written; on again every
-- claim is written as it stands. In a fight both wait for its end, and off and on again in the same fight
-- leaves the keys as they are.

function Run(ns)
	local K = ns.KeyOwner
	local function Bound(key)
		return GetBindingAction(key, true) or ""
	end
	local button = CreateFrame("Button", "FamiliarPadTestKeys", UIParent)
	local game = CreateFrame("Frame")
	K.Click("test", "modal", game, "PADDUP", "FamiliarPadTestKeys")
	K.Command("test feature", "feature", game, "PADDDOWN", "JUMP")
	equal(Bound("PADDUP"), "CLICK FamiliarPadTestKeys:LeftButton", "(a modal key bound)")

	MOCK.GamepadMode(false)
	check(K.Asleep(), "Gamepad mode off: the key owner sleeps")
	equal(Bound("PADDUP"), "", "no key of FamiliarPad's bound: the modal one")
	equal(Bound("PADDDOWN"), "", "nor a feature's")
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("keys")
	contains(MOCK.Printed(), "asleep (the game's Gamepad mode is off: every key the game's)", "/fpad keys works with Gamepad mode off and says the owner sleeps")
	K.Click("test", "modal", game, "PADDLEFT", "FamiliarPadTestKeys")
	equal(Bound("PADDLEFT"), "", "a claim made while asleep: not written")
	MOCK.GamepadMode(true)
	check(not K.Asleep(), "on again: awake")
	equal(Bound("PADDUP"), "CLICK FamiliarPadTestKeys:LeftButton", "every claim written again")
	equal(Bound("PADDLEFT"), "CLICK FamiliarPadTestKeys:LeftButton", "the one made while asleep too")
	equal(Bound("PADDDOWN"), "JUMP", "and the feature's")

	-- In a fight: the release waits for its end.
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	equal(Bound("PADDUP"), "CLICK FamiliarPadTestKeys:LeftButton", "off in a fight: the keys can't be let go yet")
	MOCK.LeaveCombat()
	equal(Bound("PADDUP"), "", "at the fight's end they are")
	MOCK.EnterCombat()
	MOCK.GamepadMode(true)
	equal(Bound("PADDUP"), "", "on in a fight: written at its end")
	MOCK.LeaveCombat()
	equal(Bound("PADDUP"), "CLICK FamiliarPadTestKeys:LeftButton", "(written)")
	-- Off and on again in the same fight: the keys as they are.
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	MOCK.GamepadMode(true)
	MOCK.LeaveCombat()
	check(not K.Asleep() and Bound("PADDUP") == "CLICK FamiliarPadTestKeys:LeftButton", "off and on in one fight: the keys as they were")

	K.Clear("test", game)
	K.Clear("test feature", game)
	button:Hide()
	_G.FamiliarPadTestKeys = nil
end
