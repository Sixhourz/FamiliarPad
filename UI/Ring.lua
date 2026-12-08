-- What a ring looks like: its slices round the middle of the screen, drawn with the game's
-- round crossbar slots, the one the stick points at bigger and lit, and its name in the
-- middle. A plain frame over the ring's secure frame (Core/Rings.lua): it shows and hides
-- with it and never touches anything protected. Its OnUpdate runs only while a ring is open.

local _, ns = ...
local UI = ns.UI

local SLOT, GROW, GAP = 44, 1.2, 10

-- How far from the middle the slices sit: far enough that neighbours never touch.
function UI.RingRadius(count)
	return math.max(96, count * (SLOT * GROW + GAP) / (2 * math.pi))
end

local function Aim(ring)
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	local stick = state and state.sticks and state.sticks[ns.RingStick(ns.RingOption(ring.id, "stick"))]
	if stick and (stick.len or 0) >= ns.db.rings.stickMin then
		return stick.x, stick.y
	end
end

local function Point(display)
	local ring = display.ring
	local count = #display.used
	local dx, dy = Aim(ring)
	local at = dx and count > 0 and ns.SliceAt(dx, dy, count) or nil
	if at == display.at then
		return
	end
	display.at = at
	for index, slot in ipairs(display.slots) do
		local on = index == at
		slot:SetSize(on and SLOT * GROW or SLOT, on and SLOT * GROW or SLOT)
		slot.border:SetAtlas(on and "gamepad-actionbar-circleslot-border-selected" or "gamepad-actionbar-circleslot-border-normal")
	end
	local action = at and display.used[at]
	display.name:SetText(action and ns.ActionText(action) or ring.name)
end

local function MakeSlot(display)
	local slot = CreateFrame("Frame", nil, display)
	UI.Name(slot, "ring.slot", "overlay")
	slot.icon = slot:CreateTexture(nil, "ARTWORK")
	slot.icon:SetPoint("TOPLEFT", 4, -4)
	slot.icon:SetPoint("BOTTOMRIGHT", -4, 4)
	slot.mask = slot:CreateMaskTexture()
	slot.mask:SetAllPoints(slot.icon)
	slot.mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	slot.icon:AddMaskTexture(slot.mask)
	slot.border = slot:CreateTexture(nil, "OVERLAY")
	slot.border:SetAllPoints()
	slot.border:SetAtlas("gamepad-actionbar-circleslot-border-normal")
	slot.count = UI.Text(slot, "NumberFontNormalSmall")
	slot.count:SetPoint("BOTTOMRIGHT", -2, 2)
	return slot
end

-- Places the slices of a ring (called by Core/Rings.lua whenever they change, out of a fight).
function UI.RingLayout(ring)
	local display = ring.display
	if not display then
		display = CreateFrame("Frame", nil, ring.frame)
		UI.Name(display, "ring")
		display:SetAllPoints()
		display.ring = ring
		display.slots = {}
		display.back = display:CreateTexture(nil, "BACKGROUND")
		display.back:SetAtlas("gamepad-actionbar-focus-bg-circ")
		display.back:SetPoint("CENTER")
		display.back:SetAlpha(0.6)
		display.name = UI.Text(display, "GameFontNormalLarge", UI.COLOR.gold)
		display.name:SetPoint("CENTER")
		display.name:SetWidth(150)
		display.name:SetWordWrap(true)
		ring.display = display
		ring.frame:HookScript("OnShow", function()
			display.at = false
			Point(display)
			display:SetScript("OnUpdate", Point)
			ns.Log("ring", "open %s", ring.name)
		end)
		ring.frame:HookScript("OnHide", function()
			display:SetScript("OnUpdate", nil)
			local picked = ring.frame:GetAttribute("picked")
			ns.Log("ring", "close %s: %s", ring.name, picked and ns.ActionText(display.used[picked]) or "nothing")
		end)
		UI.AddRoot(display, true)
	end
	-- Only slices the game can act on (the same ones Core/Rings.lua gave the button).
	display.used = {}
	for _, action in ipairs(ring.slices) do
		if ns.SliceAttributes(action) then
			table.insert(display.used, action)
		end
	end
	local count = #display.used
	local radius = UI.RingRadius(count)
	local size = 2 * radius + SLOT * GROW + 8
	ring.frame:SetSize(size, size)
	display.back:SetSize(2 * radius - SLOT, 2 * radius - SLOT)
	for index, action in ipairs(display.used) do
		local slot = display.slots[index] or MakeSlot(display)
		display.slots[index] = slot
		local angle = ns.SliceAngle(index, count)
		slot:ClearAllPoints()
		slot:SetPoint("CENTER", radius * math.sin(angle), radius * math.cos(angle))
		slot:SetSize(SLOT, SLOT)
		slot.icon:SetTexture(UI.ActionIcon(action))
		local items = action.kind == "item" and C_Item.GetItemCount(action.id) or 0
		slot.count:SetText(items > 1 and items or "")
		slot:Show()
	end
	for index = count + 1, #display.slots do
		display.slots[index]:Hide()
	end
	display.name:SetText(count > 0 and ring.name or (ring.name .. ": empty"))
end
