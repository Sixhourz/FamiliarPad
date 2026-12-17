## The objectives tracker

- **File.** The tracker (`blizzard_objectivetracker`, 1.60.1.71309: `blizzard_objectivetracker.lua` fdid
  959083, manager 5828603, module base 5828602, container 5828607 / `.xml` 5828614, block `.xml` 5828601,
  quests 959085) is the retail one: `ObjectiveTrackerFrame` (All Objectives) holds modules in this order:
  Scenario, Widgets, Campaign, Quests (`QuestObjectiveTracker`), Adventure, Achievements, Monthly,
  Initiative, Profession, Bonus, World Quests. Edit Mode gives it Height, Opacity and Text Size (12-20);
  its filter button is hidden and `TRACKER_FILTER_REMOTE_ZONES` is never used.
- **File.** The pad's moves on it (`ObjectiveTrackerFrameMixin:SetUpGamepad`, 959083): on a quest's map
  button {bottom} Focus, {top} Options, {left} Open Quest Map; on its name {bottom} Details, {left}
  Untrack; on a module heading {bottom} folds it; on a quest's item {left} Bind. The D-pad links are made
  only for the Quests module's blocks, so a Profession recipe line can't be reached with the pad. View
  Objectives is the Start wheel's Shortcuts entry (`FrameControlsManager:FrameShown(ObjectiveTrackerFrame)`).
- **File.** The Quests module lists the watched quests by their watch index (`BuildQuestWatchInfos` and
  `CompareQuestWatchInfos`, 959085: callings first, then `overridesSortOrder`, then the index). On `ZONE_CHANGED_NEW_AREA`, and on `ZONE_CHANGED` when the map
  changed, the tracker calls `C_QuestLog.SortQuestWatches()` in its handler (what that sort does is
  unseen). With `autoQuestWatch` a new quest is watched (`MAX_QUEST_WATCHES` 25).
  `QUEST_WATCH_LIST_CHANGED` with added plays a fanfare only for a quest with no block yet.
- **File.** The module's heading words are `Header.Text` (an `AutoScalingFontString`, one line,
  `ObjectiveTrackerHeaderFont`), set once by `SetHeader`; nothing animates its alpha. Its blocks are
  pooled per module (`ObjectiveTrackerManager:AcquireFrame(parent, template)`), kept in
  `usedBlocks[template][questID]` with `block.id` the quest ID, walked by `EnumerateActiveBlocks`;
  `Update(availableHeight, dirtyUpdate)` lays them out each time. The game never sets a block's alpha.
- **File.** A quest's item button (`QuestObjectiveItemButtonTemplate`) and its map button are the
  module's right-edge frames, beside the block, not inside it; the item button sets its secure
  `questLogIndex` attribute in the layout pass. So a module of an add-on's inside the container taints
  it, and fading a block leaves those buttons whole.
- **Seen (the author's game, 14 Dec, Loch Modan, saved log).** A quest watched again
  (`RemoveQuestWatch` then `AddQuestWatch`) goes to the TOP of the watch list (index 1), not the end:
  moving 23 other zones' quests turned the list upside down on each pass, twice a second, for good (the
  tracker "flipping"). This Zone First (`Core/ZoneQuests.lua`) now watches this zone's quests again, the
  last first, reads where the first landed (top: the rest follow; bottom: the others are moved instead),
  and never tries the same list in the same zone twice.
  Twin: tests/test_objectives.lua "and it stays so: the list never flips back and forth"
- **Built.** This Zone First runs half a second after the zone events, out of a fight; its Look (`UI/GameTracker.lua`)
  fades `Header.Text` under its own font string and other zones' blocks to half, after `Update`.
  "This zone" = the quest log heading equals the zone's name, or `C_QuestLog.IsOnMap`.
- **Seen (the author's game, 13 Dec).** In an inn `GetRealZoneText()` names the inn ("Elk's Horn Inn"), not
  the zone. The zone's name is taken from the player's map instead (`C_Map.GetBestMapForUnit("player")`,
  walked up `parentMapID` to the map of type Zone, `Enum.UIMapType.Zone` 3); the zone text only without a map.
  Twin: tests/test_objectives.lua "standing in an inn, the zone is the zone's map, not the inn" Unknown until
  `/fpad check` in the game: whether a folded log heading still lists its quests, what `IsOnMap` answers
  on Forever, and whether the game's own sort undoes the order.
  Twin: tests/test_objectives.lua "this zone's quests first, the other zones' after them in the order they had"
- **Read.** Controller Forever 3.9.69 (`ControllerForever_Quests`) never runs the tracker's code: its
  Show / Hide is a secure click of the fold button. ConsolePort changes nothing on it. Replacement trackers
  on Forever (TaskMaster, Bleakfiber's Quest Tracker, Track Your Quests, ForeverQuest) draw their own.
- **File.** A quest's item on the tracker: shown when `QuestUtil.QuestShowsItemByIndex(logIndex, isComplete)`
  says so (959085); the button (`QuestObjectiveItemButtonMixin`, 1368716) takes link, icon, charges and
  `showItemWhenComplete` from `GetQuestLogSpecialItemInfo(logIndex)` and uses it with
  `UseQuestLogSpecialItem(logIndex)`. FamiliarPad's Quest Items ring (`Core/RingSources.lua`) holds the
  same items for the tracked quests, in watch order, and uses each as a bag item (`type` item).
  (Unseen in the game: that a quest item used as a bag item does what the tracker's button does.)
  Twin: tests/test_questring.lua "the tracked quests' items, in the tracker's order"
- **Seen (the author's game, 13 Dec).** With no tracked quest that has an item, the Quest Items ring is
  empty, and the Rings page left empty rings of the game's out, so there was no card to bind. It is listed
  always now (its source's `look.always`), with the note's picture while empty.
  Twin: tests/test_questring.lua "an empty Quest Items ring is still listed under From the game"
- **Read (Improved Forever's quest tracker 0.6.8, MIT, `Sort.lua`).** The same top-of-list watch, found there
  too; and three times it never watches quests again: the world map open (each change rebuilds the map's
  quest list and pins: the game froze for seconds), a tooltip shown (the change closes it), its tracker
  holding the pad (rows move under the pointer). This Zone First waits for all three (`ZoneQuests.Busy`).
  (Unseen in FamiliarPad's game.) Twin: tests/test_objectives.lua "not while a tooltip shows"
- **Read (Improved Forever's quest tracker, MIT, `Sort.lua`, `Tracker/Pad.lua`, `ObjectiveSound.lua`).** The game
  lets go of the focused quest (`C_SuperTrack`) when its watch is taken off, so a reorder focuses it again after.
  Its sorts: zone, level both ways, title, distance (`C_QuestLog.GetDistanceSqToQuest`, squared, with
  `onContinent`; re-sorted on a 2 s ticker); finished = `IsComplete` or `ReadyForTurnIn`; its sort menu opens on
  R3 while the game's tracker has the pad (the controls manager's `focusedFrame` is `ObjectiveTrackerFrame`); the
  sound is `SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01` when an objective turns finished. All of these calls and
  `SUPER_TRACKING_CHANGED` are in Forever 1.60.1.71427's API (`tests/api_check.py`). FamiliarPad's Sort Quests
  (`Core/ZoneQuests.lua`, `UI/TrackerMenu.lua`, `Core/QuestSound.lua`) reorders only the game's watch list and
  had its menu on {rstick} (replaced 16 Dec: Quest Options on {top}, below).
  (Unseen in FamiliarPad's game.) Twin: tests/test_questsort.lua "and still focused after it was tracked again"
- **Seen (the author's log, 16 Dec 12:18 AM CT).** Picks in the sort menu changed nothing while the tracker had
  the pad: the reorder waited for it to let go, which read as broken ("nothing updates realtime"). A setting the
  player changes now sorts at once, the tracker's pad and a tooltip notwithstanding (`ZoneQuests.Order(asked)`):
  the Quests part keeps each quest's block by its id through the watches (`module.lua` 5828602, `usedBlocks`,
  laid out once after), so the pointer stays on the same quest. The ticker's and the events' reorders still wait.
  (Unseen: the pointer through a live sort.) Twin: tests/test_questsort.lua "and the tracker sorted at once, though it has the pad (picked by the player)"
- **File (questobjectivetracker.lua 959085, `OnBlockHeaderClick`).** The tracker's Options on a quest ({top}) is
  `MenuUtil.CreateContextMenu` built in a local: Focus / Stop Focus (`C_SuperTrack.SetSuperTrackedQuestID`), Open
  Quest Details and Open Quest Map (both hide `GamepadHudMode`), Untrack, Share (in a group), Share in Chat,
  Abandon; on close, unless an entry asked to keep it, `FrameControlsManager:FrameHidden(owner)`. An add-on's entry
  would taint it (the bag's More Actions, menus-bags.md). So {top} on a quest opens FamiliarPad's Quest Options
  (`UI/TrackerMenu.lua`: Focus, Share in Chat, the order's settings) and {top} again is the game's own.
  Twin: tests/test_questsort.lua "the game's Options came up: the list closed"
- **Seen (the author's log, 16 Dec, three sessions) and File (framecontrolsmanager.lua 7375357).** After the
  game's Options on a quest, or the mouse, the pad went back to the world with the tracker still on the
  controls manager's `shownFrames` (`isUIFocused` false). View Objectives is `FrameShown(ObjectiveTrackerFrame)`
  (shortcutsactionbar.lua 8419628), which returns at once for a window already on that list: it did nothing,
  twice, until another window took the pad (chat). The game's own View (`TOGGLEUIFOCUS`) gives the pad back to
  the tracker. The Main Menu's View Objectives is greyed then and says so (`Game.TrackerHeld`).
  Twin: tests/test_questsort.lua "the tracker on the game's list, the pad on the world: held"
- **Seen (the author's log, 17 Dec).** Focus in Quest Options closed the list, and the next {bottom} reached the
  game's own Focus on the quest's picture (its footer, 959083 FocusQuestFromTracker clicks the POI button), which
  turned the focus off again. Focus now keeps the list open and its row reads Stop Focus.
  Twin: tests/test_questsort.lua "and the list stays open (closed, the next press turned the focus off again)"
