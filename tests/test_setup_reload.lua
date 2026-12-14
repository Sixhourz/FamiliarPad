-- Setup (Core/Lifecycle.lua, promise 5) at a login in a fight (a /reload in one): nothing is made in the
-- fight; each is made when it ends, before anything asks for it. Out of a fight: tests/test_setup_made.lua.
-- (The twin can't log the whole add-on in in a lockdown: Core/Press.lua's state driver at PLAYER_LOGIN trips
-- its write guard. That one call is let through while locked, as tests/test_parts_reload.lua does; whether
-- the game allows it is the in-game done test's step 4.)

local made = {}
local function Global(name, value)
	_G[name] = value
	table.insert(made, name)
	return value
end

function BeforeLoad()
	-- A small Game Menu (as tests/test_gamemenu.lua has it) and one raid-style party frame.
	local menu = Global("GameMenuFrame", CreateFrame("Frame", nil, UIParent))
	menu:SetSize(256, 400)
	menu:Hide()
	menu.buttonPool = { EnumerateActive = function() return function() end end }
	function menu:Layout() end
	local member = Global("CompactPartyFrameMember1", CreateFrame("Button", nil, UIParent))
	member.unit = "party1"
	member:SetSize(72, 36)
	MOCK.group = "party"
	MOCK.units.party1, MOCK.unitNames.party1 = "Player-2", "Borgrim"
end

function AfterFiles()
	MOCK.combat = true
	local driver = RegisterStateDriver
	Global("RegisterStateDriver", function(...)
		if not MOCK.combat then
			return driver(...)
		end
	end)
	made[#made] = nil -- (the game's own function: put back at the end, not cleared)
	made.driver = driver
end

-- The stick hold's two frames (Core/StickHold.lua): the plain frames that take the sticks.
local function Sticks()
	local count = 0
	for _, frame in ipairs(MOCK.frames) do
		if frame.scripts and frame.scripts.OnGamePadStick then
			count = count + 1
		end
	end
	return count
end

local function Made(ns)
	local member = CompactPartyFrameMember1
	return {
		walk = rawget(_G, "FamiliarPadGroupWalk") ~= nil,
		healer = rawget(_G, "FamiliarPadHealer") ~= nil,
		menu = rawget(_G, "FamiliarPadGameMenu") ~= nil and rawget(_G, "FamiliarPadGameMenuEditMode") ~= nil,
		edge = ns.UI.HealerEdge.Made(member) ~= nil,
		mark = rawget(_G, "FamiliarPadMark") ~= nil,
		stick = Sticks() == 2,
	}
end

function Run(ns)
	check(InCombatLockdown(), "logged in in a fight")
	for _ = 1, 20 do
		MOCK.Advance(0.1)
	end
	local now = Made(ns)
	check(not now.walk and not now.healer and not now.menu and not now.edge and not now.mark and not now.stick,
		"in the fight: nothing made")
	MOCK.LeaveCombat()
	MOCK.Flush()
	now = Made(ns)
	check(now.walk, "the fight over: Walk Group Frames' button is made")
	check(now.healer, "Healer {dpad}'s switch is made")
	check(now.menu, "the Game Menu's two buttons are made")
	check(now.edge, "the party frame's healer edge is made")
	check(now.mark, "the target marker's button is made")
	check(now.stick, "the stick hold's two frames are made")
	RegisterStateDriver = made.driver
	made.driver = nil
	for _, name in ipairs(made) do
		_G[name] = nil
	end
end
