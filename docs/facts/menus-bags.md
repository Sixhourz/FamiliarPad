## The game's menus (More Actions) and spellbook flyouts

- An add-on that adds an entry to the bag's More Actions menu (`Menu.ModifyMenu("MORE_CONTEXT_ACTIONS", ...)`,
  menu.lua 5911606) taints that menu: when it closes, the game's own code calls `SetPreferredGamepadInteractTarget()`
  blocked, blamed on the add-on. Proof: the author's log 12 Dec 12:59 AM CT (project files
  ingame-11dec/FamiliarPad-saved-0059am.lua, 279.02 menu open, 282.04 and 291.11 FORBIDDEN); FamiliarPad
  was never blamed before 78efa21 added the entry. verify.py fails on any write into the game's menus.
  Twin: verify.py's source check (writes into the game's menus); ForeverTwin tests/test_guard.lua "an entry put into a game menu is caught".
- The bag's footer (containerframe.lua 5613773, `ContainerFrameCombinedBagsMixin:SetupGamepad`) uses every face
  button on an item: Cross pick up, Square use / equip / open / read / sell, Triangle More Actions, Circle back.
  No key is free to take as FamiliarPad takes the spellbook's Square, so FamiliarPad never adds to that menu;
  its own Item Menu (UI/BagMenu.lua) takes Triangle instead, as BagPad Forever 1.5.4 does (MIT, read for facts).
- The bag item menu (BagPad's way, the author 12 Dec 1:05 AM): while the game's bag has the pad and the pointer is on an
  item cell (`buttonContext == "ButtonContext_ContainerFrameItemButton"`), a pad key bound by override to a
  FamiliarPad secure button wins over the game's footer binding (newest binding on top; re-done after every
  AddBindingSet/RemoveSet). The game's own window is never shown, hidden or marked. Its rows use only calls an
  add-on may make out of a fight: `C_Container.SplitContainerItem(bag, slot, n)` (the split lands on the cursor),
  `C_Item.ConfirmDeleteItem(guid)` with `C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(...))` (the game's
  own Delete dialog asks), Feed Pet as a secure spell button (spell 6991, `target-bag` / `target-slot`), Inspect
  in FamiliarPad's own model (`DressUpModel:TryOn(link)`), never the game's Dressing Room. Unproven until seen in
  the game: the key-on-top while the footer shows Triangle; Feed Pet by secure attributes on Forever.
- Where the bag's cells sit (containerframe.lua 5613773): `ContainerFrameMixin:UpdateItemLayout` (l.1080) lays out
  the shown cells of every bag not folded on the bag bar, and the bag pictures (`GamepadBagBar:GetBagButton(bag)`,
  each in front of its bag's slots), with `AnchorUtil.GridLayout`: 10 columns, from the bottom right, on
  `MoneyFrame`'s top right (`GetInitialItemAnchor`). The pointer's grid is rebuilt from where the buttons are in
  `UpdateSearchBox` (`SmartNavigation:RefreshButtonGroups`), which `Update` calls right after `UpdateFilterIcon`.
  BagPad Forever 1.5.4 (MIT) places the cells again in post-hooks of `UpdateItemLayout` and `UpdateFilterIcon`, so
  the rebuilt grid matches, and the author saw its grouped bag keep L2 / R2 and the pointer working (11 Dec). FamiliarPad's
  Group Items (main 2ee0bcc and adb051a; taken out the same day, 12 Dec: the author wanted tabs by kind, and an
  order by kind is what the game's Clean Up Bags gives already) dealt the game's own anchors out again in another
  order. Its first try in the game (9:54 AM) arranged nothing: 72 cells and bag pictures were found but not all of
  them carried the grid's anchor. So not every picture `GamepadBagBar:GetBagButton` gives is in the bag's grid;
  whoever moves cells next takes only the things on the anchor most cells have. Still unseen in the game: cells
  dealt out to other places with the pointer working, and whether cells are protected in a fight.
- Item Tabs (TAKEN OUT 12 Dec 2:26 PM on the author's call, until there is a reliable way; the code is in the
  history, UI/BagTabs.lua at 063e2d0; board BagTabs archived). What it was and what it taught: a tab showed one kind by leaving every other cell and the bag
  pictures with no anchor, and dealing its own cells onto the game's places from the top left. No anchor is the
  game's own state for the slots of a bag folded on the bag bar (`UpdateItemLayout` lays out only the others), and
  BagPad Forever 1.5.4 (UI/Layout.lua) leaves a hidden keyring's slots that way: "a shown button without a position
  isn't drawn", and it says the pointer skips them. Its tabs' frame is on UIParent, as BagPad's header buttons
  are (Input/HeaderNav.lua: the game builds the pointer's grid from the bag frame's children). {lb} / {rb} are taken
  the way {top} is for the item menu (UI/GameBind.lua); BagPad takes the same two in the bag with its own catcher
  (Input/Shoulders.lua). Controller Forever has no tabs: its own bag window has sections, jumped with LB / RB.
  Seen 12 Dec 1:29 PM (the author's screenshot): the tabs draw on the bag's top edge in the game, in the folder
  tab art, with {lb} / {rb} at the ends and Gear lit, so a step works. Not yet reported: the pointer on a tab.
  SEEN 12 Dec 2:00 PM (the author, and his log): on a tab the pointer walks onto cells that are gone and vanishes.
  Every step logged "the game did not draw its bag again": `C_NewItems.RemoveNewItem` on a slot that isn't new
  sends no `BAG_NEW_ITEMS_UPDATED`. Why it breaks (smartnavigation.lua 6188143): the bag uses the pointer's grid
  (`UpdateGrid` l.1332: columns of the buttons valid at that moment, `IsButtonValid` = visible with a valid rect);
  a move is an index into that grid (`GetButtonInDirectionGrid` l.1399), so the grid of the All layout still names
  cells a tab moved or left with no anchor. The grid is built only by `RefreshButtonGroups` (l.1773), called from
  the bag's own `UpdateSearchBox` (in `Update`) and one frame after its `OnShow`; every such method is behind
  `EnsureIsSecure` or `SecureHelper:WrapFunction`, so add-on code can neither call it nor select a button in a fight (out of one the wrapped ones run: window-cursor.md). The
  bag's `Update` runs on `BAG_UPDATE` (a frame later), `BAG_NEW_ITEMS_UPDATED`, `QUEST_ACCEPTED`,
  `UNIT_QUEST_LOG_CHANGED` for the player, and from `OpenBag` / `OpenAllBags` with force. So tabs that move cells
  need one of those events from a harmless call. PROBED in the game (the author's log, 12 Dec 2:16 PM, bag open):
  `C_Container.SetItemSearch("")`, `SetInsertItemsLeftToRight` and `SetSortBagsRightToLeft` with the value they
  had, `SetBagSlotFlag` with the same value and flipped and put back, `C_NewItems.ClearAll()`: each ran, none sent
  a bag event, the bag's Update ran 0 times. So no clean way is known, and a part of the bag that MOVES or takes
  away cells while it is open cannot keep the game's pointer. An add-on cannot put the pointer on a tab's first
  item either: only the game's own code selects a button.
  Why BagPad Forever can move things and tabs could not (the author asked, 12 Dec 2:18 PM; BagPad 1.5.4
  Core/NativeBags.lua, UI/Layout.lua): BagPad places cells only in post-hooks of the game's own passes
  (`UpdateItemLayout`, `UpdateFrameSize`, `UpdateFilterIcon`, which `Update` runs just before `UpdateSearchBox`
  builds the pointer's grid), so the grid is always built from BagPad's places. Its arrangement never changes on a
  press while the bag is open: columns, spacing and groups are settings, and its own note says that after a
  settings change "the navigation grid is out of date until its next refresh (any bag update, or reopening the
  bags)". Its {lb} / {rb} (Input/Shoulders.lua) turn its detail panel, they move no cell. A tab is a change on a
  press, between two of the game's passes, and nothing an add-on may call starts a pass. Left untried: a tab step
  that waits for the next real bag update, or tabs chosen only before the bag opens.
- **The bag item tooltip's anchor (File: `containerframe.lua` 5613773 l.1624; the author's screenshot, 16 Dec).**
  `ContainerFrameItemButton_CalculateItemTooltipAnchors` sets `SetAnchorType("ANCHOR_LEFT")` or `"ANCHOR_RIGHT"`
  and then a point on the cell. A point set after it by an add-on did not hold in the game: the tooltip stayed on
  the cell, over the bag. Taken as the anchor type placing the tooltip again as it shows (add-ons set
  `ANCHOR_NONE` before their own points, as `GameTooltip_SetDefaultAnchor` does); FamiliarPad's "beside the bag"
  now sets `ANCHOR_NONE` first. Not seen in the game yet.
  Twin: tests/test_gamebags.lua "the anchor type the game set is taken off, so the point holds".
- **The item tooltip over FamiliarPad's item menu (the author's screenshot, 16 Dec).** GameTooltip is in the
  tooltip layer, over the item menu's FULLSCREEN_DIALOG frame, and the cell's `UpdateTooltip` shows it again
  about every 0.2 s (`SetBagItem`, then `GameTooltip_ShowCompareItem`). While the menu is open FamiliarPad hides
  it on each show and after each comparison (UI/BagMenu.lua `QuietTip`). Not seen in the game yet.
  Twin: tests/test_bagmenu.lua "and again when the cell's update shows it".
