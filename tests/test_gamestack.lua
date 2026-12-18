-- The game's own controls stack (Core/Press.lua, ns.WatchGameStack; the author, 11 Dec 3:20 PM CT: "I can't
-- press any buttons" after Edit Mode closed). A game window puts its set of keys on top; when it goes,
-- the game binds its own core keys again, newest of all, so they won over FamiliarPad's until a reload.
-- Now, the frame after the stack is back to the core set alone, FamiliarPad's binds go back on top
-- (Controller Forever's way). While a game set is still up its keys stay the game's; in a fight it
-- waits for the fight's end.

function BeforeLoad()
	-- The game's controls stack (the engine's, held to the game's inputbindingmanager.lua): its core set
	-- binds the face buttons and the D-pad to the game's nameless bar button at login.
	MOCK.UseKeyStack({ PAD1 = "", PAD2 = "", PAD3 = "", PAD4 = "",
		PADDUP = "", PADDDOWN = "", PADDLEFT = "", PADDRIGHT = "" })
end

function Run(ns)
	local manager = GamepadSharedUtility.InputBindingManager
	local A = "FamiliarPadButton" .. ns.SPOT.bottom.index
	local function On(key)
		return (MOCK.BindingOf(key) or {}).target
	end
	check(ns.watchingStack, "FamiliarPad watches the game's controls stack from login")
	equal(On("PAD1"), A, "Cross is FamiliarPad's")

	-- Edit Mode (a game set on the face buttons and the D-pad) opens: its keys are the game's.
	local editMode = MOCK.KeySet("InputFunctionBindingButton_PAD1", { "PAD1", "PADDUP" })
	manager:AddBindingSet(editMode)
	MOCK.Advance(0.1)
	equal(On("PAD1"), "InputFunctionBindingButton_PAD1", "a game window up: Cross is the game's")

	-- The map opens over it, then Edit Mode closes: the map still has the pad.
	local map = MOCK.KeySet("InputFunctionBindingButton_PAD1", { "PAD1" })
	manager:AddBindingSet(map)
	manager:RemoveSet(editMode)
	MOCK.Advance(0.1)
	-- (The game binds back only the keys the gone set still held, to the set under it or its core set:
	-- Cross stays the map's, the D-pad goes to the core set. The old stand-in emptied Cross.)
	equal(On("PAD1"), "InputFunctionBindingButton_PAD1", "one set gone, another still up: Cross stays the map's, FamiliarPad takes nothing back")
	equal(On("PADDUP"), "", "and the D-pad is the game's core key, not FamiliarPad's")

	-- The map closes too: the game binds its own core keys again (newest), and the frame after,
	-- FamiliarPad's go back on top.
	manager:RemoveSet(map)
	equal(On("PAD1"), "", "the game's core key at once (its nameless bar button)")
	MOCK.Advance(0.1)
	equal(On("PAD1"), A, "the frame after: Cross is FamiliarPad's again")
	equal(On("PADDUP"), "FamiliarPadButton" .. ns.SPOT.up.index, "and the D-pad")
	-- (the author's /fpad perf, 18 Dec: a full re-bind, 15 to 24 ms, each time a game window closed.)
	local ApplyBinds, rebuilds = ns.ApplyBinds, 0
	ns.ApplyBinds = function(...) rebuilds = rebuilds + 1 return ApplyBinds(...) end
	manager:AddBindingSet(map)
	MOCK.Advance(0.1)
	manager:RemoveSet(map)
	MOCK.Advance(0.1)
	equal(rebuilds, 0, "nothing waiting to change: the keys are put back with no re-bind")
	equal(On("PAD1"), A, "Cross is FamiliarPad's again")
	equal(On("PADDUP"), "FamiliarPadButton" .. ns.SPOT.up.index, "and the D-pad")
	ns.ApplyBinds = ApplyBinds
	MOCK.Press("PAD1")
	MOCK.Press("PAD1", true)

	-- In a fight nothing can be bound: it waits for the fight's end.
	manager:AddBindingSet(editMode)
	MOCK.EnterCombat()
	manager:RemoveSet(editMode)
	MOCK.Advance(0.1)
	equal(On("PAD1"), "", "in a fight: the game's key until the fight ends")
	MOCK.LeaveCombat()
	MOCK.Advance(0.1)
	equal(On("PAD1"), A, "the fight over: FamiliarPad's again")

	-- ClearBindings (the game emptying its stack) does the same.
	SetOverrideBindingClick(UIParent, true, "PAD1", "", "LeftButton")
	manager:ClearBindings()
	MOCK.Advance(0.1)
	equal(On("PAD1"), A, "after the game clears its stack: FamiliarPad's")

	-- With Debug on, the recorder names each game set going on and off (11 Dec 10:45 PM log: a set
	-- blocking Square came on after the window closed, and nothing named it).
	SlashCmdList.FAMILIARPAD("debug")
	local blocker = MOCK.KeySet("FrameControlsManagerFallthroughCatcherBindings", { "PAD3" })
	manager:AddBindingSet(blocker)
	contains(ns.LogText(), "the game's controls: set on FrameControlsManagerFallthroughCatcherBindings", "a set going on is named")
	manager:RemoveSet(blocker)
	contains(ns.LogText(), "the game's controls: set off FrameControlsManagerFallthroughCatcherBindings", "and going off")
	contains(ns.LogText(), "window with the pad none", "with the window the game gave the pad to")
	MOCK.Advance(0.1)
	equal(On("PAD1"), A, "written down only: FamiliarPad's binds as before")
	SlashCmdList.FAMILIARPAD("debug")

	-- One gate for every re-bind (the author, 12 Dec 12:20 AM: a bind made from the spellbook's Quick Bind
	-- took every key while the spellbook still had the pad; the D-pad and RT cast spells): with a
	-- game window's set up, a bind change takes no key. It goes on the frame after the window lets go.
	SlashCmdList.FAMILIARPAD("debug")
	local spellbook = MOCK.KeySet("SpellsFrameFooter_315", { "PADDUP", "PAD4" })
	manager:AddBindingSet(spellbook)
	MOCK.Advance(0.1)
	equal(On("PADDUP"), "SpellsFrameFooter_315", "the spellbook has the D-pad")
	check(ns.GameStackBusy(), "a game window's set is up")
	ns.SetBind("", "dleft", "combat", { kind = "spell", id = 635 })
	equal(On("PADDUP"), "SpellsFrameFooter_315", "a bind changed meanwhile: the D-pad stays the spellbook's")
	equal(On("PAD4"), "SpellsFrameFooter_315", "and its other keys too")
	contains(ns.LogText(), "rebuild waits for the game's window to let go of the pad (bind changed)", "the wait is written down")
	ns.ApplyBinds("rings made")
	equal(On("PADDUP"), "SpellsFrameFooter_315", "any other re-bind waits the same way")
	manager:RemoveSet(spellbook)
	MOCK.Advance(0.1)
	check(not ns.GameStackBusy(), "the spellbook closed")
	equal(On("PADDUP"), "FamiliarPadButton" .. ns.SPOT.up.index, "the frame after: the D-pad is FamiliarPad's")
	equal(On("PADDLEFT"), "FamiliarPadButton" .. ns.SPOT.dleft.index, "and the new bind is on")
	ns.SetBind("", "dleft", "combat", nil)

	-- The game says its HUD is usable with a set still up: the waiting re-bind goes then.
	if manager.AssumeCoreBindingsAreUsable then
		manager:AddBindingSet(spellbook)
		ns.SetBind("", "dleft", "combat", { kind = "spell", id = 635 })
		manager:AssumeCoreBindingsAreUsable(true)
		MOCK.Advance(0.1)
		equal(On("PADDLEFT"), "FamiliarPadButton" .. ns.SPOT.dleft.index, "HUD usable: FamiliarPad's binds go on")
		manager:AssumeCoreBindingsAreUsable(false)
		manager:RemoveSet(spellbook)
		MOCK.Advance(0.1)
		ns.SetBind("", "dleft", "combat", nil)
	end
	SlashCmdList.FAMILIARPAD("debug")

	-- A set left up with its window gone (the author, 12 Dec ~1:15 AM: in a party, Options on the game's
	-- party frames, Leave Party, and FamiliarPad's buttons never came back; the gate waited for good).
	-- A window shown keeps the gate shut however long; its set left up once the window has gone a
	-- fifth of a second is left behind: FamiliarPad takes its keys back and says which set (the author,
	-- 12 Dec 8:45 AM: the 2-second wait was a gap he felt). A set up with no window ever seen waits 2 s.
	SlashCmdList.FAMILIARPAD("debug")
	local drawer = CreateFrame("Frame", nil, UIParent)
	drawer:Show()
	local fcm = MOCK.UseFocusManager()
	fcm:FrameShown(drawer)
	local drawerSet = MOCK.KeySet("FrameControlsManagerBindings", { "PAD1", "PAD2", "PADDUP" })
	local menuSet = MOCK.KeySet("SmartNavigationBindings", { "PAD1", "PAD2" })
	manager:AddBindingSet(drawerSet)
	manager:AddBindingSet(menuSet)
	MOCK.Advance(0.1)
	equal(On("PAD1"), "SmartNavigationBindings", "the party frames' menu has Cross")
	MOCK.Advance(5)
	check(ns.GameStackBusy(), "a window of the game's shown: the gate stays shut, however long")
	equal(On("PAD1"), "SmartNavigationBindings", "five seconds on, the menu still has Cross")
	-- Leave Party: the menu goes, the party frames go with the party, but their set stays up.
	manager:RemoveSet(menuSet)
	drawer:Hide()
	-- (Whether the game's list lets the party frames go is unseen: left in it here, the harder case.)
	MOCK.Advance(0.05)
	-- (The game gives Cross back to the set under the menu, the party frames'; the old stand-in emptied it.)
	equal(On("PAD1"), "FrameControlsManagerBindings", "just after: the party frames' set has Cross, the gate still waits (the next window may be on its way)")
	check(ns.GameStackBusy(), "under a fifth of a second: still busy")
	MOCK.Advance(0.1)
	MOCK.Advance(0.1)
	MOCK.Advance(0.1)
	equal(On("PAD1"), A, "its window gone a fifth of a second: Cross is FamiliarPad's again, no gap to feel")
	equal(On("PADDUP"), "FamiliarPadButton" .. ns.SPOT.up.index, "and the D-pad")
	contains(ns.LogText(), "its window gone", "the set left behind is written down")
	check(not ns.GameStackBusy(), "a stuck set doesn't shut the gate")
	-- A bind changed with the stuck set still up goes on at once.
	ns.SetBind("", "dleft", "combat", { kind = "spell", id = 635 })
	equal(On("PADDLEFT"), "FamiliarPadButton" .. ns.SPOT.dleft.index, "a bind change with only a stuck set up: on at once")
	ns.SetBind("", "dleft", "combat", nil)
	-- A new set put up starts the clock again: a window just opened is never taken as stuck.
	local again = MOCK.KeySet("SmartNavigationBindings", { "PAD1" })
	manager:AddBindingSet(again)
	ns.ApplyBinds("check")
	equal(On("PAD1"), "SmartNavigationBindings", "a set just put up: its key stays the game's")
	manager:RemoveSet(again)
	manager:RemoveSet(drawerSet)
	MOCK.Advance(0.1)
	equal(On("PAD1"), A, "all sets gone: FamiliarPad's")

	-- A set put up with no window of the game's ever shown: the 2-second grace.
	local bare = MOCK.KeySet("SomeAddOnBindings", { "PAD1" })
	manager:AddBindingSet(bare)
	ns.ApplyBinds("check")
	MOCK.Advance(0.1)
	MOCK.Advance(0.5)
	equal(On("PAD1"), "SomeAddOnBindings", "no window ever: half a second on, still the set's")
	for _ = 1, 20 do MOCK.Advance(0.1) end
	equal(On("PAD1"), A, "two seconds: FamiliarPad's")
	contains(ns.LogText(), "no window of the game's shown for", "the stuck set is written down")
	manager:RemoveSet(bare)
	MOCK.Advance(0.1)

	-- In a fight the stuck set waits for the fight's end, as every re-bind does.
	drawer:Show()
	manager:AddBindingSet(drawerSet)
	local fightMenu = MOCK.KeySet("SmartNavigationBindings", { "PAD2" })
	manager:AddBindingSet(fightMenu)
	MOCK.Advance(0.1)
	MOCK.EnterCombat()
	manager:RemoveSet(fightMenu) -- (Leave Party in the fight: the menu goes,)
	drawer:Hide() -- (and the drawer's set is left up with no window)
	for _ = 1, 30 do MOCK.Advance(0.1) end
	equal(On("PAD1"), "FrameControlsManagerBindings", "in a fight: the stuck set's key until the fight ends")
	MOCK.LeaveCombat()
	for _ = 1, 23 do MOCK.Advance(0.1) end -- (the gate looks every tenth of a second)
	equal(On("PAD1"), A, "the fight over, no window: FamiliarPad's")

	-- /fpad fix takes the buttons back at once, past the gate, even with a window shown.
	drawer:Show()
	fcm:FrameShown(drawer)
	local open = MOCK.KeySet("SmartNavigationBindings", { "PAD1" })
	manager:AddBindingSet(open)
	MOCK.Advance(0.1)
	equal(On("PAD1"), "SmartNavigationBindings", "a window with the pad")
	SlashCmdList.FAMILIARPAD("fix")
	equal(On("PAD1"), A, "/fpad fix: Cross is FamiliarPad's at once")
	manager:RemoveSet(open)
	manager:RemoveSet(drawerSet)
	MOCK.Advance(0.1)
	GamepadMode = nil
	SlashCmdList.FAMILIARPAD("debug")

	GamepadSharedUtility = nil

end
