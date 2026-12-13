-- Walk Group Frames (Core/GroupWalk.lua): the game's own L1 walk over the party and raid frames, on
-- a button the author picks (11 Dec), on the secure stand-in.
--  1. With the special action on no button, nothing differs: the D-pad is the game's.
--  2. On a button, the D-pad is FamiliarPad's; the button's press targets where the walk stands,
--     else the top-left frame.
--  3. With that button held, the D-pad of its set steps over the frames as the screen shows them
--     and targets each, wrapping at the edges as the game's pointer does.
--  4. Without it held, or on another set, the D-pad does what it did.
--  5. In a fight the walk goes on; nothing is written in a fight.
--  6. A raid's frames are walked as a grid; with no frame of the game's shown, the group's order.
--  7. A member leaving: the walk never stops on an empty place.
--  8. The game's L1 hint under the party frames is clear while FamiliarPad holds L1, and as it was after.
--
--  9. On no button, with FamiliarPad's targeting: LT + LB held is the walk's hold (the author, 13 Dec). LT
--     alone, LB alone and whatever is put on the LB set are as they were; Off, or on a button, it is gone.
--
-- Done when seen in the game: in a party with raid-style frames, hold the button, press Down three
-- times (each member targeted in turn), the same in a fight, and the L1 prompt gone with FamiliarPad's
-- targeting on.

local party, raid, legend
local rows = {}

local function Member(parent, unit, x, y)
	local frame = CreateFrame("Button", nil, parent)
	frame:SetSize(140, 28)
	frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
	frame.unit = unit
	return frame
end

function BeforeLoad()
	MOCK.geometry = true
	MOCK.cvarValues.GamePadEmulateShift = "none"
	-- (The game's raid-style party frames: one column, you first.)
	party = CreateFrame("Frame", "CompactPartyFrame", UIParent)
	party:SetSize(140, 160)
	party:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, -200)
	for index, unit in ipairs({ "player", "party1", "party2", "party3", "party4" }) do
		rows[unit] = Member(party, unit, 20, -200 - (index - 1) * 30)
	end
	-- (A raid of eight in two groups, as columns.)
	raid = CreateFrame("Frame", "CompactRaidFrameContainer", UIParent)
	raid:SetSize(300, 160)
	raid:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, -400)
	for index = 1, 8 do
		local column, row = index <= 5 and 0 or 1, index <= 5 and index - 1 or index - 6
		Member(raid, "raid" .. index, 20 + column * 150, -400 - row * 30)
	end
	raid:Hide()
	-- (The game's L1 prompt under the party frames.)
	legend = CreateFrame("Frame", nil, UIParent)
	RaidTargetingFreeSelection = { raidTargetingFooter = { inputLegend = legend } }
end

local function Fire(key)
	MOCK.fired = {}
	MOCK.Press(key)
	MOCK.Press(key, true)
	return MOCK.fired[#MOCK.fired]
end
local SQUARE = 3 -- (PAD3's number in GetGamePadState)
local function Hold(on)
	MOCK.padState.buttons[SQUARE] = on or false
end
local function Walk(key)
	Hold(true)
	local fired = Fire(key)
	Hold(false)
	return fired
end

function Run(ns)
	local header = ns.pressHeader
	ns.SetOwnTargeting(false)
	MOCK.Triggers(false, false)
	MOCK.units.player = "Player-1"
	ns.SetBind("", "down", "combat", { kind = "spell", id = 100 })
	ns.SetBind("LT", "down", "combat", { kind = "spell", id = 101 })
	MOCK.spells[100] = { "Charge", 132337 }
	MOCK.spells[101] = { "Rend", 132155 }
	local DOWN = "action:" .. ns.CrossbarSlot("", "down")

	-- The steps, from where frames are (pure).
	local column = {
		{ unit = "a", x = 0, y = 90, w = 140, h = 28 }, { unit = "b", x = 0, y = 60, w = 140, h = 28 },
		{ unit = "c", x = 0, y = 30, w = 140, h = 28 },
	}
	local steps = ns.WalkSteps(column)
	equal(steps.a.down, "b", "a column: Down steps to the next")
	equal(steps.c.down, "a", "and wraps to the top at the bottom")
	equal(steps.a.up, "c", "Up at the top wraps to the bottom")
	equal(steps.b.left, nil, "nothing to the side of a column")
	equal(ns.WalkFirst(column), "a", "the walk starts top-left")

	-- 1. On no button: nothing differs.
	equal(ns.GroupWalkTakes(), false, "the special action is on no button")
	equal(MOCK.BindingOf("PADDUP"), nil, "the D-pad is the game's")
	equal(header:GetAttribute("walkbtn"), nil, "nothing of it on the header")
	local entry
	for _, special in ipairs(ns.SpecialActions()) do
		if special.action.kind == "special" and special.action.name == "GROUPWALK" then
			entry = special
		end
	end
	check(entry ~= nil, "Walk Group Frames is in the special actions")
	equal(entry and entry.group, "Party and Combat", "under Party and Combat")
	equal(ns.SPECIALS.GROUPWALK.text, "Walk Group Frames", "by its name")

	-- 2. On X (Square).
	ns.SetBind("", "left", "combat", { kind = "special", name = "GROUPWALK" })
	for _, key in ipairs({ "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT", "PAD3" }) do
		check(MOCK.BindingOf(key) ~= nil, key .. " is FamiliarPad's while the special action is on a button")
	end
	equal(header:GetAttribute("walkbtn"), SQUARE, "the header knows which button walks")
	equal(header:GetAttribute("walkset"), "n-", "and on which set")
	check(FamiliarPadGroupWalk ~= nil, "its button is there by name, for the macro to click")

	-- Alone: nobody to walk to.
	Fire("PAD3")
	equal(MOCK.fired[1], "macro:/click FamiliarPadGroupWalk LeftButton 1", "X clicks the walk's button")
	equal(FamiliarPadGroupWalk:GetAttribute("padline-last"), "walk: nobody there", "alone: nobody there")
	equal(Walk("PADDDOWN"), nil, "alone: the held D-pad targets nobody")

	-- A party of four, party3 an empty place.
	MOCK.group = "party"
	for index = 1, 4 do
		if index ~= 3 then
			MOCK.units["party" .. index] = "Player-" .. (index + 1)
		end
	end
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	MOCK.Flush()
	equal(ns.GroupWalkFrames(), 4, "the four shown frames are walked")
	equal(header:GetAttribute("walkfirst"), "player", "top-left is you")
	Fire("PAD3")
	equal(MOCK.fired[2], "macro:/target player", "2. the press targets the top-left frame")

	-- 3. Held: the D-pad walks.
	equal(Walk("PADDDOWN"), "macro:/target party1", "3. held, Down targets the next frame")
	equal(Walk("PADDDOWN"), "macro:/target party2", "and the next")
	equal(Walk("PADDDOWN"), "macro:/target party4", "the empty place is skipped")
	equal(Walk("PADDDOWN"), "macro:/target player", "and it wraps to the top")
	equal(Walk("PADDUP"), "macro:/target party4", "Up wraps to the bottom")
	equal(Walk("PADDLEFT"), nil, "nothing to the side: nobody else targeted")
	equal(header:GetAttribute("walkat"), "party4", "the walk stays where it was")
	Fire("PAD3")
	equal(MOCK.fired[2], "macro:/target party4", "the press targets where the walk stands")

	-- 4. Not held, or another set: the D-pad as it was.
	equal(Fire("PADDDOWN"), DOWN, "4. not held: Down is its own bind")
	MOCK.Triggers(true, false)
	Hold(true)
	local fired = Fire("PADDDOWN")
	Hold(false)
	MOCK.Triggers(false, false)
	equal(fired, "action:" .. ns.CrossbarSlot("LT", "down"), "LT held too: LT + Down, as before")

	-- With Healer {dpad} on too: the walk wins while its button is held, the pick is back after.
	ns.SetHealer(true)
	equal(Walk("PADDDOWN"), "macro:/target player", "Healer on: held, Down still walks")
	equal(header:GetAttribute("healpick"), nil, "and leaves Healer's pick alone")
	equal(Fire("PADDDOWN"), "macro:/cleartarget [help]", "let go: Down moves Healer's pick again")
	equal(header:GetAttribute("healpick"), "party1", "to the first member")
	equal(header:GetAttribute("walkat"), "player", "and leaves the walk where it was")
	ns.SetHealer(false)
	equal(Walk("PADDUP"), "macro:/target party4", "Healer off: the walk goes on from where it was")

	-- 5. In a fight.
	MOCK.EnterCombat()
	equal(Walk("PADDDOWN"), "macro:/target player", "5. in a fight the walk goes on")
	MOCK.units.party2 = nil
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	MOCK.Flush()
	equal(header:GetAttribute("walkin-party2"), true, "nothing is written in a fight")
	equal(Walk("PADDDOWN"), "macro:/target party1", "Down")
	equal(Walk("PADDDOWN"), nil, "7. a member who left in the fight: nobody targeted, never an empty place")
	MOCK.LeaveCombat()
	MOCK.Flush()
	equal(header:GetAttribute("walkin-party2"), nil, "after the fight the steps are new")
	equal(Walk("PADDDOWN"), "macro:/target party4", "and Down skips the place left")

	-- 6. A raid, as a grid of two columns.
	MOCK.group = "raid"
	for index = 1, 4 do
		MOCK.units["party" .. index] = nil
	end
	for index = 1, 8 do
		MOCK.units["raid" .. index] = "Player-" .. (10 + index)
	end
	party:Hide()
	raid:Show()
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	MOCK.Flush()
	equal(ns.GroupWalkFrames(), 8, "6. a raid: the eight shown frames")
	equal(header:GetAttribute("walkat"), nil, "a place no longer there is forgotten")
	Fire("PAD3")
	equal(MOCK.fired[2], "macro:/target raid1", "the press: top-left")
	equal(Walk("PADDRIGHT"), "macro:/target raid6", "Right: the next column, same row")
	equal(Walk("PADDRIGHT"), "macro:/target raid1", "Right again wraps to the first column")
	equal(Walk("PADDDOWN"), "macro:/target raid2", "Down: the next in the column")
	equal(Walk("PADDRIGHT"), "macro:/target raid7", "Right: beside it")
	equal(Walk("PADDDOWN"), "macro:/target raid8", "Down")
	equal(Walk("PADDDOWN"), "macro:/target raid6", "the short column wraps on itself")

	-- No frame of the game's shown (another add-on's frames): the group's order.
	raid:Hide()
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	MOCK.Flush()
	equal(ns.GroupWalkFrames(), 0, "no frame of the game's shown")
	equal(header:GetAttribute("walkfirst"), "raid1", "the walk starts at the group's first")
	equal(header:GetAttribute("walk-down-raid1"), "raid2", "Down: the next in the group")
	equal(header:GetAttribute("walk-right-raid1"), "raid6", "Right: the next group of five")
	equal(header:GetAttribute("walk-up-raid1"), "raid8", "Up from the first wraps to the last")

	-- 8. The game's L1 hint.
	MOCK.Flush()
	equal(legend:GetAlpha(), 1, "8. FamiliarPad doesn't hold L1: the game's L1 hint is as it was")
	ns.SetOwnTargeting(true)
	MOCK.Flush()
	equal(legend:GetAlpha(), 0, "FamiliarPad's targeting holds L1: the hint is clear")
	check(legend:IsShown(), "made clear, never hidden")
	legend:SetAlpha(1)
	legend:Hide()
	legend:Show()
	equal(legend:GetAlpha(), 0, "the game showing it again: clear again")
	ns.SetOwnTargeting(false)
	MOCK.Flush()
	equal(legend:GetAlpha(), 1, "FamiliarPad lets L1 go: as it was")

	-- 1 again. Off its button: nothing left.
	ns.SetBind("", "left", "combat", nil)
	equal(ns.GroupWalkTakes(), false, "off its button")
	equal(header:GetAttribute("walkbtn"), nil, "the header forgets the button")
	equal(header:GetAttribute("walkfirst"), nil, "and the steps")
	equal(header:GetAttribute("walk-down-raid1"), nil, "every one of them")
	equal(MOCK.BindingOf("PADDDOWN"), nil, "Down is the game's again, with its own bind in the crossbar")
	equal(MOCK.BindingOf("PADDUP"), nil, "Up is the game's again")

	-- 9. On no button, with FamiliarPad's targeting: the walk is on LT + LB held (the author, 13 Dec).
	ns.SetOwnTargeting(true)
	MOCK.Flush()
	local LB = C_GamePad.ButtonBindingToIndex("PADLSHOULDER") + 1
	local function Both(key, lt, lb)
		MOCK.Triggers(lt, false)
		MOCK.padState.buttons[LB] = lb
		local fired = Fire(key)
		MOCK.padState.buttons[LB] = false
		MOCK.Triggers(false, false)
		return fired
	end
	equal(select(3, ns.GroupWalkPlace()), true, "9. on no button: the walk's own hold")
	equal(header:GetAttribute("walkbtn"), LB, "LB is the held button")
	equal(header:GetAttribute("walkset"), "l-", "on LT's set")
	equal(Both("PADDDOWN", true, true), "macro:/target raid1", "LT + LB held: Down starts at the group's first")
	equal(Both("PADDDOWN", true, true), "macro:/target raid2", "and walks on")
	equal(Both("PADDDOWN", true, false), "action:" .. ns.CrossbarSlot("LT", "down"), "LT alone: LT + Down, as before")
	equal(Both("PADDDOWN", false, true), "macro:/target party3", "LB alone: the LB set's own bind")
	ns.SetBind("LB", "down", "combat", { kind = "spell", id = 100 })
	equal(Both("PADDDOWN", false, true), "spell:100", "a spell put on LB + Down is cast there")
	equal(Both("PADDDOWN", true, true), "macro:/target raid3", "and the walk on LT + LB is as it was")
	ns.SetBind("LB", "down", "combat", nil)
	MOCK.EnterCombat()
	equal(Both("PADDRIGHT", true, true), "macro:/target raid8", "in a fight too")
	MOCK.LeaveCombat()
	MOCK.Flush()
	ns.SetGroupWalkHold(false)
	equal(ns.GroupWalkTakes(), false, "switched off: no walk")
	equal(header:GetAttribute("walkbtn"), nil, "nothing of it on the header")
	equal(Both("PADDDOWN", true, true), "action:" .. ns.CrossbarSlot("LT", "down"), "LT + LB + Down is LT + Down again")
	ns.SetGroupWalkHold(true)
	ns.SetBind("", "left", "combat", { kind = "special", name = "GROUPWALK" })
	equal(header:GetAttribute("walkbtn"), SQUARE, "put on a button: that button holds the walk, not LT + LB")
	ns.SetBind("", "left", "combat", nil)
	equal(header:GetAttribute("walkbtn"), LB, "off it: LT + LB again")
	ns.SetOwnTargeting(false)
	MOCK.Flush()
	equal(ns.GroupWalkTakes(), false, "without FamiliarPad's targeting: no walk by itself")
	_G.CompactPartyFrame, _G.CompactRaidFrameContainer, _G.RaidTargetingFreeSelection = nil, nil, nil -- (the stand-ins)
end
