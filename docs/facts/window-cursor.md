## The game's cursor in a window of FamiliarPad's own

What the game's controller cursor (SmartNavigation) would do in a window of FamiliarPad's, what an add-on may ask
of it, and what the author chose. Files read at 1.60.1.71346 (14 Dec): smartnavigation.lua 6188143, utility.lua
6188063, framecontrolsmanager.lua 7375357, securehelper.lua 8587058.

### The author's call (14 Dec)

- FamiliarPad's windows keep FamiliarPad's own navigation and don't join the window list. Joining works only out
  of a fight, so a window opened in one would need FamiliarPad's navigation anyway: two control styles that differ
  in edge cases read as a bug. `/fpad listtest` stays, to check again if the game ever takes a join in a fight.
- FamiliarPad may draw its own highlight on the picked row, like the game's gold one but plainly different, so
  nobody takes it for the game's own; it has an On / Off setting. Not built.

### For later: when the game takes a join in a fight (the author, 14 Dec)

Not now: no join and no L2 / R2 hook (in a fight the game's cursor stays drawn on its window, `HideCursor` is
refused, and {lt} / {rt} stop at the last window). The sign to watch: `/fpad listtest` after a game patch answers
`YES: fightjoin`. Then, for each window of FamiliarPad's, with one control style in and out of a fight:
- Join with `FrameShown` the frame after it shows, leave with `FrameHidden` as it hides; a `SmartNavigationCloseHandler`
  that goes Back a page and closes only on the first. Never a flag setter, never a function jump override.
- {lt} / {rt} become the game's between windows; FamiliarPad's tabs move to {lb} / {rb}, and sections are reached by
  {up} onto the rail and {dleft} / {dright} along it (the author's pick, 14 Dec).
- Value rows hold the cursor on {dleft} / {dright} (`Game.HoldSideways`) and change their value themselves.
- Build every row before the join (or let the `CreateFrame` hook rescan out of a fight); after a redraw that
  parents rows in, `Game.Rescan`; long lists as a pool of shown / hidden rows, or a real ScrollBox; `Game.PointAt`
  where a page puts the pick.
- X, Y, L3, View, R3 and Menu stay FamiliarPad's. FamiliarPad's own highlight follows `OnSmartNavSelect`.
- Dropped then: FamiliarPad's own D-pad walk and hold-repeat speed-up in those windows, and its {lt} / {rt} tabs.

### What the cursor does (File)

- **Only five things.** The D-pad moves to the nearest shown button by where it sits (`Navigate`, l.1472), on the
  press's release, repeating after 0.4 s every 0.2 s (`OnLoad`, `OnUpdate`); {bottom} clicks (`OnSmartNavClick`,
  else MouseDown / MouseUp); {right} asks the window's `SmartNavigationCloseHandler`; the right stick scrolls a real
  ScrollFrame / ScrollBox; {lt} / {rt} are the manager's (`FocusPreviousFrame` / `FocusNextFrame`: no wrap, false at
  either end). No meaning for any other button.
- **Its map** (`Utility.FindButtonGroups`) is every Button, EditBox or frame with OnMouseUp / OnMouseDown under the
  window, shown or not; a move skips the ones not visible (`IsButtonValid`). So a pool of rows hidden at the join is
  reached once shown, and a list drawn row by row stops at the last row drawn.
- **A child made in the window rescans it.** `SetupFrameHooks` post-hooks `CreateFrame`: a frame made with a parent
  runs `UpdateParent` -> `RefreshButtonGroups` for the window it is in. `SetParent` has no hook.
- **What an add-on may call, out of a fight only** (each `SecureHelper:WrapFunction`, runs as the game's, refused in
  a fight): `SetTargetButtonForFrame` (puts the cursor on a button), `SelectFirstButton`, `SelectTopLeftButton`,
  `RefreshButtonGroups`, `SetWrapping`, `SetUseGridNavigation`, `ShowCursor`, `HideCursor`. So the 12 Dec line in
  menus-bags.md that an add-on can call none of these is wrong for out of a fight; in a fight it holds.
- **Left / Right held on a row**: `SmartNavigation_AddIgnoreInputNavigationOverride(button, dir)` stores the value
  `true` through `SetSecureValue` (no function, so not the taint of a function jump).
- **The look**: atlas `gamepad-largecursor` on `Pointer.Icon.Cursor`, tinted `GAMEPAD_SMARTNAV_CURSOR_COLOR`
  (`GAMEPAD_SMARTNAV_TARGETING_CURSOR_COLOR` while a spell is targeting), pointing at the button's left edge, an
  `IntroAnim` as it shows, and the button's own highlight locked (`SetHighlightLocked`).

### L2 / R2 without joining (File; unproven in the game)

- The manager's {lt} / {rt} set is on only while a listed window has the pad. While FamiliarPad's window takes the
  pad's buttons (`EnableGamePadButton`, its own press handler), no game set sees them, the game's focus stays on its
  window, and its cursor stays drawn there: hiding it is `HideCursor`, refused in a fight.
- A post-hook (`hooksecurefunc`) on the manager's `FocusNextFrame` / `FocusPreviousFrame` would only watch: it runs
  as FamiliarPad's after the game's code, and changes nothing. Taking the pad back from FamiliarPad's window needs no
  call (its frame lets go of the buttons). Controller Forever post-hooks `FrameShown` / `FrameHidden` the same way.

### Seen and unseen

- The 14 Dec `/fpad listtest` run (join, focus, {bottom}, leave out of a fight; refused in one): window-list.md.
- **Unseen.** The cursor steps added 14 Dec (hear, passon, sideways, point, pool, rescan).
  Twin: tests/test_listtest.lua "a button shown after the join is reached: it was in the map, hidden"
