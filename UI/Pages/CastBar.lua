-- Interface › Cast Bar: the cast ring on the crosshair (UI/CastRing.lua), your cast bar (FamiliarPad's,
-- the game's or none; where, how wide, what it says) and the target's (the game's own on the Target Frame, with an orange edge when its
-- spell can be interrupted). The bar itself is UI/CastBar.lua.

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local function Row(kind, label, key, about, extra)
	local row
	row = {
		label = label, kind = kind, default = ns.defaults.cast[key], about = about,
		get = function() return ns.db.cast[key] end,
		set = function(value)
			ns.db.cast[key] = value
			ns.Log("ui", "cast %s = %s", key, tostring(value))
			UI.CastBar.Apply()
			UI.CastRing.Apply()
			-- (Rows that grey with this one follow at once: the author's screenshot, 12 Dec.)
			for _, other in ipairs(row.page and row.page.rows or {}) do
				if other.frame then
					UI.RefreshRow(other)
				end
			end
		end,
	}
	for name, value in pairs(extra or {}) do
		row[name] = value
	end
	return row
end

UI.AddPage({
	section = "Interface",
	tab = "Cast Bar",
	live = {
		side = "left",
		-- (the author, 12 Dec: Target Cast Bar's rows showed only an empty box over the bar. Each row's
		-- preview is now the bar it is about: the target's for Target Cast Bar, yours for the rest.)
		note = function()
			local now = UI.Live and UI.Live.Current()
			local row = now and now.row
			if row and row.targetBar then
				if ns.db.cast.target == "off" then
					return "Live: Show is Off, so the target's cast bar doesn't show."
				end
				return "Live: a test cast runs on the target's cast bar, where the Target Frame draws it, drawn the game's way."
					.. (ns.db.cast.interrupt == "edge" and " The orange edge marks a spell you can interrupt." or "")
			end
			local show = ns.db.cast.show
			if show == "game" then
				return "Live: a test cast runs where the game draws its cast bar, drawn the game's way. Position, Width and the rows under them are for FamiliarPad's cast bar."
			elseif show == "none" then
				return "Live: Show is None, so no cast bar shows; the cast ring on the crosshair runs a test cast if it is On."
			end
			return "Live: a test cast of 2 seconds runs over and over on your cast bar and the cast ring while this page shows."
		end,
		Start = function() UI.CastBar.Test(true) end,
		Stop = function() UI.CastBar.Test(false) end,
		Target = function(row)
			if row and row.targetBar then
				return UI.CastBar.TargetSample(true)
			end
			UI.CastBar.TargetSample(false)
			local show = ns.db.cast.show
			if show == "game" then
				return UI.CastBar.Ghost()
			end
			return show == "padline" and UI.CastBar.Frame() or nil
		end,
		-- (The part a row is about, ringed: the spell's name or the time left on FamiliarPad's bar.)
		Watch = function(row)
			local frame = ns.db.cast.show == "padline" and UI.CastBar.Frame()
			if frame and row and row.watchPart then
				return frame[row.watchPart], row.watchPart == "name" and "the spell's name" or "the time left"
			end
		end,
	},
	title = "Cast Bar",
	sub = "Your cast ring and cast bar, and the target's.",
	Build = function(page, frame)
		local function RingOff()
			return not ns.db.cast.ring
		end
		-- (the author, 12 Dec, in game: "almost none of these change anything". With Show on the game's
		-- cast bar or None, the rows that only shape FamiliarPad's bar did nothing yet looked live:
		-- they grey now, and say why. Show Time Left and Latency Shading also drive the cast ring.)
		local function NotOurs()
			return ns.db.cast.show ~= "padline"
		end
		local function NeitherOurs()
			return NotOurs() and not ns.db.cast.ring
		end
		local ONLY = " Only for FamiliarPad's cast bar: greyed while Show is the game's or None."
		UI.StandardPage(page, frame, {
			{
				-- (the author, 12 Dec: the CastRing board, built as drawn; On at first, 11 Dec 10:53 PM.)
				{ "On the Crosshair", {
					Row("toggle", "Crosshair Cast Ring", "ring", "Every spell with a cast time or a channel shows as a ring round the crosshair, its picture in the middle: gold for a cast, green for a channel, steel when it can't be interrupted, red at the end for your latency and when it is interrupted. It shows with any cast bar, or alone with Show: None."),
					Row("choice", "Ring Size", "ringSize", "How big the cast ring on the crosshair is. Medium is bigger than the hold ring, so the spell's picture reads at a glance.", {
						choices = UI.CastRing.SIZES, dim = RingOff }),
				} },
				{ "Your Cast Bar", {
					Row("choice", "Show", "show", "FamiliarPad's cast bar, the game's own, or none. FamiliarPad's follows where you put it below.", {
						choices = { { "padline", "FamiliarPad Cast Bar" }, { "game", "Game's Cast Bar" }, { "none", "None" } } }),
					Row("choice", "Position", "where", "Above FamiliarPad's bar; where the game's Cast Bar is (Edit Mode moves it there); or below the middle of the screen." .. ONLY, {
						dim = NotOurs, width = 160, choices = { { "bar", "Above the bar" }, { "game", "Where Edit Mode puts it" }, { "centre", "Screen centre" } } }),
					Row("slider", "Width", "width", "How wide FamiliarPad's cast bar is." .. ONLY, {
						dim = NotOurs,
						min = 150, max = 600, step = 10, format = function(value) return value and ("%d px"):format(value) or "" end }),
					Row("slider", "Height", "height", "How tall FamiliarPad's cast bar is." .. ONLY, {
						dim = NotOurs,
						min = 12, max = 32, step = 2, format = function(value) return value and ("%d px"):format(value) or "" end }),
					Row("toggle", "Show Spell Name", "name", "The spell's name above the bar." .. ONLY, { watchPart = "name", dim = NotOurs }),
					Row("choice", "Show Time Left", "time", "The time left above FamiliarPad's bar and under the cast ring, with or without the cast's whole time. Greyed while neither shows.", {
						dim = NeitherOurs,
						choices = { { "left", "1.2 s" }, { "total", "1.2 / 3.0 s" }, { "off", "Off" } }, watchPart = "time" }),
				} },
			},
			{
				{ "Target Cast Bar", {
					Row("choice", "Show", "target", "The game's own cast bar on the Target Frame, or none.", {
						choices = { { "game", "On target frame" }, { "off", "Off" } }, targetBar = true }),
					Row("choice", "Interruptible Spells", "interrupt", "An orange edge round the target's cast bar while its spell can be interrupted.", {
						choices = { { "edge", "Orange edge" }, { "game", "Game's look" } }, targetBar = true }),
				} },
				{ "Advanced", {
					Row("toggle", "Hide Game Cast Bar", "hideGame", "The game's own cast bar is made see-through while FamiliarPad's shows. It is never moved or hidden, so nothing is blocked in a fight." .. ONLY, { dim = NotOurs }),
					Row("toggle", "Latency Shading", "latency", "The end of FamiliarPad's bar and of the cast ring is shaded by your latency: a button pressed in the shade still starts the next spell in time. Greyed while neither shows.", { dim = NeitherOurs }),
				}, advanced = true },
			},
		})
	end,
})
