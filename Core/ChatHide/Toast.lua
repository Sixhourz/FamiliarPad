local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
-- Toasts: small cards above the chat button for messages from sources whose
-- Toast setting is on (Messages page), shown only while chat is hidden.
-- Left-click reveals chat like a Reveal rule, right-click dismisses, and
-- hovering pauses them. Clicks never switch chat tabs or open the chat box:
-- Blizzard's tab switch writes SELECTED_CHAT_FRAME, which the chat box reads
-- whenever you press Enter, so doing it from an addon can get secure commands
-- typed there (/target, /cast) blocked.
local Toast = {}
NS.Toast = Toast
local WIDTH, PAD, GAP, OFFSET, LINES = 260, 8, 4, 6, 3
local DISMISS, PULSE, SLIDE = .25, .4, 8
local db, button, onClick, isHidden, model, holder, up
local pool, labels = {}, {}
for _, entry in ipairs(NS.MessageSources) do labels[entry[1]] = entry[2] end

-- Blizzard can keep a sender or message secret from addons (in boss fights, for
-- example). Text fields may still display it, but nothing else may touch it:
-- no comparing, joining or measuring.
local function Secret(value) return issecretvalue ~= nil and issecretvalue(value) end

local function ChatColor(source)
    local info = ChatTypeInfo and (ChatTypeInfo[source] or ChatTypeInfo.SYSTEM)
    if info then return info.r, info.g, info.b end
    return 1, .82, 0
end
local function ClassColor(class)
    if type(class) ~= 'string' or Secret(class) then return end
    local color = C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(class)
        or RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if color then return color.r, color.g, color.b end
end
local function Height(fs, fallback, limit)
    local height = fs:GetStringHeight()
    if Secret(height) or type(height) ~= 'number' or height <= 0 then return fallback end
    return math.min(height, limit or height)
end

local function Click(frame, mouse)
    local row = frame.row
    if not row then return end
    if mouse == 'RightButton' then model:Dismiss(row, DISMISS)
    elseif onClick then onClick(row) end
end
local function CreateCard()
    local frame = CreateFrame('Button', nil, holder, 'BackdropTemplate')
    frame:SetWidth(WIDTH)
    frame:EnableMouse(true)
    frame:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    frame:SetBackdrop({bgFile='Interface\\Tooltips\\UI-Tooltip-Background', edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',
        tile=true, tileSize=16, edgeSize=14, insets={left=3, right=3, top=3, bottom=3}})
    frame:SetBackdropColor(.04, .05, .11, .92)
    frame.flash = frame:CreateTexture(nil, 'ARTWORK')
    frame.flash:SetPoint('TOPLEFT', 3, -3)
    frame.flash:SetPoint('BOTTOMRIGHT', -3, 3)
    frame.flash:SetColorTexture(1, 1, 1, .15)
    frame.label = frame:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    frame.label:SetPoint('TOPRIGHT', -PAD, -PAD - 1)
    frame.title = frame:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    frame.title:SetPoint('TOPLEFT', PAD, -PAD)
    frame.title:SetPoint('TOPRIGHT', frame.label, 'TOPLEFT', -6, 1)
    frame.title:SetJustifyH('LEFT')
    frame.title:SetWordWrap(false)
    frame.body = frame:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    frame.body:SetPoint('TOPLEFT', frame.title, 'BOTTOMLEFT', 0, -3)
    frame.body:SetWidth(WIDTH - 2 * PAD)
    frame.body:SetJustifyH('LEFT')
    frame.body:SetJustifyV('TOP')
    frame.body:SetWordWrap(true)
    frame.body:SetMaxLines(LINES)
    frame:SetScript('OnClick', Click)
    return frame
end
local function Refresh(row)
    local frame = row.frame
    frame:SetBackdropBorderColor(row.r, row.g, row.b, .9)
    frame.label:SetText(row.label or '')
    frame.label:SetTextColor(row.r, row.g, row.b)
    local title = row.title
    if Secret(title) then frame.title:SetText(title)
    else frame.title:SetText(row.count > 1 and (title or '') .. ' (' .. row.count .. ')' or title or '') end
    frame.title:SetTextColor(row.nr or row.r, row.ng or row.g, row.nb or row.b)
    if Secret(row.body) then frame.body:SetText(row.body) else frame.body:SetText(row.body or '') end
    local _, size = frame.body:GetFont()
    local line = (type(size) == 'number' and size or 12) + 2
    row.height = PAD + Height(frame.title, 14) + 3 + Height(frame.body, line * LINES, line * LINES) + PAD
    frame:SetHeight(row.height)
end
local function Acquire(row)
    local frame = table.remove(pool) or CreateCard()
    frame.row, row.frame = row, frame
    frame:SetAlpha(0)
    frame:Show()
    return frame
end
local function Release(row)
    local frame = row.frame
    if not frame then return end
    frame.row, row.frame = nil, nil
    frame:Hide()
    pool[#pool + 1] = frame
end
-- Above the chat button, or below it when the button sits high on the screen.
local function GrowsUp()
    local _, y = button:GetCenter()
    local height = UIParent:GetHeight()
    if type(y) ~= 'number' or type(height) ~= 'number' then return true end
    return y * button:GetEffectiveScale() / UIParent:GetEffectiveScale() < height * .6
end
-- Newest toast next to the button; older ones ease away from it.
local function Layout(elapsed)
    local grow = GrowsUp()
    if grow ~= up then
        up = grow
        holder:ClearAllPoints()
        if up then holder:SetPoint('BOTTOM', button, 'TOP', 0, OFFSET)
        else holder:SetPoint('TOP', button, 'BOTTOM', 0, -OFFSET) end
    end
    local rows, offset, ease = model.rows, 0, math.min(1, elapsed * 12)
    for i = #rows, 1, -1 do
        local row = rows[i]
        local frame = row.frame or Acquire(row)
        if row.dirty then
            row.dirty = false
            Refresh(row)
        end
        row.y = row.y and row.y + (offset - row.y) * ease or offset - SLIDE
        frame:ClearAllPoints()
        if up then frame:SetPoint('BOTTOM', holder, 'BOTTOM', 0, row.y)
        else frame:SetPoint('TOP', holder, 'TOP', 0, -row.y) end
        frame:SetAlpha(model:Alpha(row))
        frame.flash:SetAlpha(row.pulse and row.pulse / PULSE or 0)
        offset = offset + row.height + GAP
    end
end

-- source: the chat color key ('WHISPER', 'CHANNEL4', ...); ruleKey: the rule that
-- asked for the toast; then the CHAT_MSG_* event arguments.
function Toast.Message(event, source, ruleKey, message, sender, ...)
    if not (model and isHidden()) then return end
    local channelIndex, channelName = select(6, ...)
    local guid = select(10, ...)
    local known = type(guid) == 'string' and not Secret(guid) and guid ~= ''
    if known and UnitGUID and guid == UnitGUID('player') then return end
    local chatType = event:sub(10)
    local label = labels[chatType] or chatType
    if chatType == 'CHANNEL' and not Secret(channelIndex) and not Secret(channelName)
        and channelIndex and type(channelName) == 'string' and channelName ~= '' then
        label = channelIndex .. '. ' .. channelName
    end
    local r, g, b = ChatColor(source)
    local entry = {ruleKey=ruleKey, label=label, r=r, g=g, b=b, body=message, title=sender}
    if not Secret(sender) and type(sender) == 'string' then
        -- More lines from the same sender and channel update one toast.
        entry.key = source .. '\n' .. sender
        if Ambiguate then entry.title = Ambiguate(sender, 'none') end
        if known and GetPlayerInfoByGUID then entry.nr, entry.ng, entry.nb = ClassColor(select(2, GetPlayerInfoByGUID(guid))) end
    end
    if not Secret(message) and type(message) == 'string' and C_ChatInfo and C_ChatInfo.ReplaceIconAndGroupExpressions then
        entry.body = C_ChatInfo.ReplaceIconAndGroupExpressions(message)
    end
    return model:Push(entry, db.toastMax)
end

local function Sample()
    local r, g, b = ChatColor('WHISPER')
    local entry = {key='sample', ruleKey='WHISPER', label=labels.WHISPER, r=r, g=g, b=b,
        title=UnitName and UnitName('player') or 'You',
        body='This is how a whisper looks while chat is hidden. Click to open chat.'}
    if UnitClass then entry.nr, entry.ng, entry.nb = ClassColor(select(2, UnitClass('player'))) end
    model:Push(entry, db.toastMax)
end
-- A sample whisper toast, shown the next time chat is hidden (within a minute).
function Toast.Test() Toast.pending = GetTime() + 60 end

-- Called every frame from the addon's OnUpdate.
function Toast.Tick(elapsed)
    if not model then return end
    local active = isHidden() == true
    -- Visible chat already shows the messages, so any toasts fade out.
    if not active then model:Clear(DISMISS) end
    if Toast.pending then
        if active then
            Toast.pending = nil
            Sample()
        elseif GetTime() > Toast.pending then
            Toast.pending = nil
        end
    end
    if not model.rows[1] then return end
    local paused = false
    for _, row in ipairs(model.rows) do
        if row.frame and row.frame:IsMouseOver() then
            paused = true
            break
        end
    end
    local done = model:Tick(elapsed, paused, db.toastLife)
    if done then
        for _, row in ipairs(done) do Release(row) end
    end
    Layout(elapsed)
end

-- clicked(row) runs on a left-click (row.ruleKey names the message's rule);
-- hidden() tells whether chat is hidden right now.
function Toast.Init(saved, chatButton, clicked, hidden)
    db, button, onClick, isHidden = saved, chatButton, clicked, hidden
    if holder then return end
    model = NS.Feed.NewModel()
    Toast.model = model
    holder = CreateFrame('Frame', nil, UIParent)
    Toast.holder = holder
    holder:SetSize(WIDTH, 1)
    holder:SetFrameStrata('HIGH')
end
