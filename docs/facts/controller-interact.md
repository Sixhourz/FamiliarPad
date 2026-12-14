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
  list (Ketho's `forever` branch, as ForeverTwin's `engine/widget_api.lua` has it). The Interact Prompt asks them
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
- **Seen (the author's saved file, 14 Dec 7:23 AM CT).** "Requires Mining Pick" at an Iron Deposit came from the
  game's own Interact: FamiliarPad's press was `/click` of the game's Interact button (game line soft, soft interact an
  object in range), the game cast Mining (3564), and the game answered "cast failed 3564" with that red text; the next
  press 0.5 s later cast Mining. FamiliarPad casts nothing of its own there. Inferred, not seen: the game's own press
  does the same (it is the same button).

## The game's controller code, read through `ns.Game`

- **Seen (the author's saved files of 4:19 PM and 4:21 PM CT, 12 Dec; game 1.60.1 build 71346).**
  Every line of `Game/CONTRACT.lua` matched: `/fpad check` said "The game's controller code: 22 of
  22 as expected", with "Blocked actions since login or /reload: 0". After the reload with the
  fight-end queue the state lines said "waiting for the fight's end: nothing".
- **Seen (the author's saved file of 5:59 PM CT, 12 Dec; same build).** The fight-end queue
  (`Core/Safe.lua`) ran at a fight's end, keys first, then secure, as before the queue and as
  `tests/test_fightend_order.lua` pins. In order: "rebuild queued until the fight ends (the game's
  own controls let go: a set closed)" (680.783), then at 682.993 "after the fight (the fight ended):
  hold clock (every fight)", "after the fight (the fight ended): re-bind", "12 buttons taken from the
  game (after the fight: ...)", the state line "waiting for the fight's end: rings rebuild (secure)",
  "after the fight (the fight ended): rings rebuild", "rings made again (after the fight:
  BAG_UPDATE_DELAYED)", "fight ends". An earlier fight (495.016) ran the hold clock alone. No
  BLOCKED, FORBIDDEN or error lines. That re-bind took 20.7 ms.
- **Seen (same file).** The settings version (`Core/Upgrade.lua`) was stamped on an account file
  that had none: `["version"] = 1`.
- **Seen (same file).** Each re-bind after one of the game's sets closes ("speed re-bind (the
  game's own controls let go: a set closed)") took 14 to 22 ms, about one frame each time chat
  or a game window closes; over the session that averages 0.115 ms a frame. Not a regression: a
  cost the key owner (`Core/KeyOwner.lua`) could cut later by writing only what changed.

