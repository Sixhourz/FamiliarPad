-- Quest items, step 1 of the Quest Item Prompt (spec doc "Quest Item Prompt", build brief
-- in the project files, mockups/quest-item-prompt): a probe only. What the game answers about
-- each usable quest item in the bags against the target and the soft targets, so the rest is
-- built on what answered (the author runs it once on an Aged Kodo, Kodo Roundup). Nothing here uses an
-- item or changes a button. Read in two places: a Quest Item line per unit in /fpad check, and
-- a recorder line each time the target or a soft target changes to a new unit out of a fight.
-- Ways asked, each in a pcall (none of them is seen answering in Forever yet):
--   1. C_QuestItemUse.CanUseQuestItemOnObject(itemLocation, unit, checkRange), with true and false
--      (in the client's function list; no game UI file calls it);
--   2. the unit's tooltip quest titles (QuestTitle lines, Core/QuestMarks.lua's way) against the
--      item's quest (C_Container.GetContainerItemQuestInfo, or the quest whose
--      GetQuestLogSpecialItemInfo link is this item);
--   3. IsQuestLogSpecialItemInRange(logIndex) and C_Item.IsItemInRange(item, unit);
--   and the creature id from the unit's GUID.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode; the probe logs nothing with it off.)
local part = ns.Part("QuestItemProbe")

local UNITS = { "target", "softenemy", "softinteract" }

local function Call(fn, ...)
	if type(fn) ~= "function" then
		return "none"
	end
	local ok, a = pcall(fn, ...)
	if not ok then
		return "error"
	end
	return tostring(a)
end

local function ItemID(link)
	return link and tonumber(tostring(link):match("item:(%d+)"))
end

-- The quest log's own item buttons: itemID -> { index, questID }.
local function LogItems()
	local out = {}
	local count = C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetNumQuestLogEntries() or 0
	for index = 1, count do
		local ok, link = pcall(GetQuestLogSpecialItemInfo or function() end, index)
		local itemID = ok and ItemID(link)
		if itemID then
			local info = C_QuestLog.GetInfo and C_QuestLog.GetInfo(index)
			out[itemID] = { index = index, questID = info and info.questID }
		end
	end
	return out
end

-- Every quest item in the bags that has a use, or is on a quest log item button:
-- { bag, slot, itemID, name, questID, logIndex, spell }.
function ns.QuestItemsInBags()
	local list, log = {}, LogItems()
	for bag = 0, NUM_BAG_SLOTS or 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local itemID = info and info.itemID
			if itemID then
				local quest = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(bag, slot) or {}
				local spell = C_Item and C_Item.GetItemSpell and C_Item.GetItemSpell(itemID)
				local fromLog = log[itemID]
				if fromLog or ((quest.isQuestItem or quest.questID) and spell) then
					table.insert(list, { bag = bag, slot = slot, itemID = itemID, name = info.itemName or tostring(itemID),
						questID = quest.questID or (fromLog and fromLog.questID), logIndex = fromLog and fromLog.index, spell = spell,
						isQuestItem = quest.isQuestItem, isActive = quest.isActive })
				end
			end
		end
	end
	return list
end

-- The quest ids the unit's tooltip names (its QuestTitle lines).
local function TipQuests(unit)
	local ids = {}
	local data = C_TooltipInfo and C_TooltipInfo.GetUnit and C_TooltipInfo.GetUnit(unit)
	local title = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.QuestTitle or 17
	for _, line in ipairs(data and data.lines or {}) do
		if line.type == title and line.id then
			ids[line.id] = true
		end
	end
	return ids
end

local function CreatureID(unit)
	local guid = UnitGUID(unit)
	if not guid or ns.Secret(guid) then
		return "?"
	end
	local kind, _, _, _, _, id = strsplit("-", guid)
	return (kind or "?") .. " " .. tostring(id)
end

local function Location(item)
	if not (ItemLocation and ItemLocation.CreateFromBagAndSlot) then
		return nil
	end
	local ok, location = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, item.bag, item.slot)
	return ok and location or nil
end

-- One line for a unit: what each way answers for each quest item.
function ns.QuestItemProbe(unit, items)
	items = items or ns.QuestItemsInBags()
	local tip = TipQuests(unit)
	local tipList = {}
	for id in pairs(tip) do
		table.insert(tipList, tostring(id))
	end
	table.sort(tipList)
	local parts = {}
	local use = C_QuestItemUse and C_QuestItemUse.CanUseQuestItemOnObject
	for _, item in ipairs(items) do
		local location = Location(item)
		table.insert(parts, ("%s %d (quest %s%s): CanUse range %s, no range %s; quest on its tooltip %s; log item in range %s; IsItemInRange %s"):format(
			item.name, item.itemID, tostring(item.questID), item.logIndex and (", log " .. item.logIndex) or "",
			location and Call(use, location, unit, true) or "no location", location and Call(use, location, unit, false) or "no location",
			item.questID and (tip[item.questID] and "yes" or "no") or "no quest",
			item.logIndex and Call(IsQuestLogSpecialItemInRange, item.logIndex) or "no log item",
			Call(C_Item and C_Item.IsItemInRange, item.itemID, unit)))
	end
	return ("%s (%s, %s; tooltip quests %s): %s"):format(unit, tostring(ns.Unsecret(UnitName(unit))), CreatureID(unit),
		#tipList > 0 and table.concat(tipList, " ") or "none", #parts > 0 and table.concat(parts, " · ") or "no quest items")
end

-- The /fpad check lines: the items, then one line per unit there.
function ns.QuestItemCheck()
	local items = ns.QuestItemsInBags()
	local names = {}
	for _, item in ipairs(items) do
		table.insert(names, ("%s %d (quest %s, spell %s, quest item %s, active %s)"):format(item.name, item.itemID, tostring(item.questID),
			tostring(item.spell), tostring(item.isQuestItem), tostring(item.isActive)))
	end
	local lines = { "Quest items in your bags: " .. (#names > 0 and table.concat(names, ", ") or "none") }
	if #items > 0 then
		for _, unit in ipairs(UNITS) do
			if UnitExists(unit) then
				table.insert(lines, "Quest Item on " .. ns.QuestItemProbe(unit, items))
			end
		end
		if #lines == 1 then
			table.insert(lines, "Quest Item: no target, soft enemy or soft interact now")
		end
	end
	return lines
end

-- The recorder: out of a fight, each new unit under target / soft enemy / soft interact gets one line
-- while a quest item is in the bags (the probe reads the tooltip: not every frame, only on a change).
local last = {}
local function Changed(unit)
	if InCombatLockdown() or not ns.Logging("game") then
		return
	end
	local guid = UnitExists(unit) and UnitGUID(unit) or nil
	-- (A GUID can be secret, out of a fight too: the author's log, 18 Dec, a target's. It can't be
	-- compared, so whether the unit is new can't be told: no line, and the next readable one is new.)
	if ns.Secret(guid) then
		last[unit] = nil
		return
	end
	if guid == last[unit] then
		return
	end
	last[unit] = guid
	if not guid then
		return
	end
	local ok, items = pcall(ns.QuestItemsInBags)
	if not ok or #items == 0 then
		return
	end
	local fine, line = pcall(ns.QuestItemProbe, unit, items)
	ns.Log("game", "quest item on %s", fine and line or ("? " .. tostring(line)))
end
part.On("PLAYER_TARGET_CHANGED", function() Changed("target") end)
part.On("PLAYER_SOFT_ENEMY_CHANGED", function() Changed("softenemy") end)
part.On("PLAYER_SOFT_INTERACT_CHANGED", function() Changed("softinteract") end)
