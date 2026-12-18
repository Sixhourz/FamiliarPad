## The lifecycle's order: what comes when (for a later builder)

How `Core/Lifecycle.lua` orders a part's life against the game's events, and why. What the game does is
marked with where it is known; the rest is FamiliarPad's own order, held by the twin test named on it. The
rule is CLAUDE.md rule 14; the mode itself is [gamepad-mode.md](gamepad-mode.md).

- **A fight's start comes before the lockdown.** `PLAYER_REGEN_DISABLED` fires while protected calls still
  work, so the owner closes every screen (newest opened first, but a "stays" one), hides every keys frame and
  puts the sleepers to sleep there; the fight's end is `PLAYER_REGEN_ENABLED`, after the lockdown lifts.
  Known from add-on practice on the modern game (`InCombatLockdown()` is still false in its handlers), not
  seen in Forever's own files or game; the twin plays it so (`MOCK.EnterCombat` fires it before the lockdown).
  Twin: tests/test_parts_fight.lua "a fight starts: the sleeping parts go off at once (before the lockdown), reverse load order"
- **Sleepers go off in reverse load order and wake in load order**, each through its own queue slot
  (`ns.SafeSlot`, kind secure), once, if still wanted; Gamepad mode off turns parts off in the same reverse
  order.
  Twin: tests/test_parts_fight.lua "the fight's end: on again, once, in load order"
- **Before the login every part is off** (but an always part): the game sends events before `PLAYER_LOGIN`
  (`EDIT_MODE_LAYOUTS_UPDATED`, seen 18 Dec), and none may reach a part before the mode is known
  ([gamepad-mode.md](gamepad-mode.md)). A login with the mode on is then the same as off to on.
  Twin: tests/test_padoff_prelogin.lua "the game's layouts sent before the login: no part heard them"
- **Off to on is the login's order:** parts on, each missed `PLAYER_LOGIN` handler (once ever), each missed
  `PLAYER_ENTERING_WORLD` handler (with the last arguments), then Setup (once, out of a fight) and Enable, in
  load order. No other event is replayed: a part with a cache refreshes it in Enable.
  Twin: tests/test_parts_order.lua "logged in with Gamepad mode off: the part is off"
- **The first on after a login with the mode off, in a fight, waits whole for the fight's end** (the login
  handlers it replays may make protected calls). Later ons in a fight go at once.
  Twin: tests/test_first_on_fight.lua "Gamepad mode on in a fight, the first since the login: FamiliarPad stays off"
- **A login in a fight (a /reload in one)** starts the sleepers asleep, and Setup waits for the fight's end.
  Twin: tests/test_parts_reload.lua "the sleeping part starts asleep"

Twin-only, unseen in the game (each a line on the in-game list):

- the fight's start before the lockdown, as above;
- whether an add-on's login code may make protected calls in a /reload in a fight (the twin's write guard
  stops Core/Press.lua's state driver there; tests/test_parts_reload.lua lets that one through);
- whether Gamepad mode can change in a fight at all (the hold above is built for it).
