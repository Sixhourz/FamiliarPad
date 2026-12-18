-- FamiliarPad is for the game's Gamepad mode (Options, Gamepad). With that off, FamiliarPad is off with no
-- exception (the author, 8 Dec; 14 Dec 9:14 AM CT "Everything off"): no bar, no buttons taken, no windows,
-- the game's own bags, Start menu, Game Menu and cast bar as the game has them, no setting of the game's
-- held. The game's own pad code goes by the same answer (InputUtil.IsGamepadUIEnabled,
-- blizzard_sharedxml/mainline/inpututil.lua) and works the same way: each part of it has a Setup, an Init
-- and an Uninit (InputUtil.RegisterGamepadSetup). This file is that for FamiliarPad: the owner.
--
-- Each file says which part it is, and listens, hooks and ticks through its part's doors, so a part that
-- is off hears nothing (the author, 14 Dec: structure, not an "is gamepad on?" check in every feature):
--
--   local part = ns.Part("AddonButtons")                    belongs to Gamepad mode (the default)
--   local part = ns.Part("Log", { always = "debug tool" })  runs in both modes (tests/verify.py ALWAYS_PARTS)
--   local part = ns.Part("X", { on = fn })                  also its own switch: on when Gamepad mode is on
--                                                           and fn() is true (an always part: fn alone)
--   local part = ns.Part("X", { fight = "sleep" })          also off for a fight, back on after it
--
--   part.On(event, fn), part.Listen(message, fn)   not delivered while the part is off
--   part.Hook(target, name, fn, where)             the hook's body is skipped while off
--   part.Hook("GlobalFunction", fn, where)
--   part.HookScript(frame, script, fn, where)
--   part.Command(word, fn, help)                   with Gamepad mode off, says so in one line instead
--   part.After(seconds, fn)                        dropped if the part is off when it comes due
--   part.Ticker(seconds, fn)                       cancelled at off, made again at on
--   part.on                                        the part's own state, for its own drawing code
--   part.Enable(), part.Disable()                  the file's own, optional; called by the owner only
--   part.Look()                                    asks its own switch again (after the setting changed)
--   part.Screen(spec)                              one screen of the part's that takes the pad (below)
--   part.Setup()                                   the file's own, optional: once in a session, out of a
--                                                  fight, right before the first Enable (secure buttons
--                                                  made on first use). In a fight it waits, and Enable and
--                                                  the tickers wait behind it; a part never on never runs it
--
-- The order (the game's Setup, Init, Uninit):
--   before login every part is off (but an always part) and hears nothing: the game sends some events before
--                PLAYER_LOGIN (EDIT_MODE_LAYOUTS_UPDATED, seen), and the mode isn't known yet
--   login, on    the owner looks first; every part's PLAYER_LOGIN handlers run; then Enable(), load order
--   login, off   parts are off before their PLAYER_LOGIN handlers (kept, not lost); then Disable() in
--                reverse order, so a setting held from the last session goes back (safe on a part that
--                never enabled)
--   off to on    the login's order, over the parts in load order: each missed PLAYER_LOGIN handler (once
--                ever), each missed PLAYER_ENTERING_WORLD handler (with the last arguments), then Enable().
--                No other event is replayed: a part that keeps a cache refreshes it in Enable().
--   first on in a fight  after a login with the mode off: the whole turn-on waits for the fight's end (the
--                parts' login handlers can't run in one); one line says so; off again first drops it
--   on to off    every part's on goes false at once (its doors stop), then Disable(), reverse load order
--   fights       Disable() does at once what the game allows and asks ns.WhenSafe for the rest; the owner
--                keeps no queue of its own
--   fight sleep  PLAYER_REGEN_DISABLED (before the lockdown): the part goes off at once (Disable may still
--                touch secure things, and must be safe if it can't). The fight's end: back on through the
--                queue (ns.SafeSlot, kind secure, the part's load-order slot), once, if still wanted.
--                A login in a fight (a /reload) starts it asleep.
--
-- Screens (the second build): a screen of FamiliarPad's that takes the pad is registered with its part,
-- and the owner does for every one what each did by itself:
--
--   local screen = part.Screen({ name = "Minimap Settings", Open = OpenNow, Close = CloseNow,
--       IsOpen = fn, fight = nil | "opens" | "stays", overWindow = nil | "hide" | "reopen", Reopen = fn,
--       Off = fn, Keep = fn })
--   screen.Open(...)     refused with Gamepad mode off (the one line), with the part's own switch off
--                        (spec.Off() says it, if the screen says anything), and in a fight with the game's
--                        red line (ns.RefuseInFight) unless fight is "opens" or "stays"; else spec.Open(...).
--                        overWindow "hide": FamiliarPad's window goes as the screen opens; "reopen": and
--                        spec.Reopen(why) brings it back after a close, unless why is "fight", "padoff",
--                        "off" or "quiet" (the screen's own close that leaves the window shut).
--   screen.Close(why)    spec.Close(why); why is "fight", "padoff" or the caller's own
--   screen.IsOpen()
--   screen.hidWindow     true while open if it hid FamiliarPad's window (a screen that brings it back itself)
--   screen.Keys(frame, button, spot, handler, skip)   every pad key is the screen's while frame shows
--                        (UI.PadKeys, called here only); the keys frame is hidden as a fight starts, also
--                        on a screen that stays
--   ns.ScreenOpen()      the open screen that has the pad (the newest), or nil
--   ns.ScreenIsOpen(name) whether that one screen is open (a file asking about another's screen)
--   ns.RefuseInFight()   true in a fight, with the game's own red line (ERR_NOT_IN_COMBAT); nothing queued
--
-- A fight starts (PLAYER_REGEN_DISABLED, before the lockdown): every open screen closes, but one whose fight
-- is "stays", or "opens" with spec.Keep() true. Its part goes off (Gamepad mode, its switch, a fight's
-- sleep): its open screens close first, in a fight too.
--
-- Every file is a part (or one of the two kept files, Core/Init.lua and Core/Log.lua, which load before the
-- owner): no file asks "is FamiliarPad on" by itself. ns.PadModeOn() is the one named read, for the parts
-- that run in both modes (the diagnostics), which must say which mode it is. ns.AfterLoad is not a door:
-- saved-settings defaults always run.

local _, ns = ...

local OFF_LINE = "FamiliarPad is off while the game's Gamepad mode is off."
local HOLD_LINE = "FamiliarPad comes on when the fight ends (In Combat)."

local parts = {} -- in load order
local screens = {} -- every part's screens, in the order made
local QUIET_CLOSE = { fight = true, padoff = true, off = true, quiet = true }
local openedCount = 0
local byName = {}
local padOn = false -- the game's Gamepad mode, as last looked (off until the login look: nothing of FamiliarPad runs before it)
local looked = false -- the login look is done: parts' own switches may be asked
local firstOnOwed = false -- the login was with the mode off, and no turn-on has run since
local holding = false -- that first on came in a fight and waits for its end (below, LookAgain)
-- What a refused open or /fpad word says while FamiliarPad is off: the mode, or the held first on.
local function SayOff()
	ns.Print(holding and HOLD_LINE or OFF_LINE)
end

local function PadModeOn()
	-- (Enable Gamepad off: the game takes nothing from the pad at all.)
	if C_GamePad and C_GamePad.IsEnabled and not C_GamePad.IsEnabled() then
		return false
	end
	local style, kinds = C_InputInterfaceStyle, Enum and Enum.InputDeviceInterfaceType
	if not (style and style.GetCurrentStyle and kinds) then
		return true
	end
	return style.GetCurrentStyle() == kinds.Gamepad
end

-- Whether a part should be on now.
local function Wanted(part)
	if not (part.always or padOn) then
		return false
	end
	if part.asleep then
		return false
	end
	if part.switch and looked then
		return part.switch() and true or false
	end
	return true
end

local function Call(part, what)
	local fn = part[what]
	if type(fn) == "function" then
		ns.RunHandler(part.name .. " " .. what, fn)
	end
end

-- The doors' bookkeeping for off to on.
local function ReplayLogin(part)
	for _, handler in ipairs(part.login) do
		if handler.missed then
			handler.missed = false
			ns.RunHandler(part.name .. " PLAYER_LOGIN", handler.fn, "PLAYER_LOGIN")
		end
	end
end
local function ReplayWorld(part)
	for _, handler in ipairs(part.world) do
		local args = handler.missed
		if args then
			handler.missed = nil
			ns.RunHandler(part.name .. " PLAYER_ENTERING_WORLD", handler.fn, "PLAYER_ENTERING_WORLD", unpack(args, 1, args.n))
		end
	end
end
local function StartTickers(part)
	for _, ticker in ipairs(part.tickers) do
		if not ticker.handle and not ticker.cancelled then
			ticker.handle = C_Timer.NewTicker(ticker.seconds, ticker.fn)
		end
	end
end
local function StopTickers(part)
	for _, ticker in ipairs(part.tickers) do
		if ticker.handle then
			ticker.handle:Cancel()
			ticker.handle = nil
		end
	end
end

-- A part comes on: its Setup first, once, out of a fight; then its tickers and Enable. In a fight the start
-- waits in the queue (asked again, the same name: it runs once); if the part is off by then, it waits for
-- its next on.
local function Begin(part)
	if type(part.Setup) == "function" and not part.made then
		local function Go()
			if not part.on or part.made then
				return
			end
			part.made = true
			Call(part, "Setup")
			StartTickers(part)
			Call(part, "Enable")
		end
		if InCombatLockdown() then
			ns.WhenSafe("part setup " .. part.name, Go, { kind = "secure" })
		else
			Go()
		end
		return
	end
	StartTickers(part)
	Call(part, "Enable")
end

-- (Each off ends a life of the part: a part.After from an earlier life is dropped.)
local function Stop(part)
	part.on = false
	part.life = part.life + 1
	StopTickers(part)
end

-- The open ones of a list of screens, the newest opened first (Edit Mode over the window, the name box
-- over the keyboard).
local function NewestFirst(list)
	local open = {}
	for _, screen in ipairs(list) do
		if screen.IsOpen() then
			table.insert(open, screen)
		end
	end
	table.sort(open, function(a, b) return a.at > b.at end)
	return open
end

-- A part going off: its open screens close first (in a fight too), the newest first, and their keys go.
local function CloseScreens(part, why)
	for _, screen in ipairs(NewestFirst(part.screens)) do
		screen.Close(why)
	end
	for _, screen in ipairs(part.screens) do
		if screen.keys and screen.keys:IsShown() then
			screen.keys:Hide()
		end
	end
end

local function Logged(part, on, why)
	if ns.Log then
		ns.Log("ui", "part %s %s (%s)", part.name, on and "on" or "off", why)
	end
end

local function NewPart(name, opts)
	assert(opts.fight == nil or opts.fight == "sleep", "ns.Part: fight is \"sleep\" or nil")
	-- (Off until the login look, but a part that runs in both modes: the game sends events before
	-- PLAYER_LOGIN, EDIT_MODE_LAYOUTS_UPDATED among them, and a part must not hear one before the mode is known.)
	local part = { name = name, on = opts.always ~= nil, always = opts.always, switch = opts.on, login = {}, world = {}, tickers = {},
		life = 1, sleeps = opts.fight == "sleep", asleep = false, screens = {} }
	if looked then
		part.on = Wanted(part) -- (one made after the login: as the mode is now)
	end

	function part.On(event, fn)
		fn = ns.Metered(name, fn) -- (its time under the part's name: /fpad perf, Core/Log.lua)
		-- (A login handler added after the login would never run, nor be replayed.)
		assert(not (looked and event == "PLAYER_LOGIN"), "part.On: PLAYER_LOGIN after the login")
		local handler = { fn = fn }
		if event == "PLAYER_LOGIN" then
			table.insert(part.login, handler)
		elseif event == "PLAYER_ENTERING_WORLD" then
			table.insert(part.world, handler)
		end
		ns.On(event, function(...)
			if part.on then
				return fn(...)
			end
			if event == "PLAYER_LOGIN" then
				handler.missed = true
			elseif event == "PLAYER_ENTERING_WORLD" then
				-- (The last arguments, but a true "first login" or "reload" seen while off stays true, so the
				-- replay still says it was the login.)
				local was, args = handler.missed, { n = select("#", ...) - 1, select(2, ...) }
				if was then
					args[1], args[2] = args[1] or was[1], args[2] or was[2]
					args.n = math.max(args.n, was.n)
				end
				handler.missed = args
			end
		end)
	end

	function part.Listen(message, fn)
		fn = ns.Metered(name, fn)
		ns.Listen(message, function(...)
			if part.on then
				return fn(...)
			end
		end)
	end

	local function Gate(fn)
		fn = ns.Metered(name, fn)
		return function(...)
			if part.on then
				return fn(...)
			end
		end
	end
	function part.Hook(target, name, fn, where)
		if type(target) == "string" then
			return ns.Hook(target, Gate(name), fn or target)
		end
		return ns.Hook(target, name, Gate(fn), where)
	end
	function part.HookScript(frame, script, fn, where)
		return ns.HookScript(frame, script, Gate(fn), where)
	end

	function part.Command(word, fn, help)
		ns.Command(word, function(...)
			if not (part.always or padOn) then
				SayOff()
				return
			end
			return fn(...)
		end, help)
	end

	function part.After(seconds, fn)
		fn = ns.Metered(name, fn)
		local life = part.life
		C_Timer.After(seconds, function()
			if part.on and part.life == life then
				fn()
			end
		end)
	end

	function part.Ticker(seconds, fn)
		fn = ns.Metered(name, fn)
		local ticker = { seconds = seconds, fn = fn }
		table.insert(part.tickers, ticker)
		-- (Before the login look, the login's Enable pass starts it.)
		if looked and part.on and (part.made or type(part.Setup) ~= "function") then
			ticker.handle = C_Timer.NewTicker(seconds, fn)
		end
		-- (Its own handle: Cancel stops it for good, at on again too.)
		return { Cancel = function()
			ticker.cancelled = true
			if ticker.handle then
				ticker.handle:Cancel()
				ticker.handle = nil
			end
			for i, entry in ipairs(part.tickers) do
				if entry == ticker then
					table.remove(part.tickers, i)
					break
				end
			end
		end }
	end

	function part.Screen(spec)
		assert(type(spec.name) == "string" and type(spec.Open) == "function" and type(spec.Close) == "function"
			and type(spec.IsOpen) == "function", "part.Screen: name, Open, Close, IsOpen")
		assert(spec.fight == nil or spec.fight == "opens" or spec.fight == "stays", "part.Screen: fight is \"opens\", \"stays\" or nil")
		assert(spec.overWindow == nil or spec.overWindow == "hide" or (spec.overWindow == "reopen" and type(spec.Reopen) == "function"),
			"part.Screen: overWindow is \"hide\", or \"reopen\" with a Reopen function")
		local screen = { name = spec.name, part = part, spec = spec, at = 0 }
		function screen.IsOpen()
			return spec.IsOpen() and true or false
		end
		function screen.Open(...)
			if not (part.always or padOn) then
				SayOff()
				return false
			end
			if not part.on then
				if spec.Off then
					spec.Off()
				end
				return false
			end
			if not spec.fight and ns.RefuseInFight() then
				return false
			end
			local wasOpen = spec.IsOpen()
			local opened = spec.Open(...)
			if opened ~= false and spec.IsOpen() and not wasOpen then
				openedCount = openedCount + 1
				screen.at = openedCount
				screen.hidWindow = nil
				local window = ns.UI and ns.UI.window
				if spec.overWindow and window and window:IsShown() then
					screen.hidWindow = true
					window:Hide() -- (one thing has the pad at a time)
				end
			end
			return opened
		end
		function screen.Close(why)
			if not spec.IsOpen() then
				return
			end
			ns.RunHandler(spec.name .. " close", spec.Close, why)
			if spec.IsOpen() then
				return -- (a Close that left it open: the window it hid stays owed, brought back by a later close)
			end
			local hid = screen.hidWindow
			screen.hidWindow = nil
			-- (The window it hid comes back, but not after a fight, Gamepad mode or the part going off,
			-- or a close the screen calls quiet.)
			if hid and spec.overWindow == "reopen" and not ns.QuietClose(why) then
				ns.RunHandler(spec.name .. " reopen", spec.Reopen, why)
			end
		end
		function screen.Keys(frame, button, spot, handler, skip)
			screen.keys = frame
			ns.UI.PadKeys(frame, button, spot, handler, skip)
		end
		table.insert(part.screens, screen)
		table.insert(screens, screen)
		return screen
	end

	function part.Look(why)
		local want = Wanted(part)
		if want == part.on then
			return
		end
		Logged(part, want, why or "its own switch")
		if want then
			part.on = true
			ReplayLogin(part)
			ReplayWorld(part)
			Begin(part)
		else
			Stop(part)
			CloseScreens(part, why == "a fight" and "fight" or "off")
			Call(part, "Disable")
		end
	end

	return part
end

function ns.Part(name, opts)
	assert(type(name) == "string" and not byName[name], "ns.Part: a new name for each part")
	local part = NewPart(name, opts or {})
	table.insert(parts, part)
	byName[name] = part
	if part.sleeps then
		-- (Its place at a fight's end is its file's place in the load order.)
		ns.SafeSlot("part " .. name .. " wakes", { kind = "secure", every = function()
			if part.asleep then
				part.asleep = false
				part.Look("the fight is over")
			end
		end })
	end
	return part
end
-- (For the tests and /fpad debug state: the parts in load order.)
function ns.Parts()
	return parts
end
function ns.PartNamed(name)
	return byName[name]
end

-- A close that leaves FamiliarPad's window shut and asks nothing more of the screen: a fight, Gamepad mode
-- or the part going off, or the screen's own quiet close. (One list: the owner's reopen and a screen's
-- own after-close ask it.)
function ns.QuietClose(why)
	return QUIET_CLOSE[why] == true
end

-- The open screen that has the pad (the newest opened), or nil.
function ns.ScreenOpen()
	local best
	for _, screen in ipairs(screens) do
		if screen.IsOpen() and (not best or screen.at > best.at) then
			best = screen
		end
	end
	return best
end
-- Whether one screen, by its name, is open ("Window", "Quick Bind", "Edit Mode", ...): a file asks the
-- owner, not the screen's own file.
function ns.ScreenIsOpen(name)
	for _, screen in ipairs(screens) do
		if screen.name == name then
			return screen.IsOpen()
		end
	end
	return false
end

function ns.Screens()
	return screens
end

-- In a fight: the game's own words in its red error line, and true; nothing is queued.
function ns.RefuseInFight()
	if not InCombatLockdown() then
		return false
	end
	local text = ERR_NOT_IN_COMBAT or "You can't do that while in combat"
	if UIErrorsFrame and UIErrorsFrame.AddMessage then
		UIErrorsFrame:AddMessage(text, 1, 0.1, 0.1, 1)
	end
	ns.Log("ui", "not opened: in a fight")
	return true
end

-- Gamepad mode changed: every part follows.
local function TurnOn()
	local changed = {}
	for _, part in ipairs(parts) do
		if not part.on and Wanted(part) then
			part.on = true
			table.insert(changed, part)
		end
	end
	for _, part in ipairs(changed) do
		ReplayLogin(part)
	end
	for _, part in ipairs(changed) do
		ReplayWorld(part)
	end
	for _, part in ipairs(changed) do
		Begin(part)
	end
end
local function TurnOff()
	local changed = {}
	for _, part in ipairs(parts) do
		if part.on and not Wanted(part) then
			Stop(part)
			table.insert(changed, part)
		end
	end
	-- (Every screen of theirs first, the newest opened first across the parts, then each Disable.)
	local open = {}
	for _, part in ipairs(changed) do
		for _, screen in ipairs(part.screens) do
			table.insert(open, screen)
		end
	end
	for _, screen in ipairs(NewestFirst(open)) do
		screen.Close("padoff")
	end
	for i = #changed, 1, -1 do
		CloseScreens(changed[i], "padoff")
		Call(changed[i], "Disable")
	end
end

-- The one named read of the mode, for a part that runs in both modes and must say which it is (the
-- diagnostics: /fpad check, the recorder). verify.py allows it nowhere else. (FamiliarPad's answer: false
-- while a first on waits for a fight's end, as nothing of it is on then.)
function ns.PadModeOn()
	return padOn
end

-- The first on after a login with Gamepad mode off, in a fight: the parts' login handlers are still owed
-- (Core/Press.lua's makes a state driver), and a fight forbids them. So the whole turn-on waits for the
-- fight's end: parts stay off, nothing is replayed, no Setup or Enable; then the usual order, if the mode
-- is still on. Mode off again first drops it; a /reload forgets it (a login in a fight is the login's own
-- order). Later ons in a fight go at once, as their login handlers ran.
local LookAgain
local function HoldEnds()
	holding = false
	LookAgain()
end

function LookAgain()
	-- (Before the login look the answer waits for it: a pad event can come first.)
	if not looked then
		return
	end
	local now = PadModeOn()
	if holding and not now then
		holding = false
		ns.Log("ui", "the game's Gamepad mode is off again in the fight: the held turn-on is dropped")
		return
	end
	if now and not padOn and firstOnOwed and InCombatLockdown() then
		if not holding then
			holding = true
			ns.Log("ui", "the game's Gamepad mode is on in a fight, the first since an off login: FamiliarPad waits for its end")
			ns.Print(HOLD_LINE)
			ns.WhenSafe("gamepad mode first on", HoldEnds, { kind = "secure" })
		end
		return
	end
	if now == padOn then
		return
	end
	padOn = now
	ns.Log("ui", "the game's Gamepad mode is %s: FamiliarPad is %s", now and "on" or "off", now and "on" or "off")
	if now then
		firstOnOwed = false
		TurnOn()
	else
		TurnOff()
	end
end

-- The login look: first in line among the parts (this file loads before them), so every part's login
-- handlers see the answer. Each part's own switch is asked here first (the saved settings are in).
ns.On("PLAYER_LOGIN", function()
	padOn = PadModeOn()
	looked = true
	local fight = InCombatLockdown()
	for _, part in ipairs(parts) do
		part.asleep = part.sleeps and fight
		part.on = Wanted(part)
	end
	firstOnOwed = not padOn
	holding = false
	ns.Log("ui", "login: the game's Gamepad mode is %s", padOn and "on" or "off")
end)
-- Last in line at login: each part on is enabled, each part off is put back as the game had it.
ns.On("ADDON_LOADED", function(_, name)
	if name ~= ns.name then
		return
	end
	ns.On("PLAYER_LOGIN", function()
		for _, part in ipairs(parts) do
			if part.on then
				Begin(part)
			end
		end
		for i = #parts, 1, -1 do
			if not parts[i].on then
				Call(parts[i], "Disable")
			end
		end
	end)
end)
-- A fight starts: each part that sleeps goes off at once (the event comes before the lockdown), in
-- reverse load order as Gamepad mode off does; they wake in load order (each one's queue slot).
ns.On("PLAYER_REGEN_DISABLED", function()
	-- Every open screen closes, the newest opened first, but one that stays; every screen's keys go.
	for _, screen in ipairs(NewestFirst(screens)) do
		local spec = screen.spec
		local stays = spec.fight == "stays" or (spec.fight == "opens" and spec.Keep and spec.Keep())
		if not stays then
			screen.Close("fight")
		end
	end
	for _, screen in ipairs(screens) do
		if screen.keys and screen.keys:IsShown() then
			screen.keys:Hide()
		end
	end
	for i = #parts, 1, -1 do
		local part = parts[i]
		if part.sleeps and not part.asleep then
			part.asleep = true
			part.Look("a fight")
		end
	end
end)
ns.On("PLAYER_ENTERING_WORLD", LookAgain)
ns.On("INPUT_DEVICE_INTERFACE_TRANSITION", LookAgain)
ns.On("GAME_PAD_ACTIVE_CHANGED", LookAgain)
ns.On("GAME_PAD_CONFIGS_CHANGED", LookAgain)
ns.On("CVAR_UPDATE", function(_, name)
	if name == "GamePadEnable" then
		LookAgain()
	end
end)
