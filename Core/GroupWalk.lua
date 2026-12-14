-- Walk Group Frames (the author, 11 Dec): the game's own L1 walk over the party and raid frames, on a
-- button he picks, since FamiliarPad's targeting holds L1. Hold the special action's button: its
-- press targets where the walk stands (the last member it targeted, else the top-left frame), and
-- while it is held the bare D-pad steps over the frames as the screen shows them and targets
-- each, in a fight too. Let go, the D-pad is as before.
--
-- Facts (1.60.1.71346, docs/facts/group-walk.md):
--   The game's walk is GroupTargeting (blizzard_gamepadtargeting/grouptargeting.lua): its pointer
--   (SmartNavigation) on CompactRaidFrameContainer or CompactPartyFrame, grid navigation with
--   wrapping, each step Click()s the frame, which targets its unit. The friendly targeting bar
--   (friendlytargetingactionbar.lua) starts it while L1 is held, in a raid, with raid-style party
--   frames, or with GamepadUsePartyTargeting off; it starts on the target's frame, else top-left.
--   All of it is the game's own Lua: driving it from an add-on would taint the pointer that every
--   game window uses (the author's rule on the game's windows). So FamiliarPad walks on its own secure
--   header, the way Healer {dpad} moves its pick (Core/Healer.lua), and targets with "/target".
--   A snippet can't ask where a frame is or which unit is the target (restrictedenvironment.lua),
--   and secure frames don't move in a fight, so the steps are worked out out of a fight from where
--   the frames are and kept on the header: "walk-<dir>-<unit>" for every unit and direction.
--
-- In FamiliarPad (nothing bound in a fight, rule 3):
--   While the special action is on a button, the four D-pad buttons are FamiliarPad's. The header
--   holds "walkbtn" (the held button's number in GetGamePadState), "walkset" (its set) and "walkat"
--   (where the walk stands); the press (Core/Press.lua) walks when that button is held and the set
--   pressed is its set. Off its button, nothing of it is left on the header.

local _, ns = ...

-- Its part (Core/Lifecycle.lua). Setup makes the walk's secure button once, out of a fight, the first
-- time FamiliarPad is on (a login in a fight: when it ends), so the macro always finds it.
local part = ns.Part("GroupWalk")

local header = ns.pressHeader

-- Each way the D-pad points (ns.DPAD_DIRS) as a step on the screen.
local DIRS = { up = { 0, 1 }, down = { 0, -1 }, left = { -1, 0 }, right = { 1, 0 } }

-- Until it is put on a button, the walk is on {lt} + {lb} held (the author, 13 Dec: healers get the
-- walk with nothing to set up, and the {lb} set stays the player's own). Only what is held is read:
-- the press there is whatever is bound on {lt} + {lb}. With FamiliarPad's targeting only, since the
-- shoulder is the game's without it.
ns.defaults.groupWalkHold = true
local HOLD_LAYER, HOLD_SPOT = "LT", "lb"
function ns.GroupWalkHold()
	return ns.db ~= nil and ns.db.groupWalkHold ~= false and ns.OwnTargeting ~= nil and ns.OwnTargeting()
end
function ns.SetGroupWalkHold(on)
	ns.db.groupWalkHold = on and true or false
	ns.Log("ui", "Walk Group Frames on {lt} + {lb}: %s", on and "On" or "Off")
	ns.ApplyBinds("Walk Group Frames hold " .. (on and "on" or "off"))
end

-- Where the walk's held button is: the special action's set and button, the first place found;
-- on no button, {lt} + {lb} (third value true: the hold it has by itself).
function ns.GroupWalkPlace()
	local layer, spot = ns.SpecialPlace("GROUPWALK")
	if layer then
		return layer, spot
	end
	if ns.GroupWalkHold() then
		return HOLD_LAYER, HOLD_SPOT, true
	end
	return nil
end
function ns.GroupWalkTakes()
	return ns.GroupWalkPlace() ~= nil
end

-- The steps --------------------------------------------------------------------------------

-- (Pure, tested.) From each frame { unit, x, y, w, h } (screen centre and size), the frame each
-- direction steps to: the nearest ahead (no more off to the side than ahead, a frame out of line
-- costing twice its distance); past the edge it wraps to the farthest in that line, as the game's
-- pointer wraps. nil: nothing that way.
function ns.WalkSteps(frames)
	local steps = {}
	for _, from in ipairs(frames) do
		steps[from.unit] = {}
		for dir, way in pairs(DIRS) do
			local slack = (way[1] ~= 0 and from.w or from.h) / 4
			local best, bestScore, wrap, wrapScore
			for _, to in ipairs(frames) do
				if to ~= from then
					local dx, dy = to.x - from.x, to.y - from.y
					local ahead = dx * way[1] + dy * way[2]
					local aside = math.abs(dx * way[2] - dy * way[1])
					if ahead > slack and aside <= ahead then
						local score = ahead + 2 * aside
						if not bestScore or score < bestScore then
							best, bestScore = to, score
						end
					elseif ahead < -slack then
						local score = 2 * aside + ahead
						if not wrapScore or score < wrapScore then
							wrap, wrapScore = to, score
						end
					end
				end
			end
			local to = best or wrap
			steps[from.unit][dir] = to and to.unit or nil
		end
	end
	return steps
end

-- (Pure, tested.) The frame the walk starts on: the top row's leftmost.
function ns.WalkFirst(frames)
	local first
	for _, frame in ipairs(frames) do
		if not first or frame.y > first.y + first.h / 4
			or (math.abs(frame.y - first.y) <= first.h / 4 and frame.x < first.x) then
			first = frame
		end
	end
	return first and first.unit or nil
end

-- A unit the walk may stop on: you, a party member or a raid member (no pets).
local function Member(unit)
	return type(unit) == "string" and (unit == "player" or unit:match("^party%d$") or unit:match("^raid%d+$"))
		and UnitExists(unit) and true or false
end

-- The game's group frames shown now, under a root, a few levels down.
local function Collect(frame, list, seen, depth)
	if not frame or depth > 4 or not frame.IsVisible or not frame:IsVisible() then
		return
	end
	local unit = frame.unit
	if Member(unit) and not seen[unit] then
		local x, y = frame:GetCenter()
		local scale = frame:GetEffectiveScale() or 1
		local w, h = frame:GetWidth() or 0, frame:GetHeight() or 0
		if x and y and w > 0 and h > 0 then
			seen[unit] = true
			table.insert(list, { unit = unit, x = x * scale, y = y * scale, w = w * scale, h = h * scale })
		end
	end
	-- (Game.Children leaves the game's forbidden frames out: any call on one errors.)
	for _, child in ipairs(ns.Game.Children(frame)) do
		Collect(child, list, seen, depth + 1)
	end
end
-- (root: the game's frame the walked frames are in, for the walk's hint under it, UI/WalkHint.lua.)
local function ShownFrames()
	local list, seen = {}, {}
	local root
	if IsInRaid and IsInRaid() then
		root = rawget(_G, "CompactRaidFrameContainer")
		Collect(root, list, seen, 0)
	end
	if #list == 0 then
		root = rawget(_G, "CompactPartyFrame")
		Collect(root, list, seen, 0)
	end
	if #list == 0 and not (IsInRaid and IsInRaid()) then
		root = rawget(_G, "PartyFrame")
		Collect(rawget(_G, "PlayerFrame"), list, seen, 3)
		Collect(root, list, seen, 0)
	end
	return list, #list > 0 and root or nil
end

-- With no frame of the game's shown (another add-on's frames): the group's own order, you first,
-- a raid by its groups. Up / Down step one, Left / Right one group of five in a raid.
local function OrderSteps()
	local order = {}
	if IsInRaid and IsInRaid() then
		local byGroup = {}
		for index = 1, 40 do
			local unit = "raid" .. index
			if UnitExists(unit) then
				local group = 1
				if GetRaidRosterInfo then
					local _, _, subgroup = GetRaidRosterInfo(index)
					group = subgroup or 1
				end
				table.insert(byGroup, { unit = unit, group = group, index = index })
			end
		end
		table.sort(byGroup, function(a, b)
			if a.group ~= b.group then
				return a.group < b.group
			end
			return a.index < b.index
		end)
		for _, entry in ipairs(byGroup) do
			table.insert(order, entry.unit)
		end
	else
		table.insert(order, "player")
		for index = 1, 4 do
			if UnitExists("party" .. index) then
				table.insert(order, "party" .. index)
			end
		end
	end
	local steps, count = {}, #order
	local jump = (IsInRaid and IsInRaid()) and 5 or 1
	for at, unit in ipairs(order) do
		local function Step(by)
			return count > 1 and order[(at - 1 + by) % count + 1] or nil
		end
		steps[unit] = { up = Step(-1), down = Step(1), left = Step(-jump), right = Step(jump) }
	end
	return steps, order[1]
end

-- Out of a fight: the steps from where the frames are now, written on the header.
local written = {}
local function Clear()
	for name in pairs(written) do
		header:SetAttribute(name, nil)
	end
	wipe(written)
end
local function Write(name, value)
	header:SetAttribute(name, value)
	written[name] = true
end
local walkFrames, walkRoot = 0, nil
local function Sync(why)
	if InCombatLockdown() then
		return false
	end
	Clear()
	walkRoot = nil
	if not header:GetAttribute("walkbtn") or not (IsInGroup and IsInGroup()) then
		return false
	end
	local frames
	frames, walkRoot = ShownFrames()
	local steps, first
	if #frames > 0 then
		steps, first = ns.WalkSteps(frames), ns.WalkFirst(frames)
	else
		steps, first = OrderSteps()
	end
	walkFrames = #frames
	local count = 0
	for unit, ways in pairs(steps) do
		count = count + 1
		Write("walkin-" .. unit, true)
		for dir, to in pairs(ways) do
			Write("walk-" .. dir .. "-" .. unit, to)
		end
	end
	Write("walkfirst", first)
	local at = header:GetAttribute("walkat")
	if at and not steps[at] then
		header:SetAttribute("walkat", nil)
	end
	ns.Log("bind", "Walk Group Frames: %d members, %s (%s)", count,
		#frames > 0 and "as the frames are shown" or "in the group's order", why or "roster")
	return true
end
function ns.GroupWalkSync(why)
	local done = Sync(why)
	ns.Send("GROUP_WALK")
	return done
end
function ns.GroupWalkFrames()
	return walkFrames
end
-- The game's frame the walked frames are in (nil: none of the game's shown, or nobody to walk).
function ns.GroupWalkRoot()
	return walkRoot
end
-- Whether the walk's hold is down now, as the press reads it (Core/Press.lua PRESS): its button
-- held and the set held with it. For Lua only (the hint); the press asks the pad itself.
function ns.GroupWalkHeld()
	local button = header:GetAttribute("walkbtn")
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	local down = state and state.buttons
	if not (button and down and down[button]) then
		return false
	end
	local function Down(name)
		return down[header:GetAttribute(name) or 0] == true
	end
	local lt, rt = Down("lt"), Down("rt")
	local set = (lt and rt and "lr-") or (lt and "l-") or (rt and "r-") or "n-"
	if set == "n-" and ns.OwnTargeting() then
		local lb, rb = Down("lb"), Down("rb")
		set = (lb and rb and "lbrb-") or (lb and "lb-") or (rb and "rb-") or set
	end
	return set == header:GetAttribute("walkset") or set == header:GetAttribute("walkalso")
end

-- The secure side ---------------------------------------------------------------------------

-- The special action's own button: its press targets where the walk stands.
local START = [[
	if not down then
		return false
	end
	local at = control:GetAttribute("walkat")
	if not (at and control:GetAttribute("walkin-" .. at) and UnitExists(at)) then
		at = control:GetAttribute("walkfirst")
	end
	if at and UnitExists(at) then
		control:SetAttribute("walkat", at)
		self:SetAttribute("macrotext", "/target " .. at)
		self:SetAttribute("padline-last", "walk " .. at)
	else
		self:SetAttribute("macrotext", "")
		self:SetAttribute("padline-last", "walk: nobody there")
	end
]]
local start
local function Start()
	if not start and not InCombatLockdown() then
		start = CreateFrame("Button", "FamiliarPadGroupWalk", UIParent, "SecureActionButtonTemplate,SecureHandlerBaseTemplate")
		start:SetSize(1, 1)
		start:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -20, 20)
		start:RegisterForClicks("AnyDown")
		start:SetAttribute("useOnKeyDown", true)
		start:SetAttribute("type", "macro")
		start:SetAttribute("macrotext", "")
		if not pcall(SecureHandlerWrapScript, start, "OnClick", header, START) then
			ns.Log("error", "Walk Group Frames: the game refused the button's snippet")
		end
	end
	return start
end
part.Setup = Start

ns.SPECIALS.GROUPWALK = {
	text = "Walk Group Frames",
	icon = "Interface\\Icons\\Spell_Holy_PrayerOfHealing02",
	Macro = function()
		Start()
		return "/click FamiliarPadGroupWalk LeftButton 1"
	end,
}

-- From ns.ApplyBinds, out of a fight: which button walks, then the steps.
local function ButtonNumber(spot)
	local entry = ns.SPOT[spot]
	local index = entry and C_GamePad and C_GamePad.ButtonBindingToIndex and C_GamePad.ButtonBindingToIndex(entry.key)
	return index and index + 1 or nil
end
function ns.GroupWalkApply(active)
	local layer, spot = ns.GroupWalkPlace()
	if not active then
		layer, spot = nil, nil
	end
	if layer and ns.SpecialPlace("GROUPWALK") then
		Start()
	end
	local set = layer and ns.LAYER_ATTRIBUTE[layer]
	header:SetAttribute("walkbtn", spot and ButtonNumber(spot) or nil)
	header:SetAttribute("walkset", set or nil)
	-- (On a shoulder's own bare set with FamiliarPad's targeting, a press with the shoulder held is
	-- that shoulder's set.)
	header:SetAttribute("walkalso", set == "n-" and (spot == "lb" or spot == "rb") and (spot .. "-") or nil)
	if not layer then
		header:SetAttribute("walkat", nil)
	end
	ns.GroupWalkSync("binds")
end

-- The frames move or the group changes: the steps again, once the game has laid its frames out.
local again = 0
local function SyncSoon(why)
	if not header:GetAttribute("walkbtn") then
		return
	end
	ns.GroupWalkSync(why)
	again = again + 1
	local mine = again
	part.After(0.5, function()
		if mine == again then
			ns.GroupWalkSync(why)
		end
	end)
end
part.On("GROUP_ROSTER_UPDATE", function() SyncSoon("roster") end)
part.On("PLAYER_ENTERING_WORLD", function() SyncSoon("entering the world") end)
part.On("PLAYER_REGEN_ENABLED", function() SyncSoon("after the fight") end)
part.On("EDIT_MODE_LAYOUTS_UPDATED", function() SyncSoon("Edit Mode") end)

-- The game's L1 hint ---------------------------------------------------------------------------
-- Under raid-style party frames the game shows an L1 prompt for its own walk (RaidTargeting
-- FreeSelection's footer). While FamiliarPad holds L1 the game's walk never starts, so the prompt
-- points at nothing: made clear, as Controller Forever does (Skins.lua), never hidden or
-- rewired, since the game's prompt footers are part of its controller handling (the author's own
-- exception to the windows rule, 11 Dec). Back to as it was once FamiliarPad lets L1 go.
local hintHooked, hintCleared = false, false
local function HintLegend()
	local selection = rawget(_G, "RaidTargetingFreeSelection")
	local footer = type(selection) == "table" and selection.raidTargetingFooter
	local legend = type(footer) == "table" and footer.inputLegend
	return type(legend) == "table" and legend.SetAlpha and legend or nil
end
function ns.FamiliarPadHoldsL1()
	return ns.SpotButton and ns.SpotButton("lb") ~= nil or false
end
function ns.GameL1Hint()
	local legend = HintLegend()
	if not legend then
		return nil
	end
	local hold = ns.FamiliarPadHoldsL1()
	if hold then
		if legend:GetAlpha() ~= 0 then
			legend:SetAlpha(0)
		end
		hintCleared = true
		if not hintHooked and legend.HookScript then
			hintHooked = true
			part.HookScript(legend, "OnShow", function(self)
				if ns.FamiliarPadHoldsL1() then
					self:SetAlpha(0)
				end
			end)
		end
	elseif hintCleared then
		legend:SetAlpha(1)
		hintCleared = false
	end
	return hold and "clear" or "shown"
end
-- (Read only, for /fpad check.)
function ns.GameL1HintState()
	local legend = HintLegend()
	if not legend then
		return nil
	end
	return legend:GetAlpha() == 0 and "clear" or "shown"
end
local hintAgain = 0
local function HintSoon()
	ns.GameL1Hint()
	hintAgain = hintAgain + 1
	local mine = hintAgain
	part.After(1, function()
		if mine == hintAgain then
			ns.GameL1Hint()
		end
	end)
end
part.Listen("BINDS_APPLIED", HintSoon)
part.On("GROUP_ROSTER_UPDATE", HintSoon)
part.On("PLAYER_ENTERING_WORLD", HintSoon)
-- On again: what was missed while off (the roster, Edit Mode, who holds L1: the binds went out before the
-- part was on) is looked at once more.
function part.Enable()
	SyncSoon("on again")
	HintSoon()
end
-- Off: the game's L1 hint as the game has it (FamiliarPad holds no L1 with Gamepad mode off).
function part.Disable()
	local legend = HintLegend()
	if legend and hintCleared then
		legend:SetAlpha(1)
	end
	hintCleared = false
end
