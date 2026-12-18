-- A box of text to copy or paste: the debug log, the layout report, a profile to share or
-- one to import. UI.ShowText(title, text) shows text already selected, so Ctrl+C (or the
-- Steam keyboard's copy) takes it. UI.AskText(title, note, done) shows an empty box; A (or
-- Enter) passes what was pasted to done(text). B or Escape closes it.

local _, ns = ...

local part = ns.Part("CopyBox", { always = "a diagnostic: the copy box of /fpad debug and /fpad check, in both modes" })
local UI = ns.UI
local C = UI.COLOR

local box
local DrawLines -- (below: the read-only lines)
local NAME_W, NAME_H = 420, 150 -- (UI.AskName's size: a title, a note, one line to type in, the hints)

local function Make()
	box = CreateFrame("Frame", nil, UIParent)
	UI.Name(box, "textbox")
	box:SetSize(720, 460)
	box.fitW, box.fitH = 720, 460
	box:SetPoint("CENTER")
	UI.FitWatch(box, function() UI.Fit(box, "textbox", box.fitW, box.fitH) end) -- (a new resolution or UI scale)
	-- (Above everything of FamiliarPad's: the window is DIALOG, and Edit Mode's overlay FULLSCREEN_DIALOG with
	-- its panel 80 levels up, so a box in that strata was drawn behind the panel, seen 17 Dec. Raise didn't help.)
	box:SetFrameStrata("TOOLTIP")
	box:EnableMouse(true)
	box:EnableGamePadButton(true)
	UI.Background(box, C.window)
	box:Hide()
	box.title = UI.Text(box, "GameFontNormalLarge", C.gold)
	box.title:SetPoint("TOPLEFT", 20, -16)
	box.note = UI.Text(box, "GameFontHighlightSmall", C.muted)
	box.note:SetPoint("TOPLEFT", box.title, "BOTTOMLEFT", 0, -6)
	box.note:SetWidth(680)
	box.note:SetJustifyH("LEFT")

	local scroll = CreateFrame("ScrollFrame", nil, box, "ScrollFrameTemplate")
	UI.Name(scroll, "textbox.scroll")
	scroll:SetPoint("TOPLEFT", 20, -64)
	scroll:SetPoint("BOTTOMRIGHT", -40, 50)
	local edit = CreateFrame("EditBox", nil, scroll)
	UI.Name(edit, "textbox.edit")
	edit:SetMultiLine(true)
	-- (No length limit: the check's report and the log are thousands of letters.)
	edit:SetMaxLetters(0)
	edit:SetAutoFocus(false)
	-- (As Hitlist's copy box, which shows its text in the game: ChatFontSmall, a width and no
	-- height of its own. FamiliarPad's had a height and showed nothing, 8 Dec.)
	edit:SetFontObject("ChatFontSmall")
	edit:SetWidth(650)
	scroll:SetScrollChild(edit)
	box.edit = edit

	box.hints = UI.Text(box, "GameFontHighlight", C.text)
	box.hints:SetPoint("BOTTOMRIGHT", -20, 16)

	-- A name: one line in the game's text box (InputBoxTemplate, as the game's Edit Mode dialogs), only for
	-- UI.AskName. The game's rename box is 260 x 32, 30 letters.
	local name = CreateFrame("EditBox", nil, box, "InputBoxTemplate")
	UI.Name(name, "textbox.name")
	name:SetSize(NAME_W - 48, 32)
	name:SetPoint("TOPLEFT", 26, -66)
	name:SetAutoFocus(false)
	name:SetFontObject("ChatFontNormal")
	name:Hide()
	box.name = name

	local function Done()
		local done = box.done
		local from = name:IsShown() and name or edit
		box:Hide()
		if done then
			done(from:GetText() or "")
		end
	end
	for _, field in ipairs({ edit, name }) do
		field:SetScript("OnEscapePressed", function() box:Hide() end)
		field:SetScript("OnEnterPressed", function()
			if box.done then Done() end
		end)
	end
	local function Pad(self, key)
		if not InCombatLockdown() then -- blocked in combat
			self:SetPropagateKeyboardInput(false)
		end
		local spot = UI.KeySpot(key)
		if spot == "right" or spot == "menu" then
			box:Hide()
		elseif spot == "bottom" and box.done then
			Done()
		elseif box.pages and (spot == "lb" or spot == "rb") then
			-- (the debug log's pages: page 1 is the newest, so L1 goes back in time)
			local page = box.page + (spot == "lb" and 1 or -1)
			if box.pages[page] then
				box.page = page
				box.ShowPage()
			end
		elseif box.list and box.list:IsShown() and (spot == "up" or spot == "down" or spot == "lb" or spot == "rb") then
			local step = (spot == "up" or spot == "down") and 1 or #box.list.rows - 1
			box.list.top = box.list.top + ((spot == "up" or spot == "lb") and -step or step)
			DrawLines()
		end
	end
	box:SetScript("OnGamePadButtonDown", Pad)
	-- (The text has the focus while the box shows, so the pad's presses can come to it and not
	-- to the box: it answers them the same way, or B couldn't close the box.)
	for _, field in ipairs({ edit, name }) do
		if field.EnableGamePadButton then
			field:EnableGamePadButton(true)
			field:SetScript("OnGamePadButtonDown", Pad)
		end
	end
	box.Done = Done
	UI.AddRoot(box)
end

-- (the author's screenshots read FamiliarPad's colours lighter than set, 10 Dec: GAME_FACTS "Colours".)
-- A strip of swatches above the text, each one solid, its set value written under it, and
-- the game's own yellow text at the end. In a screenshot, the grey reading 808080 means the
-- screen is true and only FamiliarPad's look is off; reading lighter means the whole screen is
-- lifted (HDR or the game's gamma). list: { { name, { r, g, b } }, ... }.
local SWATCH_W, SWATCH_H, SWATCH_GAP = 64, 28, 10
local function Hex(rgb)
	return ("%02x%02x%02x"):format(math.floor(rgb[1] * 255 + 0.5), math.floor(rgb[2] * 255 + 0.5), math.floor(rgb[3] * 255 + 0.5))
end
UI.SwatchHex = Hex
local function Swatches(list)
	local strip = box.swatches
	if not strip then
		strip = CreateFrame("Frame", nil, box)
		UI.Name(strip, "textbox.swatches")
		strip:SetPoint("TOPLEFT", 20, -64)
		strip:SetSize(680, SWATCH_H + 34)
		strip.cells = {}
		strip.game = UI.Text(strip, "GameFontNormal")
		box.swatches = strip
	end
	for index, entry in ipairs(list) do
		local cell = strip.cells[index]
		if not cell then
			cell = { fill = strip:CreateTexture(nil, "ARTWORK") }
			cell.fill:SetSize(SWATCH_W, SWATCH_H)
			cell.fill:SetPoint("TOPLEFT", (index - 1) * (SWATCH_W + SWATCH_GAP), 0)
			cell.label = UI.Text(strip, "GameFontHighlightSmall", C.text)
			cell.label:SetPoint("TOP", cell.fill, "BOTTOM", 0, -3)
			cell.label:SetWidth(SWATCH_W)
			strip.cells[index] = cell
		end
		cell.fill:SetColorTexture(entry[2][1], entry[2][2], entry[2][3], 1)
		cell.label:SetText(entry[1] .. "\n" .. Hex(entry[2]))
		cell.fill:Show()
		cell.label:Show()
	end
	for index = #list + 1, #strip.cells do
		strip.cells[index].fill:Hide()
		strip.cells[index].label:Hide()
	end
	-- (the game's own yellow, drawn by the game's font object with no colour of FamiliarPad's)
	strip.game:ClearAllPoints()
	strip.game:SetPoint("TOPLEFT", #list * (SWATCH_W + SWATCH_GAP), -6)
	strip.game:SetText("Game yellow")
	strip:Show()
end

local function Hints(asking)
	return asking and ("{bottom} " .. (type(asking) == "string" and asking or "Import") .. "    {right} Back") or "{right} Back"
end

-- The big box (text to copy or paste, lines) or the small one (a name): its size, and which field shows.
local function Mode(naming)
	local width, height = 720, 460
	if naming then
		width, height = NAME_W, NAME_H
	end
	box.fitW, box.fitH = width, height
	box:SetSize(width, height)
	box.name:SetShown(naming)
	if naming then
		box.edit:GetParent():Hide()
		if box.list then box.list:Hide() end
		if box.swatches then box.swatches:Hide() end
	end
	box.note:SetWidth(width - 40)
end

function UI.ShowText(title, text, note, swatches)
	if not box then
		Make()
	end
	Mode(false)
	box.done = nil
	box.pages = nil
	-- (the text sits under the swatch strip while it shows)
	local scroll = box.edit:GetParent()
	scroll:ClearAllPoints()
	scroll:SetPoint("TOPLEFT", 20, swatches and -132 or -64)
	scroll:SetPoint("BOTTOMRIGHT", -40, 50)
	if swatches then
		Swatches(swatches)
	elseif box.swatches then
		box.swatches:Hide()
	end
	box.title:SetText(title)
	box.note:SetText(note or "The text is selected: copy it with Ctrl+C (on a Steam Deck, the Steam keyboard's copy).")
	box.hints:SetText(Hints(false))
	-- (Shown first, then the text: set while the box was hidden, the game drew none of it,
	-- seen 8 Dec. Hitlist's copy box, which works in the game, does it in this order.)
	if box.list then box.list:Hide() end
	scroll:Show()
	UI.Fit(box, "textbox", box.fitW, box.fitH) -- (UI/Fit.lua: the one sizing rule)
	box:Show()
	box.edit:SetText(text or "")
	box.edit:HighlightText()
	box.edit:SetFocus()
	-- (How much of a long text the game keeps in the box: the check's report, 11 KB, showed
	-- nothing in the author's game, 8 to 11 Dec. GAME_FACTS waits on these numbers.)
	ns.Log("ui", "copy box %q: %d letters given, %s kept, %s tall", tostring(title), #(text or ""),
		tostring(box.edit.GetNumLetters and box.edit:GetNumLetters()), tostring(box.edit:GetHeight()))
	return box
end

-- A long text a page at a time (the debug log, ns.LogPages): one page in the copy box, page 1 first, {lb} and {rb}
-- to the next and back. One long text drew nothing in the box in the author's game (Core/Log.lua, LogPages).
function UI.ShowPages(title, pages, note)
	local function ShowPage()
		local index = box.page
		UI.ShowText(title, pages[index], note)
		box.pages, box.page = pages, index
		box.edit:GetParent():SetVerticalScroll(0)
		if #pages > 1 then
			box.hints:SetText(("Page %d of %d    {lb} Older    {rb} Newer    {right} Back"):format(index, #pages))
		end
	end
	if not box then
		Make()
	end
	box.page = 1
	box.ShowPage = ShowPage
	ShowPage()
	return box
end

-- Read-only lines in the same box (the check's report): plain text in a list the D-pad moves,
-- never one long text in the copy box, which drew nothing of the report in the author's game. A long
-- line is broken: "heading: a, b, c" becomes the heading, then one item per line under it;
-- anything else wraps at a word, so no line is longer than UI.LINE_MAX letters.
UI.LINE_MAX = 110
local LINE_H = 16
function UI.BreakLines(text)
	local out = {}
	for line in (tostring(text or "") .. "\n"):gmatch("([^\n]*)\n") do
		if #line <= UI.LINE_MAX then
			table.insert(out, line)
		else
			local head, items = line:match("^(.*:%s)(.+)$")
			local short = items and #head <= UI.LINE_MAX and items:find(", ")
			for item in ((items or "") .. ", "):gmatch("(.-), ") do
				if #item > 60 then short = false end
			end
			if short then
				table.insert(out, (head:gsub("%s+$", "")))
				for item in (items .. ", "):gmatch("(.-), ") do
					table.insert(out, "        " .. item)
				end
			else
				local rest = line
				while #rest > UI.LINE_MAX do
					local cut = rest:sub(1, UI.LINE_MAX):match("^.*() ") or UI.LINE_MAX
					table.insert(out, rest:sub(1, cut - 1))
					rest = "    " .. rest:sub(cut + 1)
				end
				table.insert(out, rest)
			end
		end
	end
	if out[#out] == "" then
		table.remove(out)
	end
	return out
end

function DrawLines()
	local list = box.list
	local total = #list.all
	list.top = math.max(1, math.min(list.top, math.max(1, total - #list.rows + 1)))
	for index, row in ipairs(list.rows) do
		local line = list.all[list.top + index - 1]
		row:SetText(line or "")
		row:SetShown(line ~= nil)
	end
	local last = math.min(total, list.top + #list.rows - 1)
	box.hints:SetText(("Lines %d to %d of %d    {up} {down} Move    {lb} {rb} Page    {right} Back"):format(list.top, last, total))
end

function UI.ShowLines(title, text, note, swatches)
	if not box then
		Make()
	end
	Mode(false)
	box.done = nil
	box.pages = nil
	local scroll = box.edit:GetParent()
	scroll:Hide()
	if swatches then
		Swatches(swatches)
	elseif box.swatches then
		box.swatches:Hide()
	end
	local list = box.list
	if not list then
		list = CreateFrame("Frame", nil, box)
		UI.Name(list, "textbox.lines")
		list.rows = {}
		box.list = list
	end
	list:ClearAllPoints()
	list:SetPoint("TOPLEFT", 20, swatches and -132 or -64)
	list:SetPoint("BOTTOMRIGHT", -20, 50)
	local count = math.floor((box.fitH - (swatches and 132 or 64) - 50) / LINE_H)
	for index = 1, count do
		local row = list.rows[index]
		if not row then
			row = list:CreateFontString(nil, "OVERLAY", "ChatFontSmall")
			UI.Name(row, "textbox.line")
			row:SetJustifyH("LEFT")
			row:SetWordWrap(false)
			row:SetWidth(680)
			list.rows[index] = row
		end
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", 0, -(index - 1) * LINE_H)
		row:Show()
	end
	for index = count + 1, #list.rows do
		list.rows[index]:Hide()
		list.rows[index] = nil
	end
	list.all, list.top = UI.BreakLines(text), 1
	box.title:SetText(title)
	box.note:SetText(note or "")
	list:Show()
	UI.Fit(box, "textbox", box.fitW, box.fitH)
	box:Show()
	DrawLines()
	return box
end

-- (yes: the word for {bottom}, Import if nil: Rename's box says Save.)
function UI.AskText(title, note, done, yes)
	if not box then
		Make()
	end
	Mode(false)
	box.done = done
	box.pages = nil
	if box.swatches then box.swatches:Hide() end
	local scroll = box.edit:GetParent()
	scroll:ClearAllPoints()
	scroll:SetPoint("TOPLEFT", 20, -64)
	scroll:SetPoint("BOTTOMRIGHT", -40, 50)
	box.title:SetText(title)
	box.note:SetText(note or "")
	box.hints:SetText(Hints(yes or true))
	if box.list then box.list:Hide() end
	scroll:Show()
	box:Show()
	box:Raise()
	box.edit:SetText("")
	box.edit:SetFocus()
	return box
end

-- A name to type (Rename Layout, Rename Bar Layout, a group's name): the small box, one line, the old name
-- in it and selected, as the game's rename dialog. done(text) on {bottom} or Enter; at most letters letters.
function UI.AskName(title, note, old, done, yes, letters)
	if not box then
		Make()
	end
	Mode(true)
	box.done = done
	box.pages = nil
	box.title:SetText(title)
	box.note:SetText(note or "")
	box.hints:SetText(Hints(yes or "Save"))
	box.name:SetMaxLetters(letters or 30)
	UI.Fit(box, "textbox", box.fitW, box.fitH)
	box:Show()
	box.name:SetText(old or "")
	box.name:HighlightText()
	box.name:SetFocus()
	return box
end

function UI.TextBox()
	return box
end
