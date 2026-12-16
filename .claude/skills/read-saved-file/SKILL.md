---
name: read-saved-file
description: Read FamiliarPad's saved files from the author's PC (settings, the log lines, binds) to find out what happened in the game. Use when he reports something from an in-game test.
---
# Read the saved files from the PC

What the game saw is in FamiliarPad's saved files; read them before guessing at a cause.

1. **Reach the PC with folder access** (read only), not Remote Control. The approved folder is the
   game's `_forever_\WTF\Account\<ACCOUNT>\SavedVariables`; `list_devices` shows its exact path.
2. **The files.**
   - Account file `SavedVariables\FamiliarPad.lua`: settings and the log lines.
   - Character file `<ACCOUNT>\<realm>\<character>\SavedVariables\FamiliarPad.lua`: binds.
   - The game writes them only at logout or `/reload`: ask for a `/reload` if the times don't match.
3. **Keep a copy** in the project's shared files, `/mnt/project-files/FamiliarPad/ingame-<date>/`,
   named by the time, so other threads read the same thing.
4. **Reading the log.**
   - The login "state" lines list each pad key and what it does
     (`key PAD1 ... now: CLICK FamiliarPadButton1`).
   - `game bar: shown alpha N`: 0 means FamiliarPad's bar is in place, 1 the game's bar shows.
   - Each line starts with the seconds since login: line them up with what he says he did.
5. **Close it properly.** The cause goes in its `docs/facts/` file; an in-game failure is closed with
   a twin test that fails without the fix (CLAUDE.md, "Working with the author").
