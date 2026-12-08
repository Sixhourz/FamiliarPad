-- The one setting row, used by every page: a label on the left and its control on the right
-- (toggle, choice, slider, open, text), 34 tall. Rows come in titled groups, groups in
-- columns, with the Preview and About panel on the right. The selected row has a gold edge;
-- the D-pad moves and changes, A chooses, X clears, Y puts the row back to its default.
--
-- A row: { label, kind, get = fn() value, set = fn(value), default, choices = { { value, text } },
--   min, max, step, format = fn(value) text, width = wide choice box (two small lines), about = "text", open = fn(), clear = fn(),
--   preview = fn(previewFrame) }

local _, ns = ...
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

local function MakeRow(parent, row, index)
	local frame = CreateFrame("Button", nil, parent)
	UI.Name(frame, "setting.row")
	frame:SetHeight(S.row)
	row.frame = frame
	frame.highlight = UI.Fill(frame:CreateTexture(nil, "BACKGROUND"), C.selected)
	frame.highlight:SetAllPoints()
	frame.edge = UI.Fill(frame:CreateTexture(nil, "ARTWORK"), C.gold)
	frame.edge:SetPoint("TOPLEFT")
	frame.edge:SetPoint("BOTTOMLEFT")
	frame.edge:SetWidth(3)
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

-- A page laid out the usual way: its title and line, then columns of groups, then the aside.
-- columns = { { { title, rows }, ... }, ... }.
function UI.StandardPage(page, frame, columns)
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
	if row and row.preview and page.preview then
		row.preview(page.preview)
	end
end

local function Shown(row)
	return not row.advanced or ns.db.advanced
end
UI.RowShown = Shown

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
		row.frame.highlight:SetShown(on)
		row.frame.edge:SetShown(on)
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
