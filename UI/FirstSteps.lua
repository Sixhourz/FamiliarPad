-- The plate while playing, at the top centre (or beside the game's bag), on the Interact Prompt's plate
-- (UI.InteractPrompt.DressPlate, rule 9). It says two kinds of thing, one at a time:
--   What's New hints (Core/Hints.lua): "New", then the thing's name in the game's yellow and its line,
--     once, the first clear moment after the player met it; gone after about 10 s or the next press, the
--     time left drawn round the plate's edge (UI.PromptPlate.Timer).
--   New to a Controller? (Core/FirstSteps.lua), while the player has started them: "New to a
--     Controller? · 2 of 4", then the step's name and its short facts with the buttons' pictures. On a
--     tick the name shows in green with a tick for 1.5 s, then the next step.
-- A hint comes first; the step comes back after it.
--
-- A plain frame: it takes no button and never changes what a press does. It shows only while playing:
-- never in a fight, with FamiliarPad's window or another of its screens, a ring, the Main Menu, Quick
-- Bind, Edit Mode, the first-launch window or the Game Menu, in a vehicle or a cinematic. A step also
-- waits under any game window; a hint only under a full-screen one (it may be about the bag or the
-- spellbook, which are open). Seconds a step is shown count to the five minutes that move it on.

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
local BESIDE = 16 -- (from the bag's side)
local FADE_IN, FADE_OUT = 0.2, 0.3
local GREEN = { 0.275, 0.788, 0.353, 1 }

local frame, driver
local showing -- the hint on the plate: { hint, t, out, buttons }

local function Make()
	frame = CreateFrame("Frame", nil, ns.Layer)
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
	-- (A hint's time left, round the edge: the prompts' one timer, UI/PromptPlate.lua.)
	frame.timer = UI.PromptPlate.Timer(frame, HEIGHT)
	frame:Hide()
	UI.AddRoot(frame, true)
end

-- A game window open: wanted = the panels' places that count ("left", "fullscreen"...).
local function GameWindow(places)
	if type(GetUIPanel) == "function" then
		for _, where in ipairs(places) do
			local ok, panel = pcall(GetUIPanel, where)
			if ok and panel then
				return true
			end
		end
	end
	return false
end
local ALL_PANELS = { "left", "center", "right", "doublewide", "fullscreen" }
local FULL = { "fullscreen" }

-- Whether anything covers the screen or a fight is on. hint: covered for a hint (only a full-screen
-- game window counts).
function Plate.Covered(hint)
	if InCombatLockdown() or (UnitAffectingCombat and UnitAffectingCombat("player")) then
		return true
	end
	if UI.InteractPrompt and UI.InteractPrompt.Covered and UI.InteractPrompt.Covered() then
		return true
	end
	if ns.ScreenOpen and ns.ScreenOpen() then
		return true
	end
	local menu = rawget(_G, "GameMenuFrame")
	if type(menu) == "table" and menu.IsShown and menu:IsShown() then
		return true
	end
	return GameWindow(hint and FULL or ALL_PANELS)
end

-- The pad's buttons down now (the next press ends a hint, whoever has the pad).
local function Buttons()
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	return state and state.buttons or {}
end
local function NewPress(before)
	for index, down in pairs(Buttons()) do
		if down and not before[index] then
			return true
		end
	end
	return false
end

-- What the plate shows now: { hint } or { step, done } or nil.
function Plate.Now()
	if not part.on then
		return nil
	end
	if showing then
		return { hint = showing.hint }
	end
	local hint = ns.Hints.Next()
	if hint and not Plate.Covered(true) then
		showing = { hint = hint, line = ns.Hints.LineOf(hint), t = 0, buttons = {} }
		for index, down in pairs(Buttons()) do
			showing.buttons[index] = down
		end
		ns.Hints.Shown(hint.key)
		return { hint = hint }
	end
	local FS = ns.FirstSteps
	if Plate.Covered() then
		return nil
	end
	local just = FS.justDone
	if just and FS.Step(just.key) and GetTime() - just.at < FS.TICK_SHOW then
		return { step = FS.Step(just.key), done = true }
	end
	FS.justDone = nil
	local key = FS.Current()
	local step = key and FS.Step(key)
	if step then
		return { step = step }
	end
	return nil
end

-- Where it sits: beside the game's bag for the bag's hint (on its roomier side), else the top centre.
local function Place(now)
	frame:ClearAllPoints()
	local bag = now.hint and now.hint.where == "bag" and UI.GameBags and UI.GameBags.Frame()
	if bag and bag:IsShown() and bag:GetLeft() and bag:GetTop() then
		-- (In the plate's own units: it may be drawn smaller, UI.Fit.)
		local scale = bag:GetEffectiveScale() / frame:GetEffectiveScale()
		local own = frame:GetScale() or 1
		local left, right, top = bag:GetLeft() * scale, bag:GetRight() * scale, bag:GetTop() * scale
		local width = UIParent:GetWidth() / own
		local y = math.min(top - HEIGHT / 2, UIParent:GetHeight() / own - TOP)
		if left > width - right then
			frame:SetPoint("RIGHT", UIParent, "BOTTOMLEFT", math.max(frame:GetWidth(), left - BESIDE), y)
		else
			frame:SetPoint("LEFT", UIParent, "BOTTOMLEFT", math.min(width - frame:GetWidth(), right + BESIDE), y)
		end
		return
	end
	frame:SetPoint("TOP", UIParent, "TOP", 0, -TOP)
end

local function Draw(now)
	if not frame then
		Make()
	end
	local done = now.done
	if now.hint then
		frame.head:SetText("New")
	else
		frame.head:SetText(("New to a Controller? · %d of %d"):format(now.step.index, #ns.FIRST_STEPS)
			.. (done and "" or "   ·   Skip: FamiliarPad › Home"))
	end
	frame.name:ClearAllPoints()
	if done then
		frame.tick:Show()
		frame.name:SetPoint("LEFT", frame.tick, "RIGHT", 8, 0)
		frame.name:SetTextColor(GREEN[1], GREEN[2], GREEN[3], 1)
		frame.line:SetText("")
		frame.line:Hide()
	else
		frame.tick:Hide()
		frame.name:SetPoint("BOTTOMLEFT", PAD, 10)
		frame.name:SetTextColor(C.gold[1], C.gold[2], C.gold[3], 1)
		frame.line:SetText(now.hint and showing.line or now.step.line())
		frame.line:Show()
	end
	frame.name:SetText((now.hint or now.step).name)
	local width = (done and 28 or 0) + (frame.name:GetStringWidth() or 0)
		+ (done and 0 or 16 + (frame.line:GetStringWidth() or 0))
	width = math.max(width, frame.head:GetStringWidth() or 0)
	frame:SetWidth(math.floor(width + 2 * PAD))
	UI.Fit(frame, "firststeps.plate", frame:GetWidth(), HEIGHT) -- (UI/Fit.lua: the one sizing rule)
	Place(now)
	frame:Show()
end

-- A hint's time on the plate: in, about 10 s (or to the next press), out. A fight or a window over it
-- takes it away at once (it was seen).
local function HintTick(elapsed)
	showing.t = showing.t + elapsed
	if Plate.Covered(true) then
		showing = nil
		return false
	end
	if not showing.out and (showing.t >= ns.Hints.SHOW or NewPress(showing.buttons)) then
		showing.out = showing.t
		ns.Log("ui", "hint %s fades (%s)", showing.hint.key, showing.t >= ns.Hints.SHOW and "time" or "a press")
	end
	local alpha = math.min(1, showing.t / FADE_IN)
	-- (Its time left round the edge, full to gone over SHOW; held where it was as it fades.)
	frame.timer.Set(1 - (showing.out or showing.t) / ns.Hints.SHOW)
	if showing.out then
		alpha = math.max(0, 1 - (showing.t - showing.out) / FADE_OUT)
		if alpha <= 0 then
			showing = nil
			return false
		end
	end
	frame:SetAlpha(alpha)
	return true
end

-- Sets: a trigger held while it is the step ticks it (the pad itself is asked: the bar shows the set).
local function WatchSets()
	if ns.FirstSteps.Current() ~= "sets" or not UI.HeldLayer then
		return
	end
	local held = UI.HeldLayer()
	if held == "LT" or held == "LTRT" then ns.FirstSteps.Trigger("lt") end
	if held == "RT" or held == "LTRT" then ns.FirstSteps.Trigger("rt") end
end

local shownKey
-- Each frame: show or hide, and count the play a step is shown.
function Plate.Update(elapsed)
	WatchSets()
	local now = Plate.Now()
	if now then
		Draw(now)
		if now.hint and not HintTick(elapsed or 0) then
			now = Plate.Now() -- (the hint is over: the step, if any, at once)
			if now and not now.hint then
				Draw(now)
			end
		end
	end
	if not now then
		if frame and frame:IsShown() then
			frame:Hide()
		end
		shownKey = nil
		return
	end
	if not now.hint then
		frame:SetAlpha(1)
		frame.timer.Set(nil) -- (a step stays until done: no time)
	end
	local key = now.hint and ("hint " .. now.hint.key) or (now.step.key .. (now.done and ":done" or ""))
	if key ~= shownKey then
		shownKey = key
		ns.Log("ui", "plate: %s%s", (now.hint or now.step).name, now.done and " ticked" or "")
	end
	if now.step and not now.done then
		ns.FirstSteps.Played(elapsed or 0)
	end
end

function Plate.Frame()
	return frame
end
function Plate.Showing()
	return showing and showing.hint or nil
end
-- The line on the plate now (a hint's, for where it was met).
function Plate.ShowingLine()
	return showing and showing.line or nil
end

-- A row of chips (Home's What's New and New to a Controller?, one helper: rule 9), as the rail's
-- sections: names on the frame, the focus the lit pill in the game's gold focus glow; a done one has
-- the tick, the rest their number (an entry marked plain: neither).
local CHIP_H, CHIP_GAP = 34, 4
function Plate.Chips(parent, name, list)
	local row = CreateFrame("Frame", nil, parent)
	UI.Name(row, name or "firststeps.chips")
	row:SetHeight(CHIP_H)
	row.chips = {}
	row.list = list
	local previous
	for index, entry in ipairs(list) do
		local chip = UI.Tab(row, function() end, "firststeps.chip", true)
		chip:SetHeight(CHIP_H)
		UI.DressTab(chip, "rail")
		chip.entry = entry
		chip.number = index
		UI.TabShow(chip, entry.plain and entry.name or (index .. "  " .. entry.name), false, "common-icon-checkmark")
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
-- Plate.ShowChips(row, done, focus): done, key -> true (ticked); focus, the lit one's number (or nil).
function Plate.ShowChips(row, done, focus)
	local width = 0
	for index, chip in ipairs(row.chips) do
		local entry = chip.entry
		local ticked = not entry.plain and done[entry.key]
		local lit = focus ~= nil and index == focus
		UI.TabShow(chip, (ticked or entry.plain) and entry.name or (index .. "  " .. entry.name), lit, ticked and "common-icon-checkmark" or nil)
		local color = lit and C.gold or ((ticked or entry.plain) and C.text or C.muted)
		chip.label:SetTextColor(color[1], color[2], color[3], 1)
		chip:SetWidth(math.floor(chip.label:GetStringWidth() + (ticked and 46 or 24)))
		chip.lit = lit
		width = width + chip:GetWidth() + CHIP_GAP
	end
	row:SetWidth(math.max(1, width - CHIP_GAP))
end

-- The driver: a frame of its own that is always shown, so the plate can come back by itself.
driver = CreateFrame("Frame", nil, ns.Layer)
UI.Name(driver, "firststeps.driver")
-- With nothing on the plate it looks again only every IDLE_LOOK seconds (the author's /fpad perf, 18 Dec:
-- 0.03 to 0.08 ms a frame with First Steps long done, asking for the next hint every frame).
local IDLE_LOOK = 0.25
local idle = 0
function Plate.Drive(elapsed)
	if not showing and not (frame and frame:IsShown()) then
		idle = idle + elapsed
		if idle < IDLE_LOOK then
			return
		end
		elapsed = idle
	end
	idle = 0
	Plate.Update(elapsed)
end
driver:SetScript("OnUpdate", ns.Metered("FirstStepsPlate", function(_, elapsed) Plate.Drive(elapsed) end))
function part.Enable()
	driver:Show()
end
function part.Disable()
	driver:Hide()
	if frame then
		frame:Hide()
	end
	showing, shownKey = nil, nil
end
