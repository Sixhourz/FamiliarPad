-- Target Tooltip (the author, 11 Dec: "it should be configurable on/off with how long the tooltip stays"):
-- targeting something shows the game's unit tooltip for it, for a while, as the game's own
-- soft-target tooltip does for what the soft target lights. On by default.
--
-- Facts (docs/GAME_FACTS.md, "Target Tooltip"): Forever 1.60.1.71346 turns its own soft-target
-- tooltip off for enemies and friends in Gamepad mode (blizzard_gamepad/core.lua, temp CVars
-- SoftTargetTooltipEnemy / Friend = 0); what shows on the enemy under the crosshair is the game's
-- mouse-over tooltip, GameTooltip at its default anchor. So this is a tooltip of FamiliarPad's own,
-- as Controller Forever's (its own GameTooltipTemplate frame, never GameTooltip, which the
-- crosshair owns), at the game's default tooltip spot, or just above GameTooltip while that shows.
--   - One tooltip for one unit: while GameTooltip shows the target itself, ours waits hidden,
--     and shows for what is left of its time once GameTooltip lets go.
--   - In a fight too. Its health bar is hidden and its watch steps do nothing: the game hands it
--     the unit's health, a secret number there, which addon code can't compare or keep
--     (Controller Forever's errors and "Lua Taint" of 10-12 and 11-28 Nov).
--   - It hides with no target, while FamiliarPad's window or a ring is open, in a vehicle and in a
--     cinematic.
--   - With the game's Gamepad mode off it is off however it is set (the lifecycle, the author 14 Dec
--     "Everything off").

local _, ns = ...
local UI = ns.UI

local Tip = {}
UI.TargetTooltip = Tip
-- (Off with the game's Gamepad mode: Core/Lifecycle.lua. Its own switch stays inside (Tip.On), not the
-- part's: the ring's slice tooltips share this frame and show with the Target Tooltip set Off too.)
local part = ns.Part("TargetTooltip")

-- How long the game keeps its own soft-target tooltip, when this client says (it may not: no
-- Lua file of 71346 names SoftTargetTooltipDurationMs).
function Tip.GameSeconds()
	local ok, ms = pcall(GetCVar, "SoftTargetTooltipDurationMs")
	ms = ok and tonumber(ms or "") or nil
	return ms and ms > 0 and ms / 1000 or nil
end

-- Show For's choices: As the Game's Soft Target only where the game has that time.
function Tip.Choices()
	local list = {}
	if Tip.GameSeconds() then
		table.insert(list, { "game", "As the Game's Soft Target" })
	end
	for _, seconds in ipairs({ 3, 5, 10 }) do
		table.insert(list, { seconds, seconds .. " s" })
	end
	table.insert(list, { 0, "Until the Target Changes" })
	return list
end

function Tip.ShowFor()
	local value = ns.db.targetTooltipFor
	for _, choice in ipairs(Tip.Choices()) do
		if choice[1] == value then
			return value
		end
	end
	return Tip.GameSeconds() and "game" or 5
end

function Tip.SetShowFor(value)
	ns.db.targetTooltipFor = value
end

function Tip.On()
	return ns.db.targetTooltip ~= false
end

local function Seconds()
	local value = Tip.ShowFor()
	if value == "game" then
		return Tip.GameSeconds() or 5
	end
	return value
end

local frame
local token, endsAt = 0, nil

local function Nothing() end
local function QuietHealthBar(tip)
	local bar = tip.StatusBar or (tip:GetName() and _G[tip:GetName() .. "StatusBar"])
	if not bar then
		return
	end
	bar:SetScript("OnValueChanged", nil)
	bar:Hide()
	bar.SetWatch, bar.ClearWatch, bar.StopUpdates = Nothing, Nothing, Nothing
	part.Hook(bar, "Show", function(self) self:Hide() end)
end

-- Whether GameTooltip is showing the target itself (the crosshair is on it).
local function GameShowsTarget()
	if not (GameTooltip and GameTooltip:IsShown() and GameTooltip.GetUnit) then
		return false
	end
	local ok, _, unit = pcall(GameTooltip.GetUnit, GameTooltip)
	if not ok or unit == nil or ns.Secret(unit) then
		return false
	end
	local same, answer = pcall(UnitIsUnit, unit, "target")
	return same and not ns.Secret(answer) and answer == true
end

local function Blocked()
	if ns.ScreenIsOpen("Window") then
		return true
	end
	if ns.RingOpen and ns.RingOpen() then
		return true
	end
	if UnitInVehicle and UnitInVehicle("player") then
		return true
	end
	return Tip.cinematic == true
end

-- Fills it for the target, at the game's default tooltip spot, or just above GameTooltip while
-- that shows something else. (SetOwner empties a tooltip, and GameTooltip_SetDefaultAnchor
-- calls it, so a move is a fill again: done only when the spot changes.)
local function Fill(what)
	local above = GameTooltip ~= nil and GameTooltip:IsShown() and true or false
	if frame:IsShown() and frame.padlineAbove == above and what == nil then
		return
	end
	frame:SetOwner(UIParent, "ANCHOR_NONE")
	frame:ClearAllPoints()
	if above then
		frame:SetPoint("BOTTOMRIGHT", GameTooltip, "TOPRIGHT", 0, 4)
	elseif GameTooltip_SetDefaultAnchor then
		GameTooltip_SetDefaultAnchor(frame, UIParent)
	else
		frame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -(CONTAINER_OFFSET_X or 0) - 13, CONTAINER_OFFSET_Y or 70)
	end
	frame.padlineAbove = above
	if what then
		what(frame)
	else
		frame:SetUnit("target")
	end
	frame:Show()
end

local function Frame()
	if not frame then
		-- (Named: GameTooltipTemplate finds its lines by the tooltip's name. The one named
		-- tooltip the tests allow, with its lines.)
		frame = CreateFrame("GameTooltip", "FamiliarPadTargetTooltip", ns.Layer, "GameTooltipTemplate")
		pcall(QuietHealthBar, frame)
		frame:Hide()
		-- (Again a frame later: the game may name the unit just after it shows.)
		local function Again()
			Tip.Refresh()
			part.After(0, Tip.Refresh)
		end
		part.HookScript(GameTooltip, "OnShow", Again)
		part.HookScript(GameTooltip, "OnHide", Again)
	end
	return frame
end
Tip.Frame = Frame

function Tip.Hide()
	if frame then
		frame:Hide()
	end
end

-- The target's tooltip goes; a slice's stays (a new target while a ring is open).
local function HideTarget()
	if frame and not Tip.slice then
		frame:Hide()
	end
end

-- Shows it now if it should be up: a target, its time not over, nothing in the way.
function Tip.Refresh()
	if not frame or Tip.sample or Tip.slice then
		return
	end
	local wanted = Tip.On() and UnitExists("target") and endsAt ~= nil and (endsAt == 0 or GetTime() < endsAt)
	if not wanted or Blocked() or GameShowsTarget() then
		frame:Hide()
		return
	end
	Fill()
end

-- A new target: the time starts again.
function Tip.TargetChanged()
	token = token + 1
	local mine = token
	if not Tip.On() or not UnitExists("target") then
		endsAt = nil
		HideTarget()
		return
	end
	local seconds = Seconds()
	endsAt = seconds > 0 and GetTime() + seconds or 0
	Frame()
	HideTarget() -- (filled again for the new target)
	Tip.Refresh()
	if seconds > 0 then
		part.After(seconds, function()
			if mine == token then
				endsAt = nil
				HideTarget()
			end
		end)
	end
end

-- Live Preview (its page): the tooltip for what is targeted, or a sample to see where it sits.
function Tip.Preview(on)
	Frame()
	if not on then
		Tip.sample = nil
		Tip.Hide()
		return
	end
	Tip.sample = true
	Fill(function(tip)
		if UnitExists("target") then
			tip:SetUnit("target")
		else
			tip:SetText("Target Tooltip")
			tip:AddLine("Target something: its tooltip shows here.", 0.8, 0.8, 0.8, true)
		end
	end)
end

-- Ring slice tooltips (the author, 11 Dec 8:55 AM CT: "rings on hover of the slice don't have tooltips"):
-- the slice the stick lights shows its tooltip after a moment, beside the wheel on the slice's side,
-- in this same frame (the target's tooltip is hidden whenever a ring is open, so the two never show
-- together). Its lines are Choose Action's (UI.FillActionTip). Rings › Look › Slice
-- Tooltips, On by default; the Main Menu follows it. Tooltip Delay under it: how long the stick
-- rests on a slice before its tooltip shows (the author, 12 Dec: 0.05 s at first, it was 0.25 s).
Tip.SLICE_DELAYS = { { 0.05, "0.05 s" }, { 0.1, "0.1 s" }, { 0.25, "0.25 s" }, { 0.5, "0.5 s" } }
function Tip.SliceDelay()
	local look = ns.db and ns.db.ringLook
	return look and tonumber(look.tipDelay) or ns.defaults.ringLook.tipDelay or 0.05
end
local sliceToken = 0

function Tip.SliceOn()
	return not (ns.db and ns.db.ringLook and ns.db.ringLook.tips == false)
end

function Tip.SliceHide()
	sliceToken = sliceToken + 1
	if Tip.slice then
		Tip.slice = nil
		if frame then
			frame:Hide()
		end
	end
end

-- display: the ring's drawing; action: the lit slice's (nil: none lit); right: the slice is on the
-- wheel's right half, so the tooltip goes on the right.
function Tip.Slice(display, action, right)
	Tip.SliceHide()
	if not action or not Tip.SliceOn() then
		return
	end
	local mine = sliceToken
	part.After(Tip.SliceDelay(), function()
		if mine ~= sliceToken or not display:IsShown() then
			return
		end
		Frame()
		Tip.slice = true
		frame:SetOwner(UIParent, "ANCHOR_NONE")
		frame:ClearAllPoints()
		if right then
			frame:SetPoint("LEFT", display, "RIGHT", 12, 0)
		else
			frame:SetPoint("RIGHT", display, "LEFT", -12, 0)
		end
		UI.FillActionTip(frame, { action = action, text = action.text, about = action.about })
		if action.unusable and UI.GameRingUsable and not UI.GameRingUsable(action) then
			frame:AddLine(ns.Keys(UI.GameRingWhy(action) or ""), 0.6, 0.6, 0.6, true)
		end
		frame:Show()
	end)
end

-- Off: the target's tooltip, a slice's and the sample go.
function part.Disable()
	token = token + 1
	endsAt, Tip.sample, Tip.slice = nil, nil, nil
	sliceToken = sliceToken + 1
	Tip.Hide()
end

part.On("PLAYER_TARGET_CHANGED", function() Tip.TargetChanged() end)
part.On("CINEMATIC_START", function()
	Tip.cinematic = true
	Tip.Hide()
end)
part.On("CINEMATIC_STOP", function()
	Tip.cinematic = nil
	Tip.Refresh()
end)
part.On("UNIT_ENTERED_VEHICLE", function(_, unit)
	if unit == "player" then
		Tip.Hide()
	end
end)
