-- luacheck for FamiliarPad's own files (restructure plan, step A5). Run through tests/verify.py, which
-- adds every name the test stand-in defines (tests/widget_api.lua's game functions, tests/mock_wow.lua,
-- tests/mock_secure.lua) as a read-only game global, and checks only:
--   111 / 112 / 113  a global set, changed or read that neither the game nor FamiliarPad has
--   321              a local read before it is given a value
-- Every other warning is counted and printed, not failed (fix none of them unasked).
std = "lua51"
max_line_length = false

-- FamiliarPad's own globals (CLAUDE.md rule 2). Named secure buttons are made through CreateFrame and
-- reached through _G, so luacheck never sees them as globals.
globals = { "FamiliarPadDB", "FamiliarPadCharDB", "SLASH_FAMILIARPAD1", "SLASH_FAMILIARPAD2", "SlashCmdList" }

-- The game's names FamiliarPad reads that neither the stand-in nor the game's API documentation
-- list has: FrameXML's functions, frames, tables and strings. A name goes here only when it is the
-- game's (or, for ForeverChatToggleDB, Forever Chat Toggle's saved settings, which Hide Chat reads).
read_globals = {
	"BLIZZARD_STORE", "BankFrame", "CANCEL", "CHAT_FRAMES", "CHAT_MSG_GUILD", "CHAT_MSG_PARTY", "CHAT_MSG_RAID",
	"CHAT_MSG_SAY", "CONTAINER_OFFSET_X", "CONTAINER_OFFSET_Y", "C_ToyBox", "ChatEdit_ActivateChat", "ChatFontNormal",
	"ChatFrame1", "ClickSendMailItemButton", "ColorManager", "DeclineGroup", "ERR_NOT_IN_COMBAT",
	"ERR_QUEST_ACCEPTED_S", "ERR_QUEST_COMPLETE_S", "EditModeManagerFrame", "FACTION_BAR_COLORS",
	"ForeverChatToggleDB", "GAMEMENU_OPTIONS", "GameEvent", "GameFontHighlight",
	"GameTooltip_SuppressAutomaticCompareItem", "GamepadActionBarBindingUtil", "GetActionBarPage", "GetChannelList",
	"GetChannelName", "GetFlyoutInfo", "GetInventoryItemID", "GetNumSpecializations", "GetNumTalentTabs",
	"GetQuestLogSpecialItemInfo", "GetRaidRosterInfo", "GetRealmName", "GetScreenWidth", "GetShapeshiftForm",
	"GetTalentTabInfo", "GetUIPanel", "GetWatchedFactionInfo", "HUD_EDIT_MODE_MENU", "INVSLOT_RANGED", "InputUtil",
	"IsMounted", "IsQuestLogSpecialItemInRange", "IsSpellKnown", "ItemLocation", "LOCALIZED_CLASS_NAMES_MALE",
	"MinimapConstants", "NUM_CHAT_WINDOWS", "NameplatesOverrides", "PlayerHasToy", "PlayerSpellsUtil",
	"RAID_CLASS_COLORS", "SetItemRef", "SettingsPanel", "SmartNavigation", "SpellIsTargeting", "ToggleSheath",
	"UIErrorsFrame", "UnitIsGameObject", "UnitIsInteractable", "UnitIsPlayer", "WHISPER", "geterrorhandler",
}
