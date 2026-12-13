-- Sample nameplates in Live Preview (board NameplateSamples; the author picked "Build as drawn" 12 Dec
-- 5:23 PM CT). While Interface › Nameplates or Nameplate details is in Live Preview, two sample
-- nameplates show in the middle of the free screen, Enemy above Friendly, each with the game's own line
-- under it ("Previewing - Enemy NPC"). The row picked decides what each acts as (an enemy player for
-- enemy player rows, a minion for Minions...), and the Watch mark rings the one it changes. A row that
-- turns a kind off dims its sample and says so. Before and Now take turns on them as on every live page.
--
-- How the game does it (its Options › Nameplates preview, blizzard_settingsdefinitions_frame/
-- nameplates.lua 7406654 and .xml 7406653, NamePlatePreviewMixin; File): a frame of its own, given the
-- game's nameplate base mixin and the game's NamePlateUnitFrameTemplate, shown for the unit "player" and
-- told by SetExplicitValues to act as a friend or enemy, player or NPC. The game's own nameplate code
-- then draws it at the player's Style and Size, with every setting, exactly as the real ones.
-- FamiliarPad does the same on frames of its own: the base mixin's Init is given FamiliarPad's own
-- driver (below), so the unit frame comes from FamiliarPad's CreateFrame, never from the game's pool,
-- and nothing is ever registered with NamePlateDriverFrame (its RegisterScriptNamePlate is not called):
-- the game's own nameplates and their tables are untouched. The driver's sizes are only read.
-- If the game's nameplate code isn't there, or anything fails, the samples stay away and the rows
-- say where to look, as before. Not yet seen in the game.

local _, ns = ...
local UI = ns.UI

local Samples = {}
UI.NameplateSamples = Samples

local GAP = 56 -- between the two samples (their lines under them included)
local DIM = 0.35 -- a kind the game hides now

-- What each sample acts as (the values the game's preview uses: NamePlatePreviewMixin's Toggle...).
Samples.AS = {
	enemy = { isPlayer = false, isFriend = false },
	enemyPlayer = { isPlayer = true, isFriend = false },
	minion = { isPlayer = false, isFriend = false, isMinion = true },
	minus = { isPlayer = false, isFriend = false, isMinusMob = true },
	aggro = { isPlayer = false, isFriend = false, threatSituation = 3, aggroFlash = true },
	elite = { isPlayer = false, isFriend = false, classification = "elite" },
	friend = { isPlayer = true, isFriend = true },
	friendNpc = { isPlayer = false, isFriend = true },
	friendMinion = { isPlayer = false, isFriend = true, isMinion = true },
}
-- Which sample each kind is, and which of the game's settings shows that kind in the world.
local TOP = { enemy = true, enemyPlayer = true, minion = true, minus = true, aggro = true, elite = true }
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

local frame -- the holder, in the middle of the free screen
local made -- false once making them failed
local state = { top = "enemy", bottom = "friend", marks = false }

local function Try(what, fn, ...)
	local ok, a, b = pcall(fn, ...)
	if not ok then
		ns.Log("error", "nameplate samples %s: %s", what, tostring(a))
		return nil
	end
	return a, b
end

-- Whether the game's nameplate code is there to draw them.
-- OFF (the author's game, 12 Dec 6:09 PM CT): the game's nameplate code run from FamiliarPad on the
-- unit "player" stopped at once: TextStatusBar.lua:110 "attempt to compare a secret number value
-- (execution tainted by 'FamiliarPad')", from SetUnit -> CompactUnitFrame_UpdateHealth. A unit's
-- health is a secret value to add-on code. Never run the game's unit frame code on a real unit.
Samples.GAME_CODE = false
function Samples.CanDraw()
	return Samples.GAME_CODE and made ~= false and _G.NamePlateBaseMixin ~= nil and _G.NamePlateDriverFrame ~= nil and _G.Mixin ~= nil
end

-- FamiliarPad's own driver for its samples: the game's base mixin asks it for a unit frame and tells
-- it of a size change. Its unit frames are FamiliarPad's own, made once and kept.
local driver = {}
function driver.AcquireUnitFrame(_, base)
	if not base.ownUnitFrame then
		base.ownUnitFrame = CreateFrame("Button", nil, base, "NamePlateUnitFrameTemplate")
	end
	base.ownUnitFrame:Show()
	return base.ownUnitFrame
end
function driver.ReleaseUnitFrame(_, base)
	if base.ownUnitFrame then
		base.ownUnitFrame:Hide()
	end
end
function driver.OnNamePlateResized() end

-- The game's size for a nameplate at the player's Style and Size (read from the game's driver).
local function Size()
	local game = _G.NamePlateDriverFrame
	local registry = _G.CVarCallbackRegistry
	local style = registry and registry.GetCVarNumberOrDefault and registry:GetCVarNumberOrDefault("nameplateStyle")
		or tonumber(GetCVar("nameplateStyle")) or 1
	local scale = game:GetNamePlateScale(style)
	return game:GetNamePlateWidth(style, scale), game:GetNamePlateHeight(style, scale)
end

local function PreviewText(unitFrame)
	local player = unitFrame.IsPlayer and unitFrame:IsPlayer()
	local friend = unitFrame.IsFriend and unitFrame:IsFriend()
	if player then
		return friend and ns.GameText("UNIT_NAMEPLATES_PREVIEW_FRIENDLY_PLAYER", "Previewing - Friendly Player")
			or ns.GameText("UNIT_NAMEPLATES_PREVIEW_ENEMY_PLAYER", "Previewing - Enemy Player")
	end
	return friend and ns.GameText("UNIT_NAMEPLATES_PREVIEW_FRIENDLY_NPC", "Previewing - Friendly NPC")
		or ns.GameText("UNIT_NAMEPLATES_PREVIEW_ENEMY_NPC", "Previewing - Enemy NPC")
end

-- The name the game's preview shows ("Target Name"), white, red with the Legacy look, or the class
-- colour when the game colours names by class (the game's own preview's rule).
local function NameOverride(unitFrame)
	if not unitFrame.name then
		return true
	end
	unitFrame.name:SetText(ns.GameText("UNIT_NAMEPLATES_TARGET_NAME_PREVIEW", "Target Name"))
	unitFrame.name:SetShown(not (unitFrame.IsSimplified and unitFrame:IsSimplified()))
	local legacy = Enum and Enum.NamePlateStyle and Enum.NamePlateStyle.Legacy
	if unitFrame.colorNameWithClassColor then
		local _, class = UnitClass("player")
		local colour = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
		if colour then
			unitFrame.name:SetVertexColor(colour.r, colour.g, colour.b)
		end
	elseif legacy and tonumber(GetCVar("nameplateStyle")) == legacy then
		unitFrame.name:SetVertexColor(1, 0, 0)
	else
		unitFrame.name:SetVertexColor(1, 1, 1)
	end
	return true
end

-- A few made-up buffs and debuffs, so the aura settings show (as the game's preview does).
local AURA_ICONS = { 135925, 136197, 135894, 136207, 135953, 132090 }
local function SampleAuras(unitFrame)
	local auras = unitFrame.AurasFrame
	if not auras then
		return
	end
	auras.explicitAurasFrameShown = true
	auras.explicitPlayerAurasSetting = false
	if auras.SetActive then
		auras:SetActive(false)
	end
	local list = TableUtil and TableUtil.CreatePriorityTable and AuraUtil and AuraUtil.DefaultAuraCompare
		and TableUtil.CreatePriorityTable(AuraUtil.DefaultAuraCompare, TableUtil.Constants.AssociativePriorityTable) or {}
	for index, icon in ipairs(AURA_ICONS) do
		list[index] = { auraInstanceID = index, sourceUnit = "player", applications = 1, expirationTime = 0, duration = 10, icon = icon }
	end
	auras.explicitAuraList = list
	if auras.RefreshExplicitAuras then
		auras:RefreshExplicitAuras()
	end
end

local function MakeSample(parent, enemy)
	local base = CreateFrame("Button", nil, parent, "NamePlateScriptBaseTemplate")
	_G.Mixin(base, _G.NamePlateBaseMixin)
	base:Init("NamePlateUnitFrameTemplate", driver)
	base.explicitUnitToken = "player"
	base.explicitEnemyFrameOptions = enemy
	base:AcquireUnitFrame()
	base:SetUnit("player")
	local unitFrame = base.UnitFrame
	unitFrame.UpdateNameOverride = NameOverride
	Try("auras", SampleAuras, unitFrame)
	base.caption = UI.Text(parent, "GameFontHighlightSmall", { 1, 1, 1, 1 })
	base.caption:SetPoint("TOP", base, "BOTTOM", 0, -4)
	base.caption:SetWordWrap(false)
	return base
end

local function Make()
	frame = CreateFrame("Frame", nil, UIParent)
	UI.Name(frame, "nameplate.samples")
	frame:SetFrameStrata("HIGH")
	frame.top = MakeSample(frame, true)
	frame.bottom = MakeSample(frame, false)
	frame:Hide()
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
	local w, h = Size()
	frame:SetSize(w, 2 * h + GAP)
	frame:ClearAllPoints()
	frame:SetPoint("TOP", UIParent, "TOPLEFT", (left + right) / 2, -tall * 0.14)
	for _, base in ipairs({ frame.top, frame.bottom }) do
		base:SetSize(w, h)
	end
	frame.top:ClearAllPoints()
	frame.top:SetPoint("TOP", frame, "TOP", 0, 0)
	frame.bottom:ClearAllPoints()
	frame.bottom:SetPoint("TOP", frame.top, "BOTTOM", 0, -GAP)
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

-- The sample the row picked changes: its line under it in gold, the other's white (so it reads with
-- or without Live Preview's Watch mark).
local GOLD, WHITE = { 1, 0.82, 0, 1 }, { 1, 1, 1, 1 }
local function Act(base, kind, picked)
	local values = {}
	for key, value in pairs(Samples.AS[kind] or {}) do
		values[key] = value
	end
	base.explicitEnemyFrameOptions = not values.isFriend
	base:ApplyFrameOptions()
	base.UnitFrame:SetExplicitValues(values)
	local shown = Samples.Shown(kind)
	base:SetAlpha(shown and 1 or DIM)
	base.caption:SetText(PreviewText(base.UnitFrame) .. (shown and "" or " · Off: the game hides these"))
	base.caption:SetAlpha(shown and 1 or 0.8)
	local colour = picked and GOLD or WHITE
	base.caption:SetTextColor(colour[1], colour[2], colour[3], colour[4])
	base.picked = picked
end

local function SampleMarks()
	if not (ns.PlaceQuestMarks and frame) then
		return
	end
	local settings = ns.db.questMarks
	local marks = (state.marks and settings.show) and { { "kill", "5/12" }, { "item", "2/8" } } or {}
	ns.PlaceQuestMarks(frame.top, marks)
end

-- Draws both samples as the game's settings are now.
function Samples.Update()
	if not (frame and frame:IsShown()) then
		return
	end
	Try("place", Place)
	Try("top", Act, frame.top, state.top, state.picked == "top" or state.picked == "both")
	Try("bottom", Act, frame.bottom, state.bottom, state.picked == "bottom" or state.picked == "both")
	Try("marks", SampleMarks)
end

-- Shown for a live nameplates page (row: the row picked, or nil to hide them).
function Samples.Show(row)
	if not row then
		if frame then
			frame:Hide()
			-- (Let the unit go, as the game's preview does on hide: its unit frame stops listening for
			-- the player's auras and the game's settings until shown again.)
			for _, base in ipairs({ frame.top, frame.bottom }) do
				if base.unitToken then
					Try("clear", base.ClearUnit, base)
				end
			end
		end
		return
	end
	if not Samples.CanDraw() then
		return
	end
	if not frame then
		local ok = Try("make", Make)
		if ok == nil and not frame then
			made = false
			return
		end
		if not (frame and frame.top and frame.bottom and frame.top.UnitFrame) then
			made = false
			frame = nil
			ns.Log("error", "nameplate samples: the game's nameplate code made no unit frame")
			return
		end
	end
	local kind = row.sample
	state.top = (kind and TOP[kind]) and kind or "enemy"
	state.bottom = (kind and not TOP[kind] and Samples.AS[kind]) and kind or "friend"
	state.marks = row.sampleMarks and true or false
	state.picked = row.noSample and nil or (not kind or kind == "both") and "both" or TOP[kind] and "top" or "bottom"
	for _, base in ipairs({ frame.top, frame.bottom }) do
		if not base.unitToken then
			Try("unit", base.SetUnit, base, "player")
			Try("auras", SampleAuras, base.UnitFrame)
		end
	end
	frame:Show()
	Samples.Update()
	-- (The game updates its nameplate options when a setting changes: once more on the next frame, so the
	-- samples are drawn with them.)
	C_Timer.After(0, Samples.Update)
end

-- Plays the row's part again (a cast for the cast bar rows, as the game's preview does).
function Samples.Play(row)
	if not (frame and frame:IsShown()) then
		return
	end
	Samples.Update()
	if row and row.sampleCast then
		local castBar = frame.top.UnitFrame.CastBarsContainer and frame.top.UnitFrame.CastBarsContainer.castBar
		if castBar and castBar.SimulateCast then
			Try("cast", castBar.SimulateCast, castBar, {
				barType = "standard", iconTexture = 135808,
				spellName = ns.GameText("UNIT_NAMEPLATES_SPELL_NAME_PREVIEW", "Spell Name"),
				targetName = ns.GameText("UNIT_NAMEPLATES_TARGET_NAME_PREVIEW", "Target Name"),
				isImportantSpell = true, isSpellTarget = true, castTime = 1.4, -- (replayed each 1.5 s turn)
			})
		end
	end
end

-- The sample a row changes, and its name for the Watch mark.
function Samples.Watch(row)
	if not (frame and frame:IsShown() and row) or row.noSample then
		return nil
	end
	local kind = row.sample
	if kind == "both" or not kind then
		return frame, "the sample nameplates"
	end
	if TOP[kind] then
		return frame.top, "the enemy sample"
	end
	return frame.bottom, "the friendly sample"
end

function Samples.Frame()
	return frame
end
