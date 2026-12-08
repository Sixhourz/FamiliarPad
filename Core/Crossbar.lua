-- The game's own controller binds ("crossbar"): Forever keeps them in ordinary action slots,
-- four bars of eight per page (blizzard_gamepadactionbars/actionbindingutil.lua, 1.60.1):
--
--   bar 1 Top = Button, 2 Left = LT + Button, 3 Right = RT + Button, 4 Bottom = LT + RT + Button
--   in each bar: 1 D-pad left, 2 up, 3 right, 4 down; 5 X (left), 6 Y (top), 7 B (right), 8 A
--   slots 5 to 8 of the Top bar are reserved (the game's Jump, Interact and menu buttons)
--
-- Padline reads them as each button's In Combat action: a button backed by a crossbar slot
-- fires that slot (type "action"), so the spellbook's Bind, which fills the slot, fills
-- Padline's layout too, with nothing to copy. Shoulders, sticks and back buttons have no
-- crossbar slot and keep Padline's own binds. Page 1 only for now.

local _, ns = ...

local BAR = { [""] = 1, LT = 2, RT = 3, LTRT = 4 }
local IN_BAR = { dleft = 1, up = 2, dright = 3, down = 4, left = 5, top = 6, right = 7, bottom = 8 }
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

-- What the crossbar holds for a layer and spot: { kind = "action", slot = n, shows = action }
-- where shows is the spell, item or macro in it, or nil if the slot is empty.
function ns.CrossbarAction(layer, spot)
	local slot = ns.CrossbarSlot(layer, spot)
	if not slot or not HasAction(slot) then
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
	return { kind = "action", slot = slot, shows = shows }
end

-- What a button does in a fight: the crossbar's slot if it holds something, else Padline's.
function ns.CombatAction(layer, spot)
	local crossbar = ns.CrossbarAction(layer, spot)
	if crossbar then
		return crossbar
	end
	local bind = ns.GetBind(layer, spot)
	return bind and bind.combat
end

-- The game's slot changed (its own Bind, or a spell dragged on): the buttons follow.
ns.On("ACTIONBAR_SLOT_CHANGED", function(_, slot)
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		for spot in pairs(IN_BAR) do
			if ns.CrossbarSlot(layer, spot) == slot then
				ns.Log("bind", "crossbar %s now %s", ns.BindName(layer, spot), ns.ActionText(ns.CombatAction(layer, spot)))
				ns.ApplyBinds("crossbar slot changed")
				return
			end
		end
	end
end)
