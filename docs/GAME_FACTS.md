# What is known to be true in WoW Forever

How the game really behaves for a controller addon, each fact with where it came from. Read this
before building or fixing anything; add to it in the same commit as the fix that taught it.

How sure each fact is:

- **Seen**: seen in the game on the author's PC (his words, a screenshot, or his debug log).
- **File**: read in Blizzard's own interface files for the build (path and file id given). True
  of the code; how it behaves for an addon may still need seeing.
- **CF**: how Controller Forever does it, a working addon in Forever. Facts only, never its code.
- **Unseen**: built on a reading of the files, not yet seen working. Not a fact yet.

Game: 1.60.1 (the author's client 1.60.1.71346; files read at 1.60.1.71309), game type "camelot", a
modern client (the retail engine with Classic data).

## Where to look things up

| Source | What it is good for | How |
| --- | --- | --- |
| Blizzard's interface files for the exact build | What the game's own UI code does | `curl "https://wago.tools/api/casc/<file id>?version=1.60.1.71309"`; find ids with `https://wago.tools/api/files?search=<part of a path>&version=...` (`urllib` gets a 403, use curl) |
| Ketho/BlizzardInterfaceResources, branch `forever` | Lists of functions, events, CVars, atlases, strings | raw.githubusercontent.com |
| warcraft.wiki.gg | The engine's rules in prose: Secure Execution and Tainting, SecureActionButtonTemplate, Restricted environment, macro conditionals | Written for the retail game: the rules mostly hold, the function lists don't |
| Controller Forever (CurseForge id 1715514) | How a working addon does a thing in Forever | Download the zip, unzip, read. All Rights Reserved: facts only |
| ConsolePort (github.com/seblindfors/ConsolePort) | Screens and flow the author likes; needs the game's Gamepad mode OFF, so its input code doesn't apply | Artistic 2.0 |
| hated-wow MCP 0.6.1 (only on the author's PC) | Lint and TOC checks | Its Forever data is beta build 70009 and its function list doesn't cover Forever |
| The author's debug log | What happened in the game | Debug on, `/reload`, then `WTF\Account\<account>\SavedVariables\FamiliarPad.lua` |

The files say what the game's code does. They do not say what the engine lets an addon do
(taint, secret values, what a secure button may run). That is only known from the game, from a
working addon, or from this page.

Useful file ids: mainactionbarframe.lua 7050703, actionbarbutton.lua 7050709, pageunit.lua
7050710, actionbartemplates.xml 7050711, targetactionbars/ friendly 8419625, hostile 8419626,
shared 8419627, shortcuts 8419628, static override bar 8419629, classactionflyout.lua 8474101,
camelot/classspellflyout.lua 8484043, blizzard_gamepad bindings.xml 6188183, core.lua 6188365,
holdbindings.lua 6904397, framecontrolsmanager.lua 7375357, smart navigation utility 6188063,
restrictedframes.lua 7276835, gamepad settings 6225885, Edit Mode manager 7110239,
micro buttons xml 7465599, inputicontexture.lua 7009739.

## Taint and what a button may run

- **Seen.** A script line in a button's macro (`/run ...`) makes the game ask the player to allow
  scripts, and after it has run the game distrusts its own buttons: in the author's log the game then
  blocked its own `SetPreferredGamepadInteractTarget`, `SpellStopCasting`, `SpellStopTargeting`,
  `ClearTarget` and `RunBinding`, so Interact, Back and the button itself all broke at once.
  **Never put `/run` on a button.**
- **CF.** A game window is opened by clicking the game's own menu button from the macro:
  `/click QuestLogMicroButton` (Forever's map and quest log are one window; retail's name is
  `WorldMapMicroButton`), `/click MainMenuBarBackpackButton`, `CharacterMicroButton`,
  `SpellbookMicroButton` / `PlayerSpellsMicroButton`, `TalentMicroButton`, `MainMenuMicroButton`.
  A click on a game button counts as the player's own press. FamiliarPad: `ns.COMMAND_CLICK`.
  (Unseen in FamiliarPad until the author presses it.)
- **CF.** A mount is cast by name: `/cast [nomounted] <name>` then `/dismount [mounted]`. The Mount
  Journal's "random favourite" is script only.
- **File.** `ERR_NOT_IN_COMBAT` is "You can't do that while in combat" (GlobalStrings, 1.60.1.71309);
  `UIErrorsFrame:AddMessage(text, 1, 0.1, 0.1)` puts it in the game's red error line. FamiliarPad
  says it when asked to open in a fight. (Unseen in FamiliarPad.)
- **CF.** Controller Forever's menu closes on `PLAYER_REGEN_DISABLED` and doesn't open in a fight.
  FamiliarPad's window does the same since the redesign of 10 Dec.
- **Unseen.** The game's metal window frame is the layout `ButtonFrameTemplateNoPortrait` of
  `NineSliceLayouts`, drawn with `NineSliceUtil.ApplyLayoutByName(frame, name)` (atlases
  `UI-Frame-Metal-Corner*`, `_UI-Frame-Metal-Edge*`, `!UI-Frame-Metal-Edge*`; CF draws its Game's
  border from the same pieces). FamiliarPad's window uses it; how much of the edge it covers
  (`UI.FRAME`) is a guess until measured in the game.
- **CF.** Adding a button to the Game Menu's own list taints Log Out; hiding `GameMenuFrame` from
  addon code taints the bars. FamiliarPad's Game Menu button is its own secure child of the menu and
  closes the menu with a `/click` of the game's B button.
- **File.** The game's mixins for bar buttons (`ActionBarActionButtonMixin` and its Update, OnLoad,
  spell alerts) register the frame into the game's shared lists. Never mix them into an addon
  frame; build own frames and drive them with the game's pure helper functions.
- **Seen.** Covering a game button with an addon button of the same place (Edit Mode in the Game
  Menu) was buggy. Never cover the game's buttons.
- **Seen.** `SetPropagateKeyboardInput` is blocked in a fight. There is no
  `SetPropagateGamePadInput`.

## Secure buttons and snippets

- **Seen.** `SetRaidTarget` is forbidden to addon code in this game (the author's log, 9 Dec: Mark
  Next did nothing, the game logged it as blocked). **File.** The game's own secure action does
  it: a button with `type = "raidtarget"`, `unit`, `action` (`set`, `set-unmarked`, `clear`,
  `clear-all`, `toggle`) and `marker` (`securetemplates.lua`). **CF.** One such button, clicked
  from the bound button's macro (`/click <name> LeftButton 1`), with a wrapped snippet that
  lines up the marker; a snippet can't ask which marker a unit wears, so it is told out of a
  fight and counts on by itself in one.
- **File.** A secure action button acts on the down click when its `useOnKeyDown` attribute is
  true, or `pressAndHoldAction` is, whatever Cast On Key Down says
  (`SecureActionButton_OnClick`); with `pressAndHoldAction` the release runs `typerelease`.
- **File.** `/ping [conditions] <kind>` is a secure slash command
  (`slashcommandsoverrides.lua`): kind `1` Attack, `2` Warning, `3` On My Way, `4` Assist (the
  words work only in the game's own language), none = the game picks. With a unit it pings the
  unit; with none it pings what is under the game's pointer. A line with conditions that
  picked no unit does nothing, so a ping macro is two lines (**CF**): the unit line,
  `/stopmacro` on the same conditions, then a bare `/ping`. The game's own keys are
  `TOGGLEPINGLISTENER` (acts on release), `PINGATTACK`, `PINGWARNING`, `PINGONMYWAY`, `PINGASSIST`.

- **Seen.** A restricted snippet refuses the word `function` anywhere in its text, even inside a
  string, and refuses curly braces ("The function keyword is not permitted").
- **Seen.** A button bound to several keys gets ONE release: the first of those keys let go
  after their presses. The other keys' releases never arrive. So two keys that must both report
  a release need two buttons (the ring: `FamiliarPadStick1` to `4`, one per direction).
- **File.** A wrapped or handler snippet gets `control` (the header's handle), not `owner`.
  `ClearBindings`, `SetBindingClick` and `SetFrameRef` are methods of a handle only inside a
  snippet; outside, use the global functions. `SetBindingClick` needs a named target.
- **File.** A `SecureActionButtonTemplate` button has no `SetFrameRef`; `SecureHandlerSetFrameRef`
  refuses nil, so a cleared ref is a cleared `frameref-<label>` attribute.
- **File.** The secure `click` action passes no down press. The game's own face buttons act on
  the down press, so they are pressed with `/click <name> LeftButton 1` and released with
  `/click <name> LeftButton 0`, both as macros (`typerelease` = `macro`, the text swapped in by
  the snippet on the release). Controller Forever does the same.
- **File + seen.** A snippet reads a frame kept in an attribute as nil
  (`restrictedframes.lua` `HANDLE:GetAttribute` scrubs everything but strings, numbers, booleans
  and frame handles). So a snippet can never copy a `clickbutton` from one attribute to
  another. FamiliarPad did, for the release of the game's buttons: the release never arrived
  (the author's log, 9 Dec). The test mock now scrubs the same way.
- **File.** The game's Interact button is a hold handler of 0.5 s (`mainactionbarframe.lua`,
  `inputbuttonutility.lua` `CreateHoldClickHandler`): the tap is the RELEASE inside 0.5 s, and
  it interacts with the game's Auto Loot setting; held 0.5 s it interacts with the opposite of
  that setting (Auto Loot on: the hold opens the loot window and loots nothing). A press with no
  release is always the hold.
- **Seen.** The game sends `ACTIONBAR_SLOT_CHANGED` for a slot every time its action is USED,
  not only when what it holds changes. Compare `GetActionInfo(slot)` before acting on it.
- **File.** A flyout in an action slot (a paladin's Auras) opens only from the game's own
  crossbar button (`actionbarbutton.lua` `HandleFlyoutClickOverride`). From another secure
  button of type `action` the game's pop-up stops with an error (`SpellFlyout.lua:389`: it calls
  the button's `TogglePopup`).
- **File.** `SecureStateDriver` re-checks its condition every 0.2 s.
- **File.** Macro conditions cannot see health, auras, cooldowns or power.
- **Seen.** A key FamiliarPad binds to its own button loses the game's binding on that key
  completely: nothing of FamiliarPad's can run a game binding that has no button to click. The View
  button's tap is the game's "focus the pop-up" (`TOGGLEUIFOCUS`, so Release Spirit can be
  reached); a Hold of FamiliarPad's on View takes that away.

- **Seen.** Opening the game's chat edit box from FamiliarPad's code (`ChatFrameUtil.OpenChat` /
  `InsertLink`, from the bags' Link in Chat) was blocked ("Interface action failed because of an
  AddOn"), and afterwards the game's own `SetPreferredGamepadInteractTarget()` was FORBIDDEN as
  FamiliarPad's each time it drew Interact, until a reload (the author's log, 10 Dec). Never open the game's
  chat from FamiliarPad: links go into FamiliarPad's own chat keyboard.
- **Seen.** A Cross that a menu takes still clicks the secure button its binding points at:
  clear the button's `type1` in its PreClick (which runs before the click reads it) unless the
  press is meant to use the item (the bags' Inspect equipped the item, 10 Dec).
- **Seen.** At a vendor (the author's log, 10 Dec 6:39 PM): the second visit, with the vendor as an
  interactable target, the game's `SetPreferredGamepadInteractTarget()` turned FORBIDDEN in the
  frame the vendor's window opened, blamed on TradeSkillMaster, and from then on every Back press
  (the game's bar button, clicked by FamiliarPad's `/click`) was FORBIDDEN `SpellStopCasting`,
  `SpellStopTargeting`, `ClearTarget`, until a reload. The first visit, target not interactable,
  showed nothing. In that frame FamiliarPad also marked the window ignored for the pointer
  (`SmartNavigation_MarkFrameIgnored`) and closed the game's bags (`CloseAllBags`), and on the
  first visit's close called `CloseMerchant()`, all from its own code. Whether TradeSkillMaster
  does it with FamiliarPad off: **not known yet** (test: FamiliarPad off, TSM on, target a vendor, open
  it, leave, press Back).
- **CF.** Never open, close or mark the game's windows from add-on code (`OpenAllBags`,
  `CloseAllBags`, `ShowUIPanel`, `HideUIPanel`, the pointer's marks, `InsertLink`): it runs the
  game's window-focus manager (`ContainerFrame.OpenBag` -> `FrameControlsManager`, `SmartNavigation`
  OnHide -> `InputBindingManager:RemoveSet`) as the add-on's, and later the game's interact target
  and its bar buttons' clicks are FORBIDDEN (CF's TaintWatch record of 17 Oct; its Preview and
  BagRead notes). CF fades a game frame with an Alpha animation of its own aimed at it
  (`SetTarget`), nothing set on the frame, and closes a game window by clicking the game's own
  button from a secure macro. FamiliarPad leaves a vendor that way since 11 Dec (`/click
  MerchantFrameCloseButton`, unseen); it still sets the vendor's window aside with the pointer's
  mark and closes the game's bags there, until the vendor is redone so the game's windows keep
  working as the game made them (the author, 10 Dec evening; docs/TODO.md).
- **CF.** Among override bindings with priority the newest wins, and the game's pointer binds its
  keys again for a window it points at (the vendor window's delayed update did it): CF puts its
  own back over them after (`Binds:putBackOver`). So a vendor window that is only faded, not
  marked, can take the pad's keys while unseen; that is why FamiliarPad's mark can't simply go.
- **File.** `merchantframe.lua` (vanilla, 5613337): the window's OnShow calls `OpenAllBags(self)`,
  its OnHide `CloseMerchant()` and `CloseAllBags(self)`; the window is a `ButtonFrameTemplate`, so
  its close button is `MerchantFrameCloseButton` (merchantframe.xml 5613830).
- **Seen.** Other add-ons do the same to the game's controller code, with FamiliarPad clean (the author's log
  12 Dec, 1045-1058 s): the world map closed and from that frame the game's own
  `SetPreferredGamepadInteractTarget()` (on soft-target changes, no press), `RunBinding`, `DescendStop` and
  the Back calls were FORBIDDEN, blamed on GatherMate2. GatherMate2 1.52.8 puts its own world map pins
  (`map:AcquirePin("GatherMate2WorldMapPinTemplate")`, mouse-enabled when "World Map Icons Clickable" is on, the
  default) into the map the game's pad cursor walks. TradeSkillMaster at a vendor (above) moves the game's
  `MerchantFrame` off screen, calls `MerchantFrame_Update()` and `CloseMerchant()` from its own code
  (LibTSMWoW Service/Move.lua, API/Merchant.lua), the calls the CF rule above forbids. The game names whoever
  tainted the run: FamiliarPad was named on 9 Dec (its own bug, fixed) and is not since. Not proven: the same with
  FamiliarPad off, and whether "World Map Icons Clickable" off stops GatherMate2's.
- **Unseen.** Once the game blocks its own Back (any of `SpellStopCasting`, `SpellStopTargeting`,
  `ClearTarget`, whoever is blamed), FamiliarPad puts its own Back on Circle until a reload:
  `/stopspelltarget`, `/stopcasting`, `/cleartarget` from its secure button (`ns.OWN_BACK`).
- **Seen.** `C_GamepadTargeting` called by FamiliarPad works out of a fight (Target In Direction,
  The author 10 Dec). In a fight: not yet seen.

## Ground spells (Core/Ground.lua)

- **CF.** No game setting gives a ground spell in one press from the pad's buttons:
  `SpellTargeting` 2 puts the circle on the target and still waits for a second press, 1 and 3 only
  put the circle up, `GamePadCursorForTargeting` and `GamepadConstrainedGroundTargetEnabled` only
  move it (Controller Forever 3.9.68, `ControllerForever_Forms.lua` "Ground Spells", tried on a
  warlock 29 Oct).
- **CF.** The cast written twice in one press drops it on the target: `/cast
  [@target,harm,nodead] X; [@cursor] X` then `/cast [@target,harm,nodead] X` (the first line puts
  the circle on the target, the second drops it). A helpful one (Healing Rain) uses `exists` in place
  of `harm`. `/cast [@cursor] X` drops it at the crosshair in one press.
- **CF.** A thrown item (bomb, grenade) is the same with `/use`: `[@cursor]` throws it at the
  crosshair; the line twice at an enemy target throws it there (CF, 6 Nov; their 29 Oct note said a
  second `/use` never throws it, and was overtaken). An item's circle with nobody targeted, and Pet
  Move To's, can't be dropped by any macro (Blizzard stopped `/petmoveto [@cursor]` in 7.3.5): CF
  then arms a left click on the next press. FamiliarPad leaves both to the game.
- **CF.** A lower rank is cast by name with its rank, `Rain of Fire(Rank 2)`, and only when it is
  lower than the rank the game casts by that name (`C_Spell.GetSpellInfo(name).spellID`): a talent's
  version (Vanguard's Charge) can carry the same "Rank 1" as the old spell, and the name with that
  rank cast the old one (CF `castValue`, Forms.lua, 10-19). The rank is the one number in the
  subtext, in any language ("Rang 3"; CF 11-10). A name with brackets of its own gets `()` after it.
  FamiliarPad does this for a bind that holds only an id (a crossbar slot), and casts a bind that names
  its spell (a ring's slice) by name, as its own spell attribute does.
- **File.** `C_Spell.GetSpellSubtext` reads `""` until the game has loaded the spell's text;
  `C_Spell.IsSpellDataCached(id)` says whether it has, `C_Spell.RequestLoadSpellData(id)` asks, and
  `SPELL_TEXT_UPDATE` (spellID) / `SPELL_DATA_LOAD_RESULT` (spellID, success) say it came (all in
  Forever's lists, Ketho `forever`). CF doesn't wait (it rebuilds 2 s after login and after each
  fight). FamiliarPad leaves a spell whose text isn't loaded to the game's own two presses (which cast
  the bind's rank) and writes the buttons again out of a fight when the text arrives: never the
  highest rank by mistake.
- **Unseen.** Where the crosshair is for `[@cursor]` from the pad (the middle of the screen, or
  the game's pointer): the author's done test says.

## Double Tap (Core/DoubleTap.lua)

- **CF.** The game reads LT and RT themselves for its own trigger sets (Forever's crossbar
  modifiers), so the triggers' keys can be bound to an addon's button and the game's sets still work.
  CF binds each trigger with every modifier mix (`SHIFT-`, `CTRL-`, `ALT-` and their mixes) to its
  button, since LT may stand in for Shift (Controller Forever 3.9.68, `ControllerForever_TriggerHold.lua`
  "Double Tap", `ControllerForever_TriggerTap.lua`).
- **CF.** Secure code has no clock: the wait for the second press is counted by a state driver, one
  count each 0.2 s. Fast 2 counts (0.2 to 0.4 s), Normal 3, Slow 5. A tap: pressed and let go, nothing
  else pressed, not held past the hold time. The second press must be the same trigger, the other
  not held. Players complained when a trigger held for its own set, let go and pressed again soon
  after opened the Double Tap set: Fast is CF's default.
- **CF.** While a trigger's key is an addon's, the game's own idea of which set is held goes stale
  (`GamepadMode.IsLeftModifierDown`, its modifier callback, its own bar): it follows the trigger
  through the key's own binding (`GAMEPADLEFTMOD`). CF recorded "Bottom" for two seconds after the
  triggers were let go (10-11), so it shows the set and binds the buttons itself, asking the pad
  (`TriggerTap.lua`, setkeys and `cr-nb-bare`). FamiliarPad's bar asks the pad for such a trigger, and
  follows its button's press and release (`ns.TriggerDown`, `DOUBLE_TAP_TRIGGER`); before 11 Dec it
  waited on the game's callback and never moved (the author: "it can also prevent using the trigger
  normally").
- **FamiliarPad.** A mark never outlives its trigger: a press of a trigger that isn't a second press
  clears it, and so does the clock's next look (0.2 s) once the pad says that trigger is up. A
  second press's release lost to another bind left the mark up in the tests, and the next plain
  hold was the Double Tap set. Lua asks "is this trigger held" of one helper (`ns.TriggerHeld`);
  the game's bar in use (`GetActiveBar`) is not asked while a trigger's key is FamiliarPad's. Each press, release, wait and mark is in the recorder (`press` lines).
- **FamiliarPad.** The mark lives on the press header (`dtmark`); every taken button's press reads it
  first. While a switch is On the eight bar buttons and both stick clicks are FamiliarPad's, so every
  press is seen. The second press's own release is never a tap (a missed release once turned the
  next tap into a Double Tap in the tests).
- **File.** While a FamiliarPad screen has the pad (Quick Bind), the trigger buttons hear nothing: the
  window reads the pad itself on each look for the tap and the hold (`UI.DoubleTapWatch`).
- **Unseen.** With LT / RT bound to FamiliarPad's buttons: the game's own trigger sets, and LT as Shift
  (`GamePadEmulateShift`), still work. `/fpad check` has a Double Tap line and two steps.
- **Known limit.** Only FamiliarPad's own buttons end the wait for the second press. A press of a button
  the game keeps (View, Start when the Main Menu ring is off, the paddles, the shoulders with the
  game's own targeting) between a tap and the second press isn't seen: tap {lt}, that button, then
  {lt} inside the wait still opens the Double Tap set. The shoulders with FamiliarPad's own targeting
  (the default) and Start with the Main Menu ring are FamiliarPad's and do end it (`test_doubletap.lua`).
  FamiliarPad takes no more buttons for this (overseer, 11 Dec).

## Healer D-pad (Core/Healer.lua)

- **CF.** Controller Forever's "Heal Focus" (`ControllerForever_HealFocus.lua`, 3.9.68): the D-pad
  picks on a secure header, so it works in a fight. A pick runs `/cleartarget [help]` (an enemy target
  stays), or `/target <unit>` with Target Who You Pick. A state driver
  `[@target,help,nodead] friend; none` says when a living friend is targeted; a friend targeted after
  the pick wins over it again. A helpful spell goes to the friendly target, else the pick, else you.
  Helpful: never a form spell (`GetShapeshiftFormInfo`'s spells, Prowl, Stealth, Shadowform), a list
  of heal names, else `C_Spell.IsSpellHelpful`. Party frames: `PartyFrame.MemberFrame1..4`,
  `CompactPartyFrameMember1..5`, `PartyMemberFrame1..4`, the unit in `.displayedUnit`, `.unit` or
  the `unit` attribute. CF wrote on the game's own bar buttons once and backed out (taint, its 9 Nov
  note).
- **File.** In restricted code (`restrictedenvironment.lua`, fdid 7276832): `UnitExists`,
  `UnitIsDead`, `UnitPlayerOrPetInParty`, `PlayerCanAssist`, `PlayerInGroup()` ("party", "raid" or
  nil) and `SecureCmdOptionParse` can be called; the press reads them on each press.
- **FamiliarPad.** Never written on the game's buttons: the D-pad, and each button with a heal on any set
  (marked `<set>-help` out of a fight), are FamiliarPad's own while it is on, and those buttons carry the
  unit (`unit` attribute on the press). Off, nothing is taken. Bound as a special action (Healer
  {dpad}) the same buttons are taken while Off too, so the action can switch it on in a fight. Alone
  and in a raid every press is as Off. Picks: Up / Down next and previous member (empty places
  skipped), Left you, Right your focus if it is in the party.
- **FamiliarPad.** Targeting a second friend straight after a first doesn't change the driver's state, so
  it doesn't end a pick; the pick lets the friendly target go (`/cleartarget [help]`), so a friend
  targeted after a pick is always a change.
- **Known behaviour.** A dead friend targeted is "none" to the driver (`nodead`), so a resurrection
  goes to the pick (or you), not to the dead target. Picking the dead member with the D-pad works: a
  dead pick stays picked (overseer, 11 Dec).
- **Unseen.** All of it: the unit on FamiliarPad's buttons, `/cleartarget [help]` keeping an enemy, the
  driver, picking in a fight, the green edge on the game's party frames (and which of the three
  names Forever uses), the name over the D-pad. `/fpad check` has a Healer line and two steps.

## Walk Group Frames (Core/GroupWalk.lua)

- **File (1.60.1.71346).** The game's L1 walk is all its own Lua: holding L1 shows the friendly
  targeting bar (`blizzard_gamepadactionbars/targetactionbars/friendlytargetingactionbar.lua`
  8419625), whose `RefreshGroupTargeting` in a group, unless `GamepadUsePartyTargeting` is on in a
  party, sets its D-pad to `SmartNavigation.NavigateLeft/Up/Right/Down` and calls
  `RaidTargetingFreeSelection:SetActive(true)` (`raidtargetdpad.lua` 6856500), which starts
  `GroupTargeting` (`grouptargeting.lua` 6856505) on `CompactRaidFrameContainer` in a raid, else
  `CompactPartyFrame`: the pointer with grid navigation and wrapping, starting on the target's
  frame, else the top-left one; each step `Click()`s the frame (targets its unit), or only
  highlights it with `GamepadRaidTargetingHoverMode`. The bar's hide stops it. With
  `GamepadUsePartyTargeting` in a party, the D-pad is party1 up, party2 right, party3 down,
  party4 left. Opening any game window (`FrameControlsManager`, 7375357) stops it too.
- **Why FamiliarPad walks on its own.** Starting `GroupTargeting` or `SmartNavigation` from add-on code
  would taint the pointer every game window uses. So the walk is FamiliarPad's: the press header
  holds the steps, the D-pad's press picks the next unit and runs `/target <unit>`, as Healer
  {dpad} moves its pick. A snippet can't ask where a frame is, nor `UnitIsUnit`
  (`restrictedenvironment.lua` 7276832: UnitExists, UnitIsDead, UnitIsGhost,
  UnitPlayerOrPetInParty/Raid, PlayerCanAttack/Assist, PlayerInGroup, GetGamePadState), so the
  steps are worked out of a fight from the shown frames' `unit`, centre and size, and the walk
  starts where it last stopped rather than on the target's frame. Secure frames don't move in a
  fight, so the steps hold through one; a member who leaves in a fight is skipped
  (`UnitExists`). The member frames carry `frame.unit` (`CompactUnitFrame_SetUnit`;
  `compactpartyframe.lua` 7557034 `RefreshMembers`: player then party1-4, or raid1-5 in a raid).
- **CF.** Controller Forever has no group walk of its own; it makes the game's L1 prompt clear
  (`inputLegend:SetAlpha(0)` and an `OnShow` hook, on roster changes and a second later;
  Skins.lua), never hides or rewires it. FamiliarPad does the same while it holds L1.
- **Unseen in game:** the walk itself, in a fight, and the prompt cleared.

## Values the game keeps secret in a fight

- **Seen.** In a fight `UnitCastingInfo("target")` and `UnitChannelInfo("target")` return
  `notInterruptible` as a secret boolean: testing it (`if x`, `not x`) is an error. Pass it on
  untested (`region:SetAlphaFromBoolean(value, ifTrue, ifFalse)`), and check with
  `issecretvalue(value)` first.
- **File.** Cooldown numbers, counts and range can be secret; they may go straight into
  `SetCooldown`. `isActive` on a cooldown is never secret.

## Functions that are missing or different

- No global `PickupSpell` / `PickupItem` (use `C_Spell`, `C_Item`); no `GetActiveTalentGroup`
  (`C_SpecializationInfo.GetActiveSpecGroup`); no `LEARNED_SPELL_IN_TAB` event.
- `ACTIONBAR_UPDATE_USABLE` is replaced by `ACTION_USABLE_CHANGED` (a list of slot, usable, noMana).
- Nameplate settings that are bit fields: box n is Enum value n (`C_CVar.GetCVarBitfield`).
- `SECURE_ACTIONS` has `toy`.
- The spellbook: every skill line not `shouldHide`, and `C_SpellBook.IsSpellBookItemLowRank` hides
  lower ranks as the game's own book does.

## The game's controller mode

- **File.** With Gamepad on, the game turns on a set of bindings (`GamepadModeInGameCore`): the
  triggers are `GAMEPADLEFTMOD` / `GAMEPADRIGHTMOD`, the shoulders `GAMEPADLEFTTARGETMODIFIER` /
  `GAMEPADRIGHTTARGETMODIFIER`, the face buttons and D-pad `GAMEPADACTIONBUTTON1` to `8`, View
  `TOGGLEUIFOCUS`, plus `OPENRADIAL` and `TOGGLEPINGSYSTEM`.
- **File.** The bare face buttons are fixed game buttons, not bindings: A Jump, X Interact, Y
  Inspect (the target's menu), B Back (stop a cast, stop targeting, clear the target, land).
- **File.** What X does and shows comes from one ordered list (`interactActions`): pet move, loot
  the soft interact, interact with it, loot the target, interact with the target, attack the
  target, attack the mouseover, attack the soft enemy.
- **File.** Range decides only the soft interact entries: they need
  `UnitIsInInteractRange("softinteract")`, and then win over the target. The target entries ask
  no range: `UnitHasLootInteraction("target")`, then `UnitIsInteractable("target")`, then
  `UnitCanAttack("player", "target")`. A target that is none of these gives "no attack target";
  no target gives "no target". Out of range the picture is the cursor's `Unable` twin.
  (Unknown: whether a friendly player counts as interactable; the debug log's `interactable=`
  line tells.)
- **File.** In a fight with an attackable target the game turns soft interact off itself
  (`blizzard_gamepadtargeting/targetlogic.lua`, fdid 6856499, `UpdateSoftTargetInteract`:
  `SoftTargetInteract` 0 while `UnitAffectingCombat("player")` and the target can be attacked).
  So there X is always the Attack entry.
- **File.** A harmful spell sent with no target, or a dead one, makes the game target the soft
  enemy (`targetlogic.lua`, `OnAbilityUsed` on `UNIT_SPELLCAST_SENT`).
- **File.** The game re-decides X on `PLAYER_SOFT_INTERACT_CHANGED`, `PLAYER_SOFT_ENEMY_CHANGED`,
  `PLAYER_TARGET_CHANGED`, `PLAYER_EQUIPMENT_CHANGED` (a frame later) and on entering or leaving
  melee. The list is local to its file: it can be read around, not changed.
- **CF.** The macro condition `[@softinteract,exists]` sees units only, never a world object
  (ore, a chest, a mailbox). Controller Forever reads the game's pick from Lua out of a fight
  and marks its button; in a fight it can't. (FamiliarPad does the same since 9 Dec:
  `ns.GameInteractLine` in `Core/Interact.lua` reads the game's questions, and the mark is the
  attribute `padline-imark` on X. Tests only, unseen in the game.)
- **CF.** For "maybe an object" in a fight, Controller Forever's press runs the game's Interact
  first (`/click <the game's Interact button> LeftButton 1` and `LeftButton 0`, a tap) and its
  own lines after it, in one macro. The game's press uses the object if one is in reach. The
  game's Interact button's name is long (69 letters, CF's note): a macro holds 255.
  (FamiliarPad does this since 9 Dec for "in a fight, no living enemy targeted, no unit in front":
  the two clicks, then `/cast [@target,harm,nodead] <the pick>`; `ns.InteractAfterMacro`. If
  the text is over 255 the press is the game's own. Unseen in the game: that the cast line sees
  the target the game's press just made, and that the swing isn't toggled off by it.)
- **CF.** Controller Forever 3.9.68 has "Interact Out of a Fight" (`ControllerForever_LongPress.lua`, about
  line 1133): a switch per face button that makes it the game's Interact only when there is something to
  use. Units come from the macro conditions `[@softinteract,exists,dead]` (a corpse) and
  `[@softinteract,exists,noharm]` (a friendly NPC). A world object is invisible to them, so out of a
  fight Lua marks the button when the soft interact pick's GUID starts `GameObject-` (on
  `PLAYER_SOFT_INTERACT_CHANGED`), and clears the mark at `PLAYER_REGEN_DISABLED`. A living enemy
  targeted always keeps the button's own action. Its "Interact in a Fight" was built and removed the
  same day: the game holds `SoftTargetInteract` at 0 in a fight with an enemy targeted
  (`targetlogic.lua`, fdid 6856499) and a write of 1 doesn't stick. CF draws no prompt of its own.
  (FamiliarPad's Interact Prompt, 12 Dec, does it this way: `ns.PromptCondition`, `ns.PromptMark` in
  `Core/Interact.lua`, the attribute `padline-pmark` on the button. Tests only, unseen in the game.)
- **File.** `C_Spell.IsSpellHarmful(spell)` and `C_Item.IsHarmfulItem(item)` are in Forever's function
  list (Ketho's `forever` branch, as `tests/widget_api.lua` has it). The Interact Prompt asks them
  whether a button's own action may follow the game's Interact tap in a fight.
- **Unseen.** Whether `UnitName("softinteract")` names a world object (ore, a mailbox) for an add-on,
  and whether `UnitIsGameObject("softinteract")` and `UnitIsInInteractRange("softinteract")` answer in
  a fight. `/fpad check` writes an Interact Prompt line with all three.
- **Seen.** For an NPC with its own cursor (vendor, innkeeper, trainer's book) the game draws X's
  picture with `SetUnitCursorTexture(texture, unit)`. (Unseen: FamiliarPad drawing it the same way.)
- **File.** L1 held shows the friendly targeting bar, R1 the hostile one, both the Shortcuts bar
  (swapped by `GamepadSwapTargetModifiers`). Friendly: A self, X pet, B the target's target, Y
  next marker, D-pad party 1 to 4 (up, right, down, left) or raid navigation. Hostile: A last
  enemy, X Shoot / Auto Shot, B the target's target, Y previous marker. Shortcuts: A focus, X
  sheathe, Y buffs, B bags, D-pad left and right previous and next bar, up the quest tracker,
  down chat.
- **File.** The round class button under the bar (L1 + L2 for a paladin's auras) is not a
  binding: each frame the game checks both keys are down and clicks it. It opens a pop-up from
  the game's own code; attributes can't redirect it.
- **Seen.** the author's PC has `GamePadEmulateShift=PADLTRIGGER` and `GamePadEmulateCtrl=PADLSHOULDER`
  (Forever's defaults).
- **CF.** Controller Forever takes L1 and R1 fully and puts its own actions on them (L1
  `/targetfriend`, R1 `/targetenemy`). FamiliarPad does the same since 9 Dec (`Core/Targeting.lua`,
  unseen in the game).
- **CF.** A shoulder that is the game's stand-in for Ctrl (`GamePadEmulateCtrl=PADLSHOULDER`,
  Forever's default) doesn't fire as its own key on the press: it is set to `none` while the
  shoulder is an addon's button, and put back after.
- **CF.** Switching off the game's class button: its click handler reads a `*`-prefixed or
  modifier-prefixed attribute before the plain `type` the game writes, so `*type1 = "macro"` with
  an empty `*macrotext1` (and the same for each modifier prefix) makes it do nothing. A pet
  class's slot opens its pop-up from its own OnUpdate while SHOWN, whatever its attributes, and
  the game shows it again on pet events, in a fight too: so it is hidden, and a secure wrap of
  its OnShow hides it again.
- **File.** Target markers are not protected: `SetRaidTarget("target", n)` runs from addon code
  (0 clears). Party members are `/target party1` to `party4`; the last enemy `/targetlastenemy`.
- **File.** The game's pointer skips a frame marked with `SmartNavigation_MarkFrameIgnored`.
- **Seen.** FamiliarPad needs the game's Gamepad mode on (as Controller Forever does).

- **File.** The spellbook's Bind (actionbareditframe.lua 7050698) takes the pad with a binding
  group: `GamepadMode.CreateBindingGroup`, then `BlockDpadAndFaceButtons`, `BlockKeys` and
  `AddFunctionBinding`. It is the game's own; an addon's frame takes the pad with
  `EnableGamePadButton(true)` and `EnableGamePadStick(true)` instead.
- **File.** The spellbook's Edit Action Bars (the same file; Triangle from its Bind): press a
  button with its trigger held and its action is picked up, the slot shown empty; press
  another and it is placed, and what was there comes into hand; Cancel puts what is in hand
  into the slot first picked. Its strings: `FRAME_ACTION_UNBIND` "Unbind", `FRAME_ACTION_CANCEL`
  "Cancel", `GAMEPAD_EDIT_FRAME_EDIT_ACTION_BARS_INFO_FRAME_PICKUP_INSTRUCTION` "Press the
  button combination you want to change."; an empty slot only gets "Selected slot did not
  contain an action to move". Bind (a spell in hand from the spellbook) replaces what is on the
  slot. It reaches only the game's action slots (the four trigger sets): not the shoulder
  sets, the buttons off the bar, special actions, rings, Out of Combat or Hold. FamiliarPad's Quick
  Bind keeps those presses and adds the rest.
- **File (blizzard_playerspellsframe.lua 5408600, `SetUpSpellBookGamepad`).** The spellbook's
  footer (`PlayerSpellsFrame.spellsFrameFooter`): {left} Bind = `BindToGamepadActionBar` ->
  `GamepadActionBarEditFrame:BindSpellBookItem`, only on a learned, this-spec, non-passive spell
  (`IsCurrentButtonBindable`) or an outfit; {top} Edit Action Bar = a closure over the edit frame's
  `EnterEditMode` made at setup. The selected spell is
  `SmartNavigation:GetCurrentButton():GetParent().spellBookItemInfo`. The footer binds itself again
  (`AddBindingSet`) on each move of its pointer.
- **File (containerframe.lua 5613773, `SetupGamepad`).** A bag item's Bind to Action Bar is an entry
  of More Actions ({top}), for an item with a Use. That menu is tagged `MORE_CONTEXT_ACTIONS`
  (promptedbinding.lua 7419446), and `Menu.ModifyMenu(tag, fn)` (menu.lua 5911606) lets an add-on
  add to it; the game's own entries can't be taken out.
- **File (actionbindingutil.lua 7050708).** Page-unit slots 5 to 8 (the top bar's right face
  buttons) are reserved, never bindable: the game's Bind on a bare face button lands on slot 0.
- **File (actionbareditframe.lua 7050698).** In Bind and Edit Action Bar the edit frame takes the
  pad itself (`OnGamePadButtonDown` = `AttemptBindDown`, keys = what `GAMEPADACTIONBUTTON1-8` are
  bound to); the press still reaches the bindings, so a FamiliarPad button under it cast too
  (the author's 4:32 PM log, 11 Dec: a spell cast right after `BindSpellBookItem`).
- **FamiliarPad (UI/GameBind.lua).** While the spellbook shows, out of a fight, {left} on a spell the
  game would bind and {top} are bound to `FamiliarPadSpellbookKeys`, put on top again after every
  `AddBindingSet` / `RemoveSet`, and open Quick Bind (with that spell in hand / empty), as
  Controller Forever's bank keys own one key only while it means something. Off with Spellbook
  Opens Quick Bind, in a fight, on the talents, or once the spellbook closes. More Actions on a bag
  item gets Quick Bind. While `GamepadActionBarEditFrame` shows, `ns.ApplyBinds` takes no button.
  Unseen in the game.
- **File.** ConsolePort (Artistic 2.0, facts only) lists every binding under headers that open
  and close, each row its picture, name and button or Not Bound (ConsolePort_Config,
  Model/Loadout.lua, View/Settings/DataProvider.lua); spells are picked per slot elsewhere.
  FamiliarPad's Keybindings › All Actions is one place for both (until 12 Dec the Binds list).
- **CF.** Controller Forever has no binding mode on the game screen (its Quick Binds is a menu
  tab of fixed actions). Its Edit Layout takes the sticks with a full-screen frame and
  `EnableGamePadStick`. FamiliarPad's Quick Bind (`UI/QuickBind.lua`) takes the pad that way.

- **File.** Holding a shoulder natively starts the game's targeting by direction
  (`blizzard_gamepadtargeting/targetlogic.lua`): `GamepadTargetLogic:BeginTargeting(filter)` sets
  `C_GamepadTargeting.SetFilter(filter)` (`Enum.GamepadTargetingFilters.Friendly` / `Hostile`) and
  `C_GamepadTargeting.Enable()`; the ring at the character's feet and the picking with the stick
  are the game's engine. While the shoulder is held the right stick zooms the camera instead
  of turning it, R3 flips the camera and L3 centres it (`GamepadHUDModifierBindings`). Letting
  go calls `C_GamepadTargeting.Disable()`, which says whether a target was picked; if not, and
  nothing else was pressed, the game targets the nearest one. FamiliarPad's own L1 / R1 take the
  shoulders, so none of this runs. Both shoulders held is the HUD binding group: the right
  stick's axis calls `CameraZoomIn` / `CameraZoomOut(cameraZoomSpeed × how far × elapsed)`, L3 is
  `CenterCamera`, R3 `FlipCameraYaw(180)`, turned back when the modifier is let go (`targetlogic.lua`,
  build 1.60.1.71309). **CF.** Its shoulders zoom with LB + RB held through `CameraZoomIn` from
  addon code, in a fight too; `CenterCamera` and `FlipCameraYaw` are callable by addons.
  FamiliarPad does the same from `Core/Zoom.lua`, reading L3 / R3 from the pad's state rather than
  taking them: a FamiliarPad button on L3 has no crossbar slot to fall back on, so the game's own L3
  would be lost. (Unseen in the game: which way the stick zooms; whether `Disable()` on a tap
  can itself pick a target.) **CF.** Its Target Swinger calls `BeginTargeting` /
  `EndTargeting` on the game's `GamepadTargetLogic` itself, only once the right stick is pushed
  with the button held, sets `wasModifierUsed` first so the game doesn't try its own
  nearest-target (blocked when an addon asked), and marks the hold as used so the release is
  not a tap.
- **File.** The Start menu's wheel (`GamepadRadial`, `gamepadradial.lua`) has three pages of
  eight entries, each a name in `segmentOptions` or a handler table, in `mainMenuPages`; the
  right page has five empty places. The lists are made inside the game's own code and
  nothing offers a way to add to them: an addon's entry written in is addon-touched (tainted)
  data the wheel reads each time it fills. Controller Forever adds nothing there, and watches
  `segmentOptions` for taint.
- **File.** The wheel's names and pictures, for FamiliarPad's own Main Menu (`Core/MainMenu.lua`):
  `RADIAL_LABEL_*` (Bags, Professions, Character, Talents, Quest & Maps, Chat, Game Menu,
  Spellbook; Group Finder, Legacy, Shop, Communities, Social, View Buffs, Minimap Settings,
  Collections; Clock, Calendar, PvP; `RADIAL_LABEL_TARGET_EMOTES` Emotes,
  `RADIAL_LABEL_TOGGLE_SIT` Sit / Stand), its title `FRAME_LABEL_MAIN_MENU` (Main Menu), and
  pictures `gamepad-radial-icon-<name>` (PvP: `Crosshair_PVP_128`); the banner
  `gamepad-radial-menu-toptext`, the D-pad strip `gamepad-radial-menu-bottomtext`, the page
  dots `gamepad-radialgamemenu-cursorbg-neutral` / `-inactive`. Its sounds (soundkitconstants):
  open 370991, close 371001, highlight 370996, page 370999, Emotes 371000. While it is open
  L1 / R1 change page (round), D-pad Up is Emotes, Down is Sit / Stand, Circle goes back.
  Its Minimap Settings has no way in from an addon but the wheel itself (below).
- **Seen (11 Dec, typed in chat).** View Buffs from an addon: a click of the game's own LB + RB
  Shortcuts bar button for it, `/click GamepadMainActionBarFramePageUnitShortcutsActionBarActionButton6
  LeftButton 1` (the author: "This works"). The same code as the wheel's View Buffs runs from the game's
  own handler (`shortcutsactionbar.lua` SetUpFaceTop: BuffFrame, else DebuffFrame,
  `SetGamepadFocus`); Controller Forever's View Buffs is this click (`ControllerForever_RuleBar.lua`
  3919). Its handler acts only on the down (`targetactionbars/shared.lua` SetButtonHandler: `if down
  or upAndDown`), so a bare `/click` of it (an up) does nothing. The game disables the button when
  BuffFrame has no aura, but refreshes that only while the Shortcuts bar shows. Same bar: button 2
  is View Objectives, 4 is Chat (the chat box's `SetGamepadFocus`). Unseen: from FamiliarPad's ring.
- **CF.** Sticks reach frames each frame as the real sticks that moved (Left, Right, Gyro), then
  what the game does with each (Movement, Camera, Look), in that order; a frame that takes sticks
  (`EnableGamePadStick`) gets both sticks, and keeps what it gets unless it lets input through
  (`SetPropagateKeyboardInput`, settable only out of a fight). The camera speed settings don't go
  to 0 here. So, as Controller Forever's wheels do (`ControllerForever_Wheel.lua` camHold, proved
  in its game 11 Nov), a watcher frame that lets everything through and a catcher that keeps
  everything, shown just before the events to hold: `Core/StickHold.lua`.
- **Seen (11 Dec, the author's 7:58 AM log).** A window that takes the pad's keys as it opens (FamiliarPad's
  window coming back after Quick Bind) gets the release of a trigger held through it: the game's
  crossbar modifier (`GamepadMode.IsRightModifierDown`) stays down until the next press of that
  trigger. The pad's own state (`C_GamePad.GetDeviceMappedState`) is right: the bar asks it too.
- **File.** The L1 prompt under party frames is `RaidTargetingFreeSelection`'s footer
  (Blizzard_GamepadTargeting, RaidTargeting): a hint with no action, shown in a group when in a raid
  or with Edit Mode's raid-style party frames, while no game window is open. Holding L1 shows the
  game's friendly targeting bar (friendlytargetingactionbar.lua); with raid-style frames, in a raid
  or with `GamepadUsePartyTargeting` off it starts `GroupTargeting`: the game's pointer on the frames,
  the D-pad walks them (grid, wrapping) and each step `Click()`s the frame (targets it), or only
  highlights with `GamepadRaidTargetingHoverMode`. Otherwise the D-pad is party1 to 4. With
  FamiliarPad's own targeting on L1 the bar never shows, so the hint points at nothing. CF sets the
  footer's `inputLegend` alpha to 0 (Skins.lua), never hides or rewires it.
- **Seen (11 Dec, the author's 8:02 AM log on 300384e).** Keeping only the Camera event does not stop the
  camera: every ring close logged 502 Camera events kept, and still the camera turned while he
  stood still. While he walked (Left arrived first, so the catcher was up before Right) it held,
  and L1 + R1 zoom too. So the real Right stick event turns the camera by itself: the catch keeps
  Right with Camera (and Left with Movement). Keeping Right did not stop the stick's direction
  keys (Cast On: Stick Release): an Auras ring opened while walking got its keys and cast. The
  catch now reads the pad at each frame's end to know what comes first next frame.
- **Seen (11 Dec, 8:29 AM CT, 8329a2c).** With the real Right stick kept too, the camera stays still
  while a ring is open, standing still; the log says "kept: right 64, camera 64 · direction keys 5":
  keeping Right doesn't stop the Stick Release keys. (L1 + R1 zoom standing still: not yet confirmed.)
- **File (11 Dec, 1.60.1.71346).** `C_Texture.GetAtlasInfo` and `SetAtlas` take the atlas ELEMENT's name
  (UiTextureAtlasElement, any case), not a member's CommittedName: "gamepad-uiframemetal-focus-2x" is a
  member of element "gamepad-uiframemetal-focus" and the author's check found no picture by the first. The
  Switch D-pad left is "gamepad-switch-128x-dpad-left-default" (no "-normal"). Check a new atlas name
  against the element table: `https://wago.tools/db2/UiTextureAtlasElement/csv?build=<build>`.
- **File (71346).** Forever has no social button: no SocialsMicroButton, FriendsMicroButton or
  QuickJoinToastButton (Blizzard_QuickJoin loads in mainline only). The game's wheel calls
  `ToggleFriendsFrame`; the game's `/friends` (slashcommands.lua) runs `ToggleFriendsPanel`, so the
  Main Menu's Social is that slash in its secure macro.
- **Seen (11 Dec, the author's log).** A ring's secure frame logged `IsGamePadStickEnabled` true with
  Cast On: Stick Release, though `EnableGamePadStick(false)` ran, then `SetScript("OnGamePadStick")`
  after it; and walking stopped while rings were open. FamiliarPad's ring frames now set no stick
  script and take no stick.
- **File.** How the game's own wheel picks (`GamepadRadialMixin:ProcessInput`): the slice changes
  only while the stick is more than half out (length squared over 0.25); it is chosen when the
  stick comes back under 0.2 (squared 0.04), so the spring-back between can't change it. No face
  button chooses; R3 cancels (the stick must come back to the middle before it picks again).
  FamiliarPad's rings: out of a fight the slice lit is the pick (the screen writes it to the ring's
  frame); in a fight the stick is read at each direction key, on the way back only while half out;
  a slice holds until 5 degrees past its edge (the author hit neighbours, 11 Dec). The game sends no
  direction key while the stick moves inside one quarter.
- **File.** The game's Game Menu button (`MainMenuMicroButton`) acts only with the mouse pointer
  over it (`MainMenuMicroButtonMixin:OnClick`: `if self:IsMouseOver()`), so a `/click` of it does
  nothing (the author, 11 Dec, from the Main Menu ring). The other micro buttons have no such check.
  Controller Forever binds the key straight to the game's `TOGGLEGAMEMENU`, and its wheel gives A
  that command for a few seconds after Game Menu is picked (`ControllerForever_Wheel.lua` armKey).
- **File (71346), one press.** The ring's pick is a stick release, and no key binding can carry it:
  `TOGGLEGAMEMENU` (bindings_camelot.xml) has no `runOnUp`, so a key bound to it acts on the down only.
  The game's own wheel opens it from its own code (`gamepadradial.lua` 250, `GameMenuFrame_Show`); its
  segments are Frames, not Buttons, so nothing can `/click` them. No other game button opens the Game
  Menu: in all of 71346's gamepad and game menu Lua only `gamemenuframe.lua` and `gamepadradial.lua` call
  it. The game's Back (`mainactionbarframe.lua` 461, `BackFunction`) stops a cast, a spell waiting for its
  target, clears the target, or lands a taxi; never the Game Menu. `MainMenuMicroButton` is no secure
  button (`mainmenubarmicrobuttons.xml` 344) and its only check is the pointer. So FamiliarPad's pick is
  `/fpad gamemenu place` (the button's place under `GetCursorPosition`, alpha 0, its anchors kept and
  put back on the next frame), `/click MainMenuMicroButton` (the game's own code: `CloseMenus`,
  `CloseAllWindows`, `ShowUIPanel`), `/fpad gamemenu after` (not open: Cross armed as before, out of
  a fight). Each macro line runs on its own, so the click is not run by FamiliarPad's code. **Seen**
  working in the author's game (11 Dec 3:04 PM CT: "works perfectly", main d48f847).
- **Seen (11 Dec 2:37 PM CT log).** the author picked Game Menu twice and pressed Circle; the Game Menu came
  0.5 s and 1.1 s after Circle. Circle was FamiliarPad's Back (the game's Back, above): it can't open it,
  and Cross, not Circle, was armed. The recorder logs only the pad, so what opened it is not in the log.
- **File.** Minimap Settings: `MinimapCluster.Tracking.Button:OpenMenu()` (gamepadradial.lua 786),
  a DropdownButton with no global name, in a hidden frame; its menu opens on a mouse press down
  only (`dropdownbutton.lua` OnMouseDown_Intrinsic), which `/click` never sends. Controller Forever
  has no controller way to it either.
- **File.** The wheel's pictures are not square (AtlasInfo, forever branch): Game Menu 82 by 128,
  Quest & Maps 70 by 128, Chat 128 by 112. Drawn in a square they look squeezed (the author, 11 Dec):
  `UI.FitAtlas` keeps each one's shape.
- **File.** `spellbook-item-iconframe` is 138 by 131 with an 80 by 80 hole at 41, 18 (measured from
  the game's file); `UI.IconFrame` covers the hole and one pixel under its bevel.
- **Seen (11 Dec, in-game layout check at 3440x1440, UI scale 0.64).** "Main Menu" in
  GameFontNormalLarge measures 113 by 20; the mock's guess is 72 by 16. Place things against a
  text's ends, not at fixed offsets beside it.
- **CF.** The game's own Start wheel opens from an addon by a click of the game's own button
  for the Start binding, `InputFunctionBindingButton_PADFORWARD` (`ControllerForever_RuleBar.lua`
  ~5230: `CLICK InputFunctionBindingButton_PADFORWARD:LeftButton`). FamiliarPad's View Buffs and
  Minimap Settings send it a down and an up from a macro (`/click ... LeftButton 1`, then `0`);
  without that button they are greyed. (Unseen in the game: that the wheel opens this way
  while FamiliarPad holds Start.)
- **Not yet seen.** An add-on's `HookScript("OnAttributeChanged")` on a secure frame runs when
  a snippet sets one of its attributes, in a fight too (ConsolePort and the game's own secure
  headers rely on it): the Main Menu redraws its page this way when L1 / R1 change it.
- **File.** The game's Inspect (the bare top face button) opens the target's menu on release,
  when there is a target (`TargetFrame_OpenMenu`).
- **File.** The Interact button's picture: the unit's own cursor picture
  (`SetUnitCursorTexture(icon, unit)`), and when the unit has none, `Interface\Cursor\Interact`
  (the cog), or `UnableInteract` out of reach (`UnitIsInInteractRange`).
- **File.** Edit Mode's unsaved changes box: `HUD_EDIT_MODE_UNSAVED_CHANGES_EXIT_DIALOG_TITLE`
  ("If you exit now you will lose any unsaved changes.|nHow would you like to proceed?"),
  `HUD_EDIT_MODE_SAVE_AND_EXIT` (Save and Exit), `HUD_EDIT_MODE_EXIT` (Exit), `CANCEL`.
- **File.** An item's tooltip shows Currently Equipped beside it when `alwaysCompareItems` is
  on or the compare key is held (Shift; with Gamepad on, the left trigger stands in for
  Shift), unless `GameTooltip_SuppressAutomaticCompareItem(tooltip)` was called; only another
  item tooltip clears the compare tooltips (`TooltipDataRules.FinalizeItemTooltip`).
- **CF.** A frame with `EnableGamePadStick` takes both sticks; the camera speed settings
  (`GamePadCameraYawSpeed`, `GamePadCameraPitchSpeed`) refuse 0 on some set-ups (least 0.1).
- **Seen.** The pad's mapped state has eight stick entries; 1/5, 2/6/8 and 3/7 move together.

## The bar's look

- **File.** Pressed look while held, not timed. Icons are masked round or square with the slot's
  own atlas; no range tint on the icon (the range text turns red); unusable is grey 0.4, no mana
  0.5, 0.5, 1. Full list in the comments of `UI/BarSlot.lua`.
- **Seen.** The bar's back frame is always hidden in Forever; shown, it draws a dark box.

- `Interface\CharacterFrame\TempPortraitAlphaMask` (UI.Round) is a circle with a soft margin of
  its own: a texture masked by it shows a few per cent smaller than its size. Sized to meet the ring's
  rim exactly, it left a ring of the world showing between the fill and the rim (the author's Main Menu
  screenshot, 11 Dec, `ingame-11dec/mainmenu-gap-slices-rim.png`). So the wheel's fill is FamiliarPad's
  own disc (`Media/Ring/Disc.tga`), drawn out to the middle of the rim. Fine for icons, where a soft
  edge is wanted; never for a fill that must meet other art.
- A wheel fill at 0.96 still let a bright nameplate's text show through on a bright sea (same
  screenshot): the Main Menu's fill is solid (1).

## The spellbook's item and the Settings list (UI/ActionItem.lua, UI.ActionColumn)

- **File.** The game's spellbook item (`blizzard_spellbookitem.xml` fdid 5408623, 1.60.1.71346): 220 by 60;
  its button 40 at the left, the picture 36; the gold frame `spellbook-item-iconframe` at the button's
  TOPLEFT -11, 1 and BOTTOMRIGHT 1, -7 (`blizzard_spellbookitem.lua` 5408635); the name at x 50 with the
  sub-line under it, the two centred together (its TextContainer); the backplate `spellbook-item-backplate`
  (256 by 64, file 5506565) at alpha 0.33 on CENTER 5, -5. `blizzard_spellbookframe.xml` (5484850) sets them
  3 a row, 15 apart across and 10 down.
- **File.** The game's Settings category list (`blizzard_settingspanel.xml` 5612678): CategoryList 199 wide;
  `blizzard_categorylist.xml` (5612422): head 30, entries 20; `blizzard_categorylist.lua` (5614145):
  `Options_CategoryHeader_1` (199 by 144, file 1318750: its bar in the top rows, side lines below) behind the
  head, `Options_List_Active` on the selected entry, `Options_List_Hover` on the pointed one. A part of an
  atlas is cut from its place in the file (`C_Texture.GetAtlasInfo`): `SetTexCoord` after `SetAtlas` counts
  from the whole file. (Unseen in the game: FamiliarPad's column in this art.)

## Forms, stances and the game's override bars

- **File.** The game's class button is the forms flyout for a druid (flyout 262, left class slot,
  {lt} + {lb}) and the stances flyout for a warrior (269, right class slot, {rt} + {rb})
  (`classspellflyout.lua`, file 8484043). FamiliarPad switches both slots off with its own
  targeting, so its Forms and Stances ring takes their place (`Core/Targeting.lua` CLASS_RING).
- **File.** In a form or stance (`C_ActionBar.HasBonusActionBar`) the game's stance bar shows 8
  slots from `C_GamepadUI.GetFirstGamepadActionBarStorageSlotIndexForActiveStance` in place of the
  bar picked by the CVar `GamepadStanceBarOverride` (`stancebar.lua`, file 7050700); the pet's
  possess bar by `GamepadPossessBarOverride` (`possessbar.lua`, 7050713). The game's Options list
  both (`blizzard_settingsdefinitions_shared/gamepad.lua`, 6225885) with values 1 to 12: None or
  Special Page, then Page 1 Left, Right, Bottom, Page 2 Top, Left, Right, Bottom, Page 3 Top,
  Left, Right, Bottom Bar. Words: GlobalStrings (wago db2) GAMEPAD_STANCE_BAR_OVERRIDE "Stance Bar
  Override", GAMEPAD_POSSESS_BAR_OVERRIDE "Possess Bar Override", GAMEPAD_BAR_PAGE1_LEFT "Page 1
  Left Bar", and so on.
- **Unseen.** Which side the warrior's stances sit on in the game, and what FamiliarPad's bar and
  presses do after Next Action Bar (pages 2, 3): `/fpad check`'s Forms line and step 22.

## The Interact Prompt's badge (UI/InteractPrompt.lua)

- **File.** The game's own Interact button draws what the thing is with
  `SetUnitCursorTexture(texture, unit, nil, nil, false)` for the unit its list picked, and falls
  back to `Interface\Cursor\Interact` (the cog), or `UnableInteract` out of reach, when that
  returns false (`mainactionbarframe.lua`, `UpdateInteractIcons`). FamiliarPad's slot and the
  prompt's badge share one helper for it, `UI.Slot.DrawCursor`. A corpse with loot gets
  `Interface\Cursor\LootAll`.
- **Unseen.** That the game draws onto the plate's texture, and which picture an object (a
  mailbox, ore) gets. The recorder's prompt line and `/fpad check` say "badge game" or "badge cog".

## The game's cast bars (Live Preview's test cast)

- **File.** `castingbarframe.xml` (file 5612742): `CastingBarFrameBaseTemplate` (your bar) and
  `SmallCastingBarFrameTemplate` (the Target Frame's) draw from the atlases `ui-castingbar-textbox`,
  `ui-castingbar-background`, `ui-castingbar-filling-standard`, `ui-castingbar-frame` and
  `ui-castingbar-pip` (the spark). `castingbarframe.lua` (file 7197130) swaps the fill to
  `-channel`, `-uninterruptable` or `-interrupted`.
- The game draws its bars only on a real cast and runs their frames itself, so Live Preview draws
  a sample of FamiliarPad's with the same atlases over them (`UI/CastBar.lua`, `Sample`); nothing is
  cast on the game's frames. The target's sample sits on `TargetFrameSpellBar`, else under the
  Target Frame.
- **Unseen.** That the five atlases resolve in 1.60.1 (`/fpad check` lists them under Game pictures).

- The game's cast bar fades by two alpha animations on the bar itself (castingbarframetemplates.xml 7938754 l.5-15):
  FadeOutAnim (1 to 0 after 0.2 s) after a finished cast, only from an alpha above 0 (castingbarframe.lua 7197130 l.765),
  and HoldFadeOutAnim (1 for 1.0 s, then 1 to 0), which PlayInterruptAnims plays on every interrupted or failed cast
  whatever the alpha (l.541-571, l.719-723). An alpha animation sets the frame's alpha each frame while it plays, so
  SetAlpha(0) can't hold it (the author, 12 Dec: the game's bar showed on an interrupt). Its only other alpha writes are
  ApplyAlpha(1.0) at a cast start (l.430), in its Edit Mode (l.304) and at a test cast (l.1360). FamiliarPad keeps it
  see-through by its ApplyAlpha post-hook and by setting those two animations' Alpha steps to fade 0 to 0 while it
  should be see-through (UI/CastBar.lua MuteFades; the game's own numbers back when it shows). Unseen in game.

## Sizes on a real screen

Seen 10 Dec on the author's 3440x1440 screen at UI scale 0.64 (UIParent about 2867 x 1200, about 1.2
pixels a unit), from his layout report and screenshots. The tests' mock is set from these.
- **Seen.** A line with a button picture in it is as tall as the picture (the author's screenshot of
  Targeting › Healer {dpad}, 11 Dec): the page's line under the title began with a picture drawn
  half as tall again as its letters, grew past the page's top, and the first group's heading sat
  on it. A page's title and that line now draw pictures at their letters' size, and
  `tests/test_window.lua` holds every page's line `UI.PAGE_GAP` clear of the rows.
- **Seen.** One space after an inline picture (`|A...|a alone`) left the word touching the picture;
  `UI.Text` puts two after a picture that a word follows.
- **Seen.** A button picture asked for at 22 (`|A|` markup 34 with its pad) measures 34.8 x 34.
  Anchor what follows a picture to the picture itself, 8 clear, never to a fixed x (the rail's
  first tab at x 52 was 3.2 from L1).
- **Seen.** The {r3} picture at 24 with the game's arrow above it is about 40 tall: a box holding
  pictures sizes from GetStringHeight, never a fixed height (the Live Preview card's second line
  hung off its 86).
- **Seen.** Text measures about half its height a letter at 14 and 16 ("Reset To Default" at 14:
  about 113 units; "Friendly Player Nameplates" at 16: about 206), as the mock assumes.
- **Seen.** Wrapped text breaks at whole words only, and lines past `SetMaxLines` are cut:
  "Healthstones and Soulstones: empty" needed four lines in a ring middle 97 wide that allowed
  three, and was cut. (The mock now wraps by words and counts max lines.)
- **Seen, cause not known.** Colours in the author's screenshots are lighter than set: the focus outline
  set #f0b44c reads #ffff62, its fill #232a33 reads #38414d, the On switch #7fd17f reads #bbffd0.
  Whether the whole screen is lifted (HDR or the game's gamma) or FamiliarPad's textures are, is to
  be told apart with the game's own yellow beside FamiliarPad's swatches: `/fpad check` shows them
  above its text (black, grey 808080, white, then FamiliarPad's own), so one screenshot tells. Change
  no colour until then.

## Target Tooltip (UI/TargetTooltip.lua)

- Gamepad mode turns the game's own soft-target tooltip off for enemies and friends: blizzard_gamepad/core.lua
  (1.60.1.71346) sets the temp CVars `SoftTargetTooltipEnemy` and `SoftTargetTooltipFriend` to 0. The tooltip
  on the enemy under the crosshair is the mouse-over tooltip: GameTooltip at its default anchor.
- No Lua file of 71346 names `SoftTargetTooltipDurationMs`. Show For's "As the Game's Soft Target" shows only
  where `GetCVar` returns a time for it; otherwise the default is 5 s. `/fpad check` prints all four
  SoftTargetTooltip* values. Not yet seen in the game.
- Controller Forever (ControllerForever_TargetTooltip.lua, read for facts) uses its own GameTooltipTemplate
  frame, never GameTooltip, shown on PLAYER_TARGET_CHANGED at the default anchor or above GameTooltip. Its
  health bar is hidden and its watch steps do nothing: in a fight the unit's health is a secret number.
- GameTooltipTemplate finds its lines by the tooltip's name, so the frame is named (FamiliarPadTargetTooltip).
- SetOwner empties a tooltip, and GameTooltip_SetDefaultAnchor calls SetOwner: moving it means filling it again.

## The Escape order ({menu} Goes Back First, Core/MainMenu.lua)

- **File.** The TOGGLEGAMEMENU binding is `ToggleGameMenu()` (blizzard_framexml bindings_standard.xml
  and bindings_camelot.xml); defaultforeverbindings.wtf binds ESCAPE to it. `ToggleGameMenu` runs every
  registered handler through `securecallfunction`, by priority (Dialog 1 to World 11), within one
  priority in the order registered, and opens the Game Menu only if none returned true
  (blizzard_gamemenuesc.lua, fdid 8124362). An unknown priority fails an assert.
- **File.** The game's handlers in 1.60.1.71346 (by fdid; found in 8124300-8124520):
  Menu: the menu manager and the old drop-downs (8124350). Casting: `SpellStopCasting() or
  SpellStopTargeting()` (8124350). FrameworkPre: with the pad, if `CanAutoSetGamePadCursorControl(true)` and
  no modifier key, `ClearTarget()`; if there was no target, the controller cursor is turned on; either way
  the press is taken (8124350). Framework: the Game Menu's own, and UIParent shown again if hidden.
  AddOn: splash, shop, model preview (8124423, 8124427). AddOnPost: `CloseAllWindows` (7110224).
  World: `ClearTarget()` unless spectating or charmed (8124344), and the controller cursor turned off
  (8124350, `CanAutoSetGamePadCursorControl(false)`).
- So Escape does clear the target in Forever: at FrameworkPre (pad, cursor auto) or at World.
- `CanAutoSetGamePadCursorControl` and `SetGamePadCursorControl` are C functions; no documentation file of
  71346 (gamepad, gamepadui, input, cursor) names them, so what the first checks is not known (a CVar such
  as `GamePadCursorAutoEnable`, the cursor's state, or both). The game menu (7110243) and `ShowUIPanel` /
  `CloseAllWindows` (7110224) call it the same way: on when something opens, off when it closes.
- **Seen.** Never register a handler in the game's Escape order. FamiliarPad registered one (AddOnPost2,
  at PLAYER_LOGIN, whatever the setting). In the author's game (11 Dec 12:15 PM CT, project files
  `project files ingame-11dec, saved 12:16 PM`) the log has `taint FORBIDDEN SpellStopCasting()
  (FamiliarPad)`, `FORBIDDEN SpellStopTargeting() (FamiliarPad)` and `FORBIDDEN UNKNOWN() (FamiliarPad)` again and
  again (104.432 s on, and 3.416, 3.713, 5.830, 25.691 s after a reload): the handler list is an add-on's
  write, so `ToggleGameMenu` ran the game's own steps (Casting, the target clear) tainted, and they
  were blocked. With a friendly NPC targeted, Start opened the Game Menu instead of clearing the
  target. Keyboard Escape went through the same list, so it was hit too, the setting Off included.
  Removed; `tests/verify.py` fails on any `RegisterGameMenuEscHandler` in FamiliarPad's code.
- **Seen.** FamiliarPad's handler pressed Start's secure button with `button:Click()` from that tainted
  call: `RestrictedInfrastructure.lua:593: Invalid access of managed environments table` (stack:
  `SecureHandlers.lua:72`, `Click`, `Core/MainMenu.lua:317`, `securecallfunction`,
  `Blizzard_GameMenuEsc.lua:101`, `ToggleGameMenu`). A tainted caller can't run a button's secure
  snippet.
- So {menu} Goes Back First (the author, 12:19 PM: back out, then FamiliarPad's Main Menu, in and out of fights)
  is built without that order: out of a fight, while the game's own lists say something is open
  (`GetUIPanel` for each panel place, a shown `UISpecialFrames` entry, a pop-up, a menu,
  `SpellIsTargeting()`, `GameMenuFrame`), FamiliarPad's override binds Start to TOGGLEGAMEMENU, so the game's
  Escape closes it in its own order; it follows by post-hooks (`hooksecurefunc` on `ShowUIPanel`,
  `HideUIPanel`, `ToggleGameMenu`, `CloseSpecialWindows`, `StaticPopup_Show/Hide`), the spell-cast event
  and a quarter-second check out of a fight. Otherwise, and always from `PLAYER_REGEN_DISABLED`, Start is
  FamiliarPad's own secure button: its snippet reads `SecureCmdOptionParse("[@target,exists] back")` (the same
  call Interact's pick and the button rules make) and with a target runs the game's own Back as Circle
  does, the `/click` of the game's top-bar button at index 7 (`ns.GameButton("", "right")`), down on the
  press and up on the release; without one it opens the Main Menu. **Seen** working in the author's game
  (11 Dec 12:50 PM CT: "Start build is good", ccb6e0e).
- **File.** The game's own Start (`GamepadMode.OpenRadial`, holdbindings.lua 6904397) only stops a
  cinematic or toggles the wheel; it closes nothing first.

## The game's controls stack takes the pad keys back

- **File (inputbindingmanager.lua 6236301, inputbuttonbinding.lua 6236300, 1.60.1).** A game
  window, Edit Mode, the map or a pop-up puts its own set of keys on top of the game's core set
  (`GamepadSharedUtility.InputBindingManager:AddBindingSet`, each key a priority
  `SetOverrideBindingClick` on UIParent). When the set goes, `RemoveSet` (and `ClearBindings`)
  binds its keys again from the core set: newest of all, so it wins over FamiliarPad's priority
  binds, and the game's empty bar button takes the press (`CLICK :LeftButton` in the log).
- **Seen (the author's 3:20 PM log, 11 Dec).** After Edit Mode closed, and earlier after the map,
  every face button and the D-pad went to `CLICK :LeftButton` until a reload; Start and the
  shoulders, which no game set had taken, stayed FamiliarPad's. The same nameless clicks are in the
  9, 10 and 11 Dec logs.
- **Controller Forever (ControllerForever_Binds.lua).** Post-hooks on `AddBindingSet`,
  `RemoveSet` and `ClearBindings`; once the stack changed, its binds go back on top, but never
  over a key a game set still holds.
- **FamiliarPad (Core/Press.lua `ns.WatchGameStack`).** Post-hooks on `RemoveSet` and
  `ClearBindings`; the frame after, if only the core set is up, `ns.ApplyBinds` sets every
  FamiliarPad bind again (log: "the game's own controls let go"). In a fight it waits for the end.
  Seen working in the author's 10:45 PM log (11 Dec): FamiliarPad's binds back 12 to 14 ms after each
  set went (216.761 after the bag, 437.115, 443.121).
- **File (bindingsetfactory.lua 7320237).** `CLICK :LeftButton` on a face button is a game
  *blocker*, not the game's Interact: `BindingGroupMixin:BlockKeys` is `AddButtonBinding(key, "")`.
  Three game sets block Square: `FrameControlsManagerFallthroughCatcherBindings` (a window has
  the pad: a `ShowUIPanel` window, or an add-on's window listed with `FrameShown`,
  framecontrolsmanager.lua 7375357), `GamepadHudModeGeneralBindings` (HUD Mode, 8126914) and
  the bar's `bindingModeModified` / `editModeModified` (actionbareditframe.lua 7050698). The
  game's Interact is its bar's `topBar.Right.ActionButton1`, pressed through the core set.
- **File (mainactionbarframe.lua 7050703).** The bar runs `UpdateInteractIcons` from its
  core-binding listener (`UpdateActionBarFocusedState`), so the log's "game drew its Interact"
  also marks each moment a game set went on or off.
- **The gate's way out (12 Dec, the author ~1:15 AM: in a party, Options on the game's party frames,
  Leave Party, and FamiliarPad's buttons never came back; not in a saved log).** The one gate
  (`ns.GameStackBusy`, 6063d29) waited while any set was up. A set the game leaves up after its
  window went (no `RemoveSet`) kept it shut for good. Now a set counts as busy only while a window
  of the game's is shown (`GamepadMode.FrameControlsManager.focusedFrame` or any of its
  `shownFrames`, `PopupHandler.visiblePopups`, `EditModeManagerFrame`, `GamepadActionBarEditFrame`,
  `GamepadHudMode`, `GamepadRadial`), or for 2 s after it is first seen (a window on its way). After
  that FamiliarPad takes its keys back and logs "gate: the game's set ... stuck". `/fpad fix` takes
  the keys back at once, out of a fight. SEEN (the author, 12 Dec 8:45 AM): after Leave Party by the drawer
  the buttons came back by themselves, "broke for a second". That second was the 2 s ceiling and the
  2 s look. Now (same day): a set whose window was seen shown and is gone 0.2 s is left behind and
  taken back then ("gate: ... its window gone"); the 2 s grace is only for a set no window was ever
  seen with; the gate looks every 0.1 s while it waits. Unproven: which set the drawer leaves up.
- **Open (11 Dec 10:45 PM log).** 0.3 to 0.9 s after FamiliarPad's window closed, a set blocking
  Square came on for 3 to 6 s, with no game window logged. The recorder now names every set going
  on and off and the window the game gives the pad to ("the game's controls: set on ..."), so the
  next log says which.

## The game's own L3 and R3 (Auto Run, ping)

- **Seen.** the author's game: L3 auto runs and R3 pings (a tap pings, a hold opens the ping wheel), with
  no add-on. His recorder (his saved file, 11 Dec) reads `PADLSTICK now: (nothing) · game's
  own: (nothing)`: these keys are bound by the game's controller binding context, which
  `GetBindingAction` doesn't show. So FamiliarPad lists them from what is known (`ns.GAME_FACE.l3`,
  `.r3`), as it lists A's Jump.
- **File.** `TOGGLEPINGSYSTEM` is a plain binding in context `GamepadModeInGameCore`
  (blizzard_gamepad/bindings.xml, fdid 6188183, lines 10-12): `GamepadMode.TogglePingSystem(keystate
  == "down")` (holdbindings.lua 6904397, lines 297-310). The keyboard's ping key is
  `TOGGLEPINGLISTENER`, `runOnUp`, `C_Ping.TogglePingListener(keystate == "down")` (blizzard_pingui
  bindings.xml 7937887, lines 3-5); the wheel comes up after `PingRadialKeyDownDuration` held, and
  a release before that is the contextual ping (blizzard_pingui.lua 5279556, lines 154-198). The
  ping frames are the game's secure ones (`C_PingSecure`): no add-on code can start a ping.
- **File.** `InputFunctionBindingButton_<KEY>` exists only for a key a binding set gives a function
  (inputfunctionbinding.lua 7333321, lines 10-25 and 45-50). No set gives one for ping or auto run:
  the stick clicks' only function bindings are Center Camera / Flip Camera under the HUD modifier
  (6856499, lines 216-217) and the radial wheel's Cancel (gamepadradial.lua 8131543, line 503). So no
  game button can be clicked down and up for them.
- **FamiliarPad.** Both need the key itself, press and release: a button holding Auto Run
  (`TOGGLEAUTORUN`) or Ping (`TOGGLEPINGLISTENER`) has its key bound straight to that command
  (`ns.StraightKey`, Core/Press.lua), but only where nothing else needs the key: no Hold, no Button
  rules, no Out of Combat action of another kind, and nothing on any other set of that button, of
  FamiliarPad's or in a crossbar slot (a key bound straight does the same with a trigger held). So the
  stick clicks and the paddles, never a face button or the D-pad. Elsewhere Ping is one press of
  `/ping` (no wheel) and Auto Run runs `/fpad autorun`, which says why. **CF** binds the ping key
  straight too (`ControllerForever_RuleBar.lua`, "Ping Wheel"), and found `TOGGLEPINGSYSTEM` from an
  add-on took A (11-10); FamiliarPad leaves the game's own R3 alone instead.
- **Seen (the author, 12 Dec, v1 checklist row 1).** A tap of his Ping pinged, a hold opened no wheel. His
  Ping is on RB + R3 (his 9:00 AM saved file, `key PADRSTICK ... [RB] Ping`), a set of a button with
  other actions, so it was the `/ping` fallback: no wheel by design, and nothing said so.
- **CF** (3.9.68, `ControllerForever_RuleBar.lua`, "Ping Wheel" and its hold notes ~11057-11100): on a
  hold page the ping key is bound to `TOGGLEPINGLISTENER` while the page's shoulder is held, from its
  secure code; the wheel comes up 0.15 s into a hold; the key's release ends the ping
  (`PingListenerFrame:TogglePingListener(false)`), and a release landing on a key bound again while held
  goes to the new binding (CF relies on it to keep the wheel open after the key is let go).
- **File.** A snippet's frame handle can `SetBinding(priority, key, command)` and `ClearBinding(key)`
  (restrictedframes.lua, fdid 7276835, lines 537-569: override bindings owned by that frame).
- **FamiliarPad (12 Dec).** Ping on LB's or RB's set, with no Hold or rules there: that shoulder's own
  press binds the key to `TOGGLEPINGLISTENER` (owner: the shoulder's button) when no trigger and not the
  other shoulder is held, and its release clears it (`ns.ShoulderPing`, PRESS `padline-pingkey`). The
  recorder logs `ping: ...` at each re-bind and `/fpad check` has a Ping line that says which way each
  one went, "no wheel" where it is the `/ping` fallback.
- **Unseen.** That the wheel opens on a hold of the straight key with the pad and the stick picks; that
  letting go of RB before R3 leaves the wheel up (CF's notes say the release then lands on FamiliarPad's
  button, so the game's listener stays on, as CF's hold button does); that `TOGGLEAUTORUN` bound to a
  paddle runs.

## View on a PlayStation pad, and the back buttons

- **File.** The game's own button prompts draw `gamepad-ps-touchpad-*` for `GAMEPAD_MENU_LEFT` on a
  PlayStation pad (inputicontexture.lua, fdid 7009739 at 1.60.1.71346, lines 402-406), and
  `GAMEPAD_MENU_LEFT = "PADBACK"` (gamepadconstants.lua 7320238, line 35). The prompt set has only
  three middle keys: `PADBACK` (the touchpad), `PADFORWARD` (Options, `gamepad-ps-menu-*`) and
  `CENTERBUTTON` (the PS button). So on a DualShock or DualSense FamiliarPad's {view} is the touchpad,
  as the game says it: its name is Touchpad (it said Create until 12 Dec).
- **File.** The back buttons are `PADPADDLE1` to `PADPADDLE4` (FamiliarPad's p1 to p4). The game has no
  prompt picture for them in any set (inputicontexture.lua lists none). FamiliarPad shows them on a
  Deck or Steam Controller, and on any pad once the game's pad state (`C_GamePad.GetDeviceMappedState`,
  read ten times a second) has had one down: `ns.NotePaddles`, kept for the account.
- **Unseen.** That a DualSense's Create button reaches the game at all (it isn't in the prompt set),
  and that an Elite's paddles come in as `PADPADDLE1`-`4`.

## Targeting reach and the crosshair's swing timer

- WoW Forever 1.60.1 has no `targetNearestDistance` (the author's /fpad check, 11 Dec 4:49 PM: "missing (default nil)"). None of
  its 45 Options definition files (`blizzard_settingsdefinitions_*`, 71346) has a targeting range; Controller Forever sets none
  either. `TargetNearestEnemy` takes no range. So the reach of a tap on {lb} / {rb} is the game's own and can't be set.
  /fpad check lists which hidden reach settings exist (SoftTarget*Range and others), unproven in game.
- The crosshair's swing timer (`gamepadreticle.xml` 6429359, l.8-90): 26x26 on the dot. Parts, all on one 78x78 canvas in
  `gamepadpressandhold.blp` (8525024): `loadBar-BG` (dark track), `loadBar-glw-BG` (soft glow, Alpha 0 to 1 over the swing),
  `loadBar` (radial fill), `spinnerTip` (bright head at the top with its tail anticlockwise, Rotation -360 over the swing: one
  clockwise turn riding the fill's front edge). While it shows, the game fades the dot out (`gamepadreticle.lua` 6429360 l.39-45).
  FamiliarPad's hold ring copies the look with its own frames (texture SetRotation per frame, alpha by progress), never the game's.
- The crosshair itself (`gamepadreticle.xml` 6429359 l.3-4, 94-95; `gamepadreticle.lua` 6429360, 1.60.1.71346): `GamepadReticle`
  (32x32, strata LOW, shown by `InitForGamepad`, placed by `Recenter` at `GetCursorCenterPosition` and again on
  `DISPLAY_SIZE_CHANGED`), its child frame `Icons` (all points) and the dot `Icons.StandardIcon`
  (`TempPortraitAlphaMask`, 4x4, ARTWORK). The game only ever shows or hides `Icons` (`OnUpdate`: hidden while the mouse
  pointer shows) and fades `Icons` (`UIFrameFadeOut` / `FadeIn` 0.1 s round the swing timer); it never sets the dot's own
  alpha. So FamiliarPad's crosshair looks (UI/Crosshair.lua) are a frame of its own made a child of `Icons`, and the dot is
  faded by its own alpha, never hidden: the game's code moves, hides and fades the mark with the dot. **Unseen** in game.
- The cast ring on the crosshair (UI/CastRing.lua) reads the player's cast as the cast bar does (`CastBar.Read`:
  `UnitCastingInfo` / `UnitChannelInfo`, 8th / 7th value = can't be interrupted) and fades with the crosshair by looking
  at `GamepadReticle.Icons:IsShown()` each frame it draws; `GamepadReticle.SwingTimer:IsShown()` says the game's swing ring
  plays inside it. **Unseen**: whether Forever gives the player's own can't-be-interrupted flag (a secret value in a fight
  is read as interruptible), and which way a reversed cooldown's swipe turns (the hold timer's, too).
- FamiliarPad's own cast bar (UI/CastBar.lua, 12 Dec) is drawn in the game's cast bar atlases (atlas tables, file 4505194,
  1.60.1.71346): `ui-castingbar-background`, `-filling-standard` / `-filling-channel` / `-uninterruptable` / `-interrupted`,
  `-full-standard` / `-full-channel`, `-full-glow-standard` / `-full-glow-channel`, `-frame`, `-pip`, `-shield`. The fill is cut,
  not squashed: its texture is the atlas's file with `SetTexCoord` taken from `C_Texture.GetAtlasInfo` (left to left + share of
  the width), as the game's StatusBar cuts it; without that info the whole atlas is stretched. **Unseen** in game: the cut,
  the pip's height (1.5 x the bar) and the shield's place on the picture.
- The game sets its own cast bars' alpha back to 1 at every cast start (`castingbarframe.lua` 7197130,
  `CastingBarMixin:ApplyAlpha(1.0)` l.430; also in Edit Mode l.304), so one `SetAlpha(0)` doesn't last (the author, 12 Dec: both
  bars showed). FamiliarPad post-hooks `ApplyAlpha` on `PlayerCastingBarFrame` and the target's spell bar and puts 0 back
  (not while `isInEditMode`). Its fade-out plays only from an alpha above 0 (l.765). **Unseen** in game.

## The game's menus (More Actions) and spellbook flyouts

- An add-on that adds an entry to the bag's More Actions menu (`Menu.ModifyMenu("MORE_CONTEXT_ACTIONS", ...)`,
  menu.lua 5911606) taints that menu: when it closes, the game's own code calls `SetPreferredGamepadInteractTarget()`
  blocked, blamed on the add-on. Proof: the author's log 12 Dec 12:59 AM CT (project files
  ingame-11dec/FamiliarPad-saved-0059am.lua, 279.02 menu open, 282.04 and 291.11 FORBIDDEN); FamiliarPad
  was never blamed before 78efa21 added the entry. verify.py fails on any write into the game's menus.
- The bag's footer (containerframe.lua 5613773, `ContainerFrameCombinedBagsMixin:SetupGamepad`) uses every face
  button on an item: Cross pick up, Square use / equip / open / read / sell, Triangle More Actions, Circle back.
  No key is free to take as FamiliarPad takes the spellbook's Square, so FamiliarPad never adds to that menu;
  its own Item Menu (UI/BagMenu.lua) takes Triangle instead, as BagPad Forever 1.5.4 does (MIT, read for facts).
- The bag item menu (BagPad's way, the author 12 Dec 1:05 AM): while the game's bag has the pad and the pointer is on an
  item cell (`buttonContext == "ButtonContext_ContainerFrameItemButton"`), a pad key bound by override to a
  FamiliarPad secure button wins over the game's footer binding (newest binding on top; re-done after every
  AddBindingSet/RemoveSet). The game's own window is never shown, hidden or marked. Its rows use only calls an
  add-on may make out of a fight: `C_Container.SplitContainerItem(bag, slot, n)` (the split lands on the cursor),
  `C_Item.ConfirmDeleteItem(guid)` with `C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(...))` (the game's
  own Delete dialog asks), Feed Pet as a secure spell button (spell 6991, `target-bag` / `target-slot`), Inspect
  in FamiliarPad's own model (`DressUpModel:TryOn(link)`), never the game's Dressing Room. Unproven until seen in
  the game: the key-on-top while the footer shows Triangle; Feed Pet by secure attributes on Forever.
- Where the bag's cells sit (containerframe.lua 5613773): `ContainerFrameMixin:UpdateItemLayout` (l.1080) lays out
  the shown cells of every bag not folded on the bag bar, and the bag pictures (`GamepadBagBar:GetBagButton(bag)`,
  each in front of its bag's slots), with `AnchorUtil.GridLayout`: 10 columns, from the bottom right, on
  `MoneyFrame`'s top right (`GetInitialItemAnchor`). The pointer's grid is rebuilt from where the buttons are in
  `UpdateSearchBox` (`SmartNavigation:RefreshButtonGroups`), which `Update` calls right after `UpdateFilterIcon`.
  BagPad Forever 1.5.4 (MIT) places the cells again in post-hooks of `UpdateItemLayout` and `UpdateFilterIcon`, so
  the rebuilt grid matches, and the author saw its grouped bag keep L2 / R2 and the pointer working (11 Dec). FamiliarPad's
  Group Items (main 2ee0bcc and adb051a; taken out the same day, 12 Dec: the author wanted tabs by kind, and an
  order by kind is what the game's Clean Up Bags gives already) dealt the game's own anchors out again in another
  order. Its first try in the game (9:54 AM) arranged nothing: 72 cells and bag pictures were found but not all of
  them carried the grid's anchor. So not every picture `GamepadBagBar:GetBagButton` gives is in the bag's grid;
  whoever moves cells next takes only the things on the anchor most cells have. Still unseen in the game: cells
  dealt out to other places with the pointer working, and whether cells are protected in a fight.
- Item Tabs (TAKEN OUT 12 Dec 2:26 PM on the author's call, until there is a reliable way; the code is in the
  history, UI/BagTabs.lua at 063e2d0; board BagTabs archived). What it was and what it taught: a tab showed one kind by leaving every other cell and the bag
  pictures with no anchor, and dealing its own cells onto the game's places from the top left. No anchor is the
  game's own state for the slots of a bag folded on the bag bar (`UpdateItemLayout` lays out only the others), and
  BagPad Forever 1.5.4 (UI/Layout.lua) leaves a hidden keyring's slots that way: "a shown button without a position
  isn't drawn", and it says the pointer skips them. Its tabs' frame is on UIParent, as BagPad's header buttons
  are (Input/HeaderNav.lua: the game builds the pointer's grid from the bag frame's children). {lb} / {rb} are taken
  the way {top} is for the item menu (UI/GameBind.lua); BagPad takes the same two in the bag with its own catcher
  (Input/Shoulders.lua). Controller Forever has no tabs: its own bag window has sections, jumped with LB / RB.
  Seen 12 Dec 1:29 PM (the author's screenshot): the tabs draw on the bag's top edge in the game, in the folder
  tab art, with {lb} / {rb} at the ends and Gear lit, so a step works. Not yet reported: the pointer on a tab.
  SEEN 12 Dec 2:00 PM (the author, and his log): on a tab the pointer walks onto cells that are gone and vanishes.
  Every step logged "the game did not draw its bag again": `C_NewItems.RemoveNewItem` on a slot that isn't new
  sends no `BAG_NEW_ITEMS_UPDATED`. Why it breaks (smartnavigation.lua 6188143): the bag uses the pointer's grid
  (`UpdateGrid` l.1332: columns of the buttons valid at that moment, `IsButtonValid` = visible with a valid rect);
  a move is an index into that grid (`GetButtonInDirectionGrid` l.1399), so the grid of the All layout still names
  cells a tab moved or left with no anchor. The grid is built only by `RefreshButtonGroups` (l.1773), called from
  the bag's own `UpdateSearchBox` (in `Update`) and one frame after its `OnShow`; every such method is behind
  `EnsureIsSecure` or `SecureHelper:WrapFunction`, so add-on code can neither call it nor select a button. The
  bag's `Update` runs on `BAG_UPDATE` (a frame later), `BAG_NEW_ITEMS_UPDATED`, `QUEST_ACCEPTED`,
  `UNIT_QUEST_LOG_CHANGED` for the player, and from `OpenBag` / `OpenAllBags` with force. So tabs that move cells
  need one of those events from a harmless call. PROBED in the game (the author's log, 12 Dec 2:16 PM, bag open):
  `C_Container.SetItemSearch("")`, `SetInsertItemsLeftToRight` and `SetSortBagsRightToLeft` with the value they
  had, `SetBagSlotFlag` with the same value and flipped and put back, `C_NewItems.ClearAll()`: each ran, none sent
  a bag event, the bag's Update ran 0 times. So no clean way is known, and a part of the bag that MOVES or takes
  away cells while it is open cannot keep the game's pointer. An add-on cannot put the pointer on a tab's first
  item either: only the game's own code selects a button.
  Why BagPad Forever can move things and tabs could not (the author asked, 12 Dec 2:18 PM; BagPad 1.5.4
  Core/NativeBags.lua, UI/Layout.lua): BagPad places cells only in post-hooks of the game's own passes
  (`UpdateItemLayout`, `UpdateFrameSize`, `UpdateFilterIcon`, which `Update` runs just before `UpdateSearchBox`
  builds the pointer's grid), so the grid is always built from BagPad's places. Its arrangement never changes on a
  press while the bag is open: columns, spacing and groups are settings, and its own note says that after a
  settings change "the navigation grid is out of date until its next refresh (any bag update, or reopening the
  bags)". Its {lb} / {rb} (Input/Shoulders.lua) turn its detail panel, they move no cell. A tab is a change on a
  press, between two of the game's passes, and nothing an add-on may call starts a pass. Left untried: a tab step
  that waits for the next real bag update, or tabs chosen only before the bag opens.
- A bag item's tooltip (containerframe.lua 5613773): while the pointer or mouse is on a cell its `OnUpdate` runs each
  frame `GameTooltip:SetOwner(self, "ANCHOR_NONE")`, then the global
  `ContainerFrameItemButton_CalculateItemTooltipAnchors(self, GameTooltip)` (l.1624: the tooltip's bottom corner on
  the cell's top corner, left or right by the half of the screen the cell is in), then `SetBagItem` and
  `GameTooltip_ShowCompareItem`. So the tooltip covers the bag's rows above and beside the cell. FamiliarPad post-hooks
  that global (called by name, so the hook runs) and anchors GameTooltip to the bag's foot, outside it. BagPad
  Forever fades GameTooltip for its own detail panel; Controller Forever's bag is its own window. Unseen in the game:
  where the comparison tooltips land once the main one is beside the bag.
- A bag item's cooldown is drawn by the game's own cell (`ContainerFrameItemButtonMixin:UpdateCooldown`,
  containerframe.lua 5613773 l.1990: `C_Container.GetContainerItemCooldown(bag, slot)` into
  `CooldownFrame_Set(self.Cooldown, start, duration, enable)`, on every bag update and `BAG_UPDATE_COOLDOWN`).
  FamiliarPad's look draws nothing over `cell.Cooldown` and never writes to it. The author, 12 Dec 8:45 AM: his Kodo
  Kombobulator (spell 18153) answered "Item is not ready yet" on every press with no swipe on its cell. Cause
  unproven: the 8:47 AM log holds only refused presses, no use before them. `/fpad check`'s Bag cooldowns line and
  the recorder's "bag cooldown:" line (on that red text, for the item under the pointer) say what the game's
  call gives and whether the cell's Cooldown shows; the next log decides whether the game gives no cooldown for
  that item (then its own bag shows none either) or gives one that isn't drawn.
- The character panel (camelot paperdollframe.lua 7300285, `PaperDollFrameMixin:CreateGamepadPromptedBindings`): on a
  worn item's slot (`buttonContext == "ButtonContext_PaperDollItemSlotButton"`, its `GetID()` the inventory slot)
  Cross is Select (the equipment flyout; Repair, Apply), Square is the character view, Triangle is More Actions:
  Toggle Item Compare, Bind to Gamepad Action Bar (`GamepadActionBarEditFrame:BindItem(GetInventoryItemID(...))`,
  for an item with a Use or any equippable), Share in Chat, Use. The menu is built in a local, as the bag's: nothing
  can be added. In the character view (`PaperDollFrame.CharacterViewerFooter`) Triangle is Reset View. Controller
  Forever 3.9.68 has nothing for the character panel's Bind. FamiliarPad's Item Menu takes Triangle on a worn item
  with a Use, the bag's way (the author, 12 Dec 8:34 AM). Unproven until seen in the game: that the panel's footer binds
  itself again on every pointer move as the bag's does (FamiliarPad's key is put on top on each change of the
  game's controls stack), and that `CharacterViewerFooter.isShown` is set while the character view is up.
- The game's own Bind of an item (`GamepadActionBarEditFrame:BindItem`, actionbareditframe.lua 7050698) places it
  with `AssignActionToGamepadStandardSlot` on the slot pressed. On a bare face button that is the top bar's
  reserved slot (nothing placed). Leaving it from add-on code (`ExitBindingMode`) runs `ShowUIPanel` /
  `HideUIPanel` and `FrameControlsManager:UnsuspendFrame` tainted: never call it.
- A spellbook flyout (a paladin's Blessings) is `Enum.SpellBookItemType.Flyout`, its id in `actionID`; the
  spellbook's own Bind takes it when not passive (`IsSpellButtonButtonContextBindable`, `IsPassiveFlyout`). It
  goes into an action slot as the game's Bind does it: `AssignActionToGamepadStandardSlot(slot,
  C_SpellBook.PickupSpellBookItem, slotIndex, spellBank)`. It opens only from the game's own bar button (see the
  crossbar notes): FamiliarPad's Quick Bind puts it only on a button with a crossbar slot (the D-pad, and every
  button with LT or RT held).

- A flyout's spells (spellflyout.lua 7430841 l.295, l.313, the game's own pop-up): `GetFlyoutInfo(id)` gives
  name, description, slots, known; `GetFlyoutSlotInfo(id, i)` gives spellID, override, known, name. The controller
  pop-up shows one button per spell, its highest rank (`GamepadSpellFlyoutMixin:ShowAllRanks` false,
  spellflyoutradial.lua 8474103). `GetActionInfo(slot)` gives "flyout" and the flyout's id. With Flyouts Open
  as Rings On (the author, 12 Dec), FamiliarPad takes a button whose bar slot holds a flyout and opens its own ring of
  those spells (Core/RingSources.lua); Off, the game's bar button as before. Unproven until seen in the game.

- Square at the bank and the mailbox (UI/BagMoves.lua, the author 12 Dec; facts from Controller Forever's
  `ControllerForever_BankMove.lua` and BagPad 1.5.4's `Input/BankKey.lua` / `Input/MailKey.lua`, own code):
  with the bank open, a mouse right-click on a bag item is `C_Container.UseContainerItem(bag, slot, nil,
  BankFrame:GetActiveBankType(), false)` (ContainerFrameItemButton_OnClick): the item goes to the bank, the
  server tops up stacks first. A bank slot button (the bank panel's pool) has `GetBankTabID()` and
  `GetContainerSlotID()`; `UseContainerItem(tab, slot)` sends it back to the bags. The character's bank tabs are
  bags `Enum.BagIndex.CharacterBankTab_1` (6) and on. With Send Mail open, `PickupContainerItem` then
  `ClickSendMailItemButton()` attaches to the first free slot of `ATTACHMENTS_MAX_SEND` (`HasSendMailItem(i)`).
  The bag's hint row is `gamepadFooter.inputLegend`; its prompts are `legend.promptFrames`, Square's keyed
  `...PAD3SLASH`; CF lays its own words on that prompt and makes the prompt clear by alpha (never hidden), and
  follows `RefreshWithPromptedBindings`. At a vendor Square is the game's Sell, so it stays the game's.
  Hold Triangle: the owner button hears the key's down and up (`RegisterForClicks("AnyDown", "AnyUp")`); a ring
  over the cell fills over the Hold Time and runs `C_Container.SortBags()` (the game's Clean Up Bags, sound
  `SOUNDKIT.UI_BAG_SORTING_01`, as BagPad). Only where a tap opens FamiliarPad's Item Menu: the game's More
  Actions can't be opened from add-on code, so with Item Menu Off Triangle stays the game's. Unproven until
  seen in the game: the moves, the words on the prompt, the hold.
- The bank's slots (the overseer's question, 12 Dec; bankframetemplates.lua 7552264 / .xml 7552265, camelot
  bankframe.xml 7552262 at 1.60.1.71309): Forever's bank cells are `CamelotBankItemButtonTemplate`, which inherits
  `BankItemButtonTemplate` (mixin `BankPanelItemButtonMixin`), acquired from `BankPanel.itemButtonPool`. They carry
  NO `buttonContext` (none in the template or the mixin): a bank cell is known by `GetBankTabID()` /
  `GetContainerSlotID()` (set by `Init(bankType, bankTabID, containerSlotID)`). Their own right-click is
  `C_Container.UseContainerItem(GetBankTabID(), GetContainerSlotID())`, the To Bags move. The bank's tabs are
  `C_Bank.FetchPurchasedBankTabData(bankType)[i].ID` (the panel's `GetTotalSlotsInAllTabs`). FamiliarPad's words
  show only when the move can happen (room on the other side; at the mail an item neither soulbound, `isBound`,
  nor a quest item, and a free attachment); otherwise {left} stays the game's. A move's red text from the game
  (UI_ERROR_MESSAGE within a second) goes into the diary as "bags: the game said".

## Start Attack after a spell (Core/StartAttack.lua)

- Controller Forever 3.9.68 "Attack After a Spell" (Off / Melee / Wand (Instant Spells) / Both) and "Never Attack
  After" (ControllerForever_Forms.lua ~1871-2370; facts only): the attack line goes after the cast, with
  `[harm,nodead][@softenemy,harm,nodead]`; `!Shoot` (wand) and `!Auto Shot` only after an instant, because Shoot
  during a cast cuts the cast off; spells that also help and ground spells are skipped; the soft enemy is dropped
  when the text would pass 255. Its never-list (spells that break on damage) is FamiliarPad's `ns.ATTACK_EXCLUDE`,
  re-typed by id.
- A wand is the ranged slot (18) holding an item of class 2, subclass 19 (`C_Item.GetItemInfoInstant`).
- Unproven until seen in the game: the attack line seeing the soft enemy the cast just targeted in the same press;
  `!Shoot` after an instant starting the wand (the global cooldown may hold it back; the next press tries again).
  The recorder notes "auto attack on" (PLAYER_ENTER_COMBAT) and "wand or Auto Shot on" (START_AUTOREPEAT_SPELL).

## The left stick while a FamiliarPad frame holds the pad (setup guide, Moving page)

- A frame takes the sticks only with `EnableGamePadStick(true)`; `EnableGamePadButton(true)` takes the buttons alone
  (warcraft.wiki.gg, Frame:EnableGamePadStick; unproven on Forever). The setup guide's frame turns
  on only buttons and the keyboard, so walking with {lstick} should reach the game. With `GamePadStickAxisButtons` 1
  (the author has it), each stick also arrives as presses (`PADLSTICKUP` / `DOWN` / `LEFT` / `RIGHT`); on the Moving page those
  four are passed on (`SetPropagateKeyboardInput`), and the recorder notes "setup moving: <key> to the game".
  **Unproven** in game: that the character walks while the Moving page is open.
- How the character turns when walking: `GamePadFaceMovementMaxAngle` (travel) and `GamePadFaceMovementMaxAngleCombat`
  (in a fight), in degrees from forward; 0 turns at once, 180 never turns. The game's own values are 0 and 105.
  ConsolePort's Movement cards (ConsolePort_Config/View/Guide/ControlsMain.lua, 3.3.22, facts only): Tank 0/180, Balance
  115/115, Follow 0/0. The guide's Moving page writes only these two.

## Hiding the game's chat (Hide Chat, Core/ChatHide)

From Forever Chat Toggle 0.13.1 (commit 6c93039), the author's own add-on, seen by him in play since November
(its README and code; the author, 12 Dec: "pretty flawless"). Not yet seen inside FamiliarPad.

- **The one written exception to the windows rule above** (the author, 12 Dec 1:23 AM CT; CLAUDE.md rule 11).
  Hide Chat calls `Hide()` / `Show()` on the game's chat frames, tabs, button frames, edit boxes, the dock,
  the menu, channel, voice and social buttons and the alert frame, Forever Chat Toggle's way. Chat windows
  are not `ShowUIPanel` windows; what the rule guards against is the focus manager running as the add-on's
  code, and the guards below keep it from ever running: Forever Chat Toggle hides chat only while the
  manager is not tracking it, and waits otherwise.
- **No hide while busy.** Never while a chat edit box has focus, a chat frame is in
  `GamepadMode.FrameControlsManager.shownFrames` (read with `rawget`), or `SettingsPanel` is shown; the
  hide is retried every 0.05 s. A fade-out already running pauses the same way.
- **Protected frames** are not changed in a fight; they are caught up on `PLAYER_REGEN_ENABLED`.
- **Reveal While Typing off, controller UI on:** the edit box's focus is left alone (`ClearFocus` runs
  the focus manager).
- **Read, never call.** `InputUtil.IsGamepadUIEnabled`, `SmartNavigation:GetCurrentButton` / `IsShown`,
  and the focus manager's lists by `rawget`. Any call into them from add-on code taints them.
  verify.py fails a call in `Core/ChatHide` (focus manager, other SmartNavigation methods, the binding
  stack, `ChatFrameUtil.OpenChat`, `ChatEdit_ActivateChat`, tab switches, `ShowUIPanel` / `HideUIPanel`).
- **Tab switch vs a typed /target.** The game's chat tab switch writes `SELECTED_CHAT_FRAME`, which the chat
  box reads on Enter; done from an add-on, a typed `/target` or `/cast` there is then blocked. So a toast
  click only reveals chat for a time, and never switches tab or opens the chat box.
- **Item windows from a feed row.** `SetItemRef` opens the item's windows through `ShowUIPanel`, which the
  focus manager follows: with the controller UI on, a feed row click opens nothing (hovering still shows the
  tooltip).
- **Settings rows taint the cursor.** Blizzard's Settings rows drawn from an add-on's data write the
  controller cursor's bookkeeping onto them; closing Settings with the pad then ran the focus code tainted
  and froze the game (Forever Chat Toggle 0.7.1 and 0.8.0). FamiliarPad's settings live in its own window,
  never in Blizzard's Settings.
- **The "AddOn blocked" pop-up loop.** With the controller UI on, the game's "AddOn blocked" pop-up
  re-triggers itself through the focus manager until the client freezes. Hide Chat replaces
  `GameEvent.HandleAddonActionForbidden` (a field on the game's table, not a new global) while the
  controller UI is on: one chat line and a log line instead, for every add-on. Without the controller UI the
  game's pop-up shows as usual. Not done while Forever Chat Toggle is loaded (it has its own).
- **The suspend loop.** The focus manager's chain of suspended frames (`topSuspendedFrame` ->
  `unsuspendToFrame`) can loop on itself; `UnsuspendAllFrames` then never returns and the game freezes at
  the next menu or pop-up (Forever Chat Toggle 0.7.1). Watched once a second, read-only: a loop shows chat
  for 20 s with a line asking for `/reload`.
- **Both add-ons on.** Two engines would re-hide what the other showed. With Forever Chat Toggle loaded
  (`C_AddOns.IsAddOnLoaded("ForeverChatToggle")` at FamiliarPad's login, after every add-on has loaded),
  Hide Chat makes no frame and no hook; Toggle Chat calls `ForeverChatToggle_Toggle()`.
- **Gamepad mode off.** Hide Chat keeps running (FamiliarPad's call, 12 Dec): Forever Chat Toggle works
  without a pad, and stopping it would leave chat hidden with no button to bring it back.

## Fading the game's parts (Immersion Mode, Core/Immersion.lua)

- Controller Forever 3.9.68 "Safer Fades" (ControllerForever_Skins.lua, skins.fadeMaker; facts only): an Alpha animation
  in a group owned by the add-on's own frame, SetTarget(the game's region), duration 3600 s, looping, from = to = the
  alpha. Nothing is set on the game's frame; stopping the group puts it back. FamiliarPad steps from / to over 0.3 s out
  and 0.2 s in. UNSEEN: whether a changed from / to takes effect on a playing group, and an add-on's animation on a
  protected game frame in a fight (FamiliarPad waits for the fight's end there).
- CF's "Hide / Show the UI" is the game's SetUIVisibility(not UIParent:IsShown()) (ControllerForever_Command.lua): the
  whole UI, FamiliarPad's bar too, so not used.
- The game's damage meter: Blizzard_DamageMeter (fdid 7419026), frame DamageMeter on UIParent, shown or hidden by
  itself on PLAYER_IN_COMBAT_CHANGED from its Edit Mode Visibility (Always, In Combat, In Group, Hidden).
- SEEN 12 Dec (the author's Start Immersion): UIParent's children include forbidden frames; calling GetName (or any
  method but IsForbidden) on one errors "Attempt to access forbidden object from code tainted by an AddOn". Each Apply
  errored, the error window counted as a game window, which made Apply run again: an error loop, with FORBIDDEN
  SetPreferredGamepadInteractTarget blamed on FamiliarPad meanwhile. Every frame walk checks IsForbidden first (Im.Usable).
- Other add-ons' windows are found as named children of UIParent whose global issecurevariable(name) says an add-on
  set (false, the add-on's folder name). UNSEEN in Forever: /fpad check's second Immersion line says what it answers.
- Floating Combat Text over targets = CVar floatingCombatTextCombatDamage; friendly players' names =
  UnitNameFriendlyPlayerName. Saved per character before Immersion turns them off, put back when it ends.

## Quest items (Quest Item Prompt; probe in Core/QuestItems.lua)

- Controller Forever 3.9.68 (ControllerForever_QuestItem.lua, facts only): scans the bags for usable quest items
  (C_Container.GetContainerItemQuestInfo isQuestItem / questID / isActive, item class 12, a use spell), puts the best on a
  secure type=item button, changes it only out of a fight. No target matching and no prompt.
- The game's quest tracker item button: GetQuestLogSpecialItemInfo(logIndex), IsQuestLogSpecialItemInRange(logIndex),
  UseQuestLogSpecialItem, PLAYER_INSIDE_QUEST_BLOB_STATE_CHANGED (fdid 1368716).
- C_QuestItemUse.CanUseQuestItemOnObject(itemLocation, unit, checkRange) is in the client's docs (fdid 4637181) and
  Forever's function list; no game UI file calls it. UNSEEN whether it answers: /fpad check's Quest Item lines say.
- Kodo Roundup: quest 5561, Kodo Kombobulator item 13892, used on Ancient / Aged / Dying Kodo.

## The Start wheel's Minimap Settings and View Objectives (Main Menu ring)

- The game's Start wheel entry Minimap Settings (gamepadradial.lua fdid 8131543, RADIAL_LABEL_TRACKING, atlas
  gamepad-radial-icon-minimapsettings) calls MinimapCluster.Tracking.Button:OpenMenu(). That menu is the game's own
  menu (see "The game's menus"): opening or writing into it from an add-on taints it, so FamiliarPad never opens it.
- Its contents are plain reads and writes any add-on may make (blizzard_minimap mainline minimap.lua fdid 5612558,
  minimaputil fdid 6036440, camelot minimapconstants fdid 8390661): C_Minimap.GetNumTrackingTypes, GetTrackingInfo(i)
  (a table: name, texture, active, type, subType, spellID), GetTrackingFilter(i) (filterID, spellID),
  C_Minimap.SetTracking(i, on). The menu lists a type when MinimapConstants.OPTIONAL_FILTERS[filterID] is true or it has
  a spellID (Find Herbs). The right stick zooms there (Minimap_ZoomIn/Out = Minimap:SetZoom). So the Main Menu's slice
  opens FamiliarPad's own Minimap Settings page with the same list (UI/Pages/Minimap.lua, also a row on Interface › Combat Tools). UNSEEN in game.
- The game's wheel has no entry that shows or hides the quest tracker. View Objectives is the LB + RB Shortcuts bar's
  D-pad Up (shortcutsactionbar.lua SetUpDpadTop, atlas gamepad-radial-icon-quests): button
  GamepadMainActionBarFramePageUnitShortcutsActionBarActionButton2 calls FrameControlsManager:FrameShown(
  ObjectiveTrackerFrame) while the tracker is shown, moving the controller onto it. The Main Menu presses that
  button (down, then up), as it does button 6 for View Buffs. UNSEEN in game.

## The game's experience and reputation bars (Progress Bars, UI/ProgressBars.lua)

- Blizzard_StatusTrackingBar, 1.60.1: two holders, MainStatusTrackingBarContainer and
  SecondaryStatusTrackingBarContainer, each an Edit Mode piece (Status Bar 1 and 2). Forever loads the Experience,
  Pet Experience (camelot files) and Reputation bars; honor, artifact, azerite and house bars are mainline only.
- Gamepad interface: STATUS_BAR_CONTAINER_WIDTH_GAMEPAD = 1192 / 2 = 596, STATUS_BAR_NUM_SEGMENTS_GAMEPAD = 10
  (statustrackingbarconstants.lua, camelot, fdid 7930357); placed bottom middle under the gamepad bar
  (editmodepresetlayouts.lua, fdid 7406652).
- The holders replay their own 0.5 s fade-in whenever the bar they hold changes, at login, reload and a newly
  watched reputation (statustrackingbar.xml, fdid 7295559). Controller Forever 3.9.68's XP Ring re-applies its alpha
  after each of those (its 11-10 fix). FamiliarPad holds them with Immersion's fade (Im.Hold) and plays the hold
  again 0.6 s after PLAYER_ENTERING_WORLD and after a new watched faction (Im.Reassert). UNSEEN: whether a held
  Alpha animation on FamiliarPad's frame wins over the holders' own fade-in; /fpad check's Progress Bars line gives
  the holders' alpha.
- The art: ui-hud-experiencebar-*-camelot (atlas 3773, file 7734493; -2x atlas 3774, file 7734494). A c60 set also
  exists (8141489 / 8143695). UNSEEN which set Forever draws; FamiliarPad draws the camelot one and falls back to
  flat colour (named on /fpad check) if a picture is missing.
- The watched faction is read with C_Reputation.GetWatchedFactionData (GetWatchedFactionInfo as a fallback);
  FamiliarPad never sets it. Reaction colours as the game's: 1-2 red, 3 orange, 4 yellow, 5-8 green.
- A hunter's pet: HasPetUI() (second value: a hunter pet), GetPetExperience() (current, next; next 0 at its top).
  UNSEEN: its numbers with the pet window closed.
- Full numbers while the pointer is up: SmartNavigation shown, IsGamePadCursorControlEnabled(), or CharacterFrame
  shown, read on post-hooked OnShow / OnHide (no polling). UNSEEN that SmartNavigation shows with View.

## Not yet known

- Whether `GameTooltip:SetSpellByID` is there in Forever (Choose Action's tooltip; guarded, a plain
  line shows if not), and the icons `INV_Misc_Note_01` and `INV_Jewelry_Ring_03` (its Macros and Rings tabs).
- Whether Quick Bind's full-screen frame holds the character still (left stick) and stops every
  pad button reaching the game.
- Whether L2 held makes L1 arrive as its own key (`/fpad wheeltest`).
- Whether `C_EditMode.SaveLayouts` from FamiliarPad saves cleanly.

- Why a ring stops the character (the author, 9 Dec, item 18). With Cast On: Stick Release nothing of
  FamiliarPad's takes the walking stick; no ring was opened in either log. Ring logging now says,
  at open and close, who has the sticks and how far the walking stick was pushed.
- Whether `C_GamepadTargeting.SetFilter` / `Enable` / `Disable` called by FamiliarPad itself work
  in a fight and draw the game's ring (Controller Forever reaches the same calls through the
  game's `GamepadTargetLogic`; `Core/Aim.lua` logs a refusal once), and whether the camera
  still turns with the stick while it runs (FamiliarPad rests it with the two camera speeds).

## Bags

- **File.** The game's hint row under a window (`InputPromptLegends`, `inputlegendpromptgroup.lua`
  fdid 6220154, 1.60.1.71346): a container (`legend.promptContainerFrame`) with the ground
  `gamepad-footer-slot-bg` and an edge `gamepad-footer-slot-frameneutral` (`-framefocused`,
  `-frameenabled` when focused), its prompts 10 in from the edges and 15 apart in one row
  (`LEGEND_BACKGROUND_PADDING`, `STANDARD_PROMPT_PADDING`); each prompt is a frame of the game's
  template `InputPromptOneIconWithTextTemplate` (two buttons: `...TwoIconWithText...`;
  `inputprompts.xml` fdid 6217054): the button's glyph (24), 4, the words in `GameFontNormal`;
  `SetPromptInputIconKey(n, key)` and `SetPromptText(text)` size it. Kept in `legend.promptFrames`
  by template name + keys + divider (`StandardOneIconPAD3SLASH` is Square), each with `.template`.
  A disabled prompt's words are at alpha 0.5. FamiliarPad's To Bank / To Bags / Attach draws the
  row again from these templates, in the game's order, and makes the game's container clear
  (`UI/BagMoves.lua`). (Unseen in the game: that row.)
- **File.** The game's bind window (`blizzard_gamepadactionbars/actionbareditframe.lua` fdid 7050698,
  `SetUpInfoFrameFooters`) hangs such a row from its box with `GamepadSharedUtility.CreatePromptedBindingFooter`
  (`promptedbindingfooter.lua` fdid 7419447, `ApplyInputLegendAttachment`): the legend's TOPLEFT on the
  box's BOTTOMLEFT, offset 0, 0; with `OVERFLOW_TYPE.WRAP` it is as wide as the box and wraps, rows 11
  apart. Its prompts go in `KEYS_IN_SORT_ORDER`: face bottom, face left, face top, D-pad, menu, shoulders,
  sticks, triggers, face right (Back) last. One helper draws this row for FamiliarPad (`UI/HintRow.lua`):
  the bank prompts and Quick Bind's tab under its box. (Unseen in the game: Quick Bind's tab.)
- **File.** With the game's Gamepad mode on, `ToggleAllBags` goes straight to the combined bag
  frame (`containerframe.lua`); the backpack button's click calls `ToggleBag(0)`; the vendor's
  window calls `OpenAllBags(self)` and later `CloseAllBags(self)`, which only closes bags that
  window opened. Every bag frame says `ContainerFrame.OpenBag` / `CloseBag` on `EventRegistry`
  as it shows and hides.
- **Read.** Bagnon (Wildpants `features/autoDisplay.lua`) replaces nine of the game's bag
  functions with its own and calls the original only when its frame didn't handle it.
  Controller Forever leaves the game's bags open underneath, faded, and follows the
  `EventRegistry` messages. FamiliarPad's own bag window used to close the game's bags after
  their toggle; since 12 Dec the bag is the game's own and FamiliarPad only dresses it.
- **The game's bag, dressed (UI/GameBags.lua; `containerframe.lua` 5613773 / `.xml` 5613972 and
  `smartnavigation.lua` 6188143 at 1.60.1.71346).** With the pad the bag is always
  `ContainerFrameCombinedBags` (`PortraitFrameFlatTemplate`: `NineSlice`, `Bg`, `TitleContainer`,
  the portrait, which is also the bag menu button; `CountContainer.Count` shows "(free)" with the
  pad; `MoneyFrame`). `UpdateContainerFrameAnchors` sets its scale (`GetContainerScale`) and pins
  it bottom right on every open, so a place of one's own is set after it (a post-hook, as BagPad
  1.5.4 does, MIT; read for facts). Its cells are `ContainerFrameItemButtonTemplate` (`IconBorder`
  quality, `IconQuestTexture`, `JunkIcon` only at a vendor, `NewItemTexture`, the button's
  `NormalTexture` edge); `UpdateItems` draws them on every change. The pointer
  (`SmartNavigation:SelectButton`) locks the button's highlight and runs its OnEnter, so a hooked
  OnEnter knows the pointer's cell. `FocusGamepad` / `UnfocusGamepad` show and hide the bag's own
  `gamepadFooter`: it shows while the bag has the controller. BagPad's rules kept: the game's art
  is faded with SetAlpha, never hidden; FamiliarPad's frame is made at login and takes no mouse.
  Moving or sizing the bag in a fight is refused (its cells are secure): it waits.
- **File.** The combined bag's layout (`containerframe.lua` 5613773, `ContainerFrameCombinedBagsMixin`):
  10 columns (`GetColumns`), items 37 with 5 between (`ITEM_SPACING_X` / `_Y`), width 10 items + 15;
  with the pad, rows for the bags' slots plus `NUM_CONTAINER_FRAMES` (the bag buttons), height the rows
  + 63 + the money row + 12; the grid fills `BottomRightToTopLeft` from the money frame's top right, so
  the top row is the short one. FamiliarPad's Edit Mode sample of the bag (`GameBags.Sample`) draws
  this layout on its own frame with the player's items read from `C_Container`; the game's bag is never
  opened for it. (Unseen in the game: the sample.)
- **The bag's footer is not a frame (the author's run, 11 Dec 9:28 PM).** `bag.gamepadFooter` is made by
  `GamepadSharedUtility.CreatePromptedBindingFooter` (`promptedbindingfooter.lua`, fdid 7419447):
  `CreateAndInitFromMixin(PromptedBindingFooterMixin, ...)`, a plain table. No `IsShown`, no
  scripts; its shown state is the field `isShown`, set by `ShowAndActivateBindings` /
  `HideAndDeactivateBindings`, which the bag's `FocusGamepad` / `UnfocusGamepad` call. FamiliarPad
  called `IsShown` on it: an error on every open, inside its post-hook on the bag's `Update`. The
  bag's focus is now read from post-hooks on `FocusGamepad` / `UnfocusGamepad`.
- **An error in a post-hook runs inside the game's call.** `hooksecurefunc` calls the hook from the
  game's own call, so an error there stops the game's code that called the hooked function. Every
  hook of FamiliarPad's goes through `ns.Hook` / `ns.HookScript` (Core/Log.lua), which catch the
  error, log it with its stack and show it on the next frame; verify.py fails a bare
  `hooksecurefunc`. Controller Forever wraps each of its bag hooks in `pcall` the same way
  (`ControllerForever_Skins.lua`, `skins.applyBags`).
- **The action bar's glow and focus art (the author's /fpad check, 11 Dec 9:30 PM).** The atlas tables list
  `gamepad-actionbar-glow-*-c60` and `-focus-bg-*-c60`, but the game at 1.60.1.71346 has none of the
  four. The game's own button draws `gamepad-actionbar-focus-bg-circ` / `-square` at the button's
  size and `gamepad-actionbar-fx-circglw` / `-fx-squareglw` 4 / 5 wider each side
  (`actionbarbutton.xml`, fdid 7050712): FamiliarPad uses those.
