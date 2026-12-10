-- The one setting row, used by every page: a label on the left and its control on the right
-- (toggle, choice, slider, open, text), 34 tall. Rows come in titled groups, groups in
-- columns, with the Preview and About panel on the right. The selected row has a gold edge;
-- the D-pad moves and changes, A chooses, X clears, Y puts the row back to its default.
--
-- A row: { label, kind, get = fn() value, set = fn(value), default, choices = { { value, text } },
--   min, max, step, format = fn(value) text, width = wide choice box (two small lines), about = "text", open = fn(), clear = fn(),
--   preview = fn(previewFrame) }

local _, ns = ...

-- One of the game's own texts by its global name, or the fallback if the game hasn't it.
function ns.GameText(global, fallback)
	local text = global and _G[global]
	return type(text) == "string" and text ~= "" and text or fallback
end
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local ASIDE_WIDTH = 280

local function ValueText(row)
	local value = row.get and row.get()
	if row.format then
		return row.format(value)
	end
	if row.kind == "toggle" then
		return value and "On" or "Off"
	elseif row.kind == "choice" then
		for _, choice in ipairs(row.choices) do
			if choice[1] == value then
				return choice[2]
			end
		end
	end
	return value ~= nil and tostring(value) or ""
end

local function Refresh(row)
	local frame = row.frame
	frame.value:SetText(ValueText(row))
	if row.kind == "toggle" then
		local on = row.get()
		UI.Fill(frame.knob, on and C.gold or C.line)
		-- (A switch: the dot sits right when On, left when Off. A plain filled box read as a
		-- yellow square in the game, 8 Dec.)
		UI.Fill(frame.dot, on and C.window or C.muted)
		frame.dot:ClearAllPoints()
		frame.dot:SetPoint(on and "RIGHT" or "LEFT", frame.knob, on and "RIGHT" or "LEFT", on and -3 or 3, 0)
	elseif row.kind == "slider" then
		local value = row.get() or row.min
		local share = (value - row.min) / math.max(row.max - row.min, 0.0001)
		frame.fill:SetWidth(math.max(1, 120 * share))
	end
end
UI.RefreshRow = Refresh

-- THE list row (a setting, a pick list's line, the Interact lines, the Rules, the Rings list,
-- Search's results were six copies): a button the row's width, filled and edged in gold on the
-- left while it is the one selected (UI.ListRowOn). What it shows is the caller's.
function UI.ListRow(parent, name, height)
	local row = CreateFrame("Button", nil, parent)
	UI.Name(row, name)
	row:SetHeight(height or S.row)
	row.bg = UI.Fill(row:CreateTexture(nil, "BACKGROUND"), C.selected)
	row.bg:SetAllPoints()
	row.edge = UI.Fill(row:CreateTexture(nil, "ARTWORK"), C.gold)
	row.edge:SetPoint("TOPLEFT")
	row.edge:SetPoint("BOTTOMLEFT")
	row.edge:SetWidth(3)
	return row
end

function UI.ListRowOn(row, on)
	row.bg:SetShown(on and true or false)
	row.edge:SetShown(on and true or false)
end

local function MakeRow(parent, row, index)
	local frame = UI.ListRow(parent, "setting.row")
	row.frame = frame
	if index > 1 then
		UI.Line(frame, "TOP")
	end
	frame.label = UI.Text(frame, "GameFontHighlight", C.text)
	frame.label:SetPoint("LEFT", 12, 0)
	frame.label:SetText(row.label)
	frame.value = UI.Text(frame, "GameFontHighlight", C.text)
	frame.value:SetJustifyH("RIGHT")
	if row.kind == "toggle" then
		frame.knob = frame:CreateTexture(nil, "ARTWORK")
		frame.knob:SetSize(34, 18)
		frame.knob:SetPoint("RIGHT", -12, 0)
		frame.dot = frame:CreateTexture(nil, "OVERLAY")
		frame.dot:SetSize(12, 12)
		frame.value:SetPoint("RIGHT", frame.knob, "LEFT", -8, 0)
	elseif row.kind == "slider" then
		frame.track = UI.Fill(frame:CreateTexture(nil, "ARTWORK"), C.line)
		frame.track:SetSize(120, 4)
		frame.track:SetPoint("RIGHT", -64, 0)
		frame.fill = UI.Fill(frame:CreateTexture(nil, "OVERLAY"), C.gold)
		frame.fill:SetHeight(4)
		frame.fill:SetPoint("LEFT", frame.track, "LEFT")
		frame.value:SetPoint("RIGHT", -12, 0)
	elseif row.kind == "choice" then
		frame.box = UI.Fill(frame:CreateTexture(nil, "ARTWORK"), C.box)
		frame.box:SetSize(row.width or 140, row.width and 30 or 24)
		frame.box:SetPoint("RIGHT", -24, 0)
		frame.value:ClearAllPoints()
		frame.value:SetPoint("CENTER", frame.box, "CENTER")
		frame.value:SetJustifyH("CENTER")
		if row.width then
			-- A wide choice holds the game's long option text on up to two small lines.
			frame.value:SetFontObject("GameFontHighlightSmall")
			frame.value:SetWidth(row.width - 12)
			frame.value:SetWordWrap(true)
		end
	else
		frame.value:SetPoint("RIGHT", -12, 0)
	end
	frame:SetScript("OnClick", function()
		UI.Select(row.page, row.index)
		UI.RowPad(row.page, "bottom")
	end)
	Refresh(row)
	return frame
end

-- A titled group of rows under parent, width wide; returns the group frame and its height.
-- An Advanced group (advanced = true) shows only in the Advanced view, and the D-pad skips its
-- rows in the Simple view; it goes last in its column so nothing moves when it hides.
function UI.Group(page, parent, title, rows, width, advanced)
	local group = CreateFrame("Frame", nil, parent)
	UI.Name(group, "setting.group")
	group:SetWidth(width)
	local heading = UI.Text(group, "GameFontNormalSmall", C.muted)
	heading:SetPoint("TOPLEFT", 2, 0)
	heading:SetText(title:upper())
	local box = CreateFrame("Frame", nil, group)
	UI.Name(box, "setting.box")
	box:SetPoint("TOPLEFT", 0, -S.header)
	box:SetPoint("TOPRIGHT", 0, -S.header)
	box:SetHeight(#rows * S.row)
	if advanced then
		page.advancedGroups = page.advancedGroups or {}
		table.insert(page.advancedGroups, group)
	end
	for index, row in ipairs(rows) do
		row.page = page
		row.advanced = advanced or nil
		table.insert(page.rows, row)
		row.index = #page.rows
		local frame = MakeRow(box, row, index)
		frame:SetPoint("TOPLEFT", 0, -(index - 1) * S.row)
		frame:SetPoint("TOPRIGHT", 0, -(index - 1) * S.row)
	end
	local height = S.header + #rows * S.row
	group:SetHeight(height)
	return group, height
end

local function Shown(row)
	return not row.advanced or ns.db.advanced
end
UI.RowShown = Shown

-- A docked page (page.live, UI/Live.lua): the same groups and rows in one column, 470 wide, with
-- About this setting under them and no Preview box, since the real thing shows the change. A
-- column longer than the screen scrolls: the rows that fit show, and the list follows the row
-- picked. (Rows are shown and hidden, never clipped, so the layout check sees what a player does.)
local function Arrange(page)
	local items, at = {}, nil
	for _, item in ipairs(page.items) do
		item.frame:Hide()
		if not item.advanced or ns.db.advanced then
			table.insert(items, item)
			if item.row and item.row.index == page.selected then
				at = #items
			end
		end
	end
	at = at or 1
	local room = UI.DockRoom and UI.DockRoom() or 400
	local first = math.max(1, math.min(page.first or 1, #items))
	if at <= first then
		first = (items[at - 1] and items[at - 1].heading) and at - 1 or at -- (a group's first row brings its heading)
	end
	local function Last(from)
		local used, last = 0, from - 1
		for index = from, #items do
			local height = items[index].height + (index > from and items[index].space or 0)
			if used + height > room then
				break
			end
			used, last = used + height, index
		end
		return last
	end
	while Last(first) < at and first < at do
		first = first + 1
	end
	page.first = first
	local last, y = Last(first), 0
	for index = first, last do
		local item = items[index]
		y = y + (index > first and item.space or 0)
		item.frame:ClearAllPoints()
		item.frame:SetPoint("TOPLEFT", page.body, "TOPLEFT", 0, -y)
		item.frame:SetPoint("TOPRIGHT", page.body, "TOPRIGHT", 0, -y)
		item.frame:Show()
		y = y + item.height
	end
	page.scrollTop:ClearAllPoints()
	page.scrollTop:SetPoint("TOPRIGHT", page.body, "TOPRIGHT", 17, 0)
	page.scrollBottom:ClearAllPoints()
	page.scrollBottom:SetPoint("TOPRIGHT", page.body, "TOPRIGHT", 17, -math.max(y - 1, 40))
	page.scroll:Set(first, last - first + 1, #items)
end
UI.ArrangeDocked = Arrange

local function DockedPage(page, frame, columns)
	page.rows, page.items = {}, {}
	local body = CreateFrame("Frame", nil, frame)
	UI.Name(body, "page.body")
	body:SetPoint("TOPLEFT", S.pad, -14)
	body:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -S.pad, UI.DOCK.about)
	page.body = body
	for _, column in ipairs(columns) do
		for _, group in ipairs(column) do
			local heading = CreateFrame("Frame", nil, body)
			UI.Name(heading, "setting.heading")
			heading:SetHeight(S.header)
			heading.text = UI.Text(heading, "GameFontNormalSmall", C.muted)
			heading.text:SetPoint("TOPLEFT", 2, 0)
			heading.text:SetText(group[1]:upper())
			table.insert(page.items, { frame = heading, height = S.header, heading = true, space = 12, advanced = group.advanced })
			for index, row in ipairs(group[2]) do
				row.page = page
				row.advanced = group.advanced or nil
				table.insert(page.rows, row)
				row.index = #page.rows
				table.insert(page.items, { frame = MakeRow(body, row, index), height = S.row, row = row, advanced = group.advanced })
			end
		end
	end
	-- (The scroll bar sits in the margin right of the rows, between two marks Arrange moves.)
	-- (They are the page's, not the body's: the margin is outside the body.)
	page.scrollTop, page.scrollBottom = CreateFrame("Frame", nil, frame), CreateFrame("Frame", nil, frame)
	page.scrollTop:SetSize(1, 1)
	page.scrollBottom:SetSize(1, 1)
	page.scrollTop:SetPoint("TOPRIGHT", body, "TOPRIGHT", 17, 0)
	page.scrollBottom:SetPoint("TOPRIGHT", body, "TOPRIGHT", 17, -40)
	page.scroll = UI.ScrollBar(page.scrollTop, page.scrollBottom)

	local aside = CreateFrame("Frame", nil, frame)
	UI.Name(aside, "aside")
	aside:SetPoint("BOTTOMLEFT")
	aside:SetPoint("BOTTOMRIGHT")
	aside:SetHeight(UI.DOCK.about - 10)
	UI.Background(aside, C.panel)
	UI.Line(aside, "TOP")
	local width = UI.DOCK.width - 2 * S.pad
	local aboutTitle = UI.Text(aside, "GameFontNormalSmall", C.muted)
	aboutTitle:SetPoint("TOPLEFT", S.pad, -12)
	aboutTitle:SetText("ABOUT THIS SETTING")
	page.about = UI.Text(aside, "GameFontHighlight", C.text)
	page.about:SetPoint("TOPLEFT", aboutTitle, "BOTTOMLEFT", 0, -6)
	page.about:SetWidth(width)
	page.about:SetJustifyH("LEFT")
	page.default = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	page.default:SetPoint("TOPLEFT", page.about, "BOTTOMLEFT", 0, -6)
	page.liveNote = UI.Text(aside, "GameFontHighlightSmall", C.gold)
	page.liveNote:SetPoint("BOTTOMLEFT", S.pad, 10)
	page.liveNote:SetWidth(width)
	page.liveNote:SetJustifyH("LEFT")
	page.liveNote:SetText(page.live.note or "Live: the change shows on your screen at once.")
end

-- A page laid out the usual way: its title and line, then columns of groups, then the aside.
-- columns = { { { title, rows }, ... }, ... }.
function UI.StandardPage(page, frame, columns)
	if page.docking then
		return DockedPage(page, frame, columns)
	end
	page.rows = {}
	local heading = UI.Text(frame, "GameFontNormalHuge", C.text)
	heading:SetPoint("TOPLEFT", S.pad, -18)
	heading:SetText(page.title or page.section)
	local sub = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	sub:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -4)
	sub:SetText(page.sub or "")

	local aside = CreateFrame("Frame", nil, frame)
	UI.Name(aside, "aside")
	aside:SetPoint("TOPRIGHT")
	aside:SetPoint("BOTTOMRIGHT")
	aside:SetWidth(ASIDE_WIDTH)
	UI.Background(aside, C.panel)
	UI.Line(aside, "LEFT")
	local previewTitle = UI.Text(aside, "GameFontNormalSmall", C.muted)
	previewTitle:SetPoint("TOPLEFT", S.pad, -18)
	previewTitle:SetText("PREVIEW")
	page.preview = CreateFrame("Frame", nil, aside)
	UI.Name(page.preview, "aside.preview")
	page.preview:SetPoint("TOPLEFT", S.pad, -40)
	page.preview:SetSize(ASIDE_WIDTH - 2 * S.pad, 150)
	UI.Background(page.preview, C.box)
	local aboutTitle = UI.Text(aside, "GameFontNormalSmall", C.muted)
	aboutTitle:SetPoint("TOPLEFT", page.preview, "BOTTOMLEFT", 0, -18)
	aboutTitle:SetText("ABOUT THIS SETTING")
	if page.live then
		-- (the author, 8 Dec: the page keeps its layout; a button starts the live preview, on the screen
		-- itself, and Back leaves it.)
		page.liveHint = UI.Text(aside, "GameFontNormal", C.gold)
		page.liveHint:SetPoint("TOPLEFT", page.preview, "BOTTOMLEFT", 0, -12)
		page.liveHint:SetWidth(ASIDE_WIDTH - 2 * S.pad)
		page.liveHint:SetJustifyH("LEFT")
		page.liveHint:SetText("{r3} Live Preview: see it on your screen as you change it")
		aboutTitle:SetPoint("TOPLEFT", page.liveHint, "BOTTOMLEFT", 0, -18)
	end
	page.about = UI.Text(aside, "GameFontHighlight", C.text)
	page.about:SetPoint("TOPLEFT", aboutTitle, "BOTTOMLEFT", 0, -8)
	page.about:SetWidth(ASIDE_WIDTH - 2 * S.pad)
	page.about:SetJustifyH("LEFT")
	page.default = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	page.default:SetPoint("TOPLEFT", page.about, "BOTTOMLEFT", 0, -8)

	local body = CreateFrame("Frame", nil, frame)
	UI.Name(body, "page.body")
	body:SetPoint("TOPLEFT", S.pad, -76)
	body:SetPoint("BOTTOMRIGHT", aside, "BOTTOMLEFT", -S.pad, S.pad)
	local available = UI.WINDOW.width - ASIDE_WIDTH - 2 * S.pad
	local width = math.floor((available - S.gap * (#columns - 1)) / #columns)
	for c, column in ipairs(columns) do
		local y = 0
		for _, group in ipairs(column) do
			local frameGroup, height = UI.Group(page, body, group[1], group[2], width, group.advanced)
			frameGroup:SetPoint("TOPLEFT", (c - 1) * (width + S.gap), -y)
			y = y + height + 12
		end
	end
end

local function Describe(page, row)
	if not page.about then
		return
	end
	page.about:SetText(row and row.about or "")
	if page.docking and UI.Live then
		UI.Live.Label(page, row and (row.label .. ": " .. ValueText(row)) or nil)
	end
	if row and row.default ~= nil then
		local saved = row.get
		local text
		row.get = function() return row.default end
		text = ValueText(row)
		row.get = saved
		page.default:SetText("Default: " .. text)
	else
		page.default:SetText("")
	end
	if page.preview then
		-- Every setting has a preview (the author's rule, 8 Dec: many boxes showed nothing). Each
		-- drawing has its own frame in the box, so one never shows through another: the row's own,
		-- else the page's, else the setting's value drawn big (UI.ValuePreview).
		local draw = row and (row.preview or page.Preview or UI.ValuePreview)
		page.previewParts = page.previewParts or {}
		for _, part in pairs(page.previewParts) do
			part:Hide()
		end
		if draw then
			local part = page.previewParts[draw]
			if not part then
				part = CreateFrame("Frame", nil, page.preview)
				UI.Name(part, "preview.part")
				part:SetAllPoints()
				page.previewParts[draw] = part
			end
			part:Show()
			draw(part, row)
		end
	end
end

-- A setting's value drawn big, for a setting with no picture of its own: a switch, a slider's
-- track with where the default sits, or each choice with the one picked lit.
function UI.ValuePreview(part, row)
	if not part.value then
		part.title = UI.Text(part, "GameFontNormal", C.gold)
		part.title:SetPoint("TOPLEFT", 12, -12)
		part.title:SetPoint("TOPRIGHT", -12, -12)
		part.title:SetJustifyH("LEFT")
		part.title:SetWordWrap(false)
		part.value = UI.Text(part, "GameFontHighlightLarge", C.text)
		part.value:SetPoint("TOPLEFT", part.title, "BOTTOMLEFT", 0, -10)
		part.value:SetPoint("TOPRIGHT", part.title, "BOTTOMRIGHT", 0, -10)
		part.value:SetJustifyH("LEFT")
		part.value:SetWordWrap(false)
		part.track = UI.Fill(part:CreateTexture(nil, "ARTWORK"), C.line)
		part.track:SetPoint("BOTTOMLEFT", 12, 34)
		part.track:SetPoint("BOTTOMRIGHT", -12, 34)
		part.track:SetHeight(8)
		part.fill = UI.Fill(part:CreateTexture(nil, "ARTWORK", nil, 1), C.gold)
		part.fill:SetPoint("TOPLEFT", part.track)
		part.fill:SetPoint("BOTTOMLEFT", part.track)
		part.tick = UI.Fill(part:CreateTexture(nil, "OVERLAY"), C.text)
		part.tick:SetSize(2, 16)
		part.tickText = UI.Text(part, "GameFontHighlightSmall", C.muted)
		part.tickText:SetPoint("TOP", part.tick, "BOTTOM", 0, -2)
		part.knob = UI.Fill(part:CreateTexture(nil, "ARTWORK"), C.line)
		part.knob:SetSize(64, 30)
		part.knob:SetPoint("BOTTOMLEFT", 12, 24)
		part.dot = UI.Fill(part:CreateTexture(nil, "OVERLAY"), C.muted)
		part.dot:SetSize(24, 24)
		part.choices = {}
	end
	part.title:SetText(row.label or "")
	part.value:SetText(ValueText(row))
	local kind = row.kind
	local slider = kind == "slider" and row.min and row.max
	part.track:SetShown(slider and true or false)
	part.fill:SetShown(slider and true or false)
	part.tick:SetShown(slider and row.default ~= nil)
	part.tickText:SetShown(slider and row.default ~= nil)
	if slider then
		local width = math.max(1, (part:GetWidth() or 200) - 24)
		local function At(value)
			return math.max(0, math.min(1, ((value or row.min) - row.min) / math.max(row.max - row.min, 0.0001))) * width
		end
		part.fill:SetWidth(math.max(1, At(row.get())))
		if row.default ~= nil then
			part.tick:ClearAllPoints()
			part.tick:SetPoint("CENTER", part.track, "LEFT", At(row.default), 0)
			part.tickText:SetText("Default")
		end
	end
	local toggle = kind == "toggle"
	part.knob:SetShown(toggle)
	part.dot:SetShown(toggle)
	if toggle then
		local on = row.get() and true or false
		UI.Fill(part.knob, on and C.gold or C.line)
		UI.Fill(part.dot, on and C.window or C.muted)
		part.dot:ClearAllPoints()
		part.dot:SetPoint(on and "RIGHT" or "LEFT", part.knob, on and "RIGHT" or "LEFT", on and -3 or 3, 0)
	end
	local choices = kind == "choice" and row.choices or {}
	part.value:SetShown(kind ~= "choice")
	local value = kind == "choice" and row.get() or nil
	local previous
	for index = 1, math.max(#choices, #part.choices) do
		local choice = choices[index]
		local text = part.choices[index]
		if choice and index <= 5 then
			if not text then
				text = UI.Text(part, "GameFontHighlight", C.text)
				text:SetJustifyH("LEFT")
				text:SetWordWrap(false)
				part.choices[index] = text
			end
			text:ClearAllPoints()
			text:SetPoint("TOPLEFT", previous or part.title, "BOTTOMLEFT", previous and 0 or 0, previous and -6 or -10)
			text:SetPoint("RIGHT", part, "RIGHT", -12, 0)
			local on = choice[1] == value
			text:SetText((on and "|cfff0b44c> " or "|cff6b7480  ") .. choice[2] .. "|r")
			text:Show()
			previous = text
		elseif text then
			text:Hide()
		end
	end
end

function UI.Select(page, index, step)
	if #page.rows == 0 then
		return
	end
	for _, group in ipairs(page.advancedGroups or {}) do
		group:SetShown(ns.db.advanced and true or false)
	end
	index = math.max(1, math.min(#page.rows, index))
	if not Shown(page.rows[index]) then
		-- (the nearest row the view shows, the way the D-pad went first)
		local found
		for _, direction in ipairs({ step or 1, -(step or 1) }) do
			local at = index
			while not found and page.rows[at] do
				if Shown(page.rows[at]) then
					found = at
				end
				at = at + direction
			end
		end
		if not found then
			return
		end
		index = found
	end
	page.selected = index
	for i, row in ipairs(page.rows) do
		local on = i == index
		UI.ListRowOn(row.frame, on)
	end
	if page.items then
		Arrange(page)
	end
	Describe(page, page.rows[index])
end

local function Change(row, delta)
	if row.kind == "toggle" then
		row.set(not row.get())
	elseif row.kind == "choice" then
		local value, list = row.get(), row.choices
		local at = 1
		for i, choice in ipairs(list) do
			if choice[1] == value then
				at = i
			end
		end
		row.set(list[(at - 1 + delta) % #list + 1][1])
	elseif row.kind == "slider" then
		local value = (row.get() or row.min) + delta * (row.step or 1)
		row.set(math.max(row.min, math.min(row.max, math.floor(value / (row.step or 1) + 0.5) * (row.step or 1))))
	else
		return false
	end
	ns.Log("ui", "%s: %s", row.label, ValueText(row))
	Refresh(row)
	return true
end
UI.RowValue, UI.ChangeRow = ValueText, Change

-- The pad on a page of rows.
function UI.RowPad(page, spot)
	local row = page.rows[page.selected or 1]
	if spot == "up" or spot == "down" then
		local step = spot == "up" and -1 or 1
		local at = (page.selected or 1) + step
		while page.rows[at] and not Shown(page.rows[at]) do
			at = at + step
		end
		if page.rows[at] then
			UI.Select(page, at, step)
		end
	elseif not row then
		return
	elseif spot == "dleft" or spot == "dright" then
		Change(row, spot == "dleft" and -1 or 1)
		Describe(page, row)
	elseif spot == "bottom" then
		if row.open then
			row.open()
		else
			Change(row, 1)
		end
	elseif spot == "top" and row.default ~= nil and row.set then
		row.set(row.default)
		Refresh(row)
		ns.Log("ui", "%s: back to default", row.label)
	elseif spot == "left" and row.clear then
		row.clear()
		Refresh(row)
	end
end

-- THE pick list (the Interact picker, the Rule picker and the Rings manager's Items were three
-- near copies): rows of a picture and a name, group headings between them, a gold edge on the
-- one picked, a note on the right, and a scroll bar when it is longer than the rows shown.
-- It lives on the page: page.list (entries: { text, icon or atlas } or { header }), page.at,
-- page.top, page.lines, page.empty.
--   UI.PickLines(page, frame, { visible, height, name, width, place = function(line, index),
--     choose = function() }): builds the rows. A click picks the row and chooses.
--   UI.PickDraw(page, note): draws page.list; note(entry) gives a row's right-hand text.
--   UI.PickMove(page, spot): D-pad up or down, over the headings. True when it was one of them.
-- A list that opens and closes (Keybindings › Binds): an entry { fold = key, text, open } is a
-- row that can be picked, drawn with a chevron (right: closed, down: open), and any entry's
-- level (1, 2) sets it in under its fold. What is under a closed fold is the page's to leave out.
-- options.noteWidth: room kept for the right-hand note; options.keySize: its buttons' size.
function UI.PickLines(page, frame, options)
	local height = options.height or S.smallRow
	local icon = height >= S.row and 24 or 20
	page.lines, page.pickVisible = {}, options.visible
	for index = 1, options.visible do
		local line = UI.ListRow(frame, options.name, height)
		options.place(line, index)
		line.icon = line:CreateTexture(nil, "ARTWORK")
		line.icon:SetSize(icon, icon)
		line.icon:SetPoint("LEFT", 10, 0)
		line.count = UI.Text(line, "GameFontHighlight", C.muted)
		line.count:SetPoint("RIGHT", -12, 0)
		line.count:SetJustifyH("RIGHT")
		line.text = UI.Text(line, "GameFontHighlight", C.text)
		line.text:SetPoint("LEFT", line.icon, "RIGHT", 10, 0)
		line.text:SetWidth(options.width - 110)
		line.text:SetJustifyH("LEFT")
		line.text:SetWordWrap(false)
		line.textWidth = options.width - 110 - (options.noteWidth or 0)
		line.count.keySize = options.keySize
		line:SetScript("OnClick", function()
			page.at = page.top + index - 1
			options.choose()
		end)
		page.lines[index] = line
	end
	page.empty = UI.Text(frame, "GameFontHighlight", C.muted)
	page.empty:SetPoint("TOPLEFT", page.lines[1], "TOPLEFT", 10, -10)
	page.empty:SetWidth(options.width - 20)
	page.empty:SetJustifyH("LEFT")
	page.empty:SetText("Nothing here yet.")
end

-- A fold's chevron, where a row's picture goes: pointing right while closed, down while open.
local FOLD_INDENT = 22
local function FoldMark(line, open)
	local mark = line.fold
	if not mark then
		mark = CreateFrame("Frame", nil, line)
		UI.Name(mark, "pick.fold", "overlay")
		mark:SetSize(12, 12)
		mark:SetPoint("CENTER", line.icon, "CENTER")
		mark.lines = {}
		for index = 1, 2 do
			mark.lines[index] = mark:CreateLine(nil, "OVERLAY")
			mark.lines[index]:SetThickness(2)
			mark.lines[index]:SetColorTexture(C.muted[1], C.muted[2], C.muted[3], 1)
		end
		line.fold = mark
	end
	mark.open = open and true or false
	for index, each in ipairs(mark.lines) do
		local side = index == 1 and -1 or 1
		if open then
			each:SetStartPoint("CENTER", mark, 5 * side, 3)
			each:SetEndPoint("CENTER", mark, 0, -3)
		else
			each:SetStartPoint("CENTER", mark, -3, 5 * side)
			each:SetEndPoint("CENTER", mark, 3, 0)
		end
	end
	mark:Show()
end

function UI.PickDraw(page, note)
	local list, visible = page.list, page.pickVisible
	if list[page.at] and list[page.at].header then
		page.at = page.at + 1
	end
	page.at = math.max(1, math.min(page.at, math.max(#list, 1)))
	page.top = math.max(1, math.min(page.top, page.at))
	if page.at > page.top + visible - 1 then
		page.top = page.at - visible + 1
	end
	for index, line in ipairs(page.lines) do
		local at = page.top + index - 1
		local entry = list[at]
		line:SetShown(entry ~= nil)
		if entry then
			local on = not entry.header and at == page.at
			local indent = (entry.level or 0) * FOLD_INDENT
			line.icon:SetPoint("LEFT", 10 + indent, 0)
			line.text:SetWidth(line.textWidth - indent)
			line.icon:SetShown(not entry.fold and (entry.icon ~= nil or entry.atlas ~= nil))
			if entry.fold then
				FoldMark(line, entry.open)
			elseif line.fold then
				line.fold:Hide()
			end
			if entry.atlas then
				line.icon:SetAtlas(entry.atlas)
			elseif entry.icon then
				line.icon:SetTexture(entry.icon)
			end
			line.text:SetText(entry.header and ("|cff9aa3ad" .. entry.header:upper() .. "|r") or entry.text or "?")
			line.count:SetText(not entry.header and note and note(entry) or "")
			UI.ListRowOn(line, on)
		end
	end
	page.scroll = page.scroll or UI.ScrollBar(page.lines[1], page.lines[visible])
	page.scroll:Set(page.top, visible, #list)
	page.empty:SetShown(#list == 0)
end

function UI.PickMove(page, spot)
	if spot ~= "up" and spot ~= "down" then
		return false
	end
	local step = spot == "up" and -1 or 1
	local at = page.at + step
	if page.list[at] and page.list[at].header then
		at = at + step
	end
	if page.list[at] then
		page.at = at
	end
	return true
end
