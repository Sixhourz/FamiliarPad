-- The pad's buttons, by spot: where a button sits, not what it is called. A bind is saved by
-- spot, so changing controller keeps every bind where the thumb expects it. Each controller
-- type gives the spots their names (A on Xbox is Cross on PlayStation and B on Switch).
--
-- key: the game's binding key for the spot. LT and RT are the layer triggers, never bound
-- to an action themselves: Padline makes them the game's Shift and Ctrl for pad buttons
-- (GamePadEmulateShift / GamePadEmulateCtrl), so "LT + A" is the key SHIFT-PAD1.

local _, ns = ...

ns.SPOTS = {
	{ spot = "bottom", key = "PAD1" }, { spot = "right", key = "PAD2" },
	{ spot = "left", key = "PAD3" }, { spot = "top", key = "PAD4" },
	{ spot = "up", key = "PADDUP" }, { spot = "down", key = "PADDDOWN" },
	{ spot = "dleft", key = "PADDLEFT" }, { spot = "dright", key = "PADDRIGHT" },
	{ spot = "lb", key = "PADLSHOULDER" }, { spot = "rb", key = "PADRSHOULDER" },
	{ spot = "l3", key = "PADLSTICK" }, { spot = "r3", key = "PADRSTICK" },
	{ spot = "view", key = "PADBACK" }, { spot = "menu", key = "PADFORWARD" },
	{ spot = "p1", key = "PADPADDLE1" }, { spot = "p2", key = "PADPADDLE2" },
	{ spot = "p3", key = "PADPADDLE3" }, { spot = "p4", key = "PADPADDLE4" },
}
ns.SPOT = {}
for index, entry in ipairs(ns.SPOTS) do
	entry.index = index
	ns.SPOT[entry.spot] = entry
end

-- The four layers, in the order the window shows them, with the modifiers that make each.
ns.LAYERS_ORDER = { "", "LT", "RT", "LTRT" }
ns.LAYER_PREFIX = { [""] = "", LT = "SHIFT-", RT = "CTRL-", LTRT = "CTRL-SHIFT-" }
ns.LAYER_NAME = { [""] = "Button", LT = "LT + Button", RT = "RT + Button", LTRT = "LT + RT + Button" }

function ns.KeyFor(layer, spot)
	return ns.LAYER_PREFIX[layer] .. ns.SPOT[spot].key
end

-- Names per controller type, by spot. Paddles: the Deck's L4 R4 L5 R5, the Steam
-- Controller's back buttons, Xbox Elite's P1 to P4.
local NAMES = {
	xbox = { bottom = "A", right = "B", left = "X", top = "Y", lb = "LB", rb = "RB", lt = "LT", rt = "RT",
		l3 = "L3", r3 = "R3", view = "View", menu = "Menu", p1 = "P1", p2 = "P2", p3 = "P3", p4 = "P4" },
	ps = { bottom = "Cross", right = "Circle", left = "Square", top = "Triangle", lb = "L1", rb = "R1", lt = "L2",
		rt = "R2", l3 = "L3", r3 = "R3", view = "Create", menu = "Options", p1 = "P1", p2 = "P2", p3 = "P3", p4 = "P4" },
	switch = { bottom = "B", right = "A", left = "Y", top = "X", lb = "L", rb = "R", lt = "ZL", rt = "ZR",
		l3 = "L3", r3 = "R3", view = "-", menu = "+", p1 = "P1", p2 = "P2", p3 = "P3", p4 = "P4" },
	deck = { bottom = "A", right = "B", left = "X", top = "Y", lb = "L1", rb = "R1", lt = "L2", rt = "R2",
		l3 = "L3", r3 = "R3", view = "View", menu = "Menu", p1 = "L4", p2 = "R4", p3 = "L5", p4 = "R5" },
	steam = { bottom = "A", right = "B", left = "X", top = "Y", lb = "LB", rb = "RB", lt = "LT", rt = "RT",
		l3 = "L3", r3 = "R3", view = "View", menu = "Menu", p1 = "L4", p2 = "R4", p3 = "L5", p4 = "R5" },
}
local DPAD = { up = "Up", down = "Down", dleft = "Left", dright = "Right" }
ns.DEVICE_TYPES = { "xbox", "ps", "deck", "steam", "switch", "other" }
ns.DEVICE_LABEL = { xbox = "Xbox", ps = "PlayStation", deck = "Steam Deck", steam = "Steam Controller",
	switch = "Switch Pro", other = "Other controller" }
ns.defaults.device = "auto"

-- The controller type in use: the one picked, or else a guess from the game's name for the
-- active pad.
function ns.DeviceType()
	local picked = ns.db and ns.db.device
	if picked and picked ~= "auto" then
		return picked
	end
	local name = (ns.DeviceName() or ""):lower()
	if name:find("dualsense") or name:find("dualshock") or name:find("playstation") or name:find("wireless controller") and name:find("sony") then
		return "ps"
	elseif name:find("steam deck") or name:find("neptune") or name:find("legion go") then
		return "deck"
	elseif name:find("steam controller") then
		return "steam"
	elseif name:find("switch") or name:find("pro controller") or name:find("nintendo") then
		return "switch"
	end
	return "xbox"
end

-- The game's name for the active pad, if it gives one.
function ns.DeviceName()
	if not (C_GamePad and C_GamePad.GetActiveDeviceID and C_GamePad.GetDeviceRawState) then
		return nil
	end
	local id = C_GamePad.GetActiveDeviceID()
	local state = id and C_GamePad.GetDeviceRawState(id)
	return state and state.name or nil
end

-- A spot's name on the controller in use: "A", "Cross", "Up", "LT".
function ns.SpotName(spot, deviceType)
	if DPAD[spot] then
		return DPAD[spot]
	end
	local names = NAMES[deviceType or ns.DeviceType()] or NAMES.xbox
	return names[spot] or spot
end

-- "LT + A", "A", "LT + RT + Cross".
function ns.BindName(layer, spot, deviceType)
	local name = ns.SpotName(spot, deviceType)
	if layer == "" then
		return name
	end
	local lt, rt = ns.SpotName("lt", deviceType), ns.SpotName("rt", deviceType)
	local prefix = layer == "LT" and lt or layer == "RT" and rt or (lt .. " + " .. rt)
	return prefix .. " + " .. name
end

-- A layer's title in the pad's own names: "Button", "L2 + Button", "ZL + ZR + Button".
function ns.LayerTitle(layer, deviceType)
	local lt, rt = ns.SpotName("lt", deviceType), ns.SpotName("rt", deviceType)
	if layer == "LT" then
		return lt .. " + Button"
	elseif layer == "RT" then
		return rt .. " + Button"
	elseif layer == "LTRT" then
		return lt .. " + " .. rt .. " + Button"
	end
	return "Button"
end
