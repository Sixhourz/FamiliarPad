-- The game's controls stack with the game's OWN code (ForeverTwin engine/gamefiles.lua, restructure A4): the
-- 11 Dec bug ("I can't press any buttons" after Edit Mode closed) with the game's real RemoveSet, not a
-- stand-in. Skips with a line when the engine's cache has no game files (they are never committed).

function BeforeLoad()
	local ok, missing = MOCK.GameFiles("stack")
	if not ok then
		SKIPPED = "the game's files aren't in the engine's cache (ForeverTwin: python tools/fetch_game_files.py): " .. tostring(missing)
		return
	end
	local stack = GamepadSharedUtility.BindingStack
	local manager = GamepadSharedUtility.InputBindingManager
	-- The game's core set: the face buttons and the D-pad click the bar's nameless button.
	local core = CreateAndInitFromMixin(stack.InputBindingSet, "GamepadModeInGameCore", manager)
	for _, key in ipairs({ "PAD1", "PAD2", "PAD3", "PAD4", "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT" }) do
		core:AddBinding(CreateAndInitFromMixin(stack.InputButtonBinding, key, "", "Core" .. key))
	end
	manager:SetCoreBindingSet(core)
end

function Run(ns)
	if SKIPPED then
		GamepadSharedUtility, InputUtil, InGlue, CopyToClipboard = nil, nil, nil, nil
		return
	end
	local stack = GamepadSharedUtility.BindingStack
	local manager = GamepadSharedUtility.InputBindingManager
	local A = "FamiliarPadButton" .. ns.SPOT.bottom.index
	local function On(key) return (MOCK.BindingOf(key) or {}).target end
	check(ns.watchingStack, "FamiliarPad watches the game's own stack from login")
	equal(On("PAD1"), A, "Cross is FamiliarPad's")

	-- Edit Mode's set on the face buttons and the D-pad, as the game adds one.
	local editMode = CreateAndInitFromMixin(stack.InputBindingSet, "EditModeBindings", manager)
	for _, key in ipairs({ "PAD1", "PADDUP" }) do
		editMode:AddBinding(CreateAndInitFromMixin(stack.InputButtonBinding, key, "EditModeButton_" .. key, "Edit" .. key))
	end
	manager:AddBindingSet(editMode)
	MOCK.Advance(0.1)
	equal(On("PAD1"), "EditModeButton_PAD1", "Edit Mode up: Cross is the game's")

	-- Edit Mode closes: the game's real RemoveSet binds its core keys again, newest of all.
	manager:RemoveSet(editMode)
	equal(On("PAD1"), "", "the game's own RemoveSet: Cross clicks the bar's nameless button at once")
	MOCK.Advance(0.1)
	equal(On("PAD1"), A, "with the game's real RemoveSet: the frame after, Cross is FamiliarPad's again")
	equal(On("PADDUP"), "FamiliarPadButton" .. ns.SPOT.up.index, "and the D-pad")
	-- (The game's own globals, made after the leak check's count: they are the game's, not FamiliarPad's.)
	GamepadSharedUtility, InputUtil, InGlue, CopyToClipboard = nil, nil, nil, nil
	DumpGamepadBindingsToClipboard, DumpGamepadBindingsToWindow = nil, nil
end
