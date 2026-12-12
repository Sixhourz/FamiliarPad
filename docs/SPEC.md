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
