# FamiliarPad's spec

FamiliarPad extends WoW Forever's gamepad where Blizzard doesn't let you, while keeping function, behavior, flows and look familiar to someone coming from Forever's own gamepad, from the controller to the interface.

The full spec is a shared doc: https://claude.ai/artifact/YEmgHhpTinkkMK1rNe65R8
The screen mockups: https://claude.ai/artifact/Xhhiaf1vQmJ8CsaH44nVQL (one page per part of the add-on; see CLAUDE.md)
What is known to be true of the game, with its proof: [docs/facts/INDEX.md](facts/INDEX.md) (one file per subject)

Build order (from the spec, 8 Dec 2026):

1. The probe: built into FamiliarPad as `/fpad check` (Core/Check.lua) rather than a separate addon, so there is one thing to install.
2. Repo, packaging, test stand-in, debug log, layout check.
3. Press core, saved binds, crossbar reading.
4. Window, setting rows, controller picker, Keybindings (since 9 Dec: Quick Bind on the real bar; since 12 Dec: Your Buttons, All Actions and Config), spellbook bind.
5. On-screen bar with Forever's layer change and its settings.
6. Rings (MiniPie's core), Targeting, Special actions.
7. Edit Mode, Nameplates, Camera and feel, Profiles, Help and Debug.
8. Bags and chat.

Steps 2 to 8 are built (8 Dec 2026), tested outside the game only.
9. The author's done test on his PC and the Deck, then the first beta on CurseForge.
10. Bar Builder (built 16 Dec 2026, tested outside the game only): the on-screen bar drawn from a bar
    layout's pieces (groups, art from the game's gallery, extras), six ready-made ones (Cross, Row, Compact,
    Gryphon Row, Classic, Cross Hotbar), the Bar Layout list on Interface › Bar with Share and Import, and
    Customize Bar for the pad and the mouse. A bar layout is a bundle: it turns on the settings it needs
    (Double Tap, Experience Bar › Show) when picked and gives them back after. Requirements and scope:
    https://claude.ai/artifact/DDrb81uj8oqGEHbuajsdHz. Boards (mockups, bars page): `#artboard-BarBuilt1Layouts`,
    `#artboard-BarBuilt2List`, `#artboard-BarBuilt3Customize`. The model and its contract: the top of
    `Core/BarLayouts.lua`. Facts that came out of it: docs/facts/look.md (an atlas flipped is cut from its own
    place in its file), docs/facts/game-bars.md (the Menu Buttons and Bag Buttons, a visibility state driver),
    docs/facts/other-features.md (the game's clocks, for Undo),
    and CLAUDE.md rule 11's second written exception (those buttons).

Answered from the game files: snippets get `PlayerInCombat` and `GetGamePadState`
(`blizzard_restrictedaddonenvironment/restrictedenvironment.lua`, 1.60.1).

## Standing rules for every screen

- **One sizing rule for every screen size** (the author, 15 Dec, after the Legion Go S run; proposal
  https://claude.ai/artifact/VJcnSaS6y7R7vURdwfzB8p). Everything is drawn in the game's units for the
  design screen, 1229 x 768 (the Legion Go S and the Deck at UI scale 1), anchored to `UIParent` or to
  what it belongs to. A piece with a size of its own is sized by `UI.Fit` and its line in `UI.FIT`
  (UI/Fit.lua): one of five kinds (menu, side, box, band, play), each a share of the screen. It never
  grows past its own size unless the player's Size asks, shrinks to its share but never under
  `UI.FIT_LEAST` (75%), and past that shows less (a second row, a scroll). Pieces in play are never
  shrunk: Edit Mode's Size decides, as in the game. A new resolution or UI scale fits what shows again
  (`UI.FitWatch`). Held by the layout check's OVERFIT and TINY at all 12 of the twin's screens,
  `tests/test_fit.lua`, and verify.py's `fit_problems` (a `SetScale` or a share of the screen worked out
  by hand fails unless `FIT_KEPT` says why). Mockup boards are drawn and checked at 1229 x 768 too.

- **Spells in the spellbook's tabs** (the author, 10 Dec, asked more than once): a list of spells is
  never one list with spec headings. Every picker of actions shows one column of tabs on L2 / R2,
  down the left of its actions (the author, 11 Dec: in a row "you kind of lose context as you move"):
  the spellbook's own (General, then each spec, each with the spellbook's picture and name),
  then Items, Macros, Special actions (a ring adds Mounts and Toys). The tabs come from the game's
  spellbook, not a fixed list; too many for the column, it scrolls, the tab showing stays in it
  and "a to b of n" shows under it. One list and one column for all of them: `UI.ActionTabs` and
  `UI.ActionColumn` (UI/Actions.lua).
  Held by `tests/test_spelltabs.lua` and the spell-list check in `tests/verify.py`.
  Keybindings › All Actions (12 Dec, replacing the Binds list) has the same column after Not on a
  Button; there L2 / R2 stay the window's tabs and the D-pad alone reaches it (rule 10's one exception).

## Edit Mode panel and Layouts (approved 16 Dec; board EditModePanel)

**Scope.** FamiliarPad Edit Mode gets the game's HUD Edit Mode panel, made for the pad: which pieces
show to edit, the grid and snap, and the game's layouts as profiles of where everything sits. A piece's
own Settings move to Square after picking it up. Not in scope: the game's Advanced Options, its
import and export of layouts, character-only layouts (new ones are account-wide).

**Promises.**
1. Square with nothing picked up opens the panel on the left; Circle or Square closes it. While it
   shows it has the pad, and the head and its prompts give way to the panel's own hint row.
2. Rows: Layout, Show Grid (with Grid Size), Snap to Elements, then the groups FamiliarPad, Frames,
   Combat and Misc in the game's own words and order. A game item shows only when the game has that
   piece.
3. A tick shows that piece's box at once and an untick takes it away; moves already made stay until
   Save and Exit or Exit, as before. The game's ticks work as the game's: unticked, a piece still
   shows while it is on the screen (a target up); FamiliarPad's own, unticked, never show.
4. A ticked piece that is hidden now (no target, no party) still gets its box where it sits.
5. Pieces always on the screen (Player Frame, Minimap, Action Bars, Chat, Objective Tracker) have no
   tick and always show, as in the game.
6. Ticks are remembered. The first time, the game's ticks start as the game's Edit Mode has them
   (`C_EditMode.GetAccountSettings`); FamiliarPad's start ticked. FamiliarPad never writes the game's.
7. Layout lists the game's layouts, presets first, the one in use marked. Picking one switches the
   game to it (`C_EditMode.SetActiveLayout`); with changes made the panel asks first (they are put
   back). Never in a fight.
8. Each layout keeps its own places for FamiliarPad's pieces: switching moves them too. A layout
   FamiliarPad hasn't seen yet keeps the places in use, and remembers them from then on.
9. New Layout (a copy of the game's first preset, named Layout n) and Copy Layout (a copy of the one
   in use, named "<name> Copy") add a saved layout and switch to it; at the game's most layouts it
   says so in the game's words. Rename asks for a name (the game's check: not empty, valid, not
   taken). Delete asks first. Presets can't be renamed or deleted.
10. Cross picks a piece up; Square then opens its Settings (Size, Position, Show, Lock in Place) and,
   when it has a page in the window, All Settings, which goes there as Square did before. Triangle
   no longer opens them.
11. A saved profile keeps the name of its layout; copying it in switches to that layout when it exists.
12. Only `C_EditMode` is called: never the game's Edit Mode window or its mixins.

**Done test (in the game).** Open FamiliarPad Edit Mode; Square opens the panel; untick Ring and Bags:
their boxes go; tick Party Frames with no group: its box shows where the party frames sit; Circle
closes. Pick a layout from the list: the game's frames and FamiliarPad's bar move to that layout's
places; switch back: they return. Copy Layout, Rename it, Delete it (asked first). Pick up the bar,
Square: Settings with All Settings; All Settings opens Interface › Bar. `/reload`: the ticks are as left.
The game's own Edit Mode shows the same layout in use and opens without an error.
