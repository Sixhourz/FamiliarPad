-- Hide Chat with Forever Chat Toggle itself loaded (spec promise 14): FamiliarPad's engine never
-- starts (no frame, no hook, no feed, no toast, no Chat Button, no popup guard), and Toggle Chat,
-- the ring slice and /fpad chat toggle drive Forever Chat Toggle's own toggle.

local toggles, slashes = 0, {}
local activate, popup

function BeforeLoad()
	MOCK.loadedAddOns.ForeverChatToggle = true
	CHAT_FRAMES = { "ChatFrame1" }
	ChatFrame1 = CreateFrame("Frame", nil, UIParent)
	activate = function(edit) edit:Show() end
	ChatEdit_ActivateChat = activate
	popup = function() end
	GameEvent = { HandleAddonActionForbidden = popup }
	ForeverChatToggle_Toggle = function() toggles = toggles + 1 end
	SlashCmdList.FOREVERCHATTOGGLE = function(text) table.insert(slashes, text) end
end

function Run(ns)
	local CH = ns.ChatHide
	check(CH.StandsDown(), "Forever Chat Toggle is loaded")
	check(not CH.Running() and CH.driver == nil and CH.button == nil, "no engine, no driver frame, no Chat Button")
	check(CH.Feed.holder == nil and CH.Toast.holder == nil and CH.Feed.listener == nil, "no Activity Feed, no toasts")
	check(ChatEdit_ActivateChat == activate, "the game's chat box is not hooked")
	check(GameEvent.HandleAddonActionForbidden == popup, "no popup guard of FamiliarPad's (Forever Chat Toggle has its own)")
	local piece
	for _, p in ipairs(ns.PIECES) do if p.id == "chatbutton" then piece = p end end
	check(piece ~= nil and not piece:InUse(), "the Chat Button piece is not in Edit Mode")

	SlashCmdList.FAMILIARPAD("chat toggle")
	equal(toggles, 1, "Toggle Chat calls Forever Chat Toggle's toggle")
	SlashCmdList.FAMILIARPAD("chat hide")
	SlashCmdList.FAMILIARPAD("chat feedtest")
	equal(table.concat(slashes, ","), "hide,feed test", "the other words go to /fct")
	check(ChatFrame1:IsShown(), "FamiliarPad hid nothing")
	equal(ns.MainMenu.PageSlices(3)[6].Text(), "Hide Chat", "the ring slice reads Hide Chat")

	CHAT_FRAMES, ChatFrame1, ChatEdit_ActivateChat, GameEvent, ForeverChatToggle_Toggle = nil, nil, nil, nil, nil
	SlashCmdList.FOREVERCHATTOGGLE = nil
end
