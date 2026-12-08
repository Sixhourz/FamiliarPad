-- Turning binds into presses. Out of a fight, each bound layer and spot gets a secure button
-- of its own (PadlineButton<n>), and its key is bound to it once. During a fight nothing is
-- bound again: one secure header watches the fight start and end (a state driver) and, in
-- restricted code, sets each button to its In Combat or Out of Combat action. A command (Jump,
-- Interact) can't be a button's action, so the header binds the key to the command instead.
-- Every button fires on the down press.
--
-- Each button keeps both actions in attributes the snippet copies from:
--   combat-type / combat-spell / combat-item / combat-macro, or combat-command
--   idle-type / ...                                           , or idle-command
-- and its key in "padline-key".

local _, ns = ...

local header = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
local buttons = {} -- every button made, reused by index
local used = 0
local pending -- why a rebuild waits for the fight to end

-- Copies one mode's attributes onto the live ones, or binds the key to its command.
local SWAP = [[
	local mode = newstate == "combat" and "combat-" or "idle-"
	for index = 1, self:GetAttribute("count") or 0 do
		local button = self:GetFrameRef("b" .. index)
		local key = button:GetAttribute("padline-key")
		local command = button:GetAttribute(mode .. "command")
		if not command and mode == "idle-" and not button:GetAttribute("idle-type") then
			mode = "combat-"
			command = button:GetAttribute("combat-command")
		end
		if command then
			self:SetBinding(true, key, command)
		else
			button:SetAttribute("type", button:GetAttribute(mode .. "type"))
			button:SetAttribute("spell", button:GetAttribute(mode .. "spell"))
			button:SetAttribute("item", button:GetAttribute(mode .. "item"))
			button:SetAttribute("macro", button:GetAttribute(mode .. "macro"))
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
		button:RegisterForClicks("AnyDown")
		button:Hide()
		buttons[index] = button
	end
	return button
end

local FIELDS = { "type", "spell", "item", "macro", "command" }
local function SetMode(button, mode, action)
	for _, field in ipairs(FIELDS) do
		button:SetAttribute(mode .. field, nil)
	end
	if not action then
		return
	end
	if action.kind == "command" then
		button:SetAttribute(mode .. "command", action.name)
	elseif action.kind == "spell" then
		button:SetAttribute(mode .. "type", "spell")
		button:SetAttribute(mode .. "spell", action.id)
	elseif action.kind == "item" then
		button:SetAttribute(mode .. "type", "item")
		button:SetAttribute(mode .. "item", "item:" .. action.id)
	elseif action.kind == "macro" then
		button:SetAttribute(mode .. "type", "macro")
		button:SetAttribute(mode .. "macro", action.name)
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
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		for _, entry in ipairs(ns.SPOTS) do
			local bind = binds[layer][entry.spot]
			if bind and (bind.combat or bind.idle) then
				used = used + 1
				local button = Button(used)
				button:SetAttribute("padline-key", ns.KeyFor(layer, entry.spot))
				button:SetAttribute("padline-bind", layer .. ":" .. entry.spot)
				SetMode(button, "combat-", bind.combat)
				SetMode(button, "idle-", bind.idle)
				header:SetFrameRef("b" .. used, button)
			end
		end
	end
	for index = used + 1, #buttons do
		local button = buttons[index]
		SetMode(button, "combat-", nil)
		SetMode(button, "idle-", nil)
		button:SetAttribute("type", nil)
	end
	header:SetAttribute("count", used)
	header:Execute(("local newstate = %q; "):format(InCombatLockdown() and "combat" or "nocombat") .. SWAP)
	ns.Log("bind", "%d buttons bound (%s)", used, why or "login")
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

ns.On("PLAYER_LOGIN", function()
	RegisterStateDriver(header, "combat", "[combat] combat; nocombat")
	ns.ApplyBinds("login")
end)

ns.On("ACTIVE_TALENT_GROUP_CHANGED", function()
	ns.ApplyBinds("talent group changed")
end)
