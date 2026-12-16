-- Interface › Game Tools: the game's own switches for its Cooldown Manager, Swing Timer and
-- Damage Meter (the author, 8 Dec, from the game's Options › Advanced: "Were these ever added
-- anywhere?"). Each of those rows is the game's setting itself, marked "Game": FamiliarPad keeps
-- nothing of its own for them. The Objectives group's two rows are FamiliarPad's (13 Dec). Names are the game's (blizzard_settingsdefinitions_frame/advancedoptions.lua):
--   cooldownViewerEnabled           Enable Cooldown Manager
--   showSwingTimer                  Enable Swing Timer
--   damageMeterEnabled              Enable Damage Meter
--   damageMeterResetOnNewInstance   Auto Reset Damage Meter
-- A setting this game doesn't have says so instead of a switch.

local _, ns = ...
local UI = ns.UI

local Label = ns.GameText

local function GameToggle(cvar, global, fallback, about)
	local label = Label(global, fallback)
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

UI.CombatToolsPage = UI.AddPage({
	section = "Interface",
	tab = "Game Tools",
	title = "Game Tools",
	sub = "The game's own Cooldown Manager, Swing Timer, Objectives, Damage Meter and Minimap. Edit Mode places them.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ Label("COOLDOWN_VIEWER_LABEL", "Cooldown Manager"), {
					GameToggle("cooldownViewerEnabled", "ENABLE_COOLDOWN_VIEWER", "Enable Cooldown Manager",
						"The game's bars of your spells' cooldowns and buffs. The game's own setting, the same as in its Options."),
				}, game = true },
				{ Label("SWING_TIMER_LABEL", "Swing Timer"), {
					GameToggle("showSwingTimer", "ENABLE_SWING_TIMER", "Enable Swing Timer",
						"The game's bar timing your next auto attack swing. The game's own setting."),
				}, game = true },
				-- (The game's own objectives tracker, this zone's quests first and in FamiliarPad's look:
				-- Core/ZoneQuests.lua, UI/GameTracker.lua. Here, not a tab of its own: Interface's tab row is full.)
				{ Label("OBJECTIVES_TRACKER_LABEL", "Objectives"), {
					{ label = "This Zone First", kind = "toggle", default = ns.defaults.tracker.zoneFirst,
						get = function() return ns.db.tracker.zoneFirst ~= false end,
						set = function(value) ns.ZoneQuests.SetOn(value) end,
						about = "On: the tracked quests of the zone you are in come first; nothing is tracked or untracked.\nOff: the game's order.\nIn a fight: waits until it ends." },
					-- (Sort Quests and the rest, the author 16 Dec: also in Quest Options, {top} on a quest while
					-- View Objectives has the pad, UI/TrackerMenu.lua.)
					{ label = "Sort Quests", kind = "choice", choices = ns.ZoneQuests.SORTS, default = ns.defaults.tracker.sort,
						get = function() return ns.db.tracker.sort or "tracked" end,
						set = function(value) ns.ZoneQuests.Set("sort", value) end,
						about = "The order of the tracked quests, after This Zone First.\nAs Tracked: the game's order.\nNearest First: looked at again every 5 seconds.\nBy Zone: as the quest log's headings.\nOn the tracker: {top} on a quest." },
					{ label = "Completed Quests", kind = "choice", choices = ns.ZoneQuests.COMPLETED, default = ns.defaults.tracker.completed,
						get = function() return ns.db.tracker.completed or "inplace" end,
						set = function(value) ns.ZoneQuests.Set("completed", value) end,
						about = "Where quests ready to hand in go: In Place, At Top or At Bottom (of this zone's, when This Zone First is On)." },
					{ label = "Focused Quest First", kind = "toggle", default = ns.defaults.tracker.focusFirst,
						get = function() return ns.db.tracker.focusFirst == true end,
						set = function(value) ns.ZoneQuests.Set("focusFirst", value) end,
						about = "On: the quest you focused ({bottom} Focus on the tracker, or the map) is above all others." },
					{ label = "Objective Done Sound", kind = "toggle", default = ns.defaults.tracker.sound,
						get = function() return ns.db.tracker.sound == true end,
						set = function(value) ns.QuestSound.Set(value) end,
						about = "On: the game's quest sound each time an objective of a tracked quest is done." },
					{ label = "FamiliarPad's Look", kind = "toggle", default = ns.defaults.tracker.look,
						get = function() return ns.db.tracker.look ~= false end,
						set = function(value) UI.GameTracker.SetLook(value) end,
						about = "On: the Quests heading names the zone and its tracked count; other zones' quests are faded.\nOff: the game's tracker as the game draws it.\nPresses and View Objectives: the game's either way." },
				} },
			},
			{
				{ Label("DAMAGE_METER_LABEL", "Damage Meter"), {
					GameToggle("damageMeterEnabled", "ENABLE_DAMAGE_METER", "Enable Damage Meter",
						"The game's own damage meter. The game's own setting."),
					GameToggle("damageMeterResetOnNewInstance", "AUTO_RESET_DAMAGE_METER", "Auto Reset Damage Meter",
						"The damage meter starts again each time you enter a dungeon or raid. The game's own setting."),
				}, game = true },
				-- (The Start wheel's Minimap Settings opens a menu only the mouse can open: this is the
				-- same list, UI/Pages/Minimap.lua. The author, 12 Dec 8:58 AM.)
				{ Label("RADIAL_LABEL_TRACKING", "Minimap Settings"), {
					{ label = "Minimap Settings", kind = "text", openLabel = "Open",
						get = function() return "Tracking, Zoom \226\128\186" end,
						open = function() UI.OpenMinimapPage() end,
						about = "The game's own minimap tracking (what the minimap marks) and its zoom, as the game's Minimap Settings has them. The Main Menu's Minimap Settings opens it too." },
				}, game = true },
			},
		})
	end,
})
