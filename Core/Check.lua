-- The in-game check (`/fpad check`, or Help › Check In Game): what the tests outside the
-- game can't prove. Part is automatic (does the game have each function, setting and picture
-- FamiliarPad counts on, does the secure code get what it needs); part is a short list of things
-- to try with the pad, each saying what should happen. The report shows in a box to copy and
-- goes into the debug log (layer "check"), so it is in the saved file too.

local _, ns = ...

local part = ns.Part("Check", { always = "a diagnostic: /fpad check, in both modes" })
-- (Whether FamiliarPad is on, for the lines it writes: the owner's one named read.)
local function PadOn()
	return ns.PadModeOn()
end

-- Every game picture (atlas) FamiliarPad draws. tests/verify.py keeps this list and its own
-- KNOWN_ATLASES (with where each was seen) the same.
ns.GAME_ATLASES = {
	-- (Add-on Buttons, UI/AddonButtons.lua: the game's own add-on mark on the minimap)
	"ui-hud-minimap-addon-indicator",
	-- (Edit Mode's sample Target Frame and Target of Target, UI/UnitSamples.lua: the game's unit frame art)
	"UI-HUD-UnitFrame-Target-PortraitOn", "UI-HUD-UnitFrame-Target-PortraitOn-Type", "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health",
	"UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health-Mask", "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana", "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana-Mask",
	"UI-HUD-UnitFrame-SmallCircle", "UI-HUD-UnitFrame-TargetofTarget-PortraitOn", "UI-HUD-UnitFrame-TargetofTarget-PortraitOn-Bar-Health",
	"UI-HUD-UnitFrame-TargetofTarget-PortraitOn-Bar-Mana", "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health-Mask", "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Mana-Mask",
	-- (Sample nameplates in Live Preview, UI/NameplateSamples.lua: the game's nameplate art)
	"UI-HUD-CoolDownManager-Bar", "UI-HUD-CoolDownManager-Bar-BG", "ui-hud-nameplates-importantcast",
	"UI-HUD-Nameplates-Aggro-Flare", "nameplates-icon-elite-gold",
	"ui-hud-nameplates-deselected-overlay", "ui-hud-nameplates-levelindicator", "UI-HUD-CoolDownManager-Mask",
	"UI-HUD-CoolDownManager-IconOverlay",
	-- (Moving Style's dials, UI/MovingDials.lua: the game's targeting radial and the minimap's player arrow)
	"gamepad-targetingradial-section-focused", "gamepad-targetingradial-radial-circle", "gamepad-targetingradial-active",
	"gamepad-targetingradial-incombat", "gamepad-targetingradial-softindicator", "UI-HUD-Minimap-Arrow-Player",
	-- (Live Preview's test cast on the game's own cast bars, drawn the game's way: UI/CastBar.lua)
	"ui-castingbar-textbox", "ui-castingbar-background", "ui-castingbar-filling-standard",
	"ui-castingbar-frame", "ui-castingbar-pip",
	-- (FamiliarPad's own cast bar, UI/CastBar.lua, in the game's art)
	"ui-castingbar-filling-channel", "ui-castingbar-uninterruptable", "ui-castingbar-interrupted",
	"ui-castingbar-full-standard", "ui-castingbar-full-channel", "ui-castingbar-full-glow-standard",
	"ui-castingbar-full-glow-channel", "ui-castingbar-shield",
	-- (FamiliarPad's progress bars, UI/ProgressBars.lua, in the game's Forever bar art)
	"ui-hud-experiencebar-background-camelot", "ui-hud-experiencebar-frame-camelot", "ui-hud-experiencebar-fill-experience-camelot", "ui-hud-experiencebar-fill-rested-camelot",
	"ui-hud-experiencebar-fill-prediction-camelot", "ui-hud-experiencebar-frame-pip-camelot", "ui-hud-experiencebar-fill-reputation-faction-red-camelot", "ui-hud-experiencebar-fill-reputation-faction-orange-camelot",
	"ui-hud-experiencebar-fill-reputation-faction-yellow-camelot", "ui-hud-experiencebar-fill-reputation-faction-green-camelot", "ui-hud-experiencebar-fill-reputation-faction-blue-camelot",
	-- (the Edit Mode panel's New Layout row, UI/EditPanel.lua: the game's plus)
	"editmode-new-layout-plus",
	-- (the look pass, UI/Look.lua: UI.LOOK_ATLASES)
	"gamepad-uiframemetal-focus", "options_innerframe", "uiframe-activetab-left", "_uiframe-activetab-center",
	"uiframe-activetab-right", "gamepad-smartnavcursor-panel-tab1-selected-glow",
	"common-icon-checkmark", "services-icon-warning", "options_tab_left", "options_tab_middle", "options_tab_right", "options_tab_active_left",
	"options_tab_active_middle", "options_tab_active_right", "options_listexpand_left", "_options_listexpand_middle",
	"options_listexpand_right", "options_listexpand_right_expanded", "options_list_active", "options_horizontaldivider",
	"spellbook-item-iconframe", "spellbook-item-spellicon-mask", "spellbook-item-backplate", "options_list_hover",
	"Minimal_SliderBar_Left", "_Minimal_SliderBar_Middle", "Minimal_SliderBar_Right", "Minimal_SliderBar_Button",
	"Minimal_SliderBar_Button_Left", "Minimal_SliderBar_Button_Right",
	-- (Quick Bind's mark and its row off the bar: UI/QuickMark.lua)
	"gamepad-actionbar-fx-circglw", "gamepad-actionbar-fx-squareglw", "gamepad-actionbar-circleslot-blank-normal",
	"common-search-clearbutton", "gamepad-ability-icon-jump", "crosshair_inspect_32", "128-redbutton-exit",
	"gamepad-actionbar-bg", "gamepad-actionbar-focus-bg-section", "gamepad-actionbar-focus-keybind-bg",
	"gamepad-actionbar-slot-bg-empty", "gamepad-actionbar-fx-trigger-behind", "gamepad-actionbar-fx-triggerL-top",
	"gamepad-actionbar-squareslot-dropshadow", "gamepad-actionbar-circleslot-dropshadow",
	"gamepad-actionbar-focus-bg-square", "gamepad-actionbar-focus-bg-circ",
	"gamepad-actionbar-squareslot-border-normal", "gamepad-actionbar-squareslot-border-pressed",
	"gamepad-actionbar-squareslot-border-selected", "gamepad-actionbar-circleslot-border-normal",
	"gamepad-actionbar-circleslot-border-pressed", "gamepad-actionbar-circleslot-border-selected",
	"gamepad-actionbar-circleslot-border-hover", "gamepad-actionbar-squareslot-border-hover",
	"gamepad-actionbar-circleslot-xbox-a-normal", "gamepad-actionbar-circleslot-xbox-b-normal",
	"gamepad-actionbar-circleslot-xbox-x-normal", "gamepad-actionbar-circleslot-xbox-y-normal",
	"gamepad-actionbar-circleslot-ps-cross-normal", "gamepad-actionbar-circleslot-ps-circle-normal",
	"gamepad-actionbar-circleslot-ps-square-normal", "gamepad-actionbar-circleslot-ps-triangle-normal",
	"gamepad-actionbar-squareslot-generic-dpadup-normal", "gamepad-actionbar-squareslot-generic-dpaddown-normal",
	"gamepad-actionbar-squareslot-generic-dpadleft-normal", "gamepad-actionbar-squareslot-generic-dpadright-normal",
	"gamepad-actionbar-fx-triggerL-top-ps", "gamepad-actionbar-fx-triggerL-top-switch",
	"gamepad-actionbar-fx-triggerR-top", "gamepad-actionbar-fx-triggerR-top-ps",
	"gamepad-actionbar-fx-triggerR-top-switch", "gamepad-targeting-left-shoulder-bg",
	"gamepad-targeting-right-shoulder-bg", "gamepad-targeting-left-shoulder-pressed",
	"gamepad-targeting-right-shoulder-pressed", "gamepad-targeting-friendly", "gamepad-targeting-hostile",
	"gamepad-targeting-last-hostile", "gamepad-radial-icon-quests", "gamepad-radial-icon-viewbuffs", "gamepad-radial-icon-bags",
	-- (the Main Menu ring, Core/MainMenu.lua and UI/Ring.lua: the game's Start wheel's pictures)
	"gamepad-radial-icon-groupfinder", "gamepad-radial-icon-minimapsettings", "gamepad-footer-slot-bg", "gamepad-footer-slot-frameneutral", "gamepad-radial-icon-legacy", "gamepad-radial-icon-shop", "gamepad-radial-icon-communities", "gamepad-radial-icon-social", "gamepad-radial-icon-collections", "gamepad-radial-icon-character", "gamepad-radial-icon-professions", "gamepad-radial-icon-talents", "gamepad-radial-icon-chat", "gamepad-radial-icon-gamemenu", "gamepad-radial-icon-spellbook", "gamepad-radial-icon-stopwatch", "gamepad-radial-icon-calendar", "gamepad-radial-icon-controllermap", "gamepad-radial-icon-editcrossbars-up", "gamepad-radial-icon-editradials-up", "gamepad-radial-icon-gamemenu2", "gamepad-radial-icon-targeting-up", "gamepad-radial-icon-inspecthud-up", "gamepad-radial-icon-questlog-up", "UI-RefreshButton",
	-- (Hide Chat: its Main Menu slice, and the Activity Feed's quest rows: Core/ChatHide)
	"voicechat-icon-textchat-silenced", "questturnin", "questnormal",
	"socialqueuing-icon-eye", -- (Immersion Mode's slice)
	-- (The bar layouts' art gallery, Core/BarLayouts.lua's M.ART: read from Forever's atlas list, not yet seen)
	"UI-HUD-ActionBar-Gryphon-Left", "UI-HUD-ActionBar-Wyvern-Left", "UI-HUD-ActionBar-IconFrame-Slot", "UI-HUD-ActionBar-Frame-Divider-ThreeSlice-EdgeTop", "UI-HUD-ActionBar-Frame-Divider-ThreeSlice-EdgeBottom", "UI-HUD-ExperienceBar-Background-Camelot", "UI-HUD-ExperienceBar-Frame-Camelot", "UI-HUD-ExperienceBar-Fill-Experience-Camelot", "UI-HUD-ExperienceBar-Fill-Rested-Camelot", "UI-HUD-ExperienceBar-Fill-Reputation-Camelot",
	"UI-HUD-ActionBar-Frame-Background-NineSlice-Center", "UI-Frame-DiamondMetal-CornerTopLeft", "UI-Frame-DiamondMetal-CornerTopRight", "UI-Frame-DiamondMetal-CornerBottomLeft", "UI-Frame-DiamondMetal-CornerBottomRight", "_UI-Frame-DiamondMetal-EdgeTop", "_UI-Frame-DiamondMetal-EdgeBottom", "!UI-Frame-DiamondMetal-EdgeLeft", "!UI-Frame-DiamondMetal-EdgeRight", "hud-mainmenubar-gryphon", "BattleBar-EndCap", "dragonflight-dragonheadleft", "ui-frame-thewarwithin-embellishmentleft", "heavybronze-frame-basic", "heavybronze-horz-cornerbracket-tl", "heavybronze-horz-cornerbracket-bl", "ui-notification-expand", "legacy-progressbar-frame", "_BattleBar-Mid", "common-framedivider", "bank-divider", "talents-small-divider-c60", "kiosk-mode-divider-c60", "ui-hud-boss-dragon-center", "dragonflight-golddetailtop", "ui-frame-thewarwithin-embellishmenttop", "talents-main-ring-c60", "tokens-frame-regular", "ui-diamonddialogbox-border", "talents-inner-frame-c60", "!UI-HUD-ActionBar-Frame-Divider-ThreeSlice-Center",
	"playerpartyblip", "Waypoint-MapPin-Untracked", "Waypoint-MapPin-Tracked", "ui-questpoi-questnumber", "ui-questpoi-questnumber-supertracked", "Quest-In-Progress-Icon-yellow", "Quest-In-Progress-Icon-Brown", "UI-QuestIcon-TurnIn-Normal", -- (Peek Map)
	"Crosshair_PVP_128", "gamepad-radial-menu-toptext", "gamepad-radial-menu-bottomtext",
	"gamepad-radialgamemenu-cursorbg-neutral", "gamepad-radialgamemenu-cursorbg-inactive",
	-- The button pictures in hints (Core/Devices.lua GLYPH_SETS)
	"gamepad-ps-buttoncircle-normal", "gamepad-ps-buttoncrox-normal", "gamepad-ps-buttonsquare-normal",
	"gamepad-ps-buttontriangle-normal", "gamepad-ps-dpadall-normal", "gamepad-ps-dpaddown-normal",
	"gamepad-ps-dpadleft-normal", "gamepad-ps-dpadleftright-normal", "gamepad-ps-dpadright-normal",
	"gamepad-ps-dpadup-normal", "gamepad-ps-dpadupdown-normal", "gamepad-ps-menu-normal",
	"gamepad-ps-stickl3-normal", "gamepad-ps-stickr-normal", "gamepad-ps-stickr3-normal",
	"gamepad-ps-touchpad-normal", "gamepad-ps-triggerl1-normal", "gamepad-ps-triggerl2-normal",
	"gamepad-ps-triggerr1-normal", "gamepad-ps-triggerr2-normal", "gamepad-switch-128x-dpad-all-normal",
	"gamepad-switch-128x-dpad-down-normal", "gamepad-switch-128x-dpad-left-default", "gamepad-switch-128x-dpad-leftright-normal",
	"gamepad-switch-128x-dpad-right-normal", "gamepad-switch-128x-dpad-up-normal", "gamepad-switch-128x-dpad-updown-normal",
	"gamepad-switch-128x-face-a-normal", "gamepad-switch-128x-face-b-normal", "gamepad-switch-128x-face-x-normal",
	"gamepad-switch-128x-face-y-normal", "gamepad-switch-128x-minus-normal", "gamepad-switch-128x-plus-normal",
	"gamepad-switch-128x-shoulder-l-normal", "gamepad-switch-128x-shoulder-r-normal", "gamepad-switch-128x-stick-l3-normal",
	"gamepad-switch-128x-stick-r-normal", "gamepad-switch-128x-stick-r3-normal", "gamepad-switch-128x-zl-normal",
	"gamepad-switch-128x-zr-normal", "gamepad-xbox1-buttona-normal", "gamepad-xbox1-buttonb-normal",
	"gamepad-xbox1-buttonx-normal", "gamepad-xbox1-buttony-normal", "gamepad-xbox1-dpadall-normal",
	"gamepad-xbox1-dpaddown-normal", "gamepad-xbox1-dpadleft-normal", "gamepad-xbox1-dpadleftright-normal",
	"gamepad-xbox1-dpadright-normal", "gamepad-xbox1-dpadup-normal", "gamepad-xbox1-dpadupdown-normal",
	"gamepad-xbox1-menu-normal", "gamepad-xbox1-stick-l3-normal", "gamepad-xbox1-stick-r-normal",
	"gamepad-xbox1-stick-r3-normal", "gamepad-xbox1-trigger-lb-normal", "gamepad-xbox1-trigger-lt-normal",
	"gamepad-xbox1-trigger-rb-normal", "gamepad-xbox1-trigger-rt-normal", "gamepad-xbox1-view-normal",
	"gamepad-ps-buttoncircle-disabled", "gamepad-ps-buttoncircle-down", "gamepad-ps-buttoncircle-focus",
	"gamepad-ps-buttoncrox-disabled", "gamepad-ps-buttoncrox-down", "gamepad-ps-buttoncrox-focus",
	"gamepad-ps-buttonsquare-disabled", "gamepad-ps-buttonsquare-down", "gamepad-ps-buttonsquare-focus",
	"gamepad-ps-buttontriangle-disabled", "gamepad-ps-buttontriangle-down", "gamepad-ps-buttontriangle-focus",
	"gamepad-ps-dpadall-disabled", "gamepad-ps-dpadall-down", "gamepad-ps-dpadall-focus",
	"gamepad-ps-dpaddown-disabled", "gamepad-ps-dpaddown-down", "gamepad-ps-dpaddown-focus",
	"gamepad-ps-dpadleft-disabled", "gamepad-ps-dpadleft-down", "gamepad-ps-dpadleft-focus",
	"gamepad-ps-dpadleftright-disabled", "gamepad-ps-dpadleftright-down", "gamepad-ps-dpadleftright-focus",
	"gamepad-ps-dpadright-disabled", "gamepad-ps-dpadright-down", "gamepad-ps-dpadright-focus",
	"gamepad-ps-dpadup-disabled", "gamepad-ps-dpadup-down", "gamepad-ps-dpadup-focus",
	"gamepad-ps-dpadupdown-disabled", "gamepad-ps-dpadupdown-down", "gamepad-ps-dpadupdown-focus",
	"gamepad-ps-menu-disabled", "gamepad-ps-menu-down", "gamepad-ps-menu-focus", "gamepad-ps-stickl-disabled",
	"gamepad-ps-stickl-down", "gamepad-ps-stickl-focus", "gamepad-ps-stickl-normal",
	"gamepad-ps-stickl3-disabled", "gamepad-ps-stickl3-down", "gamepad-ps-stickl3-focus",
	"gamepad-ps-stickr-disabled", "gamepad-ps-stickr-down", "gamepad-ps-stickr-focus",
	"gamepad-ps-stickr3-disabled", "gamepad-ps-stickr3-down", "gamepad-ps-stickr3-focus",
	"gamepad-ps-touchpad-disabled", "gamepad-ps-touchpad-down", "gamepad-ps-touchpad-focus",
	"gamepad-ps-triggerl1-disabled", "gamepad-ps-triggerl1-down", "gamepad-ps-triggerl1-focus",
	"gamepad-ps-triggerl2-disabled", "gamepad-ps-triggerl2-down", "gamepad-ps-triggerl2-focus",
	"gamepad-ps-triggerr1-disabled", "gamepad-ps-triggerr1-down", "gamepad-ps-triggerr1-focus",
	"gamepad-ps-triggerr2-disabled", "gamepad-ps-triggerr2-down", "gamepad-ps-triggerr2-focus",
	"gamepad-switch-128x-dpad-all-disabled", "gamepad-switch-128x-dpad-all-pressed",
	"gamepad-switch-128x-dpad-all-selected", "gamepad-switch-128x-dpad-down-disabled",
	"gamepad-switch-128x-dpad-down-pressed", "gamepad-switch-128x-dpad-down-selected",
	"gamepad-switch-128x-dpad-left-disabled", "gamepad-switch-128x-dpad-left-pressed",
	"gamepad-switch-128x-dpad-left-selected", "gamepad-switch-128x-dpad-leftright-disabled",
	"gamepad-switch-128x-dpad-leftright-pressed", "gamepad-switch-128x-dpad-leftright-selected",
	"gamepad-switch-128x-dpad-right-disabled", "gamepad-switch-128x-dpad-right-pressed",
	"gamepad-switch-128x-dpad-right-selected", "gamepad-switch-128x-dpad-up-disabled",
	"gamepad-switch-128x-dpad-up-pressed", "gamepad-switch-128x-dpad-up-selected",
	"gamepad-switch-128x-dpad-updown-disabled", "gamepad-switch-128x-dpad-updown-pressed",
	"gamepad-switch-128x-dpad-updown-selected", "gamepad-switch-128x-face-a-disabled",
	"gamepad-switch-128x-face-a-pressed", "gamepad-switch-128x-face-a-selected",
	"gamepad-switch-128x-face-b-disabled", "gamepad-switch-128x-face-b-pressed",
	"gamepad-switch-128x-face-b-selected", "gamepad-switch-128x-face-x-disabled",
	"gamepad-switch-128x-face-x-pressed", "gamepad-switch-128x-face-x-selected",
	"gamepad-switch-128x-face-y-disabled", "gamepad-switch-128x-face-y-pressed",
	"gamepad-switch-128x-face-y-selected", "gamepad-switch-128x-minus-disabled",
	"gamepad-switch-128x-minus-pressed", "gamepad-switch-128x-minus-selected",
	"gamepad-switch-128x-plus-disabled", "gamepad-switch-128x-plus-pressed",
	"gamepad-switch-128x-plus-selected", "gamepad-switch-128x-shoulder-l-disabled",
	"gamepad-switch-128x-shoulder-l-pressed", "gamepad-switch-128x-shoulder-l-selected",
	"gamepad-switch-128x-shoulder-r-disabled", "gamepad-switch-128x-shoulder-r-pressed",
	"gamepad-switch-128x-shoulder-r-selected", "gamepad-switch-128x-stick-l-disabled",
	"gamepad-switch-128x-stick-l-normal", "gamepad-switch-128x-stick-l-pressed",
	"gamepad-switch-128x-stick-l-selected", "gamepad-switch-128x-stick-l3-disabled",
	"gamepad-switch-128x-stick-l3-pressed", "gamepad-switch-128x-stick-l3-selected",
	"gamepad-switch-128x-stick-r-disabled", "gamepad-switch-128x-stick-r-pressed",
	"gamepad-switch-128x-stick-r-selected", "gamepad-switch-128x-stick-r3-disabled",
	"gamepad-switch-128x-stick-r3-pressed", "gamepad-switch-128x-stick-r3-selected",
	"gamepad-switch-128x-zl-disabled", "gamepad-switch-128x-zl-pressed", "gamepad-switch-128x-zl-selected",
	"gamepad-switch-128x-zr-disabled", "gamepad-switch-128x-zr-pressed", "gamepad-switch-128x-zr-selected",
	"gamepad-symbols-plus", "gamepad-xbox1-buttona-disabled", "gamepad-xbox1-buttona-down",
	"gamepad-xbox1-buttona-focus", "gamepad-xbox1-buttonb-disabled", "gamepad-xbox1-buttonb-down",
	"gamepad-xbox1-buttonb-focus", "gamepad-xbox1-buttonx-disabled", "gamepad-xbox1-buttonx-down",
	"gamepad-xbox1-buttonx-focus", "gamepad-xbox1-buttony-disabled", "gamepad-xbox1-buttony-down",
	"gamepad-xbox1-buttony-focus", "gamepad-xbox1-dpadall-disabled", "gamepad-xbox1-dpadall-down",
	"gamepad-xbox1-dpadall-focus", "gamepad-xbox1-dpaddown-disabled", "gamepad-xbox1-dpaddown-down",
	"gamepad-xbox1-dpaddown-focus", "gamepad-xbox1-dpadleft-disabled", "gamepad-xbox1-dpadleft-down",
	"gamepad-xbox1-dpadleft-focus", "gamepad-xbox1-dpadleftright-disabled",
	"gamepad-xbox1-dpadleftright-down", "gamepad-xbox1-dpadleftright-focus",
	"gamepad-xbox1-dpadright-disabled", "gamepad-xbox1-dpadright-down", "gamepad-xbox1-dpadright-focus",
	"gamepad-xbox1-dpadup-disabled", "gamepad-xbox1-dpadup-down", "gamepad-xbox1-dpadup-focus",
	"gamepad-xbox1-dpadupdown-disabled", "gamepad-xbox1-dpadupdown-down", "gamepad-xbox1-dpadupdown-focus",
	"gamepad-xbox1-menu-disabled", "gamepad-xbox1-menu-down", "gamepad-xbox1-menu-focus",
	"gamepad-xbox1-stick-l-disabled", "gamepad-xbox1-stick-l-down", "gamepad-xbox1-stick-l-focus",
	"gamepad-xbox1-stick-l-normal", "gamepad-xbox1-stick-l3-disabled", "gamepad-xbox1-stick-l3-down",
	"gamepad-xbox1-stick-l3-focus", "gamepad-xbox1-stick-r-disabled", "gamepad-xbox1-stick-r-down",
	"gamepad-xbox1-stick-r-focus", "gamepad-xbox1-stick-r3-disabled", "gamepad-xbox1-stick-r3-down",
	"gamepad-xbox1-stick-r3-focus", "gamepad-xbox1-trigger-lb-disabled", "gamepad-xbox1-trigger-lb-down",
	"gamepad-xbox1-trigger-lb-focus", "gamepad-xbox1-trigger-lt-disabled", "gamepad-xbox1-trigger-lt-down",
	"gamepad-xbox1-trigger-lt-focus", "gamepad-xbox1-trigger-rb-disabled", "gamepad-xbox1-trigger-rb-down",
	"gamepad-xbox1-trigger-rb-focus", "gamepad-xbox1-trigger-rt-disabled", "gamepad-xbox1-trigger-rt-down",
	"gamepad-xbox1-trigger-rt-focus", "gamepad-xbox1-view-disabled", "gamepad-xbox1-view-down",
	"gamepad-xbox1-view-focus", "CircleMask", "SquareMask", "UI-HUD-ActionBar-IconFrame-Border",
	"UI-HUD-ActionBar-IconFrame-Flash", "UI-HUD-ActionBar-IconFrame-Mask",
	"UI-HUD-ActionBar-Proc-Start-Flipbook", "UI-HUD-ActionBar-Proc-Loop-Flipbook",
	"gamepad-actionbar-circleslot-aoetarget", "gamepad-actionbar-circleslot-aoetarget-mask",
	"gamepad-actionbar-circleslot-castend-mask", "gamepad-actionbar-circleslot-iconframe-border",
	"gamepad-actionbar-circleslot-interrupt", "gamepad-actionbar-circleslot-interrupt-mask",
	"gamepad-actionbar-circleslot-casting", "gamepad-actionbar-circleslot-channel",
	"gamepad-actionbar-squareslot-aoetarget", "gamepad-actionbar-squareslot-aoetarget-mask",
	"gamepad-actionbar-squareslot-castend-mask", "gamepad-actionbar-squareslot-interrupt",
	"gamepad-actionbar-squareslot-interrupt_mask", "gamepad-actionbar-squareslot-casting",
	"gamepad-actionbar-squareslot-channel", "gamepad-actionbar-interrupt-overlayglow",
	"gamepad-actionbar-targeting-overlayglow", "gamepad-hud-actionbar-cast-fill",
	"gamepad-hud-actionbar-channel-fill", "gamepad-hud-actionbar-casting-complete-glow",
	"gamepad-press&hold-loadbar-bg", "gamepad-press&hold-loadbar-glw-bg", "gamepad-press&hold-spinnertip",
	"gamepad-uiframediamondmetal-focus-small", "common-dropdown-icon-radialtick-yellow",
	-- (Minimap Settings by the minimap, UI/MinimapMenu.lua: the game's menu tick box and tick, and the
	-- pictures its tracking menu puts beside Find Fish, Minerals, Herbs and Track Pets)
	"common-dropdown-ticksquare", "common-dropdown-icon-checkmark-yellow", "gamepad-mapquestlog-cursor-diamond-gold",
	"Professions_Tracking_Fish", "Professions_Tracking_Ore", "Professions_Tracking_Herb", "WildBattlePetCapturable",
	"gamepad-hud-actionbar-channel-complete-glow",
}

-- Game functions FamiliarPad counts on, by where it uses them.
local FUNCTIONS = {
	{ "Edit Mode saving", "C_EditMode.SaveLayouts" }, { "Edit Mode layouts", "C_EditMode.GetLayouts" },
	{ "Nameplate boxes", "C_CVar.SetCVarBitfield" }, { "Quest marks", "C_TooltipInfo.GetUnit" },
	{ "Quest objectives", "C_QuestLog.GetQuestObjectives" }, { "Bag sort", "C_Container.SortBags" },
	{ "Bag items", "C_Container.GetContainerItemInfo" }, { "Vendor items", "C_MerchantFrame.GetItemInfo" },
	{ "Compare tooltip", "GameTooltip_ShowCompareItem" }, { "Speed check", "C_AddOnProfiler.GetAddOnMetric" },
	{ "Invite", "C_PartyInfo.InviteUnit" }, { "Crossbar slots", "GamepadActionBarBindingUtil" },
	{ "Mount", "C_MountJournal.SummonByID" }, { "Controller state", "C_GamePad.GetDeviceMappedState" },
	{ "Game's cast bar", "PlayerCastingBarFrame" }, { "Target cast bar", "TargetFrameSpellBar" },
	{ "Cast info", "UnitCastingInfo" }, { "Latency", "GetNetStats" },
	{ "Rumble", "C_GamePad.SetVibration" },
	{ "Game Menu", "GameMenuFrame.buttonPool" },
}

-- Things to try with the pad, and what should happen. (The report is a text to copy, so
-- ns.KeyNames writes each button token as its name on the pad in use.)
ns.CHECK_STEPS = {
	"Bags: press the game's bag button. The game's bag opens in FamiliarPad's frame, with the free slots counted on top and the bar's slot art. Point at a green item: the pointer glows green.",
	"Bags at a vendor: talk to one. The vendor's window and the bag are the game's; {lt} / {rt} move between them and {left} sells the item the pointer is on.",
	"Edit Mode: /fpad edit. Pick up a piece with {bottom}; {lstick} moves the box, not your character.",
	"Interact: walk to an NPC out of a fight and press {left}: you talk to it.",
	"Interact's Attack line: Targeting › Interact, pick Target is an enemy, {bottom} Change, choose a spell. Target a living enemy and press {left}: the spell casts and you start attacking. In a fight with nothing targeted and an enemy in front of you, one press of {left} targets it, starts your attack and casts the spell. Stand at a corpse or a chest and press {left}: it is looted or opened and nothing is cast; hold {left}: Loot All.",
	"Soft interact distance: clear your target and walk slowly toward a corpse, typing /fpad check every few steps: note how far away the Soft interact line first names it.",
	"Spellbook: open it, pick a spell, {bottom}, Bind. FamiliarPad's bar lights up; hold {lt} and press {bottom}: the spell lands on {lt} + {bottom}.",
	"Ring: put a ring on a button (Rings page), hold it, point {rstick}, let go: the slice is cast.",
	"Chat: Chat Keyboard (Special actions), type hi, {menu}: it shows in Say. Then /dance with {menu}: you dance.",
	"Quest marks: near an enemy your quest needs, its nameplate shows a skull or bag with the count.",
	"Game Menu: press {menu}, choose Game Menu. FamiliarPad is under Options; pick it with {bottom}: the Game Menu closes and FamiliarPad opens. Do it once with the mouse too.",
	"Quick Bind: Keybindings, {top}. The window closes and the bar lights up; {lstick} doesn't move your character. Hold {lt}, press {left}: that slot is empty and marked, its spell in hand. Hold {lt}, press {bottom}: the spell is there, and what was there is in hand; {right} puts it where the first came from. Hold {lt}, press {down}, then {top}: a list opens over the bar, pointing at that button; choose a spell: it is on the button and Quick Bind is still open. {menu} leaves; start a fight with it open and it closes.",
	"Keybindings › All Actions: {dleft} from the left edge onto the tabs, {up} / {down} through them, {dright} back. {bottom} on a spell under Not on a Button: the window closes, the bar is lit, the banner names the spell. Hold {lt}, press {right}: the page is back and the spell shows {lt} + {right}. {left} on it: Not on a button.",
	"Bar: hold {lt}, then {rt}: FamiliarPad's bar changes set like the game's. The game's own bar stays hidden.",
	"Ground Spells (a warlock, mage, druid or hunter): Targeting › Ground Spells, Ground Spells At Your Target. Target an enemy and press Rain of Fire (or Blizzard) once: it starts on the enemy. Clear the target and press: it drops at the crosshair; say where that was (the middle of the screen, or the game's pointer). With No Target on Do Not Cast: nothing. At the Crosshair: one press drops it there. Press Twice: two presses, as the game does.",
	"Double Tap, first with both switches Off: hold {lt} and press {bottom}, then {rt} and {bottom}, then both: the game's own sets, as before. Keybindings › Config, Double Tap {lt} On, then /fpad check again. Hold {lt}: the bar changes to the {lt} set as before, and {bottom} casts its action; hold {rt}, then both: the same. If your controller has {lt} as Shift (Your Controller), Shift-click something with {lt} held: does it still act as Shift?",
	"Healer {dpad} (a healer, in a party): first, with it Off, put a heal on a button and target an enemy. Targeting › Healer {dpad} On, /fpad check again (the Healer line). Press {down}: the first member is picked, a green edge shows on their party frame, their name shows above {dpad} on the bar, and the enemy is still your target. Cast the heal: it lands on the pick, and the enemy stays targeted. Cast a harmful spell: it goes to the enemy.",
	"Healer {dpad} in a fight: move the pick with {up} / {down} and heal again; the edge follows. Put Healer {dpad} (Special actions, Party and Combat) on a button and switch it off and on in the fight. Target a friend: heals go to them and the bar names them (Target); {up}: the pick takes over and the friend is let go. Leave the party: {dpad} does its own binds again.",
	"Double Tap {lt} {lt}: in Quick Bind, tap {lt}, then hold it: the box says Set: {lt} {lt} + Button; press {bottom}, choose a spell. Leave. Tap {lt}, then hold it: the left bar shows the {lt} {lt} set with {lt} twice under it; {bottom} casts that spell, and an empty slot does nothing. Let go: the bar is back. Hold {lt}, press {bottom} (its own set), let go and press {lt} again at once: its own set, never {lt} {lt}. Say whether Fast is too quick or too slow for you; try Normal and Slow.",
	"Interact Prompt: Targeting › Interact, Interact Prompt On, Button {left}; put a spell on {left} in Keybindings. Walk to an NPC: the prompt fades in over your bar with its name and the bar's slot doesn't change; {left} talks to it. At a vendor, a trainer and a quest giver: is the badge at the right end their bag, book and quest mark? Walk away: the prompt fades out and {left} casts the spell. Do the same at a mailbox and at ore: does a name show? Target a living enemy at the NPC: no prompt. In a fight with nothing targeted, stand at a corpse: Loot shows and {left} loots. Type /fpad check beside ore or a chest in a fight and say what the Interact Prompt line says.",
	"Forms and stances (a druid or warrior, Targeting On): a druid's {lt} + {lb}, a warrior's {rt} + {rb}: the class ring (Forms, Stances) opens, the form you are in glowing; pick one: you shift. Interface › Bar, Stance Bar Override = Page 1 Left Bar; take a form: the {lt} set shows its bar and {lt} + a face button uses it. /fpad check in the form: say what the Forms line says. Then Next Action Bar to page 2: what does FamiliarPad's bar show, and what does a press cast?",
	"Start Attack: Quick Bind with a harmful spell in hand, {menu}, Start Attack: On; put it on a button. Target an enemy and press it: the spell casts and your attack starts (the diary says auto attack on; with a wand after an instant spell, wand or Auto Shot on). Off again: only the spell.",
	"Bank and mail: at a banker, point at an item in your bags: the hint says To Bank on {left}; press it, the item is in the bank. On an item in the bank: To Bags. At a mailbox's Send Mail: Attach. A soulbound item at the mail: the game's {left}.",
	"Quest Item (Kodo Roundup, the Kodo Kombobulator in your bags): target an Aged Kodo, stand next to it and type /fpad check; then step back about 30 yards and type it again. Say what the Quest Item lines say.",
	"Clean Up: in the bag, hold {top} on an item: a ring fills over the item, then the game's Clean Up Bags. A tap of {top} is still the Item Menu.",
	"Objectives: track quests in two zones and stand in one of them. Under Quests, that zone's come first and the heading names the zone and how many (Desolace · 3 Quests); the other zone's quests are faded. View Objectives ({lb} + {rb}, then {up}): {dpad} steps through the quests and {bottom} / {left} / {top} do as before. Type /fpad check and say what the Objectives lines say, then travel to the other zone: the order and the heading follow.",
	"Bar cost: on a target dummy, fight for 30 s and type /fpad perf. Then /fpad bar test (a bar of 96 buttons in 16 groups shows), fight 30 s more and /fpad perf again; /fpad bar test once more puts your bar back. Say both Recent average lines, and whether the fight felt any different.",
	"Bar art: /fpad check, and say what the Bar art line says (each picture of the art gallery the game has, or not).",
	"Experience Bar: /reload. FamiliarPad's experience and reputation bars sit under its bar and the game's own are not seen; the words match the Character window. Kill a creature: the fill slides and +N XP shows for 2 s. Press {view}: full numbers. /fpad check: the Experience Bar lines say the art is there and the game's bars are at alpha 0.",
}

local function Find(path)
	local value = _G
	for part in path:gmatch("[^%.]+") do
		if type(value) ~= "table" then
			return nil
		end
		value = value[part]
	end
	return value
end

-- What the secure code gets: run a snippet and see what it can call.
local probe
local function Restricted()
	if InCombatLockdown() then
		return nil
	end
	probe = probe or CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
	probe:SetAttribute("seen", nil)
	-- (The game refuses a snippet with the word "function" anywhere in it, even in a string:
	-- The author's check failed on it, 8 Dec. So: "not nil".)
	probe:Execute([[
		local seen = ""
		if GetGamePadState ~= nil then seen = seen .. "GetGamePadState " end
		if PlayerInCombat ~= nil then seen = seen .. "PlayerInCombat " end
		if SecureCmdOptionParse ~= nil then
			seen = seen .. "SecureCmdOptionParse "
			if SecureCmdOptionParse("[@player,exists] yes; no") == "yes" then seen = seen .. "@unit " end
		end
		self:SetAttribute("seen", seen)
	]])
	return probe:GetAttribute("seen") or ""
end

-- The automatic part: a list of { ok = true/false/nil (just facts), text }.
local showProbe -- (two empty frames: see "A parent's Show and Hide" below)
function ns.CheckGame()
	local lines = {}
	local function Add(ok, text, ...)
		table.insert(lines, { ok = ok, text = text:format(...) })
	end
	-- (Each part by itself: one that fails in the game says so on its own line, and the rest
	-- still shows. The author, 8 Dec: the check showed nothing at all.)
	local function Try(what, fn)
		local ok, problem = pcall(fn)
		if not ok then
			Add(false, "%s: could not be checked (%s)", what, tostring(problem))
		end
	end
	-- (FamiliarPad's own errors are kept out of the game's error window: Core/Init.lua ns.ReportError.)
	Try("errors", function()
		local trouble = ns.Trouble()
		Add(trouble.errors == 0, "FamiliarPad's Lua errors since login or /reload: %d", trouble.errors)
		if trouble.last then
			Add(nil, "The last one: %s", trouble.last)
		end
	end)
	Try("the game and the controller", function()
		local version, build, _, interface = GetBuildInfo()
		Add(nil, "Game %s (%s), interface %s, FamiliarPad %s", tostring(version), tostring(build), tostring(interface), ns.Version())
		Add(PadOn(), "The game's Gamepad mode: %s", PadOn() and "on, FamiliarPad is on" or "off, so FamiliarPad is off (no bar, no buttons taken)")
		local padOn = C_GamePad and C_GamePad.IsEnabled and C_GamePad.IsEnabled()
		Add(padOn == true, "The game's Gamepad setting is %s", padOn and "on" or "off (FamiliarPad needs it on)")
		local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
		if state then
			Add(nil, "Controller: %s buttons, %s sticks, %s axes", tostring(state.buttonCount or (state.buttons and #state.buttons)),
				tostring(state.stickCount), tostring(state.axisCount))
		end
		Add(nil, "Controller type: %s", tostring(ns.DeviceType and ns.DeviceType() or "?"))
	end)

	-- (Ping: where the game's ping key is, so a hold opens its wheel, and where it is one press of
	-- /ping with no wheel. The author, 12 Dec: "holding Ping doesn't open the ping wheel".)
	Try("Ping", function()
		local said = false
		for _, entry in ipairs(ns.SPOTS) do
			if ns.StraightBound and ns.StraightBound(entry.spot) == "TOGGLEPINGLISTENER" then
				Add(true, "Ping: {%s} is the game's ping key (a hold opens the ping wheel)", entry.spot)
				said = true
			end
		end
		for _, layer in ipairs({ "LB", "RB" }) do
			local way = ns.PingWays and ns.PingWays()[layer]
			if way then
				Add(not way:find("no wheel", 1, true), "Ping: %s", way)
				said = true
			end
		end
		if not said then
			Add(nil, "Ping: on no button of FamiliarPad's (the game's own {r3} pings, a hold its wheel)")
		end
	end)

	Try("secure snippets", function()
		local seen = Restricted()
		if seen then
			Add(seen:find("GetGamePadState") ~= nil and seen:find("PlayerInCombat") ~= nil and seen:find("@unit") ~= nil,
				"Secure snippets can call: %s", seen == "" and "none of GetGamePadState, PlayerInCombat, SecureCmdOptionParse" or seen)
		else
			Add(nil, "Secure snippets: not checked (in a fight)")
		end
	end)

	Try("soft interact", function()
		-- FamiliarPad's Interact asks the game's macro conditions about soft interact in a fight, and
		-- the game's own questions out of one (Core/Interact.lua): both answers, to compare.
		if SecureCmdOptionParse then
			local under = UnitExists("softinteract") and (ns.Ask("UnitName", "softinteract") or "something") or "nothing"
			local says = SecureCmdOptionParse("[@softinteract,exists] yes; no")
			Add(nil, "Soft interact: %s (the macro check [@softinteract,exists] says %s)", under, tostring(says))
			-- (Interact Prompt: whether the game names an object for an add-on, and whether Lua can
			-- read the object in front of you in a fight. Both unseen until this line is read.)
			if ns.PromptNow then
				local object = UnitIsGameObject and UnitIsGameObject("softinteract")
				local inReach = UnitIsInInteractRange and UnitIsInInteractRange("softinteract")
				local now = ns.PromptOn() and ns.PromptNow()
				Add(nil, "Interact Prompt: %s; soft interact is %s, name %s, in reach %s%s", ns.PromptOn() and "On" or "Off",
					object and "an object" or (UnitExists("softinteract") and "a unit" or "nothing"),
					tostring((ns.Ask("UnitName", "softinteract"))), tostring(inReach),
					now and (" · the prompt says " .. now.label .. (now.name and (": " .. now.name) or "")) or " · no prompt now")
				if ns.UI.PromptPlate and ns.UI.PromptPlate.State then
					Add(nil, "Other plates: %s", ns.UI.PromptPlate.State())
				end
				if ns.PromptOn() and ns.UI.InteractPrompt and ns.UI.InteractPrompt.Why then
					Add(nil, "Interact Prompt plate: %s", ns.UI.InteractPrompt.Why())
				end
				-- (The badge: whether the game gave the thing's own picture, or the cog.)
				if now and ns.UI.InteractPrompt and ns.UI.InteractPrompt.badgeFrom then
					local from = ns.UI.InteractPrompt.badgeFrom
					Add(nil, "Interact Prompt badge: %s", from == "game" and "the game gave its picture"
						or from == "cog" and "the game gave no picture, so the cog" or from)
				end
			end
			if ns.GameInteractLine then
				Add(nil, "Interact: the game's list is on its line \"%s\" now; FamiliarPad's next press: %s", ns.GameInteractLine(),
					ns.InteractActive() and ns.InteractNext() or "the game's own (Attack unchanged)")
			end
		end
	end)

	Try("the game's bag", function()
		-- FamiliarPad's look on the game's own bag (UI/GameBags.lua) needs these parts of it, as
		-- containerframe.lua names them at 1.60.1.71346. Each one missing keeps that part plain.
		local bag = ns.Game.Bags()
		local parts = {}
		for _, key in ipairs({ "NineSlice", "Bg", "TitleContainer", "CountContainer", "gamepadFooter" }) do
			table.insert(parts, key .. " " .. ((bag and bag[key]) and "yes" or "no"))
		end
		Add(bag ~= nil and rawget(_G, "UpdateContainerFrameAnchors") ~= nil,
			"The game's bag: %s; %s; its placing (UpdateContainerFrameAnchors) %s; FamiliarPad's Look %s",
			bag and ns.Game.BAGS_NAME or "missing", table.concat(parts, ", "),
			rawget(_G, "UpdateContainerFrameAnchors") and "yes" or "no", ns.db.bags.look ~= false and "On" or "Off")
		-- (Item cooldowns in the bag are the game's own drawing: what it says for each one running.)
		local lines = ns.UI.GameBags and ns.UI.GameBags.CooldownLines and ns.UI.GameBags.CooldownLines() or {}
		Add(nil, "Bag cooldowns: %s", #lines > 0 and table.concat(lines, " | ") or "none running in the open bag (open the bag first)")
	end)

	Try("game functions", function()
		local missing = {}
		for _, entry in ipairs(FUNCTIONS) do
			if Find(entry[2]) == nil then
				table.insert(missing, entry[1] .. " (" .. entry[2] .. ")")
			end
		end
		Add(#missing == 0, "Game functions: %d of %d there%s", #FUNCTIONS - #missing, #FUNCTIONS,
			#missing > 0 and (", missing: " .. table.concat(missing, ", ")) or "")
		-- (The game's controller code FamiliarPad reads, one line each in Game/CONTRACT.lua.)
		local rows, wrong = ns.Game.CheckContract(), {}
		for _, row in ipairs(rows) do
			if not row.ok then
				table.insert(wrong, ("%s (%s, found %s)"):format(row.path, row.kind, row.found))
			end
		end
		Add(#wrong == 0, "The game's controller code: %d of %d as expected%s", #rows - #wrong, #rows,
			#wrong > 0 and (", not: " .. table.concat(wrong, ", ")) or "")
		local frame = CreateFrame("Frame")
		Add(frame.EnableGamePadStick ~= nil and frame.SetPropagateKeyboardInput ~= nil,
			"Frames take the stick (EnableGamePadStick) and can pass a press on (SetPropagateKeyboardInput)")
		-- (The layer, Core/Layer.lua, counts on it: its Hide and Show reach every shown frame under it. The
		-- twin says so, parent first (ForeverTwin tests/test_engine.lua), UNSEEN in the game until this line
		-- shows in the author's file: the counts, and the order each ran in. Two empty frames of its own,
		-- nothing drawn.)
		showProbe = showProbe or { parent = CreateFrame("Frame") }
		local probe = showProbe
		probe.child = probe.child or CreateFrame("Frame", nil, probe.parent)
		local order = {}
		for name, frame in pairs({ parent = probe.parent, child = probe.child }) do
			frame:SetScript("OnShow", function() table.insert(order, name .. " OnShow") end)
			frame:SetScript("OnHide", function() table.insert(order, name .. " OnHide") end)
		end
		probe.parent:Show()
		probe.child:Show()
		order = {}
		probe.parent:Hide()
		probe.parent:Show()
		for _, frame in pairs({ probe.parent, probe.child }) do
			frame:SetScript("OnShow", nil)
			frame:SetScript("OnHide", nil)
		end
		probe.parent:Hide()
		-- (The game settings FamiliarPad holds, Core/Ledger.lua, with where the game keeps each: GetCVarInfo.)
		local held = ns.HeldLines and ns.HeldLines() or {}
		Add(nil, "Held game settings: %s", #held > 0 and table.concat(held, "; ") or "none")
		local said = table.concat(order, ", ")
		Add(said == "parent OnHide, child OnHide, parent OnShow, child OnShow" or nil,
			"A parent's Show and Hide run the children's OnShow and OnHide: %s", said ~= "" and said or "none ran")
	end)

	Try("game pictures", function()
		local noAtlas = {}
		if C_Texture and C_Texture.GetAtlasInfo then
			for _, atlas in ipairs(ns.GAME_ATLASES) do
				if not C_Texture.GetAtlasInfo(atlas) then
					table.insert(noAtlas, atlas)
				end
			end
			Add(#noAtlas == 0, "Game pictures: %d of %d there%s", #ns.GAME_ATLASES - #noAtlas, #ns.GAME_ATLASES,
				#noAtlas > 0 and (", missing: " .. table.concat(noAtlas, ", ")) or "")
		end
		-- (The look pass: a part whose picture is missing keeps the plain look, never a white box.)
		if ns.UI and ns.UI.MissingArt then
			local missing = ns.UI.MissingArt()
			Add(#missing == 0, "Look pictures: %d of %d there%s", #ns.UI.LOOK_ATLASES - #missing, #ns.UI.LOOK_ATLASES,
				#missing > 0 and (", plain look for: " .. table.concat(missing, ", ")) or "")
		end
	end)

	-- (Ground Spells, Core/Ground.lua: the setting, and each button that drops one in one press,
	-- with the press it makes, to compare with what the game does.)
	Try("ground spells", function()
		local mode = ns.GroundMode and ns.GroundMode()
		if not mode then
			return
		end
		local found = {}
		for _, entry in ipairs(ns.SPOTS) do
			for _, layer in ipairs(ns.BIND_LAYERS) do
				local action = ns.CombatAction(layer, entry.spot)
				local text = ns.GroundMacro(action, mode == "twice" and "target" or mode)
				if text then
					table.insert(found, ("%s: %s"):format(ns.BindName(layer, entry.spot), (text:gsub("\n", " | "))))
				end
			end
		end
		local label = ns.GroundLabel(ns.GROUND_MODES, mode)
			.. (mode == "target" and (", With No Target " .. ns.GroundLabel(ns.GROUND_NO_TARGET, ns.GroundNoTarget())) or "")
		Add(nil, "Ground Spells: %s; %d button%s with one%s", label, #found, #found == 1 and "" or "s",
			#found > 0 and ((mode == "twice" and " (the press it would make): " or ": ") .. table.concat(found, "; ")) or "")
	end)

	-- (Double Tap, Core/DoubleTap.lua: the switches, what the triggers' keys are bound to, the pad's
	-- index for each trigger as the press snippet reads it, LT as Shift, and the last tap seen.)
	Try("double tap", function()
		if not ns.DoubleTapOn then
			return
		end
		local header = ns.pressHeader
		local function Key(key)
			-- (checkOverride: FamiliarPad's override bindings count.)
			local action = GetBindingAction and GetBindingAction(key, true)
			return action and action ~= "" and action or "game's"
		end
		local function Last(which)
			local button = ns.DoubleTapButton(which)
			return button and button:GetAttribute("padline-last") or "none"
		end
		Add(nil, "Double Tap: %s %s, %s %s, Speed %s; %s: %s, %s: %s; pad index %s %s, %s %s; %s as Shift: %s; last %s: %s, last %s: %s; set held: %s",
			ns.KeyNames("{lt}"), ns.DoubleTapOn("LT") and "On" or "Off", ns.KeyNames("{rt}"), ns.DoubleTapOn("RT") and "On" or "Off",
			ns.DoubleTapSpeed(), ns.KeyNames("{lt}"), Key("PADLTRIGGER"), ns.KeyNames("{rt}"), Key("PADRTRIGGER"),
			ns.KeyNames("{lt}"), tostring(header and header:GetAttribute("lt")), ns.KeyNames("{rt}"), tostring(header and header:GetAttribute("rt")),
			ns.KeyNames("{lt}"), tostring(GetCVar and GetCVar("GamePadEmulateShift")),
			ns.KeyNames("{lt}"), Last("LT"), ns.KeyNames("{rt}"), Last("RT"),
			ns.DoubleTapHeld() and ns.LAYER_NAME[ns.DoubleTapHeld()] or "none")
	end)

	-- (Healer {dpad}, Core/Healer.lua: the switch, the party as the snippet sees it, the pick and who
	-- the next heal goes to, the buttons carrying a heal's mark, and whether a party frame was found.)
	Try("healer", function()
		if not ns.HealerOn then
			return
		end
		local header = ns.pressHeader
		local marked = 0
		for _, entry in ipairs(ns.SPOTS) do
			local button = _G["FamiliarPadButton" .. ns.SPOT[entry.spot].index]
			for _, prefix in pairs(ns.LAYER_ATTRIBUTE) do
				for _, mode in ipairs({ "combat-", "idle-", "hold-" }) do
					if button and button:GetAttribute(prefix .. mode .. "help") then
						marked = marked + 1
					end
				end
			end
		end
		local group = IsInRaid and IsInRaid() and "raid" or IsInGroup and IsInGroup() and "party" or "alone"
		Add(nil, "Healer %s: %s%s, Target Who You Pick %s; %s; pick %s, heals go to %s; %d helpful spell%s marked; party frame %s; special action: %s",
			ns.KeyNames("{dpad}"), ns.HealerOn() and "On" or "Off", header:GetAttribute("heal") and "" or " (header off)",
			ns.HealerTargetPick() and "On" or "Off", group, tostring(header:GetAttribute("healpick") or "you"),
			tostring(ns.HealerWho() or "nobody (off or not in a party)"), marked, marked == 1 and "" or "s",
			ns.UI.HealerEdge and (ns.UI.HealerEdge.Found() and "found" or "not found") or "?",
			ns.KeyNames(ns.WhereBound({ kind = "special", name = "HEALER" })))
	end)

	-- (The Main Menu ring: each spot's game button, there or missing, Core/MainMenu.lua. View Buffs
	-- presses the game's Shortcuts button; Game Menu gives Cross the game's key for a few seconds.)
	Try("main menu", function()
		local MainMenu = ns.MainMenu
		local there, absent, total = {}, {}, 0
		for page = 1, #MainMenu.PAGE_KEYS do
			for _, key in ipairs(MainMenu.PAGE_KEYS[page]) do
				local target = MainMenu.Target(MainMenu.ENTRIES[key])
				if target then
					total = total + 1
					table.insert(_G[target] and there or absent, MainMenu.Label(MainMenu.ENTRIES[key]) .. " (" .. target .. ")")
				end
			end
		end
		Add(#absent == 0, "The Main Menu ring: %d of %d game buttons there%s", #there, total,
			#absent > 0 and (", missing: " .. table.concat(absent, ", ")) or "")
		local buffs = _G[MainMenu.BUFFS_BUTTON]
		Add(nil, "The Main Menu ring: View Buffs's button %s; Game Menu opens with {bottom} after it is picked",
			buffs and ("there, " .. (buffs.IsEnabled and buffs:IsEnabled() and "on" or "off for now")) or "missing")
		-- ({menu} Goes Back First: the switch, what Start is bound to now, and why.)
		local action = GetBindingAction and GetBindingAction("PADFORWARD", true) or "?"
		local why = MainMenu.BackFirst() and (ns.startWhy and ("the game's Escape: " .. ns.startWhy .. " is open")
			or "FamiliarPad's button: the game's Back with a target, else the Main Menu") or "FamiliarPad's Main Menu"
		Add(nil, "{menu} Goes Back First: %s; Start runs %s (%s)",
			MainMenu.BackFirst() and "On" or "Off", action ~= "" and action or "nothing", why)
		-- (The game's controller cursor, which its Escape order turns on and off by itself.)
		local cursor = {}
		for _, name in ipairs({ "GamePadCursorAutoEnable", "GamePadCursorAutoDisableSticks", "GamePadCursorAutoDisableJump" }) do
			local ok, value = pcall(GetCVar, name)
			table.insert(cursor, name:gsub("^GamePadCursor", "") .. "=" .. (ok and value ~= nil and tostring(value) or "none"))
		end
		local function Ask(fn, ...)
			if type(fn) ~= "function" then return "none" end
			local ok, answer = pcall(fn, ...)
			return ok and tostring(answer) or "error"
		end
		Add(nil, "The game's cursor: %s; on now %s; may turn on %s, off %s", table.concat(cursor, " "),
			Ask(IsGamePadCursorControlEnabled), Ask(CanAutoSetGamePadCursorControl, true), Ask(CanAutoSetGamePadCursorControl, false))
	end)

	Try("nameplate settings", function()
		local settings, absent = {}, {}
		local seenSetting = {}
		for _, entry in ipairs(ns.NAMEPLATE_START) do
			if not seenSetting[entry[1]] then
				seenSetting[entry[1]] = true
				table.insert(settings, entry[1])
			end
		end
		for _, name in ipairs({ "nameplateStyle", "nameplateShowOffscreen" }) do
			table.insert(settings, name)
		end
		local defaults = {}
		for _, name in ipairs(settings) do
			if ns.NameplateSettingExists(name) then
				local default = C_CVar and C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(name)
				table.insert(defaults, name:gsub("^nameplate", "") .. "=" .. tostring(default))
			else
				table.insert(absent, name)
			end
		end
		Add(#absent == 0, "Nameplate settings: %d of %d there%s", #settings - #absent, #settings,
			#absent > 0 and (", missing: " .. table.concat(absent, ", ")) or "")
		Add(nil, "Nameplate defaults: %s", table.concat(defaults, " "))
	end)

	Try("targeting distance", function()
		-- (Held list item 13: the game's targetNearestDistance, which Targeting Distance sets.)
		local ok, value = pcall(GetCVar, "targetNearestDistance")
		local default = ns.TargetDistanceDefault and ns.TargetDistanceDefault()
		-- (Plain information, not a NO: the row is parked while the game has no such setting.)
		Add(nil, "Targeting Distance: the game's targetNearestDistance %s (default %s)%s",
			ok and value ~= nil and tostring(value) or "missing", tostring(default),
			default == nil and "; the row stays hidden, as WoW Forever has no such setting" or "")
		-- (Forever has no targetNearestDistance (the author's check, 11 Dec 4:49 PM). Other settings that
		-- could hold a targeting reach, none in the game's Options files: which exist, and their values.)
		local found = {}
		for _, name in ipairs({ "SoftTargetEnemyRange", "SoftTargetFriendRange", "SoftTargetInteractRange",
			"SoftTargetMatchLocked", "TargetNearestDistanceRadius", "targetNearestUseNew", "TargetPriorityAllowAnyOnScreen" }) do
			local has, now = pcall(GetCVar, name)
			if has and now ~= nil then
				table.insert(found, name .. " " .. tostring(now))
			end
		end
		Add(true, "Targeting reach settings the game has: %s", #found > 0 and table.concat(found, ", ") or "none")
	end)

	Try("the target tooltip", function()
		-- (The game's own soft-target tooltip, which Gamepad mode turns off for enemies and friends,
		-- and whether this client has the time Show For's first choice copies.)
		local parts = {}
		for _, name in ipairs({ "SoftTargetTooltipEnemy", "SoftTargetTooltipFriend", "SoftTargetTooltipInteract", "SoftTargetTooltipDurationMs" }) do
			local ok, value = pcall(GetCVar, name)
			table.insert(parts, name:gsub("^SoftTargetTooltip", "") .. "=" .. (ok and value ~= nil and tostring(value) or "none"))
		end
		local tip = ns.UI and ns.UI.TargetTooltip
		Add(nil, "Target Tooltip: %s, Show For %s; the game's SoftTargetTooltip %s", tip and tip.On() and "On" or "Off",
			tip and tostring(tip.ShowFor()) or "?", table.concat(parts, " "))
	end)

	Try("progress bars", function()
		-- (UI/ProgressBars.lua: the art found, the game's two bar holders' alpha and whether they are held.)
		for _, line in ipairs(ns.UI.ProgressBars.CheckLines()) do
			Add(nil, "%s", line)
		end
	end)
	Try("hide chat", function()
		-- (Core/ChatHide: chat hidden or not, what it wants, what holds a hide, the game's window list.)
		Add(nil, "%s", ns.ChatHide.CheckLine())
	end)
	Try("immersion", function()
		-- (Core/Immersion.lua: each part, faded or not; each other add-on found; whether the game's
		-- issecurevariable answers, which is how an add-on's window is found.)
		for _, line in ipairs(ns.Immersion.CheckLines()) do
			Add(nil, "%s", line)
		end
	end)

	Try("quest items", function()
		-- (Quest Item Prompt step 1, a probe: what the game answers about each quest item in the
		-- bags against the target and the soft targets. Core/QuestItems.lua.)
		for _, line in ipairs(ns.QuestItemCheck()) do
			Add(nil, "%s", line)
		end
	end)

	Try("objectives", function()
		-- (Core/ZoneQuests.lua, UI/GameTracker.lua: the zone, each tracked quest and why it counts as this
		-- zone's or not, and what FamiliarPad draws on the game's tracker.)
		for _, line in ipairs(ns.ZoneQuests.CheckLines()) do
			Add(nil, "%s", line)
		end
		for _, line in ipairs(ns.UI.GameTracker.CheckLines()) do
			Add(nil, "%s", line)
		end
	end)

	Try("start attack", function()
		-- (Core/StartAttack.lua: the spells with Start Attack On, this character.)
		local names = {}
		for name, on in pairs(ns.char and ns.char.startAttack or {}) do
			if on then
				table.insert(names, name)
			end
		end
		table.sort(names)
		Add(nil, "Start Attack On: %s", #names > 0 and table.concat(names, ", ") or "none")
	end)

	Try("forms", function()
		-- (Spec "Forms and stances in v1": the game's form bar, its stance bar and the bar page.)
		local names, now = {}, GetShapeshiftForm and GetShapeshiftForm() or 0
		for index = 1, GetNumShapeshiftForms and GetNumShapeshiftForms() or 0 do
			local _, _, _, spell = GetShapeshiftFormInfo(index)
			local name = spell and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spell) or tostring(spell)
			table.insert(names, (index == now and "*" or "") .. tostring(name))
		end
		local bonus = C_ActionBar and C_ActionBar.HasBonusActionBar and C_ActionBar.HasBonusActionBar()
		local first = C_GamepadUI and C_GamepadUI.GetFirstGamepadActionBarStorageSlotIndexForActiveStance
		local slot = bonus and first and first() or nil
		local page = GetActionBarPage and GetActionBarPage() or "?"
		Add(nil, "Forms: %s (form now %s); stance bar %s%s; Stance Bar Override %s, Possess Bar Override %s; action bar page %s",
			#names > 0 and table.concat(names, ", ") or "none", tostring(now), bonus and "on" or "off",
			slot and (" from slot " .. slot) or "", tostring(GetCVar("GamepadStanceBarOverride")),
			tostring(GetCVar("GamepadPossessBarOverride")), tostring(page))
	end)

	Try("walk group frames", function()
		-- (Core/GroupWalk.lua: where the special action is, what the walk steps over, and the
		-- game's prompt under the party frames.)
		local layer, spot = ns.GroupWalkPlace()
		local hint = ns.GameL1HintState()
		local shown = ns.UI and ns.UI.WalkHint and ns.UI.WalkHint.Shown()
		Add(nil, "Walk Group Frames: %s; %s; its hint: %s; the game's {lb} hint: %s",
			spot and ("on " .. ns.LayerTitle(layer, spot) .. (select(3, ns.GroupWalkPlace()) and " (its own hold, on no button)" or ""))
				or "on no button",
			ns.pressHeader:GetAttribute("walkfirst") and (ns.GroupWalkFrames() > 0
				and (ns.GroupWalkFrames() .. " frames as shown") or "the group's order") or "nobody to walk",
			shown and ("shown, " .. tostring(ns.UI.WalkHint.Text())) or "not shown",
			(hint == "clear" and "clear" or hint or "not found") .. (ns.FamiliarPadHoldsL1() and " (FamiliarPad holds {lb})" or ""))
	end)

	-- (The bar layouts' art gallery, Core/BarLayouts.lua: each picture the game has under its name. None seen
	-- in the game yet; a picture the game lacks would draw as nothing.)
	Try("bar art", function()
		local info = C_Texture and C_Texture.GetAtlasInfo
		local have, lack = {}, {}
		for _, entry in ipairs(ns.BarLayouts and ns.BarLayouts.ART or {}) do
			-- (A frame of nine parts: every part there, the first one's size.)
			local first, missing
			for _, atlas in ipairs(ns.BarLayouts.ArtAtlases(entry)) do
				local found = info and info(atlas)
				first = first or found
				missing = missing or (not found and atlas) or nil
			end
			local found = not missing and first
			table.insert(found and have or lack, found and ("%s %dx%d"):format(entry.name, found.width or 0, found.height or 0)
				or (entry.name .. (missing and entry.nine and (" (" .. missing .. ")") or "")))
		end
		Add(#lack == 0, "Bar art: has %s%s", #have > 0 and table.concat(have, ", ") or "none",
			#lack > 0 and ("; lacks " .. table.concat(lack, ", ")) or "")
	end)

	-- (The press buttons' one writer, Core/Press.lua: a re-bind writes only what changed, so what it kept must be
	-- what the buttons hold. A name that doesn't is a button acting on something it shouldn't: listed.)
	Try("the buttons' attributes", function()
		if not ns.PressWriter then
			return
		end
		local checked, wrong = ns.PressWriter.Differences()
		Add(#wrong == 0, "Button attributes as written: %d of %d%s", checked - #wrong, checked,
			#wrong > 0 and (" (" .. table.concat(wrong, "; ", 1, math.min(3, #wrong)) .. ")") or "")
	end)

	-- (the author's run, 11 Dec 9:28 PM: "Blocked actions in the log: 0" with 22 FORBIDDEN lines in it. The
	-- game refuses an action as BLOCKED or FORBIDDEN, and names the add-on it blames: both count.)
	Try("the log", function()
		local count, blamed, names = 0, {}, {}
		-- (This session only, since the last login or /reload: the author's 11:40 PM check counted a
		-- reloaded-away session's 49.)
		for _, line in ipairs(ns.SessionLines(ns.db.debug.lines or {})) do
			-- (A folded line counts every time it happened, Core/Log.lua.)
			local times
			times, line = ns.LogCount(line)
			if line:find("BLOCKED", 1, true) or line:find("FORBIDDEN", 1, true) then
				count = count + times
				local who = line:match("%(([^()]+)%)%s*$") or "?"
				if not blamed[who] then
					blamed[who] = 0
					table.insert(names, who)
				end
				blamed[who] = blamed[who] + times
			end
		end
		local said = {}
		for _, who in ipairs(names) do
			table.insert(said, ("%s %d"):format(who, blamed[who]))
		end
		Add(count == 0, "Blocked actions since login or /reload: %d%s", count, count > 0 and (" (the game blames: " .. table.concat(said, ", ") .. ")") or "")
	end)
	return lines
end

-- The colour swatches the check's box shows above its text (UI.ShowText): pure black, grey
-- and white to tell whether the screen itself is lifted, then FamiliarPad's own colours as set.
function ns.CheckSwatches()
	local C = ns.UI and ns.UI.COLOR or {}
	local list = { { "Black", { 0, 0, 0 } }, { "Grey", { 0.502, 0.502, 0.502 } }, { "White", { 1, 1, 1 } } }
	for _, entry in ipairs({ { "Focus", "gold" }, { "Window", "window" }, { "Row", "selected" }, { "On", "green" }, { "Muted", "muted" } }) do
		local color = C[entry[2]]
		if color then table.insert(list, { entry[1], { color[1], color[2], color[3] } }) end
	end
	return list
end

function ns.CheckReport()
	local out = { "FamiliarPad check", "" }
	for _, line in ipairs(ns.CheckGame()) do
		local mark = line.ok == true and "OK  " or line.ok == false and "NO  " or "    "
		table.insert(out, mark .. line.text)
		ns.Log("check", "%s%s", mark, ns.KeyNames(line.text))
	end
	table.insert(out, "")
	table.insert(out, "Colours: screenshot this box. Each swatch above has its value under it; the grey should read 808080.")
	table.insert(out, "")
	table.insert(out, "Try with the pad (say which did not happen):")
	for index, step in ipairs(ns.CHECK_STEPS) do
		table.insert(out, ("%d. %s"):format(index, step))
	end
	return ns.KeyNames(table.concat(out, "\n"))
end

part.Command("check", function()
	local ok, report = pcall(ns.CheckReport)
	if not ok then
		ns.Print("check failed: %s", tostring(report))
		return
	end
	-- (The count in chat too, so the command never ends with nothing to see.)
	local good, bad = 0, 0
	for line in report:gmatch("[^\n]+") do
		if line:sub(1, 4) == "OK  " then good = good + 1 elseif line:sub(1, 4) == "NO  " then bad = bad + 1 end
	end
	ns.Print("check: %d OK, %d not. The whole list is in the box, and in the debug log.", good, bad)
	local shown = ns.UI and ns.UI.ShowText
		and pcall(ns.UI.ShowLines, "FamiliarPad check", report, "To send it: the saved file has it, in the debug log.", ns.CheckSwatches())
	if not shown then
		for line in report:gmatch("[^\n]+") do
			ns.Print("%s", line)
		end
	end
end, "check what FamiliarPad needs from the game, and a list to try")
