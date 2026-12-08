-- Rings: every ring and what's in it now, and how the stick picks. A ring goes on a button in
-- that button's editor (its Rings tab).

local _, ns = ...
local UI = ns.UI

local function RingRows()
	local rows = {}
	for _, id in ipairs(ns.RING_ORDER) do
		local ring = ns.rings[id]
		table.insert(rows, {
			label = ring and ring.name or id, kind = "text",
			get = function()
				local live = ns.rings[id]
				local count = live and #live.slices or 0
				return count == 0 and "Empty" or (count == 1 and "1 slice" or count .. " slices")
			end,
			about = ring and ring.about,
		})
	end
	return rows
end

local function Setting(key, after)
	return function() return ns.db.rings[key] end, function(value)
		ns.db.rings[key] = value
		ns.RebuildRings("setting " .. key)
	end
end

UI.AddPage({
	section = "Rings",
	tab = "Rings",
	title = "Rings",
	sub = "Hold a button, point the stick, let go. Put a ring on a button in Keybindings (its Rings tab).",
	Build = function(page, frame)
		local stickGet, stickSet = Setting("stick")
		local minGet, minSet = Setting("stickMin")
		local rememberGet, rememberSet = Setting("remember")
		UI.StandardPage(page, frame, {
			{ { "Your rings", RingRows() } },
			{
				{ "Picking", {
					{ label = "Aim Stick", kind = "choice", get = stickGet, set = stickSet, default = ns.defaults.rings.stick,
						choices = { { "Right", "Right Stick" }, { "Left", "Left Stick" } },
						about = "The stick that points at a slice while a ring is open." },
					{ label = "Stick Distance", kind = "slider", get = minGet, set = minSet, default = ns.defaults.rings.stickMin,
						min = 0.2, max = 0.9, step = 0.05, format = function(v) return v and ("%d%%"):format(v * 100 + 0.5) or "" end,
						about = "How far the stick must lean before a slice is picked. Letting go nearer the middle picks nothing." },
					{ label = "Remember Last Pick", kind = "toggle", get = rememberGet, set = rememberSet, default = ns.defaults.rings.remember,
						about = "On: letting go in the middle casts the slice you picked last time in that ring. Off: it casts nothing." },
				} },
			},
		})
	end,
})
