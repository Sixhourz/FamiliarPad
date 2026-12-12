-- The order of the work done at a fight's end (Core/Safe.lua, restructure step B2; the overseer, 12 Dec):
-- keys first, as each file's own listener had it in the load order: the hold clock synced, the re-bind
-- asked in the fight, then the class slots, then the rings made again. (Run on main before the queue,
-- this test gives the same order.)

function Run(ns)
	local order = {}
	for _, name in ipairs({ "SyncHoldClock", "ApplyBinds", "ApplyClassSlots", "RebuildRings" }) do
		local fn = ns[name]
		ns[name] = function(...)
			if not InCombatLockdown() then
				table.insert(order, name)
			end
			return fn(...)
		end
	end
	MOCK.EnterCombat()
	ns.RebuildRings("test")
	ns.ApplyClassSlots()
	ns.ApplyBinds("test")
	order = {}
	MOCK.LeaveCombat()
	-- (Only the first of each: a re-bind calls the class slots and the clock again by itself.)
	local first, seen = {}, {}
	for _, name in ipairs(order) do
		if not seen[name] then
			seen[name] = true
			table.insert(first, name)
		end
	end
	equal(table.concat(first, ", "), "SyncHoldClock, ApplyBinds, ApplyClassSlots, RebuildRings",
		"at the fight's end: the hold clock, the re-bind, the class slots, the rings")
end
