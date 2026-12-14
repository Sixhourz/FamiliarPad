-- Hide Chat follows the game's Gamepad mode (the lifecycle, Core/Lifecycle.lua; the author, 14 Dec 9:14 AM CT
-- "Everything off"): its engine starts at the first login or Gamepad mode on, sleeps while Gamepad mode is
-- off (chat shown, no Chat Button, nothing ticking) and wakes when it is on again (Core/ChatHide/Engine.lua,
-- NS.Begin, NS.Sleep, NS.Wake). With an older Forever Chat Toggle running its own engine, none of it starts.

local _, ns = ...
local NS = ns.ChatHide

local part = ns.Part("HideChat")
part.On("PLAYER_LOGIN", function() NS.Begin() end)
function part.Enable() NS.Wake() end
function part.Disable() NS.Sleep() end
