-- Hide Chat with Forever Chat Toggle 0.14 loaded (the author, 12 Dec 5:09 PM CT: "Familiar pad takes
-- precedence ... as if it's basically using native"). 0.14 steps aside when FamiliarPad is loaded and
-- makes no button, so FamiliarPad's engine runs as if it were alone: its Chat Button is an Edit Mode
-- piece, Toggle Chat is its own, and Copy From Forever Chat Toggle still shows.

local toggles = 0

function BeforeLoad()
	MOCK.loadedAddOns.ForeverChatToggle = true
	CHAT_FRAMES = { "ChatFrame1" }
	ChatFrame1 = CreateFrame("Frame", nil, UIParent)
	ForeverChatToggle_Toggle = function() toggles = toggles + 1 end
end

function Run(ns)
	local CH = ns.ChatHide
	check(CH.OtherLoaded() and not CH.StandsDown(), "Forever Chat Toggle is loaded, but has stepped aside")
	check(CH.Running() and CH.button ~= nil, "FamiliarPad's engine runs, with its Chat Button")
	local piece
	for _, p in ipairs(ns.PIECES) do if p.id == "chatbutton" then piece = p end end
	check(piece ~= nil and piece:InUse(), "the Chat Button is a piece in Edit Mode")
	local inUse = false
	for _, p in ipairs(ns.PiecesInUse()) do if p.id == "chatbutton" then inUse = true end end
	check(inUse, "and Edit Mode lists it")

	SlashCmdList.FAMILIARPAD("chat toggle")
	equal(toggles, 0, "Toggle Chat is FamiliarPad's own, not Forever Chat Toggle's")
	check(CH.Hidden(), "it hides chat")
	SlashCmdList.FAMILIARPAD("chat toggle")

	ns.db.welcomed = true
	ns.UI.Open("Interface", "Chat")
	local rows = {}
	for _, row in ipairs(ns.UI.CurrentPage().rows) do rows[row.label] = row end
	check(not ns.UI.RowShown(rows["Forever Chat Toggle"]), "no Forever Chat Toggle: On line")
	check(ns.UI.RowShown(rows["Reveal While Typing"]), "the Hide Chat rows show")
	check(ns.UI.RowShown(rows["Copy From Forever Chat Toggle"]), "Copy From Forever Chat Toggle still shows")

	CHAT_FRAMES, ChatFrame1, ForeverChatToggle_Toggle = nil, nil, nil
end
