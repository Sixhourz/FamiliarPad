# FamiliarPad

FamiliarPad extends WoW Forever's gamepad where Blizzard doesn't let you, while keeping function, behavior, flows and look familiar to someone coming from Forever's own gamepad, from the controller to the interface.

A simpler controller addon for World of Warcraft: Forever (1.60.1, interface 16001). One
consistent window you drive with the pad, an on-screen bar that changes layer the way
Forever's own does, rings, an Edit Mode made for handhelds, bags and chat.

Status: every part of version 1 is built and passes its tests outside the game. Nothing has
been seen in the game yet: run `/fpad check` first (below).

Needs the game's own Gamepad setting on (Options › Controls › Gamepad). With it off, FamiliarPad
is off too: no bar, no buttons taken, no windows; the game is as it is without FamiliarPad. Turn
it on again and everything is back.

## Commands

| Command | What it does |
| --- | --- |
| `/fpad` | Opens the window (also Hold L3 + R3, or FamiliarPad in the game's Game Menu under Options, with FamiliarPad Edit Mode under it) (Keybindings, Rings, Targeting, Interface, Edit Mode, Camera and feel, Profiles, Help) |
| `/fpad setup` | The setup guide (also Help › Run Setup Again) |
| `/fpad check` | Checks what FamiliarPad needs from the game and lists fourteen things to try with the pad; the results also go in the saved file |
| `/fpad edit` | Edit Mode for the pad |
| `/fpad bind` | Quick Bind: select, move and change buttons on your real bar, as the game's Edit Action Bars does (also Y / Triangle on Keybindings, and a special action) |
| `/fpad bags` | FamiliarPad's bags (the game's bag button opens them too) |
| `/fpad chat` | The chat keyboard (`/fpad chat reply`: on Whisper to the last whisper) |
| `/fpad profile save` | Saves the profile in use; `/fpad profile undo` undoes the last copy or reset |
| `/fpad perf` | What FamiliarPad costs each frame, from the game's profiler |
| `/fpad debug` | Records every layer for bug reports; `/fpad debug copy` shows it, `/fpad debug layout` checks for overlaps and cut-off text |

## First time in the game

0. `/fpad` opens the setup guide the first time: Default (one press) or Custom (three pages); closing it changes nothing.
1. `/fpad check`. Any line starting with NO is something the game doesn't give FamiliarPad.
2. Try the thirteen steps it lists, and note any that didn't happen.
3. Copy the box (or send `WTF\Account\<account>\SavedVariables\FamiliarPad.lua`).

- Design and promises: the spec (linked in `docs/SPEC.md`) and the screen mockups.

## Tests

```
python -m pip install lupa
python tests/verify.py
```

They run FamiliarPad in a stand-in for the game (taken from Hitlist), with the layout check on.

## Licence

GPL-3.0. FamiliarPad's own code only: no code is copied from Controller Forever or ConsolePort
(only ConsolePort's controller pictures, see Credits).
The ring core and the layout check come from the author's own addons (MiniPie, Hitlist).

## Credits

The controller pictures in `Media/Controllers` come from
[ConsolePort](https://github.com/seblindfors/ConsolePort) by Sebastian Lindfors, under the
Artistic License 2.0 (`Media/Controllers/LICENSE-ConsolePort.md`).
