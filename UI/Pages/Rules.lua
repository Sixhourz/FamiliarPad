-- Button rules (Advanced view): what one button does on one layer, by what's going on, checked
-- top to bottom at the press (Core/Rules.lua). Reached from the button editor with R3.
--   Rows: each rule (When, Do), Otherwise (the In Combat action), + Add Rule.
--   A changes a rule (when, then what) or Otherwise; X deletes a rule; LT / RT move it up or
--   down; B goes back to the editor.
-- The picker asks when (the conditions you can use), then what: Spells, Items, Macros or Key
-- Bindings, with LT / RT.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local page = { section = "Keybindings", tab = "Rules", hidden = true, advanced = true, at = 1, layer = "", spot = "bottom",
	hints = { { "bottom", "Edit Rule" }, { "right", "Back" }, { "left", "Delete Rule" }, { "ltrt", "Move Up / Down" } } }
local pick = { section = "Keybindings", tab = "Rule Pick", hidden = true, advanced = true, at = 1, top = 1, tabIndex = 1,
	hints = { { "bottom", "Choose" }, { "right", "Back" }, { "ltrt", "Tab" } } }
local LINES = ns.RULES_MAX + 2
local VISIBLE = 13
local PICK_TABS = { "Spells", "Items", "Macros", "Special actions" }

-- Opens the rules of a button; B goes back to from (the editor).
function UI.EditRules(layer, spot, from)
	page.layer, page.spot, page.back, page.at = layer, spot, from, 1
	UI.ShowPage(page)
end

local function Rules()
	return ns.CopyTable and ns.CopyTable(ns.Rules(page.layer, page.spot)) or ns.Rules(page.layer, page.spot)
end

local function Line(parent, index)
	local line = CreateFrame("Button", nil, parent)
	UI.Name(line, "rules.row")
	line:SetHeight(S.row)
	line:SetPoint("TOPLEFT", 0, -S.row * index)
	line:SetPoint("TOPRIGHT", 0, -S.row * index)
	line.bg = UI.Fill(line:CreateTexture(nil, "BACKGROUND"), C.selected)
	line.bg:SetAllPoints()
	line.edge = UI.Fill(line:CreateTexture(nil, "ARTWORK"), C.gold)
	line.edge:SetPoint("TOPLEFT")
	line.edge:SetPoint("BOTTOMLEFT")
	line.edge:SetWidth(3)
	UI.Line(line, "TOP")
	line.number = UI.Text(line, "GameFontHighlightSmall", C.muted)
	line.number:SetPoint("LEFT", 12, 0)
	line.when = UI.Text(line, "GameFontHighlight", C.text)
	line.when:SetPoint("LEFT", 40, 0)
	line.when:SetWidth(300)
	line.when:SetJustifyH("LEFT")
	line.when:SetWordWrap(false)
	line.icon = line:CreateTexture(nil, "ARTWORK")
	line.icon:SetSize(22, 22)
	line.icon:SetPoint("LEFT", 360, 0)
	line.action = UI.Text(line, "GameFontHighlight", C.text)
	line.action:SetPoint("LEFT", line.icon, "RIGHT", 8, 0)
	line.action:SetWidth(300)
	line.action:SetJustifyH("LEFT")
	line.action:SetWordWrap(false)
	return line
end

function page:Build(frame)
	self.rows = {}
	self.heading = UI.Text(frame, "GameFontNormalHuge", C.text)
	self.heading:SetPoint("TOPLEFT", S.pad, -18)
	local sub = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	sub:SetPoint("TOPLEFT", self.heading, "BOTTOMLEFT", 0, -4)
	sub:SetText("Checked top to bottom at the press, in the game's own secure code: they work in a fight and cost nothing between presses.")
	local aside = CreateFrame("Frame", nil, frame)
	UI.Name(aside, "aside")
	aside:SetPoint("TOPRIGHT")
	aside:SetPoint("BOTTOMRIGHT")
	aside:SetWidth(280)
	UI.Background(aside, C.panel)
	UI.Line(aside, "LEFT")
	local title = UI.Text(aside, "GameFontNormalSmall", C.muted)
	title:SetPoint("TOPLEFT", S.pad, -18)
	title:SetText("CONDITIONS YOU CAN USE")
	self.conditions = UI.Text(aside, "GameFontHighlight", C.text)
	self.conditions:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
	self.conditions:SetWidth(240)
	self.conditions:SetJustifyH("LEFT")
	self.note = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	self.note:SetPoint("BOTTOMLEFT", S.pad, S.pad)
	self.note:SetWidth(240)
	self.note:SetJustifyH("LEFT")
	self.note:SetText("An Out of Combat action, when the button has one, still comes first out of a fight. A layer holding a ring has no rules: the ring opens on the press.")

	local box = CreateFrame("Frame", nil, frame)
	UI.Name(box, "rules.box")
	box:SetPoint("TOPLEFT", S.pad, -80)
	box:SetPoint("TOPRIGHT", aside, "TOPLEFT", -S.pad, -80)
	box:SetHeight(S.row * (LINES + 1))
	local head = CreateFrame("Frame", nil, box)
	UI.Name(head, "rules.head")
	head:SetHeight(S.row)
	head:SetPoint("TOPLEFT")
	head:SetPoint("TOPRIGHT")
	UI.Background(head, C.box)
	local when = UI.Text(head, "GameFontNormalSmall", C.muted)
	when:SetPoint("LEFT", 40, 0)
	when:SetText("WHEN")
	local doText = UI.Text(head, "GameFontNormalSmall", C.muted)
	doText:SetPoint("LEFT", 360, 0)
	doText:SetText("DO")
	self.lines = {}
	for index = 1, LINES do
		local line = Line(box, index)
		line:SetScript("OnClick", function()
			self.at = index
			self:OnPad("bottom")
		end)
		self.lines[index] = line
	end
end

-- The rows: rules, then Otherwise, then + Add Rule (while there's room).
local function Entries()
	local list = {}
	for index, rule in ipairs(ns.Rules(page.layer, page.spot)) do
		table.insert(list, { rule = index })
	end
	table.insert(list, { otherwise = true })
	if #list <= ns.RULES_MAX then
		table.insert(list, { add = true })
	end
	return list
end

function page:Show()
	self.heading:SetText(ns.BindKeys(self.layer, self.spot) .. " · Rules")
	local rules = ns.Rules(self.layer, self.spot)
	self.entries = Entries()
	self.at = math.max(1, math.min(self.at or 1, #self.entries))
	for index, line in ipairs(self.lines) do
		local entry = self.entries[index]
		line:SetShown(entry ~= nil)
		if entry then
			local on = index == self.at
			line.bg:SetShown(on)
			line.edge:SetShown(on)
			local action
			if entry.rule then
				local rule = rules[entry.rule]
				local when = ns.RuleCondition(rule.when)
				line.number:SetText(entry.rule)
				line.when:SetText(when and when.text or rule.when)
				action = rule.action
			elseif entry.otherwise then
				line.number:SetText("")
				line.when:SetText("Otherwise")
				action = ns.CombatAction(self.layer, self.spot)
			else
				line.number:SetText("")
				line.when:SetText("|cfff0b44c+ Add Rule|r")
			end
			line.icon:SetShown(action ~= nil and UI.ActionIcon(action) ~= nil)
			if action then
				line.icon:SetTexture(UI.ActionIcon(action))
			end
			line.action:SetText(entry.add and "" or (action and ns.ActionText(action) or "Not Bound: the game's own"))
		end
	end
	local names = {}
	for _, condition in ipairs(ns.RuleConditions()) do
		table.insert(names, condition.text)
	end
	self.conditions:SetText(table.concat(names, "\n"))
end

function page:OnPad(spot)
	local entry = self.entries and self.entries[self.at]
	local rules = Rules()
	if spot == "up" or spot == "down" then
		self.at = self.at + (spot == "up" and -1 or 1)
	elseif spot == "bottom" and entry then
		if entry.otherwise then
			UI.EditButton(self.layer, self.spot, self)
			return true
		end
		UI.PickRule(entry.rule)
		return true
	elseif spot == "left" and entry and entry.rule then
		table.remove(rules, entry.rule)
		ns.SetRules(self.layer, self.spot, rules)
	elseif (spot == "lt" or spot == "rt") and entry and entry.rule then
		local to = entry.rule + (spot == "lt" and -1 or 1)
		if rules[to] then
			rules[entry.rule], rules[to] = rules[to], rules[entry.rule]
			ns.SetRules(self.layer, self.spot, rules)
			self.at = to
		end
	elseif spot == "right" then
		UI.ShowPage(self.back or UI.KeybindingsPage)
		return true
	elseif spot == "lb" or spot == "rb" or spot == "menu" or spot == "l3" or spot == "view" then
		return false
	else
		return true
	end
	self:Show()
	return true
end
UI.AddPage(page)

-- The picker: a new rule asks when, then what; a rule picked again asks when (its own marked),
-- then what. B steps back.
function UI.PickRule(index)
	local rule = index and ns.Rules(page.layer, page.spot)[index]
	pick.index, pick.when = index, rule and rule.when
	pick.stage, pick.at, pick.top, pick.tabIndex = "when", 1, 1, 1
	UI.ShowPage(pick)
end

function pick:Build(frame)
	self.rows = {}
	self.heading = UI.Text(frame, "GameFontNormalHuge", C.text)
	self.heading:SetPoint("TOPLEFT", S.pad, -18)
	self.sub = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	self.sub:SetPoint("TOPLEFT", self.heading, "BOTTOMLEFT", 0, -4)
	self.tabText = UI.Text(frame, "GameFontHighlight", C.text)
	self.tabText:SetPoint("TOPLEFT", S.pad, -72)
	self.lines = {}
	for index = 1, VISIBLE do
		local line = CreateFrame("Button", nil, frame)
		UI.Name(line, "rules.pick.row")
		line:SetHeight(S.smallRow)
		line:SetPoint("TOPLEFT", S.pad, -100 - (index - 1) * S.smallRow)
		line:SetPoint("TOPRIGHT", -S.pad, -100 - (index - 1) * S.smallRow)
		line.bg = UI.Fill(line:CreateTexture(nil, "BACKGROUND"), C.selected)
		line.bg:SetAllPoints()
		line.icon = line:CreateTexture(nil, "ARTWORK")
		line.icon:SetSize(20, 20)
		line.icon:SetPoint("LEFT", 8, 0)
		line.text = UI.Text(line, "GameFontHighlight", C.text)
		line.text:SetPoint("LEFT", 36, 0)
		line.text:SetWidth(UI.WINDOW.width - 2 * S.pad - 48)
		line.text:SetJustifyH("LEFT")
		line.text:SetWordWrap(false)
		line:SetScript("OnClick", function()
			self.at = self.top + index - 1
			self:OnPad("bottom")
		end)
		self.lines[index] = line
	end
	self.empty = UI.Text(frame, "GameFontHighlight", C.muted)
	self.empty:SetPoint("TOPLEFT", S.pad + 8, -110)
	self.empty:SetText("Nothing here yet.")
end

function pick:Show()
	local name = ns.BindKeys(page.layer or "", page.spot or "bottom")
	if self.stage == "when" then
		self.heading:SetText(name .. " · Rule: when")
		self.sub:SetText("What has to be true for this rule. Rules are checked top to bottom; the first that's true acts.")
		self.tabText:SetText("")
		self.list = {}
		for _, condition in ipairs(ns.RuleConditions()) do
			local mark = condition.key == self.when and "  |cfff0b44c(now)|r" or ""
			table.insert(self.list, { when = condition.key, text = condition.text .. mark })
		end
	else
		local when = ns.RuleCondition(self.when)
		self.heading:SetText(name .. " · " .. (when and when.text or "") .. ": do")
		self.sub:SetText("A spell, an item, a macro or a key binding." .. (when and when.unit == "focus" and " Cast on your focus." or ""))
		local tabs = {}
		for index, tab in ipairs(PICK_TABS) do
			table.insert(tabs, index == self.tabIndex and ("|cfff0b44c" .. tab .. "|r") or tab)
		end
		self.tabText:SetText("{lt}  " .. table.concat(tabs, "  ") .. "  {rt}")
		local source = UI.EditorChoices and UI.EditorChoices[self.tabIndex]
		self.list = {}
		for _, entry in ipairs(source and source() or {}) do
			if entry.header or ns.RuleActionAllowed(entry.action) then
				table.insert(self.list, entry)
			end
		end
	end
	if self.list[self.at] and self.list[self.at].header then
		self.at = self.at + 1
	end
	self.at = math.max(1, math.min(self.at, #self.list))
	if self.at < self.top then
		self.top = self.at
	elseif self.at > self.top + VISIBLE - 1 then
		self.top = self.at - VISIBLE + 1
	end
	for index, line in ipairs(self.lines) do
		local entry = self.list[self.top + index - 1]
		line:SetShown(entry ~= nil)
		if entry then
			line.icon:SetShown(entry.icon ~= nil or entry.atlas ~= nil)
			if entry.atlas then
				line.icon:SetAtlas(entry.atlas)
			elseif entry.icon then
				line.icon:SetTexture(entry.icon)
			end
			line.text:SetText(entry.header and ("|cff9aa3ad" .. entry.header:upper() .. "|r") or entry.text or "?")
			line.bg:SetShown(not entry.header and self.top + index - 1 == self.at)
		end
	end
	self.scroll = self.scroll or UI.ScrollBar(self.lines[1], self.lines[VISIBLE])
	self.scroll:Set(self.top, VISIBLE, #self.list)
	self.empty:SetShown(#self.list == 0)
end

function pick:OnPad(spot)
	if spot == "up" or spot == "down" then
		local step = spot == "up" and -1 or 1
		local at = self.at + step
		if self.list[at] and self.list[at].header then
			at = at + step
		end
		self.at = math.max(1, math.min(#self.list, at))
	elseif (spot == "lt" or spot == "rt") and self.stage == "what" then
		self.tabIndex = (self.tabIndex - 1 + (spot == "lt" and -1 or 1)) % #PICK_TABS + 1
		self.at, self.top = 1, 1
	elseif spot == "bottom" then
		local entry = self.list[self.at]
		if not entry or entry.header then
			return true
		end
		if self.stage == "when" then
			self.when, self.stage, self.at, self.top = entry.when, "what", 1, 1
		else
			local rules = Rules()
			local rule = { when = self.when, action = entry.action }
			if self.index and rules[self.index] then
				rules[self.index] = rule
			else
				table.insert(rules, rule)
			end
			ns.SetRules(page.layer, page.spot, rules)
			UI.ShowPage(page)
			return true
		end
	elseif spot == "right" then
		if self.stage == "what" then
			self.stage, self.at, self.top = "when", 1, 1
		else
			UI.ShowPage(page)
			return true
		end
	elseif spot == "lb" or spot == "rb" or spot == "menu" or spot == "l3" then
		return false
	else
		return true
	end
	self:Show()
	return true
end
UI.AddPage(pick)
