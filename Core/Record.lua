-- The recorder (the author, 8 Dec: "We NEED debugging to work to figure out everything that's happening
-- and record everything so I can give it to you"). With Debug on it writes down, by itself:
--
--   state   a full picture: FamiliarPad's settings that decide a press, the game's settings that
--           touch the pad, and for every pad button who has it now (the game's binding or
--           FamiliarPad's button) and what FamiliarPad holds for it on each layer. Written when Debug
--           is turned on, at login, after every re-bind and by /fpad debug state.
--   input   every pad button going down and coming up, read from the pad itself (so a press
--           that reached nothing is still seen), with who had the key at that moment; each
--           stick leaving and coming back to the middle.
--   game    what the game did around it: target and soft target changes (their kind only,
--           never a name), fights, the red error text, casts sent, failed and done, bindings
--           changed, a setting changed, the game's own Interact picture changing.
--   error   an error in any of FamiliarPad's event handlers, with where.
--
-- Off, nothing here runs: no events are listened to and nothing is read each frame.
-- Nothing personal is kept: units are written as their kind ("enemy npc"), never by name.

local _, ns = ...

local part = ns.Part("Recorder", { always = "a diagnostic: the recorder logs presses in both modes" })
-- (Whether FamiliarPad is on, for the lines it writes: the owner's one named read.)
local function PadOn()
	return ns.PadModeOn()
end

local frame = CreateFrame("Frame")
ns.recorder = frame
local running = false

-- A yes/no the game may refuse or hide: "y", "n" or "?".
local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return "?"
	end
	local ok, value = pcall(fn, ...)
	if not ok or ns.Secret(value) then
		return "?"
	end
	return value and "y" or "n"
end

-- What a unit is, without its name: "none", or words such as "enemy npc dead".
local function Kind(unit)
	if Ask(UnitExists, unit) ~= "y" then
		return Ask(UnitIsGameObject, unit) == "y" and "object" or "none"
	end
	local words = {}
	if Ask(UnitCanAttack, "player", unit) == "y" then
		table.insert(words, "enemy")
	elseif Ask(UnitIsFriend, "player", unit) == "y" then
		table.insert(words, "friend")
	else
		table.insert(words, "neutral")
	end
	table.insert(words, Ask(UnitIsPlayer, unit) == "y" and "player" or "npc")
	if Ask(UnitIsDead, unit) == "y" then
		table.insert(words, "dead")
	end
	return table.concat(words, " ")
end
ns.UnitKind = Kind

local GameBar = ns.Game.Bar

-- The game's own Interact button (its bar's top right set, button 1) and the picture on it.
local function GameInteract()
	local bar = GameBar()
	local bars = bar and bar.GetActionBars and bar:GetActionBars()
	local button = bars and bars.topBar and bars.topBar.Right and bars.topBar.Right.ActionButton1
	local icon = button and button.SpecialActionIcon
	local texture = icon and icon.GetTexture and icon:GetTexture()
	return button, texture
end

-- Everything the game's Interact looks at to choose what a press does (its list in
-- mainactionbarframe.lua, interactActions), and what FamiliarPad's own button would do.
function ns.InteractState()
	local button, texture = GameInteract()
	local parts = {
		"target=" .. Kind("target"),
		"interactable=" .. Ask(UnitIsInteractable, "target"),
		"target loot=" .. Ask(UnitHasLootInteraction, "target"),
		"soft interact=" .. Kind("softinteract"),
		"in range=" .. Ask(UnitIsInInteractRange, "softinteract"),
		"loot=" .. Ask(UnitHasLootInteraction, "softinteract"),
		"soft enemy=" .. Kind("softenemy"),
		"soft friend=" .. Kind("softfriend"),
		"mouseover=" .. Kind("mouseover"),
		"game picture=" .. tostring(texture),
		"game button=" .. (button and (button.IsShown and button:IsShown() and "shown" or "hidden") or "missing"),
	}
	local key = ns.SPOT.left and ns.SPOT.left.key
	if key and GetBindingAction then
		table.insert(parts, key .. "->" .. tostring(GetBindingAction(key, true)))
	end
	if ns.InteractActive then
		-- (FamiliarPad's Interact: whether Attack is the player's, and what the next press does:
		-- s the pick, g the game's own, c the game's and then the pick.)
		table.insert(parts, "FamiliarPad's Attack=" .. (ns.InteractActive() and ("set, next press " .. ns.InteractNext()) or "the game's")
			.. " · game line=" .. ns.GameInteractLine())
	end
	-- (The other plates: Rez, Player Options, New Rank.)
	if ns.UI.PromptPlate and ns.UI.PromptPlate.State then
		table.insert(parts, "plates: " .. ns.UI.PromptPlate.State())
	end
	-- (Interact Prompt On: why its plate shows or not.)
	if ns.PromptOn and ns.PromptOn() and ns.UI.InteractPrompt and ns.UI.InteractPrompt.Why then
		table.insert(parts, "prompt plate: " .. ns.UI.InteractPrompt.Why())
	end
	return table.concat(parts, " · ")
end

-- Settings of the game that decide what the pad does. Read only.
local CVARS = {
	"GamePadEnable", "GamePadStickAxisButtons", "GamePadEmulateShift", "GamePadEmulateCtrl", "GamePadEmulateAlt",
	"GamePadCameraYawSpeed", "GamePadCameraPitchSpeed", "GamePadCursorAutoEnable", "GamePadCursorAutoDisableSticks",
	"GamePadUseGamePadBindings", "GamePadAnalogMovement", "GamePadFaceMovementMaxAngle", "GamePadTurnWithCamera",
	"GamePadOverlapMouseMs", "GamePadSingleActiveID",
	"SoftTargetInteract", "SoftTargetInteractArc", "SoftTargetInteractRange", "SoftTargetEnemy", "SoftTargetEnemyArc",
	"SoftTargetEnemyRange", "SoftTargetFriend", "SoftTargetForce", "SoftTargetMatchLocked", "SoftTargetNameplateInteract",
	"SoftTargetIconInteract", "SoftTargetIconGameObject", "SoftTargetWithLocked", "SoftTargetLowPriorityIcons",
	"ActionButtonUseKeyDown", "autoLootDefault", "autoInteract", "interactOnLeftClick", "enableMouseoverCast",
}
local WATCHED = {}
for _, name in ipairs(CVARS) do
	WATCHED[name:lower()] = true
end

local function Text(action)
	return action and ns.ActionText and ns.ActionText(action) or nil
end

-- The full picture.
function ns.LogState(why)
	if not ns.DebugOn() then
		return
	end
	local function Line(text, ...)
		ns.Log("state", text, ...)
	end
	Line("---- %s ----", why or "state")
	Line("FamiliarPad %s · group %s · fight %s · castOn %s · ring stick %s", PadOn() and "on" or "OFF",
		tostring(ns.TalentGroup and ns.TalentGroup()), InCombatLockdown() and "y" or "n",
		tostring(ns.db.rings and ns.db.rings.castOn), tostring(ns.db.rings and ns.db.rings.stick))
	local values = {}
	for _, name in ipairs(CVARS) do
		local ok, value = pcall(GetCVar, name)
		if ok and value ~= nil then
			table.insert(values, name .. "=" .. tostring(value))
		end
	end
	for at = 1, #values, 6 do
		Line("game: %s", table.concat(values, " ", at, math.min(#values, at + 5)))
	end
	local bar = GameBar()
	Line("game bar: %s alpha %s · controller %s", bar and (bar:IsShown() and "shown" or "hidden") or "missing",
		bar and tostring(bar:GetAlpha()) or "?", ns.DeviceName and ns.DeviceName() or "?")
	Line("interact: %s", ns.InteractState())
	local waiting = ns.SafeWaiting and ns.SafeWaiting() or {}
	Line("waiting for the fight's end: %s", #waiting > 0 and table.concat(waiting, ", ") or "nothing")
	local extra = { "PADLTRIGGER", "PADRTRIGGER", "PADRSTICKUP", "PADRSTICKDOWN", "PADRSTICKLEFT", "PADRSTICKRIGHT",
		"PADLSTICKUP", "PADLSTICKDOWN", "PADLSTICKLEFT", "PADLSTICKRIGHT" }
	local keys = {}
	for _, entry in ipairs(ns.SPOTS) do
		table.insert(keys, { entry.key, entry.spot })
	end
	for _, key in ipairs(extra) do
		table.insert(keys, { key })
	end
	for _, entry in ipairs(keys) do
		local key, spot = entry[1], entry[2]
		local now = GetBindingAction and GetBindingAction(key, true) or ""
		local base = GetBindingAction and GetBindingAction(key, false) or ""
		local held = {}
		if spot then
			for _, layer in ipairs(ns.BIND_LAYERS) do
				local bind = ns.GetBind(layer, spot)
				if bind and (bind.combat or bind.idle or bind.hold) then
					table.insert(held, ("[%s] %s%s%s"):format(layer == "" and "Button" or layer,
						Text(bind.combat) or "-", bind.idle and (" / out of combat " .. Text(bind.idle)) or "",
						bind.hold and (" / hold " .. Text(bind.hold)) or ""))
				end
			end
		end
		Line("key %-14s %-6s now: %s%s%s", key, spot or "", now ~= "" and now or "(nothing)",
			now ~= base and (" · game's own: " .. (base ~= "" and base or "(nothing)")) or "",
			#held > 0 and (" · FamiliarPad: " .. table.concat(held, "; ")) or "")
	end
end

-- Input: the pad itself, read each frame while Debug records "input" ------------------------------

local keyOfIndex
local function KeyOf(index)
	if not keyOfIndex then
		keyOfIndex = {}
		local names = { "PADLTRIGGER", "PADRTRIGGER", "PADSYSTEM", "PADSOCIAL" }
		for _, entry in ipairs(ns.SPOTS) do
			table.insert(names, entry.key)
		end
		for _, key in ipairs(names) do
			local ok, at = pcall(C_GamePad.ButtonBindingToIndex, key)
			if ok and at then
				keyOfIndex[at + 1] = key
			end
		end
	end
	return keyOfIndex[index] or ("button" .. index)
end

-- While a game window has the pad (the bag, the spellbook), every few seconds: which add-ons cost the
-- most a frame, from the game's profiler (ns.SpeedTop). The author, 16 Dec: moving through the bag felt
-- late and the log had no time in it; now a test in the bag says whose time it was.
local SPEED_EVERY = 5
local speedAt
local function SpeedWhileWindow()
	if not ns.Game.WindowUp() then
		speedAt = nil
		return
	end
	local now = GetTime()
	if not speedAt then
		speedAt = now -- (the first lines a moment after it opens: the profiler's recent average has caught up)
		return
	end
	if now - speedAt < SPEED_EVERY then
		return
	end
	speedAt = now
	local top = ns.SpeedTop(4)
	if top then
		ns.Log("speed", "while %s has the pad: %s", ns.Game.NameOf(ns.Game.Focused()) or "a game window", top)
	end
end

local down, out = {}, {}
local STICK_OUT, STICK_BACK = 0.5, 0.3
local function Poll(_, elapsed)
	ns.MeterFrame(elapsed)
	if ns.Logging("speed") then
		SpeedWhileWindow()
	end
	if not ns.Logging("input") then
		return
	end
	local pad = C_GamePad
	local state = pad and pad.GetDeviceMappedState and pad.GetDeviceMappedState()
	if type(state) ~= "table" then
		return
	end
	for index, pressed in ipairs(state.buttons or {}) do
		pressed = pressed and true or false
		if down[index] ~= nil and down[index] ~= pressed then
			local key = KeyOf(index)
			local bound = GetBindingAction and GetBindingAction(key, true) or ""
			local held = {}
			for other, isDown in pairs(down) do
				if isDown and other ~= index then
					table.insert(held, KeyOf(other))
				end
			end
			table.sort(held)
			-- (The modifiers the game counts as held: Forever makes LT its Shift and LB its Ctrl
			-- (GamePadEmulateShift / Ctrl). Whether LT + LB reaches a binding as SHIFT-PADLSHOULDER
			-- decides if L1 + L2 can be FamiliarPad's without taking L1 alone from the game.)
			local mods = (IsShiftKeyDown and IsShiftKeyDown() and "SHIFT-" or "") .. (IsControlKeyDown and IsControlKeyDown() and "CTRL-" or "")
				.. (IsAltKeyDown and IsAltKeyDown() and "ALT-" or "")
			ns.Log("input", "%s %s -> %s%s%s%s", key, pressed and "DOWN" or "up", bound ~= "" and bound or "(nothing)",
				#held > 0 and (" · held: " .. table.concat(held, " ")) or "", " · mods: " .. (mods ~= "" and mods or "none"),
				InCombatLockdown() and " · fight" or "")
			if pressed and ns.SPOT.left and key == ns.SPOT.left.key then
				ns.Log("input", "interact at that press: %s", ns.InteractState())
			end
			-- (A game window has the pad: where the game's pointer is once the press is done, and whether
			-- the bag is open. The author, 12 Dec 6:29 PM: "the bag broke" at a vendor, and the log could
			-- not say whether the pointer was gone or the bag had closed.)
			if not pressed and ns.Game.WindowUp() then
				local on = ns.Game.Pointed()
				local slot = on and type(on.GetBagID) == "function" and type(on.GetID) == "function"
					and (" (bag %s slot %s)"):format(tostring(on:GetBagID()), tostring(on:GetID())) or ""
				local bag = ns.Game.Bags()
				local portrait = bag and bag.PortraitButton
				local okPanel, panel, columns, buttons, inGrid = pcall(ns.Game.PointerPanel)
				local walks = "no window"
				if okPanel and panel then
					walks = ("%s, %s"):format(ns.Game.NameOf(panel) or "a nameless window",
						columns and ("grid %d columns %d buttons, this button %s"):format(columns, buttons, inGrid and "in it" or "NOT in it") or "no grid")
				end
				ns.Log("input", "pointer after that press: %s · on %s%s · walks %s · bag %s · its portrait %s", ns.Game.PointerShown() and "shown" or "hidden",
					on and (on == portrait and "the bag's portrait" or ns.Game.NameOf(on) or "a button with no name") or "nothing", slot,
					walks,
					bag and ns.Game.Shown(bag) and "open" or "closed",
					type(portrait) == "table" and type(portrait.IsVisible) == "function" and (portrait:IsVisible() and "can be reached" or "is not visible") or "missing")
			end
		end
		down[index] = pressed
	end
	for index, stick in ipairs(state.sticks or {}) do
		local len = stick.len or 0
		if not out[index] and len >= STICK_OUT then
			out[index] = true
			ns.Log("input", "stick %d out (%.2f, %.2f)", index, stick.x or 0, stick.y or 0)
		elseif out[index] and len <= STICK_BACK then
			out[index] = false
			ns.Log("input", "stick %d back in the middle (%.2f)", index, len)
		end
	end
end

-- The game around it --------------------------------------------------------------------------------

local lastInteract
local function InteractChanged(why)
	local now = ns.InteractState()
	if now ~= lastInteract then
		lastInteract = now
		ns.Log("game", "interact (%s): %s", why, now)
	end
end

local bindingsAt = 0
local spellWaiting = false
local HANDLERS = {
	PLAYER_TARGET_CHANGED = function() InteractChanged("target changed") end,
	PLAYER_SOFT_INTERACT_CHANGED = function() InteractChanged("soft interact changed") end,
	PLAYER_SOFT_ENEMY_CHANGED = function() InteractChanged("soft enemy changed") end,
	PLAYER_SOFT_FRIEND_CHANGED = function() InteractChanged("soft friend changed") end,
	PLAYER_REGEN_DISABLED = function() ns.Log("game", "fight starts") end,
	PLAYER_REGEN_ENABLED = function() ns.Log("game", "fight ends") end,
	-- (Start Attack, Core/StartAttack.lua: whether the attack line started the auto attack.)
	PLAYER_ENTER_COMBAT = function() ns.Log("game", "auto attack on") end,
	PLAYER_LEAVE_COMBAT = function() ns.Log("game", "auto attack off") end,
	START_AUTOREPEAT_SPELL = function() ns.Log("game", "wand or Auto Shot on") end,
	STOP_AUTOREPEAT_SPELL = function() ns.Log("game", "wand or Auto Shot off") end,
	UI_ERROR_MESSAGE = function(_, _, text) ns.Log("game", "red text: %s", tostring(text)) end,
	-- (Who a cast went to, without a name: the event's target name, matched against the target, and
	-- what the target is. A rez with no target shows which way the game chose: "on the target",
	-- "on someone else" (the hand cursor, or the game's own pick: TargetAutoFriend), or "on nobody".)
	UNIT_SPELLCAST_SENT = function(_, unit, target, _, spell)
		if unit ~= "player" then
			return
		end
		local named = type(target) == "string" and not ns.Secret(target) and target ~= "" and target or nil
		local ok, targetName = pcall(UnitName, "target")
		targetName = ok and not ns.Secret(targetName) and targetName or nil
		local on = not named and "nobody" or (named == targetName and "the target" or "someone else")
		ns.Log("game", "cast sent %s · on %s · target=%s", tostring(spell), on, Kind("target"))
	end,
	-- (The game's hand cursor: a spell waiting for a unit to be picked.)
	CURRENT_SPELL_CAST_CHANGED = function()
		local ok, waiting = pcall(SpellIsTargeting)
		waiting = ok and waiting and true or false
		if waiting ~= spellWaiting then
			spellWaiting = waiting
			ns.Log("game", waiting and "spell waits for a pick (the game's hand cursor)" or "spell no longer waits for a pick")
		end
	end,
	UNIT_SPELLCAST_SUCCEEDED = function(_, unit, _, spell)
		if unit == "player" then ns.Log("game", "cast done %s", tostring(spell)) end
	end,
	UNIT_SPELLCAST_FAILED = function(_, unit, _, spell)
		if unit == "player" then ns.Log("game", "cast failed %s", tostring(spell)) end
	end,
	UNIT_SPELLCAST_INTERRUPTED = function(_, unit, _, spell)
		if unit == "player" then ns.Log("game", "cast interrupted %s", tostring(spell)) end
	end,
	UPDATE_BINDINGS = function()
		-- (It comes in bursts; one line a second is enough to place it.)
		local now = GetTime()
		if now - bindingsAt >= 1 then
			bindingsAt = now
			ns.Log("game", "bindings changed (UPDATE_BINDINGS)")
		end
	end,
	CVAR_UPDATE = function(_, name, value)
		if type(name) == "string" and WATCHED[name:lower()] then
			ns.Log("game", "setting %s = %s", name, tostring(value))
		end
	end,
	GAME_PAD_CONNECTED = function() ns.Log("game", "controller connected") end,
	GAME_PAD_DISCONNECTED = function() ns.Log("game", "controller disconnected") end,
	GAME_PAD_ACTIVE_CHANGED = function(_, active) ns.Log("game", "controller in use: %s", tostring(active)) end,
	INPUT_DEVICE_INTERFACE_TRANSITION = function(_, new, old)
		ns.Log("game", "interface style %s -> %s", tostring(old), tostring(new))
	end,
	LOOT_OPENED = function() ns.Log("game", "loot window opened") end,
	GOSSIP_SHOW = function() ns.Log("game", "talk window opened") end,
	MERCHANT_SHOW = function() ns.Log("game", "vendor opened") end,
	QUEST_DETAIL = function() ns.Log("game", "quest window opened") end,
	PLAYER_INTERACTION_MANAGER_FRAME_SHOW = function(_, kind) ns.Log("game", "interaction opened: %s", tostring(kind)) end,
	ACTIVE_TALENT_GROUP_CHANGED = function() ns.Log("game", "talent group changed") end,
	PLAYER_ENTERING_WORLD = function() ns.LogState("entering the world") end,
}

frame:SetScript("OnEvent", ns.Metered("Recorder", function(_, event, ...)
	local handler = HANDLERS[event]
	if handler and running then
		local ok, err = pcall(handler, event, ...)
		if not ok then
			ns.Log("error", "recorder %s: %s", event, tostring(err))
		end
	end
end))

-- The game's own Interact picture, each time the game works it out again.
local hooked = false
local function HookGame()
	local bar = GameBar()
	if hooked or not (bar and bar.UpdateInteractIcons and hooksecurefunc) then
		return
	end
	hooked = true
	part.Hook(bar, "UpdateInteractIcons", function()
		if running then
			InteractChanged("game drew its Interact")
		end
	end)
	if bar.PressActionButton then
		part.Hook(bar, "PressActionButton", function(_, index, _, isDown)
			if running then
				ns.Log("game", "game's bar button %s %s", tostring(index), isDown and "DOWN" or "up")
			end
		end)
	end
end

-- The game's own Bind (the spellbook's Bind and Edit Action Bars, the character panel's Bind on an
-- item): every one is GamepadActionBarEditFrame's (actionbareditframe.lua). Written down only, so
-- a log shows what it does beside FamiliarPad (the author, 11 Dec: "the native binding doesn't work").
local editHooked = false
local EDIT_CALLS = { "BindItem", "BindSpell", "BindSpellBookItem", "BindMacro", "EnterEditMode", "ExitBindingMode",
	"ExitEditMode", "CaptureActionInput" }
local function HookEdit()
	local edit = ns.Game.EditFrame()
	if editHooked or not (edit and hooksecurefunc) then
		return
	end
	editHooked = true
	for _, name in ipairs(EDIT_CALLS) do
		if type(edit[name]) == "function" then
			part.Hook(edit, name, function(_, first, second)
				if not running then
					return
				end
				local what = first
				if name == "CaptureActionInput" and type(first) == "table" then
					what = ("button %s, slot %s, action now %s"):format(tostring(first.GetName and first:GetName()),
						tostring(first.GetID and first:GetID()),
						tostring(first.GetID and GetActionInfo and GetActionInfo(first:GetID())))
				end
				-- (The page and set the game's frame is on: which bar its press went to.)
				local unit = edit.PageUnit
				local okPage, page = pcall(function() return unit and unit.GetCurrentPage and unit:GetCurrentPage() end)
				local okBar, bar = pcall(function()
					local active = unit and unit.GetActiveBar and unit:GetActiveBar()
					return active and (active.GetName and active:GetName() or active.barName) or nil
				end)
				ns.Log("bind", "game's Bind: %s %s%s · its frame shown %s · page %s · set %s", name, tostring(what or ""),
					second ~= nil and (" " .. tostring(second)) or "", tostring(edit:IsShown()),
					tostring(okPage and page or "?"), tostring(okBar and bar or "?"))
			end)
		end
	end
end

-- The game's own controls stack (inputbindingmanager.lua 6236301): each set it puts on or takes off,
-- by name, with what it leaves on top, and the window its FrameControlsManager gives the pad to.
-- Written down only. (11 Dec 10:45 PM log: after FamiliarPad's window closed, a game set that
-- blocks Square came on for seconds, and nothing in the log named it. Three sets block Square:
-- FrameControlsManagerFallthroughCatcherBindings, GamepadHudModeGeneralBindings and the bar's
-- bindingModeModified / editModeModified.)
local stackHooked = false
local function FrameName(frame)
	if type(frame) ~= "table" then
		return "none"
	end
	local ok, name = pcall(function() return frame.GetDebugName and frame:GetDebugName() or frame.GetName and frame:GetName() end)
	name = ok and name and name ~= "" and tostring(name) or "a nameless frame"
	-- (A window with no name of its own took the pad at a vendor, the author's log of 12 Dec 6:31 PM:
	-- "213aa3b13c0". Whose it is: FamiliarPad's own name for it, else its kind, parent and size.)
	local named = ns.Game.NameOf(frame)
	if not named and ns.Game.Usable(frame) then
		local okMore, more = pcall(function()
			local parent = frame.GetParent and frame:GetParent()
			return ("%s%s, parent %s, %d x %d"):format(frame.padlineName and ("FamiliarPad's " .. frame.padlineName .. ", ") or "",
				frame.GetObjectType and frame:GetObjectType() or "?", parent and (ns.Game.NameOf(parent) or parent.padlineName or "nameless") or "none",
				frame.GetWidth and frame:GetWidth() or 0, frame.GetHeight and frame:GetHeight() or 0)
		end)
		if okMore and more then
			name = name .. " (" .. more .. ")"
		end
	end
	return name
end
local function HookStack()
	local manager = ns.Game.Stack()
	if stackHooked or not manager or type(manager.AddBindingSet) ~= "function" then
		return
	end
	stackHooked = true
	local function Logged(how)
		return function(self, set)
			if not running then
				return
			end
			local focus = ns.Game.UIFocused() and FrameName(ns.Game.Focused()) or "none"
			local top = self.PeekName and self:PeekName() or nil
			ns.Log("game", "the game's controls: %s %s · on top now %s · %d up · window with the pad %s", how,
				tostring(type(set) == "table" and set.name or "?"), tostring(top or "its core set"),
				type(self.bindingSetStack) == "table" and #self.bindingSetStack or -1, focus)
		end
	end
	part.Hook(manager, "AddBindingSet", Logged("set on"))
	part.Hook(manager, "RemoveSet", Logged("set off"))
end

-- The game's Lua error window (Blizzard_ScriptErrorsFrame.lua, fdid 6718769: every error goes
-- through ScriptErrorsFrame:DisplayMessageInternal(message, messageType, stack, locals)). It opened
-- at login in the author's 11:40 PM run and the log could not say whose error it was: now the error's
-- first line and its file. The ones already there when the hook goes on are told once too.
-- (A message can be a secret value from tainted code: then only that it came.)
local errorsHooked
local function ErrorLine(message)
	if issecretvalue and issecretvalue(message) then
		return "(a secret message)", "?"
	end
	local text = tostring(message or "?")
	local first = text:match("^[^\n]*") or text
	local file = first:match("[Aa]dd[Oo]ns[/\\]([^:]+%.lua):%d+") or first:match("([^%s:%[%]\"]+%.lua):%d+") or "?"
	if #first > 200 then
		first = first:sub(1, 200) .. "..."
	end
	return first, file
end
function ns.ErrorLine(message)
	return ErrorLine(message)
end
local function HookErrors()
	local errors = rawget(_G, "ScriptErrorsFrame")
	if errorsHooked or type(errors) ~= "table" or type(errors.DisplayMessageInternal) ~= "function" then
		return
	end
	errorsHooked = true
	local seen = type(errors.errorData) == "table" and #errors.errorData or 0
	for index = 1, seen do
		local data = errors.errorData[index]
		local first, file = ErrorLine(type(data) == "table" and data.message)
		ns.Log("game", "the game's error window had: %s · file %s · %d times", first, file,
			type(data) == "table" and tonumber(data.count) or 1)
	end
	part.Hook(errors, "DisplayMessageInternal", function(_, message)
		if not running then
			return
		end
		local first, file = ErrorLine(message)
		ns.Log("game", "the game's error window: %s · file %s", first, file)
	end)
end

-- Starts or stops with Debug (ns.SetDebug and login call it).
function ns.Record(on)
	on = on and true or false
	if on == running then
		return
	end
	running = on
	if on then
		HookEdit()
		for event in pairs(HANDLERS) do
			-- (An event this game doesn't know is refused: skip it.)
			pcall(frame.RegisterEvent, frame, event)
		end
		down, out = {}, {}
		frame:SetScript("OnUpdate", ns.Metered("Recorder", Poll))
		HookGame()
		HookStack()
		HookErrors()
	else
		frame:UnregisterAllEvents()
		frame:SetScript("OnUpdate", nil)
	end
end

part.Listen("BINDS_APPLIED", function()
	if running then
		ns.LogState("after a re-bind")
	end
end)

part.On("PLAYER_LOGIN", function()
	if ns.DebugOn() then
		ns.Record(true)
		ns.LogState("login")
	end
end)


-- /fpad wheeltest: does LT + LB reach a binding as its own key? For 60 seconds (out of a
-- fight) every modifier form of LB and RB is bound to a plain button that only writes what
-- arrived, in chat and in the log. Plain LB and RB are left alone. The author, 9 Dec: the answer
-- decides whether the class wheel combo can be FamiliarPad's without taking LB from the game.
local probe
local FORMS = { "SHIFT-", "CTRL-", "ALT-", "CTRL-SHIFT-", "ALT-SHIFT-", "ALT-CTRL-", "ALT-CTRL-SHIFT-" }
part.Command("wheeltest", function()
	if InCombatLockdown() then
		ns.Print("wheeltest: not in a fight.")
		return
	end
	if not probe then
		probe = CreateFrame("Button", "FamiliarPadProbe", UIParent)
		probe:RegisterForClicks("AnyDown", "AnyUp")
		probe:SetScript("OnClick", function(_, form, down)
			local mods = (IsShiftKeyDown() and "SHIFT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsAltKeyDown() and "ALT-" or "")
			local line = ("wheeltest: %s %s arrived (game says held: %s)"):format(tostring(form), down and "DOWN" or "up", mods ~= "" and mods or "none")
			ns.Log("check", "%s", line)
			if down then
				ns.Print("%s", line)
			end
		end)
	end
	for _, key in ipairs({ "PADLSHOULDER", "PADRSHOULDER" }) do
		for _, form in ipairs(FORMS) do
			ns.KeyOwner.Click("wheeltest probe", "modal", probe, form .. key, "FamiliarPadProbe", form .. key)
		end
	end
	ns.Log("check", "wheeltest: on for 60 seconds")
	ns.Print("wheeltest: on for 60 seconds. Close every window, then hold {lt} and press {lb}; then hold {lb} and press {lt}. A line prints here if the game sends the pair as its own key.")
	local function Over()
		if InCombatLockdown() then
			ns.WhenSafe("wheeltest over", Over, { kind = "keys" }) -- (bindings can't change in a fight: as it ends)
			return
		end
		ns.KeyOwner.Clear("wheeltest probe", probe)
		ns.Log("check", "wheeltest: over")
		ns.Print("wheeltest: over.")
	end
	part.After(60, Over)
end, "test whether {lt} + {lb} arrives as its own key (60 seconds)")
