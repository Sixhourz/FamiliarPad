## The game's controls stack takes the pad keys back

- **File (inputbindingmanager.lua 6236301, inputbuttonbinding.lua 6236300, 1.60.1).** A game
  window, Edit Mode, the map or a pop-up puts its own set of keys on top of the game's core set
  (`GamepadSharedUtility.InputBindingManager:AddBindingSet`, each key a priority
  `SetOverrideBindingClick` on UIParent). When the set goes, `RemoveSet` binds the keys it still held
  again: from a set under it with that key, else the core set, else an empty low-priority bind
  (`ClearBindings`: the whole core set; the engine's stack does the same): newest of all, so it wins over FamiliarPad's priority
  binds, and the game's empty bar button takes the press (`CLICK :LeftButton` in the log).
- **Seen (the author's 3:20 PM log, 11 Dec).** After Edit Mode closed, and earlier after the map,
  every face button and the D-pad went to `CLICK :LeftButton` until a reload; Start and the
  shoulders, which no game set had taken, stayed FamiliarPad's. The same nameless clicks are in the
  9, 10 and 11 Dec logs.
  Twin: tests/test_gamestack.lua "the frame after: Cross is FamiliarPad's again".
- **Controller Forever (ControllerForever_Binds.lua).** Post-hooks on `AddBindingSet`,
  `RemoveSet` and `ClearBindings`; once the stack changed, its binds go back on top, but never
  over a key a game set still holds.
- **FamiliarPad (Core/Press.lua `ns.WatchGameStack`).** Post-hooks on `RemoveSet` and
  `ClearBindings`; the frame after, if only the core set is up, `ns.ApplyBinds` sets every
  FamiliarPad bind again (log: "the game's own controls let go"). In a fight it waits for the end.
  Seen working in the author's 10:45 PM log (11 Dec): FamiliarPad's binds back 12 to 14 ms after each
  set went (216.761 after the bag, 437.115, 443.121).
  Since 18 Dec (/fpad perf: 15 to 24 ms each), with no re-bind waiting, no Hold press kept and no rule's macro
  edited, it only writes every key claim again (`KeyOwner.PutBack`, log "keys put back"); unseen in the game.
  Twin: tests/test_gamestack.lua "nothing waiting to change: the keys are put back with no re-bind".
- **File (bindingsetfactory.lua 7320237).** `CLICK :LeftButton` on a face button is a game
  *blocker*, not the game's Interact: `BindingGroupMixin:BlockKeys` is `AddButtonBinding(key, "")`.
  Three game sets block Square: `FrameControlsManagerFallthroughCatcherBindings` (a window has
  the pad: a `ShowUIPanel` window, or an add-on's window listed with `FrameShown`,
  framecontrolsmanager.lua 7375357), `GamepadHudModeGeneralBindings` (HUD Mode, 8126914) and
  the bar's `bindingModeModified` / `editModeModified` (actionbareditframe.lua 7050698). The
  game's Interact is its bar's `topBar.Right.ActionButton1`, pressed through the core set.
- **File (mainactionbarframe.lua 7050703).** The bar runs `UpdateInteractIcons` from its
  core-binding listener (`UpdateActionBarFocusedState`), so the log's "game drew its Interact"
  also marks each moment a game set went on or off.
- **The gate's way out (12 Dec, the author ~1:15 AM: in a party, Options on the game's party frames,
  Leave Party, and FamiliarPad's buttons never came back; not in a saved log).** The one gate
  (`ns.GameStackBusy`, 6063d29) waited while any set was up. A set the game leaves up after its
  window went (no `RemoveSet`) kept it shut for good. Now a set counts as busy only while a window
  of the game's is shown (`GamepadMode.FrameControlsManager.focusedFrame` or any of its
  `shownFrames`, `PopupHandler.visiblePopups`, `EditModeManagerFrame`, `GamepadActionBarEditFrame`,
  `GamepadHudMode`, `GamepadRadial`), or for 2 s after it is first seen (a window on its way). After
  that FamiliarPad takes its keys back and logs "gate: the game's set ... stuck". `/fpad fix` takes
  the keys back at once, out of a fight. SEEN (the author, 12 Dec 8:45 AM): after Leave Party by the drawer
  the buttons came back by themselves, "broke for a second". That second was the 2 s ceiling and the
  2 s look. Now (same day): a set whose window was seen shown and is gone 0.2 s is left behind and
  taken back then ("gate: ... its window gone"); the 2 s grace is only for a set no window was ever
  seen with; the gate looks every 0.1 s while it waits. Unproven: which set the drawer leaves up.
  Twin: tests/test_gamestack.lua "its window gone a fifth of a second: Cross is FamiliarPad's again, no gap to feel".
- **Open (11 Dec 10:45 PM log).** 0.3 to 0.9 s after FamiliarPad's window closed, a set blocking
  Square came on for 3 to 6 s, with no game window logged. The recorder now names every set going
  on and off and the window the game gives the pad to ("the game's controls: set on ..."), so the
  next log says which.

## The game's own L3 and R3 (Auto Run, ping)

- **Seen.** the author's game: L3 auto runs and R3 pings (a tap pings, a hold opens the ping wheel), with
  no add-on. His recorder (his saved file, 11 Dec) reads `PADLSTICK now: (nothing) · game's
  own: (nothing)`: these keys are bound by the game's controller binding context, which
  `GetBindingAction` doesn't show. So FamiliarPad lists them from what is known (`ns.GAME_FACE.l3`,
  `.r3`), as it lists A's Jump.
- **File.** `TOGGLEPINGSYSTEM` is a plain binding in context `GamepadModeInGameCore`
  (blizzard_gamepad/bindings.xml, fdid 6188183, lines 10-12): `GamepadMode.TogglePingSystem(keystate
  == "down")` (holdbindings.lua 6904397, lines 297-310). The keyboard's ping key is
  `TOGGLEPINGLISTENER`, `runOnUp`, `C_Ping.TogglePingListener(keystate == "down")` (blizzard_pingui
  bindings.xml 7937887, lines 3-5); the wheel comes up after `PingRadialKeyDownDuration` held, and
  a release before that is the contextual ping (blizzard_pingui.lua 5279556, lines 154-198). The
  ping frames are the game's secure ones (`C_PingSecure`): no add-on code can start a ping.
- **File.** `InputFunctionBindingButton_<KEY>` exists only for a key a binding set gives a function
  (inputfunctionbinding.lua 7333321, lines 10-25 and 45-50). No set gives one for ping or auto run:
  the stick clicks' only function bindings are Center Camera / Flip Camera under the HUD modifier
  (6856499, lines 216-217) and the radial wheel's Cancel (gamepadradial.lua 8131543, line 503). So no
  game button can be clicked down and up for them.
- **FamiliarPad.** Both need the key itself, press and release: a button holding Auto Run
  (`TOGGLEAUTORUN`) or Ping (`TOGGLEPINGLISTENER`) has its key bound straight to that command
  (`ns.StraightKey`, Core/Press.lua), but only where nothing else needs the key: no Hold, no Button
  rules, no Out of Combat action of another kind, and nothing on any other set of that button, of
  FamiliarPad's or in a crossbar slot (a key bound straight does the same with a trigger held). So the
  stick clicks and the paddles, never a face button or the D-pad. Elsewhere Ping is one press of
  `/ping` (no wheel) and Auto Run runs `/fpad autorun`, which says why. **CF** binds the ping key
  straight too (`ControllerForever_RuleBar.lua`, "Ping Wheel"), and found `TOGGLEPINGSYSTEM` from an
  add-on took A (11-10); FamiliarPad leaves the game's own R3 alone instead.
- **Seen (the author, 12 Dec, v1 checklist row 1).** A tap of his Ping pinged, a hold opened no wheel. His
  Ping is on RB + R3 (his 9:00 AM saved file, `key PADRSTICK ... [RB] Ping`), a set of a button with
  other actions, so it was the `/ping` fallback: no wheel by design, and nothing said so.
- **CF** (3.9.68, `ControllerForever_RuleBar.lua`, "Ping Wheel" and its hold notes ~11057-11100): on a
  hold page the ping key is bound to `TOGGLEPINGLISTENER` while the page's shoulder is held, from its
  secure code; the wheel comes up 0.15 s into a hold; the key's release ends the ping
  (`PingListenerFrame:TogglePingListener(false)`), and a release landing on a key bound again while held
  goes to the new binding (CF relies on it to keep the wheel open after the key is let go).
- **File.** A snippet's frame handle can `SetBinding(priority, key, command)` and `ClearBinding(key)`
  (restrictedframes.lua, fdid 7276835, lines 537-569: override bindings owned by that frame).
- **FamiliarPad (12 Dec).** Ping on LB's or RB's set, with no Hold or rules there: that shoulder's own
  press binds the key to `TOGGLEPINGLISTENER` (owner: the shoulder's button) when no trigger and not the
  other shoulder is held, and its release clears it (`ns.ShoulderPing`, PRESS `padline-pingkey`). The
  recorder logs `ping: ...` at each re-bind and `/fpad check` has a Ping line that says which way each
  one went, "no wheel" where it is the `/ping` fallback.
- **Unseen.** That the wheel opens on a hold of the straight key with the pad and the stick picks; that
  letting go of RB before R3 leaves the wheel up (CF's notes say the release then lands on FamiliarPad's
  button, so the game's listener stays on, as CF's hold button does); that `TOGGLEAUTORUN` bound to a
  paddle runs.

## View on a PlayStation pad, and the back buttons

- **File.** The game's own button prompts draw `gamepad-ps-touchpad-*` for `GAMEPAD_MENU_LEFT` on a
  PlayStation pad (inputicontexture.lua, fdid 7009739 at 1.60.1.71346, lines 402-406), and
  `GAMEPAD_MENU_LEFT = "PADBACK"` (gamepadconstants.lua 7320238, line 35). The prompt set has only
  three middle keys: `PADBACK` (the touchpad), `PADFORWARD` (Options, `gamepad-ps-menu-*`) and
  `CENTERBUTTON` (the PS button). So on a DualShock or DualSense FamiliarPad's {view} is the touchpad,
  as the game says it: its name is Touchpad (it said Create until 12 Dec).
- **File.** The back buttons are `PADPADDLE1` to `PADPADDLE4` (FamiliarPad's p1 to p4). The game has no
  prompt picture for them in any set (inputicontexture.lua lists none). FamiliarPad shows them on a
  Deck or Steam Controller, and on any pad once the game's pad state (`C_GamePad.GetDeviceMappedState`,
  read ten times a second) has had one down: `ns.NotePaddles`, kept for the account.
- **Unseen.** That a DualSense's Create button reaches the game at all (it isn't in the prompt set),
  and that an Elite's paddles come in as `PADPADDLE1`-`4`.
