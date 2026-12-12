-- Choose Action: Quick Bind's flyout (board M5; the author, 9 Dec: "a separate flyout so nothing is
-- covered and it's a part of quick bind mode", "not the full editor"). It opens from the button
-- selected, with a pointer to it, and puts an action from the lists on that one button:
--  1. Dressed as the window (the author, 11 Dec: "not much love from the visual enrichment"): the
--     game's metal frame and its gold glow, "Choose Action · the button" in the title band.
--  2. Down the left, the tabs in one column (UI.ActionColumn; the author, 11 Dec, a row of them lost
--     context): General and each spec of the spellbook, Items, Macros, Special actions, Rings
--     (UI.ActionTabs: the same lists as Keybindings › All Actions). LT and RT change the tab.
--  3. Over the actions, which of the button's three is being chosen: In Combat (what the bar
--     shows), Out of Combat or Hold. LB and RB change which.
--  4. The tab's actions, six a row, four rows, the rest scrolls, each in the bar's own square
--     slot (its edge and shadow); the rest of the grid the bar's empty sockets. The one picked
--     wears the game's gold selected border and focus shadow (Quick Bind's mark); the one the
--     button does now, the game's lighter hover edge.
--  5. Under it all, one line: the picked action's picture, name and where it is now. Beside the
--     flyout, the game's own tooltip for it.
-- A puts it on the button; if the player had it on another button, it moves (it comes off
-- there). X takes this action off the button. B closes the flyout, the button still selected.
-- The Replace notice (spec part E; the author, 11 Dec 4:59 PM: "noticeable but not in your face"):
-- when the pick would replace what the button does in that tab, or take the action off another
-- button, the first A binds nothing. The line under the grid turns amber: the old picture to the
-- new, "Replace <old> on <button>?" and, when it leaves another button, "<new> also leaves
-- <buttons>." A again replaces; B keeps (the notice goes, the flyout stays); moving to another
-- action, tab or chip clears it. Each action in the grid wears a small badge of where it sits
-- already, so the notice is never a surprise. An empty button and an action on no other button:
-- one A, no notice. (Not for a slot's pick: it moves nothing.)
-- It is made for a host (UI/QuickBind.lua), which gets Chosen(which, action, text, from),
-- CloseChoose() and, in the Advanced view, Rules(layer, spot).

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local PAD, GAP = 14, 12
-- (Three rows, each with a line under the icon for where it sits: the author's run, 11 Dec 9:30 PM, the
-- badge in the corner hid the picture and its widest stuck out of the cell. Three rows of 76 keep about
-- the flyout as tall as the column of tabs; 78 wide gives the tabs over the grid room for L1 and
-- R1 inside.)
local COLUMNS, ROWS = 6, 3
local CELL_W, CELL_H, ICON = 78, 76, 48
local ICON_TOP = 2 -- (the icon's top in its cell; the line of where it sits under it)
local ATTACK_CHIP = 11 -- (Start Attack's mark beside that line: the room between the icon and the cell's edge)
local GRID_W = COLUMNS * CELL_W
local WIDTH = PAD + UI.ACTION_SIDE + GAP + GRID_W + PAD
local TOP = UI.FRAME.top + 6 -- (under the title band)
local HEAD_H = 26 -- (which of the three, over the actions)
-- (Tall enough for every tab of a class with three specs, all in view: General, the three,
-- Items, Macros, Special actions, Rings. Kept short enough to sit between the bar and the box
-- on a small screen: 1069x668 leaves it 340 at half size.)
local BODY = math.max(HEAD_H + 6 + ROWS * CELL_H, UI.ActionColumnHeight(8))
local INFO_H = 48 -- (two lines: the Replace notice's question and where else the action leaves)
local HEIGHT = TOP + BODY + 6 + INFO_H + UI.FRAME.bottom + 2
-- The bar's own slot art for a cell (the game's, at 1.60.1): its edge, its shadow, its empty
-- socket, and for the one picked the selected border and focus shadow (as Quick Bind's mark).
local SLOT = {
	edge = "gamepad-actionbar-squareslot-border-normal", now = "gamepad-actionbar-squareslot-border-hover",
	picked = "gamepad-actionbar-squareslot-border-selected", focus = "gamepad-actionbar-focus-bg-square",
	shadow = "gamepad-actionbar-squareslot-dropshadow", empty = "gamepad-actionbar-slot-bg-empty",
}
local KEY_W = 34
local CHIP_W = { combat = 86, idle = 110, hold = 56 }
local CHIP_ICON = 22 -- (a tab's picture and the gap after it: UI.TabShow's 18 + 4)
local QUESTION_ICON = 134400 -- (TabShow's picture until UI.ShowIcon puts the action's own on it)
local SLOT_CHIP_W = 150 -- (a slot's one chip: "In Place of Attack")
local BADGE_H, BADGE_KEY, BADGE_SMALLEST = 20, 14, 10
local NOTICE_ICON, NOTICE_KEYS_W = 28, 196

local CHOOSE_TITLE = "Choose Action"
local UNBIND = type(_G.FRAME_ACTION_UNBIND) == "string" and _G.FRAME_ACTION_UNBIND or "Unbind"
UI.UNBIND = UNBIND

local Fly = {}
Fly.__index = Fly

function UI.FlyoutSize()
	return WIDTH, HEIGHT
end

-- Which of the three can be chosen: Out of Combat only while Out of Combat Buttons is on.
local function Whichs()
	local list = {}
	for _, which in ipairs(ns.WHICH) do
		if which ~= "idle" or ns.db.idleButtons then
			table.insert(list, which)
		end
	end
	return list
end

local function Art(cell, layer, sub, atlas, size)
	local texture = cell:CreateTexture(nil, layer, nil, sub)
	texture:SetAtlas(atlas)
	texture:SetSize(size, size)
	texture:SetPoint("CENTER", cell.icon, "CENTER")
	texture:Hide()
	return texture
end

-- THE action cell (rule 9): Choose Action's grid and Keybindings › All Actions. An action in the
-- bar's own square slot, as UI.ActionCellShow draws it. dressed: the game has the slot art
-- (UI.ActionCellDressed), else the plain look. onClick() runs on a click. The caller places it;
-- the icon sits in its middle (move cell.icon and the art follows).
UI.ACTION_ICON = ICON
function UI.ActionCellDressed()
	return UI.HasArt(SLOT.edge, SLOT.now, SLOT.picked, SLOT.focus, SLOT.shadow, SLOT.empty)
end
function UI.ActionCell(parent, name, width, height, dressed, onClick)
	local cell = CreateFrame("Button", nil, parent)
	UI.Name(cell, name)
	cell:SetSize(width, height)
	cell.dressed = dressed
	cell.icon = cell:CreateTexture(nil, "ARTWORK")
	cell.icon:SetSize(ICON, ICON)
	cell.icon:SetPoint("CENTER")
	if dressed then
		-- (The game's slot art, sized from its own: edges 64 to the icon's 64, the selected border
		-- 80, the shadow 88, the focus shadow 138 to the border's 80.)
		local picked = math.floor(ICON * 80 / 64 + 0.5)
		cell.focus = Art(cell, "BACKGROUND", 1, SLOT.focus, math.floor(picked * 64 / 80 + 0.5)) -- (the button's own size: actionbarbutton.xml)
		cell.shadow = Art(cell, "BACKGROUND", 2, SLOT.shadow, math.floor(ICON * 88 / 64 + 0.5))
		cell.socket = Art(cell, "BORDER", 0, SLOT.empty, ICON)
		cell.edge = Art(cell, "OVERLAY", 0, SLOT.edge, ICON)
		cell.mine = Art(cell, "OVERLAY", 1, SLOT.now, ICON)
		cell.picked = Art(cell, "OVERLAY", 2, SLOT.picked, picked)
		UI.IconEdge(cell.icon)
	else
		-- (Two frames the icon's size: the edge of the one picked, thick, and of the one the
		-- button does now, thin.)
		cell.pick = CreateFrame("Frame", nil, cell)
		cell.pick:SetPoint("TOPLEFT", cell.icon, "TOPLEFT", -3, 3)
		cell.pick:SetPoint("BOTTOMRIGHT", cell.icon, "BOTTOMRIGHT", 3, -3)
		cell.picked = UI.Outline(cell.pick, 3)
		cell.now = CreateFrame("Frame", nil, cell)
		cell.now:SetPoint("TOPLEFT", cell.icon, "TOPLEFT", -2, 2)
		cell.now:SetPoint("BOTTOMRIGHT", cell.icon, "BOTTOMRIGHT", 2, -2)
		cell.mine = UI.Outline(cell.now, 1)
	end
	UI.Mouse.Click(cell, onClick)
	return cell
end

-- One cell: an action (entry), or an empty socket (nil); picked or what the button does now.
function UI.ActionCellShow(cell, entry, picked, mine)
	if entry then
		if entry.atlas then
			cell.icon:SetAtlas(entry.atlas)
		else
			cell.icon:SetTexture(entry.icon or 134400)
		end
	end
	if not cell.dressed then
		cell:SetShown(entry ~= nil)
		cell.picked:SetShown(picked)
		cell.mine:SetShown(mine)
		return
	end
	cell:Show()
	cell.icon:SetShown(entry ~= nil)
	cell.socket:SetShown(entry == nil)
	cell.shadow:SetShown(entry ~= nil)
	cell.edge:SetShown(not picked and not mine)
	cell.edge:SetAlpha(entry and 0.9 or 0.45)
	cell.mine:SetShown(mine)
	cell.picked:SetShown(picked)
	cell.focus:SetShown(picked)
end

-- (The icon at the top of its cell, the line under it; the slot art follows the icon.)
local function MoveIcon(cell)
	for _, part in ipairs({ "icon", "focus", "shadow", "socket", "edge", "mine", "picked", "pick", "now" }) do
		local region = cell[part]
		if region and region.ClearAllPoints then
			local w, h = region:GetSize()
			region:ClearAllPoints()
			if part == "icon" then
				region:SetPoint("TOP", cell, "TOP", 0, -ICON_TOP)
			elseif part == "shadow" then
				region:SetPoint("CENTER", cell.icon, "CENTER", 0, -2)
			elseif part == "pick" or part == "now" then
				local out = part == "pick" and 3 or 2
				region:SetPoint("TOPLEFT", cell.icon, "TOPLEFT", -out, out)
				region:SetPoint("BOTTOMRIGHT", cell.icon, "BOTTOMRIGHT", out, -out)
			else
				region:SetPoint("CENTER", cell.icon, "CENTER")
			end
			if part ~= "pick" and part ~= "now" and w and w > 0 then
				region:SetSize(w, h)
			end
		end
	end
end

local function MakeCell(fly, parent, index)
	local cell = UI.ActionCell(parent, "flyout.cell", CELL_W - 8, CELL_H - 4, fly.dressed, function()
		local at = (fly.topRow - 1) * COLUMNS + index
		if fly.list and fly.list[at] then
			fly.at = at
			fly:Choose()
		end
	end)
	local column, row = (index - 1) % COLUMNS, math.floor((index - 1) / COLUMNS)
	cell:SetPoint("TOPLEFT", column * CELL_W + 4, -row * CELL_H - 2)
	MoveIcon(cell)
	-- Where it sits already: the first button's pictures under the icon, never wider than it and
	-- never over it (spec E, promise 3; All Actions' line under its icons). On the action the
	-- button does now, Now, as Quick Bind's box marks it (UI.NowTag).
	cell.badge = CreateFrame("Frame", nil, cell)
	UI.Name(cell.badge, "flyout.badge")
	cell.badge:SetPoint("TOP", cell.icon, "BOTTOM", 0, -1)
	cell.badge:SetSize(ICON, BADGE_H)
	cell.badge.text = UI.Text(cell.badge, "GameFontHighlightSmall", C.text)
	cell.badge.text.keySize = BADGE_KEY
	cell.badge.text:SetPoint("CENTER", 0, 0)
	cell.badge.text:SetWordWrap(false)
	cell.badge.text.padlineMayCut = true -- (four buttons at the smallest end "…"; the tooltip has them)
	cell.badge:Hide()
	-- (Start Attack On: its mark at the right end of that line, clear of the picture.)
	cell.attack = UI.AttackChip(cell, ATTACK_CHIP)
	cell.attack:SetPoint("LEFT", cell.badge, "RIGHT", 0, 0)
	cell.nowTag = UI.NowTag(cell)
	cell.nowTag:SetPoint("TOP", cell.icon, "BOTTOM", 0, -2)
	cell.nowTag:Hide()
	return cell
end

-- A button's pictures run together, for a badge: "{lt}{left}" for "{lt} + {left}".
local function Compact(keys)
	return (keys:gsub(" %+ ", ""))
end

-- Where an action sits now, other than here: its places (FamiliarPad's binds and defaults), then
-- the game's own face button while that still has it. map: ns.BoundMap().
local function Elsewhere(fly, entry, map)
	local list = {}
	for _, place in ipairs(ns.Places(entry.action, map) or {}) do
		if not (place.layer == fly.layer and place.spot == fly.spot and place.which == fly.which) then
			table.insert(list, ns.BindKeys(place.layer, place.spot))
		end
	end
	local game = entry.game
	if game and not (fly.layer == "" and fly.spot == game) and not ns.CombatAction("", game) and not ns.GameFaceOff(game) then
		table.insert(list, 1, "{" .. game .. "}")
	end
	return list
end

-- The notice a pick needs, or nil: { old (the action it replaces), leaves (other buttons' keys) }.
local function NoticeFor(fly, entry)
	if fly.slot or not (entry and entry.action) then
		return nil
	end
	local old = fly.which == "combat" and ns.ButtonAction(fly.layer, fly.spot) or fly:Current(fly.which)
	if old and ns.SameAction(old, entry.action) then
		return nil -- (already here: nothing changes)
	end
	local leaves = Elsewhere(fly, entry)
	if not old and #leaves == 0 then
		return nil
	end
	return { old = old, leaves = leaves, entry = entry, key = ("%d:%d:%s"):format(fly.tabIndex, fly.at, fly.which) }
end
UI.ReplaceNoticeFor = NoticeFor

-- Makes a flyout under parent (a frame of the flyout's size: UI.FlyoutSize).
function UI.Flyout(host, parent)
	local fly = setmetatable({ host = host, which = "combat", tabIndex = 1, at = 1, topRow = 1 }, Fly)
	local frame = CreateFrame("Frame", nil, parent)
	UI.Name(frame, "flyout")
	frame:SetAllPoints()
	fly.frame = frame
	-- (Solid: over Your Buttons the page showed through, the author's run 11 Dec 9:30 PM.)
	UI.Background(frame, { C.window[1], C.window[2], C.window[3], 1 })
	-- (The window's own dress, as the Quick Bind box: the game's metal frame, its gold glow close
	-- round it, the title in the band. The slot art when the game has it all, else the plain look.)
	UI.GameFrame(frame)
	if UI.HasArt("gamepad-uiframemetal-focus") then
		fly.glow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
		fly.glow:SetAtlas("gamepad-uiframemetal-focus")
		fly.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		fly.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
	end
	fly.dressed = UI.ActionCellDressed()
	local band = CreateFrame("Frame", nil, frame)
	band:SetAllPoints()
	band:SetFrameLevel(frame:GetFrameLevel() + 25)
	fly.heading = UI.BandTitle(UI.Text(band, "GameFontNormalLarge", C.title))
	fly.heading:SetPoint("CENTER", frame, "TOP", 0, -UI.FRAME.top / 2)

	-- Down the left, the tabs (rule 10: UI.ActionColumn, the one column of every action picker).
	fly.strip = UI.ActionColumn(frame, BODY, "flyout.tabs")
	fly.strip.frame:SetPoint("TOPLEFT", PAD, -TOP)
	local gridX = PAD + UI.ACTION_SIDE + GAP

	-- Which action: LB, the three, RB, over the actions.
	local chips = CreateFrame("Frame", nil, frame)
	UI.Name(chips, "flyout.which")
	chips:SetPoint("TOP", frame, "TOPLEFT", gridX + GRID_W / 2, -TOP)
	chips:SetSize(2 * KEY_W + CHIP_W.combat + CHIP_W.idle + CHIP_W.hold + 4, HEAD_H)
	fly.chipRow = chips
	fly.chipPrev = UI.Text(chips, "GameFontHighlightSmall", C.text)
	fly.chipPrev.keySize = 18
	fly.chipPrev:SetText("{lb}")
	fly.chipNext = UI.Text(chips, "GameFontHighlightSmall", C.text)
	fly.chipNext.keySize = 18
	fly.chipNext:SetText("{rb}")
	fly.chipNext:SetPoint("RIGHT", 0, 0)
	fly.chips = {}
	for _, which in ipairs(ns.WHICH) do
		-- (The game's tab, as the window's strip, named so the layout check keeps a gap between
		-- them: the author, 11 Dec, the three touched.)
		local chip = UI.Tab(chips, function()
			fly.which = which
			fly:Show()
		end, "flyout.chip")
		chip:SetSize(CHIP_W[which], HEAD_H - 4)
		UI.DressTab(chip, "tab")
		fly.chips[which] = chip
	end

	-- (The game's divider under them.)
	local rule = CreateFrame("Frame", nil, frame)
	rule:SetPoint("TOPLEFT", gridX, -TOP - HEAD_H - 1)
	rule:SetSize(GRID_W, 1)
	UI.Divider(rule, "TOP")

	local grid = CreateFrame("Frame", nil, frame)
	UI.Name(grid, "flyout.grid")
	grid:SetPoint("TOPLEFT", gridX, -TOP - HEAD_H - 6)
	grid:SetSize(COLUMNS * CELL_W, ROWS * CELL_H)
	fly.grid, fly.cells = grid, {}
	for index = 1, COLUMNS * ROWS do
		fly.cells[index] = MakeCell(fly, grid, index)
	end
	fly.scroll = UI.ScrollBar(fly.cells[COLUMNS], fly.cells[COLUMNS * ROWS])
	fly.empty = UI.Text(grid, "GameFontHighlight", C.muted)
	fly.empty:SetPoint("TOPLEFT", 10, -16)
	fly.empty:SetWidth(COLUMNS * CELL_W - 20)
	fly.empty:SetJustifyH("LEFT")
	fly.empty:SetText("Nothing here yet.")

	local info = CreateFrame("Frame", nil, frame)
	UI.Name(info, "flyout.info")
	info:SetPoint("BOTTOMLEFT", PAD, UI.FRAME.bottom + 2)
	info:SetSize(WIDTH - 2 * PAD, INFO_H)
	UI.Divider(info, "TOP")
	fly.pic = info:CreateTexture(nil, "ARTWORK")
	fly.pic:SetSize(22, 22)
	fly.pic:SetPoint("LEFT", 2, -1)
	UI.IconEdge(fly.pic)
	fly.name = UI.Text(info, "GameFontNormal", C.text) -- (not gold: gold is focus only, redesign group 2)
	fly.name:SetPoint("LEFT", 32, -1)
	fly.name:SetWidth(180)
	fly.name:SetJustifyH("LEFT")
	fly.name:SetWordWrap(false)
	fly.where = UI.Text(info, "GameFontHighlightSmall", C.text)
	fly.where.keySize = 16
	fly.where:SetPoint("LEFT", 220, -1)
	fly.where:SetWidth(WIDTH - 2 * PAD - 224)
	fly.where:SetJustifyH("LEFT")
	fly.where:SetWordWrap(false)

	-- The Replace notice, over the same line: amber, the old picture to the new, two lines, and
	-- what A and B do now (mockup section 2c).
	local notice = CreateFrame("Frame", nil, info)
	UI.Name(notice, "flyout.notice")
	notice:SetAllPoints()
	notice:SetFrameLevel(info:GetFrameLevel() + 2)
	notice.wash = notice:CreateTexture(nil, "BACKGROUND")
	notice.wash:SetAllPoints()
	notice.wash:SetColorTexture(1, 1, 1, 1)
	if notice.wash.SetGradient and CreateColor then
		local a, b = C.amberWash, C.window
		notice.wash:SetGradient("HORIZONTAL", CreateColor(a[1], a[2], a[3], 1), CreateColor(b[1], b[2], b[3], 1))
	else
		UI.Fill(notice.wash, C.amberWash)
	end
	notice.edge = UI.Fill(notice:CreateTexture(nil, "BORDER"), C.amber)
	notice.edge:SetPoint("TOPLEFT")
	notice.edge:SetPoint("TOPRIGHT")
	notice.edge:SetHeight(2)
	notice.old = notice:CreateTexture(nil, "ARTWORK")
	notice.old:SetSize(NOTICE_ICON, NOTICE_ICON)
	notice.old:SetPoint("LEFT", 4, -1)
	UI.IconEdge(notice.old)
	notice.arrow = UI.Text(notice, "GameFontHighlight", C.amber)
	notice.arrow:SetPoint("LEFT", notice.old, "RIGHT", 3, 0)
	notice.arrow:SetText("\226\128\186")
	notice.new = notice:CreateTexture(nil, "ARTWORK")
	notice.new:SetSize(NOTICE_ICON, NOTICE_ICON)
	notice.new:SetPoint("LEFT", notice.arrow, "RIGHT", 3, 0)
	UI.IconEdge(notice.new)
	local textX = 4 + 2 * NOTICE_ICON + 26
	-- (The two lines in a frame of their own: the pictures stand level with the pair, not with
	-- either line.)
	local words = CreateFrame("Frame", nil, notice)
	UI.Name(words, "flyout.notice.words")
	words:SetAllPoints()
	notice.ask = UI.Text(words, "GameFontNormalSmall", C.title)
	notice.ask.keySize = 14
	notice.ask:SetPoint("TOPLEFT", textX, -4)
	notice.ask:SetWidth(WIDTH - 2 * PAD - textX - NOTICE_KEYS_W)
	notice.ask:SetJustifyH("LEFT")
	notice.ask:SetWordWrap(false)
	notice.ask.padlineMayCut = true -- (a long name ends "…"; the tooltip beside has it whole)
	notice.also = UI.Text(words, "GameFontHighlightSmall", C.text)
	notice.also.keySize = 14
	notice.also:SetPoint("TOPLEFT", notice.ask, "BOTTOMLEFT", 0, -1)
	notice.also:SetWidth(WIDTH - 2 * PAD - textX - NOTICE_KEYS_W)
	notice.also:SetJustifyH("LEFT")
	notice.also:SetWordWrap(false)
	notice.also.padlineMayCut = true
	notice.keys = UI.Text(notice, "GameFontHighlightSmall", C.text)
	notice.keys.keySize = 16
	notice.keys:SetPoint("RIGHT", -4, -1)
	notice.keys:SetText("{bottom} Replace   {right} Keep")
	notice:Hide()
	fly.notice = notice

	-- The pointer to the button: a gold V under the flyout (over it, if the flyout is under the bar).
	fly.pointer = {}
	for index = 1, 2 do
		local line = frame:CreateLine(nil, "OVERLAY")
		line:SetThickness(2)
		line:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
		fly.pointer[index] = line
	end
	return fly
end

-- Aims the pointer: x from the flyout's left edge, in its own units; below = under the flyout.
function Fly:Point(x, below)
	x = math.max(16, math.min(WIDTH - 16, x))
	local edge, tip = below and "BOTTOMLEFT" or "TOPLEFT", below and -10 or 10
	self.pointer[1]:SetStartPoint(edge, self.frame, x - 10, 0)
	self.pointer[1]:SetEndPoint(edge, self.frame, x, tip)
	self.pointer[2]:SetStartPoint(edge, self.frame, x + 10, 0)
	self.pointer[2]:SetEndPoint(edge, self.frame, x, tip)
	self.pointerAt = x
end

-- Aims the pointer from a side edge instead (Keybindings › Your Buttons: the flyout beside its
-- callout): y from the flyout's top, in its own units; right = the pointer on the right edge.
function Fly:PointSide(y, right)
	y = math.max(16, math.min(HEIGHT - 16, y))
	local edge, tip = right and "TOPRIGHT" or "TOPLEFT", right and 10 or -10
	self.pointer[1]:SetStartPoint(edge, self.frame, 0, -(y - 10))
	self.pointer[1]:SetEndPoint(edge, self.frame, tip, -y)
	self.pointer[2]:SetStartPoint(edge, self.frame, 0, -(y + 10))
	self.pointer[2]:SetEndPoint(edge, self.frame, tip, -y)
	self.pointerAt = y
end

-- What this button does now for which.
function Fly:Current(which)
	if self.slot then
		return self.slot.current
	end
	local bind = ns.GetBind(self.layer, self.spot) or {}
	if which == "combat" then
		return ns.CombatAction(self.layer, self.spot)
	end
	return bind[which]
end

-- Points the flyout at a button: In Combat, on the tab and the icon of what it does now.
-- slot: the flyout picks for one place that is not a button's bind (Interact's Attack line,
-- UI/Pages/Interact.lua) = { heading, said, current, accept(action), here, Choose(entry) }. Then
-- only the tabs with something the place accepts show, there is no In Combat / Out of Combat /
-- Hold to pick, and choosing moves nothing.
function Fly:Aim(layer, spot, slot)
	self.layer, self.spot, self.which, self.slot = layer, spot, "combat", slot
	self.strip:Leave()
	self.tabList = UI.ActionTabs()
	if slot then
		local tabs = {}
		for _, tab in ipairs(self.tabList) do
			local entries = {}
			for _, entry in ipairs(tab.entries) do
				if slot.accept(entry.action) then
					table.insert(entries, entry)
				end
			end
			if #entries > 0 or tab.spells then
				tab.entries = entries
				table.insert(tabs, tab)
			end
		end
		self.tabList = tabs
	end
	self.tabIndex, self.at, self.topRow = 1, 1, 1
	local current = self:Current("combat")
	for tabIndex, tab in ipairs(self.tabList) do
		for at, entry in ipairs(tab.entries) do
			if ns.SameAction(entry.action, current) then
				self.tabIndex, self.at = tabIndex, at
				return
			end
		end
	end
end

local WHICH_SAID = ns.WHICH_SAID

function Fly:ShowWhich()
	self.chipNext:SetShown(not self.slot)
	self.chipPrev:SetShown(not self.slot)
	if self.slot then
		-- (One place, so one chip that says which: no picking.)
		for _, which in ipairs(ns.WHICH) do
			self.chips[which]:SetShown(which == "combat")
		end
		local chip = self.chips.combat
		chip:ClearAllPoints()
		chip:SetPoint("RIGHT", self.chipRow, "RIGHT", 0, 0)
		chip:SetWidth(SLOT_CHIP_W)
		UI.TabShow(chip, self.slot.said, true)
		return
	end
	self.chips.combat:SetWidth(CHIP_W.combat)
	local list = Whichs()
	local on = false
	for _, which in ipairs(list) do
		on = on or which == self.which
	end
	if not on then
		self.which = "combat"
	end
	-- (Each as wide as its name and S.gap each side, S.gap apart. Too wide for the grid (the author's game,
	-- 12 Dec: the pictures were never seen, as they went first): first half the room round each name,
	-- then the pictures, last of all. chipsTight: nil, 1 half room, 2 half room and no pictures.)
	local tight = self.chipsTight or 0
	local room = tight >= 1 and math.floor(S.gap / 2) or S.gap
	local x = -KEY_W
	for index = #ns.WHICH, 1, -1 do
		local which = ns.WHICH[index]
		local chip = self.chips[which]
		local shown = which ~= "idle" or ns.db.idleButtons
		chip:SetShown(shown)
		if shown then
			-- (Each tab carries a small picture of what is on it now, so the three can be told
			-- apart before one is picked: held list item 11, the author 11 Dec. Nothing on it: no picture.)
			local current = tight < 2 and self:Current(which) or nil
			UI.TabShow(chip, WHICH_SAID[which], which == self.which, current and QUESTION_ICON or nil)
			if current and not UI.ShowIcon(chip.icon, current) then
				chip.icon:Hide()
				current = nil
				UI.TabShow(chip, WHICH_SAID[which], which == self.which)
			end
			local width = math.ceil(chip.label:GetStringWidth()) + 2 * room + (current and CHIP_ICON or 0)
			chip:SetWidth(width)
			chip:ClearAllPoints()
			chip:SetPoint("RIGHT", self.chipRow, "RIGHT", x, 0)
			x = x - width - room
		end
	end
	x = x + room
	-- (L1, the tabs and R1 inside the grid's width: the author's run, 11 Dec 9:30 PM, R1 stood past the
	-- flyout's edge.)
	if KEY_W - x > GRID_W and tight < 2 then
		self.chipsTight = tight + 1
		self:ShowWhich()
		self.chipsTight = nil
		return
	end
	self.chipPrev:ClearAllPoints()
	self.chipPrev:SetPoint("RIGHT", self.chipRow, "RIGHT", x - 4, 0)
	self.chipRow:SetWidth(KEY_W - x)
end

function Fly:ShowTabs()
	self.strip:Set(self.tabList, self.tabIndex, function(index)
		self.tabIndex, self.at, self.topRow = index, 1, 1
		self:Show()
	end)
end

-- The game puts its compare tooltips beside an item's tooltip when Shift is down or its Always
-- Compare Items is on (tooltiputil.lua ShouldDoItemComparison), and only another ITEM's
-- tooltip takes them away again (tooltipdatarules.lua FinalizeItemTooltip). LT stands in for
-- Shift on a pad and LT changes the tab here, so the worn weapon stayed beside every spell
-- (the author, 9 Dec). Choosing an action is no time to compare gear: they are hidden here, each
-- time the game shows them for this tooltip.
local quiet = {} -- the flyouts' frames
local function NoCompare(tip)
	for _, shopping in ipairs(tip and tip.shoppingTooltips or {}) do
		shopping:Hide()
	end
end
local hooked
local function HookCompare()
	if hooked or not (TooltipComparisonManager and TooltipComparisonManager.AnchorShoppingTooltips) then
		return
	end
	hooked = true
	ns.Hook(TooltipComparisonManager, "AnchorShoppingTooltips", function()
		local owner = GameTooltip and GameTooltip.GetOwner and GameTooltip:GetOwner()
		if owner and quiet[owner] then
			NoCompare(GameTooltip)
		end
	end)
end

-- THE action tooltip's lines (Choose Action, ring slices): the game's own for a spell (with its
-- rank on the name line's right) or an item; a name and its About for anything else. The caller
-- owns, places and shows the tooltip. entry: { action, text, rankText, about }.
function UI.FillActionTip(tip, entry)
	local action = entry.action
	if action.kind == "spell" and tip.SetSpellByID then
		tip:SetSpellByID(action.id)
		-- (Its rank, grey on the name line's right, as the game's spellbook tooltip has it: the
		-- tooltip by spell leaves it out. the author, 11 Dec.)
		local rank = entry.rankText or (C_Spell and C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(action.id))
		local right = tip.GetName and _G[tip:GetName() .. "TextRight1"]
		if right and type(rank) == "string" and rank ~= "" and not ns.Secret(rank) then
			right:SetText(rank)
			right:SetTextColor(0.5, 0.5, 0.5)
			right:Show()
		end
		-- (Start Attack On for this spell, Core/StartAttack.lua: one green line under the game's own.)
		local fits, name = ns.StartAttackFits(action.id)
		if fits and ns.StartAttackOn(name) then
			local green = UI.COLOR.green
			tip:AddLine("Start Attack: On", green[1], green[2], green[3])
		end
	elseif action.kind == "item" and tip.SetItemByID then
		if GameTooltip_SuppressAutomaticCompareItem then
			GameTooltip_SuppressAutomaticCompareItem(tip) -- (the game's own switch for Always Compare Items)
		end
		tip:SetItemByID(action.id)
	else
		tip:SetText(entry.text or ns.ActionText(action))
		local about = UI.ActionAbout(entry)
		if about ~= "" then
			tip:AddLine(ns.Keys(about, 14), 1, 1, 1, true) -- (buttons as their pictures here too)
		end
	end
end

-- The game's own tooltip for the action picked, beside the flyout (on the side with room).
function Fly:Tip(entry)
	local tip = GameTooltip
	if not (tip and tip.SetOwner) then
		return
	end
	quiet[self.frame] = true
	HookCompare()
	if not (entry and entry.action) then
		tip:Hide()
		NoCompare(tip)
		return
	end
	local frame = self.frame
	tip:SetOwner(frame, "ANCHOR_NONE")
	tip:ClearAllPoints()
	local scale = frame.GetEffectiveScale and frame:GetEffectiveScale() or 1
	local right = (frame:GetRight() or 0) * scale
	local room = (UIParent:GetWidth() or 1280) * (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1) - right
	local beside = room >= 300
	tip:SetPoint(beside and "TOPLEFT" or "TOPRIGHT", frame, beside and "TOPRIGHT" or "TOPLEFT", beside and 8 or -8, 0)
	UI.FillActionTip(tip, entry)
	-- (A tooltip with the name alone, as the game gives Attack, said nothing the line under the
	-- grid doesn't, and stood as a lone box past the window's right edge: 11 Dec screenshot.)
	if tip.NumLines and tip:NumLines() <= 1 then
		tip:Hide()
		NoCompare(tip)
		self.tipped = nil
		return
	end
	tip:Show()
	NoCompare(tip)
	self.tipped = true
end

function Fly:Show()
	self.heading:SetText(self.slot and self.slot.heading or (CHOOSE_TITLE .. "  ·  " .. ns.BindKeys(self.layer, self.spot)))
	self:ShowWhich()
	self.tabIndex = math.max(1, math.min(self.tabIndex, #self.tabList))
	local tab = self.tabList[self.tabIndex]
	self.list = tab and tab.entries or {}
	self.at = math.max(1, math.min(self.at or 1, math.max(1, #self.list)))
	self:ShowTabs()

	-- The grid, scrolled so the picked icon shows.
	local row = math.floor((self.at - 1) / COLUMNS) + 1
	self.topRow = math.max(1, math.min(self.topRow or 1, row))
	if row > self.topRow + ROWS - 1 then
		self.topRow = row - ROWS + 1
	end
	local now = ns.ActionKey(self:Current(self.which))
	local map = ns.BoundMap()
	for index, cell in ipairs(self.cells) do
		local at = (self.topRow - 1) * COLUMNS + index
		local entry = self.list[at]
		-- (The badge: where it sits now, this button too.)
		local keys = entry and not self.slot and UI.PlaceKeys(ns.Places(entry.action, map), entry.game)
		local isNow = entry ~= nil and now ~= nil and ns.ActionKey(entry.action) == now
		cell.nowTag:SetShown(isNow)
		cell.badge:SetShown(keys and not isNow and true or false)
		if keys and not isNow then
			local first = keys:match("^(.-)  |c") or keys
			-- (As big as fits under the icon: smaller pictures for three buttons, never wider.)
			local size = BADGE_KEY
			repeat
				cell.badge.text.keySize = size
				cell.badge.text:SetText(Compact(first))
				size = size - 1
			until cell.badge.text:GetStringWidth() <= ICON or size < BADGE_SMALLEST
			cell.badge.text:SetWidth(ICON)
		end
		cell.attack:SetShown(entry ~= nil and UI.AttackOn(entry.action))
		-- (Gold is the cursor's alone: the action the button does now is marked Now, not edged.)
		UI.ActionCellShow(cell, entry, entry ~= nil and at == self.at and not self.strip.focused, false)
	end
	self.scroll:Set(self.topRow, ROWS, math.ceil(#self.list / COLUMNS))
	self.empty:SetShown(#self.list == 0)

	-- The line under the grid: the picked action and where it is now.
	local entry = self.list[self.at]
	local said = WHICH_SAID[self.which]
	self.name:SetText(entry and entry.text or (tab and tab.name) or "")
	self.pic:SetShown(entry ~= nil)
	if entry and entry.atlas then
		self.pic:SetAtlas(entry.atlas)
	elseif entry then
		self.pic:SetTexture(entry.icon or 134400)
	end
	local where = ""
	if entry then
		local here, other, fixed = false, nil, nil
		for _, place in ipairs(ns.Places(entry.action) or {}) do
			if place.layer == self.layer and place.spot == self.spot and place.which == self.which then
				here = true
			elseif place.own then
				other = other or place
			else
				fixed = fixed or place
			end
		end
		if self.slot then
			local on = other or fixed
			where = ns.SameAction(entry.action, self.slot.current) and self.slot.here
				or (on and ("Also on %s. It stays there too."):format(ns.BindKeys(on.layer, on.spot)))
				or "Not on a button yet."
		elseif here then
			where = ("%s on this button now."):format(said)
		elseif other then
			where = ("Now on %s. Choosing it here moves it."):format(ns.BindKeys(other.layer, other.spot))
		elseif fixed then
			where = ("Also on %s, FamiliarPad's own."):format(ns.BindKeys(fixed.layer, fixed.spot))
		elseif entry.game and not ns.CombatAction("", entry.game) then
			where = ("Also on {%s}, the game's own."):format(entry.game)
		else
			where = "Not on a button yet."
		end
	end
	self.where:SetText(where)
	self:Tip(entry)
	-- The Replace notice, while it stands for this pick (spec E).
	local asked = self.asking
	if asked and not (entry and asked.key == ("%d:%d:%s"):format(self.tabIndex, self.at, self.which)) then
		self.asking, asked = nil, nil
	end
	self.notice:SetShown(asked ~= nil)
	if asked then
		local new = asked.entry
		UI.ShowIcon(self.notice.new, new.action)
		self.notice.old:SetShown(asked.old ~= nil)
		if asked.old then
			UI.ShowIcon(self.notice.old, asked.old)
			-- (Dimmed, not greyed: desaturated at part alpha it read almost white in the game.)
			self.notice.old:SetDesaturated(false)
			self.notice.old:SetVertexColor(0.45, 0.45, 0.45)
			self.notice.old:SetAlpha(1)
			-- (No mark right after a button's picture: the picture's own room for its shadow left
			-- "on (O) ?" in the game, the author's run 11 Dec 9:30 PM. The title names the button.)
			self.notice.ask:SetText(("Replace %s here?"):format(ns.ActionText(asked.old)))
		else
			self.notice.ask:SetText(("Move %s here?"):format(new.text or ns.ActionText(new.action)))
		end
		self.notice.arrow:SetShown(asked.old ~= nil)
		self.notice.also:SetText(#asked.leaves > 0 and ("%s comes off %s too"):format(new.text or ns.ActionText(new.action),
			table.concat(asked.leaves, "  \194\183  ")) or "")
	end

	self.hints = { { "bottom", "Choose" }, { "right", "Back" }, { "left", UNBIND }, { "dpad", "Move" }, { "ltrt", "Tab" },
		{ "lbrb", ns.db.idleButtons and "In Combat / Out of Combat / Hold" or "In Combat / Hold" } }
	if self.slot then
		self.hints = { { "bottom", "Choose" }, { "right", "Back" }, { "dpad", "Move" }, { "ltrt", "Tab" } }
	elseif asked then
		self.hints = { { "bottom", "Replace" }, { "right", "Keep" }, { "dpad", "Move" }, { "ltrt", "Tab" } }
	elseif ns.db.advanced and self.host.Rules then
		table.insert(self.hints, { "r3", "Rules" })
	end
end

function Fly:Hide()
	if self.tipped and GameTooltip and GameTooltip.Hide then
		GameTooltip:Hide()
		NoCompare(GameTooltip)
	end
	self.tipped = nil
end

-- Puts the picked action on the button. The player's other buttons give it up: it moves.
function Fly:Choose()
	local entry = self.list and self.list[self.at]
	if not (entry and entry.action) then
		return
	end
	if self.slot then
		self.slot.Choose(entry)
		self.host:Chosen(self.which, entry.action, entry.text, nil)
		return
	end
	-- (The first A on a pick that replaces or moves asks; the second does it: spec E.)
	local need = NoticeFor(self, entry)
	if need and not (self.asking and self.asking.key == need.key) then
		self.asking = need
		ns.Log("ui", "choose action: asks before replacing %s", tostring(need.old and ns.ActionText(need.old) or "nothing"))
		self:Show()
		return false
	end
	self.asking = nil
	-- (In a form whose bar covers this set: into the form's own slot, as the spellbook's Bind
	-- puts it. Spec "Forms and stances in v1".)
	local formSlot = self.which == "combat" and ns.FormSlot and ns.FormSlot(self.layer, self.spot)
	if formSlot then
		if ns.PlaceInSlot(formSlot, entry.action) then
			ns.Log("ui", "choose action: %s on %s, the form's slot %d", entry.text, ns.BindName(self.layer, self.spot), formSlot)
			self.host:Chosen(self.which, entry.action, entry.text, nil)
		end
		return
	end
	local from
	for _, place in ipairs(ns.Places(entry.action) or {}) do
		if place.own and not (place.layer == self.layer and place.spot == self.spot and place.which == self.which) then
			from = from or place
		end
	end
	local here = { layer = self.layer, spot = self.spot, which = self.which }
	ns.BindsTogether(function()
		ns.SetBind(self.layer, self.spot, self.which, entry.action)
		ns.UnbindAction(entry.action, here)
	end)
	self.host:Chosen(self.which, entry.action, entry.text, from)
end

function Fly:Move(spot)
	self.at = UI.GridMove(self.at or 1, #(self.list or {}), COLUMNS, spot)
end

local function Step(list, value, step)
	for index, each in ipairs(list) do
		if each == value then
			return list[(index - 1 + step) % #list + 1]
		end
	end
	return list[1]
end

-- The pad, while the flyout is open. False: not one of its buttons (Menu).
-- (The look pass: the game's sounds for a move, a tab, Choose and Back, as in the window.)
function Fly:OnPad(spot)
	-- (The Replace notice: B keeps, the flyout stays; anything but A clears it.)
	if self.asking and spot == "right" then
		self.asking = nil
		UI.Sound("close")
		self:Show()
		return true
	elseif self.asking and spot ~= "bottom" then
		self.asking = nil
	end
	-- (The D-pad onto the tab column and back: the one way on every picker, UI.ActionColumn.)
	if self.strip:Pad(spot, { at = self.at or 1, columns = COLUMNS, count = #(self.list or {}), tab = self.tabIndex,
		tabs = #self.tabList, top = self.topRow,
		SetTab = function(index) self.tabIndex, self.at, self.topRow = index, 1, 1 end,
		SetAt = function(at) self.at = at end }) then
		self:Show()
		return true
	end
	if spot == "up" or spot == "down" or spot == "dleft" or spot == "dright" then
		local before = self.at
		self:Move(spot)
		if self.at ~= before then
			UI.Sound("move")
		end
	elseif spot == "lt" or spot == "rt" then
		self.tabIndex = (self.tabIndex - 1 + (spot == "lt" and -1 or 1)) % #self.tabList + 1
		self.at, self.topRow = 1, 1
		UI.Sound("tab")
	elseif self.slot and (spot == "lb" or spot == "rb" or spot == "left" or spot == "r3") then
		return true -- (one place: nothing to switch, unbind or rule)
	elseif spot == "lb" or spot == "rb" then
		self.which = Step(Whichs(), self.which, spot == "lb" and -1 or 1)
		UI.Sound("tab")
	elseif spot == "bottom" then
		UI.Sound("choose")
		self:Choose()
		return true
	elseif spot == "left" then
		ns.SetBind(self.layer, self.spot, self.which, nil)
	elseif spot == "right" then
		UI.Sound("close")
		self.host:CloseChoose()
		return true
	elseif spot == "r3" and ns.db.advanced and self.host.Rules then
		self.host:Rules(self.layer, self.spot)
		return true
	else
		return false
	end
	self:Show()
	return true
end
