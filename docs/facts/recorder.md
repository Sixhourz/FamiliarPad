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
- **Seen (the author's 7:52 and 7:54 PM file, 12 Dec, build 71346; copy in project files
  FamiliarPad/ingame-12dec/FamiliarPad-saved-754pm.lua).** With the key owner On (a 100 s session and a 110 s one):
  `/fpad keys` says "Key owner: On", 12 keys each "press, row", the ring and ping keys in secure code; 7 re-binds
  after a game set closed (bags, world map with quest log, Social, chat, Game Menu), all 12 buttons back each time
  and presses logged straight after; a Circle press that closed Social did not also fire his button; self-test 16
  PASS, 0 FAIL in both sessions; no BLOCKED or error line in the file. On became the default from this (the author,
  12 Dec 7:41 PM CT; main 943e09e, upgrade step 2). Promises 18 to 20 stay **seen working in part**: not yet in a
  file are a set closing in a fight, a bind made in a fight, Double Tap, a FamiliarPad menu's keys over a re-bind,
  the spellbook, the Game Menu arm, and wheeltest.
- **Seen (same file).** Re-binds with the same logged work (the 39 "after a re-bind" lines match line for line)
  took 14.9, 18.0, 15.6, 15.3 ms (login chat docks, bags, world map) and 31.0, 33.9, 31.7 ms (Social, chat, Game
  Menu). The slow ones are the ones more than 25 s after login (32.9, 95.2, 110.1 s); the chat window was fast at
  1.8 s and slow at 95.2 s. In the twin the Lua work of a re-bind does not grow with time (1.40 million
  instructions and about 190 KB of new Lua memory each time, from the first to the 14th, 120 s apart, log full at
  3,000 lines), so what doubles it is outside FamiliarPad's Lua steps (the game's side of the calls, or Lua's
  garbage collector running inside one): unproven. Since then each speed line also says the Lua memory before and
  after (`ns.Timed`). How to read it: the collector is incremental, so it can run inside a step without the count
  ending lower, and the count is every add-on's Lua memory together. Yardstick: a re-bind makes about +190 KB. A
  slow re-bind with a rise well under +190 KB (a fall is only the clearest case) points at the collector, whoever's
  garbage it was; a slow one with the normal +190 KB points at the game's side of the calls.
- **Twin only, not seen in the game (13 Dec, main 5610363).** The press buttons' one attribute writer
  (`Core/Press.lua`, Set / SetRef / Read) cut a re-bind with 12 binds, Debug on, from 1.42 million Lua
  instructions, +218 KB, 519 SetAttribute and 18,715 GetAttribute calls to 0.317 million, +164 KB, 57 and 59
  (the twin's count; the game's time per call is not known). The full logic still runs every time; only a
  write of the value already there is skipped. In the game it is proven by `/fpad check` and the self-test's
  "Button attributes as written: n of n" line and by the re-bind speed lines with their memory pair. Tests:
  tests/test_presswriter_on.lua, _off.lua, _edges.lua.
- **Seen (the author's 4:32 PM file, 13 Dec, build 71346; copy in project files
  FamiliarPad/ingame-13dec/FamiliarPad-saved-432pm.lua, three sessions).** The press writer: the self-test says
  "PASS Button attributes as written: 568 of 568" on both logins it ran, 17 PASS, 0 FAIL each time; the saved
  file has `version = 2` (upgrade step 2 ran); no BLOCKED, FORBIDDEN or error line in the file.
- **Seen (same file).** Key owner On, a game set closing in a fight: the Game Menu opened in a fight (691.992),
  its sets closed in it and the re-bind was queued ("rebuild queued until the fight ends", 693.313); a pop-up's
  set came up (693.380), and the press of {bottom} that closed the menu had its release go to the pop-up; at the
  fight's end (694.172) the queued re-bind waited for the pop-up ("rebuild waits for the game's window to let go
  of the pad"); when it went (694.798) "12 buttons taken from the game" and the next press was FamiliarPad's.
  Promises 18 to 20 stay seen working in part: still in no file are a bind made in a fight (335.644 "bind
  changed" was out of one), Double Tap, a FamiliarPad menu's keys over a re-bind, the spellbook, the Game Menu
  arm, and wheeltest.
- **Seen (same file).** Re-binds after a game set closed, with the writer: 8.7 and 8.8 ms early in a session
  (about 15 before) and 12.2, 16.7, 17.3, 20.0 ms later (31 to 34 before): about half, in his game, where the
  twin's instruction count fell to 22%. The Lua memory pair rises 234 to 250 KB on fast and slow ones alike (the
  twin says +164 KB) while all add-ons' Lua memory was about 328 MB early and 416 MB later, and one step shows a
  fall ("re-bind (crossbar slot changed) 5.6 ms · 253082 KB -> 241860 KB", a collection inside it). So the pair
  does not settle whether the slower later re-binds are the collector or the game's side of the calls: unproven
  either way. Since then the speed line is split ("buttons" up to the writer's Commit, "after" for the rest:
  BINDS_APPLIED's listeners and the recorder's state block).
- **Seen (the author's 6:39 PM file, 12 Dec).** Blocked calls named after another add-on are the game's own when
  they follow the game's controls stack: each "ScriptErrorsFrame_N set off / set on" pair is followed by the
  same 5 + 3 blocked calls about every 13 ms, with no re-bind line of FamiliarPad's between them, and its
  re-bind was queued for the fight's end. The blame name alone proves little (a hook of ours running inside an
  execution GatherMate2 already tainted would be blamed on GatherMate2 too): it is the pattern that shows it.
  Totals in that file: 1,371 `SetOverrideBindingClick` and 70 `SetOverrideBinding` blamed on GatherMate2, 316
  on Goldwright, 678 "BuffFrame.lua:1234 ... secret number value, while execution tainted by 'GatherMate2'"
  error-window lines, from opening and closing the world map in a fight (GatherMate2's pins: secure.md).
  Since then a repeat folds into a count on its first line (`Core/Log.lua`, `tests/test_logfold.lua`).
- **Seen (the author's 7:52 and 7:54 PM files, 12 Dec, build 71346).** The login self-test (`/fpad dev selftest`,
  Core/SelfTest.lua) ran 3.8 s after each login, out of a fight, and wrote "selftest end: 16 PASS, 0 FAIL": the
  game's controller code 29 of 29, Game pictures 449 of 449, Look pictures 37 of 37, FamiliarPad's Lua errors
  0, refused actions naming FamiliarPad 0. Its font lines measured the game's own text widths, now the twin's
  (ForeverTwin `tests/test_facts_seen.lua`): "Main Menu" is 58.7 / 69.9 / 89.6 / 112.5 wide in
  GameFontNormalSmall / GameFontNormal / GameFontNormalLarge / GameFontNormalHuge, one line 10.1 / 12.3 / 16.0
  / 20.3 tall.
  Twin: tests/test_selftest.lua "the block is written 3 s after login, with Debug off"
- **Seen (the author's game, 16 Dec, his screenshot; saved file of 14 Dec, build 71346).** The copy box: `/fpad
  debug copy` opened with nothing in it while the log held the full 3,000 lines, 325 KB, handed to the box's one
  multi-line EditBox as one text. The check's 11 KB report drew nothing the same way (8 to 11 Dec, now read-only
  lines). Hitlist's box, the same make, draws in the game with at most 500 lines. Where the game's limit lies is
  not known, so the box gets one page (`ns.LogPages`: at most 150 lines and 8,000 letters, newest first, {lb} /
  {rb} for older and newer), each page headed with the version, game, device and other add-ons; an empty log
  first runs the check, whose results are kept with Debug off. A page drawing in the game is not seen yet.
  Twin: tests/test_logcopy.lua "one page, not the whole log".
