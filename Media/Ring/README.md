# Ring wheel

`Wheel.tga` (the bronze rim and hub), `Disc.tga` (the fill, out to the middle of the rim), `Glow.tga` (a soft light) and `Slice1.tga` to `Slice12.tga`
(the slice picked, lit as a whole, for a ring of that many slices) are
FamiliarPad's own art, drawn by `tools/draw_ring.py` and licensed with the addon (GPL-3.0). They are
made to sit beside WoW Forever's own wheel; nothing here is copied from the game's files.
`UI/Wheel.lua` puts them together with a dark fill and a divider between each two slices.

`HoldRing.tga` is the hold timer's ring (`UI/HoldTimer.lua`): a white band from 62% to 77% of the
way out, the same place as the game's own press-and-hold track, so the game's dark track
(`gamepad-press&hold-loadbar-bg`) sits under it. The bar tints it and sweeps it as a cooldown.
