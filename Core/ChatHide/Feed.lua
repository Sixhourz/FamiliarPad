local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
-- FamiliarPad's changes to the view only (the author, 12 Dec: "not consistent with the rest of the
-- design"; board ActivityFeed): each row is the Interact Prompt's plate (UI.InteractPrompt.DressPlate)
-- in FamiliarPad's text size, the picture's edge cut, and the feed is an Edit Mode piece ("Activity
-- Feed", Core/Pieces.lua) placed by chatHide.feedAt, with a sample that fades in while it is picked
-- (Feed.Preview). The model, the sources and the rules are Forever Chat Toggle's, unchanged.
-- Activity feed: while chat is hidden, short-lived rows appear where chat would
-- be. Sources (Sources\*.lua) turn game events into entries. This file merges
-- repeats, times rows out, lays them out and handles tooltips and clicks, and
-- Settings lists every registered source with its toggle and options.
local Feed = {sources={}, byId={},
    LIFETIMES={2,3,4,5,6,8,10,12,15,20,30}, ROWS={1,2,3,4,5,6,7,8,9,10}}
NS.Feed = Feed
local FADE_IN, FADE_OUT, DISMISS, PULSE, SLIDE, GAP = .2, .6, .25, .4, 8, 2
local QUESTION_MARK = 'Interface\\Icons\\INV_Misc_QuestionMark'
local TIMES = '\195\151' -- multiplication sign

function Feed.Number(n)
    if BreakUpLargeNumbers then return BreakUpLargeNumbers(n) end
    local text, found = tostring(math.floor(math.abs(n) + .5)), 0
    repeat text, found = text:gsub('^(%d+)(%d%d%d)', '%1,%2') until found == 0
    return n < 0 and '-' .. text or text
end

-- Blizzard builds chat lines from translated formats (LOOT_ITEM_SELF is "You
-- receive loot: %s."). Pattern turns one into a Lua pattern with a capture per
-- %s, %d or %.1f; anywhere=true leaves it unanchored, for searching inside text.
function Feed.Pattern(format, anywhere)
    local pattern = format:gsub('%%%d+%$', '%%')
    pattern = pattern:gsub('%%[%d%.]*([sdf])', {s='\1', d='\2', f='\3'})
    pattern = pattern:gsub('[%%%(%)%.%[%]%*%+%-%?%^%$]', '%%%0')
    pattern = pattern:gsub('\1', '(.+)'):gsub('\2', '(%%d+)'):gsub('\3', '([%%d%%.,]+)')
    if anywhere then return pattern end
    return '^' .. pattern .. '$'
end
local compiled = {}
-- Matches message against the named Blizzard formats, most specific first, and
-- returns the matching name with up to three captures. Messages Blizzard keeps
-- secret from addons never match.
function Feed.Match(message, names)
    if (issecretvalue and issecretvalue(message)) or type(message) ~= 'string' then return end
    for _, name in ipairs(names) do
        local format = _G[name]
        if type(format) == 'string' then
            local pattern = compiled[format]
            if not pattern then
                pattern = Feed.Pattern(format)
                compiled[format] = pattern
            end
            local a, b, c = message:match(pattern)
            if a ~= nil then return name, a, b, c end
        end
    end
end
-- For lines carrying one link and maybe a count ("You receive loot: %sx%d."):
-- returns the link, its data ("item:...") and the count.
function Feed.MatchLink(message, names, kind)
    local _, first, second = Feed.Match(message, names)
    if not first then return end
    -- Some translations put the count before the link.
    local link, count = first, second
    if second and second:find('|H', 1, true) then link, count = second, first end
    local data = link:match('|H(' .. kind .. ':[^|]+)|h')
    if data then return link, data, tonumber(count) or 1 end
end

-- The model is plain data, so tests drive it without frames.
local Model = {}
Model.__index = Model
function Feed.NewModel() return setmetatable({rows={}}, Model) end
function Model:Dismiss(row, duration)
    if not row.out then row.out, row.outFor = 0, duration or FADE_OUT end
end
function Model:Clear(duration)
    for _, row in ipairs(self.rows) do self:Dismiss(row, duration) end
end
-- A repeat of a live entry (same source and key) adds to its count instead of adding a row.
function Model:Push(entry, limit)
    local rows = self.rows
    if entry.key ~= nil then
        for _, row in ipairs(rows) do
            if not row.out and row.source == entry.source and row.key == entry.key then
                local count = row.count + (entry.count or 1)
                for k, v in pairs(entry) do row[k] = v end
                row.count, row.age, row.pulse, row.dirty = count, 0, PULSE, true
                return row
            end
        end
    end
    local row = {age=0, time=0, dirty=true}
    for k, v in pairs(entry) do row[k] = v end
    row.count = entry.count or 1
    rows[#rows + 1] = row
    local live = 0
    for i = #rows, 1, -1 do
        if not rows[i].out then
            live = live + 1
            if live > limit then self:Dismiss(rows[i], DISMISS) end
        end
    end
    return row
end
-- Ages rows unless paused and returns the rows that finished fading out.
function Model:Tick(elapsed, paused, life)
    local done
    for i = #self.rows, 1, -1 do
        local row = self.rows[i]
        row.time = row.time + elapsed
        if row.pulse then row.pulse = row.pulse > elapsed and row.pulse - elapsed or nil end
        if row.out then
            row.out = row.out + elapsed
            if row.out >= row.outFor then
                table.remove(self.rows, i)
                done = done or {}
                done[#done + 1] = row
            end
        elseif not paused then
            row.age = row.age + elapsed
            if row.age >= life then self:Dismiss(row, FADE_OUT) end
        end
    end
    return done
end
function Model:Alpha(row)
    local alpha = math.min(1, row.time / FADE_IN)
    if row.out then alpha = alpha * math.max(0, 1 - row.out / row.outFor) end
    return alpha
end

-- Sources. A source is a table with id, label, tip, events and
-- OnEvent(self, event, ...). Optional: options (steppers shown under its toggle
-- in Settings), default (false starts it off), Text, Tooltip and Sample.
-- Entries may carry key, count, icon or atlas, link and linkData, quality, text
-- and r, g, b, plus any fields the source's own Text and Tooltip read.
local Source = {}
Source.__index = Source
function Feed.AddSource(def)
    assert(type(def.id) == 'string' and not Feed.byId[def.id], 'feed sources need a unique id')
    setmetatable(def, Source)
    Feed.sources[#Feed.sources + 1] = def
    Feed.byId[def.id] = def
    return def
end
local function Saved(id)
    local feed = Feed.db and Feed.db.feed
    return feed and feed.sources[id]
end
function Feed.Get(id, key)
    local saved = Saved(id)
    if saved then return saved[key] end
end
function Feed.Set(id, key, value)
    local saved = Saved(id)
    if saved then saved[key] = value end
end
function Source:Get(key) return Feed.Get(self.id, key) end
-- Asks for chat's state right now: an entry arriving in the frame chat hid in still counts.
function Source:Active() return Feed.isHidden() and self:Get('enabled') == true end
-- Entries are dropped while chat is visible (chat already shows them) or while the source is off.
function Source:Push(entry)
    if not self:Active() then return end
    entry.source = self
    return Feed.model:Push(entry, Feed.db.feed.rows)
end
-- The live row with this key, so a source can add details without adding to its count.
function Source:Live(key)
    for _, row in ipairs(Feed.model and Feed.model.rows or {}) do
        if not row.out and row.source == self and row.key == key then return row end
    end
end
-- Row text and an optional count suffix.
function Source:Text(row)
    return row.link or row.text or '', row.count > 1 and TIMES .. Feed.Number(row.count) or nil
end

function Feed.InitDB(db)
    if type(db.feed) ~= 'table' then db.feed = {} end
    local feed = db.feed
    feed.life = type(feed.life) == 'number' and math.max(1, math.min(60, feed.life)) or 6
    feed.rows = type(feed.rows) == 'number' and math.max(1, math.min(10, math.floor(feed.rows + .5))) or 6
    if type(feed.sources) ~= 'table' then feed.sources = {} end
    for _, source in ipairs(Feed.sources) do
        local saved = feed.sources[source.id]
        if type(saved) ~= 'table' then
            saved = {}
            feed.sources[source.id] = saved
        end
        if type(saved.enabled) ~= 'boolean' then saved.enabled = source.default ~= false end
        for _, option in ipairs(source.options or {}) do
            if NS.IndexOf(option.values, saved[option.key], 0) == 0 then saved[option.key] = option.default end
        end
    end
end

-- View: a pool of row buttons stacked upward from the feed's place (the chat window's bottom-left
-- corner until it is moved in Edit Mode).
local holder
local pool = {}
local HEIGHT, ICON, TEXT, PAD_LEFT, PAD_RIGHT = 30, 20, 14, 16, 18 -- (FamiliarPad's text 14 on the prompt's plate)
local height = HEIGHT
Feed.WIDTH = 300 -- (the piece's box in Edit Mode: about as wide as a long row)
Feed.HEIGHT, Feed.GAP = HEIGHT, GAP

local function QualityColor(quality)
    local data = ColorManager and ColorManager.GetColorDataForItemQuality and ColorManager.GetColorDataForItemQuality(quality)
        or ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if data and data.r then return data.r, data.g, data.b end
    if data and data.color then return data.color:GetRGB() end
end

local function Enter(frame)
    local row = frame.row
    if not (row and (row.link or row.source.Tooltip)) then return end
    GameTooltip:SetOwner(frame, 'ANCHOR_RIGHT')
    if row.link then GameTooltip:SetHyperlink(row.link) else row.source:Tooltip(row, GameTooltip) end
    GameTooltip:Show()
end
local function Leave(frame)
    if GameTooltip:GetOwner() == frame then GameTooltip:Hide() end
end
local function Click(frame, button)
    local row = frame.row
    if not row or row.sample then return end
    if button == 'RightButton' then
        Feed.model:Dismiss(row, DISMISS)
        Leave(frame)
    -- Same as clicking the link in chat: a pinned tooltip, Shift links it, Ctrl
    -- previews it. Those windows open through ShowUIPanel, which Blizzard's
    -- controller focus manager follows, so with the controller UI on they would
    -- run it from this addon (see Gamepad.lua). Hovering still shows the tooltip.
    elseif row.linkData and not NS.Gamepad.Enabled() and SetItemRef then
        SetItemRef(row.linkData, row.link, button)
    end
end

local function CreateRow()
    local UI = ns.UI
    local frame = CreateFrame('Button', nil, holder)
    frame:EnableMouse(true)
    frame:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    frame:SetHeight(HEIGHT)
    UI.InteractPrompt.DressPlate(frame, HEIGHT)
    -- (A repeat lights the plate a moment: the game's gold, faint, inside its ends.)
    frame.flash = frame:CreateTexture(nil, 'BORDER')
    UI.Fill(frame.flash, { UI.COLOR.gold[1], UI.COLOR.gold[2], UI.COLOR.gold[3], 0.22 })
    frame.flash:SetPoint('TOPLEFT', PAD_LEFT - 6, -4)
    frame.flash:SetPoint('BOTTOMRIGHT', -(PAD_RIGHT - 6), 4)
    frame.icon = frame:CreateTexture(nil, 'ARTWORK')
    frame.icon:SetSize(ICON, ICON)
    frame.icon:SetPoint('LEFT', PAD_LEFT, 0)
    frame.border = frame:CreateTexture(nil, 'OVERLAY')
    frame.border:SetTexture('Interface\\Common\\WhiteIconFrame')
    frame.border:SetAllPoints(frame.icon)
    frame.text = UI.Text(frame, 'GameFontHighlight', UI.COLOR.text)
    local file, _, flags = frame.text:GetFont()
    if file then frame.text:SetFont(file, TEXT, flags) end
    frame.text:SetPoint('LEFT', frame.icon, 'RIGHT', 8, 0)
    frame.text:SetWordWrap(false)
    frame.count = UI.Text(frame, 'GameFontHighlight', UI.COLOR.muted)
    if file then frame.count:SetFont(file, TEXT, flags) end
    frame.count:SetPoint('LEFT', frame.text, 'RIGHT', 5, 0)
    frame:SetScript('OnEnter', Enter)
    frame:SetScript('OnLeave', Leave)
    frame:SetScript('OnClick', Click)
    return frame
end
local function Refresh(row)
    local frame = row.frame
    if row.atlas then
        frame.icon:SetTexCoord(0, 1, 0, 1)
        frame.icon:SetAtlas(row.atlas)
    else
        frame.icon:SetTexture(row.icon or QUESTION_MARK)
        frame.icon:SetTexCoord(.08, .92, .08, .92)
    end
    local r, g, b
    if row.quality then r, g, b = QualityColor(row.quality) end
    frame.border:SetShown(r ~= nil)
    if r then frame.border:SetVertexColor(r, g, b) end
    local text, suffix = row.source:Text(row)
    frame.text:SetText(text)
    frame.text:SetTextColor(row.r or 1, row.g or 1, row.b or 1)
    frame.count:SetText(suffix or '')
    local width = PAD_LEFT + ICON + 8 + (frame.text:GetStringWidth() or 0) + PAD_RIGHT
    if suffix then width = width + 5 + (frame.count:GetStringWidth() or 0) end
    frame:SetWidth(math.ceil(width))
end
local function Acquire(row)
    local frame = table.remove(pool) or CreateRow()
    frame.row, row.frame = row, frame
    frame:SetAlpha(0)
    frame:Show()
    return frame
end
local function Release(row)
    local frame = row.frame
    if not frame then return end
    Leave(frame)
    frame.row, row.frame = nil, nil
    frame:Hide()
    pool[#pool + 1] = frame
end
-- Newest row at the bottom, like chat. Rows ease into place as others come and go.
local function Layout(elapsed)
    local rows = Feed.model.rows
    local ease = math.min(1, elapsed * 12)
    for i, row in ipairs(rows) do
        local frame = row.frame or Acquire(row)
        if row.dirty then
            row.dirty = false
            Refresh(row)
        end
        local target = (#rows - i) * (height + GAP)
        row.y = row.y and row.y + (target - row.y) * ease or target - SLIDE
        frame:ClearAllPoints()
        frame:SetPoint('BOTTOMLEFT', holder, 'BOTTOMLEFT', 0, row.y)
        frame:SetAlpha(Feed.model:Alpha(row))
        frame.flash:SetAlpha(row.pulse and row.pulse / PULSE or 0)
    end
end

-- Called every frame from the addon's OnUpdate.
function Feed.Tick(elapsed)
    local model = Feed.model
    if not model then return end
    local active = Feed.isHidden() == true
    -- Visible chat already shows everything, so any rows fade out (not Edit Mode's sample).
    if not active and not Feed.previewing then model:Clear(DISMISS) end
    if Feed.pending then
        if active then
            Feed.pending = nil
            for _, source in ipairs(Feed.sources) do
                if source.Sample and source:Active() then
                    for _, entry in ipairs(source:Sample() or {}) do source:Push(entry) end
                end
            end
        elseif GetTime() > Feed.pending then
            Feed.pending = nil
        end
    end
    if not model.rows[1] then return end
    -- Hovering any row pauses every row's timer.
    local paused = false
    for _, row in ipairs(model.rows) do
        if row.frame and row.frame:IsMouseOver() then
            paused = true
            break
        end
    end
    local done = model:Tick(elapsed, paused or Feed.previewing, Feed.db.feed.life)
    if done then
        for _, row in ipairs(done) do Release(row) end
    end
    Layout(elapsed)
end
-- The feed's box: as tall as its rows, Feed.WIDTH wide; its rows stack up from its bottom left.
function Feed.Size()
    local rows = Feed.db and Feed.db.feed and Feed.db.feed.rows or 6
    return Feed.WIDTH, rows * HEIGHT + (rows - 1) * GAP
end
-- Where it is: Edit Mode's place (chatHide.feedAt, the box's middle from the screen's middle, scale with
-- it), else at the chat window's bottom left, where Forever Chat Toggle put it.
function Feed.Place()
    if not holder then return end
    local at = Feed.db and Feed.db.feedAt
    local scale = Feed.db and Feed.db.feedScale or 1
    local width, tall = Feed.Size()
    holder:SetScale(scale)
    holder:SetSize(width, tall)
    holder:ClearAllPoints()
    if at then holder:SetPoint('CENTER', UIParent, 'CENTER', at.x / scale, at.y / scale)
    elseif ChatFrame1 then holder:SetPoint('BOTTOMLEFT', ChatFrame1, 'BOTTOMLEFT', 0, 0)
    else holder:SetPoint('BOTTOMLEFT', UIParent, 'BOTTOMLEFT', 40, 140) end
end
-- Where it starts, before Edit Mode moves it: its bottom left on the chat window's (UIParent's units,
-- the box's middle from the screen's middle), else 40 in and 140 up.
function Feed.StartMiddle()
    local width, tall = Feed.Size()
    local left, bottom = 40, 140
    local frame = ChatFrame1
    if frame and frame.GetLeft and frame:GetLeft() and frame:GetBottom() then
        local ratio = (frame:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
        left, bottom = frame:GetLeft() * ratio, frame:GetBottom() * ratio
    end
    return left + width / 2 - UIParent:GetWidth() / 2, bottom + tall / 2 - UIParent:GetHeight() / 2
end
-- Edit Mode's sample while the piece is picked: every enabled source's sample (else a few made up),
-- shown with chat showing too, held still until the piece is let go, then gone at once.
function Feed.Preview(on)
    local model = Feed.model
    if not model then return end
    if not on then
        if Feed.previewing then
            Feed.previewing = nil
            for i = #model.rows, 1, -1 do
                local row = model.rows[i]
                if row.sample then
                    table.remove(model.rows, i)
                    Release(row)
                end
            end
        end
        return
    end
    if Feed.previewing then return end
    Feed.previewing = true
    for _, source in ipairs(Feed.sources) do
        if source.Sample and source:Get('enabled') == true then
            for _, entry in ipairs(source:Sample() or {}) do
                entry.source, entry.sample = source, true
                model:Push(entry, Feed.db.feed.rows)
            end
        end
    end
    Layout(0)
end
-- Sample entries from every enabled source, shown the next time chat is hidden (within a minute).
function Feed.Test() Feed.pending = GetTime() + 60 end

-- isHidden() tells whether chat is hidden right now.
function Feed.Init(db, isHidden)
    Feed.db, Feed.isHidden = db, isHidden
    Feed.InitDB(db)
    if Feed.listener then return end
    Feed.model = Feed.NewModel()
    holder = CreateFrame('Frame', nil, UIParent)
    Feed.holder = holder
    holder:SetFrameStrata('LOW')
    Feed.Place()
    local handlers, listener = {}, CreateFrame('Frame')
    Feed.listener = listener
    for _, source in ipairs(Feed.sources) do
        for _, event in ipairs(source.events or {}) do
            if not handlers[event] then
                handlers[event] = {}
                listener:RegisterEvent(event)
            end
            table.insert(handlers[event], source)
        end
    end
    listener:SetScript('OnEvent', function(_, event, ...)
        for _, source in ipairs(handlers[event]) do source:OnEvent(event, ...) end
    end)
end
