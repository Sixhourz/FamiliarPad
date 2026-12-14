-- The cast ring on the crosshair (the author, 11 Dec 10:51 PM; board CastRing, "Build it as drawn" 12 Dec
-- 11:14 PM CT): every spell you cast with a cast time or a channel shows as a ring round the game's
-- crosshair, the spell's picture in its middle, so your eyes can stay on the fight.
--
--   A cast fills clockwise from the top over its cast time; a channel (green) starts full and
--   drains back. The end of the ring is tinted red by your latency (Latency Shading): a press
--   there still starts the next spell in time. Pushback steps the ring back and leaves a faint
--   trail of how far for half a second. Interrupted or failed: red, the picture greyed and the
--   game's word under it for half a second, then it fades. Finished: full, the game's
--   casting-complete glow, then it fades in 0.3 s. A spell that can't be interrupted fills steel.
--
-- It reads the cast as FamiliarPad's cast bar does (UI/CastBar.lua, CastBar.Read and
-- CastBar.LatencySeconds), so the ring and the bar never disagree, and it shows with the bar, with the
-- game's bar or alone (Show: None). The art is the game's own press-and-hold ring, as the hold timer
-- and the game's swing timer use it (gamepadpressandhold.blp 8525024: track, glow, spinner tip; the
-- casting-complete glow), with FamiliarPad's HoldRing.tga as the moving fill. It sits on the game's
-- crosshair (GamepadReticle) and hides with it while the mouse pointer shows; the game's own swing
-- timer (26 units) keeps playing inside it, the picture drawn smaller then so both read. It only
-- draws: nothing is bound or cast, so it works in a fight, and it runs every frame only while a
-- cast, or its fade, shows.
--
-- The settings, Interface › Cast Bar › On the Crosshair: Crosshair Cast Ring (On at first, the author
-- 10:53 PM) and Ring Size (Small 32, Medium 40, Large 52 units).

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("CastRing")
local UI = ns.UI

local Ring = {}
UI.CastRing = Ring

ns.defaults.cast.ring = true
ns.defaults.cast.ringSize = 40
Ring.SIZES = { { 32, "Small" }, { 40, "Medium" }, { 52, "Large" } }

local RING = "Interface\\AddOns\\FamiliarPad\\Media\\Ring\\HoldRing"
local ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local COLOURS = {
	cast = { 0.941, 0.706, 0.298 }, -- (FamiliarPad's cast bar's own cast colour)
	channel = { 0.498, 0.820, 0.498 }, -- (and its channel green: the author, 10:59 PM)
	steel = { 0.78, 0.82, 0.88 }, -- (can't be interrupted)
	failed = { 1, 0.341, 0.278 },
	lag = { 1, 0.24, 0.16 },
	ghost = { 1, 0.47, 0.35 },
}
local LAG_ALPHA, GHOST_ALPHA = 0.55, 0.35
local ICON, ICON_SWING = 0.46, 0.36 -- (the picture to the ring; smaller while the game's swing ring plays)
local GHOST_TIME, STOP_TIME, FADE_TIME = 0.5, 0.5, 0.3
-- (FamiliarPad's cast bar, UI/CastBar.lua, keeps the same times and colours: one look, two places.)
Ring.TIMES = { ghost = GHOST_TIME, stop = STOP_TIME, fade = FADE_TIME, ghostAlpha = GHOST_ALPHA }
Ring.COLOURS = COLOURS

local function Set(key)
	local set = ns.db and ns.db.cast
	if set and set[key] ~= nil then
		return set[key]
	end
	return ns.defaults.cast[key]
end
Ring.Set = Set

local frame
local state -- { name, icon, start, finish, channel, locked, test } while a cast shows
local after -- { kind = "done" | "failed" | "gone", at = GetTime() } while it ends
local ghost -- { from, to, at } after a pushback

-- A ring that fills, drawn the game's own way: a texture with a radial progress bar, as the game's
-- swing timer draws this same ring (gamepadreticle.xml 6429359 l.22-23: the LoadBar's RadialProgressBar,
-- startOffset 0.5 = from the top, filling clockwise as its spinner tip turns -360). It was a cooldown's
-- swipe set again each frame; in the game that drew the part of the ring ahead of the tip, so the fill
-- behind it seemed to vanish part way (the author's screenshots, 14 Dec).
--   fromTop: the part from the top round to the point, clockwise (a cast's fill, a channel's lag).
--   Not: the part from the point round to the top (the lag at a cast's end).
local function Sweep(sweep, share, colour, alpha)
	share = math.max(0, math.min(1, share))
	sweep:SetShown(share > 0.001)
	sweep.bar:SetVertexColor(colour[1], colour[2], colour[3], alpha or 1)
	sweep.bar:SetRadialProgressBarPercent(sweep.fromTop and share or (1 - share))
end

local function NewSweep(parent, level, fromTop)
	local sweep = CreateFrame("Frame", nil, parent)
	sweep:SetAllPoints()
	sweep:SetFrameLevel(parent:GetFrameLevel() + level)
	sweep.fromTop = fromTop and true or false
	sweep.bar = sweep:CreateTexture(nil, "ARTWORK")
	sweep.bar:SetTexture(RING)
	sweep.bar:SetAllPoints()
	sweep.bar:SetRadialProgressBarStartOffset(0.5)
	-- (From the point to the top is the same ring turned the other way from the top.)
	sweep.bar:SetRadialProgressBarReverse(not fromTop)
	sweep.bar:SetRadialProgressBarPercent(0)
	sweep:Hide()
	return sweep
end
Ring.Share = function(sweep) -- (how much of the ring a sweep shows, from where it starts)
	return sweep:IsShown() and sweep.bar:GetRadialProgressBarPercent() or 0
end

-- (The progress bars' rings and level plate use the same ring, rule 9: UI/ProgressBars.lua.)
Ring.NewSweep, Ring.Sweep, Ring.ART = NewSweep, Sweep, RING

local function Make()
	frame = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(frame, "castring")
	frame:SetFrameStrata("MEDIUM") -- (the crosshair is LOW; the hold timer's copy is MEDIUM too)
	frame:EnableMouse(false)
	frame.track = frame:CreateTexture(nil, "BACKGROUND")
	frame.track:SetAtlas("gamepad-press&hold-loadbar-bg")
	frame.track:SetAllPoints()
	frame.grow = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	frame.grow:SetAtlas("gamepad-press&hold-loadbar-glw-bg")
	frame.grow:SetAllPoints()
	frame.grow:SetAlpha(0)
	frame.lagEnd = NewSweep(frame, 1, false) -- (a cast's lag: the last part, up to the top)
	frame.lagStart = NewSweep(frame, 1, true) -- (a channel's: the first part, from the top)
	frame.ghost = NewSweep(frame, 2, true)
	frame.fill = NewSweep(frame, 3, true)
	frame.top = CreateFrame("Frame", nil, frame)
	frame.top:SetAllPoints()
	frame.top:SetFrameLevel(frame:GetFrameLevel() + 6)
	frame.full = frame.top:CreateTexture(nil, "ARTWORK")
	frame.full:SetTexture(RING)
	frame.full:SetAllPoints()
	frame.tip = frame.top:CreateTexture(nil, "OVERLAY")
	frame.tip:SetAtlas("gamepad-press&hold-spinnertip")
	frame.tip:SetAllPoints()
	frame.glow = frame.top:CreateTexture(nil, "OVERLAY", nil, 1)
	frame.glow:SetAtlas("gamepad-hud-actionbar-casting-complete-glow")
	frame.glow:SetBlendMode("ADD")
	frame.glow:SetPoint("CENTER")
	frame.icon = frame.top:CreateTexture(nil, "ARTWORK", nil, 1)
	frame.icon:SetPoint("CENTER")
	frame.mask = frame.top:CreateMaskTexture()
	frame.mask:SetTexture(ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	frame.mask:SetAllPoints(frame.icon)
	frame.icon:AddMaskTexture(frame.mask)
	frame.time = UI.Text(frame.top, "GameFontHighlightSmall", UI.COLOR.text)
	frame.time:SetPoint("TOP", frame, "BOTTOM", 0, -2)
	frame:Hide()
	return frame
end

local function Reticle()
	local reticle = _G.GamepadReticle
	if type(reticle) == "table" and reticle.GetObjectType then
		return reticle
	end
end

-- Where it sits and how big: centred on the game's crosshair, else where the game puts it.
local function Place()
	local size = Set("ringSize") or 40
	frame:SetSize(size, size)
	frame.glow:SetSize(size * 1.25, size * 1.25)
	frame:ClearAllPoints()
	local reticle = Reticle()
	if reticle then
		frame:SetPoint("CENTER", reticle, "CENTER", 0, 0)
	else
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, 90)
	end
end

-- Whether the game's crosshair shows now (it hides while the mouse pointer shows); a test cast on
-- the Cast Bar page shows either way.
local function Seen()
	local reticle = Reticle()
	if not reticle or (state and state.test) then
		return true
	end
	local icons = reticle.Icons
	return reticle:IsShown() and (not icons or icons:IsShown())
end

local function Picture(size)
	local reticle = Reticle()
	local swing = reticle and reticle.SwingTimer
	local share = (swing and swing.IsShown and swing:IsShown()) and ICON_SWING or ICON
	frame.icon:SetSize(size * share, size * share)
end

local function TimeText(now)
	local when = Set("time")
	if not state or when == "off" then
		return ""
	end
	local left = math.max(0, state.finish - now)
	if when == "total" then
		return ("%.1f / %.1f"):format(left, state.finish - state.start)
	end
	return ("%.1f"):format(left)
end

-- The share of the ring the fill covers now (a channel's drains), and how far the cast is.
local function Shares(now)
	local span = math.max(state.finish - state.start, 0.001)
	local done = math.max(0, math.min(1, (now - state.start) / span))
	return state.channel and (1 - done) or done, done
end
Ring.Shares = function(now) return state and Shares(now or GetTime()) end

local function DrawCast(now)
	local fill, done = Shares(now)
	local colour = state.locked and COLOURS.steel or (state.channel and COLOURS.channel or COLOURS.cast)
	Sweep(frame.fill, fill, colour)
	frame.full:Hide()
	frame.glow:Hide()
	frame.tip:Show()
	frame.tip:SetVertexColor(1, 1, 1)
	frame.tip:SetRotation(-fill * 2 * math.pi) -- (it rides the fill's front edge, clockwise)
	frame.grow:SetAlpha(done)
	-- Latency Shading: the end of the cast tinted red.
	local lag = Set("latency") and state.lag or 0
	frame.lagEnd:SetShown(false)
	frame.lagStart:SetShown(false)
	if lag > 0.001 then
		if state.channel then
			Sweep(frame.lagStart, lag, COLOURS.lag, LAG_ALPHA)
		else
			Sweep(frame.lagEnd, 1 - lag, COLOURS.lag, LAG_ALPHA)
		end
	end
	-- Pushback: a faint trail from where the ring was, for half a second.
	if ghost and now - ghost.at < GHOST_TIME then
		Sweep(frame.ghost, ghost.from, COLOURS.ghost, GHOST_ALPHA * (1 - (now - ghost.at) / GHOST_TIME))
	else
		ghost = nil
		frame.ghost:Hide()
	end
	frame.time:SetText(TimeText(now))
	frame.icon:SetDesaturated(false)
	frame.icon:SetAlpha(1)
end

local function Cover(on)
	if UI.Crosshair and UI.Crosshair.Cover then
		UI.Crosshair.Cover(on, "cast")
	end
end

local function Finish()
	state, after, ghost = nil, nil, nil
	if frame then
		frame:SetScript("OnUpdate", nil)
		frame:Hide()
	end
	Cover(false)
end

local function OnUpdate()
	local now = GetTime()
	Picture(frame:GetWidth())
	frame:SetAlpha(1)
	if after then
		local gone = now - after.at
		local hold = after.kind == "failed" and STOP_TIME or 0
		if gone >= hold + FADE_TIME then
			Finish()
			return
		end
		frame:SetAlpha(gone <= hold and 1 or (1 - (gone - hold) / FADE_TIME))
	elseif state then
		if now >= state.finish and state.test then
			if Ring.testing then
				state.start, state.finish = now, now + 2 -- (the test cast runs over and over)
			else
				Finish()
				return
			end
		end
		DrawCast(now)
	end
	if not Seen() then
		frame:SetAlpha(0)
	end
end

-- A cast starts or changes (pushback): read it from the game.
function Ring.Start()
	if not Set("ring") or not part.on then
		return
	end
	local read = UI.CastBar.Read()
	if not read then
		return
	end
	local now = GetTime()
	if state and not state.test and state.name == read.name and state.channel == read.channel then
		-- (Pushback: the same cast, its end moved. Where it was, kept for the trail.)
		local before = Shares(now)
		state.start, state.finish, state.locked = read.start, read.finish, read.locked
		local nowShare = Shares(now)
		if math.abs(before - nowShare) > 0.005 then
			ghost = { from = before, at = now }
		end
		return
	end
	if not frame then
		Make()
	end
	state, after, ghost = read, nil, nil
	state.lag = math.min(1, UI.CastBar.LatencySeconds() / math.max(read.finish - read.start, 0.001))
	Place()
	frame.icon:SetTexture(read.icon or 136243) -- (the game's question mark when it gives none)
	frame:Show()
	Cover(true)
	OnUpdate()
	frame:SetScript("OnUpdate", OnUpdate)
	ns.Log("ui", "cast ring: %s %.1f s%s%s", read.name, read.finish - read.start, read.channel and " (channel)" or "",
		read.locked and " (can't be interrupted)" or "")
end

-- A cast ends. kind: "done" (it went off: the glow), "failed" (interrupted or failed: red for half a
-- second, with the game's word), or nil (stopped otherwise: it only fades).
function Ring.Stop(kind, word)
	if not frame or not state or after then
		return
	end
	local now = GetTime()
	if kind == nil then
		-- (A cast that ran to its end went off; one stopped early was let go or moved away from.)
		kind = now >= state.finish - 0.15 and "done" or "gone"
	end
	after = { kind = kind, at = now }
	ghost = nil
	frame.ghost:Hide()
	frame.lagEnd:Hide()
	frame.lagStart:Hide()
	frame.fill:Hide()
	frame.tip:Hide()
	if kind == "done" then
		frame.full:SetVertexColor(unpack(state.locked and COLOURS.steel or (state.channel and COLOURS.channel or COLOURS.cast)))
		frame.full:Show()
		frame.glow:Show()
		frame.grow:SetAlpha(1)
		frame.time:SetText("")
	elseif kind == "failed" then
		frame.full:SetVertexColor(unpack(COLOURS.failed))
		frame.full:Show()
		frame.glow:Hide()
		frame.icon:SetDesaturated(true)
		frame.time:SetText(word or _G.INTERRUPTED or "Interrupted")
	else
		frame.full:Hide()
		frame.glow:Hide()
		frame.time:SetText("")
	end
	state = nil
end

-- Interface › Cast Bar's live preview: a test cast of 2 seconds, over and over, on the ring too.
function Ring.Test(on)
	Ring.testing = on or nil
	if not on then
		if state and state.test then
			Finish()
		end
		return
	end
	if not Set("ring") or (state and not state.test) then
		return
	end
	if not frame then
		Make()
	end
	local now = GetTime()
	state, after, ghost = { name = "Test Cast", icon = 136243, start = now, finish = now + 2, channel = false, test = true, lag = 0.1 }, nil, nil
	Place()
	frame.icon:SetTexture(state.icon)
	frame:Show()
	Cover(true)
	OnUpdate()
	frame:SetScript("OnUpdate", OnUpdate)
end

function Ring.Apply()
	if not Set("ring") or not part.on then
		Finish()
		return
	end
	if frame and frame:IsShown() then
		Place()
	end
	if Ring.testing and not state then
		Ring.Test(true)
	end
end

function Ring.Frame()
	return frame
end
function Ring.State()
	return state, after
end

local function Player(fn)
	return function(_, unit, ...)
		if unit == "player" then fn(...) end
	end
end
for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START",
	"UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" }) do
	part.On(event, Player(Ring.Start))
end
part.On("UNIT_SPELLCAST_STOP", Player(function() Ring.Stop() end))
part.On("UNIT_SPELLCAST_CHANNEL_STOP", Player(function() Ring.Stop() end))
part.On("UNIT_SPELLCAST_INTERRUPTED", Player(function() Ring.Stop("failed", _G.INTERRUPTED or "Interrupted") end))
part.On("UNIT_SPELLCAST_FAILED", Player(function()
	if not UnitCastingInfo("player") and not UnitChannelInfo("player") then
		Ring.Stop("failed", _G.FAILED or "Failed")
	end
end))
part.On("PLAYER_ENTERING_WORLD", function() Ring.Apply() end)
function part.Enable()
	Ring.Apply()
end
part.Disable = part.Enable
