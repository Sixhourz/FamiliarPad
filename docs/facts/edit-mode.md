## The game's Edit Mode: layouts, its ticks, and FamiliarPad's panel

What FamiliarPad's Edit Mode panel (`UI/EditPanel.lua`) and its layouts (`Core/Layouts.lua`) build on. All
read from the game's Edit Mode code at 1.60.1.71346 (blizzard_editmode/shared): editmodemanager.lua 7110239,
editmodemanager.xml 7110222, the presets 7110237, the constants' documentation 7128237.

- **Layouts are the game's, through C_EditMode.** `GetLayouts()` gives `{ activeLayout, layouts }` without
  the presets; the game puts its presets (Modern, Classic, Gamepad) in front of them, so `activeLayout`
  counts the presets. Its `SaveLayouts` is given the presets and the saved layouts together, presets first.
  A new one: `OnLayoutAdded(index, activate, isLayoutImported)`; deleting: `OnLayoutDeleted(index)`;
  switching: its `SelectLayout` is only `C_EditMode.SetActiveLayout(index)`. File.
  Twin: tests/test_editpanel.lua "New Layout: Layout 1"
- **The layout in use after a delete or a new one is C_EditMode's to set.** The game's `DeleteLayout` and
  `MakeNewLayout` (lines 1575-1606) save with `activeLayout` as it was, then call `OnLayoutDeleted` or
  `OnLayoutAdded`; FamiliarPad does the same, in the same order. File.
  Twin: tests/test_editpanel.lua "deleted"
- **But a new layout made by FamiliarPad was not put in use** by `OnLayoutAdded(index, true)`: the old one
  stayed (the author's game, 17 Dec). Seen. FamiliarPad then calls `SetActiveLayout(index)` itself, the
  game's own switch; the twin's test makes `OnLayoutAdded` leave the old one in use.
  Twin: tests/test_editpanel.lua "and in use"
- **New Layout with five account layouts did nothing** (the author's game, 18 Dec): FamiliarPad refused it in a
  grey line under the panel, which read as nothing. Seen. The limit is per kind, so the sixth is now this
  character's (the game's own New Layout dialog offers Character too), and a refusal shows in yellow.
  Twin: tests/test_editpanel.lua "with five account layouts, New Layout still makes one"
- **The New Layout words are a format:** `HUD_EDIT_MODE_NEW_LAYOUT` is `"%s |cnPURE_GREEN_COLOR:New Layout|r"`,
  its `%s` the plus picture, `CreateAtlasMarkup("editmode-new-layout-plus")`
  (editmodelayoutmanagerutil.lua 7445295, `GetNewLayoutText`). Used raw it read "%s New Layout" (seen 17 Dec). File.
  Twin: tests/test_editpanel.lua "New Layout: no %s left in it"
- **The game moves its own frames on a switch,** in its handler of `EDIT_MODE_LAYOUTS_UPDATED`
  (`EditModeManagerFrame:UpdateLayoutInfo`). FamiliarPad never moves them itself: it keeps its own pieces'
  places per layout name and puts them back when that event says the layout changed, also after a switch
  made in the game's own Edit Mode. File.
  Twin: tests/test_editpanel.lua "the game's own switch is followed"
- **A sixth account layout is never kept, and nothing says so.** With five account layouts saved and a
  preset in use, Edit Mode's Save sent a "FamiliarPad" copy as a sixth: the game's
  `WTF\Account\<account>\edit-mode-cache-account.txt` still held the five and no FamiliarPad, and at the
  next login the preset was in use again (the author's game, 18 Dec: the bar went back after a `/reload`,
  log "layouts: Gamepad in use (was FamiliarPad), FamiliarPad's places put back"). Seen. The copy is now
  this character's when the account ones are full (the limit is per kind), and refused in the game's
  words when both are; and FamiliarPad keeps its saved places for the layout the game really has in use.
  Twin: tests/test_editreload.lua "after a /reload the bar is where it was put"
  Twin: tests/test_editreload.lua "the switch didn't land: the bar stays where it was put"
- **At most 5 layouts of a kind** (account and character each) (`Constants.EditModeConsts.EditModeMaxLayoutsPerType`); the game's words
  for the limit and for names are `HUD_EDIT_MODE_ERROR_MAX_ACCOUNT_LAYOUTS`, `HUD_EDIT_MODE_ERROR_ENTER_NAME`
  and `HUD_EDIT_MODE_ERROR_DUPLICATE_NAME`; `IsValidLayoutName` refuses an empty name. File.
  Twin: tests/test_editpanel.lua "five of each kind: no eleventh"
- **The game's ticks are account settings** (`C_EditMode.GetAccountSettings`, `SetAccountSetting`;
  `Enum.EditModeAccountSetting` ShowGrid 0 ... ShowSwingTimer 37). Ticking one in the game's window runs its
  mixin, and "Target and Focus" there calls `TargetUnit("player")` and `FocusUnit("player")`, which an
  add-on may not: FamiliarPad never calls the game's Edit Mode mixins or ticks the game's boxes. Its own ticks
  are its own (`FamiliarPadDB.layout.ticks`), each seeded once from the game's. File.
  Twin: tests/test_editmode.lua "the game's tick, kept"

- **The game's PartyFrame stays shown with no party;** only its member frames (MemberFrame1..4) hide
  (blizzard_unitframe/shared/partyframe.lua 7557038, InitializePartyMemberFrames). FamiliarPad counts it as on
  the screen only while a member frame shows, so an unticked Party Frames has no box out of a party (its box
  showed anyway, the author's game, 17 Dec). File and Seen.
  Twin: tests/test_editmode.lua "Party Frames unticked, no party: no box, though the game's PartyFrame is shown"
- **The game's Edit Mode has no world map piece:** `Enum.EditModeSystem` in Forever (BlizzardInterfaceResources,
  forever branch, LuaEnum.lua) runs ActionBar 0 to GamepadMainActionBar 30 with no map. File.
- **The world map is one of the game's UI panels:** `RegisterUIPanel(self, { area = "left", ... })` in
  blizzard_worldmap.lua 1983862, so the game's panel layout sets its points on each open and re-layout
  (`UpdateUIPanelPositions`, also from its Minimize and Maximize). FamiliarPad's World Map piece puts its middle
  back to the place after any SetPoint of the game's (a hook on the map's `SetPoint`) and on show. File; Unseen.
  Twin: tests/test_worldmapplace.lua "laid out again by the game: back at the place"
  Not known yet (Unseen): whether a place set by FamiliarPad's code taints the game's panel layout when a
  protected window opens beside the map in a fight (`/console taintLog 1`), and whether Forever's full map
  changes its scale (hooked anyway).
- **FamiliarPad's text box opened from the panel was drawn behind it** while both were FULLSCREEN_DIALOG (the
  overlay's children sit 40 to 120 levels up; `Raise` didn't lift it): the author's game, 17 Dec. Seen. The box
  is TOOLTIP now, and a name is asked in a one-line box (`UI.AskName`), not the paste box.
  Twin: tests/test_editpanel.lua "the name box is drawn over the panel and the overlay"
- **The game's Snap (its code calls it magnetism) snaps a frame to the screen and the grid by its sides
  or its middle, but to another frame only side against side** (one beside the other, or a corner),
  never middle to middle: `EditModeMagnetismManager` in editmodeutil.lua 7110228 (`GetTopLevelParentCheckPoints`,
  `GetMagneticFrameInfoOptions`). Its range is 8 pixels. Its guide is `MagnetismPreviewLineTemplate`: a red line
  (1, 0, 0), 1.5 pixels thick, from one side of the screen to the other (editmodetemplates.xml 7110230,
  editmodetemplates.lua 7110231). It runs on the game's own frames, so FamiliarPad can't use it: FamiliarPad
  snaps sides and middles to every other box itself and draws the same red line. File.
  Twin: tests/test_editsnap.lua "6 off: its left side lines up with the bar's left side"
- **CF.** Controller Forever 3.9.73's Edit Layout has no snapping.

Not known yet (Unseen; each is a line on the in-game list):

- whether the game's open Edit Mode window keeps a stale copy of the layouts after FamiliarPad adds,
  renames or deletes one (FamiliarPad does it only with its own Edit Mode open, where the game's is shut);
- whether a switch in a fight is refused by the game (FamiliarPad refuses it itself and waits);
- whether the red guide reads clearly over the game's frames and the boxes, and whether 10 is an easy
  range to stop in with the stick.

## Screen Layouts: what a layout keeps, and its code (18 Dec)

- **Choice.** A Screen Layout is one of the game's Edit Mode layouts plus what FamiliarPad keeps under its
  name: its own pieces' places (`layoutPlaces`), the Button Layout in use and the look settings
  (`screenLayouts`, Core/ScreenLayouts.lua). Switching keeps them for the layout left and puts back the new
  one's. Its code carries the game's pieces as C_EditMode's own layout numbers, not the game's layout text
  (`C_EditMode.ConvertLayoutInfoToString` is in Forever's API list but unseen in the game). Import adds an
  account layout through `C_EditMode.SaveLayouts` and `OnLayoutAdded`, never switched to, and fits every
  place to the screen: one nearer an edge than the middle keeps its distance from that edge.
  Twin: tests/test_screenlayouts.lua "switching back restores the first exactly"
  Twin: tests/test_screenlayouts.lua "Import changes no bind, ring or behaviour setting"
  Twin: tests/test_screenlayouts.lua "4: a place near the right edge keeps its distance from it (500 of 640 -> 820 of 960)"
- **Choice.** The layout in use and its records are the account's, a Button Layout pick each character's: a
  layout another character left in use (seen at a login, `layoutInUseBy`) keeps and puts back places and look
  only, never this character's pick. A ready-made Button Layout as it ships is carried by name, never copied.
  Twin: tests/test_screenlayouts.lua "a login: this character's Button Layout unchanged"
  Twin: tests/test_screenlayouts.lua "a ready-made Button Layout as it ships: named, nothing saved"
