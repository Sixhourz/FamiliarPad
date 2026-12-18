-- Saved binds: for each talent group, each layer and each spot, what the button does.
--
--   FamiliarPadCharDB.binds[group][layer][spot] = { combat = action, idle = action, hold = action }
--
-- combat is the In Combat action, and also what the button does out of a fight when idle is
-- empty. idle is the Out of Combat action (Interact on A, Eat / Drink). hold fires after half a
-- second held (built later). An action is a small table:
--   { kind = "spell", id = 12294 }   { kind = "item", id = 5512 }
--   { kind = "macro", name = "Mount" }   { kind = "command", name = "JUMP" }
-- A command is a game binding (JUMP, INTERACTTARGET, TOGGLEWORLDMAP, TARGETNEARESTENEMY...).
-- { kind = "ring", name = "auras" } opens a ring (Core/Rings.lua) while the button is held.
-- Nothing here calls the game but to read names; Core/Press.lua turns binds into buttons.

local _, ns = ...

ns.charDefaults.binds = {}

local KINDS = { spell = true, item = true, macro = true, command = true, ring = true, special = true, chat = true }
ns.WHICH = { "combat", "idle", "hold" }

function ns.ValidAction(action)
	if type(action) ~= "table" or not KINDS[action.kind] then
		return false
	end
	if action.kind == "spell" or action.kind == "item" then
		return type(action.id) == "number"
	end
	if action.kind == "special" then
		return ns.SPECIALS ~= nil and ns.SPECIALS[action.name] ~= nil
	end
	if action.kind == "chat" then -- a quick chat phrase: its label (name) and the macro text it runs
		return type(action.name) == "string" and type(action.text) == "string" and action.text ~= ""
	end
	return type(action.name) == "string" and action.name ~= ""
end

function ns.TalentGroup()
	return ns.API.GetActiveSpecGroup() or 1
end

-- The binds of a talent group (the one in use by default), made if missing.
-- (A table already made whole is handed straight back: a re-bind and the bar ask thousands of times,
-- held list item 21. Kept by the table itself, so a profile or a reset that puts in a new one is
-- made whole again; a layer emptied to nil is too.)
local whole = setmetatable({}, { __mode = "k" })
function ns.Binds(group)
	group = group or ns.TalentGroup()
	local all = ns.char.binds
	local binds = all[group]
	if binds and whole[binds] and binds[""] then
		return binds
	end
	local made = binds == nil
	binds = binds or {}
	all[group] = binds
	for _, layer in ipairs(ns.BIND_LAYERS) do
		binds[layer] = binds[layer] or {}
	end
	whole[binds] = true
	-- (A spec's binds made now: the account's shared actions in, Core/Shared.lua.)
	if made and ns.SharedMerge then
		ns.SharedMerge(group)
	end
	return binds
end

function ns.GetBind(layer, spot, group)
	return ns.Binds(group)[layer][spot]
end

-- Sets one action of a button (which: "combat", "idle" or "hold"); nil clears it. Then the
-- buttons are made again, now or once the fight is over.
function ns.SetBind(layer, spot, which, action, group)
	assert(ns.LAYER_NAME[layer], "no layer " .. tostring(layer))
	assert(ns.SPOT[spot], "no spot " .. tostring(spot))
	assert(ns.CanBind(layer, spot), "a shoulder button has no place on a shoulder layer")
	assert(which == "combat" or which == "idle" or which == "hold", "which is combat, idle or hold")
	assert(action == nil or ns.ValidAction(action), "not an action")
	local binds = ns.Binds(group)
	local entry = binds[layer][spot] or {}
	-- (Shared binds, Core/Shared.lua: whether this field came from the account, and whether the game's
	-- slot held this button's In Combat action, read before the write.)
	local before = ns.SharedAfterBind and { tagged = ns.SharedTagged(layer, spot, which, group),
		slot = which == "combat" and ns.CrossbarAction and ns.CrossbarAction(layer, spot) ~= nil
		and (group == nil or group == ns.TalentGroup()) }
	-- The game's own face actions are actions like any other, one per button (the author, 11 Dec: "the
	-- full gamepad should be rebindable"; Inspect came back on Y once the spell over it moved).
	-- Something put on a bare face button takes the game's action off it, and it stays off when
	-- that leaves; the game's own action put back on its own button is the game's button again.
	-- Only its Binds row (that), Reset To Default and Undo bring it back (ns.SetGameFaceOff).
	local face = layer == "" and ns.GAME_FACE and ns.GAME_FACE[spot]
	if face then
		if action and ((action.kind == "command" and action.name == face.name)
			or (face.as and action.kind == face.as.kind and action.name == face.as.name)) then
			action = nil
			entry[which] = nil
			if not entry.combat then
				entry.off = nil
			end
		elseif which == "combat" and (action or entry.combat) then
			entry.off = true
		end
	end
	-- (rankKept: a lower rank picked on purpose with Show All Spell Ranks; New Rank leaves it, Core/NewRank.lua.)
	entry[which] = action and { kind = action.kind, id = action.id, name = action.name, text = action.text,
		rankKept = action.rankKept or nil } or nil
	binds[layer][spot] = next(entry) and entry or nil
	-- The In Combat action of a button with a crossbar slot lives in that slot, so the game's
	-- own bar and the spellbook's Bind agree with FamiliarPad.
	if which == "combat" and ns.SetCrossbar then
		ns.SetCrossbar(layer, spot, action)
	end
	ns.Log("bind", "%s %s: %s", ns.BindName(layer, spot), which, ns.ActionText(action))
	if before then
		ns.SharedAfterBind(layer, spot, which, group, before)
	end
	if ns.ApplyBinds then
		ns.ApplyBinds("bind changed")
	end
end

-- An action's name for screens and the log: "Mortal Strike", "Hearthstone", "Jump".
function ns.ActionText(action)
	if not action then
		return "Not Bound"
	end
	if action.kind == "action" then
		return action.shows and ns.ActionText(action.shows) or "Not Bound"
	end
	if action.kind == "spell" then
		local name = action.name or C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(action.id)
		return name or ("spell " .. tostring(action.id))
	elseif action.kind == "item" or action.kind == "toy" then
		local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(action.id)
		return name or ("item " .. action.id)
	elseif action.kind == "macro" then
		return action.name
	elseif action.kind == "ring" then
		local ring = ns.rings and ns.rings[action.name]
		return "Ring: " .. (ring and ring.name or action.name)
	elseif action.kind == "pet" then
		local name = GetPetActionInfo and GetPetActionInfo(action.id)
		return name and (_G[name] or name) or ("Pet Action " .. action.id)
	elseif action.kind == "marker" then
		return _G["RAID_TARGET_" .. action.id] or ("Marker " .. action.id)
	elseif action.kind == "special" then
		local special = ns.SPECIALS and ns.SPECIALS[action.name]
		return special and special.text or action.name
	elseif action.kind == "chat" then
		return action.name
	elseif action.kind == "menu" then
		return action.text or action.name
	end
	-- A game face button ("game", shown only) is named by its binding or its own word: Inspect, Back.
	local text = _G["BINDING_NAME_" .. action.name]
	if type(text) ~= "string" and ns.COMMAND_SAID and ns.COMMAND_SAID[action.name] then
		text = ns.COMMAND_SAID[action.name]
	end
	if type(text) ~= "string" and (action.kind == "game" or action.kind == "command") then
		text = _G[action.name] or (action.name:sub(1, 1) .. action.name:sub(2):lower())
	end
	return type(text) == "string" and text or action.name
end
