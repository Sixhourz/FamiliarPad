-- Progress Bars (the author, 12 Dec 9:06-9:24 AM CT; spec doc "Progress Bars: experience, reputation and
-- pet experience made for the pad", board ProgressBars on the canvas page "bars"): FamiliarPad's own
-- experience, reputation and hunter pet experience bars, made for the pad. Every value has short
-- labelled words on screen (XP · 62% · Rested 15%), and full numbers while the game's pointer is up,
-- so nothing needs a mouse.
--
--   Bars (the default): the game's own Forever bar art (ui-hud-experiencebar-*-camelot) on a dark
--   plate, under FamiliarPad's bar where the game's gamepad layout puts its own; a level plate at the
--   left end whose rim is a small XP ring (the game's press-and-hold ring, as the cast ring uses it).
--   Rings (an option, Off at first): experience round the level at the left of FamiliarPad's bar,
--   the watched reputation at its right, a hunter's pet as a small ring beside the XP ring.
--
-- A gain slides the fill in 0.3 s, lights the new piece (the game's prediction fill) and floats
-- "+340 XP" for 2 s; a level sweeps gold along the bar, lights the plate and says "Level 24" for 2 s.
-- Nothing plays in a fight (a level waits for its end); Motion Off plays nothing; the words still change.
--
-- The game's two bar holders (MainStatusTrackingBarContainer, SecondaryStatusTrackingBarContainer)
-- are held see-through by Immersion Mode's fades (an Alpha animation on FamiliarPad's own frame,
-- Controller Forever's Safer Fades way): nothing is hidden, shown or set on the game's frames
-- (CLAUDE.md rule 11, no exception). The hold is played again after the game's own fade-in.
-- The reputation bar shows the faction picked in the game's Reputation window; FamiliarPad never
-- changes that pick (the author, 12 Dec). Work happens only on the game's events and the pointer's
-- show and hide; the frame's OnUpdate runs only while an effect plays.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local life = ns.Part("ProgressBars")
local UI = ns.UI

ns.defaults.progress = {
	show = "padline", -- "padline" (FamiliarPad Bars) or "game" (The Game's Bars)
	style = "bars", -- "bars" or "rings" (the author: Rings Off at first)
	words = "short", -- "short", "full" or "change" (Only on Change)
	pet = true, -- Pet Experience
	background = "none", -- Background: "dark" (the board's plate), "light" or "none" (the author picked the three 12 Dec
	-- 1:36 PM CT; None by default since his first Legion Go S run, 14 Dec)
	height = 12, -- Thin 8, Normal 12, Thick 16: the experience bar; reputation 2/3 of it, the pet's half
	motion = true,
	width = 596, -- the game's gamepad bar width (STATUS_BAR_CONTAINER_WIDTH_GAMEPAD, 1192 / 2)
	at = nil, -- { x, y }: its middle from the screen's middle, set in FamiliarPad Edit Mode
	-- Place (17 Dec): "spot", on the spot the bar layout in use offers (Classic's between its rows, Gryphon
	-- Row's along its bottom), or "own", where Edit Mode put it. Moving it in Edit Mode makes it "own". The
	-- player's alone: no bar layout sets it, and with no spot offered it is at its own place.
	place = "spot",
	ringAt = nil, -- { xp = { x, y }, rep = { x, y } }: the rings' middles, set in FamiliarPad Edit Mode
}

local PB = {}
UI.ProgressBars = PB

PB.HOLDERS = { "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" }
-- Background: how strong the plate, its shadow and its edge are (the author picked Dark / Light / None,
-- 12 Dec 1:36 PM CT, after asking what the black behind the bars was). Dark is the board's plate.
PB.BACKGROUNDS = {
	dark = { plate = 0.67, shadow = 0.35, edge = 0.9 },
	light = { plate = 0.33, shadow = 0.17, edge = 0.5 },
	none = { plate = 0, shadow = 0, edge = 0 },
}
PB.HEIGHTS = { { 8, "Thin" }, { 12, "Normal" }, { 16, "Thick" } }
PB.RING_SIZES = { [8] = 48, [12] = 56, [16] = 64 }
local NOTCHES = 10 -- (STATUS_BAR_NUM_SEGMENTS_GAMEPAD)
local SLIDE, GLOW, FLOAT, SWEEP, LEVEL, WORDS_AFTER = 0.3, 0.4, 2, 0.6, 2, 3
local LABEL_H, ROW_GAP, PAD, MEDAL = 18, 4, 6, 40
local LEFT_ROOM = 26 -- (the bars start right of the level plate's middle)
-- Thin: on a bar layout's place shorter than the bars with their words (Classic's, 17 high as the game's):
-- one bar, its own height, no words, no level plate.
local FULL = { label = LABEL_H, pad = PAD, left = LEFT_ROOM }
local thin = false
local WIDTH_MIN, WIDTH_MAX = 300, 1200

-- The game's Forever bar art (file 7734493, the camelot set; the -2x set is the same art bigger).
PB.ART = {
	background = "ui-hud-experiencebar-background-camelot",
	frame = "ui-hud-experiencebar-frame-camelot",
	experience = "ui-hud-experiencebar-fill-experience-camelot",
	rested = "ui-hud-experiencebar-fill-rested-camelot",
	prediction = "ui-hud-experiencebar-fill-prediction-camelot",
	pip = "ui-hud-experiencebar-frame-pip-camelot",
	red = "ui-hud-experiencebar-fill-reputation-faction-red-camelot",
	orange = "ui-hud-experiencebar-fill-reputation-faction-orange-camelot",
	yellow = "ui-hud-experiencebar-fill-reputation-faction-yellow-camelot",
	green = "ui-hud-experiencebar-fill-reputation-faction-green-camelot",
	blue = "ui-hud-experiencebar-fill-reputation-faction-blue-camelot",
}
local SPARK = "ui-castingbar-pip" -- (the cast bar's own front edge, added on light)
local LIT = "gamepad-hud-actionbar-casting-complete-glow"
local TRACK = "gamepad-press&hold-loadbar-bg"
-- Flat colours when a picture is missing (/fpad check says which).
local FLAT = {
	experience = { 0.58, 0.25, 0.80 }, rested = { 0.25, 0.39, 0.80 }, prediction = { 1, 1, 1 },
	red = { 0.80, 0.13, 0.13 }, orange = { 0.93, 0.45, 0.13 }, yellow = { 0.93, 0.80, 0.13 },
	green = { 0.13, 0.69, 0.18 }, blue = { 0.25, 0.55, 1 }, background = { 0.05, 0.05, 0.06 },
}
local RESTED_TEXT = "|cff7fb6ff%s|r" -- (the game's pale blue)
local REACTION = { "red", "red", "orange", "yellow", "green", "green", "green", "green" }
local STANDING = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }

local function Set(key)
	local set = ns.db and ns.db.progress
	if set and set[key] ~= nil then
		return set[key]
	end
	return ns.defaults.progress[key]
end
PB.Set = Set

local function Number(value)
	value = math.floor((value or 0) + 0.5)
	if BreakUpLargeNumbers then
		return BreakUpLargeNumbers(value)
	end
	local text = tostring(value)
	while true do
		local done
		text, done = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if done == 0 then
			return text
		end
	end
end
local function Percent(share)
	return ("%d%%"):format(math.floor(share * 100 + 0.5))
end

-- What the game says now ----------------------------------------------------------------------

local function AtTop()
	if IsXPUserDisabled and IsXPUserDisabled() then
		return true
	end
	local top = GetMaxPlayerLevel and GetMaxPlayerLevel()
	return top ~= nil and (UnitLevel("player") or 0) >= top
end

function PB.ReadXP()
	if AtTop() then
		return nil
	end
	local now, max = UnitXP("player") or 0, UnitXPMax("player") or 0
	if max <= 0 then
		return nil
	end
	local rested = GetXPExhaustion and GetXPExhaustion() or 0
	return { now = now, max = max, rested = rested or 0, level = UnitLevel("player") or 0 }
end

-- The watched faction, read only: the game's Reputation window's Show as Experience Bar.
function PB.ReadRep()
	local id, name, reaction, value, span
	if C_Reputation and C_Reputation.GetWatchedFactionData then
		local data = C_Reputation.GetWatchedFactionData()
		if type(data) == "table" and data.name then
			id, name, reaction = data.factionID, data.name, data.reaction
			value = (data.currentStanding or 0) - (data.currentReactionThreshold or 0)
			span = (data.nextReactionThreshold or 0) - (data.currentReactionThreshold or 0)
		end
	end
	if not name and GetWatchedFactionInfo then
		local watched, standing, low, high, now, factionID = GetWatchedFactionInfo()
		if watched then
			id, name, reaction, value, span = factionID, watched, standing, (now or 0) - (low or 0), (high or 0) - (low or 0)
		end
	end
	if not name then
		return nil
	end
	reaction = reaction or 4
	local word = rawget(_G, "FACTION_STANDING_LABEL" .. reaction)
	return { id = id, name = name, reaction = reaction, now = value or 0, max = span or 0,
		standing = type(word) == "string" and word or STANDING[reaction] or "", colour = REACTION[reaction] or "green" }
end

-- A hunter's pet out and below its top level.
function PB.ReadPet()
	if not Set("pet") or not (HasPetUI and select(2, HasPetUI())) then
		return nil
	end
	local now, max = 0, 0
	if GetPetExperience then
		now, max = GetPetExperience()
	end
	if not max or max <= 0 then
		return nil
	end
	return { now = now or 0, max = max, level = UnitLevel("pet") or 0 }
end

-- What shows and what is drawn ----------------------------------------------------------------

local root, rings
local model = { xp = nil, rep = nil, pet = nil }
local shown = { xp = 0, rep = 0, pet = 0 } -- the fill drawn now (slides to the share)
local fx = {} -- effects playing: slide[kind], glow[kind], float[kind], sweep, level
local wordsUntil = 0
local missing = {} -- art the game hasn't got

function PB.Shows()
	return life.on and Set("show") == "padline"
end
local function Motion()
	return Set("motion") and not InCombatLockdown()
end

-- The game's pointer is up (View pressed) or the Character window is open: full numbers.
function PB.PointerUp()
	if ns.Game.PointerShown() then
		return true
	end
	if IsGamePadCursorControlEnabled then
		local ok, up = pcall(IsGamePadCursorControlEnabled)
		if ok and up then
			return true
		end
	end
	local character = rawget(_G, "CharacterFrame")
	return type(character) == "table" and character.IsShown and character:IsShown() and true or false
end

local function Share(data)
	if not data then
		return 0
	end
	if data.max <= 0 then
		return 1 -- (Exalted: full)
	end
	return math.max(0, math.min(1, data.now / data.max))
end

-- The words of one bar: left and right, short or full.
function PB.Words(kind, full)
	local data = model[kind]
	if not data then
		return "", ""
	end
	if kind == "xp" then
		local rested = data.rested > 0 and data.rested / data.max or 0
		if full then
			return ("XP %s / %s"):format(Number(data.now), Number(data.max)),
				rested > 0 and RESTED_TEXT:format(("Rested %s (%s)"):format(Number(data.rested), Percent(rested))) or ""
		end
		return "XP", Percent(Share(data)) .. (rested > 0 and (" · " .. RESTED_TEXT:format("Rested " .. Percent(rested))) or "")
	elseif kind == "rep" then
		if data.max <= 0 then
			return data.name, data.standing
		end
		if full then
			return data.name, ("%s %s / %s"):format(data.standing, Number(data.now), Number(data.max))
		end
		return data.name, ("%s %s"):format(data.standing, Percent(Share(data)))
	end
	if full then
		return ("Pet Level %d"):format(data.level), ("%s / %s"):format(Number(data.now), Number(data.max))
	end
	return ("Pet Level %d"):format(data.level), Percent(Share(data))
end

local function WordsShown()
	local words = Set("words")
	if words ~= "change" or PB.PointerUp() then
		return true
	end
	return GetTime() < wordsUntil
end
local function WordsFull()
	return Set("words") == "full" or PB.PointerUp()
end

local function Art(texture, atlas, flat)
	if C_Texture and C_Texture.GetAtlasInfo and not C_Texture.GetAtlasInfo(atlas) then
		missing[atlas] = true
		UI.Fill(texture, FLAT[flat] or FLAT.background)
		return false
	end
	missing[atlas] = nil
	texture:SetAtlas(atlas)
	return true
end

-- The bar's fill, cut at its share (the game's StatusBar way), or flat colour without the picture.
local function Cut(texture, parent, atlas, flat, share, from)
	from = from or 0
	if C_Texture and C_Texture.GetAtlasInfo and not C_Texture.GetAtlasInfo(atlas) then
		missing[atlas] = true
		UI.Fill(texture, FLAT[flat] or FLAT.background)
		texture.atlasName = atlas
		if share - from <= 0.0005 then
			texture:Hide()
			return
		end
		local width = parent:GetWidth()
		texture:ClearAllPoints()
		texture:SetPoint("TOPLEFT", parent, "TOPLEFT", width * from, 0)
		texture:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", width * from, 0)
		texture:SetWidth(math.max(1, width * (share - from)))
		texture:Show()
		return
	end
	UI.CropAtlas(texture, parent, atlas, share, from)
end

-- The Bars look ------------------------------------------------------------------------------------

local function Heights()
	local height = Set("height") or 12
	return { xp = height, rep = math.max(4, math.floor(height * 2 / 3 + 0.5)), pet = math.max(4, math.floor(height / 2 + 0.5)) }
end

local function MakeRow(kind)
	local row = CreateFrame("Frame", nil, root)
	UI.Name(row, "progress." .. kind)
	row.kind = kind
	row.bar = CreateFrame("Frame", nil, row)
	row.bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	row.bar:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
	row.background = row.bar:CreateTexture(nil, "BACKGROUND")
	row.background:SetAllPoints()
	row.rested = row.bar:CreateTexture(nil, "ARTWORK", nil, 1)
	row.fill = row.bar:CreateTexture(nil, "ARTWORK", nil, 2)
	row.glow = row.bar:CreateTexture(nil, "ARTWORK", nil, 3)
	row.glow:SetBlendMode("ADD")
	row.edge = row.bar:CreateTexture(nil, "OVERLAY")
	row.edge:SetPoint("TOPLEFT", -2, 2)
	row.edge:SetPoint("BOTTOMRIGHT", 2, -2)
	row.pips = {}
	for index = 1, NOTCHES - 1 do
		local pip = row.bar:CreateTexture(nil, "OVERLAY", nil, 1)
		row.pips[index] = pip
	end
	row.spark = row.bar:CreateTexture(nil, "OVERLAY", nil, 2)
	row.spark:SetBlendMode("ADD")
	row.label = UI.Text(row, "GameFontHighlightSmall", UI.COLOR.text)
	row.label:SetJustifyH("LEFT")
	row.label:SetWordWrap(false)
	row.label:SetShadowColor(0, 0, 0, 0.9)
	row.label:SetShadowOffset(1, -1)
	row.label:SetPoint("BOTTOMLEFT", row.bar, "TOPLEFT", 0, 3)
	row.value = UI.Text(row, "GameFontHighlightSmall", UI.COLOR.text)
	row.value:SetJustifyH("RIGHT")
	row.value:SetWordWrap(false)
	row.value:SetShadowColor(0, 0, 0, 0.9)
	row.value:SetShadowOffset(1, -1)
	row.value:SetPoint("BOTTOMRIGHT", row.bar, "TOPRIGHT", 0, 3)
	row.float = UI.Text(root, "GameFontNormalSmall", UI.COLOR.title)
	UI.Name(row.float, "progress.float", "overhang")
	row.float:Hide()
	return row
end

local function MakeMedal()
	local medal = CreateFrame("Frame", nil, root)
	UI.Name(medal, "progress.level", "overhang")
	medal:SetSize(MEDAL, MEDAL)
	medal:SetFrameLevel(root:GetFrameLevel() + 5)
	medal.back = medal:CreateTexture(nil, "BACKGROUND")
	medal.back:SetPoint("TOPLEFT", 4, -4)
	medal.back:SetPoint("BOTTOMRIGHT", -4, 4)
	UI.Fill(medal.back, { 0.047, 0.043, 0.039, 1 })
	UI.Round(medal, medal.back)
	medal.track = medal:CreateTexture(nil, "BORDER")
	medal.track:SetAllPoints()
	medal.track:SetAtlas(TRACK)
	local Ring = UI.CastRing
	medal.rested = Ring.NewSweep(medal, 1, true)
	medal.fill = Ring.NewSweep(medal, 2, true)
	medal.top = CreateFrame("Frame", nil, medal)
	medal.top:SetAllPoints()
	medal.top:SetFrameLevel(medal:GetFrameLevel() + 4)
	medal.lit = medal.top:CreateTexture(nil, "OVERLAY")
	medal.lit:SetAtlas(LIT)
	medal.lit:SetBlendMode("ADD")
	medal.lit:SetPoint("CENTER")
	medal.lit:SetSize(MEDAL * 1.8, MEDAL * 1.8)
	medal.lit:SetAlpha(0)
	medal.level = UI.Text(medal.top, "GameFontHighlight", UI.COLOR.text)
	medal.level:SetPoint("CENTER", 0, 0)
	return medal
end

local function Make()
	if root then
		return root
	end
	root = CreateFrame("Frame", nil, ns.Layer)
	UI.Sized(root)
	UI.Name(root, "progress")
	root:SetFrameStrata("MEDIUM")
	root:EnableMouse(false)
	PB.root = root
	-- The plate: dark, a metal-coloured edge, a soft shadow under it (board ProgressBars, the polish).
	root.shadow = root:CreateTexture(nil, "BACKGROUND", nil, -2)
	UI.Fill(root.shadow, { 0, 0, 0, 0.35 })
	root.shadow:SetPoint("TOPLEFT", 2, -3)
	root.shadow:SetPoint("BOTTOMRIGHT", 2, -3)
	root.plate = UI.Background(root, { 0.047, 0.043, 0.039, 0.67 })
	root.edge = UI.Outline(root, 1, { 0.376, 0.322, 0.235, 0.9 })
	root.rows = { xp = MakeRow("xp"), rep = MakeRow("rep"), pet = MakeRow("pet") }
	root.medal = MakeMedal()
	root.sweep = root.rows.xp.bar:CreateTexture(nil, "OVERLAY", nil, 3)
	root.sweep:SetBlendMode("ADD")
	root.sweep:SetVertexColor(1, 0.85, 0.35, 1)
	root.sweep:Hide()
	root.levelText = UI.Text(root, "GameFontNormalLarge", UI.COLOR.title)
	UI.Name(root.levelText, "progress.levelup", "overhang")
	root.levelText:SetShadowColor(0, 0, 0, 1)
	root.levelText:SetShadowOffset(1, -1)
	root.levelText:Hide()
	for _, row in pairs(root.rows) do
		Art(row.background, PB.ART.background, "background")
		Art(row.edge, PB.ART.frame, "background")
		row.edge:SetShown(not missing[PB.ART.frame])
		for _, pip in ipairs(row.pips) do
			Art(pip, PB.ART.pip, "background")
		end
		row.spark:SetAtlas(SPARK)
	end
	Art(root.sweep, PB.ART.prediction, "prediction")
	root:Hide()
	return root
end

-- The Rings look ------------------------------------------------------------------------------------

local function MakeRing(name, small)
	local ring = CreateFrame("Frame", nil, ns.Layer)
	UI.Sized(ring)
	UI.Name(ring, name)
	ring:SetFrameStrata("MEDIUM")
	ring:EnableMouse(false)
	ring.small = small
	ring.back = ring:CreateTexture(nil, "BACKGROUND")
	ring.back:SetPoint("TOPLEFT", 4, -4)
	ring.back:SetPoint("BOTTOMRIGHT", -4, 4)
	UI.Fill(ring.back, { 0.047, 0.043, 0.039, 0.92 })
	UI.Round(ring, ring.back)
	ring.track = ring:CreateTexture(nil, "BORDER")
	ring.track:SetAllPoints()
	ring.track:SetAtlas(TRACK)
	local Ring = UI.CastRing
	ring.rested = Ring.NewSweep(ring, 1, true)
	ring.fill = Ring.NewSweep(ring, 2, true)
	ring.top = CreateFrame("Frame", nil, ring)
	ring.top:SetAllPoints()
	ring.top:SetFrameLevel(ring:GetFrameLevel() + 4)
	ring.lit = ring.top:CreateTexture(nil, "OVERLAY")
	ring.lit:SetAtlas(LIT)
	ring.lit:SetBlendMode("ADD")
	ring.lit:SetPoint("CENTER")
	ring.lit:SetAlpha(0)
	ring.small1 = UI.Text(ring.top, "GameFontHighlightSmall", UI.COLOR.muted)
	ring.big = UI.Text(ring.top, small and "GameFontHighlightSmall" or "GameFontHighlight", UI.COLOR.text)
	ring.under = UI.Text(ring, "GameFontHighlightSmall", UI.COLOR.text)
	UI.Name(ring.under, name .. ".words", "overhang")
	ring.under:SetShadowColor(0, 0, 0, 0.9)
	ring.under:SetShadowOffset(1, -1)
	ring.under2 = UI.Text(ring, "GameFontHighlightSmall", UI.COLOR.text)
	UI.Name(ring.under2, name .. ".words2", "overhang")
	ring.under2:SetShadowColor(0, 0, 0, 0.9)
	ring.under2:SetShadowOffset(1, -1)
	ring.under:SetPoint("TOP", ring, "BOTTOM", 0, -2)
	ring.under2:SetPoint("TOP", ring.under, "BOTTOM", 0, -1)
	ring.float = UI.Text(ring, "GameFontNormalSmall", UI.COLOR.title)
	UI.Name(ring.float, name .. ".float", "overhang")
	ring.float:SetPoint("BOTTOM", ring, "TOP", 0, 4)
	ring.float:Hide()
	ring:Hide()
	return ring
end

local function MakeRings()
	if rings then
		return rings
	end
	rings = { xp = MakeRing("progress.ring.xp"), rep = MakeRing("progress.ring.rep"), pet = MakeRing("progress.ring.pet", true) }
	PB.rings = rings
	return rings
end

-- Drawing ---------------------------------------------------------------------------------------------

local function Colour(kind)
	if kind == "rep" then
		return model.rep and model.rep.colour or "green"
	end
	return "experience"
end

local function DrawRow(row, y, width, height)
	local kind = row.kind
	local data = model[kind]
	row:SetShown(data ~= nil)
	if not data then
		return y
	end
	row:ClearAllPoints()
	row:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", LEFT_ROOM, y)
	row:SetSize(width, LABEL_H + height)
	row.bar:SetHeight(height)
	local share = shown[kind]
	local colour = Colour(kind)
	Cut(row.fill, row.bar, PB.ART[colour], colour, share)
	if kind == "xp" and data.rested > 0 then
		Cut(row.rested, row.bar, PB.ART.rested, "rested", math.min(1, (data.now + data.rested) / data.max), share)
	else
		row.rested:Hide()
	end
	local glow = fx.glow and fx.glow[kind]
	if glow then
		Cut(row.glow, row.bar, PB.ART.prediction, "prediction", math.max(glow.from, glow.to), math.min(glow.from, glow.to))
		row.glow:SetAlpha(glow.alpha or 1)
	else
		row.glow:Hide()
	end
	for index, pip in ipairs(row.pips) do
		pip:ClearAllPoints()
		pip:SetSize(4, height + 4)
		pip:SetPoint("CENTER", row.bar, "LEFT", width * index / NOTCHES, 0)
		pip:SetShown(kind ~= "pet")
	end
	row.spark:ClearAllPoints()
	row.spark:SetSize(8, height + 10)
	row.spark:SetPoint("CENTER", row.bar, "LEFT", width * share, 0)
	row.spark:SetShown(share > 0.005 and share < 0.995 and not fx.sweep)
	row.spark:SetAlpha(0.55)
	local left, right = PB.Words(kind, WordsFull())
	local words = WordsShown()
	row.label:SetText(left)
	row.value:SetText(right)
	-- (The name never runs over the value: each has its own share of the width, the value first.)
	local valueWidth = math.min(width * 0.55, math.max(60, (row.value:GetStringWidth() or 0) + 4))
	row.value:SetWidth(valueWidth)
	row.label:SetWidth(math.max(40, width - valueWidth - 12))
	row.label:SetShown(words)
	row.value:SetShown(words)
	local float = fx.float and fx.float[kind]
	if float then
		row.float:ClearAllPoints()
		row.float:SetPoint("BOTTOM", row.bar, "TOPLEFT", width * share, LABEL_H + (float.rise or 0))
		row.float:SetText(float.text)
		row.float:SetAlpha(float.alpha or 1)
		row.float:Show()
	else
		row.float:Hide()
	end
	return y + LABEL_H + height + ROW_GAP
end

local function DrawMedal()
	local medal = root.medal
	local data = model.xp
	medal:SetShown(data ~= nil)
	if not data then
		return
	end
	local row = root.rows.xp
	medal:ClearAllPoints()
	medal:SetPoint("CENTER", root, "BOTTOMLEFT", 0, row.bar:GetHeight() / 2 + PAD)
	medal.level:SetText(tostring(data.level))
	local Ring = UI.CastRing
	local colour = FLAT.experience
	Ring.Sweep(medal.rested, math.min(1, (data.now + data.rested) / data.max), FLAT.rested, data.rested > 0 and 1 or 0)
	Ring.Sweep(medal.fill, shown.xp, fx.level and { 1, 0.82, 0.35 } or colour, 1)
	medal.lit:SetAlpha(fx.level and (fx.level.lit or 0) or 0)
end

-- The spot the bar layout in use offers (Classic's, between its rows), while the bars are shown as bars and
-- Place is the bar layout's spot: the bar sits on it, as wide as it, in place of Edit Mode's place and width.
local function Spot()
	return UI.Bar and UI.Bar.ExperiencePlace and UI.Bar.ExperiencePlace()
end
PB.Spot = Spot
local function OnBar()
	if Set("style") ~= "bars" or not PB.Shows() or Set("place") == "own" then
		return nil
	end
	return Spot()
end
PB.OnBar = OnBar

-- The game's keyboard experience bar (Forever's own "-Camelot" atlases), drawn when the bars are thin.
PB.CLASSIC = { back = "UI-HUD-ExperienceBar-Background-Camelot", frame = "UI-HUD-ExperienceBar-Frame-Camelot",
	xp = "UI-HUD-ExperienceBar-Fill-Experience-Camelot", rested = "UI-HUD-ExperienceBar-Fill-Rested-Camelot",
	rep = "UI-HUD-ExperienceBar-Fill-Reputation-Camelot" }

local function Thin()
	local place = OnBar()
	thin = place ~= nil and place:GetHeight() < FULL.label + FULL.pad * 2 + 8
	LABEL_H, PAD, LEFT_ROOM = thin and 0 or FULL.label, thin and 0 or FULL.pad, thin and 0 or FULL.left
	return thin, place
end
PB.Thin = function() return (Thin()) end

function PB.Size()
	local _, place = Thin()
	if thin then
		local k = place:GetEffectiveScale() / root:GetEffectiveScale()
		return place:GetWidth() * k, place:GetHeight() * k
	end
	local heights = Heights()
	local total = PAD * 2
	for _, kind in ipairs({ "xp", "rep", "pet" }) do
		if model[kind] then
			total = total + LABEL_H + heights[kind] + ROW_GAP
		end
	end
	local width = Set("width") or 596
	local place = OnBar()
	if place and root then
		width = place:GetWidth() * place:GetEffectiveScale() / root:GetEffectiveScale()
	end
	return width, math.max(total - ROW_GAP, LABEL_H + PAD * 2)
end

local function DrawBars()
	local width, height = PB.Size()
	root:SetSize(width, height)
	local heights = Heights()
	local inner = width - LEFT_ROOM - 10
	local y = PAD
	if root.classic then
		root.classic:SetShown(thin)
	end
	if thin then
		-- (Thin: the game's own keyboard experience bar, Forever's art (the "-Camelot" atlases the game's
		-- status bars draw, AtlasInfo.lua): its background, the rested and the gained fill cut to their
		-- share, its frame with the segments over them, its words. Experience, else reputation; no words.)
		for _, kind in ipairs({ "xp", "rep", "pet" }) do
			root.rows[kind]:Hide()
		end
		root.medal:Hide()
		local look = root.classic
		if not look then
			look = CreateFrame("Frame", nil, root)
			look:SetAllPoints()
			look.back = look:CreateTexture(nil, "BACKGROUND")
			look.back:SetAllPoints()
			look.rested = look:CreateTexture(nil, "ARTWORK", nil, 1)
			look.fill = look:CreateTexture(nil, "ARTWORK", nil, 2)
			-- (Its frame with the 20 segments over the fills, and the words in the middle, "XP: 5574/80800",
			-- as the game's: TextStatusBarText centred 1 up, statustrackingbartemplate.xml 7295560.)
			look.edge = look:CreateTexture(nil, "OVERLAY")
			look.edge:SetAllPoints()
			look.words = look:CreateFontString(nil, "OVERLAY", "TextStatusBarText")
			look.words:SetPoint("CENTER", look, "CENTER", 0, 1)
			root.classic = look
		end
		look:Show()
		look.back:SetAtlas(PB.CLASSIC.back)
		look.edge:SetAtlas(PB.CLASSIC.frame)
		local kind = model.xp and "xp" or model.rep and "rep" or nil
		local data = kind and model[kind]
		look.words:SetText(data and data.max and data.max > 0 and ("%s: %d/%d"):format(kind == "xp" and "XP" or (data.name or "Rep"),
			data.now or 0, data.max) or "")
		look.words:SetShown(WordsShown() and data ~= nil)
		if kind then
			Cut(look.fill, look, kind == "xp" and PB.CLASSIC.xp or PB.CLASSIC.rep, Colour(kind), shown[kind])
			local data = model.xp
			if kind == "xp" and data.rested > 0 then
				Cut(look.rested, look, PB.CLASSIC.rested, "rested", math.min(1, (data.now + data.rested) / data.max), shown.xp)
			else
				look.rested:Hide()
			end
		else
			look.fill:Hide()
			look.rested:Hide()
		end
	else
		for _, kind in ipairs({ "xp", "rep", "pet" }) do
			y = DrawRow(root.rows[kind], y, inner, heights[kind])
		end
		DrawMedal()
	end
	if fx.sweep then
		root.sweep:ClearAllPoints()
		root.sweep:SetSize(60, root.rows.xp.bar:GetHeight())
		root.sweep:SetPoint("CENTER", root.rows.xp.bar, "LEFT", inner * fx.sweep.pos, 0)
		root.sweep:SetAlpha(fx.sweep.alpha or 1)
		root.sweep:SetShown(model.xp ~= nil)
	else
		root.sweep:Hide()
	end
end

local function DrawRing(ring, kind, size)
	local data = model[kind]
	ring:SetShown(data ~= nil)
	if not data then
		return
	end
	ring:SetSize(size, size)
	ring.lit:SetSize(size * 1.8, size * 1.8)
	local Ring = UI.CastRing
	local colour = kind == "rep" and FLAT[data.colour] or FLAT.experience
	if kind == "xp" and data.rested > 0 then
		Ring.Sweep(ring.rested, math.min(1, (data.now + data.rested) / data.max), FLAT.rested, 1)
	else
		Ring.Sweep(ring.rested, 0, FLAT.rested, 0)
	end
	Ring.Sweep(ring.fill, shown[kind], (kind == "xp" and fx.level) and { 1, 0.82, 0.35 } or colour, 1)
	ring.lit:SetAlpha(kind == "xp" and fx.level and (fx.level.lit or 0) or 0)
	local full = WordsFull()
	local words = WordsShown()
	ring.small1:ClearAllPoints()
	ring.big:ClearAllPoints()
	if kind == "xp" then
		ring.small1:SetText("Level")
		ring.big:SetText(tostring(data.level))
		local _, right = PB.Words("xp", full)
		local first, second = right:match("^(.-) · (.+)$")
		if full then
			first, second = (PB.Words("xp", true)), right ~= "" and right or nil
		end
		ring.under:SetText(first or right)
		ring.under2:SetText(second or "")
	elseif kind == "rep" then
		ring.small1:SetText(data.standing)
		ring.big:SetText(data.max > 0 and Percent(Share(data)) or "")
		ring.under:SetText(data.name)
		ring.under2:SetText(full and data.max > 0 and ("%s / %s"):format(Number(data.now), Number(data.max)) or "")
	else
		ring.small1:SetText("")
		ring.big:SetText(tostring(data.level))
		ring.under:SetText(full and ("Pet %s / %s"):format(Number(data.now), Number(data.max)) or ("Pet " .. Percent(Share(data))))
		ring.under2:SetText("")
	end
	if ring.small1:GetText() ~= "" then
		ring.small1:SetPoint("BOTTOM", ring, "CENTER", 0, 1)
		ring.big:SetPoint("TOP", ring, "CENTER", 0, 1)
	else
		ring.big:SetPoint("CENTER")
	end
	ring.under:SetShown(words)
	ring.under2:SetShown(words)
	local float = fx.float and fx.float[kind]
	if float then
		ring.float:SetText(float.text)
		ring.float:SetAlpha(float.alpha or 1)
		ring.float:Show()
	else
		ring.float:Hide()
	end
end

local function PlaceRings(size)
	local bar = UI.Bar and UI.Bar.root
	local scale = bar and bar:IsShown() and (bar:GetScale() or 1) or 1
	rings.xp:ClearAllPoints()
	rings.rep:ClearAllPoints()
	rings.pet:ClearAllPoints()
	if bar and bar:IsShown() then
		local half = (bar:GetWidth() or 680) * scale / 2
		local x, y = ns.MiddleOf(bar)
		rings.xp:SetPoint("CENTER", UIParent, "CENTER", x - half - 12 - size / 2, y)
		rings.rep:SetPoint("CENTER", UIParent, "CENTER", x + half + 12 + size / 2, y)
	else
		rings.xp:SetPoint("BOTTOM", UIParent, "BOTTOM", -380, 120)
		rings.rep:SetPoint("BOTTOM", UIParent, "BOTTOM", 380, 120)
	end
	-- (Moved in FamiliarPad Edit Mode, the author 12 Dec 1:54 PM CT: each ring where it was put; the pet's
	-- ring stays beside the experience ring.)
	local at = Set("ringAt") or {}
	for _, kind in ipairs({ "xp", "rep" }) do
		if at[kind] then
			rings[kind]:ClearAllPoints()
			rings[kind]:SetPoint("CENTER", UIParent, "CENTER", at[kind].x or 0, at[kind].y or 0)
		end
	end
	rings.pet:SetPoint("RIGHT", rings.xp, "LEFT", -8, 0)
end

function PB.Place()
	if not root then
		return
	end
	root:ClearAllPoints()
	local at = Set("at")
	local game = rawget(_G, PB.HOLDERS[1])
	local place = OnBar()
	if place then
		root:SetPoint("BOTTOM", place, "BOTTOM", 0, 0)
	elseif at then
		root:SetPoint("CENTER", UIParent, "CENTER", at.x or 0, at.y or 0)
	elseif type(game) == "table" and game.GetCenter and game:GetCenter() then
		-- (Until Edit Mode moves it: where the game's gamepad layout puts its own, the bottom middle.)
		local x, y = ns.MiddleOf(game)
		root:SetPoint("CENTER", UIParent, "CENTER", x, y)
	else
		root:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 6)
	end
	-- (Sized and drawn at once, shown or not, on a spot or off one: the bar's fit may have changed, and a bar
	-- layout left behind must not leave its spot's thin look and width.)
	root:SetSize(PB.Size())
	if root:IsShown() then
		DrawBars()
	end
end

-- The bars' box at their own place (not on a bar layout's spot), from the screen's middle in UIParent's units:
-- x, y, w, h; nil while they don't show as bars or sit on the bar. FamiliarPad's bar keeps clear of it
-- (UI/Bar.lua, Bar.Place), worked out from the settings, so it holds before the bars are laid out.
function PB.OwnBox()
	if not root or Set("style") ~= "bars" or not PB.Shows() or OnBar() or not (model.xp or model.rep or model.pet) then
		return nil
	end
	local w, h = PB.Size()
	local at = Set("at")
	if at then
		return at.x or 0, at.y or 0, w, h
	end
	local game = rawget(_G, PB.HOLDERS[1])
	if type(game) == "table" and game.GetCenter and game:GetCenter() then
		local x, y = ns.MiddleOf(game)
		return x, y, w, h
	end
	return 0, -UIParent:GetHeight() / 2 + 6 + h / 2, w, h
end

-- Place: the bar layout's spot, or its own (Edit Mode's) place.
PB.PLACE_WORDS = { spot = "Button Layout's Spot", own = "Own Place" }
function PB.SetPlace(place)
	ns.db.progress.place = place ~= "spot" and place or nil
	ns.Log("ui", "progress place = %s", tostring(place))
	PB.Place()
	PB.Draw()
end

local Play
function PB.Draw()
	local on = PB.Shows()
	if on and not PB.playing and Set("words") == "change" and wordsUntil > GetTime() then
		Play() -- (Only on Change: the words go 3 s after the change, without a game event to say so)
	end
	local style = Set("style")
	if root then
		local was = root:IsShown()
		root:SetShown(on and style == "bars" and (model.xp or model.rep or model.pet) ~= nil)
		if root:IsShown() then
			DrawBars()
		end
		-- (Shown or gone: FamiliarPad's bar keeps clear of it, Bar.Place.)
		if was ~= root:IsShown() and UI.Bar and UI.Bar.Place then
			UI.Bar.Place()
		end
	end
	if on and style == "rings" then
		MakeRings()
	end
	if rings then
		local size = PB.RING_SIZES[Set("height")] or 56
		if on and style == "rings" then
			PlaceRings(size)
		end
		DrawRing(rings.xp, "xp", size)
		DrawRing(rings.rep, "rep", size)
		DrawRing(rings.pet, "pet", math.floor(size * 0.6 + 0.5))
		for _, ring in pairs(rings) do
			if not (on and style == "rings") then
				ring:Hide()
			end
		end
	end
end

-- Effects ---------------------------------------------------------------------------------------------

local function Busy()
	if fx.level or fx.sweep then
		return true
	end
	for _, list in pairs({ fx.slide, fx.glow, fx.float }) do
		if next(list) then
			return true
		end
	end
	return Set("words") == "change" and wordsUntil > GetTime()
end

local function Tick()
	local now = GetTime()
	for kind, slide in pairs(fx.slide) do
		local part = math.min(1, (now - slide.at) / SLIDE)
		shown[kind] = slide.from + (slide.to - slide.from) * part
		if part >= 1 then
			fx.slide[kind] = nil
		end
	end
	for kind, glow in pairs(fx.glow) do
		local part = (now - glow.at) / GLOW
		glow.alpha = math.max(0, 1 - part)
		if part >= 1 then
			fx.glow[kind] = nil
		end
	end
	for kind, float in pairs(fx.float) do
		local part = (now - float.at) / FLOAT
		float.rise = 10 * math.min(1, part)
		float.alpha = part < 0.75 and 1 or math.max(0, (1 - part) * 4)
		if part >= 1 then
			fx.float[kind] = nil
		end
	end
	if fx.sweep then
		local part = (now - fx.sweep.start) / SWEEP
		fx.sweep.alpha = part < 0.8 and 1 or math.max(0, (1 - part) * 5)
		fx.sweep.pos = math.min(1, part)
		if part >= 1 then
			fx.sweep = nil
		end
	end
	if fx.level then
		local part = (now - fx.level.at) / LEVEL
		fx.level.lit = part < 0.2 and part * 5 or math.max(0, 1 - (part - 0.2) / 0.8)
		if root then
			root.levelText:SetAlpha(part < 0.75 and 1 or math.max(0, (1 - part) * 4))
		end
		if part >= 1 then
			fx.level = nil
			if root then root.levelText:Hide() end
		end
	end
end

local function OnUpdate()
	Tick()
	PB.Draw()
	if not Busy() then
		if root then root:SetScript("OnUpdate", nil) end
		PB.playing = false
		PB.Draw()
	end
end

function Play()
	Make()
	if not PB.playing then
		PB.playing = true
		root:SetScript("OnUpdate", OnUpdate)
	end
end

local function ResetFx()
	fx.slide, fx.glow, fx.float, fx.sweep, fx.level = {}, {}, {}, nil, nil
end
ResetFx()


ns.SafeSlot("level reached")
local function ShowLevel(level)
	if not (Motion() and PB.Shows()) then
		return
	end
	local now = GetTime()
	fx.level = { at = now, level = level, lit = 0 }
	if Set("style") == "bars" then
		fx.sweep = { start = now, pos = 0, alpha = 1 }
	end
	Make()
	local bar = UI.Bar and UI.Bar.root
	root.levelText:ClearAllPoints()
	if bar and bar:IsShown() then
		root.levelText:SetPoint("BOTTOM", bar, "TOP", 0, 8)
	else
		root.levelText:SetPoint("BOTTOM", root, "TOP", 0, 40)
	end
	root.levelText:SetText(("Level %d"):format(level))
	root.levelText:SetAlpha(1)
	root.levelText:Show()
	Play()
end

-- New numbers from the game: what changed, and what plays for it.
local last = {}
function PB.Update(why)
	local before = { xp = model.xp, rep = model.rep, pet = model.pet }
	model.xp, model.rep, model.pet = PB.ReadXP(), PB.ReadRep(), PB.ReadPet()
	local now = GetTime()
	local changed = false
	for _, kind in ipairs({ "xp", "rep", "pet" }) do
		local old, new = before[kind], model[kind]
		local to = Share(new)
		local same = old and new and (kind ~= "rep" or old.id == new.id) and (kind == "rep" or old.level == new.level)
			and (kind ~= "rep" or old.reaction == new.reaction)
		if same and new.now ~= old.now then
			changed = true
		end
		if same and new.now > old.now and Motion() and PB.Shows() then
			local from = shown[kind]
			fx.slide[kind] = { from = from, to = to, at = now }
			fx.glow[kind] = { from = Share(old), to = to, at = now, alpha = 1 }
			local gained = new.now - old.now
			local text = kind == "rep" and ("+%s %s"):format(Number(gained), new.name)
				or (kind == "pet" and ("+%s Pet XP"):format(Number(gained)) or ("+%s XP"):format(Number(gained)))
			fx.float[kind] = { text = text, at = now, rise = 0, alpha = 1 }
		else
			fx.slide[kind], fx.glow[kind] = nil, nil
			shown[kind] = to
		end
		if (old == nil) ~= (new == nil) or not same then
			changed = true
		end
	end
	if changed then
		wordsUntil = now + WORDS_AFTER
	end
	local repId = model.rep and model.rep.id
	if why == "faction" and repId ~= last.repId then
		-- (A newly watched faction: the game replays its holders' own fade-in; play the hold again after it.)
		PB.HoldAgainSoon()
	end
	last.repId = repId
	PB.Draw()
	if Busy() then
		Play()
	end
end

-- The game's bars: held see-through by Immersion's fades while FamiliarPad's show ----------------------

local function HolderName(index)
	local word = rawget(_G, "HUD_EDIT_MODE_STATUS_TRACKING_BAR_LABEL")
	return type(word) == "string" and word:find("%%d") and word:format(index) or ("Status Bar %d"):format(index)
end

function PB.HoldGame()
	local Im = ns.Immersion
	if not Im then
		return
	end
	local on = PB.Shows()
	for index, name in ipairs(PB.HOLDERS) do
		local holder = rawget(_G, name)
		if type(holder) == "table" and holder.GetObjectType then
			if on ~= Im.Held(holder) then
				ns.Log("game", "progress bars: the game's %s %s", name, on and "held see-through" or "let go")
				Im.Hold(holder, on, { key = name, name = HolderName(index) })
			end
		end
	end
end

function PB.HoldAgain()
	local Im = ns.Immersion
	if not (Im and PB.Shows()) then
		return
	end
	for _, name in ipairs(PB.HOLDERS) do
		local holder = rawget(_G, name)
		if type(holder) == "table" and Im.Held(holder) then
			Im.Reassert(holder)
		end
	end
end
function PB.HoldAgainSoon()
	-- (The holders' own fade-in is 0.5 s, statustrackingbar.xml 7295559.)
	life.After(0.6, PB.HoldAgain)
end

-- Immersion Mode's rows for the game's holders fade these bars while they show (spec: the game's stay
-- held). Status Bar 1: experience, the level plate and the pet; Status Bar 2: reputation; both: the plate.
local function StandIn(index)
	return function()
		if not PB.Shows() then
			return nil
		end
		local list = {}
		local parts = ns.db.immersion and ns.db.immersion.parts or {}
		local both = parts[PB.HOLDERS[1]] and parts[PB.HOLDERS[2]]
		if root then
			if both then
				table.insert(list, root)
			elseif index == 1 then
				table.insert(list, root.rows.xp)
				table.insert(list, root.rows.pet)
				table.insert(list, root.medal)
			else
				table.insert(list, root.rows.rep)
			end
		end
		if rings then
			if index == 1 then
				table.insert(list, rings.xp)
				table.insert(list, rings.pet)
			else
				table.insert(list, rings.rep)
			end
		end
		return list
	end
end

-- Everything as the settings say.
-- The plate as Background says.
function PB.Plate()
	local how = PB.BACKGROUNDS[Set("background")] or PB.BACKGROUNDS.dark
	root.plate:SetAlpha(how.plate / 0.67)
	root.shadow:SetAlpha(how.shadow / 0.35)
	for _, line in ipairs(root.edge.lines) do
		line:SetAlpha(how.edge / 0.9)
	end
end

function PB.Apply()
	Make()
	PB.Plate()
	if not PB.Shows() then
		ResetFx()
	end
	PB.Place()
	PB.HoldGame()
	PB.Update()
end

function PB.Frame()
	Make()
	return root
end

-- Hooks on the pointer and the Character window (read only, post-hooks): full numbers while either shows.
local hooked = {}
local function HookPointer()
	for _, name in ipairs({ "pointer", "CharacterFrame" }) do
		local frame = name == "pointer" and ns.Game.Nav() or rawget(_G, name)
		if not hooked[name] and type(frame) == "table" and frame.HookScript then
			hooked[name] = true
			life.HookScript(frame, "OnShow", function() PB.Draw() end)
			life.HookScript(frame, "OnHide", function() PB.Draw() end)
		end
	end
end

-- /fpad check: the art found, the game's holders' alpha and whether they are held.
function PB.CheckLines()
	Make()
	local art, gone = 0, {}
	for _, atlas in pairs(PB.ART) do
		if C_Texture and C_Texture.GetAtlasInfo and not C_Texture.GetAtlasInfo(atlas) then
			table.insert(gone, atlas)
		else
			art = art + 1
		end
	end
	table.sort(gone)
	local holders = {}
	local Im = ns.Immersion
	for index, name in ipairs(PB.HOLDERS) do
		local holder = rawget(_G, name)
		if type(holder) == "table" and holder.GetAlpha then
			table.insert(holders, ("%s alpha %.2f%s"):format(HolderName(index), holder:GetAlpha() or 1,
				Im and Im.Faded(holder) and " (held see-through)" or ""))
		else
			table.insert(holders, HolderName(index) .. " not found")
		end
	end
	local count = 0
	for _ in pairs(PB.ART) do count = count + 1 end
	return {
		("Experience Bar: %s, %s; experience %s, reputation %s, pet %s"):format(
			Set("show") == "padline" and "FamiliarPad Bars" or "The Game's Bars", Set("style") == "rings" and "Rings" or "Bars",
			model.xp and "shown" or "none", model.rep and model.rep.name or "none watched", model.pet and "shown" or "none"),
		("Experience Bar art: %d of %d there%s; the game's bars: %s"):format(art, count,
			#gone > 0 and (" (missing, flat colour: " .. table.concat(gone, ", ") .. ")") or "", table.concat(holders, ", ")),
	}
end

-- Events (only these: spec promise 6).
life.On("PLAYER_XP_UPDATE", function() PB.Update("xp") end)
life.On("UPDATE_EXHAUSTION", function() PB.Update("rested") end)
life.On("UPDATE_FACTION", function() PB.Update("faction") end)
life.On("UNIT_PET_EXPERIENCE", function() PB.Update("pet") end)
life.On("UNIT_PET", function(_, unit) if unit == "player" then PB.Update("pet") end end)
life.On("PLAYER_LEVEL_UP", function(_, level)
	level = tonumber(level) or UnitLevel("player") or 0
	if InCombatLockdown() then
		ns.WhenSafe("level reached", function() ShowLevel(level) end) -- (in a fight it waits for the end)
	else
		ShowLevel(level)
	end
	PB.Update("level")
end)
life.On("PLAYER_ENTERING_WORLD", function()
	HookPointer()
	PB.Apply()
	PB.HoldAgainSoon()
end)
-- (Off: the game's bars let go and as the game has them. On: drawn again, the numbers read again.)
function life.Enable()
	PB.Apply()
end
life.Disable = life.Enable

if ns.Immersion then
	ns.Immersion.StandIn(PB.HOLDERS[1], StandIn(1))
	ns.Immersion.StandIn(PB.HOLDERS[2], StandIn(2))
end

-- FamiliarPad Edit Mode's piece: move it and change its width (and the bars' height).
local function SnapHeight(value)
	local best, gap = 12, math.huge
	for _, entry in ipairs(PB.HEIGHTS) do
		if math.abs(entry[1] - value) < gap then
			best, gap = entry[1], math.abs(entry[1] - value)
		end
	end
	return best
end
ns.OwnPiece({
	id = "progress", name = "Experience Bar",
	InUse = function() return PB.Shows() and Set("style") == "bars" end,
	Frame = function() return Make() end,
	Size = function() return PB.Size() end,
	Get = function()
		Make()
		PB.Place()
		return ns.MiddleOf(root)
	end,
	-- (Moved off the bar layout's spot: its own place from where it is put, with its own width and height.
	-- The bar layout is never touched: nothing copied, nothing marked changed.)
	Set = function(_, x, y)
		ns.db.progress.at = { x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
		if OnBar() then
			ns.db.progress.place = "own"
			ns.Log("ui", "progress place = own (moved in Edit Mode)")
			PB.Place()
			PB.Draw()
		else
			PB.Place()
		end
	end,
	Reset = function()
		ns.db.progress.at, ns.db.progress.width, ns.db.progress.place = nil, ns.defaults.progress.width, nil
		PB.Place()
		PB.Draw()
	end,
	Remember = function()
		return { at = ns.db.progress.at, width = ns.db.progress.width, height = ns.db.progress.height, place = ns.db.progress.place }
	end,
	Restore = function(before)
		ns.db.progress.at, ns.db.progress.width, ns.db.progress.height = before.at, before.width, before.height
		ns.db.progress.place = before.place
		PB.Place()
		PB.Draw()
	end,
	-- (Its own rows in Edit Mode's Settings: Place, while the bar layout in use offers a spot.)
	rows = { { label = "Place", shown = function() return Spot() ~= nil end,
		get = function() return PB.PLACE_WORDS[Set("place")] or Set("place") end,
		change = function() PB.SetPlace(Set("place") == "own" and "spot" or "own") end } },
	dims = {
		step = 4,
		Forget = function() end, -- (its size is FamiliarPad's own: nothing read from the game's layout to forget)
		{ label = "Width", shown = function() return OnBar() == nil end, get = function() return Set("width") end,
			set = function(value)
				ns.db.progress.width = math.max(WIDTH_MIN, math.min(WIDTH_MAX, math.floor(value + 0.5)))
				PB.Draw()
			end },
		{ label = "Height", shown = function() return OnBar() == nil end, get = function() return Set("height") end,
			set = function(value)
				ns.db.progress.height = SnapHeight(value)
				PB.Draw()
			end },
	},
})

-- The rings' pieces (Style: Rings): the experience ring (the pet's rides beside it) and the reputation
-- ring, each moved on its own. Reset To Default puts it back beside FamiliarPad's bar.
local function RingPiece(kind, name)
	local function Draw()
		PB.Draw()
	end
	ns.OwnPiece({
		id = "progress." .. kind, name = name,
		InUse = function() return PB.Shows() and Set("style") == "rings" and model[kind] ~= nil end,
		Frame = function() return MakeRings()[kind] end,
		Size = function()
			local size = PB.RING_SIZES[Set("height")] or 56
			return size, size
		end,
		Get = function()
			MakeRings()
			Draw()
			return ns.MiddleOf(rings[kind])
		end,
		Set = function(_, x, y)
			local at = ns.db.progress.ringAt or {}
			at[kind] = { x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
			ns.db.progress.ringAt = at
			Draw()
		end,
		Reset = function()
			if ns.db.progress.ringAt then
				ns.db.progress.ringAt[kind] = nil
			end
			Draw()
		end,
		Remember = function()
			local at = ns.db.progress.ringAt and ns.db.progress.ringAt[kind]
			return { at = at and { x = at.x, y = at.y } or nil }
		end,
		Restore = function(before)
			local at = ns.db.progress.ringAt or {}
			at[kind] = before.at
			ns.db.progress.ringAt = at
			Draw()
		end,
	})
end
RingPiece("xp", "Experience Ring")
RingPiece("rep", "Reputation Ring")
