-- Help: the controls map, a speed check, what's new, and Debug (the log that finds bugs).

local _, ns = ...
local UI = ns.UI

-- What's new in this version, as the changelog says it (CHANGELOG.md), in short.
ns.WHATS_NEW = table.concat({
	"FamiliarPad 1.0 (first version)",
	"",
	"- Keybindings: everything you can bind in one list, and Quick Bind on your real bar; {bottom} {left} {top} {right} start as the game's own.",
	"- Each button: In Combat, Out of Combat and Hold actions, and rings.",
	"- Targeting, Camera and Nameplates: WoW Forever's own settings, with the game's names.",
	"- Special actions (in the Keybindings list): Mount, Eat / Drink and more on any button.",
	"- FamiliarPad's bar changes set like the game's.",
	"- Edit Mode made for the pad.",
	"- Profiles: one per spec, saved, shared and imported.",
	"- Bags and chat made for the pad.",
	"- Debug: records everything FamiliarPad does, to find a bug from one file.",
}, "\n")

local helpPage = UI.AddPage({
	section = "Help",
	tab = "Help",
	title = "Help",
	sub = "The controls, a speed check and what's new.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Help", {
					{ label = "Every Bind", kind = "text", get = function() return "Keybindings" end,
						open = function() UI.Open("Keybindings", "All Actions") end,
						about = "Everything you can bind, by the spellbook's tabs, each with the button it is on." },
					{ label = "Targeting Buttons", kind = "text", get = function() return "Targeting" end,
						open = function() UI.Open("Targeting", "Targeting Buttons") end,
						about = "What each button does while you hold {lb} or {rb}, as your binds are now." },
					{ label = "Speed Check", kind = "text", get = function() return "/fpad perf" end,
						open = function() UI.ShowText("Speed check", table.concat(ns.SpeedReport(), "\n")) end,
						about = "What FamiliarPad costs each frame, from the game's own add-on profiler." },
					{ label = "Run Setup Again", kind = "text", get = function() return "/fpad setup" end,
						open = function() UI.Setup.Open() end,
						about = "The first-launch window: the controller FamiliarPad found, or pick another. Button pictures everywhere follow it." },
					{ label = "What's New", kind = "text", openLabel = "Show Me",
						get = function() return ns.Hints.CountText() end,
						open = function()
							ns.Hints.Unhide()
							UI.Open("Home")
						end,
						about = function() return ns.Hints.About() end },
					{ label = "New to a Controller?", kind = "text", openLabel = "Show Me",
						get = function() return ("%d of %d done"):format(ns.FirstSteps.Count(), #ns.FIRST_STEPS) end,
						open = function()
							ns.FirstSteps.Start()
							if UI.window then
								UI.window:Hide()
							end
						end,
						about = function() return ns.FirstSteps.About() end },
					{ label = "Check In Game", kind = "text", get = function() return "/fpad check" end,
						open = function() UI.ShowLines("FamiliarPad check", ns.CheckReport(), "To send it: the saved file has it, in the debug log.", ns.CheckSwatches()) end,
						about = "Checks what FamiliarPad needs from the game, and lists a few things to try with the pad." },
					{ label = "Something Not Working", kind = "text", get = function() return "Debug" end,
						open = function() UI.Open("Help", "Debug") end,
						about = "Debug writes down everything FamiliarPad does. Turn it on, play until the bug happens, then copy the log." },
					{ label = "Changes in This Version", kind = "text", get = function() return ns.Version() end,
						open = function() UI.ShowText("What's new", ns.WHATS_NEW, "Changes in this version.") end,
						about = "The changes in this version." },
				} },
			},
			{
				{ "Opening", {
					{ label = "Hold {l3} + {r3} to Open", kind = "toggle", default = ns.defaults.holdToOpen,
						get = function() return ns.db.holdToOpen end,
						set = function(value) ns.db.holdToOpen = value end,
						about = "Holding both sticks in for a second opens or closes FamiliarPad from anywhere, in a fight too." },
				} },
				{ "About", {
					{ label = "Version", kind = "text", get = function() return ns.Version() end,
						about = "FamiliarPad is a free addon under the GPL-3.0 licence. Most controller pictures are ConsolePort's, used with credit." },
				} },
			},
		})
	end,
})

-- Debug: Help › Debug (also /fpad debug).
local GROUPS = {
	{ "Controller (presses, delay to cast)", { "input", "press", "cast" } },
	{ "Binds", { "bind" } },
	{ "Taint (blocked actions)", { "taint" } },
	{ "Interface (windows, focus, layout)", { "ui", "layout" } },
	{ "Speed (draw times, profiler)", { "speed" } },
}

local function LayerRow(entry)
	return {
		label = entry[1], kind = "toggle", default = true,
		get = function() return ns.db.debug.layers[entry[2][1]] == true end,
		set = function(value)
			for _, layer in ipairs(entry[2]) do
				ns.db.debug.layers[layer] = value
			end
		end,
		about = "Whether the log keeps these lines. Errors are always kept.",
	}
end

UI.AddPage({
	section = "Help",
	tab = "Debug",
	back = helpPage, -- (B goes back to Help, then closes; the author couldn't back out, 8 Dec)
	title = "Debug",
	sub = "Writes down everything FamiliarPad sees and does, so a bug can be found from one file. Off costs nothing.",
	Build = function(page, frame)
		local lines = {}
		for _, count in ipairs(ns.LINES_KEPT) do
			table.insert(lines, { count, BreakUpLargeNumbers and BreakUpLargeNumbers(count) or tostring(count) })
		end
		local what = {}
		for _, entry in ipairs(GROUPS) do
			table.insert(what, LayerRow(entry))
		end
		local logRows
		logRows = {
			{ label = "Check Layout Now", kind = "text", get = function() return "Run" end,
				open = function() UI.DebugLayout() end,
				about = "Checks everything FamiliarPad shows for overlaps, cut-off text and pieces off the screen, and shows the report." },
			{ label = "Copy Log", kind = "text", get = function() return "Open Box" end,
				open = function() UI.ShowText("FamiliarPad debug log", ns.LogText()) end,
				about = "Shows the log in a box, selected, to copy and send." },
			{ label = "Clear Log", kind = "text", get = function() return #ns.db.debug.lines .. " lines" end,
				-- (The log can't come back, so it asks first in FamiliarPad's one dialog; redesign group 6.
				-- The prompt line shows only what works on each row: no fixed list here.)
				openLabel = "Clear Log",
				open = function()
					local count = #ns.db.debug.lines
					UI.Confirm("Clear Log", ("Empty the debug log? Its %d lines can't be brought back."):format(count), "Clear Log", function()
						ns.ClearLog()
						for _, row in ipairs(page.rows) do UI.RefreshRow(row) end
						UI.ShowResult(page, ("Cleared %d lines."):format(count))
					end)
				end,
				about = "Empties the log, after asking." },
		}
		UI.StandardPage(page, frame, {
			{
				{ "Debug", {
					{ label = "Debug", kind = "toggle", default = false,
						get = function() return ns.DebugOn() end,
						set = function(value) ns.SetDebug(value) end,
						about = "Turn it on, play until the bug happens, then reload and send the saved file (SavedVariables\\FamiliarPad.lua), or Copy Log. It records every button and stick of the pad and who had it, the target and Interact changing, casts, the game's red text, errors, and a full list of who holds each button. It survives a reload or crash. No chat text or names are kept." },
					{ label = "Lines Kept", kind = "choice", choices = lines, default = 3000,
						get = function() return ns.db.debug.max end,
						set = function(value) ns.db.debug.max = value end,
						about = "How many of the newest lines the log keeps." },
					{ label = "Game's Taint Log Too", kind = "toggle", default = true,
						get = function() return ns.db.debug.taintLog end,
						set = function(value) ns.db.debug.taintLog = value end,
						about = "While Debug is on, the game also writes its own taint log (Logs\\taint.log), which names what blocked an action." },
					{ label = "Show Lua Errors Too", kind = "toggle", default = true,
						get = function() return ns.db.debug.showErrors end,
						set = function(value) ns.db.debug.showErrors = value end,
						about = "While Debug is on, the game shows a Lua error on screen when one happens (its own Display Lua Errors), so a silent failure is seen." },
				} },
				{ "Log", logRows },
			},
			{
				{ "What to record", what },
			},
		})
	end,
})
