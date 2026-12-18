## Rezzing a dead friend

How a rez finds its target with a controller, and what Controller Forever does. See also
[controller-interact.md](controller-interact.md).

- **File.** With Gamepad on the game holds `SoftTargetFriend` at 0 on its temp layer, and sets
  `TargetAutoFriend` and `TargetAutoEnemy` to 1 (`blizzard_gamepad/core.lua`, fdid 6188365,
  `SetupCVarsForInputMode`). So there is no soft friend to cast at. **Seen**: the author's log of 12 Dec
  has `SoftTargetFriend=0`.
- **File.** `TargetAutoFriend` is the engine's "Auto-Target from your single target helpful spells"
  (Ketho's `forever` CVars list). `autoSelfCast` ("cast on you if you don't have a valid target") can't
  help a rez: you aren't dead.
- **File.** The game's own Lua targets something for a cast only for a harmful spell with no target or a
  dead one (`targetlogic.lua`, fdid 6856499, `OnAbilityUsed`: `TargetUnit("softenemy")`). Nothing in the
  game's Lua picks a dead friend: a helpful cast with no usable target is the engine's (the hand cursor,
  `SpellIsTargeting()`, or its own `TargetAutoFriend` pick).
- **File.** The game's friendly targeting: L1 tap `TargetNearestFriend(false)` (`targetlogic.lua`), which
  passes over the dead (Seen: the author, 12 Dec); L1 + D-pad party 1 to 4 targets the party member,
  dead or not.
- **CF.** Controller Forever 3.9.69 has "Rez Radar" (`ControllerForever_RezRadar.lua`): one bind; each
  press rezzes the next dead player (party, raid, target, nameplates) with the class's rez by name.
  Healers first, then tanks; not released before ghosts; skips `UnitHasIncomingResurrection`, offline,
  out of range, just rezzed (65 s). Out of a fight Lua aims a secure button; in a fight the button asks
  `[@partyN,dead]` at the press. Off at first. It draws no plate of its own.
- **Unseen.** Which way the game chose when the author's Redemption with no target reached a dead player
  (12 Dec). The debug log now says it: `cast sent <id> · on the target / someone else / nobody`, and
  `spell waits for a pick (the game's hand cursor)`. Twin: tests/test_press.lua "a cast not on the target says so"
- **Unseen.** FamiliarPad's Rez Prompt (12 Dec, `Core/Rez.lua`) rests on: `C_Spell.IsSpellInRange(name, unit)`
  answering for a dead party member's body, `UnitHasIncomingResurrection` in Forever's list, and a press
  snippet reading `UnitIsDead(unit)` (restrictedenvironment.lua, file 7276832, lists it). Its plate log lines
  (`rez plate ... on <bind>`, `rez aims at partyN`) tell in the game.
  Twin: tests/test_rez.lua "on Thrallina (3)"
- **Seen (the author's /fpad perf, 18 Dec).** Each plate's tick made every other plate ask again, and the
  rez's and Player Options' asks walk every button: Rez Prompt 0.03 to 0.19 ms a frame with nobody dead,
  1.38 ms for the plates with a player targeted. Now the rez's watch and Player Options' look keep their
  pick for the plate (`ns.RezShown`, `ns.OptionsShown`), the rez looks for a dead player before the
  button, and REZ_TICK goes only on a change; unseen in the game.
  Twin: tests/test_rez.lua "nobody dead: the buttons aren't walked, by the watch or by another plate's tick";
  tests/test_options.lua "the other plates' ticks don't walk the buttons again".
