-- Live Preview, Camera and feel › Camera (split from tests/test_live.lua, the overseer 13 Dec): the docked page fits
-- every screen in both views. Helpers: tests/shared_live.lua.

local L = Shared("live")
BeforeLoad = L.BeforeLoad
Run = L.PageFile("Camera and feel", "Camera", false)
