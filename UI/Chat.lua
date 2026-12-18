-- The chat keyboard, in the middle of the screen. The game's chat window stays where it is.
--   D-pad moves on the keys · A types the key · X deletes · Y space · LB / RB move the cursor
--   L3 Shift · LT / RT channel · Menu sends · B closes · View quick chat (phrases and people)
-- Up from the top row of keys reaches the suggestions; A puts the word in.
-- Above the text box: the last two lines of the channel you're typing in.
--
-- Text starting with "/" is a slash command: it runs through FamiliarPadChatRun, a secure macro
-- button that every pad key is bound to while the keyboard is open out of a fight (UI.PadKeys);
-- Menu's press sets its macro in PreClick and then runs it. A fight closes it; Quick Chat's
-- ring works in one.
--
-- Chat.Ask(title, note, text, most, done): the same keyboard asks for a name (Rename a ring):
-- no channels, Options is Done, Circle leaves it unchanged. It sits above FamiliarPad's window
-- (the author, 11 Dec: the paste box for Rename was drawn behind the ring cards).

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local Chat = {}
-- Its part and screen (Core/Lifecycle.lua): the keyboard is refused while off and in a fight (Quick
-- Chat's ring works in one), and closed as a fight starts; every pad key the keyboard's while it shows.
local part = ns.Part("Chat")
local screen
UI.Chat = Chat

-- (The keys are UI.Keyboard, the same keyboard as Search's; rule 9, redesign group 5.)
local KEYS = UI.KEYBOARD_KEYS
local SHIFTED = { ["1"] = "!", ["2"] = "@", ["3"] = "#", ["4"] = "$", ["5"] = "%", ["6"] = "^", ["7"] = "&",
	["8"] = "*", ["9"] = "(", ["0"] = ")", ["'"] = "\"", [","] = ";", ["."] = ":", ["?"] = "/" }
local W, H = 780, 440
local KEY_W, KEY_H, KEY_GAP = 60, 42, 6

local frame, run
local state = { text = "", cursor = 0, row = 2, col = 1, shift = true, channel = "SAY", target = nil, quick = nil }

local function ChannelColor(chatType)
	local info = ChatTypeInfo and ChatTypeInfo[chatType]
	if info and info.r then
		return ("|cff%02x%02x%02x"):format(info.r * 255, info.g * 255, info.b * 255)
	end
	return "|cffe6e8eb"
end

local function KeyText(key)
	if state.shift then
		return SHIFTED[key] or key:upper()
	end
	return key
end

-- The word being typed (the letters just before the cursor).
local function Partial()
	return state.text:sub(1, state.cursor):match("([%a']+)$") or ""
end

local function Suggestions()
	if state.ask or not ns.db.chat.suggest then
		return {}
	end
	return ns.ChatSuggestions(Partial())
end

local function Hints()
	local list
	if state.ask then
		list = { { "bottom", "Type" }, { "right", "Back" }, { "left", "Delete" }, { "top", "Space" },
			{ "lbrb", "Cursor" }, { "menu", "Done" } }
	elseif state.quick then
		-- (Invite only on a person: on a phrase Triangle does nothing, so it isn't shown. Redraw, 10 Dec.)
		local people = state.quick.side == "people"
		list = { { "bottom", people and "Whisper" or "Send" }, { "right", "Back" }, { "dpad", "Move" }, { "view", "Keyboard" } }
		if people then
			table.insert(list, { "top", "Invite" })
		end
	else
		-- (Circle is Back in every piece. Options sends: every other button types, deletes, moves
		-- the cursor or picks the channel while typing; a written exception on the Style board.)
		list = { { "bottom", "Type" }, { "right", "Back" }, { "left", "Delete" }, { "top", "Space" },
			{ "lbrb", "Cursor" }, { "ltrt", "Channel" }, { "menu", "Send" }, { "view", "Quick Chat" } }
	end
	-- (Asking over the window, its hints take clicks as the window's do: the mouse, promise 1.)
	frame.hints.press = state.ask and function(spot) UI.Mouse.Press(spot) end or nil
	UI.PieceHints(frame.hints, frame.hintTexts, list)
end

-- The phrases and people for quick chat.
local function QuickLists()
	local phrases = {}
	local ring = ns.char.rings[ns.QUICK_CHAT_RING]
	for _, slice in ipairs(ring and ring.slices or {}) do
		if slice.kind == "chat" and slice.text:find("^/fpad say ") then
			table.insert(phrases, { name = slice.name, text = slice.text:gsub("^/fpad say ", "") })
		end
	end
	local people, seen = {}, {}
	for _, person in ipairs(ns.chat.people) do
		seen[person.name] = true
		table.insert(people, person)
	end
	for index = 1, 4 do
		local name = ns.Ask("UnitName", "party" .. index)
		if name and not seen[name] then
			table.insert(people, { name = name, how = CHAT_MSG_PARTY or "Party" })
		end
	end
	return phrases, people
end

function Chat.Refresh()
	if not frame or not frame:IsShown() then
		return
	end
	local ask = state.ask
	local channels = ask and {} or ns.ChatChannels()
	frame.askTitle:SetShown(ask ~= nil)
	frame.channelKeys:SetShown(not ask)
	if ask then
		frame.askTitle:SetText(ask.title)
	end
	for index, tab in ipairs(frame.channels) do
		local chatType = channels[index]
		tab:SetShown(chatType ~= nil)
		if chatType then
			local label = ns.ChatLabel(chatType, state.target)
			tab.label:SetText(ChannelColor(chatType) .. label .. "|r")
			tab.underline:SetShown(chatType == state.channel)
		end
	end
	local lines = ns.chat.lines[state.channel] or {}
	for index = 1, 2 do
		local line = lines[#lines - 2 + index]
		frame.recent[index]:SetText(line and (ChannelColor(state.channel) .. "[" .. tostring(line.who) .. "]: " .. line.text .. "|r") or "")
	end
	if ask then
		frame.recent[1]:SetText(ask.note or "")
		frame.recent[2]:SetText("")
	end
	local shown = state.text:sub(1, state.cursor) .. "|cfff0b44c|||r" .. state.text:sub(state.cursor + 1)
	frame.box.text:SetText(ask and ("|cffe6e8eb" .. shown .. "|r")
		or (ChannelColor(state.channel) .. "[" .. ns.ChatLabel(state.channel, state.target) .. "]|r " .. shown))
	local words = Suggestions()
	for index, button in ipairs(frame.suggest) do
		button.label:SetText(words[index] or "")
		button:SetShown(words[index] ~= nil)
		button.selected:SetShown(state.row == 0 and state.col == index and not state.quick)
	end
	frame.keyGrid:Draw((state.row > 0 and not state.quick) and { state.row, state.col } or nil, KeyText)
	frame.shift:SetText(("{l3} Shift: %s"):format(state.shift and "On" or "Off"))
	frame.keyPanel:SetShown(not state.quick)
	frame.quick:SetShown(state.quick ~= nil)
	if state.quick then
		local phrases, people = QuickLists()
		for index, line in ipairs(frame.quick.phrases) do
			local phrase = phrases[index]
			line:SetShown(phrase ~= nil)
			if phrase then
				line.text:SetText(phrase.name)
				line.selected:SetShown(state.quick.side == "phrases" and state.quick.at == index)
			end
		end
		for index, line in ipairs(frame.quick.people) do
			local person = people[index]
			line:SetShown(person ~= nil)
			if person then
				line.text:SetText(person.name .. "  |cff9aa3ad" .. tostring(person.how or "") .. "|r")
				line.selected:SetShown(state.quick.side == "people" and state.quick.at == index)
			end
		end
		frame.quick.none:SetShown(#people == 0)
	end
	Hints()
end

local function Insert(text)
	if #state.text + #text > (state.ask and state.ask.most or 255) then
		return
	end
	state.text = state.text:sub(1, state.cursor) .. text .. state.text:sub(state.cursor + 1)
	state.cursor = state.cursor + #text
	-- Shift is for one key, and comes back after a full stop or question mark and a space.
	if state.shift and text ~= " " then
		state.shift = false
	end
	if text == " " and state.text:sub(1, state.cursor):find("[%.%?!]%s$") then
		state.shift = true
	end
end

local function Delete()
	if state.cursor > 0 then
		state.text = state.text:sub(1, state.cursor - 1) .. state.text:sub(state.cursor + 1)
		state.cursor = state.cursor - 1
	end
	if state.cursor == 0 then
		state.shift = true
	end
end

local function NextChannel(delta)
	local channels = ns.ChatChannels()
	local at = 1
	for index, chatType in ipairs(channels) do
		if chatType == state.channel then at = index end
	end
	state.channel = channels[(at - 1 + delta) % #channels + 1]
	if state.channel == "WHISPER" and not state.target then
		state.target = ns.chat.whisper
	end
end

-- Menu: send. A slash command is left on the secure button for this press to run.
local function Send()
	local text = state.text
	if text:find("^/") then
		if InCombatLockdown() then
			return false
		end
		run:SetAttribute("type1", "macro")
		run:SetAttribute("macrotext1", text)
		ns.Log("ui", "chat ran a slash command")
		state.text, state.cursor, state.shift = "", 0, true
		-- Closed a moment later, once the button has run it.
		part.After(0.1, Chat.Close)
		return true
	end
	if ns.SendChat(text, state.channel, state.target) then
		state.text, state.cursor, state.shift = "", 0, true
		Chat.Close()
	end
	return false
end

local function QuickPad(spot)
	local quick = state.quick
	local phrases, people = QuickLists()
	local list = quick.side == "phrases" and phrases or people
	if spot == "up" then
		quick.at = math.max(1, quick.at - 1)
	elseif spot == "down" then
		quick.at = math.min(math.max(#list, 1), quick.at + 1)
	elseif spot == "dleft" or spot == "dright" then
		quick.side = quick.side == "phrases" and "people" or "phrases"
		quick.at = 1
	elseif spot == "view" or spot == "right" then
		state.quick = nil
	elseif spot == "bottom" then
		local entry = list[quick.at]
		if entry and quick.side == "phrases" then
			ns.SendChat(entry.text, state.channel, state.target)
			state.quick = nil
			Chat.Close()
			return
		elseif entry then
			state.channel, state.target = "WHISPER", entry.name
			state.quick = nil
		end
	elseif spot == "top" and quick.side == "people" then
		local entry = list[quick.at]
		if entry and C_PartyInfo and C_PartyInfo.InviteUnit then
			C_PartyInfo.InviteUnit(entry.name)
			ns.Log("ui", "invited from quick chat")
		end
	end
	Chat.Refresh()
end

local function AskDone()
	local ask, text = state.ask, state.text:gsub("^%s+", ""):gsub("%s+$", "")
	if text == "" then
		return
	end
	Chat.Close()
	ask.done(text)
end

function Chat.Pad(spot)
	if state.ask and (spot == "lt" or spot == "rt" or spot == "view") then
		return false
	elseif state.ask and spot == "menu" then
		AskDone()
		return false
	end
	if state.quick then
		QuickPad(spot)
		return false
	end
	local goOn = false
	if state.row == 0 and (spot == "dleft" or spot == "dright") then
		-- (The suggestions above the keys: a row of their own.)
		local count = #Suggestions()
		state.col = (state.col - 1 + (spot == "dleft" and -1 or 1)) % count + 1
	elseif state.row == 0 and spot == "down" then
		state.row, state.col = 1, math.min(state.col * 2 - 1, #KEYS[1])
	elseif state.row == 0 and spot == "up" then
		-- (the top already)
	elseif spot == "up" or spot == "down" or spot == "dleft" or spot == "dright" then
		local at = { state.row, state.col }
		if frame.keyGrid:Step(at, spot) then
			state.row, state.col = at[1], at[2]
		elseif spot == "up" and #Suggestions() > 0 then
			state.row, state.col = 0, 1
		end
	elseif spot == "bottom" then
		if state.row == 0 then
			local word = Suggestions()[state.col]
			if word then
				Insert(word:sub(#Partial() + 1) .. " ")
			end
			state.row, state.col = 1, 1
		else
			Insert(KeyText(KEYS[state.row][state.col]))
		end
	elseif spot == "left" then
		Delete()
	elseif spot == "top" then
		Insert(" ")
	elseif spot == "lb" then
		state.cursor = math.max(0, state.cursor - 1)
	elseif spot == "rb" then
		state.cursor = math.min(#state.text, state.cursor + 1)
	elseif spot == "l3" then
		state.shift = not state.shift
	elseif spot == "lt" then
		NextChannel(-1)
	elseif spot == "rt" then
		NextChannel(1)
	elseif spot == "menu" then
		goOn = Send()
	elseif spot == "right" then
		Chat.Close()
		return false
	elseif spot == "view" then
		state.quick = { side = "phrases", at = 1 }
	end
	if state.row == 0 and #Suggestions() == 0 then
		state.row = 1
	end
	Chat.Refresh()
	return goOn
end

-- The one focus look (redesign group 5): the selected fill with the 2-unit gold outline.
local function Focus(frame, layer)
	local fill = UI.Fill(frame:CreateTexture(nil, layer or "BACKGROUND"), C.selected)
	fill:SetAllPoints()
	local edge = UI.Outline(frame, 2)
	return {
		SetShown = function(_, shown)
			fill:SetShown(shown and true or false)
			edge:SetShown(shown)
		end,
		IsShown = function() return fill:IsShown() end,
	}
end

local function Line(parent, width, name)
	local line = CreateFrame("Frame", nil, parent)
	UI.Name(line, name)
	line:SetSize(width, 28)
	line.selected = Focus(line)
	line.text = UI.Text(line, "GameFontHighlight", C.text)
	line.text:SetPoint("LEFT", 10, 0)
	line.text:SetWidth(width - 20)
	line.text:SetJustifyH("LEFT")
	line.text:SetWordWrap(false)
	return line
end

local function Make()
	frame = CreateFrame("Frame", nil, ns.Layer)
	UI.Sized(frame) -- (the window's text sizes: redesign group 4)
	UI.Name(frame, "chat")
	frame:SetSize(W, H)
	frame:SetPoint("CENTER", 0, -40)
	frame:SetFrameStrata("DIALOG")
	UI.Mouse.Back(frame, function() -- (asking: a right click is Back, as {right})
		if Chat.Asking() then
			UI.Mouse.Press("right")
		end
	end)
	UI.Background(frame, C.window)
	frame:Hide()
	UI.AddRoot(frame, true)

	frame.channels = {}
	for index = 1, #ns.CHAT_TYPES do
		local tab = CreateFrame("Frame", nil, frame)
		UI.Name(tab, "chat.channel")
		tab:SetSize(index == #ns.CHAT_TYPES and 220 or 100, 30)
		tab:SetPoint("TOPLEFT", S.pad + (index - 1) * 104, -10)
		tab.label = UI.Text(tab, "GameFontHighlight", C.text)
		tab.label:SetPoint("LEFT", 6, 0)
		tab.label:SetWidth(tab:GetWidth() - 12)
		tab.label:SetJustifyH("LEFT")
		tab.label:SetWordWrap(false)
		tab.underline = UI.Fill(tab:CreateTexture(nil, "ARTWORK"), C.gold)
		tab.underline:SetPoint("BOTTOMLEFT")
		tab.underline:SetPoint("BOTTOMRIGHT")
		tab.underline:SetHeight(2)
		frame.channels[index] = tab
	end
	local glyph = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	glyph:SetPoint("TOPRIGHT", -S.pad, -18)
	glyph:SetText("{lt} {rt}")
	frame.channelKeys = glyph
	frame.askTitle = UI.Text(frame, "GameFontNormalLarge", C.gold)
	frame.askTitle:SetPoint("TOPLEFT", S.pad, -14)
	frame.askTitle:SetWidth(W - 2 * S.pad)
	frame.askTitle:SetJustifyH("LEFT")
	frame.askTitle:SetWordWrap(false)
	frame.askTitle:Hide()

	frame.recent = {}
	for index = 1, 2 do
		local text = UI.Text(frame, "GameFontHighlightSmall", C.muted)
		text:SetPoint("TOPLEFT", S.pad, -48 - (index - 1) * 18)
		text:SetWidth(W - 2 * S.pad)
		text:SetJustifyH("LEFT")
		text:SetWordWrap(false)
		frame.recent[index] = text
	end

	local box = CreateFrame("Frame", nil, frame)
	UI.Name(box, "chat.box")
	box:SetPoint("TOPLEFT", S.pad, -90)
	box:SetSize(W - 2 * S.pad, 36)
	UI.Background(box, C.box)
	box.text = UI.Text(box, "GameFontHighlight", C.text)
	box.text:SetPoint("LEFT", 10, 0)
	box.text:SetWidth(W - 2 * S.pad - 20)
	box.text:SetJustifyH("LEFT")
	box.text:SetWordWrap(false)
	frame.box = box

	local keyboard = CreateFrame("Frame", nil, frame)
	UI.Name(keyboard, "chat.keyboard")
	keyboard:SetPoint("TOPLEFT", S.pad, -136)
	keyboard:SetSize(W - 2 * S.pad, H - 136 - S.hints - 8)
	frame.keyPanel = keyboard
	local left = (W - 2 * S.pad - (10 * KEY_W + 9 * KEY_GAP)) / 2
	frame.suggest = {}
	for index = 1, 5 do
		local button = CreateFrame("Frame", nil, keyboard)
		UI.Name(button, "chat.suggest")
		button:SetSize(2 * KEY_W + KEY_GAP, 28)
		button:SetPoint("TOPLEFT", left + (index - 1) * (2 * KEY_W + 2 * KEY_GAP), 0)
		UI.Background(button, C.panel)
		button.selected = Focus(button, "BORDER")
		button.label = UI.Text(button, "GameFontHighlight", C.text)
		button.label:SetPoint("CENTER")
		button.label:SetWidth(2 * KEY_W)
		button.label:SetWordWrap(false)
		frame.suggest[index] = button
	end
	frame.keyGrid = UI.Keyboard(keyboard, "chat.keys", KEY_W, KEY_H, KEY_GAP)
	frame.keyGrid:SetPoint("TOPLEFT", left, -36)
	frame.keyGrid.onClick = function(row, col)
		state.row, state.col = row, col
		Chat.Pad("bottom")
	end
	frame.keys = frame.keyGrid.keys
	frame.shift = UI.Text(keyboard, "GameFontHighlightSmall", C.muted)
	frame.shift:SetPoint("TOPLEFT", left, -(36 + 4 * (KEY_H + KEY_GAP) + 2))

	local quick = CreateFrame("Frame", nil, frame)
	UI.Name(quick, "chat.quick")
	quick:SetPoint("TOPLEFT", S.pad, -136)
	quick:SetSize(W - 2 * S.pad, H - 136 - S.hints - 8)
	local half = (W - 2 * S.pad - S.gap) / 2
	local phraseTitle = UI.Text(quick, "GameFontNormalSmall", C.muted)
	phraseTitle:SetPoint("TOPLEFT", 0, 0)
	phraseTitle:SetText("Quick Chat")
	local peopleTitle = UI.Text(quick, "GameFontNormalSmall", C.muted)
	peopleTitle:SetPoint("TOPLEFT", half + S.gap, 0)
	peopleTitle:SetText("People")
	quick.phrases, quick.people = {}, {}
	for index = 1, 7 do
		local line = Line(quick, half, "chat.quick.phrase")
		line:SetPoint("TOPLEFT", 0, -18 - (index - 1) * 30)
		quick.phrases[index] = line
		local person = Line(quick, half, "chat.quick.person")
		person:SetPoint("TOPLEFT", half + S.gap, -18 - (index - 1) * 30)
		quick.people[index] = person
	end
	quick.none = UI.Text(quick, "GameFontHighlightSmall", C.muted)
	quick.none:SetPoint("TOPLEFT", half + S.gap + 10, -26)
	quick.none:SetText("No one yet.")
	quick:Hide()
	frame.quick = quick

	frame.hints = CreateFrame("Frame", nil, frame)
	UI.Name(frame.hints, "chat.hints")
	frame.hints:SetPoint("BOTTOMLEFT")
	frame.hints:SetPoint("BOTTOMRIGHT")
	frame.hints:SetHeight(S.hints)
	UI.Line(frame.hints, "TOP")
	frame.hints.grow = function(extra) frame:SetHeight(H + extra) end
	frame.hintTexts = {}

	frame:EnableKeyboard(true)
	-- Keys go on to the game unless it is Escape (UI.PassKey: left as it is in a fight; the keyboard
	-- closes as one starts, Core/Lifecycle.lua).
	frame:SetScript("OnKeyDown", function(self, key)
		local escape = key == "ESCAPE"
		UI.PassKey(self, not escape)
		if escape then
			Chat.Close()
		end
	end)
	frame:SetScript("OnShow", function()
		UI.Fit(frame, "chat", W, H) -- (UI/Fit.lua: the one sizing rule)
		UI.PassKey(frame, true)
		ns.Log("ui", "open chat keyboard")
	end)
	UI.FitWatch(frame, function() UI.Fit(frame, "chat", W, H) end)
	frame:SetScript("OnHide", function()
		ns.Log("ui", "close chat keyboard")
	end)

	run = CreateFrame("Button", "FamiliarPadChatRun", UIParent, "SecureActionButtonTemplate")
	run:RegisterForClicks("AnyDown")
	run:SetAttribute("useOnKeyDown", true)
	run:Hide()
	-- (Menu's press runs "type1" only when Send has just set it for a slash command.)
	screen.Keys(frame, run, "menu", function(spot)
		if not InCombatLockdown() then
			run:SetAttribute("type1", nil)
		end
		Chat.Pad(spot)
	end)
end

-- Opens the keyboard; "reply" opens it on Whisper to whoever whispered last.
-- Not in a fight: the pad must stay the player's (the owner refuses it, screen.Open).
local function OpenNow(how)
	if not frame then
		Make()
	end
	if state.ask then
		Chat.Close()
	end
	if how == "reply" and ns.chat.whisper then
		state.channel, state.target = "WHISPER", ns.chat.whisper
	else
		local open = {}
		for _, chatType in ipairs(ns.ChatChannels()) do open[chatType] = true end
		if not open[state.channel] or state.channel == "SAY" then
			state.channel = open.RAID and "RAID" or open.PARTY and "PARTY" or "SAY"
		end
	end
	state.quick = nil
	state.row, state.col = 2, 1
	if state.text == "" then
		state.shift = true
	end
	frame:Show()
	Chat.Refresh()
	-- (Typing here counts as typing in the game's chat box: Hide Chat shows chat. Core/ChatHide/Engine.lua.)
	if ns.ChatHide and ns.ChatHide.Reveal then
		ns.ChatHide.Reveal(true)
	end
end

-- Opens the keyboard with text added at the end (an item's link from the bags). FamiliarPad's own
-- keyboard, never the game's edit box: opening that from FamiliarPad's code was blocked by the game
-- and left FamiliarPad's taint on the game's controller code until a reload (the author, 10 Dec).
function Chat.Insert(text)
	Chat.Open()
	if not (frame and frame:IsShown()) then
		return false
	end
	local before = state.text ~= "" and not state.text:find("%s$") and " " or ""
	state.text = state.text .. before .. text
	state.cursor = #state.text
	state.shift = false
	Chat.Refresh()
	return true
end

local function EndAsk()
	local ask = state.ask
	if ask then
		state.ask = nil
		state.text, state.cursor = ask.saved.text, ask.saved.cursor
		frame:SetFrameStrata("DIALOG")
	end
end

function Chat.Close()
	if frame then
		frame:Hide()
		EndAsk()
	end
end
screen = part.Screen({ name = "Chat Keyboard", Open = OpenNow, Close = function() Chat.Close() end,
	IsOpen = function() return frame ~= nil and frame:IsShown() end })
Chat.Open = screen.Open

-- Asks for a short text (a ring's name) on the same keyboard, above FamiliarPad's window. done(text)
-- runs on Options (Done) with the text trimmed; Circle leaves without it. Not in a fight.
function Chat.Ask(title, note, text, most, done)
	if InCombatLockdown() then
		ns.Print("Names change after the fight.")
		return false
	end
	if not frame then
		Make()
	end
	if frame:IsShown() then
		Chat.Close()
	end
	text = tostring(text or ""):sub(1, most or 255)
	state.ask = { title = title, note = note, most = most or 255, done = done,
		saved = { text = state.text, cursor = state.cursor } }
	state.text, state.cursor, state.shift = text, #text, text == ""
	state.quick = nil
	state.row, state.col = 2, 1
	-- (Above FamiliarPad's window, which is DIALOG too: the author, 11 Dec.)
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:Show()
	frame:Raise()
	Chat.Refresh()
	return true
end

function Chat.Asking()
	return state.ask ~= nil and frame ~= nil and frame:IsShown()
end

function Chat.Frame()
	return frame
end

function Chat.State()
	return state
end

-- (/fpad chat show, hide, toggle, auto, feedtest, toasttest are Hide Chat's: Core/ChatHide/Engine.lua.)
part.Command("chat", function(rest)
	if ns.ChatHide and ns.ChatHide.Command and ns.ChatHide.Command(rest) then
		return
	end
	Chat.Open(rest)
end, "open the chat keyboard (reply: on Whisper to the last whisper); show, hide, toggle, auto: Hide Chat")
