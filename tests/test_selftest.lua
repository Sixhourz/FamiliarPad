-- The self-test at login (restructure A3): with FamiliarPadDB.dev.selftest on, the automatic half of
-- /fpad check runs 3 s after login, out of a fight, and writes "selftest" lines (PASS / FAIL / INFO,
-- then the count) to the log, with Debug off too. Off, it does nothing at login.

function BeforeLoad()
	FamiliarPadDB = { dev = { selftest = true } }
end

local function Block(ns)
	local found = {}
	for _, line in ipairs(ns.db.debug.lines) do
		local text = tostring(line):match("selftest (.*)$")
		if text then
			table.insert(found, text)
		end
	end
	return found, table.concat(found, "\n")
end

function Run(ns)
	check(not ns.DebugOn(), "Debug is off")
	-- (The harness fired PLAYER_LOGIN as the add-on loaded: its block comes 3 s on. Then again, by the clock.)
	MOCK.Advance(3.1)
	check(#Block(ns) > 5, "the harness's login wrote a block")
	ns.db.debug.lines = {}
	MOCK.Fire("PLAYER_LOGIN")
	MOCK.Advance(2.9)
	equal(#Block(ns), 0, "nothing at 2.9 s")
	MOCK.Advance(0.2)
	local lines, text = Block(ns)
	check(#lines > 5, "the block is written 3 s after login, with Debug off")
	contains(lines[1], "begin: game ", "it opens with the game's build")
	contains(text, " The game's controller code: ", "Game/CONTRACT.lua's lines are checked (Game.CheckContract)")
	contains(text, "Game pictures: ", "the game's pictures (ns.GAME_ATLASES) are checked")
	check(text:find("PASS Button attributes as written: %d+ of %d+") ~= nil, "the press buttons' attributes as written: PASS")
	contains(text, "PASS FamiliarPad's Lua errors since login or /reload: 0", "no Lua errors")
	contains(text, "PASS Actions the game refused naming FamiliarPad since login or /reload: 0", "no refused actions")
	contains(text, "INFO Font GameFontNormalLarge: \"Main Menu\" ", "the window's fonts are measured")
	check(lines[#lines]:match("^end: %d+ PASS, %d+ FAIL$") ~= nil, "it closes with the count: " .. lines[#lines])
	check(not text:find("{%l+}"), "no token left in the lines")

	-- Errors and refused actions count with Debug off.
	pcall(ns.Safe(function() error("boom") end, "test"))
	MOCK.Fire("ADDON_ACTION_FORBIDDEN", "FamiliarPad", "CastSpellByName()")
	MOCK.Fire("ADDON_ACTION_BLOCKED", "Goldwright", "RunBinding()")
	local again = {}
	for _, line in ipairs(ns.SelfTestLines()) do
		table.insert(again, line.mark .. " " .. line.text)
	end
	again = table.concat(again, "\n")
	contains(again, "FAIL FamiliarPad's Lua errors since login or /reload: 1", "an error of FamiliarPad's fails it")
	contains(again, "FAIL Actions the game refused naming FamiliarPad since login or /reload: 1", "a refused action naming FamiliarPad fails it")
	contains(again, "INFO Actions the game refused naming other add-ons: Goldwright 1", "others' are said, not failed")

	-- (the author's log, 18 Dec: a line of the check made from a secret value made the line secret, and
	-- naming its buttons failed at login, Core/Devices.lua "attempt to index local 'text'".)
	local realCheck = ns.CheckGame
	ns.CheckGame = function() return { { ok = nil, text = MOCK.SECRET } } end
	local first = ns.SelfTestLines()[1]
	ns.CheckGame = realCheck
	check(not issecretvalue(first.text) and first.text == "(secret)", "a secret value in a line is written as (secret): " .. tostring(first.text))

	-- In a fight at 3 s: it waits for the fight's end.
	ns.db.debug.lines = {}
	MOCK.Fire("PLAYER_LOGIN")
	MOCK.Advance(1)
	MOCK.combat = true
	MOCK.Advance(3)
	equal(#Block(ns), 0, "nothing in a fight")
	MOCK.combat = false
	MOCK.Fire("PLAYER_REGEN_ENABLED")
	check(#Block(ns) > 5, "the block is written once the fight is over")

	-- Off: nothing at login, the check is never called.
	SlashCmdList.FAMILIARPAD("dev selftest")
	check(ns.db.dev.selftest == false, "/fpad dev selftest flips it off")
	ns.db.debug.lines = {}
	local real, calls = ns.CheckGame, 0
	ns.CheckGame = function(...) calls = calls + 1 return real(...) end
	MOCK.Fire("PLAYER_LOGIN")
	MOCK.Advance(5)
	equal(calls, 0, "switched off, the check never runs")
	equal(#Block(ns), 0, "switched off, nothing is written")
	ns.CheckGame = real
	SlashCmdList.FAMILIARPAD("dev SelfTest on")
	check(ns.db.dev.selftest == true, "/fpad dev SelfTest on turns it on (any case)")
	SlashCmdList.FAMILIARPAD("dev selftest off")
	check(ns.db.dev.selftest == false, "/fpad dev selftest off turns it off")
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("dev")
	contains(MOCK.Printed(), "dev selftest: off", "/fpad dev lists each switch and its state")
	SlashCmdList.FAMILIARPAD("dev nosuch on")
	contains(MOCK.Printed(), "dev: no switch nosuch", "an unknown switch is said, nothing set")
	check(ns.db.dev.nosuch == nil, "(and not made)")

	-- The key owner's switch is read once at load (Core/KeyOwner.lua): a flip says it waits for /reload.
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("dev keyowner off")
	contains(MOCK.Printed(), "keyOwner: saved Off. Takes effect at the next /reload; On until then.", "a switch read at load says it waits for /reload")
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("dev keyowner on")
	contains(MOCK.Printed(), "keyOwner: On (as now; no reload needed)", "set back to the live value: no reload")

	-- Another file's developer switch (Core/KeyOwner.lua's), set before this file loads, survives it.
	local chunk = assert(loadfile("Core/SelfTest.lua"))
	local none = function() end
	local other = { defaults = { dev = { keyOwner = false } },
		Part = function() return { On = none, Command = none, After = none } end }
	chunk("FamiliarPad", other)
	check(other.defaults.dev.keyOwner == false and other.defaults.dev.selftest == false,
		"a dev default set by an earlier file is kept, and selftest added beside it")
end
