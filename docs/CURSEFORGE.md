# The CurseForge page

What goes on FamiliarPad's CurseForge project. The fields are filled in once when the project is
made; the Description section below is pasted into the project's Description box (Markdown) and
kept in step with this file.

## Project fields

| Field | Value |
| --- | --- |
| Project id | 1870383 (in FamiliarPad.toc) |
| Name | FamiliarPad |
| Game | World of Warcraft, flavour Forever (1.60.1) |
| Summary (one line, shown in search) | Do more with WoW Forever's gamepad: bind every button, add action rings and better targeting, all in the game's own look. |
| Main category | Action Bars (also: HUDs, Bags & Inventory, Combat, Chat & Communication) |
| Licence | GNU General Public License version 3 (GPLv3); sharing outside CurseForge allowed |
| Source | the GitHub repo, once it is public |
| Issues | the GitHub repo's Issues, once it is public |
| Logo | 400 x 400 PNG, the wheel and controller (project files `Padline/icon-sketches/round7/logo-icon-400.png`) (OLD_NAME_OK: a folder name) |
| Screenshots | taken in the game and framed with `tools/frame_shot.py`: shot list and steps in `docs/SCREENSHOTS.md` |
| Release type | set by the tag: `v0.1.0-beta`, `v1.0.0-beta.1` upload a Beta, `v1.0.0` a Release (`.github/workflows/release.yml`) |

## Screenshots

The current shot list, how to take each one and how they are framed are in `docs/SCREENSHOTS.md`.
The five below were the first picks.

Taken in the game at 1920 x 1080, UI scale as played, the PlayStation or Xbox pictures, no other
add-ons' windows in view, a character name that is not the author's. Each line names the mockup
board (drawn from the build) that shows what to frame. Real shots only: a mockup on a download
page would show players something the game doesn't draw.

| # | What | Frame it like board | Caption |
| --- | --- | --- | --- |
| 1 | Out in the world, the bar and the cast ring on the crosshair, mid-cast | Hud, CastRing | Forever's own bar and pad, with a cast ring on the crosshair |
| 2 | Quick Bind open on the bar, a spell in hand, the prompt tab under the box | QuickBindTab | Change any button on your real bar, the face buttons too |
| 3 | A ring open, the stick on a slice | OnScreenRings | Rings: hold a button, point the stick, let go |
| 4 | The bag open, the Item Menu beside an item | BagItemMenu | The game's bag with an item menu made for the pad |
| 5 | The FamiliarPad window on Keybindings › Your Buttons | KeysPages | One window for everything, driven with the pad |

A sixth, if the page wants one: chat hidden with a whisper toast and the Activity Feed (board
HideChat), caption "Hide Chat, with whispers and loot still in view".

## Description

**FamiliarPad extends WoW Forever's gamepad where Blizzard doesn't let you, while keeping it
familiar:** the same controller, the same bar, the same flows and look as Forever's own gamepad
mode, with what it can't do added on top.

**Beta.** Every part is built and tested; please report anything that doesn't work (see
Reporting a problem below).

### Before you start

Turn on the game's own gamepad mode (Options › Controls › Gamepad). FamiliarPad works on top of
it and is off while it is off. Don't run it together with ConsolePort or Controller Forever.

### It starts as the game

On first load nothing changes: every button does what Forever's own gamepad does. The first launch
asks one thing, whether it found the right controller, then six short read-only pages show what
FamiliarPad adds (Skip any time); each thing is also said once, the first time you meet it (the bag,
the bank and mail, the nameplates, the spellbook, FamiliarPad's window). FamiliarPad only takes a
button you change; turning it off gives the game's binds back.

### What it adds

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
- **Profiles** per character and spec, which you can copy as text to share.

Everything is in **one window** (`/fpad`, or hold L3 + R3), driven with the pad, with the same
buttons on every page. Button names and pictures follow your controller: Xbox, PlayStation,
Switch Pro, Steam Deck, Steam Controller, Legion Go S and more.

### Commands

| Command | What it does |
| --- | --- |
| `/fpad` | Opens the window |
| `/fpad setup` | Which controller, again |
| `/fpad check` | Checks what FamiliarPad needs from the game and lists things to try |
| `/fpad edit` | Edit Mode for the pad |
| `/fpad chat` | The chat keyboard |
| `/fpad debug` | Records what happens for a bug report; `/fpad debug copy` shows it |

### Reporting a problem

1. Type `/fpad debug`, then do what went wrong again.
2. Type `/fpad debug copy`, copy the box, and paste it in a GitHub issue (or a comment here)
   with your controller and what you expected.

### Credits and licence

FamiliarPad is free software under the GPL-3.0. The controller pictures come from
[ConsolePort](https://github.com/seblindfors/ConsolePort) by Sebastian Lindfors, under the
Artistic License 2.0; the Legion Go S picture is made from Lenovo's photo of the Legion Go 2. No code is copied from other controller add-ons.
