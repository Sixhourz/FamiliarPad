-- Chat: what the keyboard and the quick chat ring need. The last lines of each channel and who
-- talked to you lately are kept in memory only, never in the saved file. Sending uses the
-- game's SendChatMessage; slash commands go through a secure macro button (UI/Chat.lua).
-- Quick chat: a ring of short phrases. Each phrase is a macro ("/fpad say On my way") that
-- picks the channel when it runs: raid, else party, else say.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode: the keyboard and quick chat it serves are off with it.)
local part = ns.Part("ChatMemory")

ns.defaults.chat = { suggest = true }
ns.charDefaults.chatRingMade = false

-- The channels the keyboard steps through, in order, as the game names them.
ns.CHAT_TYPES = {
	{ type = "SAY", label = CHAT_MSG_SAY or "Say" },
	{ type = "PARTY", label = CHAT_MSG_PARTY or "Party", need = function() return IsInGroup() end },
	{ type = "RAID", label = CHAT_MSG_RAID or "Raid", need = function() return IsInRaid() end },
	{ type = "GUILD", label = CHAT_MSG_GUILD or "Guild", need = function() return IsInGuild() end },
	{ type = "WHISPER", label = WHISPER or "Whisper", need = function() return ns.chat.whisper ~= nil end },
}

ns.chat = { lines = {}, people = {}, whisper = nil, words = {} }

-- Events to the channel they belong to.
local EVENT_TYPE = {
	CHAT_MSG_SAY = "SAY", CHAT_MSG_YELL = "SAY", CHAT_MSG_PARTY = "PARTY", CHAT_MSG_PARTY_LEADER = "PARTY",
	CHAT_MSG_RAID = "RAID", CHAT_MSG_RAID_LEADER = "RAID", CHAT_MSG_GUILD = "GUILD",
	CHAT_MSG_WHISPER = "WHISPER", CHAT_MSG_WHISPER_INFORM = "WHISPER",
}

local function Short(name)
	return name and (Ambiguate and Ambiguate(name, "short") or name:match("^[^-]+")) or name
end

-- Someone talked: their name goes to the top of People (8 kept).
local function Met(name, how)
	if not name or name == "" or name == UnitName("player") then
		return
	end
	for index, person in ipairs(ns.chat.people) do
		if person.name == name then
			table.remove(ns.chat.people, index)
			break
		end
	end
	table.insert(ns.chat.people, 1, { name = name, how = how, at = GetTime() })
	while #ns.chat.people > 8 do
		table.remove(ns.chat.people)
	end
end

for event, chatType in pairs(EVENT_TYPE) do
	part.On(event, function(_, text, sender)
		local name = Short(sender)
		local lines = ns.chat.lines[chatType] or {}
		ns.chat.lines[chatType] = lines
		local who = event == "CHAT_MSG_WHISPER_INFORM" and ("To " .. tostring(name)) or name
		table.insert(lines, { who = who, text = text })
		while #lines > 2 do
			table.remove(lines, 1)
		end
		if event == "CHAT_MSG_WHISPER" then
			ns.chat.whisper = name
			Met(name, "Whispered")
		elseif event ~= "CHAT_MSG_WHISPER_INFORM" then
			Met(name, ns.ChatLabel(chatType))
		end
		-- Words seen in chat join the suggestions (this session only).
		for word in tostring(text):gmatch("%a[%a']+") do
			if #word >= 3 then
				ns.chat.words[word:lower()] = true
			end
		end
	end)
end

function ns.ChatLabel(chatType, target)
	for _, entry in ipairs(ns.CHAT_TYPES) do
		if entry.type == chatType then
			if chatType == "WHISPER" then
				return entry.label .. ": " .. tostring(target or ns.chat.whisper or "")
			end
			return entry.label
		end
	end
	return chatType
end

-- The channels open now.
function ns.ChatChannels()
	local list = {}
	for _, entry in ipairs(ns.CHAT_TYPES) do
		if not entry.need or entry.need() then
			table.insert(list, entry.type)
		end
	end
	return list
end

-- Raid, else party, else say: where a quick chat phrase goes.
function ns.SmartChannel()
	if IsInRaid() then
		return "RAID"
	elseif IsInGroup() then
		return "PARTY"
	end
	return "SAY"
end

function ns.SendChat(text, chatType, target)
	text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if text == "" then
		return false
	end
	if #text > 255 then
		text = text:sub(1, 255)
	end
	ns.API.SendChatMessage(text, chatType, nil, chatType == "WHISPER" and target or nil)
	ns.Log("ui", "chat sent to %s (%d letters)", chatType, #text)
	return true
end

-- Words for the suggestions: common short ones, then any seen in chat.
ns.CHAT_WORDS = {
	"the", "you", "your", "yes", "thanks", "thank", "sorry", "ready", "need", "going", "good", "great", "group",
	"quest", "dungeon", "tank", "healer", "heal", "mana", "drink", "pull", "wait", "where", "what", "when",
	"who", "with", "have", "help", "here", "there", "they", "that", "this", "just", "like", "looking", "anyone",
	"invite", "please", "okay", "back", "brb", "omw", "lol", "nice", "well", "will", "would", "could", "should",
	"about", "again", "after", "before", "today", "tonight", "tomorrow", "minute", "minutes", "sell", "buy",
}

-- Up to five words that start with what's typed (at least one letter).
function ns.ChatSuggestions(partial)
	partial = (partial or ""):lower()
	if partial == "" then
		return {}
	end
	local found, seen = {}, {}
	local function Try(word)
		if #found < 5 and not seen[word] and word ~= partial and word:sub(1, #partial) == partial then
			seen[word] = true
			table.insert(found, word)
		end
	end
	for _, word in ipairs(ns.CHAT_WORDS) do
		Try(word)
	end
	local extra = {}
	for word in pairs(ns.chat.words) do
		table.insert(extra, word)
	end
	table.sort(extra)
	for _, word in ipairs(extra) do
		Try(word)
	end
	return found
end

-- The quick chat ring, made once per character as the player's own ring (so the Rings page
-- can change it like any ring).
ns.QUICK_CHAT_RING = "quickchat"
ns.QUICK_CHAT = {
	{ name = "On my way", text = "/fpad say On my way" },
	{ name = "Pull now", text = "/fpad say Pull now" },
	{ name = "Thanks!", text = "/fpad say Thanks!" },
	{ name = "/wave", text = "/wave" },
	{ name = "Need a minute", text = "/fpad say Need a minute" },
	{ name = "/cheer", text = "/cheer" },
	{ name = "Inc!", text = "/fpad say Inc!" },
	{ name = "Reply", text = "/fpad chat reply", icon = 133471 }, -- INV_Letter_15
}

ns.AfterLoad(function()
	if ns.char.chatRingMade or ns.char.rings[ns.QUICK_CHAT_RING] then
		return
	end
	local slices = {}
	for _, phrase in ipairs(ns.QUICK_CHAT) do
		table.insert(slices, { kind = "chat", name = phrase.name, text = phrase.text, icon = phrase.icon })
	end
	ns.char.rings[ns.QUICK_CHAT_RING] = { name = "Quick Chat", slices = slices }
	ns.char.chatRingMade = true
end)

part.Command("say", function(text)
	ns.SendChat(text, ns.SmartChannel())
end, "say something in raid, party or say (quick chat uses it)")
