# Changelog

Each release has a section, newest first: Added, Changed, Fixed, Removed, Known issues.
Plain words: what a player notices, not what the code does.

## Next beta (not released yet)

### Added
- Peek Map shows your corpse while you are dead, in the world map's own corpse mark, so you can find your body without opening the map.

### Changed
- Keybindings › Config › Start Goes Back First is now On by default: Start closes what is open first, then clears your target, then opens the Main Menu. Turn it Off there to have Start open the Main Menu at once.
- New controller pictures, FamiliarPad's own, on Your Buttons, Your Controller, Home and the setup guide: Xbox, DualShock 4, DualSense, Switch Pro, Steam Deck, Steam Controller, Legion Go S and Legion Go 2.
- Legion Go S and Legion Go 2 are now two choices in Your Controller, each with its own picture and its buttons where they are on it.

## 1.0.0-beta.5
Screen Layouts (each Edit Mode layout keeps its Button Layout and looks), New Button Layout from nothing with 22 more pictures, binds shared by every character, a Totems ring for Shamans, every action picker's tabs in one row on top, and FamiliarPad fully off from the first moment of a login with Gamepad mode off.

### Added
- Shamans: a Totems ring with one totem for each element (Earth, Fire, Water, Air) and Drop Next Totem. Point and let go to drop one. Drop Next Totem, in the ring or on a button of its own (Special actions), drops your four totems one press at a time; after a fight, or 15 seconds without a press, it starts again at Earth. Pick each element's totem under Rings › Totems: A on a totem makes it that element's, X leaves an element out. Earth Totems, Fire Totems, Water Totems and Air Totems are rings of every totem you know of that element.
- Screen Layouts: each of Edit Mode's layouts now also keeps the Button Layout in use and the look of the experience bar, the cast bar, the crosshair and the bar's empty slots and pictures, so picking a layout changes the whole screen, and picking the old one brings it all back. Share Layout gives the whole screen as one code; Import Layout adds it as a new layout, fitted to your screen, never over one of yours. Binds, rings and how buttons behave are never in it.
- Customize Bar inside Edit Mode: RB on the bar goes inside it, and the map, the experience bar and every other piece stay on screen and can still be moved. B goes back out.
- New Button Layout starts one from nothing. Add Piece adds groups (Both Diamonds, Face Buttons, the D-pad, Row of Eight, Row of Twelve, Grid, or a copy), art by kind, Menu Buttons, Bag Buttons and the Held Buttons Plaque. A group can show L1 and R1, and L3 and R3, too (More Buttons).
- 22 more pictures for the bar, the Diamond Frame, and four more ready-made Button Layouts: Heavy Bronze, Battle Bar, Dragon and Stone Row.
- Experience Bar › Height › Keyboard: one thin bar in the game's keyboard experience bar look.
- Binds are shared by every character, as the game's key bindings are: Mount, menus, targeting, items, quick chat and account macros you put on a button show on every character, new ones included, and taking one off takes it off everywhere. Spells stay each character's own, as the game's action bars do, and a character's own action on a button wins. The Button Layout you pick for all specs is every character's too. Keybindings › Config › Character Specific Keybindings keeps one character's binds its own. Nothing changes on your characters at the update but their empty buttons getting the shared ones.

### Changed

- Immersion Mode in a group works like Hide Chat: an invite shows everything for 3 seconds, joining a party or raid shows everything while you're in it, and leaving puts Immersion Mode back as it was. Start Immersion inside a group fades again until you leave. Change each under Interface › Immersion › In a Group.
- Choose Action, All Actions, Add To Ring and a button's Rules show their tabs in one row across the top, every tab in view, and the actions under them use the whole width: Choose Action shows four a row, up to seven rows. Up on the D-pad from the first row goes onto the tabs, Left and Right move along them, Down goes back.
- The experience bar is no longer part of any Button Layout: it stays where you put it in Edit Mode when the bar moves, and Classic's two rows sit together with no gap for it.
- Bar Layout is now called Button Layout, and Edit Mode's Layout is the Screen Layout.
- Gryphon Row: the frame goes round the buttons only, each in the keyboard bar's slot, with the button pictures under it.
- The Diamond Frame replaces the old Bar Frame everywhere; a Button Layout of yours that used it gets the Diamond Frame.
- No Button Layout changes which experience bar shows any more.
- The game's Input Legend (the list of buttons at the top left) is turned off while FamiliarPad is on, since its lines name the game's own uses of L1, R1, L3 and R3, not yours. It comes back when Gamepad mode is off. To keep it anyway, tick Show Input Legend again in the game's Options › Gamepad: FamiliarPad leaves your choice alone after that.
- Quick Chat's ring shows each phrase's words in its slice (On my way, Pull now, /wave) instead of a letter picture, so you can read what you're about to say. The one pointed at turns gold. A phrase in any other ring, and the Rings page, show it the same way; spells and items keep their pictures.
- The Legion Go S picture (Your Controller and the button pictures) is now the real handheld, made from Lenovo's photo, with the two halves on a grip instead of the screen.
- Interact Prompt (Targeting › Interact) is On out of the box: a plate names the button and the thing whenever something you can use is in reach. If you had turned it Off, it stays Off. On a button with nothing of your own on it, the press is the game's Interact as before.
- A spell (or item, macro, ring or other action) can sit on several buttons, as on the game's own bars. Bind from the spellbook, Choose Action and Keybindings › All Actions put it on the button you press and leave it on the buttons that already had it. Picking up a button's action in Quick Bind and putting it elsewhere still moves it. FamiliarPad's default targeting and the game's own face button actions (Jump, Back...) still move off their default button.
- Choose Action (Quick Bind and Keybindings › Your Buttons) is up to twice as tall: up to eleven rows of actions instead of four. Where the screen has less room it shows fewer rows and scrolls, never fewer than four, so nothing is drawn smaller.

### Fixed

- With Gamepad mode off, FamiliarPad is now off from the first moment of a login: the game's experience and reputation bars no longer stay invisible, and your Edit Mode layout's Button Layout is no longer changed.
- Ending Immersion Mode after joining and leaving a group brings chat back; before, chat could stay hidden.
- The game's AddOns list shows FamiliarPad's own logo beside its name, not the game's gear.
- A new character, or a first login, no longer draws the bar over the experience bar. The bar keeps the bottom edge you placed it at whatever Button Layout a character uses (a taller one grows upward), and it always sits just above the experience bar when that is under it.

## 1.0.0-beta.4
A bigger patch: build your own bar (Bar Layout and Customize Bar, with Gryphon Row, Classic and Cross Hotbar ready-made), Peek Map, Edit Mode's Pieces and Layout panel with the game's layouts, Bags On The Side, and Quest Options in the objectives tracker.

### Added
- `/fpad perf` now also says which part of FamiliarPad took its time (the bar, Hide Chat, the recorder and so on), in ms a frame, and each part's slowest single run. It needs Debug's speed layer on; with it on, the same line is also written to the log every 30 seconds.
- Bar Layout on Interface › Bar takes the place of Layout and Show All Bars. Left and Right on the D-pad step to the next bar layout; its list shows each one on the real bar as you move down it, and the bottom face button uses it. Your own come first under Yours, then the ready-made ones. Under it: Customize Bar, an Undo row for 10 minutes after a Customize Bar, Delete or Import, Quick Bind, and Used By (Every Spec or This Spec Only). A setting a bar layout turns on shows in a row under Bar Layout while it is in use.
- Your Bar Layouts: Duplicate (a copy of the bar layout in use, ready-made or your own, used at once) and Import, and with one of your own in use, Rename, Share and Delete. Share shows the bar layout as a code (no spells, no character); Import never replaces one of yours, and a code that breaks a rule changes nothing and says which rule and what to do. A saved profile carries its bar layout's name, and the bar layout itself when it is your own.
- Customize Bar: change the bar on the real screen. Each group of buttons and each picture is a piece with a box, moved, nudged and sized as in Edit Mode. The left face button opens a piece's Settings: whose actions a group shows (Actions), when it is on screen (Visible), its size, its buttons and its name. The top face button adds a group (a copy of the one picked) or art from the game's own pictures, such as the gryphon. Edit Buttons goes inside a group: move, size, reshape or hide each button, add L1, R1, L3 or R3, pick an Arrangement or tidy it. A ready-made bar layout is copied first and never changed. R1 shows the bar as it is with each set held; View lists every piece. The mouse works too. Reached from Edit Mode: pick up the bar, then Settings › Customize Bar.
- Objectives tracker: the top face button on a quest (in View Objectives) opens Quest Options beside it: Focus, Share in Chat, and how the tracked quests are sorted (This Zone First, Focused Quest First, Sort Quests, Completed Quests, Objective Done Sound). A choice sorts the tracker at once. Press the top face button again for the game's own Options (Details, Map, Untrack, Abandon). The same settings are on Interface › Game Tools › Objectives.
- Bags On The Side (Interface › Bags, On): the pictures of your worn bags now stand in a column on the left of the bag instead of in front of each bag's slots, so the grid holds only items. Moving through the slots is the same; Left from a row's first slot goes to the bag on that row and Right comes back. Every press on a bag (pick it up, collapse it, Manage Bag, the shoulder buttons from bag to bag) works as before.
- Edit Mode's panel, Pieces and Layout: press the left face button with nothing in hand. Tick which pieces get a box to move (the game's own, in its groups and words, and FamiliarPad's), even while they are hidden; Show Grid with its size, and Snap to Elements.
- Layouts: switch between the game's Edit Mode layouts from the panel, and make a New, Copy, Rename or Delete one. FamiliarPad's own pieces (the bar, the rings and the rest) keep a place for each layout, also when you switch in the game's own Edit Mode.
- A saved profile remembers its layout and switches to it when put in.
- Edit Mode has a World Map piece: a box the size of the world map. Put it somewhere, and the map opens there each time, also when another window opens beside it, when it goes full size, and in a fight. Reset To Default gives the map back its own place.
- Edit Mode's Snap lines pieces up by their sides as well as their middles: a held piece's left side, middle or right side snaps to the same of any other piece, and its top, middle or bottom the same way, also to the screen's edges. A red line (the game's own Snap line) crosses the screen where it lined up, the piece it lined up with turns red, and the head says which. A D-pad nudge lands on the line without jumping.
- Peek Map: hold a button for a see-through map of your zone, drawn from the game's own map art and the parts you have explored, with your arrow, your party, the map pin and your tracked quests in the game's own marks. Let go and it is gone. It works in a fight and opens no game window. Put Peek Map (Special actions) on a button; size, opacity, place and Show Quests are on Interface › Minimap Settings.
- Peek Map shows the area of the quest you follow in blue, as the world map does (only with Show Quests and the game's quest areas on). Interface › Minimap Settings has Live Preview: on a Peek Map row, Peek Map shows at its place, size and opacity until you leave the row; the other rows ring the minimap.
- Three more ready-made bar layouts: Gryphon Row (one frame round the buttons, the gryphons at its ends, the experience bar along its bottom), Classic (the game's own keyboard bars, piece for piece at the game's sizes, with the menu and bag buttons, and FamiliarPad's experience bar between the rows) and Cross Hotbar (the four sets with L2 and R2 at the sides, showing their Double Tap set).


### Changed
- Edit Mode: a piece's Settings is now the left face button with the piece in hand (it was the top one). An All Settings line at its bottom goes to the piece's page in FamiliarPad's window.
- The bags keep the game's own frame, title and item borders. FamiliarPad adds only the item level on gear and the glow on the item the pointer is on (Interface › Bags › FamiliarPad's Look). Its own frame cut into the bag's picture and its title ran past the band.
- Main Menu › View Objectives is greyed when the game still holds the tracker with the controller back on the world (after the game's Options on a quest, or the mouse), where it would do nothing. It says to press View, which gives the controller back to the tracker.
- Classic's rows start with the face buttons, then the D-pad, then L1, R1, L3 and R3, as the keyboard bar's 1 to 4 lead it. L2 and R2 show over its top rows.
- `/fpad check` has two more lines, Interact Prompt plate and Other plates, which say whether each prompt plate wants to show, shows, and why not.


### Fixed
- Edit Mode now shows the Target Frame with no target. Pick its box and a sample Target Frame shows in its place, with the Target of Target under it when Interface › Target of Target is on, and both move together, as in the game's own Edit Mode. Your real target is left alone.
- `/fpad debug copy` (and Help › Debug › Copy Log) showed an empty box when the log was long. It now shows the newest lines a page at a time (the left shoulder button for older, the right for newer), each page headed with FamiliarPad's version, the game, the device and the other add-ons. With Debug off and nothing recorded, it shows the in-game check's results instead of nothing.
- Moving through the bags with Immersion Mode on: FamiliarPad no longer looks over every other add-on's window every two seconds while the pointer is up (everything shows then anyway), so nothing of FamiliarPad's runs on a timer under the bag.
- The item tooltip in the bags now sits beside the bag, as Interface › Bags › Tooltip Beside the Bag says, instead of over the bag's top corner.
- The item tooltip no longer covers the bag's item menu (Triangle): it hides while the menu is open and comes back when the pointer moves.
- `/fpad perf` now also names the add-ons that cost the most a frame just now, and with Debug on the log writes that list every 5 seconds while the bag or another game window has the controller, so a slow moment can be put on the add-on that made it.
- Quick Bind: holding L1 or R1 to look at its set and letting go without pressing anything no longer picks L1 or R1. Only a quick tap (let go within Hold Time, Keybindings › Config) picks the shoulder itself.
- Hide Chat: after a chat box opened with the controller lost its focus, chat could stay shown for good (Toggle Chat, Immersion Mode and the setup guide's Hide Chat page did nothing). Chat now hides again a second after the box loses focus.
- Objectives tracker: sorting no longer re-tracks quests while the world map is open (it froze the game), while a tooltip shows, or while the tracker has the controller; it waits and sorts just after.
- Quest Options: Focus keeps the list open and turns the row into Stop Focus. It used to close the list, so the next press turned the focus off again.
- The bar's menu and bag buttons come and go with the bar when its Show is In Combat or Out of Combat. They used to stay put during a fight.
- A setting a bar layout turns on that you turned off by hand stays off on that character, even after another character's login.
- Bags On The Side: the column's metal frame fits its width (its corners were drawn far past the column).
- Edit Mode's Layouts: New Layout shows its name properly and is put in use at once, and Rename opens a small one-line box over the panel with the old name in it (no longer the big paste box behind the panel). Rename Bar Layout and a group's name use the same box.
- Customize Bar: moving one piece far out no longer shrinks the whole bar, and backing out of Add Art leaves nothing behind. Add Button puts the new button where its group has room, never on another button.

### Known issues
- Classic and Gryphon Row draw the experience bar thin when there is little room: one bar, no words.
- Peek Map: if the game refuses the followed quest's blue area, Peek Map shows without it.

## 1.0.0-beta.3
A second patch: six pages after the first launch that show what FamiliarPad adds, one sizing rule for every screen, and the window tidied after a review of every screen.

### Changed
- One sizing rule for every screen size: each FamiliarPad box may take only its share of the screen, shrinks to fit it (never under three quarters of its size; past that it shows less, such as a second row), and never grows past its own size on a big screen. On a 3440 x 1440 screen at UI scale 0.64 nothing changes. On a handheld (the Legion Go S or the Steam Deck at UI scale 1), Quick Bind's box, the first-launch plate and Edit Mode's Options are a little smaller, and Not on the Bar is about full size again, still never wider than a fifth of the screen and never over the bar.
- A new resolution or UI scale while a FamiliarPad screen is open fits it again at once.
- Pieces in play (the bar, rings, prompts, the Experience Bar) are untouched: their Size in Edit Mode decides, as for the game's own.
- A What's New plate shows its time left: a gold line round its edge that shortens over its 10 seconds, then it fades (or your next press ends it). New Rank's plate shows its 60 seconds the same way.
- The Bags plate says what the top face button does on an item (Quick Bind, Split Stack, Inspect and more) instead of the bag's look. It shows only with Item Menu On and BagPad off.
- The window, tidied after a review of every screen:
  - One mark for the game's own settings everywhere: the blue Game tag (Your Buttons and Targeting Buttons too).
  - Rings look is now Rings › Look. Combat Tools is Game Tools. Game's Targeting is Targeting Options.
  - The setting to open FamiliarPad by holding both sticks in, and Motion and Sound moved to Keybindings › Config, under FamiliarPad's Window.
  - About text is shorter: a first line, then one fact a line (On, Off, In a fight).
  - A greyed row says why it is greyed, and a changed setting says so on its Default line.
  - Section and Tab left the prompt line: the rail and the tab strip show their buttons.
  - Tabs, headings and choices in Title Case; Color and Center as the game spells them.
  - Rows that open something say Open ›, Run › or Show Text ›; slash commands are in the About line.
  - Rings › Options: Clear All and Delete Ring sit last, under Start Over. A ring with no picture shows its first item's; the + card says New Ring.
  - Edit Mode's list says Open › instead of numbers; the place is in the About line.
  - Copy To Clipboard, Copy Log and Import say they need a keyboard.
  - Home: Changes in this version and All Changes, so What's New means one thing.

### Added
- After the first launch's controller question, six short pages show what FamiliarPad adds: Change Any Button, Quick Bind, Rebind Targeting, Rings, Edit Mode for the Pad and Hide Chat. They sit in the upper middle of the screen, bigger on a big screen. Each shows the thing with it where it can (your bar's face buttons lit, your targeting, a ring of your spells open, Edit Mode's boxes over the screen, chat hiding and showing slowly with a sample whisper and loot rows while hidden), says where to find it, and changes nothing. The dots show the pages you've seen. Next, Back, or Skip any time.
- What's New: Bank and Mail. The first time the bank or Send Mail opens, a plate says what the left face button does on an item there: To Bank, or Attach. Only with Quick Moves On and BagPad off.

### Fixed
- Home's What's New row, once you've seen all four, stays until you close the window, then it goes. It used to go at the next move of the D-pad, while you were still reading it.

## 1.0.0-beta.2
A patch for the first beta: a shorter first launch, the Legion Go S, and better handheld screens.

### Changed
- First launch asks one thing: is this your controller? Yes, or the D-pad picks another (the picture follows, the Legion Go S too). Nothing else changes; Help › Run Setup Again shows it again.
- Each new thing is said once, the first time you meet it: the bag in FamiliarPad's look, FamiliarPad's nameplates, the spellbook (any spell on any button), and Rings after FamiliarPad's window. A small plate, gone after a few seconds or your next press, never in a fight.
- Home's row is What's New: what you've seen in the game, each opening its page. New to a Controller? (Sets, Interact, Target, Main Menu, one at a time while you play) starts from there or from Help, never by itself.
- Help › What's New is now Changes in This Version.
- Progress Bars is now called Experience Bar, everywhere you see it (Interface › Bar, FamiliarPad Edit Mode, /fpad check). Its Background starts at None: the bars with no plate behind them (Dark and Light are still there).
- Quick Bind's Not on the Bar box is smaller on small screens and big UI scales (a handheld's 1920 x 1200 screen at scale 1 shows it at about two thirds), never wider than about a fifth of the screen, and back buttons go on a second row instead of making it long.

### Fixed
- A pad that Steam Input hands the game (SteamOS, or Steam on a PC) is found as a Steam Controller, not Xbox, also when the game's name for it starts with a run of letters and digits; Your Controller shows the name without them. The Steam Deck's own vendor and product numbers count too. Otherwise the game's own button style decides, as Controller Forever and ConsolePort do.

### Removed
- The setup guide's Default / Custom choice, its Custom pages (targeting, screens, moving) and the First Steps strip on the bar. Moving is set in Camera and feel › Moving.

### Added
- Your Controller › Legion Go S: its own picture and its two back buttons, Y1 and Y2. Pick it by hand under SteamOS, where Steam shows it to the game as a Steam Controller.

## 1.0.0-beta.1
The first beta of FamiliarPad: WoW Forever's own gamepad, with what it can't do added on top, in the game's look. Turn on the game's Gamepad mode (Options › Controls › Gamepad) first: FamiliarPad works on top of it and is off while it is off. On first load nothing changes; a short setup guide shows you around (`/fpad setup`).

### Added
- Quick Bind: change any button on your real bar, the face buttons too, on every layer (LT, RT, LT + RT, LB, RB, LB + RB), with a different action Out of Combat and a Hold action. Choose Action picks from the spellbook's own tabs, with spell ranks.
- Rings: hold a button, point the stick, let go. Class rings come ready made (Forms, Stances, Auras, pets, stones); make your own from spells, items, mounts and macros.
- The bar in Forever's own look, a cast ring on the crosshair, a cast bar in the game's art, crosshair looks, and experience and reputation bars made for the pad.
- Targeting on the shoulders, Start Attack per spell, Walk Group Frames, and prompts that show the button to press: Interact (Loot, Use, Talk), Player Options, the rez plate and New Rank after a trainer.
- Bags: the game's own bag in FamiliarPad's look, with an Item Menu, one press To Bank and Attach, and Clean Up.
- Chat: a keyboard in the middle of the screen, quick phrases, and Hide Chat (whispers as toasts, loot and money as short rows).
- Immersion Mode: one press fades chat, damage meters and the parts you pick for questing.
- Minimap Settings by the minimap, Point at Minimap, and Add-on Buttons (other add-ons' minimap buttons in one box).
- FamiliarPad Edit Mode: move the game's pieces and FamiliarPad's with the sticks.
- Profiles per character and spec, which you can copy as text to share.
- One window for everything (`/fpad`), driven with the pad, with Live Preview of each setting.

### Known issues
- This is a beta: please report anything that doesn't work. Type `/fpad debug`, do it again, then `/fpad debug copy` and paste the box in a comment with your controller and what you expected.
- Don't run it together with ConsolePort or Controller Forever.
- Bags: Item Tabs are not in this version.

## Before 1.0.0-beta.1 (development notes)
- Logging in with the game's Gamepad mode off and turning it on during a fight: FamiliarPad says once that it comes on when the fight ends (In Combat), and does then, with nothing blocked. Turned off again before the end, it stays off.
- In a fight, Quick Bind, Edit Mode, the setup guide, the chat keyboard, Minimap Settings, the bag's Item Menu, Point at Minimap, `/fpad listtest` and FamiliarPad's window all say no the game's way: its red "You can't do that while in combat" line (before, some said it in chat in their own words and some said nothing). The chat keyboard's "Quick Chat works now" hint went with it.
- Turning the game's Gamepad mode off now closes Edit Mode too (nothing saved), as it closes every other FamiliarPad screen; and the game's own {lb} picture under the party frames comes back (Walk Group Frames had left it hidden).
- Add-on Buttons opened in a fight and closed in it (a click, Gamepad mode off, or its switch Off) gives its keys back as the fight ends. Before, they could stay until your next press of one.
- A first login (or /reload) in a fight sets FamiliarPad's nameplate start values as the fight ends, not at the next login.
- With the game's Gamepad mode off (Options › Gamepad), FamiliarPad is now off with no exception: its bar, cast bar, cast ring, crosshair, progress bars, prompts and rings go and the game's own show as the game has them, every button is the game's, the game settings it changed go back, and its /fpad words say it is off (/fpad keys, check and debug still work); Add-on Buttons gives every add-on's button back to the minimap and its mark goes; Hide Chat shows chat and its Chat Button goes; Immersion Mode brings every faded part back and puts its game settings back; the Target Tooltip doesn't show; Sell Junk and Repair All don't run at a vendor; FamiliarPad's nameplate start values aren't set at a login with it off. Turning Gamepad mode on brings each back as you had it (chat hidden again, Immersion Mode fading again, the add-on buttons back in their box).
- New: New Rank Prompt (Targeting › Interact, On at first). After a trainer, when a button still holds an older rank of a spell you just learned, a plate says "{bottom} New Rank: Holy Light (Rank 4)" with "{right} Not now". {bottom} moves every button that held the older rank (every set, In Combat, Out of Combat and Hold, and the game's crossbar slots) to the new one and says so in chat; {right}, or a minute with no answer, leaves them and doesn't ask about that rank again. While it shows, bare {bottom} and {right} answer the plate only, never cast. Nothing shows while the trainer's window is open or in a fight. Rank picked on purpose (below) is left alone. One plate at a time: after the rez plate, before Interact and Player Options.
- Spells with ranks show their rank under the name in Choose Action, All Actions, Add To Ring and Your Buttons, as the spellbook does; an older rank than you know is in gold, and its About line says which rank you know.
- Choose Action: {top} on a spell tab turns the game's own Show All Spell Ranks On or Off (the same setting as the spellbook's), so each rank is its own item, newest first. A lower rank picked there stays that rank. Not for Warriors and Rogues, as in the game.
- Targeting › Interact: with Interact Prompt On, the table's first line now covers both "something to use" and "a target to talk to", so the page still fits at 1280x800.
- FamiliarPad Edit Mode: {lt} and {rt} now size FamiliarPad's cast bar while you hold it, as they size the other pieces (10 wider and 2 taller a press, the Cast Bar page's own range); Options has Width and Height apart. Before, they did nothing on it.
- The cast ring on the crosshair, the hold timer's ring and the XP rings fill behind the moving tip again. Before, the colour showed on the part ahead of the tip, so the progress seemed to vanish part way.
- Rings: the Rings page and Choose Action's Rings tab no longer offer another class's empty rings (a paladin saw Stance Bar, Demons, Healthstones and Pet Actions). Your class's rings show even before they fill (a hunter's Pet Actions with no pet out), so does Quest Items, and so does any ring that is on a button now, so you can see and change it. Your own rings always show.
- Walk Group Frames shows its buttons under your party or raid frames, where the game had its small {lb} picture: {lt} + {lb}, or the button you put the walk on. While you hold it, it says {dpad} Select. It shows under the plain party frames too, and goes while a game window is open.
- New: Player Options Prompt (Targeting › Interact, On at first). Out of a fight, with any player targeted (friend or enemy) or yourself, a plate shows the button that opens their menu, the game's own Inspect (bare {top} out of the box, or wherever you put the special action Inspect), with their name and the game's Inspect picture. Nothing shows when Inspect is on no button. It fades out when a fight starts. No new bind: the press is the game's.
- The prompt plates show one at a time now, in the Interact plate's place: the rez first, then Interact (Loot, Use, Talk), then Player Options. The next shows once that one is done, out of reach, or your target changes. Before, the rez plate could stack above the Interact plate.
- The bar's {lb} and {rb} buttons always show, as on the game's bar. With nothing on a tap of the shoulder, the button shows only the shoulder's name (L1 or LB) instead of a targeting picture, as an empty face slot shows only its letter, with no second button drawn round it; Show Empty Slots Off hides it. Before, it vanished.
- With a trigger set held, the bar's {lb} and {rb} buttons show what that set's press of them does, as the other slots do: {rt} held shows {rt} + {rb}'s action on {rb}. Before, they kept showing the bare tap.
- Edit Mode: the FamiliarPad Bar's box takes in the {lb} and {rb} buttons over the bar. Before, they stood outside it.
- The class ring is named for your class: Forms for a druid, Stances for a warrior, Stance Bar for any other class with one (it was "Forms and Stances" for everyone). A paladin no longer gets it beside Auras: the Auras ring is now the game's own aura list, in its order, the aura you are in glowing.
- Walk Group Frames works with nothing to set up: hold {lt} and {lb} together and {dpad} steps over your party or raid frames as they sit on the screen, targeting each, in a fight too. {lb} held alone is still its own set, whatever you put there. Targeting › Game's Targeting has a Walk Group Frames switch (On at first, with FamiliarPad's Targeting), Targeting Buttons lists it, and the special action Walk Group Frames on a button of your choice moves the hold to that button.
- Live Preview: the sample nameplates are drawn again the moment a nameplate setting changes (Style, Size, Buff/Debuff Scale and the rest didn't show until you moved to another row).
- Chat Rules: the Restart On New column is a little wider, so its heading no longer runs into Show For at the game's true letter widths (now measured from the game itself).
- Live Preview: Before and Now take turns only where the change is in something that moves or waits (Set change, the bar's cooldown, cast, alert and number samples, the progress bars' Motion, the ring's Open Animation and Tooltip Delay, the Interact Prompt's fades). Every other change shows at once and stays. The sample nameplates no longer replay their cast, and the Watch line sits under the sample instead of on its cast bar.
- Interface › Combat Tools › Minimap Settings: Zoom is now the first row, above the tracking switches.
- Add-on Buttons (Interface › Combat Tools › Minimap Settings, Off until turned on): other add-ons' buttons round the minimap go into one box, and the minimap shows one button, the game's own add-on mark with how many. Click it, or open Start › Minimap Settings › Add-on Buttons, or bind the new special action Add-on Buttons: {dpad} moves, {bottom} clicks one, {left} right-clicks it, {right} closes, and the selected one shows its own tooltip. The game's own buttons (clock, tracking, mail) stay. Off puts each back where its add-on had it. `/fpad addons` opens it too.
- Add-on Buttons: other add-ons' icons in it draw bright and take mouse clicks. Its special action opens it In Combat too, on FamiliarPad's own keys ({dpad}, {bottom}, {left}, {right}; every other button stays yours).
- FamiliarPad's new key handling is on for everyone, new installs and old saved files alike: one owner sets every button, each kind of window on its own layer, and closing one puts back only its own buttons. Before, it was a developer switch, off unless turned on.
- `/fpad listtest`: a 5-minute smoke test of the game's window list. A small FamiliarPad test window joins {lt} / {rt} beside the game's windows, a Test Tab sits on the game's bag, and in a fight it tries both again. The log answers each step with YES or NO and lists any blocked action. Off until typed; the Test Tab stays until /reload.
- Debug log: after each press in one of the game's windows it says where the game's pointer is, whether the bag is open and whether its portrait can be reached, and whose a window with no name is.
- Interact Prompt: when the plate's words change while it shows (Clear Target to Loot and Loot, one thing and the next), the old words fade out over Fade Out while the new fade in over Fade In, and the plate's width follows. No more snap.
- Interface › Nameplates and Nameplate details in Live Preview: two sample nameplates show in the middle of the screen, an enemy above a friendly one, drawn flat in the game's own nameplate art and laid out the way the game lays out a real one (level box, darkened bar of a plate you haven't targeted, outlined names, debuff icons, cast bar), at your current Style, Size and every other nameplate setting, so you see each change with nobody near. They are pictures, tied to no unit. The row picked decides what they act as (an enemy player, a minion, a friendly NPC...), its line turns gold, and a kind you turn off dims. Quest Marks rows show sample marks beside the enemy one.
- Minimap Settings has a new last row, Point at Minimap: the game's world map crosshair on the minimap, moved by the D-pad or either stick, sticking on a dot the game names, with the game's own mouse pointer put under it at each press, so the game can name the herb or ore dot there as it does for a mouse. {right} goes back to the list. Out of a fight only.
- New special action Point at Minimap, in Choose Action: one press opens Minimap Settings already pointing, and {right} closes it. `/fpad minimap point` does the same.
- Interact Prompt: with a living enemy targeted next to a corpse you could loot, the plate still shows, greyed: "{right} Clear Target to Loot: <name>" (the game's Back clears the target). Before, nothing said why the button didn't loot.
- Minimap Settings has a test row, Point at Minimap (Test): the game's world map crosshair on the minimap, moved by the D-pad (and the left stick if the game lets it), with the game's own mouse pointer put under it at each press, so the game can name the herb or ore dot there as it does for a mouse. {right} goes back to the list. Out of a fight only; a test, its results kept in the check's lines.
- Live Preview: no box or glow round the part that changes any more; only its name, "Watch: ...", under it.
- Main Menu › Minimap Settings now opens a menu by the minimap, as the game's own Start wheel entry does: Uncheck All and the game's tracking list in its order and words, each with its tick box and picture; {bottom} ticks or unticks, {rstick} up and down zooms the minimap a step at a time, {right} closes it. Out of a fight only. The page of switches is still on Interface › Combat Tools (and /fpad minimap page).
- Setup guide: the First Steps box sits above the Interact Prompt it shows, as well as above the bar, at every screen size (on a short screen it gets smaller to fit). On Bind, {top} {right} {left} {bottom} each pick that button up in Quick Bind straight away, so Circle no longer takes the guide back a page: Back and Skip are on the D-pad there. Interact loses its empty-looking Next line (Next stays in the prompts).
- Text that ran into its neighbour at the game's real letter width: Chat Rules' column headings, the tab rows of Interface (Rings look, Nameplates, and the rest: the tabs give up side room when there are many, so {rt} stays inside the window), Your Buttons' list of other sets, and Edit Mode's prompts (one row again: the head is 1280 wide, narrower on a small screen).
- Setup guide: each page now leads on to the next. Running the guide again walks Sets, Interact and Bind from the start, done ones too, instead of jumping to the first one not done. {bottom} moves on, Skip skips that one step only, and {right} goes back one page. Try It on Bind opens Quick Bind; {menu} there, with nothing in hand, says Back to Setup and brings the guide back. A last page says what comes while you play (Target, Main Menu, FamiliarPad on the plate at the top), and {bottom} Done ends it.
- Lists of actions (Choose Action, All Actions, Add To Ring, Your Buttons' callouts): a spell's picture no longer pokes out under its frame; it is cut by the game's own spellbook mask, rounded corners and all, as in the spellbook.
- Setup guide, First Steps: Interact is now step 2 on the guide, after Sets. The Interact Prompt (or, with it off, Interact's button) is shown lit above your bar with the rest dimmed, and Next ticks it: no NPC to find. Order: Sets, Interact, Bind, Target, Main Menu, FamiliarPad.
- Bags: Item Tabs are taken out. On a tab the game's pointer lost its place, and there is no reliable way yet to keep it. The game's bag keeps FamiliarPad's look, the Item Menu, To Bank and Attach, Clean Up, and the tooltip beside the bag.
- Progress Bars with Style Rings: the Experience Ring and the Reputation Ring are pieces in FamiliarPad Edit Mode, each moved on its own (the pet's ring rides beside the experience ring); Reset To Default puts them back beside the bar.
- Edit Mode: {left} Settings on a picked piece opens its page in FamiliarPad's window (the bar and Progress Bars: Interface › Bar, on the Progress Bars rows for those; the bags, the cast bar, the rings and the Main Menu, the Chat Button, the Interact Prompt, the game's minimap). The picked piece's tag says where it goes. With changes made, the game's unsaved box asks first. {right} on that page says Back to Edit Mode and goes back there with the same piece picked. Not on a piece in hand, nor on the game's pieces FamiliarPad has no page for.
- Edit Mode's head is slim and in FamiliarPad's look: one band in the window's frame (Edit Mode · the piece, whose it is, Snap and the changes) with its prompts on one tab of the game's hint row under it. {lb} hides and shows them, and it is remembered; hidden, a small tab in the corner says {lb} Show Prompts. Each Piece in Turn is now Next Piece, and Menu still leaves as Back does without its own prompt.
- Start Immersion no longer stops with an error ("Attempt to access forbidden object") and an error window that kept coming back: the game's own protected frames are skipped when looking for other add-ons' windows.
- Progress Bars: a Background setting (Interface › Bar › Progress Bars): Dark, as before; Light, half as dark; None, the bars with no plate.
- Edit Mode: with the bags picked, a sample of the bag fades in where they open, at their size, with your own items in it, as the rings, the Interact Prompt and the cast bar do. The game's bag itself stays shut.
- Every list of actions shows names now, as the game's spellbook does: Choose Action (three a row), Keybindings › All Actions (three a row at the spellbook's size) and the ring editor's Add To Ring (two a row). Each action is the game's spellbook item: its picture in the gold frame, its name beside it, a line under the name for where it is (its buttons; Now in gold on what this button does; Not on a button, dimmed; In Ring · Spot 2), and the spellbook's torn-paper backplate behind. The one picked keeps Quick Bind's gold mark and its name turns gold. Your Buttons' callouts wear the same look.
- The tab column beside every list of actions is the game's own Settings list: wider (199), its head bar and side lines, the game's highlight on the tab showing and on the one under the pointer, larger rows and pictures. The dark box behind it is gone.
- Quick Bind: its prompts are on a tab hung under the box, as in the game's own bind window (the game's hint row: its ground and edge, its spacing, wrapping inside the box's width), in the game's order with Back last; the line at the screen's foot is gone. The two Hold prompts are one: {lb}{rb}{lt}{rt} Hold: Show Its Buttons. The box moves up by the tab's height, so the bar keeps its room. Choose Action's prompts hang the same way under it.
- Cast bar: no dark square behind the spell's picture (the game's own cast bar has none).
- Setup guide, Bind step: leads with the face buttons ("Change Any Button, Even These": the game keeps them fixed, FamiliarPad doesn't), lights only those four on the bar and dims the rest, and Try It walks you through picking one up and putting it back in Quick Bind; that ticks Bind. The spellbook tip moved to Home's tip line.

### Added
- Bags: Tooltip Beside the Bag (Interface › Bags, On at first). An item's tooltip sits beside the game's bag, on the side with more room, instead of over the bag; what it is compared with sits beside that.
- Rings: Add To Ring is inside the ring editor now, one page. The list of everything a ring can hold is on the left in the tab column ({lt} / {rt}, the D-pad onto it), the ring on the right at its size with its name, whose it is, how many and its button. The ring's stick picks the spot while the D-pad moves through the list; {bottom} puts the lit row in the spot (Add, Replace, or Move Here for one already in the ring) and after an add the pick moves on to the new + spot; {left} Remove, {top} Bind, {right} back to the cards. A ring from the game shows how to make one you can change instead of a list.
- Progress Bars: FamiliarPad's own experience, reputation and hunter pet experience bars, made for the pad, under FamiliarPad's bar in the game's own Forever bar art on a dark plate, with your level on a plate at the left whose rim fills with experience. Short words always show (XP · 62% · Rested 15%; Darnassus · Friendly 62%; Pet Level 21 · 40%); with the pointer up ({view}) or the Character window open they become the full numbers. A gain slides the fill and floats +340 XP for 2 s; a level sweeps gold along the bar and says Level 24 (after the fight, if you were in one). The reputation bar shows the faction you picked in the game's Reputation window; FamiliarPad never changes it. The game's own two bars are made see-through, never hidden, and come back as they were with Show: The Game's Bars. Settings on Interface › Bar, group Progress Bars: Show, Style (Bars, or Rings: experience round your level left of the bar, reputation right of it), Words (Short, Full, Only on Change), Pet Experience, Height, Motion. Progress Bars is a piece in FamiliarPad Edit Mode (move it, change its width). Immersion Mode's Status Bar rows fade FamiliarPad's bars. /fpad check has two Progress Bars lines.
- Immersion Mode: one press of Start Immersion (Main Menu, Right page, after Hide Chat; or Toggle Immersion Mode on a button) fades chat, the game's Damage Meter and damage meter add-ons (Details!, Recount, Skada) for questing; End Immersion brings them back as they were. Interface › Immersion lists every part it can fade: the game's Edit Mode pieces (Minimap, Objective Tracker, Experience Bar...), each other add-on with a window on the screen, Floating Combat Text and Friendly Player Names, each a switch. A fight changes nothing; while the game's pointer is up or one of its windows is open everything shows; in dungeons and raids it pauses. It stays on through /reload, per character. Nothing of the game's is hidden: parts are only made see-through.
- The Main Menu's Left page has the game's View Objectives (the controller goes to the quest tracker, as LB + RB with D-pad Up does) and Minimap Settings. The game's own Minimap Settings menu opens only with the mouse, so FamiliarPad's slice opens a Minimap Settings page: the game's minimap tracking as switches, in its words and order, and the minimap's zoom. A row on Interface › Combat Tools and /fpad minimap open it too.
- /fpad check has Quest Item lines: each quest item in your bags, and for your target and what is in front of you, whether the game says the item can be used on it. A first step toward a Use prompt on quest creatures; nothing is used yet.
- Camera and feel › Camera › Moving Style: The Game's, Tank, Balanced or Follow, the setup guide's Moving choice as a setting (both Movement Face Angles at once; Your Own when they are set by hand). Each of the guide's Custom pages now says where its setting lives.
- First Steps can be skipped from Home: {top} Skip This Step on a chip, {left} Skip All. The plate says where.
- /fpad check has a Bag cooldowns line (open the bag first): for each item on cooldown, what the game reports and whether its cell shows the swipe. The debug log writes the same when an item in the bag answers "Item is not ready yet". The game draws bag cooldowns itself; FamiliarPad's Look leaves them alone.
- Character panel: {top} on a worn item with a Use (a trinket) opens FamiliarPad's Item Menu, as in the bags: Quick Bind with the item in hand, and Share in Chat. {top} again is the game's More. On a worn item with no Use {top} stays the game's. Out of a fight; the Bags page's Item Menu switch turns it off too.
- Every picker's Items tab (Choose Action, a ring's Add, Interact's Attack line) lists the gear you wear that has a Use (a trinket, a cloak with a Use: line) first, marked Equipped. Gear with only Equip: effects is left out.
- Hide Chat: Forever Chat Toggle inside FamiliarPad, copied over whole. Toggle Chat (Keybindings, Special actions, Everyday; in a fight too), a slice on the Main Menu's Right page that reads Hide Chat or Show Chat, and /fpad chat show, hide, toggle and auto hide the game's chat and bring it back, fading. Hidden, typing still shows it (the game's chat box and FamiliarPad's Chat Keyboard), for 3 seconds after; reading (pointing at chat, the pad on it, scrolled up) keeps it. A whisper shows as a toast above the Chat Button with the sender in class colour, and loot, money, currencies, honor, experience, reputation, skill-ups and quests show as short rows where chat was (the Activity Feed). Each kind of message, invite and group change has its rule (Ignore, Glow Only, Reveal, Keep Shown) with Forever Chat Toggle's defaults; a hide by hand wins over all of them. The Chat Button (crossed out while chat is hidden, glowing in the colour of new activity; a click hides or shows) is a piece in Edit Mode. With the pad's interface on, the game's "AddOn blocked" pop-up, which can freeze it, is one line in chat instead. With Forever Chat Toggle itself on, Hide Chat stays out of its way and Toggle Chat drives Forever Chat Toggle's own toggle. /fpad chat alone still opens the Chat Keyboard. Its settings are on Interface › Chat (groups Hide Chat and Chat Button), and two rows there open Chat Rules (one table row per kind of message and group event: {dpad} goes cell to cell, {bottom} changes one) and Activity Feed (a switch per source). With Forever Chat Toggle on, the tab says so and Copy From Forever Chat Toggle brings its settings over.
- FamiliarPad Edit Mode has FamiliarPad's cast bar as a piece: pick it up and move it like the bar (the test cast runs on it while it's picked). Moving it sets Interface › Cast Bar › Position to Where Edit Mode puts it; Reset To Default puts it back above the bar. The Position choice for the game's place is now called The Game's Place.
- In a form or stance whose bar covers a set (Stance Bar Override), Quick Bind and Your Buttons show and change that form's own bar for the set, as the spellbook's Bind does, and name the form ("Cat Form: the {lt} set is your form's bar"). Out of the form the set's own actions are there again, untouched. Out of Combat only.
- First Steps: six things a new player needs, each done once in the real game and ticked by itself: Sets (hold {lt} and {rt}), Bind (Quick Bind), Target, Interact, Main Menu and FamiliarPad (hold {l3} + {r3}). The setup guide now ends on Sets and Bind over your real bar; the other four show one at a time on a small plate at the top of the screen while you play, never in a fight or with a window open, and the plate takes no button. A step left for five minutes of play moves on, unticked. Home shows "First Steps n of 6 done" with the six chips ({bottom} Try It, {left} Hide First Steps); after the six it shows Next, for this character: Healer {dpad} for a class that heals, Ground Spells for a class that has one, Double Tap. Help › First Steps shows them again.
- Setup guide › Custom has a fourth page, Moving: The game's, Tank, Balanced or Follow, how the character turns when you walk with {lstick}, each with a picture of its two rings (outer: In Combat, inner: Travel). Push {lstick} on a card to try it. Default leaves both settings as they are.
- Start Attack: Choose Action's tooltip says Start Attack: On in green for a spell that has it, and /fpad check lists the spells with it On, with a step to try it.
- Bags: at the bank, {left} on an item sends it To Bank, and on an item in the bank To Bags; at the mailbox's Send Mail, {left} is Attach. One press each, the words on the game's own hint, shown only when the move can happen (room on the other side; soulbound and quest items don't go in the mail). Holding {top} on an item fills a ring, then the game's Clean Up Bags; a tap is still the Item Menu. Bags › Quick Moves (On) turns it off. Never in a fight, at a vendor or with BagPad on.
- Forms and Stances ring (now Forms / Stances): with FamiliarPad's Targeting On, a druid's {lt} + {lb} and a warrior's {rt} + {rb} (where the game's class button had its forms and stances) open a ring of the forms or stances you know, from the game's own form bar, the one you are in glowing. Change or take it off like any default.
- Interface › Bar › The game's bar: Stance Bar Override and Possess Bar Override, the game's own two settings in its words (None or Special Page, Page 1 Left Bar to Page 3 Bottom Bar): which bar a form's or a pet's bar takes over. Out of Combat only.
- /fpad check has a Forms line: your forms (the one you are in starred), whether the stance bar is up and from which slot, both override settings and the action bar page.
- Flyouts Open as Rings (Keybindings › Config, On at first): a flyout of the spellbook (a paladin's Blessings, a mage's Portals) on a button opens as a FamiliarPad ring of its spells, one slice per spell at its highest rank: hold the button, point the stick, let go. It works on a flyout the game's own Bind put there, and Quick Bind can now put a flyout on any button (on one with no slot of the game's bar, as its ring). Off: the game's own pop-up, as before.
- Bags: {top} on an item opens FamiliarPad's Item Menu beside it (BagPad's way), in place of the game's More Actions: Quick Bind (with the item in hand), Inspect (for gear, on your own model), Feed Pet (hunters), Split Stack ({dpadlr} picks how many), Share to Chat and Destroy. {top} again opens the game's own More Actions. Not in a fight, at a vendor, with BagPad on, or with Bags › Item Menu Off.
- Start Attack, per spell: in Quick Bind, with a spell in hand, Options has Start Attack: Off / On. On, pressing that spell also starts your attack: melee after any spell; with a wand, Shoot after an instant spell only; for a hunter, Auto Shot after an instant shot only (after a spell with a cast time it would cut the cast off). It works on the target or the soft enemy, everywhere that spell is pressed (In Combat, Out of Combat, Hold, Button rules, rings). The game's Attack picture marks it beside the name in Quick Bind and under the spell in Choose Action. Spells that break on damage (Gouge, Polymorph, Fear and the like), ground spells and auto attacks never have it. Kept per character, for every rank of the spell.
- FamiliarPad's own cast bar matches the cast ring: it is drawn in the game's own cast bar art (its frame, fill and bright moving edge) with the spell's picture at its left end. A channel fills in the game's channel colour; a spell that can't be interrupted fills steel with the game's shield on the picture; pushback steps the fill back with a faint trail for half a second; a finished cast fills, flashes once and fades; an interrupted or failed one turns the game's red with the picture greyed and the game's word (Interrupted, Failed) in place of the name for half a second, then fades. The picture grows with Height.
- The Spellbook's {left} (Bind) and {top} (Edit Action Bar) open FamiliarPad's Quick Bind: {left} with the spell you are pointing at in hand, {top} with nothing in hand. A spellbook flyout (a paladin's Blessings, a mage's Portals) works the same: {left} on it opens Quick Bind with the flyout in hand, and it goes on the D-pad or any button with {lt} or {rt} held, into the game's own bar slot, since only the game's bar button can open a flyout. Out of a fight only. Keybindings › Config › Spellbook Opens Quick Bind (On at first) turns it off. While the game's own Bind or Edit Action Bar is open, FamiliarPad's buttons cast nothing.
- Every row of a Live Preview now shows its own change, or says plainly why it can't. Interface › Bar plays a sample on one slot of your bar: the global cooldown's sweep, a cast crossing the slot and bursting, a spell alert's glow, a cooldown counting down its numbers, each as the row says, with Before and Now taking turns. Cast Bar, Crosshair, Rings look and Target Tooltip ring the part each row changes (the cast ring, your bar or the game's, the shade at the end, the crosshair, the ring opening again for Open Animation). A row with nothing to show, such as Bind from the Spellbook Here, Sound on Cast, Hide Game Cast Bar, the nameplate rows with nobody near or the Camera rows, says why on the gold line under About.
- The Spellbook's {left} (Bind) and {top} (Edit Action Bar) open FamiliarPad's Quick Bind: {left} with the spell you are pointing at in hand, {top} with nothing in hand. A bag item's More Actions has a Quick Bind entry too (the game's own Bind entry stays; an add-on can't take it out). Out of a fight only. Keybindings › Config › Spellbook Opens Quick Bind (On at first) turns it off. While the game's own Bind or Edit Action Bar is open, FamiliarPad's buttons cast nothing.
- Cast ring on the crosshair: every spell with a cast time or a channel shows as a ring round the crosshair, its picture in the middle and the time left under it, in the game's own press-and-hold art. Gold fills for a cast; a channel is green and drains; the end is red for your latency; pushback steps it back with a faint trail; a spell that can't be interrupted fills steel; finished, it glows and fades; interrupted, it turns red with the picture greyed and the game's word under it. It hides with the crosshair when the mouse pointer shows, and the game's swing timer keeps playing inside it. Interface › Cast Bar › On the Crosshair: Crosshair Cast Ring (On at first) and Ring Size (Small, Medium, Large). It shows with any cast bar, or alone with Show: None.
- Live Preview shows a change before and after: on a row whose value you change, the old value (Before) and the new one (Now) take turns every 1.5 seconds, with the tag saying which, and leaving the row always puts Now back. Only the part the row is about moves (on Set change, the flash, the glow or the slots' shadows, with {lt} held still), ringed with a Watch mark that names it. A time under half a second plays four times slower, and the tag says Slow ×4. Camera rows don't take turns.
- Interact Prompt's badge: a small picture at the plate's right end of what the thing is, the game's own as on its Interact button: a vendor's bag, a trainer's book, a quest mark, a flight master's boot, the cog when the game has none, the loot bag at a corpse. Show Badge (On at first) under Show Name.
- Interact Prompt's Live Preview shows each row on the plate: turning it On shows the plate at once, Button changes its picture and rings that button on your bar, Show Name takes turns with and without the name, and Fade In and Fade Out play the fade again and again.
- The debug recorder notes each time the Interact Prompt shows or goes, with the name, whether it is a unit or an object, and whether you are in a fight.
- Interface › Crosshair: what the game's aiming dot looks like. Game's Dot (at first) leaves the game's own dot exactly as it is; Bigger Dot, Small Cross, Open Circle and Dot in Circle draw FamiliarPad's own mark in its place, in White, Game Yellow, Green or Red, Small, Medium or Large, with a thin Dark Edge so it reads on snow and lit walls. It sits where the game puts the dot, hides when the mouse pointer shows and fades under the game's swing timer and the hold timer's ring, as the game's dot does. The list shows each look's picture, and the real crosshair changes as you change a row.
- Interact Prompt (Targeting › Interact, Off at first): Interact leaves its button. The button you choose (any of the four face buttons, {left} at first) keeps its own action from Keybindings and is the game's own Interact only while something to use is in reach: an NPC, a mailbox, ore, a corpse with loot. Then a small plate fades in above your bar with the button's picture, Interact or Loot, and the name in the game's yellow; the slot on your bar never changes. A living enemy targeted keeps the button's own action, and Attack never shows the prompt. In a fight, a corpse or a friendly NPC in front of you still works; with a harmful spell on the button and ore or a chest in reach, the press uses it and casts nothing. Rows: Button, Show Name, and Fade In / Fade Out under Advanced. The plate is a piece in Edit Mode and shows on the page's Live Preview. A spell already in Interact's Attack line moves onto the button when you turn it On.
- The rail's section pictures are the game's own Start-wheel pictures (the controller map, the edit bars, targeting, the gear, the spyglass, the book, the question mark), whole and with no dark square behind them; Rings has FamiliarPad's own ring drawn small. The Main Menu's FamiliarPad, Quick Bind and Edit Mode slices and the pickers' Rings tab use the same pictures. Reload UI has its own: the game's gold round arrow.
- Keybindings › Config › Crosshair Hold Ring Size: Small (the game's swing timer's size), Medium or Large, for the hold timer's copy on the crosshair; the Hold's picture grows with it.
- Choice lists wear the game's own small box: its diamond metal frame with the gold glow round it while it is open, and the game's dropdown dot on the current choice, in place of the white outline and the old checkbox tick.
- The hold timer's copy on the crosshair now sits on the game's crosshair dot, the size of the game's own swing timer there, and moves as the swing timer does: the bright spinner tip rides the ring's front edge and a soft glow grows in as it fills. The Hold's picture sits in its middle, dim while it fills and bright once letting go does the Hold.
- Interface › Nameplates has every setting of the game's own Nameplates options: Names (My Name, NPC Names, Critters and Companions, Friendly Players, Enemy Players and their Minions), the friendly players' Minions, Only Show Names and Use Class Color for Names, Show Offscreen Nameplates, Debuff Padding and Rarity Icon. Nameplate details adds Enemy Player Buffs/Debuffs, Friendly Player Buffs/Debuffs, Simplify Nameplates and Nameplate Class Color. A setting that belongs to the one above it is drawn in, as in the game's options. All with the game's names, live as you change them.
- /padline check lists which targeting reach settings the game has. WoW Forever has no setting for how far {lb} and {rb} look, so Padline has none either.
- Auto Run (the game's Toggle Autorun) is a special action, and Binds shows the game's own Auto Run on {l3} and its ping on {r3}, as it shows Jump on {bottom}. Both can be moved or taken off like the game's other own actions. On a button with nothing else on it in any set ({l3}, {r3}, a paddle), Auto Run and Ping are the game's own keys: Ping's tap pings and its hold opens the game's ping wheel. On a button with other actions, Ping is one ping (no wheel) and Auto Run can't run; pressing it says why. The game runs both only from a key itself.
- Hold Timer: while you hold a button that has a Hold, a ring fills round it on the bar. It is full exactly when letting go would do the Hold (it follows Padline's own count, not a guess); then it glows and the Hold's picture shows in the button until you let go. It shows only once the button has been held for the Hold Timer Delay (Keybindings › Config: 0.2, 0.4 at first, or 0.6 s), so a quick tap never shows it. Hold Time can now also be 1.0 s. The Hold still happens when you let go: the game lets an add-on act only on a press or a release, never when a timer runs out. It works in a fight. Keybindings › Config › Hold Timer: Bar and Crosshair (at first: a small copy under the crosshair too, with the Hold's picture), On the Bar, or Off.
- The small mark on the corner of a button with a Hold now shows the Hold's own picture, in the game's round edge, instead of an empty ring. It greys when the Hold can't be used, goes blue without the mana and red out of range, as the button's own picture does.
- Quick Bind: a button with more than one action lists them in the box, one row each (In Combat, Out of Combat, Hold) with its picture and name, only the ones set, and Now on the one a press does now. A button with one action shows as before.
- Choose Action: the In Combat, Out of Combat and Hold tabs each show a small picture of what is on them now.
- Quick Bind is dressed in the game's own action bar art. The button you work from has the game's gold selected border in its own shape (round or square) instead of a white square. What you picked up rests beside its empty button, a little bigger, with the game's glow and shadow, and never covers another button or the box. The tag (Selected, In Hand, From Here) sits where it covers nothing. Changed is plain, with the game's glow once. The box has the game's yellow title over its divider and the picture in the spellbook's frame. The row off the bar uses the game's round sockets. Picking up, putting down, Unbind and Put Back play the game's sounds. With Motion and Sound off it looks the same but stands still and is quiet.
- Edit Mode has a Main Menu piece: the Main Menu gets its own place and size, apart from other rings. While Edit Mode is open, the Main Menu and a ring are held open under their boxes, so you see where and how big they will be as you move and size them.
- The Rings tab shows your rings as cards, grouped as ConsolePort does: this character (by name), My Account, then From the game, each group on a section bar that folds. A card has the ring's name, how many items it holds, its buttons on this character (or Not Bound) and its picture. {dpad} moves card to card, {bottom} opens the ring to change it ({right} comes back), {top} binds it, {left} opens More.
- My Account rings: the + card under My Account makes a ring every character on this account has; the + card under your character's name makes one only that character has. Change it on one character and it changes for all; its options go with it, and each character keeps its own buttons for it. A spell or toy a character can't use shows greyed with Not known, an item with none in the bags shows greyed with None in your bags; nothing is taken out.
- More on a ring of your own: Rename, Move to (My Account or your character; your buttons for it go with it), Copy to, Delete Ring. On a ring from the game: Copy to your character or My Account, to make one of your own from it.
- Target Tooltip: targeting something shows its tooltip (name, level, quest lines) at the game's tooltip spot, for 5 seconds, in a fight too. Targeting › Target Tooltip turns it off or sets how long: 3 s, 5 s, 10 s or Until the Target Changes. A new target starts the time again. It never doubles the game's own crosshair tooltip: while that shows your target, this one waits. It hides while Padline's window or a ring is open, in a vehicle and in a cinematic.
- Keybindings › Config › {menu} Goes Back First, Off at first: {menu} backs out first. A window, a pop-up or a spell waiting for its target is closed by the game in its own order, as Escape does; your target is cleared as {right} clears it; once nothing is left, {menu} opens Padline's Main Menu. In a fight it clears the target, then opens the Main Menu. (Seen working in the game, 11 Dec.)
- Ring slice tooltips: the slice you point at shows its tooltip beside the wheel after a quarter of a second (the game's own for a spell or an item, a name and a line for anything else), the Main Menu too. Interface › Rings look › Slice Tooltips turns them off.
- Every choice row opens a list of all its choices on {bottom}: the current one ticked and with the focus, {up} / {down} to move, {bottom} to pick, {right} to leave it as it was. It opens under the box, or above it low on the page, as wide as the longest name. Past eight choices it scrolls and says which rows show. On a Live Preview page each choice shows as you move to it, and {right} puts the old one back. {dleft} / {dright} on the row still step through the choices as before.
- Walk Group Frames, a special action (Party and Combat) for any button: the game's own walk over your party or raid frames, which Padline's targeting on {lb} leaves out. Hold its button and {dpad} steps from frame to frame as they sit on the screen, targeting each, wrapping at the edges, in a fight too. Its press targets where you last stopped, else the top-left frame. With other unit frames than the game's, it walks the group in order ({left}/{right} jump a group of five in a raid).
- With Padline's targeting holding {lb}, the game's {lb} prompt under the party frames is no longer shown, since it pointed at nothing. It comes back when Padline lets {lb} go.
- View Buffs as a special action (Game Windows), for any button.
- Padline's own Main Menu, on {menu}: everything on the game's own menu wheel, with the game's names and pictures, plus Padline and Reload UI on the page it opens on (ten there, the game's eight in their order), and Quick Bind and Padline Edit Mode on the {rb} page after the game's three. It is bigger than other rings and plainly Padline's: the game's banner above it with the page dots, every name always shown, the picked one's name large in the middle, and the game's D-pad strip under it. {lb} / {rb} change page, {up} is Emotes, {down} is Sit / Stand, {right} goes back or closes, {menu} again closes. View Buffs opens the game's own View Buffs; Game Menu opens the game's Game Menu; Minimap Settings is left out (only the game's own wheel or the mouse opens it). The order is fixed. On by default; Keybindings › Config › {menu} Opens Padline's Main Menu gives {menu} back to the game, and so does turning Padline off.
- The window is dressed in the game's own art: a gold glow round its frame, the Settings window's inner frame, the game's tabs, a picture before each section with the current one on the game's lit tab, the Settings section bars with + and − on Binds, the game's row highlight under the focus, its dividers, cut picture edges and the spellbook's frame round About's picture. A part whose picture the game lacks keeps the plain look, and /padline check names it.
- Motion and sound: the focus glides on a single press, pages fade in, the result line glows once, the window rises in, and the game's own interface sounds play as you move, change tab, choose, switch, open and close. Never in a fight, no glide while a button is held. One setting turns it off: Camera and feel › Your Controller › Motion and Sound.
- /padline check shows a row of colour swatches above its text, each with the colour it should be, so one screenshot tells whether colours look lighter because of the screen or because of Padline.

### Fixed
- Bags at the bank and the mailbox: To Bank, To Bags and Attach are an entry of the game's own hint row, with the game's button picture, words and spacing, in the game's order (after Select), and the row grows to fit. They no longer sit in a flat box beside the row or over More.
- The mouse wheel only scrolls: it moves the list under it three rows and never moves the pick. A picked row scrolled out of view stays picked, and the next press of the pad brings it back into view.
- Ping on {lb} or {rb}'s set now opens the game's ping wheel on a hold: while that shoulder is held alone, the button is the game's ping key (as Controller Forever's hold pages do). Before, Ping there was one press of /ping with no wheel. /fpad check has a Ping line that says which way each Ping works, and the recorder logs it.
- First Steps' Target plate shows the buttons your Target Nearest Enemy and Friend are really on (and Hold + {rstick} only with Target In Direction on); the FamiliarPad plate says the hold is a hold (1 second) and names any button Open FamiliarPad is bound to.
- The setup guide's two targeting cards now say how they differ: with FamiliarPad's, you choose what each {lb} / {rb} button does; with the game's, its own targeting bars, which can't be changed.
- Leaving a party through the game's party drawer: FamiliarPad's buttons come back within a fifth of a second of the drawer going, not after two seconds.
- Quick Bind shows the picture of a game flyout (a paladin's Blessings) in hand, in its box and on the mark, as it does for a spell.
- Quick Bind no longer stops with a Lua error when the spell in hand has Start Attack On.
- Start Attack On now also starts your attack when the spell is cast by a Targeting rule (it was left out there).
- The game's own cast bar no longer shows for a second when a cast is interrupted or fails while FamiliarPad's cast bar is in use (or Show is None). The target's bar, when turned off, stays off the same way.
- Leaving a party from the game's party frames (Options, Leave Party) could leave FamiliarPad's buttons dead until a reload: the game kept its controls for a window that was gone, and FamiliarPad waited on them for good. Now, with no window of the game's shown, FamiliarPad takes its buttons back after 2 seconds. New: /fpad fix takes them back at once, out of a fight.
- Keybindings › Your Buttons: the box beside a button lists what it does in each set with the action's picture, one line each, cut with … when a name is long, instead of plain wrapped text.
- Keybindings › Your Buttons: with many sets in use, the sets row no longer runs past the page: the tabs draw closer, and if they still don't fit, the row shows the tabs round the one you are on with … at either end for more.
- A spell bound from the Spellbook while it is open shows on its new button at once. Before, the bar kept showing it on both buttons until the Spellbook closed.
- "Interface action failed because of an AddOn" (blamed on FamiliarPad) after closing a bag item's More Actions menu: FamiliarPad no longer adds Quick Bind to that menu, since any add-on's entry there causes it. A bag item's Bind stays the game's own. Quick Bind takes items from its own lists.
- Less hitching when binding and on Keybindings › All Actions: a re-bind now writes only what changed on each button (it rewrote some 15,000 settings, nearly all empty, each time), the spellbook is read once until it changes instead of on every All Actions visit, and the list of binds is no longer rebuilt on every lookup. With Debug on, a step that takes 2 ms or more is written in the log with its time.
- Choose Action's In Combat, Out of Combat and Hold tabs now really show the picture of what is on each. The pictures were dropped whenever the row was too wide, which in the game was always; now the room round each name halves first and the pictures stay.
- With Show set to FamiliarPad's Cast Bar, the game's own cast bar no longer shows under it: the game turned it back on at every cast. The spell picture sits closer to the bar.
- Interface › Cast Bar: with Show on the game's cast bar or None, Position, Width, Height, Show Spell Name and Hide Game Cast Bar did nothing yet looked live. They are greyed now and say why; Show Time Left and Latency Shading grey only when the cast ring is Off too.
- A bind made from the Spellbook (or any change while a game window has the controller) no longer takes the controller from that window: FamiliarPad's buttons wait until the window lets go, then the new bind is on. Before, the D-pad and the triggers cast spells while the Spellbook was still open.
- Interface › Bar: Show All Bars is greyed while Layout is Compact, which is always one bar (the set held); it did nothing there. A row greyed by another row now greys the moment that row changes.
- Ring slice tooltips show sooner: Interface › Rings look › Tooltip Delay (0.05 s at first; 0.1, 0.25 or 0.5 s), under Slice Tooltips. It was 0.25 s.
- Interface › Cast Bar's Live Preview: with the game's cast bar, and on Target Cast Bar's rows, a test cast now fills drawn with the game's own cast bar art, on the bar the row is about (the target's where the Target Frame draws it), instead of an empty box over your bar. The orange edge shows on it when Interruptible Spells says so.
- A Hold let go early no longer casts the button's tap: once the hold timer's ring has shown, letting go before it fills does nothing. Before the ring shows it is a tap as ever, and with Hold Timer Off a short press stays a tap.
- Targeting › Game's Targeting: the game's Swap Target Modifier Sides, Swap Friendly Targeting Action Sides and Swap Hostile Targeting Action Sides show only while FamiliarPad's Targeting is Off; with it On the shoulders are FamiliarPad's, so they did nothing. Your settings for them are kept.
- Live Preview and the page now always show the same value: a setting changed in one read the old value in the other until a reload.
- A slider's right arrow no longer sits on the first digit of a long value ("0.33 s").
- Choose Action no longer shows a tooltip with only a name (the box that said only Attack and sat past the window's right edge).
- After Edit Mode, the map or another game window closed, the face buttons and the D-pad could stop doing anything until a reload: the game took those keys back for its own empty bar. Padline now puts its buttons back on top the moment the game's window lets go of the controller (in a fight, as the fight ends).
- Quick Bind: the box hides while Choose Action is open, so it no longer sits under the list. With an empty button selected, {right} goes back to nothing selected (pressed again, it selects {right}'s own button), and the prompt line says so.
- Button pictures in title bands (Choose Action, Not on the Bar) are drawn at the height of the letters, not taller than the band.
- Rename (a ring's More, or its Options) opens Padline's own keyboard over the window, starting with the ring's name: {left} deletes, {menu} is Done, {right} leaves the name as it was. Before, a paste box opened behind the ring cards. The profile Import box now opens over the window too.
- Edit Mode: a piece's Options box sits over every piece's box, on a solid background in the window's frame with its glow, its rows a full row apart and the help line under them. Before, it was under the boxes and see-through.
- Main Menu: Quick Bind and Padline Edit Mode moved to the {rb} page, so the page it opens on is less crowded (the author, 11 Dec).
- The Main Menu's Game Menu opens the game's Game Menu in one press, in a fight too. Before, it only made {bottom} open it for a few seconds. If the game's button can't be reached, that is still what happens, out of a fight. (Seen working in the game, 11 Dec.)
- The game's own face actions (Jump on {bottom}, Interact on {left}, Inspect on {top}, Back on {right}) now act like any other action in Quick Bind. Picked up, the button is drawn empty while it is in your hand. Something landed on a face button that still has the game's action puts that action in your hand, as a swap does. Once anything is put on a face button, the game's action stays off it after that thing leaves: Inspect no longer comes back on {top} when the spell you put there moves. It comes back only from its row in Binds, Reset To Default or Undo.
- Back, Jump, Interact and Inspect move when you put them on another button, in Quick Bind or from Keybindings › Binds: the game's own button they came from is left with nothing, as for any other action. Before, a copy moved and the game's button kept it.
- Start with {menu} Goes Back First, and the keyboard's Escape: Padline no longer adds a step to the game's Escape order. That step blocked the game's own steps (closing a spell waiting for its target, clearing your target), so Start could open the Game Menu with an NPC targeted, and it caused a Lua error.
- Rings, the Main Menu most of all: no more ring of the world showing between the slices and the rim.
- The Main Menu is solid: nameplates and other things behind it no longer show through.
- Quick Bind: every button takes an action with one press, {bottom}, {right}, {left} and {top} too; nothing needs holding. Unbind, Put Back, Choose Action, Back to the List and Close are in Options on {menu}, which lists only what fits: in hand Unbind, Put Back, Choose Action, Close; an empty button selected Choose Action, Close; an action from Binds Back to the List, Close. Pressing the button an action came from puts it back. With nothing selected {menu} leaves at once. With an empty button selected, {top} opens Choose Action for it.
- Sliders use the game's own slider, with its thumb, its Left and Right steppers and a fill up to the value (a plain one where the game lacks the pictures).
- Choose Action's In Combat, Out of Combat and Hold are the game's tabs, each as wide as its name, with a gap between them.
- {right} closes any open ring with nothing cast: letting go of the ring's button or the stick afterwards does nothing, and {right}'s own action doesn't fire. In a fight too.
- Settings pages use the room they have: the rows reach the About panel, with no empty band beside the scroll bar. A wide choice's box never covers its name (the name wraps first), and a long default under About wraps inside it.
- Something put on a tap of {lb} or {rb} now shows its cooldown, its press, its cast and grey when it can't be used, on its slot above the bar, as any other slot does.
- Rings: the other stick walks you while a ring is open (it could stop you), and the stick that picks no longer turns the camera, standing still too. L1 + R1 zoom no longer moves the camera up or down either, standing still too. New in Rings look: Walk While a Ring Is Open (on).
- Rings: the slice picked is always the one lit. Moving the stick within a quarter could pick a neighbour (most on the Main Menu's twelve). A slice also stays lit until the stick is a little past its edge, so it no longer flickers on a border.
- Main Menu: Game Menu did nothing (the game's button for it answers only the mouse): picking it now makes {bottom} open the game's Game Menu for a few seconds.
- Main Menu: the pictures kept their own shape (the Game Menu's "?" looked squeezed), {lb} / {rb} no longer run under the title, and the wheel is solid enough that the bar doesn't show through.
- Quick Bind: placing an action from the Binds list with a trigger held (R2 + Square) no longer leaves the bar on that trigger's set, and the press that placed it no longer reaches the button too. Quick Bind waits until every button is up before the list comes back.
- Choose Action: a spell's tooltip shows its rank, as the spellbook's does.
- Rings: no Lua error from the ring log in a fight with Debug on (the game hides your speed then).
- Keybindings › Binds and every picker: items you wear that have a Use (a trinket) come first in Items, under Equipped, so they can go on a button or a ring.
- Targeting › Targeting Buttons: each set's heading is the game's section bar with its pictures in line with the rows', one L1 + R1 set holds the camera rows too, and L3 / R3 pictures sit in their rows.
- Main Menu: Social opens the game's friends window (Forever has no social button to click).
- The window's gold glow and the Switch D-pad left picture now draw (Padline asked the game for the wrong names).
- /padline check shows its report as lines you move through with the D-pad (the box showed nothing before).
- Keybindings › Binds: a section's picture fits inside its bar, with no black square behind pictures.
- About: the picture sits centred in the spellbook's gold frame (no dark corner).
- After the game's Gamepad mode was turned off and on again, rings opened but were not drawn until a reload.
- Switches are round-ended tracks: green with the dot on the right when On, grey with the dot on the left when Off. The square ones read as blocks in the game, Off brighter than On.
- A setting you change with Left / Right shows a small arrow each side of its box.
- About this setting, docked, is only as tall as the page's longest text needs, so more rows show; the Live note sits right under the default.
- Target In Direction follows your binds: the hold that picks enemies is the shoulder with Target Nearest Enemy on it, friends the one with Target Nearest Friend. A shoulder you gave something else does only that. Its About text names the buttons as they are now, in short lines.
- Quick Bind: the box is as tall as what it says, so its last line no longer hangs below it. The row of buttons not on the bar has bigger button pictures, a solid panel with an edge, and room for the Selected mark and its tag inside it.
- Leaving a vendor from Padline's bags clicks the vendor window's own close button, as the game would, instead of closing the vendor from Padline's code. The author's log showed the game's Back dead after a vendor until a reload. A fight that closes the bags at a vendor now brings the vendor's own window back.
- If the game blocks its own Back anyway (another add-on's doing), {right} does Padline's own Back until a reload, and Padline says so in chat once.
- Bags: Link in Chat puts the item's link in Padline's chat keyboard. Opening the game's chat from Padline was blocked by the game and left the game's controller code broken until a reload.
- Bags: while they are open, items keep their places. An item that leaves leaves an empty cell; new items go at the end. They are put in order again when the bags open, on a tab change, a junk mark or Sort.
- Bags: free space is one total (Free: 24 of 68), and the money line sits above the prompt line, never on it.
- Bags: choosing in the item menu (Inspect, Link in Chat, Put in Ring, Bind, Destroy Item) no longer uses the item too. Inspect equipped it.
- Scroll bars have a lane of their own, 8 clear of the rows and the focus outline, in every list.
- A ring with nothing in it shows its whole name, then Empty, on two lines (a long name was cut).
- The L1 / R1 pictures in the window's top bar and L2 / R2 on the tab row keep 8 clear of the tabs at any size.
- Keybindings › Binds: a group without a picture has its arrow in the pictures' column, its name in line with the names under it.
- The Live Preview card is as tall as what it says; its second line hung off the bottom.
- The docked window keeps 16 clear of the screen's edges, and its prompt line goes on in a second row instead of being cut off on the left.

### Changed
- The setup guide in FamiliarPad's own look: the game's gold glow round its metal frame and its title in the band; First Steps' six (on the guide and on Home) are drawn as the window's sections, the step now a lit pill; the how line is a filled line like Home's tip. On the real bar the world behind goes dark and the strip says only its buttons work, so it is clear the guide has the controller.
- Bags › Item Menu is smaller and tidier: the item's picture and name sit in the top band, the bag and slot line is gone, rows are closer together, and the prompts ({top} More, {bottom} Select, {right} Back) stay on one line under the list.
- The setup guide's end: First Steps (Sets, then Bind) takes the place of the three tiles (Put a Spell on a Button, Try a Ring, Change Setup).
- Bags are the game's own bag now, so every press and every window jump is the game's (the author, 11 Dec, after trying BagPad). With Interface › Bags › FamiliarPad's Look On, it wears the window's metal frame with its gold glow while it has the controller, "Bags · Free X of Y" on top, the bar's slot art on every cell with the edge in the item's quality colour, the item level on gear, and the pointer glowing in the item's colour. Off leaves the game's bag as the game draws it. Position (now starting at Where the Game Puts Them), Size and the Edit Mode piece move and size the game's bag, out of a fight.
- FamiliarPad Edit Mode shows each ring as a labelled box, as the game's pieces: a ring's wheel is drawn only while its box is picked or moved, with its name on a tag above. Ring boxes lie under the other pieces' until picked, two names never print over each other, and the Ring box is the size of the wheel it opens.
- Padline is now FamiliarPad (the author's name, 11 Dec): it extends WoW Forever's gamepad where Blizzard doesn't let you, while keeping it familiar to someone coming from Forever's own gamepad. The add-on folder is FamiliarPad, its saved settings FamiliarPadDB and FamiliarPadCharDB, and its commands /fpad and /familiarpad (/padline is gone). The Edit Mode layout it made, "Padline", is taken over and renamed FamiliarPad.
- Quick Bind: the Not on the Bar row wears the window's metal frame with its name in the title band, and the gold glow moves to it while the button selected is there (otherwise the glow stays on the box), so the glow always shows where you are. The prompt line at the bottom is a plain band under the game's divider, no white edge. The gold ring on a button of that row now sits on its socket, not below it.
- Every picker of actions (Choose Action, the rule picker, Add To Ring) shows its tabs in one column down the left of the actions: General, each spec, Items, Macros, Special actions and the rest, each its picture and name, all in view at once. {lt} / {rt} step through them as before. Only a column too short for them all scrolls, and says which it shows.
- The D-pad reaches that column on every picker: {dleft} from the actions' left edge goes onto it (the tab wears the focus edge), {up} / {down} step through the tabs, {dright} or {bottom} goes back to the actions.
- Choose Action wears the window's dress: the game's metal frame with its gold glow, "Choose Action" and the button in the title band, In Combat / Out of Combat / Hold over the actions, each action in the bar's own square slot with the rest of the grid the bar's empty sockets, the one picked in the game's gold selected border, the one the button does now in its lighter edge, and the picked one's picture on the line under it.
- Every ring, the Main Menu too: the dividers between slices run the whole way from the hub to the rim, and the wheel's backdrop lets a little of the world through, lighter by the hub and darker toward the rim, as the game's own wheel. Interface › Rings look › Background still sets how dark. The hub stays dark behind its name.
- The gold glow round Padline's window and the Quick Bind box hugs the frame, as the game's own windows wear it, instead of standing far out from it.
- Keybindings › Binds: each column holds whole sections and scrolls on its own. Left, Spellbook: Quick Bind, Not on a button yet, General and each spec. Right, Items, macros and more: Items, Macros, Special actions, Rings. {up} / {down} stay in the column; {dleft} / {dright} go to the row at the same height in the other column, whose view stays where it was. Under each column, "Rows a to b of n" when it has more than fit.
- Special actions' groups on Binds open and close like sections, shut at first, each saying how many of its actions are on a button ("2 of 4 bound"). Choose Action and the Rings list keep them as headings.
- Target In Direction shows the game's ring as soon as the shoulder is held, as the game's own does; push {rstick} to pick, let go to keep it. A tap with nothing picked still targets the nearest; another button pressed meanwhile ends the picking and does its own bind.
- {lb} + {rb} held is the camera again, as in the game's own controller mode: {rstick} up zooms in, down zooms out, {l3} centres the camera and {r3} turns it round until you let go of the shoulders.
- New special actions: Open Padline (its row shows {l3} + {r3} held), and a Camera group with Zoom In, Zoom Out, Center Camera and Flip Camera. Each row shows its built-in way in.
- Keybindings › Binds runs in two columns, 26 rows in view: {dleft} and {dright} hop between them, the view moves a whole column at a time, and "Rows 1 to 26 of 68" stands in for the scroll bar. A long name ends in "…" and is whole in About.
- Targeting has a third tab, Targeting Buttons: what each shoulder does tapped, and every button of the {lb}, {rb} and {lb} + {rb} sets, from your binds, with Yours on the ones you changed. {top} opens Quick Bind. Help has a row for it.
- Targeting › Interact: your two settings (On an Enemy, Start Attack Too) are rows on top; the game's order is a short table under them.
- The game's own Jump, Interact, Inspect and Back can be taken off their face buttons: {left} Unbind in Quick Bind, or on their row in Keybindings › Binds. The button then does nothing until something is put on it; Reset To Default puts them back.
- Keybindings › Binds: {top} opens Quick Bind from any row again, and the Quick Bind row shows {bottom} beside Start from a button.
- The setup guide is new. Welcome says what Padline adds and offers Default (one press: Padline's targeting on {lb} {rb}, its bags, nameplates and quest marks; every other button stays the game's) or Custom: three short pages (your controller, targeting, Padline's screens) docked to the side, where the game itself shows the choice with focus. {bottom} keeps it; {right} or closing puts back what was there. It ends on your real bar: hold {lt} or {rt} to see a set, then Put a Spell on a Button, Try a Ring or Change Setup. Help › Run Setup Again opens Welcome. The five-step tour is gone.
- Live Preview: the docked window never covers the piece it previews. It docks on the other side when that side is clear, else it ends above the piece; then the tab row joins the rail and About keeps only the row's own words, so rows still show.
- Keybindings › Binds: each section row shows its picture after the arrow, the spellbook's own for General and each spec.
- Each page's title names the page you are on (Nameplates, Cast Bar, Config...), not its section.
- The game's own settings say Game once, on their group's heading, instead of on every row. The game's cooldown numbers on Interface › Bar have a group of their own.
- Quick chat: {top} Invite shows on the prompt line only on a person, where it works, not on a phrase.
- Quick Bind › Choose Action: the tabs are the same strip as every other action picker, each its picture and its whole name; when they don't all fit, the row scrolls with the next tab cut off at the edge. Names were cut to fit eight in a row.
- Edit Mode and Interface › Bags: the help says how leaving works now ({menu} or {right}, then the game's Save and Exit), not that {menu} saves.
- The window is in the game's own metal frame, with Padline in the game's yellow in its title band. On the right of the band: {l3} with Simple or Advanced, and your profile.
- Text in the window is bigger: 14, 16 and 20 (it was 10, 12 and 16). Rows are 36 tall.
- Every settings page is one column of rows, so focus goes the way you press: up and down move, left and right change the value and never move focus. A page longer than the window scrolls.
- The row with focus has one look everywhere: filled, with a gold outline. Gold now means only where you are: that row, and the section and tab showing. Switches are green when On; the Live Preview mark round the real thing is a light edge, not gold.
- The prompt line is always in the same order, Close first and Back last, and it shows only what works on the row with focus: Change on a setting, Open on a row that opens something.
- A section with one tab has no tab row.
- Keybindings › Binds: Quick Bind is the first row of the list ({bottom} opens it); {top} no longer opens it. Special actions opens to its groups as headings, so the list is never more than one level deep. The panel beside is About this action: its name, what it does, every button it is on, and what your last Bind or Unbind did. {bottom} on a section says Show or Hide. Unbind shows only on a row that is on a button.
- Holding up or down on a list repeats, and speeds up.
- Keybindings › Config: Reset To Default is now Reset Keybindings. It and Copy From Another Spec still ask nothing, and an Undo row with the time left now shows right under them for the 10 minutes Undo works (in that spec, until the game restarts).
- A button's rules: {bottom} on a rule shows Change, Move Up and Move Down under it; {lt} / {rt} no longer move rules. {left} deletes a rule and says which one went. The rule picker's lists are tabs.
- Every list you pick an action from shows the spellbook's own tabs in one row on {lt} / {rt}: General and each spec, each with the spellbook's picture and name, then Items, Macros, Special actions (a ring adds Mounts and Toys). Spells are never one long list with spec headings. This is the rule picker and Rings' Add To Ring, as Quick Bind's Choose Action already was.
- Rings: the Items tab is gone. {bottom} on a spot (or the + spot) opens Add To Ring for that spot, and choosing puts it there; one already in the ring says Move Here and moves. Rings has two tabs, Rings and Options. Mounts and Toys tabs show only if the game has those lists.
- Rings › Rings: one focus, the lit spot in the drawn ring. The ring showing is marked like a tab (gold text and a gold bar), not outlined; up and down change the ring and wrap round (the prompt line says Ring for up / down and Spot for left / right). {left} Remove says what came out. The panel is About this ring, and what your last press did shows as a line with a light edge.
- Rings › Options: Key Binding is now Keybindings ({left} Unbind, the same word as on Binds; {bottom} Set). Clear All and Delete Ring ask first in a box, with Cancel first and chosen; {right} or a fight starting cancels. (They used to need {bottom} twice.)
- Padline's pieces in the game use the window's text sizes (14, 16 and 20): Quick Bind's box, Choose Action, the bags, chat, Edit Mode and the name in a ring's middle. The bar keeps the game's own look.
- Every piece's prompt line is in the window's order, right-aligned with Back in the corner, on a dark band so it reads over the game world. In the bags and chat it can take two rows; the window grows to make room. Edit Mode's buttons are listed there, at the bottom, instead of a row at the top.
- Gold now means only where you are in the pieces too: the bags' new-item dot is blue, and the item menu's title, Edit Mode's option values and Quick Bind's box edge are no longer gold.
- {menu} and {right} mean the same in every piece: {menu} Close, {right} Back (or the game's Cancel). In the bags {menu} closes them (it used to Sort); Sort is on {r3}. In Edit Mode {menu} closes as {right} does, through the game's box that asks about unsaved changes, where Save and Exit saves (it used to save on {menu} at once). Quick Bind says Close for {menu}.
- Edit Mode's prompt line says how its two ways of moving between pieces differ: the D-pad goes to the Piece That Way, {view} goes through Each Piece in Turn (it reaches pieces sitting on top of each other).
- Quick Bind: holding a trigger or shoulder says Show Its Buttons (it was "That Set").
- Bags: the cell with focus has the 2-unit gold edge outside the cell, with a dark gap, so it never sits on an item's quality edge. The line above the grid names each mark in words (New, Quest Item, Junk), and the group is in ordinary letters, not capitals.
- Settings pages: the Live Preview card is no longer gold (its edge and title are the ordinary colours; gold is only where you are). Targeting › Interact speaks in ordinary letters, not capitals ("The game's", "Yours to change", "Follows line 5", "About this line"), and the line you can change is no longer gold; the small box is called Right now. Search: the key with focus has the gold outline, not a gold fill, and {right} says Back. The chat keyboard's {right} says Back. Your Controller talks of button pictures, not names.
- Search and the chat keyboard are one keyboard: the same four rows of keys, {bottom} Type, {left} Delete, {top} Space; the key with focus has the gold outline (chat's keys were a gold fill). Search's keys follow the chat layout (numbers, then q w e r t y...), and its Clear key is gone. In chat, {right} keeps what you typed for next time.
- The setup guide: the first-spell step shows the spellbook's tabs in one row on {lt} / {rt}, then Items, Macros, Special actions. Pick one, {bottom}, then the button it goes on (hold a trigger or shoulder first for another set), as the Rings step does; {right} while waiting is Cancel. Each row says where it is, or Not Bound. The guide is wider, so a class's seven tabs fit in one row. On every step {menu} closes the guide, {right} goes back a step, {rb} goes to the next (Finish on Screens), {top} is What Is This?; {left} no longer skips. The controller step lights {left}, {lb}, {lt} and {rt} when pressed, in green.
- Profiles: the Copy Profile row is now Saved Profile, showing the profile picked: {bottom} Copy puts it into use, {left} Delete deletes it after asking, with Cancel chosen. Copy, Save, Undo and Import say what they did on the page instead of in chat. Help › Debug: Clear Log asks first.
- Padline says "set" where it said "layer": Interface › Layer change is now Set change.
- A fight closes the window as it starts, so every button is yours at once. Opening it in a fight (Hold {lstick} + {rstick}, the Game Menu's Padline button, /padline) shows the game's "You can't do that while in combat", and nothing opens. Afterwards it opens where it was.
- Live Preview no longer shows section and tab buttons that do nothing there.
- Bags are a grid, 8 a row, on All, on every other tab and on Sell at a vendor: each item's picture with its quality colour round it, how many, and marks for new, quest and junk (greyed, with a coin). All ends with your free slots as empty cells. The line above the grid names the selected item's group and the item (at a vendor, what it sells for). The D-pad moves up, down, left and right. Buy and Buyback stay lists.
- Interface › Bags › Where They Open: Position (Left, Middle, Right, Bottom Right, or Where Edit Mode puts it), Move in Edit Mode, and Size. The bags are a piece in Edit Mode: move them there and Position follows. They always stay whole on the screen.
- Targeting › Interact (it was Interact Button) is the game's own list for {left}, top to bottom: what is in reach in front of you, a target with loot, a target to talk to, Attack, and so on. The game's lines can't be changed. One can: Attack. {bottom} (Change) on it opens Choose Action from {left} on your real bar, and the spell or item chosen takes Attack's place, both with an enemy targeted and with none targeted and one in front of you. It stays on its own button too. Start Attack Too (On to start) is under the line; {top} is Reset To Default. There is no On / Off: while the line says Attack, {left} is the game's own button.
- {left} with Attack changed follows the game's list as the game does. Something in reach in front of you (a corpse, a chest, ore, an NPC) is still looted or used first, and held {left} is still Loot All. In a fight with no enemy targeted, one press does the game's Interact and then your spell, if that left an enemy targeted. The picture on {left} is your spell's when the press ends in it, the game's own otherwise.
- The Interact Button's other cases (a friendly or dead friendly target, your focus an enemy) are gone from that page: Button rules has them (Target is a friend, Target is dead, Focus is an enemy). A case for a living enemy carries over as the Attack line's choice.
- Keybindings is two tabs, Binds and Config. A button is changed on your real bar, in Quick Bind, not in the window.
- Special actions are a section of the Binds list, with Everyday, Targeting, Party and Combat and Game Windows inside it. The window no longer has a Special actions section.
- Auto Loot (the game's setting) moved to Targeting. Hold Time moved from Your Controller, and Reset To Default from Profiles, to Keybindings › Config. Undo stays under Profiles and puts back a Reset To Default or a Copy From Another Spec for 10 minutes.
- One list of special actions, used everywhere. The button editor's tab is now called Special actions (it was Key Bindings) and holds exactly what the Special actions page holds, as do Button rules and the Rings manager. The list grew: Inspect, the game's targeting (nearest enemy or friend, last enemy, target of target, focus, yourself, pet, party members 1 to 4), Mark Next and Mark Previous, Shoot, Sheathe, and the game's Character, Spellbook, Talents and Game Menu.
- The Special actions page has four tabs for it: Everyday, Targeting, Party and Combat, Game Windows.
- Tabs look the same everywhere (the window's, the button editor's, the Rings manager's kinds, the Keybindings layers): the one showing is filled, gold and underlined. The pick lists (Interact, Button rules, Rings items) are one list with one look.
- Setup, step 2: the four sets show the buttons held, not the word.
- Keybindings List: a column's heading shows the picked button's picture, as the controller view does.

- Quick Bind reads as the game's own Edit Action Bars. Its box sits in the middle of the screen, with the game's words: Edit Action Bars, "Press the button combination you want to change.", and with an action in hand Bind to Action Bar, "Press the button combination you want to use for:" and the action. {right} with nothing selected is Cancel and leaves (Back, with an action from the Binds list in hand); {right} held for half a second is {right} itself, so it can still be changed. While it is open the bar shows all four sets, whatever its layout, and goes back after. You can still walk while it is open, as in the game's.
- Quick Bind picks up more: the game's own action on a face button (Jump, Interact, Inspect, Back) comes into hand as a copy and can be put on another button; a flyout in a slot (a paladin's Auras) moves to another button of the bar; Padline's targeting on {lb} and {rb} moves like any action.
- Padline's default targeting can be taken off its button: Unbind works on it, in Quick Bind and in the Binds list, and binding it to another button moves it there. It stays off until it is bound again or Reset To Default. The bar's {lb} and {rb} slots follow: gone when the tap does nothing, the action's picture when it does something else.
- Choose Action's tooltip never shows Currently Equipped beside it.
- Edit Mode asks before it leaves with changes not saved: the game's own box ("If you exit now you will lose any unsaved changes."), with Save and Exit, Exit and Cancel. Its legend moved to the top of the screen, over every piece, and steps to the bottom while the piece picked is at the top.
- Live Preview is a card at the top of the page's side panel, not one small line. The Preview box is gone: it only repeated the row. Inside Live Preview the tabs and sections can't be changed; Back leaves it.
- Cast Bar's Live Preview with Show on the game's cast bar marks where the game draws it, and says what shows.
- Target markers (Next Target Marker, Previous Target Marker) are given by the game's own marker action. In a fight they go on from the last marker given.
- Rings: {top} on the Rings tab is Bind, for the ring picked: Quick Bind opens with it in hand.

### Removed
- Show Bar (Interface › Bar) and Edit Mode's Hide for the bar: FamiliarPad's bar always shows while FamiliarPad is on. One press of the D-pad on that row hid it and left the game's own bar showing over FamiliarPad's buttons. A bar switched off before shows again. Edit Mode's Show (Always, In Combat, Out of Combat) stays; turning the add-on off gives the game's bar back.
- FamiliarPad's own bag window (its tabs, Sell / Buy / Buyback tabs, Mark as Junk, Item Menu, Sort and /fpad bags): the game's own bag does all of it, in FamiliarPad's look. Items marked as junk there are still sold by Sell Junk on Its Own.
- Keybindings' controller picture, its List and the button editor in the window. Quick Bind and the Binds list do their job.

### Added
- Target In Direction (Targeting, On to start): hold {lb} or {rb} and push {rstick}, and the game's own targeting by direction picks who the stick points at, friends on {lb} and enemies on {rb}, with its ring at your feet. Let go to keep the target; the camera rests while you pick. A tap is still a tap.
- Special actions: Ping, Ping: Attack, Ping: Warning, Ping: On My Way and Ping: Assist (Party and Combat). They ping what the crosshair is on or your target; with neither, the spot the game's pointer is on.
- Quick Bind: binding on your real screen, the way the game's own Edit Action Bars works. From Keybindings ({top}), the Quick Bind special action or `/padline bind`, the window closes and your bar lights up where it sits. Press a button, holding {lt}, {rt}, {lb} or {rb} first for that set as in play: it is selected, and what is on it is in your hand. Press another button: it lands there, and what was there comes into your hand. With no set held, {left} is Unbind, {right} is Cancel and {top} is Choose Action. It works on every button: the {lb} and {rb} sets, the buttons the bar has no slot for (in a row at the bottom right), and empty ones. {menu} leaves. It closes if a fight starts.
- Choose Action: a small list that opens from the button selected, pointing at it, with your bar still in view. Tabs with a picture and a name (General, each spec, Items, Macros, Special actions, Rings) on {lt} / {rt}; In Combat, Out of Combat and Hold on {lb} / {rb}; the game's tooltip beside it. {bottom} puts the action on the button. An action you already had on another button moves.
- Keybindings › Binds: everything you can bind in one list, in sections that open and close, each row with the button it is on or Not Bound. Not on a button yet lists the spells you know that are on no button. {bottom} on a row is Bind: your bar lights up with it in hand and the button you press takes it. {left} is Unbind.
- Keybindings › Config: Hold Time, Out of Combat Buttons (off: every button does its In Combat action all the time), Copy From Another Spec and Reset To Default.
- Padline's own targeting: {lb} and {rb} are Padline's buttons. Tapped, they target the nearest friend and the nearest enemy; held, each is a layer with what WoW Forever's own targeting bars do (yourself, your pet, the target's target, party members 1 to 4, the last enemy, Shoot, target markers; both held: focus, sheathe, bags, chat), every one of them a bind that can be changed. {lt} + {lb} opens the class ring where the game had its class button. Targeting › Padline's Targeting turns it off.
- Setup no longer suggests the chat keyboard on {view} (held): that button is how the game focuses its pop-ups, such as Release Spirit, and a Hold there took it away.
- Game windows (Toggle World Map, Open All Bags, Character, Spellbook, Talents, Game Menu) open by a click of the game's own menu button: no script, so no prompt to allow one and no taint. They are in the editor's Key Bindings tab too. The mount action casts one of your favourite mounts by name for the same reason.
- Next Target Marker did nothing: the game refuses an addon's own call for it. Fixed (see Changed).
- The Interact button went black on an NPC that is only talked to. It shows the game's cog there, greyed out of reach, as the game's own button does.
- A ring opened with Cast On: Stick Release could leave the camera turning on a controller where the game refuses a camera speed of 0. It now falls back to the least the game takes.
- An error on entering combat (the target's cast bar read a value the game keeps secret in a fight). Fixed.
- The Interact button went black on a vendor or other NPC with its own cursor picture. It now draws that picture the way the game does.
- Keybindings: the L1, R1 and L1 + R1 layers show what the game itself has on each button; a layer's name shows the button picked as its picture, not the word; the layers' row hides while a button is edited; the panel's heading no longer overlaps its first row; the face buttons' icons sit on their buttons.
- The editor's General and spec tabs show the spellbook's picture.
- A button set to a ring could do nothing after logging in (the ring was made after the button was set up). Fixed.
- The button editor, redone: three cards on top (In Combat, Out of Combat, Hold) with what
  each does now; one row of tabs on LT / RT with General and each spec as its own tab, then
  Items, Macros, Key Bindings, Rings and Game Default; the tab's actions as a grid of icons,
  each showing the button it is already on, and this button's own marked in gold; beside the
  grid, what the picked action does and where it is bound. Up from the grid picks the card.
- Interface › Combat Tools: the game's own Enable Cooldown Manager, Enable Swing Timer, Enable
  Damage Meter and Auto Reset Damage Meter, marked Game.
- Keybindings: each button's action is drawn on the button itself on the controller's
  picture, for the layer shown (LT / RT change it); the buttons held for that layer light
  gold, and a panel beside the picture says what the button picked does In Combat, Out of
  Combat, on Hold, and on every layer. A still edits it in place.
- Bags: an item on cooldown shows the game's dark swipe over its picture and the time left in
  its row.
- LB + RB held together is a layer of its own (LB + RB + Button), as LB and RB are: bind a
  button there by holding both, and Keybindings has a tab and the List a column for it. Every
  button Padline has nothing for there stays the game's (its Shortcuts bar).
- Special actions: Stop Casting and Attacking (both on one press), Stop Casting, Stop Attack
  and Toggle World Map.
- Edit Mode sizes the game's own pieces too: pick one up and LT / RT change its size in the
  steps WoW's Edit Mode uses (Player Frame 100% to 200%, Minimap 50% to 200%...). Menu saves the
  size into the game's Edit Mode layout with the place.
- Game Menu: Padline Edit Mode, right under Padline. The game's own Edit Mode button stays the
  game's.
- Hold Time (Camera and feel › Your Controller), Move Speed and Window Size (Edit Mode), Height
  (Interface › Cast Bar), Mark Size (Interface › Nameplates), and the game's Show Numbers for
  Cooldowns on Interface › Bar.
- Interface › Bar › Layout: Cross (Forever's), Row (side by side) or Compact (one bar, the
  layer held).
- Edit Mode: Show Grid and Grid Size (R3 in Edit Mode turns the grid on and off); with Snap on,
  pieces line up with the grid too. The Cooldown Manager's pieces are in Edit Mode when the game
  has them.
- Live preview: pages whose settings show on the screen itself (Interface › Bar, Layer
  change, Nameplates, Nameplate details, Rings look, Cast Bar, and Camera and feel › Camera)
  open as any page; R3 starts the live preview: the page as one column down the left of the
  screen, so the game shows beside it, and the real thing changes as a row changes, with a gold
  edge and a Live tag naming the row. Layer change plays the bar's change by itself, Cast Bar
  runs a test cast over and over, and Rings look holds a ring open where rings open. Back
  leaves it.
- Every other setting has a preview in the window: its value big (a switch, a slider with its
  default marked, or its choices), or a drawing of its own.
- Rings › Options › Cast On: Stick Release (the default, as the game's own rings: point at a
  spot and let the stick come back to the middle) or Button Release. Stick Release turns on the
  game's GamePadStickAxisButtons setting while chosen and puts it back otherwise.
- A ring shows a pointer where the stick leans, in the game and on the Rings page.
- Two more layers: LB + Button and RB + Button. While LB or RB is held the game shows its
  targeting buttons; a button given an action there does that instead, and the rest stay the
  game's. Wherever Padline says "press the button for this", hold LB or RB first, as with LT
  and RT; a shoulder pressed by itself is bound when it is let go, not the moment it goes down.
  Keybindings has a tab for each and the List a column.
- Button rules (Advanced view; R3 in the button editor): one button does different things by
  what's going on, checked top to bottom at the press: a form or stance, in or out of a fight,
  the target an enemy, a friend, dead or none, the focus an enemy, mounted, swimming, in a
  group, stealthed. Otherwise it does its In Combat action. Up to eight rules a button; they
  work in a fight, and each spec and profile keeps its own.
- Interface › Rings look: one look for every ring. Size (the same as Edit Mode's), Centre Text
  (the ring's name then the pick's, only the pick's, or nothing), Background, Highlight (bigger
  and lit, lit edge, bigger), Rumble on Pick (Off, Light, Strong), Sound on Cast. Advanced:
  Where Rings Open, Open Animation. Position: where the game's Start menu opens (it keeps the
  game's own look).
- Interface › Cast Bar: Padline's own cast bar (above the bar, where Edit Mode puts the game's,
  or the middle of the screen; width, spell name, time left), the game's, or none. The
  target's cast bar gets an orange edge while its spell can be interrupted. Advanced: Hide
  Game Cast Bar, and Latency Shading (the end of the bar where the next spell already queues).
- Settings pages can have Advanced rows that show only in the Advanced view; going to one from
  Search turns the Advanced view on.
- Search: View on any settings page finds a setting by name, from every page and in either
  view. Type with the pad's keys above the results (A types, X deletes, Y is space) or a real
  keyboard. On a result, the D-pad changes it right there, Y puts it back, A goes to it on its
  page; B goes back to where you were.
- A setup guide the first time Padline opens (and Help › Run Setup Again, `/padline setup`):
  your controller, the four sets on each button (hold LT, RT, both), a first spell, a ring,
  and which of Padline's screens you want. Every step can be skipped; Skip Setup changes
  nothing. A fight closes it.
- Targeting › Interact Button (Off to start): X can cast a spell or use an item of your choice
  in the cases you pick (a living enemy targeted, in or out of a fight; a friendly or dead
  friendly target; your focus an enemy), and stays the game's Interact for everything else.
  What's in front of you (loot, herbs, chests, NPCs) always goes to the game first. Start
  Attack Too (On to start) starts auto attack with the spell, as the game's Attack does. Each
  spec keeps its own cases, and the bar's X shows what the next press does.
- Hold L3 + R3 for a second to open or close Padline from anywhere, in a fight too (Help, Hold
  L3 + R3 to Open). The first time Padline opens it shows Your Controller.
- Rings › Remember Last Pick (Off to start): letting go in the middle casts the slice picked
  last time in that ring.
- `/padline check` (also Help › Check In Game): checks what Padline needs from the game (the
  Gamepad setting, game functions, pictures, nameplate settings, what secure code gets) and
  lists eleven things to try with the pad. The results also go in the saved file.
- Chat keyboard in the middle of the screen (`/padline chat`, or Chat Keyboard on any button
  from Special actions); the game's chat window stays where it is. A types, X deletes, Y is
  space, LB / RB move the cursor, L3 is Shift, LT / RT change channel (Say, Party, Raid, Guild,
  Whisper to whoever whispered last), Menu sends. The channel's last two lines show above the
  box, and words you may mean show above the keys. Slash commands work out of a fight.
- Quick chat: a ring of short phrases and emotes (On my way, Pull now, Thanks!, /wave...) sent
  with the stick, in a fight too, to raid, party or say. View on the keyboard shows the phrases
  and People (who talked to you lately and your party): A whispers, Y invites.
- Bags made for the pad: one row per item in big text, stacks in several bags added up, in
  groups (Gear, Use, Trade, Quest, Other, Junk) with tabs for each. The game's tooltip shows
  beside the row, with Currently Equipped beside gear. LB / RB jump between groups; A uses or
  equips (out of a fight), X marks as junk, Y opens Inspect, Link in Chat, Put in Ring and
  Destroy Item (asks first); Menu sorts with the game's own sort. The game's bag key opens them
  (Interface › Bags, Use Padline's Bags).
- At a vendor the same window opens on Sell with junk on top: X Sell Junk, Y Repair All, and
  anything that isn't junk needs A twice. Buy and Buyback tabs. Sell Junk on Its Own and Repair
  All Items on Its Own are there, both Off.
- Profiles: each spec keeps its own buttons, rings, bar and layout. Save As Profile keeps the
  one in use under a name; Copy Profile puts a saved one in (X deletes it); Undo puts back
  what was there for 10 minutes; Reset To Default starts the spec again. Copy To Clipboard
  and Import share a profile as text starting with Padline1: (the text is only read, never
  run). Nothing changes during a fight.
- Help: Controls Map, Speed Check (`/padline perf`, the game's own numbers), Something Not
  Working, What's New and Version. Help › Debug: the Debug switch (with the game's taint log),
  Lines Kept (1,000, 3,000 or 10,000), Check Layout Now, Copy Log, Clear Log, and what to
  record, layer by layer.
- Interface › Nameplates: quest marks on enemy nameplates (a skull and 5/12 for a kill your
  quest needs, a bag and 2/8 for an item it drops, a ! for anything else; two at most, gone
  once done), and WoW Forever's own nameplate settings marked Game, with the game's names.
  Padline sets them once, on its first load, to values for a controller and a small screen
  (always shown, enemies and their minions only, one size bigger, stacked, health
  percentage, aggro as a colour and a flash). Put Back the Game's Values undoes that.
  Aggro, cast bar and buff settings are on the Advanced tab Nameplate details.
- Edit Mode made for the pad (`/padline edit`, or the Edit Mode section): every piece that can
  move gets a box with its name. The D-pad or right stick jumps to the nearest piece that way;
  A picks it up, the left stick slides it, the D-pad nudges it, and it snaps to the middle of
  the screen and to other pieces (L3 turns snapping off). B puts it back, Y opens its numbers.
  Padline's bar and rings can also be sized (LT / RT), and the bar shown only in or out of
  combat, hidden or locked. The game's own pieces (Player Frame, Target Frame, Focus Frame,
  Party Frames, Cast Bar, Minimap, Objective Tracker, Chat Frame) are saved in the game's own
  Edit Mode layout, so they stay put with Padline off. Menu saves; B leaves without saving.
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

### Changed
- Edit Mode: the piece picked has a thick gold edge and a gold wash; the others a thin blue one.
- Keybindings, as ConsolePort's binding view: each button's callout also shows its action on
  every layer as small icons, the layer showing edged in gold; the button picked has a gold
  line and dot. The grey squares on the controller picture are now small round line ends.
- The Rings page is laid out as ConsolePort's ring manager: the ring's details on the left, the
  ring in the middle, the ring list on the right. Rings › Options shows its Unbind Key hint.
- The window shows the pages of a section as tabs under the top rail, with the buttons that
  change them; the section showing is filled in. The button editor says which buttons change
  In Combat / Out of Combat / Hold and the list, and marks the one being set.
- Lists that don't fit have a scroll bar with a chevron at each end.
- Key Bindings in the editor have pictures, and the game's own Back (stop casting, cancel,
  clear target) and Inspect are in the list.
- The editor's Spells tab shows each spell once, at its highest rank.

### Fixed
- {left} (the game's Interact) acts the moment you let go, and loots with the game's Auto Loot setting. Its release never reached the game's button, so every press was the game's half-second Hold: late, and with Auto Loot on it opened the loot window and looted nothing. Held half a second it is still the game's Hold. Jump's release arrives too.
- Buttons answer faster: a cast no longer re-made all ten of Padline's buttons and drew every bar slot again. Quick Bind's moves and swaps re-make them once, not six times.
- A flyout on a button (a paladin's Auras) opens instead of stopping with an error.
- Open All Bags, the game's backpack button and the game's bag keys all open Padline's bags when Use Padline's Bags is on. At a vendor only Padline's bags show.
- Holding {lb} + {rb} and opening the bags or the chat keyboard no longer leaves the bar on the {lb} + {rb} layout.
- Mashing buttons no longer stops the bar's animations: the game's own buttons on the bar (Interact, Jump, Back, Inspect, the targeting bars, the class action buttons) were drawn again from scratch at every press, which restarted their attack flash (so it stayed lit) and their cooldown swipe.
- Rings on Stick Release: resting in a slice, or moving the stick on a slant, could leave the
  ring stuck open, and letting go of its button then did nothing. Only the aiming stick's
  directions count now (the stick you move with no longer does), and every direction's
  release and the button's own release reach the ring.
- Bags: the item's tooltip goes on the side of the bags with room for it (it ran off the
  screen's right edge at a vendor).
- At a vendor the game's yellow controller pointer no longer goes looking for the game's own
  vendor window behind Padline's.
- Debug records everything now (Help › Debug, or /padline debug): every pad button and stick as
  the pad itself reports it and who had the button at that moment, the target and the game's
  Interact changing, casts, the game's red text, errors in Padline, and a full list of who holds
  each button, written when it is turned on, at login and after every re-bind. Lua errors show
  on screen while it is on. Reload and send SavedVariables\Padline.lua.
- Rings, Cast On: Stick Release: an open ring no longer keeps the stick from the game, which
  kept its directions from arriving and left the ring open on its spot. The camera is held
  still while a ring is open instead. The stick's directions are also switched on again at
  each login (the game keeps the setting but doesn't act on it until it is set).
- Edit Mode: the Chat Frame can be sized (Width and Height, as in WoW's Edit Mode).
- The game's Interact, Back, Jump or Inspect put on another button shows the game's own button's
  picture, which follows the target (a sword on an enemy), not a fixed cog.
- Game commands with no slash command of their own (Toggle World Map, Open All Bags, the game's
  menus...) did nothing on a button. They now run the game's own key binding, as a key bound to
  it would.
- /padline check failed with a Lua error ("The function keyword is not permitted"): its probe of
  the game's secure code had the word in it. The tests now refuse that word in secure code as
  the game does.
- /padline check says its result in chat too, and a part of the check that fails no longer
  empties the whole report.
- Cast On: Stick Release no longer leaves a ring open on the picked slice: letting the stick
  come back casts it.
- Your Controller: Found by the Game names the pad (it said None yet with a pad connected).
- The stick that aims a ring no longer turns the camera while the ring is open.
- B on Help › Debug goes back to Help, and closes a text box even while its text is selected.
- Rings are drawn as a wheel, like WoW Forever's own: a dark fill, a bronze rim and hub, a
  divider between each two slices, and a light behind the slice picked, so a ring stands off
  the game world. The ring's name and the pick's sit in the hub. Background now sets how dark
  the wheel's fill is (85% to start). The game's Start menu keeps its own wheel; Use the Ring
  Look is gone, Position stays.
- A button is never spelled out any more: every text in Padline (hints, settings and what they
  are about, the setup guide, Keybindings, the editor, rings, bags, chat, Edit Mode, lines
  Padline writes to chat) shows the button's own picture for your controller, and follows when
  the controller changes. Back paddles, which the game has no picture for, show their name.
  The copy box of `/padline check` keeps words, since it is text to paste.
- Button pictures in hints are bigger and sharp (the game's own prompt pictures at their full
  size).
- With the game's Gamepad mode off, Padline is fully off: no bar (it was left in the top left),
  no buttons taken, no windows, the game's own bags, Start menu, Game Menu and cast bar. It all
  comes back when Gamepad mode is turned on.
- The bar's buttons are drawn and move as Forever's own: a press shows for as long as the
  button is down; cooldowns sweep (the global cooldown too, charges and loss of control);
  counts; the range dot instead of a red icon; a cast crosses its slot and bursts when it
  lands; an interrupt, an area spell waiting for its place and a spell lit up all show. The
  game's own Jump, Interact, Inspect and Back are shown as the game draws them. Empty slots
  are the pad's own art, with no square behind a round one. The triggers and the class
  actions' buttons are pictures, never names. New settings on Interface › Bar: Show Global
  Cooldown, Cast Effects, Spell Alerts.
- The "On screen" section is now called "Interface", the game's own name for it.
- Padline's bags and the chat keyboard close when a fight starts and don't open in one, so the
  pad is yours at once (the game's own bags open instead; Quick Chat works in a fight).

### Known issues
- Nothing has been tried in the game yet. Edit Mode's saving into the game's own layout, and
  the stick in Edit Mode, are the parts most likely to need fixing once it is.
