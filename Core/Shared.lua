-- Shared binds (docs/SPEC.md "Shared binds, as the game shares key bindings"): the game keeps key
-- bindings for the whole account and action bars for each character; FamiliarPad's binds do the same.
-- An action every character can use (ns.SharedKind) put on a button is the account's, in
-- FamiliarPadDB.sharedBinds[layer][spot][which]; a spell, and what the game keeps in one of its action
-- slots, is the character's, in FamiliarPadCharDB.binds as before.
--
-- The account's actions are written into each spec's binds (ns.Binds) where the character has nothing
-- of its own, so every reader of binds sees one table; FamiliarPadCharDB.sharedIn[group][layer][spot]
-- [which] = true marks which ones came from the account ("off" too: the game's face action that a
-- shared In Combat action took off its bare button). Character Specific Keybindings (ns.char.ownBinds)
-- turns all of it off for one character, as the game's tick box does.
--
--   ns.SharedKind(action)                 whether every character can use it (no slot needed)
--   ns.SharedBindsOn()                    whether this character shares (Character Specific Keybindings Off)
--   ns.SetOwnBinds(on)                    Character Specific Keybindings
--   ns.SharedMerge(group)                 the account's actions into a spec's binds (and the gone ones out)
--   ns.SharedAfterBind(layer, spot, which, group, before)   from ns.SetBind, after it wrote
--   ns.SharedHold(fn)                     runs fn with the merge after each bind held to its end (a profile)
--
-- Nothing here calls the game but to read macro numbers and slots; data only, so the merge runs at load
-- and a character from before is met at its login, in both modes (as the saved settings' upgrade is).

local _, ns = ...

ns.charDefaults.ownBinds = false
ns.charDefaults.sharedIn = {}
ns.charDefaults.sharedReady = false -- (false: a character from before shared binds, met once at load)

-- Rings every character has: My Account's ("acct<n>"), Quick Chat (each character's own copy,
-- Core/Chat.lua) and the ones FamiliarPad fills from bags and the game for anyone
-- (Core/RingSources.lua). Class and pet rings, the spellbook's flyouts and a character's own are not.
local SHARED_RINGS = { fooddrink = true, potions = true, questitems = true, markers = true }
local SLOT_KINDS = { spell = true, item = true, macro = true } -- (what the game's action slots hold)

function ns.SharedKind(action)
	if not ns.ValidAction(action) or action.kind == "spell" then
		return false
	end
	if action.kind == "macro" then
		-- (An account macro: numbered from 1 up to the account's last; a character's come after.)
		local index = GetMacroIndexByName and GetMacroIndexByName(action.name) or 0
		local last = Constants and Constants.MacroConsts and Constants.MacroConsts.MAX_ACCOUNT_MACROS or 120
		return index > 0 and index <= last
	end
	if action.kind == "ring" then
		local id = action.name
		return SHARED_RINGS[id] or id == ns.QUICK_CHAT_RING or (type(id) == "string" and id:find("^acct") ~= nil) or false
	end
	return true
end

-- Whether a bind goes to the account: a shared kind, and not one the game keeps in the button's action slot.
local function Shares(layer, spot, which, action)
	if not ns.SharedKind(action) then
		return false
	end
	return not (which == "combat" and SLOT_KINDS[action.kind] and ns.CrossbarSlot and ns.CrossbarSlot(layer, spot))
end

function ns.SharedBindsOn()
	return ns.char ~= nil and not ns.char.ownBinds
end

local function Account()
	if type(ns.db.sharedBinds) ~= "table" then
		ns.db.sharedBinds = {}
	end
	return ns.db.sharedBinds
end

local function Tags(group, layer, spot, make)
	local all = ns.char.sharedIn
	if not make then
		return all[group] and all[group][layer] and all[group][layer][spot]
	end
	all[group] = all[group] or {}
	all[group][layer] = all[group][layer] or {}
	all[group][layer][spot] = all[group][layer][spot] or {}
	return all[group][layer][spot]
end

local function Untag(group, layer, spot, key)
	local tags = Tags(group, layer, spot)
	if not tags then
		return
	end
	tags[key] = nil
	if next(tags) == nil then
		ns.char.sharedIn[group][layer][spot] = nil
		if next(ns.char.sharedIn[group][layer]) == nil then
			ns.char.sharedIn[group][layer] = nil
		end
	end
end

local function Same(a, b)
	return type(a) == "table" and type(b) == "table" and a.kind == b.kind and a.id == b.id and a.name == b.name
		and a.text == b.text
end

local function Copy(action)
	return { kind = action.kind, id = action.id, name = action.name, text = action.text }
end

local held = 0 -- (a profile going in: merged once at its end, ns.SharedHold)

-- The account's actions into a spec's binds where the character has nothing of its own; one the account
-- no longer has (or changed) taken out or brought up to date.
function ns.SharedMerge(group)
	if not ns.char or not ns.db then
		return
	end
	group = group or ns.TalentGroup()
	local binds = ns.char.binds[group]
	if type(binds) ~= "table" then
		return -- (made, and merged, by ns.Binds when first asked for)
	end
	local account = ns.SharedBindsOn() and Account() or {}
	local function Entry(layer, spot)
		binds[layer] = binds[layer] or {}
		binds[layer][spot] = binds[layer][spot] or {}
		return binds[layer][spot]
	end
	local function Tidy(layer, spot)
		local entry = binds[layer] and binds[layer][spot]
		if entry and next(entry) == nil then
			binds[layer][spot] = nil
		end
	end
	-- What came from the account: still there, changed, or gone.
	for layer, spots in pairs(ns.CopyTable(ns.char.sharedIn[group] or {})) do
		for spot, tags in pairs(spots) do
			local entry = Entry(layer, spot)
			for key in pairs(tags) do
				if key ~= "off" then
					local want = account[layer] and account[layer][spot] and account[layer][spot][key]
					if want then
						entry[key] = Copy(want)
					else
						entry[key] = nil
						Untag(group, layer, spot, key)
					end
				end
			end
			-- (The game's face action the account's In Combat action took off: back once nothing is In
			-- Combat there; the character's own action there keeps it off, as its own.)
			local now = Tags(group, layer, spot)
			if tags.off and not (now and now.combat) then
				if not entry.combat then
					entry.off = nil
				end
				Untag(group, layer, spot, "off")
			end
			Tidy(layer, spot)
		end
	end
	-- What the account has, on the buttons the character left empty.
	for layer, spots in pairs(account) do
		for spot, entry in pairs(spots) do
			if ns.LAYER_NAME[layer] and ns.SPOT[spot] and ns.CanBind(layer, spot) then
				for _, which in ipairs(ns.WHICH) do
					local want = entry[which]
					local mine = binds[layer] and binds[layer][spot]
					if mine and Same(mine[which], want) then
						-- (The same action as the account's on the same button is the account's: a spec put back
						-- whole, Before Reset, or one from before shared binds.)
						Tags(group, layer, spot, true)[which] = true
					elseif ns.ValidAction(want) and not (mine and mine[which]) then
						local into = Entry(layer, spot)
						into[which] = Copy(want)
						Tags(group, layer, spot, true)[which] = true
						-- (In Combat on a bare face button takes the game's own action off it, as ns.SetBind does.)
						if which == "combat" and layer == "" and ns.GAME_FACE and ns.GAME_FACE[spot] and not into.off then
							into.off = true
							Tags(group, layer, spot, true).off = true
						end
					end
				end
			end
		end
	end
end

local function MergeAll()
	for group in pairs(ns.char.binds) do
		ns.SharedMerge(group)
	end
end

-- From ns.SetBind, once it has written. before: { tagged, slot } as they were before the write (whether
-- the field came from the account, and whether the game's slot held something for In Combat).
function ns.SharedAfterBind(layer, spot, which, group, before)
	if not ns.SharedBindsOn() then
		return
	end
	group = group or ns.TalentGroup()
	local entry = ns.Binds(group)[layer][spot]
	local now = entry and entry[which]
	local account = Account()
	if now == nil then
		Untag(group, layer, spot, which)
		if before.tagged and not before.slot then
			-- (The account's action taken off: from every character. What the game's slot held was this
			-- character's, so taking that off leaves the account's.)
			local spots = account[layer]
			if spots and spots[spot] then
				spots[spot][which] = nil
				if next(spots[spot]) == nil then spots[spot] = nil end
				if next(spots) == nil then account[layer] = nil end
			end
			ns.Log("bind", "shared: %s %s off for the account", ns.BindName(layer, spot), which)
		end
	elseif Shares(layer, spot, which, now) then
		account[layer] = account[layer] or {}
		account[layer][spot] = account[layer][spot] or {}
		account[layer][spot][which] = Copy(now)
		Tags(group, layer, spot, true)[which] = true
		if which == "combat" and entry.off and layer == "" and ns.GAME_FACE and ns.GAME_FACE[spot] then
			Tags(group, layer, spot, true).off = true
		end
		ns.Log("bind", "shared: %s %s for the account", ns.BindName(layer, spot), which)
	else
		Untag(group, layer, spot, which)
	end
	if held == 0 then
		MergeAll()
	end
end

-- A ring renamed, moved or deleted (Core/Rings.lua's Rebind): the account's binds of it follow, or go when
-- the ring is no longer one every character has.
function ns.SharedRebindRing(from, to)
	local account = ns.db and type(ns.db.sharedBinds) == "table" and ns.db.sharedBinds or {}
	local keep = to and ns.SharedKind({ kind = "ring", name = to })
	for _, spots in pairs(account) do
		for spot, entry in pairs(spots) do
			for _, which in ipairs(ns.WHICH) do
				local action = entry[which]
				if action and action.kind == "ring" and action.name == from then
					entry[which] = keep and { kind = "ring", name = to } or nil
				end
			end
			if next(entry) == nil then
				spots[spot] = nil
			end
		end
	end
	if ns.char and held == 0 then
		MergeAll()
	end
end

-- Whether a field of a spec's binds came from the account.
function ns.SharedTagged(layer, spot, which, group)
	local tags = ns.char and Tags(group or ns.TalentGroup(), layer, spot)
	return tags and tags[which] and true or false
end

-- A profile, a spec copy or a reset goes in through ns.SetBind one field at a time: the account's
-- actions are merged back once, at its end, not between its clearing and its filling.
function ns.SharedHold(fn, ...)
	held = held + 1
	local results = { pcall(fn, ...) }
	held = held - 1
	if held == 0 then
		MergeAll()
	end
	if not results[1] then
		error(results[2], 0)
	end
	return unpack(results, 2)
end

-- Character Specific Keybindings. On: the binds now are this character's own (as the game copies the
-- account set to the character); nothing goes to or comes from the account. Off: its own shared
-- actions go (not what the game's slots hold) and the account's come in.
function ns.SetOwnBinds(on)
	on = on and true or false
	if ns.char.ownBinds == on then
		return
	end
	ns.char.ownBinds = on
	if on then
		ns.char.sharedIn = {}
	else
		for group, binds in pairs(ns.char.binds) do
			for layer, spots in pairs(binds) do
				for spot, entry in pairs(spots) do
					for _, which in ipairs(ns.WHICH) do
						if Shares(layer, spot, which, entry[which]) then
							entry[which] = nil
							-- (Nothing In Combat left on a bare face button: the game's own action back.)
							if which == "combat" and layer == "" and ns.GAME_FACE and ns.GAME_FACE[spot] then
								entry.off = nil
							end
						end
					end
					if next(entry) == nil then
						spots[spot] = nil
					end
				end
			end
			ns.SharedMerge(group)
		end
	end
	if ns.BarLayouts and ns.BarLayouts.OwnPick then
		ns.BarLayouts.OwnPick(on)
	end
	ns.Log("bind", "Character Specific Keybindings %s", on and "On" or "Off")
	if ns.ApplyBinds then
		ns.ApplyBinds("Character Specific Keybindings")
	end
end

-- A character from before shared binds keeps every bind it has as its own (they still win); the first such
-- character gives the account its shared actions and its Button Layout, and on any later one the same action
-- on the same button, and the same Button Layout, become the account's. At the login, not at load: the
-- game's macros (whether one is the account's) are read by then. A new character has nothing to keep.
local function Migrate()
	ns.char.sharedReady = true
	if ns.freshChar or ns.char.ownBinds then
		return
	end
	local account = Account()
	local seed = not ns.db.sharedSeeded
	ns.db.sharedSeeded = true
	local groups = {}
	for group in pairs(ns.char.binds) do
		table.insert(groups, group)
	end
	table.sort(groups)
	for _, group in ipairs(groups) do
		for layer, spots in pairs(ns.char.binds[group]) do
			for spot, entry in pairs(spots) do
				for _, which in ipairs(ns.WHICH) do
					local action = entry[which]
					if Shares(layer, spot, which, action) and not ns.SharedTagged(layer, spot, which, group) then
						local have = account[layer] and account[layer][spot] and account[layer][spot][which]
						if seed and not have then
							account[layer] = account[layer] or {}
							account[layer][spot] = account[layer][spot] or {}
							account[layer][spot][which] = Copy(action)
							have = action
						end
						if Same(have, action) then
							Tags(group, layer, spot, true)[which] = true
							if which == "combat" and entry.off and layer == "" and ns.GAME_FACE and ns.GAME_FACE[spot] then
								Tags(group, layer, spot, true).off = true
							end
						end
					end
				end
			end
		end
	end
	-- (Its Button Layout for every spec: the account's when the account has none yet or it is the same.)
	local picks = type(ns.char.barLayout) == "table" and ns.char.barLayout or nil
	if picks and picks.all then
		if seed and not ns.db.barLayoutPick then
			ns.db.barLayoutPick = picks.all
		end
		if picks.all == ns.db.barLayoutPick then
			picks.all = nil
		end
	end
	MergeAll()
	if ns.ApplyBinds and ns.PadModeOn() then
		ns.ApplyBinds("shared binds")
	end
end

ns.AfterLoad(MergeAll)

local part = ns.Part("Shared", { always = "saved settings: a character from before shared binds is met at its login in both modes" })
part.On("PLAYER_LOGIN", function()
	if not ns.char.sharedReady then
		Migrate()
	end
end)
