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
- **The game moves its own frames on a switch,** in its handler of `EDIT_MODE_LAYOUTS_UPDATED`
  (`EditModeManagerFrame:UpdateLayoutInfo`). FamiliarPad never moves them itself: it keeps its own pieces'
  places per layout name and puts them back when that event says the layout changed, also after a switch
  made in the game's own Edit Mode. File.
  Twin: tests/test_editpanel.lua "the game's own switch is followed"
- **At most 5 layouts of a kind** (`Constants.EditModeConsts.EditModeMaxLayoutsPerType`); the game's words
  for the limit and for names are `HUD_EDIT_MODE_ERROR_MAX_ACCOUNT_LAYOUTS`, `HUD_EDIT_MODE_ERROR_ENTER_NAME`
  and `HUD_EDIT_MODE_ERROR_DUPLICATE_NAME`; `IsValidLayoutName` refuses an empty name. File.
  Twin: tests/test_editpanel.lua "no sixth"
- **The game's ticks are account settings** (`C_EditMode.GetAccountSettings`, `SetAccountSetting`;
  `Enum.EditModeAccountSetting` ShowGrid 0 ... ShowSwingTimer 37). Ticking one in the game's window runs its
  mixin, and "Target and Focus" there calls `TargetUnit("player")` and `FocusUnit("player")`, which an
  add-on may not: FamiliarPad never calls the game's Edit Mode mixins or ticks the game's boxes. Its own ticks
  are its own (`FamiliarPadDB.layout.ticks`), each seeded once from the game's. File.
  Twin: tests/test_editmode.lua "the game's tick, kept"

Not known yet (Unseen; each is a line on the in-game list):

- whether the game's open Edit Mode window keeps a stale copy of the layouts after FamiliarPad adds,
  renames or deletes one (FamiliarPad does it only with its own Edit Mode open, where the game's is shut);
- whether a switch in a fight is refused by the game (FamiliarPad refuses it itself and waits).
