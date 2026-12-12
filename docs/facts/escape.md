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
  Twin: verify.py's source check (RegisterGameMenuEscHandler); ForeverTwin tests/test_guard.lua "a handler put into the game's Escape order is caught".
- **Seen.** FamiliarPad's handler pressed Start's secure button with `button:Click()` from that tainted
  call: `RestrictedInfrastructure.lua:593: Invalid access of managed environments table` (stack:
  `SecureHandlers.lua:72`, `Click`, `Core/MainMenu.lua:317`, `securecallfunction`,
  `Blizzard_GameMenuEsc.lua:101`, `ToggleGameMenu`). A tainted caller can't run a button's secure
  snippet.
  Twin: as the fact above (the handler is refused, so its Click never runs).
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

## The Start wheel's Minimap Settings and View Objectives (Main Menu ring)

- The game's Start wheel entry Minimap Settings (gamepadradial.lua fdid 8131543, RADIAL_LABEL_TRACKING, atlas
  gamepad-radial-icon-minimapsettings) calls MinimapCluster.Tracking.Button:OpenMenu(). That menu is the game's own
  menu (see "The game's menus"): opening or writing into it from an add-on taints it, so FamiliarPad never opens it.
- Its contents are plain reads and writes any add-on may make (blizzard_minimap mainline minimap.lua fdid 5612558,
  minimaputil fdid 6036440, camelot minimapconstants fdid 8390661): C_Minimap.GetNumTrackingTypes, GetTrackingInfo(i)
  (a table: name, texture, active, type, subType, spellID), GetTrackingFilter(i) (filterID, spellID),
  C_Minimap.SetTracking(i, on). The menu lists a type when MinimapConstants.OPTIONAL_FILTERS[filterID] is true or it has
  a spellID (Find Herbs). While it is open the right stick zooms a step each 0.15 s (MiniMapTrackingButton
  GamepadHandleRStick: Minimap_ZoomIn/Out = Minimap:SetZoom), and its footer is Select, {rstick} Zoom, Back. Its order:
  a hunter's own (subType 1) first, townsfolk (subType 2), the rest, each by index with Track Warboards (261764) last.
- **File.** No other way in: the button has no name and no OnClick (camelot minimaptrackingbutton.xml 8539485), so no
  `/click`; no key command opens it (bindings_camelot.xml 6179899 has only MINIMAPZOOMIN / OUT, TOGGLEMINIMAP); the
  wheel's slices are plain frames. Controller Forever 3.9.69 has nothing for it. Opening it from add-on code would run
  `GamepadMode.ActivateBindingGroup` (the controls stack) with the add-on's mark. So the Main Menu's slice opens
  FamiliarPad's own menu by the minimap, the game's one to one (UI/MinimapMenu.lua, the author 12 Dec 4:44 PM CT;
  tests/test_minimapmenu.lua); the page of switches stays on Interface › Combat Tools. **Seen** working in the
  author's game (12 Dec 5:06 PM CT: "Map setting works great", main 62dc6ab).
- The game's wheel has no entry that shows or hides the quest tracker. View Objectives is the LB + RB Shortcuts bar's
  D-pad Up (shortcutsactionbar.lua SetUpDpadTop, atlas gamepad-radial-icon-quests): button
  GamepadMainActionBarFramePageUnitShortcutsActionBarActionButton2 calls FrameControlsManager:FrameShown(
  ObjectiveTrackerFrame) while the tracker is shown, moving the controller onto it. The Main Menu presses that
  button (down, then up), as it does button 6 for View Buffs. UNSEEN in game.
