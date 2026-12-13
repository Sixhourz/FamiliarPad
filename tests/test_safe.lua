-- ns.WhenSafe (Core/Safe.lua, restructure step B2): one queue for "once the fight is over".
-- Promise 13: a queued call never runs in a fight, and runs once. Promise 14: an error in one is
-- logged and the rest still run. The same name twice runs once, the newest; the order is keys,
-- secure, then drawing.

function BeforeLoad()
	FamiliarPadDB = { debug = { on = true } }
end

function Run(ns)
	local ran = {}
	local function Note(what)
		return function()
			check(not InCombatLockdown(), what .. " runs out of a fight")
			table.insert(ran, what)
		end
	end

	equal(ns.WhenSafe("now", Note("now")), true, "out of a fight it runs at once")
	equal(ran[1], "now", "and it ran")
	ran = {}

	MOCK.EnterCombat()
	equal(ns.WhenSafe("draw a", Note("draw a")), false, "in a fight it waits")
	ns.WhenSafe("secure b", Note("secure b"), { kind = "secure" })
	ns.WhenSafe("keys c", Note("keys c"), { kind = "keys" })
	ns.WhenSafe("draw a", Note("draw a, newest"))
	ns.WhenSafe("broken", function() error("boom") end, { kind = "secure" })
	ns.WhenSafe("draw d", Note("draw d"))
	equal(#ran, 0, "nothing runs in the fight")
	local waiting = ns.SafeWaiting()
	equal(#waiting, 5, "five wait (the same name once)")
	contains(waiting[1] or "", "keys c", "keys first in the list")
	MOCK.LeaveCombat()
	equal(table.concat(ran, " / "), "keys c / secure b / draw a, newest / draw d",
		"keys, then secure, then drawing; the same name once, with its newest function")
	contains(ns.LogText(), "after the fight, broken: ", "an error is logged with its name")
	equal(#ns.SafeWaiting(), 0, "nothing left waiting")
	ran = {}
	MOCK.EnterCombat()
	MOCK.LeaveCombat()
	equal(#ran, 0, "a queued call runs once, not at every fight's end")

	-- Waiting on a game window too.
	local window = CreateFrame("Frame", nil, UIParent)
	local kept = rawget(_G, "GamepadMode")
	_G.GamepadMode = nil
	MOCK.UseFocusManager():FrameShown(window)
	equal(ns.WhenSafe("after the window", Note("after the window"), { gameWindow = true }), false,
		"a game window with the pad: it waits")
	MOCK.Advance(0.5)
	equal(#ran, 0, "still up: still waiting")
	window:Hide() -- (left on the manager's list: whether the game lets it go at once is unseen, the harder case)
	MOCK.Advance(0.5)
	equal(ran[1], "after the window", "the window gone: it runs")
	_G.GamepadMode = kept
end
