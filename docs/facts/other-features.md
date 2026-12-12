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

## Quest items (Quest Item Prompt; probe in Core/QuestItems.lua)

- Controller Forever 3.9.68 (ControllerForever_QuestItem.lua, facts only): scans the bags for usable quest items
  (C_Container.GetContainerItemQuestInfo isQuestItem / questID / isActive, item class 12, a use spell), puts the best on a
  secure type=item button, changes it only out of a fight. No target matching and no prompt.
- The game's quest tracker item button: GetQuestLogSpecialItemInfo(logIndex), IsQuestLogSpecialItemInRange(logIndex),
  UseQuestLogSpecialItem, PLAYER_INSIDE_QUEST_BLOB_STATE_CHANGED (fdid 1368716).
- C_QuestItemUse.CanUseQuestItemOnObject(itemLocation, unit, checkRange) is in the client's docs (fdid 4637181) and
  Forever's function list; no game UI file calls it. UNSEEN whether it answers: /fpad check's Quest Item lines say.
- Kodo Roundup: quest 5561, Kodo Kombobulator item 13892, used on Ancient / Aged / Dying Kodo.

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
