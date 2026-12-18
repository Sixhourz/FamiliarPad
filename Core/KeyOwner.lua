-- One owner of the keys (the restructure's step B4, project plan "FamiliarPad restructure", 12 Dec).
-- Named KeyOwner, not Keys: ns.Keys is the button-token drawer (Core/Devices.lua).
--
-- Every key binding FamiliarPad writes from Lua goes through here: a part claims keys at a level, and
-- the highest level holds each key (ConsolePort's rule, "nothing outside the controller writes an
-- override binding"). Levels, low to high:
--   row         the press core's own buttons (Core/Press.lua)
--   feature     Double Tap's triggers, Start (Core/DoubleTap.lua, Core/MainMenu.lua)
--   gamewindow  the spellbook's and the bag's keys, while that game window has the pad (UI/GameBind.lua)
--   modal       FamiliarPad's window, the Main Menu ring's page keys, the recorder's probe
-- Bindings set inside secure snippets (Core/Press.lua's in-fight ones) stay there; they are declared
-- here (KeyOwner.Declare) so /fpad keys can list them.
--
-- The switch: FamiliarPadDB.dev.keyOwner, off by default, read once at load: a change waits for /reload.
--   Off: each call writes the game's binding exactly as the part did before (same frame, same order),
--        and the owner only records who holds what.
--   On:  the owner alone writes, on a frame of its own for each level: each key's binding at a level is
--        that level's newest claim, and a higher level's is written again after a lower one's so the
--        higher stays on top. A key let go at a level only comes off that level's frame: what was under
--        it shows again as it was, under any of the game's sets that came since (no re-write, so the
--        owner never jumps over a game window that has the pad).
--
--   KeyOwner.Clear(owner, frame)                         the part's keys let go (ClearOverrideBindings)
--   KeyOwner.Click(owner, level, frame, key, button, mouse)   a key clicks a button (SetOverrideBindingClick)
--   KeyOwner.Command(owner, level, frame, key, command)  a key runs a command, or with nil lets go (SetOverrideBinding)
--   KeyOwner.Declare(owner, level, keys, what)           keys bound in secure code, for the list only
--   KeyOwner.Lines()                                     /fpad keys: each key, who holds it, at what level, what waits under it
--
-- Gamepad mode off (the lifecycle, step 5; part "KeyOwner", early in load order): the owner sleeps. Every
-- key it wrote is let go, at every level; claims made while asleep are kept, not written; on again, it wakes
-- and writes each claim as it stands. In a fight both wait for its end (ns.WhenSafe, keys); off and on again
-- in the same fight leaves the keys as they are.

local _, ns = ...
local K = {}
ns.KeyOwner = K

K.LEVELS = { "row", "feature", "gamewindow", "modal" }
local RANK = { row = 1, feature = 2, gamewindow = 3, modal = 4 }

ns.defaults.dev = ns.defaults.dev or {}
ns.defaults.dev.keyOwner = true -- On for everyone from version 1 (the author, 12 Dec 7:41 PM CT)

local claims = {} -- owner -> key -> { level, kind, target, mouse, at }
local declared = {} -- owner -> { level, keys, what }
local frameOf = {} -- owner -> the game frame its bindings went on (with the switch off)
local seq = 0
local frames = {} -- level -> the owner's frame for it, made the first time the switch is on
local asleep = false -- (Gamepad mode off: nothing written)
local part = ns.Part("KeyOwner")

-- (The switch is read once, when the saved settings are in, and holds until the next /reload: a flip
-- mid-session never changes which path writes, so no key is ever written half one way, half the other.)
local live = false
local function Saved()
	local dev = ns.db and ns.db.dev
	return type(dev) == "table" and dev.keyOwner == true
end
ns.AfterLoad(function()
	live = Saved()
end)
function K.On()
	return live
end
-- Whether the saved switch differs from the live path: it takes effect at the next /reload.
function K.ReloadPending()
	return ns.db ~= nil and Saved() ~= live
end

local function Frame(level)
	if not frames[level] then
		frames[level] = CreateFrame("Frame")
	end
	return frames[level]
end
-- Whether a frame is one of the owner's (for the tests).
function K.OwnsFrame(frame)
	for _, own in pairs(frames) do
		if own == frame then
			return true
		end
	end
	return false
end

-- The claim that holds a key now: the highest level, the newest on a tie.
local function Holder(key)
	local best, bestOwner
	for owner, keys in pairs(claims) do
		local claim = keys[key]
		if claim and (not best or RANK[claim.level] > RANK[best.level]
			or (RANK[claim.level] == RANK[best.level] and claim.at > best.at)) then
			best, bestOwner = claim, owner
		end
	end
	return best, bestOwner
end

-- The newest claim on a key at one level, or nil.
local function AtLevel(key, level)
	local best
	for _, keys in pairs(claims) do
		local claim = keys[key]
		if claim and claim.level == level and (not best or claim.at > best.at) then
			best = claim
		end
	end
	return best
end
local written = {} -- level -> key -> true: what the owner's frame for that level holds now
local function Put(key, level, claim)
	if asleep then
		return
	end
	local own = Frame(level)
	written[level] = written[level] or {}
	written[level][key] = claim and true or nil
	if not claim then
		SetOverrideBinding(own, true, key, nil)
	elseif claim.kind == "click" and claim.mouse == nil then
		SetOverrideBindingClick(own, true, key, claim.target)
	elseif claim.kind == "click" then
		SetOverrideBindingClick(own, true, key, claim.target, claim.mouse)
	else
		SetOverrideBinding(own, true, key, claim.target)
	end
end
-- (On only.) Writes a key's binding at one level; after a write, each higher level's is written again
-- so it stays newest. A key let go only comes off that level's frame.
local function Write(key, level)
	local claim = AtLevel(key, level)
	Put(key, level, claim)
	if not claim then
		return
	end
	for rank = RANK[level] + 1, #K.LEVELS do
		local higher = AtLevel(key, K.LEVELS[rank])
		if higher then
			Put(key, K.LEVELS[rank], higher)
		end
	end
end

local function Record(owner, level, gameFrame, key, kind, target, mouse)
	assert(RANK[level], "KeyOwner: level is row, feature, gamewindow or modal")
	frameOf[owner] = gameFrame
	claims[owner] = claims[owner] or {}
	if target == nil then
		claims[owner][key] = nil
	else
		seq = seq + 1
		claims[owner][key] = { level = level, kind = kind, target = target, mouse = mouse, at = seq }
	end
end

-- (The game's ClearOverrideBindings takes every binding on that frame: Start's and Double Tap's on the
-- press core's header go with the row's. So a Clear lets go of every part that bound on that frame,
-- the switch on or off, and each part sets its own again after, as before.)
function K.Clear(owner, gameFrame)
	local had = {}
	for other, keys in pairs(claims) do
		if other == owner or (gameFrame and frameOf[other] == gameFrame) then
			for key, claim in pairs(keys) do
				had[key .. "\0" .. claim.level] = { key, claim.level }
			end
			claims[other] = nil
		end
	end
	-- (Keys a secure snippet bound on its own frame, declared: never claims, so they come off that frame,
	-- asleep too. Out of a fight only, as any write.)
	if declared[owner] and gameFrame and (K.On() or asleep) and not InCombatLockdown() then
		ClearOverrideBindings(gameFrame)
	end
	if not K.On() then
		if not asleep then
			ClearOverrideBindings(gameFrame)
		end
		return
	end
	if asleep then
		return
	end
	-- (A level's frame with no claim left on it is cleared in one call, as the switch off does, not key by key:
	-- the author's 12 Dec 6:41 PM file, re-binds of 28 to 34 ms On against 14 to 22 Off.)
	local byLevel = {}
	for _, pair in pairs(had) do
		byLevel[pair[2]] = byLevel[pair[2]] or {}
		byLevel[pair[2]][pair[1]] = true
	end
	for _, level in ipairs(K.LEVELS) do
		local keys = byLevel[level]
		if keys then
			local left = false
			for _, held in pairs(claims) do
				for _, claim in pairs(held) do
					if claim.level == level then
						left = true
						break
					end
				end
				if left then
					break
				end
			end
			if not left then
				-- (Nothing on that frame: no call at all.)
				if next(written[level] or {}) then
					ClearOverrideBindings(Frame(level))
					wipe(written[level])
				end
			else
				for key in pairs(keys) do
					Write(key, level)
				end
			end
		end
	end
end

function K.Click(owner, level, gameFrame, key, button, mouse)
	Record(owner, level, gameFrame, key, "click", button, mouse)
	if asleep then
		return
	end
	if not K.On() then
		-- (The same call as the part made before: with no mouse button, four arguments, not a fifth nil.)
		if mouse == nil then
			SetOverrideBindingClick(gameFrame, true, key, button)
		else
			SetOverrideBindingClick(gameFrame, true, key, button, mouse)
		end
		return
	end
	Write(key, level)
end

function K.Command(owner, level, gameFrame, key, command)
	local before = claims[owner] and claims[owner][key]
	Record(owner, level, gameFrame, key, "command", command)
	if asleep then
		return
	end
	if not K.On() then
		SetOverrideBinding(gameFrame, true, key, command)
		return
	end
	Write(key, before and before.level or level)
end

-- Asleep: every key let go, the claims kept. Awake: each claim written again, lowest level first, oldest
-- first, as they were made.
local function Sleep()
	if K.On() then
		for level, own in pairs(frames) do
			if next(written[level] or {}) then
				ClearOverrideBindings(own)
				wipe(written[level])
			end
		end
	else
		local done = {}
		for _, gameFrame in pairs(frameOf) do
			if not done[gameFrame] then
				done[gameFrame] = true
				ClearOverrideBindings(gameFrame)
			end
		end
	end
	asleep = true
	ns.Log("bind", "key owner: asleep, every key the game's")
end
-- Every claim written again, lowest level and oldest first, so each key ends with its holder on top.
local function WriteAll()
	local list = {}
	for owner, keys in pairs(claims) do
		for key, claim in pairs(keys) do
			table.insert(list, { owner = owner, key = key, claim = claim })
		end
	end
	table.sort(list, function(a, b)
		if RANK[a.claim.level] ~= RANK[b.claim.level] then
			return RANK[a.claim.level] < RANK[b.claim.level]
		end
		return a.claim.at < b.claim.at
	end)
	for _, item in ipairs(list) do
		local claim = item.claim
		if K.On() then
			if AtLevel(item.key, claim.level) == claim then
				Put(item.key, claim.level, claim)
			end
		else
			local gameFrame = frameOf[item.owner]
			if claim.kind == "click" and claim.mouse == nil then
				SetOverrideBindingClick(gameFrame, true, item.key, claim.target)
			elseif claim.kind == "click" then
				SetOverrideBindingClick(gameFrame, true, item.key, claim.target, claim.mouse)
			else
				SetOverrideBinding(gameFrame, true, item.key, claim.target)
			end
		end
	end
	return #list
end
local function Wake()
	asleep = false
	ns.Log("bind", "key owner: awake, %d keys written again", WriteAll())
end
-- After one of the game's sets let go of the pad (RemoveSet binds the keys it held again, newest of
-- all, Core/Press.lua's stack watcher): every claim written again as it stands, with nothing
-- rebuilt. Asleep, or in a fight, it does nothing (the caller re-binds then). Returns the keys written.
function K.PutBack()
	if asleep or InCombatLockdown() then
		return nil
	end
	return WriteAll()
end
local function Settle()
	if part.on and asleep then
		Wake()
	elseif not part.on and not asleep then
		Sleep()
	end
end
local function Follow()
	if InCombatLockdown() then
		ns.WhenSafe("key owner: Gamepad mode", Settle, { kind = "keys" })
	else
		Settle()
	end
end
part.Enable = Follow
part.Disable = Follow
function K.Asleep()
	return asleep
end

function K.Declare(owner, level, keys, what)
	declared[owner] = { level = level, keys = keys, what = what }
end

-- What a part holds (for tests and the list): key -> "CLICK Button:Mouse" or the command.
function K.Held(owner)
	local list = {}
	for key, claim in pairs(claims[owner] or {}) do
		list[key] = claim.kind == "click" and ("CLICK " .. claim.target .. ":" .. (claim.mouse or "LeftButton")) or claim.target
	end
	return list
end

function K.Lines()
	local keys = {}
	for _, held in pairs(claims) do
		for key in pairs(held) do
			keys[key] = true
		end
	end
	local sorted = {}
	for key in pairs(keys) do
		table.insert(sorted, key)
	end
	table.sort(sorted)
	local lines = { ("Key owner: %s%s"):format(K.On() and "On (FamiliarPad's keys written by one owner)" or "Off (each part binds as before; recorded only)",
		asleep and "; asleep (the game's Gamepad mode is off: every key the game's)" or "") }
	if K.ReloadPending() then
		table.insert(lines, ("Key owner after /reload: %s (the switch was changed; until then the path above stays)"):format(
			K.On() and "Off" or "On"))
	end
	for _, key in ipairs(sorted) do
		local top, topOwner = Holder(key)
		local under = {}
		for owner, held in pairs(claims) do
			local claim = held[key]
			if claim and claim ~= top then
				table.insert(under, ("%s (%s)"):format(owner, claim.level))
			end
		end
		table.sort(under)
		table.insert(lines, ("%s: %s, %s, %s%s"):format(key, topOwner, top.level,
			top.kind == "click" and ("click " .. top.target) or top.target,
			#under > 0 and (" · under it: " .. table.concat(under, ", ")) or ""))
	end
	local names = {}
	for owner in pairs(declared) do
		table.insert(names, owner)
	end
	table.sort(names)
	for _, owner in ipairs(names) do
		local entry = declared[owner]
		table.insert(lines, ("In secure code: %s (%s): %s"):format(owner, entry.level, entry.what))
	end
	return lines
end

-- /fpad keys: a diagnostic, in both modes (with Gamepad mode off it is how to see every key is the game's).
local list = ns.Part("KeyList", { always = "a diagnostic: lists the keys in both modes" })
list.Command("keys", function()
	-- (Also into the saved file, kept with Debug off as the check's lines are: they were asked for.)
	for _, line in ipairs(K.Lines()) do
		ns.Print("%s", line)
		ns.Log("check", "keys: %s", line)
	end
end, "each key FamiliarPad holds, who holds it and at what level")

-- The keys bound in secure code, out of Lua's reach in a fight (Core/Press.lua's snippets): listed only.
K.Declare("ring and ping (secure)", "modal", nil,
	"while a ring is open: its stick's four keys and its page keys (FamiliarPadStick1-4, FamiliarPadMenuKeys); while a shoulder is held alone: the game's ping key")
