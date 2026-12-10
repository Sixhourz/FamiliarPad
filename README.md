# Padline

A simpler controller addon for World of Warcraft: Forever (1.60.1, interface 16001). One
consistent window you drive with the pad, an on-screen bar that changes layer the way
Forever's own does, rings, an Edit Mode made for handhelds, bags and chat.

Status: every part of version 1 is built and passes its tests outside the game. Nothing has
been seen in the game yet: run `/padline check` first (below).

Needs the game's own Gamepad setting on (Options › Controls › Gamepad). With it off, Padline
is off too: no bar, no buttons taken, no windows; the game is as it is without Padline. Turn
it on again and everything is back.

## Commands

| Command | What it does |
| --- | --- |
| `/padline` | Opens the window (also Hold L3 + R3, or Padline in the game's Game Menu under Options, with Padline Edit Mode under it) (Keybindings, Rings, Targeting, Interface, Edit Mode, Camera and feel, Profiles, Help) |
| `/padline setup` | The setup guide (also Help › Run Setup Again) |
| `/padline check` | Checks what Padline needs from the game and lists fourteen things to try with the pad; the results also go in the saved file |
| `/padline edit` | Edit Mode for the pad |
| `/padline bind` | Quick Bind: select, move and change buttons on your real bar, as the game's Edit Action Bars does (also Y / Triangle on Keybindings, and a special action) |
| `/padline bags` | Padline's bags (the game's bag button opens them too) |
| `/padline chat` | The chat keyboard (`/padline chat reply`: on Whisper to the last whisper) |
| `/padline profile save` | Saves the profile in use; `/padline profile undo` undoes the last copy or reset |
| `/padline perf` | What Padline costs each frame, from the game's profiler |
| `/padline debug` | Records every layer for bug reports; `/padline debug copy` shows it, `/padline debug layout` checks for overlaps and cut-off text |

## First time in the game

0. `/padline` opens the setup guide the first time: Default (one press) or Custom (three pages); closing it changes nothing.
1. `/padline check`. Any line starting with NO is something the game doesn't give Padline.
2. Try the thirteen steps it lists, and note any that didn't happen.
3. Copy the box (or send `WTF\Account\<account>\SavedVariables\Padline.lua`).

- Design and promises: the spec (linked in `docs/SPEC.md`) and the screen mockups.

## Tests

```
python -m pip install lupa
python tests/verify.py
```

They run Padline in a stand-in for the game (taken from Hitlist), with the layout check on.

## Licence

GPL-3.0. Padline's own code only: no code is copied from Controller Forever or ConsolePort
(only ConsolePort's controller pictures, see Credits).
The ring core and the layout check come from the author's own addons (MiniPie, Hitlist).

## Credits

The controller pictures in `Media/Controllers` come from
[ConsolePort](https://github.com/seblindfors/ConsolePort) by Sebastian Lindfors, under the
Artistic License 2.0 (`Media/Controllers/LICENSE-ConsolePort.md`).
