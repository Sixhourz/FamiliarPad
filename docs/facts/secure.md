## Secure buttons and snippets

- **Seen.** `SetRaidTarget` is forbidden to addon code in this game (the author's log, 9 Dec: Mark
  Next did nothing, the game logged it as blocked). **File.** The game's own secure action does
  it: a button with `type = "raidtarget"`, `unit`, `action` (`set`, `set-unmarked`, `clear`,
  `clear-all`, `toggle`) and `marker` (`securetemplates.lua`). **CF.** One such button, clicked
  from the bound button's macro (`/click <name> LeftButton 1`), with a wrapped snippet that
  lines up the marker; a snippet can't ask which marker a unit wears, so it is told out of a
  fight and counts on by itself in one.
  Twin: tests/test_targeting.lua "and it is the game's own marker action"; ForeverTwin tests/test_guard.lua "SetRaidTarget from add-on code is caught".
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
  Twin: ForeverTwin tests/test_facts_seen.lua "a snippet with the word function in a string is refused".
- **Seen.** A button bound to several keys gets ONE release: the first of those keys let go
  after their presses. The other keys' releases never arrive. So two keys that must both report
  a release need two buttons (the ring: `FamiliarPadStick1` to `4`, one per direction).
  Twin: tests/test_rings.lua "each direction on its own button" (the twin has no one-release rule yet).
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
  Twin: tests/test_crossbar.lua "a cast (the slot's event, nothing new in it) re-makes no button".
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
  Twin: tests/test_bagmenu.lua "Share in Chat: FamiliarPad's keyboard"; ForeverTwin tests/test_guard.lua "opening the game's chat box is caught".
- **Seen.** A Cross that a menu takes still clicks the secure button its binding points at:
  clear the button's `type1` in its PreClick (which runs before the click reads it) unless the
  press is meant to use the item (the bags' Inspect equipped the item, 10 Dec).
  Twin: tests/test_bagmenu.lua "on another row, Cross casts nothing".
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
  FamiliarPad off, and whether "World Map Icons Clickable" off stops GatherMate2's. Again 18 Dec
  (ingame-2026-12-18, 971 s): map closed, 9 FORBIDDEN as GatherMate2's until a reload; FamiliarPad clean.
- **Unseen.** Once the game blocks its own Back (any of `SpellStopCasting`, `SpellStopTargeting`,
  `ClearTarget`, whoever is blamed), FamiliarPad puts its own Back on Circle until a reload:
  `/stopspelltarget`, `/stopcasting`, `/cleartarget` from its secure button (`ns.OWN_BACK`).
- **Seen.** `C_GamepadTargeting` called by FamiliarPad works out of a fight (Target In Direction,
  The author 10 Dec). In a fight: not yet seen.
