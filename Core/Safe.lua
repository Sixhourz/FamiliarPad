-- One queue for "do this once the fight is over" (the restructure's step B2, project plan
-- "FamiliarPad restructure", 12 Dec). Protected work (key bindings, secure attributes, moving a
-- protected frame) can't be done in a fight; each file used to keep its own list and its own
-- PLAYER_REGEN_ENABLED listener to catch up. Now:
--
--   ns.WhenSafe(name, fn, opts)   runs fn now when out of a fight (and, with opts.gameWindow, when no
--                                 window of the game's has the pad: Game.WindowUp); else once, when that
--                                 ends. The same name asked again while it waits runs once, with the
--                                 newest fn. Returns true when it ran now.
--     opts.kind                   "keys", "secure" or "draw" (the default): the order at a fight's end
--     opts.gameWindow             also wait until no game window has the pad
--   ns.SafeSlot(name, opts)       declares a job at load, so its place at a fight's end is its file's
--                                 place in the load order, as each file's own listener had it. opts.kind
--                                 and opts.gameWindow as above; opts.every = fn runs at every fight's end
--                                 (a standing job, before the asked one of the same name).
--   ns.SafeWaiting()              the names waiting, in the order they will run (for /fpad debug state)
--
-- The order at a fight's end is fixed: keys first (bindings), then secure attributes, then drawing;
-- in each, the declared slots in load order, then the rest in the order they were first asked. An error in one is written to the log and handed to
-- the game; the rest still run. tests/verify.py lists the files that still catch up on
-- PLAYER_REGEN_ENABLED themselves (REGEN_WAITING); that list only shrinks.

local _, ns = ...

local part = ns.Part("Safe", { always = "the fight's-end queue: work waits for a fight's end in both modes" })

local KINDS = { "keys", "secure", "draw" }
local RANK = { keys = 1, secure = 2, draw = 3 }
local waiting = {} -- name -> { fn, kind, gameWindow, at }
local slots = {} -- name -> { order, kind, gameWindow, every }
local slotCount = 0
local asked = 0

local function Blocked(entry)
	if InCombatLockdown() then
		return true
	end
	return entry.gameWindow and ns.Game and ns.Game.WindowUp() or false
end

local function Failed(name)
	return function(err)
		ns.Log("error", "after the fight, %s: %s", name, tostring(err))
		ns.Log("error", ((debugstack and debugstack(2, 6, 0) or ""):gsub("\n", " | ")))
		return err
	end
end

local function Place(name, entry)
	local slot = slots[name]
	return slot and slot.order or (100000 + entry.at)
end
local function Ordered()
	local list = {}
	for name, entry in pairs(waiting) do
		table.insert(list, { name = name, entry = entry })
	end
	table.sort(list, function(a, b)
		local ra, rb = RANK[a.entry.kind], RANK[b.entry.kind]
		if ra ~= rb then
			return ra < rb
		end
		return Place(a.name, a.entry) < Place(b.name, b.entry)
	end)
	return list
end

local function Call(name, fn)
	local ok, err = xpcall(fn, Failed(name))
	if not ok and geterrorhandler then
		part.After(0, function() geterrorhandler()(err) end)
	end
end

local watching
local Run
local function Watch()
	-- (A wait on a game window: looked at again every 0.1 s out of a fight, as the key gate does.)
	if watching then
		return
	end
	watching = true
	part.After(0.1, function()
		watching = nil
		Run("a game window closed")
	end)
end

function Run(why, fightOver)
	if InCombatLockdown() then
		return
	end
	-- (At a fight's end the standing jobs join the list, each just before its asked one.)
	local list = Ordered()
	if fightOver then
		for name, slot in pairs(slots) do
			if slot.every then
				table.insert(list, { name = name, every = slot.every, entry = { kind = slot.kind, at = 0 } })
			end
		end
		table.sort(list, function(a, b)
			local ra, rb = RANK[a.entry.kind], RANK[b.entry.kind]
			if ra ~= rb then
				return ra < rb
			end
			local pa, pb = Place(a.name, a.entry), Place(b.name, b.entry)
			if pa ~= pb then
				return pa < pb
			end
			return a.every ~= nil and b.every == nil
		end)
	end
	local again = false
	for _, item in ipairs(list) do
		local entry = item.entry
		if item.every then
			ns.Log("bind", "after the fight (%s): %s (every fight)", why, item.name)
			Call(item.name, item.every)
		elseif waiting[item.name] == entry then
			if Blocked(entry) then
				again = true
			else
				waiting[item.name] = nil
				ns.Log("bind", "after the fight (%s): %s", why, item.name)
				Call(item.name, entry.fn)
			end
		end
	end
	if again then
		Watch()
	end
end

function ns.SafeSlot(name, opts)
	local kind = opts and opts.kind or "draw"
	assert(RANK[kind], "ns.SafeSlot: kind is keys, secure or draw")
	if not slots[name] then
		slotCount = slotCount + 1
		slots[name] = { order = slotCount }
	end
	local slot = slots[name]
	slot.kind, slot.gameWindow, slot.every = kind, opts and opts.gameWindow or false, opts and opts.every or nil
end

function ns.WhenSafe(name, fn, opts)
	local slot = slots[name]
	local kind = opts and opts.kind or (slot and slot.kind) or "draw"
	assert(RANK[kind], "ns.WhenSafe: kind is keys, secure or draw")
	local gameWindow = opts and opts.gameWindow
	if gameWindow == nil then
		gameWindow = slot and slot.gameWindow or false
	end
	local entry = { fn = fn, kind = kind, gameWindow = gameWindow }
	if not Blocked(entry) then
		waiting[name] = nil
		fn()
		return true
	end
	local old = waiting[name]
	asked = asked + 1
	entry.at = old and old.at or asked
	waiting[name] = entry
	if not InCombatLockdown() then
		Watch()
	end
	return false
end

function ns.SafeWaiting()
	local names = {}
	for _, item in ipairs(Ordered()) do
		table.insert(names, ("%s (%s%s)"):format(item.name, item.entry.kind, item.entry.gameWindow and ", game window" or ""))
	end
	return names
end
ns.SAFE_KINDS = KINDS

part.On("PLAYER_REGEN_ENABLED", function()
	Run("the fight ended", true)
end)
