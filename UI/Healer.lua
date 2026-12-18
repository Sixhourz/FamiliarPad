-- Healer {dpad} on the screen (Core/Healer.lua): a green edge round the pick's party frame, and the
-- name of who the next heal goes to above the D-pad on FamiliarPad's bar (UI/Bar.lua draws the bare
-- D-pad's slots as the picker's arrows).
--   The edge is a frame of FamiliarPad's per party frame, made out of a fight and anchored to the
--   game's frame without touching it; it shows and hides as the pick changes, in a fight too.
--   With no party frame to find (another unit frame addon), nothing is drawn there and the tab
--   says the name on the bar is the only mark.
-- Facts (Controller Forever, HealFocus.lua findUnitFrame): the party frames are PartyFrame's
-- MemberFrame1 to 4, CompactPartyFrameMember1 to 5 (the raid-style ones), or PartyMemberFrame1 to
-- 4; each names its unit as .displayedUnit, .unit or its "unit" attribute.

local _, ns = ...

-- Its part (Core/Lifecycle.lua). No Setup: the edges are made out of a fight on the roster's and the
-- healer's changes, which come again after a fight (tests/test_setup_reload.lua shows it without one).
local part = ns.Part("HealerEdge")
local UI = ns.UI
local C = UI.COLOR

local Edge = {}
UI.HealerEdge = Edge

local function FrameUnit(frame)
	local unit = frame.displayedUnit or frame.unit or (frame.GetAttribute and frame:GetAttribute("unit"))
	return type(unit) == "string" and unit or nil
end

-- Every party frame of the game's there is now.
local function Frames()
	local list = {}
	local party = _G.PartyFrame
	for index = 1, 4 do
		local frame = party and party["MemberFrame" .. index]
		if frame then
			table.insert(list, frame)
		end
	end
	for index = 1, 5 do
		table.insert(list, _G["CompactPartyFrameMember" .. index])
	end
	for index = 1, 4 do
		table.insert(list, _G["PartyMemberFrame" .. index])
	end
	return list
end

-- Two units the same person: the same token, or (for "focus") the same GUID.
local function Same(a, b)
	if a == b then
		return true
	end
	local ga, gb = UnitGUID and UnitGUID(a), UnitGUID and UnitGUID(b)
	-- (A GUID can be secret, 18 Dec: then it can't be compared, so the two can't be told the same.)
	if ns.Secret(ga) or ns.Secret(gb) then
		return false
	end
	return ga ~= nil and ga == gb
end

-- The game's party frame showing a unit, or nil.
function Edge.FrameOf(unit)
	if not unit then
		return nil
	end
	for _, frame in ipairs(Frames()) do
		local shows = FrameUnit(frame)
		if shows and frame:IsVisible() and Same(shows, unit) then
			return frame
		end
	end
	return nil
end
-- Whether any of the game's party frames is shown (in a party).
function Edge.Found()
	for _, frame in ipairs(Frames()) do
		if FrameUnit(frame) and frame:IsVisible() then
			return true
		end
	end
	return false
end

local edges = {} -- by the game's frame
local function Make(frame)
	local edge = edges[frame]
	if edge or InCombatLockdown() then
		return edge
	end
	edge = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(edge, "healer.edge")
	edge:SetFrameStrata("HIGH")
	edge:SetPoint("TOPLEFT", frame, "TOPLEFT", -2, 2)
	edge:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 2, -2)
	UI.Outline(edge, 2, C.green)
	edge:Hide()
	edges[frame] = edge
	return edge
end
-- (Out of a fight: an edge for every party frame there is, so one can show in a fight.)
-- (For the tests: the edge made for a party frame, or nil.)
function Edge.Made(frame)
	return edges[frame]
end
local function MakeAll()
	if InCombatLockdown() then
		return
	end
	for _, frame in ipairs(Frames()) do
		if FrameUnit(frame) then
			Make(frame)
		end
	end
end

local shown
-- The edge on the pick's frame now, and only there.
function Edge.Update()
	local frame = Edge.FrameOf(ns.HealerPick and ns.HealerPick())
	local edge = frame and (edges[frame] or Make(frame))
	if shown and shown ~= edge then
		shown:Hide()
	end
	if edge then
		edge:Show()
	end
	shown = edge
end
function Edge.Shown()
	return shown ~= nil and shown:IsShown() and shown or nil
end

part.Listen("HEALER_PICK", Edge.Update)
part.Listen("HEALER_CHANGED", function()
	MakeAll()
	Edge.Update()
end)
part.On("GROUP_ROSTER_UPDATE", function()
	MakeAll()
	Edge.Update()
end)
part.On("PLAYER_FOCUS_CHANGED", Edge.Update)
-- On again: a roster or healer change missed while off (the binds went out before the part was on).
function part.Enable()
	MakeAll()
	Edge.Update()
end
