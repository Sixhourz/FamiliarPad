## The game's controller mode (continued)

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
