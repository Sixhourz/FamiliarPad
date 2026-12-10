-- Button rules (Advanced view): what one button does on one layer, by what's going on, checked
-- top to bottom at the press (Core/Rules.lua). Reached from Quick Bind's Choose Action with R3.
--   Rows: each rule (When, Do), Otherwise (the In Combat action), + Add Rule.
--   A on a rule shows three rows under it: Change (when, then what), Move Up, Move Down (only
--   where it can move); B hides them, then goes back to Keybindings. X deletes a rule and the
--   panel says which went. L2 / R2 do nothing: they are the tab buttons on every other page
--   (redesign group 2, board G2Rules). Otherwise is chosen on the real bar (Quick Bind).
--   L1 / R1 and Search work here as everywhere, and the prompt line says so.
-- The picker asks when (the conditions you can use), then what: Spells, Items, Macros or
-- Special actions, with LT / RT.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local page = { section = "Keybindings", tab = "Rules", hidden = true, advanced = true, at = 1, layer = "", spot = "bottom",
	hints = {} }
local pick = { section = "Keybindings", tab = "Rule Pick", hidden = true, advanced = true, at = 1, top = 1, tabIndex = 1,
	hints = { { "view", "Search" }, { "lbrb", "Section" }, { "ltrt", "Tab" }, { "bottom", "Choose" }, { "right", "Back" } } }
local LINES = ns.RULES_MAX + 1 + 3 -- (the rules, Otherwise, and a rule's three rows while open)
local VISIBLE = 13
local PICK_TABS = { "Spells", "Items", "Macros", "Special actions" }

-- Opens the rules of a button; B goes back to from (Keybindings › Binds).
function UI.EditRules(layer, spot, from)
	page.layer, page.spot, page.back, page.at, page.open = layer, spot, from, 1, nil
	UI.ShowPage(page)
end

local function Rules()
	return ns.CopyTable and ns.CopyTable(ns.Rules(page.layer, page.spot)) or ns.Rules(page.layer, page.spot)
end

local function Line(parent, index)
	local line = UI.ListRow(parent, "rules.row")
	line:SetPoint("TOPLEFT", 0, -S.row * index)
	line:SetPoint("TOPRIGHT", 0, -S.row * index)
	UI.Line(line, "TOP")
	line.number = UI.Text(line, "GameFontHighlightSmall", C.muted)
	line.sub = UI.Text(line, "GameFontHighlight", C.text)
	line.sub:SetPoint("LEFT", 62, 0)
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
	line.action:SetWidth(UI.COLUMN.width - 360 - 22 - 8 - 12)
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
	title:SetText("Conditions you can use")
	self.conditions = UI.Text(aside, "GameFontHighlight", C.text)
	self.conditions:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
	self.conditions:SetWidth(240)
	self.conditions:SetJustifyH("LEFT")
	self.note = UI.Text(aside, "GameFontHighlightSmall", C.muted)
	self.note:SetPoint("BOTTOMLEFT", S.pad, S.pad)
	self.note:SetWidth(240)
	self.note:SetJustifyH("LEFT")
	self.note:SetText("An Out of Combat action, when the button has one, still comes first out of a fight. A set holding a ring has no rules: the ring opens on the press.")
	-- What the last X did, in words (the Style board's result line).
	local result = CreateFrame("Frame", nil, aside)
	UI.Name(result, "rules.result")
	result:SetPoint("BOTTOMLEFT", self.note, "TOPLEFT", 0, 14)
	result:SetSize(240, S.smallRow * 2)
	UI.Background(result, C.box)
	local edge = result:CreateTexture(nil, "ARTWORK")
	edge:SetColorTexture(C.text[1], C.text[2], C.text[3], 1)
	edge:SetPoint("TOPLEFT")
	edge:SetPoint("BOTTOMLEFT")
	edge:SetWidth(3)
	result.text = UI.Text(result, "GameFontHighlightSmall", C.text)
	result.text:SetPoint("TOPLEFT", 12, -8)
	result.text:SetWidth(220)
	result.text:SetJustifyH("LEFT")
	result:Hide()
	self.result = result

	local box = CreateFrame("Frame", nil, frame)
	UI.Name(box, "rules.box")
	box:SetPoint("TOPLEFT", S.pad + 8, -UI.PAGE_TOP)
	box:SetWidth(UI.COLUMN.width)
	box:SetHeight(S.row * (LINES + 1))
	local head = CreateFrame("Frame", nil, box)
	UI.Name(head, "rules.head")
	head:SetHeight(S.row)
	head:SetPoint("TOPLEFT")
	head:SetPoint("TOPRIGHT")
	UI.Background(head, C.box)
	local when = UI.Text(head, "GameFontNormalSmall", C.muted)
	when:SetPoint("LEFT", 40, 0)
	when:SetText("When")
	local doText = UI.Text(head, "GameFontNormalSmall", C.muted)
	doText:SetPoint("LEFT", 360, 0)
	doText:SetText("Do")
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

-- The rows: rules (the open one with its three rows), then Otherwise, then + Add Rule (while
-- there's room).
local function Entries()
	local list = {}
	local rules = ns.Rules(page.layer, page.spot)
	for index in ipairs(rules) do
		table.insert(list, { rule = index })
		if page.open == index then
			table.insert(list, { rule = index, sub = "change", text = "Change" })
			if index > 1 then
				table.insert(list, { rule = index, sub = "up", text = "Move Up" })
			end
			if index < #rules then
				table.insert(list, { rule = index, sub = "down", text = "Move Down" })
			end
		end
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
			UI.ListRowOn(line, on)
			local action
			line.sub:SetText(entry.sub and entry.text or "")
			line.number:SetShown(not entry.sub)
			line.when:SetShown(not entry.sub)
			line.action:SetShown(not entry.sub)
			if entry.sub then
				line.icon:Hide()
			elseif entry.rule then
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
				line.when:SetText("+ Add Rule")
			end
			if not entry.sub then
				line.icon:SetShown(action ~= nil and UI.ActionIcon(action) ~= nil)
				if action then
					line.icon:SetTexture(UI.ActionIcon(action))
				end
				line.action:SetText(entry.add and "" or (action and ns.ActionText(action) or "Not Bound: the game's own"))
			end
		end
	end
	self.result:SetShown(self.message ~= nil)
	self.result.text:SetText(self.message or "")
	self.message = nil
	UI.SetHints(self:HintsFor(self.entries[self.at]))
	local names = {}
	for _, condition in ipairs(ns.RuleConditions()) do
		table.insert(names, condition.text)
	end
	self.conditions:SetText(table.concat(names, "\n"))
end

-- The prompt line: only what works on the row with focus, in the fixed order.
function page:HintsFor(entry)
	local list = { { "view", "Search" }, { "lbrb", "Section" } }
	if entry and entry.rule and not entry.sub then
		table.insert(list, { "left", "Delete Rule" })
	end
	if entry then
		table.insert(list, { "bottom", entry.sub and entry.text or entry.add and "Add Rule" or "Change" })
	end
	table.insert(list, { "right", "Back" })
	return list
end

local function Said(rule)
	local when = rule and ns.RuleCondition(rule.when)
	return ("%s: %s"):format(when and when.text or (rule and rule.when) or "?", rule and rule.action and ns.ActionText(rule.action) or "?")
end

function page:OnPad(spot)
	local entry = self.entries and self.entries[self.at]
	local rules = Rules()
	if spot == "up" or spot == "down" then
		local count = #(self.entries or {})
		if count > 0 then
			self.at = (self.at - 1 + (spot == "up" and -1 or 1)) % count + 1
		end
	elseif spot == "bottom" and entry then
		if entry.otherwise then
			-- (What the button does when no rule fits: chosen on the real bar, then back here.)
			UI.QuickBind.Enter({ choose = { layer = self.layer, spot = self.spot }, back = self })
			return true
		elseif entry.add then
			UI.PickRule(nil)
			return true
		elseif entry.sub == "change" then
			self.open = nil
			UI.PickRule(entry.rule)
			return true
		elseif entry.sub then
			-- (Focus follows the rule and stays on the same row, so the press can be repeated.)
			local to = entry.rule + (entry.sub == "up" and -1 or 1)
			if rules[to] then
				rules[entry.rule], rules[to] = rules[to], rules[entry.rule]
				ns.SetRules(self.layer, self.spot, rules)
				self.open = to
				self.entries = Entries()
				for index, each in ipairs(self.entries) do
					if each.rule == to and each.sub == entry.sub then
						self.at = index
					end
				end
				if not self.entries[self.at] or self.entries[self.at].sub ~= entry.sub then
					-- (it reached the end: Move Up or Move Down is gone, so stay on Change)
					for index, each in ipairs(self.entries) do
						if each.rule == to and each.sub == "change" then
							self.at = index
						end
					end
				end
			end
		else
			self.open = entry.rule
			self.at = self.at + 1 -- (focus on Change)
		end
	elseif spot == "left" and entry and entry.rule and not entry.sub then
		self.message = ("Rule %d went: %s."):format(entry.rule, Said(rules[entry.rule]))
		table.remove(rules, entry.rule)
		ns.SetRules(self.layer, self.spot, rules)
		self.open = nil
	elseif spot == "right" then
		if self.open then
			for index, each in ipairs(self.entries) do
				if each.rule == self.open and not each.sub then
					self.at = index
				end
			end
			self.open = nil
		else
			UI.ShowPage(self.back or UI.BindsPage)
			return true
		end
	elseif spot == "lb" or spot == "rb" or spot == "menu" or spot == "l3" or spot == "view" then
		return false
	else
		return true -- (L2 / R2 included: no tabs here, so they do nothing)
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
	-- The four lists as tabs, L2 and R2 at the ends (the shared tab widget).
	local strip = CreateFrame("Frame", nil, frame)
	UI.Name(strip, "rules.pick.tabs")
	strip:SetPoint("TOPLEFT", S.pad + 8, -UI.PAGE_TOP + 8)
	strip:SetSize(UI.COLUMN.width, S.tabs - 6)
	self.strip = strip
	self.tabPrev = UI.Text(strip, "GameFontHighlightSmall", C.text)
	self.tabPrev.keySize = 20
	self.tabPrev:SetPoint("LEFT")
	self.tabPrev:SetText("{lt}")
	self.tabs = {}
	local previous = self.tabPrev
	for index, name in ipairs(PICK_TABS) do
		local tab = UI.Tab(strip, function()
			self.tabIndex, self.at, self.top = index, 1, 1
			self:Show()
		end, "rules.pick.tab")
		tab:SetHeight(S.tabs - 6)
		tab:SetPoint("LEFT", previous, "RIGHT", 6, 0)
		UI.TabShow(tab, name, false)
		tab:SetWidth(tab.label:GetStringWidth() + 24)
		self.tabs[index] = tab
		previous = tab
	end
	self.tabNext = UI.Text(strip, "GameFontHighlightSmall", C.text)
	self.tabNext.keySize = 20
	self.tabNext:SetPoint("LEFT", previous, "RIGHT", 6, 0)
	self.tabNext:SetText("{rt}")
	UI.PickLines(self, frame, { visible = VISIBLE, height = S.row, name = "rules.pick.row", width = UI.COLUMN.width,
		place = function(line, index)
			line:SetPoint("TOPLEFT", S.pad + 8, -UI.PAGE_TOP - S.tabs - 4 - (index - 1) * S.row)
			line:SetWidth(UI.COLUMN.width)
		end,
		choose = function() self:OnPad("bottom") end })
end

function pick:Show()
	local name = ns.BindKeys(page.layer or "", page.spot or "bottom")
	if self.stage == "when" then
		self.heading:SetText(name .. " · Rule: when")
		self.sub:SetText("What has to be true for this rule. Rules are checked top to bottom; the first that's true acts.")
		self.strip:Hide()
		self.list = {}
		for _, condition in ipairs(ns.RuleConditions()) do
			local mark = condition.key == self.when and "  |cff9aa3ad(now)|r" or ""
			table.insert(self.list, { when = condition.key, text = condition.text .. mark })
		end
	else
		local when = ns.RuleCondition(self.when)
		self.heading:SetText(name .. " · " .. (when and when.text or "") .. ": do")
		self.sub:SetText("A spell, an item, a macro or a key binding." .. (when and when.unit == "focus" and " Cast on your focus." or ""))
		self.strip:Show()
		for index, tab in ipairs(self.tabs) do
			UI.TabShow(tab, nil, index == self.tabIndex)
		end
		local source = UI.EditorChoices and UI.EditorChoices[self.tabIndex]
		self.list = {}
		for _, entry in ipairs(source and source() or {}) do
			if entry.header or ns.RuleActionAllowed(entry.action) then
				table.insert(self.list, entry)
			end
		end
	end
	UI.PickDraw(self)
	local hints = { { "view", "Search" }, { "lbrb", "Section" } }
	if self.stage == "what" then
		table.insert(hints, { "ltrt", "Tab" })
	end
	table.insert(hints, { "bottom", "Choose" })
	table.insert(hints, { "right", "Back" })
	self.hints = hints
	UI.SetHints(hints)
end

function pick:OnPad(spot)
	if UI.PickMove(self, spot) then
		-- (moved)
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
	elseif spot == "lb" or spot == "rb" or spot == "menu" or spot == "l3" or spot == "view" then
		return false
	else
		return true
	end
	self:Show()
	return true
end
UI.AddPage(pick)
