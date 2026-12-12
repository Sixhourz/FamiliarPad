local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
-- Items you loot, receive (quest rewards, purchases) or create, read from the
-- same loot messages chat shows. Other players' loot is ignored.
local MESSAGES = {'LOOT_ITEM_SELF_MULTIPLE', 'LOOT_ITEM_SELF', 'LOOT_ITEM_PUSHED_SELF_MULTIPLE', 'LOOT_ITEM_PUSHED_SELF',
    'LOOT_ITEM_CREATED_SELF_MULTIPLE', 'LOOT_ITEM_CREATED_SELF', 'LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE', 'LOOT_ITEM_BONUS_ROLL_SELF'}

-- Returns the item link, its "item:..." data and the count from one of your own
-- item messages.
function NS.ParseLoot(message) return NS.Feed.MatchLink(message, MESSAGES, 'item') end

local function Quality(link)
    local quality = C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(link)
    if not quality and C_Item and C_Item.GetItemInfo then quality = select(3, C_Item.GetItemInfo(link)) end
    return quality or tonumber(link:match('|cnIQ(%d+):'))
end

local items = NS.Feed.AddSource({
    id='items', label='Item pickups',
    tip='Items you loot, receive or create. Hover one for its tooltip; clicking works like the link in chat.',
    events={'CHAT_MSG_LOOT'},
    options={{key='minQuality', label='Minimum quality', values={0,1,2,3,4},
        labels={'Poor','Common','Uncommon','Rare','Epic'}, default=0,
        tip='Leaves lower-quality items out of the feed. Chat still lists them.'}},
})
local function Entry(link, data, count)
    local quality = Quality(link)
    if quality and quality < (items:Get('minQuality') or 0) then return end
    local icon = C_Item and C_Item.GetItemInfoInstant and select(5, C_Item.GetItemInfoInstant(link))
    return {key=data, link=link, linkData=data, count=count, quality=quality, icon=icon}
end
function items:OnEvent(_, message)
    if not self:Active() then return end
    local link, data, count = NS.ParseLoot(message)
    local entry = link and Entry(link, data, count)
    if entry then self:Push(entry) end
end
-- Up to two items from your bags for the preview.
function items:Sample()
    local entries, bags = {}, C_Container
    if not (bags and bags.GetContainerNumSlots and bags.GetContainerItemLink) then return entries end
    for bag = 0, 4 do
        for slot = 1, bags.GetContainerNumSlots(bag) or 0 do
            local link = bags.GetContainerItemLink(bag, slot)
            if issecretvalue and issecretvalue(link) then link = nil end
            local data = link and link:match('|H(item:[^|]+)|h')
            local entry = data and Entry(link, data, 1)
            if entry then
                entries[#entries + 1] = entry
                if #entries == 2 then return entries end
            end
        end
    end
    return entries
end
