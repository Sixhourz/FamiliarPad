-- The game's own Bind, done by Quick Bind (UI/GameBind.lua; the author, 11 Dec 4:32 PM and 12 Dec):
--  1. with the spellbook open, out of a fight, {left} on a spell the game would bind and {top} are
--     FamiliarPad's (newest of all, again after each time the game's footer binds itself); the
--     rest of the footer stays the game's;
--  2. {left} opens Quick Bind with that spell in hand, {top} opens it with nothing in hand;
--  3. while Quick Bind is open the spellbook's cursor doesn't move: the pad is Quick Bind's;
--     closing it gives the two keys back to FamiliarPad, the spellbook still open;
--  4. a passive spell: {left} is the game's; the switch Off, a fight, the spellbook closing: both
--     are the game's;
--  5. while the game's own Bind or Edit Action Bar shows, FamiliarPad takes no button, so none
--     of its buttons casts under it (the author's 4:32 PM log);
--  6. nothing of FamiliarPad's goes into the bag's More Actions menu (it taints the menu: the author's
--     12:59 AM log, 12 Dec); a bag item's Bind stays the game's;
--  7. a spellbook flyout (Blessings): {left} opens Quick Bind with the flyout in hand; it goes only
--     on a button with a crossbar slot, into that slot, as the game's Bind puts it;
--  5b. a bind made while a game window has the pad draws at once (the bar), only the keys wait.

local footer = {}
local menus = {}
function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	MOCK.spells[635] = { "Holy Light", 135920 }
	MOCK.spellbook = { { "Holy", 135002, { 635 } } }
	-- The game's controls stack (inputbindingmanager.lua): a set binds its keys on UIParent, newest.
	local manager = { stack = {} }
	function manager:AddBindingSet(set)
		-- (A set already up moves to the top, as the game's does.)
		for index, entry in ipairs(self.stack) do
			if entry == set then table.remove(self.stack, index) break end
		end
		table.insert(self.stack, set)
		for key, name in pairs(set.keys) do
			SetOverrideBindingClick(UIParent, true, key, name, "LeftButton")
		end
	end
	function manager:RemoveSet(set)
		for index, entry in ipairs(self.stack) do
			if entry == set then table.remove(self.stack, index) break end
		end
	end
	function manager:ClearBindings() wipe(self.stack) end
	function manager:IsOnlyCoreBindingSetActive() return #self.stack == 0 end
	GamepadSharedUtility = { InputBindingManager = manager }
	-- The spellbook's footer buttons, each counting its presses.
	for _, key in ipairs({ "PAD1", "PAD2", "PAD3", "PAD4", "PADDDOWN" }) do
		local name = "TestFooter_" .. key
		local button = CreateFrame("Button", name, UIParent)
		button:RegisterForClicks("AnyDown")
		button:SetScript("OnClick", function() footer[key] = (footer[key] or 0) + 1 end)
	end
	PlayerSpellsUtil = { FrameTabs = { SpellBook = 1, ClassTalents = 2 } }
	PlayerSpellsFrame = CreateFrame("Frame", "PlayerSpellsFrame", UIParent)
	PlayerSpellsFrame.tab = 1
	function PlayerSpellsFrame:IsFrameTabActive(tab) return self.tab == tab end
	function PlayerSpellsFrame:SetTab(tab) self.tab = tab end
	PlayerSpellsFrame:Hide()
	SmartNavigation = { GetCurrentButton = function() return MOCK.navButton end }
	GamepadActionBarEditFrame = CreateFrame("Frame", "GamepadActionBarEditFrame", UIParent)
	GamepadActionBarEditFrame:Hide()
	Menu = { ModifyMenu = function(tag, fn) menus[tag] = fn end }
end

local function SpellButton(info)
	local item = CreateFrame("Frame", nil, UIParent)
	item.spellBookItemInfo = info
	local button = CreateFrame("Button", nil, item)
	button.buttonContext = "ButtonContext_SpellButton"
	return button
end

function Run(ns)
	local manager = GamepadSharedUtility.InputBindingManager
	local set = { name = "SpellsFrameFooter", keys = {} }
	for _, key in ipairs({ "PAD1", "PAD2", "PAD3", "PAD4", "PADDDOWN" }) do
		set.keys[key] = "TestFooter_" .. key
	end
	local function On(key) return GetBindingAction(key) end
	local OURS = "CLICK FamiliarPadSpellbookKeys:"
	check(ns.db.spellbookQuickBind == true, "Spellbook Opens Quick Bind is On at first")
	SlashCmdList.FAMILIARPAD("debug")

	-- 1.
	MOCK.navButton = SpellButton({ spellID = 635, name = "Holy Light", isPassive = false })
	PlayerSpellsFrame:Show()
	manager:AddBindingSet(set) -- (the footer binds itself as the spellbook opens)
	equal(On("PAD3"), OURS .. "PAD3", "{left} on a spell: FamiliarPad's")
	equal(On("PAD4"), OURS .. "PAD4", "{top}: FamiliarPad's")
	equal(On("PAD1"), "CLICK TestFooter_PAD1:LeftButton", "Cross stays the game's")
	equal(On("PAD2"), "CLICK TestFooter_PAD2:LeftButton", "Circle stays the game's")
	manager:AddBindingSet(set) -- (the pointer moved: the footer binds itself again, newest)
	equal(On("PAD3"), OURS .. "PAD3", "on top again after the footer binds itself again")

	-- 2.
	MOCK.Press("PAD3")
	check(not ns.UI.QuickBind.IsOpen(), "nothing yet on the press down")
	MOCK.Press("PAD3", true)
	MOCK.Flush()
	check(ns.UI.QuickBind.IsOpen(), "{left} let go: Quick Bind opens")
	contains(ns.LogText(), "quick bind: open with Holy Light in hand", "with the spell in hand")
	equal(footer.PAD3, nil, "the game's Bind never ran")
	check(PlayerSpellsFrame:IsShown(), "the spellbook stays open under it")

	-- 3.
	equal(On("PAD3"), "CLICK TestFooter_PAD3:LeftButton", "under Quick Bind the keys are the game's again")
	MOCK.Pad("PADDDOWN") -- (Holy Light from the spellbook lands on the button pressed)
	equal(footer.PADDDOWN, nil, "the press went to Quick Bind, not the spellbook's cursor")
	contains(ns.LogText(), "quick bind: Holy Light on Down", "it landed on that button")
	check(not ns.UI.QuickBind.IsOpen(), "and Quick Bind closed, as from any list")
	check(PlayerSpellsFrame:IsShown(), "back in the spellbook")
	equal(On("PAD3"), OURS .. "PAD3", "where {left} is FamiliarPad's again")
	MOCK.Press("PAD4")
	MOCK.Press("PAD4", true)
	MOCK.Flush()
	check(ns.UI.QuickBind.IsOpen(), "{top}: Quick Bind opens")
	contains(ns.LogText(), "spellbook: Edit Action Bar -> Quick Bind", "with nothing in hand")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDUP")
	equal(footer.PADDDOWN, nil, "Quick Bind open: the spellbook's cursor doesn't move")
	check(ns.UI.QuickBind.IsOpen(), "Quick Bind stays open as its buttons are picked")
	ns.UI.QuickBind.Leave()
	check(not ns.UI.QuickBind.IsOpen(), "Quick Bind closed")
	equal(On("PAD4"), OURS .. "PAD4", "{top} FamiliarPad's again")

	-- 4.
	MOCK.navButton = SpellButton({ spellID = 635, name = "Holy Light", isPassive = true })
	manager:AddBindingSet(set)
	equal(On("PAD3"), "CLICK TestFooter_PAD3:LeftButton", "a passive spell: {left} is the game's")
	equal(On("PAD4"), OURS .. "PAD4", "and {top} still FamiliarPad's")
	MOCK.navButton = SpellButton({ spellID = 635, name = "Holy Light", isPassive = false })
	PlayerSpellsFrame:SetTab(2)
	equal(On("PAD4"), "CLICK TestFooter_PAD4:LeftButton", "on the talents: the game's")
	PlayerSpellsFrame:SetTab(1)
	equal(On("PAD3"), OURS .. "PAD3", "back on the spellbook: FamiliarPad's")
	ns.db.spellbookQuickBind = false
	ns.UI.GameBind.Refresh()
	equal(On("PAD3"), "CLICK TestFooter_PAD3:LeftButton", "the switch Off: {left} the game's")
	equal(On("PAD4"), "CLICK TestFooter_PAD4:LeftButton", "and {top}")
	ns.db.spellbookQuickBind = true
	ns.UI.GameBind.Refresh()
	MOCK.EnterCombat()
	equal(On("PAD3"), "CLICK TestFooter_PAD3:LeftButton", "a fight: the game's at once")
	ns.UI.GameBind.Refresh() -- (the game's stack changing in the fight)
	equal(On("PAD4"), "CLICK TestFooter_PAD4:LeftButton", "and nothing is taken in it")
	MOCK.LeaveCombat()
	equal(On("PAD3"), OURS .. "PAD3", "the fight over, the spellbook open: FamiliarPad's again")
	PlayerSpellsFrame:Hide()
	manager:RemoveSet(set)
	check(On("PAD3") ~= OURS .. "PAD3" and On("PAD4") ~= OURS .. "PAD4", "the spellbook closed: nothing kept")

	-- 5.
	local A = "CLICK FamiliarPadButton" .. ns.SPOT.bottom.index .. ":LeftButton"
	ns.ApplyBinds("test")
	equal(On("PAD1"), A, "Cross is FamiliarPad's")
	GamepadActionBarEditFrame:Show()
	check(ns.GameBindOpen(), "the game's own Bind is seen")
	check(On("PAD1") ~= A, "while the game's Bind shows, no FamiliarPad button can cast")
	equal(ns.BoundButtons(), 0, "no button taken")
	GamepadActionBarEditFrame:Hide()
	equal(On("PAD1"), A, "it closed: Cross is FamiliarPad's again")
	-- (the author, 12 Dec 12:20 AM: the game's Bind opened from the spellbook, then closed, with the
	-- spellbook still up. FamiliarPad takes nothing back until the spellbook lets go of the pad.)
	PlayerSpellsFrame:Show()
	manager:AddBindingSet(set)
	GamepadActionBarEditFrame:Show()
	GamepadActionBarEditFrame:Hide()
	check(On("PAD1") ~= A, "the game's Bind closed, the spellbook still up: Cross is not FamiliarPad's")
	equal(ns.BoundButtons(), 0, "no button taken while the spellbook has the pad")
	local drawn = 0
	ns.Listen("BINDS_DRAWN", function() drawn = drawn + 1 end)
	ns.SetBind("", "bottom", "idle", { kind = "spell", id = 635 })
	check(On("PAD1") ~= A, "a bind made meanwhile takes nothing either")
	check(drawn > 0, "but the bar draws it at once (5b)")
	PlayerSpellsFrame:Hide()
	manager:RemoveSet(set)
	MOCK.Advance(0.1)
	equal(On("PAD1"), A, "the spellbook closed: Cross is FamiliarPad's, with the new bind")
	ns.SetBind("", "bottom", "idle", nil)

	-- 6.
	equal(menus.MORE_CONTEXT_ACTIONS, nil, "nothing is added to the game's More Actions menu")

	-- 7.
	local picked
	C_SpellBook.PickupSpellBookItem = function(index, bank)
		picked = { index, bank }
		MOCK.cursor = { "flyout", 7 }
	end
	local flyout = SpellButton({ itemType = Enum.SpellBookItemType.Flyout, actionID = 7, name = "Blessings",
		iconID = 135993, isPassive = false })
	flyout:GetParent().slotIndex, flyout:GetParent().spellBank = 12, 0
	MOCK.navButton = flyout
	PlayerSpellsFrame:Show()
	manager:AddBindingSet(set)
	equal(On("PAD3"), OURS .. "PAD3", "{left} on a flyout: FamiliarPad's, not the game's Bind")
	MOCK.Press("PAD3")
	MOCK.Press("PAD3", true)
	MOCK.Flush()
	check(ns.UI.QuickBind.IsOpen(), "{left} on Blessings: Quick Bind opens")
	contains(ns.LogText(), "quick bind: open with Blessings in hand", "with the flyout in hand")
	equal(footer.PAD3, nil, "the game's Bind never ran")
	MOCK.Pad("PAD1")
	check(ns.UI.QuickBind.IsOpen(), "bare Cross has no slot of the bar: still in hand")
	equal(picked, nil, "nothing picked up for it")
	local slot = ns.CrossbarSlot("", "dleft")
	MOCK.Pad("PADDLEFT")
	equal(picked and picked[1], 12, "the spellbook's own place of it is picked up")
	equal(MOCK.actions[slot] and MOCK.actions[slot][1], "flyout", "the flyout is in the D-pad Left slot")
	equal(MOCK.actions[slot] and MOCK.actions[slot][2], 7, "Blessings")
	check(not ns.UI.QuickBind.IsOpen(), "and Quick Bind closed, back in the spellbook")
	check(ns.CombatAction("", "dleft") and ns.CombatAction("", "dleft").flyout, "the button opens the game's flyout")
	-- (the author's game, 12 Dec 8:20 AM: the flyout picked up in Quick Bind showed no picture in the box.)
	local hadTexture = GetActionTexture
	GetActionTexture = function(at) return MOCK.actions[at] and MOCK.actions[at][1] == "flyout" and 135993 or nil end
	check(ns.UI.QuickBind.Enter(), "Quick Bind, the flyout on D-pad Left")
	MOCK.Pad("PADDLEFT")
	local hand = ns.UI.QuickBind.Frame().hand
	check(hand:IsShown(), "picked up: the box shows its picture")
	equal(hand:GetTexture(), 135993, "Blessings' own picture")
	ns.UI.QuickBind.Leave()
	GetActionTexture = hadTexture
	-- (No picture from the slot: the spellbook's, or the flyout's first spell's.)
	local hadInfo, hadSlot = GetFlyoutInfo, GetFlyoutSlotInfo
	GetFlyoutInfo = function() return "Blessings", "", 1, true end
	GetFlyoutSlotInfo = function() return 19740, 19740, true, "Blessing of Might" end
	local hadSpell = MOCK.spells[19740]
	MOCK.spells[19740] = { "Blessing of Might", 135908 }
	equal(ns.UI.ActionIcon({ kind = "action", slot = slot, flyout = true, flyoutID = 7 }), 135908, "a flyout's picture without the slot's: its first spell's")
	GetFlyoutInfo, GetFlyoutSlotInfo, MOCK.spells[19740] = hadInfo, hadSlot, hadSpell
	PlayerSpellsFrame:Hide()
	manager:RemoveSet(set)
	MOCK.actions[slot] = nil
	MOCK.Advance(0.1)
	C_SpellBook.PickupSpellBookItem = nil
	GamepadActionBarEditFrame, GamepadSharedUtility, Menu, PlayerSpellsFrame, PlayerSpellsUtil, SmartNavigation = nil, nil, nil, nil, nil, nil
end
