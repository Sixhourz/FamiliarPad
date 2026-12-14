-- The layer (the lifecycle, step 4; the author 14 Dec 9:14 AM CT "Everything off"): one plain frame over the
-- whole screen that FamiliarPad's own unprotected top-level frames hang from, in place of UIParent. With the
-- game's Gamepad mode off it is hidden, so nothing of FamiliarPad's can be drawn whatever a feature forgets;
-- on again it shows, and each frame is as its part left it (a part's Disable hides its own first).
-- Secure and protected frames stay on UIParent (a frame over a protected one may count as protected: not known,
-- the lifecycle plan's "Not known"), and so do the named buttons the game's keys click; tests/verify.py's
-- LAYER_KEPT lists the rest that stay, each with its reason. The self-test checks the layer isn't protected.

local _, ns = ...

local layer = CreateFrame("Frame", nil, UIParent)
layer:SetAllPoints(UIParent)
ns.Layer = layer

-- (First in load order: on first, so every other part's Enable finds its frames' parent shown, and off last.)
local part = ns.Part("Layer")
function part.Enable()
	layer:Show()
end
function part.Disable()
	layer:Hide()
end
