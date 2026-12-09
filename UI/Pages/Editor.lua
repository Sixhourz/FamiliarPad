-- The button editor: what one button does on one layer. On the left, which action is being
-- set (In Combat, Out of Combat, Hold) and what each is now; on the right, the actions to
-- pick from, in tabs: Spells (by spellbook tab, with icons), Items (in your bags), Macros,
-- Key Bindings (the game's own commands) and None. A sets the action, X unbinds it, D-pad
-- left and right change which action is being set, LT and RT change tab, B goes back.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local TABS = { "Spells", "Items", "Macros", "Key Bindings", "Rings", "Game Default" }
local NONE = #TABS
local WHICH_LABEL = { combat = "In Combat", idle = "Out of Combat", hold = "Hold" }
local VISIBLE = 12
local LIST_W = 600

-- The game's commands a button can do, by their binding names.
UI.COMMANDS = {
	"JUMP", "INTERACTTARGET", "BACK", "INSPECT", "TARGETNEARESTENEMY", "TARGETNEARESTFRIEND", "TARGETNEARESTENEMYPLAYER",
	"TARGETNEARESTFRIENDPLAYER", "ASSISTTARGET", "FOCUSTARGET", "TARGETSELF", "SITORSTAND",
	"STOPCASTING", "STOPATTACK",
}

local page = { section = "Keybindings", tab = "Edit", hidden = true, which = "combat", tabIndex = 1, layer = "", spot = "bottom", at = 1, top = 1,
	hints = { { "bottom", "Choose" }, { "right", "Back" }, { "left", "Unbind Key" }, { "ltrt", "Tab" },
		{ "dpadlr", "In Combat / Out of Combat / Hold" } } }

-- The choices of a tab: a list of { action, text, icon } and { header = text, icon }.
local function Spells()
	local list = {}
	local book = C_SpellBook
	if not (book and book.GetNumSpellBookSkillLines) then
		return list
	end
	local bank = Enum.SpellBookSpellBank.Player
	-- Every skill line the game's own spellbook shows (Forever's Blizzard_SpellBookFrame, camelot:
	-- every line not shouldHide), and the same rank filter it uses with Show All Spell Ranks off
	-- (C_SpellBook.IsSpellBookItemLowRank). the author, 8 Dec: only General and one spec showed, and
	-- ranks repeated. The lines seen go to the debug log (layer "ui").
	local seen, byName = {}, {}
	for line = 1, book.GetNumSpellBookSkillLines() do
		local info = book.GetSpellBookSkillLineInfo(line)
		if info then
			table.insert(seen, ("%s %d%s"):format(tostring(info.name), info.numSpellBookItems or 0,
				info.shouldHide and " hidden" or ""))
		end
		if info and (info.numSpellBookItems or 0) > 0 and not info.shouldHide then
			local header = { header = info.name, icon = info.iconID }
			table.insert(list, header)
			-- (One row a spell, its highest rank. the author, 8 Dec: Blessing of Might showed four times.)
			for index = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
				local item = book.GetSpellBookItemInfo(index, bank)
				local low = book.IsSpellBookItemLowRank and book.IsSpellBookItemLowRank(index, bank)
				if item and item.spellID and not item.isPassive and not low and item.itemType == Enum.SpellBookItemType.Spell then
					local rank = tonumber((item.subName or ""):match("%d+")) or 0
					local entry = byName[item.name]
					if not entry then
						entry = { text = item.name, rank = -1 }
						byName[item.name] = entry
						table.insert(list, entry)
					end
					if rank >= entry.rank then
						entry.rank, entry.icon = rank, item.iconID
						entry.action = { kind = "spell", id = item.spellID }
					end
				end
			end
			if list[#list] == header then
				table.remove(list) -- (a tab of passives only)
			end
		end
	end
	ns.Log("ui", "spells tab: skill lines %s", table.concat(seen, ", "))
	return list
end

local function Items()
	local list, seen = {}, {}
	for bag = 0, 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local link = C_Container.GetContainerItemLink(bag, slot)
			local itemID = link and tonumber(link:match("item:(%d+)"))
			if itemID and not seen[itemID] then
				seen[itemID] = true
				local action = { kind = "item", id = itemID }
				table.insert(list, { action = action, text = ns.ActionText(action), icon = UI.ActionIcon(action) })
			end
		end
	end
	table.sort(list, function(a, b) return a.text < b.text end)
	return list
end

local function Macros()
	local list = {}
	local account, character = GetNumMacros()
	local function Add(index)
		local name, icon = GetMacroInfo(index)
		if name then
			table.insert(list, { action = { kind = "macro", name = name }, text = name, icon = icon })
		end
	end
	for index = 1, account do
		Add(index)
	end
	for index = 121, 120 + character do
		Add(index)
	end
	return list
end

-- (What the game's own two do, which their one word doesn't say.)
local COMMAND_NOTE = { BACK = "Stop Casting, Cancel, Clear Target", INSPECT = "The Target's Menu" }
local function Commands()
	local list = {}
	for _, name in ipairs(UI.COMMANDS) do
		-- (Only those Padline's button can fire: a slash command, or the game's own Jump and
		-- Interact buttons.)
		if ns.CanFireCommand(name) then
			local action = { kind = "command", name = name }
			local note = COMMAND_NOTE[name]
			table.insert(list, { action = action, icon = UI.ActionIcon(action), atlas = UI.ActionAtlas(action),
				text = ns.ActionText(action) .. (note and ("  |cff9aa3ad" .. note .. "|r") or "") })
		end
	end
	for _, name in ipairs(ns.SPECIAL_ORDER or {}) do
		local action = { kind = "special", name = name }
		table.insert(list, { action = action, text = ns.ActionText(action), icon = UI.ActionIcon(action) })
	end
	return list
end
-- Rings open while the button is held (Core/Rings.lua); a ring with nothing in it says so.
local function Rings()
	local list = {}
	for _, id in ipairs(ns.RING_ORDER or {}) do
		local ring = ns.rings[id]
		if ring then
			local action = { kind = "ring", name = id }
			local text = ns.ActionText(action) .. (#ring.slices == 0 and "  |cff6b7480(empty)|r" or ("  |cff9aa3b5" .. #ring.slices .. "|r"))
			table.insert(list, { action = action, text = text, icon = UI.ActionIcon(action) })
		end
	end
	return list
end
local SOURCES = { Spells, Items, Macros, Commands, Rings, function() return {} end }
-- (The Interact Button's picker offers the same spells and items.)
UI.SpellChoices, UI.ItemChoices = Spells, Items
UI.EditorChoices = SOURCES -- (and Button rules' picker: Spells, Items, Macros, Key Bindings)

local function MakeLine(parent)
	local line = CreateFrame("Button", nil, parent)
	UI.Name(line, "editor.row")
	line:SetHeight(S.row)
	line.bg = UI.Fill(line:CreateTexture(nil, "BACKGROUND"), C.selected)
	line.bg:SetAllPoints()
	line.icon = line:CreateTexture(nil, "ARTWORK")
	line.icon:SetSize(24, 24)
	line.icon:SetPoint("LEFT", 10, 0)
	line.text = UI.Text(line, "GameFontHighlight", C.text)
	line.text:SetPoint("LEFT", line.icon, "RIGHT", 10, 0)
	line.text:SetWidth(LIST_W - 60)
	line.text:SetJustifyH("LEFT")
	line.text:SetWordWrap(false)
	return line
end

function page:Build(frame)
	self.rows = {}
	self.heading = UI.Text(frame, "GameFontNormalHuge", C.text)
	self.heading:SetPoint("TOPLEFT", S.pad, -18)
	self.sub = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	self.sub:SetPoint("TOPLEFT", self.heading, "BOTTOMLEFT", 0, -4)

	local left = CreateFrame("Frame", nil, frame)
	UI.Name(left, "editor.which")
	left:SetPoint("TOPLEFT", S.pad, -100)
	left:SetSize(360, 3 * S.row)
	-- (What changes which of the three is being set, said right on them: the author, 8 Dec, saw no way
	-- to move between them. The one being set has the gold edge every selected row has.)
	local whichTitle = UI.Text(frame, "GameFontNormalSmall", C.muted)
	whichTitle.keySize = 16
	whichTitle:SetPoint("BOTTOMLEFT", left, "TOPLEFT", 0, 4)
	whichTitle:SetText("SETTING  {dpadlr}")
	self.whichRows = {}
	for index, which in ipairs(ns.WHICH) do
		local row = CreateFrame("Button", nil, left)
		UI.Name(row, "editor.which.row")
		row:SetHeight(S.row)
		row:SetPoint("TOPLEFT", 0, -(index - 1) * S.row)
		row:SetPoint("TOPRIGHT", 0, -(index - 1) * S.row)
		row.bg = UI.Fill(row:CreateTexture(nil, "BACKGROUND"), C.box)
		row.bg:SetAllPoints()
		row.edge = UI.Fill(row:CreateTexture(nil, "ARTWORK"), C.gold)
		row.edge:SetPoint("TOPLEFT")
		row.edge:SetPoint("BOTTOMLEFT")
		row.edge:SetWidth(3)
		row.label = UI.Text(row, "GameFontHighlight", C.text)
		row.label:SetPoint("LEFT", 12, 0)
		row.label:SetText(WHICH_LABEL[which])
		row.value = UI.Text(row, "GameFontHighlight", C.muted)
		row.value:SetPoint("RIGHT", -12, 0)
		row.value:SetWidth(200)
		row.value:SetJustifyH("RIGHT")
		row.value:SetWordWrap(false)
		row:SetScript("OnClick", function()
			self.which = which
			self:Show()
		end)
		self.whichRows[which] = row
	end
	local note = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	note:SetPoint("TOPLEFT", left, "BOTTOMLEFT", 0, -12)
	note:SetWidth(360)
	note:SetJustifyH("LEFT")
	note:SetText("Out of Combat is empty: the button does its In Combat action out of a fight too.")
	-- (A slower button is always marked: one with a Hold acts on release.)
	self.holdNote = UI.Text(frame, "GameFontHighlightSmall", C.yellow)
	self.holdNote:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -8)
	self.holdNote:SetWidth(360)
	self.holdNote:SetJustifyH("LEFT")
	-- (Advanced view: the button's rules, opened with R3.)
	self.rulesNote = UI.Text(frame, "GameFontHighlightSmall", C.text)
	self.rulesNote:SetPoint("TOPLEFT", self.holdNote, "BOTTOMLEFT", 0, -8)
	self.rulesNote:SetWidth(360)
	self.rulesNote:SetJustifyH("LEFT")

	local right = CreateFrame("Frame", nil, frame)
	UI.Name(right, "editor.picker")
	right:SetPoint("TOPRIGHT", -S.pad, -100)
	right:SetSize(LIST_W, 30 + VISIBLE * S.row)
	local pickTitle = UI.Text(frame, "GameFontNormalSmall", C.muted)
	pickTitle.keySize = 16
	pickTitle:SetPoint("BOTTOMLEFT", right, "TOPLEFT", 0, 4)
	pickTitle:SetText("CHOOSE FROM  {lt} {rt}     LIST  {dpadud}")
	self.tabs = {}
	local previous
	for index, name in ipairs(TABS) do
		local tab = CreateFrame("Button", nil, right)
		UI.Name(tab, "tabs.tab")
		tab:SetSize(math.floor((LIST_W - #TABS + 1) / #TABS), 28)
		tab:SetPoint("TOPLEFT", previous or right, previous and "TOPRIGHT" or "TOPLEFT", previous and 1 or 0, 0)
		tab.bg = UI.Fill(tab:CreateTexture(nil, "BACKGROUND"), C.box)
		tab.bg:SetAllPoints()
		tab.label = UI.Text(tab, "GameFontHighlight", C.text)
		tab.label:SetPoint("CENTER")
		tab.label:SetText(name)
		tab:SetScript("OnClick", function()
			self.tabIndex = index
			self.at, self.top = 1, 1
			self:Show()
		end)
		self.tabs[index] = tab
		previous = tab
	end
	self.lines = {}
	for index = 1, VISIBLE do
		local line = MakeLine(right)
		line:SetPoint("TOPLEFT", 0, -34 - (index - 1) * S.row)
		line:SetPoint("TOPRIGHT", 0, -34 - (index - 1) * S.row)
		line:SetScript("OnClick", function()
			self.at = self.top + index - 1
			self:Choose()
		end)
		self.lines[index] = line
	end
	self.scroll = UI.ScrollBar(self.lines[1], self.lines[VISIBLE])
	self.empty = UI.Text(right, "GameFontHighlight", C.muted)
	self.empty:SetPoint("TOPLEFT", 10, -50)
	self.empty:SetWidth(LIST_W - 20)
	self.empty:SetJustifyH("LEFT")
end

-- Opens the editor on a button; B returns to from. From Keybindings' controller view it opens
-- right there (that page's EditInPlace, as ConsolePort's OverviewEditor); from anywhere else, as
-- its own page.
function UI.EditButton(layer, spot, from)
	if from and from.EditInPlace and from.frame and from.frame:IsShown() then
		return from:EditInPlace(layer, spot)
	end
	page.layer, page.spot, page.back = layer, spot, from
	page.which, page.at, page.top = "combat", 1, 1
	UI.ShowPage(page)
end

function page:Show()
	self.heading:SetText("Edit: " .. ns.BindKeys(self.layer, self.spot))
	local shoulder = ns.SHOULDER_SPOT[self.layer]
	self.sub:SetText(self.layer == "LBRB" and "In place of the game's Shortcuts button there while {lb} and {rb} are both held. Unbind Key gives it back."
		or shoulder and ("In place of the game's targeting button there while {%s} is held. Unbind Key gives it back."):format(shoulder)
		or ns.CrossbarSlot(self.layer, self.spot) and "In Combat is also the game's own crossbar slot for this button."
		or "This button has no crossbar slot: Padline keeps its action.")
	local bind = ns.GetBind(self.layer, self.spot) or {}
	for _, which in ipairs(ns.WHICH) do
		local row = self.whichRows[which]
		local action = which == "combat" and ns.CombatAction(self.layer, self.spot) or bind[which]
		row.value:SetText(action and ns.ActionText(action) or "Not Bound")
		UI.Fill(row.bg, which == self.which and C.selected or C.box)
		row.edge:SetShown(which == self.which)
	end
	if ns.HoldAction(self.layer, self.spot) then
		self.holdNote:SetText("Hold (half a second) is set: this button acts on release.")
	elseif bind.hold then
		self.holdNote:SetText("Hold is off: a key binding (Jump, Interact) can't share a button with Hold.")
	else
		self.holdNote:SetText("No Hold: this button acts the moment it goes down.")
	end
	local rules = #ns.Rules(self.layer, self.spot)
	self.rulesNote:SetShown(ns.db.advanced and true or false)
	self.rulesNote:SetText(("Rules: %s ({r3} opens them)"):format(rules > 0 and rules or "none"))
	self.hints = { { "bottom", "Choose" }, { "right", "Back" }, { "left", "Unbind Key" }, { "ltrt", "Tab" },
		{ "dpadlr", "In Combat / Out of Combat / Hold" } }
	if ns.db.advanced then
		table.insert(self.hints, { "r3", "Rules" })
	end
	for index, tab in ipairs(self.tabs) do
		UI.Fill(tab.bg, index == self.tabIndex and C.selected or C.box)
	end
	self.list = SOURCES[self.tabIndex]()
	-- (Headers can't be chosen: keep the cursor on a real choice.)
	if self.list[self.at] and self.list[self.at].header then
		self.at = self.at + 1
	end
	self.top = math.max(1, math.min(self.top or 1, (self.at or 1)))
	if self.at > self.top + VISIBLE - 1 then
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
			if entry.header then
				line.text:SetText("|cff9aa3ad" .. entry.header:upper() .. "|r")
				line.bg:Hide()
			else
				line.text:SetText(entry.text or "?")
				line.bg:SetShown(self.top + index - 1 == self.at)
			end
		end
	end
	self.scroll:Set(self.top, VISIBLE, #self.list)
	local emptyText = self.tabIndex == NONE and "Game Default: {bottom} gives this layer back to WoW Forever's own controller setup."
		or "Nothing here yet."
	self.empty:SetShown(#self.list == 0)
	self.empty:SetText(emptyText)
end

function page:Choose()
	local entry = self.list[self.at]
	local action = entry and not entry.header and entry.action or nil
	if self.tabIndex ~= 5 and not action then
		return
	end
	ns.SetBind(self.layer, self.spot, self.which, action)
	self:Show()
end

function page:OnPad(spot)
	if spot == "up" or spot == "down" then
		local step = spot == "up" and -1 or 1
		local at = (self.at or 1) + step
		if self.list[at] and self.list[at].header then
			at = at + step
		end
		self.at = math.max(1, math.min(#self.list, at))
		if self.at < self.top then
			self.top = self.at
		end
		if self.list[self.at] and self.list[self.at].header then
			self.at = self.at + 1
		end
	elseif spot == "dleft" or spot == "dright" then
		local at = 1
		for index, which in ipairs(ns.WHICH) do
			if which == self.which then
				at = index
			end
		end
		self.which = ns.WHICH[math.max(1, math.min(#ns.WHICH, at + (spot == "dleft" and -1 or 1)))]
	elseif spot == "lt" or spot == "rt" then
		self.tabIndex = (self.tabIndex - 1 + (spot == "lt" and -1 or 1)) % #TABS + 1
		self.at, self.top = 1, 1
	elseif spot == "bottom" then
		self:Choose()
		return true
	elseif spot == "left" then
		ns.SetBind(self.layer, self.spot, self.which, nil)
	elseif spot == "right" then
		if self.host then
			return self.host:CloseEdit()
		end
		UI.ShowPage(self.back or UI.KeybindingsPage)
		return true
	elseif spot == "r3" and ns.db.advanced then
		UI.EditRules(self.layer, self.spot, self.host or self)
		return true
	else
		return false
	end
	self:Show()
	return true
end
UI.AddPage(page)
UI.EditorPage = page
