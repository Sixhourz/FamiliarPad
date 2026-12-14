-- Walk Group Frames' hint under the group frames (the author, 14 Dec: the game's small {lb} picture
-- there should say the walk's real buttons). Core/GroupWalk.lua has the walk.
--
-- Facts (1.60.1.71346, docs/facts/group-walk.md): the game's picture is one prompted binding with a
-- fixed key (raidtargetdpad.lua 6856500, GAMEPAD_SHOULDER_LEFT, no words) in a footer hung from
-- CompactRaidFrameContainer or CompactPartyFrame, shown in a raid or with raid-style party frames
-- while no game window is open; while the game's walk runs, GroupTargeting's footer says the D-pad
-- selects (grouptargeting.lua 6856505, GAMEPAD_DPAD + ACTION_LABEL_SELECT). The key can't be
-- changed without writing in the game's prompted binding, so the game's picture stays clear
-- (ns.GameL1Hint) and this row of FamiliarPad's, in the game's look (UI.HintRow), sits where it was.
--
-- Promises.
--  1. It names the walk's hold as the binds are now: {lt} + {lb} on no button, else the set and
--     button the special action is on.
--  2. While the hold is down it says the D-pad selects, in the game's word.
--  3. It shows wherever the walk works (the author's pick, 14 Dec): in a group with somebody to walk
--     to and a frame of the game's to hang from, raid-style or not. Not alone, not with the walk
--     off, not while a window of the game's is open, not with Gamepad mode off.
--  4. Nothing of the game's is written: a frame of FamiliarPad's, anchored under the game's.
--
-- Done when seen in the game: in a party the row under the party frames shows {lt} + {lb}; holding
-- both it says {dpad} Select; with the special action on Square it shows Square; a game window
-- open, it is gone.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("WalkHint")
local UI = ns.UI
local Row = UI.HintRow

local Hint = {}
UI.WalkHint = Hint

local row, text, driver
local anchored, said

local function Make()
	if row then
		return row
	end
	row = Row.New(UIParent, "walkhint")
	row:SetFrameStrata("MEDIUM") -- (as the game sets its own legend there)
	text = UI.Text(row, "GameFontNormal")
	text.keySize = Row.ICON
	return row
end

-- What the row says now: the D-pad's prompt while the hold is down, else the hold's buttons.
function Hint.Words()
	local layer, spot = ns.GroupWalkPlace()
	if not layer then
		return nil
	end
	if ns.GroupWalkHeld() then
		return UI.HintText("dpad", ns.GameText("ACTION_LABEL_SELECT", "Select")), true
	end
	return ns.LayerTitle(layer, spot), false
end

-- Whether it shows now, and under which frame of the game's.
function Hint.Wanted()
	if not (part.on and ns.GroupWalkTakes() and IsInGroup and IsInGroup()) then
		return nil
	end
	local root = ns.GroupWalkRoot()
	if not (root and ns.pressHeader:GetAttribute("walkfirst") and ns.Game.Shown(root)) then
		return nil
	end
	if ns.Game.WindowUp() then
		return nil
	end
	return root
end

function Hint.Update()
	local root = Hint.Wanted()
	if not root then
		if row then
			row:Hide()
		end
		return
	end
	Make()
	if anchored ~= root then
		-- (The game's own attachment: the legend's TOPLEFT on its frame's BOTTOMLEFT.)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", root, "BOTTOMLEFT", 0, 0)
		anchored = root
	end
	local words = Hint.Words()
	if words ~= said then
		text:SetText(words)
		Row.Lay(row, { text })
		said = words
	end
	row:Show()
end

function Hint.Shown()
	return row ~= nil and row:IsShown() and row or nil
end
function Hint.Text()
	return said
end
function Hint.Under()
	return anchored
end

-- A game window opening and the hold going down are no event of FamiliarPad's: looked at five times a
-- second, and only in a group with the walk on.
local function Drive()
	local on = part.on and ns.GroupWalkTakes() and IsInGroup and IsInGroup() and true or false
	if on and not driver then
		driver = CreateFrame("Frame", nil, ns.Layer)
		local since = 0
		driver:SetScript("OnUpdate", function(_, elapsed)
			since = since + elapsed
			if since >= 0.2 then
				since = 0
				Hint.Update()
			end
		end)
	end
	if driver then
		driver:SetShown(on)
	end
	Hint.Update()
end

part.Listen("GROUP_WALK", Drive)
part.Listen("BINDS_APPLIED", Drive)
-- (Off: hidden, its driver stopped. On: looked at again.)
part.Enable = Drive
part.Disable = Drive
part.Listen("DEVICE_CHANGED", function()
	said = nil
	Hint.Update()
end)
