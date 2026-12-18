-- Player Options Prompt's plate (Core/PlayerOptions.lua has the pick; board PlayerOptionsPrompt): the
-- prompts' shared plate (UI/PromptPlate.lua), last in the rank. The line: the button that runs the
-- game's Inspect, "Player Options", the target's name, the game's own Inspect picture at the right
-- end (crosshair_inspect_32, the one on its bare top face button).

local _, ns = ...
local UI = ns.UI

UI.OptionsPrompt = UI.PromptPlate.New({
	kind = "options", frameName = "optionsprompt", tick = "OPTIONS_TICK",
	sample = { label = "Player Options", name = "Aldric", layer = "", spot = "top",
		atlas = "crosshair_inspect_32", options = true, sample = true },
	On = function() return ns.OptionsOn() end,
	Wanted = function() return ns.OptionsShown() end, -- (the last look, Core/PlayerOptions.lua)
})
