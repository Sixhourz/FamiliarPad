-- Game/: FamiliarPad's one door to the game's private controller code (the restructure's step B1,
-- project plan "FamiliarPad restructure", 12 Dec). Every read of the game's own controller tables and
-- frames (GamepadMode, its FrameControlsManager, SmartNavigation, the key stack, the game's pad bar,
-- its bag, its Start wheel, Edit Mode) goes through ns.Game, so when the game changes shape one place
-- changes, and Game/CONTRACT.lua says what FamiliarPad relies on. tests/verify.py fails a use of
-- those names anywhere else (the files not moved yet are listed there, and the list only shrinks).
--
-- Every function here only reads, is safe on a missing table or field (it returns nil, false or an
-- empty list), and writes one "game" line to the log the first time the game's shape isn't what was
-- expected (with Debug on).
--
-- This file: the frames.
--   Game.Named(name)          a global of the game's by name (rawget: never a lookup that runs code)
--   Game.Usable(frame)        a table add-on code may touch: not one of the game's forbidden frames
--   Game.NameOf(frame)        a usable frame's name, or nil
--   Game.Shown(frame)         whether a frame is a frame and shown (false for anything else)
--   Game.Children(frame)      a frame's children, forbidden ones left out
--   Game.Hook / HookScript    ns.Hook / ns.HookScript (Core/Log.lua): guarded post-hooks

local _, ns = ...
local Game = {}
ns.Game = Game

-- One "game" line the first time a thing isn't there or isn't what was expected; nothing after.
local said = {}
function Game.Expect(what, value, kind)
	if type(value) == (kind or "table") then
		return value
	end
	if not said[what] and ns.Logging and ns.Logging("game") then
		said[what] = true
		ns.Log("game", "%s is %s, expected a %s: left alone", what, value == nil and "missing" or type(value), kind or "table")
	end
	return nil
end

function Game.Named(name)
	return rawget(_G, name)
end

-- (Any call but IsForbidden on a forbidden frame errors "Attempt to access forbidden object from code
-- tainted by an AddOn": Start Immersion met one among UIParent's children, the author's report 12 Dec
-- 1:24 PM CT.)
function Game.Usable(frame)
	if type(frame) ~= "table" then
		return false
	end
	if frame.IsForbidden then
		local ok, forbidden = pcall(frame.IsForbidden, frame)
		if not ok or forbidden then
			return false
		end
	end
	return true
end

function Game.NameOf(frame)
	if not (Game.Usable(frame) and frame.GetName) then
		return nil
	end
	local ok, name = pcall(frame.GetName, frame)
	return ok and type(name) == "string" and name or nil
end

function Game.Shown(frame)
	return type(frame) == "table" and type(frame.IsShown) == "function" and frame:IsShown() and true or false
end

function Game.Children(frame)
	local list = {}
	if not (Game.Usable(frame) and frame.GetChildren) then
		return list
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if Game.Usable(child) then
			table.insert(list, child)
		end
	end
	return list
end

Game.Hook = ns.Hook
Game.HookScript = ns.HookScript
