-- The setup guide (the author, 8 Dec: "intuitive, seamless, and optional on every part"). It opens the
-- first time Padline does, and from Help › Run Setup Again. Every step can be skipped, and
-- nothing changes unless it is picked here: until a button is changed, every button does what
-- the game's own controller mode does.
--   Welcome: Show Me Around (five steps), Just My Controller, or Skip Setup.
--   1 Controller: the one Padline found; the D-pad picks another; pressed buttons light up.
--   2 Buttons: the four sets on the same buttons; hold LT, RT, both. Padline's bar at the
--     bottom of the screen changes with them, live (the guide sits above it).
--   3 First spell: the spellbook's tabs on L2 / R2; pick a spell, Cross, then the button.
--   4 Rings: pick a ring, then the button that opens it while held.
--   5 Screens: Padline's own screens, each On or Off (nameplate start values wait for this).
--   Done: what changed.
-- The guide takes the pad while it's open, so nothing is cast; a fight closes it.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local Setup = {}
UI.Setup = Setup

-- (1000 wide: a class's seven tabs on the first-spell step fit in one row at 1280x800.)
local W, H = 1000, 520
local ROWS = 6
local STEPS = { "Controller", "Buttons", "First spell", "Rings", "Screens" }
-- (Buttons the controller step lights when pressed: none of them moves the guide on.)
local TRY_SPOTS = { "left", "lb", "lt", "rt" }

local frame
-- step: 0 welcome, 1-5, 6 done. done[n]: a short line of what step n did, or "Skipped".
local state = { step = 0, at = 1, done = {}, seen = {}, pressed = {}, waiting = nil, screens = nil, about = false }

-- The screens step's rows: { label, about, get(), set(on) }. Each shows what it is now, the
-- chat keyboard On (Padline's suggestion); nothing is set until the step is left with Menu.
local CHAT_HOLD = { kind = "special", name = "CHAT" }
local function ChatOnView()
	local bind = ns.GetBind("", "view")
	return bind and bind.hold and bind.hold.kind == "special" and bind.hold.name == "CHAT" or false
end
local SCREENS = {
	{ "Bags made for the pad", "A grid of your items, the tooltip beside it, Sell Junk at a vendor.",
		function() return ns.db.bags.use end, function(on) ns.db.bags.use = on end },
	{ "Chat keyboard on {view} (held)", "A keyboard in the middle of the screen; hold {view} to open it. {view} then stops focusing the game's pop-ups.",
		ChatOnView, function(on)
			if on ~= ChatOnView() then
				ns.SetBind("", "view", "hold", on and CHAT_HOLD or nil)
			end
		end },
	{ "Nameplates for a controller", "Always shown, a size bigger, health as a number. Put Back on the Nameplates page undoes it.",
		function() return ns.db.nameplates.started end, function(on)
			if on then
				ns.StartNameplates(true)
			elseif ns.db.nameplates.started then
				ns.PutBackNameplates()
				ns.db.nameplates.started = false
			end
		end },
	{ "Quest marks on nameplates", "A skull and 5/12 on enemies your quests need.",
		function() return ns.db.questMarks.show end, function(on) ns.db.questMarks.show = on end },
	{ "Hold {l3} + {r3} to open Padline", "From anywhere, in a fight too.",
		function() return ns.db.holdToOpen end, function(on) ns.db.holdToOpen = on end },
}

local function TriggerHeld()
	local pad = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	local buttons = pad and pad.buttons or {}
	local function Index(key, fallback)
		local index = C_GamePad and C_GamePad.ButtonBindingToIndex and C_GamePad.ButtonBindingToIndex(key)
		return index and index + 1 or fallback
	end
	local lt, rt = buttons[Index("PADLTRIGGER", 7)], buttons[Index("PADRTRIGGER", 8)]
	return (lt and rt and "LTRT") or (lt and "LT") or (rt and "RT") or ""
end

local function Rings()
	local list = {}
	for _, id in ipairs(ns.RING_ORDER or {}) do
		local ring = ns.rings[id]
		if ring then
			local action = { kind = "ring", name = id }
			table.insert(list, { action = action, text = ns.ActionText(action), icon = UI.ActionIcon(action),
				sub = #ring.slices .. " in it" })
		end
	end
	return list
end

-- Where an action is now, for the lists: the buttons' pictures, or Not Bound (the word Binds uses).
local function WhereText(action)
	for _, layer in ipairs(ns.BIND_LAYERS) do
		for _, entry in ipairs(ns.SPOTS) do
			local combat = ns.CombatAction(layer, entry.spot)
			combat = combat and combat.kind == "action" and combat.shows or combat
			if combat and combat.kind == action.kind and (combat.id or combat.name) == (action.id or action.name) then
				return ns.BindKeys(layer, entry.spot)
			end
		end
	end
	return ns.GameText and ns.GameText("NOT_BOUND", "Not Bound") or "Not Bound"
end

---------------------------------------------------------------------------
-- The window

local function Line(parent, height)
	local line = CreateFrame("Frame", nil, parent)
	UI.Name(line, "setup.row")
	line:SetHeight(height)
	line.bg = UI.Fill(line:CreateTexture(nil, "BACKGROUND"), C.box)
	line.bg:SetAllPoints()
	line.edge = UI.Fill(line:CreateTexture(nil, "ARTWORK"), C.gold)
	line.edge:SetPoint("TOPLEFT")
	line.edge:SetPoint("BOTTOMLEFT")
	line.edge:SetWidth(3)
	line.icon = line:CreateTexture(nil, "ARTWORK")
	line.icon:SetSize(24, 24)
	line.icon:SetPoint("LEFT", 12, 0)
	line.label = UI.Text(line, "GameFontHighlight", C.text)
	line.label.keySize = 14
	line.label:SetJustifyH("LEFT")
	line.label:SetWordWrap(false)
	line.sub = UI.Text(line, "GameFontHighlightSmall", C.muted)
	line.sub.keySize = 12
	line.sub:SetJustifyH("LEFT")
	line.sub:SetWordWrap(false)
	line.value = UI.Text(line, "GameFontHighlight", C.text)
	line.value:SetPoint("RIGHT", -14, 0)
	line.value:SetJustifyH("RIGHT")
	line.value:SetWidth(200)
	line.value:SetWordWrap(false)
	return line
end

local function Make()
	frame = CreateFrame("Frame", nil, UIParent)
	UI.Name(frame, "setup")
	frame:SetSize(W, H)
	frame:SetPoint("TOP", 0, -60)
	frame:SetFrameStrata("DIALOG")
	frame:EnableMouse(true)
	frame:EnableGamePadButton(true)
	UI.Background(frame, C.window)
	frame:Hide()
	UI.AddRoot(frame, true)

	-- The steps across the top.
	frame.strip = CreateFrame("Frame", nil, frame)
	UI.Name(frame.strip, "setup.steps")
	frame.strip:SetPoint("TOPLEFT")
	frame.strip:SetPoint("TOPRIGHT")
	frame.strip:SetHeight(40)
	UI.Background(frame.strip, C.panel)
	UI.Line(frame.strip, "BOTTOM")
	frame.stepTexts = {}
	for index, name in ipairs(STEPS) do
		local text = UI.Text(frame.strip, "GameFontHighlightSmall", C.muted)
		text:SetPoint("LEFT", S.pad + (index - 1) * 150, 0)
		text:SetWidth(140)
		text:SetJustifyH("LEFT")
		text:SetWordWrap(false)
		text.name = name
		frame.stepTexts[index] = text
	end

	frame.title = UI.Text(frame, "GameFontNormalHuge", C.text)
	frame.title:SetPoint("TOPLEFT", S.pad, -58)
	frame.title:SetWidth(W - 2 * S.pad)
	frame.title:SetJustifyH("LEFT")
	frame.title:SetWordWrap(false)
	frame.sub = UI.Text(frame, "GameFontHighlight", C.muted)
	frame.sub:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -8)
	frame.sub:SetWidth(W - 2 * S.pad)
	frame.sub:SetJustifyH("LEFT")

	-- The spellbook's tabs for the first-spell step (the author, 10 Dec: every picker of actions has one
	-- row of tabs on L2 / R2; UI.ActionStrip over UI.ActionTabs); the rows sit under them then.
	frame.tabs = UI.ActionStrip(frame, W - 2 * S.pad, "setup.tabs")
	frame.tabs.frame:SetPoint("TOPLEFT", S.pad, -124)
	frame.tabs.frame:Hide()
	frame.rows = {}
	for index = 1, ROWS do
		frame.rows[index] = Line(frame, S.tallRow)
	end

	-- Chips: the controller's buttons (step 1) or the four sets (step 2).
	frame.chips = {}
	for index = 1, 8 do
		local chip = CreateFrame("Frame", nil, frame)
		UI.Name(chip, "setup.chip")
		chip:SetSize(index <= 4 and 190 or 90, 40)
		chip.bg = UI.Fill(chip:CreateTexture(nil, "BACKGROUND"), C.box)
		chip.bg:SetAllPoints()
		chip.text = UI.Text(chip, "GameFontHighlight", C.text)
		chip.text.keySize = 22
		chip.text:SetPoint("CENTER")
		chip.text:SetWidth((index <= 4 and 190 or 90) - 10)
		chip.text:SetWordWrap(false)
		frame.chips[index] = chip
	end

	frame.note = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	frame.note:SetPoint("BOTTOMLEFT", S.pad, S.hints + 14)
	frame.note:SetWidth(W - 2 * S.pad)
	frame.note:SetJustifyH("LEFT")

	-- What Is This? (Y): a box over the body.
	frame.aboutBox = CreateFrame("Frame", nil, frame)
	UI.Name(frame.aboutBox, "setup.about")
	frame.aboutBox:SetSize(520, 170)
	frame.aboutBox:SetPoint("CENTER", 0, -20)
	frame.aboutBox:SetFrameLevel(frame:GetFrameLevel() + 30)
	UI.Background(frame.aboutBox, C.panel)
	frame.aboutTitle = UI.Text(frame.aboutBox, "GameFontNormalLarge", C.text)
	frame.aboutTitle:SetPoint("TOPLEFT", 16, -14)
	frame.aboutText = UI.Text(frame.aboutBox, "GameFontHighlight", C.text)
	frame.aboutText:SetPoint("TOPLEFT", 16, -44)
	frame.aboutText:SetWidth(488)
	frame.aboutText:SetJustifyH("LEFT")
	frame.aboutBox:Hide()

	frame.hints = CreateFrame("Frame", nil, frame)
	UI.Name(frame.hints, "setup.hints")
	frame.hints:SetPoint("BOTTOMLEFT")
	frame.hints:SetPoint("BOTTOMRIGHT")
	frame.hints:SetHeight(S.hints)
	UI.Line(frame.hints, "TOP")
	frame.hintTexts = {}

	frame:SetScript("OnGamePadButtonDown", function(self, key)
		self:SetPropagateKeyboardInput(false)
		Setup.Pad(UI.KeySpot(key))
	end)
	frame:SetScript("OnGamePadButtonUp", function()
		if state.step == 2 then
			Setup.Refresh()
		end
	end)
	frame:EnableKeyboard(true)
	frame:SetScript("OnKeyDown", function(self, key)
		local escape = key == "ESCAPE"
		self:SetPropagateKeyboardInput(not escape)
		if escape then
			Setup.Finish()
		end
	end)
	frame:SetScript("OnShow", function()
		local scale = math.min(1, (UIParent:GetWidth() * 0.9) / W, (UIParent:GetHeight() * 0.8) / H)
		frame:SetScale(scale)
	end)
end

local ABOUT = {
	[1] = { "Your controller", "Padline shows every button the way your controller does: {bottom} is the bottom one of the four on yours. Binds are kept by where the button is, so changing this later keeps them all." },
	[2] = { "Four sets on the same buttons", "A controller has few buttons, so each one holds four actions: alone, with {lt} held, with {rt} held, and with both held. {lt} + {bottom} means hold {lt}, then press {bottom}." },
	[3] = { "Putting a spell on a button", "Pick a spell and press {bottom}, then the button it goes on. Hold {lt}, {rt}, {lb} or {rb} first for that set. Not sure yet? {rb} goes on. Keybindings, or the spellbook's own Bind, do this any time." },
	[4] = { "Rings", "A ring holds up to 12 actions on one button: hold it, point {rstick}, let go. The Rings page has them all, and lets you make your own." },
	[5] = { "Padline's screens", "Each is your choice; Off keeps the game's own. They can all be changed later under Interface." },
}

-- (The window's order, Back in the corner; Close is written in by each step.)
local function Hints(list)
	UI.DrawHints(frame.hints, frame.hintTexts, UI.OrderHints(list, true))
end

local function ShowRow(line, entry, selected)
	line:SetShown(entry ~= nil)
	if not entry then
		return
	end
	line.icon:SetShown(entry.icon ~= nil)
	if entry.icon then
		line.icon:SetTexture(entry.icon)
	end
	local x = entry.icon and 46 or 14
	line.label:ClearAllPoints()
	line.sub:ClearAllPoints()
	if entry.sub and entry.sub ~= "" then
		-- (By its middle: a label with a button's picture in it is taller than one without.)
		line.label:SetPoint("LEFT", line, "TOPLEFT", x, -13)
		line.sub:SetPoint("TOPLEFT", x, -25)
	else
		line.label:SetPoint("LEFT", x, 0)
	end
	line.label:SetWidth(W - 2 * S.pad - x - 230)
	line.sub:SetWidth(W - 2 * S.pad - x - 230)
	line.label:SetText(entry.label or "")
	line.sub:SetText(entry.sub or "")
	line.value:SetText(entry.value or "")
	line.edge:SetShown(selected)
	UI.Fill(line.bg, selected and C.selected or C.box)
end

-- The rows a step shows: { label, sub, value, icon }.
local function Entries()
	local step = state.step
	if step == 0 then
		return {
			{ label = "Show Me Around", sub = "Five short steps: your controller, the buttons, a first spell, rings, screens. Skip any of them.", value = "About 2 minutes" },
			{ label = "Just My Controller", sub = "Check the controller Padline found, then straight to the game.", value = "30 seconds" },
			{ label = "Skip Setup", sub = "Straight to the game. Everything stays as the game has it.", value = "Nothing changes" },
		}
	elseif step == 3 then
		local list = {}
		local tab = state.tabs and state.tabs[state.tabIndex]
		for _, entry in ipairs(tab and tab.entries or {}) do
			table.insert(list, { label = entry.text, icon = entry.icon, value = WhereText(entry.action), action = entry.action })
		end
		return list
	elseif step == 4 then
		local list = {}
		for _, entry in ipairs(Rings()) do
			table.insert(list, { label = entry.text, sub = entry.sub, icon = entry.icon, value = WhereText(entry.action), action = entry.action })
		end
		return list
	elseif step == 5 then
		local list = {}
		for index, screen in ipairs(SCREENS) do
			table.insert(list, { label = screen[1], sub = screen[2], value = state.screens[index] and "On" or "Off" })
		end
		return list
	elseif step == 6 then
		local list = {}
		for index, name in ipairs(STEPS) do
			table.insert(list, { label = name, sub = state.done[index] ~= "Skipped" and state.done[index] or nil,
				value = state.done[index] == "Skipped" and "Skipped" or (state.done[index] and "Done" or "Not done") })
		end
		return list
	end
	return {}
end

function Setup.Refresh()
	if not (frame and frame:IsShown()) then
		return
	end
	local step = state.step
	frame.strip:SetShown(step >= 1)
	for index, text in ipairs(frame.stepTexts) do
		-- (Plain words: the game's font has no tick mark, it drew a box, 8 Dec.)
		local mark = state.done[index] == "Skipped" and "  (skipped)" or state.done[index] and "  (done)" or ""
		text:SetText(index .. "  " .. text.name .. mark)
		local color = index == step and C.gold or state.done[index] == "Skipped" and C.muted
			or state.done[index] and C.green or C.muted
		text:SetTextColor(color[1], color[2], color[3], 1)
	end
	for _, chip in ipairs(frame.chips) do
		chip:Hide()
	end
	frame.note:SetText("")
	state.entries = Entries()
	-- (The list scrolls: the selected row stays in view.)
	state.top = state.top or 1
	if state.at < state.top then
		state.top = state.at
	elseif state.at > state.top + ROWS - 1 then
		state.top = state.at - ROWS + 1
	end
	local tabbed = step == 3
	local fit = tabbed and ROWS - 1 or ROWS
	local below = tabbed and 44 or 0
	for index, line in ipairs(frame.rows) do
		line:ClearAllPoints()
		line:SetPoint("TOPLEFT", S.pad, -128 - below - (index - 1) * 48)
		line:SetPoint("TOPRIGHT", -S.pad, -128 - below - (index - 1) * 48)
	end
	frame.tabs.frame:SetShown(tabbed)
	if tabbed then
		state.tabs = state.tabs or UI.ActionTabs()
		state.tabIndex = math.max(1, math.min(state.tabIndex or 1, #state.tabs))
		frame.tabs:Set(state.tabs, state.tabIndex, function(index)
			state.tabIndex, state.at, state.top = index, 1, 1
			Setup.Refresh()
		end)
	end
	if state.at > state.top + fit - 1 then
		state.top = state.at - fit + 1
	end
	local rowsShown = (step == 1 or step == 2) and 0 or fit
	frame.scroll = frame.scroll or UI.ScrollBar(frame.rows[1], frame.rows[ROWS])
	frame.scroll:ClearAllPoints()
	frame.scroll:SetPoint("TOPRIGHT", frame.rows[1], "TOPRIGHT", -3, 0)
	frame.scroll:SetPoint("BOTTOMRIGHT", frame.rows[fit], "BOTTOMRIGHT", -3, 0)
	frame.scroll:Set(state.top, fit, rowsShown > 0 and #state.entries or 0)
	for index, line in ipairs(frame.rows) do
		local n = state.top + index - 1
		ShowRow(line, index <= rowsShown and state.entries[n] or nil, n == state.at)
	end

	-- (A button pressed or a set held lights green: gold is focus only, redesign group 6.)
	local LIT = { C.green[1], C.green[2], C.green[3], 0.45 }
	local CLOSE, NEXT = { "menu", "Close" }, { "rb", step == 5 and "Finish" or "Next" }
	local WAITING = { { "dpad", "Any Button: Put It There" }, { "right", ns.GameText and ns.GameText("CANCEL", "Cancel") or "Cancel" } }
	if step == 0 then
		frame.title:SetText("Welcome to Padline")
		frame.sub:SetText("A short guide to your controller and Padline's screens. Padline changes nothing you don't pick here: until you change a button, every button does what the game's own controller mode does.")
		frame.note:SetText("Hold {l3} + {r3} for a second to open Padline from anywhere. Help › Run Setup Again brings this guide back.")
		Hints({ { "bottom", "Choose" }, { "dpad", "Move" }, CLOSE })
	elseif step == 1 then
		frame.title:SetText("Is this your controller?")
		frame.sub:SetText("Padline found " .. (ns.DeviceName() or "a controller") .. ". Button pictures everywhere follow it. Press these to check: each lights up.")
		local device = ns.DeviceType()
		for index, spot in ipairs(TRY_SPOTS) do
			local chip = frame.chips[index + 2]
			chip:ClearAllPoints()
			-- (Each chip sized here: chips 3 and 4 are 190 wide for step 2 and covered their
			-- neighbours, seen 8 Dec.)
			chip:SetSize(90, 40)
			chip.text:SetWidth(80)
			chip:SetPoint("TOPLEFT", S.pad + (index - 1) * 100, -150)
			chip.text:SetText("{" .. spot .. "}")
			UI.Fill(chip.bg, state.pressed[spot] and LIT or C.box)
			chip:Show()
		end
		local chip = frame.chips[1]
		chip:ClearAllPoints()
		chip:SetSize(190, 40)
		chip.text:SetWidth(180)
		chip:SetPoint("TOPLEFT", S.pad, -210)
		chip.text:SetText(ns.DEVICE_LABEL[device] or device)
		UI.Fill(chip.bg, C.selected)
		chip:Show()
		frame.note:SetText("Not right? {dpadlr} picks another: " .. table.concat((function()
			local names = {}
			for _, deviceType in ipairs(ns.DEVICE_TYPES) do table.insert(names, ns.DEVICE_LABEL[deviceType]) end
			return names
		end)(), ", ") .. ".")
		Hints({ { "bottom", "Looks Right" }, { "dpad", "Pick Another" }, { "right", "Back" }, { "top", "What Is This?" },
			NEXT, CLOSE })
	elseif step == 2 then
		frame.title:SetText("Four sets on the same buttons")
		frame.sub:SetText("Each button has four: alone, with {lt} held, with {rt} held, and with both. Try it: hold {lt}, then {rt}, then both. Your bar at the bottom of the screen changes with them; nothing is cast while the guide is open.")
		local held = TriggerHeld()
		for index, layer in ipairs(ns.LAYERS_ORDER) do
			local chip = frame.chips[index]
			chip:ClearAllPoints()
			chip:SetSize(190, 40)
			chip.text:SetWidth(180)
			chip:SetPoint("TOPLEFT", S.pad + (index - 1) * 200, -170)
			chip.text:SetText(ns.LayerHeld(layer))
			UI.Fill(chip.bg, held == layer and LIT or state.seen[layer] and C.selected or C.box)
			chip:Show()
		end
		frame.note:SetText("A button can also do something else Out of Combat, or open a ring when held: both optional, in Quick Bind's Choose Action.")
		Hints({ { "bottom", "Got It" }, { "right", "Back" }, { "top", "What Is This?" }, NEXT, CLOSE })
	elseif step == 3 then
		frame.title:SetText("Put a spell on a button?")
		frame.sub:SetText("Optional. Pick a spell, press {bottom}, then the button it goes on. {lt} / {rt}: the tab.")
		if state.waiting then
			frame.note:SetText("Press the button for " .. ns.ActionText(state.waiting) .. ". " .. UI.BIND_HOW)
			Hints(WAITING)
		else
			frame.note:SetText(state.done[3] and ("Done: " .. state.done[3] .. ". Another one, or {rb} for the next step.")
				or "Only that button changes; {bottom} {left} {top} {right} alone keep the game's Jump, Interact, Inspect and Back.")
			Hints({ { "bottom", "Put on a Button" }, { "dpad", "Move" }, { "ltrt", "Tab" }, { "right", "Back" },
				{ "top", "What Is This?" }, NEXT, CLOSE })
		end
	elseif step == 4 then
		frame.title:SetText("Rings: one button, up to 12 actions")
		frame.sub:SetText("Hold the button, point {rstick}, let go. Pick a ring, press {bottom}, then the button that opens it (hold {lt}, {rt}, {lb} or {rb} first for another set).")
		if state.waiting then
			frame.note:SetText("Press the button for " .. ns.ActionText(state.waiting) .. ". {right}: Cancel.")
			Hints(WAITING)
		else
			frame.note:SetText(state.done[4] and ("Done: " .. state.done[4] .. ". {rb} goes on.")
				or "That button then opens the ring instead of what it did before. {bottom} {left} {top} {right} alone stay the game's.")
			Hints({ { "bottom", "Put on a Button" }, { "dpad", "Move" }, { "right", "Back" }, { "top", "What Is This?" },
				NEXT, CLOSE })
		end
	elseif step == 5 then
		frame.title:SetText("Which of Padline's screens do you want?")
		frame.sub:SetText("Each one is your choice; Off keeps the game's own. Nothing changes until {rb} Finish. They can all be changed later under Interface.")
		Hints({ { "bottom", "On / Off" }, { "dpad", "Move" }, { "right", "Back" }, { "top", "What Is This?" }, NEXT, CLOSE })
	elseif step == 6 then
		frame.title:SetText("All set")
		frame.sub:SetText("Here's what changed. Everything else is as the game has it.")
		frame.note:SetText("Hold {l3} + {r3}: Padline. Keybindings: every button. Rings: all the rings. Help › Run Setup Again: this guide.")
		Hints({ { "bottom", "Play" }, { "right", "Back" }, CLOSE })
	end
	frame.aboutBox:SetShown(state.about and ABOUT[step] ~= nil)
	if state.about and ABOUT[step] then
		frame.aboutTitle:SetText(ABOUT[step][1])
		frame.aboutText:SetText(ABOUT[step][2])
	end
end

local function Go(step)
	state.step, state.at, state.top, state.waiting, state.about = step, 1, 1, nil, false
	if step == 3 then
		state.tabs, state.tabIndex = UI.ActionTabs(), 1
	end
	if step == 5 and not state.screens then
		state.screens = {}
		for index, screen in ipairs(SCREENS) do
			-- (The chat keyboard on {view} is no longer suggested On: a button Padline takes loses the
			-- game's own tap, and {view}'s is the game's "focus the pop-up" (TOGGLEUIFOCUS in
			-- blizzard_gamepad/bindings.xml). the author, 9 Dec, could no longer reach Release Spirit.)
			state.screens[index] = screen[3]() and true or false
		end
	end
	ns.Log("ui", "setup step %d", step)
	Setup.Refresh()
end

local function Next()
	if state.step == 1 and state.justController then
		Go(6)
	else
		Go(state.step + 1)
	end
end

local function Skip()
	if state.step >= 1 and state.step <= 5 and not state.done[state.step] then
		state.done[state.step] = "Skipped"
	end
	Next()
end

local function ApplyScreens()
	local on = {}
	for index, screen in ipairs(SCREENS) do
		screen[4](state.screens[index])
		if state.screens[index] then
			table.insert(on, (screen[1]:gsub(" .*", "")))
		end
	end
	state.done[5] = #on > 0 and ("On: " .. table.concat(on, ", ")) or "All off"
	ns.Send("SCREENS_CHANGED")
end

-- The guide's buttons (redesign group 6, the Style board): Options is Close on every step (it
-- leaves the guide; nothing that wasn't picked changes), Circle is Back (the step before), R1 is
-- Next along the steps at the top (an unfinished step is marked skipped; on Screens it is Finish,
-- which sets what was picked), Cross is the step's own action, Triangle What Is This? (the closed
-- list: On a guide step). Putting something on a button: Cross, then the button (hold a trigger
-- or shoulder first for that set), as Rings does; L2 / R2 step the spellbook's tabs.
function Setup.Pad(spot)
	local step = state.step
	ns.Log("input", "setup %s", spot)
	if state.waiting then
		if spot == "right" and UI.HeldLayer() == "" then
			state.waiting = nil
			UI.BindCancel()
		else
			-- (A shoulder by itself waits to be let go: held, it is its layer. UI.BindPress.)
			UI.BindPress(spot, function(layer, button)
				local action = state.waiting
				if not action or (layer == "" and ns.GAME_FACE and ns.GAME_FACE[button]) then
					return
				end
				ns.SetBind(layer, button, "combat", action)
				state.done[step] = ns.ActionText(action) .. " on " .. ns.BindKeys(layer, button)
				state.waiting = nil
				Setup.Refresh()
			end)
		end
		Setup.Refresh()
		return
	end
	if state.about then
		if spot == "top" or spot == "right" then
			state.about = false
		end
		Setup.Refresh()
		return
	end
	if spot == "menu" then
		Setup.Finish()
		return
	end
	if spot == "rb" and step >= 1 and step <= 5 then
		if step == 5 then
			ApplyScreens()
			Go(6)
		else
			Skip()
		end
		return
	end
	if spot == "top" and ABOUT[step] then
		state.about = true
		Setup.Refresh()
		return
	end
	local entries = state.entries or {}
	if spot == "up" or spot == "down" then
		if step == 0 or step >= 3 then
			state.at = math.max(1, math.min(#entries, state.at + (spot == "up" and -1 or 1)))
		end
	elseif step == 0 then
		if spot == "bottom" then
			if state.at == 3 then
				Setup.Finish()
				return
			end
			state.justController = state.at == 2
			Go(1)
			return
		end
	elseif spot == "right" and step >= 1 then
		Go(step == 6 and (state.justController and 1 or 5) or (step == 1 and 0) or step - 1)
		return
	elseif step == 1 then
		state.pressed[spot] = true
		if spot == "dleft" or spot == "dright" then
			local list = ns.DEVICE_TYPES
			local at = 1
			for index, deviceType in ipairs(list) do
				if deviceType == ns.DeviceType() then at = index end
			end
			ns.db.device = list[(at - 1 + (spot == "dleft" and -1 or 1)) % #list + 1]
			ns.Send("DEVICE_CHANGED")
		elseif spot == "bottom" then
			state.done[1] = "Controller: " .. ns.DEVICE_LABEL[ns.DeviceType()]
			Next()
			return
		end
	elseif step == 2 then
		if spot == "lt" or spot == "rt" then
			local held = TriggerHeld()
			state.seen[held ~= "" and held or (spot == "lt" and "LT" or "RT")] = true
			if state.seen.LT and state.seen.RT then
				state.done[2] = "Tried the four sets"
			end
		elseif spot == "bottom" then
			state.done[2] = state.done[2] or "Seen"
			Next()
			return
		end
	elseif step == 3 or step == 4 then
		if step == 3 and (spot == "lt" or spot == "rt") then
			state.tabIndex = (state.tabIndex - 1 + (spot == "lt" and -1 or 1)) % math.max(1, #state.tabs) + 1
			state.at, state.top = 1, 1
		elseif spot == "bottom" and entries[state.at] then
			state.waiting = entries[state.at].action
		end
	elseif step == 5 then
		if spot == "bottom" or spot == "dleft" or spot == "dright" then
			state.screens[state.at] = not state.screens[state.at]
		end
	elseif step == 6 then
		if spot == "bottom" then
			Setup.Finish()
			return
		end
	end
	Setup.Refresh()
end

-- Opens the guide on the welcome screen.
function Setup.Open()
	if ns.Asleep() then
		return
	end
	if InCombatLockdown() then
		ns.Print("Setup waits until the fight is over.")
		return
	end
	if not frame then
		Make()
	end
	if UI.window and UI.window:IsShown() then
		UI.window:Hide()
	end
	state.done, state.seen, state.pressed, state.screens, state.justController = {}, {}, {}, nil, false
	frame:Show()
	Go(0)
end

function Setup.Finish()
	ns.db.setupSeen = true
	if frame and frame:IsShown() then
		frame:Hide()
		ns.Log("ui", "setup closed at step %d", state.step)
	end
end

function Setup.Frame()
	return frame
end

function Setup.State()
	return state
end

ns.defaults.setupSeen = false

-- A fight closes the guide, so every button is the player's again at once.
ns.On("PLAYER_REGEN_DISABLED", function()
	if frame and frame:IsShown() then
		frame:Hide()
	end
end)

ns.Command("setup", function() Setup.Open() end, "the setup guide")
