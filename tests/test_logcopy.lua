-- /fpad debug copy (the author, 16 Dec: it opened an empty box). His log was the full 3,000 lines, 325 KB, handed
-- to the copy box as one text, and the game drew none of it. The box now gets one page at a time, newest first,
-- small enough to draw, each with what FamiliarPad ran on; an empty log shows the check's results, never nothing.

function Run(ns)
	local UI = ns.UI
	local function Shown()
		local box = UI.TextBox()
		check(box and box:IsShown(), "the copy box shows")
		check(box.edit:GetParent():IsShown(), "as text to copy")
		return box, box.edit:GetText() or ""
	end

	-- Debug off, nothing kept: the box still has something to send.
	check(not ns.DebugOn(), "Debug starts off")
	equal(#FamiliarPadDB.debug.lines, 0, "the log starts empty")
	SlashCmdList.FAMILIARPAD("debug copy")
	local box, text = Shown()
	contains(text, "FamiliarPad ", "what FamiliarPad ran on")
	contains(text, "Addons:", "the other add-ons")
	contains(text, "Debug: Off", "that Debug is off")
	contains(text, "/fpad debug, play until it goes wrong", "and how to record")
	contains(text, " check ", "with Debug off and an empty log, the check's results")
	contains(text, "OK  ", "its lines that passed")

	-- A full log of long lines, as in the author's saved file: one page in the box, never the lot.
	SlashCmdList.FAMILIARPAD("debug clear")
	FamiliarPadDB.debug.max = 3000
	for i = 1, 3000 do
		table.insert(FamiliarPadDB.debug.lines, ("%8.3f input   line %d %s"):format(i / 10, i, string.rep("x", 90)))
	end
	SlashCmdList.FAMILIARPAD("debug copy")
	box, text = Shown()
	check(#text <= ns.LOG_PAGE_LETTERS + 1000, ("one page, not the whole log (%d letters given)"):format(#text))
	local count = select(2, text:gsub("input   line ", ""))
	check(count > 0 and count <= ns.LOG_PAGE_LINES, ("at most %d lines of the log (%d)"):format(ns.LOG_PAGE_LINES, count))
	contains(text, "line 3000 ", "the newest line on the first page")
	contains(text, "Lines " .. (3001 - count) .. " to 3000 of 3000 (page 1 of", "says which lines")
	contains(text, "FamiliarPad ", "each page says what FamiliarPad ran on")
	check(box.edit.highlighted, "selected, to copy")
	contains(box.hints:GetText(), "Older", "the pad pages back")

	-- {lb} goes back in time, {rb} forward, and no further than the newest.
	box:GetScript("OnGamePadButtonDown")(box, "PADLSHOULDER")
	local older = box.edit:GetText()
	contains(older, "line " .. (3000 - count) .. " ", "L1: the lines before")
	lacks(older, "line 3000 ", "and not the newest")
	contains(box.hints:GetText(), "Page 2 of", "the page shows")
	box.edit:GetScript("OnGamePadButtonDown")(box.edit, "PADRSHOULDER")
	contains(box.edit:GetText(), "line 3000 ", "R1: back to the newest (the text has the focus, and answers too)")
	box:GetScript("OnGamePadButtonDown")(box, "PADRSHOULDER")
	contains(box.edit:GetText(), "line 3000 ", "no page after the newest")

	-- Every line of the log is on one page, in order.
	local pages = ns.LogPages()
	local seen = 0
	for index = #pages, 1, -1 do
		check(#pages[index] <= ns.LOG_PAGE_LETTERS + 1000, "page " .. index .. " is small enough to draw")
		for number in pages[index]:gmatch("input   line (%d+) ") do
			seen = seen + 1
			equal(tonumber(number), seen, "line " .. seen .. " in its place")
			if tonumber(number) ~= seen then break end
		end
	end
	equal(seen, 3000, "all 3,000 lines across the pages")

	-- Another text in the same box has no pages.
	UI.ShowText("Profile", "x")
	check(box.pages == nil, "a plain text has no pages")
	box:GetScript("OnGamePadButtonDown")(box, "PADLSHOULDER")
	equal(box.edit:GetText(), "x", "and L1 leaves it be")
end
