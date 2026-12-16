# Peek Map: the world map's art drawn on a frame of FamiliarPad's

Read before changing Peek Map (UI/PeekMap.lua) or drawing a map of the zone anywhere else. Split from minimap.md (16 Dec).

## The world map's art

- **File (1.60.1.71427).** A zone's map is one art layer (Elwynn Forest, UiMapArt 2153: 1002 x 668 in 256 tiles, 4 by 3,
  UiMapArtTile) from `C_Map.GetMapArtLayers` / `GetMapArtLayerTextures`; the explored parts come from
  `C_MapExplorationInfo.GetExploredMapTextures`, each cut into tiles, the last row and column a part of a power-of-two file
  (blizzard_sharedmapdataproviders MapExplorationDataProvider.lua, about line 114). Peek Map lays them out the same way and
  never touches `WorldMapFrame`, which in Gamepad mode takes the pad as it opens (Controller Forever 3.9.69 WalkMap.lua's notes).
  Twin: tests/test_peekmap.lua "its last tile: 44 wide of a 64 file, as the game's"
- **Unseen.** Whether `C_QuestLog.GetQuestsOnMap` gives Forever's tracked quests' marks, and whether
  `C_Map.GetPlayerMapPosition` gives party members' spots there. Twin: tests/test_peekmap.lua "the three tracked quests, not the one not watched"
- **Seen (16 Dec, the author in play).** The arrow drawn on the 0.1 s look stepped behind the character; drawn every
  frame it follows. Twin: tests/test_peekmap.lua "the arrow moves on the next frame, before the 0.1 s look"
- **Seen (16 Dec).** Keeping every pad button down at the press held the map open until all were up; only the Peek Map
  bind's own button is watched now. Twin: tests/test_peekmap.lua "bound: its button let go, gone while another is still down"
- **Seen (16 Dec) and file.** The round back alone (`UI-QuestPoi-QuestNumber`) reads as an empty circle. The game's mark
  is that back with `Quest-In-Progress-Icon-yellow` on top (`-Brown` and the `-SuperTracked` back when followed) and
  `UI-QuestIcon-TurnIn-Normal` when complete (Blizzard_POIButton/POIButton.lua 1.60.1.71427, GetInProgressDisplay,
  POIButton_GetQuestCompleteAtlas). Twin: tests/test_peekmap.lua "the one in progress shows the game's dots"
