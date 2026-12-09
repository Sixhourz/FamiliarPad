-- The window every setting screen lives in: a top bar (title, search, Simple / Advanced,
-- profile), the rail of sections across the top (LB / RB move along it), the page, and the
-- hint bar. Driven with the pad: the window takes pad buttons while it's open
-- (OnGamePadButtonDown), and the same scheme works on every screen:
--   D-pad up/down move · left/right change · A choose · B back · X clear · Y Reset To Default
--   LB/RB section · LT/RT tab · View search · Menu close · L3 Simple / Advanced
-- A page is registered with UI.AddPage(page): { section, tab, title, sub, Build(page, frame),
-- Show(page), rows = { ... }, hints = { { spot, label }, ... } }.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

UI.SECTIONS = { "Keybindings", "Rings", "Targeting", "Special actions", "Interface", "Edit Mode", "Camera and feel",
	"Profiles", "Help" }
UI.pages = {}
local state = { section = "Keybindings", tabs = {} }

-- A pad key the window gets, as a spot ("bottom", "lb", "up") or a trigger ("lt", "rt").
local KEY_SPOT = { PADLTRIGGER = "lt", PADRTRIGGER = "rt" }
for _, entry in ipairs(ns.SPOTS) do
	KEY_SPOT[entry.key] = entry.spot
end

function UI.KeySpot(key)
	return KEY_SPOT[key] or key
end

-- Bags and chat need the game's secure code for one press (bags' A uses an item, chat's Menu
-- runs a slash command), so out of a fight they take the pad the way Controller Forever and
-- ConsolePort do: every pad key is an override binding that clicks the window's secure button,
-- "CLICK <button>:<spot>" (the secure spot with "LeftButton"). PreClick hands the spot to the
-- window before the button acts, so the window can point the button first; only the
-- "LeftButton" press finds the button's "type1", every other spot finds no action. The window
-- itself doesn't catch the pad then. A fight closes the window (PLAYER_REGEN_DISABLED comes
-- before the lockdown, so its bindings come off in time), and it doesn't open in one: the pad
-- is the player's at once, as in Controller Forever.
local PAD_FORMS = { "", "SHIFT-", "CTRL-", "ALT-" }
function UI.PadKeys(frame, button, secureSpot, handler)
	button:SetScript("PreClick", function(_, mouse)
		handler(mouse == "LeftButton" and secureSpot or mouse)
	end)
	local function Set(on)
		if not InCombatLockdown() then
			ClearOverrideBindings(button)
			if on then
				for key, spot in pairs(KEY_SPOT) do
					for _, form in ipairs(PAD_FORMS) do
						SetOverrideBindingClick(button, true, form .. key, button:GetName(),
							spot == secureSpot and "LeftButton" or spot)
					end
				end
			end
		end
		frame:EnableGamePadButton(false)
	end
	frame:HookScript("OnShow", function() Set(true) end)
	frame:HookScript("OnHide", function() Set(false) end)
	ns.On("PLAYER_REGEN_DISABLED", function()
		if frame:IsShown() then
			frame:Hide()
		end
	end)
	-- (Padline's own button bindings are set again after a fight and on spec changes; the
	-- window's go on top again so they stay the newest.)
	ns.Listen("BINDS_APPLIED", function()
		if frame:IsShown() then
			Set(true)
		end
	end)
	frame:SetScript("OnGamePadButtonDown", function(self, key)
		if not InCombatLockdown() then -- (blocked in a fight)
			self:SetPropagateKeyboardInput(false)
		end
		handler(UI.KeySpot(key))
	end)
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
	window = CreateFrame("Frame", nil, UIParent)
	UI.window = window
	UI.Name(window, "window")
	window:SetSize(UI.WINDOW.width, UI.WINDOW.height)
	window:SetPoint("CENTER")
	window:SetFrameStrata("DIALOG")
	window:EnableMouse(true)
	window:EnableGamePadButton(true)
	UI.Background(window, C.window)
	window:Hide()
	UI.AddRoot(window)

	local top = CreateFrame("Frame", nil, window)
	UI.Name(top, "top")
	top:SetPoint("TOPLEFT")
	top:SetPoint("TOPRIGHT")
	top:SetHeight(S.top)
	UI.Line(top, "BOTTOM")
	local title = UI.Text(top, "GameFontNormalLarge", C.text)
	title:SetPoint("LEFT", S.pad, 0)
	title:SetText("Padline")
	window.profile = UI.Text(top, "GameFontHighlightSmall", C.muted)
	window.profile:SetPoint("RIGHT", -S.pad, 0)
	window.view = UI.Text(top, "GameFontHighlightSmall", C.text)
	window.view:SetPoint("RIGHT", window.profile, "LEFT", -24, 0)

	local rail = CreateFrame("Frame", nil, window)
	UI.Name(rail, "rail")
	rail:SetPoint("TOPLEFT", top, "BOTTOMLEFT")
	rail:SetPoint("TOPRIGHT", top, "BOTTOMRIGHT")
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
		local tab = CreateFrame("Button", nil, rail)
		UI.Name(tab, "rail.tab")
		tab.section = section
		tab.label = UI.Text(tab, "GameFontHighlight")
		tab.label:SetPoint("CENTER")
		tab.label:SetText(section)
		tab:SetHeight(S.rail)
		tab:SetWidth(math.floor(#section * 7 + 24))
		if previous then
			tab:SetPoint("LEFT", previous, "RIGHT", 1, 0)
		else
			tab:SetPoint("LEFT", 52, 0)
		end
		tab.bg = UI.Fill(tab:CreateTexture(nil, "BACKGROUND"), C.selected)
		tab.bg:SetAllPoints()
		tab.bg:Hide()
		tab.underline = UI.Fill(tab:CreateTexture(nil, "ARTWORK"), C.gold)
		tab.underline:SetPoint("BOTTOMLEFT")
		tab.underline:SetPoint("BOTTOMRIGHT")
		tab.underline:SetHeight(2)
		tab:SetScript("OnClick", function() UI.ShowSection(section) end)
		window.tabs[index] = tab
		previous = tab
	end

	local hints = CreateFrame("Frame", nil, window)
	UI.Name(hints, "hints")
	hints:SetPoint("BOTTOMLEFT")
	hints:SetPoint("BOTTOMRIGHT")
	hints:SetHeight(S.hints)
	UI.Line(hints, "TOP")
	window.hintTexts = {}
	window.hintBar = hints

	-- The pages of the section, under the rail: every tab by name, the one showing filled and
	-- gold, with the buttons that change it at the ends. (the author, 8 Dec, from the game: the hints
	-- said to press a button for tabs that were shown nowhere.) A page opened from another
	-- (the button editor) shows where B goes back to instead.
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

	local content = CreateFrame("Frame", nil, window)
	UI.Name(content, "content")
	content:SetPoint("TOPLEFT", strip, "BOTTOMLEFT")
	content:SetPoint("BOTTOMRIGHT", hints, "TOPRIGHT")
	window.content = content

	window:SetScript("OnGamePadButtonDown", function(self, key)
		if not InCombatLockdown() then -- (blocked in a fight)
			self:SetPropagateKeyboardInput(false) -- a pad press never goes on to the game
		end
		UI.Pad(KEY_SPOT[key] or key)
	end)
	window:SetScript("OnShow", function()
		UI.FitToScreen()
		ns.Log("ui", "open %s", state.section)
	end)
	window:SetScript("OnHide", function()
		if UI.Live then UI.Live.Stop() end
		ns.Log("ui", "close")
	end)
	-- Escape closes it, as other windows (or the search, when it shows); every other key goes on
-- to the game, apart from the letters the search takes.
	window:EnableKeyboard(true)
	window:SetScript("OnKeyDown", function(self, key)
		local escape = key == "ESCAPE"
		local typed = not escape and UI.Search and UI.Search.Key(key) -- (search takes letters)
		if not InCombatLockdown() then
			self:SetPropagateKeyboardInput(not escape and not typed)
		end
		if escape and UI.Search and UI.CurrentPage() == UI.Search.Page() then
			UI.Search.Close()
		elseif escape then
			self:Hide()
		end
	end)
end

-- The window keeps its size and shrinks as a whole to fit a small screen (the Deck at a large
-- UI scale), never past the screen's edge.
function UI.FitToScreen()
	local width, height = UIParent:GetWidth(), UIParent:GetHeight()
	local wanted = ns.db and ns.db.layout and ns.db.layout.window or 1 -- Window Size (Edit Mode page)
	window:ClearAllPoints()
	if window.docked then
		-- Docked: one column down a side of the screen, a third of its width at most (never
		-- under three quarters of its size, so it stays readable on a small screen).
		local scale = math.min(wanted, math.max(0.75, (width * 0.33) / UI.DOCK.width))
		window:SetScale(scale)
		window:SetSize(UI.DOCK.width, math.floor(height / scale))
		local corner = window.docked == "right" and "TOPRIGHT" or "TOPLEFT"
		window:SetPoint(corner, UIParent, corner)
		return
	end
	local scale = math.min(wanted, (width * 0.96) / UI.WINDOW.width, (height * 0.94) / UI.WINDOW.height)
	window:SetScale(scale)
	window:SetSize(UI.WINDOW.width, UI.WINDOW.height)
	window:SetPoint("CENTER")
end

-- How tall a docked page's rows may be: the window less its bars and About this setting.
function UI.DockRoom()
	return window:GetHeight() - S.top - S.rail - S.tabs - S.hints - UI.DOCK.about - 14
end

-- One hint: the button's own picture, as the game's prompts show it, then what it does.
-- (Tokens: UI.Text draws them, Core/Devices.lua. A paddle has no picture and shows its name.)
local HINT_KEYS = { lbrb = "{lb}{rb}", ltrt = "{lt}{rt}", ls = "{lstick}", rs = "{rstick}" }
UI.HINT_KEY_SIZE = 18
function UI.HintText(spot, label)
	return (HINT_KEYS[spot] or ("{" .. spot .. "}")) .. " " .. label
end

-- A hint bar: { { "bottom", "Choose" }, { "right", "Back" }, ... } in the pad's own names, right
-- to left from the bar's right edge. texts keeps the font strings between calls.
function UI.DrawHints(bar, texts, list)
	for _, text in ipairs(texts) do
		text:Hide()
	end
	local previous
	for index = #list, 1, -1 do
		local spot, label = list[index][1], list[index][2]
		local text = texts[index] or UI.Text(bar, "GameFontHighlightSmall", C.text)
		texts[index] = text
		text.keySize = UI.HINT_KEY_SIZE
		text:SetText(UI.HintText(spot, label))
		text:ClearAllPoints()
		if previous then
			text:SetPoint("RIGHT", previous, "LEFT", -22, 0)
		else
			text:SetPoint("RIGHT", -S.pad, 0)
		end
		text:Show()
		previous = text
	end
end

function UI.SetHints(list)
	UI.DrawHints(window.hintBar, window.hintTexts, list)
end

local current -- the page showing
function UI.CurrentPage()
	return current
end

local function PageTab(index)
	local tab = window.pageTabs[index]
	if not tab then
		tab = CreateFrame("Button", nil, window.strip)
		UI.Name(tab, "tabs.tab")
		tab:SetHeight(S.tabs - 6)
		tab.bg = UI.Fill(tab:CreateTexture(nil, "BACKGROUND"), C.box)
		tab.bg:SetAllPoints()
		tab.label = UI.Text(tab, "GameFontHighlight", C.text)
		tab.label:SetPoint("CENTER")
		tab.underline = UI.Fill(tab:CreateTexture(nil, "ARTWORK"), C.gold)
		tab.underline:SetPoint("BOTTOMLEFT")
		tab.underline:SetPoint("BOTTOMRIGHT")
		tab.underline:SetHeight(2)
		tab:SetScript("OnClick", function(self) UI.ShowPage(self.page) end)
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
		window.tabName:SetText(("%s  |cff9aa3ad%d of %d|r"):format(page.tab or page.section, at, #pages))
		window.tabPrev:SetShown(#pages > 1)
		window.tabNext:SetShown(#pages > 1)
		window.tabPrev:SetText("{lt}")
		window.tabNext:SetText("{rt}")
		window.tabNext:ClearAllPoints()
		window.tabNext:SetPoint("RIGHT", -14, 0)
		window.crumb:Hide()
		return
	end
	for index, each in ipairs(pages) do
		local tab = PageTab(index)
		local name = each.tab or each.section
		tab.page = each
		tab.label:SetText(name)
		tab:SetWidth(math.floor(#name * 7 + 32))
		tab:ClearAllPoints()
		if previous then
			tab:SetPoint("LEFT", previous, "RIGHT", 2, 0)
		else
			tab:SetPoint("LEFT", 52, 0)
		end
		local on = each == page
		UI.Fill(tab.bg, on and C.selected or C.box)
		local color = on and C.gold or C.text
		tab.label:SetTextColor(color[1], color[2], color[3], 1)
		tab.underline:SetShown(on)
		tab:Show()
		previous = tab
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
		window.tabNext:SetPoint("LEFT", previous, "RIGHT", 12, 0)
	end
	window.crumb:SetShown(page.hidden and true or false)
	if page.hidden then
		local back = page.back
		local where = back and (back.section .. (back.tab and back.tab ~= back.section and (" › " .. back.tab) or "")) or page.section
		window.crumb:SetText("{right} Back to " .. where)
	end
end

function UI.ShowPage(page)
	if current and current.frame then
		current.frame:Hide()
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
	if page.Show then
		page:Show()
	end
	for _, tab in ipairs(window.tabs) do
		local on = tab.section == page.section
		local color = on and C.gold or C.text
		tab.label:SetTextColor(color[1], color[2], color[3], 1)
		tab.underline:SetShown(on)
		tab.bg:SetShown(on)
		tab:SetShown(not window.docked)
	end
	window.sectionName:SetShown(window.docked and true or false)
	window.sectionName:SetText(page.section)
	window.view:SetShown(not window.docked)
	window.profile:SetShown(not window.docked)
	DrawPageTabs(page)
	window.prevGlyph:SetText("{lb}")
	window.nextGlyph:SetText("{rb}")
	window.view:SetText(ns.db.advanced and "Advanced" or "Simple")
	window.profile:SetText("Profile: " .. (UnitName and UnitName("player") or "?"))
	UI.SetHints(page.hints or (window.docked and UI.DOCKED_HINTS) or (page.live and UI.LIVE_HINTS) or UI.STANDARD_HINTS)
	if UI.Select then
		UI.Select(page, page.selected or 1)
	end
	if page.docking and UI.Live then
		UI.Live.Start(page)
	end
	ns.Log("ui", "page %s%s", page.section, page.tab and (" › " .. page.tab) or "")
end

UI.DOCKED_HINTS = { { "dpad", "Change" }, { "right", "Back" }, { "top", "Reset To Default" } }
UI.STANDARD_HINTS = { { "dpad", "Change" }, { "right", "Back" }, { "top", "Reset To Default" },
	{ "lbrb", "Section" }, { "view", "Search" } }
UI.LIVE_HINTS = { { "dpad", "Change" }, { "right", "Back" }, { "top", "Reset To Default" },
	{ "r3", "Live Preview" }, { "lbrb", "Section" }, { "view", "Search" } }

-- A live page's live view (the author, 8 Dec: "Keep the current layout, but instead of the interface
-- changing when you goto the section, there needs to be a button to start editing and it shows
-- the current live preview"): the same page built again as one column down a side of the
-- screen, the real thing marked. R3 on the page opens it; Back, LB / RB or LT / RT leave it
-- for the normal pages. Made once per page, the first time.
local function LiveView(page)
	if not page.liveView then
		local view = setmetatable({ docking = true, normal = page, back = page, frame = false, rows = false,
			items = false, preview = false, previewParts = false, advancedGroups = false, liveHint = false,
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

-- The pad, in the window: the shell's own buttons first, then the page's rows.
function UI.Pad(spot)
	ns.Log("input", "window %s", spot)
	local page = current
	if page and page.OnPad and page:OnPad(spot) then
		return
	end
	if spot == "view" and UI.Search then
		UI.Search.Open()
	elseif spot == "lb" or spot == "rb" then
		local sections = {}
		for _, section in ipairs(UI.SECTIONS) do
			if #PagesOf(section) > 0 then
				table.insert(sections, section)
			end
		end
		UI.ShowSection(Step(sections, state.section, spot == "lb" and -1 or 1))
	elseif spot == "lt" or spot == "rt" then
		local pages = PagesOf(state.section)
		if #pages > 1 then
			UI.ShowPage(Step(pages, page.normal or page, spot == "lt" and -1 or 1))
		end
	elseif spot == "r3" and page and page.live and not page.docking then
		UI.ShowPage(LiveView(page))
	elseif spot == "right" and page and page.back then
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
-- The first time Padline opens it shows the setup guide (UI/Setup.lua), every step skippable.
ns.defaults.welcomed = false
-- And by itself on the first login with Padline (the author 8 Dec: he expected it there), a few
-- seconds in, once the game has settled; after a fight if one is on. Only ever once.
UI.WELCOME_DELAY = 4
local function Welcome()
	if ns.db.welcomed or (UI.window and UI.window:IsShown()) or not ns.Active() then
		return
	end
	if InCombatLockdown() then
		ns.On("PLAYER_REGEN_ENABLED", Welcome)
		return
	end
	UI.Toggle()
end
ns.On("PLAYER_ENTERING_WORLD", function(_, isLogin, isReload)
	if (isLogin or isReload) and not ns.db.welcomed then
		C_Timer.After(UI.WELCOME_DELAY, Welcome)
	end
end)
-- (Logged in with the game's Gamepad mode off: the guide waits for it to be turned on.)
ns.Listen("ACTIVE_CHANGED", function(_, on)
	if on and ns.db and not ns.db.welcomed then
		C_Timer.After(UI.WELCOME_DELAY, Welcome)
	end
end)

function UI.Toggle()
	if ns.Asleep() then
		return
	end
	if not window then
		Make()
	end
	if not ns.db.welcomed and not window:IsShown() then
		ns.db.welcomed = true
		if UI.Setup then
			UI.Setup.Open()
		else
			UI.Open("Camera and feel", "Your Controller")
		end
		return
	end
	if window:IsShown() then
		window:Hide()
	else
		window:Show()
		UI.ShowSection(state.section)
	end
end

function UI.Open(section, tab)
	if ns.Asleep() then
		return
	end
	if not window then
		Make()
	end
	window:Show()
	if tab then
		state.tabs[section] = tab
	end
	UI.ShowSection(section)
end

-- Hold L3 + R3 for one second to open or close Padline from anywhere, in a fight too (the
-- window isn't secure). Read from the pad's state ten times a second; it fires once per hold.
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
	local both = ns.db and ns.db.holdToOpen and ns.Active() and buttons and buttons[StickButton("PADLSTICK", 9)]
		and buttons[StickButton("PADRSTICK", 10)]
	if not both then
		since, fired = nil, false
		return
	end
	since = since or GetTime()
	if GetTime() - since >= HOLD_TIME and not fired then
		fired = true
		ns.Log("input", "L3 + R3 held: open Padline")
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
local SHOULDER_KEY = { lb = { "PADLSHOULDER", 5 }, rb = { "PADRSHOULDER", 6 } }
function UI.HeldLayer()
	local lt, rt = PadHeld("PADLTRIGGER", 7), PadHeld("PADRTRIGGER", 8)
	if lt or rt then
		return lt and rt and "LTRT" or lt and "LT" or "RT"
	end
	local lb, rb = PadHeld("PADLSHOULDER", 5), PadHeld("PADRSHOULDER", 6)
	return lb and rb and "LBRB" or lb and "LB" or rb and "RB" or ""
end

local shoulderWait -- { spot = "lb", decide = fn }: a shoulder is down and nothing is decided yet
function UI.BindCancel()
	shoulderWait = nil
end
-- A press while a screen waits for a button. decide(layer, spot) is called once the button is
-- known: now, or when a lone shoulder is let go. Returns true if it was called now.
function UI.BindPress(spot, decide)
	if not ns.SPOT[spot] then
		return false -- (the triggers only pick the layer)
	end
	local layer = UI.HeldLayer()
	if spot == "lb" or spot == "rb" then
		if layer == "LB" or layer == "RB" or layer == "LBRB" then
			-- (Down by itself, or the second shoulder: a shoulder has no place on a shoulder layer.)
			if not shoulderWait then
				shoulderWait = { spot = spot, decide = decide }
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
		wait.decide("", wait.spot)
	end
end
-- What a waiting screen says about layers.
UI.BIND_HOW = "Hold {lt}, {rt}, {lb} or {rb} first for that layer."

ns.AfterLoad(function()
	C_Timer.NewTicker(0.1, function()
		UI.CheckHold()
		UI.BindPoll()
	end)
end)

-- The game's Gamepad mode goes off: everything Padline has open closes. (The bar and the cast
-- bar look after themselves; a part that can't be hidden in a fight is never open in one.)
ns.Listen("ACTIVE_CHANGED", function(_, on)
	if on then
		return
	end
	for _, root in ipairs(UI.roots) do
		local frame = root.frame
		local own = (UI.Bar and frame == UI.Bar.root) or (UI.CastBar and UI.CastBar.Frame and frame == UI.CastBar.Frame())
		if not own and frame:IsShown() and not (InCombatLockdown() and frame.IsProtected and frame:IsProtected()) then
			frame:Hide()
		end
	end
end)
