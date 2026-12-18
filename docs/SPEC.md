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
    Customize Bar for the pad and the mouse. A bar layout (since 18 Dec a Button Layout) turns on the Double
    Tap it needs when picked and gives it back after; since 17 Dec it never sets the experience bar. Requirements and scope:
    https://claude.ai/artifact/DDrb81uj8oqGEHbuajsdHz. Boards (mockups, bars page): `#artboard-BarBuilt1Layouts`,
    `#artboard-BarBuilt2List`, `#artboard-BarBuilt3Customize`. The model and its contract: the top of
    `Core/BarLayouts.lua`. Facts that came out of it: docs/facts/look.md (an atlas flipped is cut from its own
    place in its file), docs/facts/game-bars.md (the Menu Buttons and Bag Buttons, a visibility state driver),
    docs/facts/other-features.md (the game's clocks, for Undo),
    and CLAUDE.md rule 11's second written exception (those buttons).
11. Screen Layout (built 18 Dec 2026, tested outside the game only; spec "Screen Layout" in
    https://claude.ai/artifact/Tuc9bHUxyTVNTMvw2PXCsQ): Customize Bar is a room of Edit Mode with the rest of
    the screen still movable (step 1); each Edit Mode layout keeps its Button Layout and the look settings
    with FamiliarPad's places, Share Layout and Import Layout carry the whole screen as one code (step 2,
    `Core/ScreenLayouts.lua`); Bar Layout is called Button Layout, Edit Mode's Layout the Screen Layout.
12. Totems for a shaman (built 18 Dec 2026, tested outside the game only; spec "Totems" in the spec doc):
    the Totems ring (one totem for each element, picked in the ring editor, then Drop Next Totem) and Drop
    Next Totem as a special action (`Core/Totems.lua`, `tests/test_totems.lua`, docs/facts/totems.md).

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

## Snap guides (17 Dec)

**Scope.** Snap in FamiliarPad Edit Mode (and Customize Bar, which uses it) lines a held piece up with
others on the same line across or up and down, sides or middles, with a guide showing where. Not in
scope: the game's corner snap and its pieces anchored to each other (a snap only moves the piece; it
stays where it is put, as before), sizing to another piece.

**Promises.**
1. With Snap on, a piece moved by the left stick or the mouse snaps when its left side, middle or right
   side comes within 10 of the left side, middle or right side of another piece's box; the same for top,
   middle and bottom. The screen's middle and edges count, and the grid's lines while it shows.
2. Across and up and down are each their own: the nearest within 10 wins, a middle first when two are
   as near. Both can hold at once.
3. A guide in the game's own look (its Snap line: red, 1.5 pixels) crosses the screen where the piece
   lined up; the box it lined up with turns red; the head's words say `lined up: <piece>`.
4. Moving on more than 10 leaves the snap (the stick's exact place is kept apart from the snapped one).
5. A D-pad nudge (and a Position row in Settings) snaps only within half a step, so it never jumps but
   lands on the line, and the guide shows when it does; the next nudge moves one step on.
6. A box not shown (unticked in the panel) is no target. A snap that would push a piece off the screen
   doesn't happen.
7. Putting the piece down, putting it back or leaving takes the guides away and the red off the box.
8. Snap off: nothing snaps and no guide shows. Moving stays as fast as before (no new work on a frame
   that isn't sliding a piece).

**Done test (in the game).** Open Edit Mode, pick up the Target Frame. Slide it under the Player Frame:
a red line runs up and down the screen when their left sides, middles or right sides line up, the Player
Frame's box turns red, the head says `lined up: Player Frame`; it sits exactly in line. Slide on: it
lets go. Slide it level with the Minimap: a red line across, both guides at once where both hold. Nudge
with the D-pad toward a line: it lands on it without a jump. L3 Snap off: no lines. Put it down: the
lines go. `/fpad perf` while sliding: no more than before.

## World Map in Edit Mode (approved 18 Dec, "Yes, with a stand-in box")

**Scope.** The game's world map gets a place of FamiliarPad's: a World Map piece in FamiliarPad Edit Mode,
a stand-in box at the map's size, moved like any piece; the map opens there. The game's Edit Mode has no
map piece (`Enum.EditModeSystem` in Forever has none), and FamiliarPad never opens the map (rule 11), so
the box stands in for it. Not in scope: the map's size, its full-screen view, anything inside the map.

**Promises.**
1. Edit Mode lists a FamiliarPad piece World Map (ticked by default, in the panel's FamiliarPad group). Its
   box is the size of the map as it opens now (small or full), labelled World Map, where the map opens.
2. Moved and put down, then Save and Exit: the next time the map opens, by any way the game opens it, it
   opens with its middle there. Moved while the game re-lays its windows out (another window opens beside
   it, small to full and back) it goes back to that place. A bigger map (full) is kept on the screen: its
   middle moves in just enough. Reset, a layout with no place, or Gamepad mode off with the map open give
   it back the game's place at once.
3. Reset To Default (Triangle) takes the place away: the map opens where the game puts it again.
4. In a fight the map still opens at its place, as the map isn't a protected frame; if the game ever makes
   it one, the place waits for the fight's end, never an error.
5. With Gamepad mode off, FamiliarPad leaves the map where the game puts it (rule 14).
6. The place is kept with each Edit Mode layout, as the other pieces' are.
7. FamiliarPad only moves the map (`ClearAllPoints`, `SetPoint`) after the game shows or lays it out: it
   never opens, closes, hides or marks it, and calls none of its functions.

**Done test (in the game).** Open FamiliarPad Edit Mode: a World Map box shows. Pick it up, slide it to the
right half, put it down, Save and Exit. Open the map (M, or its Start menu entry): it opens on the right.
Open the Talents or Spellbook beside it: the map stays put. Go to the full map and back: still there. Pull a
mob and open the map: still there, no error. Edit Mode, World Map, Triangle, Save and Exit: the map opens
where the game puts it. Gamepad mode off: the game's place.

## Starter Set for new characters (approved 18 Dec, card "My starter set")

**Scope.** Settings are the account's already; binds and the Button Layout picked are each character's. A
Starter Set gives a new character the player's usual buttons without carrying one class's spells to
another (Controller Forever's Default Keybinds work the same way: class abilities left out, new characters
start with them). Profiles › New Characters › Starter Set saves it from the spec in use; a character's
first login with FamiliarPad gets it. Not in scope: putting it on characters that already have a saved
file, rings' contents, per-character settings (Hide Chat, Immersion, Interact's Attack line).

**Promises.**
1. Starter Set › Save keeps, for the whole account, the spec in use's Button Layout and its binds that aren't
   spells, after a box that says how many binds go in and how many are left out. Kept: game commands,
   special actions, items, quick chat phrases, account macros (not character macros), and rings every
   character has (My Account rings, Quick Chat, Food and Drink, Potions and Bandages, Quest Items, Raid
   Target Icons). Left out: spells, character macros, class and pet rings, the character's own rings.
   Button rules keep only their actions that are kept. A default taken off a button stays off; a game
   face action that only left for a spell comes back.
2. A character's first login with FamiliarPad (no saved file for it) gets the Starter Set in the spec in
   use: its Button Layout picked and its binds put in, as Saved Profile › Copy puts a profile in. One chat line
   says so. Undo on Profiles takes it off for 10 minutes. Its other spec gets it the first time it is used,
   if nothing is bound there yet.
3. Buttons the Starter Set leaves empty keep what the game put there (the new character's own spells on
   the game's bar).
4. A character that already had a saved file never gets it, and a spec with any bind never does.
5. In a fight it waits for the fight's end; with Gamepad mode off it waits until the mode is on (rule 14).
6. Starter Set › Clear (Square, after asking) removes it: new characters start as before, on Cross with no
   binds.

**Done test (in the game).** On the paladin: Profiles › New Characters › Starter Set, Cross, read the box
(how many binds go in, how many are left out), Save. The row names the paladin's spec. Make a new
character of another class and log in with Gamepad mode on: the chat line says Starter Set is on, the bar
is the paladin's Button Layout, Mount / Interact / menu buttons are where the paladin had them, no paladin
spell is on any button, and the game's own starting spells are on the buttons the set left empty.
Profiles › Undo: the binds go. Log in the paladin: nothing changed there.
