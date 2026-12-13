-- Targeting: WoW Forever's own controller targeting settings, in the game's order, with its
-- names and descriptions (blizzard_settingsdefinitions_shared/gamepad.lua: the Targeting and
-- Raid Targeting Options sections; controls.lua: Interact Key Sound Cue). The English text is
-- Forever's own GlobalStrings, only used if the game's are missing. FamiliarPad leaves Forever's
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

-- The game's three Swap switches only move the game's own targeting bars on the shoulders: with
-- FamiliarPad's Targeting On every shoulder button is FamiliarPad's and rebindable, so they show only
-- while it is Off (overseer, 11 Dec, from the author's in-game run). Hidden, never changed: the game's
-- settings stay as they are.
local function GameShoulders(row)
	row.shown = function() return not ns.OwnTargeting() end
	return row
end
local function Arrange(page)
	if page.items and UI.ArrangeDocked then
		UI.ArrangeDocked(page)
	end
end

-- Target In Direction's About, in short labelled lines from the binds as they are now (the author,
-- 10 Dec: it named the first buttons after he had moved them; overseer: lines, not a paragraph).
local AIM_ACTION = { enemies = "TARGETNEARESTENEMY", friends = "TARGETNEARESTFRIEND" }
local function AimLine(picks, label)
	local spot = ns.AimShoulder(picks)
	if spot then
		return ("%s: hold {%s}%s"):format(label, spot, picks == "enemies" and ", push {rstick} to pick" or "")
	end
	local action = { kind = "command", name = AIM_ACTION[picks] }
	local keys = UI.PlaceKeys(ns.Places(action))
	return ("%s: not available. %s is %s, not on {lb} or {rb}."):format(label, ns.ActionText(action),
		keys and ("on " .. keys) or "on no button")
end
function UI.AimAbout()
	if not ns.OwnTargeting() then
		return "Needs FamiliarPad's Targeting."
	end
	local lines = { AimLine("enemies", "Enemies"), AimLine("friends", "Friends"), "Tap: the nearest, as before.",
		"Camera: {lb} + {rb} + {rstick}.", "In a fight: let go of the shoulder before the stick." }
	return table.concat(lines, "\n")
end

-- Targeting Distance (held list item 13, the author 11 Dec): how far the game's Target Nearest Enemy /
-- Friend look, which is what FamiliarPad's {lb} / {rb} run (Core/Targeting.lua). The game's own
-- setting, targetNearestDistance, in yards; its default is the game's. The row shows only where
-- the game has the setting (/fpad check says).
local DISTANCE = "targetNearestDistance"
function ns.TargetDistanceDefault()
	local ok, value = pcall(function() return C_CVar and C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(DISTANCE) end)
	return ok and tonumber(value) or nil
end
local function DistanceChoices()
	local default = ns.TargetDistanceDefault() or 41
	local list = {}
	for _, yards in ipairs({ 20, 30, default, 50 }) do
		if not list[yards] then
			list[yards] = true
			table.insert(list, { yards, yards == default and ("%d yards (Game's)"):format(yards) or ("%d yards"):format(yards) })
		end
	end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	return list
end

UI.AddPage({
	section = "Targeting",
	tab = "Game's Targeting",
	title = "Game's Targeting",
	sub = "WoW Forever's own controller targeting settings, the same as in its Options.",
	Show = function(page) Arrange(page) end,
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "FamiliarPad", {
					{
						label = "FamiliarPad's Targeting",
						kind = "toggle",
						get = function() return ns.OwnTargeting() end,
						set = function(value)
							ns.SetOwnTargeting(value)
							Arrange(page) -- (the game's Swap switches show only while Off)
						end,
						default = true,
						about = "On: {lb} and {rb} are FamiliarPad's. Tapped, each does the bind on it (Target Nearest Friend and Target Nearest Enemy until you change them); held, each is a set of buttons, all listed under Targeting Buttons. Off: the game's own targeting bars, as without FamiliarPad. It waits for a fight to end.",
					},
					{
						label = "Target In Direction",
						kind = "toggle",
						get = function() return ns.db.aimTargeting ~= false end,
						set = function(value) ns.SetAimTargeting(value) end,
						default = true,
						about = function() return UI.AimAbout() end,
					},
					{
						label = "Walk Group Frames",
						kind = "toggle",
						shown = function() return ns.OwnTargeting() end,
						get = function() return ns.db.groupWalkHold ~= false end,
						set = function(value) ns.SetGroupWalkHold(value) end,
						default = true,
						about = "On: with {lt} and {lb} both held, {dpad} steps over your party or raid frames as the screen shows them and targets each, in a fight too. {lb} held alone is still its own set. Put the special action Walk Group Frames on a button and that button holds the walk instead. It waits for a fight to end.",
					},
					{
						label = "Targeting Distance",
						kind = "choice",
						choices = DistanceChoices(),
						shown = function() return ns.TargetDistanceDefault() ~= nil end,
						get = function() return tonumber(GetCVar(DISTANCE)) end,
						set = function(value) SetCVar(DISTANCE, tostring(value)) end,
						default = ns.TargetDistanceDefault(),
						about = "How far Target Nearest Enemy and Target Nearest Friend look, in yards: what {lb} and {rb} do when tapped. Nearer: a far enemy isn't picked by mistake. Farther: casters and hunters reach theirs. The game's own setting; its own is the game's default.",
					},
				} },
				{ Label("TARGETING_HEADER", "Targeting"), {
					Toggle("GAMEPAD_PARTY_TARGETING_TOGGLE", "Fixed Party Targeting", "GamepadUsePartyTargeting",
						"GAMEPAD_PARTY_TARGETING_TOGGLE_TOOLTIP", "While in a party, target specific party members with the directional pad rather than using it for directional targeting. One button becomes dedicated to party member 1, another for party member 2, and so on."),
					GameShoulders(Toggle("GAMEPAD_SWAP_TARGET_MODIFIERS", "Swap Target Modifier Sides", "GamepadSwapTargetModifiers",
						"GAMEPAD_SWAP_TARGET_MODIFIERS_TOOLTIP", "Switch sides of the two targeting modifiers, putting friendly targeting on the right side, and hostile targeting on the left side.")),
					GameShoulders(Toggle("GAMEPAD_SWAP_FRIENDLY_TARGET_ACTIONS", "Swap Friendly Targeting Action Sides", "GamepadSwapFriendlyTargetActions",
						"GAMEPAD_SWAP_FRIENDLY_TARGET_ACTIONS_TOOLTIP", "Swaps the directional pad and face button actions when holding the friendly target modifier.")),
					GameShoulders(Toggle("GAMEPAD_SWAP_HOSTILE_TARGET_ACTIONS", "Swap Hostile Targeting Action Sides", "GamepadSwapHostileTargetActions",
						"GAMEPAD_SWAP_HOSTILE_TARGET_ACTIONS_TOOLTIP", "Swaps the directional pad and face button actions when holding the hostile target modifier.")),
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
					-- (The game's Auto Loot: a setting, not an action. The author, 9 Dec: "It can go in targeting for now".)
					Toggle("AUTO_LOOT_DEFAULT_TEXT", "Auto Loot", "autoLootDefault",
						"OPTION_TOOLTIP_AUTO_LOOT_DEFAULT", "Sets Auto Looting as the default action when clicking on lootable things."),
				}, game = true },
			},
		})
	end,
})

-- Target Tooltip (UI/TargetTooltip.lua): its own tab, so its Live Preview docks only this page,
-- never the game's own settings.
UI.AddPage({
	section = "Targeting",
	tab = "Target Tooltip",
	title = "Target Tooltip",
	sub = "Targeting something shows its tooltip for a while, as the game's soft target does.",
	live = {
		side = "left",
		note = "Live: the tooltip of what you target shows where it will be.",
		Start = function() UI.TargetTooltip.Preview(true) end,
		Stop = function() UI.TargetTooltip.Preview(false) end,
		Target = function() return UI.TargetTooltip.Frame() end,
		-- (Each row shows its own change, or says why not: the author, 12 Dec.)
		Watch = function(row)
			local frame = UI.TargetTooltip.Frame()
			return frame and frame:IsShown() and frame or nil, "the tooltip"
		end,
		noPreview = function(row)
			if not UI.TargetTooltip.On() then
				return row.label == "Target Tooltip" and "Target Tooltip is Off, so no tooltip shows. Turn it On to see it."
					or "Target Tooltip is Off, so there is nothing to time."
			end
			if row.label == "Show For" then
				return "the sample stays while this page shows, so you can look at it; in the world it goes after this time."
			end
		end,
	},
	Build = function(page, frame)
		local onRow = {
			label = "Target Tooltip",
			kind = "toggle",
			get = function() return UI.TargetTooltip.On() end,
			set = function(value)
				ns.db.targetTooltip = value and true or false
				UI.TargetTooltip.TargetChanged()
				for _, row in ipairs(page.rows or {}) do
					if row.frame then
						UI.RefreshRow(row) -- (Show For greys with it)
					end
				end
			end,
			default = true,
			about = "On: whatever you target shows its tooltip (name, level, quest lines) at the game's tooltip spot, for the time below, in a fight too. Never two for one: while the game's own tooltip shows your target, this one waits.",
		}
		UI.StandardPage(page, frame, {
			{
				{ "FamiliarPad", {
					onRow,
					{
						label = "Show For",
						kind = "choice",
						width = 200,
						choices = UI.TargetTooltip.Choices(),
						get = function() return UI.TargetTooltip.ShowFor() end,
						set = function(value) UI.TargetTooltip.SetShowFor(value) end,
						default = UI.TargetTooltip.GameSeconds() and "game" or 5,
						dim = function() return not UI.TargetTooltip.On() end,
						about = "How long the tooltip stays after you target something. A new target starts it again.",
					},
				} },
			},
		})
	end,
})
