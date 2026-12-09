# The CurseForge page

What goes on Padline's CurseForge project. The fields are filled in once when the project is
made; the description is pasted into the project's Description box (Markdown) and kept in step
with this file.

## Project fields

| Field | Value |
| --- | --- |
| Name | Padline |
| Game | World of Warcraft, flavour Forever (1.60.1) |
| Summary (one line, shown in search) | Play WoW: Forever with a controller: one simple window, Forever's own bar, rings, bags and chat made for the pad. |
| Main category | Action Bars (also: Combat, Bags & Inventory, Chat & Communication) |
| Licence | GNU General Public License version 3 (GPLv3) |
| Source | the GitHub repo, once it is public |
| Issues | the GitHub repo's Issues, once it is public |
| Logo | 400 x 400 PNG (still to make) |
| Screenshots | taken in the game once version 1 has been seen working there |
| Release type | Beta for 1.0.0-beta.N tags, Release for 1.0.0 |

## Description

Padline lets you play World of Warcraft: Forever with a controller, keeping the game's own
gamepad mode and adding what it lacks: per-button actions in and out of a fight, rings, an
Edit Mode made for handhelds, and bags and chat you can use with the stick.

**Beta.** Every part is built and tested outside the game; please report anything that
doesn't work (see Reporting a problem).

### Before you start

Turn on the game's own Gamepad setting: Options › Controls › Gamepad. Padline works on top of
it. (ConsolePort needs that setting off, so don't run both.)

### What it does

- **Starts as the game.** On first load nothing changes: every button does what Forever's
  own gamepad mode does. Padline only takes a button you change, and turning it off gives the
  game's binds back.
- **One window for everything** (`/padline`, or hold L3 + R3): Keybindings, Rings,
  Targeting, Interface, Edit Mode, Camera and feel, Profiles, Help. The same
  buttons work everywhere: A choose, B back, X clear, Y reset to default.
- **Keybindings** on your real bar: Quick Bind lights the bar up where it sits and works like
  the game's own Edit Action Bars (select a button, move it, Unbind, or Choose Action from a
  small list), on every layer: Button, LT, RT, LT + RT, LB, RB and LB + RB. And one list of
  everything you can bind, each with the button it is on. Each button can do something else
  Out of Combat, and can have a hold action. Button names follow your controller (Xbox,
  PlayStation, Switch Pro, Steam Deck, Steam Controller and more).
- **Binding from the spellbook** works the game's way (spell › Bind › press a button), with
  Padline's bar lighting up.
- **The on-screen bar** looks and changes layer like Forever's own, with every place, size and
  fade as a setting.
- **Rings**: hold a button, point the stick, let go. Paladin auras and blessings and warlock
  pets and stones come ready made; make your own from spells, items, mounts and macros.
- **Edit Mode for the pad**: move the game's pieces and Padline's with the sticks.
- **Bags**: one big row per item in groups, the game's tooltip beside it; at a vendor, sell
  junk and repair with one press each.
- **Chat**: a keyboard in the middle of the screen, plus a ring of quick phrases you can send
  in a fight.
- **Nameplates** with quest marks (kills and loot left) and controller-friendly start values;
  Put Back restores the game's own.
- **Profiles** per character and spec, which you can copy as text to share.

### Commands

| Command | What it does |
| --- | --- |
| `/padline` | Opens the window |
| `/padline check` | Checks what Padline needs from the game and lists things to try with the pad |
| `/padline edit` | Edit Mode for the pad |
| `/padline bags` | Padline's bags |
| `/padline chat` | The chat keyboard |
| `/padline debug` | Records what happens for a bug report; `/padline debug copy` shows it |

### Reporting a problem

1. Type `/padline debug`, then do what went wrong again.
2. Type `/padline debug copy`, copy the box, and paste it in a GitHub issue (or a comment
   here) with your controller and what you expected.

### Credits and licence

Padline is free software under the GPL-3.0. The controller pictures come from
[ConsolePort](https://github.com/seblindfors/ConsolePort) by Sebastian Lindfors, under the
Artistic License 2.0. No code is copied from other controller addons.
