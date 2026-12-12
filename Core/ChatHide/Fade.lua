local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
local Fade={};Fade.__index=Fade
-- canChange(frame, show) may refuse a change; refused hides simply wait.
function NS.NewFade(canChange)
    return setmetatable({active={},canChange=canChange},Fade)
end
function Fade:Start(frame,show,duration,animate)
    local previous=self.active[frame]
    local original=previous and previous.original or frame:GetAlpha()
    local start=frame:IsShown() and frame:GetAlpha() or 0
    if not self.canChange(frame,show) then return end
    if show then
        if animate then frame:SetAlpha(start) end
        frame:Show()
    end
    self.active[frame]={original=original,start=start,target=show and original or 0,
        show=show,time=0,duration=duration,animate=animate}
    if duration<=0 then self:Finish(frame) end
end
function Fade:Finish(frame)
    local entry=self.active[frame]
    if not entry or not self.canChange(frame,entry.show) then return end
    if not entry.show then frame:Hide() end
    if entry.animate then frame:SetAlpha(entry.original) end
    self.active[frame]=nil
end
function Fade:Tick(elapsed)
    for frame,entry in pairs(self.active) do
        if self.canChange(frame,entry.show) then
            entry.time=entry.time+elapsed
            local progress=entry.duration>0 and math.min(1,entry.time/entry.duration) or 1
            if entry.animate then
                local eased=progress*progress*(3-2*progress)
                frame:SetAlpha(entry.start+(entry.target-entry.start)*eased)
            end
            if progress==1 then self:Finish(frame) end
        end
    end
end
