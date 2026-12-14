-- Crosshair looks (held list item 18, the author 11 Dec 4:26 PM; board CrosshairLooks approved 10:41 PM):
-- Interface › Crosshair picks what the game's aiming dot in the middle of the screen looks like.
--
-- Game's Dot (the default) draws nothing: the game's own dot is left exactly as it is. Any other
-- look is FamiliarPad's own picture (Media/Crosshair, drawn white by tools/draw_crosshair.py and
-- tinted) in a frame of FamiliarPad's own, made a child of the game's crosshair icons
-- (GamepadReticle.Icons, gamepadreticle.xml 6429359), while the game's dot fades to nothing by its
-- alpha, never hidden. So the mark sits exactly where the game puts the dot, moves when the screen
-- size changes (GamepadReticle:Recenter), hides when the mouse pointer shows and fades while the
-- game's swing timer plays (gamepadreticle.lua 6429360: Icons:SetShown, UIFrameFadeOut(Icons)),
-- all by the game's own code. Nothing of the game's is moved, hidden or called.
--
-- The hold timer's copy on the crosshair (UI/HoldTimer.lua) and the cast ring (UI/CastRing.lua) take
-- the same spot: while either shows the mark fades, as the game's swing timer fades its dot.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("Crosshair")
local UI = ns.UI

local Cross = {}
UI.Crosshair = Cross

ns.defaults.crosshair = {
	look = "game", -- "game", "bigdot", "cross", "circle", "dotcircle"
	colour = "white", -- "white", "yellow", "green", "red"
	size = 1, -- 1 Small (the look's own size), 1.5 Medium, 2 Large
	edge = true, -- Dark Edge
}

local MEDIA = "Interface\\AddOns\\FamiliarPad\\Media\\Crosshair\\"
-- { value, name, picture } (the picture's file; Game's Dot has none: it is the game's own).
Cross.LOOKS = {
	{ "game", "Game's Dot" },
	{ "bigdot", "Bigger Dot", "BiggerDot" },
	{ "cross", "Small Cross", "SmallCross" },
	{ "circle", "Open Circle", "OpenCircle" },
	{ "dotcircle", "Dot in Circle", "DotInCircle" },
}
-- Four that read on any ground (board: White, Game Yellow, Green, Red). Game Yellow is the game's
-- own gold text colour (NORMAL_FONT_COLOR, 1 / 0.82 / 0).
Cross.COLOURS = {
	{ "white", "White", { 1, 1, 1 } },
	{ "yellow", "Game Yellow", { 1, 0.82, 0 } },
	{ "green", "Green", { 0.306, 0.878, 0.306 } },
	{ "red", "Red", { 1, 0.231, 0.188 } },
}
Cross.SIZES = { { 1, "Small" }, { 1.5, "Medium" }, { 2, "Large" } }
Cross.UNITS = 32 -- (each picture is 32 x 32 game units, the game's crosshair frame)
local EDGE_ALPHA = 0.75

local function Setting(key)
	local set = ns.db and ns.db.crosshair
	if set and set[key] ~= nil then
		return set[key]
	end
	return ns.defaults.crosshair[key]
end
Cross.Setting = Setting

local function Find(list, value)
	for _, entry in ipairs(list) do
		if entry[1] == value then
			return entry
		end
	end
	return list[1]
end

-- The picture of a look (nil for Game's Dot), and its edge.
function Cross.Picture(look, edge)
	local entry = Find(Cross.LOOKS, look)
	return entry[3] and (MEDIA .. entry[3] .. (edge and "Edge" or "")) or nil
end
-- Its picture in the page's list and row: the middle, white on its dark edge.
function Cross.Icon(look)
	return MEDIA .. (Find(Cross.LOOKS, look)[3] or "GameDot") .. "Icon"
end
function Cross.Colour(colour)
	return unpack(Find(Cross.COLOURS, colour)[3])
end

local mark -- FamiliarPad's frame on the game's crosshair
local covers = {} -- by source ("hold": the hold timer's copy; "cast": the cast ring): something shows on the spot
local preview -- Interface › Crosshair shows: the mark shows even where the game's dot wouldn't

local function Reticle()
	local reticle = _G.GamepadReticle
	if type(reticle) == "table" and type(reticle.Icons) == "table" and reticle.Icons.GetObjectType then
		return reticle
	end
end

local function Make(parent)
	mark = CreateFrame("Frame", nil, parent)
	UI.Name(mark, "crosshair.mark")
	mark:EnableMouse(false)
	mark.edge = mark:CreateTexture(nil, "BACKGROUND")
	mark.edge:SetAllPoints()
	mark.art = mark:CreateTexture(nil, "ARTWORK")
	mark.art:SetAllPoints()
	return mark
end

-- Where the mark goes: in the game's crosshair icons, or, while the page shows and the game's
-- crosshair is away (the pointer shows, or the game has none), on the same spot by itself.
local function Place()
	local reticle = Reticle()
	local icons = reticle and reticle.Icons
	local inGame = icons and (not preview or (reticle:IsShown() and icons:IsShown()))
	local parent = inGame and icons or UIParent
	if not mark then
		Make(parent)
	elseif mark:GetParent() ~= parent then
		mark:SetParent(parent)
	end
	mark:ClearAllPoints()
	if inGame then
		mark:SetPoint("CENTER", icons, "CENTER", 0, 0)
		mark:SetFrameStrata(reticle:GetFrameStrata() or "LOW")
	else
		mark:SetFrameStrata("LOW")
		if reticle then
			mark:SetPoint("CENTER", reticle, "CENTER", 0, 0)
		else
			mark:SetPoint("CENTER", UIParent, "CENTER", 0, 90) -- (the game's own place for it)
		end
	end
	return mark
end

-- The game's own dot: faded while FamiliarPad draws the mark, as it was otherwise.
local faded
local function GameDot(fade)
	local reticle = Reticle()
	local dot = reticle and reticle.Icons.StandardIcon
	if not (dot and dot.SetAlpha) then
		return
	end
	if fade then
		dot:SetAlpha(0)
		faded = true
	elseif faded then
		dot:SetAlpha(1)
		faded = nil
	end
end

function Cross.Apply()
	local look = Setting("look")
	local picture = Cross.Picture(look)
	if not part.on or not picture then
		GameDot(false)
		if mark then
			mark:Hide()
		end
		return
	end
	local frame = Place()
	local size = Cross.UNITS * (Setting("size") or 1)
	frame:SetSize(size, size)
	frame.art:SetTexture(picture)
	frame.art:SetVertexColor(Cross.Colour(Setting("colour")))
	frame.edge:SetTexture(Cross.Picture(look, true))
	frame.edge:SetVertexColor(0, 0, 0, EDGE_ALPHA)
	frame.edge:SetShown(Setting("edge") and true or false)
	frame:SetAlpha(next(covers) and 0 or 1)
	frame:Show()
	GameDot(true)
end

-- From UI/HoldTimer.lua (source "hold", its copy on the crosshair) and UI/CastRing.lua ("cast"):
-- something shows on the spot (true) or went (false). The mark fades while any does.
function Cross.Cover(on, source)
	covers[source or "hold"] = on and true or nil
	if mark and mark:IsShown() then
		mark:SetAlpha(next(covers) and 0 or 1)
	end
end

-- Interface › Crosshair's live preview.
function Cross.Preview(on)
	preview = on and true or nil
	Cross.Apply()
end
function Cross.Frame()
	if mark and mark:IsShown() then
		return mark
	end
	return Reticle()
end

part.On("PLAYER_ENTERING_WORLD", function() Cross.Apply() end)
-- (Off: the mark hidden and the game's dot as it was.)
function part.Enable()
	Cross.Apply()
end
part.Disable = part.Enable
