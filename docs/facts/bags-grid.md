## The bag's pointer grid and the bags' column

- **File.** The bag walks as a grid (`containerframe.lua` 5613773, `SmartNavPanelInfoAdded` l.3558:
  `SetUseGridNavigation`, `SetWrapping`, `SetGridHeightCompensation`; `smartnavigation.lua` 6188143 at
  1.60.1.71309). `UpdateGrid` (l.1332) takes the window's buttons (smart navigation utility 6188063,
  `FindButtons` / `CanFocusFrame` l.263-336: every Button or EditBox, or frame with OnMouseUp / OnMouseDown,
  under the window, kept when `IsButtonValid`: visible, a rectangle, not ignored) and makes one column per
  exact centre X, each top to bottom. `GetButtonInDirectionGrid` (l.1399) steps in it; with height
  compensation the row index is moved by the difference in column heights, so columns of different heights
  line up from the bottom; off an edge it wraps (Up to the column's bottom, Left off the first column to the
  last). A jump override (`SmartNavigation_AddBidirectionalJumpNavigationOverride`) is taken before the grid:
  the bag's only one is Up from the backpack's picture to the bag menu button.
- **Seen** (the author's log, 16 Dec 5:41 AM UTC, main 87e3d44): with the bag open the grid has "10 columns
  69 buttons": the bag menu button and the search box make no column of it.
- **File.** With the pad the game lays each worn bag's picture (`GamepadBagBar:GetBagButton(bag)`, read through
  `Game.BagPicture`) out in the grid with the slots (`UpdateItemLayout` l.1080: one list, sorted by bag, the
  picture after its bag's slots, `AnchorUtil.GridLayout` `BottomRightToTopLeft`, ten a row), so each bag's
  picture is in front of its slots in reading order and the backpack's is the top row's first. Square on a
  picture folds the bag (`Gamepad_ToggleCollapseBag` l.3345 sets `isCollapsed` and lays the bag out again);
  L1 / R1 put the pointer on the next or last bag's picture (`Gamepad_SetCursorToBag` l.3355).
- **CF.** Controller Forever's Bag Skin moves the bag's pieces inside a post-hook on the bag's
  `UpdateItemLayout`, at once with the pad, "before the game builds its cursor grid from where the slots are"
  (`ControllerForever_Skins.lua` 3.9.73, `packCombined`); it keeps the game's own points to put back, and
  waits for the end of a fight (the slots are secure). It once had the portrait as a column of its own at
  the grid's far left: row ends jumped to it.
- **Built 16 Dec (Unseen): Bags On The Side** (UI/GameBags.lua, Interface › Bags, On to start). In the same
  post-hook FamiliarPad puts the slots on the grid's squares in the game's order with the pictures left out,
  and the pictures in one column left of the bag, bottom-aligned with the grid's rows (so the height
  compensation lines each picture up with its row), in a frame of the bag's own metal. Every picture stays the
  game's button. Off, Look Off or Gamepad mode off: every piece back on the game's own points. In a fight
  the game's layout stands until it ends (`ns.WhenSafe "bag side"`). Unseen in the game: the in-game check is
  the recorder's line "grid 11 columns" with the bag open.
  Twin: tests/test_bagside.lua "eleven columns: the bags' and the ten of slots",
  tests/test_bagside.lua "every slot and every bag reached from the backpack with the D-pad",
  tests/test_bagside.lua "laid out in a fight: the game's own grid, the pictures in it".
- **A nine-slice narrower than its corners draws inside out** (seen in the game 17 Dec, screenshot: the
  column's first frame, the game's `GenericMetal`, whose corner `UI-Frame-GenericMetal-Corner` is 166 x 166,
  on a column 55 wide: its edges ran far out above and below the column). `NineSliceUtil` anchors each edge
  between its two corners, so when the corners' parts inside the frame (atlas size plus the layout's x / y)
  are wider or taller together than the frame, the edges get a negative size and are drawn stretched the
  wrong way. Fix (17 Dec, unseen): the column uses the bag's own metal (`ButtonFrameTemplateNoPortrait`, the
  bag's `HeldBagLayout` without its portrait corner) on a frame of its own anchored to the column on all
  sides and scaled down until the corners fit (`GameBags.SideArtScale`, read from `C_Texture.GetAtlasInfo`).
  Twin: tests/test_bagside.lua "the column's metal is shrunk until its corners fit its width".
