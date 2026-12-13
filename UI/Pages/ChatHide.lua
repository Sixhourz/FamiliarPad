-- Interface › Chat › Chat Rules and › Activity Feed: Hide Chat's rules and feed (Forever Chat
-- Toggle's Messages, Groups and Invites, Toasts and Activity feed pages, in FamiliarPad's rows; spec
-- doc "Hide Chat", board HideChat). Chat Rules is one table row per source (UI.CellsRow): the D-pad
-- goes cell to cell, Cross opens that cell's choices. Every setter only sets, then tells the engine.

local _, ns = ...
local UI = ns.UI
local CH = ns.ChatHide

-- Forever Chat Toggle's labels are in sentence case; FamiliarPad's are Title Case.
local SMALL = { ["or"] = true, ["of"] = true, ["to"] = true }
local function Title(text)
	return (text:gsub("(%S)(%S*)", function(first, rest)
		local word = first .. rest
		if SMALL[word] then
			return word
		end
		return first:upper() .. rest
	end))
end
UI.ChatTitle = Title
local NAMES = { CHANNEL = "Public Channels" }

local Seconds = function(value) return ("%g s"):format(value) end

local function Rule(key)
	return CH.Settings().rules[key]
end
local function Changed()
	CH.SettingChanged("rules")
end

local function Labelled(values, labels)
	local list = {}
	for index, value in ipairs(values) do
		table.insert(list, { value, Title(labels[index]) })
	end
	return list
end

local SHOW_FOR = { 0.5, 1, 2, 3, 4, 5, 6, 8, 10, 12, 15, 20, 30, 45, 60 }
local function ShowForChoices(key)
	local list, have = { { "default", "Default" } }, {}
	local saved = Rule(key) and Rule(key).delay
	for _, value in ipairs(SHOW_FOR) do
		have[value] = true
	end
	if type(saved) == "number" and not have[saved] then
		table.insert(SHOW_FOR, saved) -- (a time copied from Forever Chat Toggle stays choosable)
		table.sort(SHOW_FOR)
	end
	for _, value in ipairs(SHOW_FOR) do
		table.insert(list, { value, Seconds(value) })
	end
	return list
end
local ON_OFF = { { true, "On" }, { false, "Off" } }

local ABOUT = {
	action = "Ignore: nothing. Glow Only: the Chat Button glows. Reveal: chat shows for Show For. Keep Shown: chat stays until you hide it. A manual hide wins over all of them: they glow instead.",
	leave = "Leave Group can also Restore Solo: back to what you had chosen before the group.",
	glow = "Default: the Glow row on Interface › Chat. The glow is in the message's chat colour.",
	toast = "A small note over the Chat Button with the message, while chat is hidden. Clicking it shows chat; it never opens the chat box.",
	showFor = "How long a Reveal shows chat. Default: Show For on Interface › Chat.",
	restart = "On: each new message of this kind starts Show For again. Off: chat goes when the first one's time is up.",
}

local function Cell(key, field, choices, about, extra)
	local default = CH.DefaultRule(key)[field]
	local cell = {
		choices = choices, about = about, default = default,
		get = function()
			local rule = Rule(key)
			return rule and rule[field]
		end,
		set = function(value)
			local rule = Rule(key)
			if rule then
				rule[field] = value
				Changed()
			end
		end,
	}
	for name, value in pairs(extra or {}) do
		cell[name] = value
	end
	return cell
end

local function ShowForCell(key)
	return {
		choices = ShowForChoices(key), about = ABOUT.showFor, default = "default",
		get = function()
			local rule = Rule(key)
			return rule and rule.delay or "default"
		end,
		set = function(value)
			local rule = Rule(key)
			if rule then
				rule.delay = value ~= "default" and value or nil
				Changed()
			end
		end,
	}
end

local function MessageRows()
	local rows = {}
	local actions = Labelled(CH.Actions, CH.ActionLabels)
	local glows = Labelled(CH.RuleGlows, CH.RuleGlowLabels)
	for _, entry in ipairs(CH.MessageSources) do
		local key = entry[1]
		table.insert(rows, UI.CellsRow({
			label = NAMES[key] or Title(entry[2]), key = key,
			cells = {
				Cell(key, "action", actions, ABOUT.action),
				Cell(key, "glow", glows, ABOUT.glow),
				Cell(key, "toast", ON_OFF, ABOUT.toast),
				ShowForCell(key),
				Cell(key, "refresh", ON_OFF, ABOUT.restart),
			},
		}))
	end
	return rows
end

local function GroupRows()
	local rows = {}
	local glows = Labelled(CH.RuleGlows, CH.RuleGlowLabels)
	for _, entry in ipairs(CH.EventSources) do
		local key = entry[1]
		local leave = key == "leave"
		local actions = leave and Labelled(CH.LeaveActions, CH.LeaveActionLabels) or Labelled(CH.Actions, CH.ActionLabels)
		table.insert(rows, UI.CellsRow({
			label = Title(entry[2]), key = key,
			cells = {
				Cell(key, "action", actions, leave and (ABOUT.action .. " " .. ABOUT.leave) or ABOUT.action),
				Cell(key, "glow", glows, ABOUT.glow),
				ShowForCell(key),
			},
		}))
	end
	return rows
end

-- A plain setting row on these pages (the engine's settings table).
local function Setting(kind, label, read, write, default, about, extra)
	local row = { label = label, kind = kind, default = default, about = about, get = read,
		set = function(value)
			write(value)
			CH.SettingChanged(nil)
		end }
	for name, value in pairs(extra or {}) do
		row[name] = value
	end
	return row
end

local function Sample(label, test, about)
	return { label = label, kind = "text", openLabel = "Show", get = function() return "Next time chat is hidden" end,
		open = function()
			test()
			ns.Log("ui", "chat hide: %s", label)
			local page = UI.CurrentPage and UI.CurrentPage()
			if page then
				UI.ShowResult(page, "It shows the next time chat is hidden, within a minute.")
			end
		end,
		about = about }
end

local FOR_NOW = "An older Forever Chat Toggle is loaded, so these wait: they take over once it is 0.14 or off (Interface › Chat)."
local function Sub(text)
	return function()
		return CH.StandsDown() and FOR_NOW or text
	end
end

UI.ChatRulesPage = UI.AddPage({
	section = "Interface",
	tab = "Chat Rules", hidden = true, settings = true, back = UI.ChatPage,
	title = "Chat Rules",
	sub = "What each kind of message, and each group event, does while chat is hidden.",
	Build = function(page, frame)
		local settings = CH.Settings
		UI.StandardPage(page, frame, {
			{
				{ "Messages", MessageRows(), columns = { { "When It Arrives", 114 }, { "Glow", 72 }, { "Toast", 52 }, { "Show For", 72 }, { "Restart On New", 114 } } },
				{ "Groups and Invites", GroupRows(), columns = { { "When It Happens", 112 }, { "Glow", 72 }, { "Show For", 72 } } },
				{ "Toasts", {
					Setting("slider", "Toast Time", function() return settings().toastLife end, function(value) settings().toastLife = value end,
						ns.defaults.chatHide.toastLife, "How long a toast stays over the Chat Button.",
						{ min = 2, max = 30, step = 1, format = Seconds }),
					Setting("slider", "Most Toasts", function() return settings().toastMax end, function(value) settings().toastMax = value end,
						ns.defaults.chatHide.toastMax, "How many toasts show at once; the oldest goes first.",
						{ min = 1, max = 5, step = 1 }),
					Sample("Show Sample Toast", function() CH.Toast.Test() end, "A sample toast shows the next time chat is hidden, so you can see where they go."),
				} },
			},
		})
		page.subText:SetText(Sub(page.sub)())
	end,
})

-- Interface › Activity Feed: one switch per source, its options under it.
local function FeedRows()
	local rows = {}
	for _, source in ipairs(CH.Feed.sources) do
		local id = source.id
		local function Saved()
			return CH.Settings().feed.sources[id]
		end
		table.insert(rows, Setting("toggle", Title(source.label),
			function() return Saved().enabled end, function(value) Saved().enabled = value end,
			source.default ~= false, source.tip))
		for _, option in ipairs(source.options or {}) do
			table.insert(rows, Setting("choice", Title(option.label),
				function() return Saved()[option.key] end, function(value) Saved()[option.key] = value end,
				option.default, option.tip, {
					indent = true, choices = Labelled(option.values, option.labels),
					dim = function() return not Saved().enabled end,
				}))
		end
	end
	return rows
end

UI.ActivityFeedPage = UI.AddPage({
	section = "Interface",
	tab = "Activity Feed", hidden = true, settings = true, back = UI.ChatPage,
	title = "Activity Feed",
	sub = "Shown where chat would be, only while chat is hidden. Chat still keeps everything.",
	Build = function(page, frame)
		local function Feed()
			return CH.Settings().feed
		end
		UI.StandardPage(page, frame, {
			{
				{ "Sources", FeedRows() },
				{ "Entries", {
					Setting("slider", "Entry Time", function() return Feed().life end, function(value) Feed().life = value end,
						6, "How long a row stays before it fades.", { min = 2, max = 30, step = 1, format = Seconds }),
					Setting("slider", "Most Entries", function() return Feed().rows end, function(value) Feed().rows = value end,
						6, "How many rows show at once; the oldest goes first.", { min = 1, max = 10, step = 1 }),
					Sample("Show Sample", function() CH.Feed.Test() end, "Sample rows from every source that is on show the next time chat is hidden."),
				} },
			},
		})
		page.subText:SetText(Sub(page.sub)())
	end,
})
