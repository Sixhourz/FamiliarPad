-- Double Tap (Keybindings › Config › Double Tap): tap a trigger, then press it again and hold it,
-- and the D-pad, the face buttons and the stick clicks are a set of their own for as long as it is
-- held: {lt} {lt} (layer LTLT) and {rt} {rt} (RTRT). FFXIV's Expanded Hold; Controller Forever's
-- Double Tap LT / RT. Both switches start Off; Off binds nothing and changes nothing.
--
-- Facts from Controller Forever 3.9.68 (TriggerHold.lua "Double Tap", TriggerTap.lua):
--   The game reads the triggers themselves for its own trigger sets, so their keys can go to an
--   addon's button and the game's sets still work. CF binds each trigger with every modifier
--   prefix (SHIFT-, CTRL-, ALT- and their mixes) to its button.
--   A tap: the trigger pressed and let go, nothing else pressed meanwhile, not held past the hold
--   time. The wait for the second press is counted by the game's state driver, one count each
--   0.2 s, since secure code has no clock: Fast 2 counts (0.2 to 0.4 s), Normal 3, Slow 5.
--   The second press must be the same trigger, the other not held, nothing pressed in between.
--   Players complained when a trigger held for its usual set, let go and pressed again soon after
--   opened the Double Tap set: Fast is the default.
--
-- In FamiliarPad (no binding is ever made in a fight, rule 3):
--   While a switch is On, that trigger's key is bound once, out of a fight, to FamiliarPadTrigger1
--   (LT) or FamiliarPadTrigger2 (RT). Its press and release run the tap, the wait and the mark, on the
--   press header (Core/Press.lua). The wait is counted on the Hold's clock.
--   The mark is the header's "dtmark" ("ll-" or "rr-"): every taken button's press reads it first
--   and is that set's action, or nothing (an empty button never falls through). While a switch is
--   On the eight bar buttons and both stick clicks are FamiliarPad's, so every press is seen.
--   The mark goes on the trigger's release, when the other trigger is held at a press, and when a
--   fight starts or ends with no trigger held.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode; Core/Press.lua takes its keys and gives them back.)
local part = ns.Part("DoubleTap")

ns.defaults.doubleTap = { LT = false, RT = false, speed = "fast" }
ns.DOUBLE_TAP_SPEEDS = { { "fast", "Fast" }, { "normal", "Normal" }, { "slow", "Slow" } }
ns.DOUBLE_TAP_TICKS = { fast = 2, normal = 3, slow = 5 }
-- Each trigger: its key, its layer and attribute prefix, and its secure button's name.
ns.DOUBLE_TAP = {
	{ which = "LT", key = "PADLTRIGGER", layer = "LTLT", prefix = "ll-", own = "lt", other = "rt", name = "FamiliarPadTrigger1" },
	{ which = "RT", key = "PADRTRIGGER", layer = "RTRT", prefix = "rr-", own = "rt", other = "lt", name = "FamiliarPadTrigger2" },
}
-- (Controller Forever binds every modifier mix of a trigger's key: LT may stand in for Shift.)
local MODIFIERS = { "", "SHIFT-", "CTRL-", "ALT-", "CTRL-SHIFT-", "ALT-SHIFT-", "ALT-CTRL-", "ALT-CTRL-SHIFT-" }
ns.DOUBLE_TAP_MODIFIERS = MODIFIERS

local function Saved()
	ns.db.doubleTap = ns.db.doubleTap or {}
	return ns.db.doubleTap
end

-- Whether a trigger's switch is On ("LT" / "RT"); no argument: either.
function ns.DoubleTapOn(which)
	local saved = ns.db and ns.db.doubleTap
	if not saved then
		return false
	end
	if which then
		return saved[which] == true
	end
	return saved.LT == true or saved.RT == true
end
function ns.DoubleTapSpeed()
	local speed = ns.db and ns.db.doubleTap and ns.db.doubleTap.speed
	return ns.DOUBLE_TAP_TICKS[speed] and speed or "fast"
end
-- Whether a layer can act now: every layer but a Double Tap set whose switch is Off (Off changes
-- nothing: its binds stay saved, and no button is taken or written for them).
function ns.LayerLive(layer)
	local entry = ns.DoubleTapLayer(layer)
	return not entry or ns.DoubleTapOn(entry.which)
end

-- Whether a layer is a Double Tap set that is switched on (a screen lists it then, or while it
-- holds a bind).
function ns.DoubleTapLayer(layer)
	for _, entry in ipairs(ns.DOUBLE_TAP) do
		if entry.layer == layer then
			return entry
		end
	end
	return nil
end

function ns.SetDoubleTap(which, on)
	if which ~= "LT" and which ~= "RT" then
		return false
	end
	Saved()[which] = on and true or false
	ns.Log("bind", "Double Tap %s: %s%s", which, on and "On" or "Off", InCombatLockdown() and " (after the fight)" or "")
	if ns.ApplyBinds then
		ns.ApplyBinds("Double Tap " .. which)
	end
	ns.Send("DOUBLE_TAP_CHANGED")
	return true
end
function ns.SetDoubleTapSpeed(speed)
	if not ns.DOUBLE_TAP_TICKS[speed] then
		return false
	end
	Saved().speed = speed
	if ns.ApplyBinds then
		ns.ApplyBinds("Double Tap Speed")
	end
	return true
end

-- The trigger's press and release (self: its button; control: the press header).
-- (Restricted snippets may not contain the word "function" or curly braces.)
local TRIGGER = [[
	local mine = self:GetAttribute("padline-layer")
	local state = GetGamePadState()
	local pressed = state and state.buttons
	local own = control:GetAttribute(self:GetAttribute("padline-own"))
	local other = pressed and pressed[control:GetAttribute(self:GetAttribute("padline-other")) or 0]
	local clock = control:GetFrameRef("clock")
	if down then
		local wait = control:GetAttribute("dtwait")
		control:SetAttribute("dtwait", nil)
		local second = wait == mine and not other
		self:SetAttribute("padline-second", second or nil)
		if second then
			control:SetAttribute("dtmark", mine)
			self:SetAttribute("padline-last", "double tap")
		else
			-- (Not a second press: no mark is left up, its own from a release that never came
			-- included, so this hold is its own set.)
			control:SetAttribute("dtmark", nil)
			self:SetAttribute("padline-last", "trigger")
		end
		control:SetAttribute("dtused", other and true or nil)
		self:SetAttribute("padline-ticks", 0)
		self:SetAttribute("padline-pending", true)
		clock:SetAttribute("state-padlinehold", "tick")
		return false
	end
	self:SetAttribute("padline-pending", nil)
	if control:GetAttribute("dtmark") == mine then
		control:SetAttribute("dtmark", nil)
	end
	if self:GetAttribute("padline-second") then
		-- (The second press let go, its mark gone or not: never a tap of its own.)
		self:SetAttribute("padline-second", nil)
		self:SetAttribute("padline-last", "double tap let go")
		return false
	end
	local held = (self:GetAttribute("padline-ticks") or 0) >= (clock:GetAttribute("ticks") or 3)
	local busy = other or control:GetAttribute("dtused")
	if pressed and not busy then
		for index = 1, 32 do
			if pressed[index] and index ~= own then
				busy = true
			end
		end
	end
	if held or busy then
		self:SetAttribute("padline-last", held and "held: no tap" or "used: no tap")
		return false
	end
	control:SetAttribute("dtwait", mine)
	control:SetAttribute("dtwaitticks", 0)
	clock:SetAttribute("state-padlinehold", "tick")
	self:SetAttribute("padline-last", "tap: waiting")
	return false
]]
ns.DOUBLE_TAP_SNIPPET = TRIGGER

-- A fight starting or ending with no trigger held: nothing of Double Tap is left up.
local FIGHT = [[
	local head = self:GetFrameRef("header")
	local state = GetGamePadState()
	local pressed = state and state.buttons
	local lt = pressed and pressed[head:GetAttribute("lt") or 0]
	local rt = pressed and pressed[head:GetAttribute("rt") or 0]
	if not lt and not rt then
		head:SetAttribute("dtmark", nil)
		head:SetAttribute("dtwait", nil)
	end
]]

local buttons = {}
local function Button(entry)
	local button = buttons[entry.which]
	if not button then
		local header = ns.pressHeader
		button = CreateFrame("Button", entry.name, header, "SecureHandlerBaseTemplate")
		button:RegisterForClicks("AnyDown", "AnyUp")
		button:Hide()
		button:SetAttribute("padline-layer", entry.prefix)
		button:SetAttribute("padline-own", entry.own)
		button:SetAttribute("padline-other", entry.other)
		SecureHandlerWrapScript(button, "OnClick", header, TRIGGER)
		-- (Watching only: the bar follows the trigger, and the recorder has each press and release
		-- with what it did. "padline-pending" changes on every press and release; a hook on the
		-- click itself isn't relied on, as the snippet stops it.)
		part.HookScript(button, "OnAttributeChanged", function(self, name, value)
			if name == "padline-pending" then
				ns.Send("DOUBLE_TAP_TRIGGER", entry.which, value and true or false)
			elseif name == "padline-last" then
				ns.Log("press", "%s %s · wait %s · mark %s", entry.which, tostring(value),
					tostring(header:GetAttribute("dtwait") or "none"), tostring(header:GetAttribute("dtmark") or "none"))
			end
		end)
		buttons[entry.which] = button
	end
	return button
end
ns.DoubleTapButton = function(which)
	return buttons[which]
end

-- (Watching only, a hook can't change the press: the bar follows the mark as the snippet sets it,
-- UI/Bar.lua. Out of a fight and in one.)
part.HookScript(ns.pressHeader, "OnAttributeChanged", function(_, name, value)
	if name == "dtmark" then
		ns.Send("DOUBLE_TAP", value == "ll-" and "LTLT" or value == "rr-" and "RTRT" or nil)
	elseif name == "dtwait" then
		ns.Log("press", "Double Tap wait %s", value == "ll-" and "LT" or value == "rr-" and "RT" or "over")
	end
end)

-- Whether a trigger's key is FamiliarPad's now ("LT" / "RT"): bound to its button, out of a fight.
-- Then the game's own idea of which set is held goes stale (Controller Forever, recorded 10-11:
-- "Bottom" for two seconds after the triggers were let go), so the pad is asked instead.
function ns.DoubleTapBound(which)
	for _, entry in ipairs(ns.DOUBLE_TAP) do
		if entry.which == which then
			return ns.pressHeader:GetAttribute("dton-" .. entry.prefix) and true or false
		end
	end
	return false
end

-- Whether a trigger ("LT" / "RT") is down on the pad, by the number the press reads it by.
function ns.TriggerDown(which)
	local index = ns.pressHeader:GetAttribute(which == "LT" and "lt" or "rt")
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	return index and state and state.buttons and state.buttons[index] == true or false
end

-- THE answer to "is this trigger held" for Lua ("LT" / "RT"): the game's own modifier, unless the
-- trigger's key is FamiliarPad's (then it is stale: the pad says). Every Lua reader of the trigger
-- sets uses it (UI/Bar.lua Bar.HeldLayer); FamiliarPad's window asks the pad itself (UI.HeldLayer).
function ns.TriggerHeld(which)
	if ns.DoubleTapBound(which) then
		return ns.TriggerDown(which)
	end
	return ns.Game.ModifierDown(which) or ns.TriggerDown(which)
end

-- The layer the mark holds now ("LTLT", "RTRT"), or nil: the set the next press uses while its
-- trigger is held.
function ns.DoubleTapHeld()
	local mark = ns.pressHeader and ns.pressHeader:GetAttribute("dtmark")
	return mark == "ll-" and "LTLT" or mark == "rr-" and "RTRT" or nil
end

-- From ns.ApplyBinds, out of a fight, after the bindings were cleared: each switched-on trigger's
-- key to its button, with every modifier mix; its button on the clock. Returns the clock's count.
local fightDriver = false
function ns.DoubleTapApply(holds, active)
	local header, clock = ns.pressHeader, ns.pressClock
	local any = false
	for _, entry in ipairs(ns.DOUBLE_TAP) do
		local on = active and ns.DoubleTapOn(entry.which)
		header:SetAttribute("dton-" .. entry.prefix, on or nil)
		if on then
			any = true
			local button = Button(entry)
			for _, modifier in ipairs(MODIFIERS) do
				ns.KeyOwner.Click("double tap", "feature", header, modifier .. entry.key, button:GetName())
			end
			holds = holds + 1
			clock:SetFrameRef("h" .. holds, button)
		end
	end
	header:SetAttribute("dton", any or nil)
	header:SetAttribute("dtticks", any and ns.DOUBLE_TAP_TICKS[ns.DoubleTapSpeed()] or nil)
	if not any then
		-- (Off: nothing of Double Tap left on the header.)
		header:SetAttribute("dtmark", nil)
		header:SetAttribute("dtwait", nil)
		header:SetAttribute("dtwaitticks", nil)
		header:SetAttribute("dtused", nil)
	end
	if any ~= fightDriver then
		fightDriver = any
		if any then
			clock:SetAttribute("_onstate-padlinefight", FIGHT)
			RegisterStateDriver(clock, "padlinefight", "[combat] in; out")
		else
			UnregisterStateDriver(clock, "padlinefight")
		end
	end
	return holds
end
