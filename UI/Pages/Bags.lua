-- Interface › Bags: whether the game's bag key opens Padline's bags, and what happens on its
-- own at a vendor (both Off to start: selling and paying should be the player's own press).

local _, ns = ...
local UI = ns.UI

local function Toggle(label, key, about)
	return { label = label, kind = "toggle", default = ns.defaults.bags[key],
		get = function() return ns.db.bags[key] end,
		set = function(value)
			ns.db.bags[key] = value
			ns.Log("ui", "bags %s = %s", key, tostring(value))
		end,
		about = about }
end

UI.AddPage({
	section = "Interface",
	tab = "Bags",
	title = "Interface",
	sub = "Bags made for the pad: one row per item, the game's tooltip beside it.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Bags", {
					Toggle("Use Padline's Bags", "use", "The game's bag key and a vendor open Padline's bags. Off: the game's own bags."),
					{ label = "Open Bags", kind = "text", get = function() return "/padline bags" end,
						open = function() UI.window:Hide() UI.Bags.Open() end,
						about = "Opens them now. A Special action or a ring can open them too." },
				} },
			},
			{
				{ "At a Vendor", {
					Toggle("Sell Junk on Its Own", "autoSell", "Sells every grey item and anything marked as junk when a vendor opens. Anything sold is in Buyback."),
					Toggle("Repair All Items on Its Own", "autoRepair", "Repairs everything when a vendor that repairs opens."),
				} },
			},
		})
	end,
})
