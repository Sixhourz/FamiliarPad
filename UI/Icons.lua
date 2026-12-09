-- An action's icon and name, for the screens: spells, items, macros and crossbar slots.

local _, ns = ...
local UI = ns.UI

local QUESTION = 134400 -- the game's question mark icon

-- Key Bindings (the game's commands) had no picture in the lists (the author, 8 Dec). The game's own
-- where it has one (its Jump art, its targeting shoulders' art), else an icon that says it.
local COMMAND_ATLAS = { JUMP = "gamepad-ability-icon-jump", TARGETNEARESTENEMY = "gamepad-targeting-hostile",
	TARGETNEARESTFRIEND = "gamepad-targeting-friendly", BACK = "128-redbutton-exit", INSPECT = "crosshair_inspect_32" }
local COMMAND_ICON = {
	INTERACTTARGET = "Interface\\Cursor\\Interact",
	TARGETNEARESTENEMYPLAYER = "Interface\\Icons\\Ability_DualWield",
	TARGETNEARESTFRIENDPLAYER = "Interface\\Icons\\Spell_Holy_PrayerOfHealing",
	ASSISTTARGET = "Interface\\Icons\\Ability_Hunter_SniperShot",
	FOCUSTARGET = "Interface\\Icons\\Spell_Shadow_EvilEye",
	TARGETSELF = "Interface\\Icons\\Spell_Holy_PowerWordShield",
	SITORSTAND = "Interface\\Icons\\Spell_Nature_Sleep",
	STOPCASTING = "Interface\\Icons\\Ability_Kick",
	STOPATTACK = "Interface\\Icons\\Ability_Defend",
}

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
	elseif action.kind == "command" then
		return COMMAND_ICON[action.name]
	end
	return nil
end

-- An action drawn with one of the game's atlases instead of an icon file: the game's own face
-- buttons, and the commands the game has its own picture for.
function UI.ActionAtlas(action)
	if not action then
		return nil
	end
	return action.atlas or (action.kind == "command" and COMMAND_ATLAS[action.name]) or nil
end

-- Puts an action's picture on a texture: its atlas, else its icon. Returns whether it has one.
function UI.ShowIcon(texture, action)
	-- (The game's own Interact, Back, Jump and Inspect: what the game's button shows now, which
	-- follows the target: the sword on an enemy.)
	local spot = action and action.kind == "command" and ns.COMMAND_GAME_BUTTON and ns.COMMAND_GAME_BUTTON[action.name]
	local game = spot and ns.GameButton and ns.GameButton("", spot)
	local shown = game and game.SpecialActionIcon
	if shown then
		local gameAtlas = shown.GetAtlas and shown:GetAtlas()
		if gameAtlas then
			texture:SetAtlas(gameAtlas)
			return true
		end
		local file = shown.GetTexture and shown:GetTexture()
		if file then
			texture:SetTexture(file)
			return true
		end
	end
	local atlas = UI.ActionAtlas(action)
	if atlas then
		texture:SetAtlas(atlas)
		return true
	end
	local icon = UI.ActionIcon(action)
	if icon then
		texture:SetTexture(icon)
	end
	return icon ~= nil
end
