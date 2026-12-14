-- Setup (Core/Lifecycle.lua, promise 5) for the files that make secure buttons and frames on first use:
-- logged in out of a fight, each is made at the login, before anything asks for it: Walk Group Frames'
-- button, Healer {dpad}'s switch, the target marker's button and the stick hold's two frames (Setup), the Game Menu's two buttons (Enable, through the queue), and
-- the healer edge of each party frame (the roster's changes, as before). (Made on first use only, as
-- before, the first two would not be there yet.) A login in a fight:
-- tests/test_setup_reload.lua.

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
	local now = Made(ns)
	check(now.walk, "logged in: Walk Group Frames' button is made, nothing bound to it")
	check(now.healer, "Healer {dpad}'s switch is made")
	check(now.menu, "the Game Menu's two buttons are made")
	check(now.edge, "the party frame's healer edge is made")
	check(now.mark, "the target marker's button is made")
	check(now.stick, "the stick hold's two frames are made")
	check(ns.UI.HealerEdge.Made(CompactPartyFrameMember1):GetParent() == ns.Layer, "the edge hangs from the layer")
	for _, name in ipairs(made) do
		_G[name] = nil
	end
end
