-- The setup guide, reworked 10 Dec (the author picked "Build it, ending on the real bar"; spec doc
-- section "Setup guide rework"). It opens the first time FamiliarPad does, and from Help › Run Setup
-- Again. For players new to a controller and for those who used the game's own controller mode.
--   Welcome: what FamiliarPad is, beside the controller's picture. Default (one press) or Custom.
--   Default: FamiliarPad's L1 / R1 targeting, bags, nameplates and quest marks. No button is bound
--     or unbound. (The chat keyboard is not in it: a hold on Create takes the game's pop-up focus,
--     so Release Spirit can't be reached that way, the author 9 Dec. Pick Each offers it.)
--   Custom: Your controller, Targeting, FamiliarPad's screens. The guide docks to the side like Live
--     Preview and the real game is the preview: the card with focus is put on for trying, Cross
--     keeps it, Circle goes back and puts back what was there, closing puts back what wasn't kept.
--   The end: the guide closes onto the real bar, lit as Quick Bind lights it, with a strip above
--     it: hold L2 / R2 to see a set, what the bar doesn't show, what changed, three tiles.
-- No drawn pictures of the game (the author, 10 Dec): the game itself shows. A fight closes the guide
-- and puts back what was only being tried. The guide takes the pad, so nothing is cast.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local Setup = {}
UI.Setup = Setup

local WELCOME_W, WELCOME_H = 1000, 560
local STRIP_W = 780
local CARD_W, CARD_H = 430, 92
local PICTURE_W, PICTURE_H = 420, 294 -- (the controller's part of the 1024 picture: 960 x 672)
local CUSTOM = { "controller", "targeting", "screens" }
local CUSTOM_NAME = { controller = "Your controller", targeting = "Targeting", screens = "FamiliarPad's screens" }

local frame, side
-- page: welcome, controller, targeting, screens, pick, bar. at: the card (or row) with focus.
-- before: each choice as it was when the guide opened; kept: the choices kept with Cross.
local state = { page = "welcome", at = 1 }

---------------------------------------------------------------------------
-- What the choices change

-- FamiliarPad's screens: { key, label, about, get(), set(on) }.
local CHAT_HOLD = { kind = "special", name = "CHAT" }
local function ChatOnView()
	local bind = ns.GetBind("", "view")
	return bind and bind.hold and bind.hold.kind == "special" and bind.hold.name == "CHAT" or false
end
local SCREENS = {
	{ "bags", "The game's bag in FamiliarPad's look", "Its frame, the free slots on top, the bar's slot art, the pointer in the item's colour.",
		function() return ns.db.bags.look ~= false end, function(on) ns.UI.GameBags.SetLook(on) end },
	{ "plates", "Nameplates for a controller", "Always shown, a size bigger, health as a number.",
		function() return ns.db.nameplates.started end, function(on)
			if on and not ns.db.nameplates.started then
				ns.StartNameplates(true)
			elseif not on and ns.db.nameplates.started then
				ns.PutBackNameplates()
				ns.db.nameplates.started = false
			end
		end },
	{ "marks", "Quest marks on nameplates", "A skull and 5/12 on enemies your quests need.",
		function() return ns.db.questMarks.show end, function(on) ns.db.questMarks.show = on end },
	{ "chat", "Chat keyboard on {view} (held)", "Holding {view} opens it; {view} then stops focusing the game's pop-ups.",
		ChatOnView, function(on)
			if on ~= ChatOnView() then
				ns.SetBind("", "view", "hold", on and CHAT_HOLD or nil)
			end
		end },
}
-- Default and All: every screen but the chat keyboard (see the top).
local RECOMMENDED_SCREENS = { bags = true, plates = true, marks = true, chat = false }

local function ScreensNow()
	local now = {}
	for _, screen in ipairs(SCREENS) do
		now[screen[1]] = screen[4]() and true or false
	end
	return now
end
local function SetScreens(wanted)
	for _, screen in ipairs(SCREENS) do
		local on = wanted[screen[1]] and true or false
		if (screen[4]() and true or false) ~= on then
			screen[5](on)
		end
	end
	ns.Send("SCREENS_CHANGED")
end

-- The controller FamiliarPad finds by itself (the device setting on auto).
local function FoundDevice()
	local saved = ns.db.device
	ns.db.device = "auto"
	local found = ns.DeviceType()
	ns.db.device = saved
	return found
end
local function SetDevice(device)
	if ns.db.device ~= device then
		ns.db.device = device
		ns.Send("DEVICE_CHANGED")
	end
end

-- Each page's cards: { title, lines, value, recommended }.
local function Cards(page)
	if page == "welcome" then
		return {
			{ "Default", "One press: FamiliarPad's screens and targeting. Every other button stays the game's.", "default", true },
			{ "Custom", "Controller, targeting, screens: three short pages.", "custom" },
		}
	elseif page == "controller" then
		local other = state.other or ns.DEVICE_TYPES[1]
		return {
			{ ns.DEVICE_LABEL[FoundDevice()] or "This controller", "The one FamiliarPad found. Button pictures everywhere follow it.", "auto", true },
			{ "Another controller", "{dpadlr} picks: " .. (ns.DEVICE_LABEL[other] or other) .. ".", other },
		}
	elseif page == "targeting" then
		return {
			{ "FamiliarPad's", "Tap: the nearest friend or enemy. Hold and push {rstick}: the one that way.", true, true },
			{ "The game's", "Hold, then pick with {rstick}. {lb} and {rb}'s sets stay the game's.", false },
		}
	elseif page == "screens" then
		return {
			{ "All", "Bags, nameplates and quest marks.", "all", true },
			{ "Pick each", "Each of FamiliarPad's screens On or Off.", "pick" },
			{ "The game's", "None of FamiliarPad's: the game's own bags and nameplates.", "none" },
		}
	end
	return {}
end

-- Puts a page's choice on: for trying (the card with focus) or kept.
local function Apply(page, value)
	if page == "controller" then
		SetDevice(value)
	elseif page == "targeting" then
		if ns.OwnTargeting() ~= value then
			ns.SetOwnTargeting(value)
		end
	elseif page == "screens" then
		if value == "all" then
			SetScreens(RECOMMENDED_SCREENS)
		elseif value == "none" then
			SetScreens({})
		elseif type(value) == "table" then
			SetScreens(value)
		end
	end
end

-- What a page was before the guide, or what was kept for it.
local function PutBack(page)
	local before = state.before
	if not before then
		return
	end
	local kept = state.kept[page]
	if kept ~= nil then
		Apply(page, kept)
	elseif page == "controller" then
		SetDevice(before.device)
	elseif page == "targeting" then
		Apply(page, before.targeting)
	elseif page == "screens" then
		SetScreens(before.screens)
	end
end

---------------------------------------------------------------------------
-- The window

local function Card(parent)
	local card = UI.ListRow(parent, "setup.card", CARD_H)
	UI.Background(card, C.box):SetDrawLayer("BACKGROUND", -8) -- (under the focus fill)
	card.title = UI.Text(card, "GameFontNormalLarge", C.text)
	card.title:SetPoint("TOPLEFT", 14, -12)
	card.title:SetJustifyH("LEFT")
	card.title:SetWordWrap(false)
	card.tag = CreateFrame("Frame", nil, card)
	UI.Name(card.tag, "setup.tag")
	card.tag:SetHeight(20)
	card.tag:SetPoint("LEFT", card.title, "RIGHT", 10, 0)
	UI.Outline(card.tag, 1, C.edge)
	card.tag.text = UI.Text(card.tag, "GameFontHighlightSmall", C.muted)
	card.tag.text:SetPoint("CENTER")
	card.tag.text:SetText("Recommended")
	card.tag:SetWidth(math.floor((card.tag.text:GetStringWidth() or 90) + 16))
	card.lines = UI.Text(card, "GameFontHighlight", C.text)
	card.lines:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -8)
	card.lines:SetJustifyH("LEFT")
	return card
end

local function Make()
	frame = CreateFrame("Frame", nil, UIParent)
	UI.Name(frame, "setup")
	frame:SetFrameStrata("DIALOG")
	frame:EnableMouse(true)
	frame:EnableGamePadButton(true)
	UI.Background(frame, C.window)
	frame.art = UI.GameFrame(frame)
	frame:Hide()
	UI.AddRoot(frame, true)

	frame.heading = UI.Text(frame, "GameFontNormal", C.gold)
	frame.heading:SetPoint("TOP", 0, -10)
	frame.heading:SetText("FamiliarPad")

	-- Custom's progress (not tabs: L1 / R1 don't move it): Custom, a dot for each page, Step 2 of 3.
	frame.progress = CreateFrame("Frame", nil, frame)
	UI.Name(frame.progress, "setup.progress")
	frame.progress:SetHeight(40)
	UI.Line(frame.progress, "BOTTOM")
	frame.progress.label = UI.Text(frame.progress, "GameFontHighlightSmall", C.muted)
	frame.progress.label:SetPoint("LEFT", S.pad, 0)
	frame.progress.label:SetText("Custom")
	frame.progress.dots = {}
	for index = 1, 3 do
		local dot = frame.progress:CreateTexture(nil, "ARTWORK")
		dot:SetSize(10, 10)
		dot:SetPoint("LEFT", frame.progress.label, "RIGHT", 10 + (index - 1) * 16, 0)
		frame.progress.dots[index] = dot
	end
	frame.progress.step = UI.Text(frame.progress, "GameFontHighlightSmall", C.text)
	frame.progress.step:SetPoint("LEFT", frame.progress.dots[3], "RIGHT", 10, 0)

	frame.title = UI.Text(frame, "GameFontNormalHuge", C.text)
	frame.title:SetJustifyH("LEFT")
	frame.title:SetWordWrap(false)
	frame.sub = UI.Text(frame, "GameFontHighlight", C.text)
	frame.sub:SetJustifyH("LEFT")

	frame.footer = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	frame.footer:SetText("Close and nothing changes.")

	frame.picture = frame:CreateTexture(nil, "ARTWORK")
	frame.picture:SetSize(PICTURE_W, PICTURE_H)
	frame.picture:SetTexCoord(32 / 1024, 992 / 1024, 224 / 1024, 896 / 1024)

	frame.cards = {}
	for index = 1, 3 do
		frame.cards[index] = Card(frame)
	end
	-- Pick each: a row for each screen, then Keep These.
	frame.rows = {}
	for index = 1, #SCREENS + 1 do
		local row = UI.ListRow(frame, "setup.row", S.tallRow)
		UI.Background(row, C.box):SetDrawLayer("BACKGROUND", -8)
		row.label = UI.Text(row, "GameFontHighlight", C.text)
		row.label:SetPoint("LEFT", 12, 0)
		row.label:SetJustifyH("LEFT")
		row.label:SetWordWrap(false)
		row.value = UI.Text(row, "GameFontHighlight", C.text)
		row.value:SetPoint("RIGHT", -12, 0)
		frame.rows[index] = row
	end

	-- Trying now (Custom): what the game beside shows.
	frame.trying = CreateFrame("Frame", nil, frame)
	UI.Name(frame.trying, "setup.trying")
	UI.Background(frame.trying, C.panel)
	UI.Line(frame.trying, "TOP")
	frame.trying.title = UI.Text(frame.trying, "GameFontNormalSmall", C.muted)
	frame.trying.title:SetPoint("TOPLEFT", S.pad, -12)
	frame.trying.title:SetText("Trying now")
	frame.trying.text = UI.Text(frame.trying, "GameFontHighlightSmall", C.text)
	frame.trying.text:SetPoint("TOPLEFT", frame.trying.title, "BOTTOMLEFT", 0, -6)
	frame.trying.text:SetJustifyH("LEFT")

	-- The end, on the real bar: hold a trigger (boxed until a set has been held once), what the
	-- bar doesn't show, what changed (the shared result line), three tiles.
	frame.how = CreateFrame("Frame", nil, frame)
	UI.Name(frame.how, "setup.how")
	frame.how:SetHeight(30)
	frame.how.box = UI.Outline(frame.how, 1, C.text)
	frame.how.text = UI.Text(frame.how, "GameFontHighlight", C.text)
	frame.how.text:SetPoint("LEFT", 8, 0)
	frame.how.text:SetWordWrap(false)
	frame.notOnBar = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	frame.notOnBar:SetJustifyH("LEFT")
	frame.result = UI.ResultLine(frame, STRIP_W - 2 * S.pad)
	frame.tiles = {}
	for index = 1, 3 do
		local tile = UI.ListRow(frame, "setup.tile", 44)
		UI.Background(tile, C.box):SetDrawLayer("BACKGROUND", -8)
		tile.text = UI.Text(tile, "GameFontHighlight", C.text)
		tile.text:SetPoint("CENTER")
		tile.text:SetWordWrap(false)
		frame.tiles[index] = tile
	end

	frame.hints = CreateFrame("Frame", nil, frame)
	UI.Name(frame.hints, "setup.hints")
	frame.hints:SetPoint("BOTTOMLEFT")
	frame.hints:SetPoint("BOTTOMRIGHT")
	frame.hints:SetHeight(S.hints)
	frame.hintTexts = {}

	-- Beside the docked guide, on the game: the controller's picture (Your controller) and the
	-- Live tag naming what is being tried (UI/Live.lua's look: the text colour, never gold).
	side = CreateFrame("Frame", nil, UIParent)
	UI.Name(side, "setup.side")
	side:SetFrameStrata("DIALOG")
	side:Hide()
	UI.AddRoot(side, true)
	side.tag = CreateFrame("Frame", nil, side)
	UI.Name(side.tag, "setup.livetag")
	side.tag:SetHeight(24)
	side.tag:SetPoint("TOPLEFT")
	UI.Background(side.tag, C.box)
	UI.Outline(side.tag, 1, C.text)
	side.tag.text = UI.Text(side.tag, "GameFontHighlightSmall", C.text)
	side.tag.text:SetPoint("LEFT", 8, 0)
	side.tag.text:SetWordWrap(false)
	side.picture = side:CreateTexture(nil, "ARTWORK")
	side.picture:SetSize(PICTURE_W, PICTURE_H)
	side.picture:SetPoint("TOPLEFT", 0, -40)
	side.picture:SetTexCoord(32 / 1024, 992 / 1024, 224 / 1024, 896 / 1024)

	frame:SetScript("OnGamePadButtonDown", function(self, key)
		-- (On Targeting, L1 and R1 go through to the game: the choice being tried works there.)
		local through = state.page == "targeting" and (key == "PADLSHOULDER" or key == "PADRSHOULDER")
		self:SetPropagateKeyboardInput(through and true or false)
		if not through then
			Setup.Pad(UI.KeySpot(key))
		end
	end)
	frame:SetScript("OnGamePadButtonUp", function(self, key)
		self:SetPropagateKeyboardInput(state.page == "targeting" and (key == "PADLSHOULDER" or key == "PADRSHOULDER"))
		if state.page == "bar" and (key == "PADLTRIGGER" or key == "PADRTRIGGER") then
			Setup.Refresh()
		end
	end)
	frame:EnableKeyboard(true)
	frame:SetScript("OnKeyDown", function(self, key)
		local escape = key == "ESCAPE"
		self:SetPropagateKeyboardInput(not escape)
		if escape then
			Setup.Finish()
		end
	end)
end

local function Hints(list)
	UI.PieceHints(frame.hints, frame.hintTexts, list)
end

local function Dot(dot, on)
	UI.Fill(dot, on and C.text or C.edge)
	dot:SetAlpha(on and 1 or 0.6)
end

-- Where the guide sits: Welcome in the middle; Custom docked down the left like Live Preview
-- (UI/Shell.lua's sizes); the end above FamiliarPad's bar.
local function Place(page)
	local width, height = UIParent:GetWidth(), UIParent:GetHeight()
	frame:ClearAllPoints()
	if page == "welcome" then
		local scale = math.min(1, (width * 0.9) / WELCOME_W, (height * 0.8) / WELCOME_H)
		frame:SetScale(scale)
		frame:SetSize(WELCOME_W, WELCOME_H)
		frame:SetPoint("CENTER")
	elseif page == "bar" then
		local scale = math.min(1, (width * 0.9) / STRIP_W)
		frame:SetScale(scale)
		local box = UI.Bar and UI.Bar.Box and UI.Bar.Box()
		if box and box:IsShown() and box:GetTop() then
			local lift = box:GetTop() * box:GetEffectiveScale() / frame:GetEffectiveScale()
			frame:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", width / 2 / scale, lift + 16)
		else
			frame:SetPoint("BOTTOM", 0, 200)
		end
	else
		local scale = math.min(1, math.max(0.75, (width * 0.33) / UI.DOCK.width))
		frame:SetScale(scale)
		local margin = UI.SCREEN_MARGIN
		frame:SetSize(UI.DOCK.width, math.floor((height - 2 * margin) / scale))
		frame:SetPoint("TOPLEFT", margin / scale, -margin / scale)
	end
end

local function ShowCard(card, entry, focus, width)
	card:SetShown(entry ~= nil)
	if not entry then
		return
	end
	card:SetWidth(width)
	card.title:SetText(entry[1])
	card.tag:SetShown(entry[4] and true or false)
	card.title:SetWidth(math.min(width - 28 - (entry[4] and card.tag:GetWidth() + 10 or 0), card.title:GetStringWidth() + 4))
	card.lines:SetWidth(width - 28)
	card.lines:SetText(entry[2])
	card:SetHeight(math.max(CARD_H, math.floor(card.lines:GetStringHeight() + 52)))
	UI.ListRowOn(card, focus)
end

-- What the strip at the end says changed.
local function Changed()
	if state.result then
		return state.result
	end
	local parts = {}
	local kept = state.kept
	if kept.targeting ~= nil then
		table.insert(parts, kept.targeting and "FamiliarPad's targeting on {lb} {rb}" or "the game's targeting on {lb} {rb}")
	end
	if kept.controller ~= nil then
		table.insert(parts, "pictures for " .. (ns.DEVICE_LABEL[ns.DeviceType()] or "your controller"))
	end
	local on = {}
	for _, screen in ipairs(SCREENS) do
		if screen[4]() and not state.before.screens[screen[1]] then
			table.insert(on, (screen[2]:gsub(" .*", ""):lower()))
		end
	end
	if #on > 0 then
		table.insert(parts, "FamiliarPad's " .. table.concat(on, ", "))
	end
	return #parts > 0 and ("Set: " .. table.concat(parts, "; ") .. ".") or "Nothing changed: everything is as the game has it."
end

function Setup.Refresh()
	if not (frame and frame:IsShown()) then
		return
	end
	local page = state.page
	local docked = page == "controller" or page == "targeting" or page == "screens" or page == "pick"
	Place(page)
	for _, card in ipairs(frame.cards) do card:Hide() end
	for _, row in ipairs(frame.rows) do row:Hide() end
	for _, tile in ipairs(frame.tiles) do tile:Hide() end
	frame.picture:Hide()
	frame.footer:Hide()
	frame.trying:Hide()
	frame.how:Hide()
	frame.notOnBar:Hide()
	frame.result:Hide()
	frame.progress:SetShown(docked)
	frame.heading:SetShown(page ~= "bar")
	frame.art:SetShown(page ~= "bar")
	side:Hide()
	frame.title:ClearAllPoints()
	frame.sub:ClearAllPoints()

	if page == "welcome" then
		frame.picture:SetTexture(ns.DevicePicture() and ns.DevicePicture().file or nil)
		frame.picture:SetShown(ns.DevicePicture() ~= nil)
		frame.picture:ClearAllPoints()
		frame.picture:SetPoint("LEFT", 40, 10)
		local x = 40 + PICTURE_W + 40
		local width = WELCOME_W - x - 40
		frame.title:SetPoint("TOPLEFT", x, -70)
		frame.title:SetWidth(width)
		frame.title:SetText("Welcome to FamiliarPad")
		frame.sub:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -12)
		frame.sub:SetWidth(width)
		frame.sub:SetText("FamiliarPad adds to the game's controller mode.\nAny spell, item or ring on any button.\nBags and nameplates made for a pad.")
		local y = -210
		for index, entry in ipairs(Cards(page)) do
			local card = frame.cards[index]
			card:ClearAllPoints()
			card:SetPoint("TOPLEFT", x, y)
			ShowCard(card, entry, index == state.at, width)
			y = y - card:GetHeight() - 16
		end
		frame.sub:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
		frame.footer:ClearAllPoints()
		frame.footer:SetPoint("TOPLEFT", x, y - 4)
		frame.footer:Show()
		Hints({ { "dpadud", "Move" }, { "bottom", "Choose" }, { "menu", "Close" } })
		return
	end

	if docked then
		local step = page == "pick" and 3 or (page == "controller" and 1 or page == "targeting" and 2 or 3)
		frame.progress:ClearAllPoints()
		frame.progress:SetPoint("TOPLEFT", 0, -36)
		frame.progress:SetPoint("TOPRIGHT", 0, -36)
		for index, dot in ipairs(frame.progress.dots) do
			Dot(dot, index <= step)
		end
		frame.progress.step:SetText(("Step %d of 3"):format(step))
		local width = UI.DOCK.width - 2 * S.pad
		frame.title:SetPoint("TOPLEFT", S.pad, -92)
		frame.title:SetWidth(width)
		frame.sub:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -6)
		frame.sub:SetWidth(width)
		frame.sub:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
		local trying
		if page == "pick" then
			frame.title:SetText("Pick each")
			frame.sub:SetText("Each shows as you change it.")
			local y = -160
			for index, row in ipairs(frame.rows) do
				local screen = SCREENS[index]
				row:ClearAllPoints()
				row:SetPoint("TOPLEFT", S.pad, y)
				row:SetPoint("TOPRIGHT", -S.pad, y)
				row.label:SetWidth(width - 90)
				row.label:SetText(screen and screen[2] or "Keep These")
				row.value:SetText(screen and (state.pick[screen[1]] and "On" or "Off") or "")
				UI.ListRowOn(row, index == state.at)
				row:Show()
				y = y - S.tallRow - 4
			end
			local screen = SCREENS[state.at]
			trying = screen and screen[3] or "{bottom} keeps these and goes on."
			Hints({ { "dpadud", "Move" }, { "bottom", screen and "Change" or "Choose" }, { "right", "Back" }, { "menu", "Close" } })
		else
			frame.title:SetText(CUSTOM_NAME[page] .. (page == "targeting" and " on {lb} / {rb}" or ""))
			frame.sub:SetText(page == "controller" and "Button pictures everywhere follow it." or "Highlight one and try it in the game.")
			local y = -160
			for index, entry in ipairs(Cards(page)) do
				local card = frame.cards[index]
				card:ClearAllPoints()
				card:SetPoint("TOPLEFT", S.pad, y)
				ShowCard(card, entry, index == state.at, width)
				y = y - card:GetHeight() - 12
			end
			local entry = Cards(page)[state.at]
			if page == "controller" then
				trying = "Every button picture now shows the " .. (entry and entry[1] or "") .. "'s."
			elseif page == "targeting" then
				-- (Every button of the sets is listed on Targeting › Targeting Buttons. The list itself
				-- doesn't fit the docked guide under its cards at 1280x800, so it is named here.)
				trying = (entry and entry[3]) and "{lb} and {rb} work FamiliarPad's way in the game beside: try them. Every button of their sets: Help › Targeting Buttons."
					or "{lb} and {rb} work the game's way in the game beside: try them."
			else
				trying = entry and entry[3] == "none" and "The game's own bags and nameplates show now."
					or "The nameplates around you change now; bags open FamiliarPad's way."
			end
			local list = { { "dpadud", "Move" }, { "bottom", "Choose" }, { "right", "Back" }, { "menu", "Close" } }
			if page == "controller" then
				table.insert(list, 2, { "dpadlr", "Another" })
			elseif page == "targeting" then
				table.insert(list, 1, { "lbrb", "Try" })
			end
			Hints(list)
		end
		frame.trying:ClearAllPoints()
		frame.trying:SetPoint("BOTTOMLEFT", 0, S.hints)
		frame.trying:SetPoint("BOTTOMRIGHT", 0, S.hints)
		frame.trying.text:SetWidth(width)
		frame.trying.text:SetText(trying .. " " .. "{bottom} keeps it; {right} puts back what was there.")
		frame.trying:SetHeight(math.floor(frame.trying.text:GetStringHeight() + 44))
		frame.trying:Show()
		-- Beside the guide, on the game: the Live tag, and the controller's picture on its page.
		side:ClearAllPoints()
		side:SetScale(frame:GetScale())
		side:SetSize(PICTURE_W, PICTURE_H + 40)
		side:SetPoint("TOPLEFT", frame, "TOPRIGHT", 40, -24)
		local tag = page == "controller" and ("Live · Trying: " .. (Cards(page)[state.at] or {})[1])
			or page == "targeting" and ("Live · Trying: " .. ((Cards(page)[state.at] or {})[3] and "FamiliarPad's" or "the game's") .. " targeting")
			or "Live · Trying: " .. ((page == "pick" and "Pick each") or (Cards(page)[state.at] or {})[1] or "")
		side.tag.text:SetText(tag)
		side.tag:SetWidth(math.floor(side.tag.text:GetStringWidth() + 16))
		local picture = page == "controller" and ns.DevicePicture()
		side.picture:SetShown(picture and true or false)
		if picture then
			side.picture:SetTexture(picture.file)
		end
		side:Show()
		return
	end

	-- The end: a strip above the real bar.
	local width = STRIP_W - 2 * S.pad
	frame.title:SetPoint("TOPLEFT", S.pad, -14)
	frame.title:SetWidth(width)
	frame.title:SetText("This is your bar")
	frame.how:ClearAllPoints()
	frame.how:SetPoint("TOPLEFT", S.pad - 8, -48)
	frame.how.text:SetText("Hold {lt}, {rt} or both: the bar shows that set.")
	frame.how:SetWidth(math.floor(frame.how.text:GetStringWidth() + 16))
	frame.how.box:SetShown(not ns.db.setsTried)
	frame.how:Show()
	frame.notOnBar:ClearAllPoints()
	frame.notOnBar:SetPoint("TOPLEFT", S.pad, -86)
	frame.notOnBar:SetWidth(width)
	frame.notOnBar:SetText("Not on the bar: {lb} {rb} " .. (ns.OwnTargeting() and "target" or "the game's targeting")
		.. " · {menu} Game Menu · hold {l3} + {r3}: FamiliarPad.")
	frame.notOnBar:Show()
	local y = -86 - math.floor(frame.notOnBar:GetStringHeight()) - 12
	if state.showResult or state.note then
		frame.result:ClearAllPoints()
		frame.result:SetPoint("TOPLEFT", S.pad, y)
		frame.result.text:SetText(state.note or Changed())
		frame.result:SetHeight(math.max(S.smallRow, math.floor(frame.result.text:GetStringHeight() + 16)))
		frame.result:Show()
		y = y - frame.result:GetHeight() - 12
	end
	local names = { "Put a Spell on a Button", state.ring and "Close the Ring" or "Try a Ring", "Change Setup" }
	local tileWidth = math.floor((width - 2 * 16) / 3)
	for index, tile in ipairs(frame.tiles) do
		tile:ClearAllPoints()
		tile:SetPoint("TOPLEFT", S.pad + (index - 1) * (tileWidth + 16), y)
		tile:SetWidth(tileWidth)
		tile.text:SetWidth(tileWidth - 12)
		tile.text:SetText(names[index])
		UI.ListRowOn(tile, index == state.at)
		tile:Show()
	end
	y = y - 44 - 12
	frame:SetSize(STRIP_W, -y + S.hints)
	Hints({ { "ltrt", "Hold: Show Set" }, { "dpadlr", "Move" }, { "bottom", "Choose" }, { "right", "Back" }, { "menu", "Close" } })
	-- (The bar shows the set held, lit as for Quick Bind.)
	if UI.Bar and UI.Bar.Quick then
		local held = UI.HeldLayer()
		UI.Bar.Quick((held == "LT" or held == "RT" or held == "LTRT") and held or "")
	end
end

-- Leaves a page of Custom: what was only being tried goes back.
local function Leave(page)
	if page == "pick" then
		page = "screens"
	end
	if page == "controller" or page == "targeting" or page == "screens" then
		PutBack(page)
	end
end

local function Go(page, at)
	if UI.Bar and UI.Bar.Quick and state.page == "bar" and page ~= "bar" then
		UI.Bar.Quick(nil)
	end
	if state.page == "bar" and state.ring then
		UI.RingDemo(false)
		state.ring = nil
	end
	state.page = page
	local cards = Cards(page)
	-- (Focus opens on what was kept, else on Recommended: the first card.)
	state.at = at or 1
	if not at and state.kept[page] ~= nil then
		for index, entry in ipairs(cards) do
			if entry[3] == state.kept[page] or (page == "screens" and type(state.kept[page]) == "table" and entry[3] == "pick") then
				state.at = index
			end
		end
	end
	if cards[state.at] and page ~= "welcome" then
		Apply(page, page == "screens" and cards[state.at][3] == "pick" and state.pick or cards[state.at][3])
	end
	if page == "bar" and not ns.db.setsTried then
		state.at = 1
	end
	ns.Log("ui", "setup %s", page)
	Setup.Refresh()
end

local function Keep(page, value)
	state.kept[page] = value
	Apply(page, value)
end

local function Default()
	Keep("targeting", true)
	Keep("screens", "all")
	state.result = "Default set: FamiliarPad's targeting on {lb} {rb}, and the bags' look, nameplates and quest marks. Every other button is the game's."
	state.showResult = true
	Go("bar")
end

-- The guide's buttons (the Style board): Options Close everywhere, Circle Back, Cross Choose,
-- the D-pad moves. On the end strip Circle ends the guide too: there is nothing under it.
function Setup.Pad(spot)
	local page = state.page
	ns.Log("input", "setup %s", spot)
	if spot == "menu" then
		Setup.Finish()
		return
	end
	if page == "bar" then
		if spot == "lt" or spot == "rt" then
			ns.db.setsTried = true
		elseif spot == "dleft" or spot == "dright" then
			state.at = math.max(1, math.min(3, state.at + (spot == "dleft" and -1 or 1)))
		elseif spot == "right" then
			Setup.Finish()
			return
		elseif spot == "bottom" then
			if state.at == 1 then
				Setup.Finish()
				if UI.QuickBind and UI.QuickBind.Enter then
					UI.QuickBind.Enter()
				end
				return
			elseif state.at == 2 then
				if state.ring then
					state.ring = nil
					UI.RingDemo(false)
				elseif UI.RingDemo(true) then
					state.ring = true
				else
					state.note = "No ring has anything in it yet: FamiliarPad › Rings makes one."
				end
			else
				Go("welcome")
				return
			end
		end
		Setup.Refresh()
		return
	end
	local cards = Cards(page)
	if page == "pick" then
		local count = #frame.rows
		if spot == "up" or spot == "down" then
			state.at = math.max(1, math.min(count, state.at + (spot == "up" and -1 or 1)))
		elseif spot == "right" then
			Go("screens", 2)
			return
		elseif spot == "bottom" then
			local screen = SCREENS[state.at]
			if screen then
				state.pick[screen[1]] = not state.pick[screen[1]]
				Apply("screens", state.pick)
			else
				local wanted = {}
				for key, on in pairs(state.pick) do wanted[key] = on end
				Keep("screens", wanted)
				state.showResult = true
				Go("bar")
				return
			end
		end
		Setup.Refresh()
		return
	end
	if spot == "up" or spot == "down" then
		local at = math.max(1, math.min(#cards, state.at + (spot == "up" and -1 or 1)))
		if at ~= state.at then
			state.at = at
			if page ~= "welcome" then
				local value = cards[at][3]
				Apply(page, page == "screens" and value == "pick" and state.pick or value)
			end
		end
	elseif page == "controller" and (spot == "dleft" or spot == "dright") then
		local list, at = ns.DEVICE_TYPES, 1
		for index, deviceType in ipairs(list) do
			if deviceType == (state.other or list[1]) then at = index end
		end
		state.other = list[(at - 1 + (spot == "dleft" and -1 or 1)) % #list + 1]
		state.at = 2
		Apply(page, state.other)
	elseif spot == "right" then
		if page == "welcome" then
			return
		end
		Leave(page)
		local index = 0
		for i, name in ipairs(CUSTOM) do
			if name == page then index = i end
		end
		Go(index > 1 and CUSTOM[index - 1] or "welcome")
		return
	elseif spot == "bottom" and cards[state.at] then
		local value = cards[state.at][3]
		if page == "welcome" then
			if value == "default" then
				Default()
			else
				Go("controller")
			end
			return
		elseif page == "screens" and value == "pick" then
			Go("pick")
			return
		end
		Keep(page, value)
		if page == "screens" then
			state.showResult = true
			Go("bar")
		else
			for index, name in ipairs(CUSTOM) do
				if name == page then
					Go(CUSTOM[index + 1])
					return
				end
			end
		end
		return
	end
	Setup.Refresh()
end

-- Opens the guide on Welcome.
function Setup.Open()
	if ns.Asleep() then
		return
	end
	if InCombatLockdown() then
		ns.Print("Setup waits until the fight is over.")
		return
	end
	if not frame then
		Make()
	end
	if UI.window and UI.window:IsShown() then
		UI.window:Hide()
	end
	state.before = { device = ns.db.device, targeting = ns.OwnTargeting(), screens = ScreensNow() }
	state.kept, state.result, state.showResult, state.other, state.note = {}, nil, false, nil, nil
	state.pick = ScreensNow()
	state.page = nil
	frame:Show()
	Go("welcome")
end

-- Closes it: whatever was only being tried goes back; what was kept stays.
function Setup.Finish()
	ns.db.setupSeen = true
	if not (frame and frame:IsShown()) then
		return
	end
	for _, page in ipairs(CUSTOM) do
		if state.kept[page] == nil then
			PutBack(page)
		end
	end
	if state.page == "bar" then
		if UI.Bar and UI.Bar.Quick then UI.Bar.Quick(nil) end
		if state.ring then UI.RingDemo(false) state.ring = nil end
	end
	frame:Hide()
	side:Hide()
	ns.Log("ui", "setup closed on %s", tostring(state.page))
end

function Setup.Frame()
	return frame
end

function Setup.Side()
	return side
end

function Setup.State()
	return state
end

ns.defaults.setupSeen = false
ns.defaults.setsTried = false

-- A fight closes the guide, so every button is the player's again at once; what was only being
-- tried goes back (FamiliarPad's Targeting waits for the fight to end by itself).
ns.On("PLAYER_REGEN_DISABLED", function()
	if frame and frame:IsShown() then
		Setup.Finish()
	end
end)

ns.Command("setup", function() Setup.Open() end, "the setup guide")
