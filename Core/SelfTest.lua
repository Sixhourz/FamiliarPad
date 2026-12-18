-- The self-test at login (the restructure's step A3, project plan "FamiliarPad restructure", 12 Dec).
-- With the developer switch on (FamiliarPadDB.dev.selftest, off by default; /fpad dev), the automatic
-- half of /fpad check runs 3 s after login or a /reload, out of a fight, and writes a block of
-- "selftest" lines to the log (kept with Debug off, as the check's are): PASS or FAIL per check, INFO
-- for a plain fact, then the count. A thread reads the block from the saved file; nothing is copied
-- by hand.
--
-- Checks: what ns.CheckGame finds (the game's controller code from Game/CONTRACT.lua, the game's
-- pictures, the game's functions, ...), FamiliarPad's own Lua errors and the actions the game refused
-- naming FamiliarPad since login (ns.Trouble, Core/Log.lua), and the size of a fixed list of strings in
-- each font FamiliarPad's window uses (for the twin's text sizes, plan promise 9).
--
-- Switched off it does nothing at login: one look at the switch. It only reads: it shows, hides and
-- walks none of the game's frames; its one font string is on its own frame, which is never shown.

local _, ns = ...

local part = ns.Part("SelfTest", { always = "a diagnostic: the self-test at login, in both modes" })

-- (Other files keep their own developer switches here too: Core/KeyOwner.lua's keyOwner.)
ns.defaults.dev = ns.defaults.dev or {}
ns.defaults.dev.selftest = false

local DELAY = 3

-- The fonts FamiliarPad's window uses, and the strings measured in each (the game's own words).
ns.SELFTEST_FONTS = { "GameFontNormalHuge", "GameFontNormalLarge", "GameFontNormal", "GameFontHighlight",
	"GameFontNormalSmall", "GameFontHighlightSmall" }
ns.SELFTEST_STRINGS = { "Main Menu", "Keybindings", "Not Bound", "Out of Combat", "Edit Mode" }

local function On()
	return ns.db and type(ns.db.dev) == "table" and ns.db.dev.selftest == true
end

local measure
local function Measure(font, text)
	if not measure then
		local holder = CreateFrame("Frame")
		holder:Hide()
		measure = holder:CreateFontString(nil, "ARTWORK")
	end
	measure:SetFontObject(font)
	measure:SetText(text)
	return measure:GetStringWidth(), measure:GetStringHeight()
end

-- The block, as lines { mark, text }: mark is "PASS", "FAIL" or "INFO".
function ns.SelfTestLines()
	local out = {}
	local function Add(ok, text, ...)
		local mark = ok == true and "PASS" or ok == false and "FAIL" or "INFO"
		table.insert(out, { mark = mark, text = ns.KeyNames(text:format(ns.Unsecret(...))) })
	end
	local ok, lines = pcall(ns.CheckGame)
	if ok then
		for _, line in ipairs(lines) do
			Add(line.ok, "%s", line.text)
		end
	else
		Add(false, "The check could not run (%s)", tostring(lines))
	end
	-- (The layer FamiliarPad's own frames hang from: hidden with Gamepad mode off, so never protected.)
	Add(ns.Layer ~= nil and not ns.Layer:IsProtected(), "FamiliarPad's layer is not protected")
	local trouble = ns.Trouble()
	Add(trouble.errors == 0, "FamiliarPad's Lua errors since login or /reload: %d", trouble.errors)
	local ours, others = trouble.refused.FamiliarPad or 0, {}
	for addon, count in pairs(trouble.refused) do
		if addon ~= "FamiliarPad" then
			table.insert(others, ("%s %d"):format(addon, count))
		end
	end
	table.sort(others)
	Add(ours == 0, "Actions the game refused naming FamiliarPad since login or /reload: %d", ours)
	if #others > 0 then
		Add(nil, "Actions the game refused naming other add-ons: %s", table.concat(others, ", "))
	end
	for _, font in ipairs(ns.SELFTEST_FONTS) do
		local sizes, problem = {}, nil
		for _, text in ipairs(ns.SELFTEST_STRINGS) do
			local fine, width, height = pcall(Measure, font, text)
			if not fine then
				problem = width
				break
			end
			table.insert(sizes, ("\"%s\" %.1fx%.1f"):format(text, width or -1, height or -1))
		end
		if problem then
			Add(false, "Font %s: could not be measured (%s)", font, tostring(problem))
		else
			Add(nil, "Font %s: %s", font, table.concat(sizes, ", "))
		end
	end
	return out
end

function ns.RunSelfTest()
	local lines = ns.SelfTestLines()
	local pass, fail = 0, 0
	local version, build = GetBuildInfo()
	ns.Log("selftest", "begin: game %s (%s), FamiliarPad %s", tostring(version), tostring(build), ns.Version())
	for _, line in ipairs(lines) do
		if line.mark == "PASS" then
			pass = pass + 1
		elseif line.mark == "FAIL" then
			fail = fail + 1
		end
		ns.Log("selftest", "%s %s", line.mark, line.text)
	end
	ns.Log("selftest", "end: %d PASS, %d FAIL", pass, fail)
	return pass, fail
end

part.On("PLAYER_LOGIN", function()
	if not On() then
		return
	end
	part.After(DELAY, function()
		ns.WhenSafe("selftest", ns.RunSelfTest)
	end)
end)

-- The switches read once at load: each answers whether the saved value differs from the live one.
local RELOAD = {
	keyOwner = function() return ns.KeyOwner and ns.KeyOwner.ReloadPending and ns.KeyOwner.ReloadPending() end,
}

-- The developer switches (for the author): every key of ns.defaults.dev, each on or off.
--   /fpad dev                 each switch and its state
--   /fpad dev <name> [on|off] sets one (the name in any case); with neither, flips it
part.Command("dev", function(rest)
	local name, value = (rest or ""):match("^%s*(%S*)%s*(%S*)")
	local names = {}
	for key in pairs(ns.defaults.dev) do
		table.insert(names, key)
	end
	table.sort(names)
	if name == "" then
		for _, key in ipairs(names) do
			ns.Print("dev %s: %s", key, ns.db.dev[key] == true and "on" or "off")
		end
		return
	end
	local found
	for _, key in ipairs(names) do
		if key:lower() == name:lower() then
			found = key
		end
	end
	if not found then
		ns.Print("dev: no switch %s (there are: %s)", name, table.concat(names, ", "))
		return
	end
	value = value:lower()
	local now
	if value == "on" then
		now = true
	elseif value == "off" then
		now = false
	else
		now = ns.db.dev[found] ~= true
	end
	ns.db.dev[found] = now
	local word = now and "On" or "Off"
	local pending = RELOAD[found]
	if pending and pending() then
		ns.Print("%s: saved %s. Takes effect at the next /reload; %s until then.", found, word, now and "Off" or "On")
	elseif pending then
		ns.Print("%s: %s (as now; no reload needed)", found, word)
	else
		ns.Print("dev %s: %s", found, now and "on" or "off")
	end
end, "the developer switches: dev, dev <name> on or off (for the author)")
