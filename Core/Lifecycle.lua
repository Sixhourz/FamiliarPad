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
--
-- The order (the game's Setup, Init, Uninit):
--   login, on    the owner looks first; every part's PLAYER_LOGIN handlers run; then Enable(), load order
--   login, off   parts are off before their PLAYER_LOGIN handlers (kept, not lost); then Disable() in
--                reverse order, so a setting held from the last session goes back (safe on a part that
--                never enabled)
--   off to on    three passes over the parts, load order: each missed PLAYER_LOGIN handler (once ever),
--                each missed PLAYER_ENTERING_WORLD handler (with the last arguments), then Enable(). No other
--                event is replayed: a part that keeps a cache refreshes it in Enable().
--   on to off    every part's on goes false at once (its doors stop), then Disable(), reverse load order
--   fights       Disable() does at once what the game allows and asks ns.WhenSafe for the rest; the owner
--                keeps no queue of its own
--
-- Files not moved yet still ask ns.Active() and hear ns.Listen("ACTIVE_CHANGED") as before (the lifecycle's
-- step 6 removes them). ns.AfterLoad is not a door: saved-settings defaults always run.

local _, ns = ...

local OFF_LINE = "FamiliarPad is off while the game's Gamepad mode is off."

local parts = {} -- in load order
local byName = {}
local padOn = true -- the game's Gamepad mode, as last looked (on until the login look, as before)
local looked = false -- the login look is done: parts' own switches may be asked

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

-- (Each off ends a life of the part: a part.After from an earlier life is dropped.)
local function Stop(part)
	part.on = false
	part.life = part.life + 1
	StopTickers(part)
end

local function Logged(part, on, why)
	if ns.Log then
		ns.Log("ui", "part %s %s (%s)", part.name, on and "on" or "off", why)
	end
end

local function NewPart(name, opts)
	local part = { name = name, on = true, always = opts.always, switch = opts.on, login = {}, world = {}, tickers = {},
		life = 1 }

	function part.On(event, fn)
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
		ns.Listen(message, function(...)
			if part.on then
				return fn(...)
			end
		end)
	end

	local function Gate(fn)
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
				ns.Print(OFF_LINE)
				return
			end
			return fn(...)
		end, help)
	end

	function part.After(seconds, fn)
		local life = part.life
		C_Timer.After(seconds, function()
			if part.on and part.life == life then
				fn()
			end
		end)
	end

	function part.Ticker(seconds, fn)
		local ticker = { seconds = seconds, fn = fn }
		table.insert(part.tickers, ticker)
		-- (Before the login look, the login's Enable pass starts it.)
		if looked and part.on then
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
			StartTickers(part)
			Call(part, "Enable")
		else
			Stop(part)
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
	return part
end
-- (For the tests and /fpad debug state: the parts in load order.)
function ns.Parts()
	return parts
end
function ns.PartNamed(name)
	return byName[name]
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
		StartTickers(part)
		Call(part, "Enable")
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
	for i = #changed, 1, -1 do
		Call(changed[i], "Disable")
	end
end

-- Files not moved yet: ns.Active(), ns.Asleep() and the ACTIVE_CHANGED message, as before.
function ns.Active()
	return padOn
end
function ns.Asleep()
	if padOn then
		return false
	end
	ns.Print(OFF_LINE)
	return true
end

local function LookAgain()
	-- (Before the login look the answer waits for it: a pad event can come first.)
	if not looked then
		return
	end
	local now = PadModeOn()
	if now == padOn then
		return
	end
	padOn = now
	ns.Log("ui", "the game's Gamepad mode is %s: FamiliarPad is %s", now and "on" or "off", now and "on" or "off")
	if now then
		ns.Send("ACTIVE_CHANGED", true)
		TurnOn()
	else
		TurnOff()
		ns.Send("ACTIVE_CHANGED", false)
	end
end

-- The login look: first in line among the parts (this file loads before them), so every part's login
-- handlers see the answer. Each part's own switch is asked here first (the saved settings are in).
ns.On("PLAYER_LOGIN", function()
	padOn = PadModeOn()
	looked = true
	for _, part in ipairs(parts) do
		part.on = Wanted(part)
	end
	ns.Log("ui", "login: the game's Gamepad mode is %s", padOn and "on" or "off")
	-- (Files not moved yet hear it as before: FamiliarPad counted as on until now.)
	if not padOn then
		ns.Send("ACTIVE_CHANGED", false)
	end
end)
-- Last in line at login: each part on is enabled, each part off is put back as the game had it.
ns.On("ADDON_LOADED", function(_, name)
	if name ~= ns.name then
		return
	end
	ns.On("PLAYER_LOGIN", function()
		for _, part in ipairs(parts) do
			if part.on then
				StartTickers(part)
				Call(part, "Enable")
			end
		end
		for i = #parts, 1, -1 do
			if not parts[i].on then
				Call(parts[i], "Disable")
			end
		end
	end)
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
