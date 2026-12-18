## The game's Gamepad mode and FamiliarPad's lifecycle

FamiliarPad is off, with no exception, while the game's Gamepad mode is off (the author, 14 Dec 9:14 AM CT:
"Everything off"): nothing of it drawn, no key bound, no game setting held, nothing ticking, the game's frames
and other add-ons' frames as they were. How it follows the mode is `Core/Lifecycle.lua` (the parts and their
doors), `Core/Layer.lua`, `Core/Ledger.lua` and `Core/KeyOwner.lua`'s sleep; the rule is in CLAUDE.md, and the order of things is in
[lifecycle-order.md](lifecycle-order.md).

- **Gamepad mode is one setting.** The checkbox at the top of Options › Gamepad is the setting
  `InputDeviceInterfaceStyle` (gamepad settings 6225885, lines 276-290). The files read do not flip it by
  themselves. File, read at 1.60.1.71309.
- **The game says when it changes:** the event `INPUT_DEVICE_INTERFACE_TRANSITION(new, old)` (inpututil.lua
  5613020, the shared part; the mainline part 8202976: `InputUtil.IsGamepadUIEnabled` is
  `C_InputInterfaceStyle.GetCurrentStyle() == Enum.InputDeviceInterfaceType.Gamepad`). FamiliarPad asks the
  same answer. File, read at 1.60.1.71309.
  Twin: tests/test_padoff_clean.lua "off: the layer is hidden"
- **The game's own pad code is a lifecycle too.** `InputUtil.RegisterGamepadSetup` with an Init and an
  Uninit for each subscriber (inpututil.lua 5613020, lines 24-170); FamiliarPad's parts follow the same
  shape (Setup, Enable, Disable). File, read at 1.60.1.71309.
- **What the game's own Gamepad mode holds.** blizzard_gamepad/core.lua 6188365: Init sets about 30 temporary
  settings (`C_CVar.SetTempCVar`: the SoftTarget and CameraFollow families) and activates the binding context
  `GamepadModeInGameCore`; Uninit removes them, deactivates it and sets Edit Mode's Modern layout. So a
  setting the game holds this way is the game's to put back: FamiliarPad's ledger never uses `SetTempCVar`
  and holds only its own (`ns.Hold`, `ns.Release`). File, read at 1.60.1.71309.

- **The game sends events before `PLAYER_LOGIN`, so FamiliarPad is off until its login look.** Its Edit Mode
  sends `EDIT_MODE_LAYOUTS_UPDATED` between `ADDON_LOADED` and `PLAYER_LOGIN` (Seen in every login's log on
  18 Dec, before the "login: the game's Gamepad mode is" line). Parts were born on, so with the mode off the
  Layouts part followed it, put a Button Layout back, and Progress Bars held the game's experience and
  reputation bars see-through; the let-go a moment later was lost (below), and the game's bars stayed at
  alpha 0. Every part but an always one is now born off, and the twin sends that event before the login.
  Twin: tests/test_padoff_prelogin.lua "the game's layouts sent before the login: no part heard them"
- **A fade let go before it draws is dropped.** Immersion's fades start on the driver's next frame; a hold
  let go in the same moment (a login's look, a quick on and off) must cancel the fade, or it runs on to 0 with
  nothing left to bring the game's frame back.
  Twin: tests/test_padoff_prelogin.lua "a hold let go before its fade drew: the frame shows"

Not known yet (Unseen; each is a line on the in-game list):

- whether Gamepad mode can change in a fight (the code allows it: Disable does at once what a fight allows
  and asks `ns.WhenSafe` for the rest);
- whether unplugging the controller flips it;
- what the game allows an add-on's login code to do when it first runs in a fight (Core/Press.lua's state
  driver; in the twin its write guard stops it). So the first Gamepad mode on after a login with it off,
  in a fight, waits for the fight's end in the owner: nothing comes on in it, one line says "In Combat"
  (the overseers' ruling, 14 Dec; read in the code, unseen in the game).
  Twin: tests/test_first_on_fight.lua "Gamepad mode on in a fight, the first since the login: FamiliarPad stays off"
- whether FamiliarPad's layer (`ns.Layer`, a plain frame over `UIParent`) is unprotected in the real game,
  as in the twin (the self-test line "FamiliarPad's layer is not protected").

Left as it is with Gamepad mode off, on purpose (each has no "before" to put back):

- the order of the game's watched quests that Zone Quests First set (it is the game's own list);
- the game's bag's place, until the game places it again (its next open);
- a game setting the player changed in the game's Options while FamiliarPad held it: at off the ledger writes
  back the value from before FamiliarPad held it.
