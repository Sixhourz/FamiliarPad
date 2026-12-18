-- Quest marks on enemy nameplates: a skull and "5/12" for a kill objective, a bag and "2/8"
-- for an item it drops, a "!" for anything else; two at most, gone the moment that objective
-- is done. Read-only sources: the game's tooltip lines for the plate's unit
-- (C_TooltipInfo.GetUnit: a QuestTitle line names the quest, its QuestObjective lines follow)
-- and the quest log's objectives (C_QuestLog.GetQuestObjectives: type "monster" or "item").
-- Redrawn on nameplate and quest events only; nothing runs every frame.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. Its marks hang from the game's nameplates, so it hides them itself.)
local part = ns.Part("QuestMarks")

ns.defaults.questMarks = { show = true, side = "left", size = 1 } -- size: Mark Size, a scale

local LINE = { title = 17, objective = 8 } -- Enum.TooltipDataLineType.QuestTitle / QuestObjective
local MAX = 2
local ICON = {
	kill = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull",
	item = "Interface\\Icons\\INV_Misc_Bag_08",
	other = "Interface\\GossipFrame\\AvailableQuestIcon",
}
ns.QUEST_MARK_ICON = ICON

local function LineType(name, fallback)
	local types = Enum and Enum.TooltipDataLineType
	return types and types[name] or fallback
end

local function Clean(text)
	return (text or ""):gsub("^%s*%-%s*", ""):gsub("%s+$", "")
end

-- What kind an objective is: from the quest log when it names it, else from its words.
local function Kind(questID, text)
	local objectives = questID and C_QuestLog and C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(questID)
	for _, objective in ipairs(objectives or {}) do
		local wanted = Clean(objective.text)
		if wanted ~= "" and (wanted == text or text:find(wanted, 1, true) or wanted:find(text, 1, true)) then
			if objective.type == "monster" then
				return "kill"
			elseif objective.type == "item" then
				return "item"
			end
			return "other"
		end
	end
	local lower = text:lower()
	if lower:find("slain") or lower:find("killed") then
		return "kill"
	end
	return text:find("%d+/%d+") and "item" or "other"
end

-- The marks for a unit: { { kind, text }, ... }, at most two, only objectives not done.
function ns.QuestMarks(unit)
	local marks = {}
	local questID
	local titleType, objectiveType = LineType("QuestTitle", LINE.title), LineType("QuestObjective", LINE.objective)
	-- (Its lines without the fields the game keeps secret: in a dungeon an enemy's "completed" can be,
	-- the author's log, 18 Dec. A line whose words are secret is passed by.)
	for _, line in ipairs(ns.UnitTipLines(unit)) do
		if line.type == titleType then
			questID = line.id
		elseif line.type == objectiveType and not line.completed and line.leftText then
			local text = Clean(line.leftText)
			local have, need = text:match("(%d+)%s*/%s*(%d+)")
			if not (have and need and tonumber(have) >= tonumber(need)) then
				table.insert(marks, { Kind(questID, text), have and (have .. "/" .. need) or "" })
				if #marks == MAX then
					break
				end
			end
		end
	end
	return marks
end

-- Each nameplate's marks, kept here by the plate (weak keys), never written on the game's frame.
local holders = setmetatable({}, { __mode = "k" })
function ns.QuestMarksHolder(plate)
	return holders[plate]
end

local function Holder(plate)
	local holder = holders[plate]
	if not holder then
		holder = CreateFrame("Frame", nil, plate)
		holder:SetSize(110, 18)
		holder.marks = {}
		for index = 1, MAX do
			local mark = CreateFrame("Frame", nil, holder)
			mark:SetSize(54, 18)
			mark.icon = mark:CreateTexture(nil, "OVERLAY")
			mark.icon:SetSize(16, 16)
			mark.icon:SetPoint("LEFT")
			mark.text = mark:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			mark.text:SetPoint("LEFT", mark.icon, "RIGHT", 2, 0)
			holder.marks[index] = mark
		end
		holders[plate] = holder
	end
	return holder
end

-- Puts marks ({ { kind, text }, ... }) beside a nameplate: a real one's, or Live Preview's sample
-- (UI/NameplateSamples.lua), at the side and size set.
local function Place(plate, marks)
	if #marks == 0 then
		if holders[plate] then
			holders[plate]:Hide()
		end
		return
	end
	local settings = ns.db.questMarks
	local holder = Holder(plate)
	holder:SetScale(settings.size or 1)
	holder:ClearAllPoints()
	if settings.side == "right" then
		holder:SetPoint("LEFT", plate, "RIGHT", 2, 0)
	else
		holder:SetPoint("RIGHT", plate, "LEFT", -2, 0)
	end
	for index, mark in ipairs(holder.marks) do
		local entry = marks[index]
		mark:ClearAllPoints()
		if settings.side == "right" then
			mark:SetPoint("LEFT", (index - 1) * 56, 0)
		else
			mark:SetPoint("RIGHT", -(index - 1) * 56, 0)
		end
		mark:SetShown(entry ~= nil)
		if entry then
			mark.icon:SetTexture(ICON[entry[1]])
			mark.text:SetText(entry[2])
			mark.kind = entry[1]
		end
	end
	holder:Show()
end
ns.PlaceQuestMarks = Place

local function Draw(unit)
	local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
	if not plate then
		return
	end
	local settings = ns.db.questMarks
	Place(plate, (settings.show and part.on and UnitCanAttack("player", unit)) and ns.QuestMarks(unit) or {})
end
ns.DrawQuestMarks = Draw

local shown = {} -- unit -> true while its nameplate is up
function ns.RedrawQuestMarks()
	for unit in pairs(shown) do
		Draw(unit)
	end
end

part.On("NAME_PLATE_UNIT_ADDED", function(_, unit)
	shown[unit] = true
	Draw(unit)
end)
part.On("NAME_PLATE_UNIT_REMOVED", function(_, unit)
	shown[unit] = nil
	local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
	if plate and holders[plate] then
		holders[plate]:Hide()
	end
end)
part.On("QUEST_LOG_UPDATE", ns.RedrawQuestMarks)
-- (Off: every mark hidden. On: the plates up now are found again, as their units, since plates came
-- and went unheard while it was off.)
function part.Disable()
	ns.RedrawQuestMarks()
end
function part.Enable()
	wipe(shown)
	for index = 1, 40 do
		local unit = "nameplate" .. index
		if UnitExists(unit) then
			shown[unit] = true
		end
	end
	ns.RedrawQuestMarks()
end
part.On("UNIT_QUEST_LOG_CHANGED", ns.RedrawQuestMarks)
