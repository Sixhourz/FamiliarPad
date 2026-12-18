-- Starter Set (docs/SPEC.md "Starter Set for new characters"): the player's usual buttons for a new
-- character. Settings are the account's already; binds and the bar layout picked are each character's,
-- and one class's spells mean nothing to another. So the Starter Set keeps a spec's bar layout and its
-- binds that every character can use, and a character's first login with FamiliarPad gets it, through
-- the one way a profile goes in (ns.ApplyProfile: Undo takes it off).
--
--   ns.StarterOf(snapshot)   the part of a profile (ns.Snapshot) every character can use, and how many
--                            binds went in and how many were left out: starter, kept, left
--   ns.SaveStarter()         keeps the spec in use's as FamiliarPadDB.starter = { from, snapshot }
--   ns.ClearStarter()
--   ns.Starter()             FamiliarPadDB.starter, or nil
--
-- Owed: FamiliarPadCharDB.starterOwed[group] = true, written once when the character's saved file is new
-- and a Starter Set exists; each spec takes it the first time it is in use with nothing bound, then the
-- mark goes. A character that had a saved file before is never owed one.

local _, ns = ...

local part = ns.Part("Starter")

ns.charDefaults.starterOwed = {}

-- Rings every character has: the account's own ("acct<n>"), Quick Chat (made for each character,
-- Core/Chat.lua) and the ones FamiliarPad fills from bags and the game for anyone (Core/RingSources.lua).
-- The class and pet rings and a character's own rings are left out.
local SHARED_RINGS = { fooddrink = true, potions = true, questitems = true, markers = true }

local function AnyCharacterHas(action)
	if not ns.ValidAction(action) then
		return false
	end
	if action.kind == "spell" then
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
		return SHARED_RINGS[id] or id == ns.QUICK_CHAT_RING or (type(id) == "string" and id:find("^acct") ~= nil)
	end
	return true
end
ns.StarterKeeps = AnyCharacterHas

local function Count(entry)
	local count = 0
	for _, which in ipairs(ns.WHICH) do
		if entry[which] then
			count = count + 1
		end
	end
	return count
end

function ns.StarterOf(snapshot)
	local binds, kept, left = {}, 0, 0
	for layer, spots in pairs(type(snapshot.binds) == "table" and snapshot.binds or {}) do
		for spot, entry in pairs(type(spots) == "table" and spots or {}) do
			if type(entry) == "table" then
				local out = {}
				for _, which in ipairs(ns.WHICH) do
					if AnyCharacterHas(entry[which]) then
						out[which] = ns.CopyTable(entry[which])
					end
				end
				kept, left = kept + Count(out), left + Count(entry) - Count(out)
				if type(entry.rules) == "table" then
					local rules = {}
					for _, rule in ipairs(entry.rules) do
						if type(rule) == "table" and AnyCharacterHas(rule.action) then
							table.insert(rules, ns.CopyTable(rule))
						end
					end
					out.rules = #rules > 0 and rules or nil
				end
				-- (Off: a default the player took off stays off; a game face action that left only for an
				-- action left out comes back, so the button isn't empty.)
				if entry.off and (out.combat or not entry.combat) then
					out.off = true
				end
				if next(out) then
					binds[layer] = binds[layer] or {}
					binds[layer][spot] = out
				end
			end
		end
	end
	return { version = 1, binds = binds, barLayout = ns.CopyTable(snapshot.barLayout) }, kept, left
end

function ns.Starter()
	local starter = ns.db and ns.db.starter
	return type(starter) == "table" and type(starter.snapshot) == "table" and starter or nil
end

function ns.SaveStarter()
	local snapshot, kept, left = ns.StarterOf(ns.Snapshot())
	ns.db.starter = { from = ns.ProfileName(), snapshot = snapshot, kept = kept, left = left }
	ns.Log("ui", "starter set saved from %s: %d binds, %d left out", ns.db.starter.from, kept, left)
	return kept, left
end

function ns.ClearStarter()
	ns.db.starter = nil
	ns.Log("ui", "starter set cleared")
end

-- (Read at load: Core/Init.lua says whether this character's saved file is new.)
ns.AfterLoad(function()
	if ns.freshChar and ns.Starter() then
		ns.char.starterOwed = { [1] = true, [2] = true }
	end
end)

local function Bound(group)
	for _, spots in pairs(ns.char.binds[group] or {}) do
		if next(spots) then
			return true
		end
	end
	return false
end

local function Give()
	-- (Off: Enable gives it once the mode is on. Also for a wait on the fight's end that comes due after
	-- the mode went off: the queue isn't one of the part's doors.)
	if not part.on then
		return
	end
	local owed = ns.char.starterOwed
	local group = ns.TalentGroup()
	if not owed[group] then
		return
	end
	local starter = ns.Starter()
	if not starter then
		ns.char.starterOwed = {}
		return
	end
	if InCombatLockdown() then
		ns.WhenSafe("starter set", Give, { kind = "secure" })
		return
	end
	owed[group] = nil
	if Bound(group) then
		ns.Log("bind", "starter set: spec %d has binds, left alone", group)
		return
	end
	if ns.ApplyProfile(ns.CopyTable(starter.snapshot), "starter set") then
		local bar = type(starter.snapshot.barLayout) == "table" and starter.snapshot.barLayout.name
		ns.Print("Starter Set on: %d binds%s. Profiles › Undo takes it off.", starter.kept or 0,
			bar and (", Button Layout " .. bar) or "")
	end
end

function part.Enable()
	-- (A moment after the login, so the game's bars are read before the binds go on them.)
	part.After(1, Give)
end

part.On("ACTIVE_TALENT_GROUP_CHANGED", function()
	part.After(0, Give)
end)
