-- Interface: the bar (what it shows, where, how big) and Layer change (how it changes when LT
-- or RT is held). Layer change starts on Forever's own numbers (UI/Bar.lua lists where each
-- comes from), so a player who changes nothing sees Forever's bar.

local _, ns = ...
local UI = ns.UI

local function Setting(key, after)
	return function() return ns.db.bar[key] end, function(value)
		ns.db.bar[key] = value
		ns.Log("ui", "bar %s = %s", key, tostring(value))
		if UI.Bar.Apply then
			UI.Bar.Apply()
		end
		if after then after(value) end
	end
end

local function Row(kind, label, key, about, extra)
	local get, set = Setting(key)
	local row = { label = label, kind = kind, get = get, set = set, default = ns.defaults.bar[key], about = about }
	for name, value in pairs(extra or {}) do
		row[name] = value
	end
	return row
end

local function Seconds(value)
	return value and ("%.2f s"):format(value) or ""
end
local function Share(value)
	return value and ("%d%%"):format(math.floor(value * 100 + 0.5)) or ""
end
local function Pixels(value)
	return value and ("%d px"):format(value) or ""
end
local function Times(value)
	return value and ("%.2fx"):format(value) or ""
end

local TIME = { min = 0, max = 1, step = 0.01, format = Seconds }
local ALPHA = { min = 0, max = 1, step = 0.05, format = Share }

-- The preview: one bar drawn small with the game's art, resting and held side by side.
local function BarPreview(preview)
	if preview.padlineBar then
		return
	end
	preview.padlineBar = true
	for index, state in ipairs({ "rest", "held" }) do
		local size = UI.Bar.SIZE[state]
		local back = preview:CreateTexture(nil, "ARTWORK")
		back:SetAtlas("gamepad-actionbar-bg")
		back:SetSize(size[1] * 0.45, size[2] * 0.45)
		back:SetPoint("CENTER", preview, "CENTER", index == 1 and -60 or 60, 0)
	end
end

UI.AddPage({
	section = "Interface",
	tab = "Bar",
	title = "Interface",
	sub = "Padline's bar: four bars of eight, one for each layer, like Forever's.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Bar", {
					Row("toggle", "Show Bar", "show", "Padline's bar at the bottom of the screen. Off: no bar; the buttons still work.",
						{ preview = BarPreview }),
					Row("slider", "Size", "scale", "How big the bar is. Edit Mode moves it and can show it only in or out of combat.",
						{ min = 0.5, max = 2, step = 0.05, format = Times, preview = BarPreview }),
					Row("toggle", "Show All Bars", "all", "All four bars at once. Off: only the bar of the layer held, as Forever's compact bar."),
					Row("toggle", "Show Empty Slots", "empty", "Slots with nothing bound still show, so you can see where things go."),
					Row("toggle", "Button Prompts", "prompts", "Each button's picture on its slot, on the bar held."),
				} },
				{ "Slots", {
					Row("toggle", "Show Global Cooldown", "globalCooldown",
						"The short cooldown after every spell sweeps round each slot, as on Forever's bar. Off: only a spell's own cooldown shows."),
					Row("toggle", "Cast Effects", "castEffects",
						"A cast crosses its slot and bursts when it lands; an interrupt turns it red; an area spell waiting for its place is ringed. As Forever's."),
					Row("toggle", "Spell Alerts", "alerts", "A spell the game lights up glows on its slot."),
				} },
			},
			{
				{ "The game's bar", {
					Row("toggle", "Hide the Game's Bar", "hideGame",
						"The game's own crossbar is made see-through while Padline's shows. It is never moved or hidden, so nothing is blocked in a fight."),
					Row("toggle", "Bind from the Spellbook Here", "bindHere",
						"When the spellbook's Bind waits for a button, Padline's bar lights up in place of the game's."),
				} },
			},
		})
	end,
})

UI.AddPage({
	section = "Interface",
	tab = "Layer change",
	title = "Interface",
	sub = "How the bar changes when {lt} or {rt} is held. The start values are Forever's own.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Held bar", {
					Row("toggle", "Grow", "expand", "The held bar grows from 208 x 68 to 266 x 86 and its slots from 32 to 40, as Forever's.",
						{ preview = BarPreview }),
					Row("toggle", "Highlight", "highlight", "The glow behind the held bar and its trigger. Off: no glow, no fades."),
					Row("slider", "Glow Behind the Bar", "focusAlpha", "How bright the glow behind the held bar is. Forever: 37.5%.", ALPHA),
					Row("slider", "Slot Shadow", "shadowTo", "How dark the held slots' shadows end. Forever: 40%.", ALPHA),
					Row("slider", "Shadow Fade", "shadowTime", "How long the shadows take to fade. Forever: 0.33 s.", TIME),
				} },
			},
			{
				{ "Trigger glow", {
					Row("slider", "Flash", "flashTime", "The trigger's glyph flashes and fades in this time. Forever: 0.3 s.", TIME),
					Row("slider", "Glow Start", "glowFrom", "The glow behind the trigger starts this bright. Forever: 70%.", ALPHA),
					Row("slider", "Glow While Held", "glowTo", "And settles this bright while held. Forever: 20%.", ALPHA),
					Row("slider", "Glow In", "glowIn", "How long it takes to settle. Forever: 0.5 s.", TIME),
					Row("slider", "Glow Out", "glowOut", "How long it takes to go once let go. Forever: 0.33 s.", TIME),
				} },
				{ "Press", {
					Row("slider", "Shortest Press", "pressTime",
						"A slot shows pressed for as long as its button is down, and at least this long. Forever: 0 s.", TIME),
					Row("slider", "Press Shrink", "pressShrink", "How much smaller a pressed slot gets.",
						{ min = 0, max = 8, step = 1, format = Pixels }),
				} },
			},
		})
	end,
})
