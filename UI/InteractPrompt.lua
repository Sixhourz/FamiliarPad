-- Interact Prompt's plate (Core/Interact.lua has the press; spec doc "Interact Prompt"; board
-- InteractPrompt, the author picked the plate 11 Dec 10:44 PM: "it may look a bit nicer but not
-- exaggerated ... The prompt is the only thing that would show"). One line on a dark plate with
-- pointed ends, a thin gold edge and a soft inner line (Media/Prompt/Plate.tga, FamiliarPad's own
-- art): the button's picture, Interact or Loot, the name in the game's yellow.
--
-- A plain frame, never protected: it only shows what the next press does (ns.PromptNow, the same
-- reading the press is made from). It fades in over Fade In, and out over Fade Out once the thing
-- has been gone 0.25 s, so walking past doesn't flicker. Hidden while FamiliarPad's window, a ring
-- or the Main Menu, Quick Bind or Edit Mode is open, in a vehicle and in a cinematic. A piece in
-- Edit Mode ("Interact Prompt"), above the bar by default; the page's Live Preview shows it.

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local Prompt = {}
UI.InteractPrompt = Prompt

local PLATE = "Interface\\AddOns\\FamiliarPad\\Media\\Prompt\\Plate"
local PLATE_W, PLATE_H, PLATE_CAP = 256, 64, 32 -- (tools/draw_plate.py)
local HEIGHT = 34 -- (text 16, the button's picture 24)
local CAP = math.floor(PLATE_CAP * HEIGHT / PLATE_H + 0.5)
local PAD_LEFT, PAD_RIGHT = 20, 26 -- (the words sit a little left of the middle, as the board)
local KEY = 24
local LINGER = 0.25
local YELLOW = "ffd100" -- (the game's own yellow, NORMAL_FONT_COLOR)
local BELOW_BAR = 24 -- (above the bar by default: this far over its top)

local frame
local want -- the words to show, or nil
local gone = 0 -- how long nothing has been there
local preview -- a sample shown by the page's Live Preview or Edit Mode: { label, name }

local function Fade(key)
	local value = ns.db.prompt[key]
	return type(value) == "number" and value or ns.defaults.prompt[key]
end

-- The line: "{left} Interact: Tithris" with the name in yellow; no name, the label alone.
function Prompt.Line(now, spot)
	spot = spot or ns.db.prompt.spot
	local text = "{" .. spot .. "} " .. now.label
	if now.name and ns.db.prompt.name ~= false then
		text = text .. ": |cff" .. YELLOW .. now.name .. "|r"
	end
	return text
end

local function Place()
	if not frame then
		return
	end
	local at = ns.db.prompt.at
	frame:SetScale(ns.db.prompt.scale or 1)
	frame:ClearAllPoints()
	if at then
		local scale = frame:GetScale() or 1
		frame:SetPoint("CENTER", UIParent, "CENTER", at.x / scale, at.y / scale)
	else
		local bar = UI.Bar and UI.Bar.root
		if bar and bar:IsShown() then
			frame:SetPoint("BOTTOM", bar, "TOP", 0, BELOW_BAR)
		else
			frame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 220)
		end
	end
end
Prompt.Place = Place

local function Fit()
	local width = math.ceil(frame.text:GetStringWidth() or 0)
	frame:SetWidth(PAD_LEFT + width + PAD_RIGHT)
end

local function Make()
	frame = CreateFrame("Frame", nil, UIParent)
	UI.Name(frame, "prompt")
	frame:SetHeight(HEIGHT)
	frame:SetFrameStrata("MEDIUM")
	frame:EnableMouse(false)
	local function Part(left, right, u1, u2)
		local texture = frame:CreateTexture(nil, "BACKGROUND")
		texture:SetTexture(PLATE)
		texture:SetTexCoord(u1 / PLATE_W, u2 / PLATE_W, 0, 1)
		texture:SetPoint("TOP")
		texture:SetPoint("BOTTOM")
		if left then
			texture:SetPoint("LEFT", left[1], left[2], left[3], 0)
		end
		if right then
			texture:SetPoint("RIGHT", right[1], right[2], right[3], 0)
		end
		return texture
	end
	frame.left = Part({ frame, "LEFT", 0 }, nil, 0, PLATE_CAP)
	frame.left:SetWidth(CAP)
	frame.right = Part(nil, { frame, "RIGHT", 0 }, PLATE_W - PLATE_CAP, PLATE_W)
	frame.right:SetWidth(CAP)
	frame.middle = Part({ frame.left, "RIGHT", 0 }, { frame.right, "LEFT", 0 }, PLATE_CAP, PLATE_W - PLATE_CAP)
	-- (A small shadow under it: one soft dark band, nothing more.)
	frame.shadow = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
	UI.Fill(frame.shadow, { 0, 0, 0, 0.35 })
	frame.shadow:SetPoint("TOPLEFT", CAP, -3)
	frame.shadow:SetPoint("BOTTOMRIGHT", -CAP, -3)
	frame.text = UI.Text(frame, "GameFontHighlight", C.text)
	frame.text.keySize = KEY
	local file, _, flags = frame.text:GetFont()
	if file then
		frame.text:SetFont(file, 16, flags)
	end
	frame.text:SetPoint("LEFT", PAD_LEFT, 0)
	frame.text:SetWordWrap(false)
	frame:SetAlpha(0)
	frame:Hide()
	frame:SetScript("OnUpdate", function(_, elapsed) Prompt.Tick(elapsed) end)
	UI.AddRoot(frame, true)
	Place()
end

-- Whether something of FamiliarPad's covers the screen, or the game's own does (promise 10).
local function Covered()
	if (UI.window and UI.window:IsShown()) or (ns.RingOpen and ns.RingOpen()) then
		return true
	end
	if (UI.QuickBind and UI.QuickBind.IsOpen and UI.QuickBind.IsOpen()) or (UI.EditMode and UI.EditMode.IsOpen()) then
		return true
	end
	local vehicle = _G.UnitHasVehicleUI
	if type(vehicle) == "function" then
		local ok, inside = pcall(vehicle, "player")
		if ok and inside == true then
			return true
		end
	end
	for _, name in ipairs({ "CinematicFrame", "MovieFrame" }) do
		local cinematic = rawget(_G, name)
		if type(cinematic) == "table" and cinematic.IsShown and cinematic:IsShown() then
			return true
		end
	end
	return false
end

-- What the plate shows now, or nil (the tests read it): ns.PromptNow, unless covered or off.
function Prompt.Now()
	if not ns.PromptOn() or not ns.Active() or Covered() then
		return nil
	end
	return ns.PromptNow()
end

-- Each frame while shown: fade toward the words wanted, or away once they've been gone LINGER.
function Prompt.Tick(elapsed)
	if not frame then
		return
	end
	local alpha = frame:GetAlpha() or 0
	if want then
		local time = Fade("fadeIn")
		alpha = time > 0 and math.min(1, alpha + elapsed / time) or 1
	else
		gone = gone + elapsed
		if gone >= LINGER then
			local time = Fade("fadeOut")
			alpha = time > 0 and math.max(0, alpha - elapsed / time) or 0
		end
	end
	frame:SetAlpha(alpha)
	if alpha <= 0 and not want then
		frame:Hide()
	end
end

-- Reads the game again (each tick of Core/Interact.lua's watch, and on the events it hears).
function Prompt.Update()
	local now = preview or Prompt.Now()
	if now then
		if not frame then
			Make()
		end
		want, gone = now, 0
		frame.text:SetText(Prompt.Line(now))
		Fit()
		if not frame:IsShown() then
			Place()
			frame:Show()
		end
	elseif frame then
		want = nil
		-- (Hidden at once where something covers the screen; else it lingers and fades.)
		if Covered() or not ns.PromptOn() then
			frame:SetAlpha(0)
			frame:Hide()
		end
	end
end

-- A sample on the screen, for the page's Live Preview and Edit Mode: shown at once, full.
function Prompt.Preview(on)
	preview = on and { label = ns.GameText("INTERACT", "Interact"), name = "Tithris" } or nil
	Prompt.Update()
	if on then
		frame:SetAlpha(1)
	elseif frame and not want then
		frame:SetAlpha(0)
		frame:Hide()
	end
	return frame
end
function Prompt.Previewing()
	return preview ~= nil
end

function Prompt.Frame()
	return frame
end

-- The longest name a player could meet, for the layout check: the plate grows to fit it.
function Prompt.Sample(name)
	preview = { label = ns.GameText("INTERACT", "Interact"), name = name }
	Prompt.Update()
	frame:SetAlpha(1)
	return frame
end

ns.Listen("PROMPT_TICK", Prompt.Update)
ns.Listen("PROMPT_MARK", Prompt.Update)
ns.Listen("INTERACT_CHANGED", Prompt.Update)
ns.Listen("DEVICE_CHANGED", function()
	if frame and frame:IsShown() then
		Fit()
	end
end)

-- Edit Mode's piece: its middle, from the middle of the screen; nil = above the bar.
ns.OwnPiece({
	id = "prompt", name = "Interact Prompt",
	InUse = function() return ns.PromptOn() end,
	Frame = function() return frame end,
	Size = function()
		local scale = ns.db.prompt.scale or 1
		if frame and frame:GetWidth() > 0 then
			return frame:GetWidth() * scale, HEIGHT * scale
		end
		return 220 * scale, HEIGHT * scale
	end,
	Preview = function(on) Prompt.Preview(on) end,
	Get = function()
		if not frame then
			Make()
		end
		return ns.MiddleOf(frame)
	end,
	Set = function(_, x, y)
		ns.db.prompt.at = { x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
		Place()
	end,
	Reset = function()
		ns.db.prompt.at, ns.db.prompt.scale = nil, 1
		Place()
	end,
	Remember = function()
		return { at = ns.db.prompt.at, scale = ns.db.prompt.scale }
	end,
	Restore = function(before)
		ns.db.prompt.at, ns.db.prompt.scale = before.at, before.scale
		Place()
	end,
	scale = {
		min = 0.7, max = 1.5,
		get = function() return ns.db.prompt.scale or 1 end,
		set = function(value) ns.db.prompt.scale = value Place() end,
	},
})
