-- FamiliarPad's bar is the whole of Forever's bar, drawn again: the game's own stays see-through,
-- and what it would show, FamiliarPad's shows in its place. While LB or RB is held Forever swaps
-- its targeting bar in for the Button bar (and its shortcuts, stance or vehicle bar the same
-- way): FamiliarPad's bar for that layer then shows that bar's icons, portraits, marks and greyed
-- buttons, and a button FamiliarPad has taken presses that bar's button, down and up, as the
-- game's own PressActionButton would. The shoulder buttons' icons and the class action
-- buttons are drawn on FamiliarPad's bar too, and FamiliarPad's bar sits where the game's is.

local MS = 12294
local clicks = {}

-- An override bar as Forever builds one (actionbartemplates.xml GamepadActionBarTemplate): its
-- eight buttons by index (1-4 D-pad, 5-8 face), named, protected, each clicked down and up,
-- each with the icon the targeting bars draw on (SpecialActionIcon) and a mark over it.
local function OverrideBar(name, anchor, protected)
	local bar = CreateFrame("Frame", name, anchor)
	local buttons = {}
	for index = 1, 8 do
		local button = CreateFrame("Button", name .. "ActionButton" .. index, bar)
		button.protected = protected ~= false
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

function BeforeLoad()
	MOCK.geometry = true
	local main = CreateFrame("Frame", "GamepadMainActionBarFrame", UIParent)
	main:SetSize(656, 202)
	main:SetPoint("BOTTOM", UIParent, "BOTTOM", 40, 110)
	local unit = CreateFrame("Frame", nil, main)
	main.PageUnit = unit
	unit.actionBars = {}
	for _, key in ipairs({ "TopCenteredAnchor", "LeftCenteredAnchor", "RightCenteredAnchor", "BottomCenteredAnchor" }) do
		unit[key] = CreateFrame("Frame", nil, unit)
	end
	unit.TopCenteredAnchor.PossessBar = OverrideBar("PossessTest", unit.TopCenteredAnchor)
	unit.TopCenteredAnchor.StanceBar = OverrideBar("StanceTest", unit.LeftCenteredAnchor)
	unit.FriendlyTargetingActionBar = OverrideBar("FriendlyTest", unit.TopCenteredAnchor)
	unit.HostileTargetingActionBar = OverrideBar("HostileTest", unit.TopCenteredAnchor)
	unit.ShortcutsActionBar = OverrideBar("ShortcutsTest", unit.TopCenteredAnchor, false)
	unit.overrideBars = { unit.TopCenteredAnchor.PossessBar, unit.TopCenteredAnchor.StanceBar,
		unit.FriendlyTargetingActionBar, unit.HostileTargetingActionBar, unit.ShortcutsActionBar }
	for _, side in ipairs({ "Left", "Right" }) do
		unit[side .. "ShoulderBackground"] = unit:CreateTexture()
		unit[side .. "ShoulderIcon"] = unit:CreateTexture()
		unit[side .. "ShoulderHighlight"] = unit:CreateTexture()
		unit[side .. "ShoulderHighlight"]:Hide()
		local action = CreateFrame("CheckButton", nil, unit)
		action.icon = action:CreateTexture()
		action.icon:SetTexture("Interface\\Icons\\Pet" .. side)
		action:Hide()
		unit[side .. "ClassAction"] = action
	end
	-- (mainactionbarframe.lua: the shoulder icons change with the bar shown; the highlight with
	-- LB or RB held.)
	function main:SetShoulderIcons(left, right)
		self.PageUnit.LeftShoulderIcon:SetAtlas(left)
		self.PageUnit.RightShoulderIcon:SetAtlas(right)
	end
	function main:UpdateShoulderHighlight() end
	main:SetShoulderIcons("gamepad-targeting-friendly", "gamepad-targeting-hostile")
end

local function Press(key, lt, rt)
	MOCK.Triggers(lt, rt)
	MOCK.Press(key)
	MOCK.Press(key, true)
	MOCK.Triggers(false, false)
end

function Run(ns)
	-- (These are the game's own shoulders: FamiliarPad's Targeting off. On: tests/test_targeting.lua.)
	ns.SetOwnTargeting(false)
	local Bar = ns.UI.Bar
	local main = GamepadMainActionBarFrame
	local unit = main.PageUnit
	local friendly, hostile = unit.FriendlyTargetingActionBar, unit.HostileTargetingActionBar
	local stance = unit.TopCenteredAnchor.StanceBar
	local buttonBar = Bar.bars[""]
	local slotA, slotX, slotY = buttonBar.slots.bottom, buttonBar.slots.left, buttonBar.slots.top

	-- The game's bar is see-through, all of it; FamiliarPad's sits on the same middle.
	equal(main:GetAlpha(), 0, "the game's bar is see-through")
	check(not friendly:IsIgnoringParentAlpha() and not unit.LeftClassAction:IsIgnoringParentAlpha(),
		"its parts too: FamiliarPad draws them")
	MOCK.ResolveLayout()
	local gx, gy = ns.MiddleOf(main)
	local px, py = ns.MiddleOf(Bar.root)
	check(math.abs(gx - px) < 0.5 and math.abs(gy - py) < 0.5,
		("FamiliarPad's bar sits where the game's is (%.1f, %.1f / %.1f, %.1f)"):format(px, py, gx, gy))

	-- LB held: the game shows its friendly targeting bar for the Button bar. FamiliarPad's Button bar
	-- stays and shows that bar's buttons.
	ns.db.bar.all = true
	friendly:GetActionButtonByIndex(5):SetAttribute("type", "target")
	friendly:GetActionButtonByIndex(5):SetAttribute("unit", "party1")
	friendly:GetActionButtonByIndex(5).IconOverlay:SetAtlas("gamepad-actionbar-circleslot-border-hover")
	friendly:GetActionButtonByIndex(5).IconOverlay:Show()
	friendly:GetActionButtonByIndex(6):Disable()
	friendly:GetActionButtonByIndex(6):SetAlpha(0.3)
	friendly:Show()
	check(buttonBar:IsShown(), "LB held: FamiliarPad's Button bar stays")
	equal(ns.LayerCover(""), friendly, "covered by the friendly targeting bar")
	equal(ns.LayerCover("LT"), nil, "LT isn't covered")
	equal(slotA.icon.texture, "Interface\\Icons\\FriendlyTest8", "A shows the targeting bar's A icon")
	equal(slotX.icon.portraitUnit, "party1", "X shows the party member's portrait, as the game's does")
	check(slotX.overlay:IsShown() and slotX.overlay.atlas == "gamepad-actionbar-circleslot-border-hover",
		"with the game's mark over it")
	near(slotY:GetAlpha(), 0.3, 0.001, "a button the game greys out is see-through on FamiliarPad's too")
	check(slotA.action == nil and slotA.label:GetText() == "", "no action of FamiliarPad's shows there")
	friendly:Hide()
	check(slotA.icon.texture ~= "Interface\\Icons\\FriendlyTest8", "LB let go: A's own icon is back")
	near(slotY:GetAlpha(), 1, 0.001, "and nothing is greyed")
	check(not slotX.overlay:IsShown(), "and no mark")

	-- A button FamiliarPad takes: its press goes to the targeting bar while that shows.
	ns.SetBind("", "bottom", "combat", { kind = "spell", id = MS })
	ns.SetBind("", "bottom", "idle", { kind = "command", name = "TARGETNEARESTENEMY" })
	check(MOCK.BindingOf("PAD1") ~= nil, "A is taken")
	MOCK.fired = {}
	Press("PAD1")
	equal(MOCK.fired[1], "macro:/targetenemy", "with no override bar up, A does FamiliarPad's action")
	friendly:Show()
	MOCK.fired, clicks = {}, {}
	MOCK.Press("PAD1")
	equal(clicks[1], "FriendlyTest 8 down", "LB held: A presses the friendly targeting bar's A button down")
	equal(MOCK.fired[2], nil, "and not FamiliarPad's action")
	MOCK.Press("PAD1", true)
	equal(clicks[2], "FriendlyTest 8 up", "and lets go of it on the release")
	friendly:Hide()
	hostile:Show()
	MOCK.EnterCombat()
	clicks = {}
	Press("PAD1")
	equal(clicks[1], "HostileTest 8 down", "in a fight, RB held: the hostile targeting bar's A button")
	equal(clicks[2], "HostileTest 8 up", "down and up")
	hostile:Hide()
	MOCK.fired = {}
	Press("PAD1")
	equal(MOCK.fired[1], "spell:" .. MS, "RB let go: A's In Combat action again")
	MOCK.LeaveCombat()

	-- The shortcuts bar's buttons aren't protected here: a snippet couldn't ask about them in a
	-- fight, so FamiliarPad's press leaves them out rather than break.
	unit.ShortcutsActionBar:Show()
	MOCK.fired, clicks = {}, {}
	Press("PAD1")
	equal(clicks[1], nil, "an override bar with unprotected buttons isn't pressed")
	equal(MOCK.fired[1], "macro:/targetenemy", "the press stays FamiliarPad's")
	equal(slotA.icon.texture, "Interface\\Icons\\ShortcutsTest8", "though its icons still show")
	unit.ShortcutsActionBar:Hide()

	-- The stance bar covers the layer its setting names: LT here.
	ns.SetBind("LT", "bottom", "idle", { kind = "command", name = "ASSISTTARGET" })
	stance:Show()
	equal(ns.LayerCover("LT"), stance, "the stance bar covers LT")
	equal(Bar.bars.LT.slots.bottom.icon.texture, "Interface\\Icons\\StanceTest8", "FamiliarPad's LT bar shows it")
	clicks, MOCK.fired = {}, {}
	Press("PAD1", true, false)
	equal(clicks[1], "StanceTest 8 down", "LT + A goes to the stance bar's A button")
	clicks, MOCK.fired = {}, {}
	Press("PAD1")
	equal(MOCK.fired[1], "macro:/targetenemy", "bare A is still FamiliarPad's: the stance bar isn't on that layer")
	-- Its setting moves it to RT; FamiliarPad follows the change.
	stance:SetParent(unit.RightCenteredAnchor)
	MOCK.Fire("CVAR_UPDATE", "GamepadStanceBarOverride")
	Bar.Refresh()
	clicks, MOCK.fired = {}, {}
	Press("PAD1", true, false)
	equal(MOCK.fired[1], "macro:/assist", "after the move LT + A is FamiliarPad's again")
	clicks = {}
	Press("PAD1", false, true)
	equal(clicks[1], "StanceTest 8 down", "and RT + A goes to the stance bar")
	equal(Bar.bars.RT.slots.bottom.icon.texture, "Interface\\Icons\\StanceTest8", "which FamiliarPad's RT bar shows")
	stance:Hide()

	-- The shoulder icons follow the game's (RB's turns to shortcuts while LB is held, say), and
	-- light while held.
	local left, right = Bar.extras.shoulders[1], Bar.extras.shoulders[2]
	check(left.bg:IsShown() and left.icon.atlas == "gamepad-targeting-friendly", "LB's icon: friendly targeting")
	equal(right.icon.atlas, "gamepad-targeting-hostile", "RB's: hostile targeting")
	main:SetShoulderIcons("gamepad-targeting-hostile", "gamepad-targeting-friendly")
	equal(left.icon.atlas, "gamepad-targeting-hostile", "the game changes them: FamiliarPad's follow")
	unit.LeftShoulderHighlight:Show()
	main:UpdateShoulderHighlight()
	check(left.lit:IsShown() and not right.lit:IsShown(), "LB held: its shoulder lights")
	unit.LeftShoulderHighlight:Hide()
	main:UpdateShoulderHighlight()
	check(not left.lit:IsShown(), "and goes out")
	main:SetShoulderIcons("gamepad-targeting-friendly", "gamepad-targeting-hostile")

	-- The class action buttons (a warlock's pet bar and pet spells) show when the game's do.
	local petActions = Bar.extras.actions[1]
	check(not petActions.holder:IsShown(), "no class action button while the game has none")
	unit.LeftClassAction:Show()
	check(petActions.holder:IsShown(), "the game shows its class action button: so does FamiliarPad")
	equal(petActions.icon.texture, "Interface\\Icons\\PetLeft", "with its icon")
	unit.LeftClassAction:Hide()
	check(not petActions.holder:IsShown(), "and hides it with the game's")

	-- Turning the game's bar back on shows it again.
	ns.db.bar.hideGame = false
	Bar.Apply()
	equal(main:GetAlpha(), 1, "the game's bar shows again")
	ns.db.bar.hideGame = true
	Bar.Apply()

	for _, name in ipairs({ "PossessTest", "StanceTest", "FriendlyTest", "HostileTest", "ShortcutsTest" }) do
		_G[name] = nil
		for index = 1, 8 do
			_G[name .. "ActionButton" .. index] = nil
		end
	end
	GamepadMainActionBarFrame = nil
end
