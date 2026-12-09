-- Targeting › Interact Button (Core/Interact.lua): what X does, case by case. The list shows
-- X's checks in their order: what soft interact points at (always the game's), the cases set
-- for this spec, then everything else (the game's). A changes a row, X removes a case, Y puts a
-- row back to its default; Add Case opens the picker on the cases still free, then a spell or
-- an item.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local ASIDE_W = 280
local LINES = 16

local page = { section = "Targeting", tab = "Interact Button", title = "Targeting",
	sub = "What {left} (Interact) does, case by case. Only the cases you set change; the rest stay the game's.",
	at = 1, hints = { { "bottom", "Change" }, { "right", "Back" }, { "left", "Remove Case" },
		{ "top", "Reset To Default" }, { "ltrt", "Tab" }, { "lbrb", "Section" } } }
UI.InteractPage = page

local GAME = "Game's Interact"
local ABOUT_ON = "Off to start: {left} is the game's own Interact. On: the cases below change what {left} does, and "
	.. "everything else stays the game's."
local ABOUT_FRONT = "Loot, herbs, chests, NPCs: whatever soft interact points at goes to the game's Interact "
	.. "first. Padline can't tell those apart, so this row can't change."
local ABOUT_ELSE = "No target, a friendly target with no case, a dead enemy (loot): the game's Interact, as before."
local ABOUT_ATTACK = "Auto attack starts with the spell, as the game's Attack does."
local ABOUT_ADD = "Adds a case Padline can tell apart: who your target or focus is, and whether you're in a fight."

-- The rows, in order: { kind, label, value, icon, about, key, indent }.
local function Entries()
	local settings = ns.Interact()
	local list = {
		{ kind = "on", label = "Use Padline's Interact Button", value = settings.on and "On" or "Off", about = ABOUT_ON,
			default = "Off" },
		{ kind = "game", label = "Something in front of you", value = GAME, about = ABOUT_FRONT, gameRow = true },
	}
	for _, entry in ipairs(ns.InteractCases()) do
		local action = entry.case.action
		table.insert(list, { kind = "case", label = entry.when.name, value = ns.ActionText(action),
			icon = UI.ActionIcon(action), key = entry.when.key,
			about = entry.when.about .. " Casts on your " .. entry.when.unit .. "." , default = GAME })
		if entry.when.enemy then
			table.insert(list, { kind = "attack", label = "Start Attack Too", value = entry.case.attack ~= false and "On" or "Off",
				key = entry.when.key, about = ABOUT_ATTACK, indent = true, default = "On" })
		end
	end
	table.insert(list, { kind = "game", label = "Anything else", value = GAME, about = ABOUT_ELSE, gameRow = true })
	if #ns.InteractFree() > 0 then
		table.insert(list, { kind = "add", label = "+ Add Case", value = #ns.InteractFree() .. " left", about = ABOUT_ADD })
	end
	return list
end

local function MakeLine(parent, index)
	local line = CreateFrame("Button", nil, parent)
	UI.Name(line, "interact.row")
	line:SetHeight(index == 1 and S.row or S.smallRow)
	line.highlight = UI.Fill(line:CreateTexture(nil, "BACKGROUND"), C.selected)
	line.highlight:SetAllPoints()
	line.edge = UI.Fill(line:CreateTexture(nil, "ARTWORK"), C.gold)
	line.edge:SetPoint("TOPLEFT")
	line.edge:SetPoint("BOTTOMLEFT")
	line.edge:SetWidth(3)
	line.label = UI.Text(line, "GameFontHighlight", C.text)
	line.label:SetJustifyH("LEFT")
	line.label:SetWordWrap(false)
	line.tag = UI.Text(line, "GameFontNormalSmall", C.muted)
	line.tag:SetText("GAME")
	line.icon = line:CreateTexture(nil, "ARTWORK")
	line.icon:SetSize(20, 20)
	line.value = UI.Text(line, "GameFontHighlight", C.text)
	line.value:SetPoint("RIGHT", -12, 0)
	line.value:SetJustifyH("RIGHT")
	line.value:SetWidth(220)
	line.value:SetWordWrap(false)
	line.icon:SetPoint("RIGHT", line.value, "LEFT", -6, 0)
	return line
end

function page:Build(frame)
	self.rows = {}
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
	previewTitle:SetText("PREVIEW")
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
	aboutTitle:SetText("ABOUT THIS ROW")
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
	UI.Name(body, "interact.body")
	body:SetPoint("TOPLEFT", S.pad, -76)
	body:SetPoint("BOTTOMRIGHT", aside, "BOTTOMLEFT", -S.pad, S.pad)
	self.lines = {}
	self.listTitle = UI.Text(body, "GameFontNormalSmall", C.muted)
	self.listTitle:SetText("WHEN YOU PRESS {left} · CHECKED TOP TO BOTTOM")
	for index = 1, LINES do
		self.lines[index] = MakeLine(body, index)
		local line = self.lines[index]
		line:SetPoint("LEFT", body, "LEFT")
		line:SetPoint("RIGHT", body, "RIGHT")
		line:SetScript("OnClick", function()
			self.at = index
			self:OnPad("bottom")
		end)
	end
end

function page:Show()
	self.entries = Entries()
	self.at = math.max(1, math.min(self.at or 1, #self.entries))
	local y = 0
	for index, line in ipairs(self.lines) do
		local entry = self.entries[index]
		line:SetShown(entry ~= nil)
		if index == 2 then
			y = y + 10
			self.listTitle:ClearAllPoints()
			self.listTitle:SetPoint("TOPLEFT", self.lines[1]:GetParent(), "TOPLEFT", 2, -y)
			y = y + S.header
		end
		if entry then
			line:ClearAllPoints()
			line:SetPoint("TOPLEFT", line:GetParent(), "TOPLEFT", 0, -y)
			line:SetPoint("TOPRIGHT", line:GetParent(), "TOPRIGHT", 0, -y)
			y = y + line:GetHeight()
			line.label:ClearAllPoints()
			line.label:SetPoint("LEFT", entry.indent and 36 or 12, 0)
			line.label:SetText(entry.label)
			local color = entry.kind == "add" and C.gold or C.text
			line.label:SetTextColor(color[1], color[2], color[3], 1)
			line.tag:ClearAllPoints()
			line.tag:SetPoint("LEFT", line.label, "RIGHT", 8, 0)
			line.tag:SetShown(entry.gameRow == true)
			line.value:SetText(entry.value)
			local valueColor = entry.gameRow and C.muted or C.text
			line.value:SetTextColor(valueColor[1], valueColor[2], valueColor[3], 1)
			line.icon:SetShown(entry.icon ~= nil or entry.atlas ~= nil)
			if entry.atlas then
				line.icon:SetAtlas(entry.atlas)
			elseif entry.icon then
				line.icon:SetTexture(entry.icon)
			end
			local on = index == self.at
			line.highlight:SetShown(on)
			line.edge:SetShown(on)
		end
	end
	local entry = self.entries[self.at]
	self.aboutName:SetText(entry and entry.label or "")
	self.about:SetText(entry and entry.about or "")
	self.default:SetText(entry and entry.default and ("Default: " .. entry.default) or "")
	-- The preview: what X does right now, with what you have targeted.
	local case = ns.InteractPick()
	if case then
		self.previewText:SetText("{left} now: " .. ns.ActionText(case.action))
		self.previewIcon:SetTexture(UI.ActionIcon(case.action))
	else
		self.previewText:SetText("{left} now: " .. GAME)
		self.previewIcon:SetTexture(ns.GAME_FACE and ns.GAME_FACE.left.texture or nil)
	end
end

function page:OnPad(spot)
	local entry = self.entries and self.entries[self.at]
	if spot == "up" or spot == "down" then
		self.at = math.max(1, math.min(#self.entries, self.at + (spot == "up" and -1 or 1)))
	elseif not entry then
		return false
	elseif spot == "bottom" or spot == "dleft" or spot == "dright" then
		if entry.kind == "on" then
			ns.SetInteractOn(not ns.Interact().on)
		elseif entry.kind == "attack" then
			local case = ns.Interact().cases[entry.key]
			ns.SetInteractAttack(entry.key, case.attack == false)
		elseif spot ~= "bottom" then
			return true
		elseif entry.kind == "case" then
			UI.PickInteract(entry.key)
			return true
		elseif entry.kind == "add" then
			UI.PickInteract(nil)
			return true
		end
	elseif spot == "left" then
		if entry.kind ~= "case" then
			return true
		end
		ns.RemoveInteractCase(entry.key)
	elseif spot == "top" then
		if entry.kind == "on" then
			ns.SetInteractOn(false)
		elseif entry.kind == "attack" then
			ns.SetInteractAttack(entry.key, true)
		elseif entry.kind == "case" then
			ns.RemoveInteractCase(entry.key)
		end
	else
		return false
	end
	self:Show()
	return true
end
UI.AddPage(page)

-- The picker: Add Case first asks when (the cases still free), then what (a spell or an item).
-- Changing a case goes straight to what. B steps back.
local pick = { section = "Targeting", tab = "Interact Pick", hidden = true, at = 1, top = 1, tabIndex = 1,
	hints = { { "bottom", "Choose" }, { "right", "Back" }, { "ltrt", "Spells / Items" } } }
local PICK_TABS = { "Spells", "Items" }
local VISIBLE = 13

function UI.PickInteract(key)
	pick.key, pick.adding = key, key == nil
	pick.stage = key and "what" or "when"
	pick.at, pick.top, pick.tabIndex = 1, 1, 1
	UI.ShowPage(pick)
end

function pick:Build(frame)
	self.rows = {}
	self.heading = UI.Text(frame, "GameFontNormalHuge", C.text)
	self.heading:SetPoint("TOPLEFT", S.pad, -18)
	self.sub = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	self.sub:SetPoint("TOPLEFT", self.heading, "BOTTOMLEFT", 0, -4)
	self.sub:SetWidth(UI.WINDOW.width - 2 * S.pad)
	self.sub:SetJustifyH("LEFT")
	self.tabText = UI.Text(frame, "GameFontHighlight", C.text)
	self.tabText:SetPoint("TOPLEFT", S.pad, -72)
	self.lines = {}
	for index = 1, VISIBLE do
		local line = CreateFrame("Button", nil, frame)
		UI.Name(line, "interact.pick.row")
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
	if self.stage ~= "what" or not ns.INTERACT[self.key or ""] then
		self.stage, self.adding = "when", true
	end
	if self.stage == "when" then
		self.heading:SetText("Add Case: when")
		self.sub:SetText("Padline can tell only who your target or focus is, and whether you're in a fight. "
			.. "Whatever is in front of you (loot, herbs, NPCs) always goes to the game first.")
		self.tabText:SetText("")
		self.list = {}
		for _, when in ipairs(ns.InteractFree()) do
			table.insert(self.list, { when = when, text = when.name .. "  |cff9aa3ad" .. when.about .. "|r" })
		end
	else
		local when = ns.INTERACT[self.key]
		self.heading:SetText(when.name .. ": what")
		self.sub:SetText("A spell or an item, cast on your " .. when.unit .. ".")
		self.tabText:SetText("{lt}  " .. (self.tabIndex == 1 and "|cfff0b44cSpells|r  Items" or "Spells  |cfff0b44cItems|r")
			.. "  {rt}")
		local source = self.tabIndex == 1 and UI.SpellChoices or UI.ItemChoices
		self.list = source and source() or {}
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
		self.tabIndex = self.tabIndex == 1 and 2 or 1
		self.at, self.top = 1, 1
	elseif spot == "bottom" then
		local entry = self.list[self.at]
		if not entry or entry.header then
			return true
		end
		if self.stage == "when" then
			self.key, self.stage, self.at, self.top = entry.when.key, "what", 1, 1
		else
			ns.SetInteractCase(self.key, entry.action)
			UI.ShowPage(page)
			return true
		end
	elseif spot == "right" then
		if self.stage == "what" and self.adding then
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
