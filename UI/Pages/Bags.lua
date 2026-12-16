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
	sub = "The game's own bag, with item level and FamiliarPad's item menu on {top}.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "In the Bag", {
					{ label = "Tooltip Beside the Bag", kind = "toggle", default = ns.defaults.bags.tipBeside,
						get = function() return ns.db.bags.tipBeside ~= false end,
						set = function(value) UI.GameBags.SetTipBeside(value) end,
						about = "Where an item's tooltip shows.\nOn: beside the bag, on the side with more room; what it is compared with beside that.\nOff: over the bag, where the game puts it.\nWith BagPad: the game's place." },
					{ label = "Bags On The Side", kind = "toggle", default = ns.defaults.bags.side,
						get = function() return ns.db.bags.side ~= false end,
						set = function(value) UI.GameBags.SetSide(value) end,
						about = "On: the pictures of your worn bags stand in a column left of the bag; the grid holds only slots.\n{dleft} from a row's first slot goes to the bag on that row; {dright} comes back.\nOff: each bag's picture in front of its slots, where the game puts it.\nWith FamiliarPad's Look On only." },
					{ label = "FamiliarPad's Look", kind = "toggle", default = true,
						get = function() return ns.db.bags.look ~= false end,
						set = function(value) UI.GameBags.SetLook(value) end,
						about = "On: the item level on gear and the pointer's cell glowing in the item's color.\nOff: the game's bag as the game draws it.\nThe bag's frame is the game's either way." },
					{ label = "Item Menu", kind = "toggle", default = ns.defaults.bagItemMenu,
						get = function() return ns.db.bagItemMenu ~= false end,
						set = function(value)
							ns.db.bagItemMenu = value and true or false
							ns.Log("ui", "bag item menu = %s", tostring(value))
							if UI.GameBind then
								UI.GameBind.Refresh()
							end
						end,
						about = "On: {top} on an item opens FamiliarPad's list: Quick Bind, Inspect, Feed Pet, Split Stack, Share in Chat, Destroy Item.\n{top} again: the game's More Actions.\nOff: {top} is the game's More Actions at once.\nCharacter panel: {top} on a worn item with a Use opens it too.\nWith BagPad: BagPad's own menu." },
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
						about = "Bank: {left} sends the item To Bank or To Bags.\nSend Mail: {left} is Attach.\nHold {top}: the game's Clean Up Bags (with Item Menu On; a tap is still the menu).\nOff: {left} and {top} are the game's.\nNever: in a fight, at a vendor, with BagPad." },
				} },
			},
			{
				{ "Where They Open", {
					{ label = "Position", kind = "choice", default = ns.defaults.bags.where, width = 240,
						choices = { { "bottomright", "Where the Game Puts Them" }, { "left", "Left" }, { "middle", "Middle" }, { "right", "Right" },
							{ "edit", "Where Edit Mode Puts It" } },
						get = function() return ns.db.bags.where end,
						set = function(value) UI.GameBags.SetPosition(value) end,
						about = "Where the bags open.\nWhere the Game Puts Them: bottom right.\nLeft, Middle, Right: halfway down the screen.\nWhere Edit Mode Puts It: the place you gave them in Edit Mode.\nIn a fight: where the game puts them." },
					{ label = "Move in Edit Mode", kind = "text", get = function() return "Open ›" end,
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
