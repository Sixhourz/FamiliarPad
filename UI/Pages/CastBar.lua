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
		note = function()
			local show = ns.db.cast.show
			if show == "game" then
				return "Live: the box marks where the game draws its cast bar. It fills on a real cast. Position, Width and the rows under them are for FamiliarPad's cast bar."
			elseif show == "none" then
				return "Live: Show is None, so no cast bar shows; the cast ring on the crosshair runs a test cast if it is On."
			end
			return "Live: a test cast of 2 seconds runs over and over on your cast bar and the cast ring while this page shows."
		end,
		Start = function() UI.CastBar.Test(true) end,
		Stop = function() UI.CastBar.Test(false) end,
		Target = function()
			local show = ns.db.cast.show
			if show == "game" then
				return UI.CastBar.Ghost()
			end
			return show == "padline" and UI.CastBar.Frame() or nil
		end,
	},
	title = "Cast Bar",
	sub = "Your cast ring and cast bar, and the target's.",
	Build = function(page, frame)
		local function RingOff()
			return not ns.db.cast.ring
		end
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
					Row("choice", "Position", "where", "Above FamiliarPad's bar; where the game's Cast Bar is (Edit Mode moves it there); or below the middle of the screen.", {
						width = 160, choices = { { "bar", "Above the bar" }, { "game", "Where Edit Mode puts it" }, { "centre", "Screen centre" } } }),
					Row("slider", "Width", "width", "How wide FamiliarPad's cast bar is.", {
						min = 150, max = 600, step = 10, format = function(value) return value and ("%d px"):format(value) or "" end }),
					Row("slider", "Height", "height", "How tall FamiliarPad's cast bar is.", {
						min = 12, max = 32, step = 2, format = function(value) return value and ("%d px"):format(value) or "" end }),
					Row("toggle", "Show Spell Name", "name", "The spell's name above the bar."),
					Row("choice", "Show Time Left", "time", "The time left above the bar, with or without the cast's whole time.", {
						choices = { { "left", "1.2 s" }, { "total", "1.2 / 3.0 s" }, { "off", "Off" } } }),
				} },
			},
			{
				{ "Target Cast Bar", {
					Row("choice", "Show", "target", "The game's own cast bar on the Target Frame, or none.", {
						choices = { { "game", "On target frame" }, { "off", "Off" } } }),
					Row("choice", "Interruptible Spells", "interrupt", "An orange edge round the target's cast bar while its spell can be interrupted.", {
						choices = { { "edge", "Orange edge" }, { "game", "Game's look" } } }),
				} },
				{ "Advanced", {
					Row("toggle", "Hide Game Cast Bar", "hideGame", "The game's own cast bar is made see-through while FamiliarPad's shows. It is never moved or hidden, so nothing is blocked in a fight."),
					Row("toggle", "Latency Shading", "latency", "The end of the bar is shaded by your latency: a button pressed in the shade still starts the next spell in time."),
				}, advanced = true },
			},
		})
	end,
})
