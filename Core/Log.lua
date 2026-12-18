-- Debug mode: one switch (Help › Debug, /fpad debug) that writes down what FamiliarPad sees,
-- decides and does at every layer, so a bug can be found from one file. Off, ns.Log returns
-- at once and keeps nothing.
--
-- Each line: seconds since login, the layer, and a short labelled text:
--   "  12.418 input   A down · Button · tap"
-- Layers: header, input, press, cast, bind, taint, ui, layout, speed, error. Each but header
-- and error can be turned off on its own (FamiliarPadDB.debug.layers). The in-game check's
-- results (layer "check") are kept even with Debug off: they are asked for.
--
-- The lines live in FamiliarPadDB.debug.lines (the newest 3,000, or as set), so they survive a reload or
-- a crash and the author can send the saved file. /fpad debug copy shows them in a box to copy, a page at a time.
-- Nothing personal is kept: no chat text, no other players' names.

local _, ns = ...

ns.LAYERS = { "input", "press", "cast", "bind", "taint", "ui", "layout", "speed" }
local ALWAYS = { header = true, error = true, state = true, game = true, ring = true, bar = true }
ns.LINES_KEPT = { 1000, 3000, 10000 }

ns.defaults.debug = {
	on = false,
	max = 3000, -- lines kept (Help › Debug › Lines Kept)
	taintLog = true, -- also turn on the game's own taint log (Logs\taint.log) while on
	showErrors = true, -- also show Lua errors on screen while on (the game's scriptErrors setting)
	layers = { input = true, press = true, cast = true, bind = true, taint = true, ui = true, layout = true, speed = true },
	lines = {},
}

local start = GetTime()
local function Settings()
	return ns.db and ns.db.debug
end

function ns.DebugOn()
	local settings = Settings()
	return settings ~= nil and settings.on
end

-- Whether lines of this layer are kept now.
function ns.Logging(layer)
	local settings = Settings()
	if (layer == "check" or layer == "selftest") and settings then
		return true
	end
	if not (settings and settings.on) then
		return false
	end
	return ALWAYS[layer] or settings.layers[layer] == true
end

-- Adds a line: ns.Log("input", "%s down · %s", button, layer). Formats only when kept.
-- A repeat folds (the author's 12 Dec 6:39 PM file: GatherMate2's taint spam, 1,371 BLOCKED and 678 error-window
-- lines, pushed his whole test past the 3,000 kept): a line of the game's, taint or error layers whose layer and
-- text equal one of the last FOLD_BACK lines bumps a count on that line, " [x35, last 276.517]", instead of
-- adding one. The first occurrence's own words and time stay as they were; ns.LogCount reads the count.
local FOLD = { taint = true, error = true, game = true }
local FOLD_BACK = 12
local recent = {} -- the newest lines that can fold: { at = index, key, head, line, count }

-- How many times a kept line happened, and its words without the count.
function ns.LogCount(line)
	line = tostring(line)
	local head, count = line:match("^(.-) %[x(%d+), last [%-%d%.]+%]$")
	if head then
		return tonumber(count), head
	end
	return 1, line
end

-- A value the game keeps secret is written as "(secret)": a line built from one is itself secret, and
-- reading it back (/fpad check, the copy box) is an error (the author's log, 18 Dec: the minimap
-- pointer's tooltip "Iron Deposit" made /fpad check's "the log" fail with "attempt to index a
-- secret string value").
local function Unsecret(...)
	local count = select("#", ...)
	local values = { ... }
	for index = 1, count do
		if ns.Secret(values[index]) then
			values[index] = "(secret)"
		end
	end
	return unpack(values, 1, count)
end

-- Adds a line: ns.Log("input", "%s down · %s", button, layer). Formats only when kept.
function ns.Log(layer, text, ...)
	if not ns.Logging(layer) then
		return
	end
	if select("#", ...) > 0 then
		text = text:format(Unsecret(...))
	end
	local lines = Settings().lines
	local now = GetTime() - start
	local key = FOLD[layer] and (layer .. "\0" .. text)
	if key then
		for index = #recent, 1, -1 do
			local entry = recent[index]
			if entry.key == key and lines[entry.at] == entry.line then
				entry.count = entry.count + 1
				entry.line = ("%s [x%d, last %.3f]"):format(entry.head, entry.count, now)
				lines[entry.at] = entry.line
				return
			end
		end
	end
	local line = ("%8.3f %-7s %s"):format(now, layer, text)
	table.insert(lines, line)
	if key then
		table.insert(recent, { at = #lines, key = key, head = line, line = line, count = 1 })
	end
	local extra = #lines - (Settings().max or 3000)
	if extra > 0 then
		for _ = 1, extra do
			table.remove(lines, 1)
		end
	end
	-- (Only the last FOLD_BACK lines fold: older entries go, and every entry moves with the lines trimmed.)
	local oldest = #lines - FOLD_BACK + 1
	for index = #recent, 1, -1 do
		local entry = recent[index]
		entry.at = entry.at - math.max(extra, 0)
		if entry.at < oldest then
			table.remove(recent, index)
		end
	end
end

-- The header: what FamiliarPad is and where, so a log read later says what it ran on.
function ns.Header()
	local version, build, _, interface = GetBuildInfo()
	local width, height = GetPhysicalScreenSize()
	local scale = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
	local device = ns.DeviceName and ns.DeviceName() or "?"
	return ("FamiliarPad %s · game %s.%s · %s · %s · %dx%d @%.2f"):format(ns.Version(), version, build, interface,
		device, width, height, scale)
end

-- Other add-ons turned on, Controller Forever first and flagged: two controller add-ons
-- fight over the pad's buttons.
function ns.OtherAddons()
	local names, rival = {}, nil
	local count = C_AddOns and C_AddOns.GetNumAddOns and C_AddOns.GetNumAddOns() or 0
	for index = 1, count do
		local name = C_AddOns.GetAddOnInfo(index)
		if name and name ~= ns.name and C_AddOns.IsAddOnLoaded(index) then
			if name:lower():find("controllerforever", 1, true) then
				rival = name
			else
				table.insert(names, name)
			end
		end
	end
	table.sort(names)
	local text = "Addons: " .. (#names > 0 and table.concat(names, ", ") or "none")
	return text .. (rival and (" · " .. rival .. " ON (fights over the pad)") or "")
end

-- Turns debug mode on or off. On writes the header lines and turns on the game's taint log.
function ns.SetDebug(on)
	local settings = Settings()
	settings.on = on and true or false
	if settings.on then
		ns.Log("header", ns.Header())
		ns.Log("header", ns.OtherAddons())
		if settings.taintLog and SetCVar then
			settings.taintLogBefore = settings.taintLogBefore or (GetCVar and GetCVar("taintLog")) or "0"
			SetCVar("taintLog", "1")
		end
		if settings.showErrors and SetCVar then
			settings.errorsBefore = settings.errorsBefore or (GetCVar and GetCVar("scriptErrors")) or "0"
			SetCVar("scriptErrors", "1")
		end
	else
		if settings.taintLogBefore and SetCVar then
			SetCVar("taintLog", settings.taintLogBefore)
			settings.taintLogBefore = nil
		end
		if settings.errorsBefore and SetCVar then
			SetCVar("scriptErrors", settings.errorsBefore)
			settings.errorsBefore = nil
		end
	end
	if ns.Record then
		ns.Record(settings.on)
		ns.LogState("Debug turned on")
	end
	if ns.MeterLook then
		ns.MeterLook() -- (Debug off: the parts' handlers stop timing themselves at once)
	end
end

function ns.ClearLog()
	wipe(Settings().lines)
	wipe(recent)
end

-- The lines of this session only: each line starts with the seconds since this login or reload,
-- so going back from the newest, the first line timed later than the one after it is an older
-- session's. (The saved lines outlive a reload; /fpad check counts only what happened since.)
function ns.SessionLines(lines)
	lines = lines or (Settings() and Settings().lines) or {}
	local first, later = 1, math.huge
	for index = #lines, 1, -1 do
		local at = not ns.Secret(lines[index]) and tonumber(tostring(lines[index]):match("^%s*(%-?[%d%.]+)"))
		if at then
			if at > later + 0.001 then
				first = index + 1
				break
			end
			later = at
		end
	end
	local list = {}
	for index = first, #lines do
		-- (A secret line, kept before "(secret)" was written for one, can't be read: left out.)
		if not ns.Secret(lines[index]) then
			table.insert(list, lines[index])
		end
	end
	return list
end

function ns.LogText()
	return table.concat(Settings().lines, "\n")
end

-- The log as pages for the copy box (the author, 16 Dec: /fpad debug copy opened an empty box). His saved file held
-- the full 3,000 lines, 325 KB, all handed to the box as one text, and the game drew none of it: the same as the
-- check's report, 11 KB, which drew nothing in the box 8 to 11 Dec. Hitlist's box, which draws in the game, gets
-- at most 500 lines. So the box gets one page: the newest lines first, at most LOG_PAGE_LINES lines and
-- LOG_PAGE_LETTERS letters, and the pad pages back to older ones. Each page starts with what FamiliarPad ran on,
-- so any page sent alone says it. An empty log (Debug never on) runs the check first, whose results are kept
-- with Debug off, so the box always holds something worth sending (docs/facts/recorder.md, "The copy box").
ns.LOG_PAGE_LINES = 150
ns.LOG_PAGE_LETTERS = 8000

function ns.LogPages()
	local lines = Settings().lines
	if #lines == 0 and ns.CheckReport then
		pcall(ns.CheckReport)
	end
	local head = {
		ns.Header(),
		ns.OtherAddons(),
		("Debug: %s · lines kept: %d"):format(ns.DebugOn() and "On" or "Off", #lines),
	}
	if not ns.DebugOn() then
		table.insert(head, "To record everything: /fpad debug, play until it goes wrong, then /fpad debug copy.")
	end
	local pages, last = {}, #lines
	while last >= 1 do
		local first, letters = last, #lines[last] + 1
		while first > 1 and last - first + 1 < ns.LOG_PAGE_LINES and letters + #lines[first - 1] + 1 <= ns.LOG_PAGE_LETTERS do
			first = first - 1
			letters = letters + #lines[first] + 1
		end
		table.insert(pages, { first = first, last = last })
		last = first - 1
	end
	local out = {}
	for index, range in ipairs(pages) do
		local page = {}
		for _, line in ipairs(head) do
			table.insert(page, line)
		end
		table.insert(page, ("Lines %d to %d of %d (page %d of %d%s)"):format(range.first, range.last, #lines, index,
			#pages, index == 1 and ", the newest" or ""))
		table.insert(page, "")
		for at = range.first, range.last do
			table.insert(page, lines[at])
		end
		out[index] = table.concat(page, "\n")
	end
	if #out == 0 then
		table.insert(head, "The log is empty.")
		out[1] = table.concat(head, "\n")
	end
	return out
end

-- /fpad debug copy and Help › Debug › Copy Log: the newest page in the copy box.
function ns.ShowLog()
	if ns.UI.ShowPages then
		return ns.UI.ShowPages("FamiliarPad debug log", ns.LogPages(),
			"Selected: copy with Ctrl+C (Steam Deck: the Steam keyboard's copy). The whole log: the saved file.")
	end
	ns.Print("%d lines kept, in FamiliarPadDB.debug.lines", #Settings().lines)
end

-- What went wrong since login or /reload, counted with Debug off too (the login self-test,
-- Core/SelfTest.lua, reads it): FamiliarPad's own Lua errors, and the actions the game refused,
-- by the add-on it blames. Two numbers and a short table; nothing else is kept.
local trouble = { errors = 0, refused = {} }
function ns.CountError()
	trouble.errors = trouble.errors + 1
end
function ns.Trouble()
	return trouble
end

-- Blocked and forbidden actions: the game names the add-on and what it called.
for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
	ns.On(event, function(name, addon, call)
		addon = tostring(addon)
		trouble.refused[addon] = (trouble.refused[addon] or 0) + 1
		ns.Log("taint", "%s %s (%s)", name == "ADDON_ACTION_BLOCKED" and "BLOCKED" or "FORBIDDEN", tostring(call),
			tostring(addon))
	end)
end

-- FamiliarPad's own errors: a handler wrapped with ns.Safe(fn, where) logs the error and its stack
-- and passes it on to the game as before.
function ns.Safe(fn, where)
	return function(...)
		local results = { xpcall(fn, function(err)
			ns.CountError()
			ns.Log("error", "%s: %s", where or "?", tostring(err))
			ns.Log("error", (debugstack and debugstack(2, 6, 0) or ""):gsub("\n", " | "))
			return err
		end, ...) }
		if not results[1] then
			error(results[2], 0)
		end
		return unpack(results, 2)
	end
end

-- A hook on the game's own code (the author's run, 11 Dec 9:28 PM: an error in FamiliarPad's post-hook on
-- the game's bag stopped the game's own code that called it, on every bag open). The error never
-- reaches the game's code: it is logged with its stack and shown on the next frame, out of the
-- game's call. Controller Forever wraps every hook on the game's bags in pcall for the same reason
-- (its Skins.lua, applyBags). verify.py fails a hooksecurefunc anywhere else.
function ns.Guarded(fn, where)
	local function Stack(e)
		return tostring(e) .. " | " .. ((debugstack and debugstack(2, 6, 0) or ""):gsub("\n", " | "))
	end
	return function(...)
		-- (The arguments through a closure: Lua 5.1's own xpcall passes none.)
		local count, args = select("#", ...), { ... }
		local ok, err = xpcall(function() return fn(unpack(args, 1, count)) end, Stack)
		if not ok then
			ns.CountError()
			ns.Log("error", "%s (a hook on the game's code; kept out of it): %s", where or "?", err)
			if geterrorhandler and C_Timer and C_Timer.After then
				C_Timer.After(0, function() geterrorhandler()(err) end)
			else
				error(err, 0) -- (the tests: no error handler to show it)
			end
		end
	end
end

-- hooksecurefunc, guarded: ns.Hook(table, "Method", fn) or ns.Hook("GlobalFunction", fn).
function ns.Hook(target, name, fn, where)
	if type(target) == "string" then
		return hooksecurefunc(target, ns.Guarded(name, fn or target))
	end
	return hooksecurefunc(target, name, ns.Guarded(fn, where or name))
end

-- HookScript on one of the game's frames, guarded.
function ns.HookScript(frame, script, fn, where)
	return frame:HookScript(script, ns.Guarded(fn, where or script))
end

ns.AfterLoad(function()
	if ns.DebugOn() then
		ns.Log("header", ns.Header())
		ns.Log("header", ns.OtherAddons())
	end
end)

ns.Command("debug", function(rest)
	rest = rest:lower()
	if rest == "copy" then
		ns.ShowLog()
	elseif rest == "state" then
		ns.LogState("asked for")
		ns.Print(ns.DebugOn() and "state written to the log" or "debug is off: turn it on first (/fpad debug)")
	elseif rest == "clear" then
		ns.ClearLog()
		ns.Print("log cleared")
	elseif rest == "layout" then
		if ns.UI.DebugLayout then
			ns.UI.DebugLayout()
		end
	else
		ns.SetDebug(not ns.DebugOn())
		if ns.DebugOn() then
			ns.Print("debug on: recording everything. Play until it goes wrong, then /reload and send the file WTF\\Account\\<your account>\\SavedVariables\\FamiliarPad.lua")
		else
			ns.Print("debug off (%d lines kept)", #Settings().lines)
		end
	end
end, "debug on or off; debug state, debug copy, debug clear, debug layout")

-- How long one step took, for a log read later (held list item 21, the author 11 Dec: opening FamiliarPad
-- and binding from All Actions hitched, and the log couldn't say which step). ns.Timed(label, fn,
-- ...) runs fn and, with Debug on, writes "speed  <label> 12.3 ms" when it took 2 ms or more.
ns.SLOW_MS = 2
function ns.Timed(label, fn, ...)
	if not (ns.Logging("speed") and debugprofilestop) then
		return fn(...)
	end
	-- The Lua memory before and after (KB, collectgarbage "count"): a step that got slower with the same work
	-- (the 7:54 PM file, 12 Dec: re-binds 15 ms early, 31 ms later) shows here whether Lua's collector ran
	-- inside it (memory after lower than before) or the time went elsewhere (docs/facts/recorder.md).
	local before = collectgarbage("count")
	local start = debugprofilestop()
	local results = { pcall(fn, ...) }
	local took = debugprofilestop() - start
	local after = collectgarbage("count")
	if took >= ns.SLOW_MS then
		ns.Log("speed", "%s %.1f ms · Lua memory %.0f KB -> %.0f KB", type(label) == "function" and label() or
			tostring(label), took, before, after)
	end
	if not results[1] then
		error(results[2], 0)
	end
	return unpack(results, 2)
end

-- The parts' own share (/fpad perf): the game's profiler says what FamiliarPad costs a frame, not which
-- part of it. With Debug's speed layer on, every handler a part runs through its doors (Core/Lifecycle.lua)
-- and every OnUpdate a file sets itself (ns.Metered) is timed under its part's name; ns.SpeedParts says
-- which parts took the time since it last looked. With the layer off a handler costs one test of a flag.
local meterOn, meter, worst, meterFrames, meterSince = false, {}, {}, 0, nil
local function Metering()
	meterOn = debugprofilestop ~= nil and ns.Logging("speed")
	if not meterOn then
		meterFrames, meterSince = 0, nil
		wipe(meter)
		wipe(worst)
	end
	return meterOn
end
ns.MeterLook = Metering
local function Spent(name, start, ...)
	local took = debugprofilestop() - start
	meter[name] = (meter[name] or 0) + took
	if took > (worst[name] or 0) then
		worst[name] = took
	end
	return ...
end
function ns.Metered(name, fn)
	return function(...)
		if not meterOn then
			return fn(...)
		end
		return Spent(name, debugprofilestop(), fn(...))
	end
end
-- Each frame while Debug is on (the recorder's OnUpdate calls it, Core/Record.lua): the frames counted, so a
-- share is ms a frame as the game's profiler says it; the speed layer looked at once a second; and every
-- PARTS_EVERY seconds the shares logged, so a test needs no /fpad perf at the right moment.
local PARTS_EVERY = 30
local lookIn = 0
function ns.MeterFrame(elapsed)
	lookIn = lookIn - (elapsed or 0)
	if lookIn <= 0 then
		lookIn = 1
		if Metering() and meterSince and GetTime() - meterSince >= PARTS_EVERY then
			ns.Log("speed", "%s", ns.SpeedParts())
		end
	end
	if meterOn then
		meterFrames = meterFrames + 1
		meterSince = meterSince or GetTime()
	end
end

-- "FamiliarPad's parts over 12 s, ms a frame: Bar 0.40, HideChat 0.21, ... (all parts 0.70) · longest
-- once: Window 14.2 ms, ..." (the most first; the second list is the slowest single run of each, what makes
-- a frame over 5 ms), then the count starts again. Nil while the speed layer is off or nothing ran yet.
function ns.SpeedParts(count)
	if not Metering() or meterFrames == 0 then
		return nil
	end
	local list = {}
	for name, ms in pairs(meter) do
		table.insert(list, { name = name, ms = ms / meterFrames })
	end
	table.sort(list, function(a, b) return a.ms > b.ms end)
	local parts, total = {}, 0
	for index, entry in ipairs(list) do
		total = total + entry.ms
		if index <= (count or 6) then
			table.insert(parts, ("%s %.2f"):format(entry.name, entry.ms))
		end
	end
	local slow = {}
	for name, ms in pairs(worst) do
		if ms >= 1 then
			table.insert(slow, { name = name, ms = ms })
		end
	end
	table.sort(slow, function(a, b) return a.ms > b.ms end)
	local longest = {}
	for index = 1, math.min(#slow, count or 6) do
		table.insert(longest, ("%s %.1f ms"):format(slow[index].name, slow[index].ms))
	end
	local line = ("FamiliarPad's parts over %.0f s, ms a frame: %s (all parts %.2f) · longest once: %s"):format(
		GetTime() - (meterSince or GetTime()), #parts > 0 and table.concat(parts, ", ") or "none ran", total,
		#longest > 0 and table.concat(longest, ", ") or "none over 1 ms")
	meterFrames, meterSince = 0, nil
	wipe(meter)
	wipe(worst)
	return line
end

-- /fpad perf: what FamiliarPad costs, from the game's own add-on profiler (C_AddOnProfiler).
function ns.SpeedReport()
	local profiler, metrics = C_AddOnProfiler, Enum and Enum.AddOnProfilerMetric
	local own = ns.SpeedParts()
	own = own or "FamiliarPad's parts: turn on Debug's speed layer, play a minute, then /fpad perf again"
	if not (profiler and profiler.GetAddOnMetric and metrics) then
		return { "The game's add-on profiler isn't available.", own }
	end
	local function Metric(name)
		local ok, value = pcall(profiler.GetAddOnMetric, ns.name, metrics[name])
		return ok and value or nil
	end
	local lines = { ("FamiliarPad %s, the game's add-on profiler:"):format(ns.Version()) }
	for _, entry in ipairs({ { "RecentAverageTime", "Recent average: %.3f ms a frame" },
		{ "SessionAverageTime", "Since login: %.3f ms a frame" }, { "PeakTime", "Peak: %.2f ms" },
		{ "CountTimeOver5Ms", "Frames over 5 ms: %d" } }) do
		local value = Metric(entry[1])
		if value then
			table.insert(lines, entry[2]:format(value))
		end
	end
	local top = ns.SpeedTop()
	if top then
		table.insert(lines, top)
	end
	table.insert(lines, own)
	ns.Log("speed", table.concat(lines, " · "))
	return lines
end

-- Which add-ons cost the most a frame just now, from the same profiler (GetTopKAddOnsForMetric): so a
-- slow moment is put on the add-on that made it, not guessed (the author, 16 Dec: the bag felt late as
-- the pointer moved, and every item tooltip add-on runs as the pointer lands on a cell). Nil if the game
-- can't say.
function ns.SpeedTop(count)
	local profiler, metrics = C_AddOnProfiler, Enum and Enum.AddOnProfilerMetric
	if not (profiler and profiler.GetTopKAddOnsForMetric and metrics and metrics.RecentAverageTime) then
		return nil
	end
	local ok, list = pcall(profiler.GetTopKAddOnsForMetric, metrics.RecentAverageTime, count or 5)
	if not ok or type(list) ~= "table" or #list == 0 then
		return nil
	end
	local parts = {}
	for _, entry in ipairs(list) do
		local value = type(entry) == "table" and tonumber(entry.metricValue)
		if value then
			table.insert(parts, ("%s %.2f"):format(tostring(entry.addOnName), value))
		end
	end
	if #parts == 0 then
		return nil
	end
	local okAll, all = pcall(profiler.GetOverallMetric or function() end, metrics.RecentAverageTime)
	local whole = okAll and tonumber(all) and (" (all add-ons %.2f)"):format(all) or ""
	return ("Most time now, ms a frame: %s%s"):format(table.concat(parts, ", "), whole)
end

ns.Command("perf", function()
	for _, line in ipairs(ns.SpeedReport()) do
		ns.Print(line)
	end
end, "what FamiliarPad costs a frame, from the game's profiler")
