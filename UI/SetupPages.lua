-- First launch, then what FamiliarPad adds (the author, 15 Dec 2:25 PM CT: "This look good. Go ahead"; board
-- SetupShowMe; brief BUILD-BRIEF-showme.md in the project files). The author: a new player can't tell
-- "what all just changed or what additional features I get"; the guide "should simply move to each feature,
-- read-only basically. They don't do anything, it just shows them it."
--
-- Promises:
--  1. After the first-launch window's Yes (UI/Setup.lua), six pages, one at a time, in a 420-wide window
--     centred in the upper middle of the screen (the author, 16 Dec: never in a corner), bigger on a big
--     screen (body text at least ~1.4% of its height): a head row "What FamiliarPad Adds", six dots (this
--     page bright, pages seen dim gold, the rest empty) and "n of 6"; the title in gold, one line, a muted
--     "Without FamiliarPad: ..." line where sure, and a filled foot "Find it: <where>". {bottom} Next,
--     {right} Back, {menu} Skip; the last page {bottom} Done.
--  2. Read only: no page changes a setting, a bind, a ring or a saved value. Only Next, Back and Skip
--     are taken (the window holds the pad, as the first-launch window does).
--  3. What a page is about is shown with it, from the build itself, never over the guide: the real bar's
--     face buttons lit in the game's focus glow, the rest of the bar dimmed; the player's own targeting on
--     the prompts' plate under the guide; a ring of spells held open beside it (the class's, else one
--     made from known spells for the picture only, else the Main Menu ring; the stick picks, nothing is
--     cast); Edit Mode's own boxes and names over the screen, read only (UI.EditMode.Look); chat hidden
--     and shown live. The window is as tall as its words. Quick Bind: words only.
--  4. Hide Chat's page: while it shows, chat fades out over 1.5 s, stays hidden 2 s, fades back in over
--     1.5 s, stays 2 s, and again, through Hide Chat's own engine and every guard (CLAUDE.md rule 11):
--     only the fade is longer. While hidden, Hide Chat's own samples show: a whisper's toast and the
--     Activity Feed's rows (the author, 16 Dec). A guard that holds (a chat edit box with focus, typing)
--     holds the loop. Leaving the page (Next, Back, Skip, a fight, Gamepad mode off) puts chat back as it
--     was. With Hide Chat standing down (an older Forever Chat Toggle loaded), words only.
--  5. A fight closes it (the Setup screen, Core/Lifecycle.lua); nothing is left changed.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local Pages = {}
UI.SetupPages = Pages
-- (The lifecycle: on with Gamepad mode. Off: the page goes, chat and the ring demo put back.)
local part = ns.Part("SetupPages")

local WIDTH = 420
local EDGE = 18
local HEAD_H = 38
local DOT = 12
local MARGIN = 16 -- (from the screen's edges)
local TOP_AT, BODY_SHARE, BODY = 0.12, 0.014, 16 -- (where it sits and how big: Place)
local SHOW_GAP = 40 -- (from the guide to what it shows)
local DIM = 0.35

-- The chat loop (seconds).
Pages.CHAT_FADE, Pages.CHAT_HOLD = 1.5, 2

Pages.GAME = "Without FamiliarPad: "
Pages.LIST = {
	{ key = "anybutton", title = "Change Any Button", show = "face",
		line = "Any spell, item or ring on any button, the face buttons too: {top} {right} {left} {bottom}",
		game = "these four are fixed (Inspect, Back, Interact, Jump).",
		later = "FamiliarPad › Keybindings" },
	{ key = "quickbind", title = "Quick Bind",
		line = "Change a button right on your bar. In the spellbook, press {left} on a spell, then the button it goes on.",
		later = "FamiliarPad › Keybindings › Quick Bind" },
	{ key = "targeting", title = "Rebind Targeting", show = "targets",
		line = "Change what {lb} and {rb} target, on a tap and on a hold. They start as the game's.",
		game = "what {lb} / {rb} target is fixed.",
		later = "FamiliarPad › Targeting" },
	{ key = "rings", title = "Rings", show = "ring",
		line = "Many spells on one button: hold it, point the stick, let go. Some come ready made for your class.",
		game = "one button holds one action.",
		later = "FamiliarPad › Rings" },
	{ key = "editmode", title = "Edit Mode for the Pad", show = "edit",
		line = "Move the game's pieces and FamiliarPad's with the sticks, and open each piece's settings.",
		later = "FamiliarPad › Edit Mode" },
	{ key = "hidechat", title = "Hide Chat", show = "chat",
		line = "One press hides the game's chat. Whispers still show as a short note. Start typing and chat comes back.",
		game = "chat stays on screen.",
		later = "Main Menu ring › Hide Chat, or FamiliarPad › Interface › Chat" },
}
Pages.COUNT = #Pages.LIST
Pages.SEEN_ALPHA = 0.45
Pages.HINTS = { { "bottom", "Next" }, { "right", "Back" }, { "menu", "Skip" } }
Pages.LAST_HINTS = { { "bottom", "Done" }, { "right", "Back" } }

local frame, shown
local at -- the page showing (1 to COUNT), or nil

local function Make()
	frame = CreateFrame("Frame", nil, ns.Layer)
	UI.Sized(frame) -- (the window's text sizes, 14 / 16 / 20)
	UI.Name(frame, "setup.pages")
	frame:SetFrameStrata("DIALOG")
	frame:EnableMouse(true)
	frame:EnableGamePadButton(true)
	UI.Background(frame, C.window)
	frame.art = UI.GameFrame(frame)
	frame:Hide()
	UI.AddRoot(frame, true)
	if UI.HasArt("gamepad-uiframemetal-focus") then
		frame.glow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
		frame.glow:SetAtlas("gamepad-uiframemetal-focus")
		frame.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		frame.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
	end
	local band = CreateFrame("Frame", nil, frame)
	band:SetAllPoints()
	band:SetFrameLevel(frame:GetFrameLevel() + 25)
	frame.heading = UI.BandTitle(UI.Text(band, "GameFontNormalLarge", C.title))
	frame.heading:SetPoint("CENTER", frame, "TOP", 0, -UI.FRAME.top / 2)
	frame.heading:SetText("FamiliarPad")

	-- (The world behind a little darker, as under the first-launch window.)
	frame.dim = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(frame.dim, "setup.pages.dim", "overlay")
	frame.dim:SetFrameStrata("BACKGROUND")
	frame.dim:SetFrameLevel(0)
	frame.dim:SetAllPoints(UIParent)
	frame.dim:EnableMouse(false)
	UI.Fill(frame.dim:CreateTexture(nil, "BACKGROUND"), { 0, 0, 0, DIM }):SetAllPoints()
	frame.dim:Hide()

	local width = WIDTH - 2 * EDGE
	local top = UI.FRAME.top
	-- The head row: "What FamiliarPad Adds", the dots, "n of 6", a line under it.
	frame.head = UI.Text(frame, "GameFontHighlight", C.muted)
	frame.head:SetPoint("TOPLEFT", EDGE, -(top + 11))
	frame.head:SetText("What FamiliarPad Adds")
	frame.head:SetWordWrap(false)
	frame.dots = {}
	for index = 1, Pages.COUNT do
		local dot = frame:CreateTexture(nil, "ARTWORK")
		UI.Name(dot, "setup.pages.dot")
		dot:SetSize(DOT, DOT)
		dot:SetPoint("LEFT", frame.head, "RIGHT", 8 + (index - 1) * (DOT + 4), 0)
		frame.dots[index] = dot
	end
	frame.count = UI.Text(frame, "GameFontHighlight", C.text)
	frame.count:SetPoint("LEFT", frame.dots[Pages.COUNT], "RIGHT", 8, 0)
	frame.count:SetWordWrap(false)
	frame.rule = frame:CreateTexture(nil, "ARTWORK")
	UI.Fill(frame.rule, C.edge)
	frame.rule:SetHeight(1)
	frame.rule:SetPoint("TOPLEFT", UI.FRAME.side, -(top + HEAD_H))
	frame.rule:SetPoint("TOPRIGHT", -UI.FRAME.side, -(top + HEAD_H))

	frame.title = UI.Text(frame, "GameFontNormalHuge", C.gold)
	frame.title:SetPoint("TOPLEFT", EDGE, -(top + HEAD_H + 18))
	frame.title:SetWidth(width)
	frame.title:SetJustifyH("LEFT")
	frame.title:SetWordWrap(false)
	frame.line = UI.Text(frame, "GameFontHighlight", C.text)
	frame.line:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -14)
	frame.line:SetWidth(width)
	frame.line:SetJustifyH("LEFT")
	frame.game = UI.Text(frame, "GameFontHighlight", C.muted)
	frame.game:SetPoint("TOPLEFT", frame.line, "BOTTOMLEFT", 0, -14)
	frame.game:SetWidth(width)
	frame.game:SetJustifyH("LEFT")

	-- The foot: "Find it: <where>", on a filled band (Home's tip line look).
	frame.foot = CreateFrame("Frame", nil, frame)
	UI.Name(frame.foot, "setup.pages.foot")
	UI.Background(frame.foot, C.box)
	frame.foot.text = UI.Text(frame.foot, "GameFontHighlight", C.text)
	frame.foot.text:SetPoint("TOPLEFT", EDGE - UI.FRAME.side, -12)
	frame.foot.text:SetWidth(width)
	frame.foot.text:SetJustifyH("LEFT")

	frame.hints = CreateFrame("Frame", nil, frame)
	UI.Name(frame.hints, "setup.pages.hints")
	frame.hints:SetPoint("BOTTOMLEFT")
	frame.hints:SetPoint("BOTTOMRIGHT")
	frame.hints:SetHeight(S.hints)
	frame.hintTexts = {}

	frame:SetScript("OnGamePadButtonDown", function(self, key)
		UI.PassKey(self, false)
		Pages.Pad(UI.KeySpot(key))
	end)
	frame:EnableKeyboard(true)
	frame:SetScript("OnKeyDown", function(self, key)
		local escape = key == "ESCAPE"
		UI.PassKey(self, not escape)
		if escape then
			UI.Setup.Finish()
		end
	end)
	frame:SetScript("OnUpdate", ns.Metered("SetupPages", function(_, elapsed) Pages.Tick(elapsed) end))
end

---------------------------------------------------------------------------
-- What each page shows beside it (promise 3). Each has a Show and a Stop; Stop puts back all it did.

-- The rest of the bar dimmed, so the four are what the eye finds (as the first build's Bind step did,
-- the author 12 Dec 10:11 AM CT: "dim the other sets and just have" the four "lit up"). A slot drawn again
-- sets its own alpha back, so it is put on again each tick while the page shows; off puts back 1.
Pages.BAR_DIM = 0.25
local function BarOthers()
	local list, seen, faces = {}, {}, {}
	for _, spot in ipairs({ "bottom", "right", "left", "top" }) do
		local slot = UI.Bar.SlotOf("", spot)
		if slot then
			faces[slot] = true
		end
	end
	for _, layer in ipairs(ns.LAYERS_ORDER or { "" }) do
		for _, entry in ipairs(ns.SPOTS or {}) do
			local slot = UI.Bar.SlotOf(layer, entry.spot)
			if slot and not faces[slot] and not seen[slot] then
				seen[slot] = true
				table.insert(list, slot)
			end
		end
	end
	local extras = UI.Bar.extras
	for _, shoulder in ipairs(extras and extras.shoulders or {}) do
		for _, piece in ipairs({ shoulder.bg, shoulder.icon, shoulder.own, shoulder.lit }) do
			table.insert(list, piece)
		end
	end
	for _, action in ipairs(extras and extras.actions or {}) do
		table.insert(list, action.holder or action)
	end
	return list
end
local function BarDim(on)
	for _, piece in ipairs(BarOthers()) do
		piece:SetAlpha(on and Pages.BAR_DIM or 1)
	end
end
Pages.BarOthers = BarOthers

-- The real bar's four face buttons in the game's focus glow (actionbarbutton.xml, CircleGlowFocus /
-- SquareGlowFocus, the glow round a slot: UI/GameBags.lua's pointer has the same).
local GLOW = 74 / 64
local face
local function FaceShow()
	local bar = UI.Bar and UI.Bar.Box and UI.Bar.Box()
	if not (bar and bar:IsShown()) then
		return false
	end
	if not face then
		face = CreateFrame("Frame", nil, ns.Layer)
		UI.Name(face, "setup.pages.face", "overlay")
		face:SetFrameStrata("HIGH")
		face:EnableMouse(false)
		face:SetAllPoints(UIParent)
		face.glows = {}
	end
	local any = false
	for _, spot in ipairs({ "bottom", "right", "left", "top" }) do
		local slot = UI.Bar.SlotOf("", spot)
		local glow = face.glows[spot]
		if not glow then
			glow = face:CreateTexture(nil, "OVERLAY")
			UI.Name(glow, "setup.pages.faceglow")
			face.glows[spot] = glow
		end
		if slot and slot:IsShown() then
			glow:SetAtlas(slot.square and "gamepad-actionbar-fx-squareglw" or "gamepad-actionbar-fx-circglw")
			local size = (slot:GetWidth() or 0) * (slot:GetEffectiveScale() or 1) / (face:GetEffectiveScale() or 1)
			glow:SetSize(size * GLOW, size * GLOW)
			glow:ClearAllPoints()
			glow:SetPoint("CENTER", slot, "CENTER")
			glow:Show()
			any = true
		else
			glow:Hide()
		end
	end
	face:SetShown(any)
	if any then
		BarDim(true)
	end
	return any
end
local function FaceStop()
	if face then
		face:Hide()
	end
	BarDim(false)
end

-- The player's own targeting now, on the prompts' plate (UI.InteractPrompt.DressPlate), one line each,
-- as the New to a Controller? plate reads it (Core/FirstSteps.lua's TargetLine: the real binds).
local PLATE_LINE, PLATE_PAD = 30, 34
local targets
local function TargetsShow()
	if not targets then
		targets = CreateFrame("Frame", nil, ns.Layer)
		UI.Name(targets, "setup.pages.targets")
		targets:SetFrameStrata("DIALOG")
		targets:EnableMouse(false)
		targets.lines = {}
	end
	local line = ns.FirstSteps and ns.FirstSteps.TargetLine and ns.FirstSteps.TargetLine() or ""
	local parts = {}
	for each in (line .. "   "):gmatch("(.-)   ") do
		if each ~= "" then
			table.insert(parts, each)
		end
	end
	local height = 2 * 12 + math.max(1, #parts) * PLATE_LINE
	if not targets.dressed then
		targets.dressed = true
		UI.InteractPrompt.DressPlate(targets, height)
	end
	targets:SetHeight(height)
	local widest = 0
	for index, text in ipairs(parts) do
		local each = targets.lines[index]
		if not each then
			each = UI.Text(targets, "GameFontHighlight", C.text)
			each.keySize = 22
			each:SetWordWrap(false)
			targets.lines[index] = each
		end
		each:ClearAllPoints()
		each:SetPoint("LEFT", targets, "TOPLEFT", PLATE_PAD, -(12 + (index - 0.5) * PLATE_LINE))
		each:SetText(text)
		each:Show()
		widest = math.max(widest, each:GetStringWidth() or 0)
	end
	for index = #parts + 1, #targets.lines do
		targets.lines[index]:Hide()
	end
	targets:SetWidth(math.floor(widest + 2 * PLATE_PAD))
	targets:ClearAllPoints()
	-- (Under the guide, above the bar; where the screen is too short for that, beside the guide.)
	local own = frame:GetScale() or 1
	local screen = UIParent:GetHeight() or 768
	local under = screen - math.floor(screen * TOP_AT) - (frame:GetHeight() or 0) * own - SHOW_GAP - height
	local bar = UI.Bar and UI.Bar.Box and UI.Bar.Box()
	local barTop = bar and bar:IsShown() and bar:GetTop()
	barTop = barTop and barTop * bar:GetEffectiveScale() / UIParent:GetEffectiveScale()
	if barTop and under < barTop + SHOW_GAP / 2 then
		targets:SetPoint("TOPLEFT", frame, "TOPRIGHT", SHOW_GAP, -(UI.FRAME.top + HEAD_H + 18) * own)
	else
		targets:SetPoint("TOP", frame, "BOTTOM", 0, -SHOW_GAP)
	end
	targets:Show()
	return #parts > 0
end
local function TargetsStop()
	if targets then
		targets:Hide()
	end
end

-- A ring of spells held open where rings open, as Live Preview shows one (UI.RingDemo: drawn on a plain
-- frame, the stick picks, nothing is cast): the class's ready-made one, else one made from the player's
-- known spells for the picture only (UI.RingDemoSource "spells"), else the Main Menu ring.
local ringWhich
function Pages.RingKind()
	if ringWhich == "mainmenu" then
		return "mainmenu"
	end
	local _, kind = UI.RingDemoSource("spells")
	return kind
end
local function RingShow()
	ringWhich = UI.RingDemoSource and UI.RingDemoSource("spells") and "spells" or "mainmenu"
	local ring = UI.RingDemo and UI.RingDemo(true, true, ringWhich)
	if not ring then
		return false
	end
	-- (Beside the guide, clear of it: right of it, at its middle's height; on a screen with no room
	-- there, under it.)
	local _, scale = ns.RingPlace(UI.RingDemoSource(ringWhich))
	local width, height = UIParent:GetWidth() or 0, UIParent:GetHeight() or 0
	local half = (ring:GetWidth() or 0) * scale / 2
	local own = frame:GetScale() or 1
	local guideHalf = WIDTH * own / 2
	local guideTop = math.floor(height * TOP_AT)
	local guideMid = height / 2 - guideTop - (frame:GetHeight() or 0) * own / 2
	local x, y = guideHalf + SHOW_GAP + half, guideMid
	if x + half > width / 2 - MARGIN then
		x, y = 0, height / 2 - guideTop - (frame:GetHeight() or 0) * own - SHOW_GAP - half
	end
	ring:ClearAllPoints()
	ring:SetPoint("CENTER", UIParent, "CENTER", x / scale, y / scale)
	return true
end
local function RingStop()
	if ringWhich and UI.RingDemo then
		UI.RingDemo(false, nil, ringWhich)
	end
	ringWhich = nil
end

-- Hide Chat, live and slow (promise 4): Core/ChatHide's engine hides and shows the game's chat with its
-- own guards; the loop only says which next, and waits for the engine to get there.
local chat -- { hide = the next way, hold = seconds held so far, waiting = the engine is on its way }
local function ChatShow()
	local engine = ns.ChatHide
	if not (engine and engine.Running and engine.Running() and not engine.StandsDown()) then
		return false
	end
	if not engine.DemoStart(Pages.CHAT_FADE) then
		return false
	end
	chat = { hide = not engine.Hidden(), hold = Pages.CHAT_HOLD }
	ns.Log("ui", "setup pages: chat loop on")
	return true
end
local function ChatTick(elapsed)
	local engine = ns.ChatHide
	if not engine.DemoRunning() then
		chat = nil
		return
	end
	if chat.waiting then
		-- (What comes while chat is hidden, the author 16 Dec: Hide Chat's own samples, a whisper's toast
		-- and the Activity Feed's rows, asked for once chat is really hidden, so a guard that holds the
		-- hide leaves none waiting; they go as chat comes back.)
		if chat.waiting.hide and not chat.waiting.samples and engine.Hidden() then
			chat.waiting.samples = true
			if engine.Toast and engine.Toast.Test then engine.Toast.Test() end
			if engine.Feed and engine.Feed.Test then engine.Feed.Test() end
		end
		-- (On its way: done when the engine says so and its fade is over. A guard that holds keeps it here.)
		if engine.Hidden() == chat.waiting.hide and not engine.Fading() then
			chat.hide, chat.hold, chat.waiting = not chat.waiting.hide, 0, nil
		end
		return
	end
	chat.hold = chat.hold + elapsed
	if chat.hold >= Pages.CHAT_HOLD then
		chat.waiting = { hide = chat.hide }
		engine.DemoSet(chat.hide)
	end
end
local function ChatStop()
	if chat and ns.ChatHide then
		ns.ChatHide.DemoStop()
		ns.Log("ui", "setup pages: chat loop off, chat put back")
	end
	chat = nil
end
function Pages.ChatLoop()
	return chat
end

-- Edit Mode's own boxes and names over the real screen, read only (UI.EditMode.Look: its own Box and Paint).
local function EditShow()
	return UI.EditMode and UI.EditMode.Look and UI.EditMode.Look(true) or false
end
local function EditStop()
	if UI.EditMode and UI.EditMode.Look then
		UI.EditMode.Look(false)
	end
end

local SHOWS = {
	edit = { EditShow, EditStop },
	face = { FaceShow, FaceStop },
	targets = { TargetsShow, TargetsStop },
	ring = { RingShow, RingStop },
	chat = { ChatShow, ChatStop },
}
local function StopShowing()
	if shown then
		SHOWS[shown][2]()
		shown = nil
	end
end

---------------------------------------------------------------------------

-- Centred, upper middle (its top TOP_AT of the screen down), never in a corner (the author, 16 Dec, on a
-- 3440 x 1440 screen: the box in the corner was far from everything). Bigger on a big screen: the body text
-- at least BODY_SHARE of the screen's height (about 20 px at 1440 tall); 1280 x 800 as drawn.
local function Place(height)
	local grow = math.max(1, (UIParent:GetHeight() or 768) * BODY_SHARE / BODY)
	local scale = UI.Fit(frame, "setup.pages", WIDTH, height, { size = grow })
	if not frame.fitWatched then
		frame.fitWatched = true
		UI.FitWatch(frame, function()
			if at then
				-- (What a page shows was placed for the old screen: shown again for the new one. The chat
				-- loop is left running, it has no place on the screen.)
				if shown and shown ~= "chat" then
					StopShowing()
				end
				Pages.Show(at)
			end
		end)
	end
	frame:SetSize(WIDTH, height)
	frame:ClearAllPoints()
	frame:SetPoint("TOP", UIParent, "TOP", 0, -math.floor((UIParent:GetHeight() or 768) * TOP_AT) / scale)
end

-- Page n (1 to COUNT): drawn, and what it is about shown beside it.
function Pages.Show(n)
	if not frame then
		Make()
	end
	local page = Pages.LIST[n]
	if not page then
		return
	end
	if at ~= n then
		StopShowing()
	end
	at = n
	-- (Dots: this page bright, pages seen dim gold, the rest empty.)
	Pages.seen = Pages.seen or {}
	Pages.seen[n] = true
	for index, dot in ipairs(frame.dots) do
		local seen = Pages.seen[index]
		dot:SetAtlas((index == n or seen) and "gamepad-radialgamemenu-cursorbg-neutral" or "gamepad-radialgamemenu-cursorbg-inactive")
		dot:SetAlpha((index == n or not seen) and 1 or Pages.SEEN_ALPHA)
	end
	frame.count:SetText(("%d of %d"):format(n, Pages.COUNT))
	frame.title:SetText(page.title)
	frame.line:SetText(page.line)
	frame.game:SetText(page.game and (Pages.GAME .. page.game) or "")
	frame.game:SetShown(page.game ~= nil)
	frame.foot.text:SetText(("|cff%02x%02x%02xFind it:|r %s"):format(math.floor(C.muted[1] * 255 + 0.5),
		math.floor(C.muted[2] * 255 + 0.5), math.floor(C.muted[3] * 255 + 0.5), page.later))
	UI.PieceHints(frame.hints, frame.hintTexts, n == Pages.COUNT and Pages.LAST_HINTS or Pages.HINTS)

	local top = UI.FRAME.top + HEAD_H + 18
	local body = math.ceil(frame.title:GetStringHeight() or 24) + 14 + math.ceil(frame.line:GetStringHeight() or 20)
	if page.game then
		body = body + 14 + math.ceil(frame.game:GetStringHeight() or 20)
	end
	local foot = 12 + math.ceil(frame.foot.text:GetStringHeight() or 20) + 12
	frame.foot:ClearAllPoints()
	frame.foot:SetPoint("TOPLEFT", UI.FRAME.side, -(top + body + 20))
	frame.foot:SetPoint("TOPRIGHT", -UI.FRAME.side, -(top + body + 20))
	frame.foot:SetHeight(foot)
	local height = top + body + 20 + foot + (frame.hints:GetHeight() or S.hints) + UI.FRAME.bottom
	Place(height)
	frame.dim:Show()
	frame:Show()
	if page.show and shown ~= page.show then
		if SHOWS[page.show][1]() then
			shown = page.show
		end
	end
	ns.Log("ui", "setup pages: %d of %d, %s%s", n, Pages.COUNT, page.key, shown and (" (shown: " .. shown .. ")") or "")
end

function Pages.Hide()
	StopShowing()
	at, Pages.seen = nil, nil
	if frame then
		frame:Hide()
		frame.dim:Hide()
	end
end

function Pages.Showing()
	return frame ~= nil and frame:IsShown()
end
function Pages.At()
	return at
end
function Pages.Frame()
	return frame
end
-- What the page shows beside it now ("face", "targets", "ring", "chat"), or nil (words only).
function Pages.Shown()
	return shown
end
function Pages.ShownFrame()
	if shown == "face" then return face end
	if shown == "targets" then return targets end
	if shown == "ring" then return UI.RingDemoFrame and UI.RingDemoFrame(ringWhich) end
	if shown == "edit" then return UI.EditMode.LookFrame() end
	return nil
end

local dimFor = 0
function Pages.Tick(elapsed)
	if chat then
		ChatTick(elapsed or 0)
	end
	if shown == "face" then
		dimFor = dimFor + (elapsed or 0)
		if dimFor >= 0.1 then
			dimFor = 0
			BarDim(true)
		end
	end
end

-- {bottom} Next (Done on the last), {right} Back (the first page: back to the question), {menu} Skip.
function Pages.Pad(spot)
	ns.Log("input", "setup pages %s", tostring(spot))
	if not at then
		return
	end
	if spot == "bottom" then
		if at >= Pages.COUNT then
			UI.Setup.Finish()
		else
			Pages.Show(at + 1)
		end
	elseif spot == "right" then
		if at <= 1 then
			UI.Setup.Back()
		else
			Pages.Show(at - 1)
		end
	elseif spot == "menu" then
		UI.Setup.Finish()
	end
end

-- (Off: the page goes, and all it showed is put back. The Setup screen closes too, Core/Lifecycle.lua.)
function part.Disable()
	Pages.Hide()
end
