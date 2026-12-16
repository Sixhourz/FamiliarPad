---
name: draw-board
description: Draw a FamiliarPad mockup board straight from the build (the real add-on running in the twin, with the game's own atlases), for the mockups canvas. Use when a board must show what is built, or be redrawn after a change.
---
# Draw a board from the build

Boards show the game's real elements (CLAUDE.md "Mockups always use the game's actual in-game UI
elements"). This kit runs the add-on itself in the twin and draws what it made, so nothing is invented.

**The kit** lives in the project's shared files, not in this repo:
`/mnt/project-files/Padline/mockups/redraw-12dec/kit` (copy it to a scratch folder; the newest working <!-- OLD_NAME_OK: the shared folder's real name -->
example of a twin-aware `run.py` is `/mnt/project-files/FamiliarPad/mockups/bar-shoulder-sets/`).
- `run.py scene.lua out.json`: loads `tests/verify.py`'s Lua stand-in, runs `capture.lua` +
  `common.lua` + the scene, dumps what was drawn.
- `common.lua`: `BeforeLoad` (DualSense, so glyphs are PS), `Setup(ns)` (defaults, a paladin with real
  icon file ids, spellbook tabs, binds, a ring), `Snap(name)`, `Tick()`.
- `render.py` draws it as HTML with the real art; `boards.py` builds `.dc.html` boards (two columns of
  1280x800); `shot.js <abs html> <abs png> <width>` takes a picture.
- Atlas data: wago.tools CSVs for UiTextureAtlas, UiTextureAtlasMember, UiTextureAtlasElement,
  UiTextureAtlasElementSliceData (`https://wago.tools/db2/<Table>/csv?build=<game build>`) and
  `nineslicelayouts.lua` (file id 5614077), in `/tmp/wago`.

**Traps**
- Rows are built when a page shows: `UI.ShowPage`, then seed the defaults, then `UI.ShowPage` again.
- Text widths are rough; a jitter in row indents is the drawing, not the add-on.
- Rings in play (secure code) and the game's own Game Menu can't be drawn: use the author's screenshot
  and say so on the board.
- Keep each board under about 1.5 MB; a very big one as a single JPEG.

**Placing it** follows CLAUDE.md: the board's part's page, the right row, `page` set in
`project/canvas.json`, re-read just before publishing, linked as `#artboard-<Name>`.
