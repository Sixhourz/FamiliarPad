-- The hold timer (held list item 14, the author 11 Dec: "you can't tell how long a Hold takes"). While a
-- button with a Hold is held, a ring fills round its slot on the bar over the Hold Time; it is full
-- exactly when letting go would do the Hold, then it glows and the Hold's picture takes the slot's
-- middle until the button is let go (UI/BarSlot.lua, Slot.HoldTimer). The author chose, 3:00 PM: on the
-- bar at first, and a setting to also show a small copy under the crosshair.
--
-- It follows the press clock's own counts (Core/Press.lua sends HOLD_CLOCK as the secure code sets
-- "padline-pending" and "padline-ticks"), never a guess: the game's state driver looks every 0.2 s,
-- one count each, so between two counts the ring creeps on toward the next and never reaches it;
-- it is only drawn full once the counts say it is a Hold (Controller Forever's Hold Ring does the
-- same, ControllerForever_LongPress.lua). Only drawing, nothing secure: it works in a fight, and
-- runs every frame only while a Hold is being held.
--
-- The setting, Keybindings › Config › Hold Timer: On the Bar (the default), On the Bar and by the
-- Crosshair, Off.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode; off, a hold timer showing stops.)
local life = ns.Part("HoldTimer")
local UI = ns.UI

local Hold = {}
UI.HoldTimer = Hold

ns.defaults.holdTimer = "both" -- (the author, 11 Dec 4:21 PM: "good defaults", with the crosshair copy on)
ns.defaults.holdTimerDelay = 2 -- clock counts (0.2 s each) before the ring shows (the author, 11 Dec 4:08 PM)
Hold.DELAYS = { { 1, "0.2 s" }, { 2, "0.4 s" }, { 3, "0.6 s" } }
Hold.MODES = { { "bar", "On the Bar" }, { "both", "Bar and Crosshair" }, { "off", "Off" } }
local COUNT = 0.2 -- (the game's state driver: one look, one count, every 0.2 s)
-- (The copy on the crosshair: the game's swing timer's size round the dot, gamepadreticle.xml
-- 6429359 l.9-10, which draws the same press-and-hold ring art.)
-- Its size is a setting (the author, 11 Dec 5:21 PM): Small is the swing timer's.
Hold.CROSS_SIZES = { { 26, "Small" }, { 36, "Medium" }, { 48, "Large" } }
Hold.CROSS_DEFAULT = 26
ns.defaults.holdTimerCrossSize = Hold.CROSS_DEFAULT
function Hold.CrossSize()
	return ns.db and ns.db.holdTimerCrossSize or Hold.CROSS_DEFAULT
end
-- (The Hold's picture inside it, round, filling the ring's hole: 15 of the ring's 26.)
local CROSS_ICON = 15 / 26
local ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local holds = {} -- by spot, while held: { layer, ticks, need, look (when the last count came), slot }
local newest -- the spot held last: the copy by the crosshair shows it
local driver = CreateFrame("Frame")
Hold.driver = driver -- (the tests run its drawing)
local cross

function Hold.Mode()
	return ns.db and ns.db.holdTimer or "both"
end
function Hold.Delay()
	return ns.db and ns.db.holdTimerDelay or 2
end

-- How far the hold is, 0 to 1, and whether letting go does the Hold now.
local function Progress(entry, now)
	if entry.ticks >= entry.need then
		return 1, true
	end
	local part = math.min(math.max(0, (now - entry.look) / COUNT), 0.95)
	return (entry.ticks + part) / entry.need, false
end
Hold.Progress = Progress

-- The copy on the crosshair (the author, 11 Dec 4:25 PM): the ring alone, centred on the game's
-- crosshair dot (GamepadReticle) at the size of the game's own swing timer there, drawn just over
-- it, else on the middle of the screen. Nothing of the game's crosshair is touched: FamiliarPad's own
-- frame only sits on it. The Hold's picture sits in the ring's middle, over the dot, dim while the
-- ring fills and bright once letting go does the Hold (the author, 11 Dec 4:48 PM: "missing a spell icon
-- in the middle"); the game's own swing timer fades the dot out while it shows, so the dot hidden
-- under a ring is the game's own look too.
local function Cross()
	if cross then
		return cross
	end
	cross = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(cross, "holdtimer.cross")
	cross:SetFrameStrata("MEDIUM") -- (the crosshair is LOW)
	cross:EnableMouse(false)
	-- (A round slot of its own, holding nothing and drawing nothing: only its ring shows, drawn as
	-- on the bar, UI.Slot.HoldTimer.)
	cross.slot = UI.Slot.Make(cross, nil, false)
	cross.slot:SetPoint("CENTER")
	for _, region in ipairs({ cross.slot:GetRegions() }) do
		region:SetAlpha(0)
	end
	cross.slot.over:SetAlpha(0)
	local holder = CreateFrame("Frame", nil, cross)
	holder:SetAllPoints()
	holder:SetFrameLevel(cross.slot:GetFrameLevel() + 10) -- (over the ring's frames)
	cross.icon = holder:CreateTexture(nil, "ARTWORK")
	cross.icon:SetPoint("CENTER")
	cross.mask = holder:CreateMaskTexture()
	cross.mask:SetTexture(ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	cross.mask:SetAllPoints(cross.icon)
	cross.icon:AddMaskTexture(cross.mask)
	cross.icon:Hide()
	cross:Hide()
	return cross
end
-- (Sized as it shows, so a changed setting takes at the next hold.)
local function SizeCross(frame)
	local size = Hold.CrossSize()
	if frame.size == size then
		return
	end
	frame.size = size
	frame:SetSize(size, size)
	UI.Slot.Size(frame.slot, size / 1.62, "rest")
	if frame.slot.holdTimer then
		frame.slot.holdTimer:SetSize(size, size)
	end
	frame.icon:SetSize(size * CROSS_ICON, size * CROSS_ICON)
end
local function PlaceCross()
	local frame = Cross()
	SizeCross(frame)
	frame:ClearAllPoints()
	local reticle = _G.GamepadReticle
	local ok, x = false, nil
	if reticle and reticle.GetCenter then
		ok, x = pcall(reticle.GetCenter, reticle)
	end
	if ok and type(x) == "number" then
		frame:SetPoint("CENTER", reticle, "CENTER", 0, 0)
	else
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	end
end

local function Draw()
	local now = GetTime()
	local any = false
	for spot, entry in pairs(holds) do
		any = true
		local progress, ready = Progress(entry, now)
		if entry.slot then
			UI.Slot.HoldTimer(entry.slot, progress, ready)
		end
		if cross and spot == newest and cross:IsShown() then
			UI.Slot.HoldTimer(cross.slot, progress, ready)
			cross.icon:SetAlpha(ready and 1 or 0.55)
		end
	end
	if not any then
		driver:SetScript("OnUpdate", nil)
	end
end

local function Stop(spot)
	local entry = holds[spot]
	if not entry then
		return
	end
	holds[spot] = nil
	if entry.slot then
		UI.Slot.HoldTimer(entry.slot, nil)
	end
	if spot == newest and cross then
		UI.Slot.HoldTimer(cross.slot, nil)
		cross:Hide()
		newest = nil
		if UI.Crosshair then
			UI.Crosshair.Cover(false) -- (the crosshair look shows again)
		end
	end
end

local function Start(spot, layer, ticks, need)
	local mode = Hold.Mode()
	if mode == "off" then
		return
	end
	local Bar = UI.Bar
	local slot = Bar and Bar.SlotOf and Bar.SlotOf(layer, spot)
	local hold = ns.HoldAction(layer, spot)
	holds[spot] = { layer = layer, ticks = ticks or 0, need = math.max(1, need or 3), look = GetTime(), slot = slot }
	if mode == "both" then
		PlaceCross()
		UI.Slot.HoldMark(cross.slot, nil)
		cross.slot.holdAction = nil -- (the slot's own middle stays empty: the picture is cross.icon)
		cross.icon:SetShown(type(hold) == "table" and UI.ShowIcon(cross.icon, hold) or false)
		cross:Show()
		newest = spot
		if UI.Crosshair then
			UI.Crosshair.Cover(true) -- (the crosshair look fades under it, as the game's dot under its swing timer)
		end
	end
	Draw()
	driver:SetScript("OnUpdate", ns.Metered("HoldTimer", Draw))
end

-- From Core/Press.lua: a button's press clock changed. pending: the press is kept for its Hold.
function Hold.Clock(spot, layer, pending, ticks, need)
	local entry = holds[spot]
	if not pending then
		Stop(spot)
		return
	end
	if not entry then
		-- (Not before Hold Timer Delay's counts, or the Hold's own if fewer: a tap acts on the
		-- release anyway, and a ring flashing on every tap was noise. The author, 11 Dec 4:05 PM; how
		-- long, his setting, 4:08 PM.)
		if (ticks or 0) >= math.min(Hold.Delay(), math.max(1, need or 3)) then
			Start(spot, layer, ticks, need)
		end
		return
	end
	if ticks ~= entry.ticks then
		entry.ticks, entry.look = ticks, GetTime()
	end
	entry.need = math.max(1, need or entry.need)
end
life.Listen("HOLD_CLOCK", function(_, spot, layer, pending, ticks, need)
	Hold.Clock(spot, layer, pending, ticks, need)
end)

function life.Disable()
	for spot in pairs(holds) do
		Stop(spot)
	end
end

function Hold.SetMode(mode)
	ns.db.holdTimer = mode
	for spot in pairs(holds) do
		Stop(spot)
	end
end
