## The game's controller mode (continued)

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

## The game's Input Legend

- **File (71346).** The box at the screen's top left is `GamepadPersistentInputLegend`
  (`blizzard_gamepad/ui/persistentinputlegend/gamepadpersistentinputlegend.lua` 6840487, `.xml`
  6840486): a frame on `UIParent`, strata LOW, not protected. Its lines are made once at login in the
  game's code, button by button: in the world L1 Friendly Targeting, R1 Enemy Targeting, R3 Ping, L3
  Auto-Run; with a shoulder held the game's targeting actions; with both the game's shortcut actions;
  with a game window open Focus/Unfocus Interface, L2 / R2 Previous / Next Frame. It never reads the
  binds, so the lines can't name what FamiliarPad has put on those buttons. Which list shows follows
  `GamepadMode`'s own modifier states and the key stack; all hide with the ring, the game menu or Edit
  Action Bars open.
- **File.** Its switch is the game's Options › Gamepad › Show Input Legend ("Always show the gamepad action
  list on screen"), the CVar `GamepadShowPersistentInputLegend` (gamepad settings 6225885): on at first,
  kept for the character, not secure (Ketho's CVars list, branch forever). The legend hears it through
  `CVarCallbackRegistry` and hides every group, so a `SetCVar` hides it with the game's own code and no
  frame of the game's is touched.
- **CF (3.9.75, 18 Dec).** Controller Forever doesn't touch the legend or its setting.
- **Unseen.** FamiliarPad holds the setting at 0 through the ledger the first time it is on for a
  character (`Core/InputLegend.lua`); Gamepad mode off gives the game's value back, and a tick in the
  game's Options while on is kept. Not yet seen in the game; whether the write from FamiliarPad leaves
  a blocked line is not known (the same kind of write as Immersion Mode's settings).
  Twin: tests/test_inputlegend.lua "FamiliarPad on: the game's Input Legend is held off".

## Which controller is in use (Core/Devices.lua)

- **Seen.** Under SteamOS (the author's Legion Go S, 14 Dec, first run there) the game named the pad with a
  run of letters and digits and then Steam Controller, and FamiliarPad found it as Xbox: the name was read
  only as the words "steam controller". The name is now read as letters and digits only, any case, and a
  leading id run (eight or more of 0-9 a-f) is taken off what the player sees.
  Twin: tests/test_keys.lua "a run of the pad's id then Steam Controller: the Steam Controller".
- **CF.** Controller Forever 3.9.72 (`ControllerForever_Shoulders.lua` backButtonGuide) reads the raw
  state's numbers: vendor 10462 is Valve (Steam Input hands every pad it passes on with it), product 4613
  the Steam Deck, for its back-button help only. Its picture picker (`ruleBar.detectPadStyle`) reads the
  name's words (PlayStation, Nintendo, Xbox), then the game's `labelStyle`, then the game's own face art,
  and leaves Steam to a pick by hand, since Steam Input shows pads to the game as Xbox ones.
- **File.** ConsolePort (Artistic 2.0, facts only): the player picks the controller in its guide; it marks
  one Recommended when the first pad's `GetDeviceMappedState().labelStyle` (not Generic) matches the
  controller's, and for PlayStation 5 when the name has PS5, DS5, DualSense or PlayStation 5
  (ConsolePort_Config/View/Guide/Graphics.lua; Model/Gamepad/*.lua). The Deck is a hand pick there too.
- **FamiliarPad** follows both: the name's words first (letters and digits only), then the game's label
  style; Valve + 4613 is the Deck; Valve's number alone counts for nothing (a DualSense through Steam
  carries it too).
- **Not known.** Steam Input's pad doesn't say which handheld it comes from: a Legion Go S under SteamOS
  reads as a Steam Controller. Your Controller › Legion Go S (its picture, Y1 / Y2 back buttons; Lenovo's
  names) is picked by hand there. Unseen in the game.
- **File.** The Legion Go S and the Legion Go 2 are laid out differently (Lenovo's user guides, front and
  back views: download.lenovo.com/pccbbs/pubs/legion_go_s_8arp1 and .../legion_go_8). Both have View and
  Menu as the lower of the two small buttons beside the screen. The Go S has two back buttons, Y1 and Y2.
  The Go 2 has Y1, Y2, Y3 and M3 on its back, M1 and M2 on its right edge, and Desktop and Page low on
  the left, which are not View and Menu. Not known: which of the Go 2's back buttons reach the game, and
  as which PADPADDLE; the names in `Core/Devices.lua` follow the Deck's left / right order.
