-- The recorder: with Debug on, the log gets the full picture (who has each pad button), every
-- pad button going down and up read from the pad itself, the sticks, and what the game's
-- Interact looks at. Off, nothing is listened to or read.

function Run(ns)
	equal(#FamiliarPadDB.debug.lines, 0, "off: nothing kept")
	MOCK.padState = { stickCount = 2, sticks = { { x = 0, y = 0, len = 0 }, { x = 0, y = 0, len = 0 } }, buttons = { false, false, false, false } }
	C_GamePad.ButtonBindingToIndex = C_GamePad.ButtonBindingToIndex or function() return nil end
	local real = C_GamePad.ButtonBindingToIndex
	C_GamePad.ButtonBindingToIndex = function(key)
		if key == "PAD3" then return 2 end
		return real(key)
	end
	-- (The game's own Bind frame, written down only: actionbareditframe.lua.)
	GamepadActionBarEditFrame = CreateFrame("Frame")
	function GamepadActionBarEditFrame:BindSpell() self:Show() end
	-- (The game's Lua error window, Blizzard_ScriptErrorsFrame.lua: one error already in it.)
	ScriptErrorsFrame = CreateFrame("Frame")
	ScriptErrorsFrame.errorData = { { message = "Interface/AddOns/Goldwright/Core/Init.lua:12: attempt to index nil", count = 2 } }
	function ScriptErrorsFrame:DisplayMessageInternal(message) self:Show() end
	SlashCmdList.FAMILIARPAD("debug")
	contains(ns.LogText(), "the game's error window had: Interface/AddOns/Goldwright/Core/Init.lua:12: attempt to index nil · file Goldwright/Core/Init.lua · 2 times",
		"an error already in the game's window is written down, with its file")
	ScriptErrorsFrame:DisplayMessageInternal("Interface/AddOns/TradeSkillMaster/Core/Lib.lua:5: bad argument\n[string]:1: in function", 0)
	contains(ns.LogText(), "the game's error window: Interface/AddOns/TradeSkillMaster/Core/Lib.lua:5: bad argument · file TradeSkillMaster/Core/Lib.lua",
		"a new one: its first line and its file")
	rawset(_G, "ScriptErrorsFrame", nil)
	GamepadActionBarEditFrame:BindSpell(635)
	contains(ns.LogText(), "game's Bind: BindSpell 635 · its frame shown true · page", "the game's Bind is written down, with its page and set")
	rawset(_G, "GamepadActionBarEditFrame", nil)
	local text = ns.LogText()
	contains(text, "Debug turned on", "turning Debug on writes the full picture")
	contains(text, "key PAD3", "with a line for each pad button")
	contains(text, "interact: target=none", "and what the game's Interact looks at")
	contains(text, "game: ", "and the game's settings")
	equal(GetCVar("scriptErrors"), "1", "Lua errors are shown while Debug is on")

	-- A press read from the pad itself.
	local function Frame()
		local tick = ns.recorder:GetScript("OnUpdate")
		if tick then
			tick(ns.recorder, 0.016)
		end
	end
	Frame()
	MOCK.padState.buttons[3] = true
	Frame()
	contains(ns.LogText(), "PAD3 DOWN", "a button going down is written")
	contains(ns.LogText(), "interact at that press", "and for the Interact button, what the game saw")
	MOCK.padState.buttons[3] = false
	Frame()
	contains(ns.LogText(), "PAD3 up", "and coming up")
	MOCK.padState.sticks[2] = { x = 0.8, y = 0, len = 0.8 }
	Frame()
	contains(ns.LogText(), "stick 2 out", "a stick leaving the middle")
	MOCK.padState.sticks[2] = { x = 0, y = 0, len = 0 }
	Frame()
	contains(ns.LogText(), "stick 2 back", "and coming back")

	MOCK.units.target = MOCK.units.target or {}
	MOCK.hostile.target = true
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	contains(ns.LogText(), "target=enemy npc", "a target change is written by its kind, never its name")
	MOCK.Fire("UI_ERROR_MESSAGE", 50, "Out of range.")
	contains(ns.LogText(), "red text: Out of range.", "the game's red text is written")

	SlashCmdList.FAMILIARPAD("debug")
	equal(GetCVar("scriptErrors"), "0", "and the setting is put back when Debug goes off")
	local count = #FamiliarPadDB.debug.lines
	MOCK.padState.buttons[3] = true
	Frame()
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	equal(#FamiliarPadDB.debug.lines, count, "off: nothing more is kept")
	-- /fpad wheeltest: the modifier forms of LB go to a probe that writes what arrived; plain
	-- LB is left alone.
	SlashCmdList.FAMILIARPAD("wheeltest")
	equal(GetBindingAction("SHIFT-PADLSHOULDER"), "CLICK FamiliarPadProbe:SHIFT-PADLSHOULDER", "wheeltest binds LT's form of LB to the probe")
	check(GetBindingAction("PADLSHOULDER") ~= "CLICK FamiliarPadProbe:PADLSHOULDER", "plain LB is left alone")
	MOCK.Press("SHIFT-PADLSHOULDER")
	local found
	for _, line in ipairs(ns.db.debug.lines) do
		if tostring(line):find("wheeltest: SHIFT-PADLSHOULDER DOWN arrived", 1, true) then found = true end
	end
	check(found, "a press that arrives is written down")
	-- Over in a fight: the probe's keys go as the fight ends (the fight-end queue), not on a retry timer.
	MOCK.EnterCombat()
	MOCK.Advance(61)
	equal(GetBindingAction("SHIFT-PADLSHOULDER"), "CLICK FamiliarPadProbe:SHIFT-PADLSHOULDER", "over in a fight: kept until it ends")
	MOCK.LeaveCombat()
	check(GetBindingAction("SHIFT-PADLSHOULDER") ~= "CLICK FamiliarPadProbe:SHIFT-PADLSHOULDER", "the fight over: given back at once")
end
