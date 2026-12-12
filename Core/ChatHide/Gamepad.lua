local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
local GP = {}
NS.Gamepad = GP
local compositions = setmetatable({}, {__mode='k'})

-- Everything here only reads Blizzard's controller UI. The addon never calls
-- the focus manager, SmartNavigation or the binding stack: code running from
-- an addon would make Blizzard block its own protected controller actions.
function GP.Enabled()
    return InputUtil and type(InputUtil.IsGamepadUIEnabled)=='function' and InputUtil.IsGamepadUIEnabled() or false
end
local function CursorOn(frame)
    if SmartNavigation.IsShown and not SmartNavigation:IsShown() then return false end
    local current=SmartNavigation:GetCurrentButton()
    while current do
        if current==frame then return true end
        current=current.GetParent and current:GetParent()
    end
    return false
end
function GP.Focused(frame)
    if not GP.Enabled() or not SmartNavigation or not SmartNavigation.GetCurrentButton then return false end
    local ok,result=pcall(CursorOn,frame)
    return ok and result or false
end
-- True while Blizzard's focus manager tracks frame, e.g. chat opened with the controller.
function GP.Managed(frame)
    local manager=GamepadMode and GamepadMode.FrameControlsManager
    local shown=type(manager)=='table' and rawget(manager,'shownFrames')
    if not GP.Enabled() or type(shown)~='table' then return false end
    for _,entry in ipairs(shown) do
        if entry==frame then return true end
    end
    return false
end
-- Blizzard's FrameControlsManager:UnsuspendAllFrames() never returns once its
-- suspend chain loops back on itself, freezing the client at the next menu or popup.
local function WalkSuspendChain()
    local manager=GamepadMode and GamepadMode.FrameControlsManager
    local frame=type(manager)=='table' and rawget(manager,'topSuspendedFrame') or nil
    local seen,depth={},0
    while type(frame)=='table' do
        if seen[frame] or depth>=64 then return true,depth end
        seen[frame]=true
        depth=depth+1
        frame=rawget(frame,'unsuspendToFrame')
    end
    return false,depth
end
function GP.SuspendLoop()
    local ok,looped,depth=pcall(WalkSuspendChain)
    if not ok then return false,0 end
    return looped,depth
end
function GP.BeginComposition(edit)
    if edit and GP.Enabled() then compositions[edit]=true end
end
function GP.EndComposition(edit) if edit then compositions[edit]=nil end end
function GP.Composing(edit)
    return compositions[edit] and edit:IsShown() or false
end
function GP.TrackEdit(edit)
    ns.HookScript(edit,'OnEditFocusGained',function() GP.BeginComposition(edit) end,'chat hide: edit focus')
    for _,event in ipairs({'OnHide','OnEnterPressed','OnEscapePressed'}) do
        ns.HookScript(edit,event,function() GP.EndComposition(edit) end,'chat hide: edit '..event)
    end
end
