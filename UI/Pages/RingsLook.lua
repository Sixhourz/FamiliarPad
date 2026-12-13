-- Interface › Rings look: how every ring looks (UI/Ring.lua, UI/Wheel.lua) and where the game's
-- Start menu opens (UI/StartMenu.lua). One look for every ring, so the thumb learns one
-- distance. Size and Where Rings Open are the same settings as Edit Mode's Ring piece.

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local page

local function Changed(key)
	if ns.PlaceRings then ns.PlaceRings() end
	local showing = UI.Live.Showing()
	if showing and (showing == page or showing.normal == page) then
		-- (The ring held open follows; Open Animation plays again, the rumble is felt.)
		UI.RingDemo(true, key == "open")
		if key == "rumble" then
			UI.RingRumble()
		elseif key == "sound" and ns.db.ringLook.sound and PlaySound then
			PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
		end
	end
	if UI.StartMenu then UI.StartMenu.Apply() end
	if UI.RingsPage and UI.RingsPage.frame and UI.RingsPage.frame:IsShown() and UI.RingsPage.Show then
		UI.RingsPage:Show()
	end
end

local function Row(kind, label, key, about, extra)
	local row = {
		label = label, kind = kind, default = ns.defaults.ringLook[key], about = about,
		get = function() return ns.db.ringLook[key] end,
		set = function(value)
			ns.db.ringLook[key] = value
			ns.Log("ui", "ring look %s = %s", key, tostring(value))
			Changed(key)
		end,
	}
	for name, value in pairs(extra or {}) do
		row[name] = value
	end
	return row
end

local function Percent(value)
	return value and ("%d%%"):format(math.floor(value * 100 + 0.5)) or ""
end

page = UI.AddPage({
	section = "Interface",
	tab = "Rings look",
	live = {
		side = "left",
		note = "Live: a ring is held open where rings open while this page shows. Push the stick to pick.",
		Start = function() UI.RingDemo(true) end,
		Stop = function() UI.RingDemo(false) end,
		Target = function() return UI.RingDemoFrame() end,
		-- (Each row shows its own change on the ring, or says why not: the author, 12 Dec.)
		Play = function(row)
			if row and row.label == "Open Animation" then
				UI.RingDemo(true, true) -- (opened again each turn, so the fade is seen)
			end
		end,
		Watch = function(row)
			local ring = UI.RingDemoFrame()
			if not (ring and row) then
				return nil
			end
			local words = {
				["Highlight"] = "the slice you point at: push the stick",
				["Rumble on Pick"] = "the ring: push the stick to a new slice and feel it",
				["Slice Tooltips"] = "the ring: point at a slice and wait a moment",
				["Walk While a Ring Is Open"] = "the ring: walk with the other stick while it is open",
				["Open Animation"] = "the ring opening",
			}
			return ring, words[row.label] or "the ring"
		end,
		noPreview = function(row)
			if row.label == "Sound on Cast" then
				return "the click is heard when letting go casts a slice, and the ring here casts nothing. Cast from one of your rings to hear it."
			elseif row.label == "Position" then
				return "the game's Start menu opens only from its own button. Close this page and open it to see where it goes."
			elseif not UI.RingDemoFrame() then
				return "you have no ring to show yet. Make one on the Rings tab."
			end
		end,
	},
	title = "Rings look",
	sub = "How every ring looks, and where the game's Start menu opens.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Every ring", {
					{ label = "Size", kind = "slider", min = 0.6, max = 1.6, step = 0.05, format = Percent, default = 1,
						get = function() return ns.db.layout.ringScale or 1 end,
						set = function(value) ns.db.layout.ringScale = value Changed() end,
						about = "How big every ring is. One size for all rings, so your thumb learns one distance. Edit Mode's Ring piece sets the same size." },
					Row("choice", "Centre Text", "centre", "What the middle of a ring says: the ring's name until a slice is picked, then the slice's; only the slice's; or nothing.", {
						choices = { { "both", "Ring, then pick" }, { "pick", "Only the pick" }, { "none", "Nothing" } } }),
					Row("slider", "Background", "back", "How dark the wheel behind a ring is. Its rim, hub and dividers always show.", {
						min = 0, max = 1, step = 0.05, format = Percent }),
				} },
				{ "Picking", {
					Row("choice", "Highlight", "highlight", "How the slice the stick points at shows: bigger and lit (a lit edge and a light behind it), lit only, or bigger only.", {
						choices = { { "both", "Bigger and lit" }, { "lit", "Lit edge" }, { "grow", "Bigger" } } }),
					Row("choice", "Rumble on Pick", "rumble", "A short rumble each time the stick reaches a new slice.", {
						choices = { { "off", "Off" }, { "light", "Light" }, { "strong", "Strong" } } }),
					Row("toggle", "Sound on Cast", "sound", "A click when letting go casts a slice."),
					Row("toggle", "Slice Tooltips", "tips", "The slice you point at shows its tooltip beside the wheel after a moment: the game's own for a spell or an item, a name and a line for anything else. The Main Menu too."),
					Row("choice", "Tooltip Delay", "tipDelay", "How long the stick rests on a slice before its tooltip shows. Shorter: it shows almost at once. Longer: sweeping past slices shows none. Only with Slice Tooltips On.", {
						choices = UI.TargetTooltip.SLICE_DELAYS, dim = function() return ns.db.ringLook.tips == false end, turns = true }),
					{ label = "Walk While a Ring Is Open", kind = "toggle", default = ns.defaults.rings.walk,
						get = function() return ns.db.rings.walk ~= false end,
						set = function(value)
							ns.db.rings.walk = value and true or false
							ns.Log("ui", "walk while a ring is open = %s", tostring(value))
						end,
						about = "On: the other stick keeps walking you while a ring is open. Off: you hold still until it closes. The stick that picks never turns the camera." },
				} },
				{ "Advanced", {
					{ label = "Where Rings Open", kind = "choice", default = "centre", width = 160,
						choices = { { "centre", "Screen centre" }, { "edit", "Where Edit Mode puts it" } },
						get = function() return ns.db.layout.ring and "edit" or "centre" end,
						set = function(value)
							local layout = ns.db.layout
							if value == "centre" then
								layout.ringSaved, layout.ring = layout.ring or layout.ringSaved, nil
							else
								layout.ring = layout.ring or layout.ringSaved or { x = 0, y = 0 }
							end
							Changed()
						end,
						about = "The middle of the screen, or the place Edit Mode's Ring piece was moved to (kept while the middle is picked)." },
					Row("choice", "Open Animation", "open", "How long a ring takes to fade in as it opens.", {
						choices = { { 0, "Off" }, { 0.1, "Quick (0.1 s)" }, { 0.2, "Smooth (0.2 s)" } }, turns = true }),
				}, advanced = true },
			},
			{
				{ "Game Start menu", {
					Row("choice", "Position", "startAt", "Where the game's Start menu opens: the game's place (right of the middle, at the game's size), the middle of the screen or where rings open (both at the rings' size, and over the bar). It keeps the game's own look, which FamiliarPad's rings follow.", {
						width = 160, choices = { { "game", "The game's place" }, { "centre", "Screen centre" }, { "rings", "Where rings open" } } }),
				} },
			},
		})
	end,
})
