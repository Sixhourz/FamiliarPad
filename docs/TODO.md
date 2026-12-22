# What's left

The list the author gets when he asks what's left. Keep it current: add what's agreed, strike nothing
until it's done (then move it to Done with its commit).

## Asked 10 Dec evening, from the author's first test of the redesign (not built yet)

- Bags answer the mouse as the game's do (pick up and drop, right-click use, shift-click link, drag to bank, trade, mail, bar): read Controller Forever's bag cells first. Picking an item up with the pad: asked the author what for.
- Bags Sort: the press arrives and C_Container.SortBags runs (Controller Forever calls the same), but FamiliarPad's grid is its own grouped order, so nothing moves on screen. Keep, drop or explain: his call.
- Colours read lighter than set in his screenshots: tell HDR or gamma from FamiliarPad's own textures before changing any.
- The blocked-action recorder missed ADDON_ACTION_BLOCKED for Link in Chat: find why.
- The bag key (ToggleAllBags, ToggleBackpack, ToggleBag) still closes the game's bags from FamiliarPad's code (CloseAllBags) away from a vendor: the same kind of call Controller Forever never makes (GAME_FACTS, taint). Change it as at the vendor: leave them open and faded, and close them with a secure click of the game's backpack button.
- Vendor: does TradeSkillMaster alone (FamiliarPad off) block the game's Back after a vendor? The author's one-minute test (GAME_FACTS).
- Vendor and the game's other windows (the author, 10 Dec 6:51 PM: "I dont want to break interface interactions bc the game does it for controller really well"): facts on how the game's controller mode moves between open windows (the triggers), what its bags do beside a vendor, bank, trade and mail, how Controller Forever joins in; a list of every place FamiliarPad sets aside, hides or takes input from a game window; then a proposal where the game's window stays and FamiliarPad's bags are one stop beside it. Facts and proposal to the overseer, then a card for the author.
- Bags: pick up an item and take it somewhere (the author: "Whatever you recommend"; the overseer chose taking it somewhere, not slot rearranging). Facts first on how the game's own controller mode, Controller Forever and ConsolePort do it, with a direct button; then spec and board to the overseer.

## Waiting on the author

- FamiliarPad's own controller pictures, built 22 Dec (tests only, unseen in the game). Your Controller: pick
  each controller in turn, Legion Go S and Legion Go 2 among them. Its picture shows (never a green or empty
  box: the game has not been seen loading a BLP that FamiliarPad's own tool wrote), and on Keybindings › Your
  Buttons each line ends on its button. Home and the setup guide show the same picture.
- Your corpse on Peek Map, built 20 Dec (tests only, unseen in the game). Die, release, and hold Peek Map as
  a ghost: the world map's corpse mark shows where your body is, at the same spot as on the world map, and is
  gone once you are alive again. In another zone than your body, it isn't there.
- Peek Map's Live Preview and the followed quest's area, built 17 Dec (the area seen working 18 Dec; the Live Preview unseen).
  Interface › Game Tools › Minimap Settings, {r3}: walk onto Peek Map Size, Opacity, Place, Show Quests;
  Peek Map shows at its place and size and each change shows at once; Back takes it away; the other rows
  ring the minimap. Then follow a quest that has a blue area on the world map and hold Peek Map: the same
  blue area shows under its mark, and no other quest's. Unknown until seen: whether the game draws an
  add-on's blob frame at all, and whether Forever's own zones have areas.
- Walk Group Frames on {lt} + {lb} held, built 13 Dec (tests only, unseen in the game). Try in a party, then a
  raid, with FamiliarPad's Targeting On and the special action on no button:
  - Hold {lb}, then {lt}, press Down three times: each member targeted in turn, as the frames sit on
    the screen; Left / Right cross a raid's columns. The same in a fight.
  - {lt} first, then {lb}: what is on {lt} + {lb} happens (a class ring opens), and the D-pad still walks.
  - {lb} alone + D-pad: its own binds (party 1 to 4, or what you put there). {lt} alone + D-pad: its own.
  - Targeting › Targeting Options › Walk Group Frames Off: {lt} + {lb} + D-pad is {lt} + D-pad again.
  - Under the party or raid frames a small row shows {lt} + {lb} (the game's own {lb} picture gone); held, it
    says {dpad} Select; with a game window open it is gone. Look at where it sits under the plain party frames.
  - `/fpad check`: the Walk Group Frames line says "on {lt} + {lb} (its own hold, on no button)".
- Healer D-pad, built 11 Dec (tests only, unseen in the game; spec step 3). Try on a paladin in a party
  (Targeting › Healer {dpad}):
  - Off first: the D-pad does its own binds, as before.
  - On, alone: still its own binds. In a party: Down picks the first member, the bar's name over the
    D-pad says who, their party frame gets a green edge. Up / Down step, Left is you, Right your focus.
  - With an enemy targeted, pick and cast Flash of Light: the heal lands on the pick, the enemy stays
    targeted. Target a friend: the heal goes to the friend; pick again: back to the pick.
  - In a fight: pick, heal. Bind Healer {dpad} (Special actions) and switch it in a fight.
  - Target Who You Pick On: a pick also targets them. In a raid: the D-pad's own binds.
  - A dead friend targeted: Resurrection / Redemption goes to the pick, not the dead target (known
    behaviour). Pick the dead member with the D-pad and cast: it goes to them.
  - `/fpad check` has a Healer line: on or off, group, pick, where heals go, party frame found.
- Double Tap, built 11 Dec (tests only, unseen in the game; spec step 2). Try (Keybindings › Config):
  - Both switches Off first: hold LT, RT and both and press a button: the game's own sets, as before.
  - Double Tap {lt} On. The same again: LT's set, RT's and both still work. With LT as Shift (Your
    Controller), Shift-click something with LT held: is it still Shift?
  - Quick Bind: tap LT, then hold it. The box says Set: {lt} {lt} + Button; press A, choose a spell.
  - Tap LT, then hold it: the left bar shows the LT LT set with LT's picture twice; A casts that spell,
    an empty slot does nothing. Let go: the bar is back.
  - Hold LT, use its own set, let go and press LT again at once: its own set, never LT LT.
  - Is Fast right for you? Try Normal and Slow.
  - `/fpad check` has a Double Tap line: the switches, what LT / RT are bound to, the last tap.
- Ground Spells, built 11 Dec (tests only, unseen in the game; spec: FamiliarPad spec: Ground Spells,
  Double Tap, Healer D-pad, step 1). Try on a warlock (Targeting › Ground Spells):
  - At Your Target, enemy targeted: one press of Rain of Fire. The channel starts on the enemy.
  - Clear the target and press. The circle drops at the crosshair; say where that was (the middle of
    the screen or the game's pointer): the About text is corrected to match.
  - With No Target on Do Not Cast: press with no target. Nothing happens.
  - At the Crosshair: press. It drops where the crosshair points.
  - Press Twice: two presses, as the game does.
  - The box under About names your ground spell and what one press does now.
  - `/fpad check` has a Ground Spells line naming each button with one.

- Group 7, built 11 Dec (tests only, unseen in the game). Try:
  - Hold L1 + R1, push the right stick up and down: the camera zooms; L3 centres it, R3 turns it round until you let go.
  - Keybindings › Binds › Special actions: Open FamiliarPad shows {l3} + {r3} held; Camera has Zoom In, Zoom Out, Center Camera, Flip Camera.
  - Hold R1: the ring shows at once; push the stick to pick; tap R1: the nearest. Move Target Nearest Enemy off R1: R1 does only its new bind, and Target In Direction's About says so.
  - Binds in two columns: Down from the foot of the left goes to the top of the right; Left / Right hop; the view moves a whole column; Rows 1 to 26 of N under them.
  - Targeting › Targeting Buttons: every shoulder button in words, Yours on your changes; {top} Quick Bind. Help › Targeting Buttons opens it.
  - Targeting › Interact: On an Enemy and Start Attack Too on top, the game's order as a table under them.
  - Switches round, with the dot; arrows each side of a choice box.
- First launch, one question (15 Dec, tests only, unseen in the game; the author's done test). On a new account (or delete `FamiliarPadDB` from the saved file), PC and Legion Go S:
  - A few seconds in: one window, the controller's picture, FamiliarPad Is On, Controller and its name, "Is this your controller?". The right one? {bottom} Yes. Else the D-pad left / right: the picture and the name change (Legion Go S among them), {bottom} Yes keeps it; {right} or {menu} puts back the one it found.
  - Yes goes on to six pages centred in the upper middle, bigger on the ultrawide (What FamiliarPad Adds, dots: seen dim gold, n of 6): Change Any Button with the bar's four face buttons glowing and the rest dimmed; Quick Bind (words only); Rebind Targeting with a plate of your own targeting under the guide; Rings with a ring of your spells beside it (the stick picks, nothing is cast); Edit Mode for the Pad with Edit Mode's boxes and names over the screen (nothing moves); Hide Chat, chat fading out over 1.5 s, hidden 2 s with a sample whisper toast and loot rows, back over 1.5 s, shown 2 s, again. {bottom} Next, {right} Back (page 1: the question again), {menu} Skip, Done on the last. Leaving Hide Chat by any way (Next, Back, Skip, a fight, Gamepad mode off) leaves chat as it was. Is the face glow on the right buttons, and does the ring sit clear of the pages?
  - Open the bag the first time: a plate beside it, "New  Bags  {top} on an item: Quick Bind, Split Stack, Inspect and more.", a gold line round its edge shortening over about 10 s, then it fades (or the next press ends it). Never again.
  - The bank or Send Mail the first time: "New  Bank and Mail  {left} on an item: To Bank." (at the mail: "Attach."), once, whichever comes first.
  - New Rank's plate: the gold line round its edge shortens over its 60 s.
  - The first nameplate in view: "New  Nameplates..." at the top centre, once. The spellbook: "Any Button...", once. FamiliarPad's window, once closed: "Rings...", once.
  - Home: What's New, Seen in the game: n of 5, a chip each; {bottom} Show Me opens its page; New to a Controller? starts Sets, Interact, Target, Main Menu on the plate. {left} Hide. Help › What's New brings it back.
- The redesign, group 6: Setup, Help and Profiles, and one keyboard (built 10 Dec, tests only, unseen in the game). Try:
  - Profiles: the row is Saved Profile (value: the profile picked); {bottom} Copy, {left} Delete opens a box with Cancel lit; Cancel keeps it; Right then {bottom} deletes, and the page says so.
  - Help › Debug: Clear Log asks first.
  - Search and chat: the same keyboard (numbers, then q w e r t y), the key with focus outlined in gold. In chat, type something, {right}, open it again: the text is still there.
- The redesign, group 5: the settings pages (built 10 Dec, tests only, unseen in the game). Try:
  - Any page with Live Preview (Interface › Cast Bar): the card at the top of the side panel has a
    grey edge and white title, no gold.
  - Targeting › Interact: no capitals anywhere; "Yours to change" is white, not gold; the spell
    name on that line is white; the small box says Right now.
  - Search ({view} on a settings page): the key with focus is outlined in gold, not filled; the
    prompt line says Back for {right}.
  - Chat keyboard: {right} says Back.
- The redesign, group 4: the pieces in the game (built 10 Dec, tests only, unseen in the game). Try:
  - Quick Bind: the box's words are as big as the window's (14, 16, 20) and fit the box; a long
    spell name still fits. The prompt line is on a dark band, right-aligned, Back last.
  - Bags: the prompt line in two rows, the window a little taller; the new-item dot is blue; no
    gold but the cell with focus. The focus edge sits outside the cell with a dark gap and stands
    out against white, green, blue and purple item edges. {menu} Close closes the bags (also from
    the item menu), {right} Back, {r3} Sort. The line above the grid says New, Quest Item or Junk
    for an item with that mark. At a vendor the same.
  - Edit Mode: {menu} Close and {right} Back both ask about unsaved changes in the game's box;
    Save and Exit saves. The prompt line says Piece That Way (D-pad) and Next Piece ({view}).
  - Quick Bind: the prompt line says Hold: Show Its Buttons for the triggers and shoulders, and
    Close for {menu}.
  - Chat: the keyboard's prompt line in two rows, all readable.
  - Edit Mode: its buttons are in the prompt line at the bottom in the window's order.
  - A ring on its button: the name in the middle is bigger (16) and still fits.
- The redesign, group 3: Rings, and the spellbook tabs (built 10 Dec, tests only, unseen in the game). Try:
  - Rings › Rings: only the lit spot looks focused; the ring showing has gold text and a gold bar,
    no outline. Up / Down change the ring and wrap; Up from the first ring lands on + New Ring.
  - Cross on the + spot: Add To Ring opens; its tab row is General, then each spec with its
    spellbook picture and name, then Items, Mounts, Macros, Special actions, Toys; L2 / R2 step it,
    and the row scrolls with the tab showing still in it. Cross puts the pick in that spot and the
    Rings tab says so in the line with a light edge. Circle goes back with nothing changed.
  - The rule picker (Advanced: Choose Action, R3, + Add Rule, a condition): the same tab row, all
    seven tabs showing, none cut off.
  - Rings tab prompt line: Ring (D-pad up / down picture) and Spot (left / right). Square Remove:
    the line says what came out. From a spot, an item already In Ring says Move Here and moves.
  - Whether Mounts and Toys tabs show at all (only if the game has those lists).
  - Rings › Options: Keybindings says Unbind on Square (as Binds does) and Set on Cross. Clear All and Delete
    Ring open a box with Cancel lit; Right then Cross does it; Circle cancels; pulling a mob with
    the box open closes the window and nothing is deleted.
  - Check the tab pictures: the Mounts tab uses Ability_Mount_RidingHorse and Toys uses
    INV_Misc_Gift_01 (not yet seen in Forever).
- The redesign, group 2: Keybindings (built 10 Dec, tests only, unseen in the game). Try:
  - Keybindings opens on Binds with focus on Quick Bind, row 1; A opens it. Triangle does nothing.
  - The prompt line on a spell on a button: Close, Search, Section, Tab, Unbind, Bind, Back; on
    a spell on no button there is no Unbind; on a section A says Show or Hide.
  - Special actions: its groups are headings; Down never stops on one.
  - Hold Down on the list: it repeats after a moment and speeds up; let go, it stops (the pad's
    D-pad index comes from C_GamePad.ButtonBindingToIndex: unproven).
  - A on a spell, press LT + B: the list is back and the panel says where it went. X: the panel
    says it is off its button.
  - Config: Reset Keybindings asks nothing; focus stays; an Undo row with the time left is under
    it; Down, A: the binds are back and the row goes.
  - A button's Rules (Advanced, R3 in Choose Action): L2 does nothing; A on a rule shows Change,
    Move Up, Move Down; Move Down twice; X: the panel names the rule that went.
  - Interface: the tab says Set change.
- The redesign, group 1: the window frame and the menu (built 10 Dec, tests only, unseen in the
  game). Try, on the Deck size (1280x800) and on the PC:
  - Open with Hold L3 + R3: the game's metal frame round the window, FamiliarPad in yellow in its
    band, nothing of the window under the frame's edges. Measure a capital letter at the
    smallest size on a 1280x800 screenshot (the floor is 13 real pixels).
  - R1 eight times: every section once, back to the first. L2 / R2 on a section with tabs wrap.
  - Profiles (one tab): no tab row.
  - Leave Targeting on row 3, go to Rings, come back: row 3 has focus.
  - Every settings page is one column; left and right change a value and never move focus.
  - The prompt line: Close first, Back last; on a switch it says Change, not Choose.
  - L3: Advanced rows appear, the band says Advanced, focus stays.
  - Options closes it. The Game Menu's FamiliarPad button opens it again on the same row.
  - Start a fight with it open: it closes and every button casts. Try to open it in the fight:
    the game's red line, "You can't do that while in combat", and nothing opens.
  - A page with Live Preview: R3; docked at the side, no L1 / R1 / L2 / R2 pictures; the mark
    round the real thing is light, not gold.
- The 9 Dec night list (his 20 items and follow-ups; built 9 and 10 Dec, tests only, unseen in
  the game). Try:
  - Quick Bind: the box is in the middle with the game's words; the bar opens to all four
    sets; picking up and putting down is one step each with no lag; every button places with
    one press, and {menu} opens Options (or leaves with nothing selected; 11 Dec).
  - Loot: Square on a corpse loots with Auto Loot on; held, it loots all.
  - A paladin's Auras in a slot: the game's own pop-up opens and picks.
  - Bags: the bag button opens the game's own bag in FamiliarPad's look (12 Dec).
  - L1 + R1 with the bags or chat open: the bar comes back when they are let go.
  - Unbind on Target Nearest Friend (L1): it goes, and stays off after a reload.
  - Edit Mode: the legend at the top; Circle with a change shows the game's unsaved box.
  - A settings page with a preview: the Live Preview card; inside, L1 / R1 / L2 / R2 do nothing.
  - Cast Bar, Show on the game's: Live Preview marks where the game's bar is.
  - Interact on an NPC that only talks: the cog, not black.
  - L1 + Triangle with a target: a marker; again: the next one. In a fight too.
  - Bind a Ping (Special actions, Party and Combat) and press it in a party.
  - Rings tab, Triangle: Quick Bind with the ring in hand; press a button; the tab is back.
  - Rings stopping the character: turn Debug on, open a ring while walking, send the saved
    file (the log now says who had the sticks).
- Asked of the author, 10 Dec: what the Interact preview doesn't do (item 11, his line was cut off);
  what Inspect on R1 + D-pad Up should have done (it opened the menu of the player targeted
  two seconds before); whether Circle held for Circle itself suits him; which Cast On his
  rings use when they stop him.
- Targeting by direction (item 12; built 10 Dec on the author's "Go with your recommended", tests
  only, unseen in the game; scope, promises and done test at the top of `Core/Aim.lua`). Try:
  - Hold R1 and push the right stick toward an enemy: the game's ring shows at your feet, the
    enemy is targeted and the camera doesn't turn. Let go of R1: the target stays.
  - The same with L1 and a friend.
  - Tap R1 while turning the camera: the nearest enemy, as before.
  - In a fight: the same, letting go of R1 before the stick. If the target jumps to the
    nearest enemy on the release, say so (the unproven part).
  - Targeting, Target In Direction, Off: the stick with R1 held turns the camera again.
- FamiliarPad on the Start menu's wheel (item 4): not built. The wheel's list is the game's own
  and an addon's entry taints it (facts in `docs/GAME_FACTS.md`). FamiliarPad is in the Game Menu.

- The Keybindings rethink (built 9 Dec on the author's "Build it.", unseen in the game; the promises
  and done tests are at the top of `UI/QuickBind.lua` and `UI/Pages/Keybindings.lua`). Try:
  - Quick Bind: Keybindings, Triangle: the window closes and the bar lights up. Move the left
    stick: the character must not move (the unproven part). Hold L2, press Square: that slot
    is empty and marked, the banner names its spell. Hold L2, press Cross: the spell is there
    and what was there is in hand; Circle (nothing held) puts that where the first came from.
    Square with nothing held: Unbind.
  - Choose Action: select a button, Triangle: the small list opens over the bar, pointing at
    the button, with the game's tooltip beside it. L2 / R2 change the tab, L1 / R1 change In
    Combat / Out of Combat / Hold. Cross puts it on; Quick Bind stays open. Do the tab
    pictures for Macros and Rings show (unseen icons)? Does the tooltip show a spell?
  - Binds: Not on a button yet lists spells on no button. Cross on one: the bar lights with
    it in hand; hold L2, press Circle: the list is back and its row shows L2 + Circle. Square
    on that row: Not Bound. Special actions opens to its four groups.
  - Config: Hold Time, Out of Combat Buttons, Copy From Another Spec, Reset To Default (the
    last two act at once; Profiles, Undo puts things back for 10 minutes).
  - Auto Loot is under Targeting now.

- The game's own bag in FamiliarPad's look (built 12 Dec on the author's OK of the board, unseen in the game;
  the promises are at the top of `UI/GameBags.lua`; FamiliarPad's own bag window is gone). Try:
  - Open the bags: the window's metal frame round the game's bag, "Bags · Free X of Y" on top,
    each cell in the bar's slot art with its edge in the item's colour, the item level on gear.
    The game's count, quest mark, junk coin and new glow as the game draws them.
  - The pointer on a green item glows green; on a plain item or an empty slot, white.
  - At a vendor: {lt} / {rt} between the vendor and the bag: the gold glow follows the bag.
  - Every press the game's: Cross picks up, Square sells or uses, Triangle More Actions.
  - Interface › Bags › FamiliarPad's Look Off: the game's bag exactly as the game draws it.
  - Position: each choice; Size 70% to 150%; Move in Edit Mode, save: they open there.
  - /fpad check: the line "The game's bag:" lists each part as yes.

- Interact as the game's own list, Attack swappable (built 9 Dec on the author's "Just one for now",
  unseen in the game; the promises are at the top of `Core/Interact.lua`, the done test in the
  spec doc). Try, on the paladin:
  - Targeting, Interact: the game's lines top to bottom. Cross on "Target is an enemy": the
    window closes and Choose Action opens from Square on the bar, spells and items only.
    Choose Judgement: the page is back, lines 5 and 6 show it, Start Attack Too is under
    line 5, and Judgement is still on its own button.
  - Out of a fight: target a living enemy, press Square: Judgement, and the swing starts.
    With no target and an enemy in front: Square targets it and casts. At a vendor, a
    mailbox, ore, a corpse: the game's own, nothing cast, and held Square loots all.
  - In a fight with nothing targeted and an enemy in front: ONE press targets it, starts the
    swing and casts Judgement (the unproven part: the cast following the game's press in
    the same macro). The same with a chest in reach: it opens, nothing is cast.
  - Square's picture: Judgement where the press ends in it, the game's own otherwise.
  - Triangle on line 5: Attack is back and Square is the game's own button again.

- FamiliarPad's own targeting (built 9 Dec, unseen in the game): tap L1 with a friend near, hold
  L1 and press Cross (yourself; letting go of L1 targets nobody else), tap R1 at an enemy,
  hold L2 and press L1 (FamiliarPad's Auras ring, no pop-up of the game's). Not matched from
  Forever's own: the D-pad over raid frames in a raid, and the L1 + R1 buttons for the buff
  frame, the quest tracker and the action bar pages. Say if any of those is missed.
- Pop-up focus (Release Spirit): the author may have pressed the wrong button; View is the game's.
  On hold until he has tried it. If View has the chat keyboard on its Hold, that takes it away.

- Run `/fpad check` in the game and send the results. Nothing counts as working until it
  has been seen in the game.
- CurseForge beta (the author, 12 Dec): the project is made (id 1870383, in FamiliarPad.toc's
  `## X-Curse-Project-ID:`; a release stops before uploading if it is missing or 0). Take the five screenshots listed in `docs/CURSEFORGE.md`.
  Say go for the move in `docs/PUBLISH.md` section 3 (history scrub into a new repo
  `Sixhourz/FamiliarPad`), then add the `CF_API_TOKEN` secret to that new repo and make it public.

## Mine

Also:
- Fix what the review thread ("Review FamiliarPad v1 against spec") finds.
- First upload, once the id is in and the move is done: rename `## Unreleased` in CHANGELOG.md
  to the version (`## 1.0.0-beta.1`) and push the tag `v1.0.0-beta.1`. The release step runs the
  tests, checks the tag, the id and the token (`tools/release_check.py`), and uploads a Beta.

## Done

- Own pictures for the Steam Controller (2026) and the Legion Go S (5cc56df).
- Button editor as boards E1 and E2: a tab per spec, spells as an icon grid (28b7925).
- Ring Stick Release: each stick direction on its own button, from the author's debug log (aae33d9).

- Button rules, Advanced view (810ea08).
- Rings › Look and the Start menu restyle (86bc14a).
- Interface › Cast Bar; Advanced rows on a page (7a4c135).
- Search: View on any settings page (96f1adc).
- Setup guide on first open; bags and chat close when a fight starts (a04d8a2).
- Interact Button, and the new `/fpad check` lines and steps (2e68d1e). Replaced 9 Dec by
  Interact as the game's own list with the Attack line swappable (see Waiting on the author).

- Bags and chat take the pad through bindings out of a fight (2cc383e).
- Release notes from the tag's CHANGELOG section, `docs/CURSEFORGE.md` (613ef76).

## Reuse audit (9 Dec, the author: "harp on reusability and consistency")

Shared now: the special actions list (`ns.SPECIAL_ACTIONS`, Core/Specials.lua), `ns.SameAction` / `ns.ActionKey`,
`ns.ButtonAction` (what a button does, with the game's own as the fallback), `ns.GameText` (a game string or ours),
`ns.LayerTitle(layer, spot)`.

Folded together (9 Dec, on the author's go):
- Tabs: `UI.Tab` / `UI.TabShow` (UI/Theme.lua) for the window's rail and page strip, Choose Action's tabs and chips, the Rings Items
  kinds. One look.
- The round cut: `UI.Round` for the ring's slices, the Rings manager's, Quick Bind's row of buttons off the bar,
  and the wheel. (The bar's slots keep the game's own slot masks.)
- Pick lists: `UI.PickLines` / `UI.PickDraw` / `UI.PickMove` (UI/Rows.lua) for the Rule picker (the Interact
  picker went 9 Dec: Change opens Choose Action; the Rings editor's Add To Ring moved to `UI.ActionGrid` 12 Dec).
- Lists of actions: `UI.ActionGrid` / `UI.ActionItem` (UI/ActionItem.lua, 12 Dec, board ActionNames) for Choose Action,
  All Actions and Add To Ring; Your Buttons' callouts wear the same dress (`UI.ActionItemDress`).
- The setup guide's four sets show the buttons held (`ns.LayerHeld`), not "Button".

Rule from here: before a list, a helper or a widget is written, look for the one that exists and extend it.

- One list row, `UI.ListRow` / `UI.ListRowOn` (UI/Rows.lua): settings, the pick lists, the Interact lines, the Rules, the Rings list and Search's results were six copies of the same row (fill and gold edge while selected). Each page still lays out its own columns in it. The setup guide's cards and the pop-up menus (bag menu, Edit Mode options, chat) are a different look and stay their own.
