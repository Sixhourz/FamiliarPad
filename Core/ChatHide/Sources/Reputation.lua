local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
-- Reputation gains and losses, and new standings ("Friendly"), read from the
-- reputation lines chat shows. Changes with one faction add up in one row.
local GAINS = {'FACTION_STANDING_INCREASED_DOUBLE_BONUS', 'FACTION_STANDING_INCREASED_ACH_BONUS',
    'FACTION_STANDING_INCREASED_BONUS', 'FACTION_STANDING_INCREASED_ACCOUNT_WIDE', 'FACTION_STANDING_INCREASED'}
local LOSSES = {'FACTION_STANDING_DECREASED_ACCOUNT_WIDE', 'FACTION_STANDING_DECREASED'}
local STANDINGS = {'FACTION_STANDING_CHANGED_ACCOUNT_WIDE', 'FACTION_STANDING_CHANGED'}
local ICON = 'Interface\\Icons\\Achievement_Reputation_01'

-- Reaction index (1 Hated ... 8 Exalted) for a standing label such as "Friendly".
local function Reaction(label)
    for reaction = 1, 8 do
        if label == _G['FACTION_STANDING_LABEL' .. reaction] or label == _G['FACTION_STANDING_LABEL' .. reaction .. '_FEMALE'] then
            return reaction
        end
    end
end
-- Returns the faction and its signed change, or the faction, nil and its new standing.
function NS.ParseReputation(message)
    local sign, name, a, b = 1, NS.Feed.Match(message, GAINS)
    if not name then sign, name, a, b = -1, NS.Feed.Match(message, LOSSES) end
    if name then
        -- Some translations put the amount before the faction.
        local faction, amount = a, b
        if tonumber(a) and not tonumber(b) then faction, amount = b, a end
        amount = tonumber(amount)
        if amount then return faction, sign * amount end
        return
    end
    name, a, b = NS.Feed.Match(message, STANDINGS)
    if name then
        if Reaction(b) and not Reaction(a) then return a, nil, b end
        return b, nil, a
    end
end
local function FindFaction(name)
    if not (C_Reputation and C_Reputation.GetNumFactions and C_Reputation.GetFactionDataByIndex) then return end
    for i = 1, C_Reputation.GetNumFactions() do
        local data = C_Reputation.GetFactionDataByIndex(i)
        if data and data.name == name then return data end
    end
end

local reputation = NS.Feed.AddSource({
    id='reputation', label='Reputation',
    tip='Reputation gains and losses, and new standings such as Friendly. Changes with one faction add up.',
    events={'CHAT_MSG_COMBAT_FACTION_CHANGE'},
})
local function Change(faction, amount)
    local r, g, b = 1, .35, .35
    if amount >= 0 then
        local info = ChatTypeInfo and ChatTypeInfo.COMBAT_FACTION_CHANGE
        r, g, b = .5, .5, 1
        if info then r, g, b = info.r, info.g, info.b end
    end
    return {key='change\n' .. faction, faction=faction, count=amount, icon=ICON, r=r, g=g, b=b}
end
function reputation:OnEvent(_, message)
    if not self:Active() then return end
    local faction, amount, standing = NS.ParseReputation(message)
    if not faction then return end
    if amount then
        self:Push(Change(faction, amount))
    else
        local color = FACTION_BAR_COLORS and FACTION_BAR_COLORS[Reaction(standing) or 0]
        self:Push({key='standing\n' .. faction, faction=faction, standing=standing, icon=ICON,
            r=color and color.r, g=color and color.g, b=color and color.b})
    end
end
function reputation:Text(row)
    if row.standing then return row.standing .. ' with ' .. row.faction end
    return (row.count >= 0 and '+' or '') .. NS.Feed.Number(row.count) .. ' ' .. row.faction
end
function reputation:Tooltip(row, tip)
    tip:SetText(row.faction)
    local data = FindFaction(row.faction)
    if not data then return end
    local label = _G['FACTION_STANDING_LABEL' .. tostring(data.reaction)] or ''
    local span = (data.nextReactionThreshold or 0) - (data.currentReactionThreshold or 0)
    if span > 0 then
        label = label .. '  ' .. NS.Feed.Number(data.currentStanding - data.currentReactionThreshold) .. ' / ' .. NS.Feed.Number(span)
    end
    tip:AddLine(label, 1, 1, 1)
end
function reputation:Sample()
    local watched = C_Reputation and C_Reputation.GetWatchedFactionData and C_Reputation.GetWatchedFactionData()
    if watched and type(watched.name) == 'string' and watched.name ~= '' then return {Change(watched.name, 250)} end
end
