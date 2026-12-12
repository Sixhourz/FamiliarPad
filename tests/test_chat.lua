-- Chat keyboard: opens in the middle; D-pad and A type, Shift starts on and goes off after a
-- letter, X deletes, Y spaces, LB / RB move the cursor, a suggestion goes in from the row
-- above the keys, LT / RT change channel, Menu sends to it. A slash command goes on to the
-- secure macro button (not in a fight). The last two lines of the channel show. View: quick
-- chat phrases and people. The quick chat ring is made once, and its phrases pick the channel.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.unitNames.player = "Thorgar"
end

local Chat
local function Type(word)
	-- Types a lowercase word by walking to each key with the D-pad (rows 2 to 4).
	local state = Chat.State()
	local rows = { "1234567890", "qwertyuiop", "asdfghjkl'", "zxcvbnm,.?" }
	for letter in word:gmatch(".") do
		if letter == " " then
			MOCK.Pad("PAD4")
		else
			for row, keys in ipairs(rows) do
				local col = keys:find(letter, 1, true)
				if col then
					while state.row > row do MOCK.Pad("PADDUP") end
					while state.row < row do MOCK.Pad("PADDDOWN") end
					while state.col > col do MOCK.Pad("PADDLEFT") end
					while state.col < col do MOCK.Pad("PADDRIGHT") end
					MOCK.Pad("PAD1")
					break
				end
			end
		end
	end
end

function Run(ns)
	local UI = ns.UI
	Chat = UI.Chat

	-- The quick chat ring is made once, as the player's own ring.
	local ring = ns.char.rings.quickchat
	check(ring and #ring.slices == 8, "the Quick Chat ring starts with eight phrases")
	equal(ns.SliceAttributes(ring.slices[1]).macrotext, "/fpad say On my way", "a phrase is a macro")
	SlashCmdList.FAMILIARPAD("say On my way")
	equal(MOCK.said[#MOCK.said][2], "SAY", "alone, a phrase goes to say")
	MOCK.group = "party"
	SlashCmdList.FAMILIARPAD("say Pull now")
	equal(MOCK.said[#MOCK.said][2], "PARTY", "in a group, to party")

	-- A whisper and a party line arrive.
	MOCK.Chat("CHAT_MSG_WHISPER", "still need the Copper Bars?", "Mirelle-Server")
	MOCK.Chat("CHAT_MSG_PARTY", "pulling after drink", "Elyra")
	MOCK.Chat("CHAT_MSG_PARTY", "ok go", "Elyra")
	MOCK.Chat("CHAT_MSG_PARTY", "wait", "Elyra")
	equal(ns.chat.whisper, "Mirelle", "the last whisper is remembered by short name")
	equal(#ns.chat.lines.PARTY, 2, "two lines kept per channel")

	SlashCmdList.FAMILIARPAD("chat")
	local frame = Chat.Frame()
	check(frame and frame:IsShown(), "/fpad chat opens the keyboard")
	local state = Chat.State()
	equal(state.channel, "PARTY", "in a group it starts on Party")
	contains(frame.recent[2]:GetText(), "wait", "the channel's last lines show above the box")

	-- Typing.
	check(state.shift, "Shift starts on")
	Type("hi")
	equal(state.text, "Hi", "the first letter is a capital, then Shift goes off")
	Type(" there")
	equal(state.text, "Hi there", "Y is space")
	MOCK.Pad("PAD3")
	equal(state.text, "Hi ther", "X deletes")
	MOCK.Pad("PADLSHOULDER")
	MOCK.Pad("PADLSHOULDER")
	Type("x")
	equal(state.text, "Hi thxer", "LB moves the cursor back; typing goes in there")
	MOCK.Pad("PAD3")
	for _ = 1, 3 do MOCK.Pad("PADRSHOULDER") end
	MOCK.Pad("PADLSTICK")
	Type("e")
	equal(state.text, "Hi therE", "L3 turns Shift on")
	-- Circle is Back (group 4 review): it leaves with the typed text kept for the next time.
	MOCK.Pad("PAD2")
	check(not frame:IsShown(), "Circle leaves the keyboard")
	SlashCmdList.FAMILIARPAD("chat")
	equal(state.text, "Hi therE", "and the typed text is still there when it opens again")
	-- One keyboard (rule 9): chat and Search draw the same UI.Keyboard; the key with focus has the
	-- gold outline.
	check(frame.keys == frame.keyGrid.keys and frame.keys[1][1].focus, "the shared keyboard")
	check(frame.keys[state.row][state.col].focus:IsShown(), "the key with focus has the gold outline")

	-- Suggestions.
	for _ = 1, 8 do MOCK.Pad("PAD3") end
	Type("tha")
	local words = ns.ChatSuggestions("tha")
	check(#words >= 1 and words[1] == "thanks", "suggestions start with what is typed")
	while state.row > 1 do MOCK.Pad("PADDUP") end
	MOCK.Pad("PADDUP")
	equal(state.row, 0, "up from the top row reaches the suggestions")
	MOCK.Pad("PAD1")
	equal(state.text, "Thanks ", "A puts the word in, with a space")

	-- Channels and sending.
	MOCK.Pad("PADRTRIGGER")
	equal(state.channel, "WHISPER", "RT: the next channel open (no raid, no guild)")
	contains(frame.box.text:GetText(), "Mirelle", "Whisper goes to whoever whispered last")
	MOCK.Pad("PADFORWARD")
	local last = MOCK.said[#MOCK.said]
	check(last[1] == "Thanks" and last[2] == "WHISPER" and last[3] == "Mirelle", "Menu sends to the channel")
	check(not frame:IsShown(), "and closes the keyboard")

	-- A slash command goes on to the secure macro button.
	Chat.Open()
	Type("/")
	equal(state.text, "", "no / key of its own: it is Shift + ?")
	while state.row < 4 do MOCK.Pad("PADDDOWN") end
	while state.col < 10 do MOCK.Pad("PADDRIGHT") end
	MOCK.Pad("PAD1")
	Type("dance")
	equal(state.text, "/dance", "typed /dance")
	check(not frame.gamePadButton, "out of a fight the keyboard's keys are bindings, not caught by the window")
	MOCK.fired = {}
	MOCK.Pad("PADFORWARD")
	equal(MOCK.fired[1], "macro:/dance", "Menu's binding sets the macro in PreClick and the secure button runs it")
	equal(#MOCK.fired, 1, "it runs once")
	MOCK.Advance(0.2)
	check(not frame:IsShown(), "and the keyboard closes right after")
	Chat.Open()
	MOCK.fired = {}
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	equal(#MOCK.fired, 0, "other keys run nothing secure after a slash command")
	Chat.Close()

	-- A fight closes the keyboard (Menu goes back to the game before the lockdown), and it
	-- doesn't open in one: Quick Chat's ring does that job.
	Chat.Open()
	MOCK.EnterCombat()
	check(not frame:IsShown(), "a fight closes the keyboard")
	-- (Back to what it was: FamiliarPad's Main Menu, on {menu} by default. tests/test_mainmenu.lua.)
	equal((MOCK.BindingOf("PADFORWARD") or {}).target, "FamiliarPadButton" .. ns.SPOT.menu.index, "and gives Menu back as it was")
	Chat.Open()
	check(not frame:IsShown(), "it doesn't open in a fight")
	MOCK.LeaveCombat()

	-- View: quick chat and people.
	Chat.Open()
	MOCK.Pad("PADBACK")
	check(frame.quick:IsShown(), "View shows quick chat")
	check(not frame.keyPanel:IsShown(), "in place of the keys")
	local function Says(word)
		for _, text in ipairs(frame.hintTexts) do
			if text:IsShown() and (text:GetText() or ""):find(word, 1, true) then return true end
		end
		return false
	end
	check(not Says("Invite"), "on a phrase the prompt line has no Invite (it does nothing there)")
	MOCK.Pad("PAD1")
	equal(MOCK.said[#MOCK.said][1], "On my way", "A sends the phrase to the channel")
	Chat.Open()
	MOCK.Pad("PADBACK")
	MOCK.Pad("PADDRIGHT")
	equal(frame.quick.people[1].text:GetText():match("^(%S+)"), "Elyra", "People: whoever talked last first")
	check(Says("Invite"), "on a person: Invite")
	MOCK.Pad("PAD4")
	equal(MOCK.invited[1], "Elyra", "Y invites")
	MOCK.Pad("PAD1")
	check(state.channel == "WHISPER" and state.target == "Elyra", "A whispers them on the keyboard")
	check(frame.keyPanel:IsShown(), "back to the keys")

	-- Layout at the three screens, keys and quick chat.
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = size
		Chat.Close()
		Chat.Open()
		for pass = 1, 2 do
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
				check(false, ("chat %dx%d: %s"):format(size[1], size[2], problem.text))
			end
			check(#UI.CheckOnScreen({ frame }) == 0, ("chat on the screen at %dx%d"):format(size[1], size[2]))
			if pass == 1 then MOCK.Pad("PADBACK") end
		end
	end
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD2")
	check(not frame:IsShown(), "B closes")
end
