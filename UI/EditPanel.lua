-- Edit Mode's panel (Square with nothing picked up; docs/SPEC.md "Edit Mode panel and Layouts", board
-- EditModePanel): the game's HUD Edit Mode panel made for the pad. Layout, Show Grid with Grid Size,
-- Snap to Elements, then the pieces to show, in the game's groups and words (Core/PieceGroups.lua) and
-- FamiliarPad's own. Down the left of the screen over the head, which gives way to it; its own hint
-- row under it.
--   D-pad: up / down a row, left / right a column (Grid Size: left / right change it) · A ticks, or
--   opens the layouts · LB / RB the group before or after · B or Square back to Edit Mode.
--   The layouts list: up / down, A picks (a layout to switch to, or New Layout, Copy Layout,
--   Rename Layout, Delete Layout), B back. Switching with changes made, and Delete, ask first in the
--   panel: A yes, B no.
-- Nothing here calls the game's Edit Mode window: the layouts are C_EditMode's (Core/Layouts.lua).

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local EditPanel = {}
UI.EditPanel = EditPanel
local part = ns.Part("EditPanel")
local Layouts = ns.Layouts

local W, PAD, LIST_ROW, LIST_INSET = 500, 18, 28, 18
local ROW, HEAD_ROW, LAYOUT_ROW = UI.SIZES.smallRow, UI.SIZES.smallRow, UI.SIZES.row -- (heights the layout check knows)
local CELL_GAP = 6
local GRID_MIN, GRID_MAX, GRID_STEP = 20, 100, 10 -- (Edit Mode page's Grid Size: UI/Pages/EditMode.lua)
local CHECK, CHECKED = "Interface\\Buttons\\UI-CheckBox-Up", "Interface\\Buttons\\UI-CheckBox-Check"
local LIST_MARK = "common-dropdown-icon-radialtick-yellow"
local CANCEL = ns.GameText("CANCEL", "Cancel")

local panel
local st -- while it shows: { rows, at, col, list = { entries, at } or nil, ask = { text, yes, yesWords } or nil }

local function Glyph(spot)
	return "{" .. spot .. "}"
end

---------------------------------------------------------------------------
-- What it shows.

local function Rows()
	local rows = {}
	table.insert(rows, { kind = "layout", cells = 1 })
	table.insert(rows, { kind = "grid", cells = 2 })
	table.insert(rows, { kind = "snap", cells = 1 })
	for _, group in ipairs(ns.PieceGroupsNow()) do
		table.insert(rows, { kind = "head", words = group.words, group = group.key })
		for index = 1, #group.items, 2 do
			table.insert(rows, { kind = "items", group = group.key, cells = group.items[index + 1] and 2 or 1,
				items = { group.items[index], group.items[index + 1] } })
		end
	end
	return rows
end

local function Make()
	panel = CreateFrame("Frame", nil, UI.EditMode.Overlay())
	UI.Name(panel, "edit.panel")
	panel:SetWidth(W)
	panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 24, -14)
	panel:SetFrameLevel(UI.EditMode.Overlay():GetFrameLevel() + 80)
	UI.Background(panel, { C.window[1], C.window[2], C.window[3], 1 })
	UI.GameFrame(panel)
	if UI.HasArt("gamepad-uiframemetal-focus") then
		local glow = panel:CreateTexture(nil, "BACKGROUND", nil, -8)
		glow:SetAtlas("gamepad-uiframemetal-focus")
		glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
	end
	local band = CreateFrame("Frame", nil, panel)
	band:SetAllPoints()
	band:SetFrameLevel(panel:GetFrameLevel() + 25)
	panel.title = UI.BandTitle(UI.Text(band, "GameFontNormalLarge", C.title))
	panel.title:SetPoint("CENTER", panel, "TOP", 0, -UI.FRAME.top / 2)
	panel.title:SetText("Edit Mode")
	panel.lines = {}
	panel.note = UI.Text(panel, "GameFontHighlightSmall", C.muted)
	panel.note:SetWidth(W - 2 * PAD)
	panel.note:SetJustifyH("LEFT")
	-- (Its prompts hang under it, from the overlay as Edit Mode's own tab does: not inside the frame.)
	panel.tab = UI.HintRow.New(UI.EditMode.Overlay(), "edit.panel.tab")
	panel.tab:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", 0, 0)
	panel.tab:SetFrameLevel(panel:GetFrameLevel())
	panel.tab:Hide()
	-- The layouts: the choice list's look (UI/Rows.lua): the game's small box with its diamond frame
	-- and the gold glow, the layout in use marked with the game's dropdown mark.
	local list = CreateFrame("Frame", nil, panel)
	UI.Name(list, "edit.panel.list")
	list:SetFrameLevel(panel:GetFrameLevel() + 40)
	UI.Background(list, C.window)
	UI.GameFrame(list, "Dialog")
	if UI.HasArt("gamepad-uiframediamondmetal-focus-small") then
		local glow = list:CreateTexture(nil, "BACKGROUND", nil, -8)
		glow:SetAtlas("gamepad-uiframediamondmetal-focus-small")
		glow:SetPoint("TOPLEFT", -10, 10)
		glow:SetPoint("BOTTOMRIGHT", 10, -10)
	end
	list:SetWidth(280)
	list.lines = {}
	list:Hide()
	panel.list = list
	panel:Hide()
end

-- One row's line: a frame with its parts, made once and reused.
local function Line(index)
	local line = panel.lines[index]
	if line then
		return line
	end
	line = CreateFrame("Frame", nil, panel)
	UI.Name(line, "edit.panel.row")
	line.cells = {}
	for col = 1, 2 do
		local cell = UI.ListRow(line, "edit.panel.cell", ROW)
		cell.check = cell:CreateTexture(nil, "ARTWORK")
		cell.check:SetTexture(CHECK)
		cell.check:SetSize(24, 24)
		cell.check:SetPoint("LEFT", 2, 0)
		cell.tick = cell:CreateTexture(nil, "OVERLAY")
		cell.tick:SetTexture(CHECKED)
		cell.tick:SetAllPoints(cell.check)
		cell.text = UI.Text(cell, "GameFontHighlight", C.text)
		cell.text:SetPoint("LEFT", 30, 0)
		cell.text:SetPoint("RIGHT", -4, 0)
		cell.text:SetJustifyH("LEFT")
		cell.text:SetWordWrap(false)
		cell.box = UI.Fill(cell:CreateTexture(nil, "ARTWORK"), C.box)
		cell.box:SetHeight(ROW - 2)
		cell.value = UI.Text(cell, "GameFontHighlight", C.text)
		cell.value:SetPoint("CENTER", cell.box, "CENTER")
		cell.less = UI.Text(cell, "GameFontHighlight", C.title)
		cell.less:SetPoint("RIGHT", cell.box, "LEFT", -4, 0)
		cell.less:SetText("‹")
		cell.more = UI.Text(cell, "GameFontHighlight", C.title)
		cell.more:SetPoint("LEFT", cell.box, "RIGHT", 4, 0)
		cell.more:SetText("›")
		UI.Mouse.Click(cell, function()
			if not st or st.ask or st.list then
				return -- (a question or the list has the click: never a yes by a click elsewhere)
			end
			st.at, st.col = line.rowIndex, col
			EditPanel.Pad("bottom")
		end)
		line.cells[col] = cell
	end
	line.head = UI.Text(line, "GameFontNormalLarge", C.title)
	line.head:SetPoint("BOTTOMLEFT", 0, 4)
	line.rule = UI.Fill(line:CreateTexture(nil, "ARTWORK"), C.line or C.edge)
	line.rule:SetPoint("TOPLEFT")
	line.rule:SetPoint("TOPRIGHT")
	line.rule:SetHeight(1)
	panel.lines[index] = line
	return line
end

local function Cell(cell, kind)
	cell.check:SetShown(kind == "check")
	cell.tick:SetShown(false)
	cell.box:SetShown(kind == "box" or kind == "choice")
	cell.value:SetShown(kind == "box" or kind == "choice")
	cell.less:SetShown(kind == "choice")
	cell.more:SetShown(kind == "choice")
	cell.text:ClearAllPoints()
	cell.text:SetPoint("LEFT", kind == "check" and 30 or 6, 0)
	cell.text:SetPoint("RIGHT", -4, 0)
end

local function Paint()
	local inUse = Layouts.InUse()
	local half = (W - 2 * PAD) / 2
	local y = -UI.FRAME.top - 10
	for _, line in ipairs(panel.lines) do
		line:Hide()
	end
	for index, row in ipairs(st.rows) do
		local line = Line(index)
		line.rowIndex = index
		local tall = row.kind == "head" and HEAD_ROW or (row.kind == "layout" and LAYOUT_ROW or ROW)
		line:ClearAllPoints()
		line:SetPoint("TOPLEFT", PAD, y)
		line:SetPoint("TOPRIGHT", -PAD, y)
		line:SetHeight(tall)
		line:Show()
		line.head:SetShown(row.kind == "head")
		line.rule:SetShown(row.kind == "head")
		for col, cell in ipairs(line.cells) do
			cell:ClearAllPoints()
			cell:SetHeight(ROW)
			local used = row.cells and col <= row.cells
			cell:SetShown(used and true or false)
			if used then
				local wide = (row.cells == 1 and row.kind ~= "items") and (W - 2 * PAD) or half - CELL_GAP
				cell:SetPoint("LEFT", line, "LEFT", (col - 1) * half, 0)
				cell:SetWidth(wide)
				UI.ListRowOn(cell, st.at == index and st.col == col and not st.list and not st.ask)
			end
		end
		local a, b = line.cells[1], line.cells[2]
		if row.kind == "head" then
			line.head:SetText(row.words)
		elseif row.kind == "layout" then
			Cell(a, "box")
			-- (A Screen Layout: the game's layout and what FamiliarPad keeps with it, Core/ScreenLayouts.lua.)
			a.text:SetText("Screen Layout:")
			a.text:SetTextColor(C.title[1], C.title[2], C.title[3], 1)
			a.box:ClearAllPoints()
			a.box:SetPoint("LEFT", 124, 0)
			a.box:SetWidth(192)
			a.value:SetText(inUse and inUse.name or "?")
		elseif row.kind == "grid" then
			Cell(a, "check")
			a.text:SetText(ns.GameText("HUD_EDIT_MODE_SHOW_GRID", "Show Grid"))
			a.text:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
			a.tick:SetShown(ns.db.layout.grid and true or false)
			Cell(b, "choice")
			b.text:SetText("")
			b.box:ClearAllPoints()
			b.box:SetPoint("CENTER")
			b.box:SetWidth(half - 60)
			b.value:SetText(("Grid Size: %d"):format(ns.db.layout.gridSize or 40))
		elseif row.kind == "snap" then
			Cell(a, "check")
			a.text:SetText(ns.GameText("HUD_EDIT_MODE_ENABLE_SNAP", "Snap to Elements"))
			a.text:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
			a.tick:SetShown(ns.db.layout.snap and true or false)
		else
			for col = 1, row.cells do
				local cell, item = line.cells[col], row.items[col]
				Cell(cell, "check")
				cell.text:SetText(item.words)
				cell.text:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
				cell.tick:SetShown(item.on and true or false)
			end
		end
		y = y - tall - (row.kind == "layout" and 4 or 0)
	end
	panel.note:ClearAllPoints()
	panel.note:SetPoint("TOPLEFT", PAD, y - 6)
	if st.ask or (st.said and st.refused) then
		panel.note:SetText(st.ask and st.ask.text or st.said)
		panel.note:SetTextColor(C.yellow[1], C.yellow[2], C.yellow[3], 1)
	else
		panel.note:SetText(st.said or "Ticked: shown to move, even while hidden. Player Frame, Minimap, Action Bars and Chat always show.")
		panel.note:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
	end
	local height = -y + 6 + math.ceil(panel.note:GetStringHeight()) + 12
	panel:SetHeight(height)
	-- The layouts list, under the Layout row.
	local list = panel.list
	if st.list then
		for _, line in ipairs(list.lines) do
			line:Hide()
		end
		local ly = -LIST_INSET -- (clear of the Dialog frame's thick border, top and bottom)
		for index, entry in ipairs(st.list.entries) do
			local line = list.lines[index]
			if not line then
				line = UI.ListRow(list, "edit.panel.list.row", LIST_ROW)
				line.mark = line:CreateTexture(nil, "ARTWORK")
				line.mark:SetSize(12, 12)
				line.mark:SetPoint("LEFT", 10, 0)
				if UI.HasArt(LIST_MARK) then
					line.mark:SetAtlas(LIST_MARK)
				else
					UI.Fill(line.mark, C.title)
				end
				line.text = UI.Text(line, "GameFontHighlight", C.text)
				line.text:SetPoint("LEFT", 28, 0)
				line.text:SetPoint("RIGHT", -8, 0)
				line.text:SetJustifyH("LEFT")
				line.text:SetWordWrap(false)
				line.rule = UI.Fill(line:CreateTexture(nil, "ARTWORK"), C.line or C.edge)
				line.rule:SetPoint("TOPLEFT", 6, 3)
				line.rule:SetPoint("TOPRIGHT", -6, 3)
				line.rule:SetHeight(1)
				UI.Mouse.Click(line, function()
					st.list.at = index
					EditPanel.Pad("bottom")
				end)
				list.lines[index] = line
			end
			line:ClearAllPoints()
			local gap = entry.first and 6 or 0
			ly = ly - gap
			line:SetPoint("TOPLEFT", LIST_INSET - 4, ly)
			line:SetPoint("TOPRIGHT", -(LIST_INSET - 4), ly)
			line.rule:SetShown(entry.first and true or false)
			line.mark:SetShown(entry.inUse and true or false)
			line.text:SetText(entry.words)
			local color = entry.off and C.muted or C.text
			line.text:SetTextColor(color[1], color[2], color[3], 1)
			UI.ListRowOn(line, index == st.list.at)
			line:Show()
			ly = ly - LIST_ROW
		end
		list:SetHeight(-ly + LIST_INSET)
		list:ClearAllPoints()
		list:SetPoint("TOPLEFT", panel.lines[1], "BOTTOMLEFT", 90, -2)
		list:Show()
	else
		list:Hide()
	end
	-- Its prompts.
	local hints
	if st.ask then
		hints = { { "bottom", st.ask.yesWords }, { "right", CANCEL } }
	elseif st.list then
		hints = { { "bottom", "Choose" }, { "dpadud", "Move" }, { "right", "Back" } }
	else
		local row = st.rows[st.at]
		local act = row.kind == "layout" and "Choose" or (row.kind == "grid" and st.col == 2) and nil or "Tick"
		hints = {}
		if act then
			table.insert(hints, { "bottom", act })
		end
		table.insert(hints, { "dpad", (row.kind == "grid" and st.col == 2) and "Grid Size" or "Move" })
		table.insert(hints, { "lbrb", "Group" })
		table.insert(hints, { "right", "Back" })
	end
	UI.HintRow.Words(panel.tab, hints, W)
	panel.tab:Show()
	-- (Fitted with room for its prompts under it, which keep the size of Edit Mode's own, and the gap
	-- over it.)
	UI.Fit(panel, "edit.panel", W, height + (panel.tab:GetHeight() or 0) + 14)
	EditPanel.hints = hints
end

---------------------------------------------------------------------------
-- Opening and closing.

function EditPanel.Shown()
	return panel ~= nil and panel:IsShown()
end

function EditPanel.Open()
	if not ns.ScreenIsOpen("Edit Mode") then
		return false
	end
	if not panel then
		Make()
	end
	st = { rows = Rows(), at = 1, col = 1 }
	panel:Show()
	UI.EditMode.PanelShown(true)
	Paint()
	ns.Log("ui", "edit: panel open")
	return true
end

function EditPanel.Hide()
	if panel and panel:IsShown() then
		panel:Hide()
		panel.tab:Hide()
		st = nil
		ns.Log("ui", "edit: panel closed")
	end
end

local function Close()
	EditPanel.Hide()
	UI.EditMode.PanelShown(false)
end
EditPanel.Close = Close

function EditPanel.State()
	return st
end
function EditPanel.Frame()
	return panel
end

---------------------------------------------------------------------------
-- The layouts.

-- (refused: in the yellow of a question, not the grey of help: "You can only have 5 account layouts." in grey
-- read as nothing happening, the author's game, 18 Dec.)
local function Say(text, refused)
	st.said, st.refused = text, refused or nil
	ns.Log("ui", "edit panel: %s", tostring(text))
end

-- The game's New Layout words: HUD_EDIT_MODE_NEW_LAYOUT is "%s |cnPURE_GREEN_COLOR:New Layout|r", its %s the
-- plus picture (EditModeLayoutManagerUtil.GetNewLayoutText, file 7445295). Used raw, it read "%s New Layout".
local NEW_LAYOUT_PLUS = "|A:editmode-new-layout-plus:0:0|a"
function EditPanel.NewLayoutWords()
	local text = ns.GameText("HUD_EDIT_MODE_NEW_LAYOUT", "%s New Layout")
	return (text:gsub("%%s", NEW_LAYOUT_PLUS, 1))
end

local function ListEntries()
	local list, active = Layouts.List()
	local entries = {}
	for index, entry in ipairs(list) do
		-- (A line over the first saved layout, after the presets, and over the first action.)
		table.insert(entries, { words = entry.name, layout = entry, inUse = entry.index == active,
			first = not entry.preset and index > 1 and list[index - 1].preset })
	end
	local inUse = Layouts.InUse()
	local saved = inUse and not inUse.preset
	local actions = {
		{ words = EditPanel.NewLayoutWords(), act = "new", first = true },
		{ words = ns.GameText("HUD_EDIT_MODE_COPY_LAYOUT", "Copy Layout"), act = "copy" },
		{ words = ns.GameText("HUD_EDIT_MODE_RENAME_LAYOUT", "Rename Layout"), act = "rename", off = not saved },
		{ words = ns.GameText("HUD_EDIT_MODE_DELETE_LAYOUT", "Delete Layout"), act = "delete", off = not saved },
		-- (The whole screen as one code: Core/ScreenLayouts.lua.)
		{ words = "Share Layout", act = "share" },
		{ words = "Import Layout", act = "import" },
	}
	for _, action in ipairs(actions) do
		table.insert(entries, action)
	end
	return entries
end

-- The rows again (the pieces in use can change with a layout): the cursor stays on a row it can pick.
local function Rebuild()
	st.rows = Rows()
	st.at = math.max(1, math.min(st.at, #st.rows))
	while st.rows[st.at] and st.rows[st.at].kind == "head" do
		st.at = st.at + 1
	end
	if not st.rows[st.at] then
		st.at = 1
	end
	st.col = math.min(st.col, st.rows[st.at].cells or 1)
end

local function Done(ok, why)
	if not ok then
		Say(why == "in combat" and "Not in a fight." or tostring(why), true)
	end
	Rebuild()
	UI.EditMode.Reread()
end

local function SwitchTo(entry)
	local function Go()
		UI.EditMode.PutBackAll()
		local ok, why = Layouts.Use(entry.index)
		if ok then
			Say(("Screen Layout: %s."):format(entry.name))
		end
		Done(ok, why)
	end
	local changes = UI.EditMode.Changes()
	if changes > 0 then
		st.ask = { text = ("Changes: %d. Switching to %s puts them back."):format(changes, entry.name),
			yesWords = "Switch", yes = Go }
	else
		Go()
	end
end

local function Act(entry)
	local inUse = Layouts.InUse()
	if entry.layout then
		if not entry.inUse then
			SwitchTo(entry.layout)
		end
	elseif entry.off then
		Say("Presets can't be renamed or deleted.", true)
	elseif entry.act == "new" or entry.act == "copy" then
		local room, full = Layouts.Room()
		if not room then
			Say(full, true) -- (said before anything is put back)
			return
		end
		local function Go()
			UI.EditMode.PutBackAll()
			local name, why = Layouts.New(entry.act == "copy")
			if name then
				Say(("Screen Layout: %s."):format(name))
			end
			Done(name, why)
		end
		local changes = UI.EditMode.Changes()
		if changes > 0 then
			st.ask = { text = ("Changes: %d. A new layout puts them back first."):format(changes), yesWords = entry.words, yes = Go }
		else
			Go()
		end
	elseif entry.act == "rename" then
		local index = inUse.index
		-- (A one-line name box over the overlay, the old name selected: the game's own rename dialog, letters 30.)
		UI.AskName("Rename Layout", ("A new name for %s."):format(inUse.name), inUse.name, function(text)
			if not st then
				return
			end
			text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
			local name, why = Layouts.Rename(index, text)
			if name then
				Say(("Screen Layout: %s."):format(name))
			end
			Done(name, why)
			Paint()
		end, "Save", 30)
	elseif entry.act == "share" then
		local code = ns.ScreenLayouts.Code(inUse.name)
		UI.ShowText("Share: " .. inUse.name, code or "",
			"The whole screen: where every piece sits, the look and the Button Layout, not your binds or rings. The text is selected: copy it with Ctrl+C (on a Steam Deck, the Steam keyboard's copy).")
	elseif entry.act == "import" then
		UI.AskText("Import a Screen Layout",
			"Paste a FamiliarPad screen layout's code, then {bottom} (or Enter). Ctrl+V pastes. It is added as a new layout, never over one of yours, and fitted to your screen.",
			function(text)
				if not st then
					return
				end
				local name, why, next = ns.ScreenLayouts.Import(text)
				if name then
					Say(("Imported as %s. Pick it in this list to use it."):format(name))
				else
					Say(("Not imported: %s. %s"):format(tostring(why), next or ""))
				end
				Rebuild()
				Paint()
			end, "Import")
	elseif entry.act == "delete" then
		local index, name = inUse.index, inUse.name
		local changes = UI.EditMode.Changes()
		local text = ("Delete %s? This can't be undone."):format(name)
		if changes > 0 then
			text = text .. (" Changes: %d, put back first."):format(changes)
		end
		st.ask = { text = text, yesWords = "Delete", yes = function()
			UI.EditMode.PutBackAll()
			local ok, why = Layouts.Delete(index)
			if ok then
				Say(("Deleted %s."):format(name))
			end
			Done(ok, why)
		end }
	end
end

---------------------------------------------------------------------------
-- The pad.

local function Selectable(row)
	return row and row.kind ~= "head"
end

local function Step(by)
	local at = st.at
	repeat
		at = at + by
	until not st.rows[at] or Selectable(st.rows[at])
	if st.rows[at] then
		st.at = at
		st.col = math.min(st.col, st.rows[at].cells or 1)
	end
end

-- The group before (LB) or after (RB): its first row. Before the first group: the top row.
local function Group(by)
	local head = st.at
	while head > 1 and st.rows[head].kind ~= "head" do
		head = head - 1
	end
	local at = by > 0 and st.at or head
	repeat
		at = at + by
	until not st.rows[at] or st.rows[at].kind == "head"
	if st.rows[at] then
		st.at = at + 1
	elseif by < 0 then
		st.at = 1
	end
	st.col = math.min(st.col, st.rows[st.at].cells or 1)
end

function EditPanel.Pad(spot)
	if not st then
		return
	end
	local box = UI.TextBox and UI.TextBox()
	if box and box:IsShown() then
		return -- (Rename's text box has the pad)
	end
	if InCombatLockdown() then
		return
	end
	if st.ask then
		local ask = st.ask
		st.ask = nil
		if spot == "bottom" then
			ask.yes()
		end
		Paint()
		return
	end
	if st.list then
		local list = st.list
		if spot == "up" or spot == "down" then
			list.at = (list.at - 1 + (spot == "down" and 1 or -1)) % #list.entries + 1
		elseif spot == "bottom" then
			st.list = nil
			Act(list.entries[list.at])
		elseif spot == "right" or spot == "left" then
			st.list = nil
		end
		Paint()
		return
	end
	local row = st.rows[st.at]
	st.said, st.refused = nil, nil
	if spot == "up" or spot == "down" then
		Step(spot == "down" and 1 or -1)
	elseif spot == "dleft" or spot == "dright" then
		if row.kind == "grid" and st.col == 2 then
			local size = (ns.db.layout.gridSize or 40) + (spot == "dright" and GRID_STEP or -GRID_STEP)
			ns.db.layout.gridSize = math.max(GRID_MIN, math.min(GRID_MAX, size))
			UI.EditMode.Grid()
		elseif (row.cells or 1) > 1 then
			st.col = spot == "dright" and 2 or 1
		end
	elseif spot == "lb" or spot == "rb" then
		Group(spot == "rb" and 1 or -1)
	elseif spot == "bottom" then
		if row.kind == "layout" then
			local entries = ListEntries()
			local at = 1
			for index, entry in ipairs(entries) do
				if entry.inUse then at = index end
			end
			st.list = { entries = entries, at = at }
		elseif row.kind == "grid" and st.col == 1 then
			ns.db.layout.grid = not ns.db.layout.grid
			UI.EditMode.Grid()
		elseif row.kind == "snap" then
			ns.db.layout.snap = not ns.db.layout.snap
			UI.EditMode.Grid()
		elseif row.kind == "items" then
			local item = row.items[st.col]
			item.on = not item.on
			ns.SetPieceTicked(item.key, item.on)
			UI.EditMode.RefreshPieces()
		end
	elseif spot == "right" or spot == "left" or spot == "menu" then
		Close()
		return
	end
	Paint()
end

-- The game moved its frames to the layout in use (Core/Layouts.lua: after a switch here, or one of the
-- game's own, a new spec): Edit Mode's boxes go where the pieces now sit, and the Layout row says so.
part.Listen("EDIT_LAYOUTS_UPDATED", function()
	if ns.ScreenIsOpen("Edit Mode") then
		UI.EditMode.Reread()
	end
	if st then
		Rebuild()
		Paint()
	end
end)
