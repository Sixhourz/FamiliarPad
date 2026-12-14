-- Game/: the game's window list (L2 / R2 between windows, FrameControlsManager.shownFrames) for a window of
-- FamiliarPad's OWN, and whether the game's controller values are still the game's. Used by /fpad listtest
-- (UI/ListTest.lua, 13 Dec) and Add-on Buttons (UI/AddonButtons.lua, 14 Dec), out of a fight, on the author's word. Never a window of the
-- game's (CLAUDE.md rule 11). Facts: docs/facts/window-list.md.
--   Game.JoinList(frame, inFight) the manager's FrameShown(frame): true if frame is listed after it. Out of a
--                                 fight only, unless inFight (the probe's one try, to see the game refuse it)
--   Game.LeaveList(frame)         the manager's FrameHidden(frame): true if frame is off the list after it
--   Game.Listed(frame)            whether frame is in the list now
--   Game.CleanReads()             what the game's controller code keeps, each { name, secure, by }: secure is
--                                 issecurevariable's answer, by the add-on it names (nil when the game's)
--   Game.FunctionJump(button, fn) a jump override given as a function (the way that taints, the facts say):
--                                 Down from button asks fn. Only the probe's "taint" run uses it
--
-- (The manager's FrameShown / FrameHidden run as the game's for an add-on's call out of a fight
-- (SecureHelper:WrapFunction, securehelper.lua 8587058) and are refused in one. The manager's flag setters
-- (UseCustomNavigation ...) are not wrapped: never called here.)

local _, ns = ...
local Game = ns.Game

function Game.Listed(frame)
	for _, listed in ipairs(Game.ShownFrames() or {}) do
		if listed == frame then
			return true
		end
	end
	return false
end

local function Call(name, frame, inFight)
	local fcm = Game.FocusManager()
	local method = fcm and fcm[name]
	if type(method) ~= "function" or (InCombatLockdown() and not inFight) then
		return false
	end
	local ok, problem = pcall(method, fcm, frame)
	if not ok then
		ns.Log("error", "the game's %s: %s", name, tostring(problem))
	end
	return ok
end

function Game.JoinList(frame, inFight)
	return Call("FrameShown", frame, inFight) and Game.Listed(frame)
end

function Game.LeaveList(frame)
	return Call("FrameHidden", frame) and not Game.Listed(frame)
end

local function Read(out, name, holder, key)
	if type(holder) ~= "table" then
		return
	end
	local ok, secure, by = pcall(issecurevariable, holder, key)
	if ok then
		table.insert(out, { name = name, secure = secure and true or false, by = (not secure) and by or nil })
	end
end

function Game.CleanReads()
	local out = {}
	if type(issecurevariable) ~= "function" then
		return out
	end
	local fcm = Game.FocusManager()
	if fcm then
		for _, key in ipairs({ "focusedFrame", "isUIFocused", "shownFrames", "topSuspendedFrame" }) do
			Read(out, "manager." .. key, fcm, key)
		end
		for index = 1, #(Game.ShownFrames() or {}) do
			Read(out, "manager.shownFrames[" .. index .. "]", fcm.shownFrames, index)
		end
	end
	local nav = Game.Nav()
	if nav then
		for _, key in ipairs({ "currentButton", "activeInfo" }) do
			Read(out, "pointer." .. key, nav, key)
		end
	end
	local stack = Game.Stack()
	if stack then
		Read(out, "stack.currentCoreBindingActive", stack, "currentCoreBindingActive")
		local sets = stack.bindingSetStack
		if type(sets) == "table" then
			for index = 1, #sets do
				Read(out, "stack.bindingSetStack[" .. index .. "]", sets, index)
			end
		end
		local active = stack.activeBindings
		if type(active) == "table" then
			for key in pairs(active) do
				Read(out, "stack.activeBindings." .. tostring(key), active, key)
			end
		end
	end
	local page = Game.PageUnit()
	Read(out, "bar.activeBar", page, "activeBar")
	return out
end

function Game.FunctionJump(button, fn)
	local add = rawget(_G, "SmartNavigation_AddJumpNavigationOverride")
	local dirs = rawget(_G, "SMART_NAV_INPUT_DIRECTION")
	if type(add) ~= "function" or type(dirs) ~= "table" or not dirs.DOWN or InCombatLockdown() then
		return false
	end
	return (pcall(add, button, dirs.DOWN, fn))
end
