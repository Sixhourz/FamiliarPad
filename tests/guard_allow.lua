-- What the engine's write guard (ForeverTwin engine/guard.lua) catches in FamiliarPad's code today. Each entry
-- is per file and target. Allow: covered by a written rule or a Seen / CF fact, named in its reason.
-- Undecided: reported to the overseer of the restructure, not ruled on yet; it passes, and the list only shrinks.
-- (file, "write" | "call", field / function / method, target: a Lua pattern of the game table's label, reason)
local Allow, Undecided = MOCK.guard.Allow, MOCK.guard.Undecided

-- Hide Chat (Core/ChatHide, Forever Chat Toggle's engine): CLAUDE.md rule 11's one written exception (the author,
-- 12 Dec 1:23 AM CT) hides and shows the game's chat frames with Hide() / Show(), with all of its guards.
local CHAT = { "ChatFrame%d+", "ChatFrame%d+ButtonFrame", "ChatFrame%d+Tab", "ChatFrame%d+EditBox", "GeneralDockManager",
	"QuickJoinToastButton" }
for _, file in ipairs({ "Core/ChatHide/Engine.lua", "Core/ChatHide/Fade.lua" }) do
	for _, target in ipairs(CHAT) do
		Allow(file, "call", "Hide", target, "CLAUDE.md rule 11's written exception: Hide Chat hides the game's chat frames")
		Allow(file, "call", "Show", target, "CLAUDE.md rule 11's written exception: Hide Chat shows the game's chat frames")
	end
end
-- (The overseer's ruling, 12 Dec.) Hide Chat's guard against the "AddOn blocked" pop-up loop replaces the game's
-- GameEvent.HandleAddonActionForbidden: rule 11's exception and facts/chat.md, "The 'AddOn blocked' pop-up loop".
Allow("Core/ChatHide/Engine.lua", "write", "HandleAddonActionForbidden", "GameEvent",
	"CLAUDE.md rule 11's written exception; docs/facts/chat.md, the AddOn blocked pop-up loop")
-- (The overseer's ruling, 12 Dec.) Switching off the game's class button hides its two class action slots: CF,
-- Controller Forever's way (facts/controller-interact.md, "Switching off the game's class button"). Unseen.
for _, side in ipairs({ "Left", "Right" }) do
	Allow("Core/Targeting.lua", "call", "Hide", ".*%.PageUnit%." .. side .. "ClassAction",
		"CF, unseen: Switching off the game's class button (facts/controller-interact.md)")
end

-- (The overseer's ruling, 12 Dec.) The rank on the name line of an action's tooltip (the author, 11 Dec): GameTooltip
-- is the game's shared tooltip, drawn into by its owner, and FamiliarPad touches that one line only while its own
-- control owns the tip. Widget calls only (SetText and SetTextColor aren't guarded; Show, Hide are). Unseen.
for _, method in ipairs({ "Show", "Hide" }) do
	Allow("UI/Flyout.lua", "call", method, "GameTooltipTextRight1",
		"GameTooltip is the game's shared tooltip, drawn into by its owner; only while FamiliarPad's control owns it. Unseen")
end

-- Caught, undecided (reported to the overseer, 12 Dec). Ruled NOT allowed: stays here until the Fixes lane's fix
-- (a side table keyed by the plate) lands, then comes out in the next commit.
Undecided("Core/QuestMarks.lua", "write", "padlineMarks", "UIParent%.<child>",
	"writes a field onto the game's nameplate frame")
Undecided("Core/QuestMarks.lua", "write", "padlineUnit", "UIParent%.<child>",
	"writes a field onto the game's nameplate frame")
