<p align="center"><img src="docs/images/banner.png" alt="FamiliarPad" width="640"></p>

# FamiliarPad

A controller add-on for World of Warcraft: Forever (1.60.1, interface 16001). On CurseForge as
project 1870383 (beta). GPL-3.0.

**FamiliarPad extends WoW Forever's gamepad where Blizzard doesn't let you, while keeping it
familiar:** the same controller, the same bar, the same flows and look as Forever's own gamepad
mode, with what it can't do added on top.

**Beta.** Please report anything that doesn't work (see Reporting a problem below).

## Before you start

Turn on the game's own gamepad mode (Options › Controls › Gamepad). FamiliarPad works on top of
it and is off while it is off. Don't run it together with ConsolePort or Controller Forever.

## It starts as the game

On first load nothing changes: every button does what Forever's own gamepad does. The first launch
asks one thing, whether it found the right controller, then six short read-only pages show what
FamiliarPad adds (Skip any time); each thing is also said once, the first time you meet it (the bag,
the bank and mail, the nameplates, the spellbook, FamiliarPad's window). FamiliarPad only takes a
button you change; turning it off gives the game's binds back.

## What it adds

- **Change any button**, the face buttons too, on your real bar with Quick Bind: pick a button,
  move it, Unbind it, or Choose Action from the spellbook's own tabs. Every layer (LT, RT,
  LT + RT, LB, RB, LB + RB), a different action Out of Combat, and a Hold action. The
  spellbook's Bind opens Quick Bind with the spell in hand.
- **Rings**: hold a button, point the stick, let go. Paladin auras and blessings, warlock pets
  and stones and druid forms come ready made; make your own from spells, items, mounts and
  macros. Spellbook flyouts (Portals, Blessings) open as rings.
- **The bar** looks and changes layer like Forever's own, with a **cast ring on the crosshair**,
  a cast bar in the game's art, crosshair looks, and experience and reputation bars made for
  the pad.
- **Targeting** on the shoulders, and **Start Attack** per spell.
- **Bags**: the game's own bag in FamiliarPad's look, with an Item
  Menu (Quick Bind, Split Stack, Feed Pet, Destroy...), one press To Bank and Attach to mail,
  and Clean Up on a hold.
- **Chat**: a keyboard in the middle of the screen, quick phrases you can send in a fight, and
  **Hide Chat**: chat fades away while whispers show as toasts and loot, money and experience
  as short rows where chat was.
- **Immersion Mode**: one press fades chat, damage meters and the parts you pick for questing;
  one more brings them back.
- **Edit Mode for the pad**: move the game's pieces and FamiliarPad's with the sticks.
- **Profiles** per character and spec, which you can copy as text to share Binds that aren't spells, and the Button Layout, are shared by every character, as the game's key bindings are (Character Specific Keybindings keeps one character's own).

Everything is in **one window** (`/fpad`, or hold L3 + R3), driven with the pad, with the same
buttons on every page. Button names and pictures follow your controller: Xbox, PlayStation,
Switch Pro, Steam Deck, Steam Controller, Legion Go S and more.

## Reporting a problem

1. Type `/fpad debug`, then do what went wrong again.
2. Type `/fpad debug copy`, copy the box, and paste it in a GitHub issue (or a comment here)
   with your controller and what you expected.

Status: every part is built and passes its tests outside the game; parts are still being
seen in the game before the first beta upload. Run `/fpad check` first (below).

## Commands

| Command | What it does |
| --- | --- |
| `/fpad` | Opens the window (also Hold L3 + R3, or FamiliarPad in the game's Game Menu under Options, with FamiliarPad Edit Mode under it) (Keybindings, Rings, Targeting, Interface, Edit Mode, Camera and feel, Profiles, Help) |
| `/fpad setup` | The first-launch window: which controller (also Help › Run Setup Again) |
| `/fpad check` | Checks what FamiliarPad needs from the game and lists things to try with the pad; the results also go in the saved file |
| `/fpad edit` | Edit Mode for the pad |
| `/fpad bind` | Quick Bind: select, move and change buttons on your real bar, as the game's Edit Action Bars does (also Y / Triangle on Keybindings, and a special action) |
| `/fpad chat` | The chat keyboard (`/fpad chat reply`: on Whisper to the last whisper) |
| `/fpad profile save` | Saves the profile in use; `/fpad profile undo` undoes the last copy or reset |
| `/fpad perf` | What FamiliarPad costs each frame, from the game's profiler |
| `/fpad debug` | Records every layer for bug reports; `/fpad debug copy` shows it, `/fpad debug layout` checks for overlaps and cut-off text |

## First time in the game

0. The first login shows one window: is this your controller? Yes keeps it and goes on to six read-only pages of what FamiliarPad adds (Next, Back, Skip; Hide Chat's page hides and shows chat slowly, on a loop); the D-pad picks another; closing it changes nothing.
1. `/fpad check`. Any line starting with NO is something the game doesn't give FamiliarPad.
2. Try the steps it lists, and note any that didn't happen.
3. Copy the box (or send `WTF\Account\<account>\SavedVariables\FamiliarPad.lua`).

- Design and promises: the spec (linked in `docs/SPEC.md`) and the screen mockups.

## Tests

```
python -m pip install lupa
python tests/verify.py
```

They run FamiliarPad in a twin of the game, the author's private engine (ForeverTwin), with the
write guard and the layout check on. verify.py finds it at `$FOREVER_TWIN` or `../ForeverTwin` and
needs the commit pinned in `tests/TWIN_VERSION`; CI checks it out with a read-only token.

## Licence

GPL-3.0. FamiliarPad's own code only: no code is copied from Controller Forever or ConsolePort
(only ConsolePort's controller pictures, see Credits).
The ring core and the layout check come from the author's own addons (MiniPie, Hitlist).

## Credits

The controller pictures in `Media/Controllers` come from
[ConsolePort](https://github.com/seblindfors/ConsolePort) by Sebastian Lindfors, under the
Artistic License 2.0 (`Media/Controllers/LICENSE-ConsolePort.md`). The Legion Go S picture is made from
Lenovo's photo of the Legion Go 2 (`Media/Controllers/README.md`).
