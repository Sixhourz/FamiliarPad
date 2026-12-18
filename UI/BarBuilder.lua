-- Customize Bar (the Bar Builder's lane C; design doc "Depth 2: customize" and "Depth 3: inside a group",
-- boards BarBuilder2Customize and BarBuilder3ButtonsArt): the bar layout in use changed on the real screen.
-- It is the room inside the bar in Edit Mode (UI/EditMode.lua, EditMode.Inside): RB on the bar or its Settings'
-- Customize Bar row goes in, and Interface › Bar's row opens Edit Mode and goes in. Picking, moving, nudging,
-- sizing, snapping, the grid, the boxes and the head are Edit Mode's; this file brings the bar's pieces and
-- their Settings. The screen's other pieces stay on it and can be picked up, moved and set as in Edit Mode
-- (theirs wait for Edit Mode's Save and Exit); B goes back out to Edit Mode.
--
--   Pieces:    D-pad the piece that way · A Pick Up (left stick moves, D-pad nudges, LT / RT size, A Put Down,
--              B Put Back) · Square Settings · Triangle Add Piece (Group: a starter or a copy, Art: by kind,
--              Menu Buttons, Bag Buttons, Held Buttons Plaque) · RB Preview Held · View All Pieces · L3 Undo
--              Remove (after a Remove) · B Back to Edit Mode (keeps every change; with no group of buttons,
--              asked first). On one of the screen's pieces: A Pick Up, Square its Settings, as in Edit Mode
--   Empty:     a bar layout with no piece has one box, "Empty Bar Layout"; Add Piece opens by itself
--   Buttons:   (Edit Buttons in a group's Settings) every button of the group is a piece: D-pad, A, Square
--              as above · Triangle Add Button · View Tidy · B Back to Pieces
--   Settings:  D-pad up / down a row, left / right change it · LB / RB by more · A opens a row with ›
--              · B or Square back
-- The mouse does each step too (R10): a click picks a piece, a drag moves it, the wheel sizes it, a right
-- click opens its Settings; a click on a row changes or opens it; a click on a prompt presses its button.
-- The keyboard only types a group's name.
--
-- Changes are kept as they are made. A ready-made bar layout is copied on the first change and never
-- altered ("Cross (Custom)"); while open, the bar draws the copy as a preview (ns.BarLayouts.Preview), and
-- leaving picks it (ns.BarLayouts.Pick, which applies the settings it holds). Undo, for ten minutes, is
-- Interface › Bar's row (Core/BarKeep.lua, lane B): told once a visit, before the first change. A change the
-- model refuses (a limit) is taken back with the rule in words. It won't open in a
-- fight, and a fight closes it keeping every change; Gamepad mode off closes it too (the owner).

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR
local M = ns.BarLayouts
local E = ns.BarEdit

local Builder = {}
UI.BarBuilder = Builder
local part = ns.Part("BarBuilder")

local PANEL_W = 400
local ROW = UI.SIZES.row
local BLOCK = 12 -- the room a block's divider takes
local THROTTLE = 1 / 15 -- saves a second at most while a piece is moved
local PICTURE = 38 -- Add Button's pictures, at the bar's own held size

local host = { name = "Customize Bar", mouse = true }
local DIRECTION_SPOTS = { up = true, down = true, dleft = true, dright = true }
local st -- while open: see OpenNow
local screen

local function Glyph(spot)
	return "{" .. spot .. "}"
end

-- (A copy made by this press is said first, before what the press did.)
local function Say(text)
	if st and st.note and text ~= st.note then
		text = st.note .. " " .. (text or "")
	end
	UI.EditMode.Say(text)
end

local function Round(value)
	return math.floor(value + 0.5)
end

---------------------------------------------------------------------------
-- Where the bar is: its middle on the screen, and screen units per bar unit.

local function Origin()
	local root = UI.Bar and UI.Bar.root
	if not root then
		return 0, 0, 1
	end
	local x, y = ns.MiddleOf(root)
	local k = (root:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
	return x, y, k
end

-- The set the bar shows now: Preview Held's, else nothing held.
local function Layer()
	return st and st.preview or ""
end

-- Whether a piece is on screen with the set shown now (Visible, as the bar decides it: UI/Bar.lua).
local function VisibleNow(piece)
	if not piece or piece.hidden then
		return false
	end
	local layer = Layer()
	if piece.kind == "art" then
		return piece.shown ~= "hidden" and (piece.shown ~= "held" or (piece.shows or "") == layer)
	elseif piece.kind ~= "group" then
		return true
	end
	local shown = piece.shown or "always"
	if shown == "hidden" then
		return false
	end
	local isHeld
	if piece.shows == "held" then
		local now = piece.follows and piece.follows[layer] and layer or ""
		isHeld = now ~= "" or layer == ""
	else
		isHeld = (piece.shows or "") == layer
	end
	return shown == "always" or (shown == "held" and isHeld) or (shown == "notheld" and not isHeld)
		or (shown == "nothing" and layer == "")
end
Builder.VisibleNow = VisibleNow

---------------------------------------------------------------------------
-- Saving each change.

local Refresh -- (below)

-- The first change of a visit: Undo is told (lane B's Core/BarKeep.lua), and a ready-made bar layout is
-- copied, so it is never altered.
local function Begin()
	if st.begun then
		return true
	end
	-- (A bar layout the Undo kept now made, New Bar Layout's or Duplicate's: that Undo stands, and takes the
	-- whole layout away; it is what the Undo row names.)
	if ns.BarKeep and ns.BarKeep.Before and not (ns.BarKeep.Covers and ns.BarKeep.Covers(st.name)) then
		ns.BarKeep.Before("Customize Bar", st.name)
	end
	if M.Ready(st.name) then
		local copy, why = M.Copy(st.name)
		if not copy then
			Say(why)
			return false
		end
		if ns.BarKeep and ns.BarKeep.Made then
			ns.BarKeep.Made(copy) -- (Undo takes back only what this visit made)
		end
		st.note = ("%s is ready-made, so a copy was made: %s. %s itself is never changed."):format(st.name, copy, st.name)
		Say(st.note)
		ns.Log("ui", "builder: copied %s as %s", st.name, copy)
		st.name = copy
	end
	st.begun = true
	return true
end

local function Commit()
	if not st or not st.dirty then
		return true
	end
	st.dirty = false
	-- (Checked before the first change copies anything: a refused change leaves no copy and the pick as it was.)
	local ok, why = M.Validate(st.layout)
	if ok and not Begin() then
		st.layout = E.Copy(st.good)
		return false
	end
	if ok then
		ok, why = M.Save(st.name, st.layout)
	end
	if not ok then
		-- (The model refused it: the change is taken back, and the rule said.)
		st.layout = E.Copy(st.good)
		Say(("Not changed: %s."):format(why))
		ns.Log("ui", "builder: refused, %s", why)
		return false
	end
	st.good = E.Copy(st.layout)
	st.savedAt = GetTime()
	-- (The bar draws the copy while the builder is open; leaving picks it.)
	local _, shown = M.Shown()
	if shown ~= M.Get(st.name) then
		M.Preview(nil)
		M.Preview(st.name)
	end
	return true
end

-- A change made: kept now (moving: at most THROTTLE apart, the last when the piece is put down).
local function Changed(moving)
	st.dirty = true
	if moving and GetTime() - (st.savedAt or 0) < THROTTLE then
		return true
	end
	local ok = Commit()
	if not moving then
		Refresh()
	end
	return ok
end

---------------------------------------------------------------------------
-- Pieces as Edit Mode pieces: a box each, moved and sized by Edit Mode's own code.

local EXTRA_BOX = { shoulders = { 280, 100 }, classActions = { 340, 90 } }

-- A group's box: round its buttons as they sit, and its middle from the group's (a Cross and Diamond group's
-- buttons reach further left than right: a box round the group's middle stood right of them).
local function GroupBox(group)
	local left, right, bottom, top
	for _, button in ipairs(M.Buttons(group)) do
		local half = 20 * (button.size or 1)
		left = math.min(left or math.huge, button.x - half)
		right = math.max(right or -math.huge, button.x + half)
		bottom = math.min(bottom or math.huge, button.y - half)
		top = math.max(top or -math.huge, button.y + half)
	end
	if not left then
		return 40, 40, 0, 0
	end
	return right - left, top - bottom, (left + right) / 2, (bottom + top) / 2
end
-- The middle of a piece's box from its own middle, in bar units (only a group's differs).
local function BoxOffset(data)
	if data.kind ~= "group" then
		return 0, 0
	end
	local _, _, cx, cy = GroupBox(data)
	return cx * (data.size or 1), cy * (data.size or 1)
end

local function Data(wrap)
	return st and (E.Find(st.layout, wrap.kind, wrap.pid))
end

local LIMITS = { group = { 0.5, 2 }, art = { 0.25, 3 }, extra = { 0.5, 2 } }

-- The pieces Customize Bar has. The Experience Bar's spot is drawn on the bar as part of the picture only:
-- where the experience bar sits is its own Edit Mode piece's, never the bar layout's (17 Dec).
local function Handled(piece)
	return not (piece.kind == "extra" and piece.id == "experience")
end
-- Groups of buttons on the bar layout, as many as could show.
local function Groups(layout)
	local count = 0
	for _, piece in ipairs(layout.pieces) do
		if piece.kind == "group" and not piece.hidden and piece.shown ~= "hidden" then
			count = count + 1
		end
	end
	return count
end
local function Empty(layout)
	for _, piece in ipairs(layout.pieces) do
		if Handled(piece) then
			return false
		end
	end
	return true
end
Builder.Empty = function() return st ~= nil and Empty(st.layout) end

local EMPTY_W, EMPTY_H = 360, 90
local function EmptyWrap()
	local wrap = st.wraps["bb.empty"]
	if not wrap then
		wrap = { id = "bb.empty", own = true, outline = true, tag = true, kind = "empty", name = "Empty Button Layout" }
		function wrap.Get()
			local x, y = Origin()
			return x, y
		end
		function wrap.Set() end
		function wrap.Size()
			local _, _, k = Origin()
			return EMPTY_W * k, EMPTY_H * k
		end
		st.wraps["bb.empty"] = wrap
	end
	return wrap
end

local function PieceWrap(piece)
	local key = "bb." .. piece.kind .. "." .. tostring(piece.id)
	local wrap = st.wraps[key]
	if not wrap then
		wrap = { id = key, own = true, outline = true, tag = true, kind = piece.kind, pid = piece.id }
		function wrap.Get()
			local data = Data(wrap) or {}
			local x, y, k = Origin()
			local cx, cy = BoxOffset(data)
			return x + ((data.x or 0) + cx) * k, y + ((data.y or 0) + cy) * k
		end
		function wrap.Set(_, x, y)
			local data = Data(wrap)
			if not data then
				return
			end
			local ox, oy, k = Origin()
			local cx, cy = BoxOffset(data)
			data.x, data.y = Round((x - ox) / k - cx), Round((y - oy) / k - cy)
			Changed(true)
		end
		function wrap.Size()
			local data = Data(wrap) or {}
			local _, _, k = Origin()
			local size = (data.size or 1) * k
			local w, h
			if wrap.kind == "group" then
				w, h = GroupBox(data)
			elseif wrap.kind == "art" then
				local art = M.ArtOf(data.art) or { w = 40, h = 40 }
				w, h = data.w or art.w, data.h or art.h
			else
				w, h = EXTRA_BOX[data.id] and EXTRA_BOX[data.id][1] or 120, EXTRA_BOX[data.id] and EXTRA_BOX[data.id][2] or 60
			end
			return w * size, h * size
		end
		local range = LIMITS[piece.kind]
		wrap.scale = { min = range[1], max = range[2], step = 0.05,
			get = function() return (Data(wrap) or {}).size or 1 end,
			set = function(value)
				local data = Data(wrap)
				if data then
					data.size = value
					Changed(true)
				end
			end }
		function wrap.faint()
			return not VisibleNow(Data(wrap))
		end
		st.wraps[key] = wrap
	end
	wrap.name = E.PieceName(piece)
	return wrap
end

-- The group Edit Buttons is inside of.
local function Group()
	return st and st.group and (E.Find(st.layout, "group", st.group))
end

local function Drawn(group, key)
	for _, button in ipairs(M.Buttons(group)) do
		if button.key == key then
			return button
		end
	end
	return nil
end

local function ButtonWrap(group, button)
	local key = "bb.button." .. group.id .. "." .. button.key
	local wrap = st.wraps[key]
	if not wrap then
		wrap = { id = key, own = true, outline = true, tag = true, kind = "button", pid = button.key, gid = group.id }
		local function Mine()
			local owner = st and (E.Find(st.layout, "group", wrap.gid))
			return owner, owner and Drawn(owner, wrap.pid)
		end
		wrap.Mine = Mine
		function wrap.Get()
			local owner, drawn = Mine()
			if not drawn then
				return 0, 0
			end
			local x, y, k = Origin()
			local size = (owner.size or 1) * k
			return x + (owner.x or 0) * k + drawn.x * size, y + (owner.y or 0) * k + drawn.y * size
		end
		function wrap.Set(_, x, y)
			local owner = Mine()
			if not owner then
				return
			end
			local ox, oy, k = Origin()
			local size = (owner.size or 1) * k
			local entry = E.EntryFor(owner, wrap.pid)
			entry.x = Round((x - ox - (owner.x or 0) * k) / size)
			entry.y = Round((y - oy - (owner.y or 0) * k) / size)
			Changed(true)
		end
		function wrap.Size()
			local owner, drawn = Mine()
			if not drawn then
				return 32, 32
			end
			local _, _, k = Origin()
			local across = 40 * (drawn.size or 1) * (owner.size or 1) * k
			return across, across
		end
		wrap.scale = { min = 0.5, max = 2, step = 0.05,
			get = function()
				local _, drawn = Mine()
				return drawn and drawn.size or 1
			end,
			set = function(value)
				local owner = Mine()
				if owner then
					E.EntryFor(owner, wrap.pid).size = value
					Changed(true)
				end
			end }
		function wrap.faint()
			local _, drawn = Mine()
			return drawn and drawn.hide or false
		end
		st.wraps[key] = wrap
	end
	wrap.name = Glyph(button.b) .. (button.shows and (" · " .. E.SetWords(button.shows)) or "")
	return wrap
end

-- The bar's own pieces (Edit Mode keeps their changes out of its Save and Exit).
function host.Owns(piece)
	return st ~= nil and type(piece) == "table" and piece.id ~= nil and st.wraps[piece.id] == piece
end

function host.Pieces()
	local list = {}
	if not st then
		return list
	end
	if st.depth == "buttons" then
		local group = Group()
		for _, button in ipairs(group and M.Buttons(group) or {}) do
			list[#list + 1] = ButtonWrap(group, button)
		end
	else
		for _, piece in ipairs(st.layout.pieces) do
			if Handled(piece) then
				list[#list + 1] = PieceWrap(piece)
			end
		end
		-- (An empty bar layout: one box where the bar goes, so the pointer has somewhere to be.)
		if #list == 0 then
			list[1] = EmptyWrap()
		end
		-- (The rest of the screen, still movable: the map, the experience bar, the frames. Not the bar's own box:
		-- its pieces are here instead.)
		for _, piece in ipairs(ns.PiecesInUse()) do
			if piece.id ~= "bar" then
				list[#list + 1] = piece
			end
		end
	end
	return list
end

-- The boxes again after a change: the pieces, their places, the head.
function Refresh()
	if not st then
		return
	end
	UI.EditMode.RefreshPieces()
	UI.EditMode.Reread()
	if st.panel then
		Builder.PaintPanel()
	end
end

local function Pointer()
	local es = UI.EditMode.State()
	return es and (es.held or es.at)
end

local function Focus(wrapId)
	UI.EditMode.Focus(wrapId)
end

---------------------------------------------------------------------------
-- The panel: a piece's Settings, or a short list (Follows, Add Piece, Add Art, Add Button, Arrangement, Tidy,
-- All Pieces). Edit Mode's Settings frame (EditMode.PanelFrame). Panels stack: B goes back one.

local panel

local function MakePanel()
	panel = UI.EditMode.PanelFrame("builder.panel", PANEL_W)
	panel.lines = {}
	panel.dividers = {}
end

local function Line(index)
	local line = panel.lines[index]
	if line then
		return line
	end
	line = UI.ListRow(panel, "builder.row", ROW)
	line.label = UI.Text(line, "GameFontHighlight", C.text)
	line.label:SetPoint("LEFT", 10, 0)
	line.label:SetJustifyH("LEFT")
	line.label:SetWordWrap(false)
	line.value = UI.Text(line, "GameFontHighlight", C.text)
	line.value:SetPoint("RIGHT", -10, 0)
	line.value:SetJustifyH("RIGHT")
	line.value:SetWordWrap(false)
	line.picture = UI.Glyph(line, PICTURE)
	line.picture:SetPoint("LEFT", 8, 0)
	line.picture:Hide()
	line.art = line:CreateTexture(nil, "ARTWORK")
	line.art:SetPoint("LEFT", 8, 0)
	line.art:Hide()
	UI.Mouse.Click(line, function()
		if not (st and st.panel) then
			return
		end
		st.panel.at = index
		local row = st.panel.rows[index]
		if row and row.go then
			Builder.PanelPad("bottom")
		elseif row and row.change then
			Builder.PanelPad("dright")
		end
	end, function()
		Builder.PanelPad("right")
	end)
	panel.lines[index] = line
	return line
end

local function Divider(index)
	local line = panel.dividers[index]
	if not line then
		line = UI.Divider(panel)
		panel.dividers[index] = line
	end
	return line
end

function Builder.PaintPanel()
	if not (st and st.panel) then
		if panel then
			panel:Hide()
		end
		return
	end
	if not panel then
		MakePanel()
	end
	local open = st.panel
	local rows = open.Rows()
	open.rows = rows
	open.at = math.max(1, math.min(open.at or 1, #rows))
	panel.title:SetText(open.title)
	for _, line in ipairs(panel.lines) do
		line:Hide()
	end
	for _, line in ipairs(panel.dividers) do
		line:Hide()
	end
	local pad, top = UI.EditMode.PANEL.pad, UI.EditMode.PANEL.top
	local y, blocks = top, 0
	local labelW = PANEL_W - 2 * pad - 16
	for index, row in ipairs(rows) do
		local height = row.picture and (PICTURE + 8) or ROW
		if row.gap and index > 1 then
			blocks = blocks + 1
			local divider = Divider(blocks)
			divider:ClearAllPoints()
			divider:SetPoint("TOPLEFT", panel, "TOPLEFT", pad, -(y + BLOCK / 2))
			divider:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -pad, -(y + BLOCK / 2))
			divider:Show()
			y = y + BLOCK
		end
		local line = Line(index)
		line:SetHeight(height)
		line:ClearAllPoints()
		line:SetPoint("TOPLEFT", panel, "TOPLEFT", pad - 4, -y)
		line:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -(pad - 4), -y)
		local left = 10
		line.picture:Hide()
		line.art:Hide()
		if row.picture then
			line.picture:Set(row.picture, nil, ns.DeviceType and ns.DeviceType() or nil)
			line.picture:Show()
			left = PICTURE + 16
		elseif row.atlas then
			line.art:SetAtlas(row.atlas)
			line.art:SetSize(row.aw or 30, row.ah or 28)
			line.art:ClearAllPoints()
			-- (In a cell of its own, so the names line up whatever each picture's shape.)
			if row.cell then
				line.art:SetPoint("CENTER", line, "LEFT", 8 + row.cell / 2, 0)
			else
				line.art:SetPoint("LEFT", 8, 0)
			end
			line.art:Show()
			left = (row.cell or row.aw or 30) + 16
		elseif row.cell then
			left = row.cell + 16
		end
		line.label:ClearAllPoints()
		line.label:SetPoint("LEFT", left, 0)
		line.label:SetText(row.label or "")
		local color = row.warn and C.red or C.text
		line.label:SetTextColor(color[1], color[2], color[3], 1)
		local value = row.get and row.get() or ""
		if row.change and not row.go then
			value = "‹ " .. value .. " ›"
		elseif row.go then
			value = (value ~= "" and (value .. " ") or "") .. "›"
		end
		line.value:SetText(value)
		local valueW = math.min(labelW * 0.6, math.ceil(line.value:GetStringWidth() or 0))
		line.value:SetWidth(valueW + 2)
		line.label:SetWidth(math.max(40, labelW - valueW - left))
		UI.ListRowOn(line, index == open.at)
		line:Show()
		y = y + height
	end
	panel.note:SetText(open.note or "")
	panel.note:ClearAllPoints()
	panel.note:SetPoint("TOPLEFT", pad, -(y + 12))
	local height = y + 12 + math.ceil(panel.note:GetStringHeight() or 0) + 16
	panel:SetHeight(height)
	-- (Beside the piece: on the side of the screen it isn't on.)
	local piece = Pointer()
	local x = piece and UI.EditMode.State().places[piece] and UI.EditMode.State().places[piece][1] or 0
	panel:ClearAllPoints()
	if x > 0 then
		panel:SetPoint("LEFT", UIParent, "LEFT", 40, 0)
	else
		panel:SetPoint("RIGHT", UIParent, "RIGHT", -40, 0)
	end
	UI.Fit(panel, "builder.panel", PANEL_W, height)
	panel:Show()
	UI.EditMode.Refresh()
end

local function OpenPanel(spec)
	spec.at = spec.at or 1
	table.insert(st.panels, spec)
	st.panel = spec
	Builder.PaintPanel()
end

local function ClosePanel(all)
	if not st then
		return
	end
	local closing = st.panel
	if closing and closing.Back then
		closing.Back()
	end
	if all then
		st.panels = {}
	else
		table.remove(st.panels)
	end
	st.panel = st.panels[#st.panels]
	if not st.panel and panel then
		panel:Hide()
	end
	Builder.PaintPanel()
	UI.EditMode.Refresh()
end

function Builder.PanelPad(spot)
	local open = st and st.panel
	if not open then
		return false
	end
	local rows = open.rows or {}
	local row = rows[open.at]
	if spot == "up" or spot == "down" then
		if #rows > 0 then
			open.at = (open.at - 1 + (spot == "down" and 1 or -1)) % #rows + 1
			if open.Moved then
				open.Moved(rows[open.at])
			end
		end
	elseif (spot == "dleft" or spot == "dright") and row and row.change then
		row.change(spot == "dright" and 1 or -1)
	elseif (spot == "lb" or spot == "rb") and row and row.change then
		row.change(spot == "rb" and 10 or -10)
	elseif spot == "bottom" and row then
		if row.go then
			row.go()
		elseif row.change then
			row.change(1)
		end
	elseif spot == "right" or spot == "left" or spot == "menu" then
		ClosePanel()
		return true
	end
	if st and st.panel then
		Builder.PaintPanel()
	end
	return true
end

---------------------------------------------------------------------------
-- Settings of each kind of piece.

local function OnOff(value)
	return value and "On" or "Off"
end
local function Percent(value)
	return ("%d%%"):format(Round((value or 1) * 100))
end

local OpenButtons, OpenFollows, OpenArrangement, AskName -- (below)

local function RemovePiece(data)
	local removed = E.Remove(st.layout, data)
	if not removed then
		return
	end
	st.dirty = true
	if not Commit() then
		Refresh()
		return
	end
	st.removed = removed
	ClosePanel(true)
	Refresh()
	local line = ("Removed %s. %s puts it back."):format(E.PieceName(data), Glyph("l3"))
	if data.kind == "group" and Groups(st.layout) == 0 then
		line = line .. (" No buttons are on this Button Layout now: %s Add Piece adds a group."):format(Glyph("top"))
	end
	Say(line)
	ns.Log("ui", "builder: removed %s %s", data.kind, tostring(data.id))
end

local function DuplicatePiece(data)
	local copy = E.Duplicate(st.layout, data)
	if not copy then
		return
	end
	if Changed() then
		ClosePanel(true)
		Focus("bb." .. copy.kind .. "." .. copy.id)
		Say(("Added %s, a copy."):format(E.PieceName(copy)))
	end
end

local function GroupRows(data)
	local rows = {}
	-- Whose actions it draws.
	table.insert(rows, { label = "Actions", get = function() return E.SetWords(data.shows) end, change = function(by)
		local was = data.shows
		data.shows = E.Step(E.ActionsList(), data.shows or "", by)
		if data.shows == "held" and was ~= "held" then
			data.follows = data.follows or { LT = true, RT = true, LTRT = true }
		elseif data.shows ~= "held" then
			data.follows = nil
		end
		Changed()
	end })
	if data.shows == "held" then
		table.insert(rows, { label = "Follows", get = function()
			local held = {}
			for _, set in ipairs(M.FOLLOWS) do
				if data.follows and data.follows[set] then
					held[#held + 1] = E.SetWords(set)
				end
			end
			return #held > 0 and table.concat(held, "  ") or "None"
		end, go = function() OpenFollows(data) end })
	end
	-- On screen.
	table.insert(rows, { label = "Visible", gap = true, get = function() return E.VISIBLE_WORDS[E.VisibleOf(data)] end,
		change = function(by)
			data.shown = E.Step(E.VisibleList(data), E.VisibleOf(data), by)
			Changed()
		end })
	table.insert(rows, { label = "Size", get = function() return Percent(data.size) end, change = function(by)
		data.size = E.StepSize(data.size, by, 0.5, 2)
		Changed()
	end })
	table.insert(rows, { label = "Show Held Buttons", get = function() return OnOff(data.heldPicture ~= false) end,
		change = function()
			data.heldPicture = data.heldPicture == false and nil or false
			Changed()
		end })
	-- Its buttons.
	table.insert(rows, { label = "Buttons", gap = true, get = function() return E.BUTTONS_WORDS[E.ButtonsPick(data)] end,
		change = function(by)
			local now = E.ButtonsPick(data)
			E.SetButtonsPick(data, now == "custom" and "both" or E.Step(E.BUTTONS_PICKS, now, by))
			Changed()
		end })
	-- (The shoulders and the sticks, on any group: added and taken away together, the others left in place.)
	table.insert(rows, { label = "More Buttons", get = function() return E.MORE_WORDS[E.MorePick(data)] end,
		change = function(by)
			E.SetMorePick(data, E.Step(E.MORE_PICKS, E.MorePick(data), by))
			Changed()
		end })
	table.insert(rows, { label = "Arrangement", get = function() return E.ArrangementWords(data.start) end,
		go = function() OpenArrangement(data) end })
	table.insert(rows, { label = "Edit Buttons", get = function() return ("%d Buttons"):format(#M.Buttons(data)) end,
		go = function() OpenButtons(data) end })
	-- The group itself.
	table.insert(rows, { label = "Name", gap = true, get = function() return data.name or "Add" end,
		go = function() AskName(data) end })
	table.insert(rows, { label = "Duplicate", get = function() return "" end, go = function() DuplicatePiece(data) end })
	table.insert(rows, { label = "Remove", warn = true, get = function() return "" end, go = function() RemovePiece(data) end })
	return rows
end

local function ArtKeys()
	local keys = {}
	for _, entry in ipairs(M.ART) do
		keys[#keys + 1] = entry.key
	end
	return keys
end

local function ArtRows(data)
	local rows = {}
	table.insert(rows, { label = "Art", get = function() return (M.ArtOf(data.art) or {}).name or tostring(data.art) end,
		change = function(by)
			data.art = E.Step(ArtKeys(), data.art, by)
			data.w, data.h = nil, nil
			data.flip = data.flip and M.CanFlip(data.art) or nil
			Changed()
		end })
	table.insert(rows, { label = "Size", get = function() return Percent(data.size) end, change = function(by)
		data.size = E.StepSize(data.size, by, 0.25, 3)
		Changed()
	end })
	if M.CanFlip(data.art) then
		table.insert(rows, { label = "Flip", get = function() return data.flip and "Left to Right" or "Off" end, change = function()
			data.flip = not data.flip or nil
			Changed()
		end })
	end
	table.insert(rows, { label = "Opacity", get = function() return Percent(data.alpha) end, change = function(by)
		local step = math.abs(by) >= 10 and 0.3 or 0.1
		data.alpha = E.Clamp(Round(((data.alpha or 1) + (by > 0 and step or -step)) * 10) / 10, 0.1, 1)
		Changed()
	end })
	table.insert(rows, { label = "Order", get = function() return E.ORDER_WORDS[data.order or "behind"] end, change = function()
		data.order = data.order == "front" and "behind" or "front"
		Changed()
	end })
	table.insert(rows, { label = "Visible", gap = true, get = function() return E.ART_VISIBLE_WORDS[data.shown or "always"] end,
		change = function(by)
			data.shown = E.Step(E.ART_VISIBLE, data.shown or "always", by)
			if data.shown == "held" and not data.shows then
				data.shows = "LT"
			end
			Changed()
		end })
	if data.shown == "held" then
		table.insert(rows, { label = "While Held", get = function() return E.SetWords(data.shows or "") end, change = function(by)
			data.shows = E.Step(M.SETS, data.shows or "", by)
			Changed()
		end })
	end
	table.insert(rows, { label = "Duplicate", gap = true, get = function() return "" end, go = function() DuplicatePiece(data) end })
	table.insert(rows, { label = "Remove", warn = true, get = function() return "" end, go = function() RemovePiece(data) end })
	return rows
end

local function ExtraRows(data)
	local rows = {
		{ label = "Size", get = function() return Percent(data.size) end, change = function(by)
			data.size = E.StepSize(data.size, by, 0.5, 2)
			Changed()
		end },
		{ label = "Visible", get = function() return OnOff(not data.hidden) end, change = function()
			data.hidden = not data.hidden or nil
			Changed()
		end },
	}
	-- (What Add Piece adds, it takes away: Menu Buttons, Bag Buttons, the plaque. The shoulders and the class
	-- actions, which the game supplies, stay.)
	if E.REMOVABLE[data.id] then
		table.insert(rows, { label = "Remove", gap = true, warn = true, get = function() return "" end, go = function() RemovePiece(data) end })
	end
	return rows
end

local function ButtonRows(wrap)
	local rows = {}
	local function Owner()
		return (E.Find(st.layout, "group", wrap.gid))
	end
	local function DrawnNow()
		local owner = Owner()
		return owner and Drawn(owner, wrap.pid)
	end
	table.insert(rows, { label = "Size", get = function() return Percent((DrawnNow() or {}).size) end, change = function(by)
		local owner = Owner()
		local entry = E.EntryFor(owner, wrap.pid)
		entry.size = E.StepSize(entry.size, by, 0.5, 2)
		Changed()
	end })
	table.insert(rows, { label = "Shape", get = function() return E.SHAPE_WORDS[(DrawnNow() or {}).shape or "forever"] end,
		change = function(by)
			local entry = E.EntryFor(Owner(), wrap.pid)
			local shape = E.Step(M.SHAPES, entry.shape or "forever", by)
			entry.shape = shape ~= "forever" and shape or nil
			Changed()
		end })
	local actions = { false }
	for _, set in ipairs(M.SETS) do
		actions[#actions + 1] = set
	end
	table.insert(rows, { label = "Actions", gap = true, get = function()
		local drawn = DrawnNow()
		return drawn and drawn.shows and E.SetWords(drawn.shows) or "As the Group"
	end, change = function(by)
		local drawn = DrawnNow()
		if not drawn then
			return
		end
		local now = drawn.shows or false
		local set = E.Step(actions, now, by)
		E.SetButtonShows(Owner(), wrap.pid, set or nil)
		-- (The button's key can change with its Actions: the pointer follows it.)
		if Changed() then
			local owner = Owner()
			for _, button in ipairs(M.Buttons(owner)) do
				if button.b == drawn.b and (button.shows or false) == set then
					st.panel.wrap = ButtonWrap(owner, button)
					wrap = st.panel.wrap
					Focus(wrap.id)
				end
			end
		end
	end })
	table.insert(rows, { label = "Visible", get = function() return OnOff(not (DrawnNow() or {}).hide) end, change = function()
		local entry = E.EntryFor(Owner(), wrap.pid)
		entry.hide = not entry.hide or nil
		Changed()
	end })
	table.insert(rows, { label = "Remove from Group", gap = true, warn = true, get = function() return "" end, go = function()
		local owner = Owner()
		local drawn = DrawnNow()
		E.RemoveButton(owner, wrap.pid)
		if Changed() then
			ClosePanel(true)
			Say(("Removed %s from the group."):format(Glyph(drawn and drawn.b or "bottom")))
		end
	end })
	return rows
end

local SETTINGS_NOTE = {
	group = "Actions: whose actions this group draws. It only draws them; what a press does never changes here.",
	art = "Flip turns it to face the other way, for the other end. Art is only a picture: it never takes a press.",
	extra = "Drawn by the bar itself, in Forever's look. The shoulders and the class actions, which the game supplies, are never removed.",
	button = "Size is on top of the group's size. Actions: As the Group, or one held set of its own.",
}

local function OpenSettings(wrap)
	if not wrap then
		return
	end
	local spec = { at = 1 }
	if wrap.kind == "button" then
		spec.wrap = wrap
		spec.Rows = function() return ButtonRows(spec.wrap) end
		spec.title = wrap.name .. " (Settings)"
		spec.note = SETTINGS_NOTE.button
	else
		local data = Data(wrap)
		if not data then
			return
		end
		spec.Rows = function()
			local now = Data(wrap)
			if not now then
				return {}
			end
			if now.kind == "group" then
				return GroupRows(now)
			elseif now.kind == "art" then
				return ArtRows(now)
			end
			return ExtraRows(now)
		end
		spec.title = E.PieceName(data) .. " (Settings)"
		spec.note = SETTINGS_NOTE[data.kind]
	end
	OpenPanel(spec)
end

---------------------------------------------------------------------------
-- The lists.

function OpenFollows(data)
	OpenPanel({ title = "Follows", note = "The held buttons this group changes for. With one Off, the group stays on Nothing Held while that one is held.",
		Rows = function()
			local rows = {}
			for _, set in ipairs(M.FOLLOWS) do
				table.insert(rows, { label = E.SetWords(set), get = function() return OnOff(data.follows and data.follows[set]) end,
					change = function()
						data.follows = data.follows or {}
						data.follows[set] = not data.follows[set] or nil
						Changed()
					end })
			end
			return rows
		end })
end

function OpenArrangement(data)
	OpenPanel({ title = "Arrangement", note = "Places this group's buttons that way once. Every button can then be moved on its own.",
		Rows = function()
			local rows = {}
			for _, key in ipairs(E.Arrangements()) do
				table.insert(rows, { label = E.ArrangementWords(key), get = function() return (data.start or "forever") == key and "In Use" or "" end,
					go = function()
						E.SetArrangement(data, key)
						if Changed() then
							Say(("Arrangement: %s."):format(E.ArrangementWords(key)))
						end
						ClosePanel()
					end })
			end
			return rows
		end })
end

function AskName(data)
	UI.AskName("Name", ("Words over the group, at most %d letters. Empty takes the name away."):format(M.LIMITS.label), data.name, function(text)
		if not st then
			return
		end
		text = (text or ""):gsub("|", ""):gsub("^%s+", ""):gsub("%s+$", "")
		data.name = text ~= "" and text:sub(1, M.LIMITS.label) or nil
		Changed()
	end, "Save", M.LIMITS.label)
end

local function GroupOfPointer()
	local wrap = Pointer()
	local data = wrap and wrap.kind ~= "button" and Data(wrap)
	if data and data.kind == "group" then
		return data
	end
	for _, piece in ipairs(st.layout.pieces) do
		if piece.kind == "group" then
			return piece
		end
	end
	return nil
end

-- Add Art and Add Group: the one under the pointer shows on the screen where it will go, drawn and never saved
-- (the bar's own Bar.testing draws a bar layout that isn't kept); B, or any close, takes it away again. Only A
-- adds it. make(layout) puts the piece tried into a copy of the bar layout; nil ends the trial.
local function Trial(make)
	if not make then
		UI.Bar.testing = nil
		st.trial = nil
	else
		local layout = E.Copy(st.layout)
		make(layout)
		UI.Bar.testing = layout
		st.trial = true
	end
	UI.Bar.Apply()
end
-- A list whose rows each have a trial (row.make): the first tried on opening, each under the pointer after.
local function OpenTrialList(spec)
	local first = spec.Rows()[1]
	Trial(first and first.make)
	spec.Moved = function(row)
		Trial(row and row.make)
	end
	spec.Back = function()
		if st.trial then
			Trial(nil)
		end
	end
	OpenPanel(spec)
end
-- Chosen from a trial list: the trial goes, the real change is made and kept, every panel closes.
local function Chosen(change)
	Trial(nil)
	local spec = st.panel
	if spec then
		spec.Back = nil
	end
	local made = change()
	if not Changed() then
		return nil
	end
	ClosePanel(true)
	return made
end

-- A small picture of an art piece for its row, in its own shape (none for one that stretches).
local CELL = 44
local function ArtIcon(entry)
	if not entry.atlas or entry.stretch or entry.nine then
		return nil
	end
	local w = math.min(CELL, 28 * entry.w / entry.h)
	return entry.atlas, w, math.max(6, w * entry.h / entry.w)
end
local function OpenArtKind(kind)
	OpenTrialList({ title = "Add Art · " .. kind.name, note = "The game's own art. The one under the pointer shows on the screen where it will go.",
		Rows = function()
			local rows = {}
			for _, entry in ipairs(M.ArtOfKind(kind.key)) do
				local atlas, aw, ah = ArtIcon(entry)
				table.insert(rows, { key = entry.key, label = entry.name, atlas = atlas, aw = aw, ah = ah, cell = CELL,
					make = function(layout) E.AddArt(layout, entry.key) end,
					get = function() return "" end,
					go = function()
						local kept = Chosen(function() return E.AddArt(st.layout, entry.key) end)
						if kept then
							Focus("bb.art." .. kept.id)
							Say(("Added Art: %s. %s picks it up to move it."):format(entry.name, Glyph("bottom")))
						end
					end })
			end
			return rows
		end })
end
local function OpenGallery()
	OpenPanel({ title = "Add Art", note = "The game's own art, by kind.",
		Rows = function()
			local rows = {}
			for _, kind in ipairs(M.ART_KINDS) do
				table.insert(rows, { label = kind.name, get = function() return ("%d Pieces"):format(#M.ArtOfKind(kind.key)) end,
					go = function() OpenArtKind(kind) end })
			end
			return rows
		end })
end

local function OpenAddGroup()
	OpenTrialList({ title = "Add Group", note = "A group of buttons in a starting shape, showing whatever is held. The one under the pointer shows on the screen. Its Settings change the shape, the buttons and which actions it shows.",
		Rows = function()
			local rows = {}
			for _, starter in ipairs(E.STARTERS) do
				table.insert(rows, { label = starter.name, get = function() return starter.words end,
					make = function(layout) E.StartGroup(layout, starter) end,
					go = function()
						local group = Chosen(function() return E.StartGroup(st.layout, starter) end)
						if group then
							Focus("bb.group." .. group.id)
							Say(("Group added: %s, showing whatever is held. %s Settings changes it."):format(starter.name, Glyph("left")))
						end
					end })
			end
			-- (A copy of the group the pointer is on, else of the first group.)
			local like = GroupOfPointer()
			if like then
				table.insert(rows, { label = "A Copy", gap = true, get = function() return E.PieceName(like) end,
					make = function(layout) E.StartGroup(layout, nil, (E.Find(layout, "group", like.id))) end,
					go = function()
						local group = Chosen(function() return E.StartGroup(st.layout, nil, like) end)
						if group then
							Focus("bb.group." .. group.id)
							Say(("Group added, a copy of %s."):format(E.PieceName(like)))
						end
					end })
			end
			return rows
		end })
end

local function OpenAddPiece()
	OpenPanel({ title = "Add Piece", note = "Groups of buttons, the game's own art, and the bar's extras. Each extra goes on the bar once.",
		Rows = function()
			local rows = {
				{ label = "Group", get = function() return "" end, go = OpenAddGroup },
				{ label = "Art", get = function() return "" end, go = OpenGallery },
			}
			for index, id in ipairs(E.ADDABLE) do
				local there = E.Find(st.layout, "extra", id) ~= nil
				table.insert(rows, { label = M.EXTRAS[id], gap = index == 1, get = function() return there and "On the Bar" or "Add" end,
					go = function()
						if there then
							Say(("%s is on the bar already: one of each."):format(M.EXTRAS[id]))
							return
						end
						local extra = E.AddExtra(st.layout, id)
						if extra and Changed() then
							ClosePanel(true)
							Focus("bb.extra." .. id)
							Say(("Added %s. %s picks it up to move it."):format(M.EXTRAS[id], Glyph("bottom")))
						end
					end })
			end
			return rows
		end })
end

local function OpenAllPieces()
	OpenPanel({ title = "All Pieces", note = "Every piece of this Button Layout: groups first, then art. The pointer goes to the one chosen, also when it lies under another piece or is not visible now.",
		Rows = function()
			local rows = {}
			for _, kind in ipairs({ "group", "art", "extra" }) do
				for _, piece in ipairs(st.layout.pieces) do
					if piece.kind == kind then
						local wrapId = "bb." .. kind .. "." .. tostring(piece.id)
						table.insert(rows, { label = E.PieceName(piece), gap = kind ~= "group" and #rows > 0 and rows[#rows].kind ~= kind,
							kind = kind, get = function() return VisibleNow(piece) and "Go" or "Not Visible Now" end, go = function()
								ClosePanel(true)
								Focus(wrapId)
							end })
					end
				end
			end
			return rows
		end })
end

local function OpenAddButton()
	local group = Group()
	if not group then
		return
	end
	OpenPanel({ title = "Add Button", note = "Buttons already in this group are not listed.", Rows = function()
		local rows = {}
		for _, b in ipairs(E.CanAdd(group)) do
			table.insert(rows, { label = "", picture = b, get = function() return "Add" end, go = function()
				E.AddButton(group, b)
				if Changed() then
					ClosePanel(true)
					for _, button in ipairs(M.Buttons(group)) do
						if button.b == b and not button.shows then
							Focus("bb.button." .. group.id .. "." .. button.key)
						end
					end
					Say(("Added %s to the group."):format(Glyph(b)))
				end
			end })
		end
		if #rows == 0 then
			table.insert(rows, { label = "Every button is in this group.", get = function() return "" end })
		end
		return rows
	end })
end

local function OpenTidy()
	local group = Group()
	if not group then
		return
	end
	local function Tool(label, fn, gap)
		return { label = label, gap = gap, get = function() return "" end, go = function()
			fn(group)
			if Changed() then
				Say(label .. ": done.")
			end
		end }
	end
	OpenPanel({ title = "Tidy", note = "For a neat group without counting. Reset to Arrangement puts its buttons back where its Arrangement placed them.",
		Rows = function()
			return { Tool("Mirror Left to Right", E.Mirror), Tool("Align", E.Align), Tool("Even Spacing", E.EvenSpacing),
				Tool("Reset to Arrangement", E.ResetToArrangement, true) }
		end })
end

---------------------------------------------------------------------------
-- Inside a group, and back.

function OpenButtons(data)
	st.depth, st.group = "buttons", data.id
	ClosePanel(true)
	Refresh()
	local es = UI.EditMode.State()
	es.at = es.pieces[1]
	UI.EditMode.Refresh()
	Say("Edit Buttons: every button of this group is a piece of its own.")
end

local function BackToPieces()
	local id = st.group
	st.depth, st.group = "pieces", nil
	Refresh()
	Focus("bb.group." .. tostring(id))
	Say("")
end

---------------------------------------------------------------------------
-- Preview Held: the bar as it is with each set held, nothing held after the last.

local function PreviewNext()
	local sets = M.SETS
	local now = st.preview
	local nextSet
	if now == nil then
		nextSet = sets[2]
	else
		for index, set in ipairs(sets) do
			if set == now then
				nextSet = sets[index + 1]
			end
		end
	end
	st.preview = nextSet
	UI.Bar.demo = nextSet
	UI.Bar.Update(true)
	if nextSet then
		Say(("Preview Held: %s. Nothing is being held; %s steps to the next."):format(E.SetWords(nextSet), Glyph("rb")))
	else
		Say("Preview Held: Off. The bar is as it is with nothing held.")
	end
	ns.Log("ui", "builder: preview %s", nextSet and ns.LAYER_NAME[nextSet] or "off")
	UI.EditMode.Refresh()
end

---------------------------------------------------------------------------
-- The host's side of Edit Mode's overlay.

local function TextBoxUp()
	local box = UI.TextBox and UI.TextBox()
	return box and box:IsShown() or false
end

function host.Busy()
	return st ~= nil and (st.panel ~= nil or TextBoxUp() or UI.ConfirmShown())
end

function host.Title(es, short)
	local piece = es.held or es.at
	local title = "Customize Bar"
	if short then
		return es.held and (title .. " · Moving") or title
	end
	if st and st.depth == "buttons" then
		local group = Group()
		title = title .. " · " .. (group and E.PieceName(group) or "Group")
	end
	if st and st.panel then
		return title .. " · " .. st.panel.title
	end
	if piece then
		title = title .. " · " .. (es.held and "Moving " or "") .. piece.name
	end
	return title
end
local function Screen(piece)
	return piece ~= nil and not host.Owns(piece)
end

function host.Whose()
	return st and ("Button Layout: " .. st.name) or ""
end

function host.Line(es)
	local text = ("%s Snap: %s"):format(Glyph("l3"), ns.db.layout.snap and "On" or "Off")
	-- (The screen's pieces moved while inside wait for Edit Mode's Save and Exit: counted as Edit Mode does.)
	if es and (es.changes or 0) > 0 then
		text = ("%s · Changes: %d"):format(text, es.changes)
	end
	if st and st.removed and st.depth == "pieces" then
		text = ("%s Undo Remove"):format(Glyph("l3"))
	end
	if st and st.depth == "pieces" and not st.panel then
		if Empty(st.layout) and not st.removed then
			return ("Nothing on this Button Layout yet. %s Add Piece"):format(Glyph("top"))
		elseif Groups(st.layout) == 0 then
			-- (Short: the head's title sits between this and the bar layout's name; the sentence is under the
			-- prompts.)
			text = ("No Buttons · %s"):format(text)
		end
	end
	if st and st.preview then
		text = ("Preview Held: %s · %s"):format(E.SetWords(st.preview), text)
	end
	return text
end

function host.Hints()
	if not st then
		return nil
	end
	if UI.ConfirmShown() then
		return { { "dpad", "Move" }, { "bottom", "Choose" }, { "right", "Cancel" } }
	end
	if st.panel then
		local row = st.panel.rows and st.panel.rows[st.panel.at]
		if row and row.change and not row.go then
			return { { "dpad", "Change" }, { "lbrb", "By More" }, { "right", "Back" } }
		elseif st.panel.title:find("Settings") then
			return { { "dpad", "Move" }, { "bottom", "Open" }, { "right", "Back" } }
		end
		return { { "dpad", "Move" }, { "bottom", "Choose" }, { "right", "Back" } }
	end
	local es = UI.EditMode.State()
	if st.depth == "pieces" and es and Screen(es.at) then
		return { { "dpad", "Piece That Way" }, { "bottom", "Pick Up" }, { "left", "Settings" }, { "top", "Add Piece" },
			{ "right", "Back" } }
	end
	if st.depth == "buttons" then
		return { { "dpad", "Button That Way" }, { "bottom", "Pick Up" }, { "left", "Settings" }, { "top", "Add Button" },
			{ "view", "Tidy" }, { "right", "Back to Pieces" } }
	end
	if Empty(st.layout) then
		local list = { { "top", "Add Piece" } }
		if st.removed then
			table.insert(list, { "l3", "Undo Remove" })
		end
		table.insert(list, { "right", "Back" })
		return list
	end
	local list = { { "dpad", "Piece That Way" }, { "bottom", "Pick Up" }, { "left", "Settings" }, { "top", "Add Piece" },
		{ "rb", "Preview Held" }, { "view", "All Pieces" } }
	if st.removed then
		table.insert(list, { "l3", "Undo Remove" })
	end
	table.insert(list, { "right", "Back" })
	return list
end

function host.PutDown()
	if st and st.dirty then
		Commit()
		Refresh()
	end
end

local AskLeave -- (below)

local function UndoRemove()
	local back = E.PutBack(st.layout, st.removed)
	st.removed = nil
	if back and Changed() then
		Focus("bb." .. back.kind .. "." .. back.id)
		Say(("Put back %s."):format(E.PieceName(back)))
	end
end

-- Leaving with no group of buttons: asked, over Customize Bar, once a bar layout; Cancel stays, Leave Anyway keeps the
-- bar layout as it is.
function AskLeave()
	-- (Asked once: Leave Anyway is kept for that bar layout until it has a group again.)
	local kept = ns.db.barLeftEmpty
	if kept and kept[st.name] then
		screen.Close("back")
		return
	end
	UI.Confirm("No Buttons on This Button Layout",
		("%s has no group of buttons, so nothing on your screen shows what the pad's buttons do. The buttons themselves still work, and Customize Bar can add a group later."):format(st.name),
		"Leave Anyway", function()
			if st then
				ns.db.barLeftEmpty = ns.db.barLeftEmpty or {}
				ns.db.barLeftEmpty[st.name] = true
				ns.Log("ui", "builder: left with no group (%s)", st.name)
				screen.Close("back")
			end
		end, { over = true })
	UI.EditMode.Refresh()
end

function host.Pad(spot, es)
	if not st then
		return false
	end
	st.note = nil
	if UI.ConfirmShown() then
		UI.ConfirmPad(spot)
		return true -- (the question has the pad while it asks: a second Circle is its Cancel, never Back)
	end
	if TextBoxUp() then
		return true -- (the name box has the pad)
	end
	if st.panel then
		return Builder.PanelPad(spot)
	end
	if es.held and Screen(es.held) then
		return false -- (one of the screen's pieces in hand: Edit Mode's own, Settings too)
	end
	if not es.held and Screen(es.at) and st.depth == "pieces" then
		if spot == "left" then
			UI.EditMode.PieceSettings()
			return true
		elseif spot == "bottom" or DIRECTION_SPOTS[spot] then
			return false
		end
	end
	if es.held then
		if spot == "left" then
			local piece = es.held
			UI.EditMode.PutDown(false)
			OpenSettings(piece)
			return true
		end
		return false -- (Edit Mode's own: nudge, size, put down, put back, snap)
	end
	if Empty(st.layout) and st.depth == "pieces" and not Screen(es.at) and (spot == "left" or spot == "bottom" or spot == "view" or spot == "rb") then
		OpenAddPiece() -- (nothing to pick up, set or preview: the one thing to do)
	elseif spot == "left" then
		OpenSettings(es.at)
	elseif spot == "top" then
		if st.depth == "buttons" then
			OpenAddButton()
		else
			OpenAddPiece()
		end
	elseif spot == "view" then
		if st.depth == "buttons" then
			OpenTidy()
		else
			OpenAllPieces()
		end
	elseif spot == "rb" and st.depth == "pieces" then
		PreviewNext()
	elseif spot == "l3" and st.removed and st.depth == "pieces" then
		UndoRemove()
	elseif spot == "right" or spot == "menu" then
		if st.depth == "buttons" then
			BackToPieces()
		elseif Groups(st.layout) == 0 then
			AskLeave()
		else
			screen.Close("back")
		end
	else
		return false
	end
	UI.EditMode.Refresh()
	return true
end

function host.Closed()
	local was = st
	if not was then
		return
	end
	if was.trial then
		Trial(nil) -- (a piece only being looked at in Add Art or Add Group is never kept)
	end
	if UI.ConfirmShown() then
		UI.CloseConfirm() -- (the question about leaving, as a fight closes it: Cancel)
	end
	Commit()
	st = nil
	if ns.db.barLeftEmpty and Groups(was.layout) > 0 then
		ns.db.barLeftEmpty[was.name] = nil -- (a group again: the next time it has none, asked again)
		if next(ns.db.barLeftEmpty) == nil then
			ns.db.barLeftEmpty = nil
		end
	end
	if panel then
		panel:Hide()
	end
	if TextBoxUp() then
		UI.TextBox():Hide() -- (a name half typed as a fight starts: the group keeps the one it had)
	end
	local tab = UI.EditMode.Overlay().tab
	tab.press = nil
	if UI.Bar.demo ~= nil and was.preview ~= nil then
		UI.Bar.demo = nil
		UI.Bar.Update(true)
	end
	if was.live then
		UI.Bar.Live(false)
	end
	-- (Leaving keeps it: the copy, or the player's own, is picked, which applies what it holds. Nothing changed:
	-- the bar is as it was.)
	if was.begun then
		M.Pick(was.name)
	else
		local preview = M.Shown()
		if preview ~= (M.Current()) then
			M.Preview(nil)
		end
	end
	if was.why == "fight" then
		ns.Print("Customize Bar closed: a fight started. Changes kept.")
	end
	ns.Log("ui", "builder: closed (%s), %s", tostring(was.why), was.begun and ("kept " .. was.name) or "nothing changed")
end

---------------------------------------------------------------------------
-- Opening and closing (the owner refuses it in a fight and with Gamepad mode off, and closes it at both).

local function OpenNow()
	if st or not (UI.Bar and UI.Bar.root) then
		return false
	end
	-- (From Interface › Bar: Edit Mode opens first, and Back from it comes back to Interface › Bar.)
	if not ns.ScreenIsOpen("Edit Mode") then
		if not UI.EditMode.Enter() then
			return false
		end
		if UI.EditMode.reopen then
			UI.EditMode.reopen = { "Interface", "Bar" }
		end
	end
	local name, layout = M.Current()
	st = { name = name, layout = E.Copy(layout), good = E.Copy(layout), depth = "pieces", wraps = {}, panels = {} }
	st.layout.size = nil
	if not UI.EditMode.Inside(host) then
		st = nil
		return false
	end
	-- (The bar shows while the builder is open, whatever Edit Mode's Show says, as its settings pages do;
	-- given back on every close.)
	st.live = not UI.Bar.live
	if st.live then
		UI.Bar.Live(true)
	end
	-- (A click on a prompt presses its button, as in the window.)
	local tab = UI.EditMode.Overlay().tab
	tab.press = function(spot)
		UI.EditMode.Pad(spot)
	end
	UI.EditMode.Refresh()
	ns.Log("ui", "builder: open on %s", name)
	if Empty(st.layout) then
		OpenAddPiece() -- (an empty bar layout: Add Piece is the one thing to do)
	end
	return true
end

local function CloseNow(why)
	if not st then
		return
	end
	st.why = why
	UI.EditMode.Outside() -- (back to Edit Mode; a fight or Gamepad mode off closes Edit Mode next, newest first)
end

screen = part.Screen({ name = "Customize Bar", Open = OpenNow, Close = CloseNow,
	IsOpen = function() return UI.EditMode.Hosting(host) end })

-- Interface › Bar's Customize Bar row (lane B) and Edit Mode's bar Settings open it.
function Builder.Open()
	return screen.Open()
end
function Builder.IsOpen()
	return screen.IsOpen()
end
function Builder.Close()
	screen.Close("back")
end
Builder.Owns = host.Owns
-- (For the tests.)
function Builder.State()
	return st
end
function Builder.Panel()
	return panel
end
