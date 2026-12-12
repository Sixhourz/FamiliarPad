-- Game/: the one door to the game's private controller code (restructure step B1). Every read is safe
-- on a missing table, gives the game's own thing when it is there, and logs a shape it didn't expect once.

function BeforeLoad()
	FamiliarPadDB = { debug = { on = true } }
end

function Run(ns)
	local Game = ns.Game
	check(type(Game) == "table", "ns.Game is there")

	-- Nothing of the game's there (saved and put back after).
	local kept = {}
	local names = {}
	for _, name in ipairs({ "GamepadMode", "SmartNavigation", "GamepadSharedUtility", "GamepadMainActionBarFrame",
		"GamepadActionBarEditFrame", "ContainerFrameCombinedBags", "GamepadRadial", "EditModeManagerFrame", "GamepadHudMode" }) do
		table.insert(names, name)
		kept[name] = rawget(_G, name)
		_G[name] = nil
	end
	equal(Game.Mode(), nil, "no GamepadMode: Mode is nil")
	equal(Game.FocusManager(), nil, "no GamepadMode: FocusManager is nil")
	equal(Game.Focused(), nil, "no GamepadMode: Focused is nil")
	equal(Game.ShownFrames(), nil, "no GamepadMode: ShownFrames is nil")
	equal(Game.UIFocused(), nil, "no GamepadMode: UIFocused is nil")
	equal(#Game.Popups(), 0, "no GamepadMode: no pop-ups")
	equal(Game.ModifierDown("LT"), nil, "no GamepadMode: ModifierDown can't say")
	equal(Game.WindowUp(), false, "nothing of the game's: no window up")
	equal(Game.Stack(), nil, "no stack")
	equal(Game.OnlyCore(), nil, "no stack: OnlyCore can't say")
	equal(Game.StackTop(), nil, "no stack: no top")
	equal(Game.Nav(), nil, "no pointer")
	equal(Game.PointerShown(), false, "no pointer: not shown")
	equal(Game.Pointed(), nil, "no pointer: nothing pointed")
	equal(Game.PointedKind(), nil, "no pointer: no kind")
	equal(Game.Bar(), nil, "no bar")
	equal(Game.PageUnit(), nil, "no bar: no page unit")
	equal(Game.EditFrame(), nil, "no edit frame")
	equal(Game.Radial(), nil, "no Start wheel")
	equal(Game.EditMode(), nil, "no Edit Mode")
	equal(Game.Bags(), nil, "no bag")
	local missing, sometimes = 0, 0
	for _, row in ipairs(Game.CheckContract()) do
		if not row.ok then
			missing = missing + 1
		end
		if row.kind == "nil-or-table" then
			sometimes = sometimes + 1
		end
	end
	equal(missing, #Game.CONTRACT - sometimes, "nothing there: every contract line fails but the ones the game sets only at times")

	-- A shape not expected: one "game" line, not one per read.
	local function GameLines(part)
		local count = 0
		for _, line in ipairs(FamiliarPadDB.debug.lines) do
			if line:find(" game ", 1, true) and line:find(part, 1, true) then
				count = count + 1
			end
		end
		return count
	end
	Game.Nav()
	Game.Nav()
	equal(GameLines("SmartNavigation is missing"), 1, "a missing table is logged once, not once per read")
	_G.GamepadRadial = "a string"
	equal(Game.Expect("GamepadRadial", _G.GamepadRadial), nil, "a wrong kind is not handed on")
	equal(GameLines("GamepadRadial is string"), 1, "a wrong kind is logged")
	_G.GamepadRadial = nil

	-- The game's own things there.
	local shown = CreateFrame("Frame", nil, UIParent)
	local hidden = CreateFrame("Frame", nil, UIParent)
	hidden:Hide()
	local fcm = { focusedFrame = hidden, shownFrames = {}, isUIFocused = false }
	local lt = false
	_G.GamepadMode = { FrameControlsManager = fcm, PopupHandler = { visiblePopups = {} },
		IsLeftModifierDown = function() return lt end, IsRightModifierDown = function() return true end }
	equal(Game.FocusManager(), fcm, "the controls manager")
	equal(Game.Focused(), hidden, "the window with the pad")
	equal(Game.UIFocused(), false, "isUIFocused read as it is")
	equal(Game.ModifierDown("LT"), false, "LT: the game's answer")
	lt = true
	equal(Game.ModifierDown("LT"), true, "LT held: the game's answer")
	equal(Game.ModifierDown("RT"), true, "RT: the game's answer")
	equal(Game.WindowUp(), false, "a hidden focused window isn't up")
	table.insert(fcm.shownFrames, shown)
	equal(Game.WindowUp(), true, "a shown window of the manager's is up")
	fcm.shownFrames = {}
	table.insert(_G.GamepadMode.PopupHandler.visiblePopups, shown)
	equal(Game.WindowUp(), true, "a shown pop-up is up")
	_G.GamepadMode.PopupHandler.visiblePopups = {}
	_G.GamepadRadial = shown
	equal(Game.WindowUp(), true, "the Start wheel shown is up")
	equal(Game.Radial(), shown, "the Start wheel")
	_G.GamepadRadial = nil

	local manager = { RemoveSet = function() end, IsOnlyCoreBindingSetActive = function() return false end,
		PeekName = function() return "Map" end }
	_G.GamepadSharedUtility = { InputBindingManager = manager }
	equal(Game.Stack(), manager, "the stack")
	equal(Game.OnlyCore(), false, "a window's set up")
	equal(Game.StackTop(), "Map", "the top set's name")
	manager.IsOnlyCoreBindingSetActive = function() error("broken") end
	equal(Game.OnlyCore(), nil, "a stack that errors can't say")

	local button = { buttonContext = "ButtonContext_ContainerFrameItemButton" }
	_G.SmartNavigation = { IsShown = function() return true end, GetCurrentButton = function() return button end }
	equal(Game.PointerShown(), true, "the pointer up")
	equal(Game.Pointed(), button, "the button pointed at")
	equal(Game.PointedKind(), "ButtonContext_ContainerFrameItemButton", "its kind")

	local unit = {}
	_G.GamepadMainActionBarFrame = { PageUnit = unit }
	equal(Game.PageUnit(), unit, "the bar's page unit")

	-- Children leaves the forbidden ones out.
	local root = CreateFrame("Frame", nil, UIParent)
	local fine = CreateFrame("Frame", nil, root)
	local forbidden = CreateFrame("Frame", nil, root)
	forbidden.IsForbidden = function() return true end
	local children = Game.Children(root)
	equal(#children, 1, "one child usable")
	equal(children[1], fine, "the forbidden child left out")
	equal(Game.Usable(forbidden), false, "a forbidden frame isn't usable")
	equal(Game.NameOf(forbidden), nil, "a forbidden frame has no name to us")
	equal(#Game.Children(forbidden), 0, "a forbidden frame has no children to us")

	local passed = 0
	for _, row in ipairs(Game.CheckContract()) do
		if row.path == "GamepadMode.FrameControlsManager" or row.path == "GamepadSharedUtility.InputBindingManager.RemoveSet" then
			passed = passed + (row.ok and 1 or 0)
		end
	end
	equal(passed, 2, "contract lines found when there")

	for _, name in ipairs(names) do
		_G[name] = kept[name]
	end
end
