local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
local State = {}
State.__index = State
NS.State = State

function State.New(db)
    return setmetatable({db=db, group=nil, override=nil, suppressed=false,
        durations={}, leases={}, held=false, notice=false, invite=false}, State)
end
function State:Hidden()
    if next(self.leases) then return false end
    if self.override ~= nil then return self.override end
    if self.held then return false end
    if self.invite and self:EventRule('invite').action == 'keep' and not self.suppressed then return false end
    if self.group and self:EventRule(self.group).action == 'keep' and not self.suppressed then return false end
    return self.db.hidden
end
function State:Manual(hidden)
    self.leases, self.held, self.suppressed = {}, false, hidden
    if self.group or self.invite then self.override = hidden
    else self.db.hidden = hidden; self.override = nil end
end
function State:EventRule(key)
    return NS.GetRule(self.db,key) or {action=self.db[key..'Mode'] or 'restore',glow='default'}
end
function State:Notify(category, source, rule)
    if rule then
        if rule.glow=='off' then return end
    elseif not self.db['notify_' .. category] then return end
    self.notice, self.noticeCategory, self.noticeSource = true, category, source
    self.noticeGlow = rule and rule.glow or 'default'
end
function State:Trigger(reason, mode, now, source)
    local key=reason=='group' and self.group or reason
    local rule=self:EventRule(key)
    if NS.GetRule(self.db,key) then mode=rule.action end
    if mode == 'off' or mode=='restore' then return end
    if mode == 'notify' or self.suppressed then
        self:Notify(reason, source or (self.group=='raid' and 'RAID' or 'PARTY'),rule); return
    end
    if mode=='keep' and reason=='leave' then self.held=true
    elseif mode == 'temporary' then
        local duration=rule.delay or self.db.delay
        self.leases[reason],self.durations[reason]=now+duration,duration
    end
end
function State:Invite(now)
    if not self.invite then
        -- A new invite is a new context. Repeated events cannot clear a manual choice.
        if not self.group then self.override, self.suppressed = nil, false end
        self.invite = true
    end
    self.cancelledOverride, self.cancelledUntil = nil, nil
    self:Trigger('invite', self.db.inviteMode, now)
end
function State:CancelInvite(now)
    if not self.invite then return end
    -- Some clients cancel the popup just before reporting the joined group.
    self.cancelledOverride, self.cancelledUntil = self.override, now + 3
    self.invite = false
    self.leases.invite = nil
    if not self.group then self.override, self.suppressed = nil, false end
end
function State:Group(kind, now)
    if kind == self.group then return end
    local joining = not self.group and kind
    if joining then
        local carry = self.invite and self.override or nil
        if self.invite and self.override == false then carry = false end
        if not self.invite and self.cancelledUntil and now <= self.cancelledUntil then carry = self.cancelledOverride end
        self.override, self.suppressed = carry, carry == true
    elseif not kind then
        self.override, self.suppressed = nil, false
    end
    self.group = kind
    self.invite, self.cancelledOverride, self.cancelledUntil = false, nil, nil
    self.leases, self.held = {typing=self.leases.typing}, false
    if kind then self:Trigger('group', self.db[kind .. 'Mode'], now)
    else self:Trigger('leave',nil,now,'SYSTEM') end
end
-- A reveal the player asked for (clicking a toast). Like typing, it shows chat
-- even while chat is manually hidden, and reading or typing keeps it open.
function State:Peek(now, duration)
    self.leases.toast, self.durations.toast = now + duration, duration
end
function State:Typing(now)
    if self.db.reveal then self.leases.typing = now + self.db.delay; self.durations.typing=self.db.delay end
end
function State:Tick(now, typing, reading)
    if not self.db.reveal then self.leases.typing = nil end
    for reason, expiry in pairs(self.leases) do
        if typing or reading or self.paused then self.leases[reason] = now + (self.durations[reason] or self.db.delay)
        elseif now >= expiry then self.leases[reason] = nil end
    end
    self.paused = typing or reading
end
function State:Resume(now)
    self.override, self.suppressed, self.held = nil, false, false
    self.leases = {}
    if self.group then self:Trigger('group', self.db[self.group .. 'Mode'], now) end
    if self.invite then self:Trigger('invite', self.db.inviteMode, now) end
end
function State:Seen()
    self.notice, self.noticeCategory, self.noticeSource = false, nil, nil
    self.noticeGlow=nil
end
function State:Message(category, now, source, ruleKey)
    local rule=NS.GetRule(self.db,ruleKey or source or '')
    if not rule then return end
    if rule.action=='off' then return end
    local hidden=self:Hidden()
    if hidden then self:Notify(category,source,rule) end
    if self.suppressed then return end
    local reason='message:'..(ruleKey or source)
    if rule.action=='temporary' then
        -- Unrelated visible chat is not converted into a temporary reveal.
        if hidden or (next(self.leases) and not self.leases[reason]) or (self.leases[reason] and rule.refresh) then
            local duration=rule.delay or self.db.delay
            self.leases[reason],self.durations[reason]=now+duration,duration
        end
    elseif rule.action=='keep' and (hidden or next(self.leases)) then self.held=true end
end
