-- The ledger (Core/Ledger.lua, the lifecycle's step 5): the game settings FamiliarPad holds, kept in the
-- account's saved file. A hold keeps the game's value; letting go puts it back; Gamepad mode off puts the
-- game's back and remembers FamiliarPad's (with the player's changes made while on), on writes it again
-- over what the game has then. An older saved file's before-values move into it (Core/Upgrade.lua step 3),
-- taken as still held. Here the login is with Gamepad mode on; with it off: tests/test_ledger_off.lua.

function BeforeLoad()
	-- (A file of settings step 2, saved while on: FamiliarPad's start values and stick keys in the game.)
	FamiliarPadDB = { version = 2, welcomed = true, stickButtonsBefore = "0", emulateBefore = { GamePadEmulateCtrl = "PADLSHOULDER" },
		nameplates = { started = true, before = { nameplateShowAll = "0" } } }
	MOCK.cvarValues.nameplateShowAll = "1"
	MOCK.cvarValues.GamePadStickAxisButtons = "1"
	MOCK.cvarValues.GamePadCameraYawSpeed = "1.5"
	MOCK.cvarValues.GamePadEmulateCtrl = "none"
	MOCK.cvarValues.TwinCharSetting, MOCK.cvarValues.TwinSecureSetting = "a", "1"
	MOCK.cvarInfo.TwinCharSetting = { character = true }
	MOCK.cvarInfo.TwinSecureSetting = { secure = true }
end

function Run(ns)
	local held = ns.db.held
	-- The older file's before-values, moved.
	equal(held.nameplateShowAll and held.nameplateShowAll.before, "0", "an older file: the nameplates' game value is in the ledger")
	equal(held.GamePadStickAxisButtons and held.GamePadStickAxisButtons.before, "0", "and the ring sticks'")
	local ctrl = held.GamePadEmulateCtrl
	check(ctrl and ctrl.before == "PADLSHOULDER" and ctrl.by.shoulders or GetCVar("GamePadEmulateCtrl") == "PADLSHOULDER",
		"and the shoulders' stand-in key (held, or given back at login with the shoulders the game's)")
	check(ns.db.stickButtonsBefore == nil and ns.db.nameplates.before == nil and ns.db.emulateBefore == nil, "the old places are gone")
	equal(GetCVar("nameplateShowAll"), "1", "on at login: FamiliarPad's value stays")

	-- A hold and its release.
	ns.Hold("test", "GamePadCameraYawSpeed", "0")
	equal(GetCVar("GamePadCameraYawSpeed"), "0", "a hold writes FamiliarPad's value")
	equal(held.GamePadCameraYawSpeed.before, "1.5", "and keeps the game's")
	ns.Hold("other", "GamePadCameraYawSpeed", "0")
	ns.Release("test", "GamePadCameraYawSpeed")
	equal(GetCVar("GamePadCameraYawSpeed"), "0", "let go by one of two: still held")
	ns.Release("other", "GamePadCameraYawSpeed")
	equal(GetCVar("GamePadCameraYawSpeed"), "1.5", "let go by the last: the game's value is back")
	equal(held.GamePadCameraYawSpeed, nil, "and the ledger forgets it")

	-- Gamepad mode off and on.
	SetCVar("nameplateShowAll", "2") -- (the player changes it on the Nameplates page while on)
	MOCK.GamepadMode(false)
	equal(GetCVar("nameplateShowAll"), "0", "Gamepad mode off: the game's value is back")
	equal(GetCVar("GamePadStickAxisButtons"), "0", "the ring sticks' too")
	SetCVar("nameplateShowAll", "3") -- (changed in the game's own options while off)
	MOCK.GamepadMode(true)
	equal(GetCVar("nameplateShowAll"), "2", "on again: FamiliarPad's value as the player left it")
	equal(held.nameplateShowAll.before, "3", "and the game's is the one it had while off")
	MOCK.GamepadMode(false)
	equal(GetCVar("nameplateShowAll"), "3", "off again: that one back")
	MOCK.GamepadMode(true)

	-- Where the game keeps a setting (C_CVar.GetCVarInfo): one kept for the character in the character's file.
	ns.Hold("test", "TwinCharSetting", "b")
	check(ns.char.held.TwinCharSetting and ns.db.held.TwinCharSetting == nil, "a setting the game keeps for the character: in the character's file")
	ns.Release("test", "TwinCharSetting")
	equal(GetCVar("TwinCharSetting"), "a", "(let go: back)")
	contains(table.concat(ns.HeldLines(), "; "), "nameplateShowAll (nameplates): the game keeps it for the account; in the account's file",
		"/fpad check lists each held setting and where the game keeps it")

	-- A secure setting isn't written in a fight: it waits for the fight's end.
	MOCK.EnterCombat()
	ns.Hold("test", "TwinSecureSetting", "0")
	equal(GetCVar("TwinSecureSetting"), "1", "a secure setting held in a fight: not written yet")
	MOCK.LeaveCombat()
	equal(GetCVar("TwinSecureSetting"), "0", "written at the fight's end")
	MOCK.EnterCombat()
	ns.Release("test", "TwinSecureSetting")
	equal(GetCVar("TwinSecureSetting"), "0", "let go in a fight: still FamiliarPad's")
	MOCK.LeaveCombat()
	equal(GetCVar("TwinSecureSetting"), "1", "the game's at the fight's end")
	equal(#MOCK.cvarRefused, 0, "no secure setting written in a fight")

	-- The nameplate values aren't written in a fight either (as Start never was); off in a fight and on again
	-- in the same fight: the game's "before" untouched, FamiliarPad's value still in the game.
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	equal(GetCVar("nameplateShowAll"), "2", "off in a fight: the nameplate values wait")
	MOCK.GamepadMode(true)
	MOCK.LeaveCombat()
	equal(GetCVar("nameplateShowAll"), "2", "on again in the same fight: FamiliarPad's value still")
	equal(held.nameplateShowAll.before, "3", "and the game's before untouched")
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	MOCK.LeaveCombat()
	equal(GetCVar("nameplateShowAll"), "3", "off in a fight: the game's value at its end")
	MOCK.GamepadMode(true)
	equal(GetCVar("nameplateShowAll"), "2", "(on again)")
	-- (The camera's hold writes at once in a fight, as it always did.)
	MOCK.EnterCombat()
	ns.CameraHold("test", true)
	equal(GetCVar("GamePadCameraYawSpeed"), "0", "the camera held in a fight: at once")
	ns.CameraHold("test", false)
	MOCK.LeaveCombat()
	equal(GetCVar("GamePadCameraYawSpeed"), "1.5", "(let go)")

	-- Put Back the Game's Values: the nameplates let go.
	ns.PutBackNameplates()
	equal(GetCVar("nameplateShowAll"), "3", "Put Back: the game's value")
	equal(held.nameplateShowAll, nil, "no longer held")
	MOCK.cvarValues.TwinCharSetting, MOCK.cvarValues.TwinSecureSetting = nil, nil
	MOCK.cvarInfo.TwinCharSetting, MOCK.cvarInfo.TwinSecureSetting = nil, nil
end
