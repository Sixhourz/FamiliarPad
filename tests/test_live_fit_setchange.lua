-- Live Preview, Interface › Set change (split from tests/test_live.lua, the overseer 13 Dec): the docked page fits
-- every screen in both views, and the docked window keeps off what it previews. Helpers: tests/shared_live.lua.

local L = Shared("live")
BeforeLoad = L.BeforeLoad
Run = L.PageFile("Interface", "Set Change", true)
