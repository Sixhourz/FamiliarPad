-- Turning binds into presses. Out of a fight, each bound layer and spot gets a secure button
-- of its own (PadlineButton<n>), and its key is bound to it once. During a fight nothing is
-- bound again: one secure header watches the fight start and end (a state driver) and, in
-- restricted code, sets each button to its In Combat or Out of Combat action. A command (Jump,
-- Interact) can't be a button's action, so the header binds the key to the command instead.
-- Every button fires on the down press.
--
-- Each button keeps both actions in attributes the snippet copies from:
--   combat-type / combat-spell / combat-item / combat-macro / combat-action, or combat-command
--   idle-type / ...                                           , or idle-command
-- and its key in "padline-key".
--
-- Hold. A button with a Hold action keeps it in hold-type / hold-spell / ... and acts on the
-- release instead of the press (its "useOnKeyDown" is off, which the game's secure button
-- reads). On the press its wrapped click snippet starts the hold clock; on the release it
-- picks Hold if the clock counted far enough, else the tap's In Combat or Out of Combat
-- action, and the game's button fires that. The clock is a state driver that always says
-- "idle": the snippet sets it to "tick", the game's driver manager puts it back on its next
-- check (every 0.2 s, SecureStateDriver.lua in Forever 1.60.1) and each put-back counts one.
-- Three counts is about half a second. A command (Jump) or a ring can't be a Hold, nor the tap
-- of a button with a Hold: the key would have to be bound to the command or ring, not the button.

local _, ns = ...

ns.defaults.holdTicks = 3 -- clock counts for a Hold: about 0.2 s each

local header = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
local clock = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
header:SetFrameRef("clock", clock)

local TICK = [[
	if newstate ~= "idle" then
		return
	end
	local again = false
	local limit = self:GetAttribute("ticks") or 3
	for index = 1, self:GetAttribute("count") or 0 do
		local button = self:GetFrameRef("h" .. index)
		if button:GetAttribute("padline-pending") then
			local ticks = (button:GetAttribute("padline-ticks") or 0) + 1
			button:SetAttribute("padline-ticks", ticks)
			if ticks < limit then
				again = true
			end
		end
	end
	if again then
		self:SetAttribute("state-padlinehold", "tick")
	end
]]
clock:SetAttribute("_onstate-padlinehold", TICK)

-- Before the game's button acts: nothing for a button without a Hold; for one with, the press
-- starts the clock and the release picks Hold or the tap.
local HOLD = [[
	if not self:GetAttribute("hold-type") then
		return
	end
	local clock = control:GetFrameRef("clock")
	if down then
		self:SetAttribute("padline-ticks", 0)
		self:SetAttribute("padline-pending", true)
		clock:SetAttribute("state-padlinehold", "tick")
		return
	end
	local held = (self:GetAttribute("padline-ticks") or 0) >= (clock:GetAttribute("ticks") or 3)
	self:SetAttribute("padline-pending", nil)
	local mode = "hold-"
	if not held then
		mode = PlayerInCombat() and "combat-" or "idle-"
		if mode == "idle-" and not self:GetAttribute("idle-type") then
			mode = "combat-"
		end
	end
	self:SetAttribute("padline-last", held and "hold" or "tap")
	self:SetAttribute("type", self:GetAttribute(mode .. "type"))
	self:SetAttribute("spell", self:GetAttribute(mode .. "spell"))
	self:SetAttribute("item", self:GetAttribute(mode .. "item"))
	self:SetAttribute("macro", self:GetAttribute(mode .. "macro"))
	self:SetAttribute("action", self:GetAttribute(mode .. "action"))
]]
local buttons = {} -- every button made, reused by index
local used = 0
local pending -- why a rebuild waits for the fight to end
local lastPress -- the last press, while debug is on: { at = ms, what = "LT:bottom" }

-- Copies one mode's attributes onto the live ones, or binds the key to its command.
local SWAP = [[
	local mode = newstate == "combat" and "combat-" or "idle-"
	for index = 1, self:GetAttribute("count") or 0 do
		local button = self:GetFrameRef("b" .. index)
		local key = button:GetAttribute("padline-key")
		local command = not button:GetAttribute("hold-type") and button:GetAttribute(mode .. "command")
		local ring = button:GetAttribute(mode .. "ring")
		if not command and not ring and mode == "idle-" and not button:GetAttribute("idle-type") then
			mode = "combat-"
			command = button:GetAttribute("combat-command")
			ring = button:GetAttribute("combat-ring")
		end
		if ring then
			self:SetBindingClick(true, key, ring, "pad")
		elseif command then
			self:SetBinding(true, key, command)
		else
			button:SetAttribute("type", button:GetAttribute(mode .. "type"))
			button:SetAttribute("spell", button:GetAttribute(mode .. "spell"))
			button:SetAttribute("item", button:GetAttribute(mode .. "item"))
			button:SetAttribute("macro", button:GetAttribute(mode .. "macro"))
			button:SetAttribute("action", button:GetAttribute(mode .. "action"))
			self:SetBindingClick(true, key, button:GetName())
		end
		mode = newstate == "combat" and "combat-" or "idle-"
	end
]]
header:SetAttribute("_onstate-combat", SWAP)

local function Button(index)
	local button = buttons[index]
	if not button then
		button = CreateFrame("Button", "PadlineButton" .. index, header, "SecureActionButtonTemplate")
		button:RegisterForClicks("AnyDown", "AnyUp")
		button:Hide()
		SecureHandlerWrapScript(button, "OnClick", header, HOLD)
		-- (Watching only: a hook can't change what the press does. It counts the click that
		-- acts: the press of a button without a Hold, the release of one with.)
		button:HookScript("OnClick", function(self, _, down)
			if down ~= (self:GetAttribute("useOnKeyDown") ~= false) then
				return
			end
			ns.Send("PRESSED", self:GetAttribute("padline-layer"), self:GetAttribute("padline-spot"))
			if ns.Logging("press") then
				lastPress = { at = debugprofilestop(), what = self:GetAttribute("padline-bind") }
				local kind = self:GetAttribute("type")
				local value = kind and self:GetAttribute(kind)
				ns.Log("press", "%s · %s %s", lastPress.what, tostring(kind), tostring(value))
			end
		end)
		buttons[index] = button
	end
	return button
end

local FIELDS = { "type", "spell", "item", "macro", "action", "command", "ring" }
local function SetMode(button, mode, action)
	for _, field in ipairs(FIELDS) do
		button:SetAttribute(mode .. field, nil)
	end
	if not action then
		return
	end
	if action.kind == "command" then
		button:SetAttribute(mode .. "command", action.name)
	elseif action.kind == "ring" then
		button:SetAttribute(mode .. "ring", ns.RingButtonName and ns.RingButtonName(action.name))
	elseif action.kind == "spell" then
		button:SetAttribute(mode .. "type", "spell")
		button:SetAttribute(mode .. "spell", action.id)
	elseif action.kind == "item" then
		button:SetAttribute(mode .. "type", "item")
		button:SetAttribute(mode .. "item", "item:" .. action.id)
	elseif action.kind == "macro" then
		button:SetAttribute(mode .. "type", "macro")
		button:SetAttribute(mode .. "macro", action.name)
	elseif action.kind == "action" then
		button:SetAttribute(mode .. "type", "action")
		button:SetAttribute(mode .. "action", action.slot)
	end
end

-- The game's Shift and Ctrl for pad buttons become LT and RT, so each layer is its own key.
local function Triggers()
	ns.db.cvarsBefore = ns.db.cvarsBefore or {
		GamePadEmulateShift = GetCVar("GamePadEmulateShift"), GamePadEmulateCtrl = GetCVar("GamePadEmulateCtrl"),
	}
	SetCVar("GamePadEmulateShift", "PADLTRIGGER")
	SetCVar("GamePadEmulateCtrl", "PADRTRIGGER")
end

-- Makes the buttons again from the binds in use. Out of a fight only; in one, it waits.
function ns.ApplyBinds(why)
	if InCombatLockdown() then
		pending = why or "change"
		ns.Log("bind", "rebuild queued until the fight ends (%s)", pending)
		return false
	end
	Triggers()
	header:ClearBindings()
	local binds = ns.Binds()
	used = 0
	local holds = 0
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		for _, entry in ipairs(ns.SPOTS) do
			local bind = binds[layer][entry.spot]
			local combat = ns.CombatAction(layer, entry.spot)
			if combat or (bind and bind.idle) then
				used = used + 1
				local button = Button(used)
				button:SetAttribute("padline-key", ns.KeyFor(layer, entry.spot))
				button:SetAttribute("padline-bind", ns.BindName(layer, entry.spot))
				button:SetAttribute("padline-layer", layer)
				button:SetAttribute("padline-spot", entry.spot)
				SetMode(button, "combat-", combat)
				SetMode(button, "idle-", bind and bind.idle)
				local hold = ns.HoldAction(layer, entry.spot)
				SetMode(button, "hold-", hold)
				button:SetAttribute("useOnKeyDown", not hold)
				button:SetAttribute("padline-pending", nil)
				if hold then
					holds = holds + 1
					clock:SetFrameRef("h" .. holds, button)
				end
				header:SetFrameRef("b" .. used, button)
			end
		end
	end
	for index = used + 1, #buttons do
		local button = buttons[index]
		SetMode(button, "combat-", nil)
		SetMode(button, "idle-", nil)
		SetMode(button, "hold-", nil)
		button:SetAttribute("type", nil)
	end
	header:SetAttribute("count", used)
	clock:SetAttribute("count", holds)
	clock:SetAttribute("ticks", ns.db.holdTicks)
	header:Execute(("local newstate = %q; "):format(InCombatLockdown() and "combat" or "nocombat") .. SWAP)
	ns.Log("bind", "%d buttons bound (%s)", used, why or "login")
	ns.Send("BINDS_APPLIED")
	return true
end

function ns.BoundButtons()
	return used
end

ns.On("PLAYER_REGEN_ENABLED", function()
	if pending then
		local why = pending
		pending = nil
		ns.ApplyBinds("after the fight: " .. why)
	end
end)

-- The Hold action a button really gets: none if it or any tap of the button is a command.
function ns.HoldAction(layer, spot)
	local bind = ns.GetBind(layer, spot)
	local hold = bind and bind.hold
	if not hold then
		return nil
	end
	local combat = ns.CombatAction(layer, spot)
	local function Key(action)
		return action and (action.kind == "command" or action.kind == "ring")
	end
	if Key(hold) or Key(combat) or Key(bind.idle) then
		return nil
	end
	return hold
end

ns.On("PLAYER_LOGIN", function()
	RegisterStateDriver(clock, "padlinehold", "idle")
	RegisterStateDriver(header, "combat", "[combat] combat; nocombat")
	ns.ApplyBinds("login")
end)

ns.On("ACTIVE_TALENT_GROUP_CHANGED", function()
	ns.ApplyBinds("talent group changed")
end)

-- With debug on: how long from the press to the game sending the cast. A long gap is the
-- game's spell queue or a busy frame, not Padline.
ns.On("UNIT_SPELLCAST_SENT", function(_, unit, _, _, spellID)
	if unit == "player" and lastPress and ns.Logging("cast") then
		ns.Log("cast", "sent %s +%d ms after %s", tostring(spellID), debugprofilestop() - lastPress.at, lastPress.what)
		lastPress = nil
	end
end)
