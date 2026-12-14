-- First Steps (spec doc "Setup guide and First Steps"; boards SetupFlow and SetupFirstSteps; the author,
-- 12 Dec 1:08 AM CT: "build it as drawn"). Six things a new player must know, each done once in the
-- real game and ticked by itself: Sets, Interact and Bind on the setup guide's end strip (UI/Setup.lua;
-- Interact is shown there and ticked by Next, board InteractStep), then Target, Main Menu and
-- FamiliarPad on a plate at the top centre while playing (UI/FirstSteps.lua). Home keeps a row until they are done or hidden; Help shows them again.
--
-- One list, ns.FIRST_STEPS, feeds the strip, the plate, Home and Help (rule 9). Steps only watch:
-- nothing here binds, unbinds or changes a setting (promise 1). A step ticks only from the real
-- thing done (promise 3). They start only from the guide's end, Home's Try It or Help (promise 6).
-- Progress is per account (FamiliarPadDB.firstSteps); the Next chips are per character
-- (FamiliarPadCharDB.nextSeen).

local _, ns = ...
-- (The lifecycle: on with Gamepad mode: with it off, nothing done counts as a first step.)
local part = ns.Part("FirstSteps")

local FirstSteps = {}
ns.FirstSteps = FirstSteps

ns.defaults.firstSteps = {
	started = false, -- (the guide's end, Try It or Help started them)
	hidden = false, -- (Hide First Steps)
	done = {}, -- key -> true: ticked
	skipped = {}, -- key -> true: skipped, or moved on after five minutes (unticked, still on Home)
	at = nil, -- the step now
	shown = 0, -- seconds of play the step now has been shown
	lt = false, rt = false, -- (Sets: each trigger held once)
	allShown = false, -- (Home has shown "6 of 6 done" once; then the row is Next)
}
ns.charDefaults.nextSeen = {} -- key -> true: that Next chip was opened

FirstSteps.MOVE_ON = 300 -- (a step shown for five minutes of play with no tick moves on: promise 5)
FirstSteps.TICK_SHOW = 1.5 -- (a tick shows the step's name in green this long, then the next)

-- The button the game's Interact is on for this player: the Interact Prompt's button when it is on,
-- else the button whose bare set has the game's Interact, else the game's own place for it.
local function InteractSpot()
	local prompt = ns.db and ns.db.prompt
	if prompt and prompt.on and prompt.spot then
		return prompt.spot
	end
	for _, entry in ipairs(ns.SPOTS) do
		local bind = ns.CanBind("", entry.spot) and ns.GetBind("", entry.spot)
		local action = bind and bind.combat
		if action and (action.kind == "command" or action.kind == "game") and action.name == "INTERACTTARGET" then
			return entry.spot
		end
	end
	return "left"
end
FirstSteps.InteractSpot = InteractSpot

-- Where an action is now, in tokens ("{rb}", "{lt} + {bottom}", "Hold {left}"), from the player's own
-- binds (the author, 12 Dec: the plate showed {rb} / {lb} when his targeting was elsewhere). nil: on no button.
local function Where(action)
	local best
	for _, place in ipairs(ns.Places and ns.Places(action) or {}) do
		local rank = (place.which == "combat" and 1 or place.which == "idle" and 2 or 3) + (place.layer == "" and 0 or 3)
		if not best or rank < best.rank then
			best = { rank = rank, place = place }
		end
	end
	if not best then
		return nil
	end
	local keys = ns.BindKeys(best.place.layer, best.place.spot)
	return best.place.which == "hold" and ("Hold " .. keys) or keys
end
FirstSteps.Where = Where

local ENEMY = { kind = "command", name = "TARGETNEARESTENEMY" }
local FRIEND = { kind = "command", name = "TARGETNEARESTFRIEND" }
local OPEN = { kind = "special", name = "OPENPADLINE" }

local function TargetLine()
	if not (ns.OwnTargeting and ns.OwnTargeting()) then
		return "Hold {rb} or {lb}   {rstick} Pick   The game's targeting"
	end
	local parts = {}
	local enemy, friend = Where(ENEMY), Where(FRIEND)
	if enemy then table.insert(parts, enemy .. " Nearest Enemy") end
	if friend then table.insert(parts, friend .. " Nearest Friend") end
	if ns.AimTargeting and ns.AimTargeting() and ns.AimShoulder and (ns.AimShoulder("enemies") or ns.AimShoulder("friends")) then
		table.insert(parts, "Hold + {rstick} That Way")
	end
	if #parts == 0 then
		return "Not Bound: Keybindings › All Actions › Target Nearest Enemy"
	end
	return table.concat(parts, "   ")
end
FirstSteps.TargetLine = TargetLine

-- FamiliarPad's window: the hold of {l3} + {r3} (Help › Opening) and any button Open FamiliarPad is on.
local function OpenLine()
	local parts = {}
	if ns.db and ns.db.holdToOpen then
		table.insert(parts, "Hold {l3} + {r3} for 1 Second")
	end
	local bound = Where(OPEN)
	if bound then
		table.insert(parts, bound)
	end
	if #parts == 0 then
		return "Not Bound: Keybindings › All Actions › Open FamiliarPad"
	end
	return table.concat(parts, " or ") .. ": Open or Close"
end
FirstSteps.OpenLine = OpenLine

-- The six. key, name, line (what the strip or the plate says), plate (shown on the plate while
-- playing; else on the guide's strip).
ns.FIRST_STEPS = {
	{ key = "sets", name = "Sets", line = function() return "Hold {lt}, {rt} or both: the bar shows that set." end },
	-- (On the guide's strip since 12 Dec, after Sets: shown there, ticked by Next, no NPC to find. The
	-- author, 12 Dec 4:02 PM CT; board InteractStep. A real interaction still ticks it.)
	{ key = "interact", name = "Interact", line = function()
		return "{" .. InteractSpot() .. "} Talk, Loot, Open   In reach only"
	end },
	{ key = "bind", name = "Bind", line = function() return "Press one of them: it comes into your hand. Then put it back." end,
		-- (Home's tip line: the spellbook's way too, off the guide's strip since its redraw. Board BindFaceButtons.)
		tip = function() return "Any button, the face buttons too.   In the spellbook: {left} on a spell." end },
	{ key = "target", name = "Target", plate = true, line = TargetLine },
	{ key = "menu", name = "Main Menu", plate = true, line = function() return "{menu} Open   {rstick} Point   {bottom} Choose" end },
	{ key = "open", name = "FamiliarPad", plate = true, line = OpenLine },
}
local INDEX = {}
for index, step in ipairs(ns.FIRST_STEPS) do
	step.index = index
	INDEX[step.key] = step
end
function FirstSteps.Step(key)
	return INDEX[key]
end

local function Saved()
	ns.db.firstSteps = ns.db.firstSteps or {}
	local saved = ns.db.firstSteps
	saved.done = saved.done or {}
	saved.skipped = saved.skipped or {}
	return saved
end
FirstSteps.Saved = Saved

function FirstSteps.Count()
	local count = 0
	for _, step in ipairs(ns.FIRST_STEPS) do
		if Saved().done[step.key] then
			count = count + 1
		end
	end
	return count
end
function FirstSteps.AllDone()
	return FirstSteps.Count() == #ns.FIRST_STEPS
end

-- The first step neither done nor skipped, from a key on (or the start); nil when none is left.
local function FirstOpen(from)
	local saved = Saved()
	local start = from and INDEX[from] and INDEX[from].index or 1
	for index = start, #ns.FIRST_STEPS do
		local step = ns.FIRST_STEPS[index]
		if not saved.done[step.key] and not saved.skipped[step.key] then
			return step.key
		end
	end
	return nil
end

-- The step now, while they run (started, not hidden); nil otherwise.
function FirstSteps.Current()
	local saved = ns.db and ns.db.firstSteps
	if not (saved and saved.started and not saved.hidden) then
		return nil
	end
	return saved.at
end

local function Changed(why)
	ns.Log("ui", "first steps: %s · %d of 6 · now %s", why, FirstSteps.Count(), tostring(Saved().at))
	ns.Send("FIRST_STEPS_CHANGED", why)
end

local function MoveOn()
	local saved = Saved()
	saved.at = FirstOpen(saved.at) or FirstOpen()
	saved.shown = 0
end

-- Starts them (the guide's end, Help's Show Again): from the first not done, skips forgotten.
function FirstSteps.Start(key)
	local saved = Saved()
	saved.started, saved.hidden = true, false
	wipe(saved.skipped)
	saved.at = key and not saved.done[key] and key or FirstOpen()
	saved.shown = 0
	FirstSteps.justDone = nil
	Changed("start")
end

-- Home's Try It: that step now (done ones too, to see it again), the rest as they were.
function FirstSteps.Try(key)
	local saved = Saved()
	saved.started, saved.hidden = true, false
	saved.skipped[key] = nil
	saved.at = key
	saved.shown = 0
	FirstSteps.justDone = nil
	Changed("try " .. key)
end

-- A step done for real. Any step ticks once they run, not only the one shown.
function FirstSteps.Done(key)
	local saved = ns.db and ns.db.firstSteps
	if not (saved and saved.started and INDEX[key]) or saved.done[key] then
		return false
	end
	saved.done[key] = true
	saved.skipped[key] = nil
	if saved.at == key then
		FirstSteps.justDone = { key = key, at = GetTime() }
		MoveOn()
	end
	Changed("ticked " .. key)
	return true
end

-- The setup guide ends: First Steps go on with the first plate step neither done nor skipped
-- (the guide's own steps were each shown, ticked or skipped there).
function FirstSteps.ToPlate()
	local saved = Saved()
	saved.started, saved.hidden = true, false
	saved.at = nil
	for _, step in ipairs(ns.FIRST_STEPS) do
		if step.plate and not saved.done[step.key] and not saved.skipped[step.key] then
			saved.at = step.key
			break
		end
	end
	saved.shown = 0
	FirstSteps.justDone = nil
	Changed("to the plate")
end

-- Skipped: it stays unticked (Home still shows it) and the next comes.
function FirstSteps.Skip(key, why)
	local saved = Saved()
	key = key or saved.at
	if not key or saved.done[key] then
		return
	end
	saved.skipped[key] = true
	if saved.at == key then
		MoveOn()
	end
	Changed((why or "skipped") .. " " .. key)
end

-- Hide First Steps: they all end in one press (promise 4); Help brings them back.
function FirstSteps.Hide()
	Saved().hidden = true
	Changed("hidden")
end

-- Help's words for them: what they are, which are done and which is next.
function FirstSteps.About()
	local names, done, open = {}, {}, {}
	local saved = Saved()
	for _, step in ipairs(ns.FIRST_STEPS) do
		table.insert(names, step.name)
		table.insert(saved.done[step.key] and done or open, step.name)
	end
	local lines = { "Six things to try in the game: " .. table.concat(names, ", ") .. "." }
	if #done > 0 then
		table.insert(lines, "")
		table.insert(lines, "Done: " .. table.concat(done, ", ") .. ".")
	end
	if #open > 0 then
		table.insert(lines, (#done > 0 and "" or "\n") .. "Next: " .. open[1] .. ".")
	end
	return table.concat(lines, "\n")
end

-- Seconds of play with the step shown (the plate counts them): five minutes moves it on.
function FirstSteps.Played(seconds)
	local saved = Saved()
	if not FirstSteps.Current() then
		return
	end
	saved.shown = (saved.shown or 0) + seconds
	if saved.shown >= FirstSteps.MOVE_ON then
		FirstSteps.Skip(saved.at, "moved on")
	end
end

-- Sets: each trigger held once (the guide's strip tells it).
function FirstSteps.Trigger(spot)
	local saved = Saved()
	if spot == "lt" then saved.lt = true end
	if spot == "rt" then saved.rt = true end
	if saved.lt and saved.rt then
		FirstSteps.Done("sets")
	end
end

---------------------------------------------------------------------------
-- Next, for this character (after the six, or once hidden): only what fits it, each until opened.

local HEALERS = { PALADIN = true, PRIEST = true, DRUID = true, SHAMAN = true }
local function KnownSpell(id)
	if C_SpellBook and C_SpellBook.IsSpellKnown then
		return C_SpellBook.IsSpellKnown(id) == true
	end
	return IsSpellKnown and IsSpellKnown(id) == true or false
end
ns.NEXT_STEPS = {
	{ key = "healer", name = "Healer {dpad}", section = "Targeting", tab = "Healer {dpad}",
		about = "{dpad} picks a party member; heals go to the pick.",
		fits = function()
			local name, class = UnitClass("player")
			if HEALERS[class] and not (ns.HealerOn and ns.HealerOn()) then
				return (name or class) .. ": heals"
			end
		end },
	{ key = "ground", name = "Ground Spells", section = "Targeting", tab = "Ground Spells",
		about = "A ground spell goes down at the target or the crosshair, no circle to place.",
		fits = function()
			local known = {}
			for _, entry in ipairs(ns.GROUND_SPELLS or {}) do
				if KnownSpell(entry[1]) then
					table.insert(known, entry[2])
				end
				if #known == 2 then break end
			end
			return #known > 0 and table.concat(known, ", ") or nil
		end },
	{ key = "doubletap", name = "Double Tap", section = "Keybindings", tab = "Config",
		about = "Tap {lt} or {rt} twice and hold: two more sets.",
		fits = function()
			if not (ns.DoubleTapOn and ns.DoubleTapOn()) then
				return "Two more sets"
			end
		end },
}

-- The Next chips now: { step, why }, those not yet opened on this character that fit it.
function FirstSteps.NextChips()
	local list = {}
	local seen = ns.char and ns.char.nextSeen or {}
	for _, step in ipairs(ns.NEXT_STEPS) do
		local why = not seen[step.key] and step.fits()
		if why then
			table.insert(list, { step = step, why = why })
		end
	end
	return list
end

function FirstSteps.OpenNext(key)
	ns.char.nextSeen = ns.char.nextSeen or {}
	ns.char.nextSeen[key] = true
	ns.Log("ui", "first steps: next %s opened", key)
end

-- What Home's row is: "steps" (the six), "next", or nil (no row).
function FirstSteps.HomeRow()
	local saved = ns.db and ns.db.firstSteps
	if saved and saved.started and not saved.hidden and not (FirstSteps.AllDone() and saved.allShown) then
		return "steps"
	end
	if saved and (saved.started or saved.hidden) and #FirstSteps.NextChips() > 0 then
		return "next"
	end
	return nil
end

---------------------------------------------------------------------------
-- Watching for each real thing (promise 3). Nothing here acts on the press.

-- Target: a target taken while {lb} or {rb} was pressed or is held.
local shoulderAt
part.Listen("PRESS", function(_, layer, spot, down)
	if down and (spot == "lb" or spot == "rb") then
		shoulderAt = GetTime()
	end
end)
part.On("PLAYER_TARGET_CHANGED", function()
	if not FirstSteps.Current() or not UnitExists("target") then
		return
	end
	local held = ns.UI and ns.UI.PadHeld and (ns.UI.PadHeld("PADLSHOULDER", 5) or ns.UI.PadHeld("PADRSHOULDER", 6))
	if held or (shoulderAt and GetTime() - shoulderAt < 1.5) then
		FirstSteps.Done("target")
	end
end)

-- Interact: the game opens what only an interaction opens.
FirstSteps.INTERACT_EVENTS = { "GOSSIP_SHOW", "MERCHANT_SHOW", "LOOT_OPENED", "MAIL_SHOW", "QUEST_GREETING",
	"QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "TAXIMAP_OPENED", "TRAINER_SHOW", "BANKFRAME_OPENED" }
for _, event in ipairs(FirstSteps.INTERACT_EVENTS) do
	part.On(event, function()
		FirstSteps.Done("interact")
	end)
end

-- Main Menu: its ring opened (UI/Ring.lua says which ring opened).
part.Listen("RING_OPENED", function(_, id)
	if id == "mainmenu" then
		FirstSteps.Done("menu")
	end
end)

-- FamiliarPad: the window opened by holding {l3} + {r3} (UI/Shell.lua).
part.Listen("OPENED_BY_HOLD", function()
	FirstSteps.Done("open")
end)

-- Bind: a bind made out of the setup guide (Quick Bind, Choose Action, All Actions).
ns.AfterLoad(function()
	part.Hook(ns, "SetBind", function(layer, spot, which, action)
		local guide = ns.UI and ns.UI.Setup and ns.UI.Setup.Frame and ns.UI.Setup.Frame()
		if action and not (guide and guide:IsShown()) then
			FirstSteps.Done("bind")
		end
	end, "first steps bind")
end)

-- Quick Bind closed from the Bind step with nothing bound: Bind stays unticked and the next step
-- comes, unless the setup guide came back over it (Back to Setup: the guide shows Bind again).
ns.AfterLoad(function()
	local quick = ns.UI and ns.UI.QuickBind
	if quick and quick.Leave then
		part.Hook(quick, "Leave", function()
			local guide = ns.UI.Setup and ns.UI.Setup.Frame and ns.UI.Setup.Frame()
			if FirstSteps.Current() == "bind" and not (guide and guide:IsShown()) then
				FirstSteps.Skip("bind")
			end
		end, "first steps quick bind")
	end
end)
