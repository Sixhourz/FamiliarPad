-- The game's Start menu (GamepadRadial, Blizzard_GamePad): where it opens. Its look is the
-- game's own wheel, which FamiliarPad's rings are now drawn like (UI/Wheel.lua; until 8 Dec FamiliarPad
-- hid the game's wheel behind a plain dark circle to match its rings, the wrong way round).
-- It stays the game's own menu: opening the game's windows from an addon's code breaks the
-- controller's focus, so FamiliarPad only changes where it sits and its size (its scale and place),
-- never what it does. The game's place is to the right of the middle (x = 312, as
-- blizzard_gamepad/ui/radials/gamepadradial.xml has it), at the game's size.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("StartMenu")
local UI = ns.UI

-- The author 8 Dec, seen in the game: in the middle of the screen at the rings' size it sat over his
-- bar: the game's own place and size are the start. (startLook, the old restyle, is gone.)
ns.defaults.ringLook.startAt = "game" -- "game" (right of the middle, the game's size), "centre" or "rings"

local Start = {}
UI.StartMenu = Start
local GAME_X = 312

local function Try(what, fn)
	local ok, problem = pcall(fn)
	if not ok then
		ns.Log("error", "start menu %s: %s", what, tostring(problem))
	end
end

function Start.Apply()
	local menu = ns.Game.Radial()
	if not menu or InCombatLockdown() then
		return
	end
	-- (With the game's Gamepad mode off, FamiliarPad is off: the menu is where the game has it.)
	local where = part.on and ns.db.ringLook.startAt or "game"
	-- (The game's place and size: left alone, unless FamiliarPad moved it this session.)
	if where == "game" and not Start.moved then
		return
	end
	Start.moved = where ~= "game" or nil
	Try("place", function()
		-- (At the game's place it keeps the game's size: bigger, it reaches over the bar.)
		local scale = where ~= "game" and (ns.db.layout.ringScale or 1) or 1
		menu:SetScale(scale)
		menu:ClearAllPoints()
		local at = ns.db.layout.ring
		if where == "rings" and at then
			menu:SetPoint("CENTER", UIParent, "CENTER", at.x / scale, at.y / scale)
		elseif where == "game" then
			menu:SetPoint("CENTER", UIParent, "CENTER", GAME_X, 0)
		else
			menu:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
		end
	end)
	ns.Log("ui", "start menu: %s", where)
end

-- The menu loads with Blizzard_GamePad; it's placed each time it shows, after the game set it up.
local hooked
local function Hook()
	local menu = ns.Game.Radial()
	if menu and not hooked then
		hooked = true
		part.HookScript(menu, "OnShow", Start.Apply)
	end
end
part.On("PLAYER_ENTERING_WORLD", Hook)
-- (Off: the menu back where the game has it; in a fight, after it (its OnShow hook is skipped with it off).)
function part.Enable()
	Hook() -- (Blizzard_GamePad loaded while it was off: its ADDON_LOADED went unheard)
	Start.Apply()
end
function part.Disable()
	Start.Apply()
	if InCombatLockdown() and Start.moved then
		ns.WhenSafe("start menu: the game's place", function()
			if not part.on then
				Start.Apply()
			end
		end)
	end
end
part.On("ADDON_LOADED", function(_, name)
	if name == "Blizzard_GamePad" then Hook() end
end)
