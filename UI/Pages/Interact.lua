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
-- Interact Prompt (Core/Interact.lua, UI/InteractPrompt.lua; board InteractPrompt, section 5): a
-- switch on top, Off by default. On: Button, Show Name, and Fade In / Fade Out under Advanced;
-- On an Enemy and Start Attack Too hide (the button's own action takes their place), and the
-- table under the rows becomes When the prompt shows. {r3} Live Preview shows the plate on the
-- screen with a sample name while the rows are changed (the same live view as every live page).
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

local function PromptOn()
	return ns.PromptOn()
end
local function PromptKey()
	return "{" .. (ns.db.prompt.spot or "left") .. "}"
end
local FADES = { { 0.1, "0.1 s" }, { 0.2, "0.2 s" }, { 0.3, "0.3 s" }, { 0.5, "0.5 s" } }

-- Interact Prompt's rows: the switch, then what it uses (board InteractPrompt, section 5).
local function PromptRows()
	local function Setting(key, label, kind, about, extra)
		local row = { label = label, kind = kind, default = ns.defaults.prompt[key], about = about, shown = PromptOn,
			get = function() return ns.db.prompt[key] end,
			set = function(value)
				ns.db.prompt[key] = value
				ns.Log("ui", "prompt %s = %s", key, tostring(value))
				ns.Send("INTERACT_CHANGED")
			end }
		for name, value in pairs(extra or {}) do
			row[name] = value
		end
		return row
	end
	return {
		{ label = "Interact Prompt", kind = "toggle", default = false, noTurns = true, -- (it moves a pick: UI/Live.lua)
			livePart = "prompt",
			get = PromptOn,
			set = function(value) ns.SetPrompt(value) end,
			about = function()
				return "On: Interact leaves the bar. " .. PromptKey() .. " does its own action; while the prompt shows, it is Interact.\n"
					.. "Attack: never shows it.\nOff: Interact stays where the game has it."
			end },
		-- (Rez Prompt, Core/Rez.lua, board RezPrompt: shown with the prompt Off too, it works alone.)
		{ label = "Rez Prompt", kind = "toggle", default = true, livePart = "rez",
			get = function() return ns.RezOn() end,
			set = function(value) ns.SetRez(value) end,
			about = "Out of a fight, a dead player near you shows on a plate with the button your rez is on. "
				.. "That press rezzes them, with nothing targeted. No new bind." },
		-- (Player Options Prompt, Core/PlayerOptions.lua, board PlayerOptionsPrompt: works alone too.)
		{ label = "Player Options Prompt", kind = "toggle", default = true, livePart = "options",
			get = function() return ns.OptionsOn() end,
			set = function(value) ns.SetOptions(value) end,
			about = "Out of a fight, with a player targeted (you too), a plate shows the button that opens their menu: "
				.. "the game's Inspect. No new bind." },
		-- (New Rank Prompt and New Spell Prompt, Core/NewRank.lua, board RankSwapPrompt: one plate, one row,
		-- works alone too. One row for both: a second row pushed the page past 1280x800.)
		{ label = "New Spell Prompt", kind = "choice", default = "both", livePart = "newrank",
			get = function()
				local rank, spell = ns.NewRankOn(), ns.NewSpellOn()
				return rank and spell and "both" or spell and "spells" or rank and "ranks" or "off"
			end,
			set = function(value)
				ns.SetNewRank(value == "both" or value == "ranks")
				ns.SetNewSpell(value == "both" or value == "spells")
			end,
			choices = { { "both", "Spells and Ranks" }, { "spells", "New Spells Only" }, { "ranks", "New Ranks Only" }, { "off", "Off" } },
			about = "After a trainer, a plate asks once, out of a fight. {right} is Not now.\n"
				.. "New spell: the game puts it on an empty button; {bottom} opens Quick Bind to place or move it.\n"
				.. "New rank of a spell on your buttons: {bottom} moves every older place to it." },
		Setting("spot", "Button", "choice", "Which button is Interact while the prompt shows. Its own action is set in Keybindings, like any other button's.", {
			choices = { { "bottom", "{bottom}" }, { "right", "{right}" }, { "left", "{left}" }, { "top", "{top}" } },
			noTurns = true, -- (it moves a pick between buttons: never taking turns)
			livePart = "spot",
			set = function(value) ns.SetPromptSpot(value) end }),
		Setting("name", "Show Name", "toggle", "The name of what you would use, after Interact or Loot, in the game's yellow.",
			{ livePart = "name" }),
		Setting("badge", "Show Badge", "toggle", "A small picture at the end of the prompt of what the thing is: a vendor's bag, a trainer's book, a quest mark. "
			.. "The game's own, as on its Interact button.", { livePart = "badge" }),
		Setting("fadeIn", "Fade In", "choice", "How quickly the prompt appears.",
			{ choices = FADES, advanced = true, time = true, livePart = "in" }),
		Setting("fadeOut", "Fade Out", "choice", "How quickly the prompt goes, once the thing has been out of reach 0.25 s.",
			{ choices = FADES, advanced = true, time = true, livePart = "out" }),
	}
end

-- The page's rows: Interact Prompt's, then the Attack line's two, which hide while the prompt is
-- On. Made for each build (the page and its live view each have their own).
local function Rows()
	local list = PromptRows()
	table.insert(list, { label = "On an Enemy", kind = "text", openLabel = "Choose", default = false,
		shown = function() return not PromptOn() end,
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
		end })
	table.insert(list, { label = "Start Attack Too", kind = "toggle", default = true, about = ABOUT_SWING, noTurns = true,
		get = function() return ns.Interact().swing end,
		set = function(value) ns.SetInteractSwing(value) end,
		shown = function() return not PromptOn() and ns.Interact().attack ~= nil end })
	return list
end

-- When the prompt shows, for the table while it is On (the spec doc's When it shows table).
local function PromptLines()
	local loot, interact = ns.GameText("LOOT", "Loot"), ns.GameText("INTERACT", "Interact")
	local own = "Its own action"
	local list = {
		-- (One line for something to use and a target to talk to since 14 Dec: the page gained New Rank
		-- Prompt's row and must fit at 1280x800.)
		{ when = "Something to use in front, or a target to talk to, in reach", does = interact },
		{ when = "A corpse with loot in reach", does = loot },
		-- (One line for the two enemy cases since 14 Dec: the page gained Player Options Prompt's row.)
		{ when = "A living enemy targeted, or in front with no target", does = own },
		{ when = "In a fight: a corpse or a friend in front", does = interact .. " or " .. loot },
		{ when = "Anything else", does = own },
	}
	for index, line in ipairs(list) do
		line.label = ("%d. %s"):format(index, line.when)
	end
	return list
end

-- Live Preview: the plate on the screen with a sample name, while the prompt is On; each row
-- shows its own change on it (the author, 12 Dec: "live preview doesn't really show what happens when I
-- change a setting"). Interact Prompt: the plate comes the moment it is On. Button: the plate's
-- picture changes, and the Watch mark rings that button's slot on the bar. Show Name and Show
-- Badge: the change shows at once and stays. Fade In / Fade Out: the fade plays every 1.5 s, slowed ×4
-- under half a second, Before and Now taking turns (only times take turns: the author, 13 Dec).
local LIVE_NOTES = {
	prompt = "Live: the prompt shows above your bar with a sample name.",
	spot = "Live: the prompt shows the button it takes over, ringed on your bar.",
	name = "Live: the prompt with its name, or without.",
	badge = "Live: the prompt with its badge, or without. Here a vendor's bag; in the world, what the thing is.",
	["in"] = "Live: the prompt fades in again and again. Change it and Before and Now take turns.",
	out = "Live: the prompt fades out again and again. Change it and Before and Now take turns.",
	rez = "Live: the rez plate shows in the prompt's place with a sample name.",
	options = "Live: the Player Options plate shows in the prompt's place with a sample name.",
	newrank = "Live: the New Spell plate shows in the prompt's place with a sample spell.",
}
local function LiveRow()
	local now = UI.Live.Current()
	return now and now.row
end
page.live = {
	side = "left",
	note = function()
		if not PromptOn() then
			return "Live: turn Interact Prompt On to see the prompt."
		end
		local row = LiveRow()
		return LIVE_NOTES[row and row.livePart or "prompt"] or LIVE_NOTES.prompt
	end,
	Start = function() UI.InteractPrompt.Preview(true) end,
	Stop = function()
		UI.RezPrompt.Preview(false)
		UI.OptionsPrompt.Preview(false)
		UI.NewRankPrompt.Preview(false)
		UI.InteractPrompt.Preview(false)
	end,
	Target = function()
		UI.InteractPrompt.Preview(true)
		return PromptOn() and UI.InteractPrompt.Frame() or nil
	end,
	Focus = function(row)
		UI.InteractPrompt.Play(nil)
	end,
	noPreview = function(row)
		if row and row.livePart == "rez" then
			return not ns.RezOn() and "turn Rez Prompt On to see its plate." or nil
		end
		if row and row.livePart == "options" then
			return not ns.OptionsOn() and "turn Player Options Prompt On to see its plate." or nil
		end
		if row and row.livePart == "newrank" then
			return not (ns.NewRankOn() or ns.NewSpellOn()) and "turn New Spell Prompt On to see its plate." or nil
		end
		if not PromptOn() then
			return "turn Interact Prompt On to see the prompt."
		end
	end,
	Play = function(row)
		local part = row and row.livePart
		UI.InteractPrompt.Play((part == "in" or part == "out") and part or nil)
	end,
	Watch = function(row)
		local part = row and row.livePart
		-- (One plate at a time: the rez or Player Options sample takes the place of Interact's.)
		UI.RezPrompt.Preview(part == "rez" and ns.RezOn())
		UI.OptionsPrompt.Preview(part == "options" and ns.OptionsOn())
		-- (A new spell's line while new spells are asked about, else a new rank's.)
		UI.NewRankPrompt.Preview(part == "newrank" and (ns.NewRankOn() or ns.NewSpellOn()),
			ns.NewSpellOn() and UI.NewRankPrompt.SPELL_SAMPLE or nil)
		UI.InteractPrompt.Update()
		if part == "rez" then
			return UI.RezPrompt.Frame(), "the rez plate"
		end
		if part == "options" then
			return UI.OptionsPrompt.Frame(), "the Player Options plate"
		end
		if part == "newrank" then
			return UI.NewRankPrompt.Frame(), "the New Spell plate"
		end
		if not (part and PromptOn()) then
			return nil
		end
		if part == "spot" then
			local spot = ns.db.prompt.spot or "left"
			local slot = UI.Bar and UI.Bar.SlotOf and UI.Bar.SlotOf("", spot)
			if slot and slot:IsShown() then
				return slot, ("{%s}: Interact while the prompt shows"):format(spot)
			end
		end
		local words = { prompt = "the prompt", spot = "the button on the prompt", name = "the name", badge = "the badge",
			["in"] = "the prompt fading in", out = "the prompt fading out" }
		return UI.InteractPrompt.Frame(), words[part]
	end,
}

function page:Build(frame)
	-- (The live view: Interact Prompt's rows in the docked column, as every live page has them.)
	if self.docking then
		self.Show, self.OnPad = false, false
		UI.StandardPage(self, frame, { { { "Interact Prompt", PromptRows() } } })
		return
	end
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
	local card = UI.LiveCard(self, aside, ASIDE_W - 2 * S.pad)
	card:SetPoint("TOPLEFT", S.pad, -18)
	local previewTitle = UI.Text(aside, "GameFontNormalSmall", C.muted)
	previewTitle:SetPoint("TOPLEFT", card, "BOTTOMLEFT", 0, -18)
	previewTitle:SetText("Right now")
	local preview = CreateFrame("Frame", nil, aside)
	UI.Name(preview, "aside.preview")
	preview:SetPoint("TOPLEFT", previewTitle, "BOTTOMLEFT", 0, -8)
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
	group:SetText("Yours to Change")
	self.rows = {}
	for index, row in ipairs(Rows()) do
		row.page, row.index = self, index
		self.rows[index] = row
		UI.SettingRow(body, row, index)
	end
	-- The game's order: read-only, 14, muted (7 to 1 on the window), no focus.
	self.tableTitle = UI.Text(body, "GameFontNormalSmall", C.muted)
	self.tableTitle:SetText("What the Game Does First")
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
	y = y + 12 -- (12 since New Rank Prompt's row, 14 Dec: the page fits at 1280x800; now New Spell Prompt's)
	self.tableTitle:ClearAllPoints()
	self.tableTitle:SetPoint("TOPLEFT", self.body, "TOPLEFT", 2, -y - 4)
	y = y + S.header
	self.tableTitle:SetText(PromptOn() and ("When " .. PromptKey() .. " Is Interact") or "What the Game Does First")
	self.table = PromptOn() and PromptLines() or Lines()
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
	local promptNext = ns.PromptNext()
	if promptNext then
		local spot = ns.db.prompt.spot
		local own = ns.ButtonAction("", spot)
		local interact = promptNext == "p"
		self.previewText:SetText(PromptKey() .. ": " .. (interact and ns.GameText("INTERACT", "Interact") or ns.ActionText(own)))
		self.previewIcon:SetTexture(interact and ns.GAME_FACE.left.texture or (own and UI.ActionIcon(own)) or nil)
	elseif case then
		self.previewText:SetText("{left}: " .. ns.ActionText(case.action))
		self.previewIcon:SetTexture(UI.ActionIcon(case.action))
	else
		self.previewText:SetText("{left}: the game's Interact")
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
