-- {menu} Goes Back First (Core/MainMenu.lua, Core/Press.lua; the author, 11 Dec 12:19 PM CT: "back out,
-- and when there's nothing left, it opens FamiliarPad, inside and outside of combat"). Off by default.
-- On: out of a fight, while the game's own lists say something is open, Start is the game's Game
-- Menu key (its Escape order closes it); with nothing open, Start is FamiliarPad's button, whose
-- secure snippet does the game's own Back with a target (the /click of the game's bar Back, as
-- Circle) and opens the Main Menu without one, in a fight too. A fight starting puts Start back on
-- FamiliarPad's button. FamiliarPad adds nothing to the game's Escape order; keyboard Escape is the game's.

local clicks = {}
function BeforeLoad()
	local function GameFaceButton(name)
		local button = CreateFrame("Button", name, UIParent)
		button:SetScript("OnClick", function(_, mouse, down)
			table.insert(clicks, name .. (down and " down" or " up"))
		end)
		return button
	end
	local face = { [5] = GameFaceButton("GameInteract"), [6] = GameFaceButton("GameInspect"),
		[7] = GameFaceButton("GameBack"), [8] = GameFaceButton("GameJump") }
	GamepadMainActionBarFrame = CreateFrame("Frame", nil, UIParent)
	GamepadMainActionBarFrame.PageUnit = { actionBars = { topBar = {
		GetActionButtonByIndex = function(_, index) return face[index] end,
	} } }
	-- The game's own lists of what is open: a window in UISpecialFrames, one in the panel places,
	-- the Game Menu, a spell waiting for its target.
	local window = CreateFrame("Frame", "TestSpecialWindow", UIParent)
	window:Hide()
	table.insert(UISpecialFrames, "TestSpecialWindow")
	local panel = CreateFrame("Frame", "TestPanelWindow", UIParent)
	panel:Hide()
	GetUIPanel = function(place) return place == "left" and panel:IsShown() and panel or nil end
	GameMenuFrame = CreateFrame("Frame", nil, UIParent)
	GameMenuFrame:Hide()
	SpellIsTargeting = function() return MOCK.spellTargeting == true end
end

function Run(ns)
	local MainMenu = ns.MainMenu
	local ring = ns.rings[MainMenu.ID].frame
	local window, panel = TestSpecialWindow, TestPanelWindow
	local function Start()
		MOCK.Press("PADFORWARD")
		MOCK.Press("PADFORWARD", true)
	end
	local function Bound()
		local binding = MOCK.BindingOf("PADFORWARD") or {}
		return binding.target
	end
	local PADLINE = "FamiliarPadButton" .. ns.SPOT.menu.index
	-- (The game's Escape order closes the window, as CloseSpecialWindows would.)
	RegisterGameMenuEscHandler(GameMenuEscPriority.AddOnPost, function()
		if window:IsShown() then window:Hide() return true end
		if panel:IsShown() then panel:Hide() return true end
		return false
	end)

	check(MainMenu.BackFirst(), "On by default")
	MainMenu.SetBackFirst(false)
	equal(Bound(), PADLINE, "Off: Start is FamiliarPad's button")
	MOCK.units.target = "Creature-0-1-36-1-299-0000000001"
	Start()
	check(ring:IsShown(), "Off: Start opens the Main Menu, a target or not")
	Start()
	check(not ring:IsShown(), "and closes it")

	MainMenu.SetBackFirst(true)
	MOCK.units.target = nil
	equal(Bound(), PADLINE, "On, nothing open: Start is FamiliarPad's button")
	Start()
	check(ring:IsShown(), "nothing open, no target: the Main Menu")
	Start()
	check(not ring:IsShown(), "Start again closes it")

	-- A target: the game's own Back, as Circle presses it.
	MOCK.units.target = "Creature-0-1-36-1-299-0000000001"
	wipe(clicks)
	MOCK.fired = {}
	Start()
	check(not ring:IsShown(), "a target: no Main Menu")
	equal(MOCK.fired[1], "macro:/click GameBack LeftButton 1", "the game's Back button is pressed, as Circle does it")
	equal(table.concat(clicks, ","), "GameBack down,GameBack up", "down on the press, up on the release")
	MOCK.units.target = nil
	Start()
	check(ring:IsShown(), "the target gone: the Main Menu")
	Start()

	-- Something open (the game's own lists): Start is the game's Game Menu key until it is closed.
	window:Show()
	MainMenu.Follow()
	equal(Bound(), "TOGGLEGAMEMENU", "a window of UISpecialFrames open: Start is the game's Game Menu key")
	contains(ns.startWhy or "", "TestSpecialWindow", "and FamiliarPad knows why")
	MOCK.gameMenus = 0
	Start()
	check(not window:IsShown(), "Start: the game's Escape order closes it")
	check(not ring:IsShown(), "and no Main Menu yet")
	equal(Bound(), PADLINE, "nothing open now: Start is FamiliarPad's button again (the game's Escape post-hooked)")
	Start()
	check(ring:IsShown(), "next Start: the Main Menu")
	equal(MOCK.gameMenus, 0, "the game's Game Menu never opened")
	Start()
	panel:Show()
	MainMenu.Follow()
	equal(Bound(), "TOGGLEGAMEMENU", "a window in the game's panel places: the same")
	Start()
	check(not panel:IsShown(), "closed by the game")
	MainMenu.Follow()
	MOCK.spellTargeting = true
	MainMenu.Follow()
	equal(Bound(), "TOGGLEGAMEMENU", "a spell waiting for its target: the game's Escape stops it")
	MOCK.spellTargeting = nil
	MainMenu.Follow()
	GameMenuFrame:Show()
	MainMenu.Follow()
	equal(Bound(), "TOGGLEGAMEMENU", "the Game Menu open: Start closes it, as Escape does")
	GameMenuFrame:Hide()
	MainMenu.Follow()
	equal(Bound(), PADLINE, "all closed: FamiliarPad's button")

	-- A fight: Start is FamiliarPad's button whatever is open; the target first, then the Main Menu.
	window:Show()
	MainMenu.Follow()
	equal(Bound(), "TOGGLEGAMEMENU", "a window open before the fight")
	MOCK.EnterCombat()
	equal(Bound(), PADLINE, "a fight starts: Start is FamiliarPad's button again")
	MOCK.units.target = "Creature-0-1-36-1-299-0000000001"
	wipe(clicks)
	Start()
	equal(table.concat(clicks, ","), "GameBack down,GameBack up", "in a fight, a target: the game's Back")
	check(not ring:IsShown(), "no Main Menu")
	MOCK.units.target = nil
	Start()
	check(ring:IsShown(), "in a fight, no target: the Main Menu")
	Start()
	MainMenu.Follow()
	equal(Bound(), PADLINE, "nothing changes Start in a fight")
	MOCK.LeaveCombat()
	equal(Bound(), "TOGGLEGAMEMENU", "the fight over, the window still open: the game's Escape again")
	window:Hide()
	MainMenu.Follow()

	-- The keyboard's Escape is the game's: FamiliarPad is nowhere in its order.
	MOCK.gameMenus = 0
	ToggleGameMenu()
	equal(MOCK.gameMenus, 1, "keyboard Escape with nothing open: the game's Game Menu")
	check(not ring:IsShown(), "never FamiliarPad's Main Menu")

	-- Once the game has blocked its own Back: FamiliarPad's own stand-in, as on Circle.
	ns.backBlocked = "Test"
	ns.ApplyBinds("test")
	equal(_G[PADLINE]:GetAttribute("n-backfirst"), ns.OWN_BACK, "the game's Back blocked: FamiliarPad's own Back")
	ns.backBlocked = nil
	ns.ApplyBinds("test")

	-- Off again: Start is FamiliarPad's button, a target or not.
	MainMenu.SetBackFirst(false)
	equal(_G[PADLINE]:GetAttribute("n-backfirst"), nil, "Off: no Back on Start")
	window:Show()
	MainMenu.Follow()
	equal(Bound(), PADLINE, "Off: a window open leaves Start alone")
	window:Hide()

	GamepadMainActionBarFrame, GameMenuFrame, GetUIPanel, SpellIsTargeting = nil, nil, nil, nil
	GameInteract, GameInspect, GameBack, GameJump, TestSpecialWindow, TestPanelWindow = nil, nil, nil, nil, nil, nil
	for index = #UISpecialFrames, 1, -1 do
		if UISpecialFrames[index] == "TestSpecialWindow" then
			table.remove(UISpecialFrames, index)
		end
	end
end
