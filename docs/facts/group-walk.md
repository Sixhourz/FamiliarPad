## Walk Group Frames (Core/GroupWalk.lua)

- **File (1.60.1.71346).** The game's L1 walk is all its own Lua: holding L1 shows the friendly
  targeting bar (`blizzard_gamepadactionbars/targetactionbars/friendlytargetingactionbar.lua`
  8419625), whose `RefreshGroupTargeting` in a group, unless `GamepadUsePartyTargeting` is on in a
  party, sets its D-pad to `SmartNavigation.NavigateLeft/Up/Right/Down` and calls
  `RaidTargetingFreeSelection:SetActive(true)` (`raidtargetdpad.lua` 6856500), which starts
  `GroupTargeting` (`grouptargeting.lua` 6856505) on `CompactRaidFrameContainer` in a raid, else
  `CompactPartyFrame`: the pointer with grid navigation and wrapping, starting on the target's
  frame, else the top-left one; each step `Click()`s the frame (targets its unit), or only
  highlights it with `GamepadRaidTargetingHoverMode`. The bar's hide stops it. With
  `GamepadUsePartyTargeting` in a party, the D-pad is party1 up, party2 right, party3 down,
  party4 left. Opening any game window (`FrameControlsManager`, 7375357) stops it too.
- **Why FamiliarPad walks on its own.** Starting `GroupTargeting` or `SmartNavigation` from add-on code
  would taint the pointer every game window uses. So the walk is FamiliarPad's: the press header
  holds the steps, the D-pad's press picks the next unit and runs `/target <unit>`, as Healer
  {dpad} moves its pick. A snippet can't ask where a frame is, nor `UnitIsUnit`
  (`restrictedenvironment.lua` 7276832: UnitExists, UnitIsDead, UnitIsGhost,
  UnitPlayerOrPetInParty/Raid, PlayerCanAttack/Assist, PlayerInGroup, GetGamePadState), so the
  steps are worked out of a fight from the shown frames' `unit`, centre and size, and the walk
  starts where it last stopped rather than on the target's frame. Secure frames don't move in a
  fight, so the steps hold through one; a member who leaves in a fight is skipped
  (`UnitExists`). The member frames carry `frame.unit` (`CompactUnitFrame_SetUnit`;
  `compactpartyframe.lua` 7557034 `RefreshMembers`: player then party1-4, or raid1-5 in a raid).
- **CF.** Controller Forever has no group walk of its own; it makes the game's L1 prompt clear
  (`inputLegend:SetAlpha(0)` and an `OnShow` hook, on roster changes and a second later;
  Skins.lua), never hides or rewires it. FamiliarPad does the same while it holds L1.
- **The walk's own hold (the author, 13 Dec).** {lb} held is a set of the player's in FamiliarPad, so the
  game's way (the D-pad walks while {lb} alone is held) can't be the default: a spell put on {lb} + D-pad
  would change the walk, or the walk would take the D-pad from the set. A press's set is read from what
  is held at that moment, a trigger before a shoulder (`Core/Press.lua` `PRESS`: `lt`, `rt`, then `lb`,
  `rb`), with no order between them, and {lt} / {rt} are never buttons. So on no button the walk's held
  button is {lb} on {lt}'s set: {lt} + {lb} both held, the D-pad walks (`ns.GroupWalkHold`, the switch
  Targeting › Targeting Options › Walk Group Frames, On at first, with FamiliarPad's targeting only).
  {lb} pressed after {lt} still does what is bound on {lt} + {lb} (a class ring by default for
  some classes: it reads the stick, never the D-pad); {lt} pressed after {lb} fires nothing. The
  special action on a button moves the hold to that button.
  Twin: tests/test_groupwalk.lua "LT + LB held: Down starts at the group's first", "and the walk on LT + LB is as it was".
- **File (71346): the {lb} picture under the group frames.** `raidtargetdpad.lua` (6856500)
  `SetupFooter`: one prompted binding, `GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_SHOULDER_LEFT,
  nil, "")` (the key, no handler, no words), visibility `ALWAYS`, with the condition `CanUseFocusButton`
  (no game window shown and only the core binding set active), in a
  `CreatePromptedBindingFooter(self, "RaidTargetingFooter")`. `UpdateVisibility` hangs the footer from
  `CompactRaidFrameContainer` in a raid, else `CompactPartyFrame`, and shows it only in a group in a
  raid or with raid-style party frames; its `inputLegend` goes to strata MEDIUM. While the game's walk
  runs it is hidden and `GroupTargeting`'s own footer shows instead (`grouptargeting.lua` 6856505
  `SetupFooters`: `GAMEPAD_DPAD` "Select" and `GAMEPAD_SHOULDER_LEFT` `GROUP_TARGETING_CLOSE`). The key
  is fixed in the game's code: the picture can't name another button without writing in the game's
  prompted binding (its private controller code, rule 13).
- **The walk's own hint (the author, 14 Dec: the picture should say the walk's real buttons; shown
  wherever the walk works).** The game's picture stays clear, as before. `UI/WalkHint.lua` hangs a row
  of FamiliarPad's in the game's look (`UI.HintRow`) the game's way, its TOPLEFT on the BOTTOMLEFT of
  the game's frame the walked frames are in (`ns.GroupWalkRoot`: the raid container, the raid-style
  party frames, else `PartyFrame`), strata MEDIUM. It says the hold from `ns.GroupWalkPlace()`
  ({lt} + {lb}, or the special action's set and button) and, while the hold is down
  (`ns.GroupWalkHeld`, the pad's own state, looked at five times a second), {dpad} and the game's
  `ACTION_LABEL_SELECT`. Hidden alone, with the walk off, with no frame of the game's shown and
  while a game window is open (`Game.WindowUp`). Nothing of the game's is written.
  Twin: tests/test_walkhint.lua "it names the walk's own hold", "2. both held: the D-pad selects, in the game's word".
- **Unseen in game:** the walk itself, in a fight, the prompt cleared, the {lt} + {lb} hold, and the hint (where it sits under the plain party frames above all).
