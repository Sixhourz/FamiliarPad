## The game's window list (L2 / R2 between windows)

What makes a window one of the game's controller windows (the cursor, L2 / R2 between windows, B to
close), whether an add-on's window can join, and what taints. Read before any window of FamiliarPad's
joins the list, or before reading or touching `GamepadMode.FrameControlsManager` or `SmartNavigation`.
Files read at 1.60.1.71346 (13 Dec).

### How a window joins

- **File (framecontrolsmanager.lua 7375357).** The list is `FrameControlsManager.shownFrames`, kept in
  screen order left to right (`FrameLessThanCmp`, by each frame's scaled center; same x: top first).
  L2 / R2 are the set `FrameControlsManagerBindings` (`GAMEPAD_TRIGGER_LEFT` / `_RIGHT` ->
  `FocusPreviousFrame` / `FocusNextFrame`), on while a window has the controller. A window joins by
  `FrameShown(frame)`: the game does it itself for every `ShowUIPanel` window
  (`UIParentPanelManager.ShowUIPanel`), the combined bag (`ContainerFrame.OpenBag`) and menus
  (`MenuProxy.OnShow`); the file's own header says any other frame may call `FrameShown` from its OnShow
  and `FrameHidden` from its OnHide. Focus calls the frame's own `FocusGamepad` / `UnfocusGamepad` /
  `StartFocus` / `EndFocus` if it has them, and B calls its `SmartNavigationCloseHandler` (return true:
  handled), else clicks its `.CloseButton`.
- **File (securehelper.lua 8587058; Goldwright's notes date it to build 70707, 2 Nov).** `FrameShown`,
  `FrameHidden`, `HandlePopupShown` / `HandlePopupHide` are wrapped with `SecureHelper:WrapFunction`
  ("A lot of code calls into FrameShown. Try to keep taint away"). Called from add-on code, the call is
  passed through an attribute of the game's own frame `SmartNavigationSecureHelper` and runs as the
  game's, so the list entry is the game's; a function handed in is wrapped to run as the add-on's.
  The wrapper's check is `issecure() or not C_RestrictedActions.IsAddOnRestrictionActive(Combat)`:
  **in a fight an add-on's call is refused** ("Interface action blocked") and the list is unchanged.
  The same wrapper is on SmartNavigation's `HandlePanelOpen`, `RemovePanelInfo`, `RefreshButtonGroups`,
  `SelectFirstButton`, `SetTargetButtonForFrame`, `ShowCursor`, `HideCursor`, `SetWrapping`,
  `SetUseGridNavigation` (smartnavigation.lua 6188143), and every `SmartNavigation_Mark...` /
  `..._AddJumpNavigationOverride` writes its field through `SecureHelper:SetSecureValue` (utility.lua
  6188063, registered keys only). The focus calls on the frame go through `securecallfunction`, so the
  add-on's own `FocusGamepad`, `OnSmartNavSelect` and close handler run as the add-on's and stop there.

### What still taints (the edge cases)

- **File (6188063 `SmartNavigation_GetNavigationOverrideFrame`, 6188143 `Navigate`).** A jump override
  given as a *function* is called "intentionally not securecall wrapped": "If the override was a
  function, and it was registered from a tainted state, the return value is tainted (and intentionally
  not cleansed). Only allow this while out of combat." The cursor then goes to that tainted button and
  keeps it as `SmartNavigation.currentButton`, which the game's A, B and window-closing code read later.
  An override given as a frame is stored by the game and stays clean. Goldwright 0.7.15 (Gamepad.lua,
  `Gamepad.ScrollList`, `Steppable`, `Jump`) gives functions: its list scrolling, charts and fixed jumps.
- **File (7375357).** The manager's flag setters (`SkipFrameDeactivation`, `UseCustomNavigation`,
  `ReturnToPlayerControl`, `DisableFrameFocusPagingWhenFocused`, `DismissOnUnfocus`, `AddToFrameGroup`,
  `SkipGamepadAutoFocus`) are not wrapped: from add-on code they write the add-on's value onto the frame,
  and the manager reads those fields in its own focus code (`CheckForInputBinding` reads
  `disableFrameFocusPagingWhenFocused` just before it turns the L2 / R2 set on or off). Never call them,
  and never set those fields, from add-on code.
- **File (7375357).** A frame left in the list when a fight starts can't be taken out until it ends:
  hidden in the fight it stays listed, and the controller drives an invisible window. Goldwright takes
  its windows out on `ADDON_RESTRICTION_STATE_CHANGED` (Combat, Activating) and `PLAYER_REGEN_DISABLED`,
  and back in after.
- **File (6188143 `AttemptClose`).** With no close handler and no `.CloseButton`, B clicks the first
  shown button whose name has "CloseButton" in it, outside the taint barrier. Give every joined window
  a `SmartNavigationCloseHandler`.
- **BagPad 1.5.4 (Core/NativeBags.lua, MIT; facts only).** Creating a child frame inside an open window
  that has the cursor makes SmartNavigation rescan it from inside the add-on's call. BagPad makes its
  child frames at login only, and never calls the manager or SmartNavigation; it reads
  `isUIFocused`, `focusedFrame`, `shownFrames` and `SmartNavigation.currentButton` only.

- **Seen 14 Dec (the author's saved file, `/fpad listtest`).** Out of a fight a FamiliarPad window joined, the game gave it the controller (`FrameControlsManagerBindings` on top), {bottom} pressed its button, and it left as it closed. In a fight the game refused the join, for the test window and for Add-on Buttons. The game's controller values (45-52 read) stayed the game's at every step, in the fight too; no BLOCKED or FORBIDDEN line. Not yet seen: {lt} / {rt} away and back, the bag's test tab.
- **Unseen (the smoke test, main, 13 Dec).** `/fpad listtest` (UI/ListTest.lua, Game/List.lua) asks the game
  each of these in the author's game and logs `YES:` / `NO:` per step with `issecurevariable` reads of the
  manager, the pointer and the controls stack: a FamiliarPad window joining and leaving out of a fight, the
  cursor and {lt} / {rt} reaching it, one join tried in a fight, a Test Tab inside the game's bag pressed in
  and out of a fight, and an Alpha animation of FamiliarPad's own dimming bag cells in a fight.
  Twin: tests/test_listtest.lua "the join in the fight is refused, as the files say" (a stand-in manager:
  it shows the probe's steps, not the game's answer).

### Who does it

Goldwright, Controller Forever and FamiliarPad's own: [window-list-who.md](window-list-who.md).

### The FORBIDDEN lines blamed on Goldwright

- **Seen (Goldwright's own error log in its saved file, read 13 Dec).** `SetPreferredGamepadInteractTarget`
  9 Dec 7:00, 11 Dec 21:31 and 21:34, 12 Dec 18:09; `RunBinding` / `DescendStop` 11 Dec 21:31 (Cross
  dead, the 9:30 PM FamiliarPad log). The same three calls are blamed in the author's logs on
  TradeSkillMaster, GatherMate2, Tradebook, QuestieTrace and FamiliarPad (under its old name too) (GatherMate2 30+ times
  on 12 Dec, which never touches the controller code). The game names whichever add-on's value it met
  first; the blame moves between add-ons with the same signature, so Goldwright's window list use is
  **not shown** to be the cause. The call `SetPreferredGamepadInteractTarget` is the game's bar refreshing
  its Interact (`UpdateInteractIcons`, mainactionbarframe.lua 7050703), run a frame late through
  `RunNextFrame` (`C_Timer.After(0)`, functionutil.lua 5705368). **Not known yet:** what taints it; the
  game's own `taint.log` (`/console taintLog 1`) or a probe of `issecurevariable` on the values above
  would say.
- **File + Seen (the author's 6:40 PM CT log, 12 Dec, map opened in a fight).** Goldwright 0.7.15
  replaces the game's Lua error handler with its own (`seterrorhandler`, Diagnostics.lua 242-247), so
  every Lua error, the game's own included, runs Goldwright's code first. In the log a game error
  (BuffFrame.lua 1234, a secret value, "tainted by GatherMate2") brings up the game's error window;
  `ScriptErrorsFrame.lua:208` then fails "while execution tainted by 'Goldwright'", and each set the error
  window puts on the controls stack (`ScriptErrorsFrame_941` ...) is `BLOCKED SetOverrideBindingClick()
  (Goldwright)`: 316 lines. Goldwright's own log has the same 384 times on 12 Dec 8:58. TradeSkillMaster,
  the other add-on blamed for the Interact / Cross signature, replaces it too (LibTSMWoW Debug.lua);
  GatherMate2's blame comes from the world map in a fight. The Cross death of 11 Dec came under a second
  after a Lua error (FamiliarPad's bag hook) with the error window on: this path fits it. **Unproven**
  which value carries it, but it is not the window list. FamiliarPad never calls `seterrorhandler`.
- **File (framecontrolsmanager.lua 7375357, `SetUIFocusState`; unseen in the game).** When Select gives the pad
  back to the world with a window open, the manager keeps `focusedFrame` and `shownFrames` and only sets
  `isUIFocused` to false; a window opened meanwhile takes the pad back (`isUIFocused` true again). So
  `Game.WindowUp()` stays true while the world has the pad. Whether FamiliarPad should take its keys back then
  is not decided; nothing reads `isUIFocused` for it.
  Twin: tests/test_windowup_world.lua "Select gave the pad to the world: Game.WindowUp still says yes"
