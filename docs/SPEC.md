# Padline's spec

The full spec is a shared doc: https://claude.ai/artifact/YEmgHhpTinkkMK1rNe65R8
The screen mockups: https://claude.ai/artifact/Xhhiaf1vQmJ8CsaH44nVQL

Build order (from the spec, 8 Dec 2026):

1. The probe: a small test addon the author runs once in game for what only the game can answer.
2. Repo, packaging, test stand-in, debug log, layout check.
3. Press core, saved binds, crossbar reading.
4. Window, setting rows, controller picker, Keybindings page and editor, spellbook bind.
5. On-screen bar with Forever's layer change and its settings.
6. Rings (MiniPie's core), Targeting, Special actions.
7. Edit Mode, Nameplates, Camera and feel, Profiles, Help and Debug.
8. Bags and chat.
9. the author's done test on his PC and the Deck, then the first beta on CurseForge.

Answered from the game files: snippets get `PlayerInCombat` and `GetGamePadState`
(`blizzard_restrictedaddonenvironment/restrictedenvironment.lua`, 1.60.1).
