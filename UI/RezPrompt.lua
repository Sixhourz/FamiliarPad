-- Rez Prompt's plate (Core/Rez.lua has the pick and the press; board RezPrompt). A second plate in the
-- Interact Prompt's own look (UI.InteractPrompt.DressPlate, its text size, fades, Show Name, Show
-- Badge and size), just above where the Interact Prompt's plate sits, so Interact or Loot on one
-- button and the rez on another both show (the author, 12 Dec 6:22 PM CT). The line: the rez's button
-- as its picture ("{lt} + {rt} + {left}"), the spell's name, the dead player's name in the game's
-- yellow, the spell's icon at the right end. A plain frame, never protected; hidden under the same
-- things as the Interact Prompt (UI.InteractPrompt.Covered).

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local Rez = {}
UI.RezPrompt = Rez

local HEIGHT, KEY, GAP = 34, 24, 6
local PAD_LEFT, PAD_RIGHT = 20, 26
local BADGE, BADGE_GAP = 26, 6
local LINGER = 0.25
local YELLOW = "ffd100"
local SAMPLE = { label = "Redemption", name = "Aldric", layer = "LTRT", spot = "left",
	icon = "Interface\\Icons\\Spell_Holy_Resurrection", rez = true, sample = true }

local frame
local want
local gone = 0
local wanted -- the page's Live Preview wants the sample

local function Fade(key)
	local value = ns.db.prompt[key]
	return type(value) == "number" and value or ns.defaults.prompt[key]
end

-- The line: "{lt} + {rt} + {left} Redemption: Aldric".
function Rez.Line(now)
	local text = ns.BindKeys(now.layer, now.spot) .. " " .. now.label
	if now.name and ns.db.prompt.name ~= false then
		text = text .. ": |cff" .. YELLOW .. now.name .. "|r"
	end
	return text
end

-- Just above the Interact Prompt's plate, wherever that sits (its own frame is made for the place).
local function Place()
	local prompt = UI.InteractPrompt.Ensure()
	frame:SetScale(ns.db.prompt.scale or 1)
	frame:ClearAllPoints()
	frame:SetPoint("BOTTOM", prompt, "TOP", 0, GAP)
end
Rez.Place = Place

local function Fit()
	local width = math.ceil(frame.text:GetStringWidth() or 0)
	if frame.badge:IsShown() then
		width = width + BADGE_GAP + BADGE
	end
	frame:SetWidth(PAD_LEFT + width + PAD_RIGHT)
end

local function Tick(elapsed)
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
Rez.Tick = function(elapsed)
	if frame then
		Tick(elapsed)
	end
end

local function Make()
	frame = CreateFrame("Frame", nil, UIParent)
	UI.Name(frame, "rezprompt")
	frame:SetHeight(HEIGHT)
	frame:SetFrameStrata("MEDIUM")
	frame:EnableMouse(false)
	UI.InteractPrompt.DressPlate(frame, HEIGHT)
	frame.text = UI.Text(frame, "GameFontHighlight", C.text)
	frame.text.keySize = KEY
	local file, _, flags = frame.text:GetFont()
	if file then
		frame.text:SetFont(file, 16, flags)
	end
	frame.text:SetPoint("LEFT", PAD_LEFT, 0)
	frame.text:SetWordWrap(false)
	frame.badge = frame:CreateTexture(nil, "ARTWORK")
	frame.badge:SetSize(BADGE, BADGE)
	frame.badge:SetPoint("LEFT", frame.text, "RIGHT", BADGE_GAP, 0)
	frame.badge:Hide()
	frame:SetAlpha(0)
	frame:Hide()
	frame:SetScript("OnUpdate", function(_, elapsed) Tick(elapsed) end)
	UI.AddRoot(frame, true)
end

-- What the plate shows now, or nil (the tests read it).
function Rez.Now()
	if wanted and ns.RezOn() then
		return SAMPLE
	end
	if UI.InteractPrompt.Covered() then
		return nil
	end
	local now = ns.RezNow()
	if now and not ns.PromptShows("rez", { rez = true, interact = UI.InteractPrompt.Now() ~= nil }) then
		return nil
	end
	return now
end

function Rez.Update()
	local now = Rez.Now()
	if now then
		if not frame then
			Make()
		end
		want, gone = now, 0
		frame.text:SetText(Rez.Line(now))
		if ns.db.prompt.badge ~= false and now.icon then
			frame.badge:SetTexture(now.icon)
			frame.badge:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			frame.badge:Show()
		else
			frame.badge:Hide()
		end
		Fit()
		if not frame:IsShown() then
			Place()
			frame:Show()
		end
		if now.sample then
			frame:SetAlpha(1)
		end
	elseif frame then
		want = nil
		if UI.InteractPrompt.Covered() or not ns.RezOn() then
			frame:SetAlpha(0)
			frame:Hide()
		end
	end
end

-- The Interact page's Live Preview, while the Rez Prompt row is the one in view.
function Rez.Preview(on)
	wanted = on or nil
	Rez.Update()
	if frame and not Rez.Now() then
		frame:SetAlpha(0)
		frame:Hide()
	end
	return wanted and frame or nil
end

function Rez.Frame()
	return frame
end

ns.Listen("REZ_TICK", Rez.Update)
ns.Listen("PROMPT_TICK", function()
	if frame and frame:IsShown() then
		Place()
	end
end)
ns.Listen("DEVICE_CHANGED", function()
	if frame and frame:IsShown() then
		Rez.Update()
	end
end)
