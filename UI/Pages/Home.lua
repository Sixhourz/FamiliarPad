-- Home (spec "Home, Your Buttons, All Actions, Reset", part B; the author OK'd the mockup 11 Dec 4:51 PM):
-- the first section on the rail, and the first thing seen after each login or reload (UI/Shell.lua
-- starts there; later opens go back to the last place). One page, no tabs.
--   The hero: FamiliarPad, what it is, the version, the controller's name and picture, and Ready,
--   or the first problem in its place.
--   Three cards: Quick Bind, Rings, FamiliarPad Edit Mode. The D-pad moves, {bottom} opens.
--   A tip line: hold {l3} + {r3} to open FamiliarPad; {menu} opens the Main Menu.
--   Beside it: What's New in this version (a few lines, and a card that shows everything new),
--   then the checks: the game's Gamepad setting, a controller, and another controller add-on on.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local ASIDE_W = 280
local HERO_H, CARD_H, TIP_H, CARD_PIC = 188, 176, 44, 64
local PICTURE_H = 168 -- (the controller, cut as the setup guide cuts it: 960 x 672 of 1024)
local PICTURE_W = math.floor(PICTURE_H * 960 / 672 + 0.5)
UI.HOME = { aside = ASIDE_W, hero = HERO_H, card = CARD_H, tip = TIP_H }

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
ns.On("PLAYER_ENTERING_WORLD", function(_, login, reload)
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
	self.tipText:SetText("Hold {l3} + {r3} anywhere to open FamiliarPad.   {menu} opens the Main Menu.")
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
	for index, card in ipairs(CARDS) do
		if not card.aside then
			local button = self.cards[index]
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", self.hero, "BOTTOMLEFT", x, -S.gap)
			button:SetWidth(cardW)
			button.title:SetWidth(cardW - 24)
			button.line2:SetWidth(cardW - 32)
			x = x + cardW + S.gap
		end
	end
	self.tip:ClearAllPoints()
	self.tip:SetPoint("TOPLEFT", self.cards[1], "BOTTOMLEFT", 0, -S.gap)
	self.tip:SetPoint("TOPRIGHT", self.hero, "BOTTOMRIGHT", 0, -(S.gap + CARD_H + S.gap))
	self.tipText:SetWidth(width - 36)
end

function page:Show()
	Place(self)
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
	for index, button in ipairs(self.cards) do
		UI.ListRowOn(button, index == self.at)
		if button.title then
			local color = index == self.at and C.gold or C.text
			button.title:SetTextColor(color[1], color[2], color[3], 1)
		end
	end
	UI.ShowResult(self, self.message)
	self.message = nil
	self.hints = { { "bottom", "Open" }, { "view", "Search" }, { "lbrb", "Section" }, { "dpad", "Move" }, { "right", "Back" } }
	UI.SetHints(self.hints)
end

function page:FocusKey()
	return self.at
end

function page:OnPad(spot)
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
