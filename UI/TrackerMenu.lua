-- Sort Quests on the tracker (the author, 16 Dec: "All look good", Improved Forever's quest tracker's
-- sort menu on {rstick}, MIT, read for facts; board QuestSort): while View Objectives has the pad,
-- {rstick} opens FamiliarPad's own list beside the tracker with the order's settings, the same ones
-- as Interface › Combat Tools › Objectives.
--
-- Taking {rstick}: the spellbook's way (UI/GameBind.lua): while the game's tracker has the pad, out of a
-- fight, {rstick} is bound to FamiliarPad's key button, newest of all, again after every change of the
-- game's controls stack; given back when the tracker lets go. The rest of the tracker's keys stay the
-- game's. (Improved Forever watches the key held instead and leaves the game's {rstick} running; here
-- a key is never read while the game has it.)
--
-- Promises:
--  1. {rstick} on the tracker opens it beside the tracker, out of a fight; its hint "{rstick} Sort" is on
--     the tracker's Quests heading while it can be opened.
--  2. Rows: This Zone First, Focused Quest First (tick boxes), Sort Quests (one of six), Completed Quests
--     (one of three), Objective Done Sound (tick box). {bottom} sets one at once, saved as the settings
--     page's; the D-pad moves and wraps; {right} closes it; a fight closes it.
--  3. The tracker is reordered once it lets go of the pad (Core/ZoneQuests.lua never moves the rows under
--     the game's pointer); the list's last line says so.
--  4. The look is FamiliarPad's (the Minimap Settings menu's): the game's metal frame and gold glow, the
--     title in the band, UI.ListRow rows, the game's tick box and dropdown dot, the prompt line under.

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local Menu = {}
-- Its part and screen (Core/Lifecycle.lua): refused while off and in a fight, closed as a fight starts;
-- every pad key the list's while it shows (screen.Keys).
local part = ns.Part("TrackerMenu")
local screen
UI.TrackerMenu = Menu

local WIDTH, ROW_H, HEAD_H, PAD, HINTS_H, NOTE_H = 260, UI.SIZES.smallRow, 20, 10, 26, 18
local BOX, TICK, DOT = "common-dropdown-ticksquare", "common-dropdown-icon-checkmark-yellow",
	"common-dropdown-icon-radialtick-yellow"
local MAX_ROWS = 16

local frame, keys, hint
local state -- { rows, at } while open

local function Word(name, fallback)
	local value = rawget(_G, name)
	return type(value) == "string" and value ~= "" and value or fallback
end

-- The rows, in their order (promise 2).
local function Rows()
	local Z = ns.ZoneQuests
	local rows = {
		{ kind = "toggle", text = "This Zone First", name = "zoneFirst",
			get = function() return ns.db.tracker.zoneFirst ~= false end, set = function(on) Z.Set("zoneFirst", on) end },
		{ kind = "toggle", text = "Focused Quest First", name = "focusFirst",
			get = function() return ns.db.tracker.focusFirst == true end, set = function(on) Z.Set("focusFirst", on) end },
		{ kind = "head", text = "Sort Quests" },
	}
	for _, choice in ipairs(Z.SORTS) do
		table.insert(rows, { kind = "pick", text = choice[2], name = "sort", value = choice[1] })
	end
	table.insert(rows, { kind = "head", text = "Completed Quests" })
	for _, choice in ipairs(Z.COMPLETED) do
		table.insert(rows, { kind = "pick", text = choice[2], name = "completed", value = choice[1] })
	end
	table.insert(rows, { kind = "toggle", text = "Objective Done Sound", name = "sound",
		get = function() return ns.db.tracker.sound == true end, set = function(on) ns.QuestSound.Set(on) end })
	return rows
end
Menu.Rows = Rows

local function On(row)
	if row.kind == "toggle" then
		return row.get()
	end
	return row.kind == "pick" and ns.db.tracker[row.name] == row.value
end

local function Draw()
	if not state then
		return
	end
	local y = UI.FRAME.top + 4
	for index, widget in ipairs(frame.rows) do
		local row = state.rows[index]
		widget:SetShown(row ~= nil)
		if row then
			local head = row.kind == "head"
			local height = head and HEAD_H or ROW_H
			widget:SetHeight(height)
			widget:ClearAllPoints()
			widget:SetPoint("TOPLEFT", PAD, -y)
			widget:SetPoint("RIGHT", -PAD, 0)
			y = y + height
			widget.text:SetText(row.text)
			local color = head and C.title or C.text
			widget.text:SetTextColor(color[1], color[2], color[3])
			widget.text:ClearAllPoints()
			widget.text:SetPoint("LEFT", head and 8 or 32, 0)
			widget.text:SetPoint("RIGHT", -8, 0)
			widget.box:SetShown(row.kind == "toggle")
			widget.tick:SetShown(row.kind == "toggle" and On(row) and true or false)
			widget.dot:SetShown(row.kind == "pick" and On(row) and true or false)
			UI.ListRowOn(widget, index == state.at)
		end
	end
	frame.note:ClearAllPoints()
	frame.note:SetPoint("TOPLEFT", PAD + 8, -(y + 4))
	frame.note:SetPoint("RIGHT", -PAD, 0)
	frame.base = y + 4 + NOTE_H + 4 + HINTS_H + UI.FRAME.bottom
	frame:SetHeight(frame.base)
	UI.Fit(frame, "trackermenu", WIDTH, frame.base) -- (UI/Fit.lua: the one sizing rule)
	UI.PieceHints(frame.hintBar, frame.hintTexts,
		{ { "bottom", Word("SELECT", "Select") }, { "right", Word("BACK", "Back") } })
end

-- Beside the tracker, on its left, at its top (read only).
local function Place()
	frame:ClearAllPoints()
	local tracker = ns.Game.Tracker()
	if tracker and tracker.GetLeft and tracker:GetLeft() then
		frame:SetPoint("TOPRIGHT", tracker, "TOPLEFT", -12, 0)
	else
		frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -320, -260)
	end
end

function Menu.IsOpen()
	return frame ~= nil and frame:IsShown() and state ~= nil
end

function Menu.Close(why)
	if not Menu.IsOpen() then
		return
	end
	state = nil
	frame:Hide()
	ns.Log("ui", "tracker menu: closed (%s)", why or "")
	Menu.Hint()
end

local function Run()
	local row = state and state.rows[state.at]
	if not row or row.kind == "head" then
		return
	end
	if row.kind == "toggle" then
		row.set(not row.get())
	else
		ns.ZoneQuests.Set(row.name, row.value)
	end
	UI.Sound("tab")
	Draw()
end

-- The next row that isn't a heading, up or down, wrapping.
local function Step(from, by)
	local count = #state.rows
	local at = from
	for _ = 1, count do
		at = (at - 1 + by) % count + 1
		if state.rows[at].kind ~= "head" then
			return at
		end
	end
	return from
end

local function Pad(spot)
	if not state then
		return
	end
	if spot == "up" or spot == "down" then
		state.at = Step(state.at, spot == "up" and -1 or 1)
		UI.Sound("move")
		Draw()
	elseif spot == "bottom" then
		Run()
	elseif spot == "right" then
		UI.Sound("close")
		Menu.Close("Back")
	end
end
Menu.Pad = Pad

local function Make()
	frame = CreateFrame("Frame", nil, ns.Layer)
	UI.Sized(frame)
	UI.Name(frame, "trackermenu")
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetSize(WIDTH, 200)
	frame:SetClampedToScreen(true)
	frame:Hide()
	UI.Background(frame, C.window)
	UI.GameFrame(frame)
	if UI.HasArt("gamepad-uiframemetal-focus") then
		frame.glow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
		frame.glow:SetAtlas("gamepad-uiframemetal-focus")
		frame.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		frame.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
	end
	local band = CreateFrame("Frame", nil, frame)
	band:SetAllPoints()
	band:SetFrameLevel(frame:GetFrameLevel() + 25)
	frame.title = UI.BandTitle(UI.Text(band, "GameFontNormal", C.title))
	frame.title:SetPoint("LEFT", frame, "TOPLEFT", PAD + 4, -UI.FRAME.top / 2)
	frame.title:SetText(ns.GameText("TRACKER_HEADER_QUESTS", "Quests"))
	local boxed, ticked, dotted = UI.HasArt(BOX), UI.HasArt(TICK), UI.HasArt(DOT)
	frame.rows = {}
	for index = 1, MAX_ROWS do
		local row = UI.ListRow(frame, "trackermenu.row", ROW_H)
		row.box = row:CreateTexture(nil, "ARTWORK")
		row.box:SetSize(16, 16)
		row.box:SetPoint("LEFT", 8, 0)
		row.tick = row:CreateTexture(nil, "OVERLAY")
		row.tick:SetSize(16, 16)
		row.tick:SetPoint("CENTER", row.box)
		row.dot = row:CreateTexture(nil, "OVERLAY")
		row.dot:SetSize(12, 12)
		row.dot:SetPoint("CENTER", row.box)
		if boxed then
			row.box:SetAtlas(BOX)
		else
			UI.Fill(row.box, C.edge)
		end
		if ticked then
			row.tick:SetAtlas(TICK)
		else
			UI.Fill(row.tick, C.title)
			row.tick:SetSize(8, 8)
		end
		if dotted then
			row.dot:SetAtlas(DOT)
		else
			UI.Fill(row.dot, C.title)
			UI.Round(row, row.dot)
		end
		row.text = UI.Text(row, "GameFontHighlight", C.text)
		row.text:SetJustifyH("LEFT")
		row.text:SetWordWrap(false)
		row.text.padlineMayCut = true
		UI.Mouse.Click(row, function()
			if state and state.rows[index] then
				state.at = index
				Run()
			end
		end)
		frame.rows[index] = row
	end
	frame.note = UI.Text(frame, "GameFontDisableSmall", C.muted)
	frame.note:SetJustifyH("LEFT")
	frame.note:SetText("Sorted as you leave the tracker.")
	local hints = CreateFrame("Frame", nil, frame)
	UI.Name(hints, "trackermenu.hints")
	hints:SetPoint("BOTTOMLEFT", 6, UI.FRAME.bottom)
	hints:SetPoint("BOTTOMRIGHT", -6, UI.FRAME.bottom)
	hints:SetHeight(HINTS_H)
	hints:SetWidth(WIDTH - 12)
	hints.rowHeight, hints.leftPad = HINTS_H, 8
	hints.grow = function(extra)
		frame:SetHeight((frame.base or frame:GetHeight()) + extra)
	end
	frame.hintBar, frame.hintTexts = hints, {}
	-- The pad: every key is the list's while it is open (UI.PadKeys, as the Minimap Settings menu).
	keys = CreateFrame("Button", "FamiliarPadTrackerMenu", UIParent, "SecureActionButtonTemplate")
	keys:RegisterForClicks("AnyDown")
	keys:Hide()
	screen.Keys(frame, keys, "bottom", Pad)
end

-- Opens it (promise 1). The owner refuses it in a fight or while off (screen.Open).
local function OpenNow()
	if not frame then
		Make()
	end
	state = { rows = Rows(), at = 1 }
	Place()
	frame:Show()
	Draw()
	UI.Sound("open")
	ns.Log("ui", "tracker menu: open")
	Menu.Hint()
	return true
end
screen = part.Screen({ name = "Sort Quests", Open = OpenNow, Close = function(why) Menu.Close(why) end,
	IsOpen = function() return Menu.IsOpen() end })
Menu.Open = screen.Open

-- Whether {rstick} is FamiliarPad's now (UI/GameBind.lua asks on every change of the game's stack).
function Menu.Wanted()
	if not (ns.db and part.on) or InCombatLockdown() or Menu.IsOpen() then
		return false
	end
	return ns.Game.TrackerHasPad()
end

-- The hint on the tracker's Quests heading, while {rstick} opens the list (a font string on the game's
-- heading, as FamiliarPad's heading words: never a pointer stop).
function Menu.Hint()
	local module = ns.Game.QuestTracker()
	local header = module and module.Header
	if not hint and header then
		hint = UI.Text(header, "GameFontNormalSmall", C.text)
		hint:SetPoint("RIGHT", header, "RIGHT", -30, 0)
		hint:SetText("{rstick} Sort")
	end
	if hint then
		hint:SetShown(Menu.Wanted())
	end
end
Menu.HintText = function() return hint end

-- The game's controls stack changed while open: the tracker let go of the pad (Back), and the list goes.
function Menu.StackChanged()
	if Menu.IsOpen() and not InCombatLockdown() and not ns.Game.TrackerHasPad() then
		Menu.Close("the tracker let go of the controller")
	end
	Menu.Hint()
end

function part.Enable()
	Menu.Hint()
end
function part.Disable()
	if hint then
		hint:Hide()
	end
end

-- (For the tests.)
function Menu.State() return state end
function Menu.Frame() return frame end
