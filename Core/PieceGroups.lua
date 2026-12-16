-- Which pieces FamiliarPad Edit Mode shows (its panel, UI/EditPanel.lua): the game's HUD Edit Mode
-- ticks, in its own groups, words and order (blizzard_editmode/shared/editmodemanager.xml, file 7110222:
-- the EditModeManagerSettingCheckButtonTemplate boxes, each with its category; the frames each one
-- shows from its Refresh in editmodemanager.lua, file 7110239), and a group for FamiliarPad's own.
--
-- The game's ticks work as the game's do: a ticked piece gets its box even while it is hidden (no
-- target, no party), an unticked one only while it shows. FamiliarPad's own work as a list: ticked,
-- its box shows; unticked, it has none (most of them, the rings, the bags, the feed, are only ever
-- seen in Edit Mode). A game piece in none of the groups (Player Frame, Minimap, Action Bars, Chat...)
-- is always on the screen and always shows, as in the game. Ticks are FamiliarPad's own (FamiliarPadDB.layout.ticks); the first time a
-- game one is asked, it starts as the game's own tick (C_EditMode.GetAccountSettings) and is kept from
-- then on. FamiliarPad never writes the game's.

local _, ns = ...

ns.defaults.layout.ticks = {} -- item key -> true / false

local Game = ns.GameText

-- An item: key (the game's own name for its box: its account setting is "Show" .. key), words,
-- and the frames (global names) or Edit Mode systems (Enum.EditModeSystem names) it covers.
local function Item(key, global, words, frames, systems)
	return { key = key, words = Game(global, words), frames = frames or {}, systems = systems }
end

ns.PIECE_GROUPS = {
	{ key = "own", words = "FamiliarPad", own = true },
	{ key = "frames", words = Game("HUD_EDIT_MODE_SETTINGS_CATEGORY_TITLE_FRAMES", "Frames"), items = {
		Item("TargetAndFocus", "HUD_EDIT_MODE_TARGET_AND_FOCUS", "Target and Focus", { "TargetFrame", "FocusFrame" }),
		Item("PetFrame", "HUD_EDIT_MODE_PET_FRAME_LABEL", "Pet Frame", { "PetFrame" }),
		Item("PartyFrames", "HUD_EDIT_MODE_PARTY_FRAMES_LABEL", "Party Frames", { "PartyFrame", "CompactPartyFrame" }),
		Item("BossFrames", "HUD_EDIT_MODE_BOSS_FRAMES_LABEL", "Boss Frames", { "BossTargetFrameContainer" }),
		Item("RaidFrames", "HUD_EDIT_MODE_RAID_FRAMES_LABEL", "Raid Frames", { "CompactRaidFrameContainer" }),
		Item("ArenaFrames", "HUD_EDIT_MODE_ARENA_FRAMES_LABEL", "Arena Frames", { "CompactArenaFrame" }),
	} },
	{ key = "combat", words = Game("HUD_EDIT_MODE_SETTINGS_CATEGORY_TITLE_COMBAT", "Combat"), items = {
		Item("BuffsAndDebuffs", "HUD_EDIT_MODE_BUFFS_AND_DEBUFFS_LABEL", "Buffs and Debuffs", { "BuffFrame", "DebuffFrame" }),
		Item("CastBar", "HUD_EDIT_MODE_CAST_BAR_LABEL", "Cast Bar", { "PlayerCastingBarFrame" }),
		Item("StanceBar", "HUD_EDIT_MODE_STANCE_BAR_LABEL", "Stance Bar", { "StanceBar" }),
		Item("PetActionBar", "HUD_EDIT_MODE_PET_ACTION_BAR_LABEL", "Pet Bar", { "PetActionBar" }),
		Item("PossessActionBar", "HUD_EDIT_MODE_POSSESS_ACTION_BAR_LABEL", "Possess Bar", { "PossessActionBar" }),
		Item("CooldownViewer", "HUD_EDIT_MODE_COOLDOWN_VIEWER_LABEL", "Cooldown Manager",
			{ "EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer", "BuffBarCooldownViewer" }),
		Item("PersonalResourceDisplay", "HUD_EDIT_MODE_PERSONAL_RESOURCE_DISPLAY_LABEL", "Personal Resource Display", nil,
			{ "PersonalResourceDisplay" }),
		Item("DamageMeter", "HUD_EDIT_MODE_DAMAGE_METER_LABEL", "Damage Meter", { "DamageMeter" }),
		Item("ExternalDefensives", "HUD_EDIT_MODE_EXTERNAL_DEFENSIVES_LABEL", "External Defensives", { "ExternalDefensivesFrame" }),
		Item("TotemActionBar", "HUD_EDIT_MODE_TOTEM_ACTION_BAR_LABEL", "Totem Bar", { "MultiCastActionBarFrame" }),
		Item("LossOfControl", "HUD_EDIT_MODE_LOSS_OF_CONTROL_LABEL", "Loss of Control", { "LossOfControlFrame" }),
		Item("SwingTimer", "HUD_EDIT_MODE_SWING_TIMER_LABEL", "Swing Timer",
			{ "SwingTimerMainHandFrame", "SwingTimerOffHandFrame", "SwingTimerRangedFrame" }),
		Item("ExtraAbilities", "HUD_EDIT_MODE_EXTRA_ABILITIES_LABEL", "Extra Abilities", { "ExtraAbilityContainer" }),
		Item("EncounterBar", "HUD_EDIT_MODE_ENCOUNTER_BAR_LABEL", "Encounter Bar", { "EncounterBar" }),
		Item("EncounterEvents", "HUD_EDIT_MODE_ENCOUNTER_EVENTS_LABEL", "Encounter Events", nil, { "EncounterEvents" }),
	} },
	{ key = "misc", words = Game("HUD_EDIT_MODE_SETTINGS_CATEGORY_TITLE_MISC", "Misc"), items = {
		Item("StatusTrackingBar2", "HUD_EDIT_MODE_STATUS_TRACKING_BAR_LABEL", "Status Bar 2", { "SecondaryStatusTrackingBarContainer" }),
		Item("VehicleLeaveButton", "HUD_EDIT_MODE_VEHICLE_LEAVE_BUTTON_LABEL", "Vehicle Exit Button", { "MainMenuBarVehicleLeaveButton" }),
		Item("HudTooltip", "HUD_EDIT_MODE_HUD_TOOLTIP_LABEL", "HUD Tooltip", { "GameTooltipDefaultContainer" }),
		Item("DurabilityFrame", "HUD_EDIT_MODE_DURABILITY_FRAME_LABEL", "Equipment Durability", { "DurabilityFrame" }),
		Item("TimerBars", "HUD_EDIT_MODE_TIMER_BARS_LABEL", "Duration Bars", { "MirrorTimerContainer" }),
		Item("LootFrame", "HUD_EDIT_MODE_LOOT_FRAME_LABEL", "Loot Window", { "LootFrame" }),
		Item("RaidWarning", "HUD_EDIT_MODE_RAID_WARNING_LABEL", "Raid Warnings", { "RaidWarningFrame" }),
		Item("GroupFinder", "HUD_EDIT_MODE_GROUP_FINDER_LABEL", "Group Finder", { "QueueStatusButton" }),
		Item("TalkingHeadFrame", "HUD_EDIT_MODE_TALKING_HEAD_FRAME_LABEL", "Talking Head", { "TalkingHeadFrame" }),
		Item("VehicleSeatIndicator", "HUD_EDIT_MODE_VEHICLE_SEAT_INDICATOR_LABEL", "Vehicle Seats", { "VehicleSeatIndicator" }),
		Item("ArchaeologyBar", "HUD_EDIT_MODE_ARCHAEOLOGY_BAR_LABEL", "Archaeology Bar", { "ArcheologyDigsiteProgressBar" }),
	} },
}

-- The item a game frame belongs to, by its global name or its Edit Mode system.
local byFrame, bySystem
local function Index()
	if byFrame then
		return
	end
	byFrame, bySystem = {}, {}
	for _, group in ipairs(ns.PIECE_GROUPS) do
		for _, item in ipairs(group.items or {}) do
			for _, name in ipairs(item.frames) do
				byFrame[name] = item
			end
			for _, system in ipairs(item.systems or {}) do
				local value = Enum and Enum.EditModeSystem and Enum.EditModeSystem[system]
				if value ~= nil then
					bySystem[value] = item
				end
			end
		end
	end
end

function ns.PieceItemOfFrame(frame)
	Index()
	local name = frame and frame.GetName and frame:GetName()
	return (name and byFrame[name]) or (frame and frame.system ~= nil and bySystem[frame.system]) or nil
end

-- An own piece's key: its id (the Experience Bar's rings, progress.xp and progress.rep, go with it).
function ns.OwnPieceKey(piece)
	return type(piece.id) == "string" and piece.id:match("^progress%.") and "progress" or piece.id
end

-- The game's own tick for an item, or nil.
local function GameTick(key)
	local setting = Enum and Enum.EditModeAccountSetting and Enum.EditModeAccountSetting["Show" .. key]
	if setting == nil or not (C_EditMode and C_EditMode.GetAccountSettings) then
		return nil
	end
	for _, each in ipairs(C_EditMode.GetAccountSettings() or {}) do
		if each.setting == setting then
			return each.value == 1
		end
	end
end

-- own: true for FamiliarPad's (they start ticked).
local FIRST_ON = { TargetAndFocus = true }

function ns.PieceTicked(key, own)
	local ticks = ns.db.layout.ticks
	if ticks[key] == nil then
		if own then
			return true
		end
		-- (The first time: as the game's Edit Mode has it, kept. Target and Focus starts on whatever the
		-- game's says: FamiliarPad draws a sample Target Frame for it, Core/Pieces.lua SAMPLED.)
		ticks[key] = GameTick(key) or FIRST_ON[key] or false
	end
	return ticks[key]
end

function ns.SetPieceTicked(key, on)
	ns.db.layout.ticks[key] = on and true or false
	ns.Log("ui", "edit: %s %s", key, on and "ticked" or "unticked")
end

-- The game items the game has now: at least one of its frames is an Edit Mode piece.
local function Has(item)
	for _, name in ipairs(item.frames) do
		local frame = rawget(_G, name)
		if type(frame) == "table" and frame.system ~= nil then
			return true
		end
	end
	if item.systems then
		for _, piece in ipairs(ns.GameSystemFrames and ns.GameSystemFrames() or {}) do
			if ns.PieceItemOfFrame(piece) == item then
				return true
			end
		end
	end
	return false
end

-- The panel's groups as they are now: { words, key, items = { { key, words, own, on } } }.
function ns.PieceGroupsNow()
	local out = {}
	for _, group in ipairs(ns.PIECE_GROUPS) do
		local entry = { key = group.key, words = group.words, items = {} }
		if group.own then
			local seen = {}
			for _, piece in ipairs(ns.PIECES) do
				local key = ns.OwnPieceKey(piece)
				if piece.own and not seen[key] and (not piece.InUse or piece.InUse()) then
					seen[key] = true
					table.insert(entry.items, { key = key, words = piece.name, own = true, on = ns.PieceTicked(key, true) })
				end
			end
		else
			for _, item in ipairs(group.items) do
				if Has(item) then
					table.insert(entry.items, { key = item.key, words = item.words, on = ns.PieceTicked(item.key) })
				end
			end
		end
		if #entry.items > 0 then
			table.insert(out, entry)
		end
	end
	return out
end
