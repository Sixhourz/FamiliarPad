"""FamiliarPad tests: run the addon in a stand-in for the WoW Forever client and click through it.

Usage:  python tests/verify.py [--jobs N] [words]
(With words, only the test files whose names contain one: verify.py quests zones.)
Needs the lupa Python package (python -m pip install lupa).

Each tests/test_*.lua gets a fresh Lua 5.1 runtime holding:
  widget_api.lua   the widget arguments the client refuses as nil (from Hitlist)
  mock_wow.lua     the client stand-in (from Hitlist, grown for FamiliarPad)
  FamiliarPad's files, in TOC order and sharing one namespace
A test may define BeforeLoad() to set up saved variables or the game state before the
addon loads, AfterFiles(ns) to run once its files are in (before ADDON_LOADED), and must
define Run(ns). ADDON_LOADED, PLAYER_LOGIN and PLAYER_ENTERING_WORLD fire in between.

Layout is checked with MOCK.geometry on (tests/test_layout.lua): the stand-in works out each
piece's rectangle, and UI.CheckLayout reports what overlaps, is cut short or leaves the screen.
"""
import pathlib
import re
import sys

try:
    from lupa import lua51
except ImportError:
    sys.exit("FamiliarPad's tests need the lupa package: python -m pip install lupa")

TESTS = pathlib.Path(__file__).resolve().parent
ADDON = TESTS.parent

# Globals FamiliarPad may create; anything else is a leak. Secure buttons the game must find by
# name for SetOverrideBindingClick are named FamiliarPadButton<n>, FamiliarPadStick<1-4> (a ring's stick
# directions on Stick Release), FamiliarPadRing<id> and
# FamiliarPadChatRun (the keyboard's slash commands) and
# FamiliarPadGameMenu (the Game Menu's FamiliarPad button, which the game's controller cursor clicks),
# FamiliarPadGameMenuEditMode (FamiliarPad's Edit Mode button over the game's in that menu), FamiliarPadMark
# (target markers: the game's secure "raidtarget" action, clicked from a macro), FamiliarPadMenuKeys
# (the Main Menu ring's page keys while it is open: L1 / R1, D-pad Up / Down, Circle),
# FamiliarPadTrigger1 / 2 (Double Tap: LT's and RT's keys while their switch is On).
# FamiliarPadHealer (Healer D-pad: its special action switches it on and off, in a fight too).
# FamiliarPadGroupWalk (Walk Group Frames: its special action targets where the walk stands).
# FamiliarPadSpellbookKeys (the spellbook's Bind and Edit Action Bar keys while it is open, and the bag's
# Triangle on an item: UI/GameBind.lua). FamiliarPadBagMenu (the bag item menu's keys and its Feed Pet: UI/BagMenu.lua). FamiliarPadMinimapMenu (Minimap Settings' keys: UI/MinimapMenu.lua).
# FamiliarPadTrackerMenu (Sort Quests' keys, beside the tracker: UI/TrackerMenu.lua).
# FamiliarPadAddonButtons and FamiliarPadAddonButtonsOpen (Add-on Buttons' keys and its opener in a fight: UI/AddonButtons.lua).
# FamiliarPadNewRank (New Rank and New Spell Prompts' bare Cross and Circle while their plate shows: Core/NewRank.lua).
# Named tooltips, one by one (GameTooltipTemplate finds its lines by the tooltip's name): the
# Target Tooltip and the lines and health bar the template names after it.
ALLOWED_GLOBALS = {"FamiliarPadDB", "FamiliarPadCharDB", "SLASH_FAMILIARPAD1", "SLASH_FAMILIARPAD2"}
TOOLTIP_GLOBALS = {"FamiliarPadTargetTooltip", "FamiliarPadTargetTooltipTextLeft1", "FamiliarPadTargetTooltipTextRight1",
                   "FamiliarPadTargetTooltipStatusBar"}

HARNESS = r"""
FAILURES, CHECKS = {}, 0
local function Fail(message)
	table.insert(FAILURES, message)
end
function check(condition, message)
	CHECKS = CHECKS + 1
	if not condition then Fail(message) end
end
function equal(actual, expected, message)
	CHECKS = CHECKS + 1
	if actual ~= expected then
		Fail(("%s: expected %s, got %s"):format(message, tostring(expected), tostring(actual)))
	end
end
function near(actual, expected, tolerance, message)
	CHECKS = CHECKS + 1
	if type(actual) ~= "number" or math.abs(actual - expected) > tolerance then
		Fail(("%s: expected about %s, got %s"):format(message, tostring(expected), tostring(actual)))
	end
end
function contains(text, part, message)
	CHECKS = CHECKS + 1
	if not (type(text) == "string" and text:find(part, 1, true)) then
		Fail(("%s: %q not in %q"):format(message, part, tostring(text)))
	end
end
function lacks(text, part, message)
	CHECKS = CHECKS + 1
	if type(text) == "string" and text:find(part, 1, true) then
		Fail(("%s: %q shouldn't be in %q"):format(message, part, text))
	end
end
function GlobalNames()
	local names = {}
	for name in pairs(_G) do names[name] = true end
	return names
end
function Call(fn, ...)
	-- Lua 5.1's xpcall passes no arguments, so wrap them in.
	local args, count = { ... }, select("#", ...)
	local ok, err = xpcall(function() return fn(unpack(args, 1, count)) end, debug.traceback)
	if not ok then Fail("Lua error: " .. tostring(err)) end
	return ok
end
"""


OPTIONAL = set()


def toc_files():
    toc = (ADDON / "FamiliarPad.toc").read_text(encoding="utf-8")
    names = [line.strip() for line in toc.splitlines() if line.strip() and not line.startswith("#")]
    return [name for name in names if name not in OPTIONAL or (ADDON / name.replace("\\", "/")).exists()]


# A backslash in a Lua string must start a real escape. A texture path written with single
# backslashes, like Interface\Icons\X, reaches WoW's Lua 5.1 as a broken path.
VALID_ESCAPES = set("abfnrtv0123456789'\"\\")


def bad_escape(line):
    quote, i = None, 0
    while i < len(line):
        char = line[i]
        if quote is None:
            if line.startswith("--", i):
                return False
            if char in "\"'":
                quote = char
        elif char == "\\":
            if i + 1 >= len(line) or line[i + 1] not in VALID_ESCAPES:
                return True
            i += 1
        elif char == quote:
            quote = None
        i += 1
    return False


# Built-in atlases known to exist in WoW Forever 1.60.1. SetAtlas with a name it lacks quietly
# keeps the old picture, so every atlas FamiliarPad uses is listed here with where it was found.
KNOWN_ATLASES = {
    # Bar layouts' art gallery (Core/BarLayouts.lua M.ART, 16 Dec): the keyboard bar's end caps, by name in Forever's atlas
    # list (BlizzardInterfaceResources, forever branch), as the Bar Builder doc's Look and art section says. Not yet seen
    # drawn from FamiliarPad: /fpad check's Bar art line says whether the game has each.
    "UI-HUD-ActionBar-Gryphon-Left",
    "UI-HUD-ActionBar-Wyvern-Left",
    # The keyboard bar's dark middle, under the Diamond Frame (Core/BarLayouts.lua M.FRAME_PARTS): the same atlas list,
    # AtlasInfo.lua. (The keyboard bar's own frame corners and edges left with Bar Frame, 17 Dec.)
    "UI-HUD-ActionBar-Frame-Background-NineSlice-Center",
    # The Diamond Frame (art "diamondframe", Gryphon Row, Classic, the held buttons' plaque; 17 Dec): Forever's
    # interface/framegeneral uiframediamondmetal2xc60 (8069120, corners 128x128, edges 128 across) and its vertical sheet,
    # in Ketho's forever AtlasInfo.lua and wago.tools' UiTextureAtlasMember for 1.60.1. Not yet seen drawn in the game.
    "UI-Frame-DiamondMetal-CornerTopLeft",
    "UI-Frame-DiamondMetal-CornerTopRight",
    "UI-Frame-DiamondMetal-CornerBottomLeft",
    "UI-Frame-DiamondMetal-CornerBottomRight",
    "_UI-Frame-DiamondMetal-EdgeTop",
    "_UI-Frame-DiamondMetal-EdgeBottom",
    "!UI-Frame-DiamondMetal-EdgeLeft",
    "!UI-Frame-DiamondMetal-EdgeRight",
    # The 17 Dec gallery (Core/BarLayouts.lua M.ART, board BarArt1Gallery): each by name and size in the same two lists,
    # 1.60.1. Not yet seen drawn in the game; _BattleBar-Mid, BattleBar-EndCap, the dragonflight- and thewarwithin- ones
    # are the modern client's art carried in Forever's files (interface/pvpframe/battlebar 878877, dragonflight 4699152,
    # thewarwithin 5873682), looked up again by name: /fpad check's Bar art line says whether the game has each.
    "hud-mainmenubar-gryphon",
    "BattleBar-EndCap",
    "dragonflight-dragonheadleft",
    "ui-frame-thewarwithin-embellishmentleft",
    "heavybronze-frame-basic",
    "heavybronze-horz-cornerbracket-tl",
    "heavybronze-horz-cornerbracket-bl",
    "ui-notification-expand",
    "legacy-progressbar-frame",
    "_BattleBar-Mid",
    "common-framedivider",
    "bank-divider",
    "talents-small-divider-c60",
    "kiosk-mode-divider-c60",
    "ui-hud-boss-dragon-center",
    "dragonflight-golddetailtop",
    "ui-frame-thewarwithin-embellishmenttop",
    "talents-main-ring-c60",
    "tokens-frame-regular",
    "ui-diamonddialogbox-border",
    "talents-inner-frame-c60",

    # The keyboard bar's empty slot (Classic's slots, UI/BarSlot.lua Slot.KEYBOARD_SLOT): the same atlas list, AtlasInfo.lua.
    "UI-HUD-ActionBar-IconFrame-Slot",
    # The divider's caps (art "divider", three parts): the same atlas list, uiactionbarc60 (file 7948328), 12x15 each.
    "UI-HUD-ActionBar-Frame-Divider-ThreeSlice-EdgeTop",
    "UI-HUD-ActionBar-Frame-Divider-ThreeSlice-EdgeBottom",
    # The game's keyboard experience bar, Forever's own (UI/ProgressBars.lua PB.CLASSIC, drawn thin on Classic):
    # the same atlas list, 1020x13 each.
    "UI-HUD-ExperienceBar-Background-Camelot",
    "UI-HUD-ExperienceBar-Frame-Camelot",
    "UI-HUD-ExperienceBar-Fill-Experience-Camelot",
    "UI-HUD-ExperienceBar-Fill-Rested-Camelot",
    "UI-HUD-ExperienceBar-Fill-Reputation-Camelot",
    "!UI-HUD-ActionBar-Frame-Divider-ThreeSlice-Center",
    # Add-on Buttons (UI/AddonButtons.lua, 13 Dec): the game's own add-on mark on the minimap, as its add-on button draws it
    # (blizzard_minimap camelot addoncompartment.xml 8539476 and .lua 8539478, 1.60.1.71309; atlas tables in Ketho's forever
    # AtlasInfo, 23 by 22). Not yet seen drawn from FamiliarPad.
    "ui-hud-minimap-addon-indicator",
    # Edit Mode's sample Target Frame and Target of Target (UI/UnitSamples.lua, 16 Dec): the game's camelot target
    # frame art, blizzard_unitframe mainline targetframe.xml 7557112 with camelot/targetframe.lua 8124450 and
    # camelot/targetframetemplates.xml 8124452 (the level circle); atlas tables in Ketho's forever AtlasInfo.
    # Not yet seen drawn from FamiliarPad.
    "UI-HUD-UnitFrame-Target-PortraitOn", "UI-HUD-UnitFrame-Target-PortraitOn-Type", "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health",
    "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health-Mask", "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana", "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana-Mask",
    "UI-HUD-UnitFrame-SmallCircle", "UI-HUD-UnitFrame-TargetofTarget-PortraitOn", "UI-HUD-UnitFrame-TargetofTarget-PortraitOn-Bar-Health",
    "UI-HUD-UnitFrame-TargetofTarget-PortraitOn-Bar-Mana", "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health-Mask", "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Mana-Mask",
    # Sample nameplates in Live Preview (UI/NameplateSamples.lua, 12 Dec, board NameplateSamples): the game's
    # nameplate art, blizzard_nameplates.xml 1302855 (health bar, its background, the aggro flare) and
    # blizzard_nameplatecastingbar.xml 8037583 (important cast), the elite icon, the deselected overlay, the camelot
    # level box (7700647), the aura item mask and frame (blizzard_nameplateauras.xml 7152418); atlas tables 1.60.1.71346.
    # Not yet seen drawn from FamiliarPad.
    "UI-HUD-CoolDownManager-Bar", "UI-HUD-CoolDownManager-Bar-BG", "ui-hud-nameplates-importantcast",
    "UI-HUD-Nameplates-Aggro-Flare", "nameplates-icon-elite-gold",
    "ui-hud-nameplates-deselected-overlay", "ui-hud-nameplates-levelindicator", "UI-HUD-CoolDownManager-Mask",
    "UI-HUD-CoolDownManager-IconOverlay",
    # Moving Style's dials (UI/MovingDials.lua, 12 Dec, board MovingStyle): the game's controller targeting radial
    # (its blue section, its white and red rings, its disc and soft indicator) and the minimap's player arrow, in the
    # atlas tables at 1.60.1.71346 (UiTextureAtlasElement / Member), not yet seen drawn from FamiliarPad.
    "gamepad-targetingradial-section-focused", "gamepad-targetingradial-radial-circle", "gamepad-targetingradial-active",
    "gamepad-targetingradial-incombat", "gamepad-targetingradial-softindicator", "UI-HUD-Minimap-Arrow-Player",
    # FamiliarPad's progress bars (UI/ProgressBars.lua, 12 Dec, board ProgressBars): the game's Forever status
    # bar art, the camelot set (atlas 3773, file 7734493; -2x copy atlas 3774, file 7734494; atlas tables
    # 1.60.1.71346), as Blizzard_StatusTrackingBar draws it in Forever. Not yet seen drawn from FamiliarPad.
    "ui-hud-experiencebar-background-camelot", "ui-hud-experiencebar-frame-camelot", "ui-hud-experiencebar-fill-experience-camelot", "ui-hud-experiencebar-fill-rested-camelot",
    "ui-hud-experiencebar-fill-prediction-camelot", "ui-hud-experiencebar-frame-pip-camelot", "ui-hud-experiencebar-fill-reputation-faction-red-camelot", "ui-hud-experiencebar-fill-reputation-faction-orange-camelot",
    "ui-hud-experiencebar-fill-reputation-faction-yellow-camelot", "ui-hud-experiencebar-fill-reputation-faction-green-camelot", "ui-hud-experiencebar-fill-reputation-faction-blue-camelot",
    # The game's cast bar art, for Live Preview's test cast drawn the game's way (UI/CastBar.lua, 12 Dec):
    # castingbarframe.xml (file 5612742, 1.60.1.71309), CastingBarFrameBaseTemplate and
    # SmallCastingBarFrameTemplate (the Target Frame's). Not yet seen drawn from FamiliarPad.
    "ui-castingbar-textbox", "ui-castingbar-background", "ui-castingbar-filling-standard",
    "ui-castingbar-frame", "ui-castingbar-pip",
    # FamiliarPad's own cast bar in the game's art (UI/CastBar.lua, 12 Dec, board CastBarLook): the atlas
    # tables (file 4505194, 1.60.1.71346), each with a -2x copy. Not yet seen drawn from FamiliarPad.
    "ui-castingbar-filling-channel", "ui-castingbar-uninterruptable", "ui-castingbar-interrupted",
    "ui-castingbar-full-standard", "ui-castingbar-full-channel", "ui-castingbar-full-glow-standard",
    "ui-castingbar-full-glow-channel", "ui-castingbar-shield",
    "common-search-clearbutton",  # seen drawing in Hitlist's search box
    # The look pass (UI/Look.lua, 11 Dec): in the game's atlas tables at 1.60.1.71309 (UiTextureAtlasMember),
    # not yet seen drawn from FamiliarPad (the author's screenshot settles each). File: the FileDataID it is on.
    "gamepad-uiframemetal-focus",  # file 6227333; the game's glow round a metal frame with the pad. The name
    # the game looks up is the atlas element's (UiTextureAtlasElement, any case): "-focus-2x" is only a
    # member's name, and the author's check of 11 Dec (1.60.1.71346) found no picture by it.
    "options_innerframe",  # file 1318750; the game's Settings window's inner frame
    "uiframe-activetab-left",  # file 4707839; the game's lit tab (UIFrame tabs)
    "_uiframe-activetab-center",  # file 4707839
    "uiframe-activetab-right",  # file 4707839
    "common-icon-checkmark",  # file 3487944 (atlas 1563, element 11965): Home's checks, a check that passes
    "services-icon-warning",  # file 1146909 (atlas 687, element 5017): Home's checks, one that doesn't
    "gamepad-smartnavcursor-panel-tab1-selected-glow",  # file 6227333 (atlas 3023, element 29557); the glow the
    # game's own pad pointer puts on a panel's tab: round the rail's lit section (spec A, 12 Dec)
    "options_tab_left",  # file 1318750; the game's Settings tabs
    "options_tab_middle",  # file 1318750
    "options_tab_right",  # file 1318750
    "options_tab_active_left",  # file 1318750
    "options_tab_active_middle",  # file 1318750
    "options_tab_active_right",  # file 1318750
    "options_listexpand_left",  # file 4571485; the game's Settings section bar
    "_options_listexpand_middle",  # file 4571485
    "options_listexpand_right",  # file 4571485; its +
    "options_listexpand_right_expanded",  # file 4571485; its -
    "options_list_active",  # file 1318750; the row highlight (the game's radial menu, gamepadradial.xml fdid 8131544)
    "options_horizontaldivider",  # file 1318750; the game's Settings divider
    "spellbook-item-iconframe",  # file 5506565; the spellbook's icon frame
    "spellbook-item-spellicon-mask",  # file 5899876, atlas member 27414 (64 x 64); the spellbook item's IconMask (blizzard_spellbookitem.lua 5408635)
    "spellbook-item-backplate",  # file 5506565 (256x64); blizzard_spellbookitem.xml (fdid 5408623) Backplate, alpha 0.33 (UI/ActionItem.lua)
    "options_list_hover",  # file 1318750 (187x21); blizzard_categorylist.lua, the Settings list's pointed entry
    # Quick Bind's mark and its row off the bar (UI/QuickMark.lua, UI/QuickBind.lua, 11 Dec): the game's action bar
    # art, in its atlas tables at 1.60.1.71309 (UiTextureAtlasMember), not yet seen drawn from FamiliarPad.
    # (The -c60 glow and focus art was listed here from the atlas tables; the author's /fpad check, 11 Dec 9:30 PM,
    # found none of the four in the game. The game's button draws these instead: actionbarbutton.xml fdid 7050712.)
    "gamepad-actionbar-fx-circglw",  # actionbarbutton.xml (fdid 7050712) CircleGlowFocus; the glow round a round slot
    "gamepad-actionbar-fx-squareglw",  # actionbarbutton.xml (fdid 7050712) SquareGlowFocus
    "gamepad-actionbar-circleslot-blank-normal",  # file 8261942; the empty round socket
    # The hold timer (UI/HoldTimer.lua, 11 Dec): the game's press-and-hold art, in its atlas tables at
    # 1.60.1.71309 (UiTextureAtlasMember), not yet seen drawn from FamiliarPad.
    "gamepad-press&hold-loadbar-bg",  # file 8525024; the dark track under the ring (78x78, ring 24 to 30 of 39)
    # The swing timer's moving parts (gamepadreticle.xml 6429359), same file and canvas: the glow that grows in,
    # and the spinner tip on the ring's front edge (head at the top at no turn, tail behind it anticlockwise).
    "gamepad-press&hold-loadbar-glw-bg",
    "gamepad-press&hold-spinnertip",
    # The choice list (UI/Rows.lua, held list item 1): the gold glow the game puts round its diamond metal frame
    # (file 6227333, beside gamepad-uiframemetal-focus) and its dropdown menus' current-choice dot (file 5390329),
    # in the atlas tables at 1.60.1.71346, not yet seen drawn from FamiliarPad.
    "gamepad-uiframediamondmetal-focus-small",
    "common-dropdown-icon-radialtick-yellow",
    # Minimap Settings by the minimap (UI/MinimapMenu.lua, 12 Dec): the game's menu tick box and tick (blizzard_menu
    # menutemplates), and the pictures its tracking menu puts beside Find Fish, Minerals, Herbs and Track Pets
    # (blizzard_minimap mainline minimap.lua 5612558, TRACKING_SPELL_OVERRIDE_ATLAS); in the atlas tables
    # (Ketho/BlizzardInterfaceResources forever AtlasInfo), not yet seen drawn from FamiliarPad.
    "common-dropdown-ticksquare",
    "common-dropdown-icon-checkmark-yellow",
    "Professions_Tracking_Fish",
    "Professions_Tracking_Ore",
    "Professions_Tracking_Herb",
    "WildBattlePetCapturable",
    # Point at Minimap (UI/MinimapPoint.lua, 12 Dec): the game's own world map crosshair (blizzard_gamepadsoftcursor
    # softcursor.xml, fdid 7277490), atlas 3413 in the atlas tables at 1.60.1.71346, not yet seen drawn from FamiliarPad.
    "gamepad-mapquestlog-cursor-diamond-gold",
    # The slider (UI.Slider, 11 Dec): MinimalSliderWithSteppersTemplate's pieces, atlas 1973 (file 4567914) in the
    # game's atlas tables at 1.60.1.71346 (UiTextureAtlasElement), not yet seen drawn from FamiliarPad.
    "Minimal_SliderBar_Left",
    "_Minimal_SliderBar_Middle",
    "Minimal_SliderBar_Right",
    "Minimal_SliderBar_Button",  # its thumb
    "Minimal_SliderBar_Button_Left",  # its Left stepper
    "Minimal_SliderBar_Button_Right",  # its Right stepper
    # Named in Forever 1.60.1's own bar code (blizzard_gamepadactionbars), not yet seen drawing from FamiliarPad:
    # mainactionbarframe.lua (fdid 7050703): the game's own Jump, Inspect and Back face buttons
    "gamepad-ability-icon-jump",
    "crosshair_inspect_32",
    "128-redbutton-exit",
    # mainactionbarframe.xml: the shoulder buttons' backs and their pressed look; mainactionbarframe.lua
    # ResetShoulderIcons: the shoulder icons at rest (LB friendly, RB hostile)
    "gamepad-targeting-left-shoulder-bg",
    "gamepad-targeting-right-shoulder-bg",
    "gamepad-targeting-left-shoulder-pressed",
    "gamepad-targeting-right-shoulder-pressed",
    "gamepad-targeting-friendly",
    "gamepad-targeting-hostile",
    # targetactionbars/hostiletargetingactionbar.lua SetUpFaceBottom (fdid 8419626) and
    # shortcutsactionbar.lua SetUpDpadTop / SetUpFaceTop / SetUpFaceRight (fdid 8419628): the game's
    # own pictures on the shoulder layers' buttons
    "gamepad-targeting-last-hostile",
    "gamepad-radial-icon-quests",
    "gamepad-radial-icon-viewbuffs",
    "gamepad-radial-icon-bags",
    # The Main Menu ring (Core/MainMenu.lua, UI/Ring.lua, 11 Dec): the game's own Start wheel's pictures,
    # named in gamepadradial.lua (fdid 8131543) and .xml (fdid 8131544) at 1.60.1.71309 and in its
    # atlas tables (UiTextureAtlasMember); not yet seen drawn from FamiliarPad (the author's screenshot settles each)
    "gamepad-radial-icon-groupfinder",
    "gamepad-radial-icon-minimapsettings",  # gamepadradial.lua l.790, the wheel's Minimap Settings (tracking)
    "gamepad-footer-slot-bg",  # inputlegendpromptgroup.lua (fdid 6220154) l.8, the hint row's ground (UI/HintRow.lua: bags, Quick Bind)
    "gamepad-footer-slot-frameneutral",  # inputlegendpromptgroup.lua l.7, the hint row's edge
    "gamepad-radial-icon-legacy",
    "gamepad-radial-icon-shop",
    "gamepad-radial-icon-communities",
    "gamepad-radial-icon-social",
    "gamepad-radial-icon-collections",
    "gamepad-radial-icon-character",
    "gamepad-radial-icon-professions",
    "gamepad-radial-icon-talents",
    "gamepad-radial-icon-chat",
    "gamepad-radial-icon-gamemenu",
    "gamepad-radial-icon-spellbook",
    "gamepad-radial-icon-stopwatch",
    "gamepad-radial-icon-calendar",
    "Crosshair_PVP_128",  # gamepadradial.lua: the game's PvP entry
    "gamepad-radial-icon-controllermap",  # atlas tables, the radials' own set: FamiliarPad's entry
    "gamepad-radial-icon-editcrossbars-up",  # atlas tables: Quick Bind's entry
    "gamepad-radial-icon-editradials-up",  # atlas tables: FamiliarPad Edit Mode's entry
    "gamepad-radial-icon-gamemenu2",  # atlas tables: Reload UI's entry
    # ns.MENU_ICONS (Core/Init.lua), the rail's section pictures (the author, 11 Dec 5:09 PM): blizzard_gamepadradial's
    # own set, atlas 4187 at 1.60.1.71309 (UiTextureAtlasElement), not yet seen drawn from FamiliarPad.
    "gamepad-radial-icon-targeting-up",
    "gamepad-radial-icon-inspecthud-up",
    "gamepad-radial-icon-questlog-up",
    "UI-RefreshButton",  # atlas tables (UiTextureAtlasMember 9792, 32x32): Reload UI's picture
    # Hide Chat (Core/ChatHide, 12 Dec): the Main Menu slice's picture, and the Activity Feed's quest rows (Forever
    # Chat Toggle 0.13.1's Sources/Quests.lua, seen by the author in play). Atlas tables at 1.60.1.71346 (UiTextureAtlasMember).
    "voicechat-icon-textchat-silenced", "questturnin", "questnormal",
    "socialqueuing-icon-eye",  # atlas tables at 1.60.1.71346 (UiTextureAtlasMember): Immersion Mode's slice
    # Peek Map (UI/PeekMap.lua, 16 Dec): the world map's own pins. Atlas tables at 1.60.1.71427 (UiTextureAtlasMember):
    # playerpartyblip 32x32 (atlas 647), Waypoint-MapPin-* 30x30 (1567), ui-questpoi-* 32x32 (2549); the Waypoint
    # names in blizzard_sharedmapdataproviders WaypointLocationDataProvider, the quest numbers in QuestPOI.
    "playerpartyblip", "Waypoint-MapPin-Untracked", "Waypoint-MapPin-Tracked",
    "ui-questpoi-questnumber", "ui-questpoi-questnumber-supertracked",
    # The quest mark's dots and turn-in "?" on that back, as Blizzard_POIButton/POIButton.lua 1.60.1.71427 draws
    # them: Quest-In-Progress-Icon-* 32x32 (atlas 2669), UI-QuestIcon-TurnIn-Normal 32x32 (1575).
    "Quest-In-Progress-Icon-yellow", "Quest-In-Progress-Icon-Brown", "UI-QuestIcon-TurnIn-Normal",
    "gamepad-radial-menu-toptext",  # gamepadradial.xml: the banner over the game's wheel
    "gamepad-radial-menu-bottomtext",  # gamepadradial.xml: the D-pad strip under it
    "gamepad-radialgamemenu-cursorbg-neutral",  # gamepadradial.xml: its page dots, the page showing
    "gamepad-radialgamemenu-cursorbg-inactive",  # gamepadradial.xml: the other pages
    # blizzard_sharedxml/shared/inputicons/inputicontexture.lua (fdid 7009739): the prompts' button pictures
    "gamepad-ps-buttoncircle-normal",
    "gamepad-ps-buttoncrox-normal",
    "gamepad-ps-buttonsquare-normal",
    "gamepad-ps-buttontriangle-normal",
    "gamepad-ps-dpadall-normal",
    "gamepad-ps-dpaddown-normal",
    "gamepad-ps-dpadleft-normal",
    "gamepad-ps-dpadleftright-normal",
    "gamepad-ps-dpadright-normal",
    "gamepad-ps-dpadup-normal",
    "gamepad-ps-dpadupdown-normal",
    "gamepad-ps-menu-normal",
    "gamepad-ps-stickl3-normal",
    "gamepad-ps-stickr-normal",
    "gamepad-ps-stickr3-normal",
    "gamepad-ps-touchpad-normal",
    "gamepad-ps-triggerl1-normal",
    "gamepad-ps-triggerl2-normal",
    "gamepad-ps-triggerr1-normal",
    "gamepad-ps-triggerr2-normal",
    "gamepad-switch-128x-dpad-all-normal",
    "gamepad-switch-128x-dpad-down-normal",
    "gamepad-switch-128x-dpad-left-default",  # the game's own name for this one ("-default", not "-normal": UiTextureAtlasElement 37021, 71346)
    "gamepad-switch-128x-dpad-leftright-normal",
    "gamepad-switch-128x-dpad-right-normal",
    "gamepad-switch-128x-dpad-up-normal",
    "gamepad-switch-128x-dpad-updown-normal",
    "gamepad-switch-128x-face-a-normal",
    "gamepad-switch-128x-face-b-normal",
    "gamepad-switch-128x-face-x-normal",
    "gamepad-switch-128x-face-y-normal",
    "gamepad-switch-128x-minus-normal",
    "gamepad-switch-128x-plus-normal",
    "gamepad-switch-128x-shoulder-l-normal",
    "gamepad-switch-128x-shoulder-r-normal",
    "gamepad-switch-128x-stick-l3-normal",
    "gamepad-switch-128x-stick-r-normal",
    "gamepad-switch-128x-stick-r3-normal",
    "gamepad-switch-128x-zl-normal",
    "gamepad-switch-128x-zr-normal",
    "gamepad-xbox1-buttona-normal",
    "gamepad-xbox1-buttonb-normal",
    "gamepad-xbox1-buttonx-normal",
    "gamepad-xbox1-buttony-normal",
    "gamepad-xbox1-dpadall-normal",
    "gamepad-xbox1-dpaddown-normal",
    "gamepad-xbox1-dpadleft-normal",
    "gamepad-xbox1-dpadleftright-normal",
    "gamepad-xbox1-dpadright-normal",
    "gamepad-xbox1-dpadup-normal",
    "gamepad-xbox1-dpadupdown-normal",
    "gamepad-xbox1-menu-normal",
    "gamepad-xbox1-stick-l3-normal",
    "gamepad-xbox1-stick-r-normal",
    "gamepad-xbox1-stick-r3-normal",
    "gamepad-xbox1-trigger-lb-normal",
    "gamepad-xbox1-trigger-lt-normal",
    "gamepad-xbox1-trigger-rb-normal",
    "gamepad-xbox1-trigger-rt-normal",
    "gamepad-xbox1-view-normal",
    # actionbartemplates.xml (fdid 7050711)
    "gamepad-actionbar-bg",
    "gamepad-actionbar-focus-bg-section",
    "gamepad-actionbar-focus-keybind-bg",
    "gamepad-actionbar-slot-bg-empty",
    "gamepad-actionbar-fx-trigger-behind",
    "gamepad-actionbar-fx-triggerL-top",
    # actionbarbutton.xml (fdid 7050712)
    "gamepad-actionbar-squareslot-dropshadow",
    "gamepad-actionbar-circleslot-dropshadow",
    "gamepad-actionbar-focus-bg-square",
    "gamepad-actionbar-focus-bg-circ",
    # actionbarstyles.lua (fdid 7050697) and actionbarbutton.lua
    "gamepad-actionbar-squareslot-border-normal",
    "gamepad-actionbar-squareslot-border-pressed",
    "gamepad-actionbar-squareslot-border-selected",
    "gamepad-actionbar-circleslot-border-normal",
    "gamepad-actionbar-circleslot-border-pressed",
    "gamepad-actionbar-circleslot-border-selected",
    "gamepad-actionbar-circleslot-border-hover",
    "gamepad-actionbar-squareslot-border-hover",
    "gamepad-actionbar-circleslot-xbox-a-normal",
    "gamepad-actionbar-circleslot-xbox-b-normal",
    "gamepad-actionbar-circleslot-xbox-x-normal",
    "gamepad-actionbar-circleslot-xbox-y-normal",
    "gamepad-actionbar-circleslot-ps-cross-normal",
    "gamepad-actionbar-circleslot-ps-circle-normal",
    "gamepad-actionbar-circleslot-ps-square-normal",
    "gamepad-actionbar-circleslot-ps-triangle-normal",
    "gamepad-actionbar-squareslot-generic-dpadup-normal",
    "gamepad-actionbar-squareslot-generic-dpaddown-normal",
    "gamepad-actionbar-squareslot-generic-dpadleft-normal",
    "gamepad-actionbar-squareslot-generic-dpadright-normal",
    "gamepad-actionbar-fx-triggerL-top-ps",
    "gamepad-actionbar-fx-triggerL-top-switch",
    "gamepad-actionbar-fx-triggerR-top",
    "gamepad-actionbar-fx-triggerR-top-ps",
    "gamepad-actionbar-fx-triggerR-top-switch",
    # inputicontexture.lua: the same pictures pressed, held ("focus") and unusable, the left stick, and the
    # plus between two prompts
    "gamepad-ps-buttoncircle-disabled",
    "gamepad-ps-buttoncircle-down",
    "gamepad-ps-buttoncircle-focus",
    "gamepad-ps-buttoncrox-disabled",
    "gamepad-ps-buttoncrox-down",
    "gamepad-ps-buttoncrox-focus",
    "gamepad-ps-buttonsquare-disabled",
    "gamepad-ps-buttonsquare-down",
    "gamepad-ps-buttonsquare-focus",
    "gamepad-ps-buttontriangle-disabled",
    "gamepad-ps-buttontriangle-down",
    "gamepad-ps-buttontriangle-focus",
    "gamepad-ps-dpadall-disabled",
    "gamepad-ps-dpadall-down",
    "gamepad-ps-dpadall-focus",
    "gamepad-ps-dpaddown-disabled",
    "gamepad-ps-dpaddown-down",
    "gamepad-ps-dpaddown-focus",
    "gamepad-ps-dpadleft-disabled",
    "gamepad-ps-dpadleft-down",
    "gamepad-ps-dpadleft-focus",
    "gamepad-ps-dpadleftright-disabled",
    "gamepad-ps-dpadleftright-down",
    "gamepad-ps-dpadleftright-focus",
    "gamepad-ps-dpadright-disabled",
    "gamepad-ps-dpadright-down",
    "gamepad-ps-dpadright-focus",
    "gamepad-ps-dpadup-disabled",
    "gamepad-ps-dpadup-down",
    "gamepad-ps-dpadup-focus",
    "gamepad-ps-dpadupdown-disabled",
    "gamepad-ps-dpadupdown-down",
    "gamepad-ps-dpadupdown-focus",
    "gamepad-ps-menu-disabled",
    "gamepad-ps-menu-down",
    "gamepad-ps-menu-focus",
    "gamepad-ps-stickl-disabled",
    "gamepad-ps-stickl-down",
    "gamepad-ps-stickl-focus",
    "gamepad-ps-stickl-normal",
    "gamepad-ps-stickl3-disabled",
    "gamepad-ps-stickl3-down",
    "gamepad-ps-stickl3-focus",
    "gamepad-ps-stickr-disabled",
    "gamepad-ps-stickr-down",
    "gamepad-ps-stickr-focus",
    "gamepad-ps-stickr3-disabled",
    "gamepad-ps-stickr3-down",
    "gamepad-ps-stickr3-focus",
    "gamepad-ps-touchpad-disabled",
    "gamepad-ps-touchpad-down",
    "gamepad-ps-touchpad-focus",
    "gamepad-ps-triggerl1-disabled",
    "gamepad-ps-triggerl1-down",
    "gamepad-ps-triggerl1-focus",
    "gamepad-ps-triggerl2-disabled",
    "gamepad-ps-triggerl2-down",
    "gamepad-ps-triggerl2-focus",
    "gamepad-ps-triggerr1-disabled",
    "gamepad-ps-triggerr1-down",
    "gamepad-ps-triggerr1-focus",
    "gamepad-ps-triggerr2-disabled",
    "gamepad-ps-triggerr2-down",
    "gamepad-ps-triggerr2-focus",
    "gamepad-switch-128x-dpad-all-disabled",
    "gamepad-switch-128x-dpad-all-pressed",
    "gamepad-switch-128x-dpad-all-selected",
    "gamepad-switch-128x-dpad-down-disabled",
    "gamepad-switch-128x-dpad-down-pressed",
    "gamepad-switch-128x-dpad-down-selected",
    "gamepad-switch-128x-dpad-left-disabled",
    "gamepad-switch-128x-dpad-left-pressed",
    "gamepad-switch-128x-dpad-left-selected",
    "gamepad-switch-128x-dpad-leftright-disabled",
    "gamepad-switch-128x-dpad-leftright-pressed",
    "gamepad-switch-128x-dpad-leftright-selected",
    "gamepad-switch-128x-dpad-right-disabled",
    "gamepad-switch-128x-dpad-right-pressed",
    "gamepad-switch-128x-dpad-right-selected",
    "gamepad-switch-128x-dpad-up-disabled",
    "gamepad-switch-128x-dpad-up-pressed",
    "gamepad-switch-128x-dpad-up-selected",
    "gamepad-switch-128x-dpad-updown-disabled",
    "gamepad-switch-128x-dpad-updown-pressed",
    "gamepad-switch-128x-dpad-updown-selected",
    "gamepad-switch-128x-face-a-disabled",
    "gamepad-switch-128x-face-a-pressed",
    "gamepad-switch-128x-face-a-selected",
    "gamepad-switch-128x-face-b-disabled",
    "gamepad-switch-128x-face-b-pressed",
    "gamepad-switch-128x-face-b-selected",
    "gamepad-switch-128x-face-x-disabled",
    "gamepad-switch-128x-face-x-pressed",
    "gamepad-switch-128x-face-x-selected",
    "gamepad-switch-128x-face-y-disabled",
    "gamepad-switch-128x-face-y-pressed",
    "gamepad-switch-128x-face-y-selected",
    "gamepad-switch-128x-minus-disabled",
    "gamepad-switch-128x-minus-pressed",
    "gamepad-switch-128x-minus-selected",
    "gamepad-switch-128x-plus-disabled",
    "gamepad-switch-128x-plus-pressed",
    "gamepad-switch-128x-plus-selected",
    "gamepad-switch-128x-shoulder-l-disabled",
    "gamepad-switch-128x-shoulder-l-pressed",
    "gamepad-switch-128x-shoulder-l-selected",
    "gamepad-switch-128x-shoulder-r-disabled",
    "gamepad-switch-128x-shoulder-r-pressed",
    "gamepad-switch-128x-shoulder-r-selected",
    "gamepad-switch-128x-stick-l-disabled",
    "gamepad-switch-128x-stick-l-normal",
    "gamepad-switch-128x-stick-l-pressed",
    "gamepad-switch-128x-stick-l-selected",
    "gamepad-switch-128x-stick-l3-disabled",
    "gamepad-switch-128x-stick-l3-pressed",
    "gamepad-switch-128x-stick-l3-selected",
    "gamepad-switch-128x-stick-r-disabled",
    "gamepad-switch-128x-stick-r-pressed",
    "gamepad-switch-128x-stick-r-selected",
    "gamepad-switch-128x-stick-r3-disabled",
    "gamepad-switch-128x-stick-r3-pressed",
    "gamepad-switch-128x-stick-r3-selected",
    "gamepad-switch-128x-zl-disabled",
    "gamepad-switch-128x-zl-pressed",
    "gamepad-switch-128x-zl-selected",
    "gamepad-switch-128x-zr-disabled",
    "gamepad-switch-128x-zr-pressed",
    "gamepad-switch-128x-zr-selected",
    "gamepad-symbols-plus",
    "gamepad-xbox1-buttona-disabled",
    "gamepad-xbox1-buttona-down",
    "gamepad-xbox1-buttona-focus",
    "gamepad-xbox1-buttonb-disabled",
    "gamepad-xbox1-buttonb-down",
    "gamepad-xbox1-buttonb-focus",
    "gamepad-xbox1-buttonx-disabled",
    "gamepad-xbox1-buttonx-down",
    "gamepad-xbox1-buttonx-focus",
    "gamepad-xbox1-buttony-disabled",
    "gamepad-xbox1-buttony-down",
    "gamepad-xbox1-buttony-focus",
    "gamepad-xbox1-dpadall-disabled",
    "gamepad-xbox1-dpadall-down",
    "gamepad-xbox1-dpadall-focus",
    "gamepad-xbox1-dpaddown-disabled",
    "gamepad-xbox1-dpaddown-down",
    "gamepad-xbox1-dpaddown-focus",
    "gamepad-xbox1-dpadleft-disabled",
    "gamepad-xbox1-dpadleft-down",
    "gamepad-xbox1-dpadleft-focus",
    "gamepad-xbox1-dpadleftright-disabled",
    "gamepad-xbox1-dpadleftright-down",
    "gamepad-xbox1-dpadleftright-focus",
    "gamepad-xbox1-dpadright-disabled",
    "gamepad-xbox1-dpadright-down",
    "gamepad-xbox1-dpadright-focus",
    "gamepad-xbox1-dpadup-disabled",
    "gamepad-xbox1-dpadup-down",
    "gamepad-xbox1-dpadup-focus",
    "gamepad-xbox1-dpadupdown-disabled",
    "gamepad-xbox1-dpadupdown-down",
    "gamepad-xbox1-dpadupdown-focus",
    "gamepad-xbox1-menu-disabled",
    "gamepad-xbox1-menu-down",
    "gamepad-xbox1-menu-focus",
    "gamepad-xbox1-stick-l-disabled",
    "gamepad-xbox1-stick-l-down",
    "gamepad-xbox1-stick-l-focus",
    "gamepad-xbox1-stick-l-normal",
    "gamepad-xbox1-stick-l3-disabled",
    "gamepad-xbox1-stick-l3-down",
    "gamepad-xbox1-stick-l3-focus",
    "gamepad-xbox1-stick-r-disabled",
    "gamepad-xbox1-stick-r-down",
    "gamepad-xbox1-stick-r-focus",
    "gamepad-xbox1-stick-r3-disabled",
    "gamepad-xbox1-stick-r3-down",
    "gamepad-xbox1-stick-r3-focus",
    "gamepad-xbox1-trigger-lb-disabled",
    "gamepad-xbox1-trigger-lb-down",
    "gamepad-xbox1-trigger-lb-focus",
    "gamepad-xbox1-trigger-lt-disabled",
    "gamepad-xbox1-trigger-lt-down",
    "gamepad-xbox1-trigger-lt-focus",
    "gamepad-xbox1-trigger-rb-disabled",
    "gamepad-xbox1-trigger-rb-down",
    "gamepad-xbox1-trigger-rb-focus",
    "gamepad-xbox1-trigger-rt-disabled",
    "gamepad-xbox1-trigger-rt-down",
    "gamepad-xbox1-trigger-rt-focus",
    "gamepad-xbox1-view-disabled",
    "gamepad-xbox1-view-down",
    "gamepad-xbox1-view-focus",
    # The slots' own looks (UI/BarSlot.lua): the masks, the cast, interrupt and area-target art, the flash,
    # the equipped border, the spell alert. Each is named in the game file beside it.
    "CircleMask",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "SquareMask",  # blizzard_gamepadactionbars/actionbarbutton.xml
    "UI-HUD-ActionBar-IconFrame-Border",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "UI-HUD-ActionBar-IconFrame-Flash",  # blizzard_actionbar/mainline/actionbuttontemplate.xml
    "UI-HUD-ActionBar-IconFrame-Mask",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "UI-HUD-ActionBar-Proc-Start-Flipbook",  # blizzard_actionbar/shared/actionbuttonspellalerts.xml
    "UI-HUD-ActionBar-Proc-Loop-Flipbook",  # blizzard_actionbar/shared/actionbuttonspellalerts.xml
    "gamepad-actionbar-circleslot-aoetarget",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-circleslot-aoetarget-mask",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-circleslot-castend-mask",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-circleslot-iconframe-border",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-circleslot-interrupt",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-circleslot-interrupt-mask",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-circleslot-casting",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-circleslot-channel",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-squareslot-aoetarget",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-squareslot-aoetarget-mask",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-squareslot-castend-mask",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-squareslot-interrupt",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-squareslot-interrupt_mask",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-squareslot-casting",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-squareslot-channel",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-interrupt-overlayglow",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-actionbar-targeting-overlayglow",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-hud-actionbar-cast-fill",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-hud-actionbar-channel-fill",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-hud-actionbar-casting-complete-glow",  # blizzard_gamepadactionbars/actionbarbutton.lua
    "gamepad-hud-actionbar-channel-complete-glow",  # blizzard_gamepadactionbars/actionbarbutton.lua
    # The Edit Mode panel's New Layout row (UI/EditPanel.lua): the plus the game puts in HUD_EDIT_MODE_NEW_LAYOUT's %s
    # (blizzard_editmode/shared/editmodelayoutmanagerutil.lua, file 7445295, GetNewLayoutText); in Forever's atlas list.
    "editmode-new-layout-plus",
}
def atlas_list_problems():
    """Core/Check.lua's GAME_ATLASES (what /fpad check looks for) and KNOWN_ATLASES agree."""
    text = (ADDON / "Core" / "Check.lua").read_text(encoding="utf-8")
    block = text.split("ns.GAME_ATLASES = {", 1)[1].split("}", 1)[0]
    listed = set(re.findall(r'"([^"]+)"', block))
    problems = [f"Core/Check.lua: atlas {a!r} is in KNOWN_ATLASES but not in GAME_ATLASES" for a in sorted(set(KNOWN_ATLASES) - listed)]
    problems += [f"Core/Check.lua: atlas {a!r} is in GAME_ATLASES but not in KNOWN_ATLASES" for a in sorted(listed - set(KNOWN_ATLASES))]
    return problems


ATLAS_CALL = re.compile(r"SetAtlas\(([^)]*)\)")
# A path into FamiliarPad's own folder ("Interface\\AddOns\\FamiliarPad\\Media\\..."), whole or as the
# start of one built at run time.
OWN_MEDIA = re.compile(r'"Interface\\\\AddOns\\\\FamiliarPad\\\\([^"]*)"')


def own_media_problems():
    problems = []
    for name in toc_files():
        text = (ADDON / name.replace("\\", "/")).read_text(encoding="utf-8")
        folders = [m.replace("\\\\", "/") for m in OWN_MEDIA.findall(text)]
        for folder in folders:
            # (A picture is named without its ending, as the game takes it: HoldRing for HoldRing.tga.)
            if not any((ADDON / (folder + ext)).exists() for ext in ("", ".tga", ".blp")):
                problems.append(f"{name}: {folder} isn't in the addon")
        # Each file named from a folder path: MEDIA .. "Xbox" must be Xbox.blp or .tga there.
        for folder in [f for f in folders if f.endswith("/")]:
            for file in re.findall(r'MEDIA \.\. "([^"]+)"', text):
                if not any((ADDON / folder / (file + ext)).exists() for ext in (".blp", ".tga")):
                    problems.append(f"{name}: picture {folder}{file} isn't in the addon")
    # The add-on list's picture (docs/facts/addon-list.md): the toc's IconTexture is FamiliarPad's own logo,
    # never a game icon (the list showed the game's gear for FamiliarPad until 18 Dec).
    toc = (ADDON / "FamiliarPad.toc").read_text(encoding="utf-8")
    icon = re.search(r"^## IconTexture: Interface\\AddOns\\FamiliarPad\\(\S+)\s*$", toc, re.M)
    if not icon:
        problems.append("FamiliarPad.toc: the add-on list's icon isn't FamiliarPad's own logo (## IconTexture: Interface\\AddOns\\FamiliarPad\\Media\\Logo\\Logo)")
    elif not (ADDON / (icon.group(1).replace("\\", "/") + ".tga")).exists():
        problems.append(f"FamiliarPad.toc: the add-on list's icon {icon.group(1)} isn't in the addon")
    return problems


# The author's rule (8 Dec, first look in the game): a button is never spelled out; every text shows
# the button's picture. A text names a button as a token ("{lt}", "{bottom}": ns.Keys in
# Core/Devices.lua draws it). So no text in the addon may hold a button's name in words. Not
# looked at: comments, lines that only write to the log (a log is copied as plain text),
# Core/Devices.lua (the names themselves, for the log and for paddles, which have no picture)
# and UI/Pages/Camera.lua and Targeting.lua (the game's own setting texts, word for word).
SPELLED = [
    (re.compile(r"\b(LT|RT|LB|RB|ZL|ZR|[LR][1-5]|D-?[Pp]ad|[Dd]irectional pad)\b"), "a button's name"),
    (re.compile(r"(?i)\b(left|right) (stick|trigger|bumper|shoulder)\b"), "a stick or trigger's name"),
    (re.compile(r"(?<![\w{'%-])[BXY](?![\w}'%-])"), "a face button's letter"),
    (re.compile(r"(?<![\w{'%|-])A(?=:|,| again| alone| picks| goes| copies| gives| opens| or [BXY]\b| \(or )"), "the A button"),
    (re.compile(r"(?<!Game )(?<!Item )(?<!Start )\b(Menu|View|Options|Create)(?=:| or [A-Z{]| saves| again| to finish| goes on)"), "the Menu or View button"),
]
SPELLED_SKIP_FILES = {"Core/Devices.lua", "UI/Pages/Camera.lua", "UI/Pages/Targeting.lua"}
# (Layer keys in the code, and places on the screen.)
SPELLED_FINE = {"LT", "RT", "LTRT", "LB", "RB", "X %s   Y %s", "X %s, Y %s", "X", "Y", "Position X", "Position Y"}
STRING = re.compile(r'"((?:[^"\\]|\\.)*)"')


def spelled_problems():
    problems = []
    for name in toc_files():
        name = name.replace("\\", "/")
        if name in SPELLED_SKIP_FILES:
            continue
        for number, line in enumerate((ADDON / name).read_text(encoding="utf-8").splitlines(), 1):
            if "ns.Log(" in line or "ns.Debug(" in line or line.lstrip().startswith("--"):
                continue
            # (A comment after code: from the first -- outside a text.)
            code = re.sub(r'^((?:[^"-]|"(?:[^"\\]|\\.)*"|-(?!-))*)--.*$', r"\1", line)
            for text in STRING.findall(code):
                if text in SPELLED_FINE:
                    continue
                for pattern, what in SPELLED:
                    found = pattern.search(text)
                    if found:
                        problems.append(f"{name}:{number}: {what} spelled out ({found.group(0)!r}); use its token, as in {{lt}}: {text[:90]}")
                        break
    return problems


# The author's rule (10 Dec): spells are shown in the spellbook's own tabs, never as one list with
# headings. The spell list (UI.SpellChoices) is read only by UI/Actions.lua, which makes the tabs
# (UI.ActionTabs); a file listed here still reads it, until the group named redraws it.
SPELL_LIST_WAITING = {}
RULE_10_EXCEPTION = "UI/Pages/AllActions.lua"


def spell_list_problems():
    problems = []
    for name in toc_files():
        name = name.replace("\\", "/")
        if name == "UI/Actions.lua" or name in SPELL_LIST_WAITING:
            continue
        for number, line in enumerate((ADDON / name).read_text(encoding="utf-8").splitlines(), 1):
            if "UI.SpellChoices" in line and not line.lstrip().startswith("--"):
                problems.append(f"{name}:{number}: reads the spell list itself; show spells in the spellbook's tabs (UI.ActionTabs, UI.ActionRow)")
        # (the author, 11 Dec, 18 Dec: the D-pad goes onto the tab row on every picker. A file that makes a
        # row hands the pad to it: strip:Pad, or the shared list's UI.PickMove / UI.PickTabs.)
        text = (ADDON / name).read_text(encoding="utf-8")
        if name != "UI/Actions.lua" and re.search(r"UI\.ActionRow\(", text) and not re.search(r"strip:Pad\(|UI\.PickMove\(|UI\.PickTabs\(", text):
            problems.append(f"{name}: makes a tab row (UI.ActionRow) but never hands it the D-pad (strip:Pad or UI.PickMove)")
        # (The one exception, the author 11 Dec 4:54 PM: on Keybindings › All Actions L2 / R2 stay the
        # window's page tabs and the D-pad alone reaches the tab row, a line over it saying so in
        # words. CLAUDE.md rule 10. Any other picker keeps {lt} / {rt} at its row's ends.)
        if name != RULE_10_EXCEPTION and (re.search(r"UI\.ActionRow\([^()\n]*,[^()\n]*,[^()\n]*,", text) or re.search(r":Head\(", text)):
            problems.append(f"{name}: a tab row without {{lt}} / {{rt}} at its ends; only {RULE_10_EXCEPTION} may (CLAUDE.md rule 10)")
    return problems


# A label in capitals (the author's screens use sentence case or the game's Title Case; redesign group 5):
# a written text of two or more capital words.
CAPITALS = re.compile(r'(?:SetText|=)\s*\(?\s*"([A-Z][A-Z\'{}]+(?: [A-Z\'{}·%d]+)+)"')


def capitals_problems():
    problems = []
    for name in toc_files():
        name = name.replace("\\", "/")
        for number, line in enumerate((ADDON / name).read_text(encoding="utf-8").splitlines(), 1):
            if line.lstrip().startswith("--"):
                continue
            for text in CAPITALS.findall(line):
                if re.search(r"[A-Z]{2,}", text) and not re.search(r"[A-Z]+_[A-Z]", text):
                    problems.append(f"{name}:{number}: a label in capitals ({text!r}): use sentence case")
    return problems


# Triangle's closed list (the Style board, section 1): one meaning for each kind of thing. A page
# that gives Triangle another meaning fails here until the list (and the board) say it first.
TRIANGLE = {
    "Reset To Default": "on a setting; on FamiliarPad's piece in Edit Mode",
    "Undo": "on the game's piece in Edit Mode (its own reset)",
    "Bind": "on a ring",
    "Choose Action": "on a bar button (Quick Bind)",
    "Item Menu": "on an item (bags)",
    "More Actions": "in FamiliarPad's bag item menu: the game's own More Actions, one press away (the author, 12 Dec)",
    "Repair All": "at a vendor (bags)",
    "Options": "on a piece in hand (Edit Mode); in Quest Options: the game's own Options on that quest, one press away (the author, 16 Dec)",
    "Space": "on a keyboard (Search, chat)",
    "Invite": "on a person (quick chat)",
    "Skip This Step": "on a New to a Controller? chip on Home (the author, 12 Dec: \"these card steps should be skippable\")",
    "Add Piece": "in Customize Bar: a group or art (the Bar Builder's board 2, picture 8; build approved 16 Dec)",
    "Add Button": "inside a group in Customize Bar (the Bar Builder's board 3, picture 3; build approved 16 Dec)",
    "Show All Spell Ranks": "on a spell tab of Choose Action: the game's own setting, On or Off after it (board RankSwapPrompt section 6, the author approved 14 Dec)",
    "Quick Bind": "on any row of Keybindings › Binds (the author's pick, 10 Dec); on the read-only Targeting › Targeting Buttons (11 Dec)",
}
TRIANGLE_HINT = re.compile(r'\{\s*"top",([^}]*)\}')


def triangle_problems():
    problems = []
    for name in toc_files():
        name = name.replace("\\", "/")
        for number, line in enumerate((ADDON / name).read_text(encoding="utf-8").splitlines(), 1):
            if line.lstrip().startswith("--"):
                continue
            for inside in TRIANGLE_HINT.findall(line):
                for label in re.findall(r'"([^"]*)"', inside):
                    if label not in TRIANGLE:
                        problems.append(f"{name}:{number}: Triangle says {label!r}, which isn't on its closed list (TRIANGLE in verify.py, the Style board)")
    return problems


# The add-on's old name (the author, 11 Dec 5:40 PM: it is FamiliarPad, one word, everywhere). Only CHANGELOG.md's
# history and a line marked OLD_NAME_OK (taking over what the old name left in the game) may say it.
OLD_NAME = "Pad" + "line"


def old_name_problems():
    import subprocess
    problems = []
    listed = subprocess.run(["git", "ls-files"], cwd=ADDON, capture_output=True, text=True).stdout.split()
    for name in listed:
        if name == "CHANGELOG.md" or name.startswith("Media/") and not name.endswith((".lua", ".md", ".txt")):
            continue
        try:
            text = (ADDON / name).read_text(encoding="utf-8")
        except (UnicodeDecodeError, OSError):
            continue
        for number, line in enumerate(text.splitlines(), 1):
            if OLD_NAME in line and "OLD_NAME_OK" not in line:
                problems.append(f"{name}:{number}: the old name {OLD_NAME} (it is FamiliarPad now): {line.strip()[:80]}")
    return problems


# A place's or a tool's picture (ns.MENU_ICONS, the rail's UI.SECTION_ICONS) is never one of the game's
# spell or item paintings: those have a black ground that shows as a dark square drawn bare (the author, 11 Dec
# 5:01 PM). Spell and item pictures inside their slots are not checked.
def late_local_problems():
    """A file-level local in capitals (a constant) used on a line above its own `local` line: in a
    function written above it, the name is a nil global (the author's game, 12 Dec 8:18 AM: QuickBind.lua's
    ATTACK_CHIP). A use inside a string or a comment doesn't count."""
    problems = []
    for name in toc_files():
        path = ADDON / name.replace("\\", "/")
        if path.suffix != ".lua":
            continue
        lines = path.read_text(encoding="utf-8").splitlines()
        code = [re.sub(r'"(?:[^"\\]|\\.)*"|\'(?:[^\'\\]|\\.)*\'', '""', line.split("--", 1)[0]) for line in lines]
        for number, line in enumerate(code):
            declared = re.match(r'^local\s+([A-Z][A-Z0-9_]*(?:\s*,\s*[A-Z][A-Z0-9_]*)*)\s*=', line)
            if not declared:
                continue
            for constant in re.split(r'\s*,\s*', declared.group(1)):
                pattern = re.compile(r'(?<![\w.])' + constant + r'(?!\w)')
                for before in range(number):
                    if pattern.search(code[before]) and not re.match(r'^local\s', code[before]):
                        problems.append(f"{name}:{before + 1}: {constant} is used above its local on line {number + 1}: there it is a nil global")
                        break
    return problems


def menu_icon_problems():
    problems = []
    for name, start in (("Core/Init.lua", "ns.MENU_ICONS = {"), ("UI/Shell.lua", "UI.SECTION_ICONS = {")):
        text = (ADDON / name).read_text(encoding="utf-8")
        at = text.find(start)
        if at < 0:
            problems.append(f"{name}: {start} is missing")
            continue
        block = text[at:text.find("}", at)]
        if "Icons\\\\" in block or "Icons\\" in block:
            problems.append(f"{name}: {start.split(' ')[0]} uses an Interface\\Icons picture (a painting on a black square)")
        # (One picture means one thing: the overseer, 12 Dec. ns.MENU_ICONS only; the rail reads it.)
        if start.startswith("ns.MENU_ICONS"):
            seen = {}
            for key, picture in re.findall(r'^\s*(\w+)\s*=\s*"([^"]+)"', block, re.M):
                if picture.lower() in seen:
                    problems.append(f"{name}: ns.MENU_ICONS.{key} and .{seen[picture.lower()]} share the picture {picture}")
                seen.setdefault(picture.lower(), key)
    return problems


CHAT_HIDE_FORBIDDEN = [
    (r'FrameControlsManager\s*[:.]\s*\w+\s*\(', "calls the game's focus manager"),
    (r'InputBindingManager|\bSetOverrideBinding\w*\s*\(|\bClearOverrideBindings\s*\(|\bSetBinding\w*\s*\(', "touches the binding stack"),
    (r'ChatFrameUtil\s*\.\s*OpenChat|\bChatFrame_OpenChat\s*\(|(?<!["\w])ChatEdit_ActivateChat\s*\(', "opens the game's chat box"),
    (r'\bFCF_SelectDockFrame\s*\(|\bFCF_Tab\w*\s*\(|\bFCF_DockUpdate\s*\(|SELECTED_CHAT_FRAME\s*=', "switches a chat tab"),
    (r'\bShowUIPanel\s*\(|\bHideUIPanel\s*\(', "opens or closes a game window"),
]


# THE door to the game (the restructure, step B1, project plan "FamiliarPad restructure", 12 Dec): the game's
# private controller tables and frames are read in Game/ only (ns.Game). GAME_DOOR_WAITING is the ratchet: the
# files not moved yet and the names each still uses. It may only shrink: a file not on it that uses one of
# these names fails, and so does a name listed for a file that no longer uses it (take it off the list).
# Hide Chat's reads stay as they are for good (GAME_DOOR_KEPT below, CLAUDE.md rule 11).
GAME_NAMES = ["GamepadMode", "FrameControlsManager", "SmartNavigation", "GamepadSharedUtility", "InputBindingManager",
              "GamepadMainActionBarFrame", "GamepadActionBarEditFrame", "ContainerFrameCombinedBags", "GamepadRadial",
              "EditModeManagerFrame", "GamepadHudMode", "PopupHandler"]
GAME_DOOR_WAITING = {
}
# For good, not waiting: Hide Chat's reads (Core/ChatHide/Gamepad.lua) are Forever Chat Toggle's engine, copied,
# with its guards (CLAUDE.md rule 11): left as they are, never moved (the overseer, 12 Dec). Its reads have
# lines in Game/CONTRACT.lua naming it as the reader.
GAME_DOOR_KEPT = {
    "Core/ChatHide/Gamepad.lua": {"FrameControlsManager", "GamepadMode", "SmartNavigation"},
}
# A walk of a frame's children reads the game's frames too (a forbidden one errors on any call): Game.Children
# leaves those out. These files walk only FamiliarPad's own frames: the layout check's roots
# (UI/Layout.lua).
OWN_CHILDREN = {"UI/Layout.lua"}


def game_door_problems():
    problems = []
    used = {}
    for name in toc_files():
        rel = name.replace("\\", "/")
        if rel.startswith("Game/"):
            continue
        path = ADDON / rel
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            code = line.split("--", 1)[0]
            found = [game for game in GAME_NAMES if re.search(r'(?<!\w)' + game + r'(?!\w)', code)]
            if ":GetChildren(" in code and rel not in OWN_CHILDREN:
                found.append("GetChildren")
            for game in found:
                used.setdefault(rel, set()).add(game)
                if game not in GAME_DOOR_WAITING.get(rel, set()) | GAME_DOOR_KEPT.get(rel, set()):
                    door = "Game.Children" if game == "GetChildren" else "ns.Game (Game/)"
                    problems.append(f"{rel}:{number}: reads the game's {game} straight: go through {door}")
    for rel, names in sorted(list(GAME_DOOR_WAITING.items()) + list(GAME_DOOR_KEPT.items())):
        for game in sorted(names - used.get(rel, set())):
            problems.append(f"{rel}: no longer uses {game}: take it off GAME_DOOR_WAITING in verify.py (the list only shrinks)")
    return problems


# THE door for what the game may keep secret about a unit (the author's logs, 18 Dec: in a dungeon an enemy's
# GUID and its tooltip's quest lines came secret out of a fight, and comparing or testing one is an error):
# ns.Ask / ns.UnitTipLines (Core/Init.lua), which answer nil for a secret value. A direct call of one of these
# on any unit but "player" fails. (UnitCastingInfo / UnitChannelInfo stay direct: CastBar hands their secret
# flag on untested, docs/facts/taint.md.) Hide Chat's engine keeps its own guards (rule 11).
UNIT_ASKS = ["UnitGUID", "UnitName", "UnitCanAttack", "UnitCanAssist", "UnitIsDead", "UnitIsDeadOrGhost",
             "UnitIsFriend", "UnitIsEnemy", "UnitIsPlayer", "UnitIsUnit", "UnitAffectingCombat", "UnitIsConnected",
             "UnitInRange", "UnitLevel", "UnitClass", "UnitClassification", "UnitReaction", "UnitSelectionColor",
             "UnitHealth", "UnitHealthMax", "UnitPower", "UnitPowerMax", "UnitCreatureType", "UnitIsTapDenied",
             "GetRaidTargetIndex", "CheckInteractDistance", "IsItemInRange", "GetUnit"]


def unit_ask_problems():
    problems = []
    for name in toc_files():
        rel = name.replace("\\", "/")
        if rel == "Core/Init.lua" or rel.startswith("Core/ChatHide/"):
            continue
        secure = False  # (inside a [[ ]] snippet: secure code, where the game answers for itself)
        for number, line in enumerate((ADDON / rel).read_text(encoding="utf-8").splitlines(), 1):
            code = line.split("--", 1)[0]
            was = secure
            if code.count("[[") > code.count("]]"):
                secure = True
            elif code.count("]]") > code.count("[["):
                secure = False
            if was or secure:
                continue
            for match in re.finditer(r'(?<![\w.:"\'])((?:C_TooltipInfo|C_Item)\.)?(' + "|".join(UNIT_ASKS) + r')\b', code):
                fn = match.group(2)
                if fn == "GetUnit" and match.group(1) != "C_TooltipInfo.":
                    continue
                if fn == "IsItemInRange" and match.group(1) not in (None, "C_Item."):
                    continue
                rest = code[match.end():].lstrip()
                if rest.startswith("("):
                    args = rest[1:].lstrip()
                elif rest.startswith(","):
                    args = rest[1:].lstrip()  # pcall(UnitClass, unit)
                else:
                    continue  # named, not called (a check that it exists)
                if args.startswith('"player"') or args.startswith("'player'"):
                    continue
                problems.append(f"{rel}:{number}: {fn} on a unit the game may keep secret: ask through ns.Ask (Core/Init.lua)")
    return problems


# THE queue for "once the fight is over" (the restructure, step B2): ns.WhenSafe (Core/Safe.lua). A file
# that catches up on PLAYER_REGEN_ENABLED by itself is on REGEN_WAITING, with how many lines of it name the
# event; that list only shrinks. Listening to react to the fight's end itself (the bar's look, a log line,
# a refresh that is no catch-up) is allowed, counted in REGEN_REACTS. Hide Chat keeps its own (rule 11).
REGEN_WAITING = {
}
REGEN_REACTS = {
    "Core/Safe.lua": 1,  # the queue itself
    "UI/Bar.lua": 3,  # the bar's look in and out of a fight; the game's bar's alpha set again
    "Core/Targeting.lua": 1,  # the target marks drawn again
    "Core/Interact.lua": 2,  # Interact's and its prompt's watch looks again
    "Core/MainMenu.lua": 1,  # Start follows the cast state
    "Core/Record.lua": 1,  # the recorder writes "fight ends"
    "Core/ChatHide/Engine.lua": 2,  # Hide Chat's own guards (rule 11)
    # (Each fight's end, called or not in it: no list kept. The key ones go to the key owner in B4.)
    "Core/Healer.lua": 1,  # a pick that left the group in the fight becomes you
    "Core/GroupWalk.lua": 1,  # the group frames read again
    "Core/Immersion.lua": 1,  # the whole looked at again (its held parts go by ns.WhenSafe)
    "UI/CastBar.lua": 1,  # the game's cast bar's alpha set again
    "UI/GameBind.lua": 1,  # the spellbook's keys back after a fight let them go (B4)
}


def regen_problems():
    problems = []
    for name in toc_files():
        rel = name.replace("\\", "/")
        text = (ADDON / rel).read_text(encoding="utf-8")
        count = sum(1 for line in text.splitlines() if "PLAYER_REGEN_ENABLED" in line.split("--", 1)[0])
        allowed = REGEN_WAITING.get(rel, 0) + REGEN_REACTS.get(rel, 0)
        if count > allowed:
            problems.append(f"{rel}: catches up on PLAYER_REGEN_ENABLED by itself ({count} lines, {allowed} allowed): use ns.WhenSafe (Core/Safe.lua)")
        elif count < allowed:
            problems.append(f"{rel}: {count} lines name PLAYER_REGEN_ENABLED, {allowed} listed: lower REGEN_WAITING in verify.py (the list only shrinks)")
    return problems


# THE owner of "is FamiliarPad on" (the lifecycle, the author 14 Dec: structure, not a check in every
# feature): Core/Lifecycle.lua. Each file says which part it is with ns.Part and listens, hooks, ticks and
# adds its /fpad words through the part's doors, so a part that is off hears nothing. Every TOC file that does
# anything on its own declares its part. PART_KEPT: the two files that load before the owner and hold the doors'
# own frame and hooks; it never grows (PART_KEPT_PINNED). ALWAYS_PARTS lists the parts that run in both modes,
# each with its reason (the same words as in the code).
PART_KEPT = {
    "Core/Init.lua": "loads before the owner and holds the doors' own frame and hooks",
    "Core/Log.lua": "loads before the owner and holds the doors' own frame and hooks",
}
PART_KEPT_PINNED = {"Core/Init.lua", "Core/Log.lua"}
# Files that belong to another file's part, with why (the overseer, 14 Dec): Hide Chat's engine, which its part
# starts, puts to sleep and wakes as one unit. The part must exist; the list never grows (PART_OF_PINNED).
PART_OF = {
    rel: "HideChat: Forever Chat Toggle's engine, copied (rule 11); started, put to sleep and woken by Core/ChatHide/Part.lua"
    for rel in ("Core/ChatHide/Engine.lua", "Core/ChatHide/Feed.lua", "Core/ChatHide/Gamepad.lua", "Core/ChatHide/Toast.lua")
}
PART_OF_PINNED = {"Core/ChatHide/Engine.lua", "Core/ChatHide/Feed.lua", "Core/ChatHide/Gamepad.lua", "Core/ChatHide/Toast.lua"}
# The old reads are gone (the lifecycle's last commit): no file of the add-on names ns.Active, ns.Asleep or the
# ACTIVE_CHANGED message, in code or a comment. ns.PadModeOn() is the one named read: only in a file that
# declares a part that runs in both modes (and in Core/Lifecycle.lua, which makes it).
OLD_READS = re.compile(r'(?<![\w.])ns\.(Active|Asleep)(?!\w)|(?<!\w)ACTIVE_CHANGED(?!\w)')
PAD_MODE_READ = re.compile(r'(?<![\w.])ns\.PadModeOn\s*\(')
ALWAYS_PARTS = {
    "KeyList": "a diagnostic: lists the keys in both modes",
    "Safe": "the fight's-end queue: work waits for a fight's end in both modes",
    "Upgrade": "saved settings: an older or newer file is read in both modes",
    "SelfTest": "a diagnostic: the self-test at login, in both modes",
    "Check": "a diagnostic: /fpad check, in both modes",
    "Recorder": "a diagnostic: the recorder logs presses in both modes",
    "CopyBox": "a diagnostic: the copy box of /fpad debug and /fpad check, in both modes",
    "Shared": "saved settings: a character from before shared binds is met at its login in both modes",
}
# (What a part's file calls through its doors instead: part.On, part.Listen, part.Hook, part.HookScript,
# part.Command, part.After, part.Ticker, part.on. Work that must wait for a fight's end: ns.WhenSafe.)
PART_BYPASS = re.compile(r'(?<![\w.])(ns\.On|ns\.Listen|ns\.Hook|ns\.HookScript|ns\.Command|C_Timer\.NewTicker|C_Timer\.After|C_Timer\.NewTimer|ns\.Active|ns\.Asleep)\s*\(')
PART_LINE = re.compile(r'ns\.Part\(\s*"(\w+)"\s*(?:,\s*\{([^}]*)\})?')


# A file needs no part when it does nothing on its own: no door's raw call, no timer, no hook, no script set,
# no event registered, no frame made but a child of a frame it is handed, no ns.Active / ns.Asleep /
# ACTIVE_CHANGED (tables, pure helpers, the Game/ readers, page definitions, widget makers).
# (Any mention of C_Timer counts, called or not: a timer taken into a local is a timer, the overseer, 14 Dec.)
PART_ACTS = re.compile(r'(?<![\w.])(ns\.On|ns\.Listen|ns\.Hook|ns\.HookScript|ns\.Command|C_Timer\.\w+|hooksecurefunc|ns\.Active|ns\.Asleep)\s*\(|:(SetScript|HookScript|RegisterEvent|RegisterUnitEvent)\s*\(|ACTIVE_CHANGED|(?<![\w.])C_Timer\b')
# In a part's file, no mention of C_Timer at all: its doors are part.After and part.Ticker, and a C_Timer
# taken into a name (local After = C_Timer.After) would start a timer the door rule never sees.
PART_TIMER_ALIAS = re.compile(r'(?<![\w.])C_Timer\b')
TOP_FRAME = re.compile(r'CreateFrame\(\s*[^,()]+(?:,\s*([^,()]*)(?:,\s*([^,()]*))?)?')


def Acts(code):
    found = PART_ACTS.search(code)
    if found:
        return f"it calls {found.group(0).strip(' (')}"
    for made in TOP_FRAME.finditer(code):
        parent = (made.group(2) or "").strip()
        if parent in ("", "nil", "UIParent", "ns.Layer", "WorldFrame"):
            return "it makes a frame of its own (no parent handed to it)"
    return None


def part_problems():
    problems = []
    names = [name.replace("\\", "/") for name in toc_files()]
    if set(PART_KEPT) != PART_KEPT_PINNED:
        problems.append(f"PART_KEPT in verify.py is {sorted(PART_KEPT)}: it never grows ({sorted(PART_KEPT_PINNED)}); a new file declares its part")
    if set(PART_OF) != PART_OF_PINNED:
        problems.append(f"PART_OF in verify.py is {sorted(PART_OF)}: it never grows (Hide Chat's four engine files); a new file declares its part")
    for rel in PART_KEPT:
        if rel not in names:
            problems.append(f"{rel}: on PART_KEPT in verify.py but not in the TOC: take it off")
    always = {}
    for rel in names:
        text = (ADDON / rel).read_text(encoding="utf-8")
        for number, line in enumerate(text.splitlines(), 1):
            old = OLD_READS.search(line)
            if old:
                problems.append(f"{rel}:{number}: names {old.group(0)}: gone with the lifecycle's last commit; a file is a part (part.on, its doors), a diagnostic reads ns.PadModeOn()")
        code = "\n".join(line.split("--", 1)[0] for line in text.splitlines())
        if rel != "Core/Lifecycle.lua" and PAD_MODE_READ.search(code) and not re.search(r'ns\.Part\(\s*"\w+"\s*,\s*\{[^}]*always\s*=', code):
            problems.append(f"{rel}: reads ns.PadModeOn() but declares no part that runs in both modes: use part.on")
    for rel in names:
        if rel == "Core/Lifecycle.lua":
            continue
        text = (ADDON / rel).read_text(encoding="utf-8")
        code = "\n".join(line.split("--", 1)[0] for line in text.splitlines())
        declared = PART_LINE.findall(code)
        if rel in PART_OF:
            owner = PART_OF[rel].split(":", 1)[0]
            if declared:
                problems.append(f"{rel}: on PART_OF but declares its own part: take it off PART_OF")
            elif not any(re.search(r'ns\.Part\(\s*"%s"' % owner, (ADDON / other).read_text(encoding="utf-8")) for other in names):
                problems.append(f"{rel}: on PART_OF for part {owner}, which no file declares")
            if rel in PART_KEPT:
                problems.append(f"{rel}: on both PART_OF and PART_KEPT: take it off PART_KEPT")
            continue
        if not declared:
            acts = Acts(code)
            if rel in PART_KEPT:
                if not acts:
                    problems.append(f"{rel}: needs no part (it listens, hooks, ticks, makes no top frame and sets no script): take it off PART_KEPT in verify.py")
            elif acts:
                problems.append(f"{rel}: {acts} but declares no part: add local part = ns.Part(\"<Name>\") (Core/Lifecycle.lua)")
            continue
        if rel in PART_KEPT:
            problems.append(f"{rel}: declares its part: take it off PART_KEPT in verify.py")
        for part, opts in declared:
            reason = re.search(r'always\s*=\s*"([^"]*)"', opts or "")
            if reason:
                always[part] = reason.group(1)
        for number, line in enumerate(text.splitlines(), 1):
            found = PART_BYPASS.search(line.split("--", 1)[0])
            if found:
                problems.append(f"{rel}:{number}: {found.group(1)}( in a part's file: use the part's door (Core/Lifecycle.lua)")
            if PART_TIMER_ALIAS.search(line.split("--", 1)[0]):
                problems.append(f"{rel}:{number}: C_Timer in a part's file: use part.After / part.Ticker (Core/Lifecycle.lua)")
    for part, reason in always.items():
        if ALWAYS_PARTS.get(part) != reason:
            problems.append(f"part {part} runs in both modes ({reason!r}): list it in ALWAYS_PARTS in verify.py with that reason")
    for part in ALWAYS_PARTS:
        if part not in always:
            problems.append(f"ALWAYS_PARTS lists {part}, which no file declares always: take it off")
    return problems


# THE layer (the lifecycle, step 4): FamiliarPad's own unprotected top-level frames hang from ns.Layer
# (Core/Layer.lua), hidden with Gamepad mode off, never straight from UIParent. A frame made with a Secure
# template stays on UIParent (tests/test_padoff_clean.lua checks the layer holds no protected frame).
# LAYER_KEPT: files whose plain frames stay on UIParent, with the reason. LAYER_WAITING: files not moved yet
# (the second lifecycle build holds them); it only shrinks.
LAYER_KEPT = {
    "Core/Layer.lua": "the layer itself",
    "Core/Record.lua": "the wheel test's probe, a named button the game's keys click (a developer tool)",
    "Core/NewRank.lua": "the New Rank button, a named button the game's keys click",
    "UI/GameBind.lua": "the spellbook keys' owner, a named button the game's keys click",
    "UI/TextBox.lua": "the copy box of /fpad debug and /fpad check, which work with Gamepad mode off",
    "UI/ListTest.lua": "/fpad listtest, a developer tool",
}
LAYER_WAITING = set()
ON_UIPARENT = re.compile(r'CreateFrame\([^)]*UIParent|SetParent\(\s*UIParent\s*\)')


def layer_problems():
    problems = []
    waiting_seen = set()
    for name in toc_files():
        rel = name.replace("\\", "/")
        text = (ADDON / rel).read_text(encoding="utf-8")
        for number, line in enumerate(text.splitlines(), 1):
            code = line.split("--", 1)[0]
            if not ON_UIPARENT.search(code) or "Secure" in code:
                continue
            if rel in LAYER_WAITING:
                waiting_seen.add(rel)
            elif rel not in LAYER_KEPT:
                problems.append(f"{rel}:{number}: a frame of FamiliarPad's straight on UIParent: make it on ns.Layer (Core/Layer.lua), or list the file in LAYER_KEPT in verify.py with why")
    for rel in LAYER_WAITING - waiting_seen:
        problems.append(f"{rel}: on LAYER_WAITING in verify.py but makes no frame on UIParent: take it off (the list only shrinks)")
    return problems


# THE ledger (the lifecycle, step 5): a game setting FamiliarPad holds is written through ns.Hold and
# ns.Release (Core/Ledger.lua), which give it back with Gamepad mode off. A raw write anywhere else fails,
# unless its file is listed here with why: the player's own choice, written as the game's options would, is
# a why. LEDGER_WAITING: files not moved yet (it only shrinks).
LEDGER_KEPT = {
    "Core/Ledger.lua": "the ledger itself",
    "Core/Log.lua": "the developer switches Taint Log and Show Lua Errors, with their own put-back",
    "Core/Check.lua": "names C_CVar.SetCVarBitfield in its list of the game's functions; writes nothing",
    "Core/Nameplates.lua": "ns.SetBox: one box of a nameplate setting the player picks on the Nameplates page (FamiliarPad's start values are held around it)",
    "Core/Press.lua": "puts back, once, the LT and RT stand-in settings an old FamiliarPad changed",
    "UI/Actions.lua": "Show All Spell Ranks, the player's choice in the picker",
    "UI/Pages/Camera.lua": "the game's camera settings, the player's choices",
    "UI/Pages/GameExtras.lua": "the game's settings shown on the page, the player's choices",
    "UI/Pages/Nameplates.lua": "the game's nameplate settings, the player's choices",
    "UI/Pages/OnScreen.lua": "the game's settings shown on the page, the player's choices",
    "UI/Pages/Targeting.lua": "the game's targeting settings, the player's choices",
}
LEDGER_WAITING = set()
RAW_SETTING_WRITE = re.compile(r'(?<![\w.])(SetCVar|C_CVar\.SetCVar|C_CVar\.SetCVarBitfield)\s*\(|C_CVar\.SetCVarBitfield')


# The second lifecycle build's screens (Core/Lifecycle.lua, part.Screen; promises 1 and 11).
# Promise 1: Core/Lifecycle.lua is the one file that listens to PLAYER_REGEN_DISABLED to close or stop
# something. REGEN_START_WAITING lists the files that still do (it only shrinks); REGEN_START_REACTS the
# files that only react to a fight's start, each with why.
REGEN_START_WAITING = set()  # (empty: every closer is the owner now)
REGEN_START_REACTS = {
    "Core/Lifecycle.lua": "the owner",
    "Core/Interact.lua": "the Interact Prompt's mark back to the button's own action",
    "Core/NewRank.lua": "a held New Rank press let go, the plate told",
    "Core/MainMenu.lua": "the Game Menu arm's key and the Start key given back (keys, no screen)",
    "Core/Record.lua": "the recorder writes \"fight starts\"",
    "UI/Bar.lua": "the bar's look in a fight",
    "UI/GameBind.lua": "the spellbook's keys back to the game",
    "UI/BagMoves.lua": "a held move stops and its row goes (the game's bags, no screen of FamiliarPad's)",
    "UI/ListTest.lua": "the probe's own fight step: its window leaves the list, then one join is tried in the fight",
}
# Promise 11: a screen's own fight refusal for an open, UI.PadKeys outside the owner, and a file asking
# another screen whether it is open (ns.ScreenOpen, screen.IsOpen) fail; the waiting lists only shrink.
SCREEN_REFUSAL = re.compile(r"can't open in combat|waits until the fight|opens after the fight")
SCREEN_REFUSAL_WAITING = set()
SCREEN_REFUSAL_KEPT = {"Core/ChatHide/Engine.lua": "Hide Chat's own guard (rule 11)"}
SCREEN_ASK = re.compile(r"UI\.(\w+)\.IsOpen\(\)|UI\.window:IsShown\(\)")
SCREEN_ASK_WAITING = {}  # (empty: every file asks the owner, ns.ScreenOpen / ns.ScreenIsOpen)


SCREEN_NAME = re.compile(r'part\.Screen\(\{\s*name\s*=\s*"([^"]+)"')
SCREEN_IS_OPEN = re.compile(r'ns\.ScreenIsOpen\("([^"]+)"\)')


# The one sizing rule (UI/Fit.lua, the author's OK 15 Dec): a piece's size on the screen comes from UI.Fit
# and its line in UI.FIT, or from the player's own Size. Each other SetScale says why below, one count per
# file; a new one, or a share of the screen worked out by hand, fails.
FIT_KEPT = {
    "UI/Bar.lua": (3, "the bar's Size (Edit Mode), shrunk as one past the screen (bar.screen); a group's and an extra's Size in its bar layout"),
    "UI/BarSlot.lua": (1, "an animation's start size (the press burst)"),
    "UI/PromptPlate.lua": (1, "the prompts' Size (Edit Mode)"),
    "UI/InteractPrompt.lua": (1, "the prompts' Size (Edit Mode)"),
    "UI/AddonButtons.lua": (3, "other add-ons' buttons drawn to a cell and put back; a mark's text"),
    "UI/QuickBind.lua": (1, "the box's tab at the box's own scale (UI.Fit's)"),
    "UI/StartMenu.lua": (1, "the game's Start menu at Ring Size"),
    "UI/EditMode.lua": (1, "a piece's Size put back (Undo)"),
    "UI/CastBar.lua": (2, "the sample at the game's cast bar's scale"),
    "UI/UnitSamples.lua": (1, "the sample Target Frame at the game's Target Frame's scale"),
    "UI/BagMoves.lua": (2, "rows at the game's bag's scale"),
    "UI/GameBags.lua": (5, "the game's bag at Bags › Size; the bags column's metal shrunk to fit its corners (bag and sample)"),
    "UI/Ring.lua": (1, "a ring's preview at Ring Size"),
    "Core/Pieces.lua": (2, "a game piece's Size (Edit Mode) and Ring Size"),
    "Core/QuestMarks.lua": (1, "quest marks' Size"),
    "Core/ChatHide/Engine.lua": (1, "Hide Chat's button Size (Edit Mode)"),
    "Core/ChatHide/Feed.lua": (1, "the Activity Feed's Size (Edit Mode)"),
}
SCREEN_SHARE = re.compile(r"(UIParent:Get(?:Width|Height)\(\)|GetScreen(?:Width|Height)\(\))[^-]*\*\s*0?\.[0-9]")
SCREEN_SHARE_KEPT = {"UI/Setup.lua": (1, "where the box sits, not how big")}


def fit_problems():
    problems = []
    fit = (ADDON / "UI" / "Fit.lua").read_text(encoding="utf-8")
    names = set(re.findall(r'\["([\w.]+)"\]\s*=\s*\{\s*"(?:menu|side|box|band|play)"', fit))
    used = set()
    for rel in (name.replace("\\", "/") for name in toc_files()):
        if not rel.endswith(".lua") or rel == "UI/Fit.lua":
            continue
        code = [line.split("--", 1)[0] for line in (ADDON / rel).read_text(encoding="utf-8").splitlines()]
        for kept, pattern, what in ((FIT_KEPT, re.compile(r":SetScale\("), "SetScale"),
                                    (SCREEN_SHARE_KEPT, SCREEN_SHARE, "a share of the screen by hand")):
            count = sum(1 for line in code if pattern.search(line))
            allowed = kept.get(rel, (0, ""))[0]
            if count > allowed:
                problems.append(f"{rel}: {what} {count} times ({allowed} kept): size it with UI.Fit and a line in UI.FIT (UI/Fit.lua), or say why in verify.py")
            elif count < allowed:
                problems.append(f"{rel}: {what} {count} times, {allowed} kept: lower it in verify.py (it only shrinks)")
        for line in code:
            used.update(re.findall(r'UI\.Fit(?:Width|Scale)?\([^"()]*(?:\([^"()]*\)[^"()]*)*"([\w.]+)"', line))
    for name in sorted(used - names):
        problems.append(f'UI.Fit "{name}": no line in UI.FIT (UI/Fit.lua)')
    plays = set(re.findall(r'\["([\w.]+)"\]\s*=\s*\{\s*"play"', fit))
    for name in sorted(names - used - plays):
        problems.append(f'UI.FIT "{name}": no piece is sized by it (take the line out)')
    return problems


def screen_problems():
    problems = []
    names = [name.replace("\\", "/") for name in toc_files()]
    # (A file asking for a screen by name names one that exists: a slip would read "closed" for ever.)
    texts = {rel: (ADDON / rel).read_text(encoding="utf-8") for rel in names}
    made = {name for text in texts.values() for name in SCREEN_NAME.findall(text)}
    for rel, text in texts.items():
        for asked in SCREEN_IS_OPEN.findall(text):
            if asked not in made:
                problems.append(f'{rel}: ns.ScreenIsOpen("{asked}") names no screen (part.Screen names: {", ".join(sorted(made))})')
    seen_start, seen_refusal = set(), set()
    for rel in names:
        text = (ADDON / rel).read_text(encoding="utf-8")
        code = [line.split("--", 1)[0] for line in text.splitlines()]
        if any("PLAYER_REGEN_DISABLED" in line for line in code):
            seen_start.add(rel)
            if rel not in REGEN_START_WAITING and rel not in REGEN_START_REACTS:
                problems.append(f"{rel}: listens to PLAYER_REGEN_DISABLED: a screen closes or a part sleeps through Core/Lifecycle.lua; a reaction goes on REGEN_START_REACTS in verify.py with why")
        for number, line in enumerate(code, 1):
            if "Print(" in line and SCREEN_REFUSAL.search(line):
                seen_refusal.add(rel)
                if rel not in SCREEN_REFUSAL_WAITING and rel not in SCREEN_REFUSAL_KEPT:
                    problems.append(f"{rel}:{number}: its own fight refusal: the owner's screen.Open says it (ns.RefuseInFight)")
            if "UI.PadKeys(" in line and rel != "Core/Lifecycle.lua" and not line.lstrip().startswith("function UI.PadKeys"):
                problems.append(f"{rel}:{number}: UI.PadKeys outside the owner: screen.Keys (Core/Lifecycle.lua)")
        asks = sum(len(SCREEN_ASK.findall(line)) for line in code)
        allowed = SCREEN_ASK_WAITING.get(rel, 0)
        if asks > allowed:
            problems.append(f"{rel}: asks another screen whether it is open ({asks}, {allowed} listed): ns.ScreenOpen() or the screen's screen.IsOpen()")
        elif asks < allowed:
            problems.append(f"{rel}: asks {asks} times, {allowed} listed: lower SCREEN_ASK_WAITING in verify.py (it only shrinks)")
    for rel in REGEN_START_WAITING:
        if rel not in seen_start:
            problems.append(f"{rel}: on REGEN_START_WAITING but no longer listens: take it off (the list only shrinks)")
    for rel in REGEN_START_REACTS:
        if rel not in seen_start:
            problems.append(f"{rel}: on REGEN_START_REACTS but no longer listens: take it off")
    for rel in SCREEN_REFUSAL_WAITING:
        if rel not in seen_refusal:
            problems.append(f"{rel}: on SCREEN_REFUSAL_WAITING but says no refusal of its own: take it off (the list only shrinks)")
    return problems


def ledger_problems():
    problems = []
    seen = set()
    for name in toc_files():
        rel = name.replace("\\", "/")
        text = (ADDON / rel).read_text(encoding="utf-8")
        for number, line in enumerate(text.splitlines(), 1):
            if not RAW_SETTING_WRITE.search(line.split("--", 1)[0]):
                continue
            seen.add(rel)
            if rel not in LEDGER_KEPT and rel not in LEDGER_WAITING:
                problems.append(f"{rel}:{number}: a game setting written straight: hold it through ns.Hold / ns.Release (Core/Ledger.lua), or list the file in LEDGER_KEPT in verify.py with why")
    for rel in sorted((set(LEDGER_KEPT) | LEDGER_WAITING) - seen):
        problems.append(f"{rel}: listed in LEDGER_KEPT or LEDGER_WAITING in verify.py but writes no game setting: take it off")
    return problems


# THE owner of the keys (the restructure, step B4): every key binding FamiliarPad writes from Lua goes
# through ns.KeyOwner (Core/KeyOwner.lua); a snippet's own (self:SetBindingClick) stays in secure code and
# is declared there. A call of the game's binding functions anywhere else fails. Hide Chat never binds.
# (Any naming of them outside a snippet's method call: a call, _G.SetOverrideBinding(, _G["..."] or a local alias.)
KEY_WRITE = re.compile(r'(?<![:\w])(SetOverrideBinding\w*|ClearOverrideBindings|SetBinding\w*)(?!\w)')


# (The overseer, 13 Dec: the press buttons' attributes have one writer, Core/Press.lua's Set / SetRef / Read
# between its WRITER markers. Outside it, Press.lua's own Lua may touch a press button's attribute only for a
# name the snippets own (never kept, so never stale) or one written once when the button is made.)
PRESS_RAW = {
    # written by the snippets themselves; the re-bind resets the first two straight, every time
    "padline-pending", "padline-tap", "padline-ticks", "padline-last", "padline-now", "padline-sk",
    "padline-aim", "padline-aimopen", "padline-done", "useOnKeyDown",
    # written once, when the button (or a stick button) is made
    "padline-index", "padline-dir",
}
PRESS_ATTRIBUTE = re.compile(r'\b(button|press|buttons\[[^\]]+\]):(SetAttribute|GetAttribute)\(\s*("([^"]*)")?|SecureHandlerSetFrameRef\(\s*button\b')


def press_writer_problems():
    problems = []
    text = (ADDON / "Core/Press.lua").read_text(encoding="utf-8")
    inside_writer = inside_string = False
    for number, line in enumerate(text.splitlines(), 1):
        if "@@WRITER@@" in line:
            inside_writer = True
            continue
        if "@@WRITER END@@" in line:
            inside_writer = False
            continue
        code = ""
        rest = line
        while rest:
            if inside_string:
                end = rest.find("]]")
                if end < 0:
                    rest = ""
                else:
                    inside_string, rest = False, rest[end + 2:]
            else:
                start = rest.find("[[")
                code += rest if start < 0 else rest[:start]
                rest = "" if start < 0 else rest[start + 2:]
                inside_string = start >= 0
        code = code.split("--", 1)[0]
        if inside_writer:
            continue
        for found in PRESS_ATTRIBUTE.finditer(code):
            name = found.group(4)
            if name is None or name not in PRESS_RAW:
                problems.append(f"Core/Press.lua:{number}: a press button's attribute outside the writer: use Set / SetRef / Read ({code.strip()[:80]})")
    return problems


# The game's controls stack and controls manager in a test are the engine's (MOCK.UseKeyStack, MOCK.KeySet,
# MOCK.UseFocusManager; ForeverTwin engine/keystack.lua and focus.lua, held to the game's code): the hand-made ones got
# RemoveSet, a set added twice and isUIFocused wrong (13 Dec). Only these keep one, each for its reason.
HAND_MADE_STACK_ALLOWED = {
    "test_game.lua": "Game/'s readers on states the game's stack can't be put in (a stack that errors)",
    "test_chathide.lua": "every call on the game's controls is a trap: the controller is only read",
    "test_listtest.lua": "its manager refuses an add-on's call in a fight, which the engine doesn't model yet",
}
HAND_MADE_STACK = re.compile(r"InputBindingManager\s*=\s*[{a-z]|function\s+manager:(AddBindingSet|RemoveSet)\b|shownFrames\s*=\s*\{")


def hand_made_stack_problems():
    problems = []
    for path in sorted((ADDON / "tests").glob("*.lua")):
        if path.name in HAND_MADE_STACK_ALLOWED:
            continue
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if HAND_MADE_STACK.search(line.split("--", 1)[0]):
                problems.append(f"tests/{path.name}:{number}: a hand-made controls stack or controls manager: use MOCK.UseKeyStack, MOCK.KeySet, MOCK.UseFocusManager")
    return problems


def key_owner_problems():
    problems = []
    for name in toc_files():
        rel = name.replace("\\", "/")
        if rel == "Core/KeyOwner.lua":
            continue
        for number, line in enumerate((ADDON / rel).read_text(encoding="utf-8").splitlines(), 1):
            found = KEY_WRITE.search(line.split("--", 1)[0])
            if found:
                problems.append(f"{rel}:{number}: {found.group(1)} straight: bind through ns.KeyOwner (Core/KeyOwner.lua)")
    return problems


def source_problems():
    problems = []
    for name in toc_files():
        path = ADDON / name.replace("\\", "/")
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if bad_escape(line):
                problems.append(f"{name}:{number}: a backslash that isn't an escape (paths need \\\\): {line.strip()}")
            for call in ATLAS_CALL.findall(line):
                # (Only the name, the first argument, and only where it is written out: a name built
                # at run time is checked by the tests, which see what it becomes.)
                written = re.match(r'\s*"([^"]+)"\s*(,|$)', call)
                if written and written.group(1) not in KNOWN_ATLASES:
                    problems.append(f"{name}:{number}: atlas {written.group(1)!r} isn't known to exist in WoW Forever")
            # (the author's game, 11 Dec 12:15 PM CT: a handler of FamiliarPad's in the game's Escape order
            # tainted the whole order, so the game's own steps were blocked. GAME_FACTS, "The Escape order".)
            code = line.split("--", 1)[0]
            if "RegisterGameMenuEscHandler" in code:
                problems.append(f"{name}:{number}: RegisterGameMenuEscHandler taints the game's whole Escape order: never call it")
            # (the author's game, 11 Dec 9:28 PM CT: an error in a post-hook on the game's bag stopped the
            # game's own code on every bag open. Every hook goes through ns.Hook / ns.Guarded, which keep
            # an error out of the game's call: Core/Log.lua.)
            if re.search(r'(?<![\w.])hooksecurefunc\s*\(', code) and name.replace("\\", "/") != "Core/Log.lua":
                problems.append(f"{name}:{number}: hooksecurefunc straight: use ns.Hook, so an error never runs inside the game's code")
            # (the author's game, 12 Dec 12:59 AM CT: FamiliarPad's entry in the bag's More Actions menu
            # tainted it; its close then called SetPreferredGamepadInteractTarget blocked. GAME_FACTS,
            # "The game's menus".) Nothing of FamiliarPad's goes into the game's menus.
            # (Hide Chat, Forever Chat Toggle's engine: it only READS the game's controller interface. A call
            # into the focus manager, SmartNavigation, the binding stack, the chat box or its tabs, or a game
            # window from add-on code makes the game block its own controller actions or a typed /cast.
            # Spec "Hide Chat", promise 12; Forever Chat Toggle 0.13.1's Gamepad.lua, Toast.lua, Feed.lua.)
            if name.replace("\\", "/").startswith("Core/ChatHide/"):
                for bad, why in CHAT_HIDE_FORBIDDEN:
                    if re.search(bad, code):
                        problems.append(f"{name}:{number}: Hide Chat {why}: it only reads the game's controller interface")
                calls = re.findall(r'SmartNavigation\s*[:.]\s*(\w+)\s*\(', code)
                if any(c not in ("GetCurrentButton", "IsShown") for c in calls):
                    problems.append(f"{name}:{number}: Hide Chat calls SmartNavigation beyond GetCurrentButton / IsShown")
                if re.search(r'\bSetItemRef\s*\(', code) and not name.replace("\\", "/").endswith("Core/ChatHide/Feed.lua"):
                    problems.append(f"{name}:{number}: Hide Chat calls SetItemRef outside the feed's mouse click")
            # (Immersion Mode fades the game's parts by an Alpha animation on FamiliarPad's own frame, CF's
            # Safer Fades, and so needs no exception to the windows rule: nothing in its file may show, hide,
            # set the alpha of or open a frame, or call the focus manager. Spec "Immersion Mode", promise 2.)
            if name.replace("\\", "/") == "Core/Immersion.lua":
                if re.search(r'[:.](Hide|Show|SetAlpha|SetShown)\s*\(|\bShowUIPanel\s*\(|\bHideUIPanel\s*\(|FrameControlsManager\s*[:.]\s*\w+\s*\(', code):
                    problems.append(f"{name}:{number}: Immersion Mode only fades by an animation of its own: no Hide, Show, SetAlpha, SetShown, game window or focus manager call")
            if re.search(r'\bModifyMenu\s*\(|\bCreateContextMenu\s*\(|\bAddMoreActions\w*\s*\(|moreActionsMenuEntries', code):
                problems.append(f"{name}:{number}: writes into the game's menus, which taints them: never")
            # (Overseer, 12 Dec: the bag's footer and its hint row are the game's tables; FamiliarPad fades
            # a prompt by alpha and lays its words over it, never writes a field of theirs. GAME_FACTS,
            # "The game's menus".)
            if re.search(r'\b(gamepadFooter|inputLegend|promptFrames)\s*(\.\w+|\[[^\]]*\])\s*=(?!=)', code):
                problems.append(f"{name}:{number}: writes a field into the game's bag footer or hint row: alpha only, never its tables")
    return problems + own_media_problems() + atlas_list_problems() + spelled_problems() + spell_list_problems() + capitals_problems() + triangle_problems() + old_name_problems() + menu_icon_problems() + late_local_problems() + game_door_problems() + regen_problems() + key_owner_problems() + press_writer_problems() + hand_made_stack_problems() + part_problems() + layer_problems() + ledger_problems() + screen_problems() + fit_problems()


# luacheck (restructure plan, step A5): FamiliarPad's files read no global that neither the game nor FamiliarPad
# has, and no local before it is set (.luacheckrc says which checks). The game's names are .luacheckrc's list plus
# every global the stand-in defines. Without luacheck on the PATH this is skipped with a line, unless
# FAMILIARPAD_LUACHECK=required (CI sets it). Every other warning is counted, not failed.
# LUACHECK_KNOWN: findings in today's code reported to the overseer (12 Dec), not fixed by the test lane. The list
# only shrinks: a fixed one is taken out in the fix's commit.
LUACHECK_KNOWN = {
}
LUACHECK_CHECKS = ["111", "112", "113", "321"]


def stand_in_globals():
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    lua.execute(HARNESS)
    before = set(lua.globals().GlobalNames())
    engine = engine_folder()
    for name in ("widget_api.lua", "mock_wow.lua", "mock_secure.lua"):
        lua.execute((engine / name).read_text(encoding="utf-8"))
    # (FamiliarPad's own globals stay writable: .luacheckrc lists them.)
    names = set(lua.globals().GlobalNames()) - before - {"MOCK", "WIDGET_API", "SlashCmdList"} - ALLOWED_GLOBALS
    for name in lua.globals().WIDGET_API.functions.keys():
        names.add(re.split(r"[.:]", name)[0])
    return sorted(names - ALLOWED_GLOBALS - {"SlashCmdList"})


def luacheck_problems():
    import os
    import shutil
    import subprocess
    exe = shutil.which("luacheck")
    if not exe:
        if os.environ.get("FAMILIARPAD_LUACHECK") == "required":
            return ["luacheck isn't installed (CI: luarocks install luacheck)"]
        print("skip luacheck: not installed here (CI runs it; luarocks install luacheck)")
        return []
    files = [name.replace("\\", "/") for name in toc_files() if name.endswith(".lua")]
    base = [exe, "--no-color", "--formatter", "plain", "--codes", *files, "--read-globals", *stand_in_globals()]
    run = subprocess.run(base + ["--only", *LUACHECK_CHECKS], cwd=ADDON, capture_output=True, text=True)
    problems = []
    for line in run.stdout.splitlines():
        found = re.match(r"([^:]+):\d+:\d+: \(W\d+\) .*'([^']+)'", line)
        if found and (found.group(1), found.group(2)) in LUACHECK_KNOWN:
            continue
        if line.strip():
            problems.append("luacheck " + line.strip())
    if run.returncode > 1 and not problems:
        problems.append("luacheck failed: " + (run.stderr.strip() or run.stdout.strip())[:300])
    others = subprocess.run(base, cwd=ADDON, capture_output=True, text=True).stdout
    counts = {}
    for code in re.findall(r"\((W\d+)\)", others):
        if code[1:] not in LUACHECK_CHECKS:
            counts[code] = counts.get(code, 0) + 1
    print("luacheck: other warnings, counted not failed: " + (", ".join(f"{c} {n}" for c, n in sorted(counts.items())) or "none"))
    return problems


# The engine: the twin of the game, in its own repository (Sixhourz/ForeverTwin), found in the folder FOREVER_TWIN
# names, else ../ForeverTwin, at the commit tests/TWIN_VERSION pins.
def engine_folder():
    import os
    import subprocess
    folder = pathlib.Path(os.environ.get("FOREVER_TWIN") or ADDON.parent / "ForeverTwin")
    if not (folder / "engine" / "mock_wow.lua").exists():
        sys.exit(f"FamiliarPad's tests need the engine (Sixhourz/ForeverTwin) at {folder}: clone it there or set FOREVER_TWIN")
    pin = (TESTS / "TWIN_VERSION").read_text(encoding="utf-8").strip()
    head = subprocess.run(["git", "rev-parse", "HEAD"], cwd=folder, capture_output=True, text=True).stdout.strip()
    if head and not head.startswith(pin):
        sys.exit(f"the engine at {folder} is at {head[:12]}, tests/TWIN_VERSION pins {pin[:12]}: check out the pin, or move it in a commit that passes the full suite")
    return folder / "engine"


ENGINE = None
SKIPS = {}  # (test files that skipped, and why: printed with their names)
UNDECIDED_HITS = {}  # (the write guard's catches not yet ruled on that a test hit: printed at the end)
ENGINE_FILES = ["widget_api.lua", "mock_wow.lua", "mock_secure.lua", "guard.lua", "gamefiles.lua", "keystack.lua", "focus.lua"]
# FamiliarPad's own names the write guard never walks (its saved settings, set before it loads).
GUARD_SKIP = ["FamiliarPadDB", "FamiliarPadCharDB"]


def run(test):
    global ENGINE
    ENGINE = ENGINE or engine_folder()
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    lua.execute(HARNESS)
    # (The engine's cache of the game's own files, never committed: a test that needs them skips without.)
    lua.globals().TWIN_CACHE = (ENGINE.parent / "cache").as_posix()
    load = lua.eval("function(code, name) return assert(loadstring(code, '@' .. name)) end")
    call = lua.globals().Call

    def run_file(path, *args, name=None):
        return call(load(path.read_text(encoding="utf-8"), name or path.name), *args)

    for name in ENGINE_FILES:
        run_file(ENGINE / name)
    run_file(TESTS / "guard_allow.lua")
    # Shared("<name>") runs tests/shared_<name>.lua and gives what it returns: one helper for a group of
    # test files split from one (the overseer, 13 Dec: each file about 3 minutes at most).
    shared = {}

    def load_shared(name):
        if name not in shared:
            path = TESTS / f"shared_{name}.lua"
            shared[name] = load(path.read_text(encoding="utf-8"), path.name)()
        return shared[name]

    lua.globals().Shared = load_shared
    before = set(lua.globals().GlobalNames())
    run_file(test)
    g = lua.globals()
    if g.BeforeLoad:
        call(g.BeforeLoad)
    call(g.MOCK.guard.Start, lua.table_from({"skip": lua.table_from(GUARD_SKIP)}))
    ns = lua.table()
    for name in toc_files():
        name = name.replace("\\", "/")
        # (The game's own name for an add-on's file: the write guard knows FamiliarPad's code by it.)
        run_file(ADDON / name, "FamiliarPad", ns, name="Interface/AddOns/FamiliarPad/" + name)
    # (AfterFiles(ns): a test's own code with the add-on's files in and before its ADDON_LOADED, as one
    # more file of the add-on would run: tests/test_parts.lua declares its parts there.)
    if g.AfterFiles:
        call(g.AfterFiles, ns)
    mock = g.MOCK
    for event, *args in (("ADDON_LOADED", "FamiliarPad"), ("PLAYER_LOGIN",), ("PLAYER_ENTERING_WORLD", True, False)):
        call(mock.Fire, event, *args)
    call(mock.Advance, 2)
    if not g.Run:
        g.FAILURES[len(g.FAILURES) + 1] = "defines no Run(ns)"
    else:
        call(g.Run, ns)
    # (Every atlas a test drew, names built at run time included, must be one the game has.)
    for atlas in sorted(set(g.MOCK.atlasesUsed.values())):
        if atlas not in KNOWN_ATLASES:
            g.FAILURES[len(g.FAILURES) + 1] = f"atlas {atlas!r} isn't known to exist in WoW Forever"
    leaks = set(g.GlobalNames()) - before - ALLOWED_GLOBALS - TOOLTIP_GLOBALS - {"BeforeLoad", "AfterFiles", "Run", "SKIPPED"}
    leaks = {name for name in leaks if not name.startswith("Test") and not name.startswith("FamiliarPadButton") and not name.startswith("FamiliarPadStick") and not name.startswith("FamiliarPadRing") and name not in ("FamiliarPadTrigger1", "FamiliarPadTrigger2", "FamiliarPadHealer", "FamiliarPadGroupWalk") and name not in ("FamiliarPadChatRun", "FamiliarPadGameMenu", "FamiliarPadGameMenuEditMode", "FamiliarPadProbe", "FamiliarPadMark", "FamiliarPadMenuKeys", "FamiliarPadSpellbookKeys", "FamiliarPadBagMenu", "FamiliarPadMinimapMenu", "FamiliarPadTrackerMenu", "FamiliarPadAddonButtons", "FamiliarPadAddonButtonsOpen", "FamiliarPadNewRank")}
    failures = list(g.FAILURES.values())
    if g.SKIPPED and not failures:
        SKIPS[test.name] = g.SKIPPED
    failures += ["write guard: " + v for v in g.MOCK.guard.violations.values()]
    for entry in g.MOCK.guard.undecided.values():
        if entry.hits:
            UNDECIDED_HITS[f"{entry.file} {entry.kind} {entry.key} on {entry.target}"] = True
    if leaks:
        failures.append("globals leaked: " + ", ".join(sorted(leaks)))
    return failures, g.CHECKS


def run_python(test):
    import importlib.util
    spec = importlib.util.spec_from_file_location(test.stem, test)
    module = importlib.util.module_from_spec(spec)
    try:
        spec.loader.exec_module(module)
        return module.run()
    except Exception as error:  # (a broken tool is a failed test, not a stopped run)
        return [f"{type(error).__name__}: {error}"], 0


def run_one(test):
    """One test file in this process: (failures, checks, skip reason, undecided write-guard catches)."""
    SKIPS.clear()
    UNDECIDED_HITS.clear()
    failures, checks = run(test) if test.suffix == ".lua" else run_python(test)
    return failures, checks, SKIPS.get(test.name), list(UNDECIDED_HITS)


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    # (A test_*.py is a test of a tool in tools/: its run() gives its failures and its checks.)
    tests = sorted(TESTS.glob("test_*.lua")) + sorted(TESTS.glob("test_*.py"))
    # --jobs N: the test files N at a time, each in its own process (the full suite serially is over 30 min).
    args = sys.argv[1:]
    jobs = 1
    if "--jobs" in args:
        at = args.index("--jobs")
        jobs = max(1, int(args[at + 1]))
        del args[at:at + 2]
    # verify.py quests zones: only the test files with any of those words in their names.
    if args:
        tests = [test for test in tests if any(word in test.stem for word in args)]
    failed = 0
    problems = source_problems() + luacheck_problems() + unit_ask_problems()
    for problem in problems:
        print("FAIL", problem)
    failed += 1 if problems else 0
    undecided = {}
    if jobs > 1:
        import multiprocessing
        pool = multiprocessing.Pool(jobs, maxtasksperchild=1)
        results = pool.imap(run_one, tests)
    else:
        results = map(run_one, tests)
    for test, (failures, checks, skipped, hits) in zip(tests, results):
        undecided.update(dict.fromkeys(hits, True))
        if failures:
            failed += 1
            print(f"FAIL {test.name}")
            for failure in failures:
                print("   ", failure)
        elif skipped:
            print(f"skip {test.name}: {skipped}")
        else:
            print(f"ok   {test.name} ({checks} checks)")
        sys.stdout.flush()
    if jobs > 1:
        pool.close()
        pool.join()
    if undecided:
        print(f"\nwrite guard: {len(undecided)} catches not yet ruled on passed (tests/guard_allow.lua): " + "; ".join(undecided))
    print(f"\n{len(tests) - failed} of {len(tests)} test files passed")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
