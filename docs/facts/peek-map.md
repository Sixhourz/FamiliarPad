# Peek Map: the world map's art drawn on a frame of FamiliarPad's

Read before changing Peek Map (UI/PeekMap.lua), its Live Preview, or drawing a map of the zone or a quest's area anywhere else. Split from minimap.md (16 Dec).

## The world map's art

- **File (1.60.1.71427).** A zone's map is one art layer (Elwynn Forest, UiMapArt 2153: 1002 x 668 in 256 tiles, 4 by 3,
  UiMapArtTile) from `C_Map.GetMapArtLayers` / `GetMapArtLayerTextures`; the explored parts come from
  `C_MapExplorationInfo.GetExploredMapTextures`, each cut into tiles, the last row and column a part of a power-of-two file
  (blizzard_sharedmapdataproviders MapExplorationDataProvider.lua, about line 114). Peek Map lays them out the same way and
  never touches `WorldMapFrame`, which in Gamepad mode takes the pad as it opens (Controller Forever 3.9.69 WalkMap.lua's notes).
  Twin: tests/test_peekmap.lua "its last tile: 44 wide of a 64 file, as the game's"
- **Unseen.** Whether `C_QuestLog.GetQuestsOnMap` gives Forever's tracked quests' marks, and whether
  `C_Map.GetPlayerMapPosition` gives party members' spots there. Twin: tests/test_peekmap.lua "every quest the world map shows, tracked or not (an untracked turn-in seen missing in the game, 18 Dec)"
- **Seen (16 Dec, the author in play).** The arrow drawn on the 0.1 s look stepped behind the character; drawn every
  frame it follows. Twin: tests/test_peekmap.lua "the arrow moves on the next frame, before the 0.1 s look"
- **Seen (16 Dec).** Keeping every pad button down at the press held the map open until all were up; only the Peek Map
  bind's own button is watched now. Twin: tests/test_peekmap.lua "bound: its button let go, gone while another is still down"
- **Seen (16 Dec) and file.** The round back alone (`UI-QuestPoi-QuestNumber`) reads as an empty circle. The game's mark
  is that back with `Quest-In-Progress-Icon-yellow` on top (`-Brown` and the `-SuperTracked` back when followed) and
  `UI-QuestIcon-TurnIn-Normal` when complete (Blizzard_POIButton/POIButton.lua 1.60.1.71427, GetInProgressDisplay,
  POIButton_GetQuestCompleteAtlas). Twin: tests/test_peekmap.lua "the one in progress shows the game's dots"

## The followed quest's area (17 Dec, file; seen 18 Dec)

- **File (1.60.1.71427).** The world map's blue quest area is a blob frame, `CreateFrame("QuestPOIFrame")`, whose
  methods are FrameAPIBlob (Blizzard_APIDocumentationGenerated/FrameAPIBlobDocumentation.lua: `SetMapID`,
  `DrawBlob(questID, draw)`, `DrawNone`, `SetFillTexture`, `SetBorderTexture`, `SetFillAlpha`, `SetBorderAlpha`,
  `SetBorderScalar`). The world map's pin (Blizzard_SharedMapDataProviders QuestBlobDataProvider.lua/.xml) sizes it to
  the whole map, sets `Interface\WorldMap\UI-QuestBlob-Inside` / `-Outside`, fill 128, border 192, scalar 1, and draws
  the followed quest (`C_SuperTrack.GetSuperTrackedQuestID`) only while the `questPOI` setting is on. Peek Map does
  the same on its own frame, the followed quest only, with Show Quests.
  Twin: tests/test_peekmap.lua "its area only, not another tracked quest's"
- **Seen (18 Dec, the author in play).** A blob frame made by an add-on draws on Forever: the followed quest's blue area
  showed on Peek Map in Riverglades, as on the world map.

## Live Preview (17 Dec, unseen in the game)

- Minimap Settings' Peek Map rows show Peek Map itself on the live view (R3), held by nothing until the row is
  left. Large in the Middle covers both sides of a small screen, so that page's window keeps its full height over the
  map's edge (`live.overlap`) instead of shrinking above it.
  Twin: tests/test_livepreview.lua "Large in the Middle: the window keeps its full height over its edge"

## Which quests (18 Dec)

- **Seen (18 Dec, the author in play).** A turn-in the world map showed was missing from Peek Map until it was followed:
  Peek Map kept only tracked quests. The world map (QuestDataProvider.lua RefreshAllData / ShouldShowQuest,
  1.60.1.71427) shows every quest `C_QuestLog.GetQuestsOnMap` lists, tracked or not, but map indicators, bonus objectives
  (a task that isn't a world quest) and quests without data, plus the followed quest's `GetNextWaypointForMap` spot.
  Peek Map uses the same rule (`Peek.QuestsShown`).
  Twin: tests/test_peekmap.lua "the world map's set: no map indicator, bonus objective or quest without data; the followed one's waypoint added"

## Your corpse (20 Dec, file; unseen in the game)

- **File (Forever UI source, Blizzard_SharedMapDataProviders DeathMapDataProvider.lua/.xml).** The world map draws your
  corpse from `C_DeathInfo.GetCorpseMapPosition(uiMapID)` (a Vector2D, nil when there is none on that map) as
  `CorpsePinTemplate`: 24 x 24, `Interface\Minimap\POIIcons` cut at 0.5664-0.6328 x 0.0020-0.0352, tooltip CORPSE_RED.
  Its spirit release pin is turned off there ("need a different icon"). Peek Map draws the corpse the same way.
  Twin: tests/test_peekmap.lua "the corpse where the game's position is"
