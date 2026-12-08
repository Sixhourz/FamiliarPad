-- An action's icon and name, for the screens: spells, items, macros and crossbar slots.

local _, ns = ...
local UI = ns.UI

local QUESTION = 134400 -- the game's question mark icon

function UI.ActionIcon(action)
	if not action then
		return nil
	end
	if action.kind == "action" then
		return action.shows and UI.ActionIcon(action.shows) or (GetActionTexture and GetActionTexture(action.slot))
	elseif action.kind == "spell" then
		return C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(action.id) or QUESTION
	elseif action.kind == "item" then
		return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(action.id) or QUESTION
	elseif action.kind == "macro" then
		local _, icon = GetMacroInfo(action.name)
		return icon or QUESTION
	end
	return nil
end
