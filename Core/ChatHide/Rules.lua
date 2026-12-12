local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
NS.MessageSources = {
 {'WHISPER','Whisper','whisper'}, {'BN_WHISPER','Battle.net whisper','whisper'},
 {'GUILD','Guild','guild'}, {'OFFICER','Officer','guild'},
 {'PARTY','Party','group'}, {'PARTY_LEADER','Party leader','group'},
 {'RAID','Raid','group'}, {'RAID_LEADER','Raid leader','group'}, {'RAID_WARNING','Raid warning','group'},
 {'INSTANCE_CHAT','Instance','group'}, {'INSTANCE_CHAT_LEADER','Instance leader','group'},
 {'SAY','Say','local'}, {'YELL','Yell','local'}, {'EMOTE','Emote','local'}, {'TEXT_EMOTE','Text emote','local'},
 {'CHANNEL','Public / custom channels','public'},
}
NS.EventSources={{'invite','Invite received'},{'party','Join party'},{'raid','Join raid'},{'leave','Leave group'}}

-- Choices shown as left/right spinners in Settings. Only the strings are saved.
NS.Actions={'off','notify','temporary','keep'}
NS.ActionLabels={'Ignore','Glow only','Reveal','Keep shown'}
NS.LeaveActions={'off','notify','temporary','keep','restore'}
NS.LeaveActionLabels={'Ignore','Glow only','Reveal','Keep shown','Restore solo'}
NS.RuleGlows={'default','off','steady','pulse'}
NS.RuleGlowLabels={'Default','Off','Steady','Pulse'}
NS.GlowStyles={'off','steady','pulse'}
NS.GlowStyleLabels={'Off','Steady','Pulse'}
function NS.IndexOf(list,value,fallback)
    for i,v in ipairs(list) do if v==value then return i end end
    return fallback or 1
end
function NS.ValueAt(list,index)
    local i=math.floor((tonumber(index) or 1)+.5)
    return list[math.max(1,math.min(#list,i))]
end

-- Factory rules for Blizzard's Defaults button; migration below keeps older choices.
local categoryDefaults={whisper='notify',guild='notify',group='notify',['local']='off',public='off'}
local eventDefaults={invite='temporary',party='keep',raid='keep',leave='restore'}
local toastDefaults={WHISPER=true,BN_WHISPER=true}
function NS.DefaultRule(key)
    if eventDefaults[key] then return {action=eventDefaults[key],glow='default',refresh=false,toast=false} end
    for _,entry in ipairs(NS.MessageSources) do
        if entry[1]==key then
            local action=categoryDefaults[entry[3]]
            return {action=action,glow=action=='off' and 'off' or 'default',refresh=false,toast=toastDefaults[key]==true}
        end
    end
    return {action='off',glow='default',refresh=false,toast=false}
end
function NS.InitRules(db)
    if type(db.rules)~='table' then db.rules={} end
    for _,entry in ipairs(NS.MessageSources) do
        if type(db.rules[entry[1]])~='table' then
            local enabled=db['notify_'..entry[3]]
            db.rules[entry[1]]={action=entry[3]=='whisper' and db.whisperMode or (enabled and 'notify' or 'off'),
                glow=enabled and 'default' or 'off', refresh=false}
        end
    end
    for _,entry in ipairs(NS.EventSources) do
        if type(db.rules[entry[1]])~='table' then
            db.rules[entry[1]]={action=entry[1]=='leave' and 'restore' or db[entry[1]..'Mode'],glow='default',refresh=false}
        end
    end
    for key,rule in pairs(db.rules) do
        if type(rule)=='table' then
            if rule.action~='off' and rule.action~='notify' and rule.action~='temporary' and rule.action~='keep' and not (key=='leave' and rule.action=='restore') then rule.action='off' end
            if rule.glow~='off' and rule.glow~='steady' and rule.glow~='pulse' then rule.glow='default' end
            if type(rule.delay)=='number' then rule.delay=math.max(.5,math.min(60,rule.delay)) else rule.delay=nil end
            rule.refresh=rule.refresh==true
            if type(rule.toast)~='boolean' then rule.toast=toastDefaults[key]==true end
        else db.rules[key]=nil end
    end
end
function NS.GetRule(db,key)
    return db.rules and (db.rules[key] or (key:sub(1,8)=='CHANNEL:' and db.rules.CHANNEL))
end
function NS.ChannelKey(name)
    if type(name)~='string' or (issecretvalue and issecretvalue(name)) or name=='' then return 'CHANNEL' end
    return 'CHANNEL:'..name:lower()
end
-- Channel-specific overrides from older versions still apply; Settings edits the shared rule.
function NS.ChannelOverrides(db)
    local keys={}
    for key in pairs(db.rules or {}) do
        if key:sub(1,8)=='CHANNEL:' then keys[#keys+1]=key end
    end
    table.sort(keys)
    return keys
end
