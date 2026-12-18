## Taint and what a button may run

- **Seen.** A script line in a button's macro (`/run ...`) makes the game ask the player to allow
  scripts, and after it has run the game distrusts its own buttons: in the author's log the game then
  blocked its own `SetPreferredGamepadInteractTarget`, `SpellStopCasting`, `SpellStopTargeting`,
  `ClearTarget` and `RunBinding`, so Interact, Back and the button itself all broke at once.
  **Never put `/run` on a button.**
  Twin: ForeverTwin tests/test_guard.lua "a /run line on a button is caught".
- **CF.** A game window is opened by clicking the game's own menu button from the macro:
  `/click QuestLogMicroButton` (Forever's map and quest log are one window; retail's name is
  `WorldMapMicroButton`), `/click MainMenuBarBackpackButton`, `CharacterMicroButton`,
  `SpellbookMicroButton` / `PlayerSpellsMicroButton`, `TalentMicroButton`, `MainMenuMicroButton`.
  A click on a game button counts as the player's own press. FamiliarPad: `ns.COMMAND_CLICK`.
  (Unseen in FamiliarPad until the author presses it.)
- **CF.** A mount is cast by name: `/cast [nomounted] <name>` then `/dismount [mounted]`. The Mount
  Journal's "random favourite" is script only.
- **File.** `ERR_NOT_IN_COMBAT` is "You can't do that while in combat" (GlobalStrings, 1.60.1.71309);
  `UIErrorsFrame:AddMessage(text, 1, 0.1, 0.1)` puts it in the game's red error line. FamiliarPad
  says it when asked to open in a fight. (Unseen in FamiliarPad.)
- **CF.** Controller Forever's menu closes on `PLAYER_REGEN_DISABLED` and doesn't open in a fight.
  FamiliarPad's window does the same since the redesign of 10 Dec.
- **Unseen.** The game's metal window frame is the layout `ButtonFrameTemplateNoPortrait` of
  `NineSliceLayouts`, drawn with `NineSliceUtil.ApplyLayoutByName(frame, name)` (atlases
  `UI-Frame-Metal-Corner*`, `_UI-Frame-Metal-Edge*`, `!UI-Frame-Metal-Edge*`; CF draws its Game's
  border from the same pieces). FamiliarPad's window uses it; how much of the edge it covers
  (`UI.FRAME`) is a guess until measured in the game.
- **CF.** Adding a button to the Game Menu's own list taints Log Out; hiding `GameMenuFrame` from
  addon code taints the bars. FamiliarPad's Game Menu button is its own secure child of the menu and
  closes the menu with a `/click` of the game's B button.
- **File.** The game's mixins for bar buttons (`ActionBarActionButtonMixin` and its Update, OnLoad,
  spell alerts) register the frame into the game's shared lists. Never mix them into an addon
  frame; build own frames and drive them with the game's pure helper functions.
- **Seen.** Covering a game button with an addon button of the same place (Edit Mode in the Game
  Menu) was buggy. Never cover the game's buttons.
  Twin: tests/test_gamemenu.lua "FamiliarPad Edit Mode right under it" (not yet shown failing with the fix out).
- **Seen.** `SetPropagateKeyboardInput` is blocked in a fight. There is no
  `SetPropagateGamePadInput`.
  Twin: ForeverTwin tests/test_guard.lua "in a fight it is caught, on the add-on's own frame too".

## Values the game keeps secret in a fight

- **Seen.** In a fight `UnitCastingInfo("target")` and `UnitChannelInfo("target")` return
  `notInterruptible` as a secret boolean: testing it (`if x`, `not x`) is an error. Pass it on
  untested (`region:SetAlphaFromBoolean(value, ifTrue, ifFalse)`), and check with
  `issecretvalue(value)` first.
  Twin: tests/test_castbar.lua "a secret answer goes to the edge's alpha untested".
- **Seen.** A game tooltip's text can be secret out of a fight: the minimap pointer read
  `GameTooltipTextLeft1:GetText()` over a mineral on the minimap ("Iron Deposit") and logged it. A
  string formatted from a secret one is secret too, and `:match` on it later failed ("attempt to
  index a secret string value (execution tainted by 'FamiliarPad')", /fpad check's "the log", the
  author's log 18 Dec, project files ingame-2026-12-18). `ns.Log` writes a secret value as
  "(secret)", and the session's lines leave out a secret one.
  Twin: tests/test_log.lua "a secret value is written as (secret), so the line stays readable".
- **Seen** (the author's log, 18 Dec 9:35 AM CT, build 71542; project files ingame-2026-12-18
  FamiliarPad-1537Z-secret.lua; in a dungeon, in a group of 5). `UnitGUID` of an enemy NPC (target, soft
  enemy) can be secret out of a fight; a party member's was not. Comparing it with
  the last one (`guid == last`) failed, "attempt to compare local 'guid' (a secret string value)". A GUID
  is asked with `ns.Secret` first; a secret one is never compared, split or kept.
  Twin: tests/test_questitems.lua "a secret GUID is never compared: no line, as the unit can't be told new".
- **Seen** (the author's log, 18 Dec 11:42 AM CT, in a dungeon; ingame-2026-12-18 FamiliarPad-1743Z-questmarks.lua).
  An enemy nameplate's tooltip (`C_TooltipInfo.GetUnit`) gave a QuestObjective line whose `completed` was a
  secret boolean out of a fight; testing it (`not line.completed`) was an error. So every read about a unit
  other than the player goes through one door, `ns.Ask` / `ns.UnitTipLines` (Core/Init.lua: a secret answer
  or field reads nil). The game's API documentation marks which functions may answer a secret value and
  when (338 in 71542); ForeverTwin's api check fails a call of one that skips the helper (`api_secret.txt`).
  Twin: tests/test_nameplates.lua "a secret field on a quest line is never tested: its count still decides, secret words are passed by".
  Twin: tests/test_dungeon.lua "a dungeon pull: no FamiliarPad error" (MOCK.Dungeon hides what the marks say).
- **Seen** (same file, 3.8 s after a /reload). A self-test line made from a secret value was secret, and
  naming its buttons (`ns.KeyNames`, a gsub) failed. Text made from game values goes through
  `ns.Unsecret` (Core/Init.lua), which writes each secret value as "(secret)"; `ns.Log` does too.
  Twin: tests/test_selftest.lua "a secret value in a line is written as (secret)".
- **Seen** (same file). After FamiliarPad's own Lua error opened the game's error window with the pad
  on, the game's controller code ran tainted by FamiliarPad for the rest of the session: once the window
  closed, `SetPreferredGamepadInteractTarget()` FORBIDDEN, then in the next fight 1,443 BLOCKED calls on
  the game's pad bar (`GamepadMainActionBarFrame...:SetShown()`, `SetFrameLevel()`, `SetSize()`) and
  `BuffFrame.lua:1338` / `:912` "compare field 'expirationTime' / 'auraInstanceID' (a secret number
  value, while execution tainted by 'FamiliarPad')". Before the error, none. The same path as
  Goldwright's and GatherMate2's (window-list.md): an add-on's error is handed to the error window in
  that add-on's execution, and the window's control sets go on the game's stack from there. So one
  FamiliarPad error spoiled the whole session until a /reload. Controller Forever 3.9.44 (10 Nov, its
  CHANGELOG) stopped handing its own errors to the game's window for the same dead keys. FamiliarPad's
  errors now go only to its log, /fpad check and one chat line (`ns.ReportError`, Core/Init.lua).
  Twin: tests/test_gamebags.lua "nor later: FamiliarPad's errors never reach the game's error window".
- **File.** Cooldown numbers, counts and range can be secret; they may go straight into
  `SetCooldown`. `isActive` on a cooldown is never secret.

## Functions that are missing or different

- No global `PickupSpell` / `PickupItem` (use `C_Spell`, `C_Item`); no `GetActiveTalentGroup`
  (`C_SpecializationInfo.GetActiveSpecGroup`); no `LEARNED_SPELL_IN_TAB` event.
- `ACTIONBAR_UPDATE_USABLE` is replaced by `ACTION_USABLE_CHANGED` (a list of slot, usable, noMana).
- Nameplate settings that are bit fields: box n is Enum value n (`C_CVar.GetCVarBitfield`).
- `SECURE_ACTIONS` has `toy`.
- The spellbook: every skill line not `shouldHide`, and `C_SpellBook.IsSpellBookItemLowRank` hides
  lower ranks as the game's own book does.
