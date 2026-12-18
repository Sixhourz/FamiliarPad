## The game's add-on list

What the game's add-on list (AddOns, from the Game Menu or the character screen) reads from FamiliarPad.toc.

- **Seen.** The list draws the picture the toc names in `## IconTexture` beside the add-on's name, small (about
  the height of the name's line). With `Interface\Icons\INV_Misc_Gear_01` it showed the game's gear for
  FamiliarPad (the author's screenshot, 18 Dec). The toc now names FamiliarPad's own logo,
  `Interface\AddOns\FamiliarPad\Media\Logo\Logo` (`Media/Logo/Logo.tga`, 64 x 64, made from
  `docs/images/logo-400.png` by `tools/draw_logo.py`); a picture from the add-on's folder is named without its
  ending, with sides a power of two, like every other picture of its own (`Media/`). (Unseen in the game yet.)
  Twin: tests/verify.py "FamiliarPad.toc: the add-on list's icon isn't FamiliarPad's own logo".
