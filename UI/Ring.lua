-- What a ring looks like: a wheel like WoW Forever's own (UI/Wheel.lua: dark fill, bronze rim,
-- hub and dividers), its slices in the game's round crossbar slots, the one the stick points at
-- bigger and lit, and its name in the hub. A plain frame over the ring's secure frame (Core/Rings.lua): it shows and hides
-- with it and never touches anything protected. Its OnUpdate runs only while a ring is open.
-- Interface › Rings look sets how it looks (ns.db.ringLook): what the middle says, how dark the
-- background is, how the pick shows, a rumble on each new pick, a sound when a slice is cast,
-- and a fade in as it opens. Its size and where it opens are Edit Mode's (ns.db.layout).

local _, ns = ...
local UI = ns.UI

ns.defaults.ringLook = {
	centre = "both", -- "both" (the ring's name, then the pick's), "pick" (only the pick's), "none"
	back = 0.85, -- how dark the wheel's fill is (its alpha)
	highlight = "both", -- "both" (bigger and lit), "lit", "grow"
	rumble = "light", -- "off", "light", "strong": a short rumble on each new pick
	sound = false, -- a click when a slice is cast
	open = 0.1, -- the fade in, in seconds (0: none)
}
local RUMBLE = { light = 0.25, strong = 0.6 }

-- A saved file from before the wheel (8 Dec): its Background was the old plain circle's 60%,
-- which leaves the wheel's fill too thin to stand off the world: it starts at the wheel's own.
-- The old Start menu restyle's switch goes with it.
ns.OnLoad = ns.OnLoad or {}
table.insert(ns.OnLoad, function()
	local look = ns.db.ringLook
	if not look.wheel then
		look.wheel = true
		if look.back == 0.6 then
			look.back = ns.defaults.ringLook.back
		end
		look.startLook = nil
	end
end)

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

-- How far from the middle the slices sit: far enough that neighbours never touch, and that the
-- hub has room for a name.
function UI.RingRadius(count)
	return math.max(110, count * (SLOT * GROW + GAP) / (2 * math.pi))
end
-- The wheel's outer edge, for slices sitting that far out.
function UI.WheelRadius(count)
	return UI.RingRadius(count) / UI.WHEEL.icons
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
	if display.walked then -- (Debug on: how far the walking stick was out, and how fast the character went)
		local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
		local walk = state and state.sticks and state.sticks[ns.RingStick(ns.RingOption(ring.id, "stick") == "Left" and "Right" or "Left")]
		display.pushed = math.max(display.pushed, walk and walk.len or 0)
		display.walked = math.max(display.walked, GetUnitSpeed and GetUnitSpeed("player") or 0)
	end
	local count = #display.used
	local dx, dy = Aim(ring)
	local at = dx and count > 0 and ns.SliceAt(dx, dy, count) or nil
	-- (The live preview's ring: a slice stays picked while the stick is at rest.)
	if not at and display.demo and count > 0 then
		at = math.min(display.demo, count)
	end
	-- (Cast on Stick Release: let go of the stick, the spot pointed last stays lit until the cast.)
	if not at and display.at and ns.db.rings.castOn == "stick" then
		return
	end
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
	display.wheel:Light(at and highlight ~= "grow" and at or nil)
	display.name:SetText(CentreText(display, at and display.used[at]))
end

local function MakeSlot(display)
	local slot = CreateFrame("Frame", nil, display)
	UI.Name(slot, "ring.slot", "overlay")
	slot.icon = slot:CreateTexture(nil, "ARTWORK")
	slot.icon:SetPoint("TOPLEFT", 4, -4)
	slot.icon:SetPoint("BOTTOMRIGHT", -4, 4)
	slot.mask = UI.Round(slot, slot.icon)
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
		UI.Sized(display) -- (the middle's name at the window's sizes; redesign group 4)
		UI.Name(display, "ring")
		display:SetAllPoints()
		display.ring = ring
		display.slots = {}
		display.wheel = UI.Wheel(display)
		display.name = UI.Text(display, "GameFontNormal", UI.COLOR.gold)
		display.name:SetPoint("CENTER")
		display.name:SetWordWrap(true)
		display.name:SetMaxLines(4)
		ring.display = display
		ring.frame:HookScript("OnShow", function()
			display.at = false
			display.fade = (Look("open") or 0) > 0 and 0 or nil
			display:SetAlpha(display.fade and 0 or 1)
			display.wheel.fill:SetAlpha(Look("back") or 0.85)
			Point(display, 0)
			display:SetScript("OnUpdate", Point)
			if ns.RingCamera and ring.id then ns.RingCamera(true, ring) end
			ns.Log("ring", "open %s", ring.name)
			-- (the author, 9 Dec: the character stops while a ring is open. With Cast On: Stick
			-- Release nothing of Padline's takes the walking stick, so what the game has is
			-- written down: the next log shows what holds it.)
			if ns.Logging("ring") then
				local frame, keys = ring.frame, {}
				for _, key in ipairs({ "PADLSTICKUP", "PADLSTICKDOWN", "PADLSTICKLEFT", "PADLSTICKRIGHT", "PADRSTICKUP" }) do
					table.insert(keys, key .. "=" .. tostring(GetBindingAction and GetBindingAction(key, true) or "?"))
				end
				ns.Log("ring", "open: cast on %s · aim %s · ring takes sticks=%s · camera speeds %s / %s · moving %.1f · %s",
					tostring(ns.db.rings.castOn), tostring(ns.RingOption(ring.id, "stick")),
					tostring(frame.IsGamePadStickEnabled and frame:IsGamePadStickEnabled()),
					tostring(GetCVar("GamePadCameraYawSpeed")), tostring(GetCVar("GamePadCameraPitchSpeed")),
					GetUnitSpeed and GetUnitSpeed("player") or -1, table.concat(keys, " "))
				display.walked, display.pushed = 0, 0
			end
		end)
		ring.frame:HookScript("OnHide", function()
			display:SetScript("OnUpdate", nil)
			if ns.RingCamera then ns.RingCamera(false) end
			local picked = ring.frame:GetAttribute("picked")
			if picked and display.used[picked] and Look("sound") and PlaySound then
				PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
			end
			ns.Log("ring", "close %s: %s", ring.name, picked and ns.ActionText(display.used[picked]) or "nothing")
			if display.walked then
				ns.Log("ring", "while open: walking stick out up to %.2f, speed up to %.1f (a stick out with speed 0: the character was held)",
					display.pushed, display.walked)
				display.walked, display.pushed = nil, nil
			end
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
	local radius, outer = UI.RingRadius(count), UI.WheelRadius(count)
	ring.frame:SetSize(2 * outer + 8, 2 * outer + 8)
	display.wheel:Set(outer, count, Look("back"))
	-- (The name sits in the hub: as wide as fits across it.)
	-- (An empty ring has no slices round it: its name and Empty may use the wheel's width.
	-- the author saw "Healthstones and Soulstones: empty" cut in a hub-wide middle, 10 Dec.)
	display.name:SetWidth(math.floor(2 * outer * (count > 0 and UI.WHEEL.hubIn or UI.WHEEL.icons) * 0.9))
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
	display.name:SetText(count > 0 and CentreText(display) or (ring.name .. "\nEmpty"))
end

-- Live preview (UI/Live.lua): a ring held open where rings open, at their size, while Interface
-- › Rings look shows. It is the first ring with slices, drawn by the same code on a plain frame
-- (a real ring opens only from its button, in secure code): the stick picks, nothing is cast.
local demo
function UI.RingDemo(on, replay)
	if not on then
		if demo then
			demo.frame:Hide()
		end
		return nil
	end
	-- (The ring with the most slices, the first by name among equals: the same one each time.)
	local from
	for _, ring in pairs(ns.rings) do
		local count = ring.slices and #ring.slices or 0
		local most = from and #from.slices or 0
		if count > most or (count > 0 and count == most and tostring(ring.id) < tostring(from.id)) then
			from = ring
		end
	end
	if not from then
		return nil
	end
	if not demo then
		demo = { frame = CreateFrame("Frame", nil, UIParent) }
		demo.frame:SetFrameStrata("MEDIUM")
		demo.frame:Hide()
	end
	demo.id, demo.name, demo.slices = from.id, from.name, from.slices
	UI.RingLayout(demo)
	demo.display.demo = 2
	local at, scale = ns.db.layout.ring, ns.db.layout.ringScale or 1
	demo.frame:SetScale(scale)
	demo.frame:ClearAllPoints()
	demo.frame:SetPoint("CENTER", UIParent, "CENTER", (at and at.x or 0) / scale, (at and at.y or 0) / scale)
	if replay or not demo.frame:IsShown() then
		demo.frame:Hide()
		demo.frame:Show()
	else
		demo.display.at = false -- (drawn afresh on the next frame)
	end
	return demo.frame
end
function UI.RingDemoFrame()
	return demo and demo.frame:IsShown() and demo.frame or nil
end
