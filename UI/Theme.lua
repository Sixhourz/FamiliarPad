-- One look for every screen: colours, sizes and the fonts, as in the mockups (the Style board,
-- redesign of 10 Dec). A row is 36 tall (UI.SIZES.row); every setting row uses UI/Rows.lua,
-- never its own. Inside the window text comes in three sizes, 14, 16 and 20 (UI.FONT; the author
-- picked them, 10 Dec), and gold means only where you are: the row with focus and the section
-- or tab showing.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode; a controller changed while off is told at Devices' Enable.)
local part = ns.Part("Theme")
local UI = ns.UI

UI.SIZES = { row = 36, smallRow = 28, tallRow = 44, header = 30, rail = 40, tabs = 40, hints = 34, prompt = 40, top = 30, pad = 20, gap = 16 }
-- The game's metal frame round the window (UI.GameFrame): how much of the window's edge it
-- covers, the title band at the top included. (A guess from the game's art until it is
-- measured in the game.)
UI.FRAME = { side = 10, top = 30, bottom = 10 }
UI.FONT = { small = 14, body = 16, title = 20 }
UI.WINDOW = { width = 1280, height = 800 } -- (ConsolePort's size; the author picked a bigger window, 8 Dec)
-- A page whose settings show on the screen itself opens docked: the window as one column down
-- a side of the screen, the real thing beside it (the author, 8 Dec: live on screen; UI/Live.lua).
UI.DOCK = { width = 470, about = 230, aboutShort = 124 }
-- The rows' column on a full page, and the About panel beside it.
UI.COLUMN = { width = 600, aside = 360, left = UI.SIZES.pad + 8 } -- (width: the least a column is, UI.ColumnWidth)

UI.COLOR = {
	window = { 0.106, 0.090, 0.075, 0.97 }, -- (warm, inside the game's frame)
	panel = { 0.075, 0.094, 0.125, 1 },
	line = { 0.165, 0.192, 0.231, 1 },
	selected = { 0.125, 0.149, 0.180, 1 },
	gold = { 0.941, 0.706, 0.298, 1 },
	text = { 0.902, 0.910, 0.922, 1 },
	muted = { 0.604, 0.639, 0.678, 1 },
	box = { 0.059, 0.075, 0.094, 1 },
	green = { 0.498, 0.820, 0.498, 1 },
	red = { 1, 0.541, 0.478, 1 },
	blue = { 0.498, 0.714, 1, 1 },
	yellow = { 0.941, 0.827, 0.424, 1 },
	edge = { 0.541, 0.580, 0.627, 1 }, -- (an Off switch, a slider's track: 5.8 to 1 on the window)
	title = { 1, 0.820, 0, 1 }, -- (the game's yellow, the window's title only)
	amber = { 0.878, 0.651, 0.251, 1 }, -- (the Replace notice's edge: noticeable, not red; the author 11 Dec 4:59 PM)
	amberWash = { 0.290, 0.204, 0.063, 1 },
}

function UI.Fill(texture, color)
	texture:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
	return texture
end

-- A text. It may name pad buttons as tokens ("Hold {lt}, then press {bottom}"): each is drawn
-- as that button's picture on the controller in use (ns.Keys, Core/Devices.lua), half as tall
-- again as the letters but no more than 22 (text.keySize sets another size), and drawn again
-- when the controller changes. The game's pictures have room round the button for its shadow,
-- so a line with one in it is about 1.4 times the picture's size tall. Text from the game or the player that happens to hold a token is rare enough to
-- leave; a secret text (a count on the bar) goes through untouched.
local keyed = setmetatable({}, { __mode = "k" }) -- text -> what it was given, tokens and all

local function KeySize(text)
	if text.keySize then
		return text.keySize
	end
	local _, height = text:GetFont()
	return math.min(22, math.floor((height or 12) * 1.5 + 0.5))
end

-- A picture followed by a word gets a second space: one alone left the word against the
-- picture in the game (the author's screenshot, 11 Dec: "{dpad} alone").
local function Spaced(text)
	return (text:gsub("|a (%w)", "|a  %1"))
end
local function SetKeyedText(text, value)
	text.raw = not ns.Secret(value) and value or nil -- (what it was given, tokens and all: tests read it)
	if ns.Secret(value) or type(value) ~= "string" or not ns.HasKeys(value) then
		keyed[text] = nil
		return text:SetPlainText(value)
	end
	keyed[text] = value
	return text:SetPlainText(Spaced(ns.Keys(value, KeySize(text))))
end

-- The size a game font object becomes inside the window: its big ones 20, its small ones 14,
-- the rest 16 (the game's own are 16 / 20, 10 and 12). Pieces in the game marked UI.Sized take
-- them too; the bar and the cast bar keep the game's sizes (the game's own look).
local function FontSize(font)
	font = tostring(font or "")
	if font:find("Huge", 1, true) or font:find("Large", 1, true) then
		return UI.FONT.title
	elseif font:find("Small", 1, true) then
		return UI.FONT.small
	end
	return UI.FONT.body
end
UI.FontSize = FontSize
-- A piece in the game that takes the window's text sizes too (redesign group 4): Quick Bind,
-- Choose Action, the bags, chat, Edit Mode, the ring's middle. Call before its texts are made.
function UI.Sized(frame)
	frame.padlineSized = true
	return frame
end
local function InWindow(frame)
	while frame do
		if frame == UI.window or frame.padlineSized then
			return true
		end
		frame = frame.GetParent and frame:GetParent()
	end
	return false
end
local function Resize(text, font)
	local file, _, flags = text:GetFont()
	if file then
		text:SetFont(file, FontSize(font), flags)
	end
end
local function SetSizedFont(text, font)
	text:SetGameFont(font)
	Resize(text, font)
end

function UI.Text(parent, font, color)
	font = font or "GameFontHighlight"
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	if color then
		text:SetTextColor(color[1], color[2], color[3], color[4] or 1)
	end
	text.SetPlainText = text.SetText
	text.SetText = SetKeyedText
	if InWindow(parent) then
		text.SetGameFont = text.SetFontObject
		text.SetFontObject = SetSizedFont
		Resize(text, font)
	end
	return text
end

part.Listen("DEVICE_CHANGED", function()
	for text, value in pairs(keyed) do
		text:SetPlainText(Spaced(ns.Keys(value, KeySize(text))))
	end
end)

-- A background filling frame.
function UI.Background(frame, color)
	local texture = frame:CreateTexture(nil, "BACKGROUND")
	texture:SetAllPoints()
	return UI.Fill(texture, color)
end

-- Now: the mark of what a button does now, in Quick Bind's box and on Choose Action's cells (one
-- mark for one thing, rule 9). Not gold-edged: gold is the cursor's alone.
function UI.NowTag(parent)
	local tag = UI.Text(parent, "GameFontNormalSmall", UI.COLOR.title)
	tag:SetText("Now")
	return tag
end

-- A one-pixel line along an edge of frame ("TOP", "BOTTOM", "LEFT", "RIGHT").
function UI.Line(frame, edge)
	local line = frame:CreateTexture(nil, "BORDER")
	UI.Fill(line, UI.COLOR.line)
	if edge == "TOP" or edge == "BOTTOM" then
		line:SetPoint(edge .. "LEFT")
		line:SetPoint(edge .. "RIGHT")
		line:SetHeight(1)
	else
		line:SetPoint("TOP" .. edge)
		line:SetPoint("BOTTOM" .. edge)
		line:SetWidth(1)
	end
	return line
end

-- THE outline (Quick Bind's banner, its flyout and the flyout's cells, the Binds page's Quick
-- Bind row): a line along all four edges, gold unless told, size thick. Returns { SetShown, IsShown }.
function UI.Outline(frame, size, color)
	local lines = {}
	for _, edge in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		local line = UI.Line(frame, edge)
		UI.Fill(line, color or UI.COLOR.gold)
		if edge == "TOP" or edge == "BOTTOM" then line:SetHeight(size or 1) else line:SetWidth(size or 1) end
		table.insert(lines, line)
	end
	return {
		lines = lines, -- (the focus glide moves them: UI.Glide)
		SetShown = function(_, shown)
			for _, line in ipairs(lines) do line:SetShown(shown and true or false) end
		end,
		IsShown = function() return lines[1]:IsShown() end,
	}
end

-- The game's own metal window frame round a window (the author picked it, 10 Dec): the game draws it,
-- with the layout its own windows use (NineSliceUtil and NineSliceLayouts.ButtonFrameTemplateNo-
-- Portrait, the frame of the game's windows without a portrait). Its pieces go on a frame of
-- their own over the window's edges. A game without that layout gets a plain line instead.
-- layout: the game's NineSlice layout by name; the window's metal frame with its title band when
-- left out, "Dialog" for a small box with no title (the game's diamond metal, as its pop-ups).
function UI.GameFrame(frame, layout)
	layout = layout or "ButtonFrameTemplateNoPortrait"
	local art = CreateFrame("Frame", nil, frame)
	UI.Name(art, "frame", "overlay")
	art:SetAllPoints()
	art:SetFrameLevel(frame:GetFrameLevel() + 20)
	local util, layouts = rawget(_G, "NineSliceUtil"), rawget(_G, "NineSliceLayouts")
	if util and util.ApplyLayoutByName and type(layouts) == "table" and layouts[layout] then
		local ok, problem = pcall(util.ApplyLayoutByName, art, layout)
		if ok then
			art.game = true
			return art
		end
		ns.Log("error", "the game's frame: %s", tostring(problem))
	end
	art.line = UI.Outline(art, 2, UI.COLOR.edge)
	return art
end

-- Hint colours by button, as on the hint bar: A green, B red, X blue, Y yellow.
UI.HINT_COLOR = { bottom = "green", right = "red", left = "blue", top = "yellow" }

-- A list's scroll bar (the author, 8 Dec: "lists need a scroll bar with up / down chevrons when
-- there's more"): a thin track down the right edge of the rows, from the first row to the last,
-- with a thumb for the part showing and a chevron at each end, lit while there is more that
-- way. Nothing shows while the whole list fits. bar:Set(top, visible, total).
local function Chevron(bar, point, up)
	local lines = {}
	for index = 1, 2 do
		local line = bar:CreateLine(nil, "OVERLAY")
		line:SetThickness(2)
		local x = index == 1 and -5 or 5
		line:SetStartPoint(point, bar, x, up and 3 or -3)
		line:SetEndPoint(point, bar, 0, up and 9 or -9)
		lines[index] = line
	end
	return lines
end
local function Tint(lines, color, alpha)
	for _, line in ipairs(lines) do
		line:SetColorTexture(color[1], color[2], color[3], alpha)
	end
end
UI.SCROLL_BAR, UI.SCROLL_GAP = 12, 8
-- (What a docked or full-height piece keeps clear of every screen edge, its frame included:
-- The author saw the docked window touch the top and bottom of a 3440x1440 screen, 10 Dec.)
UI.SCREEN_MARGIN = 16
UI.SCROLL_LANE = UI.SCROLL_BAR + UI.SCROLL_GAP -- (what a scrolling list leaves free on its right)
function UI.ScrollBar(first, last)
	local bar = CreateFrame("Frame", nil, first:GetParent())
	UI.Name(bar, "scrollbar")
	bar:SetWidth(UI.SCROLL_BAR)
	-- (In a lane of its own right of the rows, 8 clear of them and of the focus outline: the author saw
	-- it drawn over the rows' right edge in the game, 10 Dec.)
	bar:SetPoint("TOPLEFT", first, "TOPRIGHT", UI.SCROLL_GAP, 0)
	bar:SetPoint("BOTTOMLEFT", last, "BOTTOMRIGHT", UI.SCROLL_GAP, 0)
	bar:SetFrameLevel(first:GetFrameLevel() + 2)
	bar.track = UI.Fill(bar:CreateTexture(nil, "BACKGROUND"), UI.COLOR.line)
	bar.track:SetPoint("TOP", 0, -14)
	bar.track:SetPoint("BOTTOM", 0, 14)
	bar.track:SetWidth(4)
	bar.thumb = UI.Fill(bar:CreateTexture(nil, "ARTWORK"), UI.COLOR.muted)
	bar.thumb:SetWidth(4)
	bar.up = Chevron(bar, "TOP", true)
	bar.down = Chevron(bar, "BOTTOM", false)
	-- (The chevrons point away from the middle: up at the top, down at the bottom.)
	for _, line in ipairs(bar.up) do
		local x = line == bar.up[1] and -5 or 5
		line:SetStartPoint("TOP", bar, x, -10)
		line:SetEndPoint("TOP", bar, 0, -4)
	end
	for _, line in ipairs(bar.down) do
		local x = line == bar.down[1] and -5 or 5
		line:SetStartPoint("BOTTOM", bar, x, 10)
		line:SetEndPoint("BOTTOM", bar, 0, 4)
	end
	function bar:Set(top, visible, total)
		self.top, self.visible, self.total = top, visible, total
		if not total or total <= visible then
			self:Hide()
			return
		end
		self:Show()
		local length = math.max(1, (self:GetHeight() or 0) - 28)
		local size = math.max(16, length * visible / total)
		local share = (top - 1) / math.max(1, total - visible)
		self.thumb:ClearAllPoints()
		self.thumb:SetHeight(size)
		self.thumb:SetPoint("TOP", self.track, "TOP", 0, -(length - size) * math.min(1, math.max(0, share)))
		self.more = { up = top > 1, down = top + visible - 1 < total }
		Tint(self.up, self.more.up and UI.COLOR.text or UI.COLOR.line, 1)
		Tint(self.down, self.more.down and UI.COLOR.text or UI.COLOR.line, 1)
	end
	bar:Hide()
	return bar
end

-- THE tab (the author, 9 Dec: four strips each built their own): the window's rail and its pages'
-- strip, Choose Action's tabs and chips and the Rings Items kinds. One look: the one
-- showing is filled, gold and underlined. UI.Tab makes one; UI.TabShow says what it shows.
--   name: its name for the layout check; plain: no fill when it isn't the one showing.
local TAB_ICON = 18
function UI.Tab(parent, onClick, name, plain)
	local tab = CreateFrame("Button", nil, parent)
	UI.Name(tab, name or "tabs.tab")
	tab.plain = plain
	tab.bg = UI.Fill(tab:CreateTexture(nil, "BACKGROUND"), UI.COLOR.box)
	tab.bg:SetAllPoints()
	tab.underline = UI.Fill(tab:CreateTexture(nil, "ARTWORK"), UI.COLOR.gold)
	tab.underline:SetPoint("BOTTOMLEFT")
	tab.underline:SetPoint("BOTTOMRIGHT")
	tab.underline:SetHeight(2)
	tab.label = UI.Text(tab, "GameFontHighlight", UI.COLOR.text)
	tab.label.keySize = 16 -- (a button's picture in a tab's name, Healer {dpad}: inside the tab's 40)
	tab.label:SetPoint("CENTER")
	tab.icon = tab:CreateTexture(nil, "ARTWORK")
	tab.icon:SetSize(TAB_ICON, TAB_ICON)
	tab.icon:SetPoint("LEFT", 6, 0)
	tab.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	tab.icon:Hide()
	UI.Mouse.Click(tab, function(self) onClick(self) end)
	return tab
end
-- text (nil keeps it), whether it is the one showing, a picture left of the name, and fit =
-- true to keep the name inside the tab's width on one line. tall: the picture, bigger, over
-- the name (Quick Bind's Choose Action: the author, 9 Dec, a tab must say what it is).
local TAB_ICON_TALL = 28
function UI.TabShow(tab, text, on, icon, fit, tall)
	local C = UI.COLOR
	tab.icon:SetShown(icon ~= nil)
	local room = icon and not tall and (TAB_ICON + 4) or 0
	tab.label:ClearAllPoints()
	tab.icon:ClearAllPoints()
	if tall then
		tab.icon:SetPoint("TOP", 0, -4)
		tab.label:SetFontObject("GameFontHighlightSmall")
		tab.label:SetPoint("BOTTOM", 0, 5)
	else
		tab.icon:SetPoint("LEFT", 6, 0)
		tab.label:SetPoint("CENTER", icon and room / 2 + 2 or 0, 0)
	end
	if icon then
		-- (A place's own picture at its shape, a spell's with its edge cut: UI.Picture.)
		UI.Picture(tab.icon, icon, tall and TAB_ICON_TALL or TAB_ICON)
		-- (a 1 px dark shadow under it, so a bare picture stands off the art: spec A)
		tab.shadow = tab.shadow or tab:CreateTexture(nil, "ARTWORK", nil, -1)
		UI.Picture(tab.shadow, icon, tall and TAB_ICON_TALL or TAB_ICON)
		tab.shadow:SetVertexColor(0, 0, 0, 0.85)
		tab.shadow:ClearAllPoints()
		tab.shadow:SetPoint("CENTER", tab.icon, "CENTER", 1, -1)
	end
	if tab.shadow then
		tab.shadow:SetShown(icon ~= nil)
	end
	if fit then
		tab.label:SetWordWrap(false)
		tab.label:SetWidth(tab:GetWidth() - (tall and 4 or 8) - room)
	end
	if text then
		tab.label:SetText(text)
	end
	tab.on = on and true or false -- (the one showing, whatever its look)
	UI.Fill(tab.bg, on and C.selected or C.box)
	tab.bg:SetShown(on or not tab.plain)
	local color = on and C.gold or C.text
	tab.label:SetTextColor(color[1], color[2], color[3], 1)
	tab.underline:SetShown(on and true or false)
	if tab.dress then
		-- (In the game's art, UI/Look.lua: the name sits on it.)
		local down = UI.TabArt(tab, on)
		if not tall and down ~= 0 then
			tab.label:ClearAllPoints()
			tab.label:SetPoint("CENTER", icon and room / 2 + 2 or 0, down)
			tab.icon:ClearAllPoints()
			tab.icon:SetPoint("LEFT", 6, down)
		end
	end
end

-- THE round cut (the ring's slices, the Rings manager's, the Keybindings pins, chords, dots and
-- badges, the wheel's fill each made their own): one mask the size of the first texture, put on
-- every texture given. (The bar's slots use the game's own slot masks: UI/BarSlot.lua.)
local ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
function UI.Round(frame, first, ...)
	local mask = frame:CreateMaskTexture()
	mask:SetAllPoints(first)
	mask:SetTexture(ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	for _, texture in ipairs({ first, ... }) do
		texture:AddMaskTexture(mask)
	end
	return mask
end
