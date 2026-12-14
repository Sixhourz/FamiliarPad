-- First Steps' plate (Core/FirstSteps.lua has the steps): Target, Main Menu and FamiliarPad (steps 4 to 6) while playing, at the top
-- centre, on the Interact Prompt's plate (UI.InteractPrompt.DressPlate, rule 9). Two lines: "First
-- Steps · 3 of 6", then the step's name in the game's yellow and its short facts with the buttons'
-- pictures. On a tick it shows the name in green with a tick for 1.5 s, then the next step.
--
-- A plain frame: it takes no button and never changes what a press does (promise 1). It shows only
-- while playing: never in a fight, with FamiliarPad's window, a ring, the Main Menu, Quick Bind,
-- Edit Mode, the setup guide or a game window open, in a vehicle or a cinematic (promise 2).
-- Seconds it is shown count to the five minutes that move a step on (promise 5).

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local Plate = {}
UI.FirstSteps = Plate
-- (Off with the game's Gamepad mode: the plate and its driver go. Core/Lifecycle.lua.)
local part = ns.Part("FirstStepsPlate")

local HEIGHT = 58
local PAD = 34 -- (each side, inside the pointed ends)
local TOP = 84 -- (from the screen's top: under the game's own top-centre texts' usual place)
local GREEN = { 0.275, 0.788, 0.353, 1 }

local frame, driver

local function Make()
	frame = CreateFrame("Frame", nil, UIParent)
	UI.Name(frame, "firststeps.plate")
	frame:SetHeight(HEIGHT)
	frame:SetFrameStrata("MEDIUM")
	frame:EnableMouse(false)
	UI.InteractPrompt.DressPlate(frame, HEIGHT)
	frame.head = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	frame.head:SetPoint("TOPLEFT", PAD, -9)
	frame.head:SetWordWrap(false)
	frame.name = UI.Text(frame, "GameFontNormalLarge", C.gold)
	frame.name:SetPoint("BOTTOMLEFT", PAD, 10)
	frame.name:SetWordWrap(false)
	frame.tick = frame:CreateTexture(nil, "ARTWORK")
	frame.tick:SetSize(20, 20)
	frame.tick:SetAtlas("common-icon-checkmark")
	frame.tick:SetPoint("BOTTOMLEFT", PAD, 9)
	frame.line = UI.Text(frame, "GameFontHighlight", C.text)
	frame.line.keySize = 22
	frame.line:SetPoint("LEFT", frame.name, "RIGHT", 16, 0)
	frame.line:SetWordWrap(false)
	frame:Hide()
	UI.AddRoot(frame, true)
end

-- Whether a game window is open (the game's panels, its Game Menu): the plate waits.
local function GameWindow()
	if type(GetUIPanel) == "function" then
		for _, where in ipairs({ "left", "center", "right", "doublewide", "fullscreen" }) do
			local ok, panel = pcall(GetUIPanel, where)
			if ok and panel then
				return true
			end
		end
	end
	local menu = rawget(_G, "GameMenuFrame")
	return type(menu) == "table" and menu.IsShown and menu:IsShown() or false
end

-- Whether anything covers the screen or a fight is on (promise 2).
function Plate.Covered()
	if InCombatLockdown() or (UnitAffectingCombat and UnitAffectingCombat("player")) then
		return true
	end
	if UI.InteractPrompt and UI.InteractPrompt.Covered and UI.InteractPrompt.Covered() then
		return true
	end
	local guide = UI.Setup and UI.Setup.Frame and UI.Setup.Frame()
	if guide and guide:IsShown() then
		return true
	end
	return GameWindow()
end

-- What the plate shows now: { step, done } or nil.
function Plate.Now()
	local FS = ns.FirstSteps
	if not part.on or Plate.Covered() then
		return nil
	end
	local just = FS.justDone
	if just and FS.Step(just.key).plate and GetTime() - just.at < FS.TICK_SHOW then
		return { step = FS.Step(just.key), done = true }
	end
	FS.justDone = nil
	local key = FS.Current()
	local step = key and FS.Step(key)
	if step and step.plate then
		return { step = step }
	end
	return nil
end

local function Draw(now)
	if not frame then
		Make()
	end
	local step = now.step
	frame.head:SetText(("First Steps · %d of 6"):format(step.index) .. (now.done and "" or "   ·   Skip: FamiliarPad › Home"))
	frame.name:ClearAllPoints()
	if now.done then
		frame.tick:Show()
		frame.name:SetPoint("LEFT", frame.tick, "RIGHT", 8, 0)
		frame.name:SetTextColor(GREEN[1], GREEN[2], GREEN[3], 1)
		frame.line:SetText("")
		frame.line:Hide()
	else
		frame.tick:Hide()
		frame.name:SetPoint("BOTTOMLEFT", PAD, 10)
		frame.name:SetTextColor(C.gold[1], C.gold[2], C.gold[3], 1)
		frame.line:SetText(step.line())
		frame.line:Show()
	end
	frame.name:SetText(step.name)
	local width = (now.done and 28 or 0) + (frame.name:GetStringWidth() or 0)
		+ (now.done and 0 or 16 + (frame.line:GetStringWidth() or 0))
	width = math.max(width, frame.head:GetStringWidth() or 0)
	frame:SetWidth(math.floor(width + 2 * PAD))
	frame:ClearAllPoints()
	frame:SetPoint("TOP", UIParent, "TOP", 0, -TOP)
	frame:Show()
end

local shownKey
-- Each frame: show or hide, and count the play the step is shown (promise 5).
function Plate.Update(elapsed)
	local now = Plate.Now()
	if not now then
		if frame and frame:IsShown() then
			frame:Hide()
		end
		shownKey = nil
		return
	end
	Draw(now)
	local key = now.step.key .. (now.done and ":done" or "")
	if key ~= shownKey then
		shownKey = key
		ns.Log("ui", "first steps plate: %s%s", now.step.name, now.done and " ticked" or "")
	end
	if not now.done then
		ns.FirstSteps.Played(elapsed or 0)
	end
end

function Plate.Frame()
	return frame
end

-- The row of six (the guide's strip and Home, one helper: rule 9), as the rail's sections
-- (FamiliarPad's look, spec A; the author, 12 Dec: the boxed chips didn't match): names on the frame, the
-- step now (or Home's focus) the lit pill in the game's gold focus glow; a done step has the tick,
-- the rest their number.
local CHIP_H, CHIP_GAP = 34, 4
function Plate.Chips(parent, name)
	local row = CreateFrame("Frame", nil, parent)
	UI.Name(row, name or "firststeps.chips")
	row:SetHeight(CHIP_H)
	row.chips = {}
	local previous
	for index, step in ipairs(ns.FIRST_STEPS) do
		local chip = UI.Tab(row, function() end, "firststeps.chip", true)
		chip:SetHeight(CHIP_H)
		UI.DressTab(chip, "rail")
		chip.step = step
		chip.number = index
		UI.TabShow(chip, index .. "  " .. step.name, false, "common-icon-checkmark")
		chip:SetWidth(math.floor(chip.label:GetStringWidth() + 46))
		if previous then
			chip:SetPoint("LEFT", previous, "RIGHT", CHIP_GAP, 0)
		else
			chip:SetPoint("LEFT", 0, 0)
		end
		previous = chip
		row.chips[index] = chip
	end
	return row
end
-- Plate.ShowChips(row, at, focus): at, the step now (its key); focus, Home's focus (its number):
-- the lit one is the focus when given, else the step now.
function Plate.ShowChips(row, at, focus)
	local done = ns.FirstSteps.Saved().done
	local width = 0
	for index, chip in ipairs(row.chips) do
		local key = chip.step.key
		local lit = focus ~= nil and index == focus or (focus == nil and key == at)
		UI.TabShow(chip, done[key] and chip.step.name or (index .. "  " .. chip.step.name), lit, done[key] and "common-icon-checkmark" or nil)
		local color = lit and C.gold or (done[key] and C.text or C.muted)
		chip.label:SetTextColor(color[1], color[2], color[3], 1)
		chip:SetWidth(math.floor(chip.label:GetStringWidth() + (done[key] and 46 or 24)))
		chip.lit = lit
		width = width + chip:GetWidth() + CHIP_GAP
	end
	row:SetWidth(math.max(1, width - CHIP_GAP))
end

-- The driver: a frame of its own that is always shown, so the plate can come back by itself.
driver = CreateFrame("Frame", nil, UIParent)
UI.Name(driver, "firststeps.driver")
driver:SetScript("OnUpdate", function(_, elapsed) Plate.Update(elapsed) end)
function part.Enable()
	driver:Show()
end
function part.Disable()
	driver:Hide()
	if frame then
		frame:Hide()
	end
	shownKey = nil
end
