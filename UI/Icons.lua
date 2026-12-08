-- An action's icon and name, for the screens: spells, items, macros and crossbar slots.

local _, ns = ...
local UI = ns.UI

local QUESTION = 134400 -- the game's question mark icon

function UI.ActionIcon(action)
	if not action then
		return nil
	end
	if action.kind == "action" then
		return action.shows and UI.ActionIcon(action.shows) or ns.API.GetActionTexture(action.slot)
	elseif action.kind == "spell" then
		return C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(action.id or action.name) or QUESTION
	elseif action.kind == "item" or action.kind == "toy" then
		return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(action.id) or QUESTION
	elseif action.kind == "macro" then
		local _, icon = GetMacroInfo(action.name)
		return icon or QUESTION
	elseif action.kind == "ring" then
		local ring = ns.rings and ns.rings[action.name]
		local first = ring and ring.slices and ring.slices[1]
		return first and UI.ActionIcon(first) or QUESTION
	elseif action.kind == "pet" then
		local _, texture, isToken = GetPetActionInfo(action.id)
		return texture and (isToken and _G[texture] or texture) or QUESTION
	elseif action.kind == "marker" then
		return "Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. action.id
	elseif action.kind == "game" then
		return action.texture
	elseif action.kind == "special" then
		local special = ns.SPECIALS and ns.SPECIALS[action.name]
		return special and (special.Icon and special.Icon() or special.icon) or QUESTION
	elseif action.kind == "chat" then
		return action.icon or 134328 -- INV_Misc_Note_02
	end
	return nil
end
