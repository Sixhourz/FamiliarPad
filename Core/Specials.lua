-- Special actions: the two every class uses that the game gives no binding Padline can fire.
-- Summon Random Favorite Mount (the Mount Journal's own button: C_MountJournal.SummonByID(0))
-- and Eat / Drink (the best food or drink in your bags). Each is a macro Padline writes onto
-- the button; Eat / Drink is written again when the bags change, out of a fight.

local _, ns = ...

local CONSUMABLE = Enum and Enum.ItemClass and Enum.ItemClass.Consumable or 0
local FOOD = Enum and Enum.ItemConsumableSubclass and Enum.ItemConsumableSubclass.Fooddrink or 5

-- The food or drink to use: the one for the highest level the player can use; the most in the
-- bags breaks a tie. nil if the bags have none.
function ns.BestFood()
	local best, bestLevel, bestCount
	local level = UnitLevel and UnitLevel("player") or 60
	for bag = 0, (NUM_BAG_SLOTS or 4) do
		local slots = C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bag) or 0
		for slot = 1, slots do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and info.itemID
			if id then
				local _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(id)
				local minLevel = select(5, C_Item.GetItemInfo(id))
				if classID == CONSUMABLE and subClassID == FOOD and (minLevel or 0) <= level then
					local count = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id) or info.stackCount or 1
					minLevel = minLevel or 0
					if not best or minLevel > bestLevel or (minLevel == bestLevel and count > bestCount) then
						best, bestLevel, bestCount = id, minLevel, count
					end
				end
			end
		end
	end
	return best
end

-- The mount the next press summons: one of the favourites that can be used here (any that can
-- be used with no favourite; any at all when the game says none can). A button can't run the
-- Mount Journal's own "summon a random favourite" (that is script, which the game asks about
-- and which taints: the author, 9 Dec), so the pick is made here, out of a fight, and the button
-- casts that mount by name; the pick is made again after each ride.
local mountPick
function ns.PickMount(roll)
	local journal = C_MountJournal
	if not (journal and journal.GetMountIDs and journal.GetMountInfoByID) then
		return nil
	end
	local favourites, usable, all = {}, {}, {}
	for _, id in ipairs(journal.GetMountIDs() or {}) do
		local name, _, icon, _, canUse, _, favourite, _, _, hidden, owned = journal.GetMountInfoByID(id)
		if name and owned and not hidden then
			local mount = { name = name, icon = icon }
			table.insert(all, mount)
			if canUse then
				table.insert(usable, mount)
				if favourite then
					table.insert(favourites, mount)
				end
			end
		end
	end
	local list = #favourites > 0 and favourites or #usable > 0 and usable or all
	if #list == 0 then
		return nil
	end
	return list[(roll or math.random)(#list)]
end

ns.SPECIALS = {
	MOUNT = {
		-- Blizzard's own name for the Mount Journal button (no global holds it alone).
		text = "Summon Random Favorite Mount",
		icon = "Interface\\Icons\\Ability_Mount_RidingHorse",
		Macro = function()
			mountPick = mountPick or ns.PickMount()
			return mountPick and ("/cast [nomounted] " .. mountPick.name .. "\n/dismount [mounted]") or "/dismount [mounted]"
		end,
	},
	EATDRINK = {
		text = "Eat / Drink",
		icon = "Interface\\Icons\\INV_Misc_Food_15",
		Macro = function()
			local id = ns.BestFood()
			return id and ("/use item:" .. id) or nil
		end,
		Icon = function()
			local id = ns.BestFood()
			return id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or nil
		end,
	},
	-- (the author, 8 Dec: "Stop attacking/casting. Are they not one function?" In the game they are
	-- two; this is both on one press.)
	STOPALL = {
		text = "Stop Casting and Attacking",
		icon = "Interface\\Icons\\Spell_Frost_Stun",
		Macro = function() return "/stopcasting\n/stopattack" end,
	},
	CHAT = {
		text = "Chat Keyboard",
		icon = "Interface\\Icons\\INV_Letter_15",
		Macro = function() return "/padline chat" end,
	},
}
ns.SPECIAL_ORDER = { "MOUNT", "EATDRINK", "STOPALL", "CHAT" }

function ns.SpecialMacro(name)
	local special = ns.SPECIALS[name]
	return special and special.Macro() or nil
end

-- Whether any bind uses a special action, so a change to what it does (the food in the bags,
-- the mount picked) needs the buttons written again.
local function Uses(special)
	for _, layer in ipairs(ns.BIND_LAYERS) do
		for _, bind in pairs(ns.Binds()[layer]) do
			for _, which in ipairs(ns.WHICH) do
				local action = bind[which]
				if action and action.kind == "special" and action.name == special then
					return true
				end
			end
		end
	end
	return false
end

local lastFood
ns.On("BAG_UPDATE_DELAYED", function()
	if not ns.char or not Uses("EATDRINK") then
		return
	end
	local food = ns.BestFood()
	if food ~= lastFood then
		lastFood = food
		ns.ApplyBinds("food in bags changed")
	end
end)

-- Another mount for the next press: after a ride, when a mount is learnt, in a new zone (what
-- can be used changes). In a fight the buttons wait, as every rebuild does.
local function NewMount(why)
	if not ns.char then
		return
	end
	local last = mountPick
	mountPick = ns.PickMount()
	if Uses("MOUNT") and (mountPick and mountPick.name) ~= (last and last.name) then
		ns.ApplyBinds(why)
	end
end
ns.On("PLAYER_MOUNT_DISPLAY_CHANGED", function()
	if not (IsMounted and IsMounted()) then
		NewMount("another mount picked")
	end
end)
ns.On("NEW_MOUNT_ADDED", function() NewMount("a mount learnt") end)
ns.On("ZONE_CHANGED_NEW_AREA", function() NewMount("mounts for this zone") end)
