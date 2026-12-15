-- New Rank Prompt's plate (Core/NewRank.lua has the finding and the swap; board RankSwapPrompt): the
-- prompts' shared plate (UI/PromptPlate.lua), second in the rank. The line: {bottom} "New Rank", the
-- spell and its new rank, the spell's own icon, then the quiet way out, {right} Not now; its 60 s drawn round the edge. While it is
-- the plate that shows, bare Cross and Circle are its own (ns.NewRankHold).

local _, ns = ...
local UI = ns.UI

UI.NewRankPrompt = UI.PromptPlate.New({
	kind = "newrank", frameName = "newrankprompt", tick = "NEWRANK_TICK",
	sample = { label = "New Rank", name = "Holy Light (Rank 4)", keys = "{bottom}", later = "{right} Not now",
		icon = 135981, newRank = true, sample = true },
	On = function() return ns.NewRankOn() end,
	Wanted = function() return ns.NewRankNow() end,
	Showing = function(on) ns.NewRankHold(on) end,
	Left = function() return ns.NewRankLeft() end, -- (its 60 s round the edge)
})
