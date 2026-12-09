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

-- The game's own Show Numbers for Cooldowns (CVar countdownForCooldowns), which Padline's
-- slots follow as the game's do. Left out where the game has no such setting.
local function CooldownNumbers()
	local cvar = "countdownForCooldowns"
	if GetCVar(cvar) == nil then
		return nil
	end
	local label = type(_G.COUNTDOWN_FOR_COOLDOWNS_TEXT) == "string" and _G.COUNTDOWN_FOR_COOLDOWNS_TEXT or "Show Numbers for Cooldowns"
	local default = C_CVar and C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(cvar)
	if default ~= nil then
		default = default == "1"
	end
	return {
		label = label .. " · Game", kind = "toggle",
		get = function() return GetCVar(cvar) == "1" end,
		set = function(value) SetCVar(cvar, value and "1" or "0") end,
		default = default,
		about = "The seconds left counted down on a slot's cooldown. The game's own setting: its bars and Padline's follow it.",
	}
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

-- The preview: Padline's bar as it is set now, small: the layout picked (Cross, Row, Compact),
-- each bar with its slots in the game's art, the held one (LT here) grown and lit as Layer change
-- says, the size scaled, and empty slots shown or not. (the author, 8 Dec: it looked odd before.)
local SHOWN_HELD = "LT"
local function BarPreview(part)
	local Bar = UI.Bar
	local bar = ns.db.bar
	if not part.bars then
		part.bars = {}
		for _, layer in ipairs(ns.LAYERS_ORDER) do
			local piece = { slots = {} }
			piece.focus = part:CreateTexture(nil, "BACKGROUND", nil, 1)
			piece.focus:SetAtlas("gamepad-actionbar-focus-bg-section")
			piece.back = part:CreateTexture(nil, "ARTWORK")
			piece.back:SetAtlas("gamepad-actionbar-bg")
			for index, spot in ipairs(Bar.SLOTS) do
				local slot = part:CreateTexture(nil, "ARTWORK", nil, 2)
				slot:SetAtlas(index <= 4 and "gamepad-actionbar-squareslot-border-normal" or "gamepad-actionbar-circleslot-border-normal")
				piece.slots[spot] = slot
			end
			part.bars[layer] = piece
		end
		part.note = UI.Text(part, "GameFontHighlightSmall", UI.COLOR.muted)
		part.note:SetPoint("BOTTOM", 0, 6)
	end
	local layout = Bar.Layout()
	local width, height = (part:GetWidth() or 240) - 12, (part:GetHeight() or 150) - 28
	local fit = math.min(width / layout.size[1], height / layout.size[2]) * math.min(bar.scale or 1, 1.25)
	local compact = bar.layout == "compact"
	for layer, piece in pairs(part.bars) do
		local held = layer == SHOWN_HELD
		local shown = bar.show ~= false and (held or (bar.all and not compact))
		local state = held and bar.expand and "held" or "rest"
		local size = Bar.SIZE[state]
		local x, y = layout.where[layer][1] * fit, layout.where[layer][2] * fit + 8
		piece.back:SetShown(shown)
		piece.back:SetSize(size[1] * fit, size[2] * fit)
		piece.back:ClearAllPoints()
		piece.back:SetPoint("CENTER", part, "CENTER", x, y)
		piece.focus:SetShown(shown and held and bar.highlight and true or false)
		piece.focus:SetSize(512 * fit, 160 * fit)
		piece.focus:ClearAllPoints()
		piece.focus:SetPoint("CENTER", piece.back)
		piece.focus:SetAlpha(bar.focusAlpha or 0.375)
		for spot, slot in pairs(piece.slots) do
			local place = Bar.PLACES[state][spot]
			local slotSize = ((spot == "dleft" or spot == "up" or spot == "dright" or spot == "down") and Bar.SQUARE or Bar.CIRCLE)[state]
			-- (Empty slots shown or not: here the D-pad's are taken as empty.)
			local empty = spot == "dleft" or spot == "dright"
			slot:SetShown(shown and (bar.empty or not empty))
			slot:SetSize(slotSize * fit, slotSize * fit)
			slot:ClearAllPoints()
			slot:SetPoint("CENTER", part, "CENTER", x + place[1] * fit, y + place[2] * fit)
		end
	end
	part.note:SetText(bar.show == false and "Bar off" or "{lt} held")
end

UI.AddPage({
	section = "Interface",
	tab = "Bar",
	title = "Interface",
	Preview = BarPreview,
	sub = "Padline's bar: four bars of eight, one for each layer, like Forever's.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Bar", {
					Row("toggle", "Show Bar", "show", "Padline's bar at the bottom of the screen. Off: no bar; the buttons still work.",
						{ preview = BarPreview }),
					Row("slider", "Size", "scale", "How big the bar is. Edit Mode moves it and can show it only in or out of combat.",
						{ min = 0.5, max = 2, step = 0.05, format = Times, preview = BarPreview }),
					Row("choice", "Layout", "layout", "How the four bars sit. Cross: as Forever's, Button above, {lt} left, {rt} right, {lt} + {rt} below. Row: side by side. Compact: one bar, the layer held.",
						{ choices = { { "cross", "Cross" }, { "row", "Row" }, { "compact", "Compact" } }, preview = BarPreview }),
					Row("toggle", "Show All Bars", "all", "All four bars at once. Off: only the bar of the layer held. (Compact always shows one.)",
						{ preview = BarPreview }),
					Row("toggle", "Show Empty Slots", "empty", "Slots with nothing bound still show, so you can see where things go.",
						{ preview = BarPreview }),
					Row("toggle", "Button Prompts", "prompts", "Each button's picture on its slot, on the bar held."),
				} },
				{ "Slots", {
					Row("toggle", "Show Global Cooldown", "globalCooldown",
						"The short cooldown after every spell sweeps round each slot, as on Forever's bar. Off: only a spell's own cooldown shows."),
					Row("toggle", "Cast Effects", "castEffects",
						"A cast crosses its slot and bursts when it lands; an interrupt turns it red; an area spell waiting for its place is ringed. As Forever's."),
					Row("toggle", "Spell Alerts", "alerts", "A spell the game lights up glows on its slot."),
					CooldownNumbers(),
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
	Preview = BarPreview,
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
