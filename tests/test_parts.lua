-- The owner and its parts (Core/Lifecycle.lua): every row of the contract, logged in with Gamepad mode on.
-- A login with it off: tests/test_parts_off.lua.

local said = {}
local function Say(line)
	table.insert(said, line)
end
local function Said()
	local text = table.concat(said, ", ")
	wipe(said)
	return text
end

local A, B, C, D, F -- parts: a plain one, an always one, one with a switch, an always one with a switch, a fight one
local switchC, switchD = true, true

function BeforeLoad()
	TestGameFunction = function() end
	TestGameFrame = CreateFrame("Frame", nil, UIParent)
end

function AfterFiles(ns)
	A = ns.Part("TestA")
	A.On("PLAYER_LOGIN", function() Say("A login") end)
	A.On("PLAYER_ENTERING_WORLD", function(_, first, reload) Say(("A world %s %s"):format(tostring(first), tostring(reload))) end)
	A.On("BAG_UPDATE", function(_, bag) Say("A bag " .. bag) end)
	A.Listen("TEST_MESSAGE", function(_, value) Say("A heard " .. value) end)
	A.Hook("TestGameFunction", function() Say("A hook") end)
	A.HookScript(TestGameFrame, "OnShow", function() Say("A shown") end)
	A.Command("testa", function(rest) Say("A command " .. rest) end, "a test")
	A.Ticker(1, function() Say("A tick") end)
	function A.Enable() Say("A enable") end
	function A.Disable() Say("A disable") end

	B = ns.Part("TestB", { always = "a test of an always part" })
	B.On("PLAYER_LOGIN", function() Say("B login") end)
	B.On("BAG_UPDATE", function(_, bag) Say("B bag " .. bag) end)
	B.Command("testb", function() Say("B command") end, "a test")
	function B.Enable() Say("B enable") end
	function B.Disable() Say("B disable") end

	C = ns.Part("TestC", { on = function() return switchC end })
	C.On("BAG_UPDATE", function(_, bag) Say("C bag " .. bag) end)
	C.Command("testc", function() Say("C command") end, "a test")
	function C.Enable() Say("C enable") end
	function C.Disable() Say("C disable") end

	D = ns.Part("TestD", { always = "a test of an always part with a switch", on = function() return switchD end })
	function D.Enable() Say("D enable") end
	function D.Disable() Say("D disable") end

	-- A part with a frame of its own and a key: the frame goes at once, the key after a fight.
	F = ns.Part("TestF")
	F.frame = CreateFrame("Frame", nil, UIParent)
	F.frame:CreateTexture():SetAllPoints()
	F.key = false
	function F.Enable()
		F.frame:Show()
		ns.WhenSafe("test part key", function() F.key = true end, { kind = "keys" })
	end
	function F.Disable()
		F.frame:Hide()
		ns.WhenSafe("test part key", function() F.key = false end, { kind = "keys" })
	end
	Say("files in")
end

local function Wait(seconds)
	for _ = 1, math.floor(seconds * 10 + 0.5) do
		MOCK.Advance(0.1)
	end
end

function Run(ns)
	-- Login, on: each part's login handlers, then Enable in load order (after every login handler).
	local login = Said()
	contains(login, "A login, B login", "login: the parts' login handlers")
	contains(login, "B login, A enable, B enable, C enable, D enable", "then Enable, in load order, after them all")
	lacks(login, "disable", "nothing disabled")
	check(A.on and B.on and C.on and D.on and F.on, "every part on")
	check(ns.Active(), "ns.Active() still answers for files not moved")
	check(ns.Parts()[#ns.Parts()] == F and ns.PartNamed("TestA") == A, "the parts in load order, by name")
	check(not pcall(ns.Part, "TestA"), "a name is taken once")
	-- (PLAYER_ENTERING_WORLD came after the login.)
	Wait(0.1)
	Said()

	-- On: each door delivers.
	MOCK.Fire("BAG_UPDATE", 1)
	ns.Send("TEST_MESSAGE", "x")
	TestGameFunction()
	TestGameFrame:Hide()
	TestGameFrame:Show()
	SlashCmdList.FAMILIARPAD("testa hi")
	SlashCmdList.FAMILIARPAD("testc")
	equal(Said(), "A bag 1, B bag 1, C bag 1, A heard x, A hook, A shown, A command hi, C command", "on: every door delivers")
	Wait(1)
	equal(Said(), "A tick", "the ticker ticks")
	A.After(0.5, function() Say("A after") end)
	Wait(0.6)
	equal(Said(), "A after", "After runs when due")

	-- On to off: doors stop at once, then Disable in reverse load order; always parts stay.
	local heard = {}
	ns.Listen("ACTIVE_CHANGED", function(_, on) table.insert(heard, tostring(on)) end)
	A.After(0.5, function() Say("A after") end)
	MOCK.GamepadMode(false)
	equal(Said(), "C disable, A disable", "off: Disable, reverse load order (not the always parts)")
	check(not A.on and not C.on and not F.on and B.on and D.on, "the parts off, the always parts on")
	check(not ns.Active(), "ns.Active() off")
	equal(table.concat(heard, " "), "false", "ACTIVE_CHANGED still sent, once")
	check(not F.frame:IsShown() and not F.key, "out of a fight: the frame and the key at once")
	MOCK.Fire("BAG_UPDATE", 2)
	ns.Send("TEST_MESSAGE", "y")
	TestGameFunction()
	TestGameFrame:Hide()
	TestGameFrame:Show()
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("testa hi")
	SlashCmdList.FAMILIARPAD("testb")
	equal(Said(), "B bag 2, B command", "off: not delivered, not heard, hooks skipped; an always part's still are")
	contains(MOCK.Printed(), "off while the game's Gamepad mode is off", "a part's command says why, in one line")
	Wait(2)
	equal(Said(), "", "the ticker stopped, After dropped")
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, true)
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	equal(Said(), "", "PLAYER_ENTERING_WORLD missed")
	-- A part's own switch while Gamepad mode is off: nothing comes on; its command says why.
	C.Look()
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("testc")
	equal(Said(), "", "Look while Gamepad mode is off: nothing")
	contains(MOCK.Printed(), "off while the game's Gamepad mode is off", "and its command says why")

	-- Off to on: missed PLAYER_ENTERING_WORLD (the last arguments), no login replay (it ran), then Enable.
	MOCK.GamepadMode(true)
	equal(Said(), "A world false true, A enable, C enable",
		"on: the missed world handler (the last arguments, a reload seen while off kept), then Enable, load order")
	check(F.frame:IsShown() and F.key, "the frame and the key back")
	equal(table.concat(heard, " "), "false true", "ACTIVE_CHANGED true")
	Wait(1)
	equal(Said(), "A tick", "the ticker made again")
	MOCK.GamepadMode(false)
	MOCK.GamepadMode(true)
	Said()
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	equal(Said(), "A world false false", "world handlers heard as ever when on")

	-- A part's own switch: off, its command still runs; on again, Enable; no change, nothing.
	switchC = false
	C.Look()
	equal(Said(), "C disable", "switch off: Disable")
	check(not C.on, "the part is off")
	MOCK.Fire("BAG_UPDATE", 3)
	SlashCmdList.FAMILIARPAD("testc")
	equal(Said(), "A bag 3, B bag 3, C command", "its doors stop, its command still runs")
	C.Look()
	equal(Said(), "", "Look again, no change: nothing")
	MOCK.GamepadMode(false)
	MOCK.GamepadMode(true)
	lacks(Said(), "C enable", "Gamepad mode on again doesn't turn on a part its switch keeps off")
	switchC = true
	C.Look()
	equal(Said(), "C enable", "switch on: Enable")
	-- An always part with a switch follows the switch alone.
	MOCK.GamepadMode(false)
	Said()
	switchD = false
	D.Look()
	equal(Said(), "D disable", "an always part's switch, Gamepad mode off: off")
	switchD = true
	D.Look()
	equal(Said(), "D enable", "and on")
	MOCK.GamepadMode(true)
	Said()

	-- A ticker's own Cancel stops it for good.
	local handle = A.Ticker(1, function() Say("A tick 2") end)
	Wait(1)
	contains(Said(), "A tick 2", "a ticker made while on ticks at once")
	handle:Cancel()
	MOCK.GamepadMode(false)
	MOCK.GamepadMode(true)
	Said()
	Wait(1)
	lacks(Said(), "A tick 2", "cancelled: not made again at on")

	-- A ticker made and cancelled again and again leaves nothing behind.
	local count = #A.tickers
	for _ = 1, 5 do
		A.Ticker(1, function() end):Cancel()
	end
	equal(#A.tickers, count, "cancelled tickers are let go")
	-- An After from an earlier life of the part is dropped, even if the part is on again when it comes due.
	A.After(0.5, function() Say("A old after") end)
	MOCK.GamepadMode(false)
	MOCK.GamepadMode(true)
	Said()
	Wait(0.6)
	lacks(Said(), "A old after", "an After set before an off doesn't run after it")
	check(not pcall(A.On, "PLAYER_LOGIN", function() end), "a login handler can't be added after the login")

	-- Fights: off in a fight hides at once, the key waits; on again before the fight ends leaves it on.
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	check(not F.frame:IsShown(), "in a fight: the frame goes at once")
	check(F.key, "the key waits for the fight's end")
	MOCK.LeaveCombat()
	check(not F.key, "and goes when it ends")
	MOCK.GamepadMode(true)
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	MOCK.GamepadMode(true)
	check(F.frame:IsShown(), "off and on again in a fight: the frame shows")
	MOCK.LeaveCombat()
	check(F.key, "and the key is kept: nothing half off")
	Said()
	TestGameFunction, TestGameFrame = nil, nil
end
