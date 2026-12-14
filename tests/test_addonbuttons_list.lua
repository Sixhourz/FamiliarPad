-- Add-on Buttons in the game's window list (UI/AddonButtons.lua; the author, 14 Dec), Goldwright's way:
--  1. Opened out of a fight, the frame after it shows it joins the list; the game's cursor drives it, so the
--     box's own pad keys are let go. Its close handler (the game's B) closes it; closing leaves the list.
--  2. Listed when a fight starts, it stays open and usable (no flag lets an add-on join in a fight); closed
--     in the fight the game keeps it listed, and it leaves after.
--  3. /fpad listtest: in the fight the box opens and asks to join (the author: "test if it gets added during
--     mid-fight as well and see if that taints anything"); refused, it closes; listed, it stays up, a
--     close in the fight is refused by the game and the leave is made after the fight. Each answer
--     ("ab...") is in the summary.
--  4. With no window list (the controller interface off) the box keeps its own keys.
-- (A stand-in manager, as tests/test_listtest.lua: FrameShown / FrameHidden keep the list as
-- framecontrolsmanager.lua 7375357, and an add-on's call is refused in a fight, securehelper.lua 8587058.)

function BeforeLoad()
	FamiliarPadDB = { debug = { on = true } }
end

local function Lines(part)
	local found = {}
	for _, line in ipairs(FamiliarPadDB.debug.lines) do
		if line:find(part, 1, true) then
			table.insert(found, line)
		end
	end
	return found
end

function Run(ns)
	local Box = ns.UI.AddonButtons
	ns.db.welcomed = true
	local function On(key) return GetBindingAction(key) end

	local made = {}
	local clicks = 0
	for _, name in ipairs({ "LibDBIcon10_Hitlist", "LibDBIcon10_Other" }) do
		local b = CreateFrame("Button", name, Minimap)
		b:SetSize(31, 31)
		b:SetPoint("CENTER", Minimap, "CENTER", 60, -60)
		b:SetScript("OnClick", function() clicks = clicks + 1 end)
		MOCK.globalOwners[name] = "SomeAddon"
		table.insert(made, b)
	end
	ns.db.addonButtons.on = true
	Box.Gather()
	check(Box.Taken(made[1]) and Box.Taken(made[2]), "two add-on buttons in the box")

	-- 4. No window list: the box's own keys.
	Box.Open()
	MOCK.Flush()
	check(Box.IsOpen() and not Box.Listed(), "no list: open, not listed")
	equal(On("PAD1"), "CLICK FamiliarPadAddonButtons:LeftButton", "and its own keys")
	Box.Close("test")

	local fcm = MOCK.UseFocusManager()
	-- (The game's wrapper on these, securehelper.lua 8587058: an add-on's call is refused in a fight.)
	local takeInFight = false
	for _, name in ipairs({ "FrameShown", "FrameHidden" }) do
		local real = fcm[name]
		fcm[name] = function(self, f)
			if MOCK.combat and not takeInFight then
				return
			end
			return real(self, f)
		end
	end
	local hadNav = rawget(_G, "SmartNavigation")
	SmartNavigation = hadNav or {}
	local frame = Box.Frame()

	-- 1.
	Box.Open()
	MOCK.Flush()
	check(Box.IsOpen() and Box.Listed() and fcm.shownFrames[1] == frame, "opened: on the game's list")
	check(On("PAD1") ~= "CLICK FamiliarPadAddonButtons:LeftButton", "its own keys let go: the game's cursor drives it")
	equal(#Lines("addon buttons list: joined"), 1, "the join is logged")
	equal(#Lines("the game gave the box the controller"), 1, "and the game's focus coming in")
	check(frame.SmartNavigationCloseHandler(frame) == true, "the close handler says it handled B")
	check(not Box.IsOpen() and #fcm.shownFrames == 0, "B closes it and it leaves the list")

	-- 2.
	Box.Open()
	MOCK.Flush()
	equal(#fcm.shownFrames, 1, "open again: listed")
	MOCK.EnterCombat()
	check(Box.IsOpen() and fcm.shownFrames[1] == frame, "a fight: listed, it stays open and on the list (the author, 14 Dec)")
	equal(#Lines("kept open and listed into a fight"), 1, "logged")
	frame.SmartNavigationCloseHandler(frame)
	check(not Box.IsOpen() and Box.Listed(), "closed in the fight: the game refuses the leave")
	MOCK.LeaveCombat()
	MOCK.Flush()
	check(not Box.Listed() and #fcm.shownFrames == 0, "and it leaves once the fight is over")

	-- 3. The probe's try in a fight, refused (as the files say).
	ns.ListTest.Start("")
	MOCK.Flush()
	local probe = fcm.shownFrames[1]
	MOCK.EnterCombat()
	MOCK.Advance(1.5)
	MOCK.Advance(2.5)
	equal(#Lines("YES: abfightjoin"), 0, "in the fight the join is refused")
	equal(#Lines("NO: abfightjoin"), 1, "answered no")
	equal(#Lines("Add-on Buttons join tried in a fight: the game refused it"), 1, "and the step logged, with the reads")
	check(not Box.IsOpen() and #fcm.shownFrames == 0, "refused: the box closes, nothing listed")
	MOCK.LeaveCombat()
	ns.ListTest.Start("stop")
	equal(#Lines("answer · Add-on Buttons joins the list In Combat: NO"), 1, "the summary answers it")

	-- Were the game to take it: up and listed; a close in the fight can't leave; after the fight it does.
	ns.ListTest.Start("")
	MOCK.Flush()
	if probe and probe:IsShown() then
		probe:Hide()
	end
	MOCK.Flush()
	MOCK.EnterCombat()
	takeInFight = true
	MOCK.Advance(1.5)
	MOCK.Advance(2.5)
	takeInFight = false
	check(Box.IsOpen() and fcm.shownFrames[#fcm.shownFrames] == frame, "a join taken in a fight: the box up and listed")
	equal(#Lines("YES: abfightjoin"), 1, "answered yes")
	equal(#Lines("YES: abfightfocus"), 1, "and the cursor reaching it")
	frame.SmartNavigationCloseHandler(frame)
	check(not Box.IsOpen() and Box.Listed(), "closed in the fight: the game keeps it listed")
	equal(#Lines("NO: abfightleave"), 1, "answered no")
	MOCK.LeaveCombat()
	MOCK.Flush()
	check(not Box.Listed(), "after the fight it leaves the list")
	for _, listed in ipairs(fcm.shownFrames) do
		check(listed ~= frame, "never listed hidden")
	end
	ns.ListTest.Start("stop")

	GamepadMode.FrameControlsManager = nil
	SmartNavigation = hadNav
	ns.db.addonButtons.on = false
	Box.Gather()
	for _, b in ipairs(made) do
		_G[b:GetName()] = nil
	end
end
