## The game's controller mode (continued)

- **Seen (11 Dec, the author's 7:58 AM log).** A window that takes the pad's keys as it opens (FamiliarPad's
  window coming back after Quick Bind) gets the release of a trigger held through it: the game's
  crossbar modifier (`GamepadMode.IsRightModifierDown`) stays down until the next press of that
  trigger. The pad's own state (`C_GamePad.GetDeviceMappedState`) is right: the bar asks it too.
  Twin: tests/test_quickbind.lua "the bar is back on Button, though the game's own R2 never came up".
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
  Twin: tests/test_stickhold.lua "the right stick alone: the camera holds".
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
  Twin: tests/test_stickhold.lua "its frame takes no stick (a frame that does takes both)".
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
