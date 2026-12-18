-- Edit Mode, made for the pad: every piece that can move (Core/Pieces.lua) gets a blue box and
-- its name over the screen.
--   Picking:  D-pad or right stick jumps to the nearest piece that way · A Pick Up ·
--             Y Reset To Default (FamiliarPad's) or Undo (the game's) ·
--             Create Next Piece (each in turn) · Square the panel: which pieces show, the grid, snap and
--             the layout (UI/EditPanel.lua) · B Back (Menu too: both leave)
--   Holding:  left stick slides · D-pad nudges 1 · LT / RT size (FamiliarPad's) · L3 Snap ·
--             A Put Down · B Put Back · Square Settings
--   Settings: D-pad up / down row, left / right change by 1 · LB / RB by 10 · right stick slides the
--             piece · A on All Settings opens the piece's page in the window · B back
-- Inside the bar (RB on the bar, or Customize Bar from its Settings or Interface › Bar): the bar's groups, art
-- and extras become pieces (Customize Bar, UI/BarBuilder.lua, the host) while every other piece of the screen
-- stays on it and can still be picked up and moved; B goes back out to Edit Mode. The bar's changes are kept
-- as they are made (Customize Bar's Undo); the other pieces' still wait for Save and Exit.
-- Snapping lines a piece's sides or middle up with another piece's, the screen's or the grid (Snap).
-- Nothing is kept until Save and Exit. B, Menu (or Escape) with changes made asks first, in the game's
-- own words for its Edit Mode: Save and Exit, Exit, Cancel (the author, 9 Dec: "it's easy to quit
-- without saving"). It won't open in a fight, and a fight starting puts everything back and
-- closes it (the game's frames can't move in a fight).
-- The head (a slim band in the window's frame: Edit Mode and the piece, whose it is, Snap and the
-- changes) and its tab of prompts (the game's hint row) sit at the top of the screen, over the pieces'
-- boxes, and go to the bottom while the piece picked is at the top (the author, 9 Dec: the legend at the
-- bottom was covered by the pieces there). L1 hides and shows them, remembered (the author, 12 Dec:
-- "it won't be this big and annoying will it?"; board EditModeLook).
-- All Settings in a held piece's Settings opens its page in FamiliarPad's window (the unsaved box asks
-- first), and Back there comes back to Edit Mode with the piece picked (12 Dec; on Square after picking
-- up since 16 Dec, when Square on a piece not held became the panel: docs/SPEC.md, Edit Mode panel).

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local EditMode = {}
UI.EditMode = EditMode
local part = ns.Part("EditMode")

local SNAP = 10 -- how close (screen units) a side or a middle has to come to snap
local NUDGE_SNAP = 0.5 -- a D-pad nudge (one unit) snaps only within half a step: it never jumps
-- The guide line: the game's own Snap preview line, red and 1.5 pixels (MagnetismPreviewLineTemplate,
-- editmodetemplates.xml 7110230 and .lua 7110231).
local GUIDE, GUIDE_PIXELS = { 1, 0, 0, 1 }, 1.5
local SLIDE = { slow = 220, normal = 420, fast = 760 } -- screen units a second at full stick (Move Speed)
local STICK_DEAD = 0.25
local JUMP_STICK, JUMP_WAIT = 0.6, 0.3
local SCALE_STEP, SCALE_MIN, SCALE_MAX = 0.05, 0.5, 2
local HEAD_W = 1280 -- the head and its tab, its prompts on one row (narrower on a narrow screen: 40 in from its edges)

-- Leaving with changes made, in the game's own words for its Edit Mode (editmodedialogs.lua,
-- EditModeUnsavedChangesDialog): the question and its three answers.
local Game = ns.GameText
local CANCEL = Game("CANCEL", "Cancel")
local UNSAVED_TEXT = Game("HUD_EDIT_MODE_UNSAVED_CHANGES_EXIT_DIALOG_TITLE",
	"If you exit now you will lose any unsaved changes.|nHow would you like to proceed?")
local UNSAVED = { { Game("HUD_EDIT_MODE_SAVE_AND_EXIT", "Save and Exit"), "save" }, { Game("HUD_EDIT_MODE_EXIT", "Exit"), "exit" },
	{ CANCEL, "cancel" } }

local overlay
local state -- while open: { pieces, boxes, at, held, start, changes, saved = { piece -> before } ... }

local SHOW_TEXT = { always = "Always", combat = "In Combat", idle = "Out of Combat" }
local SHOW_ORDER = { "always", "combat", "idle" }

-- Each piece's settings: the section and tab of FamiliarPad's window, the words its tag shows, and
-- (row) the first row to pick there. The game's own pieces get no prompt, apart from the two
-- FamiliarPad has a page for: its Cast Bar and its minimap (by the game's Edit Mode system).
local function Where(section, tab, row)
	return { section, tab, words = section .. " › " .. tab, row = row }
end
local SETTINGS = {
	bar = Where("Interface", "Bar"),
	progress = Where("Interface", "Bar", function(row) return row.progress end),
	bags = Where("Interface", "Bags"),
	castbar = Where("Interface", "Cast Bar"),
	ring = Where("Rings", "Look"),
	mainmenu = Where("Rings", "Look"),
	chatbutton = Where("Interface", "Chat"),
	feed = Where("Interface", "Chat"),
	prompt = Where("Targeting", "Interact"),
}
local MINIMAP = { words = "Interface › Minimap Settings", open = function() UI.OpenMinimapPage() end }

local function SettingsOf(piece)
	if not piece then
		return nil
	end
	if piece.game then
		local frame = piece.Frame and piece:Frame()
		local systems = Enum and Enum.EditModeSystem or {}
		local system = frame and frame.system
		if system ~= nil and system == systems.CastBar then
			return SETTINGS.castbar
		elseif system ~= nil and system == systems.Minimap and UI.OpenMinimapPage then
			return MINIMAP
		end
		return nil
	end
	-- (The rings of Progress Bars, Style Rings, are pieces of their own: progress.xp, progress.rep.)
	local id = type(piece.id) == "string" and piece.id:match("^progress%.") and "progress" or piece.id
	return SETTINGS[id]
end
EditMode.SettingsOf = SettingsOf

local function PromptsShown()
	if state and state.panel then
		return false
	end
	return ns.db.layout.prompts ~= false or (state and (state.unsaved or state.options)) and true or false
end

local function Signed(value)
	value = math.floor(value + 0.5)
	return value > 0 and ("+" .. value) or tostring(value)
end

-- (A button in a sentence: UI.Text draws the token as the button's picture.)
local function Glyph(spot)
	return "{" .. spot .. "}"
end

---------------------------------------------------------------------------
-- The overlay's parts.

-- (parent: Edit Mode's overlay, or the read-only look's frame: EditMode.Look.)
local function Box(piece, parent)
	parent = parent or overlay
	local box = CreateFrame("Frame", nil, parent)
	UI.Name(box, "edit.box", "overlay")
	box.piece = piece
	box.fill = UI.Fill(box:CreateTexture(nil, "BACKGROUND"), { 0.30, 0.55, 1, 0.18 })
	box.fill:SetAllPoints()
	box.edges = {}
	for _, edge in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		local line = box:CreateTexture(nil, "BORDER")
		if edge == "TOP" or edge == "BOTTOM" then
			line:SetPoint(edge .. "LEFT")
			line:SetPoint(edge .. "RIGHT")
			line:SetHeight(2)
		else
			line:SetPoint("TOP" .. edge)
			line:SetPoint("BOTTOM" .. edge)
			line:SetWidth(2)
		end
		line.thick = true
		box.edges[edge] = line
	end
	box.name = UI.Text(box, "GameFontNormal", C.text)
	box.name:SetPoint("CENTER")
	-- (A picked ring's name sits on a tag above its box, clear of the wheel's own text: the author, 11 Dec
	-- 12:59 PM, the Main Menu's and the Ring's names printed over each other. Board EditModeRings.)
	box.tag = UI.Fill(box:CreateTexture(nil, "ARTWORK"), { 0, 0, 0, 0.7 })
	box.tag:SetPoint("TOPLEFT", box.name, "TOPLEFT", -8, 4)
	box.tag:SetPoint("BOTTOMRIGHT", box.name, "BOTTOMRIGHT", 8, -4)
	box.tag:Hide()
	-- The spot it was picked up from, while held.
	box.ghost = CreateFrame("Frame", nil, parent)
	UI.Name(box.ghost, "edit.ghost", "overlay")
	box.ghost.fill = UI.Fill(box.ghost:CreateTexture(nil, "BACKGROUND"), { 0.6, 0.6, 0.6, 0.25 })
	box.ghost.fill:SetAllPoints()
	box.ghost:Hide()
	-- (The mouse, for a screen built on the overlay that asks for it: Customize Bar. Edit Mode itself stays
	-- the pad's: EnterNow leaves its boxes deaf.)
	box:SetScript("OnMouseDown", function(self, which)
		EditMode.MouseOn(self.piece, "down", which)
	end)
	box:SetScript("OnMouseUp", function(self, which)
		EditMode.MouseOn(self.piece, "up", which)
	end)
	box:SetScript("OnMouseWheel", function(self, delta)
		EditMode.MouseOn(self.piece, "wheel", delta)
	end)
	return box
end

local function Size(piece)
	if piece.Size then
		return piece.Size() -- (a piece that knows its size on the screen: the bags)
	end
	local frame = piece:Frame()
	local scale = piece.scale and piece.scale.get() or 1
	if frame then
		if not piece.own then
			scale = frame:GetScale() or 1
		end
		return frame:GetWidth() * scale, frame:GetHeight() * scale
	end
	return piece.size[1] * scale, piece.size[2] * scale
end

local function Locked(piece)
	return ns.db.layout.locked[piece.id]
end

-- A piece's box: its sides as distances from where it sits (left, right, bottom, top). At least 40 by
-- 24, so a small piece is still a box to pick; a piece with parts past its frame, the bar's {lb} and
-- {rb} buttons, takes them in above and to the sides, and where it sits is still its frame's middle.
local function Extent(piece)
	local width, height = Size(piece)
	width, height = math.max(width, 40), math.max(height, 24)
	local up, side = 0, 0
	if piece.Reach then
		up, side = piece.Reach()
	end
	return -width / 2 - side, width / 2 + side, -height / 2, height / 2 + up
end

-- (st: Edit Mode's state, or the read-only look's; parent: the frame the boxes hang from.)
local function Paint(box, st, parent)
	st, parent = st or state, parent or overlay
	local piece = box.piece
	local x, y = st.places[piece][1], st.places[piece][2]
	-- (The box is the part of the piece on the screen: a piece that reaches past the edge, a big
	-- bar on the Deck say, still has its whole box in view.)
	local l, r, b, t = Extent(piece)
	local halfW, halfH = UIParent:GetWidth() / 2, UIParent:GetHeight() / 2
	local left, right = math.max(-halfW, x + l), math.min(halfW, x + r)
	local bottom, top = math.max(-halfH, y + b), math.min(halfH, y + t)
	box:ClearAllPoints()
	box:SetPoint("CENTER", parent, "CENTER", (left + right) / 2, (bottom + top) / 2)
	box:SetSize(math.max(right - left, 40), math.max(top - bottom, 24))
	box.cx, box.cy, box.top, box.room = (left + right) / 2, (bottom + top) / 2, top, halfH - top
	if piece.Follow then
		piece.Follow(x, y) -- (a sample in the game frame's place follows the box: the Target Frame)
	end
	-- (the author, 8 Dec: the box picked must stand out. Picked or held: a gold edge three times as
	-- thick and a gold wash; the others: a thin blue edge and a faint fill.)
	local on = st.held == piece or st.at == piece
	-- (Inside the bar, the screen's other pieces are dimmed outlines named only on the pointer, so the bar's own
	-- stand out and the room reads as inside the bar.)
	local around = st.host ~= nil and st.host.Owns ~= nil and not st.host.Owns(piece)
	local outline, tagged = piece.outline or around, piece.tag or around
	-- (The box a held piece lines up with takes the guide's colour: Snap.)
	local color = on and C.gold or (st.lined and st.lined[piece]) and GUIDE or C.blue
	for edge, line in pairs(box.edges) do
		UI.Fill(line, color)
		local thick = on and 4 or 1
		if edge == "TOP" or edge == "BOTTOM" then
			line:SetHeight(thick)
		else
			line:SetWidth(thick)
		end
	end
	if on then
		UI.Fill(box.fill, { C.gold[1], C.gold[2], C.gold[3], st.held == piece and 0.35 or 0.22 })
	else
		-- (A piece of Customize Bar's is an outline with a lighter wash, so the bar under it shows.)
		UI.Fill(box.fill, { 0.30, 0.55, 1, outline and 0.04 or 0.10 })
	end
	-- (A ring's box lies under the other pieces' until picked, so the pieces it covers keep their
	-- names on top: the Player Frame under the Main Menu, the author's screenshot 11 Dec.)
	box:SetFrameLevel(parent:GetFrameLevel() + (on and 20 or piece.Preview and 2 or 5))
	box.name:ClearAllPoints()
	box.tag:Hide()
	-- (Customize Bar's pointer piece carries its name on the same tag; the others show no name.)
	if on and (piece.Preview or tagged) then
		if box.room > 40 then
			box.name:SetPoint("BOTTOM", box, "TOP", 0, 8)
		else
			box.name:SetPoint("TOP", box, "TOP", 0, -10)
		end
		box.tag:Show()
		box.named = "tag"
		box.name.padlineOverhang = true -- (on its tag, over the box on purpose)
	else
		box.name:SetPoint("CENTER", box, "CENTER")
		box.named = "middle"
		box.name.padlineOverhang = nil
	end
	local name = piece.name
	if Locked(piece) then
		name = name .. " · Locked"
	end
	if piece.faint and piece.faint() then
		name = name .. " · Not Visible Now"
	end
	box.name:SetText(name)
	box.name:SetShown(on or not outline)
	box:SetAlpha((piece.faint and piece.faint() or around) and not on and 0.5 or 1)
	local nameColor = st.at == piece and C.gold or C.text
	box.name:SetTextColor(nameColor[1], nameColor[2], nameColor[3], 1)
end

-- Two names never sit on each other (the author, 11 Dec: "Main Menu" and "Ring" in one spot): where
-- two would meet in the middles of their boxes, the bigger box's goes to its top.
local function SpreadNames(st)
	st = st or state
	local middle = {}
	for _, box in pairs(st.boxes) do
		if box.named == "middle" and box:IsShown() then
			table.insert(middle, box)
		end
	end
	table.sort(middle, function(a, b)
		local aw, ah = a:GetSize()
		local bw, bh = b:GetSize()
		return aw * ah < bw * bh
	end)
	for index, box in ipairs(middle) do
		for other = 1, index - 1 do
			local near = middle[other]
			if near.named == "middle" then
				local across = ((box.name:GetStringWidth() or 0) + (near.name:GetStringWidth() or 0)) / 2 + 8
				if math.abs(box.cx - near.cx) < across and math.abs(box.cy - near.cy) < 24 then
					box.name:ClearAllPoints()
					box.name:SetPoint("TOP", box, "TOP", 0, -8)
					box.named = "top"
					break
				end
			end
		end
	end
end

-- A ring's wheel shows only while its box is picked or held (the author, 11 Dec 12:59 PM: both wheels drawn
-- at once was "not what I had in mind").
local function ShowPreviews()
	state.preview = state.preview or {}
	for _, piece in ipairs(state.pieces) do
		if piece.Preview then
			local want = piece == state.at or piece == state.held
			if state.preview[piece] ~= want then
				state.preview[piece] = want
				piece.Preview(want)
			end
		end
	end
end
EditMode.ShowPreviews = ShowPreviews

local PlaceHead
local PaintUnsaved -- (below)
local function PaintAll()
	ShowPreviews()
	for _, box in pairs(state.boxes) do
		Paint(box)
	end
	SpreadNames()
	PlaceHead()
	local piece = state.held or state.at
	local head = overlay.head
	local host = state.host
	if host then
		-- (Customize Bar: its own title, the bar layout and what it previews.)
		head.whose:SetText(host.Whose and host.Whose(state) or "")
		head.line:SetText(host.Line(state))
		head.title:SetText(host.Title(state))
		-- (Centred between the two: a long piece name gives way to the short title, the name is on its tag.)
		local side = math.max(head.whose:GetStringWidth() or 0, head.line:GetStringWidth() or 0) + 18 + 16
		if (head.title:GetStringWidth() or 0) > (head:GetWidth() or 0) - 2 * side then
			head.title:SetText(host.Title(state, true))
		end
	else
		head.title:SetText(piece and ("Edit Mode · " .. (state.held and "Moving " or "") .. piece.name) or "Edit Mode")
		head.whose:SetText(piece and (piece.own and "FamiliarPad's" or "The game's") or "")
		head.line:SetText(("%s Snap: %s · Changes: %d"):format(Glyph("l3"), ns.db.layout.snap and "On" or "Off", state.changes))
	end
	if state.held then
		local x, y = state.places[state.held][1], state.places[state.held][2]
		local text = ("X %s   Y %s"):format(Signed(x), Signed(y))
		if state.held.scale then
			text = text .. ("   Size %d%%"):format(math.floor(state.held.scale.get() * 100 + 0.5))
		elseif state.held.dims then
			text = text .. ("   Size %d x %d"):format(state.held.dims[1].get(), state.held.dims[2].get())
		end
		overlay.numbers:SetText(text)
		overlay.numbers:Show()
	else
		overlay.numbers:Hide()
	end
end

local function Hints()
	local list
	local hosted = state.host and not state.held and state.host.Hints(state)
	if hosted then
		list = hosted
	elseif state.unsaved then
		list = { { "dpad", "Move" }, { "bottom", "Choose" }, { "right", CANCEL or "Cancel" } }
	elseif state.options then
		local row = state.options.rows[state.options.at]
		list = row and row.go and { { "bottom", "Open" }, { "dpad", "Move" }, { "right", "Back" } }
			or { { "dpad", "Change" }, { "lbrb", "By 10" }, { "rs", "Move" }, { "right", "Back" } }
	elseif state.held then
		list = { { "dpad", "Nudge" }, { "bottom", "Put Down" }, { "right", "Put Back" }, { "left", "Settings" },
			{ "l3", "Snap" }, { "r3", "Grid" } }
		if state.held.scale or state.held.dims then
			table.insert(list, 2, { "ltrt", "Size" })
		end
		table.insert(list, 1, { "ls", "Move" })
	else
		local piece = state.at
		-- (The D-pad goes to the nearest piece that way; Create steps through every piece in turn,
		-- so it reaches pieces on top of each other the D-pad can't. Options closes, Circle is
		-- Back, both through the game's unsaved box; Save lives there. Group 4 review.)
		list = { { "dpad", "Piece That Way" }, { "bottom", "Pick Up" }, { "left", "Pieces and Layout" } }
		if piece then
			table.insert(list, { "top", piece.own and "Reset To Default" or "Undo" })
		end
		-- (Menu still leaves as Back does; the tab names Back alone, so its prompts fit one row: the author,
		-- 12 Dec, "it won't be this big and annoying will it?")
		-- ({r3} still shows the grid; its prompt gave its room to the panel's, which has Show Grid.)
		if piece and piece.id == "bar" and UI.BarBuilder then
			-- (Inside the bar: its groups and art, the rest still movable. On the bar it takes Next Piece's room,
			-- which View still does, so the row stays one at 1280 x 800.)
			table.insert(list, { "rb", "Customize" })
		else
			table.insert(list, { "view", "Next Piece" })
		end
		table.insert(list, { "right", "Back" })
	end
	if not state.unsaved and not state.options and not (hosted and state.host.Busy(state)) then
		table.insert(list, { "lb", "Hide Prompts" })
	end
	-- (The head's tab: the game's hint row, in the game's order, Back last, as wide as the head.)
	local width = UI.FitWidth("edit.head", HEAD_W) -- (UI/Fit.lua: a band, the screen less its margins)
	overlay.head:SetWidth(width)
	UI.HintRow.Words(overlay.tab, list, width)
	overlay.hints = overlay.tab.texts
	UI.HintRow.Words(overlay.corner, { { "lb", "Show Prompts" } }) -- (laid again: the text size may have changed)
	EditMode.hints = list
	overlay.headKey = nil
	PlaceHead()
end

-- The status line, the legend and the lines under them: at the top, or at the bottom while
-- the piece picked or held sits in the top part of the screen.
function PlaceHead()
	local piece = state and (state.held or state.at)
	local box = piece and state.boxes[piece]
	local top = box and box.GetTop and box:GetTop()
	local screen = UIParent:GetHeight() or 768
	-- (Down when the piece reaches the top 150; up again only once it is 40 clear of that, so
	-- a piece moved along the line doesn't make it jump back and forth.)
	local low = top ~= nil and top > screen - (overlay.headLow and 190 or 150)
	local shown = PromptsShown()
	local key = (low and "low" or "high") .. (shown and "" or " hidden")
	if overlay.headKey == key then
		return
	end
	overlay.headKey, overlay.headLow = key, low
	local head, tab, corner = overlay.head, overlay.tab, overlay.corner
	head:SetShown(shown)
	tab:SetShown(shown)
	corner:SetShown(not shown and not (state and state.panel))
	for _, part in ipairs({ head, tab, corner, overlay.say, overlay.numbers, overlay.lined }) do
		part:ClearAllPoints()
	end
	-- (Hidden: only the small tab that says how to bring them back, in the corner on the same side.)
	if low then
		tab:SetPoint("BOTTOM", overlay, "BOTTOM", 0, 16)
		head:SetPoint("BOTTOM", tab, "TOP", 0, 0)
		corner:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMRIGHT", -16, 16)
		overlay.say:SetPoint("BOTTOM", shown and head or overlay, shown and "TOP" or "BOTTOM", 0, shown and 8 or 16)
		overlay.numbers:SetPoint("BOTTOM", overlay.say, "TOP", 0, 6)
		overlay.lined:SetPoint("BOTTOM", overlay.numbers, "TOP", 0, 4)
	else
		head:SetPoint("TOP", overlay, "TOP", 0, -14)
		tab:SetPoint("TOP", head, "BOTTOM", 0, 0)
		corner:SetPoint("TOPRIGHT", overlay, "TOPRIGHT", -16, -14)
		overlay.say:SetPoint("TOP", shown and tab or overlay, shown and "BOTTOM" or "TOP", 0, shown and -8 or -16)
		overlay.numbers:SetPoint("TOP", overlay.say, "BOTTOM", 0, -6)
		overlay.lined:SetPoint("TOP", overlay.numbers, "BOTTOM", 0, -4)
	end
end

local function Say(text)
	overlay.say:SetText(text or "")
end
EditMode.Say = function(text) if overlay then Say(text) end end
EditMode.Refresh = function() if state then PaintAll() Hints() end end

-- A piece of the room inside the bar (the host's), not one of the screen's.
local function Owned(piece)
	return state ~= nil and state.host ~= nil and state.host.Owns ~= nil and piece ~= nil and state.host.Owns(piece) or false
end

---------------------------------------------------------------------------
-- Settings (Square while holding a piece).

local PutDown -- (below)
local function OptionRows(piece)
	local rows = {}
	if piece.scale then
		table.insert(rows, { label = "Size", get = function() return ("%d%%"):format(math.floor(piece.scale.get() * 100 + 0.5)) end,
			change = function(by) EditMode.Resize(by * (piece.scale.step or 0.01)) end })
	end
	-- (A piece the game sizes by width and height: the Chat Frame.)
	for index, dim in ipairs(piece.dims or {}) do
		-- (Not while its size is another's: the Experience Bar on a bar layout's spot.)
		if not dim.shown or dim.shown() then
			table.insert(rows, { label = dim.label, get = function() return ("%d"):format(dim.get()) end,
				change = function(by) EditMode.ResizeDim(index, by * (dim.step or piece.dims.step)) end })
		end
	end
	table.insert(rows, { label = "Position X", get = function() return Signed(state.places[piece][1]) end,
		change = function(by) EditMode.MoveBy(by, 0, true) end })
	table.insert(rows, { label = "Position Y", get = function() return Signed(state.places[piece][2]) end,
		change = function(by) EditMode.MoveBy(0, by, true) end })
	-- (A piece's own rows, each while its shown() says: the Experience Bar's Place.)
	for _, own in ipairs(piece.rows or {}) do
		if not own.shown or own.shown() then
			table.insert(rows, { label = own.label, get = own.get, change = function(by)
				own.change(by)
				state.changes = state.changes + 1
				-- (A row that moves or sizes the piece, Place: its box and rows from where it now is.)
				state.places[piece] = { piece:Get() }
				if state.options then
					local at = state.options.at
					state.options.rows = OptionRows(piece)
					for index, row in ipairs(state.options.rows) do
						if row.label == own.label then at = index end
					end
					state.options.at = at
				end
			end })
		end
	end
	if piece.show then
		table.insert(rows, { label = "Show", get = function() return SHOW_TEXT[piece.show.get()] end,
			change = function(by)
				local now = piece.show.get()
				local index = 1
				for i, value in ipairs(SHOW_ORDER) do
					if value == now then index = i end
				end
				piece.show.set(SHOW_ORDER[(index - 1 + (by > 0 and 1 or -1)) % #SHOW_ORDER + 1])
				state.changes = state.changes + 1
			end })
	end
	table.insert(rows, { label = "Lock in Place", get = function() return Locked(piece) and "On" or "Off" end,
		change = function()
			ns.db.layout.locked[piece.id] = not Locked(piece) or nil
			state.changes = state.changes + 1
		end })
	-- (The bar's pieces: inside the bar, Edit Mode staying open around it, as RB on the bar does.)
	if piece.id == "bar" and UI.BarBuilder then
		table.insert(rows, { label = "Customize Bar", get = function() return "Groups and Art ›" end, go = function()
			PutDown(false)
			UI.BarBuilder.Open()
		end, change = function() end })
	end
	-- (Its page in FamiliarPad's window, where it has one: A goes there, as Square did before 16 Dec.)
	local where = SettingsOf(piece)
	if where then
		table.insert(rows, { label = "All Settings", get = function() return where.words end, go = function()
			PutDown(false)
			EditMode.GoToSettings(piece)
		end, change = function() end })
	end
	return rows
end

local OPTIONS_W, OPTIONS_PAD, OPTIONS_TOP = 340, 16, UI.FRAME.top + 10
EditMode.PANEL = { pad = OPTIONS_PAD, top = OPTIONS_TOP }

local function PaintOptions()
	local panel = overlay.options
	local piece = state.held
	panel.title:SetText(piece.name .. " (Settings)")
	for _, line in ipairs(panel.lines) do
		line:Hide()
	end
	for index, row in ipairs(state.options.rows) do
		local line = panel.lines[index]
		if not line then
			line = CreateFrame("Frame", nil, panel)
			UI.Name(line, "edit.option")
			line:SetHeight(UI.SIZES.row)
			line:SetPoint("TOPLEFT", OPTIONS_PAD - 4, -OPTIONS_TOP - (index - 1) * UI.SIZES.row)
			line:SetPoint("TOPRIGHT", -(OPTIONS_PAD - 4), -OPTIONS_TOP - (index - 1) * UI.SIZES.row)
			line.label = UI.Text(line, "GameFontHighlight", C.text)
			line.label:SetPoint("LEFT", 8, 0)
			line.value = UI.Text(line, "GameFontHighlight", C.text)
			line.value:SetPoint("RIGHT", -8, 0)
			line.back = UI.Fill(line:CreateTexture(nil, "BACKGROUND"), C.selected)
			line.back:SetAllPoints()
			panel.lines[index] = line
		end
		line.label:SetText(row.label)
		line.value:SetText(row.go and row.get() or ("‹ " .. row.get() .. " ›"))
		line.back:SetShown(index == state.options.at)
		line:Show()
	end
	local rows = #state.options.rows
	panel.note:SetText(("Numbers are from the middle of the screen, like the game's Edit Mode. %s / %s change by 10.")
		:format(Glyph("lb"), Glyph("rb")))
	panel.note:ClearAllPoints()
	panel.note:SetPoint("TOPLEFT", OPTIONS_PAD, -OPTIONS_TOP - rows * UI.SIZES.row - 12)
	panel:SetHeight(OPTIONS_TOP + rows * UI.SIZES.row + 12 + math.ceil(panel.note:GetStringHeight()) + 16)
	UI.Fit(panel, "edit.options", OPTIONS_W, panel:GetHeight()) -- (UI/Fit.lua: clear of the piece it moves)
	panel:Show()
end

---------------------------------------------------------------------------
-- The grid (Show Grid): lines from the middle of the screen out, every Grid Size; the middle
-- two brighter, as the game's own Edit Mode grid.
local function Grid()
	overlay.gridLines = overlay.gridLines or {}
	local lines = overlay.gridLines
	for _, line in ipairs(lines) do
		line:Hide()
	end
	if not ns.db.layout.grid then
		return
	end
	local step = math.max(10, ns.db.layout.gridSize or 40)
	local width, height = UIParent:GetWidth(), UIParent:GetHeight()
	local used = 0
	local function Line(vertical, at)
		used = used + 1
		local line = lines[used]
		if not line then
			line = overlay:CreateTexture(nil, "BACKGROUND", nil, 1)
			lines[used] = line
		end
		local middle = at == 0
		UI.Fill(line, middle and { 0.9, 0.75, 0.3, 0.45 } or { 1, 1, 1, 0.10 })
		line:ClearAllPoints()
		if vertical then
			line:SetPoint("TOP", overlay, "TOP", at, 0)
			line:SetPoint("BOTTOM", overlay, "BOTTOM", at, 0)
			line:SetWidth(middle and 2 or 1)
		else
			line:SetPoint("LEFT", overlay, "LEFT", 0, at)
			line:SetPoint("RIGHT", overlay, "RIGHT", 0, at)
			line:SetHeight(middle and 2 or 1)
		end
		line:Show()
	end
	for x = 0, width / 2, step do
		Line(true, x)
		if x > 0 then Line(true, -x) end
	end
	for y = 0, height / 2, step do
		Line(false, y)
		if y > 0 then Line(false, -y) end
	end
end
EditMode.Grid = Grid
function EditMode.GridLines()
	return overlay and overlay.gridLines or {}
end

---------------------------------------------------------------------------
-- Moving.

-- Keeps a piece's box on the screen.
local function Clamp(piece, x, y)
	local width, height = Size(piece)
	local halfW = math.max(0, (UIParent:GetWidth() - width) / 2)
	local halfH = math.max(0, (UIParent:GetHeight() - height) / 2)
	return math.max(-halfW, math.min(halfW, x)), math.max(-halfH, math.min(halfH, y))
end

-- The guides go: their lines, the words and the box they lit.
local function HideGuides()
	overlay.snapX:Hide()
	overlay.snapY:Hide()
	overlay.lined:SetText("")
	if state then
		state.lined = nil
	end
end

-- A guide's thickness in screen units: GUIDE_PIXELS of the screen's own pixels, as the game's.
local function GuideThickness()
	local _, height = GetPhysicalScreenSize()
	local scale = overlay:GetEffectiveScale()
	if not height or height <= 0 or not scale or scale <= 0 then
		return GUIDE_PIXELS
	end
	return GUIDE_PIXELS * 768 / height / scale
end

-- Snap: a held piece's left side, middle or right side lines up with the left side, middle or right
-- side of another piece's box, the screen's edges and middle, or (shown) the grid; the same for top,
-- middle and bottom. Each way on its own: the nearest within range wins, a middle first when two are
-- as near. A red line crosses the screen where it lined up, the box it lined up with turns red, and
-- the words say which ("lined up: Minimap"). range: SNAP for a slide, NUDGE_SNAP for a D-pad nudge.
local function Snap(piece, x, y, range)
	HideGuides()
	if not ns.db.layout.snap then
		return x, y
	end
	local l, r, b, t = Extent(piece)
	local mine = { { (l + r) / 2, l, r }, { (b + t) / 2, b, t } } -- middle first
	local at = { x, y }
	local best = {}
	local function Try(axis, target, name, other)
		for _, offset in ipairs(mine[axis]) do
			local off = math.abs(at[axis] + offset - target)
			local was = best[axis]
			if off <= range and (not was or off < was.off) then
				best[axis] = { off = off, place = target - offset, line = target, name = name, other = other }
			end
		end
	end
	local halfW, halfH = UIParent:GetWidth() / 2, UIParent:GetHeight() / 2
	Try(1, 0, "the middle of the screen")
	Try(2, 0, "the middle of the screen")
	for _, piece2 in ipairs(state.pieces) do
		local place, box = state.places[piece2], state.boxes[piece2]
		if piece2 ~= piece and place and box and box:IsShown() then
			local l2, r2, b2, t2 = Extent(piece2)
			for _, side in ipairs({ (l2 + r2) / 2, l2, r2 }) do
				Try(1, place[1] + side, piece2.name, piece2)
			end
			for _, side in ipairs({ (b2 + t2) / 2, b2, t2 }) do
				Try(2, place[2] + side, piece2.name, piece2)
			end
		end
	end
	Try(1, -halfW, "the edge of the screen")
	Try(1, halfW, "the edge of the screen")
	Try(2, -halfH, "the edge of the screen")
	Try(2, halfH, "the edge of the screen")
	-- (With the grid shown, its nearest line to each side and the middle too, as the game's.)
	if ns.db.layout.grid then
		local step = math.max(10, ns.db.layout.gridSize or 40)
		for axis = 1, 2 do
			for _, offset in ipairs(mine[axis]) do
				Try(axis, math.floor((at[axis] + offset) / step + 0.5) * step, "the grid")
			end
		end
	end
	-- (A snap that would push the piece off the screen is left out.)
	local cx, cy = Clamp(piece, best[1] and best[1].place or x, best[2] and best[2].place or y)
	if best[1] and math.abs(cx - best[1].place) > 0.001 then
		best[1] = nil
	end
	if best[2] and math.abs(cy - best[2].place) > 0.001 then
		best[2] = nil
	end
	local thick = GuideThickness()
	local names = {}
	for axis = 1, 2 do
		local found = best[axis]
		if found then
			at[axis] = found.place
			local line = axis == 1 and overlay.snapX or overlay.snapY
			line:ClearAllPoints()
			if axis == 1 then
				line:SetPoint("TOP", overlay, "TOP", found.line, 0)
				line:SetPoint("BOTTOM", overlay, "BOTTOM", found.line, 0)
				line:SetWidth(thick)
			else
				line:SetPoint("LEFT", overlay, "LEFT", 0, found.line)
				line:SetPoint("RIGHT", overlay, "RIGHT", 0, found.line)
				line:SetHeight(thick)
			end
			line:Show()
			if found.other then
				state.lined = state.lined or {}
				state.lined[found.other] = true
			end
			if names[1] ~= found.name then
				names[#names + 1] = found.name
			end
		end
	end
	if #names > 0 then
		overlay.lined:SetText("lined up: " .. table.concat(names, ", "))
	end
	return at[1], at[2]
end

-- exact: where it is put and nothing else (put back, a size); a nudge: snaps only within nudge.
local function Place(piece, x, y, exact, nudge)
	x, y = Clamp(piece, x, y)
	if not exact then
		x, y = Snap(piece, x, y, SNAP)
	elseif nudge then
		x, y = Snap(piece, x, y, nudge)
	else
		HideGuides()
	end
	state.places[piece] = { x, y }
	piece:Set(x, y)
	state.moved[piece] = true
end

function EditMode.MoveBy(dx, dy, exact)
	local piece = state and state.held
	if not piece then
		return
	end
	local place = state.places[piece]
	-- The exact place, kept apart from what snapping shows, so a slow slide can leave a snap.
	state.raw = state.raw or { place[1], place[2] }
	state.raw[1], state.raw[2] = state.raw[1] + dx, state.raw[2] + dy
	Place(piece, state.raw[1], state.raw[2], exact, exact and NUDGE_SNAP)
	if exact then
		state.raw = { state.places[piece][1], state.places[piece][2] }
	end
	PaintAll()
	if state.options then PaintOptions() end
end

-- A width or a height (index 1 or 2) of a piece the game sizes that way, by so many pixels.
function EditMode.ResizeDim(index, by)
	local piece = state and state.held
	local dim = piece and piece.dims and piece.dims[index]
	if not dim then
		return
	end
	dim.set(dim.get() + by)
	local place = state.places[piece]
	Place(piece, place[1], place[2], true)
	PaintAll()
	if state.options then PaintOptions() end
end

function EditMode.Resize(by)
	local piece = state and state.held
	if piece and piece.dims and not piece.scale then
		-- (LT and RT size both ways at once; Options has the width and the height apart. A dim may
		-- carry its own step: the cast bar's are its Cast Bar page sliders' steps.)
		local sign = by > 0 and 1 or -1
		EditMode.ResizeDim(1, sign * (piece.dims[1].step or piece.dims.step * 2))
		EditMode.ResizeDim(2, sign * (piece.dims[2].step or piece.dims.step))
		return
	end
	if not (piece and piece.scale) then
		return
	end
	-- (A game piece's size has the game's own range and step, Core/Pieces.lua.)
	local value = math.max(piece.scale.min or SCALE_MIN, math.min(piece.scale.max or SCALE_MAX, piece.scale.get() + by))
	piece.scale.set(math.floor(value * 100 + 0.5) / 100)
	local place = state.places[piece]
	Place(piece, place[1], place[2], true)
	PaintAll()
	if state.options then PaintOptions() end
end

-- The nearest piece that way: ahead counts, off to the side counts twice as much.
local function Jump(dx, dy)
	local from = state.at
	local fx, fy = 0, 0
	if from then
		fx, fy = state.places[from][1], state.places[from][2]
	end
	local best, bestScore
	for _, piece in ipairs(state.pieces) do
		if piece ~= from then
			local px, py = state.places[piece][1] - fx, state.places[piece][2] - fy
			local ahead = px * dx + py * dy
			local side = math.abs(px * dy - py * dx)
			if ahead > 1 then
				local score = ahead + 2 * side
				if not bestScore or score < bestScore then
					best, bestScore = piece, score
				end
			end
		end
	end
	if best then
		state.at = best
		Say("")
		PaintAll()
		Hints()
	end
end
EditMode.Jump = Jump

local DIRECTION = { up = { 0, 1 }, down = { 0, -1 }, dleft = { -1, 0 }, dright = { 1, 0 } }

local function PickUp()
	local piece = state.at
	if not piece then
		return
	end
	if Locked(piece) then
		Say(piece.name .. " is locked. Unlock it in its Settings.")
		return
	end
	state.held = piece
	state.start = { state.places[piece][1], state.places[piece][2], piece.scale and piece.scale.get(), state.moved[piece],
		piece.dims and { piece.dims[1].get(), piece.dims[2].get() }, piece.Remember and piece.Remember() }
	state.raw = nil
	local box, ghost = state.boxes[piece], state.boxes[piece].ghost
	-- (The ghost is the box as it was, clipped to the screen like the box.)
	ghost:ClearAllPoints()
	ghost:SetSize(box:GetWidth(), box:GetHeight())
	ghost:SetPoint("TOPLEFT", overlay, "BOTTOMLEFT", box:GetLeft() - overlay:GetLeft(), box:GetTop() - overlay:GetBottom())
	ghost:Show()
	Say("")
	ns.Log("ui", "edit: pick up %s", piece.id)
	PaintAll()
	Hints()
end

function PutDown(back)
	local piece = state.held
	if back then
		if piece.scale and state.start[3] then
			piece.scale.set(state.start[3])
		end
		if piece.dims and state.start[5] then
			piece.dims[1].set(state.start[5][1])
			piece.dims[2].set(state.start[5][2])
		end
		Place(piece, state.start[1], state.start[2], true)
		state.moved[piece] = state.start[4]
		-- (A piece's own settings as at pick up: a move that switched the Experience Bar to Own Place, put back.)
		if state.start[6] ~= nil and piece.Restore then
			piece.Restore(state.start[6])
			state.places[piece] = { piece:Get() }
		end
	elseif state.places[piece][1] ~= state.start[1] or state.places[piece][2] ~= state.start[2]
		or (piece.scale and piece.scale.get() ~= state.start[3])
		or (piece.dims and (piece.dims[1].get() ~= state.start[5][1] or piece.dims[2].get() ~= state.start[5][2])) then
		if not Owned(piece) then
			state.changes = state.changes + 1 -- (the bar's own are kept as made: Customize Bar's Undo)
		end
	end
	state.boxes[piece].ghost:Hide()
	HideGuides()
	ns.Log("ui", "edit: %s %s at %d, %d", back and "put back" or "put down", piece.id, state.places[piece][1], state.places[piece][2])
	state.held, state.raw, state.options, state.drag = nil, nil, nil, nil
	overlay.options:Hide()
	if state.host and state.host.PutDown then
		state.host.PutDown(piece, back)
	end
	PaintAll()
	Hints()
end
EditMode.PickUp = function() if state and not state.held then PickUp() end end
-- Square on one of the screen's pieces inside the bar: it is picked up and its Settings open, as Square does
-- on a piece in hand in Edit Mode.
EditMode.PieceSettings = function()
	if not state or state.held then
		return
	end
	PickUp()
	if state.held then
		state.options = { rows = OptionRows(state.held), at = 1 }
		PaintOptions()
		Hints()
	end
end
EditMode.PutDown = function(back) if state and state.held then PutDown(back) end end

---------------------------------------------------------------------------
-- Opening, saving, leaving.

-- What every piece was before, to put back on Leave: own pieces' saved settings, the game's
-- frames' anchors.
local function Remember(piece)
	if piece.own then
		local bar = {}
		for key, value in pairs(ns.db.bar) do
			bar[key] = value
		end
		return { bar = bar, layout = { ring = ns.db.layout.ring,
			ringScale = ns.db.layout.ringScale }, own = piece.Remember and piece.Remember() }
	end
	local frame = piece:Frame()
	local points = {}
	for index = 1, (frame.GetNumPoints and frame:GetNumPoints() or 0) do
		points[index] = { frame:GetPoint(index) }
	end
	return { points = points, scale = frame:GetScale(), size = piece.dims and { frame:GetWidth(), frame:GetHeight() } }
end

local function PutAllBack()
	for piece, before in pairs(state.before) do
		if piece.own then
			if piece.id == "bar" then
				for key, value in pairs(before.bar) do
					ns.db.bar[key] = value
				end
				ns.db.bar.at = before.bar.at
				UI.Bar.Place()
			elseif piece.id == "ring" then
				ns.db.layout.ring, ns.db.layout.ringScale = before.layout.ring, before.layout.ringScale
				ns.PlaceRings()
			elseif piece.Restore then
				piece.Restore(before.own)
			end
		elseif state.moved[piece] and not InCombatLockdown() then
			local frame = piece:Frame()
			if before.scale then
				frame:SetScale(before.scale)
			end
			if before.size then
				frame:SetSize(before.size[1], before.size[2])
			end
			frame:ClearAllPoints()
			for _, point in ipairs(before.points) do
				frame:SetPoint(unpack(point))
			end
		end
	end
	for id, locked in pairs(state.locked) do
		ns.db.layout.locked[id] = locked or nil
	end
end

-- A piece's Settings panel: the window's frame with the glow (it has the pad), its title on the band, a note
-- for the help under the rows. Edit Mode's own Settings and Customize Bar's panels are this one frame.
function EditMode.PanelFrame(name, width)
	local options = CreateFrame("Frame", nil, overlay)
	UI.Name(options, name)
	options:SetWidth(width)
	options:SetFrameLevel(overlay:GetFrameLevel() + 70)
	UI.Background(options, { C.window[1], C.window[2], C.window[3], 1 })
	UI.GameFrame(options)
	if UI.HasArt("gamepad-uiframemetal-focus") then
		options.glow = options:CreateTexture(nil, "BACKGROUND", nil, -8)
		options.glow:SetAtlas("gamepad-uiframemetal-focus")
		options.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		options.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
	end
	local band = CreateFrame("Frame", nil, options)
	band:SetAllPoints()
	band:SetFrameLevel(options:GetFrameLevel() + 25)
	options.title = UI.BandTitle(UI.Text(band, "GameFontNormalLarge", C.title))
	options.title:SetPoint("CENTER", options, "TOP", 0, -UI.FRAME.top / 2)
	options.title:SetWidth(width - 40)
	options.title:SetWordWrap(false)
	options.note = UI.Text(options, "GameFontHighlightSmall", C.muted)
	options.note:SetWidth(width - 2 * OPTIONS_PAD)
	options.note:SetJustifyH("LEFT")
	options.lines = {}
	options:Hide()
	return options
end

local function Make()
	overlay = CreateFrame("Frame", nil, ns.Layer)
	UI.Sized(overlay) -- (the window's text sizes: redesign group 4)
	UI.Name(overlay, "edit")
	overlay:SetAllPoints(UIParent)
	overlay:SetFrameStrata("FULLSCREEN_DIALOG")
	overlay:EnableMouse(true)
	overlay:EnableGamePadButton(true)
	if overlay.EnableGamePadStick then
		overlay:EnableGamePadStick(true)
	end
	overlay.shade = UI.Fill(overlay:CreateTexture(nil, "BACKGROUND"), { 0, 0, 0, 0.25 })
	overlay.shade:SetAllPoints()
	overlay:Hide()

	-- (The status line, the legend and their lines are drawn over the pieces' boxes: HEAD
	-- levels up. Where they sit: PlaceHead.)
	-- The head: Quick Bind's box made slim (rule 9: the window's frame, its title on the band), only
	-- the band tall: Edit Mode and the piece in the title, whose piece it is at the left, Snap and the
	-- changes at the right. Board EditModeLook.
	local HEAD = overlay:GetFrameLevel() + 40
	local BAND = UI.FRAME.top + 8
	local head = CreateFrame("Frame", nil, overlay)
	UI.Name(head, "edit.head")
	head:SetPoint("TOP", 0, -14)
	head:SetSize(HEAD_W, BAND)
	head:SetFrameLevel(HEAD)
	UI.Background(head, { C.window[1], C.window[2], C.window[3], 1 })
	UI.GameFrame(head)
	local band = CreateFrame("Frame", nil, head)
	band:SetAllPoints()
	band:SetFrameLevel(HEAD + 25)
	head.title = UI.BandTitle(UI.Text(band, "GameFontNormalLarge", C.title))
	head.title:SetPoint("CENTER", head, "TOP", 0, -BAND / 2)
	head.title:SetWordWrap(false)
	head.whose = UI.Text(band, "GameFontHighlight", C.text)
	head.whose:SetPoint("LEFT", head, "TOPLEFT", 18, -BAND / 2)
	head.line = UI.Text(band, "GameFontHighlightSmall", C.muted)
	head.line:SetPoint("RIGHT", head, "TOPRIGHT", -18, -BAND / 2)
	overlay.head = head
	-- Its tab: the game's hint row hung under it, as Quick Bind's (UI.HintRow).
	overlay.tab = UI.HintRow.New(overlay, "edit.tab")
	overlay.tab:SetFrameLevel(HEAD)
	overlay.tab:SetPoint("TOP", head, "BOTTOM", 0, 0)
	overlay.hints = overlay.tab.texts
	-- With them hidden: a small tab in the corner, how to bring them back.
	overlay.corner = UI.HintRow.New(overlay, "edit.corner")
	overlay.corner:SetFrameLevel(HEAD)
	overlay.corner:Hide()
	local lines = CreateFrame("Frame", nil, overlay)
	UI.Name(lines, "edit.lines", "overlay")
	lines:SetAllPoints()
	lines:SetFrameLevel(HEAD)
	overlay.say = UI.Text(lines, "GameFontNormal", C.yellow)
	overlay.numbers = UI.Text(lines, "GameFontHighlightLarge", C.text)
	overlay.lined = UI.Text(lines, "GameFontHighlightSmall", C.blue)

	-- (The guides over the boxes, as the game's are over its frames.)
	overlay.snapX = UI.Fill(lines:CreateTexture(nil, "OVERLAY"), GUIDE)
	overlay.snapX:SetWidth(GUIDE_PIXELS)
	overlay.snapX:Hide()
	overlay.snapY = UI.Fill(lines:CreateTexture(nil, "OVERLAY"), GUIDE)
	overlay.snapY:SetHeight(GUIDE_PIXELS)
	overlay.snapY:Hide()

	overlay.headLow, overlay.headKey = nil, nil

	-- Leaving with changes made: the game's own question for its Edit Mode, and its three answers.
	local unsaved = CreateFrame("Frame", nil, overlay)
	UI.Name(unsaved, "edit.unsaved")
	unsaved:SetPoint("CENTER")
	unsaved:SetFrameLevel(HEAD + 30)
	UI.Background(unsaved, C.window)
	UI.Outline(unsaved, 1)
	unsaved.text = UI.Text(unsaved, "GameFontHighlight", C.text)
	unsaved.text:SetPoint("TOP", 0, -16)
	unsaved.text:SetWidth(400)
	unsaved.text:SetText((UNSAVED_TEXT:gsub("|n", "\n")))
	unsaved.rows = {}
	for index, entry in ipairs(UNSAVED) do
		local row = UI.ListRow(unsaved, "edit.unsaved.row")
		row:SetPoint("TOPLEFT", 12, -76 - (index - 1) * UI.SIZES.row)
		row:SetPoint("RIGHT", -12, 0)
		row.label = UI.Text(row, "GameFontHighlight", C.text)
		row.label:SetPoint("LEFT", 12, 0)
		row.label:SetText(entry[1])
		row:SetScript("OnClick", function()
			state.unsaved.at = index
			EditMode.Pad("bottom")
		end)
		unsaved.rows[index] = row
	end
	unsaved:SetSize(450, 76 + #UNSAVED * UI.SIZES.row + 12)
	unsaved:Hide()
	overlay.unsaved = unsaved

	-- (Over every piece's box, solid, in the window's frame with the glow, since it has the pad;
	-- rows a full row apart and the help under them: the author, 11 Dec, it was buried under the boxes
	-- and see-through.)
	local options = EditMode.PanelFrame("edit.options", OPTIONS_W)
	options:SetPoint("RIGHT", -40, 0)
	overlay.options = options

	overlay:SetScript("OnGamePadButtonDown", function(self, key)
		UI.PassKey(self, false)
		EditMode.Pad(UI.KeySpot(key))
	end)
	overlay:SetScript("OnGamePadStick", function(_, stick, x, y, len)
		EditMode.Stick(stick, x, y, len)
	end)
	overlay:SetScript("OnUpdate", function(_, elapsed)
		EditMode.Update(elapsed)
	end)
	overlay:EnableKeyboard(true)
	overlay:SetScript("OnKeyDown", function(self, key)
		local escape = key == "ESCAPE"
		UI.PassKey(self, not escape)
		if escape then
			EditMode.Pad("right") -- (as B: with changes made it asks first)
		end
	end)
	UI.AddRoot(overlay, true)
end

-- (Gamepad mode off and a fight refuse it in the owner, and the owner hides FamiliarPad's window as it
-- opens: Core/Lifecycle.lua, part.Screen. Edit Mode brings the window back itself, in Close: where to
-- comes with it, a page's own row or the Settings round trip.)
local screen
function EditMode.Enter()
	local opened = screen.Open()
	if opened and screen.hidWindow then
		EditMode.reopen = true
	end
	return opened
end
-- host: the room inside the bar (Customize Bar, UI/BarBuilder.lua), while Edit Mode is in it (EditMode.Inside).
-- It brings the pieces (Pieces(): its own and the screen's other pieces; Owns(piece) tells its own) and has the
-- first say on every press (Pad(spot) -> true when it took it), the head (Title, Whose, Line), the prompts
-- while nothing is in hand (Hints), whether its own panel has the pad (Busy), a piece put down (PutDown) and
-- going out (Closed). Picking, moving, nudging, sizing, snapping, the grid and the boxes are Edit Mode's own.
local function EnterNow()
	if state then
		return false
	end
	EditMode.Look(false) -- (the first launch's read-only look gives way to the real thing)
	if not overlay then
		Make()
	end
	state = { pieces = ns.PiecesInUse(), boxes = {}, places = {}, before = {}, moved = {},
		locked = {}, changes = 0, stick = { 0, 0, 0 }, aim = { 0, 0, 0 }, wait = 0 }
	for id, locked in pairs(ns.db.layout.locked) do
		state.locked[id] = locked
	end
	for _, box in ipairs(overlay.boxList or {}) do
		box:Hide()
		box.ghost:Hide()
	end
	overlay.boxList = overlay.boxList or {}
	for index, piece in ipairs(state.pieces) do
		local box = overlay.boxList[index] or Box(piece)
		overlay.boxList[index] = box
		box.piece = piece
		box:EnableMouse(false)
		box:EnableMouseWheel(false)
		box:Show()
		state.boxes[piece] = box
		state.places[piece] = { piece:Get() }
		state.before[piece] = Remember(piece)
	end
	state.at = state.pieces[1]
	-- (Pieces that show only while held, the rings and the Main Menu, are held open under their
	-- boxes as a live preview while picked: PaintAll, ShowPreviews.)
	overlay:Show()
	if not overlay.fitWatched then
		-- (A new resolution or UI scale while it shows: the grid, the head and the boxes again.)
		overlay.fitWatched = true
		UI.FitWatch(overlay, function()
			if not state then
				return
			end
			Grid()
			PaintAll()
			Hints()
			if state.options then
				PaintOptions()
			end
			if state.unsaved then
				PaintUnsaved()
			end
		end)
	end
	Grid()
	Say("")
	PaintAll()
	Hints()
	ns.Log("ui", "edit: open with %d pieces", #state.pieces)
	return true
end
-- Into the bar: the host's pieces and the screen's others, Edit Mode open around them (Customize Bar's
-- part.Screen Open calls this, once Edit Mode is open). Whatever was in hand is put down first.
function EditMode.Inside(host)
	if not state or state.host or state.unsaved then
		return false
	end
	if state.held then
		PutDown(false)
	end
	state.options = nil
	overlay.options:Hide()
	if UI.EditPanel then
		UI.EditPanel.Hide()
	end
	state.host = host
	EditMode.RefreshPieces()
	for _, piece in ipairs(state.pieces) do
		if Owned(piece) then
			state.at = piece -- (the bar's first piece, not the map)
			break
		end
	end
	PaintAll()
	Hints()
	ns.Log("ui", "edit: inside the bar for %s, %d pieces", host.name, #state.pieces)
	return true
end

-- Back out of the bar to Edit Mode: the host says goodbye (Closed), its pieces go, the pointer is on the bar.
local function GoOut()
	local host = state and state.host
	if not host then
		return
	end
	if state.held then
		PutDown(false) -- (a piece in hand stays where it is: Customize Bar keeps what was done)
	end
	state.options = nil
	overlay.options:Hide()
	HideGuides()
	local own = {}
	for _, piece in ipairs(state.pieces) do
		if Owned(piece) then
			own[piece] = true
		end
	end
	state.host = nil
	if host.Closed then
		host.Closed()
	end
	if not state then
		return
	end
	Say("") -- (Customize Bar's last words stay inside the bar)
	for piece in pairs(own) do
		state.moved[piece], state.places[piece] = nil, nil
	end
	EditMode.RefreshPieces()
	for _, piece in ipairs(state.pieces) do
		if piece.id == "bar" then
			state.at = piece
			state.places[piece] = { piece:Get() }
		end
	end
	PaintAll()
	Hints()
	ns.Log("ui", "edit: out of the bar")
end
EditMode.Outside = function() if state and state.host then GoOut() end end

-- The first launch's Edit Mode page (UI/SetupPages.lua; the author, 16 Dec, "show Edit Mode live"): every
-- piece's box and name, drawn by Edit Mode's own Box and Paint, over the real screen. Read only: no key,
-- no mouse, nothing picked, nothing moves, no unsaved box. Off (or Edit Mode itself opening) takes it away.
local look, lookState
function EditMode.Look(on)
	if on and (state or InCombatLockdown()) then
		on = false
	end
	if not on then
		if look then
			look:Hide()
		end
		lookState = nil
		return false
	end
	if not look then
		look = CreateFrame("Frame", nil, ns.Layer)
		UI.Sized(look)
		UI.Name(look, "edit.look", "overlay")
		look:SetAllPoints(UIParent)
		look:SetFrameStrata("HIGH")
		look:EnableMouse(false)
		look.boxList = {}
	end
	lookState = { pieces = ns.PiecesInUse(), boxes = {}, places = {} }
	for _, box in ipairs(look.boxList) do
		box:Hide()
		box.ghost:Hide()
	end
	for index, piece in ipairs(lookState.pieces) do
		local box = look.boxList[index] or Box(piece, look)
		look.boxList[index] = box
		box.piece = piece
		box:EnableMouse(false)
		box:Show()
		lookState.boxes[piece] = box
		lookState.places[piece] = { piece:Get() }
	end
	look:Show()
	for _, box in pairs(lookState.boxes) do
		Paint(box, lookState, look)
	end
	SpreadNames(lookState)
	ns.Log("ui", "edit: look with %d pieces (read only)", #lookState.pieces)
	return #lookState.pieces > 0
end
function EditMode.LookFrame()
	return look and look:IsShown() and look or nil
end
function EditMode.LookPieces()
	return lookState and lookState.pieces or nil
end

function EditMode.IsOpen()
	return overlay and overlay:IsShown() and state ~= nil or false
end
-- Whether Edit Mode is inside the bar for that host now (Customize Bar's own IsOpen).
function EditMode.Hosting(host)
	return overlay and overlay:IsShown() and state and state.host == host or false
end

local function Close()
	if state and state.host then
		GoOut() -- (Customize Bar keeps its changes as it goes)
	end
	if UI.EditPanel then
		UI.EditPanel.Hide()
	end
	for _, piece in ipairs(state and state.pieces or {}) do
		if piece.Preview then
			piece.Preview(false)
		end
		if piece.scale and piece.scale.Forget then
			piece.scale.Forget() -- (the next visit reads the size from the game's layout again)
		end
		if piece.dims then
			piece.dims.Forget()
		end
	end
	overlay.options:Hide()
	overlay.unsaved:Hide()
	overlay:Hide()
	local goTo = state and state.goTo
	state = nil
	if goTo then
		EditMode.reopen = nil
		if goTo.open then
			return goTo.open()
		end
		return EditMode.OpenSettings(goTo)
	end
	if EditMode.reopen and UI.Open then
		local back = EditMode.reopen
		EditMode.reopen = nil
		-- (Back where it was opened from: a page's own row, Interface › Bags say; else Edit Mode's page.)
		if type(back) == "table" then
			UI.Open(back[1], back[2])
		else
			UI.Open("Edit Mode")
		end
	end
end

function EditMode.Save()
	state.unsaved = nil
	overlay.unsaved:Hide()
	local moves = {}
	for piece in pairs(state.moved) do
		if piece.game then
			local setting, value
			if piece.scale and piece.scale.Saved then
				setting, value = piece.scale.Saved()
			end
			table.insert(moves, { piece:Frame(), state.places[piece][1], state.places[piece][2], setting, value,
				piece.dims and piece.dims.Saved() or nil })
		elseif piece.id == "bar" then
			-- (FamiliarPad's bar is the game's bar drawn again: the game's goes to the same place, so
			-- its flyouts open there too.)
			local game = ns.Game.Bar()
			if game and game.system ~= nil then
				table.insert(moves, { game, state.places[piece][1], state.places[piece][2] })
			end
		end
	end
	local name, why = nil, nil
	if #moves > 0 then
		name, why = ns.SaveGameLayout(moves)
		if not name then
			ns.Print("The game's pieces weren't saved (%s).", why)
		end
	end
	if name and ns.Layouts then
		ns.Layouts.Adopt(name) -- (FamiliarPad's places as saved belong to that layout)
	end
	ns.Log("ui", "edit: saved, %d changes%s", state.changes, name and (", game layout " .. name) or "")
	if name then
		ns.Print("Saved. The game's pieces are in the game's Edit Mode layout \"%s\".", name)
	end
	Close()
end

function PaintUnsaved()
	local box = overlay.unsaved
	UI.Fit(box, "edit.unsaved", box:GetWidth(), box:GetHeight())
	box:SetShown(state.unsaved ~= nil)
	for index, row in ipairs(box.rows) do
		UI.ListRowOn(row, state.unsaved ~= nil and state.unsaved.at == index)
	end
end

-- force: leave without asking (a fight starting, or Exit chosen).
function EditMode.Leave(force)
	if not state then
		return
	end
	if state.host then
		GoOut() -- (out of the bar first: the question, if any, is about the screen's pieces)
		if not state then
			return
		end
	end
	if state.changes > 0 and not force then
		-- (A piece in hand goes back down where it is first: the question is about all of it.)
		state.options = nil
		overlay.options:Hide()
		state.unsaved = { at = 1 }
		PaintUnsaved()
		Hints()
		ns.Log("ui", "edit: leaving with %d changes, asked", state.changes)
		return
	end
	state.unsaved = nil
	overlay.unsaved:Hide()
	PutAllBack()
	ns.Log("ui", "edit: left without saving")
	Close()
end

---------------------------------------------------------------------------
-- The pad.

local function OptionsPad(spot)
	local options = state.options
	local row = options.rows[options.at]
	if spot == "up" or spot == "down" then
		options.at = (options.at - 1 + (spot == "down" and 1 or -1)) % #options.rows + 1
	elseif spot == "dleft" or spot == "dright" then
		row.change(spot == "dright" and 1 or -1)
	elseif spot == "lb" or spot == "rb" then
		row.change(spot == "rb" and 10 or -10)
	elseif spot == "bottom" and row.go then
		return row.go()
	elseif spot == "right" or spot == "left" then
		state.options = nil
		overlay.options:Hide()
		Hints()
	end
	if not state then
		return
	end
	PaintAll()
	if state.options then PaintOptions() end
end

function EditMode.Pad(spot)
	if not state then
		return
	end
	ns.Log("input", "edit %s", spot)
	if state.unsaved then
		local ask = state.unsaved
		if spot == "up" or spot == "down" then
			ask.at = math.max(1, math.min(#UNSAVED, ask.at + (spot == "down" and 1 or -1)))
			PaintUnsaved()
			return
		end
		local choice = spot == "bottom" and UNSAVED[ask.at][2] or spot == "right" and "cancel" or nil
		if choice == "save" then
			EditMode.Save()
		elseif choice == "exit" then
			EditMode.Leave(true)
		elseif choice == "cancel" then
			state.unsaved = nil
			state.goTo = nil -- (Settings asked for, then Cancel: stays in Edit Mode)
			PaintUnsaved()
			Hints()
		end
		return
	end
	if state.host and state.host.Pad(spot, state) then
		return
	end
	if state.options then
		return OptionsPad(spot)
	end
	if UI.EditPanel and UI.EditPanel.Shown() then
		return UI.EditPanel.Pad(spot)
	end
	if state.held then
		local piece = state.held
		if DIRECTION[spot] then
			EditMode.MoveBy(DIRECTION[spot][1], DIRECTION[spot][2], true)
		elseif spot == "lt" or spot == "rt" then
			local step = state.held and state.held.scale and state.held.scale.step or SCALE_STEP
			EditMode.Resize(spot == "rt" and step or -step)
		elseif spot == "bottom" then
			PutDown(false)
		elseif spot == "right" then
			PutDown(true)
		elseif spot == "left" then
			state.options = { rows = OptionRows(piece), at = 1 }
			PaintOptions()
			Hints()
		elseif spot == "lb" then
			EditMode.TogglePrompts()
		elseif spot == "l3" then
			ns.db.layout.snap = not ns.db.layout.snap
			PaintAll()
		elseif spot == "r3" then
			ns.db.layout.grid = not ns.db.layout.grid
			Grid()
			PaintAll()
		end
		return
	end
	local piece = state.at
	if DIRECTION[spot] then
		Jump(DIRECTION[spot][1], DIRECTION[spot][2])
	elseif spot == "bottom" then
		PickUp()
	elseif spot == "left" then
		UI.EditPanel.Open()
	elseif spot == "lb" then
		EditMode.TogglePrompts()
	elseif spot == "rb" and piece and piece.id == "bar" and UI.BarBuilder then
		UI.BarBuilder.Open()
	elseif spot == "top" and piece then
		if piece.own then
			piece:Reset()
			state.places[piece] = { piece:Get() }
		elseif state.moved[piece] then
			local frame = piece:Frame()
			frame:ClearAllPoints()
			for _, point in ipairs(state.before[piece].points) do
				frame:SetPoint(unpack(point))
			end
			state.moved[piece] = nil
			state.places[piece] = { piece:Get() }
		end
		state.changes = state.changes + 1
		PaintAll()
	elseif spot == "view" then
		for index, other in ipairs(state.pieces) do
			if other == piece then
				state.at = state.pieces[index % #state.pieces + 1]
				break
			end
		end
		PaintAll()
		Hints()
	elseif spot == "l3" then
		ns.db.layout.snap = not ns.db.layout.snap
		PaintAll()
	elseif spot == "r3" then
		ns.db.layout.grid = not ns.db.layout.grid
		Grid()
		PaintAll()
	elseif spot == "right" or spot == "menu" then
		EditMode.Leave()
	end
end

-- The sticks: the left slides a held piece; the right (or the left, while nothing is held)
-- jumps to the next piece that way.
function EditMode.Stick(stick, x, y, len)
	if not state then
		return
	end
	local left = stick == "Left" or stick == "Movement"
	if left then
		state.stick = { x or 0, y or 0, len or 0 }
	end
	if not left or not state.held then
		state.aim = { x or 0, y or 0, len or 0 }
	end
end

-- The pointer from the middle of the screen, in the overlay's units (the pieces' places are).
function EditMode.Cursor()
	local x, y = GetCursorPosition()
	local scale = UIParent:GetEffectiveScale() or 1
	return x / scale - UIParent:GetWidth() / 2, y / scale - UIParent:GetHeight() / 2
end

-- The mouse on a piece's box (a hosting screen that asks for it): a left press picks it up and it follows
-- the pointer until let go (a click with no move just picks it); the wheel sizes it; a right click asks the
-- host for its Settings, as Square does.
function EditMode.MouseOn(piece, what, which)
	local host = state and state.host
	if not (host and host.mouse and piece) or host.Busy(state) then
		return
	end
	if what == "down" and which == "LeftButton" then
		if state.held and state.held ~= piece then
			PutDown(false)
		end
		state.at = piece
		if not state.held then
			PickUp()
		end
		if state.held == piece then
			local x, y = EditMode.Cursor()
			state.drag = { cx = x, cy = y, lx = x, ly = y }
		end
		PaintAll()
		Hints()
	elseif what == "up" and which == "LeftButton" then
		if state.drag and state.held then
			state.drag = nil
			PutDown(false)
		end
	elseif what == "up" and which == "RightButton" then
		if state.held then
			PutDown(false)
		end
		state.at = piece
		PaintAll()
		host.Pad("left", state)
	elseif what == "wheel" and piece.scale then
		local hand = state.held == piece
		state.at = piece
		if not hand then
			if state.held then
				PutDown(false)
			end
			PickUp()
		end
		local step = piece.scale.step or SCALE_STEP
		EditMode.Resize((which or 0) > 0 and step or -step)
		if not hand then
			PutDown(false)
		end
	end
end

function EditMode.Update(elapsed)
	if not state then
		return
	end
	state.wait = math.max(0, state.wait - elapsed)
	if state.drag and state.held then
		local x, y = EditMode.Cursor()
		local drag = state.drag
		if x ~= drag.cx or y ~= drag.cy then
			drag.moved = true
			drag.cx, drag.cy = x, y
			EditMode.MoveBy(x - drag.lx, y - drag.ly)
			drag.lx, drag.ly = x, y
		end
		return
	end
	if state.panel or (state.host and state.host.Busy(state)) then
		return -- (the panel has the pad: the sticks move nothing behind it)
	end
	if state.held then
		-- (With its Settings open the D-pad has the rows, so the right stick slides the piece: the left
		-- still does with Settings shut. The author, 18 Dec.)
		local held = state.options and state.aim or state.stick
		local x, y, len = held[1], held[2], held[3]
		if len > STICK_DEAD then
			local speed = (SLIDE[ns.db.layout.speed] or SLIDE.normal) * ((len - STICK_DEAD) / (1 - STICK_DEAD)) * elapsed / len
			EditMode.MoveBy(x * speed, y * speed)
		end
	elseif not state.held then
		local x, y, len = state.aim[1], state.aim[2], state.aim[3]
		if len >= JUMP_STICK and state.wait == 0 then
			state.wait = JUMP_WAIT
			Jump(x / len, y / len)
		elseif len < STICK_DEAD then
			state.wait = 0
		end
	end
end

-- The owner's close: a fight starting (the event comes before the lockdown) or Gamepad mode off.
-- Nothing is saved, and the window stays shut.
local function CloseBy(why)
	if why == "fight" then
		ns.Print("Edit Mode closed: a fight started. Nothing was saved.")
	end
	EditMode.reopen = nil
	if state then
		state.goTo = nil
	end
	EditMode.Leave(true)
end
screen = part.Screen({ name = "Edit Mode", Open = EnterNow, Close = CloseBy, IsOpen = EditMode.IsOpen,
	overWindow = "hide" })

-- L1: the head and its prompts hidden or shown, remembered (the author, 12 Dec 1:57 PM). The unsaved
-- box and Options show them whatever this says: their prompts are how to answer.
function EditMode.TogglePrompts()
	ns.db.layout.prompts = ns.db.layout.prompts == false
	ns.Log("ui", "edit: prompts %s", ns.db.layout.prompts and "shown" or "hidden")
	overlay.headKey = nil
	PlaceHead()
end

-- All Settings on a held piece: its settings in FamiliarPad's window. With changes made the game's
-- unsaved box asks first (Save and Exit, Exit: then the settings; Cancel: stays). Back on that page
-- comes back here with the piece picked (UI.returnTo, UI/Shell.lua).
function EditMode.GoToSettings(piece)
	local where = SettingsOf(piece)
	if not (state and where) or state.held then
		return false
	end
	state.goTo = { where = where, id = piece.id, reopen = EditMode.reopen }
	EditMode.reopen = nil
	ns.Log("ui", "edit: settings of %s (%s)", piece.id, where.words)
	EditMode.Leave()
	if state and state.unsaved and state.goTo then
		EditMode.reopen = state.goTo.reopen -- (asked; Cancel leaves it as it was)
	end
	return true
end

-- The window on that piece's page, its first row for the piece picked (Search's way), and Back
-- there coming back to Edit Mode on the same piece.
function EditMode.OpenSettings(goTo)
	local where = goTo.where
	if where.open then
		where.open()
	elseif UI.Open then
		UI.Open(where[1], where[2])
	end
	local page = ns.ScreenIsOpen("Window") and UI.CurrentPage and UI.CurrentPage()
	if not page then
		return
	end
	if where.row then
		for _, row in ipairs(page.rows or {}) do
			if where.row(row) then
				page.selected = row.index
				break
			end
		end
	end
	UI.returnTo = { page = page, label = "Edit Mode", go = function()
		if EditMode.Enter() then
			EditMode.reopen = goTo.reopen -- (leaving Edit Mode later goes where it first came from)
			EditMode.Focus(goTo.id)
		end
	end }
	UI.ShowPage(page)
end

-- Puts the selection on one piece (the page's piece rows open Edit Mode on theirs).
function EditMode.Focus(id)
	for _, piece in ipairs(state and state.pieces or {}) do
		if piece.id == id then
			state.at = piece
			PaintAll()
			Hints()
		end
	end
end

function EditMode.Overlay()
	return overlay
end

function EditMode.State()
	return state
end

part.Command("edit", function()
	EditMode.Enter()
end, "open Edit Mode")

---------------------------------------------------------------------------
-- For the panel (UI/EditPanel.lua): the changes made, the pieces again after a tick, the places
-- again after the layout changed, the grid and the head.

function EditMode.Changes()
	return state and state.changes or 0
end

-- The pieces again (a tick changed): a box for each one ticked, none for one unticked. What was
-- moved stays moved until Save and Exit or Exit, ticked or not.
function EditMode.RefreshPieces()
	if not state then
		return
	end
	local keep = {}
	for _, piece in ipairs(state.pieces) do
		keep[piece] = true
	end
	state.pieces = state.host and state.host.Pieces() or ns.PiecesInUse()
	local shown = {}
	for _, piece in ipairs(state.pieces) do
		shown[piece] = true
		if not state.boxes[piece] then
			local index = #overlay.boxList + 1
			for at, box in ipairs(overlay.boxList) do
				if not box:IsShown() then
					index = at
					break
				end
			end
			local box = overlay.boxList[index] or Box(piece)
			overlay.boxList[index] = box
			box.piece = piece
			state.boxes[piece] = box
		end
		-- (The mouse works inside the bar, on every piece there; Edit Mode itself is the pad's.)
		local mouse = state.host ~= nil and state.host.mouse == true
		state.boxes[piece]:EnableMouse(mouse)
		state.boxes[piece]:EnableMouseWheel(mouse)
		state.boxes[piece]:Show()
		if not state.places[piece] then
			state.places[piece] = { piece:Get() }
		end
		if not Owned(piece) then
			state.before[piece] = state.before[piece] or Remember(piece)
		end
	end
	for piece in pairs(keep) do
		if not shown[piece] then
			local box = state.boxes[piece]
			if piece.Preview and state.preview and state.preview[piece] then
				piece.Preview(false)
				state.preview[piece] = false
			end
			box:Hide()
			box.ghost:Hide()
			state.boxes[piece] = nil
		end
	end
	if not shown[state.at] then
		state.at = state.pieces[1]
	end
	PaintAll()
	Hints()
end

-- The layout changed: every change made is put back first (the panel asks), then each piece's
-- place is read again from where it now sits.
function EditMode.PutBackAll()
	if not state then
		return
	end
	PutAllBack()
	state.moved, state.changes = {}, 0
end
function EditMode.Reread()
	if not state then
		return
	end
	for _, piece in ipairs(state.pieces) do
		if piece ~= state.held then
			state.places[piece] = { piece:Get() }
			if state.changes == 0 and not Owned(piece) then
				state.before[piece] = Remember(piece) -- (what Exit puts back: as it is now)
			end
		end
	end
	PaintAll()
end

function EditMode.Grid()
	if state then
		Grid()
		PaintAll()
	end
end

-- While the panel shows, the head and its prompts give way to it (it has its own hint row).
function EditMode.PanelShown(on)
	if not state then
		return
	end
	state.panel = on and true or nil
	overlay.headKey = nil
	PlaceHead()
	if not on then
		Hints()
	end
end
