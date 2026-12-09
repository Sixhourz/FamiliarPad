# What's left

The list the author gets when he asks what's left. Keep it current: add what's agreed, strike nothing
until it's done (then move it to Done with its commit).

## Waiting on the author

- Quick Bind (built 9 Dec, unseen in the game; `UI/QuickBind.lua` has the promises). Try:
  Keybindings, Triangle: the window closes and the bar lights up. Move the left stick: the
  character must not move (this is the unproven part). Hold L2, press Square: the editor opens
  and that slot is marked. Choose a spell: it lands, the editor closes, Quick Bind stays.
  Hold L1: the top bar shows the L1 set. Menu leaves. Start a fight with it open: it closes.
- The Keybindings page now that Quick Bind does the binding: proposed as a setup list (mock
  board C: Quick Bind, a row per set, spells not on any button, how buttons behave, reset and
  copy; spell-first Quick Bind is board Q5). Not built: the page stays as it is until the author says.

- Padline's own targeting (built 9 Dec, unseen in the game): tap L1 with a friend near, hold
  L1 and press Cross (yourself; letting go of L1 targets nobody else), tap R1 at an enemy,
  hold L2 and press L1 (Padline's Auras ring, no pop-up of the game's). Not matched from
  Forever's own: the D-pad over raid frames in a raid, and the L1 + R1 buttons for the buff
  frame, the quest tracker and the action bar pages. Say if any of those is missed.
- Pop-up focus (Release Spirit): the author may have pressed the wrong button; View is the game's.
  On hold until he has tried it. If View has the chat keyboard on its Hold, that takes it away.

- Run `/padline check` in the game and send the results. Nothing counts as working until it
  has been seen in the game.
- CurseForge, once there's a stable working version (the author, 8 Dec): create the Padline
  project and send the project id (goes in Padline.toc as `## X-Curse-Project-ID:`), check
  the repo has the `CF_API_TOKEN` secret, make the GitHub repo public if the source should be
  linked. The page text is ready in `docs/CURSEFORGE.md`.

## Mine

Also:
- Fix what the review thread ("Review Padline v1 against spec") finds.
- After the game check: screenshots and a 400 x 400 logo for CurseForge, rename
  `## Unreleased` in CHANGELOG.md and tag `v1.0.0-beta.1` (the first upload).

## Done

- Own pictures for the Steam Controller (2026) and the Legion Go S (5cc56df).
- Button editor as boards E1 and E2: a tab per spec, spells as an icon grid (28b7925).
- Ring Stick Release: each stick direction on its own button, from the author's debug log (aae33d9).

- Button rules, Advanced view (810ea08).
- Interface › Rings look and the Start menu restyle (86bc14a).
- Interface › Cast Bar; Advanced rows on a page (7a4c135).
- Search: View on any settings page (96f1adc).
- Setup guide on first open; bags and chat close when a fight starts (a04d8a2).
- Interact Button, and the new `/padline check` lines and steps (2e68d1e).

- Bags and chat take the pad through bindings out of a fight (2cc383e).
- Release notes from the tag's CHANGELOG section, `docs/CURSEFORGE.md` (613ef76).

## Reuse audit (9 Dec, the author: "harp on reusability and consistency")

Shared now: the special actions list (`ns.SPECIAL_ACTIONS`, Core/Specials.lua), `ns.SameAction` / `ns.ActionKey`,
`ns.ButtonAction` (what a button does, with the game's own as the fallback), `ns.GameText` (a game string or ours),
`ns.LayerTitle(layer, spot)`.

Folded together (9 Dec, on the author's go):
- Tabs: `UI.Tab` / `UI.TabShow` (UI/Theme.lua) for the window's rail and page strip, the editor's tabs, the Rings Items
  kinds and the Keybindings layers. One look.
- The round cut: `UI.Round` for the ring's slices, the Rings manager's, the Keybindings pins, chords, dots and badges,
  and the wheel. (The bar's slots keep the game's own slot masks.)
- Pick lists: `UI.PickLines` / `UI.PickDraw` / `UI.PickMove` (UI/Rows.lua) for the Interact picker, the Rule picker and
  the Rings Items page.
- The setup guide's four sets show the buttons held (`ns.LayerHeld`), not "Button".

Rule from here: before a list, a helper or a widget is written, look for the one that exists and extend it.

Still near copies:
- The Rings page's own ring list, the Interact page's and the Rules page's case rows (each has columns of its own).
