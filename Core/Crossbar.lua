-- The game's own controller binds ("crossbar"): Forever keeps them in ordinary action slots,
-- four bars of eight per page (blizzard_gamepadactionbars/actionbindingutil.lua, 1.60.1):
--
--   bar 1 Top = Button, 2 Left = LT + Button, 3 Right = RT + Button, 4 Bottom = LT + RT + Button
--   in each bar: 1 D-pad left, 2 up, 3 right, 4 down; 5 X (left), 6 Y (top), 7 B (right), 8 A
--   slots 5 to 8 of the Top bar are reserved (the game's Jump, Interact and menu buttons)
--
-- FamiliarPad reads them as each button's In Combat action: a button backed by a crossbar slot
-- fires that slot (type "action"), so the spellbook's Bind, which fills the slot, fills
-- FamiliarPad's layout too, with nothing to copy. Shoulders, sticks and back buttons have no
-- crossbar slot and keep FamiliarPad's own binds. Page 1 only for now.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. Its slots are noted again at the re-bind of Enable, BINDS_APPLIED.)
local part = ns.Part("Crossbar")

local BAR = { [""] = 1, LT = 2, RT = 3, LTRT = 4 }
local IN_BAR = { dleft = 1, up = 2, dright = 3, down = 4, left = 5, top = 6, right = 7, bottom = 8 }
ns.IN_BAR = IN_BAR
local SLOTS_PER_BAR, RESERVED_FIRST, RESERVED = 8, 5, 4
local SLOTS_PER_PAGE = 32

-- The page unit slot (1 to 32) of a layer and spot, or nil if it has none or it's reserved.
function ns.PageUnitSlot(layer, spot)
	local bar, place = BAR[layer], IN_BAR[spot]
	if not (bar and place) then
		return nil
	end
	local slot = (bar - 1) * SLOTS_PER_BAR + place
	if slot >= RESERVED_FIRST and slot < RESERVED_FIRST + RESERVED then
		return nil
	end
	return slot
end

-- The action slot the game stores a layer and spot's crossbar bind in, or nil.
function ns.CrossbarSlot(layer, spot, page)
	page = page or 1
	local unitSlot = ns.PageUnitSlot(layer, spot)
	if not unitSlot or not (C_GamepadUI and C_GamepadUI.GetFirstGamepadActionStorageSlotIndex) then
		return nil
	end
	local util = GamepadActionBarBindingUtil
	if util and util.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID then
		return util.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID(page, unitSlot)
	end
	-- (The same sum as the game's, for when its file isn't loaded.)
	local first = C_GamepadUI.GetFirstGamepadActionStorageSlotIndex()
	local slot = first + (SLOTS_PER_PAGE - RESERVED) * (page - 1) + unitSlot - 1
	if unitSlot >= RESERVED_FIRST then
		slot = slot - RESERVED
	end
	return slot
end

-- A form's or stance's own bar (spec "Forms and stances in v1"; stancebar.lua, file 7050700):
-- while the game's stance bar covers one of its sets (C_ActionBar.HasBonusActionBar, the set
-- chosen by GamepadStanceBarOverride), that set's buttons use the form's own slots. Returns the
-- set it covers and the form's name, or nil. Read for Quick Bind and Your Buttons only: the
-- presses already follow the game's stance bar (Core/Press.lua), out of the fight's reach.
function ns.FormCover()
	local bonus = C_ActionBar and C_ActionBar.HasBonusActionBar
	if not (bonus and bonus()) then
		return nil
	end
	local unit = ns.Game.PageUnit()
	local bar = unit and unit.TopCenteredAnchor and unit.TopCenteredAnchor.StanceBar
	if not (bar and bar.IsShown and bar:IsShown() and ns.OverrideLayer) then
		return nil
	end
	local layer = ns.OverrideLayer(bar)
	if not layer then
		return nil
	end
	local form = GetShapeshiftForm and GetShapeshiftForm() or 0
	local spell = form > 0 and select(4, GetShapeshiftFormInfo(form)) or nil
	local name = spell and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spell) or nil
	return layer, name or "Your form", bar
end

-- The form's own action slot for a button of the set its bar covers, or nil: the slot the game's
-- stance bar button for that spot holds (UpdateWithStorageId), else counted from the first.
function ns.FormSlot(layer, spot)
	local covered, _, bar = ns.FormCover()
	local index = IN_BAR[spot]
	if covered ~= layer or not index then
		return nil
	end
	local button = bar.GetActionButtonByIndex and bar:GetActionButtonByIndex(index)
	local slot = button and (button.action or (button.GetAttribute and button:GetAttribute("action")))
	if type(slot) == "number" then
		return slot
	end
	local first = C_GamepadUI and C_GamepadUI.GetFirstGamepadActionBarStorageSlotIndexForActiveStance
	first = first and first()
	return first and (first + index - 1) or nil
end

-- What the form's slot for a button holds: a spell or an item, false when it is empty, nil when no
-- form's bar covers the set (then the button's own, ns.ButtonAction).
function ns.FormAction(layer, spot)
	local slot = ns.FormSlot(layer, spot)
	if not slot then
		return nil
	end
	if not ns.API.HasAction(slot) then
		return false
	end
	local kind, id = GetActionInfo(slot)
	if kind == "spell" or kind == "item" then
		return { kind = kind, id = id }
	elseif kind == "macro" then
		return { kind = "macro", name = GetMacroInfo and GetMacroInfo(id) or tostring(id) }
	end
	return { kind = "action", slot = slot }
end

-- The slot Quick Bind and Your Buttons read and write for a button: the form's while its bar
-- covers the set, else the crossbar's.
function ns.EditSlot(layer, spot)
	return ns.FormSlot(layer, spot) or ns.CrossbarSlot(layer, spot)
end

-- Puts an action (a spell, an item or a macro) in one of the game's action slots, as its Bind
-- does; out of a fight only. Returns true when it landed.
function ns.PlaceInSlot(slot, action)
	if InCombatLockdown() or not (slot and action) then
		return false
	end
	ClearCursor()
	-- (Forever has only the C_ pick-ups for spells and items: GAME_FACTS, functions missing.)
	if action.kind == "spell" and C_Spell and C_Spell.PickupSpell then
		C_Spell.PickupSpell(action.id)
	elseif action.kind == "item" and C_Item and C_Item.PickupItem then
		C_Item.PickupItem(action.id)
	elseif action.kind == "macro" and PickupMacro then
		PickupMacro(action.name or action.id)
	else
		return false
	end
	if not GetCursorInfo() then
		return false
	end
	PlaceAction(slot)
	ClearCursor()
	return true
end

-- What the crossbar holds for a layer and spot: { kind = "action", slot = n, shows = action }
-- where shows is the spell, item or macro in it, or nil if the slot is empty.
function ns.CrossbarAction(layer, spot)
	local slot = ns.CrossbarSlot(layer, spot)
	if not slot or not ns.API.HasAction(slot) then
		return nil
	end
	local kind, id = GetActionInfo(slot)
	local shows
	if kind == "spell" then
		shows = { kind = "spell", id = id }
	elseif kind == "item" then
		shows = { kind = "item", id = id }
	elseif kind == "macro" then
		shows = { kind = "macro", name = GetMacroInfo and GetMacroInfo(id) or tostring(id) }
	end
	-- (flyout: the slot opens one of the game's pop-ups of spells, a paladin's Auras; only the
	-- game's own crossbar button can open it, Core/Press.lua.)
	return { kind = "action", slot = slot, shows = shows, flyout = kind == "flyout" or nil,
		flyoutID = kind == "flyout" and id or nil }
end

-- What a button does in a fight: the crossbar's slot if it holds something, else FamiliarPad's.
function ns.CombatAction(layer, spot)
	local crossbar = ns.CrossbarAction(layer, spot)
	if crossbar then
		return crossbar
	end
	local bind = ns.GetBind(layer, spot)
	-- (Nothing set: FamiliarPad's own targeting on the shoulders and their layers, Core/Targeting.lua.)
	-- (Start: FamiliarPad's Main Menu, Core/MainMenu.lua.)
	return bind and bind.combat or (ns.MainMenuAction and ns.MainMenuAction(layer, spot))
		or (ns.DefaultAction and ns.DefaultAction(layer, spot)) or nil
end

-- The game's own face buttons on the bare layer, which FamiliarPad leaves alone until changed
-- (mainactionbarframe.lua, the top bar's reserved slots): A Jump, X Interact, Y Inspect, B Back.
ns.GAME_FACE = {
	bottom = { kind = "game", name = "JUMP", atlas = "gamepad-ability-icon-jump" },
	left = { kind = "game", name = "INTERACTTARGET", texture = "Interface\\Cursor\\Interact" },
	top = { kind = "game", name = "INSPECT", atlas = "crosshair_inspect_32" },
	right = { kind = "game", name = "BACK", atlas = "128-redbutton-exit", out = 6 },
	-- (The stick clicks, in the game's controller mode: L3 its Auto Run, R3 its ping, a tap pings
	-- and a hold opens the ping wheel. Bound by the game's own binding context, which Lua can't
	-- read: GAME_FACTS, "The game's own L3 and R3". as: the action that is the same thing in
	-- FamiliarPad, for moving it. Held list items 7 and 17, the author 11 Dec.)
	l3 = { kind = "game", name = "TOGGLEAUTORUN", texture = "Interface\\Icons\\INV_Boots_05",
		as = { kind = "command", name = "TOGGLEAUTORUN" } },
	r3 = { kind = "game", name = "PING", texture = "Interface\\Icons\\Spell_Fire_Flare",
		as = { kind = "special", name = "PING" } },
}

-- What a button does In Combat, for every screen that shows it (the bar, Keybindings, the
-- Binds list, Quick Bind): FamiliarPad's action or default, the crossbar slot, or the game's own face
-- button. nil: nothing.
function ns.ButtonAction(layer, spot)
	return ns.CombatAction(layer, spot) or (layer == "" and not ns.GameFaceOff(spot) and ns.GAME_FACE[spot]) or nil
end

-- The game's own action taken off its bare face button (the author, 10 Dec: "I cannot unbind Back
-- when it's in the default position"): saved as the button's "off", as FamiliarPad's default
-- targeting is (ns.DefaultOff), so each spec has its own and Reset To Default and Undo treat it
-- as any bind. FamiliarPad then takes the button and it does nothing, until something is put on it.
function ns.GameFaceOff(spot)
	local bind = ns.GAME_FACE[spot] and ns.GetBind and ns.GetBind("", spot)
	return bind and bind.off and true or false
end
function ns.SetGameFaceOff(spot, off)
	if not ns.GAME_FACE[spot] then
		return
	end
	local binds = ns.Binds()
	local entry = binds[""][spot] or {}
	entry.off = off and true or nil
	binds[""][spot] = next(entry) and entry or nil
	ns.Log("bind", "%s: the game's own %s", ns.BindName("", spot), off and "off" or "back")
	if ns.ApplyBinds then
		ns.ApplyBinds("game's own " .. (off and "off" or "back"))
	end
end

-- What the player has put on a button, as one bundle to move (Quick Bind): the In Combat
-- action (the crossbar slot's, where the button has one), the Out of Combat one and the Hold.
-- nil: nothing of the player's (the game's own action or FamiliarPad's default isn't theirs to
-- move). Second value: true if the slot holds something FamiliarPad can't carry (a flyout, a set).
function ns.ButtonOwn(layer, spot)
	local bind = ns.GetBind(layer, spot) or {}
	local crossbar = ns.CrossbarAction(layer, spot)
	if crossbar and not crossbar.shows then
		return nil, true
	end
	local combat = crossbar and crossbar.shows or bind.combat
	if not (combat or bind.idle or bind.hold) then
		return nil
	end
	return { combat = combat, idle = bind.idle, hold = bind.hold }
end
-- Puts such a bundle on a button; nil empties it.
function ns.SetButton(layer, spot, own)
	ns.BindsTogether(function()
		for _, which in ipairs(ns.WHICH) do
			ns.SetBind(layer, spot, which, own and own[which] or nil)
		end
	end)
end

-- The game's slot changed (its own Bind, or a spell dragged on): the buttons follow.
-- (Only when what the slot HOLDS changed. The game sends ACTIONBAR_SLOT_CHANGED for a slot each
-- time its action is used as well, the author's log of 9 Dec: every cast re-made all ten buttons and
-- drew every bar slot again, which he felt as input delay. So each slot's content is kept, and
-- the event is passed on, as CROSSBAR_CHANGED, only where it differs.)
local held = {}
local function Holds(slot)
	local kind, id = GetActionInfo(slot)
	return kind and (tostring(kind) .. ":" .. tostring(id)) or ""
end
local function Note()
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		for spot in pairs(IN_BAR) do
			local slot = ns.CrossbarSlot(layer, spot)
			if slot then
				held[slot] = Holds(slot)
			end
		end
	end
end
part.Listen("BINDS_APPLIED", Note)
part.On("ACTIONBAR_SLOT_CHANGED", function(_, changed)
	local first
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		for spot in pairs(IN_BAR) do
			local slot = ns.CrossbarSlot(layer, spot)
			-- (Slot 0 or none: the game means every slot.)
			if slot and (slot == changed or not changed or changed == 0) then
				local now = Holds(slot)
				if now ~= held[slot] then
					held[slot] = now
					first = first or { layer, spot }
				end
			end
		end
	end
	if first then
		ns.Log("bind", "crossbar %s now %s", ns.BindName(first[1], first[2]),
			ns.ActionText(ns.CombatAction(first[1], first[2])))
		ns.ApplyBinds("crossbar slot changed")
		ns.Send("CROSSBAR_CHANGED")
	end
end)

-- The spellbook's place of a flyout (its slot index), found again if not given.
local function FlyoutIndex(flyout)
	if flyout.index then
		return flyout.index, flyout.bank
	end
	local book = C_SpellBook
	local kinds = Enum and Enum.SpellBookItemType
	if not (book and book.GetNumSpellBookSkillLines and kinds and kinds.Flyout) then
		return nil
	end
	local bank = flyout.bank or (Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
	for line = 1, book.GetNumSpellBookSkillLines() or 0 do
		local info = book.GetSpellBookSkillLineInfo(line)
		local first = (info and info.itemIndexOffset or 0) + 1
		for index = first, first + (info and info.numSpellBookItems or 0) - 1 do
			local item = book.GetSpellBookItemInfo(index, bank)
			if item and item.itemType == kinds.Flyout and item.actionID == flyout.id then
				return index, bank
			end
		end
	end
	return nil
end

-- Puts a spellbook flyout into a crossbar slot, as the game's own Bind does
-- (GamepadActionBarEditFrame:BindSpellBookItem, then AssignActionToGamepadStandardSlot with
-- C_SpellBook.PickupSpellBookItem). Out of a fight only. Returns true if it went in.
function ns.PlaceFlyout(slot, flyout)
	if not slot or not flyout or InCombatLockdown() then
		return false
	end
	local pick = C_SpellBook and C_SpellBook.PickupSpellBookItem
	local index, bank = FlyoutIndex(flyout)
	if not (pick and index) then
		ns.Log("bind", "crossbar slot %d: flyout %s not found in the spellbook", slot, tostring(flyout.id))
		return false
	end
	local util = GamepadActionBarBindingUtil
	local placed
	if util and util.AssignActionToGamepadStandardSlot then
		placed = util.AssignActionToGamepadStandardSlot(slot, pick, index, bank)
	else
		ClearCursor()
		pick(index, bank)
		PlaceAction(slot)
		ClearCursor()
		local kind, id = GetActionInfo(slot)
		placed = kind == "flyout" and id == flyout.id
	end
	ns.Log("bind", "crossbar slot %d: flyout %s %s", slot, tostring(flyout.id), placed and "in" or "refused")
	return placed and true or false
end

-- Puts an action into the crossbar slot of a layer and spot (nil empties it), the way the
-- game's own Bind does. Returns false if the spot has no slot. Out of a fight only.
local PICKUP = {
	spell = function(action) ns.API.PickupSpell(action.id) end,
	item = function(action) ns.API.PickupItem(action.id) end,
	macro = function(action) PickupMacro(action.name) end,
}
function ns.SetCrossbar(layer, spot, action)
	local slot = ns.CrossbarSlot(layer, spot)
	if not slot or InCombatLockdown() then
		return false
	end
	if action and not PICKUP[action.kind] then
		-- (A command can't live in an action slot: empty it, so FamiliarPad's bind is used.)
		action = nil
	end
	local util = GamepadActionBarBindingUtil
	if not action then
		if ns.API.HasAction(slot) then
			if util and util.ClearActionFromGamepadSlot then
				util.ClearActionFromGamepadSlot(slot)
			else
				PickupAction(slot)
				ClearCursor()
			end
		end
	elseif util and util.AssignActionToGamepadStandardSlot then
		util.AssignActionToGamepadStandardSlot(slot, PICKUP[action.kind], action)
	else
		ClearCursor()
		PICKUP[action.kind](action)
		PlaceAction(slot)
		ClearCursor()
	end
	ns.Log("bind", "crossbar slot %d: %s", slot, ns.ActionText(action))
	return true
end
