-- What a ring looks like: its slices round the middle of the screen, drawn with the game's
-- round crossbar slots, the one the stick points at bigger and lit, and its name in the
-- middle. A plain frame over the ring's secure frame (Core/Rings.lua): it shows and hides
-- with it and never touches anything protected. Its OnUpdate runs only while a ring is open.
-- Interface › Rings look sets how it looks (ns.db.ringLook): what the middle says, how dark the
-- background is, how the pick shows, a rumble on each new pick, a sound when a slice is cast,
-- and a fade in as it opens. Its size and where it opens are Edit Mode's (ns.db.layout).

local _, ns = ...
local UI = ns.UI

ns.defaults.ringLook = {
	centre = "both", -- "both" (the ring's name, then the pick's), "pick" (only the pick's), "none"
	back = 0.6, -- the background's alpha
	highlight = "both", -- "both" (bigger and lit), "lit", "grow"
	rumble = "light", -- "off", "light", "strong": a short rumble on each new pick
	sound = false, -- a click when a slice is cast
	open = 0.1, -- the fade in, in seconds (0: none)
}
local RUMBLE = { light = 0.25, strong = 0.6 }

local function Look(key)
	return ns.db and ns.db.ringLook and ns.db.ringLook[key]
end

-- A short rumble (C_GamePad.SetVibration, then StopVibration a moment later).
function UI.RingRumble()
	local strength = RUMBLE[Look("rumble")]
	if not strength or not (C_GamePad and C_GamePad.SetVibration) then
		return
	end
	pcall(C_GamePad.SetVibration, "Low", strength)
	C_Timer.After(0.08, function()
		if C_GamePad.StopVibration then pcall(C_GamePad.StopVibration) end
	end)
end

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

local function CentreText(display, action)
	local centre = Look("centre")
	if centre == "none" then
		return ""
	elseif action then
		return ns.ActionText(action)
	elseif centre == "pick" then
		return ""
	end
	return display.ring.name
end

local function Point(display, elapsed)
	local ring = display.ring
	if display.fade then
		display.fade = display.fade + (elapsed or 0)
		local time = Look("open") or 0
		display:SetAlpha(time > 0 and math.min(1, display.fade / time) or 1)
		if display.fade >= time then
			display.fade = nil
		end
	end
	local count = #display.used
	local dx, dy = Aim(ring)
	local at = dx and count > 0 and ns.SliceAt(dx, dy, count) or nil
	if at == display.at then
		return
	end
	if at and display.at ~= false then
		UI.RingRumble()
	end
	display.at = at
	local highlight = Look("highlight")
	for index, slot in ipairs(display.slots) do
		local on = index == at
		local grow = on and highlight ~= "lit"
		local lit = on and highlight ~= "grow"
		slot:SetSize(grow and SLOT * GROW or SLOT, grow and SLOT * GROW or SLOT)
		slot.border:SetAtlas(lit and "gamepad-actionbar-circleslot-border-selected" or "gamepad-actionbar-circleslot-border-normal")
	end
	display.name:SetText(CentreText(display, at and display.used[at]))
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
			display.fade = (Look("open") or 0) > 0 and 0 or nil
			display:SetAlpha(display.fade and 0 or 1)
			display.back:SetAlpha(Look("back") or 0.6)
			Point(display, 0)
			display:SetScript("OnUpdate", Point)
			ns.Log("ring", "open %s", ring.name)
		end)
		ring.frame:HookScript("OnHide", function()
			display:SetScript("OnUpdate", nil)
			local picked = ring.frame:GetAttribute("picked")
			if picked and display.used[picked] and Look("sound") and PlaySound then
				PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
			end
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
	display.back:SetAlpha(Look("back") or 0.6)
	display.name:SetText(count > 0 and CentreText(display) or (ring.name .. ": empty"))
end
