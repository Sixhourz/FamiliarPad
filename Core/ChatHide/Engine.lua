local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide
-- Hide Chat: Forever Chat Toggle 0.13.1 (the author's own add-on, commit 6c93039) inside FamiliarPad.
-- The author, 12 Dec 1:14 AM CT: "pretty flawless"; copy it over. This is its ForeverChatToggle.lua with
-- only the shell replaced (spec doc "Hide Chat: Forever Chat Toggle inside FamiliarPad"):
--   Copied as it is: CanChange, Busy, the fader, Typing, Reading, Register, Discover, Apply, Enforce,
--   Reveal, SetHidden, Resume, ToastClicked, GroupKind / SyncGroup, SettingChanged, the event handler,
--   the OnUpdate loop, CheckSuspendLoop, the load-time clamps and the session save over a reload.
--   Replaced: its saved table (settings in FamiliarPadDB.chatHide; hidden and the group override per
--   character in FamiliarPadCharDB.chatHide), its Blizzard Settings pages (FamiliarPad's Interface ›
--   Chat), its keybindings and /fct (Toggle Chat, /fpad chat ...), its dragged button (the Chat
--   Button, placed in Edit Mode) and its debug window (FamiliarPad's log). Old-version migrations
--   are dropped: the data is new.
--   Added: FamiliarPad's Chat Keyboard counts as typing (Typing, and UI/Chat.lua's Chat.Open).
-- It hides the game's chat with Hide() / Show(): a written exception to the rule on the game's
-- windows, with every guard Forever Chat Toggle has (CLAUDE.md, docs/GAME_FACTS.md).
-- With an older Forever Chat Toggle running its own engine, none of this starts: no frame, no hook
-- (NS.StandsDown). Forever Chat Toggle 0.14 steps aside for FamiliarPad instead.

local DEFAULT_X, DEFAULT_Y = -280, -180
local BUTTON_SIZE = 36
local defaults = { hidden=false, reveal=true, delay=3,
            inviteMode="temporary", partyMode="keep", raidMode="keep", whisperMode="notify",
            pauseReading=true, opacity=1, fade=false, fadeOpacity=0.25,
            notify_whisper=true, notify_group=true, notify_guild=true, notify_local=false, notify_public=false, notify_invite=true,
            glowStyle="pulse", glowIntensity=0.85, pulsePeriod=1.5, chatFadeDuration=0.2,
            toastLife=8, toastMax=3 }
NS.DEFAULTS = defaults
NS.DEFAULT_X, NS.DEFAULT_Y = DEFAULT_X, DEFAULT_Y

-- Saved: settings with the account's (ns.db.chatHide, with the Chat Button's place and scale),
-- the hidden choice and the group override with the character (ns.char.chatHide).
local CHARACTER = { hidden = true, session = true }
ns.defaults.chatHide = {}
for key, value in pairs(defaults) do
	if not CHARACTER[key] then ns.defaults.chatHide[key] = value end
end
ns.charDefaults.chatHide = { hidden = false }
-- The engine's one table, as Forever Chat Toggle had it: each key read from where it is kept.
local saved = setmetatable({}, {
	__index = function(_, key)
		if CHARACTER[key] then return ns.char.chatHide[key] end
		return ns.db.chatHide[key]
	end,
	__newindex = function(_, key, value)
		if CHARACTER[key] then ns.char.chatHide[key] = value else ns.db.chatHide[key] = value end
	end,
})

-- Forever Chat Toggle's Debug.lua, as FamiliarPad's log and one chat line.
NS.Debug = {
	Log = function(kind, detail) ns.Log("ui", "chat hide: %s %s", tostring(kind), tostring(detail or "")) end,
	Notice = function(text) ns.Print(text) end,
}

local driver
local db, button, model
local tracked, edits, chatFrames = {}, {}, {}
local concealed, changing = false, false
-- Work for the next OnUpdate. Settings setters never touch frames themselves,
-- and hiding waits while Busy().
local dirty, enforce = false, false
local placedX, placedY, placedScale
local Apply, Discover, Reveal
local EndStaleCompositions
local DemoKeeps -- (the guide's Hide Chat page: the choice to put back; below, with the demo)

local function CanChange(frame)
    return not (InCombatLockdown() and frame:IsProtected())
end

-- The activity feed and toasts only show while chat is hidden.
local function ChatHidden() return concealed end

-- In the Forever controller UI, Blizzard's focus manager tracks a chat window
-- while its edit box has focus. Hiding it then would run that manager from this
-- addon and Blizzard would block its own controller actions. Settings is left
-- alone the same way.
local function Busy()
    if SettingsPanel and SettingsPanel:IsShown() then return true end
    if not NS.Gamepad.Enabled() then return false end
    for edit in pairs(edits) do
        if edit:HasFocus() then return true end
    end
    for frame in pairs(chatFrames) do
        if NS.Gamepad.Managed(frame) then return true end
    end
    return false
end

-- Reveals always go through; hides wait until nothing is busy.
local fader=NS.NewFade(function(frame, show)
    return CanChange(frame) and (show or not Busy())
end)

-- (FamiliarPad: its Chat Keyboard is typing too, while it is open for chat and not asking for a name.)
local function Keyboard()
    local Chat = ns.UI and ns.UI.Chat
    local frame = Chat and Chat.Frame and Chat.Frame()
    return frame ~= nil and frame:IsShown() and not Chat.Asking()
end

-- (FamiliarPad, the author's log 16 Dec: a chat box marked as opened with the pad at login, then left
-- without focus and still shown, as Forever keeps it, stayed "typing" for the whole session, so no hide
-- ever went through. A pad-opened chat box keeps its mark through a focus loss while the game still
-- holds chat in its window list, as before; once the box has had no focus and chat is out of that list
-- for STALE_TYPING seconds, the mark ends.)
local STALE_TYPING = 1
local staleSince = {}
local function ChatInWindowList()
    for frame in pairs(chatFrames) do
        if NS.Gamepad.Managed(frame) then return true end
    end
    return false
end
function EndStaleCompositions()
    local now = GetTime()
    for edit in pairs(edits) do
        if NS.Gamepad.Composing(edit) and not edit:HasFocus() and not ChatInWindowList() then
            staleSince[edit] = staleSince[edit] or now
            if now - staleSince[edit] >= STALE_TYPING then
                NS.Gamepad.EndComposition(edit)
                staleSince[edit] = nil
                ns.Log("ui", "chat hide: %s no longer typing (no focus, chat out of the game's window list)", edit.GetName and edit:GetName() or "a chat box")
            end
        else
            staleSince[edit] = nil
        end
    end
end

local function Typing()
    for edit in pairs(edits) do
        if edit:IsShown() and (edit:HasFocus() or NS.Gamepad.Composing(edit)) then return true end
    end
    return Keyboard()
end

local function GlowStyle()
    return model.noticeGlow and model.noticeGlow~='default' and model.noticeGlow or db.glowStyle
end
local function UpdateIcon()
    if not button then return end
    button.off:SetShown(concealed)
    button.icon:SetDesaturated(concealed)
    button.glow:SetShown(model.notice and GlowStyle() ~= "off")
end

-- (FamiliarPad: the place and scale come from Edit Mode's piece, Core/Pieces.lua.)
local function Where()
    local at = ns.db.chatHide.at
    return at and at.x or DEFAULT_X, at and at.y or DEFAULT_Y, ns.db.chatHide.scale or 1
end
local function PlaceButton()
    if not button then return end
    local x, y, scale = Where()
    if placedX == x and placedY == y and placedScale == scale then return end
    placedX, placedY, placedScale = x, y, scale
    button:SetScale(scale)
    button:ClearAllPoints()
    button:SetPoint("CENTER", UIParent, "CENTER", x / scale, y / scale)
end
NS.PlaceButton = function() placedX = nil; PlaceButton() end

local function Appearance()
    if not button then return end
    PlaceButton()
    button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    button.icon:SetSize(BUTTON_SIZE * 0.72, BUTTON_SIZE * 0.72)
    local alert = model.notice and GlowStyle() ~= "off"
    if alert then
        local info = ChatTypeInfo and (ChatTypeInfo[model.noticeSource or "SYSTEM"] or ChatTypeInfo.SYSTEM)
        local r, g, b = 1, 0.75, 0.1
        if info then r, g, b = info.r, info.g, info.b end
        button.glow:SetVertexColor(r, g, b, 1)
        local strength = db.glowIntensity
        if GlowStyle() == "pulse" then
            strength = strength * (0.3 + 0.7 * (0.5 + 0.5 * math.sin(GetTime() * 2 * math.pi / db.pulsePeriod)))
        end
        button.glow:SetAlpha(strength)
    end
    local alpha = db.opacity
    if db.fade and not button:IsMouseOver() and not NS.Gamepad.Focused(button) and not alert then
        alpha = math.min(alpha, db.fadeOpacity)
    end
    button:SetAlpha(alpha)
end

local function Reading()
    if concealed or not db.pauseReading then return false end
    for frame in pairs(chatFrames) do
        if frame:IsVisible() then
            if frame:IsMouseOver() or NS.Gamepad.Focused(frame) then return true end
            if frame.GetScrollOffset then
                local ok, offset = pcall(frame.GetScrollOffset, frame)
                if ok and type(offset) == "number" and offset > 0 then return true end
            end
        end
    end
    return false
end

local function Register(frame, isEdit)
    if not frame or tracked[frame] then return end
    tracked[frame] = { edit = isEdit, restore = false }
    if isEdit then
        edits[frame] = true
        NS.Gamepad.TrackEdit(frame)
        ns.HookScript(frame, "OnEditFocusGained", function() Reveal() end, "chat hide: edit box focus")
        -- A post-hook works even when a hidden chat parent prevents OnShow.
        ns.Hook(frame, "Show", function()
            if not changing then Reveal() end
        end, "chat hide: edit box Show")
    else
        ns.HookScript(frame, "OnShow", function(self)
            if concealed and not changing and CanChange(self) then
                if Busy() then enforce = true; return end
                tracked[self].restore = true
                self:Hide()
            end
        end, "chat hide: chat frame OnShow")
    end
    if concealed and CanChange(frame) then
        if Busy() then enforce = true; return end
        tracked[frame].restore = frame:IsShown() and not isEdit
        changing = true
        frame:Hide()
        changing = false
    end
end

Discover = function()
    for _, name in ipairs({ "ChatFrameMenuButton", "ChatFrameChannelButton",
        "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton",
        "QuickJoinToastButton", "FriendsMicroButton", "SocialsMicroButton",
        "GeneralDockManager", "ChatAlertFrame" }) do
        Register(_G[name])
    end
    local names = {}
    for _, name in ipairs(CHAT_FRAMES or {}) do names[name] = true end
    for i = 1, (NUM_CHAT_WINDOWS or 10) do names["ChatFrame" .. i] = true end
    for name in pairs(names) do
        local frame = _G[name]
        Register(frame)
        if frame then chatFrames[frame] = true end
        for _, suffix in ipairs({ "Tab", "ButtonFrame", "ResizeButton" }) do
            Register(_G[name .. suffix])
        end
        Register(_G[name .. "EditBox"] or (frame and frame.editBox), true)
    end
end

Apply = function()
    if not db then return end
    local hide = model:Hidden()
    if not hide then model:Seen() end
    if hide == concealed then UpdateIcon(); return end
    if hide and Busy() then
        -- Retried from OnUpdate once chat and Settings no longer have focus.
        -- (FamiliarPad: why, once each time a hide starts waiting; read only.)
        if not dirty then ns.Log("ui", "chat hide: hide waits (%s)", NS.Why()) end
        dirty = true
        UpdateIcon()
        return
    end
    concealed = hide
    changing = true
    local targets={}
    for frame,state in pairs(tracked) do
        if CanChange(frame) then
            if hide then
                state.restore=frame:IsShown() and not state.edit
                if frame:IsShown() or fader.active[frame] then targets[frame]=true end
                if state.edit then NS.Gamepad.EndComposition(frame);frame:ClearFocus() end
            elseif state.restore then targets[frame]=true;state.restore=false end
        end
    end
    for frame in pairs(targets) do
        -- Nested chat controls inherit their parent's alpha. Animate only the
        -- outermost targeted frame so opacity isn't multiplied through the tree.
        local parent=frame:GetParent()
        local inherited=false
        while parent do
            if targets[parent] then inherited=true;break end
            parent=parent:GetParent()
        end
        fader:Start(frame,not hide,NS.demoFade or db.chatFadeDuration,not inherited)
    end
    changing = false
    UpdateIcon()
    ns.Log("ui", "chat hide: chat %s", hide and "hidden" or "shown")
    ns.Send("CHAT_HIDE_CHANGED", hide)
end

-- Re-applies concealment to frames that changed while combat or Busy() blocked it.
local function Enforce()
    if Busy() then return false end
    changing = true
    for frame, state in pairs(tracked) do
        if CanChange(frame) and not fader.active[frame] then
            if concealed then
                if frame:IsShown() and not (state.edit and (frame:HasFocus() or NS.Gamepad.Composing(frame))) then
                    state.restore = not state.edit
                    frame:Hide()
                end
            elseif state.restore then
                frame:Show()
                state.restore = false
            end
        end
    end
    changing = false
    return true
end

Reveal = function(force)
    if not db or changing then return end
    if not force and not Typing() then return end
    if not db.reveal and concealed then
        -- Typing reveal is off, so chat stays hidden. With a controller the edit
        -- box is left alone: clearing its focus runs Blizzard's focus manager.
        if NS.Gamepad.Enabled() then return end
        changing = true
        for edit in pairs(edits) do
            if CanChange(edit) then NS.Gamepad.EndComposition(edit);edit:ClearFocus(); edit:Hide() end
        end
        changing = false
        return
    end
    model:Typing(GetTime())
    Apply()
end
NS.Reveal = function(force) Reveal(force) end

local function SetHidden(hidden)
    model:Manual(hidden)
    Apply()
end

local function Resume()
    model:Resume(GetTime())
    Apply()
end

-- Clicking a toast shows chat for that channel's reveal duration.
local function ToastClicked(row)
    local rule = row.ruleKey and NS.GetRule(db, row.ruleKey)
    model:Peek(GetTime(), rule and rule.delay or db.delay)
    Apply()
end

local function GroupKind()
    if IsInRaid and IsInRaid() then return "raid" end
    if IsInGroup and IsInGroup() then return "party" end
end
local function SyncGroup() model:Group(GroupKind(), GetTime()) end

-- Settings changes only update state; frames follow on the next OnUpdate pass.
local function SettingChanged(key)
    if not model then return end
    if key == "reveal" and not db.reveal then model.leases.typing = nil end
    if key == "delay" then
        for reason in pairs(model.leases) do model.leases[reason] = GetTime() + (model.durations[reason] or db.delay) end
    elseif key == "rules" then
        model.leases={typing=model.leases.typing}
        model.held=false
        model:Seen()
    end
    -- Settings changes never silently clear a manual override.
    dirty = true
end
NS.SettingChanged = SettingChanged

-- The load-time checks of Forever Chat Toggle's ADDON_LOADED, on FamiliarPad's table: every value of
-- the right type and inside its range. (Also after a reset or a copy.)
local function Clamp()
    if db.glowStyle ~= "off" and db.glowStyle ~= "steady" and db.glowStyle ~= "pulse" then db.glowStyle = "pulse" end
    for key, value in pairs(defaults) do
        if type(db[key]) ~= type(value) then db[key] = value end
    end
    for _, key in ipairs({"inviteMode", "partyMode", "raidMode", "whisperMode"}) do
        if db[key] ~= "off" and db[key] ~= "notify" and db[key] ~= "temporary" and db[key] ~= "keep" then db[key] = defaults[key] end
    end
    db.delay = math.max(0.5, math.min(60, db.delay))
    db.opacity = math.max(0.2, math.min(1, db.opacity))
    db.fadeOpacity = math.max(0.1, math.min(1, db.fadeOpacity))
    db.glowIntensity = math.max(0.1, math.min(1, db.glowIntensity))
    db.pulsePeriod = math.max(0.5, math.min(5, db.pulsePeriod))
    db.chatFadeDuration=math.max(0,math.min(1,db.chatFadeDuration))
    db.toastLife = math.max(1, math.min(60, db.toastLife))
    db.toastMax = math.max(1, math.min(5, math.floor(db.toastMax + 0.5)))
    NS.InitRules(db)
    NS.Feed.InitDB(db)
end
NS.Clamp = function() if db then Clamp() end end

-- Everything back to Forever Chat Toggle's defaults (FamiliarPad's Reset box asks first). The
-- tables stay the ones the pages read.
function NS.ResetDefaults()
    local settings = ns.db.chatHide
    for key in pairs(settings) do settings[key] = nil end
    for key, value in pairs(ns.defaults.chatHide) do settings[key] = value end
    if not db then return end
    Clamp()
    model = NS.State.New(db)
    NS.model = model
    SyncGroup()
    dirty = true
end

-- The settings table the pages read, with its rules and feed tables made (also before login).
function NS.Settings()
    local settings = ns.db.chatHide
    NS.InitRules(settings)
    NS.Feed.InitDB(settings)
    return settings
end

-- Copy From Forever Chat Toggle (spec: one row, shown while it is loaded): this character's rules,
-- times, feed and toast settings into the FamiliarPad profile, through the same clamps. Its button's
-- place and size are not copied (the Chat Button is placed in Edit Mode), nor its hidden choice.
local NOT_COPIED = { hidden = true, session = true, x = true, y = true, locked = true, size = true }
local function Copy(value)
    if type(value) ~= "table" then return value end
    local out = {}
    for key, inner in pairs(value) do out[key] = Copy(inner) end
    return out
end
function NS.CopyFromFCT()
    local from = ForeverChatToggleDB
    if type(from) ~= "table" then return 0 end
    local settings, count = ns.db.chatHide, 0
    for key, value in pairs(defaults) do
        if not NOT_COPIED[key] and type(from[key]) == type(value) then
            settings[key] = from[key]
            count = count + 1
        end
    end
    for _, key in ipairs({ "rules", "feed" }) do
        if type(from[key]) == "table" then
            settings[key] = Copy(from[key])
            count = count + 1
        end
    end
    NS.Settings()
    if db then
        Clamp()
        SettingChanged("rules")
    end
    ns.Log("ui", "chat hide: copied %d settings from Forever Chat Toggle", count)
    return count
end

-- In the Forever controller UI, Blizzard's "AddOn blocked" popup re-triggers
-- itself through the controller focus manager until the client freezes. While
-- the controller UI is on, the block is recorded and announced instead.
-- (FamiliarPad: one line in chat and the log, Core/Log.lua's taint listener writes the block itself.)
local skipped = false
local function SkippedPopup(addon)
    NS.Debug.Log("POPUP_SKIPPED", "addon=" .. ((ns.Secret(addon) or addon == nil) and "?" or tostring(addon)))
    if skipped then return end
    skipped = true
    ns.Print("The game blocked an action from %s. Its pop-up was skipped: with the pad it can freeze the game. /reload if the pad misbehaves.",
        (ns.Secret(addon) or addon == nil) and "an add-on" or tostring(addon))
end
local function GuardBlockedPopup()
    if type(GameEvent) ~= "table" or type(GameEvent.HandleAddonActionForbidden) ~= "function" then return end
    local showPopup = GameEvent.HandleAddonActionForbidden
    GameEvent.HandleAddonActionForbidden = function(...)
        if NS.Gamepad.Enabled() then
            SkippedPopup(select(3, ...))
            return
        end
        return showPopup(...)
    end
end

-- Interface › Chat (FamiliarPad's window), out of a fight as the window is.
local function OpenSettings()
    if InCombatLockdown() then ns.Print("Interface › Chat opens after the fight."); return end
    if ns.UI and ns.UI.Open then ns.UI.Open("Interface", "Chat") end
end

-- The Chat Button: Forever Chat Toggle's floating button, placed in FamiliarPad Edit Mode (no drag).
local function CreateButton()
    button = CreateFrame("Button", nil, ns.Layer)
    NS.button = button
    button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    PlaceButton()
    button:SetFrameStrata("HIGH")
    button:SetClampedToScreen(true)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetNormalTexture("Interface\\Buttons\\UI-Quickslot2")
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("CENTER")
    button.icon:SetSize(26, 26)
    button.icon:SetTexture("Interface\\GossipFrame\\GossipGossipIcon")
    button.off = button:CreateTexture(nil, "OVERLAY")
    button.off:SetAllPoints()
    button.off:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    button.glow = button:CreateTexture(nil, "OVERLAY")
    button.glow:SetAllPoints()
    button.glow:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    button.glow:SetBlendMode("ADD")
    button.glow:SetVertexColor(1, 0.75, 0.1, 0.8)
    button:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then OpenSettings() else NS.Toggle() end
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Hide Chat")
        GameTooltip:AddLine("Chat: " .. (concealed and "Hidden" or (next(model.leases) and "Shown for now" or "Shown")), 1, 1, 1)
        GameTooltip:AddLine("Left-Click: Hide or Show", 0.8, 0.8, 0.8)
        GameTooltip:AddLine("Right-Click: Interface › Chat", 0.8, 0.8, 0.8)
        if model.suppressed then GameTooltip:AddLine("Automatic Reveals: Paused", 1, 0.8, 0.2) end
        if model.notice then GameTooltip:AddLine("New: " .. (model.noticeSource or "Message"), 1, 0.8, 0.2) end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    UpdateIcon()
end

local messageCategories = {
    CHAT_MSG_WHISPER="whisper", CHAT_MSG_BN_WHISPER="whisper",
    CHAT_MSG_PARTY="group", CHAT_MSG_PARTY_LEADER="group",
    CHAT_MSG_RAID="group", CHAT_MSG_RAID_LEADER="group", CHAT_MSG_RAID_WARNING="group",
    CHAT_MSG_INSTANCE_CHAT="group", CHAT_MSG_INSTANCE_CHAT_LEADER="group",
    CHAT_MSG_GUILD="guild", CHAT_MSG_OFFICER="guild",
    CHAT_MSG_SAY="local", CHAT_MSG_YELL="local", CHAT_MSG_EMOTE="local", CHAT_MSG_TEXT_EMOTE="local",
    CHAT_MSG_CHANNEL="public",
}

-- Forever Chat Toggle's ADDON_LOADED setup, at FamiliarPad's login (every add-on is loaded by then).
local function Start()
    db = saved
    Clamp()
    -- Before Settings: the Activity feed page lists the feed's sources and reads db.feed.
    NS.Feed.Init(db, ChatHidden)
    model = NS.State.New(db)
    NS.model = model
    GuardBlockedPopup()
    CreateButton()
    NS.Toast.Init(db, button, ToastClicked, ChatHidden)
    Discover()
    if type(ChatEdit_ActivateChat) == "function" then ns.Hook("ChatEdit_ActivateChat", function(edit) NS.Gamepad.BeginComposition(edit);Reveal(true) end, "chat hide: ChatEdit_ActivateChat") end
    if type(DeclineGroup) == "function" then
        ns.Hook("DeclineGroup", function() model:CancelInvite(GetTime()); Apply() end, "chat hide: DeclineGroup")
    end
    for _, func in ipairs({ "FCF_OpenNewWindow", "FCF_OpenTemporaryWindow" }) do
        if type(_G[func]) == "function" then ns.Hook(func, Discover, "chat hide: " .. func) end
    end
    Appearance()
end

local function OnEvent(_, event, name, ...)
    if model then
        if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
            SyncGroup()
            if event == "PLAYER_ENTERING_WORLD" and db.session then
                -- Preserve a group override over /reload if still in the same kind of group.
                if db.session.group == model.group and model.group and type(db.session.override) == "boolean" then
                    model.override = db.session.override
                    model.suppressed = model.override
                    model.leases = {}
                end
                db.session = nil
            end
            Discover()
        elseif event == "PARTY_INVITE_REQUEST" then model:Invite(GetTime())
        elseif event == "PARTY_INVITE_CANCEL" then model:CancelInvite(GetTime())
        elseif messageCategories[event] then
            local source = event:sub(10)
            if event == "CHAT_MSG_CHANNEL" then
                local channel = select(7, ...) -- event argument 8: local channel number
                if type(channel) == "number" and not (issecretvalue and issecretvalue(channel)) then
                    source = "CHANNEL" .. tostring(channel)
                end
            end
            local ruleKey=source
            if event=="CHAT_MSG_CHANNEL" then
                local channel=select(7,...)
                local channelName
                if type(channel)=="number" and not (issecretvalue and issecretvalue(channel)) then
                    if GetChannelList then
                        local joined={GetChannelList()}
                        for i=1,#joined,3 do
                            if joined[i]==channel then channelName=joined[i+1];break end
                        end
                    end
                    if not channelName and GetChannelName then local _,name=GetChannelName(channel);channelName=name end
                end
                ruleKey=NS.ChannelKey(channelName or select(8,...))
            end
            model:Message(messageCategories[event], GetTime(), source, ruleKey)
            -- Toasts only while chat stays hidden; a rule that reveals chat shows the message there.
            local rule = NS.GetRule(db, ruleKey)
            if rule and rule.toast and model:Hidden() then NS.Toast.Message(event, source, ruleKey, name, ...) end
        elseif event == "PLAYER_LOGOUT" then
            -- (FamiliarPad: the guide's Hide Chat page held aside the player's own choice; that one is kept.)
            local override = model.override
            if NS.demoKept then override = DemoKeeps() end
            db.session = model.group and {group=model.group, override=override} or nil
        elseif event == "ADDON_LOADED" then Discover()
        elseif event == "PLAYER_REGEN_ENABLED" then enforce = not Enforce()
        end
    end
    if model then Apply(); Appearance() end
end

local elapsedSinceCheck, sinceLoopCheck, loopWarned = 0, 0, false
-- Read-only watch for Blizzard's circular controller suspend chain (see Gamepad.lua).
local function CheckSuspendLoop()
    if not NS.Gamepad.Enabled() then loopWarned = false; return end
    local looped, depth = NS.Gamepad.SuspendLoop()
    if looped and not loopWarned then
        loopWarned = true
        NS.Debug.Log("SUSPEND_LOOP", "depth=" .. depth, true)
        NS.Debug.Notice("The game's controller interface will freeze the game at the next menu or pop-up: /reload now, before pressing {menu}.")
        model.leases.warning, model.durations.warning = GetTime() + 20, 20
        dirty = true
    elseif not looped then
        loopWarned = false
    end
end

local function OnUpdate(_, elapsed)
    if not model then return end
    fader:Tick(elapsed)
    NS.Feed.Tick(elapsed)
    NS.Toast.Tick(elapsed)
    sinceLoopCheck = sinceLoopCheck + elapsed
    if sinceLoopCheck >= 1 then sinceLoopCheck = 0; CheckSuspendLoop() end
    elapsedSinceCheck = elapsedSinceCheck + elapsed
    if elapsedSinceCheck < 0.05 then return end
    elapsedSinceCheck = 0
    if enforce and Enforce() then enforce = false end
    if concealed and not Busy() then
        for edit in pairs(edits) do
            if edit:IsShown() and not edit:HasFocus() and not NS.Gamepad.Composing(edit) and not fader.active[edit] and CanChange(edit) then edit:Hide() end
        end
    end
    EndStaleCompositions()
    if next(model.leases) then
        model:Tick(GetTime(), Typing(), Reading())
        dirty = true
    end
    if dirty then
        dirty = false
        Apply()
    end
    Appearance()
end

---------------------------------------------------------------------------
-- FamiliarPad's side: starting, standing down, the switch and /fpad chat.

-- FamiliarPad comes first (the author, 12 Dec 5:09 PM CT: "Familiar pad takes precedence ... as if it's
-- basically using native"). Forever Chat Toggle 0.14 and later steps aside when FamiliarPad is loaded
-- (it loads after FamiliarPad: OptionalDeps), making no button, hook, feed or toast, so this engine runs
-- as if it were alone. An older Forever Chat Toggle can't step aside: it has made its own button
-- (ForeverChatToggleButton) by PLAYER_LOGIN, and two engines would fight over the same frames, so only
-- then does this one stand down, and Toggle Chat drives Forever Chat Toggle's own toggle.
function NS.OtherLoaded()
    return C_AddOns ~= nil and C_AddOns.IsAddOnLoaded ~= nil and C_AddOns.IsAddOnLoaded("ForeverChatToggle") == true
end
function NS.StandsDown()
    return NS.OtherLoaded() and rawget(_G, "ForeverChatToggleButton") ~= nil
end
function NS.Running() return model ~= nil end
-- (FamiliarPad: what holds a hide or keeps chat shown, for the log and /fpad check. Read only: the same
-- reads as Busy() and the model, nothing called on the game's frames or its focus manager.)
local function FrameName(frame)
    local ok, name = pcall(function() return frame.GetName and frame:GetName() end)
    return ok and name or tostring(frame)
end
function NS.Why()
    if not model then return "not running" end
    local why = {}
    if SettingsPanel and SettingsPanel:IsShown() then table.insert(why, "Settings open") end
    for edit in pairs(edits) do
        if edit:HasFocus() then table.insert(why, FrameName(edit) .. " has focus") end
    end
    if NS.Gamepad.Enabled() then
        for frame in pairs(chatFrames) do
            if NS.Gamepad.Managed(frame) then table.insert(why, FrameName(frame) .. " in the game's window list") end
        end
    end
    for reason in pairs(model.leases) do table.insert(why, "shown for a while: " .. tostring(reason)) end
    if next(model.leases) then
        -- (What renews it each tick: Typing() and Reading(), each of their reads named.)
        for edit in pairs(edits) do
            if edit:IsShown() and edit:HasFocus() then table.insert(why, FrameName(edit) .. " typing (focus)") end
            if edit:IsShown() and NS.Gamepad.Composing(edit) then table.insert(why, FrameName(edit) .. " typing (opened with the pad, not closed)") end
        end
        if Keyboard() then table.insert(why, "Chat Keyboard open") end
        if not concealed and db.pauseReading then
            for frame in pairs(chatFrames) do
                if frame:IsVisible() then
                    if frame:IsMouseOver() then table.insert(why, FrameName(frame) .. " reading (under the mouse)") end
                    if NS.Gamepad.Focused(frame) then table.insert(why, FrameName(frame) .. " reading (the game's pointer on it)") end
                    if frame.GetScrollOffset then
                        local ok, offset = pcall(frame.GetScrollOffset, frame)
                        if ok and type(offset) == "number" and offset > 0 then table.insert(why, FrameName(frame) .. " reading (scrolled up " .. offset .. ")") end
                    end
                end
            end
        end
    end
    if model.held then table.insert(why, "held") end
    if #why == 0 then table.insert(why, "nothing") end
    return table.concat(why, ", ")
end
function NS.CheckLine()
    if not model then return "Hide Chat: not running" .. (NS.StandsDown() and " (Forever Chat Toggle is on)" or "") end
    local shown = ns.Game and ns.Game.ShownFrames and ns.Game.ShownFrames()
    local names = {}
    if type(shown) == "table" then
        for _, frame in ipairs(shown) do table.insert(names, FrameName(frame)) end
    end
    return ("Hide Chat: chat %s, wants %s, override %s, demo %s; in the way: %s; the game's window list: %s"):format(
        concealed and "hidden" or "shown", model:Hidden() and "hidden" or "shown", tostring(model.override),
        NS.demoKept and "running" or "off", NS.Why(), #names > 0 and table.concat(names, ", ") or "empty")
end
function NS.Hidden() return concealed end
-- What a press of Toggle Chat will do now: "hide" or "show".
function NS.NextPress()
    if model then return model:Hidden() and "show" or "hide" end
    local other = _G.ForeverChatToggleButton
    return other and other.off and other.off:IsShown() and "show" or "hide"
end

-- Asleep: the game's Gamepad mode is off (Core/ChatHide/Part.lua). Nothing hides chat then.
local asleep = false
local worldHeard = false -- (the engine has heard a world event since it started)

function NS.Toggle()
    if asleep then return end
    if model then
        SetHidden(not model:Hidden())
    elseif type(_G.ForeverChatToggle_Toggle) == "function" then
        _G.ForeverChatToggle_Toggle()
    end
end
function NS.SetHidden(hidden)
    if model and not asleep then SetHidden(hidden) end
end
function NS.Resume()
    if model and not asleep then Resume() end
end
function NS.ManualHidden() return model ~= nil and model.suppressed == true end

-- The first-launch guide's Hide Chat page (UI/SetupPages.lua; the author, 15 Dec 1:23 PM CT: shown live,
-- slowly). Chat is hidden and shown through Apply and the fader as ever, every guard the same (rule 11):
-- only the fade is longer while it runs. The model's choice is held aside, never saved (no db.hidden
-- written), and put back as it was at DemoStop. A typing reveal, a lease, wins over it as over any choice.
function NS.DemoStart(fade)
    if not model or asleep or NS.demoKept then return false end
    NS.demoKept = { override = model.override }
    NS.demoFade = fade
    return true
end
function NS.DemoSet(hidden)
    if not (model and NS.demoKept) or asleep then return end
    model.override = hidden and true or false
    NS.demoKept.wrote = model.override
    Apply()
    ns.Log("ui", "chat hide: guide asks %s, chat %s (in the way: %s)", hidden and "hidden" or "shown",
        concealed and "hidden" or "shown", NS.Why())
end
function NS.DemoRunning() return NS.demoKept ~= nil end
-- (The choice to put back: the one held aside, unless something other than the demo changed the
-- override meanwhile, a group joined or left or a Toggle Chat press; then that change stands.)
function DemoKeeps()
    local kept = NS.demoKept
    if not model or model.override ~= kept.wrote then return model and model.override end
    return kept.override
end
function NS.DemoStop()
    if not NS.demoKept then return end
    if model then model.override = DemoKeeps() end
    -- (Samples the demo asked for and chat never hid for are dropped, never shown in play later.)
    if NS.Toast then NS.Toast.pending = nil end
    if NS.Feed then NS.Feed.pending = nil end
    NS.demoKept, NS.demoFade = nil, nil
    if model and not asleep then Apply() end
end
function NS.SetManualHidden(hidden)
    if not model or asleep then return end
    if hidden then model:Manual(true) else model:Resume(GetTime()) end
    dirty = true
end

-- /fpad chat show | hide | toggle | auto | feedtest | toasttest; true when it was one of them
-- (bare /fpad chat, and anything else, is the Chat Keyboard's: UI/Chat.lua).
local WORDS = { show = true, hide = true, toggle = true, auto = true, feedtest = true, toasttest = true }
function NS.Command(rest)
    local word = (rest or ""):lower():match("^%s*(%S*)")
    if not WORDS[word] then return false end
    if asleep then return true end -- (asleep only with Gamepad mode off: UI/Chat.lua's part.Command has said why)
    if not model then
        if word == "toggle" then
            NS.Toggle()
        elseif SlashCmdList and SlashCmdList.FOREVERCHATTOGGLE then
            SlashCmdList.FOREVERCHATTOGGLE(({ feedtest = "feed test", toasttest = "toast test" })[word] or word)
        end
        return true
    end
    if word == "show" then SetHidden(false)
    elseif word == "hide" then SetHidden(true)
    elseif word == "toggle" then NS.Toggle()
    elseif word == "auto" then Resume()
    elseif word == "feedtest" then
        NS.Feed.Test()
        ns.Print("Activity Feed: samples show the next time chat is hidden.")
    elseif word == "toasttest" then
        NS.Toast.Test()
        ns.Print("Toasts: a sample shows the next time chat is hidden.")
    end
    return true
end

-- Toggle Chat: bindable anywhere, in a fight too (a slash command from the button's macro).
ns.SPECIALS.TOGGLECHAT = {
	text = "Toggle Chat",
	icon = "Interface\\GossipFrame\\GossipGossipIcon",
	Macro = function() return "/fpad chat toggle" end,
}

-- The engine's events (Forever Chat Toggle's list), on its driver; the activity feed's on its listener.
local function Listen()
	for _, event in ipairs({"ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
		"GROUP_ROSTER_UPDATE", "PARTY_INVITE_REQUEST", "PARTY_INVITE_CANCEL", "PLAYER_LOGOUT"}) do
		driver:RegisterEvent(event)
	end
	for event in pairs(messageCategories) do driver:RegisterEvent(event) end
	local listener = NS.Feed.listener
	if listener then
		for _, source in ipairs(NS.Feed.sources) do
			for _, event in ipairs(source.events or {}) do listener:RegisterEvent(event) end
		end
	end
end

-- Forever Chat Toggle's start, at FamiliarPad's login (Core/ChatHide/Part.lua: or the first time the
-- game's Gamepad mode is on after it).
function NS.Begin()
	if model or driver then return end
	if NS.StandsDown() then
		ns.Log("ui", "chat hide: an older Forever Chat Toggle runs its own engine; Hide Chat stands down")
		return
	end
	driver = CreateFrame("Frame")
	NS.driver = driver
	Listen()
	Start()
	worldHeard = false
	driver:SetScript("OnEvent", function(self, event, ...)
		if event == "PLAYER_ENTERING_WORLD" then worldHeard = true end
		return OnEvent(self, event, ...)
	end)
	driver:SetScript("OnUpdate", ns.Metered("HideChat", OnUpdate))
	Apply(); Appearance()
end

-- A world pass when the engine started after the world event (the first Gamepad mode on after a login with
-- it off: Core/ChatHide/Part.lua, a moment after the lifecycle's missed world event): the group, the
-- session kept over a reload and the chat windows read, as Forever Chat Toggle does at each zone.
function NS.World()
	if model and not asleep and not worldHeard then OnEvent(driver, "PLAYER_ENTERING_WORLD") end
end

-- The game's Gamepad mode off (the lifecycle, the author 14 Dec "Everything off"): chat shows again by the
-- engine's own reveal (a reveal "for now", as a toast's click or typing gives, that doesn't run out), so the
-- choice to hide is kept; the Chat Button goes; the feed and toasts go as chat shows; once the reveal's
-- fade is done nothing ticks; the engine and the feed hear no event (on again, the group is read afresh
-- as at a new zone). Every guard of the engine is as it was (CLAUDE.md rule 11): the reveal goes
-- through Apply and the fader, which reveal at once and never hide in a fight or while busy.
-- On again: the reveal ends, and chat hides again if it was hidden.
local SETTLE = 1 -- seconds of the engine's own steps after the reveal (its fade, the feed and toasts going)
-- The engine's own steps while asleep, until the reveal is done: its fade, the feed and toasts going, and a
-- chat frame left for the fight's end.
local function Settle()
	local settled = 0
	local Step = ns.Metered("HideChat", OnUpdate)
	driver:SetScript("OnUpdate", function(self, elapsed)
		Step(self, elapsed)
		settled = settled + elapsed
		if settled >= SETTLE and not next(fader.active) and not enforce then
			self:SetScript("OnUpdate", nil)
		end
	end)
end
function NS.Sleep()
	if not model or asleep then return end
	NS.DemoStop() -- (the guide's Hide Chat page: its choice put back first)
	asleep = true
	model.leases.padoff, model.durations.padoff = math.huge, math.huge
	Apply()
	if button then button:Hide() end
	driver:UnregisterAllEvents()
	if NS.Feed.listener then NS.Feed.listener:UnregisterAllEvents() end
	Settle()
	-- A chat frame the fight keeps (a protected one) shows at the fight's end, as the engine's own
	-- PLAYER_REGEN_ENABLED does (it hears no event now).
	if InCombatLockdown() then
		ns.WhenSafe("hide chat: after the fight, asleep", function()
			if not asleep then return end -- (awake again: the engine's own event does it)
			enforce = not Enforce()
			Apply()
			Settle()
		end)
	end
	-- The session kept over a reload, as the engine's PLAYER_LOGOUT writes it (it hears no logout now).
	db.session = model.group and {group=model.group, override=model.override} or nil
	ns.Log("ui", "chat hide: asleep (the game's Gamepad mode is off)")
end
function NS.Wake()
	if not model or not asleep then return end
	asleep = false
	model.leases.padoff, model.durations.padoff = nil, nil
	db.session = nil -- (written at Sleep for a reload; awake in the same session, nothing to restore)
	if button then button:Show() end
	Listen()
	driver:SetScript("OnUpdate", ns.Metered("HideChat", OnUpdate))
	OnEvent(driver, "PLAYER_ENTERING_WORLD") -- (the group and chat windows read again; then Apply)
	ns.Log("ui", "chat hide: awake")
end
function NS.Asleep() return asleep end
function NS.Fading() return next(fader.active) ~= nil end
