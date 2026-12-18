## Forms, stances and the game's override bars

- **File.** The game's class button is the forms flyout for a druid (flyout 262, left class slot,
  {lt} + {lb}) and the stances flyout for a warrior (269, right class slot, {rt} + {rb})
  (`classspellflyout.lua`, file 8484043). FamiliarPad switches both slots off with its own
  targeting, so its class ring takes their place (`Core/Targeting.lua` CLASS_RING): Forms for a druid, Stances
  for a warrior, Stance Bar for any other class with a form bar.
- **Game.** A paladin's auras are on the form bar (`GetNumShapeshiftForms`; the author's paladin, 13 Dec:
  the form ring held the same three as Auras), so its Auras ring is the form bar and there is no second
  ring. Twin: tests/test_targeting.lua "a paladin: no second ring of the auras"
- **File.** In a form or stance (`C_ActionBar.HasBonusActionBar`) the game's stance bar shows 8
  slots from `C_GamepadUI.GetFirstGamepadActionBarStorageSlotIndexForActiveStance` in place of the
  bar picked by the CVar `GamepadStanceBarOverride` (`stancebar.lua`, file 7050700); the pet's
  possess bar by `GamepadPossessBarOverride` (`possessbar.lua`, 7050713). The game's Options list
  both (`blizzard_settingsdefinitions_shared/gamepad.lua`, 6225885) with values 1 to 12: None or
  Special Page, then Page 1 Left, Right, Bottom, Page 2 Top, Left, Right, Bottom, Page 3 Top,
  Left, Right, Bottom Bar. Words: GlobalStrings (wago db2) GAMEPAD_STANCE_BAR_OVERRIDE "Stance Bar
  Override", GAMEPAD_POSSESS_BAR_OVERRIDE "Possess Bar Override", GAMEPAD_BAR_PAGE1_LEFT "Page 1
  Left Bar", and so on.
- **Unseen.** Which side the warrior's stances sit on in the game, and what FamiliarPad's bar and
  presses do after Next Action Bar (pages 2, 3): `/fpad check`'s Forms line and step 22.

## Target Tooltip (UI/TargetTooltip.lua)

- Gamepad mode turns the game's own soft-target tooltip off for enemies and friends: blizzard_gamepad/core.lua
  (1.60.1.71346) sets the temp CVars `SoftTargetTooltipEnemy` and `SoftTargetTooltipFriend` to 0. The tooltip
  on the enemy under the crosshair is the mouse-over tooltip: GameTooltip at its default anchor.
- No Lua file of 71346 names `SoftTargetTooltipDurationMs`. Show For's "As the Game's Soft Target" shows only
  where `GetCVar` returns a time for it; otherwise the default is 5 s. `/fpad check` prints all four
  SoftTargetTooltip* values. Not yet seen in the game.
- Controller Forever (ControllerForever_TargetTooltip.lua, read for facts) uses its own GameTooltipTemplate
  frame, never GameTooltip, shown on PLAYER_TARGET_CHANGED at the default anchor or above GameTooltip. Its
  health bar is hidden and its watch steps do nothing: in a fight the unit's health is a secret number.
- GameTooltipTemplate finds its lines by the tooltip's name, so the frame is named (FamiliarPadTargetTooltip).
- SetOwner empties a tooltip, and GameTooltip_SetDefaultAnchor calls SetOwner: moving it means filling it again.

## The game's experience and reputation bars (Progress Bars, UI/ProgressBars.lua)

- Blizzard_StatusTrackingBar, 1.60.1: two holders, MainStatusTrackingBarContainer and
  SecondaryStatusTrackingBarContainer, each an Edit Mode piece (Status Bar 1 and 2). Forever loads the Experience,
  Pet Experience (camelot files) and Reputation bars; honor, artifact, azerite and house bars are mainline only.
- Gamepad interface: STATUS_BAR_CONTAINER_WIDTH_GAMEPAD = 1192 / 2 = 596, STATUS_BAR_NUM_SEGMENTS_GAMEPAD = 10
  (statustrackingbarconstants.lua, camelot, fdid 7930357); placed bottom middle under the gamepad bar
  (editmodepresetlayouts.lua, fdid 7406652).
- The holders replay their own 0.5 s fade-in whenever the bar they hold changes, at login, reload and a newly
  watched reputation (statustrackingbar.xml, fdid 7295559). Controller Forever 3.9.68's XP Ring re-applies its alpha
  after each of those (its 11-10 fix). FamiliarPad holds them with Immersion's fade (Im.Hold) and plays the hold
  again 0.6 s after PLAYER_ENTERING_WORLD and after a new watched faction (Im.Reassert). UNSEEN: whether a held
  Alpha animation on FamiliarPad's frame wins over the holders' own fade-in; /fpad check's Progress Bars line gives
  the holders' alpha.
- The art: ui-hud-experiencebar-*-camelot (atlas 3773, file 7734493; -2x atlas 3774, file 7734494). A c60 set also
  exists (8141489 / 8143695). UNSEEN which set Forever draws; FamiliarPad draws the camelot one and falls back to
  flat colour (named on /fpad check) if a picture is missing.
- The watched faction is read with C_Reputation.GetWatchedFactionData (GetWatchedFactionInfo as a fallback);
  FamiliarPad never sets it. Reaction colours as the game's: 1-2 red, 3 orange, 4 yellow, 5-8 green.
- A hunter's pet: HasPetUI() (second value: a hunter pet), GetPetExperience() (current, next; next 0 at its top).
  UNSEEN: its numbers with the pet window closed.
- Full numbers while the pointer is up: SmartNavigation shown, IsGamePadCursorControlEnabled(), or CharacterFrame
  shown, read on post-hooked OnShow / OnHide (no polling). UNSEEN that SmartNavigation shows with View.

## The Target Frame and Target of Target in Edit Mode (UI/UnitSamples.lua)

- File: with no target the game hides its Target Frame (ShouldShowTargetFrame: UnitExists or UnitIsVisible;
  blizzard_unitframe shared/targetframe.lua 7220436). The game's own Edit Mode shows it only through its
  "Target and Focus" tick, which calls TargetUnit("player") and FocusUnit("player") and puts the old target
  back by name on untick (EditModeAccountSettingsMixin:RefreshTargetAndFocus, editmodemanager.lua 7110239,
  1.60.1.71346). TargetUnit is protected: an add-on can't do the same. Seen: FamiliarPad's Edit Mode left the
  Target Frame out with no target (the author's screenshot, 16 Dec).
- File: the Target of Target is no Edit Mode piece. It is TargetFrameToT, a child of the Target Frame made by
  TargetFrameMixin:CreateTargetofTarget, at TOPRIGHT on the Target Frame's BOTTOMRIGHT 12, 10
  (TargetofTargetFrameTemplate, targetframe.xml 7557112), shown by the showTargetOfTarget setting and never
  while the target is the player (TargetOfTargetMixin:Update). It moves with the Target Frame.
- CF: Controller Forever's Edit Layout lists every registered Edit Mode frame, hidden ones too, and draws
  samples of its own into a plain frame for frames that are empty (party, raid), never the game's frame.
- Unseen: a hidden frame is not laid out again by the game (CF's Edit Layout says a box hung on it "stays
  where it was"), so FamiliarPad reads a hidden piece's place from its one anchor (ns.AnchoredMiddle).
  Twin: tests/test_targetsample.lua "the hidden frame's place moves (x)"

## The bar's Menu Buttons and Bag Buttons (UI/BarButtons.lua)

- **File.** A "visibility" state driver sets no state: "show" shows its frame and "hide" hides it, in a
  fight too (`securestatedriver.lua` `resolveDriver`, file 7276841). The bar's Menu Buttons and Bag Buttons
  hang from such a holder, set from the bar's Show, so in a fight they come and go with the bar (whose root
  follows Show itself). Twin: tests/test_barpresets.lua "idle: in a fight, the menu buttons with it".

## The bar's art and its fit (UI/Bar.lua, Gryphon Row)

- **Seen.** In the game (17 Dec): Gryphon Row's gryphons went under the spells. The game's gryphon
  (`UI-HUD-ActionBar-Gryphon-Left`, uiactionbarc60, file 7948328, 240 by 140) has its head in rows 20 to 40
  reaching almost to its inner side: placed low it lies over the first and last button. Now each gryphon is
  drawn in front, its feet on the frame's bottom and its head over the frame's top. Twin:
  tests/test_barpresets.lua "a gryphon's head clears the buttons"
- **File.** The keyboard bar's divider is three parts in the same file: `!...-Divider-ThreeSlice-Center`
  tiled down, `...-Divider-ThreeSlice-EdgeTop` and `-EdgeBottom` (12 by 15) as caps (Forever's atlas list,
  AtlasInfo.lua). Unseen in the game: the caps drawn by FamiliarPad.
- **Seen.** In the game (17 Dec): in Customize Bar the whole bar shrank as one piece was moved far out. The
  bar's box is round its middle, so one far piece doubled it, and the bar is fitted to the screen by it. Now
  the fit goes by what is drawn end to end, and it holds while Customize Bar is open. Twin:
  tests/test_barpresets.lua "in Customize Bar: moving a piece far out keeps the bar's size"
- **File.** The game's keyboard bars in Forever 1.60.1 (its camelot files): buttons 45, 2 apart
  (`actionbar.lua` 7430824, ActionBarButtonTemplate); the main bar's BOTTOMRIGHT 4.5 left of and 4 under the
  micro menu's BOTTOMLEFT, the bags 7 right of and 4 under its BOTTOMRIGHT (`editmodepresetlayoutconstants.lua`
  7658507); micro buttons 32 by 40, 5 over each other, 14 in Forever's order with Spellbook, Talent and Legacy
  (`mainmenubarmicrobuttons.xml` 7465599, `micromenucontaineroverrides.lua` 7494336); bags 45, keyring 33, 2
  apart, a reagent bag slot (`mainmenubarbagbuttons.xml` 7465620); each of the three in its own frame; the
  experience bar 1192 by 17 from the main bar's left, 4 over it, bars 2 and 3 4 over that at 22 and 606
  (`statustrackingbarconstants.lua` 7930357, `editmodemanager.lua` UpdateBottomActionBarPositions); end caps
  154 by 95, 30 in, 5 up, in front (`editmodepresetlayouts.lua` 7406652, `mainmenubarendcaps.xml` 7406645).
  Twin: tests/test_barpresets.lua "bars 2 and 3 where the game puts them"
- **File.** Forever's keyboard experience bar has its own art: `UI-HUD-ExperienceBar-Background-Camelot`,
  `-Frame-Camelot` (a frame with the segments), `-Fill-Experience-Camelot`, `-Fill-Rested-Camelot`,
  `-Fill-Reputation-Camelot`, 1020 by 13 (AtlasInfo.lua); 20 segments (STATUS_BAR_NUM_SEGMENTS), each mark
  `UI-HUD-ExperienceBar-Divider` 3 wide (StatusBarDividerTemplate, statustrackingbartemplate.xml 7295560).
  FamiliarPad's experience bar draws them when thin (Classic), the marks without the frame. Twin:
  tests/test_barpresets.lua "thin: the game's keyboard experience bar, its 20 segments, no frame round it"
