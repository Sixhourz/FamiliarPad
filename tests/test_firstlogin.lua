-- A first login is laid out cleanly (in game 18 Dec: on a new character the bar reached down over the
-- experience bar). The bar's place and the experience bar's are the account's; the bar layout is each
-- character's own, so a new character can draw a taller bar layout than the one the bar was placed with.
--   1 a fresh install, every ready-made bar layout, at every screen size: what the bar draws is clear of the
--     experience bar under it
--   2 the bar placed in Edit Mode on Gryphon Row, then a new character on Cross: the bar's bottom edge stays
--     on the same line, clear of the experience bar; back on Gryphon Row, the place is as it was put
--   3 a place saved before the bottom edge was kept: filled from the bar layout drawn, the bar unmoved
--   4 moving the bar in Edit Mode keeps the bottom edge of the bar layout it was moved with

local made = {}
local function Global(name, frame)
	_G[name] = frame
	table.insert(made, name)
	return frame
end

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	-- (The game's pad bar and its experience bar at the bottom middle, the bar low: FamiliarPad's bar starts on
	-- the game's bar's middle, and a bar layout taller than the game's bar would reach the experience bar.)
	local game = Global("GamepadMainActionBarFrame", CreateFrame("Frame", "GamepadMainActionBarFrame", UIParent))
	game:SetSize(600, 110)
	game:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 22)
	function game:PressActionButton() end
	local main = Global("MainStatusTrackingBarContainer", CreateFrame("Frame", "MainStatusTrackingBarContainer", UIParent))
	main:SetSize(596, 14)
	main:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 4)
	local second = Global("SecondaryStatusTrackingBarContainer",
		CreateFrame("Frame", "SecondaryStatusTrackingBarContainer", UIParent))
	second:SetSize(596, 14)
	second:SetPoint("BOTTOM", main, "TOP", 0, 3)
	MOCK.level = 10
	MOCK.xp = { now = 5200, max = 10000, rested = 2700 }
end

-- Edges on the screen, in UIParent's units.
local function Edges(frame)
	local k = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return frame:GetLeft() * k, frame:GetRight() * k, frame:GetTop() * k, frame:GetBottom() * k
end

-- What a frame draws, all of it that shows: its lowest edge, and its left and right, in UIParent's units. (The
-- soft glow behind a held set, the game's focus picture, fades out at its edges and is left out; a frame
-- draws only its pictures and words.)
local function Drawn(frame, box)
	box = box or { left = math.huge, right = -math.huge, bottom = math.huge }
	local function Take(part)
		local w, h = part:GetWidth() or 0, part:GetHeight() or 0
		local parent = part:GetParent()
		local glow = parent and (part == parent.focus or part == parent.keybind)
		if not glow and part:IsVisible() and (part:GetAlpha() or 1) > 0 and w > 1 and h > 1 and part:GetLeft() then
			local k = (part.GetEffectiveScale and part or parent):GetEffectiveScale() / UIParent:GetEffectiveScale()
			box.left = math.min(box.left, part:GetLeft() * k)
			box.right = math.max(box.right, part:GetRight() * k)
			box.bottom = math.min(box.bottom, part:GetBottom() * k)
		end
	end
	for _, region in ipairs({ frame:GetRegions() }) do
		Take(region)
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsVisible() and (child:GetAlpha() or 1) > 0 then
			Drawn(child, box)
		end
	end
	return box
end

function Run(ns)
	local UI, M, Bar, PB = ns.UI, ns.BarLayouts, ns.UI.Bar, ns.UI.ProgressBars
	ns.db.welcomed = true
	local function Settle()
		MOCK.Fire("PLAYER_XP_UPDATE", "player")
		MOCK.Flush()
		MOCK.ResolveLayout()
		Bar.Place()
		MOCK.Flush()
		MOCK.ResolveLayout()
	end
	local function Clear(where)
		local xp = PB.Frame()
		check(xp and xp:IsVisible(), where .. ": the experience bar shows")
		-- (On the bar layout's own spot, Gryphon Row's and Classic's, it is part of the bar.)
		if not (xp and xp:IsVisible()) or PB.OnBar() then
			return Drawn(Bar.root).bottom
		end
		local left, right, top = Edges(xp)
		local box = Drawn(Bar.root)
		local across = math.min(right, box.right) - math.max(left, box.left) > 1
		check(not across or box.bottom >= top - 0.5,
			("%s: the bar clear of the experience bar (its lowest %.1f, the experience bar's top %.1f)"):format(where,
				box.bottom, top))
		return box.bottom
	end
	local function Middle()
		local _, y = ns.MiddleOf(Bar.root)
		return y
	end
	local function Lowest()
		return Drawn(Bar.root).bottom
	end
	MOCK.Fire("PLAYER_ENTERING_WORLD", true, false)
	Settle()

	-- 1. Fresh: nothing placed, every ready-made bar layout, every screen size.
	check(ns.db.bar.at == nil and ns.db.progress.at == nil, "a fresh install: nothing placed")
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		for _, name in ipairs(M.READY_ORDER) do
			M.Pick(name)
			Settle()
			Clear(("fresh, %s at %dx%d"):format(name, size[1], size[2]))
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	check(ns.db.bar.at == nil, "keeping clear saves no place")

	-- 4 and 2. The author's: the experience bar at its own place near the screen's bottom, the bar put just over
	-- it in Edit Mode on Gryphon Row (whose own spot holds the experience bar), then a new character on Cross.
	local piece
	for _, each in ipairs(ns.PIECES) do
		if each.id == "bar" then
			piece = each
		end
	end
	local floor = -UIParent:GetHeight() / 2
	ns.db.progress.at = { x = 0, y = floor + 21 }
	M.Pick("Gryphon Row")
	Settle()
	local x, y = piece:Get()
	piece:Set(x, y - (Lowest() - 6)) -- (its lowest 6 over the screen's bottom)
	Settle()
	check(type(ns.db.bar.at.low) == "number", "the place keeps the bar layout's bottom edge")
	local gryphonLow, gryphonMiddle = Lowest(), Middle()
	Clear("Gryphon Row placed in Edit Mode")
	-- (A new character: its own file empty, so its bar layout is the one a new character starts with.)
	ns.char.barLayout = {}
	M.Pick("Cross")
	Settle()
	local crossLow = Clear("a new character on Cross")
	check(crossLow and crossLow >= gryphonLow - 0.5, ("Cross never lower than Gryphon Row's bottom edge (%.1f, %.1f)"):format(
		crossLow or 0, gryphonLow))
	for _, name in ipairs(M.READY_ORDER) do
		M.Pick(name)
		Settle()
		Clear("the account's place, " .. name)
	end
	M.Pick("Gryphon Row")
	Settle()
	check(math.abs(Middle() - gryphonMiddle) < 0.5, "back on Gryphon Row: where it was put")
	-- (Nothing below it: a bar layout keeps the bottom edge it was put with.)
	ns.db.progress.place = "own"
	ns.db.progress.at = { x = 0, y = -floor - 40 }
	PB.Place()
	M.Pick("Cross")
	Settle()
	check(math.abs(Lowest() - gryphonLow) < 6, ("Cross's bottom edge on Gryphon Row's line (%.1f, wanted %.1f)"):format(
		Lowest(), gryphonLow))
	M.Pick("Gryphon Row")
	Settle()

	-- 3. A place from before: no bottom edge yet.
	ns.db.bar.at = { x = 0, y = gryphonMiddle }
	Settle()
	check(ns.db.bar.at.low ~= nil, "a place from before gets the bottom edge of the bar layout drawn")
	check(math.abs(Middle() - gryphonMiddle) < 0.5, "and the bar stays where it was")

	for _, name in ipairs(made) do
		_G[name] = nil
	end
end
