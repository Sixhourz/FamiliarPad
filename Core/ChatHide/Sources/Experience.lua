local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
-- Experience from any source (kills, quests, exploring), measured from the XP
-- bar so no chat text is read. Gains close together add up in one row.
local ICON = 'Interface\\Icons\\XP_Icon'
local last, lastMax, lastLevel

local xp = NS.Feed.AddSource({
    id='xp', label='Experience',
    tip='Experience from kills, quests and exploring. Gains close together add up in one row.',
    events={'PLAYER_ENTERING_WORLD', 'PLAYER_XP_UPDATE'},
})
local function Entry(amount)
    local info = ChatTypeInfo and ChatTypeInfo.COMBAT_XP_GAIN
    local r, g, b = .44, .44, 1
    if info then r, g, b = info.r, info.g, info.b end
    return {key='xp', count=amount, icon=ICON, r=r, g=g, b=b}
end
local function Secret(...)
    if not issecretvalue then return false end
    for i = 1, select('#', ...) do
        if issecretvalue((select(i, ...))) then return true end
    end
    return false
end
-- Keeps tracking while the source is off, so turning it back on doesn't report a jump.
function xp:OnEvent(event, unit)
    if event == 'PLAYER_XP_UPDATE' and unit ~= nil and unit ~= 'player' then return end
    local current, max, level = UnitXP('player'), UnitXPMax('player'), UnitLevel('player')
    if Secret(current, max, level) or type(current) ~= 'number' or type(max) ~= 'number' or type(level) ~= 'number' then
        last = nil
        return
    end
    if event == 'PLAYER_XP_UPDATE' and last then
        local gained
        if level > lastLevel then gained = lastMax - last + current
        elseif current >= last then gained = current - last
        else
            -- The bar wrapped before the new level was reported.
            gained, level = lastMax - last + current, level + 1
        end
        if gained > 0 then self:Push(Entry(gained)) end
    end
    last, lastMax, lastLevel = current, max, level
end
function xp:Text(row) return '+' .. NS.Feed.Number(row.count) .. ' XP' end
function xp:Tooltip(row, tip)
    tip:SetText('Experience')
    tip:AddLine('+' .. NS.Feed.Number(row.count) .. ' gained', 1, 1, 1)
    local current, max, level = UnitXP('player'), UnitXPMax('player'), UnitLevel('player')
    if not Secret(current, max, level) and type(max) == 'number' and max > 0 then
        tip:AddLine(string.format('Level %d: %s / %s (%d%%)', level, NS.Feed.Number(current), NS.Feed.Number(max),
            math.floor(current / max * 100)), .8, .8, .8)
    end
    local rested = GetXPExhaustion and GetXPExhaustion()
    if not Secret(rested) and type(rested) == 'number' and rested > 0 then
        tip:AddLine('Rested: ' .. NS.Feed.Number(rested), .4, .6, 1)
    end
end
function xp:Sample() return {Entry(120)} end
