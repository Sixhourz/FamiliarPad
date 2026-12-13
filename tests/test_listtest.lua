-- /fpad listtest (UI/ListTest.lua, Game/List.lua): a window of FamiliarPad's own joins the game's window
-- list out of a fight and leaves it as it closes; a fight takes it off first; one join is tried in the
-- fight; the reads name a value an add-on made; the bag gets its test tab; nothing is listed hidden.
-- (A stand-in manager: the game's FrameShown / FrameHidden as framecontrolsmanager.lua 7375357 keeps
-- the list, and the wrapper's refusal in a fight, securehelper.lua 8587058.)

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
	local fcm = { shownFrames = {}, isUIFocused = false }
	local takeInFight = false
	function fcm:FrameShown(frame)
		if MOCK.combat and not takeInFight then
			return -- (the wrapper refuses an add-on's call in a fight)
		end
		for _, listed in ipairs(self.shownFrames) do
			if listed == frame then
				return false
			end
		end
		table.insert(self.shownFrames, frame)
		self.focusedFrame, self.isUIFocused = frame, true
		frame.FocusGamepad(frame)
		return true
	end
	function fcm:FrameHidden(frame)
		if MOCK.combat and not takeInFight then
			return
		end
		for index, listed in ipairs(self.shownFrames) do
			if listed == frame then
				table.remove(self.shownFrames, index)
				if self.focusedFrame == frame then
					frame.UnfocusGamepad(frame)
					self.focusedFrame, self.isUIFocused = nil, false
				end
				return true
			end
		end
		return false
	end
	GamepadMode.FrameControlsManager = fcm
	local hadNav = rawget(_G, "SmartNavigation")
	SmartNavigation = hadNav or {}

	ns.ListTest.Start("")
	MOCK.Flush()
	local window = fcm.shownFrames[1]
	check(window ~= nil and window:IsShown(), "the test window shows and is on the game's list")
	equal(#Lines("test window shown and on the list"), 1, "the join is logged")
	equal(#Lines("YES: join"), 1, "and answered yes")
	equal(#Lines("the game gave the test window the controller"), 1, "focus coming in is logged")
	check(#Lines("listtest: before") == 1, "the values are read before anything")
	contains(MOCK.Printed(), "listtest: on for 5 minutes", "the steps are said in chat")

	-- Its close handler (the game's B) hides it; the frame after, it leaves.
	check(window.SmartNavigationCloseHandler(window) == true, "the close handler says it handled B")
	MOCK.Flush()
	check(not window:IsShown(), "the test window is hidden")
	equal(#fcm.shownFrames, 0, "and off the list")
	equal(#Lines("test window closed and off the list"), 1, "the leave is logged")

	-- The bag's test tab: a child of the game's bag, made while it was closed.
	local tab
	for _, child in ipairs({ ContainerFrameCombinedBags:GetChildren() }) do
		if child.label and child.label:GetText() == "Test Tab" then
			tab = child
		end
	end
	check(tab ~= nil, "the test tab is inside the game's bag")

	-- A fight: shown again first, it leaves as the fight starts; the join tried in the fight is refused.
	ns.ListTest.Start("")
	MOCK.Flush()
	equal(#fcm.shownFrames, 1, "shown again: listed")
	MOCK.EnterCombat()
	equal(#fcm.shownFrames, 0, "the fight takes it off the list before the lock")
	MOCK.Advance(1.5)
	equal(#Lines("join tried in a fight: the game refused it"), 1, "the join in the fight is refused, as the files say")
	check(not window:IsShown(), "and the window is hidden again")
	tab:GetScript("OnClick")(tab)
	MOCK.Flush()
	equal(#Lines("on the bag's test tab (In Combat)"), 1, "the tab's press in a fight is logged")
	MOCK.LeaveCombat()
	equal(#fcm.shownFrames, 0, "nothing listed hidden after the fight")

	-- A value an add-on made is named in the reads and the summary.
	SmartNavigation.currentButton = window.buttons[1]
	MOCK.globalOwners.currentButton = "Goldwright"
	ns.ListTest.Step("a step")
	equal(#Lines("pointer.currentButton (Goldwright)"), 1, "a value an add-on made is named, with the add-on")
	MOCK.Fire("ADDON_ACTION_FORBIDDEN", "Goldwright", "RunBinding()")
	ns.ListTest.Start("stop")
	equal(#Lines("blocked: FORBIDDEN RunBinding() (Goldwright), after: a step"), 1, "a blocked action is tied to the step before it")
	contains(MOCK.Printed(), "listtest: done", "the summary is said in chat")
	equal(#Lines("answer · it joins the list In Combat: NO"), 1, "the summary answers the in-fight join")
	equal(#Lines("answer · the bag's test tab is reached and pressed In Combat: YES"), 1, "and the tab in a fight")
	MOCK.globalOwners.currentButton = nil

	-- Were the game to take a join in a fight: the window stays up for the cursor, and once the fight is
	-- over it leaves (never listed hidden).
	takeInFight = true
	ns.ListTest.Start("")
	MOCK.Flush()
	takeInFight = false
	MOCK.EnterCombat()
	takeInFight = true
	MOCK.Advance(1.5)
	check(window:IsShown() and #fcm.shownFrames == 1, "a join taken in a fight leaves the window up and listed")
	equal(#Lines("YES: fightjoin"), 1, "answered yes")
	equal(#Lines("YES: fightfocus"), 1, "and the cursor reaching it in the fight is answered")
	takeInFight = false
	MOCK.LeaveCombat()
	MOCK.Flush()
	check(not window:IsShown() and #fcm.shownFrames == 0, "after the fight it closes and leaves the list")
	ns.ListTest.Start("stop")

	-- In a fight it doesn't start.
	MOCK.combat = true
	ns.ListTest.Start("")
	MOCK.combat = false
	equal(#fcm.shownFrames, 0, "no start in a fight")

	GamepadMode.FrameControlsManager = nil
	SmartNavigation = hadNav
end
