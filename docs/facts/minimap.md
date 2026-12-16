# The minimap: what an add-on can read, and the pointer

Read before anything that names, marks or points at things on the minimap, or moves what sits round it (Point at Minimap, UI/MinimapPoint.lua; Add-on Buttons, UI/AddonButtons.lua;
Minimap Settings, UI/MinimapMenu.lua). Research 12 Dec (board MinimapNodeNames on the mockups canvas).

## The dots can't be read

- **File / outside.** No call lists the minimap's dots (herbs, ore, townsfolk) or where they are. Since client
  1.60.1.70862 the two ways add-ons used, `Minimap:UpdateMouseoverAtPoint(x, y)` and
  `C_TooltipInfo.GetMinimapMouseover()`, give no node names (WoWUIBugs issue 894, closed 7 Nov 2026; a
  maintainer: "Blizzard told us. Minimap is off limits", the call to be removed). So FamiliarPad never reads them.
- **Outside (16 Dec).** Improved Forever (markgravity/ImprovedForever, MIT, commit 5a40f25 of 14 Dec) built its Minimap
  Labels on those two calls: `Minimap:SetUsingSoftCursor(true)`, then `UpdateMouseoverAtPoint` over a grid every
  6 minimap units, a little each frame, same names side by side merged into one dot (ImprovedForever_Minimap
  NodeScan.lua). Its own Minimap 0.7.1 says Forever's November update stopped it: the minimap answers nothing,
  wherever asked, so the labels are off until a test at the minimap's centre (which should name the player's own
  arrow) answers again (NodeScan.lua `N.Answers`). Both calls are still in the API documentation at 1.60.1.71427
  (`UpdateMouseoverAtPoint`: SecretArguments AllowedWhenUntainted), so their being there says nothing about
  whether they answer. Unseen by FamiliarPad: the centre test on the author's client.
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

## The world map's art, read for Peek Map (UI/PeekMap.lua)

- **File (1.60.1.71427).** A zone's map is one art layer (Elwynn Forest, UiMapArt 2153: 1002 x 668 in 256 tiles, 4 by 3,
  UiMapArtTile) from `C_Map.GetMapArtLayers` / `GetMapArtLayerTextures`; the explored parts come from
  `C_MapExplorationInfo.GetExploredMapTextures`, each cut into tiles, the last row and column a part of a power-of-two file
  (blizzard_sharedmapdataproviders MapExplorationDataProvider.lua, about line 114). Peek Map lays them out the same way and
  never touches `WorldMapFrame`, which in Gamepad mode takes the pad as it opens (Controller Forever 3.9.69 WalkMap.lua's notes).
  Twin: tests/test_peekmap.lua "its last tile: 44 wide of a 64 file, as the game's"
- **Unseen.** Whether `C_QuestLog.GetQuestsOnMap` gives Forever's tracked quests' marks, and whether
  `C_Map.GetPlayerMapPosition` gives party members' spots there. Twin: tests/test_peekmap.lua "the three tracked quests, not the one not watched"

## The game's art

- **File.** The camelot minimap is drawn from the c60 atlas set: `ui-hud-minimap-frame-generic-mask` exists only as
  `-c60` (atlas set 1), and the camelot minimap.lua (fdid 8539480) asks for it and `UI-HUD-Minimap-Frame`.
  Which picture the game uses for a gathering dot is not known (not in objecticonsatlasc60.blp, fdid 8199012).

## Other add-ons' buttons round the minimap (Add-on Buttons, UI/AddonButtons.lua)

- **CF.** Controller Forever 3.9.69 has an Addon Drawer (ControllerForever_MinimapDocker.lua, Off at first): it
  finds LibDBIcon-1.0's buttons through LibStub (`lib.objects`, `GetButtonList`) and the named add-on buttons among
  the children of `Minimap`, `MinimapCluster`, its `MinimapContainer` and `MinimapBackdrop`; it never takes a global
  the game's own code made (`issecurevariable(_G, name)` true), a protected or forbidden frame, map pins (by name), or
  anything without an OnClick; it parents each into its drawer, scales it to the cell, switches its drag off and puts
  all of that back when turned off; a small button on the map's edge opens it; with the controller, override
  bindings make the D-pad move, A and X a left and a right "CLICK <button>" and B close; the drawer closes after a
  click once any menu it opened (the Menu manager's, DropDownList1-3, a frame anchored to the button) is closed.
  Out of a fight only with the controller. ConsolePort has nothing for it.
- **File.** The camelot minimap has the game's own add-on button, `AddonCompartmentFrame` (blizzard_minimap camelot
  addoncompartment.xml 8539476, .lua 8539478, 1.60.1.71309): a DropdownButton under the clock (`GameTimeFrame`)
  drawn with the atlas `ui-hud-minimap-addon-indicator` (23 by 22) and the count of add-ons registered with it, and
  shown only when that count is over 0 (mainline addoncompartment.lua 5612964, `UpdateDisplay`). It lists add-ons
  that register through their TOC or `AddonCompartmentFrame:RegisterAddon`, as a menu, not their minimap buttons.
  FamiliarPad never touches it (CF doesn't either); Add-on Buttons draws its own button with the same atlas.
- **File.** The camelot tracking button is drawn with `ui-hud-minimap-tracking-button` (minimaptrackingbutton.xml
  8539485). `MiniMapButtonTemplate` (shared minimapbuttontemplate.xml 7735805) is the classic round button.
- **Add-on Buttons in a fight (14 Dec, main, unseen).** Lua can't bind keys In Combat, so the special action is `/click FamiliarPadAddonButtonsOpen`: that button's secure snippet binds seven keys (D-pad, PAD1, PAD2, PAD3) to the box's keys button, as the rings bind theirs (Core/Press.lua menukey); the keys button's own snippet lets them go on a click, Circle, or a press once the box is hidden. Showing the box, moving other add-ons' (not protected) buttons in it and their `Click` stay plain Lua. Unseen: all of it in the game. Twin: tests/test_addonbuttons.lua "the special action opens it In Combat"
- **Add-on Buttons closed in a fight (14 Dec, main, unseen).** The keys the opener's snippet binds (`self:SetBindingClick`) are override bindings owned by the opener, so out of a fight `ClearOverrideBindings(opener)` lets them go; in a fight Lua can't. The box closed in a fight (a click, Gamepad mode off, its switch Off) queues that for the fight's end (ns.WhenSafe). Also: `PLAYER_REGEN_DISABLED` comes before the lockdown, so an `ns.WhenSafe` asked from it runs at once, not after the fight. Unseen: the let-go in the game. Twin: tests/test_addonbuttons.lua "Gamepad mode off: after the fight no key of the box is bound"
- **LibDBIcon fixes each button's strata and level.** createButton sets strata MEDIUM, level 8, then `SetFixedFrameStrata(true)` and `SetFixedFrameLevel(true)` (LibDBIcon-1.0 minor 56 and 57, the copies in Questie, LayerSwap, AtlasLoot and WhatsTraining on the author's PC, 13 Dec). Moved into a box at a higher strata without unfixing them, those buttons draw under the box's backdrop: seen in the game 13 Dec (Add-on Buttons on main 1595eae: LibDBIcon icons dim behind the box, the two other buttons bright). Unfix, set, and fix again when given back (main, 13 Dec). Its `showOnMouseover` option fades a button out on leave (`button.fadeOut`). Twin: tests/test_addonbuttons.lua "LibDBIcon's fixed MEDIUM button drawn on the box, not under it (seen 13 Dec: dim icons)"
- **Unseen.** Whether an add-on's own click (`Button:Click(which)` run from the box's pad press) does everything a
  mouse click does for every add-on in the author's list (AtlasLoot, Questie, TradeSkillMaster, Leatrix Maps,
  WhatsTraining, LayerSwap, Forever Dungeon Journal through LibDBIcon; Hitlist, MiniPie, Goldwright their own).
