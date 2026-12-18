-- The one setting row, used by every page: a label on the left and its control on the right
-- (toggle, choice, slider, open, text), 36 tall. Rows come in titled groups, all in one column
-- (redesign group 1, promise 13: focus goes the way you press, Up and Down move, Left and Right
-- change the value and never move focus), with the About panel on the right (and a Live
-- Preview card on top of it, on a page whose settings show on the screen itself). The row with
-- focus is filled and outlined in gold; the D-pad moves and changes, A chooses, X clears, Y puts
-- the row back to its default. A column longer than the page scrolls.
--
-- A row: { label, kind, get = fn() value, set = fn(value), default, choices = { { value, text } },
--   min, max, step, format = fn(value) text, width = wide choice box (two small lines), about = "text", open = fn(), clear = fn(),
--   icon = fn() texture (a picture before the value), iconColour = fn() r, g, b (its tint),
--   a choice's third entry: its picture in the choice list, dim = fn() true while it does nothing (greyed,
--   and the pad leaves its value alone: Show For while the Target Tooltip is Off),
--   a choice with heading = true: a heading in the choice list, never a value (the Bar Layout list's Yours and
--   Ready-Made), choicesFn = fn() choices: read again each time the list opens, preview = fn(value or nil): the
--   choice list shows each choice through it as the pointer moves and sets only on Choose (nil: the preview
--   ends), listOnly: Left / Right leave it alone, only the list changes it (a value with side effects) }

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. A widget maker: the scripts it sets run on frames under ns.Layer.)
ns.Part("Rows")

local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local ASIDE_WIDTH = UI.COLUMN.aside

local CellsText -- (a table row's values in words: below)

local function ValueText(row)
	if row.kind == "cells" then
		return CellsText(row)
	end
	local value = row.get and row.get()
	if row.format then
		return row.format(value)
	end
	if row.kind == "toggle" then
		return value and "On" or "Off"
	elseif row.kind == "choice" then
		for _, choice in ipairs(row.choices) do
			if choice[1] == value and not choice.heading then
				return choice[2]
			end
		end
	end
	return value ~= nil and tostring(value) or ""
end

local DIM_ALPHA = 0.5

local function Dimmed(row)
	return row.dim ~= nil and row.dim() and true or false
end
UI.RowDimmed = Dimmed

local Describe, ListDraw -- (the mouse's parts, made before them, use them)

-- A colour seen at DIM_ALPHA over the window, drawn solid (a greyed switch: its track is three
-- parts that overlap, and see-through parts showed the overlaps as lighter bands. The author's
-- screenshot, 12 Dec, Dark Edge on Interface › Crosshair.)
local function Greyed(colour)
	local w = C.window
	return { colour[1] * DIM_ALPHA + w[1] * (1 - DIM_ALPHA), colour[2] * DIM_ALPHA + w[2] * (1 - DIM_ALPHA),
		colour[3] * DIM_ALPHA + w[3] * (1 - DIM_ALPHA), 1 }
end

local RefreshCells -- (below)

local function Refresh(row)
	if row.cellOf then
		return Refresh(row.cellOf) -- (one cell's choice list closing: its table row redraws)
	end
	if row.kind == "cells" then
		return RefreshCells(row)
	end
	local frame = row.frame
	if row.Label then
		-- (A row whose name comes from the game each time: Minimap's tracking types.)
		row.label = row.Label() or row.label
		frame.label:SetText(row.label)
	end
	local dimmed = Dimmed(row)
	if row.kind == "toggle" then
		-- (Its words greyed and its switch drawn solid in greyed colours, never see-through.)
		frame:SetAlpha(1)
		frame.label:SetAlpha(dimmed and DIM_ALPHA or 1)
		frame.value:SetAlpha(dimmed and DIM_ALPHA or 1)
	else
		frame:SetAlpha(dimmed and DIM_ALPHA or 1)
	end
	frame.value:SetText(ValueText(row))
	if frame.changed then
		frame.changed:SetShown(UI.RowChanged and UI.RowChanged(row) or false)
	end
	-- (The tab's Reset row counts the changed ones: it says so again.)
	local reset = row.page and row.page.resetRow
	if reset and reset ~= row and reset.frame then
		reset.frame.value:SetText(ValueText(reset))
	end
	if frame.icon then
		-- (A row whose value is an action shows its picture before the name: Interact's On an Enemy.)
		local icon = row.icon()
		frame.icon:SetShown(icon ~= nil)
		frame.icon:SetTexture(icon)
		if row.iconColour then
			frame.icon:SetVertexColor(row.iconColour())
		end
	end
	if row.kind == "toggle" then
		local on = row.get()
		-- (A switch: a round-ended track, green On and grey Off, with a dark dot right when On and
		-- left when Off. The square track and the light dot on light grey read as blocks in the
		-- game, Off brighter than On: the author's screenshot, 10 Dec.)
		local colour = on and C.green or C.edge
		for _, part in ipairs(frame.track) do
			UI.Fill(part, dimmed and Greyed(colour) or colour)
		end
		UI.Fill(frame.dot, C.window)
		frame.dot:ClearAllPoints()
		frame.dot:SetPoint("CENTER", on and frame.track[3] or frame.track[2], "CENTER")
	elseif row.kind == "slider" then
		local value = row.get() or row.min
		UI.SliderSet(frame.slider, (value - row.min) / math.max(row.max - row.min, 0.0001))
	end
end
UI.RefreshRow = Refresh

-- THE list row (a setting, a pick list's line, the Interact lines, the Rules, the Rings list,
-- Search's results were six copies): a button the row's width, filled and outlined in gold
-- (2 thick: 9.4 to 1 on the window) while it has focus (UI.ListRowOn). The one focus look of
-- the Style board. What it shows is the caller's.
-- (The look pass: under the outline, the game's own row highlight, options_list_active, a gold
-- line and a faint gold wash, over a dark fill. The focus glides to a row on a single press:
-- UI.Glide.)
function UI.ListRow(parent, name, height)
	local row = CreateFrame("Button", nil, parent)
	UI.Name(row, name)
	row:SetHeight(height or S.row)
	row.bg = UI.Fill(row:CreateTexture(nil, "BACKGROUND"), C.selected)
	row.bg:SetAllPoints()
	row.edge = UI.Outline(row, 2)
	row.edge:SetShown(false)
	row.bg:Hide()
	row.focusParts = { row.bg }
	if UI.HasArt("options_list_active") then
		UI.Fill(row.bg, UI.FOCUS_FILL)
		row.wash = row:CreateTexture(nil, "BACKGROUND", nil, 3)
		row.wash:SetAtlas("options_list_active")
		row.wash:SetAllPoints()
		row.wash:Hide()
		table.insert(row.focusParts, row.wash)
	end
	for _, line in ipairs(row.edge.lines) do
		table.insert(row.focusParts, line)
	end
	return row
end
UI.FOCUS_FILL = { 0, 0, 0, 0.25 } -- (under the game's wash: text on it 9.7 to 1, measured)

function UI.ListRowOn(row, on)
	row.bg:SetShown(on and true or false)
	row.edge:SetShown(on and true or false)
	if row.wash then
		row.wash:SetShown(on and true or false)
	end
	if on then
		local parent = row:GetParent()
		UI.Glide(row, parent.padlineFocus)
		parent.padlineFocus = row
	end
end

local SWITCH_H = 18

-- A row's About text: words, or made when shown (from the binds as they are now: the author, 10 Dec,
-- "the About this setting also says the original bind").
function UI.RowAbout(row)
	if type(row.about) == "function" then
		return row.about()
	end
	return row.about
end

-- A small chevron beside a value's box, pointing out of it (the way Left / Right moves it).
local function Arrow(frame, box, side)
	local mark = CreateFrame("Frame", nil, frame)
	UI.Name(mark, "setting.chevron", "overlay")
	mark:SetSize(8, 12)
	mark:SetPoint(side == "LEFT" and "RIGHT" or "LEFT", box, side, side == "LEFT" and -4 or 4, 0)
	local out = side == "LEFT" and -1 or 1
	for index = 1, 2 do
		local line = mark:CreateLine(nil, "OVERLAY")
		line:SetThickness(2)
		line:SetColorTexture(C.edge[1], C.edge[2], C.edge[3], 1)
		line:SetStartPoint("CENTER", mark, -2 * out, index == 1 and 5 or -5)
		line:SetEndPoint("CENTER", mark, 2 * out, 0)
	end
	return mark
end

-- A choice's box takes what the row has left after its label and a gap, down to CHOICE_LEAST;
-- past that the label wraps instead. Never the two on top of each other (the author, 11 Dec: Camera's
-- wide box over its label, docked). Done again whenever the row's width changes.
local CHOICE_LEAST = 140
local CHOICE_RIGHT = 24 + 4 + 8 -- (the box's margin, and its right mark)
local CHOICE_LEFT = 4 + 8 -- (its left mark)
-- (row.indent: a setting that belongs to the row above it, drawn in from the left as the game's
-- Options draw theirs: Minions under Enemy Unit Nameplate.)
local LABEL_INDENT = 30
local function FitChoice(frame)
	local row = frame.row
	local width = frame:GetWidth()
	if not (row and frame.box and width and width > 0) then
		return
	end
	frame.label:SetWidth(0)
	frame.label:SetWordWrap(false)
	local wanted = row.width or CHOICE_LEAST
	local left = row.indent and LABEL_INDENT or 12
	local room = width - CHOICE_RIGHT - CHOICE_LEFT - S.gap - left - frame.label:GetStringWidth()
	local box = math.max(math.min(CHOICE_LEAST, wanted), math.min(wanted, math.floor(room)))
	frame.box:SetWidth(box)
	if row.width then
		frame.value:SetWidth(box - 12)
	end
	if box > room then
		frame.label:SetWidth(math.max(40, width - CHOICE_RIGHT - CHOICE_LEFT - S.gap - left - box))
		frame.label:SetWordWrap(true)
		frame.label:SetJustifyH("LEFT")
	end
end

-- A slider gives up width before its label does: on a narrow row (the docked live view, 470 wide)
-- a long name such as "Movement Face Angle Combat" ran into it (the author's screenshot, 12 Dec).
-- The slider takes what the row has left after its label and a gap, between SLIDER_LEAST and its
-- full SLIDER_W; past that, the label wraps onto two lines in the room left. Measured from the
-- label's real width, so the game's own font decides, not a guess.
local SLIDER_LEAST = 60
local SLIDER_LESS = 11 + 4 -- (the left arrow and its gap from the track)
local FitSlider
-- THE slider (overseer, the page layout batch, 11 Dec): the game's Minimal slider where it has
-- the art (MinimalSliderWithSteppersTemplate's pieces: the bar's three parts, its thumb, and its
-- Left / Right steppers as the marks that say Left and Right move it), with a fill to the value.
-- Without the art: a track, a lighter fill, a round knob and the chevrons. One part, every slider.
-- (100 wide, its left end where the 120 one's was, so labels keep their room; the value's room on
-- its right is what the 20 went to.)
local SLIDER_W, SLIDER_H = 100, 20
local SLIDER_VALUE_W = 50 -- (the value's room right of the slider)
local SLIDER_GAP = 9 + 4 + 8 -- (the right arrow, its gap from the track, and a gap before the value)
UI.SLIDER_ART = { bar = { "Minimal_SliderBar_Left", "_Minimal_SliderBar_Middle", "Minimal_SliderBar_Right" },
	thumb = "Minimal_SliderBar_Button", less = "Minimal_SliderBar_Button_Left", more = "Minimal_SliderBar_Button_Right" }
function UI.Slider(parent)
	local A = UI.SLIDER_ART
	local slider = CreateFrame("Frame", nil, parent)
	UI.Name(slider, "setting.slider")
	slider:SetSize(SLIDER_W, SLIDER_H)
	slider.padlineControl = true
	slider.bar = UI.Strip(slider, "ARTWORK", 0)
	local art = UI.HasArt(A.thumb, A.less, A.more) and slider.bar:Set(A.bar, 17, { bottom = (SLIDER_H - 17) / 2 })
	slider.art = art and true or false
	slider.inset = art and 5 or 0 -- (the bar's round ends)
	if not art then
		slider.track = UI.Fill(slider:CreateTexture(nil, "ARTWORK"), C.edge)
		slider.track:SetHeight(4)
		slider.track:SetPoint("LEFT")
		slider.track:SetPoint("RIGHT")
	end
	slider.fill = UI.Fill(slider:CreateTexture(nil, "ARTWORK", nil, 2), art and C.gold or C.text)
	slider.fill:SetHeight(art and 5 or 4)
	slider.fill:SetPoint("LEFT", slider.inset, 0)
	slider.knob = slider:CreateTexture(nil, "OVERLAY")
	if art then
		slider.knob:SetAtlas(A.thumb)
		slider.knob:SetSize(20, 19)
		slider.less, slider.more = slider:CreateTexture(nil, "ARTWORK"), slider:CreateTexture(nil, "ARTWORK")
		slider.less:SetAtlas(A.less)
		slider.less:SetSize(11, 19)
		slider.less:SetPoint("RIGHT", slider, "LEFT", -4, 0)
		slider.more:SetAtlas(A.more)
		slider.more:SetSize(9, 18)
		slider.more:SetPoint("LEFT", slider, "RIGHT", 4, 0)
	else
		slider.knob:SetSize(12, 12)
		UI.Fill(slider.knob, C.text)
		UI.Round(slider, slider.knob)
		slider.less, slider.more = Arrow(parent, slider, "LEFT"), Arrow(parent, slider, "RIGHT")
	end
	return slider
end
-- The mouse on a slider (promise 3): a press on it puts the value where the pointer is, and
-- holding the button drags it, one step at a time as the row's own steps; letting go ends it.
local function SlideTo(slider, row)
	local scale = slider:GetEffectiveScale() or 1
	local x = GetCursorPosition() / scale
	local left = slider:GetLeft()
	if not left then
		return
	end
	local room = (slider:GetWidth() or SLIDER_W) - 2 * slider.inset
	local share = math.max(0, math.min(1, (x - left - slider.inset) / room))
	local value = row.min + share * (row.max - row.min)
	if row.get() ~= UI.SliderValue(row, value) then
		UI.ChangeRow(row, 0, value)
		Describe(row.page, row)
	end
end
function UI.SliderMouse(slider, row)
	slider:EnableMouse(true)
	slider:SetScript("OnMouseDown", function(self, which)
		if which ~= "LeftButton" then
			return
		end
		UI.Select(row.page, row.index)
		SlideTo(self, row)
		self:SetScript("OnUpdate", function(me)
			if IsMouseButtonDown("LeftButton") then
				SlideTo(me, row)
			else
				me:SetScript("OnUpdate", nil)
			end
		end)
	end)
	slider:SetScript("OnMouseUp", function(self, which)
		self:SetScript("OnUpdate", nil)
		if which == "RightButton" then
			UI.Mouse.Press("right")
		end
	end)
	slider.padlineMouse = true
end
-- A slider's value snapped to the row's steps and kept in its range.
function UI.SliderValue(row, value)
	local step = row.step or 1
	value = math.floor(value / step + 0.5) * step
	value = math.floor(value * 1e6 + 0.5) / 1e6 -- (0.7, not 0.7000000000000001)
	return math.max(row.min, math.min(row.max, value))
end

-- share: 0 to 1 along the slider.
function UI.SliderSet(slider, share)
	share = math.max(0, math.min(1, share or 0))
	slider.share = share
	local room = (slider:GetWidth() or SLIDER_W) - 2 * slider.inset
	slider.fill:SetWidth(math.max(1, room * share))
	slider.knob:ClearAllPoints()
	slider.knob:SetPoint("CENTER", slider, "LEFT", slider.inset + room * share, 0)
end

FitSlider = function(frame)
	local row, slider = frame.row, frame.slider
	local width = frame:GetWidth()
	if not (row and slider and width and width > 0) then
		return
	end
	frame.label:SetWidth(0)
	frame.label:SetWordWrap(false)
	local left = row.indent and LABEL_INDENT or 12
	local labelWidth = frame.label:GetStringWidth() or 0
	local function Room(valueWidth)
		return width - (12 + valueWidth + SLIDER_GAP) - SLIDER_LESS - S.gap / 2 - left - labelWidth
	end
	-- (The value keeps its full room while the slider fits whole, so a page's sliders line up. When
	-- it doesn't, the value's room shrinks to the row's widest value, "180°", and the slider takes
	-- what that saves.)
	local valueWidth = SLIDER_VALUE_W
	if Room(valueWidth) < SLIDER_W and row.min and row.max then
		local widest, saved = 0, frame.value:GetText()
		for _, value in ipairs({ row.min, row.max, row.default or row.min }) do
			frame.value:SetText(row.format and row.format(value) or tostring(value))
			widest = math.max(widest, frame.value:GetStringWidth() or 0)
		end
		frame.value:SetText(saved)
		valueWidth = math.min(SLIDER_VALUE_W, math.ceil(widest) + 6)
	end
	frame.value:SetWidth(valueWidth)
	slider:ClearAllPoints()
	slider:SetPoint("RIGHT", -(12 + valueWidth + SLIDER_GAP), 0)
	local room = Room(valueWidth)
	local size = math.max(SLIDER_LEAST, math.min(SLIDER_W, math.floor(room)))
	if size ~= slider:GetWidth() then
		slider:SetWidth(size)
		UI.SliderSet(slider, slider.share)
	end
	if size > room then
		frame.label:SetWidth(math.max(40, math.floor(labelWidth + room - size))) -- (what is left of the row)
		frame.label:SetWordWrap(true)
		frame.label:SetJustifyH("LEFT")
	end
end

-- A TABLE ROW, kind "cells" (Hide Chat's Chat Rules, spec doc "Hide Chat", board HideChat E): a
-- name on the left and one labelled cell per column on the right, each a small choice. The group
-- gives the columns ({ "Messages", rows, columns = { { "When It Arrives", 104 }, ... } }), drawn as
-- small headings on the group's heading line, over their cells. The D-pad's Left / Right move from
-- cell to cell (page.cell, kept as Up / Down move, so a column can be gone down), {bottom} opens
-- that cell's choices in THE choice list, {top} puts that cell back. A row: { label, kind = "cells",
-- cells = { { choices = { { value, text } }, get, set, default, about } } }; each cell's column
-- name is the group's. The row's own get / set / default hold every cell at once, as words
-- ("notify|default|false"), so Reset <Tab>, the gold dot and Before Reset take it as one setting.
local CELL_H, CELL_GAP, CELL_RIGHT = 24, 8, 12
local function CellPlaces(columns)
	local places, x = {}, CELL_RIGHT
	for index = #columns, 1, -1 do
		places[index] = { right = x, width = columns[index][2] }
		x = x + columns[index][2] + CELL_GAP
	end
	return places, x -- (x: the room the cells take from the row's right edge)
end
UI.CellPlaces = CellPlaces

local function CellWord(cell, value)
	for _, choice in ipairs(cell.choices) do
		if choice[1] == value then
			return choice[2]
		end
	end
	return value ~= nil and tostring(value) or ""
end

-- Every cell's value as one string, and back.
local function CellsGet(row)
	local parts = {}
	for index, cell in ipairs(row.cells) do
		parts[index] = tostring(cell.get())
	end
	return table.concat(parts, "|")
end
local function CellsSet(row, text)
	local index = 0
	for part in (tostring(text) .. "|"):gmatch("([^|]*)|") do
		index = index + 1
		local cell = row.cells[index]
		if cell then
			for _, choice in ipairs(cell.choices) do
				if tostring(choice[1]) == part then
					cell.set(choice[1])
					break
				end
			end
		end
	end
end
local function CellsDefault(row)
	local parts = {}
	for index, cell in ipairs(row.cells) do
		parts[index] = tostring(cell.default)
	end
	return table.concat(parts, "|")
end
-- (A table row's cells, made a row like any other: get, set and default hold them all.)
function UI.CellsRow(row)
	row.kind = "cells"
	row.get = function() return CellsGet(row) end
	row.set = function(text) CellsSet(row, text) end
	row.default = CellsDefault(row)
	return row
end

function CellsText(row)
	local value, words, index = row.get(), {}, 0
	for part in (tostring(value) .. "|"):gmatch("([^|]*)|") do
		index = index + 1
		local cell = row.cells[index]
		if cell then
			local word = part
			for _, choice in ipairs(cell.choices) do
				if tostring(choice[1]) == part then
					word = choice[2]
				end
			end
			table.insert(words, word)
		end
	end
	return table.concat(words, " · ")
end

local function CellAt(row)
	local page = row.page
	local at = math.max(1, math.min(#row.cells, page and page.cell or 1))
	return row.cells[at], at
end

-- The cell with focus, as a choice row of its own: the choice list, About and the log use it.
local function CellProxy(row)
	local cell, at = CellAt(row)
	local name = row.columns[at][1]
	row.proxies = row.proxies or {}
	local proxy = row.proxies[at]
	if not proxy then
		proxy = {
			kind = "choice", cellOf = row, label = row.label .. ": " .. name, page = row.page, index = row.index,
			choices = cell.choices, get = cell.get, default = cell.default, dim = cell.dim,
			set = function(value) cell.set(value) end,
			about = function()
				local about = cell.about
				if type(about) == "function" then
					about = about(row)
				end
				return name .. " for " .. row.label .. ". " .. (about or "")
			end,
		}
		row.proxies[at] = proxy
	end
	proxy.frame = row.frame.cells[at]
	proxy.anchor = row.frame.cells[at].box
	return proxy
end
UI.CellProxy = CellProxy

-- The focused cell: only on the row with focus. A gold edge alone was lost in the row's own gold wash
-- and edge (the author, 12 Dec: "it's highlighting only the entire row"), so the picked cell also gets
-- the game's list highlight (options_list_active) inside it and its word in gold, the row's other cells
-- go muted, and the column's name over it turns gold (CellsHeading).
local function CellsFocus(row)
	local _, at = CellAt(row)
	local on = row.page and row.page.selected == row.index
	for index, cell in ipairs(row.frame.cells) do
		local picked = on and index == at
		cell.edge:SetShown(picked)
		cell.lit:SetShown(picked)
		local colour = picked and C.gold or (on and C.muted or C.text)
		cell.value:SetTextColor(colour[1], colour[2], colour[3], 1)
	end
	local names = row.heading and row.heading.cellNames
	if names and on then
		for index, name in ipairs(names) do
			local colour = index == at and C.gold or C.muted
			name:SetTextColor(colour[1], colour[2], colour[3], 1)
		end
	end
end
UI.CellsFocus = CellsFocus

function RefreshCells(row)
	local frame = row.frame
	for index, cell in ipairs(row.cells) do
		frame.cells[index].value:SetText(CellWord(cell, cell.get()))
		frame.cells[index]:SetAlpha(cell.dim and cell.dim() and DIM_ALPHA or 1)
	end
	frame.changed:SetShown(UI.RowChanged and UI.RowChanged(row) or false)
	local reset = row.page and row.page.resetRow
	if reset and reset.frame then
		reset.frame.value:SetText(ValueText(reset))
	end
	CellsFocus(row)
end

local function CellsMake(frame, row)
	local places, room = CellPlaces(row.columns)
	frame.cells = {}
	for index, place in ipairs(places) do
		local cell = CreateFrame("Frame", nil, frame)
		UI.Name(cell, "setting.cell")
		cell:SetSize(place.width, CELL_H)
		cell:SetPoint("RIGHT", frame, "RIGHT", -place.right, 0)
		cell.box = UI.Fill(cell:CreateTexture(nil, "ARTWORK"), C.box)
		cell.box:SetAllPoints()
		cell.box.padlineControl = true
		cell.value = UI.Text(cell, "GameFontHighlight", C.text)
		cell.value:SetPoint("CENTER")
		cell.value:SetWidth(place.width - 8)
		cell.lit = cell:CreateTexture(nil, "ARTWORK", nil, 1)
		cell.lit:SetAllPoints()
		if UI.HasArt("options_list_active") then
			cell.lit:SetAtlas("options_list_active")
		else
			UI.Fill(cell.lit, { C.gold[1], C.gold[2], C.gold[3], 0.25 })
		end
		cell.lit:Hide()
		cell.edge = UI.Outline(cell, 2, C.gold)
		cell.edge:SetShown(false)
		frame.cells[index] = cell
		UI.Mouse.Hit(frame, cell, nil, nil, function()
			row.page.cell = index
			UI.Select(row.page, row.index)
			UI.OpenChoiceList(CellProxy(row))
		end)
	end
	frame.value:Hide()
	frame.label:SetWidth(0)
	frame:HookScript("OnSizeChanged", function(self)
		local width = self:GetWidth()
		if width and width > 0 then
			self.label:SetWidth(math.max(40, width - room - 12 - CELL_GAP))
			self.label:SetWordWrap(false)
		end
	end)
end

-- The column names over a table's cells, on its group's heading line.
local function CellsHeading(heading, columns)
	local places = CellPlaces(columns)
	local names = {}
	heading.cellNames = names -- (the picked cell's column name turns gold: CellsFocus)
	for index, place in ipairs(places) do
		local text = UI.Text(heading, "GameFontNormalSmall", C.muted)
		text:SetPoint("BOTTOM", heading, "BOTTOMRIGHT", -place.right - place.width / 2, 4)
		text:SetWidth(place.width + CELL_GAP - 2)
		text:SetText(columns[index][1])
		names[index] = text
	end
end

-- The pad on a table row: Left / Right move between cells, {bottom} opens one, {top} puts it back.
local function CellsPad(page, row, spot)
	local cell, at = CellAt(row)
	if spot == "dleft" or spot == "dright" then
		page.cell = math.max(1, math.min(#row.cells, at + (spot == "dleft" and -1 or 1)))
		UI.Sound("move")
		CellsFocus(row)
		Describe(page, row)
		return true
	elseif spot == "bottom" then
		UI.OpenChoiceList(CellProxy(row))
		return true
	elseif spot == "top" then
		if cell.default ~= nil and not (cell.dim and cell.dim()) then
			cell.set(cell.default)
			Refresh(row)
			Describe(page, row)
			ns.Log("ui", "%s: back to default", CellProxy(row).label)
		end
		return true
	end
	return false
end
UI.CellsPad = CellsPad

local function MakeRow(parent, row, index)
	local frame = UI.ListRow(parent, "setting.row")
	row.frame = frame
	if index > 1 then
		UI.Line(frame, "TOP")
	end
	frame.label = UI.Text(frame, "GameFontHighlight", C.text)
	frame.label:SetPoint("LEFT", row.indent and LABEL_INDENT or 12, 0)
	frame.label:SetText(row.label)
	frame.label.padlineLabel = true -- (the layout check: no control over it)
	-- (A setting changed from its default: a small gold dot before its name. Spec part F.)
	frame.changed = frame:CreateTexture(nil, "OVERLAY")
	frame.changed:SetSize(6, 6)
	frame.changed:SetPoint("RIGHT", frame.label, "LEFT", -3, 0)
	UI.Fill(frame.changed, C.gold)
	UI.Round(frame, frame.changed)
	frame.changed:Hide()
	frame.row = row
	frame.value = UI.Text(frame, "GameFontHighlight", C.text)
	frame.value:SetJustifyH("RIGHT")
	if row.kind == "toggle" then
		-- (The track: its middle, then a round end each side, cut by THE round cut; 34 by 18.)
		frame.knob = frame:CreateTexture(nil, "ARTWORK")
		frame.knob:SetSize(34 - SWITCH_H, SWITCH_H)
		frame.knob:SetPoint("RIGHT", -12 - SWITCH_H / 2, 0)
		local left, right = frame:CreateTexture(nil, "ARTWORK"), frame:CreateTexture(nil, "ARTWORK")
		left:SetSize(SWITCH_H, SWITCH_H)
		left:SetPoint("CENTER", frame.knob, "LEFT")
		right:SetSize(SWITCH_H, SWITCH_H)
		right:SetPoint("CENTER", frame.knob, "RIGHT")
		UI.Round(frame, left)
		UI.Round(frame, right)
		frame.track = { frame.knob, left, right }
		frame.dot = frame:CreateTexture(nil, "OVERLAY")
		frame.dot:SetSize(12, 12)
		UI.Round(frame, frame.dot)
		frame.value:SetPoint("RIGHT", left, "LEFT", -8, 0)
	elseif row.kind == "slider" then
		frame.slider = UI.Slider(frame)
		-- (The value's own room, right-aligned, and the slider's right arrow clear of it: at -64 the
		-- arrow sat on the first digit of a six-letter value, "0.33 s": the author's screenshot, 11 Dec
		-- 5:16 PM. SLIDER_VALUE_W holds "0.33 s" at the game's size, about 46.)
		frame.slider:SetPoint("RIGHT", -(12 + SLIDER_VALUE_W + SLIDER_GAP), 0)
		frame.fill = frame.slider.fill
		frame.value:SetPoint("RIGHT", -12, 0)
		frame.value:SetWidth(SLIDER_VALUE_W)
		frame.value:SetJustifyH("RIGHT")
		frame:HookScript("OnSizeChanged", FitSlider)
	elseif row.kind == "cells" then
		CellsMake(frame, row)
	elseif row.kind == "choice" then
		frame.box = UI.Fill(frame:CreateTexture(nil, "ARTWORK"), C.box)
		frame.box:SetSize(row.width or 140, row.width and 30 or 24)
		frame.box:SetPoint("RIGHT", -24, 0)
		-- (Left and Right change it: a mark each side of the box says so, the author's screenshot, 10 Dec.)
		frame.less = Arrow(frame, frame.box, "LEFT")
		frame.more = Arrow(frame, frame.box, "RIGHT")
		if row.listOnly then -- (Left and Right don't change it: no marks saying they do)
			frame.less:Hide()
			frame.more:Hide()
		end
		frame.box.padlineControl, frame.less.padlineControl = true, true
		frame:HookScript("OnSizeChanged", FitChoice)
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
	if row.icon then
		frame.icon = frame:CreateTexture(nil, "ARTWORK")
		frame.icon:SetSize(24, 24)
		frame.icon:SetPoint("RIGHT", frame.value, "LEFT", -8, 0)
	end
	-- The mouse (spec, promises 2 to 4 and 8): a click picks the row, and flips a switch or opens
	-- what the row opens; a slider and a choice change only by their own parts, so a click on the
	-- words never moves a value. Pointing picks, when the pointer moves.
	local Mouse = UI.Mouse
	Mouse.Click(frame, function()
		UI.Select(row.page, row.index)
		if row.open or row.kind == "toggle" then
			UI.RowPad(row.page, "bottom")
		end
	end)
	Mouse.Hover(frame, function()
		if row.page and row.page.selected ~= row.index and UI.CurrentPage and UI.CurrentPage() == row.page
			and not UI.ChoiceListShown() then
			UI.Select(row.page, row.index)
		end
	end)
	local function Step(delta)
		return function()
			UI.Select(row.page, row.index)
			if UI.ChangeRow(row, delta) then
				Describe(row.page, row)
			end
		end
	end
	if frame.slider then
		local slider = frame.slider
		frame.lessHit = Mouse.Hit(frame, slider.less, 18, 24, Step(-1))
		frame.moreHit = Mouse.Hit(frame, slider.more, 18, 24, Step(1))
		UI.SliderMouse(slider, row)
	elseif frame.box then
		frame.lessHit = Mouse.Hit(frame, frame.less, 18, 24, Step(-1))
		frame.moreHit = Mouse.Hit(frame, frame.more, 18, 24, Step(1))
		frame.boxHit = Mouse.Hit(frame, frame.box, nil, nil, function()
			UI.Select(row.page, row.index)
			UI.OpenChoiceList(row)
		end)
	end
	Refresh(row)
	return frame
end
-- (THE setting row, for a page that lays out its own: Interact. row.page and row.index set first.)
UI.SettingRow = MakeRow

-- (A row with shown() shows only while it says so: Config's Undo row.)
local function Shown(row)
	return (not row.advanced or ns.db.advanced) and (row.shown == nil or row.shown() and true or false)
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
		if (not item.advanced or ns.db.advanced) and (not item.row or Shown(item.row)) then
			table.insert(items, item)
			if item.row and item.row.index == page.selected then
				at = #items
			end
		end
	end
	at = at or 1
	local room = page.docking and UI.DockRoom and UI.DockRoom(page) or UI.PageRoom and UI.PageRoom() or 400
	local first = math.max(1, math.min(page.wheelFirst or page.first or 1, #items))
	if at <= first and not page.wheelFirst then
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
	-- (A row that follows the one above it, Undo under Reset Keybindings: shown with it.)
	local want = at
	local after = items[at + 1]
	if after and after.row and after.row.follows then
		want = at + 1
	end
	if page.wheelFirst then
		-- (Turned by the mouse wheel: the rows move, the pick stays, even out of view. No gap
		-- after the last row.)
		while first > 1 and Last(first - 1) >= #items do
			first = first - 1
		end
		page.wheelFirst = first
	else
		while Last(first) < want and first < at do
			first = first + 1
		end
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
		if item.frame.box then
			FitChoice(item.frame)
		elseif item.frame.slider then
			FitSlider(item.frame)
		end
		y = y + item.height
	end
	page.scrollTop:ClearAllPoints()
	page.scrollTop:SetPoint("TOPRIGHT", page.body, "TOPRIGHT", 0, 0)
	page.scrollBottom:ClearAllPoints()
	page.scrollBottom:SetPoint("TOPRIGHT", page.body, "TOPRIGHT", 0, -math.max(y - 1, 40))
	page.scroll:Set(first, last - first + 1, #items)
end
UI.ArrangeDocked = Arrange

-- A group of the game's own settings says so once, on its heading (G1Open, part D): a small
-- "Game" tag after the heading's words, in the blue the game's own settings are marked with.
-- A group is all the game's or all FamiliarPad's, never mixed, so no row repeats it.
function UI.GameTag(parent, after)
	local tag = CreateFrame("Frame", nil, parent)
	UI.Name(tag, "setting.game")
	tag.text = UI.Text(tag, "GameFontNormalSmall", C.blue)
	tag.text:SetPoint("CENTER")
	tag.text:SetText("Game")
	tag:SetSize(tag.text:GetStringWidth() + 16, 18)
	tag:SetPoint("LEFT", after, "RIGHT", 8, 0)
	UI.Outline(tag, 1, C.blue)
	parent.gameTag = tag
	return tag
end

-- The groups and rows of a page as one column in body: a heading per group, then its rows, in
-- the order the page gives them (the columns of an older page one after another). Arrange shows
-- the ones that fit.
local function ColumnRows(page, frame, body, columns)
	page.rows, page.items = {}, {}
	page.body = body
	for _, column in ipairs(columns) do
		for _, group in ipairs(column) do
			local heading = CreateFrame("Frame", nil, body)
			UI.Name(heading, "setting.heading")
			heading:SetHeight(S.header)
			heading.text = UI.Text(heading, "GameFontNormalSmall", C.muted)
			heading.text:SetPoint("TOPLEFT", 2, -4)
			heading.text:SetText(group[1])
			UI.Divider(heading, "BOTTOM") -- (the game's divider under a group's name: the look pass)
			if group.game then
				UI.GameTag(heading, heading.text)
			end
			if group.columns then
				CellsHeading(heading, group.columns)
			end
			table.insert(page.items, { frame = heading, height = S.header, heading = true, space = 16, advanced = group.advanced })
			for index, row in ipairs(group[2]) do
				row.page = page
				row.advanced = group.advanced or nil
				row.columns = row.columns or group.columns
				row.heading = group.columns and heading or nil
				table.insert(page.rows, row)
				row.index = #page.rows
				table.insert(page.items, { frame = MakeRow(body, row, index), height = S.row, row = row, advanced = group.advanced })
			end
		end
	end
	-- Every settings tab ends with Reset <Tab> (spec part F), when it has a setting with a default.
	local reset = not page.docking and UI.ResetRow and UI.ResetRow(page)
	if reset then
		reset.page = page
		table.insert(page.rows, reset)
		reset.index = #page.rows
		page.resetRow = reset
		table.insert(page.items, { frame = MakeRow(body, reset, 1), height = S.row, row = reset, space = 16 })
	end
	-- (The scroll bar sits in the margin right of the rows, between two marks Arrange moves.)
	-- (They are the page's, not the body's: the margin is outside the body.)
	page.scrollTop, page.scrollBottom = CreateFrame("Frame", nil, frame), CreateFrame("Frame", nil, frame)
	page.scrollTop:SetSize(1, 1)
	page.scrollBottom:SetSize(1, 1)
	page.scrollTop:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, 0)
	page.scrollBottom:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, -40)
	page.scroll = UI.ScrollBar(page.scrollTop, page.scrollBottom)
end

local function DockedPage(page, frame, columns)
	local body = CreateFrame("Frame", nil, frame)
	UI.Name(body, "page.body")
	body:SetPoint("TOPLEFT", S.pad, -14)
	page.dockBody = body
	ColumnRows(page, frame, body, columns)

	local aside = CreateFrame("Frame", nil, frame)
	UI.Name(aside, "aside")
	aside:SetPoint("BOTTOMLEFT")
	aside:SetPoint("BOTTOMRIGHT")
	page.dockAside = aside
	UI.Background(aside, C.panel)
	UI.Line(aside, "TOP")
	local width = UI.DOCK.width - 2 * S.pad
	local aboutTitle = UI.Text(aside, "GameFontNormalSmall", C.muted)
	aboutTitle:SetPoint("TOPLEFT", S.pad, -12)
	aboutTitle:SetText("About this setting")
	UI.AboutRule(aside, aboutTitle, width)
	page.about = UI.Text(aside, "GameFontHighlight", C.text)
	page.about:SetPoint("TOPLEFT", aboutTitle, "BOTTOMLEFT", 0, -6)
	page.about:SetWidth(width)
	page.about:SetJustifyH("LEFT")
	page.default = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	page.default:SetPoint("TOPLEFT", page.about, "BOTTOMLEFT", 0, -6)
	-- (As wide as About: a long default, "Player turns with camera when moving...", wraps inside.)
	page.default:SetWidth(width)
	page.default:SetJustifyH("LEFT")
	page.liveNote = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	page.liveNote:SetPoint("TOPLEFT", page.default, "BOTTOMLEFT", 0, -10)
	page.liveNote:SetWidth(width)
	page.liveNote:SetJustifyH("LEFT")
	page.aboutTitle = aboutTitle
	UI.DockAnchor(page)
end

-- How tall About this setting needs to be on a docked page at full height: its title, the longest
-- About text of the page's rows, the default and the Live note, never more than UI.DOCK.about.
-- The rows get the rest (the author's screenshot, 10 Dec: a large empty gap above the Live note).
function UI.DockAboutNeeds(page)
	if not page.about or not page.rows then
		return UI.DOCK.about
	end
	local tallest = 0
	local function Measure(text)
		page.about:SetText(text or "")
		tallest = math.max(tallest, page.about:GetStringHeight() or 0)
	end
	Measure(page.sub)
	for _, row in ipairs(page.rows) do
		Measure(UI.RowAbout(row))
	end
	page.about:SetText("")
	page.default:SetText("Default: On")
	local note = page.live and page.live.note
	if type(note) == "function" then
		note = note()
	end
	page.liveNote:SetText(note or "Live: the change shows on your screen at once.")
	-- (A row's own gold line, why it has nothing to show, may be longer: room for the longest.)
	local noteHeight = page.liveNote:GetStringHeight() or 0
	if UI.Live and UI.Live.NoPreview then
		for _, row in ipairs(page.rows) do
			local why = UI.Live.NoPreview(page, row)
			if why then
				page.liveNote:SetText("Live: " .. why)
				noteHeight = math.max(noteHeight, page.liveNote:GetStringHeight() or 0)
			end
		end
		page.liveNote:SetText(note or "Live: the change shows on your screen at once.")
	end
	local need = 12 + page.aboutTitle:GetStringHeight() + 6 + tallest + 6 + page.default:GetStringHeight()
		+ 10 + noteHeight + 14
	page.default:SetText("")
	return math.min(UI.DOCK.about, math.ceil(need))
end

-- Where a docked page's rows end and About this setting starts. A short window (it ends above
-- the piece it previews, UI.FitToScreen) keeps only the row's own words there: the Live note and
-- the default show again when the window is full height.
function UI.DockAnchor(page)
	if not page.dockBody then
		return
	end
	local about = UI.DockAbout(page)
	local short = UI.DockAbout() ~= UI.DOCK.about
	page.dockBody:SetPoint("BOTTOMRIGHT", page.dockBody:GetParent(), "BOTTOMRIGHT", -S.pad, about)
	page.dockAside:SetHeight(about - 10)
	page.liveNote:SetShown(not short)
	page.default:SetShown(not short)
end

-- What shows in a docked About this setting must end inside it: the row's own words first, then
-- the default, then the Live note. One that would run past its bottom (under the window's prompts:
-- the author's screenshot of Moving Style, 12 Dec) is left out for that row.
function UI.DockFitAside(page)
	local aside = page.dockAside
	local short = UI.DockAbout() ~= UI.DOCK.about
	local room = (aside:GetHeight() or 0) - 12 - (page.aboutTitle:GetStringHeight() or 0) - 6 - 8
	local used = page.about:GetStringHeight() or 0
	local function Fits(text, gap)
		local height = (text:GetText() or "") ~= "" and text:GetStringHeight() or 0
		if used + gap + height <= room then
			used = used + gap + height
			return true
		end
		return false
	end
	page.default:SetShown(not short and Fits(page.default, 6))
	page.liveNote:SetShown(not short and page.default:IsShown() and Fits(page.liveNote, 10))
end

-- How wide a page's column is: from its left margin to the aside, less the scroll bar's lane
-- and one gap, so no empty band is left between them; never under UI.COLUMN.width. (the author's
-- screenshot of Edit Mode, 11 Dec: a wide empty band right of the scroll bar.) One helper for
-- every page with a column and an aside, whatever the aside's width.
function UI.ColumnWidth(asideWidth)
	local page = UI.WINDOW.width - 2 * UI.FRAME.side
	return math.max(UI.COLUMN.width, page - UI.COLUMN.left - (asideWidth or UI.COLUMN.aside) - UI.SCROLL_LANE - S.gap)
end

-- The Live Preview card at the top of a live page's aside: "{r3} Live Preview" and a line, a
-- click is {r3}. One card for every live page, its own layout too (Interact). Placed by the caller.
function UI.LiveCard(page, aside, width)
	-- (the author, 8 Dec: the page keeps its layout; a button starts the live preview, on the screen
	-- itself, and Back leaves it. 9 Dec: "way too hidden": it was one small line.)
	local card = CreateFrame("Button", nil, aside)
	UI.Name(card, "aside.live")
	card:SetSize(width, 86)
	UI.Background(card, C.box)
	-- (Gold is focus only: the card's edge and title are the control colours; group 5.)
	UI.Outline(card, 1, C.edge)
	page.liveHint = UI.Text(card, "GameFontNormalLarge", C.text)
	page.liveHint.keySize = 24
	page.liveHint:SetPoint("TOPLEFT", 12, -12)
	page.liveHint:SetText("{r3} Live Preview")
	card.sub = UI.Text(card, "GameFontHighlightSmall", C.text)
	card.sub:SetPoint("TOPLEFT", page.liveHint, "BOTTOMLEFT", 0, -8)
	card.sub:SetWidth(width - 24)
	card.sub:SetJustifyH("LEFT")
	card.sub:SetText("On your real screen, as you change it.")
	UI.Mouse.Click(card, function() UI.Pad("r3") end)
	-- (As tall as what it holds, never a fixed number: in the game the {r3} picture and the
	-- title took more than 86, and the second line hung off the bottom. The author, 10 Dec.)
	local function Fit()
		card:SetHeight(math.ceil(12 + page.liveHint:GetStringHeight() + 8 + card.sub:GetStringHeight() + 12))
	end
	Fit()
	card:SetScript("OnShow", Fit)
	page.liveCard = card
	return card
end

-- A page laid out the usual way: its title and line, then columns of groups, then the aside.
-- columns = { { { title, rows }, ... }, ... }.
function UI.StandardPage(page, frame, columns)
	if page.docking then
		return DockedPage(page, frame, columns)
	end
	-- (A button's picture in the title or the line under it is as tall as their letters: drawn
	-- half as tall again, the line grew past the page's top and the first group's heading sat on
	-- it. The author's screenshot of Healer {dpad}, 11 Dec.)
	local heading = UI.Text(frame, "GameFontNormalHuge", C.text)
	heading.keySize = UI.FONT.title
	heading:SetPoint("TOPLEFT", S.pad, -18)
	heading:SetText(page.title or page.section)
	page.titleText = heading
	local sub = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	sub.keySize = UI.FONT.small
	sub:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -4)
	sub:SetText(page.sub or "")
	page.subText = sub

	local aside = CreateFrame("Frame", nil, frame)
	UI.Name(aside, "aside")
	aside:SetPoint("TOPRIGHT")
	aside:SetPoint("BOTTOMRIGHT")
	aside:SetWidth(ASIDE_WIDTH)
	UI.Background(aside, C.panel)
	UI.Line(aside, "LEFT")
	-- (No Preview box: every one of them showed the setting's own name and value again, "just
	-- toggles", the author, 9 Dec: "Either remove preview box or put something useful there". What
	-- is useful is the real thing: a page that has one gets a card for it, on top.)
	local aboutTitle = UI.Text(aside, "GameFontNormalSmall", C.muted)
	aboutTitle:SetPoint("TOPLEFT", S.pad, -18)
	aboutTitle:SetText("About this setting")
	if page.live then
		local card = UI.LiveCard(page, aside, ASIDE_WIDTH - 2 * S.pad)
		card:SetPoint("TOPLEFT", S.pad, -18)
		aboutTitle:SetPoint("TOPLEFT", card, "BOTTOMLEFT", 0, -18)
	end
	UI.AboutRule(aside, aboutTitle, ASIDE_WIDTH - 2 * S.pad)
	page.about = UI.Text(aside, "GameFontHighlight", C.text)
	page.about:SetPoint("TOPLEFT", aboutTitle, "BOTTOMLEFT", 0, -8)
	page.about:SetWidth(ASIDE_WIDTH - 2 * S.pad)
	page.about:SetJustifyH("LEFT")
	page.default = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	page.default:SetPoint("TOPLEFT", page.about, "BOTTOMLEFT", 0, -8)
	-- (As wide as About, so a long default wraps inside the aside, never past it.)
	page.default:SetWidth(ASIDE_WIDTH - 2 * S.pad)
	page.default:SetJustifyH("LEFT")
	local result = UI.ResultLine(aside, ASIDE_WIDTH - 2 * S.pad)
	result:SetPoint("TOPLEFT", page.default, "BOTTOMLEFT", 0, -14)
	page.result = result

	-- (One column, as wide as UI.ColumnWidth leaves it, its scroll bar in the lane on its right.)
	local body = CreateFrame("Frame", nil, frame)
	UI.Name(body, "page.body")
	-- (The rows start at the page's top, as on every page, so the rows that fit are the same
	-- count everywhere; tests/test_window.lua holds the title and its line, at their real
	-- heights, UI.PAGE_GAP clear of it.)
	body:SetPoint("TOPLEFT", UI.COLUMN.left, -UI.PAGE_TOP)
	page.columnWidth = UI.ColumnWidth(ASIDE_WIDTH)
	body:SetWidth(page.columnWidth)
	body:SetPoint("BOTTOM", frame, "BOTTOM", 0, S.pad)
	ColumnRows(page, frame, body, columns)
end

function Describe(page, row)
	if not page.about then
		return
	end
	if row and row.kind == "cells" then
		row = CellProxy(row) -- (a table row: the cell with focus)
	end
	-- (Never empty, promise 6: a row with nothing to say shows what the page is for.)
	-- (A greyed row says why, the review of 15 Dec: its own dimWhy, else that a setting above
	-- turns it on. Greyed is never the only sign.)
	local about = row and UI.RowAbout(row) or page.sub or ""
	if row and Dimmed(row) then
		local why = row.dimWhy
		if type(why) == "function" then
			why = why()
		end
		about = about .. "\nGreyed out: " .. (why or "it does nothing now; a setting above it turns it on.")
	end
	page.about:SetText(about)
	if page.docking and UI.Live then
		UI.Live.Label(page, row and (row.label .. ": " .. ValueText(row)) or nil)
		UI.Live.Row(page, row) -- (before and after, one row at a time: UI/Live.lua)
	end
	if page.liveNote then
		-- (A note may follow the settings and the row: what a test shows depends on them.)
		local note = UI.Live and UI.Live.Note and UI.Live.Note(page, row)
		if note == nil then
			note = page.live.note
			if type(note) == "function" then
				note = note()
			end
		end
		page.liveNote:SetText(note or "Live: the change shows on your screen at once.")
	end
	if row and row.default ~= nil then
		local saved = row.get
		local text
		row.get = function() return row.default end
		text = ValueText(row)
		row.get = saved
		-- (The gold dot before a changed row's name, said in words: the review of 15 Dec.)
		local changed = UI.RowChanged and UI.RowChanged(row)
		page.default:SetText("Default: " .. text .. (changed and " · changed (the gold dot)" or ""))
	else
		page.default:SetText("")
	end
	if page.dockAside then
		UI.DockFitAside(page)
	end
end

-- Shows what the last press did, under About, until focus moves.
-- What the last press did, in words, with a light edge (the Style board's result line). Hidden
-- until UI.ShowResult(page, text) with page.result = it; the focus moving hides it.
function UI.ResultLine(parent, width)
	local result = CreateFrame("Frame", nil, parent)
	UI.Name(result, "aside.result")
	result:SetSize(width, S.smallRow)
	UI.Background(result, C.box)
	local edge = result:CreateTexture(nil, "ARTWORK")
	edge:SetColorTexture(C.text[1], C.text[2], C.text[3], 1)
	edge:SetPoint("TOPLEFT")
	edge:SetPoint("BOTTOMLEFT")
	edge:SetWidth(3)
	result.text = UI.Text(result, "GameFontHighlightSmall", C.text)
	result.text:SetPoint("TOPLEFT", 12, -8)
	result.text:SetWidth(width - 20)
	result.text:SetJustifyH("LEFT")
	result:Hide()
	return result
end

function UI.ShowResult(page, text)
	local result = page.result
	if not result then
		return
	end
	result.text:SetText(text or "")
	result:SetHeight(math.max(S.smallRow, result.text:GetStringHeight() + 16))
	result:SetShown(text ~= nil)
	if text ~= nil then
		UI.Glow(result) -- (once, as it shows: the look pass)
	end
end

function UI.Select(page, index, step)
	if #page.rows == 0 then
		return
	end
	if page.result and index ~= page.selected then
		page.result:Hide()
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
	for _, row in ipairs(page.rows) do
		for _, name in ipairs(row.heading and row.heading.cellNames or {}) do
			name:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1) -- (lit again below on the row with focus)
		end
	end
	for i, row in ipairs(page.rows) do
		local on = i == index
		UI.ListRowOn(row.frame, on)
		if row.kind == "cells" and row.frame then
			CellsFocus(row)
		end
	end
	if page.items then
		Arrange(page)
	end
	Describe(page, page.rows[index])
	if not page.hints and UI.CurrentPage and UI.CurrentPage() == page and UI.RowHints then
		UI.SetHints(UI.RowHints(page, page.rows[index]))
	end
end

-- Where a choice row's value is in its list (1 when it is none of them).
local function ChoiceAt(row)
	local value, at = row.get(), nil
	for i, choice in ipairs(row.choices) do
		if choice[1] == value and not choice.heading then
			at = i
		end
	end
	if not at then -- (none of them: the first that isn't a heading)
		for i, choice in ipairs(row.choices) do
			if not choice.heading then
				return i
			end
		end
	end
	return at or 1
end

-- The next choice that isn't a heading, from at, step by step, wrapping.
local function NextChoice(list, at, step)
	for _ = 1, #list do
		at = (at - 1 + step) % #list + 1
		if not list[at].heading then
			return at
		end
	end
	return at
end

local function Change(row, delta, to)
	if Dimmed(row) then
		ns.Log("ui", "%s: greyed, left as it is", row.label)
		return false
	end
	if row.kind == "toggle" then
		row.set(not row.get())
		UI.Sound(row.get() and "on" or "off")
	elseif row.kind == "choice" then
		local list = row.choices
		if to == nil and row.listOnly then
			ns.Log("ui", "%s: only its list changes it", row.label)
			return false
		end
		row.set(to ~= nil and list[to][1] or list[NextChoice(list, ChoiceAt(row), delta >= 0 and 1 or -1)][1])
	elseif row.kind == "slider" then
		-- (to: a value straight, from the mouse; else delta steps from where it is)
		local value = to or ((row.get() or row.min) + delta * (row.step or 1))
		row.set(UI.SliderValue(row, value))
	else
		return false
	end
	if row.kind ~= "toggle" then
		UI.Sound("move")
	end
	ns.Log("ui", "%s: %s", row.label, ValueText(row))
	-- (On a live page, what the game holds now, read back: the author, 11 Dec 8:13 AM, a Live Preview
	-- change he didn't see take. A row of the game's own setting names it, raw.)
	if row.page and row.page.live then
		local now = row.cvar and GetCVar(row.cvar)
		ns.Log("ui", "live: %s = %s (game now %s)", row.label, ValueText(row), now ~= nil and tostring(now) or ValueText(row))
	end
	Refresh(row)
	-- (Every other row of the page follows at once, not on the page's next visit: one greyed by this
	-- value (Show All Bars under Layout Compact, the author 12 Dec), or one this row writes or reads
	-- (Moving Style sets both Movement Face Angles, and a Face Angle changed by hand makes it Your
	-- Own: the author's screenshot, 12 Dec 5:11 PM, the rows kept their old values).)
	for _, other in ipairs(row.page and row.page.rows or {}) do
		if other ~= row and other.frame and other.frame.row == other then
			Refresh(other)
		end
	end
	return true
end
UI.RowValue, UI.ChangeRow = ValueText, Change

-- THE choice list (overseer's GO on the ChoiceList board, 11 Dec; the author's call, 8:12 AM: every
-- choice row opens a list of all its options on {bottom}; Left / Right still cycle). One list for
-- every choice row, under the row's box, or above it when there's no room below; as wide as the
-- longest name, up to the row's width (a longer name ends in "..." and About has it whole). The
-- current value is ticked and has the focus. Up / Down move and wrap, {bottom} picks, {right}
-- leaves it as it was. At most 8 rows, then it scrolls with "Rows a to b of n". On a Live Preview
-- page, moving shows each choice live, as Left / Right do, and {right} puts the old one back.
local LIST_ROWS = 8
-- Its look (held list item 1, the author 11 Dec 12:22 PM: the white outline and the old checkbox tick
-- weren't FamiliarPad's): the game's small box, its diamond metal frame (the NineSlice "Dialog" layout,
-- as its own pop-ups), with the game's gold glow for a diamond frame round it while it is open
-- (it has the attention: the author's rule, 2:31 PM), and the current choice marked with the game's own
-- dropdown mark, a yellow dot (common-dropdown-icon-radialtick-yellow), as its own menus. Plain
-- without the art: the frame an outline, the mark a round dot.
local LIST_INSET = 10
local LIST_GLOW = "gamepad-uiframediamondmetal-focus-small"
-- (The glow's bright line is 10 in from its picture's edge, on the frame's edge; its corners 22.)
local LIST_GLOW_OUT, LIST_GLOW_CORNER = 10, 22
local LIST_MARK = "common-dropdown-icon-radialtick-yellow"
local list
local function ListMake(parent)
	list = CreateFrame("Frame", nil, parent)
	UI.Name(list, "choicelist", "overlay")
	list:SetFrameLevel(parent:GetFrameLevel() + 40)
	UI.Mouse.Back(list) -- (a right click leaves it as it was, as {right})
	UI.Background(list, C.window)
	UI.GameFrame(list, "Dialog")
	if UI.HasArt(LIST_GLOW) then
		list.glow = list:CreateTexture(nil, "BACKGROUND", nil, -8)
		list.glow:SetAtlas(LIST_GLOW)
		if list.glow.SetTextureSliceMargins then -- (corners kept whole as it stretches)
			list.glow:SetTextureSliceMargins(LIST_GLOW_CORNER, LIST_GLOW_CORNER, LIST_GLOW_CORNER, LIST_GLOW_CORNER)
		end
		list.glow:SetPoint("TOPLEFT", -LIST_GLOW_OUT, LIST_GLOW_OUT)
		list.glow:SetPoint("BOTTOMRIGHT", LIST_GLOW_OUT, -LIST_GLOW_OUT)
	end
	local marked = UI.HasArt(LIST_MARK)
	list.lines = {}
	for index = 1, LIST_ROWS do
		local line = UI.ListRow(list, "choicelist.row", S.smallRow)
		line:SetPoint("TOPLEFT", LIST_INSET, -LIST_INSET - (index - 1) * S.smallRow)
		line:SetPoint("TOPRIGHT", -LIST_INSET, -LIST_INSET - (index - 1) * S.smallRow)
		line.tick = line:CreateTexture(nil, "ARTWORK")
		line.tick:SetSize(12, 12)
		line.tick:SetPoint("LEFT", 10, 0)
		if marked then
			line.tick:SetAtlas(LIST_MARK)
		else
			UI.Fill(line.tick, C.title)
			UI.Round(line, line.tick)
		end
		-- (A choice with a picture, its third entry, shows it after the mark: Interface › Crosshair.)
		line.pic = line:CreateTexture(nil, "ARTWORK")
		line.pic:SetSize(20, 20)
		line.pic:SetPoint("LEFT", 28, 0)
		line.pic:Hide()
		line.text = UI.Text(line, "GameFontHighlight", C.text)
		line.text:SetPoint("LEFT", 28, 0)
		line.text:SetPoint("RIGHT", -8, 0)
		line.text:SetJustifyH("LEFT")
		line.text:SetWordWrap(false)
		line.text.padlineMayCut = true -- (About has the whole name)
		local function Heading()
			local choice = list.row and list.row.choices[list.top + index - 1]
			return choice == nil or choice.heading
		end
		UI.Mouse.Click(line, function()
			if Heading() then
				return
			end
			list.at = list.top + index - 1
			UI.ChoiceListPad("bottom")
		end)
		UI.Mouse.Hover(line, function()
			if list:IsShown() and list.at ~= list.top + index - 1 and not Heading() then
				list.at = list.top + index - 1
				if list.row.preview then
					list.row.preview(list.row.choices[list.at][1])
				end
				ListDraw()
			end
		end)
		list.lines[index] = line
	end
	list.count = UI.Text(list, "GameFontHighlightSmall", C.muted or C.text)
	list.count:SetPoint("BOTTOMRIGHT", -12, LIST_INSET + 6)
	list:Hide()
end

local function ListDescribe()
	local row, page = list.row, list.row.page
	if page and page.about then
		local choice = row.choices[list.at]
		local about = UI.RowAbout(row)
		page.about:SetText(choice[2] .. (about and ("\n\n" .. about) or ""))
	end
end

function ListDraw()
	local row, count = list.row, #list.row.choices
	list.top = math.max(1, math.min(list.top, list.at, count - LIST_ROWS + 1))
	if list.at > list.top + LIST_ROWS - 1 then
		list.top = list.at - LIST_ROWS + 1
	end
	local pictures = false
	for _, choice in ipairs(row.choices) do
		pictures = pictures or choice[3] ~= nil
	end
	for index, line in ipairs(list.lines) do
		local at = list.top + index - 1
		local choice = row.choices[at]
		line:SetShown(choice ~= nil)
		if choice then
			line.pic:SetShown(choice[3] ~= nil)
			line.pic:SetTexture(choice[3])
			-- (A heading: gold words from the left edge, never ticked or picked.)
			line.text:SetPoint("LEFT", choice.heading and 10 or (pictures and 56 or 28), 0)
			line.text:SetText(choice[2])
			line.text:SetTextColor(unpack(choice.heading and C.title or C.text))
			line.tick:SetShown(at == list.ticked)
			UI.ListRowOn(line, at == list.at)
		end
	end
	list.count:SetShown(count > LIST_ROWS)
	list.count:SetText(("Rows %d to %d of %d"):format(list.top, math.min(count, list.top + LIST_ROWS - 1), count))
	ListDescribe()
	-- (row.hints: a piece outside the window, Quick Bind, draws them on its own prompt line.)
	;(row.hints or UI.SetHints)({ { "dpad", "Move" }, { "bottom", "Choose" }, { "right", "Cancel" } })
end

function UI.ChoiceListShown()
	return list ~= nil and list:IsShown()
end
function UI.ChoiceListParent()
	return UI.ChoiceListShown() and list:GetParent() or nil
end
function UI.ChoiceListPage()
	return UI.ChoiceListShown() and list.row and list.row.page or nil
end

-- Closes it; with keep false (Circle, the window or page going), puts back the value it opened on.
local function ListClose(keep)
	local row = list.row
	list:Hide()
	list.row = nil
	if row.menu then
		return -- (a menu of actions: its own page redraws; row.closed on Cancel)
	end
	if row.preview then
		row.preview(nil) -- (the preview ends: chosen, the value is set; cancelled, it was never changed)
	end
	if not keep and row.page and row.page.live and row.get() ~= list.old then
		row.set(list.old)
		ns.Log("ui", "%s: back to %s", row.label, ValueText(row))
	end
	Refresh(row)
	if row.page then
		Describe(row.page, row)
		if UI.CurrentPage and UI.CurrentPage() == row.page and UI.RowHints then
			UI.SetHints(UI.RowHints(row.page, row))
		end
	end
end
function UI.CloseChoiceList()
	if UI.ChoiceListShown() then
		ListClose(false)
		ns.Log("ui", "choice list: closed")
	end
end

function UI.OpenChoiceList(row)
	if Dimmed(row) then
		ns.Log("ui", "%s: greyed, left as it is", row.label)
		return false
	end
	-- (row.parent: a piece outside the window, Quick Bind's Options, which may open before the
	-- window was ever made. The list goes over it.)
	local parent = row.parent or UI.window
	if not list then
		ListMake(parent)
	end
	if row.choicesFn then
		row.choices = row.choicesFn()
	end
	local frame, count = row.frame, #row.choices
	if list:GetParent() ~= parent then
		list:SetParent(parent)
		list:SetFrameStrata(parent:GetFrameStrata())
	end
	list:SetFrameLevel(parent:GetFrameLevel() + 40)
	list.row, list.old = row, row.get()
	list.at = ChoiceAt(row)
	list.ticked = row.choices[list.at] and row.choices[list.at][1] == list.old and list.at or nil
	list.top = list.at
	if list.at > 1 and row.choices[list.at - 1].heading then
		list.top = list.at - 1 -- (its heading in view with it)
	end
	-- (As wide as the longest name, from the box's width up to the row's.)
	local longest = 0
	local probe = list.lines[1].text
	for _, choice in ipairs(row.choices) do
		probe:SetText(choice[2])
		longest = math.max(longest, probe:GetStringWidth() + (choice[3] and 28 or 0))
	end
	-- (A menu of actions, row.menu, opened on a card: no value of its own, nothing ticked, from
	-- 160 wide to the card's width plus a bit, under or over row.anchor.)
	local box = row.anchor or frame.box
	local least = row.menu and 160 or (box:GetWidth() + CHOICE_LEFT + 4 + 8)
	local most = math.max(least, (frame:GetWidth() or least) - 24 + (row.menu and 80 or 0))
	local width = math.floor(math.min(most, math.max(least, longest + 28 + 8 + LIST_INSET * 2 + 4)))
	local shown = math.min(count, LIST_ROWS)
	-- (The count's own line under the rows, clear of the last: it sat 2 over it, the layout check, 16 Dec.)
	local height = LIST_INSET * 2 + shown * S.smallRow + (count > LIST_ROWS and S.smallRow or 0)
	list:SetSize(width, height)
	list:ClearAllPoints()
	-- (Under the box when the page has room below it, else above it.)
	local below = box:GetBottom()
	local floor = row.page and row.page.frame and row.page.frame:GetBottom() or parent:GetBottom()
	local side = row.menu and "LEFT" or "RIGHT"
	local shift = row.menu and 0 or (4 + 8)
	if below and floor and below - 2 - height < floor then
		list:SetPoint("BOTTOM" .. side, box, "TOP" .. side, shift, 2)
	else
		list:SetPoint("TOP" .. side, box, "BOTTOM" .. side, shift, -2)
	end
	list:Show()
	ListDraw()
	ns.Log("ui", "%s: list open (%d choices)", row.label, count)
	return true
end

-- A press while the list is open: it takes every one ({menu} closes the window, as everywhere).
function UI.ChoiceListPad(spot)
	if not UI.ChoiceListShown() then
		return false
	end
	local row = list.row
	if spot == "up" or spot == "down" then
		list.at = NextChoice(row.choices, list.at, spot == "up" and -1 or 1)
		if list.at < list.top + 1 and list.at > 1 and row.choices[list.at - 1].heading then
			list.top = list.at - 1 -- (moving up onto the first under a heading: the heading shows too)
		end
		if row.preview then
			row.preview(row.choices[list.at][1]) -- (shown, not set: Choose sets it)
			UI.Sound("move")
		elseif row.page and row.page.live then
			Change(row, 0, list.at) -- (live: each choice shows as the focus reaches it)
		else
			UI.Sound("move")
		end
		ListDraw()
	elseif spot == "bottom" and row.menu then
		local entry = row.choices[list.at]
		local what = entry[1]
		ns.Log("ui", "%s: %s", row.label, tostring(what))
		if entry.stay then
			-- (A switch in a menu, Start Attack: it flips in place and the list stays open.)
			row.set(what, entry)
			UI.Sound("tab")
			ListDraw()
			return true
		end
		ListClose(true)
		row.set(what)
	elseif spot == "right" and row.menu then
		ListClose(false)
		if row.closed then
			row.closed()
		end
	elseif spot == "bottom" then
		local changed = row.get() ~= row.choices[list.at][1]
		if changed then
			Change(row, 0, list.at)
		end
		ns.Log("ui", "%s: %s picked from the list", row.label, ValueText(row))
		ListClose(true)
	elseif spot == "right" then
		ns.Log("ui", "%s: list closed, left as it was", row.label)
		ListClose(false)
	elseif spot == "menu" then
		ListClose(false)
		return false
	end
	return true
end
UI.ChoiceListAt = function() return UI.ChoiceListShown() and list.row.choices[list.at] or nil end

-- The pad on a page of rows.
function UI.RowPad(page, spot)
	local row = page.rows[page.selected or 1]
	if spot == "up" or spot == "down" then
		-- (Wrapping from the last row to the first, over the rows the view hides: group 1.)
		local step, count = spot == "up" and -1 or 1, #page.rows
		local at = page.selected or 1
		for _ = 1, count do
			at = (at - 1 + step) % count + 1
			if Shown(page.rows[at]) then
				UI.Select(page, at, step)
				break
			end
		end
	elseif not row then
		return
	elseif row.kind == "cells" and CellsPad(page, row, spot) then
		return
	elseif spot == "dleft" or spot == "dright" then
		Change(row, spot == "dleft" and -1 or 1)
		Describe(page, row)
	elseif spot == "bottom" then
		if row.open then
			row.open()
		elseif row.kind == "choice" then
			UI.OpenChoiceList(row)
		else
			Change(row, 1)
		end
	elseif spot == "top" and row.default ~= nil and row.set and not Dimmed(row) then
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
--   UI.PickMove(page, spot): D-pad up or down, over the headings, wrapping. True when it was one of them.
-- (The game's section bar's sizes, for the pages that draw one: Rings' groups, Targeting Buttons.)
local FOLD_BAR, FOLD_ICON = 26, 18 -- (the bar's height; a picture on it, 4 clear of its top and bottom)
UI.FOLD_BAR, UI.FOLD_ICON = FOLD_BAR, FOLD_ICON
function UI.PickLines(page, frame, options)
	local height = options.height or S.smallRow
	local icon = height >= S.row and 24 or 20
	-- (The rows end a lane short of the list's width: its scroll bar's, 8 clear of them.)
	local width = options.width - UI.SCROLL_LANE
	page.lines, page.pickVisible = {}, options.visible
	for index = 1, options.visible do
		local line = UI.ListRow(frame, options.name, height)
		options.place(line, index)
		line:SetWidth(width)
		line.icon = line:CreateTexture(nil, "ARTWORK")
		line.icon:SetSize(icon, icon)
		line.iconSize = icon
		line.icon:SetPoint("LEFT", 10, 0)
		UI.IconEdge(line.icon)
		line.count = UI.Text(line, "GameFontHighlight", C.muted)
		line.count:SetPoint("RIGHT", -12, 0)
		line.count:SetJustifyH("RIGHT")
		line.text = UI.Text(line, "GameFontHighlight", C.text)
		line.text:SetPoint("LEFT", line.icon, "RIGHT", 10, 0)
		line.text:SetWidth(width - 110)
		line.text:SetJustifyH("LEFT")
		line.text:SetWordWrap(false)
		line.count.keySize = options.keySize
		UI.Mouse.Click(line, function()
			page.at = page.top + index - 1
			options.choose()
		end)
		UI.Mouse.Hover(line, function()
			if options.hover and page.top + index - 1 ~= page.at then
				options.hover(page.top + index - 1)
			end
		end)
		page.lines[index] = line
	end
	page.empty = UI.Text(frame, "GameFontHighlight", C.muted)
	page.empty:SetPoint("TOPLEFT", page.lines[1], "TOPLEFT", 10, -10)
	page.empty:SetWidth(width - 20)
	page.empty:SetJustifyH("LEFT")
	page.empty:SetText("Nothing here yet.")
end

function UI.PickDraw(page, note)
	local list, visible = page.list, page.pickVisible
	if list[page.at] and list[page.at].header then
		page.at = page.at + 1
	end
	page.at = math.max(1, math.min(page.at, math.max(#list, 1)))
	if page.wheelTop then
		-- (Turned by the mouse wheel: the rows move, the pick stays, even out of view.)
		page.top = page.wheelTop
	else
		page.top = math.max(1, math.min(page.top, page.at))
		if page.at > page.top + visible - 1 then
			page.top = page.at - visible + 1
		end
	end
	page.top = math.max(1, math.min(page.top, #list - visible + 1))
	page.wheelTop = page.wheelTop and page.top
	for index, line in ipairs(page.lines) do
		local at = page.top + index - 1
		local entry = list[at]
		line:SetShown(entry ~= nil)
		if entry then
			local on = not entry.header and at == page.at and not (page.strip and page.strip.focused and page.strip.frame:IsShown())
			line.icon:SetShown(entry.icon ~= nil or entry.atlas ~= nil)
			if entry.atlas or entry.icon then
				UI.SetIcon(line.icon, entry.icon, entry.atlas)
			end
			-- (Headings in sentence case at 14, as on every page: Style board, V4.)
			line.text:SetFontObject(entry.header and "GameFontNormalSmall" or "GameFontHighlight")
			line.text:SetText(entry.header and ("|cff9aa3ad" .. entry.header .. "|r") or entry.text or "?")
			line.count:SetText(not entry.header and note and note(entry) or "")
			UI.ListRowOn(line, on)
		end
	end
	page.scroll = page.scroll or UI.ScrollBar(page.lines[1], page.lines[visible])
	page.scroll:Set(page.top, visible, #list)
	page.empty:SetShown(#list == 0)
end

-- The mouse wheel (the author, 12 Dec, v1 checklist: "only scroll"): it scrolls the page's list by
-- WHEEL_ROWS and never moves the pick, as the game's own scroll boxes. A picked row scrolled out of
-- view stays picked; the next press of the pad brings it back into view (UI.Pad: UI.WheelDone).
-- A list of picks (UI.PickLines), a page of setting rows, or a page's own page:Wheel(delta).
UI.WHEEL_ROWS = 3
function UI.WheelScroll(delta)
	local page = UI.CurrentPage and UI.CurrentPage()
	if not page or (UI.ChoiceListShown and UI.ChoiceListShown()) then
		return false
	end
	local step = (delta > 0 and -1 or 1) * UI.WHEEL_ROWS
	if page.lines and page.pickVisible and page.list and page.Show then
		page.wheelTop = math.max(1, (page.wheelTop or page.top or 1) + step)
		page:Show()
	elseif page.items and page.body then
		page.wheelFirst = math.max(1, (page.wheelFirst or page.first or 1) + step)
		Arrange(page)
	elseif page.Wheel then
		page:Wheel(delta)
	else
		return false
	end
	return true
end
function UI.WheelDone(page)
	if page then
		page.wheelTop, page.wheelFirst = nil, nil
	end
end

-- Up and Down skip the headings and wrap from the last row to the first (as on every page).
-- A list under a tab row (UI.ActionRow): {up} from its first row goes onto the row, as on every
-- picker (the author, 18 Dec). True: the row took it; the page draws again.
function UI.PickTabs(page, spot)
	local strip = page.strip
	if not (strip and strip.frame:IsShown() and page.tabList) then
		return false
	end
	local list, top = page.list or {}, true
	for index = 1, (page.at or 1) - 1 do
		top = top and list[index] ~= nil and list[index].header ~= nil
	end
	return strip:Pad(spot, { at = page.at or 1, columns = 1, count = #list, tab = page.tabIndex,
		tabs = #page.tabList, atTop = top,
		SetTab = function(index) page.tabIndex, page.at, page.top = index, 1, 1 end,
		SetAt = function(at) page.at = at end })
end

function UI.PickMove(page, spot)
	if UI.PickTabs(page, spot) then
		return true
	end
	if spot ~= "up" and spot ~= "down" then
		return false
	end
	local list, step = page.list, spot == "up" and -1 or 1
	local count, at = #list, page.at
	for _ = 1, count do
		at = (at - 1 + step) % count + 1
		if not list[at].header then
			page.at = at
			break
		end
	end
	return true
end
