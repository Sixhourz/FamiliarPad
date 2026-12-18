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
  `-Fill-Reputation-Camelot`, 1020 by 13 (AtlasInfo.lua); its words centred 1 up in TextStatusBarText
  (statustrackingbartemplate.xml 7295560). FamiliarPad's experience bar draws them when thin (Classic,
  Gryphon Row). Twin: tests/test_barpresets.lua "thin: the game's keyboard experience bar"

## Bar layouts from nothing, the 17 Dec gallery and the Diamond Frame (Core/BarLayouts.lua)

- **File.** The Diamond Frame is Forever's `UI-Frame-DiamondMetal-` set: `CornerTopLeft`, `-TopRight`,
  `-BottomLeft`, `-BottomRight` (128 by 128 at 2x) and `_...-EdgeTop`, `_...-EdgeBottom` in
  `interface/framegeneral/uiframediamondmetal2xc60` (8069120), `!...-EdgeLeft`, `!...-EdgeRight` in its
  vertical sheet (Ketho's forever AtlasInfo.lua; wago.tools UiTextureAtlasMember, 1.60.1). FamiliarPad draws
  its corners 40 across (0.7 of that on the held buttons' plaque), never more than half the frame, over the
  keyboard bar's dark middle. Unseen in the game. It replaced Bar Frame (the keyboard bar's own frame) on
  Gryphon Row, Classic and the plaque, so Classic no longer matches the game's keyboard bar's frame piece
  for piece (the author's choice, 17 Dec). A saved Bar Frame becomes a Diamond Frame (Core/Upgrade.lua
  step 7), an imported one as it is read.
  Twin: tests/test_barlayouts_upgrade7.lua "a saved Bar Frame is a Diamond Frame"
  Twin: tests/test_barnew.lua "corners at most half a frame 56 high"
- **File.** The 22 pieces of the 17 Dec gallery are named, with their sizes, in Forever's atlas list
  (the same two sources). `_BattleBar-Mid` and `BattleBar-EndCap` (interface/pvpframe, 878877), the
  `dragonflight-` (4699152) and `ui-frame-thewarwithin-` (5873682) ones are the modern client's art carried
  in Forever's files: looked up by name again, unseen in the game; /fpad check's Bar art line says whether
  the game has each. A stretched piece is drawn by its atlas alone and is never flipped (Flip is offered
  only where the picture is cut from its own corner of a sheet); Diamond Box is offered at its own size,
  since stretched its corners part at the seams.
  Twin: tests/test_barnew.lua "the four kinds"
- **Choice.** An empty bar layout is a bar layout: it draws nothing and breaks nothing; Customize Bar asks
  once, each time, before leaving one with no group of buttons, in a box over the whole screen that holds
  the pad (the window's own box was under Customize Bar, and a second Circle closed the screen behind it).
  Twin: tests/test_barlayouts.lua "an empty bar layout draws without an error"
  Twin: tests/test_barbuilder.lua "a second Circle is Cancel"

## The experience bar and bar layouts (17 Dec; replaces the 16 Dec decision)

- **Choice.** No bar layout sets, holds or records which experience bar shows (Experience Bar › Show is the
  player's alone; picking Classic or Gryphon Row never switches it: the author's card, 17 Dec). A bar layout
  only offers a spot (its `experience` extra: Classic's between its rows, Gryphon Row's along the bottom);
  the experience bar's own Place setting, "Button Layout's Spot" or "Own Place", says whether it sits there.
  Moving it in Edit Mode makes it Own Place and never touches the bar layout. An old hold in force was
  dropped at the upgrade with the setting left as it showed. This replaces the 16 Dec rule that Classic set
  FamiliarPad's experience bar.
  Twin: tests/test_barnew.lua "the bar layout's pick is unchanged"
  Twin: tests/test_barnew.lua "The Game's Bars on Classic: no pick or login changes it back"
  Twin: tests/test_barlayouts_upgrade7.lua "no experience bar hold left"

## One room: inside the bar from Edit Mode (18 Dec, Screen Layout step 1)

- **Choice.** Customize Bar is a room of Edit Mode, never a screen of its own: RB on the bar (or Customize Bar
  in its Settings, or Interface › Bar's row, which opens Edit Mode first) goes in, B comes back out to Edit
  Mode. Inside, the bar's own box gives way to its groups, art and extras, and every other piece of the screen
  stays there, dimmed and unnamed off the pointer, and can be picked up, moved and set as in Edit Mode. The
  bar's changes are kept as made (Customize Bar's Undo); the screen's still wait for Save and Exit, and
  Exit or a fight puts them back.
  Twin: tests/test_screenroom.lua "the World Map is a piece inside the bar"
  Twin: tests/test_screenroom.lua "A picks the Experience Bar up inside the bar"
  Twin: tests/test_screenroom.lua "Exit puts the Experience Bar back"

## Gryphon Row's frame (18 Dec)

- **Choice.** The frame goes round Gryphon Row's eight buttons alone, each in the keyboard bar's own slot
  (group `slots = "keyboard"`) so the row reads as one solid box, and the buttons' pictures sit under the
  frame, outside it: a frame round the pictures too cut them off in the game (the author's screenshot).
  Twin: tests/test_barpresets.lua "a button's picture under the frame, clear of it"
