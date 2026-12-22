-- The author's rule from the first look in the game: a button is never spelled out. A text names a
-- button as a token ("{lt}"), and every text FamiliarPad draws shows the button's picture for the
-- controller in use instead (ns.Keys, UI.Text).

function BeforeLoad()
	MOCK.geometry = true
end

function Run(ns)
	local UI = ns.UI
	ns.db.device = "xbox"
	ns.db.welcomed = true -- (the first open is the setup guide: tests/test_setup.lua)

	-- A token becomes the game's own prompt picture, as inline markup.
	local text = ns.Keys("Hold {lt}, then press {bottom}.", 18)
	contains(text, "|A:gamepad-xbox1-trigger-lt-normal:26:26|a", "{lt} is the trigger's picture")
	contains(text, "|A:gamepad-xbox1-buttona-normal:26:26|a", "{bottom} is the A button's picture")
	check(not text:find("{", 1, true), "no token left")
	contains(ns.Keys("{bottom}", 18, "ps"), "gamepad-ps-buttoncrox-normal", "on a PlayStation pad it is Cross")
	contains(ns.Keys("{bottom}", 18, "switch"), "gamepad-switch-128x-face-b-normal", "on a Switch pad the bottom button is B")
	-- Words in braces that aren't buttons stay as they are (chat's raid marks: {star}).
	equal(ns.Keys("{star} here, {skull} there, {Menu}", 18), "{star} here, {skull} there, {Menu}", "other braces are left alone")
	check(not ns.HasKeys("no buttons here"), "a text with no token is known as one")
	-- A paddle has no picture in the game: its name on this pad, in gold.
	equal(ns.Keys("{p1}", 18, "deck"), "|cfff0b44cL4|r", "a paddle shows its name")

	-- A bind and a layer, as tokens.
	equal(ns.BindKeys("", "bottom"), "{bottom}", "a bare button")
	equal(ns.BindKeys("LTRT", "top"), "{lt} + {rt} + {top}", "both triggers, then the button")
	equal(ns.LayerTitle("LT"), "{lt} + Button", "a layer's title")
	-- For text copied out of the game: names, by the pad in use.
	equal(ns.KeyNames("{lt} + {bottom}, {dpad}", "ps"), "L2 + Cross, D-pad", "names for a copy box")

	-- Every picture a token can become is one the game has, on every kind of pad.
	local known = {}
	for _, atlas in ipairs(ns.GAME_ATLASES) do
		known[atlas] = true
	end
	local tokens = { "lt", "rt", "dpad", "dpadlr", "dpadud", "lstick", "rstick" }
	for _, entry in ipairs(ns.SPOTS) do
		table.insert(tokens, entry.spot)
	end
	for _, deviceType in ipairs(ns.DEVICE_TYPES) do
		for _, token in ipairs(tokens) do
			local drawn = ns.Keys("{" .. token .. "}", 18, deviceType)
			local atlas = drawn:match("|A:([^:]+):")
			check(atlas and known[atlas] or (not atlas and token:match("^p%d$")),
				("{%s} on %s: %s"):format(token, deviceType, drawn))
		end
	end

	-- A text made with UI.Text draws its tokens by itself, sized by its letters.
	local parent = CreateFrame("Frame", nil, UIParent)
	local small = UI.Text(parent, "GameFontHighlightSmall")
	small:SetText("{menu}: Cancel")
	equal(small:GetText(), "|A:gamepad-xbox1-menu-normal:21:21|a: Cancel", "10 high letters: a 15 button, 21 with the room round it")
	local big = UI.Text(parent, "GameFontNormalLarge")
	big:SetText("{menu}")
	equal(big:GetText(), "|A:gamepad-xbox1-menu-normal:31:31|a", "16 high letters: no bigger than 22 (31 with its room)")
	big.keySize = 30
	big:SetText("{menu}")
	equal(big:GetText(), "|A:gamepad-xbox1-menu-normal:43:43|a", "or the size it is told")
	-- The controller changes: the same texts show the new pad's pictures.
	ns.db.device = "ps"
	ns.Send("DEVICE_CHANGED")
	equal(small:GetText(), "|A:gamepad-ps-menu-normal:21:21|a: Cancel", "the pad changed: the picture follows")
	small:SetText("Plain now")
	ns.db.device = "xbox"
	ns.Send("DEVICE_CHANGED")
	equal(small:GetText(), "Plain now", "a text set again without tokens is left alone")
	-- A text the game keeps secret (a count on the bar) goes through untouched, never read.
	local ok = pcall(small.SetText, small, MOCK.SECRET)
	check(ok, "a secret text is passed on, not looked into")
	equal(small:GetText(), MOCK.SECRET, "as it was given")
	small:SetText(nil)
	equal(small:GetText(), nil, "and nil clears it")
	small:SetText(12)
	equal(small:GetText(), 12, "a number is passed on")

	-- The window's hints and section ends are pictures.
	UI.Toggle()
	contains(UI.window.hintTexts[1]:GetText(), "|A:gamepad-xbox1-", "the hint bar shows pictures")
	contains(UI.window.prevGlyph:GetText(), "gamepad-xbox1-trigger-lb-normal:31:31", "the rail's left end is LB's picture")
	contains(UI.window.nextGlyph:GetText(), "gamepad-xbox1-trigger-rb-normal:31:31", "its right end RB's")

	-- Chat lines too.
	MOCK.ClearPrinted()
	ns.Print("%s: %s", ns.BindKeys("LT", "bottom"), "Hearthstone")
	contains(MOCK.Printed(), "trigger-lt-normal", "a chat line shows the pictures")
	check(not MOCK.Printed():find("{lt}", 1, true), "not the tokens")

	-- The layout check knows a token that was not drawn.
	local raw = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	parent:SetSize(200, 40)
	parent:SetPoint("CENTER")
	raw:SetPoint("CENTER")
	raw:SetText("Press {bottom}")
	local found = false
	for _, problem in ipairs(UI.CheckLayout(parent)) do
		found = found or problem.flag == "RAWKEY"
	end
	check(found, "a token left as text is reported by the layout check")
	-- The pad's name (the author, 8 Dec: "None yet" while the game itself named the DualSense). The
	-- active device can be the game's combined one, which has no name: a connected pad's then.
	local pad = C_GamePad
	local saved = { pad.GetActiveDeviceID, pad.GetDeviceRawState, pad.GetAllDeviceIDs }
	pad.GetActiveDeviceID = function() return 1000 end
	pad.GetAllDeviceIDs = function() return { 0, 1 } end
	pad.GetDeviceRawState = function(id)
		return id == 1 and { name = "DualSense Wireless Controller" } or nil
	end
	equal(ns.DeviceName(), "DualSense Wireless Controller", "the combined device has no name: the connected pad's")
	ns.db.device = "auto"
	equal(ns.DeviceType(), "ps", "and Automatic knows it as a PlayStation pad")
	pad.GetDeviceRawState = function(id)
		return id == 1000 and { name = "Xbox Wireless Controller" } or { name = "Other" }
	end
	equal(ns.DeviceName(), "Xbox Wireless Controller", "the active device's own name comes first")
	-- Steam Input (the author's first run on a Legion Go S under SteamOS, 14 Dec): the game's name for
	-- the pad was a run of letters and digits, then Steam Controller, and it was found as Xbox.
	local function As(name, vendor, product)
		pad.GetDeviceRawState = function(id)
			return id == 1000 and { name = name, vendorID = vendor, productID = product } or nil
		end
		return ns.DeviceType(), ns.DeviceName()
	end
	local found, shown = As("03000000de2800000512000011010000Steam Controller")
	equal(found, "steam", "a run of the pad's id then Steam Controller: the Steam Controller")
	equal(shown, "Steam Controller", "and its name shows without the id")
	equal(ns.DevicePicture(), ns.PICTURES.SteamController, "with the Steam Controller's picture")
	equal((As("SteamController")), "steam", "the words run together: the same")
	equal((As("steam_controller")), "steam", "or with a mark between them")
	equal((As("Steam Virtual Gamepad")), "xbox", "Steam's virtual pad: the game's label style decides, as Controller Forever and ConsolePort")
	equal((As("Microsoft X-Box 360 pad 0", 10462, 4607)), "xbox", "Valve's vendor number alone: the label style decides too")
	equal((As("Microsoft X-Box 360 pad 0", 10462, 4613)), "deck", "and the Deck's own product number: the Deck")
	equal((As("Steam Deck")), "deck", "Steam Deck by name")
	found = As("Legion Go S Controller")
	equal(found, "legion", "a Legion Go by name: Legion Go S")
	equal(ns.DevicePicture(), ns.PICTURES.LegionGoS, "with its own picture")
	check(ns.HasSpot("p1") and ns.HasSpot("p2") and not ns.HasSpot("p3"), "and its two back buttons")
	equal(ns.SpotName("p1"), "Y1", "named as on the Legion Go S")
	equal((As("Legion Go 2 Controller")), "legion2", "a Legion Go 2 by name: its own type")
	equal(ns.DevicePicture(), ns.PICTURES.LegionGo2, "with its own picture")
	local seen = ns.db.paddlesSeen
	ns.db.paddlesSeen = nil
	check(not ns.HasSpot("p1") and not ns.HasSpot("p4"), "its back buttons wait until one is pressed")
	ns.db.paddlesSeen = { p4 = true }
	check(ns.HasSpot("p4") and not ns.HasSpot("p1"), "and each shows once it was")
	equal(ns.SpotName("p4"), "M3", "named as on the Legion Go 2")
	ns.db.paddlesSeen = seen
	-- The screens draw 32, 224 to 992, 896 of a picture: a button outside it would have a line to nothing.
	for name, picture in pairs(ns.PICTURES) do
		for spot, at in pairs(picture.spots) do
			check(at[1] > 32 and at[1] < 992 and at[2] > 224 and at[2] < 896, name .. "'s " .. spot .. " is in the part shown")
		end
	end
	equal((As("Xbox Wireless Controller", 1118, 2835)), "xbox", "an Xbox pad stays Xbox")
	equal(ns.CleanDeviceName("DualSense Wireless Controller"), "DualSense Wireless Controller", "a plain name is kept")
	equal(ns.CleanDeviceName("8BitDo Pro 2"), "8BitDo Pro 2", "a name that starts with a number is kept")
	equal(ns.CleanDeviceName("{0A1B2C3D-0000} Steam Controller"), "Steam Controller", "an id in braces is taken off")
	pad.GetAllDeviceIDs = function() return {} end
	pad.GetDeviceRawState = function() return nil end
	equal(ns.DeviceName(), nil, "no pad at all: none")
	pad.GetActiveDeviceID, pad.GetDeviceRawState, pad.GetAllDeviceIDs = saved[1], saved[2], saved[3]
	ns.db.device = "xbox"
end
