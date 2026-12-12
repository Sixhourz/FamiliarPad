-- The look pass (the author, 11 Dec 9:57 PM CT, "Game art, motion and sound"; spec doc section "Look
-- pass"): the game's own art on FamiliarPad's screens, a little motion and the game's interface
-- sounds. One of each part, here, used by every screen (rule 9):
--   UI.HasArt(...)          the game has every one of these atlases (asked once each)
--   UI.Strip(frame)          three pieces of art, left and right at their own shape, the middle
--                            stretched: a tab, the rail's lit tab, a section bar
--   UI.ArtPart(texture, ...) part of an atlas (the Settings inner frame's page side)
--   UI.Divider(frame, edge)  the game's divider, or the plain line
--   UI.IconEdge(icon)        a picture's own edge cut off (no dark square behind it)
--   UI.IconFrame(icon)       the spellbook's gold frame round a picture (About)
--   UI.Sound(kind)           the game's own sound for a press on FamiliarPad's own screens
--   UI.Glide(row, from)      the focus glides from the row it was on
--   UI.FadeIn(frame, ...)    a page or the window comes in
--   UI.Glow(region)          the result line glows once
-- Every atlas is the game's (KNOWN_ATLASES, "not yet seen drawn"). A client without one draws
-- that part in the plain look, never a white box, and /fpad check names it. Motion and
-- sound follow one setting (Camera and feel › Your Controller › Motion and Sound, On); Off
-- keeps the art. Nothing here runs each frame: the game's own animation groups move things.

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

UI.LOOK_ATLASES = {
	"gamepad-uiframemetal-focus", "options_innerframe",
	"uiframe-activetab-left", "_uiframe-activetab-center", "uiframe-activetab-right",
	"gamepad-smartnavcursor-panel-tab1-selected-glow",
	"options_tab_left", "options_tab_middle", "options_tab_right",
	"options_tab_active_left", "options_tab_active_middle", "options_tab_active_right",
	"options_listexpand_left", "_options_listexpand_middle", "options_listexpand_right",
	"options_listexpand_right_expanded", "options_list_active", "options_horizontaldivider",
	"spellbook-item-iconframe",
	-- (the slider, UI.Slider in UI/Rows.lua)
	"Minimal_SliderBar_Left", "_Minimal_SliderBar_Middle", "Minimal_SliderBar_Right", "Minimal_SliderBar_Button",
	"Minimal_SliderBar_Button_Left", "Minimal_SliderBar_Button_Right",
	-- (Quick Bind's mark and its row off the bar: UI/QuickMark.lua)
	"gamepad-actionbar-circleslot-border-selected", "gamepad-actionbar-squareslot-border-selected",
	"gamepad-actionbar-fx-circglw", "gamepad-actionbar-fx-squareglw",
	"gamepad-actionbar-focus-bg-circ", "gamepad-actionbar-focus-bg-square",
	"gamepad-actionbar-circleslot-blank-normal", "gamepad-actionbar-circleslot-border-normal",
	-- (Choose Action's slots: UI/Flyout.lua)
	"gamepad-actionbar-squareslot-border-normal", "gamepad-actionbar-squareslot-border-hover",
	"gamepad-actionbar-squareslot-dropshadow", "gamepad-actionbar-slot-bg-empty",
}

local known = {}
local function Info(name)
	return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name)
end
-- An atlas drawn at its own shape inside a square of box (sizes rounded to whole points). Without
-- the atlas's size it fills the square.
function UI.FitAtlas(texture, atlas, box)
	local info = atlas and Info(atlas)
	local wide, tall = info and info.width, info and info.height
	if not (wide and tall and wide > 0 and tall > 0) then
		texture:SetSize(box, box)
		return box, box
	end
	local scale = math.min(box / wide, box / tall)
	wide, tall = math.floor(wide * scale + 0.5), math.floor(tall * scale + 0.5)
	texture:SetSize(wide, tall)
	return wide, tall
end

-- A picture drawn bare (a tab, the rail, a column head): an atlas (one of ns.MENU_ICONS) at its own
-- shape inside the square, nothing cut; FamiliarPad's own file whole; the game's spell and item
-- pictures with their bevel cut (UI.IconEdge). size: the square's side.
function UI.Picture(texture, picture, size)
	if type(picture) == "string" and not picture:find("\\", 1, true) then
		texture:SetTexCoord(0, 1, 0, 1)
		texture:SetAtlas(picture)
		UI.FitAtlas(texture, picture, size)
		return
	end
	texture:SetTexture(picture)
	texture:SetSize(size, size)
	if type(picture) == "string" and picture:find("AddOns\\FamiliarPad", 1, true) then
		texture:SetTexCoord(0, 1, 0, 1)
	else
		UI.IconEdge(texture)
	end
end

function UI.HasArt(...)
	for index = 1, select("#", ...) do
		local name = select(index, ...)
		if known[name] == nil then
			known[name] = Info(name) and true or false
			if not known[name] then
				ns.Log("ui", "the game has no picture %s: that part keeps the plain look", tostring(name))
			end
		end
		if not known[name] then
			return false
		end
	end
	return true
end
-- The look's pictures this client lacks (for /fpad check).
function UI.MissingArt()
	local list = {}
	for _, name in ipairs(UI.LOOK_ATLASES) do
		if not UI.HasArt(name) then
			table.insert(list, name)
		end
	end
	return list
end

-- An atlas's width at a height, kept to its shape.
local function WidthAt(name, height)
	local info = Info(name)
	if not (info and info.width and info.height and info.height > 0) then
		return height
	end
	return math.floor(info.width * height / info.height + 0.5)
end

-- THE strip of three pieces. strip:Set({ left, middle, right }, height, inset) puts them along
-- the frame's bottom (inset: { left, right, bottom }); false, and nothing shown, when the game
-- lacks one of them.
local Strip = {}
Strip.__index = Strip
function UI.Strip(frame, layer, sublevel)
	local strip = setmetatable({}, Strip)
	for index = 1, 3 do
		strip[index] = frame:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel or 1)
		strip[index]:Hide()
	end
	return strip
end
function Strip:Set(names, height, inset)
	if not (names and UI.HasArt(names[1], names[2], names[3])) then
		self:SetShown(false)
		return false
	end
	inset = inset or {}
	local left, middle, right = self[1], self[2], self[3]
	left:SetAtlas(names[1])
	middle:SetAtlas(names[2])
	right:SetAtlas(names[3])
	for index = 1, 3 do
		self[index]:ClearAllPoints()
	end
	left:SetSize(WidthAt(names[1], height), height)
	left:SetPoint("BOTTOMLEFT", inset.left or 0, inset.bottom or 0)
	right:SetSize(WidthAt(names[3], height), height)
	right:SetPoint("BOTTOMRIGHT", -(inset.right or 0), inset.bottom or 0)
	middle:SetHeight(height)
	middle:SetPoint("BOTTOMLEFT", left, "BOTTOMRIGHT")
	middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
	self:SetShown(true)
	return true
end
function Strip:SetShown(on)
	for index = 1, 3 do
		self[index]:SetShown(on and true or false)
	end
end
function Strip:IsShown()
	return self[1]:IsShown()
end

-- Part of an atlas: x and y from 0 to 1 across it. False when the game lacks it.
function UI.ArtPart(texture, name, left, right, top, bottom)
	local info = UI.HasArt(name) and Info(name)
	if not (info and (info.file or info.filename) and info.leftTexCoord) then
		return false
	end
	local l, r, t, b = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
	texture:SetTexture(info.file or info.filename)
	texture:SetTexCoord(l + (r - l) * left, l + (r - l) * right, t + (b - t) * top, t + (b - t) * bottom)
	return true
end

-- The game's divider (its Settings lists) along an edge, or the plain line. With no edge, a
-- line 1 tall for the caller to place.
function UI.Divider(frame, edge)
	local line
	if edge then
		line = UI.Line(frame, edge)
	else
		line = UI.Fill(frame:CreateTexture(nil, "BORDER"), C.line)
		line:SetHeight(1)
	end
	if UI.HasArt("options_horizontaldivider") then
		line:SetAtlas("options_horizontaldivider")
		line.dressed = true
	end
	return line
end

-- The divider under an About panel's title, 3 below it, the panel's width less its margins.
function UI.AboutRule(parent, title, width)
	local rule = UI.Divider(parent)
	rule:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
	rule:SetWidth(width)
	return rule
end

-- A picture's own edge cut off, as the game's buttons do. No dark square behind it: a picture
-- with clear edges showed it as a black box past the section bar (the author, 11 Dec).
local ICON_CUT = { 0.08, 0.92, 0.08, 0.92 }
UI.ICON_CUT = ICON_CUT
function UI.IconEdge(icon)
	icon:SetTexCoord(unpack(ICON_CUT))
	return icon
end
-- A picture set by file or by atlas, its edge cut off only for a file (an atlas is cut already).
function UI.SetIcon(icon, file, atlas)
	if atlas then
		icon:SetAtlas(atlas)
	else
		icon:SetTexture(file)
		icon:SetTexCoord(unpack(ICON_CUT))
	end
end

-- The spellbook's gold frame round a picture. Its art is 138 by 131 with an 80 by 80 hole at 41, 18
-- (measured from the game's file, 11 Dec); the picture covers the hole and one more pixel under
-- the bevel all round (82 from 40, 17), so no corner of the dark shows. the author's 11 Dec screenshot
-- had a dark corner top left, the picture pushed right and down: the old numbers guessed a 76
-- hole at 43, 20. Round a 44 picture it takes 22 left, 9 right, 9 above, 17 below: the caller
-- makes the room.
UI.ICON_FRAME = { left = 22, right = 9, top = 9, bottom = 17 }
function UI.IconFrame(icon)
	if not UI.HasArt("spellbook-item-iconframe") then
		return nil
	end
	local size = icon:GetWidth()
	local scale = size / 82
	local frame = icon:GetParent():CreateTexture(nil, "OVERLAY", nil, 1)
	frame:SetAtlas("spellbook-item-iconframe")
	frame:SetSize(math.floor(138 * scale + 0.5), math.floor(131 * scale + 0.5))
	frame:SetPoint("TOPLEFT", icon, "TOPLEFT", -math.floor(40 * scale + 0.5), math.floor(17 * scale + 0.5))
	icon.frame = frame
	return frame
end

-- How far the game's gold glow (gamepad-uiframemetal-focus) sits out from a metal frame: its
-- bright inner line on the frame's edge, as the game's own windows wear it (the author's screenshot of
-- the game's Character window, 11 Dec 2:08 PM). Measured from his screenshot of FamiliarPad's at 26 /
-- 24 out: the line sat 15 out from the frame.
UI.GLOW_OUT = { x = 11, y = 9 }
-- A title in the frame's band (the game's metal frame, UI.FRAME.top): its button pictures are drawn
-- at the letters' height, 15 (a picture asked for at the title's 20 stood past the band's dark
-- strip: the author's Choose Action screenshot, 11 Dec 3:03 PM). UI.BandTitle marks the text, and the
-- layout check fails on anything in it taller than the band's room (UI.BAND_ROOM).
UI.BAND_KEY = 15
UI.BAND_ROOM = UI.FRAME.top - 6
function UI.BandTitle(text)
	text.keySize = UI.BAND_KEY
	text.padlineBand = UI.BAND_ROOM
	return text
end

-- Motion and sound: one setting, On (Off keeps the art). None of it in a fight.
ns.defaults.motion = true
function UI.Lively()
	return ns.db and ns.db.motion ~= false and not InCombatLockdown()
end

-- The game's own interface sounds (soundkitconstants at 1.60.1), on the SFX channel, played only
-- from FamiliarPad's own screens' handlers, so never while one of the game's windows has the pad.
UI.SOUNDS = {
	move = { "SCROLLBAR_STEP", 229883 }, -- (Controller Forever's on each move)
	tab = { "IG_CHARACTER_INFO_TAB", 841 }, -- (the game's Settings tabs)
	choose = { "IG_MAINMENU_OPTION", 852 },
	on = { "IG_MAINMENU_OPTION_CHECKBOX_ON", 856 },
	off = { "IG_MAINMENU_OPTION_CHECKBOX_OFF", 857 },
	open = { "IG_MAINMENU_OPEN", 850 },
	close = { "IG_MAINMENU_CLOSE", 851 },
}
-- (Held, the focus moves up to 20 times a second: one tick in 0.08 s at most.)
UI.MOVE_SOUND_GAP = 0.08
local lastMove = -1
function UI.Sound(kind)
	local entry = UI.SOUNDS[kind]
	if not (entry and UI.Lively() and PlaySound) then
		return
	end
	if kind == "move" then
		local now = GetTime()
		if now - lastMove < UI.MOVE_SOUND_GAP then
			return
		end
		lastMove = now
	end
	UI.soundPlayed = true
	PlaySound(SOUNDKIT and SOUNDKIT[entry[1]] or entry[2], "SFX")
end

-- The times (spec doc, Look pass, promise 5).
UI.MOTION = { glide = 0.1, page = 0.2, glow = 0.4, open = 0.15, rise = 6 }

-- The focus glides from the row it was on: a single press of the D-pad (UI.moving), not held
-- (UI.repeating) and not in a fight. row.focusParts: what draws the focus (fill, wash, outline).
function UI.Glide(row, from)
	if not (UI.moving and not UI.repeating and UI.Lively()) or not from or from == row
		or not from:IsShown() or not row.focusParts then
		return
	end
	local fromX, fromY, toX, toY = from:GetLeft(), from:GetTop(), row:GetLeft(), row:GetTop()
	if not (fromX and fromY and toX and toY) then
		return
	end
	local dx, dy = fromX - toX, fromY - toY
	if dx == 0 and dy == 0 then
		return
	end
	local group = row.glide
	if not group then
		group = row:CreateAnimationGroup()
		group.legs = {}
		for _, part in ipairs(row.focusParts) do
			-- (Two steps each: at once to where the focus was, then back here.)
			local jump = group:CreateAnimation("Translation")
			jump:SetTarget(part)
			jump:SetDuration(0)
			jump:SetOrder(1)
			local move = group:CreateAnimation("Translation")
			move:SetTarget(part)
			move:SetDuration(UI.MOTION.glide)
			move:SetOrder(2)
			move:SetSmoothing("OUT")
			table.insert(group.legs, { jump, move })
		end
		row.glide = group
	end
	group:Stop()
	for _, pair in ipairs(group.legs) do
		pair[1]:SetOffset(dx, dy)
		pair[2]:SetOffset(-dx, -dy)
	end
	group:Play()
end

-- A frame comes in: fades from nothing, and rises by rise when given (the window opening).
function UI.FadeIn(frame, duration, rise)
	if not UI.Lively() then
		return
	end
	local group = frame.fadeIn
	if not group then
		group = frame:CreateAnimationGroup()
		group.from = group:CreateAnimation("Alpha")
		group.from:SetFromAlpha(0)
		group.from:SetToAlpha(0)
		group.from:SetDuration(0)
		group.from:SetOrder(1)
		group.fade = group:CreateAnimation("Alpha")
		group.fade:SetFromAlpha(0)
		group.fade:SetToAlpha(1)
		group.fade:SetOrder(2)
		group.fade:SetSmoothing("OUT")
		if rise then
			group.jump = group:CreateAnimation("Translation")
			group.jump:SetOffset(0, -rise)
			group.jump:SetDuration(0)
			group.jump:SetOrder(1)
			group.rise = group:CreateAnimation("Translation")
			group.rise:SetOffset(0, rise)
			group.rise:SetOrder(2)
			group.rise:SetSmoothing("OUT")
		end
		frame.fadeIn = group
	end
	group:Stop()
	group.fade:SetDuration(duration)
	if group.rise then
		group.rise:SetDuration(duration)
	end
	group:Play()
end

-- The result line glows once: a light wash over it that fades out.
function UI.Glow(frame)
	if not UI.Lively() then
		return
	end
	local glow = frame.glowWash
	if not glow then
		glow = frame:CreateTexture(nil, "ARTWORK", nil, 2)
		glow:SetAllPoints()
		glow:SetColorTexture(C.text[1], C.text[2], C.text[3], 0.22)
		glow:SetBlendMode("ADD")
		glow:SetAlpha(0)
		local group = frame:CreateAnimationGroup()
		local fade = group:CreateAnimation("Alpha")
		fade:SetTarget(glow)
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0)
		fade:SetDuration(UI.MOTION.glow)
		fade:SetSmoothing("IN")
		glow.group = group
		frame.glowWash = glow
	end
	glow.group:Stop()
	glow.group:Play()
end

-- THE tab in the game's art: kind "tab", the game's Settings tabs (the window's page strip), or
-- "rail", the game's lit tab behind the current section. UI.TabShow draws it; the fill and the
-- gold underline go, the gold name stays. False, and the plain tab, when the game lacks a piece.
-- The look the author picked from the mockup (11 Dec 4:54 PM, spec A): the lit section floats as a pill
-- in the game's gamepad focus glow (the glow its own pointer puts on a panel's tab), and a page tab
-- is a folder tab, filled, the one showing running into the page under it (tab.folder: no line
-- between them).
UI.TAB_ART = {
	tab = { "options_tab_left", "options_tab_middle", "options_tab_right" },
	tabOn = { "options_tab_active_left", "options_tab_active_middle", "options_tab_active_right" },
	rail = { "uiframe-activetab-left", "_uiframe-activetab-center", "uiframe-activetab-right" },
	glow = "gamepad-smartnavcursor-panel-tab1-selected-glow",
}
UI.TAB_HEIGHT = { tab = 23, tabOn = 26 } -- (the art's own heights)
UI.PILL = { inset = 5, glowX = 9, glowY = 7, cap = 0.2, body = 34.5 / 42 } -- (the pill inside the rail; the glow round it)
-- (body: the lit tab's own art is 42 tall, its pill 34.5 of it and a shadow under it; the pill, not
-- the shadow, centres on the name and picture, the author 11 Dec 10:56 PM: "hugging the bottom")
function UI.PillFoot(tall, height)
	return math.floor(tall / 2 - height * (1 - UI.PILL.body / 2) + 0.5)
end
-- The folder tabs' colours, from the mockup: the edge, and the fill from its top to its foot (the
-- one showing ends in the page's own colour).
UI.FOLDER = {
	edge = { 0.490, 0.392, 0.275 }, edgeOn = { 0.690, 0.533, 0.314 },
	top = { 0.227, 0.196, 0.161 }, foot = { 0.173, 0.149, 0.122 },
	topOn = { 0.290, 0.235, 0.165 },
}
function UI.DressTab(tab, kind)
	local A = UI.TAB_ART
	local wanted = kind == "rail" and { A.rail } or { A.tab, A.tabOn }
	for _, names in ipairs(wanted) do
		if not UI.HasArt(names[1], names[2], names[3]) then
			return false
		end
	end
	tab.dress = kind
	tab.art = UI.Strip(tab, "BACKGROUND", 1)
	if kind == "rail" and UI.HasArt(A.glow) then
		-- (the glow in three, so its ends keep their shape however long the name)
		tab.glow = {}
		for index = 1, 3 do
			local part = tab:CreateTexture(nil, "BACKGROUND", nil, -2)
			local from = index == 1 and 0 or index == 2 and UI.PILL.cap or 1 - UI.PILL.cap
			local to = index == 1 and UI.PILL.cap or index == 2 and 1 - UI.PILL.cap or 1
			UI.ArtPart(part, A.glow, from, to, 0, 1)
			part:SetVertexColor(C.title[1], C.title[2] * 0.85, C.title[3], 0.75)
			part:SetBlendMode("ADD")
			part:Hide()
			tab.glow[index] = part
		end
	elseif kind ~= "rail" then
		tab.fill = tab:CreateTexture(nil, "BACKGROUND", nil, 0)
		tab.fill:SetColorTexture(1, 1, 1, 1)
	end
	return true
end
local function Gradient(texture, top, foot)
	if texture.SetGradient and CreateColor then
		texture:SetGradient("VERTICAL", CreateColor(foot[1], foot[2], foot[3], 1), CreateColor(top[1], top[2], top[3], 1))
	else
		texture:SetVertexColor(top[1], top[2], top[3], 1)
	end
end
local function Tint(strip, color)
	for index = 1, 3 do
		strip[index]:SetVertexColor(color[1], color[2], color[3], 1)
	end
end
-- (The glow round the pill: out past it by PILL.glowX / glowY, its ends as wide as its height
-- asks.)
local function PlaceGlow(tab, on, height)
	if not tab.glow then
		return
	end
	local P = UI.PILL
	local tall = height + 2 * P.glowY
	local cap = math.floor(tall * 126 / 57 * P.cap + 0.5)
	local left, middle, right = tab.glow[1], tab.glow[2], tab.glow[3]
	for index = 1, 3 do
		tab.glow[index]:ClearAllPoints()
		tab.glow[index]:SetShown(on and true or false)
	end
	if not on then
		return
	end
	left:SetSize(cap, tall)
	left:SetPoint("LEFT", tab, "LEFT", -P.glowX, 0)
	right:SetSize(cap, tall)
	right:SetPoint("RIGHT", tab, "RIGHT", P.glowX, 0)
	middle:SetHeight(tall)
	middle:SetPoint("LEFT", left, "RIGHT")
	middle:SetPoint("RIGHT", right, "LEFT")
end
-- (UI.TabShow's part: draws the art for on or off, and returns how far down the name goes to
-- sit on it.)
function UI.TabArt(tab, on)
	tab.bg:Hide()
	tab.underline:Hide()
	local tall = tab:GetHeight() or 0
	if tab.dress == "rail" then
		local height = tall - 2 * UI.PILL.inset
		if on then
			tab.art:Set(UI.TAB_ART.rail, height, { bottom = UI.PillFoot(tall, height) })
		else
			tab.art:SetShown(false)
		end
		PlaceGlow(tab, on, height)
		return 0
	end
	local which = on and "tabOn" or "tab"
	local height = UI.TAB_HEIGHT[which]
	local F = UI.FOLDER
	tab.art:Set(UI.TAB_ART[which], height)
	Tint(tab.art, on and F.edgeOn or F.edge)
	if tab.fill then
		-- (inside the edge; the others stand on the strip's line, the one showing covers it, so it
		-- runs into the page)
		tab.fill:ClearAllPoints()
		local foot = on and tab.folder and 0 or 1
		tab.fill:SetPoint("BOTTOMLEFT", 1, foot)
		tab.fill:SetPoint("BOTTOMRIGHT", -1, foot)
		tab.fill:SetHeight(height - 2 - foot)
		local low = on and tab.folder and UI.COLOR.window or F.foot
		Gradient(tab.fill, on and F.topOn or F.top, low)
		tab.fill:Show()
	end
	return math.floor(height / 2) - math.floor(tall / 2)
end
