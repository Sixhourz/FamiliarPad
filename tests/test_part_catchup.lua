-- What a part missed while Gamepad mode was off is caught up when it is on again (the second build's
-- step C3): its events are not heard while off, so each part's Enable looks again.
--   Walk Group Frames: the game's L1 hint goes back to the game's at off, and is cleared again at on.
--   Healer {dpad}: a pick whose unit left the group while off is you again at on.
--   The healer edges: a party frame that came while off gets its edge at on.

local made = {}
local function Global(name, value)
	_G[name] = value
	table.insert(made, name)
	return value
end

local legend

function BeforeLoad()
	legend = CreateFrame("Frame", nil, UIParent)
	Global("RaidTargetingFreeSelection", { raidTargetingFooter = { inputLegend = legend } })
	local member = Global("CompactPartyFrameMember1", CreateFrame("Button", nil, UIParent))
	member.unit = "party1"
	member:SetSize(72, 36)
	MOCK.group = "party"
	MOCK.units.party1, MOCK.unitNames.party1 = "Player-2", "Borgrim"
end

local function Wait(seconds)
	for _ = 1, math.floor(seconds * 10 + 0.5) do
		MOCK.Advance(0.1)
	end
	MOCK.Flush()
end

function Run(ns)
	local header = ns.pressHeader
	ns.SetOwnTargeting(true)
	Wait(2)
	check(ns.FamiliarPadHoldsL1(), "FamiliarPad holds L1 (its targeting)")
	equal(legend:GetAlpha(), 0, "the game's L1 hint is cleared")

	-- Off: the hint is the game's again; while off, the pick's unit leaves and a party frame comes.
	header:SetAttribute("healpick", "party1")
	MOCK.GamepadMode(false)
	Wait(2)
	equal(legend:GetAlpha(), 1, "off: the game's L1 hint as the game has it")
	MOCK.units.party1, MOCK.unitNames.party1 = nil, nil
	local member = Global("CompactPartyFrameMember2", CreateFrame("Button", nil, UIParent))
	member.unit = "party2"
	member:SetSize(72, 36)
	MOCK.units.party2, MOCK.unitNames.party2 = "Player-3", "Thrallina"
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	Wait(2)

	-- On: each is fresh with no other event.
	MOCK.GamepadMode(true)
	Wait(2)
	equal(legend:GetAlpha(), 0, "on again: the hint cleared again")
	equal(header:GetAttribute("healpick"), nil, "on again: the pick that left is you again")
	check(ns.UI.HealerEdge.Made(member) ~= nil, "on again: the party frame that came while off has its edge")
	for _, name in ipairs(made) do
		_G[name] = nil
	end
end
