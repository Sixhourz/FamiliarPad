-- New Rank Prompt (the author, 14 Dec 8:18 AM CT: "when you train a new spell and it's a new rank of an
-- existing spell you have on your bar ... would you like to swap the lower rank for the newer rank? ...
-- X as yes"; board RankSwapPrompt, approved 8:30 AM CT; spec doc "New Rank Prompt").
--
-- Why it is needed (docs/facts/spell-ranks.md): FamiliarPad's binds hold a spell by its
-- number and cast that exact rank, and the game moves a bar slot up only for spells whose cost stays the
-- same (rage, energy); a mana spell's slot stays on the old rank. Controller Forever swaps on its own
-- ("Update to New Spell Ranks"); the author picked a plate that asks.
--
-- Promises (tests/test_newrank.lua):
--  1. Off, nothing is asked and nothing swaps.
--  2. Asked only after learning a spell (Forever's LEARNED_SPELL_IN_SKILL_LINE), never in a fight, never
--     while the trainer's window is open (its Cross is the game's Train).
--  3. One plate for everything older that a learn finds: FamiliarPad's binds (every set, In Combat, Out
--     of Combat, Hold, both talent groups) and the game's action slots (the crossbar's among them).
--  4. Cross swaps them all; Circle is Not now. While the plate shows, bare Cross and bare Circle answer
--     the plate only (the author, 8:31 AM CT: "so they don't accidentally press a spell"); combinations
--     with a shoulder or trigger keep their own actions. Once the plate is gone, both are the player's.
--  5. Not now, or 60 s with no answer: nothing changes, and that rank is not asked about again.
--  6. A rank picked on purpose (Choose Action with Show All Spell Ranks, lower than the highest known:
--     the action's rankKept) is left alone.
--  7. Second in the prompts' rank: rez, then this, then Interact, then Player Options (one at a time).
--  8. A fight while it shows: it fades out and its keys go back; after the fight it shows again.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("NewRank")

ns.defaults.newRank = { on = true }
ns.charDefaults.newRankDeclined = {} -- [the new rank's spell id] = true: Not now, or no answer
ns.NEW_RANK_WAIT = 60
ns.NEW_RANK_BUTTON = "FamiliarPadNewRank"
local SLOTS = 360 -- (every action slot the game has, the crossbar's from 181: Controller Forever's sweep)
local SETTLE = 1 -- (the spellbook settles a moment after learning: Controller Forever's wait)

local pending -- the list the plate offers: { { name, to, toText, from = { [rank] = true }, binds = { action, ... }, slots = { n, ... } }, ... }

local function Ask(name, ...)
	local fn = _G[name]
	if type(fn) ~= "function" then
		return nil
	end
	-- (Every value it gives: GetActionInfo's kind and id.)
	local result = { pcall(fn, ...) }
	if not result[1] then
		return nil
	end
	return unpack(result, 2, table.maxn(result))
end

function ns.NewRankOn()
	return ns.db ~= nil and type(ns.db.newRank) == "table" and ns.db.newRank.on ~= false
end

local function SpellName(id)
	local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
	if not name and C_Spell and C_Spell.GetSpellInfo then
		local info = C_Spell.GetSpellInfo(id)
		name = info and info.name
	end
	return type(name) == "string" and name ~= "" and name or nil
end

-- The newer rank the player knows of a spell: best id, its subtext, the old rank, the new rank; or nil.
-- Same name, the same rank word, a higher number (Core/Ground.lua's CastName reading: a talent's version
-- with the same name is no rank of it). unsure = true when a subtext isn't loaded yet.
function ns.NewerRank(id)
	if type(id) ~= "number" then
		return nil
	end
	local name = SpellName(id)
	local sub = name and ns.SpellSubtext(id)
	if not sub then
		return nil, nil, nil, nil, name ~= nil
	end
	local mine = ns.RankNumber(sub)
	local info = mine and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
	local best = type(info) == "table" and info.spellID or nil
	if not (mine and type(best) == "number" and best ~= id and ns.SpellKnown(best)) then
		return nil
	end
	local bestSub = ns.SpellSubtext(best)
	if not bestSub then
		return nil, nil, nil, nil, true
	end
	local theirs = ns.RankNumber(bestSub)
	if theirs and theirs > mine and sub:gsub("%d+", "") == bestSub:gsub("%d+", "") then
		return best, bestSub, mine, theirs
	end
	return nil
end

-- Everything older, by the newer rank (promise 3). unsure: a subtext still loading.
local function Find()
	local byTo, list, unsure = {}, {}, false
	local declined = ns.char.newRankDeclined or {}
	local function Add(id, where, what)
		local best, bestSub, mine, theirs, waiting = ns.NewerRank(id)
		unsure = unsure or waiting == true
		if not best or declined[best] then
			return
		end
		local entry = byTo[best]
		if not entry then
			entry = { name = SpellName(best) or "?", to = best, toText = bestSub, toRank = theirs, from = {}, binds = {}, slots = {},
				icon = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(best) or nil }
			byTo[best] = entry
			table.insert(list, entry)
		end
		entry.from[mine] = true
		table.insert(entry[where], what)
	end
	for _, group in pairs(ns.char.binds or {}) do
		for _, spots in pairs(type(group) == "table" and group or {}) do
			for _, bind in pairs(type(spots) == "table" and spots or {}) do
				for _, which in ipairs(ns.WHICH) do
					local action = type(bind) == "table" and bind[which]
					if type(action) == "table" and action.kind == "spell" and not action.rankKept then
						Add(action.id, "binds", action)
					end
				end
			end
		end
	end
	-- (A rank kept on purpose on a bind stays in the game's slot under it too: the slot holds that bind.)
	local kept = {}
	for _, group in pairs(ns.char.binds or {}) do
		for _, spots in pairs(type(group) == "table" and group or {}) do
			for _, bind in pairs(type(spots) == "table" and spots or {}) do
				for _, which in ipairs(ns.WHICH) do
					local action = type(bind) == "table" and bind[which]
					if type(action) == "table" and action.rankKept then
						kept[action.id] = true
					end
				end
			end
		end
	end
	for slot = 1, SLOTS do
		local kind, id = Ask("GetActionInfo", slot)
		if kind == "spell" and not kept[id] then
			Add(id, "slots", slot)
		end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list, unsure
end

local function Places(entry)
	return #entry.binds + #entry.slots
end

local function FromText(entry)
	local low
	for rank in pairs(entry.from) do
		low = (not low or rank < low) and rank or low
	end
	return low
end

-- (ns.NewRankFighting, set below: true from PLAYER_REGEN_DISABLED, before the lockdown, to the next frame.)
local function InFight()
	if ns.NewRankFighting and ns.NewRankFighting() then
		return true
	end
	return InCombatLockdown() or Ask("UnitAffectingCombat", "player") == true
end

-- The game's trainer window is open (promise 2): its Cross is Train.
local function TrainerOpen()
	for _, name in ipairs({ "ClassTrainerFrame", "TrainerFrame" }) do
		local frame = rawget(_G, name)
		if type(frame) == "table" and frame.IsShown and frame:IsShown() then
			return true
		end
	end
	return false
end

-- What the plate says now, or nil (unranked: the plate ranks it, ns.PromptShows).
function ns.NewRankNow()
	if not ns.NewRankOn() or not part.on or not pending or #pending == 0 then
		return nil
	end
	if InFight() or TrainerOpen() then
		return nil
	end
	local first = pending[1]
	local name
	if #pending == 1 then
		name = ("%s (%s)"):format(first.name, first.toText or "")
	else
		name = first.name .. ", " .. pending[2].name .. (#pending > 2 and (" +" .. (#pending - 2)) or "")
	end
	return { label = #pending > 1 and "New Ranks" or "New Rank", name = name, keys = "{bottom}", later = "{right} Not now",
		icon = first.icon, newRank = true }
end

function ns.NewRankPending()
	return pending
end

local function Tick()
	ns.Send("NEWRANK_TICK")
end

-- After a learn (promise 2): looks, once the spellbook has settled; again while a subtext loads.
local tries = 0
local function Look()
	if not ns.NewRankOn() then
		return
	end
	local list, unsure = Find()
	if #list > 0 then
		pending = list
		local names = {}
		for _, entry in ipairs(list) do
			table.insert(names, ("%s (Rank %s to %s) on %d"):format(entry.name, tostring(FromText(entry)), tostring(entry.toRank), Places(entry)))
		end
		ns.Log("press", "new rank: %s", table.concat(names, ", "))
	end
	if unsure and tries < 3 then
		tries = tries + 1
		part.After(SETTLE, Look)
	end
	Tick()
end
ns.NewRankLook = function()
	tries = 0
	Look()
end
part.On("LEARNED_SPELL_IN_SKILL_LINE", function()
	tries = 0
	part.After(SETTLE, Look)
end)

-- While a plate waits (under a higher one, or shown): the bar or the binds changed, so its list is found
-- again for the ranks it offers, and a place already moved by hand drops out (the author, 14 Dec: no
-- stale plate). Only while something waits, and at most every 0.2 s (a cast sends the slot event too).
local refreshing = false
local function Refresh()
	refreshing = false
	if not pending or InFight() then
		return
	end
	local offered = {}
	for _, entry in ipairs(pending) do
		offered[entry.to] = true
	end
	local now = {}
	for _, entry in ipairs((Find())) do
		if offered[entry.to] then
			table.insert(now, entry)
		end
	end
	if #now ~= #pending then
		ns.Log("press", "new rank: %d of %d still older on the bar", #now, #pending)
	end
	-- (In place: the 60 s wait belongs to this list, Hold's timer knows it by the table.)
	for index = 1, math.max(#now, #pending) do
		pending[index] = now[index]
	end
	if #pending == 0 then
		pending = nil
	end
	Tick()
end
local function Soon()
	if pending and not refreshing then
		refreshing = true
		part.After(0.2, Refresh)
	end
end
part.On("ACTIONBAR_SLOT_CHANGED", Soon)
part.Listen("BINDS_APPLIED", Soon)
ns.NewRankRefresh = Refresh

local function Done()
	pending = nil
	Tick()
end

-- Not now (promise 5): nothing changes; these ranks are not asked about again.
function ns.NewRankLater(why)
	if not pending then
		return
	end
	for _, entry in ipairs(pending) do
		ns.char.newRankDeclined[entry.to] = true
	end
	ns.Log("press", "new rank: not now (%s)", why or "Circle")
	Done()
end

-- Cross (promise 4): every older place takes the newer rank. Out of a fight only.
function ns.NewRankSwap()
	if not pending or InFight() then
		return false
	end
	-- (No stale list: the places are found again at the press, for the ranks the plate offered only,
	-- so a button changed since the plate showed is left as it now is.)
	local offered = {}
	for _, entry in ipairs(pending) do
		offered[entry.to] = true
	end
	local now = {}
	for _, entry in ipairs((Find())) do
		if offered[entry.to] then
			table.insert(now, entry)
		end
	end
	local said, count = {}, 0
	for _, entry in ipairs(now) do
		for _, action in ipairs(entry.binds) do
			action.id = entry.to
		end
		for _, slot in ipairs(entry.slots) do
			ns.PlaceInSlot(slot, { kind = "spell", id = entry.to })
		end
		count = count + Places(entry)
		table.insert(said, ("%s (Rank %s to %s)"):format(entry.name, tostring(FromText(entry)), tostring(entry.toRank)))
	end
	pending = nil
	ns.Log("press", "new rank: swapped %s, %d places", table.concat(said, ", "), count)
	ns.Print("Moved to the newest rank: %s.", table.concat(said, ", "))
	ns.ApplyBinds("new rank")
	Tick()
	return true
end

-- Bare Cross and bare Circle answer the plate while it shows (promise 4), through a plain button of
-- its own (no secure template: the swap is Lua, out of a fight). Claimed above the press core's keys.
local button, holder, held
local function Make()
	if button then
		return
	end
	holder = CreateFrame("Frame")
	button = CreateFrame("Button", ns.NEW_RANK_BUTTON, UIParent)
	button:RegisterForClicks("AnyDown")
	button:SetScript("OnClick", function(_, mouse)
		if mouse == "RightButton" then
			ns.NewRankLater("Circle")
		else
			ns.NewRankSwap()
		end
	end)
end
local timer, heldAt = 0, nil
function ns.NewRankHold(on)
	on = on and not InCombatLockdown() and true or false
	if on == (held or false) then
		return
	end
	Make()
	held = on
	if on then
		ns.KeyOwner.Click("new rank", "feature", holder, "PAD1", ns.NEW_RANK_BUTTON, "LeftButton")
		ns.KeyOwner.Click("new rank", "feature", holder, "PAD2", ns.NEW_RANK_BUTTON, "RightButton")
		ns.Log("press", "new rank: {bottom} and {right} answer the plate")
		-- (60 s with no answer: Not now, promise 5. Counted from when the plate first shows.)
		timer = timer + 1
		heldAt = GetTime()
		local mine, list = timer, pending
		part.After(ns.NEW_RANK_WAIT, function()
			if timer == mine and pending == list and held then
				ns.NewRankLater("no answer")
			end
		end)
	else
		ns.KeyOwner.Clear("new rank", holder)
		ns.Log("press", "new rank: {bottom} and {right} given back")
	end
end
function ns.NewRankHeld()
	return held == true
end
-- The share of the 60 s still to go while the plate is answered (1 to 0), else nil: drawn round the
-- plate's edge (UI.PromptPlate.Timer).
function ns.NewRankLeft()
	if not (held and heldAt) then
		return nil
	end
	return math.max(0, 1 - (GetTime() - heldAt) / ns.NEW_RANK_WAIT)
end
-- A fight (promise 8): the keys go back before the game locks them (the event comes just before the
-- lockdown, so the plate is told it is a fight already); the plate looks again once it is safe.
local fighting = false
part.On("PLAYER_REGEN_DISABLED", function()
	fighting = true
	if held then
		ns.NewRankHold(false)
	end
	Tick()
	part.After(0, function()
		-- (By now the lockdown holds the fight; a plate waiting looks again once it is safe.)
		fighting = false
		if pending then
			ns.WhenSafe("new rank look", Tick, { kind = "keys" })
		end
	end)
end)
ns.NewRankFighting = function() return fighting end
-- The trainer closing (promise 2) and the active state: the plate looks again.
for _, event in ipairs({ "TRAINER_CLOSED", "TRAINER_SHOW" }) do
	part.On(event, function() part.After(0, Tick) end)
end
-- (Gamepad mode on or off: the plate looks again; off, it is hidden and its keys given back. The
-- timers dropped with it leave no flag behind.)
function part.Enable()
	refreshing, fighting = false, false
	Tick()
end
function part.Disable()
	if held then
		ns.NewRankHold(false)
	end
	Tick()
end

function ns.SetNewRank(on)
	ns.db.newRank.on = on and true or false
	ns.Log("bind", "New Rank Prompt: %s", on and "On" or "Off")
	if not on then
		pending = nil
	end
	Tick()
end
