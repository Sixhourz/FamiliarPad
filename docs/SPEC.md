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
