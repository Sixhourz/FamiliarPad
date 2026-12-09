-- Interface › Combat Tools: the game's own switches for its Cooldown Manager, Swing Timer and
-- Damage Meter (the author, 8 Dec, from the game's Options › Advanced: "Were these ever added
-- anywhere?"). Each row is the game's setting itself, marked "Game": Padline keeps nothing of
-- its own. Names are the game's (blizzard_settingsdefinitions_frame/advancedoptions.lua):
--   cooldownViewerEnabled           Enable Cooldown Manager
--   showSwingTimer                  Enable Swing Timer
--   damageMeterEnabled              Enable Damage Meter
--   damageMeterResetOnNewInstance   Auto Reset Damage Meter
-- A setting this game doesn't have says so instead of a switch.

local _, ns = ...
local UI = ns.UI

local function Label(global, fallback)
	local text = _G[global]
	return type(text) == "string" and text ~= "" and text or fallback
end

local function GameToggle(cvar, global, fallback, about)
	local label = Label(global, fallback) .. " · Game"
	if GetCVar(cvar) == nil then
		return { label = label, kind = "text", get = function() return "Not in this game" end,
			about = about .. " This game has no such setting." }
	end
	local default = C_CVar and C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(cvar)
	if default ~= nil then
		default = default == "1"
	end
	return {
		label = label, kind = "toggle", default = default,
		get = function() return GetCVar(cvar) == "1" end,
		set = function(value)
			SetCVar(cvar, value and "1" or "0")
			ns.Log("ui", "game setting %s = %s", cvar, value and "1" or "0")
		end,
		about = about,
	}
end

UI.AddPage({
	section = "Interface",
	tab = "Combat Tools",
	title = "Interface",
	sub = "The game's own Cooldown Manager, Swing Timer and Damage Meter. Edit Mode places them.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ Label("COOLDOWN_VIEWER_LABEL", "Cooldown Manager"), {
					GameToggle("cooldownViewerEnabled", "ENABLE_COOLDOWN_VIEWER", "Enable Cooldown Manager",
						"The game's bars of your spells' cooldowns and buffs. The game's own setting, the same as in its Options."),
				} },
				{ Label("SWING_TIMER_LABEL", "Swing Timer"), {
					GameToggle("showSwingTimer", "ENABLE_SWING_TIMER", "Enable Swing Timer",
						"The game's bar timing your next auto attack swing. The game's own setting."),
				} },
			},
			{
				{ Label("DAMAGE_METER_LABEL", "Damage Meter"), {
					GameToggle("damageMeterEnabled", "ENABLE_DAMAGE_METER", "Enable Damage Meter",
						"The game's own damage meter. The game's own setting."),
					GameToggle("damageMeterResetOnNewInstance", "AUTO_RESET_DAMAGE_METER", "Auto Reset Damage Meter",
						"The damage meter starts again each time you enter a dungeon or raid. The game's own setting."),
				} },
			},
		})
	end,
})
