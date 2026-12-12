local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
-- Quests you accept and turn in. Hovering an accepted quest lists its objectives.
local titles = {} -- quest titles seen this session, for turn-ins after a quest leaves the log

local quests = NS.Feed.AddSource({
    id='quests', label='Quests',
    tip='Quests you accept and turn in. Hover an accepted quest for its objectives.',
    events={'QUEST_ACCEPTED', 'QUEST_TURNED_IN'},
    options={{key='show', label='Show', values={'both', 'accepted', 'completed'},
        labels={'Both', 'Accepted', 'Turned in'}, default='both',
        tip='Which quest events appear in the feed.'}},
})
local function Title(questID)
    local title = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
    if type(title) == 'string' and title ~= '' then titles[questID] = title end
    return titles[questID]
end
-- Titles are remembered even while the source is off or chat is visible.
function quests:OnEvent(event, questID)
    if type(questID) ~= 'number' or (issecretvalue and issecretvalue(questID)) then return end
    local title = Title(questID)
    if not self:Active() then return end
    local accepted, show = event == 'QUEST_ACCEPTED', self:Get('show')
    if show == (accepted and 'completed' or 'accepted') then return end
    self:Push({key=(accepted and 'accepted' or 'done') .. questID, questID=questID, accepted=accepted,
        title=title, atlas=accepted and 'questnormal' or 'questturnin', r=1, g=.82, b=0})
end
function quests:Text(row)
    local format = row.accepted and ERR_QUEST_ACCEPTED_S or ERR_QUEST_COMPLETE_S
    if type(format) ~= 'string' then format = row.accepted and 'Quest accepted: %s' or '%s completed.' end
    return format:format(row.title or 'Quest')
end
function quests:Tooltip(row, tip)
    tip:SetText(row.title or 'Quest', 1, .82, 0)
    if not row.accepted then return end
    local objectives = C_QuestLog and C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(row.questID)
    for _, objective in ipairs(objectives or {}) do
        if type(objective.text) == 'string' and objective.text ~= '' then
            local shade = objective.finished and .5 or 1
            tip:AddLine(objective.text, shade, shade, shade)
        end
    end
end
