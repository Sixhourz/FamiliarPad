-- Worn gear with a Use in every picker's Items tab (the author, 12 Dec: "add our equipment to choosing an
-- action ... the intention here is for on use item effects"). In the mock:
--  1. a trinket whose item spell the game gives, and a cloak whose tooltip has a "Use:" line, are
--     first in Items, marked Equipped, in Choose Action's tabs and a ring's tabs alike;
--  2. a ring with only an "Equip:" line, and plain gear, are not there;
--  3. the diary names what was found.

local TRINKET, CLOAK, RING, CHEST = 11122, 13213, 13098, 14637

function BeforeLoad()
	MOCK.cached[TRINKET] = "Carrot on a Stick"
	MOCK.cached[CLOAK] = "Smolderweb's Eye"
	MOCK.cached[RING] = "Painweaver Band"
	MOCK.cached[CHEST] = "Cadaverous Armor"
	MOCK.bagLinks[0] = { MOCK.Link(8075, "Conjured Sourdough") }
	MOCK.cached[8075] = "Conjured Sourdough"
	local worn = { [13] = TRINKET, [15] = CLOAK, [11] = RING, [5] = CHEST }
	function GetInventoryItemID(_, slot) return worn[slot] end
	function GetInventoryItemLink(_, slot) return worn[slot] and MOCK.Link(worn[slot], MOCK.cached[worn[slot]]) end
	MOCK.wornSpell = { [TRINKET] = true }
	C_Item.GetItemSpell = function(item)
		local id = type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)"))
		if MOCK.wornSpell[id] then
			return "Use", 13587
		end
	end
	local lines = {
		[15] = { { leftText = "Smolderweb's Eye" }, { leftText = "Use: Poisons target for 20 Nature damage." } },
		[11] = { { leftText = "Painweaver Band" }, { leftText = "Equip: Improves your chance to get a critical strike by 1%." } },
		[5] = { { leftText = "Cadaverous Armor" }, { leftText = "Chest" } },
	}
	C_TooltipInfo.GetInventoryItem = function(_, slot) return lines[slot] and { lines = lines[slot] } end
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	SlashCmdList.FAMILIARPAD("debug")
	local function ItemsTab(how)
		for _, tab in ipairs(UI.ActionTabs(how)) do
			if tab.name == "Items" then
				return tab.entries
			end
		end
		return {}
	end
	for _, how in ipairs({ { what = "Choose Action" }, { what = "a ring", ring = true } }) do
		local entries = ItemsTab(how)
		local ids = {}
		for _, entry in ipairs(entries) do
			ids[entry.action.id] = entry
		end
		-- 1.
		check(ids[TRINKET] and ids[CLOAK], how.what .. ": the trinket and the cloak with a Use are in Items")
		equal(entries[1] and entries[1].sub, "Items · Equipped", how.what .. ": first, marked Equipped")
		equal(entries[2] and entries[2].sub, "Items · Equipped", how.what .. ": both of them")
		check(ids[8075] ~= nil, how.what .. ": the bags' items after them")
		-- 2.
		equal(ids[RING], nil, how.what .. ": an Equip: ring is not there")
		equal(ids[CHEST], nil, how.what .. ": nor plain gear")
	end
	-- 3.
	contains(ns.LogText(), "items: worn with a Use: Carrot on a Stick, Smolderweb's Eye", "the diary names them")
	GetInventoryItemID, GetInventoryItemLink, C_TooltipInfo.GetInventoryItem = nil, nil, nil
end
