# Controller pictures

FamiliarPad's own drawings, made by `tools/draw_controllers.py` (its brush is `tools/controller_art.py`,
its file writer `tools/blp.py`). No maker's logo, name or picture is in them. Where each button sits on
each picture is printed by the same tool and kept in `ns.PICTURES` (`Core/Devices.lua`).

The Legion Go S and the Legion Go 2 have their buttons in different places, so each has a picture and a
choice of its own, its places read off Lenovo's guide to it (`docs/facts/controller-binds.md`). The
controllers' names are their makers'. Other controllers get a plain drawn body.

The screens show only the part of a picture from 32, 224 to 992, 896: the tool refuses a drawing that
leaves it.
