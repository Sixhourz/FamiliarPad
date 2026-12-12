local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
-- Honor gains, added up in one row. This client prints two lines per gain: a
-- kill line ("Thrall dies, honorable kill ... (9 Honor Points)") and a currency
-- line ("You receive currency: [Honor Points] x9"). Only the currency line is
-- counted; the kill line names the last kill for the tooltip. Currencies leaves
-- honor to this source while it is on.
local KILLS = {'COMBATLOG_HONORGAIN', 'COMBATLOG_HONORGAIN_NO_RANK'}
local CURRENCY = {'CURRENCY_GAINED_MULTIPLE_BONUS', 'CURRENCY_GAINED_MULTIPLE', 'CURRENCY_GAINED'}
local consts = Constants and Constants.CurrencyConsts or {}
local HONOR_IDS = {[consts.HONOR_CURRENCY_ID or 1792]=true, [consts.CLASSIC_HONOR_CURRENCY_ID or 1901]=true,
    [consts.ACCOUNT_WIDE_HONOR_CURRENCY_ID or 1585]=true}
local lastVictim, lastRank

-- True for a currency link's data ("currency:1901:0") when it is honor.
function NS.IsHonorCurrency(data)
    return HONOR_IDS[tonumber(data and data:match('^currency:(%d+)'))] == true
end
-- Returns the victim and their rank ('' when the line has none) from a kill line.
function NS.ParseHonorKill(message)
    local name, a, b = NS.Feed.Match(message, KILLS)
    if name == 'COMBATLOG_HONORGAIN' then return a, b end
    if name then return a, '' end
end
local function Icon()
    local faction = UnitFactionGroup and UnitFactionGroup('player')
    return 'Interface\\Icons\\PVPCurrency-Honor-' .. (faction == 'Horde' and 'Horde' or 'Alliance')
end

local honor = NS.Feed.AddSource({
    id='honor', label='Honor',
    tip='Honor you earn, added up in one row. Hover for your last honorable kill.',
    events={'CHAT_MSG_COMBAT_HONOR_GAIN', 'CHAT_MSG_CURRENCY'},
})
function honor:OnEvent(event, message)
    if not self:Active() then return end
    if event == 'CHAT_MSG_COMBAT_HONOR_GAIN' then
        local victim, rank = NS.ParseHonorKill(message)
        if not victim then return end
        lastVictim, lastRank = victim, rank
        -- The kill line can come after the currency line: update the row if it is up.
        local row = self:Live('honor')
        if row then row.victim, row.rank, row.dirty = victim, rank, true end
        return
    end
    local link, data, count = NS.Feed.MatchLink(message, CURRENCY, 'currency')
    if not (link and NS.IsHonorCurrency(data)) then return end
    local info = ChatTypeInfo and ChatTypeInfo.COMBAT_HONOR_GAIN
    self:Push({key='honor', count=count, icon=Icon(), victim=lastVictim, rank=lastRank,
        r=info and info.r or .88, g=info and info.g or .79, b=info and info.b or .5})
end
function honor:Text(row) return '+' .. NS.Feed.Number(row.count) .. ' honor' end
function honor:Tooltip(row, tip)
    tip:SetText('Honor')
    tip:AddLine('+' .. NS.Feed.Number(row.count) .. ' gained', 1, 1, 1)
    if row.victim then
        tip:AddLine('Last kill: ' .. row.victim .. (row.rank and row.rank ~= '' and ' (' .. row.rank .. ')' or ''), .8, .8, .8)
    end
end
