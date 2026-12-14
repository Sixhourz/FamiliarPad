## Who joins the game's window list, and how

Split from [window-list.md](window-list.md) (read that first: how a window joins, what taints).

- **Goldwright 0.7.15** (the author's install; Gamepad.lua, UI.lua 478): every window of its own joins
  with `FrameShown` the frame after it shows, leaves with `FrameHidden` the frame after it hides, from
  an OnUpdate of its own, out of a fight only; sets `SmartNavigationCloseHandler` and `UnfocusGamepad`
  on its own frame; binds LB / RB (`SetOverrideBindingClick`) to its own tab buttons while a window
  with tabs is listed, and the D-pad while a number is being changed. This is what the author saw on
  12 Dec: Goldwright's blacksmithing window in the L2 / R2 order with the game's cursor on it.
  Its tooltip lines go in through `TooltipDataProcessor.AddTooltipPostCall`, which the game runs
  through its own attribute delegate for an add-on's callback (tooltipdatahandler.lua 5613055).
- **FamiliarPad's Add-on Buttons (main, 14 Dec; the author asked).** Joins Goldwright's way: the frame after it opens, out of a fight; `SmartNavigationCloseHandler`, `FocusGamepad` / `UnfocusGamepad` of its own; leaves as it closes and as a fight starts (`ADDON_RESTRICTION_STATE_CHANGED` Activating, `PLAYER_REGEN_DISABLED`). Listed, its own pad keys are let go and the game's cursor drives it. `/fpad listtest` also opens it in a fight and asks to join (`Box.FightTry`), logging `abfightjoin` and the reads. **Unseen** in the game: whether the cursor reaches other add-ons' buttons in it, what {bottom} and {left} do on them, and the in-fight answer. Twin: tests/test_addonbuttons_list.lua "opened: on the game's list", "in the fight the join is refused"
- **Controller Forever 3.9.69** never calls `FrameShown` / `FrameHidden`: it post-hooks them to watch
  for taint (`ControllerForever_TaintWatch.lua`, `ControllerForever_Layout.lua` `checkFocusTaint`:
  `issecurevariable(FrameControlsManager, "focusedFrame")`) and drives its own windows with its own keys.
- **ConsolePort** needs the game's Gamepad mode off, so it has no part in this list.

