# What is known to be true in WoW Forever

How the game really behaves for a controller addon, each fact with where it came from. Read this
before building or fixing anything; add to it in the same commit as the fix that taught it.

How sure each fact is:

- **Seen**: seen in the game on the author's PC (his words, a screenshot, or his debug log).
- **File**: read in Blizzard's own interface files for the build (path and file id given). True
  of the code; how it behaves for an addon may still need seeing.
- **CF**: how Controller Forever does it, a working addon in Forever. Facts only, never its code.
- **Unseen**: built on a reading of the files, not yet seen working. Not a fact yet.

Game: 1.60.1 (the author's client 1.60.1.71346; files read at 1.60.1.71309), game type "camelot", a
modern client (the retail engine with Classic data).

## Where to look things up

| Source | What it is good for | How |
| --- | --- | --- |
| Blizzard's interface files for the exact build | What the game's own UI code does | `curl "https://wago.tools/api/casc/<file id>?version=1.60.1.71309"`; find ids with `https://wago.tools/api/files?search=<part of a path>&version=...` (`urllib` gets a 403, use curl) |
| Ketho/BlizzardInterfaceResources, branch `forever` | Lists of functions, events, CVars, atlases, strings | raw.githubusercontent.com |
| warcraft.wiki.gg | The engine's rules in prose: Secure Execution and Tainting, SecureActionButtonTemplate, Restricted environment, macro conditionals | Written for the retail game: the rules mostly hold, the function lists don't |
| Controller Forever (CurseForge id 1715514) | How a working addon does a thing in Forever | Download the zip, unzip, read. All Rights Reserved: facts only |
| ConsolePort (github.com/seblindfors/ConsolePort) | Screens and flow the author likes; needs the game's Gamepad mode OFF, so its input code doesn't apply | Artistic 2.0 |
| hated-wow MCP 0.6.1 (only on the author's PC) | Lint and TOC checks | Its Forever data is beta build 70009 and its function list doesn't cover Forever |
| The author's debug log | What happened in the game | Debug on, `/reload`, then `WTF\Account\<account>\SavedVariables\FamiliarPad.lua` |

The files say what the game's code does. They do not say what the engine lets an addon do
(taint, secret values, what a secure button may run). That is only known from the game, from a
working addon, or from this page.

Useful file ids: mainactionbarframe.lua 7050703, actionbarbutton.lua 7050709, pageunit.lua
7050710, actionbartemplates.xml 7050711, targetactionbars/ friendly 8419625, hostile 8419626,
shared 8419627, shortcuts 8419628, static override bar 8419629, classactionflyout.lua 8474101,
camelot/classspellflyout.lua 8484043, blizzard_gamepad bindings.xml 6188183, core.lua 6188365,
holdbindings.lua 6904397, framecontrolsmanager.lua 7375357, smart navigation utility 6188063,
restrictedframes.lua 7276835, gamepad settings 6225885, Edit Mode manager 7110239,
micro buttons xml 7465599, inputicontexture.lua 7009739, smart navigation securehelper.lua 8587058,
smartnavigation.lua 6188143, tooltipdatahandler.lua 5613055.

## Not yet known

- Whether `GameTooltip:SetSpellByID` is there in Forever (Choose Action's tooltip; guarded, a plain
  line shows if not), and the icons `INV_Misc_Note_01` and `INV_Jewelry_Ring_03` (its Macros and Rings tabs).
- Whether Quick Bind's full-screen frame holds the character still (left stick) and stops every
  pad button reaching the game.
- Whether L2 held makes L1 arrive as its own key (`/fpad wheeltest`).
- Whether `C_EditMode.SaveLayouts` from FamiliarPad saves cleanly.

- Why a ring stops the character (the author, 9 Dec, item 18). With Cast On: Stick Release nothing of
  FamiliarPad's takes the walking stick; no ring was opened in either log. Ring logging now says,
  at open and close, who has the sticks and how far the walking stick was pushed.
- Whether `C_GamepadTargeting.SetFilter` / `Enable` / `Disable` called by FamiliarPad itself work
  in a fight and draw the game's ring (Controller Forever reaches the same calls through the
  game's `GamepadTargetLogic`; `Core/Aim.lua` logs a refusal once), and whether the camera
  still turns with the stick while it runs (FamiliarPad rests it with the two camera speeds).
