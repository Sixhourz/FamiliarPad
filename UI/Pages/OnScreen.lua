-- Interface: the bar (what it shows, where, how big) and Set change (how it changes when LT
-- or RT is held). Set change starts on Forever's own numbers (UI/Bar.lua lists where each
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

-- Progress Bars' rows (UI/ProgressBars.lua; spec "Progress Bars", settings on Interface › Bar).
local function ProgressRow(kind, label, key, about, extra)
	local row = {
		label = label, kind = kind, about = about, progress = true, default = ns.defaults.progress[key],
		get = function() return UI.ProgressBars.Set(key) end,
		set = function(value)
			ns.db.progress[key] = value
			ns.Log("ui", "progress %s = %s", key, tostring(value))
			UI.ProgressBars.Apply()
		end,
	}
	if key ~= "show" then
		row.dim = function() return ns.db.progress.show == "game" end
	end
	for name, value in pairs(extra or {}) do
		row[name] = value
	end
	return row
end

local function Row(kind, label, key, about, extra)
	local get, set = Setting(key)
	local row = { label = label, kind = kind, get = get, set = set, default = ns.defaults.bar[key], about = about }
	for name, value in pairs(extra or {}) do
		row[name] = value
	end
	return row
end

-- The game's own Show Numbers for Cooldowns (CVar countdownForCooldowns), which FamiliarPad's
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
		label = label, kind = "toggle",
		get = function() return GetCVar(cvar) == "1" end,
		set = function(value) SetCVar(cvar, value and "1" or "0") end,
		default = default,
		about = "The seconds left counted down on a slot's cooldown. The game's own setting: its bars and FamiliarPad's follow it.",
		sample = "numbers", turns = true,
	}
end

-- The game's own Stance Bar Override and Possess Bar Override (Options › Gamepad › Action Bars,
-- blizzard_settingsdefinitions_shared/gamepad.lua, file 6225885): which of its bars a form's or
-- stance's bar, or a pet's possess bar, stands in for. The same values and words as the game's
-- list (1 = None or Special Page, then the pages' bars); FamiliarPad's bar and presses follow them
-- (Core/Press.lua). Not in a fight: the game's bars move, and FamiliarPad re-binds after.
local function GameWord(global, fallback)
	local text = rawget(_G, global)
	return type(text) == "string" and text or fallback
end
local PAGE_BARS = {
	{ "GAMEPAD_BAR_PAGE1_LEFT", "Page 1 Left Bar" }, { "GAMEPAD_BAR_PAGE1_RIGHT", "Page 1 Right Bar" },
	{ "GAMEPAD_BAR_PAGE1_BOTTOM", "Page 1 Bottom Bar" }, { "GAMEPAD_BAR_PAGE2_TOP", "Page 2 Top Bar" },
	{ "GAMEPAD_BAR_PAGE2_LEFT", "Page 2 Left Bar" }, { "GAMEPAD_BAR_PAGE2_RIGHT", "Page 2 Right Bar" },
	{ "GAMEPAD_BAR_PAGE2_BOTTOM", "Page 2 Bottom Bar" }, { "GAMEPAD_BAR_PAGE3_TOP", "Page 3 Top Bar" },
	{ "GAMEPAD_BAR_PAGE3_LEFT", "Page 3 Left Bar" }, { "GAMEPAD_BAR_PAGE3_RIGHT", "Page 3 Right Bar" },
	{ "GAMEPAD_BAR_PAGE3_BOTTOM", "Page 3 Bottom Bar" },
}
local function OverrideRow(cvar, label, first, about, noPreview)
	if GetCVar(cvar) == nil then
		return nil
	end
	local choices = { { 1, GameWord(first[1], first[2]) } }
	for index, bar in ipairs(PAGE_BARS) do
		table.insert(choices, { index + 1, GameWord(bar[1], bar[2]) })
	end
	local default = C_CVar and C_CVar.GetCVarDefault and tonumber(C_CVar.GetCVarDefault(cvar))
	return {
		label = GameWord(label[1], label[2]), kind = "choice", width = 200, choices = choices, default = default,
		get = function() return tonumber(GetCVar(cvar)) end,
		set = function(value)
			if InCombatLockdown() then
				ns.Log("ui", "%s not changed in a fight", cvar)
				return
			end
			SetCVar(cvar, tostring(value))
			ns.Log("ui", "%s = %s", cvar, tostring(value))
		end,
		dim = function() return InCombatLockdown() end,
		about = GameWord(about[1], about[2]) .. " The game's own setting. Out of Combat only.",
		noPreview = noPreview,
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

local TIME = { min = 0, max = 1, step = 0.01, format = Seconds, time = true } -- (time: Live may slow it, UI/Live.lua)
local ALPHA = { min = 0, max = 1, step = 0.05, format = Share }

-- The part of the bar a Set change row is about (UI/Bar.lua's Bar.LivePart): only it moves in Live
-- Preview, ringed by the Watch mark (board LiveBeforeAfter).
local function Part(part, extra)
	local row = { part = part }
	for name, value in pairs(extra or {}) do
		row[name] = value
	end
	return row
end

UI.AddPage({
	section = "Interface",
	tab = "Bar",
	title = "Bar",
	sub = "FamiliarPad's bar: a bar of eight for each set, like Forever's, with {lb}'s and {rb}'s at the top corners.",
	live = {
		side = "left",
		note = function()
			local now = UI.Live.Current()
			local row = now and now.row
			if row and row.sample then
				return "Live: a sample plays on one slot of your bar every 1.5 s. Change it and Before and Now take turns."
			end
			return "Live: the bar on your screen changes as you change a row."
		end,
		Start = function() UI.Bar.Live(true) end,
		Stop = function()
			UI.Bar.LiveSample(nil)
			UI.Bar.Live(false)
		end,
		Target = function() return UI.Bar.Box() end,
		-- (Each row shows its own change: the author, 12 Dec, "These also have no effect for live preview".)
		Focus = function(row)
			if not (row and row.sample) then
				UI.Bar.LiveSample(nil)
			end
		end,
		Play = function(row)
			if row and row.sample then
				UI.Bar.LiveSample(row.sample)
			end
		end,
		Watch = function(row)
			if row and row.sample then
				local words = { gcd = "the global cooldown on a slot", cast = "a cast on a slot", alert = "a spell alert on a slot",
					numbers = "a cooldown's numbers on a slot" }
				return UI.Bar.LiveSlot(), words[row.sample]
			end
			if row and row.progress then
				local PB = UI.ProgressBars
				if not PB.Shows() then
					return rawget(_G, PB.HOLDERS[1]), "the game's bars"
				end
				if PB.Set("style") == "rings" and PB.rings then
					return PB.rings.xp, "the progress rings"
				end
				return PB.Frame(), "the progress bars"
			end
			if row and row.gameBar then
				local game = ns.Game.Bar()
				return game and game:IsShown() and game or nil, "the game's bar"
			end
			return UI.Bar.Box(), "the bar"
		end,
	},
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Bar", {
					Row("slider", "Size", "scale", "How big the bar is. Edit Mode moves it and can show it only in or out of combat.",
						{ min = 0.5, max = 2, step = 0.05, format = Times }),
					Row("choice", "Layout", "layout", "How the bars sit. Cross: as Forever's. Row: side by side. Compact: one bar, the set held.",
						{ choices = { { "cross", "Cross" }, { "row", "Row" }, { "compact", "Compact" } } }),
					Row("toggle", "Show All Bars", "all", "All the bars at once. Off: only the bar of the set held. Greyed with Layout Compact, which is one bar, the set held.",
						{ dim = function() return ns.db.bar.layout == "compact" end }),
					Row("toggle", "Show Empty Slots", "empty", "Slots with nothing bound still show, so you can see where things go."),
					Row("toggle", "Button Prompts", "prompts", "Each button's picture on its slot, on the bar held."),
				} },
				{ "Slots", {
					Row("toggle", "Show Global Cooldown", "globalCooldown",
						"The short cooldown after every spell sweeps round each slot, as on Forever's bar. Off: only a spell's own cooldown shows.",
						{ sample = "gcd", turns = true }),
					Row("toggle", "Cast Effects", "castEffects",
						"A cast crosses its slot and bursts when it lands; an interrupt turns it red; an area spell waiting for its place is ringed. As Forever's.",
						{ sample = "cast", turns = true }),
					Row("toggle", "Spell Alerts", "alerts", "A spell the game lights up glows on its slot.", { sample = "alert", turns = true }),
				} },
				-- (The game's own setting, in a group of its own so the group can say Game once.)
				CooldownNumbers() and { "Cooldown numbers", { CooldownNumbers() }, game = true } or nil,
			},
			{
				{ "The game's bar", {
					Row("toggle", "Hide the Game's Bar", "hideGame",
						"The game's own crossbar is made see-through while FamiliarPad's shows. It is never moved or hidden, so nothing is blocked in a fight.",
						{ gameBar = true, noPreview = function()
							local game = ns.Game.Bar()
							if not (game and game:IsShown()) then
								return "the game's bar isn't on the screen now, so there is nothing to make see-through."
							end
						end }),
					Row("toggle", "Bind from the Spellbook Here", "bindHere",
						"When the spellbook's Bind waits for a button, FamiliarPad's bar lights up in place of the game's.",
						{ noPreview = "this shows only while the spellbook's Bind waits for a button. Open the spellbook and press Bind on a spell to see it." }),
					-- (Spec "Forms and stances in v1": the game's two settings, in its words.)
					OverrideRow("GamepadStanceBarOverride", { "GAMEPAD_STANCE_BAR_OVERRIDE", "Stance Bar Override" },
						{ "GAMEPAD_STANCE_BAR_NONE", "None" }, { "OPTIONS_TOOLTIP_GAMEPAD_STANCE_BAR_OVERRIDE",
						"When the stance action bar is displayed, the selected action bar will be temporarily replaced with it." },
						"the stance bar shows only in a form or stance; take one and the bar you picked shows it."),
					OverrideRow("GamepadPossessBarOverride", { "GAMEPAD_POSSESS_BAR_OVERRIDE", "Possess Bar Override" },
						{ "GAMEPAD_POSSESS_BAR_SPECIAL_PAGE", "Special Page" }, { "OPTIONS_TOOLTIP_GAMEPAD_POSSESS_BAR_OVERRIDE",
						"When the possess action bar is displayed, the selected action bar will be temporarily replaced with it." },
						"the possess bar shows only while you control a pet or a vehicle that has one."),
				} },
				{ "Progress Bars", {
					ProgressRow("choice", "Show", "show",
						"FamiliarPad's experience, reputation and pet experience bars, made for the pad, with the game's own bars made see-through (never hidden). The Game's Bars: the game's own, as they were.",
						{ choices = { { "padline", "FamiliarPad Bars" }, { "game", "The Game's Bars" } } }),
					ProgressRow("choice", "Style", "style",
						"Bars: under FamiliarPad's bar, in the game's bar art. Rings: experience round your level left of FamiliarPad's bar, reputation right of it.",
						{ choices = { { "bars", "Bars" }, { "rings", "Rings" } } }),
					ProgressRow("choice", "Words", "words",
						"Short: XP · 62% · Rested 15%. Full: the numbers. Only on Change: the words show for 3 s after a change. With the pointer up the numbers always show.",
						{ choices = { { "short", "Short" }, { "full", "Full" }, { "change", "Only on Change" } } }),
					ProgressRow("choice", "Background", "background",
						"The dark plate behind the bars, which keeps the words easy to read over a bright ground. Light: half as dark. None: the bars alone.",
						{ choices = { { "dark", "Dark" }, { "light", "Light" }, { "none", "None" } } }),
					ProgressRow("toggle", "Pet Experience", "pet", "A hunter's pet's experience, while the pet is out and below its top level."),
					ProgressRow("choice", "Height", "height", "How tall the experience bar is; reputation and the pet's are thinner. With Rings: how big the rings are.",
						{ choices = { { 8, "Thin" }, { 12, "Normal" }, { 16, "Thick" } } }),
					ProgressRow("toggle", "Motion", "motion",
						"A gain slides the fill and floats +N XP; a level sweeps gold along the bar. Off: the words still change. Nothing plays in a fight.",
						{ turns = true }),
				} },
			},
		})
	end,
})

UI.AddPage({
	section = "Interface",
	tab = "Set change",
	title = "Set change",
	sub = "How the bar changes when {lt} or {rt} is held. The start values are Forever's own.",
	live = {
		side = "left",
		note = function()
			local now = UI.Live.Current()
			local row = now and now.row
			if row and row.part then
				return ("Live: only %s plays. Change it and Before and Now take turns."):format(row.label)
			end
			return "Live: the bar plays the change by itself every 2 seconds, so you see it without holding anything."
		end,
		Start = function() UI.Bar.Live(true, true) end,
		Stop = function() UI.Bar.Live(false) end,
		Target = function() return UI.Bar.Box() end,
		turns = true, -- (every row is a part of the change as it plays: Before and Now take turns)
		-- (Before and after, one row at a time: UI/Live.lua.)
		Focus = function(row) UI.Bar.LivePart(row and row.part or nil) end,
		Play = function() UI.Bar.LivePlay() end,
		Watch = function(row) return UI.Bar.LiveWatch(row and row.part) end,
	},
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Held bar", {
					Row("toggle", "Grow", "expand", "The held bar grows from 208 x 68 to 266 x 86 and its slots from 32 to 40, as Forever's.", Part("held")),
					Row("toggle", "Highlight", "highlight", "The glow behind the held bar and its trigger. Off: no glow, no fades.", Part("held")),
					Row("slider", "Glow Behind the Bar", "focusAlpha", "How bright the glow behind the held bar is. Forever: 37.5%.", Part("held", ALPHA)),
					Row("slider", "Slot Shadow", "shadowTo", "How dark the held slots' shadows end. Forever: 40%.", Part("shadow", ALPHA)),
					Row("slider", "Shadow Fade", "shadowTime", "How long the shadows take to fade. Forever: 0.33 s.", Part("shadow", TIME)),
				} },
			},
			{
				{ "Trigger glow", {
					Row("slider", "Flash", "flashTime", "The trigger's glyph flashes and fades in this time. Forever: 0.3 s.", Part("flash", TIME)),
					Row("slider", "Glow Start", "glowFrom", "The glow behind the trigger starts this bright. Forever: 70%.", Part("glow", ALPHA)),
					Row("slider", "Glow While Held", "glowTo", "And settles this bright while held. Forever: 20%.", Part("glow", ALPHA)),
					Row("slider", "Glow In", "glowIn", "How long it takes to settle. Forever: 0.5 s.", Part("glow", TIME)),
					Row("slider", "Glow Out", "glowOut", "How long it takes to go once let go. Forever: 0.33 s.", Part("glowOut", TIME)),
				} },
				{ "Press", {
					Row("slider", "Shortest Press", "pressTime",
						"A slot shows pressed for as long as its button is down, and at least this long. Forever: 0 s.", Part("press", TIME)),
					Row("slider", "Press Shrink", "pressShrink", "How much smaller a pressed slot gets.",
						Part("press", { min = 0, max = 8, step = 1, format = Pixels })),
				} },
			},
		})
	end,
})
