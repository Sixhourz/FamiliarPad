-- Targeting › Interact (Core/Interact.lua): what X (the game's Interact) does. Redesign group 7c
-- (the author, 10 Dec: "reads like it's just a normal bulleted list"; board G7Interact, Variant A,
-- overseer's review 11 Dec): your two settings are the page's only rows, on top, as setting rows
-- like every other page; the game's order is a read-only table under them, smaller and muted,
-- no focus, the condition left and what happens right.
--   On an Enemy: A (Choose) closes the window and opens Choose Action from X on the real bar
--   (UI/QuickBind.lua, UI/Flyout.lua with a slot); a spell or an item takes Attack's place and the
--   page comes back. Y puts the game's Attack back. Until then the press is the game's own.
--   Start Attack Too: a switch, shown once something is picked.
--
-- Promises (the rest are Core/Interact.lua's).
--  1. Focus is only ever on the two rows; the table can't be picked.
--  2. The table is the game's order as Core/Interact.lua reads it, its own words for Loot and
--     Interact; line 5 names what On an Enemy is now, line 6 follows it, the rest is the game's message.
--  3. The table's text is 14 and passes 4.5:1 on the window while muted.
--  4. Right now names what X does with what is targeted and in front of you.
--
-- Done when seen in the game: Targeting › Interact shows On an Enemy (Attack) on top, and under
-- it "What the game does first, top to bottom" with seven lines. Cross on On an Enemy, pick
-- Judgement: the row shows its picture and name, Start Attack Too appears under it, and line 5
-- says On an Enemy: Judgement. Triangle: Attack again, the switch gone.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local ASIDE_W = UI.COLUMN.aside
local TABLE_H = S.smallRow

local page = { section = "Targeting", tab = "Interact", title = "Interact",
	sub = "What {left} (Interact) does. Two things are yours to change; the game decides the rest.",
	selected = 1 }
UI.InteractPage = page

local ABOUT_WHEN = "Cast in a fight with an enemy targeted, and out of a fight wherever the game would Attack. "
	.. "In a fight with no enemy targeted the game's own press goes first, so something in reach is still used; "
	.. "if that leaves an enemy targeted, this follows in the same press."
local IN_PLACE = "In Place of Attack"
local ABOUT_SWING = "On: the swing starts with it, as the game's Attack starts it. Off: only the cast."

local function Attack()
	return ns.GameText("ATTACK", "Attack")
end

-- The game's order, top to bottom (Core/Interact.lua's keys): { key, when, does }.
local function Lines()
	local Text = ns.GameText
	local loot, interact = Text("LOOT", "Loot"), Text("INTERACT", "Interact")
	local pick = ns.Interact().attack
	local list = {}
	local _, class = UnitClass("player")
	if class == "HUNTER" or class == "WARLOCK" then
		table.insert(list, { key = "pet", when = "A pet's Move To waits for its spot", does = "Places It" })
	end
	table.insert(list, { key = "softloot", when = "In reach in front of you, with loot", does = loot })
	table.insert(list, { key = "soft", when = "In reach in front of you", does = interact })
	table.insert(list, { key = "targetloot", when = "Target has loot", does = loot })
	table.insert(list, { key = "target", when = "Target can be talked to or used", does = interact })
	table.insert(list, { key = "attack", when = "Target is an enemy", does = "On an Enemy: " .. (pick and ns.ActionText(pick) or Attack()) })
	table.insert(list, { key = "front", when = "No enemy targeted, one in front of you", does = "Targets it, then On an Enemy" })
	-- (The game's two messages, You cannot attack that target and You have no target, as one line.)
	table.insert(list, { key = "else", when = "Anything else", does = "The game's message" })
	for index, line in ipairs(list) do
		line.label = ("%d. %s"):format(index, line.when)
	end
	return list
end
UI.InteractLines = Lines

-- The two rows: setting rows (UI.SettingRow), with the page's own layout.
local ROWS = {
	{ label = "On an Enemy", kind = "text", openLabel = "Choose", default = false,
		get = function()
			local pick = ns.Interact().attack
			return pick and ns.ActionText(pick) or nil
		end,
		format = function(value) return value or Attack() end,
		icon = function()
			local pick = ns.Interact().attack
			return pick and UI.ActionIcon(pick) or nil
		end,
		open = function() page:Change() end,
		set = function(value)
			if not value and ns.Interact().attack then
				ns.ResetInteract()
			end
		end,
		about = function()
			local pick = ns.Interact().attack
			local own = ns.CombatAction("", "left")
			return "What {left} casts on an enemy you have targeted, and on one in front of you with no target. "
				.. (pick and ABOUT_WHEN or "Until something is chosen, {left} is the game's own Interact there.")
				.. (own and (" {left} holds %s now, so this waits until that is unbound."):format(ns.ActionText(own)) or "")
		end },
	{ label = "Start Attack Too", kind = "toggle", default = true, about = ABOUT_SWING,
		get = function() return ns.Interact().swing end,
		set = function(value) ns.SetInteractSwing(value) end,
		shown = function() return ns.Interact().attack ~= nil end },
}

function page:Build(frame)
	local heading = UI.Text(frame, "GameFontNormalHuge", C.text)
	heading:SetPoint("TOPLEFT", S.pad, -18)
	heading:SetText(self.title)
	local sub = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	sub:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -4)
	sub:SetText(self.sub)

	local aside = CreateFrame("Frame", nil, frame)
	UI.Name(aside, "aside")
	aside:SetPoint("TOPRIGHT")
	aside:SetPoint("BOTTOMRIGHT")
	aside:SetWidth(ASIDE_W)
	UI.Background(aside, C.panel)
	UI.Line(aside, "LEFT")
	local previewTitle = UI.Text(aside, "GameFontNormalSmall", C.muted)
	previewTitle:SetPoint("TOPLEFT", S.pad, -18)
	previewTitle:SetText("Right now")
	local preview = CreateFrame("Frame", nil, aside)
	UI.Name(preview, "aside.preview")
	preview:SetPoint("TOPLEFT", S.pad, -40)
	preview:SetSize(ASIDE_W - 2 * S.pad, 70)
	UI.Background(preview, C.box)
	self.previewText = UI.Text(preview, "GameFontHighlight", C.text)
	self.previewText:SetPoint("LEFT", 12, 0)
	self.previewText:SetWidth(ASIDE_W - 2 * S.pad - 60)
	self.previewText:SetJustifyH("LEFT")
	self.previewIcon = preview:CreateTexture(nil, "ARTWORK")
	self.previewIcon:SetSize(32, 32)
	self.previewIcon:SetPoint("RIGHT", -12, 0)
	local aboutTitle = UI.Text(aside, "GameFontNormalSmall", C.muted)
	aboutTitle:SetPoint("TOPLEFT", preview, "BOTTOMLEFT", 0, -18)
	aboutTitle:SetText("About this setting")
	self.aboutName = UI.Text(aside, "GameFontNormal", C.text)
	self.aboutName:SetPoint("TOPLEFT", aboutTitle, "BOTTOMLEFT", 0, -8)
	self.aboutName:SetWidth(ASIDE_W - 2 * S.pad)
	self.aboutName:SetJustifyH("LEFT")
	self.about = UI.Text(aside, "GameFontHighlight", C.text)
	self.about:SetPoint("TOPLEFT", self.aboutName, "BOTTOMLEFT", 0, -8)
	self.about:SetWidth(ASIDE_W - 2 * S.pad)
	self.about:SetJustifyH("LEFT")
	self.default = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	self.default:SetPoint("TOPLEFT", self.about, "BOTTOMLEFT", 0, -8)

	local body = CreateFrame("Frame", nil, frame)
	UI.Name(body, "page.body")
	body:SetPoint("TOPLEFT", UI.COLUMN.left, -UI.PAGE_TOP)
	body:SetWidth(UI.ColumnWidth(ASIDE_W))
	body:SetPoint("BOTTOM", frame, "BOTTOM", 0, S.pad)
	self.body = body
	local group = UI.Text(body, "GameFontNormalSmall", C.muted)
	group:SetPoint("TOPLEFT", 2, -4)
	group:SetText("Yours to change")
	self.rows = {}
	for index, row in ipairs(ROWS) do
		row.page, row.index = self, index
		self.rows[index] = row
		UI.SettingRow(body, row, index)
	end
	-- The game's order: read-only, 14, muted (7 to 1 on the window), no focus.
	self.tableTitle = UI.Text(body, "GameFontNormalSmall", C.muted)
	self.tableTitle:SetText("What the game does first, top to bottom")
	self.tableLines = {}
end

local function TableLine(self, index)
	local line = self.tableLines[index]
	if not line then
		line = CreateFrame("Frame", nil, self.body)
		UI.Name(line, "interact.line")
		line:SetHeight(TABLE_H)
		UI.Line(line, "TOP")
		line.when = UI.Text(line, "GameFontHighlightSmall", C.muted)
		line.when:SetPoint("LEFT", 12, 0)
		line.when:SetJustifyH("LEFT")
		line.does = UI.Text(line, "GameFontHighlightSmall", C.muted)
		line.does:SetPoint("RIGHT", -12, 0)
		line.does:SetJustifyH("RIGHT")
		self.tableLines[index] = line
	end
	return line
end

function page:Show()
	local y = S.header
	for _, row in ipairs(self.rows) do
		local shown = UI.RowShown(row)
		row.frame:SetShown(shown)
		if shown then
			row.frame:ClearAllPoints()
			row.frame:SetPoint("TOPLEFT", self.body, "TOPLEFT", 0, -y)
			row.frame:SetPoint("TOPRIGHT", self.body, "TOPRIGHT", 0, -y)
			UI.RefreshRow(row)
			y = y + S.row
		end
	end
	y = y + 28
	self.tableTitle:ClearAllPoints()
	self.tableTitle:SetPoint("TOPLEFT", self.body, "TOPLEFT", 2, -y - 4)
	y = y + S.header
	self.table = Lines()
	for index, entry in ipairs(self.table) do
		local line = TableLine(self, index)
		line:ClearAllPoints()
		line:SetPoint("TOPLEFT", self.body, "TOPLEFT", 0, -y)
		line:SetPoint("TOPRIGHT", self.body, "TOPRIGHT", 0, -y)
		line.when:SetText(entry.label)
		line.does:SetText(entry.does)
		line:Show()
		y = y + TABLE_H
	end
	for index = #self.table + 1, #self.tableLines do
		self.tableLines[index]:Hide()
	end
	-- The preview: what X does right now, with what is targeted and in front of you.
	local case = ns.InteractHere("", "left") and ns.InteractPick()
	if case then
		self.previewText:SetText("{left} now: " .. ns.ActionText(case.action))
		self.previewIcon:SetTexture(UI.ActionIcon(case.action))
	else
		self.previewText:SetText("{left} now: Game's Interact")
		self.previewIcon:SetTexture(ns.GAME_FACE and ns.GAME_FACE.left.texture or nil)
	end
	UI.Select(self, self.selected or 1)
	local row = self.rows[self.selected]
	self.aboutName:SetText(row and row.label or "")
end

-- Change: Choose Action from X on the real bar, for Attack's place (not X's own bind).
function page:Change()
	local settings = ns.Interact()
	return UI.QuickBind.Enter({ choose = { layer = "", spot = "left" }, back = self, slot = {
		heading = "{left} " .. ns.GameText("INTERACT", "Interact"), said = IN_PLACE, current = settings.attack,
		title = "Choose what takes Attack's place",
		sub = (settings.attack and ("%s is there now. "):format(ns.ActionText(settings.attack)) or "Attack is there now. ")
			.. "Pick a spell or an item. It stays on its own button too.",
		here = "In Attack's place now.",
		accept = ns.InteractActionOK,
		Choose = function(entry)
			ns.SetInteractSpell(entry.action)
		end,
	} })
end

function page:OnPad(spot)
	if spot == "up" or spot == "down" or spot == "dleft" or spot == "dright" or spot == "bottom" or spot == "top" then
		local row = self.rows[self.selected or 1]
		if spot == "bottom" and row and row.open then
			row.open()
			return true
		end
		UI.RowPad(self, spot)
		if UI.CurrentPage() == self then
			self:Show()
		end
		return true
	elseif spot == "left" then
		return true
	end
	return false
end
UI.AddPage(page)
