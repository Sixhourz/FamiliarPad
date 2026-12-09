-- Interface › Nameplates: Padline's quest marks, then WoW Forever's own nameplate settings
-- (marked Game), with the game's names and descriptions. The English text is Forever's own
-- GlobalStrings (1.60.1), used only if the game's are missing. Each row changes the game's
-- setting; Y puts back Padline's start value (Core/Nameplates.lua). A setting the game doesn't
-- have isn't shown. The details (aggro, cast bars, auras) are on an Advanced tab.

local _, ns = ...
local UI = ns.UI

local function Label(global, fallback)
	local text = global and _G[global]
	return type(text) == "string" and text or fallback
end

local GAME = " · Game"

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
		label = Label(global, fallback) .. GAME, kind = "toggle",
		get = function() return GetCVar(cvar) == "1" end,
		set = function(value) SetCVar(cvar, value and "1" or "0") end,
		default = default,
		about = Label(tip, tipFallback) .. (start and " Padline starts it at a value for a controller and a small screen." or ""),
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
		label = Label(global, fallback) .. GAME, kind = "slider", min = min, max = max, step = step, format = format,
		get = function() return tonumber(GetCVar(cvar)) end,
		set = function(value) SetCVar(cvar, tostring(value)) end,
		default = tonumber(start or (C_CVar and C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(cvar))),
		about = Label(tip, tipFallback),
	}
end

-- Leaves out settings the game doesn't have.
local function Rows(list)
	local rows = {}
	for index = 1, table.maxn(list) do
		if list[index] then
			table.insert(rows, list[index])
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
		label = Label("UNIT_NAMEPLATES_STYLE", "Style") .. GAME, kind = "choice",
		choices = { { "1", Label("UNIT_NAMEPLATES_STYLE_THIN", "Default") }, { "0", Label("UNIT_NAMEPLATES_STYLE_MODERN", "Large") },
			{ "2", Label("UNIT_NAMEPLATES_STYLE_BLOCK", "Block") }, { "4", Label("UNIT_NAMEPLATES_STYLE_CAST_FOCUS", "Cast Focus") } },
		get = function() return GetCVar(cvar) end,
		set = function(value) SetCVar(cvar, value) end,
		default = default,
		about = Label("UNIT_NAMEPLATES_STYLE_TOOLTIP", "Controls the way the contents of nameplates are displayed on the screen.") .. " Padline leaves it as the game has it.",
	}
end

local function Percent(value)
	return value and ("%d%%"):format(math.floor(value * 100 + 0.5)) or ""
end
local function Whole(value)
	return value and tostring(math.floor(value + 0.5)) or ""
end

-- The preview: an enemy plate with a quest mark, as the settings draw it.
local function PlatePreview(preview)
	local p = preview.padlinePlate
	if not p then
		p = {}
		preview.padlinePlate = p
		p.bar = preview:CreateTexture(nil, "ARTWORK")
		UI.Fill(p.bar, { 0.75, 0.2, 0.2, 1 })
		p.bar:SetSize(110, 10)
		local name = UI.Text(preview, "GameFontHighlightSmall", UI.COLOR.text)
		name:SetPoint("BOTTOM", p.bar, "TOP", 0, 3)
		name:SetText("Kobold Vermin")
		p.mark = CreateFrame("Frame", nil, preview)
		p.mark:SetSize(54, 18)
		p.skull = p.mark:CreateTexture(nil, "ARTWORK")
		p.skull:SetTexture(ns.QUEST_MARK_ICON.kill)
		p.skull:SetSize(16, 16)
		p.skull:SetPoint("LEFT")
		local count = UI.Text(p.mark, "GameFontHighlightSmall", UI.COLOR.text)
		count:SetPoint("LEFT", p.skull, "RIGHT", 2, 0)
		count:SetText("5/12")
	end
	local marks = ns.db.questMarks
	p.mark:SetShown(marks.show)
	p.mark:SetScale(marks.size or 1)
	p.bar:ClearAllPoints()
	p.bar:SetPoint("CENTER", marks.side == "right" and -30 or 30, -6) -- room for the biggest mark
	p.mark:ClearAllPoints()
	if marks.side == "right" then
		p.mark:SetPoint("LEFT", p.bar, "RIGHT", 2, 4)
	else
		p.mark:SetPoint("RIGHT", p.bar, "LEFT", -2, 4)
	end
end

UI.AddPage({
	section = "Interface",
	tab = "Nameplates",
	title = "Interface",
	sub = "Rows marked Game are WoW Forever's own nameplate settings, changed here too.",
	Build = function(page, frame)
		local marks = {
			{ label = "Show Quest Marks", kind = "toggle",
				get = function() return ns.db.questMarks.show end,
				set = function(value) ns.db.questMarks.show = value ns.RedrawQuestMarks() end,
				default = true, preview = PlatePreview,
				about = "On an enemy's nameplate: a skull and 5/12 for a kill your quest needs, a bag and 2/8 for an item it drops, a ! for anything else. Two at most; gone once that part of the quest is done." },
			{ label = "Where", kind = "choice", choices = { { "left", "Left of Name" }, { "right", "Right of Name" } },
				get = function() return ns.db.questMarks.side end,
				set = function(value) ns.db.questMarks.side = value ns.RedrawQuestMarks() end,
				default = "left", preview = PlatePreview,
				about = "Which side of the nameplate the quest marks go." },
			{ label = "Mark Size", kind = "slider", min = 0.8, max = 1.6, step = 0.1,
				get = function() return ns.db.questMarks.size end,
				set = function(value) ns.db.questMarks.size = value ns.RedrawQuestMarks() end,
				default = 1, preview = PlatePreview,
				format = function(value) return value and ("%d%%"):format(math.floor(value * 100 + 0.5)) or "" end,
				about = "How big the quest marks and their counts are beside the nameplate." },
			{ label = "Set Padline's Start Values", kind = "text",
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
					for _ in pairs(ns.db.nameplates.before) do count = count + 1 end
					return count .. " settings"
				end,
				open = function()
					ns.PutBackNameplates()
					ns.db.nameplates.started = false
					for _, row in ipairs(page.rows) do
						if row.frame then UI.RefreshRow(row) end
					end
				end,
				about = "A puts back every value the game had before Padline's start values." },
		}
		local which = Rows({
			Toggle("nameplateShowAll", "UNIT_NAMEPLATES_AUTOMODE", "Always Show Nameplates",
				"OPTION_TOOLTIP_UNIT_NAMEPLATES_AUTOMODE", "Nameplates by default are only shown in combat. Check this to show all nameplates all the time."),
			Toggle("nameplateShowEnemies", "UNIT_NAMEPLATES_SHOW_ENEMIES", "Enemy Unit Nameplate",
				"OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_ENEMIES", "Show nameplates for enemy units"),
			Toggle("nameplateShowEnemyMinions", "UNIT_NAMEPLATES_SHOW_ENEMY_MINIONS", "Minions",
				"OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_ENEMY_MINIONS", "Turn this on to display Unit Nameplates for enemy pets, guardians, and totems."),
			Toggle("nameplateShowEnemyMinus", "UNIT_NAMEPLATES_SHOW_ENEMY_MINUS", "Minor",
				"OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_ENEMY_MINUS", "Turn this on to display Unit Nameplates for minor enemies."),
			Toggle("nameplateShowFriendlyPlayers", "UNIT_NAMEPLATES_SHOW_FRIENDS", "Friendly Player Nameplates",
				"OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_FRIENDS", "Show nameplates for friendly players"),
			Toggle("nameplateShowFriendlyNpcs", "UNIT_NAMEPLATES_SHOW_FRIENDLY_NPCS", "Friendly NPC Nameplates",
				"UNIT_NAMEPLATES_SHOW_FRIENDLY_NPCS_TOOLTIP", "Show Nameplates for friendly NPCs"),
		})
		local look = Rows({
			Style(),
			Number("nameplateSize", "UNIT_NAMEPLATES_GLOBAL_SCALE", "Size",
				"UNIT_NAMEPLATES_GLOBAL_SCALE_TOOLTIP", "Controls the size nameplates are displayed on the screen.", 1, 5, 1, Whole),
			Number("nameplateAuraScale", "UNIT_NAMEPLATES_DEBUFF_SCALE", "Buff/Debuff Scale",
				"UNIT_NAMEPLATES_DEBUFF_SCALE_TOOLTIP", "Controls the size nameplate buffs and debuffs are displayed on the screen.", 0.7, 1.4, 0.1, Percent),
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
		})
		UI.StandardPage(page, frame, {
			Groups({ { "Quest marks", marks }, { Label("NAMEPLATES_LABEL", "Nameplates"), which } }),
			Groups({ { "Look", look }, { Label("UNIT_NAMEPLATES_INFO_DISPLAY", "Nameplate Information"), info } }),
		})
	end,
})

UI.AddPage({
	section = "Interface",
	tab = "Nameplate details",
	advanced = true,
	title = "Interface",
	sub = "More of WoW Forever's own nameplate settings: aggro, cast bars and buffs.",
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
			Toggle("nameplateShowOffscreen", "UNIT_NAMEPLATES_SHOW_OFFSCREEN", "Show Offscreen Nameplates",
				"UNIT_NAMEPLATES_SHOW_OFFSCREEN_TOOLTIP", "Controls whether nameplates for offscreen units are displayed."),
		})
		UI.StandardPage(page, frame, {
			Groups({ { Label("UNIT_NAMEPLATES_THREAT_DISPLAY", "Aggro Display"), aggro },
				{ Label("UNIT_NAMEPLATES_CAST_BAR_DISPLAY", "Cast Bar Information"), cast } }),
			Groups({ { Label("UNIT_NAMEPLATES_ENEMY_NPC_AURA_DISPLAY", "Enemy NPC Buffs/Debuffs"), auras } }),
		})
	end,
})
