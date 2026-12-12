-- Interface › Bags: whether the game's bag key opens FamiliarPad's bags, where they open and how big
-- (UI/Bags.lua), and what happens on its own at a vendor (both Off to start: selling and paying
-- should be the player's own press).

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
	title = "Bags",
	sub = "Bags made for the pad: a grid of your items, the game's tooltip beside it.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Bags", {
					Toggle("Use FamiliarPad's Bags", "use", "The game's bag key and a vendor open FamiliarPad's bags. Off: the game's own bags."),
					{ label = "Open Bags", kind = "text", get = function() return "/fpad bags" end,
						open = function() UI.window:Hide() UI.Bags.Open() end,
						about = "Opens them now. A Special action or a ring can open them too." },
				} },
			},
			{
				{ "Where They Open", {
					{ label = "Position", kind = "choice", default = ns.defaults.bags.where, width = 180,
						choices = { { "left", "Left" }, { "middle", "Middle" }, { "right", "Right" }, { "bottomright", "Bottom Right" },
							{ "edit", "Where Edit Mode puts it" } },
						get = function() return ns.db.bags.where end,
						set = function(value) UI.Bags.SetPosition(value) end,
						about = "Where the bags open. Left, Middle and Right sit halfway down the screen; Bottom Right is where the game's own bags open. Where Edit Mode puts it: the place you gave the bags in Edit Mode. The game's tooltip opens on whichever side has room." },
					{ label = "Move in Edit Mode", kind = "text", get = function() return "Edit Mode" end,
						open = function()
							if UI.EditMode.Enter() then
								UI.EditMode.reopen = UI.EditMode.reopen and { "Interface", "Bags" } or nil
								UI.EditMode.Focus("bags")
							end
						end,
						about = "Opens Edit Mode with the bags picked: {bottom} picks them up, {lstick} moves them, {lt} {rt} size them; {menu} or {right} leaves, and the game's box asks Save and Exit. Position then says Where Edit Mode puts it." },
					{ label = "Size", kind = "slider", default = ns.defaults.bags.scale, min = 0.7, max = 1.5, step = 0.05,
						format = function(value) return value and ("%d%%"):format(math.floor(value * 100 + 0.5)) or "" end,
						get = function() return ns.db.bags.scale end,
						set = function(value)
							ns.db.bags.scale = value
							ns.Log("ui", "bags size = %s", tostring(value))
							UI.Bags.Place()
						end,
						about = "How big the bags are. They never grow past what fits the screen with room for the tooltip." },
				} },
				{ "At a Vendor", {
					Toggle("Sell Junk on Its Own", "autoSell", "Sells every grey item and anything marked as junk when a vendor opens. Anything sold is in Buyback."),
					Toggle("Repair All Items on Its Own", "autoRepair", "Repairs everything when a vendor that repairs opens."),
				} },
			},
		})
	end,
})
