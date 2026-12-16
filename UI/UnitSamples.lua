-- Sample Target Frame and Target of Target in Edit Mode (the author, 16 Dec: "we don't show target, or target
-- of target frames in edit mode"). With no target the game hides its Target Frame, so Edit Mode had nothing to
-- show. The game's own Edit Mode shows it by targeting the player (its "Target and Focus" tick,
-- EditModeAccountSettingsMixin:RefreshTargetAndFocus, editmodemanager.lua 7110239): an add-on can't call
-- TargetUnit, and showing the game's frame from add-on code would run its unit code tainted (secret health,
-- docs/facts/nameplates.md). Controller Forever draws its own samples in its Edit Layout for frames that are
-- empty (its party and raid samples), never the game's frame. So this is FamiliarPad's own flat frame in the
-- game's art, with no unit behind it: the player's portrait, name and level (as the game's own sample, which
-- targets the player, shows them) and full bars. It is laid out with the numbers of the game's camelot Target
-- Frame (targetframe.xml 7557112, camelot/targetframe.lua 8124450, 1.60.1.71346), at the game frame's place and
-- scale, and shows while the Target Frame's box is picked and the game's frame is hidden. The Target of Target
-- hangs under it where the game hangs it (TargetofTargetFrameTemplate), when Interface › Target of Target
-- (the showTargetOfTarget setting) is on: in the game it is part of the Target Frame and moves with it.
-- Not yet seen in the game.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. Its frames hang from ns.Layer, shown only while Edit Mode asks.)
local part = ns.Part("UnitSamples")
local UI = ns.UI

local Samples = {}
UI.UnitSamples = Samples

-- The game's unit frame art (atlas tables 1.60.1.71346).
Samples.ART = {
	frame = "UI-HUD-UnitFrame-Target-PortraitOn", band = "UI-HUD-UnitFrame-Target-PortraitOn-Type",
	health = "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health", healthMask = "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Health-Mask",
	mana = "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana", manaMask = "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana-Mask",
	circle = "UI-HUD-UnitFrame-SmallCircle", portraitMask = "CircleMask",
	totFrame = "UI-HUD-UnitFrame-TargetofTarget-PortraitOn",
	totHealth = "UI-HUD-UnitFrame-TargetofTarget-PortraitOn-Bar-Health", totHealthMask = "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health-Mask",
	totMana = "UI-HUD-UnitFrame-TargetofTarget-PortraitOn-Bar-Mana", totManaMask = "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Mana-Mask",
}
local ART = Samples.ART

local sample

local function Art(parent, layer, atlas, level)
	local texture = parent:CreateTexture(nil, layer, nil, level)
	texture:SetAtlas(atlas, true)
	return texture
end

local function Masked(parent, texture, atlas)
	local mask = parent:CreateMaskTexture()
	mask:SetAtlas(atlas, true)
	texture:AddMaskTexture(mask)
	return mask
end

local function Portrait(parent, size)
	local portrait = parent:CreateTexture(nil, "BACKGROUND")
	portrait:SetSize(size, size)
	local mask = parent:CreateMaskTexture()
	mask:SetAtlas(ART.portraitMask)
	portrait:AddMaskTexture(mask)
	return portrait, mask
end

-- The Target Frame (TargetFrameTemplate 232 x 100, with camelot's moves in TargetFrameMixin:OnLoad).
local function MakeTarget(s)
	s:SetSize(232, 100)
	local portrait, mask = Portrait(s, 58)
	portrait:SetPoint("TOPRIGHT", -26, -19)
	mask:SetPoint("TOPLEFT", portrait, "TOPLEFT", 0, -1)
	mask:SetPoint("BOTTOMRIGHT", portrait, "BOTTOMRIGHT", -1, 0)
	s.portrait = portrait
	s.frame = Art(s, "ARTWORK", ART.frame)
	s.frame:SetPoint("CENTER")
	s.band = Art(s, "BACKGROUND", ART.band, 1)
	s.band:SetPoint("TOPRIGHT", -82, -26)
	s.name = s:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	s.name:SetSize(117, 12)
	s.name:SetJustifyH("CENTER")
	s.name:SetPoint("TOPLEFT", s.band, "TOPRIGHT", -126, -4)
	-- (The health bars' box 126 x 15, its bar 126 x 20 three up from its top, the mask on the box.)
	local bars = CreateFrame("Frame", nil, s)
	bars:SetSize(126, 15)
	bars:SetPoint("BOTTOMRIGHT", s, "LEFT", 147, -9)
	s.health = Art(bars, "BACKGROUND", ART.health, 2)
	s.health:SetSize(126, 20)
	s.health:SetPoint("TOPLEFT", bars, "TOPLEFT", 0, 3)
	Masked(bars, s.health, ART.healthMask):SetPoint("TOPLEFT", bars, "TOPLEFT", -1, 9)
	local mana = CreateFrame("Frame", nil, s)
	mana:SetSize(134, 10)
	mana:SetPoint("TOPRIGHT", bars, "BOTTOMRIGHT", 4, -1)
	s.mana = Art(mana, "BACKGROUND", ART.mana, 2)
	s.mana:SetAllPoints(mana)
	Masked(mana, s.mana, ART.manaMask):SetPoint("TOPLEFT", mana, "TOPLEFT", -61, 3)
	s.circle = Art(s, "OVERLAY", ART.circle)
	s.circle:SetPoint("BOTTOMRIGHT", -13, 7)
	s.level = s:CreateFontString(nil, "OVERLAY", "WhiteLargeNumberFont")
	s.level:SetPoint("CENTER", s.circle, "CENTER", 0, -0.5)
end

-- The Target of Target (TargetofTargetFrameTemplate 120 x 49, TOPRIGHT on the Target Frame's BOTTOMRIGHT
-- 12, 10; camelot's moves in TargetOfTargetMixin:OnLoad).
local function MakeToT(s)
	local tot = CreateFrame("Frame", nil, s)
	tot:SetSize(120, 49)
	tot:SetPoint("TOPRIGHT", s, "BOTTOMRIGHT", 12, 10)
	local portrait, mask = Portrait(tot, 37)
	portrait:SetPoint("TOPLEFT", 5, -5)
	mask:SetAllPoints(portrait)
	tot.portrait = portrait
	tot.frame = Art(tot, "ARTWORK", ART.totFrame)
	tot.frame:SetPoint("CENTER")
	tot.name = tot:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	tot.name:SetSize(68, 10)
	tot.name:SetJustifyH("CENTER")
	tot.name:SetPoint("TOPLEFT", portrait, "TOPRIGHT", 2, -1)
	local health = CreateFrame("Frame", nil, tot)
	health:SetSize(70, 11)
	health:SetPoint("BOTTOMRIGHT", tot, "RIGHT", -5, -4)
	tot.health = Art(health, "BACKGROUND", ART.totHealth, 2)
	tot.health:SetAllPoints(health)
	Masked(health, tot.health, ART.totHealthMask):SetPoint("TOPLEFT", health, "TOPLEFT", -28, 3)
	local mana = CreateFrame("Frame", nil, tot)
	mana:SetSize(78, 7)
	mana:SetPoint("TOPLEFT", health, "BOTTOMLEFT", -3, -1)
	tot.mana = Art(mana, "BACKGROUND", ART.totMana, 2)
	tot.mana:SetAllPoints(mana)
	Masked(mana, tot.mana, ART.totManaMask):SetPoint("TOPLEFT", mana, "TOPLEFT", -27, 4)
	s.tot = tot
end

local function Make()
	sample = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(sample, "edit.targetsample", "overlay")
	sample:SetFrameStrata("MEDIUM")
	sample:EnableMouse(false)
	MakeTarget(sample)
	MakeToT(sample)
	sample:Hide()
end

-- What it shows: the player, as the game's own sample (it targets the player) does.
local function Draw()
	local name = UnitName and UnitName("player") or ""
	sample.name:SetText(name)
	sample.tot.name:SetText(name)
	sample.level:SetText(tostring(UnitLevel and UnitLevel("player") or ""))
	if SetPortraitTexture then
		SetPortraitTexture(sample.portrait, "player")
		SetPortraitTexture(sample.tot.portrait, "player")
	end
	local r, g, b = 0, 0, 1
	if UnitSelectionColor then
		r, g, b = UnitSelectionColor("player")
	end
	sample.band:SetVertexColor(r or 0, g or 0, b or 1)
	sample.tot:SetShown(Samples.ToTOn())
end

-- Interface › Target of Target: the game's own setting (TargetOfTargetMixin, showTargetOfTarget).
function Samples.ToTOn()
	return GetCVarBool and GetCVarBool("showTargetOfTarget") and true or false
end

-- Where it stands: the game frame's middle (x, y from the middle of the screen, as Edit Mode keeps it) at
-- the game frame's scale.
function Samples.Follow(frame, x, y)
	if not (sample and sample:IsShown() and frame) then
		return
	end
	local scale = (frame:GetEffectiveScale() or 1) / (ns.Layer:GetEffectiveScale() or 1)
	sample:SetScale(scale)
	sample:ClearAllPoints()
	sample:SetPoint("CENTER", ns.Layer, "CENTER", x / scale, y / scale)
end

-- Edit Mode's preview of the Target Frame piece (Core/Pieces.lua): on while its box is picked and the
-- game's own frame is hidden (no target). Returns the sample, or nil.
function Samples.Target(on, frame, x, y)
	if not on or not frame or frame:IsShown() or not part.on then
		if sample then
			sample:Hide()
		end
		return nil
	end
	if not sample then
		Make()
	end
	Draw()
	if not sample:IsShown() then
		sample:Show()
		UI.FadeIn(sample, UI.MOTION.page)
	end
	Samples.Follow(frame, x, y)
	ns.Log("ui", "edit: target sample (target of target %s)", Samples.ToTOn() and "on" or "off")
	return sample
end

function Samples.Frame()
	return sample and sample:IsShown() and sample or nil
end

function part.Disable()
	if sample then
		sample:Hide()
	end
end
