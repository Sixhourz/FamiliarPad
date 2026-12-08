# Changelog

Each release has a section, newest first: Added, Changed, Fixed, Removed, Known issues.
Plain words: what a player notices, not what the code does.

## Unreleased

### Added
- Keybindings shows a picture of your controller (Xbox, PlayStation, Switch Pro, Steam Deck,
  Steam Controller, Legion Go S),
  with each button's line pointing at the real button. Most pictures by ConsolePort.
- Until you change them, A, X, Y and B keep WoW Forever's own Jump, Interact, Inspect and
  Back, and Keybindings and the bar show them with the game's icons.
- Special actions page: Interact With Target, Jump, Summon Random Favorite Mount, Eat / Drink
  (the best food or drink in your bags, kept up to date) and Sit/Move Down, each showing where
  it is. A, then press a button (holding LT or RT for its layer) puts it there; X takes it off.
  Also the game's own Auto Loot.
- Targeting page: WoW Forever's own controller targeting settings (Fixed Party Targeting,
  the three Swap settings, Hover Mode, Interact Key Sound Cue), with the game's names.
- Camera page: every one of WoW Forever's controller camera and movement settings, with the
  game's names and defaults.
- Debug mode: `/padline debug` records every layer (presses, binds, blocked actions,
  windows, speed, errors) in the saved file; `/padline debug copy` shows it.
- `/padline debug layout`: checks everything Padline shows for overlaps, cut-off text and
  pieces off the screen.
