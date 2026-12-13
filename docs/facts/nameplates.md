# Nameplates

What is known of the game's nameplates for FamiliarPad's Nameplates pages and their Live Preview samples
(UI/NameplateSamples.lua, UI/Pages/Nameplates.lua, Core/QuestMarks.lua).

## Running the game's nameplate code, and what a real plate draws

- **Seen** (the author's game, 12 Dec 6:09 PM CT). The game's nameplate code run from FamiliarPad
  on the unit "player" stops at once: `NamePlateBaseMixin:SetUnit` -> `CompactUnitFrame_SetUnit` ->
  `CompactUnitFrame_UpdateHealth` -> TextStatusBar.lua:110 "attempt to compare a secret number value
  (execution tainted by 'FamiliarPad')". A unit's health is a secret value to add-on code, so the game's
  unit frame code can't run on a real unit from an add-on. The game's Options preview (below) can only
  because it is the game's own, untainted. Sample nameplates are drawn flat, with fixed values.
  Twin: tests/test_nameplatesamples.lua "the game's nameplate unit code is never run from FamiliarPad (no SetUnit on a real unit)".
- **File.** What a real Forever nameplate draws, from the game's layout code (build 1.60.1.71346):
  a level box (atlas ui-hud-nameplates-levelindicator, 28 wide at Size scale) right of the health bar,
  5 apart, with the level in the difficulty colour (camelot blizzard_nameplatelevelframe.xml 7700647,
  CompactUnitFrame_UpdatePlayerLevelDiff 7557040), shown for all but friendly players shown by name
  only; every plate that isn't the target or focus darkened by ui-hud-nameplates-deselected-overlay
  (7271843); names in SystemFont_NamePlate_Outlined at the bar's font height, centred when above the
  bar (camelot overrides 8415609); health text always inside the bar at its right; the cast bar's
  icon under the bar at its left with the spell name beside it, or inside the bar for Block and Cast
  Focus (7350486); auras 25 square in the cooldown manager's mask and frame (7152418); the elite icon
  left of the bar. Twin: tests/test_nameplatesamples.lua "the game's level box beside the bar".
- **File.** The game's Options › Nameplates preview (blizzard_settingsdefinitions_frame/nameplates.lua
  7406654, .xml 7406653, build 1.60.1.71346) is a real nameplate: a frame of its own with the game's
  NamePlateBaseMixin and NamePlateUnitFrameTemplate, shown for the unit "player" and told by
  `SetExplicitValues` ({ isPlayer, isFriend, isMinion, isMinusMob, threatSituation, aggroFlash,
  classification }) what to act as; `explicitEnemyFrameOptions` picks the enemy options; made-up
  auras go in `AurasFrame.explicitAuraList`; `CastBarsContainer.castBar:SimulateCast` plays a cast.
  The game's preview also registers it with NamePlateDriverFrame (`RegisterScriptNamePlate`) and takes
  its unit frame from the driver's pool; FamiliarPad's samples (UI/NameplateSamples.lua) do neither:
  `NamePlateBaseMixin:Init` is given FamiliarPad's own driver, so the unit frame is its own frame. The
  driver's `GetNamePlateScale` / `GetNamePlateWidth` / `GetNamePlateHeight` only read. Its preview
  strings: "Previewing - Enemy NPC" (UNIT_NAMEPLATES_PREVIEW_ENEMY_NPC, and _ENEMY_PLAYER,
  _FRIENDLY_NPC, _FRIENDLY_PLAYER), name "Target Name", spell "Spell Name". Not for an add-on: see above.
- **Seen** (the author's game, 13 Dec). FamiliarPad's samples are its own pictures, so nothing of the
  game redraws them when a nameplate setting changes: they must be drawn again at each change
  (`page.live.Changed`). Twin: tests/test_nameplatesamples.lua "Style changed with the pad: the samples are drawn again at once".
