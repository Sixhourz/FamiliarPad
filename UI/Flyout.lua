-- Choose Action: Quick Bind's flyout (board M5; the author, 9 Dec: "a separate flyout so nothing is
-- covered and it's a part of quick bind mode", "not the full editor"). It opens from the button
-- selected, with a pointer to it, and puts an action from the lists on that one button:
--  1. On top the button, and which of its three actions is being chosen: In Combat (what the
--     bar shows), Out of Combat or Hold. LB and RB change which.
--  2. A row of tabs, each its picture with its name under it: General and each spec of the
--     spellbook, Items, Macros, Special actions, Rings (UI.ActionTabs: the same lists as
--     Keybindings › Binds). LT and RT change the tab.
--  3. The tab's actions, eight icons a row, three rows, the rest scrolls. The one the button
--     does now wears a thin gold edge; the one picked a thick one.
--  4. Under the grid, one line: the picked action's name and where it is now. Beside the
--     flyout, the game's own tooltip for it.
-- A puts it on the button; if the player had it on another button, it moves (it comes off
-- there). X takes this action off the button. B closes the flyout, the button still selected.
-- It is made for a host (UI/QuickBind.lua), which gets Chosen(which, action, text, from),
-- CloseChoose() and, in the Advanced view, Rules(layer, spot).

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local WIDTH, PAD = 640, 12
local HEAD_Y, HEAD_H = -10, 28
local TABS_Y, TABS_H = -46, 40
local GRID_Y = -94
local COLUMNS, ROWS = 8, 3
local CELL_W, CELL_H, ICON = 77, 62, 52
local INFO_H = 30
local HEIGHT = -GRID_Y + ROWS * CELL_H + 6 + INFO_H + 6
local KEY_W = 34
local CHIP_W = { combat = 86, idle = 110, hold = 56 }
local SLOT_CHIP_W = 150 -- (a slot's one chip: "In Place of Attack")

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

local function MakeCell(fly, parent, index)
	local cell = CreateFrame("Button", nil, parent)
	UI.Name(cell, "flyout.cell")
	cell:SetSize(CELL_W - 8, CELL_H - 4)
	local column, row = (index - 1) % COLUMNS, math.floor((index - 1) / COLUMNS)
	cell:SetPoint("TOPLEFT", column * CELL_W + 4, -row * CELL_H - 2)
	cell.icon = cell:CreateTexture(nil, "ARTWORK")
	cell.icon:SetSize(ICON, ICON)
	cell.icon:SetPoint("CENTER")
	-- (Two frames the icon's size: the edge of the one picked, thick, and of the one the button
	-- does now, thin.)
	cell.pick = CreateFrame("Frame", nil, cell)
	cell.pick:SetPoint("TOPLEFT", cell.icon, "TOPLEFT", -3, 3)
	cell.pick:SetPoint("BOTTOMRIGHT", cell.icon, "BOTTOMRIGHT", 3, -3)
	cell.picked = UI.Outline(cell.pick, 3)
	cell.now = CreateFrame("Frame", nil, cell)
	cell.now:SetPoint("TOPLEFT", cell.icon, "TOPLEFT", -2, 2)
	cell.now:SetPoint("BOTTOMRIGHT", cell.icon, "BOTTOMRIGHT", 2, -2)
	cell.mine = UI.Outline(cell.now, 1)
	cell:SetScript("OnClick", function()
		fly.at = (fly.topRow - 1) * COLUMNS + index
		fly:Choose()
	end)
	return cell
end

-- Makes a flyout under parent (a frame of the flyout's size: UI.FlyoutSize).
function UI.Flyout(host, parent)
	local fly = setmetatable({ host = host, which = "combat", tabIndex = 1, at = 1, topRow = 1 }, Fly)
	local frame = CreateFrame("Frame", nil, parent)
	UI.Name(frame, "flyout")
	frame:SetAllPoints()
	fly.frame = frame
	UI.Background(frame, C.window)
	UI.Outline(frame, 1)

	fly.heading = UI.Text(frame, "GameFontNormalLarge", C.text)
	fly.heading.keySize = 22
	fly.heading:SetPoint("LEFT", frame, "TOPLEFT", PAD, HEAD_Y - HEAD_H / 2)
	-- Which action: LB, the three, RB, from the right edge.
	local chips = CreateFrame("Frame", nil, frame)
	UI.Name(chips, "flyout.which")
	chips:SetPoint("TOPRIGHT", -PAD, HEAD_Y)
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

	-- (The one tab row of every action picker, rule 10: UI.ActionStrip, each tab its picture and its
	-- whole name; it scrolls with the next tab cut off only when they don't all fit. A tab row of
	-- its own here cut the names to fit eight in a row: redrawn 10 Dec from the build.)
	local tabs = CreateFrame("Frame", nil, frame)
	tabs:SetPoint("TOPLEFT", PAD, TABS_Y)
	tabs:SetSize(WIDTH - 2 * PAD, TABS_H)
	UI.Line(tabs, "BOTTOM")
	fly.strip = UI.ActionStrip(tabs, WIDTH - 2 * PAD, "flyout.tabs")
	fly.strip.frame:SetPoint("LEFT", 0, 0)
	fly.tabsRow = tabs

	local grid = CreateFrame("Frame", nil, frame)
	UI.Name(grid, "flyout.grid")
	grid:SetPoint("TOPLEFT", PAD, GRID_Y)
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
	info:SetPoint("BOTTOMLEFT", PAD, 6)
	info:SetSize(WIDTH - 2 * PAD, INFO_H)
	UI.Line(info, "TOP")
	fly.name = UI.Text(info, "GameFontNormal", C.text) -- (not gold: gold is focus only, redesign group 2)
	fly.name:SetPoint("LEFT", 2, -1)
	fly.name:SetWidth(210)
	fly.name:SetJustifyH("LEFT")
	fly.name:SetWordWrap(false)
	fly.where = UI.Text(info, "GameFontHighlightSmall", C.text)
	fly.where.keySize = 16
	fly.where:SetPoint("LEFT", 220, -1)
	fly.where:SetWidth(WIDTH - 2 * PAD - 224)
	fly.where:SetJustifyH("LEFT")
	fly.where:SetWordWrap(false)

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
	-- (Each as wide as its name and S.gap each side, S.gap apart.)
	local x = -KEY_W
	for index = #ns.WHICH, 1, -1 do
		local which = ns.WHICH[index]
		local chip = self.chips[which]
		local shown = which ~= "idle" or ns.db.idleButtons
		chip:SetShown(shown)
		if shown then
			UI.TabShow(chip, WHICH_SAID[which], which == self.which)
			local width = math.ceil(chip.label:GetStringWidth()) + 2 * S.gap
			chip:SetWidth(width)
			chip:ClearAllPoints()
			chip:SetPoint("RIGHT", self.chipRow, "RIGHT", x, 0)
			x = x - width - S.gap
		end
	end
	x = x + S.gap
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
	hooksecurefunc(TooltipComparisonManager, "AnchorShoppingTooltips", function()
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
	tip:Show()
	NoCompare(tip)
	self.tipped = true
end

function Fly:Show()
	self.heading:SetText(self.slot and self.slot.heading or ns.BindKeys(self.layer, self.spot))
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
	for index, cell in ipairs(self.cells) do
		local at = (self.topRow - 1) * COLUMNS + index
		local entry = self.list[at]
		cell:SetShown(entry ~= nil)
		if entry then
			if entry.atlas then
				cell.icon:SetAtlas(entry.atlas)
			else
				cell.icon:SetTexture(entry.icon or 134400)
			end
			cell.picked:SetShown(at == self.at)
			cell.mine:SetShown(at ~= self.at and now ~= nil and ns.ActionKey(entry.action) == now)
		end
	end
	self.scroll:Set(self.topRow, ROWS, math.ceil(#self.list / COLUMNS))
	self.empty:SetShown(#self.list == 0)

	-- The line under the grid: the picked action and where it is now.
	local entry = self.list[self.at]
	local said = WHICH_SAID[self.which]
	self.name:SetText(entry and entry.text or (tab and tab.name) or "")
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
			where = ("Also on %s, Padline's own."):format(ns.BindKeys(fixed.layer, fixed.spot))
		elseif entry.game and not ns.CombatAction("", entry.game) then
			where = ("Also on {%s}, the game's own."):format(entry.game)
		else
			where = "Not on a button yet."
		end
	end
	self.where:SetText(where)
	self:Tip(entry)

	self.hints = { { "bottom", "Choose" }, { "right", "Back" }, { "left", UNBIND }, { "dpad", "Move" }, { "ltrt", "Tab" },
		{ "lbrb", ns.db.idleButtons and "In Combat / Out of Combat / Hold" or "In Combat / Hold" } }
	if self.slot then
		self.hints = { { "bottom", "Choose" }, { "right", "Back" }, { "dpad", "Move" }, { "ltrt", "Tab" } }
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
	local count = #(self.list or {})
	local at = self.at or 1
	local column = (at - 1) % COLUMNS
	if spot == "dleft" then
		if column > 0 then at = at - 1 end
	elseif spot == "dright" then
		if column < COLUMNS - 1 and at < count then at = at + 1 end
	elseif spot == "up" then
		if at - COLUMNS >= 1 then at = at - COLUMNS end
	elseif spot == "down" then
		local lastRow = math.floor((math.max(1, count) - 1) / COLUMNS)
		if math.floor((at - 1) / COLUMNS) < lastRow then
			at = math.min(count, at + COLUMNS)
		end
	end
	self.at = at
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
