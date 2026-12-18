-- New Rank Prompt's plate (Core/NewRank.lua has the finding and the swap; board RankSwapPrompt): the
-- prompts' shared plate (UI/PromptPlate.lua), second in the rank. The line: {bottom} "New Rank", the
-- spell and its new rank, the spell's own icon, then the quiet way out, {right} Not now; its 60 s drawn round the edge. While it is
-- the plate that shows, bare Cross and Circle are its own (ns.NewRankHold). New Spell Prompt shows on it too,
-- after any rank: "{bottom} Bind New Spell: Consecration" (Core/NewRank.lua, N1 to N6).

local _, ns = ...
local UI = ns.UI

UI.NewRankPrompt = UI.PromptPlate.New({
	kind = "newrank", frameName = "newrankprompt", tick = "NEWRANK_TICK",
	sample = { label = "New Rank", name = "Holy Light (Rank 4)", keys = "{bottom}", later = "{right} Not now",
		icon = 135981, newRank = true, sample = true },
	On = function() return ns.NewRankOn() or ns.NewSpellOn() end, -- (New Spell Prompt shares it: Core/NewRank.lua)
	Wanted = function() return ns.NewRankNow() end,
	Showing = function(on) ns.NewRankHold(on) end,
	Left = function() return ns.NewRankLeft() end, -- (its 60 s round the edge)
})
-- (The Interact page's Live Preview of New Spell Prompt: the same plate with a new spell's line.)
UI.NewRankPrompt.SPELL_SAMPLE = { label = "Bind New Spell", name = "Consecration", keys = "{bottom}",
	later = "{right} Not now", icon = 135926, newSpell = true, sample = true }
