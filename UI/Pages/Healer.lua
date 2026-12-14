-- Targeting › Healer {dpad} (Core/Healer.lua): two rows, then what the D-pad does while it is on, as
-- a muted read-only list (as the Interact page's table), and a box under About saying who is picked
-- right now (board Healer, overseer, 11 Dec).
--   In a raid or alone the box says the D-pad does its own binds. With no party frame of the
--   game's to draw the green edge on (another unit frame addon), it says the name above the D-pad
--   on the bar is the only mark.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode, as the window.)
local part = ns.Part("HealerPage")
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local ASIDE_W = UI.COLUMN.aside

local page = { section = "Targeting", tab = "Healer {dpad}", title = "Healer {dpad}",
	sub = "In a party, {dpad} alone picks a member. Helpful spells go to the pick. The target stays." }
UI.HealerPage = page

local function InCombat()
	return InCombatLockdown() and "\nIn Combat: changes after the fight." or ""
end

-- What the D-pad does while it is on, in a party: { keys, does }.
UI.HEALER_MOVES = {
	{ "{dpadud}", "Next and previous member" },
	{ "{dleft}", "Yourself" },
	{ "{dright}", "Your focus, if in the party" },
}

-- A unit's name, grey with what keeps a spell off them (dead, offline, out of range).
function UI.HealerName(unit)
	local name = unit and UnitName(unit)
	if not name then
		return nil
	end
	local why = (UnitIsDead and UnitIsDead(unit) and "Dead") or (UnitIsConnected and not UnitIsConnected(unit) and "Offline")
		or (unit ~= "player" and UnitInRange and not UnitInRange(unit) and "Out of Range") or nil
	if why then
		return ("|cff9aa3ad%s · %s|r"):format(name, why), true
	end
	return name, false
end

-- The box's lines now: { title line, second line or nil }.
function UI.HealerNow()
	if not ns.HealerOn() then
		return "Off: {dpad} does its own binds.", nil
	end
	if not ns.HealerParty() then
		return IsInRaid and IsInRaid() and "In a raid: {dpad} does its own binds." or "Alone: {dpad} does its own binds.",
			"In a party it picks a member."
	end
	local members = 1
	for index = 1, 4 do
		if UnitExists("party" .. index) then
			members = members + 1
		end
	end
	local who = ns.HealerWho()
	local name = UI.HealerName(who) or ""
	local first = ("In a party of %d. Heals go to: %s%s"):format(members, name, who == "target" and " (Target)" or "")
	local second
	if UI.HealerEdge and not UI.HealerEdge.Found() then
		second = "No party frames found: the name above {dpad} on the bar is the only mark."
	end
	return first, second
end

-- Where its special action is: "Healer {dpad}: <buttons>" or Not Bound.
local function OnButton()
	return ns.WhereBound({ kind = "special", name = "HEALER" })
end

local function Refresh()
	local box = page.box
	if not box then
		return
	end
	local first, second = UI.HealerNow()
	box.now:SetText(first)
	box.other:SetText(second or "")
	box:SetHeight(math.ceil(12 + box.title:GetStringHeight() + 6 + box.now:GetStringHeight()
		+ (second and (4 + box.other:GetStringHeight()) or 0) + 12))
	if page.result then
		page.result:ClearAllPoints()
		page.result:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -14)
	end
	if page.button then
		page.button.does:SetText(OnButton())
	end
end

local ROWS = {
	{
		label = "Healer {dpad}",
		kind = "toggle",
		default = false,
		get = function() return ns.HealerOn() end,
		set = function(value)
			ns.SetHealer(value)
			Refresh()
		end,
		about = function()
			return "{dpad} alone picks a party member.\nHelpful spells go to the pick.\nThe target stays.\nA friendly target wins over the pick." .. InCombat()
		end,
	},
	{
		label = "Target Who You Pick",
		kind = "toggle",
		default = false,
		get = function() return ns.HealerTargetPick() end,
		set = function(value)
			ns.SetHealerTargetPick(value)
			Refresh()
		end,
		about = function()
			return "A pick also makes that member the target." .. InCombat()
		end,
	},
}

function page:Build(frame)
	UI.StandardPage(self, frame, { { { "In a Party", ROWS } } })
	-- What the D-pad does, read-only, under the rows: 14, muted, no focus.
	local last = self.rows[#self.rows].frame
	local list = CreateFrame("Frame", nil, last:GetParent())
	UI.Name(list, "page.healer")
	list:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -20)
	list:SetSize(self.columnWidth, 30 + 4 * S.smallRow)
	local title = UI.Text(list, "GameFontNormalSmall", C.muted)
	title:SetPoint("TOPLEFT", 0, 0)
	title:SetText("While it is on, in a party")
	local y = -24
	local lines = {}
	for _, move in ipairs(UI.HEALER_MOVES) do
		local keys = UI.Text(list, "GameFontHighlightSmall", C.muted)
		keys.keySize = 16 -- (one picture per line, inside the line's 28)
		keys:SetPoint("TOPLEFT", 8, y)
		keys:SetText(move[1])
		local does = UI.Text(list, "GameFontHighlightSmall", C.muted)
		does:SetPoint("TOPLEFT", 200, y)
		does:SetWidth(self.columnWidth - 208)
		does:SetJustifyH("LEFT")
		does:SetText(move[2])
		table.insert(lines, { keys = keys, does = does })
		y = y - S.smallRow
	end
	local onKeys = UI.Text(list, "GameFontHighlightSmall", C.muted)
	onKeys:SetPoint("TOPLEFT", 8, y)
	onKeys:SetText("On a button")
	local onDoes = UI.Text(list, "GameFontHighlightSmall", C.muted)
	onDoes:SetPoint("TOPLEFT", 200, y)
	onDoes:SetWidth(self.columnWidth - 208)
	onDoes:SetJustifyH("LEFT")
	onDoes:SetWordWrap(false)
	self.button = { keys = onKeys, does = onDoes }
	self.list, self.lines = list, lines

	-- The box under About: who heals go to right now.
	local aside = self.default:GetParent()
	local box = CreateFrame("Frame", nil, aside)
	UI.Name(box, "aside.healer")
	box:SetPoint("TOPLEFT", self.default, "BOTTOMLEFT", 0, -18)
	box:SetSize(ASIDE_W - 2 * S.pad, 92)
	UI.Background(box, C.box)
	box.title = UI.Text(box, "GameFontNormalSmall", C.muted)
	box.title:SetPoint("TOPLEFT", 12, -12)
	box.title:SetText("Right now")
	box.now = UI.Text(box, "GameFontHighlightSmall", C.text)
	box.now:SetPoint("TOPLEFT", box.title, "BOTTOMLEFT", 0, -6)
	box.now:SetWidth(ASIDE_W - 2 * S.pad - 24)
	box.now:SetJustifyH("LEFT")
	box.other = UI.Text(box, "GameFontHighlightSmall", C.muted)
	box.other:SetPoint("TOPLEFT", box.now, "BOTTOMLEFT", 0, -4)
	box.other:SetWidth(ASIDE_W - 2 * S.pad - 24)
	box.other:SetJustifyH("LEFT")
	self.box = box
	Refresh()
end

function page:Show()
	Refresh()
end

part.Listen("HEALER_PICK", function()
	if page.box and page.box:IsVisible() then
		Refresh()
	end
end)
part.Listen("HEALER_CHANGED", function()
	if page.box and page.box:IsVisible() then
		Refresh()
	end
end)
part.On("GROUP_ROSTER_UPDATE", function()
	if page.box and page.box:IsVisible() then
		Refresh()
	end
end)

UI.AddPage(page)
