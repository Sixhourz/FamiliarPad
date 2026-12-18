-- FamiliarPad's start: the namespace every file shares, saved settings and their defaults,
-- events, and /fpad. Every other file adds to ns; nothing else is global but FamiliarPadDB,
-- FamiliarPadCharDB, SLASH_FAMILIARPAD1 and SLASH_FAMILIARPAD2 (the tests fail on any other).

local addonName, ns = ...
ns.name = addonName
ns.UI = ns.UI or {}

-- The version the packager writes into the TOC; "dev" in a checkout.
function ns.Version()
	local version = C_AddOns and C_AddOns.GetAddOnMetadata(addonName, "Version") or nil
	if not version or version:find("@", 1, true) then
		return "dev"
	end
	return version
end

function ns.Print(text, ...)
	if select("#", ...) > 0 then
		text = text:format(...)
	end
	-- (Buttons named as tokens show as their pictures in chat too: Core/Devices.lua.)
	print("|cfff0b44cFamiliarPad|r: " .. (ns.Keys and ns.Keys(text, 16) or text))
end

-- Fills target with every default it lacks, tables inside tables too, so a saved file from
-- an older version gains new settings and keeps the player's own.
local function Fill(target, defaults)
	for key, value in pairs(defaults) do
		if type(value) == "table" then
			if type(target[key]) ~= "table" then
				target[key] = {}
			end
			Fill(target[key], value)
		elseif target[key] == nil then
			target[key] = value
		end
	end
	return target
end
ns.Fill = Fill

-- One of the game's own texts by its global name, or the fallback if the game hasn't it.
function ns.GameText(global, fallback)
	local text = global and _G[global]
	return type(text) == "string" and text ~= "" and text or fallback
end

-- WoW Forever runs on the modern client: many old game functions moved into C_ namespaces.
-- The old names (HasAction, GetActionCooldown, SendChatMessage...) exist only while the game
-- loads its "deprecation fallbacks" (Blizzard_Deprecated*, CVar loadDeprecationFallbacks, on by
-- default, "removed at the next expansion"), and some are gone already (PickupSpell,
-- PickupItem; GetActiveTalentGroup's fallback loads only for Classic and retail). ns.API calls
-- the new one, else the old. Looked up at each call, so a stand-in can change them.
local function Pick(space, name, old)
	return function(...)
		local namespace = _G[space]
		local fn = namespace and namespace[name] or (old and _G[old])
		if fn then
			return fn(...)
		end
	end
end
ns.API = {
	HasAction = Pick("C_ActionBar", "HasAction", "HasAction"),
	GetActionTexture = Pick("C_ActionBar", "GetActionTexture", "GetActionTexture"),
	IsUsableAction = Pick("C_ActionBar", "IsUsableAction", "IsUsableAction"),
	IsActionInRange = Pick("C_ActionBar", "IsActionInRange", "IsActionInRange"),
	PickupSpell = Pick("C_Spell", "PickupSpell", "PickupSpell"),
	PickupItem = Pick("C_Item", "PickupItem", "PickupItem"),
	SendChatMessage = Pick("C_ChatInfo", "SendChatMessage", "SendChatMessage"),
	GetActiveSpecGroup = Pick("C_SpecializationInfo", "GetActiveSpecGroup", "GetActiveTalentGroup"),
}
-- A value the game hides from add-ons for now (a "secret": some cooldowns, ranges and chat in
-- restricted fights): it can't be compared or tested, only skipped.
-- (Asked before anything else is done with the value: a hidden one may only be handed on.)
function ns.Secret(value)
	return issecretvalue ~= nil and issecretvalue(value) or false
end
-- Asks the game: ns.Ask("UnitGUID", "target"), ns.Ask("C_TooltipInfo.GetUnit", unit), or a function.
-- Every value it answers, each one it keeps secret as nil; nothing (nil) if there is no such function or
-- the call fails. The one door for anything about a unit other than the player, which the game can keep
-- secret, in a fight and in a dungeon out of one too (docs/facts/taint.md): the api check fails a direct
-- call of a function the game's API documentation marks (api_secret.txt).
function ns.Ask(name, ...)
	local fn = name
	if type(name) == "string" then
		fn = _G[name]
		local space, key = name:match("^([%w_]+)%.([%w_]+)$")
		if space then
			fn = type(_G[space]) == "table" and _G[space][key] or nil
		end
	end
	if type(fn) ~= "function" then
		return nil
	end
	local result = { pcall(fn, ...) }
	if not result[1] then
		return nil
	end
	local count = table.maxn(result)
	for index = 2, count do
		if ns.Secret(result[index]) then
			result[index] = nil
		end
	end
	return unpack(result, 2, count)
end

-- A unit's tooltip lines (C_TooltipInfo.GetUnit), each a copy without the fields the game keeps secret
-- (in a dungeon an enemy's QuestObjective "completed" and its words can be: the author's log, 18 Dec).
function ns.UnitTipLines(unit)
	local data = ns.Ask("C_TooltipInfo.GetUnit", unit)
	local out = {}
	if type(data) ~= "table" or type(data.lines) ~= "table" or ns.Secret(data.lines) then
		return out
	end
	for _, line in ipairs(data.lines) do
		if type(line) == "table" then
			local copy = {}
			for key, value in pairs(line) do
				if not ns.Secret(value) then
					copy[key] = value
				end
			end
			table.insert(out, copy)
		end
	end
	return out
end

-- The same values with each secret one as "(secret)", for text made from them: a line built from a
-- secret value is itself secret, and reading it back (a match, a gsub, a compare) is an error (the
-- author's logs, 18 Dec: the minimap pointer's tooltip "Iron Deposit" in the log, and a self-test
-- line at login, Core/Devices.lua "attempt to index local 'text' (a secret string value)").
function ns.Unsecret(...)
	local count = select("#", ...)
	local values = { ... }
	for index = 1, count do
		if ns.Secret(values[index]) then
			values[index] = "(secret)"
		end
	end
	return unpack(values, 1, count)
end

-- Account-wide settings. Files add their own defaults to ns.defaults before ADDON_LOADED.
ns.defaults = ns.defaults or {}
ns.charDefaults = ns.charDefaults or {}

-- Events: ns.On(event, fn) calls fn(event, ...) each time; several files may listen to one.
local listeners = {}
local events = CreateFrame("Frame")
-- FamiliarPad's own Lua error: counted, kept (the last one with Debug off too: /fpad check names it),
-- written to the debug log with its stack, and said once a session in chat. It is never handed to the
-- game's error window: one opened from FamiliarPad's code left the game's controller keys and its
-- BuffFrame tainted by FamiliarPad until a /reload (docs/facts/taint.md; Controller Forever stopped
-- doing it in 3.9.44 for the same reason). stack false: the error holds its stack already.
local said = false
function ns.ReportError(where, err, stack)
	if ns.CountError then
		ns.CountError(where, err)
	end
	if ns.Log then
		ns.Log("error", "%s: %s", where, tostring(err))
		if stack ~= false then
			ns.Log("error", ((debugstack and debugstack(3, 6, 0) or ""):gsub("\n", " | ")))
		end
	end
	if not said then
		said = true
		ns.Print("a Lua error was kept out of the game's error window, so the game's controller keys keep working. /fpad check names it.")
	end
end

-- (An error in one listener is reported, and the other listeners still run.)
local function Failed(what)
	return function(err)
		ns.ReportError(what, err)
		return err
	end
end
-- (Where there is no game to hand the error to, the tests, it is raised as before.)
local function Run(what, fn, ...)
	if geterrorhandler then
		xpcall(fn, Failed(what), ...)
	else
		fn(...)
	end
end
ns.RunHandler = Run
events:SetScript("OnEvent", function(_, event, ...)
	for _, fn in ipairs(listeners[event]) do
		Run(event, fn, event, ...)
	end
end)
function ns.On(event, fn)
	if not listeners[event] then
		listeners[event] = {}
		events:RegisterEvent(event)
	end
	table.insert(listeners[event], fn)
end

-- FamiliarPad's own messages between files (the game refuses names it doesn't know as events):
-- ns.Listen("BINDS_APPLIED", fn) and ns.Send("BINDS_APPLIED", ...).
local heard = {}
function ns.Listen(message, fn)
	heard[message] = heard[message] or {}
	table.insert(heard[message], fn)
end
function ns.Send(message, ...)
	for _, fn in ipairs(heard[message] or {}) do
		Run(message, fn, message, ...)
	end
end

ns.On("ADDON_LOADED", function(_, name)
	if name ~= addonName then
		return
	end
	local freshDB, freshChar = type(FamiliarPadDB) ~= "table", type(FamiliarPadCharDB) ~= "table"
	local db = freshDB and {} or FamiliarPadDB
	local char = freshChar and {} or FamiliarPadCharDB
	-- (The saved file's numbered steps first, then the defaults: Core/Upgrade.lua.)
	if ns.Upgrade then
		ns.Upgrade(db, char, freshDB, freshChar)
	end
	FamiliarPadDB = Fill(db, ns.defaults)
	FamiliarPadCharDB = Fill(char, ns.charDefaults)
	ns.db, ns.char = FamiliarPadDB, FamiliarPadCharDB
	ns.freshChar = freshChar -- (this character's first load with FamiliarPad: Core/Shared.lua)
	if ns.OnLoad then
		for _, fn in ipairs(ns.OnLoad) do
			fn()
		end
	end
end)

-- Whether FamiliarPad is on (the game's Gamepad mode) and the parts: Core/Lifecycle.lua.

-- Code to run once the saved settings are in: ns.AfterLoad(fn).
function ns.AfterLoad(fn)
	ns.OnLoad = ns.OnLoad or {}
	table.insert(ns.OnLoad, fn)
end

-- /fpad words: each first word is a command a file adds with ns.Command(word, fn, help).
local commands, order = {}, {}
function ns.Command(word, fn, help)
	if not commands[word] then
		table.insert(order, word)
	end
	commands[word] = { fn = fn, help = help }
end

ns.Command("version", function()
	ns.Print("version %s", ns.Version())
end, "the version you have")

SLASH_FAMILIARPAD1 = "/familiarpad"
SLASH_FAMILIARPAD2 = "/fpad"
SlashCmdList.FAMILIARPAD = function(text)
	local word, rest = (text or ""):match("^%s*(%S*)%s*(.-)%s*$")
	word = word:lower()
	local command = commands[word]
	if command then
		command.fn(rest)
		return
	end
	if word == "" and ns.UI.Toggle then
		ns.UI.Toggle()
		return
	end
	for _, name in ipairs(order) do
		ns.Print("/fpad %s: %s", name, commands[name].help)
	end
end

-- THE pictures for FamiliarPad's own places and tools (the author, 11 Dec 5:09 PM: the game's Start-wheel
-- pictures, "consistently ... across the board and all the wheels and just everywhere"; rule 9: one
-- list). One picture means one thing. The game's radial icons (blizzard_gamepadradial, atlas 4187 at
-- 1.60.1.71309) are drawn on a clear ground; the game's spell and item pictures are paintings on a
-- black square and showed as dark boxes bare on the rail (the author, 5:01 PM), so a place or a tool never
-- uses an Interface\Icons file (verify.py fails on one). Rings: FamiliarPad's own ring, drawn small.
ns.MENU_ICONS = {
	familiarpad = "gamepad-radial-icon-controllermap", -- FamiliarPad itself, and Home
	keybindings = "gamepad-radial-icon-editcrossbars-up", -- Keybindings, and Quick Bind
	rings = "Interface\\AddOns\\FamiliarPad\\Media\\Ring\\RingIcon",
	targeting = "gamepad-radial-icon-targeting-up",
	interface = "gamepad-radial-icon-gamemenu2", -- the gear
	editmode = "gamepad-radial-icon-editradials-up",
	camera = "gamepad-radial-icon-inspecthud-up", -- Camera and feel: the spyglass
	profiles = "gamepad-radial-icon-questlog-up", -- the book
	-- (Help keeps the question mark though the Main Menu's Game Menu slice is the same picture: the
	-- game's own there, and the two never show on one screen. The overseer's call, 12 Dec: leave it.)
	help = "gamepad-radial-icon-gamemenu", -- the question mark
	reload = "UI-RefreshButton", -- Reload UI: the game's gold round arrow (its own, the gear is Interface's)
	hidechat = "voicechat-icon-textchat-silenced", -- Hide Chat: the game's text chat bubble, crossed out
	immersion = "socialqueuing-icon-eye", -- Immersion Mode: the game's eye (the world, not the screen's parts)
}
