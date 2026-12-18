# The model: who owns what, and where it is saved

Read this before designing or fixing anything that saves, shares, places or binds. It is the author's
decisions, one line each, with the date. `CLAUDE.md` ("Design before code") says how to design; this page
says what is already decided. Principles don't produce these: they are his choices, and a design that
contradicts one is wrong however well it is argued. To change one, ask him on a card and wait.

A thing has one owner (one module) and one saved place (account `FamiliarPadDB`, or character
`FamiliarPadCharDB`). If you find two of either, that is a bug in the ownership: fix that, add nothing on top.

## The one rule behind the split (18 Dec, card "Match the game")

Save things where the game saves the like thing, so nothing surprises a player:

- Settings and looks: the account, as the game's options are.
- Key bindings: the account, with a Character Specific Keybindings switch, as the game's are.
- What sits in action slots (spells): the character, as the game's action bars are.

A new character therefore starts with everything the account has and nothing to set up. There is no
starter set, no "copy from character" and no second copy of anything kept in step by hand (a Starter Set
was built and removed the same day, 18 Dec).

## Things, owners, saved places

| Thing | Owner | Saved | Decided |
| --- | --- | --- | --- |
| What a press does (the keys) | The key owner (`Core/KeyOwner.lua`); nothing else writes a key | - | 14 Dec |
| On or off as a whole | `Core/Lifecycle.lua`: off while the game's Gamepad mode is off, the game left as it was | - | 14 Dec, "Everything off" |
| A shared bind: command, special action, item, quick chat, account macro, a ring every character has | `Core/Shared.lua` | Account, every spec | 18 Dec |
| A spell, a character macro, a class, pet or own ring on a button; anything in a game action slot | `Core/Binds.lua` | Character, per spec | 18 Dec |
| Character Specific Keybindings (Off at first) | `Core/Shared.lua` | Character | 18 Dec |
| Rules on a button; Out of Combat Buttons | `Core/Binds.lua` | Character | 18 Dec |
| A ring's contents | `Core/Rings.lua` | My Account rings: account. Every other ring: character | 18 Dec |
| A Button Layout (groups of buttons, their places, their art) | `Core/BarLayouts.lua` | Account | 16 Dec |
| Which Button Layout is in use | `Core/BarLayouts.lua` alone. A Screen Layout only remembers a name and asks for it when switched to | Account for all specs; This Spec Only is the character's | 18 Dec |
| A Screen Layout (every piece's place, size, shown or hidden, which Button Layout, looks) | `Core/ScreenLayouts.lua`, on the game's Edit Mode layouts | Account | 17 Dec |
| A piece's place on the screen | The piece itself, kept per Screen Layout | Account | 16 Dec |
| The Experience Bar: which shows, its place, its size | Its own Edit Mode piece and its own settings | Account | 18 Dec |
| Settings (Interface, Targeting, Bags, Hide Chat's look and the rest) | Each setting's own module | Account | 8 Dec on |
| Hide Chat on or off now, Immersion, Interact's Attack line, totem picks | Its module | Character | 12 to 18 Dec |
| A Saved Profile (binds, rings, the Screen Layout's name): a save the player makes and copies in by choice, never made or applied for them | `Core/Profiles.lua` | Account | 10 Dec |
| Undo for binds and for the bar | `Core/Binds.lua`, `Core/BarLayouts.lua` | Character | 10 Dec |

## Decisions that a design must keep

Binding
- A spell, or any action, may sit on several buttons. Putting it on a button never takes it off another.
  Only picking a button's action up (Quick Bind's move) moves it (18 Dec; the 9 Dec "move" was a mix-up).
- One way to pick an action, everywhere: `UI.ActionTabs` / `UI.ActionRow` / `UI.ActionGrid`, spellbook
  tabs in one row on top on L2 / R2, all in view, the actions the whole width (rules 9 and 10; 18 Dec).
- Untouched, every button does what the game's own pad did. Nothing has to be bound first.
- Never re-bind in a fight; the press decides in secure code (rule 3).
- Every bind can be undone: Undo for the last change, and Reset Keybindings back to the game's (10 Dec).
- Forms and stances (18 Dec, approved as a board, not built): any trigger set may change with forms, each
  set its own choice (Off / Whole Set / Face Buttons / D-pad), not only the game's one set. A form's
  buttons can be set without being in the form. An empty form button: a setting, Do Nothing by default,
  Usual Action as the other choice. The switch sits in Keybindings, where players look, not Interface.

Screen
- One room. Everything on the screen, the inside of the bar too, is edited from FamiliarPad Edit Mode,
  which works as the game's Edit Mode does (17 Dec).
- No piece owns or drags another. The Experience Bar is not part of a Button Layout in any way: no spot,
  no Place setting, no layout that switches which bar shows (18 Dec; he called a flipped default "a hack").
- A Button Layout owns only its inside. A Screen Layout rearranges and restyles; it never changes what a
  button does (17 Dec).
- Ready-made Button Layouts ship, and one is in use untouched. A new one starts from a ready-made or a
  copy (16 Dec).
- Both kinds of layout are shared by a code: a Button Layout by its own, a Screen Layout by
  `FamiliarPadScreen1:`, which carries the Button Layout whole. A code carries the screen size it was
  made on and is fitted to the screen it lands on (16 and 17 Dec).
- First login of any character, at any screen size: laid out cleanly, nothing overlapping (rule 4's
  three sizes), with no nudge for one case (18 Dec).

Hiding and fading
- Immersion Mode follows Hide Chat's (Forever Chat Toggle's) group flow by the same rule logic
  (`Core/ChatHide/State.lua`), with four rules of its own on Interface › Immersion: Invite Received
  (Reveal), Join Party and Join Raid (Keep Shown), Leave Group (Restore Solo). A press inside a group
  wins until it is left. Chat stays Hide Chat's: Immersion never moves chat for a group (18 Dec, card
  "Chat's 4 rules, own rows").

First minute
- Skipping everything still gives a working pad. The first launch asks one question and offers a tour
  that changes nothing; Skip ends it at any page. Never a wizard that must be finished (15 Dec).
- Turned off (the game's Gamepad mode off, or the add-on disabled), the game is as it was: its own binds
  and settings are held through the ledger and put back, never overwritten (rule 14).
- The game's windows are never opened, closed or hidden by FamiliarPad (rule 11 and its written exceptions).
- FamiliarPad's own Lua errors never go to the game's error window: its log, /fpad check and one chat line
  a session (the author, 18 Dec, card; Controller Forever's way since 3.9.44). One there left the game's
  controller keys tainted until a /reload (`ns.ReportError`, docs/facts/taint.md).

Changing what is saved
- A change of saved place ships with its move of existing data in `Core/Upgrade.lua` (a numbered step,
  tested): what a player already has stays theirs and still wins; only empty places take the new
  shared value (18 Dec, shared binds promise 8).

## When this page is wrong or silent

- The build disagrees with a line here: say so, find which is right from the spec (`docs/SPEC.md`) and
  the date, and fix the wrong one. Don't build on the disagreement.
- The page is silent: it is a new decision. A choice of owner or saved place goes to the author on a card
  and waits (CLAUDE.md). Add its line here in the same commit as the build.
