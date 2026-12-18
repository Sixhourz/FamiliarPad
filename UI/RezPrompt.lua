-- Rez Prompt's plate (Core/Rez.lua has the pick and the press; board RezPrompt): the prompts' shared
-- plate (UI/PromptPlate.lua), first in the rank. The line: the rez's button, the spell's name, the
-- dead player's name, the spell's icon at the right end.

local _, ns = ...
local UI = ns.UI

UI.RezPrompt = UI.PromptPlate.New({
	kind = "rez", frameName = "rezprompt", tick = "REZ_TICK",
	sample = { label = "Redemption", name = "Aldric", layer = "LTRT", spot = "left",
		icon = "Interface\\Icons\\Spell_Holy_Resurrection", rez = true, sample = true },
	On = function() return ns.RezOn() end,
	Wanted = function() return ns.RezShown() end, -- (the watch's pick, Core/Rez.lua)
})
