-- Targeting: WoW Forever's own controller targeting settings, in the game's order, with its
-- names and descriptions (blizzard_settingsdefinitions_shared/gamepad.lua: the Targeting and
-- Raid Targeting Options sections; controls.lua: Interact Key Sound Cue). The English text is
-- Forever's own GlobalStrings, only used if the game's are missing. Padline leaves Forever's
-- targeting as it is: each row reads and writes the game's own setting, and its default is
-- the game's.

local _, ns = ...
local UI = ns.UI

local Label = ns.GameText

local function Toggle(global, fallback, cvar, tip, tipFallback)
	local default = C_CVar and C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(cvar)
	return {
		label = Label(global, fallback),
		kind = "toggle",
		get = function() return GetCVar(cvar) == "1" end,
		set = function(value) SetCVar(cvar, value and "1" or "0") end,
		default = default ~= nil and default == "1" or nil,
		about = Label(tip, tipFallback),
	}
end

UI.AddPage({
	section = "Targeting",
	tab = "Game's Targeting",
	title = "Game's Targeting",
	sub = "WoW Forever's own controller targeting settings, the same as in its Options.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Padline", {
					{
						label = "Padline's Targeting",
						kind = "toggle",
						get = function() return ns.OwnTargeting() end,
						set = function(value) ns.SetOwnTargeting(value) end,
						default = true,
						about = "On: {lb} and {rb} are Padline's. Tapped, they target the nearest friend and the nearest enemy; held, each is a set of targeting buttons (yourself, your pet, party members, the last enemy) that can all be changed under Keybindings. Off: the game's own targeting bars, as without Padline. It waits for a fight to end.",
					},
					{
						label = "Target In Direction",
						kind = "toggle",
						get = function() return ns.db.aimTargeting ~= false end,
						set = function(value) ns.SetAimTargeting(value) end,
						default = true,
						about = "On: hold {lb} or {rb} and push {rstick}. The game's own targeting by direction shows its ring at your feet and picks who the stick points at: friends on {lb}, enemies on {rb}. Let go to keep the target. The camera rests while you pick. Needs Padline's Targeting. In a fight, let go of {lb} or {rb} before the stick.",
					},
				} },
				{ Label("TARGETING_HEADER", "Targeting"), {
					Toggle("GAMEPAD_PARTY_TARGETING_TOGGLE", "Fixed Party Targeting", "GamepadUsePartyTargeting",
						"GAMEPAD_PARTY_TARGETING_TOGGLE_TOOLTIP", "While in a party, target specific party members with the directional pad rather than using it for directional targeting. One button becomes dedicated to party member 1, another for party member 2, and so on."),
					Toggle("GAMEPAD_SWAP_TARGET_MODIFIERS", "Swap Target Modifier Sides", "GamepadSwapTargetModifiers",
						"GAMEPAD_SWAP_TARGET_MODIFIERS_TOOLTIP", "Switch sides of the two targeting modifiers, putting friendly targeting on the right side, and hostile targeting on the left side."),
					Toggle("GAMEPAD_SWAP_FRIENDLY_TARGET_ACTIONS", "Swap Friendly Targeting Action Sides", "GamepadSwapFriendlyTargetActions",
						"GAMEPAD_SWAP_FRIENDLY_TARGET_ACTIONS_TOOLTIP", "Swaps the directional pad and face button actions when holding the friendly target modifier."),
					Toggle("GAMEPAD_SWAP_HOSTILE_TARGET_ACTIONS", "Swap Hostile Targeting Action Sides", "GamepadSwapHostileTargetActions",
						"GAMEPAD_SWAP_HOSTILE_TARGET_ACTIONS_TOOLTIP", "Swaps the directional pad and face button actions when holding the hostile target modifier."),
				}, game = true },
			},
			{
				{ Label("RAID_TARGETING_OPTIONS", "Raid Targeting Options"), {
					Toggle("RAID_TARGETING_OPTIONS_HOVER_MODE", "Hover Mode", "GamepadRaidTargetingHoverMode",
						"OPTIONS_TOOLTIP_RAID_TARGETING_OPTIONS_HOVER_MODE", "While raid targeting, spells will target the indicated player without changing the player's current target."),
				}, game = true },
				{ Label("BINDING_NAME_INTERACTTARGET", "Interact With Target"), {
					Toggle("ENABLE_INTERACT_SOUND_OPTION", "Interact Key Sound Cue", "softTargettingInteractKeySound",
						"ENABLE_INTERACT_SOUND_OPTION_TOOLTIP", "Plays a sound cue when you become able or unable to interact with a target."),
					-- (The game's Auto Loot: a setting, not an action. the author, 9 Dec: "It can go in targeting for now".)
					Toggle("AUTO_LOOT_DEFAULT_TEXT", "Auto Loot", "autoLootDefault",
						"OPTION_TOOLTIP_AUTO_LOOT_DEFAULT", "Sets Auto Looting as the default action when clicking on lootable things."),
				}, game = true },
			},
		})
	end,
})
