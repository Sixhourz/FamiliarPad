# CurseForge screenshots

How the gallery shots are made: the author takes plain screenshots in the game, and
`tools/frame_shot.py` puts each on the same dark card with a caption in the game's font, a gold
edge and a soft shadow (and, if asked, a zoomed close-up). The game's picture is never painted
over: a shot shows only what the game drew.

## Taking a shot

- Screen at 1920 x 1080 or bigger, UI scale as played. Bigger is better: the card is 1920 x 1080,
  and a small crop has to be blown up (the script says when).
- Print Screen saves the whole screen in `_forever_\Screenshots`. Take whole screens; the crop
  is done afterwards (`crop` in `shots.json`), so nothing needs cutting by hand.
- Turn off other add-ons' windows (damage meters, quest helpers, bag add-ons) and close chat or
  use Hide Chat, unless chat is the point of the shot.
- A bright, open place in daylight: grass, a road or a town square. Avoid night, rain and busy
  crowds; a plain background makes the buttons stand out.
- The PlayStation or Xbox pictures (Help › Controller), the bar full, no empty slots in view.
- Nothing in development: no "Changes in dev" or `/fpad debug` lines, no test names.
- Take two or three of each; the best one is kept.

## The shot list

Ten shots, best first: CurseForge shows the first one largest. Each line says how to get there
in the game and what to have on screen.

| # | Title on the card | How to get it on screen |
| --- | --- | --- |
| 1 | Your Real Bar, Every Layer | Out in the world with a target, mid-cast: the bar, the cast ring on the crosshair, the target frame. |
| 2 | Bar Layouts | Interface › Bar › Bar Layout, step with Left / Right: one shot each of Gryphon Row, Classic and Cross Hotbar on the real bar (the list open on the first). |
| 3 | Quick Bind | `/fpad bind`, pick a face button, Choose Action, a spell in hand with the prompt tab under the box. |
| 4 | Rings | Hold a ring's button and point the stick at a slice (Paladin auras or blessings, or your own ring). |
| 5 | Peek Map | Put Peek Map (Special actions) on a button; in a zone with two or three tracked quests and the quest's blue area in view, hold it. |
| 6 | Interact Prompts | Walk up to a quest giver or a corpse to loot: the plate under the bar names the button. A second shot on a targeted player (Player Options). |
| 7 | Bags | Open the bag with Bags On The Side on, the pointer on an item, Triangle for the Item Menu, the tooltip beside the bag. |
| 8 | Hide Chat | Hide Chat on, a whisper toast showing (whisper yourself from a second character) and loot or money rows where chat was. |
| 9 | Keybindings | `/fpad` › Keybindings › Your Buttons, the pointer on a bound face button. |
| 10 | Customize Bar | `/fpad edit`, pick up the bar, Settings › Customize Bar, a group picked with its box showing. |

Cast ring and Edit Mode panel shots can go in later as close-ups (`zoom`) of shots 1 and 10.

## Framing

The raw shots and a `shots.json` go in one folder (in the project files:
`FamiliarPad/curseforge-shots/raw/`). Each entry:

```json
{"file": "bar.png", "title": "Your Real Bar, Every Layer",
 "subtitle": "Forever's own gamepad bar and look, with more you can bind",
 "crop": [0, 300, 1920, 780], "zoom": [880, 720, 290, 72], "zoom_side": "right", "zoom_scale": 2}
```

`crop` and `zoom` are optional. Then:

```
python -m pip install pillow
python tools/frame_shot.py path/to/raw/shots.json path/to/framed
python tools/frame_shot.py --one shot.png out.png "Title" "Subtitle"   # a single shot
```

The caption font is Friz Quadrata from the game's own `Fonts\FRIZQT__.TTF` (found by itself on
the default install path, or `--font`); it is never copied into the repo. Titles in Title Case,
short; the subtitle one line of plain words, as in the add-on's own text. Upload the framed PNGs
to CurseForge's Images tab with the title as the image's title.
