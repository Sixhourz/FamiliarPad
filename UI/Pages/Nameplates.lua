-- Interface › Nameplates: FamiliarPad's quest marks, then WoW Forever's own nameplate settings
-- (marked Game), with the game's names and descriptions. The English text is Forever's own
-- GlobalStrings (1.60.1), used only if the game's are missing. Each row changes the game's
-- setting; Y puts back FamiliarPad's start value (Core/Nameplates.lua). A setting the game doesn't
-- have isn't shown. The details (aggro, cast bars, auras) are on an Advanced tab.

local _, ns = ...

local UI = ns.UI
local Samples = UI.NameplateSamples

-- Live Preview (the author, 12 Dec: every row shows its change, or says why not). The game draws its
-- nameplates over the people around you, so with nobody near nothing changed on the screen. Now two
-- sample nameplates show in the middle of the screen (UI/NameplateSamples.lua, board NameplateSamples,
-- the author picked "Build as drawn" 12 Dec 5:23 PM CT), drawn by the game's own nameplate code. Each
-- row says what the samples act as (row.sample); a row they can't show says why (row.noSample).
local function NameplatesWhy()
	local plates = C_NamePlate and C_NamePlate.GetNamePlates and C_NamePlate.GetNamePlates()
	local count = type(plates) == "table" and #plates or 0
	if count > 0 then
		return ("the game draws nameplates on the people around you, not here: watch the %d near you change at once."):format(count)
	end
	return "the game draws nameplates on the people around you, not here, and nobody near you has one now. Stand by someone to see the change."
end
local function NoPreview(row)
	if row and row.noSample then
		return row.noSample
	end
	if Samples.CanDraw() then
		return nil
	end
	return NameplatesWhy()
end
local LIVE_NOTE = function()
	if Samples.CanDraw() then
		return "Live: the sample nameplates in the middle of the screen change at once, and so do any around you."
	end
	return "Live: the nameplates around you change at once. With nobody near, stand by something that has one."
end
local function Live()
	return {
		side = "left",
		note = LIVE_NOTE,
		noPreview = NoPreview,
		Focus = function(row) Samples.Show(row) end,
		Stop = function() Samples.Show(nil) end,
		-- (drawn again at each change: nothing else redraws them since they stopped replaying a cast)
		Changed = function() Samples.Update() end,
		Watch = function(row) return Samples.Watch(row) end,
	}
end

-- What the samples act as for a row (UI/NameplateSamples.lua's AS: enemy, enemyPlayer, minion, minus,
-- aggro, elite, friend, friendNpc, friendMinion, or both), or why they can't show it.
local function As(row, kind, extra)
	if row then
		row.sample = kind
		for key, value in pairs(extra or {}) do
			row[key] = value
		end
	end
	return row
end
local function NotSample(row, why)
	if row then
		row.noSample = why
	end
	return row
end
local WORLD_NAME = "names over people's heads are the game's own, not nameplates: stand by someone to see the change."

local Label = ns.GameText

local GAME = "" -- (was " · Game" on every row; the group's heading says it once now)

local function Toggle(cvar, global, fallback, tip, tipFallback)
	if not ns.NameplateSettingExists(cvar) then
		return nil
	end
	local start = ns.NameplateStart(cvar)
	local default
	if start ~= nil then
		default = start == "1"
	end
	return {
		setting = cvar,
		label = Label(global, fallback) .. GAME, kind = "toggle",
		get = function() return GetCVar(cvar) == "1" end,
		set = function(value) SetCVar(cvar, value and "1" or "0") end,
		default = default,
		about = Label(tip, tipFallback) .. (start and " FamiliarPad starts it at a value for a controller and a small screen." or ""),
	}
end

local function Box(cvar, box, global, fallback, tip, tipFallback)
	if not ns.NameplateSettingExists(cvar) then
		return nil
	end
	local start = ns.NameplateStart(cvar, box)
	if start == nil then
		start = ns.DefaultBox(cvar, box)
	end
	return {
		setting = cvar, settingBox = box,
		label = Label(global, fallback) .. GAME, kind = "toggle",
		get = function() return ns.GetBox(cvar, box) end,
		set = function(value) ns.SetBox(cvar, box, value) end,
		default = start,
		about = Label(tip, tipFallback),
	}
end

local function Number(cvar, global, fallback, tip, tipFallback, min, max, step, format)
	if not ns.NameplateSettingExists(cvar) then
		return nil
	end
	local start = ns.NameplateStart(cvar)
	return {
		setting = cvar,
		label = Label(global, fallback) .. GAME, kind = "slider", min = min, max = max, step = step, format = format,
		get = function() return tonumber(GetCVar(cvar)) end,
		set = function(value) SetCVar(cvar, tostring(value)) end,
		default = tonumber(start or (C_CVar and C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(cvar))),
		about = Label(tip, tipFallback),
	}
end

-- A setting the game draws in under the one above it (Minions under Enemy Unit Nameplate).
local function Under(row)
	if row then
		row.indent = true
	end
	return row
end

-- NPC Names: the game's own five, each a set of four name settings and the quest circles
-- (blizzard_settingsdefinitions_frame/nameplates.lua 7406654, its GetValue and SetValue: the
-- game's own table of which settings each choice turns on, read here, not copied as code).
local NPC_NAMES = {
	-- choice: { FriendlySpecialNPCName, HostleNPC, InteractiveNPC, NPC, ShowQuestUnitCircles }
	{ "1", "0", "0", "0", "0" },
	{ "1", "1", "0", "0", "1" },
	{ "1", "1", "1", "0", "1" },
	{ "0", "0", "0", "1", "1" },
	{ "0", "0", "0", "0", "1" },
}
local NPC_NAME_SETTINGS = { "UnitNameFriendlySpecialNPCName", "UnitNameHostleNPC", "UnitNameInteractiveNPC", "UnitNameNPC", "ShowQuestUnitCircles" }
local function NpcNamesNow()
	local on = function(cvar) return GetCVar(cvar) == "1" end
	if on("UnitNameNPC") then
		return 4
	end
	local special, hostile = on("UnitNameFriendlySpecialNPCName"), on("UnitNameHostleNPC")
	if special and hostile and on("UnitNameInteractiveNPC") then
		return 3
	elseif special and hostile then
		return 2
	elseif special then
		return 1
	end
	return 5
end
local function NpcNames()
	if not ns.NameplateSettingExists("UnitNameNPC") then
		return nil
	end
	-- (The game's default: None with the Classic look, else Hostile, Quest, and Interactive NPCs.)
	local ok, default = pcall(function() return NameplatesOverrides.GetNPCNamesOptionDefault() end)
	return {
		setting = "UnitNameNPC",
		label = Label("SHOW_NPC_NAMES", "NPC Names"), kind = "choice", width = 170, -- (two small lines for the long ones)
		choices = {
			{ 1, Label("NPC_NAMES_DROPDOWN_TRACKED", "Quest NPCs") },
			{ 2, Label("NPC_NAMES_DROPDOWN_HOSTILE", "Hostile and Quest NPCs") },
			{ 3, Label("NPC_NAMES_DROPDOWN_INTERACTIVE", "Hostile, Quest, and Interactive NPCs") },
			{ 4, Label("NPC_NAMES_DROPDOWN_ALL", "All NPCs") },
			{ 5, Label("NPC_NAMES_DROPDOWN_NONE", "None") },
		},
		get = NpcNamesNow,
		set = function(value)
			local values = NPC_NAMES[value] or NPC_NAMES[5]
			for index, cvar in ipairs(NPC_NAME_SETTINGS) do
				SetCVar(cvar, values[index])
			end
		end,
		default = ok and tonumber(default) or 3,
		about = Label("OPTION_TOOLTIP_NPC_NAMES_DROPDOWN", "Which NPCs show their names in the game world."),
	}
end

-- What the samples act as for each of the game's settings ("setting" or "setting#box"), or why they
-- can't show it (a string). A setting not listed rings both samples.
local SAMPLE = {
	nameplateShowAll = "the samples always show. In the world, out of a fight the game shows nameplates only with this On.",
	nameplateShowEnemies = "enemy", nameplateShowEnemyMinions = "minion", nameplateShowEnemyMinus = "minus",
	nameplateShowFriendlyPlayers = "friend", nameplateShowFriendlyPlayerMinions = "friendMinion",
	nameplateShowOnlyNameForFriendlyPlayerUnits = "friend", nameplateUseClassColorForFriendlyPlayerUnitNames = "friend",
	nameplateShowFriendlyNpcs = "friendNpc",
	nameplateShowOffscreen = "it is about nameplates of people past the edge of the screen: the samples are always on it.",
	["nameplateStackingTypes#1"] = "it is about nameplates overlapping: watch a crowd of enemies.",
	["nameplateStackingTypes#2"] = "it is about nameplates overlapping: watch a crowd of friendly players.",
	["nameplateInfoDisplay#3"] = "elite",
	nameplateThreatDisplay = "aggro", nameplateCastBarDisplay = "enemy",
	nameplateAuraScale = "enemy", nameplateDebuffPadding = "enemy",
	nameplateEnemyNpcAuraDisplay = "enemy", nameplateEnemyPlayerAuraDisplay = "enemyPlayer",
	nameplateFriendlyPlayerAuraDisplay = "friend",
	["nameplateSimplifiedTypes#1"] = "minion", ["nameplateSimplifiedTypes#2"] = "minus",
	["nameplateSimplifiedTypes#3"] = "friend", ["nameplateSimplifiedTypes#4"] = "friendNpc",
	nameplateShowFriendlyClassColor = "friend", nameplateShowClassColor = "enemyPlayer",
	UnitNameOwn = "your own name shows over your character, not on a nameplate: watch it there.",
	UnitNameNPC = WORLD_NAME, UnitNameNonCombatCreatureName = WORLD_NAME, UnitNameFriendlyPlayerName = WORLD_NAME,
	UnitNameFriendlyMinionName = WORLD_NAME, UnitNameEnemyPlayerName = WORLD_NAME, UnitNameEnemyMinionName = WORLD_NAME,
}
local CAST = { nameplateCastBarDisplay = true }

-- (row.setting: the game's setting a row changes, for the table above. Not row.cvar, which tells
-- UI/Rows.lua the row's value is that setting's raw value.)
-- Leaves out settings the game doesn't have; marks each row with what the samples act as.
local function Rows(list)
	local rows = {}
	for index = 1, table.maxn(list) do
		local row = list[index]
		if row then
			local sample = row.setting and (SAMPLE[row.setting .. "#" .. tostring(row.settingBox)] or SAMPLE[row.setting])
			if type(sample) == "string" and not Samples.AS[sample] then
				NotSample(row, sample)
			else
				As(row, sample or "both", CAST[row.setting] and { sampleCast = true } or nil)
			end
			table.insert(rows, row)
		end
	end
	return rows
end

local function Groups(column)
	local kept = {}
	for _, group in ipairs(column) do
		if #group[2] > 0 then
			table.insert(kept, group)
		end
	end
	return kept
end

-- Style: WoW Forever's own four (blizzard_settingsdefinitions_frame/camelot/nameplatesoverrides.lua).
local function Style()
	local cvar = "nameplateStyle"
	if not ns.NameplateSettingExists(cvar) then
		return nil
	end
	local default = C_CVar and C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(cvar)
	return {
		setting = cvar,
		label = Label("UNIT_NAMEPLATES_STYLE", "Style") .. GAME, kind = "choice",
		choices = { { "1", Label("UNIT_NAMEPLATES_STYLE_THIN", "Default") }, { "0", Label("UNIT_NAMEPLATES_STYLE_MODERN", "Large") },
			{ "2", Label("UNIT_NAMEPLATES_STYLE_BLOCK", "Block") }, { "4", Label("UNIT_NAMEPLATES_STYLE_CAST_FOCUS", "Cast Focus") } },
		get = function() return GetCVar(cvar) end,
		set = function(value) SetCVar(cvar, value) end,
		default = default,
		about = Label("UNIT_NAMEPLATES_STYLE_TOOLTIP", "Controls the way the contents of nameplates are displayed on the screen.") .. " FamiliarPad leaves it as the game has it.",
	}
end

local function Percent(value)
	return value and ("%d%%"):format(math.floor(value * 100 + 0.5)) or ""
end
local function Whole(value)
	return value and tostring(math.floor(value + 0.5)) or ""
end

UI.AddPage({
	section = "Interface",
	tab = "Nameplates",
	live = Live(),
	title = "Nameplates",
	sub = "Groups marked Game are WoW Forever's own nameplate settings, changed here too.",
	Build = function(page, frame)
		local marks = {
			{ label = "Show Quest Marks", kind = "toggle",
				get = function() return ns.db.questMarks.show end,
				set = function(value) ns.db.questMarks.show = value ns.RedrawQuestMarks() end,
				default = true,
				about = "On an enemy's nameplate: a skull and 5/12 for a kill your quest needs, a bag and 2/8 for an item it drops, a ! for anything else. Two at most; gone once that part of the quest is done." },
			{ label = "Where", kind = "choice", choices = { { "left", "Left of Name" }, { "right", "Right of Name" } },
				get = function() return ns.db.questMarks.side end,
				set = function(value) ns.db.questMarks.side = value ns.RedrawQuestMarks() end,
				default = "left",
				about = "Which side of the nameplate the quest marks go." },
			{ label = "Mark Size", kind = "slider", min = 0.8, max = 1.6, step = 0.1,
				get = function() return ns.db.questMarks.size end,
				set = function(value) ns.db.questMarks.size = value ns.RedrawQuestMarks() end,
				default = 1,
				format = function(value) return value and ("%d%%"):format(math.floor(value * 100 + 0.5)) or "" end,
				about = "How big the quest marks and their counts are beside the nameplate." },
			{ label = "Set FamiliarPad's Start Values", kind = "text",
				get = function() return ns.db.nameplates.started and "Set" or "Not set" end,
				open = function()
					ns.StartNameplates(true)
					for _, row in ipairs(page.rows) do
						if row.frame then UI.RefreshRow(row) end
					end
				end,
				about = "Sets the game's nameplate settings to values for a controller and a small screen (the setup guide offers the same). The game's own values are kept for Put Back." },
			{ label = "Put Back the Game's Values", kind = "text",
				get = function()
					local count = 0
					for cvar in pairs(ns.db.held) do
						if ns.Holds("nameplates", cvar) then count = count + 1 end
					end
					return count .. " settings"
				end,
				open = function()
					ns.PutBackNameplates()
					ns.db.nameplates.started = false
					for _, row in ipairs(page.rows) do
						if row.frame then UI.RefreshRow(row) end
					end
				end,
				about = "A puts back every value the game had before FamiliarPad's start values." },
		}
		-- (Quest marks show beside the enemy sample; the two buttons change every setting: both.)
		for index, row in ipairs(marks) do
			As(row, index <= 3 and "enemy" or "both", index <= 3 and { sampleMarks = true } or nil)
		end
		local which = Rows({
			Toggle("nameplateShowAll", "UNIT_NAMEPLATES_AUTOMODE", "Always Show Nameplates",
				"OPTION_TOOLTIP_UNIT_NAMEPLATES_AUTOMODE", "Nameplates by default are only shown in combat. Check this to show all nameplates all the time."),
			Toggle("nameplateShowEnemies", "UNIT_NAMEPLATES_SHOW_ENEMIES", "Enemy Unit Nameplate",
				"OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_ENEMIES", "Show nameplates for enemy units"),
			Under(Toggle("nameplateShowEnemyMinions", "UNIT_NAMEPLATES_SHOW_ENEMY_MINIONS", "Minions",
				"OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_ENEMY_MINIONS", "Turn this on to display Unit Nameplates for enemy pets, guardians, and totems.")),
			Under(Toggle("nameplateShowEnemyMinus", "UNIT_NAMEPLATES_SHOW_ENEMY_MINUS", "Minor",
				"OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_ENEMY_MINUS", "Turn this on to display Unit Nameplates for minor enemies.")),
			Toggle("nameplateShowFriendlyPlayers", "UNIT_NAMEPLATES_SHOW_FRIENDS", "Friendly Player Nameplates",
				"OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_FRIENDS", "Show nameplates for friendly players"),
			Under(Toggle("nameplateShowFriendlyPlayerMinions", "UNIT_NAMEPLATES_SHOW_FRIENDLY_MINIONS", "Minions",
				"OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_FRIENDLY_MINIONS", "Turn this on to display Unit Nameplates for friendly pets, guardians, and totems.")),
			Under(Toggle("nameplateShowOnlyNameForFriendlyPlayerUnits", "UNIT_NAMEPLATES_FRIENDLY_PLAYER_SHOW_ONLY_NAME", "Only Show Names",
				"OPTION_TOOLTIP_UNIT_NAMEPLATES_FRIENDLY_PLAYER_SHOW_ONLY_NAME", "Hides all the parts of friendly player nameplates except for their name.")),
			Under(Toggle("nameplateUseClassColorForFriendlyPlayerUnitNames", "UNIT_NAMEPLATES_FRIENDLY_PLAYER_NAME_USE_CLASS_COLOR", "Use Class Color for Names",
				"OPTION_TOOLTIP_UNIT_NAMEPLATES_FRIENDLY_PLAYER_NAME_USE_CLASS_COLOR", "Changes the color of the names of friendly player nameplates to use their class color.")),
			Toggle("nameplateShowFriendlyNpcs", "UNIT_NAMEPLATES_SHOW_FRIENDLY_NPCS", "Friendly NPC Nameplates",
				"UNIT_NAMEPLATES_SHOW_FRIENDLY_NPCS_TOOLTIP", "Show Nameplates for friendly NPCs"),
			Toggle("nameplateShowOffscreen", "UNIT_NAMEPLATES_SHOW_OFFSCREEN", "Show Offscreen Nameplates",
				"UNIT_NAMEPLATES_SHOW_OFFSCREEN_TOOLTIP", "Controls whether nameplates for offscreen units are displayed."),
		})
		local look = Rows({
			Style(),
			Number("nameplateSize", "UNIT_NAMEPLATES_GLOBAL_SCALE", "Size",
				"UNIT_NAMEPLATES_GLOBAL_SCALE_TOOLTIP", "Controls the size nameplates are displayed on the screen.", 1, 5, 1, Whole),
			Number("nameplateAuraScale", "UNIT_NAMEPLATES_DEBUFF_SCALE", "Buff/Debuff Scale",
				"UNIT_NAMEPLATES_DEBUFF_SCALE_TOOLTIP", "Controls the size nameplate buffs and debuffs are displayed on the screen.", 0.7, 1.4, 0.1, Percent),
			Number("nameplateDebuffPadding", "UNIT_NAMEPLATES_DEBUFF_PADDING", "Debuff Padding",
				"UNIT_NAMEPLATES_DEBUFF_PADDING_TOOLTIP", "Controls the vertical space between debuffs and the health bar.", 0, 50, 1, Whole),
			Box("nameplateStackingTypes", 1, "UNIT_NAMEPLATES_STACK_ENEMY_UNITS", "Stack Nameplates: Enemy Units",
				"UNIT_NAMEPLATES_ENABLE_STACKING_TOOLTIP", "Avoids overlapping Nameplates by stacking them vertically."),
			Box("nameplateStackingTypes", 2, "UNIT_NAMEPLATES_STACK_FRIENDLY_UNITS", "Stack Nameplates: Friendly Units",
				"UNIT_NAMEPLATES_ENABLE_STACKING_TOOLTIP", "Avoids overlapping Nameplates by stacking them vertically."),
		})
		-- The stacking boxes' own names are short ("Enemy Units"): say what they stack.
		for _, row in ipairs(look) do
			if row.label == Label("UNIT_NAMEPLATES_STACK_ENEMY_UNITS", "") .. GAME or row.label == Label("UNIT_NAMEPLATES_STACK_FRIENDLY_UNITS", "") .. GAME then
				row.label = Label("UNIT_NAMEPLATES_ENABLE_STACKING", "Stack Nameplates") .. ": " .. row.label
			end
		end
		local info = Rows({
			Box("nameplateInfoDisplay", 1, "UNIT_NAMEPLATES_INFO_DISPLAY_CURRENT_HEALTH_PERCENT", "Health Percentage",
				"UNIT_NAMEPLATES_INFO_DISPLAY_TOOLTIP", "Controls what information is displayed on nameplates."),
			Box("nameplateInfoDisplay", 2, "UNIT_NAMEPLATES_INFO_DISPLAY_CURRENT_HEALTH_VALUE", "Health Value",
				"UNIT_NAMEPLATES_INFO_DISPLAY_TOOLTIP", "Controls what information is displayed on nameplates."),
			Box("nameplateInfoDisplay", 3, "UNIT_NAMEPLATES_INFO_DISPLAY_RARITY_ICON", "Rarity Icon",
				"UNIT_NAMEPLATES_INFO_DISPLAY_RARITY_ICON_TOOLTIP", "Displays an icon for elite units."),
		})
		-- Names: the game's own, above its nameplates in its Options.
		local names = Rows({
			Toggle("UnitNameOwn", "UNIT_NAME_OWN", "My Name", "OPTION_TOOLTIP_UNIT_NAME_OWN", "Display your character's name in the game world."),
			NpcNames(),
			Toggle("UnitNameNonCombatCreatureName", "UNIT_NAME_NONCOMBAT_CREATURE", "Critters and Companions",
				"OPTION_TOOLTIP_UNIT_NAME_NONCOMBAT_CREATURE", "Show critter and vanity pet names in the game world."),
			Toggle("UnitNameFriendlyPlayerName", "UNIT_NAME_FRIENDLY", "Friendly Players",
				"OPTION_TOOLTIP_UNIT_NAME_FRIENDLY", "Show friendly players' names in the game world."),
			Under(Toggle("UnitNameFriendlyMinionName", "UNIT_NAME_FRIENDLY_MINIONS", "Minions",
				"OPTION_TOOLTIP_UNIT_NAME_FRIENDLY_MINIONS", "Show friendly pet, guardian, and totem names in the game world.")),
			Toggle("UnitNameEnemyPlayerName", "UNIT_NAME_ENEMY", "Enemy Players",
				"OPTION_TOOLTIP_UNIT_NAME_ENEMY", "Show enemy players' names in the game world."),
			Under(Toggle("UnitNameEnemyMinionName", "UNIT_NAME_ENEMY_MINIONS", "Minions",
				"OPTION_TOOLTIP_UNIT_NAME_ENEMY_MINIONS", "Show enemy pet, guardian, and totem names in the game world.")),
		})
		UI.StandardPage(page, frame, {
			Groups({ { "Quest marks", marks }, { Label("NAMEPLATES_LABEL", "Nameplates"), which, game = true } }),
			Groups({ { "Look", look, game = true }, { Label("UNIT_NAMEPLATES_INFO_DISPLAY", "Nameplate Information"), info, game = true },
				{ Label("NAMES_LABEL", "Names"), names, game = true } }),
		})
	end,
})

UI.AddPage({
	section = "Interface",
	tab = "Nameplate details",
	live = Live(),
	advanced = true,
	title = "Nameplate details",
	sub = "More of WoW Forever's own nameplate settings: aggro, cast bars, buffs and debuffs, simpler plates, class colours.",
	Build = function(page, frame)
		local aggro = Rows({
			Box("nameplateThreatDisplay", 1, "UNIT_NAMEPLATES_THREAT_DISPLAY_PROGRESSIVE", "Progressive", nil,
				"Aggro Display: the nameplate shows your aggro as it builds."),
			Box("nameplateThreatDisplay", 2, "UNIT_NAMEPLATES_THREAT_DISPLAY_FLASH", "Flash", nil,
				"Aggro Display: the nameplate flashes when aggro changes."),
			Box("nameplateThreatDisplay", 3, "UNIT_NAMEPLATES_THREAT_DISPLAY_HEALTHBAR_COLOR", "Health Bar Color", nil,
				"Aggro Display: the health bar's colour shows who has aggro."),
		})
		local cast = Rows({
			Box("nameplateCastBarDisplay", 1, "UNIT_NAMEPLATES_CAST_BAR_DISPLAY_SPELL_NAME", "Spell Name",
				"UNIT_NAMEPLATES_CAST_BAR_DISPLAY_TOOLTIP", "Controls what information is displayed on cast bars."),
			Box("nameplateCastBarDisplay", 2, "UNIT_NAMEPLATES_CAST_BAR_DISPLAY_SPELL_ICON", "Spell Icon",
				"UNIT_NAMEPLATES_CAST_BAR_DISPLAY_TOOLTIP", "Controls what information is displayed on cast bars."),
			Box("nameplateCastBarDisplay", 3, "UNIT_NAMEPLATES_CAST_BAR_DISPLAY_SPELL_TARGET", "Spell Target",
				"UNIT_NAMEPLATES_CAST_BAR_DISPLAY_TOOLTIP", "Controls what information is displayed on cast bars."),
			Box("nameplateCastBarDisplay", 4, "UNIT_NAMEPLATES_CAST_BAR_DISPLAY_HIGHLIGHT_IMPORTANT_CASTS", "Highlight Important Casts",
				"UNIT_NAMEPLATES_CAST_BAR_DISPLAY_TOOLTIP", "Controls what information is displayed on cast bars."),
			Box("nameplateCastBarDisplay", 5, "UNIT_NAMEPLATES_CAST_BAR_DISPLAY_HIGHLIGHT_WHEN_CAST_TARGET", "Flash When Targeted By Enemy",
				"UNIT_NAMEPLATES_CAST_BAR_DISPLAY_TOOLTIP", "Controls what information is displayed on cast bars."),
		})
		local auras = Rows({
			Box("nameplateEnemyNpcAuraDisplay", 1, "UNIT_NAMEPLATES_ENEMY_NPC_AURA_DISPLAY_BUFFS", "Mob Buffs",
				"UNIT_NAMEPLATES_ENEMY_NPC_AURA_DISPLAY_TOOLTIP", "Controls how your buffs, debuffs, and forms of crowd control are displayed on the nameplates of enemy NPCs."),
			Box("nameplateEnemyNpcAuraDisplay", 2, "UNIT_NAMEPLATES_ENEMY_NPC_AURA_DISPLAY_DEBUFFS", "Personal Debuffs",
				"UNIT_NAMEPLATES_ENEMY_NPC_AURA_DISPLAY_TOOLTIP", "Controls how your buffs, debuffs, and forms of crowd control are displayed on the nameplates of enemy NPCs."),
			Box("nameplateEnemyNpcAuraDisplay", 3, "UNIT_NAMEPLATES_ENEMY_NPC_AURA_DISPLAY_CROWD_CONTROL", "Shared CC",
				"UNIT_NAMEPLATES_ENEMY_NPC_AURA_DISPLAY_TOOLTIP", "Controls how your buffs, debuffs, and forms of crowd control are displayed on the nameplates of enemy NPCs."),
		})
		local enemyPlayers = Rows({
			Box("nameplateEnemyPlayerAuraDisplay", 1, "UNIT_NAMEPLATES_ENEMY_PLAYER_AURA_DISPLAY_BUFFS", "Enemy Buffs",
				"UNIT_NAMEPLATES_ENEMY_PLAYER_AURA_DISPLAY_BUFFS_TOOLTIP", "Show the temporary beneficial effects applied to the player."),
			Box("nameplateEnemyPlayerAuraDisplay", 2, "UNIT_NAMEPLATES_ENEMY_PLAYER_AURA_DISPLAY_DEBUFFS", "Personal Debuffs",
				"UNIT_NAMEPLATES_ENEMY_PLAYER_AURA_DISPLAY_DEBUFFS_TOOLTIP", "Show the temporary negative effects you have applied to the player."),
			Box("nameplateEnemyPlayerAuraDisplay", 3, "UNIT_NAMEPLATES_ENEMY_PLAYER_AURA_DISPLAY_BIG_DEBUFF", "Big Debuff",
				"UNIT_NAMEPLATES_ENEMY_PLAYER_AURA_DISPLAY_BIG_DEBUFF_TOOLTIP", "Show the temporary crowd control effects you or your allies have applied to the player."),
		})
		local friendlyPlayers = Rows({
			Box("nameplateFriendlyPlayerAuraDisplay", 1, "UNIT_NAMEPLATES_FRIENDLY_PLAYER_AURA_DISPLAY_BUFFS", "Personal Buffs",
				"UNIT_NAMEPLATES_FRIENDLY_PLAYER_AURA_DISPLAY_BUFFS_TOOLTIP", "Show the temporary beneficial effects you have applied to the player."),
			Box("nameplateFriendlyPlayerAuraDisplay", 2, "UNIT_NAMEPLATES_FRIENDLY_PLAYER_AURA_DISPLAY_DEBUFFS", "Enemy Debuffs",
				"UNIT_NAMEPLATES_FRIENDLY_PLAYER_AURA_DISPLAY_DEBUFFS_TOOLTIP", "Show the temporary negative effects that enemies have applied to the player."),
			Box("nameplateFriendlyPlayerAuraDisplay", 3, "UNIT_NAMEPLATES_FRIENDLY_PLAYER_AURA_DISPLAY_BIG_DEBUFF", "Big Debuff",
				"UNIT_NAMEPLATES_FRIENDLY_PLAYER_AURA_DISPLAY_BIG_DEBUFF_TOOLTIP", "Show the temporary crowd control effects that enemies have applied to the player."),
		})
		local simplified = Rows({
			Box("nameplateSimplifiedTypes", 1, "UNIT_NAMEPLATES_SIMPLIFIED_MINIONS", "Minions",
				"UNIT_NAMEPLATES_SIMPLIFIED_MINIONS_TOOLTIP", "Units that belong to another player, such as pets, totems, or guardians."),
			Box("nameplateSimplifiedTypes", 2, "UNIT_NAMEPLATES_SIMPLIFIED_MINUS_MOBS", "Minor",
				"UNIT_NAMEPLATES_SIMPLIFIED_MINUS_MOBS_TOOLTIP", "Units that are weaker than normal."),
			Box("nameplateSimplifiedTypes", 3, "UNIT_NAMEPLATES_SIMPLIFIED_FRIENDLY_PLAYERS", "Friendly Players",
				"UNIT_NAMEPLATES_SIMPLIFIED_FRIENDLY_PLAYERS_TOOLTIP", "Players that belong to the same faction as you."),
			Box("nameplateSimplifiedTypes", 4, "UNIT_NAMEPLATES_SIMPLIFIED_FRIENDLY_NPCS", "Friendly NPCs",
				"UNIT_NAMEPLATES_SIMPLIFIED_FRIENDLY_NPCS_TOOLTIP", "NPCs that belong to the same faction as you."),
		})
		-- Nameplate Class Color: one list in the game's Options over its two settings (friendly, enemy).
		local classColor = Rows({
			Toggle("nameplateShowFriendlyClassColor", "UNIT_NAMEPLATES_CLASS_COLOR_FRIENDLY", "Friendly Players",
				"UNIT_NAMEPLATES_CLASS_COLOR_FRIENDLY_TOOLTIP", "Color friendly player nameplates using class colors."),
			Toggle("nameplateShowClassColor", "UNIT_NAMEPLATES_CLASS_COLOR_ENEMY", "Enemy Players",
				"UNIT_NAMEPLATES_CLASS_COLOR_ENEMY_TOOLTIP", "Color enemy player nameplates using class colors."),
		})
		UI.StandardPage(page, frame, {
			Groups({ { Label("UNIT_NAMEPLATES_THREAT_DISPLAY", "Aggro Display"), aggro, game = true },
				{ Label("UNIT_NAMEPLATES_CAST_BAR_DISPLAY", "Cast Bar Information"), cast, game = true },
				{ Label("UNIT_NAMEPLATES_SIMPLIFIED", "Simplify Nameplates"), simplified, game = true } }),
			Groups({ { Label("UNIT_NAMEPLATES_ENEMY_NPC_AURA_DISPLAY", "Enemy NPC Buffs/Debuffs"), auras, game = true },
				{ Label("UNIT_NAMEPLATES_ENEMY_PLAYER_AURA_DISPLAY", "Enemy Player Buffs/Debuffs"), enemyPlayers, game = true },
				{ Label("UNIT_NAMEPLATES_FRIENDLY_PLAYER_AURA_DISPLAY", "Friendly Player Buffs/Debuffs"), friendlyPlayers, game = true },
				{ Label("UNIT_NAMEPLATES_CLASS_COLOR", "Nameplate Class Color"), classColor, game = true } }),
		})
	end,
})
