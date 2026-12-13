## The bar's look

- **File.** Pressed look while held, not timed. Icons are masked round or square with the slot's
  own atlas; no range tint on the icon (the range text turns red); unusable is grey 0.4, no mana
  0.5, 0.5, 1. Full list in the comments of `UI/BarSlot.lua`.
- **Seen.** The bar's back frame is always hidden in Forever; shown, it draws a dark box.

- `Interface\CharacterFrame\TempPortraitAlphaMask` (UI.Round) is a circle with a soft margin of
  its own: a texture masked by it shows a few per cent smaller than its size. Sized to meet the ring's
  rim exactly, it left a ring of the world showing between the fill and the rim (the author's Main Menu
  screenshot, 11 Dec, `ingame-11dec/mainmenu-gap-slices-rim.png`). So the wheel's fill is FamiliarPad's
  own disc (`Media/Ring/Disc.tga`), drawn out to the middle of the rim. Fine for icons, where a soft
  edge is wanted; never for a fill that must meet other art.
- A wheel fill at 0.96 still let a bright nameplate's text show through on a bright sea (same
  screenshot): the Main Menu's fill is solid (1).

## The spellbook's item and the Settings list (UI/ActionItem.lua, UI.ActionColumn)

- **File.** The game's spellbook item (`blizzard_spellbookitem.xml` fdid 5408623, 1.60.1.71346): 220 by 60;
  its button 40 at the left, the picture 36; the gold frame `spellbook-item-iconframe` at the button's
  TOPLEFT -11, 1 and BOTTOMRIGHT 1, -7 (`blizzard_spellbookitem.lua` 5408635); the name at x 50 with the
  sub-line under it, the two centred together (its TextContainer); the backplate `spellbook-item-backplate`
  (256 by 64, file 5506565) at alpha 0.33 on CENTER 5, -5. `blizzard_spellbookframe.xml` (5484850) sets them
  3 a row, 15 apart across and 10 down.
- **File.** The game's Settings category list (`blizzard_settingspanel.xml` 5612678): CategoryList 199 wide;
  `blizzard_categorylist.xml` (5612422): head 30, entries 20; `blizzard_categorylist.lua` (5614145):
  `Options_CategoryHeader_1` (199 by 144, file 1318750: its bar in the top rows, side lines below) behind the
  head, `Options_List_Active` on the selected entry, `Options_List_Hover` on the pointed one. A part of an
  atlas is cut from its place in the file (`C_Texture.GetAtlasInfo`): `SetTexCoord` after `SetAtlas` counts
  from the whole file. (Unseen in the game: FamiliarPad's column in this art.)

## The Interact Prompt's badge (UI/InteractPrompt.lua)

- **File.** The game's own Interact button draws what the thing is with
  `SetUnitCursorTexture(texture, unit, nil, nil, false)` for the unit its list picked, and falls
  back to `Interface\Cursor\Interact` (the cog), or `UnableInteract` out of reach, when that
  returns false (`mainactionbarframe.lua`, `UpdateInteractIcons`). FamiliarPad's slot and the
  prompt's badge share one helper for it, `UI.Slot.DrawCursor`. A corpse with loot gets
  `Interface\Cursor\LootAll`.
- **Unseen.** That the game draws onto the plate's texture, and which picture an object (a
  mailbox, ore) gets. The recorder's prompt line and `/fpad check` say "badge game" or "badge cog".

## The game's cast bars (Live Preview's test cast)

- **File.** `castingbarframe.xml` (file 5612742): `CastingBarFrameBaseTemplate` (your bar) and
  `SmallCastingBarFrameTemplate` (the Target Frame's) draw from the atlases `ui-castingbar-textbox`,
  `ui-castingbar-background`, `ui-castingbar-filling-standard`, `ui-castingbar-frame` and
  `ui-castingbar-pip` (the spark). `castingbarframe.lua` (file 7197130) swaps the fill to
  `-channel`, `-uninterruptable` or `-interrupted`.
- The game draws its bars only on a real cast and runs their frames itself, so Live Preview draws
  a sample of FamiliarPad's with the same atlases over them (`UI/CastBar.lua`, `Sample`); nothing is
  cast on the game's frames. The target's sample sits on `TargetFrameSpellBar`, else under the
  Target Frame.
- **Unseen.** That the five atlases resolve in 1.60.1 (`/fpad check` lists them under Game pictures).

- The game's cast bar fades by two alpha animations on the bar itself (castingbarframetemplates.xml 7938754 l.5-15):
  FadeOutAnim (1 to 0 after 0.2 s) after a finished cast, only from an alpha above 0 (castingbarframe.lua 7197130 l.765),
  and HoldFadeOutAnim (1 for 1.0 s, then 1 to 0), which PlayInterruptAnims plays on every interrupted or failed cast
  whatever the alpha (l.541-571, l.719-723). An alpha animation sets the frame's alpha each frame while it plays, so
  SetAlpha(0) can't hold it (the author, 12 Dec: the game's bar showed on an interrupt). Its only other alpha writes are
  ApplyAlpha(1.0) at a cast start (l.430), in its Edit Mode (l.304) and at a test cast (l.1360). FamiliarPad keeps it
  see-through by its ApplyAlpha post-hook and by setting those two animations' Alpha steps to fade 0 to 0 while it
  should be see-through (UI/CastBar.lua MuteFades; the game's own numbers back when it shows). Unseen in game.

## Sizes on a real screen

Seen 10 Dec on the author's 3440x1440 screen at UI scale 0.64 (UIParent about 2867 x 1200, about 1.2
pixels a unit), from his layout report and screenshots. The tests' mock is set from these.
- **Seen.** A line with a button picture in it is as tall as the picture (the author's screenshot of
  Targeting › Healer {dpad}, 11 Dec): the page's line under the title began with a picture drawn
  half as tall again as its letters, grew past the page's top, and the first group's heading sat
  on it. A page's title and that line now draw pictures at their letters' size, and
  `tests/test_window.lua` holds every page's line `UI.PAGE_GAP` clear of the rows.
  Twin: tests/test_window.lua "the line under the title ends ... above the rows" (not yet shown failing with the fix out).
- **Seen.** One space after an inline picture (`|A...|a alone`) left the word touching the picture;
  `UI.Text` puts two after a picture that a word follows.
  Twin: tests/test_mainmenu.lua "the D-pad strip: Up is Emotes".
- **Seen.** A button picture asked for at 22 (`|A|` markup 34 with its pad) measures 34.8 x 34.
  Anchor what follows a picture to the picture itself, 8 clear, never to a fixed x (the rail's
  first tab at x 52 was 3.2 from L1).
  Twin: tests/test_seenfacts.lua "the rail's first tab sits 8 clear of the L1 picture, anchored to the picture".
- **Seen.** The {r3} picture at 24 with the game's arrow above it is about 40 tall: a box holding
  pictures sizes from GetStringHeight, never a fixed height (the Live Preview card's second line
  hung off its 86).
  Twin: tests/test_seenfacts.lua "the Live Preview card is as tall as what it holds, not a fixed 86".
- **Seen.** Text measures about half its height a letter at 14 and 16 ("Reset To Default" at 14:
  about 113 units; "Friendly Player Nameplates" at 16: about 206), as the mock assumes.
- **Seen.** Wrapped text breaks at whole words only, and lines past `SetMaxLines` are cut:
  "Healthstones and Soulstones: empty" needed four lines in a ring middle 97 wide that allowed
  three, and was cut. (The mock now wraps by words and counts max lines.)
  Twin: ForeverTwin tests/test_facts_seen.lua "whole words: four lines at 97 wide, not the two its width over the line's gives".
- **Seen, cause not known.** Colours in the author's screenshots are lighter than set: the focus outline
  set #f0b44c reads #ffff62, its fill #232a33 reads #38414d, the On switch #7fd17f reads #bbffd0.
  Whether the whole screen is lifted (HDR or the game's gamma) or FamiliarPad's textures are, is to
  be told apart with the game's own yellow beside FamiliarPad's swatches: `/fpad check` shows them
  above its text (black, grey 808080, white, then FamiliarPad's own), so one screenshot tells. Change
  no colour until then.
- **Seen** (the author's game, 12 Dec 6:09 PM CT). The game's nameplate code run from FamiliarPad
  on the unit "player" stops at once: `NamePlateBaseMixin:SetUnit` -> `CompactUnitFrame_SetUnit` ->
  `CompactUnitFrame_UpdateHealth` -> TextStatusBar.lua:110 "attempt to compare a secret number value
  (execution tainted by 'FamiliarPad')". A unit's health is a secret value to add-on code, so the game's
  unit frame code can't run on a real unit from an add-on. The game's Options preview (below) can only
  because it is the game's own, untainted. Sample nameplates are drawn flat, with fixed values.
  Twin: tests/test_nameplatesamples.lua "the game's nameplate unit code is never run from FamiliarPad (no SetUnit on a real unit)".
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
