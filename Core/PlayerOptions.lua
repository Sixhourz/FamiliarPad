-- Player Options Prompt (the author, 14 Dec: "it'd say like player options ... and this would also
-- work on targeting yourself"; board PlayerOptionsPrompt). With a player targeted (any player,
-- friend or enemy, or yourself; the author's pick 14 Dec 5:44 AM CT) and out of a fight, a plate
-- names the button that opens their menu. That press is the game's own Inspect, unchanged: on its
-- bare top face button the game opens the target's menu on release (TargetFrame_OpenMenu,
-- mainactionbarframe.lua 7050703; docs/facts/controller-interact.md, "Player Options"). FamiliarPad
-- only shows the plate; no bind is written for it.
--
-- Promises (tests/test_options.lua):
--  1. Off, nothing changes.
--  2. The plate shows only when a press of the button on it opens the named player's menu: out of a
--     fight, you alive or dead, a player (any faction) or yourself targeted, Inspect on a button.
--  3. The button on the plate is the one whose out-of-fight press runs Inspect, on any live set.
--  4. Targeting yourself names you.
--  5. One plate at a time (the author, 14 Dec 6:30 AM CT): this one is the lowest rank.
--  6. When a fight starts the plate fades out (the author, 14 Dec 5:44 AM CT).

local _, ns = ...

ns.defaults.playerOptions = { on = true }

local function Ask(name, ...)
	local fn = _G[name]
	if type(fn) ~= "function" then
		return nil
	end
	local ok, value = pcall(fn, ...)
	if not ok or (ns.Secret and ns.Secret(value)) then
		return nil
	end
	return value
end

-- Its part (Core/Lifecycle.lua): on while Gamepad mode is on and the switch is On, asleep in a fight.
local part = ns.Part("PlayerOptions", { on = function() return ns.OptionsOn() end, fight = "sleep" })

function ns.OptionsOn()
	return ns.db ~= nil and type(ns.db.playerOptions) == "table" and ns.db.playerOptions.on ~= false
end

-- Whether an action is the game's Inspect: its own face button, or the special action that clicks it.
local function IsInspect(action)
	return type(action) == "table" and action.name == "INSPECT" and (action.kind == "game" or action.kind == "command")
end

-- The button whose press out of a fight is Inspect: layer and spot, or nil. The bare set first,
-- then the game's order of sets; buttons in ns.SPOTS order (Core/Rez.lua's way).
function ns.InspectButton()
	for _, layer in ipairs(ns.BIND_LAYERS) do
		if ns.LayerLive(layer) then
			for _, entry in ipairs(ns.SPOTS) do
				local spot = entry.spot
				if ns.CanBind(layer, spot) and ns.HasSpot(spot) then
					local bind = ns.GetBind(layer, spot) or {}
					local idle = ns.db.idleButtons and bind.idle
					if (idle and IsInspect(idle)) or (not idle and IsInspect(ns.ButtonAction(layer, spot))) then
						return layer, spot
					end
				end
			end
		end
	end
	return nil
end

-- What the plate says now, or nil (promise 2): { label, name, unit, layer, spot, options }.
function ns.OptionsNow()
	if not part.on then
		return nil
	end
	if InCombatLockdown() or Ask("UnitAffectingCombat", "player") then
		return nil
	end
	if not Ask("UnitExists", "target") or not Ask("UnitIsPlayer", "target") then
		return nil
	end
	local layer, spot = ns.InspectButton()
	if not layer then
		return nil
	end
	local name = Ask("UnitName", "target")
	return { label = "Player Options", name = type(name) == "string" and name ~= "" and name or nil, unit = "target",
		layer = layer, spot = spot, atlas = "crosshair_inspect_32", options = true }
end

-- Told on what changes it: the target, a fight, the binds. The log says each change of the plate.
-- The plate reads the last look (ns.OptionsShown) rather than ask again on every other plate's tick:
-- each ask walks every button (the author's /fpad perf, 18 Dec: with a player targeted, the plates
-- took 1.38 ms a frame).
local said, current
function ns.OptionsShown()
	return current
end
local function Look()
	local now = ns.OptionsNow()
	current = now
	local text = now and ("%s on %s"):format(now.name or "?", ns.BindName(now.layer, now.spot)) or nil
	if text ~= said then
		said = text
		ns.Log("press", "player options plate %s", text or "gone")
	end
	ns.Send("OPTIONS_TICK")
end
ns.OptionsLook = Look
for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "UNIT_NAME_UPDATE" }) do
	part.On(event, Look)
end
-- A fight starts: the part sleeps (Core/Lifecycle.lua), so the plate fades out (promise 6); it looks
-- again once the fight is over. Gamepad mode off and the switch Off go the same way.
part.Enable = Look
part.Disable = Look
part.Listen("BINDS_APPLIED", Look)

function ns.SetOptions(on)
	ns.db.playerOptions.on = on and true or false
	ns.Log("bind", "Player Options Prompt: %s", on and "On" or "Off")
	part.Look("Player Options Prompt " .. (on and "On" or "Off"))
	Look()
end
