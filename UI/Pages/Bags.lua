-- Interface › Bags: the game's own bag in FamiliarPad's look or as the game draws it (UI/GameBags.lua),
-- where it opens and how big, and what happens on its own at a vendor (both Off to start: selling
-- and paying should be the player's own press).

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
	sub = "The game's own bag in FamiliarPad's look, with FamiliarPad's item menu on {top}.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Bags", {
					{ label = "Item Tabs", kind = "toggle", default = ns.defaults.bags.tabs,
						get = function() return ns.db.bags.tabs ~= false end,
						set = function(value) UI.BagTabs.SetOn(value) end,
						about = "On: tabs stand on top of the game's bag: All, Gear, Use, Trade, Quest, Junk. {lb} and {rb} step through them. All is the game's bag as it is; every other tab shows its kind only, and the bag keeps its size. The bag opens on All. Off: the game's bag without tabs. With BagPad on there are none." },
					{ label = "Tooltip Beside the Bag", kind = "toggle", default = ns.defaults.bags.tipBeside,
						get = function() return ns.db.bags.tipBeside ~= false end,
						set = function(value) UI.GameBags.SetTipBeside(value) end,
						about = "On: an item's tooltip sits beside the bag, on the side with more room, so it never covers the bag or its tabs. What it is compared with sits beside that. Off: over the bag, on the item's corner, where the game puts it. With BagPad on, the game's place." },
					{ label = "FamiliarPad's Look", kind = "toggle", default = true,
						get = function() return ns.db.bags.look ~= false end,
						set = function(value) UI.GameBags.SetLook(value) end,
						about = "On: the game's bag wears the window's frame and its glow while it has the controller, how many slots are free on top, the bar's slot art, the item level on gear, and the pointer in the item's colour. Off: the game's bag exactly as the game draws it. Every press is the game's either way." },
					{ label = "Item Menu", kind = "toggle", default = ns.defaults.bagItemMenu,
						get = function() return ns.db.bagItemMenu ~= false end,
						set = function(value)
							ns.db.bagItemMenu = value and true or false
							ns.Log("ui", "bag item menu = %s", tostring(value))
							if UI.GameBind then
								UI.GameBind.Refresh()
							end
						end,
						about = "On: {top} on an item opens FamiliarPad's list beside it: Quick Bind, Inspect, Feed Pet, Split Stack, Share in Chat, Destroy Item, the ones that apply. {top} again is the game's own More Actions. Off: {top} is the game's More Actions at once. With BagPad on, its own item menu has {top}. In the character panel, {top} on a worn item with a Use opens it too: Quick Bind, Share in Chat." },
					{ label = "Quick Moves", kind = "toggle", default = ns.defaults.bagQuickMoves,
						get = function() return ns.db.bagQuickMoves ~= false end,
						set = function(value)
							ns.db.bagQuickMoves = value and true or false
							ns.Log("ui", "bag quick moves = %s", tostring(value))
							if UI.GameBind then
								UI.GameBind.Refresh()
							end
							if UI.BagMoves then
								UI.BagMoves.Draw()
							end
						end,
						about = "On: at the bank {left} sends the item To Bank or To Bags, at the mailbox's Send Mail it is Attach, and holding {top} on an item fills a ring, then the game's Clean Up Bags (with Item Menu On; a tap is still the menu). Off: {left} and {top} are the game's. Never in a fight, at a vendor or with BagPad on." },
				} },
			},
			{
				{ "Where They Open", {
					{ label = "Position", kind = "choice", default = ns.defaults.bags.where, width = 240,
						choices = { { "bottomright", "Where the Game Puts Them" }, { "left", "Left" }, { "middle", "Middle" }, { "right", "Right" },
							{ "edit", "Where Edit Mode puts it" } },
						get = function() return ns.db.bags.where end,
						set = function(value) UI.GameBags.SetPosition(value) end,
						about = "Where the bags open. Where the Game Puts Them: the bottom right, as the game places them. Left, Middle and Right sit halfway down the screen. Where Edit Mode puts it: the place you gave the bags in Edit Mode. In a fight they open where the game puts them." },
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
							UI.GameBags.Place()
						end,
						about = "How big the bags are, from the game's own size. They stay whole on the screen." },
				} },
				{ "At a Vendor", {
					Toggle("Sell Junk on Its Own", "autoSell", "Sells every grey item and anything marked as junk when a vendor opens. Anything sold is in Buyback."),
					Toggle("Repair All Items on Its Own", "autoRepair", "Repairs everything when a vendor that repairs opens."),
				} },
			},
		})
	end,
})
