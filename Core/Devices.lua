-- The pad's buttons, by spot: where a button sits, not what it is called. A bind is saved by
-- spot, so changing controller keeps every bind where the thumb expects it. Each controller
-- type gives the spots their names (A on Xbox is Cross on PlayStation and B on Switch).
--
-- key: the game's binding key for the spot. LT and RT are the layer triggers, never bound
-- to an action themselves: they stay WoW Forever's own crossbar modifiers, and FamiliarPad's
-- press snippet reads which are held (Core/Press.lua).

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. A controller changed while it was off is seen at Enable.)
local part = ns.Part("Devices")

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
-- The bare D-pad's four spots and the way each one points (Healer {dpad}'s pick and Walk Group
-- Frames both move by it).
ns.DPAD_DIRS = { up = "up", down = "down", dleft = "left", dright = "right" }
ns.SPOT = {}
for index, entry in ipairs(ns.SPOTS) do
	entry.index = index
	ns.SPOT[entry.spot] = entry
end

-- The four layers of the game's own bars, in the order the window shows them.
ns.LAYERS_ORDER = { "", "LT", "RT", "LTRT" }
-- Every layer a button can be bound on: those four, and the two shoulder layers. While LB or RB
-- is held the game shows its own bar (its targeting buttons, blizzard_gamepadactionbars/
-- targetactionbars); a button FamiliarPad is given an action for there does that instead, and every
-- other button of that bar stays the game's (tests/test_shoulderlayers.lua has the promises).
-- LB + RB together is a layer of its own (the author, 8 Dec: "combo of L1 + R1 is not recognized"):
-- the game shows its Shortcuts bar then, and the same rule holds there.
-- Double Tap (Core/DoubleTap.lua): a trigger tapped, then held, is a set of its own: LTLT, RTRT.
ns.BIND_LAYERS = { "", "LT", "RT", "LTRT", "LB", "RB", "LBRB", "LTLT", "RTRT" }
ns.SHOULDER_SPOT = { LB = "lb", RB = "rb", LBRB = "lb" }
-- (Their names in the log; a screen shows ns.LayerTitle, with the buttons' pictures.)
ns.LAYER_NAME = { [""] = "Button", LT = "LT + Button", RT = "RT + Button", LTRT = "LT + RT + Button",
	LB = "LB + Button", RB = "RB + Button", LBRB = "LB + RB + Button", LTLT = "LT LT + Button", RTRT = "RT RT + Button" }
-- The buttons held for each layer, in order.
ns.LAYER_SPOTS = { [""] = {}, LT = { "lt" }, RT = { "rt" }, LTRT = { "lt", "rt" }, LB = { "lb" }, RB = { "rb" },
	LBRB = { "lb", "rb" }, LTLT = { "lt", "lt" }, RTRT = { "rt", "rt" } }

-- A layer's held buttons as text: each as fmt makes it, joined by " + ", but a trigger tapped then
-- held (Double Tap) is the trigger twice with a space between: "{lt} {lt}".
local function Held(layer, fmt)
	local text, last = "", nil
	for _, modifier in ipairs(ns.LAYER_SPOTS[layer] or {}) do
		text = text .. (last == nil and "" or (modifier == last and " " or " + ")) .. fmt(modifier)
		last = modifier
	end
	return text
end
ns.LayerHeldText = Held

-- Whether a button can be bound on a layer: every button but the ones held for it, and neither
-- shoulder on a shoulder layer (the two are never held together for a third button).
function ns.CanBind(layer, spot)
	if not ns.SPOT[spot] or not ns.LAYER_NAME[layer] then
		return false
	end
	return not (ns.SHOULDER_SPOT[layer] and (spot == "lb" or spot == "rb"))
end

-- Whether the controller in use has the button at all: the back paddles are only on some.
local PADDLES = { p1 = true, p2 = true, p3 = true, p4 = true }
-- (The Legion Go S has two, Y1 and Y2 on its back: Lenovo's own names for them.)
local HAS_PADDLES = { deck = PADDLES, steam = PADDLES, legion = { p1 = true, p2 = true } }
function ns.HasSpot(spot)
	local has = HAS_PADDLES[ns.DeviceType()]
	return not PADDLES[spot] or (has and has[spot]) == true
		or (ns.db and ns.db.paddlesSeen and ns.db.paddlesSeen[spot]) == true
end
-- A back button the game has seen pressed (Elite, DualSense Edge, 8BitDo...): shown from then on,
-- kept for the account (spec C, the author 11 Dec 5:11 PM). buttons: the pad's state, as UI.CheckHold
-- reads it ten times a second.
function ns.NotePaddles(buttons)
	if not (buttons and ns.db and C_GamePad and C_GamePad.ButtonBindingToIndex) then
		return
	end
	for index = 1, 4 do
		local at = C_GamePad.ButtonBindingToIndex("PADPADDLE" .. index)
		local spot = "p" .. index
		if at and buttons[at + 1] and not (ns.db.paddlesSeen and ns.db.paddlesSeen[spot]) then
			ns.db.paddlesSeen = ns.db.paddlesSeen or {}
			ns.db.paddlesSeen[spot] = true
			ns.Log("input", "a back button seen: %s", spot)
		end
	end
end

-- Names per controller type, by spot. Paddles: the Deck's L4 R4 L5 R5, the Steam
-- Controller's back buttons, Xbox Elite's P1 to P4.
local NAMES = {
	xbox = { bottom = "A", right = "B", left = "X", top = "Y", lb = "LB", rb = "RB", lt = "LT", rt = "RT",
		l3 = "L3", r3 = "R3", view = "View", menu = "Menu", p1 = "P1", p2 = "P2", p3 = "P3", p4 = "P4" },
	ps = { bottom = "Cross", right = "Circle", left = "Square", top = "Triangle", lb = "L1", rb = "R1", lt = "L2",
		rt = "R2", l3 = "L3", r3 = "R3", view = "Touchpad", menu = "Options", p1 = "P1", p2 = "P2", p3 = "P3", p4 = "P4" },
	switch = { bottom = "B", right = "A", left = "Y", top = "X", lb = "L", rb = "R", lt = "ZL", rt = "ZR",
		l3 = "L3", r3 = "R3", view = "-", menu = "+", p1 = "P1", p2 = "P2", p3 = "P3", p4 = "P4" },
	deck = { bottom = "A", right = "B", left = "X", top = "Y", lb = "L1", rb = "R1", lt = "L2", rt = "R2",
		l3 = "L3", r3 = "R3", view = "View", menu = "Menu", p1 = "L4", p2 = "R4", p3 = "L5", p4 = "R5" },
	steam = { bottom = "A", right = "B", left = "X", top = "Y", lb = "LB", rb = "RB", lt = "LT", rt = "RT",
		l3 = "L3", r3 = "R3", view = "View", menu = "Menu", p1 = "L4", p2 = "R4", p3 = "L5", p4 = "R5" },
	legion = { bottom = "A", right = "B", left = "X", top = "Y", lb = "LB", rb = "RB", lt = "LT", rt = "RT",
		l3 = "L3", r3 = "R3", view = "View", menu = "Menu", p1 = "Y1", p2 = "Y2", p3 = "P3", p4 = "P4" },
}
local DPAD = { up = "Up", down = "Down", dleft = "Left", dright = "Right" }
ns.DEVICE_TYPES = { "xbox", "ps", "deck", "steam", "legion", "switch", "other" }
ns.DEVICE_LABEL = { xbox = "Xbox", ps = "PlayStation", deck = "Steam Deck", steam = "Steam Controller",
	legion = "Legion Go S", switch = "Switch Pro", other = "Other controller" }

-- Valve's USB vendor number with the Deck's own product (Controller Forever 3.9.72 reads the same,
-- ControllerForever_Shoulders.lua backButtonGuide: 10462, 4613). Valve's number alone says
-- nothing: Steam Input hands the game every pad it passes on under it (a DualSense through Steam
-- too), so, as Controller Forever and ConsolePort do, the game's label style decides then.
local VALVE, STEAM_DECK = 10462, 4613
ns.defaults.device = "auto"

-- The pad's raw state: { name, vendorID, productID } (the game's GamePadRawState), or nil.
local function PadState()
	local pad = C_GamePad
	if not (pad and pad.GetDeviceRawState) then
		return nil
	end
	local function State(id)
		if id == nil then
			return nil
		end
		local ok, state = pcall(pad.GetDeviceRawState, id)
		local name = ok and type(state) == "table" and state.name
		return type(name) == "string" and name ~= "" and state or nil
	end
	local state = State(pad.GetActiveDeviceID and pad.GetActiveDeviceID())
	if not state and pad.GetAllDeviceIDs then
		for _, id in ipairs(pad.GetAllDeviceIDs() or {}) do
			state = state or State(id)
		end
	end
	return state
end
-- The controller type in use: the one picked, or else a guess from the game's name for the
-- active pad.
function ns.DeviceType()
	local picked = ns.db and ns.db.device
	if picked and picked ~= "auto" then
		return picked
	end
	local state = PadState()
	local found = state and ns.DeviceFromName(state.name, tonumber(state.vendorID), tonumber(state.productID))
	if found then
		return found
	end
	-- The game's own pick for its button pictures (InputDeviceIconSetManager reads the same):
	-- Shapes = PlayStation, Reverse = Nintendo, Letters = Xbox style. A PS5 pad's name can be
	-- just "Wireless Controller", which the names above miss (seen 8 Dec: found as Xbox).
	local style = ns.DeviceLabelStyle()
	if style == "Shapes" then
		return "ps"
	elseif style == "Reverse" then
		return "switch"
	end
	return "xbox"
end

-- The controller type a pad's name and numbers say, or nil when they say nothing. The name is read
-- as its letters and digits only, any case: under SteamOS the game named the author's Legion Go S
-- with a run of letters and digits and then Steam Controller (his first run there, 14 Dec), and
-- found it as Xbox. A name can run words together or put a mark between them.
function ns.DeviceFromName(name, vendor, product)
	local key = (type(name) == "string" and name or ""):lower():gsub("[^%a%d]", "")
	local function Has(...)
		for index = 1, select("#", ...) do
			if key:find((select(index, ...)), 1, true) then
				return true
			end
		end
		return false
	end
	if Has("dualsense", "dualshock", "playstation", "ps4controller", "ps5controller")
		or (Has("wirelesscontroller") and Has("sony")) then
		return "ps"
	elseif Has("legiongo") then
		return "legion"
	elseif Has("steamdeck", "neptune") or (vendor == VALVE and product == STEAM_DECK) then
		return "deck"
	elseif Has("steamcontroller") then
		return "steam"
	elseif Has("switch", "procontroller", "nintendo") then
		return "switch"
	end
	return nil
end

-- The active pad's label style from the game ("Letters", "Shapes", "Reverse" or "Generic").
function ns.DeviceLabelStyle()
	if not (C_GamePad and C_GamePad.GetActiveDeviceID and C_GamePad.GetDeviceMappedState) then
		return nil
	end
	local state = C_GamePad.GetDeviceMappedState(C_GamePad.GetActiveDeviceID())
	return state and state.labelStyle or nil
end

-- The game's name for the pad in use, if it gives one. The active device can be the game's
-- "combined" one (every pad read as one, its default), which has no name of its own (the author,
-- 8 Dec: "None yet" with a DualSense the game itself named). So: the active device's name, else
-- the first connected pad's (C_GamePad.GetAllDeviceIDs, as ConsolePort lists them).
-- A name as a player reads it: a leading run of the pad's id number (eight or more letters and
-- digits of 0-9 a-f, as in "03000000de28...Steam Controller") taken off, and the spaces round it.
function ns.CleanDeviceName(name)
	if type(name) ~= "string" then
		return nil
	end
	local rest = name:match("^[{%[(]?[%x%-]+[}%])]?[%s_:%-]*(.*)$")
	local run = name:match("^[{%[(]?([%x%-]+)")
	if rest and run and #run:gsub("%-", "") >= 8 and rest:find("%a") then
		name = rest
	end
	name = name:gsub("^%s+", ""):gsub("%s+$", "")
	return name ~= "" and name or nil
end
function ns.DeviceName()
	local state = PadState()
	return state and ns.CleanDeviceName(state.name) or nil
end
-- The pad's vendor and product numbers, as the game reads them (nil, nil when it gives none).
function ns.DeviceIDs()
	local state = PadState()
	if not state then
		return nil, nil
	end
	return tonumber(state.vendorID), tonumber(state.productID)
end

-- Controller pictures (Media/Controllers, from ConsolePort; see its README) and where each
-- button sits on them, in pixels of the 1024 x 1024 picture. Paddles sit on the grips.
local MEDIA = "Interface\\AddOns\\FamiliarPad\\Media\\Controllers\\"
ns.PICTURES = {
	Xbox = { file = MEDIA .. "Xbox", spots = {
		lt = { 230, 225 }, rt = { 794, 225 }, lb = { 300, 252 }, rb = { 724, 252 }, view = { 440, 410 }, menu = { 585, 410 },
		l3 = { 258, 410 }, r3 = { 645, 562 }, up = { 380, 525 }, down = { 380, 615 }, dleft = { 335, 570 }, dright = { 425, 570 },
		top = { 772, 345 }, left = { 705, 412 }, right = { 840, 418 }, bottom = { 772, 480 } } },
	DS4 = { file = MEDIA .. "DS4", spots = {
		lt = { 210, 212 }, rt = { 814, 212 }, lb = { 200, 238 }, rb = { 824, 238 }, view = { 310, 280 }, menu = { 720, 280 },
		l3 = { 350, 544 }, r3 = { 670, 544 }, up = { 190, 358 }, down = { 190, 468 }, dleft = { 136, 412 }, dright = { 244, 412 },
		top = { 830, 336 }, left = { 756, 414 }, right = { 900, 414 }, bottom = { 828, 486 } } },
	DS5 = { file = MEDIA .. "DS5", spots = {
		lt = { 220, 228 }, rt = { 804, 228 }, lb = { 212, 254 }, rb = { 812, 254 }, view = { 286, 300 }, menu = { 722, 300 },
		l3 = { 346, 530 }, r3 = { 652, 530 }, up = { 216, 368 }, down = { 216, 452 }, dleft = { 174, 410 }, dright = { 258, 410 },
		top = { 800, 336 }, left = { 736, 410 }, right = { 868, 410 }, bottom = { 800, 480 } } },
	Switch = { file = MEDIA .. "Switch", spots = {
		lt = { 170, 245 }, rt = { 834, 245 }, lb = { 162, 272 }, rb = { 842, 272 }, view = { 392, 354 }, menu = { 628, 354 },
		l3 = { 232, 430 }, r3 = { 622, 550 }, up = { 368, 500 }, down = { 368, 590 }, dleft = { 324, 544 }, dright = { 412, 544 },
		top = { 760, 366 }, left = { 682, 426 }, right = { 832, 426 }, bottom = { 760, 486 } } },
	Deck = { file = MEDIA .. "Deck", spots = {
		lt = { 300, 222 }, rt = { 724, 222 }, lb = { 190, 236 }, rb = { 834, 236 }, view = { 290, 262 }, menu = { 733, 262 },
		l3 = { 362, 362 }, r3 = { 660, 362 }, up = { 188, 290 }, down = { 188, 382 }, dleft = { 142, 335 }, dright = { 234, 335 },
		top = { 835, 285 }, left = { 782, 338 }, right = { 888, 338 }, bottom = { 835, 392 },
		p1 = { 130, 700 }, p2 = { 894, 700 }, p3 = { 130, 780 }, p4 = { 894, 780 } } },
	-- FamiliarPad's own drawing (tools/draw_controllers.py prints these places).
	SteamController = { file = MEDIA .. "SteamController", spots = {
		lt = { 200, 242 }, rt = { 824, 242 }, lb = { 290, 266 }, rb = { 734, 266 }, view = { 380, 318 }, menu = { 644, 318 },
		l3 = { 410, 400 }, r3 = { 614, 400 }, up = { 230, 314 }, down = { 230, 406 }, dleft = { 184, 360 }, dright = { 276, 360 },
		top = { 794, 314 }, left = { 748, 360 }, right = { 840, 360 }, bottom = { 794, 406 },
		p1 = { 180, 690 }, p2 = { 844, 690 }, p3 = { 180, 750 }, p4 = { 844, 750 } } },
	-- Made from Lenovo's Legion Go 2 photo (tools/legion_picture.py prints these places).
	LegionGoS = { file = MEDIA .. "LegionGoS", spots = {
		lt = { 170, 160 }, rt = { 854, 160 }, lb = { 260, 115 }, rb = { 764, 115 }, view = { 275, 705 }, menu = { 275, 625 },
		l3 = { 213, 282 }, r3 = { 752, 462 }, up = { 272, 412 }, down = { 272, 512 }, dleft = { 222, 462 }, dright = { 322, 462 },
		top = { 815, 228 }, left = { 760, 282 }, right = { 870, 282 }, bottom = { 815, 335 },
		p1 = { 100, 560 }, p2 = { 924, 640 }, p3 = { 110, 680 }, p4 = { 914, 740 } } },
}

-- The picture for the controller in use, or nil for Other (a plain drawn body). PlayStation
-- shows the DualShock 4 when the game names one, else the DualSense.
function ns.DevicePicture(deviceType)
	deviceType = deviceType or ns.DeviceType()
	if deviceType == "ps" then
		local name = (ns.DeviceName() or ""):lower()
		return (name:find("dualshock") or name:find("ps4")) and ns.PICTURES.DS4 or ns.PICTURES.DS5
	end
	local key = ({ xbox = "Xbox", switch = "Switch", deck = "Deck", steam = "SteamController",
		legion = "LegionGoS" })[deviceType]
	return key and ns.PICTURES[key] or nil
end

-- A spot's name on the controller in use: "A", "Cross", "Up", "LT".
function ns.SpotName(spot, deviceType)
	if DPAD[spot] then
		return DPAD[spot]
	end
	local names = NAMES[deviceType or ns.DeviceType()] or NAMES.xbox
	return names[spot] or spot
end

-- The game's own button pictures, as its prompts draw them (InputIconTexture,
-- blizzard_sharedxml/shared/inputicons/inputicontexture.lua): one set per label style, and in
-- each a picture per state. A prompt is "normal" when it can be pressed, "down" while it is
-- pressed, "focus" while it is the one held (a trigger holding its bar), "disabled" when it
-- can't be used now.
local GLYPH_SETS = {
	xbox = { prefix = "gamepad-xbox1-", bottom = "buttona", right = "buttonb", left = "buttonx", top = "buttony",
		lb = "trigger-lb", rb = "trigger-rb", lt = "trigger-lt", rt = "trigger-rt", dpad = "dpadall",
		up = "dpadup", down = "dpaddown", dleft = "dpadleft", dright = "dpadright", dpadlr = "dpadleftright",
		dpadud = "dpadupdown", l3 = "stick-l3", r3 = "stick-r3", view = "view", menu = "menu", rstick = "stick-r",
		lstick = "stick-l",
		states = { normal = "normal", down = "down", focus = "focus", disabled = "disabled" } },
	ps = { prefix = "gamepad-ps-", bottom = "buttoncrox", right = "buttoncircle", left = "buttonsquare",
		top = "buttontriangle", lb = "triggerl1", rb = "triggerr1", lt = "triggerl2", rt = "triggerr2", dpad = "dpadall",
		up = "dpadup", down = "dpaddown", dleft = "dpadleft", dright = "dpadright", dpadlr = "dpadleftright",
		dpadud = "dpadupdown", l3 = "stickl3", r3 = "stickr3", view = "touchpad", menu = "menu", rstick = "stickr",
		lstick = "stickl",
		states = { normal = "normal", down = "down", focus = "focus", disabled = "disabled" } },
	switch = { prefix = "gamepad-switch-128x-", bottom = "face-b", right = "face-a", left = "face-y", top = "face-x",
		lb = "shoulder-l", rb = "shoulder-r", lt = "zl", rt = "zr", dpad = "dpad-all", up = "dpad-up", down = "dpad-down",
		dleft = "dpad-left", dright = "dpad-right", dpadlr = "dpad-leftright", dpadud = "dpad-updown", l3 = "stick-l3",
		r3 = "stick-r3", view = "minus", menu = "plus", rstick = "stick-r", lstick = "stick-l",
		states = { normal = "normal", down = "pressed", focus = "selected", disabled = "disabled" },
		-- (The game names this one differently: UiTextureAtlasElement 37021 at 1.60.1.71346.)
		named = { ["dpad-left-normal"] = "dpad-left-default" } },
}
ns.GLYPH_STATES = { "normal", "down", "focus", "disabled" }
-- (The game's "+" between two prompts.)
ns.GLYPH_PLUS = "gamepad-symbols-plus"
-- The atlas for a spot's picture on this pad, in a state ("normal" if none is given), or nil
-- (paddles have no picture in the game: they are drawn as a key with their name on it).
function ns.SpotAtlas(spot, deviceType, state)
	deviceType = deviceType or ns.DeviceType()
	local set = GLYPH_SETS[deviceType] or GLYPH_SETS.xbox
	local stem = set[spot]
	if not stem or spot == "prefix" or spot == "states" or spot == "named" then
		return nil
	end
	local name = stem .. "-" .. (set.states[state or "normal"] or set.states.normal)
	return set.prefix .. (set.named and set.named[name] or name)
end
-- How much bigger than its box a prompt is drawn: the game's newer pictures sit on a 76 x 75
-- sheet with room round them for the shadow, and the game draws those 5 out on every side of a
-- 24 box (InputIconTextureMixin:ApplyTextureLayout) so the button itself fills the box.
local padded = {}
function ns.GlyphPad(atlas, size)
	local pads = padded[atlas]
	if pads == nil then
		local info = atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
		pads = info ~= nil and info.width == 76 and info.height == 75
		padded[atlas] = pads
	end
	return pads and size * 5 / 24 or 0
end
-- The picture as text markup, for a sentence: as tall as size once its empty edge is taken off
-- (so it reads the size of the letters round it); nil where there's no picture.
function ns.SpotGlyph(spot, deviceType, size)
	local atlas = ns.SpotAtlas(spot, deviceType)
	if not atlas then
		return nil
	end
	size = size or 18
	-- (The sticks' presses fill their square more than the other buttons do: drawn the same size
	-- they stood taller than their row, the author's Targeting Buttons screenshot, 11 Dec.)
	if spot == "l3" or spot == "r3" then
		size = math.floor(size * 0.8 + 0.5)
	end
	local drawn = math.floor(size + 2 * ns.GlyphPad(atlas, size) + 0.5)
	return ("|A:%s:%d:%d|a"):format(atlas, drawn, drawn)
end
-- Every glyph atlas, for the check and the tests' list of known pictures.
function ns.GlyphAtlases()
	local out = { ns.GLYPH_PLUS }
	for _, set in pairs(GLYPH_SETS) do
		for key, stem in pairs(set) do
			if key ~= "prefix" and key ~= "states" and key ~= "named" then
				for _, state in ipairs(ns.GLYPH_STATES) do
					local name = stem .. "-" .. set.states[state]
					table.insert(out, set.prefix .. (set.named and set.named[name] or name))
				end
			end
		end
	end
	table.sort(out)
	return out
end

-- Button pictures in a sentence. The author's rule: a button is never spelled out; wherever FamiliarPad
-- names one, it shows that button's picture for the controller in use. So a text names a
-- button as a token, "{bottom}" or "{lt}" (a spot of ns.SPOTS, or one of the extras below), and
-- ns.Keys swaps each token for the picture. Every text made with UI.Text does this by itself
-- (UI/Theme.lua) and draws again when the controller changes; ns.Print does it for chat.
--   "Hold {lt} or {rt} first. {menu}: Cancel."
-- Paddles have no picture in the game: they show as their name on this pad, in gold.
local KEY_TOKENS = { lt = true, rt = true, dpad = true, dpadlr = true, dpadud = true, lstick = true, rstick = true }
for _, entry in ipairs(ns.SPOTS) do
	KEY_TOKENS[entry.spot] = true
end
function ns.KeyMarkup(spot, size, deviceType)
	return ns.SpotGlyph(spot, deviceType, size) or ("|cfff0b44c%s|r"):format(ns.SpotName(spot, deviceType))
end
function ns.HasKeys(text)
	return text:find("{%l[%l%d]*}") ~= nil
end
function ns.Keys(text, size, deviceType)
	return (text:gsub("{(%l[%l%d]*)}", function(token)
		return KEY_TOKENS[token] and ns.KeyMarkup(token, size, deviceType) or nil
	end))
end

-- The same text with each button's name on this pad instead ("Cross", "L2"), for text that is
-- copied out of the game (the check's report), where a picture can't go.
local TOKEN_NAMES = { dpad = "D-pad", dpadlr = "D-pad Left / Right", dpadud = "D-pad Up / Down",
	lstick = "Left Stick", rstick = "Right Stick" }
function ns.KeyNames(text, deviceType)
	return (text:gsub("{(%l[%l%d]*)}", function(token)
		return KEY_TOKENS[token] and (TOKEN_NAMES[token] or ns.SpotName(token, deviceType)) or nil
	end))
end

-- A bind as tokens, for any text shown: "{lt} + {bottom}", "{bottom}", "{lt} + {rt} + {top}".
local function Token(spot)
	return "{" .. spot .. "}"
end
function ns.BindKeys(layer, spot)
	local held = Held(layer, Token)
	return (held ~= "" and (held .. " + ") or "") .. Token(spot)
end

-- A bind in words, for the log only (a log is copied as plain text): "LT + A", "L2 + R2 + Cross".
function ns.BindName(layer, spot, deviceType)
	local name = ns.SpotName(spot, deviceType)
	if layer == "" then
		return name
	end
	local prefix = Held(layer, function(modifier) return ns.SpotName(modifier, deviceType) end)
	return prefix .. " + " .. name
end

-- A layer's title, as tokens: "Button", "{lt} + Button", "{lt} + {rt} + Button".
-- With a button: its picture in place of the word ("{lt} + {right}"; the author, 9 Dec: the word
-- alone "is confusing"), unless the button is one held for the layer.
function ns.LayerTitle(layer, spot)
	for _, modifier in ipairs(ns.LAYER_SPOTS[layer] or {}) do
		if modifier == spot then
			spot = nil
		end
	end
	if spot == "lt" or spot == "rt" then
		spot = nil
	end
	local held = Held(layer, Token)
	return (held ~= "" and (held .. " + ") or "") .. (spot and Token(spot) or "Button")
end
-- The buttons held for a layer and nothing after them ("{lt} + {rt}"; "Alone" for none): where
-- no one button is meant, such as the setup guide's four sets.
function ns.LayerHeld(layer)
	local held = Held(layer, Token)
	return held ~= "" and held or "Alone"
end

-- The controller in use can change by itself (another pad picked up, the game's mapping
-- loaded late): tell every screen, so each button picture follows.
do
	local last
	local function Look()
		local now = ns.DeviceType()
		if last ~= nil and now ~= last then
			ns.Log("input", "controller type now %s", now)
			last = now
			ns.Send("DEVICE_CHANGED")
		end
		last = now
	end
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "GAME_PAD_ACTIVE_CHANGED", "GAME_PAD_CONFIGS_CHANGED",
		"GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED" }) do
		part.On(event, Look)
	end
	part.Enable = Look
end
