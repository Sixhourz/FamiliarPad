-- Held list item 21 (the author, 11 Dec: opening FamiliarPad and binding from All Actions hitched;
-- profiler peak 634 ms, the spellbook read on every All Actions visit):
--  1. a re-bind writes only the attributes that change: a second one with nothing new writes almost
--     none (it cleared some 18,000, nil over nil, each an OnAttributeChanged);
--  2. the spellbook is read once and again only after the game says it changed;
--  3. with Debug on, a slow step (2 ms or more) is written down with its time, "speed" lines;
--  4. and /fpad perf says which of FamiliarPad's parts took its time (the game's profiler names only the
--     add-on: the author's 17 Dec perf had FamiliarPad 1.14 ms a frame, every other add-on 0.05 or less).

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spells[20271] = { "Judgement", 135959 }
	MOCK.spellbook = { { "General", 135000, { 20271 } }, { "Retribution", 135001, { 20154 } } }
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true

	-- 1.
	ns.SetBind("", "dleft", "combat", { kind = "spell", id = 20154 })
	ns.SetBind("", "dleft", "hold", { kind = "spell", id = 20271 })
	local writes = 0
	local button = _G["FamiliarPadButton" .. ns.SPOT.dleft.index]
	check(button ~= nil, "D-pad Left is FamiliarPad's")
	button:HookScript("OnAttributeChanged", function() writes = writes + 1 end)
	ns.ApplyBinds("test")
	check(writes < 120, ("a re-bind with nothing new writes few attributes (%d)"):format(writes))
	writes = 0
	ns.SetBind("", "dleft", "hold", nil)
	check(writes > 0, "a change is still written")
	equal(button:GetAttribute("n-hold-type"), nil, "the Hold is gone from the button")
	equal(button:GetAttribute("n-hold-spell"), nil, "all of it")
	ns.SetBind("", "dleft", "combat", nil)

	-- 2.
	local reads = 0
	local real = C_SpellBook.GetNumSpellBookSkillLines
	C_SpellBook.GetNumSpellBookSkillLines = function(...)
		reads = reads + 1
		return real(...)
	end
	UI.ForgetSpells()
	UI.Open("Keybindings", "All Actions")
	UI.Open("Keybindings", "Your Buttons")
	UI.Open("Keybindings", "All Actions")
	equal(reads, 1, "two All Actions visits: the spellbook read once")
	MOCK.spells[20271] = { "Judgement", 135959 }
	MOCK.spells[19750] = { "Flash of Light", 135907 }
	MOCK.spellbook[2][3] = { 20154, 19750 }
	MOCK.Fire("SPELLS_CHANGED")
	UI.Open("Keybindings", "Your Buttons")
	UI.Open("Keybindings", "All Actions")
	check(reads > 1, "the game says the spellbook changed: read again")
	local page = UI.CurrentPage()
	check(page:Find("Flash of Light", "Retribution"), "and the new spell is there")
	local after = reads
	UI.Open("Keybindings", "Your Buttons")
	UI.Open("Keybindings", "All Actions")
	equal(reads, after, "and kept again after that")
	C_SpellBook.GetNumSpellBookSkillLines = real
	UI.Toggle()

	-- 3.
	SlashCmdList.FAMILIARPAD("debug")
	ns.SLOW_MS = 0
	ns.ApplyBinds("test speed")
	contains(ns.LogText(), "speed   re-bind (test speed)", "a re-bind's time is written down")
	check(ns.LogText():find("speed   re%-bind %(test speed%) [%d.]+ ms · Lua memory %d+ KB %-> %d+ KB") ~= nil,
		"with the Lua memory before and after (docs/facts/recorder.md: 15 ms early, 31 ms later)")
	check(ns.LogText():find("speed   re%-bind parts %(test speed%): buttons [%d.]+ ms %(to the writer's Commit%), after [%d.]+ ms") ~= nil,
		"and its two halves, the buttons and what follows (docs/facts/recorder.md, the 4:32 PM file)")
	UI.Open("Keybindings", "Config")
	contains(ns.LogText(), "speed   page Keybindings › Config", "and a page's")
	UI.Toggle()
	ns.SLOW_MS = 2

	-- 4.
	check(ns.Logging("speed"), "the speed layer is on with Debug")
	ns.MeterFrame(1.5) -- (the layer looked at)
	ns.SpeedParts() -- (a clean count)
	local slow = ns.Part("MeterProbe")
	slow.Listen("METER_PROBE", function()
		local start = debugprofilestop()
		while debugprofilestop() - start < 3 do end
	end)
	for _ = 1, 3 do
		ns.MeterFrame(0.016)
		ns.Send("METER_PROBE")
	end
	local line = ns.SpeedParts()
	check(line ~= nil and line:find("^FamiliarPad's parts over %d+ s, ms a frame: MeterProbe [%d.]+") ~= nil,
		"the part that took the time is named first: " .. tostring(line))
	check(line:find("longest once: MeterProbe [%d.]+ ms") ~= nil, "with its longest single run")
	equal(ns.SpeedParts(), nil, "and the count starts again")
	ns.MeterFrame(0.016)
	ns.SpeedParts()
	local report = table.concat(ns.SpeedReport(), "\n")
	contains(report, "FamiliarPad's parts", "/fpad perf says it")
	SlashCmdList.FAMILIARPAD("debug")
	check(not ns.Logging("speed"), "Debug off")
	local stopped = 0
	local plain = ns.Metered("Off", function() stopped = stopped + 1 end)
	plain()
	equal(stopped, 1, "with Debug off a metered handler still runs")
	contains(table.concat(ns.SpeedReport(), "\n"), "turn on Debug's speed layer", "and /fpad perf says how to get the parts")
end
