-- Hide Chat follows the game's Gamepad mode (the lifecycle, Core/Lifecycle.lua; the author, 14 Dec 9:14 AM CT
-- "Everything off"): its engine starts at the first login or Gamepad mode on, sleeps while Gamepad mode is
-- off (chat shown, no Chat Button, nothing ticking) and wakes when it is on again (Core/ChatHide/Engine.lua,
-- NS.Begin, NS.Sleep, NS.Wake). With an older Forever Chat Toggle running its own engine, none of it starts.

local _, ns = ...
local NS = ns.ChatHide

local part = ns.Part("HideChat")
part.On("PLAYER_LOGIN", function() NS.Begin() end)
-- Started late (the first Gamepad mode on after a login with it off), the engine missed the world event:
-- NS.World gives it the pass, a moment after (when it heard the event itself, nothing).
part.On("PLAYER_ENTERING_WORLD", function() part.After(0, NS.World) end)
function part.Enable() NS.Wake() end
function part.Disable() NS.Sleep() end
