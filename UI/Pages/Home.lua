-- Home (spec "Home, Your Buttons, All Actions, Reset", part B; the author OK'd the mockup 11 Dec 4:51 PM):
-- the first section on the rail, and the first thing seen after each login or reload (UI/Shell.lua
-- starts there; later opens go back to the last place). One page, no tabs.
--   The hero: FamiliarPad, what it is, the version, the controller's name and picture, and Ready,
--   or the first problem in its place.
--   Three cards: Quick Bind, Rings, FamiliarPad Edit Mode. The D-pad moves, {bottom} opens.
--   A tip line: hold {l3} + {r3} to open FamiliarPad; {menu} opens the Main Menu.
--   Beside it: What's New in this version (a few lines, and a card that shows everything new),
--   then the checks: the game's Gamepad setting, a controller, and another controller add-on on.
--   Between the hero and the cards, one row (spec "First launch: one question, the rest where you meet
--   it"), the first that applies:
--     New to a Controller? while the player runs them (Core/FirstSteps.lua): "n of 4 done" and the
--       four chips; {bottom} Try It, {top} Skip This Step, {left} Skip All.
--     What's New (Core/Hints.lua): "Seen in the game: n of 4" and a chip for each hint, then New to a
--       Controller? (never pushed: it starts from here or Help); {bottom} Show Me opens the hint's page
--       (the tip line says its line), {left} Hide. Once all are seen, "4 of 4" stays until the window
--       closes, then the row goes.
--     Next, for this character (a chip opens its page and leaves).
--   No chips: no row, and Home is as before.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode; "two controller add-ons" is said at the first world after on.)
local part = ns.Part("HomePage")
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local ASIDE_W = 280
local HERO_H, CARD_H, TIP_H, CARD_PIC = 188, 176, 44, 64
local ROW_H = 88 -- (New to a Controller?, What's New or Next, between the hero and the cards)
local PICTURE_H = 168 -- (the controller, cut as the setup guide cuts it: 960 x 672 of 1024)
local PICTURE_W = math.floor(PICTURE_H * 960 / 672 + 0.5)
UI.HOME = { aside = ASIDE_W, hero = HERO_H, card = CARD_H, tip = TIP_H, row = ROW_H }

-- What's new, in short (the whole of it: ns.WHATS_NEW, Help › What's New).
ns.WHATS_NEW_SHORT = {
	"Bags are the game's own, in FamiliarPad's look.",
	"A ring fills on the button while you hold it.",
	"The mouse works everywhere in this window.",
	"Ping and Auto Run on {l3} and {r3}, as the game's.",
}

-- Other controller add-ons: two take the same buttons and fight over them.
ns.OTHER_PADS = { { "ControllerForever", "Controller Forever" }, { "ConsolePort", "ConsolePort" } }
function ns.OtherPads()
	local list = {}
	for _, each in ipairs(ns.OTHER_PADS) do
		local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(each[1])
		if loaded then
			table.insert(list, each[2])
		end
	end
	return list
end

-- The checks, in order: { ok, text, short }. The first that isn't ok is the hero's problem.
function ns.HomeChecks()
	local list = {}
	local padOn = C_GamePad and C_GamePad.IsEnabled and C_GamePad.IsEnabled()
	table.insert(list, padOn and { ok = true, text = "The game's Gamepad setting is on." }
		or { ok = false, text = "The game's Gamepad setting is off. FamiliarPad needs it on.", short = "Gamepad setting off" })
	local name = ns.DeviceName()
	table.insert(list, name and { ok = true, text = name .. " connected." }
		or { ok = false, text = "No controller found yet. Press a button on it.", short = "No controller yet" })
	for _, other in ipairs(ns.OtherPads()) do
		table.insert(list, { ok = false, text = other .. " is also on. Two controller add-ons fight over the buttons: turn one off.",
			short = other .. " is on too" })
	end
	return list
end

-- Once per account for each: a line in chat when another controller add-on is on (then only on
-- Home's checks).
function ns.TellOtherPads()
	ns.db.toldOtherPad = ns.db.toldOtherPad or {}
	for _, other in ipairs(ns.OtherPads()) do
		if not ns.db.toldOtherPad[other] then
			ns.db.toldOtherPad[other] = true
			ns.Print("%s is also on. Two controller add-ons fight over the buttons: turn one off (Home lists it).", other)
		end
	end
end
part.On("PLAYER_ENTERING_WORLD", function(_, login, reload)
	if login or reload then
		ns.TellOtherPads()
	end
end)

local CARDS = {
	{ key = "quickbind", title = "Quick Bind", picture = ns.MENU_ICONS.keybindings,
		line = "Put spells on your buttons, on your real bar.",
		open = function()
			UI.QuickBind.Enter()
			return true
		end },
	{ key = "rings", title = "Rings", picture = ns.MENU_ICONS.rings,
		line = "Many spells on one button: hold it, push the stick.",
		open = function()
			UI.ShowSection("Rings")
			return true
		end },
	{ key = "editmode", title = "FamiliarPad Edit Mode", picture = ns.MENU_ICONS.editmode,
		line = "Move and size your bar, rings and Main Menu.",
		open = function()
			UI.EditMode.Enter()
			return true
		end },
	{ key = "news", title = "See Everything New", aside = true,
		open = function(page)
			UI.ShowText("What's new", ns.WHATS_NEW, "Changes in this version.")
			return true
		end },
}
UI.HOME_CARDS = CARDS

local page = { section = "Home", tab = "Home", title = "Home", sub = "", at = 1 }
local TIP = "Hold {l3} + {r3} anywhere to open FamiliarPad.   {menu} opens the Main Menu."

-- What's New's chips: the hints, then New to a Controller? (it starts them).
local NEW_PAD = { key = "newpad", name = "New to a Controller?", plain = true,
	line = "The game's own controller basics, one at a time while you play: Sets, Interact, Target, Main Menu." }
local NEW_LIST = {}
for _, hint in ipairs(ns.HINTS) do
	table.insert(NEW_LIST, hint)
end
table.insert(NEW_LIST, NEW_PAD)
UI.HOME_NEW = NEW_LIST

-- A Next chip: its name, then why it fits this character (muted), as the other rows' chips (the
-- rail's look: the focus is the lit pill).
local function NextChip(self, index)
	local chip = self.nextChips[index]
	if not chip then
		chip = UI.Tab(self.row, function()
			self.zone, self.rowAt = "row", index
			self:OnPad("bottom")
		end, "home.next", true)
		chip:SetHeight(34)
		UI.DressTab(chip, "rail")
		chip.why = UI.Text(chip, "GameFontHighlightSmall", C.muted)
		chip.why:SetWordWrap(false)
		self.nextChips[index] = chip
	end
	return chip
end

function page:Build(frame)
	self.frame = frame
	-- Beside: What's New, then the checks.
	local aside = CreateFrame("Frame", nil, frame)
	UI.Name(aside, "aside")
	aside:SetPoint("TOPRIGHT")
	aside:SetPoint("BOTTOMRIGHT")
	aside:SetWidth(ASIDE_W)
	UI.Background(aside, C.panel)
	UI.Line(aside, "LEFT")
	self.aside = aside
	local inner = ASIDE_W - 2 * S.pad
	self.newsHead = UI.Text(aside, "GameFontNormal", C.text)
	self.newsHead:SetPoint("TOPLEFT", S.pad, -18)
	self.newsHead:SetWidth(inner)
	self.newsHead:SetJustifyH("LEFT")
	self.newTag = UI.Text(aside, "GameFontNormalSmall", C.gold)
	self.newTag:SetPoint("TOPRIGHT", -S.pad, -19)
	self.newTag:SetText("New")
	self.news = UI.Text(aside, "GameFontHighlightSmall", C.text)
	self.news:SetPoint("TOPLEFT", self.newsHead, "BOTTOMLEFT", 0, -10)
	self.news:SetWidth(inner)
	self.news:SetJustifyH("LEFT")
	self.news:SetSpacing(4)
	self.more = UI.ListRow(aside, "home.news", S.smallRow)
	self.more:SetPoint("TOPLEFT", self.news, "BOTTOMLEFT", -6, -8)
	self.more:SetWidth(inner + 12)
	self.more.text = UI.Text(self.more, "GameFontNormalSmall", C.gold)
	self.more.text:SetPoint("LEFT", 6, 0)
	self.more.text:SetText("See Everything New ›")
	self.checksHead = UI.Text(aside, "GameFontNormal", C.text)
	self.checksHead:SetPoint("TOPLEFT", self.more, "BOTTOMLEFT", 6, -22)
	self.checksHead:SetText("Checks")
	self.checks = {}

	-- The hero.
	local hero = CreateFrame("Frame", nil, frame)
	UI.Name(hero, "home.hero")
	hero:SetPoint("TOPLEFT", S.pad, -S.pad)
	hero:SetPoint("TOPRIGHT", aside, "TOPLEFT", -S.gap, -S.pad)
	hero:SetHeight(HERO_H)
	UI.Background(hero, C.box)
	UI.Outline(hero, 1, C.line)
	self.hero = hero
	self.picture = hero:CreateTexture(nil, "ARTWORK")
	self.picture:SetSize(PICTURE_W, PICTURE_H)
	self.picture:SetPoint("RIGHT", -16, 0)
	self.picture:SetTexCoord(32 / 1024, 992 / 1024, 224 / 1024, 896 / 1024)
	self.word = UI.Text(hero, "GameFontNormalHuge", C.title)
	self.word:SetPoint("TOPLEFT", 28, -40)
	self.word:SetText("FamiliarPad")
	self.tagline = UI.Text(hero, "GameFontHighlight", C.text)
	self.tagline:SetPoint("TOPLEFT", self.word, "BOTTOMLEFT", 0, -12)
	self.tagline:SetText("Play WoW: Forever with your controller.")
	self.meta = UI.Text(hero, "GameFontHighlightSmall", C.muted)
	self.meta:SetPoint("TOPLEFT", self.tagline, "BOTTOMLEFT", 0, -18)
	self.meta:SetJustifyH("LEFT")
	self.meta:SetWordWrap(false)
	self.meta.padlineMayCut = true -- (the controller's name can be long; Checks has it whole)
	self.status = UI.Text(hero, "GameFontNormal", C.text)
	self.status:SetPoint("TOPLEFT", self.meta, "BOTTOMLEFT", 0, -10)
	self.status:SetJustifyH("LEFT")

	-- New to a Controller? / What's New / Next.
	local row = CreateFrame("Frame", nil, frame)
	UI.Name(row, "home.steps")
	row:SetPoint("TOPLEFT", hero, "BOTTOMLEFT", 0, -S.gap)
	row:SetPoint("TOPRIGHT", hero, "BOTTOMRIGHT", 0, -S.gap)
	row:SetHeight(ROW_H)
	UI.Background(row, C.box)
	UI.Outline(row, 1, C.line)
	self.row = row
	self.rowTitle = UI.Text(row, "GameFontNormal", C.text)
	self.rowTitle:SetPoint("TOPLEFT", 14, -12)
	self.rowCount = UI.Text(row, "GameFontHighlightSmall", C.muted)
	self.rowCount:SetPoint("LEFT", self.rowTitle, "RIGHT", 12, 0)
	self.stepChips = UI.FirstSteps.Chips(row, "home.firststeps", ns.FIRST_STEPS)
	self.stepChips:SetPoint("TOPLEFT", 14, -40)
	self.newChips = UI.FirstSteps.Chips(row, "home.whatsnew", NEW_LIST)
	self.newChips:SetPoint("TOPLEFT", 14, -40)
	for _, chips in ipairs({ self.stepChips, self.newChips }) do
		for index, chip in ipairs(chips.chips) do
			UI.Mouse.Click(chip, function()
				self.zone, self.rowAt = "row", index
				self:OnPad("bottom")
			end)
		end
	end
	self.nextHolder = CreateFrame("Frame", nil, row)
	self.nextHolder:SetPoint("TOPLEFT", 14, -40)
	self.nextHolder:SetSize(1, 34)
	self.nextChips = {}

	-- The cards.
	self.cards = {}
	for index, card in ipairs(CARDS) do
		if not card.aside then
			local button = UI.ListRow(frame, "home.card", CARD_H)
			button.back = UI.Background(button, C.box)
			button.back:SetDrawLayer("BACKGROUND", -1)
			button.line = UI.Outline(button, 1, C.line)
			button.pic = button:CreateTexture(nil, "ARTWORK")
			button.pic:SetPoint("TOP", 0, -22)
			UI.Picture(button.pic, card.picture, CARD_PIC)
			button.title = UI.Text(button, "GameFontNormalLarge", C.gold)
			button.title:SetPoint("TOP", button.pic, "BOTTOM", 0, -14)
			button.title:SetText(card.title)
			button.line2 = UI.Text(button, "GameFontHighlightSmall", C.text)
			button.line2:SetPoint("TOP", button.title, "BOTTOM", 0, -8)
			button.line2:SetJustifyH("CENTER")
			button.line2:SetText(card.line)
			self.cards[index] = button
		else
			self.cards[index] = self.more
		end
		local at = index
		UI.Mouse.Click(self.cards[index], function()
			self.at = at
			self:OnPad("bottom")
		end)
		UI.Mouse.Hover(self.cards[index], function()
			if self.at ~= at then
				self.at = at
				self:Show()
			end
		end)
	end

	-- The tip line.
	local tip = CreateFrame("Frame", nil, frame)
	UI.Name(tip, "home.tip")
	tip:SetHeight(TIP_H)
	UI.Background(tip, C.box)
	self.tip = tip
	self.tipText = UI.Text(tip, "GameFontHighlight", C.text)
	self.tipText.keySize = 22
	self.tipText:SetPoint("LEFT", 18, 0)
	self.tipText:SetText(TIP)
	self.result = UI.ResultLine(aside, inner)
	self.result:SetPoint("BOTTOMLEFT", S.pad, S.pad)
end

-- (Cards across the room left of the aside, the tip line under them.)
local function Place(self)
	local width = self.hero:GetWidth() or 0
	if width <= 0 then
		width = UI.WINDOW.width - ASIDE_W - 2 * S.pad - S.gap - 2 * (UI.FRAME and UI.FRAME.side or 0)
	end
	local count = 0
	for _, card in ipairs(CARDS) do
		if not card.aside then
			count = count + 1
		end
	end
	local cardW = math.floor((width - (count - 1) * S.gap) / count)
	local x = 0
	local above = self.row:IsShown() and self.row or self.hero
	for index, card in ipairs(CARDS) do
		if not card.aside then
			local button = self.cards[index]
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", above, "BOTTOMLEFT", x, -S.gap)
			button:SetWidth(cardW)
			button.title:SetWidth(cardW - 24)
			button.line2:SetWidth(cardW - 32)
			x = x + cardW + S.gap
		end
	end
	self.tip:ClearAllPoints()
	self.tip:SetPoint("TOPLEFT", self.cards[1], "BOTTOMLEFT", 0, -S.gap)
	self.tip:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, -(S.gap + CARD_H + S.gap))
	self.tipText:SetWidth(width - 36)
end

-- A finished row ("4 of 4") stays until the window closes, then goes for good (finished: which rows
-- were seen finished on this visit).
local finished = {}
part.Listen("WINDOW_CLOSED", function()
	if finished.steps then ns.FirstSteps.Saved().allShown = true end
	if finished.new then ns.Hints.Saved().allShown = true end
	finished = {}
end)

-- The row now: "steps" (New to a Controller?), "done" (their "4 of 4 done"), "new" (What's New),
-- "next" or nil.
local function RowKind()
	local FS, Hints = ns.FirstSteps, ns.Hints
	if FS.Running() then
		if FS.AllDone() then
			finished.steps = true
			return "done"
		end
		return "steps"
	end
	local saved = Hints.Saved()
	if not saved.hidden and not (Hints.AllSeen() and saved.allShown) then
		finished.new = Hints.AllSeen() or nil
		return "new"
	end
	if #FS.NextChips() > 0 then
		return "next"
	end
	return nil
end

-- The row's chips list now (nil for Next, whose chips are made as they come).
local function RowList(self)
	if self.rowKind == "steps" or self.rowKind == "done" then
		return ns.FIRST_STEPS
	elseif self.rowKind == "new" then
		return NEW_LIST
	end
	return nil
end

-- The row and its chips. The first time a kind shows, the focus goes onto it (on the step now, or the
-- first not done or seen), except "4 of 4 done", which has nothing to do.
local function ShowRow(self)
	local FS = ns.FirstSteps
	local kind = RowKind()
	local saved = FS.Saved()
	self.next = kind == "next" and FS.NextChips() or nil
	if kind ~= self.rowKind then
		self.rowKind = kind
		self.zone, self.rowAt = nil, 1
		if kind == "steps" then
			local at = FS.Current() or saved.at
			for index, step in ipairs(ns.FIRST_STEPS) do
				if step.key == at or (not at and not saved.done[step.key]) then
					self.rowAt = index
					break
				end
			end
			self.zone = "row"
		elseif kind == "new" then
			local seen = ns.Hints.Saved().seen
			for index, entry in ipairs(NEW_LIST) do
				if not seen[entry.key] then
					self.rowAt = index
					break
				end
			end
			self.zone = "row"
		elseif kind == "next" then
			self.zone = "row"
		end
	end
	if kind == "done" and self.zone == "row" then
		self.zone = nil
	end
	self.row:SetShown(kind ~= nil)
	if not kind then
		self.zone = nil
		return
	end
	local onRow = self.zone == "row"
	self.stepChips:SetShown(kind == "steps" or kind == "done")
	self.newChips:SetShown(kind == "new")
	self.nextHolder:SetShown(kind == "next")
	if kind == "next" then
		self.rowTitle:SetText("Next")
		self.rowCount:SetText("For this character")
		self.rowAt = math.max(1, math.min(self.rowAt or 1, #self.next))
		local x = 0
		for index, entry in ipairs(self.next) do
			local chip = NextChip(self, index)
			chip.entry = entry
			local lit = onRow and index == self.rowAt
			UI.TabShow(chip, entry.step.name, lit)
			chip.label:ClearAllPoints()
			chip.label:SetPoint("LEFT", 14, 0)
			chip.why:ClearAllPoints()
			chip.why:SetPoint("LEFT", chip.label, "RIGHT", 10, 0)
			chip.why:SetText(entry.why)
			local color = lit and C.gold or C.text
			chip.label:SetTextColor(color[1], color[2], color[3], 1)
			chip.text = chip.label
			chip.lit = lit
			local width = math.floor((chip.label:GetStringWidth() or 60) + (chip.why:GetStringWidth() or 60) + 38)
			chip:ClearAllPoints()
			chip:SetPoint("TOPLEFT", self.row, "TOPLEFT", 14 + x, -40)
			chip:SetWidth(width)
			chip:Show()
			x = x + width + 8
		end
		for index = #self.next + 1, #self.nextChips do
			self.nextChips[index]:Hide()
		end
	elseif kind == "new" then
		self.rowTitle:SetText("What's New")
		self.rowCount:SetText(ns.Hints.CountText())
		UI.FirstSteps.ShowChips(self.newChips, ns.Hints.Saved().seen, onRow and self.rowAt or nil)
	else
		self.rowTitle:SetText("New to a Controller?")
		self.rowCount:SetText(("%d of %d done"):format(FS.Count(), #ns.FIRST_STEPS))
		UI.FirstSteps.ShowChips(self.stepChips, saved.done, onRow and self.rowAt or nil)
	end
end

-- The tip line: the chip in focus says what it is; else the tip.
local function ShowTip(self)
	if self.zone == "row" and self.rowKind == "steps" then
		local step = ns.FIRST_STEPS[self.rowAt]
		self.tipText:SetText(step.name .. ":   " .. step.line())
	elseif self.zone == "row" and self.rowKind == "new" and NEW_LIST[self.rowAt] then
		local entry = NEW_LIST[self.rowAt]
		self.tipText:SetText(entry.name .. ":   " .. entry.line)
	elseif self.zone == "row" and self.rowKind == "next" and self.next[self.rowAt] then
		local step = self.next[self.rowAt].step
		self.tipText:SetText(step.about)
	else
		self.tipText:SetText(TIP)
	end
end

function page:Show()
	ShowRow(self)
	Place(self)
	ShowTip(self)
	local checks = ns.HomeChecks()
	local problem
	for _, check in ipairs(checks) do
		if not check.ok and not problem then
			problem = check
		end
	end
	local picture = ns.DevicePicture()
	self.picture:SetTexture(picture and picture.file or nil)
	self.picture:SetShown(picture ~= nil)
	self.meta:SetWidth(math.max(40, (self.hero:GetWidth() or 600) - PICTURE_W - 60))
	self.meta:SetText(("Version %s  ·  %s"):format(ns.Version(), ns.DeviceName() or ns.DEVICE_LABEL[ns.DeviceType()] or "Controller"))
	local tint = problem and C.yellow or C.green
	self.status:SetText(problem and problem.short or "Ready")
	self.status:SetTextColor(tint[1], tint[2], tint[3], 1)
	self.statusOk = problem == nil

	-- What's New (with New until Home has been seen at this version).
	local version = ns.Version()
	self.newsHead:SetText(("What's New in %s"):format(version))
	self.newTag:SetShown(ns.db.seenVersion ~= version)
	ns.db.seenVersion = version
	local lines = {}
	for _, line in ipairs(ns.WHATS_NEW_SHORT) do
		table.insert(lines, "• " .. line)
	end
	self.news:SetText(table.concat(lines, "\n"))

	-- The checks, each with its mark.
	local previous = self.checksHead
	for index, check in ipairs(checks) do
		local line = self.checks[index]
		if not line then
			line = CreateFrame("Frame", nil, self.aside)
			UI.Name(line, "home.check")
			line:SetSize(ASIDE_W - 2 * S.pad, 20)
			line.mark = line:CreateTexture(nil, "ARTWORK")
			line.mark:SetSize(16, 16)
			line.mark:SetPoint("LEFT") -- (on the words' middle: the layout check's rule)
			line.text = UI.Text(line, "GameFontHighlightSmall", C.text)
			line.text:SetPoint("LEFT", 24, 0)
			line.text:SetWidth(ASIDE_W - 2 * S.pad - 24)
			line.text:SetJustifyH("LEFT")
			self.checks[index] = line
		end
		line:ClearAllPoints()
		line:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, index == 1 and -10 or -8)
		line.mark:SetAtlas(check.ok and "common-icon-checkmark" or "services-icon-warning")
		line.ok = check.ok
		line.text:SetText(check.text)
		line:SetHeight(math.max(20, line.text:GetStringHeight()))
		line:Show()
		previous = line
	end
	for index = #checks + 1, #self.checks do
		self.checks[index]:Hide()
	end

	-- The focus.
	self.at = math.max(1, math.min(self.at or 1, #CARDS))
	local onCards = self.zone ~= "row"
	for index, button in ipairs(self.cards) do
		UI.ListRowOn(button, onCards and index == self.at)
		if button.title then
			local color = onCards and index == self.at and C.gold or C.text
			button.title:SetTextColor(color[1], color[2], color[3], 1)
		end
	end
	UI.ShowResult(self, self.message)
	self.message = nil
	if self.zone == "row" and self.rowKind == "steps" then
		self.hints = { { "bottom", "Try It" }, { "top", "Skip This Step" }, { "left", "Skip All" }, { "dpad", "Move" }, { "lbrb", "Section" }, { "right", "Back" } }
	elseif self.zone == "row" and self.rowKind == "new" then
		self.hints = { { "bottom", "Show Me" }, { "left", "Hide" }, { "dpad", "Move" }, { "lbrb", "Section" }, { "right", "Back" } }
	elseif self.zone == "row" then
		self.hints = { { "bottom", "Open" }, { "left", "Hide" }, { "dpad", "Move" }, { "lbrb", "Section" }, { "right", "Back" } }
	else
		self.hints = { { "bottom", "Open" }, { "view", "Search" }, { "lbrb", "Section" }, { "dpad", "Move" }, { "right", "Back" } }
	end
	UI.SetHints(self.hints)
end

function page:FocusKey()
	return self.zone == "row" and ("row" .. tostring(self.rowAt)) or self.at
end

-- {bottom} on the row: Try It (the window closes and that step shows on the plate), Show Me (a hint's
-- page; New to a Controller? starts them), or a Next chip opens its page. {left}: Skip All (New to a
-- Controller?), Hide (What's New), or the Next chips go.
local function RowPad(self, spot)
	local FS = ns.FirstSteps
	local count = self.rowKind == "next" and #self.next or #(RowList(self) or {})
	if spot == "dleft" then
		self.rowAt = ((self.rowAt or 1) - 2) % count + 1
	elseif spot == "dright" then
		self.rowAt = (self.rowAt or 1) % count + 1
	elseif spot == "down" then
		self.zone = nil
	elseif spot == "up" then
		return true
	elseif spot == "bottom" then
		if InCombatLockdown() then
			self.message = "Out of a fight only."
		elseif self.rowKind == "next" then
			local entry = self.next[self.rowAt]
			FS.OpenNext(entry.step.key)
			UI.Open(entry.step.section, entry.step.tab)
			return true
		elseif self.rowKind == "new" then
			local entry = NEW_LIST[self.rowAt]
			ns.Log("ui", "home: show me %s", entry.key)
			if entry.plain then
				FS.Start()
				UI.window:Hide()
			else
				UI.Open(entry.page[1], entry.page[2])
			end
			return true
		else
			local step = ns.FIRST_STEPS[self.rowAt]
			FS.Try(step.key)
			ns.Log("ui", "home: try %s", step.key)
			UI.window:Hide()
			return true
		end
	elseif spot == "top" and self.rowKind == "steps" then
		-- Skip This Step (the author, 12 Dec: "these card steps should be skippable"): it stays unticked
		-- here, and the next one shows.
		local step = ns.FIRST_STEPS[self.rowAt]
		if FS.Saved().done[step.key] then
			self.message = "Already done."
		else
			FS.Skip(step.key, "skipped from Home")
			self.message = step.name .. " skipped."
		end
	elseif spot == "left" then
		if self.rowKind == "next" then
			for _, entry in ipairs(self.next) do
				FS.OpenNext(entry.step.key)
			end
		elseif self.rowKind == "new" then
			ns.Hints.Hide()
		else
			FS.Hide()
		end
		self.rowKind, self.zone = nil, nil
	else
		return false
	end
	self:Show()
	return true
end

function page:OnPad(spot)
	if self.zone == "row" then
		return RowPad(self, spot)
	end
	if (spot == "up") and self.row:IsShown() and self.rowKind ~= "done" then
		self.zone = "row"
		self:Show()
		return true
	end
	local count = #CARDS
	if spot == "dleft" or spot == "up" then
		self.at = ((self.at or 1) - 2) % count + 1
	elseif spot == "dright" or spot == "down" then
		self.at = (self.at or 1) % count + 1
	elseif spot == "bottom" then
		local card = CARDS[self.at or 1]
		if InCombatLockdown() then
			self.message = "Out of a fight only."
		elseif card and card.open(self) then
			ns.Log("ui", "home: %s", card.key)
			return true
		end
	else
		return false
	end
	self:Show()
	return true
end

UI.HomePage = UI.AddPage(page)
