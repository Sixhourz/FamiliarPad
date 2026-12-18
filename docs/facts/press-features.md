## Ground spells (Core/Ground.lua)

- **CF.** No game setting gives a ground spell in one press from the pad's buttons:
  `SpellTargeting` 2 puts the circle on the target and still waits for a second press, 1 and 3 only
  put the circle up, `GamePadCursorForTargeting` and `GamepadConstrainedGroundTargetEnabled` only
  move it (Controller Forever 3.9.68, `ControllerForever_Forms.lua` "Ground Spells", tried on a
  warlock 29 Oct).
- **CF.** The cast written twice in one press drops it on the target: `/cast
  [@target,harm,nodead] X; [@cursor] X` then `/cast [@target,harm,nodead] X` (the first line puts
  the circle on the target, the second drops it). A helpful one (Healing Rain) uses `exists` in place
  of `harm`. `/cast [@cursor] X` drops it at the crosshair in one press.
- **CF.** A thrown item (bomb, grenade) is the same with `/use`: `[@cursor]` throws it at the
  crosshair; the line twice at an enemy target throws it there (CF, 6 Nov; their 29 Oct note said a
  second `/use` never throws it, and was overtaken). An item's circle with nobody targeted, and Pet
  Move To's, can't be dropped by any macro (Blizzard stopped `/petmoveto [@cursor]` in 7.3.5): CF
  then arms a left click on the next press. FamiliarPad leaves both to the game.
- **CF.** A lower rank is cast by name with its rank, `Rain of Fire(Rank 2)`, and only when it is
  lower than the rank the game casts by that name (`C_Spell.GetSpellInfo(name).spellID`): a talent's
  version (Vanguard's Charge) can carry the same "Rank 1" as the old spell, and the name with that
  rank cast the old one (CF `castValue`, Forms.lua, 10-19). The rank is the one number in the
  subtext, in any language ("Rang 3"; CF 11-10). A name with brackets of its own gets `()` after it.
  FamiliarPad does this for a bind that holds only an id (a crossbar slot), and casts a bind that names
  its spell (a ring's slice) by name, as its own spell attribute does.
- **File.** `C_Spell.GetSpellSubtext` reads `""` until the game has loaded the spell's text;
  `C_Spell.IsSpellDataCached(id)` says whether it has, `C_Spell.RequestLoadSpellData(id)` asks, and
  `SPELL_TEXT_UPDATE` (spellID) / `SPELL_DATA_LOAD_RESULT` (spellID, success) say it came (all in
  Forever's lists, Ketho `forever`). CF doesn't wait (it rebuilds 2 s after login and after each
  fight). FamiliarPad leaves a spell whose text isn't loaded to the game's own two presses (which cast
  the bind's rank) and writes the buttons again out of a fight when the text arrives: never the
  highest rank by mistake.
- **Unseen.** Where the crosshair is for `[@cursor]` from the pad (the middle of the screen, or
  the game's pointer): the author's done test says.

## Double Tap (Core/DoubleTap.lua)

- **CF.** The game reads LT and RT themselves for its own trigger sets (Forever's crossbar
  modifiers), so the triggers' keys can be bound to an addon's button and the game's sets still work.
  CF binds each trigger with every modifier mix (`SHIFT-`, `CTRL-`, `ALT-` and their mixes) to its
  button, since LT may stand in for Shift (Controller Forever 3.9.68, `ControllerForever_TriggerHold.lua`
  "Double Tap", `ControllerForever_TriggerTap.lua`).
- **CF.** Secure code has no clock: the wait for the second press is counted by a state driver, one
  count each 0.2 s. Fast 2 counts (0.2 to 0.4 s), Normal 3, Slow 5. A tap: pressed and let go, nothing
  else pressed, not held past the hold time. The second press must be the same trigger, the other
  not held. Players complained when a trigger held for its own set, let go and pressed again soon
  after opened the Double Tap set: Fast is CF's default.
- **CF.** While a trigger's key is an addon's, the game's own idea of which set is held goes stale
  (`GamepadMode.IsLeftModifierDown`, its modifier callback, its own bar): it follows the trigger
  through the key's own binding (`GAMEPADLEFTMOD`). CF recorded "Bottom" for two seconds after the
  triggers were let go (10-11), so it shows the set and binds the buttons itself, asking the pad
  (`TriggerTap.lua`, setkeys and `cr-nb-bare`). FamiliarPad's bar asks the pad for such a trigger, and
  follows its button's press and release (`ns.TriggerDown`, `DOUBLE_TAP_TRIGGER`); before 11 Dec it
  waited on the game's callback and never moved (the author: "it can also prevent using the trigger
  normally").
- **FamiliarPad.** A mark never outlives its trigger: a press of a trigger that isn't a second press
  clears it, and so does the clock's next look (0.2 s) once the pad says that trigger is up. A
  second press's release lost to another bind left the mark up in the tests, and the next plain
  hold was the Double Tap set. Lua asks "is this trigger held" of one helper (`ns.TriggerHeld`);
  the game's bar in use (`GetActiveBar`) is not asked while a trigger's key is FamiliarPad's. Each press, release, wait and mark is in the recorder (`press` lines).
- **FamiliarPad.** The mark lives on the press header (`dtmark`); every taken button's press reads it
  first. While a switch is On the eight bar buttons and both stick clicks are FamiliarPad's, so every
  press is seen. The second press's own release is never a tap (a missed release once turned the
  next tap into a Double Tap in the tests).
- **File.** While a FamiliarPad screen has the pad (Quick Bind), the trigger buttons hear nothing: the
  window reads the pad itself on each look for the tap and the hold (`UI.DoubleTapWatch`).
- **Unseen.** With LT / RT bound to FamiliarPad's buttons: the game's own trigger sets, and LT as Shift
  (`GamePadEmulateShift`), still work. `/fpad check` has a Double Tap line and two steps.
- **Known limit.** Only FamiliarPad's own buttons end the wait for the second press. A press of a button
  the game keeps (View, Start when the Main Menu ring is off, the paddles, the shoulders with the
  game's own targeting) between a tap and the second press isn't seen: tap {lt}, that button, then
  {lt} inside the wait still opens the Double Tap set. The shoulders with FamiliarPad's own targeting
  (the default) and Start with the Main Menu ring are FamiliarPad's and do end it (`test_doubletap.lua`).
  FamiliarPad takes no more buttons for this (overseer, 11 Dec).

## Healer D-pad (Core/Healer.lua)

- **CF.** Controller Forever's "Heal Focus" (`ControllerForever_HealFocus.lua`, 3.9.68): the D-pad
  picks on a secure header, so it works in a fight. A pick runs `/cleartarget [help]` (an enemy target
  stays), or `/target <unit>` with Target Who You Pick. A state driver
  `[@target,help,nodead] friend; none` says when a living friend is targeted; a friend targeted after
  the pick wins over it again. A helpful spell goes to the friendly target, else the pick, else you.
  Helpful: never a form spell (`GetShapeshiftFormInfo`'s spells, Prowl, Stealth, Shadowform), a list
  of heal names, else `C_Spell.IsSpellHelpful`. Party frames: `PartyFrame.MemberFrame1..4`,
  `CompactPartyFrameMember1..5`, `PartyMemberFrame1..4`, the unit in `.displayedUnit`, `.unit` or
  the `unit` attribute. CF wrote on the game's own bar buttons once and backed out (taint, its 9 Nov
  note).
- **File.** In restricted code (`restrictedenvironment.lua`, fdid 7276832): `UnitExists`,
  `UnitIsDead`, `UnitPlayerOrPetInParty`, `PlayerCanAssist`, `PlayerInGroup()` ("party", "raid" or
  nil) and `SecureCmdOptionParse` can be called; the press reads them on each press.
- **FamiliarPad.** Never written on the game's buttons: the D-pad, and each button with a heal on any set
  (marked `<set>-help` out of a fight), are FamiliarPad's own while it is on, and those buttons carry the
  unit (`unit` attribute on the press). Off, nothing is taken. Bound as a special action (Healer
  {dpad}) the same buttons are taken while Off too, so the action can switch it on in a fight. Alone
  and in a raid every press is as Off. Picks: Up / Down next and previous member (empty places
  skipped), Left you, Right your focus if it is in the party.
- **FamiliarPad.** Targeting a second friend straight after a first doesn't change the driver's state, so
  it doesn't end a pick; the pick lets the friendly target go (`/cleartarget [help]`), so a friend
  targeted after a pick is always a change.
- **Known behaviour.** A dead friend targeted is "none" to the driver (`nodead`), so a resurrection
  goes to the pick (or you), not to the dead target. Picking the dead member with the D-pad works: a
  dead pick stays picked (overseer, 11 Dec).
- **Unseen.** All of it: the unit on FamiliarPad's buttons, `/cleartarget [help]` keeping an enemy, the
  driver, picking in a fight, the green edge on the game's party frames (and which of the three
  names Forever uses), the name over the D-pad. `/fpad check` has a Healer line and two steps.

## A slot's pressed look (UI/Bar.lua Bar.Press)

- **Seen.** In the game (18 Dec): Gryphon Row's D-pad Left now and then stayed smaller than its neighbours
  after a cast, until a /reload. A slot is drawn smaller and lower while its button is down, and put back on
  the release; a release that never reaches FamiliarPad (as the shoulders' can, 9 Dec) left it pressed. While
  any slot is pressed the pad is now asked ten times a second, and a button up by then, past Press Time, is
  let go. Twin: tests/test_barpresets.lua "up on the pad, its release lost: let go, its size back"
