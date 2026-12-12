# The minimap: what an add-on can read, and the pointer

Read before anything that names, marks or points at things on the minimap (Point at Minimap, UI/MinimapPoint.lua;
Minimap Settings, UI/MinimapMenu.lua). Research 12 Dec (board MinimapNodeNames on the mockups canvas).

## The dots can't be read

- **File / outside.** No call lists the minimap's dots (herbs, ore, townsfolk) or where they are. Since client
  1.60.1.70862 the two ways add-ons used, `Minimap:UpdateMouseoverAtPoint(x, y)` and
  `C_TooltipInfo.GetMinimapMouseover()`, give no node names (WoWUIBugs issue 894, closed 7 Nov 2026; a
  maintainer: "Blizzard told us. Minimap is off limits", the call to be removed). So FamiliarPad never reads them.
- **File.** The game names the dots only for what is under the real mouse pointer: while the pointer is over
  the minimap, `Minimap_OnUpdate` calls `GameTooltip:SetOwner(UIParent, "ANCHOR_CURSOR")` and
  `GameTooltip:SetMinimapMouseover()` every frame (blizzard_minimap mainline minimap.lua, fdid 5612558, about
  line 279; the camelot build loads that file, blizzard_minimap.toc 8286105).
- **File.** The game's controller mode has nothing for it: its Minimap Settings opens the tracking menu and
  zooms with the right stick (`MiniMapTrackingButtonMixin:SetupGamepad`, same file, about line 684), and no
  other file of blizzard_gamepad* names the minimap (searched at 1.60.1.71309).

## The real pointer

- **File.** `SetCursorPosition(x, y)` (uiUnit): "Insecure code can only call this once in response to gamepad
  input hardware events" (inputdocumentation.lua, fdid 5200988; `RequiresLimitedInput`).
  `C_LimitedInput.LimitedInputAllowed(Enum.LimitedInputType.MouseMove)` says whether it may now
  (limitedinputdocumentation.lua, fdid 7664505).
- **CF.** Controller Forever 3.9.69 (StickCursor.lua, its notes of 11 Dec): out of a fight `SetCursorPosition`
  moves the pointer once the game's camera mode is off (`SetGamePadFreeLook(false)`); in a fight the game
  refused every call (0 of 271). Its Menu.lua: the game's own stick pointer (`SetGamePadCursorControl(true)`)
  is turned straight back off by the engine, "tested eight ways".
- **CF.** Its Tracking List and Gathering Pins name things from other lists (vignettes, flight masters, GatherLite's
  spawn spots, GatherMate2's own calls, the soft interact pick's `GameObject-` GUID); its owner declined moving the
  minimap under the pointer. ConsolePort has nothing for the minimap.
- **Seen** (the author's saved file, 12 Dec 5:31 PM CT, `minimap point:` lines). A press that reaches
  FamiliarPad as an override binding's click counts as the pad press, and so does the held stick's event
  (`ns.heldStickTo`): every call "moved (game says true)", out of a fight with the camera mode off.
  `SetCursorPosition` takes the pointer's own units (`GetCursorPosition`'s: a frame's point times its effective
  scale), not UIParent's: asked 2736,1043, the pointer read back raw 2732,1043; the first build sent UIParent's
  units at UI scale 0.64 and put the pointer off the minimap ("over minimap false").
  Twin: tests/test_minimapmenu.lua "at the minimap's middle (across)".
- **Seen** (the author, 12 Dec 5:45 PM CT: "Looks like it works"; saved file 5:45 PM CT). With the pointer
  FamiliarPad placed on the minimap ("over minimap true", 2 presses and 79 stick moves, none refused), the
  game names the dot under it, as for a mouse. Twin: tests/test_minimapmenu.lua "the right stick moves the
  pointer while pointing".

## The game's art

- **File.** The camelot minimap is drawn from the c60 atlas set: `ui-hud-minimap-frame-generic-mask` exists only as
  `-c60` (atlas set 1), and the camelot minimap.lua (fdid 8539480) asks for it and `UI-HUD-Minimap-Frame`.
  Which picture the game uses for a gathering dot is not known (not in objecticonsatlasc60.blp, fdid 8199012).
