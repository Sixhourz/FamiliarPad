## Hiding the game's chat (Hide Chat, Core/ChatHide)

From Forever Chat Toggle 0.13.1 (commit 6c93039), the author's own add-on, seen by him in play since November
(its README and code; the author, 12 Dec: "pretty flawless"). Not yet seen inside FamiliarPad.

- **The one written exception to the windows rule above** (the author, 12 Dec 1:23 AM CT; CLAUDE.md rule 11).
  Hide Chat calls `Hide()` / `Show()` on the game's chat frames, tabs, button frames, edit boxes, the dock,
  the menu, channel, voice and social buttons and the alert frame, Forever Chat Toggle's way. Chat windows
  are not `ShowUIPanel` windows; what the rule guards against is the focus manager running as the add-on's
  code, and the guards below keep it from ever running: Forever Chat Toggle hides chat only while the
  manager is not tracking it, and waits otherwise.
- **No hide while busy.** Never while a chat edit box has focus, a chat frame is in
  `GamepadMode.FrameControlsManager.shownFrames` (read with `rawget`), or `SettingsPanel` is shown; the
  hide is retried every 0.05 s. A fade-out already running pauses the same way.
- **A pad-opened chat box can stay marked as typing (seen in game, the author's log 16 Dec).** In Forever
  the chat box stays shown after it loses focus. Right after login `ChatFrame1EditBox` was marked as opened
  with the pad (`GP.BeginComposition`), lost focus, and with the box still shown the mark never ended:
  the typing reveal was renewed every tick and no hide went through (the guide's Hide Chat page, Immersion
  Mode, Toggle Chat), with the game's window list empty. Now the mark ends once the box has had no focus
  and no chat frame is in `shownFrames` for 1 s; a focus loss while the game holds chat in that list keeps
  it (the author's OK, 16 Dec 12:10 AM CT). Twin: tests/test_chathide.lua "a pad-opened chat box with no
  focus, chat out of the window list: no longer typing".
- **Protected frames** are not changed in a fight; they are caught up on `PLAYER_REGEN_ENABLED`.
- **Reveal While Typing off, controller UI on:** the edit box's focus is left alone (`ClearFocus` runs
  the focus manager).
- **Read, never call.** `InputUtil.IsGamepadUIEnabled`, `SmartNavigation:GetCurrentButton` / `IsShown`,
  and the focus manager's lists by `rawget`. Any call into them from add-on code taints them.
  verify.py fails a call in `Core/ChatHide` (focus manager, other SmartNavigation methods, the binding
  stack, `ChatFrameUtil.OpenChat`, `ChatEdit_ActivateChat`, tab switches, `ShowUIPanel` / `HideUIPanel`).
- **Tab switch vs a typed /target.** The game's chat tab switch writes `SELECTED_CHAT_FRAME`, which the chat
  box reads on Enter; done from an add-on, a typed `/target` or `/cast` there is then blocked. So a toast
  click only reveals chat for a time, and never switches tab or opens the chat box.
- **Item windows from a feed row.** `SetItemRef` opens the item's windows through `ShowUIPanel`, which the
  focus manager follows: with the controller UI on, a feed row click opens nothing (hovering still shows the
  tooltip).
- **Settings rows taint the cursor.** Blizzard's Settings rows drawn from an add-on's data write the
  controller cursor's bookkeeping onto them; closing Settings with the pad then ran the focus code tainted
  and froze the game (Forever Chat Toggle 0.7.1 and 0.8.0). FamiliarPad's settings live in its own window,
  never in Blizzard's Settings.
- **The "AddOn blocked" pop-up loop.** With the controller UI on, the game's "AddOn blocked" pop-up
  re-triggers itself through the focus manager until the client freezes. Hide Chat replaces
  `GameEvent.HandleAddonActionForbidden` (a field on the game's table, not a new global) while the
  controller UI is on: one chat line and a log line instead, for every add-on. Without the controller UI the
  game's pop-up shows as usual. Not done while Forever Chat Toggle is loaded (it has its own).
- **The suspend loop.** The focus manager's chain of suspended frames (`topSuspendedFrame` ->
  `unsuspendToFrame`) can loop on itself; `UnsuspendAllFrames` then never returns and the game freezes at
  the next menu or pop-up (Forever Chat Toggle 0.7.1). Watched once a second, read-only: a loop shows chat
  for 20 s with a line asking for `/reload`.
- **Both add-ons on.** Two engines would re-hide what the other showed. With Forever Chat Toggle loaded
  (`C_AddOns.IsAddOnLoaded("ForeverChatToggle")` at FamiliarPad's login, after every add-on has loaded),
  Hide Chat makes no frame and no hook; Toggle Chat calls `ForeverChatToggle_Toggle()`.
- **Gamepad mode off.** Hide Chat sleeps (the author's pick, 14 Dec 9:14 AM CT, "Everything off"; it replaces
  FamiliarPad's 12 Dec call to keep it running). Chat comes back by the engine's own reveal: a reveal "for now"
  (a lease, as a toast's click or typing gives) that doesn't run out, so the choice to hide is kept and chat
  is never left hidden with no button; the Chat Button goes; the feed and toasts go as chat shows; after a
  second nothing ticks; /fpad chat and Toggle Chat say FamiliarPad is off. No guard changes: the reveal goes
  through Apply and the fader as any reveal does. Gamepad mode on: the lease ends, chat hides again if it was
  hidden. A login with it off starts nothing (the engine starts the first time it is on). With Forever Chat
  Toggle's own engine running, none of this starts. Twin: tests/test_chathide.lua "Gamepad mode off: chat shows".
  While asleep the engine hears no event, so its sleep does their work: off in a fight, a protected chat frame
  shows at the fight's end (ns.WhenSafe, as its PLAYER_REGEN_ENABLED would); the group's hide is kept for a reload
  at sleep (as its PLAYER_LOGOUT would); started late (first on after a login with it off) it gets the world pass
  it missed (group, kept session, chat windows). Typing while asleep leaves nothing behind. Twin:
  tests/test_chathide.lua "Gamepad mode off in a fight: a protected chat frame shows at the fight's end",
  "Gamepad mode off in a group: the group's hide kept for a reload", tests/test_chathide_padoff.lua "first on
  after a login with it off: the group is read at once".

## Fading the game's parts (Immersion Mode, Core/Immersion.lua)

- Controller Forever 3.9.68 "Safer Fades" (ControllerForever_Skins.lua, skins.fadeMaker; facts only): an Alpha animation
  in a group owned by the add-on's own frame, SetTarget(the game's region), duration 3600 s, looping, from = to = the
  alpha. Nothing is set on the game's frame; stopping the group puts it back. FamiliarPad steps from / to over 0.3 s out
  and 0.2 s in. UNSEEN: whether a changed from / to takes effect on a playing group, and an add-on's animation on a
  protected game frame in a fight (FamiliarPad waits for the fight's end there).
- CF's "Hide / Show the UI" is the game's SetUIVisibility(not UIParent:IsShown()) (ControllerForever_Command.lua): the
  whole UI, FamiliarPad's bar too, so not used.
- The game's damage meter: Blizzard_DamageMeter (fdid 7419026), frame DamageMeter on UIParent, shown or hidden by
  itself on PLAYER_IN_COMBAT_CHANGED from its Edit Mode Visibility (Always, In Combat, In Group, Hidden).
- SEEN 12 Dec (the author's Start Immersion): UIParent's children include forbidden frames; calling GetName (or any
  method but IsForbidden) on one errors "Attempt to access forbidden object from code tainted by an AddOn". Each Apply
  errored, the error window counted as a game window, which made Apply run again: an error loop, with FORBIDDEN
  SetPreferredGamepadInteractTarget blamed on FamiliarPad meanwhile. Every frame walk checks IsForbidden first (Im.Usable).
  Twin: tests/test_immersion.lua "a forbidden frame is left alone (no error)".
- Other add-ons' windows are found as named children of UIParent whose global issecurevariable(name) says an add-on
  set (false, the add-on's folder name). UNSEEN in Forever: /fpad check's second Immersion line says what it answers.
- Floating Combat Text over targets = CVar floatingCombatTextCombatDamage; friendly players' names =
  UnitNameFriendlyPlayerName. Saved per character before Immersion turns them off, put back when it ends.
