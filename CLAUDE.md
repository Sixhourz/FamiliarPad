# FamiliarPad

Why it exists (the author, 11 Dec, the grounding for all future work): FamiliarPad extends WoW Forever's gamepad where Blizzard doesn't let you, while keeping function, behavior, flows and look familiar to someone coming from Forever's own gamepad, from the controller to the interface. Every choice is checked against that.

The author's controller addon for WoW Forever (1.60.1, interface 16001). Public on CurseForge, GPL-3.0.

## Read first

- `docs/SPEC.md`: links to the spec doc and mockups, and the build order.
- `docs/facts/INDEX.md`: what is known to be true of the game for a controller addon, one file per
  subject, each fact with its proof, and where to look things up. Read the subject's file before building
  or fixing; add what a fix taught to it in the same commit (each file under 10 KB: split it past that).
- `docs/MODEL.md`: who owns what and where it is saved (account or character), and the author's design
  decisions a new design must keep. Read it before designing; add a new decision's line with its build.
- `README.md`: what it is and how to test.

## Working with the author

- Plain words. Product choices (what he sees, how much of his time) are his; technical
  choices are yours: decide and tell him.
- Wording: Blizzard's exact strings in Title Case (Keybindings, Unbind Key, Not Bound,
  In Combat, Out of Combat, Edit Mode).
- Nothing counts as working until it is seen in the game. Say exactly what was tested where.
- An in-game failure is closed only when the twin shows it: a test that fails with the fix taken out, named
  on its fact in `docs/facts/` as `Twin: tests/<file> "<check message>"` (restructure plan, 12 Dec).
- Don't stop after each piece for his OK (the author, 10 Dec): mock up, review, build, test, move on; he
  tests everything in the game at the end of the day from one checklist. A product choice goes to him as
  a decision card, and work goes on with the recommended option meanwhile.
  Two things wait for his answer (18 Dec, Design before code): a change of who owns a thing or where it
  is saved, and the design of a new feature. The reading, the spec and the mockup go on; the code waits.
- The spec doc and the mockups are kept up to date with the build, and his comments on them are answered
  (the author, 8 Dec).
- Screens are checked against the UI/UX rules and their 24-question review
  (https://claude.ai/artifact/SLZBygfmDGT9t1wTer9rXr). Speed is measured with the game's profiler
  (`C_AddOnProfiler.GetAddOnMetric`), not guessed.
- After a big build, run the `review-build` skill before telling him it's ready (a fresh read, so he is not
  the first tester); not on every push.
- When something doesn't work in the game, read how the game itself and Controller Forever do it before
  the next attempt (the author, 9 Dec), and when building something either already has. They are
  evidence of what works, not the answer (18 Dec, Design before code). Rule 1 still holds: facts only,
  own code.
- The mockups canvas (link in `docs/SPEC.md`) has one page per part of the add-on (the author, 12 Dec):
  `start`, `window`, `keys`, `rings`, `targeting`, `bars`, `bags`, `settings`, `setup`, and `archive`.
  Every board in `project/canvas.json` carries its `page`; a new one goes on its part's page, in the
  "Boards not built yet" row (moved up to "Built" once built), with the frame on a free spot. Re-read
  `canvas.json` just before each publish. Link a board as `#artboard-<Name>`, a page as `#page-<id>`.
- Mockups always use the game's actual in-game UI elements (the author, 12 Dec, said more than once): real atlases,
  textures, frames, glyphs and icons from the game files, FamiliarPad's own built look, or his screenshots. Never
  invent a stand-in, a flat or dashed placeholder, or a look of your own, and never deviate from the real element.
  If the real one can't be found, say so on the board and ask; don't draw a guess.
- The live pages show only the current build and plans that are approved or waiting on the author's decision
  (the author, 12 Dec, after an old board was taken for the plan). When a build changes or drops a design, the
  thread that pushes it moves the old board to the `archive` page in the same step: title starts
  `ARCHIVED <date> (<why>):`, laid out under its old page's heading. So does a board the author declines or
  never picks. A board still right but drawn in an older window gets "redraw due" in its title until redrawn.

## Design before code

What good looks like (the author, 18 Dec). Every design is judged against these three:

- Seamless: it works untouched. No setup, nothing to save by hand, nothing to learn first, and the same
  behaviour everywhere. Where the player already has a habit from the game, nothing asks them to unlearn it.
- Configurable: where reasonable players would want it another way, it is a choice and not our opinion
  built in. The default is the least surprising one. A setting must make sense to a player without a word
  about how the code works.
- Flexible: each piece stands alone and combines freely. One owner each (one module, one saved place,
  account or character), and no piece reaches into another's.
- When they pull apart, Seamless wins: it must work untouched, and the settings are for those who look.

A change is a hack when it leaves the cause in place and adds something on top to hide it: a new setting,
a flipped default, a flag, a fallback, a special case, a second copy of data kept in step by hand, or a
nudge to a number. Never ship one without saying that it is one. A setting the author asked for by name is not
a hack, and neither is a choice players would really want.

Before changing code for anything bigger than a one-line fix, post a design note in the thread (five
short lines, plain words), then build:

1. Need: what the player is trying to do, in one sentence, as a problem and not a solution. If the author's ask
   names a solution, say what need you read behind it.
2. Evidence: how the game does it, how Controller Forever and ConsolePort do it and whether they did it
   well, and any other pad game that solved it well. Say where you read each one; say "not read yet" for
   one you haven't, and read it before you recommend or build. These show what players are used to and which
   mistakes are known. They are evidence, never the menu. This replaces "check Controller Forever first".
3. Options and the move: for a new feature or a design question, include at least one option made from
   the need alone that copies none of them. Name the move of the one you recommend: Match the game, Extend
   it (same idea, more range), Depart from it (say what we don't like), or New. Choose by the three
   principles, not by where the idea came from, and say in a line how the pick does on each of the three.
   An option that keeps a hack is never the recommended one while another option removes the cause,
   however much bigger that one is: say its size and let him choose.
4. Owner: which one existing thing owns this. If two things own it, that is the bug: fix the ownership.
5. Change and hack check: what removes the cause, and what gets deleted. Prefer removing a concept to
   adding one. If the change adds anything from the hack list, say why the cause can't be removed now and
   what the proper fix is, and ask on a card before building.

- When his ask conflicts with an earlier decision of his, or would break a habit players have from the
  game, say so in one line, ask on a card, and wait for his answer: build neither way meanwhile. An
  earlier decision of his doesn't settle it; he may not have known the game's way then.
- A bug: state the root cause and what else shares it before fixing. If another thread is fixing or
  patching the same cause, tell the coordinator so one thread fixes the cause.
- Decision cards on a design: say which move each option is. Where the game has its own way, that way is
  one of the options. Recommend by the principles and give the reason in their words.
- A choice that changes who owns a thing or where it is saved (account or character, which piece owns
  which), and the design of a new feature, wait for his answer. The reading, the spec and the mockup go
  on meanwhile; the code does not.
- Size the process to the change. A typo, a number, a label, or a setting he asked for by name: do it now,
  with no note, no card and no waiting. If you see a simpler form of what he asked (an Off choice on a row
  that exists, not a second row), build that and tell him. If you doubt the change fixes what he saw, make
  it anyway when it is harmless and say what you doubt in the same reply.

## Rules

1. Own code only. Controller Forever is All Rights Reserved: read it for facts, never copy.
   MiniPie and Hitlist are the author's: their code may be reused.
2. Globals: only `FamiliarPadDB`, `FamiliarPadCharDB`, `SLASH_FAMILIARPAD1`, `SLASH_FAMILIARPAD2`, and named secure buttons
   the tests list. The tests fail on any other.
   Named tooltips (their lines and health bar too) are allowed one by one in `TOOLTIP_GLOBALS`.
3. Never re-bind pad buttons during a fight; the press decides in secure code.
4. Every screen passes the layout check (`tests/test_layout*.lua`) at 1280x800, 1920x1080 and
   3440x1440, with the longest names.
5. Every atlas is in `KNOWN_ATLASES` in `tests/verify.py` with where it was seen.
6. Commits: author Sixhourz with the GitHub no-reply email (50267605+Sixhourz@users.noreply.github.com), plus a Co-Authored-By line for Claude.
   Messages in Git's standard form: an imperative subject of 50 characters or fewer, a blank line, then a
   body wrapped at 72 that says what changed and why, never the conversation (who asked or said what).
   The commit-msg hook checks it.
   Work goes to `main` once tests pass. Commits made on the author's PC need his written go-ahead.
7. Never ask for, print or write the CurseForge token; it lives only in GitHub secrets.
8. A button is never spelled out in a text the player sees: name it as a token (`{lt}`, `{bottom}`,
   `ns.BindKeys`), which `UI.Text` draws as the button's picture. The tests fail on a name.
9. Reuse before writing (the author, 9 Dec): one list, one helper, one widget for each thing, used everywhere it shows
   (`ns.SPECIAL_ACTIONS`, `UI.ActionTabs`, `UI.ActionGrid` / `UI.ActionItem` for every list of actions, `UI.Tab`, `UI.Round`, `UI.PickLines`). Look for the one that exists and extend it.
10. Spells are shown in the spellbook's own tabs, never as one list with spec headings (the author, 10 Dec,
   asked more than once): every picker of actions has one row of tabs on L2 / R2 across the top of its
   actions, every tab in view and the same width, the actions the picker's whole width under it (the author, 18 Dec,
   board ChooseActionTopTabs, card "Every action picker"; it replaced the 11 Dec column), General and each spec with
   the spellbook's picture and name, then Items, Macros, Special actions. The D-pad reaches the row on every picker:
   Up from the actions' first row goes onto it, Left / Right step through the tabs, Down goes back to the actions
   (`strip:Pad`, `UI.PickMove`). Use `UI.ActionTabs` and `UI.ActionRow`. `tests/test_spelltabs.lua` and verify.py's spell-list check fail on any other way.
   One exception (the author, 11 Dec 4:54 PM, mockup OK'd 4:51 PM): Keybindings › All Actions, whose L2 / R2 stay the window's page tabs, so its row is
   reached by the D-pad only and a line over it says so in words (`UI.ActionRow`'s `head`). verify.py allows that on `UI/Pages/AllActions.lua` alone.
11. The game's windows are never opened, closed, hidden or marked from FamiliarPad's code (the author, 10 Dec;
   docs/facts/controller-interact.md, "The game's controller mode"). One written exception (the author, 12 Dec 1:23 AM CT): Hide Chat
   (`Core/ChatHide`, Forever Chat Toggle's engine, copied) hides and shows the game's chat frames with Hide() / Show(),
   with all of its guards: no hide while a chat edit box has focus, a chat frame is in the focus manager's
   `shownFrames`, or Blizzard's Settings is open (retried every 0.05 s); protected frames untouched in a fight;
   with the controller interface on and Reveal While Typing off, the edit box's focus is left alone; a toast click
   only reveals, a feed click opens nothing with the controller interface on; the controller interface is only read.
   Change none of them, and don't "improve" it to alpha only. verify.py fails a call that breaks one.
   A second written exception (the author, 16 Dec: "It should do their respective functions"): the bar's Menu
   Buttons and Bag Buttons (`UI/BarButtons.lua`, Classic's) open the game's windows on the player's own click,
   the Main Menu ring's way: unnamed secure buttons whose macro clicks the game's own micro menu or bag button.
   Only on a click, never by FamiliarPad's code by itself; made out of a fight, moved and shown only out of one.
   Moving is not opening (the author, 18 Dec, card "Yes, with a stand-in box"): the World Map piece
   (`UI/WorldMapPlace.lua`) sets the game's world map's points to its Edit Mode place after the game shows or
   lays it out, and nothing else on it.

12. The author's personal name is never written anywhere in the repo: code, comments, docs, tests,
   shipped text or commit author (the author, 12 Dec: the add-on goes public). Write "the author", or
   "the player" where it means whoever plays. Commits follow rule 6. The old history is cleaned before
   the repo goes public (`docs/PUBLISH.md`).
13. The game's private controller code (GamepadMode, its FrameControlsManager, SmartNavigation, the key stack,
   the game's pad bar, bag, Start wheel, Edit Mode) is read through `ns.Game` only (`Game/`, its lines in
   `Game/CONTRACT.lua`), and a walk of a game frame's children through `Game.Children`. verify.py's
   `GAME_DOOR_WAITING` lists the files not moved yet; it only shrinks.
14. FamiliarPad is off, with no exception, while the game's Gamepad mode is off (the author, 14 Dec 9:14 AM CT:
   "Everything off"; `docs/facts/gamepad-mode.md`). Every file that listens, hooks, ticks, adds a `/fpad` word,
   makes a frame of its own or sets a script is a part: `local part = ns.Part("Name")` (`Core/Lifecycle.lua`),
   and goes through its doors (`part.On`, `Listen`, `Hook`, `HookScript`, `Command`, `After`, `Ticker`), never
   `ns.On` or `C_Timer` itself. What changes with the mode goes in `part.Enable` / `part.Disable`; never ask
   whether the mode is on anywhere else (`part.on` for the file's own drawing). A part runs in both modes only
   with a reason (`{ always = "..." }`, `ALWAYS_PARTS`). Own unprotected frames hang from `ns.Layer`
   (`LAYER_KEPT` says which may not); a game setting is held through the ledger (`ns.Hold` / `ns.Release`,
   `LEDGER_KEPT`); keys through the key owner, which sleeps with the mode off. A timer dropped at off
   (`part.After`) must leave no flag set behind it: clear it in Enable. Events missed while off are not
   replayed (but the login and the world's first): refresh caches and re-hook what an add-on loaded meanwhile
   needed in Enable. A game frame that may not change in a fight is put back through `ns.WhenSafe` from Disable.
   verify.py's `part_problems`, `layer_problems`, `ledger_problems` and `screen_problems` hold these; their
   waiting lists only shrink.
   `PART_OF` (Hide Chat's engine) and `PART_KEPT` (`Core/Init.lua`, `Core/Log.lua`: they load before the
   owner and hold the doors' own frame and hooks) never grow. The mode's one named read is `ns.PadModeOn()`,
   for a part that runs in both modes only; `ns.Active`, `ns.Asleep` and `ACTIVE_CHANGED` are gone and fail. `tests/test_padoff_clean.lua` switches every part
   on, turns the mode off and finds anything left.
   The owner answers three questions only: Gamepad mode, the part's own switch, a fight (mounted, vehicle,
   spec, Edit Mode and the like stay out of it; the order is in `docs/facts/lifecycle-order.md`). A part with
   its own On / Off setting says so once, `{ on = fn }`, and its setter calls `part.Look()`: never a second off
   path. A part that stops in a fight is `{ fight = "sleep" }`: never its own `PLAYER_REGEN_DISABLED` stop and
   `ns.WhenSafe` restart. Secure buttons and other one-time protected work go in `part.Setup` (once, out of a
   fight), never "made on first use if no fight". A screen that takes the pad is `part.Screen`: the owner
   refuses it (the off line, the game's red line), closes it at a fight and at off, newest first, and owns its
   keys (`screen.Keys`); a file asks `ns.ScreenIsOpen(name)` / `ns.ScreenOpen()`, never another screen's file.

## Releasing

On CurseForge as project 1870383 (`## X-Curse-Project-ID:` in FamiliarPad.toc); the page text and
screenshot list are in `docs/CURSEFORGE.md`. A pushed tag `vX.Y.Z-beta.N` uploads a Beta, `vX.Y.Z` a
Release (`.github/workflows/release.yml`: tests, `tools/release_check.py`, the tag's CHANGELOG section,
then the packager). Never push a `v*` tag without the author's go: it publishes to players.

## Commands

```
python -m pip install lupa
python tests/verify.py --jobs 4   # the full suite, 4 files at a time (serially it is over 30 min);
                                  # the engine (Sixhourz/ForeverTwin) at $FOREVER_TWIN or ../ForeverTwin,
                                  # at the commit in tests/TWIN_VERSION
python tests/verify.py words      # only the test files whose names hold one of the words
python tests/api_check.py         # every C_ call and event is in Forever's live API (ForeverTwin's check; also in guard)
python .githooks/guard.py test    # the full suite, and a record that this exact tree passed
```

The git hooks in `.githooks/` (on in a clone with `git config core.hooksPath .githooks`; the cloud setup
does it) stop a commit or push whose author isn't Sixhourz, that carries a personal name, that pushes a
`v*` tag (only with the author's written go, then `ADDONS_RELEASE_OK=1`), or whose tree hasn't passed the
tests (it runs them when no pass is recorded). Never skip them with `--no-verify`. Skills for this repo's
recurring jobs are in `.claude/skills/` (`review-build`, `draw-board`, `read-saved-file`).

The hated-wow MCP is pinned at 0.6.1: never `@latest` or another version without the author's OK.
wow-api-mcp (`.mcp.json`, Forever 1.60.1 API data) is pinned at 0.2.29, the version whose code was read
(16 Dec): look up whether a call or event exists in Forever before building on it; `tests/api_check.py` then fails any C_ call or
event the live build's documentation lacks (`api_allow.txt` for one seen in the game). Same rule: no other version
without the author's OK.

The game's stand-in (mock_wow, mock_secure, widget_api, the write guard) lives in ForeverTwin, not here. A fact
about the game in general goes there with its test (its CLAUDE.md); then move the pin here once the full suite
passes on it. What a catch of the write guard may write is in `tests/guard_allow.lua`, one entry per file and target.
