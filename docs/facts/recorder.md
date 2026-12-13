## Reading the recorder's lines, and what the key owner was seen doing

- **File (Core/Record.lua, Poll).** The `input` lines ("PAD1 DOWN -> CLICK FamiliarPadButton1 · held: ...") are
  made from the pad's own state each frame (`C_GamePad.GetDeviceMappedState`), not from key events. A DOWN is
  the button physically down in that frame, and the binding after `->` is looked up when the line is written:
  in the frame a game window closes, that is after its sets came off. A press FamiliarPad's button acted on
  has its own `press` line with the same time (Square at 31.236, Triangle at 675.326, the author's 12 Dec files).
- **Seen (the author's 6:42 PM file, 12 Dec, about 33.9 s).** "Accepting a quest also jumped" was two presses.
  32.500 Cross DOWN went to the game's `InputFunctionBindingButton_PAD1` (the QuestFrame had the pad). At
  33.928, in one frame, the QuestFrame's sets came off ("on top now its core set, 0 up") and "PAD1 DOWN -> CLICK
  FamiliarPadButton1" was logged with no `press` line: that press was the game's Accept. 33.996 up; 34.009 a
  second DOWN, 81 ms after the first, with "press Cross · macro /click ...TopBarActionButton8 LeftButton 1
  (n-combat-)", his Jump; 34.022 up. Over his five files that day (about 470 presses): one hold under 20 ms (this
  one, 13 ms) and three re-downs within 30 ms of an up, the other two plain mashing (R1 at 14.331, Triangle in a
  fight at 675.486). Cross acts on its down. No fix and no debounce: swallowing presses after a window closes
  would be a choice about feel, the author's to make.
- **Seen (the author's 6:41 PM file, 12 Dec, build 71346).** The key owner switched On (`Core/KeyOwner.lua`,
  promises 18 to 20) is seen working in part: after his last reload with the owner On there were 7 re-binds,
  one of them after a fight (17.824), each with all 12 buttons back ("12 buttons taken from the game"), `/fpad
  check` all OK, "Blocked actions since login or /reload: 0", nothing blamed on FamiliarPad. The step-by-step
  proof of his evening list is missing (other add-ons' error lines pushed it past the 3,000 lines kept), so On
  is not the default yet. Its re-binds took 28.4, 14.7, 24.8, 33.7, 30.0, 34.3 and 28.7 ms, against 14 to 22
  ms with it Off in his earlier files.
- **Seen (the author's 6:39 PM file, 12 Dec).** Blocked calls named after another add-on are the game's own when
  they follow the game's controls stack: each "ScriptErrorsFrame_N set off / set on" pair is followed by the
  same 5 + 3 blocked calls about every 13 ms, with no re-bind line of FamiliarPad's between them, and its
  re-bind was queued for the fight's end. The blame name alone proves little (a hook of ours running inside an
  execution GatherMate2 already tainted would be blamed on GatherMate2 too): it is the pattern that shows it.
  Totals in that file: 1,371 `SetOverrideBindingClick` and 70 `SetOverrideBinding` blamed on GatherMate2, 316
  on Goldwright, 678 "BuffFrame.lua:1234 ... secret number value, while execution tainted by 'GatherMate2'"
  error-window lines, from opening and closing the world map in a fight (GatherMate2's pins: secure.md).
  Since then a repeat folds into a count on its first line (`Core/Log.lua`, `tests/test_logfold.lua`).
