-- Profiles: a profile is everything FamiliarPad sets up, kept together: the binds of a spec, the
-- player's own rings, the bar and the Edit Mode places.
--
-- Each spec of each character is a profile of its own and is used automatically when that
-- spec is (its binds are FamiliarPadCharDB.binds[spec]). Saved profiles (FamiliarPadDB.profiles, by
-- name) are copies any character can take: Save As Profile keeps the one in use; Saved Profile + Copy
-- puts a saved one into the spec in use, and Undo puts back what was there for 10 minutes.
-- Share: a profile as text (Copy To Clipboard), and Import reads such text back, keeping only
-- actions FamiliarPad knows. Reset To Default empties the spec's binds, so every button is the
-- game's own again. All of it waits for the end of a fight.

local _, ns = ...

local part = ns.Part("Profiles")

ns.defaults.profiles = {} -- name -> snapshot
ns.charDefaults.undo = nil -- { at = time, snapshot } before the last copy or reset

local UNDO_SECONDS = 600
ns.BEFORE_RESET = "Before Reset" -- (the profile Reset Everything saves first: UI/Reset.lua)

-- This character, for a profile that holds every spec's binds (Before Reset): only this
-- character takes those back.
function ns.CharacterKey()
	return (UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
end
local PREFIX = "FamiliarPad1:"

local function Copy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in pairs(value) do
		copy[key] = Copy(inner)
	end
	return copy
end
ns.CopyTable = Copy

-- The spec's name: its talent tree with the most points, or "Spec n".
function ns.SpecName(group)
	group = group or ns.TalentGroup()
	local best, bestPoints
	-- (Forever has the modern C_SpecializationInfo with GetNumSpecializations; the old
	-- GetNumTalentTabs and GetTalentTabInfo are kept for other clients.)
	local info = C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo
	local tabs = (GetNumSpecializations and GetNumSpecializations()) or (GetNumTalentTabs and GetNumTalentTabs()) or 0
	for tab = 1, tabs do
		local ok, name, points, _
		if info then
			ok, _, name, _, _, _, _, points = pcall(info, tab, false, false, nil, nil, group)
		elseif GetTalentTabInfo then
			ok, name, _, points = pcall(GetTalentTabInfo, tab, false, false, group)
		end
		if ok and type(name) == "string" and type(points) == "number" and (not bestPoints or points > bestPoints) then
			best, bestPoints = name, points
		end
	end
	if best and bestPoints and bestPoints > 0 then
		return best
	end
	return "Spec " .. group
end

function ns.ProfileName(group)
	local _, class = UnitClass("player")
	local className = (LOCALIZED_CLASS_NAMES_MALE and class and LOCALIZED_CLASS_NAMES_MALE[class]) or UnitClass("player") or "?"
	return ("%s · %s · %s"):format(UnitName("player") or "?", className, ns.SpecName(group))
end

-- The bar layout in a profile (Bar Builder): its name, and the bar layout itself when it is the player's own,
-- so a profile taken to another account brings it. The settings before bar layouts (bar.layout, Show All
-- Bars) are no longer kept or written: Core/BarLayouts.lua reads them only while nothing is picked.
local OLD_BAR = { layout = true, all = true }
local function BarLayoutOf()
	local M = ns.BarLayouts
	local name, layout = M.Current()
	local clean = not M.Ready(name) and M.Validate(layout) or nil
	return { name = name, layout = clean or nil }
end

-- A profile's bar layout put in use. The player's own one it carries is kept under its name when that is free
-- or already holds the same; else under the next free name (never over another of the player's).
local function UseBarLayout(entry, bar)
	local M = ns.BarLayouts
	if type(entry) ~= "table" or type(entry.name) ~= "string" then
		-- (A profile saved before bar layouts: its Layout as the ready-made one of that name; Cross or Row with
		-- Show All Bars Off as the bar layout Upgrade step 6 makes of it, each group only while its set is held.)
		local key = type(bar) == "table" and ({ cross = "cross", row = "row", compact = "compact" })[bar.layout]
		if not key then
			return
		end
		local ready = ({ cross = "Cross", row = "Row", compact = "Compact" })[key]
		if bar.all ~= false or key == "compact" then
			M.Pick(ready)
			return
		end
		entry = { name = ready .. " (Custom)", layout = M.HeldOnly(key) }
	end
	local name = entry.name
	if type(entry.layout) == "table" and not M.Ready(name) then
		local clean = M.Validate(entry.layout)
		if not clean then
			ns.Log("bind", "profile: its bar layout %s broke a rule, not kept", name)
			return
		end
		-- (One of the player's own that is the same, under its name first, else under any: picked, never a
		-- second copy. Else kept under its name, or the next free one.)
		local wanted = ns.EncodeText(clean)
		local function Same(other)
			local layout = M.Get(other)
			return layout and not M.Ready(other) and ns.EncodeText(M.Validate(layout) or {}) == wanted
		end
		local found = Same(name) and name or nil
		for _, own in ipairs(found and {} or M.List()) do
			if not own.ready and not found and Same(own.name) then
				found = own.name
			end
		end
		if found then
			name = found
		else
			name = ns.BarKeep.FreeName(name)
			if not (name and M.Save(name, clean)) then
				return
			end
		end
	end
	if M.Get(name) then
		M.Pick(name)
	end
end

-- What's in use now, as a profile.
function ns.Snapshot()
	local bar = Copy(ns.db.bar)
	for key in pairs(OLD_BAR) do
		bar[key] = nil
	end
	return {
		version = 1,
		binds = Copy(ns.Binds()),
		rings = Copy(ns.char.rings),
		ringOptions = Copy(ns.char.ringOptions),
		bar = bar,
		barLayout = BarLayoutOf(),
		layout = { ring = Copy(ns.db.layout.ring), ringScale = ns.db.layout.ringScale, locked = Copy(ns.db.layout.locked),
			mainMenu = Copy(ns.db.layout.mainMenu), mainMenuScale = ns.db.layout.mainMenuScale,
			snap = ns.db.layout.snap, name = ns.db.layoutInUse },
	}
end

-- Puts a profile into the spec in use. Out of a fight only; returns false if not.
local function Apply(snapshot, why)
	if InCombatLockdown() then
		ns.Print("Profiles change after the fight.")
		return false
	end
	ns.char.undo = { at = GetTime(), snapshot = ns.Snapshot(), why = why, group = ns.TalentGroup() }
	-- (The game's layout it was saved with, when there is one of that name: Core/Layouts.lua; first,
	-- so the profile's own places below win.)
	local name = type(snapshot.layout) == "table" and snapshot.layout.name
	if type(name) == "string" and ns.Layouts then
		for _, entry in ipairs((ns.Layouts.List())) do
			if entry.name == name then
				ns.Layouts.Use(entry.index)
				break
			end
		end
	end
	local binds = ns.Binds()
	for _, layer in ipairs(ns.BIND_LAYERS) do
		for spot in pairs(Copy(binds[layer])) do
			for _, which in ipairs(ns.WHICH) do
				if binds[layer][spot] and binds[layer][spot][which] then
					ns.SetBind(layer, spot, which, nil)
				end
			end
			if binds[layer][spot] and binds[layer][spot].rules then
				ns.SetRules(layer, spot, nil)
			end
			if binds[layer][spot] and binds[layer][spot].off and ns.DefaultOff then
				ns.DefaultOff(layer, spot, false) -- (a default taken off: back, unless the snapshot has it off)
			end
		end
	end
	for layer, spots in pairs(snapshot.binds or {}) do
		if ns.LAYER_NAME[layer] then
			for spot, entry in pairs(spots) do
				if ns.CanBind(layer, spot) and type(entry) == "table" then
					for _, which in ipairs(ns.WHICH) do
						if ns.ValidAction(entry[which]) then
							ns.SetBind(layer, spot, which, entry[which])
						end
					end
					if type(entry.rules) == "table" then -- (Button rules; SetRules drops any it can't use)
						ns.SetRules(layer, spot, entry.rules)
					end
					if entry.off == true and ns.DefaultOff then
						ns.DefaultOff(layer, spot, true)
					end
				end
			end
		end
	end
	if type(snapshot.rings) == "table" then
		ns.char.rings = Copy(snapshot.rings)
		ns.char.ringOptions = type(snapshot.ringOptions) == "table" and Copy(snapshot.ringOptions) or {}
		if ns.RebuildRings then ns.RebuildRings("profile") end
	end
	if type(snapshot.bar) == "table" then
		for key, value in pairs(snapshot.bar) do
			if (ns.defaults.bar[key] ~= nil or key == "at") and not OLD_BAR[key] then
				ns.db.bar[key] = Copy(value)
			end
		end
		if ns.UI.Bar and ns.UI.Bar.Place then ns.UI.Bar.Place() end
	end
	if snapshot.barLayout ~= nil or type(snapshot.bar) == "table" then
		UseBarLayout(snapshot.barLayout, snapshot.bar)
	end
	if type(snapshot.layout) == "table" then
		ns.db.layout.ring = Copy(snapshot.layout.ring)
		ns.db.layout.ringScale = tonumber(snapshot.layout.ringScale) or 1
		local menu = snapshot.layout.mainMenu
		ns.db.layout.mainMenu = type(menu) == "table" and tonumber(menu.x) and tonumber(menu.y)
			and { x = tonumber(menu.x), y = tonumber(menu.y) } or nil
		ns.db.layout.mainMenuScale = tonumber(snapshot.layout.mainMenuScale) or 1
		ns.db.layout.locked = type(snapshot.layout.locked) == "table" and Copy(snapshot.layout.locked) or {}
		if ns.PlaceRings then ns.PlaceRings() end
	end
	-- (Before Reset, on the character that saved it: every spec's binds and the settings too.)
	if type(snapshot.allBinds) == "table" and snapshot.owner == ns.CharacterKey() then
		local current = ns.TalentGroup()
		for group, binds in pairs(snapshot.allBinds) do
			if group ~= current and type(binds) == "table" then
				ns.char.binds[group] = Copy(binds)
				ns.char.sharedIn[group] = nil -- (the merge marks the account's again: Core/Shared.lua)
			end
		end
	end
	if type(snapshot.settings) == "table" and ns.ApplySettings then
		ns.ApplySettings(snapshot.settings)
	end
	ns.Log("bind", "profile: %s", why or "applied")
	return true
end
-- (Its binds go in one by one through ns.SetBind; the account's shared ones are merged back once, at the
-- end: Core/Shared.lua.)
function ns.ApplyProfile(snapshot, why)
	if ns.SharedHold then
		return ns.SharedHold(Apply, snapshot, why)
	end
	return Apply(snapshot, why)
end

-- Reset Everything's own part (the settings are UI/Reset.lua's): this character's binds in every
-- spec, its rings and their options, and the layout (where rings, the Main Menu and the bar
-- sit), as FamiliarPad came. My Account rings stay: every character of the account has them.
function ns.ResetSetup()
	local current = ns.TalentGroup()
	for group in pairs(ns.char.binds) do
		if group ~= current then
			ns.char.binds[group] = nil
			ns.char.sharedIn[group] = nil -- (Core/Shared.lua)
		end
	end
	-- (This spec's binds, rings and layout the way a copied profile goes in: one way for both.)
	local done = ns.ApplyProfile({ binds = {}, rings = Copy(ns.charDefaults.rings), ringOptions = {},
		layout = Copy(ns.defaults.layout) }, "reset everything")
	ns.char.undo = nil -- (the way back is the profile Before Reset: an Undo would bring back only part)
	for key, value in pairs(ns.defaults.layout) do
		ns.db.layout[key] = Copy(value)
	end
	ns.db.bar.at = nil
	if ns.PlaceRings then ns.PlaceRings() end
	if ns.UI.Bar and ns.UI.Bar.Place then ns.UI.Bar.Place() end
	return done
end

function ns.SaveProfile(name)
	ns.db.profiles[name] = ns.Snapshot()
	ns.Log("ui", "profile saved: %s", name)
	return name
end

function ns.CopyProfile(name)
	local snapshot = ns.db.profiles[name]
	return snapshot ~= nil and ns.ApplyProfile(snapshot, "copied " .. name)
end

function ns.DeleteProfile(name)
	ns.db.profiles[name] = nil
end

-- Reset To Default: no binds, so every button is the game's own again.
function ns.ResetProfile()
	return ns.ApplyProfile({ binds = {} }, "reset")
end

-- Undo works for 10 minutes, in the spec it was made in, until the game restarts (GetTime
-- starts again from the computer's start then, so a clock that went back means it is over).
-- It puts back the whole profile as it was: what was bound after the change goes too.
function ns.UndoLeft()
	local undo = ns.char.undo
	if not undo or undo.group ~= nil and undo.group ~= ns.TalentGroup() then
		return nil
	end
	local since = GetTime() - undo.at
	if since < 0 or since > UNDO_SECONDS then
		return nil
	end
	return UNDO_SECONDS - since, undo.why
end
function ns.CanUndo()
	return ns.UndoLeft() ~= nil
end

function ns.UndoProfile()
	if not ns.CanUndo() then
		return false
	end
	local snapshot = ns.char.undo.snapshot
	local done = ns.ApplyProfile(snapshot, "undo")
	ns.char.undo = nil
	return done
end

-- Profiles as text: numbers, words (as hex, so any letter survives a paste), true / false and
-- tables, with a short prefix. Read back by its own reader, never run as code.
local function Encode(value, out)
	local kind = type(value)
	if kind == "number" then
		table.insert(out, "n" .. tostring(value) .. ";")
	elseif kind == "string" then
		table.insert(out, "s" .. value:gsub(".", function(c) return ("%02x"):format(c:byte()) end) .. ";")
	elseif kind == "boolean" then
		table.insert(out, value and "t" or "f")
	elseif kind == "table" then
		table.insert(out, "{")
		local keys = {}
		for key in pairs(value) do
			if type(key) == "string" or type(key) == "number" then
				table.insert(keys, key)
			end
		end
		table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
		for _, key in ipairs(keys) do
			Encode(key, out)
			Encode(value[key], out)
		end
		table.insert(out, "}")
	end
end

-- (The one text form, also for a bar layout's code: Core/BarKeep.lua.)
function ns.EncodeText(value)
	local out = {}
	Encode(value, out)
	return table.concat(out)
end

function ns.ProfileText(snapshot)
	local out = {}
	Encode(snapshot, out)
	return PREFIX .. table.concat(out)
end

local function Decode(text, at, depth)
	if depth > 20 then
		error("too deep")
	end
	local c = text:sub(at, at)
	if c == "n" then
		local stop = text:find(";", at, true)
		local number = stop and tonumber(text:sub(at + 1, stop - 1))
		if not number then error("bad number") end
		return number, stop + 1
	elseif c == "s" then
		local stop = text:find(";", at, true)
		local hex = stop and text:sub(at + 1, stop - 1)
		if not hex or #hex % 2 == 1 or hex:find("[^%x]") then error("bad word") end
		return (hex:gsub("%x%x", function(pair) return string.char(tonumber(pair, 16)) end)), stop + 1
	elseif c == "t" or c == "f" then
		return c == "t", at + 1
	elseif c == "{" then
		local result = {}
		at = at + 1
		while text:sub(at, at) ~= "}" do
			if at > #text then error("unfinished") end
			local key, value
			key, at = Decode(text, at, depth + 1)
			value, at = Decode(text, at, depth + 1)
			if type(key) == "table" or type(key) == "boolean" then error("bad key") end
			result[key] = value
		end
		return result, at + 1
	end
	error("bad text")
end

-- Read back from at, never run: the value, or nil and why not (damaged, or nested past 20).
function ns.DecodeText(text, at)
	local ok, value, stop = pcall(Decode, text, at or 1, 0)
	if not ok then
		return nil, "damaged"
	end
	if stop ~= #text + 1 then
		return nil, "damaged" -- (letters after its end: cut from something else, or added to)
	end
	return value
end

-- A shared text can't carry code: a ring's chat slice runs its text as a macro, so from a
-- text only FamiliarPad's own say / chat lines and one-word emotes (/wave) are kept; other slices
-- keep only their kind, id and name.
local SLICE_KINDS = { spell = true, item = true, macro = true, pet = true, marker = true, toy = true, special = true }
local function SafeChat(text)
	return type(text) == "string" and not text:find("[\r\n]")
		and (text:match("^/fpad say [^/]") or text:match("^/fpad chat") or text:match("^/%a+$")) ~= nil
end
local function SafeRings(rings)
	if type(rings) ~= "table" then
		return nil
	end
	local safe = {}
	for id, ring in pairs(rings) do
		if type(id) == "string" and type(ring) == "table" and type(ring.name) == "string" and type(ring.slices) == "table" then
			local slices = {}
			for _, slice in ipairs(ring.slices) do
				if type(slice) == "table" and slice.kind == "chat" and SafeChat(slice.text) and type(slice.name) == "string" then
					table.insert(slices, { kind = "chat", name = slice.name, text = slice.text,
						icon = tonumber(slice.icon) })
				elseif type(slice) == "table" and SLICE_KINDS[slice.kind] then
					table.insert(slices, { kind = slice.kind, id = tonumber(slice.id),
						name = type(slice.name) == "string" and slice.name or nil })
				end
			end
			safe[id] = { name = ring.name:sub(1, 32), slices = slices }
		end
	end
	return safe
end
ns.SafeRings = SafeRings

-- The profile in a shared text, or nil and why not.
function ns.ReadProfileText(text)
	text = (text or ""):gsub("%s", "")
	if text:sub(1, #PREFIX) ~= PREFIX then
		return nil, "not a FamiliarPad profile"
	end
	local ok, value = pcall(Decode, text, #PREFIX + 1, 0)
	if not ok or type(value) ~= "table" or type(value.binds) ~= "table" then
		return nil, "the text is damaged"
	end
	value.rings = SafeRings(value.rings)
	return value
end

part.Command("profile", function(rest)
	if rest == "save" then
		ns.Print("saved as %s", ns.SaveProfile(ns.ProfileName()))
	elseif rest == "undo" then
		ns.Print(ns.UndoProfile() and "undone" or "nothing to undo")
	else
		ns.Print("profile in use: %s", ns.ProfileName())
	end
end, "the profile in use; profile save, profile undo")
