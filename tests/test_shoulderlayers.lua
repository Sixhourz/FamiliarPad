-- Shoulder layers: LB + Button and RB + Button (the author, 8 Dec, from the game: "I can't bind
-- anything to it because hitting L1/R1 binds it immediately, and doesn't allow binding to the
-- other bars when I hold them down").
--
-- Scope: the bar the game shows while LB or RB is held (its targeting buttons) becomes a layer
-- a button can be bound on, the way LT and RT are. Not in scope: binding from the spellbook's
-- own Bind there (the game's Bind only knows LT and RT), and pages of that bar.
--
-- Promises:
--  1. Wherever FamiliarPad waits for "the button for this", LB or RB held first means its layer:
--     the next button pressed gets the action on that layer.
--  2. A shoulder pressed by itself binds nothing while it is down. Let go with nothing else
--     pressed, the shoulder itself gets the action, as before.
--  3. A shoulder has no place on a shoulder layer (the two are never held for a third button).
--  4. A button with an action of FamiliarPad's on a shoulder layer does it while that shoulder is
--     held; its In Combat and Out of Combat actions, a Hold and a ring work as on any layer.
--  5. Every button FamiliarPad has nothing for on that layer stays the game's targeting button, and
--     so does a taken button's other shoulder layer.
--  6. With a trigger held too, the trigger's layer wins, as in the game.
--  7. After such a press, the release tells the game the shoulder was used (an up click of that
--     bar's marker button, which does nothing else), so letting go of the shoulder doesn't also
--     target the nearest friend or enemy.
--  8. The game's setting that swaps the two shoulders' bars is followed, and so is its "toggle"
--     setting: the layer is the one whose bar the game shows.
--  9. FamiliarPad's bar shows the action where the game's targeting button was, and the game's
--     buttons everywhere else on that bar.
-- 10. Keybindings has a tab for each shoulder layer and the List a column; an unchanged button
--     there says it is the game's.
-- 11. Profiles keep shoulder layers.
--
-- Done when seen in the game: Special actions > Mount > hold LB, press A; then LB + A mounts,
-- LB + X still targets the pet, and LB let go targets nobody.

local MS, HOLY = 12294, 20154
local clicks = {}

local function OverrideBar(name, anchor)
	local bar = CreateFrame("Frame", name, anchor)
	local buttons = {}
	for index = 1, 8 do
		local button = CreateFrame("Button", name .. "ActionButton" .. index, bar)
		button.protected = true
		button.SpecialActionIcon = button:CreateTexture()
		button.SpecialActionIcon:SetTexture("Interface\\Icons\\" .. name .. index)
		button.IconOverlay = button:CreateTexture()
		button.IconOverlay:Hide()
		button:SetScript("OnClick", function(_, _, down)
			table.insert(clicks, name .. " " .. index .. (down and " down" or " up"))
		end)
		buttons[index] = button
	end
	bar.GetActionButtonByIndex = function(_, index) return buttons[index] end
	bar:Hide()
	return bar
end

-- (Written for the Interact Prompt Off, as it was out of the box before 18 Dec: tests/test_prompt.lua
-- has it On.)
function AfterFiles(ns)
	ns.defaults.prompt.on = false
end

function BeforeLoad()
	MOCK.geometry = true
	local main = CreateFrame("Frame", "GamepadMainActionBarFrame", UIParent)
	main:SetSize(656, 202)
	main:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 110)
	local unit = CreateFrame("Frame", nil, main)
	main.PageUnit = unit
	unit.actionBars = {}
	for _, key in ipairs({ "TopCenteredAnchor", "LeftCenteredAnchor", "RightCenteredAnchor", "BottomCenteredAnchor" }) do
		unit[key] = CreateFrame("Frame", nil, unit)
	end
	unit.FriendlyTargetingActionBar = OverrideBar("FriendlyTest", unit.TopCenteredAnchor)
	unit.HostileTargetingActionBar = OverrideBar("HostileTest", unit.TopCenteredAnchor)
	unit.overrideBars = { unit.FriendlyTargetingActionBar, unit.HostileTargetingActionBar }
end

-- A press and release of a key with a shoulder held, as the game has it: the shoulder's bar
-- shows while it is down.
local function Press(key, shoulder, lt)
	local unit = GamepadMainActionBarFrame.PageUnit
	local swap = MOCK.cvars.GamepadSwapTargetModifiers == true
	local bar
	if shoulder == "lb" then
		bar = swap and unit.HostileTargetingActionBar or unit.FriendlyTargetingActionBar
	elseif shoulder == "rb" then
		bar = swap and unit.FriendlyTargetingActionBar or unit.HostileTargetingActionBar
	end
	MOCK.lt = lt or false
	MOCK.Shoulders(shoulder == "lb", shoulder == "rb")
	if bar then bar:Show() end
	MOCK.Press(key)
	MOCK.Press(key, true)
	if bar then bar:Hide() end
	MOCK.lt = false
	MOCK.Shoulders(false, false)
end

function Run(ns)
	-- (These are the game's own shoulders: FamiliarPad's Targeting off. On: tests/test_targeting.lua.)
	ns.SetOwnTargeting(false)
	local UI = ns.UI
	local Bar = UI.Bar
	local unit = GamepadMainActionBarFrame.PageUnit
	local friendly, hostile = unit.FriendlyTargetingActionBar, unit.HostileTargetingActionBar
	ns.db.welcomed = true

	-- 3. Where a button can go.
	check(ns.CanBind("LB", "bottom") and ns.CanBind("RB", "up") and ns.CanBind("", "lb"), "buttons go on shoulder layers, a shoulder on the others")
	check(not ns.CanBind("LB", "lb") and not ns.CanBind("LB", "rb") and not ns.CanBind("RB", "lb"), "no shoulder on a shoulder layer")
	equal(ns.BindKeys("LB", "bottom"), "{lb} + {bottom}", "shown as the two buttons' pictures")
	equal(ns.LayerTitle("RB"), "{rb} + Button", "the layer's title")
	equal(ns.BindName("LB", "bottom", "xbox"), "LB + A", "in the log, in words")

	-- 1, 2. Binding: Mount from Keybindings › Binds (an action in hand, the next button takes it).
	local Quick = UI.QuickBind
	local MOUNT = { kind = "special", name = "MOUNT" }
	local function Carry()
		check(Quick.Enter({ carry = { action = MOUNT, text = ns.ActionText(MOUNT), which = "idle" } }), "Mount in hand")
	end
	Carry()
	check(Quick.Frame().sub:GetText():find("gamepad", 1, true) ~= nil, "the banner says how, with the buttons' pictures")
	MOCK.Shoulders(true, false)
	MOCK.Pad("PADLSHOULDER")
	check(Quick.IsOpen(), "LB pressed: still waiting, nothing bound at once")
	equal(ns.GetBind("", "lb"), nil, "LB itself has nothing")
	UI.BindPoll()
	check(Quick.IsOpen(), "LB still down: still waiting")
	MOCK.Pad("PAD1")
	local bind = ns.GetBind("LB", "bottom")
	check(bind and bind.idle and bind.idle.name == "MOUNT", "A with LB held ends the wait: Mount is on LB + A")
	equal(ns.GetBind("", "bottom"), nil, "and not on A")
	check(Quick.IsOpen(), "Quick Bind stays until LB is up (its release is Quick Bind's, not the window's)")
	MOCK.Shoulders(false, false)
	UI.BindPoll()
	MOCK.Advance(0.1)
	MOCK.Flush()
	check(not Quick.IsOpen(), "LB up: it closes")
	equal(ns.GetBind("", "lb"), nil, "LB let go afterwards: LB itself still has nothing")
	check(ns.WhereBound(MOUNT):find("{lb} + {bottom}", 1, true) ~= nil, "the list says where it is")

	-- 2. A shoulder by itself, let go: the shoulder.
	Carry()
	MOCK.Shoulders(false, true)
	MOCK.Pad("PADRSHOULDER")
	equal(ns.GetBind("", "rb"), nil, "RB down: nothing yet")
	MOCK.Shoulders(false, false)
	UI.BindPoll()
	bind = ns.GetBind("", "rb")
	check(bind and bind.idle and bind.idle.name == "MOUNT", "RB let go with nothing else pressed: Mount on RB itself")
	check(not Quick.IsOpen(), "and the wait is over")
	check(ns.GetBind("LB", "bottom") ~= nil, "and it stays on LB + A too: an action from the list sits on several buttons")
	ns.SetBind("LB", "bottom", "idle", nil)
	ns.SetBind("", "rb", "idle", nil)

	-- 3. The other shoulder while one is held: no bind.
	Carry()
	MOCK.Shoulders(true, false)
	MOCK.Pad("PADLSHOULDER")
	MOCK.Shoulders(true, true)
	MOCK.Pad("PADRSHOULDER")
	equal(ns.GetBind("LB", "rb"), nil, "RB with LB held binds nothing")
	MOCK.Pad("PADFORWARD")
	equal(UI.ChoiceListAt() and UI.ChoiceListAt()[2], "Back to the List", "{menu}: Options, Back to the List first")
	MOCK.Pad("PAD1")
	check(not Quick.IsOpen(), "Back to the List cancels")
	MOCK.Shoulders(false, false)
	UI.BindPoll()
	equal(ns.GetBind("", "lb"), nil, "and the shoulder let go after a cancel binds nothing")

	-- 12. Both shoulders held, then a button: the LB + RB layer (the author, 8 Dec: "L1 and R1 are
	-- modifiers, but combo of L1 + R1 is not recognized").
	Carry()
	MOCK.Shoulders(true, false)
	MOCK.Pad("PADLSHOULDER")
	MOCK.Shoulders(true, true)
	MOCK.Pad("PADRSHOULDER")
	MOCK.Pad("PAD2")
	bind = ns.GetBind("LBRB", "right")
	check(bind and bind.idle and bind.idle.name == "MOUNT", "LB + RB held, B pressed: Mount on LB + RB + B")
	equal(ns.BindKeys("LBRB", "right"), "{lb} + {rb} + {right}", "shown as the three buttons' pictures")
	MOCK.Shoulders(false, false)
	UI.BindPoll()
	MOCK.Advance(0.1)
	MOCK.Flush()
	equal(ns.GetBind("", "lb"), nil, "letting the shoulders go afterwards binds nothing")
	MOCK.fired = {}
	MOCK.Shoulders(true, true)
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	check(MOCK.fired[1] and MOCK.fired[1]:find("^macro:") ~= nil, "the press with both shoulders held: the Mount macro (" .. tostring(MOCK.fired[1]) .. ")")
	MOCK.fired = {}
	MOCK.Shoulders(true, false)
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	check(MOCK.fired[1] == nil or not MOCK.fired[1]:find("^macro:"), "LB alone + B isn't it")
	MOCK.Shoulders(false, false)
	ns.SetBind("LBRB", "right", "idle", nil)

	-- 6. A trigger with a shoulder: the trigger's layer.
	Carry()
	MOCK.lt = true
	MOCK.Shoulders(false, false)
	MOCK.Pad("PADLSHOULDER")
	bind = ns.GetBind("LT", "lb")
	check(bind and bind.idle and bind.idle.name == "MOUNT", "LT held, LB pressed: LB on the LT layer, at once")
	ns.SetBind("LT", "lb", "idle", nil)
	MOCK.lt = false
	MOCK.Shoulders(false, false)
	MOCK.Advance(0.1)
	MOCK.Flush()
	if UI.window then UI.window:Hide() end
	ns.SetBind("LB", "bottom", "idle", MOUNT) -- (put on from the list it moves: back for what follows)

	-- 4. The press. LB + A has Mount (Out of Combat only); give RB + A a spell.
	ns.SetBind("RB", "bottom", "combat", { kind = "spell", id = MS })
	check(MOCK.BindingOf("PAD1") ~= nil, "A is taken")
	equal(MOCK.BindingOf("PAD3"), nil, "X isn't: it stays the game's on every layer")
	MOCK.fired, clicks = {}, {}
	Press("PAD1", "lb")
	check(MOCK.fired[1] and MOCK.fired[1]:find("^macro:") ~= nil, "LB + A out of a fight: the Mount macro (" .. tostring(MOCK.fired[1]) .. ")")
	equal(clicks[1], "FriendlyTest 6 up", "7. the release clicks the friendly bar's marker button up: the shoulder was used")
	equal(clicks[2], nil, "and nothing else of the game's is pressed")
	MOCK.fired, clicks = {}, {}
	Press("PAD1", "rb")
	equal(MOCK.fired[1], "spell:" .. MS, "RB + A: its spell")
	equal(clicks[1], "HostileTest 6 up", "and the hostile bar's marker button up on the release")
	MOCK.fired, clicks = {}, {}
	Press("PAD1")
	equal(MOCK.fired[1], nil, "A alone isn't FamiliarPad's action")
	-- 5. In a fight LB + A has nothing of FamiliarPad's (Mount is Out of Combat): the game's button.
	MOCK.EnterCombat()
	MOCK.fired, clicks = {}, {}
	Press("PAD1", "lb")
	equal(clicks[1], "FriendlyTest 8 down", "in a fight LB + A is the game's targeting button, down")
	equal(clicks[2], "FriendlyTest 8 up", "and up")
	MOCK.fired, clicks = {}, {}
	Press("PAD1", "rb")
	equal(MOCK.fired[1], "spell:" .. MS, "RB + A in a fight: its spell")
	-- 6. A trigger held with the shoulder: the trigger's layer, not the shoulder's.
	MOCK.fired, clicks = {}, {}
	Press("PAD1", nil, true)
	check(MOCK.fired[1] ~= "spell:" .. MS, "LT + A isn't the shoulder's action")
	MOCK.LeaveCombat()

	-- 8. Toggle: the bar shows though the shoulder is up; the layer follows the bar.
	hostile:Show()
	MOCK.fired, clicks = {}, {}
	MOCK.Press("PAD1")
	MOCK.Press("PAD1", true)
	equal(MOCK.fired[1], "spell:" .. MS, "the hostile bar showing, RB up (toggle): A is RB + A's spell")
	hostile:Hide()
	-- 8. Swapped shoulders: LB's bar is the hostile one.
	MOCK.cvars.GamepadSwapTargetModifiers = true
	MOCK.Fire("CVAR_UPDATE", "GamepadSwapTargetModifiers")
	equal(ns.ShoulderBar("LB"), hostile, "swapped: LB's bar is the hostile one")
	MOCK.EnterCombat()
	MOCK.fired, clicks = {}, {}
	Press("PAD1", "lb")
	equal(clicks[1], "HostileTest 8 down", "swapped, in a fight: LB + A is the hostile bar's button")
	MOCK.LeaveCombat()
	MOCK.fired, clicks = {}, {}
	Press("PAD1", "rb")
	equal(MOCK.fired[1], "spell:" .. MS, "RB + A keeps its spell")
	equal(clicks[1], "FriendlyTest 6 up", "and consumes on the bar RB now shows")
	MOCK.cvars.GamepadSwapTargetModifiers = nil
	MOCK.Fire("CVAR_UPDATE", "GamepadSwapTargetModifiers")

	-- 4. A Hold on a shoulder layer acts on the release, as anywhere.
	ns.SetBind("RB", "up", "combat", { kind = "spell", id = HOLY })
	ns.SetBind("RB", "up", "hold", { kind = "spell", id = MS })
	MOCK.fired = {}
	Press("PADDUP", "rb")
	equal(MOCK.fired[1], "spell:" .. HOLY, "RB + D-pad up tapped: its In Combat spell, on the release")
	ns.SetBind("RB", "up", "hold", nil)
	ns.SetBind("RB", "up", "combat", nil)
	equal(MOCK.BindingOf("PADDUP"), nil, "unbound again: D-pad up is the game's")

	-- 9. The bar.
	ns.db.bar.all = true
	local slotA, slotX = Bar.bars[""].slots.bottom, Bar.bars[""].slots.left
	hostile:Show()
	equal(slotA.spell, MS, "RB held: A on FamiliarPad's bar shows RB + A's spell")
	equal(slotX.icon.texture, "Interface\\Icons\\HostileTest5", "and X the game's targeting button")
	hostile:Hide()
	check(slotA.spell ~= MS, "RB let go: A's own again")
	friendly:Show()
	check(slotA.action and slotA.action.name == "MOUNT", "LB held out of a fight: A shows Mount")
	friendly:Hide()

	-- 10. Keybindings and Quick Bind.
	equal(UI.PlaceKeys(ns.Places({ kind = "spell", id = MS })), "{rb} + {bottom}", "Keybindings › Binds: the spell's row says RB + A")
	equal(UI.PlaceKeys(ns.Places({ kind = "special", name = "MOUNT" })), "{lb} + {bottom}", "and Mount's LB + A")
	equal(#ns.BIND_LAYERS, 9, "nine layers can hold a button (with Double Tap's two, Core/DoubleTap.lua)")
	equal(ns.GameLayerAction("LB", "bottom").unit, "player", "LB + A: the game's Target Self, the player's portrait")
	equal(ns.GameLayerAction("LBRB", "right").atlas, "gamepad-radial-icon-bags", "LB + RB + B: the game's bags")
	equal(ns.LayerTitle("RB", "right"), "{rb} + {right}", "a layer's title with the button picked: its picture, not the word")
	equal(ns.LayerTitle("RB", "rb"), "{rb} + Button", "unless that button is the one held")
	-- (the author, 9 Dec: the shoulder layers didn't show what Forever itself has there.)
	check(Quick.Enter(), "Quick Bind")
	MOCK.Shoulders(false, true)
	MOCK.Advance(0.1)
	MOCK.Flush()
	equal(Quick.State().layer, "RB", "RB held: its layer shows")
	MOCK.Pad("PAD3")
	local title = Quick.Frame().title:GetText()
	contains(title, "Shoot", "RB + X selected: the banner names what the game itself has there on the hostile bar")
	equal(Quick.State().sel.own, nil, "which isn't in hand: it is the game's")
	MOCK.Pad("PAD1")
	check(Quick.State().sel.own and Quick.State().sel.own.combat.id == MS, "RB + A selected: its spell is in hand")
	MOCK.Pad("PAD2")
	local there = ns.GetBind("RB", "right")
	check(there and there.combat and there.combat.id == MS, "RB + B takes it")
	equal(ns.GetBind("RB", "bottom"), nil, "and it has left RB + A")
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD1")
	check(ns.GetBind("RB", "bottom") and ns.GetBind("RB", "bottom").combat.id == MS, "and back again the same way")
	MOCK.Shoulders(false, false)
	MOCK.Pad("PADFORWARD")
	check(not Quick.IsOpen(), "Menu leaves")

	-- 11. Profiles.
	local snapshot = ns.Snapshot()
	ns.SetBind("RB", "bottom", "combat", nil)
	equal(MOCK.BindingOf("PAD1") ~= nil, true, "A is still taken (Mount on LB + A)")
	ns.ApplyProfile(snapshot, "test")
	bind = ns.GetBind("RB", "bottom")
	check(bind and bind.combat and bind.combat.id == MS, "a profile puts RB + A back")

	for _, name in ipairs({ "FriendlyTest", "HostileTest" }) do
		_G[name] = nil
		for index = 1, 8 do
			_G[name .. "ActionButton" .. index] = nil
		end
	end
	GamepadMainActionBarFrame = nil
end
