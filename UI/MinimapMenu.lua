-- Minimap Settings by the minimap: the game's Start wheel entry, one to one, in FamiliarPad's look (the
-- author, 12 Dec 4:44 PM CT: "recreate that ... replicating that functionality one-to-one"; 4:45 PM: "make
-- sure the UI matches FamiliarPad").
--
-- The game's wheel entry (gamepadradial.lua 8131543, RADIAL_LABEL_TRACKING) runs
-- MinimapCluster.Tracking.Button:OpenMenu(): the minimap's tracking menu opens by the minimap, with
-- its footer Select, {rstick} Zoom, Back, and while it is open the right stick zooms the minimap a
-- step at a time, 0.15 s apart (blizzard_minimap mainline minimap.lua 5612558, MiniMapTrackingButton
-- GamepadHandleRStick / SetupGamepad / OnMenuOpened). An add-on can't open that menu cleanly: it has
-- no name and no click (only a real mouse press down opens it, dropdownbutton.lua 5911610), no key
-- command opens it (bindings_camelot.xml 6179899), and opening it from add-on code would put the
-- add-on's mark on the game's controls stack (docs/facts/escape.md). So this is FamiliarPad's own:
--
-- Promises:
--  1. /fpad minimap (the Main Menu's Minimap Settings slice) opens it by the game's minimap, out of a
--     fight, where the game's menu opens (its top right at the tracking button's bottom left).
--  2. Its rows are the game's menu: Uncheck All, then the tracking types it lists, in its order and
--     words (ns.MinimapTrackingList), each with its tick box and picture. {bottom} ticks or unticks
--     with the game's own call (C_Minimap.SetTracking); Uncheck All does as the game's.
--  3. The right stick pushed up zooms the minimap in a step, down out, one step each 0.15 s held, as
--     the game's; the camera doesn't turn meanwhile (ns.StickHold).
--  4. {right} closes it; a fight closes it; the D-pad moves and wraps. Nothing of the game's is
--     opened, hidden, moved or written: the minimap is only read and zoomed (Minimap:SetZoom).
--  5. The look is FamiliarPad's (the bag item menu's): the game's metal frame and gold glow, the
--     title in the band, UI.ListRow rows, the prompt line under them.
--
-- Seen in the author's game, 12 Dec 5:06 PM CT ("works great"). The check: Start, L1 to the Left page, Minimap Settings: the menu opens by the
-- minimap; Cross on Find Herbs ticks it and the minimap shows herbs; right stick up zooms in; Circle
-- closes it.

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local Menu = {}
-- Its part and screen (Core/Lifecycle.lua): refused while off and in a fight, closed as a fight starts,
-- FamiliarPad's window hidden as it opens; every pad key the menu's while it shows (screen.Keys).
local part = ns.Part("MinimapMenu")
local screen
UI.MinimapMenu = Menu

local WIDTH, ROW_H, PAD, HINTS_H, ICON, MAX_ROWS = 260, UI.SIZES.smallRow, 10, 26, 18, 18
local ZOOM_WAIT, STICK_OUT = 0.15, 0.5 -- (the game's wait between steps; how far the stick is pushed)
local BOX, TICK = "common-dropdown-ticksquare", "common-dropdown-icon-checkmark-yellow"

local frame, keys
local state -- { rows, at, predicted } while open

local function Word(name, fallback)
	local value = rawget(_G, name)
	return type(value) == "string" and value ~= "" and value or fallback
end

-- The rows: the game's Uncheck All (shown unless its "show all" CVar is on), then its tracking list.
-- (Some tracking turns on only once its spell is cast: as the game's own menu, the row shows what
-- was asked for until the game says otherwise.)
local function Rows()
	local rows = {}
	if not (GetCVarBool and GetCVarBool("minimapTrackingShowAll")) then
		table.insert(rows, { kind = "uncheck", text = Word("UNCHECK_ALL", "Uncheck All") })
	end
	for _, info in ipairs(ns.MinimapTrackingList()) do
		table.insert(rows, { kind = "type", text = info.name, index = info.index, active = info.active,
			texture = info.texture, atlas = ns.MINIMAP_TRACKING_ATLAS[info.spellID], spell = info.type == "spell" })
	end
	-- (Point at Minimap, the test the author picked 12 Dec: UI/MinimapPoint.lua.)
	table.insert(rows, { kind = "point", text = "Point at Minimap", atlas = UI.MinimapPoint.CROSS })
	-- (Add-on Buttons, UI/AddonButtons.lua: the box of other add-ons' minimap buttons, while it is On.)
	if UI.AddonButtons.IsOn() then
		table.insert(rows, { kind = "addons", text = "Add-on Buttons", atlas = "ui-hud-minimap-addon-indicator" })
	end
	return rows
end

local function Active(row)
	local predicted = state.predicted[row.index]
	if predicted ~= nil then
		return predicted
	end
	return row.active
end

local function Draw()
	if not state then
		return
	end
	for index, widget in ipairs(frame.rows) do
		local row = state.rows[index]
		widget:SetShown(row ~= nil)
		if row then
			widget.text:SetText(row.text)
			local typed = row.kind == "type"
			widget.box:SetShown(typed)
			widget.tick:SetShown(typed and Active(row) and true or false)
			widget.pic:SetShown((typed or row.kind == "point" or row.kind == "addons") and (row.atlas or row.texture) ~= nil)
			if row.atlas and UI.HasArt(row.atlas) then
				widget.pic:SetAtlas(row.atlas)
				widget.pic:SetTexCoord(0, 1, 0, 1)
			elseif row.texture then
				widget.pic:SetTexture(row.texture)
				local cut = row.spell and 0.0625 or 0
				widget.pic:SetTexCoord(cut, row.spell and 0.9 or 1, cut, row.spell and 0.9 or 1)
			end
			UI.ListRowOn(widget, index == state.at)
		end
	end
	frame.base = UI.FRAME.top + 4 + #state.rows * ROW_H + 4 + HINTS_H + UI.FRAME.bottom
	frame:SetHeight(frame.base)
	UI.Fit(frame, "minimapmenu", WIDTH, frame.base) -- (UI/Fit.lua: the one sizing rule)
	if UI.MinimapPoint.IsOn() then
		UI.PieceHints(frame.hintBar, frame.hintTexts,
			{ { "dpad", "Move" }, { "rstick", "Move" }, { "bottom", "Point" }, { "right", Word("BACK", "Back") } })
	else
		UI.PieceHints(frame.hintBar, frame.hintTexts,
			{ { "bottom", Word("SELECT", "Select") }, { "rs", Word("FRAME_ACTION_ZOOM", "Zoom") }, { "right", Word("BACK", "Back") } })
	end
end

-- Where the game's menu opens: its top right at the tracking button's bottom left (read only).
local function Place()
	frame:ClearAllPoints()
	local cluster = rawget(_G, "MinimapCluster")
	local tracking = type(cluster) == "table" and cluster.Tracking
	local anchor = type(tracking) == "table" and (tracking.Button or tracking) or nil
	local map = rawget(_G, "Minimap")
	if anchor and anchor.IsVisible and anchor:IsVisible() and anchor.GetLeft and anchor:GetLeft() then
		frame:SetPoint("TOPRIGHT", anchor, "BOTTOMLEFT", 0, 0)
	elseif map and map.GetLeft and map:GetLeft() then
		frame:SetPoint("TOPRIGHT", map, "TOPLEFT", -8, 0)
	else
		frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -220, -40)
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
	UI.MinimapPoint.Stop(why)
	frame:Hide()
	ns.Log("ui", "minimap menu: closed (%s)", why or "")
end

-- The minimap a step in (up) or out, as the game's own + and - (MinimapZoomIn/OutButtonMixin).
function Menu.Zoom(up)
	local map = rawget(_G, "Minimap")
	if not (map and map.GetZoom and map.SetZoom) then
		return false
	end
	local most = (map.GetZoomLevels and map:GetZoomLevels() or 6) - 1
	local zoom = map:GetZoom() or 0
	local to = math.max(0, math.min(most, zoom + (up and 1 or -1)))
	if to == zoom then
		return false
	end
	map:SetZoom(to)
	if PlaySound and SOUNDKIT then
		PlaySound(up and SOUNDKIT.IG_MINIMAP_ZOOM_IN or SOUNDKIT.IG_MINIMAP_ZOOM_OUT)
	end
	ns.Log("ui", "minimap zoom = %d", to)
	return true
end

local function Run()
	local row = state and state.rows[state.at]
	if not row then
		return
	end
	if row.kind == "addons" then
		UI.AddonButtons.Open() -- (it closes this menu: one thing has the pad)
		return
	elseif row.kind == "point" then
		UI.MinimapPoint.Start()
		UI.Sound("open")
		Draw()
		return
	elseif row.kind == "uncheck" then
		-- (The game's: everything off, then the always-on and the conditional ones back on.)
		local constants = rawget(_G, "MinimapConstants")
		if C_Minimap.ClearAllTracking then
			C_Minimap.ClearAllTracking()
		end
		for index = 1, C_Minimap.GetNumTrackingTypes() do
			local filter = C_Minimap.GetTrackingFilter and C_Minimap.GetTrackingFilter(index)
			local id = type(filter) == "table" and filter.filterID
			if id and type(constants) == "table" and ((constants.ALWAYS_ON_FILTERS or {})[id] or (constants.CONDITIONAL_FILTERS or {})[id]) then
				C_Minimap.SetTracking(index, true)
			elseif not C_Minimap.ClearAllTracking then
				C_Minimap.SetTracking(index, false)
			end
		end
		wipe(state.predicted)
		for _, other in ipairs(state.rows) do
			if other.kind == "type" then
				state.predicted[other.index] = false
			end
		end
		ns.Log("ui", "minimap tracking: Uncheck All")
	else
		local on = not Active(row)
		state.predicted[row.index] = on
		C_Minimap.SetTracking(row.index, on)
		ns.Log("ui", "minimap tracking: %s %s", tostring(row.text), on and "on" or "off")
	end
	UI.Sound("tab")
	Draw()
end

local function Pad(spot)
	if not state then
		return
	end
	if UI.MinimapPoint.Pad(spot) then
		if not UI.MinimapPoint.IsOn() then
			UI.Sound("close")
			if state.pointOnly then
				Menu.Close("Back") -- (started from the bound action: Circle ends it all)
				return
			end
		end
		Draw()
		return
	end
	if spot == "up" or spot == "down" then
		state.at = (state.at - 1 + (spot == "up" and -1 or 1)) % #state.rows + 1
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

-- The right stick, read from the pad ten times a second and more (the game's: a step, then 0.15 s).
local wait = 0
local function Stick(_, elapsed)
	wait = math.max(0, wait - (elapsed or 0))
	if UI.MinimapPoint.IsOn() then
		return -- (pointing: the right stick moves the pointer, UI/MinimapPoint.lua)
	end
	local pad = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	local stick = pad and pad.sticks and pad.sticks[ns.RingStick("Right")]
	local y = stick and stick.y or 0
	if wait > 0 or math.abs(y) < STICK_OUT then
		return
	end
	Menu.Zoom(y > 0)
	wait = ZOOM_WAIT
end
Menu.Stick = Stick

local function Make()
	frame = CreateFrame("Frame", nil, ns.Layer)
	UI.Sized(frame)
	UI.Name(frame, "minimapmenu")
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
	frame.title:SetText(ns.GameText("RADIAL_LABEL_TRACKING", "Minimap Settings"))
	local boxed, ticked = UI.HasArt(BOX), UI.HasArt(TICK)
	frame.rows = {}
	for index = 1, MAX_ROWS do
		local row = UI.ListRow(frame, "minimapmenu.row", ROW_H)
		row:SetPoint("TOPLEFT", PAD, -(UI.FRAME.top + 4 + (index - 1) * ROW_H))
		row:SetPoint("RIGHT", -PAD, 0)
		row.box = row:CreateTexture(nil, "ARTWORK")
		row.box:SetSize(16, 16)
		row.box:SetPoint("LEFT", 8, 0)
		row.tick = row:CreateTexture(nil, "OVERLAY")
		row.tick:SetSize(16, 16)
		row.tick:SetPoint("CENTER", row.box)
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
		row.pic = row:CreateTexture(nil, "ARTWORK")
		row.pic:SetSize(ICON, ICON)
		row.pic:SetPoint("RIGHT", -8, 0)
		row.text = UI.Text(row, "GameFontHighlight", C.text)
		row.text:SetPoint("LEFT", 32, 0)
		row.text:SetPoint("RIGHT", row.pic, "LEFT", -6, 0)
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
	local hints = CreateFrame("Frame", nil, frame)
	UI.Name(hints, "minimapmenu.hints")
	hints:SetPoint("BOTTOMLEFT", 6, UI.FRAME.bottom)
	hints:SetPoint("BOTTOMRIGHT", -6, UI.FRAME.bottom)
	hints:SetHeight(HINTS_H)
	hints:SetWidth(WIDTH - 12)
	hints.rowHeight, hints.leftPad = HINTS_H, 8
	hints.grow = function(extra)
		frame:SetHeight((frame.base or frame:GetHeight()) + extra)
	end
	frame.hintBar, frame.hintTexts = hints, {}
	-- The pad: every key is the menu's while it is open (UI.PadKeys, as the bag item menu); the right
	-- stick is read, the camera's share of it held.
	keys = CreateFrame("Button", "FamiliarPadMinimapMenu", UIParent, "SecureActionButtonTemplate")
	keys:RegisterForClicks("AnyDown")
	keys:Hide()
	screen.Keys(frame, keys, "bottom", Pad)
	frame:HookScript("OnShow", function()
		wait = 0
		ns.StickHold("minimapmenu", { Camera = true })
	end)
	frame:HookScript("OnHide", function()
		state = nil
		UI.MinimapPoint.Stop("closed")
		ns.StickHold("minimapmenu", nil)
	end)
	frame:SetScript("OnUpdate", Stick)
end

-- Opens it (promise 1). The owner refuses it in a fight or while off (screen.Open).
local function OpenNow()
	if not frame then
		Make()
	end
	state = { rows = Rows(), at = 1, predicted = {} }
	if #state.rows > MAX_ROWS then
		for index = #state.rows, MAX_ROWS + 1, -1 do
			table.remove(state.rows, index)
		end
	end
	Place()
	frame:Show()
	Draw()
	UI.Sound("open")
	ns.Log("ui", "minimap menu: open (%d rows)", #state.rows)
	return true
end
screen = part.Screen({ name = "Minimap Settings", Open = OpenNow, Close = function(why) Menu.Close(why) end,
	IsOpen = function() return Menu.IsOpen() end, overWindow = "hide" })
Menu.Open = screen.Open

-- The bound special action Point at Minimap (the author, 12 Dec 5:26 PM CT): the menu opens already
-- pointing, from its last row, and Circle closes it all.
function Menu.Point()
	if not Menu.IsOpen() and not Menu.Open() then
		return false
	end
	for index, row in ipairs(state.rows) do
		if row.kind == "point" then
			state.at = index
		end
	end
	state.pointOnly = not UI.MinimapPoint.IsOn()
	Run()
	return true
end

-- The game's list changed while open (a tracking spell learned, the game settled a spell's state).
part.On("MINIMAP_UPDATE_TRACKING", function()
	if not Menu.IsOpen() then
		return
	end
	local at = state.at
	state.rows = Rows()
	for _, row in ipairs(state.rows) do
		if row.kind == "type" and state.predicted[row.index] == row.active then
			state.predicted[row.index] = nil -- (the game caught up)
		end
	end
	state.at = math.min(at, #state.rows)
	Draw()
end)

-- (For the tests.)
function Menu.State() return state end
function Menu.Frame() return frame end
