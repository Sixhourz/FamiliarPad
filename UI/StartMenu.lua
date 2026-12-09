-- The game's Start menu (GamepadRadial, Blizzard_GamePad), restyled to match Padline's rings:
-- the same dark round background as a ring at Rings look's Background, the size of Padline's
-- rings, and opened where they open or in the middle of the screen. It stays the game's own
-- menu: opening the game's windows from an addon's code breaks the controller's focus, so
-- Padline only changes how it looks and where it sits (alphas, a texture under it, its scale and
-- place), never what it does. Off puts back the game's look and place (to the right of the
-- middle, x = 312, as blizzard_gamepad/ui/radials/gamepadradial.xml has it).

local _, ns = ...
local UI = ns.UI

-- the author 8 Dec, seen in the game: in the middle of the screen at the rings' size it sat over his
-- bar. He kept the ring look, at the game's own place and size. (New setting names, so the old
-- saved "centre" doesn't carry over.)
ns.defaults.ringLook.startLook = true -- the ring look on the game's Start menu
ns.defaults.ringLook.startAt = "game" -- "game" (right of the middle, the game's size), "centre" or "rings"

local Start = {}
UI.StartMenu = Start
local GAME_X = 312

local function Look(key)
	return ns.db and ns.db.ringLook and ns.db.ringLook[key]
end

local function Try(what, fn)
	local ok, problem = pcall(fn)
	if not ok then
		ns.Log("error", "start menu %s: %s", what, tostring(problem))
	end
end

function Start.Apply()
	local menu = _G.GamepadRadial
	if not menu or InCombatLockdown() then
		return
	end
	-- (With the game's Gamepad mode off, Padline is off: the menu is the game's own.)
	local on = Look("startLook") and ns.Active()
	-- (Never touched while Off: only put back if Padline changed it this session.)
	if not on and not Start.changed then
		return
	end
	Start.changed = on and true or nil
	Try("look", function()
		if not Start.back then
			Start.back = menu:CreateTexture(nil, "BACKGROUND")
			Start.back:SetAtlas("gamepad-actionbar-focus-bg-circ")
			Start.back:SetPoint("CENTER", menu.Background or menu, "CENTER")
			Start.back:SetSize(360, 360)
		end
		Start.back:SetShown(on and true or false)
		Start.back:SetAlpha(Look("back") or 0.6)
		if menu.Background then
			menu.Background:SetAlpha(on and 0 or 1)
		end
		local where = on and Look("startAt") or "game"
		-- (At the game's place it keeps the game's size: bigger, it reaches over the bar.)
		local scale = where ~= "game" and (ns.db.layout.ringScale or 1) or 1
		-- (The game's place and size: left alone, unless Padline moved it before.)
		if where == "game" and not Start.moved then
			return
		end
		Start.moved = where ~= "game" or nil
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
	ns.Log("ui", "start menu: %s, %s", on and "ring look" or "game's look put back", on and Look("startAt") or "game")
end

-- The menu loads with Blizzard_GamePad; it's restyled each time it shows, after the game set it up.
local hooked
local function Hook()
	local menu = _G.GamepadRadial
	if menu and not hooked then
		hooked = true
		menu:HookScript("OnShow", Start.Apply)
	end
end
ns.On("PLAYER_ENTERING_WORLD", Hook)
ns.Listen("ACTIVE_CHANGED", function() Start.Apply() end)
ns.On("ADDON_LOADED", function(_, name)
	if name == "Blizzard_GamePad" then Hook() end
end)
