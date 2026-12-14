## A player's menu (Player Options)

How a controller opens a player's menu, and what the Player Options Prompt reads. See also
[controller-interact.md](controller-interact.md) and [rezzing.md](rezzing.md).

- **File.** The game's bare top face button is a fixed Inspect: on release, when a target exists, it runs
  `TargetFrame_OpenMenu(TargetFrame)`, the target's own menu (`blizzard_gamepadactionbars/mainactionbarframe.lua`,
  fdid 7050703, `SetupNonBindableInspect`, 1.60.1.71309). It works on any target, yourself too. Its picture is
  the atlas `crosshair_inspect_32` (`crosshair_unableinspect_32` with no target); with the game's targeting
  modifier held it marks the target instead.
- **File.** No binding opens a unit menu: none in `bindings_camelot.xml` (fdid 6179899) or
  `blizzard_gamepad/bindings.xml` (6188183), and the friendly and shortcuts targeting bars (8419625,
  8419628) have no menu action.
- **CF.** Controller Forever 3.9.70 keeps it on Y as the game's "Inspect / Mark Target"
  (`ControllerForever_Shoulders.lua`, `FACE_GAME_NAMES`) and shows no plate for it.
- **Unseen.** FamiliarPad's Player Options Prompt (`Core/PlayerOptions.lua`, built 14 Dec) names the button
  whose out-of-fight press is Inspect (the bare top face button out of the box, or the special action
  Inspect on any set) when any player or yourself is targeted, out of a fight; the press is the game's.
  Twin: tests/test_options.lua "a friendly player targeted: the plate", "Triangle taken, Inspect nowhere: no plate".
- **The author's calls, 14 Dec.** Any player, enemies too, and yourself; out of a fight only, fading out when
  one starts. One prompt plate at a time, ranked rez, then New Rank (14 Dec), then Interact, then Player Options (`ns.PROMPT_RANK`,
  `ns.PROMPT_MAX = 1`), after asking how games do it: one context prompt, the highest priority wins.
