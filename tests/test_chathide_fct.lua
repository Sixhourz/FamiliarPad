-- Hide Chat with an older Forever Chat Toggle (before 0.14) loaded and running its own engine, its
-- button made (spec promise 14): FamiliarPad's engine never
-- starts (no frame, no hook, no feed, no toast, no Chat Button, no popup guard), and Toggle Chat,
-- the ring slice and /fpad chat toggle drive Forever Chat Toggle's own toggle.

local toggles, slashes = 0, {}
local activate, popup

function BeforeLoad()
	MOCK.loadedAddOns.ForeverChatToggle = true
	ForeverChatToggleButton = CreateFrame("Button", nil, UIParent) -- (0.13 makes it at its ADDON_LOADED)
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

	-- Interface › Chat says so, and Copy From Forever Chat Toggle brings this character's settings.
	ns.db.welcomed = true
	ForeverChatToggleDB = { delay = 7, glowStyle = "steady", x = 400, y = 90, size = 50, hidden = true, toastLife = 11,
		rules = { PARTY = { action = "temporary", glow = "pulse", refresh = true, toast = false, delay = 4 } },
		feed = { life = 9, rows = 4, sources = { quests = { enabled = true, show = "accepted" } } } }
	ns.UI.Open("Interface", "Chat")
	local page = ns.UI.CurrentPage()
	local rows = {}
	for _, row in ipairs(page.rows) do rows[row.label] = row end
	check(ns.UI.RowShown(rows["Forever Chat Toggle"]) and rows["Forever Chat Toggle"].get() == "On", "Forever Chat Toggle: On")
	check(ns.UI.RowShown(rows["Hide Chat"]) and rows["Hide Chat"].get() == "Off while it is on", "Hide Chat: Off while it is on")
	check(not ns.UI.RowShown(rows["Reveal While Typing"]), "in place of the Hide Chat rows")
	check(ns.UI.RowShown(rows["Copy From Forever Chat Toggle"]), "Copy From Forever Chat Toggle shows")
	rows["Copy From Forever Chat Toggle"].open()
	local box = ns.UI.ConfirmFrame()
	check(box and box:IsShown(), "it asks first")
	ns.UI.Pad("dright")
	ns.UI.Pad("bottom")
	local settings = ns.ChatHide.Settings()
	equal(settings.delay, 7, "Show For copied")
	equal(settings.glowStyle, "steady", "Glow copied")
	equal(settings.toastLife, 11, "Toast Time copied")
	equal(settings.rules.PARTY.action, "temporary", "a rule copied")
	equal(settings.rules.PARTY.delay, 4, "with its own time")
	equal(settings.rules.WHISPER.action, "notify", "rules it lacks get FamiliarPad's defaults")
	equal(settings.feed.life, 9, "the feed's time copied")
	equal(settings.feed.sources.quests.show, "accepted", "a feed option copied")
	equal(settings.feed.sources.items.enabled, true, "feed sources it lacks start on")
	check(settings.x == nil and settings.size == nil and settings.at == nil, "the button's place and size are not copied")
	equal(ns.char.chatHide.hidden, false, "nor its hidden choice")
	ns.UI.ChatRulesPage.back = page
	rows["Chat Rules"].open()
	local party
	for _, row in ipairs(ns.UI.CurrentPage().rows) do if row.label == "Party" then party = row end end
	equal(ns.UI.RowValue(party), "Reveal · Pulse · Off · 4 s · On", "Chat Rules shows the copied rule, its 4 s choosable")
	ForeverChatToggleDB = nil

	CHAT_FRAMES, ChatFrame1, ChatEdit_ActivateChat, GameEvent, ForeverChatToggle_Toggle = nil, nil, nil, nil, nil
	ForeverChatToggleButton = nil
	SlashCmdList.FOREVERCHATTOGGLE = nil
end
