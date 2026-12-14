-- Objectives: the game's own tracker in FamiliarPad's look (the author, 12 Dec 6:13 PM CT, plan E1:
-- "restyle it like the bag"; board ObjectivesTracker; spec doc, "Objectives: this zone's quests first,
-- in the game's own tracker"). Done the way the bag is dressed (UI/GameBags.lua): post-hooks only.
--
-- Promises (the spec's 1, 4 to 7):
--  1. Every press on the tracker stays the game's: View Objectives, the D-pad, {bottom} Focus and
--     Details, {left} Untrack, {top} Options, a quest's item. FamiliarPad binds nothing, never opens,
--     closes, hides, moves or rewrites a part of it: it draws its own words and fades the game's
--     parts with SetAlpha.
--  4. The Quests heading reads "Desolace · 3 Quests" (the zone, how many of its quests are tracked);
--     with none of this zone's tracked it is the game's own "Quests". A long name drops "Quests"
--     first, then is cut.
--  5. The other zones' quests are faded to half; this zone's are as the game draws them.
--  6. FamiliarPad's Look Off: the game's tracker exactly as the game draws it.
--  7. Only the Quests part: Profession, Achievements and the All Objectives heading are the game's.
--
-- Facts (docs/facts/tracker.md): the Quests part is QuestObjectiveTracker; its heading's words are
-- Header.Text (SetHeader, module.lua 5828602, set once); its blocks are by quest ID (block.id) in
-- usedBlocks, walked with EnumerateActiveBlocks; Update runs each layout. A quest's item button and
-- its map button are the module's own frames beside the block, not inside it, so they keep full
-- colour; the item button is the game's secure button and is never touched.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("GameTracker")
local UI = ns.UI

local GameTracker = {}
UI.GameTracker = GameTracker

local Quests = ns.Game.QuestTracker
local HALF = 0.5
local ROOM = 30 -- (the fold button at the heading's right)

local words -- FamiliarPad's heading words, on the game's heading (a font string: never a pointer stop)
local faded = setmetatable({}, { __mode = "k" }) -- the blocks FamiliarPad set the alpha of

function GameTracker.On()
	return ns.db and ns.db.tracker.look ~= false and part.on or false
end

-- "Desolace · 3 Quests", or nil when none of this zone's quests is tracked (the game's word then).
function GameTracker.Heading()
	local zone = ns.ZoneQuests.ZoneName()
	local count = ns.ZoneQuests.Count()
	if not zone or count == 0 then
		return nil
	end
	local word = count == 1 and "Quest" or ns.GameText("TRACKER_HEADER_QUESTS", "Quests")
	return ("%s · %d %s"):format(zone, count, word), ("%s · %d"):format(zone, count)
end

function GameTracker.Words()
	return words
end

local function MakeWords(module)
	local header = module.Header
	local text = header and header.Text
	if not text or words then
		return
	end
	words = header:CreateFontString(nil, "OVERLAY")
	local font, size, flags = text:GetFont()
	if font then
		words:SetFont(font, size, flags)
	else
		words:SetFontObject("GameFontNormal")
	end
	local r, g, b = text:GetTextColor()
	words:SetTextColor(r or 1, g or 0.82, b or 0)
	words:SetShadowOffset(1, -1)
	words:SetJustifyH("LEFT")
	words:SetWordWrap(false)
	words:SetMaxLines(1)
	words:SetPoint("LEFT", text, "LEFT", 0, 0)
	words:SetPoint("RIGHT", header, "RIGHT", -ROOM, 0)
	words:Hide()
end

-- The words, fitted: the whole, else without "Quests", else cut by the font string.
local function Fit(full, short)
	words:SetText(full)
	local room = words:GetWidth() or 0
	if room > 0 and (words:GetStringWidth() or 0) > room then
		words:SetText(short)
	end
end

function GameTracker.Refresh()
	local module = Quests()
	if not module then
		return
	end
	MakeWords(module)
	local on = GameTracker.On()
	local full, short
	if on then
		full, short = GameTracker.Heading()
	end
	local text = module.Header and module.Header.Text
	if words and text then
		if full then
			Fit(full, short)
			words:Show()
			text:SetAlpha(0)
		else
			words:Hide()
			text:SetAlpha(1)
		end
	end
	-- (Every block shown now: this zone's whole, the rest half. A block let go and taken again for
	-- another quest is set at the next layout.)
	local headings, zone = ns.ZoneQuests.Headings(), ns.ZoneQuests.ZoneName()
	local fadeOthers = on and full ~= nil
	if type(module.EnumerateActiveBlocks) == "function" then
		module:EnumerateActiveBlocks(function(block)
			local id = block.id
			local alpha = 1
			if fadeOthers and type(id) == "number" and not ns.ZoneQuests.Here(id, headings, zone) then
				alpha = HALF
			end
			if alpha ~= 1 or faded[block] then
				block:SetAlpha(alpha)
				faded[block] = alpha ~= 1 or nil
			end
		end)
	end
	if not on then
		for block in pairs(faded) do
			block:SetAlpha(1)
			faded[block] = nil
		end
	end
end

-- Interface › Combat Tools › Objectives › FamiliarPad's Look.
function GameTracker.SetLook(on)
	ns.db.tracker.look = on and true or false
	ns.Log("ui", "tracker look = %s", tostring(ns.db.tracker.look))
	GameTracker.Refresh()
end

-- /fpad check: what was found of the game's tracker, and what FamiliarPad draws on it.
function GameTracker.CheckLines()
	local module = Quests()
	if not module then
		return { "Objectives' look: the game's Quests part (Game.QuestTracker) isn't there" }
	end
	local text = module.Header and module.Header.Text
	local shown, half = 0, 0
	if type(module.EnumerateActiveBlocks) == "function" then
		module:EnumerateActiveBlocks(function(block)
			shown = shown + 1
			if (block:GetAlpha() or 1) < 1 then
				half = half + 1
			end
		end)
	end
	return { ("Objectives' look %s: the game's heading %q at alpha %.1f; FamiliarPad's %s; %d quests shown, %d faded"):format(
		ns.db.tracker.look ~= false and "On" or "Off", text and tostring(text:GetText()) or "missing", text and text:GetAlpha() or 0,
		words and words:IsShown() and ("%q"):format(words:GetText() or "") or "not shown", shown, half) }
end

-- (After the game's functions, never in their place.)
ns.AfterLoad(function()
	local module = Quests()
	if not module then
		ns.Log("ui", "the game's Quests tracker (Game.QuestTracker) isn't there: its look is left alone")
		return
	end
	MakeWords(module) -- (at login: nothing appears in the tracker later)
	if type(module.Update) == "function" then
		part.Hook(module, "Update", function() GameTracker.Refresh() end)
	end
	GameTracker.Refresh()
end)

part.Listen("ZONE_QUESTS_CHANGED", function() GameTracker.Refresh() end)
-- (Off: the game's heading as the game has it.)
function part.Enable()
	GameTracker.Refresh()
end
part.Disable = part.Enable
