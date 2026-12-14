-- Sample nameplates in Live Preview (board NameplateSamples; the author picked "Build as drawn" 12 Dec
-- 5:23 PM CT; 6:10 PM CT: "it doesn't draw it on a real unit, it just draws it regularly, kind of just
-- like a 2D thing"). While Interface › Nameplates or Nameplate details is in Live Preview, two flat
-- sample nameplates show in the middle of the free screen, Enemy above Friendly, each with the game's own
-- line under it ("Previewing - Enemy NPC"). They are FamiliarPad's own frames drawn with the game's
-- nameplate art and made-up values (75% health, a name, a cast): no unit behind them, and none of the
-- game's nameplate or unit frame code runs (docs/facts/nameplates.md: that code on a real unit stops at a
-- secret health value when an add-on runs it). They are laid out with the numbers of the game's own
-- layout code (NamePlateUnitFrameMixin:UpdateAnchors 7271845, the camelot level box 7700647, the cast
-- bar's ApplyStyleAndAnchoring 7350486, the aura item 7152418), so they look like a real plate that isn't
-- your target. They follow the game's settings as they are now: Style
-- and Size (the game's own sizes, NamePlateConstants 7700645 and blizzard_nameplates.lua 1302854), what
-- the health shows, the cast bar's parts, aggro, buffs and debuffs, class colours, Only Show Names,
-- Simplify. The row picked decides what each acts as (an enemy player for enemy player rows, a minion
-- for Minions...), and its line is the game's gold. A kind turned off dims and says so.
-- Not yet seen in the game.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. A widget maker: the scripts it sets run on frames under ns.Layer.)
ns.Part("NameplateSamples")
local UI = ns.UI

local Samples = {}
UI.NameplateSamples = Samples

local GAP = 30 -- between the two samples (the line under the top one is in it)
local WATCH = 22 -- room under the top one's line for Live Preview's Watch line
local DIM = 0.35 -- a kind the game hides now
local HEALTH = 0.75 -- the samples' made-up health
local CAST = 0.6 -- and how far their cast is

-- The game's nameplate art (atlas tables 1.60.1.71346; blizzard_nameplates.xml 1302855 and
-- blizzard_nameplatecastingbar.xml 8037583).
Samples.ART = {
	bar = "UI-HUD-CoolDownManager-Bar", barBack = "UI-HUD-CoolDownManager-Bar-BG",
	castBack = "ui-castingbar-background", castFill = "ui-castingbar-filling-standard", spark = "ui-castingbar-pip",
	important = "ui-hud-nameplates-importantcast", aggro = "UI-HUD-Nameplates-Aggro-Flare", elite = "nameplates-icon-elite-gold",
	deselected = "ui-hud-nameplates-deselected-overlay", level = "ui-hud-nameplates-levelindicator",
	auraMask = "UI-HUD-CoolDownManager-Mask", auraFrame = "UI-HUD-CoolDownManager-IconOverlay",
}
local ART = Samples.ART
local AURA_ICONS = { 135925, 136197, 135894 } -- (made-up buffs and debuffs, as the game's preview shows)
local SPELL_ICON = 135808

-- What each sample acts as (the game's preview's explicit values: NamePlatePreviewMixin, 7406654).
Samples.AS = {
	enemy = { isPlayer = false, isFriend = false },
	enemyPlayer = { isPlayer = true, isFriend = false },
	minion = { isPlayer = false, isFriend = false, isMinion = true },
	minus = { isPlayer = false, isFriend = false, isMinusMob = true },
	aggro = { isPlayer = false, isFriend = false, aggro = true },
	elite = { isPlayer = false, isFriend = false, elite = true },
	friend = { isPlayer = true, isFriend = true },
	friendNpc = { isPlayer = false, isFriend = true },
	friendMinion = { isPlayer = false, isFriend = true, isMinion = true },
}
local TOP = { enemy = true, enemyPlayer = true, minion = true, minus = true, aggro = true, elite = true }
-- Which of the game's settings shows each kind in the world.
local SHOWN_BY = {
	enemy = { "nameplateShowEnemies" }, enemyPlayer = { "nameplateShowEnemies" }, aggro = { "nameplateShowEnemies" },
	elite = { "nameplateShowEnemies" },
	minion = { "nameplateShowEnemies", "nameplateShowEnemyMinions" },
	minus = { "nameplateShowEnemies", "nameplateShowEnemyMinus" },
	friend = { "nameplateShowFriendlyPlayers" },
	friendMinion = { "nameplateShowFriendlyPlayers", "nameplateShowFriendlyPlayerMinions" },
	friendNpc = { "nameplateShowFriendlyNpcs" },
}
Samples.SHOWN_BY = SHOWN_BY

-- The game's sizes (NamePlateConstants, camelot 7700645): Style -> health bar and cast bar heights,
-- name inside or above, spell name inside the cast bar; Size -> scale.
local STYLE = { -- (the game's values: 0 Large, 1 Default, 2 Block, 4 Cast Focus)
	["0"] = { health = 20, cast = 6, nameInside = true, spellInside = false },
	["1"] = { health = 13, cast = 6, nameInside = false, spellInside = false },
	["2"] = { health = 20, cast = 16, nameInside = true, spellInside = true },
	["4"] = { health = 13, cast = 16, nameInside = false, spellInside = true },
}
local SCALE = { 0.75, 1, 1.25, 1.4, 1.6 } -- Small, Medium, Large, Extra Large, Huge (horizontal)
local SCALE_V = { 0.8, 1, 1.25, 1.4, 1.6 }
local WIDTH, INSET, FONT, CAST_FONT, ICON, AURA = 190, 12, 14, 10, 10, 25
local LEVEL_WIDTH, LEVEL_FONT, SPARK_EXTRA, AGGRO = 28, 10, 8, 60
Samples.STYLE, Samples.WIDTH, Samples.INSET = STYLE, WIDTH, INSET

local frame -- the holder, in the middle of the free screen
local state = { top = "enemy", bottom = "friend", marks = false }

local function On(cvar)
	return ns.NameplateSettingExists(cvar) and GetCVar(cvar) == "1"
end
local function Box(cvar, box)
	return ns.NameplateSettingExists(cvar) and ns.GetBox(cvar, box)
end

-- The flat samples need nothing of the game's but its art: always drawable.
function Samples.CanDraw()
	return true
end

local function MakeSample(parent)
	-- s: the plate's content, inset from its sides like the game's (the cast bar's width). s.hb: the
	-- health bar's box (HealthBarsContainer), which leaves room on its right for the level box.
	local s = CreateFrame("Frame", nil, parent)
	s.plate = CreateFrame("Frame", nil, s) -- (the whole nameplate's box, as the game sizes it: quest marks go by it)
	s.hb = CreateFrame("Frame", nil, s)
	s.back = s.hb:CreateTexture(nil, "BACKGROUND")
	s.back:SetAtlas(ART.barBack)
	s.fill = s.hb:CreateTexture(nil, "ARTWORK")
	s.deselected = s.hb:CreateTexture(nil, "OVERLAY")
	s.deselected:SetAtlas(ART.deselected)
	s.aggro = s.hb:CreateTexture(nil, "BACKGROUND", nil, -1)
	s.aggro:SetAtlas(ART.aggro)
	s.name = s.hb:CreateFontString(nil, "OVERLAY", "SystemFont_NamePlate_Outlined")
	s.name:SetWordWrap(false)
	s.health = s.hb:CreateFontString(nil, "OVERLAY", "SystemFont_NamePlate_Outlined")
	s.elite = s.hb:CreateTexture(nil, "OVERLAY")
	s.elite:SetAtlas(ART.elite)
	s.level = s:CreateTexture(nil, "BACKGROUND")
	s.level:SetAtlas(ART.level)
	s.levelText = s:CreateFontString(nil, "OVERLAY", "SystemFont_NamePlateLevel")
	s.castBox = CreateFrame("Frame", nil, s)
	s.castBack = s.castBox:CreateTexture(nil, "BACKGROUND")
	s.castBack:SetAtlas(ART.castBack)
	s.castFill = s.castBox:CreateTexture(nil, "ARTWORK")
	s.spark = s.castBox:CreateTexture(nil, "OVERLAY")
	s.spark:SetAtlas(ART.spark)
	s.important = s.castBox:CreateTexture(nil, "OVERLAY")
	s.important:SetAtlas(ART.important)
	s.castIcon = s.castBox:CreateTexture(nil, "OVERLAY", nil, 1)
	s.castIcon:SetTexture(SPELL_ICON)
	s.spell = s.castBox:CreateFontString(nil, "OVERLAY", "SystemFont_NamePlateCastBar")
	s.target = s.castBox:CreateFontString(nil, "OVERLAY", "SystemFont_NamePlateCastBar")
	s.target:SetJustifyH("RIGHT")
	-- The made-up debuffs: the game's aura item (blizzard_nameplateauras.xml 7152418): the icon in the
	-- cooldown manager's mask, under its icon frame.
	s.auras = {}
	for index, icon in ipairs(AURA_ICONS) do
		local aura = CreateFrame("Frame", nil, s)
		aura.icon = aura:CreateTexture(nil, "ARTWORK")
		aura.icon:SetAllPoints(aura)
		aura.icon:SetTexture(icon)
		if aura.CreateMaskTexture and aura.icon.AddMaskTexture then
			local mask = aura:CreateMaskTexture()
			mask:SetAtlas(ART.auraMask)
			mask:SetAllPoints(aura)
			aura.icon:AddMaskTexture(mask)
		end
		aura.frame = aura:CreateTexture(nil, "OVERLAY")
		aura.frame:SetAtlas(ART.auraFrame)
		aura.frame:SetPoint("TOPLEFT", aura, "TOPLEFT", -6, 5)
		aura.frame:SetPoint("BOTTOMRIGHT", aura, "BOTTOMRIGHT", 6, -5)
		s.auras[index] = aura
	end
	s.caption = UI.Text(parent, "GameFontHighlightSmall", { 1, 1, 1, 1 })
	s.caption:SetWordWrap(false)
	-- (the whole sample, from its auras to the line under it: Live Preview's Watch line hangs under it,
	-- clear of the cast bar; the author's game, 13 Dec, the line sat on the cast bar)
	s.whole = CreateFrame("Frame", nil, parent) -- (placed in numbers by Place: short anchor chains)
	return s
end

local function Make()
	frame = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(frame, "nameplate.samples")
	frame:SetFrameStrata("HIGH")
	frame.top = MakeSample(frame)
	frame.bottom = MakeSample(frame)
	frame.both = CreateFrame("Frame", nil, frame) -- (both samples, for a row that changes both)
	frame:Hide()
end

-- Whether the game shows this kind in the world now.
function Samples.Shown(kind)
	for _, cvar in ipairs(SHOWN_BY[kind] or {}) do
		if ns.NameplateSettingExists(cvar) and GetCVar(cvar) ~= "1" then
			return false
		end
	end
	return true
end

local function Simplified(as)
	local box = as.isMinion and 1 or as.isMinusMob and 2 or (as.isFriend and as.isPlayer) and 3 or (as.isFriend and not as.isPlayer) and 4
	return box and Box("nameplateSimplifiedTypes", box) or false
end

local function PreviewText(as)
	if as.isPlayer then
		return as.isFriend and ns.GameText("UNIT_NAMEPLATES_PREVIEW_FRIENDLY_PLAYER", "Previewing - Friendly Player")
			or ns.GameText("UNIT_NAMEPLATES_PREVIEW_ENEMY_PLAYER", "Previewing - Enemy Player")
	end
	return as.isFriend and ns.GameText("UNIT_NAMEPLATES_PREVIEW_FRIENDLY_NPC", "Previewing - Friendly NPC")
		or ns.GameText("UNIT_NAMEPLATES_PREVIEW_ENEMY_NPC", "Previewing - Enemy NPC")
end

local function ClassColour()
	local _, class = UnitClass("player")
	local colour = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	if colour then
		return colour.r, colour.g, colour.b
	end
end

-- The bar's colour, as the game picks it: class colour for players when the game's Class Color is on,
-- else red for an enemy, blue for a friendly player, green for a friendly NPC.
local function BarColour(as)
	if as.isPlayer and On(as.isFriend and "nameplateShowFriendlyClassColor" or "nameplateShowClassColor") then
		local r, g, b = ClassColour()
		if r then
			return r, g, b
		end
	end
	if not as.isFriend then
		-- (an enemy player takes the game's other health colour where its game rule is on: 7557040)
		local rules, rule = C_GameRules, Enum.GameRule and Enum.GameRule.PlayerNameplateAlternateHealthColor
		local other = _G.PLAYER_NAMEPLATE_ALTERNATE_HEALTH_COLOR
		if as.isPlayer and rule and rules and rules.IsGameRuleActive and rules.IsGameRuleActive(rule) and type(other) == "table" then
			return other.r, other.g, other.b
		end
		return 1, 0, 0
	end
	if as.isPlayer then
		return 0, 0, 1
	end
	return 0, 1, 0
end

-- Whether the game would show the made-up auras on this kind (its aura settings).
local function AurasShown(as)
	if as.isFriend then
		return as.isPlayer and (Box("nameplateFriendlyPlayerAuraDisplay", 1) or Box("nameplateFriendlyPlayerAuraDisplay", 2))
	end
	local cvar = as.isPlayer and "nameplateEnemyPlayerAuraDisplay" or "nameplateEnemyNpcAuraDisplay"
	return Box(cvar, 1) or Box(cvar, 2) or Box(cvar, 3)
end

local function Colour(name, r, g, b)
	local colour = _G[name]
	if type(colour) == "table" and colour.r then
		return colour.r, colour.g, colour.b
	end
	return r, g, b
end

-- The level box's number colour, as CompactUnitFrame_UpdatePlayerLevelDiff (7557040) picks it: the
-- difficulty colour for a unit you can attack (the samples are your level: Fair), else Non-Attackable.
local function LevelColour(as)
	if as.isFriend then
		return Colour("UNIT_LEVEL_NON_ATTACKABLE", 0.3, 0.5, 1)
	end
	return Colour("FAIR_DIFFICULTY_COLOR", 1, 0.82, 0)
end

-- Laid out the way the game's own code lays out a nameplate (NamePlateUnitFrameMixin:UpdateAnchors and
-- ApplyFrameOptions 7271845, NamePlateCastingBarMixin:ApplyStyleAndAnchoring 7350486, the driver's
-- UpdateNamePlateOptions 1302854, Forever's camelot overrides 8415609), with its numbers.
local function Draw(s, kind, picked, withCast)
	local as = Samples.AS[kind] or Samples.AS.enemy
	local style = STYLE[GetCVar("nameplateStyle") or "1"] or STYLE["1"]
	local size = math.max(1, math.min(5, tonumber(GetCVar("nameplateSize")) or 2))
	local h, v = SCALE[size], SCALE_V[size]
	local simple = Simplified(as)
	if simple then
		h, v = h * 0.6, v * 0.6
	end
	local c = v -- (the game's classification scale is the vertical one at every Size)
	local onlyName = as.isFriend and as.isPlayer and On("nameplateShowOnlyNameForFriendlyPlayerUnits")
	local inset = INSET * h
	local width = WIDTH * h - 2 * inset
	local bar = style.health * v
	local font = FONT * v
	local castFont = CAST_FONT * v
	local castHeight = style.cast * v
	local iconSize = ICON * v
	local castShown = withCast and not onlyName and not simple
	-- The cast bar's box: the bar alone when the spell name is inside it, else the bar over the icon row.
	local castBox = style.spellInside and castHeight or (castHeight + iconSize)
	local castGap = 2 * v -- castBarToHealthBarSpacing
	s:SetSize(width, bar)

	-- The level box right of the health bar (camelot NameplateLevelFrame 7700647): shown for all but a
	-- friendly player shown by name only. The health bar gives up its width plus the 5 between.
	local levelShown = not onlyName and not simple
	local levelWidth = LEVEL_WIDTH * c
	s.hb:ClearAllPoints()
	s.hb:SetPoint("TOPLEFT", s, "TOPLEFT")
	s.hb:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", levelShown and -(levelWidth + 5) or 0, 0)
	local hbWidth = width - (levelShown and (levelWidth + 5) or 0)
	s.hb:SetSize(hbWidth, bar)
	s.level:ClearAllPoints()
	s.level:SetPoint("TOPLEFT", s.hb, "TOPRIGHT", 5, 3)
	s.level:SetPoint("BOTTOMLEFT", s.hb, "BOTTOMRIGHT", 5, -2)
	s.level:SetWidth(levelWidth)
	s.level:SetShown(levelShown)
	s.levelText:SetText(tostring((UnitLevel and UnitLevel("player")) or 1))
	s.levelText:SetTextHeight(math.max(6, LEVEL_FONT * v))
	s.levelText:SetTextColor(LevelColour(as))
	s.levelText:ClearAllPoints()
	s.levelText:SetPoint("CENTER", s.level, "CENTER")
	s.levelText:SetShown(levelShown)

	-- The health bar: the game's bar art, cut at the made-up health, in the game's colour; its
	-- background reaches 2 left, 3 up, 6 right and 6 down; a plate that isn't your target is darkened by
	-- the game's deselected overlay (NamePlateHealthBarMixin:UpdateSelectionBorder 7271843).
	s.back:ClearAllPoints()
	s.back:SetPoint("TOPLEFT", s.hb, "TOPLEFT", -2, 3)
	s.back:SetPoint("BOTTOMRIGHT", s.hb, "BOTTOMRIGHT", 6, -6)
	UI.CropAtlas(s.fill, s.hb, ART.bar, HEALTH)
	s.fill:SetVertexColor(BarColour(as))
	s.deselected:ClearAllPoints()
	s.deselected:SetPoint("TOPLEFT", s.hb, "TOPLEFT", 0, 1)
	s.deselected:SetPoint("BOTTOMRIGHT", s.hb, "BOTTOMRIGHT", 0, -1)
	for _, part in ipairs({ s.back, s.fill, s.deselected }) do
		part:SetShown(not onlyName)
	end

	-- What the health shows (Nameplate Information), inside the bar at its right: the percentage
	-- rightmost, the value left of it.
	local words = {}
	if Box("nameplateInfoDisplay", 2) then
		table.insert(words, "7,500")
	end
	if Box("nameplateInfoDisplay", 1) then
		table.insert(words, ("%d%%"):format(HEALTH * 100))
	end
	s.health:SetText(table.concat(words, " "))
	s.health:SetTextHeight(math.max(6, font))
	s.health:ClearAllPoints()
	s.health:SetPoint("RIGHT", s.hb, "RIGHT", -4, 0)
	s.health:SetShown(#words > 0 and not onlyName and not simple)

	-- The name, in the game's outlined nameplate font at the bar's font height: inside the bar at its
	-- left (Large, Block), else above it, centred, out to the level box's right edge (Default, Cast
	-- Focus). Only Show Names: centred on the bar's place.
	s.name:SetText(ns.GameText("UNIT_NAMEPLATES_TARGET_NAME_PREVIEW", "Target Name"))
	s.name:SetTextHeight(math.max(6, font))
	s.name:ClearAllPoints()
	if onlyName then
		s.name:SetJustifyH("CENTER")
		if style.nameInside then
			s.name:SetPoint("LEFT", s.hb, "LEFT", 4, 0)
			s.name:SetPoint("RIGHT", s.hb, "RIGHT", -4, 0)
		else
			s.name:SetPoint("BOTTOMLEFT", s.hb, "TOPLEFT", 4, 2)
			s.name:SetPoint("BOTTOMRIGHT", s.hb, "TOPRIGHT", -4, 2)
		end
	elseif style.nameInside then
		s.name:SetJustifyH("LEFT")
		s.name:SetPoint("LEFT", s.hb, "LEFT", 4, 0)
		if s.health:IsShown() then
			s.name:SetPoint("RIGHT", s.health, "LEFT", -2, 0)
		else
			s.name:SetPoint("RIGHT", s.hb, "RIGHT", -4, 0)
		end
	else
		s.name:SetJustifyH("CENTER")
		s.name:SetPoint("BOTTOMLEFT", s.hb, "TOPLEFT", 0, 2 * v)
		s.name:SetPoint("RIGHT", levelShown and s.level or s.hb, "RIGHT", 0, 0)
	end
	local r, g, b = 1, 1, 1
	if as.isFriend and as.isPlayer and On("nameplateUseClassColorForFriendlyPlayerUnitNames") then
		r, g, b = ClassColour()
	end
	s.name:SetTextColor(r or 1, g or 1, b or 1)
	s.name:SetShown(not simple)

	-- Rarity: the game's elite dragon left of the bar (its classification frame, 20 x 20 at the
	-- classification scale, against the bar's left with no raid mark).
	s.elite:SetSize(20 * c, 20 * c)
	s.elite:ClearAllPoints()
	s.elite:SetPoint("RIGHT", s.hb, "LEFT", 0, 0)
	s.elite:SetShown(as.elite and Box("nameplateInfoDisplay", 3) and not onlyName or false)

	-- Aggro: the game's flare standing on the bar's top edge when the aggro display flashes or builds.
	s.aggro:ClearAllPoints()
	s.aggro:SetPoint("BOTTOMLEFT", s.hb, "TOPLEFT", 0, 0)
	s.aggro:SetPoint("BOTTOMRIGHT", s.hb, "TOPRIGHT", 0, 0)
	s.aggro:SetHeight(AGGRO * (size == 1 and 1 or v)) -- (the atlas's 60, at the Size's aggro scale)
	local tr, tg, tb = 1, 0, 0 -- (threat status 3, tanking: what the game colours it then)
	if GetThreatStatusColor then
		tr, tg, tb = GetThreatStatusColor(3)
	end
	s.aggro:SetVertexColor(tr or 1, tg or 0, tb or 0)
	s.aggro:SetShown(as.aggro and (Box("nameplateThreatDisplay", 1) or Box("nameplateThreatDisplay", 2)) or false)
	if as.aggro and Box("nameplateThreatDisplay", 3) then
		s.fill:SetVertexColor(1, 0.6, 0) -- (Health Bar Color: the bar takes aggro's colour)
	end

	-- Debuffs: the game's aura items, AURA x AURA at Buff/Debuff Scale and Size, side by side from the
	-- bar's left, Debuff Padding above the bar (name inside) or above the name.
	local auraSize = AURA * (tonumber(GetCVar("nameplateAuraScale")) or 1) * h
	local padding = tonumber(GetCVar("nameplateDebuffPadding")) or 0
	local showAuras = AurasShown(as) and not onlyName and not simple
	local above = (style.nameInside and 0) or (font + 2 * v)
	for index, aura in ipairs(s.auras) do
		aura:SetSize(auraSize, auraSize)
		aura:ClearAllPoints()
		aura:SetPoint("BOTTOMLEFT", s.hb, "TOPLEFT", (index - 1) * auraSize, padding + above)
		aura:SetShown(showAuras or false)
	end

	-- The cast bar under the health bar (the enemy sample). Spell name inside (Block, Cast Focus): the
	-- bar fills its box, the icon at its left, the name right of the icon. Else the icon sits at the
	-- box's bottom left, the bar above it, the name right of the icon under the bar.
	s.castBox:ClearAllPoints()
	s.castBox:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 0, -castGap)
	s.castBox:SetPoint("TOPRIGHT", s, "BOTTOMRIGHT", 0, -castGap)
	s.castBox:SetHeight(castBox)
	s.castBox:SetWidth(width)
	s.castIcon:SetSize(iconSize, iconSize)
	s.castIcon:ClearAllPoints()
	s.castBack:ClearAllPoints()
	if style.spellInside then
		s.castBack:SetPoint("TOPLEFT", s.castBox, "TOPLEFT", 1, 0)
		s.castBack:SetPoint("BOTTOMRIGHT", s.castBox, "BOTTOMRIGHT", -1, 0)
		s.castIcon:SetPoint("LEFT", s.castBox, "LEFT", 0, 0)
	else
		s.castBack:SetPoint("TOPLEFT", s.castBox, "TOPLEFT", 1, 0)
		s.castBack:SetPoint("TOPRIGHT", s.castBox, "TOPRIGHT", -1, 0)
		s.castBack:SetHeight(castHeight)
		s.castIcon:SetPoint("BOTTOMLEFT", s.castBox, "BOTTOMLEFT", 0, 0)
	end
	s.castFill.holder = s.castFill.holder or CreateFrame("Frame", nil, s.castBox)
	local fillBox = s.castFill.holder
	fillBox:ClearAllPoints()
	fillBox:SetPoint("TOPLEFT", s.castBox, "TOPLEFT", 0, 0)
	fillBox:SetPoint("TOPRIGHT", s.castBox, "TOPRIGHT", 0, 0)
	fillBox:SetHeight(castHeight)
	fillBox:SetWidth(width)
	local share = CAST
	UI.CropAtlas(s.castFill, fillBox, ART.castFill, share)
	s.spark:SetSize(4, castHeight + SPARK_EXTRA)
	s.spark:ClearAllPoints()
	s.spark:SetPoint("CENTER", fillBox, "LEFT", width * share, 0)
	s.important:ClearAllPoints()
	local wide = size < 2 and 20 or 26
	s.important:SetPoint("TOPLEFT", fillBox, "TOPLEFT", -wide, 3)
	s.important:SetPoint("BOTTOMRIGHT", fillBox, "BOTTOMRIGHT", wide - (size < 2 and 0 or 1), -3)
	local iconShown = castShown and Box("nameplateCastBarDisplay", 2) or false
	s.spell:SetText(ns.GameText("UNIT_NAMEPLATES_SPELL_NAME_PREVIEW", "Spell Name"))
	s.spell:SetTextHeight(math.max(6, castFont))
	s.spell:ClearAllPoints()
	s.spell:SetPoint("LEFT", s.castIcon, "RIGHT", 2, 0)
	s.target:SetText(ns.GameText("UNIT_NAMEPLATES_TARGET_NAME_PREVIEW", "Target Name"))
	s.target:SetTextHeight(math.max(6, castFont))
	s.target:ClearAllPoints()
	s.target:SetPoint("LEFT", s.spell, "RIGHT", 2, 0)
	s.target:SetPoint("RIGHT", s.castBox, "RIGHT", -4, 0)
	for _, part in ipairs({ s.castBack, s.castFill, s.spark }) do
		part:SetShown(castShown or false)
	end
	s.castBox:SetShown(castShown or false)
	s.important:SetShown(castShown and Box("nameplateCastBarDisplay", 4) or false)
	-- (a hidden icon still holds its place, as the game's does: the name keeps its spot)
	s.castIcon:SetAlpha(iconShown and 1 or 0)
	s.castIcon:SetShown(castShown or false)
	s.spell:SetShown(castShown and Box("nameplateCastBarDisplay", 1) or false)
	s.target:SetShown(castShown and Box("nameplateCastBarDisplay", 3) or false)
	s.castHeight = castShown and (castGap + castBox) or 0

	-- The whole plate's box, as the driver sizes it (GetNamePlateWidth / GetNamePlateHeight, 1302854),
	-- laid from the bottom up: the cast bar's box (kept even with no cast), the health bar, the name if
	-- above, Debuff Padding, a row of auras.
	local plateHeight = AURA * (tonumber(GetCVar("nameplateAuraScale")) or 1) * h + padding
		+ (style.nameInside and 0 or font) + bar + castHeight + (style.spellInside and 0 or castFont)
	s.plate:ClearAllPoints()
	s.plate:SetPoint("BOTTOMLEFT", s, "BOTTOMLEFT", -inset, -(castGap + castBox))
	s.plate:SetSize(WIDTH * h, plateHeight)
	-- (the whole sample from its plate's top to the line under it, from the bar's top-left)
	s.box = { left = -inset, top = plateHeight - (bar + castGap + castBox), width = WIDTH * h,
		bottom = -(bar + s.castHeight + 6 + 14) }
	s.above = (showAuras and (auraSize + padding) or 0) + ((style.nameInside and not onlyName) and 0 or (font + 2 * v))

	-- Off in the world: dimmed, and said.
	local shown = Samples.Shown(kind)
	s:SetAlpha(shown and 1 or DIM)
	s.caption:SetText(PreviewText(as) .. (shown and "" or " · Off: the game hides these"))
	s.caption:SetAlpha(shown and 1 or 0.8)
	if picked then
		s.caption:SetTextColor(1, 0.82, 0, 1) -- (the game's gold: the one the row changes)
	else
		s.caption:SetTextColor(1, 1, 1, 1)
	end
	s.caption:ClearAllPoints()
	s.caption:SetPoint("TOP", s, "BOTTOM", 0, -(s.castHeight + 6))
	s.picked = picked
	s.kind = kind
end

-- The middle of the screen the docked window leaves free, a little above the middle.
local function Place()
	local dock = UI.DockBox and UI.DockBox()
	local wide, tall = UIParent:GetWidth(), UIParent:GetHeight()
	local left, right = 0, wide
	if dock then
		if dock.left <= 0 then
			left = dock.right
		else
			right = dock.left
		end
	end
	frame:SetSize(frame.top:GetWidth(), 10)
	frame:ClearAllPoints()
	frame:SetPoint("TOP", UIParent, "TOPLEFT", (left + right) / 2, -tall * 0.2)
	-- (Everything placed in numbers from the holder: chains of anchors cost the layout check dearly.)
	local top, bottom = frame.top, frame.bottom
	local topWidth, bar = top:GetWidth(), top:GetHeight()
	local bottomX = (topWidth - bottom:GetWidth()) / 2
	local bottomY = -(bar + top.castHeight + GAP + WATCH + (bottom.above or 0))
	top:ClearAllPoints()
	top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	bottom:ClearAllPoints()
	bottom:SetPoint("TOPLEFT", frame, "TOPLEFT", bottomX, bottomY)
	local function Whole(s, x, y)
		local box = s.box or { left = 0, top = 0, width = s:GetWidth(), bottom = -s:GetHeight() }
		s.whole:ClearAllPoints()
		s.whole:SetPoint("TOPLEFT", frame, "TOPLEFT", x + box.left, y + box.top)
		s.whole:SetSize(box.width, box.top - box.bottom)
		return x + box.left, y + box.top, box.width, y + box.bottom
	end
	local x1, y1, w1 = Whole(top, 0, 0)
	local x2, _, w2, y2 = Whole(bottom, bottomX, bottomY)
	frame.both:ClearAllPoints()
	frame.both:SetPoint("TOPLEFT", frame, "TOPLEFT", math.min(x1, x2), y1)
	frame.both:SetSize(math.max(x1 + w1, x2 + w2) - math.min(x1, x2), y1 - y2)
end

local function SampleMarks()
	if not ns.PlaceQuestMarks then
		return
	end
	local settings = ns.db.questMarks
	local marks = (state.marks and settings.show) and { { "kill", "5/12" }, { "item", "2/8" } } or {}
	ns.PlaceQuestMarks(frame.top.plate, marks)
end

-- Draws both samples as the game's settings are now.
function Samples.Update()
	if not (frame and frame:IsShown()) then
		return
	end
	local ok, problem = pcall(function()
		Draw(frame.top, state.top, state.picked == "top" or state.picked == "both", true)
		Draw(frame.bottom, state.bottom, state.picked == "bottom" or state.picked == "both", false)
		Place()
		SampleMarks()
	end)
	if not ok then
		ns.Log("error", "nameplate samples: %s", tostring(problem))
	end
end

-- Shown for a live nameplates page (row: the row picked, or nil to hide them).
function Samples.Show(row)
	if not row then
		if frame then
			frame:Hide()
		end
		return
	end
	if not frame then
		Make()
	end
	local kind = row.sample
	state.top = (kind and TOP[kind]) and kind or "enemy"
	state.bottom = (kind and not TOP[kind] and Samples.AS[kind]) and kind or "friend"
	state.marks = row.sampleMarks and true or false
	state.picked = row.noSample and nil or (not kind or kind == "both") and "both" or TOP[kind] and "top" or "bottom"
	frame:Show()
	Samples.Update()
end

-- The sample a row changes, and its name.
function Samples.Watch(row)
	if not (frame and frame:IsShown() and row) or row.noSample then
		return nil
	end
	local kind = row.sample
	if kind == "both" or not kind then
		return frame.both, "the sample nameplates"
	end
	if TOP[kind] then
		return frame.top.whole, "the enemy sample"
	end
	return frame.bottom.whole, "the friendly sample"
end

function Samples.Frame()
	return frame
end
