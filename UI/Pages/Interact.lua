-- Targeting › Interact (Core/Interact.lua): what X (the game's Interact) does, as the game's own
-- list, top to bottom. The lines the game owns are locked; the Attack line is the player's: A
-- (Change) closes the window and opens Choose Action from X on the real bar (UI/QuickBind.lua,
-- UI/Flyout.lua with a slot), a spell or an item takes Attack's place and the page comes back.
-- Start Attack Too sits under the line once it is changed; Y puts Attack back. No On / Off:
-- while the line says Attack, the press is the game's own.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local ASIDE_W = 280
local LINES = 12

local page = { section = "Targeting", tab = "Interact", title = "Targeting",
	sub = "What {left} (Interact) does. The game picks the first line that fits. One line can be changed.",
	at = 1, hints = { { "bottom", "Change" }, { "right", "Back" }, { "top", "Reset To Default" },
		{ "ltrt", "Tab" }, { "lbrb", "Section" } } }
UI.InteractPage = page

local GAME, YOURS, FOLLOWS = "THE GAME'S", "YOURS TO CHANGE", "FOLLOWS LINE %d"
local IN_PLACE = "In Place of Attack"
local ABOUT_GAME = "The game's own. This line can't be changed: {left} presses the game's Interact for it."
local ABOUT_WHEN = "Cast in a fight with an enemy targeted, and out of a fight wherever the game would Attack. "
	.. "In a fight with no enemy targeted the game's own press goes first, so something in reach is still used; "
	.. "if that leaves an enemy targeted, this follows in the same press."
local ABOUT_SWING = "On: the swing starts with it, as the game's Attack starts it. Off: only the cast."

-- The game's lines in its order (Core/Interact.lua's keys): { key, when, example, does }.
local function Lines()
	local Text = ns.GameText
	local loot, interact = Text("LOOT", "Loot"), Text("INTERACT", "Interact")
	local list = {}
	local _, class = UnitClass("player")
	if class == "HUNTER" or class == "WARLOCK" then
		table.insert(list, { key = "pet", when = "A pet's Move To waits for its spot", does = "Places It" })
	end
	table.insert(list, { key = "softloot", when = "In reach in front of you, with loot", example = "A corpse, a chest.", does = loot })
	table.insert(list, { key = "soft", when = "In reach in front of you", example = "An NPC, ore, a herb, a mailbox.", does = interact })
	table.insert(list, { key = "targetloot", when = "Target has loot", does = loot })
	table.insert(list, { key = "target", when = "Target can be talked to or used", example = "A vendor, a quest giver.", does = interact })
	table.insert(list, { key = "attack", when = "Target is an enemy", example = "At any distance." })
	table.insert(list, { key = "front", when = "No enemy targeted, one in front of you", example = "The game makes it your target." })
	table.insert(list, { key = "cannot", when = "A target that is none of these", does = Text("ERR_NO_ATTACK_TARGET", "You cannot attack that target.") })
	table.insert(list, { key = "notarget", when = "No target", does = Text("ERR_GENERIC_NO_TARGET", "You have no target.") })
	return list
end

-- The rows: { kind, key, label, value, icon, tag, about, indent, default }.
local function Entries()
	local settings = ns.Interact()
	local pick = settings.attack
	local attack = ns.GameText("ATTACK", "Attack")
	local own = ns.CombatAction("", "left")
	local list, attackAt = {}, nil
	for _, line in ipairs(Lines()) do
		local number = #list + 1 - (pick and attackAt and 1 or 0)
		local entry = { kind = "game", key = line.key, label = ("%d. %s"):format(number, line.when), value = line.does, tag = GAME,
			about = (line.example and (line.example .. " ") or "") .. ABOUT_GAME }
		if line.key == "attack" or line.key == "front" then
			entry.kind = "attack"
			entry.tag = line.key == "attack" and YOURS or FOLLOWS:format(attackAt or 0)
			entry.value = pick and ns.ActionText(pick) or attack
			entry.icon = pick and UI.ActionIcon(pick) or nil
			entry.default = attack
			entry.about = (line.example and (line.example .. " ") or "")
				.. (pick and ABOUT_WHEN or "{bottom} Change: a spell or an item takes Attack's place. Until then {left} is the game's own Interact.")
				.. (own and (" {left} holds %s now, so this waits until that is unbound."):format(ns.ActionText(own)) or "")
			if line.key == "front" then
				entry.about = ("The same as line %d. "):format(attackAt) .. entry.about
			end
		end
		table.insert(list, entry)
		if line.key == "attack" then
			attackAt = number
			if pick then
				table.insert(list, { kind = "swing", label = "Start Attack Too", value = settings.swing and "On" or "Off",
					about = ABOUT_SWING, indent = true, default = "On" })
			end
		end
	end
	return list
end

local function MakeLine(parent, index)
	local line = CreateFrame("Button", nil, parent)
	UI.Name(line, "interact.row")
	line:SetHeight(S.smallRow)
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
	aboutTitle:SetText("ABOUT THIS LINE")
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
	self.listTitle:SetText("WHAT {left} FINDS · THE FIRST LINE THAT FITS WINS")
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
	self.listTitle:ClearAllPoints()
	self.listTitle:SetPoint("TOPLEFT", self.lines[1]:GetParent(), "TOPLEFT", 2, 0)
	local y = S.header
	for index, line in ipairs(self.lines) do
		local entry = self.entries[index]
		line:SetShown(entry ~= nil)
		if entry then
			line:ClearAllPoints()
			line:SetPoint("TOPLEFT", line:GetParent(), "TOPLEFT", 0, -y)
			line:SetPoint("TOPRIGHT", line:GetParent(), "TOPRIGHT", 0, -y)
			y = y + line:GetHeight()
			line.label:ClearAllPoints()
			line.label:SetPoint("LEFT", entry.indent and 36 or 12, 0)
			line.label:SetText(entry.label)
			local mine = entry.kind ~= "game"
			local color = mine and C.text or C.muted
			line.label:SetTextColor(color[1], color[2], color[3], 1)
			line.tag:ClearAllPoints()
			line.tag:SetPoint("LEFT", line.label, "RIGHT", 8, 0)
			line.tag:SetShown(entry.tag ~= nil)
			line.tag:SetText(entry.tag or "")
			local tagColor = entry.tag == YOURS and C.gold or C.muted
			line.tag:SetTextColor(tagColor[1], tagColor[2], tagColor[3], 1)
			line.value:SetText(entry.value)
			local valueColor = (entry.icon and C.gold) or (mine and C.text) or C.muted
			line.value:SetTextColor(valueColor[1], valueColor[2], valueColor[3], 1)
			line.icon:SetShown(entry.icon ~= nil)
			if entry.icon then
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
	-- The preview: what X does right now, with what is targeted and in front of you.
	local case = ns.InteractHere("", "left") and ns.InteractPick()
	if case then
		self.previewText:SetText("{left} now: " .. ns.ActionText(case.action))
		self.previewIcon:SetTexture(UI.ActionIcon(case.action))
	else
		self.previewText:SetText("{left} now: Game's Interact")
		self.previewIcon:SetTexture(ns.GAME_FACE and ns.GAME_FACE.left.texture or nil)
	end
	local change = entry and entry.kind ~= "game"
	self.hints = { { "right", "Back" }, { "ltrt", "Tab" }, { "lbrb", "Section" } }
	if change then
		table.insert(self.hints, 1, { "bottom", "Change" })
		if ns.InteractActive() then
			table.insert(self.hints, 2, { "top", "Reset To Default" })
		end
	end
	if UI.CurrentPage and UI.CurrentPage() == self and UI.SetHints then
		UI.SetHints(self.hints)
	end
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
	local entry = self.entries and self.entries[self.at]
	if spot == "up" or spot == "down" then
		self.at = math.max(1, math.min(#self.entries, self.at + (spot == "up" and -1 or 1)))
	elseif not entry then
		return false
	elseif spot == "bottom" or spot == "dleft" or spot == "dright" then
		if entry.kind == "swing" then
			ns.SetInteractSwing(not ns.Interact().swing)
		elseif spot == "bottom" and entry.kind == "attack" then
			self:Change()
			return true
		else
			return true
		end
	elseif spot == "top" then
		if entry.kind == "swing" then
			ns.SetInteractSwing(true)
		elseif entry.kind == "attack" and ns.InteractActive() then
			ns.ResetInteract()
		else
			return true
		end
	elseif spot == "left" then
		return true
	else
		return false
	end
	self:Show()
	return true
end
UI.AddPage(page)
