## The game's menus (More Actions) and spellbook flyouts (continued)

- A bag item's tooltip (containerframe.lua 5613773): while the pointer or mouse is on a cell its `OnUpdate` runs each
  frame `GameTooltip:SetOwner(self, "ANCHOR_NONE")`, then the global
  `ContainerFrameItemButton_CalculateItemTooltipAnchors(self, GameTooltip)` (l.1624: the tooltip's bottom corner on
  the cell's top corner, left or right by the half of the screen the cell is in), then `SetBagItem` and
  `GameTooltip_ShowCompareItem`. So the tooltip covers the bag's rows above and beside the cell. FamiliarPad post-hooks
  that global (called by name, so the hook runs) and anchors GameTooltip to the bag's foot, outside it. BagPad
  Forever fades GameTooltip for its own detail panel; Controller Forever's bag is its own window. Unseen in the game:
  where the comparison tooltips land once the main one is beside the bag.
- A bag item's cooldown is drawn by the game's own cell (`ContainerFrameItemButtonMixin:UpdateCooldown`,
  containerframe.lua 5613773 l.1990: `C_Container.GetContainerItemCooldown(bag, slot)` into
  `CooldownFrame_Set(self.Cooldown, start, duration, enable)`, on every bag update and `BAG_UPDATE_COOLDOWN`).
  FamiliarPad's look draws nothing over `cell.Cooldown` and never writes to it. The author, 12 Dec 8:45 AM: his Kodo
  Kombobulator (spell 18153) answered "Item is not ready yet" on every press with no swipe on its cell. Cause
  unproven: the 8:47 AM log holds only refused presses, no use before them. `/fpad check`'s Bag cooldowns line and
  the recorder's "bag cooldown:" line (on that red text, for the item under the pointer) say what the game's
  call gives and whether the cell's Cooldown shows; the next log decides whether the game gives no cooldown for
  that item (then its own bag shows none either) or gives one that isn't drawn.
- The character panel (camelot paperdollframe.lua 7300285, `PaperDollFrameMixin:CreateGamepadPromptedBindings`): on a
  worn item's slot (`buttonContext == "ButtonContext_PaperDollItemSlotButton"`, its `GetID()` the inventory slot)
  Cross is Select (the equipment flyout; Repair, Apply), Square is the character view, Triangle is More Actions:
  Toggle Item Compare, Bind to Gamepad Action Bar (`GamepadActionBarEditFrame:BindItem(GetInventoryItemID(...))`,
  for an item with a Use or any equippable), Share in Chat, Use. The menu is built in a local, as the bag's: nothing
  can be added. In the character view (`PaperDollFrame.CharacterViewerFooter`) Triangle is Reset View. Controller
  Forever 3.9.68 has nothing for the character panel's Bind. FamiliarPad's Item Menu takes Triangle on a worn item
  with a Use, the bag's way (the author, 12 Dec 8:34 AM). Unproven until seen in the game: that the panel's footer binds
  itself again on every pointer move as the bag's does (FamiliarPad's key is put on top on each change of the
  game's controls stack), and that `CharacterViewerFooter.isShown` is set while the character view is up.
- The game's own Bind of an item (`GamepadActionBarEditFrame:BindItem`, actionbareditframe.lua 7050698) places it
  with `AssignActionToGamepadStandardSlot` on the slot pressed. On a bare face button that is the top bar's
  reserved slot (nothing placed). Leaving it from add-on code (`ExitBindingMode`) runs `ShowUIPanel` /
  `HideUIPanel` and `FrameControlsManager:UnsuspendFrame` tainted: never call it.
- A spellbook flyout (a paladin's Blessings) is `Enum.SpellBookItemType.Flyout`, its id in `actionID`; the
  spellbook's own Bind takes it when not passive (`IsSpellButtonButtonContextBindable`, `IsPassiveFlyout`). It
  goes into an action slot as the game's Bind does it: `AssignActionToGamepadStandardSlot(slot,
  C_SpellBook.PickupSpellBookItem, slotIndex, spellBank)`. It opens only from the game's own bar button (see the
  crossbar notes): FamiliarPad's Quick Bind puts it only on a button with a crossbar slot (the D-pad, and every
  button with LT or RT held).

- A flyout's spells (spellflyout.lua 7430841 l.295, l.313, the game's own pop-up): `GetFlyoutInfo(id)` gives
  name, description, slots, known; `GetFlyoutSlotInfo(id, i)` gives spellID, override, known, name. The controller
  pop-up shows one button per spell, its highest rank (`GamepadSpellFlyoutMixin:ShowAllRanks` false,
  spellflyoutradial.lua 8474103). `GetActionInfo(slot)` gives "flyout" and the flyout's id. With Flyouts Open
  as Rings On (the author, 12 Dec), FamiliarPad takes a button whose bar slot holds a flyout and opens its own ring of
  those spells (Core/RingSources.lua); Off, the game's bar button as before. Unproven until seen in the game.

- Square at the bank and the mailbox (UI/BagMoves.lua, the author 12 Dec; facts from Controller Forever's
  `ControllerForever_BankMove.lua` and BagPad 1.5.4's `Input/BankKey.lua` / `Input/MailKey.lua`, own code):
  with the bank open, a mouse right-click on a bag item is `C_Container.UseContainerItem(bag, slot, nil,
  BankFrame:GetActiveBankType(), false)` (ContainerFrameItemButton_OnClick): the item goes to the bank, the
  server tops up stacks first. A bank slot button (the bank panel's pool) has `GetBankTabID()` and
  `GetContainerSlotID()`; `UseContainerItem(tab, slot)` sends it back to the bags. The character's bank tabs are
  bags `Enum.BagIndex.CharacterBankTab_1` (6) and on. With Send Mail open, `PickupContainerItem` then
  `ClickSendMailItemButton()` attaches to the first free slot of `ATTACHMENTS_MAX_SEND` (`HasSendMailItem(i)`).
  The bag's hint row is `gamepadFooter.inputLegend`; its prompts are `legend.promptFrames`, Square's keyed
  `...PAD3SLASH`; CF lays its own words on that prompt and makes the prompt clear by alpha (never hidden), and
  follows `RefreshWithPromptedBindings`. At a vendor Square is the game's Sell, so it stays the game's.
  Hold Triangle: the owner button hears the key's down and up (`RegisterForClicks("AnyDown", "AnyUp")`); a ring
  over the cell fills over the Hold Time and runs `C_Container.SortBags()` (the game's Clean Up Bags, sound
  `SOUNDKIT.UI_BAG_SORTING_01`, as BagPad). Only where a tap opens FamiliarPad's Item Menu: the game's More
  Actions can't be opened from add-on code, so with Item Menu Off Triangle stays the game's. Unproven until
  seen in the game: the moves, the words on the prompt, the hold.
- The bank's slots (the overseer's question, 12 Dec; bankframetemplates.lua 7552264 / .xml 7552265, camelot
  bankframe.xml 7552262 at 1.60.1.71309): Forever's bank cells are `CamelotBankItemButtonTemplate`, which inherits
  `BankItemButtonTemplate` (mixin `BankPanelItemButtonMixin`), acquired from `BankPanel.itemButtonPool`. They carry
  NO `buttonContext` (none in the template or the mixin): a bank cell is known by `GetBankTabID()` /
  `GetContainerSlotID()` (set by `Init(bankType, bankTabID, containerSlotID)`). Their own right-click is
  `C_Container.UseContainerItem(GetBankTabID(), GetContainerSlotID())`, the To Bags move. The bank's tabs are
  `C_Bank.FetchPurchasedBankTabData(bankType)[i].ID` (the panel's `GetTotalSlotsInAllTabs`). FamiliarPad's words
  show only when the move can happen (room on the other side; at the mail an item neither soulbound, `isBound`,
  nor a quest item, and a free attachment); otherwise {left} stays the game's. A move's red text from the game
  (UI_ERROR_MESSAGE within a second) goes into the diary as "bags: the game said".
