local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
-- Currencies such as honor or tokens ("You receive currency: [Honor] x10."),
-- read from the same lines chat shows. Hover for the tooltip; clicking works
-- like the link in chat.
local MESSAGES = {'CURRENCY_GAINED_MULTIPLE_BONUS', 'CURRENCY_GAINED_MULTIPLE', 'CURRENCY_GAINED'}

local currency = NS.Feed.AddSource({
    id='currency', label='Currencies',
    tip='Currencies such as honor or tokens. Hover one for its tooltip; clicking works like the link in chat.',
    events={'CHAT_MSG_CURRENCY'},
})
function currency:OnEvent(_, message)
    if not self:Active() then return end
    local link, data, count = NS.Feed.MatchLink(message, MESSAGES, 'currency')
    if not link then return end
    -- Honor has its own row while that source is on (Honor.lua).
    if NS.IsHonorCurrency(data) and NS.Feed.Get('honor', 'enabled') then return end
    local info = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfoFromLink and C_CurrencyInfo.GetCurrencyInfoFromLink(link)
    self:Push({key=data:match('^currency:%d+') or data, link=link, linkData=data, count=count,
        icon=info and info.iconFileID, quality=info and info.quality})
end
