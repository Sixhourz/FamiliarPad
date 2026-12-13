-- The key owner switched On makes no more binding calls per re-bind than Off (Core/KeyOwner.lua; the author's
-- 12 Dec 6:41 PM file: re-binds of 28 to 34 ms On against 14 to 22 Off, from letting go key by key). A level's
-- frame with nothing left on it is cleared in one call, and an empty one not at all.
local MS, OP = 12294, 7384

function BeforeLoad()
	FamiliarPadDB = { dev = { keyOwner = true } }
end

function Run(ns)
	check(ns.KeyOwner.On(), "the switch is on")
	ns.SetOwnTargeting(false)
	local n = 0
	for _, entry in ipairs(ns.SPOTS) do
		if n < 12 then
			ns.SetBind("", entry.spot, "combat", { kind = "spell", id = MS })
			ns.SetBind("LT", entry.spot, "combat", { kind = "spell", id = OP })
			n = n + 1
		end
	end
	MOCK.Advance(1)
	local counts, real = {}, {}
	for _, name in ipairs({ "SetOverrideBinding", "SetOverrideBindingClick", "ClearOverrideBindings" }) do
		real[name] = _G[name]
		counts[name] = 0
		_G[name] = function(...)
			counts[name] = counts[name] + 1
			return real[name](...)
		end
	end
	local function Rebind()
		for name in pairs(counts) do
			counts[name] = 0
		end
		ns.ApplyBinds("test: the cost of a re-bind")
	end
	Rebind()
	equal(counts.SetOverrideBinding, 0, "no key let go one by one")
	equal(counts.ClearOverrideBindings, 1, "the row's frame cleared in one call, the empty feature frame not at all")
	equal(counts.SetOverrideBindingClick, ns.BoundButtons(), "one write per button taken, as with the switch off")
	-- (Double Tap on: its keys are on the feature level's own frame, so that frame is cleared too.)
	ns.SetDoubleTap("LT", true)
	MOCK.Advance(0.5)
	Rebind()
	equal(counts.SetOverrideBinding, 0, "Double Tap on: still none one by one")
	equal(counts.ClearOverrideBindings, 2, "one clear for each level's frame that held keys")
	ns.SetDoubleTap("LT", false)
	MOCK.Advance(0.5)
	for name, fn in pairs(real) do
		_G[name] = fn
	end
end
