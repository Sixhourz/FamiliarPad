-- More of the client for FamiliarPad, loaded after mock_wow.lua: CVars, override bindings, pad
-- buttons, and the restricted ("secure") code that runs snippets on secure frames.
--
-- MOCK.Press(key[, up]) presses a pad key as the game would: it finds the key's override
-- binding (the highest priority wins), clicks the bound button or runs the bound command.
-- What happened goes into MOCK.fired: "spell:6343", "item:5512", "macro:Name",
-- "command:JUMP". Snippets (a header's _onstate-*, Execute, a wrapped OnClick) run in a
-- sandbox with only what the game's restricted environment offers
-- (blizzard_restrictedaddonenvironment/restrictedenvironment.lua in Forever 1.60.1), and may
-- change secure frames in combat, as real snippets may.

local M = MOCK

-- CVars as strings, the way the game keeps them.
M.cvarValues = { ActionButtonUseKeyDown = "1", GamePadEmulateShift = "none", GamePadEmulateCtrl = "none", GamePadEmulateAlt = "none", taintLog = "0", countdownForCooldowns = "0",
	cooldownViewerEnabled = "0", showSwingTimer = "0", damageMeterEnabled = "0", damageMeterResetOnNewInstance = "1" }
function GetCVar(name) return M.cvarValues[name] end
function SetCVar(name, value)
	M.cvarValues[name] = value ~= nil and tostring(value) or nil
	return true
end

-- The camera calls (targetlogic.lua uses them on L1 + R1): counted, so a test can see them.
M.camera = { zoom = 0, flips = 0, centred = 0 }
function CameraZoomIn(amount) M.camera.zoom = M.camera.zoom + (amount or 0) end
function CameraZoomOut(amount) M.camera.zoom = M.camera.zoom - (amount or 0) end
function FlipCameraYaw() M.camera.flips = M.camera.flips + 1 end
function CenterCamera() M.camera.centred = M.camera.centred + 1 end

-- Override bindings: M.bindings[key] = list of { owner, priority, kind, target }.
M.bindings = {}
local function Bind(owner, priority, key, kind, target, mouse)
	key = key:upper()
	local list = M.bindings[key] or {}
	M.bindings[key] = list
	for index = #list, 1, -1 do
		if list[index].owner == owner then
			table.remove(list, index)
		end
	end
	if target then
		table.insert(list, { owner = owner, priority = priority and true or false, kind = kind, target = target, mouse = mouse })
	end
end
local function Insecure(name)
	if M.combat and not M.restricted then
		M.blocked = M.blocked + 1
		error("ADDON_ACTION_BLOCKED: " .. name, 3)
	end
end
function SetOverrideBindingClick(owner, priority, key, buttonName, mouse)
	Insecure("SetOverrideBindingClick")
	Bind(owner, priority, key, "click", buttonName, mouse)
end
-- What a key does now, overrides included: "CLICK Name:Button" or the command.
function GetBindingAction(key)
	local binding = M.BindingOf(key)
	if not binding then
		return ""
	end
	if binding.kind == "click" then
		return "CLICK " .. binding.target .. ":" .. (binding.mouse or "LeftButton")
	end
	return binding.target
end
function SetOverrideBinding(owner, priority, key, command)
	Insecure("SetOverrideBinding")
	Bind(owner, priority, key, "command", command)
end
function ClearOverrideBindings(owner)
	Insecure("ClearOverrideBindings")
	for _, list in pairs(M.bindings) do
		for index = #list, 1, -1 do
			if list[index].owner == owner then
				table.remove(list, index)
			end
		end
	end
end
-- The binding a key has now: the newest priority one, else the newest.
function M.BindingOf(key)
	local list = M.bindings[key:upper()] or {}
	for index = #list, 1, -1 do
		if list[index].priority then
			return list[index]
		end
	end
	return list[#list]
end

M.fired = {}
function M.Press(key, up)
	local binding = M.BindingOf(key)
	if not binding then
		return false
	end
	if binding.kind == "command" then
		if not up then
			table.insert(M.fired, "command:" .. binding.target)
			-- (The game's Game Menu key runs its Escape order, with the pad's button down.)
			if binding.target == "TOGGLEGAMEMENU" then
				local index = M.ButtonIndex and M.ButtonIndex(key)
				local state = M.padState
				if index and state and state.buttons then state.buttons[index + 1] = true end
				ToggleGameMenu()
				if index and state and state.buttons then state.buttons[index + 1] = false end
			end
		end
		return true
	end
	local button = _G[binding.target]
	assert(button, "no button named " .. tostring(binding.target))
	-- (The game gives a button bound to several keys ONE release: the first key let go after
	-- its presses. Any other key's release is lost. The author's log, 9 Dec: a ring's two stick
	-- directions and its own button all on one button lost two of the three.)
	if up then
		if not button.keyHeld then
			return true
		end
		button.keyHeld = nil
	else
		button.keyHeld = true
	end
	-- (A binding click reaches the button only for the presses it's registered for.)
	local wanted = up and "Up" or "Down"
	for _, which in ipairs(button.clicks or {}) do
		if which == "Any" .. wanted or which:find(wanted .. "$") then
			button:Click(binding.mouse or "LeftButton", not up)
			return true
		end
	end
	return true
end

-- A secure action button fires its action: type and the matching attribute, as the client
-- reads them (type1 before type). It acts on the down press if its "useOnKeyDown" attribute
-- (else the ActionButtonUseKeyDown setting) says so, otherwise on the release
-- (SecureActionButton_OnClick, securetemplates.lua in Forever 1.60.1).
local ACTION_ATTRIBUTE = { spell = "spell", item = "item", macro = "macro", action = "action" }
-- An attribute for the clicked mouse button, as SecureButton_GetModifiedAttribute reads it: the
-- button's suffix ("1" LeftButton, "2" RightButton, "-<name>" any other) first, then none.
local function ButtonAttribute(self, name, button)
	local suffix = button == "LeftButton" and "1" or button == "RightButton" and "2" or ("-" .. tostring(button))
	local value = self:GetAttribute(name .. suffix)
	if value == nil then
		value = self:GetAttribute("*" .. name .. suffix)
	end
	if value == nil then
		value = self:GetAttribute(name)
	end
	return value
end
M.TEMPLATES.SecureActionButtonTemplate = function(frame)
	frame.protected = true
	frame.scripts.OnClick = function(self, button, down)
		local onDown = self:GetAttribute("useOnKeyDown")
		if onDown == nil then
			onDown = GetCVar("ActionButtonUseKeyDown") ~= "0"
		end
		-- (pressAndHoldAction: acts on the press, and on the release with "typerelease".)
		local hold = self:GetAttribute("pressAndHoldAction")
		if hold then
			onDown = true
		end
		if (down and not onDown) or (not down and onDown and not hold) then
			return
		end
		-- (A ring's slice: the snippet returned "sN"; a press-and-hold button acts on the release
		-- with the slice's "*typerelease-sN" and its other "*...-sN" attributes.)
		local slice = type(button) == "string" and button:match("^s%d+$")
		if slice then
			local kind = self:GetAttribute("*typerelease-" .. slice)
			local field = ({ spell = "spell", item = "item", macro = "macro", pet = "action", raidtarget = "marker" })[kind]
			if field then
				local value = self:GetAttribute("*" .. field .. "-" .. slice)
				if kind == "macro" and value == nil then
					value = self:GetAttribute("*macrotext-" .. slice)
				end
				table.insert(M.fired, kind .. ":" .. tostring(value))
			end
			return
		end
		-- (The release of a press-and-hold button reads "typerelease" instead of "type".)
		local kind = ButtonAttribute(self, (hold and not down) and "typerelease" or "type", button)
		if kind == "click" then
			-- (SECURE_ACTIONS.click: delegate:Click(button), with no down press.)
			local delegate = ButtonAttribute(self, "clickbutton", button)
			table.insert(M.fired, "click:" .. tostring(delegate and delegate:GetName()) .. (down and " down" or " up"))
			if delegate then
				delegate:Click(button)
			end
			return
		end
		if kind == "raidtarget" then
			-- (SECURE_ACTIONS.raidtarget: "action" set or clear, "marker" the one to set.)
			local action = ButtonAttribute(self, "action", button)
			table.insert(M.fired, "raidtarget:" .. tostring(action) .. (action == "set" and (":" .. tostring(ButtonAttribute(self, "marker", button))) or ""))
			return
		end
		local attribute = ACTION_ATTRIBUTE[kind]
		if attribute then
			local value = ButtonAttribute(self, attribute, button)
			if kind == "macro" and not value then
				value = ButtonAttribute(self, "macrotext", button)
			end
			table.insert(M.fired, kind .. ":" .. tostring(value))
			-- (Who it went to: the button's unit, as the game's spell and action types take it.)
			M.firedUnit = ButtonAttribute(self, "unit", button)
			-- (/click <name> [mouse button] [down], as the game's CLICK slash command runs it.)
			if kind == "macro" and type(value) == "string" then
				for line in value:gmatch("[^\n]+") do
					local name, mouse, pressed = line:match("^/click%s+(%S+)%s*(%S*)%s*(%S*)")
					local target = name and _G[name]
					if target then
						target:Click(mouse ~= "" and mouse or "LeftButton", pressed == "1" or pressed == "true")
					end
				end
			end
		end
	end
end

-- Frame:Click as the game does: runs OnClick (wrapped snippets first) with the mouse button
-- and whether it's the down press.
local Frame = getmetatable(CreateFrame("Frame")).__index
function Frame:RegisterForClicks(...)
	self.clicks = { ... }
end
-- (Like the game's Button:Click, down is false unless given: SECURE_ACTIONS.click and a plain
-- Click() reach a button as its release.)
function Frame:Click(button, down)
	down = down and true or false
	if self.preClick then
		M.runAs = self.preClickOwner
		local ok, result = pcall(M.RunSnippet, self, self.preClick, button, down, self.preClickOwner)
		M.runAs = nil
		if not ok then
			error(result, 2)
		end
		if result == false then
			return
		elseif type(result) == "string" then
			button = result
		end
	end
	if self.scripts.PreClick then
		self.scripts.PreClick(self, button or "LeftButton", down)
	end
	local script = self.scripts.OnClick
	if script then
		script(self, button or "LeftButton", down)
	end
	if self.scripts.PostClick then
		self.scripts.PostClick(self, button or "LeftButton", down)
	end
end
function Frame:GetName() return self.name end

-- Restricted code: a snippet's globals are only these.
-- A header's snippets share one environment (their globals, like OPEN, last between them).
M.environments = setmetatable({}, { __mode = "k" })
local function Environment(frame)
	if M.environments[frame] then
		return M.environments[frame]
	end
	local environment = {
		newtable = function() return {} end,
		wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
		PlayerInCombat = function() return M.combat end,
		IsGamePadEnabled = function() return true end,
		GetGamePadState = function() return M.padState or { buttons = {} } end,
		SecureCmdOptionParse = function(text) return M.ParseOptions(text) end,
		-- (restrictedenvironment.lua: the unit questions a snippet may ask.)
		UnitExists = function(unit) return M.units[unit] ~= nil end,
		UnitIsDead = function(unit) return M.dead[unit] == true end,
		UnitPlayerOrPetInParty = function(unit) return M.inParty[unit] == true end,
		PlayerCanAssist = function(unit) return M.units[unit] ~= nil and not M.hostile[unit] end,
		PlayerInGroup = function() return M.group end,
		tostring = tostring, tonumber = tonumber, type = type, pairs = pairs, ipairs = ipairs,
		select = select, string = string, table = table, math = math, strsplit = strsplit, print = print,
	}
	M.environments[frame] = environment
	return environment
end
-- What a snippet's self can do beyond a frame's own methods: frame refs and bindings it owns.
-- In the game these are methods of a frame HANDLE only (restrictedframes.lua HANDLE:*): out of
-- a snippet a frame has none of them, so calling one there stops with an error, as it would.
local function HandleOnly(name)
	if not M.restricted then
		error("attempt to call method '" .. name .. "' (a nil value): only a frame handle inside a snippet has it", 3)
	end
end
-- A snippet reads only plain values from an attribute: a frame kept in one comes back nil
-- (restrictedframes.lua HANDLE:GetAttribute scrubs everything but strings, numbers, booleans and
-- frame handles; a frame set from Lua is a table, not a handle). So a snippet can't copy a
-- "clickbutton" from one attribute to another: the author's log of 9 Dec, the game's Interact never
-- got its release.
local getAttribute = Frame.GetAttribute
function Frame:GetAttribute(name)
	local value = getAttribute(self, name)
	if M.restricted and type(value) == "table" then
		return nil
	end
	return value
end
function Frame:GetFrameRef(name)
	HandleOnly("GetFrameRef")
	return self.attributes and self.attributes["frameref-" .. name]
end
function Frame:SetBindingClick(priority, key, target, mouse)
	HandleOnly("SetBindingClick")
	Bind(self, priority, key, "click", type(target) == "table" and target:GetName() or target, mouse)
end
function Frame:SetBinding(priority, key, command)
	HandleOnly("SetBinding")
	Bind(self, priority, key, "command", command)
end
function Frame:ClearBinding(key)
	HandleOnly("ClearBinding")
	local list = M.bindings[key:upper()] or {}
	for index = #list, 1, -1 do
		if list[index].owner == self then
			table.remove(list, index)
		end
	end
end
function Frame:ClearBindings()
	HandleOnly("ClearBindings")
	for _, list in pairs(M.bindings) do
		for index = #list, 1, -1 do
			if list[index].owner == self then
				table.remove(list, index)
			end
		end
	end
end

function M.RunSnippet(frame, body, ...)
	-- (The game's restricted code refuses the word "function" anywhere, strings too, and
	-- curly braces: RestrictedExecution.lua.)
	if body:find("function", 1, true) then
		error("snippet: The function keyword is not permitted", 2)
	end
	if body:find("[{}]") then
		error("snippet: curly braces are not permitted", 2)
	end
	local fn = assert(loadstring("local self, a1, a2, a3 = ...; " .. body, "snippet"))
	setfenv(fn, Environment(M.runAs or frame))
	local before = M.restricted
	M.restricted = true
	local ok, err = pcall(fn, frame, ...)
	M.restricted = before
	if not ok then
		error("snippet: " .. tostring(err), 2)
	end
	return err
end

-- Secure frames may change in restricted code even in combat.
local setAttribute = Frame.SetAttribute
function Frame:SetAttribute(name, value)
	if M.restricted then
		self.attributes = self.attributes or {}
		self.attributes[name] = value
		-- (As the game: a frame's OnAttributeChanged runs for an attribute set in a snippet too;
		-- an add-on's hooked handler runs as the add-on's own code, outside the snippet.)
		local changed = self.scripts and self.scripts.OnAttributeChanged
		if changed then
			local was = M.restricted
			M.restricted = nil
			changed(self, name, value)
			M.restricted = was
		end
		return
	end
	return setAttribute(self, name, value)
end



-- State drivers: RegisterStateDriver(frame, "combat", "[combat] combat; nocombat").
M.drivers = {}
function M.ParseOptions(text)
	for clause in (text .. ";"):gmatch("%s*(.-)%s*;") do
		local conditions, value = clause:match("^%[(.-)%]%s*(.*)$")
		if not conditions then
			return clause
		end
		local all = true
		local unit = "target"
		for condition in conditions:gmatch("[^,]+") do
			condition = condition:gsub("%s", "")
			local negate = condition:sub(1, 2) == "no"
			local name = negate and condition:sub(3) or condition
			local truth
			if condition:sub(1, 1) == "@" then
				unit, truth, negate = condition:sub(2), true, false
			elseif name == "exists" then
				truth = M.units[unit] ~= nil
			elseif name == "harm" then
				truth = M.units[unit] ~= nil and M.hostile[unit] == true
			elseif name == "help" then
				truth = M.units[unit] ~= nil and not M.hostile[unit]
			elseif name == "dead" then
				truth = M.units[unit] ~= nil and M.dead[unit] == true
			elseif name == "combat" then
				truth = M.combat
			elseif name == "mod:shift" then
				truth = M.shift
			elseif name == "mod:ctrl" then
				truth = M.ctrl
			else
				truth = M.conditions and M.conditions[name] or false
			end
			if negate then
				truth = not truth
			end
			all = all and truth
		end
		if all then
			return value
		end
	end
end
-- Units in macro options: [@unit] picks who the next conditions ask about (the target by
-- default); exists, harm, help and dead read MOCK.units, MOCK.hostile and MOCK.dead.
SecureCmdOptionParse = function(text) return M.ParseOptions(text) end
function RegisterStateDriver(frame, state, condition)
	Insecure("RegisterStateDriver")
	M.drivers[frame] = M.drivers[frame] or {}
	M.drivers[frame][state] = { condition = condition }
	M.UpdateDrivers()
end
function UnregisterStateDriver(frame, state)
	if M.drivers[frame] then
		M.drivers[frame][state] = nil
	end
end
function M.UpdateDrivers()
	for frame, states in pairs(M.drivers) do
		for state, driver in pairs(states) do
			-- (Against the frame's own state now, so a snippet that set it to something else
			-- is put back on the next check: the hold clock in Core/Press.lua counts on it.)
			local value = M.ParseOptions(driver.condition)
			if value ~= frame:GetAttribute("state-" .. state) then
				driver.value = value
				local before = M.restricted
				M.restricted = true
				frame:SetAttribute("state-" .. state, value)
				M.restricted = before
				local body = frame:GetAttribute("_onstate-" .. state)
				if body then
					M.RunSnippet(frame, "local newstate = a1; " .. body, value)
				end
			end
		end
	end
end
-- Combat starts and ends: drivers update the moment it changes, before add-ons hear of it.
local enter, leave = M.EnterCombat, M.LeaveCombat
function M.EnterCombat()
	M.combat = true
	M.UpdateDrivers()
	M.combat = false
	enter()
end
function M.LeaveCombat()
	leave()
	M.UpdateDrivers()
end
-- SecureHandler_OnLoad gives these templates Execute, WrapScript and SetFrameRef; other frames
-- have none of them (securehandlers.lua).
local function SecureHandler(frame)
	frame.protected = true
	frame.SetFrameRef = function(self, name, target) SecureHandlerSetFrameRef(self, name, target) end
	frame.Execute = function(self, body)
		Insecure("Execute")
		M.RunSnippet(self, body)
	end
	frame.WrapScript = function(self, target, script, preBody) SecureHandlerWrapScript(target, script, self, preBody) end
end
M.TEMPLATES.SecureHandlerStateTemplate = SecureHandler
M.TEMPLATES.SecureHandlerBaseTemplate = SecureHandler
M.TEMPLATES.SecureHandlerAttributeTemplate = SecureHandler
-- Wrapping a script: SecureHandlerWrapScript(frame, "OnClick", header, preBody, postBody).
function SecureHandlerWrapScript(frame, script, header, preBody)
	Insecure("SecureHandlerWrapScript")
	if script == "OnClick" then
		-- (The snippet sees self, button, down and control, the header's handle, as the game's
		-- does: restrictedexecution.lua names only "control", there is no "owner".)
		frame.preClick = "local button, down, control = a1, a2, a3; " .. preBody
		frame.preClickOwner = header
	end
end

-- (The game's refuses a missing frame: "Invalid reference frame".)
function SecureHandlerSetFrameRef(frame, name, target)
	assert(type(target) == "table", "Invalid reference frame")
	frame.attributes = frame.attributes or {}
	frame.attributes["frameref-" .. name] = target
end
M.TEMPLATES.SecureFrameTemplate = function(frame) frame.protected = true end

-- The talent group in use (1 or 2).
M.talentGroup = 1
-- (Forever has C_SpecializationInfo.GetActiveSpecGroup; GetActiveTalentGroup's fallback
-- isn't loaded there.)
C_SpecializationInfo = C_SpecializationInfo or {}
function C_SpecializationInfo.GetActiveSpecGroup() return M.talentGroup end
function GetSpecialization() return nil end

-- The game's controller binds live in action slots (Core/Crossbar.lua): MOCK.actions[slot] =
-- { kind, id }. The first crossbar slot is 145 here, a made-up number.
M.actions = {}
C_GamepadUI = { GetFirstGamepadActionStorageSlotIndex = function() return 145 end }
function HasAction(slot) return M.actions[slot] ~= nil end
function GetActionInfo(slot)
	local action = M.actions[slot]
	if action then
		return action[1], action[2]
	end
end
function GetMacroInfo(id) return M.macroNames and M.macroNames[id] end

-- Pad buttons reaching frames: a shown frame with EnableGamePadButton(true) gets
-- OnGamePadButtonDown("PAD1"); the newest such frame first, as the topmost would.
function Frame:EnableGamePadButton(enable) self.gamePadButton = enable end
-- (The game has no pad-only switch, so FamiliarPad never lets a caught pad press go on to the
-- bindings: a window that needs a binding binds every key instead, UI.PadKeys.)
function Frame:EnableGamePadStick(enable) self.gamePadStick = enable end
-- A stick reaching the newest shown frame that takes sticks: OnGamePadStick(stick, x, y, len).
function M.PadStick(stick, x, y)
	local len = math.sqrt(x * x + y * y)
	for index = #M.frames, 1, -1 do
		local frame = M.frames[index]
		if frame.gamePadStick and frame.scripts.OnGamePadStick then
			local shown, parent = true, frame
			while parent do
				if not parent.shown then shown = false end
				parent = parent.parent
			end
			if shown then
				frame.scripts.OnGamePadStick(frame, stick, x, y, len)
				return true
			end
		end
	end
end
-- One frame of the game's stick input, as the game sends it (Controller Forever's notes): each
-- real stick that moved (Left, Right), then what the game does with each (Movement, Camera).
-- Each event goes to the shown frames that take sticks, top strata first, newest first among
-- equals; one that doesn't let input through keeps it. What nobody kept reaches the game:
-- MOCK.stickGame.Movement / .Camera / .Left / .Right count those (a real stick that reaches the
-- game walks or turns the camera by itself, as Movement and Camera do). Then each such frame's OnUpdate runs (the
-- frame's end). left / right: { x, y } or nil (still).
local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
M.stickGame = { Movement = 0, Camera = 0, Left = 0, Right = 0 }
function M.StickFrame(left, right)
	local takers = {}
	local function Shown(frame)
		while frame do
			if not frame.shown then return false end
			frame = frame.parent
		end
		return true
	end
	local function Takers()
		local list = {}
		for index = #M.frames, 1, -1 do
			local frame = M.frames[index]
			if frame.gamePadStick and frame.scripts.OnGamePadStick and Shown(frame) then
				table.insert(list, { frame = frame, rank = STRATA[frame.strata or "MEDIUM"] or 3, at = index })
			end
		end
		table.sort(list, function(a, b) if a.rank ~= b.rank then return a.rank > b.rank end return a.at > b.at end)
		return list
	end
	local function Send(stick, x, y)
		local len = math.sqrt(x * x + y * y)
		-- (Who takes it is decided as it comes: a frame shown by the event before gets it.)
		for _, entry in ipairs(Takers()) do
			takers[entry.frame] = true
			entry.frame.scripts.OnGamePadStick(entry.frame, stick, x, y, len)
			if not entry.frame.propagate then
				return false
			end
		end
		return true
	end
	-- (MOCK.stickRestSends: the game also sends a resting stick, at length 0.)
	if left or M.stickRestSends then
		if Send("Left", left and left[1] or 0, left and left[2] or 0) and left then M.stickGame.Left = M.stickGame.Left + 1 end
	end
	if right or M.stickRestSends then
		if Send("Right", right and right[1] or 0, right and right[2] or 0) and right then M.stickGame.Right = M.stickGame.Right + 1 end
	end
	if left and Send("Movement", left[1], left[2]) then M.stickGame.Movement = M.stickGame.Movement + 1 end
	if right and Send("Camera", right[1], right[2]) then M.stickGame.Camera = M.stickGame.Camera + 1 end
	-- (The pad's state at the frame's end: these sticks.)
	local function State(stick)
		local x, y = stick and stick[1] or 0, stick and stick[2] or 0
		return { x = x, y = y, len = math.sqrt(x * x + y * y) }
	end
	M.padState = { stickCount = 2, sticks = { State(left), State(right) }, buttons = M.padState and M.padState.buttons or {} }
	for _, entry in ipairs(Takers()) do
		takers[entry.frame] = true
	end
	for frame in pairs(takers) do
		if Shown(frame) and frame.scripts.OnUpdate then
			frame.scripts.OnUpdate(frame, 0.016)
		end
	end
end
local function Visible(frame)
	while frame do
		if not frame.shown then
			return false
		end
		frame = frame.parent
	end
	return true
end
function M.Pad(button)
	for index = #M.frames, 1, -1 do
		local frame = M.frames[index]
		if frame.gamePadButton and Visible(frame) and frame.scripts.OnGamePadButtonDown then
			frame.scripts.OnGamePadButtonDown(frame, button)
			M.Flush()
			if not frame.propagate then
				return true
			end
		end
	end
	return M.Press(button)
end

-- The shoulders as the pad itself reports them (buttons 5 and 6 here): MOCK.Shoulders(lb, rb).
function M.Shoulders(lb, rb)
	M.lb, M.rb = lb or false, rb or false
	M.Triggers(M.lt, M.rt)
end
-- L3 and R3 held down, as the pad's state shows them (buttons 9 and 10).
function M.SticksDown(l3, r3)
	M.l3, M.rr3 = l3 or false, r3 or false
	M.Triggers(M.lt, M.rt)
end

-- The spellbook, as C_SpellBook gives it: MOCK.spellbook = { { name, icon, { spellID, ... } }, ... }.
M.spellbook = {}
C_SpellBook = C_SpellBook or {}
Enum = Enum or {}
Enum.SpellBookSpellBank = Enum.SpellBookSpellBank or { Player = 0, Pet = 1 }
Enum.SpellBookItemType = Enum.SpellBookItemType or { None = 0, Spell = 1, FutureSpell = 2, PetAction = 3, Flyout = 4 }
function C_SpellBook.GetNumSpellBookSkillLines() return #M.spellbook end
function C_SpellBook.GetSpellBookSkillLineInfo(index)
	local line = M.spellbook[index]
	if not line then
		return nil
	end
	local offset = 0
	for i = 1, index - 1 do
		offset = offset + #M.spellbook[i][3]
	end
	return { name = line[1], iconID = line[2], itemIndexOffset = offset, numSpellBookItems = #line[3] }
end
function C_SpellBook.GetSpellBookItemInfo(index)
	local count = 0
	for _, line in ipairs(M.spellbook) do
		for _, spellID in ipairs(line[3]) do
			count = count + 1
			if count == index then
				local spell = M.spells[spellID]
				-- (A third field is the rank's text, "Rank 2": the book holds every rank.)
				return { spellID = spellID, itemType = Enum.SpellBookItemType.Spell, isPassive = false,
					name = spell and spell[1], iconID = spell and spell[2], subName = spell and spell[3] or "" }
			end
		end
	end
end
-- (The game's own rank filter: an item is low rank when the book holds a higher rank of it.)
function C_SpellBook.IsSpellBookItemLowRank(index)
	local item = C_SpellBook.GetSpellBookItemInfo(index)
	local rank = item and tonumber((item.subName or ""):match("%d+")) or 0
	for other = 1, 400 do
		local each = C_SpellBook.GetSpellBookItemInfo(other)
		if not each then
			break
		end
		if each.name == item.name and (tonumber((each.subName or ""):match("%d+")) or 0) > rank then
			return true
		end
	end
	return false
end
function C_Spell.GetSpellTexture(spellID)
	local spell = M.spells[spellID]
	return spell and spell[2]
end

-- Picking up and placing actions: MOCK.cursor holds { kind, id }.
-- (Forever has only the C_ versions: no global PickupSpell or PickupItem, and no deprecation
-- fallback for them.)
function C_Spell.PickupSpell(spellID) M.cursor = { "spell", spellID } end
function C_Item.PickupItem(itemID) M.cursor = { "item", itemID } end
function PickupMacro(name) M.cursor = { "macro", name } end
function PickupAction(slot)
	M.cursor, M.actions[slot] = M.actions[slot], nil
end
function PlaceAction(slot)
	if M.combat then
		error("ADDON_ACTION_BLOCKED: PlaceAction", 2)
	end
	M.cursor, M.actions[slot] = M.actions[slot], M.cursor
	M.Fire("ACTIONBAR_SLOT_CHANGED", slot)
end
function ClearCursor() M.cursor = nil end
function GetCursorInfo()
	if M.cursor then
		return M.cursor[1], M.cursor[2]
	end
end

-- The bar's game calls, by action slot (C_ActionBar) or by spell (C_Spell):
--   MOCK.cooldowns[slot] = { start, duration, gcd = true }   (gcd: the global cooldown only)
--   MOCK.charges[slot] = { current, max, start, duration }    (start, duration: a charge coming back)
--   MOCK.lossOfControl[slot] = { start, duration }
--   MOCK.spellCooldowns[spell], MOCK.spellCharges[spell]: the same for a spell
--   MOCK.unusable, MOCK.noMana, MOCK.outOfRange (true: out; false: in range; nil: no range)
--   MOCK.counts[slot or "item" .. id], MOCK.displayCounts[slot or "spell" .. id] (the game's own words)
--   MOCK.currentActions, MOCK.autoRepeatActions, MOCK.attackActions, MOCK.equippedActions, by slot
--   MOCK.secretCooldowns = true: the numbers are hidden (a restricted fight), as the game hides them
-- The numbers go to a cooldown frame through a duration object (C_ActionBar.GetActionCooldownDuration
-- and Cooldown:SetCooldownFromDurationObject), which is how add-on code may show a hidden cooldown;
-- SetCooldown refuses a hidden number, as the game does.
M.cooldowns, M.unusable, M.noMana, M.outOfRange, M.counts = {}, {}, {}, {}, {}
M.charges, M.lossOfControl, M.spellCooldowns, M.spellCharges, M.displayCounts = {}, {}, {}, {}, {}
M.currentActions, M.autoRepeatActions, M.attackActions, M.equippedActions = {}, {}, {}, {}
M.rangeChecks = {}
local function Hidden(value)
	if M.secretCooldowns then
		return M.SECRET
	end
	return value
end
local function CooldownInfo(cd)
	return { startTime = Hidden(cd and cd[1] or 0), duration = Hidden(cd and cd[2] or 0), modRate = Hidden(1),
		isEnabled = true, isActive = cd ~= nil and cd[2] > 0, isOnGCD = cd ~= nil and cd.gcd == true }
end
local function ChargeInfo(charge)
	if not charge then
		return nil
	end
	return { currentCharges = Hidden(charge[1]), maxCharges = charge[2], cooldownStartTime = Hidden(charge[3] or 0),
		cooldownDuration = Hidden(charge[4] or 0), chargeModRate = Hidden(1), isActive = (charge[4] or 0) > 0 }
end
local function Duration(start, duration)
	return { mockDuration = true, start = start or 0, duration = duration or 0 }
end
C_ActionBar = C_ActionBar or {}
function C_ActionBar.HasAction(slot) return M.actions[slot] ~= nil end
function C_ActionBar.GetActionCooldown(slot) return CooldownInfo(M.cooldowns[slot]) end
function C_ActionBar.GetActionCharges(slot) return ChargeInfo(M.charges[slot]) end
function C_ActionBar.GetActionLossOfControlCooldownInfo(slot)
	local loc = M.lossOfControl[slot]
	return { startTime = Hidden(loc and loc[1] or 0), duration = Hidden(loc and loc[2] or 0), modRate = Hidden(1),
		isActive = loc ~= nil, shouldReplaceNormalCooldown = loc ~= nil and loc.replaces == true }
end
function C_ActionBar.GetActionCooldownDuration(slot, ignoreGCD)
	local cd = M.cooldowns[slot]
	if not cd or (ignoreGCD and cd.gcd) then
		return Duration()
	end
	return Duration(cd[1], cd[2])
end
function C_ActionBar.GetActionChargeDuration(slot)
	local charge = M.charges[slot]
	return Duration(charge and charge[3], charge and charge[4])
end
function C_ActionBar.GetActionLossOfControlCooldownDuration(slot)
	local loc = M.lossOfControl[slot]
	return Duration(loc and loc[1], loc and loc[2])
end
function C_ActionBar.GetActionDisplayCount(slot) return M.displayCounts[slot] or "" end
function C_ActionBar.GetActionUseCount(slot) return M.counts[slot] or 0 end
function C_ActionBar.IsUsableAction(slot) return not M.unusable[slot], M.noMana[slot] == true end
function C_ActionBar.IsActionInRange(slot)
	local out = M.outOfRange[slot]
	if out == nil then
		return nil
	end
	return not out
end
function C_ActionBar.EnableActionRangeCheck(slot, enable) M.rangeChecks[slot] = enable or nil end
function C_ActionBar.IsCurrentAction(slot) return M.currentActions[slot] == true end
function C_ActionBar.IsAutoRepeatAction(slot) return M.autoRepeatActions[slot] == true end
function C_ActionBar.IsAttackAction(slot) return M.attackActions[slot] == true end
function C_ActionBar.IsEquippedAction(slot) return M.equippedActions[slot] == true end
function C_ActionBar.GetSpell(slot)
	local action = M.actions[slot]
	return action and action[1] == "spell" and action[2] or nil
end
function C_Spell.GetSpellCooldown(spell) return CooldownInfo(M.spellCooldowns[spell]) end
function C_Spell.GetSpellCharges(spell) return ChargeInfo(M.spellCharges[spell]) end
function C_Spell.GetSpellLossOfControlCooldownInfo()
	return { startTime = 0, duration = 0, modRate = 1, isActive = false, shouldReplaceNormalCooldown = false }
end
function C_Spell.GetSpellCooldownDuration(spell, ignoreGCD)
	local cd = M.spellCooldowns[spell]
	if not cd or (ignoreGCD and cd.gcd) then
		return Duration()
	end
	return Duration(cd[1], cd[2])
end
function C_Spell.GetSpellChargeDuration(spell)
	local charge = M.spellCharges[spell]
	return Duration(charge and charge[3], charge and charge[4])
end
function C_Spell.GetSpellLossOfControlCooldownDuration() return Duration() end
function C_Spell.GetSpellDisplayCount(spell) return M.displayCounts["spell" .. spell] or "" end
function C_Spell.IsSpellUsable(spell) return not M.unusable["spell" .. spell], M.noMana["spell" .. spell] == true end
function C_Spell.IsSpellInRange(spell)
	local out = M.outOfRange["spell" .. spell]
	if out == nil then
		return nil
	end
	return not out
end
function C_Spell.IsCurrentSpell(spell) return M.currentActions["spell" .. spell] == true end
function C_Spell.IsAutoRepeatSpell(spell) return M.autoRepeatActions["spell" .. spell] == true end
function C_Spell.IsAutoAttackSpell(spell) return M.attackActions["spell" .. spell] == true end
C_SpellActivationOverlay = { IsSpellOverlayed = function(spell) return M.overlayed and M.overlayed[spell] == true end }
C_Container = C_Container or {}
-- Item cooldowns: MOCK.itemCooldowns[itemID] = { start, duration }.
M.itemCooldowns = {}
function C_Container.GetItemCooldown(itemID)
	local cooldown = M.itemCooldowns[itemID]
	if cooldown then
		return cooldown[1], cooldown[2], 1
	end
	return 0, 0, 1
end
function C_Item.GetItemCount(itemID) return M.counts["item" .. itemID] or 0 end
function C_Item.IsUsableItem() return true, false end
function C_Item.IsCurrentItem() return false end
function C_Item.IsEquippedItem() return false end
function C_Item.GetItemSpell() return nil end
RANGE_INDICATOR = "●"

-- A cooldown frame, with the calls the game's has (Cooldown in the widget documentation).
M.TEMPLATES.CooldownFrameTemplate = function(frame)
	function frame:SetCooldown(start, duration)
		if start == M.SECRET or duration == M.SECRET then
			error("Cooldown:SetCooldown: a hidden value from add-on code", 2)
		end
		self.cooldownStart, self.cooldownDuration = start, duration
	end
	function frame:SetCooldownFromDurationObject(object, clearIfZero)
		assert(type(object) == "table" and object.mockDuration, "SetCooldownFromDurationObject: not a duration object")
		if object.duration <= 0 and clearIfZero then
			return self:Clear()
		end
		self.cooldownStart, self.cooldownDuration = object.start, object.duration
	end
	function frame:Clear() self.cooldownStart, self.cooldownDuration = nil, nil end
	function frame:GetCooldownTimes() return (self.cooldownStart or 0) * 1000, (self.cooldownDuration or 0) * 1000 end
	function frame:SetDrawEdge(on) self.drawEdge = on end
	function frame:SetDrawSwipe(on) self.drawSwipe = on end
	function frame:SetDrawBling(on) self.drawBling = on end
	function frame:SetSwipeColor(r, g, b, a) self.swipeColor = { r, g, b, a } end
	function frame:SetSwipeTexture(texture) self.swipeTexture = texture end
	function frame:SetEdgeTexture(texture) self.edgeTexture = texture end
	function frame:SetHideCountdownNumbers(hide) self.hideNumbers = hide end
	function frame:SetReverse(reverse) self.reverse = reverse end
end

-- Animations: a frame's groups and their steps, with the calls the game has for each kind
-- (AnimationGroup, Animation, Translation, Alpha, Scale, Rotation, FlipBook in the widget
-- documentation). Nothing moves here; a test ends one with MOCK.FinishAnimation(group), which
-- calls its OnFinished as the game does when a group that doesn't repeat has run.
do
	local Group = {}
	Group.__index = Group
	local Step = {}
	local COMMON = { "SetTarget", "SetOrder", "SetDuration", "SetStartDelay", "SetEndDelay", "SetSmoothing", "SetChildKey" }
	local OF_KIND = {
		Translation = { "SetOffset" },
		Alpha = { "SetFromAlpha", "SetToAlpha" },
		Scale = { "SetScaleFrom", "SetScaleTo", "SetScale", "SetOrigin" },
		Rotation = { "SetDegrees", "SetRadians", "SetOrigin" },
		FlipBook = { "SetFlipBookRows", "SetFlipBookColumns", "SetFlipBookFrames", "SetFlipBookFrameWidth", "SetFlipBookFrameHeight" },
	}
	function Group:CreateAnimation(kind)
		assert(OF_KIND[kind], "no mock for animation " .. tostring(kind))
		local step = { kind = kind, group = self }
		for _, names in ipairs({ COMMON, OF_KIND[kind] }) do
			for _, name in ipairs(names) do
				step[name] = function(this, ...)
					assert(this == step, name .. " called without its animation")
					assert((...) ~= nil, name .. ": nil")
					this[name:sub(4, 4):lower() .. name:sub(5)] = select("#", ...) > 1 and { ... } or (...)
				end
			end
		end
		function step:GetDuration() return self.duration end
		table.insert(self.steps, step)
		return step
	end
	function Group:Play() self.playing = true self.plays = (self.plays or 0) + 1 end
	function Group:Stop() self.playing = false end
	function Group:IsPlaying() return self.playing == true end
	function Group:SetLooping(mode) self.looping = mode end
	function Group:SetToFinalAlpha(on) self.toFinalAlpha = on end
	function Group:SetScript(script, fn) self.scripts[script] = fn end
	function Group:GetScript(script) return self.scripts[script] end
	local frameIndex = getmetatable(CreateFrame("Frame")).__index
	function frameIndex:CreateAnimationGroup()
		local group = setmetatable({ owner = self, steps = {}, scripts = {} }, Group)
		self.animationGroups = self.animationGroups or {}
		table.insert(self.animationGroups, group)
		return group
	end
	function M.FinishAnimation(group)
		assert(group.playing, "the animation isn't playing")
		assert(group.looping ~= "REPEAT", "a repeating animation never finishes")
		group.playing = false
		if group.scripts.OnFinished then
			group.scripts.OnFinished(group)
		end
	end
	-- A frame drawn with its parent (Frame:SetUsingParentLevel) and a texture's own scale.
	function frameIndex:SetUsingParentLevel(on) self.usingParentLevel = on end
	local regionIndex = getmetatable(CreateFrame("Frame"):CreateTexture()).__index
	function regionIndex:SetScale(scale) self.scale = scale end
	-- A texture's anchors can be read back, as a frame's can: GetPoint(n) gives the nth as set.
	local SetPoint, ClearAllPoints = regionIndex.SetPoint, regionIndex.ClearAllPoints
	function regionIndex:SetPoint(point, ...)
		if not self.points[point] then
			self.pointOrder = self.pointOrder or {}
			table.insert(self.pointOrder, point)
		end
		return SetPoint(self, point, ...)
	end
	function regionIndex:ClearAllPoints()
		self.pointOrder = nil
		return ClearAllPoints(self)
	end
	function regionIndex:GetNumPoints() return self.pointOrder and #self.pointOrder or 0 end
	function regionIndex:GetPoint(index)
		local point = self.pointOrder and self.pointOrder[index or 1]
		local args = point and self.points[point]
		if not args then
			return nil
		end
		if type(args[1]) == "number" then
			return point, self.parent, point, args[1], args[2]
		end
		return point, args[1], args[2] or point, args[3] or 0, args[4] or 0
	end
end

-- The game's Gamepad mode (Options, Gamepad): on unless a test turns it off with
-- MOCK.GamepadMode(false), which the game announces as it does a change of the setting.
M.gamepadMode = true
Enum.InputDeviceInterfaceType = { Mkb = 0, Gamepad = 1 }
C_InputInterfaceStyle = { GetCurrentStyle = function() return M.gamepadMode and 1 or 0 end }
function M.GamepadMode(on)
	local before = M.gamepadMode and 1 or 0
	M.gamepadMode = on and true or false
	M.Fire("INPUT_DEVICE_INTERFACE_TRANSITION", on and 1 or 0, before)
end

-- Every atlas drawn, so verify.py can check each one is the game's (names built at run time too).
M.atlasesUsed = {}
do
	local Region = getmetatable(CreateFrame("Frame"):CreateTexture()).__index
	local SetAtlas = Region.SetAtlas
	function Region:SetAtlas(atlas, ...)
		M.atlasesUsed[#M.atlasesUsed + 1] = atlas
		return SetAtlas(self, atlas, ...)
	end
end

-- The game's names for its commands (GlobalStrings).
BINDING_NAME_JUMP = "Jump"
BINDING_NAME_STOPCASTING = "Stop Casting"
BINDING_NAME_STOPATTACK = "Stop Attack"
BINDING_NAME_INTERACTTARGET = "Interact With Target"
BINDING_NAME_TARGETNEARESTENEMY = "Target Nearest Enemy"
BINDING_NAME_OPENALLBAGS = "Open All Bags"
BINDING_NAME_TOGGLEWORLDMAP = "Toggle World Map"

-- The layout problems a test fails on. CUT (a long name ending in "...") is how a box too
-- narrow for a name is meant to look, so it's reported but doesn't fail.
local FAILING = { OUT = true, OVER = true, ZERO = true, OFFGRID = true, TIGHT = true, OFFSCREEN = true, RAWKEY = true, TITLE = true, BAND = true, ALIGN = true, TALL = true }
function LayoutFailures(problems)
	local failing = {}
	for _, problem in ipairs(problems) do
		if FAILING[problem.flag] then
			table.insert(failing, problem)
		end
	end
	return failing
end

-- Rings' sources: bag items (MOCK.bagLinks, as Hitlist's mock keeps them), pet actions
-- (MOCK.petActions[index] = { name, texture }) and the item class numbers.
function C_Container.GetContainerItemInfo(bag, slot)
	local link = (M.bagLinks[bag] or {})[slot]
	local itemID = link and tonumber(link:match("item:(%d+)"))
	if itemID then
		return { itemID = itemID, itemName = link:match("%[(.-)%]"), iconFileID = 134400, stackCount = 1 }
	end
end
M.petActions = {}
function GetPetActionInfo(index)
	local action = M.petActions[index]
	if action then
		return action[1], action[2], false
	end
end
NUM_PET_ACTION_SLOTS = 10
Enum.ItemClass = Enum.ItemClass or { Consumable = 0 }
Enum.ItemConsumableSubclass = Enum.ItemConsumableSubclass or { Potion = 1, Fooddrink = 5, Bandage = 7 }

-- The pad's sticks, for rings: MOCK.padState = { sticks = { { x, y, len }, { x, y, len } } }.
C_GamePad = C_GamePad or {}
-- (Enable Gamepad, the game's setting: MOCK.padEnabled = false turns it off.)
C_GamePad.IsEnabled = function() return M.padEnabled ~= false end
C_GamePad.GetDeviceMappedState = C_GamePad.GetDeviceMappedState or function() return M.padState end
-- (The pad's buttons as numbered in that state, from 0: buttons[index + 1].)
local BUTTON_INDEX = { PAD1 = 0, PAD2 = 1, PAD3 = 2, PAD4 = 3, PADLSHOULDER = 4, PADRSHOULDER = 5,
	PADLTRIGGER = 6, PADRTRIGGER = 7, PADLSTICK = 8, PADRSTICK = 9, PADBACK = 10, PADFORWARD = 11 }
C_GamePad.ButtonBindingToIndex = C_GamePad.ButtonBindingToIndex or function(key) return BUTTON_INDEX[key] end
function M.ButtonIndex(key) return BUTTON_INDEX[key] end

-- The game's Escape order (blizzard_gamemenuesc.lua, 1.60.1.71346): handlers by priority, then by
-- the order they were registered; ToggleGameMenu runs them until one says true, else the Game Menu
-- opens (MOCK.gameMenus counts it). MOCK.escTarget: the game's own World handler clears a target.
M.gameMenus = 0
GameMenuEscPriority = { Dialog = 1, Menu = 2, Casting = 4, FrameworkPre = 5, Framework = 6, FrameworkPost = 7,
	AddOn = 8, AddOnPost = 9, AddOnPost2 = 10, World = 11 }
local escHandlers, escOrder = {}, 0
function RegisterGameMenuEscHandler(priority, handler)
	local valid = false
	for _, value in pairs(GameMenuEscPriority) do valid = valid or value == priority end
	assert(valid, "RegisterGameMenuEscHandler received an invalid priority.")
	assert(type(handler) == "function", "RegisterGameMenuEscHandler handler must be a function.")
	escOrder = escOrder + 1
	table.insert(escHandlers, { handler = handler, priority = priority, order = escOrder })
	table.sort(escHandlers, function(a, b)
		if a.priority == b.priority then return a.order < b.order end
		return a.priority < b.priority
	end)
end
function securecallfunction(fn, ...) return fn(...) end
-- The game's controller cursor: MOCK.cursorAuto (it comes and goes by itself), MOCK.cursorOn.
function CanAutoSetGamePadCursorControl(on) return M.cursorAuto == true and (M.cursorOn == true) ~= on end
function SetGamePadCursorControl(on) M.cursorOn = on and true or false end
function IsGamePadCursorControlEnabled() return M.cursorOn == true end
function ToggleGameMenu()
	for _, entry in ipairs(escHandlers) do
		if securecallfunction(entry.handler) then
			return
		end
	end
	M.gameMenus = M.gameMenus + 1
end
RegisterGameMenuEscHandler(GameMenuEscPriority.FrameworkPre, function()
	if not CanAutoSetGamePadCursorControl(true) then return false end
	if M.units and M.units.target then
		M.units.target = nil
		M.Fire("PLAYER_TARGET_CHANGED")
	else
		SetGamePadCursorControl(true)
	end
	return true
end)
RegisterGameMenuEscHandler(GameMenuEscPriority.World, function()
	if CanAutoSetGamePadCursorControl(false) then
		SetGamePadCursorControl(false)
		return true
	end
	return false
end)
RegisterGameMenuEscHandler(GameMenuEscPriority.World, function()
	if M.units and M.units.target then
		M.units.target = nil
		M.Fire("PLAYER_TARGET_CHANGED")
		return true
	end
	return false
end)
-- Rumbles: MOCK.rumbles gets { type, strength } for each, and "stop" for each StopVibration.
M.rumbles = {}
C_GamePad.SetVibration = C_GamePad.SetVibration or function(kind, strength) table.insert(M.rumbles, { kind, strength }) end
C_GamePad.StopVibration = C_GamePad.StopVibration or function() table.insert(M.rumbles, "stop") end
function M.Stick(x, y)
	local len = math.sqrt(x * x + y * y)
	M.padState = { stickCount = 2, sticks = { { x = 0, y = 0, len = 0 }, { x = x, y = y, len = len } },
		buttons = M.padState and M.padState.buttons or {} }
end

-- Restricted code may show, hide and place protected frames in a fight (a ring opening).
for _, name in ipairs({ "Show", "Hide", "SetPoint", "ClearAllPoints", "SetAllPoints" }) do
	local guarded = Frame[name]
	Frame[name] = function(self, ...)
		if M.restricted and M.combat then
			M.combat = false
			local results = { pcall(guarded, self, ...) }
			M.combat = true
			if not results[1] then
				error(results[2], 2)
			end
			return unpack(results, 2)
		end
		return guarded(self, ...)
	end
end

-- Forever's own crossbar modifiers: MOCK.Triggers(lt, rt) holds LT and/or RT, as the game's
-- GamepadMode reports them and as GetGamePadState shows them (buttons 7 and 8 here).
-- The game's modifier follows a trigger through its key's own binding (GAMEPADLEFTMOD /
-- GAMEPADRIGHTMOD): while an addon has the key, it doesn't, and keeps what it last was (Controller
-- Forever, recorded 10-11: "Bottom" for two seconds after the triggers were let go), and the
-- game says nothing.
local triggerCallbacks = {}
local gameLT, gameRT = false, false
GamepadMode = {
	IsLeftModifierDown = function() return gameLT end,
	IsRightModifierDown = function() return gameRT end,
	RegisterCrossBarModifierStateChanged = function(callback, owner) triggerCallbacks[owner] = callback end,
}
-- The pad's triggers only, as when a window that took the pad's keys got the release: the game's
-- modifier (GamepadMode) stays as it was.
function M.PadTriggers(lt, rt)
	M.lt, M.rt = lt or false, rt or false
	M.padState.buttons[7], M.padState.buttons[8] = M.lt, M.rt
end
function M.Triggers(lt, rt)
	M.lt, M.rt = lt or false, rt or false
	M.padState = M.padState or { stickCount = 2, sticks = { { x = 0, y = 0, len = 0 }, { x = 0, y = 0, len = 0 } } }
	M.padState.buttons = { [5] = M.lb or false, [6] = M.rb or false, [7] = M.lt, [8] = M.rt, [9] = M.l3 or false, [10] = M.rr3 or false }
	local was = tostring(gameLT) .. tostring(gameRT)
	if not M.BindingOf("PADLTRIGGER") then
		gameLT = M.lt
	end
	if not M.BindingOf("PADRTRIGGER") then
		gameRT = M.rt
	end
	if tostring(gameLT) .. tostring(gameRT) ~= was then
		for _, callback in pairs(triggerCallbacks) do
			callback()
		end
	end
end

-- The game's Edit Mode, as FamiliarPad sees it: C_EditMode's saved layouts (none saved: the first
-- preset in use), its two presets (EditModePresetLayoutManager), and two of its pieces, the
-- Player Frame and Target Frame (system 3 = unit frames, index 1 and 2), each 232 x 100 and
-- 250 above the middle of the screen, 300 to the left and right. Saves land in
-- MOCK.editModeSaves; a layout added in MOCK.editModeAdded.
Enum.EditModeLayoutType = Enum.EditModeLayoutType or { Preset = 0, Account = 1, Character = 2, Override = 3 }
M.editModeSaves, M.editModeAdded = {}, {}
local function Preset(name)
	return { layoutName = name, layoutType = 0, systems = {
		{ system = 3, systemIndex = 1, anchorInfo = { point = "TOPLEFT", relativeTo = "UIParent", relativePoint = "TOPLEFT", offsetX = 20, offsetY = -20 } },
		{ system = 3, systemIndex = 2, anchorInfo = { point = "TOPLEFT", relativeTo = "UIParent", relativePoint = "TOPLEFT", offsetX = 300, offsetY = -20 } },
		-- (The Chat Frame: a width and a height, each kept as hundreds and the rest. 430 x 190.)
		{ system = 5, systemIndex = 1, anchorInfo = { point = "BOTTOMLEFT", relativeTo = "UIParent", relativePoint = "BOTTOMLEFT", offsetX = 30, offsetY = 30 },
			settings = { { setting = 0, value = 4 }, { setting = 1, value = 30 }, { setting = 2, value = 1 }, { setting = 3, value = 90 } } },
	} }
end
EditModePresetLayoutManager = { GetCopyOfPresetLayouts = function() return { Preset("Modern"), Preset("Classic") } end }
-- Its unit frames' Frame Size, as the game's display info has it (editmodesettingdisplayinfo.lua):
-- a slider 100 to 200 in steps of 5, kept as (percent - 100) / 5. No value saved: 100%.
Enum.EditModeSystem = Enum.EditModeSystem or { UnitFrame = 3 }
Enum.EditModeUnitFrameSetting = Enum.EditModeUnitFrameSetting or { FrameSize = 9 }
Enum.EditModeSettingDisplayType = Enum.EditModeSettingDisplayType or { Dropdown = 0, Checkbox = 1, Slider = 2 }
do
	local info = { setting = 9, type = 2, minValue = 100, maxValue = 200, stepSize = 5 }
	function info:ClampValue(value) return math.max(self.minValue, math.min(self.maxValue, value)) end
	function info:ConvertValue(value, forDisplay)
		if forDisplay then return self:ClampValue(value * self.stepSize + self.minValue) end
		return (value - self.minValue) / self.stepSize
	end
	function info:ConvertValueForDisplay(value) return self:ConvertValue(value, true) end
	EditModeSettingDisplayInfoManager = { displayInfoMap = { [3] = { [9] = info } } }
end
C_EditMode = C_EditMode or {}
C_EditMode.GetLayouts = function() return { activeLayout = 1, layouts = {} } end
C_EditMode.SaveLayouts = function(info) table.insert(M.editModeSaves, info) end
C_EditMode.OnLayoutAdded = function(index, activate) table.insert(M.editModeAdded, { index, activate }) end
for _, entry in ipairs({ { "PlayerFrame", 1, -300 }, { "TargetFrame", 2, 300 } }) do
	local frame = CreateFrame("Frame", entry[1], UIParent)
	frame:SetSize(232, 100)
	frame:SetPoint("CENTER", UIParent, "CENTER", entry[3], 250)
	frame.system, frame.systemIndex = 3, entry[2]
end

-- C_CVar: the same values as GetCVar, the game's defaults in MOCK.cvarDefaults, and
-- bitfield settings (one setting, several boxes) kept the game's way: a version letter, then
-- 6 boxes a letter (blizzard_sharedxmlbase/cvarutil.lua), each letter 64 + its boxes.
M.cvarDefaults = {}
C_CVar = C_CVar or {}
C_CVar.GetCVar = function(name) return M.cvarValues[name] end
C_CVar.GetCVarDefault = function(name) return M.cvarDefaults[name] end
local function Boxes(text)
	local boxes = {}
	for index = 2, #(text or "") do
		local byte = text:byte(index) - 64
		for bit = 0, 5 do
			if math.floor(byte / 2 ^ bit) % 2 == 1 then
				boxes[(index - 2) * 6 + bit + 1] = true
			end
		end
	end
	return boxes
end
function M.Bitfield(...)
	local wanted, bytes = { ... }, {}
	for _, box in ipairs(wanted) do
		local index = math.floor((box - 1) / 6) + 1
		bytes[index] = (bytes[index] or 0) + 2 ^ ((box - 1) % 6)
	end
	local text = "A"
	for index = 1, math.max(1, #bytes) do
		text = text .. string.char(64 + (bytes[index] or 0))
	end
	return text
end
C_CVar.GetCVarBitfield = function(name, index) return Boxes(M.cvarValues[name])[index] == true end
C_CVar.SetCVarBitfield = function(name, index, value)
	local boxes = Boxes(M.cvarValues[name])
	boxes[index] = value and true or nil
	local list = {}
	for box in pairs(boxes) do table.insert(list, box) end
	M.cvarValues[name] = M.Bitfield(unpack(list))
	return true
end

-- WoW Forever's nameplate settings with the game's own start values (made-up where the game
-- files don't say): a fresh install.
for name, value in pairs({ nameplateShowAll = "0", nameplateShowEnemies = "1", nameplateShowEnemyMinions = "0",
	nameplateShowEnemyMinus = "1", nameplateShowFriendlyPlayers = "1", nameplateShowFriendlyNpcs = "1",
	nameplateShowOffscreen = "0", nameplateSize = "2", nameplateAuraScale = "1", nameplateStyle = "1",
	nameplateShowFriendlyPlayerMinions = "0", nameplateShowOnlyNameForFriendlyPlayerUnits = "0",
	nameplateUseClassColorForFriendlyPlayerUnitNames = "0", nameplateDebuffPadding = "0",
	nameplateShowFriendlyClassColor = "1", nameplateShowClassColor = "1",
	UnitNameOwn = "0", UnitNameNPC = "0", UnitNameFriendlySpecialNPCName = "1", UnitNameHostleNPC = "1",
	UnitNameInteractiveNPC = "1", ShowQuestUnitCircles = "1", UnitNameNonCombatCreatureName = "0",
	UnitNameFriendlyPlayerName = "1", UnitNameFriendlyMinionName = "0", UnitNameEnemyPlayerName = "1",
	UnitNameEnemyMinionName = "0" }) do
	M.cvarValues[name], M.cvarDefaults[name] = value, value
end
for name, boxes in pairs({ nameplateStackingTypes = {}, nameplateInfoDisplay = {}, nameplateThreatDisplay = { 1 },
	nameplateCastBarDisplay = { 1 }, nameplateEnemyNpcAuraDisplay = { 1, 2 },
	nameplateEnemyPlayerAuraDisplay = { 1, 2 }, nameplateFriendlyPlayerAuraDisplay = { 1, 2 }, nameplateSimplifiedTypes = {} }) do
	M.cvarValues[name] = M.Bitfield(unpack(boxes))
	M.cvarDefaults[name] = M.cvarValues[name]
end

-- The game's Target Nearest distance in yards (targetNearestDistance; the modern client's 41).
M.cvarValues.targetNearestDistance, M.cvarDefaults.targetNearestDistance = "41", "41"

-- Nameplates: MOCK.plates[unit] is the plate frame the game made for it; MOCK.unitTips[unit]
-- the tooltip lines C_TooltipInfo.GetUnit gives; MOCK.questObjectives[questID] the quest
-- log's objectives.
M.plates, M.unitTips, M.questObjectives = {}, {}, {}
C_NamePlate = C_NamePlate or {}
C_NamePlate.GetNamePlateForUnit = function(unit) return M.plates[unit] end
C_TooltipInfo.GetUnit = function(unit) return M.unitTips[unit] and { lines = M.unitTips[unit] } end
C_QuestLog.GetQuestObjectives = function(questID) return M.questObjectives[questID] end

---------------------------------------------------------------------------
-- Bags and vendors, as FamiliarPad's bag window reads them.
-- MOCK.bagLinks[bag][slot] = link (false for an empty slot); MOCK.bagSizes[bag] its slots;
-- MOCK.stacks["bag:slot"] a stack's count; MOCK.newSlots["bag:slot"] the game's new mark;
-- MOCK.questItems[itemID]; MOCK.money; a vendor's prices MOCK.vendorPrices[index].
-- Selling (UseContainerItem at a vendor) empties the slot and adds it to MOCK.buyback.
M.bagSizes, M.stacks, M.newSlots, M.questItems, M.money = {}, {}, {}, {}, 0
M.used, M.sold, M.buyback, M.bought, M.deleted, M.dressed, M.compared = {}, {}, {}, {}, {}, {}, 0
M.vendorPrices, M.repairCost, M.repaired, M.canRepair = {}, 0, 0, true
local function SlotLink(bag, slot)
	local link = (M.bagLinks[bag] or {})[slot]
	return link or nil
end
function C_Container.GetContainerNumSlots(bag) return M.bagSizes[bag] or #(M.bagLinks[bag] or {}) end
function C_Container.GetContainerItemLink(bag, slot) return SlotLink(bag, slot) end
function C_Container.GetContainerNumFreeSlots(bag)
	local free = 0
	for slot = 1, C_Container.GetContainerNumSlots(bag) do
		if not SlotLink(bag, slot) then free = free + 1 end
	end
	return free, 0
end
function C_Container.GetContainerItemInfo(bag, slot)
	local link = SlotLink(bag, slot)
	local itemID = link and tonumber(link:match("item:(%d+)"))
	if itemID then
		return { itemID = itemID, itemName = link:match("%[(.-)%]"), iconFileID = 134400, hyperlink = link,
			stackCount = M.stacks[bag .. ":" .. slot] or 1, quality = M.qualities[itemID] or 1, hasNoValue = false,
			isLocked = false }
	end
end
function C_Container.GetContainerItemQuestInfo(bag, slot)
	local link = SlotLink(bag, slot)
	local itemID = link and tonumber(link:match("item:(%d+)"))
	return { isQuestItem = itemID and M.questItems[itemID] or false, isActive = false }
end
C_NewItems = { IsNewItem = function(bag, slot) return M.newSlots[bag .. ":" .. slot] == true end }
-- (containerframe.lua l.612: BAG_NEW_ITEMS_UPDATED runs the bag's own Update. Whether the game sends it
-- for a slot that isn't new is unproven: MOCK.newItemsQuiet = true is a game that doesn't.)
C_Container.SetItemSearch = C_Container.SetItemSearch or function() M.Fire("INVENTORY_SEARCH_UPDATE") end
function C_NewItems.RemoveNewItem(bag, slot)
	M.newSlots[bag .. ":" .. slot] = nil
	if not M.newItemsQuiet then
		if M.gameBagsOpen then ContainerFrameCombinedBags:Update() end
		M.Fire("BAG_NEW_ITEMS_UPDATED")
	end
end
function C_Container.UseContainerItem(bag, slot)
	Insecure("UseContainerItem")
	local link = SlotLink(bag, slot)
	table.insert(M.used, bag .. ":" .. slot)
	if link and M.atVendor then
		table.insert(M.sold, link:match("%[(.-)%]"))
		table.insert(M.buyback, { link = link, count = M.stacks[bag .. ":" .. slot] or 1 })
		M.bagLinks[bag][slot] = false
	end
end
function C_Container.SortBags() M.sorted = true end
function C_Container.PickupContainerItem(bag, slot) M.cursor = { "bag", bag, slot } end
function CursorHasItem() return M.cursor ~= nil and (M.cursor[1] == "bag" or M.cursor[1] == "item") end
function DeleteCursorItem()
	if M.cursor and M.cursor[1] == "bag" then
		local bag, slot = M.cursor[2], M.cursor[3]
		table.insert(M.deleted, (M.bagLinks[bag][slot] or ""):match("%[(.-)%]"))
		M.bagLinks[bag][slot] = false
	end
	M.cursor = nil
end
function C_Item.IsEquippableItem(item)
	local itemID = type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)"))
	local class = itemID and select(6, C_Item.GetItemInfoInstant(itemID))
	return class == 2 or class == 4
end
function GetMoney() return M.money end
function DressUpItemLink(link) table.insert(M.dressed, link) end
function CanMerchantRepair() return M.atVendor and M.canRepair end
function GetRepairAllCost() return M.repairCost, M.repairCost > 0 end
function RepairAllItems() M.repaired = M.repaired + 1 M.repairCost = 0 end
C_MerchantFrame = C_MerchantFrame or {}
function C_MerchantFrame.GetItemInfo(index)
	local link = M.vendorLinks[index]
	if link then
		return { name = link:match("%[(.-)%]"), texture = 134400, price = M.vendorPrices[index] or 0, stackCount = 1,
			isUsable = true }
	end
end
function BuyMerchantItem(index, count) table.insert(M.bought, { index, count }) end
function GetNumBuybackItems() return #M.buyback end
function GetBuybackItemInfo(index)
	local entry = M.buyback[index]
	if entry then
		return entry.link:match("%[(.-)%]"), 134400, 10, entry.count
	end
end
function GetBuybackItemLink(index) return M.buyback[index] and M.buyback[index].link end
function BuybackItem(index) table.remove(M.buyback, index) end
function CloseMerchant()
	M.atVendor = false
	M.Fire("MERCHANT_CLOSED")
	M.Flush()
end
do
	local open = M.OpenVendor
	function M.OpenVendor(...)
		M.atVendor = true
		open(...)
	end
end
-- The game's own bag (containerframe.lua at 1.60.1.71346: ContainerFrameCombinedBags, the one bag
-- the pad uses), as UI/GameBags.lua dresses it: its art parts, one item button a slot (the game's
-- EnumerateValidItems), its footer shown while it has the controller (FocusGamepad), and the
-- game's placing on every open (UpdateContainerFrameAnchors: its scale, pinned bottom right).
M.containerScale = 1
function GetContainerScale() return M.containerScale end
do
	local bag = CreateFrame("Frame", "ContainerFrameCombinedBags", UIParent)
	bag:SetSize(467, 480)
	bag:Hide()
	bag.NineSlice = CreateFrame("Frame", nil, bag)
	bag.Bg = bag:CreateTexture(nil, "BACKGROUND")
	bag.TitleContainer = CreateFrame("Frame", nil, bag)
	bag.CountContainer = CreateFrame("Frame", nil, bag)
	bag.PortraitContainer = CreateFrame("Frame", nil, bag)
	-- (As the game's: a plain table, PromptedBindingFooterMixin, its shown state the field isShown;
	-- no frame methods. A Frame here hid the author's 11 Dec 9:28 PM crash.)
	bag.gamepadFooter = { isShown = false, parentFrame = bag }
	function bag.gamepadFooter:ShowAndActivateBindings() self.isShown = true end
	function bag.gamepadFooter:HideAndDeactivateBindings() self.isShown = false end
	function bag.gamepadFooter:Refresh() end
	bag.Items = {}
	M.bagPoked = {} -- (what FamiliarPad would have called on the bag of its own: must stay empty)
	function bag:UpdateItems()
		local n = 0
		for container = 0, 4 do
			for slot = 1, C_Container.GetContainerNumSlots(container) do
				n = n + 1
				local button = self.Items[n]
				if not button then
					button = CreateFrame("Button", nil, self)
					button:SetSize(37, 37)
					button.NormalTexture = button:CreateTexture(nil, "BORDER")
					button.IconBorder = button:CreateTexture(nil, "OVERLAY")
					function button:GetBagID() return self.bagID end
					self.Items[n] = button
				end
				button.bagID = container
				button:SetID(slot)
				button:Show()
			end
		end
		for extra = n + 1, #self.Items do
			self.Items[extra]:Hide()
		end
	end
	-- (The game's layout, containerframe.lua l.1080: the shown cells and the bag pictures, one anchor
	-- each on the money line, ten a row from the bottom right, the highest bag first.)
	bag.MoneyFrame = CreateFrame("Frame", nil, bag)
	bag.MoneyFrame:SetSize(200, 20)
	bag.MoneyFrame:SetPoint("BOTTOMRIGHT", -8, 9)
	GamepadBagBar = { buttons = {} }
	for container = 0, 4 do
		local picture = CreateFrame("Button", nil, bag)
		picture:SetSize(37, 37)
		picture.isBag = true
		GamepadBagBar.buttons[container] = picture
	end
	-- (The reagent bag's picture: on the bag bar, never in the bag's grid, as with no such bag.)
	GamepadBagBar.buttons[5] = CreateFrame("Button", nil, UIParent)
	GamepadBagBar.buttons[5]:SetSize(37, 37)
	GamepadBagBar.buttons[5]:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -200, 4)
	function GamepadBagBar:GetBagButton(id) return self.buttons[id] end
	function bag:UpdateItemLayout()
		local list = {}
		for container = 4, 0, -1 do
			local cells = {}
			for _, button in ipairs(self.Items) do
				if button:IsShown() and button.bagID == container then table.insert(cells, button) end
			end
			table.sort(cells, function(a, b) return a:GetID() > b:GetID() end)
			for _, button in ipairs(cells) do table.insert(list, button) end
			table.insert(list, GamepadBagBar.buttons[container])
		end
		for index, button in ipairs(list) do
			local column, row = (index - 1) % 10, math.floor((index - 1) / 10)
			button:ClearAllPoints()
			button:SetPoint("BOTTOMRIGHT", self.MoneyFrame, "TOPRIGHT", -column * 42, 4 + row * 42)
		end
		M.bagLayouts = (M.bagLayouts or 0) + 1
	end
	function bag:UpdateFilterIcon() end
	function bag:Update() self:UpdateFilterIcon() self:UpdateItems() end
	function bag:EnumerateValidItems()
		local list = {}
		for _, button in ipairs(self.Items) do
			if button:IsShown() then table.insert(list, button) end
		end
		return ipairs(list)
	end
	function bag:FocusGamepad() self.gamepadFooter:ShowAndActivateBindings() end
	function bag:UnfocusGamepad() self.gamepadFooter:HideAndDeactivateBindings() end
	-- The pointer lands on a cell: the game runs its OnEnter (smartnavigation.lua SelectButton).
	function M.PointAt(button)
		local enter = button:GetScript("OnEnter")
		if enter then enter(button) end
	end
	function M.PointOff(button)
		local leave = button:GetScript("OnLeave")
		if leave then leave(button) end
	end
end
function UpdateContainerFrameAnchors()
	local bag = ContainerFrameCombinedBags
	local scale = GetContainerScale()
	bag:SetScale(scale)
	bag:ClearAllPoints()
	bag:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -16 / scale, 100 / scale)
end
local function ShowGameBag(show)
	M.gameBagsOpen = show
	local bag = ContainerFrameCombinedBags
	if show and not bag:IsShown() then
		bag:Show()
		UpdateContainerFrameAnchors()
		bag:UpdateItems()
		bag:UpdateItemLayout()
		bag:Update()
		bag:FocusGamepad()
	elseif not show and bag:IsShown() then
		bag:UnfocusGamepad()
		bag:Hide()
	end
end
M.ShowGameBag = ShowGameBag
-- The game's bag keys.
function ToggleAllBags() ShowGameBag(not M.gameBagsOpen) end
-- (containerframe.lua: ToggleBackpack_Individual calls ToggleBag; the backpack button's click
-- calls ToggleBag(0); the vendor's window calls OpenAllBags(self).)
function ToggleBag(id) ShowGameBag(not M.gameBagsOpen) end
function ToggleBackpack() ToggleBag(0) end
function OpenAllBags(frame) ShowGameBag(true) end
function CloseAllBags() ShowGameBag(false) end
MerchantFrame = CreateFrame("Frame")
-- The vendor window's close button (ButtonFrameTemplate's, $parentCloseButton): its click hides
-- the window, whose OnHide closes the vendor and the bags it opened (merchantframe.lua).
do
	local close = CreateFrame("Button", "MerchantFrameCloseButton", MerchantFrame)
	close:SetScript("OnClick", function()
		M.vendorClosedBy = "the game's close button"
		M.gameBagsOpen = false
		CloseMerchant()
	end)
end
-- The game's controller pointer skips a frame marked ignored (blizzard_gamepadsmartnavigation).
function SmartNavigation_MarkFrameIgnored(frame) frame.navIgnored = true end
function SmartNavigation_ClearIgnoreStatus(frame) frame.navIgnored = nil end
-- The tooltip beside a bag row.
do
	local Tooltip = getmetatable(GameTooltip).__index
	function Tooltip:SetBagItem(bag, slot)
		self.bagSlot = bag .. ":" .. slot
		local link = SlotLink(bag, slot)
		self.itemID = link and tonumber(link:match("item:(%d+)"))
	end
	function Tooltip:SetMerchantItem(index) self.merchantIndex = index end
	function Tooltip:SetBuybackItem(index) self.buybackIndex = index end
	function Tooltip:ClearAllPoints() self.points = {} end
	function Tooltip:SetPoint(...) self.points = self.points or {} table.insert(self.points, { ... }) end
	-- (Sizes: MOCK.tooltipWidth each, 300 if not set.)
	function Tooltip:GetWidth() return M.tooltipWidth or 300 end
	function Tooltip:GetEffectiveScale() return M.uiScale or 1 end
end
-- Currently Equipped: the game draws it on GameTooltip's two shopping tooltips (one for most
-- gear; MOCK.equippedTwo: two, a ring or a trinket) and places them itself
-- (TooltipComparisonManager:AnchorShoppingTooltips): beside the anchor it is given, which for a
-- tooltip hanging beside a window is on the tooltip itself. FamiliarPad places them again after.
GameTooltip.shoppingTooltips = { M.NewTooltip("ShoppingTooltip1"), M.NewTooltip("ShoppingTooltip2") }
TooltipComparisonManager = {}
function TooltipComparisonManager:AnchorShoppingTooltips(primaryShown, secondaryShown)
	local first, second = GameTooltip.shoppingTooltips[1], GameTooltip.shoppingTooltips[2]
	first.shown, second.shown = primaryShown, secondaryShown
	first:ClearAllPoints()
	first:SetPoint("LEFT", self.anchorFrame, "RIGHT")
	second:ClearAllPoints()
	second:SetPoint("TOPLEFT", first, "TOPRIGHT")
end
-- (containerframe.lua l.1624: the bag cell's tooltip on the cell's top corner, each frame it is pointed at.)
function ContainerFrameItemButton_CalculateItemTooltipAnchors(cell, tip)
	tip:SetPoint("BOTTOMRIGHT", cell, "TOPLEFT")
end
function GameTooltip_ShowCompareItem(tooltip, anchorFrame)
	M.compared = M.compared + 1
	TooltipComparisonManager.anchorFrame = anchorFrame or tooltip
	TooltipComparisonManager:AnchorShoppingTooltips(true, M.equippedTwo == true)
end

---------------------------------------------------------------------------
-- Chat: messages sent land in MOCK.said ({ text, chatType, target }); MOCK.group is
-- "party", "raid" or nil; MOCK.guild; MOCK.invited. A message arriving: MOCK.Chat(event, text, sender).
M.said, M.invited = {}, {}
function SendChatMessage(text, chatType, language, target) table.insert(M.said, { text, chatType, target }) end
function IsInGroup() return M.group ~= nil end
-- (Healer D-pad: MOCK.inParty[unit] for UnitPlayerOrPetInParty; MOCK.offline, MOCK.far.)
M.inParty, M.offline, M.far = {}, {}, {}
function UnitPlayerOrPetInParty(unit) return M.inParty[unit] == true end
function UnitIsConnected(unit) return M.units[unit] ~= nil and not M.offline[unit] end
function UnitInRange(unit) return M.units[unit] ~= nil and not M.far[unit], true end
function UnitCanAssist(_, unit) return M.units[unit] ~= nil and not M.hostile[unit] end
-- (The form bar: MOCK.forms = { spellID, ... }.)
M.forms = {}
function GetNumShapeshiftForms() return #M.forms end
function GetShapeshiftFormInfo(index) return 136116, false, true, M.forms[index] end
function IsInRaid() return M.group == "raid" end
function IsInGuild() return M.guild == true end
function Ambiguate(name) return (name:match("^[^-]+")) end
C_PartyInfo = C_PartyInfo or {}
function C_PartyInfo.InviteUnit(name) table.insert(M.invited, name) end
ChatTypeInfo = { SAY = { r = 1, g = 1, b = 1 }, PARTY = { r = 0.67, g = 0.67, b = 1 }, GUILD = { r = 0.25, g = 1, b = 0.25 },
	RAID = { r = 1, g = 0.5, b = 0 }, WHISPER = { r = 1, g = 0.5, b = 1 } }
function M.Chat(event, text, sender)
	M.Fire(event, text, sender)
	M.Flush()
end

-- The game's button pictures sit on a 76 x 75 sheet with room round the button for its shadow
-- (InputIconTextureMixin:ApplyTextureLayout draws those bigger than their box). The stand-in
-- says so for every one, the widest case, so a layout is checked with the room they take.
setmetatable(MOCK.atlasInfo, { __index = function(_, atlas)
	if type(atlas) == "string" and (atlas:find("^gamepad%-xbox1%-") or atlas:find("^gamepad%-ps%-")
		or atlas:find("^gamepad%-switch%-128x%-")) then
		return { width = 76, height = 75 }
	end
end })
