-- Interface › Chat: the keyboard, quick chat, and Hide Chat (Forever Chat Toggle's engine,
-- Core/ChatHide; spec doc "Hide Chat: Forever Chat Toggle inside FamiliarPad", board HideChat).
-- Its message and group rules are on Interface › Chat › Chat Rules, the feed on › Activity Feed
-- (UI/Pages/ChatHide.lua). With an older Forever Chat Toggle running its own engine, the Hide Chat rows
-- give way to two lines that say so; Copy From Forever Chat Toggle shows whenever it is loaded.

local _, ns = ...
local UI = ns.UI
local CH = ns.ChatHide

local function Seconds(value)
	return ("%g s"):format(value)
end
local function Percent(value)
	return ("%d%%"):format(math.floor(value * 100 + 0.5))
end
UI.ChatSeconds = Seconds

local function Own()
	return not CH.StandsDown()
end
local function Other()
	return CH.StandsDown()
end

-- A Hide Chat setting row: reads and writes FamiliarPad's profile, then tells the engine
-- (Forever Chat Toggle's way: a setter only sets; frames follow on its next pass).
local function Row(kind, label, key, about, extra)
	local row = {
		label = label, kind = kind, default = ns.defaults.chatHide[key], about = about, shown = Own,
		get = function() return CH.Settings()[key] end,
		set = function(value)
			CH.Settings()[key] = value
			CH.SettingChanged(key)
		end,
	}
	for name, value in pairs(extra or {}) do
		row[name] = value
	end
	return row
end

local function GlowChoices()
	local list = {}
	for index, value in ipairs(CH.GlowStyles) do
		table.insert(list, { value, CH.GlowStyleLabels[index] })
	end
	return list
end

-- Chat Rules and Activity Feed: tabs of their own, opened from their rows; {right} comes back here.
function UI.OpenChatPage(page)
	page.back = UI.ChatPage
	UI.ShowPage(page)
end

local function CopyRow()
	return { label = "Copy From Forever Chat Toggle", kind = "text", openLabel = "Copy", shown = CH.OtherLoaded,
		get = function() return "Copy \226\128\186" end,
		open = function()
			UI.Confirm("Copy From Forever Chat Toggle?",
				"This character's rules, times, Activity Feed and toast settings from Forever Chat Toggle replace FamiliarPad's. The button's place is not copied: the Chat Button is placed in Edit Mode.",
				"Copy", function()
					local count = CH.CopyFromFCT()
					local page = UI.CurrentPage and UI.CurrentPage()
					if page then
						for _, row in ipairs(page.rows) do
							if row.frame then
								UI.RefreshRow(row)
							end
						end
						UI.ShowResult(page, count > 0 and (CH.StandsDown() and "Copied. To switch over: update Forever Chat Toggle to 0.14 or turn it off, then reload." or "Copied.")
							or "Nothing to copy: Forever Chat Toggle has no saved settings on this character.")
					end
				end)
		end,
		about = "Copies this character's rules, times, Activity Feed and toast settings from Forever Chat Toggle into this profile. Forever Chat Toggle 0.14 steps aside for FamiliarPad, so its own settings no longer do anything." }
end

UI.ChatPage = UI.AddPage({
	section = "Interface",
	tab = "Chat",
	title = "Chat",
	sub = "A keyboard in the middle of the screen, and the game's chat hidden until it matters.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Chat", {
					{ label = "Open Chat Keyboard", kind = "text", get = function() return "/fpad chat" end,
						open = function() UI.window:Hide() UI.Chat.Open() end,
						about = "Opens it now. Keybindings can put Chat Keyboard on a button (Special actions)." },
					{ label = "Suggest Words", kind = "toggle", default = ns.defaults.chat.suggest,
						get = function() return ns.db.chat.suggest end,
						set = function(value) ns.db.chat.suggest = value end,
						about = "Words that start with what you're typing show above the keys; up from the top row reaches them." },
				} },
				{ "Hide Chat", {
					{ label = "Forever Chat Toggle", kind = "text", shown = Other, get = function() return "On" end,
						about = "An older Forever Chat Toggle (before 0.14) is loaded and hides chat itself, so FamiliarPad's Hide Chat stays off: two would fight over the same frames. Forever Chat Toggle 0.14 steps aside for FamiliarPad. Toggle Chat and the Main Menu's Hide Chat press Forever Chat Toggle's own switch until then." },
					{ label = "Hide Chat", kind = "text", shown = Other, get = function() return "Off while it is on" end,
						about = "Update Forever Chat Toggle to 0.14 (or turn it off in AddOns) and reload, and FamiliarPad's Hide Chat takes over with the settings on these tabs. Copy From Forever Chat Toggle first to keep yours." },
					CopyRow(),
					{ label = "Chat Manually Hidden", kind = "toggle", default = false, shown = Own,
						get = function() return CH.ManualHidden() end,
						set = function(value) CH.SetManualHidden(value) end,
						about = "On: chat stays hidden and no message, invite or group rule shows it; they glow the Chat Button instead. Typing and a clicked toast still show it. Off: the rules in Chat Rules show chat again. Toggle Chat and the Main Menu's Hide Chat turn it on and off." },
					Row("toggle", "Reveal While Typing", "reveal", "Shows chat while you type, the Chat Keyboard too, and for Show For after."),
					Row("toggle", "Pause While Reading", "pauseReading", "Chat that is showing for a while stays while the pointer or the pad's focus is on it."),
					Row("slider", "Show For", "delay", "How long chat stays after typing or a Reveal rule, unless a rule in Chat Rules has its own time.",
						{ min = 0.5, max = 60, step = 0.5, format = Seconds }),
					Row("slider", "Chat Fade", "chatFadeDuration", "How long chat takes to fade out and in. 0 s: at once.",
						{ min = 0, max = 1, step = 0.05, format = Seconds }),
					-- (Interface has ten tabs; twelve overflowed the tab row at 1280 wide, so these two
					-- open from rows here, as the board's note D allows: UI/Pages/ChatHide.lua.)
					{ label = "Chat Rules", kind = "text", openLabel = "Open",
						get = function() return "16 Messages, 4 Group Events \226\128\186" end,
						open = function() UI.OpenChatPage(UI.ChatRulesPage) end,
						about = "What each kind of message, and each group event, does while chat is hidden: Ignore, Glow Only, Reveal or Keep Shown, its glow, toast and time. Toasts are set there too." },
					{ label = "Activity Feed", kind = "text", openLabel = "Open",
						get = function() return "8 Sources \226\128\186" end,
						open = function() UI.OpenChatPage(UI.ActivityFeedPage) end,
						about = "While chat is hidden: loot, money, currencies, honor, experience, reputation, skill increases and quests as short rows where chat would be. Which show, and for how long." },
				} },
				{ "Chat Button", {
					Row("choice", "Glow", "glowStyle", "How the Chat Button glows, in the message's chat colour, when something arrives that a rule says to show. A rule in Chat Rules can have its own.",
						{ choices = GlowChoices() }),
					Row("slider", "Glow Strength", "glowIntensity", "How bright the glow is.",
						{ min = 0.1, max = 1, step = 0.05, format = Percent, dim = function() return CH.Settings().glowStyle == "off" end }),
					Row("slider", "Pulse Time", "pulsePeriod", "How long one pulse of the glow takes.",
						{ min = 0.5, max = 5, step = 0.1, format = Seconds, dim = function() return CH.Settings().glowStyle ~= "pulse" end }),
					Row("slider", "Button Opacity", "opacity", "How see-through the Chat Button is. Its place and size are set in Edit Mode.",
						{ min = 0.2, max = 1, step = 0.05, format = Percent }),
					Row("toggle", "Fade Until Pointed At", "fade", "The Chat Button stays faint until the pointer or the pad's focus is on it, or it glows."),
					Row("slider", "Faded Opacity", "fadeOpacity", "How faint the Chat Button is while faded.",
						{ min = 0.1, max = 1, step = 0.05, format = Percent, dim = function() return not CH.Settings().fade end }),
				} },
			},
			{
				{ "Quick Chat", {
					{ label = "Quick Chat Ring", kind = "text", get = function() return "Rings" end,
						open = function() UI.Open("Rings") end,
						about = "Short phrases and emotes, each sent with the stick and no typing, in a fight too. Change them on the Rings page like any ring; a phrase goes to raid, else party, else say." },
				} },
			},
		})
	end,
})
