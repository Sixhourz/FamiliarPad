-- The game's own Bind, done by FamiliarPad's Quick Bind (the author, 11 Dec 4:32 PM: the spellbook's
-- {left} and {top} open Quick Bind, {left} with the spell in hand; 12 Dec: the same for a bag
-- item's Bind). And FamiliarPad steps aside while the game's own Bind or Edit Action Bar is open.
--
-- The spellbook (blizzard_playerspellsframe.lua 5408600, SetUpSpellBookGamepad): {left} is a
-- prompt on the spellbook's own footer, Bind, calling GamepadActionBarEditFrame:BindSpellBookItem on
-- a learned spell that isn't passive; {top} is Edit Action Bar, a closure over the edit frame's
-- EnterEditMode made at setup. Neither can be swapped, and FamiliarPad writes nothing into the
-- game's footer. So, as Controller Forever's bank keys do (ControllerForever_BankMove.lua: its own
-- button, the key bound to it while the pointer is on an item, given back when it leaves, the
-- window closes or a fight starts): while the spellbook shows, out of a fight, {left} (on a spell
-- the game would bind) and {top} are bound to FamiliarPad's own button, newest of all, and put on
-- top again each time the game's controls stack changes (the footer binds itself again on every
-- move of its pointer). The rest of the footer (Cross, Circle, the D-pad) stays the game's.
--
-- A bag item: Bind to Action Bar is an entry of the bag's More Actions menu (containerframe.lua
-- 5613773, SetupGamepad). FamiliarPad adds nothing to it: an add-on's entry in that menu (Menu.ModifyMenu
-- "MORE_CONTEXT_ACTIONS") taints it, and its close then calls SetPreferredGamepadInteractTarget
-- blocked (the author's 12:59 AM log, 12 Dec; GAME_FACTS). So, BagPad's way, FamiliarPad takes the bag's
-- {top} for its own Item Menu (UI/BagMenu.lua, with Quick Bind in it; held: Clean Up Bags) and, at the
-- bank and the mailbox, {left} for To Bank, To Bags and Attach (UI/BagMoves.lua), on the same button.
-- The tracker: its Options on a quest can't take an entry either, so {top} on a quest opens FamiliarPad's
-- Quest Options (UI/TrackerMenu.lua), the same way.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("GameBind")
local UI = ns.UI

local GameBind = {}
UI.GameBind = GameBind

ns.defaults.spellbookQuickBind = true

local SQUARE = rawget(_G, "GAMEPAD_FACE_LEFT") or "PAD3"
local TRIANGLE = rawget(_G, "GAMEPAD_FACE_TOP") or "PAD4"

local owner -- FamiliarPad's button the two keys click: the button is its own binding owner
local held = {} -- key -> true while FamiliarPad has it

local function Book()
	return rawget(_G, "PlayerSpellsFrame")
end

-- The game's own read of the spellbook's pointer (PlayerSpellsFrameMixin:GetSmartNavSpellBookItemInfo).
local function Selected()
	local button = ns.Game.Pointed()
	if not button or button.buttonContext ~= "ButtonContext_SpellButton" then
		return nil
	end
	local item = button.GetParent and button:GetParent()
	return item and item.spellBookItemInfo or nil, item
end
GameBind.Selected = Selected

-- A spellbook flyout (a paladin's Blessings, a mage's Portals): the game's pop-up of spells.
local function IsFlyout(info)
	local kinds = Enum and Enum.SpellBookItemType
	return info and kinds and kinds.Flyout ~= nil and info.itemType == kinds.Flyout or false
end
GameBind.IsFlyout = IsFlyout

-- What the game's own Bind would take (IsSpellButtonButtonContextBindable): learned, this spec's,
-- not passive. FamiliarPad binds a spell, and a flyout too (the author, 12 Dec 12:56 AM: Blessings went
-- to the game's Bind and couldn't be bound; players coming from the game's own flyouts need them).
-- A future spell stays the game's.
local function Bindable(info)
	if not info or info.isPassive or info.isOffSpec then
		return false
	end
	if IsFlyout(info) then
		local passive = rawget(_G, "IsPassiveFlyout")
		local ok, yes = pcall(function() return passive and passive(info) end)
		return info.actionID ~= nil and not (ok and yes)
	end
	if not info.spellID then
		return false
	end
	local kinds = Enum and Enum.SpellBookItemType
	return not kinds or info.itemType == nil or info.itemType == kinds.Spell
end

local function BookOpen()
	local book = Book()
	if not (book and book:IsShown()) then
		return false
	end
	local tabs = rawget(_G, "PlayerSpellsUtil") and PlayerSpellsUtil.FrameTabs
	if tabs and tabs.SpellBook and book.IsFrameTabActive then
		local ok, on = pcall(book.IsFrameTabActive, book, tabs.SpellBook)
		return ok and on and true or false
	end
	return true
end

-- Whether the spellbook's {left} / {top} are FamiliarPad's now; {top} also in the game's bag, on
-- an item: FamiliarPad's item menu (UI/BagMenu.lua).
local function Wanted(key)
	if key == TRIANGLE and UI.TrackerMenu and UI.TrackerMenu.Wanted() then
		return true -- (a quest in the tracker: Quest Options, UI/TrackerMenu.lua)
	end
	if key == TRIANGLE and ((UI.BagMenu and UI.BagMenu.Wanted()) or (UI.BagMoves and (UI.BagMoves.Holding() or UI.BagMoves.CleanWanted()))) then
		return true
	end
	if key == SQUARE and UI.BagMoves and UI.BagMoves.Want() then
		return true
	end
	if not (ns.db and ns.db.spellbookQuickBind and part.on) then
		return false
	end
	if InCombatLockdown() or not BookOpen() or ns.ScreenIsOpen("Quick Bind") then
		return false
	end
	if key == SQUARE then
		return Bindable(Selected())
	end
	return key == TRIANGLE
end

-- Binds or lets go of the two keys, as they should be now. Newest of all each time it binds, so it
-- is on top of the footer the game just bound again.
function GameBind.Refresh()
	if not owner or InCombatLockdown() then
		return
	end
	for _, key in ipairs({ SQUARE, TRIANGLE }) do
		local want = Wanted(key)
		if want then
			ns.KeyOwner.Click("spellbook keys", "gamewindow", owner, key, owner:GetName(), key)
		elseif held[key] then
			ns.KeyOwner.Command("spellbook keys", "gamewindow", owner, key, nil)
		end
		if (want and true or nil) ~= held[key] then
			ns.Log("ui", "spellbook: %s %s", key, want and "is FamiliarPad's" or "is the game's again")
		end
		held[key] = want or nil
	end
end

local function LetGo()
	if owner and not InCombatLockdown() then
		ns.KeyOwner.Clear("spellbook keys", owner)
	end
	wipe(held)
end

-- The press: {left} with the spell the pointer is on, {top} with nothing in hand.
local function Pressed(key)
	if InCombatLockdown() then
		return
	end
	if key == TRIANGLE and UI.TrackerMenu and UI.TrackerMenu.Wanted() then
		UI.TrackerMenu.Open()
		GameBind.Refresh()
		return
	end
	if key == TRIANGLE and UI.BagMenu and UI.BagMenu.Wanted() then
		UI.BagMenu.Open()
		GameBind.Refresh()
		return
	end
	if key == SQUARE and UI.BagMoves and UI.BagMoves.Want() then
		UI.BagMoves.Run() -- (To Bank, To Bags, Attach: UI/BagMoves.lua)
		GameBind.Refresh()
		return
	end
	if key == SQUARE then
		local info, item = Selected()
		if not Bindable(info) then
			return
		end
		if IsFlyout(info) then
			-- (A flyout opens only from the game's own bar button, Core/Press.lua: Quick Bind puts it
			-- in a crossbar slot, as the game's Bind does, from the spellbook's own place of it.)
			local bank = item and item.spellBank
			if bank == nil then
				bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
			end
			ns.Log("ui", "spellbook: Bind -> Quick Bind with the flyout %s", tostring(info.name))
			UI.QuickBind.Enter({ carry = { text = info.name or "Flyout", icon = info.iconID,
				flyout = { id = info.actionID, index = item and item.slotIndex, bank = bank } } })
			GameBind.Refresh()
			return
		end
		local action = { kind = "spell", id = info.spellID }
		ns.Log("ui", "spellbook: Bind -> Quick Bind with %s", tostring(info.name))
		UI.QuickBind.Enter({ carry = { action = action, text = info.name or ns.ActionText(action) } })
	elseif key == TRIANGLE then
		ns.Log("ui", "spellbook: Edit Action Bar -> Quick Bind")
		UI.QuickBind.Enter({})
	end
	GameBind.Refresh() -- (Quick Bind open: the keys are the game's again under it)
end

local function Make()
	if owner then
		return
	end
	owner = CreateFrame("Button", "FamiliarPadSpellbookKeys", UIParent)
	owner:Hide() -- (clicked by its bindings only; never seen)
	-- (Every key acts once the press is over: the release isn't left to the game. {top} in the bag
	-- also hears its down: held, a ring fills and Clean Up Bags runs, UI/BagMoves.lua.)
	owner:RegisterForClicks("AnyDown", "AnyUp")
	owner:SetScript("OnClick", function(_, key, down)
		local moves = UI.BagMoves
		if key == TRIANGLE and moves and (moves.Holding() or (down and moves.CleanWanted())) then
			if down then
				moves.HoldStart()
				return
			end
			if moves.HoldEnd() then
				GameBind.Refresh()
				return -- (the hold did its Clean Up)
			end
		elseif down then
			return
		end
		Pressed(key)
	end)
end

-- The spellbook (Blizzard_PlayerSpells loads when it is first opened).
local bookHooked = false
local function HookBook()
	local book = Book()
	if bookHooked or not book then
		return
	end
	bookHooked = true
	part.HookScript(book, "OnShow", function(...)
		GameBind.Refresh(...)
		ns.Send("SPELLBOOK_SHOWN") -- (What's New's Any Button hint: Core/Hints.lua)
	end)
	part.HookScript(book, "OnHide", LetGo)
	if type(book.SetTab) == "function" then
		part.Hook(book, "SetTab", GameBind.Refresh)
	end
end

-- The game's controls stack: every set going on or off (the footer binding itself again).
local stackHooked = false
local function HookStack()
	local manager = ns.Game.Stack()
	if stackHooked or not manager or type(manager.AddBindingSet) ~= "function" then
		return
	end
	stackHooked = true
	local function Changed()
		GameBind.Refresh()
		if UI.BagMenu then
			UI.BagMenu.StackChanged()
		end
		if UI.BagMoves then
			UI.BagMoves.Draw()
		end
		if UI.TrackerMenu then
			UI.TrackerMenu.StackChanged()
		end
	end
	part.Hook(manager, "AddBindingSet", Changed)
	part.Hook(manager, "RemoveSet", Changed)
end

-- The game's own Bind and Edit Action Bar (actionbareditframe.lua 7050698): its frame catches the
-- pad itself (OnGamePadButtonDown, AttemptBindDown) and the press goes on to the bindings, so a
-- FamiliarPad button under it would cast. While it shows, FamiliarPad takes no button (ns.ApplyBinds).
local editOpen = false
function ns.GameBindOpen()
	return editOpen
end
local editHooked = false
local function HookEdit()
	local edit = ns.Game.EditFrame()
	if editHooked or not edit then
		return
	end
	editHooked = true
	part.HookScript(edit, "OnShow", function()
		editOpen = true
		ns.ApplyBinds("the game's own Bind is open")
	end)
	part.HookScript(edit, "OnHide", function()
		editOpen = false
		ns.ApplyBinds("the game's own Bind closed")
	end)
	editOpen = edit:IsShown() and true or false
end

local function HookAll()
	Make()
	HookBook()
	HookStack()
	HookEdit()
end
part.On("PLAYER_LOGIN", HookAll)
part.On("ADDON_LOADED", function(_, name)
	if name == "Blizzard_PlayerSpells" or name == "Blizzard_GamepadActionBars" then
		HookAll()
		GameBind.Refresh()
	end
end)
-- A fight: the keys go back to the game at once (the event comes before the lockdown); after it,
-- FamiliarPad's again if the spellbook is still open.
part.On("PLAYER_REGEN_DISABLED", LetGo)
part.On("PLAYER_REGEN_ENABLED", function() GameBind.Refresh() end)
-- (On: the hooks a spellbook or bar add-on loaded while it was off needs (its ADDON_LOADED went unheard),
-- the game's own Bind looked at again (its OnShow / OnHide too), then the keys. Off: given back.)
function part.Enable()
	HookAll()
	local edit = ns.Game.EditFrame()
	editOpen = edit and edit:IsShown() and true or false
	GameBind.Refresh()
end
function part.Disable()
	GameBind.Refresh()
end
