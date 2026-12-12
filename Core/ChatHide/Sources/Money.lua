local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
-- Coins you loot (your share in groups too) and quest reward money, added up in
-- one row while it stays on screen.
local MESSAGES = {'YOU_LOOT_MONEY_GUILD', 'LOOT_MONEY_SPLIT_GUILD', 'YOU_LOOT_MONEY', 'LOOT_MONEY_SPLIT'}
local UNITS = {{'GOLD_AMOUNT', 10000}, {'SILVER_AMOUNT', 100}, {'COPPER_AMOUNT', 1}}
local ICON = 'Interface\\Icons\\INV_Misc_Coin_01'

-- "1 Gold, 5 Silver, 3 Copper" (built from GOLD_AMOUNT and friends) becomes 10503.
function NS.ParseMoney(text)
    local total, found = 0, false
    for _, unit in ipairs(UNITS) do
        local format = _G[unit[1]]
        local amount = type(format) == 'string' and text:match(NS.Feed.Pattern(format, true))
        if amount then total, found = total + tonumber(amount) * unit[2], true end
    end
    if found then return total end
end
local function Coins(copper)
    if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then return C_CurrencyInfo.GetCoinTextureString(copper) end
    return string.format('%dg %ds %dc', math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100)
end

local money = NS.Feed.AddSource({
    id='money', label='Money',
    tip='Coins you loot, your share of group loot, and quest reward money. Amounts close together add up.',
    events={'CHAT_MSG_MONEY', 'QUEST_TURNED_IN'},
})
local function Entry(copper) return {key='money', count=copper, icon=ICON} end
function money:OnEvent(event, ...)
    if not self:Active() then return end
    local copper
    if event == 'QUEST_TURNED_IN' then
        copper = select(3, ...)
        if issecretvalue and issecretvalue(copper) then return end
    else
        local _, amount = NS.Feed.Match((...), MESSAGES)
        copper = amount and NS.ParseMoney(amount)
    end
    if type(copper) == 'number' and copper > 0 then self:Push(Entry(copper)) end
end
function money:Text(row) return Coins(row.count) end
function money:Tooltip(row, tip)
    tip:SetText('Money')
    tip:AddLine('+' .. Coins(row.count), 1, 1, 1)
    local total = GetMoney and GetMoney()
    if type(total) == 'number' and not (issecretvalue and issecretvalue(total)) then
        tip:AddLine('You have ' .. Coins(total), .8, .8, .8)
    end
end
function money:Sample() return {Entry(10503)} end
