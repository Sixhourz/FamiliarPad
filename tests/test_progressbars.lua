-- Progress Bars (UI/ProgressBars.lua; spec doc "Progress Bars", promises 1 to 10): FamiliarPad's own
-- experience, reputation and pet experience bars in the game's Forever bar art, short labelled words,
-- full numbers with the pointer up, a gain and a level shown, nothing in a fight, the game's two bars
-- held see-through by Immersion's fades (never hidden, back as they were), Immersion's rows fade
-- FamiliarPad's bars, the watched faction never changed, the Rings style, the settings, the Edit
-- Mode piece and the layout at three screen sizes with the longest faction name.

local made = {}
local function Global(name, frame)
	_G[name] = frame
	table.insert(made, name)
	return frame
end

local ART = { "background", "frame", "fill-experience", "fill-rested", "fill-prediction", "frame-pip",
	"fill-reputation-faction-red", "fill-reputation-faction-orange", "fill-reputation-faction-yellow",
	"fill-reputation-faction-green", "fill-reputation-faction-blue" }

function BeforeLoad()
	MOCK.geometry = true
	for index, name in ipairs(ART) do
		MOCK.atlasInfo["ui-hud-experiencebar-" .. name .. "-camelot"] = { file = 7734493, width = 1020, height = 13,
			leftTexCoord = 0, rightTexCoord = 0.5, topTexCoord = index * 0.05, bottomTexCoord = index * 0.05 + 0.04 }
	end
	local main = Global("MainStatusTrackingBarContainer", CreateFrame("Frame", "MainStatusTrackingBarContainer", UIParent))
	main:SetSize(596, 14)
	main:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 4)
	local second = Global("SecondaryStatusTrackingBarContainer", CreateFrame("Frame", "SecondaryStatusTrackingBarContainer", UIParent))
	second:SetSize(596, 14)
	second:SetPoint("BOTTOM", main, "TOP", 0, 3)
	second:SetAlpha(0.9)
	Global("SmartNavigation", CreateFrame("Frame", "SmartNavigation", UIParent)):Hide()
	Global("CharacterFrame", CreateFrame("Frame", "CharacterFrame", UIParent)):Hide()
	MOCK.level = 23
	MOCK.xp = { now = 6210, max = 10000, rested = 1500 }
	MOCK.watched = 576 -- (Timbermaw Hold, Neutral 1,200 / 3,000)
end

-- What a frame shows as: the value of one of FamiliarPad's fades playing on it, else its own alpha.
local function Seen(driver, frame)
	for _, group in ipairs(driver.animationGroups or {}) do
		local step = group.steps[1]
		if group.playing and step and step.target == frame then
			return step.toAlpha
		end
	end
	return frame:GetAlpha() or 1
end

local function Plain(text)
	return (tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

function Run(ns)
	local UI, PB, Im = ns.UI, ns.UI.ProgressBars, ns.Immersion
	local driver = Im.driver
	local function tick(seconds)
		local step = 0.05
		local root = PB.Frame()
		for _ = 1, math.ceil(seconds / step) do
			MOCK.now = MOCK.now + step
			driver.scripts.OnUpdate(driver, step)
			if root.scripts.OnUpdate then root.scripts.OnUpdate(root, step) end
		end
	end
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", true, false)
	MOCK.Flush()
	tick(0.5)
	local root = PB.Frame()
	local rows = root.rows

	-- The settings at first (the author, 12 Dec): FamiliarPad's bars, Bars, short words.
	equal(PB.Set("show"), "padline", "Show: FamiliarPad Bars at first")
	equal(PB.Set("style"), "bars", "Style: Bars at first (Rings Off)")
	equal(PB.Set("words"), "short", "Words: Short, always shown")
	equal(PB.Set("height"), 12, "Height: Normal (12)")
	equal(PB.Set("width"), 596, "596 wide, the game's gamepad bar width")

	-- Background (the author, 12 Dec 1:36 PM CT): Dark, as the board; Light half as dark; None, no plate.
	-- None at first (the author's first Legion Go S run, 14 Dec: "default background to none").
	equal(PB.Set("background"), "none", "Background: None at first")
	check(root.plate:GetAlpha() == 0, "None at first: no plate")
	ns.db.progress.background = "dark"
	PB.Apply()
	local function Strength() return root.plate:GetAlpha() * 0.67, root.shadow:GetAlpha() * 0.35, root.edge.lines[1]:GetAlpha() * 0.9 end
	local plate, shadow, edgeAlpha = Strength()
	check(math.abs(plate - 0.67) < 0.01 and math.abs(shadow - 0.35) < 0.01 and math.abs(edgeAlpha - 0.9) < 0.01, "Dark: the board's plate")
	ns.db.progress.background = "light"
	PB.Apply()
	plate = Strength()
	check(math.abs(plate - 0.33) < 0.01, "Light: half as dark")
	ns.db.progress.background = "none"
	PB.Apply()
	plate, shadow, edgeAlpha = Strength()
	check(plate == 0 and shadow == 0 and edgeAlpha == 0, "None: no plate, no shadow, no edge")
	check(rows.xp.bar:IsShown(), "and the bars still show")
	ns.db.progress.background = nil
	PB.Apply()

	-- Promise 1 and 2: short labelled words on screen.
	check(root:IsShown(), "FamiliarPad's bars show")
	check(rows.xp:IsShown() and rows.rep:IsShown() and not rows.pet:IsShown(), "experience and the watched reputation; no pet")
	equal(rows.xp.label:GetText(), "XP", "XP's label")
	equal(Plain(rows.xp.value:GetText()), "62% · Rested 15%", "XP · 62% · Rested 15%")
	equal(rows.rep.label:GetText(), "Timbermaw Hold", "the watched faction's name")
	equal(rows.rep.value:GetText(), "Neutral 40%", "standing and per cent")
	equal(root.medal.level:GetText(), "23", "the level on the plate")
	check(rows.xp.label:IsShown() and rows.rep.value:IsShown(), "the words always show (Short)")
	local _, size = rows.xp.label:GetFont()
	check((size or 0) >= 14, "text 14 at the smallest")

	-- Promise 3: the game's own art.
	equal(rows.xp.fill.atlasName, "ui-hud-experiencebar-fill-experience-camelot", "experience in the game's fill")
	equal(rows.rep.fill.atlasName, "ui-hud-experiencebar-fill-reputation-faction-yellow-camelot", "Neutral: the game's yellow")
	equal(rows.xp.rested.atlasName, "ui-hud-experiencebar-fill-rested-camelot", "rested in the game's rested fill")
	near(rows.xp.fill:GetWidth() / rows.xp.bar:GetWidth(), 0.621, 0.01, "the fill cut at 62%, not squashed")
	check(rows.xp.rested:IsShown(), "the rested stretch ahead of the fill")

	-- Promise 4 and 5: the game's bars faded by an animation of FamiliarPad's own, never hidden.
	equal(Seen(driver, MainStatusTrackingBarContainer), 0, "the game's first bar held see-through")
	equal(Seen(driver, SecondaryStatusTrackingBarContainer), 0, "and its second")
	check(MainStatusTrackingBarContainer:IsShown() and SecondaryStatusTrackingBarContainer:IsShown(), "never hidden")
	equal(MainStatusTrackingBarContainer:GetAlpha(), 1, "nothing set on the game's frame")
	-- (The game's own 0.5 s fade-in at a reload or a new watched faction: the hold is played again after it.)
	local group
	for _, each in ipairs(driver.animationGroups) do
		if each.steps[1] and each.steps[1].target == MainStatusTrackingBarContainer then group = each end
	end
	group:Stop()
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, true)
	MOCK.Advance(0.7)
	MOCK.Flush()
	check(group.playing, "after a reload the hold plays again")
	equal(Seen(driver, MainStatusTrackingBarContainer), 0, "and the game's bar is see-through again")

	-- Promise 7: a gain slides, glows and floats; the words change.
	MOCK.xp.now = 6550
	MOCK.Fire("PLAYER_XP_UPDATE", "player")
	check(root.scripts.OnUpdate ~= nil, "a gain plays")
	check(rows.xp.float:IsShown() and rows.xp.float:GetText() == "+340 XP", "+340 XP floats")
	check(rows.xp.glow:IsShown(), "the new piece glows in the game's prediction fill")
	equal(Plain(rows.xp.value:GetText()), "66% · Rested 15%", "the per cent changes at once")
	tick(0.15)
	local half = rows.xp.fill:GetWidth() / rows.xp.bar:GetWidth()
	check(half > 0.622 and half < 0.654, "the fill slides (half way at 0.15 s)")
	tick(0.3)
	near(rows.xp.fill:GetWidth() / rows.xp.bar:GetWidth(), 0.655, 0.01, "in place after 0.3 s")
	check(not rows.xp.glow:IsShown(), "the glow is gone after 0.4 s")
	tick(1.8)
	check(not rows.xp.float:IsShown(), "the float is gone after 2 s")
	check(root.scripts.OnUpdate == nil, "and nothing runs each frame (promise 6)")

	-- A reputation gain.
	MOCK.factions[576][3] = 1225
	MOCK.Fire("UPDATE_FACTION")
	equal(rows.rep.float:GetText(), "+25 Timbermaw Hold", "+25 and the faction")
	tick(2.2)

	-- Promise 8: nothing plays in a fight; a level waits for its end.
	MOCK.combat = true
	MOCK.xp.now = 6700
	MOCK.Fire("PLAYER_XP_UPDATE", "player")
	check(not rows.xp.float:IsShown() and root.scripts.OnUpdate == nil, "in a fight: no slide, no float")
	equal(Plain(rows.xp.value:GetText()), "67% · Rested 15%", "the words still change")
	MOCK.level = 24
	MOCK.xp.now, MOCK.xp.max, MOCK.xp.rested = 100, 11000, nil
	MOCK.Fire("PLAYER_LEVEL_UP", 24)
	check(not root.levelText:IsShown(), "a level in a fight waits")
	equal(root.medal.level:GetText(), "24", "the plate says the new level at once")
	equal(Plain(rows.xp.value:GetText()), "1%", "no rested left: no rested words")
	check(not rows.xp.rested:IsShown(), "and no rested stretch")
	MOCK.combat = false
	MOCK.Fire("PLAYER_REGEN_ENABLED")
	check(root.levelText:IsShown() and root.levelText:GetText() == "Level 24", "the fight over: Level 24")
	tick(0.3)
	check(root.sweep:IsShown(), "a gold sweep along the bar")
	check(root.medal.lit:GetAlpha() > 0, "the plate lights")
	tick(2)
	check(not root.levelText:IsShown() and not root.sweep:IsShown(), "gone after 2 s")

	-- Motion Off: nothing plays; the words change.
	ns.db.progress.motion = false
	MOCK.xp.now = 500
	MOCK.Fire("PLAYER_XP_UPDATE", "player")
	check(not rows.xp.float:IsShown() and root.scripts.OnUpdate == nil, "Motion Off: no slide or float")
	equal(Plain(rows.xp.value:GetText()), "5%", "the words still change")
	ns.db.progress.motion = true

	-- The pointer up (View, or the Character window): full numbers; gone: short again.
	SmartNavigation:Show()
	PB.Draw()
	equal(rows.xp.label:GetText(), "XP 500 / 11,000", "pointer up: full numbers")
	equal(rows.rep.value:GetText(), "Neutral 1,225 / 3,000", "the reputation's too")
	SmartNavigation:Hide()
	PB.Draw()
	equal(rows.xp.label:GetText(), "XP", "pointer gone: short words")
	CharacterFrame:Show()
	PB.Draw()
	equal(rows.xp.label:GetText(), "XP 500 / 11,000", "the Character window open: full numbers")
	CharacterFrame:Hide()
	PB.Draw()

	-- Words: Full, and Only on Change.
	ns.db.progress.words = "full"
	PB.Draw()
	equal(rows.xp.label:GetText(), "XP 500 / 11,000", "Words Full")
	ns.db.progress.words = "change"
	PB.Draw()
	tick(3.2)
	check(not rows.xp.label:IsShown(), "Only on Change: hidden after 3 s")
	MOCK.xp.now = 600
	MOCK.Fire("PLAYER_XP_UPDATE", "player")
	check(rows.xp.label:IsShown(), "a change shows them")
	tick(3.2)
	check(not rows.xp.label:IsShown(), "and 3 s later they go")
	SmartNavigation:Show()
	PB.Draw()
	check(rows.xp.label:IsShown(), "the pointer up shows them")
	SmartNavigation:Hide()
	ns.db.progress.words = "short"
	PB.Draw()

	-- Promise 10: the watched faction is read, never changed; another picked in the game: it switches.
	check(C_Reputation.SetWatchedFactionByID == nil and SetWatchedFactionIndex == nil, "(the stand-in has no setter to call)")
	MOCK.watched = 609
	MOCK.Fire("UPDATE_FACTION")
	equal(rows.rep.label:GetText(), "Cenarion Circle", "the faction picked in the game")
	equal(rows.rep.fill.atlasName, "ui-hud-experiencebar-fill-reputation-faction-green-camelot", "Honored: green")
	check(not rows.rep.float:IsShown(), "a new faction isn't a gain")
	MOCK.watched = nil
	MOCK.Fire("UPDATE_FACTION")
	check(not rows.rep:IsShown(), "none watched: no reputation bar")
	MOCK.watched = 576
	MOCK.Fire("UPDATE_FACTION")

	-- A hunter's pet.
	MOCK.pet = { now = 400, max = 1000 }
	MOCK.unitLevels.pet = 21
	MOCK.Fire("UNIT_PET", "player")
	check(rows.pet:IsShown(), "a hunter's pet: its bar")
	equal(rows.pet.label:GetText(), "Pet Level 21", "Pet Level 21")
	equal(rows.pet.value:GetText(), "40%", "· 40%")
	check(rows.pet.bar:GetHeight() < rows.rep.bar:GetHeight() and rows.rep.bar:GetHeight() < rows.xp.bar:GetHeight(),
		"thinner bars up the plate: pet, reputation, experience")
	ns.db.progress.pet = false
	PB.Apply()
	check(not rows.pet:IsShown(), "Pet Experience Off: no pet bar")
	ns.db.progress.pet = true
	MOCK.pet = nil
	MOCK.Fire("UNIT_PET", "player")
	check(not rows.pet:IsShown(), "the pet dismissed: it goes")

	-- At the top level: no experience bar.
	MOCK.level = 60
	MOCK.Fire("PLAYER_XP_UPDATE", "player")
	check(not rows.xp:IsShown() and not root.medal:IsShown(), "the top level: no experience bar")
	check(rows.rep:IsShown(), "the reputation stays")
	MOCK.level = 24
	MOCK.Fire("PLAYER_XP_UPDATE", "player")

	-- Promise 9: Immersion's rows for the game's bars fade FamiliarPad's, and leave the game's held.
	ns.db.immersion.parts.MainStatusTrackingBarContainer = true
	Im.Set(true)
	tick(0.4)
	equal(Seen(driver, rows.xp), 0, "Immersion's Status Bar 1 row fades FamiliarPad's experience bar")
	equal(Seen(driver, rows.rep), 1, "not its reputation bar")
	equal(Seen(driver, MainStatusTrackingBarContainer), 0, "the game's stays held")
	Im.Set(false)
	tick(0.4)
	equal(Seen(driver, rows.xp), 1, "Immersion ended: back")
	equal(Seen(driver, MainStatusTrackingBarContainer), 0, "the game's still held")
	ns.db.immersion.parts.MainStatusTrackingBarContainer = nil

	-- Promise 4: The Game's Bars: FamiliarPad's go, the game's come back as they were.
	ns.db.progress.show = "game"
	PB.Apply()
	tick(0.4)
	check(not root:IsShown(), "The Game's Bars: FamiliarPad's go")
	equal(Seen(driver, MainStatusTrackingBarContainer), 1, "the game's first bar back at full")
	near(Seen(driver, SecondaryStatusTrackingBarContainer), 0.9, 0.001, "the second as it was")
	ns.db.progress.show = "padline"
	PB.Apply()
	tick(0.4)
	equal(Seen(driver, MainStatusTrackingBarContainer), 0, "back to FamiliarPad Bars: held again")

	-- The /fpad check lines.
	local lines = table.concat(PB.CheckLines(), "\n")
	check(lines:find("art: 11 of 11 there", 1, true), "/fpad check: the art found")
	check(lines:find("Status Bar 1 alpha", 1, true) and lines:find("held see-through", 1, true), "the game's holders' alpha and hold")
	MOCK.atlasInfo["ui-hud-experiencebar-fill-rested-camelot"] = nil
	lines = table.concat(PB.CheckLines(), "\n")
	check(lines:find("10 of 11", 1, true) and lines:find("fill-rested", 1, true), "a missing picture is named")
	MOCK.atlasInfo["ui-hud-experiencebar-fill-rested-camelot"] = { file = 7734493, width = 1020, height = 13,
		leftTexCoord = 0, rightTexCoord = 0.5, topTexCoord = 0.2, bottomTexCoord = 0.24 }

	-- The Edit Mode piece: moved and widened.
	local piece
	for _, each in ipairs(ns.PIECES) do
		if each.id == "progress" then piece = each end
	end
	check(piece and piece:InUse(), "a FamiliarPad Edit Mode piece, Progress Bars")
	piece:Set(0, -300)
	equal(ns.db.progress.at.y, -300, "moved")
	piece.dims[1].set(700)
	PB.Draw()
	equal(math.floor(root:GetWidth() + 0.5), 700, "widened")
	piece.dims[2].set(15)
	equal(ns.db.progress.height, 16, "its height snaps to Thick")
	piece:Reset()
	ns.db.progress.height = 12
	PB.Draw()
	equal(ns.db.progress.at, nil, "Reset To Default: back under the bar")
	equal(math.floor(root:GetWidth() + 0.5), 596, "596 wide")

	-- Rings.
	ns.db.progress.style = "rings"
	PB.Apply()
	local rings = PB.rings
	check(rings and rings.xp:IsShown() and rings.rep:IsShown() and not root:IsShown(), "Rings: two rings, no bars")
	equal(rings.xp.big:GetText(), "24", "the level in the XP ring")
	equal(rings.rep.small1:GetText(), "Neutral", "the standing in the reputation ring")
	equal(rings.rep.under:GetText(), "Timbermaw Hold", "the faction under it")
	check(not piece:InUse(), "the bars' piece isn't in use with Rings")
	local xpPiece, repPiece = ns.Piece("progress.xp"), ns.Piece("progress.rep")
	check(xpPiece and xpPiece:InUse() and repPiece and repPiece:InUse(), "Experience Ring and Reputation Ring are Edit Mode pieces")
	xpPiece:Set(-500, 100)
	local x, y = ns.MiddleOf(rings.xp)
	check(math.abs(x + 500) < 1 and math.abs(y - 100) < 1, "the experience ring moved")
	local px = ns.MiddleOf(rings.pet)
	check(px < x, "the pet's ring rides beside it")
	repPiece:Set(500, 100)
	x = ns.MiddleOf(rings.rep)
	check(math.abs(x - 500) < 1, "the reputation ring moved on its own")
	xpPiece:Reset()
	repPiece:Reset()
	check(ns.MiddleOf(rings.xp) ~= -500, "Reset To Default: back beside the bar")
	ns.db.progress.style = "bars"
	PB.Apply()
	check(not rings.xp:IsShown() and root:IsShown(), "back to Bars")

	-- The settings: Interface › Bar, group Progress Bars.
	UI.Open("Interface", "Bar")
	local page = UI.CurrentPage()
	check(page and page.tab == "Bar", "the Bar page")
	MOCK.Flush()
	local labels = {}
	for _, row in ipairs(page.rows) do
		if row.progress then table.insert(labels, row.label) end
	end
	equal(table.concat(labels, ","), "Show,Place,Style,Words,Background,Pet Experience,Height,Motion", "its rows")

	-- Promise 8 (layout): fits at three sizes with the longest faction name, the name never over the value.
	MOCK.factions[999] = { "Wildhammer Clan of the Aerie Peak Gryphon Riders", 5, 3720, 3000, 9000 }
	MOCK.watched = 999
	MOCK.pet = { now = 400, max = 1000 }
	MOCK.Fire("UPDATE_FACTION")
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		PB.Apply()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(root))) do
			check(false, ("progress bars at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		local name, value = rows.rep.label, rows.rep.value
		check(name:GetRight() <= value:GetLeft(), ("%dx%d: the long name stops before the value"):format(size[1], size[2]))
		check(root:GetLeft() >= 0 and root:GetRight() <= size[1], ("%dx%d: on the screen"):format(size[1], size[2]))
		UI.ShowPage(page)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Bar page at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	if UI.Close then UI.Close() end

	for _, name in ipairs(made) do _G[name] = nil end
end
