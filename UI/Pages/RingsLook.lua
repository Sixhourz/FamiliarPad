-- Interface › Rings look: how every ring looks (UI/Ring.lua) and the game's Start menu
-- restyled to match (UI/StartMenu.lua). One look for every ring, so the thumb learns one
-- distance. Size and Where Rings Open are the same settings as Edit Mode's Ring piece.

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local function Changed()
	if ns.PlaceRings then ns.PlaceRings() end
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
			Changed()
		end,
	}
	for name, value in pairs(extra or {}) do
		row[name] = value
	end
	return row
end

-- The preview: a ring of eight drawn small, one slice picked, as the settings make it look.
local function Preview(preview)
	local p = preview.ringLook
	if not p then
		p = { slots = {} }
		preview.ringLook = p
		p.back = preview:CreateTexture(nil, "BACKGROUND", nil, 1)
		p.back:SetAtlas("gamepad-actionbar-focus-bg-circ")
		p.back:SetPoint("CENTER")
		for index = 1, 8 do
			local slot = preview:CreateTexture(nil, "ARTWORK")
			slot:SetAtlas("gamepad-actionbar-circleslot-border-normal")
			p.slots[index] = slot
		end
		p.name = UI.Text(preview, "GameFontNormalSmall", C.gold)
		p.name:SetPoint("CENTER")
	end
	local look, scale = ns.db.ringLook, math.min(ns.db.layout.ringScale or 1, 1.3)
	local radius, slot = 44 * scale, 16 * scale
	p.back:SetSize(2 * radius - slot, 2 * radius - slot)
	p.back:SetAlpha(look.back or 0.6)
	for index, texture in ipairs(p.slots) do
		local angle = (index - 1) * math.pi / 4
		local on = index == 2
		local grow = on and look.highlight ~= "lit"
		local lit = on and look.highlight ~= "grow"
		texture:SetSize(grow and slot * 1.2 or slot, grow and slot * 1.2 or slot)
		texture:SetAtlas(lit and "gamepad-actionbar-circleslot-border-selected" or "gamepad-actionbar-circleslot-border-normal")
		texture:ClearAllPoints()
		texture:SetPoint("CENTER", radius * math.sin(angle), radius * math.cos(angle))
	end
	p.name:SetText(look.centre == "none" and "" or "Mount")
end

local function Percent(value)
	return value and ("%d%%"):format(math.floor(value * 100 + 0.5)) or ""
end

UI.AddPage({
	section = "Interface",
	tab = "Rings look",
	title = "Interface",
	sub = "How every ring looks, and the game's Start menu to match.",
	Build = function(page, frame)
		local P = { preview = Preview }
		UI.StandardPage(page, frame, {
			{
				{ "Every ring", {
					{ label = "Size", kind = "slider", min = 0.6, max = 1.6, step = 0.05, format = Percent, default = 1,
						get = function() return ns.db.layout.ringScale or 1 end,
						set = function(value) ns.db.layout.ringScale = value Changed() end,
						preview = Preview, about = "How big every ring is. One size for all rings, so your thumb learns one distance. Edit Mode's Ring piece sets the same size." },
					Row("choice", "Centre Text", "centre", "What the middle of a ring says: the ring's name until a slice is picked, then the slice's; only the slice's; or nothing.", {
						preview = Preview, choices = { { "both", "Ring, then pick" }, { "pick", "Only the pick" }, { "none", "Nothing" } } }),
					Row("slider", "Background", "back", "How dark the round background behind a ring is.", {
						preview = Preview, min = 0, max = 1, step = 0.05, format = Percent }),
				} },
				{ "Picking", {
					Row("choice", "Highlight", "highlight", "How the slice the stick points at shows: bigger with a lit edge, the lit edge only, or bigger only.", {
						preview = Preview, choices = { { "both", "Bigger and lit" }, { "lit", "Lit edge" }, { "grow", "Bigger" } } }),
					Row("choice", "Rumble on Pick", "rumble", "A short rumble each time the stick reaches a new slice.", {
						choices = { { "off", "Off" }, { "light", "Light" }, { "strong", "Strong" } } }),
					Row("toggle", "Sound on Cast", "sound", "A click when letting go casts a slice."),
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
						choices = { { 0, "Off" }, { 0.1, "Quick (0.1 s)" }, { 0.2, "Smooth (0.2 s)" } } }),
				}, advanced = true },
			},
			{
				{ "Game Start menu", {
					Row("toggle", "Use the Ring Look", "startLook", "The game's Start menu gets a ring's background and size. It stays the game's own menu: Padline only changes its look and place.", P),
					Row("choice", "Position", "startAt", "Where the Start menu opens: the game's place (right of the middle, at the game's size), the middle of the screen or where rings open (both at the rings' size, and over the bar).", {
						width = 160, choices = { { "game", "The game's place" }, { "centre", "Screen centre" }, { "rings", "Where rings open" } } }),
				} },
			},
		})
	end,
})
