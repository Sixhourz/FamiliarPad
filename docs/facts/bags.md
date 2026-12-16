## Bags

- **File.** The game's hint row under a window (`InputPromptLegends`, `inputlegendpromptgroup.lua`
  fdid 6220154, 1.60.1.71346): a container (`legend.promptContainerFrame`) with the ground
  `gamepad-footer-slot-bg` and an edge `gamepad-footer-slot-frameneutral` (`-framefocused`,
  `-frameenabled` when focused), its prompts 10 in from the edges and 15 apart in one row
  (`LEGEND_BACKGROUND_PADDING`, `STANDARD_PROMPT_PADDING`); each prompt is a frame of the game's
  template `InputPromptOneIconWithTextTemplate` (two buttons: `...TwoIconWithText...`;
  `inputprompts.xml` fdid 6217054): the button's glyph (24), 4, the words in `GameFontNormal`;
  `SetPromptInputIconKey(n, key)` and `SetPromptText(text)` size it. Kept in `legend.promptFrames`
  by template name + keys + divider (`StandardOneIconPAD3SLASH` is Square), each with `.template`.
  A disabled prompt's words are at alpha 0.5. FamiliarPad's To Bank / To Bags / Attach draws the
  row again from these templates, in the game's order, and makes the game's container clear
  (`UI/BagMoves.lua`). (Unseen in the game: that row.)
- **File.** The game's bind window (`blizzard_gamepadactionbars/actionbareditframe.lua` fdid 7050698,
  `SetUpInfoFrameFooters`) hangs such a row from its box with `GamepadSharedUtility.CreatePromptedBindingFooter`
  (`promptedbindingfooter.lua` fdid 7419447, `ApplyInputLegendAttachment`): the legend's TOPLEFT on the
  box's BOTTOMLEFT, offset 0, 0; with `OVERFLOW_TYPE.WRAP` it is as wide as the box and wraps, rows 11
  apart. Its prompts go in `KEYS_IN_SORT_ORDER`: face bottom, face left, face top, D-pad, menu, shoulders,
  sticks, triggers, face right (Back) last. One helper draws this row for FamiliarPad (`UI/HintRow.lua`):
  the bank prompts and Quick Bind's tab under its box. (Unseen in the game: Quick Bind's tab.)
- **File.** With the game's Gamepad mode on, `ToggleAllBags` goes straight to the combined bag
  frame (`containerframe.lua`); the backpack button's click calls `ToggleBag(0)`; the vendor's
  window calls `OpenAllBags(self)` and later `CloseAllBags(self)`, which only closes bags that
  window opened. Every bag frame says `ContainerFrame.OpenBag` / `CloseBag` on `EventRegistry`
  as it shows and hides.
- **Read.** Bagnon (Wildpants `features/autoDisplay.lua`) replaces nine of the game's bag
  functions with its own and calls the original only when its frame didn't handle it.
  Controller Forever leaves the game's bags open underneath, faded, and follows the
  `EventRegistry` messages. FamiliarPad's own bag window used to close the game's bags after
  their toggle; since 12 Dec the bag is the game's own and FamiliarPad only dresses it.
- **The game's bag, dressed (UI/GameBags.lua; `containerframe.lua` 5613773 / `.xml` 5613972 and
  `smartnavigation.lua` 6188143 at 1.60.1.71346).** With the pad the bag is always
  `ContainerFrameCombinedBags` (`PortraitFrameFlatTemplate`: `NineSlice`, `Bg`, `TitleContainer`,
  the portrait, which is also the bag menu button; `CountContainer.Count` shows "(free)" with the
  pad; `MoneyFrame`). `UpdateContainerFrameAnchors` sets its scale (`GetContainerScale`) and pins
  it bottom right on every open, so a place of one's own is set after it (a post-hook, as BagPad
  1.5.4 does, MIT; read for facts). Its cells are `ContainerFrameItemButtonTemplate` (`IconBorder`
  quality, `IconQuestTexture`, `JunkIcon` only at a vendor, `NewItemTexture`, the button's
  `NormalTexture` edge); `UpdateItems` draws them on every change. The pointer
  (`SmartNavigation:SelectButton`) locks the button's highlight and runs its OnEnter, so a hooked
  OnEnter knows the pointer's cell. `FocusGamepad` / `UnfocusGamepad` show and hide the bag's own
  `gamepadFooter`: it shows while the bag has the controller. BagPad's rules kept: the game's art
  is faded with SetAlpha, never hidden; FamiliarPad's frame is made at login and takes no mouse.
  Moving or sizing the bag in a fight is refused (its cells are secure): it waits.
- **File.** The combined bag's layout (`containerframe.lua` 5613773, `ContainerFrameCombinedBagsMixin`):
  10 columns (`GetColumns`), items 37 with 5 between (`ITEM_SPACING_X` / `_Y`), width 10 items + 15;
  with the pad, rows for the bags' slots plus `NUM_CONTAINER_FRAMES` (the bag buttons), height the rows
  + 63 + the money row + 12; the grid fills `BottomRightToTopLeft` from the money frame's top right, so
  the top row is the short one. FamiliarPad's Edit Mode sample of the bag (`GameBags.Sample`) draws
  this layout on its own frame with the player's items read from `C_Container`; the game's bag is never
  opened for it. (Unseen in the game: the sample.)
- **The bag's footer is not a frame (the author's run, 11 Dec 9:28 PM).** `bag.gamepadFooter` is made by
  `GamepadSharedUtility.CreatePromptedBindingFooter` (`promptedbindingfooter.lua`, fdid 7419447):
  `CreateAndInitFromMixin(PromptedBindingFooterMixin, ...)`, a plain table. No `IsShown`, no
  scripts; its shown state is the field `isShown`, set by `ShowAndActivateBindings` /
  `HideAndDeactivateBindings`, which the bag's `FocusGamepad` / `UnfocusGamepad` call. FamiliarPad
  called `IsShown` on it: an error on every open, inside its post-hook on the bag's `Update`. The
  bag's focus is now read from post-hooks on `FocusGamepad` / `UnfocusGamepad`.
- **An error in a post-hook runs inside the game's call.** `hooksecurefunc` calls the hook from the
  game's own call, so an error there stops the game's code that called the hooked function. Every
  hook of FamiliarPad's goes through `ns.Hook` / `ns.HookScript` (Core/Log.lua), which catch the
  error, log it with its stack and show it on the next frame; verify.py fails a bare
  `hooksecurefunc`. Controller Forever wraps each of its bag hooks in `pcall` the same way
  (`ControllerForever_Skins.lua`, `skins.applyBags`).
- **The action bar's glow and focus art (the author's /fpad check, 11 Dec 9:30 PM).** The atlas tables list
  `gamepad-actionbar-glow-*-c60` and `-focus-bg-*-c60`, but the game at 1.60.1.71346 has none of the
  four. The game's own button draws `gamepad-actionbar-focus-bg-circ` / `-square` at the button's
  size and `gamepad-actionbar-fx-circglw` / `-fx-squareglw` 4 / 5 wider each side
  (`actionbarbutton.xml`, fdid 7050712): FamiliarPad uses those.
- Reaching the bag's portrait (the bag menu: Clean Up, Manage Bag) with the pad (File: containerframe.lua 5613773
  l.3558 `SmartNavPanelInfoAdded`): the only way is `SmartNavigation_AddBidirectionalJumpNavigationOverride(
  GamepadBagBar:GetBagButton(BACKPACK_CONTAINER), UP, self.PortraitButton)`, so Up from the backpack's picture, and
  only while the portrait passes `IsButtonValid` (visible, valid rect; smartnavigation.lua l.1522). Up from an item
  only walks or wraps its column. Unseen: the author, 12 Dec 6:31 PM, could not reach it (many Up presses at a
  vendor); his log could not say which button the pointer was on. The recorder now writes, after each press while a
  game window has the pad, "pointer after that press: shown / hidden · on <button> · bag open / closed · its
  portrait can be reached / is not visible". In the same log a window with no name ("213aa3b13c0") took the pad
  twice just after the vendor opened; FamiliarPad registers no window with the game's controls, so it is the
  game's or another add-on's, and the recorder now writes such a window's kind, parent and size.
- Circle in the bag at a vendor (Seen in the log, 12 Dec 6:29 PM): the pad went back to MerchantFrame and the next
  R2 did not move to the bag. Unseen: whether the bag had closed (the game's Back) or only lost the pad.
- At a vendor the bag menu is the game's own block (File: containerframe.lua 5613773 l.3139-3149):
  `Gamepad_IsOpenBagDropdownContextActionValid` is false while `MerchantFrame:IsShown()` (the same
  `Gamepad_IsItemUseBlocked` that makes Square sell), so Clean Up Bags and Manage Bag can't be opened there.
- Seen 12 Dec 6:54 PM (the author's log, main 2a580b4): vendor open, Sell All Junk, R2: the pad goes to the bag and
  the pointer lands on `GamepadBackpackButton`, then Right, Down, Right, Left, Left all leave it there; Circle
  closes the bag ("bag closed") and the pad is the vendor's. A pointer that stays put on every direction means the
  bag's grid gave no next button (`GetButtonInDirectionGrid` l.1399: an empty grid returns the same button). Cause
  unproven, and whether the game does this with FamiliarPad off is unseen. The recorder's line now also says
  "walks <window>, grid n columns n buttons, this button in it / NOT in it" (`Game.PointerPanel`).

- **What runs on each move of the bag's pointer (File: `promptedbindingfooter.lua` fdid 7419447,
  `containerframe.lua` 5613773, `smartnavigation.lua` 6188143; the author's log, 16 Dec 5:41 AM UTC).**
  `SelectButton` runs the old cell's `FocusExit` and the new one's `FocusEnter` (its OnEnter: the item tooltip,
  `GameTooltip:SetBagItem`, the comparison tooltips, so every tooltip add-on's hook), then fires
  `SelectedButtonUpdated`; the bag's footer listens and `Refresh`es, which takes its binding set off the stack and
  puts a new one on (`RefreshBindingGroup`: the counter in `ContainerFrameCombinedBagsFooter_N` goes up by one a
  move). The cell's `UpdateTooltip` (its OnUpdate) runs again about every 0.2 s while the pointer rests. The bag's
  own `Update` does not run on a move. FamiliarPad's share of a move: the stack hook twice (UI/GameBind.lua's keys,
  the item menu, the bank row; the recorder with Debug on), the pointer glow, the Target Tooltip's look on
  GameTooltip's show and hide. Immersion's look for new windows (every child of UIParent) now waits while the
  pointer is up. Whose time a slow move is: the recorder's "while ... has the pad: Most time now" line
  (`C_AddOnProfiler.GetTopKAddOnsForMetric`). Not seen in the game yet.
  Twin: tests/test_immersion.lua "pointer up for 6.5 s: UIParent's children are never walked",
  tests/test_record.lua "a game window up 12 s: the ranking written every 5 s".
