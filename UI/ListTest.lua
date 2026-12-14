-- /fpad listtest: does a window of FamiliarPad's own join the game's window list ({lt} / {rt} between
-- windows) cleanly, and does a button inside the game's bag work in a fight? A probe the author asked for
-- (13 Dec), off until typed, out of a fight to start. Facts: docs/facts/window-list.md.
--
-- What it does, each step logged ("check" lines, kept with Debug off too) with what the game's controller
-- code keeps and whether each value is still the game's (Game.CleanReads):
--   1. A small test window of FamiliarPad's own shows; the frame after, it joins the list (Game.JoinList).
--      Its {right} closes it (its own SmartNavigationCloseHandler); the frame after it hides it leaves.
--      Focus moving in and out ({lt} / {rt}) and {bottom} on its buttons are logged.
--   2. A test tab button is made inside the game's bag (a child of it, the way FamiliarPad's bag dress is
--      made, while the bag is closed), so the game's cursor reaches it with the bag, in a fight too.
--      {bottom} on it logs whether it was in a fight. It stays until /reload.
--   3. As a fight starts the test window leaves the list (an add-on can't take one out in a fight), and
--      once in the fight the probe tries a join and logs whether the game refused it, as the files say.
--   4. In the fight, after the test window, Add-on Buttons opens and asks to join too (Box.FightTry), left
--      up if listed (its answers start "ab"). Out of a fight it never joins (the author, 14 Dec).
--   5. Every blocked or forbidden action while the probe runs is logged with the step before it.
--   6. Whether the window could move to the game's own cursor (the author, 14 Dec: L1 / R1 tabs, sections on
--      the rail): the window listens to the D-pad and lets each press go on to the game ("hear", "passon");
--      a Value row keeps the cursor on Left / Right (Game.HoldSideways) and changes its value itself
--      ("sideways"); Redraw, pressed three times: the pool's buttons, hidden at the join, take the first
--      row's place and FamiliarPad puts the cursor on one (Game.PointAt: "point", then "pool" when the D-pad
--      reaches the other); a button kept off the window until now is parented in and the map built again
--      (Game.Rescan: "rescan" when the D-pad reaches it); the first row back. Every button is made before
--      the join (the game's CreateFrame hook rescans a window a child is made in).
-- /fpad listtest taint: the same, plus one jump override given as a function on the window's first
-- button (the way the facts say taints), to show the reads catch it. /reload after that run.
-- /fpad listtest stop, or 5 minutes: the summary.

local _, ns = ...
local UI = ns.UI
local Game = ns.Game

local ListTest = {}
ns.ListTest = ListTest
local part = ns.Part("ListTest")

local RUN_FOR = 300
local window, tab, dimmed, holder
local run -- { started, step, blocked = { {text, step} }, tainted = { [name] = by }, before = { [name] = by }, fightTried }

local function Log(text, ...)
	ns.Log("check", "listtest: " .. text, ...)
end

-- The reads, as one line: how many, and which are not the game's.
local function Reads(step)
	local reads = Game.CleanReads()
	local bad = {}
	for _, read in ipairs(reads) do
		if not read.secure then
			table.insert(bad, ("%s (%s)"):format(read.name, tostring(read.by or "?")))
			if run and step ~= "before" then
				run.tainted[read.name] = run.tainted[read.name] or tostring(read.by or "?")
			elseif run then
				run.before[read.name] = tostring(read.by or "?")
			end
		end
	end
	Log("%s · %d values read, %s", step, #reads, #bad == 0 and "all the game's" or ("not the game's: " .. table.concat(bad, ", ")))
	return reads, bad
end
ListTest.Reads = Reads

local function Step(name)
	if run then
		run.step = name
	end
	Reads(name)
end
ListTest.Step = Step

-- The smoke test's answers, one per question, said as yes / no in the log and the summary.
local CHECKS = {
	{ "join", "a FamiliarPad window joins the list Out of Combat" },
	{ "focus", "the game's cursor reaches it" },
	{ "away", "{lt} / {rt} moves from it to a game window" },
	{ "back", "{lt} / {rt} comes back to it" },
	{ "button", "{bottom} presses its buttons" },
	{ "leave", "it leaves the list as it closes" },
	{ "fightjoin", "it joins the list In Combat" },
	{ "fightfocus", "the cursor reaches it In Combat" },
	{ "tab", "the bag's test tab is reached and pressed Out of Combat" },
	{ "fighttab", "the bag's test tab is reached and pressed In Combat" },
	{ "fightdim", "the tab dims the bag's items In Combat" },
	-- The window on the game's own cursor (the author, 14 Dec).
	{ "hear", "the window hears {up} {down} {dleft} {dright} while the game's cursor is on it" },
	{ "passon", "the game's cursor still moves after the window heard the press" },
	{ "sideways", "{dleft} / {dright} change the Value row and the cursor stays on it" },
	{ "point", "FamiliarPad puts the game's cursor on a button" },
	{ "pool", "the cursor reaches a button shown after the join" },
	{ "rescan", "after a rescan the cursor reaches a button parented in after the join" },
	-- Add-on Buttons (UI/AddonButtons.lua; the author, 14 Dec): opened by the probe in the fight, to ask
	-- whether the game now lets an add-on's window join in one (it didn't on 14 Dec).
	{ "abfightjoin", "Add-on Buttons joins the list In Combat" },
	{ "abclick", "{bottom} clicks an add-on's button in it In Combat" },
	{ "abfightfocus", "the cursor reaches it In Combat" },
	{ "abfightclose", "{right} closes it In Combat" },
	{ "abfightleave", "it leaves the list In Combat" },
}
function ListTest.Running()
	return run ~= nil
end
local function Answer(key, yes, detail)
	if not run then
		return
	end
	if run.answers[key] == nil or yes then
		run.answers[key] = yes
	end
	Log("%s %s%s", yes and "YES:" or "NO:", key, detail and (" · " .. detail) or "")
end
ListTest.Answer = Answer

local function Later(fn)
	part.After(0, fn)
end

local function MakeButton(parent, text, onClick)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(120, 26)
	UI.Background(button, UI.COLOR.panel)
	local label = UI.Text(button, "GameFontHighlight")
	label:SetPoint("CENTER")
	label:SetText(text)
	button.label = label
	button:SetScript("OnClick", onClick)
	return button
end

local function MakeWindow()
	window = CreateFrame("Frame", nil, UIParent)
	UI.Name(window, "listtest", "overlay")
	window:SetSize(340, 236)
	window:SetPoint("CENTER", UIParent, "CENTER", -380, 60)
	window:SetFrameStrata("DIALOG")
	UI.Background(window, UI.COLOR.window)
	UI.GameFrame(window)
	local title = UI.Text(window, "GameFontNormal", UI.COLOR.title)
	title:SetPoint("TOP", 0, -8)
	title:SetText("Window List Test")
	local hint = UI.Text(window, "GameFontHighlightSmall")
	hint:SetPoint("TOP", title, "BOTTOM", 0, -12)
	hint:SetWidth(270)
	hint:SetWidth(310)
	hint:SetText("{lt} {rt}: this window and the bag · {bottom}: a button · {dleft} {dright} on Value: change it · {bottom} on Redraw three times · {right}: close")
	window.buttons = {}
	for index = 1, 2 do
		local button = MakeButton(window, "Button " .. index, function()
			Step(("{bottom} on test button %d"):format(index))
			Answer("button", true)
		end)
		button:SetPoint("BOTTOM", window, "BOTTOM", index == 1 and -65 or 65, 112)
		window.buttons[index] = button
	end
	ListTest.MakeCursorRows()
	-- (Called by the game through securecallfunction: these run as FamiliarPad's and stop there.)
	window.FocusGamepad = function()
		Step("the game gave the test window the controller")
		local fight = InCombatLockdown()
		Answer(fight and "fightfocus" or "focus", true)
		if run and run.wentAway and not fight then
			Answer("back", true)
		end
	end
	window.UnfocusGamepad = function()
		Step("the controller left the test window")
		Later(function()
			local now = Game.Focused()
			if now and now ~= window and window:IsShown() and run then
				run.wentAway = true
				Answer("away", true, "to " .. tostring(Game.NameOf(now) or "a game window"))
			end
		end)
	end
	window.SmartNavigationCloseHandler = function()
		window:Hide()
		return true
	end
	window:SetScript("OnHide", function()
		Later(function()
			if Game.Listed(window) and not InCombatLockdown() then
				local left = Game.LeaveList(window)
				Step(left and "test window closed and off the list" or "test window closed, the game kept it listed")
				Answer("leave", left)
			end
		end)
	end)
	window:Hide()
end

-- The window on the game's own cursor (step 6). Each button says when the cursor comes onto it
-- (OnSmartNavSelect: the game calls it through securecallfunction, so it runs as FamiliarPad's).
local DPAD = { PADDUP = "up", PADDDOWN = "down", PADDLEFT = "dleft", PADDRIGHT = "dright" }
local SETTLE = 0.6 -- (the game moves its cursor as the D-pad comes up, smartnavigation.lua l.1593)
local function Label(button)
	if button and button.label then
		return button.label:GetText()
	end
	return button and "a game button" or "nothing"
end
ListTest.Label = Label

local function Selected(button)
	if not run then
		return
	end
	Log("the cursor is on %s", Label(button))
	local heard = run.heard
	if heard and heard.from ~= button and GetTime() - heard.at < 1.5 then
		Answer("passon", true, ("%s, %s to %s"):format(heard.key, Label(heard.from), Label(button)))
		if button == window.pool[2] then
			Answer("pool", true)
		elseif button == window.fresh then
			Answer("rescan", true)
		end
	end
end
ListTest.Selected = Selected

local function Heard(key)
	local spot = DPAD[key]
	if not (run and spot) then
		return
	end
	local on = Game.Pointed()
	run.heard = { key = spot, from = on, at = GetTime() }
	Answer("hear", true, ("{%s}, the cursor on %s"):format(spot, Label(on)))
	if on == window.value and (spot == "dleft" or spot == "dright") then
		window.number = window.number + (spot == "dleft" and -1 or 1)
		window.value.label:SetText(("Value: %d"):format(window.number))
		part.After(SETTLE, function()
			local now = Game.Pointed()
			Answer("sideways", now == window.value, ("value %d, the cursor on %s"):format(window.number, Label(now)))
		end)
	end
end
ListTest.Heard = Heard

local function Redraw()
	if InCombatLockdown() then
		Log("Redraw: not in a fight")
		return
	end
	local stage = window.stage
	if stage == 1 then
		for index = 1, 2 do
			window.buttons[index]:Hide()
			window.pool[index]:Show()
		end
		local asked = Game.PointAt(window, window.pool[1])
		Later(function()
			local now = Game.Pointed()
			Step(("Redraw 1: the pool's buttons shown, the cursor asked onto Pool 1 (%s), now on %s"):format(
				asked and "asked" or "the game has no way", Label(now)))
			Answer("point", now == window.pool[1])
		end)
		window.stage = 2
		window.redraw.label:SetText("Redraw 2")
	elseif stage == 2 then
		local fresh = window.fresh
		fresh:SetParent(window)
		fresh:ClearAllPoints()
		fresh:SetPoint("LEFT", window.redraw, "RIGHT", 16, 0)
		fresh:Show()
		local asked = Game.Rescan(window)
		Step(("Redraw 2: Added parented in, the map %s; {dright} from Redraw"):format(asked and "built again" or "not built again"))
		window.stage = 3
		window.redraw.label:SetText("Redraw 3")
	else
		for index = 1, 2 do
			window.pool[index]:Hide()
			window.buttons[index]:Show()
		end
		window.fresh:Hide()
		window.fresh:SetParent(holder)
		Step("Redraw 3: the first row back")
		window.stage = 1
		window.redraw.label:SetText("Redraw")
	end
end
ListTest.Redraw = Redraw

function ListTest.MakeCursorRows()
	window.number = 3
	window.stage = 1
	window.value = MakeButton(window, "Value: 3", function()
		Step("{bottom} on Value")
	end)
	window.value:SetSize(250, 26)
	window.value:SetPoint("BOTTOM", window, "BOTTOM", 0, 70)
	window.pool = {}
	for index = 1, 2 do
		local button = MakeButton(window, "Pool " .. index, function()
			Step(("{bottom} on Pool %d"):format(index))
		end)
		button:SetPoint("BOTTOM", window, "BOTTOM", index == 1 and -65 or 65, 112)
		button:Hide()
		window.pool[index] = button
	end
	window.redraw = MakeButton(window, "Redraw", Redraw)
	window.redraw:SetPoint("BOTTOM", window, "BOTTOM", -65, 22)
	-- (Kept off the window until Redraw 2: not in the map the game builds at the join.)
	holder = CreateFrame("Frame", nil, UIParent)
	holder:Hide()
	window.fresh = MakeButton(holder, "Added", function()
		Step("{bottom} on Added")
	end)
	for _, button in ipairs({ window.buttons[1], window.buttons[2], window.value, window.pool[1], window.pool[2],
		window.redraw, window.fresh }) do
		button.OnSmartNavSelect = Selected
	end
	-- The D-pad: heard here, then on to the game (the window never keeps a press).
	window:EnableGamePadButton(true)
	window:SetPropagateKeyboardInput(true)
	window:SetScript("OnGamePadButtonDown", function(_, key)
		Heard(key)
	end)
end

-- What a tab could do in a fight: dim the bag's cells outside its group, where they sit. Controller
-- Forever's way (facts only): an Alpha animation of FamiliarPad's own aimed at the cell (SetTarget),
-- nothing called or written on the cell. Out of a fight Immersion Mode does the same; whether it holds
-- on the bag's cells in a fight is what this step shows (each cell's IsProtected and alpha are logged).
local DIM, DIM_CELLS = 0.35, 6
local dims = {}
function ListTest.Dim(on, fight)
	local bag = Game.Bags()
	local items = bag and bag.Items
	if type(items) ~= "table" then
		Step("dim: the bag has no cells to dim")
		return
	end
	dimmed = on
	local said = {}
	for index = 1, math.min(DIM_CELLS, #items) do
		local cell = items[index]
		local fade = dims[index]
		if on then
			if not fade or fade.cell ~= cell then
				local group = tab:CreateAnimationGroup()
				local anim = group:CreateAnimation("Alpha")
				anim:SetTarget(cell)
				anim:SetFromAlpha(DIM)
				anim:SetToAlpha(DIM)
				anim:SetDuration(1)
				group:SetLooping("REPEAT")
				fade = { group = group, cell = cell }
				dims[index] = fade
			end
			fade.group:Play()
		elseif fade then
			fade.group:Stop()
		end
		table.insert(said, ("%s %s"):format(cell.IsProtected and cell:IsProtected() and "protected" or "plain", "cell"))
	end
	Later(function()
		local alphas = {}
		for index = 1, math.min(DIM_CELLS, #items) do
			table.insert(alphas, ("%.2f"):format(items[index]:GetAlpha() or 1))
		end
		Step(("dim %s (%s), %d cells (%s), alpha now %s"):format(on and "on" or "off", fight, #said,
			table.concat(said, ", "), table.concat(alphas, " ")))
		if on and InCombatLockdown() and #alphas > 0 then
			Answer("fightdim", tonumber(alphas[1]) < 0.9, "alpha " .. alphas[1])
		end
	end)
end

-- The test tab inside the game's bag: made while the bag is closed and out of a fight.
local function MakeTab()
	local bag = Game.Bags()
	if tab or not bag or Game.Shown(bag) or InCombatLockdown() then
		return tab ~= nil
	end
	tab = MakeButton(bag, "Test Tab", function()
		local fight = InCombatLockdown() and "In Combat" or "Out of Combat"
		Step(("{bottom} on the bag's test tab (%s)"):format(fight))
		Answer(InCombatLockdown() and "fighttab" or "tab", true)
		ListTest.Dim(not dimmed, fight)
	end)
	tab:SetSize(90, 22)
	tab:SetPoint("BOTTOMLEFT", bag, "TOPLEFT", 8, 2)
	return true
end

local function Join()
	window:Show()
	Later(function()
		if not window:IsShown() then
			return
		end
		local joined = Game.JoinList(window)
		Step(joined and "test window shown and on the list" or "test window shown, the game didn't list it")
		Answer("join", joined)
	end)
end

local function Summary()
	if not run then
		return
	end
	local tainted = {}
	for name, by in pairs(run.tainted) do
		if not run.before[name] then
			table.insert(tainted, ("%s (%s)"):format(name, by))
		end
	end
	table.sort(tainted)
	local before = 0
	for _ in pairs(run.before) do
		before = before + 1
	end
	Log("summary · values turned not the game's: %s · already not the game's before: %d · blocked actions: %d · join tried in a fight: %s",
		#tainted == 0 and "none" or table.concat(tainted, ", "), before, #run.blocked, run.fightTried or "not tried")
	for _, blocked in ipairs(run.blocked) do
		Log("blocked: %s, after: %s", blocked.text, blocked.step)
	end
	local yes, no, untried = 0, 0, 0
	for _, entry in ipairs(CHECKS) do
		local answer = run.answers[entry[1]]
		Log("answer · %s: %s", entry[2], answer == true and "YES" or answer == false and "NO" or "not tried")
		if answer == true then
			yes = yes + 1
		elseif answer == false then
			no = no + 1
		else
			untried = untried + 1
		end
	end
	ns.Print("listtest: done. %d yes, %d no, %d not tried. Values turned not the game's: %s. Blocked actions: %d.%s",
		yes, no, untried, #tainted == 0 and "none" or tostring(#tainted), #run.blocked, run.taint and " /reload now." or "")
	run = nil
	if window and window:IsShown() and not InCombatLockdown() then
		window:Hide()
	end
end
ListTest.Summary = Summary

-- A run is its screen (Core/Lifecycle.lua): refused with Gamepad mode off and in a fight (the game's red
-- line), and ended with Gamepad mode off. A fight doesn't end it: its fight step is the probe's own.
local screen
function ListTest.Start(kind)
	if kind == "stop" then
		Summary()
		return
	end
	return screen.Open(kind)
end
local function StartNow(kind)
	if not Game.FocusManager() then
		ns.Print("listtest: the game's controller interface isn't on.")
		return
	end
	if run then
		Summary()
	end
	run = { started = GetTime(), step = "start", blocked = {}, tainted = {}, before = {}, taint = kind == "taint", answers = {} }
	Log("start (%s)", run.taint and "with a function jump: the way that taints" or "clean")
	Reads("before")
	if not window then
		MakeWindow()
	end
	if run.taint then
		local set = Game.FunctionJump(window.buttons[1], function()
			return window.buttons[2]
		end)
		Step(set and "function jump set on test button 1" or "function jump: the game has no way to set one")
	end
	if not window.held then
		window.held = Game.HoldSideways(window.value)
	end
	Step(window.held and "Value holds the cursor on {dleft} / {dright}" or "Value: the game has no ignore-input override")
	local made = MakeTab()
	Log("bag test tab: %s", tab and "in the game's bag" or (made and "made" or "not made (close the bag and try again)"))
	Join()
	local this = run
	part.After(RUN_FOR, function()
		if run == this then
			Summary()
		end
	end)
	ns.Print("listtest: on for 5 minutes. Open the bag first; use {rt} / {lt} between it and the test window; {bottom} on a test button and on the bag's Test Tab; on Value press {dleft} and {dright}; press {bottom} on Redraw, then {dright}; Redraw again, then {dright} from Redraw onto Added; Redraw a third time; close the test window with {right}. Then start a fight: the test window tries to come back; use {lt} / {rt} and {bottom} on it if it does; open the bag, {bottom} on Test Tab, use a potion. /fpad listtest stop ends it.")
end

screen = part.Screen({ name = "List Test", Open = StartNow, Close = function() Summary() end,
	IsOpen = ListTest.Running, fight = "stays" })

part.Command("listtest", function(rest)
	ListTest.Start((rest or ""):lower())
end, "test a window of FamiliarPad's in the game's window list, and a tab in the game's bag (5 minutes)")

-- A fight: the test window leaves the list first (refused once the fight's lock is on), then the
-- probe tries one join in the fight and logs the game's answer.
local function LeaveForFight(why)
	if not (run and window) then
		return
	end
	if Game.Listed(window) then
		local left = Game.LeaveList(window)
		Step(("%s: test window %s"):format(why, left and "off the list" or "still listed"))
	end
	if window:IsShown() then
		window:Hide()
	end
end
part.On("ADDON_RESTRICTION_STATE_CHANGED", function(_, kind, state)
	local types, states = Enum and Enum.AddOnRestrictionType, Enum and Enum.AddOnRestrictionState
	if types and states and kind == types.Combat and state == states.Activating then
		LeaveForFight("the fight's lock coming")
	end
end)
-- After the fight: a join the game took in it leaves the list now (its OnHide), and a hidden window is
-- never left listed.
local function AfterFight()
	if window and Game.Listed(window) then
		if window:IsShown() then
			window:Hide()
		else
			Game.LeaveList(window)
		end
	end
	if run then
		Step("the fight is over")
	end
end
part.On("PLAYER_REGEN_DISABLED", function()
	LeaveForFight("a fight")
	if not (run and window) or run.fightTried then
		return
	end
	part.After(1, function()
		if not (run and InCombatLockdown()) or run.fightTried then
			return
		end
		ns.WhenSafe("listtest after the fight", AfterFight) -- (asked inside the fight's lock, so it waits)
		window:Show()
		local listed = Game.JoinList(window, true)
		run.fightTried = listed and "the game listed it" or "the game refused it"
		Step("join tried in a fight: " .. run.fightTried)
		Answer("fightjoin", listed)
		if not listed then
			window:Hide()
		end -- (listed: left up for the cursor and {lt} / {rt}; it leaves after the fight)
		-- Then Add-on Buttons: the same ask, for the box (its buttons are other add-ons' frames).
		part.After(2, function()
			local box = UI.AddonButtons
			if not (run and InCombatLockdown() and box and box.FightTry) then
				return
			end
			local boxListed = box.FightTry()
			Step(boxListed == nil and "Add-on Buttons not tried in the fight (Off, empty, or already open)"
				or ("Add-on Buttons join tried in a fight: " .. (boxListed and "the game listed it" or "the game refused it")))
		end)
	end)
end)
for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
	part.On(event, function(_, addon, call)
		if run then
			table.insert(run.blocked, { text = ("%s %s (%s)"):format(event == "ADDON_ACTION_BLOCKED" and "BLOCKED" or "FORBIDDEN",
				tostring(call), tostring(addon)), step = run.step })
		end
	end)
end
