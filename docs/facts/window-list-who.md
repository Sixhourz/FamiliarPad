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
- **FamiliarPad's Add-on Buttons (14 Dec).** Built joining Goldwright's way (main c5b6e74): the frame after it opened, out of a fight, its own `SmartNavigationCloseHandler` and `FocusGamepad`. **Seen 14 Dec:** joined and given the controller each time it opened out of a fight, left as it closed; in a fight `/fpad listtest`'s join (`Box.FightTry`) was refused, no value tainted. Then the author's call (14 Dec): the box never joins in play, so moving in it is FamiliarPad's own in and out of a fight (two slightly different ways would read as a bug); only the probe still asks, in a fight, in case the game ever allows it. Twin: tests/test_addonbuttons_list.lua "opened: not on the game's list", "in the fight the join is refused"
- **Controller Forever 3.9.69** never calls `FrameShown` / `FrameHidden`: it post-hooks them to watch
  for taint (`ControllerForever_TaintWatch.lua`, `ControllerForever_Layout.lua` `checkFocusTaint`:
  `issecurevariable(FrameControlsManager, "focusedFrame")`) and drives its own windows with its own keys.
- **ConsolePort** needs the game's Gamepad mode off, so it has no part in this list.

