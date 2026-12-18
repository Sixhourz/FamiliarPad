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

-- Bar Layout and its rows (Bar Builder, board 1 and 4; Core/BarLayouts.lua's contract, Core/BarKeep.lua).
-- The list: the player's own first under Yours, then Ready-Made. The pointer moving down it shows each one on
-- the real bar (M.Preview: settings untouched); Choose uses it (M.Pick: the settings it holds go with it).
local Layouts = ns.BarLayouts

local function LayoutChoices()
	local own, ready = {}, {}
	for _, entry in ipairs(Layouts.List()) do
		table.insert(entry.ready and ready or own, { entry.name, entry.name })
	end
	local list = {}
	if #own > 0 then
		table.insert(list, { "", "Yours", heading = true })
		for _, choice in ipairs(own) do
			table.insert(list, choice)
		end
		table.insert(list, { "", "Ready-Made", heading = true })
	end
	for _, choice in ipairs(ready) do
		table.insert(list, choice)
	end
	return list
end

local function Mine()
	local name = Layouts.Current()
	return not Layouts.Ready(name), name
end

-- After a change on the page: every row reads again, and rows that come and go (Undo, Your Bar Layouts')
-- are laid out again. The pick stays where it was, or goes to Bar Layout when its row went.
local function Again(page)
	local bar = page.layoutRow
	if bar then
		bar.choices = LayoutChoices()
	end
	for _, row in ipairs(page.rows) do
		if row.frame then
			UI.RefreshRow(row)
		end
	end
	local selected = page.rows[page.selected or 1]
	if selected and not UI.RowShown(selected) and bar then
		for index, row in ipairs(page.rows) do
			if row == bar then
				page.selected = index
			end
		end
	end
	UI.Select(page, page.selected or 1)
end

-- A setting the bar layout in use switched on (M.HOLDS, part D): one row each, under Bar Layout, while held.
local function HeldRows(page)
	local rows = {}
	for _, hold in ipairs(Layouts.HOLDS) do
		local function Held()
			for _, key in ipairs(Layouts.Held()) do
				if key == hold.key then
					return true
				end
			end
			return false
		end
		table.insert(rows, { label = hold.label or hold.key, kind = "text", indent = true, shown = Held,
			get = function()
				local value = hold.Get()
				local words = hold.Text and hold.Text(value) or (value == true and "On") or (value == false and "Off") or tostring(value)
				return words .. " · Set by This Button Layout"
			end,
			open = hold.Open, openLabel = hold.Open and "Go To Setting" or nil,
			about = (hold.about and (hold.about .. "\n\n") or "")
				.. "This Button Layout turned it on. Another Button Layout puts it back as you had it, unless you change it meanwhile." })
	end
	return rows
end

local function UndoText()
	local left, why = ns.BarKeep.UndoLeft()
	if not left then
		return ""
	end
	return ("%s · %d min Left"):format(why or "Change", math.ceil(left / 60))
end

-- Not Imported: one button, the rule that broke and the next step (the UI/UX review, 16 Dec).
local function NotImported(why, next)
	local found, what, most = why:match("^(%d+) ([%a ]+): at most (%d+)$")
	local rule
	if found then
		rule = ("Rule: at most %s %s.\nFound: %s %s."):format(most, what, found, what)
	else
		rule = "Why: " .. why .. "."
	end
	UI.Confirm("Not Imported", "This code breaks a rule, so nothing was changed.\n\n" .. rule .. "\n\n" .. next, "OK", nil, { one = true })
end

local function BarLayoutRows(page)
	local bar = {
		label = "Button Layout", kind = "choice", width = 200, default = "Cross",
		choicesFn = LayoutChoices, choices = LayoutChoices(),
		get = function() return (Layouts.Current()) end,
		set = function(name)
			Layouts.Pick(name)
			ns.Log("ui", "bar layout: %s", tostring(name))
			Again(page)
		end,
		preview = function(name) Layouts.Preview(name) end,
		about = "Which bar is on your screen. {dpadlr}: the next one. {bottom}: the list, shown as you move.",
	}
	page.layoutRow = bar
	local rows = { bar }
	for _, row in ipairs(HeldRows(page)) do
		table.insert(rows, row)
	end
	table.insert(rows, { label = "Customize Bar", kind = "text", get = function() return "Open \226\128\186" end,
		open = function()
			local builder = UI.BarBuilder
			if not (builder and builder.Open) then
				ns.Log("ui", "customize bar: not built yet")
				UI.ShowResult(page, "Customize Bar isn't in this version yet.")
				return
			end
			builder.Open()
		end,
		about = "Opens the bar on your screen to change it: groups, their buttons, art. A ready-made Button Layout is copied first and never changed." })
	table.insert(rows, { label = "Undo", kind = "text", indent = true, follows = true,
		shown = function() return ns.BarKeep.UndoLeft() ~= nil end,
		get = UndoText, openLabel = "Undo",
		open = function()
			local _, why = ns.BarKeep.UndoLeft()
			if ns.BarKeep.Undo() then
				Again(page)
				UI.ShowResult(page, ("Undone: %s. The Button Layout is as it was before."):format(why or "the change"))
			end
		end,
		about = "Puts the Button Layout back as it was before the last Customize Bar, Delete or Import. Here for 10 minutes, on this character." })
	table.insert(rows, { label = "Quick Bind", kind = "text", get = function() return "Open \226\128\186" end,
		open = function() UI.QuickBind.Enter({ back = page }) end,
		about = "Changes what a slot does, on the bar as it is. The same Quick Bind as on Keybindings." })
	table.insert(rows, { label = "Used By", kind = "choice", width = 200,
		choices = { { "all", "Every Spec" }, { "spec", "This Spec Only" } },
		get = function() return Layouts.UsedBy() end,
		set = function(mode)
			Layouts.SetUsedBy(mode)
			Again(page)
		end,
		about = "Every Spec: one Button Layout for all of this character's specs.\nThis Spec Only: this spec keeps its own; the others stay on the shared one." })
	return rows
end

-- Your Bar Layouts: Duplicate and Import until the bar layout in use is the player's own; then Duplicate, Rename,
-- Share, Import, Delete (the UI/UX review: with a ready-made one picked, Rename and Delete named another).
local function YourRows(page)
	local function Own()
		return (Mine())
	end
	local function Name()
		local _, name = Mine()
		return name .. " \226\128\186"
	end
	return {
		-- (A bar layout from nothing: named, saved empty, kept for Undo as Duplicate's is, picked, and opened in
		-- Customize Bar, where Add Piece opens by itself.)
		{ label = "New Button Layout", kind = "text", get = function() return "Start Empty \226\128\186" end,
			open = function()
				UI.AskName("New Button Layout", "A name for it, then {bottom} (or Enter). It starts empty, and Customize Bar opens on it.",
					ns.BarKeep.FreeName("My Bar"), function(text)
						local _, from = Mine()
						local name = ns.BarKeep.FreeName(text ~= "" and text or "My Bar")
						if not name then
							UI.ShowResult(page, "Not made: every name like it is taken.")
							return
						end
						-- (A refused save leaves the earlier Undo as it was.)
						local undoWas = ns.char.barUndo
						ns.BarKeep.Before("New Button Layout", from)
						local ok, why = Layouts.Save(name, { version = 1, pieces = {} })
						if not ok then
							ns.char.barUndo = undoWas
							UI.ShowResult(page, ("Not made: %s."):format(tostring(why)))
							return
						end
						ns.BarKeep.Made(name)
						Layouts.Pick(name)
						ns.Log("ui", "bar layout: new %s", name)
						Again(page)
						if UI.BarBuilder and UI.BarBuilder.Open then
							UI.BarBuilder.Open()
						end
					end, "Create", Layouts.LIMITS.name)
			end,
			about = "A Button Layout of your own, from nothing. Name it, and Customize Bar opens on it to add groups, art and extras. A name in use is never replaced. Undo takes it away for 10 minutes." },
		{ label = "Duplicate", kind = "text", get = Name,
			open = function()
				local _, from = Mine()
				local undoWas = ns.char.barUndo
				ns.BarKeep.Before("Duplicate", from)
				-- (A ready-made one: "<name> (Custom)"; one of yours: "<name> 2".)
				local copy, why = Layouts.Copy(from, not Layouts.Ready(from) and ns.BarKeep.FreeName(from) or nil)
				if not copy then
					ns.char.barUndo = undoWas -- (a refused copy leaves the earlier Undo as it was)
					UI.ShowResult(page, ("Not duplicated: %s."):format(why))
					return
				end
				ns.BarKeep.Made(copy)
				Layouts.Pick(copy)
				Again(page)
				UI.ShowResult(page, ("Duplicated %s as %s, now in use. Rename gives it your own name."):format(from, copy))
			end,
			about = "A copy of the Button Layout in use, kept as yours and used at once. Rename it, change it with Customize Bar; the one it came from stays as it is." },
		{ label = "Rename", kind = "text", shown = Own, get = Name,
			open = function()
				local _, old = Mine()
				UI.AskName("Rename Button Layout", "A name of yours for this Button Layout, then {bottom} (or Enter).", old, function(text)
					local ok, why = Layouts.Rename(old, text)
					Again(page)
					UI.ShowResult(page, ok and ("Renamed %s to %s."):format(old, (Layouts.Current())) or ("Not renamed: %s."):format(why))
				end, "Save", Layouts.LIMITS.name)
			end,
			about = "Gives this Button Layout a name of yours, up to 32 letters. Every spec using it keeps it." },
		{ label = "Share", kind = "text", shown = Own, get = function() return "Show Code \226\128\186" end,
			open = function()
				local _, name = Mine()
				UI.ShowText("Share: " .. name, ns.BarKeep.Code(name),
					"The code is selected: copy it with Ctrl+C (on a Steam Deck, the Steam keyboard's copy). The game gives add-ons no clipboard, so the pad alone can't copy it.")
			end,
			about = "This Button Layout as a code to copy: its name, pieces and their settings. No spells, no character." },
		{ label = "Import", kind = "text", get = function() return "Paste Code \226\128\186" end,
			open = function()
				UI.AskText("Import a Button Layout", "Paste a FamiliarPad Button Layout's code, then {bottom} (or Enter). Ctrl+V pastes.", function(text)
					local name, why, next = ns.BarKeep.Import(text)
					Again(page)
					if name then
						UI.ShowResult(page, ("Imported as %s, and in use. Undo takes it back."):format(name))
					else
						NotImported(why, next)
					end
				end)
			end,
			about = "Reads a shared code and uses it, under its name or the next free one: yours are never replaced. A code that breaks a rule changes nothing." },
		{ label = "Delete", kind = "text", shown = Own, get = Name,
			open = function()
				local _, name = Mine()
				UI.Confirm("Delete Button Layout", ("Delete %s? Every spec using it goes back to Cross. Undo brings it back for 10 minutes."):format(name),
					"Delete", function()
						ns.BarKeep.Before("Delete", name)
						Layouts.Delete(name)
						Layouts.Pick((Layouts.Current())) -- (the settings it held go back with it)
						Again(page)
						UI.ShowResult(page, ("Deleted %s. Undo brings it back."):format(name))
					end)
			end,
			about = "Deletes this Button Layout. Every spec using it goes back to Cross. Undo brings it back for 10 minutes." },
	}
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
	sub = "FamiliarPad's bar: pick a Button Layout, or build your own from groups and art.",
	Show = function(page)
		if page.layoutRow then
			Again(page) -- (a change made elsewhere, Customize Bar or a profile, read again)
		end
	end,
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
					return PB.rings.xp, "the experience rings"
				end
				return PB.Frame(), "the experience bar"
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
				{ "Bar", BarLayoutRows(page) },
				{ "Your Button Layouts", YourRows(page) },
				{ "Look", {
					Row("slider", "Size", "scale", "How big the bar is. Edit Mode moves it and can show it only in or out of combat.",
						{ min = 0.5, max = 2, step = 0.05, format = Times }),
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
				CooldownNumbers() and { "Cooldown Numbers", { CooldownNumbers() }, game = true } or nil,
			},
			{
				{ "The Game's Bar", {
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
				{ "Experience Bar", {
					ProgressRow("choice", "Show", "show",
						"FamiliarPad's experience, reputation and pet experience bars, made for the pad, with the game's own bars made see-through (never hidden). The Game's Bars: the game's own, as they were.",
						{ choices = { { "padline", "FamiliarPad Bars" }, { "game", "The Game's Bars" } } }),
					-- (Only while the bar layout in use offers the experience bar a spot: Classic, Gryphon Row.)
					ProgressRow("choice", "Place", "place",
						"Button Layout's Spot: the place the Button Layout in use keeps for it, following the bar. Own Place: where you put it in Edit Mode. Moving it there chooses Own Place.",
						{ choices = { { "spot", "Button Layout's Spot" }, { "own", "Own Place" } }, width = 200,
							shown = function() return UI.ProgressBars.Spot() ~= nil end }),
					ProgressRow("choice", "Style", "style",
						"Bars: under FamiliarPad's bar, in the game's bar art. Rings: experience round your level left of FamiliarPad's bar, reputation right of it.",
						{ choices = { { "bars", "Bars" }, { "rings", "Rings" } } }),
					ProgressRow("choice", "Words", "words",
						"Short: XP · 62% · Rested 15%. Full: the numbers. Only on Change: the words show for 3 s after a change. With the pointer up the numbers always show.",
						{ choices = { { "short", "Short" }, { "full", "Full" }, { "change", "Only on Change" } } }),
					ProgressRow("choice", "Background", "background",
						"None: the bars alone. Dark: a plate behind them, which keeps the words easy to read over a bright ground. Light: half as dark.",
						{ choices = { { "none", "None" }, { "dark", "Dark" }, { "light", "Light" } } }),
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
	tab = "Set Change",
	title = "Set Change",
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
				{ "Held Bar", {
					Row("toggle", "Grow", "expand", "The held bar grows from 208 x 68 to 266 x 86 and its slots from 32 to 40, as Forever's.", Part("held")),
					Row("toggle", "Highlight", "highlight", "The glow behind the held bar and its trigger. Off: no glow, no fades.", Part("held")),
					Row("slider", "Glow Behind the Bar", "focusAlpha", "How bright the glow behind the held bar is. Forever: 37.5%.", Part("held", ALPHA)),
					Row("slider", "Slot Shadow", "shadowTo", "How dark the held slots' shadows end. Forever: 40%.", Part("shadow", ALPHA)),
					Row("slider", "Shadow Fade", "shadowTime", "How long the shadows take to fade. Forever: 0.33 s.", Part("shadow", TIME)),
				} },
			},
			{
				{ "Trigger Glow", {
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
