-- Hide Chat (Core/ChatHide): Forever Chat Toggle 0.13.1 inside FamiliarPad. Its own tests
-- (ForeverChatToggle tests/verify.py, commit 6c93039) ported case by case, each with its own words,
-- on FamiliarPad's stand-in for the game; the cases of its Settings pages, /fct reset, channels,
-- dragging and offsets and its debug window are gone with those parts (the spec's table of what
-- changes shape). The Activity Feed, toasts and the other sources are in test_chathide_feed.lua.
-- Then FamiliarPad's own: the Chat Keyboard is typing, Toggle Chat (special action, macro, ring
-- slice, /fpad chat), the Chat Button piece, and nothing hidden while Hide Chat is never used.

local made = {}
local function Global(name, frame)
	_G[name] = frame
	table.insert(made, name)
	return frame
end
local popups = 0
local GAME_POPUP

function BeforeLoad()
	CHAT_FRAMES = { "ChatFrame1" }
	NUM_CHAT_WINDOWS = 2
	Global("ChatFrame1", CreateFrame("Frame", nil, UIParent))
	Global("ChatFrame2", CreateFrame("Frame", nil, UIParent)):Hide()
	Global("ChatFrame1Tab", CreateFrame("Frame", nil, UIParent))
	Global("ChatFrame1ButtonFrame", CreateFrame("Frame", nil, UIParent))
	Global("QuickJoinToastButton", CreateFrame("Frame", nil, UIParent))
	Global("GeneralDockManager", CreateFrame("Frame", nil, UIParent))
	Global("ChatFrame1EditBox", CreateFrame("EditBox", nil, UIParent)):Hide()
	ChatEdit_ActivateChat = function(edit) edit:Show(); edit:SetFocus() end
	GAME_POPUP = function() popups = popups + 1 end
	GameEvent = { HandleAddonActionForbidden = function(_, _, addon) GAME_POPUP(addon) end }
end

function Run(ns)
	local CH = ns.ChatHide
	local driver = CH.driver
	check(driver ~= nil and CH.Running(), "Hide Chat starts at login when Forever Chat Toggle isn't loaded")
	local db = ns.db.chatHide
	db.chatFadeDuration = 0
	local function tick(s) MOCK.now = MOCK.now + s; driver.scripts.OnUpdate(driver, s) end
	local function cmd(s) CH.Command(s) end
	local function event(e, ...) driver.scripts.OnEvent(driver, e, ...) end
	local button = CH.button
	local function glow() return button.glow.vertexColor or {} end

	-- Promise 16: never used, nothing hidden.
	check(ChatFrame1:IsShown() and QuickJoinToastButton:IsShown() and ChatFrame1Tab:IsShown(), "never used: chat and its parts as the game has them")
	equal(#CH.Feed.model.rows + #CH.Toast.model.rows, 0, "never used: no feed row, no toast")
	equal(ns.char.chatHide.hidden, false, "shown at first")

	-- Forever Chat Toggle's first block: hide, show hooks, typing reveal, delays, combat.
	cmd('hide'); check(not ChatFrame1:IsShown(), "hide hides chat"); check(not QuickJoinToastButton:IsShown(), "and the social button")
	ChatFrame1:Show(); check(not ChatFrame1:IsShown(), 'show hook must suppress hidden chat')
	ChatEdit_ActivateChat(ChatFrame1EditBox)
	check(ChatFrame1:IsShown() and ChatFrame1EditBox:IsShown(), 'enter must reveal')
	tick(20); check(ChatFrame1:IsShown(), 'must stay while typing')
	ChatFrame1EditBox:Hide(); tick(.1); tick(2.9); check(ChatFrame1:IsShown(), "still shown before the delay")
	tick(.2); check(not ChatFrame1:IsShown(), 'must hide after delay')
	check(not ChatFrame2:IsShown(), 'inactive tab must not open')
	ChatEdit_ActivateChat(ChatFrame1EditBox); ChatFrame1EditBox:Hide(); tick(.1)
	ChatEdit_ActivateChat(ChatFrame1EditBox); tick(10); check(ChatFrame1:IsShown(), 'reentry cancels timer')
	cmd('show'); ChatFrame1EditBox:Hide(); tick(20); check(ChatFrame1:IsShown(), 'pin visible cancels timer')
	db.reveal = false; cmd('hide'); ChatEdit_ActivateChat(ChatFrame1EditBox)
	check(not ChatFrame1:IsShown() and not ChatFrame1EditBox:IsShown(), 'disabled reveal')
	cmd('show'); check(QuickJoinToastButton:IsShown(), "show brings the social button back")
	db.reveal = true; db.delay = .5
	cmd('hide'); ChatEdit_ActivateChat(ChatFrame1EditBox); ChatFrame1EditBox:Hide(); tick(.1); tick(.6)
	check(not ChatFrame1:IsShown(), 'custom delay')
	cmd('show'); QuickJoinToastButton.protected = true; MOCK.combat = true; cmd('hide')
	check(QuickJoinToastButton:IsShown(), 'protected frame deferred')
	MOCK.combat = false; event('PLAYER_REGEN_ENABLED'); check(not QuickJoinToastButton:IsShown(), "caught up after the fight")
	cmd('show'); check(QuickJoinToastButton:IsShown(), 'deferred frame restored')
	QuickJoinToastButton.protected = nil

	-- Per-source rule integration.
	local groupKind
	IsInGroup = function() return groupKind ~= nil end
	IsInRaid = function() return groupKind == 'raid' end
	ChatTypeInfo = { WHISPER = { r = .7, g = .1, b = .9 }, GUILD = { r = .1, g = .8, b = .2 }, OFFICER = { r = .2, g = .6, b = .3 }, CHANNEL4 = { r = .3, g = .4, b = .5 } }
	cmd('hide'); cmd('auto')
	db.rules.GUILD = { action = 'notify', glow = 'steady', refresh = false }
	event('CHAT_MSG_GUILD'); check(not ChatFrame1:IsShown(), "Glow Only keeps chat hidden"); equal(glow()[2], .8, "the button glows in the guild colour")
	cmd('show'); cmd('hide'); cmd('auto')
	db.rules.WHISPER = { action = 'temporary', glow = 'pulse', delay = 2, refresh = false }
	event('CHAT_MSG_WHISPER'); check(ChatFrame1:IsShown(), "a Reveal rule shows chat"); tick(1)
	event('CHAT_MSG_WHISPER'); tick(1.1); check(not ChatFrame1:IsShown(), 'no refresh expires')
	db.rules.WHISPER.refresh = true
	event('CHAT_MSG_WHISPER'); tick(1); event('CHAT_MSG_WHISPER'); tick(1.1)
	check(ChatFrame1:IsShown(), 'refresh extends'); tick(1); check(not ChatFrame1:IsShown(), "then it runs out")
	cmd('hide'); event('CHAT_MSG_WHISPER'); check(not ChatFrame1:IsShown(), 'manual hide wins')
	ChatEdit_ActivateChat(ChatFrame1EditBox); check(ChatFrame1:IsShown(), 'typing bypasses manual hide')
	ChatFrame1EditBox:Hide(); tick(1)
	cmd('auto'); db.rules['CHANNEL:mychannel'] = { action = 'notify', glow = 'pulse' }
	event('CHAT_MSG_CHANNEL', 'message', 'sender', 'lang', 'channel', 'target', 'flags', 0, 4, 'MyChannel')
	equal(glow()[1], .3, 'channel name policy and numbered color')
	db.rules['CHANNEL:mychannel'] = nil
	db.rules.party.action = 'keep'; groupKind = 'party'; event('GROUP_ROSTER_UPDATE'); check(ChatFrame1:IsShown(), "Join Party: Keep Shown")
	cmd('hide'); event('GROUP_ROSTER_UPDATE'); check(not ChatFrame1:IsShown(), "a hide in the group holds")
	groupKind = 'raid'; event('GROUP_ROSTER_UPDATE'); check(not ChatFrame1:IsShown(), 'conversion preserves override')
	groupKind = nil; event('GROUP_ROSTER_UPDATE'); check(not ChatFrame1:IsShown(), 'leave restores solo preference')
	db.rules.leave = { action = 'temporary', delay = 1, glow = 'default' }
	groupKind = 'party'; event('GROUP_ROSTER_UPDATE'); groupKind = nil; event('GROUP_ROSTER_UPDATE')
	check(ChatFrame1:IsShown(), 'leave override'); tick(1.1); check(not ChatFrame1:IsShown(), "and it runs out")

	-- Reported regression: change the public channel rule from Reveal back to Ignore.
	db.chatFadeDuration = 0
	GetChannelList = function() return 1, 'General - Test Zone', false end
	GetChannelName = function() return 1, 'General - Test Zone' end
	cmd('hide'); cmd('auto')
	db.rules.CHANNEL.action = 'temporary'; CH.SettingChanged('rules')
	event('CHAT_MSG_CHANNEL', 'message', 'sender', 'lang', '1. General - Test Zone', 'target', 'flags', 0, 1, 'General')
	check(ChatFrame1:IsShown(), 'public channel rule reveals')
	db.rules.CHANNEL.action = 'off'; CH.SettingChanged('rules'); tick(.1)
	check(not ChatFrame1:IsShown(), 'Ignore cancels active non-typing reveal')
	event('CHAT_MSG_CHANNEL', 'another', 'sender', 'lang', '1. General - Test Zone', 'target', 'flags', 0, 1, 'General')
	check(not ChatFrame1:IsShown(), 'Ignore applies immediately to subsequent channel messages')
	-- Merely showing a nonfocused edit box is not a typing reveal.
	ChatFrame1EditBox:Show(); check(not ChatFrame1:IsShown(), 'unfocused Show does not open chat'); tick(.1)
	check(not ChatFrame1EditBox:IsShown(), 'unfocused edit box stays concealed')
	ChatFrame1EditBox:Hide()
	-- Manual override toggle (Keep Chat Hidden).
	cmd('show'); tick(.1)
	CH.SetManualHidden(true); tick(.1)
	check(not ChatFrame1:IsShown() and CH.ManualHidden(), 'manual hide from Settings')
	CH.SetManualHidden(false); tick(.1)
	check(not CH.ManualHidden(), 'turning it off resumes automatic behavior')

	-- Fade interpolation, reversal, completion and baseline alpha restoration.
	local f = MOCK.guard.Own(CreateFrame('Frame')); f:SetAlpha(.8) -- (a frame of the test's, for the fade's own mechanics)
	local animator = CH.NewFade(function() return true end)
	animator:Start(f, false, .2, true); animator:Tick(.1)
	check(f:IsShown() and f:GetAlpha() > 0 and f:GetAlpha() < .8, 'fade-out interpolates before hiding')
	local midpoint = f:GetAlpha(); animator:Start(f, true, .2, true)
	equal(f:GetAlpha(), midpoint, 'reversal does not jump')
	animator:Tick(.2); check(f:IsShown() and f:GetAlpha() == .8, 'reversal restores original alpha')
	animator:Start(f, false, .2, true); animator:Tick(.2)
	check(not f:IsShown() and f:GetAlpha() == .8, 'fade completion hides and restores baseline')
	animator:Start(f, true, .2, true); check(f:IsShown() and f:GetAlpha() == 0, "a fade-in starts from nothing")
	animator:Tick(.2); equal(f:GetAlpha(), .8, "and ends at the baseline")
	-- A refused hide waits instead of being dropped.
	local blocked = true
	local waiting = CH.NewFade(function(_, show) return show or not blocked end)
	waiting:Start(f, true, 0, false); check(f:IsShown(), "shown")
	waiting.active[f] = { original = 1, start = 1, target = 0, show = false, time = 0, duration = .1, animate = false }
	waiting:Tick(.2); check(f:IsShown(), 'blocked hide waits')
	blocked = false; waiting:Tick(.2); check(not f:IsShown(), 'hide completes once allowed')
	-- Real addon fade path, including a reversal while hiding.
	db.chatFadeDuration = .2; cmd('show'); tick(.3); cmd('hide')
	check(ChatFrame1:IsShown(), 'hide defers until fade completes'); tick(.1)
	check(ChatFrame1:GetAlpha() > 0 and ChatFrame1:GetAlpha() < 1, "half faded")
	cmd('show'); tick(.3); check(ChatFrame1:IsShown() and ChatFrame1:GetAlpha() == 1, "reversed")
	cmd('hide'); tick(.3); check(not ChatFrame1:IsShown(), "hidden after the fade")
	-- Nested controls should inherit parent opacity once, and keep their own baseline.
	ChatFrame1Tab.parent = ChatFrame1; ChatFrame1Tab:SetAlpha(.7)
	cmd('show'); tick(.3); cmd('hide'); tick(.1)
	equal(ChatFrame1Tab:GetAlpha(), .7, 'child does not receive a second alpha multiplier')
	tick(.2); cmd('show'); tick(.3); equal(ChatFrame1Tab:GetAlpha(), .7, 'nested alpha preserved')
	ChatFrame1Tab.parent = UIParent
	-- The Settings panel defers hiding until it closes.
	SettingsPanel = CreateFrame('Frame')
	cmd('hide'); tick(.5); check(ChatFrame1:IsShown(), 'nothing is hidden while Settings is open')
	SettingsPanel:Hide(); tick(.1); tick(.3); check(not ChatFrame1:IsShown(), 'hide applies after Settings closes')
	SettingsPanel = nil; cmd('show'); tick(.3)
	-- A fade-out that is already running pauses while Settings is open.
	cmd('hide'); tick(.1)
	SettingsPanel = CreateFrame('Frame')
	tick(.3); check(ChatFrame1:IsShown(), 'running fade-out waits while Settings is open')
	SettingsPanel:Hide(); tick(.3); check(not ChatFrame1:IsShown(), 'fade-out finishes after Settings closes')
	SettingsPanel = nil; cmd('show'); tick(.3)

	-- Controller integration only reads Blizzard's controller state.
	local pad = true
	InputUtil = { IsGamepadUIEnabled = function() return pad end }
	local current
	local forbidden = function() error('Direct controller mutation is forbidden') end
	local fcm = { shownFrames = {} }
	for _, name in ipairs({ 'FrameShown', 'FrameHidden', 'FocusFrame', 'SuspendFrame', 'UnsuspendFrame', 'UnsuspendAllFrames', 'SetUIFocusState', 'HandlePopupShown', 'HandlePopupHide' }) do fcm[name] = forbidden end
	GamepadMode = { FrameControlsManager = fcm }
	SmartNavigation = { GetCurrentButton = function() return current end, IsShown = function() return true end,
		RefreshButtonGroups = forbidden, SelectTopLeftButton = forbidden }
	local gp = CH.Gamepad
	db.reveal = true; db.delay = .5; db.chatFadeDuration = 0
	-- (A focus loss while the game holds chat in its window list: still typing.)
	fcm.shownFrames = { ChatFrame1 }
	cmd('hide'); ChatEdit_ActivateChat(ChatFrame1EditBox); ChatFrame1EditBox:ClearFocus()
	tick(3); check(ChatFrame1:IsShown() and ChatFrame1EditBox:IsShown(), 'controller composition survives focus loss')
	pad = false; tick(3); check(ChatFrame1:IsShown(), 'composition survives interface-style change')
	ChatFrame1EditBox.scripts.OnEnterPressed(ChatFrame1EditBox); ChatFrame1EditBox:Hide(); fcm.shownFrames = {}; tick(.1); tick(1)
	check(not ChatFrame1:IsShown(), 'send releases composition and restarts hide timer')
	-- The author's log 16 Dec: marked at login, no focus, chat box still shown, chat out of the game's
	-- window list. The mark ends after a second, and the hide goes through.
	pad = true; cmd('show'); tick(.3)
	cmd('hide'); tick(.3)
	ChatFrame1EditBox:Show(); ChatEdit_ActivateChat(ChatFrame1EditBox); ChatFrame1EditBox:ClearFocus()
	tick(.5)
	check(ChatFrame1:IsShown() and gp.Composing(ChatFrame1EditBox), '(still typing for a moment)')
	tick(1); tick(1)
	check(not gp.Composing(ChatFrame1EditBox), 'a pad-opened chat box with no focus, chat out of the window list: no longer typing')
	tick(.5)
	check(not ChatFrame1:IsShown(), 'and the hide goes through')
	ChatFrame1EditBox:Hide(); cmd('show'); tick(.3)
	-- While chat has the controller's focus, hiding waits: it would run Blizzard's focus manager.
	pad = true; ChatEdit_ActivateChat(ChatFrame1EditBox); cmd('hide')
	check(ChatFrame1:IsShown() and gp.Composing(ChatFrame1EditBox), 'controller chat focus defers manual hide')
	tick(1); check(ChatFrame1:IsShown(), 'still waiting while typing')
	ChatFrame1EditBox:ClearFocus(); ChatFrame1EditBox.scripts.OnEnterPressed(ChatFrame1EditBox); ChatFrame1EditBox:Hide(); tick(.1)
	check(not ChatFrame1:IsShown(), 'manual hide applies once chat focus ends')
	ChatFrame1EditBox:Show(); gp.BeginComposition(ChatFrame1EditBox)
	ChatFrame1EditBox.scripts.OnEscapePressed(ChatFrame1EditBox)
	check(not gp.Composing(ChatFrame1EditBox), 'cancel ends composition'); ChatFrame1EditBox:Hide()
	cmd('show'); tick(.1); fcm.shownFrames = { ChatFrame1 }
	cmd('hide'); tick(.5); check(ChatFrame1:IsShown(), 'chat tracked by the focus manager is not hidden')
	fcm.shownFrames = {}; tick(.1); check(not ChatFrame1:IsShown(), 'hidden once the focus manager releases chat')
	db.reveal = false; ChatEdit_ActivateChat(ChatFrame1EditBox)
	check(not ChatFrame1:IsShown() and ChatFrame1EditBox:HasFocus(), 'controller typing with reveal off leaves the edit box alone')
	ChatFrame1EditBox:ClearFocus(); ChatFrame1EditBox:Hide(); db.reveal = true
	local focusedChild = CreateFrame('Button', nil, ChatFrame1)
	current = focusedChild; check(gp.Focused(ChatFrame1), 'focus checks descendants')
	db.pauseReading = true; cmd('hide'); ChatEdit_ActivateChat(ChatFrame1EditBox); ChatFrame1EditBox:ClearFocus(); ChatFrame1EditBox:Hide()
	tick(3); check(ChatFrame1:IsShown(), 'controller chat focus pauses auto-hide')
	current = nil; tick(.1); tick(1); check(not ChatFrame1:IsShown(), 'leaving chat focus restarts timer')
	current = button; db.fade = true; db.opacity = 1; db.fadeOpacity = .2
	tick(.1); equal(button:GetAlpha(), 1, 'focused toggle does not fade')
	current = nil; tick(.1); equal(button:GetAlpha(), .2, 'unfocused toggle fades')
	db.fade = false
	current = setmetatable({}, { __index = function() error('forbidden object') end })
	equal(gp.Focused(ChatFrame1), false, 'unreadable controller buttons are ignored'); current = nil
	-- Read-only watch for Blizzard's circular suspend chain.
	local a, b = {}, {}
	a.unsuspendToFrame = b; fcm.topSuspendedFrame = a
	check(not gp.SuspendLoop(), 'a linear chain is fine')
	b.unsuspendToFrame = a
	check(gp.SuspendLoop(), 'circular suspend chain detected')
	MOCK.ClearPrinted()
	cmd('hide'); tick(1.1)
	check(ChatFrame1:IsShown() and MOCK.Printed():find('/reload', 1, true) ~= nil, 'loop warning reveals chat and asks for /reload')
	fcm.topSuspendedFrame = nil; tick(25); tick(.1)
	check(not ChatFrame1:IsShown(), 'warning reveal expires')

	-- Blizzard's blocked-action popup: normal without a controller, skipped with one.
	pad = false
	GameEvent.HandleAddonActionForbidden(nil, 'ADDON_ACTION_FORBIDDEN', 'SomeAddon'); equal(popups, 1, 'popup shown without the controller UI')
	pad = true; MOCK.ClearPrinted()
	GameEvent.HandleAddonActionForbidden(nil, 'ADDON_ACTION_FORBIDDEN', 'SomeAddon')
	check(popups == 1 and MOCK.Printed():find('pop-up was skipped', 1, true) ~= nil, 'popup skipped and announced with the controller UI')
	GameEvent.HandleAddonActionForbidden(nil, 'ADDON_ACTION_FORBIDDEN', 'Other')
	equal(select(2, MOCK.Printed():gsub('pop%-up was skipped', '')), 1, "one line, not one per block")

	-- Isolated model: independent delays, keep visible, disabled rules, reading pause.
	local d = { hidden = true, reveal = true, delay = 3, rules = {
		GUILD = { action = 'temporary', delay = 8, refresh = false, glow = 'steady' },
		WHISPER = { action = 'keep', glow = 'pulse' }, OFFICER = { action = 'off', glow = 'pulse' },
		party = { action = 'keep' }, raid = { action = 'keep' }, invite = { action = 'temporary' }, leave = { action = 'restore' } } }
	local m = CH.State.New(d)
	m:Message('guild', 0, 'GUILD'); m:Tick(4, false, false); check(not m:Hidden(), "a Reveal shows"); m:Tick(9, false, false); check(m:Hidden(), "for its own time")
	m:Message('guild', 10, 'GUILD'); m:Tick(20, false, true); m:Tick(21, false, false); m:Tick(28, false, false); check(not m:Hidden(), "reading pauses it")
	m:Tick(30, false, false); check(m:Hidden(), "then it runs out")
	m:Message('guild', 31, 'OFFICER'); check(m:Hidden(), 'off ignores')
	m:Message('whisper', 32, 'WHISPER'); m:Tick(100, false, false); check(not m:Hidden(), 'keep')
	m:Manual(true); m:Message('whisper', 101, 'WHISPER'); check(m:Hidden() and m.notice, 'manual wins with glow')
	m:Resume(102); m:Invite(103); m:Manual(true); m:CancelInvite(104); m:Group('party', 105); check(m:Hidden(), 'cancel before join')
	m:Group(nil, 106); m:Group('party', 107); check(not m:Hidden(), 'new session')
	local migrated = { hidden = true, delay = 3, whisperMode = 'notify', partyMode = 'keep', raidMode = 'keep', inviteMode = 'temporary', notify_whisper = true, notify_guild = false }
	CH.InitRules(migrated); check(migrated.rules.GUILD.action == 'off' and migrated.rules.WHISPER.action == 'notify', "rules from the old switches")
	migrated.rules.GUILD.delay = 11; CH.InitRules(migrated); equal(migrated.rules.GUILD.delay, 11, 'idempotent migration')
	equal(CH.ChannelKey('MyChannel'), CH.ChannelKey('mychannel'), 'stable channel identity')
	local overlap = CH.State.New(d)
	overlap:Message('guild', 0, 'GUILD'); overlap:Message('whisper', 1, 'WHISPER'); overlap:Tick(20, false, false)
	check(not overlap:Hidden(), 'keep source promotes temporary reveal')

	InputUtil = nil; GamepadMode = nil; SmartNavigation = nil
	check(not gp.Enabled() and not gp.Focused(ChatFrame1) and not gp.Managed(ChatFrame1) and not gp.SuspendLoop(), 'missing native APIs degrade safely')

	-------------------------------------------------------------------------
	-- FamiliarPad's own.
	db.chatFadeDuration = 0; db.delay = 3; cmd('show'); tick(.1)

	-- The Chat Keyboard is typing: opening it shows chat at once; it holds chat while open.
	cmd('hide'); tick(.1); check(not ChatFrame1:IsShown(), "hidden")
	ns.UI.Chat.Open()
	check(ChatFrame1:IsShown(), "opening the Chat Keyboard shows chat (promise 3)")
	tick(10); check(ChatFrame1:IsShown(), "and holds it while the keyboard is open")
	ns.UI.Chat.Close(); tick(.1); tick(2.8); check(ChatFrame1:IsShown(), "Show For after it closes")
	tick(.3); check(not ChatFrame1:IsShown(), "then hidden again")
	-- Asking for a name on the keyboard isn't chat.
	ns.UI.Chat.Ask("Name", nil, "", 20, function() end); tick(.1)
	check(not ChatFrame1:IsShown(), "the keyboard asking for a name doesn't show chat")
	ns.UI.Chat.Close()
	-- Reveal While Typing off: the keyboard leaves chat hidden.
	db.reveal = false; ns.UI.Chat.Open(); tick(.1); check(not ChatFrame1:IsShown(), "Reveal While Typing off: chat stays hidden")
	ns.UI.Chat.Close(); db.reveal = true

	-- /fpad chat: bare opens the keyboard; the words are Hide Chat's.
	cmd('show'); tick(.1)
	SlashCmdList.FAMILIARPAD("chat toggle"); check(not ChatFrame1:IsShown() and not ns.UI.Chat.Frame():IsShown(), "/fpad chat toggle hides, no keyboard")
	SlashCmdList.FAMILIARPAD("chat toggle"); check(ChatFrame1:IsShown(), "and shows again")
	SlashCmdList.FAMILIARPAD("chat"); check(ns.UI.Chat.Frame():IsShown(), "bare /fpad chat still opens the Chat Keyboard")
	ns.UI.Chat.Close()

	-- Toggle Chat: a special action, usable in a fight, its macro /fpad chat toggle.
	local entry
	for _, special in ipairs(ns.SPECIAL_ACTIONS) do
		if special.action.name == "TOGGLECHAT" then entry = special end
	end
	check(entry ~= nil and entry.group == "Everyday" and entry.which == "combat", "Toggle Chat is in Special actions, Everyday, in a fight too")
	equal(ns.SpecialMacro("TOGGLECHAT"), "/fpad chat toggle", "its macro")
	MOCK.combat = true
	SlashCmdList.FAMILIARPAD("chat toggle"); check(not ChatFrame1:IsShown(), "it works in a fight (promise 1)")
	SlashCmdList.FAMILIARPAD("chat toggle"); check(ChatFrame1:IsShown(), "both ways")
	MOCK.combat = false; event('PLAYER_REGEN_ENABLED')

	-- The ring slice's name says what the press will do.
	local slice = ns.MainMenu.PageSlices(3)[6]
	equal(slice.Text(), "Hide Chat", "chat shown: the slice reads Hide Chat")
	cmd('hide'); equal(slice.Text(), "Show Chat", "chat hidden: Show Chat")
	cmd('show')

	-- The Chat Button: crossed out while hidden, a click toggles, its tooltip is labelled.
	cmd('hide'); check(button.off:IsShown(), "crossed out while hidden")
	button.scripts.OnClick(button, "LeftButton"); check(ChatFrame1:IsShown() and not button.off:IsShown(), "a left click shows chat")
	button.scripts.OnEnter(button)
	contains(table.concat(GameTooltip.lines, "\n"), "Chat: Shown", "tooltip: Chat: Shown")
	button.scripts.OnLeave(button)
	local piece
	for _, p in ipairs(ns.PIECES) do if p.id == "chatbutton" then piece = p end end
	check(piece ~= nil and piece:InUse(), "the Chat Button is an Edit Mode piece while Hide Chat runs")
	local x, y = piece:Get()
	check(x == -280 and y == -180, "at Forever Chat Toggle's place at first: 280 left, 180 below the middle")
	piece:Set(100, 50); equal(button.points.CENTER and button.points.CENTER[3], 100, "Set places the button")
	piece.scale.set(1.5); equal(button.scale, 1.5, "Scale sizes it")
	piece:Reset(); check(ns.db.chatHide.at == nil and ns.db.chatHide.scale == 1, "Reset: back to its place and size")

	-- Saved where it belongs: hidden per character, settings with the account.
	cmd('hide'); equal(ns.char.chatHide.hidden, true, "the solo choice is the character's"); equal(ns.db.chatHide.hidden, nil, "not the account's")
	cmd('show')

	-- Reset: Forever Chat Toggle's defaults, the same tables kept.
	local rules = ns.db.chatHide.rules
	db.delay = 22; rules.GUILD.toast = true
	CH.ResetDefaults()
	check(ns.db.chatHide.delay == 3 and ns.db.chatHide.rules.GUILD.toast == false and ns.db.chatHide.rules.party.action == 'keep', "defaults restored")

	-- The game's Gamepad mode off (the author, 14 Dec "Everything off"): chat shows by the engine's own
	-- reveal, the choice to hide is kept, the Chat Button goes, nothing ticks; on again, hidden again.
	local function run(seconds)
		for _ = 1, math.floor(seconds / 0.05 + 0.5) do
			MOCK.now = MOCK.now + 0.05
			if driver.scripts.OnUpdate then driver.scripts.OnUpdate(driver, 0.05) end
		end
	end
	cmd('hide'); run(0.2)
	check(not ChatFrame1:IsShown() and button:IsShown(), "(hidden, the Chat Button up)")
	MOCK.GamepadMode(false)
	run(0.2)
	check(ChatFrame1:IsShown() and ChatFrame1Tab:IsShown() and QuickJoinToastButton:IsShown(), "Gamepad mode off: chat shows")
	check(not button:IsShown(), "the Chat Button goes")
	equal(ns.char.chatHide.hidden, true, "the choice to hide is kept")
	run(1.2)
	check(driver.scripts.OnUpdate == nil, "nothing ticks once chat shows")
	check(next(driver.events) == nil and next(CH.Feed.listener.events) == nil, "and the engine and the feed hear no event")
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("chat hide")
	SlashCmdList.FAMILIARPAD("chat toggle")
	CH.Toggle()
	check(ChatFrame1:IsShown(), "/fpad chat hide, toggle and Toggle Chat hide nothing")
	contains(MOCK.Printed(), "off while the game's Gamepad mode is off", "and say why")
	event('CHAT_MSG_WHISPER', 'psst', 'Friend-Realm')
	check(ChatFrame1:IsShown() and #CH.Toast.model.rows == 0, "a whisper: no toast, chat as it is")
	MOCK.GamepadMode(true)
	run(0.2)
	check(not ChatFrame1:IsShown() and button:IsShown(), "Gamepad mode on: hidden again, the Chat Button back")
	check(driver.events.CHAT_MSG_WHISPER and next(CH.Feed.listener.events) ~= nil, "their events heard again")
	QuickJoinToastButton.protected = true
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	run(0.2)
	check(ChatFrame1:IsShown(), "off in a fight: chat shows at once")
	check(not QuickJoinToastButton:IsShown(), "(a protected one can't in a fight)")
	run(1.5)
	MOCK.LeaveCombat()
	run(0.2)
	check(QuickJoinToastButton:IsShown(), "Gamepad mode off in a fight: a protected chat frame shows at the fight's end")
	run(1.2)
	check(driver.scripts.OnUpdate == nil, "and then nothing ticks")
	QuickJoinToastButton.protected = nil
	MOCK.GamepadMode(true)
	run(0.2)

	-- Asleep past its settle, chat opened to type and closed: on again, as before (the engine's hooks
	-- still run while asleep, and leave nothing half done).
	MOCK.GamepadMode(false)
	run(2)
	check(driver.scripts.OnUpdate == nil, "(asleep, nothing ticks)")
	ChatEdit_ActivateChat(ChatFrame1EditBox); ChatFrame1EditBox:ClearFocus(); ChatFrame1EditBox:Hide()
	MOCK.GamepadMode(true)
	run(db.delay + 1.5)
	check(not ChatFrame1:IsShown(), "typed while asleep, Gamepad mode on: chat hides again as before")
	check(not CH.Fading(), "no fade left running")
	check(next(CH.model.leases) == nil, "and no reveal left")

	-- Asleep in a group with a hide held: the session is kept for a reload, as at a logout (the engine
	-- hears no logout while asleep); awake again in the same session, there's nothing to restore.
	groupKind = 'party'; event('GROUP_ROSTER_UPDATE'); cmd('hide'); run(0.2)
	MOCK.GamepadMode(false)
	local session = ns.char.chatHide.session
	check(session and session.group == 'party' and session.override == true, "Gamepad mode off in a group: the group's hide kept for a reload")
	MOCK.GamepadMode(true)
	run(0.2)
	equal(ns.char.chatHide.session, nil, "on again: nothing left to restore")
	check(not ChatFrame1:IsShown(), "(the hide held: chat hidden)"); equal(CH.model.override, true, "(the hide held: override)")
	groupKind = nil; event('GROUP_ROSTER_UPDATE')
	cmd('show'); run(0.2)

	for _, name in ipairs(made) do _G[name] = nil end
	CHAT_FRAMES, NUM_CHAT_WINDOWS, ChatEdit_ActivateChat, GameEvent = nil, nil, nil, nil
	IsInGroup, IsInRaid, ChatTypeInfo, GetChannelList, GetChannelName = nil, nil, nil, nil, nil
end
