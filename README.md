# Padline

A simpler controller addon for World of Warcraft: Forever (1.60.1, interface 16001). One
consistent window you drive with the pad, an on-screen bar that changes layer the way
Forever's own does, rings, an Edit Mode made for handhelds, bags and chat.

Status: being built. Nothing has been seen in the game yet.

- Design and promises: the spec (linked in `docs/SPEC.md`) and the screen mockups.
- `/padline` opens the window; `/padline debug` records every layer for bug reports;
  `/padline debug layout` checks what is showing for overlaps and cut-off text.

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
