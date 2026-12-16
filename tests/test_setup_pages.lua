-- First launch, then what FamiliarPad adds (UI/SetupPages.lua; board SetupShowMe; brief
-- BUILD-BRIEF-showme.md in the project files; the author, 15 Dec 2:25 PM CT).
--  1. Yes on the first-launch window opens page 1; {bottom} Next and {right} Back walk 1 to 6; Back on
--     page 1 is the question again; Done on page 6 and {menu} Skip close.
--  2. Read only: no setting, bind, ring or saved value changes from opening to closing (but setupSeen,
--     welcomed and the device as before).
--  3. Each page's words; what it shows beside it from the build (the bar's face buttons lit, the
--     player's targeting on the plate, a ring open, chat live); Quick Bind and Edit Mode words only.
--  4. Hide Chat's page: chat fades out over 1.5 s, hidden 2 s, fades in over 1.5 s, shown 2 s, again;
--     a guard (a chat edit box with focus) holds the loop; chat is back as it was after each way of
--     leaving: Next, Back, Skip, a fight, Gamepad mode off. Hide Chat standing down: words only.
--  5. The layout check at every size, the longest words; no button named in words.

local made = {}
local function Global(name, frame)
	_G[name] = frame
	table.insert(made, name)
	return frame
end

function BeforeLoad()
	MOCK.geometry = true
	-- (A paladin with two Blessings: the class's ready-made ring of spells.)
	MOCK.class = "PALADIN"
	MOCK.spells[19740] = { "Blessing of Might", 135906 }
	MOCK.spells[19742] = { "Blessing of Wisdom", 135970 }
	MOCK.spellbook = { { "Holy", 135920, { 19740, 19742 } } }
	CHAT_FRAMES = { "ChatFrame1" }
	NUM_CHAT_WINDOWS = 1
	Global("ChatFrame1", CreateFrame("Frame", nil, UIParent))
	Global("ChatFrame1Tab", CreateFrame("Frame", nil, UIParent))
	Global("ChatFrame1EditBox", CreateFrame("EditBox", nil, UIParent)):Hide()
end

local function Serial(value, seen)
	if type(value) ~= "table" then
		return tostring(value)
	end
	seen = seen or {}
	if seen[value] then
		return "<seen>"
	end
	seen[value] = true
	local keys = {}
	for key in pairs(value) do table.insert(keys, tostring(key)) end
	table.sort(keys)
	local parts = {}
	for _, key in ipairs(keys) do
		local item = value[key]
		if item == nil then item = value[tonumber(key)] end
		table.insert(parts, key .. "=" .. Serial(item, seen))
	end
	return "{" .. table.concat(parts, ",") .. "}"
end

function Run(ns)
	local UI = ns.UI
	local Setup, Pages = UI.Setup, UI.SetupPages
	local CH = ns.ChatHide
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", true, false)
	check(CH.Running(), "(Hide Chat is running)")

	local function Settings()
		local copy = {}
		for key, value in pairs(ns.db) do
			-- (held: the ledger's own record of the game settings it holds, written again as Gamepad mode
			-- goes off and on in this test; the values are checked by the ledger's tests.)
			if key ~= "debug" and key ~= "setupSeen" and key ~= "welcomed" and key ~= "seenVersion" and key ~= "hints" and key ~= "held" then
				copy[key] = value
			end
		end
		return Serial(copy) .. Serial(ns.char) .. Serial(ns.Binds())
	end
	-- Time going by: the engine's own loop and the page's.
	local function Tick(seconds, step)
		step = step or 0.05
		local left = seconds
		while left > 1e-9 do
			local each = math.min(step, left)
			MOCK.now = MOCK.now + each
			MOCK.Flush()
			if CH.driver.scripts.OnUpdate then
				CH.driver.scripts.OnUpdate(CH.driver, each)
			end
			local frame = Pages.Frame()
			if frame and frame:IsShown() then
				frame.scripts.OnUpdate(frame, each)
			end
			left = left - each
		end
	end
	local function ChatState()
		return ("%s %s %.2f"):format(tostring(ChatFrame1:IsShown()), tostring(ChatFrame1Tab:IsShown()), ChatFrame1:GetAlpha())
	end

	local before, chatBefore = Settings(), ChatState()

	-- 1. Yes: page 1.
	Setup.Open()
	local window = Setup.Frame()
	MOCK.Pad("PAD1")
	check(not window:IsShown(), "Yes: the question goes")
	local frame = Pages.Frame()
	check(frame and frame:IsShown() and Pages.At() == 1, "page 1 shows")
	check(ns.ScreenOpen(), "the Setup screen is still open (it holds the pad)")
	equal(frame.heading:GetText(), "FamiliarPad", "titled FamiliarPad")
	equal(frame.head:GetText(), "What FamiliarPad Adds", "head: What FamiliarPad Adds")
	equal(frame.count:GetText(), "1 of 6", "1 of 6")
	equal(#frame.dots, 6, "six dots")
	equal(frame.dots[1].atlas, "gamepad-radialgamemenu-cursorbg-neutral", "the page's dot lit, the game's own page dot")
	equal(frame.dots[2].atlas, "gamepad-radialgamemenu-cursorbg-inactive", "the others not")
	equal(frame.title:GetText(), "Change Any Button", "page 1: Change Any Button")
	contains(frame.game:GetText(), "Without FamiliarPad: these four are fixed", "with what the game's mode does")
	contains(frame.foot.text:GetText(), "Find it:", "and Find it")
	contains(frame.foot.text:GetText(), "FamiliarPad › Keybindings", "where")
	-- What it shows: the real bar's four face buttons, each in the game's focus glow.
	if UI.Bar.Box() and UI.Bar.Box():IsShown() then
		equal(Pages.Shown(), "face", "the bar's face buttons lit")
		local face = Pages.ShownFrame()
		local lit = 0
		for _, glow in pairs(face.glows) do
			if glow:IsShown() then
				lit = lit + 1
				check(glow.atlas == "gamepad-actionbar-fx-circglw" or glow.atlas == "gamepad-actionbar-fx-squareglw", "the game's focus glow")
			end
		end
		equal(lit, 4, "all four")
		local others = Pages.BarOthers()
		check(#others > 4, "(the rest of the bar)")
		local dimmed = true
		for _, piece in ipairs(others) do
			dimmed = dimmed and math.abs(piece:GetAlpha() - Pages.BAR_DIM) < 0.01
		end
		check(dimmed, "the rest of the bar dimmed")
		for _, spot in ipairs({ "bottom", "right", "left", "top" }) do
			equal(UI.Bar.SlotOf("", spot):GetAlpha(), 1, "the face button " .. spot .. " not dimmed")
		end
	else
		check(false, "(the bar should show in the scene)")
	end

	-- Back on page 1: the question again; Yes: page 1 again.
	MOCK.Pad("PAD2")
	check(window:IsShown() and not Pages.Showing(), "Back on page 1: the question again")
	check(not (Pages.ShownFrame() and Pages.ShownFrame():IsShown()), "the glow gone with it")
	local back = true
	for _, piece in ipairs(Pages.BarOthers()) do
		back = back and piece:GetAlpha() == 1
	end
	check(back, "and the bar as it was")
	MOCK.Pad("PAD1")
	equal(Pages.At(), 1, "Yes: page 1")

	-- Next through them.
	local titles, shows = {}, {}
	for n = 1, 6 do
		titles[n], shows[n] = frame.title:GetText(), Pages.Shown() or "words"
		equal(frame.count:GetText(), n .. " of 6", "page " .. n)
		if n == 3 then
			local plate = Pages.ShownFrame()
			check(plate and plate:IsShown(), "page 3: the targeting plate")
			local words = {}
			for _, line in ipairs(plate.lines) do
				if line:IsShown() then table.insert(words, line:GetText()) end
			end
			contains(table.concat(words, " "), "Nearest Enemy", "with the player's own targeting")
		elseif n == 5 then
			local look = Pages.ShownFrame()
			check(look and look:IsShown(), "page 5: Edit Mode's boxes over the screen")
			check(not UI.EditMode.IsOpen(), "only drawn: Edit Mode isn't open")
			check(not look:IsMouseEnabled() and not look.gamePadButton, "it takes no button")
			local named = 0
			for _, box in ipairs(look.boxList) do
				if box:IsShown() and box.name:GetText() then named = named + 1 end
			end
			equal(named, #UI.EditMode.LookPieces(), "a box and a name for each piece")
			check(named > 3, "(several pieces)")
		elseif n == 4 then
			local ring = Pages.ShownFrame()
			check(ring and ring:IsShown(), "page 4: a ring open")
			local kind = Pages.RingKind()
			equal(kind, "class", "a ring of spells: the class's own (Blessings)")
			equal(UI.RingDemoSource("spells").id, "blessings", "(Blessings)")
			-- No ring of spells: one made from the known spells, for the picture only; none known: the Main Menu.
			local rings = ns.rings
			ns.rings = { mainmenu = rings.mainmenu }
			local made, how = UI.RingDemoSource("spells")
			equal(how, "made", "no class ring: one made from the known spells")
			equal(made and #made.slices, 2, "of the spells known")
			check(made and ns.rings[made.id] == nil and not (ns.db.accountRings or {})[made.id], "never saved")
			local known = ns.KnownSpells
			ns.KnownSpells = function() return {} end
			equal(UI.RingDemoSource("spells"), nil, "none known: nothing (the page shows the Main Menu ring)")
			ns.KnownSpells = known
			ns.rings = rings
		end
		if n < 6 then
			MOCK.Pad("PAD1")
		end
	end
	equal(table.concat(titles, ", "), "Change Any Button, Quick Bind, Rebind Targeting, Rings, Edit Mode for the Pad, Hide Chat", "the six, in order")
	equal(shows[2], "words", "Quick Bind: words only")
	equal(shows[5], "edit", "Edit Mode: its boxes, live")
	equal(shows[6], "chat", "Hide Chat: live")
	local hints = {}
	for _, text in ipairs(frame.hintTexts) do
		if text:IsShown() then table.insert(hints, text:GetText()) end
	end
	contains(table.concat(hints, " "), "Done", "the last page: Done")
	-- Back steps back, and the page before stops what it showed.
	-- Dots: this page bright, pages seen dim gold, none ahead.
	equal(frame.dots[6].atlas, "gamepad-radialgamemenu-cursorbg-neutral", "page 6's dot lit")
	equal(frame.dots[6]:GetAlpha(), 1, "bright")
	equal(frame.dots[2].atlas, "gamepad-radialgamemenu-cursorbg-neutral", "a page seen: filled")
	equal(frame.dots[2]:GetAlpha(), Pages.SEEN_ALPHA, "dim")
	MOCK.Pad("PAD2")
	equal(Pages.At(), 5, "Back: page 5")
	equal(frame.dots[6]:GetAlpha(), Pages.SEEN_ALPHA, "page 6 now seen: dim")
	equal(ChatState(), chatBefore, "Back from Hide Chat: chat as it was")
	check(not CH.DemoRunning(), "the loop is over")
	MOCK.Pad("PAD1")

	-- 4. The loop: out over 1.5 s, hidden 2 s, in over 1.5 s, shown 2 s.
	equal(Pages.At(), 6, "(Hide Chat)")
	Tick(0.05)
	check(CH.Fading(), "chat starts fading out at once")
	Tick(0.7)
	local alpha = ChatFrame1:GetAlpha()
	check(ChatFrame1:IsShown() and alpha > 0.1 and alpha < 0.9, "halfway through, half faded (" .. alpha .. ")")
	Tick(0.85)
	check(not ChatFrame1:IsShown() and CH.Hidden(), "1.5 s: hidden")
	check(#CH.Toast.model.rows > 0, "hidden: Hide Chat's sample whisper toast shows")
	check(#CH.Feed.model.rows > 0, "and the Activity Feed's sample rows")
	Tick(1.9)
	check(not ChatFrame1:IsShown() and not CH.Fading(), "2 s on: still hidden")
	Tick(0.2)
	check(CH.Fading() and ChatFrame1:IsShown(), "then fading in")
	Tick(1.5)
	check(ChatFrame1:IsShown() and not CH.Fading() and ChatFrame1:GetAlpha() > 0.99, "1.5 s: shown")
	Tick(1)
	local live = 0
	for _, row in ipairs(CH.Toast.model.rows) do
		if not row.dismissing and not row.dismiss then live = live + 1 end
	end
	check(live == 0 or #CH.Toast.model.rows == 0, "shown again: the toast goes")
	Tick(0.9)
	check(not CH.Fading() and ChatFrame1:IsShown(), "2 s on: still shown")
	Tick(0.2)
	check(CH.Fading(), "and again")
	-- A guard holds it: a chat edit box with focus while it would hide.
	Tick(3.6)
	check(not CH.Hidden(), "(back to shown)")
	ChatFrame1EditBox:Show()
	ChatFrame1EditBox:SetFocus()
	Tick(3)
	check(ChatFrame1:IsShown(), "typing: chat stays, the loop waits")
	ChatFrame1EditBox:ClearFocus()
	ChatFrame1EditBox:Hide()
	equal(ns.char.chatHide.hidden, false, "the player's own Hide Chat choice is never written")
	-- The samples are asked for only once chat is really hidden: none left waiting to show in play.
	check(not CH.Toast.pending and not CH.Feed.pending, "a held hide leaves no sample waiting")
	-- Skip in the middle of a fade: chat back as it was.
	Tick(8)
	Tick(0.5)
	MOCK.Pad("PADFORWARD")
	check(not ns.ScreenOpen() and not Pages.Showing(), "{menu} Skip closes it")
	Tick(1)
	equal(ChatState(), chatBefore, "Skip: chat back as it was")
	equal(Settings(), before, "nothing changed: no setting, bind, ring or saved value")

	-- Something other than the guide changes the choice while it runs (a group left, a Toggle Chat
	-- press): that change stands at the end, the old choice is not put back over it.
	Setup.Open()
	MOCK.Pad("PAD1")
	for _ = 1, 5 do MOCK.Pad("PAD1") end
	Tick(0.1)
	CH.Toast.pending, CH.Feed.pending = GetTime() + 60, GetTime() + 60
	CH.DemoSet(true)
	local model = CH.model
	model.override = nil -- (as State:Group does when the group is left)
	MOCK.Pad("PADFORWARD")
	Tick(1)
	equal(model.override, nil, "a change made while the guide ran stands at its end")
	check(not CH.Toast.pending and not CH.Feed.pending, "and no sample is left waiting after it")
	equal(ChatState(), chatBefore, "(chat as it was)")

	-- Done on page 6.
	Setup.Open()
	MOCK.Pad("PAD1")
	for _ = 1, 5 do MOCK.Pad("PAD1") end
	Tick(2)
	MOCK.Pad("PAD1")
	check(not ns.ScreenOpen(), "Done closes it")
	Tick(1)
	equal(ChatState(), chatBefore, "Done: chat back as it was")

	-- Page 5's boxes go on leaving it, at a fight and with Gamepad mode off.
	Setup.Open()
	MOCK.Pad("PAD1")
	for _ = 1, 4 do MOCK.Pad("PAD1") end
	check(UI.EditMode.LookFrame(), "(page 5: the boxes)")
	MOCK.Pad("PAD2")
	check(not UI.EditMode.LookFrame(), "Back: the boxes go")
	MOCK.Pad("PAD1")
	MOCK.EnterCombat()
	check(not UI.EditMode.LookFrame(), "a fight: the boxes go")
	MOCK.LeaveCombat()
	Setup.Open()
	MOCK.Pad("PAD1")
	for _ = 1, 4 do MOCK.Pad("PAD1") end
	MOCK.GamepadMode(false)
	check(not UI.EditMode.LookFrame(), "Gamepad mode off: the boxes go")
	MOCK.GamepadMode(true)
	Tick(2)

	-- A fight: closed, chat back.
	Setup.Open()
	MOCK.Pad("PAD1")
	for _ = 1, 5 do MOCK.Pad("PAD1") end
	Tick(2)
	MOCK.EnterCombat()
	check(not ns.ScreenOpen() and not Pages.Showing(), "a fight closes it")
	MOCK.LeaveCombat()
	Tick(1)
	equal(ChatState(), chatBefore, "a fight: chat back as it was")

	-- Gamepad mode off: closed, chat back.
	Setup.Open()
	MOCK.Pad("PAD1")
	for _ = 1, 5 do MOCK.Pad("PAD1") end
	Tick(2)
	MOCK.GamepadMode(false)
	check(not Pages.Showing(), "Gamepad mode off closes it")
	Tick(2)
	check(ChatFrame1:IsShown(), "Gamepad mode off: chat shows")
	check(not CH.DemoRunning(), "the loop is over")
	MOCK.GamepadMode(true)
	Tick(2)
	equal(ChatState(), chatBefore, "on again: chat as it was")

	-- Chat the player had hidden: the loop starts by showing it, and leaves it hidden.
	CH.SetHidden(true)
	Tick(1)
	check(CH.Hidden(), "(the player's own hide)")
	Setup.Open()
	MOCK.Pad("PAD1")
	for _ = 1, 5 do MOCK.Pad("PAD1") end
	Tick(1)
	check(ChatFrame1:IsShown(), "hidden by the player: the loop shows it first")
	MOCK.Pad("PAD2")
	Tick(1)
	check(CH.Hidden() and not ChatFrame1:IsShown(), "and puts it back hidden")
	equal(ns.char.chatHide.hidden, true, "the player's choice as it was")
	Setup.Finish()
	CH.SetHidden(false)
	Tick(1)

	-- Hide Chat standing down: page 6 is words only.
	local stands = CH.StandsDown
	CH.StandsDown = function() return true end
	Setup.Open()
	MOCK.Pad("PAD1")
	for _ = 1, 5 do MOCK.Pad("PAD1") end
	equal(Pages.Shown(), nil, "Hide Chat standing down: words only")
	Tick(3)
	equal(ChatState(), chatBefore, "chat untouched")
	Setup.Finish()
	CH.StandsDown = stands

	-- 5. The layout, each page, every size.
	local sizes = {}
	-- The screen changes while a page shows something: it is shown again for the new screen.
	MOCK.uiParentSize = { 1229, 768 }
	Setup.Open()
	MOCK.Pad("PAD1")
	for _ = 1, 3 do MOCK.Pad("PAD1") end
	equal(Pages.Shown(), "ring", "(page 4, a ring)")
	local shownAgain = 0
	local was = UI.RingDemo
	UI.RingDemo = function(...) shownAgain = shownAgain + 1; return was(...) end
	MOCK.uiParentSize = { 3440, 1440 }
	UI.FitAgain()
	UI.RingDemo = was
	check(shownAgain > 0 and Pages.Shown() == "ring", "a new screen size: the ring is placed again")
	Setup.Finish()
	Tick(1)
	for _, size in ipairs(MOCK.SCREENS) do table.insert(sizes, size) end
	table.insert(sizes, { 1229, 768, "1920x1200 at UI scale 1 (Legion Go S)" })
	for _, size in ipairs(sizes) do
		MOCK.uiParentSize = { size[1], size[2] }
		Setup.Open()
		MOCK.Pad("PAD1")
		for n = 1, 6 do
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
				check(false, ("page %d at %dx%d: %s"):format(n, size[1], size[2], problem.text))
			end
			local beside = Pages.ShownFrame()
			local list = { frame }
			if beside and beside:IsShown() and beside ~= Pages.ShownFrame() then table.insert(list, beside) end
			if Pages.Shown() == "targets" then table.insert(list, beside) end
			for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen(list))) do
				check(false, ("page %d at %dx%d on screen: %s"):format(n, size[1], size[2], problem.text))
			end
			if Pages.Shown() == "ring" then
				local ring = UI.RingDemoFrame("spells")
				local display = ring and ring.display or ring
				local box = display or ring
				local left = box:GetLeft() * box:GetEffectiveScale()
				local right = frame:GetRight() * frame:GetEffectiveScale()
				local bottom = frame:GetBottom() * frame:GetEffectiveScale()
				local top = box:GetTop() * box:GetEffectiveScale()
				check(left >= right or top <= bottom, ("page 4 at %dx%d: the ring clear of the guide (%d / %d)"):format(size[1], size[2], left, right))
			end
			local fs = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
			local middle = (frame:GetLeft() + frame:GetRight()) / 2 * fs
			check(math.abs(middle - size[1] / 2) < 2, ("page %d at %dx%d: centred"):format(n, size[1], size[2]))
			check(math.abs((size[2] - frame:GetTop() * fs) - math.floor(size[2] * 0.12)) < 2, ("page %d at %dx%d: its top 12%% down"):format(n, size[1], size[2]))
			if n == 1 then
				local _, body = frame.line:GetFont()
				check(body * frame:GetEffectiveScale() / UIParent:GetEffectiveScale() >= math.min(16, size[2] * 0.014) - 0.5, ("at %dx%d: body text big enough (%.1f)"):format(size[1], size[2], body * fs))
			end
			if Pages.Shown() == "targets" then
				local ps = beside:GetEffectiveScale() / UIParent:GetEffectiveScale()
				check(beside:GetTop() * ps <= frame:GetBottom() * fs or beside:GetLeft() * ps >= frame:GetRight() * fs, ("page 3 at %dx%d: the plate under the guide or beside it"):format(size[1], size[2]))
				local bar = UI.Bar.Box()
				local bs = bar:GetEffectiveScale() / UIParent:GetEffectiveScale()
				check(beside:GetBottom() * ps >= bar:GetTop() * bs, ("page 3 at %dx%d: and above the bar"):format(size[1], size[2]))
			end
			if n < 6 then MOCK.Pad("PAD1") end
		end
		Setup.Finish()
		Tick(1)
	end
	equal(ChatState(), chatBefore, "chat as it was at the end")
	equal(Settings(), before, "and nothing else changed")

	for _, name in ipairs(made) do _G[name] = nil end
	CHAT_FRAMES, NUM_CHAT_WINDOWS = nil, nil
end
