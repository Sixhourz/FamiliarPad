-- The window every setting screen lives in (redesign group 1, 10 Dec: scope, 13 promises and the
-- done test in the spec doc, section "Redesign group 1"): the game's metal frame round it, its
-- title band (FamiliarPad in the game's yellow; L3 with Simple / Advanced and the profile on the
-- right), the rail of sections across the top (LB / RB move along it, wrapping), the tabs of the
-- section under it (none when it has one), the page, and the prompt line. Driven with the pad: the window takes pad buttons while it's open
-- (OnGamePadButtonDown), and the same scheme works on every screen:
--   D-pad up/down move · left/right change · A choose · B back · X clear · Y Reset To Default
--   LB/RB section · LT/RT tab · View search · Menu close · L3 Simple / Advanced
-- A page is registered with UI.AddPage(page): { section, tab, title, sub, Build(page, frame),
-- Show(page), rows = { ... }, hints = { { spot, label }, ... } }.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR
-- FamiliarPad's window is a screen of part "Window" (Core/Lifecycle.lua, part.Screen): refused with
-- Gamepad mode off and in a fight, closed as one starts and at off, by the owner.
local part = ns.Part("Window")

UI.SECTIONS = { "Home", "Keybindings", "Rings", "Targeting", "Interface", "Edit Mode", "Camera and feel",
	"Profiles", "Help" }
-- A picture before each section's name on the rail: the one list, ns.MENU_ICONS (Core/Init.lua).
local M = ns.MENU_ICONS
UI.SECTION_ICONS = {
	Home = M.familiarpad, Keybindings = M.keybindings, Rings = M.rings, Targeting = M.targeting, Interface = M.interface,
	["Edit Mode"] = M.editmode, ["Camera and feel"] = M.camera, Profiles = M.profiles, Help = M.help,
}
UI.pages = {}
-- (Home first after each login or reload, spec B: state starts afresh with the add-on; later opens
-- go back to the last place.)
local state = { section = "Home", tabs = {} }

-- A pad key the window gets, as a spot ("bottom", "lb", "up") or a trigger ("lt", "rt").
local KEY_SPOT = { PADLTRIGGER = "lt", PADRTRIGGER = "rt" }
for _, entry in ipairs(ns.SPOTS) do
	KEY_SPOT[entry.key] = entry.spot
end

function UI.KeySpot(key)
	return KEY_SPOT[key] or key
end

-- Chat needs the game's secure code for one press (its Menu runs a slash command), so out of a fight they take the pad the way Controller Forever and
-- ConsolePort do: every pad key is an override binding that clicks the window's secure button,
-- "CLICK <button>:<spot>" (the secure spot with "LeftButton"). PreClick hands the spot to the
-- window before the button acts, so the window can point the button first; only the
-- "LeftButton" press finds the button's "type1", every other spot finds no action. The window
-- itself doesn't catch the pad then. A fight closes the window (PLAYER_REGEN_DISABLED comes
-- before the lockdown, so its bindings come off in time), and it doesn't open in one: the pad
-- is the player's at once, as in Controller Forever. Called by the owner only (a screen's
-- screen.Keys, Core/Lifecycle.lua), which hides the frame as a fight starts.
local PAD_FORMS = { "", "SHIFT-", "CTRL-", "ALT-" }
-- skip: spots left the game's while the frame shows (the bag item menu leaves {top} to the game).
function UI.PadKeys(frame, button, secureSpot, handler, skip)
	button:SetScript("PreClick", function(_, mouse)
		handler(mouse == "LeftButton" and secureSpot or mouse)
	end)
	local function Set(on)
		if not InCombatLockdown() then
			local owner = "window keys " .. tostring(button:GetName())
			ns.KeyOwner.Clear(owner, button)
			if on then
				for key, spot in pairs(KEY_SPOT) do
					for _, form in ipairs(skip and skip[spot] and {} or PAD_FORMS) do
						ns.KeyOwner.Click(owner, "modal", button, form .. key, button:GetName(),
							spot == secureSpot and "LeftButton" or spot)
					end
				end
			end
		end
		frame:EnableGamePadButton(false)
	end
	frame:HookScript("OnShow", function() Set(true) end)
	frame:HookScript("OnHide", function() Set(false) end)
	-- (FamiliarPad's own button bindings are set again after a fight and on spec changes; the
	-- window's go on top again so they stay the newest. One listen on part "Window" per keys frame, for
	-- other parts' screens too (screen.Keys): the window's part is on whenever any part is, and a screen's
	-- keys frame only shows while its own part is on.)
	part.Listen("BINDS_APPLIED", function()
		if frame:IsShown() then
			Set(true)
		end
	end)
	frame:SetScript("OnGamePadButtonDown", function(self, key)
		UI.PassKey(self, false)
		handler(UI.KeySpot(key))
	end)
end

-- A raw key or pad catcher's "hand the press on to the game, or not": pass true or false. In a fight
-- it can't be changed (the game blocks it), so it is left as it is.
function UI.PassKey(frame, pass)
	if not InCombatLockdown() then
		frame:SetPropagateKeyboardInput(pass and true or false)
	end
end

function UI.AddPage(page)
	page.rows = page.rows or {}
	table.insert(UI.pages, page)
	return page
end

local function PagesOf(section)
	local list = {}
	for _, page in ipairs(UI.pages) do
		if page.section == section and not page.hidden and (not page.advanced or ns.db.advanced) then
			table.insert(list, page)
		end
	end
	return list
end

local window
local function Make()
	window = CreateFrame("Frame", nil, ns.Layer)
	UI.window = window
	UI.Name(window, "window")
	window:SetSize(UI.WINDOW.width, UI.WINDOW.height)
	window:SetPoint("CENTER")
	window:SetFrameStrata("DIALOG")
	window:EnableMouse(true)
	-- The mouse (promises 6 and 7): a right click anywhere is Back; the wheel scrolls the page's
	-- list and never moves the pick (the author, 12 Dec: UI.WheelScroll).
	UI.Mouse.Back(window)
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta)
		UI.WheelScroll(delta)
	end)
	window:EnableGamePadButton(true)
	UI.Background(window, C.window)
	window:Hide()
	UI.AddRoot(window)
	UI.GameFrame(window)
	-- (The look pass: the game's gold glow round a metal frame that has the pad, under the frame
	-- and the window's back; plain without it.)
	if UI.HasArt("gamepad-uiframemetal-focus") then
		window.glow = window:CreateTexture(nil, "BACKGROUND", nil, -8)
		window.glow:SetAtlas("gamepad-uiframemetal-focus")
		window.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		window.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
	end

	-- (Everything sits inside the frame's edges; the title band is the top of the frame.)
	local F = UI.FRAME
	local inner = CreateFrame("Frame", nil, window)
	UI.Name(inner, "inner")
	inner:SetPoint("TOPLEFT", F.side, -F.top)
	inner:SetPoint("BOTTOMRIGHT", -F.side, F.bottom)
	window.inner = inner
	-- (The game's Settings inner frame over the back, its page side only: from 202 of its 886
	-- across, right of the line it draws for its own list. It darkens the page's edges.)
	local back = window:CreateTexture(nil, "BACKGROUND", nil, 1)
	if UI.ArtPart(back, "options_innerframe", 202 / 886, 1, 0, 1) then
		back:SetPoint("TOPLEFT", inner)
		back:SetPoint("BOTTOMRIGHT", inner)
		window.innerArt = back
	else
		back:Hide()
	end
	local top = CreateFrame("Frame", nil, window)
	UI.Name(top, "top")
	top:SetPoint("TOPLEFT", F.side, 0)
	top:SetPoint("TOPRIGHT", -F.side, 0)
	top:SetHeight(F.top)
	local title = UI.Text(top, "GameFontNormalLarge", C.title)
	title:SetPoint("CENTER")
	title:SetText("FamiliarPad")
	window.title = title
	window.profile = UI.Text(top, "GameFontHighlightSmall", C.muted)
	window.profile:SetPoint("RIGHT", -S.pad, 0)
	-- (L3 has no room on the prompt line, so its picture sits with what it changes.)
	window.view = UI.Text(top, "GameFontHighlightSmall", C.text)
	window.view.keySize = 20

	local rail = CreateFrame("Frame", nil, window)
	UI.Name(rail, "rail")
	rail:SetPoint("TOPLEFT", inner, "TOPLEFT")
	rail:SetPoint("TOPRIGHT", inner, "TOPRIGHT")
	rail:SetHeight(S.rail)
	UI.Background(rail, C.panel)
	UI.Line(rail, "BOTTOM")
	-- (Docked, the rail has room for one name: the section showing, between its two buttons.)
	window.sectionName = UI.Text(rail, "GameFontNormal", C.gold)
	window.sectionName:SetPoint("CENTER")
	window.sectionName:Hide()
	window.prevGlyph = UI.Text(rail, "GameFontHighlightSmall", C.text)
	window.prevGlyph.keySize = 22
	window.prevGlyph:SetPoint("LEFT", 14, 0)
	window.nextGlyph = UI.Text(rail, "GameFontHighlightSmall", C.text)
	window.nextGlyph.keySize = 22
	window.nextGlyph:SetPoint("RIGHT", -14, 0)
	window.tabs = {}
	local previous
	for index, section in ipairs(UI.SECTIONS) do
		local tab = UI.Tab(rail, function() UI.ShowSection(section) end, "rail.tab", true)
		tab.section = section
		tab.picture = UI.SECTION_ICONS[section]
		tab:SetHeight(S.rail)
		UI.DressTab(tab, "rail")
		UI.TabShow(tab, section, false, tab.picture)
		tab:SetWidth(math.floor(tab.label:GetStringWidth() + 24 + (tab.picture and 22 or 0)))
		if previous then
			tab:SetPoint("LEFT", previous, "RIGHT", 1, 0)
		else
			-- (8 clear of the L1 picture, however wide the game draws it: 34.8 at UI scale 0.64,
			-- 3440x1440, where 52 left 3.2. The author's layout report, 10 Dec.)
			tab:SetPoint("LEFT", window.prevGlyph, "RIGHT", 8, 0)
		end
		window.tabs[index] = tab
		previous = tab
	end

	local hints = CreateFrame("Frame", nil, window)
	UI.Name(hints, "hints")
	hints:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT")
	hints:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT")
	hints:SetHeight(S.prompt)
	UI.Line(hints, "TOP")
	window.hintTexts = {}
	window.hintBar = hints
	hints.press = function(spot) UI.Mouse.Press(spot) end -- (a click on a hint presses it)

	-- The pages of the section, under the rail: every tab by name, the one showing filled and
	-- gold, with the buttons that change it at the ends. (the author, 8 Dec, from the game: the hints
	-- said to press a button for tabs that were shown nowhere.) A page opened from another
	-- (Button rules) shows where B goes back to instead.
	local strip = CreateFrame("Frame", nil, window)
	UI.Name(strip, "tabs")
	strip:SetPoint("TOPLEFT", rail, "BOTTOMLEFT")
	strip:SetPoint("TOPRIGHT", rail, "BOTTOMRIGHT")
	strip:SetHeight(S.tabs)
	UI.Line(strip, "BOTTOM")
	window.strip = strip
	window.pageTabs = {}
	window.tabPrev = UI.Text(strip, "GameFontHighlightSmall", C.text)
	window.tabPrev.keySize = 20
	window.tabPrev:SetPoint("LEFT", 14, 0)
	window.tabNext = UI.Text(strip, "GameFontHighlightSmall", C.text)
	window.tabNext.keySize = 20
	window.tabName = UI.Text(strip, "GameFontHighlight", C.text)
	window.tabName:SetPoint("CENTER")
	window.tabName:Hide()
	window.crumb = UI.Text(strip, "GameFontHighlight", C.muted)
	window.crumb.keySize = 18
	window.crumb:SetPoint("LEFT", 14, 0)
	-- (The pictures at the ends of the rail and the tab row take a click: {lb} {rb}, {lt} {rt}.)
	window.ends = { { strip, window.tabPrev, "lt" }, { strip, window.tabNext, "rt" },
		{ rail, window.prevGlyph, "lb" }, { rail, window.nextGlyph, "rb" } }
	for _, ends in ipairs(window.ends) do
		local spot = ends[3]
		ends[2].hit = UI.Mouse.Hit(ends[1], ends[2], nil, nil, function() UI.Mouse.Press(spot) end)
		ends[2].hit:Hide()
	end

	local content = CreateFrame("Frame", nil, window)
	UI.Name(content, "content")
	content:SetPoint("BOTTOMRIGHT", hints, "TOPRIGHT")
	window.content = content
	window.rail = rail

	window:SetScript("OnGamePadButtonDown", function(self, key)
		UI.PassKey(self, false) -- a pad press never goes on to the game
		local spot = KEY_SPOT[key] or key
		-- (FamiliarPad's keyboard asking for a name over the window: the window takes the pad
		-- first, so it hands the press on. Rename, the author 11 Dec.)
		if UI.Chat and UI.Chat.Asking() then
			UI.Chat.Pad(spot)
			return
		end
		UI.Pad(spot)
		UI.StartRepeat(spot, key)
	end)
	window:SetScript("OnShow", function()
		if UI.TargetTooltip then UI.TargetTooltip.Hide() end -- (never over the window)
		UI.FitToScreen()
		UI.Sound("open")
		UI.FadeIn(window, UI.MOTION.open, UI.MOTION.rise)
		ns.Log("ui", "open %s", state.section)
	end)
	window:SetScript("OnHide", function()
		UI.returnTo = nil -- (Back to Edit Mode: only from the page it opened, while the window stays open)
		if UI.CloseConfirm then UI.CloseConfirm() end -- (closing is Cancel)
		if UI.CloseChoiceList then UI.CloseChoiceList() end -- (and leaves a choice as it was)
		if UI.Live then UI.Live.Stop() end
		if UI.TargetTooltip then UI.TargetTooltip.Refresh() end
		-- (Closed at once. Not as a fight starts: the fight's own sounds are the player's.)
		if not (UnitAffectingCombat and UnitAffectingCombat("player")) then
			UI.Sound("close")
		end
		ns.Log("ui", "close")
		ns.Send("WINDOW_CLOSED") -- (Home's finished rows go now: UI/Pages/Home.lua)
	end)
	-- Escape closes it, as other windows (or the search, when it shows); every other key goes on
-- to the game, apart from the letters the search takes.
	window:EnableKeyboard(true)
	window:SetScript("OnKeyDown", function(self, key)
		local escape = key == "ESCAPE"
		local typed = not escape and UI.Search and UI.Search.Key(key) -- (search takes letters)
		UI.PassKey(self, not escape and not typed)
		if escape and UI.Search and UI.CurrentPage() == UI.Search.Page() then
			UI.Search.Close()
		elseif escape then
			self:Hide()
		end
	end)
end

-- Where the piece a live page previews is on the screen, in UIParent's units, with the Live
-- mark's edge and its tag round it: { left, right, bottom, top }, or nil when nothing shows.
local MARK_EDGE, MARK_TAG, DOCK_GAP = 8, 30, 8
local DOCK_LEAST = 300 -- (the least height a docked window shortens to, above a piece; less, it keeps its height)
function UI.PreviewBox(page)
	local target = page and page.live and page.live.Target and page.live.Target()
	if not (target and target:IsShown()) then
		return nil
	end
	local left, bottom = target:GetLeft(), target:GetBottom()
	if not (left and bottom) then
		return nil
	end
	local scale = target:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return { left = left * scale - MARK_EDGE, right = (left + target:GetWidth()) * scale + MARK_EDGE,
		bottom = bottom * scale - MARK_EDGE, top = (bottom + target:GetHeight()) * scale + MARK_EDGE + MARK_TAG }
end

-- The docked window's box on the screen, in the same units (nil when not docked).
function UI.DockBox()
	if not window.docked then
		return nil
	end
	local scale = window:GetScale()
	local wide, tall = window:GetWidth() * scale, window:GetHeight() * scale
	local left = window.dockedAt == "right" and UIParent:GetWidth() - wide or 0
	local top = UIParent:GetHeight()
	return { left = left, right = left + wide, bottom = top - tall, top = top }
end

local PlaceContent -- (below)

-- A change on a live page may move or grow the piece (the bar's Layout or Size): the docked
-- window fits again, and its rows with it, only when its place or height has to change.
function UI.FitDocked(page)
	if not (window.docked and page and page.docking) then
		return
	end
	local side, tall, short = window.dockedAt, window:GetHeight(), window.dockShort
	UI.FitToScreen()
	if window.dockShort ~= short then
		PlaceContent(page)
		if UI.DockAnchor then UI.DockAnchor(page) end
	end
	if (window.dockedAt ~= side or window:GetHeight() ~= tall or window.dockShort ~= short) and page.items and UI.ArrangeDocked then
		UI.ArrangeDocked(page)
	end
end

-- The window keeps its size and shrinks as a whole to fit a small screen (the Deck at a large
-- UI scale), never past the screen's edge.
function UI.FitToScreen()
	local width, height = UIParent:GetWidth(), UIParent:GetHeight()
	local wanted = ns.db and ns.db.layout and ns.db.layout.window or 1 -- Window Size (Edit Mode page)
	if not window.fitWatched then
		window.fitWatched = true
		UI.FitWatch(window, UI.FitToScreen) -- (a new resolution or UI scale while it shows)
	end
	window:ClearAllPoints()
	if window.docked then
		-- Docked: one column down a side of the screen, a third of its width at most (never
		-- under three quarters of its size, so it stays readable on a small screen).
		local scale = UI.Fit(window, "dock", UI.DOCK.width, nil, { size = wanted })
		-- It never covers the piece its page previews (group 1 promise 11; overseer, 10 Dec):
		-- the other side if that one is clear, else it ends above the piece and its list scrolls
		-- (one exception, live.overlap: below).
		-- (16 from the screen's edges; a little less on a screen as short as the Deck's at its
		-- largest UI scale, where 16 would cost the rows.)
		local margin = height >= 900 and UI.SCREEN_MARGIN or 0
		local side, tall = window.docked, (height - 2 * margin) / scale
		local page = UI.Live and UI.Live.Showing()
		local box = page and UI.PreviewBox(page)
		if box then
			local wide = UI.DOCK.width * scale
			local function Covers(at)
				local left = at == "right" and width - wide - margin or margin
				return box.left < left + wide and box.right > left and box.top > 0
			end
			if Covers(side) then
				local other = side == "left" and "right" or "left"
				local above = math.max(0, height - margin - box.top - DOCK_GAP) / scale
				if not Covers(other) then
					side = other
				elseif above >= DOCK_LEAST or not (page and page.live.overlap) then
					tall = above
				else
					-- (A page whose piece may sit in the middle as tall as most of the screen, Peek Map's
					-- Middle, says live.overlap: with no room above it for the rows, the window keeps its
					-- full height on the side it covers less of, over the piece's edge, and the rest of
					-- the piece still shows.)
					local function Over(at)
						local left = at == "right" and width - wide - margin or margin
						return math.max(0, math.min(box.right, left + wide) - math.max(box.left, left))
					end
					if Over(other) < Over(side) then
						side = other
					end
				end
			end
		end
		window.dockedAt = side
		window.dockShort = tall < (height - 2 * margin) / scale - 0.5
		window:SetSize(UI.DOCK.width, math.floor(tall))
		local corner = side == "right" and "TOPRIGHT" or "TOPLEFT"
		window:SetPoint(corner, UIParent, corner, (side == "right" and -margin or margin) / scale, -margin / scale)
		return
	end
	UI.Fit(window, "window", UI.WINDOW.width, UI.WINDOW.height, { size = wanted })
	window:SetSize(UI.WINDOW.width, UI.WINDOW.height)
	window:SetPoint("CENTER")
end

-- How tall a docked page's rows may be: the window less its bars and About this setting.
function UI.DockRoom(page)
	return window:GetHeight() - UI.FRAME.top - UI.FRAME.bottom - S.rail - (window.dockShort and 0 or S.tabs) - S.prompt * (window.hintRows or 1) - UI.DockAbout(page) - 14
end
-- About this setting's height docked: shorter when the window is (only the row's own words); at
-- full height only as tall as the page's longest About needs (UI.DockAboutNeeds).
function UI.DockAbout(page)
	if window and window.docked and window.dockShort then
		return UI.DOCK.aboutShort
	end
	if page and UI.DockAboutNeeds then
		page.dockAboutNeeds = page.dockAboutNeeds or UI.DockAboutNeeds(page)
		return page.dockAboutNeeds
	end
	return UI.DOCK.about
end
-- How tall a full page's column of rows may be: the content less the page's title and margins.
UI.PAGE_TOP = 84
UI.PAGE_GAP = 8 -- (clear between the line under the title and the rows)
function UI.PageRoom()
	local strip = window.strip:IsShown() and S.tabs or 0
	return UI.WINDOW.height - UI.FRAME.top - UI.FRAME.bottom - S.rail - strip - S.prompt - UI.PAGE_TOP - S.pad
end

-- One hint: the button's own picture, as the game's prompts show it, then what it does.
-- (Tokens: UI.Text draws them, Core/Devices.lua. A paddle has no picture and shows its name.)
local HINT_KEYS = { lbrb = "{lb}{rb}", ltrt = "{lt}{rt}", holds = "{lb}{rb}{lt}{rt}", ls = "{lstick}", rs = "{rstick}",
	ltlt = "{lt}{lt}", rtrt = "{rt}{rt}", doubletap = "{lt}{lt} {rt}{rt}", leftright = "{left}{right}" }
UI.HINT_KEY_SIZE = 18
function UI.HintText(spot, label)
	-- ("press": no one button. Quick Bind's "Press a Button: Put It Here", any button does.)
	if spot == "press" then
		return label
	end
	return (HINT_KEYS[spot] or ("{" .. spot .. "}")) .. " " .. label
end

-- A hint bar: { { "bottom", "Choose" }, { "right", "Back" }, ... } in the pad's own names, right
-- to left from the bar's right edge. texts keeps the font strings between calls. wrap: a line
-- too long for the bar goes on in a row above, the first hints staying on the top row (a piece
-- in the game is narrower than the window); returns how many rows.
local HINT_GAP = 22
function UI.DrawHints(bar, texts, list, wrap)
	for _, text in ipairs(texts) do
		text:Hide()
		if UI.Mouse then
			UI.Mouse.HideHints(text)
		end
	end
	local room = wrap and (bar:GetWidth() - S.pad - (bar.leftPad or S.pad)) or math.huge
	-- Which row each hint goes on: filled from the last hint (Back, in the corner) leftwards.
	local rowOf, rows, used = {}, 1, 0
	for index = #list, 1, -1 do
		local text = texts[index] or UI.Text(bar, "GameFontHighlightSmall", C.text)
		texts[index] = text
		text.keySize = UI.HINT_KEY_SIZE
		text:SetText(UI.HintText(list[index][1], list[index][2]))
		local width = text:GetStringWidth()
		if used > 0 and used + HINT_GAP + width > room then
			rows, used = rows + 1, 0
		end
		used = used + (used > 0 and HINT_GAP or 0) + width
		rowOf[index] = rows
	end
	local rowHeight = bar.rowHeight or bar:GetHeight()
	bar.rowHeight = rowHeight
	local previous, row
	for index = #list, 1, -1 do
		local text = texts[index]
		text:ClearAllPoints()
		if previous and rowOf[index] == row then
			text:SetPoint("RIGHT", previous, "LEFT", -HINT_GAP, 0)
		elseif wrap then
			-- (Rows from the bottom: the last hints in the bottom row, by Back's corner.)
			text:SetPoint("RIGHT", bar, "BOTTOMRIGHT", -S.pad, (rowOf[index] - 0.5) * rowHeight)
		else
			text:SetPoint("RIGHT", -S.pad, 0)
		end
		text:Show()
		if UI.Mouse then
			UI.Mouse.HintHits(bar, text, list[index][1]) -- (each hint a click: the mouse, promise 1)
		end
		previous, row = text, rowOf[index]
	end
	return rows
end

-- The window's prompt line: always in the one order (the Style board), left to right Close,
-- Search, Section, Tab, (Live Preview), Change, Reset To Default, Clear, Choose, Back, so a
-- button is always in the same place. Close is on every page (Options closes from anywhere).
UI.HINT_ORDER = { menu = 1, view = 2, lbrb = 3, lb = 3, rb = 3, ltrt = 4, ltlt = 4, rtrt = 4, doubletap = 4, r3 = 5, l3 = 5, dpad = 6, dpadud = 6, dpadlr = 6, top = 7, left = 8, bottom = 9, right = 10 }
-- piece: a piece in the game (Quick Bind, the bags, chat, Edit Mode): Options is its own there,
-- so Close isn't added for it.
function UI.OrderHints(list, piece)
	local sorted, close = {}, piece and true or false
	for index, hint in ipairs(list) do
		sorted[index] = { hint[1], hint[2], index }
		close = close or hint[1] == "menu"
	end
	if not close then
		table.insert(sorted, { "menu", "Close", 0 })
	end
	table.sort(sorted, function(a, b)
		local x, y = UI.HINT_ORDER[a[1]] or 6, UI.HINT_ORDER[b[1]] or 6
		if x ~= y then
			return x < y
		end
		return a[3] < b[3]
	end)
	for _, hint in ipairs(sorted) do
		hint[3] = nil
	end
	return sorted
end
-- A piece's prompt line: the same order and look as the window's, on a dark band so it reads
-- over the game world (redesign group 4). bar: the piece's hint frame; texts: kept between calls.
function UI.PieceHints(bar, texts, list)
	if not bar.band then
		bar.band = UI.Fill(bar:CreateTexture(nil, "BACKGROUND"), { 0.06, 0.05, 0.04, 0.85 })
		bar.band:SetAllPoints()
	end
	local rows = UI.DrawHints(bar, texts, UI.OrderHints(list, true), true)
	-- (Two rows when the piece is too narrow for one: the bar grows up, and the piece by as much,
	-- so nothing above is covered. bar.grow(extra) lets the piece make the room.)
	bar:SetHeight(rows * bar.rowHeight)
	if bar.grow then
		bar.grow((rows - 1) * bar.rowHeight)
	end
	return rows
end

function UI.SetHints(list)
	-- (Too long for the window, docked above all, the line goes on in a second row: the author saw
	-- Close cut off at the left of the docked window, 10 Dec. The content shrinks by the row.)
	-- (Opened from Edit Mode's Square Settings: Back says where it goes.)
	local back = UI.returnTo
	if back and UI.CurrentPage and back.page == UI.CurrentPage() then
		local named = {}
		for index, hint in ipairs(list) do
			named[index] = hint[1] == "right" and { "right", "Back to " .. back.label } or hint
		end
		list = named
	end
	-- (Section and Tab are not on the prompt line: the rail and the tab strip show their {lb} {rb}
	-- and {lt} {rt} pictures where they are. The review of 15 Dec: Your Buttons had 9 prompts.)
	local shown = {}
	for _, hint in ipairs(list) do
		if hint[1] ~= "lbrb" and hint[1] ~= "ltrt" then
			table.insert(shown, hint)
		end
	end
	list = shown
	local bar = window.hintBar
	bar.rowHeight, bar.leftPad = S.prompt, 8
	local rows = UI.DrawHints(bar, window.hintTexts, UI.OrderHints(list), true)
	if rows ~= (window.hintRows or 1) then
		window.hintRows = rows
		bar:SetHeight(rows * S.prompt)
		local page = UI.CurrentPage and UI.CurrentPage()
		if window.docked and page and page.items and UI.ArrangeDocked and not window.arranging then
			window.arranging = true
			UI.ArrangeDocked(page)
			window.arranging = nil
		end
	end
end

-- A page of setting rows shows only what works on the row with focus (promise 5): Change on a
-- row with a value, Choose (by its own name) on a row that opens something, Reset To Default
-- and Clear where the row has them. Docked, the section, tab and Search buttons do nothing, so
-- they aren't shown.
function UI.RowHints(page, row)
	local list = {}
	if not page.docking then
		table.insert(list, { "view", "Search" })
		table.insert(list, { "lbrb", "Section" })
		if #PagesOf(page.section) > 1 and not page.hidden then
			table.insert(list, { "ltrt", "Tab" })
		end
		if page.live then
			table.insert(list, { "r3", "Live Preview" })
		end
	end
	if row and row.cellOf then
		row = row.cellOf -- (a table cell's choice list closed: the table row's hints again)
	end
	if row and row.kind == "cells" then
		-- (A table row: the D-pad goes cell to cell, Cross changes the one with focus.)
		table.insert(list, { "dpad", "Move" })
		table.insert(list, { "top", "Reset To Default" })
		table.insert(list, { "bottom", "Change" })
	elseif row then
		if (row.kind == "toggle" or row.kind == "choice" or row.kind == "slider") and not row.listOnly then
			table.insert(list, { "dpad", "Change" })
		end
		if row.default ~= nil and row.set then
			table.insert(list, { "top", "Reset To Default" })
		end
		if row.clear then
			table.insert(list, { "left", row.clearLabel or "Clear" })
		end
		if row.open then
			table.insert(list, { "bottom", row.openLabel or "Open" })
		elseif row.kind == "choice" then
			table.insert(list, { "bottom", "Open List" })
		end
	end
	table.insert(list, { "right", "Back" })
	return list
end

local current -- the page showing
function UI.CurrentPage()
	return current
end

local function PageTab(index)
	local tab = window.pageTabs[index]
	if not tab then
		tab = UI.Tab(window.strip, function(self) UI.ShowPage(self.page) end)
		-- (In the game's art the tab stands on the strip's foot, as the game's own; plain, 6 short.)
		tab:SetHeight(UI.DressTab(tab, "tab") and S.tabs or S.tabs - 6)
		tab.folder = true -- (the one showing runs into the page: UI.TabArt)
		window.pageTabs[index] = tab
	end
	return tab
end
local function DrawPageTabs(page)
	local pages = page.hidden and {} or PagesOf(page.section)
	local previous
	window.tabName:SetShown(window.docked and true or false)
	if window.docked then
		-- Docked: the tab showing by name, and how many there are, between the two buttons.
		local at = 1
		for index, each in ipairs(pages) do
			if each == page or each == page.normal then at = index end
		end
		for _, tab in ipairs(window.pageTabs) do
			tab:Hide()
		end
		-- (The live view is one page until Back: LT and RT do nothing there, so they aren't shown.)
		window.tabName:SetText(page.tab or page.section)
		window.tabPrev:Hide()
		window.tabNext:Hide()
		window.crumb:Hide()
		return
	end
	for index, each in ipairs(pages) do
		local tab = PageTab(index)
		local name = each.tab or each.section
		tab.page = each
		tab:ClearAllPoints()
		if previous then
			tab:SetPoint("LEFT", previous, "RIGHT", 2, 0)
		else
			tab:SetPoint("LEFT", window.tabPrev, "RIGHT", 8, 0)
		end
		UI.TabShow(tab, name, each == page)
		tab:Show()
		previous = tab
	end
	-- (Each tab its name and 16 each side; a section with many tabs, Interface's ten, gives up the
	-- sides first, down to 6, so the row and its {rt} stay inside the window at 1069 wide.)
	local names, pad = 0, 32
	for index = 1, #pages do
		names = names + window.pageTabs[index].label:GetStringWidth()
	end
	local room = (window.strip:GetWidth() or 0) - 14 - 20 - 8 - 8 - 20 - 14 - 2 * math.max(0, #pages - 1)
	if #pages > 0 and room > 0 and names + pad * #pages > room then
		pad = math.max(12, math.floor((room - names) / #pages))
	end
	for index = 1, #pages do
		local tab = window.pageTabs[index]
		tab:SetWidth(math.floor(tab.label:GetStringWidth() + pad))
	end
	for index = #pages + 1, #window.pageTabs do
		window.pageTabs[index]:Hide()
	end
	-- (One page: nothing to change, so no buttons.)
	local several = #pages > 1
	window.tabPrev:SetShown(several)
	window.tabNext:SetShown(several)
	if several then
		window.tabPrev:SetText("{lt}")
		window.tabNext:SetText("{rt}")
		window.tabNext:ClearAllPoints()
		window.tabNext:SetPoint("LEFT", previous, "RIGHT", 8, 0)
	end
	window.crumb:SetShown(page.hidden and true or false)
	if page.hidden and UI.returnTo and UI.returnTo.page == page then
		window.crumb:SetText("{right} Back to " .. UI.returnTo.label)
	elseif page.hidden then
		local back = page.back
		local where = back and (back.section .. (back.tab and back.tab ~= back.section and (" › " .. back.tab) or "")) or page.section
		window.crumb:SetText("{right} Back to " .. where)
	end
end

-- The tab row and the content under it. Docked and short (ending above the piece it previews),
-- the window has no tab row: the rail names the section and the tab together.
PlaceContent = function(page)
	local short = window.docked and window.dockShort
	local strip
	if window.docked then
		strip = not short
	else
		strip = page.hidden or #PagesOf(page.section) > 1
	end
	window.strip:SetShown(strip and true or false)
	window.content:ClearAllPoints()
	window.content:SetPoint("TOPLEFT", strip and window.strip or window.rail, "BOTTOMLEFT")
	window.content:SetPoint("BOTTOMRIGHT", window.hintBar, "TOPRIGHT")
	window.sectionName:SetText(short and page.tab and page.tab ~= page.section and (page.section .. " › " .. page.tab) or page.section)
end

local ShowPageNow
function UI.ShowPage(page)
	local first = page and not page.frame
	return ns.Timed(function() return "page " .. tostring(page and page.section) .. " › " .. tostring(page and page.tab) .. (first and " (first build)" or "") end,
		ShowPageNow, page)
end
function ShowPageNow(page)
	-- (Another page: an open choice list is left as it was. The same page drawn again, after a
	-- live choice was shown, keeps it open.)
	if UI.CloseChoiceList and UI.ChoiceListPage() ~= page then
		UI.CloseChoiceList()
	end
	if current and current.frame then
		current.frame:Hide()
	end
	if UI.returnTo and UI.returnTo.page ~= page then
		UI.returnTo = nil -- (another page: Back is that page's own again)
	end
	if current ~= page and UI.WheelDone then
		UI.WheelDone(page) -- (a page comes back with its pick in view)
	end
	if UI.Live then
		UI.Live.Stop()
	end
	-- (By page, never by row: the author, 8 Dec, didn't want the window to snap about mid-page.)
	local side = page.docking and (page.live.side or "left") or nil
	if window.docked ~= side then
		window.docked = side
		UI.FitToScreen()
	end
	current = page
	state.section = page.section
	state.tabs[page.section] = page.tab
	if not page.frame then
		page.frame = CreateFrame("Frame", nil, window.content)
		UI.Name(page.frame, "page")
		page.frame:SetAllPoints()
		page:Build(page.frame)
	end
	page.frame:Show()
	-- (Every row reads the saved value again as its page shows: the live view and the page are two
	-- builds of one page, and a change in one wasn't seen in the other until a reload. The author,
	-- 11 Dec 5:19 PM, reported twice.)
	for _, row in ipairs(page.rows or {}) do
		if row.frame and UI.RefreshRow then
			UI.RefreshRow(row)
		end
	end
	if UI.paging then
		UI.FadeIn(page.frame, UI.MOTION.page) -- (a section or tab change: the page fades in)
	end
	if page.Show then
		page:Show()
	end
	for _, tab in ipairs(window.tabs) do
		UI.TabShow(tab, nil, tab.section == page.section, tab.picture)
		tab:SetShown(not window.docked)
	end
	-- (Docked, LB and RB do nothing: the section by name alone.)
	window.sectionName:SetShown(window.docked and true or false)
	window.sectionName:SetText(page.section)
	window.prevGlyph:SetShown(not window.docked)
	window.nextGlyph:SetShown(not window.docked)
	window.profile:SetShown(not window.docked)
	DrawPageTabs(page)
	-- (A section with one tab has no tab row: promise 3. A page opened from another keeps it,
	-- for the way back.)
	PlaceContent(page)
	window.prevGlyph:SetText("{lb}")
	window.nextGlyph:SetText("{rb}")
	for _, ends in ipairs(window.ends) do -- (a click only where its picture shows)
		ends[2].hit:SetShown(ends[2]:IsShown() and (ends[2]:GetText() or "") ~= "")
	end
	window.view:SetText("{l3} " .. (ns.db.advanced and "Advanced" or "Simple"))
	window.view:ClearAllPoints()
	if window.docked then
		window.view:SetPoint("RIGHT", -12, 0)
	else
		window.view:SetPoint("RIGHT", window.profile, "LEFT", -24, 0)
	end
	window.profile:SetText("Profile: " .. (UnitName and UnitName("player") or "?"))
	UI.SetHints(page.hints or UI.RowHints(page, page.rows and page.rows[page.selected or 1]))
	if UI.Select then
		UI.Select(page, page.selected or 1)
	end
	if page.docking and UI.Live then
		UI.Live.Start(page)
		UI.FitDocked(page) -- (the piece shows now: keep clear of it)
	end
	ns.Log("ui", "page %s%s", page.section, page.tab and (" › " .. page.tab) or "")
end


-- A live page's live view (the author, 8 Dec: "Keep the current layout, but instead of the interface
-- changing when you goto the section, there needs to be a button to start editing and it shows
-- the current live preview"): the same page built again as one column down a side of the
-- screen, the real thing marked. R3 on the page opens it and Back leaves it. It is a fixed
-- flow (the author, 9 Dec: it "should remove the ability to move tabs/sections ... Back exits it so
-- it's fine"): the section, tab and Search buttons do nothing in it. Made once per page.
local function LiveView(page)
	if not page.liveView then
		local view = setmetatable({ docking = true, normal = page, back = page, frame = false, rows = false,
			items = false, liveHint = false, liveCard = false,
			liveView = false }, { __index = page })
		page.liveView = view
	end
	page.liveView.selected = page.selected
	return page.liveView
end
UI.LiveView = LiveView

function UI.ShowSection(section)
	local pages = PagesOf(section)
	if #pages == 0 then
		return
	end
	local wanted = state.tabs[section]
	for _, page in ipairs(pages) do
		if page.tab == wanted then
			return UI.ShowPage(page)
		end
	end
	UI.ShowPage(pages[1])
end

local function Step(list, item, delta)
	for index, value in ipairs(list) do
		if value == item then
			return list[(index - 1 + delta) % #list + 1]
		end
	end
	return list[1]
end

-- Up and Down held repeat, and speed up (redesign group 2: a list of 50 special actions): the
-- first repeat after 0.4 s, then every 0.1 s, every 0.05 s after eight. The game doesn't say
-- when a button comes up while a window has the pad, so the pad itself is asked (UI.PadHeld).
local REPEATS = { up = true, down = true }
local held
local repeater = CreateFrame("Frame")
repeater:Hide()
function UI.RepeatTick(elapsed)
	if not held or not (window and window:IsShown()) or not UI.PadHeld(held.key) then
		held = nil
		repeater:Hide()
		return
	end
	held.wait = held.wait - elapsed
	if held.wait <= 0 then
		held.count = held.count + 1
		held.wait = held.count >= 8 and 0.05 or 0.1
		UI.repeating = true -- (held: the focus jumps, no glide)
		UI.Pad(held.spot)
		UI.repeating = nil
	end
end
function UI.StartRepeat(spot, key)
	if REPEATS[spot] then
		held = { spot = spot, key = key, wait = 0.4, count = 0 }
		repeater:Show()
	else
		held = nil
		repeater:Hide()
	end
end
repeater:SetScript("OnUpdate", ns.Metered("Window", function(_, elapsed) UI.RepeatTick(elapsed) end))

-- The pad, in the window: the shell's own buttons first, then the page's rows. (The look pass:
-- each press plays the game's sound for it, once: a move, a section or tab, Back, or Choose
-- for any other Cross that played none of its own.)
local PadPress
local MOVES = { up = true, down = true, dleft = true, dright = true }
-- Where a page's focus is, to tell a move from a press that moved nothing: its row (page.selected
-- or page.at), or page:FocusKey() for a page that keeps its own (Rings: a ring and a spot).
local function FocusOf(page)
	if not page then
		return nil
	end
	if page.FocusKey then
		return page:FocusKey()
	end
	return (page.selected or 0) * 10000 + (page.at or 0)
end
function UI.Pad(spot)
	if UI.Mouse then
		UI.Mouse.Look() -- (where the pointer is now: only moving it from here picks by pointing)
	end
	local page = current
	UI.WheelDone(page) -- (a press brings the pick back into view after the wheel scrolled it away)
	local before = FocusOf(page)
	UI.moving, UI.paging, UI.soundPlayed = MOVES[spot], nil, nil
	PadPress(spot)
	UI.moving, UI.paging = nil, nil
	if window:IsShown() then
		local now = current
		if MOVES[spot] and now == page and FocusOf(now) ~= before then
			UI.Sound("move")
		elseif spot == "bottom" and not UI.soundPlayed then
			UI.Sound("choose")
		end
	end
end
PadPress = function(spot)
	ns.Log("input", "window %s", spot)
	local page = current
	if UI.ConfirmPad and UI.ConfirmPad(spot) then
		return
	end
	if UI.ChoiceListPad and UI.ChoiceListPad(spot) then
		return
	end
	if page and page.OnPad and page:OnPad(spot) then
		return
	end
	if page and page.docking and (spot == "view" or spot == "lb" or spot == "rb" or spot == "lt" or spot == "rt") then
		return -- (the live view: one page until Back)
	elseif spot == "view" and UI.Search then
		UI.Search.Open()
	elseif spot == "lb" or spot == "rb" then
		local sections = {}
		for _, section in ipairs(UI.SECTIONS) do
			if #PagesOf(section) > 0 then
				table.insert(sections, section)
			end
		end
		UI.paging = true
		UI.Sound("tab")
		UI.ShowSection(Step(sections, state.section, spot == "lb" and -1 or 1))
	elseif spot == "lt" or spot == "rt" then
		local pages = PagesOf(state.section)
		if #pages > 1 then
			UI.paging = true
			UI.Sound("tab")
			UI.ShowPage(Step(pages, page.normal or page, spot == "lt" and -1 or 1))
		end
	elseif spot == "r3" and page and page.live and not page.docking then
		UI.ShowPage(LiveView(page))
	elseif spot == "right" and page and UI.returnTo and UI.returnTo.page == page then
		-- (Opened from Edit Mode's Square Settings: Back goes back there, the piece picked.)
		local back = UI.returnTo
		UI.returnTo = nil
		window:Hide()
		back.go()
	elseif spot == "right" and page and page.back then
		UI.Sound("close")
		if page.normal then
			page.normal.selected = page.selected
		end
		UI.ShowPage(page.back)
	elseif spot == "menu" or spot == "right" then
		window:Hide()
	elseif spot == "l3" then
		ns.db.advanced = not ns.db.advanced
		if page and page.docking then
			UI.ShowPage(page) -- (the live view stays the live view)
		else
			UI.ShowSection(state.section)
		end
	elseif UI.RowPad and page then
		UI.RowPad(page, spot)
	end
end

ns.defaults.advanced = false
-- The first time FamiliarPad opens it shows the setup guide (UI/Setup.lua), every step skippable.
ns.defaults.welcomed = false
-- And by itself on the first login with FamiliarPad (the author 8 Dec: he expected it there), a few
-- seconds in, once the game has settled; after a fight if one is on. Only ever once.
UI.WELCOME_DELAY = 4
ns.SafeSlot("welcome")
local screen
local function Welcome()
	if ns.db.welcomed or screen.IsOpen() or not part.on then
		return
	end
	if InCombatLockdown() then
		ns.WhenSafe("welcome", Welcome)
		return
	end
	UI.Toggle()
end
-- (On at the login, or once the game's Gamepad mode is turned on after a login with it off: the guide
-- waits for that.)
function part.Enable()
	if ns.db and not ns.db.welcomed then
		part.After(UI.WELCOME_DELAY, Welcome)
	end
end

-- Opens the window: on a section (and its tab), or where it was. The first time ever, the setup guide
-- instead (UI/Setup.lua).
local function OpenNow(section, tab)
	if not window then
		Make()
	end
	if not section and not ns.db.welcomed then
		ns.db.welcomed = true
		if UI.Setup then
			UI.Setup.Open()
		else
			UI.Open("Camera and feel", "Your Controller")
		end
		return
	end
	window:Show()
	if section and tab then
		state.tabs[section] = tab
	end
	UI.ShowSection(section or state.section)
	ns.Send("WINDOW_OPENED") -- (What's New's Rings hint: Core/Hints.lua)
end

-- A fight closes the window as it starts, the way Controller Forever closes its menu, so every
-- button is the player's at once (promise 9; PLAYER_REGEN_DISABLED comes before the lockdown).
-- Reopened after the fight, the window is where it was. It doesn't open in a fight: the game's own
-- words in its red error line, and nothing is queued. Both in the owner.
screen = part.Screen({ name = "Window", Open = OpenNow,
	Close = function(why)
		if why == "fight" then
			ns.Log("ui", "a fight started: the window closes")
		end
		window:Hide()
	end,
	IsOpen = function() return window ~= nil and window:IsShown() end })
UI.WindowScreen = screen
UI.RefuseInFight = ns.RefuseInFight -- (the owner's, Core/Lifecycle.lua: the one wording)

function UI.Toggle()
	if screen.IsOpen() then
		window:Hide()
		return
	end
	return screen.Open()
end

function UI.Open(section, tab)
	return screen.Open(section, tab)
end

-- Hold L3 + R3 for one second to open or close FamiliarPad from anywhere (in a fight it says it
-- can't, as the Game Menu's button and /fpad do). Read from the pad's state ten times a second; it fires once per hold.
ns.defaults.holdToOpen = true
local HOLD_TIME = 1
local function StickButton(key, fallback)
	local index = C_GamePad and C_GamePad.ButtonBindingToIndex and C_GamePad.ButtonBindingToIndex(key)
	return index and index + 1 or fallback
end
local since, fired = nil, false
function UI.CheckHold()
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	local buttons = state and state.buttons
	ns.NotePaddles(buttons)
	local both = ns.db and ns.db.holdToOpen and part.on and buttons and buttons[StickButton("PADLSTICK", 9)]
		and buttons[StickButton("PADRSTICK", 10)]
	if not both then
		since, fired = nil, false
		return
	end
	since = since or GetTime()
	if GetTime() - since >= HOLD_TIME and not fired then
		fired = true
		ns.Log("input", "L3 + R3 held: open FamiliarPad")
		UI.Toggle()

	end
end

-- "Press the button for this" (Special actions, a ring's Key Binding, the bag's Bind, the setup
-- guide). The buttons held choose the layer: LT, RT or both, else LB or RB (the author, 8 Dec: holding
-- L1 or R1 must reach its layer, not bind L1 at once). So a shoulder pressed by itself waits:
-- another button pressed while it is down goes on that shoulder's layer, and the shoulder let
-- go with nothing else pressed is the button meant. The pad itself is asked, as the game does
-- not say when a button comes up while a window has the pad.
local function PadHeld(key, fallback)
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	local buttons = state and state.buttons
	return buttons and buttons[StickButton(key, fallback)] == true or false
end
UI.PadHeld = PadHeld
local SHOULDER_KEY = { lb = { "PADLSHOULDER", 5 }, rb = { "PADRSHOULDER", 6 } }

-- Double Tap while a FamiliarPad screen has the pad's keys (Quick Bind): the pad itself read on each
-- look, as the triggers' secure buttons do in play (Core/DoubleTap.lua). A tap: the trigger
-- pressed and let go inside the Hold Time, nothing else pressed; then the same trigger pressed
-- again inside Double Tap Speed's wait, the other not held: its set for as long as it is held.
local TRIGGER_INDEX = { PADLTRIGGER = 7, PADRTRIGGER = 8 }
local watch = {}
function UI.DoubleTapWatch()
	if not (ns.DoubleTapOn and ns.DoubleTapOn()) then
		wipe(watch)
		return nil
	end
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	local buttons = state and state.buttons
	if not buttons then
		return nil
	end
	local now = GetTime()
	local holdTime = (ns.db.holdTicks or 3) * 0.2
	local wait = ns.DOUBLE_TAP_TICKS[ns.DoubleTapSpeed()] * 0.2
	local found
	for _, entry in ipairs(ns.DOUBLE_TAP) do
		local mine = StickButton(entry.key, TRIGGER_INDEX[entry.key])
		local otherKey = entry.other == "lt" and "PADLTRIGGER" or "PADRTRIGGER"
		local other = buttons[StickButton(otherKey, TRIGGER_INDEX[otherKey])] == true
		local busy = other
		for index, down in pairs(buttons) do
			busy = busy or (down == true and index ~= mine)
		end
		local w = watch[entry.which] or {}
		watch[entry.which] = w
		if buttons[mine] == true then
			if not w.down then
				w.down, w.at, w.used = true, now, busy
				w.marked = ns.DoubleTapOn(entry.which) and w.waitUntil ~= nil and now <= w.waitUntil and not other or nil
				w.waitUntil = nil
			else
				w.used = w.used or busy
				if other then
					w.marked = nil
				end
			end
		elseif w.down then
			if not w.marked and not w.used and now - w.at < holdTime then
				w.waitUntil = now + wait
			end
			w.down, w.marked = nil, nil
		end
		if w.marked then
			found = entry.layer
		end
	end
	return found
end

function UI.HeldLayer()
	local doubleTap = UI.DoubleTapWatch()
	if doubleTap then
		return doubleTap
	end
	local lt, rt = PadHeld("PADLTRIGGER", 7), PadHeld("PADRTRIGGER", 8)
	if lt or rt then
		return lt and rt and "LTRT" or lt and "LT" or "RT"
	end
	local lb, rb = PadHeld("PADLSHOULDER", 5), PadHeld("PADRSHOULDER", 6)
	return lb and rb and "LBRB" or lb and "LB" or rb and "RB" or ""
end

local shoulderWait -- { spot = "lb", decide = fn, at = when }: a shoulder is down and nothing is decided yet
function UI.BindCancel()
	shoulderWait = nil
end
-- A press while a screen waits for a button. decide(layer, spot) is called once the button is
-- known: now, or when a lone shoulder is tapped: let go within Hold Time (Keybindings › Config).
-- A shoulder held longer was held to show its set: let go, it decides nothing (the author, 15 Dec
-- 11:12 PM CT: "if I release r1/l1 and didn't bind it, upon release it binds to r1/l1").
-- Returns true if it was called now.
function UI.BindPress(spot, decide)
	if not ns.SPOT[spot] then
		return false -- (the triggers only pick the layer)
	end
	local layer = UI.HeldLayer()
	if spot == "lb" or spot == "rb" then
		if layer == "LB" or layer == "RB" or layer == "LBRB" then
			-- (Down by itself, or the second shoulder: a shoulder has no place on a shoulder layer.)
			if not shoulderWait then
				shoulderWait = { spot = spot, decide = decide, at = GetTime() }
				ns.Log("input", "bind: %s down, waiting for a button or its release", spot)
			end
			return false
		end
		-- (With a trigger held: the shoulder on that trigger's layer. If the pad can't be read,
		-- the shoulder itself, at once, as before.)
	end
	shoulderWait = nil
	decide(layer, spot)
	return true
end
function UI.BindPoll()
	local wait = shoulderWait
	local key = wait and SHOULDER_KEY[wait.spot]
	if wait and not PadHeld(key[1], key[2]) then
		shoulderWait = nil
		if GetTime() - wait.at >= (ns.db.holdTicks or 3) * 0.2 then
			ns.Log("input", "bind: %s let go after a hold: its set was shown, nothing chosen", wait.spot)
			return
		end
		wait.decide("", wait.spot)
	end
end
-- What a waiting screen says about layers.
UI.BIND_HOW = "Hold {lt}, {rt}, {lb} or {rb} first for that set."

-- (While on: with Gamepad mode off nothing holds L3 + R3 or waits on a button.)
part.Ticker(0.1, function()
	UI.CheckHold()
	UI.BindPoll()
end)

-- The game's Gamepad mode goes off: every screen has closed (the owner), and anything else of
-- FamiliarPad's still open closes. (The bar and the cast bar look after themselves; a part that can't
-- be hidden in a fight is never open in one.)
function part.Disable()
	for _, root in ipairs(UI.roots) do
		local frame = root.frame
		local own = (UI.Bar and frame == UI.Bar.root) or (UI.CastBar and UI.CastBar.Frame and frame == UI.CastBar.Frame())
		if not own and frame:IsShown() and not (InCombatLockdown() and frame.IsProtected and frame:IsProtected()) then
			frame:Hide()
		end
	end
end
