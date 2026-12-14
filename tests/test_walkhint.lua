-- Walk Group Frames' hint under the group frames (UI/WalkHint.lua; the author, 14 Dec), on the stand-in.
--  1. It names the walk's hold as the binds are: LT + LB on no button, else the special action's place.
--  2. While the hold is down it says the D-pad selects, in the game's word.
--  3. It shows wherever the walk works: under the raid-style party frames, a raid's frames and the
--     plain party frames; not alone, not with the walk off, not while a game window is open.
--  4. Nothing of the game's is written: the game's frames here are the guard's (a write fails the run).
--
-- Done when seen in the game: in a party the row under the party frames shows LT + LB; holding both it
-- says D-pad Select; a game window open, it is gone.

local compact, raid, plain, player

local function Member(parent, unit, x, y)
	local frame = MOCK.guard.Own(CreateFrame("Button", nil, parent))
	frame:SetSize(140, 28)
	frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
	frame.unit = unit
	return frame
end
local function Root(name, y)
	local frame = MOCK.guard.Own(CreateFrame("Frame", name, UIParent))
	frame:SetSize(300, 160)
	frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, y)
	return frame
end

function BeforeLoad()
	MOCK.geometry = true
	MOCK.UseFocusManager()
	MOCK.cvarValues.GamePadEmulateShift = "none"
	compact = Root("CompactPartyFrame", -200)
	for index, unit in ipairs({ "player", "party1", "party2" }) do
		Member(compact, unit, 20, -200 - (index - 1) * 30)
	end
	raid = Root("CompactRaidFrameContainer", -400)
	for index = 1, 6 do
		Member(raid, "raid" .. index, 20 + (index > 3 and 150 or 0), -400 - ((index - 1) % 3) * 30)
	end
	raid:Hide()
	-- (The plain party frames: you on PlayerFrame, the others in PartyFrame.)
	player = Root("PlayerFrame", -20)
	Member(player, "player", 20, -20)
	plain = Root("PartyFrame", -600)
	for index = 1, 2 do
		Member(plain, "party" .. index, 20, -600 - (index - 1) * 60)
	end
	plain:Hide()
end

function Run(ns)
	local Hint = ns.UI.WalkHint
	local LB = C_GamePad.ButtonBindingToIndex("PADLSHOULDER") + 1
	local SQUARE = C_GamePad.ButtonBindingToIndex("PAD3") + 1
	local function Hold(lt, button)
		MOCK.Triggers(lt, false)
		MOCK.padState.buttons[LB], MOCK.padState.buttons[SQUARE] = button == LB, button == SQUARE
		Hint.Update()
	end
	local function Roster()
		MOCK.Fire("GROUP_ROSTER_UPDATE")
		MOCK.Flush()
		Hint.Update()
	end
	MOCK.Triggers(false, false)
	MOCK.units.player = "Player-1"
	check(ns.OwnTargeting(), "FamiliarPad's targeting is on from the start")
	check(ns.GroupWalkTakes(), "and the walk has its own hold")

	-- 3. Alone: nothing.
	Roster()
	equal(Hint.Shown(), nil, "3. alone: no hint")

	-- 1. A party, raid-style frames.
	MOCK.group = "party"
	MOCK.units.party1, MOCK.units.party2 = "Player-2", "Player-3"
	Roster()
	local row = Hint.Shown()
	check(row ~= nil, "1. in a party: the hint shows")
	equal(Hint.Under(), compact, "under the raid-style party frames")
	equal(Hint.Text(), "{lt} + {lb}", "it names the walk's own hold")
	if row then
		local point, to, toPoint = row:GetPoint(1)
		equal(point .. ">" .. toPoint, "TOPLEFT>BOTTOMLEFT", "hung as the game hangs its own: top left on the frames' bottom left")
		equal(to, compact, "from the game's frame")
		equal(row:GetFrameStrata(), "MEDIUM", "in the game's own strata for it")
		check(row:GetWidth() > 0 and row:GetHeight() >= ns.UI.HintRow.ICON, "with a size")
	end

	-- 2. The hold down.
	Hold(true, LB)
	equal(Hint.Text(), "{dpad} Select", "2. both held: the D-pad selects, in the game's word")
	Hold(true, nil)
	equal(Hint.Text(), "{lt} + {lb}", "LT alone: the hold's buttons again")
	Hold(false, LB)
	equal(Hint.Text(), "{lt} + {lb}", "LB alone: the hold's buttons")
	Hold(false, nil)

	-- 1. On a button of the player's.
	ns.SetBind("", "left", "combat", { kind = "special", name = "GROUPWALK" })
	Hint.Update()
	equal(Hint.Text(), "{left}", "1. the special action on a button: that button")
	Hold(false, SQUARE)
	equal(Hint.Text(), "{dpad} Select", "held: the D-pad selects")
	Hold(false, nil)
	ns.SetBind("LT", "left", "combat", { kind = "special", name = "GROUPWALK" })
	ns.SetBind("", "left", "combat", nil)
	Hint.Update()
	equal(Hint.Text(), "{lt} + {left}", "on a set's button: the set and the button")
	ns.SetBind("LT", "left", "combat", nil)
	Hint.Update()
	equal(Hint.Text(), "{lt} + {lb}", "off every button: its own hold again")

	-- 3. A game window open.
	local fcm = GamepadMode.FrameControlsManager
	local bag = MOCK.guard.Own(CreateFrame("Frame", nil, UIParent))
	fcm:FrameShown(bag)
	Hint.Update()
	equal(Hint.Shown(), nil, "3. a game window open: no hint")
	bag:Hide()
	fcm:FrameHidden(bag)
	Hint.Update()
	check(Hint.Shown() ~= nil, "closed: back")

	-- In a fight it follows the hold; nothing protected is touched.
	MOCK.EnterCombat()
	Hold(true, LB)
	equal(Hint.Text(), "{dpad} Select", "in a fight: the hold still shows")
	Hold(false, nil)
	MOCK.LeaveCombat()
	MOCK.Flush()

	-- 3. The plain party frames.
	compact:Hide()
	plain:Show()
	Roster()
	check(Hint.Shown() ~= nil, "3. the plain party frames: the hint shows there too")
	equal(Hint.Under(), plain, "under the party frames")

	-- 3. A raid.
	MOCK.group = "raid"
	MOCK.units.party1, MOCK.units.party2 = nil, nil
	for index = 1, 6 do
		MOCK.units["raid" .. index] = "Player-" .. (10 + index)
	end
	plain:Hide()
	raid:Show()
	Roster()
	check(Hint.Shown() ~= nil, "3. a raid: the hint shows")
	equal(Hint.Under(), raid, "under the raid's frames")

	-- No frame of the game's shown (another add-on's frames): nowhere to hang it.
	raid:Hide()
	Roster()
	equal(Hint.Shown(), nil, "no frame of the game's shown: no hint")
	raid:Show()
	Roster()

	-- 3. The walk off.
	ns.SetGroupWalkHold(false)
	Hint.Update()
	equal(Hint.Shown(), nil, "3. the walk switched off: no hint")
	ns.SetGroupWalkHold(true)
	Hint.Update()
	check(Hint.Shown() ~= nil, "on again: back")
	ns.SetOwnTargeting(false)
	MOCK.Flush()
	Hint.Update()
	equal(Hint.Shown(), nil, "without FamiliarPad's targeting, the walk on no button: no hint")

	GamepadMode.FrameControlsManager = nil
	_G.CompactPartyFrame, _G.CompactRaidFrameContainer, _G.PartyFrame, _G.PlayerFrame = nil, nil, nil, nil -- (the stand-ins)
end
