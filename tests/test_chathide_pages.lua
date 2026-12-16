-- Hide Chat's pages (spec doc "Hide Chat", board HideChat): Interface › Chat's Hide Chat and Chat
-- Button groups, Interface › Chat Rules (a table row per source: the D-pad goes cell to cell, Cross
-- opens a cell's choices, Triangle puts one back, Reset takes the row as one setting), Interface ›
-- Activity Feed; each writes FamiliarPad's profile and the engine reads it. Every page passes the
-- layout check at the three screen sizes.

function BeforeLoad()
	MOCK.geometry = true
end

local function ByLabel(page)
	local rows = {}
	for _, row in ipairs(page.rows) do
		rows[row.label] = row
	end
	return rows
end

local function Layout(UI, page, name)
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("%s %dx%d: %s"):format(name, size[1], size[2], problem.text))
		end
	end
end

local function HintWords(UI, page, row)
	local words = {}
	for _, hint in ipairs(UI.RowHints(page, row)) do
		words[hint[2]] = hint[1]
	end
	return words
end

function Run(ns)
	local UI, CH = ns.UI, ns.ChatHide
	ns.db.welcomed = true
	check(CH.Running(), "Hide Chat runs (Forever Chat Toggle not loaded)")
	local settings = ns.db.chatHide

	-- Interface › Chat
	UI.Open("Interface", "Chat")
	local page = UI.CurrentPage()
	equal(page.tab, "Chat", "Interface › Chat opens")
	local rows = ByLabel(page)
	for _, label in ipairs({ "Keep Chat Hidden", "Reveal While Typing", "Pause While Reading", "Show For", "Chat Fade",
		"Glow", "Glow Strength", "Pulse Time", "Button Opacity", "Fade Until Pointed At", "Faded Opacity" }) do
		check(rows[label] and UI.RowShown(rows[label]), label .. " is on Interface › Chat")
	end
	for _, label in ipairs({ "Forever Chat Toggle", "Hide Chat", "Copy From Forever Chat Toggle" }) do
		check(rows[label] and not UI.RowShown(rows[label]), label .. " shows only while Forever Chat Toggle is loaded")
	end
	rows["Show For"].set(10)
	equal(settings.delay, 10, "Show For writes the profile")
	equal(UI.RowValue(rows["Show For"]), "10 s", "in seconds")
	equal(rows["Show For"].default, 3, "Show For's default: Forever Chat Toggle's 3 s")
	equal(UI.RowValue(rows["Glow Strength"]), "85%", "Glow Strength in percent")
	rows.Glow.set("off")
	check(UI.RowDimmed(rows["Glow Strength"]) and UI.RowDimmed(rows["Pulse Time"]), "Glow Off greys Glow Strength and Pulse Time")
	rows.Glow.set("steady")
	check(not UI.RowDimmed(rows["Glow Strength"]) and UI.RowDimmed(rows["Pulse Time"]), "Steady: Pulse Time stays grey")
	rows.Glow.set("pulse")
	check(UI.RowDimmed(rows["Faded Opacity"]), "Faded Opacity grey until Fade Until Pointed At is On")
	rows["Fade Until Pointed At"].set(true)
	check(not UI.RowDimmed(rows["Faded Opacity"]), "and live once it is")
	rows["Keep Chat Hidden"].set(true)
	check(CH.ManualHidden() and rows["Keep Chat Hidden"].get() == true, "Keep Chat Hidden On: a manual hide")
	rows["Keep Chat Hidden"].set(false)
	check(not CH.ManualHidden(), "Off resumes automatic reveals")
	Layout(UI, page, "Chat")
	local chatPage = page
	local interfaceTabs = 0
	for _, each in ipairs(UI.pages) do
		if each.section == "Interface" and not each.hidden then interfaceTabs = interfaceTabs + 1 end
	end
	check(interfaceTabs <= 11, "Interface has at most eleven tabs (with Immersion): twelve overflow the tab row at 1280 wide")
	check(rows["Chat Rules"] and rows["Activity Feed"], "Chat Rules and Activity Feed open from rows on Chat")

	-- Interface › Chat › Chat Rules
	UI.Select(page, rows["Chat Rules"].index)
	UI.RowPad(page, "bottom")
	page = UI.CurrentPage()
	equal(page.tab, "Chat Rules", "Interface › Chat Rules opens")
	rows = ByLabel(page)
	local tables = 0
	for _, row in ipairs(page.rows) do
		if row.kind == "cells" then tables = tables + 1 end
	end
	equal(tables, 20, "16 message sources and 4 group events, one table row each")
	for _, label in ipairs({ "Whisper", "Battle.net Whisper", "Party Leader", "Raid Warning", "Instance Leader", "Text Emote", "Public Channels",
		"Invite Received", "Join Party", "Join Raid", "Leave Group", "Toast Time", "Most Toasts", "Show Sample Toast" }) do
		check(rows[label] ~= nil, label .. " is a row, in Title Case")
	end
	local party = rows.Party
	equal(#party.cells, 5, "a message: When It Arrives, Glow, Toast, Show For, Restart On New")
	equal(party.columns[5][1], "Restart On New", "its columns come from its table")
	equal(#rows["Join Raid"].cells, 3, "a group event: When It Happens, Glow, Show For")
	equal(UI.RowValue(party), "Glow Only · Default · Off · Default · Off", "Party's defaults, as the board")
	equal(UI.RowValue(rows.Whisper), "Glow Only · Default · On · Default · Off", "whispers toast by default")
	equal(UI.RowValue(rows.Say), "Ignore · Off · Off · Default · Off", "Say: Ignore")
	equal(UI.RowValue(rows["Leave Group"]), "Restore Solo · Default · Default", "Leave Group: Restore Solo")
	local leaveWords = {}
	for _, choice in ipairs(rows["Leave Group"].cells[1].choices) do leaveWords[choice[2]] = true end
	check(leaveWords["Restore Solo"], "Leave Group can Restore Solo")
	equal(#party.cells[1].choices, 4, "a message's When It Arrives: four choices")

	-- The pad on the table: Up / Down rows, Left / Right cells, Cross the list, Triangle one cell back.
	UI.Select(page, party.index)
	page.cell = 1
	local hints = HintWords(UI, page, party)
	check(hints.Move == "dpad" and hints.Change == "bottom" and hints["Reset To Default"] == "top", "a table row's hints: Move, Change, Reset To Default")
	check(party.frame.cells[1].edge:IsShown() and not party.frame.cells[2].edge:IsShown(), "the focused cell has the gold edge")
	UI.RowPad(page, "bottom")
	check(UI.ChoiceListShown(), "Cross opens the cell's choices in the choice list")
	UI.ChoiceListPad("down")
	UI.ChoiceListPad("bottom")
	check(not UI.ChoiceListShown(), "Cross picks and closes it")
	equal(CH.Settings().rules.PARTY.action, "temporary", "Party: Reveal, in the rules the engine reads")
	equal(party.frame.cells[1].value:GetText(), "Reveal", "the cell says so")
	check(UI.RowChanged(party) and party.frame.changed:IsShown(), "the row has the gold dot")
	equal(page.resetRow.get(), "1 changed \226\128\186", "Reset Chat Rules counts it")
	check(page.about:GetText():find("When It Arrives for Party", 1, true) ~= nil, "About names the cell")
	equal(page.default:GetText(), "Default: Glow Only · changed (the gold dot)", "and its default, and that it is changed")
	UI.RowPad(page, "dright")
	equal(page.cell, 2, "Right goes to the next cell")
	check(party.frame.cells[2].edge:IsShown() and not party.frame.cells[1].edge:IsShown(), "the edge follows")
	-- (The author, 12 Dec: only the row looked picked. The cell has the game's list highlight and a gold
	-- word, the row's other cells go muted, and the column's name over it turns gold.)
	check(party.frame.cells[2].lit:IsShown() and not party.frame.cells[1].lit:IsShown(), "the picked cell has the list highlight")
	local cr = party.frame.cells[2].value:GetTextColor()
	local or1 = party.frame.cells[1].value:GetTextColor()
	check(math.abs(cr - UI.COLOR.gold[1]) < 0.01 and math.abs(or1 - UI.COLOR.muted[1]) < 0.01, "its word is gold, the others muted")
	local names = party.heading and party.heading.cellNames
	check(names and #names == 5, "the table's column names are kept with its heading")
	check(math.abs(names[2]:GetTextColor() - UI.COLOR.gold[1]) < 0.01 and math.abs(names[1]:GetTextColor() - UI.COLOR.muted[1]) < 0.01,
		"the picked cell's column name is gold")
	equal(CH.Settings().rules.PARTY.action, "temporary", "moving changes nothing")
	UI.RowPad(page, "dright")
	UI.RowPad(page, "dright")
	equal(page.cell, 4, "Show For")
	UI.RowPad(page, "dright")
	UI.RowPad(page, "dright")
	equal(page.cell, 5, "the last cell stops at the edge")
	UI.RowPad(page, "dleft")
	UI.RowPad(page, "bottom")
	UI.ChoiceListPad("down")
	UI.ChoiceListPad("down")
	UI.ChoiceListPad("bottom")
	equal(CH.Settings().rules.PARTY.delay, 1, "Show For: 1 s on Party")
	UI.RowPad(page, "top")
	equal(CH.Settings().rules.PARTY.delay, nil, "Triangle puts that cell back: Default")
	equal(CH.Settings().rules.PARTY.action, "temporary", "and leaves the others")
	UI.RowPad(page, "down")
	equal(page.cell, 4, "down a row the column stays")
	party.set(party.default)
	equal(UI.RowValue(party), "Glow Only · Default · Off · Default · Off", "Reset takes the row as one setting")
	check(not UI.RowChanged(party), "no gold dot")
	-- Setting a rule tells the engine (Forever Chat Toggle's "rules" change: reveals start over).
	rows.Whisper.cells[1].set("keep")
	equal(CH.Settings().rules.WHISPER.action, "keep", "a cell's set writes the rule")
	rows.Whisper.cells[1].set(rows.Whisper.cells[1].default)
	rows["Toast Time"].set(12)
	equal(settings.toastLife, 12, "Toast Time")
	Layout(UI, page, "Chat Rules")

	UI.Pad("right")
	check(UI.CurrentPage() == chatPage, "Back goes to Interface › Chat")

	-- Interface › Chat › Activity Feed
	ByLabel(chatPage)["Activity Feed"].open()
	page = UI.CurrentPage()
	equal(page.tab, "Activity Feed", "Interface › Activity Feed opens")
	rows = ByLabel(page)
	for _, label in ipairs({ "Item Pickups", "Minimum Quality", "Money", "Currencies", "Honor", "Experience", "Reputation",
		"Skill Increases", "Quests", "Show", "Entry Time", "Most Entries", "Show Sample" }) do
		check(rows[label] ~= nil, label .. " is a row")
	end
	equal(UI.RowValue(rows["Minimum Quality"]), "Poor", "Minimum Quality: Poor")
	rows["Item Pickups"].set(false)
	equal(CH.Settings().feed.sources.items.enabled, false, "a source's switch writes the feed's settings")
	check(UI.RowDimmed(rows["Minimum Quality"]), "its option greys while it is off")
	rows["Item Pickups"].set(true)
	rows.Show.set("accepted")
	equal(CH.Settings().feed.sources.quests.show, "accepted", "Quests › Show: Accepted")
	equal(UI.RowValue(rows.Show), "Accepted", "in words")
	rows["Entry Time"].set(9)
	equal(CH.Settings().feed.life, 9, "Entry Time")
	rows["Show Sample"].open()
	check(CH.Feed.pending ~= nil, "Show Sample queues samples for the next hide")
	Layout(UI, page, "Activity Feed")

	-- Reset Everything and Search reach both, though they are not on the tab row.
	local snapshot = UI.SettingsSnapshot()
	check(snapshot["Interface › Activity Feed › Show"] == "accepted", "Before Reset keeps an Activity Feed setting")
	rows = ByLabel(UI.ChatRulesPage)
	rows.Guild.cells[1].set("keep")
	snapshot = UI.SettingsSnapshot()
	equal(snapshot["Interface › Chat Rules › Guild"], "keep|default|false|default|false", "and a Chat Rules row, as one setting")
	rows.Guild.set(rows.Guild.default)

	-- Reset from defaults: Forever Chat Toggle's.
	CH.ResetDefaults()
	equal(CH.Settings().feed.sources.quests.show, "both", "the engine's reset puts the feed back too")
	equal(CH.Settings().rules.PARTY.action, "notify", "and the rules")
end
